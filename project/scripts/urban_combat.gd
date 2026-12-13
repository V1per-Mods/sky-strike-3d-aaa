class_name UrbanCombat
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 3.0 — UNIFIED COMBINED-ARMS URBAN COMBAT
# - 6 Distinct 1:1 Scale Open-Source MBTs w/ Hull + Rotating Turret + Elevating Barrel:
#     ЗСУ (US): Т-64БВ, Т-84 «Оплот», Leopard 2A4
#     ВС РФ (RU): Т-90М «Прорыв», Т-72Б3, Т-80БВМ
# - Rigged Skeleton3D Tactical Infantry (1.80 m 1:1) w/ Hyper-Realistic PBR Maps:
#     ЗСУ (US): ВСУ (MM-14 пиксель) + M4 Carbine + ПТРК/РПГ-7
#     ВС РФ (RU): ВС РФ (ЕМР «Цифра») + АКМ + РПГ-7
# - Realistic Ballistic Firearm & Tank Physics:
#     Real muzzle velocities, quadratic air drag, -9.81 m/s^2 gravity,
#     zero-tunneling swept segment hitboxes (Headshot 2.3x / Torso / Directional Armor),
#     per-weapon recoil & bloom, crouch/sprint/semi-auto, brass shell ejection!
# ============================================================================

const TANK_ROSTER := {
	"US": [
		{"id": "t64bv", "faction": "US", "name": "Т-64БВ (ЗСУ)", "short": "ОБТ ЗСУ · Контакт-1",
		 "role": "ЗСУ · Пустынный ММ-14 · 125мм 2А46М-1",
		 "chassis": "east", "camo_mode": 1, "faction_mark": 1,
		 "hp": 490.0, "max_spd": 18.5, "kmh": 62, "turn_rate": 1.35, "turret_spd": 1.65,
		 "gun_name": "125мм 2А46М-1 (БОПС)", "reload_s": 5.4, "shell_spd": 1620.0, "shell_dmg": 340.0, "splash_r": 9.5,
		 "mg_name": "12.7мм НСВТ", "era_style": "k1",
		 "desc": "Основной боевой танк ЗСУ с ДЗ «Контакт-1», пустынным пикселем ММ-14 и тактическим крестом."},
		{"id": "t84", "faction": "US", "name": "Т-84 «Оплот» (ЗСУ)", "short": "ОБТ ЗСУ · ДЗ Нож",
		 "role": "ЗСУ · Пустынный ММ-14 · 125мм КБА-3",
		 "chassis": "east", "camo_mode": 2, "faction_mark": 1,
		 "hp": 560.0, "max_spd": 21.5, "kmh": 70, "turn_rate": 1.52, "turret_spd": 2.05,
		 "gun_name": "125мм КБА-3 (БОПС)", "reload_s": 4.8, "shell_spd": 1680.0, "shell_dmg": 370.0, "splash_r": 10.0,
		 "mg_name": "12.7мм КТ-12.7", "era_style": "nozh",
		 "desc": "Современный украинский ОБТ с мощным дизелем 1200 л.с., сварной башней и ДЗ «Нож»."},
		{"id": "leo2a4", "faction": "US", "name": "Leopard 2A4 (ЗСУ)", "short": "ОБТ НАТО/ЗСУ · Rh-120",
		 "role": "ЗСУ · Пустынный оливково-песчаный · 120мм",
		 "chassis": "nato", "camo_mode": 2, "faction_mark": 1,
		 "hp": 580.0, "max_spd": 21.0, "kmh": 68, "turn_rate": 1.58, "turret_spd": 2.25,
		 "gun_name": "120мм Rh-120 L/44 (DM53)", "reload_s": 4.6, "shell_spd": 1720.0, "shell_dmg": 385.0, "splash_r": 9.0,
		 "mg_name": "7.62мм MG3A1", "era_style": "k1",
		 "desc": "Быстрый танк с точной 120мм пушкой, высокой скоростью заднего хода и оптикой 8×."},
	],
	"RU": [
		{"id": "t90m", "faction": "RU", "name": "Т-90М «Прорыв»", "short": "ОБТ ВС РФ · ДЗ Реликт",
		 "role": "ВС РФ · Пустынный камуфляж · 125мм 2А46М-5",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 580.0, "max_spd": 20.0, "kmh": 65, "turn_rate": 1.42, "turret_spd": 2.00,
		 "gun_name": "125мм 2А46М-5 (Свинец-2)", "reload_s": 5.0, "shell_spd": 1700.0, "shell_dmg": 380.0, "splash_r": 10.0,
		 "mg_name": "12.7мм Корд", "era_style": "relikt",
		 "desc": "Флагманский ОБТ ВС РФ с модульной ДЗ «Реликт» и усиленным бронированием башни."},
		{"id": "t72b3", "faction": "RU", "name": "Т-72Б3", "short": "ОБТ ВС РФ · Контакт-5",
		 "role": "ВС РФ · Пустынный камуфляж · 125мм 2А46М-5",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 510.0, "max_spd": 18.8, "kmh": 60, "turn_rate": 1.38, "turret_spd": 1.75,
		 "gun_name": "125мм 2А46М-5 (Манго)", "reload_s": 5.3, "shell_spd": 1640.0, "shell_dmg": 350.0, "splash_r": 9.5,
		 "mg_name": "12.7мм НСВТ", "era_style": "k5",
		 "desc": "Массовый модернизированный ОБТ с ДЗ «Контакт-5» и прицелом Сосна-У."},
		{"id": "t80bvm", "faction": "RU", "name": "Т-80БВМ", "short": "ОБТ ВС РФ · ГТД 72 км/ч",
		 "role": "ВС РФ · Газотурбинный · 125мм 2А46М-4",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 520.0, "max_spd": 22.2, "kmh": 72, "turn_rate": 1.56, "turret_spd": 1.92,
		 "gun_name": "125мм 2А46М-4 (БОПС)", "reload_s": 4.9, "shell_spd": 1660.0, "shell_dmg": 360.0, "splash_r": 9.5,
		 "mg_name": "12.7мм Корд", "era_style": "relikt",
		 "desc": "Реактивный газотурбинный ОБТ для стремительных городских фланговых атак."},
	]
}

const INFANTRY_ROSTER := {
	"US": [
		{"id": "ua_rifle", "faction": "US", "name": "Штурмовик ЗСУ (M4)", "short": "ВСУ · M4 + ПТРК",
		 "role": "ВСУ · Форма ММ-14 · Карабин M4 (5.56мм)",
		 "weapon_id": "m4", "weapon_name": "M4 Carbine (5.56×45)", "at_name": "РПГ / ПТРК",
		 "hp": 120.0, "spd": 4.8, "sprint_spd": 7.2, "fire_cd": 0.080, "dmg": 34.0, "mag": 30, "at_ammo": 3, "grenades": 3,
		 "desc": "Боец штурмовой группы ВСУ в пустынном пикселе ММ-14. Вооружён карабином M4 (880 м/с) и ПТРК."},
		{"id": "ua_at", "faction": "US", "name": "Гранатомётчик ЗСУ", "short": "ВСУ · M4 + 6× РПГ",
		 "role": "ВСУ · Противотанковый расчёт · M4 + РПГ",
		 "weapon_id": "m4", "weapon_name": "M4 Carbine (5.56×45)", "at_name": "РПГ-7 / ПТРК ×6",
		 "hp": 125.0, "spd": 4.5, "sprint_spd": 6.7, "fire_cd": 0.084, "dmg": 33.0, "mag": 30, "at_ammo": 6, "grenades": 2,
		 "desc": "Охотник на бронетехнику в городской застройке: усиленный боекомплект противотанковых ракет + M4."},
	],
	"RU": [
		{"id": "ru_rifle", "faction": "RU", "name": "Стрелок ВС РФ (АКМ)", "short": "ВС РФ · АКМ + РПГ-7",
		 "role": "ВС РФ · Пустынный ЕМР · Автомат АКМ (7.62мм)",
		 "weapon_id": "akm", "weapon_name": "АКМ (7.62×39)", "at_name": "РПГ-7",
		 "hp": 120.0, "spd": 4.7, "sprint_spd": 7.0, "fire_cd": 0.100, "dmg": 46.0, "mag": 30, "at_ammo": 3, "grenades": 3,
		 "desc": "Мотострелок ВС РФ в пустынной экипировке ЕМР. Вооружён 7.62мм автоматом АКМ (715 м/с) и РПГ-7."},
		{"id": "ru_at", "faction": "RU", "name": "Гранатомётчик ВС РФ", "short": "ВС РФ · АКМ + 6× РПГ-7",
		 "role": "ВС РФ · Противотанковый расчёт · АКМ + РПГ-7",
		 "weapon_id": "akm", "weapon_name": "АКМ (7.62×39)", "at_name": "РПГ-7 ×6",
		 "hp": 125.0, "spd": 4.4, "sprint_spd": 6.5, "fire_cd": 0.105, "dmg": 45.0, "mag": 30, "at_ammo": 6, "grenades": 2,
		 "desc": "Противотанковый боец городских боёв: 6 кумулятивных выстрелов РПГ-7 и автомат АКМ."},
	]
}

const WEAPON_BALLISTICS := {
	"m4": {
		"caliber": "5.56×45 NATO", "muzzle_vel": 880.0, "drag": 0.00055, "grav": 9.81,
		"rpm": 750.0, "dmg": 34.0, "head_mul": 2.35, "pen": 12.0, "reload": 2.05,
		"recoil_p": 0.0145, "recoil_y": 0.0052, "hip_spread": 0.020, "ads_spread": 0.0016,
		"bloom": 0.0042, "max_bloom": 0.044,
	},
	"akm": {
		"caliber": "7.62×39 обр. 43", "muzzle_vel": 715.0, "drag": 0.00072, "grav": 9.81,
		"rpm": 600.0, "dmg": 46.0, "head_mul": 2.30, "pen": 18.0, "reload": 2.30,
		"recoil_p": 0.0235, "recoil_y": 0.0092, "hip_spread": 0.026, "ads_spread": 0.0024,
		"bloom": 0.0062, "max_bloom": 0.060,
	},
	"rpg7": {
		"caliber": "ПГ-7ВЛ 85мм HEAT", "muzzle_vel": 115.0, "booster_vel": 295.0, "boost_dur": 0.85,
		"drag": 0.00105, "grav": 9.81, "dmg": 420.0, "splash": 8.0, "reload": 3.0,
		"recoil_p": 0.055, "recoil_y": 0.012,
	},
	"coax": {
		"caliber": "12.7мм / 7.62мм", "muzzle_vel": 850.0, "drag": 0.00048, "grav": 9.81,
		"dmg": 38.0, "head_mul": 2.0, "pen": 24.0,
	},
	"apfsds": {
		"caliber": "БОПС 125/120мм", "muzzle_vel": 1660.0, "drag": 0.00016, "grav": 9.81,
		"dmg": 460.0, "splash": 9.5,
	},
}

const US_CALLSIGNS := ["Kobra_UA", "Dnipro_77", "Volyn_04", "Barsik", "Taras_K", "Sokol_UA", "Grom_UA", "Azov_11", "Stalker_UA", "Valkyr_9"]
const RU_CALLSIGNS := ["Bizon_RU", "Taiga_07", "Sokol_99", "Vostok_52", "Korsar", "Shaman_74", "Berkut_RU", "Sever_18", "Kasper_61", "Voron_33"]

static func find_tank_spec(faction: String, tid: String) -> Dictionary:
	var arr: Array = TANK_ROSTER.get(faction, TANK_ROSTER["US"])
	for d in arr:
		if String(d["id"]) == tid:
			return d
	return arr[0]

static func find_inf_spec(faction: String, iid: String) -> Dictionary:
	var arr: Array = INFANTRY_ROSTER.get(faction, INFANTRY_ROSTER["US"])
	for d in arr:
		if String(d["id"]) == iid:
			return d
	return arr[0]

# Cached assets
var camo_shader: Shader = null
var tank_meshes: Dictionary = {} # id -> {"hull": Mesh, "turret": Mesh, "barrel": Mesh}
var tank_rigs: Dictionary = {}   # loaded from urban_rig.json
var soldier_scene: PackedScene = null
var soldier_height_scale: float = 0.9825
var m_rifle_m4: Mesh = null
var m_rifle_akm: Mesh = null
var m_rpg: Mesh = null

var tex_tank_ua: Texture2D = null
var tex_tank_leo: Texture2D = null
var tex_tank_ru: Texture2D = null
var tex_tank_nor: Texture2D = null
var tex_tank_rgh: Texture2D = null
var tex_tracks_alb: Texture2D = null
var tex_tracks_nor: Texture2D = null
var tex_wpn_nor: Texture2D = null
var tex_wpn_rgh: Texture2D = null
var tex_sold_vsu_alb: Texture2D = null
var tex_sold_vsu_nor: Texture2D = null
var tex_sold_vsu_orm: Texture2D = null
var tex_sold_ru_alb: Texture2D = null
var tex_sold_ru_nor: Texture2D = null
var tex_sold_ru_orm: Texture2D = null

var box_mesh: BoxMesh = null
var cyl_mesh: CylinderMesh = null
var sph_mesh: SphereMesh = null
var mat_cache: Dictionary = {}
var mat_dark_steel: StandardMaterial3D = null
var mat_brass: StandardMaterial3D = null
var mat_tracer_ua: StandardMaterial3D = null
var mat_tracer_ru: StandardMaterial3D = null
var mat_shell: StandardMaterial3D = null
var mat_muzzle: StandardMaterial3D = null
var mat_ua_blue: StandardMaterial3D = null
var mat_ua_yellow: StandardMaterial3D = null

# Active live urban theater state
var container: Node3D = null
var city_info: Dictionary = {}
var city_center: Vector3 = Vector3.ZERO
var units: Array = []
var projectiles: Array = []
var casings: Array = []
var player_unit: Dictionary = {}
var viewmodel_root: Node3D = null
var vm_rifle: Node3D = null
var vm_rpg: Node3D = null
var vm_rpg_warhead: Node3D = null
var vm_muzzle_flash: MeshInstance3D = null
var vm_muzzle_t: float = 0.0
var vm_recoil: float = 0.0
var vm_equip_t: float = 0.0
var vm_bob_t: float = 0.0
var vm_sway_t: float = 0.0
var ads_t: float = 0.0
var tank_optic_mode: int = 0
var player_weapon_slot: int = 0
var fire_mode_semi: bool = false
var _semi_prev_down: bool = false
var _b_prev_down: bool = false
var _space_prev_down: bool = false
var player_vel_y: float = 0.0
var player_grounded: bool = true
var player_dmg_flash: float = 0.0
var killfeed: Array = []
var _cs_idx_us: int = 0
var _cs_idx_ru: int = 0
var spread_bloom: float = 0.0
var recoil_kick_p: float = 0.0
var recoil_kick_y: float = 0.0
var is_crouching: bool = false
var is_sprinting: bool = false
var hitmarker_t: float = 0.0
var hitmarker_kind: String = ""
var hit_callout_txt: String = ""
var hit_callout_t: float = 0.0

var mouse_yaw_accum: float = 0.0
var mouse_pitch_accum: float = 0.0
var cam_yaw: float = 0.0
var cam_pitch: float = -0.10
var active_kills_ru: int = 0
var active_kills_us: int = 0

func init_assets() -> void:
	if box_mesh != null:
		return
	camo_shader = load("res://shaders/urban_camo.gdshader")
	if FileAccess.file_exists("res://assets/models/urban/urban_rig.json"):
		var f := FileAccess.open("res://assets/models/urban/urban_rig.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				tank_rigs = parsed
	for tid in ["t64bv", "t84", "leo2a4", "t90m", "t72b3", "t80bvm"]:
		tank_meshes[tid] = {
			"hull": load("res://assets/models/urban/tank_%s_hull.obj" % tid),
			"turret": load("res://assets/models/urban/tank_%s_turret.obj" % tid),
			"barrel": load("res://assets/models/urban/tank_%s_barrel.obj" % tid),
		}
	if ResourceLoader.exists("res://assets/models/urban/soldier_rigged.glb"):
		soldier_scene = load("res://assets/models/urban/soldier_rigged.glb") as PackedScene
	m_rifle_m4  = load("res://assets/models/urban/rifle_m4.obj")
	m_rifle_akm = load("res://assets/models/urban/rifle_akm.obj")
	m_rpg       = load("res://assets/models/urban/launcher_rpg.obj")

	if ResourceLoader.exists("res://assets/textures/urban/tank_ua_mm14_albedo.png"):
		tex_tank_ua = load("res://assets/textures/urban/tank_ua_mm14_albedo.png")
	if ResourceLoader.exists("res://assets/textures/urban/tank_leo2_ua_albedo.png"):
		tex_tank_leo = load("res://assets/textures/urban/tank_leo2_ua_albedo.png")
	if ResourceLoader.exists("res://assets/textures/urban/tank_ru_desert_albedo.png"):
		tex_tank_ru = load("res://assets/textures/urban/tank_ru_desert_albedo.png")
	if ResourceLoader.exists("res://assets/textures/urban/tank_armor_normal.png"):
		tex_tank_nor = load("res://assets/textures/urban/tank_armor_normal.png")
	if ResourceLoader.exists("res://assets/textures/urban/tank_armor_rough.png"):
		tex_tank_rgh = load("res://assets/textures/urban/tank_armor_rough.png")
	if ResourceLoader.exists("res://assets/textures/ground/tracks_albedo.png"):
		tex_tracks_alb = load("res://assets/textures/ground/tracks_albedo.png")
	if ResourceLoader.exists("res://assets/textures/ground/tracks_normal.png"):
		tex_tracks_nor = load("res://assets/textures/ground/tracks_normal.png")
	if ResourceLoader.exists("res://assets/textures/urban/weapon_gunmetal_normal.png"):
		tex_wpn_nor = load("res://assets/textures/urban/weapon_gunmetal_normal.png")
	if ResourceLoader.exists("res://assets/textures/urban/weapon_gunmetal_rough.png"):
		tex_wpn_rgh = load("res://assets/textures/urban/weapon_gunmetal_rough.png")

	if ResourceLoader.exists("res://assets/textures/urban/soldier_vsu_albedo.png"):
		tex_sold_vsu_alb = load("res://assets/textures/urban/soldier_vsu_albedo.png")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_vsu_normal.png"):
		tex_sold_vsu_nor = load("res://assets/textures/urban/soldier_vsu_normal.png")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_vsu_orm.png"):
		tex_sold_vsu_orm = load("res://assets/textures/urban/soldier_vsu_orm.png")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_ru_albedo.png"):
		tex_sold_ru_alb = load("res://assets/textures/urban/soldier_ru_albedo.png")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_ru_normal.png"):
		tex_sold_ru_nor = load("res://assets/textures/urban/soldier_ru_normal.png")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_ru_orm.png"):
		tex_sold_ru_orm = load("res://assets/textures/urban/soldier_ru_orm.png")

	box_mesh = BoxMesh.new(); box_mesh.size = Vector3.ONE
	cyl_mesh = CylinderMesh.new(); cyl_mesh.top_radius = 0.5; cyl_mesh.bottom_radius = 0.5; cyl_mesh.height = 1.0; cyl_mesh.radial_segments = 10
	sph_mesh = SphereMesh.new(); sph_mesh.radius = 0.5; sph_mesh.height = 1.0; sph_mesh.radial_segments = 8; sph_mesh.rings = 6
	mat_dark_steel = StandardMaterial3D.new(); mat_dark_steel.albedo_color = Color(0.15, 0.16, 0.17); mat_dark_steel.metallic = 0.72; mat_dark_steel.roughness = 0.44
	mat_brass = StandardMaterial3D.new(); mat_brass.albedo_color = Color(0.86, 0.68, 0.24); mat_brass.metallic = 0.90; mat_brass.roughness = 0.26
	mat_tracer_ua = StandardMaterial3D.new(); mat_tracer_ua.albedo_color = Color(1.0, 0.88, 0.35); mat_tracer_ua.emission_enabled = true; mat_tracer_ua.emission = Color(1.0, 0.82, 0.25); mat_tracer_ua.emission_energy_multiplier = 4.5
	mat_tracer_ru = StandardMaterial3D.new(); mat_tracer_ru.albedo_color = Color(1.0, 0.42, 0.22); mat_tracer_ru.emission_enabled = true; mat_tracer_ru.emission = Color(1.0, 0.32, 0.14); mat_tracer_ru.emission_energy_multiplier = 4.5
	mat_shell = StandardMaterial3D.new(); mat_shell.albedo_color = Color(1.0, 0.85, 0.45); mat_shell.emission_enabled = true; mat_shell.emission = Color(1.0, 0.72, 0.22); mat_shell.emission_energy_multiplier = 6.5
	mat_muzzle = StandardMaterial3D.new(); mat_muzzle.albedo_color = Color(1.0, 0.90, 0.45); mat_muzzle.emission_enabled = true; mat_muzzle.emission = Color(1.0, 0.76, 0.24); mat_muzzle.emission_energy_multiplier = 7.5; mat_muzzle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ua_blue = StandardMaterial3D.new(); mat_ua_blue.albedo_color = Color(0.05, 0.38, 0.86); mat_ua_blue.roughness = 0.55
	mat_ua_yellow = StandardMaterial3D.new(); mat_ua_yellow.albedo_color = Color(0.98, 0.82, 0.08); mat_ua_yellow.roughness = 0.55

func _get_tank_part_mat(spec: Dictionary, part_kind: String) -> ShaderMaterial:
	var tid := String(spec.get("id", "t90m"))
	var k := "tank_%s_%s" % [tid, part_kind]
	if mat_cache.has(k):
		return mat_cache[k]
	var sm := ShaderMaterial.new()
	sm.shader = camo_shader
	var fac := String(spec["faction"])
	var alb: Texture2D = tex_tank_ru
	if tid == "leo2a4":
		alb = tex_tank_leo
	elif fac == "US":
		alb = tex_tank_ua
	sm.set_shader_parameter("use_base_tex", alb != null)
	if alb != null: sm.set_shader_parameter("base_tex", alb)
	sm.set_shader_parameter("use_norm_tex", tex_tank_nor != null)
	if tex_tank_nor != null: sm.set_shader_parameter("norm_tex", tex_tank_nor)
	sm.set_shader_parameter("use_rough_tex", tex_tank_rgh != null)
	if tex_tank_rgh != null: sm.set_shader_parameter("rough_tex", tex_tank_rgh)
	sm.set_shader_parameter("use_tracks_tex", tex_tracks_alb != null)
	if tex_tracks_alb != null: sm.set_shader_parameter("tracks_tex", tex_tracks_alb)
	if tex_tracks_nor != null: sm.set_shader_parameter("tracks_nor", tex_tracks_nor)
	sm.set_shader_parameter("is_hull", 1 if part_kind == "hull" else 0)
	sm.set_shader_parameter("is_turret", 1 if part_kind == "turret" else 0)
	sm.set_shader_parameter("faction_mark", int(spec.get("faction_mark", 0)))
	sm.set_shader_parameter("rough_val", 0.58 if part_kind != "barrel" else 0.44)
	sm.set_shader_parameter("metal_val", 0.36 if part_kind != "barrel" else 0.62)
	sm.set_shader_parameter("tint_col", Color(0.84, 0.84, 0.82) if part_kind == "barrel" else Color.WHITE)
	mat_cache[k] = sm
	return sm

func _get_soldier_mat(faction: String) -> StandardMaterial3D:
	var k := "sold_pbr_" + faction
	if mat_cache.has(k):
		return mat_cache[k]
	var m := StandardMaterial3D.new()
	m.roughness = 0.84
	m.metallic = 0.14
	if faction == "US":
		if tex_sold_vsu_alb != null: m.albedo_texture = tex_sold_vsu_alb
		if tex_sold_vsu_nor != null:
			m.normal_enabled = true
			m.normal_texture = tex_sold_vsu_nor
			m.normal_scale = 0.85
		if tex_sold_vsu_orm != null:
			m.ao_enabled = true
			m.ao_texture = tex_sold_vsu_orm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.roughness_texture = tex_sold_vsu_orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic_texture = tex_sold_vsu_orm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	else:
		if tex_sold_ru_alb != null: m.albedo_texture = tex_sold_ru_alb
		if tex_sold_ru_nor != null:
			m.normal_enabled = true
			m.normal_texture = tex_sold_ru_nor
			m.normal_scale = 0.85
		if tex_sold_ru_orm != null:
			m.ao_enabled = true
			m.ao_texture = tex_sold_ru_orm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.roughness_texture = tex_sold_ru_orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic_texture = tex_sold_ru_orm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat_cache[k] = m
	return m

func _enhance_weapon_mesh(mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null:
		return
	var sc := mi.mesh.get_surface_count()
	for si in range(sc):
		var base_m: Material = mi.mesh.surface_get_material(si)
		var sm: StandardMaterial3D = null
		if base_m is StandardMaterial3D:
			sm = (base_m as StandardMaterial3D).duplicate() as StandardMaterial3D
		else:
			sm = StandardMaterial3D.new()
			sm.albedo_color = Color(0.18, 0.19, 0.20)
		sm.metallic = maxf(sm.metallic, 0.52)
		sm.roughness = minf(sm.roughness, 0.48)
		if tex_wpn_nor != null:
			sm.normal_enabled = true
			sm.normal_texture = tex_wpn_nor
			sm.normal_scale = 0.55
		if tex_wpn_rgh != null:
			sm.roughness_texture = tex_wpn_rgh
			sm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mi.set_surface_override_material(si, sm)

# ---------- Build 1:1 3D Tank Assembly (Hull + Turret + Elevating Barrel) ----------
func build_tank_visual(spec: Dictionary, parent: Node3D) -> Dictionary:
	init_assets()
	var root := Node3D.new()
	parent.add_child(root)
	var tid := String(spec.get("id", "t90m"))
	var meshes: Dictionary = tank_meshes.get(tid, tank_meshes["t90m"])
	var rig: Dictionary = tank_rigs.get(tid, {})
	var tp_arr: Array = rig.get("turret_pivot", [0.0, 1.38, 0.0])
	var bp_arr: Array = rig.get("barrel_pivot", [0.0, 0.30, -1.25])
	var muz_arr: Array = rig.get("muzzle_offset", [0.0, 0.0, -4.6])
	var ant_arr: Array = rig.get("antenna_pos", [-0.82, 1.25, 0.72])

	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = meshes["hull"]
	hull_mi.material_override = _get_tank_part_mat(spec, "hull")
	root.add_child(hull_mi)

	var tur_piv := Node3D.new()
	tur_piv.name = "TurretPivot"
	tur_piv.position = Vector3(float(tp_arr[0]), float(tp_arr[1]), float(tp_arr[2]))
	root.add_child(tur_piv)
	var tur_mi := MeshInstance3D.new()
	tur_mi.mesh = meshes["turret"]
	tur_mi.material_override = _get_tank_part_mat(spec, "turret")
	tur_piv.add_child(tur_mi)

	var bar_piv := Node3D.new()
	bar_piv.name = "BarrelPivot"
	bar_piv.position = Vector3(float(bp_arr[0]), float(bp_arr[1]), float(bp_arr[2]))
	tur_piv.add_child(bar_piv)
	var bar_mi := MeshInstance3D.new()
	bar_mi.mesh = meshes["barrel"]
	bar_mi.material_override = _get_tank_part_mat(spec, "barrel")
	bar_piv.add_child(bar_mi)

	# Whip radio antenna + ЗСУ blue-yellow tactical pennant
	var ant_base := Vector3(float(ant_arr[0]), float(ant_arr[1]), float(ant_arr[2]))
	var ant := MeshInstance3D.new(); ant.mesh = cyl_mesh; ant.material_override = mat_dark_steel
	ant.scale = Vector3(0.026, 1.85, 0.026); ant.position = ant_base + Vector3(0.0, 0.90, 0.0)
	tur_piv.add_child(ant)
	if String(spec["faction"]) == "US":
		var fl_b := MeshInstance3D.new(); fl_b.mesh = box_mesh; fl_b.material_override = mat_ua_blue
		fl_b.scale = Vector3(0.018, 0.14, 0.42); fl_b.position = ant_base + Vector3(0.0, 1.72, 0.22)
		tur_piv.add_child(fl_b)
		var fl_y := MeshInstance3D.new(); fl_y.mesh = box_mesh; fl_y.material_override = mat_ua_yellow
		fl_y.scale = Vector3(0.018, 0.14, 0.42); fl_y.position = ant_base + Vector3(0.0, 1.58, 0.22)
		tur_piv.add_child(fl_y)

	var muz := Node3D.new()
	muz.position = Vector3(float(muz_arr[0]), float(muz_arr[1]), float(muz_arr[2]))
	bar_piv.add_child(muz)
	var mflash := MeshInstance3D.new(); mflash.mesh = sph_mesh; mflash.material_override = mat_muzzle
	mflash.scale = Vector3(1.1, 1.1, 2.2); mflash.visible = false
	muz.add_child(mflash)

	return {"root": root, "turret": tur_piv, "barrel": bar_piv, "muzzle": muz, "mflash": mflash, "rig": rig}

func _find_first_typed(node: Node, tname: String) -> Node:
	if node.get_class() == tname:
		return node
	for ch in node.get_children():
		var f := _find_first_typed(ch, tname)
		if f != null:
			return f
	return null

func _apply_soldier_mat_recursive(node: Node, smat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = smat
	for ch in node.get_children():
		_apply_soldier_mat_recursive(ch, smat)

func _build_rpg7_visual() -> Dictionary:
	var r := Node3D.new()
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.46, 0.25, 0.12); wood_mat.roughness = 0.62; wood_mat.metallic = 0.08
	var olive_mat := StandardMaterial3D.new()
	olive_mat.albedo_color = Color(0.24, 0.30, 0.18); olive_mat.roughness = 0.56; olive_mat.metallic = 0.22
	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color(0.08, 0.24, 0.28); lens_mat.roughness = 0.10; lens_mat.metallic = 0.88

	# Main steel launch tube (-Z front .. +Z rear)
	var tube := MeshInstance3D.new(); tube.mesh = cyl_mesh; tube.material_override = mat_dark_steel
	tube.scale = Vector3(0.044, 0.96, 0.044); tube.rotation_degrees.x = 90.0
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(tube)

	# Laminated wood center heat-shield wrap
	var wood := MeshInstance3D.new(); wood.mesh = cyl_mesh; wood.material_override = wood_mat
	wood.scale = Vector3(0.058, 0.34, 0.058); wood.rotation_degrees.x = 90.0
	wood.position = Vector3(0.0, 0.0, 0.04)
	wood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(wood)

	# Flared rear Venturi exhaust bell (+Z)
	var bell := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 0.022; bm.bottom_radius = 0.046; bm.height = 0.16; bm.radial_segments = 12
	bell.mesh = bm; bell.material_override = mat_dark_steel; bell.rotation_degrees.x = 90.0
	bell.position = Vector3(0.0, 0.0, 0.52)
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(bell)

	# Front pistol grip + rear secondary grip + PGO-7 optical sight
	var grip := MeshInstance3D.new(); grip.mesh = box_mesh; grip.material_override = wood_mat
	grip.scale = Vector3(0.032, 0.12, 0.044); grip.position = Vector3(0.0, -0.075, -0.18)
	grip.rotation_degrees.x = 14.0; grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(grip)
	var rgrip := MeshInstance3D.new(); rgrip.mesh = box_mesh; rgrip.material_override = mat_dark_steel
	rgrip.scale = Vector3(0.028, 0.10, 0.038); rgrip.position = Vector3(0.0, -0.068, 0.06)
	rgrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(rgrip)
	var sight := MeshInstance3D.new(); sight.mesh = box_mesh; sight.material_override = mat_dark_steel
	sight.scale = Vector3(0.036, 0.072, 0.14); sight.position = Vector3(-0.044, 0.045, -0.06)
	sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(sight)
	var lens := MeshInstance3D.new(); lens.mesh = cyl_mesh; lens.material_override = lens_mat
	lens.scale = Vector3(0.028, 0.02, 0.028); lens.rotation_degrees.x = 90.0
	lens.position = Vector3(-0.044, 0.062, -0.13)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(lens)

	# Loaded PG-7VL 85mm HEAT Warhead protruding from front (-Z)
	var wh := Node3D.new(); wh.position = Vector3(0.0, 0.0, -0.48); r.add_child(wh)
	var stem := MeshInstance3D.new(); stem.mesh = cyl_mesh; stem.material_override = mat_dark_steel
	stem.scale = Vector3(0.036, 0.14, 0.036); stem.rotation_degrees.x = 90.0; stem.position = Vector3(0.0, 0.0, -0.04)
	stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wh.add_child(stem)
	var bulb := MeshInstance3D.new()
	var b_m := CylinderMesh.new(); b_m.top_radius = 0.056; b_m.bottom_radius = 0.026; b_m.height = 0.14; b_m.radial_segments = 14
	bulb.mesh = b_m; bulb.material_override = olive_mat; bulb.rotation_degrees.x = -90.0
	bulb.position = Vector3(0.0, 0.0, -0.16); bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wh.add_child(bulb)
	var cone := MeshInstance3D.new()
	var c_m := CylinderMesh.new(); c_m.top_radius = 0.010; c_m.bottom_radius = 0.056; c_m.height = 0.18; c_m.radial_segments = 14
	cone.mesh = c_m; cone.material_override = olive_mat; cone.rotation_degrees.x = -90.0
	cone.position = Vector3(0.0, 0.0, -0.32); cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wh.add_child(cone)
	var tip := MeshInstance3D.new(); tip.mesh = cyl_mesh; tip.material_override = mat_dark_steel
	tip.scale = Vector3(0.016, 0.06, 0.016); tip.rotation_degrees.x = 90.0
	tip.position = Vector3(0.0, 0.0, -0.43); tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wh.add_child(tip)
	return {"root": r, "warhead": wh}


# ---------- Build 1:1 Rigged 3D Infantry Soldier (Skeleton3D + M4/AKM/RPG-7) ----------
func build_soldier_visual(spec: Dictionary, parent: Node3D) -> Dictionary:
	init_assets()
	var root := Node3D.new()
	parent.add_child(root)
	var fac := String(spec["faction"])
	var smat := _get_soldier_mat(fac)

	var char_node: Node3D = null
	var anim: AnimationPlayer = null
	var skel: Skeleton3D = null
	if soldier_scene != null:
		char_node = soldier_scene.instantiate() as Node3D
		char_node.scale = Vector3.ONE * soldier_height_scale
		root.add_child(char_node)
		_apply_soldier_mat_recursive(char_node, smat)
		anim = _find_first_typed(char_node, "AnimationPlayer") as AnimationPlayer
		skel = _find_first_typed(char_node, "Skeleton3D") as Skeleton3D
		if anim != null:
			for aname in anim.get_animation_list():
				var a := anim.get_animation(aname)
				if a != null:
					a.loop_mode = Animation.LOOP_LINEAR
			if anim.has_animation("Idle"):
				anim.play("Idle")

	# Grenadier (at_ammo >= 5) holds loaded RPG-7 on right shoulder; Assault holds M4 / AKM!
	var is_at := (int(spec.get("at_ammo", 0)) >= 5 or String(spec.get("id", "")) in ["ua_at", "ru_at"])
	var w_holder := Node3D.new()
	if is_at:
		w_holder.position = Vector3(0.22, 1.40, -0.06)
		w_holder.rotation_degrees = Vector3(3.0, 4.0, 0.0)
	else:
		w_holder.position = Vector3(0.18, 1.18, -0.30)
		w_holder.rotation_degrees = Vector3(-4.0, 6.0, 0.0)
	root.add_child(w_holder)

	if is_at:
		var rpg_d := _build_rpg7_visual()
		w_holder.add_child(rpg_d["root"])
	else:
		var w_mi := MeshInstance3D.new()
		w_mi.mesh = m_rifle_m4 if String(spec.get("weapon_id", "m4")) == "m4" else m_rifle_akm
		_enhance_weapon_mesh(w_mi)
		w_holder.add_child(w_mi)

	var muz := Node3D.new()
	muz.position = Vector3(0.0, 0.0, -0.92 if is_at else -0.46)
	w_holder.add_child(muz)
	var mflash := MeshInstance3D.new(); mflash.mesh = sph_mesh; mflash.material_override = mat_muzzle
	mflash.scale = Vector3(0.14, 0.14, 0.34); mflash.visible = false
	muz.add_child(mflash)

	return {"root": root, "anim": anim, "skeleton": skel, "weapon": w_holder, "muzzle": muz, "mflash": mflash}

# ---------- 1st-Person Infantry Viewmodel (PBR M4 / AKM / Lower RPG-7 w/ Warhead) ----------
func attach_infantry_viewmodel(cam: Camera3D, spec: Dictionary) -> void:
	detach_infantry_viewmodel()
	init_assets()
	viewmodel_root = Node3D.new()
	viewmodel_root.name = "InfantryViewmodel"
	cam.add_child(viewmodel_root)

	vm_rifle = Node3D.new()
	var r_mi := MeshInstance3D.new()
	r_mi.mesh = m_rifle_m4 if String(spec.get("weapon_id", "m4")) == "m4" else m_rifle_akm
	r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_enhance_weapon_mesh(r_mi)
	vm_rifle.add_child(r_mi)
	vm_rifle.position = Vector3(0.20, -0.19, -0.44)
	viewmodel_root.add_child(vm_rifle)

	var rpg_d := _build_rpg7_visual()
	vm_rpg = rpg_d["root"] as Node3D
	vm_rpg_warhead = rpg_d["warhead"] as Node3D
	vm_rpg.position = Vector3(0.24, -0.29, -0.44)
	vm_rpg.visible = false
	viewmodel_root.add_child(vm_rpg)

	vm_muzzle_flash = MeshInstance3D.new()
	vm_muzzle_flash.mesh = sph_mesh
	vm_muzzle_flash.material_override = mat_muzzle
	vm_muzzle_flash.scale = Vector3(0.08, 0.08, 0.24)
	vm_muzzle_flash.position = Vector3(0.22, -0.18, -0.98)
	vm_muzzle_flash.visible = false
	viewmodel_root.add_child(vm_muzzle_flash)

func detach_infantry_viewmodel() -> void:
	if viewmodel_root != null and is_instance_valid(viewmodel_root):
		viewmodel_root.queue_free()
	viewmodel_root = null
	vm_rifle = null
	vm_rpg = null
	vm_rpg_warhead = null
	vm_muzzle_flash = null

# ---------- Spawn Unified Combined-Arms Urban Skirmish ----------
func clear_battle() -> void:
	detach_infantry_viewmodel()
	if container != null and is_instance_valid(container):
		container.queue_free()
	container = null
	units.clear()
	projectiles.clear()
	casings.clear()
	player_unit = {}
	active_kills_ru = 0
	active_kills_us = 0
	tank_optic_mode = 0
	spread_bloom = 0.0
	recoil_kick_p = 0.0
	recoil_kick_y = 0.0
	is_crouching = false
	is_sprinting = false
	hitmarker_t = 0.0
	hit_callout_t = 0.0
	player_vel_y = 0.0
	player_grounded = true
	player_dmg_flash = 0.0
	killfeed.clear()
	_cs_idx_us = 0
	_cs_idx_ru = 0

func _find_open_street_pos(base_x: float, base_z: float, rad: float, rng: RandomNumberGenerator) -> Vector3:
	for _t in range(28):
		var px := base_x + rng.randf_range(-rad, rad)
		var pz := base_z + rng.randf_range(-rad, rad)
		var py: float = WorldBuilder.terrain_height(px, pz)
		if py < 2.0:
			continue
		var p := Vector3(px, py + 1.5, pz)
		var hit: Dictionary = WorldBuilder.check_seg_collision(p - Vector3(0.0, 0.0, 2.5), p + Vector3(0.0, 0.0, 2.5), 3.6)
		if not bool(hit.get("hit", false)):
			return Vector3(px, py, pz)
	var fy: float = WorldBuilder.terrain_height(base_x, base_z)
	return Vector3(base_x, fy, base_z)

func spawn_urban_battle(game, world_root: Node3D, role: String, pl_faction: String, tank_id: String, inf_id: String) -> void:
	clear_battle()
	init_assets()
	container = Node3D.new()
	container.name = "UrbanCombinedArms"
	world_root.add_child(container)

	var cities: Array = WorldBuilder.CITY_SPECS
	var best_idx := 0
	var best_d := 1e9
	for i in range(cities.size()):
		var cs: Array = cities[i]
		var d := Vector2(float(cs[1]), float(cs[2])).length()
		if d < best_d:
			best_d = d; best_idx = i
	var cspec: Array = cities[best_idx]
	var ccx := float(cspec[1]); var ccz := float(cspec[2])
	city_center = Vector3(ccx, WorldBuilder.terrain_height(ccx, ccz), ccz)
	city_info = {"name": str(cspec[0]), "center": city_center, "radius": float(cspec[3])}

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(ccx * 13.0 + ccz * 7.0)) + 901

	var us_tanks := ["t64bv", "t84", "leo2a4"]
	var ru_tanks := ["t90m", "t72b3", "t80bvm"]
	for fac in ["US", "RU"]:
		var side_x: float = ccx + (235.0 if String(fac) == "US" else -235.0)
		var yaw: float = (PI * 0.5) if String(fac) == "US" else (-PI * 0.5)
		var tlist: Array = us_tanks if String(fac) == "US" else ru_tanks
		for ti in range(4):
			var is_pl: bool = (role == "tank" and String(fac) == pl_faction and ti == 0)
			var tid := tank_id if is_pl else String(tlist[ti % tlist.size()])
			var sp_t := find_tank_spec(fac, tid)
			var pos := _find_open_street_pos(side_x, ccz + (float(ti) - 1.5) * 85.0, 125.0, rng)
			var u := _create_unit(game, "tank", fac, sp_t, pos, yaw, is_pl)
			if is_pl:
				player_unit = u
				cam_yaw = yaw; cam_pitch = -0.10
		var iid := "ua_rifle" if fac == "US" else "ru_rifle"
		for ii in range(8):
			var is_pl_i: bool = (role == "infantry" and String(fac) == pl_faction and ii == 0)
			var sp_i := find_inf_spec(fac, inf_id if is_pl_i else (iid if ii % 3 != 2 else ("ua_at" if fac == "US" else "ru_at")))
			var pos_i := _find_open_street_pos(side_x + (-35.0 if fac == "US" else 35.0), ccz + (float(ii) - 3.5) * 42.0, 110.0, rng)
			var ui := _create_unit(game, "infantry", fac, sp_i, pos_i, yaw, is_pl_i)
			if is_pl_i:
				player_unit = ui
				cam_yaw = yaw; cam_pitch = 0.0
				player_weapon_slot = 0
				if game.cam != null:
					attach_infantry_viewmodel(game.cam, sp_i)

func _create_unit(game, kind: String, fac: String, spec: Dictionary, pos: Vector3, yaw: float, is_player: bool) -> Dictionary:
	var vis: Dictionary = build_tank_visual(spec, container) if kind == "tank" else build_soldier_visual(spec, container)
	var node: Node3D = vis["root"]
	node.position = pos
	node.rotation.y = yaw
	var max_hp := float(spec["hp"])
	var csign := String(spec["name"]) if is_player else ""
	if not is_player:
		if fac == "US":
			csign = US_CALLSIGNS[_cs_idx_us % US_CALLSIGNS.size()]
			_cs_idx_us += 1
		else:
			csign = RU_CALLSIGNS[_cs_idx_ru % RU_CALLSIGNS.size()]
			_cs_idx_ru += 1
	var u := {
		"kind": kind, "faction": fac, "spec": spec, "is_player": is_player,
		"callsign": csign,
		"node": node, "turret": vis.get("turret", null), "barrel": vis.get("barrel", null),
		"rig": vis.get("rig", {}), "anim": vis.get("anim", null),
		"muzzle": vis["muzzle"], "mflash": vis["mflash"],
		"pos": pos, "vel": Vector3.ZERO, "yaw": yaw, "turret_yaw": 0.0, "gun_pitch": 0.0,
		"hp": max_hp, "max_hp": max_hp, "alive": true, "speed": 0.0,
		"fire_cd": 0.0, "mg_cd": 0.0, "reload_t": 0.0, "flash_t": 0.0,
		"mag": int(spec.get("mag", 30)), "max_mag": int(spec.get("mag", 30)),
		"at_ammo": int(spec.get("at_ammo", 3)), "grenades": int(spec.get("grenades", 3)),
		"smoke_ammo": 3, "ai_timer": randf_range(0.5, 2.2), "ai_goal": pos,
		"ai_strafe_dir": 1.0 if randf() < 0.5 else -1.0, "ai_strafe_t": randf_range(0.8, 2.0),
		"ai_burst": 0, "ai_burst_cd": randf_range(0.2, 0.8),
		"ground_target": null,
	}
	if not is_player and game != null and game.ground_targets != null:
		var gt := {
			"node": node, "pos": pos + Vector3(0.0, 1.5, 0.0),
			"hp": max_hp, "max_hp": max_hp, "alive": true,
			"faction": fac, "kind": "TANK" if kind == "tank" else "INFANTRY",
			"name": String(spec["name"]), "score": 320 if kind == "tank" else 120,
			"urban_unit": u,
		}
		game.ground_targets.append(gt)
		u["ground_target"] = gt
	units.append(u)
	return u

func handle_mouse_motion(rel: Vector2, sens: float) -> void:
	mouse_yaw_accum -= rel.x * 0.0024 * sens
	mouse_pitch_accum -= rel.y * 0.0020 * sens

func cycle_tank_optics() -> void:
	tank_optic_mode = (tank_optic_mode + 1) % 4

func switch_infantry_weapon(slot: int) -> void:
	var nxt := clampi(slot, 0, 1)
	if nxt != player_weapon_slot:
		vm_equip_t = 0.28
	player_weapon_slot = nxt
	if vm_rifle != null: vm_rifle.visible = (player_weapon_slot == 0)
	if vm_rpg != null: vm_rpg.visible = (player_weapon_slot == 1)

func _move_with_city_collision(pos: Vector3, step: Vector3, radius: float) -> Vector3:
	var nxt := pos + step
	var hit: Dictionary = WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.35, 0.0), nxt + Vector3(0.0, 1.35, 0.0), radius)
	if bool(hit.get("hit", false)):
		var try_x := pos + Vector3(step.x, 0.0, 0.0)
		if not bool(WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.35, 0.0), try_x + Vector3(0.0, 1.35, 0.0), radius).get("hit", false)):
			nxt = try_x
		else:
			var try_z := pos + Vector3(0.0, 0.0, step.z)
			if not bool(WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.35, 0.0), try_z + Vector3(0.0, 1.35, 0.0), radius).get("hit", false)):
				nxt = try_z
			else:
				nxt = pos
	nxt.y = WorldBuilder.terrain_height(nxt.x, nxt.z)
	return nxt

func _spawn_shell_casing(origin: Vector3, right_v: Vector3, up_v: Vector3) -> void:
	if container == null or not is_instance_valid(container) or casings.size() > 28:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = cyl_mesh; mi.material_override = mat_brass
	mi.scale = Vector3(0.014, 0.042, 0.014)
	mi.position = origin
	container.add_child(mi)
	var v := right_v * randf_range(2.2, 3.4) + up_v * randf_range(1.6, 2.6) + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
	casings.append({"node": mi, "pos": origin, "vel": v, "life": 1.15})

func _fire_projectile(u: Dictionary, origin: Vector3, dir: Vector3, pkind: String, spd: float, dmg: float, splash_r: float, game, wkey: String = "m4") -> void:
	var mi := MeshInstance3D.new()
	var drag := 0.00055
	var grav := 9.81
	var boost_t := 0.0
	var boost_v := 0.0
	if pkind == "shell":
		mi.mesh = cyl_mesh; mi.material_override = mat_shell; mi.scale = Vector3(0.14, 1.6, 0.14)
		var wb: Dictionary = WEAPON_BALLISTICS["apfsds"]
		drag = float(wb["drag"]); grav = float(wb["grav"])
	elif pkind == "rpg":
		mi.mesh = cyl_mesh; mi.material_override = mat_tracer_ru; mi.scale = Vector3(0.11, 1.1, 0.11)
		var wb_r: Dictionary = WEAPON_BALLISTICS["rpg7"]
		drag = float(wb_r["drag"]); grav = float(wb_r["grav"])
		boost_t = float(wb_r["boost_dur"]); boost_v = float(wb_r["booster_vel"])
	elif pkind == "grenade":
		mi.mesh = sph_mesh; mi.material_override = mat_dark_steel; mi.scale = Vector3(0.20, 0.20, 0.20)
		drag = 0.0025; grav = 14.0
	else:
		mi.mesh = cyl_mesh
		mi.material_override = mat_tracer_ua if String(u["faction"]) == "US" else mat_tracer_ru
		mi.scale = Vector3(0.032, 1.4, 0.032)
		var wb_b: Dictionary = WEAPON_BALLISTICS.get(wkey, WEAPON_BALLISTICS["m4"])
		drag = float(wb_b.get("drag", 0.00055)); grav = float(wb_b.get("grav", 9.81))

	mi.position = origin
	if container != null and is_instance_valid(container):
		container.add_child(mi)
	projectiles.append({
		"node": mi, "pos": origin, "vel": dir.normalized() * spd,
		"grav": grav, "drag": drag, "boost_t": boost_t, "boost_v": boost_v,
		"kind": pkind, "wkey": wkey, "faction": String(u["faction"]), "shooter": u,
		"dmg": dmg, "splash_r": splash_r, "life": 4.5 if pkind in ["shell", "rpg", "grenade"] else 1.85,
	})
	u["flash_t"] = 0.08
	if u.get("mflash", null) != null:
		(u["mflash"] as MeshInstance3D).visible = true
	if bool(u["is_player"]) and game != null:
		if pkind == "shell" or pkind == "rpg":
			game._play_sfx_bus("explosion", -5.0, SettingsManager.BUS_WEAPONS, 0.04)
		else:
			game._play_sfx_bus("cannon", -9.0, SettingsManager.BUS_WEAPONS, 0.02)

static func seg_sphere_hit(p0: Vector3, p1: Vector3, center: Vector3, radius: float) -> float:
	var d := p1 - p0
	var f := p0 - center
	var a := d.dot(d)
	if a < 1e-8:
		return 0.0 if f.length_squared() <= radius * radius else -1.0
	var b := 2.0 * f.dot(d)
	var c := f.dot(f) - radius * radius
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var sq := sqrt(disc)
	var t := (-b - sq) / (2.0 * a)
	if t >= 0.0 and t <= 1.0:
		return t
	if c <= 0.0:
		return 0.0
	return -1.0

static func evaluate_tank_armor_hit(p0: Vector3, p1: Vector3, tank_pos: Vector3, tank_yaw: float, pkind: String, wkey: String) -> Dictionary:
	var inv_b := Basis(Vector3.UP, -tank_yaw)
	var lp0 := inv_b * (p0 - (tank_pos + Vector3(0.0, 1.35, 0.0)))
	var lp1 := inv_b * (p1 - (tank_pos + Vector3(0.0, 1.35, 0.0)))
	var d := lp1 - lp0
	var half := Vector3(1.86, 1.38, 3.65)
	var tmin := 0.0
	var tmax := 1.0
	var hit_axis := -1
	var hit_sign := 1.0
	for ax in range(3):
		var o := lp0[ax]
		var dv := d[ax]
		var h := half[ax]
		if absf(dv) < 1e-6:
			if o < -h or o > h:
				return {"hit": false}
		else:
			var t1 := (-h - o) / dv
			var t2 := (h - o) / dv
			var s := -1.0
			if t1 > t2:
				var tmp := t1; t1 = t2; t2 = tmp; s = 1.0
			if t1 > tmin:
				tmin = t1; hit_axis = ax; hit_sign = s
			if t2 < tmax:
				tmax = t2
			if tmin > tmax:
				return {"hit": false}
	var hp_local := lp0 + d * tmin
	var ldir := d.normalized()
	var n_local := Vector3.ZERO
	if hit_axis >= 0:
		n_local[hit_axis] = hit_sign
	else:
		n_local = -ldir
	var cos_inc := absf(ldir.dot(n_local))
	# Bullet vs Heavy Tank Armor
	if pkind == "bullet":
		if wkey == "coax":
			if hp_local.z > 1.85:
				return {"hit": true, "t": tmin, "mul": 0.45, "tag": "ПРОБИТИЕ КОРМЫ"}
			return {"hit": true, "t": tmin, "mul": 0.14, "tag": "БРОНЯ"}
		return {"hit": true, "t": tmin, "mul": 0.03, "tag": "БРОНЯ НЕ ПРОБИТА"}
	# Heavy APFSDS / RPG-7 vs Directional Armor
	if hp_local.z > 1.85:
		return {"hit": true, "t": tmin, "mul": 1.55, "tag": "КРИТ · ДВИГАТЕЛЬ"}
	if hp_local.z < -1.85:
		if cos_inc < 0.34 and pkind == "shell":
			return {"hit": true, "t": tmin, "mul": 0.08, "tag": "РИКОШЕТ"}
		return {"hit": true, "t": tmin, "mul": 0.56, "tag": "ЛОБОВАЯ БРОНЯ"}
	return {"hit": true, "t": tmin, "mul": 1.05, "tag": "ПРОБИТИЕ"}

func apply_damage_to_unit(u: Dictionary, dmg: float, game, killer_is_player: bool = false, killer_name: String = "", wpn_name: String = "", is_hs: bool = false) -> void:
	if not bool(u.get("alive", false)):
		return
	u["hp"] = maxf(0.0, float(u["hp"]) - dmg)
	if bool(u["is_player"]):
		player_dmg_flash = 0.48
		recoil_kick_p = clampf(recoil_kick_p + 0.022, 0.0, 0.24)
		if game != null and game.vfx != null:
			game.vfx.spawn_smoke(Vector3(u["pos"]) + Vector3(0.0, 1.3, 0.0), 5, 0.35, 0.35, Vector3(0.0, 1.0, 0.0), 0.4)
	var gt = u.get("ground_target", null)
	if gt != null:
		gt["hp"] = u["hp"]
	if float(u["hp"]) <= 0.0:
		u["alive"] = false
		if gt != null:
			gt["alive"] = false
		if String(u["faction"]) == "US": active_kills_ru += 1
		else: active_kills_us += 1
		if killer_name != "":
			killfeed.push_front({
				"killer": killer_name,
				"victim": String(u.get("callsign", u["spec"]["name"])),
				"wpn": wpn_name if wpn_name != "" else "ОГОНЬ",
				"hs": is_hs,
				"ally_kill": (game != null and String(u["faction"]) != String(game.selected_faction)),
				"ttl": 5.5,
			})
			if killfeed.size() > 4:
				killfeed.resize(4)
		var nd: Node3D = u["node"]
		if nd != null and is_instance_valid(nd):
			if String(u["kind"]) == "tank":
				nd.rotation_degrees.z = 7.0
			else:
				var anim: AnimationPlayer = u.get("anim", null)
				if anim != null:
					anim.stop()
				nd.rotation_degrees.x = -86.0
				nd.position.y += 0.18
		if game != null and game.vfx != null:
			game.vfx.spawn_explosion(Vector3(u["pos"]) + Vector3(0.0, 1.5, 0.0), 1.4 if String(u["kind"]) == "tank" else 0.38)
		if killer_is_player and game != null:
			hitmarker_t = 0.28; hitmarker_kind = "kill"
			var pts := 2 if String(u["kind"]) == "tank" else 1
			var pfac: String = String(game.selected_faction)
			game.score[pfac] = int(game.score[pfac]) + pts
			game.ground_kills[pfac] = int(game.ground_kills[pfac]) + 1
			game._show_banner("УНИЧТОЖЕН %s  +%d" % [String(u["spec"]["name"]).to_upper(), pts], Color(1.0, 0.84, 0.26), 2.4)
			if game.profile_mgr != null:
				game.profile_mgr.record_event("ground_kill", {"kind": String(u["kind"])})
		if bool(u["is_player"]) and game != null:
			u["hp"] = float(u["max_hp"]); u["alive"] = true
			if nd != null and is_instance_valid(nd): nd.rotation_degrees = Vector3.ZERO
			var side_x := city_center.x + (220.0 if String(u["faction"]) == "US" else -220.0)
			var gy: float = WorldBuilder.terrain_height(side_x, city_center.z)
			u["pos"] = Vector3(side_x, gy, city_center.z)
			nd.position = u["pos"]
			game._show_banner("ПОДКРЕПЛЕНИЕ ПРИБЫЛО В ГОРОД!", Color(0.95, 0.65, 0.25), 2.5)

func step(dt: float, game) -> void:
	if container == null or not is_instance_valid(container):
		return
	var pl_role: String = String(game.game_role)
	hitmarker_t = maxf(0.0, hitmarker_t - dt)
	hit_callout_t = maxf(0.0, hit_callout_t - dt)
	player_dmg_flash = maxf(0.0, player_dmg_flash - dt)
	for ki in range(killfeed.size() - 1, -1, -1):
		killfeed[ki]["ttl"] = float(killfeed[ki]["ttl"]) - dt
		if float(killfeed[ki]["ttl"]) <= 0.0:
			killfeed.remove_at(ki)

	for u in units:
		var gt = u.get("ground_target", null)
		if gt != null and bool(u["alive"]) and not bool(gt.get("alive", true)):
			apply_damage_to_unit(u, 9999.0, game, false)
		elif gt != null and bool(u["alive"]) and float(gt.get("hp", 999.0)) < float(u["hp"]):
			apply_damage_to_unit(u, float(u["hp"]) - float(gt["hp"]), game, false)

	if not player_unit.is_empty() and bool(player_unit["alive"]) and pl_role in ["tank", "infantry"]:
		cam_yaw += mouse_yaw_accum
		cam_pitch = clampf(cam_pitch + mouse_pitch_accum, -0.58 if pl_role == "tank" else -1.25, 0.42 if pl_role == "tank" else 1.25)
		mouse_yaw_accum = 0.0; mouse_pitch_accum = 0.0
		if pl_role == "tank":
			_step_player_tank(player_unit, dt, game)
		else:
			_step_player_infantry(player_unit, dt, game)

	for u in units:
		if not bool(u["alive"]): continue
		u["fire_cd"] = maxf(0.0, float(u["fire_cd"]) - dt)
		u["mg_cd"] = maxf(0.0, float(u["mg_cd"]) - dt)
		if float(u["flash_t"]) > 0.0:
			u["flash_t"] = maxf(0.0, float(u["flash_t"]) - dt)
			if float(u["flash_t"]) <= 0.0 and u.get("mflash", null) != null:
				(u["mflash"] as MeshInstance3D).visible = false
		if not bool(u["is_player"]):
			_step_ai_unit(u, dt, game)
		var gt2 = u.get("ground_target", null)
		if gt2 != null and bool(u["alive"]):
			gt2["pos"] = Vector3(u["pos"]) + Vector3(0.0, 1.5, 0.0)

	_step_projectiles(dt, game)
	_step_casings(dt)

func _step_casings(dt: float) -> void:
	for i in range(casings.size() - 1, -1, -1):
		var c: Dictionary = casings[i]
		c["life"] = float(c["life"]) - dt
		var v: Vector3 = c["vel"]
		v.y -= 9.81 * dt
		var p: Vector3 = Vector3(c["pos"]) + v * dt
		c["vel"] = v; c["pos"] = p
		var nd: MeshInstance3D = c["node"]
		if nd != null and is_instance_valid(nd):
			nd.position = p
			nd.rotate_x(dt * 18.0); nd.rotate_z(dt * 12.0)
		if float(c["life"]) <= 0.0:
			if nd != null and is_instance_valid(nd): nd.queue_free()
			casings.remove_at(i)

func _step_player_tank(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var rig: Dictionary = u.get("rig", {})
	var dep_rad := deg_to_rad(float(rig.get("dep_deg", -6.0)))
	var elev_rad := deg_to_rad(float(rig.get("elev_deg", 15.0)))
	var thr := (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
	var steer := (1.0 if Input.is_key_pressed(KEY_A) else 0.0) - (1.0 if Input.is_key_pressed(KEY_D) else 0.0)
	var max_s := float(sp["max_spd"])
	var tgt_s := thr * (max_s if thr >= 0.0 else max_s * 0.42)
	u["speed"] = move_toward(float(u["speed"]), tgt_s, dt * 16.0)
	u["yaw"] = float(u["yaw"]) + steer * float(sp["turn_rate"]) * dt * (0.75 if absf(float(u["speed"])) > 2.0 else 1.0)
	var fwd := Vector3(-sin(float(u["yaw"])), 0.0, -cos(float(u["yaw"])))
	u["pos"] = _move_with_city_collision(Vector3(u["pos"]), fwd * float(u["speed"]) * dt, 3.45)

	var nd: Node3D = u["node"]
	nd.position = u["pos"]
	nd.rotation.y = float(u["yaw"])

	var rel_tur := wrapf(cam_yaw - float(u["yaw"]), -PI, PI)
	u["turret_yaw"] = wrapf(move_toward(float(u["turret_yaw"]), rel_tur, float(sp["turret_spd"]) * dt), -PI, PI)
	u["gun_pitch"] = clampf(cam_pitch, dep_rad, elev_rad)
	var tur: Node3D = u["turret"]
	if tur != null:
		tur.rotation.y = float(u["turret_yaw"])
	var bar: Node3D = u.get("barrel", null)
	var brec := move_toward(float(u.get("barrel_recoil", 0.0)), 0.0, dt * 1.45)
	u["barrel_recoil"] = brec
	if bar != null:
		bar.rotation.x = float(u["gun_pitch"])
		var bp_arr: Array = rig.get("barrel_pivot", [0.0, 0.30, -1.25])
		bar.position.z = float(bp_arr[2]) + brec
	nd.rotation.x = lerpf(nd.rotation.x, -brec * 0.08 + thr * 0.015, 1.0 - exp(-8.0 * dt))

	var aim_yaw := float(u["yaw"]) + float(u["turret_yaw"])
	var aim_dir := Vector3(-sin(aim_yaw) * cos(float(u["gun_pitch"])), sin(float(u["gun_pitch"])), -cos(aim_yaw) * cos(float(u["gun_pitch"]))).normalized()
	var muz_pos: Vector3 = (u["muzzle"] as Node3D).global_position

	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)) and float(u["fire_cd"]) <= 0.0:
		u["fire_cd"] = float(sp["reload_s"])
		u["barrel_recoil"] = 0.42
		_fire_projectile(u, muz_pos, aim_dir, "shell", float(sp["shell_spd"]), float(sp["shell_dmg"]), float(sp["splash_r"]), game, "apfsds")
		if game.vfx != null:
			game.vfx.spawn_explosion(muz_pos, 0.35)
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_F)) and float(u["mg_cd"]) <= 0.0:
		u["mg_cd"] = 0.095
		var spr := Vector3(randf_range(-0.008, 0.008), randf_range(-0.008, 0.008), randf_range(-0.008, 0.008))
		_fire_projectile(u, muz_pos + Vector3(0.32, 0.32, 0.0), (aim_dir + spr).normalized(), "bullet", 850.0, 38.0, 0.0, game, "coax")

	var cam: Camera3D = game.cam
	if cam != null:
		var look_dir := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch)).normalized()
		if tank_optic_mode == 0:
			cam.fov = 66.0
			var pivot := Vector3(u["pos"]) + Vector3(0.0, 3.0, 0.0)
			var cpos := pivot - look_dir * 11.5 + Vector3(0.0, 1.35, 0.0)
			cpos.y = maxf(cpos.y, WorldBuilder.terrain_height(cpos.x, cpos.z) + 1.2)
			cam.look_at_from_position(cpos, pivot + look_dir * 45.0, Vector3.UP)
		else:
			cam.fov = 52.0 if tank_optic_mode == 1 else (18.0 if tank_optic_mode == 2 else 9.0)
			var gpos := Vector3(u["pos"]) + Vector3(0.0, 2.38, 0.0) + aim_dir * 1.15
			cam.look_at_from_position(gpos, gpos + aim_dir * 250.0, Vector3.UP)

func _step_player_infantry(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var wid := String(sp.get("weapon_id", "m4"))
	var wb: Dictionary = WEAPON_BALLISTICS.get(wid, WEAPON_BALLISTICS["m4"])
	var fwd_i := (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
	var str_i := (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
	is_crouching = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	is_sprinting = Input.is_key_pressed(KEY_SHIFT) and fwd_i > 0.1 and not is_crouching
	var spd := float(sp["sprint_spd"]) if is_sprinting else (float(sp["spd"]) * (0.55 if is_crouching else 1.0))

	var b_down := Input.is_key_pressed(KEY_B)
	if b_down and not _b_prev_down:
		fire_mode_semi = not fire_mode_semi
	_b_prev_down = b_down

	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var mv := (fwd * fwd_i + right * str_i)
	var moving := mv.length() > 0.01
	if moving:
		mv = mv.normalized() * spd
		vm_bob_t += dt * (11.5 if is_sprinting else 7.4)
	vm_sway_t += dt * 1.8
	var space_down := Input.is_key_pressed(KEY_SPACE)
	if space_down and not _space_prev_down and player_grounded:
		player_vel_y = 5.6
		player_grounded = false
		is_crouching = false
	_space_prev_down = space_down

	var next_p := _move_with_city_collision(Vector3(u["pos"]), mv * dt, 0.42)
	var gy_floor: float = WorldBuilder.terrain_height(next_p.x, next_p.z)
	if not player_grounded or player_vel_y > 0.01:
		player_vel_y -= 16.0 * dt
		var ny := float(u["pos"].y) + player_vel_y * dt
		if ny <= gy_floor:
			ny = gy_floor
			player_vel_y = 0.0
			player_grounded = true
		next_p.y = ny
	u["pos"] = next_p
	u["yaw"] = cam_yaw
	var nd: Node3D = u["node"]
	nd.position = u["pos"]
	nd.rotation.y = cam_yaw
	nd.visible = false

	# Reload [R]
	var rld_dur := float(wb.get("reload", 2.1))
	if float(u["reload_t"]) > 0.0:
		u["reload_t"] = maxf(0.0, float(u["reload_t"]) - dt)
		if float(u["reload_t"]) <= 0.0:
			u["mag"] = int(u["max_mag"])
	elif Input.is_key_pressed(KEY_R) and int(u["mag"]) < int(u["max_mag"]):
		u["reload_t"] = rld_dur

	# ADS [RMB]
	var want_ads := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and float(u["reload_t"]) <= 0.0 and not is_sprinting
	ads_t = move_toward(ads_t, 1.0 if want_ads else 0.0, dt * 9.0)

	# Decay recoil & dynamic spread bloom
	recoil_kick_p = lerpf(recoil_kick_p, 0.0, 1.0 - exp(-11.0 * dt))
	recoil_kick_y = lerpf(recoil_kick_y, 0.0, 1.0 - exp(-11.0 * dt))
	spread_bloom = maxf(0.0, spread_bloom - dt * 0.085)

	var eye_h := 1.08 if is_crouching else 1.64
	var eye_pos := Vector3(u["pos"]) + Vector3(0.0, eye_h, 0.0)
	var eff_pitch := clampf(cam_pitch + recoil_kick_p, -1.25, 1.25)
	var eff_yaw := cam_yaw + recoil_kick_y
	var look_dir := Vector3(-sin(eff_yaw) * cos(eff_pitch), sin(eff_pitch), -cos(eff_yaw) * cos(eff_pitch)).normalized()
	var cam: Camera3D = game.cam
	if cam != null:
		cam.near = 0.035
		cam.far = 26000.0
		var base_fov := 95.0 if is_sprinting else 88.0
		cam.fov = lerpf(cam.fov, lerpf(base_fov, 56.0, ads_t), 1.0 - exp(-10.0 * dt))
		cam.look_at_from_position(eye_pos, eye_pos + look_dir * 120.0, Vector3.UP)

	# Fire [LMB only — SPACE is Jump!]
	var trig_down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var can_trig := trig_down and (not fire_mode_semi or not _semi_prev_down)
	_semi_prev_down = trig_down
	if can_trig and float(u["fire_cd"]) <= 0.0 and float(u["reload_t"]) <= 0.0 and not is_sprinting:
		if player_weapon_slot == 0:
			if int(u["mag"]) > 0:
				u["mag"] = int(u["mag"]) - 1
				u["fire_cd"] = 60.0 / float(wb["rpm"])
				var base_spr := lerpf(float(wb["hip_spread"]), float(wb["ads_spread"]), ads_t)
				if is_crouching: base_spr *= 0.58
				if moving: base_spr += 0.008
				var tot_spr := base_spr + spread_bloom
				var spr := Vector3(randf_range(-tot_spr, tot_spr), randf_range(-tot_spr, tot_spr), randf_range(-tot_spr, tot_spr))
				var muz_o := eye_pos + look_dir * 0.65
				_fire_projectile(u, muz_o, (look_dir + spr).normalized(), "bullet", float(wb["muzzle_vel"]), float(wb["dmg"]), 0.0, game, wid)
				_spawn_shell_casing(eye_pos + look_dir * 0.38 + right * 0.14 - Vector3(0.0, 0.12, 0.0), right, Vector3.UP)
				if game.vfx != null:
					game.vfx.spawn_smoke(muz_o, 1, 0.22, 0.45, look_dir * 2.5, 0.45)
				var r_mul := 0.58 if is_crouching else (0.72 if ads_t > 0.5 else 1.0)
				recoil_kick_p = clampf(recoil_kick_p + float(wb["recoil_p"]) * r_mul, 0.0, 0.24)
				recoil_kick_y = clampf(recoil_kick_y + randf_range(-1.0, 1.0) * float(wb["recoil_y"]) * r_mul, -0.10, 0.10)
				spread_bloom = minf(float(wb["max_bloom"]), spread_bloom + float(wb["bloom"]))
				vm_recoil = minf(0.085, vm_recoil + 0.042)
				vm_muzzle_t = 0.05
				if int(u["mag"]) <= 0:
					u["reload_t"] = rld_dur
		else:
			if int(u["at_ammo"]) > 0:
				u["at_ammo"] = int(u["at_ammo"]) - 1
				u["fire_cd"] = 2.6
				var wbr: Dictionary = WEAPON_BALLISTICS["rpg7"]
				_fire_projectile(u, eye_pos + look_dir * 1.05, look_dir, "rpg", float(wbr["muzzle_vel"]), float(wbr["dmg"]), float(wbr["splash"]), game, "rpg7")
				recoil_kick_p += float(wbr["recoil_p"])
				vm_recoil = 0.14; vm_muzzle_t = 0.09

	if Input.is_key_pressed(KEY_G) and int(u["grenades"]) > 0 and float(u["mg_cd"]) <= 0.0:
		u["grenades"] = int(u["grenades"]) - 1
		u["mg_cd"] = 1.5
		_fire_projectile(u, eye_pos + look_dir * 0.8, (look_dir + Vector3(0.0, 0.28, 0.0)).normalized(), "grenade", 25.0, 165.0, 11.0, game, "grenade")

	# Animate FPS 3D Viewmodel (unclipped near-plane, equip raise, tactical reload, strafe tilt, sprint cant, recoil)
	vm_recoil = move_toward(vm_recoil, 0.0, dt * 0.58)
	vm_equip_t = maxf(0.0, vm_equip_t - dt)
	vm_muzzle_t = maxf(0.0, vm_muzzle_t - dt)
	if vm_muzzle_flash != null:
		vm_muzzle_flash.visible = vm_muzzle_t > 0.0
	var equip_drop := -sin((vm_equip_t / 0.28) * PI * 0.5) * 0.20 if vm_equip_t > 0.0 else 0.0
	var rld_rem := float(u["reload_t"])
	var rld_p := clampf(1.0 - rld_rem / maxf(0.1, rld_dur), 0.0, 1.0) if rld_rem > 0.0 else 0.0
	var r_drop := (-sin(rld_p * PI) * 0.16) if rld_rem > 0.0 else (-0.055 if is_sprinting else 0.0)
	var r_roll := (sin(rld_p * PI) * 32.0) if rld_rem > 0.0 else 0.0
	var strafe_roll := -str_i * 3.2 * (1.0 - ads_t * 0.7)
	if vm_rifle != null:
		var hip := Vector3(0.20, -0.19, -0.44)
		var ads := Vector3(0.0, -0.128, -0.32)
		var b_amp := (0.013 if moving else 0.0022) * (1.0 - ads_t * 0.80)
		var b_x := sin(vm_bob_t if moving else vm_sway_t) * b_amp
		var b_y := absf(cos(vm_bob_t if moving else vm_sway_t * 0.7)) * b_amp
		var sprint_yaw := 26.0 if is_sprinting else 0.0
		vm_rifle.position = hip.lerp(ads, ads_t) + Vector3(b_x, -b_y + r_drop + equip_drop, vm_recoil)
		vm_rifle.rotation_degrees = Vector3(vm_recoil * 72.0 + (r_drop * 95.0) + (equip_drop * 80.0), sprint_yaw, -sprint_yaw * 0.4 + r_roll + strafe_roll)
	if vm_rpg != null:
		var rpg_hip := Vector3(0.24, -0.29, -0.44)
		var rpg_ads := Vector3(0.08, -0.22, -0.36)
		vm_rpg.position = rpg_hip.lerp(rpg_ads, ads_t) + Vector3(0.0, r_drop + equip_drop, vm_recoil)
		vm_rpg.rotation_degrees = Vector3(vm_recoil * 45.0 + (equip_drop * 70.0), 16.0 if is_sprinting else 0.0, strafe_roll)
	if vm_rpg_warhead != null:
		vm_rpg_warhead.visible = (int(u["at_ammo"]) > 0 and float(u["fire_cd"]) <= 0.45)

func _step_ai_unit(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var my_pos := Vector3(u["pos"])
	var fac := String(u["faction"])
	var is_tank := (String(u["kind"]) == "tank")

	var best_e: Dictionary = {}
	var best_d := 680.0 if is_tank else 240.0
	for o in units:
		if not bool(o["alive"]) or String(o["faction"]) == fac:
			continue
		var d := my_pos.distance_to(Vector3(o["pos"]))
		if d < best_d:
			best_d = d; best_e = o

	u["ai_timer"] = float(u["ai_timer"]) - dt
	if float(u["ai_timer"]) <= 0.0:
		u["ai_timer"] = randf_range(2.5, 5.5)
		var ang := randf() * TAU
		u["ai_goal"] = city_center + Vector3(cos(ang) * randf_range(40.0, 260.0), 0.0, sin(ang) * randf_range(40.0, 260.0))

	var goal: Vector3 = Vector3(best_e["pos"]) if (not best_e.is_empty() and best_d > (140.0 if is_tank else 44.0)) else Vector3(u["ai_goal"])
	var to_g := goal - my_pos; to_g.y = 0.0
	var moved := false
	if not is_tank and not best_e.is_empty() and best_d <= 85.0:
		# Player-like tactical combat strafing instead of running into melee & spinning!
		moved = true
		u["ai_strafe_t"] = float(u.get("ai_strafe_t", 1.5)) - dt
		if float(u["ai_strafe_t"]) <= 0.0:
			u["ai_strafe_t"] = randf_range(1.2, 2.4)
			u["ai_strafe_dir"] = -float(u.get("ai_strafe_dir", 1.0))
		var epos_m := Vector3(best_e["pos"])
		var to_em := (epos_m - my_pos); to_em.y = 0.0
		var e_yaw_m := atan2(-to_em.x, -to_em.z)
		u["yaw"] = lerp_angle(float(u["yaw"]), e_yaw_m, minf(1.0, 9.0 * dt))
		var fwd_m := Vector3(-sin(float(u["yaw"])), 0.0, -cos(float(u["yaw"])))
		var right_m := Vector3(cos(float(u["yaw"])), 0.0, -sin(float(u["yaw"])))
		var push_f := 0.35 if best_d > 38.0 else (-0.45 if best_d < 20.0 else 0.0)
		var strafe_v := (fwd_m * push_f + right_m * float(u["ai_strafe_dir"]) * 0.78).normalized()
		u["pos"] = _move_with_city_collision(my_pos, strafe_v * float(sp["spd"]) * 0.72 * dt, 0.42)
		var nd_s: Node3D = u["node"]
		nd_s.position = u["pos"]; nd_s.rotation.y = float(u["yaw"])
	elif to_g.length() > (18.0 if is_tank else 5.0):
		moved = true
		var want_yaw := atan2(-to_g.x, -to_g.z)
		var diff := wrapf(want_yaw - float(u["yaw"]), -PI, PI)
		u["yaw"] = float(u["yaw"]) + clampf(diff, -2.4 * dt, 2.4 * dt)
		var spd := (float(sp["max_spd"]) * 0.42) if is_tank else (float(sp["spd"]) * 0.80)
		var fwd := Vector3(-sin(float(u["yaw"])), 0.0, -cos(float(u["yaw"])))
		u["pos"] = _move_with_city_collision(my_pos, fwd * spd * dt, 3.45 if is_tank else 0.42)
		var nd: Node3D = u["node"]
		nd.position = u["pos"]; nd.rotation.y = float(u["yaw"])

	if not is_tank and u.get("anim", null) != null:
		var anim: AnimationPlayer = u["anim"]
		var tgt_anim := ("Run" if best_d > 55.0 and anim.has_animation("Run") else "Walk") if moved else "Idle"
		if anim.has_animation(tgt_anim) and anim.current_animation != tgt_anim:
			anim.play(tgt_anim)

	if not best_e.is_empty():
		var e_eye := 1.15 if (bool(best_e.get("is_player", false)) and is_crouching) else 1.45
		var epos := Vector3(best_e["pos"]) + Vector3(0.0, e_eye, 0.0)
		var to_e := epos - (Vector3(u["pos"]) + Vector3(0.0, 1.8 if is_tank else 1.4, 0.0))
		var e_yaw := atan2(-to_e.x, -to_e.z)
		if is_tank and u.get("turret", null) != null:
			var rel_t := wrapf(e_yaw - float(u["yaw"]), -PI, PI)
			u["turret_yaw"] = wrapf(move_toward(float(u["turret_yaw"]), rel_t, 1.35 * dt), -PI, PI)
			(u["turret"] as Node3D).rotation.y = float(u["turret_yaw"])
			if absf(wrapf(rel_t - float(u["turret_yaw"]), -PI, PI)) < 0.14 and float(u["fire_cd"]) <= 0.0:
				var los: Dictionary = WorldBuilder.check_seg_collision(Vector3(u["pos"]) + Vector3(0.0, 2.2, 0.0), epos, 0.8)
				if not bool(los.get("hit", false)):
					u["fire_cd"] = float(sp["reload_s"]) * randf_range(1.1, 1.45)
					var mpos: Vector3 = (u["muzzle"] as Node3D).global_position
					var dir := (epos - mpos + Vector3(0.0, best_d * 0.002, 0.0)).normalized()
					_fire_projectile(u, mpos, dir, "shell", float(sp["shell_spd"]) * 0.85, float(sp["shell_dmg"]) * 0.45, float(sp["splash_r"]), game, "apfsds")
		elif not is_tank:
			u["yaw"] = lerp_angle(float(u["yaw"]), e_yaw, minf(1.0, 10.0 * dt))
			(u["node"] as Node3D).rotation.y = float(u["yaw"])
			u["ai_burst_cd"] = maxf(0.0, float(u.get("ai_burst_cd", 0.0)) - dt)
			if float(u["fire_cd"]) <= 0.0 and float(u["ai_burst_cd"]) <= 0.0:
				var los_i: Dictionary = WorldBuilder.check_seg_collision(Vector3(u["pos"]) + Vector3(0.0, 1.4, 0.0), epos, 0.4)
				if not bool(los_i.get("hit", false)):
					var b_rem := int(u.get("ai_burst", 0))
					if b_rem <= 0:
						b_rem = randi_range(3, 5)
					b_rem -= 1
					u["ai_burst"] = b_rem
					if b_rem <= 0:
						u["ai_burst_cd"] = randf_range(0.55, 1.15)
					u["fire_cd"] = 0.105
					var mpos_i: Vector3 = (u["muzzle"] as Node3D).global_position
					var spr := Vector3(randf_range(-0.017, 0.017), randf_range(-0.014, 0.014), randf_range(-0.017, 0.017))
					var wkey := String(sp.get("weapon_id", "m4"))
					var wb_ai: Dictionary = WEAPON_BALLISTICS.get(wkey, WEAPON_BALLISTICS["m4"])
					_fire_projectile(u, mpos_i, (epos - mpos_i).normalized() + spr, "bullet", float(wb_ai["muzzle_vel"]), float(sp["dmg"]) * 0.52, 0.0, game, wkey)

func _step_projectiles(dt: float, game) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - dt
		var p0 := Vector3(pr["pos"])
		var v := Vector3(pr["vel"])
		var bt := float(pr.get("boost_t", 0.0))
		if bt > 0.0:
			pr["boost_t"] = maxf(0.0, bt - dt)
			var spd_now := v.length()
			var tgt_v := float(pr.get("boost_v", 295.0))
			if spd_now > 0.1 and spd_now < tgt_v:
				v = v.normalized() * minf(tgt_v, spd_now + 240.0 * dt)
			if game != null and game.vfx != null:
				game.vfx.spawn_smoke(p0, 0, 0.45, 0.8, -v * 0.08, 0.9)
		# Quadratic aerodynamic drag + real gravity
		var vlen := v.length()
		if vlen > 0.01:
			v -= v * (vlen * float(pr.get("drag", 0.0005)) * dt)
		v.y -= float(pr["grav"]) * dt
		var p1 := p0 + v * dt
		pr["vel"] = v; pr["pos"] = p1

		var nd: MeshInstance3D = pr["node"]
		if nd != null and is_instance_valid(nd):
			nd.position = p1
			if v.length_squared() > 1.0:
				nd.look_at_from_position(p1, p1 + v.normalized(), Vector3.UP)
				nd.rotate_object_local(Vector3.RIGHT, PI * 0.5)

		var hit_done := false
		var hit_pos := p1
		var pfac := String(pr["faction"])
		var pkind := String(pr["kind"])
		var wkey := String(pr.get("wkey", "m4"))
		var shooter: Dictionary = pr["shooter"]
		var killer_pl := bool(shooter.get("is_player", false))
		var is_expl := pkind in ["shell", "rpg", "grenade"]

		# Zero-tunneling swept segment hit check against enemy units!
		var best_t := 2.0
		var best_u: Dictionary = {}
		var best_mul := 1.0
		var best_tag := ""
		var best_hm := "hit"
		for u in units:
			if not bool(u["alive"]) or String(u["faction"]) == pfac: continue
			var upos := Vector3(u["pos"])
			if String(u["kind"]) == "tank":
				var ar: Dictionary = evaluate_tank_armor_hit(p0, p1, upos, float(u["yaw"]), pkind, wkey)
				if bool(ar.get("hit", false)) and float(ar["t"]) < best_t:
					best_t = float(ar["t"]); best_u = u; best_mul = float(ar["mul"]); best_tag = String(ar["tag"])
					best_hm = "ricochet" if best_mul < 0.12 else "pen"
			else:
				# Infantry Headshot vs Torso swept sphere checks!
				var th := seg_sphere_hit(p0, p1, upos + Vector3(0.0, 1.60, 0.0), 0.22)
				if th >= 0.0 and th < best_t:
					var hmul := float(WEAPON_BALLISTICS.get(wkey, WEAPON_BALLISTICS["m4"]).get("head_mul", 2.3))
					best_t = th; best_u = u; best_mul = hmul; best_tag = "HEADSHOT ×%.1f" % hmul; best_hm = "headshot"
				var tb := seg_sphere_hit(p0, p1, upos + Vector3(0.0, 0.92, 0.0), 0.44)
				if tb >= 0.0 and tb < best_t:
					best_t = tb; best_u = u; best_mul = 1.0; best_tag = ""; best_hm = "hit"

		if not best_u.is_empty():
			hit_done = true
			hit_pos = p0.lerp(p1, best_t)
			var k_name := String(shooter.get("callsign", shooter.get("spec", {}).get("name", "БОЕЦ")))
			var w_disp := "РПГ-7" if pkind == "rpg" else ("БОПС" if pkind == "shell" else ("M4" if wkey == "m4" else ("АКМ" if wkey == "akm" else "ПКТ")))
			apply_damage_to_unit(best_u, float(pr["dmg"]) * best_mul, game, killer_pl, k_name, w_disp, best_hm == "headshot")
			if killer_pl:
				if hitmarker_kind != "kill":
					hitmarker_t = 0.22; hitmarker_kind = best_hm
				if best_tag != "":
					hit_callout_txt = best_tag; hit_callout_t = 1.25
			if game != null and game.vfx != null and String(best_u["kind"]) == "tank":
				game.vfx.spawn_smoke(hit_pos, 4, 0.55, 0.65, Vector3(0.0, 2.2, 0.0), 0.7)

		# Terrain or City Building impact check
		var gy: float = WorldBuilder.terrain_height(p1.x, p1.z)
		if not hit_done and (p1.y <= gy + 0.12 or bool(WorldBuilder.check_seg_collision(p0, p1, 0.18).get("hit", false))):
			hit_done = true
			if not is_expl and game != null and game.vfx != null:
				game.vfx.spawn_smoke(hit_pos, 0, 0.35, 0.55, Vector3(0.0, 1.8, 0.0), 0.6)

		if hit_done or float(pr["life"]) <= 0.0:
			if hit_done and is_expl:
				var sr := float(pr["splash_r"])
				if game != null and game.vfx != null:
					game.vfx.spawn_explosion(hit_pos, 0.95 if pkind == "shell" else 0.72)
				if sr > 1.0:
					for u in units:
						if not bool(u["alive"]) or String(u["faction"]) == pfac: continue
						var d := hit_pos.distance_to(Vector3(u["pos"]) + Vector3(0.0, 1.2, 0.0))
						if d < sr:
							var k := 1.0 - (d / sr) * 0.75
							apply_damage_to_unit(u, float(pr["dmg"]) * k, game, killer_pl)
			if nd != null and is_instance_valid(nd):
				nd.queue_free()
			projectiles.remove_at(i)

func get_hud_summary() -> Dictionary:
	var ua_t := 0; var ru_t := 0; var ua_i := 0; var ru_i := 0
	for u in units:
		if not bool(u["alive"]): continue
		if String(u["faction"]) == "US":
			if String(u["kind"]) == "tank": ua_t += 1
			else: ua_i += 1
		else:
			if String(u["kind"]) == "tank": ru_t += 1
			else: ru_i += 1
	return {
		"city": String(city_info.get("name", "ГОРОД")),
		"ua_tanks": ua_t, "ru_tanks": ru_t, "ua_inf": ua_i, "ru_inf": ru_i,
		"player": player_unit, "optic_mode": tank_optic_mode, "wpn_slot": player_weapon_slot,
		"spread_bloom": spread_bloom, "semi": fire_mode_semi,
		"crouch": is_crouching, "sprint": is_sprinting,
		"hitmarker_t": hitmarker_t, "hitmarker_kind": hitmarker_kind,
		"hit_callout_txt": hit_callout_txt, "hit_callout_t": hit_callout_t,
		"dmg_flash": player_dmg_flash, "killfeed": killfeed,
	}
