class_name FlightPhysics
extends RefCounted

# ============================================================================
# 6-DOF Quaternion/Basis Aerodynamics, Manual Z-Mode Cobra & Smooth Mouse Aim
# - Fixed timestep (_physics_process, 60 Hz) — 100% FPS-independent!
# - Separate velocity vector (vel) vs nose basis (rot) -> real AoA up to 115 deg
# - Manual Supermaneuverability Mode toggled via [Z] (ZERO scripted autopilot!):
#     * Normal Mode (FBW ON): smooth AoA limiter (~26 deg) & stabilization
#     * Maneuver Mode (FBW OFF): AoA limiter disabled — pilot manually pulls
#       nose to 90-112 deg, rides forward inertia + flat-plate airbrake bleed,
#       balances roll/yaw manually, and recovers manually (with real stall risk!)
# - Smooth War Thunder-style Mouse Aim (3D ray target + PD damping + smoothing)
# - Strong missile/bomb mass, inertia, drag, asymmetric roll/yaw, & recoil kick
# - Difficulty-aware stall forgiveness & aerodynamic challenge
# ============================================================================

const GRAVITY := 32.0


static func _exp_t(rate: float, dt: float) -> float:
	return 1.0 - exp(-rate * dt)


static func _shape_curve(x: float) -> float:
	# Smooth quadratic blend: fine precision on quick taps, full throw when held
	return signf(x) * (0.52 * absf(x) + 0.48 * x * x)


static func apply_ordnance_release_impulse(j: AircraftSpecs.Jet, slot_key: String, side: int) -> void:
	var ospec: Dictionary = AircraftSpecs.ORDNANCE_SPECS.get(slot_key, AircraftSpecs.ORDNANCE_SPECS["ir"])
	var is_internal := bool(j.spec.get("internal_bay", false))
	var arm_mul := 0.25 if is_internal else 1.0
	var mass_scale := clampf(16000.0 / maxf(4000.0, j.empty_mass_kg), 0.35, 1.85)
	var roll_kick: float = -float(side) * float(ospec.get("recoil_roll", 0.30)) * arm_mul * mass_scale
	var pitch_kick: float = float(ospec.get("recoil_pitch", -0.03)) * mass_scale
	var vel_kick: float = float(ospec.get("recoil_vel", 3.0)) * mass_scale
	j.ang_vel.z += roll_kick
	j.ang_vel.x += pitch_kick
	j.vel -= j.forward() * vel_kick
	j.speed = j.vel.length()


static func toggle_maneuver_mode(j: AircraftSpecs.Jet) -> Dictionary:
	# Pure manual toggle between Normal FBW (AoA limiter ON) and Supermaneuverable Mode (AoA limiter OFF)!
	# Returns {ok: bool, enabled: bool, msg: String, color: Color}
	if j == null or j.state != "flying":
		return {"ok": false, "enabled": false, "msg": "", "color": Color.WHITE}

	if j.maneuver_mode:
		j.maneuver_mode = false
		j.cobra_phase = 0
		j.cobra_stall_risk = false
		return {
			"ok": true,
			"enabled": false,
			"msg": "🛡 ОБЫЧНЫЙ РЕЖИМ (ЭДСУ ВКЛ · ОГРАНИЧИТЕЛЬ УА АКТИВЕН)",
			"color": Color(0.32, 0.92, 0.62)
		}

	var tier: int = int(j.spec.get("cobra_tier", 0))
	if tier <= 0:
		return {
			"ok": false,
			"enabled": false,
			"msg": "%s не оснащён режимом сверхманёвренности (нужен сверхманёвренный истребитель!)" % String(j.spec["name"]),
			"color": Color(1.0, 0.68, 0.26)
		}
	if j.gear_down:
		return {"ok": false, "enabled": false, "msg": "УБЕРИТЕ ШАССИ ПЕРЕД ОТКЛЮЧЕНИЕМ ОГРАНИЧИТЕЛЯ УА!", "color": Color(1.0, 0.62, 0.22)}
	if j.sub_controls < 0.28:
		return {"ok": false, "enabled": false, "msg": "ГИДРАВЛИКА ПОВРЕЖДЕНА — СВЕРХМАНЁВР НЕДОСТУПЕН!", "color": Color(1.0, 0.28, 0.22)}

	j.maneuver_mode = true
	j.manual_cobra_peak_aoa = 0.0
	j.cobra_entry_vel_dir = j.vel.normalized() if j.vel.length_squared() > 10.0 else j.forward()
	j.cobra_entry_right = j.right_vec()
	j.cobra_entry_up = j.up_vec()
	return {
		"ok": true,
		"enabled": true,
		"msg": "⚡ МАНЕВРЕННЫЙ РЕЖИМ ВКЛ · УА БЕЗ ОГРАНИЧЕНИЙ! (ТЯНИТЕ РУЧКУ ВРУЧНУЮ ДЛЯ КОБРЫ)",
		"color": Color(0.96, 0.46, 1.0)
	}


static func step_player_flight(
	j: AircraftSpecs.Jet,
	dt: float,
	settings: SettingsManager,
	viewport: Viewport,
	vfx: VfxPool,
	allow_input: bool = true
) -> Dictionary:
	# Returns {event: "", dmg: 0.0}
	var res := {"event": "", "dmg": 0.0}
	var home: Vector3 = AircraftSpecs.BASE_RU if j.faction == "RU" else AircraftSpecs.BASE_US
	var rwy_y := WorldBuilder.AIRFIELD_ELEV + 2.6 - j.gear_ground_y
	var diff: Dictionary = settings.get_diff_params()
	var stall_forgive: float = float(diff.get("stall_forgive", 1.0))

	j.prev_pos = j.pos
	if j.cobra_cd > 0.0:
		j.cobra_cd = maxf(0.0, j.cobra_cd - dt)
	if j.damage_flash > 0.0:
		j.damage_flash = maxf(0.0, j.damage_flash - dt)
	if j.chaff_active > 0.0:
		j.chaff_active = maxf(0.0, j.chaff_active - dt)

	# 1. ILS Auto-Landing glide path
	if j.state == "landing":
		j.maneuver_mode = false; j.cobra_phase = 0
		j.gear_down = true; j.apu_active = true; j.airbrake = true
		var tgt := Vector3(home.x, rwy_y + 1.0, home.z + 750.0)
		var d := tgt - j.pos
		var des_yaw := atan2(-d.x, -d.z)
		var dy := wrapf(des_yaw - j.yaw, -PI, PI)
		j.yaw += clampf(dy, -1.45 * dt, 1.45 * dt)
		var des_pitch := clampf(asin(clampf(d.y / maxf(1.0, d.length()), -0.38, 0.18)), -0.34, 0.18)
		j.pitch = lerpf(j.pitch, des_pitch, _exp_t(3.5, dt))
		j.bank = lerpf(j.bank, clampf(dy * 0.55, -0.45, 0.45), _exp_t(5.0, dt))
		j.set_basis_from_euler(j.pitch, j.yaw, j.bank)
		j.speed = lerpf(j.speed, float(j.spec["min_spd"]) * 0.78, _exp_t(2.6, dt))
		j.throttle = lerpf(j.throttle, 0.28, _exp_t(3.0, dt))
		j.afterburner = false
		j.vel = j.forward() * j.speed
		j.pos += j.vel * dt
		j.aoa_rad = 0.08; j.sideslip_rad = 0.0; j.g_load = 1.0
		if Vector2(j.pos.x - home.x, j.pos.z - home.z).length() < 1050.0 and j.pos.y <= rwy_y + 28.0:
			j.state = "servicing"; j.service_prog = 0.0
			j.pos = Vector3(home.x, rwy_y, home.z + 620.0)
			j.set_basis_from_euler(0.0, 0.0, 0.0)
			j.vel = Vector3(0.0, 0.0, -j.speed)
			j.chute_deployed = bool(j.spec.get("has_chute", false))
			res["event"] = "landed"
		return res

	# 2. Runway Rollout, Repair, Refuel & Full Pylon Rearm
	if j.state == "servicing":
		j.maneuver_mode = false; j.cobra_phase = 0
		j.gear_down = true; j.apu_active = true; j.afterburner = false; j.airbrake = j.speed > 14.0
		j.throttle = lerpf(j.throttle, 0.08, _exp_t(3.2, dt))
		var brake_dec := 185.0 if j.chute_deployed else 140.0
		j.speed = maxf(0.0, j.speed - brake_dec * dt)
		j.pos.z = maxf(home.z - 980.0, j.pos.z - j.speed * dt)
		j.pos.y = rwy_y
		j.vel = Vector3(0.0, 0.0, -j.speed)
		j.set_basis_from_euler(0.0, 0.0, 0.0)
		j.service_prog = minf(1.0, j.service_prog + dt / 3.8)
		j.hp = minf(j.max_hp, j.hp + j.max_hp * dt / 2.4)
		j.fuel = minf(100.0, j.fuel + 100.0 * dt / 2.4)
		j.sub_engine = minf(1.0, j.sub_engine + dt / 2.4)
		j.sub_wing_l = minf(1.0, j.sub_wing_l + dt / 2.4)
		j.sub_wing_r = minf(1.0, j.sub_wing_r + dt / 2.4)
		j.sub_controls = minf(1.0, j.sub_controls + dt / 2.4)
		j.fuel_leak = 0.0
		j.update_damage_shader()
		if j.service_prog >= 1.0:
			j.hp = j.max_hp; j.fuel = 100.0
			j.reset_subsystems()
			j.ammo = j.max_ammo.duplicate()
			for st in j.stations:
				st["count"] = int(st["max_count"])
			j.recalc_loadout_physics()
			j.sync_station_visuals()
			j.roll_trim = 0.0
			j.chute_deployed = false
			j.pos = Vector3(home.x, rwy_y, home.z + 940.0)
			j.speed = 0.0; j.throttle = 0.0; j.vel = Vector3.ZERO
			j.set_basis_from_euler(0.0, 0.0, 0.0)
			j.state = "runway"
			res["event"] = "serviced"
		return res

	# 3. Runway Takeoff Roll
	if j.state == "runway":
		j.maneuver_mode = false; j.cobra_phase = 0
		j.gear_down = true; j.chute_deployed = false
		var thr_up := allow_input and (settings.is_action_held("throttle_up") or j.ab_toggled)
		var thr_dn := allow_input and (settings.is_action_held("throttle_down") or settings.is_action_held("airbrake"))
		var pull_up := allow_input and settings.is_action_held("pitch_up")
		var yaw_in := ((1.0 if settings.is_action_held("yaw_right") else 0.0) - (1.0 if settings.is_action_held("yaw_left") else 0.0)) if allow_input else 0.0
		j.airbrake = thr_dn and not thr_up
		if thr_up:
			j.apu_active = false
			j.throttle = move_toward(j.throttle, 1.18, 0.95 * dt)
		elif thr_dn:
			j.ab_toggled = false
			j.throttle = move_toward(j.throttle, 0.0, 1.25 * dt)
		j.afterburner = j.throttle > 1.01 and j.fuel > 0.5
		var takeoff_spd := float(j.spec["min_spd"]) * (0.86 + (j.mass_ratio - 1.0) * 0.22)
		if j.throttle > 0.15:
			var acc := ((takeoff_spd / 2.9) * clampf(j.throttle, 0.0, 1.18) * (1.28 if j.afterburner else 0.85)) / j.mass_ratio
			j.speed = minf(takeoff_spd + 28.0, j.speed + acc * dt)
		else:
			j.speed = maxf(0.0, j.speed - (150.0 if j.airbrake else 38.0) * dt)

		j.pos.x = clampf(j.pos.x + yaw_in * minf(18.0, j.speed * 0.12) * dt, home.x - 44.0, home.x + 44.0)
		j.pos.z -= j.speed * dt
		var lift_t := clampf((j.speed - takeoff_spd * 0.65) / maxf(1.0, takeoff_spd * 0.35), 0.0, 1.0)
		var tgt_pitch := lift_t * (0.24 if pull_up else 0.17)
		j.pitch = lerpf(j.pitch, tgt_pitch, _exp_t(4.8, dt))
		j.in_pitch = 0.65 if (pull_up or lift_t > 0.5) else 0.0
		j.in_roll = 0.0; j.in_yaw = yaw_in
		j.pos.y = rwy_y + maxf(0.0, (lift_t - 0.60) * 8.0)
		j.set_basis_from_euler(j.pitch, 0.0, 0.0)
		j.vel = j.forward() * j.speed
		j.mouse_aim_world = j.forward()
		j.aoa_rad = j.pitch * 0.35; j.g_load = 1.0

		var rotate_ok := (j.speed >= takeoff_spd * 0.88 and pull_up) or j.speed >= takeoff_spd or j.pos.z < home.z - 1080.0
		if rotate_ok and j.speed > 70.0:
			j.pitch = maxf(j.pitch, 0.19)
			j.pos.y = rwy_y + 6.5
			j.set_basis_from_euler(j.pitch, 0.0, 0.0)
			j.speed = maxf(j.speed, float(j.spec["min_spd"]) * 0.90)
			j.vel = j.forward() * j.speed
			j.mouse_aim_world = j.forward()
			j.state = "flying"
			j.takeoff_auto_retract = true
			res["event"] = "takeoff"
		return res

	# Auto-retract landing gear cleanly after climbing > 32 m above runway
	if j.takeoff_auto_retract and j.gear_down and (j.pos.y - rwy_y) > 32.0:
		j.gear_down = false
		j.takeoff_auto_retract = false
		res["event"] = "gear_retract"

	# Safety: disable maneuver mode if gear deployed or hydraulics destroyed
	if j.maneuver_mode and (j.gear_down or j.sub_controls < 0.25):
		j.maneuver_mode = false
		j.cobra_phase = 0

	# 4. Read Keyboard Inputs
	var free_look := allow_input and settings.is_action_held("camera_freelook")
	var raw_pitch := 0.0
	var raw_roll := 0.0
	var raw_yaw := 0.0
	if allow_input:
		if settings.is_action_held("pitch_up"): raw_pitch += 1.0
		if settings.is_action_held("pitch_down"): raw_pitch -= 1.0
		if settings.invert_pitch: raw_pitch = -raw_pitch
		if settings.is_action_held("roll_right"): raw_roll += 1.0
		if settings.is_action_held("roll_left"): raw_roll -= 1.0
		if settings.is_action_held("yaw_right"): raw_yaw += 1.0
		if settings.is_action_held("yaw_left"): raw_yaw -= 1.0

		var t_up := settings.is_action_held("throttle_up")
		var t_dn := settings.is_action_held("throttle_down")
		if t_up:
			j.throttle = move_toward(j.throttle, 1.18, 0.62 * dt)
			if j.throttle >= 1.08:
				j.ab_toggled = true
		elif t_dn:
			j.ab_toggled = false
			j.throttle = move_toward(j.throttle, 0.0, 0.72 * dt)
		elif j.ab_toggled:
			j.throttle = move_toward(j.throttle, 1.18, 0.85 * dt)

		j.airbrake = settings.is_action_held("airbrake") and not t_up
	else:
		j.airbrake = false

	var can_ab := j.fuel > 0.4 and j.sub_engine > 0.42
	if not can_ab and j.throttle > 1.0:
		j.throttle = 1.0
		j.ab_toggled = false
	j.afterburner = j.throttle > 1.01 and can_ab

	var burn_base := 0.48 if bool(j.spec.get("is_hypersonic", false)) else (0.58 if j.afterburner else (0.04 + 0.11 * j.throttle))
	j.fuel = maxf(0.0, j.fuel - (burn_base + j.fuel_leak) * dt)

	# 5. Authoritative, Silky War Thunder-Style Mouse Aim (3D Angular Ray + Coordinated Bank-to-Turn + PD Damping!)
	var kb_override := absf(raw_pitch) > 0.05 or absf(raw_roll) > 0.05
	var using_mouse_aim := false
	if allow_input and settings.control_mode == "mouse_kb" and not free_look and not kb_override and viewport != null:
		var vp := viewport.get_visible_rect().size
		var cam_3d := viewport.get_camera_3d()
		if vp.x > 10.0 and vp.y > 10.0:
			using_mouse_aim = true
			var mp: Vector2 = viewport.get_meta("test_mouse_pos", viewport.get_mouse_position())
			var m_smooth_rate := lerpf(20.0, 5.2, clampf(settings.mouse_smoothing, 0.10, 0.92))
			var ms := clampf(settings.mouse_sens, 0.25, 2.0)
			# Normalize sensitivity so even modest sens (0.65..0.90) delivers strong, effortless full turn authority!
			var pull_gain := lerpf(0.78, 1.55, clampf((ms - 0.35) / 1.15, 0.0, 1.0))

			if cam_3d != null:
				# True 3D cursor ray in world space — decisive tracking with silky smoothing & ZERO twitchiness!
				var ray_dir := cam_3d.project_ray_normal(mp).normalized()
				if j.mouse_aim_world.length_squared() < 0.25:
					j.mouse_aim_world = j.forward()
				j.mouse_aim_world = j.mouse_aim_world.slerp(ray_dir, _exp_t(m_smooth_rate, dt)).normalized()

				var r_v := j.right_vec()
				var u_v := j.up_vec()
				var f_v := j.forward()
				var aim_r := j.mouse_aim_world.dot(r_v)
				var aim_u := j.mouse_aim_world.dot(u_v)
				var aim_f := j.mouse_aim_world.dot(f_v)

				# True angular deflection in radians (normalized against ~17 deg so mid-outer cursor pulls FULL elevator!)
				var ang_r := atan2(aim_r, maxf(0.14, aim_f))
				var ang_u := atan2(aim_u, maxf(0.14, aim_f))
				var total_ang := sqrt(ang_r * ang_r + ang_u * ang_u)

				var dz := 0.010
				var norm_u := 0.0 if absf(ang_u) < dz else signf(ang_u) * pow(clampf((absf(ang_u) - dz) / 0.28, 0.0, 1.35), 1.06)
				var norm_r := 0.0 if absf(ang_r) < dz else signf(ang_r) * pow(clampf((absf(ang_r) - dz) / 0.30, 0.0, 1.35), 1.06)

				# Coordinated Bank-to-Turn: roll aircraft's lift vector (up_vec) smoothly toward the cursor turn plane!
				var world_err_h := j.mouse_aim_world - f_v * aim_f
				var bank_blend := clampf((total_ang - 0.065) / 0.22, 0.0, 1.0)
				var des_up := Vector3.UP
				if world_err_h.length_squared() > 0.0004 and bank_blend > 0.01:
					var turn_up := world_err_h.normalized()
					# Blend world UP with cursor direction so small offsets stay flat & larger side pulls bank cleanly into the turn!
					des_up = Vector3.UP.lerp(turn_up, bank_blend * 0.90)
					if des_up.length_squared() < 0.02:
						des_up = turn_up
					des_up = des_up.normalized()
				# Positive roll tilts up_vec toward +right_vec (right wing down), so error is +des_up.dot(r_v)!
				var bank_err := des_up.dot(r_v)
				# Extra roll anticipation when cursor is far to either side
				var roll_cmd := (bank_err * 2.15 + norm_r * 0.55) * pull_gain - j.ang_vel.z * 0.16

				# Strong pitch pull directly toward cursor (+ gentle lift-turn assist once banked toward cursor!)
				var pitch_cmd := norm_u * (1.28 * pull_gain) - j.ang_vel.x * 0.15
				if aim_f < 0.30:
					pitch_cmd = clampf(pitch_cmd + 0.65 * pull_gain, -1.0, 1.0)
				# Coordinated rudder helps nose slice smoothly onto target without wagging
				var yaw_cmd := clampf(norm_r * (0.58 * pull_gain) - j.ang_vel.y * 0.12, -0.75, 0.75)

				raw_pitch = clampf(pitch_cmd, -1.0, 1.0)
				raw_roll = clampf(roll_cmd, -1.0, 1.0)
				raw_yaw = clampf(raw_yaw + yaw_cmd, -1.0, 1.0)
			else:
				# Fallback normalized virtual stick with strong smooth pull
				var mx := clampf((mp.x / vp.x) * 2.0 - 1.0, -1.0, 1.0)
				var my := clampf(-((mp.y / vp.y) * 2.0 - 1.0), -1.0, 1.0)
				var dx := 0.0 if absf(mx) < 0.025 else signf(mx) * pow((absf(mx) - 0.025) / 0.975, 1.15)
				var dy := 0.0 if absf(my) < 0.025 else signf(my) * pow((absf(my) - 0.025) / 0.975, 1.15)
				j.mouse_smooth = j.mouse_smooth.lerp(Vector2(dx, dy), _exp_t(m_smooth_rate, dt))
				raw_pitch = clampf(j.mouse_smooth.y * pull_gain * 1.18, -1.0, 1.0)
				raw_roll = clampf(j.mouse_smooth.x * pull_gain * 1.25, -1.0, 1.0)
				raw_yaw = clampf(raw_yaw + j.mouse_smooth.x * 0.30, -1.0, 1.0)
	else:
		# Keep world mouse aim synced to current nose so releasing keyboard never snaps!
		j.mouse_aim_world = j.mouse_aim_world.slerp(j.forward(), _exp_t(8.0, dt)).normalized()

	# Smooth input ramping (responsive yet silky!)
	var ramp_rate := lerpf(22.0, 7.2, clampf(settings.mouse_smoothing if using_mouse_aim else settings.input_smoothing, 0.05, 0.92))
	var shaped_p := raw_pitch if using_mouse_aim else _shape_curve(raw_pitch)
	var shaped_r := raw_roll if using_mouse_aim else _shape_curve(raw_roll)
	var shaped_y := raw_yaw if using_mouse_aim else _shape_curve(raw_yaw)
	j.in_pitch = lerpf(j.in_pitch, shaped_p, _exp_t(ramp_rate, dt))
	j.in_roll = lerpf(j.in_roll, shaped_r, _exp_t(ramp_rate * 1.12, dt))
	j.in_yaw = lerpf(j.in_yaw, shaped_y, _exp_t(ramp_rate * 0.95, dt))

	# 6. Dynamic Pressure, Control Authority, Inertia & Manual Maneuver Mode (Z)!
	var min_s := float(j.spec["min_spd"])
	var max_s := float(j.spec["max_spd"])
	var corner_s := lerpf(min_s, max_s, 0.46)
	var spd := maxf(25.0, j.vel.length())
	j.speed = spd
	var alt := maxf(0.0, j.pos.y)
	var rho := clampf(exp(-alt / 13500.0), 0.42, 1.02)

	var low_auth := clampf((spd - min_s * 0.36) / maxf(1.0, corner_s - min_s * 0.36), 0.28, 1.0)
	var hi_stiff := clampf(1.0 - maxf(0.0, (spd - max_s * 0.95) / max_s) * 0.30, 0.66, 1.0)
	var wing_turn_mul := 1.16 if (j.wing_l_node != null and j.wing_sweep_anim < 0.30) else (0.90 if j.wing_sweep_anim > 0.78 else 1.0)
	var ctrl_health := lerpf(0.38, 1.0, j.sub_controls)
	var avg_wing := 0.5 * (j.sub_wing_l + j.sub_wing_r)
	var has_tvc := bool(j.spec.get("tvc", false))
	var tvc_low_bonus := (0.48 if j.maneuver_mode else 0.28) if has_tvc else (0.24 if j.maneuver_mode else 0.0)
	var auth := clampf(low_auth + tvc_low_bonus * (1.0 - low_auth), 0.32, 1.10) * hi_stiff * wing_turn_mul * ctrl_health

	var base_turn := float(j.spec["turn"])
	var base_roll := float(j.spec.get("roll_rate", 2.75))

	# In Maneuver Mode (FBW AoA limiter OFF), pilot gains supermaneuverable pitch authority (strongest subsonic/transonic!)
	var mach_now := j.mach()
	var man_pitch_mul := 1.0
	var max_allowed_aoa := deg_to_rad(26.0)
	if j.maneuver_mode:
		var max_cobra_deg := float(j.spec.get("cobra_aoa", 104.0)) * clampf(1.0 - (j.mass_ratio - 1.0) * 0.20, 0.78, 1.0)
		max_allowed_aoa = deg_to_rad(clampf(max_cobra_deg, 78.0, 114.0))
		# Strongest Cobra pitch authority below M1.20; supersonic wave stiffness naturally resists Cobra above M1.25
		var subsonic_f := clampf((1.32 - mach_now) / 0.38, 0.25, 1.0)
		var tvc_m := 2.60 if has_tvc else 2.15
		man_pitch_mul = lerpf(1.10, tvc_m, subsonic_f)

	var max_pitch_rate := (base_turn * 0.88 * man_pitch_mul * settings.pitch_sens * auth) / j.inertia_pitch_mul
	var max_roll_rate := (base_roll * settings.roll_sens * auth * lerpf(0.45, 1.0, avg_wing)) / j.inertia_roll_mul
	var max_yaw_rate := ((0.86 if j.maneuver_mode else 0.64) * settings.yaw_sens * auth) / j.inertia_pitch_mul

	var cmd_p := j.in_pitch * max_pitch_rate
	var cmd_r := j.in_roll * max_roll_rate
	var cmd_y := j.in_yaw * max_yaw_rate

	# AoA Limiter & Aerodynamic Weathervane Pitching Moment:
	# - Normal Mode (FBW ON): smooth AoA limiter caps AoA cleanly around ~26 deg!
	# - Maneuver Mode (FBW OFF): NO AoA limiter up to airframe Cobra limit (~95-112 deg)!
	#   When pilot releases stick at high AoA, natural nose-down weathervane torque gently helps recovery,
	#   while pilot can also push W / nose-down manually for instant crisp recovery!
	var cur_aoa := j.aoa_rad
	if not j.maneuver_mode:
		if cur_aoa > max_allowed_aoa and cmd_p > 0.0:
			cmd_p *= clampf(1.0 - (cur_aoa - max_allowed_aoa) / 0.18, 0.0, 1.0)
		elif cur_aoa > max_allowed_aoa + 0.06:
			# FBW smoothly restores AoA if player switched back to Normal Mode mid-Cobra!
			cmd_p -= clampf((cur_aoa - max_allowed_aoa) * 2.2, 0.0, 2.6)
		if cur_aoa < -0.34 and cmd_p < 0.0:
			cmd_p *= clampf(1.0 - (-0.34 - cur_aoa) / 0.16, 0.0, 1.0)
	else:
		# Soft physical ceiling around aircraft max Cobra AoA (~100-112 deg) so jet doesn't flip 360 backwards uncontrollably
		if cur_aoa > max_allowed_aoa - 0.12 and cmd_p > 0.0:
			cmd_p *= clampf((max_allowed_aoa - cur_aoa) / 0.14, 0.0, 1.0)
		# Natural nose-down weathervane restoring moment when stick is neutral/released during deep Cobra
		if cur_aoa > 0.52 and raw_pitch < 0.15:
			var restore_k := 0.95 if raw_pitch < -0.1 else 0.62
			cmd_p -= clampf((cur_aoa - 0.35) * restore_k, 0.0, 1.85)
		if cur_aoa < -0.62 and cmd_p < 0.0:
			cmd_p *= 0.25

	# Strong asymmetric missile/bomb weight & wing-damage roll/yaw torques!
	var wing_dmg_asym := (j.sub_wing_l - j.sub_wing_r) * 0.56
	var raw_roll_bias := j.asym_roll_torque + wing_dmg_asym
	var raw_yaw_bias := j.asym_yaw_torque + (j.sub_wing_l - j.sub_wing_r) * 0.16
	if settings.auto_trim and not j.maneuver_mode:
		j.roll_trim = lerpf(j.roll_trim, -raw_roll_bias * 0.85, _exp_t(0.75, dt))
	else:
		j.roll_trim = lerpf(j.roll_trim, 0.0, _exp_t(2.5, dt))
	var net_roll_bias := (raw_roll_bias + j.roll_trim) * clampf(spd / corner_s, 0.35, 1.35)
	var net_yaw_bias := raw_yaw_bias * clampf(spd / corner_s, 0.35, 1.35)

	# FBW stabilization assist (DISABLED in Full-Real AND in Maneuver Mode so pilot holds balance manually!)
	var assist := (settings.stabilize_assist if (settings.control_mode != "kb_full" and not j.maneuver_mode) else 0.0)
	if assist > 0.02 and not using_mouse_aim:
		var u_vec := j.up_vec()
		var r_vec := j.right_vec()
		if absf(raw_roll) < 0.05 and u_vec.y > 0.76 and absf(r_vec.y) < 0.42:
			cmd_r += r_vec.y * 0.55 * assist
		if absf(raw_yaw) < 0.05 and absf(j.forward().y) < 0.78:
			cmd_y += clampf(-r_vec.y * 0.24 * assist, -0.22, 0.22)

	# Angular acceleration & inertia response
	var resp_p := (10.5 if j.maneuver_mode else (9.6 if using_mouse_aim else lerpf(4.2, 8.5, assist))) / j.inertia_pitch_mul
	var resp_r := (5.8 if j.maneuver_mode else (10.8 if using_mouse_aim else lerpf(4.8, 9.8, assist))) / j.inertia_roll_mul
	var resp_y := lerpf(4.2, 7.6, assist) / j.inertia_pitch_mul

	j.ang_vel.x = lerpf(j.ang_vel.x, cmd_p, _exp_t(resp_p, dt))
	j.ang_vel.z = lerpf(j.ang_vel.z, cmd_r + net_roll_bias, _exp_t(resp_r, dt))
	j.ang_vel.y = lerpf(j.ang_vel.y, cmd_y + net_yaw_bias, _exp_t(resp_y, dt))

	# Real Stall & Post-Stall Buffet (scales with Difficulty stall_forgive!)
	var agl := j.pos.y - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
	var eff_stall_spd := (min_s * (0.76 + (j.mass_ratio - 1.0) * 0.24) * (0.86 if j.gear_down else 1.0) / maxf(0.55, avg_wing)) / stall_forgive
	var spd_stall := clampf((eff_stall_spd - spd) / maxf(1.0, eff_stall_spd * 0.36), 0.0, 1.0)
	var aoa_stall := clampf((absf(j.aoa_rad) - (0.68 if j.maneuver_mode else 0.44)) / 0.42, 0.0, 1.0)
	j.stall_factor = lerpf(j.stall_factor, maxf(spd_stall, aoa_stall * (0.62 if j.maneuver_mode else 0.78)), _exp_t(4.0, dt))
	j.cobra_stall_risk = j.maneuver_mode and (spd < eff_stall_spd * 1.08 or (agl < 155.0 and absf(j.aoa_rad) > 0.65))

	if j.stall_factor > 0.15:
		var tm := Time.get_ticks_msec() * 0.017
		# In Maneuver Mode high-AoA, wing rock & slight roll departure demand active manual balance (A/D + Q/E)!
		var rock_amp := (0.40 if j.maneuver_mode else 0.20) / stall_forgive
		j.ang_vel.z += sin(tm * 1.9) * rock_amp * j.stall_factor * dt * 8.0
		if spd_stall > 0.22:
			var down_in_up := Vector3.DOWN.dot(j.up_vec())
			j.ang_vel.x += down_in_up * (0.65 / stall_forgive) * spd_stall * dt * 3.2

	# Integrate true 3D Basis rotation (zero gimbal lock!)
	var d_rot := Basis(Vector3.RIGHT, j.ang_vel.x * dt) * Basis(Vector3.UP, -j.ang_vel.y * dt) * Basis(Vector3.BACK, -j.ang_vel.z * dt)
	j.rot = (j.rot * d_rot).orthonormalized()

	# 7. Real Full-Envelope Angle of Attack (up to +/- 123 deg!), Lift Stall, Cobra Flat-Plate Braking & Gravity!
	var fwd := j.forward()
	var up := j.up_vec()
	var right := j.right_vec()
	var lv := j.rot.inverse() * j.vel
	var v_fwd := -lv.z
	var v_rgt := lv.x
	var v_up := lv.y
	# Full atan2(-v_up, v_fwd) supports true 90..115 deg Pugachev's Cobra without clamping at 90!
	if spd > 15.0:
		j.aoa_rad = clampf(atan2(-v_up, v_fwd), -2.15, 2.15)
		j.sideslip_rad = clampf(atan2(v_rgt, maxf(18.0, sqrt(v_fwd * v_fwd + v_up * v_up))), -1.15, 1.15)
	else:
		j.aoa_rad = 0.0; j.sideslip_rad = 0.0

	var abs_aoa := absf(j.aoa_rad)

	# Update derived manual Cobra telemetry for HUD, camera, RWR notch & LERX!
	if j.maneuver_mode and j.aoa_rad > 0.74: # > 42 deg manual pull!
		if j.cobra_phase == 0:
			j.cobra_entry_vel_dir = j.vel.normalized() if spd > 10.0 else fwd
			j.cobra_entry_right = right
			j.cobra_entry_up = up
		j.cobra_phase = 2 if j.aoa_rad >= 1.22 else 1 # >= 70 deg = deep Cobra wall!
		j.manual_cobra_peak_aoa = maxf(j.manual_cobra_peak_aoa, rad_to_deg(j.aoa_rad))
	else:
		j.cobra_phase = 0

	# Realistic lift curve:
	# - Normal Mode (FBW ON): crisp linear lift up to ~26 deg for tight sustained turns
	# - Maneuver Mode (FBW OFF): deliberate deep pitch-up stalls the wing cleanly so the nose
	#   breaks away from the velocity vector up to 90-112 deg while momentum carries the jet FORWARD!
	var cl_slope := float(j.spec.get("cl_slope", 4.5))
	var cl_eff := 0.0
	if j.maneuver_mode and (abs_aoa > 0.24 or j.in_pitch > 0.35):
		var stall_t := clampf((abs_aoa - 0.22) / 0.65, 0.0, 1.0)
		cl_eff = sin(clampf(abs_aoa, 0.0, 0.36)) * cl_slope * lerpf(0.42, 0.08, stall_t)
	elif abs_aoa < 0.46:
		cl_eff = sin(abs_aoa) * cl_slope
	else:
		var post_t := clampf((abs_aoa - 0.46) / 0.82, 0.0, 1.0)
		cl_eff = sin(0.46) * cl_slope * lerpf(1.0, 0.46, post_t)

	var lift_accel := up * (signf(j.aoa_rad) * cl_eff * spd * 0.62 * rho * lerpf(0.48, 1.0, avg_wing) / j.mass_ratio)
	var max_g := float(j.spec.get("max_g", 9.5)) * lerpf(0.65, 1.0, avg_wing)
	var max_lat_acc := max_g * GRAVITY
	if lift_accel.length() > max_lat_acc:
		lift_accel = lift_accel.normalized() * max_lat_acc

	var side_accel := -right * (v_rgt * (2.4 * rho / j.mass_ratio))
	# Trim lift drops out when deeply stalled / in Cobra so aircraft sinks realistically if held too slow!
	var cobra_trim_fade := clampf(1.0 - maxf(0.0, abs_aoa - 0.55) * 0.95, 0.18, 1.0)
	var level_lift_ratio := clampf(spd / maxf(1.0, eff_stall_spd * 1.10), 0.0, 1.0) * (1.0 - spd_stall * 0.78) * cobra_trim_fade * lerpf(0.55, 1.0, avg_wing)
	var trim_lift := up * (GRAVITY * clampf(up.y, -0.35, 1.0) * level_lift_ratio)
	var grav_accel := Vector3(0.0, -GRAVITY, 0.0)

	# Engine thrust (dry + afterburner, degraded by fuel exhaustion & engine damage!)
	var ab_mul := 1.44 if bool(j.spec.get("is_hypersonic", false)) else 1.30
	var wing_spd_mul := 1.09 if j.wing_sweep_anim > 0.65 else 1.0
	var cd0 := float(j.spec.get("cd0", 0.020))
	var ref_top := max_s * wing_spd_mul
	var drag_at_max := cd0 * ref_top * ref_top * 0.0082
	var thr_factor := 0.06 if j.fuel <= 0.01 else (j.throttle if j.throttle <= 1.0 else lerpf(1.0, ab_mul * ab_mul, (j.throttle - 1.0) / 0.18))
	var eng_health := lerpf(0.34, 1.0, j.sub_engine)
	var thrust_acc := (drag_at_max * thr_factor * eng_health * (0.72 + 0.28 * rho)) / j.mass_ratio
	var thrust_boost := clampf(thr_factor * 38.0 * eng_health / j.mass_ratio, 0.0, 72.0)

	# Total aerodynamic drag: parasitic + PAYLOAD + induced + flat-plate Cobra braking wall + airbrake + gear!
	var gear_d := 0.018 if j.gear_down else 0.0
	var brake_d := 0.052 if j.airbrake else 0.0
	var wave_d := exp(-pow((mach_now - 1.02) / 0.14, 2.0)) * (0.004 if bool(j.spec.get("is_hypersonic", false)) else 0.009)
	var sin_a := sin(clampf(abs_aoa, 0.0, PI * 0.5))
	var cobra_wall_d := (0.28 * sin_a * sin_a) if (j.maneuver_mode and abs_aoa > 0.55) else 0.0
	var induced_d := (sin_a * sin_a) * (0.145 + (j.mass_ratio - 1.0) * 0.06) + cobra_wall_d + absf(sin(j.sideslip_rad)) * 0.045
	var payload_d := j.payload_drag * 0.026
	var total_cd := cd0 + payload_d + gear_d + brake_d + wave_d + induced_d
	var drag_acc := (total_cd * spd * spd * 0.0082 * (0.70 + 0.30 * rho)) / j.mass_ratio
	var drag_lin := (38.0 * (spd / maxf(1.0, ref_top * (ab_mul if j.afterburner else 1.0)))) * (1.0 + j.payload_drag * 0.45 + (0.65 if j.airbrake else 0.0) + (0.28 if j.gear_down else 0.0)) / j.mass_ratio

	var vel_dir := j.vel.normalized() if spd > 1.0 else fwd
	var total_acc := fwd * (thrust_acc + thrust_boost) - vel_dir * (drag_acc + drag_lin) + lift_accel + side_accel + trim_lift + grav_accel
	# Extra flat-plate deceleration during manual deep Cobra (realistic rapid airspeed bleed!)
	if j.maneuver_mode and abs_aoa > 0.65:
		var bleed := clampf((abs_aoa - 0.55) / 1.15, 0.0, 1.0) * 0.68 * spd
		total_acc -= vel_dir * bleed

	j.vel += total_acc * dt
	var new_spd := j.vel.length()
	var soft_cap := max_s * ab_mul * wing_spd_mul * 1.12
	if new_spd > soft_cap:
		j.vel = j.vel.normalized() * lerpf(new_spd, soft_cap, _exp_t(3.0, dt))
		new_spd = j.vel.length()
	elif new_spd < 42.0:
		j.vel = (j.vel + Vector3(0.0, -10.0, 0.0) * dt).normalized() * maxf(42.0, new_spd)
		new_spd = j.vel.length()
	j.speed = new_spd

	# Felt G-load along aircraft vertical axis (plus Cobra pitch-up centrifugal G!)
	var felt_acc := (total_acc - grav_accel).dot(up)
	var raw_g := clampf(felt_acc / GRAVITY + (absf(j.ang_vel.x) * 1.6 if j.cobra_phase != 0 else 0.0), -4.5, max_g + 1.2)
	j.g_load = lerpf(j.g_load, raw_g, _exp_t(8.5, dt))

	if j.g_load > 6.8:
		j.g_blackout = minf(0.85, j.g_blackout + (j.g_load - 6.8) * 0.14 * dt)
	elif j.g_load < -2.2:
		j.g_blackout = maxf(-0.75, j.g_blackout + (j.g_load + 2.2) * 0.22 * dt)
	else:
		j.g_blackout = lerpf(j.g_blackout, 0.0, _exp_t(2.6, dt))

	# Crisp thin LERX condensation vapor in high-AoA turns & manual Cobra!
	if vfx != null and abs_aoa > 0.28 and spd > 55.0:
		j.lerx_cd -= dt
		if j.lerx_cd <= 0.0:
			j.lerx_cd = 0.045 if j.cobra_phase != 0 else 0.055
			var rv := right * (absf(j.wingtip_local.x) * 0.42)
			var lsc := 0.50 if j.cobra_phase != 0 else 0.40
			vfx.spawn_smoke(j.pos - fwd * 2.0 + up * 1.1 - rv, 3, lsc, 0.30, Vector3.ZERO, 0.80)
			vfx.spawn_smoke(j.pos - fwd * 2.0 + up * 1.1 + rv, 3, lsc, 0.30, Vector3.ZERO, 0.80)

	j.pos += j.vel * dt
	j.sync_euler_from_basis()
	return _check_ground_and_bounds(j, home, rwy_y, res)


static func _check_ground_and_bounds(j: AircraftSpecs.Jet, home: Vector3, rwy_y: float, res: Dictionary) -> Dictionary:
	var surf_y := maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
	var on_home_rwy := absf(j.pos.x - home.x) < 82.0 and absf(j.pos.z - home.z) < 1220.0
	var touch_y := rwy_y + 1.8 if on_home_rwy else surf_y + 3.5

	if j.pos.y <= touch_y:
		var upright := j.up_vec().y > 0.72
		var sink_rate := -j.vel.y
		if on_home_rwy and j.gear_down and upright and j.pitch > -0.38 and sink_rate < 48.0 and j.speed < 285.0:
			j.maneuver_mode = false; j.cobra_phase = 0
			j.pos.y = rwy_y
			j.state = "servicing"; j.service_prog = 0.0; j.apu_active = true
			j.set_basis_from_euler(0.0, 0.0, 0.0)
			j.vel = Vector3(0.0, 0.0, -j.speed)
			j.chute_deployed = bool(j.spec.get("has_chute", false))
			res["event"] = "landed"
			return res
		elif on_home_rwy and upright and j.pitch > -0.45 and j.speed < 375.0:
			j.maneuver_mode = false; j.cobra_phase = 0
			j.pos.y = rwy_y + 7.0
			j.pitch = maxf(0.10, j.pitch + 0.14)
			j.set_basis_from_euler(j.pitch, j.yaw, 0.0)
			j.speed = maxf(float(j.spec["min_spd"]) * 0.92, j.speed - 65.0)
			j.vel = j.forward() * j.speed + Vector3(0.0, 18.0, 0.0)
			res["event"] = "scrape"
			res["dmg"] = 34.0
			return res
		else:
			j.pos.y = surf_y + 2.0
			res["event"] = "crash"
			res["dmg"] = 9999.0
			return res

	if j.pos.y > 7200.0:
		j.pos.y = 7200.0
		j.vel.y = minf(j.vel.y, 0.0)
	var lim := AircraftSpecs.WORLD_LIMIT
	if absf(j.pos.x) > lim:
		j.pos.x = clampf(j.pos.x, -lim, lim)
		j.vel.x = -signf(j.pos.x) * absf(j.vel.x) * 0.35
	if absf(j.pos.z) > lim:
		j.pos.z = clampf(j.pos.z, -lim, lim)
		j.vel.z = -signf(j.pos.z) * absf(j.vel.z) * 0.35
	return res
