class_name SettingsManager
extends RefCounted

# ============================================================================
# Persistent Settings, Full Keyboard Rebinding & Audio Mixer Manager
# Saves immediately to user://settings.cfg, configures Godot InputMap & AudioServer
# ============================================================================

const CONFIG_PATH := "user://settings_v2.cfg"

# Ordered list of all rebindable actions: [action, russian_label, category, default_primary, default_secondary]
const ACTION_DEFS := [
	# ПОЛЁТ
	["pitch_up",        "Тангаж вверх (нос ↑)",          "ПОЛЁТ",            KEY_S,      KEY_DOWN],
	["pitch_down",      "Тангаж вниз (нос ↓)",           "ПОЛЁТ",            KEY_W,      KEY_UP],
	["roll_left",       "Крен влево",                    "ПОЛЁТ",            KEY_A,      KEY_LEFT],
	["roll_right",      "Крен вправо",                   "ПОЛЁТ",            KEY_D,      KEY_RIGHT],
	["yaw_left",        "Рыскание влево",                "ПОЛЁТ",            KEY_Q,      KEY_NONE],
	["yaw_right",       "Рыскание вправо",               "ПОЛЁТ",            KEY_E,      KEY_NONE],
	# ТЯГА И МАНЁВРЫ
	["throttle_up",     "Тяга вверх (РУД +)",            "ТЯГА И МАНЁВРЫ",   KEY_SHIFT,  KEY_EQUAL],
	["throttle_down",   "Тяга вниз (РУД −)",             "ТЯГА И МАНЁВРЫ",   KEY_CTRL,   KEY_MINUS],
	["afterburner",     "Форсаж (вкл/выкл)",             "ТЯГА И МАНЁВРЫ",   KEY_R,      KEY_NONE],
	["airbrake",        "Воздушный тормоз",              "ТЯГА И МАНЁВРЫ",   KEY_B,      KEY_NONE],
	["cobra",           "Режим сверхманёвренности (Кобра)", "ТЯГА И МАНЁВРЫ", KEY_Z,      KEY_NONE],
	["gear_toggle",     "Шасси (выпуск / уборка)",       "ТЯГА И МАНЁВРЫ",   KEY_G,      KEY_NONE],
	["wing_sweep",      "Стреловидность крыла",          "ТЯГА И МАНЁВРЫ",   KEY_N,      KEY_NONE],
	["autoland",        "Автопосадка ILS",               "ТЯГА И МАНЁВРЫ",   KEY_L,      KEY_NONE],
	["trim_toggle",     "Авто-триммер асимметрии",       "ТЯГА И МАНЁВРЫ",   KEY_J,      KEY_NONE],
	# ВООРУЖЕНИЕ
	["fire_gun",        "Огонь из пушки",                "ВООРУЖЕНИЕ",       KEY_SPACE,  KEY_NONE],
	["fire_aam",        "Пуск ракеты В-В (ИК / АРГСН)",  "ВООРУЖЕНИЕ",       KEY_F,      KEY_NONE],
	["fire_agm",        "Сброс / пуск В-З (КАБ / ФАБ)",  "ВООРУЖЕНИЕ",       KEY_H,      KEY_NONE],
	["lock_target",     "Захват / смена цели",           "ВООРУЖЕНИЕ",       KEY_T,      KEY_NONE],
	["switch_weapon",   "Переключить оружие (1–5)",      "ВООРУЖЕНИЕ",       KEY_TAB,    KEY_NONE],
	["countermeasures", "Ловушки (ЛТЦ + ДО)",            "ВООРУЖЕНИЕ",       KEY_X,      KEY_NONE],
	["salvo_side",      "Борт пуска (авто / Л / П)",     "ВООРУЖЕНИЕ",       KEY_U,      KEY_NONE],
	# КАМЕРА
	["camera_switch",   "Смена камеры (5 режимов)",      "КАМЕРА",           KEY_V,      KEY_NONE],
	["camera_freelook", "Свободный обзор (удерж.)",      "КАМЕРА",           KEY_C,      KEY_NONE],
	["camera_zoom",     "Зум / фокус на цели",           "КАМЕРА",           KEY_ALT,    KEY_NONE],
	# СИСТЕМА
	["switch_role",     "Смена борта / пульт ПВО",       "СИСТЕМА",          KEY_Y,      KEY_NONE],
	["eject",           "Катапультирование (пилот)",     "СИСТЕМА",          KEY_K,      KEY_NONE],
	["pause",           "Пауза / главное меню",          "СИСТЕМА",          KEY_ESCAPE, KEY_P],
	["quick_restart",   "Быстрый рестарт вылета",        "СИСТЕМА",          KEY_F5,     KEY_NONE],
]

const RESOLUTION_OPTIONS := [
	["native",    "Родное монитора"],
	["640x360",   "640 × 360 (nHD · пиксели)"],
	["854x480",   "854 × 480 (FWVGA)"],
	["960x540",   "960 × 540 (qHD)"],
	["1280x720",  "1280 × 720 (HD)"],
	["1366x768",  "1366 × 768 (WXGA)"],
	["1600x900",  "1600 × 900 (HD+)"],
	["1920x1080", "1920 × 1080 (Full HD)"],
	["2560x1440", "2560 × 1440 (2K QHD)"],
	["3840x2160", "3840 × 2160 (4K UHD)"],
]

const PIXEL_SCALE_OPTIONS := [
	["auto",        "Авто (по режиму AA / FSR 2.2)"],
	["fsr1",        "AMD FSR 1.0 (чёткий апскейл)"],
	["bilinear",    "Билинейное (мягкое)"],
	["pixel_crisp", "Реальные пиксели (Nearest · 1:1)"],
]

const FPS_OPTIONS := [0, 60, 90, 120, 144, 240]

const BUS_ENGINE := "Engine"
const BUS_WEAPONS := "Weapons"
const BUS_ENV := "Environment"
const BUS_UI := "UI"

# Stored keybindings: action -> [primary_keycode: int, secondary_keycode: int]
var bindings: Dictionary = {}

# Flight control settings (keyboard-first!)
var control_mode: String = "kb_assisted" # kb_assisted | kb_full | mouse_kb
var invert_pitch: bool = false
var pitch_sens: float = 1.0
var roll_sens: float = 1.0
var yaw_sens: float = 1.0
var input_smoothing: float = 0.42        # 0.05 (instant) .. 0.90 (very smooth)
var stabilize_assist: float = 0.65       # 0.0 (off) .. 1.0 (strong auto-damp/level)
var mouse_sens: float = 0.88             # strong, effortless mouse pull with silky smoothing
var mouse_smoothing: float = 0.42        # 0.10 (crisp) .. 0.90 (ultra-smooth cinematic aim)
var auto_trim: bool = false              # false by default so asymmetric missile pull is strongly felt!
var mouse_fire_enabled: bool = true      # LMB/RMB still allowed as optional helpers
var difficulty: String = "medium"        # easy | medium | hardcore

# Graphics 2.0 settings (Godot 4.7.2 — War Thunder serious military baseline!)
var quality_preset: String = "high"      # ulq | low | medium | high | movie
var shadow_quality: int = 3              # 0=off, 1=1024, 2=2048, 3=4096, 4=8192
var terrain_detail: int = 2              # 0=low(96), 1=med(136), 2=high(172)
var water_quality: int = 3               # 0=simple, 1=std, 2=high(3D+shore), 3=movie
var draw_distance: float = 72000.0       # 28000..96000 (vast 84x84 km desert)
var render_scale: float = 1.0            # 0.50 .. 1.00
var aa_mode: String = "msaa2_taa"        # off | fxaa | taa | fsr2_native | fsr2_quality | fsr2_balanced | fsr2_perf | msaa2 | msaa2_taa | msaa4_taa
var fsr_sharpness: float = 0.85          # 0.0 (sharpest, strong RCAS) .. 2.0 (softest, zero ringing)
var anisotropy: int = 4                  # 0=1x, 1=2x, 2=4x, 3=8x, 4=16x
var tonemap_mode: String = "agx"         # agx | aces | linear
var exposure_bias: float = 1.0           # 0.75 .. 1.35
var contrast_val: float = 1.08           # 0.90 .. 1.30
var saturation_val: float = 1.04         # 0.75 .. 1.35 (adult serious palette!)
var debanding_enabled: bool = true
var fog_enabled: bool = true
var bloom_enabled: bool = true
var ssao_enabled: bool = true
var ssil_enabled: bool = false
var ssr_enabled: bool = true
var volumetric_fog: bool = false
var ray_tracing_enabled: bool = false    # Real-time SDFGI + RT Reflections (Vulkan Forward+)
var frustum_culling_enabled: bool = true # Stream world, clouds & lights only in camera FOV!
var msaa_level: int = 0                  # Legacy alias kept synced with aa_mode
var resolution: String = "native"
var pixel_scale_mode: String = "auto"      # auto | fsr1 | bilinear | pixel_crisp
var window_mode: String = "maximized"      # windowed | maximized | borderless | fullscreen
var last_render_px: Vector2i = Vector2i(1920, 1080)
var last_eff_scale: float = 1.0
var callsign: String = ""                  # Online lobby pilot callsign (persisted!)
var net_score_limit: int = 15              # Online match score limit (10 / 15 / 20 / 30)
var vsync_enabled: bool = true
var fps_limit: int = 0                   # 0 = unlimited
var weather: String = "clear"            # Locked: bright high-noon sunny desert daylight

const AA_OPTIONS := [
	["off",           "Выкл (макс. FPS)"],
	["fxaa",          "FXAA (лёгкое)"],
	["taa",           "TAA + FXAA (убирает мерцание)"],
	["fsr2_native",   "FSR 2.2 — Нативное AA (мягкое)"],
	["fsr2_quality",  "FSR 2.2 — Качество (67% → 100%)"],
	["fsr2_balanced", "FSR 2.2 — Баланс (59% → 100%)"],
	["fsr2_perf",     "FSR 2.2 — Производительность (50% → 100%)"],
	["msaa2",         "2× MSAA + FXAA"],
	["msaa2_taa",     "2× MSAA + TAA + FXAA ★ (гладкий Full HD)"],
	["msaa4_taa",     "4× MSAA + TAA + FXAA (ультра Full HD)"],
]

const TONEMAP_OPTIONS := [
	["agx",    "AgX (Кино · Godot 4.7 ★)"],
	["aces",   "ACES Filmic (Контраст)"],
	["linear", "Линейный (POTATO)"],
]

const SYSTEM_REQUIREMENTS := {
	"ulq": {
		"title": "POTATO",
		"cpu": "2-ядерный x64 (Intel i3 / AMD Athlon / Ryzen 3)",
		"gpu": "NVIDIA GeForce GT 730 / GTX 750 / AMD Radeon R7 250 / RX 550 (1–2 ГБ, Vulkan 1.2)",
		"ram": "4–8 ГБ ОЗУ · 1.2 ГБ диск",
		"notes": "Масштаб 50% (bilinear), без теней/тумана/постобработки, мин. сетка 112×112, 24% зданий, 20 машин, мин. частицы."
	},
	"low": {
		"title": "НИЗКИЕ (1080p · 60+ FPS)",
		"cpu": "Intel i3-8100 / AMD Ryzen 3 2200G",
		"gpu": "NVIDIA GTX 960 / GTX 1050 / AMD RX 560 (2–4 ГБ)",
		"ram": "8 ГБ ОЗУ · 1.2 ГБ диск",
		"notes": "Масштаб 80%, тени 1K, FXAA, стандартная вода, FOV-стриминг 12 км."
	},
	"medium": {
		"title": "СРЕДНИЕ (1080p · 60–100 FPS)",
		"cpu": "Intel i5-9400F / AMD Ryzen 5 2600",
		"gpu": "NVIDIA GTX 1060 6 ГБ / GTX 1660 / AMD RX 580 (6 ГБ)",
		"ram": "8–16 ГБ ОЗУ · 1.2 ГБ SSD",
		"notes": "Нативные 100%, TAA, AgX, тени 2K, 3D-вода с берегом, SSAO + Bloom."
	},
	"high": {
		"title": "ВЫСОКИЕ ★ (1080p/1440p · 60–120+ FPS)",
		"cpu": "Intel i5-10400 / AMD Ryzen 5 3600",
		"gpu": "NVIDIA RTX 2060 / RTX 3060 / AMD RX 6600 XT (6–8 ГБ)",
		"ram": "16 ГБ ОЗУ · 1.2 ГБ SSD",
		"notes": "FSR 2.2 AA, AgX Кино, тени 4K, 16× AF, SSR + SSAO, вода Кино."
	},
	"movie": {
		"title": "КИНО + RT (1080p/1440p · 60+ FPS)",
		"cpu": "Intel i5-12400 / AMD Ryzen 5 5600X",
		"gpu": "NVIDIA RTX 3060 Ti / RTX 4060 / RTX 5060 / AMD RX 7700 XT (8–12 ГБ)",
		"ram": "16–32 ГБ ОЗУ · Vulkan 1.3",
		"notes": "Трассировка SDFGI + RT-отражения, тени 4K (8K вручную), объёмный туман, FSR 2.2 AA."
	},
}

# Audio settings (0.0 .. 1.0 linear)
var vol_master: float = 0.88
var vol_engine: float = 0.78
var vol_weapons: float = 0.85
var vol_env: float = 0.80
var vol_ui: float = 0.82

const UA_LIVERY_JETS := ["f16c", "mirage2000", "gripen"]
var ua_liveries: Dictionary = {
	"f16c": true,
	"mirage2000": true,
	"gripen": true,
	"su27_ua": true,
	"mig29_ua": true,
	"su24m_ua": true,
}

# Last selected hangar choices & online lobby defaults
var last_faction: String = "RU"
var last_aircraft: String = "su35"
var last_role: String = "pilot"
var net_last_ip: String = "127.0.0.1"
var net_last_port: int = 24565


func _init() -> void:
	_load_default_bindings()


func _load_default_bindings() -> void:
	bindings.clear()
	for d in ACTION_DEFS:
		bindings[String(d[0])] = [int(d[3]), int(d[4])]


func setup_audio_buses() -> void:
	for bname in [BUS_ENGINE, BUS_WEAPONS, BUS_ENV, BUS_UI]:
		if AudioServer.get_bus_index(bname) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")


func load_settings(path: String = CONFIG_PATH) -> void:
	setup_audio_buses()
	_load_default_bindings()
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err == OK:
		for d in ACTION_DEFS:
			var act := String(d[0])
			var p_key := int(cfg.get_value("keys_primary", act, int(d[3])))
			var s_key := int(cfg.get_value("keys_secondary", act, int(d[4])))
			bindings[act] = [p_key, s_key]

		control_mode = String(cfg.get_value("flight", "control_mode", control_mode))
		if control_mode not in ["kb_assisted", "kb_full", "mouse_kb"]:
			control_mode = "kb_assisted"
		invert_pitch = bool(cfg.get_value("flight", "invert_pitch", invert_pitch))
		pitch_sens = clampf(float(cfg.get_value("flight", "pitch_sens", pitch_sens)), 0.35, 2.2)
		roll_sens = clampf(float(cfg.get_value("flight", "roll_sens", roll_sens)), 0.35, 2.2)
		yaw_sens = clampf(float(cfg.get_value("flight", "yaw_sens", yaw_sens)), 0.35, 2.2)
		input_smoothing = clampf(float(cfg.get_value("flight", "input_smoothing", input_smoothing)), 0.05, 0.90)
		stabilize_assist = clampf(float(cfg.get_value("flight", "stabilize_assist", stabilize_assist)), 0.0, 1.0)
		mouse_sens = clampf(float(cfg.get_value("flight", "mouse_sens", mouse_sens)), 0.20, 2.0)
		mouse_smoothing = clampf(float(cfg.get_value("flight", "mouse_smoothing", mouse_smoothing)), 0.10, 0.92)
		auto_trim = bool(cfg.get_value("flight", "auto_trim", auto_trim))
		mouse_fire_enabled = bool(cfg.get_value("flight", "mouse_fire_enabled", mouse_fire_enabled))
		difficulty = String(cfg.get_value("gameplay", "difficulty", difficulty))
		if difficulty not in ["easy", "medium", "hardcore"]:
			difficulty = "medium"

		quality_preset = String(cfg.get_value("graphics", "quality_preset", quality_preset))
		if quality_preset == "ultra": quality_preset = "movie"
		elif quality_preset == "potato": quality_preset = "ulq"
		shadow_quality = clampi(int(cfg.get_value("graphics", "shadow_quality", shadow_quality)), 0, 4)
		terrain_detail = clampi(int(cfg.get_value("graphics", "terrain_detail", terrain_detail)), 0, 2)
		water_quality = clampi(int(cfg.get_value("graphics", "water_quality", water_quality)), 0, 3)
		draw_distance = clampf(float(cfg.get_value("graphics", "draw_distance", draw_distance)), 18000.0, 96000.0)
		render_scale = clampf(float(cfg.get_value("graphics", "render_scale", render_scale)), 0.25, 2.0)
		aa_mode = String(cfg.get_value("graphics", "aa_mode", aa_mode))
		fsr_sharpness = clampf(float(cfg.get_value("graphics", "fsr_sharpness", fsr_sharpness)), 0.0, 2.0)
		anisotropy = clampi(int(cfg.get_value("graphics", "anisotropy", anisotropy)), 0, 4)
		tonemap_mode = String(cfg.get_value("graphics", "tonemap_mode", tonemap_mode))
		if tonemap_mode not in ["agx", "aces", "linear"]: tonemap_mode = "agx"
		exposure_bias = clampf(float(cfg.get_value("graphics", "exposure_bias", exposure_bias)), 0.75, 1.35)
		contrast_val = clampf(float(cfg.get_value("graphics", "contrast_val", contrast_val)), 0.90, 1.30)
		saturation_val = clampf(float(cfg.get_value("graphics", "saturation_val", saturation_val)), 0.75, 1.35)
		debanding_enabled = bool(cfg.get_value("graphics", "debanding_enabled", debanding_enabled))
		fog_enabled = bool(cfg.get_value("graphics", "fog_enabled", fog_enabled))
		bloom_enabled = bool(cfg.get_value("graphics", "bloom_enabled", bloom_enabled))
		ssao_enabled = bool(cfg.get_value("graphics", "ssao_enabled", ssao_enabled))
		ssil_enabled = bool(cfg.get_value("graphics", "ssil_enabled", ssil_enabled))
		ssr_enabled = bool(cfg.get_value("graphics", "ssr_enabled", ssr_enabled))
		volumetric_fog = bool(cfg.get_value("graphics", "volumetric_fog", volumetric_fog))
		ray_tracing_enabled = bool(cfg.get_value("graphics", "ray_tracing_enabled", ray_tracing_enabled))
		frustum_culling_enabled = bool(cfg.get_value("graphics", "frustum_culling_enabled", frustum_culling_enabled))
		msaa_level = clampi(int(cfg.get_value("graphics", "msaa_level", msaa_level)), 0, 2)
		resolution = String(cfg.get_value("graphics", "resolution", resolution))
		pixel_scale_mode = String(cfg.get_value("graphics", "pixel_scale_mode", pixel_scale_mode))
		if pixel_scale_mode not in ["auto", "fsr1", "bilinear", "pixel_crisp"]:
			pixel_scale_mode = "auto"
		window_mode = String(cfg.get_value("graphics", "window_mode", window_mode))
		vsync_enabled = bool(cfg.get_value("graphics", "vsync_enabled", vsync_enabled))
		fps_limit = clampi(int(cfg.get_value("graphics", "fps_limit", fps_limit)), 0, 300)
		weather = "clear" # Locked to blazing sunny high-noon desert daylight

		vol_master = clampf(float(cfg.get_value("audio", "master", vol_master)), 0.0, 1.0)
		vol_engine = clampf(float(cfg.get_value("audio", "engine", vol_engine)), 0.0, 1.0)
		vol_weapons = clampf(float(cfg.get_value("audio", "weapons", vol_weapons)), 0.0, 1.0)
		vol_env = clampf(float(cfg.get_value("audio", "env", vol_env)), 0.0, 1.0)
		vol_ui = clampf(float(cfg.get_value("audio", "ui", vol_ui)), 0.0, 1.0)

		last_faction = String(cfg.get_value("hangar", "faction", last_faction))
		if last_faction not in ["RU", "US"]:
			last_faction = "RU"
		last_aircraft = String(cfg.get_value("hangar", "aircraft", last_aircraft))
		last_role = String(cfg.get_value("hangar", "role", last_role))
		if last_role not in ["pilot", "sam", "tank", "infantry"]:
			last_role = "pilot"
		for ujid in UA_LIVERY_JETS:
			ua_liveries[ujid] = bool(cfg.get_value("hangar", "ua_livery_" + ujid, true))
		ua_liveries["su27_ua"] = true
		ua_liveries["mig29_ua"] = true
		ua_liveries["su24m_ua"] = true
		net_last_ip = String(cfg.get_value("online", "last_ip", net_last_ip))
		net_last_port = clampi(int(cfg.get_value("online", "last_port", net_last_port)), 1024, 65535)
		callsign = String(cfg.get_value("online", "callsign", callsign)).strip_edges().left(16)
		net_score_limit = clampi(int(cfg.get_value("online", "score_limit", net_score_limit)), 5, 50)
	if callsign == "":
		var uenv := OS.get_environment("USERNAME").strip_edges().left(12).to_upper()
		callsign = uenv if uenv != "" else "PILOT-01"
	apply_input_map()
	apply_audio()


func save_settings(path: String = CONFIG_PATH) -> int:
	var cfg := ConfigFile.new()
	for d in ACTION_DEFS:
		var act := String(d[0])
		var pair: Array = bindings.get(act, [int(d[3]), int(d[4])])
		cfg.set_value("keys_primary", act, int(pair[0]))
		cfg.set_value("keys_secondary", act, int(pair[1]))

	cfg.set_value("flight", "control_mode", control_mode)
	cfg.set_value("flight", "invert_pitch", invert_pitch)
	cfg.set_value("flight", "pitch_sens", pitch_sens)
	cfg.set_value("flight", "roll_sens", roll_sens)
	cfg.set_value("flight", "yaw_sens", yaw_sens)
	cfg.set_value("flight", "input_smoothing", input_smoothing)
	cfg.set_value("flight", "stabilize_assist", stabilize_assist)
	cfg.set_value("flight", "mouse_sens", mouse_sens)
	cfg.set_value("flight", "mouse_smoothing", mouse_smoothing)
	cfg.set_value("flight", "auto_trim", auto_trim)
	cfg.set_value("flight", "mouse_fire_enabled", mouse_fire_enabled)
	cfg.set_value("gameplay", "difficulty", difficulty)

	cfg.set_value("graphics", "quality_preset", quality_preset)
	cfg.set_value("graphics", "shadow_quality", shadow_quality)
	cfg.set_value("graphics", "terrain_detail", terrain_detail)
	cfg.set_value("graphics", "water_quality", water_quality)
	cfg.set_value("graphics", "draw_distance", draw_distance)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "aa_mode", aa_mode)
	cfg.set_value("graphics", "fsr_sharpness", fsr_sharpness)
	cfg.set_value("graphics", "anisotropy", anisotropy)
	cfg.set_value("graphics", "tonemap_mode", tonemap_mode)
	cfg.set_value("graphics", "exposure_bias", exposure_bias)
	cfg.set_value("graphics", "contrast_val", contrast_val)
	cfg.set_value("graphics", "saturation_val", saturation_val)
	cfg.set_value("graphics", "debanding_enabled", debanding_enabled)
	cfg.set_value("graphics", "fog_enabled", fog_enabled)
	cfg.set_value("graphics", "bloom_enabled", bloom_enabled)
	cfg.set_value("graphics", "ssao_enabled", ssao_enabled)
	cfg.set_value("graphics", "ssil_enabled", ssil_enabled)
	cfg.set_value("graphics", "ssr_enabled", ssr_enabled)
	cfg.set_value("graphics", "volumetric_fog", volumetric_fog)
	cfg.set_value("graphics", "ray_tracing_enabled", ray_tracing_enabled)
	cfg.set_value("graphics", "frustum_culling_enabled", frustum_culling_enabled)
	cfg.set_value("graphics", "msaa_level", msaa_level)
	cfg.set_value("graphics", "resolution", resolution)
	cfg.set_value("graphics", "pixel_scale_mode", pixel_scale_mode)
	cfg.set_value("graphics", "window_mode", window_mode)
	cfg.set_value("graphics", "vsync_enabled", vsync_enabled)
	cfg.set_value("graphics", "fps_limit", fps_limit)
	cfg.set_value("graphics", "weather", weather)

	cfg.set_value("audio", "master", vol_master)
	cfg.set_value("audio", "engine", vol_engine)
	cfg.set_value("audio", "weapons", vol_weapons)
	cfg.set_value("audio", "env", vol_env)
	cfg.set_value("audio", "ui", vol_ui)

	cfg.set_value("hangar", "faction", last_faction)
	cfg.set_value("hangar", "aircraft", last_aircraft)
	cfg.set_value("hangar", "role", last_role)
	for ujid in UA_LIVERY_JETS:
		cfg.set_value("hangar", "ua_livery_" + ujid, bool(ua_liveries.get(ujid, true)))
	cfg.set_value("online", "last_ip", net_last_ip)
	cfg.set_value("online", "last_port", net_last_port)
	cfg.set_value("online", "callsign", callsign)
	cfg.set_value("online", "score_limit", net_score_limit)
	return cfg.save(path)


func apply_input_map() -> void:
	for d in ACTION_DEFS:
		var act := StringName(String(d[0]))
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		InputMap.action_erase_events(act)
		var pair: Array = bindings.get(String(d[0]), [int(d[3]), int(d[4])])
		for k in pair:
			var kc := int(k)
			if kc != KEY_NONE:
				var ev := InputEventKey.new()
				ev.keycode = kc as Key
				ev.physical_keycode = kc as Key
				InputMap.action_add_event(act, ev)


func apply_quality_preset(preset: String) -> void:
	quality_preset = "movie" if preset == "ultra" else ("ulq" if preset == "potato" else preset)
	match quality_preset:
		"ulq":
			shadow_quality = 0; terrain_detail = 0; water_quality = 0
			draw_distance = 24000.0; render_scale = 0.50
			aa_mode = "off"; pixel_scale_mode = "bilinear"
			anisotropy = 0; tonemap_mode = "linear"
			debanding_enabled = false; fog_enabled = false; bloom_enabled = false
			ssao_enabled = false; ssil_enabled = false; ssr_enabled = false
			volumetric_fog = false; ray_tracing_enabled = false; msaa_level = 0
			frustum_culling_enabled = true
		"low":
			shadow_quality = 1; terrain_detail = 0; water_quality = 1
			draw_distance = 45000.0; render_scale = 0.85
			aa_mode = "fxaa"; fsr_sharpness = 0.75; pixel_scale_mode = "auto"
			anisotropy = 2; tonemap_mode = "aces"
			debanding_enabled = false; fog_enabled = true; bloom_enabled = false
			ssao_enabled = false; ssil_enabled = false; ssr_enabled = false
			volumetric_fog = false; ray_tracing_enabled = false; msaa_level = 0
		"medium":
			shadow_quality = 2; terrain_detail = 1; water_quality = 2
			draw_distance = 60000.0; render_scale = 1.0
			aa_mode = "taa"; fsr_sharpness = 0.85; pixel_scale_mode = "auto"
			anisotropy = 3; tonemap_mode = "agx"
			debanding_enabled = true; fog_enabled = true; bloom_enabled = true
			ssao_enabled = true; ssil_enabled = false; ssr_enabled = false
			volumetric_fog = false; ray_tracing_enabled = false; msaa_level = 0
		"high":
			shadow_quality = 3; terrain_detail = 2; water_quality = 3
			draw_distance = 76000.0; render_scale = 1.0
			aa_mode = "msaa2_taa"; fsr_sharpness = 0.85; pixel_scale_mode = "auto"
			anisotropy = 4; tonemap_mode = "agx"
			debanding_enabled = true; fog_enabled = true; bloom_enabled = true
			ssao_enabled = true; ssil_enabled = false; ssr_enabled = true
			volumetric_fog = false; ray_tracing_enabled = false; msaa_level = 1
		_:
			quality_preset = "movie"
			shadow_quality = 3; terrain_detail = 2; water_quality = 3
			draw_distance = 86000.0; render_scale = 1.0
			aa_mode = "msaa4_taa"; fsr_sharpness = 0.85; pixel_scale_mode = "auto"
			anisotropy = 4; tonemap_mode = "agx"
			debanding_enabled = true; fog_enabled = true; bloom_enabled = true
			ssao_enabled = true; ssil_enabled = false; ssr_enabled = true
			volumetric_fog = true; ray_tracing_enabled = true; msaa_level = 2


func get_sysreq_text(preset: String = "") -> String:
	var k := preset if preset != "" else quality_preset
	if k == "ultra": k = "movie"
	elif k == "potato": k = "ulq"
	var req: Dictionary = SYSTEM_REQUIREMENTS.get(k, SYSTEM_REQUIREMENTS["high"])
	return "%s\nCPU: %s  |  GPU: %s\n%s\n%s" % [
		String(req["title"]), String(req["cpu"]), String(req["gpu"]),
		String(req["ram"]), String(req["notes"])
	]


func apply_control_preset(preset: String) -> void:
	_load_default_bindings()
	match preset:
		"kb_standard":
			control_mode = "kb_assisted"
			stabilize_assist = 0.65
			input_smoothing = 0.42
		"kb_arrows":
			control_mode = "kb_assisted"
			bindings["pitch_down"] = [KEY_UP, KEY_NONE]
			bindings["pitch_up"] = [KEY_DOWN, KEY_NONE]
			bindings["roll_left"] = [KEY_LEFT, KEY_NONE]
			bindings["roll_right"] = [KEY_RIGHT, KEY_NONE]
			bindings["throttle_up"] = [KEY_W, KEY_SHIFT]
			bindings["throttle_down"] = [KEY_S, KEY_CTRL]
			bindings["yaw_left"] = [KEY_A, KEY_Q]
			bindings["yaw_right"] = [KEY_D, KEY_E]
			stabilize_assist = 0.70
		"kb_full":
			control_mode = "kb_full"
			stabilize_assist = 0.15
			input_smoothing = 0.25
		"mouse_kb":
			control_mode = "mouse_kb"
			stabilize_assist = 0.72
			input_smoothing = 0.42
			mouse_sens = 0.88
			mouse_smoothing = 0.42
	apply_input_map()


func get_diff_params() -> Dictionary:
	match difficulty:
		"easy":
			return {
				"aa_slew": 0.58, "aa_spread": 1.60, "aa_cd": 1.55,
				"sam_cd": 1.55, "bot_turn": 0.72, "bot_fire_cd": 1.55,
				"msl_g": 0.76, "msl_spd_mul": 0.78, "max_inc_msl": 1,
				"flare_bonus": 1.42, "lock_speed": 1.30,
				"player_dmg": 0.58, "stall_forgive": 1.45,
			}
		"hardcore":
			return {
				"aa_slew": 1.35, "aa_spread": 0.68, "aa_cd": 0.78,
				"sam_cd": 0.78, "bot_turn": 1.24, "bot_fire_cd": 0.75,
				"msl_g": 1.20, "msl_spd_mul": 1.04, "max_inc_msl": 3,
				"flare_bonus": 0.76, "lock_speed": 0.84,
				"player_dmg": 1.38, "stall_forgive": 0.74,
			}
		_:
			return {
				"aa_slew": 0.92, "aa_spread": 1.08, "aa_cd": 1.12,
				"sam_cd": 1.15, "bot_turn": 0.96, "bot_fire_cd": 1.15,
				"msl_g": 0.94, "msl_spd_mul": 0.88, "max_inc_msl": 2,
				"flare_bonus": 1.10, "lock_speed": 1.06,
				"player_dmg": 0.92, "stall_forgive": 1.08,
			}


func get_diff_label() -> String:
	match difficulty:
		"easy": return "Лёгкая"
		"hardcore": return "Реалистичная (Хардкор)"
		_: return "Средняя"


func apply_audio() -> void:
	setup_audio_buses()
	_set_bus_linear("Master", vol_master)
	_set_bus_linear(BUS_ENGINE, vol_engine)
	_set_bus_linear(BUS_WEAPONS, vol_weapons)
	_set_bus_linear(BUS_ENV, vol_env)
	_set_bus_linear(BUS_UI, vol_ui)


func _set_bus_linear(bname: String, lin: float) -> void:
	var idx := AudioServer.get_bus_index(bname)
	if idx == -1:
		return
	var v := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.004)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, v)))


static func get_monitor_info() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"screen": 0, "size": Vector2i(1920, 1080), "usable": Rect2i(0, 0, 1920, 1040), "hz": 60.0, "dpi": 96, "count": 1}
	var scr := DisplayServer.window_get_current_screen()
	if scr < 0:
		scr = 0
	var sz := DisplayServer.screen_get_size(scr)
	if sz.x <= 0 or sz.y <= 0:
		sz = Vector2i(1920, 1080)
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var hz := DisplayServer.screen_get_refresh_rate(scr)
	if hz <= 1.0:
		hz = 60.0
	return {
		"screen": scr,
		"size": sz,
		"usable": usable,
		"hz": hz,
		"dpi": DisplayServer.screen_get_dpi(scr),
		"count": maxi(1, DisplayServer.get_screen_count()),
	}


static func get_available_resolutions() -> Array:
	var mi := get_monitor_info()
	var msz: Vector2i = mi["size"]
	var hz: float = float(mi["hz"])
	var aspect := float(msz.x) / maxf(1.0, float(msz.y))
	var res_list: Array = [
		["native", "Родное монитора (%d × %d · %.0f Гц)" % [msz.x, msz.y, hz]]
	]
	var cands: Array = [
		[640, 360, "nHD"],
		[854, 480, "480p"],
		[960, 540, "qHD"],
		[1280, 720, "HD"],
		[1366, 768, "WXGA"],
		[1600, 900, "HD+"],
		[1920, 1080, "Full HD"],
		[2560, 1440, "2K QHD"],
		[3840, 2160, "4K UHD"],
	]
	if absf(aspect - 1.6) < 0.08:
		cands.append_array([[1280, 800, "16:10"], [1440, 900, "16:10"], [1680, 1050, "16:10"], [1920, 1200, "WUXGA"], [2560, 1600, "WQXGA"]])
	elif aspect > 2.05:
		cands.append_array([[2560, 1080, "21:9 FHD"], [3440, 1440, "21:9 QHD"]])
	elif aspect < 1.45:
		cands.append_array([[1024, 768, "4:3"], [1280, 960, "4:3"], [1440, 1080, "4:3"]])
	var seen := {}
	var has_exact := false
	for c in cands:
		if int(c[0]) == msz.x and int(c[1]) == msz.y:
			has_exact = true
			break
	if not has_exact:
		cands.append([msz.x, msz.y, "Монитор"])
	cands.sort_custom(func(a, b): return (int(a[0]) * int(a[1])) < (int(b[0]) * int(b[1])))
	for c in cands:
		var w := int(c[0]); var h := int(c[1]); var tag := String(c[2])
		var key := "%dx%d" % [w, h]
		if seen.has(key):
			continue
		seen[key] = true
		# Allow native & below, plus up to 2.0x height for real supersampling (SSAA/DSR)
		if float(h) > float(msz.y) * 2.02:
			continue
		var suf := ""
		if w == msz.x and h == msz.y:
			suf = "  [РОДНОЕ]"
		elif w > msz.x or h > msz.y:
			suf = "  [SSAA]"
		res_list.append([key, "%d × %d (%s)%s" % [w, h, tag, suf]])
	return res_list


func parse_target_resolution() -> Vector2i:
	var msz: Vector2i = get_monitor_info()["size"]
	if resolution == "native" or not ("x" in resolution):
		return msz
	var parts := resolution.split("x")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return Vector2i(clampi(int(parts[0]), 320, 7680), clampi(int(parts[1]), 200, 4320))
	return msz


func format_live_display_info(viewport: Viewport) -> String:
	var mi := get_monitor_info()
	var msz: Vector2i = mi["size"]
	var hz: float = float(mi["hz"])
	var wsz := Vector2i(msz.x, msz.y)
	if viewport != null:
		var vs := viewport.get_visible_rect().size
		if vs.x > 0 and vs.y > 0:
			wsz = Vector2i(int(round(vs.x)), int(round(vs.y)))
	var rpx := last_render_px
	var mp := float(rpx.x * rpx.y) / 1000000.0
	var pm_lbl := "NEAREST 1:1" if pixel_scale_mode == "pixel_crisp" else ("FSR 1.0" if pixel_scale_mode == "fsr1" else ("BILINEAR" if pixel_scale_mode == "bilinear" else aa_mode.to_upper()))
	return "МОНИТОР #%d: %d×%d @ %.0f Гц  |  ОКНО: %d×%d  |  РЕНДЕР 3D: %d×%d px (%.0f%% · %.2f MP · %s)" % [
		int(mi["screen"]) + 1, msz.x, msz.y, hz, wsz.x, wsz.y, rpx.x, rpx.y, last_eff_scale * 100.0, mp, pm_lbl
	]


func apply_display(viewport: Viewport) -> void:
	Engine.max_fps = fps_limit
	var is_headless := (DisplayServer.get_name() == "headless")
	var cli_locked := false
	for arg in OS.get_cmdline_args():
		if arg == "--windowed" or arg.begins_with("--resolution"):
			cli_locked = true
			break

	var target_res := parse_target_resolution()
	var mi := get_monitor_info()
	var msz: Vector2i = mi["size"]

	# 1. Apply real OS window mode & physical size BEFORE computing effective 3D render scale!
	if not is_headless and not cli_locked:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)
		match window_mode:
			"fullscreen":
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			"borderless":
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"maximized":
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_MAXIMIZED:
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
			_:
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				var u: Rect2i = mi["usable"]
				var fit_w := mini(target_res.x, maxi(640, u.size.x))
				var fit_h := mini(target_res.y, maxi(360, u.size.y - 24))
				var win_sz := Vector2i(fit_w, fit_h)
				if DisplayServer.window_get_size() != win_sz:
					DisplayServer.window_set_size(win_sz)
					DisplayServer.window_set_position(u.position + (u.size - win_sz) / 2)

	if viewport != null:
		viewport.use_debanding = debanding_enabled
		viewport.fsr_sharpness = clampf(fsr_sharpness, 0.0, 2.0)
		viewport.anisotropic_filtering_level = clampi(anisotropy, 0, 4) as Viewport.AnisotropicFiltering
		match quality_preset:
			"ulq": viewport.mesh_lod_threshold = 5.0
			"low": viewport.mesh_lod_threshold = 3.2
			"medium": viewport.mesh_lod_threshold = 1.4
			"high": viewport.mesh_lod_threshold = 0.85
			_: viewport.mesh_lod_threshold = 0.45

		# Compute ACTUAL Vulkan 3D pixel scale from chosen resolution x manual render_scale in ALL modes!
		var base_win := msz
		if cli_locked and not is_headless:
			var cur_ws := DisplayServer.window_get_size()
			if cur_ws.x > 100 and cur_ws.y > 100:
				base_win = cur_ws
		elif window_mode == "windowed" and not is_headless:
			var u2: Rect2i = mi["usable"]
			base_win = Vector2i(mini(target_res.x, maxi(640, u2.size.x)), mini(target_res.y, maxi(360, u2.size.y - 24)))
		elif window_mode == "maximized" and not is_headless:
			var u3: Rect2i = mi["usable"]
			if u3.size.x > 100 and u3.size.y > 100:
				base_win = u3.size

		var user_rs := clampf(render_scale, 0.25, 2.0)
		var res_ratio := 1.0
		if resolution != "native":
			# Exact monitor resolution in maximized/windowed keeps crisp 1:1 native pixel grid (no fractional 1.038x shimmer!)
			if target_res == msz and window_mode == "maximized":
				res_ratio = 1.0
			else:
				res_ratio = clampf(float(target_res.y) / maxf(1.0, float(base_win.y)), 0.25, 2.0)

		var eff_scale := clampf(res_ratio * user_rs, 0.25, 2.0)
		var raw_pixel_mode := (pixel_scale_mode == "pixel_crisp") and (eff_scale < 0.99 or aa_mode == "off")

		var win_node := viewport as Window
		if win_node != null:
			# Keep UI/HUD 100% readable & clickable at all resolutions (even 640x360!)
			win_node.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
			win_node.content_scale_size = Vector2i.ZERO
			win_node.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST if raw_pixel_mode else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR

		last_eff_scale = eff_scale
		last_render_px = Vector2i(maxi(160, int(round(float(base_win.x) * eff_scale))), maxi(90, int(round(float(base_win.y) * eff_scale))))

		# Reset AA cleanly BEFORE setting scaling_3d_mode (prevents FSR2 + TAA warning!)
		# IMPORTANT: Keep msaa_2d DISABLED on root 3D+2D viewport — in Godot 4.7.2 Forward+ Vulkan,
		# msaa_2d > 0 combined with scaling_3d_scale != 1.0 (e.g. 1440p SSAA or FSR upscaling) breaks
		# _render_pass_create ("resolve attachments (1) != color attachments (0)"), skipping the 3D blit
		# and causing un-cleared 2D HUD / atmosphere overlay trails ("Solitaire" orange screen bug).
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.msaa_2d = Viewport.MSAA_DISABLED
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		viewport.use_taa = false
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = eff_scale

		var want_fsr2 := aa_mode in ["fsr2_native", "fsr2_quality", "fsr2_balanced", "fsr2_perf"]
		if raw_pixel_mode:
			# Raw un-antialiased exact 3D pixels at reduced resolutions (e.g. 640x360 / 960x540 retro look!)
			viewport.fsr_sharpness = 0.0
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if eff_scale < 0.995 else Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = eff_scale
		elif pixel_scale_mode == "fsr1" and eff_scale < 0.995:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			viewport.scaling_3d_scale = eff_scale
			if aa_mode == "msaa4_taa":
				viewport.msaa_3d = Viewport.MSAA_4X
			elif aa_mode in ["msaa2", "msaa2_taa"]:
				viewport.msaa_3d = Viewport.MSAA_2X
			if aa_mode != "off":
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		elif pixel_scale_mode == "bilinear":
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = eff_scale
			if aa_mode == "msaa4_taa":
				viewport.msaa_3d = Viewport.MSAA_4X; viewport.use_taa = true; viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			elif aa_mode == "msaa2_taa":
				viewport.msaa_3d = Viewport.MSAA_2X; viewport.use_taa = true; viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			elif aa_mode == "msaa2":
				viewport.msaa_3d = Viewport.MSAA_2X; viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			elif aa_mode == "taa":
				viewport.use_taa = true; viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			elif aa_mode == "fxaa":
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		elif want_fsr2 and eff_scale <= 1.001:
			# Godot FSR 2.2 accepts 0.25 .. 1.0 (gentle RCAS + FXAA eliminates 1080p edge jaggies without TAA conflict!)
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
			viewport.scaling_3d_scale = clampf(eff_scale, 0.25, 1.0)
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		elif want_fsr2 and eff_scale > 1.001:
			# Real supersampling (> 100%, e.g. 1440p/4K SSAA on a 1080p monitor) via bilinear downsample + TAA + FXAA!
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = eff_scale
			viewport.use_taa = true
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		else:
			match aa_mode:
				"off":
					viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if eff_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
					viewport.scaling_3d_scale = eff_scale
				"fxaa":
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
					viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if eff_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
					viewport.scaling_3d_scale = eff_scale
				"taa":
					viewport.scaling_3d_scale = eff_scale
					viewport.use_taa = true
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
				"msaa2":
					viewport.msaa_3d = Viewport.MSAA_2X
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
					viewport.scaling_3d_scale = eff_scale
				"msaa2_taa":
					viewport.scaling_3d_scale = eff_scale
					viewport.msaa_3d = Viewport.MSAA_2X
					viewport.use_taa = true
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
				"msaa4_taa":
					viewport.scaling_3d_scale = eff_scale
					viewport.msaa_3d = Viewport.MSAA_4X
					viewport.use_taa = true
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
				_:
					viewport.scaling_3d_scale = eff_scale
					viewport.msaa_3d = Viewport.MSAA_2X
					viewport.use_taa = true
					viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA


func apply_shadow_size(sun: DirectionalLight3D) -> void:
	if sun == null:
		return
	sun.shadow_enabled = (shadow_quality > 0)
	sun.shadow_opacity = 0.96
	sun.shadow_bias = 0.016
	sun.shadow_normal_bias = 0.92
	sun.directional_shadow_blend_splits = (shadow_quality >= 3)
	sun.directional_shadow_fade_start = 0.82
	sun.directional_shadow_pancake_size = 56.0
	match shadow_quality:
		0:
			sun.directional_shadow_max_distance = 0.0
		1:
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_split_1 = 0.12
			sun.directional_shadow_max_distance = 1800.0
			sun.shadow_blur = 0.90
		2:
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_split_1 = 0.028
			sun.directional_shadow_split_2 = 0.115
			sun.directional_shadow_split_3 = 0.34
			sun.directional_shadow_max_distance = 3200.0
			sun.shadow_blur = 0.88
		3:
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_split_1 = 0.022
			sun.directional_shadow_split_2 = 0.105
			sun.directional_shadow_split_3 = 0.36
			sun.directional_shadow_max_distance = 4400.0
			sun.shadow_blur = 0.74
		_:
			RenderingServer.directional_shadow_atlas_set_size(8192, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_split_1 = 0.016
			sun.directional_shadow_split_2 = 0.082
			sun.directional_shadow_split_3 = 0.30
			sun.directional_shadow_max_distance = 6800.0
			sun.shadow_blur = 0.62


func find_conflicts(target_action: String, keycode: int) -> Array:
	var out := []
	if keycode == KEY_NONE:
		return out
	for d in ACTION_DEFS:
		var act := String(d[0])
		if act == target_action:
			continue
		var pair: Array = bindings.get(act, [KEY_NONE, KEY_NONE])
		if int(pair[0]) == keycode or int(pair[1]) == keycode:
			out.append(String(d[1]))
	return out


func find_all_conflicting_keys() -> Dictionary:
	var counts := {}
	for d in ACTION_DEFS:
		var pair: Array = bindings.get(String(d[0]), [KEY_NONE, KEY_NONE])
		for k in pair:
			var kc := int(k)
			if kc != KEY_NONE:
				counts[kc] = int(counts.get(kc, 0)) + 1
	var dup := {}
	for kc in counts.keys():
		if int(counts[kc]) > 1:
			dup[kc] = int(counts[kc])
	return dup


func rebind_action(action: String, keycode: int, is_secondary: bool = false) -> Array:
	var pair: Array = bindings.get(action, [KEY_NONE, KEY_NONE]).duplicate()
	var slot := 1 if is_secondary else 0
	# If same key was in other slot of this action, clear the other slot
	if int(pair[1 - slot]) == keycode and keycode != KEY_NONE:
		pair[1 - slot] = KEY_NONE
	pair[slot] = keycode
	bindings[action] = pair
	apply_input_map()
	save_settings()
	return find_conflicts(action, keycode)


func reset_bindings_to_defaults() -> void:
	_load_default_bindings()
	apply_input_map()
	save_settings()


func get_primary_key_name(action: String) -> String:
	var pair: Array = bindings.get(action, [KEY_NONE, KEY_NONE])
	return key_label(int(pair[0]))


func get_key_name(action: String, is_secondary: bool = false) -> String:
	var pair: Array = bindings.get(action, [KEY_NONE, KEY_NONE])
	return key_label(int(pair[1 if is_secondary else 0]))


func is_action_held(action: String) -> bool:
	var pair: Array = bindings.get(action, [KEY_NONE, KEY_NONE])
	var k0 := int(pair[0])
	var k1 := int(pair[1])
	return (k0 != KEY_NONE and Input.is_physical_key_pressed(k0 as Key)) or (k1 != KEY_NONE and Input.is_physical_key_pressed(k1 as Key))


func matches_key_event(event: InputEventKey, action: String) -> bool:
	var pair: Array = bindings.get(action, [KEY_NONE, KEY_NONE])
	var ek: int = int(event.physical_keycode) if event.physical_keycode != KEY_NONE else int(event.keycode)
	var ec: int = int(event.keycode)
	var k0 := int(pair[0])
	var k1 := int(pair[1])
	return (k0 != KEY_NONE and (ek == k0 or ec == k0)) or (k1 != KEY_NONE and (ek == k1 or ec == k1))


static func key_label(kc: int) -> String:
	if kc == KEY_NONE:
		return "—"
	match kc:
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_SPACE: return "Space"
		KEY_ESCAPE: return "Esc"
		KEY_TAB: return "Tab"
		KEY_ENTER: return "Enter"
		KEY_BACKSPACE: return "Bksp"
		KEY_CAPSLOCK: return "Caps"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_EQUAL: return "+"
		KEY_MINUS: return "−"
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
		_:
			var s := OS.get_keycode_string(kc as Key)
			return s if s != "" else ("K%d" % kc)
