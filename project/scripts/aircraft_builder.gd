class_name AircraftBuilder
extends RefCounted

# ============================================================================
# Smooth Multi-Part 3D Aircraft Assembly Builder
# - Reuses cached smooth-normal, UV-mapped OBJ meshes & livery ShaderMaterials
# - Builds tapered NACA-0009 airfoil control surfaces (ailerons, flaps,
#   elevators, canted twin/single rudders, beveled dorsal airbrake)
# - Builds 12-petal convergent-divergent nozzles with thrust-vectoring (TVC)
# - Builds multi-station symmetric hardpoints with twin-rack support
# - Builds immersive 3D cockpit canopy bow & HUD combiner frame for Cockpit Cam
# ============================================================================

var livery_shader: Shader
var ab_shader: Shader
var canopy_shader: Shader
var mesh_cache: Dictionary = {}
var mesh_rigs: Dictionary = {}
var tex_cache: Dictionary = {}
var livery_mat_cache: Dictionary = {}
var canopy_mat_cache: Dictionary = {}
var airfoil_cache: Dictionary = {}

# Shared PBR materials (allocated once — zero per-jet GC leaks!)
var noz_metal_mat: StandardMaterial3D
var noz_petal_mat: StandardMaterial3D
var noz_ring_mat: StandardMaterial3D
var ab_outer_std: ShaderMaterial
var ab_core_std: ShaderMaterial
var ab_outer_hyp: ShaderMaterial
var ab_core_hyp: ShaderMaterial
var pylon_mat: StandardMaterial3D
var gear_metal_mat: StandardMaterial3D
var gear_chrome_mat: StandardMaterial3D
var tire_mat: StandardMaterial3D
var airbrake_inner_mat: StandardMaterial3D
var chute_mat: StandardMaterial3D
var rope_mat: StandardMaterial3D
var cockpit_dark_mat: StandardMaterial3D
var cockpit_glass_mat: StandardMaterial3D
var cockpit_glow_mat: StandardMaterial3D

var msl_ir_mat: StandardMaterial3D
var msl_arh_mat: StandardMaterial3D
var msl_sam_mat: StandardMaterial3D
var bomb_kab_mat: StandardMaterial3D
var bomb_fab_mat: StandardMaterial3D

var petal_mesh: ArrayMesh
var chute_canopy_mesh: ArrayMesh


func setup(p_livery_sh: Shader, p_ab_sh: Shader, p_mesh_cache: Dictionary, p_rigs: Dictionary, p_tex_cache: Dictionary) -> void:
	livery_shader = p_livery_sh
	ab_shader = p_ab_sh
	canopy_shader = load("res://shaders/canopy_glass.gdshader")
	mesh_cache = p_mesh_cache
	mesh_rigs = p_rigs
	tex_cache = p_tex_cache
	_init_shared_materials()
	petal_mesh = _build_nozzle_petal_mesh()
	chute_canopy_mesh = _build_drogue_chute_mesh()


func _get_mesh(path: String) -> Mesh:
	if not mesh_cache.has(path):
		mesh_cache[path] = load(path)
	return mesh_cache[path]


func _init_shared_materials() -> void:
	var mnor: Texture2D = tex_cache.get("metal_nor_4k", null)
	var ti_alb: Texture2D = tex_cache.get("titanium_heat_albedo", null)
	var ti_nor: Texture2D = tex_cache.get("titanium_heat_normal", null)

	noz_metal_mat = StandardMaterial3D.new()
	noz_metal_mat.albedo_color = Color(0.78, 0.80, 0.85) if ti_alb != null else Color(0.28, 0.30, 0.35)
	if ti_alb: noz_metal_mat.albedo_texture = ti_alb
	noz_metal_mat.metallic = 0.90
	noz_metal_mat.roughness = 0.24
	noz_metal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ti_nor:
		noz_metal_mat.normal_enabled = true
		noz_metal_mat.normal_texture = ti_nor
		noz_metal_mat.normal_scale = 0.45
	elif mnor:
		noz_metal_mat.normal_enabled = true
		noz_metal_mat.normal_texture = mnor
		noz_metal_mat.normal_scale = 0.25

	noz_petal_mat = StandardMaterial3D.new()
	noz_petal_mat.albedo_color = Color(0.54, 0.56, 0.62) if ti_alb != null else Color(0.20, 0.21, 0.26)
	if ti_alb: noz_petal_mat.albedo_texture = ti_alb
	noz_petal_mat.metallic = 0.92
	noz_petal_mat.roughness = 0.22
	noz_petal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ti_nor:
		noz_petal_mat.normal_enabled = true
		noz_petal_mat.normal_texture = ti_nor
		noz_petal_mat.normal_scale = 0.40

	noz_ring_mat = StandardMaterial3D.new()
	noz_ring_mat.albedo_color = Color(0.14, 0.15, 0.19)
	noz_ring_mat.metallic = 0.92
	noz_ring_mat.roughness = 0.22

	ab_outer_std = ShaderMaterial.new()
	ab_outer_std.shader = ab_shader
	ab_outer_std.set_shader_parameter("core_col", Color(0.64, 0.88, 1.0))
	ab_outer_std.set_shader_parameter("outer_col", Color(1.0, 0.42, 0.06))
	ab_outer_std.set_shader_parameter("diamond_col", Color(1.0, 0.93, 0.68))
	ab_outer_std.set_shader_parameter("intensity", 3.1)
	ab_outer_std.set_shader_parameter("diamond_count", 5.5)

	ab_core_std = ShaderMaterial.new()
	ab_core_std.shader = ab_shader
	ab_core_std.set_shader_parameter("core_col", Color(0.95, 0.98, 1.0))
	ab_core_std.set_shader_parameter("outer_col", Color(0.30, 0.68, 1.0))
	ab_core_std.set_shader_parameter("diamond_col", Color(1.0, 0.97, 0.84))
	ab_core_std.set_shader_parameter("intensity", 3.8)
	ab_core_std.set_shader_parameter("diamond_count", 5.5)

	ab_outer_hyp = ShaderMaterial.new()
	ab_outer_hyp.shader = ab_shader
	ab_outer_hyp.set_shader_parameter("core_col", Color(0.65, 0.92, 1.0))
	ab_outer_hyp.set_shader_parameter("outer_col", Color(0.24, 0.44, 1.0))
	ab_outer_hyp.set_shader_parameter("diamond_col", Color(0.84, 0.62, 1.0))
	ab_outer_hyp.set_shader_parameter("intensity", 3.6)
	ab_outer_hyp.set_shader_parameter("diamond_count", 6.5)

	ab_core_hyp = ShaderMaterial.new()
	ab_core_hyp.shader = ab_shader
	ab_core_hyp.set_shader_parameter("core_col", Color(0.92, 0.98, 1.0))
	ab_core_hyp.set_shader_parameter("outer_col", Color(0.62, 0.38, 1.0))
	ab_core_hyp.set_shader_parameter("diamond_col", Color(1.0, 1.0, 1.0))
	ab_core_hyp.set_shader_parameter("intensity", 4.2)
	ab_core_hyp.set_shader_parameter("diamond_count", 6.5)

	pylon_mat = StandardMaterial3D.new()
	pylon_mat.albedo_color = Color(0.36, 0.40, 0.46)
	pylon_mat.metallic = 0.52
	pylon_mat.roughness = 0.42
	pylon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	gear_metal_mat = StandardMaterial3D.new()
	gear_metal_mat.albedo_color = Color(0.72, 0.76, 0.80)
	gear_metal_mat.metallic = 0.65
	gear_metal_mat.roughness = 0.34

	gear_chrome_mat = StandardMaterial3D.new()
	gear_chrome_mat.albedo_color = Color(0.92, 0.94, 0.96)
	gear_chrome_mat.metallic = 0.95
	gear_chrome_mat.roughness = 0.12

	tire_mat = StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.085, 0.10)
	tire_mat.roughness = 0.90

	airbrake_inner_mat = StandardMaterial3D.new()
	airbrake_inner_mat.albedo_color = Color(0.74, 0.16, 0.12)
	airbrake_inner_mat.metallic = 0.36
	airbrake_inner_mat.roughness = 0.48

	chute_mat = StandardMaterial3D.new()
	chute_mat.albedo_color = Color(0.94, 0.44, 0.14)
	chute_mat.roughness = 0.86
	chute_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	rope_mat = StandardMaterial3D.new()
	rope_mat.albedo_color = Color(0.84, 0.85, 0.82)
	rope_mat.roughness = 0.72

	cockpit_dark_mat = StandardMaterial3D.new()
	cockpit_dark_mat.albedo_color = Color(0.09, 0.10, 0.13)
	cockpit_dark_mat.metallic = 0.42
	cockpit_dark_mat.roughness = 0.56

	cockpit_glass_mat = StandardMaterial3D.new()
	cockpit_glass_mat.albedo_color = Color(0.18, 0.95, 0.55, 0.11)
	cockpit_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cockpit_glass_mat.roughness = 0.05
	cockpit_glass_mat.metallic = 0.25
	cockpit_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	cockpit_glow_mat = StandardMaterial3D.new()
	cockpit_glow_mat.albedo_color = Color(0.16, 0.88, 0.52)
	cockpit_glow_mat.emission_enabled = true
	cockpit_glow_mat.emission = Color(0.18, 0.95, 0.55)
	cockpit_glow_mat.emission_energy_multiplier = 1.6

	msl_ir_mat = StandardMaterial3D.new()
	msl_ir_mat.albedo_color = Color(0.92, 0.92, 0.90)
	msl_ir_mat.metallic = 0.35; msl_ir_mat.roughness = 0.28
	msl_ir_mat.emission_enabled = true; msl_ir_mat.emission = Color(1.0, 0.78, 0.20)
	msl_ir_mat.emission_energy_multiplier = 0.32
	msl_ir_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	msl_arh_mat = StandardMaterial3D.new()
	msl_arh_mat.albedo_color = Color(0.88, 0.90, 0.94)
	msl_arh_mat.metallic = 0.38; msl_arh_mat.roughness = 0.26
	msl_arh_mat.emission_enabled = true; msl_arh_mat.emission = Color(0.95, 0.30, 0.24)
	msl_arh_mat.emission_energy_multiplier = 0.28
	msl_arh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	msl_sam_mat = StandardMaterial3D.new()
	msl_sam_mat.albedo_color = Color(0.88, 0.86, 0.78)
	msl_sam_mat.metallic = 0.35; msl_sam_mat.roughness = 0.35
	msl_sam_mat.emission_enabled = true; msl_sam_mat.emission = Color(1.0, 0.42, 0.14)
	msl_sam_mat.emission_energy_multiplier = 1.4
	msl_sam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	bomb_kab_mat = StandardMaterial3D.new()
	bomb_kab_mat.albedo_color = Color(0.46, 0.54, 0.60)
	bomb_kab_mat.metallic = 0.45; bomb_kab_mat.roughness = 0.40
	bomb_kab_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	bomb_fab_mat = StandardMaterial3D.new()
	bomb_fab_mat.albedo_color = Color(0.28, 0.36, 0.24)
	bomb_fab_mat.metallic = 0.38; bomb_fab_mat.roughness = 0.48
	bomb_fab_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


# ---------- Smooth Procedural NACA-0009 Tapered Airfoil Builder (Zero BoxMesh slabs!) ----------
func _get_airfoil_mesh(span: float, chord: float, thickness: float, taper: float = 0.78) -> ArrayMesh:
	var key := "%.2f_%.2f_%.2f_%.2f" % [span, chord, thickness, taper]
	if airfoil_cache.has(key):
		return airfoil_cache[key]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Profile runs from z = 0 (hinge/rounded leading edge) -> z = +chord (sharp trailing edge)
	var prof_n := 7 # points per side (upper & lower)
	var prof_pts: Array[Vector2] = []
	for i in range(prof_n):
		var t := float(i) / float(prof_n - 1)
		# Smooth wedge-cambered NACA control surface profile
		var yt: float = thickness * 0.5 * (sqrt(maxf(0.0, t)) * (1.0 - t) * 2.15 + (1.0 - t) * 0.25)
		prof_pts.append(Vector2(t, yt))
	for i in range(prof_n - 2, 0, -1):
		var p := prof_pts[i]
		prof_pts.append(Vector2(p.x, -p.y))
	var ring_len := prof_pts.size()

	var span_segs := 4
	var rings: Array = []
	for si in range(span_segs + 1):
		var u := float(si) / float(span_segs) # 0..1 across span
		var x := (u - 0.5) * span
		var ch_mul := lerpf(1.0, taper, absf(u - 0.5) * 2.0)
		var th_mul := lerpf(1.0, maxf(0.55, taper), absf(u - 0.5) * 2.0)
		var ring: Array[Vector3] = []
		for p in prof_pts:
			ring.append(Vector3(x, p.y * th_mul, p.x * chord * ch_mul))
		rings.append(ring)

	for si in range(span_segs):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var u0 := float(si) / float(span_segs)
		var u1 := float(si + 1) / float(span_segs)
		for k in range(ring_len):
			var kn := (k + 1) % ring_len
			var v0 := float(k) / float(ring_len)
			var v1 := float(kn) / float(ring_len)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[k])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r1[k])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[kn])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[k])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[kn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r0[kn])

	# Smooth end caps
	for cap_idx in [0, span_segs]:
		var r: Array = rings[cap_idx]
		var ctr := Vector3.ZERO
		for p in r:
			ctr += p
		ctr /= float(ring_len)
		for k in range(ring_len):
			var kn := (k + 1) % ring_len
			if cap_idx == 0:
				st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(ctr)
				st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r[k])
				st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(r[kn])
			else:
				st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(ctr)
				st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(r[kn])
				st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r[k])

	st.generate_normals()
	st.generate_tangents()
	var am := st.commit()
	airfoil_cache[key] = am
	return am


func _build_nozzle_petal_mesh() -> ArrayMesh:
	# Tapered curved titanium exhaust turkey-feather petal hinged at z=0 extending to z=+1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w0 := 0.34
	var w1 := 0.25
	var th := 0.048
	var p00 := Vector3(-w0, th, 0.0); var p10 := Vector3(w0, th, 0.0)
	var p01 := Vector3(-w1, 0.0, 1.0); var p11 := Vector3(w1, 0.0, 1.0)
	var q00 := Vector3(-w0, -th * 0.5, 0.0); var q10 := Vector3(w0, -th * 0.5, 0.0)
	var q01 := Vector3(-w1, -th * 0.4, 1.0); var q11 := Vector3(w1, -th * 0.4, 1.0)
	# Outer face
	st.set_uv(Vector2(0, 0)); st.add_vertex(p00)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p10)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p11)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p00)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p11)
	st.set_uv(Vector2(0, 1)); st.add_vertex(p01)
	# Inner face
	st.set_uv(Vector2(0, 0)); st.add_vertex(q00)
	st.set_uv(Vector2(1, 1)); st.add_vertex(q11)
	st.set_uv(Vector2(1, 0)); st.add_vertex(q10)
	st.set_uv(Vector2(0, 0)); st.add_vertex(q00)
	st.set_uv(Vector2(0, 1)); st.add_vertex(q01)
	st.set_uv(Vector2(1, 1)); st.add_vertex(q11)
	st.generate_normals()
	return st.commit()


func _build_drogue_chute_mesh() -> ArrayMesh:
	# Smooth sculpted hemispherical-ribbon braking parachute canopy
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var rings := 6
	for ri in range(rings):
		var t0 := float(ri) / float(rings)
		var t1 := float(ri + 1) / float(rings)
		var r0 := sin(t0 * PI * 0.52) * 4.4 + 0.25
		var r1 := sin(t1 * PI * 0.52) * 4.4 + 0.25
		var z0 := -cos(t0 * PI * 0.52) * 3.8
		var z1 := -cos(t1 * PI * 0.52) * 3.8
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := Vector3(cos(a0) * r0, sin(a0) * r0, z0)
			var v10 := Vector3(cos(a1) * r0, sin(a1) * r0, z0)
			var v01 := Vector3(cos(a0) * r1, sin(a0) * r1, z1)
			var v11 := Vector3(cos(a1) * r1, sin(a1) * r1, z1)
			st.set_uv(Vector2(float(si) / segs, t0)); st.add_vertex(v00)
			st.set_uv(Vector2(float(si + 1) / segs, t0)); st.add_vertex(v10)
			st.set_uv(Vector2(float(si + 1) / segs, t1)); st.add_vertex(v11)
			st.set_uv(Vector2(float(si) / segs, t0)); st.add_vertex(v00)
			st.set_uv(Vector2(float(si + 1) / segs, t1)); st.add_vertex(v11)
			st.set_uv(Vector2(float(si) / segs, t1)); st.add_vertex(v01)
	st.generate_normals()
	return st.commit()


func _build_cockpit_interior(rig: Dictionary) -> Node3D:
	# Clean dark curved canopy bow frame + tinted HUD combiner glass + glare shield
	# Only shown in Cockpit Camera Mode (cam_mode == 1)
	var cp := Node3D.new()
	cp.visible = false
	var sh: Dictionary = rig.get("shader", {})
	var cz0: float = float(sh.get("canopy_z0", -6.2)) * 1.5
	var cz1: float = float(sh.get("canopy_z1", -2.0)) * 1.5
	var cy: float = float(sh.get("canopy_y", 0.35)) * 1.5 + 1.05
	var eye_z := lerpf(cz0, cz1, 0.46)
	cp.position = Vector3(0.0, cy, eye_z)

	# Curved glare shield lip ahead of pilot
	var gs := MeshInstance3D.new()
	var gs_m := CylinderMesh.new()
	gs_m.top_radius = 1.15; gs_m.bottom_radius = 1.38; gs_m.height = 1.6; gs_m.radial_segments = 20
	gs.mesh = gs_m; gs.material_override = cockpit_dark_mat
	gs.rotation_degrees.x = 90.0; gs.scale = Vector3(1.15, 1.0, 0.42)
	gs.position = Vector3(0.0, -0.82, -2.02)
	cp.add_child(gs)

	# Glowing MFD strip accents on left/center/right console dash
	for mx in [-0.52, 0.0, 0.52]:
		var mfd := MeshInstance3D.new()
		var mm := PlaneMesh.new(); mm.size = Vector2(0.36, 0.22)
		mfd.mesh = mm; mfd.material_override = cockpit_glow_mat
		mfd.rotation_degrees.x = 68.0
		mfd.position = Vector3(mx, -0.65, -1.62)
		cp.add_child(mfd)

	# Dual angled holographic HUD combiner glass frames
	for h_off in [Vector3(0.0, -0.10, -1.78), Vector3(0.0, -0.18, -1.94)]:
		var hg := MeshInstance3D.new()
		var hpm := PlaneMesh.new(); hpm.size = Vector2(0.76, 0.52)
		hg.mesh = hpm; hg.material_override = cockpit_glass_mat
		hg.rotation_degrees.x = 46.0
		hg.position = h_off
		cp.add_child(hg)
	# Twin slender titanium HUD combiner struts
	var strut_m := CylinderMesh.new(); strut_m.top_radius = 0.018; strut_m.bottom_radius = 0.022; strut_m.height = 0.56
	for sx in [-0.40, 0.40]:
		var sm := MeshInstance3D.new(); sm.mesh = strut_m; sm.material_override = cockpit_dark_mat
		sm.rotation_degrees.x = -42.0
		sm.position = Vector3(sx, -0.16, -1.80)
		cp.add_child(sm)

	# Sleek curved windscreen canopy arch (upper half torus!)
	var arch_st := SurfaceTool.new()
	arch_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_segs := 18; var t_segs := 8; var R := 1.24; var r := 0.036
	for i in range(a_segs):
		var a0 := lerpf(-0.15, PI + 0.15, float(i) / a_segs)
		var a1 := lerpf(-0.15, PI + 0.15, float(i + 1) / a_segs)
		for k in range(t_segs):
			var b0 := float(k) / t_segs * TAU
			var b1 := float(k + 1) / t_segs * TAU
			var pts := []
			for pair in [[a0, b0], [a1, b0], [a1, b1], [a0, b1]]:
				var ca := cos(pair[0]); var sa := sin(pair[0])
				var cb := cos(pair[1]); var sb := sin(pair[1])
				var rad := R + r * cb
				pts.append(Vector3(ca * rad * 0.96, sa * rad * 0.86 - 0.18, r * sb - 1.15))
			arch_st.add_vertex(pts[0]); arch_st.add_vertex(pts[1]); arch_st.add_vertex(pts[2])
			arch_st.add_vertex(pts[0]); arch_st.add_vertex(pts[2]); arch_st.add_vertex(pts[3])
	arch_st.generate_normals()
	var arch_mi := MeshInstance3D.new()
	arch_mi.mesh = arch_st.commit(); arch_mi.material_override = cockpit_dark_mat
	cp.add_child(arch_mi)

	# Side canopy sills terminating flush at windscreen arch (z = -1.15) with angled front rail into glare shield
	var sill_m := CylinderMesh.new(); sill_m.top_radius = 0.044; sill_m.bottom_radius = 0.046; sill_m.height = 2.4
	var fsill_m := CylinderMesh.new(); fsill_m.top_radius = 0.036; fsill_m.bottom_radius = 0.044; fsill_m.height = 1.02
	for sx in [-1.18, 1.18]:
		var sl := MeshInstance3D.new(); sl.mesh = sill_m; sl.material_override = cockpit_dark_mat
		sl.rotation_degrees.x = 90.0
		sl.position = Vector3(sx, -0.34, 0.05)
		cp.add_child(sl)
		var fsl := MeshInstance3D.new(); fsl.mesh = fsill_m; fsl.material_override = cockpit_dark_mat
		var p_a := Vector3(sx, -0.34, -1.15)
		var p_b := Vector3(sx * 0.86, -0.78, -2.02)
		fsl.position = (p_a + p_b) * 0.5
		fsl.look_at_from_position(fsl.position, p_b, Vector3.UP)
		fsl.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		cp.add_child(fsl)

	return cp


func get_livery_mat(spec: Dictionary, is_wing: bool = false, wing_side: float = 0.0) -> ShaderMaterial:
	var id: String = String(spec["id"])
	var ckey := "%s_%d_%.0f" % [id, 1 if is_wing else 0, wing_side]
	if livery_mat_cache.has(ckey):
		return livery_mat_cache[ckey]

	var sm := ShaderMaterial.new()
	sm.shader = livery_shader
	var fac: int = 0 if String(spec["faction"]) == "RU" else 1
	var pal: Array = _get_palette(id)

	sm.set_shader_parameter("base_col", pal[0])
	sm.set_shader_parameter("camo_col", pal[1])
	sm.set_shader_parameter("camo_col2", pal[2])
	sm.set_shader_parameter("belly_col", pal[3])
	sm.set_shader_parameter("radome_col", pal[4])
	sm.set_shader_parameter("accent_col", pal[5])
	sm.set_shader_parameter("canopy_col", pal[6])
	sm.set_shader_parameter("camo_type", int(pal[7]))
	sm.set_shader_parameter("faction_id", fac)
	sm.set_shader_parameter("bort_num", _get_bort_number(id))
	sm.set_shader_parameter("paint_metallic", float(pal[8]))
	sm.set_shader_parameter("paint_roughness", float(pal[9]))
	sm.set_shader_parameter("is_wing", 1.0 if is_wing else 0.0)
	sm.set_shader_parameter("wing_side", wing_side)
	sm.set_shader_parameter("panel_albedo", tex_cache.get("aircraft_panel_albedo", null))
	sm.set_shader_parameter("panel_normal", tex_cache.get("aircraft_panel_normal", tex_cache.get("metal_nor_4k", null)))
	sm.set_shader_parameter("panel_rough_wear", tex_cache.get("aircraft_panel_roughness", null))
	sm.set_shader_parameter("ti_albedo", tex_cache.get("titanium_heat_albedo", null))
	sm.set_shader_parameter("ti_normal", tex_cache.get("titanium_heat_normal", null))
	sm.set_shader_parameter("radome_normal", tex_cache.get("radome_composite_normal", null))

	var rig: Dictionary = mesh_rigs.get(String(spec["mesh"]), {})
	var sh: Dictionary = rig.get("shader", {})
	sm.set_shader_parameter("radome_z", float(sh.get("radome_z", -7.1)))
	sm.set_shader_parameter("canopy_z0", float(sh.get("canopy_z0", -6.3)))
	sm.set_shader_parameter("canopy_z1", float(sh.get("canopy_z1", -2.0)))
	sm.set_shader_parameter("canopy_x", float(sh.get("canopy_x", 1.0)))
	sm.set_shader_parameter("canopy_y", float(sh.get("canopy_y", 0.32)))
	sm.set_shader_parameter("exhaust_z", float(sh.get("exhaust_z", 7.4)))
	sm.set_shader_parameter("exhaust_y_max", float(sh.get("exhaust_y_max", 0.25)))
	sm.set_shader_parameter("exhaust_x_max", float(sh.get("exhaust_x_max", 3.05)))
	sm.set_shader_parameter("roundel_x", float(sh.get("roundel_x", 3.85)))
	sm.set_shader_parameter("roundel_z", float(sh.get("roundel_z", 2.75)))

	livery_mat_cache[ckey] = sm
	return sm


func get_canopy_glass_mat(spec: Dictionary) -> ShaderMaterial:
	var id: String = String(spec["id"])
	if canopy_mat_cache.has(id):
		return canopy_mat_cache[id]
	var gm := ShaderMaterial.new()
	gm.shader = canopy_shader
	var pal: Array = _get_palette(id)
	var rig: Dictionary = mesh_rigs.get(String(spec["mesh"]), {})
	var sh: Dictionary = rig.get("shader", {})
	gm.set_shader_parameter("canopy_col", pal[6])
	gm.set_shader_parameter("canopy_z0", float(sh.get("canopy_z0", -6.3)))
	gm.set_shader_parameter("canopy_z1", float(sh.get("canopy_z1", -2.0)))
	gm.set_shader_parameter("canopy_x", float(sh.get("canopy_x", 1.0)))
	gm.set_shader_parameter("canopy_y", float(sh.get("canopy_y", 0.32)))
	canopy_mat_cache[id] = gm
	return gm


func _build_external_cockpit_tub(rig: Dictionary) -> Node3D:
	# Compact, recessed cockpit interior sitting STRICTLY INSIDE [canopy_floor_y, canopy_roof_y - 0.12]
	# Guaranteed NEVER to poke above or outside ANY of the 16 aircraft hulls!
	var tub := Node3D.new()
	var sh: Dictionary = rig.get("shader", {})
	var cz0: float = float(sh.get("canopy_z0", -6.2))
	var cz1: float = float(sh.get("canopy_z1", -2.0))
	var cx: float = float(sh.get("canopy_x", 0.95))
	var cy: float = float(sh.get("canopy_y", 0.32))
	var floor_y: float = float(sh.get("canopy_floor_y", cy - 0.10))
	var roof_y: float = float(sh.get("canopy_roof_y", cy + 0.42))
	var headroom: float = maxf(0.18, roof_y - floor_y)
	var z_mid := lerpf(cz0, cz1, 0.50)
	var clen := maxf(0.8, cz1 - cz0)
	var cw := minf(0.36, cx * 0.40)

	# Narrow recessed dark cockpit tub floor strictly below sill
	var floor_mi := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(cw * 1.05, 0.06, clen * 0.50)
	floor_mi.mesh = fm; floor_mi.material_override = cockpit_dark_mat
	floor_mi.position = Vector3(0.0, floor_y - 0.04, z_mid)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(floor_mi)

	# Compact recessed glare shield + subtle green MFD inside forward windshield
	var dash_h := minf(0.10, headroom * 0.24)
	var dash := MeshInstance3D.new()
	var dm := BoxMesh.new(); dm.size = Vector3(cw * 0.78, dash_h, 0.20)
	dash.mesh = dm; dash.material_override = cockpit_dark_mat
	dash.position = Vector3(0.0, floor_y + dash_h * 0.45, lerpf(cz0, cz1, 0.30))
	dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(dash)

	var mfd := MeshInstance3D.new()
	var mm := PlaneMesh.new(); mm.size = Vector2(cw * 0.50, 0.07)
	mfd.mesh = mm; mfd.material_override = cockpit_glow_mat
	mfd.rotation_degrees.x = 65.0
	mfd.position = Vector3(0.0, floor_y + dash_h * 0.75, lerpf(cz0, cz1, 0.35))
	mfd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(mfd)

	# Only place ejection seat & pilot if dome headroom permits sitting cleanly inside glass!
	if headroom >= 0.30:
		var seat_z := lerpf(cz0, cz1, 0.56)
		var max_top := roof_y - 0.13
		var seat_h := minf(0.28, maxf(0.14, (max_top - floor_y) * 0.78))
		var seat := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(cw * 0.64, seat_h, 0.09)
		seat.mesh = sm; seat.material_override = cockpit_dark_mat
		seat.rotation_degrees.x = -18.0
		seat.position = Vector3(0.0, floor_y + seat_h * 0.45, seat_z + 0.10)
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(seat)

		var hr := minf(0.085, minf(cw * 0.23, (max_top - floor_y) * 0.26))
		var helm_y := minf(max_top - hr, floor_y + seat_h * 0.78)
		var torso := MeshInstance3D.new()
		var tm := CapsuleMesh.new(); tm.radius = cw * 0.24; tm.height = maxf(0.12, seat_h * 0.55)
		torso.mesh = tm; torso.material_override = cockpit_dark_mat
		torso.position = Vector3(0.0, floor_y + seat_h * 0.30, seat_z)
		torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(torso)

		var helm_mat := StandardMaterial3D.new()
		helm_mat.albedo_color = Color(0.80, 0.82, 0.85); helm_mat.roughness = 0.26; helm_mat.metallic = 0.18
		var helm := MeshInstance3D.new()
		var hm := SphereMesh.new(); hm.radius = hr; hm.height = hr * 2.0; hm.radial_segments = 12; hm.rings = 6
		helm.mesh = hm; helm.material_override = helm_mat
		helm.position = Vector3(0.0, helm_y, seat_z - 0.01)
		helm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(helm)

		var vis_mat := StandardMaterial3D.new()
		vis_mat.albedo_color = Color(0.04, 0.06, 0.09); vis_mat.roughness = 0.06; vis_mat.metallic = 0.70
		var vis := MeshInstance3D.new()
		var vm := SphereMesh.new(); vm.radius = hr * 0.84; vm.height = hr * 1.1; vm.radial_segments = 10; vm.rings = 5
		vis.mesh = vm; vis.material_override = vis_mat
		vis.position = Vector3(0.0, helm_y, seat_z - hr * 0.42)
		vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(vis)

	return tub


func _get_bort_number(id: String) -> int:
	match id:
		"su57": return 51
		"su35": return 24
		"su30sm": return 30
		"su27sm": return 27
		"su34": return 34
		"mig31": return 31
		"mig29smt": return 29
		"mig21": return 21
		"mig15": return 15
		"su25": return 25
		"su25t": return 84
		"tu160": return 10
		"f22": return 22
		"f35": return 35
		"f15ex": return 15
		"f15c": return 85
		"fa18e": return 18
		"f16c": return 16
		"f14d": return 14
		"a10c": return 10
		"f117": return 17
		"b1b": return 86
		"sr71": return 71
		"sr72": return 72
		"f4e": return 44
		_: return 77


func _get_palette(id: String) -> Array:
	match id:
		"su57":
			# Real T-50-9 "Shark" digital pixel stealth livery (dark slate dorsal + pale blue-gray perimeter)
			return [Color(0.68, 0.76, 0.84), Color(0.18, 0.28, 0.42), Color(0.84, 0.89, 0.94),
					Color(0.68, 0.78, 0.86), Color(0.20, 0.23, 0.29), Color(0.88, 0.15, 0.13),
					Color(0.58, 0.44, 0.14), 0, 0.24, 0.38]
		"su35":
			# Real VKS RF Su-35S "Баклажан" (Eggplant dark slate-blue dorsal + light sky-blue belly + white radome!)
			return [Color(0.25, 0.31, 0.40), Color(0.18, 0.24, 0.34), Color(0.70, 0.76, 0.84),
					Color(0.60, 0.78, 0.90), Color(0.93, 0.95, 0.97), Color(0.88, 0.14, 0.12),
					Color(0.14, 0.26, 0.38), 6, 0.22, 0.40]
		"su30sm":
			# Real VKS RF Su-30SM dark tactical eggplant-gray + bright sky-blue underside
			return [Color(0.30, 0.37, 0.46), Color(0.20, 0.28, 0.39), Color(0.56, 0.66, 0.78),
					Color(0.56, 0.76, 0.90), Color(0.92, 0.94, 0.97), Color(0.86, 0.16, 0.13),
					Color(0.14, 0.26, 0.38), 1, 0.20, 0.40]
		"su27sm":
			# Classic 3-tone Flanker sky-blue / cobalt / pale-blue air-superiority camo
			return [Color(0.46, 0.66, 0.84), Color(0.22, 0.44, 0.70), Color(0.82, 0.88, 0.94),
					Color(0.64, 0.82, 0.92), Color(0.94, 0.96, 0.98), Color(0.90, 0.14, 0.12),
					Color(0.14, 0.26, 0.38), 1, 0.20, 0.39]
		"su34":
			# Real VKS RF Su-34 "Баклажан" / sea-blue strike livery + pale sky belly + white radome
			return [Color(0.19, 0.32, 0.42), Color(0.13, 0.23, 0.34), Color(0.44, 0.68, 0.76),
					Color(0.54, 0.80, 0.92), Color(0.93, 0.95, 0.97), Color(0.90, 0.16, 0.13),
					Color(0.15, 0.25, 0.35), 6, 0.18, 0.42]
		"mig31":
			return [Color(0.70, 0.74, 0.79), Color(0.46, 0.52, 0.58), Color(0.82, 0.85, 0.89),
					Color(0.76, 0.80, 0.84), Color(0.23, 0.25, 0.29), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.25, 0.35), 2, 0.24, 0.38]
		"mig29smt":
			return [Color(0.62, 0.67, 0.64), Color(0.34, 0.46, 0.38), Color(0.76, 0.80, 0.78),
					Color(0.66, 0.78, 0.88), Color(0.26, 0.29, 0.33), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.25, 0.35), 1, 0.20, 0.42]
		"mig21":
			return [Color(0.42, 0.52, 0.30), Color(0.24, 0.36, 0.20), Color(0.68, 0.60, 0.40),
					Color(0.56, 0.76, 0.88), Color(0.22, 0.42, 0.22), Color(0.90, 0.15, 0.13),
					Color(0.16, 0.26, 0.35), 1, 0.20, 0.44]
		"mig15":
			return [Color(0.84, 0.87, 0.91), Color(0.72, 0.76, 0.82), Color(0.92, 0.94, 0.96),
					Color(0.82, 0.86, 0.90), Color(0.86, 0.14, 0.12), Color(0.90, 0.14, 0.12),
					Color(0.16, 0.26, 0.36), 4, 0.76, 0.20]
		"su25":
			return [Color(0.40, 0.52, 0.26), Color(0.22, 0.34, 0.16), Color(0.58, 0.46, 0.26),
					Color(0.52, 0.74, 0.88), Color(0.26, 0.32, 0.20), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.24, 0.32), 1, 0.15, 0.48]
		"su25t":
			return [Color(0.62, 0.54, 0.34), Color(0.30, 0.42, 0.22), Color(0.46, 0.34, 0.20),
					Color(0.56, 0.76, 0.88), Color(0.24, 0.28, 0.20), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.24, 0.32), 1, 0.15, 0.48]
		"tu160":
			return [Color(0.93, 0.95, 0.97), Color(0.86, 0.89, 0.93), Color(0.96, 0.97, 0.99),
					Color(0.90, 0.93, 0.95), Color(0.74, 0.77, 0.82), Color(0.90, 0.14, 0.14),
					Color(0.16, 0.26, 0.36), 4, 0.18, 0.32]
		"f22":
			return [Color(0.64, 0.68, 0.75), Color(0.42, 0.47, 0.54), Color(0.82, 0.86, 0.90),
					Color(0.74, 0.78, 0.82), Color(0.52, 0.56, 0.62), Color(0.20, 0.44, 0.82),
					Color(0.74, 0.54, 0.14), 2, 0.38, 0.32]
		"f35":
			return [Color(0.46, 0.50, 0.56), Color(0.32, 0.36, 0.43), Color(0.74, 0.78, 0.82),
					Color(0.54, 0.58, 0.64), Color(0.42, 0.46, 0.52), Color(0.90, 0.70, 0.16),
					Color(0.70, 0.52, 0.14), 3, 0.28, 0.36]
		"f15ex":
			return [Color(0.64, 0.69, 0.75), Color(0.42, 0.48, 0.56), Color(0.78, 0.82, 0.86),
					Color(0.74, 0.78, 0.82), Color(0.30, 0.34, 0.40), Color(0.94, 0.74, 0.15),
					Color(0.18, 0.30, 0.42), 2, 0.22, 0.40]
		"f15c":
			return [Color(0.72, 0.76, 0.81), Color(0.50, 0.56, 0.63), Color(0.84, 0.87, 0.90),
					Color(0.78, 0.82, 0.86), Color(0.36, 0.40, 0.46), Color(0.18, 0.46, 0.90),
					Color(0.18, 0.30, 0.42), 2, 0.22, 0.40]
		"fa18e":
			return [Color(0.72, 0.76, 0.80), Color(0.16, 0.18, 0.22), Color(0.86, 0.88, 0.92),
					Color(0.88, 0.90, 0.94), Color(0.60, 0.64, 0.68), Color(0.95, 0.76, 0.14),
					Color(0.18, 0.30, 0.42), 4, 0.20, 0.38]
		"f16c":
			return [Color(0.62, 0.66, 0.72), Color(0.40, 0.45, 0.52), Color(0.78, 0.82, 0.86),
					Color(0.80, 0.83, 0.86), Color(0.26, 0.29, 0.34), Color(0.95, 0.60, 0.14),
					Color(0.68, 0.48, 0.14), 2, 0.22, 0.38]
		"f14d":
			return [Color(0.74, 0.77, 0.81), Color(0.14, 0.16, 0.20), Color(0.90, 0.92, 0.95),
					Color(0.92, 0.94, 0.96), Color(0.84, 0.82, 0.74), Color(0.96, 0.78, 0.14),
					Color(0.16, 0.28, 0.40), 4, 0.20, 0.36]
		"a10c":
			return [Color(0.60, 0.64, 0.62), Color(0.42, 0.47, 0.44), Color(0.74, 0.77, 0.76),
					Color(0.70, 0.74, 0.74), Color(0.32, 0.38, 0.30), Color(0.86, 0.18, 0.14),
					Color(0.16, 0.26, 0.36), 2, 0.15, 0.48]
		"f117":
			return [Color(0.24, 0.27, 0.32), Color(0.17, 0.19, 0.24), Color(0.44, 0.48, 0.54),
					Color(0.22, 0.25, 0.30), Color(0.20, 0.23, 0.28), Color(0.88, 0.16, 0.14),
					Color(0.68, 0.50, 0.14), 3, 0.24, 0.38]
		"b1b":
			return [Color(0.44, 0.48, 0.54), Color(0.31, 0.35, 0.41), Color(0.62, 0.66, 0.70),
					Color(0.54, 0.58, 0.64), Color(0.37, 0.41, 0.45), Color(0.90, 0.18, 0.14),
					Color(0.16, 0.24, 0.32), 2, 0.22, 0.42]
		"sr71":
			return [Color(0.22, 0.26, 0.33), Color(0.16, 0.20, 0.28), Color(0.84, 0.86, 0.90),
					Color(0.20, 0.24, 0.31), Color(0.18, 0.22, 0.30), Color(0.92, 0.15, 0.13),
					Color(0.48, 0.40, 0.18), 5, 0.46, 0.32]
		"sr72":
			return [Color(0.20, 0.26, 0.39), Color(0.15, 0.20, 0.33), Color(0.90, 0.95, 1.00),
					Color(0.18, 0.24, 0.36), Color(0.17, 0.21, 0.31), Color(0.26, 0.86, 1.00),
					Color(0.74, 0.56, 0.16), 5, 0.50, 0.26]
		"f4e":
			return [Color(0.32, 0.44, 0.24), Color(0.46, 0.50, 0.28), Color(0.66, 0.56, 0.36),
					Color(0.78, 0.80, 0.82), Color(0.17, 0.19, 0.23), Color(0.94, 0.78, 0.15),
					Color(0.16, 0.26, 0.36), 1, 0.18, 0.46]
		_:
			return [Color(0.62, 0.68, 0.74), Color(0.40, 0.46, 0.54), Color(0.78, 0.82, 0.86),
					Color(0.74, 0.80, 0.86), Color(0.24, 0.27, 0.32), Color(0.86, 0.16, 0.14),
					Color(0.16, 0.26, 0.36), 2, 0.20, 0.40]


func build_jet_assembly(spec: Dictionary, parent_node: Node3D, with_cockpit: bool = false, with_ab_light: bool = false) -> Dictionary:
	var root := Node3D.new()
	parent_node.add_child(root)

	var mat := get_livery_mat(spec, false, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _get_mesh(String(spec["mesh"]))
	mi.material_override = mat
	mi.scale = Vector3(1.5, 1.5, 1.5)
	mi.set_instance_shader_parameter("damage_level", 0.0)
	root.add_child(mi)

	var rig: Dictionary = mesh_rigs.get(String(spec["mesh"]), {})
	# Separate pure-glass transparent canopy pass + visible 3D cockpit tub/pilot inside!
	var canopy_mi := MeshInstance3D.new()
	canopy_mi.mesh = mi.mesh
	canopy_mi.material_override = get_canopy_glass_mat(spec)
	canopy_mi.scale = Vector3(1.002, 1.002, 1.002)
	canopy_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(canopy_mi)
	mi.add_child(_build_external_cockpit_tub(rig))

	var gnd_y: float = float(rig.get("ground_y", -5.6))
	var ng_arr: Array = rig.get("nose_gear", [0.0, -2.2, -7.8])
	var mg_arr: Array = rig.get("main_gear", [2.4, -2.4, 1.8])
	var ab_arr: Array = rig.get("airbrake", [0.0, 1.5, 1.4])
	var eng_list: Array = rig.get("engines", [[-1.4, -0.6, 14.2, 0.80], [1.4, -0.6, 14.2, 0.80]])
	var tip_arr: Array = rig.get("wingtip", [10.0, -0.3, 4.5])
	var wingtip_local := Vector3(float(tip_arr[0]), float(tip_arr[1]), float(tip_arr[2]))

	# 1. Articulated 12-petal convergent-divergent nozzles + TVC pivot + Mach-diamond afterburner
	var is_hyper: bool = bool(spec.get("is_hypersonic", false))
	var ab_root := Node3D.new()
	root.add_child(ab_root)
	var ab_pivots := []
	var noz_pivots := []
	var noz_petal_groups := []
	var noz_glow_mats := []

	var outer_mat := ab_outer_hyp if is_hyper else ab_outer_std
	var core_mat := ab_core_hyp if is_hyper else ab_core_std

	for ed in eng_list:
		var ex := float(ed[0]); var ey := float(ed[1]); var ez := float(ed[2]); var er := float(ed[3])

		# Outer TVC vectoring pivot flush with calibrated rear nacelle exit (axis-aligned!)
		var npiv := Node3D.new()
		npiv.position = Vector3(ex, ey, ez - 0.45)
		root.add_child(npiv)
		noz_pivots.append(npiv)

		# Properly tapered nozzle: -90 deg X maps +Y (top_radius, wider) forward (-Z) into nacelle,
		# and -Y (bottom_radius, narrower) rearward (+Z) flush with the 12 iris petals!
		var noz_m := CylinderMesh.new()
		noz_m.top_radius = er * 1.04; noz_m.bottom_radius = er * 0.85; noz_m.height = 1.15; noz_m.radial_segments = 24
		var noz_mi := MeshInstance3D.new()
		noz_mi.mesh = noz_m; noz_mi.material_override = noz_metal_mat
		noz_mi.rotation_degrees.x = -90.0
		noz_mi.position = Vector3(0.0, 0.0, 0.12)
		npiv.add_child(noz_mi)

		# 12 overlapping articulated turkey-feather iris petals seated flush at er * 0.85!
		var petals := []
		var num_p := 12
		for pi in range(num_p):
			var ang := (float(pi) / float(num_p)) * TAU
			var ppiv := Node3D.new()
			ppiv.position = Vector3(cos(ang) * er * 0.85, sin(ang) * er * 0.85, 0.64)
			ppiv.rotation.z = ang - PI * 0.5
			var pmi := MeshInstance3D.new()
			pmi.mesh = petal_mesh
			pmi.material_override = noz_petal_mat
			pmi.scale = Vector3(er * 0.88, er * 0.88, er * 0.82)
			ppiv.add_child(pmi)
			npiv.add_child(ppiv)
			petals.append(ppiv)
		noz_petal_groups.append(petals)

		# Inner dark metallic exhaust duct liner seated inside the 12 petals (eliminates ANY gap!)
		var liner_m := CylinderMesh.new()
		liner_m.top_radius = er * 0.82; liner_m.bottom_radius = er * 0.72; liner_m.height = 0.86; liner_m.radial_segments = 20
		liner_m.cap_top = false; liner_m.cap_bottom = false
		var liner_mi := MeshInstance3D.new()
		liner_mi.mesh = liner_m; liner_mi.material_override = noz_ring_mat
		liner_mi.rotation_degrees.x = -90.0
		liner_mi.position = Vector3(0.0, 0.0, 0.90)
		npiv.add_child(liner_mi)

		# Inner turbine flameholder disk centered strictly on nozzle axis (dark metal when off, glows only under power!)
		var glow_mat := StandardMaterial3D.new()
		glow_mat.albedo_color = Color(0.07, 0.08, 0.10)
		glow_mat.metallic = 0.78
		glow_mat.roughness = 0.34
		glow_mat.emission_enabled = true
		glow_mat.emission = Color(0.35, 0.68, 1.0) if is_hyper else Color(1.0, 0.45, 0.08)
		glow_mat.emission_energy_multiplier = 0.0
		noz_glow_mats.append(glow_mat)
		var core_disk := CylinderMesh.new()
		core_disk.top_radius = er * 0.74; core_disk.bottom_radius = er * 0.56; core_disk.height = 0.42; core_disk.radial_segments = 18
		var disk_mi := MeshInstance3D.new()
		disk_mi.mesh = core_disk; disk_mi.material_override = glow_mat
		disk_mi.rotation_degrees.x = -90.0
		disk_mi.position = Vector3(0.0, 0.0, 0.56)
		npiv.add_child(disk_mi)

		# Plume pivot mounted strictly on nozzle centerline inside npiv (-90 deg X puts wide UV.y=0 base at nozzle, sharp tip trailing rearward!)
		var fpiv := Node3D.new()
		fpiv.position = Vector3(0.0, 0.0, 0.72)
		npiv.add_child(fpiv)
		ab_pivots.append(fpiv)

		var fl_len := 10.8 if is_hyper else 8.4
		var cone_o := CylinderMesh.new()
		cone_o.top_radius = er * 0.76; cone_o.bottom_radius = er * 0.05; cone_o.height = fl_len; cone_o.radial_segments = 22
		cone_o.cap_top = false; cone_o.cap_bottom = false
		var mo := MeshInstance3D.new(); mo.mesh = cone_o; mo.material_override = outer_mat
		mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mo.rotation_degrees.x = -90.0; mo.position = Vector3(0.0, 0.0, fl_len * 0.5)
		fpiv.add_child(mo)

		var in_len := 6.6 if is_hyper else 5.2
		var cone_i := CylinderMesh.new()
		cone_i.top_radius = er * 0.48; cone_i.bottom_radius = er * 0.03; cone_i.height = in_len; cone_i.radial_segments = 16
		cone_i.cap_top = false; cone_i.cap_bottom = false
		var mc := MeshInstance3D.new(); mc.mesh = cone_i; mc.material_override = core_mat
		mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mc.rotation_degrees.x = -90.0; mc.position = Vector3(0.0, 0.0, in_len * 0.5)
		fpiv.add_child(mc)

	var ab_light: OmniLight3D = null
	if with_ab_light and eng_list.size() > 0:
		var e0: Array = eng_list[0]
		ab_light = OmniLight3D.new()
		ab_light.position = Vector3(0.0, float(e0[1]), float(e0[2]) + 3.8)
		ab_light.light_color = Color(0.48, 0.76, 1.0) if is_hyper else Color(1.0, 0.58, 0.22)
		ab_light.light_energy = 0.0
		ab_light.omni_range = 24.0
		ab_light.shadow_enabled = false
		root.add_child(ab_light)

	# 2. Variable-sweep real wings (F-14D / F/A-18E / B-1B / Tu-160M)
	var wing_l_pivot: Node3D = null
	var wing_r_pivot: Node3D = null
	var wing_l_mesh: MeshInstance3D = null
	var wing_r_mesh: MeshInstance3D = null
	var sw_kind: String = String(spec.get("swing_wings", ""))
	if sw_kind == "f14" or sw_kind == "f14_fixed":
		var mat_wl := get_livery_mat(spec, true, -1.0)
		var mat_wr := get_livery_mat(spec, true, 1.0)
		# Seated deeply inside the real F-14 / F/A-18E wing-glove box (x=+/-3.75, z=2.55) so ZERO gap at ANY sweep angle!
		wing_l_pivot = Node3D.new(); wing_l_pivot.position = Vector3(-3.75, -0.46, 2.55); root.add_child(wing_l_pivot)
		wing_l_mesh = MeshInstance3D.new(); wing_l_mesh.mesh = _get_mesh("res://assets/models/f14_wing_l.obj")
		wing_l_mesh.material_override = mat_wl; wing_l_mesh.scale = Vector3(1.62, 1.5, 1.5)
		wing_l_mesh.set_instance_shader_parameter("damage_level", 0.0)
		wing_l_pivot.add_child(wing_l_mesh)

		wing_r_pivot = Node3D.new(); wing_r_pivot.position = Vector3(3.75, -0.46, 2.55); root.add_child(wing_r_pivot)
		wing_r_mesh = MeshInstance3D.new(); wing_r_mesh.mesh = _get_mesh("res://assets/models/f14_wing_r.obj")
		wing_r_mesh.material_override = mat_wr; wing_r_mesh.scale = Vector3(1.62, 1.5, 1.5)
		wing_r_mesh.set_instance_shader_parameter("damage_level", 0.0)
		wing_r_pivot.add_child(wing_r_mesh)
		if sw_kind == "f14_fixed":
			wing_l_pivot.rotation_degrees.y = 14.0; wing_r_pivot.rotation_degrees.y = -14.0
	elif sw_kind == "bomber":
		var mat_wl := get_livery_mat(spec, true, -1.0)
		var mat_wr := get_livery_mat(spec, true, 1.0)
		var wp_arr: Array = rig.get("wing_pivot", [1.19, -1.79, 2.07])
		var piv_x := maxf(0.8, float(wp_arr[0]) - 0.18)
		var piv_y := float(wp_arr[1]); var piv_z := float(wp_arr[2])
		wing_l_pivot = Node3D.new(); wing_l_pivot.position = Vector3(-piv_x, piv_y, piv_z); root.add_child(wing_l_pivot)
		wing_l_mesh = MeshInstance3D.new(); wing_l_mesh.mesh = _get_mesh("res://assets/models/b1b_wing_l.obj")
		wing_l_mesh.material_override = mat_wl; wing_l_mesh.scale = Vector3(1.5, 1.5, 1.5)
		wing_l_mesh.set_instance_shader_parameter("damage_level", 0.0)
		wing_l_pivot.add_child(wing_l_mesh)

		wing_r_pivot = Node3D.new(); wing_r_pivot.position = Vector3(piv_x, piv_y, piv_z); root.add_child(wing_r_pivot)
		wing_r_mesh = MeshInstance3D.new(); wing_r_mesh.mesh = _get_mesh("res://assets/models/b1b_wing_r.obj")
		wing_r_mesh.material_override = mat_wr; wing_r_mesh.scale = Vector3(1.5, 1.5, 1.5)
		wing_r_mesh.set_instance_shader_parameter("damage_level", 0.0)
		wing_r_pivot.add_child(wing_r_mesh)

	# 3. Animated Smooth NACA Airfoil Control Surfaces (Ailerons, Flaps, Elevators, Rudders!)
	# Each surface uses per-instance lpos_offset so camouflage & panel lines flow seamlessly across hinges!
	var aileron_l: Node3D = null
	var aileron_r: Node3D = null
	var flap_l: Node3D = null
	var flap_r: Node3D = null
	var ail_data = rig.get("aileron", null)
	if ail_data is Array and ail_data.size() >= 5:
		var ax := float(ail_data[0]); var ay := float(ail_data[1]); var az := float(ail_data[2])
		var aspan := float(ail_data[3]); var ach := float(ail_data[4]) * 0.78
		var amesh := _get_airfoil_mesh(aspan, ach, 0.11, 0.80)
		var az_t := az - ach * 0.25
		aileron_l = Node3D.new(); aileron_l.position = Vector3(-ax, ay, az_t); root.add_child(aileron_l)
		var ml := MeshInstance3D.new(); ml.mesh = amesh; ml.material_override = mat
		ml.set_instance_shader_parameter("lpos_offset", Vector3(-ax, ay, az_t) / 1.5)
		ml.set_instance_shader_parameter("damage_level", 0.0); aileron_l.add_child(ml)
		aileron_r = Node3D.new(); aileron_r.position = Vector3(ax, ay, az_t); root.add_child(aileron_r)
		var mr := MeshInstance3D.new(); mr.mesh = amesh; mr.material_override = mat
		mr.set_instance_shader_parameter("lpos_offset", Vector3(ax, ay, az_t) / 1.5)
		mr.set_instance_shader_parameter("damage_level", 0.0); aileron_r.add_child(mr)

	var flp_data = rig.get("flap", null)
	if flp_data is Array and flp_data.size() >= 5:
		var fx := float(flp_data[0]); var fy := float(flp_data[1]); var fz := float(flp_data[2])
		var fspan := float(flp_data[3]); var fch := float(flp_data[4]) * 0.80
		var fmesh := _get_airfoil_mesh(fspan, fch, 0.12, 0.86)
		var fz_t := fz - fch * 0.25
		flap_l = Node3D.new(); flap_l.position = Vector3(-fx, fy, fz_t); root.add_child(flap_l)
		var flm := MeshInstance3D.new(); flm.mesh = fmesh; flm.material_override = mat
		flm.set_instance_shader_parameter("lpos_offset", Vector3(-fx, fy, fz_t) / 1.5)
		flm.set_instance_shader_parameter("damage_level", 0.0); flap_l.add_child(flm)
		flap_r = Node3D.new(); flap_r.position = Vector3(fx, fy, fz_t); root.add_child(flap_r)
		var frm := MeshInstance3D.new(); frm.mesh = fmesh; frm.material_override = mat
		frm.set_instance_shader_parameter("lpos_offset", Vector3(fx, fy, fz_t) / 1.5)
		frm.set_instance_shader_parameter("damage_level", 0.0); flap_r.add_child(frm)

	var elevator_l: Node3D = null
	var elevator_r: Node3D = null
	var elv_data = rig.get("elevator", null)
	if elv_data is Array and elv_data.size() >= 5:
		var ex := float(elv_data[0]); var ey := float(elv_data[1]); var ez := float(elv_data[2])
		var espan := float(elv_data[3]); var ech := float(elv_data[4]) * 0.78
		var emesh := _get_airfoil_mesh(espan, ech, 0.11, 0.74)
		var ez_t := ez - ech * 0.28
		elevator_l = Node3D.new(); elevator_l.position = Vector3(-ex, ey, ez_t); root.add_child(elevator_l)
		var elm := MeshInstance3D.new(); elm.mesh = emesh; elm.material_override = mat
		elm.set_instance_shader_parameter("lpos_offset", Vector3(-ex, ey, ez_t) / 1.5)
		elm.set_instance_shader_parameter("damage_level", 0.0); elevator_l.add_child(elm)
		elevator_r = Node3D.new(); elevator_r.position = Vector3(ex, ey, ez_t); root.add_child(elevator_r)
		var erm := MeshInstance3D.new(); erm.mesh = emesh; erm.material_override = mat
		erm.set_instance_shader_parameter("lpos_offset", Vector3(ex, ey, ez_t) / 1.5)
		erm.set_instance_shader_parameter("damage_level", 0.0); elevator_r.add_child(erm)

	var rudders := []
	var rud_data = rig.get("rudder", null)
	if rud_data is Dictionary:
		var is_twin := bool(rud_data.get("twin", false))
		var rx := float(rud_data.get("x", 0.0))
		var ry := float(rud_data.get("y", 2.0))
		var rz := float(rud_data.get("z", 12.5))
		var rh := float(rud_data.get("h", 1.8)) * 0.88
		var rch := float(rud_data.get("chord", 1.05)) * 0.68
		var cant := float(rud_data.get("cant_deg", 0.0))
		var rmesh := _get_airfoil_mesh(rh, rch, 0.095, 0.70)
		var rz_t := rz - rch * 0.36
		var sides := [-1.0, 1.0] if is_twin else [0.0]
		for s in sides:
			var holder := Node3D.new()
			var hpos := Vector3(rx * s, ry, rz_t)
			holder.position = hpos
			holder.rotation_degrees.z = -cant * s if is_twin else 0.0
			root.add_child(holder)
			var rpiv := Node3D.new()
			holder.add_child(rpiv)
			var rmi := MeshInstance3D.new()
			rmi.mesh = rmesh; rmi.material_override = mat
			rmi.rotation_degrees.z = 90.0
			rmi.set_instance_shader_parameter("lpos_offset", hpos / 1.5)
			rmi.set_instance_shader_parameter("damage_level", 0.0)
			rpiv.add_child(rmi)
			rudders.append(rpiv)

	# 4. Sculpted 3-strut retractable landing gear (oleo strut + chrome piston + torque link + hub + tire)
	var gear_root := Node3D.new()
	gear_root.visible = false
	root.add_child(gear_root)
	var gear_pivots := []
	var gear_defs := [
		[0.0, float(ng_arr[1]), float(ng_arr[2]), 0.56, 0.20, "nose"],
		[-float(mg_arr[0]), float(mg_arr[1]), float(mg_arr[2]), 0.76, 0.24, "left"],
		[float(mg_arr[0]), float(mg_arr[1]), float(mg_arr[2]), 0.76, 0.24, "right"]
	]
	for gd in gear_defs:
		var gx: float = gd[0]; var bay_y: float = gd[1]; var gz: float = gd[2]
		var wr: float = gd[3]; var sr: float = gd[4]; var gkind: String = gd[5]
		var top_y := bay_y + 0.08
		var strut_len := maxf(1.20, top_y - (gnd_y + wr))
		var piv := Node3D.new()
		piv.position = Vector3(gx, top_y, gz)
		gear_root.add_child(piv)

		# Upper painted oleo housing
		var up_len := strut_len * 0.62
		var st_m := CylinderMesh.new(); st_m.top_radius = sr * 1.1; st_m.bottom_radius = sr * 0.92; st_m.height = up_len; st_m.radial_segments = 14
		var sm := MeshInstance3D.new(); sm.mesh = st_m; sm.material_override = gear_metal_mat
		sm.position = Vector3(0.0, -up_len * 0.5, 0.0)
		piv.add_child(sm)

		# Lower chrome shock piston
		var lo_len := strut_len * 0.42
		var ch_m := CylinderMesh.new(); ch_m.top_radius = sr * 0.66; ch_m.bottom_radius = sr * 0.64; ch_m.height = lo_len; ch_m.radial_segments = 12
		var cm := MeshInstance3D.new(); cm.mesh = ch_m; cm.material_override = gear_chrome_mat
		cm.position = Vector3(0.0, -up_len - lo_len * 0.45, 0.0)
		piv.add_child(cm)

		# Compact diagonal drag brace strut tucked neatly between bay and upper oleo
		var br_m := CylinderMesh.new(); br_m.top_radius = sr * 0.34; br_m.bottom_radius = sr * 0.34; br_m.height = strut_len * 0.46; br_m.radial_segments = 8
		var bm := MeshInstance3D.new(); bm.mesh = br_m; bm.material_override = gear_metal_mat
		bm.rotation_degrees.x = 32.0 if gkind == "nose" else -28.0
		bm.position = Vector3(0.0, -up_len * 0.42, 0.34 if gkind == "nose" else -0.32)
		piv.add_child(bm)

		# Rounded tire (torus profile!) + metallic wheel rim hub
		var t_tor := TorusMesh.new()
		t_tor.inner_radius = wr * 0.44; t_tor.outer_radius = wr; t_tor.rings = 20; t_tor.ring_segments = 10
		var tm := MeshInstance3D.new(); tm.mesh = t_tor; tm.material_override = tire_mat
		tm.rotation_degrees.z = 90.0
		tm.scale = Vector3(1.0, 0.92 if gkind == "nose" else 1.15, 1.0)
		tm.position = Vector3(0.0, -strut_len, 0.0)
		piv.add_child(tm)

		var hub_m := CylinderMesh.new(); hub_m.top_radius = wr * 0.48; hub_m.bottom_radius = wr * 0.48; hub_m.height = wr * 0.55; hub_m.radial_segments = 14
		var hm := MeshInstance3D.new(); hm.mesh = hub_m; hm.material_override = gear_metal_mat
		hm.rotation_degrees.z = 90.0
		hm.position = Vector3(0.0, -strut_len, 0.0)
		piv.add_child(hm)

		gear_pivots.append({"node": piv, "kind": gkind})

	# 5. Sculpted hemispherical braking parachute + shroud lines
	var chute_root := Node3D.new()
	chute_root.visible = false
	root.add_child(chute_root)
	var canopy_m := MeshInstance3D.new()
	canopy_m.mesh = chute_canopy_mesh; canopy_m.material_override = chute_mat
	canopy_m.position = Vector3(0.0, 1.3, 27.5)
	chute_root.add_child(canopy_m)
	var rope_mesh := CylinderMesh.new(); rope_mesh.top_radius = 0.06; rope_mesh.bottom_radius = 0.06; rope_mesh.height = 12.6; rope_mesh.radial_segments = 6
	for roff in [Vector3(-1.8, 1.5, 0), Vector3(1.8, 1.5, 0), Vector3(0, 2.7, 0), Vector3(0, -0.4, 0)]:
		var rm := MeshInstance3D.new(); rm.mesh = rope_mesh; rm.material_override = rope_mat
		rm.position = Vector3(roff.x * 0.45, 0.7 + roff.y * 0.3, 20.6)
		rm.look_at_from_position(rm.position, Vector3(0.0, 0.2, 14.2), Vector3.UP)
		rm.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		chute_root.add_child(rm)

	# 6. Smooth beveled airfoil dorsal airbrake + red interior + hydraulic actuator
	var airbrake_pivot := Node3D.new()
	airbrake_pivot.position = Vector3(0.0, float(ab_arr[1]) - 0.12, float(ab_arr[2]))
	airbrake_pivot.visible = false
	root.add_child(airbrake_pivot)
	var ab_panel := MeshInstance3D.new()
	ab_panel.mesh = _get_airfoil_mesh(2.4, 3.6, 0.14, 0.82)
	ab_panel.material_override = mat
	ab_panel.set_instance_shader_parameter("lpos_offset", airbrake_pivot.position / 1.5)
	ab_panel.set_instance_shader_parameter("damage_level", 0.0)
	airbrake_pivot.add_child(ab_panel)
	var ab_inner := MeshInstance3D.new()
	ab_inner.mesh = _get_airfoil_mesh(2.05, 3.1, 0.10, 0.82)
	ab_inner.material_override = airbrake_inner_mat
	ab_inner.position = Vector3(0.0, -0.06, 0.22)
	airbrake_pivot.add_child(ab_inner)
	var ab_piston := MeshInstance3D.new()
	var ab_pcyl := CylinderMesh.new(); ab_pcyl.top_radius = 0.10; ab_pcyl.bottom_radius = 0.10; ab_pcyl.height = 2.0; ab_pcyl.radial_segments = 10
	ab_piston.mesh = ab_pcyl; ab_piston.material_override = gear_chrome_mat
	ab_piston.rotation_degrees.x = -36.0; ab_piston.position = Vector3(0.0, -0.72, 1.9)
	airbrake_pivot.add_child(ab_piston)

	# 7. Multi-Station Symmetric Underwing Hardpoints (real 3D ordnance with twin-rack counts!)
	var stations := _build_ordnance_stations(spec, rig, root)

	# 8. Optional 3D cockpit interior (for player jet)
	var cockpit_node: Node3D = null
	if with_cockpit:
		cockpit_node = _build_cockpit_interior(rig)
		root.add_child(cockpit_node)

	return {
		"root": root,
		"model": mi,
		"wing_l_mesh": wing_l_mesh,
		"wing_r_mesh": wing_r_mesh,
		"ab": ab_root,
		"ab_pivots": ab_pivots,
		"noz_pivots": noz_pivots,
		"noz_petal_groups": noz_petal_groups,
		"noz_glow_mats": noz_glow_mats,
		"ab_light": ab_light,
		"gear": gear_root,
		"gear_pivots": gear_pivots,
		"gear_ground_y": gnd_y,
		"chute": chute_root,
		"airbrake": airbrake_pivot,
		"wing_l": wing_l_pivot,
		"wing_r": wing_r_pivot,
		"aileron_l": aileron_l,
		"aileron_r": aileron_r,
		"flap_l": flap_l,
		"flap_r": flap_r,
		"elevator_l": elevator_l,
		"elevator_r": elevator_r,
		"rudders": rudders,
		"stations": stations,
		"cockpit": cockpit_node,
		"wingtip_local": wingtip_local,
	}


func _build_ordnance_stations(spec: Dictionary, rig: Dictionary, root: Node3D) -> Array:
	var stations := []
	var is_internal := bool(spec.get("internal_bay", false))
	var am_spec: Array = spec["ammo"] # [ir, arh, kab, fab]
	var slot_keys := ["ir", "arh", "kab", "fab"]
	var rig_stations: Array = rig.get("stations", [])

	var pylon_mesh: Mesh = _get_mesh("res://assets/models/pylon.obj")
	var wmeshes := {
		"ir": _get_mesh("res://assets/models/msl_ir.obj"),
		"arh": _get_mesh("res://assets/models/msl_arh.obj"),
		"kab": _get_mesh("res://assets/models/bomb_kab.obj"),
		"fab": _get_mesh("res://assets/models/bomb_fab.obj"),
	}
	var wmats := {
		"ir": msl_ir_mat,
		"arh": msl_arh_mat,
		"kab": bomb_kab_mat,
		"fab": bomb_fab_mat,
	}
	var wscales := {
		"ir": Vector3(1.12, 1.12, 1.12),
		"arh": Vector3(1.14, 1.14, 1.14),
		"kab": Vector3(1.06, 1.06, 1.06),
		"fab": Vector3(1.08, 1.08, 1.08),
	}

	for si in range(4):
		var skey: String = slot_keys[si]
		var total_cnt: int = int(am_spec[si])
		if total_cnt <= 0:
			continue

		# Gather symmetric L/R station points for this weapon slot
		var pts := []
		for rs in rig_stations:
			if String(rs["slot"]) == skey:
				pts.append(rs)
		if pts.is_empty():
			var fallback_pts: Array = rig.get(skey, [[-4.0, -1.5, 3.0], [4.0, -1.5, 3.0]])
			for fp in fallback_pts:
				pts.append({"slot": skey, "pt": fp, "side": -1 if float(fp[0]) < 0.0 else 1})

		var num_st := mini(pts.size(), total_cnt)
		# Keep symmetric pair count if even
		if num_st % 2 == 1 and num_st > 1 and total_cnt >= num_st + 1 and pts.size() >= num_st + 1:
			num_st += 1
		var per_st_counts := []
		per_st_counts.resize(num_st)
		per_st_counts.fill(0)
		for k in range(total_cnt):
			per_st_counts[k % num_st] += 1

		for idx in range(num_st):
			var rs: Dictionary = pts[idx]
			var pt: Array = rs["pt"]
			var lpos := Vector3(float(pt[0]), float(pt[1]) + 0.30, float(pt[2]))
			var side_i: int = int(rs.get("side", -1 if lpos.x < 0.0 else 1))
			var cnt: int = int(per_st_counts[idx])
			var wn1: MeshInstance3D = null
			var wn2: MeshInstance3D = null

			if not is_internal:
				var py := MeshInstance3D.new()
				py.mesh = pylon_mesh; py.material_override = pylon_mat
				py.scale = Vector3(0.84, 0.92, 0.84)
				py.position = lpos
				root.add_child(py)

				if cnt >= 2:
					# Realistic twin TER/LAU ejector rack carrying 2 visible weapons side-by-side!
					wn1 = MeshInstance3D.new()
					wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
					wn1.scale = wscales[skey] * 0.92
					wn1.position = Vector3(-0.34, -0.44, 0.0)
					py.add_child(wn1)
					wn2 = MeshInstance3D.new()
					wn2.mesh = wmeshes[skey]; wn2.material_override = wmats[skey]
					wn2.scale = wscales[skey] * 0.92
					wn2.position = Vector3(0.34, -0.44, 0.0)
					py.add_child(wn2)
				else:
					wn1 = MeshInstance3D.new()
					wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
					wn1.scale = wscales[skey]
					wn1.position = Vector3(0.0, -0.42, 0.0)
					py.add_child(wn1)

			stations.append({
				"slot": skey,
				"side": side_i,
				"arm_x": lpos.x,
				"local_pos": lpos + Vector3(0.0, -0.55, 0.0),
				"node": wn1,
				"node_rack2": wn2,
				"count": cnt,
				"max_count": cnt,
			})
	return stations


static func exp_smooth(cur: float, tgt: float, rate: float, dt: float) -> float:
	return lerpf(cur, tgt, 1.0 - exp(-rate * dt))


func sync_jet_visuals(j: AircraftSpecs.Jet, dt: float, is_cockpit_cam: bool = false) -> void:
	if j.root == null or not is_instance_valid(j.root):
		return
	j.root.position = j.pos
	j.root.basis = j.rot

	# Toggle 3D cockpit interior frame cleanly in Cockpit cam mode
	if j.cockpit_node != null:
		j.cockpit_node.visible = is_cockpit_cam and j.is_player and j.state != "dead"
	if j.model_node != null:
		j.model_node.visible = not is_cockpit_cam or not j.is_player

	# Engine exhaust plumes, TVC vectoring & 12-petal iris dilation
	var eng_on := j.throttle > 0.16 and j.state != "servicing" and j.state != "dying" and j.sub_engine > 0.08
	var ab_flicker := 1.0 if j.sub_engine > 0.55 else (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.032))
	var is_tvc := bool(j.spec.get("tvc", false))
	var tvc_pitch_deg := 0.0
	var tvc_yaw_deg := 0.0
	if is_tvc and j.state == "flying":
		var cobra_boost := 1.35 if j.cobra_phase == 1 else (0.85 if j.cobra_phase == 2 else 1.0)
		tvc_pitch_deg = clampf(-j.ctrl_elv_anim * 18.0 * cobra_boost, -22.0, 22.0)
		tvc_yaw_deg = clampf(j.ctrl_rud_anim * 10.0, -12.0, 12.0)

	for npiv in j.noz_pivots:
		var np: Node3D = npiv
		np.rotation_degrees.x = exp_smooth(np.rotation_degrees.x, tvc_pitch_deg, 12.0, dt)
		np.rotation_degrees.y = exp_smooth(np.rotation_degrees.y, tvc_yaw_deg, 12.0, dt)

	# Iris petals dilate wide on afterburner, narrow at low throttle
	var petal_ang := lerpf(-13.0, 10.0, clampf((j.throttle - 0.15) / 1.0, 0.0, 1.0)) if eng_on else -14.0
	for pgrp in j.noz_petal_groups:
		for pp in pgrp:
			var ppn: Node3D = pp
			ppn.rotation_degrees.x = exp_smooth(ppn.rotation_degrees.x, petal_ang, 8.0, dt)

	var fl_len := (0.20 + j.throttle * 0.54 + (0.86 if j.afterburner else 0.0)) * ab_flicker * randf_range(0.93, 1.07)
	var fl_rad := (1.14 if j.afterburner else 0.74) * randf_range(0.96, 1.04)
	for fpiv in j.ab_pivots:
		var fp: Node3D = fpiv
		fp.visible = eng_on and (not is_cockpit_cam or not j.is_player)
		if fp.visible:
			fp.scale = Vector3(fl_rad, fl_rad, fl_len)

	var glow_e := (7.8 if j.afterburner else (2.4 if eng_on else 0.0)) * ab_flicker
	for gm in j.noz_glow_mats:
		(gm as StandardMaterial3D).emission_energy_multiplier = glow_e

	if j.ab_light != null:
		var tgt_le := (5.5 if j.afterburner else (1.4 if eng_on else 0.0)) * ab_flicker
		j.ab_light.light_energy = exp_smooth(j.ab_light.light_energy, tgt_le, 10.0, dt)

	# Smoothly animated aerodynamic control surfaces (ailerons, elevators, rudders, auto-flaps!)
	var tgt_ail := clampf(j.in_roll, -1.0, 1.0)
	var tgt_elv := clampf(j.in_pitch, -1.0, 1.0)
	if j.cobra_phase == 1:
		tgt_elv = 1.45
	elif j.cobra_phase == 2:
		tgt_elv = 0.85
	elif j.cobra_phase == 3:
		tgt_elv = -1.10
	var tgt_rud := clampf(j.in_yaw, -1.0, 1.0)
	var low_spd_f := clampf((float(j.spec["min_spd"]) * 1.25 - j.speed) / 90.0, 0.0, 1.0)
	var aoa_flp := clampf((absf(j.aoa_rad) - 0.14) / 0.35, 0.0, 0.65)
	var tgt_flp := 1.0 if j.gear_down else maxf(low_spd_f * 0.75, aoa_flp)
	if j.state == "servicing":
		tgt_flp = 1.0; tgt_ail = 0.0; tgt_elv = 0.0; tgt_rud = 0.0

	j.ctrl_ail_anim = exp_smooth(j.ctrl_ail_anim, tgt_ail, 14.0, dt)
	j.ctrl_elv_anim = exp_smooth(j.ctrl_elv_anim, tgt_elv, 14.0, dt)
	j.ctrl_rud_anim = exp_smooth(j.ctrl_rud_anim, tgt_rud, 12.0, dt)
	j.ctrl_flp_anim = exp_smooth(j.ctrl_flp_anim, tgt_flp, 5.5, dt)

	if j.aileron_l != null:
		j.aileron_l.rotation_degrees.x = j.ctrl_ail_anim * 24.0
	if j.aileron_r != null:
		j.aileron_r.rotation_degrees.x = -j.ctrl_ail_anim * 24.0
	if j.flap_l != null:
		j.flap_l.rotation_degrees.x = j.ctrl_flp_anim * 30.0
	if j.flap_r != null:
		j.flap_r.rotation_degrees.x = j.ctrl_flp_anim * 30.0
	if j.elevator_l != null:
		j.elevator_l.rotation_degrees.x = -j.ctrl_elv_anim * 26.0 + j.ctrl_ail_anim * 7.0
	if j.elevator_r != null:
		j.elevator_r.rotation_degrees.x = -j.ctrl_elv_anim * 26.0 - j.ctrl_ail_anim * 7.0
	for r in j.rudders:
		(r as Node3D).rotation_degrees.y = j.ctrl_rud_anim * 24.0

	# Retractable 3-strut landing gear
	var tgt_gear := 1.0 if j.gear_down else 0.0
	j.gear_anim = exp_smooth(j.gear_anim, tgt_gear, 4.2, dt)
	j.gear_node.visible = j.gear_anim > 0.025 and (not is_cockpit_cam or not j.is_player)
	if j.gear_node.visible:
		var retract_t := 1.0 - j.gear_anim
		for gp in j.gear_pivots:
			var pn: Node3D = gp["node"]
			var gk: String = gp["kind"]
			if gk == "nose":
				pn.rotation_degrees = Vector3(-88.0 * retract_t, 0.0, 0.0)
			elif gk == "left":
				pn.rotation_degrees = Vector3(0.0, 0.0, 88.0 * retract_t)
			else:
				pn.rotation_degrees = Vector3(0.0, 0.0, -88.0 * retract_t)
			pn.scale = Vector3.ONE * clampf(j.gear_anim * 1.15, 0.14, 1.0)

	# Braking parachute with lively aerodynamic flutter
	j.chute_node.visible = (j.state == "servicing" and j.chute_deployed and j.speed > 16.0)
	if j.chute_node.visible:
		var tm := Time.get_ticks_msec() * 0.012
		j.chute_node.rotation_degrees = Vector3(sin(tm) * 3.5, cos(tm * 1.3) * 4.5, sin(tm * 0.8) * 6.0)

	# Dorsal beveled airbrake
	var ab_open := j.airbrake or (j.state == "servicing" and j.speed > 12.0) or j.cobra_phase == 2
	j.airbrake_anim = exp_smooth(j.airbrake_anim, 1.0 if ab_open else 0.0, 10.5, dt)
	if j.airbrake_node != null:
		j.airbrake_node.visible = j.airbrake_anim > 0.02 and (not is_cockpit_cam or not j.is_player)
		j.airbrake_node.rotation_degrees.x = lerpf(0.0, -56.0, j.airbrake_anim)

	# Variable-sweep wings (F-14D, Tu-160M, B-1B)
	var sw_kind: String = String(j.spec.get("swing_wings", ""))
	if j.wing_l_node != null and j.wing_r_node != null and sw_kind != "" and sw_kind != "f14_fixed":
		var tgt_sw: float
		if j.wing_sweep_mode == 1:
			tgt_sw = 1.0
		elif j.wing_sweep_mode == 2:
			tgt_sw = 0.0
		else:
			tgt_sw = clampf((j.speed - float(j.spec["min_spd"])) / maxf(1.0, float(j.spec["max_spd"]) - float(j.spec["min_spd"])), 0.0, 1.0)
			if j.gear_down or j.state == "runway" or j.state == "servicing":
				tgt_sw = 0.0
		j.wing_sweep_anim = exp_smooth(j.wing_sweep_anim, tgt_sw, 3.4, dt)
		var ang_deg := lerpf(-32.0, 6.0, j.wing_sweep_anim) if sw_kind == "bomber" else lerpf(4.0, 28.0, j.wing_sweep_anim)
		j.wing_l_node.rotation_degrees.y = ang_deg
		j.wing_r_node.rotation_degrees.y = -ang_deg

	j.sync_station_visuals()
