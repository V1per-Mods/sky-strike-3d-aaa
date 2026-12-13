class_name VfxPool
extends RefCounted

# ============================================================================
# Zero-Allocation Pooled Combat VFX Manager
# - Bullets & AA tracers (with prev_pos for swept segment hit detection!)
# - Smoke / missile trails / wingtip vortices / LERX condensation
# - Medium-altitude AA Flak airbursts (black soot + orange flash core)
# - Multi-stage Explosions (white flash + fireball + shockwave + dynamic light)
# - Persistent rising dark smoke plumes from destroyed AA/SAM/depots
# - Ground blast craters aligned flush with terrain normal
# - Flares + Chaff, debris, sparks, Prandtl-Glauert vapor cones, lightning
# ============================================================================

var puff_mesh: SphereMesh
var shock_mesh: TorusMesh
var vapor_mesh: CylinderMesh
var bullet_mesh: BoxMesh
var flare_mesh: SphereMesh
var spark_mesh: BoxMesh
var debris_mesh: BoxMesh
var expl_mesh: SphereMesh
var crater_mesh: CylinderMesh

var bullet_mat_std: StandardMaterial3D
var bullet_mat_aa: StandardMaterial3D
var flare_mat: StandardMaterial3D
var chaff_mat: StandardMaterial3D
var smoke_mat_white: Material
var smoke_mat_dark: Material
var smoke_mat_vortex: Material
var smoke_mat_lerx: Material
var smoke_mat_dust: Material
var smoke_mat_fire: Material
var flak_soot_mat: StandardMaterial3D
var debris_mat: StandardMaterial3D
var spark_mat: StandardMaterial3D
var crater_mat: StandardMaterial3D
var bolt_mat: StandardMaterial3D

var bullet_pool: Array = []
var bullet_idx: int = 0
var smoke_pool: Array = []
var smoke_idx: int = 0
var flare_pool: Array = []
var flare_idx: int = 0
var flak_pool: Array = []
var flak_idx: int = 0
var expl_pool: Array = []
var expl_idx: int = 0
var expl_lights: Array = []
var expl_light_idx: int = 0
var debris_pool: Array = []
var debris_idx: int = 0
var crater_pool: Array = []
var crater_idx: int = 0
var vapor_pool: Array = []
var vapor_idx: int = 0
var smoke_columns: Array = [] # [{pos, cd, life}]
var bolts: Array = []


func init_shared_assets() -> void:
	puff_mesh = SphereMesh.new()
	puff_mesh.radius = 2.4; puff_mesh.height = 4.8; puff_mesh.radial_segments = 16; puff_mesh.rings = 8

	shock_mesh = TorusMesh.new()
	shock_mesh.inner_radius = 15.0; shock_mesh.outer_radius = 21.0; shock_mesh.rings = 24; shock_mesh.ring_segments = 8

	# Hollow open-ended Prandtl-Glauert transonic condensation cone (NO solid white end-caps!)
	vapor_mesh = CylinderMesh.new()
	vapor_mesh.top_radius = 1.05; vapor_mesh.bottom_radius = 6.2; vapor_mesh.height = 4.6
	vapor_mesh.cap_top = false; vapor_mesh.cap_bottom = false
	vapor_mesh.radial_segments = 28; vapor_mesh.rings = 2

	bullet_mesh = BoxMesh.new(); bullet_mesh.size = Vector3(0.58, 0.58, 22.0)

	bullet_mat_std = StandardMaterial3D.new()
	bullet_mat_std.albedo_color = Color(1.0, 0.94, 0.35); bullet_mat_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bullet_mat_std.emission_enabled = true; bullet_mat_std.emission = Color(1.0, 0.88, 0.25); bullet_mat_std.emission_energy_multiplier = 4.5

	bullet_mat_aa = StandardMaterial3D.new()
	bullet_mat_aa.albedo_color = Color(1.0, 0.42, 0.16); bullet_mat_aa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bullet_mat_aa.emission_enabled = true; bullet_mat_aa.emission = Color(1.0, 0.34, 0.10); bullet_mat_aa.emission_energy_multiplier = 5.5

	flare_mesh = SphereMesh.new(); flare_mesh.radius = 2.2; flare_mesh.height = 4.4; flare_mesh.radial_segments = 12; flare_mesh.rings = 6
	flare_mat = StandardMaterial3D.new()
	flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flare_mat.albedo_color = Color(1.0, 0.96, 0.65)
	flare_mat.emission_enabled = true; flare_mat.emission = Color(1.0, 0.82, 0.26); flare_mat.emission_energy_multiplier = 6.5

	chaff_mat = StandardMaterial3D.new()
	chaff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chaff_mat.albedo_color = Color(0.84, 0.92, 1.0, 0.78)
	chaff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	spark_mesh = BoxMesh.new(); spark_mesh.size = Vector3(0.60, 0.60, 4.8)
	debris_mesh = BoxMesh.new(); debris_mesh.size = Vector3(5.2, 0.65, 3.6)
	expl_mesh = SphereMesh.new(); expl_mesh.radius = 12.0; expl_mesh.height = 24.0; expl_mesh.radial_segments = 24; expl_mesh.rings = 14

	crater_mesh = CylinderMesh.new()
	crater_mesh.top_radius = 24.0; crater_mesh.bottom_radius = 28.0; crater_mesh.height = 1.6; crater_mesh.radial_segments = 16

	var smoke_sh: Shader = load("res://shaders/smoke_soft.gdshader")
	var sm_w := ShaderMaterial.new(); sm_w.shader = smoke_sh
	sm_w.set_shader_parameter("puff_color", Color(0.94, 0.95, 0.98, 0.52))
	sm_w.set_shader_parameter("softness", 2.2)
	sm_w.set_shader_parameter("sun_shade", 0.24)
	smoke_mat_white = sm_w

	var sm_d := ShaderMaterial.new(); sm_d.shader = smoke_sh
	sm_d.set_shader_parameter("puff_color", Color(0.065, 0.060, 0.062, 0.88))
	sm_d.set_shader_parameter("softness", 1.75)
	sm_d.set_shader_parameter("sun_shade", 0.34)
	smoke_mat_dark = sm_d

	var sm_v := ShaderMaterial.new(); sm_v.shader = smoke_sh
	sm_v.set_shader_parameter("puff_color", Color(0.92, 0.95, 0.99, 0.22))
	sm_v.set_shader_parameter("softness", 3.2)
	sm_v.set_shader_parameter("sun_shade", 0.08)
	smoke_mat_vortex = sm_v

	var sm_l := ShaderMaterial.new(); sm_l.shader = smoke_sh
	sm_l.set_shader_parameter("puff_color", Color(0.95, 0.97, 1.0, 0.14))
	sm_l.set_shader_parameter("softness", 3.4)
	sm_l.set_shader_parameter("sun_shade", 0.06)
	smoke_mat_lerx = sm_l

	var sm_du := ShaderMaterial.new(); sm_du.shader = smoke_sh
	sm_du.set_shader_parameter("puff_color", Color(0.84, 0.68, 0.45, 0.78))
	sm_du.set_shader_parameter("softness", 2.15)
	sm_du.set_shader_parameter("sun_shade", 0.36)
	sm_du.set_shader_parameter("turb_strength", 0.92)
	smoke_mat_dust = sm_du

	var sm_fi := ShaderMaterial.new(); sm_fi.shader = smoke_sh
	sm_fi.set_shader_parameter("puff_color", Color(1.0, 0.44, 0.07, 0.94))
	sm_fi.set_shader_parameter("softness", 2.35)
	sm_fi.set_shader_parameter("sun_shade", 0.08)
	sm_fi.set_shader_parameter("emit_mul", 3.6)
	smoke_mat_fire = sm_fi

	flak_soot_mat = StandardMaterial3D.new()
	flak_soot_mat.albedo_color = Color(0.08, 0.08, 0.09, 0.86)
	flak_soot_mat.roughness = 1.0
	flak_soot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flak_soot_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	debris_mat = StandardMaterial3D.new()
	debris_mat.albedo_color = Color(0.24, 0.26, 0.30)
	debris_mat.emission_enabled = true; debris_mat.emission = Color(1.0, 0.35, 0.05); debris_mat.emission_energy_multiplier = 2.0

	spark_mat = StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(1.0, 0.88, 0.30)
	spark_mat.emission_enabled = true; spark_mat.emission = Color(1.0, 0.72, 0.14); spark_mat.emission_energy_multiplier = 8.0

	crater_mat = StandardMaterial3D.new()
	crater_mat.albedo_color = Color(0.09, 0.08, 0.07, 0.86)
	crater_mat.roughness = 0.98
	crater_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	bolt_mat = StandardMaterial3D.new()
	bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_mat.albedo_color = Color(0.92, 0.97, 1.0)
	bolt_mat.emission_enabled = true; bolt_mat.emission = Color(0.85, 0.95, 1.0); bolt_mat.emission_energy_multiplier = 10.0


func build_pools(world_root: Node3D, detail_level: int = 1) -> void:
	bullet_pool.clear(); smoke_pool.clear(); flare_pool.clear()
	flak_pool.clear(); expl_pool.clear(); expl_lights.clear()
	debris_pool.clear(); crater_pool.clear(); vapor_pool.clear()
	smoke_columns.clear(); bolts.clear()
	bullet_idx = 0; smoke_idx = 0; flare_idx = 0; flak_idx = 0
	expl_idx = 0; expl_light_idx = 0; debris_idx = 0; crater_idx = 0; vapor_idx = 0

	var b_cnt := 96 if detail_level < 0 else 180
	var s_cnt := 96 if detail_level < 0 else (200 if detail_level == 0 else (340 if detail_level == 1 else 440))
	var f_cnt := 40 if detail_level < 0 else 72
	var fk_cnt := 18 if detail_level < 0 else 38
	var ex_cnt := 12 if detail_level < 0 else 22
	var db_cnt := 28 if detail_level < 0 else 76
	var cr_cnt := 10 if detail_level < 0 else 28
	var vp_cnt := 0 if detail_level < 0 else 10

	for _i in range(b_cnt):
		var bm := MeshInstance3D.new()
		bm.mesh = bullet_mesh; bm.material_override = bullet_mat_std; bm.visible = false
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(bm)
		bullet_pool.append({
			"active": false, "node": bm, "owner": null, "faction": "", "is_aa": false,
			"pos": Vector3.ZERO, "prev_pos": Vector3.ZERO, "vel": Vector3.ZERO, "dmg": 18.0, "life": 0.0
		})

	for _i in range(s_cnt):
		var sm := MeshInstance3D.new()
		sm.mesh = puff_mesh; sm.material_override = smoke_mat_white; sm.visible = false
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(sm)
		smoke_pool.append({
			"active": false, "node": sm, "vel": Vector3.ZERO,
			"life": 0.0, "max_life": 1.0, "base_sc": 1.0, "grow": 1.9
		})

	for _i in range(f_cnt):
		var fm := MeshInstance3D.new()
		fm.mesh = flare_mesh; fm.material_override = flare_mat; fm.visible = false
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(fm)
		flare_pool.append({
			"active": false, "node": fm, "owner": null, "is_chaff": false,
			"pos": Vector3.ZERO, "vel": Vector3.ZERO, "life": 0.0
		})

	# Pooled AA Flak airbursts (black soot cloud + bright orange flash core!)
	for _i in range(fk_cnt):
		var froot := Node3D.new(); froot.visible = false; world_root.add_child(froot)
		var fcore := MeshInstance3D.new(); fcore.mesh = puff_mesh
		var fcmat := StandardMaterial3D.new()
		fcmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fcmat.albedo_color = Color(1.0, 0.56, 0.14, 0.95)
		fcmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fcore.material_override = fcmat
		fcore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		froot.add_child(fcore)
		var fsoot := MeshInstance3D.new(); fsoot.mesh = puff_mesh
		var fsmat := flak_soot_mat.duplicate() as StandardMaterial3D
		fsoot.material_override = fsmat
		fsoot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		froot.add_child(fsoot)
		flak_pool.append({
			"active": false, "root": froot, "core": fcore, "core_mat": fcmat,
			"soot": fsoot, "soot_mat": fsmat, "life": 0.0, "max_life": 2.4, "sc": 1.0
		})

	# Pooled Multi-Stage Volumetric Explosions (soft Fresnel turbulent fire — ZERO hard bubbles!)
	var smoke_sh_ex: Shader = load("res://shaders/smoke_soft.gdshader")
	for _i in range(ex_cnt):
		var eroot := Node3D.new(); eroot.visible = false; world_root.add_child(eroot)
		var flash := MeshInstance3D.new(); flash.mesh = expl_mesh
		var flmat := ShaderMaterial.new(); flmat.shader = smoke_sh_ex
		flmat.set_shader_parameter("puff_color", Color(1.0, 0.94, 0.72, 0.95))
		flmat.set_shader_parameter("softness", 3.0)
		flmat.set_shader_parameter("emit_mul", 4.5)
		flash.material_override = flmat; flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eroot.add_child(flash)

		var ball := MeshInstance3D.new(); ball.mesh = expl_mesh
		var bmat := ShaderMaterial.new(); bmat.shader = smoke_sh_ex
		bmat.set_shader_parameter("puff_color", Color(1.0, 0.42, 0.06, 0.95))
		bmat.set_shader_parameter("softness", 2.55)
		bmat.set_shader_parameter("emit_mul", 3.2)
		ball.material_override = bmat; ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eroot.add_child(ball)

		var sw := MeshInstance3D.new(); sw.mesh = shock_mesh
		var swmat := StandardMaterial3D.new()
		swmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		swmat.albedo_color = Color(0.86, 0.74, 0.54, 0.36)
		swmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		swmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sw.material_override = swmat; sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eroot.add_child(sw)

		expl_pool.append({
			"active": false, "root": eroot, "flash": flash, "flash_mat": flmat,
			"ball": ball, "ball_mat": bmat, "sw": sw, "sw_mat": swmat,
			"has_sw": false, "life": 0.0, "max_life": 1.35, "base_sc": 1.0
		})

	# 3 pooled dynamic OmniLights for dramatic nearby explosion illumination
	for _i in range(3):
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.62, 0.24)
		ol.light_energy = 0.0; ol.omni_range = 360.0; ol.shadow_enabled = false
		world_root.add_child(ol)
		expl_lights.append({"light": ol, "life": 0.0, "max_life": 0.5, "peak": 12.0})

	for _i in range(db_cnt):
		var dm := MeshInstance3D.new()
		dm.mesh = debris_mesh; dm.material_override = debris_mat; dm.visible = false
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(dm)
		debris_pool.append({
			"active": false, "node": dm, "pos": Vector3.ZERO,
			"vel": Vector3.ZERO, "spin": Vector3.ZERO, "life": 0.0
		})

	for _i in range(cr_cnt):
		var cm := MeshInstance3D.new()
		cm.mesh = crater_mesh; cm.material_override = crater_mat; cm.visible = false
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(cm)
		crater_pool.append(cm)

	for _i in range(vp_cnt):
		var vm := MeshInstance3D.new(); vm.mesh = vapor_mesh
		var vmat := StandardMaterial3D.new()
		vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vmat.albedo_color = Color(0.92, 0.96, 1.0, 0.22)
		vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		vmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		vm.material_override = vmat; vm.visible = false
		vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(vm)
		vapor_pool.append({"active": false, "node": vm, "mat": vmat, "jet": null, "life": 0.0, "max_life": 0.40})


static func safe_look_at(n: Node3D, tgt: Vector3) -> void:
	var d := tgt - n.position
	if d.length_squared() < 1e-6:
		return
	var dn := d.normalized()
	var up_v := Vector3.RIGHT if absf(dn.dot(Vector3.UP)) > 0.985 else Vector3.UP
	n.look_at(tgt, up_v)


func spawn_bullet(pos: Vector3, vel: Vector3, faction: String, dmg: float, life: float, owner_jet = null, is_aa: bool = false) -> void:
	if bullet_pool.is_empty():
		return
	var slot: Dictionary = bullet_pool[bullet_idx]
	bullet_idx = (bullet_idx + 1) % bullet_pool.size()
	var m: MeshInstance3D = slot["node"]
	m.material_override = bullet_mat_aa if is_aa else bullet_mat_std
	m.scale = Vector3(0.45, 0.45, 0.92) if is_aa else Vector3.ONE
	m.position = pos
	m.visible = true
	safe_look_at(m, pos + vel.normalized())
	slot["active"] = true
	slot["owner"] = owner_jet
	slot["faction"] = faction
	slot["is_aa"] = is_aa
	slot["pos"] = pos
	slot["prev_pos"] = pos
	slot["vel"] = vel
	slot["dmg"] = dmg
	slot["life"] = life


func spawn_smoke(pos: Vector3, style: int = 0, sc: float = 1.0, life_s: float = 1.4, vel: Vector3 = Vector3.ZERO, grow: float = 1.85) -> void:
	# style: 0=white motor, 1=dark damage/fire, 2=wingtip vortex, 3=LERX vapor, 4=ground dust
	if smoke_pool.is_empty():
		return
	var sp: Dictionary = smoke_pool[smoke_idx]
	smoke_idx = (smoke_idx + 1) % smoke_pool.size()
	var m: MeshInstance3D = sp["node"]
	match style:
		1: m.material_override = smoke_mat_dark
		2: m.material_override = smoke_mat_vortex
		3: m.material_override = smoke_mat_lerx
		4: m.material_override = smoke_mat_dust
		5: m.material_override = smoke_mat_fire
		_: m.material_override = smoke_mat_white
	m.position = pos
	m.scale = Vector3.ONE * sc
	m.visible = true
	sp["active"] = true
	sp["vel"] = vel
	sp["life"] = life_s
	sp["max_life"] = maxf(0.05, life_s)
	sp["base_sc"] = sc
	sp["grow"] = grow


func spawn_flare(pos: Vector3, vel: Vector3, owner_jet, is_chaff: bool = false, life_s: float = 3.2) -> Dictionary:
	if flare_pool.is_empty():
		return {}
	var fp: Dictionary = flare_pool[flare_idx]
	flare_idx = (flare_idx + 1) % flare_pool.size()
	var m: MeshInstance3D = fp["node"]
	m.material_override = chaff_mat if is_chaff else flare_mat
	m.scale = Vector3(1.5, 0.35, 1.5) if is_chaff else Vector3.ONE
	m.position = pos; m.visible = true
	fp["active"] = true; fp["owner"] = owner_jet; fp["is_chaff"] = is_chaff
	fp["pos"] = pos; fp["vel"] = vel; fp["life"] = life_s
	return fp


func spawn_flak_burst(pos: Vector3, sc: float = 1.0) -> void:
	if flak_pool.is_empty():
		return
	var fk: Dictionary = flak_pool[flak_idx]
	flak_idx = (flak_idx + 1) % flak_pool.size()
	var r: Node3D = fk["root"]
	r.position = pos; r.visible = true
	fk["core"].scale = Vector3.ONE * (2.6 * sc)
	fk["core_mat"].albedo_color = Color(1.0, 0.62, 0.16, 0.96)
	fk["soot"].scale = Vector3.ONE * (3.2 * sc)
	fk["soot_mat"].albedo_color = Color(0.07, 0.07, 0.085, 0.88)
	fk["life"] = 2.6; fk["max_life"] = 2.6; fk["sc"] = sc; fk["active"] = true


func spawn_explosion(pos: Vector3, sc: float = 1.0, with_shockwave: bool = false, ground_crater: bool = false, with_smoke_column: bool = false) -> void:
	var over_water := ground_crater and WorldBuilder.is_over_water(pos.x, pos.z)
	if not expl_pool.is_empty():
		var ex: Dictionary = expl_pool[expl_idx]
		expl_idx = (expl_idx + 1) % expl_pool.size()
		var r: Node3D = ex["root"]
		r.position = pos; r.visible = true
		ex["flash"].visible = true; ex["flash"].scale = Vector3.ONE * sc * (0.45 if over_water else 0.72)
		(ex["flash_mat"] as ShaderMaterial).set_shader_parameter("puff_color", Color(0.92, 0.97, 1.0, 0.85) if over_water else Color(1.0, 0.95, 0.76, 0.96))
		(ex["flash_mat"] as ShaderMaterial).set_shader_parameter("emit_mul", 1.1 if over_water else 4.6)
		ex["ball"].scale = Vector3.ONE * sc * (0.48 if over_water else 0.68)
		(ex["ball_mat"] as ShaderMaterial).set_shader_parameter("puff_color", Color(0.84, 0.93, 0.96, 0.78) if over_water else Color(1.0, 0.42, 0.07, 0.96))
		(ex["ball_mat"] as ShaderMaterial).set_shader_parameter("emit_mul", 1.0 if over_water else 3.4)
		ex["sw"].visible = with_shockwave
		ex["sw"].scale = Vector3(0.45, 0.35, 0.45)
		ex["sw_mat"].albedo_color = Color(0.88, 0.96, 1.0, 0.36) if over_water else Color(0.84, 0.72, 0.52, 0.36)
		ex["has_sw"] = with_shockwave
		ex["over_water"] = over_water
		ex["life"] = 1.45; ex["max_life"] = 1.45; ex["base_sc"] = sc; ex["active"] = true

	if over_water:
		# Towering white river/sea geyser splash column!
		for k in range(8):
			var w_off := Vector3(randf_range(-14.0, 14.0), float(k) * 7.5 * sc, randf_range(-14.0, 14.0))
			var w_vel := Vector3(randf_range(-18.0, 18.0), randf_range(38.0, 82.0) * minf(sc, 2.2), randf_range(-18.0, 18.0))
			spawn_smoke(pos + w_off, 0, randf_range(2.2, 4.2) * sc, randf_range(1.8, 3.4), w_vel, 2.4)
	else:
		# Multi-stage cinematic War Thunder desert fireball + incandescent flame puffs + black mushroom cloud!
		var fire_n := 6 if with_shockwave else 3
		for _f in range(fire_n):
			var foff := Vector3(randf_range(-11.0, 11.0), randf_range(2.0, 18.0), randf_range(-11.0, 11.0)) * sc
			var fvel := Vector3(randf_range(-14.0, 14.0), randf_range(18.0, 44.0), randf_range(-14.0, 14.0))
			spawn_smoke(pos + foff, 5, randf_range(1.5, 2.8) * sc, randf_range(0.65, 1.35), fvel, 1.9)
		var puff_n := 9 if with_shockwave else 4
		for _k in range(puff_n):
			var off := Vector3(randf_range(-18.0, 18.0), randf_range(6.0, 30.0), randf_range(-18.0, 18.0)) * sc
			var rise := Vector3(randf_range(-14.0, 14.0), randf_range(22.0, 56.0), randf_range(-14.0, 14.0))
			spawn_smoke(pos + off, 1, randf_range(2.6, 4.8) * sc, randf_range(3.2, 5.8), rise, 2.5)
		if ground_crater:
			# Wide rolling golden desert sand/dust blast ring!
			for di in range(8):
				var ang := (float(di) / 8.0) * TAU + randf_range(-0.2, 0.2)
				var doff := Vector3(cos(ang) * 20.0, 4.5, sin(ang) * 20.0) * sc
				var dvel := Vector3(cos(ang) * 34.0, randf_range(12.0, 26.0), sin(ang) * 34.0) * minf(sc, 2.0)
				spawn_smoke(pos + doff, 4, randf_range(3.0, 4.6) * sc, randf_range(3.0, 4.8), dvel, 2.8)
			spawn_crater(pos, sc * 1.25)
		if with_smoke_column:
			smoke_columns.append({"pos": pos + Vector3(0.0, 6.0, 0.0), "cd": 0.0, "life": 68.0, "sc": clampf(sc, 1.2, 3.2)})
			if smoke_columns.size() > 24:
				smoke_columns.pop_front()

	# Dynamic flash light
	if not expl_lights.is_empty():
		var ld: Dictionary = expl_lights[expl_light_idx]
		expl_light_idx = (expl_light_idx + 1) % expl_lights.size()
		var ol: OmniLight3D = ld["light"]
		ol.position = pos + Vector3(0.0, 12.0, 0.0)
		ol.omni_range = clampf(260.0 * sc, 180.0, 720.0)
		ld["peak"] = clampf(14.0 * sc, 8.0, 32.0)
		ld["life"] = 0.55; ld["max_life"] = 0.55
		ol.light_energy = ld["peak"]


func spawn_crater(pos: Vector3, sc: float = 1.0) -> void:
	if crater_pool.is_empty():
		return
	var gy := WorldBuilder.terrain_height(pos.x, pos.z)
	if gy < 0.5:
		return # underwater
	var cm: MeshInstance3D = crater_pool[crater_idx]
	crater_idx = (crater_idx + 1) % crater_pool.size()
	cm.position = Vector3(pos.x, gy + 0.35, pos.z)
	var n := WorldBuilder.terrain_normal(pos.x, pos.z, 14.0)
	var r := Vector3.RIGHT
	if absf(n.dot(r)) > 0.95:
		r = Vector3.FORWARD
	var f := r.cross(n).normalized()
	r = n.cross(f).normalized()
	var s := clampf(sc * 0.68, 0.55, 2.2)
	cm.basis = Basis(r * s, n, f * s)
	cm.visible = true


func spawn_debris(pos: Vector3, base_vel: Vector3, count: int = 4, is_sparks: bool = false) -> void:
	if debris_pool.is_empty():
		return
	for _k in range(count):
		var db: Dictionary = debris_pool[debris_idx]
		debris_idx = (debris_idx + 1) % debris_pool.size()
		var m: MeshInstance3D = db["node"]
		m.mesh = spark_mesh if is_sparks else debris_mesh
		m.material_override = spark_mat if is_sparks else debris_mat
		m.scale = Vector3.ONE if is_sparks else Vector3(randf_range(0.65, 1.35), 1.0, randf_range(0.65, 1.35))
		m.position = pos; m.visible = true
		var sp := 70.0 if is_sparks else 105.0
		db["active"] = true
		db["pos"] = pos
		db["vel"] = base_vel * (0.35 if is_sparks else 0.50) + Vector3(randf_range(-sp, sp), randf_range(25.0, sp), randf_range(-sp, sp))
		db["spin"] = Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
		db["life"] = 1.05 if is_sparks else 4.8


func spawn_vapor_cone(j: AircraftSpecs.Jet, is_hyper: bool = false) -> void:
	if vapor_pool.is_empty():
		return
	var vc: Dictionary = vapor_pool[vapor_idx]
	vapor_idx = (vapor_idx + 1) % vapor_pool.size()
	var vm: MeshInstance3D = vc["node"]
	var vmat: StandardMaterial3D = vc["mat"]
	vmat.albedo_color = Color(0.62, 0.88, 1.0, 0.26) if is_hyper else Color(0.94, 0.97, 1.0, 0.22)
	vm.position = j.pos - j.forward() * 1.4
	vm.scale = Vector3(0.62, 0.72, 0.62)
	vm.visible = true
	safe_look_at(vm, vm.position + j.forward())
	vm.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	vc["jet"] = j; vc["life"] = 0.40; vc["max_life"] = 0.40; vc["active"] = true


func spawn_lightning(world_root: Node3D, lightning_light: OmniLight3D, center: Vector3) -> void:
	var bx := center.x + randf_range(-4600.0, 4600.0)
	var bz := center.z + randf_range(-4600.0, 4600.0)
	var top_y := randf_range(2050.0, 3000.0)
	var bot_y := maxf(0.0, WorldBuilder.terrain_height(bx, bz))
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in range(13):
		var t := float(i) / 12.0
		var jx := 0.0 if (i == 0 or i == 12) else randf_range(-240.0, 240.0)
		var jz := 0.0 if (i == 0 or i == 12) else randf_range(-240.0, 240.0)
		im.surface_add_vertex(Vector3(bx + jx, lerpf(top_y, bot_y, t), bz + jz))
	im.surface_end()
	var mi := MeshInstance3D.new(); mi.mesh = im; mi.material_override = bolt_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mi)
	bolts.append({"node": mi, "life": 0.25})
	lightning_light.position = Vector3(bx, top_y * 0.65, bz)
	lightning_light.light_energy = 15.0


func step_visual_fx(dt: float, cam_pos: Vector3) -> void:
	for fl in flare_pool:
		if not fl["active"]: continue
		var drag := 0.85 if bool(fl["is_chaff"]) else 0.15
		fl["vel"] = fl["vel"] * maxf(0.0, 1.0 - drag * dt)
		fl["vel"].y -= (8.0 if bool(fl["is_chaff"]) else 18.0) * dt
		fl["pos"] = fl["pos"] + fl["vel"] * dt
		fl["node"].position = fl["pos"]
		fl["life"] = float(fl["life"]) - dt
		if float(fl["life"]) <= 0.0:
			fl["active"] = false; fl["node"].visible = false

	for sp in smoke_pool:
		if not sp["active"]: continue
		sp["life"] = float(sp["life"]) - dt
		if float(sp["life"]) <= 0.0:
			sp["active"] = false; sp["node"].visible = false
		else:
			var prog := 1.0 - float(sp["life"]) / float(sp["max_life"])
			var n: MeshInstance3D = sp["node"]
			var v_sp: Vector3 = sp["vel"]
			v_sp *= maxf(0.0, 1.0 - 0.85 * dt)
			v_sp.y += 1.8 * dt
			sp["vel"] = v_sp
			n.position += v_sp * dt
			n.scale = Vector3.ONE * float(sp["base_sc"]) * (1.0 + prog * float(sp["grow"]))
			n.visible = (n.position.distance_squared_to(cam_pos) < 16000.0 * 16000.0)

	for fk in flak_pool:
		if not fk["active"]: continue
		fk["life"] = float(fk["life"]) - dt
		if float(fk["life"]) <= 0.0:
			fk["active"] = false; fk["root"].visible = false
			continue
		var p := 1.0 - float(fk["life"]) / float(fk["max_life"])
		var sc: float = float(fk["sc"])
		var flash_a := clampf(1.0 - p * 6.5, 0.0, 1.0)
		fk["core"].visible = flash_a > 0.02
		fk["core_mat"].albedo_color.a = flash_a
		fk["core"].scale = Vector3.ONE * sc * (2.6 + p * 8.0)
		fk["soot"].scale = Vector3.ONE * sc * (3.2 + p * 6.5)
		fk["soot_mat"].albedo_color.a = clampf((1.0 - p * p) * 0.84, 0.0, 0.86)

	for ex in expl_pool:
		if not ex["active"]: continue
		ex["life"] = float(ex["life"]) - dt
		if float(ex["life"]) <= 0.0:
			ex["active"] = false; ex["root"].visible = false
			continue
		var p := 1.0 - float(ex["life"]) / float(ex["max_life"])
		var bsc: float = float(ex["base_sc"])
		var ow_w := bool(ex.get("over_water", false))
		var fa := clampf(1.0 - p * 4.8, 0.0, 1.0)
		ex["flash"].visible = fa > 0.02
		ex["flash"].scale = Vector3.ONE * bsc * (0.55 + p * 1.55)
		(ex["flash_mat"] as ShaderMaterial).set_shader_parameter("puff_color", Color(0.92, 0.97, 1.0, fa * 0.8) if ow_w else Color(1.0, 0.95, 0.76, fa))
		ex["ball"].scale = Vector3.ONE * bsc * (0.55 + pow(p, 0.55) * 1.55)
		var b_col := Color(0.86, 0.94, 0.97, clampf((1.0 - p) * 0.70, 0.0, 1.0)) if ow_w else Color(1.0, lerpf(0.52, 0.14, p), lerpf(0.10, 0.02, p), clampf((1.0 - p) * 0.96, 0.0, 1.0))
		(ex["ball_mat"] as ShaderMaterial).set_shader_parameter("puff_color", b_col)
		(ex["ball_mat"] as ShaderMaterial).set_shader_parameter("emit_mul", 1.0 if ow_w else lerpf(3.6, 0.6, p))
		if bool(ex["has_sw"]):
			var sw_sc := lerpf(0.5, 4.4 * bsc, pow(p, 0.68))
			ex["sw"].scale = Vector3(sw_sc, 0.30, sw_sc)
			ex["sw_mat"].albedo_color.a = clampf((1.0 - p) * 0.34, 0.0, 0.38)

	for ld in expl_lights:
		if float(ld["life"]) > 0.0:
			ld["life"] = maxf(0.0, float(ld["life"]) - dt)
			var t := float(ld["life"]) / float(ld["max_life"])
			(ld["light"] as OmniLight3D).light_energy = float(ld["peak"]) * t * t

	for db in debris_pool:
		if not db["active"]: continue
		db["vel"].y -= 62.0 * dt
		db["pos"] = db["pos"] + db["vel"] * dt
		var dn: MeshInstance3D = db["node"]
		dn.position = db["pos"]
		dn.rotation += (db["spin"] as Vector3) * dt
		db["life"] = float(db["life"]) - dt
		if float(db["life"]) <= 0.0 or db["pos"].y < WorldBuilder.terrain_height(db["pos"].x, db["pos"].z):
			db["active"] = false; dn.visible = false

	for vc in vapor_pool:
		if not vc["active"]: continue
		vc["life"] = float(vc["life"]) - dt
		if float(vc["life"]) <= 0.0:
			vc["active"] = false; vc["node"].visible = false
			continue
		var prog := 1.0 - float(vc["life"]) / float(vc["max_life"])
		var jv = vc["jet"]
		if jv is AircraftSpecs.Jet and jv.state == "flying":
			vc["node"].position = jv.pos - jv.forward() * (1.2 + prog * 4.2)
			safe_look_at(vc["node"], vc["node"].position + jv.forward())
			vc["node"].rotate_object_local(Vector3.RIGHT, -PI * 0.5)
		var sc := 0.58 + prog * 0.58
		vc["node"].scale = Vector3(sc, 0.72 + prog * 0.30, sc)
		vc["mat"].albedo_color.a = clampf(sin(prog * PI) * 0.16, 0.0, 0.18)

	# Persistent dark smoke plumes rising from destroyed ground sites
	for i in range(smoke_columns.size() - 1, -1, -1):
		var col: Dictionary = smoke_columns[i]
		col["life"] = float(col["life"]) - dt
		if float(col["life"]) <= 0.0:
			smoke_columns.remove_at(i); continue
		col["cd"] = float(col["cd"]) - dt
		if float(col["cd"]) <= 0.0:
			col["cd"] = 0.42
			var cp: Vector3 = col["pos"]
			if cp.distance_squared_to(cam_pos) < 12000.0 * 12000.0:
				var csc: float = float(col["sc"])
				spawn_smoke(cp + Vector3(randf_range(-8, 8), 4.0, randf_range(-8, 8)), 1, 2.2 * csc, 4.5, Vector3(6.0, 26.0, 3.0), 2.8)

	for i in range(bolts.size() - 1, -1, -1):
		bolts[i]["life"] = float(bolts[i]["life"]) - dt
		if float(bolts[i]["life"]) <= 0.0:
			if is_instance_valid(bolts[i]["node"]):
				bolts[i]["node"].queue_free()
			bolts.remove_at(i)


static func seg_point_dist_sq(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 1e-8:
		return a.distance_squared_to(p)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return (a + ab * t).distance_squared_to(p)
