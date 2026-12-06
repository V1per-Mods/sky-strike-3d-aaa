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

const CockpitBuilderScript = preload("res://scripts/cockpit_builder.gd")

var livery_shader: Shader
var ab_shader: Shader
var canopy_shader: Shader
var mesh_cache: Dictionary = {}
var mesh_rigs: Dictionary = {}
var tex_cache: Dictionary = {}
var livery_mat_cache: Dictionary = {}
var canopy_mat_cache: Dictionary = {}
var airfoil_cache: Dictionary = {}
var geom_cache: Dictionary = {}

# Shared PBR materials (allocated once — zero per-jet GC leaks!)
var noz_metal_mat: StandardMaterial3D
var noz_petal_mat: StandardMaterial3D
var noz_ring_mat: StandardMaterial3D
var noz_ceramic_mat: StandardMaterial3D
var noz_bronze_mat: StandardMaterial3D
var f22_shroud_mat: StandardMaterial3D
var f22_paddle_mat: StandardMaterial3D
var eng_fan_mat: StandardMaterial3D
var ab_outer_std: ShaderMaterial
var ab_core_std: ShaderMaterial
var ab_outer_hyp: ShaderMaterial
var ab_core_hyp: ShaderMaterial
var pylon_mat: StandardMaterial3D
var gear_metal_mat: StandardMaterial3D
var gear_strut_ru_mat: StandardMaterial3D
var gear_strut_us_mat: StandardMaterial3D
var gear_hub_ru_mat: StandardMaterial3D
var gear_hub_us_mat: StandardMaterial3D
var gear_chrome_mat: StandardMaterial3D
var gear_dark_mat: StandardMaterial3D
var gear_brake_mat: StandardMaterial3D
var gear_bay_mat: StandardMaterial3D
var gear_chromate_mat: StandardMaterial3D
var gear_door_red_mat: StandardMaterial3D
var gear_light_mat: StandardMaterial3D
var tire_mat: StandardMaterial3D
var gear_tire_torus: TorusMesh
var gear_tread_torus: TorusMesh
var airbrake_inner_mat: StandardMaterial3D
var chute_mat: StandardMaterial3D
var rope_mat: StandardMaterial3D
var cockpit_dark_mat: StandardMaterial3D
var cockpit_glass_mat: StandardMaterial3D
var cockpit_glow_mat: StandardMaterial3D

var msl_ir_mat: Material
var msl_arh_mat: Material
var msl_sam_mat: Material
var bomb_kab_mat: Material
var bomb_fab_mat: Material

var petal_mesh: ArrayMesh
var chute_canopy_mesh: ArrayMesh
# Shared unit meshes for 3D jet engines (reused across every jet — minimal VRAM!)
var eng_unit_cyl: CylinderMesh
var eng_unit_open_cyl: CylinderMesh
var eng_unit_taper_shroud: CylinderMesh
var eng_unit_taper_noz: CylinderMesh
var eng_unit_sphere: SphereMesh
var eng_unit_cone: CylinderMesh
var eng_unit_torus: TorusMesh
var eng_unit_thin_torus: TorusMesh
var eng_unit_box: BoxMesh
var eng_unit_plume: CylinderMesh
var f22_squircle_shroud: ArrayMesh
var f22_squircle_duct: ArrayMesh
var f22_cheek_mesh: ArrayMesh
var f22_paddle_mesh: ArrayMesh


func setup(p_livery_sh: Shader, p_ab_sh: Shader, p_mesh_cache: Dictionary, p_rigs: Dictionary, p_tex_cache: Dictionary) -> void:
	livery_shader = p_livery_sh
	ab_shader = p_ab_sh
	canopy_shader = load("res://shaders/canopy_glass.gdshader")
	mesh_cache = p_mesh_cache
	mesh_rigs = p_rigs
	tex_cache = p_tex_cache
	_init_shared_materials()
	_init_shared_engine_meshes()
	petal_mesh = _build_nozzle_petal_mesh()
	chute_canopy_mesh = _build_drogue_chute_mesh()


func _init_shared_engine_meshes() -> void:
	eng_unit_cyl = CylinderMesh.new()
	eng_unit_cyl.top_radius = 1.0; eng_unit_cyl.bottom_radius = 1.0; eng_unit_cyl.height = 1.0; eng_unit_cyl.radial_segments = 24
	eng_unit_open_cyl = CylinderMesh.new()
	eng_unit_open_cyl.top_radius = 1.0; eng_unit_open_cyl.bottom_radius = 0.88; eng_unit_open_cyl.height = 1.0; eng_unit_open_cyl.radial_segments = 24
	eng_unit_open_cyl.cap_top = false; eng_unit_open_cyl.cap_bottom = false
	eng_unit_taper_shroud = CylinderMesh.new()
	eng_unit_taper_shroud.top_radius = 1.02; eng_unit_taper_shroud.bottom_radius = 0.99; eng_unit_taper_shroud.height = 1.0; eng_unit_taper_shroud.radial_segments = 28
	eng_unit_taper_noz = CylinderMesh.new()
	eng_unit_taper_noz.top_radius = 1.05; eng_unit_taper_noz.bottom_radius = 0.88; eng_unit_taper_noz.height = 1.0; eng_unit_taper_noz.radial_segments = 28
	eng_unit_taper_noz.cap_top = false; eng_unit_taper_noz.cap_bottom = false
	eng_unit_sphere = SphereMesh.new()
	eng_unit_sphere.radius = 1.0; eng_unit_sphere.height = 2.0; eng_unit_sphere.radial_segments = 22; eng_unit_sphere.rings = 10
	eng_unit_cone = CylinderMesh.new()
	eng_unit_cone.top_radius = 0.36; eng_unit_cone.bottom_radius = 0.03; eng_unit_cone.height = 1.0; eng_unit_cone.radial_segments = 18
	eng_unit_torus = TorusMesh.new()
	eng_unit_torus.inner_radius = 0.89; eng_unit_torus.outer_radius = 1.04; eng_unit_torus.rings = 26; eng_unit_torus.ring_segments = 8
	eng_unit_thin_torus = TorusMesh.new()
	eng_unit_thin_torus.inner_radius = 0.88; eng_unit_thin_torus.outer_radius = 1.00; eng_unit_thin_torus.rings = 22; eng_unit_thin_torus.ring_segments = 7
	eng_unit_box = BoxMesh.new()
	eng_unit_box.size = Vector3.ONE
	eng_unit_plume = CylinderMesh.new()
	eng_unit_plume.top_radius = 1.0; eng_unit_plume.bottom_radius = 0.04; eng_unit_plume.height = 1.0; eng_unit_plume.radial_segments = 22
	eng_unit_plume.cap_top = false; eng_unit_plume.cap_bottom = false
	# Shared unit aviation tire profile (reused by every wheel across all 12 aircraft!)
	gear_tire_torus = TorusMesh.new()
	gear_tire_torus.inner_radius = 0.44; gear_tire_torus.outer_radius = 1.0; gear_tire_torus.rings = 24; gear_tire_torus.ring_segments = 12
	gear_tread_torus = TorusMesh.new()
	gear_tread_torus.inner_radius = 0.96; gear_tread_torus.outer_radius = 1.015; gear_tread_torus.rings = 24; gear_tread_torus.ring_segments = 6
	# Smooth thin chamfered-corner squircle 2D stealth nozzle meshes for F-22A F119-PW-100!
	f22_squircle_shroud = _build_squircle_tube_mesh(0.46, 36, 0.96, 0.88, true, false)
	f22_squircle_duct = _build_squircle_tube_mesh(0.44, 32, 0.94, 0.86, true, false)
	f22_cheek_mesh = _build_squircle_tube_mesh(0.58, 20, 0.72, 0.82, true, true)
	f22_paddle_mesh = _build_beveled_paddle_mesh()


func _build_squircle_tube_mesh(exp_p: float, segs: int, rear_sx: float, rear_sy: float, cap_front: bool, cap_rear: bool) -> ArrayMesh:
	# Rounded-corner smooth rectangular superellipse tube along Z in [-0.5, +0.5], width/height in [-0.5, +0.5]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings_z := [-0.50, -0.18, 0.18, 0.44, 0.50]
	var ring_sx := [1.02, 1.00, lerpf(1.0, rear_sx, 0.55), rear_sx, rear_sx * 0.96]
	var ring_sy := [1.04, 1.00, lerpf(1.0, rear_sy, 0.55), rear_sy, rear_sy * 0.94]
	var profile: Array[Vector2] = []
	var pnorm: Array[Vector2] = []
	for i in range(segs):
		var a := (float(i) / float(segs)) * TAU
		var ca := cos(a); var sa := sin(a)
		var px := signf(ca) * pow(absf(ca), exp_p) * 0.5
		var py := signf(sa) * pow(absf(sa), exp_p) * 0.5
		profile.append(Vector2(px, py))
	for i in range(segs):
		var p_prev := profile[(i - 1 + segs) % segs]
		var p_next := profile[(i + 1) % segs]
		var tang := (p_next - p_prev).normalized()
		pnorm.append(Vector2(tang.y, -tang.x).normalized())
	for ri in range(rings_z.size() - 1):
		var z0 := float(rings_z[ri]); var z1 := float(rings_z[ri + 1])
		var sx0 := float(ring_sx[ri]); var sx1 := float(ring_sx[ri + 1])
		var sy0 := float(ring_sy[ri]); var sy1 := float(ring_sy[ri + 1])
		var v0_uv := z0 + 0.5; var v1_uv := z1 + 0.5
		for i in range(segs):
			var j := (i + 1) % segs
			var pi := profile[i]; var pj := profile[j]
			var ni := pnorm[i]; var nj := pnorm[j]
			var a0 := Vector3(pi.x * sx0, pi.y * sy0, z0)
			var b0 := Vector3(pj.x * sx0, pj.y * sy0, z0)
			var a1 := Vector3(pi.x * sx1, pi.y * sy1, z1)
			var b1 := Vector3(pj.x * sx1, pj.y * sy1, z1)
			var na := Vector3(ni.x / maxf(0.2, sx0), ni.y / maxf(0.2, sy0), 0.08).normalized()
			var nb := Vector3(nj.x / maxf(0.2, sx0), nj.y / maxf(0.2, sy0), 0.08).normalized()
			var ui := float(i) / float(segs); var uj := float(i + 1) / float(segs)
			st.set_normal(na); st.set_uv(Vector2(ui, v0_uv)); st.add_vertex(a0)
			st.set_normal(nb); st.set_uv(Vector2(uj, v0_uv)); st.add_vertex(b0)
			st.set_normal(na); st.set_uv(Vector2(ui, v1_uv)); st.add_vertex(a1)
			st.set_normal(nb); st.set_uv(Vector2(uj, v0_uv)); st.add_vertex(b0)
			st.set_normal(nb); st.set_uv(Vector2(uj, v1_uv)); st.add_vertex(b1)
			st.set_normal(na); st.set_uv(Vector2(ui, v1_uv)); st.add_vertex(a1)
	if cap_front:
		var zf := float(rings_z[0]); var sxf := float(ring_sx[0]); var syf := float(ring_sy[0])
		var cf := Vector3(0.0, 0.0, zf)
		for i in range(segs):
			var j := (i + 1) % segs
			st.set_normal(Vector3(0, 0, -1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cf)
			st.set_normal(Vector3(0, 0, -1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(profile[j].x * sxf, profile[j].y * syf, zf))
			st.set_normal(Vector3(0, 0, -1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(profile[i].x * sxf, profile[i].y * syf, zf))
	if cap_rear:
		var zr := float(rings_z[rings_z.size() - 1]); var sxr := float(ring_sx[ring_sx.size() - 1]); var syr := float(ring_sy[ring_sy.size() - 1])
		var cr := Vector3(0.0, 0.0, zr)
		for i in range(segs):
			var j := (i + 1) % segs
			st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cr)
			st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(profile[i].x * sxr, profile[i].y * syr, zr))
			st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3(profile[j].x * sxr, profile[j].y * syr, zr))
	st.generate_tangents()
	return st.commit()


func _build_beveled_paddle_mesh() -> ArrayMesh:
	# Sleek thin tapered 2D TVC wedge paddle: hinge at z=0 (thick=1.0), razor-beveled stealth exit at z=1 (thick=0.22)!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_vals := [0.0, 0.25, 0.62, 0.88, 1.00]
	var w_vals := [1.00, 0.99, 0.96, 0.92, 0.88]
	var t_top  := [0.55, 0.48, 0.34, 0.16, 0.06]
	var t_bot  := [-0.45, -0.34, -0.22, -0.14, -0.10]
	var segs := 20
	var prof: Array[Vector2] = []
	for i in range(segs):
		var a := (float(i) / float(segs)) * TAU
		var ca := cos(a); var sa := sin(a)
		prof.append(Vector2(signf(ca) * pow(absf(ca), 0.38) * 0.5, signf(sa) * pow(absf(sa), 0.52)))
	var ring_pts: Array = []
	for ri in range(z_vals.size()):
		var pts: Array[Vector3] = []
		var zv := float(z_vals[ri]); var wv := float(w_vals[ri])
		var yt := float(t_top[ri]); var yb := float(t_bot[ri])
		for i in range(segs):
			var px := prof[i].x * wv
			var py := (prof[i].y * yt) if prof[i].y >= 0.0 else (-prof[i].y * yb)
			# Subtle central longitudinal stealth crown smoothness
			var crown := (1.0 - absf(px) * 1.6) * 0.05 * (1.0 - zv * 0.6)
			pts.append(Vector3(px, py + crown, zv))
		ring_pts.append(pts)
	for ri in range(z_vals.size() - 1):
		var r0: Array[Vector3] = ring_pts[ri]
		var r1: Array[Vector3] = ring_pts[ri + 1]
		var v0 := float(z_vals[ri]); var v1 := float(z_vals[ri + 1])
		for i in range(segs):
			var j := (i + 1) % segs
			var ui := float(i) / float(segs); var uj := float(i + 1) / float(segs)
			st.set_smooth_group(0)
			st.set_uv(Vector2(ui, v0)); st.add_vertex(r0[i])
			st.set_uv(Vector2(uj, v0)); st.add_vertex(r0[j])
			st.set_uv(Vector2(ui, v1)); st.add_vertex(r1[i])
			st.set_uv(Vector2(uj, v0)); st.add_vertex(r0[j])
			st.set_uv(Vector2(uj, v1)); st.add_vertex(r1[j])
			st.set_uv(Vector2(ui, v1)); st.add_vertex(r1[i])
	# Close hinge & razor trailing edge cleanly
	var r_last: Array[Vector3] = ring_pts[ring_pts.size() - 1]
	var c_last := Vector3(0.0, -0.02, 1.0)
	for i in range(segs):
		var j := (i + 1) % segs
		st.set_smooth_group(1)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c_last)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(r_last[i])
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(r_last[j])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


# ============================================================================
# EXACT CACHED .OBJ GEOMETRY QUERIES (root local space, scaled x1.5!)
# Used for: 0-float hit/fire snapping, exact torn wing spar caps, & flush non-clipping pylons!
# ============================================================================
func _get_mesh_geom(spec: Dictionary) -> Dictionary:
	var mpath := String(spec.get("mesh", ""))
	if geom_cache.has(mpath):
		return geom_cache[mpath]
	var rig: Dictionary = mesh_rigs.get(mpath, {})
	var sh: Dictionary = rig.get("shader", {})
	var exh_z := float(sh.get("exhaust_z", 7.4)) * 1.5
	var m: Mesh = _get_mesh(mpath)
	var tris := PackedVector3Array()
	var x_bins: Dictionary = {} # int(floor(x)) -> Array[int] (triangle start indices in tris)
	var all_verts := PackedVector3Array()
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)

	var append_mesh_tris := func(mesh_obj: Mesh, offset: Vector3, sc_f: float) -> void:
		if mesh_obj == null:
			return
		for si in range(mesh_obj.get_surface_count()):
			var arr := mesh_obj.surface_get_arrays(si)
			if arr.is_empty():
				continue
			var va: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if va.is_empty():
				continue
			var ia: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var n_tris := (ia.size() / 3) if not ia.is_empty() else (va.size() / 3)
			for ti in range(n_tris):
				var v0: Vector3 = (va[ia[ti * 3]] if not ia.is_empty() else va[ti * 3]) * sc_f + offset
				var v1: Vector3 = (va[ia[ti * 3 + 1]] if not ia.is_empty() else va[ti * 3 + 1]) * sc_f + offset
				var v2: Vector3 = (va[ia[ti * 3 + 2]] if not ia.is_empty() else va[ti * 3 + 2]) * sc_f + offset
				var base_i := tris.size()
				tris.append(v0); tris.append(v1); tris.append(v2)
				all_verts.append(v0)
				for vv in [v0, v1, v2]:
					var vp: Vector3 = vv
					if vp.x < mn.x: mn.x = vp.x
					if vp.y < mn.y: mn.y = vp.y
					if vp.z < mn.z: mn.z = vp.z
					if vp.x > mx.x: mx.x = vp.x
					if vp.y > mx.y: mx.y = vp.y
					if vp.z > mx.z: mx.z = vp.z
				var bx0 := int(floor(minf(v0.x, minf(v1.x, v2.x))))
				var bx1 := int(floor(maxf(v0.x, maxf(v1.x, v2.x))))
				for bx in range(bx0, bx1 + 1):
					if not x_bins.has(bx):
						x_bins[bx] = [base_i]
					else:
						(x_bins[bx] as Array).append(base_i)

	append_mesh_tris.call(m, Vector3.ZERO, 1.5)
	if String(spec.get("swing_wings", "")) == "f14":
		var wp_a: Array = rig.get("wing_pivot", [2.6, 0.25, 0.9])
		var wp_x := absf(float(wp_a[0])); var wp_y := float(wp_a[1]); var wp_z := float(wp_a[2])
		append_mesh_tris.call(_get_mesh("res://assets/models/f14_wing_l.obj"), Vector3(-wp_x, wp_y, wp_z), 1.5)
		append_mesh_tris.call(_get_mesh("res://assets/models/f14_wing_r.obj"), Vector3( wp_x, wp_y, wp_z), 1.5)

	# Build deterministic ~520-vertex skin point cloud covering full silhouette for O(1) damage snapping!
	var surf_pts := PackedVector3Array()
	var n_all := all_verts.size()
	if n_all > 0:
		var stride := maxi(1, n_all / 520)
		for i in range(0, n_all, stride):
			surf_pts.append(all_verts[i])
	var data := {
		"tris": tris,
		"x_bins": x_bins,
		"surf_pts": surf_pts,
		"all_verts": all_verts,
		"min": mn,
		"max": mx,
		"exhaust_z": exh_z,
	}
	geom_cache[mpath] = data
	return data


func snap_hit_to_surface(spec: Dictionary, local_raw: Vector3) -> Vector3:
	var g := _get_mesh_geom(spec)
	var pts: PackedVector3Array = g["surf_pts"]
	if pts.is_empty():
		return local_raw
	var dist_origin := local_raw.length()
	var best_p := pts[0]
	var best_sc := 1e18
	if dist_origin > 13.5:
		# Proximity missile detonation (e.g. 25..42 m out in open air!): find REAL airframe vertex on the blast-facing side!
		var bdir := local_raw / dist_origin
		var anchor := bdir * 12.0
		for i in range(pts.size()):
			var p := pts[i]
			var along := p.dot(bdir)
			var perp_sq := (p - bdir * along).length_squared()
			var sc := (p - anchor).length_squared() + perp_sq * 0.35 - along * 2.2
			if sc < best_sc:
				best_sc = sc
				best_p = p
	else:
		for i in range(pts.size()):
			var p := pts[i]
			var d2 := (p - local_raw).length_squared()
			if d2 < best_sc:
				best_sc = d2
				best_p = p
	return best_p


func get_wing_slice(spec: Dictionary, signed_x: float) -> Dictionary:
	var g := _get_mesh_geom(spec)
	var verts: PackedVector3Array = g["all_verts"]
	var exh_z := float(g["exhaust_z"])
	var z_lim := exh_z - 1.85
	var min_y := 1e9; var max_y := -1e9
	var min_z := 1e9; var max_z := -1e9
	var found := 0
	for band in [0.55, 1.15, 2.0]:
		min_y = 1e9; max_y = -1e9; min_z = 1e9; max_z = -1e9; found = 0
		for i in range(verts.size()):
			var v := verts[i]
			if absf(v.x - signed_x) <= float(band) and v.z < z_lim and v.y < 2.2:
				if v.y < min_y: min_y = v.y
				if v.y > max_y: max_y = v.y
				if v.z < min_z: min_z = v.z
				if v.z > max_z: max_z = v.z
				found += 1
		if found >= 6:
			break
	if found < 2:
		return {"ok": false}
	return {
		"ok": true,
		"y_mid": (min_y + max_y) * 0.5,
		"thick": clampf(max_y - min_y, 0.22, 0.88),
		"z_mid": (min_z + max_z) * 0.5,
		"chord": clampf(max_z - min_z, 1.35, 5.20),
		"z_min": min_z,
		"z_max": max_z,
	}


func get_tail_slice(spec: Dictionary, cut_z: float) -> Dictionary:
	var g := _get_mesh_geom(spec)
	var verts: PackedVector3Array = g["all_verts"]
	var min_x := 1e9; var max_x := -1e9
	var min_y := 1e9; var max_y := -1e9
	var found := 0
	for i in range(verts.size()):
		var v := verts[i]
		if v.z >= cut_z - 1.2 and v.z <= cut_z + 1.8 and v.y > 0.35 and absf(v.x) < 4.5:
			if v.x < min_x: min_x = v.x
			if v.x > max_x: max_x = v.x
			if v.y < min_y: min_y = v.y
			if v.y > max_y: max_y = v.y
			found += 1
	if found < 3:
		return {"ok": false}
	return {"ok": true, "pos": Vector3((min_x + max_x) * 0.5, lerpf(min_y, max_y, 0.35), cut_z), "h": clampf(max_y - min_y, 1.2, 4.2)}


func get_engine_fire_pos(spec: Dictionary, side: int) -> Vector3:
	var rig: Dictionary = mesh_rigs.get(String(spec.get("mesh", "")), {})
	var eng_list: Array = rig.get("engines", [])
	if eng_list.is_empty():
		return snap_hit_to_surface(spec, Vector3(float(side) * 1.4, -0.2, 8.8))
	var pick: Array = eng_list[0]
	for ed_raw in eng_list:
		var ed: Array = ed_raw
		if (side < 0 and float(ed[0]) < float(pick[0])) or (side > 0 and float(ed[0]) > float(pick[0])):
			pick = ed
	return Vector3(float(pick[0]), float(pick[1]), float(pick[2]) - 0.15)


func _tri_y_at_xz(v0: Vector3, v1: Vector3, v2: Vector3, px: float, pz: float) -> float:
	var d00x := v1.x - v0.x; var d00z := v1.z - v0.z
	var d10x := v2.x - v0.x; var d10z := v2.z - v0.z
	var det := d00x * d10z - d10x * d00z
	if absf(det) < 1e-6:
		return 1e9
	var rx := px - v0.x; var rz := pz - v0.z
	var inv := 1.0 / det
	var u := (rx * d10z - d10x * rz) * inv
	var v := (d00x * rz - rx * d00z) * inv
	if u >= -0.02 and v >= -0.02 and (u + v) <= 1.02:
		return v0.y + (v1.y - v0.y) * u + (v2.y - v0.y) * v
	return 1e9


func query_skin_bottom(spec: Dictionary, x_min: float, x_max: float, z_min: float, z_max: float, y_ceil: float = 2.6) -> Dictionary:
	# Exact triangle downward-surface query across an XZ footprint (returns lowest triangle Y & valid chord span!)
	var g := _get_mesh_geom(spec)
	var tris: PackedVector3Array = g["tris"]
	var x_bins: Dictionary = g["x_bins"]
	var bx0 := int(floor(x_min - 0.05))
	var bx1 := int(floor(x_max + 0.05))
	var low_y := 1e9
	var hit_z_min := 1e9
	var hit_z_max := -1e9
	var hits := 0
	var nx := 3
	var nz := 7
	var seen := {}
	for bx in range(bx0, bx1 + 1):
		if not x_bins.has(bx):
			continue
		var pb: Array = x_bins[bx]
		for k in range(pb.size()):
			var ti: int = int(pb[k])
			if seen.has(ti):
				continue
			seen[ti] = true
			var v0 := tris[ti]; var v1 := tris[ti + 1]; var v2 := tris[ti + 2]
			var t_max_x := maxf(v0.x, maxf(v1.x, v2.x))
			var t_min_x := minf(v0.x, minf(v1.x, v2.x))
			if t_max_x < x_min or t_min_x > x_max:
				continue
			var t_max_z := maxf(v0.z, maxf(v1.z, v2.z))
			var t_min_z := minf(v0.z, minf(v1.z, v2.z))
			if t_max_z < z_min or t_min_z > z_max:
				continue
			if minf(v0.y, minf(v1.y, v2.y)) > y_ceil:
				continue
			# Check vertices strictly inside footprint first
			for vv in [v0, v1, v2]:
				var vp: Vector3 = vv
				if vp.x >= x_min and vp.x <= x_max and vp.z >= z_min and vp.z <= z_max and vp.y <= y_ceil:
					if vp.y < low_y: low_y = vp.y
					if vp.z < hit_z_min: hit_z_min = vp.z
					if vp.z > hit_z_max: hit_z_max = vp.z
					hits += 1
			# Sample grid intersections over overlapping region (catches big low-poly wing triangles!)
			var ox0 := maxf(x_min, t_min_x); var ox1 := minf(x_max, t_max_x)
			var oz0 := maxf(z_min, t_min_z); var oz1 := minf(z_max, t_max_z)
			for ix in range(nx):
				var sx := lerpf(ox0, ox1, 0.5 if nx == 1 else float(ix) / float(nx - 1))
				for iz in range(nz):
					var sz := lerpf(oz0, oz1, 0.5 if nz == 1 else float(iz) / float(nz - 1))
					var yy := _tri_y_at_xz(v0, v1, v2, sx, sz)
					if yy < y_ceil:
						if yy < low_y: low_y = yy
						if sz < hit_z_min: hit_z_min = sz
						if sz > hit_z_max: hit_z_max = sz
						hits += 1
	return {"found": hits > 0, "min_y": low_y, "z_min": hit_z_min, "z_max": hit_z_max}


func get_wingtip_edge(spec: Dictionary, side_sign: float, default_pt: Vector3) -> Vector3:
	var g := _get_mesh_geom(spec)
	var verts: PackedVector3Array = g["all_verts"]
	var exh_z := float(g["exhaust_z"])
	var max_ax := 0.0
	for i in range(verts.size()):
		var v := verts[i]
		if v.x * side_sign > max_ax and v.z < exh_z - 1.5 and v.y < 2.2:
			max_ax = v.x * side_sign
	if max_ax < 3.0:
		return default_pt
	var sy := 0.0; var sz := 0.0; var cnt := 0
	for i in range(verts.size()):
		var v := verts[i]
		if v.x * side_sign >= max_ax - 0.55 and v.z < exh_z - 1.5 and v.y < 2.2:
			sy += v.y; sz += v.z; cnt += 1
	if cnt == 0:
		return default_pt
	return Vector3(side_sign * max_ax, sy / float(cnt), sz / float(cnt))


func get_fuselage_half_width(spec: Dictionary, z0_model: float, z1_model: float, y_ref_model: float) -> float:
	var g := _get_mesh_geom(spec)
	var verts: PackedVector3Array = g["all_verts"]
	var z0 := z0_model * 1.5; var z1 := z1_model * 1.5; var yr := y_ref_model * 1.5
	var max_w := 0.0
	for i in range(verts.size()):
		var v := verts[i]
		if v.z >= z0 and v.z <= z1 and absf(v.y - yr) <= 0.55 and absf(v.x) < 2.4:
			if absf(v.x) > max_w:
				max_w = absf(v.x)
	return (max_w / 1.5) if max_w > 0.25 else 0.65


func _get_mesh(path: String) -> Mesh:
	if not mesh_cache.has(path):
		mesh_cache[path] = load(path)
	return mesh_cache[path]


func _init_shared_materials() -> void:
	var mnor: Texture2D = tex_cache.get("metal_nor_4k", null)
	var ti_alb: Texture2D = tex_cache.get("titanium_heat_albedo", null)
	var ti_nor: Texture2D = tex_cache.get("titanium_heat_normal", null)

	noz_metal_mat = StandardMaterial3D.new()
	noz_metal_mat.albedo_color = Color(0.80, 0.75, 0.68) if ti_alb != null else Color(0.32, 0.30, 0.29)
	if ti_alb: noz_metal_mat.albedo_texture = ti_alb
	noz_metal_mat.metallic = 0.94
	noz_metal_mat.roughness = 0.21
	noz_metal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ti_nor:
		noz_metal_mat.normal_enabled = true
		noz_metal_mat.normal_texture = ti_nor
		noz_metal_mat.normal_scale = 0.52
	elif mnor:
		noz_metal_mat.normal_enabled = true
		noz_metal_mat.normal_texture = mnor
		noz_metal_mat.normal_scale = 0.28

	noz_petal_mat = StandardMaterial3D.new()
	noz_petal_mat.albedo_color = Color(0.46, 0.45, 0.50) if ti_alb != null else Color(0.18, 0.19, 0.23)
	if ti_alb: noz_petal_mat.albedo_texture = ti_alb
	noz_petal_mat.metallic = 0.95
	noz_petal_mat.roughness = 0.20
	noz_petal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ti_nor:
		noz_petal_mat.normal_enabled = true
		noz_petal_mat.normal_texture = ti_nor
		noz_petal_mat.normal_scale = 0.48

	noz_ring_mat = StandardMaterial3D.new()
	noz_ring_mat.albedo_color = Color(0.16, 0.17, 0.21)
	noz_ring_mat.metallic = 0.92
	noz_ring_mat.roughness = 0.25
	noz_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	noz_ceramic_mat = StandardMaterial3D.new()
	noz_ceramic_mat.albedo_color = Color(0.042, 0.040, 0.046)
	noz_ceramic_mat.metallic = 0.18
	noz_ceramic_mat.roughness = 0.88
	noz_ceramic_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	noz_bronze_mat = StandardMaterial3D.new()
	noz_bronze_mat.albedo_color = Color(0.60, 0.44, 0.30)
	noz_bronze_mat.metallic = 0.93
	noz_bronze_mat.roughness = 0.23

	# Smooth satin Have-Glass titanium stealth 2D nozzle materials seamlessly matching F-22A fuselage skin!
	f22_shroud_mat = StandardMaterial3D.new()
	f22_shroud_mat.albedo_color = Color(0.56, 0.54, 0.50)
	f22_shroud_mat.metallic = 0.44
	f22_shroud_mat.roughness = 0.32
	f22_shroud_mat.clearcoat_enabled = true
	f22_shroud_mat.clearcoat = 0.18
	f22_shroud_mat.clearcoat_roughness = 0.30
	f22_shroud_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if mnor:
		f22_shroud_mat.normal_enabled = true
		f22_shroud_mat.normal_texture = mnor
		f22_shroud_mat.normal_scale = 0.14

	f22_paddle_mat = StandardMaterial3D.new()
	f22_paddle_mat.albedo_color = Color(0.39, 0.38, 0.36)
	f22_paddle_mat.metallic = 0.68
	f22_paddle_mat.roughness = 0.27
	f22_paddle_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if mnor:
		f22_paddle_mat.normal_enabled = true
		f22_paddle_mat.normal_texture = mnor
		f22_paddle_mat.normal_scale = 0.12

	eng_fan_mat = StandardMaterial3D.new()
	eng_fan_mat.albedo_color = Color(0.44, 0.46, 0.50)
	eng_fan_mat.metallic = 0.94
	eng_fan_mat.roughness = 0.24
	eng_fan_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	ab_outer_std = ShaderMaterial.new()
	ab_outer_std.shader = ab_shader
	ab_outer_std.set_shader_parameter("core_col", Color(0.66, 0.90, 1.0))
	ab_outer_std.set_shader_parameter("outer_col", Color(1.0, 0.44, 0.06))
	ab_outer_std.set_shader_parameter("diamond_col", Color(1.0, 0.94, 0.70))
	ab_outer_std.set_shader_parameter("intensity", 4.0)
	ab_outer_std.set_shader_parameter("diamond_count", 6.0)

	ab_core_std = ShaderMaterial.new()
	ab_core_std.shader = ab_shader
	ab_core_std.set_shader_parameter("core_col", Color(0.96, 0.99, 1.0))
	ab_core_std.set_shader_parameter("outer_col", Color(0.32, 0.72, 1.0))
	ab_core_std.set_shader_parameter("diamond_col", Color(1.0, 0.98, 0.86))
	ab_core_std.set_shader_parameter("intensity", 4.8)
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

	gear_strut_ru_mat = StandardMaterial3D.new()
	gear_strut_ru_mat.albedo_color = Color(0.58, 0.63, 0.68)
	gear_strut_ru_mat.metallic = 0.46
	gear_strut_ru_mat.roughness = 0.36
	if mnor:
		gear_strut_ru_mat.normal_enabled = true; gear_strut_ru_mat.normal_texture = mnor; gear_strut_ru_mat.normal_scale = 0.22

	gear_strut_us_mat = StandardMaterial3D.new()
	gear_strut_us_mat.albedo_color = Color(0.86, 0.87, 0.84)
	gear_strut_us_mat.metallic = 0.22
	gear_strut_us_mat.roughness = 0.30
	if mnor:
		gear_strut_us_mat.normal_enabled = true; gear_strut_us_mat.normal_texture = mnor; gear_strut_us_mat.normal_scale = 0.16

	# Iconic authentic VKS RF matte green alloy wheel hubs vs USAF satin white rims!
	gear_hub_ru_mat = StandardMaterial3D.new()
	gear_hub_ru_mat.albedo_color = Color(0.20, 0.33, 0.21)
	gear_hub_ru_mat.metallic = 0.32
	gear_hub_ru_mat.roughness = 0.48

	gear_hub_us_mat = StandardMaterial3D.new()
	gear_hub_us_mat.albedo_color = Color(0.84, 0.85, 0.81)
	gear_hub_us_mat.metallic = 0.34
	gear_hub_us_mat.roughness = 0.34

	gear_chrome_mat = StandardMaterial3D.new()
	gear_chrome_mat.albedo_color = Color(0.95, 0.97, 0.99)
	gear_chrome_mat.metallic = 0.98
	gear_chrome_mat.roughness = 0.08

	gear_dark_mat = StandardMaterial3D.new()
	gear_dark_mat.albedo_color = Color(0.13, 0.14, 0.16)
	gear_dark_mat.metallic = 0.72
	gear_dark_mat.roughness = 0.44

	gear_brake_mat = StandardMaterial3D.new()
	gear_brake_mat.albedo_color = Color(0.32, 0.33, 0.36)
	gear_brake_mat.metallic = 0.88
	gear_brake_mat.roughness = 0.28

	gear_bay_mat = StandardMaterial3D.new()
	gear_bay_mat.albedo_color = Color(0.08, 0.09, 0.09)
	gear_bay_mat.metallic = 0.25
	gear_bay_mat.roughness = 0.88

	gear_chromate_mat = StandardMaterial3D.new()
	gear_chromate_mat.albedo_color = Color(0.56, 0.59, 0.43)
	gear_chromate_mat.metallic = 0.18
	gear_chromate_mat.roughness = 0.54

	gear_door_red_mat = StandardMaterial3D.new()
	gear_door_red_mat.albedo_color = Color(0.76, 0.12, 0.10)
	gear_door_red_mat.metallic = 0.15
	gear_door_red_mat.roughness = 0.46

	gear_light_mat = StandardMaterial3D.new()
	gear_light_mat.albedo_color = Color(1.0, 0.97, 0.88)
	gear_light_mat.roughness = 0.06
	gear_light_mat.emission_enabled = true
	gear_light_mat.emission = Color(1.0, 0.94, 0.76)
	gear_light_mat.emission_energy_multiplier = 2.8

	tire_mat = StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.095, 0.098, 0.106)
	tire_mat.roughness = 0.92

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

	var ord_sh: Shader = load("res://shaders/missile_weathered.gdshader")
	var mir := ShaderMaterial.new(); mir.shader = ord_sh
	mir.set_shader_parameter("ord_kind", 0)
	mir.set_shader_parameter("body_color", Color(0.88, 0.87, 0.84))
	mir.set_shader_parameter("band1_color", Color(0.90, 0.74, 0.14))
	mir.set_shader_parameter("band2_color", Color(0.48, 0.25, 0.12))
	mir.set_shader_parameter("body_roughness", 0.34)
	mir.set_shader_parameter("body_metallic", 0.26)
	mir.set_shader_parameter("rust_scale", 0.95)
	msl_ir_mat = mir

	var marh := ShaderMaterial.new(); marh.shader = ord_sh
	marh.set_shader_parameter("ord_kind", 1)
	marh.set_shader_parameter("body_color", Color(0.80, 0.81, 0.82))
	marh.set_shader_parameter("nose_color", Color(0.92, 0.91, 0.87))
	marh.set_shader_parameter("band1_color", Color(0.88, 0.72, 0.14))
	marh.set_shader_parameter("band2_color", Color(0.45, 0.22, 0.11))
	marh.set_shader_parameter("body_roughness", 0.35)
	marh.set_shader_parameter("body_metallic", 0.24)
	marh.set_shader_parameter("rust_scale", 1.05)
	msl_arh_mat = marh

	var msam := ShaderMaterial.new(); msam.shader = ord_sh
	msam.set_shader_parameter("ord_kind", 2)
	msam.set_shader_parameter("body_color", Color(0.76, 0.77, 0.72))
	msam.set_shader_parameter("nose_color", Color(0.90, 0.90, 0.86))
	msam.set_shader_parameter("band1_color", Color(0.90, 0.74, 0.14))
	msam.set_shader_parameter("band2_color", Color(0.76, 0.16, 0.13))
	msam.set_shader_parameter("body_roughness", 0.40)
	msam.set_shader_parameter("body_metallic", 0.28)
	msam.set_shader_parameter("rust_scale", 1.15)
	msl_sam_mat = msam

	var mkab := ShaderMaterial.new(); mkab.shader = ord_sh
	mkab.set_shader_parameter("ord_kind", 3)
	mkab.set_shader_parameter("body_color", Color(0.44, 0.49, 0.52))
	mkab.set_shader_parameter("nose_color", Color(0.10, 0.12, 0.15))
	mkab.set_shader_parameter("band1_color", Color(0.88, 0.74, 0.14))
	mkab.set_shader_parameter("band2_color", Color(0.26, 0.30, 0.33))
	mkab.set_shader_parameter("body_roughness", 0.46)
	mkab.set_shader_parameter("body_metallic", 0.42)
	mkab.set_shader_parameter("rust_scale", 1.25)
	bomb_kab_mat = mkab

	var mfab := ShaderMaterial.new(); mfab.shader = ord_sh
	mfab.set_shader_parameter("ord_kind", 4)
	mfab.set_shader_parameter("body_color", Color(0.32, 0.35, 0.25))
	mfab.set_shader_parameter("nose_color", Color(0.24, 0.25, 0.20))
	mfab.set_shader_parameter("band1_color", Color(0.86, 0.72, 0.14))
	mfab.set_shader_parameter("band2_color", Color(0.36, 0.18, 0.08))
	mfab.set_shader_parameter("body_roughness", 0.58)
	mfab.set_shader_parameter("body_metallic", 0.36)
	mfab.set_shader_parameter("rust_scale", 1.45)
	bomb_fab_mat = mfab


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
	# Solid 3D beveled curved titanium exhaust turkey-feather petal with side walls, tip cap & spine rib
	# Hinged at z=0 extending to z=+1.0 (wider overlap for airtight 16-petal iris closure!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w0 := 0.285
	var w1 := 0.215
	var th := 0.056
	var rib := 0.028
	var pL0 := Vector3(-w0, th * 0.72, 0.0); var pM0 := Vector3(0.0, th + rib, 0.0); var pR0 := Vector3(w0, th * 0.72, 0.0)
	var pL1 := Vector3(-w1, 0.008, 1.0); var pM1 := Vector3(0.0, 0.032, 1.02); var pR1 := Vector3(w1, 0.008, 1.0)
	var qL0 := Vector3(-w0, -th * 0.48, 0.0); var qR0 := Vector3(w0, -th * 0.48, 0.0)
	var qL1 := Vector3(-w1, -th * 0.36, 1.0); var qR1 := Vector3(w1, -th * 0.36, 1.0)
	# Outer left & right faceted bevel faces (crisp specular spine ridge!)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(pL0); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(pM0); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(pM1)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(pL0); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(pM1); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(pL1)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(pM0); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(pR0); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(pR1)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(pM0); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(pR1); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(pM1)
	# Inner liner face
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(qL0); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(qR1); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(qR0)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(qL0); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(qL1); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(qR1)
	# Left & right thickness side walls + front/rear solid end caps (100% watertight!)
	st.add_vertex(qL0); st.add_vertex(pL0); st.add_vertex(pL1); st.add_vertex(qL0); st.add_vertex(pL1); st.add_vertex(qL1)
	st.add_vertex(pR0); st.add_vertex(qR0); st.add_vertex(qR1); st.add_vertex(pR0); st.add_vertex(qR1); st.add_vertex(pR1)
	st.add_vertex(pL1); st.add_vertex(pM1); st.add_vertex(qL1); st.add_vertex(pM1); st.add_vertex(qR1); st.add_vertex(qL1)
	st.add_vertex(pM1); st.add_vertex(pR1); st.add_vertex(qR1)
	st.add_vertex(pM0); st.add_vertex(pL0); st.add_vertex(qL0); st.add_vertex(pM0); st.add_vertex(qL0); st.add_vertex(qR0)
	st.add_vertex(pR0); st.add_vertex(pM0); st.add_vertex(qR0)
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


static func build_detailed_pilot_and_seat(faction: String = "RU", ac_id: String = "") -> Dictionary:
	# Authentic 1:1 GPL FlightGear 3D fighter pilot (ZSh-7/HGU-55/HMDS Gen III + KM-34/MBU-20 mask + ribbed hose)
	# seated in real K-36DM (RU) / ACES II (US) ejection seat (1 draw call, falls back to procedural if missing!)
	var real_ps := CockpitBuilderScript.build_pilot_and_seat(faction, ac_id)
	var p_n: Node3D = real_ps.get("pilot", null)
	if p_n != null and p_n.get_child_count() > 0:
		return real_ps
	# Procedural fallback if .res assets unavailable
	var root := Node3D.new()
	root.name = "CockpitPilotSeat"

	var is_ru := (faction == "RU")
	var m_seat := StandardMaterial3D.new()
	m_seat.albedo_color = Color(0.11, 0.12, 0.14); m_seat.roughness = 0.54; m_seat.metallic = 0.38
	var m_pad := StandardMaterial3D.new()
	m_pad.albedo_color = Color(0.20, 0.19, 0.16); m_pad.roughness = 0.90; m_pad.metallic = 0.02
	var m_rail := StandardMaterial3D.new()
	m_rail.albedo_color = Color(0.68, 0.70, 0.73); m_rail.roughness = 0.24; m_rail.metallic = 0.88
	var m_warn := StandardMaterial3D.new()
	m_warn.albedo_color = Color(0.96, 0.76, 0.08); m_warn.roughness = 0.32; m_warn.metallic = 0.06
	# Authentic desert-theater flight suits (RU Syria-desert tan-khaki / US sage-tan Nomex!)
	var m_suit := StandardMaterial3D.new()
	m_suit.albedo_color = Color(0.46, 0.41, 0.31) if is_ru else Color(0.52, 0.47, 0.36)
	m_suit.roughness = 0.86; m_suit.metallic = 0.02
	var m_gsuit := StandardMaterial3D.new()
	m_gsuit.albedo_color = Color(0.32, 0.34, 0.26) if is_ru else Color(0.36, 0.38, 0.29)
	m_gsuit.roughness = 0.82; m_gsuit.metallic = 0.04
	var m_vest := StandardMaterial3D.new()
	m_vest.albedo_color = Color(0.18, 0.20, 0.17); m_vest.roughness = 0.80; m_vest.metallic = 0.05
	var m_strap := StandardMaterial3D.new()
	m_strap.albedo_color = Color(0.74, 0.71, 0.62); m_strap.roughness = 0.76
	var m_glove := StandardMaterial3D.new()
	m_glove.albedo_color = Color(0.14, 0.13, 0.12); m_glove.roughness = 0.62
	var m_patch := StandardMaterial3D.new()
	m_patch.albedo_color = Color(0.76, 0.20, 0.16) if is_ru else Color(0.24, 0.40, 0.64)
	m_patch.roughness = 0.72
	# High-gloss composite ZSh-7 (RU white/ivory) / HGU-55 JHMCS (US matte desert-gray)
	var m_helm := StandardMaterial3D.new()
	m_helm.albedo_color = Color(0.91, 0.90, 0.87) if is_ru else Color(0.46, 0.45, 0.41)
	m_helm.roughness = 0.16 if is_ru else 0.30; m_helm.metallic = 0.10
	m_helm.clearcoat_enabled = true; m_helm.clearcoat = 0.82; m_helm.clearcoat_roughness = 0.07
	var m_helm_trim := StandardMaterial3D.new()
	m_helm_trim.albedo_color = Color(0.12, 0.13, 0.15); m_helm_trim.roughness = 0.48; m_helm_trim.metallic = 0.20
	# Curved mirrored polycarbonate visor (dark smoke-iridium RU / gold-amber US!)
	var m_visor := StandardMaterial3D.new()
	m_visor.albedo_color = Color(0.03, 0.05, 0.08) if is_ru else Color(0.44, 0.30, 0.07)
	m_visor.roughness = 0.02; m_visor.metallic = 0.92
	m_visor.clearcoat_enabled = true; m_visor.clearcoat = 1.0; m_visor.clearcoat_roughness = 0.012
	var m_mask := StandardMaterial3D.new()
	m_mask.albedo_color = Color(0.13, 0.14, 0.15); m_mask.roughness = 0.46; m_mask.metallic = 0.14
	var m_skin := StandardMaterial3D.new()
	m_skin.albedo_color = Color(0.76, 0.59, 0.47); m_skin.roughness = 0.66
	var m_flame := StandardMaterial3D.new()
	m_flame.albedo_color = Color(1.0, 0.90, 0.56); m_flame.emission_enabled = true
	m_flame.emission = Color(1.0, 0.60, 0.16); m_flame.emission_energy_multiplier = 11.0
	m_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var add_sph := func(parent: Node3D, rad: float, sc: Vector3, pos: Vector3, rot_d: Vector3, mat: Material, segs: int = 20, rngs: int = 12) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); var sm := SphereMesh.new()
		sm.radius = rad; sm.height = rad * 2.0; sm.radial_segments = segs; sm.rings = rngs
		mi.mesh = sm; mi.material_override = mat; mi.scale = sc; mi.position = pos; mi.rotation_degrees = rot_d
		parent.add_child(mi); return mi

	var add_cap := func(parent: Node3D, rad: float, h: float, sc: Vector3, pos: Vector3, rot_d: Vector3, mat: Material, segs: int = 18) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new()
		cm.radius = rad; cm.height = maxf(h, rad * 2.02); cm.radial_segments = segs; cm.rings = 6
		mi.mesh = cm; mi.material_override = mat; mi.scale = sc; mi.position = pos; mi.rotation_degrees = rot_d
		parent.add_child(mi); return mi

	var add_cyl := func(parent: Node3D, rt: float, rb: float, h: float, sc: Vector3, pos: Vector3, rot_d: Vector3, mat: Material, segs: int = 16) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
		mi.mesh = cm; mi.material_override = mat; mi.scale = sc; mi.position = pos; mi.rotation_degrees = rot_d
		parent.add_child(mi); return mi

	# === CONTOURED MOLDED EJECTION SEAT (K-36D / ACES II — ZERO SHARP CUBES!) ===
	var seat := Node3D.new(); seat.name = "EjectionSeat"
	root.add_child(seat)
	# Molded bucket pan & sculpted seat cushion
	add_cap.call(seat, 0.21, 0.50, Vector3(1.18, 0.34, 1.05), Vector3(0.0, 0.06, 0.02), Vector3(90.0, 0.0, 0.0), m_seat)
	add_sph.call(seat, 0.20, Vector3(1.06, 0.26, 0.96), Vector3(0.0, 0.13, 0.01), Vector3.ZERO, m_pad)
	# Smooth contoured seat backrest shell + 3 quilted ergonomic lumbar cushions
	add_cap.call(seat, 0.21, 0.80, Vector3(1.12, 1.0, 0.34), Vector3(0.0, 0.49, 0.22), Vector3(-16.0, 0.0, 0.0), m_seat)
	for ci in [0, 1, 2]:
		var cy := 0.28 + float(ci) * 0.19
		var cz := 0.14 + float(ci) * 0.052
		add_cap.call(seat, 0.085, 0.35, Vector3(1.0, 1.0, 0.46), Vector3(0.0, cy, cz), Vector3(-16.0, 0.0, 90.0), m_pad)
	# Rounded contoured thigh side-bolsters, twin cylindrical steel catapult rails & aerodynamic headbox cheeks
	for sx in [-1.0, 1.0]:
		add_cap.call(seat, 0.075, 0.42, Vector3(0.45, 1.65, 1.0), Vector3(sx * 0.245, 0.19, 0.04), Vector3(88.0, 0.0, sx * 8.0), m_seat)
		add_cyl.call(seat, 0.024, 0.026, 1.08, Vector3(1.0, 1.0, 1.15), Vector3(sx * 0.17, 0.56, 0.27), Vector3(-16.0, 0.0, 0.0), m_rail)
		add_cap.call(seat, 0.072, 0.34, Vector3(0.48, 1.0, 1.25), Vector3(sx * 0.205, 0.90, 0.25), Vector3(-15.0, sx * -10.0, sx * 6.0), m_seat)
		# Pitot booms (iconic K-36D / ACES II stabilization sensors on side of headrest)
		add_cyl.call(seat, 0.009, 0.014, 0.24, Vector3.ONE, Vector3(sx * 0.22, 1.02, 0.26), Vector3(45.0, 0.0, 0.0), m_rail, 10)
	# Sculpted rounded parachute pack headrest & padded neck cushion
	add_sph.call(seat, 0.165, Vector3(1.04, 0.94, 0.78), Vector3(0.0, 0.99, 0.30), Vector3(-12.0, 0.0, 0.0), m_seat)
	add_sph.call(seat, 0.115, Vector3(1.06, 0.72, 0.36), Vector3(0.0, 0.95, 0.20), Vector3(-12.0, 0.0, 0.0), m_pad)
	# Iconic rounded yellow-black torus ejection pull-loop between pilot knees!
	var pull := MeshInstance3D.new(); var pt := TorusMesh.new()
	pt.inner_radius = 0.036; pt.outer_radius = 0.054; pt.rings = 18; pt.ring_segments = 10
	pull.mesh = pt; pull.material_override = m_warn; pull.position = Vector3(0.0, 0.19, -0.22); pull.rotation_degrees.x = 24.0
	seat.add_child(pull)
	if is_ru:
		var pull_top := MeshInstance3D.new(); pull_top.mesh = pt; pull_top.material_override = m_warn
		pull_top.scale = Vector3(1.25, 0.85, 0.85); pull_top.position = Vector3(0.0, 1.13, 0.26); pull_top.rotation_degrees.x = 78.0
		seat.add_child(pull_top)

	var rockets := Node3D.new(); rockets.name = "SeatRockets"; rockets.visible = false
	seat.add_child(rockets)
	for rx in [-0.135, 0.135]:
		add_cyl.call(seat, 0.042, 0.064, 0.18, Vector3.ONE, Vector3(rx, -0.05, 0.14), Vector3(8.0, 0.0, 0.0), m_rail, 12)
		add_cyl.call(rockets, 0.095, 0.014, 3.1, Vector3.ONE, Vector3(rx, -1.62, 0.20), Vector3(8.0, 0.0, 0.0), m_flame, 12)

	# === ANATOMICALLY SCULPTED FIGHTER PILOT (SMOOTH CURVES EVERYWHERE!) ===
	var pilot := Node3D.new(); pilot.name = "PilotBody"
	root.add_child(pilot)
	# Pelvis / waist + sculpted athletic ribcage / chest + smooth rounded deltoid shoulders
	add_sph.call(pilot, 0.155, Vector3(1.12, 0.72, 0.90), Vector3(0.0, 0.24, 0.02), Vector3(-8.0, 0.0, 0.0), m_suit)
	add_cap.call(pilot, 0.145, 0.44, Vector3(1.08, 1.0, 0.80), Vector3(0.0, 0.42, 0.04), Vector3(-15.0, 0.0, 0.0), m_suit)
	add_sph.call(pilot, 0.175, Vector3(1.16, 0.92, 0.78), Vector3(0.0, 0.56, 0.05), Vector3(-15.0, 0.0, 0.0), m_suit)
	# Contoured tactical survival vest (rounded chest shell hugging torso!)
	add_sph.call(pilot, 0.176, Vector3(1.08, 1.06, 0.79), Vector3(0.0, 0.50, 0.03), Vector3(-15.0, 0.0, 0.0), m_vest)
	# LPU inflatable life-preserver horseshoe collar around shoulders/neck!
	var lpu := MeshInstance3D.new(); var lt := TorusMesh.new()
	lt.inner_radius = 0.088; lt.outer_radius = 0.132; lt.rings = 22; lt.ring_segments = 12
	lpu.mesh = lt; lpu.material_override = m_gsuit; lpu.scale = Vector3(1.12, 0.68, 1.24)
	lpu.position = Vector3(0.0, 0.68, 0.04); lpu.rotation_degrees.x = 18.0
	pilot.add_child(lpu)

	# Smooth curved shoulder harness straps hugging the chest into the quick-release buckle!
	for sx in [-1.0, 1.0]:
		add_cap.call(pilot, 0.026, 0.34, Vector3(0.95, 1.0, 0.38), Vector3(sx * 0.082, 0.55, -0.095), Vector3(-22.0, sx * 10.0, sx * 10.0), m_strap, 12)
		add_cap.call(pilot, 0.026, 0.18, Vector3(0.95, 1.0, 0.38), Vector3(sx * 0.055, 0.34, -0.105), Vector3(24.0, 0.0, sx * -28.0), m_strap, 12)
		# Rounded deltoid shoulder + unit insignia patch + bicep + elbow + forearm + cuff + sculpted glove & thumb!
		add_sph.call(pilot, 0.082, Vector3(0.96, 1.04, 0.96), Vector3(sx * 0.195, 0.61, 0.04), Vector3.ZERO, m_suit, 16, 10)
		add_sph.call(pilot, 0.032, Vector3(0.28, 1.0, 0.86), Vector3(sx * 0.258, 0.57, 0.03), Vector3.ZERO, m_patch, 12, 8)
		add_cap.call(pilot, 0.068, 0.27, Vector3(0.94, 1.0, 0.96), Vector3(sx * 0.21, 0.50, 0.01), Vector3(24.0, 0.0, sx * 11.0), m_suit)
		add_sph.call(pilot, 0.062, Vector3.ONE, Vector3(sx * 0.215, 0.39, -0.05), Vector3.ZERO, m_suit, 14, 8)
		var hand_x := -0.01 if sx > 0.0 else -0.21
		var fa_mid := Vector3(lerpf(sx * 0.215, hand_x, 0.52), 0.37, -0.16)
		add_cap.call(pilot, 0.052, 0.25, Vector3(0.94, 1.0, 0.92), fa_mid, Vector3(82.0, (36.0 if sx > 0.0 else -2.0), 0.0), m_suit)
		# Flight glove palm + curled fingers + thumb wrapping stick/throttle
		add_sph.call(pilot, 0.044, Vector3(0.88, 0.78, 1.18), Vector3(hand_x, 0.355, -0.27), Vector3(12.0, 0.0, 0.0), m_glove, 14, 10)
		add_cap.call(pilot, 0.018, 0.065, Vector3.ONE, Vector3(hand_x - sx * 0.03, 0.375, -0.255), Vector3(55.0, sx * 25.0, 0.0), m_glove, 10)
		# Sculpted thighs with anti-G-suit leg pads, rounded knees, calves & rounded leather flight boots!
		add_cap.call(pilot, 0.088, 0.38, Vector3(0.96, 1.0, 1.02), Vector3(sx * 0.112, 0.21, -0.14), Vector3(86.0, sx * -4.0, 0.0), m_suit)
		add_cap.call(pilot, 0.091, 0.26, Vector3(0.98, 1.0, 0.90), Vector3(sx * 0.114, 0.22, -0.15), Vector3(86.0, sx * -4.0, 0.0), m_gsuit)
		add_sph.call(pilot, 0.076, Vector3(0.95, 0.95, 1.05), Vector3(sx * 0.118, 0.20, -0.31), Vector3.ZERO, m_gsuit, 14, 10)
		add_cap.call(pilot, 0.068, 0.34, Vector3(0.94, 1.0, 0.98), Vector3(sx * 0.118, 0.05, -0.33), Vector3(10.0, 0.0, 0.0), m_gsuit)
		# Rounded contoured flight boot (ankle + smooth vamp + rounded toe cap — ZERO square boxes!)
		add_cyl.call(pilot, 0.058, 0.054, 0.11, Vector3(0.94, 1.0, 1.08), Vector3(sx * 0.118, -0.07, -0.34), Vector3.ZERO, m_glove, 14)
		add_cap.call(pilot, 0.050, 0.20, Vector3(1.06, 1.0, 0.80), Vector3(sx * 0.118, -0.115, -0.40), Vector3(90.0, 0.0, 0.0), m_glove, 14)

	# Precision round chrome harness quick-release buckle + center boss
	add_cyl.call(pilot, 0.044, 0.046, 0.026, Vector3.ONE, Vector3(0.0, 0.42, -0.125), Vector3(76.0, 0.0, 0.0), m_rail, 18)
	add_cyl.call(pilot, 0.022, 0.022, 0.032, Vector3.ONE, Vector3(0.0, 0.42, -0.130), Vector3(76.0, 0.0, 0.0), m_seat, 14)

	# Smooth anatomical neck + balaclava collar
	add_cap.call(pilot, 0.058, 0.14, Vector3(0.98, 1.0, 1.02), Vector3(0.0, 0.74, 0.04), Vector3(-6.0, 0.0, 0.0), m_skin)
	add_cyl.call(pilot, 0.066, 0.074, 0.048, Vector3.ONE, Vector3(0.0, 0.70, 0.04), Vector3(-6.0, 0.0, 0.0), m_helm_trim, 16)

	# === SCULPTED ZSh-7 / HGU-55 HELMET (SMOOTH AERODYNAMIC SHELL — ZERO SQUARE BROW!) ===
	var head := Node3D.new(); head.position = Vector3(0.0, 0.88, 0.025)
	pilot.add_child(head)
	# Subtle lower face / jawline peeking naturally around mask edge
	add_sph.call(head, 0.098, Vector3(0.84, 1.04, 0.90), Vector3(0.0, -0.028, -0.032), Vector3.ZERO, m_skin, 18, 12)
	# Main glossy spherical-ovoid composite helmet shell
	add_sph.call(head, 0.138, Vector3(0.95, 1.02, 1.09), Vector3(0.0, 0.008, 0.010), Vector3(-4.0, 0.0, 0.0), m_helm, 26, 16)
	# Smooth sculpted curved visor-retraction housing dome (replaces blocky BoxMesh brow!)
	add_sph.call(head, 0.130, Vector3(0.94, 0.56, 0.82), Vector3(0.0, 0.088, -0.048), Vector3(26.0, 0.0, 0.0), m_helm, 24, 12)
	# Sleek curved rubber brow gasket rim + center visor lock slider knob
	add_cap.call(head, 0.014, 0.19, Vector3(1.0, 1.0, 0.85), Vector3(0.0, 0.068, -0.105), Vector3(0.0, 0.0, 90.0), m_helm_trim, 12)
	add_sph.call(head, 0.018, Vector3(0.9, 1.1, 0.7), Vector3(0.0, 0.128, -0.095), Vector3.ZERO, m_helm_trim, 12, 8)
	# Acoustic ear-cup bulges + oxygen mask bayonet receivers + rubber chin edge trim
	for ex in [-1.0, 1.0]:
		add_sph.call(head, 0.052, Vector3(0.54, 1.06, 1.18), Vector3(ex * 0.122, -0.012, 0.008), Vector3.ZERO, m_helm, 16, 10)
		add_cyl.call(head, 0.016, 0.016, 0.026, Vector3.ONE, Vector3(ex * 0.102, -0.056, -0.062), Vector3(0.0, 0.0, 90.0), m_rail, 10)
		# Dark webbing mask strap curving from bayonet to mask snout
		add_cap.call(head, 0.011, 0.095, Vector3(0.65, 1.0, 1.0), Vector3(ex * 0.068, -0.062, -0.096), Vector3(84.0, ex * -42.0, 0.0), m_mask, 10)
	# Wrap-around reflective gold/iridium curved visor lens!
	add_sph.call(head, 0.128, Vector3(0.96, 0.64, 0.90), Vector3(0.0, 0.014, -0.044), Vector3(4.0, 0.0, 0.0), m_visor, 26, 14)
	# Contoured KM-34 / MBU-20/P oxygen mask (rounded silicone cup + tapered snout + exhalation valve!)
	add_sph.call(head, 0.058, Vector3(0.96, 0.92, 0.85), Vector3(0.0, -0.056, -0.096), Vector3.ZERO, m_mask, 18, 12)
	add_cyl.call(head, 0.048, 0.024, 0.088, Vector3(0.92, 1.0, 0.96), Vector3(0.0, -0.072, -0.128), Vector3(-64.0, 0.0, 0.0), m_mask, 16)
	add_cyl.call(head, 0.026, 0.026, 0.018, Vector3.ONE, Vector3(0.0, -0.092, -0.156), Vector3(-64.0, 0.0, 0.0), m_helm_trim, 12)

	# 10-segment ribbed curved corrugated oxygen breathing hose sweeping naturally to chest regulator!
	var hose_p0 := Vector3(0.0, 0.785, -0.132)
	var hose_p1 := Vector3(0.048, 0.68, -0.175)
	var hose_p2 := Vector3(0.082, 0.56, -0.135)
	var hose_p3 := Vector3(0.052, 0.45, -0.115)
	for hi in range(11):
		var t := float(hi) / 10.0
		var omt := 1.0 - t
		var hp := omt*omt*omt*hose_p0 + 3.0*omt*omt*t*hose_p1 + 3.0*omt*t*t*hose_p2 + t*t*t*hose_p3
		var r_ring := 0.0205 if (hi % 2 == 0) else 0.0165
		add_sph.call(pilot, r_ring, Vector3(1.0, 0.88, 1.0), hp, Vector3.ZERO, m_mask, 12, 8)

	return {"root": root, "seat": seat, "pilot": pilot, "rockets": rockets}


static func build_parachute_canopy() -> Node3D:
	# Authentic 16-gore alternating international-orange & white military rescue parachute + 12 shroud lines!
	var root := Node3D.new(); root.name = "RescueParachute"
	var m_orange := StandardMaterial3D.new()
	m_orange.albedo_color = Color(0.92, 0.34, 0.08); m_orange.roughness = 0.82; m_orange.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m_white := StandardMaterial3D.new()
	m_white.albedo_color = Color(0.93, 0.92, 0.88); m_white.roughness = 0.82; m_white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m_line := StandardMaterial3D.new()
	m_line.albedo_color = Color(0.76, 0.74, 0.68); m_line.roughness = 0.85

	var gores := 16; var rings := 5; var rad := 3.8; var canopy_y := 6.6
	for pass_i in [0, 1]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for g in range(gores):
			if (g % 2) != pass_i: continue
			var a0 := (float(g) / gores) * TAU
			var a1 := (float(g + 1) / gores) * TAU
			for r in range(rings):
				var t0 := 0.14 + 0.86 * (float(r) / rings)
				var t1 := 0.14 + 0.86 * (float(r + 1) / rings)
				var p0 := sin(t0 * PI * 0.54) * rad; var y0 := canopy_y + cos(t0 * PI * 0.54) * 2.15
				var p1 := sin(t1 * PI * 0.54) * rad; var y1 := canopy_y + cos(t1 * PI * 0.54) * 2.15
				var v00 := Vector3(cos(a0) * p0, y0, sin(a0) * p0)
				var v10 := Vector3(cos(a1) * p0, y0, sin(a1) * p0)
				var v01 := Vector3(cos(a0) * p1, y1, sin(a0) * p1)
				var v11 := Vector3(cos(a1) * p1, y1, sin(a1) * p1)
				st.add_vertex(v00); st.add_vertex(v10); st.add_vertex(v01)
				st.add_vertex(v10); st.add_vertex(v11); st.add_vertex(v01)
		st.generate_normals()
		var mi := MeshInstance3D.new(); mi.mesh = st.commit()
		mi.material_override = m_orange if pass_i == 0 else m_white
		root.add_child(mi)

	var line_cyl := CylinderMesh.new(); line_cyl.top_radius = 0.014; line_cyl.bottom_radius = 0.014; line_cyl.height = 1.0; line_cyl.radial_segments = 4
	for li in range(12):
		var a := (float(li) / 12.0) * TAU
		var top_p := Vector3(cos(a) * rad * 0.96, canopy_y - 0.12, sin(a) * rad * 0.96)
		var bot_p := Vector3(0.18 if cos(a) >= 0.0 else -0.18, 0.72, 0.0)
		var mid_p := (top_p + bot_p) * 0.5
		var vec := top_p - bot_p
		var lm := MeshInstance3D.new(); lm.mesh = line_cyl; lm.material_override = m_line
		lm.position = mid_p
		var up := vec.normalized()
		var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var bx := up.cross(ref).normalized(); var bz := bx.cross(up).normalized()
		lm.basis = Basis(bx, up * vec.length(), bz)
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lm)
	return root


func _build_external_cockpit_tub(rig: Dictionary, faction: String = "RU", spec: Dictionary = {}) -> Node3D:
	# Watertight recessed 3D cockpit tub (full canopy-cutout floor, side consoles, front/aft bulkheads, 3 MFDs, HUD + pilot!)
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
	var cw := minf(0.42, cx * 0.44)
	var hull_hw := get_fuselage_half_width(spec, cz0 + clen * 0.18, cz1 - clen * 0.18, floor_y) if not spec.is_empty() else cw
	var safe_w := minf(cw * 1.06, hull_hw * 1.08)

	# Contoured recessed opaque floor pan tucked strictly INSIDE the curved canopy sill (ZERO exterior box poking!)
	var floor_mi := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(safe_w, 0.08, clen * 0.56)
	floor_mi.mesh = fm; floor_mi.material_override = cockpit_dark_mat
	floor_mi.position = Vector3(0.0, floor_y - 0.06, z_mid + clen * 0.02)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(floor_mi)

	# Narrower recessed sub-floor backing sealing front/rear tapered tips of the canopy cutout safely inside hull!
	var sub_floor := MeshInstance3D.new()
	var sfm := BoxMesh.new(); sfm.size = Vector3(safe_w * 0.70, 0.07, clen * 0.72)
	sub_floor.mesh = sfm; sub_floor.material_override = cockpit_dark_mat
	sub_floor.position = Vector3(0.0, floor_y - 0.09, z_mid)
	sub_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(sub_floor)

	# Compact inner avionics side consoles + snug rear headrest bulkhead strictly inside cockpit rim
	var wall_h := clampf(headroom * 0.24, 0.05, 0.11)
	var side_m := BoxMesh.new(); side_m.size = Vector3(maxf(0.04, safe_w * 0.12), wall_h, clen * 0.44)
	for sx in [-1.0, 1.0]:
		var sw := MeshInstance3D.new(); sw.mesh = side_m; sw.material_override = cockpit_dark_mat
		sw.position = Vector3(float(sx) * (safe_w * 0.40), floor_y + wall_h * 0.30 - 0.03, z_mid + clen * 0.04)
		sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(sw)
	var aft_bh := MeshInstance3D.new()
	var abm := BoxMesh.new(); abm.size = Vector3(safe_w * 0.72, wall_h * 1.45, 0.10)
	aft_bh.mesh = abm; aft_bh.material_override = cockpit_dark_mat
	aft_bh.position = Vector3(0.0, floor_y + wall_h * 0.45 - 0.02, lerpf(cz0, cz1, 0.74))
	aft_bh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(aft_bh)

	var dash_h := minf(0.11, headroom * 0.25)
	var dash_z := lerpf(cz0, cz1, 0.29)
	var dash := MeshInstance3D.new()
	var dm := BoxMesh.new(); dm.size = Vector3(cw * 0.84, dash_h, 0.22)
	dash.mesh = dm; dash.material_override = cockpit_dark_mat
	dash.position = Vector3(0.0, floor_y + dash_h * 0.45, dash_z)
	dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(dash)

	for mx in [-cw * 0.24, 0.0, cw * 0.24]:
		var mfd := MeshInstance3D.new()
		var mm := PlaneMesh.new(); mm.size = Vector2(cw * 0.19, 0.068)
		mfd.mesh = mm; mfd.material_override = cockpit_glow_mat
		mfd.rotation_degrees.x = 65.0
		mfd.position = Vector3(mx, floor_y + dash_h * 0.72, dash_z + 0.10)
		mfd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tub.add_child(mfd)

	var hud_m := StandardMaterial3D.new()
	hud_m.albedo_color = Color(0.18, 0.98, 0.56, 0.30)
	hud_m.emission_enabled = true; hud_m.emission = Color(0.16, 0.96, 0.52); hud_m.emission_energy_multiplier = 1.6
	hud_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hud_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hud_g := MeshInstance3D.new()
	var hm := PlaneMesh.new(); hm.size = Vector2(cw * 0.30, minf(0.10, headroom * 0.22))
	hud_g.mesh = hm; hud_g.material_override = hud_m
	hud_g.rotation_degrees.x = 46.0
	hud_g.position = Vector3(0.0, floor_y + dash_h + 0.04, dash_z + 0.02)
	hud_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(hud_g)

	if headroom >= 0.28:
		var seat_z := lerpf(cz0, cz1, 0.55)
		var avail_h := maxf(0.18, (roof_y - 0.10) - floor_y)
		var sc := clampf(minf(avail_h / 1.18, cw / 0.52), 0.22, 0.85)
		var built_p := build_detailed_pilot_and_seat(faction, String(spec.get("id", "")))
		var p_root: Node3D = built_p["root"]
		p_root.scale = Vector3(sc, sc, sc)
		p_root.position = Vector3(0.0, floor_y - 0.02, seat_z)
		tub.add_child(p_root)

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
	# Authentic Iranian / Middle-East / Gulf DESERT THEATER tactical camouflages!
	match id:
		"su57":
			# Desert Digital Pixel Stealth (warm dusty sand-gray + dark arid charcoal dorsal!)
			return [Color(0.76, 0.69, 0.58), Color(0.28, 0.26, 0.24), Color(0.86, 0.80, 0.68),
					Color(0.74, 0.72, 0.67), Color(0.24, 0.22, 0.21), Color(0.88, 0.16, 0.13),
					Color(0.64, 0.48, 0.14), 0, 0.22, 0.40]
		"su35":
			# Authentic Desert Flanker Splinter (warm ochre sand + earth brown + pale desert cream!)
			return [Color(0.74, 0.61, 0.42), Color(0.42, 0.31, 0.20), Color(0.86, 0.78, 0.62),
					Color(0.66, 0.78, 0.86), Color(0.92, 0.89, 0.82), Color(0.88, 0.14, 0.12),
					Color(0.14, 0.26, 0.36), 6, 0.18, 0.44]
		"su27sm":
			# Classic Desert/Aggressor Flanker 3-tone (tan sand + terracotta earth + dark olive)
			return [Color(0.70, 0.58, 0.40), Color(0.48, 0.34, 0.21), Color(0.36, 0.39, 0.25),
					Color(0.64, 0.78, 0.88), Color(0.90, 0.88, 0.82), Color(0.90, 0.14, 0.12),
					Color(0.14, 0.26, 0.36), 1, 0.18, 0.44]
		"mig29smt":
			# Middle-East / IRIAF Desert Fulcrum (warm sand-tan + khaki-olive + dusty buff)
			return [Color(0.72, 0.63, 0.48), Color(0.45, 0.41, 0.28), Color(0.82, 0.76, 0.64),
					Color(0.68, 0.78, 0.86), Color(0.32, 0.30, 0.27), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.25, 0.34), 1, 0.18, 0.45]
		"mig21":
			# Classic Middle-East Desert MiG-21bis (golden sand + dark earth brown + olive patches!)
			return [Color(0.74, 0.62, 0.40), Color(0.42, 0.28, 0.16), Color(0.38, 0.44, 0.24),
					Color(0.60, 0.76, 0.86), Color(0.28, 0.38, 0.22), Color(0.90, 0.15, 0.13),
					Color(0.16, 0.26, 0.34), 1, 0.16, 0.48]
		"su25":
			# Syrian / Iranian Desert Frogfoot (3-tone dusty ochre + reddish earth + dark olive!)
			return [Color(0.68, 0.55, 0.35), Color(0.44, 0.30, 0.18), Color(0.32, 0.36, 0.21),
					Color(0.58, 0.74, 0.84), Color(0.32, 0.28, 0.21), Color(0.88, 0.15, 0.13),
					Color(0.15, 0.24, 0.32), 1, 0.14, 0.52]
		"f22":
			# Desert-dusted Have Glass metallic Raptor (warm titanium-sand-gray sheen)
			return [Color(0.68, 0.66, 0.62), Color(0.46, 0.44, 0.40), Color(0.82, 0.79, 0.73),
					Color(0.74, 0.72, 0.68), Color(0.52, 0.50, 0.46), Color(0.24, 0.42, 0.68),
					Color(0.78, 0.58, 0.14), 2, 0.36, 0.34]
		"f35":
			# F-35A Adir / Desert Low-Vis Have Glass V
			return [Color(0.52, 0.50, 0.47), Color(0.36, 0.35, 0.33), Color(0.74, 0.71, 0.66),
					Color(0.58, 0.56, 0.52), Color(0.44, 0.42, 0.39), Color(0.90, 0.70, 0.18),
					Color(0.74, 0.56, 0.14), 3, 0.28, 0.38]
		"f15ex":
			# Gulf / Desert Strike Eagle (sand-tan + light ochre + pale dust gray!)
			return [Color(0.76, 0.68, 0.54), Color(0.52, 0.42, 0.30), Color(0.84, 0.79, 0.69),
					Color(0.76, 0.75, 0.71), Color(0.38, 0.36, 0.33), Color(0.92, 0.72, 0.16),
					Color(0.18, 0.30, 0.40), 1, 0.18, 0.44]
		"f16c":
			# Iconic Desert Sufa / Nellis Aggressor F-16C (sand + brown + pale mint-olive!)
			return [Color(0.78, 0.68, 0.48), Color(0.50, 0.36, 0.22), Color(0.58, 0.64, 0.52),
					Color(0.78, 0.80, 0.80), Color(0.34, 0.33, 0.30), Color(0.94, 0.62, 0.14),
					Color(0.72, 0.52, 0.14), 1, 0.18, 0.42]
		"f14d":
			# Legendary Iranian / Persian Desert "Asia Minor" Tomcat (sand + pale tan + brown!)
			return [Color(0.78, 0.69, 0.52), Color(0.48, 0.36, 0.24), Color(0.64, 0.60, 0.46),
					Color(0.86, 0.85, 0.81), Color(0.84, 0.78, 0.66), Color(0.95, 0.76, 0.16),
					Color(0.16, 0.28, 0.38), 1, 0.18, 0.40]
		"a10c":
			# Authentic Desert Storm "Peanut" A-10C Warthog (sandy tan + warm ochre + khaki!)
			return [Color(0.72, 0.62, 0.44), Color(0.50, 0.40, 0.26), Color(0.82, 0.74, 0.58),
					Color(0.76, 0.70, 0.58), Color(0.38, 0.34, 0.26), Color(0.86, 0.18, 0.14),
					Color(0.16, 0.26, 0.34), 1, 0.14, 0.52]
		_:
			return [Color(0.72, 0.64, 0.50), Color(0.46, 0.38, 0.27), Color(0.82, 0.76, 0.64),
					Color(0.74, 0.74, 0.72), Color(0.30, 0.29, 0.27), Color(0.86, 0.16, 0.14),
					Color(0.16, 0.26, 0.34), 1, 0.18, 0.44]


func build_jet_assembly(spec: Dictionary, parent_node: Node3D, with_cockpit: bool = false, with_ab_light: bool = false) -> Dictionary:
	var root := Node3D.new()
	parent_node.add_child(root)

	var mat := get_livery_mat(spec, false, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _get_mesh(String(spec["mesh"]))
	mi.material_override = mat
	mi.scale = Vector3(1.5, 1.5, 1.5)
	mi.set_instance_shader_parameter("damage_level", 0.0)
	mi.set_instance_shader_parameter("dmg_zones", Vector4.ZERO)
	mi.set_instance_shader_parameter("tear_cuts", Vector4(99.0, 99.0, 99.0, 0.0))
	mi.set_instance_shader_parameter("dmg_hit0", Vector4.ZERO)
	mi.set_instance_shader_parameter("dmg_hit1", Vector4.ZERO)
	mi.set_instance_shader_parameter("dmg_hit2", Vector4.ZERO)
	mi.set_instance_shader_parameter("dmg_hit3", Vector4.ZERO)
	root.add_child(mi)

	var rig: Dictionary = mesh_rigs.get(String(spec["mesh"]), {})
	# Separate pure-glass transparent canopy pass + visible 3D cockpit tub/pilot inside!
	var canopy_mi := MeshInstance3D.new()
	canopy_mi.name = "CanopyGlassMesh"
	canopy_mi.mesh = mi.mesh
	canopy_mi.material_override = get_canopy_glass_mat(spec)
	canopy_mi.scale = Vector3(1.002, 1.002, 1.002)
	canopy_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(canopy_mi)
	var ext_tub := _build_external_cockpit_tub(rig, String(spec.get("faction", "RU")), spec)
	ext_tub.name = "ExtCockpitTub"
	mi.add_child(ext_tub)

	var gnd_y: float = float(rig.get("ground_y", -5.6))
	var ng_arr: Array = rig.get("nose_gear", [0.0, -2.2, -7.8])
	var mg_arr: Array = rig.get("main_gear", [2.4, -2.4, 1.8])
	var ab_arr: Array = rig.get("airbrake", [0.0, 1.5, 1.4])
	var eng_list: Array = rig.get("engines", [[-1.4, -0.6, 14.2, 0.80], [1.4, -0.6, 14.2, 0.80]])
	var tip_arr: Array = rig.get("wingtip", [10.0, -0.3, 4.5])
	var wingtip_local := Vector3(float(tip_arr[0]), float(tip_arr[1]), float(tip_arr[2]))

	# 1. AAA Watertight 3D Jet Engines, Fixed Nacelle Seal Collars, TVC Ball-Joints, Internal Turbines & Afterburner
	var ac_id: String = String(spec.get("id", ""))
	var is_hyper: bool = bool(spec.get("is_hypersonic", false))
	var is_f22: bool = (ac_id == "f22")
	var is_a10: bool = (ac_id == "a10c")
	var is_f35: bool = (ac_id == "f35")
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

		# (A) FIXED NON-VECTORING DEEP WATERTIGHT INTERNAL NACELLE PLUG & FIREWALL SEAL (directly on root!)
		# Extends deep forward inside fuselage/nacelle so ZERO daylight ever shines through engine bays at ANY angle or TVC pitch!
		var core_len := 5.1 if is_a10 else (2.8 if ac_id == "su25" else 3.5)
		var core_plug := MeshInstance3D.new()
		core_plug.mesh = eng_unit_cyl
		core_plug.material_override = noz_ceramic_mat
		core_plug.rotation_degrees.x = -90.0
		if is_f22:
			# Flatten F-22 internal baffle strictly inside sleek 2D stealth nacelle height (no dark domes peeking through dorsal humps!)
			core_plug.scale = Vector3(er * 0.84, core_len, er * 0.34)
			core_plug.position = Vector3(ex, ey, ez - 0.45 - core_len * 0.5)
		elif is_a10:
			# Match A-10C TF34 real +2.3 deg upward-canted nacelle centerline from front fan (y=0.936, z=3.05) to rear exit (y=0.735, z=7.95)
			core_plug.rotation_degrees.x = -90.0 + 2.34
			core_plug.scale = Vector3(er * 0.90, 4.75, er * 0.90)
			core_plug.position = Vector3(ex, 0.835, 5.45)
		else:
			core_plug.scale = Vector3(er * 0.94, core_len, er * 0.94)
			core_plug.position = Vector3(ex, ey, ez - 0.45 - core_len * 0.5)
		root.add_child(core_plug)

		# Fixed outer titanium adapter collar overlapping the .obj rear nacelle lip cleanly
		if is_f22:
			# Sleek, smooth, rounded-corner squircle Have-Glass transition fairing blending organically into F-22A skin!
			var f22_shroud := MeshInstance3D.new()
			f22_shroud.mesh = f22_squircle_shroud
			f22_shroud.material_override = f22_shroud_mat
			f22_shroud.scale = Vector3(er * 2.06, er * 0.96, 1.98)
			f22_shroud.position = Vector3(ex, ey, ez - 1.08)
			root.add_child(f22_shroud)
			# Smooth dark recessed aft sealing lip collar (zero hard boxy step or crescent gap on +-22 deg TVC!)
			var f22_seal := MeshInstance3D.new()
			f22_seal.mesh = f22_squircle_duct
			f22_seal.material_override = f22_paddle_mat
			f22_seal.scale = Vector3(er * 1.92, er * 0.84, 0.72)
			f22_seal.position = Vector3(ex, ey, ez - 0.36)
			root.add_child(f22_seal)
		else:
			var shroud_mi := MeshInstance3D.new()
			shroud_mi.mesh = eng_unit_taper_shroud
			shroud_mi.material_override = noz_metal_mat
			shroud_mi.rotation_degrees.x = -90.0
			shroud_mi.scale = Vector3(er, 0.98, er)
			shroud_mi.position = Vector3(ex, ey, ez - 0.76)
			root.add_child(shroud_mi)

			# Machined rear nacelle rim flange sealing the OBJ-to-nozzle seam
			var rim_mi := MeshInstance3D.new()
			rim_mi.mesh = eng_unit_torus
			rim_mi.material_override = noz_ring_mat
			rim_mi.rotation_degrees.x = 90.0
			rim_mi.scale = Vector3(er * 1.02, er * 0.62, er * 1.02)
			rim_mi.position = Vector3(ex, ey, ez - 0.40)
			root.add_child(rim_mi)

			# Spherical steel TVC ball-joint socket seal (zero crescent gap even at +-22 deg Cobra deflection!)
			var ball_mi := MeshInstance3D.new()
			ball_mi.mesh = eng_unit_sphere
			ball_mi.material_override = noz_ring_mat
			ball_mi.scale = Vector3(er * 1.00, er * 1.00, er * 0.64)
			ball_mi.position = Vector3(ex, ey, ez - 0.46)
			root.add_child(ball_mi)

		# (B) TVC vectoring pivot seated flush inside the sealed socket
		var npiv := Node3D.new()
		npiv.position = Vector3(ex, ey, ez - 0.45)
		root.add_child(npiv)
		noz_pivots.append(npiv)

		# Dynamic glowing turbine/flameholder material (dark gunmetal when off -> cherry -> incandescent amber-white on AB!)
		var glow_mat := StandardMaterial3D.new()
		glow_mat.albedo_color = Color(0.11, 0.09, 0.08)
		glow_mat.metallic = 0.84
		glow_mat.roughness = 0.30
		glow_mat.emission_enabled = true
		glow_mat.emission = Color(0.35, 0.68, 1.0) if is_hyper else Color(1.0, 0.46, 0.09)
		glow_mat.emission_energy_multiplier = 0.0
		noz_glow_mats.append(glow_mat)

		var petals := []
		if is_f22:
			# === PRATT & WHITNEY F119-PW-100 SLEEK THIN SMOOTH 2D STEALTH VECTORING NOZZLE ===
			var rw := er * 1.92
			var rh := er * 0.78
			var rlen := 1.46
			# Deep smooth matte-black ceramic inner squircle duct
			var duct := MeshInstance3D.new()
			duct.mesh = f22_squircle_duct; duct.material_override = noz_ceramic_mat
			duct.scale = Vector3(rw * 0.90, rh * 0.82, 1.44)
			duct.position = Vector3(0.0, 0.0, 0.14)
			npiv.add_child(duct)
			# Left & right thin smooth rounded-profile stealth side fairings (blended to F-22A skin!)
			for sx in [-1.0, 1.0]:
				var cheek := MeshInstance3D.new()
				cheek.mesh = f22_cheek_mesh; cheek.material_override = f22_shroud_mat
				cheek.scale = Vector3(er * 0.145, rh * 0.94, rlen)
				cheek.position = Vector3(float(sx) * (rw * 0.46), 0.0, 0.56)
				npiv.add_child(cheek)
			# Upper & lower thin tapered airfoil-beveled 2D TVC vectoring paddles (smooth continuous normals!)
			for sy_i in range(2):
				var is_top := (sy_i == 0)
				var ppiv := Node3D.new()
				ppiv.position = Vector3(0.0, (rh * 0.42) if is_top else (-rh * 0.42), 0.06)
				if not is_top:
					ppiv.rotation.z = PI
				var p_mi := MeshInstance3D.new()
				p_mi.mesh = f22_paddle_mesh; p_mi.material_override = f22_paddle_mat
				p_mi.scale = Vector3(rw * 0.88, er * 0.105, 1.38)
				ppiv.add_child(p_mi)
				# Subtle sleek thin heat-tinted ceramic inner liner strip at trailing exit
				var plip := MeshInstance3D.new()
				plip.mesh = f22_paddle_mesh; plip.material_override = noz_bronze_mat
				plip.scale = Vector3(rw * 0.82, er * 0.042, 0.34)
				plip.position = Vector3(0.0, -er * 0.022, 1.06)
				ppiv.add_child(plip)
				npiv.add_child(ppiv)
				petals.append(ppiv)
			# Recessed glowing F119 rectangular flameholder core + slim horizontal spray bars + radar blocker vanes
			var fcore := MeshInstance3D.new()
			fcore.mesh = f22_squircle_duct; fcore.material_override = glow_mat
			fcore.scale = Vector3(rw * 0.78, rh * 0.60, 0.14)
			fcore.position = Vector3(0.0, 0.0, 0.72)
			npiv.add_child(fcore)
			for bi in range(-1, 2):
				var sbar := MeshInstance3D.new()
				sbar.mesh = eng_unit_box; sbar.material_override = glow_mat
				sbar.scale = Vector3(rw * 0.74, er * 0.038, 0.06)
				sbar.position = Vector3(0.0, float(bi) * rh * 0.20, 0.86)
				npiv.add_child(sbar)
			for vx in [-0.26, 0.26]:
				var vstr := MeshInstance3D.new()
				vstr.mesh = eng_unit_box; vstr.material_override = noz_ring_mat
				vstr.scale = Vector3(er * 0.048, rh * 0.66, 0.10)
				vstr.position = Vector3(float(vx) * rw, 0.0, 0.84)
				npiv.add_child(vstr)
		elif is_a10:
			# === GE TF34 HIGH-BYPASS SUBSONIC TURBOFAN POD (A-10C WARTHOG) ===
			# Smooth matte gunmetal bypass cowl exit
			var cowl := MeshInstance3D.new()
			cowl.mesh = eng_unit_taper_noz; cowl.material_override = noz_petal_mat
			cowl.rotation_degrees.x = -90.0
			cowl.scale = Vector3(er * 0.98, 1.05, er * 0.98)
			cowl.position = Vector3(0.0, 0.0, 0.18)
			npiv.add_child(cowl)
			# Dark recessed annular bypass cavity + inner core nozzle
			var bypass_in := MeshInstance3D.new()
			bypass_in.mesh = eng_unit_cyl; bypass_in.material_override = noz_ceramic_mat
			bypass_in.rotation_degrees.x = -90.0
			bypass_in.scale = Vector3(er * 0.84, 0.36, er * 0.84)
			bypass_in.position = Vector3(0.0, 0.0, 0.42)
			npiv.add_child(bypass_in)
			var core_noz := MeshInstance3D.new()
			core_noz.mesh = eng_unit_taper_noz; core_noz.material_override = noz_metal_mat
			core_noz.rotation_degrees.x = -90.0
			core_noz.scale = Vector3(er * 0.54, 0.76, er * 0.54)
			core_noz.position = Vector3(0.0, 0.0, 0.56)
			npiv.add_child(core_noz)
			# Central low-pressure turbine exhaust plug cone + warm core glow disk
			var gdisk := MeshInstance3D.new()
			gdisk.mesh = eng_unit_cyl; gdisk.material_override = glow_mat
			gdisk.rotation_degrees.x = -90.0
			gdisk.scale = Vector3(er * 0.44, 0.14, er * 0.44)
			gdisk.position = Vector3(0.0, 0.0, 0.72)
			npiv.add_child(gdisk)
			var tcone := MeshInstance3D.new()
			tcone.mesh = eng_unit_cone; tcone.material_override = noz_bronze_mat
			tcone.rotation_degrees.x = -90.0
			tcone.scale = Vector3(er * 0.68, er * 0.85, er * 0.68)
			tcone.position = Vector3(0.0, 0.0, 0.92)
			npiv.add_child(tcone)
			# FRONT HIGH-BYPASS TURBOFAN COMPRESSOR STAGE (centered on exact front intake ring: y=+0.936, r=1.274 at z=3.05!)
			var fan_z := 3.05
			var fan_y := 0.936
			var fan_r := 1.14
			var fback := MeshInstance3D.new()
			fback.mesh = eng_unit_cyl; fback.material_override = noz_ceramic_mat
			fback.rotation_degrees.x = -90.0
			fback.scale = Vector3(fan_r * 0.99, 0.35, fan_r * 0.99)
			fback.position = Vector3(ex, fan_y, fan_z + 0.18)
			root.add_child(fback)
			var fspin := MeshInstance3D.new()
			fspin.mesh = eng_unit_cone; fspin.material_override = noz_ring_mat
			fspin.rotation_degrees.x = 90.0
			fspin.scale = Vector3(fan_r * 0.62, fan_r * 0.55, fan_r * 0.62)
			fspin.position = Vector3(ex, fan_y, fan_z - 0.14)
			root.add_child(fspin)
			for fi in range(18):
				var fa := (float(fi) / 18.0) * TAU
				var fb := MeshInstance3D.new()
				fb.mesh = eng_unit_box; fb.material_override = eng_fan_mat
				fb.scale = Vector3(fan_r * 0.13, fan_r * 0.74, fan_r * 0.028)
				fb.position = Vector3(ex + cos(fa) * fan_r * 0.51, fan_y + sin(fa) * fan_r * 0.51, fan_z)
				fb.rotation = Vector3(0.0, 0.0, fa - PI * 0.5)
				fb.rotate_object_local(Vector3.UP, 0.42)
				root.add_child(fb)
		else:
			# === SUPERSONIC 16-PETAL CONVERGENT-DIVERGENT VARIABLE TURBOFAN NOZZLE ===
			var noz_len := clampf(1.22 * (er / 0.72), 0.92, 1.32)
			var noz_mi := MeshInstance3D.new()
			noz_mi.mesh = eng_unit_taper_noz; noz_mi.material_override = noz_metal_mat
			noz_mi.rotation_degrees.x = -90.0
			noz_mi.scale = Vector3(er, noz_len, er)
			noz_mi.position = Vector3(0.0, 0.0, 0.14)
			npiv.add_child(noz_mi)

			# Heat-tinted bronze actuator ring collar + 12 hydraulic pushrods around nozzle base
			var act_ring := MeshInstance3D.new()
			act_ring.mesh = eng_unit_torus; act_ring.material_override = noz_bronze_mat
			act_ring.rotation_degrees.x = 90.0
			act_ring.scale = Vector3(er * 0.94, er * 0.42, er * 0.94)
			act_ring.position = Vector3(0.0, 0.0, 0.14 + noz_len * 0.34)
			npiv.add_child(act_ring)
			for ai in range(12):
				var aa := (float(ai) / 12.0) * TAU
				var rod := MeshInstance3D.new()
				rod.mesh = eng_unit_box; rod.material_override = noz_bronze_mat
				rod.scale = Vector3(er * 0.055, er * 0.055, noz_len * 0.72)
				rod.position = Vector3(cos(aa) * er * 0.96, sin(aa) * er * 0.96, 0.14 + noz_len * 0.12)
				rod.rotation = Vector3(0.0, 0.0, aa - PI * 0.5)
				rod.rotate_object_local(Vector3.RIGHT, 0.14)
				npiv.add_child(rod)

			# 16 staggered overlapping 3D beveled titanium turkey-feather petals (master/slave overlap = ZERO slits!)
			var hinge_z := 0.14 + noz_len * 0.48
			var num_p := 16
			var p_len := er * (1.28 if is_f35 else 1.12)
			for pi in range(num_p):
				var ang := (float(pi) / float(num_p)) * TAU
				var is_master := (pi % 2 == 0)
				var pr := er * (0.885 if is_master else 0.848)
				var ppiv := Node3D.new()
				ppiv.position = Vector3(cos(ang) * pr, sin(ang) * pr, hinge_z)
				ppiv.rotation.z = ang - PI * 0.5
				var pmi := MeshInstance3D.new()
				pmi.mesh = petal_mesh
				pmi.material_override = noz_petal_mat if is_master else noz_ring_mat
				pmi.scale = Vector3(er * (1.06 if is_master else 0.96), er * 0.95, p_len)
				ppiv.add_child(pmi)
				npiv.add_child(ppiv)
				petals.append(ppiv)

			# Deep charred ceramic inner afterburner liner reaching forward past hinges + closed front bulkhead
			var liner_mi := MeshInstance3D.new()
			liner_mi.mesh = eng_unit_open_cyl; liner_mi.material_override = noz_ceramic_mat
			liner_mi.rotation_degrees.x = -90.0
			liner_mi.scale = Vector3(er * 0.84, 1.56, er * 0.84)
			liner_mi.position = Vector3(0.0, 0.0, hinge_z + 0.06)
			npiv.add_child(liner_mi)

			# Solid dark bulkhead disk closing the deep throat
			var bhead := MeshInstance3D.new()
			bhead.mesh = eng_unit_cyl; bhead.material_override = noz_ceramic_mat
			bhead.rotation_degrees.x = -90.0
			bhead.scale = Vector3(er * 0.86, 0.24, er * 0.86)
			bhead.position = Vector3(0.0, 0.0, hinge_z - 0.62)
			npiv.add_child(bhead)

			# Internal glowing afterburner & low-pressure turbine stage!
			var disk_mi := MeshInstance3D.new()
			disk_mi.mesh = eng_unit_cyl; disk_mi.material_override = glow_mat
			disk_mi.rotation_degrees.x = -90.0
			disk_mi.scale = Vector3(er * 0.72, 0.10, er * 0.72)
			disk_mi.position = Vector3(0.0, 0.0, hinge_z - 0.42)
			npiv.add_child(disk_mi)

			# 10 radial dark-titanium turbine stator blades
			for bi in range(10):
				var ba := (float(bi) / 10.0) * TAU
				var bl := MeshInstance3D.new()
				bl.mesh = eng_unit_box; bl.material_override = noz_ring_mat
				bl.scale = Vector3(er * 0.07, er * 0.66, er * 0.06)
				bl.position = Vector3(cos(ba) * er * 0.36, sin(ba) * er * 0.36, hinge_z - 0.30)
				bl.rotation.z = ba - PI * 0.5
				npiv.add_child(bl)

			# Twin concentric glowing copper-amber annular flameholder torus rings + 6 radial V-gutter spokes
			for rf in [0.60, 0.36]:
				var fhr := MeshInstance3D.new()
				fhr.mesh = eng_unit_thin_torus; fhr.material_override = glow_mat
				fhr.rotation_degrees.x = 90.0
				fhr.scale = Vector3(er * rf, er * 0.35, er * rf)
				fhr.position = Vector3(0.0, 0.0, hinge_z - 0.16)
				npiv.add_child(fhr)
			for si in range(6):
				var sa := (float(si) / 6.0) * TAU
				var spk := MeshInstance3D.new()
				spk.mesh = eng_unit_box; spk.material_override = glow_mat
				spk.scale = Vector3(er * 0.045, er * 0.62, er * 0.045)
				spk.position = Vector3(cos(sa) * er * 0.34, sin(sa) * er * 0.34, hinge_z - 0.15)
				spk.rotation.z = sa - PI * 0.5
				npiv.add_child(spk)

			# Sculpted central low-pressure turbine exhaust cone protruding down centerline
			var tcone := MeshInstance3D.new()
			tcone.mesh = eng_unit_cone; tcone.material_override = noz_ring_mat
			tcone.rotation_degrees.x = -90.0
			tcone.scale = Vector3(er * 0.58, er * 0.72, er * 0.58)
			tcone.position = Vector3(0.0, 0.0, hinge_z - 0.08)
			npiv.add_child(tcone)

		noz_petal_groups.append(petals)

		# (C) Mach-diamond afterburner plume pivot (reuses shared eng_unit_plume!)
		var fpiv := Node3D.new()
		fpiv.position = Vector3(0.0, 0.0, 0.92 if is_f22 else (0.76 if is_a10 else 0.84))
		npiv.add_child(fpiv)
		ab_pivots.append(fpiv)

		var fl_len := 11.4 if is_hyper else (3.6 if is_a10 else 9.2)
		var mo := MeshInstance3D.new(); mo.mesh = eng_unit_plume; mo.material_override = outer_mat
		mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mo.rotation_degrees.x = -90.0
		mo.scale = Vector3(er * (0.94 if is_f22 else 0.78), fl_len, er * (0.52 if is_f22 else 0.78))
		mo.position = Vector3(0.0, 0.0, fl_len * 0.5)
		fpiv.add_child(mo)

		var in_len := 7.0 if is_hyper else (2.1 if is_a10 else 5.8)
		var mc := MeshInstance3D.new(); mc.mesh = eng_unit_plume; mc.material_override = core_mat
		mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mc.rotation_degrees.x = -90.0
		mc.scale = Vector3(er * (0.62 if is_f22 else 0.48), in_len, er * (0.34 if is_f22 else 0.48))
		mc.position = Vector3(0.0, 0.0, in_len * 0.5)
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

	# 4. War Thunder-Grade Multi-Part Retractable Landing Gear (1:1 per aircraft!)
	# Includes recessed wheel wells, hinged red-rimmed gear doors, stepped forged oleo barrels,
	# mirror-chrome shock pistons, articulated V scissor torque links, folding drag & side braces,
	# hydraulic retract actuators, routed black brake hoses, twin taxi/landing headlights,
	# Russian nose FOD mudguards, F-14D catapult launch bar, grooved tires, lug-bolt alloy rims,
	# inner disc brake rotors & calipers, live wheel spin & shock compression!
	var gear_root := Node3D.new()
	gear_root.visible = false
	root.add_child(gear_root)
	var is_ru_g: bool = (String(spec.get("faction", "RU")) == "RU")
	var g_strut_mat: StandardMaterial3D = gear_strut_ru_mat if is_ru_g else gear_strut_us_mat
	var g_hub_mat: StandardMaterial3D = gear_hub_ru_mat if is_ru_g else gear_hub_us_mat
	var g_inner_mat: StandardMaterial3D = gear_chromate_mat if is_ru_g else gear_strut_us_mat
	var twin_nose: bool = ac_id in ["su35", "su57", "mig29smt", "f22", "f14d"]
	var has_mudguard: bool = ac_id in ["su35", "su27sm", "su57", "mig29smt", "su25"]
	var has_cat_bar: bool = (ac_id == "f14d")
	var is_stealth_g: bool = ac_id in ["f22", "f35", "su57"]
	var nose_r: float = 0.50 if twin_nose else (0.58 if ac_id in ["f15ex", "su27sm", "su25", "a10c"] else 0.48)
	var main_r: float = 0.84 if ac_id in ["su35", "su27sm", "su57", "f15ex", "f14d", "f22"] else (0.78 if ac_id in ["su25", "a10c", "f35"] else 0.70)
	var gear_pivots := []
	var gear_defs := [
		[0.0, float(ng_arr[1]), float(ng_arr[2]), nose_r, 0.21, "nose"],
		[-float(mg_arr[0]), float(mg_arr[1]), float(mg_arr[2]), main_r, 0.26, "left"],
		[float(mg_arr[0]), float(mg_arr[1]), float(mg_arr[2]), main_r, 0.26, "right"]
	]
	for gd in gear_defs:
		var gx: float = float(gd[0]); var bay_y: float = float(gd[1]); var gz: float = float(gd[2])
		var wr: float = float(gd[3]); var sr: float = float(gd[4]); var gkind: String = String(gd[5])
		var side_s: float = -1.0 if gkind == "left" else (1.0 if gkind == "right" else 0.0)
		var top_y: float = bay_y + 0.14
		var strut_len: float = maxf(1.25, top_y - (gnd_y + wr))
		var wheel_nodes: Array = []
		var door_pivs: Array = []

		# (a) Recessed dark wheel-well bay cavity tucked cleanly UNDER wing/belly skin (zero poke-through!)
		var bay_w: float = wr * (2.25 if (gkind == "nose" and twin_nose) else 1.38)
		var bay_l: float = minf(strut_len * 0.72, wr * 2.25)
		var bay_z_off: float = (-bay_l * 0.24) if gkind == "nose" else (bay_l * 0.14)
		var bay_box := _gear_part(gear_root, eng_unit_box, gear_bay_mat, Vector3(gx, bay_y - 0.05, gz + bay_z_off), Vector3(bay_w, 0.07, bay_l), Vector3.ZERO)
		bay_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for ri in range(2):
			var rz: float = gz + bay_z_off + (float(ri) - 0.5) * bay_l * 0.42
			_gear_part(gear_root, eng_unit_cyl, g_inner_mat, Vector3(gx, bay_y - 0.09, rz), Vector3(0.045, bay_w * 0.86, 0.045), Vector3(0.0, 0.0, 90.0))

		# (b) Hinged open gear bay door(s) with chromate/white inner lining & authentic thin red seal rim!
		if gkind == "nose":
			for ds in [-1.0, 1.0]:
				var dp := Node3D.new()
				dp.position = Vector3(gx + float(ds) * bay_w * 0.48, bay_y - 0.08, gz + bay_z_off)
				gear_root.add_child(dp)
				var dw: float = minf(strut_len * 0.34, bay_w * 0.42)
				var dl: float = bay_l * 0.86
				_gear_part(dp, eng_unit_box, gear_door_red_mat, Vector3(0.0, -dw * 0.50, 0.0), Vector3(0.052, dw + 0.045, dl + 0.045), Vector3(0.0, 4.0 * float(ds) if is_stealth_g else 0.0, 0.0))
				_gear_part(dp, eng_unit_box, g_strut_mat, Vector3(float(ds) * 0.018, -dw * 0.50, 0.0), Vector3(0.036, dw - 0.02, dl - 0.03), Vector3(0.0, 4.0 * float(ds) if is_stealth_g else 0.0, 0.0))
				_gear_part(dp, eng_unit_box, g_inner_mat, Vector3(-float(ds) * 0.020, -dw * 0.50, 0.0), Vector3(0.026, dw * 0.86, dl * 0.84), Vector3.ZERO)
				_gear_part(dp, eng_unit_cyl, gear_dark_mat, Vector3(-float(ds) * 0.12, -dw * 0.25, 0.0), Vector3(0.022, dw * 0.48, 0.022), Vector3(0.0, 0.0, float(ds) * 32.0))
				door_pivs.append({"node": dp, "open_z": float(ds) * -8.0, "closed_z": float(ds) * -90.0})
		else:
			var dp := Node3D.new()
			dp.position = Vector3(gx + side_s * bay_w * 0.52, bay_y - 0.10, gz + bay_z_off * 0.45)
			gear_root.add_child(dp)
			var dw: float = minf(strut_len * 0.44, wr * 1.18)
			var dl: float = bay_l * 0.78
			var yaw_ser: float = side_s * 7.0 if is_stealth_g else 0.0
			_gear_part(dp, eng_unit_box, gear_door_red_mat, Vector3(0.0, -dw * 0.50, 0.0), Vector3(0.056, dw + 0.05, dl + 0.05), Vector3(0.0, yaw_ser, 0.0))
			_gear_part(dp, eng_unit_box, g_strut_mat, Vector3(side_s * 0.020, -dw * 0.50, 0.0), Vector3(0.040, dw - 0.025, dl - 0.04), Vector3(0.0, yaw_ser, 0.0))
			_gear_part(dp, eng_unit_box, g_inner_mat, Vector3(-side_s * 0.022, -dw * 0.50, 0.0), Vector3(0.028, dw * 0.84, dl * 0.82), Vector3.ZERO)
			for rj in [-0.28, 0.0, 0.28]:
				_gear_part(dp, eng_unit_box, gear_dark_mat, Vector3(-side_s * 0.040, -dw * 0.50, dl * float(rj)), Vector3(0.018, dw * 0.76, 0.038), Vector3.ZERO)
			_gear_part(dp, eng_unit_cyl, gear_dark_mat, Vector3(-side_s * 0.14, -dw * 0.24, -dl * 0.20), Vector3(0.024, dw * 0.48, 0.024), Vector3(0.0, 0.0, side_s * 30.0))
			door_pivs.append({"node": dp, "open_z": side_s * 14.0, "closed_z": side_s * -88.0})

		# (c) Main Retracting Strut Pivot
		var piv := Node3D.new()
		piv.position = Vector3(gx, top_y, gz)
		gear_root.add_child(piv)

		# Top forged trunnion mounting yoke + bearing caps
		_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -0.06, 0.0), Vector3(sr * 1.25, sr * 3.6, sr * 1.25), Vector3(0.0, 0.0, 90.0))
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, -0.06, 0.0), Vector3(sr * 0.72, sr * 3.9, sr * 0.72), Vector3(0.0, 0.0, 90.0))

		# Upper stepped forged oleo cylinder housing + reinforcement collars + gland seal nut
		var up_len: float = strut_len * 0.60
		_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -up_len * 0.50, 0.0), Vector3(sr * 1.08, up_len, sr * 1.08), Vector3.ZERO)
		_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -up_len * 0.20, 0.0), Vector3(sr * 1.32, up_len * 0.14, sr * 1.32), Vector3.ZERO)
		_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -up_len * 0.64, 0.0), Vector3(sr * 1.26, up_len * 0.11, sr * 1.26), Vector3.ZERO)
		# Dark anodized lower gland seal collar & wiper ring
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, -up_len + 0.04, 0.0), Vector3(sr * 1.24, 0.15, sr * 1.24), Vector3.ZERO)
		# Red tie-down / safety warning collar stripe
		_gear_part(piv, eng_unit_cyl, gear_door_red_mat, Vector3(0.0, -up_len * 0.42, 0.0), Vector3(sr * 1.13, 0.075, sr * 1.13), Vector3.ZERO)

		# Lower telescoping node (chrome shock piston + axle fork + wheels — allows subtle ground shock compression!)
		var lo_piv := Node3D.new()
		lo_piv.position = Vector3.ZERO
		piv.add_child(lo_piv)
		var lo_len: float = strut_len * 0.44
		_gear_part(lo_piv, eng_unit_cyl, gear_chrome_mat, Vector3(0.0, -up_len - lo_len * 0.44, 0.0), Vector3(sr * 0.72, lo_len, sr * 0.72), Vector3.ZERO)
		# Lower forged axle collar block
		_gear_part(lo_piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -strut_len + sr * 0.65, 0.0), Vector3(sr * 1.05, sr * 1.35, sr * 1.05), Vector3.ZERO)

		# (d) Articulated V-Shaped Scissor Torque Links (шлиц-шарнир) + central apex pivot bolt!
		var sc_dir: float = 1.0 if gkind == "nose" else -1.0
		var sc_top_y: float = -up_len + 0.06
		var sc_bot_y: float = -strut_len + sr * 0.72
		var sc_mid_y: float = (sc_top_y + sc_bot_y) * 0.50
		var sc_span_y: float = absf(sc_top_y - sc_bot_y)
		var sc_out: float = sr * 1.95 * sc_dir
		var sc_arm_len: float = sqrt((sc_span_y * 0.5) * (sc_span_y * 0.5) + (sr * 1.15) * (sr * 1.15))
		var sc_ang: float = rad_to_deg(atan2(sr * 1.15, maxf(0.10, sc_span_y * 0.5)))
		_gear_part(piv, eng_unit_box, g_strut_mat, Vector3(0.0, (sc_top_y + sc_mid_y) * 0.5, sc_dir * sr * 1.38), Vector3(sr * 0.85, sc_arm_len, sr * 0.30), Vector3(-sc_dir * sc_ang, 0.0, 0.0))
		_gear_part(lo_piv, eng_unit_box, g_strut_mat, Vector3(0.0, (sc_mid_y + sc_bot_y) * 0.5, sc_dir * sr * 1.38), Vector3(sr * 0.85, sc_arm_len, sr * 0.30), Vector3(sc_dir * sc_ang, 0.0, 0.0))
		_gear_part(lo_piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, sc_mid_y, sc_out), Vector3(sr * 0.24, sr * 1.15, sr * 0.24), Vector3(0.0, 0.0, 90.0))

		# (e) Folding Diagonal Drag Brace (with mid knee-joint) + Hydraulic Retract Actuator (with chrome rod!)
		var br_dir: float = 1.0 if gkind == "nose" else -1.0
		var br_len: float = strut_len * 0.62
		_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(0.0, -up_len * 0.44, br_dir * up_len * 0.34), Vector3(sr * 0.38, br_len, sr * 0.38), Vector3(br_dir * 38.0, 0.0, 0.0))
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, -up_len * 0.44, br_dir * up_len * 0.34), Vector3(sr * 0.52, sr * 0.95, sr * 0.52), Vector3(0.0, 0.0, 90.0))
		# Hydraulic retraction cylinder + chrome actuator rod
		var act_x: float = (sr * 1.45) if gkind == "nose" else (-side_s * sr * 1.55)
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(act_x * 0.72, -up_len * 0.22, br_dir * sr * 1.05), Vector3(sr * 0.34, up_len * 0.44, sr * 0.34), Vector3(br_dir * 26.0, 0.0, (24.0 * side_s) if gkind != "nose" else -22.0))
		_gear_part(piv, eng_unit_cyl, gear_chrome_mat, Vector3(act_x * 0.42, -up_len * 0.46, br_dir * sr * 0.60), Vector3(sr * 0.18, up_len * 0.38, sr * 0.18), Vector3(br_dir * 26.0, 0.0, (24.0 * side_s) if gkind != "nose" else -22.0))
		# Lateral triangular side brace on main struts
		if gkind != "nose":
			_gear_part(piv, eng_unit_cyl, g_strut_mat, Vector3(-side_s * up_len * 0.32, -up_len * 0.38, 0.0), Vector3(sr * 0.36, up_len * 0.88, sr * 0.36), Vector3(0.0, 0.0, -side_s * 42.0))
			_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(-side_s * up_len * 0.32, -up_len * 0.38, 0.0), Vector3(sr * 0.48, 0.16, sr * 0.48), Vector3(90.0, 0.0, 0.0))

		# (f) Routed Black Hydraulic Brake Hoses + Clamp Collars along Oleo Barrel
		var hose_x: float = sr * 1.18 if gkind == "nose" else -side_s * sr * 1.16
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(hose_x, -up_len * 0.50, -sr * 0.28), Vector3(0.032, up_len * 0.92, 0.032), Vector3.ZERO)
		_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(hose_x * 0.96, -up_len * 0.52, sr * 0.22), Vector3(0.026, up_len * 0.86, 0.026), Vector3.ZERO)
		_gear_part(lo_piv, eng_unit_cyl, gear_dark_mat, Vector3(hose_x * 0.88, -up_len - lo_len * 0.42, sr * 0.32), Vector3(0.026, lo_len * 0.92, 0.026), Vector3(12.0, 0.0, 0.0))

		# (g) Nose-Strut Authenticity: Twin Taxi & Landing Headlights, Steering Collars, Russian FOD Mudguard, F-14D Catapult Bar!
		if gkind == "nose":
			# Dual hydraulic nose-wheel steering cylinders
			for ss in [-1.0, 1.0]:
				_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(float(ss) * sr * 1.18, -up_len * 0.78, -sr * 0.42), Vector3(sr * 0.28, sr * 1.65, sr * 0.28), Vector3(82.0, float(ss) * -18.0, 0.0))
			# Twin Taxi / Landing headlight pods on front bracket!
			var ly: float = -up_len * 0.74
			_gear_part(piv, eng_unit_box, gear_dark_mat, Vector3(0.0, ly, -sr * 1.32), Vector3(sr * 2.55, 0.07, sr * 0.65), Vector3.ZERO)
			for ls in [-1.0, 1.0]:
				var lx: float = float(ls) * sr * 1.08
				_gear_part(piv, eng_unit_cyl, gear_dark_mat, Vector3(lx, ly + 0.03, -sr * 1.56), Vector3(0.115, 0.22, 0.115), Vector3(90.0, 0.0, 0.0))
				var lens := _gear_part(piv, eng_unit_cyl, gear_light_mat, Vector3(lx, ly + 0.03, -sr * 1.67), Vector3(0.095, 0.04, 0.095), Vector3(90.0, 0.0, 0.0))
				lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Russian iconic FOD gravel/debris mudguard shield behind nose tire(s)!
			if has_mudguard:
				var mg_w: float = (wr * 2.15) if twin_nose else (wr * 1.05)
				_gear_part(lo_piv, eng_unit_box, g_strut_mat, Vector3(0.0, -strut_len + wr * 0.58, wr * 0.88), Vector3(mg_w, 0.055, wr * 0.92), Vector3(-42.0, 0.0, 0.0))
				_gear_part(lo_piv, eng_unit_box, gear_dark_mat, Vector3(0.0, -strut_len + wr * 0.12, wr * 1.18), Vector3(mg_w * 0.96, wr * 0.56, 0.045), Vector3(8.0, 0.0, 0.0))
				for ms in [-1.0, 1.0]:
					_gear_part(lo_piv, eng_unit_cyl, gear_dark_mat, Vector3(float(ms) * mg_w * 0.42, -strut_len + wr * 0.28, wr * 0.58), Vector3(0.028, wr * 0.95, 0.028), Vector3(72.0, 0.0, 0.0))
			# F-14D Tomcat carrier catapult launch T-bar
			if has_cat_bar:
				_gear_part(lo_piv, eng_unit_box, gear_dark_mat, Vector3(0.0, -strut_len + sr * 0.45, -wr * 0.72), Vector3(0.11, 0.09, wr * 1.25), Vector3(-22.0, 0.0, 0.0))
				_gear_part(lo_piv, eng_unit_cyl, gear_chrome_mat, Vector3(0.0, -strut_len + sr * 0.22, -wr * 1.32), Vector3(0.055, 0.42, 0.055), Vector3(0.0, 0.0, 90.0))

		# (h) Detailed Multi-Part Wheel Assembly (grooved tire, lug-bolt rim, axle cap, brake rotor + caliper!)
		if gkind == "nose" and twin_nose:
			var sep_x: float = wr * 0.78
			# Heavy steel cross-axle shaft connecting twin nose wheels
			_gear_part(lo_piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, -strut_len, 0.0), Vector3(sr * 0.52, sep_x * 2.22, sr * 0.52), Vector3(0.0, 0.0, 90.0))
			for ws in [-1.0, 1.0]:
				var wn := _build_detailed_wheel(lo_piv, Vector3(float(ws) * sep_x, -strut_len, 0.0), wr, 0.76, float(ws), g_hub_mat)
				wheel_nodes.append(wn)
		elif gkind == "nose":
			# Twin-arm forged yoke fork embracing single nose wheel
			var fork_w: float = wr * 0.56
			for fs in [-1.0, 1.0]:
				_gear_part(lo_piv, eng_unit_box, g_strut_mat, Vector3(float(fs) * fork_w, -strut_len + wr * 0.44, 0.0), Vector3(0.10, wr * 0.96, sr * 1.25), Vector3.ZERO)
			_gear_part(lo_piv, eng_unit_box, g_strut_mat, Vector3(0.0, -strut_len + wr * 0.90, 0.0), Vector3(fork_w * 2.15, 0.14, sr * 1.32), Vector3.ZERO)
			_gear_part(lo_piv, eng_unit_cyl, gear_dark_mat, Vector3(0.0, -strut_len, 0.0), Vector3(sr * 0.48, fork_w * 2.30, sr * 0.48), Vector3(0.0, 0.0, 90.0))
			var wn := _build_detailed_wheel(lo_piv, Vector3(0.0, -strut_len, 0.0), wr, 0.88, 1.0, g_hub_mat)
			wheel_nodes.append(wn)
		else:
			# Offset forged trailing axle stub on main landing gear (outboard of strut like real fighters!)
			var w_off_x: float = side_s * (sr * 0.95 + wr * 0.34)
			_gear_part(lo_piv, eng_unit_cyl, g_strut_mat, Vector3(w_off_x * 0.50, -strut_len, 0.0), Vector3(sr * 0.62, absf(w_off_x) * 1.25, sr * 0.62), Vector3(0.0, 0.0, 90.0))
			# Fixed stationary hydraulic brake caliper gripping inner brake disc rotor!
			_gear_part(lo_piv, eng_unit_box, gear_dark_mat, Vector3(w_off_x - side_s * wr * 0.32, -strut_len + wr * 0.24, -wr * 0.12), Vector3(wr * 0.22, wr * 0.38, wr * 0.44), Vector3(14.0, 0.0, 0.0))
			var wn := _build_detailed_wheel(lo_piv, Vector3(w_off_x, -strut_len, 0.0), wr, 1.12, side_s, g_hub_mat)
			wheel_nodes.append(wn)

		gear_pivots.append({"node": piv, "lower": lo_piv, "kind": gkind, "doors": door_pivs, "wheels": wheel_nodes, "wr": wr})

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

	# 6. Smooth beveled airfoil dorsal airbrake snapped flush onto REAL .obj dorsal spine + red interior + hydraulic actuator
	var ab_z := float(ab_arr[2])
	var ab_y := float(ab_arr[1]) - 0.12
	var g_ab := _get_mesh_geom(spec)
	var ab_verts: PackedVector3Array = g_ab["all_verts"]
	var spine_top := -1e9
	for avi in range(ab_verts.size()):
		var av := ab_verts[avi]
		if absf(av.x) <= 0.72 and absf(av.z - ab_z) <= 1.25 and av.y > spine_top and av.y < 3.4:
			spine_top = av.y
	if spine_top > -10.0:
		ab_y = spine_top - 0.14
	var airbrake_pivot := Node3D.new()
	airbrake_pivot.position = Vector3(0.0, ab_y, ab_z)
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

	# 8. Optional real 1:1 3D cockpit interior (for player jet — unique per all 12 aircraft!)
	var cockpit_node: Node3D = null
	var cockpit_refs: Dictionary = {}
	if with_cockpit:
		var pal_c: Array = _get_palette(String(spec["id"]))
		cockpit_refs = CockpitBuilderScript.build_cockpit_interior(spec, rig, pal_c[0])
		cockpit_node = cockpit_refs["root"]
		root.add_child(cockpit_node)

	# 9. Zero-loss native C++ visibility_range culling (0..260m 100% pixel-identical; cuts distant 12-jet draw calls ~4500 -> ~36!)
	_apply_aircraft_lod(root, mi, canopy_mi, ext_tub, wing_l_mesh, wing_r_mesh, ab_pivots, noz_pivots, noz_petal_groups, gear_root, cockpit_node)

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
		"cockpit_refs": cockpit_refs,
		"wingtip_local": wingtip_local,
	}


func _build_ordnance_stations(spec: Dictionary, rig: Dictionary, root: Node3D) -> Array:
	# Authentic 1:1 real-world weapon pylon & hardpoint placement per aircraft!
	# Supports wingtip launcher rails (tip), F-15/F-14 shoulder rails (shoulder),
	# ventral tandem pallets / conformal CFTs (conformal), standard pylons, TER twin/triple racks,
	# and clean stealth internal bays (Su-57, F-22A, F-35A)!
	var ac_id := String(spec["id"])
	var is_internal := bool(spec.get("internal_bay", false))
	var wt_a: Array = rig.get("wingtip", [9.2, -1.2, 6.8])
	var wt := Vector3(absf(float(wt_a[0])), float(wt_a[1]), float(wt_a[2]))
	var rig_st: Array = rig.get("stations", [])
	# Measure average wing-underside height Y from raycasted mesh_rig.json stations
	var base_y := wt.y
	if not rig_st.is_empty():
		var sum_y := 0.0
		for rs in rig_st:
			sum_y += float(rs["pt"][1])
		base_y = sum_y / float(rig_st.size()) + 0.26

	var pylon_mesh: Mesh = _get_mesh("res://assets/models/pylon.obj")
	var rail_box := BoxMesh.new(); rail_box.size = Vector3(0.22, 0.18, 3.35)
	var ter_bar := BoxMesh.new(); ter_bar.size = Vector3(1.12, 0.14, 1.45)
	var wmeshes := {
		"ir": _get_mesh("res://assets/models/msl_ir.obj"),
		"arh": _get_mesh("res://assets/models/msl_arh.obj"),
		"kab": _get_mesh("res://assets/models/bomb_kab.obj"),
		"fab": _get_mesh("res://assets/models/bomb_fab.obj"),
	}
	var wmats := {"ir": msl_ir_mat, "arh": msl_arh_mat, "kab": bomb_kab_mat, "fab": bomb_fab_mat}
	var ir_sc: Vector3 = AircraftSpecs.get_missile_profile(spec, "ir").get("mesh_scale", Vector3.ONE)
	var arh_sc: Vector3 = AircraftSpecs.get_missile_profile(spec, "arh").get("mesh_scale", Vector3.ONE)
	var kab_sc: Vector3 = AircraftSpecs.get_bomb_profile(spec, "kab").get("scale", Vector3.ONE)
	var fab_sc: Vector3 = AircraftSpecs.get_bomb_profile(spec, "fab").get("scale", Vector3.ONE)
	var wscales := {"ir": ir_sc, "arh": arh_sc, "kab": kab_sc, "fab": fab_sc}

	# Each entry: [slot, Vector3(x, y, z), mount_kind ("pylon"|"tip"|"shoulder"|"conformal"|"bay"), count]
	var layout := []
	match ac_id:
		"su35":
			# 12 real Su-35S stations: 2 wingtip APU-73, 2 outer R-73M, 2 mid R-77-1, 2 intake R-77-1, 2 tandem tunnel R-77-1, 2 inner KAB, 2 inner-mid FAB
			layout = [
				["ir",  Vector3(-wt.x, wt.y, wt.z - 0.5), "tip", 1],
				["ir",  Vector3( wt.x, wt.y, wt.z - 0.5), "tip", 1],
				["ir",  Vector3(-wt.x * 0.77, base_y, wt.z - 2.3), "pylon", 1],
				["ir",  Vector3( wt.x * 0.77, base_y, wt.z - 2.3), "pylon", 1],
				["arh", Vector3(-wt.x * 0.58, base_y, wt.z - 3.6), "pylon", 1],
				["arh", Vector3( wt.x * 0.58, base_y, wt.z - 3.6), "pylon", 1],
				["arh", Vector3(-1.95, base_y - 0.42, 0.8), "conformal", 1],
				["arh", Vector3( 1.95, base_y - 0.42, 0.8), "conformal", 1],
				["arh", Vector3( 0.0,  base_y - 0.35, -1.6), "conformal", 1],
				["arh", Vector3( 0.0,  base_y - 0.35,  4.2), "conformal", 1],
				["kab", Vector3(-wt.x * 0.40, base_y, wt.z - 4.8), "pylon", 1],
				["kab", Vector3( wt.x * 0.40, base_y, wt.z - 4.8), "pylon", 1],
				["fab", Vector3(-wt.x * 0.28, base_y - 0.12, wt.z - 5.2), "pylon", 1],
				["fab", Vector3( wt.x * 0.28, base_y - 0.12, wt.z - 5.2), "pylon", 1],
			]
		"su27sm":
			# 10 real Su-27SM stations: wingtip + outer R-73M, under-intake + tandem tunnel R-27ER, inner wing KAB/FAB
			layout = [
				["ir",  Vector3(-wt.x, wt.y, wt.z - 0.4), "tip", 1],
				["ir",  Vector3( wt.x, wt.y, wt.z - 0.4), "tip", 1],
				["ir",  Vector3(-wt.x * 0.76, base_y, wt.z - 2.1), "pylon", 1],
				["ir",  Vector3( wt.x * 0.76, base_y, wt.z - 2.1), "pylon", 1],
				["arh", Vector3(-1.95, base_y - 0.45, 0.9), "conformal", 1],
				["arh", Vector3( 1.95, base_y - 0.45, 0.9), "conformal", 1],
				["arh", Vector3( 0.0,  base_y - 0.38, -1.5), "conformal", 1],
				["arh", Vector3( 0.0,  base_y - 0.38,  4.4), "conformal", 1],
				["kab", Vector3(-wt.x * 0.52, base_y, wt.z - 3.6), "pylon", 1],
				["kab", Vector3( wt.x * 0.52, base_y, wt.z - 3.6), "pylon", 1],
				["fab", Vector3(-wt.x * 0.34, base_y, wt.z - 4.5), "pylon", 1],
				["fab", Vector3( wt.x * 0.34, base_y, wt.z - 4.5), "pylon", 1],
			]
		"mig29smt":
			# 6 real MiG-29SMT underwing pylons (outer R-73M, mid R-77-1, inner KAB-500Kr / FAB-500)
			layout = [
				["ir",  Vector3(-wt.x * 0.78, base_y, wt.z - 1.9), "pylon", 1],
				["ir",  Vector3( wt.x * 0.78, base_y, wt.z - 1.9), "pylon", 1],
				["arh", Vector3(-wt.x * 0.56, base_y, wt.z - 3.1), "pylon", 1],
				["arh", Vector3( wt.x * 0.56, base_y, wt.z - 3.1), "pylon", 1],
				["kab", Vector3(-wt.x * 0.34, base_y, wt.z - 4.1), "pylon", 1],
				["kab", Vector3( wt.x * 0.34, base_y, wt.z - 4.1), "pylon", 1],
				["fab", Vector3(-wt.x * 0.45, base_y - 0.08, wt.z - 3.6), "pylon", 1],
				["fab", Vector3( wt.x * 0.45, base_y - 0.08, wt.z - 3.6), "pylon", 1],
			]
		"mig21":
			# 4 real MiG-21bis delta underwing pylons: outer twin APU-60-II (2x R-60M each!), inner R-3R + FAB-250
			layout = [
				["ir",  Vector3(-wt.x * 0.74, base_y, wt.z - 1.4), "pylon", 2],
				["ir",  Vector3( wt.x * 0.74, base_y, wt.z - 1.4), "pylon", 2],
				["arh", Vector3(-wt.x * 0.45, base_y, wt.z - 2.4), "pylon", 1],
				["arh", Vector3( wt.x * 0.45, base_y, wt.z - 2.4), "pylon", 1],
				["fab", Vector3(-wt.x * 0.28, base_y - 0.12, wt.z - 2.8), "pylon", 1],
				["fab", Vector3( wt.x * 0.28, base_y - 0.12, wt.z - 2.8), "pylon", 1],
			]
		"su25":
			# 10 real Su-25SM Frogfoot pylons: outer R-73M self-defense ONLY, 4x KAB-500L + 8x FAB-500 on twin racks!
			layout = [
				["ir",  Vector3(-wt.x * 0.84, base_y, wt.z - 1.6), "pylon", 1],
				["ir",  Vector3( wt.x * 0.84, base_y, wt.z - 1.6), "pylon", 1],
				["kab", Vector3(-wt.x * 0.68, base_y, wt.z - 2.1), "pylon", 1],
				["kab", Vector3( wt.x * 0.68, base_y, wt.z - 2.1), "pylon", 1],
				["kab", Vector3(-wt.x * 0.52, base_y, wt.z - 2.5), "pylon", 1],
				["kab", Vector3( wt.x * 0.52, base_y, wt.z - 2.5), "pylon", 1],
				["fab", Vector3(-wt.x * 0.36, base_y, wt.z - 2.8), "pylon", 2],
				["fab", Vector3( wt.x * 0.36, base_y, wt.z - 2.8), "pylon", 2],
				["fab", Vector3(-wt.x * 0.21, base_y, wt.z - 3.0), "pylon", 2],
				["fab", Vector3( wt.x * 0.21, base_y, wt.z - 3.0), "pylon", 2],
			]
		"f15ex":
			# Real F-15EX Eagle II: 4x AIM-9X on wing pylon shoulder rails, 4x CFT + 4x wing AIM-120D, 2x GBU-31 + 4x Mk-82!
			layout = [
				["ir",  Vector3(-wt.x * 0.52 - 0.58, base_y - 0.15, wt.z - 3.1), "shoulder", 1],
				["ir",  Vector3(-wt.x * 0.52 + 0.58, base_y - 0.15, wt.z - 3.1), "shoulder", 1],
				["ir",  Vector3( wt.x * 0.52 - 0.58, base_y - 0.15, wt.z - 3.1), "shoulder", 1],
				["ir",  Vector3( wt.x * 0.52 + 0.58, base_y - 0.15, wt.z - 3.1), "shoulder", 1],
				["arh", Vector3(-wt.x * 0.72, base_y, wt.z - 2.2), "pylon", 2],
				["arh", Vector3( wt.x * 0.72, base_y, wt.z - 2.2), "pylon", 2],
				["arh", Vector3(-2.15, base_y - 0.52, -0.6), "conformal", 1],
				["arh", Vector3( 2.15, base_y - 0.52, -0.6), "conformal", 1],
				["arh", Vector3(-2.15, base_y - 0.52,  3.8), "conformal", 1],
				["arh", Vector3( 2.15, base_y - 0.52,  3.8), "conformal", 1],
				["kab", Vector3(-wt.x * 0.52, base_y, wt.z - 3.1), "pylon", 1],
				["kab", Vector3( wt.x * 0.52, base_y, wt.z - 3.1), "pylon", 1],
				["fab", Vector3(-1.35, base_y - 0.65, 1.4), "conformal", 2],
				["fab", Vector3( 1.35, base_y - 0.65, 1.4), "conformal", 2],
			]
		"f16c":
			# Real F-16C Block 50: Sta 1/9 wingtip LAU-129 AIM-120C-7 (real USAF flutter-damping config!), Sta 2/8 AIM-9X, Sta 3/7 GBU-38, Sta 4/6 Mk-82 twin!
			layout = [
				["arh", Vector3(-wt.x, wt.y, wt.z - 0.6), "tip", 1],
				["arh", Vector3( wt.x, wt.y, wt.z - 0.6), "tip", 1],
				["ir",  Vector3(-wt.x * 0.76, base_y, wt.z - 1.7), "pylon", 1],
				["ir",  Vector3( wt.x * 0.76, base_y, wt.z - 1.7), "pylon", 1],
				["kab", Vector3(-wt.x * 0.56, base_y, wt.z - 2.6), "pylon", 1],
				["kab", Vector3( wt.x * 0.56, base_y, wt.z - 2.6), "pylon", 1],
				["fab", Vector3(-wt.x * 0.36, base_y, wt.z - 3.3), "pylon", 2],
				["fab", Vector3( wt.x * 0.36, base_y, wt.z - 3.3), "pylon", 2],
			]
		"f14d":
			# Iconic real F-14D Tomcat: fixed wing-glove pylons (Sta 1A/8A AIM-9M + 1B/8B Phoenix) + 4 belly tandem AIM-54C Phoenix pallets tucked flush in fuselage tunnel!
			var ty := base_y + 0.95
			layout = [
				["ir",  Vector3(-4.15, ty + 0.12, 0.8), "shoulder", 1],
				["ir",  Vector3( 4.15, ty + 0.12, 0.8), "shoulder", 1],
				["arh", Vector3(-3.55, ty + 0.05, 0.8), "pylon", 1],
				["arh", Vector3( 3.55, ty + 0.05, 0.8), "pylon", 1],
				["arh", Vector3(-0.98, ty - 0.12, -1.6), "conformal", 1],
				["arh", Vector3( 0.98, ty - 0.12, -1.6), "conformal", 1],
				["arh", Vector3(-0.94, ty - 0.12,  3.8), "conformal", 1],
				["arh", Vector3( 0.94, ty - 0.12,  3.8), "conformal", 1],
				["kab", Vector3(-1.85, ty - 0.08,  1.1), "conformal", 1],
				["kab", Vector3( 1.85, ty - 0.08,  1.1), "conformal", 1],
			]
		"a10c":
			# Real A-10C Thunderbolt II (11 stations): Sta 11 dual LAU-105 AIM-9M self-defense (NO AIM-120!), 6x GBU-38 JDAM + 10x Mk-82!
			layout = [
				["ir",  Vector3(-wt.x * 0.82, base_y, wt.z - 1.6), "pylon", 1],
				["ir",  Vector3( wt.x * 0.82, base_y, wt.z - 1.6), "pylon", 1],
				["kab", Vector3(-wt.x * 0.66, base_y, wt.z - 1.8), "pylon", 1],
				["kab", Vector3( wt.x * 0.66, base_y, wt.z - 1.8), "pylon", 1],
				["kab", Vector3(-wt.x * 0.50, base_y, wt.z - 1.9), "pylon", 2],
				["kab", Vector3( wt.x * 0.50, base_y, wt.z - 1.9), "pylon", 2],
				["fab", Vector3(-wt.x * 0.34, base_y, wt.z - 2.0), "pylon", 3],
				["fab", Vector3( wt.x * 0.34, base_y, wt.z - 2.0), "pylon", 3],
				["fab", Vector3(-1.05, base_y - 0.45, wt.z - 2.1), "conformal", 2],
				["fab", Vector3( 1.05, base_y - 0.45, wt.z - 2.1), "conformal", 2],
			]
		_:
			# 5th-gen Stealth Internal Weapons Bays (Su-57, F-22A, F-35A — clean zero-drag radar exterior!)
			var am_spec: Array = spec["ammo"]
			if int(am_spec[0]) > 0:
				var tip_f35 := (ac_id == "f35")
				var mk := "tip" if tip_f35 else "bay"
				var x_ir := wt.x * 0.88 if tip_f35 else 2.1
				var z_ir := wt.z - 1.1 if tip_f35 else 0.5
				var half_ir := maxi(1, int(am_spec[0]) / 2)
				layout.append(["ir", Vector3(-x_ir, base_y, z_ir), mk, half_ir])
				layout.append(["ir", Vector3( x_ir, base_y, z_ir), mk, int(am_spec[0]) - half_ir])
			if int(am_spec[1]) > 0:
				var half_a := maxi(1, int(am_spec[1]) / 2)
				layout.append(["arh", Vector3(-0.9, base_y - 0.5, 0.8), "bay", half_a])
				layout.append(["arh", Vector3( 0.9, base_y - 0.5, 0.8), "bay", int(am_spec[1]) - half_a])
			if int(am_spec[2]) > 0:
				var half_k := maxi(1, int(am_spec[2]) / 2)
				layout.append(["kab", Vector3(-1.2, base_y - 0.55, 1.4), "bay", half_k])
				layout.append(["kab", Vector3( 1.2, base_y - 0.55, 1.4), "bay", int(am_spec[2]) - half_k])

	# Measure exact local AABBs of pylon.obj & ordnance meshes so ZERO pylon floats & ZERO missile clips through metal!
	var py_aabb: AABB = pylon_mesh.get_aabb() if pylon_mesh != null else AABB(Vector3(-0.1, -0.5, -1.0), Vector3(0.2, 0.5, 2.0))
	var py_h_raw := maxf(0.12, py_aabb.size.y)
	var waabbs := {}
	for wk in wmeshes.keys():
		var wm: Mesh = wmeshes[wk]
		waabbs[wk] = wm.get_aabb() if wm != null else AABB(Vector3(-0.18, -0.18, -1.6), Vector3(0.36, 0.36, 3.2))

	var stations := []
	# Track fitted wing pylon Y positions so F-15EX / F-14D shoulder rails attach with solid steel cross-arms!
	var pylon_mount_y_by_x := []
	for entry in layout:
		var skey: String = entry[0]
		var lpos: Vector3 = entry[1]
		var mkind: String = entry[2]
		var cnt: int = int(entry[3])
		if cnt <= 0:
			continue
		var side_i := -1 if lpos.x < -0.15 else (1 if lpos.x > 0.15 else 1)
		var wn1: MeshInstance3D = null
		var wn2: MeshInstance3D = null
		var wn3: MeshInstance3D = null
		var m_sc: Vector3 = wscales[skey]
		var oa: AABB = waabbs[skey]
		var ord_sc_m := 0.90 if cnt >= 3 else (0.92 if cnt == 2 else (0.96 if mkind == "shoulder" else 1.0))
		var eff_sc := m_sc * ord_sc_m
		var ord_top := maxf(0.14, oa.end.y * eff_sc.y)
		var ord_hx := maxf(0.14, maxf(absf(oa.position.x), absf(oa.end.x)) * eff_sc.x)
		var ord_z0 := oa.position.z * eff_sc.z
		var ord_z1 := oa.end.z * eff_sc.z
		var mount_node: Node3D = null
		var emit_local := lpos + Vector3(0.0, -0.52, 0.0)

		if mkind == "tip":
			# Snap wingtip launcher rail (APU-73 / LAU-129) DEAD FLUSH against real .obj wingtip outer edge!
			var tip_pt := get_wingtip_edge(spec, float(side_i), lpos)
			lpos = tip_pt
			var holder := Node3D.new()
			holder.position = Vector3(tip_pt.x + float(side_i) * 0.04, tip_pt.y, tip_pt.z)
			root.add_child(holder)
			mount_node = holder
			var rail := MeshInstance3D.new(); rail.mesh = rail_box; rail.material_override = pylon_mat
			rail.position = Vector3(-float(side_i) * 0.04, 0.0, 0.0)
			holder.add_child(rail)
			var m_off_x := float(side_i) * (0.14 + ord_hx * 0.95)
			wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
			wn1.scale = m_sc; wn1.position = Vector3(m_off_x, 0.0, -0.15)
			holder.add_child(wn1)
			emit_local = holder.position + wn1.position
		elif mkind == "shoulder" and not is_internal:
			# Snap shoulder sidewinder rail to real wing underside & brace horizontally to parent main pylon!
			var q_sh := query_skin_bottom(spec, lpos.x - ord_hx * 0.65, lpos.x + ord_hx * 0.65, lpos.z + ord_z0 * 0.92, lpos.z + ord_z1 * 0.92, 2.4)
			var skin_min := float(q_sh["min_y"]) if bool(q_sh["found"]) else lpos.y
			var q_att := query_skin_bottom(spec, lpos.x - 0.16, lpos.x + 0.16, lpos.z - 0.85, lpos.z + 0.85, 2.4)
			var att_y := float(q_att["min_y"]) if bool(q_att["found"]) else skin_min
			var ord_y := minf(att_y - 0.42 - ord_top, skin_min - 0.14 - ord_top)
			var rail_y := ord_y + ord_top + 0.06
			var holder := Node3D.new(); holder.position = Vector3(lpos.x, rail_y, lpos.z); root.add_child(holder)
			mount_node = holder
			# Vertical stub bracket seated 6cm inside wing skin above so shoulder rail NEVER floats!
			var stub_h := maxf(0.18, (att_y + 0.06) - rail_y)
			var stub := MeshInstance3D.new(); stub.mesh = eng_unit_box; stub.material_override = pylon_mat
			stub.scale = Vector3(0.11, stub_h, 1.85)
			stub.position = Vector3(0.0, stub_h * 0.5, 0.0)
			holder.add_child(stub)
			# Horizontal cross-brace arm tying shoulder rail cleanly toward adjacent main pylon
			var parent_x := (float(side_i) * wt.x * 0.52) if ac_id == "f15ex" else (float(side_i) * 3.55)
			var dx_par := parent_x - lpos.x
			if absf(dx_par) > 0.18 and absf(dx_par) < 1.35:
				var arm := MeshInstance3D.new(); arm.mesh = eng_unit_box; arm.material_override = pylon_mat
				arm.scale = Vector3(absf(dx_par) + 0.10, 0.12, 1.35)
				arm.position = Vector3(dx_par * 0.5, 0.06, 0.0)
				holder.add_child(arm)
			var rail := MeshInstance3D.new(); rail.mesh = rail_box; rail.material_override = pylon_mat
			rail.scale = Vector3(0.76, 0.72, 0.84)
			holder.add_child(rail)
			# Flush launcher shoe reaching straight to the missile body spine (zero air gap below fin clearance!)
			var shoe_sh := maxf(0.08, rail_y - ord_y)
			var sh_m := MeshInstance3D.new(); sh_m.mesh = eng_unit_box; sh_m.material_override = pylon_mat
			sh_m.scale = Vector3(0.09, shoe_sh, 1.85)
			sh_m.position = Vector3(0.0, -shoe_sh * 0.5, -0.08)
			holder.add_child(sh_m)
			wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
			wn1.scale = eff_sc; wn1.position = Vector3(0.0, ord_y - rail_y, -0.10)
			holder.add_child(wn1)
			emit_local = holder.position + wn1.position
		elif mkind == "conformal" and not is_internal:
			# Semi-recessed conformal belly / intake / F-14 Phoenix pallet adapter — ZERO fuselage clipping, ZERO gap!
			var sp_x_c := maxf(0.32, ord_hx + 0.08)
			var lat_r := (sp_x_c + ord_hx * 0.72) if cnt >= 2 else (ord_hx * 0.65)
			var q_att := query_skin_bottom(spec, lpos.x - 0.24, lpos.x + 0.24, lpos.z - 0.85, lpos.z + 0.85, 2.2)
			var q_spn := query_skin_bottom(spec, lpos.x - lat_r, lpos.x + lat_r, lpos.z + ord_z0 * 0.92, lpos.z + ord_z1 * 0.92, 2.2)
			var att_y := float(q_att["min_y"]) if bool(q_att["found"]) else (float(q_spn["min_y"]) if bool(q_spn["found"]) else lpos.y)
			var min_y := float(q_spn["min_y"]) if bool(q_spn["found"]) else att_y
			var ord_y := min_y - 0.14 - ord_top
			var pad_bot_y := ord_y + ord_top + 0.02
			var pad_top_y := maxf(att_y + 0.08, pad_bot_y + 0.22)
			var holder := Node3D.new(); holder.position = Vector3(lpos.x, pad_bot_y, lpos.z); root.add_child(holder)
			mount_node = holder
			var pad_h := clampf(pad_top_y - pad_bot_y, 0.20, 1.85)
			var pad := MeshInstance3D.new(); pad.mesh = eng_unit_box; pad.material_override = pylon_mat
			pad.scale = Vector3(0.68 if cnt >= 2 else 0.24, pad_h, 2.35)
			pad.position = Vector3(0.0, pad_h * 0.5, 0.0)
			holder.add_child(pad)
			if cnt >= 2:
				var tb_c := MeshInstance3D.new(); tb_c.mesh = ter_bar; tb_c.material_override = pylon_mat
				tb_c.scale = Vector3(0.76, 0.85, 0.88); tb_c.position = Vector3(0.0, 0.04, 0.0); holder.add_child(tb_c)
				var sh_c := maxf(0.08, pad_bot_y - ord_y)
				for sxx in [-sp_x_c, sp_x_c]:
					var clamp_c := MeshInstance3D.new(); clamp_c.mesh = eng_unit_box; clamp_c.material_override = pylon_mat
					clamp_c.scale = Vector3(0.09, sh_c, 1.25); clamp_c.position = Vector3(float(sxx), -sh_c * 0.5, 0.0)
					holder.add_child(clamp_c)
				wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
				wn1.scale = eff_sc; wn1.position = Vector3(-sp_x_c, ord_y - pad_bot_y, 0.0); holder.add_child(wn1)
				wn2 = MeshInstance3D.new(); wn2.mesh = wmeshes[skey]; wn2.material_override = wmats[skey]
				wn2.scale = eff_sc; wn2.position = Vector3( sp_x_c, ord_y - pad_bot_y, 0.0); holder.add_child(wn2)
			else:
				var sh_c1 := maxf(0.08, pad_bot_y - ord_y)
				var clamp_c1 := MeshInstance3D.new(); clamp_c1.mesh = eng_unit_box; clamp_c1.material_override = pylon_mat
				clamp_c1.scale = Vector3(0.10, sh_c1, 1.85); clamp_c1.position = Vector3(0.0, -sh_c1 * 0.5, 0.0)
				holder.add_child(clamp_c1)
				wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
				wn1.scale = eff_sc; wn1.position = Vector3(0.0, ord_y - pad_bot_y, 0.0); holder.add_child(wn1)
			emit_local = Vector3(lpos.x, ord_y, lpos.z)
		elif mkind == "pylon" and not is_internal:
			# Verify station lies directly beneath real wing chord (auto-nudge Z onto swept wing if off edge!)
			var q_chk := query_skin_bottom(spec, lpos.x - 0.22, lpos.x + 0.22, lpos.z - 0.65, lpos.z + 0.65, 2.4)
			if not bool(q_chk["found"]):
				var wsl := get_wing_slice(spec, lpos.x)
				if bool(wsl["ok"]):
					lpos.z = float(wsl["z_mid"])
					q_chk = query_skin_bottom(spec, lpos.x - 0.25, lpos.x + 0.25, lpos.z - 0.85, lpos.z + 0.85, 2.4)
			var rack_lat := (0.44 + ord_hx * 0.65) if cnt >= 3 else ((0.34 + ord_hx * 0.65) if cnt == 2 else (ord_hx * 0.62))
			var q_spn := query_skin_bottom(spec, lpos.x - rack_lat, lpos.x + rack_lat, lpos.z + ord_z0 * 0.92, lpos.z + ord_z1 * 0.92, 2.4)
			var att_y := float(q_chk["min_y"]) if bool(q_chk["found"]) else (float(q_spn["min_y"]) if bool(q_spn["found"]) else lpos.y)
			var min_y := float(q_spn["min_y"]) if bool(q_spn["found"]) else att_y
			var rack_extra := 0.14 if cnt >= 2 else 0.0
			var ord_y := minf(att_y - 0.42 - ord_top - rack_extra, min_y - 0.14 - ord_top)
			var mount_y := ord_y + ord_top + 0.04 + rack_extra
			var py_top_y := maxf(att_y + 0.08, mount_y + 0.34)
			var py_h := clampf(py_top_y - mount_y, 0.32, 1.75)

			var holder := Node3D.new(); holder.position = Vector3(lpos.x, mount_y, lpos.z); root.add_child(holder)
			mount_node = holder
			var py := MeshInstance3D.new(); py.mesh = pylon_mesh; py.material_override = pylon_mat
			var sy_py := py_h / py_h_raw
			py.scale = Vector3(0.84, sy_py, 0.86)
			py.position = Vector3(0.0, -py_aabb.position.y * sy_py, 0.0)
			holder.add_child(py)
			pylon_mount_y_by_x.append(Vector2(lpos.x, mount_y))

			if cnt >= 3:
				# Authentic Triple Ejector Rack (TER — A-10C 3x Mk-82 cluster, flush ejector sway-braces, zero weapon gap!)
				var sp3 := maxf(0.42, ord_hx + 0.10)
				var tb := MeshInstance3D.new(); tb.mesh = ter_bar; tb.material_override = pylon_mat
				tb.position = Vector3(0.0, -0.05, 0.0); holder.add_child(tb)
				var drop3 := maxf(0.08, mount_y - ord_y)
				for s3x in [-sp3, sp3]:
					var sw3 := MeshInstance3D.new(); sw3.mesh = eng_unit_box; sw3.material_override = pylon_mat
					sw3.scale = Vector3(0.08, drop3, 1.15); sw3.position = Vector3(float(s3x), -drop3 * 0.5, 0.0); holder.add_child(sw3)
				var drop3c := drop3 + ord_top * 1.15 + 0.04
				var sw3c := MeshInstance3D.new(); sw3c.mesh = eng_unit_box; sw3c.material_override = pylon_mat
				sw3c.scale = Vector3(0.10, drop3c, 1.25); sw3c.position = Vector3(0.0, -drop3c * 0.5, 0.0); holder.add_child(sw3c)
				wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
				wn1.scale = eff_sc; wn1.position = Vector3(-sp3, ord_y - mount_y, 0.0); holder.add_child(wn1)
				wn2 = MeshInstance3D.new(); wn2.mesh = wmeshes[skey]; wn2.material_override = wmats[skey]
				wn2.scale = eff_sc; wn2.position = Vector3( sp3, ord_y - mount_y, 0.0); holder.add_child(wn2)
				wn3 = MeshInstance3D.new(); wn3.mesh = wmeshes[skey]; wn3.material_override = wmats[skey]
				wn3.scale = eff_sc; wn3.position = Vector3(0.0, (ord_y - mount_y) - ord_top * 1.15 - 0.06, 0.0); holder.add_child(wn3)
			elif cnt == 2:
				# Dual ejector rack (APU-60-II / BRU-42 twin rack with flush sway-brace shoes!)
				var sp2 := maxf(0.32, ord_hx + 0.08)
				var tb := MeshInstance3D.new(); tb.mesh = ter_bar; tb.material_override = pylon_mat
				tb.scale = Vector3(0.76, 0.9, 0.88); tb.position = Vector3(0.0, -0.04, 0.0); holder.add_child(tb)
				var drop2 := maxf(0.08, mount_y - ord_y)
				for s2x in [-sp2, sp2]:
					var sw2 := MeshInstance3D.new(); sw2.mesh = eng_unit_box; sw2.material_override = pylon_mat
					sw2.scale = Vector3(0.085, drop2, 1.35); sw2.position = Vector3(float(s2x), -drop2 * 0.5, 0.0); holder.add_child(sw2)
				wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
				wn1.scale = eff_sc; wn1.position = Vector3(-sp2, ord_y - mount_y, 0.0); holder.add_child(wn1)
				wn2 = MeshInstance3D.new(); wn2.mesh = wmeshes[skey]; wn2.material_override = wmats[skey]
				wn2.scale = eff_sc; wn2.position = Vector3( sp2, ord_y - mount_y, 0.0); holder.add_child(wn2)
			else:
				# Slim central launcher rail shoe reaching straight to missile/bomb body spine (ZERO air gap!)
				var drop1 := maxf(0.08, mount_y - ord_y)
				var shoe := MeshInstance3D.new(); shoe.mesh = eng_unit_box; shoe.material_override = pylon_mat
				shoe.scale = Vector3(0.095, drop1, 1.85); shoe.position = Vector3(0.0, -drop1 * 0.5, 0.0); holder.add_child(shoe)
				wn1 = MeshInstance3D.new(); wn1.mesh = wmeshes[skey]; wn1.material_override = wmats[skey]
				wn1.scale = eff_sc; wn1.position = Vector3(0.0, ord_y - mount_y, 0.0); holder.add_child(wn1)
			emit_local = Vector3(lpos.x, ord_y, lpos.z)

		for wn_i in [wn1, wn2, wn3]:
			if wn_i != null:
				(wn_i as MeshInstance3D).set_instance_shader_parameter("wear_seed", randf())
		stations.append({
			"slot": skey, "side": side_i, "arm_x": lpos.x,
			"local_pos": emit_local,
			"mount_kind": mkind,
			"mount_node": mount_node,
			"external_tip": (mkind == "tip"),
			"node": wn1, "node_rack2": wn2, "node_rack3": wn3,
			"count": cnt, "max_count": cnt,
		})
	return stations


func _apply_aircraft_lod(
		root: Node3D, main_mi: MeshInstance3D, canopy_mi: MeshInstance3D, ext_tub: Node3D,
		wing_l_mesh: MeshInstance3D, wing_r_mesh: MeshInstance3D,
		ab_pivots: Array, noz_pivots: Array, noz_petal_groups: Array,
		gear_root: Node3D, cockpit_node: Node3D) -> void:
	var ab_set := {}
	for n in ab_pivots: ab_set[n] = true
	var noz_set := {}
	for n in noz_pivots: noz_set[n] = true
	var petal_set := {}
	for grp in noz_petal_groups:
		for n in grp: petal_set[n] = true
	var keep_full := {main_mi: true}
	if wing_l_mesh != null: keep_full[wing_l_mesh] = true
	if wing_r_mesh != null: keep_full[wing_r_mesh] = true
	if canopy_mi != null:
		canopy_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		canopy_mi.visibility_range_end = 1800.0
	_apply_aircraft_lod_rec(root, Basis.IDENTITY, 0, keep_full, canopy_mi, ext_tub, ab_set, noz_set, petal_set, gear_root, cockpit_node)


func _apply_aircraft_lod_rec(
		node: Node, parent_basis: Basis, zone: int,
		keep_full: Dictionary, canopy_mi: MeshInstance3D, ext_tub: Node3D,
		ab_set: Dictionary, noz_set: Dictionary, petal_set: Dictionary,
		gear_root: Node3D, cockpit_node: Node3D) -> void:
	# zone: 0=general, 1=ext_tub, 2=ab_plume, 3=petal, 4=nozzle, 5=gear
	if node == null or node == cockpit_node:
		return
	var cur_zone := zone
	if node == ext_tub: cur_zone = 1
	elif ab_set.has(node): cur_zone = 2
	elif petal_set.has(node): cur_zone = 3
	elif noz_set.has(node): cur_zone = 4
	elif node == gear_root: cur_zone = 5

	var cur_basis := parent_basis
	if node is Node3D:
		cur_basis = parent_basis * (node as Node3D).transform.basis

	if node is MeshInstance3D and not keep_full.has(node) and node != canopy_mi:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var aabb_sz := mi.mesh.get_aabb().size
			var sx := (cur_basis.x * aabb_sz.x).length()
			var sy := (cur_basis.y * aabb_sz.y).length()
			var sz := (cur_basis.z * aabb_sz.z).length()
			var max_dim := maxf(sx, maxf(sy, sz))
			var min_dim := minf(sx, minf(sy, sz))
			var vol := sx * sy * sz
			match cur_zone:
				1: # External cockpit tub / pilot seat / HUD glass
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.visibility_range_end = 260.0
				2: # Afterburner exhaust plumes (visible from BVR!)
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.visibility_range_end = 14000.0
				3: # Nozzle iris petals & F-22 2D TVC paddles
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.visibility_range_end = 1600.0 if max_dim >= 1.30 else 520.0
				4: # Nozzle internal rings, flameholders, spray bars, actuators
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.visibility_range_end = 280.0 if max_dim < 1.35 else 2200.0
				5: # Detailed War Thunder landing gear
					if max_dim < 0.75 or min_dim < 0.08:
						mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						mi.visibility_range_end = 360.0
					else:
						mi.visibility_range_end = 1200.0
				_: # Fan blades, collars, plugs, pylons, shoes, control surfaces, missiles, bombs
					if max_dim < 1.15:
						mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						mi.visibility_range_end = 380.0
					elif max_dim < 2.2:
						if min_dim < 0.14 or vol < 0.16:
							mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						mi.visibility_range_end = 1400.0
					else:
						if min_dim < 0.12 or vol < 0.16:
							mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						mi.visibility_range_end = 2600.0
	for ch in node.get_children():
		_apply_aircraft_lod_rec(ch, cur_basis, cur_zone, keep_full, canopy_mi, ext_tub, ab_set, noz_set, petal_set, gear_root, cockpit_node)


static func exp_smooth(cur: float, tgt: float, rate: float, dt: float) -> float:
	return lerpf(cur, tgt, 1.0 - exp(-rate * dt))


func sync_jet_visuals(j: AircraftSpecs.Jet, dt: float, is_cockpit_cam: bool = false, cam_dist_sq: float = 0.0) -> void:
	if j.root == null or not is_instance_valid(j.root):
		return
	j.root.position = j.pos
	j.root.basis = j.rot

	# Fast BVR visual path for distant airborne AI jets (> 520 m): skips sub-pixel petals, TVC & control hinges!
	if not j.is_player and cam_dist_sq > 270400.0 and not j.gear_down and j.gear_anim <= 0.025 and j.state != "servicing":
		var eng_on_far := j.throttle > 0.16 and j.state != "dying" and j.sub_engine > 0.08
		if eng_on_far and cam_dist_sq < 196000000.0:
			var fl_l := 0.22 + j.throttle * 0.54 + (0.86 if j.afterburner else 0.0)
			var fl_r := 1.14 if j.afterburner else 0.74
			for fpiv in j.ab_pivots:
				var fp: Node3D = fpiv
				if not fp.visible: fp.visible = true
				fp.scale = Vector3(fl_r, fl_r, fl_l)
		else:
			for fpiv in j.ab_pivots:
				var fp: Node3D = fpiv
				if fp.visible: fp.visible = false
		if j.gear_node != null and j.gear_node.visible:
			j.gear_node.visible = false
		if j.chute_node != null and j.chute_node.visible:
			j.chute_node.visible = false
		if j.airbrake_node != null and j.airbrake_node.visible:
			j.airbrake_node.visible = false
		if cam_dist_sq < 6760000.0:
			j.sync_station_visuals()
		return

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
		var cobra_boost := 1.48 if j.cobra_phase == 1 else (1.18 if j.cobra_phase == 2 else 1.0)
		var c_jiggle := sin(Time.get_ticks_msec() * 0.042) * 2.2 if j.cobra_phase == 2 else 0.0
		tvc_pitch_deg = clampf(-j.ctrl_elv_anim * 19.5 * cobra_boost + c_jiggle, -24.0, 24.0)
		tvc_yaw_deg = clampf(j.ctrl_rud_anim * 12.0, -14.0, 14.0)

	for npiv in j.noz_pivots:
		var np: Node3D = npiv
		np.rotation_degrees.x = exp_smooth(np.rotation_degrees.x, tvc_pitch_deg, 16.0, dt)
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

	# Retractable 3-strut landing gear (with swinging red-rimmed bay doors, oleo compression & spinning wheels!)
	var tgt_gear := 1.0 if j.gear_down else 0.0
	j.gear_anim = exp_smooth(j.gear_anim, tgt_gear, 4.2, dt)
	j.gear_node.visible = j.gear_anim > 0.025 and (not is_cockpit_cam or not j.is_player)
	if j.gear_node.visible:
		var retract_t := 1.0 - j.gear_anim
		var on_gnd := (j.state == "runway" or j.state == "servicing")
		var door_t := clampf((retract_t - 0.55) / 0.45, 0.0, 1.0) # Doors stay open until strut tucks in!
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
			var lo_n = gp.get("lower", null)
			if lo_n != null and is_instance_valid(lo_n):
				var comp_y: float = 0.12 if (on_gnd and j.gear_anim > 0.92) else 0.0
				(lo_n as Node3D).position.y = lerpf((lo_n as Node3D).position.y, comp_y, clampf(dt * 8.0, 0.0, 1.0))
			for dp_d in gp.get("doors", []):
				var dpn: Node3D = dp_d["node"]
				if dpn != null and is_instance_valid(dpn):
					dpn.rotation_degrees.z = lerpf(float(dp_d["open_z"]), float(dp_d["closed_z"]), door_t)
			if on_gnd and j.speed > 0.5:
				var wr_v: float = maxf(0.25, float(gp.get("wr", 0.65)))
				var d_ang: float = -(j.speed / wr_v) * dt
				for wn in gp.get("wheels", []):
					if wn != null and is_instance_valid(wn):
						(wn as Node3D).rotation.x += d_ang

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


# ---------- War Thunder Detailed Landing Gear Helpers (100% shared unit meshes!) ----------
func _gear_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3, rot_deg: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_detailed_wheel(parent: Node3D, pos: Vector3, wr: float, width_mul: float, out_sign: float, hub_mat: Material) -> Node3D:
	var wp := Node3D.new()
	wp.position = pos
	parent.add_child(wp)
	# Main aviation rubber tire torus (outer radius = wr) + 3 subtle circumferential tread rib bands
	_gear_part(wp, gear_tire_torus, tire_mat, Vector3.ZERO, Vector3(wr, wr * width_mul, wr), Vector3(0.0, 0.0, 90.0))
	for ti in [-0.14, 0.0, 0.14]:
		_gear_part(wp, gear_tread_torus, gear_dark_mat, Vector3(float(ti) * wr * width_mul, 0.0, 0.0), Vector3(wr * 0.992, wr * 0.12, wr * 0.992), Vector3(0.0, 0.0, 90.0))
	# Recessed deep alloy wheel hub barrel + outer lip rim (Soviet dark-green or USAF satin white!)
	var hw: float = wr * 0.56 * width_mul
	_gear_part(wp, eng_unit_cyl, hub_mat, Vector3.ZERO, Vector3(wr * 0.50, hw, wr * 0.50), Vector3(0.0, 0.0, 90.0))
	_gear_part(wp, eng_unit_thin_torus, hub_mat, Vector3(out_sign * hw * 0.44, 0.0, 0.0), Vector3(wr * 0.50, wr * 0.22, wr * 0.50), Vector3(0.0, 0.0, 90.0))
	_gear_part(wp, eng_unit_cyl, gear_dark_mat, Vector3(out_sign * hw * 0.48, 0.0, 0.0), Vector3(wr * 0.36, 0.035, wr * 0.36), Vector3(0.0, 0.0, 90.0))
	# 8 radial alloy spoke lug bolts around the wheel hub face
	for bi in range(8):
		var ba: float = float(bi) * (TAU / 8.0)
		var by: float = sin(ba) * wr * 0.28
		var bz: float = cos(ba) * wr * 0.28
		_gear_part(wp, eng_unit_cyl, gear_metal_mat, Vector3(out_sign * (hw * 0.50 + 0.012), by, bz), Vector3(wr * 0.045, 0.04, wr * 0.045), Vector3(0.0, 0.0, 90.0))
	# Central forged axle grease cap nut
	_gear_part(wp, eng_unit_cyl, gear_metal_mat, Vector3(out_sign * (hw * 0.50 + 0.02), 0.0, 0.0), Vector3(wr * 0.13, 0.09, wr * 0.13), Vector3(0.0, 0.0, 90.0))
	# Inner ventilated carbon-steel disc brake rotor
	_gear_part(wp, eng_unit_cyl, gear_brake_mat, Vector3(-out_sign * hw * 0.46, 0.0, 0.0), Vector3(wr * 0.43, wr * 0.08, wr * 0.43), Vector3(0.0, 0.0, 90.0))
	return wp
