class_name WorldBuilder
extends RefCounted

# ============================================================================
# War Thunder Medium-Target World & Environment Builder
# - 38x38 km tactical multi-biome terrain with analytic normals & flat airfields
# - Central mountain ridge spine + 2 low-altitude canyon passes for terrain masking
# - Winding valley river + seamless 68x68 km animated ocean
# - True raymarched Line-of-Sight (LOS) terrain masking for SAM/AA/radar
# - MultiMesh instanced pine forests (thousands of trees, 2 draw calls!)
# - Detailed military airfields (HAS shelters, markings, taxiway, ATC, fuel depot)
# - Animated split ZSU-23-4 AAA («зенитки») & BUK-M2 SAM fire positions
# ============================================================================

const BASE_RU := AircraftSpecs.BASE_RU
const BASE_US := AircraftSpecs.BASE_US
const TERRAIN_SIZE := 38000.0
const AIRFIELD_ELEV := 18.0


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func terrain_height(wx: float, wz: float) -> float:
	# Completely flat plateau around both airfields (ZERO runway-hill clipping!)
	var d_ru := Vector2(wx - BASE_RU.x, wz - BASE_RU.z).length()
	var d_us := Vector2(wx - BASE_US.x, wz - BASE_US.z).length()
	var flat_mask := _smoothstep(1750.0, 3250.0, minf(d_ru, d_us))

	# Base rolling hills & valley undulations
	var h := (
		sin(wx * 0.00042 + 0.4) * cos(wz * 0.00046 - 0.3) * 265.0 +
		sin(wx * 0.00115 - wz * 0.00095) * 115.0 +
		cos(wx * 0.00022 + wz * 0.00026) * 185.0 +
		sin(wx * 0.0024 + wz * 0.0021) * 38.0 +
		145.0
	)

	# Dramatic central mountain ridge spine (x ~ 0, peaks up to ~820m, snow-capped!)
	var ridge_x := wx + sin(wz * 0.00048) * 1100.0
	var ridge_env := exp(-(ridge_x * ridge_x) / (2600.0 * 2600.0))
	var ridge_peaks := (0.62 + 0.38 * absf(sin(wz * 0.00085 + wx * 0.00035))) * 590.0
	# Two tactical low-altitude canyon passes through the central ridge!
	var pass_n := exp(-pow((wz + 2600.0) / 820.0, 2.0))
	var pass_s := exp(-pow((wz - 650.0) / 760.0, 2.0))
	var pass_cut := 1.0 - clampf(pass_n * 0.84 + pass_s * 0.80, 0.0, 0.86)
	h += ridge_env * ridge_peaks * pass_cut

	# Northern high alpine massif
	if wz < -4800.0:
		var north_t := clampf((-4800.0 - wz) / 6500.0, 0.0, 1.0)
		var north_p := (0.55 + 0.45 * sin(wx * 0.00072) * cos(wz * 0.00068)) * 520.0
		h += north_t * north_p

	# Flanking tactical foothill ridges near forward bases (block ground radar!)
	var fh_l := exp(-(pow((wx + 5800.0) / 1400.0, 2.0) + pow((wz - 1400.0) / 1800.0, 2.0))) * 290.0
	var fh_r := exp(-(pow((wx - 5800.0) / 1400.0, 2.0) + pow((wz + 1400.0) / 1800.0, 2.0))) * 290.0
	h += fh_l + fh_r

	# Winding valley river channel emptying into the southern coastal bay
	var river_x := sin(wz * 0.00044) * 2400.0 - 900.0
	var d_riv := absf(wx - river_x)
	if wz > -5500.0:
		var riv_mask := (1.0 - _smoothstep(95.0, 420.0, d_riv)) * _smoothstep(-5500.0, -2200.0, wz)
		h = lerpf(h, -9.0, riv_mask * 0.90)

	# Southern coastal bay & open ocean (smooth shoreline slope)
	if wz > 3600.0:
		h -= (wz - 3600.0) * 0.145
		# Scenic offshore island peaks
		var isl := exp(-(pow((wx - 3200.0) / 1200.0, 2.0) + pow((wz - 8200.0) / 1100.0, 2.0))) * 460.0
		h += isl

	var raw_h := maxf(-85.0, h)
	return lerpf(AIRFIELD_ELEV, raw_h, flat_mask)


static func terrain_normal(wx: float, wz: float, eps: float = 18.0) -> Vector3:
	var hx0 := terrain_height(wx - eps, wz)
	var hx1 := terrain_height(wx + eps, wz)
	var hz0 := terrain_height(wx, wz - eps)
	var hz1 := terrain_height(wx, wz + eps)
	return Vector3(hx0 - hx1, 2.0 * eps, hz0 - hz1).normalized()


static func has_terrain_los(a: Vector3, b: Vector3, steps: int = 16, clearance: float = 4.0) -> bool:
	# Raymarch heightfield between a and b — hills & mountain ridges block AA/SAM/radar!
	var dist := a.distance_to(b)
	if dist < 120.0:
		return true
	var n := clampi(int(dist / 380.0), 6, steps)
	var inv_n := 1.0 / float(n)
	for i in range(1, n):
		var t := float(i) * inv_n
		var p := a.lerp(b, t)
		if p.y < terrain_height(p.x, p.z) + clearance:
			return false
	return true


static func _seg_dist_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / maxf(0.001, ba.dot(ba)), 0.0, 1.0)
	return (pa - ba * h).length()


static func build_world(
	world_root: Node3D,
	tex_cache: Dictionary,
	mesh_cache: Dictionary,
	ground_rig: Dictionary,
	settings: SettingsManager,
	selected_faction: String
) -> Dictionary:
	for ch in world_root.get_children():
		world_root.remove_child(ch)
		ch.queue_free()

	var radar_dishes: Array = []
	var cloud_centers: Array = []
	var cloud_nodes: Array = []
	var ground_targets: Array = []

	# 1. Multi-biome smooth terrain mesh with analytic normals!
	var segs := 96 if settings.terrain_detail == 0 else (136 if settings.terrain_detail == 1 else 172)
	var half := TERRAIN_SIZE * 0.5
	var step := TERRAIN_SIZE / float(segs)
	var verts_count := (segs + 1) * (segs + 1)
	var v_arr := PackedVector3Array(); v_arr.resize(verts_count)
	var n_arr := PackedVector3Array(); n_arr.resize(verts_count)
	var uv_arr := PackedVector2Array(); uv_arr.resize(verts_count)

	for iz in range(segs + 1):
		var wz := -half + float(iz) * step
		var row := iz * (segs + 1)
		for ix in range(segs + 1):
			var wx := -half + float(ix) * step
			var idx := row + ix
			v_arr[idx] = Vector3(wx, terrain_height(wx, wz), wz)
			n_arr[idx] = terrain_normal(wx, wz, step * 0.45)
			uv_arr[idx] = Vector2(float(ix), float(iz)) * 0.5

	var idx_arr := PackedInt32Array()
	idx_arr.resize(segs * segs * 6)
	var wi := 0
	for iz in range(segs):
		var r0 := iz * (segs + 1)
		var r1 := (iz + 1) * (segs + 1)
		for ix in range(segs):
			var i00 := r0 + ix
			var i10 := i00 + 1
			var i01 := r1 + ix
			var i11 := i01 + 1
			idx_arr[wi] = i00; idx_arr[wi + 1] = i10; idx_arr[wi + 2] = i01
			idx_arr[wi + 3] = i10; idx_arr[wi + 4] = i11; idx_arr[wi + 5] = i01
			wi += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v_arr
	arrays[Mesh.ARRAY_NORMAL] = n_arr
	arrays[Mesh.ARRAY_TEX_UV] = uv_arr
	arrays[Mesh.ARRAY_INDEX] = idx_arr
	var t_mesh := ArrayMesh.new()
	t_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Generate tangents quickly via SurfaceTool
	var tst := SurfaceTool.new()
	tst.create_from(t_mesh, 0)
	tst.generate_tangents()

	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "Terrain"
	terrain_mi.mesh = tst.commit()
	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain_wt.gdshader")
	terrain_mat.set_shader_parameter("detail_diff", tex_cache["terrain_diff_4k"])
	terrain_mat.set_shader_parameter("detail_nor", tex_cache["terrain_nor_4k"])
	terrain_mat.set_shader_parameter("detail_rough", tex_cache["terrain_rough_4k"])
	terrain_mat.set_shader_parameter("base_ru_xz", Vector2(BASE_RU.x, BASE_RU.z))
	terrain_mat.set_shader_parameter("base_us_xz", Vector2(BASE_US.x, BASE_US.z))
	terrain_mi.material_override = terrain_mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(terrain_mi)

	# 2. Seamless 68x68 km animated ocean plane (no cutoff edge anywhere!)
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var pm := PlaneMesh.new()
	pm.size = Vector2(68000.0, 68000.0)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	ocean.mesh = pm
	var ocean_mat := ShaderMaterial.new()
	ocean_mat.shader = load("res://shaders/ocean.gdshader")
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.position.y = 0.0
	world_root.add_child(ocean)

	# 3. MultiMesh Instanced Pine Forests (thousands of 3D trees in 2 GPU draw calls!)
	_build_instanced_forests(world_root, settings.terrain_detail)

	# 4. Soft Volumetric-Look Layered Cumulus Clouds
	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = load("res://shaders/cloud_soft.gdshader")
	var c_mesh := SphereMesh.new()
	c_mesh.radius = 240.0; c_mesh.height = 145.0; c_mesh.radial_segments = 16; c_mesh.rings = 10
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612
	var c_count := 64 if settings.weather == "storm" else (34 if settings.terrain_detail == 0 else 48)
	for i in range(c_count):
		var cg := Node3D.new()
		var cpos := Vector3(rng.randf_range(-14500.0, 14500.0), rng.randf_range(1680.0, 3150.0), rng.randf_range(-13500.0, 13500.0))
		cg.position = cpos
		cloud_centers.append(cpos)
		var puffs := rng.randi_range(3, 5)
		for k in range(puffs):
			var cm := MeshInstance3D.new()
			cm.mesh = c_mesh
			cm.material_override = cloud_mat
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := (float(k) / float(puffs)) * TAU + rng.randf_range(-0.3, 0.3)
			var rad := 0.0 if k == 0 else rng.randf_range(160.0, 310.0)
			cm.position = Vector3(cos(ang) * rad, rng.randf_range(-32.0, 48.0), sin(ang) * rad)
			var sx := rng.randf_range(1.3, 2.3) if k == 0 else rng.randf_range(0.95, 1.75)
			var sy := rng.randf_range(0.65, 1.05) if k == 0 else rng.randf_range(0.48, 0.85)
			cm.scale = Vector3(sx, sy, rng.randf_range(1.0, 1.9))
			cg.add_child(cm)
		world_root.add_child(cg)
		cloud_nodes.append(cg)

	# 5. Detailed Military Airfields (RU & US)
	_build_airfields(world_root, tex_cache, radar_dishes, ground_targets)

	# 6. Forward Military Depots + Sandbagged Animated AAA («зенитки») & SAM Emplacements!
	_spawn_ground_forces(world_root, tex_cache, mesh_cache, ground_rig, ground_targets)

	# 7. ILS Glideslope Corridor Gates at player home airfield
	var ils_gates := _build_ils_gates(world_root, selected_faction)

	# 8. 3D CCIP Bomb Impact Reticle
	var ccip_node := Node3D.new()
	ccip_node.visible = false
	var ccip_ring := MeshInstance3D.new()
	var ct := TorusMesh.new(); ct.inner_radius = 26.0; ct.outer_radius = 33.0; ct.rings = 32; ct.ring_segments = 8
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.20, 1.0, 0.48, 0.88)
	cmat.emission_enabled = true; cmat.emission = Color(0.16, 0.98, 0.44); cmat.emission_energy_multiplier = 4.0
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ccip_ring.mesh = ct; ccip_ring.material_override = cmat
	ccip_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ccip_node.add_child(ccip_ring)
	world_root.add_child(ccip_node)

	return {
		"terrain_mat": terrain_mat,
		"ocean_mat": ocean_mat,
		"cloud_mat": cloud_mat,
		"radar_dishes": radar_dishes,
		"cloud_centers": cloud_centers,
		"cloud_nodes": cloud_nodes,
		"ground_targets": ground_targets,
		"ils_gates": ils_gates,
		"ccip_marker": ccip_node,
	}


static func _build_pine_crown_mesh() -> ArrayMesh:
	# Clean 3-tier layered evergreen conifer crown (smooth natural silhouette)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := [
		[4.5, 13.5, 6.2],
		[10.0, 20.5, 4.7],
		[16.0, 27.0, 3.0],
	]
	var segs := 6
	for td in tiers:
		var y0: float = td[0]; var y1: float = td[1]; var r: float = td[2]
		var apex := Vector3(0.0, y1, 0.0)
		for s in range(segs):
			var a0 := (float(s) / segs) * TAU
			var a1 := (float(s + 1) / segs) * TAU
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(apex)
	st.generate_normals()
	return st.commit()


static func _build_instanced_forests(world_root: Node3D, detail_level: int) -> void:
	var target_count := 1600 if detail_level == 0 else (3000 if detail_level == 1 else 4600)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90412
	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	var r_pts := [
		Vector2(BASE_RU.x + 300.0, BASE_RU.z),
		Vector2(-3200.0, -1400.0),
		Vector2(0.0, -2600.0),
		Vector2(3400.0, 750.0),
		Vector2(BASE_US.x - 300.0, BASE_US.z),
	]

	var attempts := target_count * 4
	for _a in range(attempts):
		if xforms.size() >= target_count:
			break
		var wx := rng.randf_range(-14800.0, 14800.0)
		var wz := rng.randf_range(-11500.0, 5200.0)
		# Keep well clear of both airfields
		var p2 := Vector2(wx, wz)
		if p2.distance_to(Vector2(BASE_RU.x, BASE_RU.z)) < 1650.0:
			continue
		if p2.distance_to(Vector2(BASE_US.x, BASE_US.z)) < 1650.0:
			continue
		# Cluster naturally into organic forest groves
		var grove := sin(wx * 0.00095) * cos(wz * 0.00092) + sin((wx + wz) * 0.0017) * 0.5
		if grove < -0.15 and rng.randf() < 0.82:
			continue
		var h := terrain_height(wx, wz)
		if h < 24.0 or h > 410.0:
			continue
		var n := terrain_normal(wx, wz, 18.0)
		if n.y < 0.80:
			continue
		# Clear road corridor
		var near_road := false
		for ri in range(r_pts.size() - 1):
			if _seg_dist_2d(p2, r_pts[ri], r_pts[ri + 1]) < 260.0:
				near_road = true; break
		if near_road:
			continue

		var sc := rng.randf_range(0.85, 1.85)
		var yaw := rng.randf_range(0.0, TAU)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.24), sc))
		xforms.append(Transform3D(b, Vector3(wx, h - 1.2, wz)))
		var g_var := rng.randf_range(0.80, 1.18)
		colors.append(Color(0.11 * g_var, 0.21 * g_var, 0.095 * g_var))

	if xforms.is_empty():
		return

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _build_pine_crown_mesh()
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])

	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.92
	fmat.metallic = 0.0
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Forests"
	mmi.multimesh = mm
	mmi.material_override = fmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mmi)

	# Matching brown trunks in 1 extra MultiMesh draw call (only visible low-altitude)
	var t_mm := MultiMesh.new()
	t_mm.transform_format = MultiMesh.TRANSFORM_3D
	var trunk_cyl := CylinderMesh.new()
	trunk_cyl.top_radius = 0.65; trunk_cyl.bottom_radius = 1.05; trunk_cyl.height = 8.0; trunk_cyl.radial_segments = 5
	t_mm.mesh = trunk_cyl
	t_mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		var xf := xforms[i]
		xf.origin.y += 3.2
		t_mm.set_instance_transform(i, xf)
	var tr_mat := StandardMaterial3D.new()
	tr_mat.albedo_color = Color(0.22, 0.16, 0.11); tr_mat.roughness = 0.95
	var t_mmi := MultiMeshInstance3D.new()
	t_mmi.name = "ForestTrunks"
	t_mmi.multimesh = t_mm
	t_mmi.material_override = tr_mat
	t_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t_mmi.visibility_range_end = 5200.0
	world_root.add_child(t_mmi)


static func _build_arched_shelter_mesh() -> ArrayMesh:
	# Curved hardened aircraft shelter (HAS) arch instead of a raw rotated cylinder!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var w := 42.0; var h := 26.0; var l := 72.0
	for s in range(segs):
		var a0 := (float(s) / segs) * PI
		var a1 := (float(s + 1) / segs) * PI
		var x0 := cos(a0) * w * 0.5; var y0 := sin(a0) * h
		var x1 := cos(a1) * w * 0.5; var y1 := sin(a1) * h
		var p00 := Vector3(x0, y0, -l * 0.5); var p10 := Vector3(x1, y1, -l * 0.5)
		var p01 := Vector3(x0, y0,  l * 0.5); var p11 := Vector3(x1, y1,  l * 0.5)
		st.set_uv(Vector2(float(s) / segs * 3.0, 0.0)); st.add_vertex(p00)
		st.set_uv(Vector2(float(s + 1) / segs * 3.0, 0.0)); st.add_vertex(p10)
		st.set_uv(Vector2(float(s + 1) / segs * 3.0, 3.0)); st.add_vertex(p11)
		st.set_uv(Vector2(float(s) / segs * 3.0, 0.0)); st.add_vertex(p00)
		st.set_uv(Vector2(float(s + 1) / segs * 3.0, 3.0)); st.add_vertex(p11)
		st.set_uv(Vector2(float(s) / segs * 3.0, 3.0)); st.add_vertex(p01)
		# Back blast wall
		var bc := Vector3(0.0, 0.0, -l * 0.5)
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bc)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p10)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p00)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _build_airfields(world_root: Node3D, tex_cache: Dictionary, radar_dishes: Array, ground_targets: Array) -> void:
	var asph_mat := StandardMaterial3D.new()
	asph_mat.albedo_texture = tex_cache["asphalt_diff_4k"]
	asph_mat.albedo_color = Color(0.46, 0.48, 0.52)
	asph_mat.normal_enabled = true; asph_mat.normal_texture = tex_cache["asphalt_nor_4k"]
	asph_mat.roughness_texture = tex_cache["asphalt_rough_4k"]
	asph_mat.roughness = 0.86
	asph_mat.uv1_scale = Vector3(2.0, 28.0, 1.0)

	var concrete_mat := StandardMaterial3D.new()
	concrete_mat.albedo_texture = tex_cache["asphalt_diff_4k"]
	concrete_mat.albedo_color = Color(0.62, 0.64, 0.63)
	concrete_mat.normal_enabled = true; concrete_mat.normal_texture = tex_cache["asphalt_nor_4k"]
	concrete_mat.roughness = 0.88
	concrete_mat.uv1_scale = Vector3(6.0, 12.0, 1.0)

	var paint_white := StandardMaterial3D.new()
	paint_white.albedo_color = Color(0.90, 0.90, 0.86); paint_white.roughness = 0.78

	var paint_yellow := StandardMaterial3D.new()
	paint_yellow.albedo_color = Color(0.92, 0.76, 0.22); paint_yellow.roughness = 0.75

	var has_mat := StandardMaterial3D.new()
	has_mat.albedo_texture = tex_cache["metal_diff_4k"]
	has_mat.albedo_color = Color(0.46, 0.49, 0.44)
	has_mat.normal_enabled = true; has_mat.normal_texture = tex_cache["metal_nor_4k"]
	has_mat.metallic = 0.32; has_mat.roughness = 0.68
	has_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_color = Color(0.66, 0.67, 0.65); tower_mat.roughness = 0.76; tower_mat.metallic = 0.12

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.14, 0.28, 0.36); glass_mat.metallic = 0.45; glass_mat.roughness = 0.08

	var fuel_mat := StandardMaterial3D.new()
	fuel_mat.albedo_color = Color(0.84, 0.85, 0.83); fuel_mat.metallic = 0.35; fuel_mat.roughness = 0.44

	var light_amber := StandardMaterial3D.new()
	light_amber.albedo_color = Color(1.0, 0.92, 0.45); light_amber.emission_enabled = true
	light_amber.emission = Color(1.0, 0.84, 0.22); light_amber.emission_energy_multiplier = 3.2

	var light_green := StandardMaterial3D.new()
	light_green.albedo_color = Color(0.25, 1.0, 0.48); light_green.emission_enabled = true
	light_green.emission = Color(0.20, 0.98, 0.45); light_green.emission_energy_multiplier = 3.8

	var light_red := StandardMaterial3D.new()
	light_red.albedo_color = Color(1.0, 0.24, 0.20); light_red.emission_enabled = true
	light_red.emission = Color(1.0, 0.20, 0.16); light_red.emission_energy_multiplier = 4.2

	var has_mesh := _build_arched_shelter_mesh()
	var l_sph := SphereMesh.new(); l_sph.radius = 1.15; l_sph.height = 2.3; l_sph.radial_segments = 8; l_sph.rings = 4

	for pair in [["RU", BASE_RU], ["US", BASE_US]]:
		var fac: String = pair[0]
		var bp: Vector3 = pair[1]
		var bg := Node3D.new()
		bg.name = "Airfield_" + fac
		var gy := AIRFIELD_ELEV + 0.6
		bg.position = Vector3(bp.x, gy, bp.z)
		world_root.add_child(bg)

		# Main 2,400 m x 110 m runway (surface top is at y = gy + 2.0)
		var rwy := MeshInstance3D.new()
		var rb := BoxMesh.new(); rb.size = Vector3(114.0, 4.0, 2400.0)
		rwy.mesh = rb; rwy.material_override = asph_mat; bg.add_child(rwy)

		# Parallel taxiway & concrete parking apron
		var taxi := MeshInstance3D.new()
		var txb := BoxMesh.new(); txb.size = Vector3(44.0, 3.6, 2200.0)
		taxi.mesh = txb; taxi.material_override = concrete_mat; taxi.position = Vector3(135.0, -0.1, 0.0)
		bg.add_child(taxi)
		for cz in [-980.0, 0.0, 980.0]:
			var conn := MeshInstance3D.new()
			var cnb := BoxMesh.new(); cnb.size = Vector3(85.0, 3.6, 38.0)
			conn.mesh = cnb; conn.material_override = concrete_mat; conn.position = Vector3(82.0, -0.1, cz)
			bg.add_child(conn)
		var apron := MeshInstance3D.new()
		var apb := BoxMesh.new(); apb.size = Vector3(150.0, 3.5, 980.0)
		apron.mesh = apb; apron.material_override = concrete_mat; apron.position = Vector3(220.0, -0.15, 0.0)
		bg.add_child(apron)

		# Crisp dashed runway centerline + threshold piano keys + edge lines
		var dash_m := BoxMesh.new(); dash_m.size = Vector3(2.8, 0.16, 48.0)
		for dz in range(-1020, 1021, 95):
			var dm := MeshInstance3D.new(); dm.mesh = dash_m; dm.material_override = paint_white
			dm.position = Vector3(0.0, 2.04, float(dz)); bg.add_child(dm)
		var key_m := BoxMesh.new(); key_m.size = Vector3(4.2, 0.16, 56.0)
		for end_z in [-1145.0, 1145.0]:
			for kx in [-40.0, -30.0, -20.0, -10.0, 10.0, 20.0, 30.0, 40.0]:
				var km := MeshInstance3D.new(); km.mesh = key_m; km.material_override = paint_white
				km.position = Vector3(kx, 2.04, end_z); bg.add_child(km)
		var edge_m := BoxMesh.new(); edge_m.size = Vector3(1.8, 0.16, 2360.0)
		for ex in [-51.0, 51.0]:
			var em := MeshInstance3D.new(); em.mesh = edge_m; em.material_override = paint_white
			em.position = Vector3(ex, 2.04, 0.0); bg.add_child(em)
		var tline_m := BoxMesh.new(); tline_m.size = Vector3(1.4, 0.16, 2140.0)
		var tlm := MeshInstance3D.new(); tlm.mesh = tline_m; tlm.material_override = paint_yellow
		tlm.position = Vector3(135.0, 1.74, 0.0); bg.add_child(tlm)

		# Runway edge lights + green threshold bars + red stopway bar + approach strobes
		for lz in range(-1140, 1141, 190):
			for sx in [-60.0, 60.0]:
				var lm := MeshInstance3D.new(); lm.mesh = l_sph; lm.material_override = light_amber
				lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lm.position = Vector3(sx, 3.2, float(lz)); bg.add_child(lm)
		for tx in [-42.0, -21.0, 0.0, 21.0, 42.0]:
			var lg := MeshInstance3D.new(); lg.mesh = l_sph; lg.material_override = light_green
			lg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lg.position = Vector3(tx, 3.2, 1198.0); bg.add_child(lg)
			var lr := MeshInstance3D.new(); lr.mesh = l_sph; lr.material_override = light_red
			lr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lr.position = Vector3(tx, 3.2, -1198.0); bg.add_child(lr)

		# 5 Curved Hardened Aircraft Shelters (HAS)
		for hi in range(-2, 3):
			var hm := MeshInstance3D.new()
			hm.mesh = has_mesh; hm.material_override = has_mat
			hm.rotation_degrees.y = -90.0
			hm.position = Vector3(240.0, 1.5, float(hi) * 185.0)
			bg.add_child(hm)

		# Multi-tier ATC Control Tower with tinted glass cab + roof red beacon
		var t_base := MeshInstance3D.new()
		var tbc := CylinderMesh.new(); tbc.top_radius = 12.0; tbc.bottom_radius = 16.0; tbc.height = 56.0; tbc.radial_segments = 8
		t_base.mesh = tbc; t_base.material_override = tower_mat; t_base.position = Vector3(-138.0, 28.0, -120.0)
		bg.add_child(t_base)
		var t_cab := MeshInstance3D.new()
		var tcc := CylinderMesh.new(); tcc.top_radius = 19.0; tcc.bottom_radius = 15.0; tcc.height = 14.0; tcc.radial_segments = 8
		t_cab.mesh = tcc; t_cab.material_override = glass_mat; t_cab.position = Vector3(-138.0, 62.0, -120.0)
		bg.add_child(t_cab)
		var t_roof := MeshInstance3D.new()
		var trc := CylinderMesh.new(); trc.top_radius = 20.5; trc.bottom_radius = 19.5; trc.height = 3.5; trc.radial_segments = 8
		t_roof.mesh = trc; t_roof.material_override = tower_mat; t_roof.position = Vector3(-138.0, 70.5, -120.0)
		bg.add_child(t_roof)
		var beacon := MeshInstance3D.new()
		beacon.mesh = l_sph; beacon.material_override = light_red; beacon.position = Vector3(-138.0, 88.0, -120.0)
		beacon.scale = Vector3(2.2, 2.2, 2.2)
		bg.add_child(beacon)

		# Spinning primary surveillance radar lattice atop ATC tower
		var dish := Node3D.new()
		dish.position = Vector3(-138.0, 78.0, -120.0)
		bg.add_child(dish)
		var d_bar := MeshInstance3D.new()
		var dbm := BoxMesh.new(); dbm.size = Vector3(32.0, 8.5, 2.8)
		d_bar.mesh = dbm; d_bar.material_override = paint_white
		dish.add_child(d_bar)
		var d_mast := MeshInstance3D.new()
		var dmm := CylinderMesh.new(); dmm.top_radius = 1.6; dmm.bottom_radius = 2.4; dmm.height = 9.0
		d_mast.mesh = dmm; d_mast.material_override = tower_mat; d_mast.position = Vector3(0.0, -4.5, 0.0)
		dish.add_child(d_mast)
		radar_dishes.append(dish)

		# Geodesic white Radome golfball next to tower
		var dome := MeshInstance3D.new()
		var d_sph := SphereMesh.new(); d_sph.radius = 18.0; d_sph.height = 36.0; d_sph.radial_segments = 16; d_sph.rings = 10
		dome.mesh = d_sph; dome.material_override = paint_white; dome.position = Vector3(-195.0, 22.0, -240.0)
		bg.add_child(dome)

		# Airfield Fuel Depot (3 large white storage cylinders inside earth berm)
		var depot_root := Node3D.new()
		depot_root.position = Vector3(-220.0, 1.0, 320.0)
		bg.add_child(depot_root)
		var tank_cyl := CylinderMesh.new(); tank_cyl.top_radius = 18.0; tank_cyl.bottom_radius = 18.0; tank_cyl.height = 20.0; tank_cyl.radial_segments = 18
		for fi in [-1, 0, 1]:
			var fm := MeshInstance3D.new(); fm.mesh = tank_cyl; fm.material_override = fuel_mat
			fm.position = Vector3(0.0, 10.0, float(fi) * 48.0); depot_root.add_child(fm)

		# Destructible strategic targets: Radar, Runway, Fuel Depot
		ground_targets.append({
			"faction": fac, "kind": "RADAR", "tag": "[РЛС]", "name": "РЛС аэродрома",
			"pos": Vector3(bp.x - 138.0, gy + 45.0, bp.z - 120.0),
			"node": dish, "hp": 190.0, "max_hp": 190.0, "alive": true, "sam_cd": 99.0
		})
		var rwy_mark := Node3D.new()
		rwy_mark.position = Vector3(bp.x, gy + 3.0, bp.z)
		world_root.add_child(rwy_mark)
		ground_targets.append({
			"faction": fac, "kind": "RWY", "tag": "[ВПП]", "name": "Инфраструктура ВПП",
			"pos": Vector3(bp.x, gy + 3.0, bp.z),
			"node": rwy_mark, "hp": 250.0, "max_hp": 250.0, "alive": true, "sam_cd": 99.0
		})
		ground_targets.append({
			"faction": fac, "kind": "DEPOT", "tag": "[СКЛАД]", "name": "Склад ГСМ базы",
			"pos": Vector3(bp.x - 220.0, gy + 12.0, bp.z + 320.0),
			"node": depot_root, "hp": 160.0, "max_hp": 160.0, "alive": true, "sam_cd": 99.0
		})


static func _get_m(mesh_cache: Dictionary, path: String) -> Mesh:
	if not mesh_cache.has(path):
		mesh_cache[path] = load(path)
	return mesh_cache[path]


static func make_ground_armor_mat(tex_cache: Dictionary, faction_id: int, part_kind: int) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/ground_armor.gdshader")
	sm.set_shader_parameter("faction_id", faction_id)
	sm.set_shader_parameter("part_kind", part_kind)
	sm.set_shader_parameter("armor_albedo", tex_cache.get("armor_detail_albedo", null))
	sm.set_shader_parameter("armor_normal", tex_cache.get("armor_detail_normal", tex_cache.get("metal_nor_4k", null)))
	sm.set_shader_parameter("armor_rwm", tex_cache.get("armor_rough_wear", null))
	sm.set_shader_parameter("tracks_albedo", tex_cache.get("tracks_albedo", null))
	sm.set_shader_parameter("tracks_normal", tex_cache.get("tracks_normal", null))
	return sm


static func _spawn_ground_forces(
	world_root: Node3D,
	tex_cache: Dictionary,
	mesh_cache: Dictionary,
	ground_rig: Dictionary,
	ground_targets: Array
) -> void:
	var tnor: Texture2D = tex_cache.get("terrain_nor_4k", null)
	# Multi-zone PBR materials per faction & sub-part (Hull / Turret / Guns / Radar / SAM Missiles!)
	var mats_ru := [
		make_ground_armor_mat(tex_cache, 0, 0),
		make_ground_armor_mat(tex_cache, 0, 1),
		make_ground_armor_mat(tex_cache, 0, 2),
		make_ground_armor_mat(tex_cache, 0, 3),
		make_ground_armor_mat(tex_cache, 0, 4),
	]
	var mats_us := [
		make_ground_armor_mat(tex_cache, 1, 0),
		make_ground_armor_mat(tex_cache, 1, 1),
		make_ground_armor_mat(tex_cache, 1, 2),
		make_ground_armor_mat(tex_cache, 1, 3),
		make_ground_armor_mat(tex_cache, 1, 4),
	]

	var sandbag_mat := StandardMaterial3D.new()
	sandbag_mat.albedo_color = Color(0.36, 0.32, 0.23); sandbag_mat.roughness = 0.96
	if tnor: sandbag_mat.normal_enabled = true; sandbag_mat.normal_texture = tnor; sandbag_mat.normal_scale = 0.75; sandbag_mat.uv1_scale = Vector3(6.0, 2.0, 1.0)

	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.88, 0.38); flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.72, 0.16); flash_mat.emission_energy_multiplier = 7.5
	var flash_sph := SphereMesh.new(); flash_sph.radius = 0.48; flash_sph.height = 1.4

	var berm_tor := TorusMesh.new()
	berm_tor.inner_radius = 12.2; berm_tor.outer_radius = 18.4; berm_tor.rings = 24; berm_tor.ring_segments = 12

	var aa_hull := _get_m(mesh_cache, "res://assets/models/aa_hull.obj")
	var aa_turret := _get_m(mesh_cache, "res://assets/models/aa_turret.obj")
	var aa_guns := _get_m(mesh_cache, "res://assets/models/aa_guns.obj")
	var aa_radar := _get_m(mesh_cache, "res://assets/models/aa_radar.obj")

	var sam_hull := _get_m(mesh_cache, "res://assets/models/sam_hull.obj")
	var sam_turret := _get_m(mesh_cache, "res://assets/models/sam_turret.obj")
	var sam_launcher := _get_m(mesh_cache, "res://assets/models/sam_launcher.obj")

	var aa_rig: Dictionary = ground_rig.get("aa", {})
	var aa_tpiv: Array = aa_rig.get("turret_pivot", [0.0, 2.75, -0.25])
	var aa_gpiv: Array = aa_rig.get("guns_local_pivot", [0.0, 0.79, -1.84])
	var aa_rpiv: Array = aa_rig.get("radar_local_pivot", [0.0, 1.35, 2.81])
	var aa_muzzles: Array = aa_rig.get("muzzle_offsets", [[-0.48, 0.24, -3.4], [0.48, 0.24, -3.4], [-0.48, -0.14, -3.4], [0.48, -0.14, -3.4]])

	var sam_rig: Dictionary = ground_rig.get("sam", {})
	var sam_tpiv: Array = sam_rig.get("turret_pivot", [0.0, 2.53, -0.83])
	var sam_lpiv: Array = sam_rig.get("launcher_local_pivot", [0.0, 1.35, 4.83])

	# Tactical placements: airfield SAMs & AAA batteries + hilltop forward SAMs + canyon/valley AAA!
	var placements := [
		# RU Forces
		["RU", "SAM", Vector3(BASE_RU.x + 680.0, 0.0, BASE_RU.z + 480.0),  "ЗРК Бук-М2 (База)"],
		["RU", "SAM", Vector3(-4800.0, 0.0, -1850.0),                      "ЗРК Бук-М2 (Хребет)"],
		["RU", "AAA", Vector3(BASE_RU.x - 520.0, 0.0, BASE_RU.z + 640.0),  "ЗСУ-23-4 «Шилка» (База Ю)"],
		["RU", "AAA", Vector3(BASE_RU.x + 560.0, 0.0, BASE_RU.z - 680.0),  "ЗСУ-23-4 «Шилка» (База С)"],
		["RU", "AAA", Vector3(-3450.0, 0.0, -1200.0),                      "ЗСУ-23-4 «Шилка» (Долина)"],
		["RU", "AAA", Vector3(-2650.0, 0.0, -2500.0),                      "ЗСУ-23-4 «Шилка» (Сев. перевал)"],
		["RU", "AAA", Vector3(-3100.0, 0.0, 520.0),                        "ЗСУ-23-4 «Шилка» (Юж. перевал)"],
		# US Forces
		["US", "SAM", Vector3(BASE_US.x - 680.0, 0.0, BASE_US.z - 480.0),  "Patriot / ЗРК (База)"],
		["US", "SAM", Vector3(4800.0, 0.0, 1650.0),                        "Patriot / ЗРК (Хребет)"],
		["US", "AAA", Vector3(BASE_US.x + 520.0, 0.0, BASE_US.z - 640.0),  "ЗСУ M163 / ПВО (База С)"],
		["US", "AAA", Vector3(BASE_US.x - 560.0, 0.0, BASE_US.z + 680.0),  "ЗСУ M163 / ПВО (База Ю)"],
		["US", "AAA", Vector3(3450.0, 0.0, 1050.0),                        "ЗСУ M163 / ПВО (Долина)"],
		["US", "AAA", Vector3(2650.0, 0.0, -2350.0),                       "ЗСУ M163 / ПВО (Сев. перевал)"],
		["US", "AAA", Vector3(3050.0, 0.0, 720.0),                         "ЗСУ M163 / ПВО (Юж. перевал)"],
	]

	for item in placements:
		var fac: String = item[0]
		var kind: String = item[1]
		var wp: Vector3 = item[2]
		var uname: String = item[3]
		var gy := maxf(2.0, terrain_height(wp.x, wp.z))
		var gpos := Vector3(wp.x, gy, wp.z)
		var vmats: Array = mats_ru if fac == "RU" else mats_us
		var init_yaw := (-PI * 0.5) if fac == "RU" else (PI * 0.5)

		# Earthen sandbag emplacement ring around vehicle
		var berm := MeshInstance3D.new()
		berm.mesh = berm_tor; berm.material_override = sandbag_mat
		berm.scale = Vector3(1.0, 0.55, 1.0)
		berm.position = Vector3(wp.x, gy + 0.8, wp.z)
		world_root.add_child(berm)

		var root := Node3D.new()
		root.position = gpos
		root.scale = Vector3(2.05, 2.05, 2.05)
		world_root.add_child(root)

		var turret_piv: Node3D = null
		var guns_piv: Node3D = null
		var radar_piv: Node3D = null
		var flash_node: MeshInstance3D = null

		if kind == "AAA":
			var hmi := MeshInstance3D.new(); hmi.mesh = aa_hull; hmi.material_override = vmats[0]
			hmi.rotation.y = init_yaw
			root.add_child(hmi)

			turret_piv = Node3D.new()
			turret_piv.position = Vector3(float(aa_tpiv[0]), float(aa_tpiv[1]), float(aa_tpiv[2]))
			turret_piv.rotation.y = init_yaw
			root.add_child(turret_piv)
			var tmi := MeshInstance3D.new(); tmi.mesh = aa_turret; tmi.material_override = vmats[1]
			turret_piv.add_child(tmi)

			guns_piv = Node3D.new()
			guns_piv.position = Vector3(float(aa_gpiv[0]), float(aa_gpiv[1]), float(aa_gpiv[2]))
			guns_piv.rotation.x = 0.28
			turret_piv.add_child(guns_piv)
			var gmi := MeshInstance3D.new(); gmi.mesh = aa_guns; gmi.material_override = vmats[2]
			guns_piv.add_child(gmi)

			flash_node = MeshInstance3D.new()
			flash_node.mesh = flash_sph; flash_node.material_override = flash_mat
			flash_node.rotation_degrees.x = 90.0
			flash_node.position = Vector3(0.0, 0.08, float(aa_rig.get("muzzle_z", -3.4)) - 0.5)
			flash_node.visible = false
			flash_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			guns_piv.add_child(flash_node)

			radar_piv = Node3D.new()
			radar_piv.position = Vector3(float(aa_rpiv[0]), float(aa_rpiv[1]), float(aa_rpiv[2]))
			turret_piv.add_child(radar_piv)
			var rmi := MeshInstance3D.new(); rmi.mesh = aa_radar; rmi.material_override = vmats[3]
			radar_piv.add_child(rmi)
		else:
			var hmi := MeshInstance3D.new(); hmi.mesh = sam_hull; hmi.material_override = vmats[0]
			hmi.rotation.y = init_yaw
			root.add_child(hmi)

			turret_piv = Node3D.new()
			turret_piv.position = Vector3(float(sam_tpiv[0]), float(sam_tpiv[1]), float(sam_tpiv[2]))
			turret_piv.rotation.y = init_yaw
			root.add_child(turret_piv)
			var tmi := MeshInstance3D.new(); tmi.mesh = sam_turret; tmi.material_override = vmats[1]
			turret_piv.add_child(tmi)

			guns_piv = Node3D.new()
			guns_piv.position = Vector3(float(sam_lpiv[0]), float(sam_lpiv[1]), float(sam_lpiv[2]))
			turret_piv.add_child(guns_piv)
			var lmi := MeshInstance3D.new(); lmi.mesh = sam_launcher; lmi.material_override = vmats[4]
			guns_piv.add_child(lmi)

		ground_targets.append({
			"faction": fac,
			"kind": kind,
			"tag": "[ЗРК]" if kind == "SAM" else "[ЗСУ]",
			"name": uname,
			"pos": gpos + Vector3(0.0, 4.0, 0.0),
			"node": root,
			"turret_node": turret_piv,
			"guns_node": guns_piv,
			"radar_node": radar_piv,
			"flash_node": flash_node,
			"flash_t": 0.0,
			"muzzles": aa_muzzles,
			"barrel_idx": 0,
			"yaw": init_yaw,
			"pitch": 0.25,
			"hp": 150.0 if kind == "SAM" else 110.0,
			"max_hp": 150.0 if kind == "SAM" else 110.0,
			"alive": true,
			"sam_cd": randf_range(4.0, 8.0),
			"gun_cd": randf_range(0.2, 0.9),
			"burst_rem": 0,
			"burst_pause": 0.0,
			"flak_cd": randf_range(2.2, 4.8),
			"track_pos": Vector3.ZERO,
			"target_jet": null,
			"is_player_sam": false,
		})


static func _build_ils_gates(world_root: Node3D, selected_faction: String) -> Node3D:
	var ils := Node3D.new()
	ils.visible = false
	world_root.add_child(ils)
	rebuild_ils_position(ils, selected_faction)
	return ils


static func rebuild_ils_position(ils: Node3D, selected_faction: String) -> void:
	for ch in ils.get_children():
		ils.remove_child(ch)
		ch.queue_free()
	var home: Vector3 = BASE_RU if selected_faction == "RU" else BASE_US
	var gy := AIRFIELD_ELEV + 2.6
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.18, 0.96, 0.48, 0.42)
	gmat.emission_enabled = true; gmat.emission = Color(0.15, 0.95, 0.45); gmat.emission_energy_multiplier = 3.2
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for gs in [
		[1450.0, 58.0, 125.0, 60.0],
		[2150.0, 138.0, 150.0, 70.0],
		[2900.0, 225.0, 180.0, 82.0],
		[3700.0, 320.0, 215.0, 96.0],
	]:
		var gate := Node3D.new()
		gate.position = Vector3(home.x, gy + float(gs[1]), home.z + float(gs[0]))
		ils.add_child(gate)
		var gw: float = gs[2]; var gh: float = gs[3]
		var bar_h := BoxMesh.new(); bar_h.size = Vector3(gw, 3.2, 3.2)
		var bar_v := BoxMesh.new(); bar_v.size = Vector3(3.2, gh, 3.2)
		for def in [[bar_h, Vector3(0, gh * 0.5, 0)], [bar_h, Vector3(0, -gh * 0.5, 0)], [bar_v, Vector3(-gw * 0.5, 0, 0)], [bar_v, Vector3(gw * 0.5, 0, 0)]]:
			var m := MeshInstance3D.new(); m.mesh = def[0]; m.material_override = gmat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = def[1]; gate.add_child(m)


static func apply_environment(
	world_env: WorldEnvironment,
	sun_light: DirectionalLight3D,
	cam: Camera3D,
	hdris: Dictionary,
	terrain_mat: ShaderMaterial,
	ocean_mat: ShaderMaterial,
	cloud_mat: ShaderMaterial,
	settings: SettingsManager
) -> void:
	var w := settings.weather
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = hdris.get(w, hdris["clear"])
	sky_mat.energy_multiplier = 0.82 if w == "clear" else (0.74 if w == "sunset" else 0.54)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	# Balanced War Thunder daylight/sunset/storm lighting — crisp readability, no crushed blacks!
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.45 if settings.quality_preset == "low" else 0.72
	env.ambient_light_energy = 0.76 if w == "clear" else (0.68 if w == "sunset" else 0.58)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if settings.quality_preset == "low" else Environment.REFLECTION_SOURCE_SKY

	# Make Low / Medium / High / Ultra + RT visually distinct!
	var is_low := settings.quality_preset == "low"
	var is_rt := settings.ray_tracing_enabled
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if is_low else Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = (0.86 if is_low else (0.80 if w == "clear" else (0.76 if w == "sunset" else 0.66)))
	env.tonemap_white = 5.0
	env.adjustment_enabled = not is_low
	env.adjustment_contrast = 1.16 if is_rt else 1.11
	env.adjustment_saturation = 1.18 if is_rt else 1.12

	env.glow_enabled = settings.bloom_enabled
	env.glow_intensity = 0.58 if is_rt else 0.45
	env.glow_bloom = 0.18 if is_rt else 0.12
	env.glow_hdr_threshold = 1.18 if is_rt else 1.32

	env.ssao_enabled = settings.ssao_enabled
	env.ssao_radius = 2.6 if is_rt else 2.4
	env.ssao_intensity = 1.45 if is_rt else 1.2
	env.ssil_enabled = settings.ssil_enabled or is_rt
	env.ssil_intensity = 0.88 if is_rt else 0.65
	env.ssr_enabled = settings.ssr_enabled or is_rt
	env.ssr_max_steps = 48 if is_rt else 28

	# Real-time Ray Tracing in Godot 4 Forward+ Vulkan: SDFGI (ray-marched GI + reflections)
	env.sdfgi_enabled = is_rt
	if is_rt:
		env.sdfgi_use_occlusion = true
		env.sdfgi_read_sky_light = true
		env.sdfgi_bounce_feedback = 0.65
		env.sdfgi_cascades = 4
		env.sdfgi_min_cell_size = 1.6
		env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
		env.sdfgi_energy = 1.15

	# Clean atmospheric horizon depth haze tuned to draw_distance
	env.fog_enabled = settings.fog_enabled
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	var dist_scale := clampf(28000.0 / maxf(12000.0, settings.draw_distance), 0.70, 1.85)
	var base_fog := 0.000024 if w == "clear" else (0.000038 if w == "sunset" else 0.000080)
	env.fog_density = base_fog * dist_scale
	env.fog_light_color = Color(0.58, 0.72, 0.88) if w == "clear" else (Color(0.84, 0.54, 0.34) if w == "sunset" else Color(0.24, 0.30, 0.38))
	env.fog_light_energy = 1.0 if w != "storm" else 0.72
	env.fog_sun_scatter = 0.24 if w == "clear" else (0.54 if w == "sunset" else 0.08)
	env.fog_aerial_perspective = 0.48

	env.volumetric_fog_enabled = settings.volumetric_fog
	env.volumetric_fog_density = 0.0011 if w == "storm" else 0.00035
	env.volumetric_fog_albedo = env.fog_light_color
	env.volumetric_fog_length = 460.0
	env.volumetric_fog_sky_affect = 0.28
	world_env.environment = env

	if cam != null:
		cam.far = settings.draw_distance

	settings.apply_shadow_size(sun_light)
	if w == "sunset":
		sun_light.light_color = Color(1.0, 0.64, 0.36)
		sun_light.light_energy = 1.48
		sun_light.rotation_degrees = Vector3(-17.0, -40.0, 0.0)
	elif w == "storm":
		sun_light.light_color = Color(0.62, 0.70, 0.82)
		sun_light.light_energy = 0.68
		sun_light.rotation_degrees = Vector3(-48.0, 26.0, 0.0)
	else:
		sun_light.light_color = Color(1.0, 0.96, 0.88)
		sun_light.light_energy = 1.38
		sun_light.rotation_degrees = Vector3(-37.0, 34.0, 0.0)

	# Sync world direction *toward* the sun to terrain, ocean, and soft cloud shaders!
	var toward_sun := sun_light.global_transform.basis.z.normalized()
	var wave_mul := 0.35 if is_low else (1.20 if is_rt else 1.0)
	if terrain_mat != null:
		var cs := 0.0 if is_low else (0.24 if w == "clear" else (0.30 if w == "sunset" else 0.42))
		terrain_mat.set_shader_parameter("cloud_shadow_strength", cs)
		terrain_mat.set_shader_parameter("weather_wetness", 0.65 if (w == "storm" and is_rt) else (0.55 if w == "storm" else 0.0))

	if ocean_mat != null:
		ocean_mat.set_shader_parameter("sun_dir", toward_sun)
		ocean_mat.set_shader_parameter("sun_color", Vector3(sun_light.light_color.r, sun_light.light_color.g, sun_light.light_color.b))
		if w == "storm":
			ocean_mat.set_shader_parameter("deep_color", Vector3(0.014, 0.042, 0.075))
			ocean_mat.set_shader_parameter("shallow_color", Vector3(0.040, 0.098, 0.145))
			ocean_mat.set_shader_parameter("wave_strength", 0.32 * wave_mul)
		elif w == "sunset":
			ocean_mat.set_shader_parameter("deep_color", Vector3(0.032, 0.085, 0.165))
			ocean_mat.set_shader_parameter("shallow_color", Vector3(0.22, 0.20, 0.22))
			ocean_mat.set_shader_parameter("wave_strength", 0.19 * wave_mul)
		else:
			ocean_mat.set_shader_parameter("deep_color", Vector3(0.016, 0.092, 0.195))
			ocean_mat.set_shader_parameter("shallow_color", Vector3(0.055, 0.260, 0.375))
			ocean_mat.set_shader_parameter("wave_strength", 0.20 * wave_mul)

	if cloud_mat != null:
		cloud_mat.set_shader_parameter("sun_dir", toward_sun)
		if w == "sunset":
			cloud_mat.set_shader_parameter("lit_color", Color(1.0, 0.72, 0.46))
			cloud_mat.set_shader_parameter("shade_color", Color(0.38, 0.30, 0.42))
			cloud_mat.set_shader_parameter("base_alpha", 0.68)
		elif w == "storm":
			cloud_mat.set_shader_parameter("lit_color", Color(0.42, 0.47, 0.54))
			cloud_mat.set_shader_parameter("shade_color", Color(0.14, 0.17, 0.22))
			cloud_mat.set_shader_parameter("base_alpha", 0.82)
		else:
			cloud_mat.set_shader_parameter("lit_color", Color(0.97, 0.98, 1.0))
			cloud_mat.set_shader_parameter("shade_color", Color(0.56, 0.66, 0.78))
			cloud_mat.set_shader_parameter("base_alpha", 0.62)
