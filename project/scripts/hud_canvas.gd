class_name HudCanvas
extends Control

# ============================================================================
# 2D Fighter Jet Vector HUD & RWR/Radar Canvas
# - Pitch ladder, bank arc, boresight gun cross, real Velocity Vector (FPM)
# - Live AoA arc / Pugachev's Cobra indicator & G-LOC blackout/redout vignette
# - Mini aircraft subsystem damage & pylon loadout + CG balance silhouette
# - 3D->2D air/ground markers, true-velocity gun lead pipper, CCIP, off-screen
#   incoming missile chevrons, and rotating 360 deg RWR/Radar scope
# ============================================================================

var game_ref = null


func _draw() -> void:
	if game_ref == null or not game_ref.running:
		return
	var sz := get_viewport_rect().size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.5
	var font := ThemeDB.fallback_font

	if game_ref.sam_active and game_ref.player_sam != null:
		_draw_sam_hud(sz, cx, cy, font)
		return

	if game_ref.player_jet == null:
		return
	var p: AircraftSpecs.Jet = game_ref.player_jet
	var cam: Camera3D = game_ref.cam
	var st: SettingsManager = game_ref.settings
	var hud_col := Color(0.26, 0.96, 0.56, 0.90) if p.faction == "RU" else Color(0.28, 0.86, 1.0, 0.90)
	if p.cobra_phase != 0:
		hud_col = Color(0.96, 0.48, 1.0, 0.95)
	elif p.maneuver_mode:
		hud_col = Color(0.86, 0.56, 1.0, 0.92)

	# 1. G-LOC Blackout / Redout & Battle Damage Screen Vignette
	if absf(p.g_blackout) > 0.04:
		var a := clampf(absf(p.g_blackout) * 0.52, 0.0, 0.48)
		var vc := Color(0.0, 0.0, 0.0, a) if p.g_blackout > 0.0 else Color(0.65, 0.04, 0.04, a)
		draw_rect(Rect2(0, 0, sz.x, sz.y), vc, true)
	if p.damage_flash > 0.01:
		var da := clampf(p.damage_flash * 0.55, 0.0, 0.40)
		draw_rect(Rect2(0, 0, sz.x, sz.y), Color(0.92, 0.10, 0.08, da), false, 24.0)

	# 2. Smooth War Thunder-Style Mouse Aim Cursor + Tether Line (ONLY in mouse_kb mode!)
	if st.control_mode == "mouse_kb" and not st.is_action_held("camera_freelook") and p.state == "flying":
		var mpos: Vector2 = get_viewport().get_meta("test_mouse_pos", get_viewport().get_mouse_position())
		var nose_tmp := p.pos + p.forward() * 1200.0
		if not cam.is_position_behind(nose_tmp):
			var np_tmp := cam.unproject_position(nose_tmp)
			if np_tmp.distance_to(mpos) > 18.0:
				draw_dashed_line(np_tmp, mpos, Color(1.0, 1.0, 1.0, 0.24), 1.1, 7.0)
		draw_arc(mpos, 15.0, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, 0.42), 2.6)
		draw_arc(mpos, 15.0, 0.0, TAU, 28, Color(0.95, 0.98, 1.0, 0.84), 1.5)
		draw_circle(mpos, 2.0, Color.WHITE)

	# 3. Artificial Horizon, Pitch Ladder & Bank Arc (rotated with true aircraft roll!)
	if game_ref.cam_mode <= 2 and p.state != "dead":
		_draw_pitch_ladder(cx, cy, p, hud_col, font)

	# 4. Nose Boresight Watermark / Gun Cross (projected along p.forward()!)
	var nose_w := p.pos + p.forward() * 1200.0
	var nose_p := Vector2(cx, cy)
	if not cam.is_position_behind(nose_w):
		nose_p = cam.unproject_position(nose_w)
	if nose_p.x > 20 and nose_p.x < sz.x - 20 and nose_p.y > 20 and nose_p.y < sz.y - 20:
		var sh_c := Color(0.0, 0.0, 0.0, 0.45)
		draw_line(nose_p + Vector2(-18, 1), nose_p + Vector2(-5, 1), sh_c, 3.2)
		draw_line(nose_p + Vector2(5, 1), nose_p + Vector2(18, 1), sh_c, 3.2)
		draw_line(nose_p + Vector2(-18, 0), nose_p + Vector2(-5, 0), hud_col, 2.0)
		draw_line(nose_p + Vector2(5, 0), nose_p + Vector2(18, 0), hud_col, 2.0)
		draw_line(nose_p + Vector2(-5, 0), nose_p + Vector2(0, 5), hud_col, 2.0)
		draw_line(nose_p + Vector2(5, 0), nose_p + Vector2(0, 5), hud_col, 2.0)
		draw_circle(nose_p, 1.8, hud_col)

	# 5. Real Velocity Vector / Flight Path Marker (shows AoA separation & Cobra!)
	if p.state == "flying" and p.speed > 35.0:
		var vel_w := p.pos + p.vel.normalized() * 1200.0
		if not cam.is_position_behind(vel_w):
			var fp := cam.unproject_position(vel_w)
			fp.x = clampf(fp.x, 42.0, sz.x - 42.0)
			fp.y = clampf(fp.y, 68.0, sz.y - 82.0)
			var fpm_c := Color(0.95, 0.98, 0.42, 0.85) if p.cobra_phase != 0 else Color(hud_col.r, hud_col.g, hud_col.b, 0.72)
			draw_arc(fp, 7.5, 0.0, TAU, 18, fpm_c, 1.7)
			draw_line(fp + Vector2(-16, 0), fp + Vector2(-7.5, 0), fpm_c, 1.7)
			draw_line(fp + Vector2(7.5, 0), fp + Vector2(16, 0), fpm_c, 1.7)
			draw_line(fp + Vector2(0, -14), fp + Vector2(0, -7.5), fpm_c, 1.7)
			if fp.distance_to(nose_p) > 26.0 and fp.distance_to(nose_p) < 520.0:
				draw_dashed_line(nose_p, fp, Color(fpm_c.r, fpm_c.g, fpm_c.b, 0.36), 1.2, 6.0)

	# 6. Vertical AoA & G-Load Bar beside center HUD (lights up during Pugachev's Cobra!)
	var aoa_deg := rad_to_deg(p.aoa_rad)
	var bar_x := cx - 195.0
	var bar_h := 116.0
	var bar_top := cy - bar_h * 0.5
	draw_line(Vector2(bar_x, bar_top), Vector2(bar_x, bar_top + bar_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.32), 2.0)
	var aoa_norm := clampf(absf(aoa_deg) / (112.0 if p.maneuver_mode else 36.0), 0.0, 1.0)
	var aoa_col := Color(0.98, 0.42, 1.0) if p.cobra_phase != 0 else (Color(0.88, 0.56, 1.0) if p.maneuver_mode else (Color(1.0, 0.30, 0.22) if absf(aoa_deg) > 26.0 else (Color(1.0, 0.82, 0.22) if absf(aoa_deg) > 15.0 else hud_col)))
	draw_line(Vector2(bar_x, bar_top + bar_h), Vector2(bar_x, bar_top + bar_h * (1.0 - aoa_norm)), aoa_col, 4.0)
	var txt_sh := Color(0.0, 0.0, 0.0, 0.62)
	var aoa_txt := "α %+.0f°" % aoa_deg
	var g_txt := "%.1f G" % p.g_load
	var gload_col := Color(1.0, 0.38, 0.28) if p.g_load > 7.5 else hud_col
	draw_string(font, Vector2(bar_x - 53, bar_top - 5), aoa_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, txt_sh)
	draw_string(font, Vector2(bar_x - 54, bar_top - 6), aoa_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, aoa_col)
	draw_string(font, Vector2(bar_x - 53, bar_top + bar_h + 16), g_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, txt_sh)
	draw_string(font, Vector2(bar_x - 54, bar_top + bar_h + 15), g_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, gload_col)

	# Flight Mode Indicator Pill (FBW Normal vs Manual Supermaneuverable / Cobra!)
	if int(p.spec.get("cobra_tier", 0)) > 0:
		var mode_txt := "⚡ УА ОТКЛ" if p.maneuver_mode else "🛡 ЭДСУ"
		var mode_bg := Color(0.22, 0.04, 0.28, 0.72) if p.maneuver_mode else Color(0.03, 0.10, 0.16, 0.58)
		var mode_bd := Color(0.95, 0.45, 1.0, 0.82) if p.maneuver_mode else Color(0.30, 0.85, 0.65, 0.55)
		draw_rect(Rect2(bar_x - 62, bar_top + bar_h + 24, 78, 18), mode_bg, true)
		draw_rect(Rect2(bar_x - 62, bar_top + bar_h + 24, 78, 18), mode_bd, false, 1.1)
		draw_string(font, Vector2(bar_x - 56, bar_top + bar_h + 37), mode_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mode_bd)

	if p.cobra_phase != 0:
		var c_txt := "🐍 РУЧНАЯ КОБРА · AoA %.0f°" % absf(aoa_deg)
		draw_rect(Rect2(cx - 122, cy - 131, 244, 26), Color(0.10, 0.02, 0.15, 0.72), true)
		draw_rect(Rect2(cx - 122, cy - 131, 244, 26), Color(0.98, 0.45, 1.0, 0.80), false, 1.4)
		draw_string(font, Vector2(cx - 108, cy - 112), c_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.60, 1.0))
	elif p.maneuver_mode:
		draw_rect(Rect2(cx - 118, cy - 131, 236, 22), Color(0.10, 0.03, 0.16, 0.58), true)
		draw_rect(Rect2(cx - 118, cy - 131, 236, 22), Color(0.86, 0.48, 1.0, 0.65), false, 1.1)
		draw_string(font, Vector2(cx - 108, cy - 116), "⚡ СВЕРХМАНЁВР · УА БЕЗ ОГР.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.66, 1.0))
	if p.stall_factor > 0.42:
		draw_rect(Rect2(cx - 82, cy + 108, 164, 24), Color(0.18, 0.02, 0.02, 0.72), true)
		draw_string(font, Vector2(cx - 64, cy + 126), "⚠ СВАЛИВАНИЕ!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.30, 0.22))

	# Heading compass tape top-center below score bar
	_draw_compass_tape(cx, 66.0, p, hud_col, font)

	# 7. Seeker Reticles (IR / ARH / TGP Ground Lock)
	if p.selected_wpn == 1 or p.selected_wpn == 2:
		var is_locked: bool = game_ref.locked_target != null and game_ref.lock_progress >= 0.80
		var r_col := Color(1.0, 0.24, 0.24, 0.94) if is_locked else (Color(0.98, 0.82, 0.18, 0.46) if p.selected_wpn == 1 else Color(0.96, 0.42, 0.42, 0.42))
		var rad := 135.0 if p.selected_wpn == 1 else 120.0
		draw_arc(nose_p, rad, 0.0, TAU, 44, r_col, 2.3 if is_locked else 1.4)
		if game_ref.locked_target != null and not is_locked:
			draw_arc(nose_p, rad - 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(game_ref.lock_progress / 0.80, 0.0, 1.0), 32, Color(1.0, 0.85, 0.2, 0.88), 2.5)
	elif p.selected_wpn == 3:
		var g_locked: bool = game_ref.locked_ground_target != null and game_ref.ground_lock_prog >= 0.65
		var g_col := Color(0.24, 1.0, 0.54, 0.92) if g_locked else Color(0.98, 0.72, 0.18, 0.55)
		draw_rect(Rect2(nose_p.x - 92, nose_p.y - 66, 184, 132), g_col, false, 1.8)

	# 8. CCIP Bomb Impact Reticle (FAB / Mk-82)
	if p.selected_wpn == 4 and p.state == "flying" and game_ref.ccip_valid:
		if not cam.is_position_behind(game_ref.ccip_impact_pos):
			var cp := cam.unproject_position(game_ref.ccip_impact_pos)
			if cp.x > 10 and cp.x < sz.x - 10 and cp.y > 10 and cp.y < sz.y - 10:
				var ccip_col := Color(0.22, 0.98, 0.46, 0.92)
				draw_dashed_line(nose_p + Vector2(0, 8), cp, Color(0.22, 0.96, 0.45, 0.52), 1.6, 8.0)
				draw_arc(cp, 21.0, 0.0, TAU, 32, ccip_col, 2.2)
				draw_circle(cp, 3.0, ccip_col)
				draw_line(cp + Vector2(-28, 0), cp + Vector2(-11, 0), ccip_col, 2.0)
				draw_line(cp + Vector2(11, 0), cp + Vector2(28, 0), ccip_col, 2.0)
				draw_line(cp + Vector2(0, -28), cp + Vector2(0, -11), ccip_col, 2.0)
				draw_line(cp + Vector2(0, 11), cp + Vector2(0, 28), ccip_col, 2.0)
				var ccip_d := p.pos.distance_to(game_ref.ccip_impact_pos) / 1000.0
				draw_string(font, cp + Vector2(24, 5), "CCIP %.1fкм" % ccip_d, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ccip_col)

	# 9. Home Airfield Marker
	var home_pos: Vector3 = AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US
	if not cam.is_position_behind(home_pos):
		var bp := cam.unproject_position(home_pos + Vector3(0, 48, 0))
		if bp.x > 20 and bp.x < sz.x - 20 and bp.y > 20 and bp.y < sz.y - 20:
			draw_rect(Rect2(bp.x - 9, bp.y - 9, 18, 18), Color(0.28, 0.94, 0.50), false, 1.8)
			draw_string(font, bp + Vector2(-34, -13), "ВПП %.1fкм" % (p.pos.distance_to(home_pos) / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.35, 0.96, 0.56))

	# 10. Ground Targets ([ЗСУ], [ЗРК], [РЛС], [СКЛАД], [ВПП]) — decluttered for clean sky!
	for gt in game_ref.ground_targets:
		if not gt["alive"]: continue
		var gpos: Vector3 = gt["pos"]
		if cam.is_position_behind(gpos): continue
		var gp := cam.unproject_position(gpos + Vector3(0, 14, 0))
		if gp.x < -25 or gp.x > sz.x + 25 or gp.y < -25 or gp.y > sz.y + 25: continue
		var is_ally_g: bool = String(gt["faction"]) == p.faction
		var d_g := p.pos.distance_to(gpos)
		if is_ally_g and d_g > 2500.0: continue
		if not is_ally_g and d_g > 9000.0 and p.selected_wpn < 3: continue
		var is_glk: bool = (gt == game_ref.locked_ground_target and game_ref.ground_lock_prog >= 0.65 and p.selected_wpn == 3)
		var kind := String(gt["kind"])
		var gcol := Color(0.28, 0.78, 1.0, 0.46) if is_ally_g else (Color(0.22, 1.0, 0.45) if is_glk else (Color(1.0, 0.38, 0.24, 0.84) if kind == "AAA" else Color(1.0, 0.66, 0.20, 0.80)))
		var sz_b := 13.0 if is_glk else (7.5 if is_ally_g else 8.5)
		draw_rect(Rect2(gp.x - sz_b, gp.y - sz_b, sz_b * 2.0, sz_b * 2.0), gcol, false, 2.1 if is_glk else 1.2)
		if is_glk:
			draw_string(font, gp + Vector2(-50, -18), "[ GROUND LOCK ]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, gcol)
		var hp_r := clampf(float(gt["hp"]) / maxf(1.0, float(gt["max_hp"])), 0.0, 1.0)
		if hp_r < 0.99 and not is_ally_g:
			draw_rect(Rect2(gp.x - 14, gp.y - sz_b - 6, 28, 3), Color(0, 0, 0, 0.65), true)
			draw_rect(Rect2(gp.x - 14, gp.y - sz_b - 6, 28 * hp_r, 3), Color(1.0, 0.32, 0.18), true)
		if (not is_ally_g and d_g < 7200.0) or is_glk or p.selected_wpn >= 3:
			draw_string(font, gp + Vector2(-30, 19), "%s %.1f" % [String(gt["tag"]), d_g / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, gcol)

	# 11. Aircraft 3D->2D Markers + True-Velocity Gun Lead Pipper
	var rdr_mul := 1.0 if bool(game_ref.radar_alive.get(p.faction, true)) else 0.60
	for j in game_ref.jets:
		if j == p or j.state != "flying": continue
		var is_ally: bool = (j.faction == p.faction)
		var d_m := p.pos.distance_to(j.pos)
		if not is_ally:
			var vis_r := 44000.0 * rdr_mul * pow(AircraftSpecs.effective_rcs(j), 1.35)
			if d_m > vis_r: continue
		if cam.is_position_behind(j.pos):
			# Subtle off-screen chevron for locked enemy target!
			if j == game_ref.locked_target:
				var rel: Vector3 = cam.global_transform.basis.inverse() * (j.pos - cam.global_position)
				var ang := atan2(-rel.y, rel.x)
				var ep := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * minf(cx - 48.0, cy - 68.0)
				draw_circle(ep, 6.0, Color(1.0, 0.25, 0.25, 0.90))
			continue
		var sp := cam.unproject_position(j.pos)
		if sp.x < -30 or sp.x > sz.x + 30 or sp.y < -30 or sp.y > sz.y + 30:
			continue
		var is_lk: bool = (j == game_ref.locked_target and game_ref.lock_progress >= 0.80)
		var is_sel: bool = (j == game_ref.locked_target)
		var col := Color(0.28, 0.78, 1.0) if is_ally else (Color(1.0, 0.20, 0.20) if is_lk else (Color(1.0, 0.78, 0.22) if is_sel else Color(1.0, 0.44, 0.38)))
		if is_ally:
			draw_rect(Rect2(sp.x - 8, sp.y - 8, 16, 16), col, false, 1.5)
		else:
			var r := 16.0 if is_lk else (14.0 if is_sel else 11.0)
			var pts := PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)])
			draw_polyline(pts, col, 2.4 if is_lk else 1.5)
			# True velocity-vector ballistic lead pipper (< 2.8 km)
			if d_m < 2800.0:
				var b_spd := p.speed + 1550.0
				var tof := d_m / maxf(400.0, b_spd)
				var lead_w: Vector3 = j.pos + j.vel * tof
				if not cam.is_position_behind(lead_w):
					var lp := cam.unproject_position(lead_w)
					draw_dashed_line(sp, lp, Color(1.0, 0.92, 0.26, 0.38), 1.0, 5.0)
					draw_arc(lp, 9.0, 0.0, TAU, 18, Color(1.0, 0.92, 0.22, 0.94), 1.9)
					draw_circle(lp, 2.0, Color(1.0, 0.95, 0.35))
			var jhp := clampf(j.hp / maxf(1.0, j.max_hp), 0.0, 1.0)
			if jhp < 0.99:
				draw_rect(Rect2(sp.x - 16, sp.y - r - 7, 32, 3), Color(0, 0, 0, 0.6), true)
				draw_rect(Rect2(sp.x - 16, sp.y - r - 7, 32 * jhp, 3), col, true)
		var show_lbl := is_lk or is_sel or (d_m < (6000.0 if is_ally else 8500.0))
		if show_lbl:
			draw_string(font, sp + Vector2(-34, 21), "%s %.1fкм" % [String(j.spec["name"]), d_m / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
		if is_lk:
			draw_string(font, sp + Vector2(-22, -19), "LOCK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.22, 0.22))

	# 12. Incoming Missile Screen-Edge Warning Diamonds
	for m in game_ref.missiles:
		if not game_ref._missile_targets_jet(m, p): continue
		var mpos: Vector3 = m["pos"]
		var mc := Color(1.0, 0.20, 0.18, 0.95) if String(m["seeker"]) == "ARH" else Color(1.0, 0.86, 0.16, 0.95)
		if not cam.is_position_behind(mpos):
			var mp := cam.unproject_position(mpos)
			if mp.x > 16 and mp.x < sz.x - 16 and mp.y > 16 and mp.y < sz.y - 16:
				draw_arc(mp, 10.0, 0.0, TAU, 14, mc, 2.2)
				draw_string(font, mp + Vector2(12, 4), "MSL %.1f" % (p.pos.distance_to(mpos) / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mc)
				continue
		var rel := cam.global_transform.basis.inverse() * (mpos - cam.global_position)
		var ang := atan2(-rel.y, rel.x)
		var rad_e := minf(cx - 56.0, cy - 72.0)
		var ep := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * rad_e
		var dir_v := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir_v.y, dir_v.x)
		draw_colored_polygon(PackedVector2Array([ep + dir_v * 10.0, ep - dir_v * 6.0 + perp * 7.0, ep - dir_v * 6.0 - perp * 7.0]), mc)

	# 13. Compact Mini Aircraft Subsystem & Pylon Diagram (tucked cleanly above slim telemetry!)
	_draw_aircraft_status_widget(Vector2(92.0, sz.y - 208.0), p, font)

	# 14. Compact Bottom-Right Rotating 360° RWR / Radar Scope
	_draw_rwr_scope(Vector2(sz.x - 74.0, sz.y - 74.0), 60.0, p, rdr_mul, font)


func _draw_pitch_ladder(cx: float, cy: float, p: AircraftSpecs.Jet, col: Color, font: Font) -> void:
	var c_dim := Color(col.r, col.g, col.b, 0.28)
	var pitch_deg := rad_to_deg(p.pitch)
	var roll := -p.bank
	var cr := cos(roll); var sr := sin(roll)
	var px_per_deg := 5.6
	for deg in range(-60, 65, 10):
		var dy := (pitch_deg - float(deg)) * px_per_deg
		if absf(dy) > 125.0: continue
		var half_w := 88.0 if deg == 0 else 40.0
		var gap := 26.0
		var tick := 0.0 if deg == 0 else (6.0 if deg > 0 else -6.0)
		var rot_pt := func(lx: float, ly: float) -> Vector2:
			return Vector2(cx + lx * cr - ly * sr, cy + lx * sr + ly * cr)
		var line_c := Color(col.r, col.g, col.b, 0.46) if deg == 0 else c_dim
		draw_line(rot_pt.call(-half_w, dy), rot_pt.call(-gap, dy), line_c, 1.5 if deg == 0 else 1.0)
		draw_line(rot_pt.call(gap, dy), rot_pt.call(half_w, dy), line_c, 1.5 if deg == 0 else 1.0)
		if deg != 0:
			draw_line(rot_pt.call(-half_w, dy), rot_pt.call(-half_w, dy + tick), line_c, 1.2)
			draw_line(rot_pt.call(half_w, dy), rot_pt.call(half_w, dy + tick), line_c, 1.2)
			if absf(dy) < 110.0:
				var lp: Vector2 = rot_pt.call(half_w + 6.0, dy + 4.0)
				draw_string(font, lp, "%d" % deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c_dim)


func _draw_compass_tape(cx: float, y: float, p: AircraftSpecs.Jet, col: Color, font: Font) -> void:
	var f := p.forward()
	var hdg_deg := posmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)
	var w := 200.0
	var pill := Rect2(cx - w * 0.5 - 8.0, y - 16.0, w + 16.0, 23.0)
	draw_rect(pill, Color(0.02, 0.04, 0.08, 0.44), true)
	draw_rect(pill, Color(col.r, col.g, col.b, 0.32), false, 1.0)
	draw_line(Vector2(cx - w * 0.5, y), Vector2(cx + w * 0.5, y), Color(col.r, col.g, col.b, 0.62), 1.4)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, y + 1), Vector2(cx - 5, y + 8), Vector2(cx + 5, y + 8)]), col)
	var base := int(floor(hdg_deg / 15.0)) * 15
	for off in range(-45, 60, 15):
		var d := posmod(base + off, 360)
		var delta := wrapf(float(d) - hdg_deg, -180.0, 180.0)
		var tx := cx + delta * 2.5
		if tx < cx - w * 0.5 or tx > cx + w * 0.5: continue
		draw_line(Vector2(tx, y - 5), Vector2(tx, y), Color(col.r, col.g, col.b, 0.72), 1.3)
		var lbl := "N" if d == 0 else ("E" if d == 90 else ("S" if d == 180 else ("W" if d == 270 else "%02d" % (d / 10))))
		draw_string(font, Vector2(tx - 5, y - 7), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.0, 0.0, 0.0, 0.68))
		draw_string(font, Vector2(tx - 6, y - 8), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _sub_col(val: float) -> Color:
	if val > 0.75: return Color(0.24, 0.94, 0.50, 0.88)
	if val > 0.45: return Color(0.98, 0.80, 0.18, 0.92)
	if val > 0.22: return Color(1.0, 0.44, 0.14, 0.95)
	return Color(1.0, 0.16, 0.16, 0.98)


func _draw_aircraft_status_widget(ctr: Vector2, p: AircraftSpecs.Jet, font: Font) -> void:
	# Subtle dark glass backdrop for subsystem damage & pylon station diagram
	var bg := Rect2(ctr.x - 82, ctr.y - 44, 164, 96)
	draw_rect(bg, Color(0.02, 0.05, 0.10, 0.72), true)
	draw_rect(bg, Color(0.28, 0.56, 0.80, 0.42), false, 1.2)

	# Stylized top-down War Thunder fighter damage silhouette (per-zone colors + SEVERED stubs + fire pulse!)
	var c_fus := _sub_col(p.hp / maxf(1.0, p.max_hp))
	var c_nose := _sub_col(p.sub_nose)
	var c_wl := _sub_col(p.sub_wing_l)
	var c_wr := _sub_col(p.sub_wing_r)
	var c_engl := _sub_col(p.sub_engine_l)
	var c_engr := _sub_col(p.sub_engine_r)
	var c_tail := _sub_col(minf(p.sub_tail, p.sub_controls))
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.014)

	var oy := ctr.y - 4.0
	# Nose radome cone
	draw_colored_polygon(PackedVector2Array([
		Vector2(ctr.x, oy - 31), Vector2(ctr.x + 5.5, oy - 14), Vector2(ctr.x - 5.5, oy - 14)
	]), c_nose)
	# Center fuselage
	draw_colored_polygon(PackedVector2Array([
		Vector2(ctr.x - 5.5, oy - 14), Vector2(ctr.x + 5.5, oy - 14), Vector2(ctr.x + 7, oy + 16), Vector2(ctr.x - 7, oy + 16)
	]), c_fus)
	# Left wing (short jagged stub + dark red dashed outline when PHYSICALLY TORN OFF!)
	if p.wing_l_torn:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x - 6, oy - 8), Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 15, oy + 9), Vector2(ctr.x - 7, oy + 8)
		]), Color(0.28, 0.06, 0.05, 0.92))
		draw_line(Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 15, oy + 9), Color(1.0, 0.42, 0.08, pulse), 2.2)
		draw_dashed_line(Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 42, oy + 8), Color(0.85, 0.22, 0.18, 0.42), 1.2, 4.0)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x - 6, oy - 8), Vector2(ctr.x - 42, oy + 8), Vector2(ctr.x - 40, oy + 14), Vector2(ctr.x - 7, oy + 8)
		]), c_wl)
	# Right wing
	if p.wing_r_torn:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x + 6, oy - 8), Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 15, oy + 9), Vector2(ctr.x + 7, oy + 8)
		]), Color(0.28, 0.06, 0.05, 0.92))
		draw_line(Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 15, oy + 9), Color(1.0, 0.42, 0.08, pulse), 2.2)
		draw_dashed_line(Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 42, oy + 8), Color(0.85, 0.22, 0.18, 0.42), 1.2, 4.0)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x + 6, oy - 8), Vector2(ctr.x + 42, oy + 8), Vector2(ctr.x + 40, oy + 14), Vector2(ctr.x + 7, oy + 8)
		]), c_wr)
	# Tail horizontal stabilizers / vertical fin
	if p.tail_torn:
		draw_dashed_line(Vector2(ctr.x - 6, oy + 16), Vector2(ctr.x - 20, oy + 24), Color(0.95, 0.24, 0.18, 0.48), 1.2, 3.5)
		draw_dashed_line(Vector2(ctr.x + 6, oy + 16), Vector2(ctr.x + 20, oy + 24), Color(0.95, 0.24, 0.18, 0.48), 1.2, 3.5)
		draw_line(Vector2(ctr.x - 6, oy + 16), Vector2(ctr.x + 6, oy + 16), Color(1.0, 0.44, 0.08, pulse), 2.0)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x - 6, oy + 15), Vector2(ctr.x - 20, oy + 23), Vector2(ctr.x - 18, oy + 26), Vector2(ctr.x - 6, oy + 22)
		]), c_tail)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x + 6, oy + 15), Vector2(ctr.x + 20, oy + 23), Vector2(ctr.x + 18, oy + 26), Vector2(ctr.x + 6, oy + 22)
		]), c_tail)
	# Twin L/R engine boxes (matches individual sub_engine_l / sub_engine_r health!)
	draw_rect(Rect2(ctr.x - 6, oy + 16, 5.2, 9), c_engl, true)
	draw_rect(Rect2(ctr.x + 0.8, oy + 16, 5.2, 9), c_engr, true)
	# Live flashing fire indicator dot right on each burning local spot!
	var hs_f := maxf(4.5, absf(p.wingtip_local.x))
	for fsp in p.fire_spots:
		var flp: Vector3 = fsp["local"]
		var fx := ctr.x + clampf(flp.x / hs_f, -0.92, 0.92) * 38.0
		var fy := oy + clampf(flp.z / 12.0, -0.85, 0.92) * 24.0
		draw_circle(Vector2(fx, fy), 4.2 + pulse * 1.4, Color(1.0, 0.36, 0.04, 0.55 * pulse))
		draw_circle(Vector2(fx, fy), 2.4, Color(1.0, 0.84, 0.22, 0.95))

	# Pylon station dots showing EVERY carried/fired missile/bomb on left vs right wing!
	var hs := maxf(4.5, absf(p.wingtip_local.x))
	for st in p.stations:
		var frac := clampf(float(st["arm_x"]) / hs, -0.95, 0.95)
		var px := ctr.x + frac * 42.0
		var py := oy + 12.0 + absf(frac) * 5.0
		var cnt := int(st["count"])
		var sk := String(st["slot"])
		var dcol := Color(0.98, 0.84, 0.22) if sk == "ir" else (Color(1.0, 0.34, 0.30) if sk == "arh" else (Color(0.28, 0.88, 1.0) if sk == "kab" else Color(0.36, 0.96, 0.48)))
		if cnt > 0:
			draw_circle(Vector2(px, py), 3.0 if cnt == 1 else 3.8, dcol)
		else:
			draw_arc(Vector2(px, py), 2.5, 0.0, TAU, 10, Color(0.55, 0.60, 0.68, 0.42), 1.0)

	# Live CG / Wing Asymmetry Balance Bar (L <---*---> R)
	var by := ctr.y + 37.0
	draw_line(Vector2(ctr.x - 46, by), Vector2(ctr.x + 46, by), Color(0.55, 0.72, 0.88, 0.50), 2.0)
	draw_line(Vector2(ctr.x, by - 4), Vector2(ctr.x, by + 4), Color(0.85, 0.92, 1.0, 0.65), 1.4)
	var cg_x := ctr.x + clampf(p.cg_offset_norm, -1.0, 1.0) * 44.0
	var cg_c := Color(0.28, 0.96, 0.54) if absf(p.cg_offset_norm) < 0.08 else (Color(1.0, 0.78, 0.22) if absf(p.cg_offset_norm) < 0.38 else Color(1.0, 0.28, 0.22))
	draw_circle(Vector2(cg_x, by), 4.2, cg_c)
	draw_string(font, Vector2(ctr.x - 62, by + 4), "Л", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.86, 0.96))
	draw_string(font, Vector2(ctr.x + 52, by + 4), "П", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.86, 0.96))
	draw_string(font, Vector2(ctr.x - 76, ctr.y - 31), "+%dкг" % int(p.payload_mass_kg), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.80, 0.90, 0.98))
	if p.fuel_leak > 0.01:
		draw_string(font, Vector2(ctr.x + 28, ctr.y - 31), "УТЕЧКА!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.36, 0.22))


func _draw_rwr_scope(r_ctr: Vector2, r_rad: float, p: AircraftSpecs.Jet, rdr_mul: float, font: Font) -> void:
	draw_circle(r_ctr, r_rad, Color(0.015, 0.055, 0.095, 0.86))
	for k in [0.33, 0.66, 1.0]:
		draw_arc(r_ctr, r_rad * k, 0.0, TAU, 40, Color(0.24, 0.74, 0.96, 0.30), 1.2)
	draw_line(r_ctr + Vector2(-r_rad, 0), r_ctr + Vector2(r_rad, 0), Color(0.24, 0.74, 0.96, 0.22), 1.0)
	draw_line(r_ctr + Vector2(0, -r_rad), r_ctr + Vector2(0, r_rad), Color(0.24, 0.74, 0.96, 0.22), 1.0)
	draw_string(font, r_ctr + Vector2(-18, -r_rad + 12), "СПО", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.84, 1.0, 0.65))

	var fwd := p.forward()
	var hdg := atan2(fwd.x, -fwd.z)
	var ch := cos(-hdg); var sh := sin(-hdg)
	var r_range := 13500.0

	for gt in game_ref.ground_targets:
		if not gt["alive"] or String(gt["faction"]) == p.faction: continue
		var gpos: Vector3 = gt["pos"]
		var v := Vector2(((gpos.x - p.pos.x) * ch - (gpos.z - p.pos.z) * sh) / r_range, ((gpos.x - p.pos.x) * sh + (gpos.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 6.0)
		var c := Color(1.0, 0.32, 0.20) if String(gt["kind"]) == "AAA" else Color(1.0, 0.66, 0.18)
		draw_rect(Rect2(pt.x - 2.3, pt.y - 2.3, 4.6, 4.6), c, true)

	for j in game_ref.jets:
		if j.state == "dead": continue
		if j != p and j.faction != p.faction:
			var rdr_lim := 16500.0 * rdr_mul * pow(AircraftSpecs.effective_rcs(j), 1.45)
			if p.pos.distance_to(j.pos) > rdr_lim: continue
		var v := Vector2(((j.pos.x - p.pos.x) * ch - (j.pos.z - p.pos.z) * sh) / r_range, ((j.pos.x - p.pos.x) * sh + (j.pos.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 6.0)
		var c := Color(0.28, 0.96, 0.48) if j == p else (Color(0.26, 0.78, 1.0) if j.faction == p.faction else Color(1.0, 0.25, 0.25))
		draw_circle(pt, 4.0 if j == p else 3.2, c)

	for m in game_ref.missiles:
		var mp: Vector3 = m["pos"]
		var v := Vector2(((mp.x - p.pos.x) * ch - (mp.z - p.pos.z) * sh) / r_range, ((mp.x - p.pos.x) * sh + (mp.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 6.0)
		if game_ref._missile_targets_jet(m, p):
			var ang := atan2(pt.y - r_ctr.y, pt.x - r_ctr.x)
			var ac := Color(1.0, 0.20, 0.20) if String(m["seeker"]) == "ARH" else Color(1.0, 0.86, 0.16)
			draw_arc(r_ctr, r_rad - 3.0, ang - 0.30, ang + 0.30, 10, ac, 3.5)
		draw_circle(pt, 2.5, Color(1.0, 0.88, 0.2) if String(m["seeker"]) == "IR" else Color(1.0, 0.35, 0.35))


func _draw_sam_hud(sz: Vector2, cx: float, cy: float, font: Font) -> void:
	var sam: Dictionary = game_ref.player_sam
	var sam_pos: Vector3 = sam["pos"]
	var sam_fac: String = String(sam["faction"])
	var cam: Camera3D = game_ref.cam
	var scol := Color(0.24, 0.98, 0.56) if sam_fac == "RU" else Color(0.28, 0.86, 1.0)

	var z_tier: int = int(game_ref.sam_zoom_tier)
	var z_labels := ["1× ОБЗОР", "3× ПРИЦЕЛ", "6× ОПТИКА", "12× FLIR"]
	var rad_m: float = float(game_ref.get_sam_radar_range_m())
	var has_gun: bool = bool(game_ref.sam_spec.get("has_gun", false))
	var gun_m: float = float(game_ref.sam_spec.get("gun_range", 0.0)) if has_gun else 0.0
	if z_tier > 0 or game_ref.sam_zoom:
		var ztxt: String = z_labels[clampi(z_tier if z_tier > 0 else 2, 0, 3)]
		draw_rect(Rect2(cx - 280, cy - 190, 560, 380), Color(scol.r, scol.g, scol.b, 0.44), false, 2.0)
		draw_string(font, Vector2(cx - 270, cy - 168), "%s  |  РЛС %.0f км (%s)" % [ztxt, rad_m / 1000.0, "АКТИВНА" if game_ref.sam_radar_on else "ЗАСАДА"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, scol)

	draw_line(Vector2(cx - 34, cy), Vector2(cx - 10, cy), scol, 2.0)
	draw_line(Vector2(cx + 10, cy), Vector2(cx + 34, cy), scol, 2.0)
	draw_line(Vector2(cx, cy - 34), Vector2(cx, cy - 10), scol, 2.0)
	draw_line(Vector2(cx, cy + 10), Vector2(cx, cy + 34), scol, 2.0)
	draw_circle(Vector2(cx, cy), 2.5, scol)

	if game_ref.sam_wpn < 2:
		var is_lk: bool = game_ref.locked_target != null and game_ref.lock_progress >= 0.72 and game_ref.sam_radar_on
		var rc := Color(1.0, 0.24, 0.24, 0.94) if is_lk else Color(scol.r, scol.g, scol.b, 0.48)
		draw_arc(Vector2(cx, cy), 132.0 if game_ref.sam_wpn == 0 else 148.0, 0.0, TAU, 44, rc, 2.4 if is_lk else 1.4)
	else:
		draw_arc(Vector2(cx, cy), 58.0, 0.0, TAU, 32, Color(1.0, 0.86, 0.24, 0.68), 1.6)

	for j in game_ref.jets:
		if j.state != "flying": continue
		var is_ally: bool = (j.faction == sam_fac)
		var d_m := sam_pos.distance_to(j.pos)
		var alt_j := maxf(0.0, j.pos.y - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z)))
		var low_m: bool = alt_j < 95.0
		if not is_ally:
			var vis_lim := (rad_m * pow(AircraftSpecs.effective_rcs(j), 0.55)) if game_ref.sam_radar_on else 14000.0
			if low_m: vis_lim = maxf(9500.0, gun_m * 1.8)
			if d_m > vis_lim: continue
		if cam.is_position_behind(j.pos): continue
		var sp := cam.unproject_position(j.pos)
		if sp.x < -30 or sp.x > sz.x + 30 or sp.y < -30 or sp.y > sz.y + 30: continue
		var is_lk: bool = (j == game_ref.locked_target and game_ref.lock_progress >= 0.72 and game_ref.sam_radar_on)
		var col := Color(0.25, 0.78, 1.0) if is_ally else (Color(1.0, 0.22, 0.22) if is_lk else (Color(1.0, 0.78, 0.22) if low_m else Color(1.0, 0.45, 0.38)))
		if is_ally:
			draw_rect(Rect2(sp.x - 8, sp.y - 8, 16, 16), col, false, 1.5)
		else:
			var r := 18.0 if is_lk else 12.0
			draw_polyline(PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)]), col, 2.4 if is_lk else 1.6)
			if has_gun and d_m < gun_m:
				var lead_w: Vector3 = j.pos + j.vel * (d_m / 1850.0)
				if not cam.is_position_behind(lead_w):
					draw_arc(cam.unproject_position(lead_w), 10.0, 0.0, TAU, 20, Color(1.0, 0.92, 0.24, 0.92), 1.9)
		var alt_m := int(alt_j)
		draw_string(font, sp + Vector2(-46, 24), "%s %.1fкм H:%dм" % [String(j.spec["name"]), d_m / 1000.0, alt_m], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
		if is_lk:
			draw_string(font, sp + Vector2(-42, -20), "[ ЗАХВАТ ЗУР! ]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.22, 0.22))
		elif not is_ally and low_m:
			draw_string(font, sp + Vector2(-56, -20), "НИЗКО <95м (БЕЙ ЗСУ [2]!)" if has_gun else "НИЗКО <95м (ПОМЕХИ ЗЕМЛИ)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.82, 0.22))

	var r_rad := 78.0
	var r_ctr := Vector2(sz.x - r_rad - 14.0, sz.y - r_rad - 14.0)
	draw_circle(r_ctr, r_rad, Color(0.01, 0.07, 0.05, 0.88))
	for k in [0.33, 0.66, 1.0]:
		draw_arc(r_ctr, r_rad * k, 0.0, TAU, 44, Color(0.22, 0.92, 0.52, 0.34), 1.2)
	draw_line(r_ctr + Vector2(-r_rad, 0), r_ctr + Vector2(r_rad, 0), Color(0.22, 0.92, 0.52, 0.24), 1.0)
	draw_line(r_ctr + Vector2(0, -r_rad), r_ctr + Vector2(0, r_rad), Color(0.22, 0.92, 0.52, 0.24), 1.0)
	draw_string(font, r_ctr + Vector2(-24, -r_rad + 12), "%.0f км" % (rad_m / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 1.0, 0.68, 0.82))
	if game_ref.sam_radar_on:
		var sw_a: float = game_ref.sam_radar_sweep
		draw_line(r_ctr, r_ctr + Vector2(sin(sw_a), -cos(sw_a)) * (r_rad - 2.0), Color(0.28, 1.0, 0.56, 0.85), 2.2)
	var look_a: float = -game_ref.sam_yaw
	draw_line(r_ctr, r_ctr + Vector2(sin(look_a), -cos(look_a)) * (r_rad * 0.88), Color(0.95, 0.95, 0.35, 0.62), 1.8)
	var r_range := maxf(26000.0, rad_m)
	for j in game_ref.jets:
		if j.state != "flying": continue
		if j.faction != sam_fac:
			var alt_r := maxf(0.0, j.pos.y - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z)))
			if not game_ref.sam_radar_on or alt_r < 95.0: continue
			if sam_pos.distance_to(j.pos) > rad_m * pow(AircraftSpecs.effective_rcs(j), 0.55): continue
		var v := Vector2((j.pos.x - sam_pos.x) / r_range, (j.pos.z - sam_pos.z) / r_range)
		if v.length() > 1.0: v = v.normalized()
		draw_circle(r_ctr + v * (r_rad - 6.0), 3.8, Color(0.28, 0.82, 1.0) if j.faction == sam_fac else Color(1.0, 0.25, 0.25))
	for m in game_ref.missiles:
		var mp: Vector3 = m["pos"]
		var v := Vector2((mp.x - sam_pos.x) / r_range, (mp.z - sam_pos.z) / r_range)
		if v.length() > 1.0: v = v.normalized()
		draw_circle(r_ctr + v * (r_rad - 6.0), 2.6, Color(1.0, 0.88, 0.20))
	draw_circle(r_ctr, 4.0, Color(0.24, 1.0, 0.52))
