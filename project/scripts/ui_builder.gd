class_name UiBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.0 — STRICT TACTICAL MILITARY UI & HANGAR CONSOLE BUILDER
# - Matte obsidian-carbon (#080A0D), recessed gunmetal steel (#0E1218)
# - Sharp 0 px machined corners, hairline cold steel borders
# - NATO Tactical Amber / Desert Brass (#DC9F2E) with 3 px left accent bars
# - Full normal / hover / pressed / focus StyleBoxFlat states across ALL controls
# - Zero cartoon emojis, zero neon pink/cyan clashes, zero style churn in loop
# ============================================================================

var style_card_norm: StyleBoxFlat
var style_card_hov: StyleBoxFlat
var style_card_sel: StyleBoxFlat
var style_card_press: StyleBoxFlat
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

# Dynamic control refs synced with SettingsManager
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
var splash_overlay: Control = null
var splash_timer: float = 0.0
var splash_duration: float = 4.2
var intro_top_bar: ColorRect = null
var intro_bot_bar: ColorRect = null
var intro_title_box: Control = null
var intro_accent_line: ColorRect = null
var intro_fade_rect: ColorRect = null
var left_panel_ref: PanelContainer = null
var lbl_top_fps: Label = null
var hangar_weather_btns: Dictionary = {}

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
var opt_winmode: OptionButton
var chk_vsync: CheckBox
var opt_fps: OptionButton
var lbl_sysreq: Label
var lbl_gfx_status: Label

var audio_sliders: Dictionary = {}
var audio_labels: Dictionary = {}

const COL_AMBER := Color(0.88, 0.64, 0.19)
const COL_AMBER_SOFT := Color(0.84, 0.64, 0.25)
const COL_STEEL_TXT := Color(0.88, 0.91, 0.94)
const COL_MUTED_TXT := Color(0.62, 0.68, 0.74)
const COL_DIM_TXT := Color(0.48, 0.54, 0.60)
const COL_STEEL_BD := Color(0.25, 0.29, 0.35, 0.68)


static func make_box(bg: Color, border: Color, rad: int = 0, pad: int = 8, bw: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.set_content_margin_all(pad)
	return s


func _style_btn(b: Button, norm: StyleBox, hov: StyleBox, press: StyleBox = null, txt_col: Color = COL_STEEL_TXT) -> void:
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", press if press != null else hov)
	b.add_theme_stylebox_override("disabled", style_tab_norm)
	b.add_theme_stylebox_override("focus", style_focus_empty)
	b.add_theme_color_override("font_color", txt_col)
	b.add_theme_color_override("font_hover_color", Color(0.98, 0.98, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.86, 0.48))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.46, 0.52))


func _set_card_selected(b: Button, sel: bool) -> void:
	b.add_theme_stylebox_override("normal", style_card_sel if sel else style_card_norm)
	b.add_theme_stylebox_override("hover", style_card_sel if sel else style_card_hov)
	b.add_theme_stylebox_override("pressed", style_card_press)
	b.add_theme_stylebox_override("focus", style_focus_empty)
	b.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88) if sel else Color(0.80, 0.84, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.90))


func _make_section_hdr(parent: VBoxContainer, title_txt: String, top_gap: int = 2) -> void:
	if top_gap > 0:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, top_gap)
		parent.add_child(sp)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(3, 14)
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
	rule.color = Color(0.28, 0.33, 0.39, 0.55)
	parent.add_child(rule)


func _make_spec_row(parent: VBoxContainer, title_txt: String, fill_col: Color) -> ProgressBar:
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", COL_MUTED_TXT)
	parent.add_child(lbl)
	var bar := ProgressBar.new()
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.add_theme_stylebox_override("background", make_box(Color(0.02, 0.024, 0.030, 0.96), Color(0.22, 0.26, 0.32, 0.65), 0, 0, 1))
	bar.add_theme_stylebox_override("fill", make_box(fill_col, Color(0, 0, 0, 0), 0, 0, 0))
	parent.add_child(bar)
	return bar


func _make_slider_row(parent: VBoxContainer, label_txt: String, min_v: float, max_v: float, step_v: float) -> Array:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lt := Label.new()
	lt.text = label_txt
	lt.custom_minimum_size = Vector2(210, 0)
	lt.add_theme_font_size_override("font_size", 11)
	lt.add_theme_color_override("font_color", COL_STEEL_TXT)
	var sl := HSlider.new()
	sl.min_value = min_v; sl.max_value = max_v; sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.add_theme_stylebox_override("slider", make_box(Color(0.02, 0.024, 0.030, 0.96), Color(0.26, 0.31, 0.37, 0.80), 0, 2, 1))
	sl.add_theme_stylebox_override("grabber_area", make_box(Color(0.84, 0.60, 0.18, 0.92), Color(0, 0, 0, 0), 0, 0, 0))
	sl.add_theme_stylebox_override("grabber_area_highlight", make_box(Color(0.96, 0.72, 0.24, 1.0), Color(0, 0, 0, 0), 0, 0, 0))
	var lv := Label.new()
	lv.custom_minimum_size = Vector2(58, 0)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.add_theme_font_size_override("font_size", 11)
	lv.add_theme_color_override("font_color", COL_AMBER)
	hb.add_child(lt); hb.add_child(sl); hb.add_child(lv)
	parent.add_child(hb)
	return [sl, lv]


func _build_checkbox_icons() -> void:
	var sz := 14
	var img_off := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_on := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var bg_c := Color(0.032, 0.038, 0.048, 1.0)
	var bd_off := Color(0.42, 0.48, 0.56, 0.95)
	var bd_on := Color(0.92, 0.68, 0.20, 1.0)
	var fill_on := Color(0.90, 0.64, 0.18, 1.0)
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
	cb.add_theme_color_override("font_hover_color", Color(0.98, 0.96, 0.90))
	cb.add_theme_color_override("font_pressed_color", Color(0.98, 0.84, 0.48))
	cb.add_theme_stylebox_override("focus", style_focus_empty)
	if tex_chk_off != null:
		cb.add_theme_icon_override("unchecked", tex_chk_off)
		cb.add_theme_icon_override("unchecked_disabled", tex_chk_off)
	if tex_chk_on != null:
		cb.add_theme_icon_override("checked", tex_chk_on)
		cb.add_theme_icon_override("checked_disabled", tex_chk_on)


func build_all(game) -> void:
	# Strict Armored Military Tactical Palette (Obsidian Carbon + Gunmetal Steel + NATO Amber)
	style_focus_empty = StyleBoxEmpty.new()
	_build_checkbox_icons()

	style_card_norm = make_box(Color(0.054, 0.064, 0.078, 0.92), Color(0.24, 0.28, 0.34, 0.66), 0, 7, 1)
	style_card_norm.content_margin_left = 10

	style_card_hov = make_box(Color(0.088, 0.102, 0.122, 0.97), Color(0.62, 0.48, 0.24, 0.85), 0, 7, 1)
	style_card_hov.border_width_left = 3
	style_card_hov.content_margin_left = 8

	style_card_sel = make_box(Color(0.118, 0.096, 0.054, 0.98), Color(0.90, 0.65, 0.19, 1.0), 0, 7, 1)
	style_card_sel.border_width_left = 3
	style_card_sel.content_margin_left = 8

	style_card_press = make_box(Color(0.16, 0.13, 0.07, 1.0), Color(1.0, 0.78, 0.28, 1.0), 0, 7, 1)
	style_card_press.border_width_left = 3
	style_card_press.content_margin_left = 8

	style_tab_norm = make_box(Color(0.042, 0.050, 0.062, 0.86), Color(0.22, 0.26, 0.32, 0.52), 0, 5, 1)
	style_tab_hov = make_box(Color(0.086, 0.098, 0.116, 0.96), Color(0.60, 0.47, 0.24, 0.82), 0, 5, 1)
	style_tab_hov.border_width_bottom = 2
	style_tab_act = make_box(Color(0.118, 0.096, 0.054, 0.98), Color(0.90, 0.65, 0.19, 1.0), 0, 5, 1)
	style_tab_act.border_width_bottom = 3

	style_btn_norm = make_box(Color(0.062, 0.074, 0.090, 0.94), Color(0.28, 0.33, 0.39, 0.72), 0, 5, 1)
	style_btn_hov = make_box(Color(0.105, 0.120, 0.142, 0.98), Color(0.74, 0.56, 0.24, 0.90), 0, 5, 1)
	style_btn_press = make_box(Color(0.14, 0.115, 0.065, 1.0), Color(0.94, 0.70, 0.22, 1.0), 0, 5, 1)

	style_input = make_box(Color(0.022, 0.026, 0.034, 0.96), Color(0.26, 0.31, 0.38, 0.75), 0, 6, 1)
	style_input_focus = make_box(Color(0.030, 0.036, 0.046, 0.98), Color(0.90, 0.65, 0.19, 0.95), 0, 6, 1)

	style_key_norm = make_box(Color(0.055, 0.066, 0.080, 0.95), Color(0.30, 0.35, 0.42, 0.70), 0, 4, 1)
	style_key_hov = make_box(Color(0.098, 0.112, 0.132, 0.98), Color(0.76, 0.58, 0.24, 0.88), 0, 4, 1)
	style_key_listen = make_box(Color(0.24, 0.17, 0.04, 0.98), Color(0.98, 0.74, 0.18, 1.0), 0, 4, 2)
	style_key_conflict = make_box(Color(0.30, 0.065, 0.06, 0.96), Color(0.94, 0.26, 0.20, 0.98), 0, 4, 2)

	var ui_layer := CanvasLayer.new()
	game.add_child(ui_layer)
	game.ui_layer = ui_layer

	# Zero-Copy Arid Desert Dust Veil Overlay (renders BEHIND crisp HUD & menus!)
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
	r_mat.set_shader_parameter("sun_screen_x", 0.74)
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

	# Static HUD Panels
	var hud_root := Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	ui_layer.add_child(hud_root)
	game.hud_root = hud_root

	# Top Score Strip (sharp obsidian-carbon armor plate with top amber trim)
	var spanel := PanelContainer.new()
	spanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	spanel.offset_left = -278; spanel.offset_right = 278; spanel.offset_top = 6; spanel.offset_bottom = 30
	var score_sb := make_box(Color(0.028, 0.034, 0.044, 0.80), Color(0.36, 0.41, 0.48, 0.56), 0, 2, 1)
	score_sb.border_width_top = 2
	spanel.add_theme_stylebox_override("panel", score_sb)
	spanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(spanel)
	var lbl_score := Label.new()
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_score.add_theme_font_size_override("font_size", 11)
	lbl_score.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
	spanel.add_child(lbl_score)
	game.lbl_score = lbl_score

	# Alert Strip (cleanly positioned BELOW compass tape at y=54 — ZERO overlap!)
	var apanel := PanelContainer.new()
	apanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	apanel.offset_left = -268; apanel.offset_right = 268; apanel.offset_top = 74; apanel.offset_bottom = 96
	var asb := make_box(Color(0.06, 0.28, 0.16, 0.86), Color(0.38, 0.86, 0.56, 0.80), 0, 2, 1)
	asb.border_width_left = 3; asb.border_width_right = 3
	apanel.add_theme_stylebox_override("panel", asb)
	apanel.mouse_filter = Control.MOUSE_FILTER_IGNORE; apanel.visible = false
	hud_root.add_child(apanel)
	var lbl_alert := Label.new()
	lbl_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_alert.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_alert.add_theme_font_size_override("font_size", 10)
	lbl_alert.add_theme_color_override("font_color", Color(0.97, 0.98, 0.99))
	apanel.add_child(lbl_alert)
	game.hud_alert_panel = apanel; game.hud_alert_sb = asb; game.lbl_alert = lbl_alert

	# Event Banner (below alert strip)
	var bpanel := PanelContainer.new()
	bpanel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bpanel.offset_left = -256; bpanel.offset_right = 256; bpanel.offset_top = 100; bpanel.offset_bottom = 121
	var bsb := make_box(Color(0.028, 0.034, 0.044, 0.80), Color(0.86, 0.62, 0.18, 0.55), 0, 2, 1)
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

	# Bottom-Left Tactical Telemetry Block
	var tpanel := PanelContainer.new()
	tpanel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tpanel.offset_left = 10; tpanel.offset_right = 290; tpanel.offset_top = -156; tpanel.offset_bottom = -10
	var tsb := make_box(Color(0.028, 0.034, 0.044, 0.80), Color(0.32, 0.37, 0.44, 0.58), 0, 7, 1)
	tsb.border_width_left = 3
	tpanel.add_theme_stylebox_override("panel", tsb)
	tpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tpanel)
	var tvb := VBoxContainer.new(); tvb.add_theme_constant_override("separation", 2)
	tpanel.add_child(tvb)

	game.lbl_jet_hp = Label.new(); game.lbl_jet_hp.add_theme_font_size_override("font_size", 10); game.lbl_jet_hp.clip_text = true
	game.lbl_jet_hp.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98)); tvb.add_child(game.lbl_jet_hp)
	var bar_hp := ProgressBar.new(); bar_hp.max_value = 100.0; bar_hp.show_percentage = false; bar_hp.custom_minimum_size = Vector2(0, 5)
	bar_hp.add_theme_stylebox_override("background", make_box(Color(0.015, 0.02, 0.026, 0.90), Color(0.24, 0.28, 0.34, 0.65), 0, 0, 1))
	game.bar_hp_fill = make_box(Color(0.24, 0.90, 0.46), Color(0, 0, 0, 0), 0, 0, 0)
	bar_hp.add_theme_stylebox_override("fill", game.bar_hp_fill)
	tvb.add_child(bar_hp); game.bar_hp = bar_hp

	game.lbl_speed_alt = Label.new(); game.lbl_speed_alt.add_theme_font_size_override("font_size", 10); game.lbl_speed_alt.clip_text = true
	game.lbl_speed_alt.add_theme_color_override("font_color", Color(0.86, 0.92, 0.96)); tvb.add_child(game.lbl_speed_alt)
	game.lbl_throttle = Label.new(); game.lbl_throttle.add_theme_font_size_override("font_size", 10); game.lbl_throttle.clip_text = true
	game.lbl_throttle.add_theme_color_override("font_color", Color(0.90, 0.93, 0.96)); tvb.add_child(game.lbl_throttle)

	var bar_thr := ProgressBar.new(); bar_thr.max_value = 118.0; bar_thr.show_percentage = false; bar_thr.custom_minimum_size = Vector2(0, 5)
	bar_thr.add_theme_stylebox_override("background", make_box(Color(0.015, 0.02, 0.026, 0.90), Color(0.24, 0.28, 0.34, 0.65), 0, 0, 1))
	game.bar_throttle_fill = make_box(Color(0.32, 0.80, 0.92), Color(0, 0, 0, 0), 0, 0, 0)
	bar_thr.add_theme_stylebox_override("fill", game.bar_throttle_fill)
	tvb.add_child(bar_thr); game.bar_throttle = bar_thr

	game.lbl_fuel_g = Label.new(); game.lbl_fuel_g.add_theme_font_size_override("font_size", 9); game.lbl_fuel_g.clip_text = true
	game.lbl_fuel_g.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92)); tvb.add_child(game.lbl_fuel_g)
	game.lbl_payload = Label.new(); game.lbl_payload.add_theme_font_size_override("font_size", 9); game.lbl_payload.clip_text = true
	game.lbl_payload.add_theme_color_override("font_color", Color(0.92, 0.78, 0.42)); tvb.add_child(game.lbl_payload)
	game.lbl_gear_apu = Label.new(); game.lbl_gear_apu.add_theme_font_size_override("font_size", 9); game.lbl_gear_apu.clip_text = true; tvb.add_child(game.lbl_gear_apu)
	game.lbl_stealth = Label.new(); game.lbl_stealth.add_theme_font_size_override("font_size", 9); game.lbl_stealth.clip_text = true; tvb.add_child(game.lbl_stealth)
	game.lbl_hud_hints = Label.new(); game.lbl_hud_hints.add_theme_font_size_override("font_size", 8); game.lbl_hud_hints.clip_text = true
	game.lbl_hud_hints.add_theme_color_override("font_color", Color(0.58, 0.64, 0.70)); tvb.add_child(game.lbl_hud_hints)

	# Bottom-Center 6-Slot MFD Weapon Dock
	var w_panel := PanelContainer.new()
	w_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	w_panel.offset_left = -286; w_panel.offset_right = 286; w_panel.offset_top = -50; w_panel.offset_bottom = -10
	w_panel.add_theme_stylebox_override("panel", make_box(Color(0.028, 0.034, 0.044, 0.82), Color(0.32, 0.37, 0.44, 0.58), 0, 3, 1))
	w_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(w_panel)
	var w_row := HBoxContainer.new(); w_row.add_theme_constant_override("separation", 3)
	w_panel.add_child(w_row)
	game.wpn_slot_sbs.clear(); game.wpn_slot_titles.clear(); game.wpn_slot_subs.clear()
	for _i in range(6):
		var sp := PanelContainer.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ssb := make_box(Color(0.048, 0.056, 0.068, 0.85), Color(0.24, 0.28, 0.34, 0.55), 0, 3, 1)
		ssb.border_width_top = 2
		sp.add_theme_stylebox_override("panel", ssb); w_row.add_child(sp)
		var svb := VBoxContainer.new(); svb.add_theme_constant_override("separation", 0); sp.add_child(svb)
		var lt := Label.new(); lt.add_theme_font_size_override("font_size", 9); lt.clip_text = true
		lt.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
		var ls := Label.new(); ls.add_theme_font_size_override("font_size", 8); ls.clip_text = true
		ls.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
		svb.add_child(lt); svb.add_child(ls)
		game.wpn_slot_sbs.append(ssb); game.wpn_slot_titles.append(lt); game.wpn_slot_subs.append(ls)

	# ========================================================================
	# MAIN / PAUSE MENU OVER LIVE 3D HANGAR SHOWROOM
	# ========================================================================
	var menu_panel := Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(menu_panel)
	game.menu_panel = menu_panel

	var glass_sb := make_box(Color(0.034, 0.041, 0.051, 0.93), Color(0.28, 0.32, 0.38, 0.68), 0, 11, 1)
	var header_sb := make_box(Color(0.026, 0.032, 0.040, 0.97), Color(0.88, 0.64, 0.19, 0.88), 0, 6, 1)
	header_sb.border_width_top = 0; header_sb.border_width_left = 0; header_sb.border_width_right = 0; header_sb.border_width_bottom = 2

	# Heavy Matte Tactical Crimson-Rust Primary Battle Button ("В БОЙ")
	var start_sb := make_box(Color(0.60, 0.13, 0.09, 0.98), Color(0.95, 0.48, 0.20, 0.96), 0, 8, 1)
	start_sb.border_width_top = 2; start_sb.border_width_bottom = 2
	var start_hov := make_box(Color(0.76, 0.18, 0.12, 1.0), Color(1.0, 0.66, 0.28, 1.0), 0, 8, 1)
	start_hov.border_width_top = 2; start_hov.border_width_bottom = 2
	var start_press := make_box(Color(0.46, 0.10, 0.07, 1.0), Color(0.90, 0.42, 0.16, 1.0), 0, 8, 1)
	start_press.border_width_top = 2; start_press.border_width_bottom = 2

	var green_sb := make_box(Color(0.11, 0.30, 0.17, 0.96), Color(0.36, 0.78, 0.46, 0.88), 0, 7, 1)
	green_sb.border_width_left = 3
	var green_hov := make_box(Color(0.16, 0.40, 0.22, 1.0), Color(0.48, 0.92, 0.56, 1.0), 0, 7, 1)
	green_hov.border_width_left = 3

	var danger_sb := make_box(Color(0.20, 0.065, 0.060, 0.94), Color(0.66, 0.22, 0.19, 0.82), 0, 5, 1)
	var danger_hov := make_box(Color(0.34, 0.10, 0.09, 0.98), Color(0.92, 0.32, 0.26, 0.98), 0, 5, 1)

	# Top Command Bar (52px)
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0; top_bar.anchor_right = 1.0; top_bar.anchor_top = 0.0; top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 52
	top_bar.add_theme_stylebox_override("panel", header_sb)
	menu_panel.add_child(top_bar)
	var thb := HBoxContainer.new(); thb.add_theme_constant_override("separation", 5)
	top_bar.add_child(thb)

	var brand_stripe := ColorRect.new()
	brand_stripe.custom_minimum_size = Vector2(3, 30)
	brand_stripe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_stripe.color = COL_AMBER
	thb.add_child(brand_stripe)

	var brand_vb := VBoxContainer.new(); brand_vb.add_theme_constant_override("separation", 0)
	brand_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var lb := Label.new(); lb.text = " SKY STRIKE 3D  //  2.0"
	lb.add_theme_font_size_override("font_size", 16); lb.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	var lsub := Label.new(); lsub.text = "  VULKAN FORWARD+  ·  AGX  ·  FSR 2.2  ·  6-DOF"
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

	lbl_top_fps = Label.new()
	lbl_top_fps.text = "VULKAN  |  -- FPS"
	lbl_top_fps.custom_minimum_size = Vector2(130, 0)
	lbl_top_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_top_fps.add_theme_font_size_override("font_size", 10)
	lbl_top_fps.add_theme_color_override("font_color", COL_MUTED_TXT)
	thb.add_child(lbl_top_fps)

	var btn_quit := Button.new(); btn_quit.text = "✕ ВЫХОД"; btn_quit.custom_minimum_size = Vector2(84, 32)
	btn_quit.add_theme_font_size_override("font_size", 11)
	_style_btn(btn_quit, danger_sb, danger_hov, danger_hov, Color(0.95, 0.80, 0.78))
	btn_quit.pressed.connect(func(): game.get_tree().quit())
	thb.add_child(btn_quit)

	# Bottom-center theater plate over live 3D airbase hangar
	var atm_bar := PanelContainer.new()
	atm_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	atm_bar.offset_left = -224; atm_bar.offset_right = 224; atm_bar.offset_top = -42; atm_bar.offset_bottom = -14
	var atm_sb := make_box(Color(0.028, 0.034, 0.044, 0.84), Color(0.28, 0.33, 0.39, 0.62), 0, 4, 1)
	atm_sb.border_width_bottom = 2
	atm_bar.add_theme_stylebox_override("panel", atm_sb)
	menu_panel.add_child(atm_bar)
	var ahb := HBoxContainer.new(); ahb.alignment = BoxContainer.ALIGNMENT_CENTER; ahb.add_theme_constant_override("separation", 5)
	atm_bar.add_child(ahb)
	hangar_weather_btns.clear()
	var l_orb := Label.new(); l_orb.text = "ТВД: ИРАН · 84×84 КМ · ПОЛДЕНЬ  //  ЛКМ: ОБЗОР 360° · КОЛЕСО: ЗУМ"
	l_orb.add_theme_font_size_override("font_size", 10)
	l_orb.add_theme_color_override("font_color", Color(0.80, 0.76, 0.66))
	ahb.add_child(l_orb)

	# Left Tabbed Command Panel
	var left_panel := PanelContainer.new()
	left_panel.anchor_left = 0.0; left_panel.anchor_right = 0.0; left_panel.anchor_top = 0.0; left_panel.anchor_bottom = 1.0
	left_panel.offset_left = 14; left_panel.offset_right = 420; left_panel.offset_top = 64; left_panel.offset_bottom = -14
	left_panel.add_theme_stylebox_override("panel", glass_sb)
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

	_build_tab_hangar(game, left_stack)
	_build_tab_keys(game, left_stack, danger_sb, danger_hov)
	_build_tab_flight(game, left_stack)
	_build_tab_graphics(game, left_stack)
	_build_tab_audio(game, left_stack)
	_build_tab_online(game, left_stack, start_sb, start_hov, start_press, green_sb, green_hov, danger_sb, danger_hov)
	_build_tab_guide(game, left_stack)

	# Right TTX Dossier & Launch Card
	var right_panel := PanelContainer.new()
	right_panel.anchor_left = 1.0; right_panel.anchor_right = 1.0; right_panel.anchor_top = 0.0; right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -322; right_panel.offset_right = -14; right_panel.offset_top = 64; right_panel.offset_bottom = -14
	right_panel.add_theme_stylebox_override("panel", glass_sb)
	menu_panel.add_child(right_panel)

	var rvb := VBoxContainer.new(); rvb.add_theme_constant_override("separation", 6)
	right_panel.add_child(rvb)
	var right_top_rule := ColorRect.new()
	right_top_rule.custom_minimum_size = Vector2(0, 2)
	right_top_rule.color = COL_AMBER
	rvb.add_child(right_top_rule)

	var r_tag := Label.new(); r_tag.text = "// КАРТОЧКА ТЕХНИКИ"
	r_tag.add_theme_font_size_override("font_size", 10); r_tag.add_theme_color_override("font_color", COL_AMBER)
	rvb.add_child(r_tag)
	game.lbl_spec_name = Label.new(); game.lbl_spec_name.add_theme_font_size_override("font_size", 21)
	game.lbl_spec_name.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99)); rvb.add_child(game.lbl_spec_name)
	game.lbl_spec_role = Label.new(); game.lbl_spec_role.add_theme_font_size_override("font_size", 10)
	game.lbl_spec_role.add_theme_color_override("font_color", COL_MUTED_TXT); rvb.add_child(game.lbl_spec_role)

	var r_div := ColorRect.new(); r_div.custom_minimum_size = Vector2(0, 1); r_div.color = Color(0.28, 0.33, 0.39, 0.55)
	rvb.add_child(r_div)

	game.bar_spec_spd = _make_spec_row(rvb, "МАКС. СКОРОСТЬ", Color(0.78, 0.84, 0.90))
	game.bar_spec_trn = _make_spec_row(rvb, "МАНЁВРЕННОСТЬ / РЛС", Color(0.90, 0.65, 0.19))
	game.bar_spec_stl = _make_spec_row(rvb, "ЭПР / ПЕРЕГРУЗКА ЗУР", Color(0.46, 0.68, 0.80))
	game.bar_spec_hp = _make_spec_row(rvb, "ПРОЧНОСТЬ / БРОНЯ", Color(0.78, 0.34, 0.22))

	var wpn_box := PanelContainer.new()
	var wpn_sb := make_box(Color(0.022, 0.026, 0.034, 0.94), Color(0.23, 0.27, 0.33, 0.62), 0, 9, 1)
	wpn_sb.border_width_left = 2
	wpn_box.add_theme_stylebox_override("panel", wpn_sb)
	wpn_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game.lbl_spec_wpns = Label.new(); game.lbl_spec_wpns.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_spec_wpns.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	game.lbl_spec_wpns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game.lbl_spec_wpns.add_theme_font_size_override("font_size", 11)
	game.lbl_spec_wpns.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92))
	wpn_box.add_child(game.lbl_spec_wpns); rvb.add_child(wpn_box)

	var stat_box := PanelContainer.new()
	stat_box.add_theme_stylebox_override("panel", make_box(Color(0.024, 0.029, 0.037, 0.90), Color(0.22, 0.26, 0.32, 0.55), 0, 6, 1))
	game.lbl_menu_status = Label.new(); game.lbl_menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_menu_status.add_theme_font_size_override("font_size", 10)
	game.lbl_menu_status.add_theme_color_override("font_color", COL_MUTED_TXT)
	stat_box.add_child(game.lbl_menu_status); rvb.add_child(stat_box)

	game.btn_resume = Button.new(); game.btn_resume.text = "▸ ВЕРНУТЬСЯ В БОЙ  [ESC]"
	game.btn_resume.custom_minimum_size = Vector2(0, 38); game.btn_resume.visible = false
	game.btn_resume.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_resume, green_sb, green_hov, green_hov, Color(0.92, 0.98, 0.93))
	game.btn_resume.pressed.connect(func(): game.resume_match())
	rvb.add_child(game.btn_resume)

	game.btn_quick_restart = Button.new(); game.btn_quick_restart.text = "БЫСТРЫЙ РЕСТАРТ  [F5]"
	game.btn_quick_restart.custom_minimum_size = Vector2(0, 32); game.btn_quick_restart.visible = false
	game.btn_quick_restart.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_quick_restart, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_quick_restart.pressed.connect(func(): game.start_match())
	rvb.add_child(game.btn_quick_restart)

	game.btn_start_main = Button.new(); game.btn_start_main.text = "В БОЙ  //  6 × 6"
	game.btn_start_main.custom_minimum_size = Vector2(0, 48)
	game.btn_start_main.add_theme_font_size_override("font_size", 15)
	_style_btn(game.btn_start_main, start_sb, start_hov, start_press, Color(0.99, 0.97, 0.94))
	game.btn_start_main.pressed.connect(func():
		if game.net_mode == "host": game._start_online_match_host()
		elif game.net_mode == "client": switch_tab(game, "online")
		else: game.start_match()
	)
	rvb.add_child(game.btn_start_main)

	# Centered Game Over Panel
	var gop := PanelContainer.new()
	gop.set_anchors_preset(Control.PRESET_CENTER)
	gop.offset_left = -320; gop.offset_right = 320; gop.offset_top = -138; gop.offset_bottom = 138
	var go_sb := make_box(Color(0.030, 0.036, 0.046, 0.96), Color(0.88, 0.64, 0.19, 0.85), 0, 18, 1)
	go_sb.border_width_top = 3; go_sb.border_width_bottom = 3
	gop.add_theme_stylebox_override("panel", go_sb); gop.visible = false
	ui_layer.add_child(gop)
	game.gameover_panel = gop

	var gvb := VBoxContainer.new(); gvb.alignment = BoxContainer.ALIGNMENT_CENTER
	gvb.add_theme_constant_override("separation", 14); gop.add_child(gvb)
	game.lbl_go_title = Label.new(); game.lbl_go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_go_title.add_theme_font_size_override("font_size", 26)
	game.lbl_go_sub = Label.new(); game.lbl_go_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.lbl_go_sub.add_theme_font_size_override("font_size", 13)
	game.lbl_go_sub.add_theme_color_override("font_color", COL_STEEL_TXT)
	var go_row := HBoxContainer.new(); go_row.alignment = BoxContainer.ALIGNMENT_CENTER
	go_row.add_theme_constant_override("separation", 12)
	var btn_re := Button.new(); btn_re.text = "НОВЫЙ ВЫЛЕТ С ВПП"; btn_re.custom_minimum_size = Vector2(236, 44)
	btn_re.add_theme_font_size_override("font_size", 12)
	_style_btn(btn_re, start_sb, start_hov, start_press, Color(0.99, 0.97, 0.94))
	btn_re.pressed.connect(func():
		if game.net_mode == "host": game._start_online_match_host()
		else: game.start_match()
	)
	var btn_gom := Button.new(); btn_gom.text = "В ГЛАВНОЕ МЕНЮ"; btn_gom.custom_minimum_size = Vector2(210, 44)
	btn_gom.add_theme_font_size_override("font_size", 12)
	_style_btn(btn_gom, style_btn_norm, style_btn_hov, style_btn_press)
	btn_gom.pressed.connect(func(): game.open_pause_menu(true))
	go_row.add_child(btn_re); go_row.add_child(btn_gom)
	gvb.add_child(game.lbl_go_title); gvb.add_child(game.lbl_go_sub); gvb.add_child(go_row)

	sync_settings_widgets(game)
	switch_tab(game, "hangar")


func _build_tab_hangar(game, parent: MarginContainer) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 7)
	parent.add_child(pg); game.menu_tab_pages["hangar"] = pg

	_make_section_hdr(pg, "РОЛЬ И РОД ВОЙСК", 0)
	var role_row := HBoxContainer.new(); role_row.add_theme_constant_override("separation", 6); pg.add_child(role_row)
	game.btn_role_pilot = Button.new(); game.btn_role_pilot.text = "АВИАЦИЯ  ·  12 БОРТОВ"
	game.btn_role_pilot.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_role_pilot.custom_minimum_size = Vector2(0, 34)
	game.btn_role_pilot.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_pilot, style_card_norm, style_card_hov, style_card_press)
	game.btn_role_pilot.pressed.connect(func():
		game.game_role = "pilot"; game.settings.last_role = "pilot"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui()
	)
	game.btn_role_sam = Button.new(); game.btn_role_sam.text = "ПВО  ·  16 ЗРК / ЗСУ"
	game.btn_role_sam.size_flags_horizontal = Control.SIZE_EXPAND_FILL; game.btn_role_sam.custom_minimum_size = Vector2(0, 34)
	game.btn_role_sam.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_role_sam, style_card_norm, style_card_hov, style_card_press)
	game.btn_role_sam.pressed.connect(func():
		if game.net_mode != "solo":
			game._update_net_ui("[ i ] РЕЖИМ ЗРК ДОСТУПЕН В СОЛО-БОЮ 6×6")
			return
		game.game_role = "sam"; game.settings.last_role = "sam"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview(); game._update_net_ui()
	)
	role_row.add_child(game.btn_role_pilot); role_row.add_child(game.btn_role_sam)

	var fac_row := HBoxContainer.new(); fac_row.add_theme_constant_override("separation", 6); pg.add_child(fac_row)
	var btn_ru := Button.new(); btn_ru.text = "ВКС РФ  ·  6 БОРТОВ"
	btn_ru.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_ru.custom_minimum_size = Vector2(0, 34)
	btn_ru.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_ru, style_card_norm, style_card_hov, style_card_press)
	btn_ru.pressed.connect(func():
		if game.net_mode == "client": return
		game.selected_faction = "RU"; game.selected_ac_id = "su35"; game.selected_sam_id = "s400"
		game.settings.last_faction = "RU"; game.settings.last_aircraft = "su35"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview()
	)
	var btn_us := Button.new(); btn_us.text = "ВВС США  ·  6 БОРТОВ"
	btn_us.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_us.custom_minimum_size = Vector2(0, 34)
	btn_us.add_theme_font_size_override("font_size", 10)
	_style_btn(btn_us, style_card_norm, style_card_hov, style_card_press)
	btn_us.pressed.connect(func():
		if game.net_mode == "host": return
		game.selected_faction = "US"; game.selected_ac_id = "f22"; game.selected_sam_id = "patriot"
		game.settings.last_faction = "US"; game.settings.last_aircraft = "f22"; game.settings.save_settings()
		game._refresh_menu_cards(); game._rebuild_hangar_preview()
	)
	game.btn_fac_ru = btn_ru; game.btn_fac_us = btn_us
	fac_row.add_child(btn_ru); fac_row.add_child(btn_us)

	_make_section_hdr(pg, "ВЫБОР ТЕХНИКИ", 2)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pg.add_child(sc)
	var grid := GridContainer.new(); grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(grid)

	game.menu_card_buttons.clear()
	for i in range(16):
		var b := Button.new(); b.custom_minimum_size = Vector2(178, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_card_norm, style_card_hov, style_card_press)
		var si := i
		b.pressed.connect(func(): game._on_menu_card_pressed(si))
		grid.add_child(b); game.menu_card_buttons.append(b)


func _build_tab_keys(game, parent: MarginContainer, danger_sb: StyleBoxFlat, danger_hov: StyleBoxFlat) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 6); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["keys"] = pg

	_make_section_hdr(pg, "ПЕРЕНАЗНАЧЕНИЕ КЛАВИШ  //  АВТОСОХРАНЕНИЕ", 0)

	var prow := HBoxContainer.new(); prow.add_theme_constant_override("separation", 5); pg.add_child(prow)
	for pd in [
		["kb_standard", "WASD ПОЛЁТ"],
		["kb_arrows", "СТРЕЛКИ + W/S"],
		["kb_full", "FULL-REAL"],
		["mouse_kb", "МЫШЬ + КЛАВ."]
	]:
		var pb := Button.new(); pb.text = String(pd[1]); pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 28); pb.add_theme_font_size_override("font_size", 10)
		_style_btn(pb, style_btn_norm, style_btn_hov, style_btn_press)
		var pk := String(pd[0])
		pb.pressed.connect(func():
			cancel_rebind(game)
			game.settings.apply_control_preset(pk)
			game.settings.save_settings()
			sync_settings_widgets(game)
			lbl_rebind_hint.text = "[ OK ] Применён пресет раскладки: %s" % String(pd[1])
			lbl_rebind_hint.add_theme_color_override("font_color", Color(0.32, 0.92, 0.54))
		)
		prow.add_child(pb)

	lbl_rebind_hint = Label.new()
	lbl_rebind_hint.text = "Нажмите кнопку клавиши для переназначения  ·  [ESC] отмена  ·  [✕] очистить доп."
	lbl_rebind_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_rebind_hint.add_theme_font_size_override("font_size", 10)
	lbl_rebind_hint.add_theme_color_override("font_color", COL_MUTED_TXT)
	pg.add_child(lbl_rebind_hint)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pg.add_child(sc)
	var list_vb := VBoxContainer.new(); list_vb.add_theme_constant_override("separation", 4)
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(list_vb)

	key_buttons.clear()
	var last_cat := ""
	for d in SettingsManager.ACTION_DEFS:
		var act := String(d[0]); var lbl_t := String(d[1]); var cat := String(d[2])
		if cat != last_cat:
			last_cat = cat
			var cl := Label.new(); cl.text = "//  %s" % cat.to_upper()
			cl.add_theme_font_size_override("font_size", 10)
			cl.add_theme_color_override("font_color", COL_AMBER)
			list_vb.add_child(cl)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 4)
		var al := Label.new(); al.text = lbl_t; al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		al.add_theme_font_size_override("font_size", 11); al.clip_text = true
		al.add_theme_color_override("font_color", COL_STEEL_TXT)
		var b1 := Button.new(); b1.custom_minimum_size = Vector2(96, 26); b1.add_theme_font_size_override("font_size", 10)
		var b2 := Button.new(); b2.custom_minimum_size = Vector2(82, 26); b2.add_theme_font_size_override("font_size", 10)
		var bc := Button.new(); bc.text = "✕"; bc.custom_minimum_size = Vector2(26, 26); bc.add_theme_font_size_override("font_size", 10)
		_style_btn(b1, style_key_norm, style_key_hov, style_key_listen)
		_style_btn(b2, style_key_norm, style_key_hov, style_key_listen)
		_style_btn(bc, danger_sb, danger_hov, danger_hov, Color(0.95, 0.78, 0.76))
		bc.tooltip_text = "Очистить доп. клавишу"
		b1.pressed.connect(func(): _begin_rebind(game, act, false, lbl_t))
		b2.pressed.connect(func(): _begin_rebind(game, act, true, lbl_t))
		bc.pressed.connect(func():
			cancel_rebind(game)
			game.settings.rebind_action(act, KEY_NONE, true)
			refresh_key_buttons(game)
		)
		row.add_child(al); row.add_child(b1); row.add_child(b2); row.add_child(bc)
		list_vb.add_child(row)
		key_buttons[act] = [b1, b2]

	var btn_rst := Button.new(); btn_rst.text = "СБРОСИТЬ ВСЕ КЛАВИШИ ПО УМОЛЧАНИЮ"
	btn_rst.custom_minimum_size = Vector2(0, 32); btn_rst.add_theme_font_size_override("font_size", 11)
	_style_btn(btn_rst, danger_sb, danger_hov, danger_hov, Color(0.96, 0.80, 0.78))
	btn_rst.pressed.connect(func():
		cancel_rebind(game)
		game.settings.reset_bindings_to_defaults()
		refresh_key_buttons(game)
		lbl_rebind_hint.text = "[ OK ] Все клавиши сброшены на значения по умолчанию."
		lbl_rebind_hint.add_theme_color_override("font_color", Color(0.32, 0.92, 0.54))
	)
	pg.add_child(btn_rst)


func _begin_rebind(game, action: String, is_sec: bool, label_txt: String) -> void:
	listening_action = action
	listening_secondary = is_sec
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
	if listening_action == "":
		return false
	if not event.pressed or event.echo:
		return true
	var kc := int(event.physical_keycode) if event.physical_keycode != KEY_NONE else int(event.keycode)
	if kc == KEY_ESCAPE and listening_action != "pause":
		cancel_rebind(game)
		return true
	var act := listening_action
	var is_sec := listening_secondary
	listening_action = ""
	var conflicts: Array = game.settings.rebind_action(act, kc, is_sec)
	if conflicts.is_empty():
		lbl_rebind_hint.text = "[ OK ] Назначено [%s] — сохранено в user://settings_v2.cfg" % SettingsManager.key_label(kc)
		lbl_rebind_hint.add_theme_color_override("font_color", Color(0.32, 0.92, 0.54))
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
			var b: Button = btns[slot]
			var kc := int(pair[slot])
			var is_l: bool = (listening_action == act and listening_secondary == (int(slot) == 1))
			if is_l:
				b.text = "[ ... ]"
				b.add_theme_stylebox_override("normal", style_key_listen)
			else:
				b.text = SettingsManager.key_label(kc)
				var has_c := (kc != KEY_NONE and dups.has(kc))
				b.add_theme_stylebox_override("normal", style_key_conflict if has_c else style_key_norm)
	_refresh_guide_text(game)
	game._refresh_hud_hints()


func _build_tab_flight(game, parent: MarginContainer) -> void:
	var sc := ScrollContainer.new(); sc.visible = false
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc); game.menu_tab_pages["flight"] = sc
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 8)
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(pg)

	_make_section_hdr(pg, "УРОВЕНЬ СЛОЖНОСТИ БОЯ", 0)
	var drow := HBoxContainer.new(); drow.add_theme_constant_override("separation", 6); pg.add_child(drow)
	diff_btns.clear()
	for dd in [
		["easy",     "ЛЁГКАЯ\nКАДЕТ"],
		["medium",   "СРЕДНЯЯ\nСТАНДАРТ"],
		["hardcore", "РЕАЛИСТИЧНАЯ\nХАРДКОР"],
	]:
		var db := Button.new(); db.text = String(dd[1]); db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 42); db.add_theme_font_size_override("font_size", 10)
		_style_btn(db, style_card_norm, style_card_hov, style_card_press)
		var dk := String(dd[0])
		db.pressed.connect(func():
			game.settings.difficulty = dk
			game.settings.save_settings()
			sync_settings_widgets(game)
			game._refresh_menu_cards()
		)
		drow.add_child(db); diff_btns[dk] = db

	lbl_diff_desc = Label.new(); lbl_diff_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_diff_desc.add_theme_font_size_override("font_size", 10)
	lbl_diff_desc.add_theme_color_override("font_color", COL_MUTED_TXT)
	pg.add_child(lbl_diff_desc)

	_make_section_hdr(pg, "РЕЖИМ УПРАВЛЕНИЯ И НАСТРОЙКА ПОЛЁТА", 4)
	var mrow := HBoxContainer.new(); mrow.add_theme_constant_override("separation", 6); pg.add_child(mrow)
	flight_mode_btns.clear()
	for md in [
		["kb_assisted", "КЛАВИАТУРА\nСТАБ. СДУ"],
		["kb_full",     "КЛАВИАТУРА\nFULL-REAL"],
		["mouse_kb",    "МЫШЬ +\nКЛАВИАТУРА"],
	]:
		var b := Button.new(); b.text = String(md[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42); b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_card_norm, style_card_hov, style_card_press)
		var mk := String(md[0])
		b.pressed.connect(func():
			game.settings.control_mode = mk
			game.settings.save_settings()
			sync_settings_widgets(game)
		)
		mrow.add_child(b); flight_mode_btns[mk] = b

	chk_invert_pitch = CheckBox.new(); chk_invert_pitch.text = "Инвертировать тангаж (W = нос вверх, S = вниз)"
	_style_checkbox(chk_invert_pitch)
	chk_invert_pitch.toggled.connect(func(v: bool): game.settings.invert_pitch = v; game.settings.save_settings())
	pg.add_child(chk_invert_pitch)

	chk_auto_trim = CheckBox.new(); chk_auto_trim.text = "Авто-триммер асимметрии подвесок (выкл = полный крен от ракет)"
	_style_checkbox(chk_auto_trim)
	chk_auto_trim.toggled.connect(func(v: bool): game.settings.auto_trim = v; game.settings.save_settings())
	pg.add_child(chk_auto_trim)

	chk_mouse_fire = CheckBox.new(); chk_mouse_fire.text = "Огонь с ЛКМ / ПКМ дополнительно к клавиатуре"
	_style_checkbox(chk_mouse_fire)
	chk_mouse_fire.toggled.connect(func(v: bool): game.settings.mouse_fire_enabled = v; game.settings.save_settings())
	pg.add_child(chk_mouse_fire)

	var rp := _make_slider_row(pg, "Чувствительность тангажа:", 0.4, 2.0, 0.05)
	sl_pitch_s = rp[0]; lv_pitch_s = rp[1]
	sl_pitch_s.value_changed.connect(func(v: float): game.settings.pitch_sens = v; lv_pitch_s.text = "%.2f×" % v; game.settings.save_settings())

	var rr := _make_slider_row(pg, "Чувствительность крена:", 0.4, 2.0, 0.05)
	sl_roll_s = rr[0]; lv_roll_s = rr[1]
	sl_roll_s.value_changed.connect(func(v: float): game.settings.roll_sens = v; lv_roll_s.text = "%.2f×" % v; game.settings.save_settings())

	var ry := _make_slider_row(pg, "Чувствительность рыскания:", 0.4, 2.0, 0.05)
	sl_yaw_s = ry[0]; lv_yaw_s = ry[1]
	sl_yaw_s.value_changed.connect(func(v: float): game.settings.yaw_sens = v; lv_yaw_s.text = "%.2f×" % v; game.settings.save_settings())

	var rsm := _make_slider_row(pg, "Плавность ввода (сглаж.):", 0.05, 0.85, 0.05)
	sl_smooth = rsm[0]; lv_smooth = rsm[1]
	sl_smooth.value_changed.connect(func(v: float): game.settings.input_smoothing = v; lv_smooth.text = "%d%%" % int(v * 100); game.settings.save_settings())

	var rast := _make_slider_row(pg, "Помощь стабилизации СДУ:", 0.0, 1.0, 0.05)
	sl_assist = rast[0]; lv_assist = rast[1]
	sl_assist.value_changed.connect(func(v: float): game.settings.stabilize_assist = v; lv_assist.text = "%d%%" % int(v * 100); game.settings.save_settings())

	var rm := _make_slider_row(pg, "Чувствительность мыши:", 0.20, 2.0, 0.05)
	sl_mouse_s = rm[0]; lv_mouse_s = rm[1]
	sl_mouse_s.value_changed.connect(func(v: float): game.settings.mouse_sens = v; lv_mouse_s.text = "%.2f×" % v; game.settings.save_settings())

	var rms := _make_slider_row(pg, "Сглаживание мыши:", 0.10, 0.90, 0.05)
	sl_mouse_sm = rms[0]; lv_mouse_sm = rms[1]
	sl_mouse_sm.value_changed.connect(func(v: float): game.settings.mouse_smoothing = v; lv_mouse_sm.text = "%d%%" % int(v * 100); game.settings.save_settings())

	var note_box := PanelContainer.new()
	var nsb := make_box(Color(0.022, 0.026, 0.034, 0.92), Color(0.24, 0.28, 0.34, 0.58), 0, 8, 1)
	nsb.border_width_left = 2
	note_box.add_theme_stylebox_override("panel", nsb)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 10); note.add_theme_color_override("font_color", COL_MUTED_TXT)
	note.text = "СОВЕТ: в режиме «Мышь + Клавиатура» нос плавно тянется за 3D-курсором. Для ручной Кобры Пугачёва нажмите [Z] (отключение ограничителя УА) и тяните ручку [S] на себя."
	note_box.add_child(note); pg.add_child(note_box)


func _build_tab_graphics(game, parent: MarginContainer) -> void:
	var sc := ScrollContainer.new(); sc.visible = false
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc); game.menu_tab_pages["graphics"] = sc

	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 6)
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(pg)

	_make_section_hdr(pg, "ГРАФИКА И РЕНДЕРИНГ 2.0  //  VULKAN FORWARD+", 0)

	var prow := HBoxContainer.new(); prow.add_theme_constant_override("separation", 4); pg.add_child(prow)
	gfx_preset_btns.clear()
	for gd in [["ulq", "ULQ"], ["low", "НИЗКИЕ"], ["medium", "СРЕДНИЕ"], ["high", "ВЫСОКИЕ"], ["movie", "КИНО + RT"]]:
		var b := Button.new(); b.text = String(gd[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 10)
		_style_btn(b, style_card_norm, style_card_hov, style_card_press)
		var gk := String(gd[0])
		b.pressed.connect(func():
			var prev_td: int = game.settings.terrain_detail
			var prev_wq: int = game.settings.water_quality
			game.settings.apply_quality_preset(gk)
			game.settings.save_settings()
			game.apply_all_graphics((prev_td != game.settings.terrain_detail) or (prev_wq != game.settings.water_quality))
			sync_settings_widgets(game)
		)
		prow.add_child(b); gfx_preset_btns[gk] = b

	var req_panel := PanelContainer.new()
	var rq_sb := make_box(Color(0.022, 0.026, 0.034, 0.96), Color(0.86, 0.62, 0.19, 0.55), 0, 8, 1)
	rq_sb.border_width_left = 3
	req_panel.add_theme_stylebox_override("panel", rq_sb)
	var req_vb := VBoxContainer.new(); req_vb.add_theme_constant_override("separation", 2); req_panel.add_child(req_vb)
	var req_hdr := Label.new(); req_hdr.text = "СИСТЕМНЫЕ ТРЕБОВАНИЯ ПРОФИЛЯ  (NVIDIA / AMD)"
	req_hdr.add_theme_font_size_override("font_size", 10); req_hdr.add_theme_color_override("font_color", COL_AMBER)
	req_vb.add_child(req_hdr)
	lbl_sysreq = Label.new(); lbl_sysreq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sysreq.add_theme_font_size_override("font_size", 10); lbl_sysreq.add_theme_color_override("font_color", COL_STEEL_TXT)
	req_vb.add_child(lbl_sysreq)
	pg.add_child(req_panel)

	weather_btns.clear()

	_make_section_hdr(pg, "СГЛАЖИВАНИЕ, FSR 2.2 И ЧЁТКОСТЬ", 3)

	var aa_labels := []; for a in SettingsManager.AA_OPTIONS: aa_labels.append(String(a[1]))
	opt_aa = _make_opt_row(pg, "Сглаживание / FSR 2.2:", aa_labels)
	opt_aa.item_selected.connect(func(i: int):
		game.settings.aa_mode = String(SettingsManager.AA_OPTIONS[i][0])
		game.settings.save_settings(); game.apply_all_graphics(false); sync_settings_widgets(game)
	)
	opt_msaa = opt_aa

	var rfs := _make_slider_row(pg, "Резкость FSR / CAS:", 0.0, 2.0, 0.05)
	sl_fsr_sharp = rfs[0]; lv_fsr_sharp = rfs[1]
	sl_fsr_sharp.value_changed.connect(func(v: float): game.settings.fsr_sharpness = v; lv_fsr_sharp.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var rsc := _make_slider_row(pg, "Масштаб рендера (ручной):", 0.50, 1.00, 0.05)
	sl_render_scale = rsc[0]; lv_render_scale = rsc[1]
	sl_render_scale.value_changed.connect(func(v: float): game.settings.render_scale = v; lv_render_scale.text = "%d%%" % int(round(v * 100.0)); game.settings.save_settings(); game.apply_all_graphics(false))

	opt_aniso = _make_opt_row(pg, "Анизотропная фильтрация:", ["Выкл (1×)", "2× AF", "4× AF", "8× AF", "16× AF"])
	opt_aniso.item_selected.connect(func(i: int): game.settings.anisotropy = i; game.settings.save_settings(); game.apply_all_graphics(false))

	_make_section_hdr(pg, "КАЧЕСТВО МИРА, ВОДЫ И ТЕНЕЙ", 3)

	opt_shadows = _make_opt_row(pg, "Качество теней:", ["Выкл", "Низкие (1024)", "Средние (2048)", "Высокие (4096)", "Ультра (8192)"])
	opt_shadows.item_selected.connect(func(i: int): game.settings.shadow_quality = i; game.settings.save_settings(); game.apply_all_graphics(false))

	opt_water = _make_opt_row(pg, "Качество воды 2.0:", ["Простое (плоская)", "Стандарт (берег + пена)", "Высокое (3D-волны)", "Кино (72×72 + SSR)"])
	opt_water.item_selected.connect(func(i: int):
		if game.settings.water_quality != i:
			game.settings.water_quality = i; game.settings.save_settings(); game.apply_all_graphics(not game.running)
	)

	opt_terrain = _make_opt_row(pg, "Сетка террейна / оазисы:", ["Низкая (160×160)", "Средняя (208×208)", "Высокая (256×256)"])
	opt_terrain.item_selected.connect(func(i: int):
		if game.settings.terrain_detail != i:
			game.settings.terrain_detail = i; game.settings.save_settings(); game.apply_all_graphics(not game.running)
	)

	var rd := _make_slider_row(pg, "Дальность прорисовки:", 28000.0, 96000.0, 2000.0)
	sl_draw_dist = rd[0]; lv_draw_dist = rd[1]
	sl_draw_dist.value_changed.connect(func(v: float): game.settings.draw_distance = v; lv_draw_dist.text = "%d км" % int(v / 1000.0); game.settings.save_settings(); game.apply_all_graphics(false))

	_make_section_hdr(pg, "ОСВЕЩЕНИЕ, ТРАССИРОВКА И ЦВЕТ", 3)

	var tm_labels := []; for tm in SettingsManager.TONEMAP_OPTIONS: tm_labels.append(String(tm[1]))
	opt_tonemap = _make_opt_row(pg, "Тонмаппинг (HDR):", tm_labels)
	opt_tonemap.item_selected.connect(func(i: int):
		game.settings.tonemap_mode = String(SettingsManager.TONEMAP_OPTIONS[i][0])
		game.settings.save_settings(); game.apply_all_graphics(false)
	)

	var rexp := _make_slider_row(pg, "Экспозиция:", 0.75, 1.35, 0.02)
	sl_exposure = rexp[0]; lv_exposure = rexp[1]
	sl_exposure.value_changed.connect(func(v: float): game.settings.exposure_bias = v; lv_exposure.text = "%.2f×" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var rcon := _make_slider_row(pg, "Контраст:", 0.90, 1.30, 0.02)
	sl_contrast = rcon[0]; lv_contrast = rcon[1]
	sl_contrast.value_changed.connect(func(v: float): game.settings.contrast_val = v; lv_contrast.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var rsat := _make_slider_row(pg, "Насыщенность:", 0.75, 1.35, 0.02)
	sl_saturation = rsat[0]; lv_saturation = rsat[1]
	sl_saturation.value_changed.connect(func(v: float): game.settings.saturation_val = v; lv_saturation.text = "%.2f" % v; game.settings.save_settings(); game.apply_all_graphics(false))

	var grid_t := GridContainer.new(); grid_t.columns = 2; grid_t.add_theme_constant_override("h_separation", 10)
	pg.add_child(grid_t)
	chk_ray_tracing = CheckBox.new(); chk_ray_tracing.text = "Трассировка (SDFGI + RT)"; grid_t.add_child(chk_ray_tracing)
	chk_frustum_cull = CheckBox.new(); chk_frustum_cull.text = "FOV-стриминг (в взгляде)"; grid_t.add_child(chk_frustum_cull)
	chk_ssr = CheckBox.new(); chk_ssr.text = "Отражения (SSR 32/44-step)"; grid_t.add_child(chk_ssr)
	chk_ssil = CheckBox.new(); chk_ssil.text = "Глобальный свет (SSIL)"; grid_t.add_child(chk_ssil)
	chk_ssao = CheckBox.new(); chk_ssao.text = "Затенение (SSAO)"; grid_t.add_child(chk_ssao)
	chk_volfog = CheckBox.new(); chk_volfog.text = "Объёмный туман"; grid_t.add_child(chk_volfog)
	chk_fog = CheckBox.new(); chk_fog.text = "Высотная дымка"; grid_t.add_child(chk_fog)
	chk_bloom = CheckBox.new(); chk_bloom.text = "Bloom / HDR свечение"; grid_t.add_child(chk_bloom)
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

	_make_section_hdr(pg, "ДИСПЛЕЙ И ПРОИЗВОДИТЕЛЬНОСТЬ", 3)

	var res_labels := []; for r in SettingsManager.RESOLUTION_OPTIONS: res_labels.append(String(r[1]))
	opt_res = _make_opt_row(pg, "Разрешение (в окне):", res_labels)
	opt_res.item_selected.connect(func(i: int): game.settings.resolution = String(SettingsManager.RESOLUTION_OPTIONS[i][0]); game.settings.save_settings(); game.apply_all_graphics(false))

	opt_winmode = _make_opt_row(pg, "Режим экрана:", ["Оконный", "Развёрнутое окно", "Без рамок", "Полный экран"])
	opt_winmode.item_selected.connect(func(i: int):
		var modes := ["windowed", "maximized", "borderless", "fullscreen"]
		game.settings.window_mode = modes[clampi(i, 0, 3)]
		game.settings.save_settings(); game.apply_all_graphics(false)
	)

	var fps_labels := []
	for f in SettingsManager.FPS_OPTIONS:
		fps_labels.append("Без лимита" if f == 0 else "%d FPS" % f)
	opt_fps = _make_opt_row(pg, "Лимит FPS:", fps_labels)
	opt_fps.item_selected.connect(func(i: int): game.settings.fps_limit = int(SettingsManager.FPS_OPTIONS[i]); game.settings.save_settings(); game.apply_all_graphics(false))

	lbl_gfx_status = Label.new(); lbl_gfx_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_gfx_status.add_theme_font_size_override("font_size", 10); lbl_gfx_status.add_theme_color_override("font_color", COL_DIM_TXT)
	pg.add_child(lbl_gfx_status)


func _make_opt_row(parent: VBoxContainer, txt: String, items: Array) -> OptionButton:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	var l := Label.new(); l.text = txt; l.custom_minimum_size = Vector2(210, 0)
	l.add_theme_font_size_override("font_size", 11); l.add_theme_color_override("font_color", COL_STEEL_TXT)
	var ob := OptionButton.new(); ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size = Vector2(0, 26)
	ob.add_theme_font_size_override("font_size", 11)
	_style_btn(ob, style_btn_norm, style_btn_hov, style_btn_press)
	var pop := ob.get_popup()
	if pop != null:
		pop.add_theme_stylebox_override("panel", make_box(Color(0.032, 0.038, 0.048, 0.98), Color(0.86, 0.62, 0.19, 0.72), 0, 4, 1))
		pop.add_theme_stylebox_override("hover", make_box(Color(0.14, 0.115, 0.065, 1.0), Color(0.90, 0.65, 0.19, 0.95), 0, 4, 1))
	for it in items: ob.add_item(String(it))
	hb.add_child(l); hb.add_child(ob); parent.add_child(hb)
	return ob


func _build_tab_audio(game, parent: MarginContainer) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 11); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["audio"] = pg

	_make_section_hdr(pg, "МИКШЕР ГРОМКОСТИ  //  5 НЕЗАВИСИМЫХ ШИН", 0)

	audio_sliders.clear(); audio_labels.clear()
	for ad in [
		["master",  "Общая громкость (Master):"],
		["engine",  "Двигатель / форсаж / шасси:"],
		["weapons", "Оружие / пушка / ракеты:"],
		["env",     "ПВО / взрывы / среда:"],
		["ui",      "СПО / захват / интерфейс:"],
	]:
		var k := String(ad[0])
		var pair := _make_slider_row(pg, String(ad[1]), 0.0, 1.0, 0.02)
		var sl: HSlider = pair[0]; var lv: Label = pair[1]
		sl.value_changed.connect(func(v: float):
			match k:
				"master": game.settings.vol_master = v
				"engine": game.settings.vol_engine = v
				"weapons": game.settings.vol_weapons = v
				"env": game.settings.vol_env = v
				"ui": game.settings.vol_ui = v
			lv.text = "ВЫКЛ" if v <= 0.005 else "%d%%" % int(round(v * 100.0))
			game.settings.apply_audio()
			game.settings.save_settings()
		)
		audio_sliders[k] = sl; audio_labels[k] = lv

	_make_section_hdr(pg, "ПРОВЕРКА КАНАЛОВ", 4)
	var test_row := HBoxContainer.new(); test_row.add_theme_constant_override("separation", 6); pg.add_child(test_row)
	for td in [
		["ТЕСТ ПУШКИ", "cannon", SettingsManager.BUS_WEAPONS],
		["ТЕСТ ВЗРЫВА", "explosion", SettingsManager.BUS_ENV],
		["ТЕСТ СПО / UI", "lock_tone", SettingsManager.BUS_UI],
	]:
		var tb := Button.new(); tb.text = "▸ " + String(td[0]); tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 32); tb.add_theme_font_size_override("font_size", 10)
		_style_btn(tb, style_btn_norm, style_btn_hov, style_btn_press)
		var sn := String(td[1]); var bn := String(td[2])
		tb.pressed.connect(func(): game._play_sfx_bus(sn, -8.0, bn))
		test_row.add_child(tb)


func _build_tab_online(game, parent: MarginContainer, start_sb: StyleBoxFlat, start_hov: StyleBoxFlat, start_press: StyleBoxFlat, green_sb: StyleBoxFlat, green_hov: StyleBoxFlat, danger_sb: StyleBoxFlat, danger_hov: StyleBoxFlat) -> void:
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 8); pg.visible = false
	parent.add_child(pg); game.menu_tab_pages["online"] = pg

	_make_section_hdr(pg, "СЕТЕВАЯ ИГРА  //  LAN / RADMIN / ИНТЕРНЕТ", 0)

	var ib := PanelContainer.new()
	var isb := make_box(Color(0.022, 0.026, 0.034, 0.94), Color(0.26, 0.31, 0.37, 0.65), 0, 10, 1)
	isb.border_width_left = 3
	ib.add_theme_stylebox_override("panel", isb)
	game.lbl_net_ip_info = Label.new(); game.lbl_net_ip_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_net_ip_info.add_theme_font_size_override("font_size", 10)
	game.lbl_net_ip_info.add_theme_color_override("font_color", COL_STEEL_TXT)
	game.lbl_net_ip_info.text = game._format_ip_summary()
	ib.add_child(game.lbl_net_ip_info); pg.add_child(ib)

	var ip_row := HBoxContainer.new(); ip_row.add_theme_constant_override("separation", 6)
	var li := Label.new(); li.text = "IP:"; li.custom_minimum_size = Vector2(24, 0)
	li.add_theme_font_size_override("font_size", 11); li.add_theme_color_override("font_color", COL_AMBER)
	game.net_ip_input = LineEdit.new(); game.net_ip_input.text = game.settings.net_last_ip
	game.net_ip_input.placeholder_text = "IP хоста (LAN / Radmin / внешний)"
	game.net_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.net_ip_input.add_theme_stylebox_override("normal", style_input)
	game.net_ip_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_ip_input.add_theme_font_size_override("font_size", 11)
	var lp := Label.new(); lp.text = "ПОРТ:"
	lp.add_theme_font_size_override("font_size", 10); lp.add_theme_color_override("font_color", COL_MUTED_TXT)
	game.net_port_input = LineEdit.new(); game.net_port_input.text = str(game.settings.net_last_port)
	game.net_port_input.custom_minimum_size = Vector2(68, 0)
	game.net_port_input.add_theme_stylebox_override("normal", style_input)
	game.net_port_input.add_theme_stylebox_override("focus", style_input_focus)
	game.net_port_input.add_theme_font_size_override("font_size", 11)
	game.btn_net_copy_ip = Button.new(); game.btn_net_copy_ip.text = "КОПИР. IP"
	game.btn_net_copy_ip.custom_minimum_size = Vector2(88, 30); game.btn_net_copy_ip.add_theme_font_size_override("font_size", 10)
	_style_btn(game.btn_net_copy_ip, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_net_copy_ip.pressed.connect(game._copy_host_ip_to_clipboard)
	ip_row.add_child(li); ip_row.add_child(game.net_ip_input); ip_row.add_child(lp); ip_row.add_child(game.net_port_input); ip_row.add_child(game.btn_net_copy_ip)
	pg.add_child(ip_row)

	game.btn_net_mode_toggle = Button.new()
	game.btn_net_mode_toggle.text = "РЕЖИМ БОЯ: 6 × 6  (С БОТАМИ И ПВО)"
	game.btn_net_mode_toggle.custom_minimum_size = Vector2(0, 34); game.btn_net_mode_toggle.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_net_mode_toggle, style_card_norm, style_card_hov, style_card_press)
	game.btn_net_mode_toggle.pressed.connect(game._toggle_net_duel_mode)
	pg.add_child(game.btn_net_mode_toggle)

	game.btn_net_host = Button.new(); game.btn_net_host.text = "СОЗДАТЬ ЛОББИ  //  ХОСТ (ВКС РФ)"
	game.btn_net_host.custom_minimum_size = Vector2(0, 40); game.btn_net_host.add_theme_font_size_override("font_size", 12)
	_style_btn(game.btn_net_host, start_sb, start_hov, start_press, Color(0.99, 0.97, 0.94))
	game.btn_net_host.pressed.connect(game._host_online_lobby); pg.add_child(game.btn_net_host)

	game.btn_net_join = Button.new(); game.btn_net_join.text = "ПОДКЛЮЧИТЬСЯ К ДРУГУ  //  USAF"
	game.btn_net_join.custom_minimum_size = Vector2(0, 38); game.btn_net_join.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_net_join, style_btn_norm, style_btn_hov, style_btn_press)
	game.btn_net_join.pressed.connect(game._join_online_lobby); pg.add_child(game.btn_net_join)

	game.btn_net_start = Button.new(); game.btn_net_start.text = "ЗАПУСТИТЬ ОНЛАЙН-БОЙ  (2/2)"
	game.btn_net_start.custom_minimum_size = Vector2(0, 42); game.btn_net_start.add_theme_font_size_override("font_size", 12)
	_style_btn(game.btn_net_start, green_sb, green_hov, green_hov, Color(0.92, 0.98, 0.93))
	game.btn_net_start.visible = false; game.btn_net_start.pressed.connect(game._start_online_match_host); pg.add_child(game.btn_net_start)

	game.btn_net_leave = Button.new(); game.btn_net_leave.text = "✕ ВЫЙТИ ИЗ ЛОББИ"
	game.btn_net_leave.custom_minimum_size = Vector2(0, 34); game.btn_net_leave.add_theme_font_size_override("font_size", 11)
	_style_btn(game.btn_net_leave, danger_sb, danger_hov, danger_hov, Color(0.96, 0.80, 0.78))
	game.btn_net_leave.visible = false; game.btn_net_leave.pressed.connect(game._leave_online_lobby); pg.add_child(game.btn_net_leave)

	var sb := PanelContainer.new()
	var ssb := make_box(Color(0.022, 0.026, 0.034, 0.95), Color(0.86, 0.62, 0.19, 0.58), 0, 10, 1)
	ssb.border_width_left = 3
	sb.add_theme_stylebox_override("panel", ssb)
	game.lbl_net_status = Label.new(); game.lbl_net_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.lbl_net_status.add_theme_font_size_override("font_size", 11)
	game.lbl_net_status.add_theme_color_override("font_color", Color(0.46, 0.92, 0.62))
	sb.add_child(game.lbl_net_status); pg.add_child(sb)


func _build_tab_guide(game, parent: MarginContainer) -> void:
	var sc := ScrollContainer.new(); sc.visible = false
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc); game.menu_tab_pages["guide"] = sc
	var pg := VBoxContainer.new(); pg.add_theme_constant_override("separation", 8)
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(pg)
	_make_section_hdr(pg, "РУКОВОДСТВО ПИЛОТА  //  КОБРА И ТАКТИКА", 0)
	var gbox := PanelContainer.new()
	var gsb := make_box(Color(0.022, 0.026, 0.034, 0.94), Color(0.24, 0.28, 0.34, 0.60), 0, 10, 1)
	gsb.border_width_left = 2
	gbox.add_theme_stylebox_override("panel", gsb)
	lbl_ctrl_guide = Label.new(); lbl_ctrl_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_ctrl_guide.add_theme_font_size_override("font_size", 11)
	lbl_ctrl_guide.add_theme_color_override("font_color", COL_STEEL_TXT)
	gbox.add_child(lbl_ctrl_guide); pg.add_child(gbox)


func _refresh_guide_text(game) -> void:
	if lbl_ctrl_guide == null: return
	var s: SettingsManager = game.settings
	lbl_ctrl_guide.text = (
		"// ТЕКУЩИЕ КЛАВИШИ (меняются во вкладке КЛАВИШИ):\n"
		+ "• [%s / %s] — тангаж (нос ↓ / ↑) · [%s / %s] — крен · [%s / %s] — рыскание\n" % [
			s.get_primary_key_name("pitch_down"), s.get_primary_key_name("pitch_up"),
			s.get_primary_key_name("roll_left"), s.get_primary_key_name("roll_right"),
			s.get_primary_key_name("yaw_left"), s.get_primary_key_name("yaw_right")]
		+ "• [%s / %s] — плавный РУД · [%s] — форсаж · [%s] — возд. тормоз\n" % [
			s.get_primary_key_name("throttle_up"), s.get_primary_key_name("throttle_down"),
			s.get_primary_key_name("afterburner"), s.get_primary_key_name("airbrake")]
		+ "• [%s] — КОБРА ПУГАЧЁВА (Су-35С, Су-57, Су-27СМ, МиГ-29СМТ, F-22A, F-15EX)\n" % s.get_primary_key_name("cobra")
		+ "• [%s] — пушка · [%s] — ракета В-В · [%s] — бомба В-З · [%s] — захват · [%s] / [1..5] — слоты\n" % [
			s.get_primary_key_name("fire_gun"), s.get_primary_key_name("fire_aam"),
			s.get_primary_key_name("fire_agm"), s.get_primary_key_name("lock_target"),
			s.get_primary_key_name("switch_weapon")]
		+ "• [%s] — ловушки (ЛТЦ + ДО) · [%s] — борт пуска (Л/П) · [%s] — авто-триммер\n" % [
			s.get_primary_key_name("countermeasures"), s.get_primary_key_name("salvo_side"),
			s.get_primary_key_name("trim_toggle")]
		+ "• [%s] — смена камеры (5 видов: 3-е лицо, Кокпит, Нос, Орбита, Фокус цели)\n" % s.get_primary_key_name("camera_switch")
		+ "• [%s] — шасси · [%s] — изм. крыло (F-14D) · [%s] — ILS · [%s] — катапульта · [%s] — рестарт\n\n" % [
			s.get_primary_key_name("gear_toggle"), s.get_primary_key_name("wing_sweep"),
			s.get_primary_key_name("autoland"), s.get_primary_key_name("eject"), s.get_primary_key_name("quick_restart")]
		+ "// РУЧНАЯ КОБРА ПУГАЧЁВА:\n"
		+ "1. Снизьте скорость ниже M1.15 (оптимально 550–950 км/ч) на высоте > 200 м.\n"
		+ "2. Нажмите [%s] — отключение ограничителя УА ЭДСУ (индикатор УА // ОТКЛ, янтарный HUD).\n" % s.get_primary_key_name("cobra")
		+ "3. Тяните ручку [%s] на себя: корпус закидывается на 90°–112° AoA с аэродинамической тряской и жёстким торможением.\n" % s.get_primary_key_name("pitch_up")
		+ "4. Держите крен педалями/элеронами, затем отдайте ручку [%s] от себя + форсаж для вывода.\n\n" % s.get_primary_key_name("pitch_down")
		+ "// ПОВРЕЖДЕНИЯ, ПОДВЕСКИ И ПВО (ТВД ИРАН 84×84 КМ):\n"
		+ "• Каждая ракета/бомба влияет на массу, инерцию и баланс крыла (шкала Л—П слева внизу).\n"
		+ "• Сверхмалый полёт (< 200 м AGL) и плотная городская застройка срывают сопровождение РЛС и ЗРК.\n"
		+ "• Против ракет АРГСН/ЗУР: отворот 90° (нотчинг) + ДО + снижение ниже 200 м. Против ИК: сброс форсажа + ЛТЦ.\n"
		+ "• Локальные попадания жгут конкретный узел, нарушают аэродинамику и могут оторвать крыло или хвост. Посадка на ВПП полностью ремонтирует борт и пополняет БК."
	)


func switch_tab(game, tab_key: String) -> void:
	cancel_rebind(game)
	game.active_menu_tab = tab_key
	if left_panel_ref != null:
		left_panel_ref.offset_right = 420 if tab_key == "hangar" else 548
	for k in game.menu_tab_pages.keys():
		(game.menu_tab_pages[k] as Control).visible = (String(k) == tab_key)
	for k in game.menu_tab_btns.keys():
		var is_act := (String(k) == tab_key)
		var tb := game.menu_tab_btns[k] as Button
		tb.add_theme_stylebox_override("normal", style_tab_act if is_act else style_tab_norm)
		tb.add_theme_stylebox_override("hover", style_tab_act if is_act else style_tab_hov)
		tb.add_theme_color_override("font_color", Color(0.99, 0.86, 0.50) if is_act else Color(0.76, 0.80, 0.86))


func sync_settings_widgets(game) -> void:
	var s: SettingsManager = game.settings
	refresh_key_buttons(game)

	for mk in flight_mode_btns.keys():
		_set_card_selected(flight_mode_btns[mk] as Button, String(mk) == s.control_mode)
	for dk in diff_btns.keys():
		_set_card_selected(diff_btns[dk] as Button, String(dk) == s.difficulty)
	if lbl_diff_desc != null:
		match s.difficulty:
			"easy":
				lbl_diff_desc.text = "Лёгкая: мягкое ПВО и боты, усиленные ЛТЦ, −38% урона по игроку, мягкое сваливание."
			"hardcore":
				lbl_diff_desc.text = "Реалистичная (Хардкор): точные расчёты ПВО, агрессивные асы, опасные ракеты, +40% урона, жёсткое сваливание."
			_:
				lbl_diff_desc.text = "Средняя: сбалансированное ПВО, активные воздушные бои 6×6, честная физика ракет и сваливания."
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
	for wk in weather_btns.keys():
		_set_card_selected(weather_btns[wk] as Button, String(wk) == s.weather)
	for hwk in hangar_weather_btns.keys():
		_set_card_selected(hangar_weather_btns[hwk] as Button, String(hwk) == s.weather)
	opt_shadows.select(clampi(s.shadow_quality, 0, 4))
	if opt_water != null:
		opt_water.select(clampi(s.water_quality, 0, 3))
	opt_terrain.select(clampi(s.terrain_detail, 0, 2))
	if opt_aniso != null:
		opt_aniso.select(clampi(s.anisotropy, 0, 4))
	if opt_aa != null:
		for ai in range(SettingsManager.AA_OPTIONS.size()):
			if String(SettingsManager.AA_OPTIONS[ai][0]) == s.aa_mode:
				opt_aa.select(ai); break
	if opt_tonemap != null:
		for ti in range(SettingsManager.TONEMAP_OPTIONS.size()):
			if String(SettingsManager.TONEMAP_OPTIONS[ti][0]) == s.tonemap_mode:
				opt_tonemap.select(ti); break
	sl_draw_dist.set_value_no_signal(s.draw_distance); lv_draw_dist.text = "%d км" % int(s.draw_distance / 1000.0)
	if sl_render_scale != null:
		sl_render_scale.set_value_no_signal(s.render_scale); lv_render_scale.text = "%d%%" % int(round(s.render_scale * 100.0))
	if sl_fsr_sharp != null:
		sl_fsr_sharp.set_value_no_signal(s.fsr_sharpness); lv_fsr_sharp.text = "%.2f" % s.fsr_sharpness
	if sl_exposure != null:
		sl_exposure.set_value_no_signal(s.exposure_bias); lv_exposure.text = "%.2f×" % s.exposure_bias
	if sl_contrast != null:
		sl_contrast.set_value_no_signal(s.contrast_val); lv_contrast.text = "%.2f" % s.contrast_val
	if sl_saturation != null:
		sl_saturation.set_value_no_signal(s.saturation_val); lv_saturation.text = "%.2f" % s.saturation_val
	if chk_ray_tracing != null:
		chk_ray_tracing.set_pressed_no_signal(s.ray_tracing_enabled)
	if chk_frustum_cull != null:
		chk_frustum_cull.set_pressed_no_signal(s.frustum_culling_enabled)
	if chk_deband != null:
		chk_deband.set_pressed_no_signal(s.debanding_enabled)
	chk_fog.set_pressed_no_signal(s.fog_enabled)
	chk_bloom.set_pressed_no_signal(s.bloom_enabled)
	chk_ssao.set_pressed_no_signal(s.ssao_enabled)
	chk_ssil.set_pressed_no_signal(s.ssil_enabled)
	chk_ssr.set_pressed_no_signal(s.ssr_enabled)
	chk_volfog.set_pressed_no_signal(s.volumetric_fog)
	if lbl_sysreq != null:
		lbl_sysreq.text = s.get_sysreq_text()
	for ri in range(SettingsManager.RESOLUTION_OPTIONS.size()):
		if String(SettingsManager.RESOLUTION_OPTIONS[ri][0]) == s.resolution:
			opt_res.select(ri); break
	var wm_idx := ["windowed", "maximized", "borderless", "fullscreen"].find(s.window_mode)
	opt_winmode.select(maxi(0, wm_idx))
	var fi := SettingsManager.FPS_OPTIONS.find(s.fps_limit)
	opt_fps.select(maxi(0, fi))
	chk_vsync.set_pressed_no_signal(s.vsync_enabled)
	var fs_txt: String = game.frustum_streamer.format_status() if game.frustum_streamer != null else ""
	lbl_gfx_status.text = fs_txt + "\nКонфиг 2.0: user://settings_v2.cfg"

	var vols := {"master": s.vol_master, "engine": s.vol_engine, "weapons": s.vol_weapons, "env": s.vol_env, "ui": s.vol_ui}
	for k in vols.keys():
		var v: float = vols[k]
		(audio_sliders[k] as HSlider).set_value_no_signal(v)
		(audio_labels[k] as Label).text = "ВЫКЛ" if v <= 0.005 else "%d%%" % int(round(v * 100.0))


func show_brand_splash(game, duration: float = 4.2) -> void:
	# Animated 3D In-Engine Launch Intro (live low-angle airbase dolly + letterbox bars + typography)
	if splash_overlay != null and is_instance_valid(splash_overlay):
		splash_overlay.queue_free()
	var root_sp := Control.new()
	root_sp.name = "AnimatedLaunchIntro"
	root_sp.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_sp.mouse_filter = Control.MOUSE_FILTER_STOP
	root_sp.z_index = 100

	intro_fade_rect = ColorRect.new()
	intro_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_fade_rect.color = Color(0.018, 0.022, 0.028, 1.0)
	intro_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_sp.add_child(intro_fade_rect)

	intro_top_bar = ColorRect.new()
	intro_top_bar.anchor_left = 0.0; intro_top_bar.anchor_right = 1.0; intro_top_bar.anchor_top = 0.0; intro_top_bar.anchor_bottom = 0.0
	intro_top_bar.offset_bottom = 78
	intro_top_bar.color = Color(0.018, 0.022, 0.028, 0.97)
	root_sp.add_child(intro_top_bar)

	intro_bot_bar = ColorRect.new()
	intro_bot_bar.anchor_left = 0.0; intro_bot_bar.anchor_right = 1.0; intro_bot_bar.anchor_top = 1.0; intro_bot_bar.anchor_bottom = 1.0
	intro_bot_bar.offset_top = -78
	intro_bot_bar.color = Color(0.018, 0.022, 0.028, 0.97)
	root_sp.add_child(intro_bot_bar)

	var tbox := Control.new()
	tbox.anchor_left = 0.0; tbox.anchor_right = 0.0; tbox.anchor_top = 1.0; tbox.anchor_bottom = 1.0
	tbox.offset_left = 64; tbox.offset_right = 860; tbox.offset_top = -238; tbox.offset_bottom = -96
	root_sp.add_child(tbox)
	intro_title_box = tbox

	var plate_bg := ColorRect.new()
	plate_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate_bg.color = Color(0.026, 0.032, 0.040, 0.72)
	tbox.add_child(plate_bg)

	var left_bar := ColorRect.new()
	left_bar.anchor_top = 0.0; left_bar.anchor_bottom = 1.0; left_bar.offset_right = 4
	left_bar.color = COL_AMBER
	tbox.add_child(left_bar)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 24; vb.offset_top = 14; vb.offset_right = -18; vb.offset_bottom = -12
	vb.add_theme_constant_override("separation", 4)
	tbox.add_child(vb)

	var l_kicker := Label.new()
	l_kicker.text = "V1PER-MODS  //  EDITION 2.0  ·  GODOT 4.7 VULKAN FORWARD+"
	l_kicker.add_theme_font_size_override("font_size", 11)
	l_kicker.add_theme_color_override("font_color", COL_AMBER)
	vb.add_child(l_kicker)

	var l_title := Label.new()
	l_title.text = "SKY STRIKE 3D"
	l_title.add_theme_font_size_override("font_size", 48)
	l_title.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	vb.add_child(l_title)

	intro_accent_line = ColorRect.new()
	intro_accent_line.custom_minimum_size = Vector2(0, 2)
	intro_accent_line.color = COL_AMBER
	vb.add_child(intro_accent_line)

	var l_sub := Label.new()
	l_sub.text = "ТВД ИРАН 84×84 КМ  ·  12 БОРТОВ 1:1  ·  16 ЗРК / ЗСУ  ·  6-DOF"
	l_sub.add_theme_font_size_override("font_size", 12)
	l_sub.add_theme_color_override("font_color", Color(0.76, 0.81, 0.86, 0.92))
	vb.add_child(l_sub)

	var l_skip := Label.new()
	l_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l_skip.offset_left = -420; l_skip.offset_right = -42; l_skip.offset_top = -48; l_skip.offset_bottom = -22
	l_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_skip.text = "[ НАЖМИТЕ ЛЮБУЮ КЛАВИШУ ДЛЯ ПРОПУСКА ]"
	l_skip.add_theme_font_size_override("font_size", 11)
	l_skip.add_theme_color_override("font_color", Color(0.72, 0.76, 0.80, 0.78))
	root_sp.add_child(l_skip)

	game.ui_layer.add_child(root_sp)
	if game.menu_panel != null:
		game.menu_panel.modulate.a = 0.0
	splash_overlay = root_sp
	splash_duration = maxf(1.2, duration)
	splash_timer = splash_duration
	game.intro_active = true
	game.intro_elapsed = 0.0


func step_brand_splash(dt: float, game = null) -> void:
	if splash_overlay == null or not is_instance_valid(splash_overlay):
		splash_overlay = null
		if game != null and game.menu_panel != null and game.menu_panel.modulate.a < 0.999:
			game.menu_panel.modulate.a = minf(1.0, game.menu_panel.modulate.a + dt * 2.8)
		return
	splash_timer -= dt
	var elapsed := splash_duration - splash_timer
	var t_norm := clampf(elapsed / splash_duration, 0.0, 1.0)
	if game != null:
		game.intro_elapsed = elapsed

	if intro_fade_rect != null:
		intro_fade_rect.color.a = 1.0 - clampf(elapsed / 0.75, 0.0, 1.0)

	if intro_title_box != null:
		var in_a := clampf((elapsed - 0.35) / 0.65, 0.0, 1.0)
		var out_a := clampf(splash_timer / 0.75, 0.0, 1.0)
		var slide := (1.0 - pow(1.0 - in_a, 3.0))
		intro_title_box.modulate.a = minf(in_a, out_a)
		intro_title_box.offset_left = lerpf(28.0, 64.0, slide)
		intro_title_box.offset_right = intro_title_box.offset_left + 796.0

	var bar_h := 78.0 * clampf(splash_timer / 0.85, 0.0, 1.0)
	if intro_top_bar != null:
		intro_top_bar.offset_bottom = bar_h
	if intro_bot_bar != null:
		intro_bot_bar.offset_top = -bar_h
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
