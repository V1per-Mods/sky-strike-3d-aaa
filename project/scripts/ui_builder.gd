class_name UiBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.2 — SUN-BAKED DESERT MILITARY UI & WAR THUNDER HANGAR BUILDER
# - Warm obsidian-basalt armor plates (#0B0A08), recessed dark charcoal (#070605)
# - Sharp 0 px machined corners, weathered bronze-steel hairline borders
# - Radiant NATO Desert Brass / Solar Gold (#F2B238) + terracotta-crimson launch
# - Structural layout:
#     * Open 72%+ sunlit 3D hangar stage (NO bulky left sidebar blocking the jet!)
#     * Floating upper-left hero callsign watermark & spec chips
#     * Bottom horizontal War Thunder vehicle carousel (all 6 jets side-by-side!)
#     * Sleek right TTX dossier card + flush bottom-right launch pod
#     * Wide 2-column tactical command sheets for ГРАФИКА, ОНЛАЙН, ПОЛЁТ, etc.
# - Live real monitor resolution & 3D pixel scaling telemetry
# - Full 2-slot VS online briefing room, LAN/Radmin discovery & radio chat
# ============================================================================

var style_card_norm: StyleBoxFlat
var style_card_hov: StyleBoxFlat
var style_card_sel: StyleBoxFlat
var style_card_press: StyleBoxFlat
var style_car_norm: StyleBoxFlat
var style_car_hov: StyleBoxFlat
var style_car_sel: StyleBoxFlat
var style_tab_norm: StyleBoxFlat
var style_tab_hov: StyleBoxFlat
var style_tab_act: StyleBoxFlat
var style_btn_norm: StyleBoxFlat
var style_btn_hov: StyleBoxFlat
var style_btn_press: StyleBoxFlat
var style_input: StyleBoxFlat
var style_input_focus: StyleBoxFlat
var style_key_norm: StyleBoxFlat
var style_key_hov: StyleBoxFlat
var style_key_listen: StyleBoxFlat
var style_key_conflict: StyleBoxFlat
var style_focus_empty: StyleBoxEmpty
var tex_chk_off: ImageTexture
var tex_chk_on: ImageTexture

# Active key-capture state
var listening_action: String = ""
var listening_secondary: bool = false
var key_buttons: Dictionary = {} # action -> [btn_primary, btn_secondary]
var lbl_rebind_hint: Label
var lbl_ctrl_guide: Label

# Dynamic layout containers
var left_panel_ref: PanelContainer = null
var hangar_dock_ref: PanelContainer = null
var hero_watermark_ref: Control = null
var lbl_top_fps: Label = null
var hangar_weather_btns: Dictionary = {}
var btn_livery_ua: Button = null
var btn_profile_pill: Button = null
var profile_drawer: PanelContainer = null
var prof_lbl_title: Label = null
var prof_lbl_rank: Label = null
var prof_bar_xp: ProgressBar = null
var prof_lbl_stats: Label = null
var prof_lbl_ach: Label = null
var prof_lbl_msg: Label = null
var prof_in_user: LineEdit = null
var prof_in_pass: LineEdit = null
var prof_in_code: LineEdit = null
var ach_toast_panel: PanelContainer = null
var ach_toast_title: Label = null
var ach_toast_sub: Label = null
var ach_toast_timer: float = 0.0

# Launch intro splash refs
var splash_overlay: Control = null
var splash_timer: float = 0.0
var splash_duration: float = 4.2
var intro_top_bar: ColorRect = null
var intro_bot_bar: ColorRect = null
var intro_title_box: Control = null
var intro_accent_line: ColorRect = null
var intro_fade_rect: ColorRect = null

# Flight controls refs
var flight_mode_btns: Dictionary = {}
var diff_btns: Dictionary = {}
var lbl_diff_desc: Label
var chk_invert_pitch: CheckBox
var chk_auto_trim: CheckBox
var chk_mouse_fire: CheckBox
var sl_pitch_s: HSlider; var lv_pitch_s: Label
var sl_roll_s: HSlider; var lv_roll_s: Label
var sl_yaw_s: HSlider; var lv_yaw_s: Label
var sl_smooth: HSlider; var lv_smooth: Label
var sl_assist: HSlider; var lv_assist: Label
var sl_mouse_s: HSlider; var lv_mouse_s: Label
var sl_mouse_sm: HSlider; var lv_mouse_sm: Label

# Graphics & Real Monitor Display refs
var gfx_preset_btns: Dictionary = {}
var weather_btns: Dictionary = {}
var opt_shadows: OptionButton
var opt_terrain: OptionButton
var opt_water: OptionButton
var opt_aa: OptionButton
var opt_aniso: OptionButton
var opt_tonemap: OptionButton
var sl_draw_dist: HSlider; var lv_draw_dist: Label
var sl_render_scale: HSlider; var lv_render_scale: Label
var sl_fsr_sharp: HSlider; var lv_fsr_sharp: Label
var sl_exposure: HSlider; var lv_exposure: Label
var sl_contrast: HSlider; var lv_contrast: Label
var sl_saturation: HSlider; var lv_saturation: Label
var chk_fog: CheckBox
var chk_bloom: CheckBox
var chk_ssao: CheckBox
var chk_ssil: CheckBox
var chk_ssr: CheckBox
var chk_volfog: CheckBox
var chk_deband: CheckBox
var chk_ray_tracing: CheckBox
var chk_frustum_cull: CheckBox
var opt_msaa: OptionButton
var opt_res: OptionButton
var _res_keys: Array[String] = []
var opt_pixel_mode: OptionButton
var opt_winmode: OptionButton
var chk_vsync: CheckBox
var opt_fps: OptionButton
var lbl_disp_live: Label
var lbl_sysreq: Label
var lbl_gfx_status: Label

var audio_sliders: Dictionary = {}
var audio_labels: Dictionary = {}

var lbl_load_title: Label = null
var lbl_load_meta: Label = null
var lbl_load_unit: Label = null
var lbl_load_mission: Label = null
var lbl_load_stage: Label = null
var lbl_load_pct: Label = null
var bar_load_prog: ProgressBar = null
var lbl_load_tip: Label = null
var loading_overlay: Control = null

# AAA Obsidian-Glass + Tungsten-Gold / Tactical-Cyan Palette
const COL_AMBER := Color(0.93, 0.70, 0.22)
const COL_AMBER_SOFT := Color(0.64, 0.74, 0.82)
const COL_STEEL_TXT := Color(0.96, 0.98, 1.00)
const COL_MUTED_TXT := Color(0.74, 0.83, 0.92)
const COL_DIM_TXT := Color(0.54, 0.66, 0.78)
const COL_BASALT_BG := Color(0.062, 0.072, 0.088, 0.90)
const COL_RECESS_BG := Color(0.042, 0.050, 0.062, 0.94)
const COL_BRONZE_BD := Color(0.30, 0.35, 0.42, 0.62)


static func make_box(bg: Color, border: Color, rad: int = 7, pad: int = 8, bw: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.set_content_margin_all(pad)
	if rad >= 4:
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		s.shadow_size = 8
	return s


func _style_btn(b: Button, norm: StyleBox, hov: StyleBox, press: StyleBox = null, txt_col: Color = COL_STEEL_TXT) -> void:
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", press if press != null else hov)
	b.add_theme_stylebox_override("disabled", style_tab_norm)
	b.add_theme_stylebox_override("focus", style_focus_empty)
	b.add_theme_color_override("font_color", txt_col)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.92))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.86, 0.46))
	b.add_theme_color_override("font_disabled_color", Color(0.46, 0.43, 0.38))


func _set_card_selected(b: Button, sel: bool) -> void:
	b.add_theme_stylebox_override("normal", style_card_sel if sel else style_card_norm)
	b.add_theme_stylebox_override("hover", style_card_sel if sel else style_card_hov)
	b.add_theme_stylebox_override("pressed", style_card_press)
	b.add_theme_stylebox_override("focus", style_focus_empty)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82) if sel else Color(0.84, 0.80, 0.72))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))


func _set_carousel_selected(b: Button, sel: bool) -> void:
	b.add_theme_stylebox_override("normal", style_car_sel if sel else style_car_norm)
	b.add_theme_stylebox_override("hover", style_car_sel if sel else style_car_hov)
	b.add_theme_stylebox_override("pressed", style_car_sel)
	b.add_theme_stylebox_override("focus", style_focus_empty)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80) if sel else Color(0.84, 0.80, 0.72))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))


func _make_section_hdr(parent: VBoxContainer, title_txt: String, top_gap: int = 2) -> void:
	if top_gap > 0:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, top_gap)
		parent.add_child(sp)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(3, 13)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.color = COL_AMBER
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", COL_AMBER)
	hb.add_child(bar)
	hb.add_child(lbl)
	parent.add_child(hb)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.42, 0.34, 0.22, 0.56)
	parent.add_child(rule)


func _make_card_box(parent: Control, left_accent: Color = Color(0, 0, 0, 0), pad: int = 10) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := make_box(COL_RECESS_BG, Color(0.28, 0.33, 0.40, 0.62), 6, pad, 1)
	if left_accent.a > 0.01:
		sb.border_width_left = 3
		sb.border_color = left_accent
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	return vb


func _make_spec_row(parent: VBoxContainer, title_txt: String, fill_col: Color) -> ProgressBar:
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", COL_MUTED_TXT)
	parent.add_child(lbl)
	var bar := ProgressBar.new()
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.add_theme_stylebox_override("background", make_box(Color(0.02, 0.017, 0.014, 0.96), Color(0.32, 0.27, 0.20, 0.65), 0, 0, 1))
	bar.add_theme_stylebox_override("fill", make_box(fill_col, Color(0, 0, 0, 0), 3, 0, 0))
	parent.add_child(bar)
	return bar


func _make_slider_row(parent: VBoxContainer, label_txt: String, min_v: float, max_v: float, step_v: float, lbl_w: int = 196) -> Array:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lt := Label.new()
	lt.text = label_txt
	lt.custom_minimum_size = Vector2(lbl_w, 0)
	lt.clip_text = true
	lt.add_theme_font_size_override("font_size", 11)
	lt.add_theme_color_override("font_color", COL_STEEL_TXT)
	var sl := HSlider.new()
	sl.min_value = min_v; sl.max_value = max_v; sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.add_theme_stylebox_override("slider", make_box(Color(0.02, 0.017, 0.014, 0.96), Color(0.32, 0.37, 0.44, 0.80), 4, 2, 1))
	sl.add_theme_stylebox_override("grabber_area", make_box(Color(0.88, 0.62, 0.18, 0.94), Color(0, 0, 0, 0), 3, 0, 0))
	sl.add_theme_stylebox_override("grabber_area_highlight", make_box(Color(1.0, 0.78, 0.28, 1.0), Color(0, 0, 0, 0), 3, 0, 0))
	var lv := Label.new()
	lv.custom_minimum_size = Vector2(54, 0)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.add_theme_font_size_override("font_size", 11)
	lv.add_theme_color_override("font_color", COL_AMBER)
	hb.add_child(lt); hb.add_child(sl); hb.add_child(lv)
	parent.add_child(hb)
	return [sl, lv]


func _make_opt_row(parent: VBoxContainer, txt: String, items: Array, lbl_w: int = 188) -> OptionButton:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	var l := Label.new(); l.text = txt; l.custom_minimum_size = Vector2(lbl_w, 0); l.clip_text = true
	l.add_theme_font_size_override("font_size", 11); l.add_theme_color_override("font_color", COL_STEEL_TXT)
	var ob := OptionButton.new(); ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size = Vector2(0, 27); ob.clip_text = true
	ob.add_theme_font_size_override("font_size", 11)
	_style_btn(ob, style_btn_norm, style_btn_hov, style_btn_press)
	var pop := ob.get_popup()
	if pop != null:
		pop.add_theme_stylebox_override("panel", make_box(Color(0.036, 0.031, 0.025, 0.99), Color(0.42, 0.48, 0.56, 0.80), 6, 4, 1))
		pop.add_theme_stylebox_override("hover", make_box(Color(0.18, 0.13, 0.055, 1.0), Color(0.93, 0.70, 0.22, 0.98), 6, 4, 1))
	for it in items: ob.add_item(String(it))
	hb.add_child(l); hb.add_child(ob); parent.add_child(hb)
	return ob


func _build_checkbox_icons() -> void:
	var sz := 14
	var img_off := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_on := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var bg_c := Color(0.032, 0.028, 0.022, 1.0)
	var bd_off := Color(0.50, 0.43, 0.34, 0.95)
	var bd_on := Color(0.96, 0.72, 0.22, 1.0)
	var fill_on := Color(0.94, 0.67, 0.20, 1.0)
	img_off.fill(bg_c)
	img_on.fill(bg_c)
	for i in range(sz):
		img_off.set_pixel(i, 0, bd_off); img_off.set_pixel(i, sz - 1, bd_off)
		img_off.set_pixel(0, i, bd_off); img_off.set_pixel(sz - 1, i, bd_off)
		img_on.set_pixel(i, 0, bd_on); img_on.set_pixel(i, sz - 1, bd_on)
		img_on.set_pixel(0, i, bd_on); img_on.set_pixel(sz - 1, i, bd_on)
	for y in range(3, sz - 3):
		for x in range(3, sz - 3):
			img_on.set_pixel(x, y, fill_on)
	tex_chk_off = ImageTexture.create_from_image(img_off)
	tex_chk_on = ImageTexture.create_from_image(img_on)


func _style_checkbox(cb: CheckBox) -> void:
	cb.add_theme_font_size_override("font_size", 11)
	cb.add_theme_color_override("font_color", COL_STEEL_TXT)
	cb.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86))
	cb.add_theme_color_override("font_pressed_color", Color(1.0, 0.84, 0.44))
	cb.add_theme_stylebox_override("focus", style_focus_empty)
	if tex_chk_off != null:
		cb.add_theme_icon_override("unchecked", tex_chk_off)
		cb.add_theme_icon_override("unchecked_disabled", tex_chk_off)
	if tex_chk_on != null:
		cb.add_theme_icon_override("checked", tex_chk_on)
		cb.add_theme_icon_override("checked_disabled", tex_chk_on)


func populate_monitor_resolutions(game) -> void:
	if opt_res == null:
		return
	var cur_key: String = game.settings.resolution
	var avail: Array = SettingsManager.get_available_resolutions()
	opt_res.clear()
	_res_keys.clear()
	var sel_idx := 0
	for i in range(avail.size()):
		var pair: Array = avail[i]
		var key := String(pair[0])
		_res_keys.append(key)
		opt_res.add_item(String(pair[1]))
		if key == cur_key:
			sel_idx = i
	opt_res.select(sel_idx)
	refresh_display_telemetry(game)


func refresh_display_telemetry(game) -> void:
	if lbl_disp_live != null and game != null and game.settings != null:
		lbl_disp_live.text = game.settings.format_live_display_info(game.get_viewport())


func build_all(game) -> void:
	style_focus_empty = StyleBoxEmpty.new()
	_build_checkbox_icons()

	style_card_norm = make_box(Color(0.09, 0.105, 0.125, 0.90), Color(0.28, 0.33, 0.40, 0.60), 7, 6, 1)
	style_card_norm.content_margin_left = 9
	style_card_hov = make_box(Color(0.14, 0.16, 0.19, 0.96), Color(0.58, 0.66, 0.75, 0.88), 7, 6, 1)
	style_card_hov.border_width_left = 3; style_card_hov.content_margin_left = 7
	style_card_sel = make_box(Color(0.16, 0.14, 0.08, 0.97), Color(0.93, 0.70, 0.22, 1.0), 7, 6, 1)
	style_card_sel.border_width_left = 3; style_card_sel.content_margin_left = 7
	style_card_press = make_box(Color(0.22, 0.19, 0.10, 1.0), Color(0.98, 0.78, 0.28, 1.0), 7, 6, 1)
	style_card_press.border_width_left = 3; style_card_press.content_margin_left = 7

	# Horizontal War Thunder bottom carousel cards (crisp sunlit sky-blue + gold active bar!)
	style_car_norm = make_box(Color(0.082, 0.095, 0.112, 0.90), Color(0.28, 0.33, 0.40, 0.58), 8, 8, 1)
	style_car_norm.border_width_top = 2
	style_car_hov = make_box(Color(0.13, 0.15, 0.18, 0.96), Color(0.58, 0.66, 0.76, 0.88), 8, 8, 1)
	style_car_hov.border_width_top = 3
	style_car_sel = make_box(Color(0.16, 0.14, 0.08, 0.98), Color(0.93, 0.70, 0.22, 1.0), 8, 8, 1)
	style_car_sel.border_width_top = 4; style_car_sel.border_width_bottom = 2

	style_tab_norm = make_box(Color(0.085, 0.098, 0.115, 0.86), Color(0.28, 0.32, 0.38, 0.50), 6, 5, 1)
	style_tab_hov = make_box(Color(0.14, 0.16, 0.19, 0.96), Color(0.58, 0.66, 0.75, 0.85), 6, 5, 1)
	style_tab_hov.border_width_bottom = 2
	style_tab_act = make_box(Color(0.16, 0.14, 0.08, 0.98), Color(0.93, 0.70, 0.22, 1.0), 6, 5, 1)
	style_tab_act.border_width_bottom = 3

	style_btn_norm = make_box(Color(0.105, 0.120, 0.142, 0.94), Color(0.32, 0.37, 0.44, 0.72), 6, 5, 1)
	style_btn_hov = make_box(Color(0.16, 0.18, 0.21, 0.98), Color(0.62, 0.70, 0.80, 0.92), 6, 5, 1)
	style_btn_press = make_box(Color(0.20, 0.17, 0.09, 1.0), Color(0.93, 0.70, 0.22, 1.0), 6, 5, 1)

	style_input = make_box(Color(0.055, 0.095, 0.155, 0.95), Color(0.32, 0.60, 0.86, 0.72), 4, 6, 1)
	style_input_focus = make_box(Color(0.08, 0.14, 0.23, 0.99), Color(1.0, 0.82, 0.26, 0.98), 4, 6, 1)

	style_key_norm = make_box(Color(0.11, 0.175, 0.27, 0.94), Color(0.34, 0.62, 0.88, 0.68), 4, 3, 1)
	style_key_hov = make_box(Color(0.17, 0.27, 0.40, 0.98), Color(0.48, 0.84, 1.0, 0.92), 4, 3, 1)
	style_key_listen = make_box(Color(0.28, 0.21, 0.06, 0.99), Color(1.0, 0.82, 0.24, 1.0), 4, 3, 2)
	style_key_conflict = make_box(Color(0.38, 0.10, 0.09, 0.98), Color(1.0, 0.34, 0.26, 0.98), 4, 3, 2)

	var ui_layer := CanvasLayer.new()
	game.add_child(ui_layer)
	game.ui_layer = ui_layer

	# Zero-Copy Scorching Summer Sun Glare & Dry Desert Dust Overlay (renders BEHIND HUD & menus!)
	var rain_rect := ColorRect.new()
	rain_rect.name = "DesertDustOverlay4K"
	rain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rain_rect.color = Color(1, 1, 1, 1)
	var r_sh: Shader = load("res://shaders/desert_dust_vibe.gdshader")
	var r_mat := ShaderMaterial.new(); r_mat.shader = r_sh
	r_mat.set_shader_parameter("dust_intensity", 0.92)
	r_mat.set_shader_parameter("shimmer_amount", 0.0)
	r_mat.set_shader_parameter("speed_factor", 0.28)
	r_mat.set_shader_parameter("sun_screen_x", 0.62)
	r_mat.set_shader_parameter("sun_screen_y", 0.22)
	r_mat.set_shader_parameter("sun_visible", 0.75)
	rain_rect.material = r_mat
	rain_rect.visible = true
	ui_layer.add_child(rain_rect)
	game.rain_overlay_rect = rain_rect
	game.rain_overlay_mat = r_mat

	# Vector 2D HUD
	var hud_overlay := HudCanvas.new()
	hud_overlay.game_ref = game
	hud_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_overlay.visible = false
	ui_layer.add_child(hud_overlay)
	game.hud_overlay = hud_overlay

	# Static HUD Panels (matching warm obsidian-basalt & desert brass language)
	var hud_root := Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	ui_layer.add_child(hud_root)
	game.hud_root = hud_root

	var spanel := PanelContainer.new()
	spanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	spanel.offset_left = -350; spanel.offset_right = 350; spanel.offset_top = 6; spanel.offset_bottom = 30
	var score_sb := make_box(Color(0.035, 0.052, 0.080, 0.88), Color(0.38, 0.78, 1.0, 0.52), 5, 3, 1)
	score_sb.border_width_top = 2
	spanel.add_theme_stylebox_override("panel", score_sb)
	spanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(spanel)
	var lbl_score := Label.new()
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_score.add_theme_font_size_override("font_size", 11)
	lbl_score.add_theme_color_override("font_color", COL_STEEL_TXT)
	spanel.add_child(lbl_score)
	game.lbl_score = lbl_score

	var apanel := PanelContainer.new()
	apanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	apanel.offset_left = -286; apanel.offset_right = 286; apanel.offset_top = 74; apanel.offset_bottom = 97
	var asb := make_box(Color(0.05, 0.24, 0.14, 0.88), Color(0.34, 0.90, 0.56, 0.82), 5, 3, 1)
	asb.border_width_left = 3; asb.border_width_right = 3
	apanel.add_theme_stylebox_override("panel", asb)
	apanel.mouse_filter = Control.MOUSE_FILTER_IGNORE; apanel.visible = false
	hud_root.add_child(apanel)
	var lbl_alert := Label.new()
	lbl_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_alert.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_alert.add_theme_font_size_override("font_size", 10)
	lbl_alert.add_theme_color_override("font_color", Color(0.98, 0.98, 0.96))
	apanel.add_child(lbl_alert)
	game.hud_alert_panel = apanel; game.hud_alert_sb = asb; game.lbl_alert = lbl_alert

	var bpanel := PanelContainer.new()
	bpanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bpanel.offset_left = -278; bpanel.offset_right = 278; bpanel.offset_top = 100; bpanel.offset_bottom = 122
	var bsb := make_box(Color(0.038, 0.056, 0.086, 0.88), Color(0.98, 0.76, 0.24, 0.68), 5, 3, 1)
	bsb.border_width_left = 2; bsb.border_width_right = 2
	bpanel.add_theme_stylebox_override("panel", bsb)
	bpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE; bpanel.visible = false
	hud_root.add_child(bpanel)
	var lbl_banner := Label.new()
	lbl_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_banner.add_theme_font_size_override("font_size", 10)
	bpanel.add_child(lbl_banner)
	game.hud_banner_panel = bpanel; game.lbl_banner = lbl_banner

	var tpanel := PanelContainer.new()
	tpanel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tpanel.offset_left = 10; tpanel.offset_right = 300; tpanel.offset_top = -158; tpanel.offset_bottom = -10
	var tsb := make_box(Color(0.036, 0.054, 0.082, 0.86), Color(0.32, 0.64, 0.90, 0.52), 6, 8, 1)
	tsb.border_width_left = 3
	tpanel.add_theme_stylebox_override("panel", tsb)
	tpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tpanel)
	var tvb := VBoxContainer.new(); tvb.add_theme_constant_override("separation", 2)
	tpanel.add_child(tvb)

	game.lbl_jet_hp = Label.new(); game.lbl_jet_hp.add_theme_font_size_override("font_size", 10); game.lbl_jet_hp.clip_text = true
	game.lbl_jet_hp.add_theme_color_override("font_color", COL_STEEL_TXT); tvb.add_child(game.lbl_jet_hp)
	var bar_hp := ProgressBar.new(); bar_hp.max_value = 100.0; bar_hp.show_percentage = false; bar_hp.custom_minimum_size = Vector2(0, 5)
	bar_hp.add_theme_stylebox_override("background", make_box(Color(0.018, 0.015, 0.012, 0.92), Color(0.32, 0.27, 0.20, 0.65), 0, 0, 1))
	game.bar_hp_fill = make_box(Color(0.24, 0.90, 0.46), Color(0, 0, 0, 0), 3, 0, 0)
	bar_hp.add_theme_stylebox_override("fill", game.bar_hp_fill)
	tvb.add_child(bar_hp); game.bar_hp = bar_hp

	game.lbl_speed_alt = Label.new(); game.lbl_speed_alt.add_theme_font_size_override("font_size", 10); game.lbl_speed_alt.clip_text = true
	game.lbl_speed_alt.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82)); tvb.add_child(game.lbl_speed_alt)
	game.lbl_throttle = Label.new(); game.lbl_throttle.add_theme_font_size_override("font_size", 10); game.lbl_throttle.clip_text = true
	game.lbl_throttle.add_theme_color_override("font_color", COL_STEEL_TXT); tvb.add_child(game.lbl_throttle)

	var bar_thr := ProgressBar.new(); bar_thr.max_value = 118.0; bar_thr.show_percentage = false; bar_thr.custom_minimum_size = Vector2(0, 5)
	bar_thr.add_theme_stylebox_override("background", make_box(Color(0.018, 0.015, 0.012, 0.92), Color(0.32, 0.27, 0.20, 0.65), 0, 0, 1))
	game.bar_throttle_fill = make_box(Color(0.94, 0.68, 0.20), Color(0, 0, 0, 0), 3, 0, 0)
	bar_thr.add_theme_stylebox_override("fill", game.bar_throttle_fill)
	tvb.add_child(bar_thr); game.bar_throttle = bar_thr

	game.lbl_fuel_g = Label.new(); game.lbl_fuel_g.add_theme_font_size_override("font_size", 9); game.lbl_fuel_g.clip_text = true
	game.lbl_fuel_g.add_theme_color_override("font_color", Color(0.88, 0.84, 0.76)); tvb.add_child(game.lbl_fuel_g)
	game.lbl_payload = Label.new(); game.lbl_payload.add_theme_font_size_override("font_size", 9); game.lbl_payload.clip_text = true
	game.lbl_payload.add_theme_color_override("font_color", COL_AMBER_SOFT); tvb.add_child(game.lbl_payload)
	game.lbl_gear_apu = Label.new(); game.lbl_gear_apu.add_theme_font_size_override("font_size", 9); game.lbl_gear_apu.clip_text = true; tvb.add_child(game.lbl_gear_apu)
	game.lbl_stealth = Label.new(); game.lbl_stealth.add_theme_font_size_override("font_size", 9); game.lbl_stealth.clip_text = true; tvb.add_child(game.lbl_stealth)
	game.lbl_hud_hints = Label.new(); game.lbl_hud_hints.add_theme_font_size_override("font_size", 8); game.lbl_hud_hints.clip_text = true
	game.lbl_hud_hints.add_theme_color_override("font_color", COL_DIM_TXT); tvb.add_child(game.lbl_hud_hints)

	var w_panel := PanelContainer.new()
	w_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	w_panel.offset_left = -310; w_panel.offset_right = 310; w_panel.offset_top = -54; w_panel.offset_bottom = -10
	w_panel.add_theme_stylebox_override("panel", make_box(Color(0.035, 0.052, 0.080, 0.88), Color(0.32, 0.64, 0.90, 0.52), 6, 4, 1))
	w_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(w_panel)
	var w_row := HBoxContainer.new(); w_row.add_theme_constant_override("separation", 4)
	w_panel.add_child(w_row)
	game.wpn_slot_sbs.clear(); game.wpn_slot_titles.clear(); game.wpn_slot_subs.clear()
	for _i in range(6):
		var sp := PanelContainer.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ssb := make_box(Color(0.048, 0.070, 0.108, 0.88), Color(0.28, 0.52, 0.78, 0.48), 4, 4, 1)
		ssb.border_width_top = 2
		sp.add_theme_stylebox_override("panel", ssb); w_row.add_child(sp)
		var svb := VBoxContainer.new(); svb.add_theme_constant_override("separation", 0); sp.add_child(svb)
		var lt := Label.new(); lt.add_theme_font_size_override("font_size", 9); lt.clip_text = true
		lt.add_theme_color_override("font_color", COL_STEEL_TXT)
		var ls := Label.new(); ls.add_theme_font_size_override("font_size", 8); ls.clip_text = true
		ls.add_theme_color_override("font_color", COL_MUTED_TXT)
		svb.add_child(lt); svb.add_child(ls)
		game.wpn_slot_sbs.append(ssb); game.wpn_slot_titles.append(lt); game.wpn_slot_subs.append(ls)

	# ========================================================================
	# MAIN / PAUSE MENU OVER LIVE 3D SUNLIT DESERT AIRBASE
	# ========================================================================
	var menu_panel := Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(menu_panel)
	game.menu_panel = menu_panel

	var glass_sb := make_box(COL_BASALT_BG, COL_BRONZE_BD, 9, 10, 1)
	var header_sb := make_box(Color(0.055, 0.064, 0.078, 0.95), Color(0.32, 0.37, 0.44, 0.85), 0, 6, 1)
	header_sb.border_width_top = 0; header_sb.border_width_left = 0; header_sb.border_width_right = 0; header_sb.border_width_bottom = 2

	# Lively Radiant Vermilion-Gold Primary Battle Launch Button
	var start_sb := make_box(Color(0.68, 0.19, 0.11, 0.98), Color(0.93, 0.70, 0.22, 0.96), 7, 8, 1)
	start_sb.border_width_top = 2; start_sb.border_width_bottom = 2
	var start_hov := make_box(Color(0.80, 0.24, 0.14, 1.0), Color(1.0, 0.84, 0.36, 1.0), 7, 8, 1)
	start_hov.border_width_top = 2; start_hov.border_width_bottom = 2
	var start_press := make_box(Color(0.54, 0.14, 0.08, 1.0), Color(0.90, 0.66, 0.20, 1.0), 7, 8, 1)
	start_press.border_width_top = 2; start_press.border_width_bottom = 2

	var green_sb := make_box(Color(0.10, 0.44, 0.28, 0.96), Color(0.32, 0.92, 0.62, 0.94), 5, 7, 1)
	green_sb.border_width_left = 3
	var green_hov := make_box(Color(0.14, 0.56, 0.35, 1.0), Color(0.48, 0.98, 0.72, 1.0), 5, 7, 1)
	green_hov.border_width_left = 3

	var danger_sb := make_box(Color(0.32, 0.11, 0.12, 0.92), Color(0.88, 0.34, 0.30, 0.86), 4, 5, 1)
	var danger_hov := make_box(Color(0.48, 0.16, 0.16, 0.99), Color(1.0, 0.44, 0.38, 0.98), 4, 5, 1)

	# 1. TOP COMMAND BAR (52 px)
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0; top_bar.anchor_right = 1.0; top_bar.anchor_top = 0.0; top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 52
	top_bar.add_theme_stylebox_override("panel", header_sb)
	menu_panel.add_child(top_bar)
	var thb := HBoxContainer.new(); thb.add_theme_constant_override("separation", 5)
	top_bar.add_child(thb)

	var brand_stripe := ColorRect.new()
	brand_stripe.custom_minimum_size = Vector2(4, 32)
	brand_stripe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_stripe.color = COL_AMBER
	thb.add_child(brand_stripe)

	var brand_vb := VBoxContainer.new(); brand_vb.add_theme_constant_override("separation", 0)
	brand_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var lb := Label.new(); lb.text = " SKY STRIKE 3D  //  2.4"
	lb.add_theme_font_size_override("font_size", 16); lb.add_theme_color_override("font_color", COL_STEEL_TXT)
	var lsub := Label.new(); lsub.text = "  180×180 КМ · 1:1 РАКЕТЫ И ЗРК · STORM SHADOW · ПС ЗСУ"
	lsub.add_theme_font_size_override("font_size", 9); lsub.add_theme_color_override("font_color", COL_AMBER_SOFT)
	brand_vb.add_child(lb); brand_vb.add_child(lsub); thb.add_child(brand_vb)

	var sp_l := Control.new(); sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; thb.add_child(sp_l)
	game.menu_tab_btns.clear()
	for tdef in [
		["hangar",   "АНГАР"],
		["graphics", "ГРАФИКА"],
		["flight",   "ПОЛЁТ"],
		["keys",     "КЛАВИШИ"],
		["audio",    "ЗВУК"],
		["online",   "ОНЛАЙН"],
		["guide",    "ТАКТИКА"],
	]:
		var tb := Button.new()
		tb.text = String(tdef[1]); tb.custom_minimum_size = Vector2(96, 34)
		tb.add_theme_font_size_override("font_size", 11)
		_style_btn(tb, style_tab_norm, style_tab_hov, style_tab_act)
		var tk := String(tdef[0])
		tb.pressed.connect(func(): switch_tab(game, tk))
		thb.add_child(tb)
		game.menu_tab_btns[tk] = tb
	var sp_r := Control.new(); sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; thb.add_child(sp_r)

	btn_profile_pill = Button.new()
	btn_profile_pill.text = "★ [КР] ГОСТЬ · 0 XP"
	btn_profile_pill.custom_minimum_size = Vector2(180, 32)
	btn_profile_pill.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_profile_pill, style_card_norm, style_card_hov, style_card_sel, COL_AMBER)
	btn_profile_pill.pressed.connect(func():
		if profile_drawer != null:
			profile_drawer.visible = not profile_drawer.visible
			if profile_drawer.visible:
				refresh_profile_ui(game)
	)
	thb.add_child(btn_profile_pill)

	var fps_pill := PanelContainer.new()
	fps_pill.add_theme_stylebox_override("panel", make_box(Color(0.06, 0.11, 0.18, 0.90), Color(0.36, 0.72, 0.96, 0.65), 4, 5, 1))
	fps_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_top_fps = Label.new()
	lbl_top_fps.text = "VULKAN  |  -- FPS"
	lbl_top_fps.custom_minimum_size = Vector2(118, 0)
	lbl_top_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_top_fps.add_theme_font_size_override("font_size", 10)
	lbl_top_fps.add_theme_color_override("font_color", COL_AMBER_SOFT)
	fps_pill.add_child(lbl_top_fps)
	thb.add_child(fps_pill)

	var btn_quit := Button.new(); btn_quit.text = "✕ ВЫХОД"; btn_quit.custom_minimum_size = Vector2(84, 32)
	btn_quit.add_theme_font_size_override("font_size", 11)
	_style_btn(btn_quit, danger_sb, danger_hov, danger_hov, Color(0.98, 0.84, 0.80))
	btn_quit.pressed.connect(func(): game.get_tree().quit())
	thb.add_child(btn_quit)

	# 2. FLOATING UPPER-LEFT HERO CALLSIGN WATERMARK (visible in АНГАР — open 3D view!)
	var hero := PanelContainer.new()
	hero.anchor_left = 0.0; hero.anchor_right = 0.0; hero.anchor_top = 0.0; hero.anchor_bottom = 0.0
	hero.offset_left = 20; hero.offset_right = 548; hero.offset_top = 68; hero.offset_bottom = 178
	var hero_sb := make_box(Color(0.075, 0.13, 0.21, 0.72), Color(1.0, 0.80, 0.24, 0.96), 5, 11, 0)
	hero_sb.border_width_left = 4; hero_sb.content_margin_left = 15
	hero.add_theme_stylebox_override("panel", hero_sb)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_panel.add_child(hero)
	hero_watermark_ref = hero

	var hvb := VBoxContainer.new(); hvb.add_theme_constant_override("separation", 2)
	hvb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hero.add_child(hvb)
	game.lbl_hero_kicker = Label.new()
	game.lbl_hero_kicker.add_theme_font_size_override("font_size", 10)
	game.lbl_hero_kicker.add_theme_color_override("font_color", COL_AMBER)
	game.lbl_hero_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hvb.add_child(game.lbl_hero_kicker)
	game.lbl_hero_name = Label.new()
	game.lbl_hero_name.add_theme_font_size_override("font_size", 32)
	game.lbl_hero_name.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
	game.lbl_hero_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hvb.add_child(game.lbl_hero_name)
	game.lbl_hero_role = Label.new()
	game.lbl_hero_role.add_theme_font_size_override("font_size", 11)
	game.lbl_hero_role.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
	game.lbl_hero_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hvb.add_child(game.lbl_hero_role)
	var h_rule := ColorRect.new(); h_rule.custom_minimum_size = Vector2(0, 1); h_rule.color = Color(0.95, 0.70, 0.22, 0.45)
	h_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE; hvb.add_child(h_rule)
	game.lbl_hero_chips = Label.new()
	game.lbl_hero_chips.add_theme_font_size_override("font_size", 10)
	game.lbl_hero_chips.add_theme_color_override("font_color", Color(0.98, 0.80, 0.36))
	game.lbl_hero_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hvb.add_child(game.lbl_hero_chips)

	# 3. BOTTOM HORIZONTAL WAR THUNDER VEHICLE CAROUSEL (visible in АНГАР!)
	hangar_weather_btns.clear()
	var dock := PanelContainer.new()
	dock.anchor_left = 0.0; dock.anchor_right = 1.0; dock.anchor_top = 1.0; dock.anchor_bottom = 1.0
	dock.offset_left = 14; dock.offset_right = -332; dock.offset_top = -138; dock.offset_bottom = -12
	var dock_sb := make_box(Color(0.078, 0.132, 0.212, 0.86), COL_BRONZE_BD, 5, 8, 1)
	dock_sb.border_width_top = 2
	dock.add_theme_stylebox_override("panel", dock_sb)
	menu_panel.add_child(dock)
	hangar_dock_ref = dock

	var dvb := VBoxContainer.new(); dvb.add_theme_constant_override("separation", 6)
	dock.add_child(dvb)

	# Slim filter & orbit hint ribbon
	var frow := HBoxContainer.new(); frow.add_theme_constant_override("separation", 5)
	dvb.add_child(frow)
	game.btn_role_pilot = Button.new(); game.btn_role_pilot.text = "АВИАЦИЯ  ·  22"
	game.btn_role_pilot.custom_minimum_size = Vector2(120, 28); game.btn_role_pilot.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_pilot, style_card_norm, style_card_hov, style_card_press)
	game.btn_role_pilot.pressed.connect(func():
		game.game_role = "pilot"; game.settings.last_role = "pilot"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.reroll_random_mission()
	)
	game.btn_role_sam = Button.new(); game.btn_role_sam.text = "ПВО  ·  16"
	game.btn_role_sam.custom_minimum_size = Vector2(92, 28); game.btn_role_sam.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_sam, style_card_norm, style_card_hov, style_card_press)
	game.btn_role_sam.pressed.connect(func():
		if game.net_mode != "solo":
			game._update_net_ui("[ i ] РЕЖИМ ЗРК ДОСТУПЕН В СОЛО-БОЮ 6×6")
			return
		game.game_role = "sam"; game.settings.last_role = "sam"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.reroll_random_mission()
	)
	game.btn_role_tank = Button.new(); game.btn_role_tank.text = "ТАНК · BETA"
	game.btn_role_tank.custom_minimum_size = Vector2(106, 28); game.btn_role_tank.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_tank, style_card_norm, style_card_hov, style_card_press, COL_AMBER)
	game.btn_role_tank.pressed.connect(func():
		if game.net_mode != "solo":
			game._update_net_ui("[ i ] ГОРОДСКИЕ БОИ [BETA] ДОСТУПНЫ В СОЛО-БОЮ")
			return
		game.game_role = "tank"; game.settings.last_role = "tank"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.reroll_random_mission()
	)
	game.btn_role_inf = Button.new(); game.btn_role_inf.text = "ПЕХОТА · BETA"
	game.btn_role_inf.custom_minimum_size = Vector2(118, 28); game.btn_role_inf.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_inf, style_card_norm, style_card_hov, style_card_press, COL_AMBER)
	game.btn_role_inf.pressed.connect(func():
		if game.net_mode != "solo":
			game._update_net_ui("[ i ] ГОРОДСКИЕ БОИ [BETA] ДОСТУПНЫ В СОЛО-БОЮ")
			return
		game.game_role = "infantry"; game.settings.last_role = "infantry"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.reroll_random_mission()
	)
	var vdiv := ColorRect.new(); vdiv.custom_minimum_size = Vector2(2, 20); vdiv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vdiv.color = Color(0.55, 0.44, 0.24, 0.65)
	var btn_ru := Button.new(); btn_ru.text = "ВКС РФ  ·  11 БОРТОВ"
	btn_ru.custom_minimum_size = Vector2(138, 28); btn_ru.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_ru, style_card_norm, style_card_hov, style_card_press)
	btn_ru.pressed.connect(func():
		if game.net_mode == "client": return
		game.selected_faction = "RU"; game.selected_ac_id = "su35"; game.selected_sam_id = "s400"
		game.selected_tank_id = "t90m"; game.selected_inf_id = "ru_rifle"
		game.settings.last_faction = "RU"; game.settings.last_aircraft = "su35"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.refresh_mission_ui()
	)
	var btn_us := Button.new(); btn_us.text = "НАТО / ПС ЗСУ  ·  11"
	btn_us.custom_minimum_size = Vector2(142, 28); btn_us.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_us, style_card_norm, style_card_hov, style_card_press)
	btn_us.pressed.connect(func():
		if game.net_mode == "host": return
		game.selected_faction = "US"; game.selected_ac_id = "f22"; game.selected_sam_id = "patriot"
		game.selected_tank_id = "t64bv"; game.selected_inf_id = "ua_rifle"
		game.settings.last_faction = "US"; game.settings.last_aircraft = "f22"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui(); game.refresh_mission_ui()
	)
	game.btn_fac_ru = btn_ru; game.btn_fac_us = btn_us
	var fsp := Control.new(); fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l_orb := Label.new(); l_orb.text = "ЛКМ: ОБЗОР 360°  ·  [V] КОКПИТ/ОПТИКА  ·  [Y] СМЕНА РОЛИ"
	l_orb.add_theme_font_size_override("font_size", 9)
	l_orb.add_theme_color_override("font_color", COL_MUTED_TXT)
	frow.add_child(game.btn_role_pilot); frow.add_child(game.btn_role_sam)
	frow.add_child(game.btn_role_tank); frow.add_child(game.btn_role_inf)
	frow.add_child(vdiv)
	frow.add_child(btn_ru); frow.add_child(btn_us)
	frow.add_child(fsp); frow.add_child(l_orb)

	# Horizontal scrollable card row (all 6 jets or 8 SAMs fit side-by-side at 1080p!)
	var car_sc := ScrollContainer.new()
	car_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	car_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	car_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dvb.add_child(car_sc)
	var car_row := HBoxContainer.new()
	car_row.add_theme_constant_override("separation", 6)
	car_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	car_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	car_sc.add_child(car_row)

	game.menu_card_buttons.clear()
	for i in range(16):
		var b := Button.new()
		b.custom_minimum_size = Vector2(158, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_car_norm, style_car_hov, style_car_sel)
		var si := i
		b.pressed.connect(func(): game._on_menu_card_pressed(si))
		car_row.add_child(b); game.menu_card_buttons.append(b)

	# 4. WIDE 2-COLUMN TACTICAL COMMAND SHEET (hidden in АНГАР so the 3D jet owns the screen!)
	var left_panel := PanelContainer.new()
	left_panel.anchor_left = 0.0; left_panel.anchor_right = 1.0; left_panel.anchor_top = 0.0; left_panel.anchor_bottom = 1.0
	left_panel.offset_left = 16; left_panel.offset_right = -334; left_panel.offset_top = 64; left_panel.offset_bottom = -12
	var sheet_sb := make_box(Color(0.08, 0.135, 0.215, 0.93), Color(0.34, 0.68, 0.94, 0.76), 5, 12, 1)
	left_panel.add_theme_stylebox_override("panel", sheet_sb)
	left_panel.visible = false
	menu_panel.add_child(left_panel)
	left_panel_ref = left_panel

	var left_outer := VBoxContainer.new()
	left_outer.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_outer)
	var left_top_rule := ColorRect.new()
	left_top_rule.custom_minimum_size = Vector2(0, 2)
	left_top_rule.color = COL_AMBER
	left_outer.add_child(left_top_rule)

	var left_stack := MarginContainer.new()
	left_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_outer.add_child(left_stack)
	game.menu_tab_pages.clear()
	# Dummy empty hangar page placeholder inside menu_tab_pages for API compatibility
	var ph := Control.new(); ph.visible = false; left_stack.add_child(ph); game.menu_tab_pages["hangar"] = ph

	_build_tab_graphics(game, left_stack)
	_build_tab_flight(game, left_stack)
	_build_tab_keys(game, left_stack, danger_sb, danger_hov)
	_build_tab_audio(game, left_stack)
	_build_tab_online(game, left_stack, start_sb, start_hov, start_press, green_sb, green_hov, danger_sb, danger_hov)
	_build_tab_guide(game, left_stack)

	# 5. RIGHT TTX DOSSIER CARD (top half -> flush above bottom-right launch pod!)
	var right_panel := PanelContainer.new()
	right_panel.anchor_left = 1.0; right_panel.anchor_right = 1.0; right_panel.anchor_top = 0.0; right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -320; right_panel.offset_right = -14; right_panel.offset_top = 64; right_panel.offset_bottom = -178
	right_panel.add_theme_stylebox_override("panel", glass_sb)
	menu_panel.add_child(right_panel)

	var rvb := VBoxContainer.new(); rvb.add_theme_constant_override("separation", 5)
	right_panel.add_child(rvb)
	var right_top_rule := ColorRect.new(); right_top_rule.custom_minimum_size = Vector2(0, 2); right_top_rule.color = COL_AMBER
	rvb.add_child(right_top_rule)

	var r_tag := Label.new(); r_tag.text = "// ТАКТИЧЕСКОЕ ДОСЬЕ"
	r_tag.add_theme_font_size_override("font_size", 10); r_tag.add_theme_color_override("font_color", COL_AMBER)
	rvb.add_child(r_tag)
	game.lbl_spec_name = Label.new(); game.lbl_spec_name.add_theme_font_size_override("font_size", 20); game.lbl_spec_name.clip_text = true
	game.lbl_spec_name.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90)); rvb.add_child(game.lbl_spec_name)
	game.lbl_spec_role = Label.new(); game.lbl_spec_role.add_theme_font_size_override("font_size", 10); game.lbl_spec_role.clip_text = true
	game.lbl_spec_role.add_theme_color_override("font_color", COL_MUTED_TXT); rvb.add_child(game.lbl_spec_role)

	# Selectable Ukrainian Air Force (ПС ЗСУ) livery toggle (shown ONLY for Mirage 2000-5F, Su-27, MiG-29, Su-25, F-16C!)
	btn_livery_ua = Button.new()
	btn_livery_ua.text = "КАМУФЛЯЖ: ПС ЗСУ (УКРАИНА)"
	btn_livery_ua.custom_minimum_size = Vector2(0, 26)
	btn_livery_ua.add_theme_font_size_override("font_size", 10)
	btn_livery_ua.visible = false
	_style_btn(btn_livery_ua, style_card_norm, style_card_hov, style_card_sel, COL_AMBER)
	btn_livery_ua.pressed.connect(func(): game.toggle_selected_ua_livery())
	rvb.add_child(btn_livery_ua)

	var r_div := ColorRect.new(); r_div.custom_minimum_size = Vector2(0, 1); r_div.color = Color(0.42, 0.34, 0.22, 0.56)
	rvb.add_child(r_div)

	game.bar_spec_spd = _make_spec_row(rvb, "МАКС. СКОРОСТЬ", Color(0.92, 0.86, 0.72))
	game.bar_spec_trn = _make_spec_row(rvb, "МАНЁВРЕННОСТЬ / РЛС", Color(0.96, 0.71, 0.22))
	game.bar_spec_stl = _make_spec_row(rvb, "ЭПР / ПЕРЕГРУЗКА ЗУР", Color(0.46, 0.74, 0.78))
	game.bar_spec_hp = _make_spec_row(rvb, "ПРОЧНОСТЬ / БРОНЯ", Color(0.84, 0.36, 0.20))

	var wpn_box := PanelContainer.new()
	var wpn_sb := make_box(COL_RECESS_BG, Color(0.28, 0.33, 0.40, 0.62), 6, 8, 1)
	wpn_sb.border_width_left = 2
	wpn_box.add_theme_stylebox_override("panel", wpn_sb)
	wpn_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var wpn_sc := ScrollContainer.new()
	wpn_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wpn_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wpn_box.add_child(wpn_sc)
	game.lbl_spec_wpns = Label.new(); game.lbl_spec_wpns.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_spec_wpns.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	game.lbl_spec_wpns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.lbl_spec_wpns.add_theme_font_size_override("font_size", 10)
	game.lbl_spec_wpns.add_theme_color_override("font_color", Color(0.89, 0.85, 0.78))
	wpn_sc.add_child(game.lbl_spec_wpns); rvb.add_child(wpn_box)

	# Compact Automatic Procedural Map & Combined-Operation Status Card (100% auto-random, no manual pick!)
	var m_box := PanelContainer.new()
	var m_sb := make_box(Color(0.075, 0.135, 0.22, 0.90), Color(0.38, 0.80, 1.0, 0.78), 4, 6, 1)
	m_sb.border_width_left = 3
	m_box.add_theme_stylebox_override("panel", m_sb)
	var mvb := VBoxContainer.new(); mvb.add_theme_constant_override("separation", 3)
	m_box.add_child(mvb)
	var mhdr := HBoxContainer.new(); mhdr.add_theme_constant_override("separation", 4)
	var ml_t := Label.new(); ml_t.text = "// СЛУЧАЙНАЯ КАРТА И ОПЕРАЦИИ"
	ml_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml_t.add_theme_font_size_override("font_size", 9); ml_t.add_theme_color_override("font_color", COL_AMBER)
	var ml_badge := Label.new(); ml_badge.text = "● АВТО"
	ml_badge.add_theme_font_size_override("font_size", 9); ml_badge.add_theme_color_override("font_color", Color(0.38, 0.98, 0.58))
	mhdr.add_child(ml_t); mhdr.add_child(ml_badge)
	mvb.add_child(mhdr)
	game.lbl_mission_preview = Label.new()
	game.lbl_mission_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_mission_preview.add_theme_font_size_override("font_size", 9)
	game.lbl_mission_preview.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	mvb.add_child(game.lbl_mission_preview)
	rvb.add_child(m_box)
	game.refresh_mission_ui()

	# 6. BOTTOM-RIGHT LAUNCH POD (Battle + Random Mission + Peaceful Sandbox!)
	var launch_pod := PanelContainer.new()
	launch_pod.anchor_left = 1.0; launch_pod.anchor_right = 1.0; launch_pod.anchor_top = 1.0; launch_pod.anchor_bottom = 1.0
	launch_pod.offset_left = -320; launch_pod.offset_right = -14; launch_pod.offset_top = -170; launch_pod.offset_bottom = -12
	var pod_sb := make_box(Color(0.08, 0.135, 0.215, 0.92), Color(0.38, 0.78, 1.0, 0.82), 5, 8, 1)
	pod_sb.border_width_top = 2
	launch_pod.add_theme_stylebox_override("panel", pod_sb)
	menu_panel.add_child(launch_pod)

	var lvb := VBoxContainer.new(); lvb.add_theme_constant_override("separation", 5)
	lvb.alignment = BoxContainer.ALIGNMENT_END
	launch_pod.add_child(lvb)

	game.lbl_menu_status = Label.new(); game.lbl_menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_menu_status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game.lbl_menu_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game.lbl_menu_status.add_theme_font_size_override("font_size", 9)
	game.lbl_menu_status.add_theme_color_override("font_color", COL_MUTED_TXT)
	lvb.add_child(game.lbl_menu_status)

	var pause_row := HBoxContainer.new(); pause_row.add_theme_constant_override("separation", 5)
	lvb.add_child(pause_row)
	game.btn_resume = Button.new(); game.btn_resume.text = "▸ В БОЙ [ESC]"
	game.btn_resume.custom_minimum_size = Vector2(0, 28); game.btn_resume.visible = false
	game.btn_resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.btn_resume.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_resume, green_sb, green_hov, green_hov, Color(0.92, 0.99, 0.93))
	game.btn_resume.pressed.connect(func(): game.resume_match())
	pause_row.add_child(game.btn_resume)

	game.btn_quick_restart = Button.new(); game.btn_quick_restart.text = "РЕСТАРТ [F5]"
	game.btn_quick_restart.custom_minimum_size = Vector2(0, 28); game.btn_quick_restart.visible = false
	game.btn_quick_restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.btn_quick_restart.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_quick_restart, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_quick_restart.pressed.connect(func():
		if game.sandbox_mode: game.start_sandbox()
		else: game.start_match()
	)
	pause_row.add_child(game.btn_quick_restart)

	game.btn_start_main = Button.new(); game.btn_start_main.text = "В БОЙ  //  МИССИЯ 6×6"
	game.btn_start_main.custom_minimum_size = Vector2(0, 44)
	game.btn_start_main.add_theme_font_size_override("font_size", 15)
	_style_btn(game.btn_start_main, start_sb, start_hov, start_press, Color(1.0, 0.98, 0.93))
	game.btn_start_main.pressed.connect(func():
		if game.net_mode == "host": game._start_online_match_host()
		elif game.net_mode == "client": switch_tab(game, "online")
		else: game.start_match()
	)
	lvb.add_child(game.btn_start_main)

	# Separate Sandbox Mode row (peaceful free flight across 180x180 km, zero enemies!)
	var sb_row := HBoxContainer.new(); sb_row.add_theme_constant_override("separation", 4)
	var sb_norm := make_box(Color(0.11, 0.14, 0.17, 0.94), Color(0.38, 0.45, 0.54, 0.88), 6, 5, 1)
	sb_norm.border_width_left = 3
	var sb_hov := make_box(Color(0.16, 0.20, 0.25, 1.0), Color(0.72, 0.78, 0.86, 1.0), 6, 5, 1)
	sb_hov.border_width_left = 3
	game.btn_start_sandbox = Button.new(); game.btn_start_sandbox.text = "☀ ПЕСОЧНИЦА"
	game.btn_start_sandbox.custom_minimum_size = Vector2(126, 29)
	game.btn_start_sandbox.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_start_sandbox, sb_norm, sb_hov, sb_hov, Color(0.92, 0.98, 1.0))
	game.btn_start_sandbox.pressed.connect(func(): game.start_sandbox())
	game.btn_sandbox_spawn = Button.new(); game.btn_sandbox_spawn.text = "ВПП (Аэродром)"
	game.btn_sandbox_spawn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.btn_sandbox_spawn.custom_minimum_size = Vector2(0, 29)
	game.btn_sandbox_spawn.clip_text = true
	game.btn_sandbox_spawn.add_theme_font_size_override("font_size", 9)
	_style_btn(game.btn_sandbox_spawn, style_btn_norm, style_btn_hov, style_btn_press, Color(0.84, 0.94, 0.98))
	game.btn_sandbox_spawn.pressed.connect(func(): game.cycle_sandbox_spawn())
	sb_row.add_child(game.btn_start_sandbox); sb_row.add_child(game.btn_sandbox_spawn)
	lvb.add_child(sb_row)

	# 7. CENTERED GAME OVER PANEL
	var gop := PanelContainer.new()
	gop.set_anchors_preset(Control.PRESET_CENTER)
	gop.offset_left = -330; gop.offset_right = 330; gop.offset_top = -138; gop.offset_bottom = 138
	var go_sb := make_box(Color(0.058, 0.068, 0.084, 0.96), Color(0.93, 0.70, 0.22, 0.90), 10, 18, 1)
	go_sb.border_width_top = 3; go_sb.border_width_bottom = 3
	gop.add_theme_stylebox_override("panel", go_sb); gop.visible = false
	ui_layer.add_child(gop)
	game.gameover_panel = gop

	var gvb := VBoxContainer.new(); gvb.alignment = BoxContainer.ALIGNMENT_CENTER
	gvb.add_theme_constant_override("separation", 14); gop.add_child(gvb)
	game.lbl_go_title = Label.new(); game.lbl_go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_go_title.add_theme_font_size_override("font_size", 26)
	game.lbl_go_title.add_theme_color_override("font_color", COL_AMBER)
	game.lbl_go_sub = Label.new(); game.lbl_go_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_go_sub.add_theme_font_size_override("font_size", 13)
	game.lbl_go_sub.add_theme_color_override("font_color", COL_STEEL_TXT)
	var go_row := HBoxContainer.new(); go_row.alignment = BoxContainer.ALIGNMENT_CENTER
	go_row.add_theme_constant_override("separation", 12)
	var btn_re := Button.new(); btn_re.text = "НОВЫЙ ВЫЛЕТ / РЕВАНШ"; btn_re.custom_minimum_size = Vector2(246, 44)
	btn_re.add_theme_font_size_override("font_size", 12)
	_style_btn(btn_re, start_sb, start_hov, start_press, Color(1.0, 0.98, 0.93))
	btn_re.pressed.connect(func():
		if game.net_mode == "host": game._start_online_match_host()
		elif game.net_mode == "client": game.open_pause_menu(true); switch_tab(game, "online")
		else: game.start_match()
	)
	var btn_gom := Button.new(); btn_gom.text = "В АНГАР / БРИФИНГ"; btn_gom.custom_minimum_size = Vector2(216, 44)
	btn_gom.add_theme_font_size_override("font_size", 12)
	_style_btn(btn_gom, style_btn_norm, style_btn_hov, style_btn_press)
	btn_gom.pressed.connect(func():
		game.open_pause_menu(true)
		if game.net_mode != "solo":
			switch_tab(game, "online")
	)
	go_row.add_child(btn_re); go_row.add_child(btn_gom)
	gvb.add_child(game.lbl_go_title); gvb.add_child(game.lbl_go_sub); gvb.add_child(go_row)

	# 8. POST-EJECTION CHOICE OVERLAY (Switch to Allied Bot / Restart / Lobby)
	var ejp := PanelContainer.new()
	ejp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ejp.offset_left = -320; ejp.offset_right = 320; ejp.offset_top = -215; ejp.offset_bottom = -30
	var ej_sb := make_box(Color(0.058, 0.068, 0.084, 0.95), Color(0.93, 0.70, 0.22, 0.90), 10, 16, 1)
	ej_sb.border_width_top = 3; ej_sb.border_width_bottom = 2
	ejp.add_theme_stylebox_override("panel", ej_sb); ejp.visible = false
	ui_layer.add_child(ejp)
	game.eject_overlay = ejp

	var evb := VBoxContainer.new(); evb.alignment = BoxContainer.ALIGNMENT_CENTER
	evb.add_theme_constant_override("separation", 10); ejp.add_child(evb)
	var lbl_ej_t := Label.new(); lbl_ej_t.text = "КАТАПУЛЬТИРОВАНИЕ · ВЫБОР ДЕЙСТВИЯ"
	lbl_ej_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_ej_t.add_theme_font_size_override("font_size", 18)
	lbl_ej_t.add_theme_color_override("font_color", COL_AMBER)
	game.lbl_eject_status = Label.new(); game.lbl_eject_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_eject_status.add_theme_font_size_override("font_size", 12)
	game.lbl_eject_status.add_theme_color_override("font_color", COL_STEEL_TXT)

	var ebar := ProgressBar.new()
	ebar.min_value = 0.0; ebar.max_value = 4.0; ebar.value = 4.0; ebar.show_percentage = false
	ebar.custom_minimum_size = Vector2(0, 6)
	var ebar_bg := make_box(Color(0.10, 0.12, 0.14, 0.9), Color(0.25, 0.28, 0.30, 0.6), 2, 0, 1)
	var ebar_fg := make_box(Color(0.24, 0.88, 0.48, 0.95), Color(0.32, 0.96, 0.58, 1.0), 2, 0, 0)
	ebar.add_theme_stylebox_override("background", ebar_bg)
	ebar.add_theme_stylebox_override("fill", ebar_fg)
	game.eject_auto_bar = ebar

	var erow := HBoxContainer.new(); erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 10)
	var b_ally := Button.new(); b_ally.text = "[SPACE / 1]  ЗА СОЮЗНОГО БОТА"
	b_ally.custom_minimum_size = Vector2(250, 42); b_ally.add_theme_font_size_override("font_size", 11)
	_style_btn(b_ally, green_sb, green_hov, green_sb, Color(0.98, 1.0, 0.98))
	b_ally.pressed.connect(func(): game._on_eject_ally_pressed())
	game.btn_eject_ally = b_ally

	var b_rst := Button.new(); b_rst.text = "[F5 / 2]  НАЧАТЬ ЗАНОВО"
	b_rst.custom_minimum_size = Vector2(195, 42); b_rst.add_theme_font_size_override("font_size", 11)
	_style_btn(b_rst, start_sb, start_hov, start_press, Color(1.0, 0.98, 0.93))
	b_rst.pressed.connect(func(): game._on_eject_restart())

	var b_lob := Button.new(); b_lob.text = "[ESC / 3]  В ЛОББИ"
	b_lob.custom_minimum_size = Vector2(165, 42); b_lob.add_theme_font_size_override("font_size", 11)
	_style_btn(b_lob, style_btn_norm, style_btn_hov, style_btn_press)
	b_lob.pressed.connect(func(): game._on_eject_lobby())

	erow.add_child(b_ally); erow.add_child(b_rst); erow.add_child(b_lob)
	evb.add_child(lbl_ej_t); evb.add_child(game.lbl_eject_status); evb.add_child(ebar); evb.add_child(erow)

	sync_settings_widgets(game)
	_build_profile_drawer_and_toast(game, menu_panel, ui_layer, green_sb, green_hov, danger_sb, danger_hov)
	_build_loading_overlay(ui_layer)
	refresh_profile_ui(game)
	switch_tab(game, "hangar")


# ============================================================================
# TAB: ГРАФИКА (2-Column Tactical Sheet + Real Monitor & Pixel Scaling!)
# ============================================================================
func _build_tab_graphics(game, parent: MarginContainer) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 8); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["graphics"] = pg

	_make_section_hdr(pg, "ГРАФИКА И ДИСПЛЕЙ 2.2  //  VULKAN FORWARD+ · РЕАЛЬНЫЕ ПИКСЕЛИ", 0)

	var prow := HBoxContainer.new(); prow.add_theme_constant_override("separation", 6); pg.add_child(prow)
	gfx_preset_btns.clear()
	weather_btns.clear()
	for gd in [["ulq", "POTATO"], ["low", "НИЗКИЕ\n720p–1080p"], ["medium", "СРЕДНИЕ\nБАЛАНС"], ["high", "ВЫСОКИЕ ★\nСТАНДАРТ 2.2"], ["movie", "КИНО + RT\nSDFGI · УЛЬТРА"]]:
		var b := Button.new(); b.text = String(gd[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_card_norm, style_card_hov, style_card_press)
		var gk := String(gd[0])
		b.pressed.connect(func():
			var prev_td: int = game.settings.terrain_detail
			var prev_wq: int = game.settings.water_quality
			var prev_pot: bool = game.settings.quality_preset in ["ulq", "potato"]
			game.settings.apply_quality_preset(gk)
			game.settings.save_settings()
			var new_pot: bool = game.settings.quality_preset in ["ulq", "potato"]
			game.apply_all_graphics((prev_td != game.settings.terrain_detail) or (prev_wq != game.settings.water_quality) or (prev_pot != new_pot))
			sync_settings_widgets(game)
		)
		prow.add_child(b); gfx_preset_btns[gk] = b

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pg.add_child(sc)
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 12)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(cols)

	# --- LEFT COLUMN: Real Monitor Display, Pixel Scaling & System Requirements ---
	var col_l := VBoxContainer.new(); col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_l.add_theme_constant_override("separation", 9); cols.add_child(col_l)

	var disp_vb := _make_card_box(col_l, Color(0.95, 0.70, 0.22, 0.85), 11)
	_make_section_hdr(disp_vb, "МОНИТОР, РАЗРЕШЕНИЕ И РЕАЛЬНЫЕ ПИКСЕЛИ", 0)

	var live_box := PanelContainer.new()
	live_box.add_theme_stylebox_override("panel", make_box(Color(0.06, 0.048, 0.024, 0.96), Color(0.93, 0.70, 0.22, 0.70), 6, 7, 1))
	lbl_disp_live = Label.new(); lbl_disp_live.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_disp_live.add_theme_font_size_override("font_size", 10)
	lbl_disp_live.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
	lbl_disp_live.text = "МОНИТОР: определение..."
	live_box.add_child(lbl_disp_live); disp_vb.add_child(live_box)

	var res_row := HBoxContainer.new(); res_row.add_theme_constant_override("separation", 6)
	var l_res := Label.new(); l_res.text = "Разрешение 3D / окна:"; l_res.custom_minimum_size = Vector2(168, 0)
	l_res.add_theme_font_size_override("font_size", 11); l_res.add_theme_color_override("font_color", COL_STEEL_TXT)
	opt_res = OptionButton.new(); opt_res.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_res.custom_minimum_size = Vector2(0, 28); opt_res.clip_text = true
	opt_res.add_theme_font_size_override("font_size", 11)
	_style_btn(opt_res, style_btn_norm, style_btn_hov, style_btn_press)
	var rpop := opt_res.get_popup()
	if rpop != null:
		rpop.add_theme_stylebox_override("panel", make_box(Color(0.036, 0.031, 0.025, 0.99), Color(0.42, 0.48, 0.56, 0.80), 6, 4, 1))
		rpop.add_theme_stylebox_override("hover", make_box(Color(0.18, 0.13, 0.055, 1.0), Color(0.93, 0.70, 0.22, 0.98), 6, 4, 1))
	opt_res.item_selected.connect(func(i: int):
		if i >= 0 and i < _res_keys.size():
			game.settings.resolution = _res_keys[i]
			game.settings.save_settings()
			game.apply_all_graphics(false)
			refresh_display_telemetry(game)
	)
	var btn_ref_mon := Button.new(); btn_ref_mon.text = "↻ МОНИТОР"
	btn_ref_mon.custom_minimum_size = Vector2(88, 28); btn_ref_mon.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_ref_mon, style_btn_norm, style_btn_hov, style_btn_press, COL_AMBER_SOFT)
	btn_ref_mon.tooltip_text = "Перечитать родное разрешение и частоту Гц монитора"
	btn_ref_mon.pressed.connect(func():
		populate_monitor_resolutions(game)
		game.apply_all_graphics(false)
	)
	res_row.add_child(l_res); res_row.add_child(opt_res); res_row.add_child(btn_ref_mon)
	disp_vb.add_child(res_row)

	var pm_labels := []; for pm in SettingsManager.PIXEL_SCALE_OPTIONS: pm_labels.append(String(pm[1]))
	opt_pixel_mode = _make_opt_row(disp_vb, "Режим пикселей:", pm_labels, 168)
	opt_pixel_mode.item_selected.connect(func(i: int):
		game.settings.pixel_scale_mode = String(SettingsManager.PIXEL_SCALE_OPTIONS[clampi(i, 0, SettingsManager.PIXEL_SCALE_OPTIONS.size() - 1)][0])
		game.settings.save_settings(); game.apply_all_graphics(false); refresh_display_telemetry(game)
	)

	var rsc := _make_slider_row(disp_vb, "Масштаб пикселей 3D:", 0.25, 1.50, 0.05, 168)
	sl_render_scale = rsc[0]; lv_render_scale = rsc[1]
	sl_render_scale.value_changed.connect(func(v: float):
		game.settings.render_scale = v
		lv_render_scale.text = "%d%%" % int(round(v * 100.0))
		game.settings.save_settings()
		game.apply_all_graphics(false)
		refresh_display_telemetry(game)
	)

	opt_winmode = _make_opt_row(disp_vb, "Режим экрана:", ["Оконный", "Развёрнутое окно", "Без рамок", "Полный экран"], 168)
	opt_winmode.item_selected.connect(func(i: int):
		var modes := ["windowed", "maximized", "borderless", "fullscreen"]
		game.settings.window_mode = modes[clampi(i, 0, 3)]
		game.settings.save_settings(); game.apply_all_graphics(false); refresh_display_telemetry(game)
	)

	var fps_labels := []
	for f in SettingsManager.FPS_OPTIONS:
		fps_labels.append("Без лимита" if f == 0 else "%d FPS" % f)
	opt_fps = _make_opt_row(disp_vb, "Лимит FPS:", fps_labels, 168)
	opt_fps.item_selected.connect(func(i: int):
		game.settings.fps_limit = int(SettingsManager.FPS_OPTIONS[i])
		game.settings.save_settings(); game.apply_all_graphics(false)
	)

	var px_note := Label.new(); px_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	px_note.add_theme_font_size_override("font_size", 9); px_note.add_theme_color_override("font_color", COL_MUTED_TXT)
	px_note.text = "Разрешение реально меняет буфер рендера Vulkan 3D во всех режимах окна (вкл. полный экран и SSAA > 100%). Выберите «Реальные пиксели 1:1» + 640×360 / 960×540 для чётких видимых пикселей — меню остаётся читаемым."
	disp_vb.add_child(px_note)

	var req_vb := _make_card_box(col_l, Color(0.86, 0.56, 0.18, 0.80), 11)
	var req_hdr := Label.new(); req_hdr.text = "// СИСТЕМНЫЕ ТРЕБОВАНИЯ ПРОФИЛЯ  (NVIDIA / AMD)"
	req_hdr.add_theme_font_size_override("font_size", 10); req_hdr.add_theme_color_override("font_color", COL_AMBER)
	req_vb.add_child(req_hdr)
	lbl_sysreq = Label.new(); lbl_sysreq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sysreq.add_theme_font_size_override("font_size", 10); lbl_sysreq.add_theme_color_override("font_color", COL_STEEL_TXT)
	req_vb.add_child(lbl_sysreq)

	var stat_vb := _make_card_box(col_l, Color(0, 0, 0, 0), 9)
	lbl_gfx_status = Label.new(); lbl_gfx_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_gfx_status.add_theme_font_size_override("font_size", 10); lbl_gfx_status.add_theme_color_override("font_color", COL_DIM_TXT)
	stat_vb.add_child(lbl_gfx_status)

	# --- RIGHT COLUMN: AA, World, Shadows, Lighting, HDR & Checkboxes ---
	var col_r := VBoxContainer.new(); col_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_r.add_theme_constant_override("separation", 9); cols.add_child(col_r)

	var aa_vb := _make_card_box(col_r, Color(0, 0, 0, 0), 10)
	_make_section_hdr(aa_vb, "СГЛАЖИВАНИЕ, FSR 2.2 И ЧЁТКОСТЬ", 0)
	var aa_labels := []; for a in SettingsManager.AA_OPTIONS: aa_labels.append(String(a[1]))
	opt_aa = _make_opt_row(aa_vb, "Сглаживание / FSR 2.2:", aa_labels, 178)
	opt_aa.item_selected.connect(func(i: int):
		var mode_k := String(SettingsManager.AA_OPTIONS[i][0])
		game.settings.aa_mode = mode_k
		if mode_k != "off" and game.settings.pixel_scale_mode == "pixel_crisp":
			game.settings.pixel_scale_mode = "auto"
		# Suggest standard scale ONCE on preset pick without locking manual slider!
		match mode_k:
			"fxaa", "taa", "fsr2_native", "msaa2", "msaa2_taa", "msaa4_taa": game.settings.render_scale = 1.0
			"fsr2_quality": game.settings.render_scale = 0.67
			"fsr2_balanced": game.settings.render_scale = 0.59
			"fsr2_perf": game.settings.render_scale = 0.50
		game.settings.save_settings(); game.apply_all_graphics(false); sync_settings_widgets(game)
	)
	opt_msaa = opt_aa

	var rfs := _make_slider_row(aa_vb, "Мягкость FSR (0=резко):", 0.0, 2.0, 0.05, 178)
	sl_fsr_sharp = rfs[0]; lv_fsr_sharp = rfs[1]
	sl_fsr_sharp.value_changed.connect(func(v: float): game.settings.fsr_sharpness = v; lv_fsr_sharp.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	opt_aniso = _make_opt_row(aa_vb, "Анизотропная фильтрация:", ["Выкл (1×)", "2× AF", "4× AF", "8× AF", "16× AF"], 178)
	opt_aniso.item_selected.connect(func(i: int): game.settings.anisotropy = i; game.settings.save_settings(); game.apply_all_graphics(false))

	var w_vb := _make_card_box(col_r, Color(0, 0, 0, 0), 10)
	_make_section_hdr(w_vb, "МИР, ВОДА, ОАЗИСЫ И ТЕНИ", 0)
	opt_shadows = _make_opt_row(w_vb, "Качество теней:", ["Выкл", "Низкие (1024)", "Средние (2048)", "Высокие (4096)", "Ультра (8192)"], 178)
	opt_shadows.item_selected.connect(func(i: int): game.settings.shadow_quality = i; game.settings.save_settings(); game.apply_all_graphics(false))

	opt_water = _make_opt_row(w_vb, "Качество воды 2.0:", ["Простое (плоская)", "Стандарт (берег + пена)", "Высокое (3D-волны)", "Кино (72×72 + SSR)"], 178)
	opt_water.item_selected.connect(func(i: int):
		if game.settings.water_quality != i:
			game.settings.water_quality = i; game.settings.save_settings(); game.apply_all_graphics(not game.running)
	)

	opt_terrain = _make_opt_row(w_vb, "Сетка террейна:", ["Низкая (240×240)", "Средняя (310×310)", "Высокая (400×400)"], 178)
	opt_terrain.item_selected.connect(func(i: int):
		if game.settings.terrain_detail != i:
			game.settings.terrain_detail = i; game.settings.save_settings(); game.apply_all_graphics(not game.running)
	)

	var rd := _make_slider_row(w_vb, "Дальность прорисовки:", 18000.0, 96000.0, 2000.0, 178)
	sl_draw_dist = rd[0]; lv_draw_dist = rd[1]
	sl_draw_dist.value_changed.connect(func(v: float): game.settings.draw_distance = v; lv_draw_dist.text = "%d км" % int(v / 1000.0); game.settings.save_settings(); game.apply_all_graphics(false))

	var hdr_vb := _make_card_box(col_r, Color(0, 0, 0, 0), 10)
	_make_section_hdr(hdr_vb, "СОЛНЦЕ, HDR, ТРАССИРОВКА И ЭФФЕКТЫ", 0)
	var tm_labels := []; for tm in SettingsManager.TONEMAP_OPTIONS: tm_labels.append(String(tm[1]))
	opt_tonemap = _make_opt_row(hdr_vb, "Тонмаппинг (HDR):", tm_labels, 178)
	opt_tonemap.item_selected.connect(func(i: int):
		game.settings.tonemap_mode = String(SettingsManager.TONEMAP_OPTIONS[i][0])
		game.settings.save_settings(); game.apply_all_graphics(false)
	)
	var rexp := _make_slider_row(hdr_vb, "Экспозиция:", 0.75, 1.35, 0.02, 178)
	sl_exposure = rexp[0]; lv_exposure = rexp[1]
	sl_exposure.value_changed.connect(func(v: float): game.settings.exposure_bias = v; lv_exposure.text = "%.2f×" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var rcon := _make_slider_row(hdr_vb, "Контраст:", 0.90, 1.30, 0.02, 178)
	sl_contrast = rcon[0]; lv_contrast = rcon[1]
	sl_contrast.value_changed.connect(func(v: float): game.settings.contrast_val = v; lv_contrast.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var rsat := _make_slider_row(hdr_vb, "Насыщенность:", 0.75, 1.35, 0.02, 178)
	sl_saturation = rsat[0]; lv_saturation = rsat[1]
	sl_saturation.value_changed.connect(func(v: float): game.settings.saturation_val = v; lv_saturation.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var grid_t := GridContainer.new(); grid_t.columns = 2; grid_t.add_theme_constant_override("h_separation", 12); grid_t.add_theme_constant_override("v_separation", 3)
	hdr_vb.add_child(grid_t)
	chk_ray_tracing = CheckBox.new(); chk_ray_tracing.text = "Трассировка (SDFGI + RT)"; grid_t.add_child(chk_ray_tracing)
	chk_frustum_cull = CheckBox.new(); chk_frustum_cull.text = "FOV-стриминг (в взгляде)"; grid_t.add_child(chk_frustum_cull)
	chk_ssr = CheckBox.new(); chk_ssr.text = "Отражения (SSR)"; grid_t.add_child(chk_ssr)
	chk_ssil = CheckBox.new(); chk_ssil.text = "Глобальный свет (SSIL)"; grid_t.add_child(chk_ssil)
	chk_ssao = CheckBox.new(); chk_ssao.text = "Затенение (SSAO)"; grid_t.add_child(chk_ssao)
	chk_volfog = CheckBox.new(); chk_volfog.text = "Объёмный туман"; grid_t.add_child(chk_volfog)
	chk_fog = CheckBox.new(); chk_fog.text = "Знойная дымка горизонта"; grid_t.add_child(chk_fog)
	chk_bloom = CheckBox.new(); chk_bloom.text = "Bloom / свечение солнца"; grid_t.add_child(chk_bloom)
	chk_deband = CheckBox.new(); chk_deband.text = "Debanding (гладкое небо)"; grid_t.add_child(chk_deband)
	chk_vsync = CheckBox.new(); chk_vsync.text = "V-Sync"; grid_t.add_child(chk_vsync)
	for cb in [chk_ray_tracing, chk_frustum_cull, chk_ssr, chk_ssil, chk_ssao, chk_volfog, chk_fog, chk_bloom, chk_deband, chk_vsync]:
		_style_checkbox(cb as CheckBox)
	chk_ray_tracing.toggled.connect(func(v: bool): game.settings.ray_tracing_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false); sync_settings_widgets(game))
	chk_frustum_cull.toggled.connect(func(v: bool): game.settings.frustum_culling_enabled = v; game.settings.save_settings(); sync_settings_widgets(game))
	chk_ssr.toggled.connect(func(v: bool): game.settings.ssr_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_ssil.toggled.connect(func(v: bool): game.settings.ssil_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_ssao.toggled.connect(func(v: bool): game.settings.ssao_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_volfog.toggled.connect(func(v: bool): game.settings.volumetric_fog = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_fog.toggled.connect(func(v: bool): game.settings.fog_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_bloom.toggled.connect(func(v: bool): game.settings.bloom_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_deband.toggled.connect(func(v: bool): game.settings.debanding_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))
	chk_vsync.toggled.connect(func(v: bool): game.settings.vsync_enabled = v; game.settings.save_settings(); game.apply_all_graphics(false))


# ============================================================================
# TAB: ОНЛАЙН (2-Column Tactical VS Briefing Room + LAN Discovery + Radio Chat)
# ============================================================================
func _build_tab_online(game, parent: MarginContainer, start_sb: StyleBoxFlat, start_hov: StyleBoxFlat, start_press: StyleBoxFlat, green_sb: StyleBoxFlat, green_hov: StyleBoxFlat, danger_sb: StyleBoxFlat, danger_hov: StyleBoxFlat) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 9); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["online"] = pg

	_make_section_hdr(pg, "ТАКТИЧЕСКАЯ БРИФИНГ-КОМНАТА  //  ENET UDP · LAN / RADMIN / UPnP", 0)

	# --- TOP 2-SLOT VS ARENA HEADER ---
	var vs_row := HBoxContainer.new(); vs_row.add_theme_constant_override("separation", 8)
	pg.add_child(vs_row)

	var host_card := PanelContainer.new(); host_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hcsb := make_box(Color(0.068, 0.042, 0.032, 0.96), Color(0.86, 0.34, 0.20, 0.88), 0, 10, 1)
	hcsb.border_width_left = 4; host_card.add_theme_stylebox_override("panel", hcsb)
	vs_row.add_child(host_card)
	var hcvb := VBoxContainer.new(); hcvb.add_theme_constant_override("separation", 2); host_card.add_child(hcvb)
	var h_hdr_row := HBoxContainer.new(); hcvb.add_child(h_hdr_row)
	var h_tag := Label.new(); h_tag.text = "СЛОТ 1  //  ХОСТ · ВКС РФ"; h_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_tag.add_theme_font_size_override("font_size", 9); h_tag.add_theme_color_override("font_color", Color(0.96, 0.56, 0.38))
	game.lbl_net_badge_host = Label.new(); game.lbl_net_badge_host.text = "● ЛОКАЛЬНО"
	game.lbl_net_badge_host.add_theme_font_size_override("font_size", 10)
	h_hdr_row.add_child(h_tag); h_hdr_row.add_child(game.lbl_net_badge_host)
	game.lbl_net_slot_host = Label.new(); game.lbl_net_slot_host.text = "HOST\nСу-35С"
	game.lbl_net_slot_host.add_theme_font_size_override("font_size", 13); game.lbl_net_slot_host.add_theme_color_override("font_color", COL_STEEL_TXT)
	hcvb.add_child(game.lbl_net_slot_host)

	var ping_card := PanelContainer.new(); ping_card.custom_minimum_size = Vector2(106, 62)
	var pcsb := make_box(Color(0.052, 0.042, 0.026, 0.98), COL_AMBER, 0, 6, 1)
	pcsb.border_width_top = 2; pcsb.border_width_bottom = 2
	ping_card.add_theme_stylebox_override("panel", pcsb)
	vs_row.add_child(ping_card)
	game.lbl_net_ping = Label.new(); game.lbl_net_ping.text = "VS\n6×6"
	game.lbl_net_ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_net_ping.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game.lbl_net_ping.add_theme_font_size_override("font_size", 13)
	game.lbl_net_ping.add_theme_color_override("font_color", COL_AMBER)
	ping_card.add_child(game.lbl_net_ping)

	var cli_card := PanelContainer.new(); cli_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ccsb := make_box(Color(0.032, 0.048, 0.058, 0.96), Color(0.38, 0.68, 0.84, 0.85), 0, 10, 1)
	ccsb.border_width_right = 4; cli_card.add_theme_stylebox_override("panel", ccsb)
	vs_row.add_child(cli_card)
	var ccvb := VBoxContainer.new(); ccvb.add_theme_constant_override("separation", 2); cli_card.add_child(ccvb)
	var c_hdr_row := HBoxContainer.new(); ccvb.add_child(c_hdr_row)
	game.lbl_net_badge_client = Label.new(); game.lbl_net_badge_client.text = "○ ОЖИДАНИЕ"
	game.lbl_net_badge_client.add_theme_font_size_override("font_size", 10)
	var c_tag := Label.new(); c_tag.text = "СЛОТ 2  //  ИГРОК 2 · ВВС США"; c_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c_tag.add_theme_font_size_override("font_size", 9); c_tag.add_theme_color_override("font_color", Color(0.56, 0.82, 0.96))
	c_hdr_row.add_child(game.lbl_net_badge_client); c_hdr_row.add_child(c_tag)
	game.lbl_net_slot_client = Label.new(); game.lbl_net_slot_client.text = "ПУСТОЙ СЛОТ\nОжидание подключения..."
	game.lbl_net_slot_client.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	game.lbl_net_slot_client.add_theme_font_size_override("font_size", 13); game.lbl_net_slot_client.add_theme_color_override("font_color", COL_STEEL_TXT)
	ccvb.add_child(game.lbl_net_slot_client)

	# --- TWO BALANCED COLUMNS: Left Controls + LAN Auto-Discovery | Right Radio Chat ---
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL; pg.add_child(cols)

	var col_l := VBoxContainer.new(); col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_l.size_flags_stretch_ratio = 1.15; col_l.add_theme_constant_override("separation", 7); cols.add_child(col_l)

	var conn_vb := _make_card_box(col_l, Color(0.95, 0.70, 0.22, 0.75), 10)
	var cs_row := HBoxContainer.new(); cs_row.add_theme_constant_override("separation", 6)
	var l_cs := Label.new(); l_cs.text = "ПОЗЫВНОЙ:"; l_cs.custom_minimum_size = Vector2(82, 0)
	l_cs.add_theme_font_size_override("font_size", 10); l_cs.add_theme_color_override("font_color", COL_AMBER)
	game.net_callsign_input = LineEdit.new(); game.net_callsign_input.text = game.settings.callsign
	game.net_callsign_input.max_length = 16; game.net_callsign_input.placeholder_text = "VIPER-01"
	game.net_callsign_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.net_callsign_input.add_theme_stylebox_override("normal", style_input)
	game.net_callsign_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_callsign_input.add_theme_font_size_override("font_size", 11)
	game.net_callsign_input.text_changed.connect(game._on_callsign_changed)
	cs_row.add_child(l_cs); cs_row.add_child(game.net_callsign_input)
	conn_vb.add_child(cs_row)

	var ip_row := HBoxContainer.new(); ip_row.add_theme_constant_override("separation", 5)
	var li := Label.new(); li.text = "IP:"; li.custom_minimum_size = Vector2(22, 0)
	li.add_theme_font_size_override("font_size", 10); li.add_theme_color_override("font_color", COL_AMBER)
	game.net_ip_input = LineEdit.new(); game.net_ip_input.text = game.settings.net_last_ip
	game.net_ip_input.placeholder_text = "IP хоста (LAN / Radmin / внешний)"
	game.net_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.net_ip_input.add_theme_stylebox_override("normal", style_input)
	game.net_ip_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_ip_input.add_theme_font_size_override("font_size", 11)
	var lp := Label.new(); lp.text = ":"
	lp.add_theme_font_size_override("font_size", 12); lp.add_theme_color_override("font_color", COL_MUTED_TXT)
	game.net_port_input = LineEdit.new(); game.net_port_input.text = str(game.settings.net_last_port)
	game.net_port_input.custom_minimum_size = Vector2(62, 0)
	game.net_port_input.add_theme_stylebox_override("normal", style_input)
	game.net_port_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_port_input.add_theme_font_size_override("font_size", 11)
	game.btn_net_copy_ip = Button.new(); game.btn_net_copy_ip.text = "КОПИР."
	game.btn_net_copy_ip.custom_minimum_size = Vector2(68, 28); game.btn_net_copy_ip.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_copy_ip, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_net_copy_ip.tooltip_text = "Скопировать инвайт-код IP:PORT"
	game.btn_net_copy_ip.pressed.connect(game._copy_host_ip_to_clipboard)
	game.btn_net_paste_ip = Button.new(); game.btn_net_paste_ip.text = "ВСТАВИТЬ"
	game.btn_net_paste_ip.custom_minimum_size = Vector2(76, 28); game.btn_net_paste_ip.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_paste_ip, style_btn_norm, style_btn_hov, style_btn_press, COL_AMBER_SOFT)
	game.btn_net_paste_ip.tooltip_text = "Вставить IP:PORT из буфера обмена"
	game.btn_net_paste_ip.pressed.connect(game._paste_and_fill_ip)
	ip_row.add_child(li); ip_row.add_child(game.net_ip_input); ip_row.add_child(lp)
	ip_row.add_child(game.net_port_input); ip_row.add_child(game.btn_net_copy_ip); ip_row.add_child(game.btn_net_paste_ip)
	conn_vb.add_child(ip_row)

	var rules_row := HBoxContainer.new(); rules_row.add_theme_constant_override("separation", 6)
	game.btn_net_mode_toggle = Button.new(); game.btn_net_mode_toggle.text = "ФОРМАТ: 6 × 6  (БОТЫ + ПВО)"
	game.btn_net_mode_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_net_mode_toggle.custom_minimum_size = Vector2(0, 32)
	game.btn_net_mode_toggle.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_mode_toggle, style_card_norm, style_card_hov, style_card_press)
	game.btn_net_mode_toggle.pressed.connect(game._toggle_net_duel_mode)
	game.btn_net_score_limit = Button.new(); game.btn_net_score_limit.text = "ЛИМИТ: %d ОЧК." % game.settings.net_score_limit
	game.btn_net_score_limit.custom_minimum_size = Vector2(132, 32); game.btn_net_score_limit.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_score_limit, style_card_norm, style_card_hov, style_card_press, COL_AMBER_SOFT)
	game.btn_net_score_limit.pressed.connect(game._cycle_net_score_limit)
	rules_row.add_child(game.btn_net_mode_toggle); rules_row.add_child(game.btn_net_score_limit)
	conn_vb.add_child(rules_row)

	var act_row := HBoxContainer.new(); act_row.add_theme_constant_override("separation", 6)
	game.btn_net_host = Button.new(); game.btn_net_host.text = "СОЗДАТЬ ЛОББИ  (ВКС РФ)"
	game.btn_net_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_net_host.custom_minimum_size = Vector2(0, 38)
	game.btn_net_host.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_net_host, start_sb, start_hov, start_press, Color(1.0, 0.98, 0.93))
	game.btn_net_host.pressed.connect(game._host_online_lobby)
	game.btn_net_join = Button.new(); game.btn_net_join.text = "ПОДКЛЮЧИТЬСЯ  (USAF)"
	game.btn_net_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_net_join.custom_minimum_size = Vector2(0, 38)
	game.btn_net_join.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_net_join, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_net_join.pressed.connect(game._join_online_lobby)
	act_row.add_child(game.btn_net_host); act_row.add_child(game.btn_net_join)
	conn_vb.add_child(act_row)

	var rdy_row := HBoxContainer.new(); rdy_row.add_theme_constant_override("separation", 6)
	game.btn_net_ready = Button.new(); game.btn_net_ready.text = "ПОДТВЕРДИТЬ ГОТОВНОСТЬ"
	game.btn_net_ready.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_net_ready.custom_minimum_size = Vector2(0, 34)
	game.btn_net_ready.add_theme_font_size_override("font_size", 10); game.btn_net_ready.visible = false
	_style_btn(game.btn_net_ready, style_card_norm, style_card_hov, style_card_sel, COL_AMBER)
	game.btn_net_ready.pressed.connect(game._toggle_net_ready)
	game.btn_net_leave = Button.new(); game.btn_net_leave.text = "✕ ВЫЙТИ"
	game.btn_net_leave.custom_minimum_size = Vector2(96, 34); game.btn_net_leave.add_theme_font_size_override("font_size", 10)
	game.btn_net_leave.visible = false
	_style_btn(game.btn_net_leave, danger_sb, danger_hov, danger_hov, Color(0.98, 0.84, 0.80))
	game.btn_net_leave.pressed.connect(game._leave_online_lobby)
	rdy_row.add_child(game.btn_net_ready); rdy_row.add_child(game.btn_net_leave)
	conn_vb.add_child(rdy_row)

	game.btn_net_start = Button.new(); game.btn_net_start.text = "ЗАПУСТИТЬ ОНЛАЙН-БОЙ  (2/2)"
	game.btn_net_start.custom_minimum_size = Vector2(0, 40); game.btn_net_start.add_theme_font_size_override("font_size", 12)
	_style_btn(game.btn_net_start, green_sb, green_hov, green_hov, Color(0.92, 0.99, 0.94))
	game.btn_net_start.visible = false; game.btn_net_start.pressed.connect(game._start_online_match_host)
	conn_vb.add_child(game.btn_net_start)

	var st_box := PanelContainer.new()
	var ssb := make_box(Color(0.022, 0.020, 0.016, 0.96), Color(0.32, 0.37, 0.44, 0.65), 6, 7, 1)
	ssb.border_width_left = 3; st_box.add_theme_stylebox_override("panel", ssb)
	game.lbl_net_status = Label.new(); game.lbl_net_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_net_status.add_theme_font_size_override("font_size", 10)
	game.lbl_net_status.add_theme_color_override("font_color", Color(0.46, 0.94, 0.60))
	st_box.add_child(game.lbl_net_status); conn_vb.add_child(st_box)

	# LAN / Radmin Auto-Discovery Panel
	var lan_vb := _make_card_box(col_l, Color(0, 0, 0, 0), 9)
	_make_section_hdr(lan_vb, "АВТОПОИСК ЛОББИ  (LAN / RADMIN VPN · UDP 24566)", 0)
	var lan_sc := ScrollContainer.new(); lan_sc.custom_minimum_size = Vector2(0, 72)
	lan_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; lan_vb.add_child(lan_sc)
	game.net_lan_list = VBoxContainer.new(); game.net_lan_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.net_lan_list.add_theme_constant_override("separation", 4); lan_sc.add_child(game.net_lan_list)
	var lan_wait := Label.new(); lan_wait.text = "Поиск лобби в LAN / Radmin VPN (UDP 24566)..."
	lan_wait.add_theme_font_size_override("font_size", 10); lan_wait.add_theme_color_override("font_color", COL_DIM_TXT)
	game.net_lan_list.add_child(lan_wait)

	# Local IP / UPnP info card
	var ip_vb := _make_card_box(col_l, Color(0, 0, 0, 0), 8)
	game.lbl_net_ip_info = Label.new(); game.lbl_net_ip_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_net_ip_info.add_theme_font_size_override("font_size", 9)
	game.lbl_net_ip_info.add_theme_color_override("font_color", COL_MUTED_TXT)
	game.lbl_net_ip_info.text = game._format_ip_summary()
	ip_vb.add_child(game.lbl_net_ip_info)

	# --- RIGHT COLUMN: Tactical Radio Log & Lobby Chat ---
	var chat_pc := PanelContainer.new(); chat_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_pc.size_flags_vertical = Control.SIZE_EXPAND_FILL; chat_pc.size_flags_stretch_ratio = 0.85
	var ch_sb := make_box(COL_RECESS_BG, Color(0.30, 0.35, 0.42, 0.70), 6, 10, 1)
	ch_sb.border_width_top = 2; chat_pc.add_theme_stylebox_override("panel", ch_sb)
	cols.add_child(chat_pc)

	var ch_vb := VBoxContainer.new(); ch_vb.add_theme_constant_override("separation", 7); chat_pc.add_child(ch_vb)
	_make_section_hdr(ch_vb, "РАДИОЭФИР И ЧАТ БРИФИНГА", 0)
	var ch_sc := ScrollContainer.new(); ch_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; ch_vb.add_child(ch_sc)
	game.net_chat_scroll = ch_sc
	game.lbl_net_chat = Label.new(); game.lbl_net_chat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_net_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.lbl_net_chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game.lbl_net_chat.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	game.lbl_net_chat.add_theme_font_size_override("font_size", 10)
	game.lbl_net_chat.add_theme_color_override("font_color", Color(0.88, 0.85, 0.76))
	ch_sc.add_child(game.lbl_net_chat)

	var ch_in_row := HBoxContainer.new(); ch_in_row.add_theme_constant_override("separation", 6)
	game.net_chat_input = LineEdit.new(); game.net_chat_input.placeholder_text = "Сообщение в эфир (Enter)..."
	game.net_chat_input.max_length = 120; game.net_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.net_chat_input.add_theme_stylebox_override("normal", style_input)
	game.net_chat_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_chat_input.add_theme_font_size_override("font_size", 11)
	game.net_chat_input.text_submitted.connect(func(_t: String): game._send_net_chat_msg())
	game.btn_net_chat_send = Button.new(); game.btn_net_chat_send.text = "ОТПРАВИТЬ"
	game.btn_net_chat_send.custom_minimum_size = Vector2(96, 30); game.btn_net_chat_send.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_chat_send, style_btn_norm, style_btn_hov, style_btn_press, COL_AMBER)
	game.btn_net_chat_send.pressed.connect(game._send_net_chat_msg)
	ch_in_row.add_child(game.net_chat_input); ch_in_row.add_child(game.btn_net_chat_send)
	ch_vb.add_child(ch_in_row)


# ============================================================================
# TAB: ПОЛЁТ (2-Column Balanced Sheet)
# ============================================================================
func _build_tab_flight(game, parent: MarginContainer) -> void:
	var sc := ScrollContainer.new(); sc.visible = false
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc); game.menu_tab_pages["flight"] = sc
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 12)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(cols)

	var col_l := VBoxContainer.new(); col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_l.add_theme_constant_override("separation", 9); cols.add_child(col_l)
	var vb_d := _make_card_box(col_l, Color(0.95, 0.70, 0.22, 0.78), 11)
	_make_section_hdr(vb_d, "УРОВЕНЬ СЛОЖНОСТИ БОЯ", 0)
	var drow := HBoxContainer.new(); drow.add_theme_constant_override("separation", 6); vb_d.add_child(drow)
	diff_btns.clear()
	for dd in [["easy", "ЛЁГКАЯ\nКАДЕТ"], ["medium", "СРЕДНЯЯ\nСТАНДАРТ"], ["hardcore", "РЕАЛИСТИЧНАЯ\nХАРДКОР"]]:
		var db := Button.new(); db.text = String(dd[1]); db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 44); db.add_theme_font_size_override("font_size", 10)
		_style_btn(db, style_card_norm, style_card_hov, style_card_press)
		var dk := String(dd[0])
		db.pressed.connect(func():
			game.settings.difficulty = dk; game.settings.save_settings()
			sync_settings_widgets(game); game._refresh_menu_cards()
		)
		drow.add_child(db); diff_btns[dk] = db
	lbl_diff_desc = Label.new(); lbl_diff_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_diff_desc.add_theme_font_size_override("font_size", 10); lbl_diff_desc.add_theme_color_override("font_color", COL_MUTED_TXT)
	vb_d.add_child(lbl_diff_desc)

	var vb_m := _make_card_box(col_l, Color(0, 0, 0, 0), 11)
	_make_section_hdr(vb_m, "РЕЖИМ УПРАВЛЕНИЯ", 0)
	var mrow := HBoxContainer.new(); mrow.add_theme_constant_override("separation", 6); vb_m.add_child(mrow)
	flight_mode_btns.clear()
	for md in [["kb_assisted", "КЛАВИАТУРА\nСТАБ. СДУ"], ["kb_full", "КЛАВИАТУРА\nFULL-REAL"], ["mouse_kb", "МЫШЬ +\nКЛАВИАТУРА"]]:
		var b := Button.new(); b.text = String(md[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44); b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_card_norm, style_card_hov, style_card_press)
		var mk := String(md[0])
		b.pressed.connect(func(): game.settings.control_mode = mk; game.settings.save_settings(); sync_settings_widgets(game))
		mrow.add_child(b); flight_mode_btns[mk] = b

	chk_invert_pitch = CheckBox.new(); chk_invert_pitch.text = "Инвертировать тангаж (W = нос вверх, S = вниз)"
	chk_auto_trim = CheckBox.new(); chk_auto_trim.text = "Авто-триммер асимметрии подвесок"
	chk_mouse_fire = CheckBox.new(); chk_mouse_fire.text = "Огонь с ЛКМ / ПКМ дополнительно к клавиатуре"
	for cb in [chk_invert_pitch, chk_auto_trim, chk_mouse_fire]:
		_style_checkbox(cb); vb_m.add_child(cb)
	chk_invert_pitch.toggled.connect(func(v: bool): game.settings.invert_pitch = v; game.settings.save_settings())
	chk_auto_trim.toggled.connect(func(v: bool): game.settings.auto_trim = v; game.settings.save_settings())
	chk_mouse_fire.toggled.connect(func(v: bool): game.settings.mouse_fire_enabled = v; game.settings.save_settings())

	var col_r := VBoxContainer.new(); col_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_r.add_theme_constant_override("separation", 9); cols.add_child(col_r)
	var vb_s := _make_card_box(col_r, Color(0, 0, 0, 0), 11)
	_make_section_hdr(vb_s, "ЧУВСТВИТЕЛЬНОСТЬ И СГЛАЖИВАНИЕ ОСЕЙ", 0)
	var rp := _make_slider_row(vb_s, "Чувствительность тангажа:", 0.4, 2.0, 0.05)
	sl_pitch_s = rp[0]; lv_pitch_s = rp[1]
	sl_pitch_s.value_changed.connect(func(v: float): game.settings.pitch_sens = v; lv_pitch_s.text = "%.2f×" % v; game.settings.save_settings())
	var rr := _make_slider_row(vb_s, "Чувствительность крена:", 0.4, 2.0, 0.05)
	sl_roll_s = rr[0]; lv_roll_s = rr[1]
	sl_roll_s.value_changed.connect(func(v: float): game.settings.roll_sens = v; lv_roll_s.text = "%.2f×" % v; game.settings.save_settings())
	var ry := _make_slider_row(vb_s, "Чувствительность рыскания:", 0.4, 2.0, 0.05)
	sl_yaw_s = ry[0]; lv_yaw_s = ry[1]
	sl_yaw_s.value_changed.connect(func(v: float): game.settings.yaw_sens = v; lv_yaw_s.text = "%.2f×" % v; game.settings.save_settings())
	var rsm := _make_slider_row(vb_s, "Плавность ввода (сглаж.):", 0.05, 0.85, 0.05)
	sl_smooth = rsm[0]; lv_smooth = rsm[1]
	sl_smooth.value_changed.connect(func(v: float): game.settings.input_smoothing = v; lv_smooth.text = "%d%%" % int(v * 100); game.settings.save_settings())
	var rast := _make_slider_row(vb_s, "Помощь стабилизации СДУ:", 0.0, 1.0, 0.05)
	sl_assist = rast[0]; lv_assist = rast[1]
	sl_assist.value_changed.connect(func(v: float): game.settings.stabilize_assist = v; lv_assist.text = "%d%%" % int(v * 100); game.settings.save_settings())
	var rm := _make_slider_row(vb_s, "Чувствительность мыши:", 0.20, 2.0, 0.05)
	sl_mouse_s = rm[0]; lv_mouse_s = rm[1]
	sl_mouse_s.value_changed.connect(func(v: float): game.settings.mouse_sens = v; lv_mouse_s.text = "%.2f×" % v; game.settings.save_settings())
	var rms := _make_slider_row(vb_s, "Сглаживание мыши:", 0.10, 0.90, 0.05)
	sl_mouse_sm = rms[0]; lv_mouse_sm = rms[1]
	sl_mouse_sm.value_changed.connect(func(v: float): game.settings.mouse_smoothing = v; lv_mouse_sm.text = "%d%%" % int(v * 100); game.settings.save_settings())

	var tip_vb := _make_card_box(col_r, Color(0.95, 0.70, 0.22, 0.65), 10)
	var note := Label.new(); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 10); note.add_theme_color_override("font_color", COL_MUTED_TXT)
	note.text = "СОВЕТ ПИЛОТУ: нажмите [V] для переключения в новую 3D-кабину 1:1 и удерживайте [C] чтобы свободно осматриваться мышью внутри фонаря. Следите за ЭДСУ, углами атаки и шкалой дальности пуска (DLZ) на ИЛС!"
	tip_vb.add_child(note)


# ============================================================================
# TAB: КЛАВИШИ (Wide 2-Column Rebinding Sheet)
# ============================================================================
func _build_tab_keys(game, parent: MarginContainer, danger_sb: StyleBoxFlat, danger_hov: StyleBoxFlat) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 6); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["keys"] = pg

	_make_section_hdr(pg, "ПЕРЕНАЗНАЧЕНИЕ КЛАВИШ  //  АВТОСОХРАНЕНИЕ", 0)
	var prow := HBoxContainer.new(); prow.add_theme_constant_override("separation", 6); pg.add_child(prow)
	for pd in [["kb_standard", "WASD ПОЛЁТ"], ["kb_arrows", "СТРЕЛКИ + W/S"], ["kb_full", "FULL-REAL"], ["mouse_kb", "МЫШЬ + КЛАВ."]]:
		var pb := Button.new(); pb.text = String(pd[1]); pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 29); pb.add_theme_font_size_override("font_size", 10)
		_style_btn(pb, style_btn_norm, style_btn_hov, style_btn_press)
		var pk := String(pd[0])
		pb.pressed.connect(func():
			cancel_rebind(game); game.settings.apply_control_preset(pk); game.settings.save_settings()
			sync_settings_widgets(game)
			lbl_rebind_hint.text = "[ OK ] Применён пресет раскладки: %s" % String(pd[1])
			lbl_rebind_hint.add_theme_color_override("font_color", Color(0.34, 0.94, 0.56))
		)
		prow.add_child(pb)

	var btn_rst := Button.new(); btn_rst.text = "СБРОС ПО УМОЛЧАНИЮ"
	btn_rst.custom_minimum_size = Vector2(168, 29); btn_rst.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_rst, danger_sb, danger_hov, danger_hov, Color(0.98, 0.84, 0.80))
	btn_rst.pressed.connect(func():
		cancel_rebind(game); game.settings.reset_bindings_to_defaults(); refresh_key_buttons(game)
		lbl_rebind_hint.text = "[ OK ] Все клавиши сброшены на значения по умолчанию."
		lbl_rebind_hint.add_theme_color_override("font_color", Color(0.34, 0.94, 0.56))
	)
	prow.add_child(btn_rst)

	lbl_rebind_hint = Label.new()
	lbl_rebind_hint.text = "Нажмите кнопку клавиши для переназначения  ·  [ESC] отмена  ·  [✕] очистить доп."
	lbl_rebind_hint.add_theme_font_size_override("font_size", 10); lbl_rebind_hint.add_theme_color_override("font_color", COL_MUTED_TXT)
	pg.add_child(lbl_rebind_hint)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pg.add_child(sc)
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 14)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(cols)
	var col_l := VBoxContainer.new(); col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; col_l.add_theme_constant_override("separation", 4)
	var col_r := VBoxContainer.new(); col_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; col_r.add_theme_constant_override("separation", 4)
	cols.add_child(col_l); cols.add_child(col_r)

	key_buttons.clear()
	var last_cat_l := ""
	var last_cat_r := ""
	for d in SettingsManager.ACTION_DEFS:
		var act := String(d[0]); var lbl_t := String(d[1]); var cat := String(d[2])
		var use_left := (cat in ["ПОЛЁТ", "ТЯГА И МАНЁВРЫ"])
		var target_vb := col_l if use_left else col_r
		if use_left and cat != last_cat_l:
			last_cat_l = cat
			_make_section_hdr(target_vb, cat.to_upper(), 4 if last_cat_l != "ПОЛЁТ" else 0)
		elif (not use_left) and cat != last_cat_r:
			last_cat_r = cat
			_make_section_hdr(target_vb, cat.to_upper(), 4 if target_vb.get_child_count() > 0 else 0)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 4)
		var al := Label.new(); al.text = lbl_t; al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		al.add_theme_font_size_override("font_size", 11); al.clip_text = true
		al.add_theme_color_override("font_color", COL_STEEL_TXT)
		var b1 := Button.new(); b1.custom_minimum_size = Vector2(88, 25); b1.add_theme_font_size_override("font_size", 10)
		var b2 := Button.new(); b2.custom_minimum_size = Vector2(74, 25); b2.add_theme_font_size_override("font_size", 10)
		var bc := Button.new(); bc.text = "✕"; bc.custom_minimum_size = Vector2(25, 25); bc.add_theme_font_size_override("font_size", 10)
		_style_btn(b1, style_key_norm, style_key_hov, style_key_listen)
		_style_btn(b2, style_key_norm, style_key_hov, style_key_listen)
		_style_btn(bc, danger_sb, danger_hov, danger_hov, Color(0.98, 0.82, 0.78))
		b1.pressed.connect(func(): _begin_rebind(game, act, false, lbl_t))
		b2.pressed.connect(func(): _begin_rebind(game, act, true, lbl_t))
		bc.pressed.connect(func():
			cancel_rebind(game); game.settings.rebind_action(act, KEY_NONE, true); refresh_key_buttons(game)
		)
		row.add_child(al); row.add_child(b1); row.add_child(b2); row.add_child(bc)
		target_vb.add_child(row)
		key_buttons[act] = [b1, b2]


func _begin_rebind(game, action: String, is_sec: bool, label_txt: String) -> void:
	listening_action = action; listening_secondary = is_sec
	lbl_rebind_hint.text = "[ ... ] Нажмите любую клавишу для «%s» (%s)  ·  [ESC] отмена" % [label_txt, "доп." if is_sec else "осн."]
	lbl_rebind_hint.add_theme_color_override("font_color", COL_AMBER)
	refresh_key_buttons(game)


func cancel_rebind(game) -> void:
	if listening_action != "":
		listening_action = ""
		lbl_rebind_hint.text = "Переназначение отменено."
		lbl_rebind_hint.add_theme_color_override("font_color", COL_MUTED_TXT)
		refresh_key_buttons(game)


func handle_rebind_event(game, event: InputEventKey) -> bool:
	if listening_action == "": return false
	if not event.pressed or event.echo: return true
	var kc := int(event.physical_keycode) if event.physical_keycode != KEY_NONE else int(event.keycode)
	if kc == KEY_ESCAPE and listening_action != "pause":
		cancel_rebind(game); return true
	var act := listening_action; var is_sec := listening_secondary; listening_action = ""
	var conflicts: Array = game.settings.rebind_action(act, kc, is_sec)
	if conflicts.is_empty():
		lbl_rebind_hint.text = "[ OK ] Назначено [%s] — сохранено в user://settings_v2.cfg" % SettingsManager.key_label(kc)
		lbl_rebind_hint.add_theme_color_override("font_color", Color(0.34, 0.94, 0.56))
	else:
		lbl_rebind_hint.text = "[ ! ] КОНФЛИКТ: [%s] также назначена на: %s" % [SettingsManager.key_label(kc), ", ".join(conflicts)]
		lbl_rebind_hint.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))
	refresh_key_buttons(game)
	game._play_sfx_bus("lock_tone", -16.0, SettingsManager.BUS_UI)
	return true


func refresh_key_buttons(game) -> void:
	var st: SettingsManager = game.settings
	var dups: Dictionary = st.find_all_conflicting_keys()
	for d in SettingsManager.ACTION_DEFS:
		var act := String(d[0])
		if not key_buttons.has(act): continue
		var btns: Array = key_buttons[act]
		var pair: Array = st.bindings.get(act, [KEY_NONE, KEY_NONE])
		for slot in [0, 1]:
			var b: Button = btns[slot]; var kc := int(pair[slot])
			var is_l: bool = (listening_action == act and listening_secondary == (int(slot) == 1))
			if is_l:
				b.text = "[ ... ]"; b.add_theme_stylebox_override("normal", style_key_listen)
			else:
				b.text = SettingsManager.key_label(kc)
				b.add_theme_stylebox_override("normal", style_key_conflict if (kc != KEY_NONE and dups.has(kc)) else style_key_norm)
	_refresh_guide_text(game)
	game._refresh_hud_hints()


# ============================================================================
# TAB: ЗВУК (2-Column Balanced Sheet)
# ============================================================================
func _build_tab_audio(game, parent: MarginContainer) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 10); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["audio"] = pg
	_make_section_hdr(pg, "МИКШЕР ГРОМКОСТИ  //  5 НЕЗАВИСИМЫХ ШИН", 0)

	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 12); pg.add_child(cols)
	var vb_l := _make_card_box(cols, Color(0.95, 0.70, 0.22, 0.75), 14)
	vb_l.add_theme_constant_override("separation", 14)
	audio_sliders.clear(); audio_labels.clear()
	for ad in [
		["master",  "Общая громкость (Master):"],
		["engine",  "Двигатель / форсаж / шасси:"],
		["weapons", "Оружие / пушка / ракеты:"],
		["env",     "ПВО / взрывы / среда:"],
		["ui",      "СПО / захват / интерфейс:"],
	]:
		var k := String(ad[0])
		var pair := _make_slider_row(vb_l, String(ad[1]), 0.0, 1.0, 0.02, 206)
		var sl: HSlider = pair[0]; var lv: Label = pair[1]
		sl.value_changed.connect(func(v: float):
			match k:
				"master": game.settings.vol_master = v
				"engine": game.settings.vol_engine = v
				"weapons": game.settings.vol_weapons = v
				"env": game.settings.vol_env = v
				"ui": game.settings.vol_ui = v
			lv.text = "ВЫКЛ" if v <= 0.005 else "%d%%" % int(round(v * 100.0))
			game.settings.apply_audio(); game.settings.save_settings()
		)
		audio_sliders[k] = sl; audio_labels[k] = lv

	var vb_r := _make_card_box(cols, Color(0, 0, 0, 0), 14)
	_make_section_hdr(vb_r, "ПРОВЕРКА АУДИОКАНАЛОВ", 0)
	for td in [
		["ТЕСТ АВИАПУШКИ (WEAPONS)", "cannon", SettingsManager.BUS_WEAPONS],
		["ТЕСТ ВЗРЫВА / ПВО (ENV)", "explosion", SettingsManager.BUS_ENV],
		["ТЕСТ СПО / ЗАХВАТА (UI)", "lock_tone", SettingsManager.BUS_UI],
		["ТЕСТ КАТАПУЛЬТЫ (EJECT)", "eject", SettingsManager.BUS_WEAPONS],
	]:
		var tb := Button.new(); tb.text = "▸ " + String(td[0])
		tb.custom_minimum_size = Vector2(0, 36); tb.add_theme_font_size_override("font_size", 10)
		_style_btn(tb, style_btn_norm, style_btn_hov, style_btn_press)
		var sn := String(td[1]); var bn := String(td[2])
		tb.pressed.connect(func(): game._play_sfx_bus(sn, -8.0, bn))
		vb_r.add_child(tb)


# ============================================================================
# TAB: ТАКТИКА (2-Column Pilot Manual)
# ============================================================================
func _build_tab_guide(game, parent: MarginContainer) -> void:
	var sc := ScrollContainer.new(); sc.visible = false
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc); game.menu_tab_pages["guide"] = sc
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 12)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(cols)

	var vb_l := _make_card_box(cols, Color(0.95, 0.70, 0.22, 0.80), 12)
	_make_section_hdr(vb_l, "КЛАВИШИ И СИСТЕМА УПРАВЛЕНИЯ", 0)
	lbl_ctrl_guide = Label.new(); lbl_ctrl_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_ctrl_guide.add_theme_font_size_override("font_size", 11); lbl_ctrl_guide.add_theme_color_override("font_color", COL_STEEL_TXT)
	vb_l.add_child(lbl_ctrl_guide)

	var vb_r := _make_card_box(cols, Color(0, 0, 0, 0), 12)
	_make_section_hdr(vb_r, "ОБНОВЛЕНИЕ 2.2  //  БОЕВЫЕ СИСТЕМЫ", 0)
	var lr := Label.new(); lr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lr.add_theme_font_size_override("font_size", 11); lr.add_theme_color_override("font_color", COL_STEEL_TXT)
	lr.text = (
		"// 12 УНИКАЛЬНЫХ 3D-КАБИН 1:1 (FLIGHTGEAR GPL):\n"
		+ "• Каждый самолёт получил собственную кабину: панорамный экран PCD (F-35A, Су-57, F-15EX), стеклянные МФД (Су-35С, F-22A, F-16C, F-14D), классические бирюзовые советские приборы (МиГ-21бис, Су-25СМ3, Су-27СМ).\n"
		+ "• Анимированы РУС/сайдстик, РУД, педали и сигнальные лампы (АВАР, ЗАХВАТ, ФОРСАЖ).\n"
		+ "• Нажмите [V] для вида из кабины; удерживайте [C] и двигайте мышью для свободного обзора 260°.\n\n"
		+ "// ПОВРЕЖДЕНИЯ, ПОДВЕСКИ И ПВО (84×84 КМ):\n"
		+ "• Каждая ракета/бомба меняет массу, инерцию и баланс крыла (шкала Л—П внизу слева).\n"
		+ "• Сверхмалый полёт (< 200 м AGL) и городская застройка срывают сопровождение РЛС и ЗРК.\n"
		+ "• Против ракет АРГСН/ЗУР: отворот 90° (нотчинг) + ДО + снижение ниже 200 м. Против ИК: сброс форсажа + ЛТЦ.\n"
		+ "• Локальные попадания жгут узел, могут оторвать крыло или хвост. Посадка на ВПП полностью ремонтирует борт и пополняет БК.\n\n"
		+ "// ОНЛАЙН (LAN / RADMIN VPN / UPnP):\n"
		+ "• Автопоиск открытых лобби в локальной сети и Radmin VPN работает на UDP порту 24566.\n"
		+ "• Вкладка ОНЛАЙН поддерживает позывные, статус готовности, живой пинг RTT (мс), лимит очков и радиочат."
	)
	vb_r.add_child(lr)


func _refresh_guide_text(game) -> void:
	if lbl_ctrl_guide == null: return
	var s: SettingsManager = game.settings
	lbl_ctrl_guide.text = (
		"// ТЕКУЩИЕ КЛАВИШИ (вкладка КЛАВИШИ):\n"
		+ "• [%s / %s] — тангаж (нос ↓ / ↑)\n" % [s.get_primary_key_name("pitch_down"), s.get_primary_key_name("pitch_up")]
		+ "• [%s / %s] — крен  ·  [%s / %s] — рыскание\n" % [s.get_primary_key_name("roll_left"), s.get_primary_key_name("roll_right"), s.get_primary_key_name("yaw_left"), s.get_primary_key_name("yaw_right")]
		+ "• [%s / %s] — РУД  ·  [%s] — форсаж  ·  [%s] — тормоз\n" % [s.get_primary_key_name("throttle_up"), s.get_primary_key_name("throttle_down"), s.get_primary_key_name("afterburner"), s.get_primary_key_name("airbrake")]
		+ "• [%s] — пушка · [%s] — В-В · [%s] — В-З · [%s] — захват · [%s] / [1..5]\n" % [s.get_primary_key_name("fire_gun"), s.get_primary_key_name("fire_aam"), s.get_primary_key_name("fire_agm"), s.get_primary_key_name("lock_target"), s.get_primary_key_name("switch_weapon")]
		+ "• [%s] — ЛТЦ+ДО · [%s] — борт пуска (Л/П) · [%s] — триммер\n" % [s.get_primary_key_name("countermeasures"), s.get_primary_key_name("salvo_side"), s.get_primary_key_name("trim_toggle")]
		+ "• [%s] — 5 камер · [%s] — обзор мышью · [%s] — зум\n" % [s.get_primary_key_name("camera_switch"), s.get_primary_key_name("camera_freelook"), s.get_primary_key_name("camera_zoom")]
		+ "• [%s] — шасси · [%s] — крыло F-14D · [%s] — ILS · [%s] — катапульта · [%s] — рестарт\n\n" % [s.get_primary_key_name("gear_toggle"), s.get_primary_key_name("wing_sweep"), s.get_primary_key_name("autoland"), s.get_primary_key_name("eject"), s.get_primary_key_name("quick_restart")]
		+ "// ТАКТИКА РАКЕТНОГО БОЯ:\n"
		+ "1. Следите за шкалой дальности пуска (DLZ) справа от прицела — зона NEZ даёт максимальную вероятность поражения.\n"
		+ "2. Против АРГСН-ракет уходите перпендикулярно (90° нотч) у земли и сбрасывайте ДО/ЛТЦ [%s].\n" % s.get_primary_key_name("countermeasures")
		+ "3. КАБ и Storm Shadow на Су-24М (ПС ЗСУ) летят на сверхмалой высоте с огибанием рельефа."
	)


func switch_tab(game, tab_key: String) -> void:
	cancel_rebind(game)
	game.active_menu_tab = tab_key
	var is_hangar := (tab_key == "hangar")
	if left_panel_ref != null:
		left_panel_ref.visible = not is_hangar
	if hangar_dock_ref != null:
		hangar_dock_ref.visible = is_hangar
	if hero_watermark_ref != null:
		hero_watermark_ref.visible = is_hangar
	for k in game.menu_tab_pages.keys():
		(game.menu_tab_pages[k] as Control).visible = (not is_hangar and String(k) == tab_key)
	for k in game.menu_tab_btns.keys():
		var is_act := (String(k) == tab_key)
		var tb := game.menu_tab_btns[k] as Button
		tb.add_theme_stylebox_override("normal", style_tab_act if is_act else style_tab_norm)
		tb.add_theme_stylebox_override("hover", style_tab_act if is_act else style_tab_hov)
		tb.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50) if is_act else Color(0.80, 0.76, 0.68))
	if tab_key == "graphics":
		populate_monitor_resolutions(game)
	elif tab_key == "online":
		game._update_net_ui()


func sync_settings_widgets(game) -> void:
	var s: SettingsManager = game.settings
	refresh_key_buttons(game)

	for mk in flight_mode_btns.keys():
		_set_card_selected(flight_mode_btns[mk] as Button, String(mk) == s.control_mode)
	for dk in diff_btns.keys():
		_set_card_selected(diff_btns[dk] as Button, String(dk) == s.difficulty)
	if lbl_diff_desc != null:
		match s.difficulty:
			"easy": lbl_diff_desc.text = "Лёгкая: мягкое ПВО и боты, усиленные ЛТЦ, −38% урона по игроку, мягкое сваливание."
			"hardcore": lbl_diff_desc.text = "Реалистичная (Хардкор): точные расчёты ПВО, агрессивные асы, опасные ракеты, +40% урона, жёсткое сваливание."
			_: lbl_diff_desc.text = "Средняя: сбалансированное ПВО, активные воздушные бои 6×6, честная физика ракет и сваливания."
	chk_invert_pitch.set_pressed_no_signal(s.invert_pitch)
	chk_auto_trim.set_pressed_no_signal(s.auto_trim)
	chk_mouse_fire.set_pressed_no_signal(s.mouse_fire_enabled)
	sl_pitch_s.set_value_no_signal(s.pitch_sens); lv_pitch_s.text = "%.2f×" % s.pitch_sens
	sl_roll_s.set_value_no_signal(s.roll_sens); lv_roll_s.text = "%.2f×" % s.roll_sens
	sl_yaw_s.set_value_no_signal(s.yaw_sens); lv_yaw_s.text = "%.2f×" % s.yaw_sens
	sl_smooth.set_value_no_signal(s.input_smoothing); lv_smooth.text = "%d%%" % int(s.input_smoothing * 100)
	sl_assist.set_value_no_signal(s.stabilize_assist); lv_assist.text = "%d%%" % int(s.stabilize_assist * 100)
	sl_mouse_s.set_value_no_signal(s.mouse_sens); lv_mouse_s.text = "%.2f×" % s.mouse_sens
	sl_mouse_sm.set_value_no_signal(s.mouse_smoothing); lv_mouse_sm.text = "%d%%" % int(s.mouse_smoothing * 100)

	for gk in gfx_preset_btns.keys():
		_set_card_selected(gfx_preset_btns[gk] as Button, String(gk) == s.quality_preset)
	opt_shadows.select(clampi(s.shadow_quality, 0, 4))
	if opt_water != null: opt_water.select(clampi(s.water_quality, 0, 3))
	opt_terrain.select(clampi(s.terrain_detail, 0, 2))
	if opt_aniso != null: opt_aniso.select(clampi(s.anisotropy, 0, 4))
	if opt_aa != null:
		for ai in range(SettingsManager.AA_OPTIONS.size()):
			if String(SettingsManager.AA_OPTIONS[ai][0]) == s.aa_mode:
				opt_aa.select(ai); break
	if opt_tonemap != null:
		for ti in range(SettingsManager.TONEMAP_OPTIONS.size()):
			if String(SettingsManager.TONEMAP_OPTIONS[ti][0]) == s.tonemap_mode:
				opt_tonemap.select(ti); break
	if opt_pixel_mode != null:
		for pi in range(SettingsManager.PIXEL_SCALE_OPTIONS.size()):
			if String(SettingsManager.PIXEL_SCALE_OPTIONS[pi][0]) == s.pixel_scale_mode:
				opt_pixel_mode.select(pi); break
	sl_draw_dist.set_value_no_signal(s.draw_distance); lv_draw_dist.text = "%d км" % int(s.draw_distance / 1000.0)
	if sl_render_scale != null:
		sl_render_scale.set_value_no_signal(clampf(s.render_scale, 0.25, 1.50))
		lv_render_scale.text = "%d%%" % int(round(s.render_scale * 100.0))
	if sl_fsr_sharp != null:
		sl_fsr_sharp.set_value_no_signal(s.fsr_sharpness); lv_fsr_sharp.text = "%.2f" % s.fsr_sharpness
	if sl_exposure != null:
		sl_exposure.set_value_no_signal(s.exposure_bias); lv_exposure.text = "%.2f×" % s.exposure_bias
	if sl_contrast != null:
		sl_contrast.set_value_no_signal(s.contrast_val); lv_contrast.text = "%.2f" % s.contrast_val
	if sl_saturation != null:
		sl_saturation.set_value_no_signal(s.saturation_val); lv_saturation.text = "%.2f" % s.saturation_val
	chk_ray_tracing.set_pressed_no_signal(s.ray_tracing_enabled)
	chk_frustum_cull.set_pressed_no_signal(s.frustum_culling_enabled)
	chk_deband.set_pressed_no_signal(s.debanding_enabled)
	chk_fog.set_pressed_no_signal(s.fog_enabled)
	chk_bloom.set_pressed_no_signal(s.bloom_enabled)
	chk_ssao.set_pressed_no_signal(s.ssao_enabled)
	chk_ssil.set_pressed_no_signal(s.ssil_enabled)
	chk_ssr.set_pressed_no_signal(s.ssr_enabled)
	chk_volfog.set_pressed_no_signal(s.volumetric_fog)
	if lbl_sysreq != null:
		lbl_sysreq.text = s.get_sysreq_text()
	populate_monitor_resolutions(game)
	var wm_idx := ["windowed", "maximized", "borderless", "fullscreen"].find(s.window_mode)
	opt_winmode.select(maxi(0, wm_idx))
	var fi := SettingsManager.FPS_OPTIONS.find(s.fps_limit)
	opt_fps.select(maxi(0, fi))
	chk_vsync.set_pressed_no_signal(s.vsync_enabled)
	var fs_txt: String = game.frustum_streamer.format_status() if game.frustum_streamer != null else ""
	lbl_gfx_status.text = fs_txt + "\nКонфиг 2.0: user://settings_v2.cfg"

	if game.net_callsign_input != null and game.net_callsign_input.text != s.callsign:
		game.net_callsign_input.text = s.callsign

	var vols := {"master": s.vol_master, "engine": s.vol_engine, "weapons": s.vol_weapons, "env": s.vol_env, "ui": s.vol_ui}
	for k in vols.keys():
		var v: float = vols[k]
		(audio_sliders[k] as HSlider).set_value_no_signal(v)
		(audio_labels[k] as Label).text = "ВЫКЛ" if v <= 0.005 else "%d%%" % int(round(v * 100.0))


func show_brand_splash(game, duration: float = 4.2) -> void:
	if splash_overlay != null and is_instance_valid(splash_overlay):
		splash_overlay.queue_free()
	var root_sp := Control.new()
	root_sp.name = "AnimatedLaunchIntro"
	root_sp.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_sp.mouse_filter = Control.MOUSE_FILTER_STOP
	root_sp.z_index = 100

	intro_fade_rect = ColorRect.new()
	intro_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_fade_rect.color = Color(0.022, 0.018, 0.014, 1.0)
	intro_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_sp.add_child(intro_fade_rect)

	intro_top_bar = ColorRect.new()
	intro_top_bar.anchor_left = 0.0; intro_top_bar.anchor_right = 1.0; intro_top_bar.anchor_top = 0.0; intro_top_bar.anchor_bottom = 0.0
	intro_top_bar.offset_bottom = 78; intro_top_bar.color = Color(0.024, 0.020, 0.016, 0.97)
	root_sp.add_child(intro_top_bar)

	intro_bot_bar = ColorRect.new()
	intro_bot_bar.anchor_left = 0.0; intro_bot_bar.anchor_right = 1.0; intro_bot_bar.anchor_top = 1.0; intro_bot_bar.anchor_bottom = 1.0
	intro_bot_bar.offset_top = -78; intro_bot_bar.color = Color(0.024, 0.020, 0.016, 0.97)
	root_sp.add_child(intro_bot_bar)

	var tbox := Control.new()
	tbox.anchor_left = 0.0; tbox.anchor_right = 0.0; tbox.anchor_top = 1.0; tbox.anchor_bottom = 1.0
	tbox.offset_left = 64; tbox.offset_right = 880; tbox.offset_top = -238; tbox.offset_bottom = -96
	root_sp.add_child(tbox); intro_title_box = tbox

	var plate_bg := ColorRect.new()
	plate_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate_bg.color = Color(0.036, 0.030, 0.024, 0.74)
	tbox.add_child(plate_bg)

	var left_bar := ColorRect.new()
	left_bar.anchor_top = 0.0; left_bar.anchor_bottom = 1.0; left_bar.offset_right = 4
	left_bar.color = COL_AMBER; tbox.add_child(left_bar)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 24; vb.offset_top = 14; vb.offset_right = -18; vb.offset_bottom = -12
	vb.add_theme_constant_override("separation", 4); tbox.add_child(vb)

	var l_kicker := Label.new()
	l_kicker.text = "V1PER-MODS  //  EDITION 2.3  ·  GODOT 4.7 VULKAN FORWARD+  ·  +44°C"
	l_kicker.add_theme_font_size_override("font_size", 11); l_kicker.add_theme_color_override("font_color", COL_AMBER)
	vb.add_child(l_kicker)

	var l_title := Label.new(); l_title.text = "SKY STRIKE 3D"
	l_title.add_theme_font_size_override("font_size", 48); l_title.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
	vb.add_child(l_title)

	intro_accent_line = ColorRect.new(); intro_accent_line.custom_minimum_size = Vector2(0, 2); intro_accent_line.color = COL_AMBER
	vb.add_child(intro_accent_line)

	var l_sub := Label.new()
	l_sub.text = "ТВД 180×180 КМ  ·  22 БОРТА  ·  ФЛОТ  ·  16 ЗРК  ·  ТАНКИ И ПЕХОТА [BETA]  ·  РАНГИ"
	l_sub.add_theme_font_size_override("font_size", 12); l_sub.add_theme_color_override("font_color", Color(0.86, 0.80, 0.70, 0.94))
	vb.add_child(l_sub)

	var l_skip := Label.new()
	l_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l_skip.offset_left = -420; l_skip.offset_right = -42; l_skip.offset_top = -48; l_skip.offset_bottom = -22
	l_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_skip.text = "[ НАЖМИТЕ ЛЮБУЮ КЛАВИШУ ДЛЯ ПРОПУСКА ]"
	l_skip.add_theme_font_size_override("font_size", 11); l_skip.add_theme_color_override("font_color", Color(0.80, 0.74, 0.64, 0.80))
	root_sp.add_child(l_skip)

	game.ui_layer.add_child(root_sp)
	if game.menu_panel != null: game.menu_panel.modulate.a = 0.0
	splash_overlay = root_sp; splash_duration = maxf(1.2, duration); splash_timer = splash_duration
	game.intro_active = true; game.intro_elapsed = 0.0


func step_brand_splash(dt: float, game = null) -> void:
	if splash_overlay == null or not is_instance_valid(splash_overlay):
		splash_overlay = null
		if game != null and game.menu_panel != null and game.menu_panel.modulate.a < 0.999:
			game.menu_panel.modulate.a = minf(1.0, game.menu_panel.modulate.a + dt * 2.8)
		return
	splash_timer -= dt
	var elapsed := splash_duration - splash_timer
	var t_norm := clampf(elapsed / splash_duration, 0.0, 1.0)
	if game != null: game.intro_elapsed = elapsed
	if intro_fade_rect != null:
		intro_fade_rect.color.a = 1.0 - clampf(elapsed / 0.75, 0.0, 1.0)
	if intro_title_box != null:
		var in_a := clampf((elapsed - 0.35) / 0.65, 0.0, 1.0)
		var out_a := clampf(splash_timer / 0.75, 0.0, 1.0)
		var slide := (1.0 - pow(1.0 - in_a, 3.0))
		intro_title_box.modulate.a = minf(in_a, out_a)
		intro_title_box.offset_left = lerpf(28.0, 64.0, slide)
		intro_title_box.offset_right = intro_title_box.offset_left + 816.0
	var bar_h := 78.0 * clampf(splash_timer / 0.85, 0.0, 1.0)
	if intro_top_bar != null: intro_top_bar.offset_bottom = bar_h
	if intro_bot_bar != null: intro_bot_bar.offset_top = -bar_h
	if game != null and game.menu_panel != null and t_norm > 0.76:
		game.menu_panel.modulate.a = clampf((t_norm - 0.76) / 0.24, 0.0, 1.0)
	if splash_timer <= 0.0:
		dismiss_brand_splash(game)


func dismiss_brand_splash(game = null) -> void:
	if splash_overlay != null and is_instance_valid(splash_overlay):
		splash_overlay.queue_free()
	splash_overlay = null
	intro_top_bar = null; intro_bot_bar = null; intro_title_box = null
	intro_accent_line = null; intro_fade_rect = null
	splash_timer = 0.0
	if game != null:
		game.intro_active = false
		if game.menu_panel != null:
			game.menu_panel.modulate.a = 1.0


# ============================================================================
# FREE LOCAL PROFILE DRAWER (NON-INTRUSIVE) & MINI ACHIEVEMENT TOAST
# ============================================================================
func _build_profile_drawer_and_toast(
		game, menu_panel: Control, ui_layer: CanvasLayer,
		green_sb: StyleBox, green_hov: StyleBox, danger_sb: StyleBox, danger_hov: StyleBox) -> void:
	# 1. Sleek non-intrusive Pilot Account Drawer (toggled ONLY when user clicks top-bar profile pill!)
	profile_drawer = PanelContainer.new()
	profile_drawer.anchor_left = 1.0; profile_drawer.anchor_right = 1.0
	profile_drawer.anchor_top = 0.0; profile_drawer.anchor_bottom = 0.0
	profile_drawer.offset_left = -410; profile_drawer.offset_right = -16
	profile_drawer.offset_top = 58; profile_drawer.offset_bottom = 528
	var pd_sb := make_box(Color(0.075, 0.130, 0.215, 0.96), Color(0.40, 0.82, 1.0, 0.92), 6, 12, 1)
	pd_sb.border_width_top = 3
	profile_drawer.add_theme_stylebox_override("panel", pd_sb)
	profile_drawer.visible = false
	menu_panel.add_child(profile_drawer)

	var pvb := VBoxContainer.new(); pvb.add_theme_constant_override("separation", 6)
	profile_drawer.add_child(pvb)

	var phdr := HBoxContainer.new(); phdr.add_theme_constant_override("separation", 6); pvb.add_child(phdr)
	prof_lbl_title = Label.new(); prof_lbl_title.text = "★ ПРОФИЛЬ ПИЛОТА"
	prof_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_lbl_title.add_theme_font_size_override("font_size", 13); prof_lbl_title.add_theme_color_override("font_color", COL_AMBER)
	var btn_close_p := Button.new(); btn_close_p.text = "✕"; btn_close_p.custom_minimum_size = Vector2(28, 24)
	_style_btn(btn_close_p, danger_sb, danger_hov, danger_hov)
	btn_close_p.pressed.connect(func(): profile_drawer.visible = false)
	phdr.add_child(prof_lbl_title); phdr.add_child(btn_close_p)

	prof_lbl_rank = Label.new()
	prof_lbl_rank.add_theme_font_size_override("font_size", 12); prof_lbl_rank.add_theme_color_override("font_color", COL_STEEL_TXT)
	pvb.add_child(prof_lbl_rank)

	prof_bar_xp = ProgressBar.new()
	prof_bar_xp.max_value = 100.0; prof_bar_xp.show_percentage = false; prof_bar_xp.custom_minimum_size = Vector2(0, 8)
	prof_bar_xp.add_theme_stylebox_override("background", make_box(Color(0.04, 0.08, 0.14, 0.95), Color(0.32, 0.64, 0.90, 0.65), 3, 0, 1))
	prof_bar_xp.add_theme_stylebox_override("fill", make_box(Color(1.0, 0.80, 0.24, 0.98), Color(0, 0, 0, 0), 3, 0, 0))
	pvb.add_child(prof_bar_xp)

	prof_lbl_stats = Label.new(); prof_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof_lbl_stats.add_theme_font_size_override("font_size", 10); prof_lbl_stats.add_theme_color_override("font_color", COL_MUTED_TXT)
	pvb.add_child(prof_lbl_stats)

	# Local Account Login / Registration / Guest Row (free, salted SHA-256, never mandatory!)
	var acc_vb := _make_card_box(pvb, Color(0.38, 0.80, 1.0, 0.85), 8)
	var acc_t := Label.new(); acc_t.text = "ЛОКАЛЬНЫЙ АККАУНТ (БЕСПЛАТНО · SHA-256 · СИНХР. РАНГА В ОНЛАЙН)"
	acc_t.add_theme_font_size_override("font_size", 9); acc_t.add_theme_color_override("font_color", COL_AMBER_SOFT)
	acc_vb.add_child(acc_t)

	var in_row := HBoxContainer.new(); in_row.add_theme_constant_override("separation", 5); acc_vb.add_child(in_row)
	prof_in_user = LineEdit.new(); prof_in_user.placeholder_text = "Позывной (напр. V1PER)"
	prof_in_user.size_flags_horizontal = Control.SIZE_EXPAND_FILL; prof_in_user.max_length = 16
	prof_in_user.add_theme_stylebox_override("normal", style_input); prof_in_user.add_theme_stylebox_override("focus", style_input_focus)
	prof_in_user.add_theme_font_size_override("font_size", 11)
	prof_in_pass = LineEdit.new(); prof_in_pass.placeholder_text = "Пароль"
	prof_in_pass.secret = true; prof_in_pass.size_flags_horizontal = Control.SIZE_EXPAND_FILL; prof_in_pass.max_length = 32
	prof_in_pass.add_theme_stylebox_override("normal", style_input); prof_in_pass.add_theme_stylebox_override("focus", style_input_focus)
	prof_in_pass.add_theme_font_size_override("font_size", 11)
	in_row.add_child(prof_in_user); in_row.add_child(prof_in_pass)

	var btn_row := HBoxContainer.new(); btn_row.add_theme_constant_override("separation", 5); acc_vb.add_child(btn_row)
	var b_reg := Button.new(); b_reg.text = "РЕГИСТРАЦИЯ"; b_reg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b_reg.custom_minimum_size = Vector2(0, 26)
	b_reg.add_theme_font_size_override("font_size", 10); _style_btn(b_reg, green_sb, green_hov, green_hov)
	b_reg.pressed.connect(func():
		var res: Dictionary = game.profile_mgr.register(prof_in_user.text, prof_in_pass.text)
		prof_lbl_msg.text = String(res["msg"])
		prof_lbl_msg.add_theme_color_override("font_color", Color(0.40, 0.98, 0.62) if bool(res["ok"]) else Color(1.0, 0.45, 0.36))
		if bool(res["ok"]):
			prof_in_pass.text = ""
			game._sync_profile_to_settings()
		refresh_profile_ui(game)
	)
	var b_log := Button.new(); b_log.text = "ВОЙТИ"; b_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b_log.custom_minimum_size = Vector2(0, 26)
	b_log.add_theme_font_size_override("font_size", 10); _style_btn(b_log, style_btn_norm, style_btn_hov, style_btn_press)
	b_log.pressed.connect(func():
		var res: Dictionary = game.profile_mgr.login(prof_in_user.text, prof_in_pass.text)
		prof_lbl_msg.text = String(res["msg"])
		prof_lbl_msg.add_theme_color_override("font_color", Color(0.40, 0.98, 0.62) if bool(res["ok"]) else Color(1.0, 0.45, 0.36))
		if bool(res["ok"]):
			prof_in_pass.text = ""
			game._sync_profile_to_settings()
		refresh_profile_ui(game)
	)
	var b_gst := Button.new(); b_gst.text = "ГОСТЬ"; b_gst.custom_minimum_size = Vector2(68, 26)
	b_gst.add_theme_font_size_override("font_size", 10); _style_btn(b_gst, style_card_norm, style_card_hov, style_card_press)
	b_gst.pressed.connect(func():
		var res: Dictionary = game.profile_mgr.use_guest()
		prof_lbl_msg.text = String(res["msg"])
		prof_lbl_msg.add_theme_color_override("font_color", COL_AMBER_SOFT)
		game._sync_profile_to_settings()
		refresh_profile_ui(game)
	)
	btn_row.add_child(b_reg); btn_row.add_child(b_log); btn_row.add_child(b_gst)

	# Portable Save Code Export / Import (free transfer between PCs!)
	var code_row := HBoxContainer.new(); code_row.add_theme_constant_override("separation", 5); acc_vb.add_child(code_row)
	prof_in_code = LineEdit.new(); prof_in_code.placeholder_text = "Код переноса SS3D-..."
	prof_in_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_in_code.add_theme_stylebox_override("normal", style_input); prof_in_code.add_theme_stylebox_override("focus", style_input_focus)
	prof_in_code.add_theme_font_size_override("font_size", 10)
	var b_exp := Button.new(); b_exp.text = "КОД"; b_exp.custom_minimum_size = Vector2(54, 24)
	b_exp.add_theme_font_size_override("font_size", 9); _style_btn(b_exp, style_btn_norm, style_btn_hov, style_btn_press)
	b_exp.pressed.connect(func():
		var code_s: String = game.profile_mgr.export_code()
		prof_in_code.text = code_s
		DisplayServer.clipboard_set(code_s)
		prof_lbl_msg.text = "Код профиля скопирован в буфер обмена!"
		prof_lbl_msg.add_theme_color_override("font_color", Color(0.40, 0.98, 0.62))
	)
	var b_imp := Button.new(); b_imp.text = "ИМПОРТ"; b_imp.custom_minimum_size = Vector2(64, 24)
	b_imp.add_theme_font_size_override("font_size", 9); _style_btn(b_imp, style_btn_norm, style_btn_hov, style_btn_press)
	b_imp.pressed.connect(func():
		var res: Dictionary = game.profile_mgr.import_code(prof_in_code.text, prof_in_pass.text)
		prof_lbl_msg.text = String(res["msg"])
		prof_lbl_msg.add_theme_color_override("font_color", Color(0.40, 0.98, 0.62) if bool(res["ok"]) else Color(1.0, 0.45, 0.36))
		if bool(res["ok"]):
			game._sync_profile_to_settings()
		refresh_profile_ui(game)
	)
	code_row.add_child(prof_in_code); code_row.add_child(b_exp); code_row.add_child(b_imp)

	prof_lbl_msg = Label.new(); prof_lbl_msg.text = "Играйте гостем или создайте локальный профиль — не мешает полёту."
	prof_lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof_lbl_msg.add_theme_font_size_override("font_size", 9); prof_lbl_msg.add_theme_color_override("font_color", COL_DIM_TXT)
	acc_vb.add_child(prof_lbl_msg)

	# Mini Achievements list (compact scrollable readout)
	var ach_sc := ScrollContainer.new(); ach_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ach_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pvb.add_child(ach_sc)
	prof_lbl_ach = Label.new(); prof_lbl_ach.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof_lbl_ach.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_lbl_ach.add_theme_font_size_override("font_size", 10); prof_lbl_ach.add_theme_color_override("font_color", COL_STEEL_TXT)
	ach_sc.add_child(prof_lbl_ach)

	# 2. Mini Non-Intrusive Achievement / Rank Toast (top-right, MOUSE_FILTER_IGNORE, auto-fades!)
	ach_toast_panel = PanelContainer.new()
	ach_toast_panel.anchor_left = 1.0; ach_toast_panel.anchor_right = 1.0
	ach_toast_panel.anchor_top = 0.0; ach_toast_panel.anchor_bottom = 0.0
	ach_toast_panel.offset_left = -316; ach_toast_panel.offset_right = -16
	ach_toast_panel.offset_top = 58; ach_toast_panel.offset_bottom = 108
	var ts_sb := make_box(Color(0.075, 0.145, 0.24, 0.90), Color(1.0, 0.82, 0.26, 0.95), 5, 7, 1)
	ts_sb.border_width_left = 4
	ach_toast_panel.add_theme_stylebox_override("panel", ts_sb)
	ach_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_toast_panel.visible = false
	ui_layer.add_child(ach_toast_panel)
	var tvb := VBoxContainer.new(); tvb.add_theme_constant_override("separation", 1)
	tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE; ach_toast_panel.add_child(tvb)
	ach_toast_title = Label.new(); ach_toast_title.add_theme_font_size_override("font_size", 11)
	ach_toast_title.add_theme_color_override("font_color", COL_AMBER)
	ach_toast_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_toast_sub = Label.new(); ach_toast_sub.add_theme_font_size_override("font_size", 9)
	ach_toast_sub.add_theme_color_override("font_color", COL_STEEL_TXT)
	ach_toast_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvb.add_child(ach_toast_title); tvb.add_child(ach_toast_sub)


func refresh_profile_ui(game) -> void:
	if game == null or game.profile_mgr == null:
		return
	var pm = game.profile_mgr
	var ri: Dictionary = pm.get_rank_info()
	if btn_profile_pill != null:
		btn_profile_pill.text = pm.get_badge_text()
	if prof_lbl_rank != null:
		var nxt_s := "МАКС." if int(ri["next_xp"]) <= int(ri["xp"]) else ("%d XP" % int(ri["next_xp"]))
		prof_lbl_rank.text = "[%s] %s  —  %s  (%d / %s)" % [
			String(ri["tag"]), pm.get_callsign(), String(ri["name"]), int(ri["xp"]), nxt_s
		]
	if prof_bar_xp != null:
		prof_bar_xp.value = float(ri["progress"]) * 100.0
	if prof_lbl_stats != null:
		var st: Dictionary = pm.get_active().get("stats", {})
		prof_lbl_stats.text = "Вылетов: %d  ·  Сбито: %d  ·  ПВО: %d  ·  Флот: %d  ·  Операций: %d  ·  Достижения: %d/%d" % [
			int(st.get("sorties", 0)), int(st.get("air_kills", 0)), int(st.get("sam_kills", 0)),
			int(st.get("naval_kills", 0)), int(st.get("ops_done", 0)),
			pm.get_unlocked_count(), pm.ACHIEVEMENTS.size()
		]
	if prof_lbl_ach != null:
		var a_dict: Dictionary = pm.get_active().get("ach", {})
		var lines: Array[String] = []
		for ad in pm.ACHIEVEMENTS:
			var done := bool(a_dict.get(String(ad["id"]), false))
			lines.append("%s %s (+%d XP) — %s" % ["✓" if done else "○", String(ad["title"]), int(ad["xp"]), String(ad["desc"])])
		prof_lbl_ach.text = "\n".join(lines)


func step_ach_toast(dt: float, game) -> void:
	if ach_toast_panel == null or game == null or game.profile_mgr == null:
		return
	if ach_toast_timer > 0.0:
		ach_toast_timer -= dt
		ach_toast_panel.modulate.a = clampf(minf(ach_toast_timer / 0.65, (4.2 - ach_toast_timer) / 0.35), 0.0, 1.0)
		if ach_toast_timer <= 0.0:
			ach_toast_panel.visible = false
	else:
		var nxt: Dictionary = game.profile_mgr.pop_toast()
		if not nxt.is_empty():
			ach_toast_title.text = String(nxt.get("title", ""))
			ach_toast_sub.text = String(nxt.get("sub", ""))
			ach_toast_title.add_theme_color_override("font_color", nxt.get("col", COL_AMBER))
			ach_toast_panel.visible = true
			ach_toast_panel.modulate.a = 0.0
			ach_toast_timer = 4.2
			refresh_profile_ui(game)


func _build_loading_overlay(ui_layer: CanvasLayer) -> void:
	loading_overlay = Control.new()
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.visible = false
	loading_overlay.z_index = 120
	ui_layer.add_child(loading_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.036, 0.056, 0.96)
	loading_overlay.add_child(bg)

	var top_bar := ColorRect.new()
	top_bar.anchor_left = 0.0; top_bar.anchor_right = 1.0; top_bar.anchor_top = 0.0; top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 4; top_bar.color = COL_AMBER
	loading_overlay.add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.anchor_left = 0.0; bot_bar.anchor_right = 1.0; bot_bar.anchor_top = 1.0; bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -4; bot_bar.color = COL_AMBER_SOFT
	loading_overlay.add_child(bot_bar)

	var center := PanelContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -460; center.offset_right = 460; center.offset_top = -250; center.offset_bottom = 250
	var csb := make_box(Color(0.042, 0.060, 0.092, 0.96), Color(0.36, 0.72, 0.96, 0.65), 8, 22, 1)
	csb.border_width_top = 3
	center.add_theme_stylebox_override("panel", csb)
	loading_overlay.add_child(center)

	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var hdr_row := HBoxContainer.new(); hdr_row.add_theme_constant_override("separation", 10)
	vb.add_child(hdr_row)
	lbl_load_title = Label.new()
	lbl_load_title.text = "ПОДГОТОВКА БОЕВОГО ВЫЛЕТА  //  ЗАГРУЗКА КАРТЫ"
	lbl_load_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_load_title.add_theme_font_size_override("font_size", 18)
	lbl_load_title.add_theme_color_override("font_color", COL_AMBER)
	lbl_load_meta = Label.new()
	lbl_load_meta.text = "180×180 КМ  ·  АВИАЦИЯ + ПВО + ФЛОТ"
	lbl_load_meta.add_theme_font_size_override("font_size", 11)
	lbl_load_meta.add_theme_color_override("font_color", COL_AMBER_SOFT)
	hdr_row.add_child(lbl_load_title); hdr_row.add_child(lbl_load_meta)

	var rule1 := ColorRect.new(); rule1.custom_minimum_size = Vector2(0, 1); rule1.color = Color(0.36, 0.68, 0.94, 0.42)
	vb.add_child(rule1)

	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)

	var card_u := _make_card_box(cols, COL_AMBER, 14)
	_make_section_hdr(card_u, "ВЫБРАННАЯ ТЕХНИКА И ВООРУЖЕНИЕ", 0)
	lbl_load_unit = Label.new()
	lbl_load_unit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_load_unit.add_theme_font_size_override("font_size", 12)
	lbl_load_unit.add_theme_color_override("font_color", COL_STEEL_TXT)
	card_u.add_child(lbl_load_unit)

	var card_m := _make_card_box(cols, COL_AMBER_SOFT, 14)
	_make_section_hdr(card_m, "ОПЕРАТИВНЫЙ БРИФИНГ СЕКТОРА", 0)
	lbl_load_mission = Label.new()
	lbl_load_mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_load_mission.add_theme_font_size_override("font_size", 12)
	lbl_load_mission.add_theme_color_override("font_color", COL_STEEL_TXT)
	card_m.add_child(lbl_load_mission)

	var st_row := HBoxContainer.new(); st_row.add_theme_constant_override("separation", 10)
	vb.add_child(st_row)
	lbl_load_stage = Label.new()
	lbl_load_stage.text = "Инициализация карты..."
	lbl_load_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_load_stage.add_theme_font_size_override("font_size", 12)
	lbl_load_stage.add_theme_color_override("font_color", COL_STEEL_TXT)
	lbl_load_pct = Label.new()
	lbl_load_pct.text = "0%"
	lbl_load_pct.add_theme_font_size_override("font_size", 14)
	lbl_load_pct.add_theme_color_override("font_color", COL_AMBER)
	st_row.add_child(lbl_load_stage); st_row.add_child(lbl_load_pct)

	bar_load_prog = ProgressBar.new()
	bar_load_prog.max_value = 100.0; bar_load_prog.show_percentage = false
	bar_load_prog.custom_minimum_size = Vector2(0, 14)
	bar_load_prog.add_theme_stylebox_override("background", make_box(Color(0.02, 0.03, 0.05, 0.96), Color(0.32, 0.58, 0.84, 0.65), 4, 0, 1))
	bar_load_prog.add_theme_stylebox_override("fill", make_box(COL_AMBER, Color(0, 0, 0, 0), 4, 0, 0))
	vb.add_child(bar_load_prog)

	lbl_load_tip = Label.new()
	lbl_load_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_load_tip.add_theme_font_size_override("font_size", 11)
	lbl_load_tip.add_theme_color_override("font_color", COL_MUTED_TXT)
	vb.add_child(lbl_load_tip)


func set_loading_state(visible_flag: bool, pct: float, stage_txt: String, unit_txt: String = "", mission_txt: String = "", meta_txt: String = "") -> void:
	if loading_overlay == null:
		return
	if visible_flag and splash_overlay != null:
		splash_overlay.visible = false
	loading_overlay.visible = visible_flag
	if not visible_flag:
		return
	if bar_load_prog != null:
		bar_load_prog.value = clampf(pct, 0.0, 100.0)
	if lbl_load_pct != null:
		lbl_load_pct.text = "%d%%" % int(round(clampf(pct, 0.0, 100.0)))
	if lbl_load_stage != null and stage_txt != "":
		lbl_load_stage.text = stage_txt
	if lbl_load_unit != null and unit_txt != "":
		lbl_load_unit.text = unit_txt
	if lbl_load_mission != null and mission_txt != "":
		lbl_load_mission.text = mission_txt
	if lbl_load_meta != null and meta_txt != "":
		lbl_load_meta.text = meta_txt
	if lbl_load_tip != null and unit_txt != "":
		var tips := [
			"СОВЕТ: Шкала DLZ справа от прицела показывает R_max и зону гарантированного поражения (NEZ).",
			"СОВЕТ: Против АРГСН-ракет и ЗРК уходите перпендикулярно (90° нотч) у земли и сбрасывайте ДО/ЛТЦ [X].",
			"СОВЕТ: На Су-24М (ПС ЗСУ) ракеты Storm Shadow летят по рельефу (TERCOM 44м) и делают горку перед целью!",
			"СОВЕТ: Управляемые КАБ держат сверхмалую высоту над рельефом и обходят небоскрёбы и мосты.",
			"СОВЕТ: Meteor оснащён прямоточным ВРД — он сохраняет скорость до самой цели на дальних дистанциях."
		]
		lbl_load_tip.text = tips[int(Time.get_ticks_msec() / 100) % tips.size()]
