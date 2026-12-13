class_name HudCanvas
extends Control

# ============================================================================
# SKY STRIKE 3D 2.0 — STRICT TACTICAL MILITARY 2D VECTOR HUD & RADAR CANVAS
# - Zero per-frame closure allocations (inlined rotation transforms)
# - Shadow-backed crisp avionics typography over bright sunlit desert sand
# - Framed digital SPD / ALT / HDG readouts flanking center sight
# - Dynamic Color Palette: Crisp NVG Emerald (Normal) & Caution Amber/Red (Stall/G)
# - Machined L-shaped corner brackets, subsystem damage widget, RWR & SAM sweep
# ============================================================================

var game_ref = null

const SH_COL := Color(0.0, 0.0, 0.0, 0.72)
const BG_DARK := Color(0.030, 0.036, 0.046, 0.80)
const BG_SCOPE := Color(0.022, 0.029, 0.036, 0.88)
const STEEL_LINE := Color(0.32, 0.37, 0.44, 0.65)
const AMBER_ACC := Color(0.92, 0.68, 0.20, 0.94)
const HUD_RED := Color(1.0, 0.28, 0.18, 0.98)


func _draw_urban_hud(sz: Vector2, cx: float, cy: float, font: Font) -> void:
	var uc = game_ref.urban_combat
	var usum: Dictionary = uc.get_hud_summary()
	var pu: Dictionary = usum.get("player", {})
	var is_tank: bool = (String(game_ref.game_role) == "tank")
	var opt_m: int = int(usum.get("optic_mode", 0))
	var cam: Camera3D = game_ref.cam
	var pfac: String = String(game_ref.selected_faction)

	# Thermal green optical vignette in Tank 8x gunner sight
	if is_tank and opt_m == 3:
		draw_rect(Rect2(0, 0, sz.x, sz.y), Color(0.06, 0.34, 0.14, 0.24), true)
	if is_tank and opt_m >= 1:
		# Circular optical scope mask edge & War Thunder ballistic mil-dot ticks!
		draw_arc(Vector2(cx, cy), minf(cx, cy) * 0.88, 0.0, TAU, 48, Color(0.02, 0.04, 0.03, 0.86), 28.0)
		var rc := Color(0.28, 0.98, 0.48, 0.92) if opt_m == 3 else Color(0.10, 0.12, 0.10, 0.92)
		draw_line(Vector2(cx - 140, cy), Vector2(cx - 12, cy), rc, 1.5)
		draw_line(Vector2(cx + 12, cy), Vector2(cx + 140, cy), rc, 1.5)
		draw_line(Vector2(cx, cy - 90), Vector2(cx, cy - 10), rc, 1.5)
		draw_line(Vector2(cx, cy + 10), Vector2(cx, cy + 120), rc, 1.5)
		for ti in range(1, 5):
			var ty := cy + float(ti) * 22.0
			draw_line(Vector2(cx - 14 + float(ti) * 2.0, ty), Vector2(cx + 14 - float(ti) * 2.0, ty), rc, 1.4)
			_draw_txt_sh(font, Vector2(cx + 18, ty + 4), "%d00м" % (ti * 2), 10, rc)
		draw_circle(Vector2(cx, cy), 2.5, Color(1.0, 0.25, 0.18, 0.95))
	elif is_tank:
		# 3rd-person War Thunder tank chase reticle
		draw_arc(Vector2(cx, cy), 14.0, 0.0, TAU, 24, Color(0.0, 0.0, 0.0, 0.60), 2.8)
		draw_arc(Vector2(cx, cy), 14.0, 0.0, TAU, 24, Color(0.95, 0.92, 0.72, 0.90), 1.5)
		draw_circle(Vector2(cx, cy), 2.0, Color(1.0, 0.82, 0.22))
	else:
		# Tactical FPS dynamic crosshair (expands with recoil/bloom, tightens on ADS/crouch!)
		var bloom_px := clampf(float(usum.get("spread_bloom", 0.0)) * 420.0, 0.0, 26.0)
		var gap := lerpf(10.0, 2.5, uc.ads_t) + bloom_px
		var ln := lerpf(10.0, 6.0, uc.ads_t)
		var cc := Color(0.32, 0.98, 0.62, 0.92)
		draw_line(Vector2(cx - gap - ln, cy), Vector2(cx - gap, cy), cc, 1.6)
		draw_line(Vector2(cx + gap, cy), Vector2(cx + gap + ln, cy), cc, 1.6)
		draw_line(Vector2(cx, cy - gap - ln), Vector2(cx, cy - gap), cc, 1.6)
		draw_line(Vector2(cx, cy + gap), Vector2(cx, cy + gap + ln), cc, 1.6)
		draw_circle(Vector2(cx, cy), 1.8, Color(1.0, 0.30, 0.22, 0.95) if uc.ads_t > 0.4 else cc)

	# Hitmarker (X) + Ballistic Callout (HEADSHOT / ПРОБИТИЕ / РИКОШЕТ)
	var hm_t := float(usum.get("hitmarker_t", 0.0))
	if hm_t > 0.0:
		var hm_k := String(usum.get("hitmarker_kind", "hit"))
		var hm_col := Color(1.0, 0.95, 0.90, clampf(hm_t * 5.0, 0.0, 1.0))
		if hm_k == "headshot" or hm_k == "kill":
			hm_col = Color(1.0, 0.24, 0.18, clampf(hm_t * 5.0, 0.0, 1.0))
		elif hm_k == "ricochet":
			hm_col = Color(0.95, 0.78, 0.25, clampf(hm_t * 5.0, 0.0, 1.0))
		var h0 := 6.0; var h1 := 14.0 if hm_k in ["headshot", "kill"] else 11.0
		draw_line(Vector2(cx - h1, cy - h1), Vector2(cx - h0, cy - h0), hm_col, 2.2)
		draw_line(Vector2(cx + h0, cy - h0), Vector2(cx + h1, cy - h1), hm_col, 2.2)
		draw_line(Vector2(cx - h1, cy + h1), Vector2(cx - h0, cy + h0), hm_col, 2.2)
		draw_line(Vector2(cx + h0, cy + h0), Vector2(cx + h1, cy + h1), hm_col, 2.2)
	var hc_t := float(usum.get("hit_callout_t", 0.0))
	if hc_t > 0.0:
		var hc_txt := String(usum.get("hit_callout_txt", ""))
		var hc_col := Color(1.0, 0.30, 0.22, clampf(hc_t * 2.0, 0.0, 1.0)) if "HEADSHOT" in hc_txt or "КРИТ" in hc_txt else Color(0.95, 0.85, 0.40, clampf(hc_t * 2.0, 0.0, 1.0))
		_draw_txt_sh(font, Vector2(cx - 65, cy + 28), hc_txt, 11, hc_col, HORIZONTAL_ALIGNMENT_CENTER, 130.0)

	# Blood / Damage screen vignette when player takes fire!
	var df := float(usum.get("dmg_flash", 0.0))
	if df > 0.0:
		var ba := clampf(df * 0.85, 0.0, 0.42)
		var bcol := Color(0.78, 0.04, 0.04, ba)
		draw_rect(Rect2(0, 0, sz.x, 34), bcol, true)
		draw_rect(Rect2(0, sz.y - 34, sz.x, 34), bcol, true)
		draw_rect(Rect2(0, 34, 34, sz.y - 68), bcol, true)
		draw_rect(Rect2(sz.x - 34, 34, 34, sz.y - 68), bcol, true)

	# Compact top-right Killfeed (player-like callsigns!)
	var kf: Array = usum.get("killfeed", [])
	for kfi in range(kf.size()):
		var kfd: Dictionary = kf[kfi]
		var ky := 68.0 + float(kfi) * 20.0
		var kcol := Color(0.42, 0.96, 0.62, 0.95) if bool(kfd.get("ally_kill", true)) else Color(1.0, 0.38, 0.30, 0.95)
		var hs_s := " [HS]" if bool(kfd.get("hs", false)) else ""
		_draw_txt_sh(font, Vector2(sz.x - 290.0, ky), "%s [%s]%s  ▸  %s" % [String(kfd["killer"]), String(kfd["wpn"]), hs_s, String(kfd["victim"])], 10, kcol, HORIZONTAL_ALIGNMENT_RIGHT, 268.0)

	# Bottom-left Infantry Weapon, HP & Ballistics Card
	if not is_tank and not pu.is_empty():
		var card_r := Rect2(22.0, sz.y - 114.0, 255.0, 90.0)
		draw_rect(card_r, BG_SCOPE, true)
		draw_rect(card_r, STEEL_LINE, false, 1.3)
		_draw_brackets(card_r, AMBER_ACC, 7.0, 1.5)
		var sp_w: Dictionary = pu.get("spec", {})
		var w_slot := int(usum.get("wpn_slot", 0))
		var w_lbl := String(sp_w.get("weapon_name", "M4 / АКМ")) if w_slot == 0 else String(sp_w.get("at_name", "РПГ-7"))
		var mode_lbl := "ОДИН." if bool(usum.get("semi", false)) else "АВТО"
		var stance_lbl := "ПРИСЕД" if bool(usum.get("crouch", false)) else ("СПРИНТ" if bool(usum.get("sprint", false)) else "СТОЯ")
		var hp_v := int(round(float(pu.get("hp", 100.0))))
		var mhp_v := maxi(1, int(round(float(pu.get("max_hp", 100.0)))))
		var hp_frac := clampf(float(hp_v) / float(mhp_v), 0.0, 1.0)
		_draw_txt_sh(font, Vector2(32.0, sz.y - 94.0), "HP %d / %d  ·  %s" % [hp_v, mhp_v, w_lbl], 10, Color(0.36, 0.96, 0.56) if hp_frac > 0.4 else Color(1.0, 0.34, 0.28))
		draw_rect(Rect2(32.0, sz.y - 88.0, 232.0 * hp_frac, 4.0), Color(0.28, 0.90, 0.52) if hp_frac > 0.4 else Color(0.96, 0.28, 0.24), true)
		_draw_txt_sh(font, Vector2(32.0, sz.y - 62.0), "ПАТРОНЫ: %d / %d  ·  %s" % [int(pu.get("mag", 0)), int(pu.get("max_mag", 30)), mode_lbl], 11, Color(0.92, 0.95, 0.92))
		_draw_txt_sh(font, Vector2(32.0, sz.y - 40.0), "%s  ·  [SPACE] ПРЫЖОК  [B] РЕЖИМ  [C] ПРИСЕД" % stance_lbl, 9, Color(0.72, 0.78, 0.82))
		var rld := float(pu.get("reload_t", 0.0))
		if rld > 0.0:
			draw_rect(Rect2(32.0, sz.y - 31.0, 232.0 * clampf(1.0 - rld / 2.3, 0.0, 1.0), 3.0), AMBER_ACC, true)

	# 3D IFF markers over live city tanks, infantry & overhead jets!
	if cam != null and not pu.is_empty():
		var ppos := Vector3(pu["pos"])
		for u in uc.units:
			if not bool(u["alive"]) or bool(u["is_player"]): continue
			var up := Vector3(u["pos"]) + Vector3(0.0, 3.4 if String(u["kind"]) == "tank" else 2.2, 0.0)
			var d := ppos.distance_to(up)
			if d > 850.0 or cam.is_position_behind(up): continue
			var sp2 := cam.unproject_position(up)
			var ally := (String(u["faction"]) == pfac)
			var mc := Color(0.28, 0.82, 1.0, 0.88) if ally else Color(1.0, 0.30, 0.24, 0.92)
			var r := 7.0 if String(u["kind"]) == "tank" else 4.5
			draw_rect(Rect2(sp2.x - r, sp2.y - r, r * 2.0, r * 2.0), mc, false, 1.6)
			if d < 420.0:
				_draw_txt_sh(font, sp2 + Vector2(-28, -r - 4), "%s %.0fм" % [String(u.get("callsign", u["spec"]["name"])).left(12), d], 9, mc)
		# Overhead friendly/enemy aircraft markers!
		for j in game_ref.jets:
			if j.state != "flying" or cam.is_position_behind(j.pos): continue
			var dj := ppos.distance_to(j.pos)
			if dj > 18000.0: continue
			var jp2 := cam.unproject_position(j.pos)
			var jcol := Color(0.32, 0.90, 1.0, 0.78) if j.faction == pfac else Color(1.0, 0.45, 0.20, 0.82)
			draw_arc(jp2, 6.0, 0.0, TAU, 12, jcol, 1.3)
			_draw_txt_sh(font, jp2 + Vector2(8, 3), "%s %.1fкм" % [String(j.spec["name"]).left(9), dj / 1000.0], 9, jcol)

		# Compact tactical city mini-radar (bottom-right)
		var rad_r := 76.0
		var rctr := Vector2(sz.x - rad_r - 22.0, sz.y - rad_r - 22.0)
		draw_circle(rctr, rad_r, BG_SCOPE)
		draw_arc(rctr, rad_r, 0.0, TAU, 36, AMBER_ACC, 1.8)
		draw_arc(rctr, rad_r * 0.5, 0.0, TAU, 24, STEEL_LINE, 1.0)
		var pyaw := float(uc.cam_yaw)
		var cyw := cos(-pyaw); var syw := sin(-pyaw)
		for u in uc.units:
			if not bool(u["alive"]) or bool(u["is_player"]): continue
			var rel := Vector3(u["pos"]) - ppos
			var rx := (rel.x * cyw - rel.z * syw) / 480.0
			var rz := (rel.x * syw + rel.z * cyw) / 480.0
			var v2 := Vector2(rx, rz)
			if v2.length() > 0.94: v2 = v2.normalized() * 0.94
			var dot_c := Color(0.28, 0.86, 1.0) if String(u["faction"]) == pfac else Color(1.0, 0.28, 0.22)
			draw_circle(rctr + v2 * rad_r, 3.6 if String(u["kind"]) == "tank" else 2.2, dot_c)
		draw_circle(rctr, 3.5, Color(0.36, 1.0, 0.54))
		_draw_txt_sh(font, rctr + Vector2(-36, -rad_r - 6), "ГОРОД · 480м", 10, AMBER_ACC)


func _draw_txt_sh(font: Font, pos: Vector2, txt: String, fsize: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, pos + Vector2(1.0, 1.0), txt, align, width, fsize, SH_COL)
	draw_string(font, pos, txt, align, width, fsize, col)


func _draw_brackets(r: Rect2, col: Color, seg: float = 8.0, w: float = 1.6) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.position.x + r.size.x
	var y1 := r.position.y + r.size.y
	# Top-left
	draw_line(Vector2(x0, y0 + seg), Vector2(x0, y0), col, w)
	draw_line(Vector2(x0, y0), Vector2(x0 + seg, y0), col, w)
	# Top-right
	draw_line(Vector2(x1 - seg, y0), Vector2(x1, y0), col, w)
	draw_line(Vector2(x1, y0), Vector2(x1, y0 + seg), col, w)
	# Bottom-left
	draw_line(Vector2(x0, y1 - seg), Vector2(x0, y1), col, w)
	draw_line(Vector2(x0, y1), Vector2(x0 + seg, y1), col, w)
	# Bottom-right
	draw_line(Vector2(x1 - seg, y1), Vector2(x1, y1), col, w)
	draw_line(Vector2(x1, y1), Vector2(x1, y1 - seg), col, w)


func _draw() -> void:
	if game_ref == null or not game_ref.running:
		return
	var sz := get_viewport_rect().size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.5
	var font := ThemeDB.fallback_font

	if game_ref.game_role in ["tank", "infantry"] and not game_ref.sandbox_mode and game_ref.urban_combat != null:
		_draw_urban_hud(sz, cx, cy, font)
		return

	if game_ref.sam_active and game_ref.player_sam != null:
		_draw_sam_hud(sz, cx, cy, font)
		return

	if game_ref.player_jet == null:
		return
	var p: AircraftSpecs.Jet = game_ref.player_jet
	var cam: Camera3D = game_ref.cam
	var st: SettingsManager = game_ref.settings

	# Strict masculine fighter-avionics phosphor color (ZERO neon pink/purple!)
	var hud_col := Color(0.24, 0.96, 0.50, 0.92) if p.faction == "RU" else Color(0.32, 0.88, 0.96, 0.92)

	# 1. G-LOC Blackout / Redout & Battle Damage Screen Vignette
	if absf(p.g_blackout) > 0.04:
		var a := clampf(absf(p.g_blackout) * 0.52, 0.0, 0.48)
		var vc := Color(0.0, 0.0, 0.0, a) if p.g_blackout > 0.0 else Color(0.62, 0.04, 0.03, a)
		draw_rect(Rect2(0, 0, sz.x, sz.y), vc, true)
	if p.damage_flash > 0.01:
		var da := clampf(p.damage_flash * 0.55, 0.0, 0.42)
		draw_rect(Rect2(0, 0, sz.x, sz.y), Color(0.88, 0.10, 0.06, da), false, 22.0)

	# 2. Smooth War Thunder-Style Mouse Aim Cursor + Tether Line (ONLY in mouse_kb mode!)
	if st.control_mode == "mouse_kb" and not st.is_action_held("camera_freelook") and p.state == "flying":
		var mpos: Vector2 = get_viewport().get_meta("test_mouse_pos", get_viewport().get_mouse_position())
		var nose_tmp := p.pos + p.forward() * 1200.0
		if not cam.is_position_behind(nose_tmp):
			var np_tmp := cam.unproject_position(nose_tmp)
			if np_tmp.distance_to(mpos) > 18.0:
				draw_dashed_line(np_tmp, mpos, Color(1.0, 1.0, 1.0, 0.24), 1.1, 7.0)
		draw_arc(mpos, 15.0, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, 0.55), 2.8)
		draw_arc(mpos, 15.0, 0.0, TAU, 28, Color(0.94, 0.96, 0.98, 0.88), 1.5)
		draw_line(mpos + Vector2(-20, 0), mpos + Vector2(-12, 0), Color(0.94, 0.96, 0.98, 0.72), 1.3)
		draw_line(mpos + Vector2(12, 0), mpos + Vector2(20, 0), Color(0.94, 0.96, 0.98, 0.72), 1.3)
		draw_circle(mpos, 1.8, Color.WHITE)

	# 3. Artificial Horizon & Pitch Ladder (zero-alloc inline rotation!)
	if game_ref.cam_mode <= 2 and p.state != "dead":
		_draw_pitch_ladder(cx, cy, p, hud_col, font)

	# 4. Nose Boresight Watermark / Gun Cross (shadow-backed for blazing sand clarity!)
	var nose_w := p.pos + p.forward() * 1200.0
	var nose_p := Vector2(cx, cy)
	if not cam.is_position_behind(nose_w):
		nose_p = cam.unproject_position(nose_w)
	if nose_p.x > 20.0 and nose_p.x < sz.x - 20.0 and nose_p.y > 20.0 and nose_p.y < sz.y - 20.0:
		var sh_o := Vector2(1.0, 1.0)
		draw_line(nose_p + Vector2(-20, 0) + sh_o, nose_p + Vector2(-6, 0) + sh_o, SH_COL, 3.2)
		draw_line(nose_p + Vector2(6, 0) + sh_o, nose_p + Vector2(20, 0) + sh_o, SH_COL, 3.2)
		draw_line(nose_p + Vector2(-6, 0) + sh_o, nose_p + Vector2(0, 6) + sh_o, SH_COL, 3.0)
		draw_line(nose_p + Vector2(6, 0) + sh_o, nose_p + Vector2(0, 6) + sh_o, SH_COL, 3.0)
		draw_line(nose_p + Vector2(-20, 0), nose_p + Vector2(-6, 0), hud_col, 2.0)
		draw_line(nose_p + Vector2(6, 0), nose_p + Vector2(20, 0), hud_col, 2.0)
		draw_line(nose_p + Vector2(-6, 0), nose_p + Vector2(0, 6), hud_col, 2.0)
		draw_line(nose_p + Vector2(6, 0), nose_p + Vector2(0, 6), hud_col, 2.0)
		draw_circle(nose_p, 1.8, hud_col)

	# 5. Real Velocity Vector / Flight Path Marker (FPM)
	if p.state == "flying" and p.speed > 35.0:
		var vel_w := p.pos + p.vel.normalized() * 1200.0
		if not cam.is_position_behind(vel_w):
			var fp := cam.unproject_position(vel_w)
			fp.x = clampf(fp.x, 42.0, sz.x - 42.0)
			fp.y = clampf(fp.y, 76.0, sz.y - 82.0)
			var fpm_c := Color(hud_col.r, hud_col.g, hud_col.b, 0.82)
			draw_arc(fp + Vector2(1, 1), 7.5, 0.0, TAU, 18, SH_COL, 2.6)
			draw_arc(fp, 7.5, 0.0, TAU, 18, fpm_c, 1.7)
			draw_line(fp + Vector2(-17, 0), fp + Vector2(-7.5, 0), fpm_c, 1.7)
			draw_line(fp + Vector2(7.5, 0), fp + Vector2(17, 0), fpm_c, 1.7)
			draw_line(fp + Vector2(0, -14), fp + Vector2(0, -7.5), fpm_c, 1.7)
			if fp.distance_to(nose_p) > 26.0 and fp.distance_to(nose_p) < 520.0:
				draw_dashed_line(nose_p, fp, Color(fpm_c.r, fpm_c.g, fpm_c.b, 0.42), 1.2, 6.0)

	# 6. AAA Scrolling IAS Speed Tape (left) & AGL Altitude Tape (right) + AoA / VSI
	var aoa_deg := rad_to_deg(p.aoa_rad)
	var bar_h := 132.0
	var bar_top := cy - bar_h * 0.5
	var lx := cx - 194.0
	var rx := cx + 194.0

	# Left Scrolling IAS Speed Tape
	var spd_kmh := p.kmh()
	var spd_tape_r := Rect2(lx - 86.0, bar_top, 74.0, bar_h)
	draw_rect(spd_tape_r, Color(0.024, 0.032, 0.044, 0.42), true)
	draw_line(Vector2(spd_tape_r.end.x, bar_top), Vector2(spd_tape_r.end.x, bar_top + bar_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.58), 1.6)
	var base_k := int(floor(spd_kmh / 100.0)) * 100
	for k_off in range(-400, 500, 100):
		var kv := base_k + k_off
		if kv < 0: continue
		var ky := cy - (float(kv) - spd_kmh) * 0.22
		if ky >= bar_top + 4.0 and ky <= bar_top + bar_h - 4.0:
			draw_line(Vector2(spd_tape_r.end.x - 9.0, ky), Vector2(spd_tape_r.end.x, ky), Color(hud_col.r, hud_col.g, hud_col.b, 0.72), 1.4)
			if absf(ky - cy) > 16.0:
				_draw_txt_sh(font, Vector2(spd_tape_r.position.x + 6.0, ky + 3.5), "%d" % kv, 9, Color(hud_col.r, hud_col.g, hud_col.b, 0.72))

	# Left AoA bar
	draw_line(Vector2(lx, bar_top), Vector2(lx, bar_top + bar_h), SH_COL, 4.0)
	draw_line(Vector2(lx, bar_top), Vector2(lx, bar_top + bar_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.36), 1.8)
	var aoa_norm := clampf(absf(aoa_deg) / 36.0, 0.0, 1.0)
	var aoa_col := Color(1.0, 0.28, 0.20) if absf(aoa_deg) > 26.0 else (Color(0.98, 0.78, 0.20) if absf(aoa_deg) > 15.0 else hud_col)
	draw_line(Vector2(lx, bar_top + bar_h), Vector2(lx, bar_top + bar_h * (1.0 - aoa_norm)), aoa_col, 3.6)

	var aoa_txt := "AoA %+.0f°" % aoa_deg
	var g_txt := "%.1f G" % p.g_load
	var gload_col := Color(1.0, 0.32, 0.20) if p.g_load > 7.5 else (AMBER_ACC if p.g_load > 5.5 else hud_col)
	_draw_txt_sh(font, Vector2(lx - 84, bar_top - 7), aoa_txt, 10, aoa_col)
	_draw_txt_sh(font, Vector2(lx - 54, bar_top + bar_h + 15), g_txt, 11, gload_col)

	var spd_r := Rect2(lx - 86.0, cy - 14.0, 74.0, 28.0)
	draw_rect(spd_r, Color(0.025, 0.036, 0.052, 0.92), true)
	draw_rect(spd_r, Color(hud_col.r, hud_col.g, hud_col.b, 0.78), false, 1.3)
	draw_line(Vector2(spd_r.position.x, spd_r.position.y), Vector2(spd_r.position.x, spd_r.position.y + spd_r.size.y), hud_col, 2.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(spd_r.end.x, cy - 4.5), Vector2(spd_r.end.x + 6.0, cy), Vector2(spd_r.end.x, cy + 4.5)
	]), hud_col)
	_draw_txt_sh(font, Vector2(spd_r.position.x + 4, spd_r.position.y - 4), "IAS", 9, Color(hud_col.r, hud_col.g, hud_col.b, 0.80))
	_draw_txt_sh(font, Vector2(spd_r.position.x, cy + 5), "%d" % int(spd_kmh), 14, Color(0.96, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, spd_r.size.x)
	_draw_txt_sh(font, Vector2(spd_r.position.x, spd_r.end.y + 12), "M %.2f" % p.mach(), 10, Color(hud_col.r, hud_col.g, hud_col.b, 0.90))

	# Right Scrolling AGL Altitude Tape + VSI
	var agl_f := maxf(0.0, p.pos.y - maxf(0.0, WorldBuilder.terrain_height(p.pos.x, p.pos.z)))
	var agl_m := int(agl_f)
	var vsi := int(round(p.vel.y))
	var alt_tape_r := Rect2(rx + 12.0, bar_top, 76.0, bar_h)
	draw_rect(alt_tape_r, Color(0.024, 0.032, 0.044, 0.42), true)
	draw_line(Vector2(alt_tape_r.position.x, bar_top), Vector2(alt_tape_r.position.x, bar_top + bar_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.58), 1.6)
	var step_a := 100.0 if agl_f < 1500.0 else 500.0
	var base_a: float = floor(agl_f / step_a) * step_a
	for a_i in range(-4, 5):
		var av: float = base_a + float(a_i) * step_a
		if av < 0.0: continue
		var ay: float = cy - ((av - agl_f) / step_a) * 24.0
		if ay >= bar_top + 4.0 and ay <= bar_top + bar_h - 4.0:
			draw_line(Vector2(alt_tape_r.position.x, ay), Vector2(alt_tape_r.position.x + 9.0, ay), Color(hud_col.r, hud_col.g, hud_col.b, 0.72), 1.4)
			if absf(ay - cy) > 16.0:
				_draw_txt_sh(font, Vector2(alt_tape_r.position.x + 14.0, ay + 3.5), "%d" % int(av), 9, Color(hud_col.r, hud_col.g, hud_col.b, 0.72))

	draw_line(Vector2(rx, bar_top), Vector2(rx, bar_top + bar_h), SH_COL, 4.0)
	draw_line(Vector2(rx, bar_top), Vector2(rx, bar_top + bar_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.36), 1.8)
	var vsi_norm := clampf(p.vel.y / 120.0, -1.0, 1.0)
	var vsi_y := cy - vsi_norm * (bar_h * 0.48)
	var vsi_col := Color(1.0, 0.30, 0.20) if (agl_m < 140 and p.vel.y < -20.0) else hud_col
	draw_line(Vector2(rx, cy), Vector2(rx, vsi_y), vsi_col, 3.2)

	var alt_r := Rect2(rx + 12.0, cy - 14.0, 76.0, 28.0)
	draw_rect(alt_r, Color(0.025, 0.036, 0.052, 0.92), true)
	draw_rect(alt_r, Color(hud_col.r, hud_col.g, hud_col.b, 0.78), false, 1.3)
	draw_line(Vector2(alt_r.end.x, alt_r.position.y), Vector2(alt_r.end.x, alt_r.position.y + alt_r.size.y), hud_col, 2.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(alt_r.position.x, cy - 4.5), Vector2(alt_r.position.x - 6.0, cy), Vector2(alt_r.position.x, cy + 4.5)
	]), hud_col)
	_draw_txt_sh(font, Vector2(alt_r.position.x + 2, alt_r.position.y - 4), "AGL  M", 9, Color(hud_col.r, hud_col.g, hud_col.b, 0.80))
	_draw_txt_sh(font, Vector2(alt_r.position.x, cy + 5), "%d" % agl_m, 14, Color(0.96, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, alt_r.size.x)
	_draw_txt_sh(font, Vector2(alt_r.position.x + 2, alt_r.end.y + 12), "%+d м/с" % vsi, 10, vsi_col)
	_draw_txt_sh(font, Vector2(rx + 12, bar_top - 7), "РУД %d%%" % int(clampf(p.throttle * 100.0, 0.0, 118.0)), 10, AMBER_ACC if p.afterburner else Color(hud_col.r, hud_col.g, hud_col.b, 0.84))

	# 6b. Dynamic Launch Zone (DLZ) Vertical Bar when AAM target locked!
	if (p.selected_wpn == 1 or p.selected_wpn == 2) and game_ref.locked_target != null and game_ref.fcs_dlz_rmax > 100.0:
		var dlz_x := rx + 104.0
		var dlz_h := 124.0
		var dlz_top := cy - dlz_h * 0.5
		var rmax: float = game_ref.fcs_dlz_rmax
		var rne: float = game_ref.fcs_dlz_rne
		var rmin: float = game_ref.fcs_dlz_rmin
		var dnow: float = game_ref.fcs_dlz_dist
		var y_rne := dlz_top + dlz_h * (1.0 - clampf(rne / rmax, 0.0, 1.0))
		var y_rmin := dlz_top + dlz_h * (1.0 - clampf(rmin / rmax, 0.0, 1.0))
		var y_tgt := dlz_top + dlz_h * (1.0 - clampf(dnow / rmax, 0.0, 1.0))
		draw_line(Vector2(dlz_x, dlz_top), Vector2(dlz_x, dlz_top + dlz_h), Color(hud_col.r, hud_col.g, hud_col.b, 0.45), 1.6)
		draw_line(Vector2(dlz_x, dlz_top), Vector2(dlz_x + 9.0, dlz_top), Color(0.98, 0.78, 0.22, 0.90), 2.0) # R_max
		draw_rect(Rect2(dlz_x, y_rne, 6.0, maxf(4.0, y_rmin - y_rne)), Color(0.24, 0.96, 0.54, 0.72), true) # NEZ
		draw_line(Vector2(dlz_x, y_rmin), Vector2(dlz_x + 8.0, y_rmin), Color(1.0, 0.36, 0.24, 0.90), 1.8) # R_min
		var caret_col := Color(0.24, 1.0, 0.56) if game_ref.fcs_in_nez else (AMBER_ACC if game_ref.fcs_in_range else Color(0.84, 0.90, 0.96))
		draw_colored_polygon(PackedVector2Array([
			Vector2(dlz_x - 2.0, y_tgt), Vector2(dlz_x - 10.0, y_tgt - 4.5), Vector2(dlz_x - 10.0, y_tgt + 4.5)
		]), caret_col)
		_draw_txt_sh(font, Vector2(dlz_x - 2, dlz_top - 6), "DLZ %.0f" % (rmax / 1000.0), 9, hud_col)
		if game_ref.lock_progress >= 0.80:
			var cue_txt := "NEZ // ПУСК" if game_ref.fcs_in_nez else ("ПУСК РАЗРЕШЁН" if game_ref.fcs_in_range else "ВНЕ ЗОНЫ")
			_draw_txt_sh(font, Vector2(dlz_x - 6, dlz_top + dlz_h + 14), cue_txt, 9, caret_col)

	# Stall Center Warning Plate
	if p.stall_factor > 0.42:
		var s_rect := Rect2(cx - 96.0, cy + 108.0, 192.0, 26.0)
		draw_rect(s_rect, Color(0.18, 0.025, 0.02, 0.86), true)
		draw_rect(s_rect, Color(1.0, 0.24, 0.18, 0.75), false, 1.2)
		_draw_brackets(s_rect, Color(1.0, 0.34, 0.22, 0.98), 7.0, 1.8)
		_draw_txt_sh(font, Vector2(s_rect.position.x, s_rect.position.y + 18), "[ ! ]  СВАЛИВАНИЕ", 13, Color(1.0, 0.32, 0.22), HORIZONTAL_ALIGNMENT_CENTER, s_rect.size.x)

	# Top Compass Tape cleanly positioned between Score Strip (6..30) and Alert Strip (76..98)!
	_draw_compass_tape(cx, 54.0, p, hud_col, font)

	# 7. Seeker Reticles (IR / ARH / TGP Ground Lock)
	if p.selected_wpn == 1 or p.selected_wpn == 2:
		var is_locked: bool = game_ref.locked_target != null and game_ref.lock_progress >= 0.80
		var r_col := Color(1.0, 0.24, 0.20, 0.96) if is_locked else (Color(0.96, 0.76, 0.20, 0.54) if p.selected_wpn == 1 else Color(0.96, 0.40, 0.34, 0.48))
		var rad := 135.0 if p.selected_wpn == 1 else 120.0
		draw_arc(nose_p, rad, 0.0, TAU, 44, Color(0, 0, 0, 0.32), 3.0 if is_locked else 2.0)
		draw_arc(nose_p, rad, 0.0, TAU, 44, r_col, 2.2 if is_locked else 1.3)
		if game_ref.locked_target != null and not is_locked:
			draw_arc(nose_p, rad - 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(game_ref.lock_progress / 0.80, 0.0, 1.0), 32, AMBER_ACC, 2.6)
	elif p.selected_wpn == 3:
		var g_locked: bool = game_ref.locked_ground_target != null and game_ref.ground_lock_prog >= 0.65
		var g_col := Color(0.24, 0.98, 0.52, 0.94) if g_locked else Color(0.95, 0.70, 0.18, 0.62)
		var g_r := Rect2(nose_p.x - 92.0, nose_p.y - 66.0, 184.0, 132.0)
		draw_rect(g_r, Color(g_col.r, g_col.g, g_col.b, 0.26), false, 1.0)
		_draw_brackets(g_r, g_col, 18.0, 2.2)
		if g_locked and game_ref.locked_ground_target != null:
			var g_pos_w: Vector3 = game_ref.locked_ground_target["pos"]
			if not cam.is_position_behind(g_pos_w):
				var sp_g := cam.unproject_position(g_pos_w + Vector3(0, 14, 0))
				draw_dashed_line(nose_p, sp_g, Color(0.24, 0.98, 0.52, 0.42), 1.3, 6.0)
			var is_ss_hud := (String(p.spec.get("id", "")) == "su24m_ua" and String(p.spec.get("kab_id", "")) == "storm_shadow")
			var cue_g := ("STORM SHADOW // TERCOM ПУСК · TTI %.0fс" % game_ref.fcs_ground_tti) if is_ss_hud else ("КАБ // В ЗОНЕ ПУСКА · TTI %.0fс" % game_ref.fcs_ground_tti)
			if not game_ref.fcs_ground_in_range:
				cue_g = "СБЛИЗЬТЕСЬ ДЛЯ ПУСКА"
			var spi_box := Rect2(cx - 148.0, cy + 128.0, 296.0, 22.0)
			draw_rect(spi_box, Color(0.03, 0.06, 0.05, 0.84), true)
			draw_rect(spi_box, g_col, false, 1.2)
			_draw_txt_sh(font, Vector2(spi_box.position.x, spi_box.position.y + 15), cue_g, 10, g_col, HORIZONTAL_ALIGNMENT_CENTER, spi_box.size.x)

	# 8. CCIP Bomb Impact Reticle (FAB / Mk-82)
	if p.selected_wpn == 4 and p.state == "flying" and game_ref.ccip_valid:
		if not cam.is_position_behind(game_ref.ccip_impact_pos):
			var cp := cam.unproject_position(game_ref.ccip_impact_pos)
			if cp.x > 10.0 and cp.x < sz.x - 10.0 and cp.y > 10.0 and cp.y < sz.y - 10.0:
				var ccip_col := Color(0.24, 0.98, 0.48, 0.94)
				draw_dashed_line(nose_p + Vector2(0, 8), cp, Color(0.24, 0.96, 0.46, 0.56), 1.6, 8.0)
				draw_arc(cp, 21.0, 0.0, TAU, 32, SH_COL, 3.2)
				draw_arc(cp, 21.0, 0.0, TAU, 32, ccip_col, 2.0)
				draw_circle(cp, 3.0, ccip_col)
				draw_line(cp + Vector2(-29, 0), cp + Vector2(-11, 0), ccip_col, 2.0)
				draw_line(cp + Vector2(11, 0), cp + Vector2(29, 0), ccip_col, 2.0)
				draw_line(cp + Vector2(0, -29), cp + Vector2(0, -11), ccip_col, 2.0)
				draw_line(cp + Vector2(0, 11), cp + Vector2(0, 29), ccip_col, 2.0)
				var ccip_d := p.pos.distance_to(game_ref.ccip_impact_pos) / 1000.0
				_draw_txt_sh(font, cp + Vector2(26, 4), "CCIP %.1f КМ" % ccip_d, 11, ccip_col)

	# 9. Home Airfield Marker
	var home_pos: Vector3 = AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US
	if not cam.is_position_behind(home_pos):
		var bp := cam.unproject_position(home_pos + Vector3(0, 48, 0))
		if bp.x > 20.0 and bp.x < sz.x - 20.0 and bp.y > 20.0 and bp.y < sz.y - 20.0:
			var h_r := Rect2(bp.x - 9.0, bp.y - 9.0, 18.0, 18.0)
			draw_rect(h_r, Color(0.28, 0.94, 0.50, 0.42), false, 1.0)
			_draw_brackets(h_r, Color(0.32, 0.96, 0.54, 0.92), 5.0, 1.7)
			_draw_txt_sh(font, bp + Vector2(-34, -13), "ВПП %.1f КМ" % (p.pos.distance_to(home_pos) / 1000.0), 10, Color(0.36, 0.96, 0.56))

	# 10. Ground Targets ([ЗСУ], [ЗРК], [РЛС], [СКЛАД], [ВПП])
	for gt in game_ref.ground_targets:
		if not gt["alive"]: continue
		var gpos: Vector3 = gt["pos"]
		if cam.is_position_behind(gpos): continue
		var gp := cam.unproject_position(gpos + Vector3(0, 14, 0))
		if gp.x < -25.0 or gp.x > sz.x + 25.0 or gp.y < -25.0 or gp.y > sz.y + 25.0: continue
		var is_ally_g: bool = String(gt["faction"]) == p.faction
		var kind := String(gt["kind"])
		var d_g := p.pos.distance_to(gpos)
		if is_ally_g and d_g > (6500.0 if kind == "SHIP" else 2500.0): continue
		if not is_ally_g and d_g > (26000.0 if kind == "SHIP" else 9000.0) and p.selected_wpn < 3: continue
		var is_glk: bool = (gt == game_ref.locked_ground_target and game_ref.ground_lock_prog >= 0.65 and p.selected_wpn == 3)
		var gcol := Color(0.32, 0.78, 0.96, 0.58) if is_ally_g else (Color(0.24, 1.0, 0.48) if is_glk else (Color(0.20, 0.92, 1.0, 0.92) if kind == "SHIP" else (Color(1.0, 0.36, 0.22, 0.88) if kind == "AAA" else Color(0.96, 0.68, 0.20, 0.86))))
		var sz_b := 13.0 if is_glk else (10.5 if kind == "SHIP" else (7.5 if is_ally_g else 8.5))
		var gr := Rect2(gp.x - sz_b, gp.y - sz_b, sz_b * 2.0, sz_b * 2.0)
		draw_rect(gr, gcol, false, 2.0 if is_glk else (1.5 if kind == "SHIP" else 1.2))
		if kind == "SHIP":
			var d_s := sz_b * 0.65
			draw_polyline(PackedVector2Array([gp + Vector2(0, -d_s), gp + Vector2(d_s, 0), gp + Vector2(0, d_s), gp + Vector2(-d_s, 0), gp + Vector2(0, -d_s)]), gcol, 1.1, true)
		if is_glk:
			_draw_brackets(Rect2(gp.x - 17, gp.y - 17, 34, 34), gcol, 6.0, 2.0)
			_draw_txt_sh(font, gp + Vector2(-48, -21), "[ ЗАХВАТ ЦЕЛИ ]", 11, gcol)
		var hp_r := clampf(float(gt["hp"]) / maxf(1.0, float(gt["max_hp"])), 0.0, 1.0)
		if hp_r < 0.99 and not is_ally_g:
			draw_rect(Rect2(gp.x - 14, gp.y - sz_b - 6, 28, 3), Color(0, 0, 0, 0.72), true)
			draw_rect(Rect2(gp.x - 14, gp.y - sz_b - 6, 28 * hp_r, 3), Color(1.0, 0.32, 0.18), true)
		if (not is_ally_g and d_g < (18500.0 if kind == "SHIP" else 7200.0)) or is_glk or p.selected_wpn >= 3:
			_draw_txt_sh(font, gp + Vector2(-38, 19), "%s %.1f" % [String(gt["tag"]), d_g / 1000.0], 10, gcol, HORIZONTAL_ALIGNMENT_CENTER, 76.0)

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
			if j == game_ref.locked_target:
				var rel: Vector3 = cam.global_transform.basis.inverse() * (j.pos - cam.global_position)
				var ang := atan2(-rel.y, rel.x)
				var ep := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * minf(cx - 48.0, cy - 68.0)
				draw_circle(ep, 6.0, Color(1.0, 0.25, 0.20, 0.92))
			continue
		var sp := cam.unproject_position(j.pos)
		if sp.x < -30.0 or sp.x > sz.x + 30.0 or sp.y < -30.0 or sp.y > sz.y + 30.0:
			continue
		var is_lk: bool = (j == game_ref.locked_target and game_ref.lock_progress >= 0.80)
		var is_sel: bool = (j == game_ref.locked_target)
		var col := Color(0.32, 0.80, 0.98) if is_ally else (Color(1.0, 0.22, 0.18) if is_lk else (Color(0.98, 0.74, 0.20) if is_sel else Color(1.0, 0.44, 0.34)))
		if is_ally:
			_draw_brackets(Rect2(sp.x - 8, sp.y - 8, 16, 16), col, 5.0, 1.5)
		else:
			var r := 16.0 if is_lk else (14.0 if is_sel else 11.0)
			var pts := PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)])
			draw_polyline(pts, SH_COL, 3.4 if is_lk else 2.4)
			draw_polyline(pts, col, 2.2 if is_lk else 1.5)
			if is_lk:
				_draw_brackets(Rect2(sp.x - 20, sp.y - 20, 40, 40), col, 6.0, 1.8)
			# LCOS ballistic gun lead pipper with circular range-countdown arc (< 2.6 km)
			if d_m < 2600.0:
				var b_spd := p.speed + 1450.0
				var tof := d_m / maxf(400.0, b_spd)
				var lead_w: Vector3 = j.pos + j.vel * tof
				if not cam.is_position_behind(lead_w):
					var lp := cam.unproject_position(lead_w)
					draw_dashed_line(sp, lp, Color(1.0, 0.86, 0.24, 0.42), 1.0, 5.0)
					draw_arc(lp, 10.5, 0.0, TAU, 20, SH_COL, 3.0)
					var rng_frac := clampf(1.0 - d_m / 2600.0, 0.05, 1.0)
					draw_arc(lp, 10.5, -PI * 0.5, -PI * 0.5 + TAU * rng_frac, 20, Color(0.28, 0.98, 0.54, 0.95) if d_m < 1400.0 else Color(1.0, 0.88, 0.22, 0.95), 2.0)
					draw_circle(lp, 2.2, Color(1.0, 0.94, 0.35))
			var jhp := clampf(j.hp / maxf(1.0, j.max_hp), 0.0, 1.0)
			if jhp < 0.99:
				draw_rect(Rect2(sp.x - 16, sp.y - r - 7, 32, 3), Color(0, 0, 0, 0.72), true)
				draw_rect(Rect2(sp.x - 16, sp.y - r - 7, 32 * jhp, 3), col, true)
		var show_lbl := is_lk or is_sel or (d_m < (6000.0 if is_ally else 8500.0))
		if show_lbl:
			_draw_txt_sh(font, sp + Vector2(-36, 22), "%s  %.1f КМ" % [String(j.spec["name"]), d_m / 1000.0], 10, col)
		if is_lk:
			var vc_s := "Vc %+.0f" % game_ref.fcs_dlz_vc
			_draw_txt_sh(font, sp + Vector2(-36, -24), "ЗАХВАТ · %s" % vc_s, 10, Color(1.0, 0.24, 0.18))

	# 12. Incoming Missile Screen-Edge Warning Diamonds
	for m in game_ref.missiles:
		if not game_ref._missile_targets_jet(m, p): continue
		var mpos: Vector3 = m["pos"]
		var mc := Color(1.0, 0.22, 0.16, 0.96) if String(m["seeker"]) == "ARH" else Color(1.0, 0.78, 0.14, 0.96)
		if not cam.is_position_behind(mpos):
			var mp := cam.unproject_position(mpos)
			if mp.x > 16.0 and mp.x < sz.x - 16.0 and mp.y > 16.0 and mp.y < sz.y - 16.0:
				draw_arc(mp, 10.0, 0.0, TAU, 14, SH_COL, 3.2)
				draw_arc(mp, 10.0, 0.0, TAU, 14, mc, 2.2)
				_draw_txt_sh(font, mp + Vector2(12, 4), "ЗУР %.1f" % (p.pos.distance_to(mpos) / 1000.0), 10, mc)
				continue
		var rel := cam.global_transform.basis.inverse() * (mpos - cam.global_position)
		var ang := atan2(-rel.y, rel.x)
		var rad_e := minf(cx - 56.0, cy - 72.0)
		var ep := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * rad_e
		var dir_v := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir_v.y, dir_v.x)
		draw_colored_polygon(PackedVector2Array([ep + dir_v * 11.0, ep - dir_v * 6.0 + perp * 7.5, ep - dir_v * 6.0 - perp * 7.5]), mc)

	# 13. Compact Mini Aircraft Subsystem & Pylon Diagram (above slim bottom-left telemetry)
	_draw_aircraft_status_widget(Vector2(92.0, sz.y - 210.0), p, font)

	# 14. Bottom-Right Rotating 360° Tactical RWR / СПО Scope
	_draw_rwr_scope(Vector2(sz.x - 78.0, sz.y - 78.0), 64.0, p, rdr_mul, font)

	# 15. Compact Top-Right Procedural Combined Operation Checklist + Multi-Objective 3D Waypoints (or Sandbox!)
	if game_ref.sandbox_mode:
		var best_c := ""; var best_d := 1e9
		for cs in WorldBuilder.CITY_SPECS:
			var dc := Vector2(p.pos.x - float(cs[1]), p.pos.z - float(cs[2])).length()
			if dc < best_d:
				best_d = dc; best_c = String(cs[0])
		var sbr := Rect2(sz.x - 270.0, 12.0, 258.0, 44.0)
		draw_rect(sbr, Color(0.03, 0.08, 0.11, 0.78), true)
		draw_rect(sbr, Color(0.36, 0.84, 0.98, 0.65), false, 1.0)
		draw_line(sbr.position, Vector2(sbr.position.x, sbr.end.y), Color(0.36, 0.84, 0.98), 3.0)
		_draw_txt_sh(font, sbr.position + Vector2(9, 15), "☀ ПЕСОЧНИЦА · #%d (%s)" % [WorldBuilder.current_map_seed, WorldBuilder.current_biome_name], 9, Color(0.50, 0.92, 1.0))
		_draw_txt_sh(font, sbr.position + Vector2(9, 32), "%s (%.1f км) · [F6] след." % [best_c, best_d / 1000.0], 10, Color(0.94, 0.97, 0.99))
	elif game_ref.mission_mgr != null and bool(game_ref.mission_mgr.current.get("active", false)):
		var mm: Dictionary = game_ref.mission_mgr.current
		var objs: Array = mm.get("objectives", [])
		var mcol: Color = mm.get("color", AMBER_ACC)
		var prog := int(mm.get("progress", 0))
		var goal := maxi(1, int(mm.get("goal", 1)))
		var done := bool(mm.get("done", false))
		var n_rows := maxi(1, mini(3, objs.size()))
		var card_h := 40.0 + float(n_rows) * 14.0
		var card_w := 288.0
		var mr := Rect2(sz.x - card_w - 12.0, 12.0, card_w, card_h)
		draw_rect(mr, Color(0.035, 0.038, 0.044, 0.82), true)
		draw_rect(mr, Color(0.32, 0.98, 0.56, 0.75) if done else Color(mcol.r, mcol.g, mcol.b, 0.64), false, 1.0)
		draw_line(mr.position, Vector2(mr.position.x, mr.end.y), Color(0.32, 0.98, 0.56) if done else mcol, 3.0)

		var stars_s := "★".repeat(clampi(int(mm.get("stars", 1)), 1, 3))
		var bt := float(mm.get("bonus_timer", -1.0))
		var timer_s := ""
		if not done and bt > 0.0:
			timer_s = "  ⚡%d:%02d" % [int(bt) / 60, int(bt) % 60]
		var hdr := "✓ ВЫПОЛНЕНО · НОВАЯ ЧЕРЕЗ %.0fс" % maxf(0.0, game_ref.mission_mgr.next_mission_cd) if done else ("%s %s%s" % [stars_s, String(mm.get("codename", "ОПЕРАЦИЯ")), timer_s])
		_draw_txt_sh(font, mr.position + Vector2(9, 14), hdr, 9, Color(0.36, 1.0, 0.58) if done else mcol)

		# Nearest active sub-objective for compass distance/bearing
		var focus_pos: Vector3 = mm["pos"]
		var best_od := 1e12
		var drawn_wp := []
		for oi in range(mini(3, objs.size())):
			var obj: Dictionary = objs[oi]
			var odone := bool(obj.get("done", false))
			var ocol: Color = Color(0.36, 0.98, 0.56) if odone else obj.get("color", mcol)
			var opos: Vector3 = obj["pos"]
			var od_km := Vector2(opos.x - p.pos.x, opos.z - p.pos.z).length() / 1000.0
			if not odone and od_km < best_od:
				best_od = od_km; focus_pos = opos
			var mark := "✓" if odone else "▸"
			var ry := mr.position.y + 28.0 + float(oi) * 14.0
			_draw_txt_sh(font, Vector2(mr.position.x + 9.0, ry), "%s [%s] %s" % [mark, String(obj.get("tag", "")), String(obj.get("label", ""))], 9, ocol if odone else Color(0.94, 0.95, 0.97))
			_draw_txt_sh(font, Vector2(mr.end.x - 74.0, ry), "%d/%d · %.0fкм" % [int(obj.get("progress", 0)), int(obj.get("goal", 1)), od_km], 9, ocol, HORIZONTAL_ALIGNMENT_RIGHT, 66.0)
			# 3D Objective Diamond Waypoint per unfinished sub-objective!
			if not done and not odone and not cam.is_position_behind(opos):
				var wp2 := cam.unproject_position(opos)
				if wp2.x > 26.0 and wp2.x < sz.x - 26.0 and wp2.y > 26.0 and wp2.y < sz.y - 26.0:
					for prev_w in drawn_wp:
						if wp2.distance_to(prev_w) < 28.0:
							wp2.y -= 20.0
					drawn_wp.append(wp2)
					var dr := 8.5
					var pts := PackedVector2Array([wp2 + Vector2(0, -dr), wp2 + Vector2(dr, 0), wp2 + Vector2(0, dr), wp2 + Vector2(-dr, 0), wp2 + Vector2(0, -dr)])
					draw_polyline(pts, SH_COL, 3.0, true)
					draw_polyline(pts, ocol, 1.7, true)
					_draw_txt_sh(font, wp2 + Vector2(-56, -12), "★ %s %.1fКМ" % [String(obj.get("tag", "")), od_km], 9, ocol, HORIZONTAL_ALIGNMENT_CENTER, 112.0)

		var dist_km := Vector2(focus_pos.x - p.pos.x, focus_pos.z - p.pos.z).length() / 1000.0
		var brg := int(posmod(rad_to_deg(atan2(focus_pos.x - p.pos.x, -(focus_pos.z - p.pos.z))), 360.0))
		var pb := Rect2(mr.position.x + 9.0, mr.end.y - 12.0, 152.0, 6.0)
		draw_rect(pb, Color(0.08, 0.09, 0.11, 0.92), true)
		draw_rect(Rect2(pb.position.x, pb.position.y, pb.size.x * clampf(float(prog) / float(goal), 0.0, 1.0), pb.size.y), Color(0.32, 0.98, 0.56) if done else mcol, true)
		_draw_txt_sh(font, Vector2(pb.end.x + 8.0, pb.end.y), "%d/%d · %.0fкм %03d° · #%d" % [prog, goal, dist_km, brg, WorldBuilder.current_map_seed % 10000], 8, Color(0.88, 0.90, 0.93))


func _draw_pitch_ladder(cx: float, cy: float, p: AircraftSpecs.Jet, col: Color, font: Font) -> void:
	var c_dim := Color(col.r, col.g, col.b, 0.34)
	var pitch_deg := rad_to_deg(p.pitch)
	var roll := -p.bank
	var cr := cos(roll)
	var sr := sin(roll)
	var px_per_deg := 5.6
	for deg in range(-60, 65, 10):
		var dy := (pitch_deg - float(deg)) * px_per_deg
		if absf(dy) > 122.0: continue
		var half_w := 92.0 if deg == 0 else 42.0
		var gap := 26.0
		var tick := 0.0 if deg == 0 else (6.0 if deg > 0 else -6.0)
		var line_c := Color(col.r, col.g, col.b, 0.56) if deg == 0 else c_dim
		var dy_sr := dy * sr
		var dy_cr := dy * cr
		var lw := 1.6 if deg == 0 else 1.1
		var p_lo := Vector2(cx - half_w * cr - dy_sr, cy - half_w * sr + dy_cr)
		var p_li := Vector2(cx - gap * cr - dy_sr, cy - gap * sr + dy_cr)
		var p_ri := Vector2(cx + gap * cr - dy_sr, cy + gap * sr + dy_cr)
		var p_ro := Vector2(cx + half_w * cr - dy_sr, cy + half_w * sr + dy_cr)
		draw_line(p_lo, p_li, line_c, lw)
		draw_line(p_ri, p_ro, line_c, lw)
		if deg != 0:
			var t_sr := (dy + tick) * sr
			var t_cr := (dy + tick) * cr
			draw_line(p_lo, Vector2(cx - half_w * cr - t_sr, cy - half_w * sr + t_cr), line_c, 1.2)
			draw_line(p_ro, Vector2(cx + half_w * cr - t_sr, cy + half_w * sr + t_cr), line_c, 1.2)
			if absf(dy) < 106.0:
				var lx_t := half_w + 6.0
				var ly_t := dy + 4.0
				var lp := Vector2(cx + lx_t * cr - ly_t * sr, cy + lx_t * sr + ly_t * cr)
				draw_string(font, lp, "%d" % deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col.r, col.g, col.b, 0.44))


func _draw_compass_tape(cx: float, y: float, p: AircraftSpecs.Jet, col: Color, font: Font) -> void:
	var f := p.forward()
	var hdg_deg := posmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)
	var w := 230.0
	var pill := Rect2(cx - w * 0.5 - 10.0, y - 18.0, w + 20.0, 22.0)
	draw_rect(pill, Color(0.030, 0.036, 0.046, 0.72), true)
	draw_rect(pill, Color(0.32, 0.37, 0.44, 0.45), false, 1.0)
	draw_line(Vector2(cx - w * 0.5, y), Vector2(cx + w * 0.5, y), Color(col.r, col.g, col.b, 0.65), 1.3)
	var base := int(floor(hdg_deg / 15.0)) * 15
	for off in range(-45, 60, 15):
		var d := posmod(base + off, 360)
		var delta := wrapf(float(d) - hdg_deg, -180.0, 180.0)
		var tx := cx + delta * 2.65
		if tx < cx - w * 0.5 or tx > cx + w * 0.5: continue
		if absf(tx - cx) < 22.0: continue
		draw_line(Vector2(tx, y - 5), Vector2(tx, y), Color(col.r, col.g, col.b, 0.74), 1.3)
		var lbl := "N" if d == 0 else ("E" if d == 90 else ("S" if d == 180 else ("W" if d == 270 else "%02d" % (d / 10))))
		_draw_txt_sh(font, Vector2(tx - 6, y - 7), lbl, 10, col)
	# Center digital heading box
	var hb := Rect2(cx - 21.0, y - 18.0, 42.0, 18.0)
	draw_rect(hb, Color(0.02, 0.025, 0.032, 0.94), true)
	draw_rect(hb, col, false, 1.3)
	_draw_txt_sh(font, Vector2(hb.position.x, y - 5), "%03d°" % (int(round(hdg_deg)) % 360), 10, Color(0.96, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, hb.size.x)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, y + 1), Vector2(cx - 4.5, y + 7), Vector2(cx + 4.5, y + 7)]), col)


func _sub_col(val: float) -> Color:
	if val > 0.75: return Color(0.24, 0.92, 0.48, 0.90)
	if val > 0.45: return Color(0.95, 0.74, 0.18, 0.94)
	if val > 0.22: return Color(1.0, 0.42, 0.12, 0.96)
	return Color(1.0, 0.16, 0.14, 0.98)


func _draw_aircraft_status_widget(ctr: Vector2, p: AircraftSpecs.Jet, font: Font) -> void:
	# Matte obsidian-carbon plate with machined NATO amber corner brackets
	var bg := Rect2(ctr.x - 82.0, ctr.y - 45.0, 164.0, 97.0)
	draw_rect(bg, Color(0.030, 0.036, 0.046, 0.80), true)
	draw_rect(bg, STEEL_LINE, false, 1.0)
	draw_line(Vector2(bg.position.x, bg.position.y), Vector2(bg.position.x, bg.end.y), Color(0.86, 0.62, 0.18, 0.85), 2.5)
	_draw_brackets(bg, Color(0.86, 0.62, 0.18, 0.72), 6.0, 1.4)

	var c_fus := _sub_col(p.hp / maxf(1.0, p.max_hp))
	var c_nose := _sub_col(p.sub_nose)
	var c_wl := _sub_col(p.sub_wing_l)
	var c_wr := _sub_col(p.sub_wing_r)
	var c_engl := _sub_col(p.sub_engine_l)
	var c_engr := _sub_col(p.sub_engine_r)
	var c_tail := _sub_col(minf(p.sub_tail, p.sub_controls))
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.014)

	var oy := ctr.y - 3.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(ctr.x, oy - 30), Vector2(ctr.x + 5.5, oy - 13), Vector2(ctr.x - 5.5, oy - 13)
	]), c_nose)
	draw_colored_polygon(PackedVector2Array([
		Vector2(ctr.x - 5.5, oy - 13), Vector2(ctr.x + 5.5, oy - 13), Vector2(ctr.x + 7, oy + 16), Vector2(ctr.x - 7, oy + 16)
	]), c_fus)
	if p.wing_l_torn:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x - 6, oy - 8), Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 15, oy + 9), Vector2(ctr.x - 7, oy + 8)
		]), Color(0.28, 0.06, 0.05, 0.92))
		draw_line(Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 15, oy + 9), Color(1.0, 0.42, 0.08, pulse), 2.2)
		draw_dashed_line(Vector2(ctr.x - 17, oy - 2), Vector2(ctr.x - 42, oy + 8), Color(0.85, 0.22, 0.18, 0.44), 1.2, 4.0)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x - 6, oy - 8), Vector2(ctr.x - 42, oy + 8), Vector2(ctr.x - 40, oy + 14), Vector2(ctr.x - 7, oy + 8)
		]), c_wl)
	if p.wing_r_torn:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x + 6, oy - 8), Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 15, oy + 9), Vector2(ctr.x + 7, oy + 8)
		]), Color(0.28, 0.06, 0.05, 0.92))
		draw_line(Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 15, oy + 9), Color(1.0, 0.42, 0.08, pulse), 2.2)
		draw_dashed_line(Vector2(ctr.x + 17, oy - 2), Vector2(ctr.x + 42, oy + 8), Color(0.85, 0.22, 0.18, 0.44), 1.2, 4.0)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(ctr.x + 6, oy - 8), Vector2(ctr.x + 42, oy + 8), Vector2(ctr.x + 40, oy + 14), Vector2(ctr.x + 7, oy + 8)
		]), c_wr)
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
	draw_rect(Rect2(ctr.x - 6, oy + 16, 5.2, 9), c_engl, true)
	draw_rect(Rect2(ctr.x + 0.8, oy + 16, 5.2, 9), c_engr, true)

	var hs_f := maxf(4.5, absf(p.wingtip_local.x))
	for fsp in p.fire_spots:
		var flp: Vector3 = fsp["local"]
		var fx := ctr.x + clampf(flp.x / hs_f, -0.92, 0.92) * 38.0
		var fy := oy + clampf(flp.z / 12.0, -0.85, 0.92) * 24.0
		draw_circle(Vector2(fx, fy), 4.2 + pulse * 1.4, Color(1.0, 0.36, 0.04, 0.55 * pulse))
		draw_circle(Vector2(fx, fy), 2.4, Color(1.0, 0.84, 0.22, 0.95))

	var hs := maxf(4.5, absf(p.wingtip_local.x))
	for st in p.stations:
		var frac := clampf(float(st["arm_x"]) / hs, -0.95, 0.95)
		var px := ctr.x + frac * 42.0
		var py := oy + 12.0 + absf(frac) * 5.0
		var cnt := int(st["count"])
		var sk := String(st["slot"])
		var dcol := Color(0.96, 0.78, 0.20) if sk == "ir" else (Color(1.0, 0.30, 0.24) if sk == "arh" else (Color(0.32, 0.84, 0.96) if sk == "kab" else Color(0.32, 0.94, 0.46)))
		if cnt > 0:
			draw_circle(Vector2(px, py), 2.9 if cnt == 1 else 3.7, dcol)
		else:
			draw_arc(Vector2(px, py), 2.4, 0.0, TAU, 10, Color(0.55, 0.60, 0.68, 0.40), 1.0)

	# Live CG / Wing Asymmetry Balance Bar
	var by := ctr.y + 38.0
	draw_line(Vector2(ctr.x - 46, by), Vector2(ctr.x + 46, by), Color(0.45, 0.52, 0.60, 0.62), 2.0)
	draw_line(Vector2(ctr.x, by - 4), Vector2(ctr.x, by + 4), Color(0.86, 0.90, 0.94, 0.72), 1.4)
	var cg_x := ctr.x + clampf(p.cg_offset_norm, -1.0, 1.0) * 44.0
	var cg_c := Color(0.28, 0.94, 0.52) if absf(p.cg_offset_norm) < 0.08 else (AMBER_ACC if absf(p.cg_offset_norm) < 0.38 else Color(1.0, 0.28, 0.20))
	draw_rect(Rect2(cg_x - 3.5, by - 3.5, 7.0, 7.0), cg_c, true)
	draw_string(font, Vector2(ctr.x - 62, by + 4), "Л", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.72, 0.78, 0.84))
	draw_string(font, Vector2(ctr.x + 52, by + 4), "П", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.72, 0.78, 0.84))
	_draw_txt_sh(font, Vector2(ctr.x - 74, ctr.y - 31), "+%d КГ" % int(p.payload_mass_kg), 9, Color(0.82, 0.86, 0.90))
	if p.fuel_leak > 0.01:
		_draw_txt_sh(font, Vector2(ctr.x + 26, ctr.y - 31), "УТЕЧКА", 9, Color(1.0, 0.34, 0.20))


func _draw_rwr_scope(r_ctr: Vector2, r_rad: float, p: AircraftSpecs.Jet, rdr_mul: float, font: Font) -> void:
	# Matte gunmetal circular bezel + dark phosphor screen
	draw_circle(r_ctr, r_rad + 4.0, Color(0.055, 0.064, 0.076, 0.92))
	draw_arc(r_ctr, r_rad + 4.0, 0.0, TAU, 48, Color(0.34, 0.39, 0.46, 0.78), 1.6)
	draw_circle(r_ctr, r_rad, BG_SCOPE)
	var r_tint := Color(0.24, 0.88, 0.50, 0.30) if p.faction == "RU" else Color(0.32, 0.82, 0.92, 0.30)
	for k in [0.33, 0.66, 1.0]:
		draw_arc(r_ctr, r_rad * k, 0.0, TAU, 44, r_tint, 1.1)
	draw_line(r_ctr + Vector2(-r_rad, 0), r_ctr + Vector2(r_rad, 0), Color(r_tint.r, r_tint.g, r_tint.b, 0.22), 1.0)
	draw_line(r_ctr + Vector2(0, -r_rad), r_ctr + Vector2(0, r_rad), Color(r_tint.r, r_tint.g, r_tint.b, 0.22), 1.0)
	# Subtle 30-degree outer bearing ticks
	for ti in range(12):
		var ta := float(ti) * (TAU / 12.0)
		var t_in := r_rad - (6.0 if ti % 3 == 0 else 3.5)
		draw_line(r_ctr + Vector2(cos(ta), sin(ta)) * t_in, r_ctr + Vector2(cos(ta), sin(ta)) * r_rad, Color(0.86, 0.64, 0.22, 0.52 if ti % 3 == 0 else 0.24), 1.2)
	_draw_txt_sh(font, Vector2(r_ctr.x - r_rad, r_ctr.y - r_rad - 9), "СПО // 13.5 КМ", 9, Color(0.86, 0.66, 0.26), HORIZONTAL_ALIGNMENT_CENTER, r_rad * 2.0)

	var fwd := p.forward()
	var hdg := atan2(fwd.x, -fwd.z)
	var ch := cos(-hdg)
	var sh := sin(-hdg)
	var r_range := 13500.0

	# Rotating North marker on bezel
	var n_v := Vector2(sin(-hdg), -cos(-hdg))
	_draw_txt_sh(font, r_ctr + n_v * (r_rad - 11.0) + Vector2(-3.5, 4.0), "N", 9, Color(0.92, 0.72, 0.26, 0.85))

	for gt in game_ref.ground_targets:
		if not gt["alive"] or String(gt["faction"]) == p.faction: continue
		var gpos: Vector3 = gt["pos"]
		var v := Vector2(((gpos.x - p.pos.x) * ch - (gpos.z - p.pos.z) * sh) / r_range, ((gpos.x - p.pos.x) * sh + (gpos.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 7.0)
		var gk_r := String(gt["kind"])
		var c := Color(0.20, 0.92, 1.0) if gk_r == "SHIP" else (Color(1.0, 0.30, 0.20) if gk_r == "AAA" else Color(0.96, 0.68, 0.18))
		draw_rect(Rect2(pt.x - 2.2, pt.y - 2.2, 4.4, 4.4), c, true)

	for j in game_ref.jets:
		if j.state == "dead" or j == p: continue
		if j.faction != p.faction:
			var rdr_lim := 16500.0 * rdr_mul * pow(AircraftSpecs.effective_rcs(j), 1.45)
			if p.pos.distance_to(j.pos) > rdr_lim: continue
		var v := Vector2(((j.pos.x - p.pos.x) * ch - (j.pos.z - p.pos.z) * sh) / r_range, ((j.pos.x - p.pos.x) * sh + (j.pos.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 7.0)
		var c := Color(0.32, 0.82, 0.98) if j.faction == p.faction else Color(1.0, 0.24, 0.20)
		draw_circle(pt, 3.1, c)

	for m in game_ref.missiles:
		var mp: Vector3 = m["pos"]
		var v := Vector2(((mp.x - p.pos.x) * ch - (mp.z - p.pos.z) * sh) / r_range, ((mp.x - p.pos.x) * sh + (mp.z - p.pos.z) * ch) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 7.0)
		if game_ref._missile_targets_jet(m, p):
			var ang := atan2(pt.y - r_ctr.y, pt.x - r_ctr.x)
			var ac := Color(1.0, 0.20, 0.16) if String(m["seeker"]) == "ARH" else Color(1.0, 0.80, 0.14)
			draw_arc(r_ctr, r_rad - 2.5, ang - 0.34, ang + 0.34, 10, ac, 3.6)
		draw_circle(pt, 2.4, Color(1.0, 0.84, 0.18) if String(m["seeker"]) == "IR" else Color(1.0, 0.32, 0.28))

	# Center player fighter chevron pointing UP
	draw_colored_polygon(PackedVector2Array([
		r_ctr + Vector2(0, -5.5), r_ctr + Vector2(4.2, 4.5), r_ctr + Vector2(0, 2.0), r_ctr + Vector2(-4.2, 4.5)
	]), Color(0.28, 0.96, 0.52))


func _draw_sam_hud(sz: Vector2, cx: float, cy: float, font: Font) -> void:
	var sam: Dictionary = game_ref.player_sam
	var sam_pos: Vector3 = sam["pos"]
	var sam_fac: String = String(sam["faction"])
	var cam: Camera3D = game_ref.cam
	var scol := Color(0.24, 0.96, 0.52) if sam_fac == "RU" else Color(0.32, 0.88, 0.96)

	var z_tier: int = int(game_ref.sam_zoom_tier)
	var z_labels := ["1× ОБЗОР", "3× ПРИЦЕЛ", "6× ОПТИКА", "12× ТПВ"]
	var rad_m: float = float(game_ref.get_sam_radar_range_m())
	var has_gun: bool = bool(game_ref.sam_spec.get("has_gun", false))
	var gun_m: float = float(game_ref.sam_spec.get("gun_range", 0.0)) if has_gun else 0.0
	if z_tier > 0 or game_ref.sam_zoom:
		var ztxt: String = z_labels[clampi(z_tier if z_tier > 0 else 2, 0, 3)]
		var gate := Rect2(cx - 290.0, cy - 196.0, 580.0, 392.0)
		draw_rect(gate, Color(scol.r, scol.g, scol.b, 0.22), false, 1.0)
		_draw_brackets(gate, Color(scol.r, scol.g, scol.b, 0.92), 28.0, 2.6)
		var tag_r := Rect2(gate.position.x + 8.0, gate.position.y + 8.0, 280.0, 22.0)
		draw_rect(tag_r, BG_DARK, true)
		draw_line(Vector2(tag_r.position.x, tag_r.position.y), Vector2(tag_r.position.x, tag_r.end.y), AMBER_ACC, 3.0)
		_draw_txt_sh(font, Vector2(tag_r.position.x + 8, tag_r.position.y + 15), "%s  //  РЛС %.0f КМ · %s" % [ztxt, rad_m / 1000.0, "АКТИВНА" if game_ref.sam_radar_on else "ЗАСАДА"], 11, scol)

	# Heavy shadow-backed SAM optical crosshair + stadiametric ticks
	var sh_o := Vector2(1, 1)
	draw_line(Vector2(cx - 42, cy) + sh_o, Vector2(cx - 10, cy) + sh_o, SH_COL, 3.2)
	draw_line(Vector2(cx + 10, cy) + sh_o, Vector2(cx + 42, cy) + sh_o, SH_COL, 3.2)
	draw_line(Vector2(cx, cy - 42) + sh_o, Vector2(cx, cy - 10) + sh_o, SH_COL, 3.2)
	draw_line(Vector2(cx, cy + 10) + sh_o, Vector2(cx, cy + 42) + sh_o, SH_COL, 3.2)
	draw_line(Vector2(cx - 42, cy), Vector2(cx - 10, cy), scol, 2.0)
	draw_line(Vector2(cx + 10, cy), Vector2(cx + 42, cy), scol, 2.0)
	draw_line(Vector2(cx, cy - 42), Vector2(cx, cy - 10), scol, 2.0)
	draw_line(Vector2(cx, cy + 10), Vector2(cx, cy + 42), scol, 2.0)
	for tk in [18.0, 28.0, 38.0]:
		draw_line(Vector2(cx - tk, cy - 3.5), Vector2(cx - tk, cy + 3.5), scol, 1.2)
		draw_line(Vector2(cx + tk, cy - 3.5), Vector2(cx + tk, cy + 3.5), scol, 1.2)
		draw_line(Vector2(cx - 3.5, cy - tk), Vector2(cx + 3.5, cy - tk), scol, 1.2)
		draw_line(Vector2(cx - 3.5, cy + tk), Vector2(cx + 3.5, cy + tk), scol, 1.2)
	draw_circle(Vector2(cx, cy), 2.2, scol)

	# Azimuth / Elevation readout chips flanking SAM reticle
	var az_deg := int(posmod(rad_to_deg(-game_ref.sam_yaw), 360.0))
	var el_deg := int(round(rad_to_deg(game_ref.sam_pitch)))
	var az_r := Rect2(cx - 40.0, 38.0, 80.0, 20.0)
	draw_rect(az_r, BG_DARK, true)
	draw_rect(az_r, Color(scol.r, scol.g, scol.b, 0.55), false, 1.0)
	_draw_txt_sh(font, Vector2(az_r.position.x, az_r.position.y + 14), "АЗ  %03d°" % az_deg, 11, Color(0.95, 0.97, 0.99), HORIZONTAL_ALIGNMENT_CENTER, az_r.size.x)
	_draw_txt_sh(font, Vector2(cx + 52, cy + 4), "УМ %+02d°" % el_deg, 10, Color(scol.r, scol.g, scol.b, 0.88))

	if game_ref.sam_wpn < 2:
		var is_lk: bool = game_ref.locked_target != null and game_ref.lock_progress >= 0.72 and game_ref.sam_radar_on
		var rc := Color(1.0, 0.24, 0.18, 0.96) if is_lk else Color(scol.r, scol.g, scol.b, 0.48)
		var rad := 132.0 if game_ref.sam_wpn == 0 else 148.0
		draw_arc(Vector2(cx, cy), rad, 0.0, TAU, 48, Color(0, 0, 0, 0.30), 3.0 if is_lk else 2.0)
		draw_arc(Vector2(cx, cy), rad, 0.0, TAU, 48, rc, 2.3 if is_lk else 1.3)
		if game_ref.locked_target != null and not is_lk and game_ref.sam_radar_on:
			draw_arc(Vector2(cx, cy), rad - 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(game_ref.lock_progress / 0.72, 0.0, 1.0), 32, AMBER_ACC, 2.6)
	else:
		draw_arc(Vector2(cx, cy), 58.0, 0.0, TAU, 32, Color(0.98, 0.78, 0.20, 0.76), 1.6)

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
		if sp.x < -30.0 or sp.x > sz.x + 30.0 or sp.y < -30.0 or sp.y > sz.y + 30.0: continue
		var is_lk: bool = (j == game_ref.locked_target and game_ref.lock_progress >= 0.72 and game_ref.sam_radar_on)
		var col := Color(0.32, 0.80, 0.98) if is_ally else (Color(1.0, 0.22, 0.18) if is_lk else (Color(0.98, 0.74, 0.20) if low_m else Color(1.0, 0.44, 0.34)))
		if is_ally:
			_draw_brackets(Rect2(sp.x - 8, sp.y - 8, 16, 16), col, 5.0, 1.5)
		else:
			var r := 18.0 if is_lk else 12.0
			var pts := PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)])
			draw_polyline(pts, SH_COL, 3.4 if is_lk else 2.4)
			draw_polyline(pts, col, 2.3 if is_lk else 1.5)
			if is_lk:
				_draw_brackets(Rect2(sp.x - 22, sp.y - 22, 44, 44), col, 7.0, 2.0)
			if has_gun and d_m < gun_m:
				var lead_w: Vector3 = j.pos + j.vel * (d_m / 1850.0)
				if not cam.is_position_behind(lead_w):
					var lpt := cam.unproject_position(lead_w)
					draw_arc(lpt, 10.0, 0.0, TAU, 20, SH_COL, 3.0)
					draw_arc(lpt, 10.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.22, 0.94), 1.8)
		var alt_m := int(alt_j)
		_draw_txt_sh(font, sp + Vector2(-46, 24), "%s  %.1f КМ  H:%dм" % [String(j.spec["name"]), d_m / 1000.0, alt_m], 10, col)
		if is_lk:
			_draw_txt_sh(font, sp + Vector2(-42, -24), "[ ЗАХВАТ ЗУР ]", 12, Color(1.0, 0.24, 0.18))
		elif not is_ally and low_m:
			_draw_txt_sh(font, sp + Vector2(-56, -20), "НИЗКО <95м · ЗСУ [2]" if has_gun else "НИЗКО <95м · ПОМЕХИ", 10, AMBER_ACC)

	# Upgraded Bottom-Right Armored Tactical SAM Radar Scope with translucent fading sweep wedge!
	var r_rad := 82.0
	var r_ctr := Vector2(sz.x - r_rad - 16.0, sz.y - r_rad - 16.0)
	draw_circle(r_ctr, r_rad + 5.0, Color(0.052, 0.060, 0.072, 0.94))
	draw_arc(r_ctr, r_rad + 5.0, 0.0, TAU, 56, Color(0.36, 0.42, 0.48, 0.82), 1.8)
	draw_circle(r_ctr, r_rad, Color(0.014, 0.036, 0.028, 0.92))
	for k in [0.33, 0.66, 1.0]:
		draw_arc(r_ctr, r_rad * k, 0.0, TAU, 48, Color(0.22, 0.88, 0.50, 0.30), 1.1)
	draw_line(r_ctr + Vector2(-r_rad, 0), r_ctr + Vector2(r_rad, 0), Color(0.22, 0.88, 0.50, 0.22), 1.0)
	draw_line(r_ctr + Vector2(0, -r_rad), r_ctr + Vector2(0, r_rad), Color(0.22, 0.88, 0.50, 0.22), 1.0)
	for ti in range(12):
		var ta := float(ti) * (TAU / 12.0)
		var t_in := r_rad - (7.0 if ti % 3 == 0 else 4.0)
		draw_line(r_ctr + Vector2(cos(ta), sin(ta)) * t_in, r_ctr + Vector2(cos(ta), sin(ta)) * r_rad, Color(0.86, 0.64, 0.22, 0.55 if ti % 3 == 0 else 0.25), 1.2)
	# Cardinal letters
	_draw_txt_sh(font, r_ctr + Vector2(-3.5, -r_rad + 12), "N", 9, AMBER_ACC)
	_draw_txt_sh(font, r_ctr + Vector2(-3.0, r_rad - 4), "S", 9, Color(0.55, 0.82, 0.66, 0.72))
	_draw_txt_sh(font, r_ctr + Vector2(r_rad - 11, 3.5), "E", 9, Color(0.55, 0.82, 0.66, 0.72))
	_draw_txt_sh(font, r_ctr + Vector2(-r_rad + 4, 3.5), "W", 9, Color(0.55, 0.82, 0.66, 0.72))
	_draw_txt_sh(font, Vector2(r_ctr.x - r_rad, r_ctr.y - r_rad - 10), "РЛС // %.0f КМ · %s" % [rad_m / 1000.0, "ВКЛ" if game_ref.sam_radar_on else "ВЫКЛ"], 9, AMBER_ACC if game_ref.sam_radar_on else Color(0.75, 0.52, 0.28), HORIZONTAL_ALIGNMENT_CENTER, r_rad * 2.0)

	if game_ref.sam_radar_on:
		var sw_a: float = game_ref.sam_radar_sweep
		# Translucent trailing phosphor sweep wedge (4 stepped bands)
		for wi in range(4):
			var a0 := sw_a - float(wi) * 0.14
			var a1 := sw_a - float(wi + 1) * 0.14
			var wa := 0.16 * (1.0 - float(wi) * 0.24)
			draw_colored_polygon(PackedVector2Array([
				r_ctr,
				r_ctr + Vector2(sin(a0), -cos(a0)) * (r_rad - 1.5),
				r_ctr + Vector2(sin(a1), -cos(a1)) * (r_rad - 1.5)
			]), Color(0.24, 0.98, 0.52, wa))
		draw_line(r_ctr, r_ctr + Vector2(sin(sw_a), -cos(sw_a)) * (r_rad - 1.5), Color(0.32, 1.0, 0.58, 0.92), 2.0)

	var look_a: float = -game_ref.sam_yaw
	draw_line(r_ctr, r_ctr + Vector2(sin(look_a), -cos(look_a)) * (r_rad * 0.90), Color(0.96, 0.76, 0.22, 0.68), 1.6)
	var r_range := maxf(26000.0, rad_m)
	for j in game_ref.jets:
		if j.state != "flying": continue
		if j.faction != sam_fac:
			var alt_r := maxf(0.0, j.pos.y - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z)))
			if not game_ref.sam_radar_on or alt_r < 95.0: continue
			if sam_pos.distance_to(j.pos) > rad_m * pow(AircraftSpecs.effective_rcs(j), 0.55): continue
		var v := Vector2((j.pos.x - sam_pos.x) / r_range, (j.pos.z - sam_pos.z) / r_range)
		if v.length() > 1.0: v = v.normalized()
		var pt := r_ctr + v * (r_rad - 7.0)
		if j == game_ref.locked_target:
			draw_arc(pt, 6.0, 0.0, TAU, 12, Color(1.0, 0.24, 0.18, 0.95), 1.4)
		draw_circle(pt, 3.6, Color(0.32, 0.82, 0.98) if j.faction == sam_fac else Color(1.0, 0.24, 0.20))
	for m in game_ref.missiles:
		var mp: Vector3 = m["pos"]
		var v := Vector2((mp.x - sam_pos.x) / r_range, (mp.z - sam_pos.z) / r_range)
		if v.length() > 1.0: v = v.normalized()
		draw_circle(r_ctr + v * (r_rad - 7.0), 2.5, Color(1.0, 0.84, 0.18))
	draw_rect(Rect2(r_ctr.x - 3.5, r_ctr.y - 3.5, 7.0, 7.0), Color(0.28, 0.98, 0.54), true)
