class_name UrbanCombat
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 3.0 — UNIFIED COMBINED-ARMS URBAN COMBAT [BETA НОВОЕ]
# - Playable War Thunder-style desert MBTs:
#     ЗСУ (US): Т-64БВ, Т-84 «Оплот», Leopard 2A4 (Middle-East desert MM-14 + ZSU markings)
#     ВС РФ (RU): Т-90М «Прорыв», Т-72Б3, Т-80БВМ (Middle-East desert/earth camo)
# - Playable Tactical Infantry FPS:
#     ЗСУ (US): ВСУ боец (MM-14 desert pixel) + M4 carbine + ПТРК/РПГ + граната
#     ВС РФ (RU): ВС РФ боец (desert EMR) + АКМ + РПГ-7 + граната
# - Runs inside the EXACT SAME 180x180 km live theater as Aviation, SAMs & Fleet!
#   Urban tanks & infantry are registered directly into game.ground_targets so
#   flying jets can lock, strafe & drop KAB/FAB bombs on them in real time!
# ============================================================================

const TANK_ROSTER := {
	"US": [
		{"id": "t64bv", "faction": "US", "name": "Т-64БВ (ЗСУ)", "short": "ОБТ ЗСУ · Контакт-1",
		 "role": "ЗСУ · Пустынный ММ-14 · 125мм 2А46М-1",
		 "chassis": "east", "camo_mode": 1, "faction_mark": 1,
		 "hp": 490.0, "max_spd": 18.5, "kmh": 62, "turn_rate": 1.35, "turret_spd": 1.65,
		 "gun_name": "125мм 2А46М-1 (БОПС)", "reload_s": 5.4, "shell_spd": 560.0, "shell_dmg": 185.0, "splash_r": 14.0,
		 "mg_name": "12.7мм НСВТ", "era_style": "k1",
		 "desc": "Основной боевой танк ЗСУ с ДЗ «Контакт-1», пустынным пикселем ММ-14 и тактическим крестом."},
		{"id": "t84", "faction": "US", "name": "Т-84 «Оплот» (ЗСУ)", "short": "ОБТ ЗСУ · ДЗ Нож",
		 "role": "ЗСУ · Пустынный ММ-14 · 125мм КБА-3",
		 "chassis": "east", "camo_mode": 2, "faction_mark": 1,
		 "hp": 560.0, "max_spd": 21.5, "kmh": 70, "turn_rate": 1.52, "turret_spd": 2.05,
		 "gun_name": "125мм КБА-3 (БОПС)", "reload_s": 4.8, "shell_spd": 610.0, "shell_dmg": 205.0, "splash_r": 15.0,
		 "mg_name": "12.7мм КТ-12.7", "era_style": "nozh",
		 "desc": "Современный украинский ОБТ с мощным дизелем 1200 л.с., сварной башней и ДЗ «Нож»."},
		{"id": "leo2a4", "faction": "US", "name": "Leopard 2A4 (ЗСУ)", "short": "ОБТ НАТО/ЗСУ · Rh-120",
		 "role": "ЗСУ · Пустынный оливково-песчаный · 120мм",
		 "chassis": "nato", "camo_mode": 2, "faction_mark": 1,
		 "hp": 580.0, "max_spd": 21.0, "kmh": 68, "turn_rate": 1.58, "turret_spd": 2.25,
		 "gun_name": "120мм Rh-120 L/44 (DM53)", "reload_s": 4.6, "shell_spd": 640.0, "shell_dmg": 215.0, "splash_r": 13.5,
		 "mg_name": "7.62мм MG3A1", "era_style": "k1",
		 "desc": "Быстрый танк с точной 120мм пушкой, высокой скоростью заднего хода и оптикой 8×."},
	],
	"RU": [
		{"id": "t90m", "faction": "RU", "name": "Т-90М «Прорыв»", "short": "ОБТ ВС РФ · ДЗ Реликт",
		 "role": "ВС РФ · Пустынный камуфляж · 125мм 2А46М-5",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 580.0, "max_spd": 20.0, "kmh": 65, "turn_rate": 1.42, "turret_spd": 2.00,
		 "gun_name": "125мм 2А46М-5 (Свинец-2)", "reload_s": 5.0, "shell_spd": 610.0, "shell_dmg": 210.0, "splash_r": 15.0,
		 "mg_name": "12.7мм Корд", "era_style": "relikt",
		 "desc": "Флагманский ОБТ ВС РФ с модульной ДЗ «Реликт» и усиленным бронированием башни."},
		{"id": "t72b3", "faction": "RU", "name": "Т-72Б3", "short": "ОБТ ВС РФ · Контакт-5",
		 "role": "ВС РФ · Пустынный камуфляж · 125мм 2А46М-5",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 510.0, "max_spd": 18.8, "kmh": 60, "turn_rate": 1.38, "turret_spd": 1.75,
		 "gun_name": "125мм 2А46М-5 (Манго)", "reload_s": 5.3, "shell_spd": 570.0, "shell_dmg": 190.0, "splash_r": 14.0,
		 "mg_name": "12.7мм НСВТ", "era_style": "k5",
		 "desc": "Массовый модернизированный ОБТ с ДЗ «Контакт-5» и прицелом Сосна-У."},
		{"id": "t80bvm", "faction": "RU", "name": "Т-80БВМ", "short": "ОБТ ВС РФ · ГТД 72 км/ч",
		 "role": "ВС РФ · Газотурбинный · 125мм 2А46М-4",
		 "chassis": "east", "camo_mode": 0, "faction_mark": 0,
		 "hp": 520.0, "max_spd": 22.2, "kmh": 72, "turn_rate": 1.56, "turret_spd": 1.92,
		 "gun_name": "125мм 2А46М-4 (БОПС)", "reload_s": 4.9, "shell_spd": 595.0, "shell_dmg": 195.0, "splash_r": 14.5,
		 "mg_name": "12.7мм Корд", "era_style": "relikt",
		 "desc": "Реактивный газотурбинный ОБТ для стремительных городских фланговых атак."},
	]
}

const INFANTRY_ROSTER := {
	"US": [
		{"id": "ua_rifle", "faction": "US", "name": "Штурмовик ЗСУ (M4)", "short": "ВСУ · M4 + ПТРК",
		 "role": "ВСУ · Форма ММ-14 · Карабин M4 (5.56мм)",
		 "weapon_id": "m4", "weapon_name": "M4 Carbine (5.56мм)", "at_name": "РПГ / ПТРК",
		 "hp": 120.0, "spd": 8.4, "sprint_spd": 12.2, "fire_cd": 0.088, "dmg": 26.0, "mag": 30, "at_ammo": 3, "grenades": 3,
		 "desc": "Боец штурмовой группы ВСУ в пустынном пикселе ММ-14. Вооружён карабином M4 с коллиматором и ПТРК."},
		{"id": "ua_at", "faction": "US", "name": "Гранатомётчик ЗСУ", "short": "ВСУ · M4 + 6× РПГ",
		 "role": "ВСУ · Противотанковый расчёт · M4 + РПГ",
		 "weapon_id": "m4", "weapon_name": "M4 Carbine (5.56мм)", "at_name": "РПГ-7 / ПТРК ×6",
		 "hp": 125.0, "spd": 7.8, "sprint_spd": 11.4, "fire_cd": 0.095, "dmg": 25.0, "mag": 30, "at_ammo": 6, "grenades": 2,
		 "desc": "Охотник на бронетехнику в городской застройке: усиленный боекомплект противотанковых ракет + M4."},
	],
	"RU": [
		{"id": "ru_rifle", "faction": "RU", "name": "Стрелок ВС РФ (АКМ)", "short": "ВС РФ · АКМ + РПГ-7",
		 "role": "ВС РФ · Пустынный ЕМР · Автомат АКМ (7.62мм)",
		 "weapon_id": "akm", "weapon_name": "АКМ (7.62×39мм)", "at_name": "РПГ-7",
		 "hp": 120.0, "spd": 8.2, "sprint_spd": 11.8, "fire_cd": 0.105, "dmg": 31.0, "mag": 30, "at_ammo": 3, "grenades": 3,
		 "desc": "Мотострелок ВС РФ в пустынной экипировке. Вооружён надёжным 7.62мм автоматом АКМ и РПГ-7."},
		{"id": "ru_at", "faction": "RU", "name": "Гранатомётчик ВС РФ", "short": "ВС РФ · АКМ + 6× РПГ-7",
		 "role": "ВС РФ · Противотанковый расчёт · АКМ + РПГ-7",
		 "weapon_id": "akm", "weapon_name": "АКМ (7.62×39мм)", "at_name": "РПГ-7 ×6",
		 "hp": 125.0, "spd": 7.7, "sprint_spd": 11.2, "fire_cd": 0.110, "dmg": 30.0, "mag": 30, "at_ammo": 6, "grenades": 2,
		 "desc": "Противотанковый боец городских боёв: 6 кумулятивных выстрелов РПГ-7 и автомат АКМ."},
	]
}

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

# Cached assets (loaded once, zero stutter!)
var camo_shader: Shader = null
var m_tank_east_hull: Mesh = null
var m_tank_east_tur: Mesh = null
var m_tank_nato_hull: Mesh = null
var m_tank_nato_tur: Mesh = null
var m_soldier: Mesh = null
var m_rifle_m4: Mesh = null
var m_rifle_akm: Mesh = null
var m_rpg: Mesh = null
var tex_metal_nor: Texture2D = null
var tex_sold_ua: Texture2D = null
var tex_sold_ru: Texture2D = null
var box_mesh: BoxMesh = null
var cyl_mesh: CylinderMesh = null
var sph_mesh: SphereMesh = null
var mat_cache: Dictionary = {}
var mat_dark_steel: StandardMaterial3D = null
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
var units: Array = []          # Both AI & player tanks/infantry
var projectiles: Array = []    # Tank shells, rifle bullets, RPG rockets, grenades
var player_unit: Dictionary = {}
var viewmodel_root: Node3D = null
var vm_rifle: Node3D = null
var vm_rpg: Node3D = null
var vm_muzzle_flash: MeshInstance3D = null
var vm_muzzle_t: float = 0.0
var vm_recoil: float = 0.0
var vm_bob_t: float = 0.0
var ads_t: float = 0.0
var tank_optic_mode: int = 0   # 0 = 3rd-person, 1 = 1x gunner, 2 = 4x optic, 3 = 8x thermal
var player_weapon_slot: int = 0 # Infantry: 0 = M4/AKM, 1 = RPG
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
	m_tank_east_hull = load("res://assets/models/urban/tank_east_hull.obj")
	m_tank_east_tur  = load("res://assets/models/urban/tank_east_turret.obj")
	m_tank_nato_hull = load("res://assets/models/urban/tank_nato_hull.obj")
	m_tank_nato_tur  = load("res://assets/models/urban/tank_nato_turret.obj")
	m_soldier        = load("res://assets/models/urban/soldier_tactical.obj")
	m_rifle_m4       = load("res://assets/models/urban/rifle_m4.obj")
	m_rifle_akm      = load("res://assets/models/urban/rifle_akm.obj")
	m_rpg            = load("res://assets/models/urban/launcher_rpg.obj")
	if ResourceLoader.exists("res://assets/textures/metal_nor_4k.jpg"):
		tex_metal_nor = load("res://assets/textures/metal_nor_4k.jpg")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_ua_base.jpg"):
		tex_sold_ua = load("res://assets/textures/urban/soldier_ua_base.jpg")
	if ResourceLoader.exists("res://assets/textures/urban/soldier_ru_base.jpg"):
		tex_sold_ru = load("res://assets/textures/urban/soldier_ru_base.jpg")
	box_mesh = BoxMesh.new(); box_mesh.size = Vector3.ONE
	cyl_mesh = CylinderMesh.new(); cyl_mesh.top_radius = 0.5; cyl_mesh.bottom_radius = 0.5; cyl_mesh.height = 1.0; cyl_mesh.radial_segments = 10
	sph_mesh = SphereMesh.new(); sph_mesh.radius = 0.5; sph_mesh.height = 1.0; sph_mesh.radial_segments = 8; sph_mesh.rings = 6
	mat_dark_steel = StandardMaterial3D.new(); mat_dark_steel.albedo_color = Color(0.16, 0.17, 0.18); mat_dark_steel.metallic = 0.65; mat_dark_steel.roughness = 0.48
	mat_tracer_ua = StandardMaterial3D.new(); mat_tracer_ua.albedo_color = Color(1.0, 0.88, 0.35); mat_tracer_ua.emission_enabled = true; mat_tracer_ua.emission = Color(1.0, 0.82, 0.25); mat_tracer_ua.emission_energy_multiplier = 4.5
	mat_tracer_ru = StandardMaterial3D.new(); mat_tracer_ru.albedo_color = Color(1.0, 0.42, 0.22); mat_tracer_ru.emission_enabled = true; mat_tracer_ru.emission = Color(1.0, 0.32, 0.14); mat_tracer_ru.emission_energy_multiplier = 4.5
	mat_shell = StandardMaterial3D.new(); mat_shell.albedo_color = Color(1.0, 0.85, 0.45); mat_shell.emission_enabled = true; mat_shell.emission = Color(1.0, 0.72, 0.22); mat_shell.emission_energy_multiplier = 6.5
	mat_muzzle = StandardMaterial3D.new(); mat_muzzle.albedo_color = Color(1.0, 0.90, 0.45); mat_muzzle.emission_enabled = true; mat_muzzle.emission = Color(1.0, 0.76, 0.24); mat_muzzle.emission_energy_multiplier = 7.5; mat_muzzle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ua_blue = StandardMaterial3D.new(); mat_ua_blue.albedo_color = Color(0.05, 0.38, 0.86); mat_ua_blue.roughness = 0.55
	mat_ua_yellow = StandardMaterial3D.new(); mat_ua_yellow.albedo_color = Color(0.98, 0.82, 0.08); mat_ua_yellow.roughness = 0.55

func _get_tank_mat(spec: Dictionary) -> ShaderMaterial:
	var k := "tank_" + String(spec["id"])
	if mat_cache.has(k): return mat_cache[k]
	var sm := ShaderMaterial.new()
	sm.shader = camo_shader
	var fac := String(spec["faction"])
	var cm := int(spec.get("camo_mode", 0))
	if fac == "US":
		if cm == 1:
			# ЗСУ Т-64БВ: Middle-East desert sand + MM-14 khaki-olive pixel!
			sm.set_shader_parameter("col_primary", Color(0.68, 0.60, 0.42))
			sm.set_shader_parameter("col_secondary", Color(0.38, 0.41, 0.27))
			sm.set_shader_parameter("col_accent", Color(0.82, 0.74, 0.55))
		else:
			# ЗСУ Т-84 Оплот / Leopard 2A4: desert ochre + tactical olive-tan pixel!
			sm.set_shader_parameter("col_primary", Color(0.64, 0.57, 0.39))
			sm.set_shader_parameter("col_secondary", Color(0.32, 0.37, 0.24))
			sm.set_shader_parameter("col_accent", Color(0.79, 0.71, 0.52))
	else:
		# ВС РФ Т-90М / Т-72Б3 / Т-80БВМ: Middle-East warm sand + earth brown blotch!
		sm.set_shader_parameter("col_primary", Color(0.72, 0.61, 0.43))
		sm.set_shader_parameter("col_secondary", Color(0.45, 0.34, 0.22))
		sm.set_shader_parameter("col_accent", Color(0.83, 0.74, 0.57))
	sm.set_shader_parameter("camo_mode", cm)
	sm.set_shader_parameter("faction_mark", int(spec.get("faction_mark", 0)))
	sm.set_shader_parameter("use_base_tex", false)
	sm.set_shader_parameter("use_norm_tex", tex_metal_nor != null)
	if tex_metal_nor != null: sm.set_shader_parameter("norm_tex", tex_metal_nor)
	sm.set_shader_parameter("rough_val", 0.64)
	sm.set_shader_parameter("metal_val", 0.28)
	sm.set_shader_parameter("pixel_scale", 2.4)
	mat_cache[k] = sm
	return sm

func _get_soldier_mat(faction: String) -> ShaderMaterial:
	var k := "sold_" + faction
	if mat_cache.has(k): return mat_cache[k]
	var sm := ShaderMaterial.new()
	sm.shader = camo_shader
	if faction == "US":
		# ВСУ: MM-14 desert pixel uniform + authentic blue-vest/tactical base texture!
		sm.set_shader_parameter("col_primary", Color(0.66, 0.59, 0.42))
		sm.set_shader_parameter("col_secondary", Color(0.36, 0.40, 0.26))
		sm.set_shader_parameter("col_accent", Color(0.80, 0.74, 0.58))
		sm.set_shader_parameter("camo_mode", 1)
		sm.set_shader_parameter("faction_mark", 0)
		if tex_sold_ua != null:
			sm.set_shader_parameter("use_base_tex", true)
			sm.set_shader_parameter("base_tex", tex_sold_ua)
			sm.set_shader_parameter("tex_blend", 0.52)
	else:
		# ВС РФ: Desert EMR / Syrian arid tactical uniform (clean fabric camo, no clan logo bleed!)
		sm.set_shader_parameter("col_primary", Color(0.68, 0.58, 0.42))
		sm.set_shader_parameter("col_secondary", Color(0.42, 0.34, 0.23))
		sm.set_shader_parameter("col_accent", Color(0.79, 0.71, 0.54))
		sm.set_shader_parameter("camo_mode", 0)
		sm.set_shader_parameter("faction_mark", 0)
		sm.set_shader_parameter("use_base_tex", false)
		sm.set_shader_parameter("tex_blend", 0.0)
	sm.set_shader_parameter("rough_val", 0.86)
	sm.set_shader_parameter("metal_val", 0.05)
	sm.set_shader_parameter("pixel_scale", 9.0)
	mat_cache[k] = sm
	return sm

# ---------- Build 3D Tank Assembly (reusable for Hangar preview AND live battlefield!) ----------
func build_tank_visual(spec: Dictionary, parent: Node3D) -> Dictionary:
	init_assets()
	var root := Node3D.new()
	parent.add_child(root)
	var tmat := _get_tank_mat(spec)
	var is_nato := (String(spec.get("chassis", "east")) == "nato")

	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = m_tank_nato_hull if is_nato else m_tank_east_hull
	hull_mi.material_override = tmat
	root.add_child(hull_mi)

	# Authentic Eastern MBT twin external rear fuel drums (Т-64БВ / Т-84 / Т-72Б3 / Т-90М signature!)
	if not is_nato:
		for sx in [-0.62, 0.62]:
			var dr := MeshInstance3D.new(); dr.mesh = cyl_mesh; dr.material_override = tmat
			dr.scale = Vector3(0.44, 0.96, 0.44); dr.rotation_degrees.z = 90.0
			dr.position = Vector3(sx, 0.95, 2.38)
			root.add_child(dr)

	var tur_piv := Node3D.new()
	tur_piv.name = "TurretPivot"
	root.add_child(tur_piv)
	var tur_mi := MeshInstance3D.new()
	tur_mi.mesh = m_tank_nato_tur if is_nato else m_tank_east_tur
	tur_mi.material_override = tmat
	tur_piv.add_child(tur_mi)

	# Flush-seated radio whip antenna + Ukrainian blue-yellow tactical pennant on ЗСУ tanks!
	var roof_y := 1.72 if is_nato else 1.56
	var ant := MeshInstance3D.new(); ant.mesh = cyl_mesh; ant.material_override = mat_dark_steel
	ant.scale = Vector3(0.028, 2.1, 0.028); ant.position = Vector3(-0.78, roof_y + 0.95, 0.72)
	tur_piv.add_child(ant)
	if String(spec["faction"]) == "US":
		var fl_b := MeshInstance3D.new(); fl_b.mesh = box_mesh; fl_b.material_override = mat_ua_blue
		fl_b.scale = Vector3(0.02, 0.18, 0.50); fl_b.position = Vector3(-0.78, roof_y + 1.88, 0.98)
		tur_piv.add_child(fl_b)
		var fl_y := MeshInstance3D.new(); fl_y.mesh = box_mesh; fl_y.material_override = mat_ua_yellow
		fl_y.scale = Vector3(0.02, 0.18, 0.50); fl_y.position = Vector3(-0.78, roof_y + 1.70, 0.98)
		tur_piv.add_child(fl_y)

	# Muzzle anchor at exact front tip of main cannon (forward = -Z in Godot!)
	var muz := Node3D.new()
	muz.position = Vector3(0.0, 1.38 if is_nato else 1.28, -4.15 if is_nato else -3.85)
	tur_piv.add_child(muz)
	var mflash := MeshInstance3D.new(); mflash.mesh = sph_mesh; mflash.material_override = mat_muzzle
	mflash.scale = Vector3(1.1, 1.1, 2.2); mflash.visible = false
	muz.add_child(mflash)

	return {"root": root, "turret": tur_piv, "muzzle": muz, "mflash": mflash}

# ---------- Build 3D Infantry Soldier Assembly (Real MD2 Soldier + Real M4 / AKM!) ----------
func build_soldier_visual(spec: Dictionary, parent: Node3D) -> Dictionary:
	init_assets()
	var root := Node3D.new()
	parent.add_child(root)
	var fac := String(spec["faction"])
	var smat := _get_soldier_mat(fac)

	var body := MeshInstance3D.new()
	body.mesh = m_soldier
	body.material_override = smat
	root.add_child(body)

	# Sleek flush tactical chest plate & Ukrainian blue-yellow shoulder patch (NO protruding rings!)
	var vest := MeshInstance3D.new(); vest.mesh = box_mesh; vest.material_override = mat_dark_steel
	vest.scale = Vector3(0.36, 0.42, 0.24); vest.position = Vector3(0.0, 1.18, -0.02)
	root.add_child(vest)
	if fac == "US":
		var pb := MeshInstance3D.new(); pb.mesh = box_mesh; pb.material_override = mat_ua_blue
		pb.scale = Vector3(0.11, 0.035, 0.02); pb.position = Vector3(0.08, 1.32, -0.15)
		root.add_child(pb)
		var py := MeshInstance3D.new(); py.mesh = box_mesh; py.material_override = mat_ua_yellow
		py.scale = Vector3(0.11, 0.035, 0.02); py.position = Vector3(0.08, 1.285, -0.15)
		root.add_child(py)

	# Real M4 (ВСУ) or AKM (ВС РФ) rifle mounted cleanly pointing straight forward (-Z) in soldier's hands!
	var w_holder := Node3D.new()
	w_holder.position = Vector3(0.14, 1.16, -0.34)
	root.add_child(w_holder)
	var w_mi := MeshInstance3D.new()
	w_mi.mesh = m_rifle_m4 if String(spec.get("weapon_id", "m4")) == "m4" else m_rifle_akm
	w_mi.scale = Vector3(1.12, 1.12, 1.12)
	w_holder.add_child(w_mi)

	var muz := Node3D.new(); muz.position = Vector3(0.0, 0.04, -0.52); w_holder.add_child(muz)
	var mflash := MeshInstance3D.new(); mflash.mesh = sph_mesh; mflash.material_override = mat_muzzle
	mflash.scale = Vector3(0.18, 0.18, 0.42); mflash.visible = false
	muz.add_child(mflash)

	return {"root": root, "weapon": w_holder, "muzzle": muz, "mflash": mflash}

# ---------- 1st-Person Infantry Viewmodel (attached to main Camera3D!) ----------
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
	vm_rifle.add_child(r_mi)
	vm_rifle.position = Vector3(0.22, -0.22, -0.48)
	viewmodel_root.add_child(vm_rifle)

	vm_rpg = Node3D.new()
	var p_mi := MeshInstance3D.new()
	p_mi.mesh = m_rpg
	p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vm_rpg.add_child(p_mi)
	vm_rpg.position = Vector3(0.26, -0.24, -0.44)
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
	vm_muzzle_flash = null

# ---------- Spawn Unified Combined-Arms Urban Skirmish in a Live City! ----------
func clear_battle() -> void:
	detach_infantry_viewmodel()
	if container != null and is_instance_valid(container):
		container.queue_free()
	container = null
	units.clear()
	projectiles.clear()
	player_unit = {}
	active_kills_ru = 0
	active_kills_us = 0
	tank_optic_mode = 0
	player_weapon_slot = 0

func _find_open_street_pos(base_x: float, base_z: float, rad: float, rng: RandomNumberGenerator) -> Vector3:
	for _try in range(28):
		var a := rng.randf() * TAU
		var d := rng.randf_range(rad * 0.22, rad)
		var px := base_x + cos(a) * d
		var pz := base_z + sin(a) * d
		var gy: float = WorldBuilder.terrain_height(px, pz)
		if gy < 10.0:
			continue
		var p_lo := Vector3(px, gy + 1.5, pz)
		var p_hi := Vector3(px, gy + 1.5, pz + 3.5)
		var hit: Dictionary = WorldBuilder.check_seg_collision(p_lo, p_hi, 3.8)
		if not bool(hit.get("hit", false)):
			return Vector3(px, gy, pz)
	var gy0: float = WorldBuilder.terrain_height(base_x, base_z)
	return Vector3(base_x, maxf(12.0, gy0), base_z)

func spawn_urban_battle(game, world_parent: Node3D, player_role: String, player_fac: String, sel_tank_id: String, sel_inf_id: String) -> void:
	clear_battle()
	init_assets()
	container = Node3D.new()
	container.name = "UrbanCombatRoot"
	world_parent.add_child(container)

	var cities: Array = WorldBuilder.CITY_SPECS
	# Pick the most central contested metropolis for combined-arms street fighting!
	city_info = {"name": "Керман", "x": 0.0, "z": 0.0, "r": 1200.0}
	var best_d := 1e18
	for c in cities:
		if not (c is Array) or c.size() < 4: continue
		var cx := float(c[1]); var cz := float(c[2])
		var dist := sqrt(cx * cx + cz * cz)
		if dist < best_d and WorldBuilder.terrain_height(cx, cz) > 10.0:
			best_d = dist
			city_info = {"name": String(c[0]), "x": cx, "z": cz, "r": float(c[3])}
	var ccx := float(city_info.get("x", 0.0))
	var ccz := float(city_info.get("z", 0.0))
	var ccr := clampf(float(city_info.get("r", 1100.0)) * 0.45, 220.0, 560.0)
	city_center = Vector3(ccx, WorldBuilder.terrain_height(ccx, ccz), ccz)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_usec() ^ 0x5A39C1)

	# Spawn 4 ЗСУ (US) tanks & 4 ВС РФ (RU) tanks + 8 ЗСУ infantry & 8 ВС РФ infantry inside the live city!
	var ua_tanks := ["t64bv", "t84", "leo2a4", "t64bv"]
	var ru_tanks := ["t90m", "t72b3", "t80bvm", "t72b3"]
	for fac in ["US", "RU"]:
		var side_x := (ccx + ccr * 0.55) if fac == "US" else (ccx - ccr * 0.55)
		var t_ids: Array = ua_tanks if fac == "US" else ru_tanks
		for ti in range(t_ids.size()):
			var is_pl: bool = (player_role == "tank" and fac == player_fac and ti == 0)
			var tid: String = sel_tank_id if is_pl else String(t_ids[ti])
			var sp := find_tank_spec(fac, tid)
			var pos := _find_open_street_pos(side_x, ccz + (float(ti) - 1.5) * 85.0, 125.0, rng)
			var yaw := (PI * 0.5) if fac == "US" else (-PI * 0.5)
			var u := _create_unit(game, "tank", fac, sp, pos, yaw, is_pl)
			if is_pl:
				player_unit = u
				cam_yaw = yaw
				cam_pitch = -0.10

		for ii in range(8):
			var is_pl_i: bool = (player_role == "infantry" and fac == player_fac and ii == 0)
			var iid: String = sel_inf_id if is_pl_i else (("ua_rifle" if ii % 3 != 0 else "ua_at") if fac == "US" else ("ru_rifle" if ii % 3 != 0 else "ru_at"))
			var sp_i := find_inf_spec(fac, iid)
			var pos_i := _find_open_street_pos(side_x + (-35.0 if fac == "US" else 35.0), ccz + (float(ii) - 3.5) * 42.0, 110.0, rng)
			var yaw_i := (PI * 0.5) if fac == "US" else (-PI * 0.5)
			var u_i := _create_unit(game, "infantry", fac, sp_i, pos_i, yaw_i, is_pl_i)
			if is_pl_i:
				player_unit = u_i
				cam_yaw = yaw_i
				cam_pitch = 0.0
				if game.cam != null:
					attach_infantry_viewmodel(game.cam, sp_i)

func _create_unit(game, kind: String, fac: String, spec: Dictionary, pos: Vector3, yaw: float, is_player: bool) -> Dictionary:
	var vis: Dictionary = build_tank_visual(spec, container) if kind == "tank" else build_soldier_visual(spec, container)
	var node: Node3D = vis["root"]
	node.position = pos
	node.rotation.y = yaw
	var max_hp := float(spec["hp"])
	var u := {
		"kind": kind, "faction": fac, "spec": spec, "is_player": is_player,
		"node": node, "turret": vis.get("turret", null), "muzzle": vis["muzzle"], "mflash": vis["mflash"],
		"pos": pos, "vel": Vector3.ZERO, "yaw": yaw, "turret_yaw": 0.0, "gun_pitch": 0.0,
		"hp": max_hp, "max_hp": max_hp, "alive": true, "speed": 0.0,
		"fire_cd": 0.0, "mg_cd": 0.0, "reload_t": 0.0, "flash_t": 0.0,
		"mag": int(spec.get("mag", 30)), "max_mag": int(spec.get("mag", 30)),
		"at_ammo": int(spec.get("at_ammo", 3)), "grenades": int(spec.get("grenades", 3)),
		"smoke_ammo": 3, "ai_timer": randf_range(0.5, 2.2), "ai_goal": pos,
		"ground_target": null,
	}
	# UNIFIED COMBINED-ARMS LINK: Register into game.ground_targets so flying jets can lock & strike urban units!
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
	player_weapon_slot = clampi(slot, 0, 1)
	if vm_rifle != null: vm_rifle.visible = (player_weapon_slot == 0)
	if vm_rpg != null: vm_rpg.visible = (player_weapon_slot == 1)

func _move_with_city_collision(pos: Vector3, step: Vector3, radius: float) -> Vector3:
	var nxt := pos + step
	var hit: Dictionary = WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.4, 0.0), nxt + Vector3(0.0, 1.4, 0.0), radius)
	if bool(hit.get("hit", false)):
		# Slide along X or Z separately so tanks/soldiers glide cleanly along city walls!
		var try_x := pos + Vector3(step.x, 0.0, 0.0)
		if not bool(WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.4, 0.0), try_x + Vector3(0.0, 1.4, 0.0), radius).get("hit", false)):
			nxt = try_x
		else:
			var try_z := pos + Vector3(0.0, 0.0, step.z)
			if not bool(WorldBuilder.check_seg_collision(pos + Vector3(0.0, 1.4, 0.0), try_z + Vector3(0.0, 1.4, 0.0), radius).get("hit", false)):
				nxt = try_z
			else:
				nxt = pos
	nxt.y = WorldBuilder.terrain_height(nxt.x, nxt.z)
	return nxt

func _fire_projectile(u: Dictionary, origin: Vector3, dir: Vector3, pkind: String, spd: float, dmg: float, splash_r: float, game) -> void:
	var mi := MeshInstance3D.new()
	if pkind == "shell":
		mi.mesh = cyl_mesh; mi.material_override = mat_shell; mi.scale = Vector3(0.18, 1.4, 0.18)
	elif pkind == "rpg":
		mi.mesh = cyl_mesh; mi.material_override = mat_tracer_ru; mi.scale = Vector3(0.14, 1.1, 0.14)
	elif pkind == "grenade":
		mi.mesh = sph_mesh; mi.material_override = mat_dark_steel; mi.scale = Vector3(0.22, 0.22, 0.22)
	else:
		mi.mesh = cyl_mesh
		mi.material_override = mat_tracer_ua if String(u["faction"]) == "US" else mat_tracer_ru
		mi.scale = Vector3(0.045, 1.8, 0.045)
	mi.position = origin
	container.add_child(mi)
	var grav := 18.0 if pkind == "grenade" else (9.8 if pkind == "shell" else (2.5 if pkind == "rpg" else 0.8))
	projectiles.append({
		"node": mi, "pos": origin, "vel": dir.normalized() * spd, "grav": grav,
		"kind": pkind, "faction": String(u["faction"]), "shooter": u,
		"dmg": dmg, "splash_r": splash_r, "life": 4.2 if pkind in ["shell", "rpg", "grenade"] else 1.35,
	})
	u["flash_t"] = 0.09
	if u.get("mflash", null) != null:
		(u["mflash"] as MeshInstance3D).visible = true
	if bool(u["is_player"]) and game != null:
		if pkind == "shell" or pkind == "rpg":
			game._play_sfx_bus("explosion", -5.0, SettingsManager.BUS_WEAPONS, 0.04)
		else:
			game._play_sfx_bus("cannon", -9.0, SettingsManager.BUS_WEAPONS, 0.02)

func apply_damage_to_unit(u: Dictionary, dmg: float, game, killer_is_player: bool = false) -> void:
	if not bool(u.get("alive", false)):
		return
	u["hp"] = maxf(0.0, float(u["hp"]) - dmg)
	var gt = u.get("ground_target", null)
	if gt != null:
		gt["hp"] = u["hp"]
	if float(u["hp"]) <= 0.0:
		u["alive"] = false
		if gt != null:
			gt["alive"] = false
		if String(u["faction"]) == "US": active_kills_ru += 1
		else: active_kills_us += 1
		var nd: Node3D = u["node"]
		if nd != null and is_instance_valid(nd):
			if String(u["kind"]) == "tank":
				nd.rotation_degrees.z = 7.0
			else:
				nd.rotation_degrees.x = -86.0
				nd.position.y += 0.22
		if game != null and game.vfx != null:
			game.vfx.spawn_explosion(Vector3(u["pos"]) + Vector3(0.0, 1.5, 0.0), 1.4 if String(u["kind"]) == "tank" else 0.38)
		if killer_is_player and game != null:
			var pts := 2 if String(u["kind"]) == "tank" else 1
			var pfac: String = String(game.selected_faction)
			game.score[pfac] = int(game.score[pfac]) + pts
			game.ground_kills[pfac] = int(game.ground_kills[pfac]) + 1
			game._show_banner("УНИЧТОЖЕН %s  +%d" % [String(u["spec"]["name"]).to_upper(), pts], Color(1.0, 0.84, 0.26), 2.4)
			if game.profile_mgr != null:
				game.profile_mgr.record_event("ground_kill", {"kind": String(u["kind"])})
		if bool(u["is_player"]) and game != null:
			# Respawn player cleanly on allied urban flank after instant reinforcement!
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

	# Sync deaths caused by AIRCRAFT BOMBS / CANNONS via game.ground_targets!
	for u in units:
		var gt = u.get("ground_target", null)
		if gt != null and bool(u["alive"]) and not bool(gt.get("alive", true)):
			apply_damage_to_unit(u, 9999.0, game, false)
		elif gt != null and bool(u["alive"]) and float(gt.get("hp", 999.0)) < float(u["hp"]):
			apply_damage_to_unit(u, float(u["hp"]) - float(gt["hp"]), game, false)

	# Step Player (Tank or Infantry)
	if not player_unit.is_empty() and bool(player_unit["alive"]) and pl_role in ["tank", "infantry"]:
		cam_yaw += mouse_yaw_accum
		cam_pitch = clampf(cam_pitch + mouse_pitch_accum, -0.58 if pl_role == "tank" else -1.25, 0.42 if pl_role == "tank" else 1.25)
		mouse_yaw_accum = 0.0; mouse_pitch_accum = 0.0
		if pl_role == "tank":
			_step_player_tank(player_unit, dt, game)
		else:
			_step_player_infantry(player_unit, dt, game)

	# Step AI Urban Tanks & Infantry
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

	# Step Projectiles (Tank shells, M4/AKM rounds, RPG rockets, Grenades)
	_step_projectiles(dt, game)

func _step_player_tank(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var thr := (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
	var steer := (1.0 if Input.is_key_pressed(KEY_A) else 0.0) - (1.0 if Input.is_key_pressed(KEY_D) else 0.0)
	var max_s := float(sp["max_spd"])
	var tgt_s := thr * (max_s if thr >= 0.0 else max_s * 0.42)
	u["speed"] = move_toward(float(u["speed"]), tgt_s, dt * 16.0)
	u["yaw"] = float(u["yaw"]) + steer * float(sp["turn_rate"]) * dt * (0.75 if absf(float(u["speed"])) > 2.0 else 1.0)
	var fwd := Vector3(-sin(float(u["yaw"])), 0.0, -cos(float(u["yaw"])))
	u["pos"] = _move_with_city_collision(Vector3(u["pos"]), fwd * float(u["speed"]) * dt, 3.2)

	var nd: Node3D = u["node"]
	nd.position = u["pos"]
	nd.rotation.y = float(u["yaw"])

	# War Thunder-style smooth turret traverse toward player camera aim!
	var rel_tur := wrapf(cam_yaw - float(u["yaw"]), -PI, PI)
	u["turret_yaw"] = wrapf(move_toward(float(u["turret_yaw"]), rel_tur, float(sp["turret_spd"]) * dt), -PI, PI)
	u["gun_pitch"] = clampf(cam_pitch, -0.14, 0.34)
	var tur: Node3D = u["turret"]
	if tur != null:
		tur.rotation.y = float(u["turret_yaw"])

	var aim_yaw := float(u["yaw"]) + float(u["turret_yaw"])
	var aim_dir := Vector3(-sin(aim_yaw) * cos(float(u["gun_pitch"])), sin(float(u["gun_pitch"])), -cos(aim_yaw) * cos(float(u["gun_pitch"]))).normalized()
	var muz_pos: Vector3 = (u["muzzle"] as Node3D).global_position

	# LMB / Space -> 125mm / 120mm APFSDS cannon!
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)) and float(u["fire_cd"]) <= 0.0:
		u["fire_cd"] = float(sp["reload_s"])
		_fire_projectile(u, muz_pos, aim_dir, "shell", float(sp["shell_spd"]), float(sp["shell_dmg"]), float(sp["splash_r"]), game)
		if game.vfx != null:
			game.vfx.spawn_explosion(muz_pos, 0.35)
	# RMB / F -> Coaxial heavy MG!
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_F)) and float(u["mg_cd"]) <= 0.0:
		u["mg_cd"] = 0.095
		var spr := Vector3(randf_range(-0.012, 0.012), randf_range(-0.012, 0.012), randf_range(-0.012, 0.012))
		_fire_projectile(u, muz_pos + Vector3(0.35, 0.35, 0.0), (aim_dir + spr).normalized(), "bullet", 520.0, 28.0, 0.0, game)

	# Position Camera (3rd-person War Thunder chase OR Gunner Optics 1x/4x/8x!)
	var cam: Camera3D = game.cam
	if cam != null:
		var look_dir := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch)).normalized()
		if tank_optic_mode == 0:
			cam.fov = 66.0
			var pivot := Vector3(u["pos"]) + Vector3(0.0, 3.1, 0.0)
			var cpos := pivot - look_dir * 11.5 + Vector3(0.0, 1.35, 0.0)
			cpos.y = maxf(cpos.y, WorldBuilder.terrain_height(cpos.x, cpos.z) + 1.2)
			cam.look_at_from_position(cpos, pivot + look_dir * 45.0, Vector3.UP)
		else:
			cam.fov = 52.0 if tank_optic_mode == 1 else (18.0 if tank_optic_mode == 2 else 9.0)
			var gpos := Vector3(u["pos"]) + Vector3(0.0, 2.38, 0.0) + aim_dir * 1.15
			cam.look_at_from_position(gpos, gpos + aim_dir * 250.0, Vector3.UP)

func _step_player_infantry(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var fwd_i := (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
	var str_i := (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
	var crouch := Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	var sprint := Input.is_key_pressed(KEY_SHIFT) and fwd_i > 0.1 and not crouch
	var spd := float(sp["sprint_spd"]) if sprint else (float(sp["spd"]) * (0.55 if crouch else 1.0))

	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var mv := (fwd * fwd_i + right * str_i)
	if mv.length() > 0.01:
		mv = mv.normalized() * spd
		vm_bob_t += dt * (11.5 if sprint else 7.5)
	u["pos"] = _move_with_city_collision(Vector3(u["pos"]), mv * dt, 0.85)
	u["yaw"] = cam_yaw
	var nd: Node3D = u["node"]
	nd.position = u["pos"]
	nd.rotation.y = cam_yaw
	nd.visible = false # Hide own 3rd-person body in 1st-person FPS view!

	# Reload [R]
	if float(u["reload_t"]) > 0.0:
		u["reload_t"] = maxf(0.0, float(u["reload_t"]) - dt)
		if float(u["reload_t"]) <= 0.0:
			u["mag"] = int(u["max_mag"])
	elif Input.is_key_pressed(KEY_R) and int(u["mag"]) < int(u["max_mag"]):
		u["reload_t"] = 1.65

	# ADS [RMB]
	var want_ads := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and float(u["reload_t"]) <= 0.0
	ads_t = move_toward(ads_t, 1.0 if want_ads else 0.0, dt * 8.5)

	var eye_h := 1.12 if crouch else 1.66
	var eye_pos := Vector3(u["pos"]) + Vector3(0.0, eye_h, 0.0)
	var look_dir := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch)).normalized()
	var cam: Camera3D = game.cam
	if cam != null:
		cam.fov = lerpf(74.0, 44.0, ads_t)
		cam.look_at_from_position(eye_pos, eye_pos + look_dir * 120.0, Vector3.UP)

	# Fire [LMB / Space]
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)) and float(u["fire_cd"]) <= 0.0 and float(u["reload_t"]) <= 0.0:
		if player_weapon_slot == 0:
			if int(u["mag"]) > 0:
				u["mag"] = int(u["mag"]) - 1
				u["fire_cd"] = float(sp["fire_cd"])
				var spread_a := 0.004 if ads_t > 0.5 else 0.018
				var spr := Vector3(randf_range(-spread_a, spread_a), randf_range(-spread_a, spread_a), randf_range(-spread_a, spread_a))
				_fire_projectile(u, eye_pos + look_dir * 0.7, (look_dir + spr).normalized(), "bullet", 480.0, float(sp["dmg"]), 0.0, game)
				vm_recoil = minf(0.11, vm_recoil + 0.045)
				vm_muzzle_t = 0.055
				cam_pitch = clampf(cam_pitch + 0.0085, -1.25, 1.25)
				if int(u["mag"]) <= 0:
					u["reload_t"] = 1.65
		else:
			if int(u["at_ammo"]) > 0:
				u["at_ammo"] = int(u["at_ammo"]) - 1
				u["fire_cd"] = 2.6
				_fire_projectile(u, eye_pos + look_dir * 1.1, look_dir, "rpg", 165.0, 260.0, 12.0, game)
				vm_recoil = 0.16
				vm_muzzle_t = 0.10

	# Frag Grenade [G]
	if Input.is_key_pressed(KEY_G) and int(u["grenades"]) > 0 and float(u["mg_cd"]) <= 0.0:
		u["grenades"] = int(u["grenades"]) - 1
		u["mg_cd"] = 1.5
		_fire_projectile(u, eye_pos + look_dir * 0.8, (look_dir + Vector3(0.0, 0.28, 0.0)).normalized(), "grenade", 26.0, 145.0, 11.0, game)

	# Animate FPS 3D M4 / AKM / RPG Viewmodel!
	vm_recoil = move_toward(vm_recoil, 0.0, dt * 0.65)
	vm_muzzle_t = maxf(0.0, vm_muzzle_t - dt)
	if vm_muzzle_flash != null:
		vm_muzzle_flash.visible = vm_muzzle_t > 0.0
	if vm_rifle != null:
		var hip := Vector3(0.22, -0.22, -0.48)
		var ads := Vector3(0.0, -0.145, -0.36)
		var b_x := sin(vm_bob_t) * 0.012 * (1.0 - ads_t * 0.75)
		var b_y := absf(cos(vm_bob_t)) * 0.012 * (1.0 - ads_t * 0.75)
		var r_drop := -0.18 if float(u["reload_t"]) > 0.0 else 0.0
		vm_rifle.position = hip.lerp(ads, ads_t) + Vector3(b_x, -b_y + r_drop, vm_recoil)
		vm_rifle.rotation_degrees = Vector3(vm_recoil * 68.0 + (r_drop * 120.0), 0.0, 0.0)

func _step_ai_unit(u: Dictionary, dt: float, game) -> void:
	var sp: Dictionary = u["spec"]
	var my_pos := Vector3(u["pos"])
	var fac := String(u["faction"])
	var is_tank := (String(u["kind"]) == "tank")

	# Find nearest enemy urban unit (tank or infantry)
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

	var goal: Vector3 = Vector3(best_e["pos"]) if (not best_e.is_empty() and best_d > (140.0 if is_tank else 48.0)) else Vector3(u["ai_goal"])
	var to_g := goal - my_pos; to_g.y = 0.0
	if to_g.length() > (18.0 if is_tank else 6.0):
		var want_yaw := atan2(-to_g.x, -to_g.z)
		var diff := wrapf(want_yaw - float(u["yaw"]), -PI, PI)
		u["yaw"] = float(u["yaw"]) + clampf(diff, -1.6 * dt, 1.6 * dt)
		var spd := (float(sp["max_spd"]) * 0.42) if is_tank else (float(sp["spd"]) * 0.65)
		var fwd := Vector3(-sin(float(u["yaw"])), 0.0, -cos(float(u["yaw"])))
		u["pos"] = _move_with_city_collision(my_pos, fwd * spd * dt, 3.2 if is_tank else 0.85)
		var nd: Node3D = u["node"]
		nd.position = u["pos"]; nd.rotation.y = float(u["yaw"])

	if not best_e.is_empty():
		var epos := Vector3(best_e["pos"]) + Vector3(0.0, 1.4, 0.0)
		var to_e := epos - (Vector3(u["pos"]) + Vector3(0.0, 1.8 if is_tank else 1.3, 0.0))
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
					var dir := (epos - mpos + Vector3(0.0, best_d * 0.012, 0.0)).normalized()
					_fire_projectile(u, mpos, dir, "shell", float(sp["shell_spd"]) * 0.85, float(sp["shell_dmg"]) * 0.55, float(sp["splash_r"]), game)
		elif not is_tank:
			u["yaw"] = e_yaw
			(u["node"] as Node3D).rotation.y = e_yaw
			if float(u["fire_cd"]) <= 0.0:
				var los_i: Dictionary = WorldBuilder.check_seg_collision(Vector3(u["pos"]) + Vector3(0.0, 1.4, 0.0), epos, 0.4)
				if not bool(los_i.get("hit", false)):
					u["fire_cd"] = randf_range(0.32, 0.68)
					var mpos_i: Vector3 = (u["muzzle"] as Node3D).global_position
					var spr := Vector3(randf_range(-0.045, 0.045), randf_range(-0.035, 0.035), randf_range(-0.045, 0.045))
					_fire_projectile(u, mpos_i, (epos - mpos_i).normalized() + spr, "bullet", 380.0, float(sp["dmg"]) * 0.45, 0.0, game)

func _step_projectiles(dt: float, game) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - dt
		var p0 := Vector3(pr["pos"])
		var v := Vector3(pr["vel"])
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
		var pfac := String(pr["faction"])
		var shooter: Dictionary = pr["shooter"]
		var killer_pl := bool(shooter.get("is_player", false))
		var is_expl := String(pr["kind"]) in ["shell", "rpg", "grenade"]

		# Direct hit check against enemy urban units
		for u in units:
			if not bool(u["alive"]) or String(u["faction"]) == pfac: continue
			var hit_r := 3.6 if String(u["kind"]) == "tank" else 1.25
			var upos := Vector3(u["pos"]) + Vector3(0.0, 1.4 if String(u["kind"]) == "tank" else 1.0, 0.0)
			if p1.distance_to(upos) <= hit_r:
				var eff_dmg := float(pr["dmg"]) * (0.08 if (String(u["kind"]) == "tank" and String(pr["kind"]) == "bullet") else 1.0)
				apply_damage_to_unit(u, eff_dmg, game, killer_pl)
				hit_done = true
				break

		# Terrain or City Building impact check
		var gy: float = WorldBuilder.terrain_height(p1.x, p1.z)
		if not hit_done and (p1.y <= gy + 0.15 or bool(WorldBuilder.check_seg_collision(p0, p1, 0.25).get("hit", false))):
			hit_done = true

		if hit_done or float(pr["life"]) <= 0.0:
			if hit_done and is_expl:
				var sr := float(pr["splash_r"])
				if game != null and game.vfx != null:
					game.vfx.spawn_explosion(p1, 0.95 if String(pr["kind"]) == "shell" else 0.72)
				if sr > 1.0:
					for u in units:
						if not bool(u["alive"]) or String(u["faction"]) == pfac: continue
						var d := p1.distance_to(Vector3(u["pos"]) + Vector3(0.0, 1.2, 0.0))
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
	}
