class_name WorldBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.0 — REAL-SCALE 84x84 KM IRANIAN DESERT THEATER
# - Vast open arid desert plains, gentle dunes, dry wadis & salt flats
#   (ZERO cramped mountains blocking combat — ~46.4 km between RU & US bases!)
# - Meandering main desert river + 2 oasis tributaries + far Persian Gulf coast
# - 8 living desert cities & towns (2,600+ GPU-instanced high-rise glass/stone
#   skyscrapers, apartment towers, rooftop units, mosques/domes, minarets,
#   oil refinery, radio masts, oasis date-palms & multi-span highway bridges!)
# - 160 GPU-instanced live highway & boulevard vehicles (1 draw call!)
# - Widely distributed desert-camo SAM/AAA network + 20 MBT armor targets/convoys
# - Single locked blazing high-noon sunny daylight + ultra-crisp 4-split shadows
# ============================================================================

const BASE_RU := AircraftSpecs.BASE_RU
const BASE_US := AircraftSpecs.BASE_US
const TERRAIN_SIZE := 84000.0
const AIRFIELD_ELEV := 18.0

# [name, x, z, radius, density_tier (3=metropolis, 2=suburb/oil, 1=oasis town), max_tower_h]
const CITY_SPECS := [
	["Аль-Карун Запад",    -2150.0,  -1500.0, 1850.0, 3, 148.0],
	["Аль-Карун Восток",    2350.0,   1300.0, 1750.0, 3, 138.0],
	["Шираз-Запад (База)", -17800.0, -1800.0, 1220.0, 2, 102.0],
	["Бендер-Восток",       17600.0,  1900.0, 1220.0, 2, 102.0],
	["Дешт-Север",          -1650.0, -11800.0, 1080.0, 2, 92.0],
	["Абадан-Юг (НПЗ)",      3100.0,  11200.0, 1180.0, 2, 86.0],
	["Оазис Запад",        -10800.0, -5200.0,  960.0, 1, 68.0],
	["Оазис Восток",        10600.0,  4600.0,  960.0, 1, 68.0],
]

# Small desert villages / road outposts scattered between the main cities
const VILLAGE_SPECS := [
	[-14400.0, -3400.0, 420.0],
	[-6600.0,  -3500.0, 460.0],
	[ 6400.0,   2900.0, 460.0],
	[ 14200.0,  3100.0, 420.0],
	[-7200.0,   6800.0, 440.0],
	[ 7600.0,  -6400.0, 440.0],
]

# Highway road segments shared by terrain shader, bridges, convoys & civilian traffic!
const HIGHWAY_SEGS := [
	[Vector2(-22680.0, -3200.0), Vector2(-17800.0, -1800.0)],
	[Vector2(-17800.0, -1800.0), Vector2(-10800.0, -5200.0)],
	[Vector2(-10800.0, -5200.0), Vector2(-2150.0,  -1500.0)],
	[Vector2(-2150.0,  -1500.0), Vector2( 2350.0,   1300.0)],
	[Vector2( 2350.0,   1300.0), Vector2( 10600.0,  4600.0)],
	[Vector2( 10600.0,  4600.0), Vector2( 17600.0,  1900.0)],
	[Vector2( 17600.0,  1900.0), Vector2( 22680.0,  3200.0)],
	[Vector2(-1650.0, -11800.0), Vector2(-2150.0,  -1500.0)],
	[Vector2( 2350.0,   1300.0), Vector2( 3100.0,  11200.0)],
]


# Oil refinery flat-pad specifications: [x, z, flat_radius]
const REFINERY_SPECS := [
	[ 4650.0,  11200.0, 820.0],
	[-4800.0, -11600.0, 820.0],
]

# Static exact rendered-triangle terrain grid (guarantees 0.00 m visual vs physics/prop error!)
static var _t_grid: PackedFloat32Array = PackedFloat32Array()
static var _t_segs: int = 0

# Fast static spatial-hash 3D collider grid for ALL map structures (buildings, refineries, airbases, bridges!)
const COL_CELL := 400.0
static var _col_cells: Dictionary = {}
static var _col_count: int = 0
static var _max_col_y: float = 220.0
static var _bridges: Array = []


static func get_shared_fbm_tex(tex_cache: Dictionary) -> Texture2D:
	if tex_cache.has("_fbm_256") and tex_cache["_fbm_256"] is Texture2D:
		return tex_cache["_fbm_256"]
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fnl.fractal_type = FastNoiseLite.FRACTAL_FBM
	fnl.fractal_octaves = 4
	fnl.fractal_lacunarity = 2.02
	fnl.fractal_gain = 0.50
	fnl.frequency = 0.032
	fnl.seed = 202607
	var img: Image = fnl.get_seamless_image(256, 256, false, false, 0.25)
	if img == null:
		img = Image.create(256, 256, false, Image.FORMAT_L8)
		img.fill(Color(0.5, 0.5, 0.5))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	tex_cache["_fbm_256"] = tex
	return tex


static func _apply_world_lod_rec(node: Node, parent_basis: Basis, skip: Dictionary) -> void:
	if node == null or skip.has(node):
		return
	var cur_basis := parent_basis
	if node is Node3D:
		cur_basis = parent_basis * (node as Node3D).transform.basis
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visibility_range_end <= 0.0:
			var aabb_sz := mi.mesh.get_aabb().size
			var sx := (cur_basis.x * aabb_sz.x).length()
			var sy := (cur_basis.y * aabb_sz.y).length()
			var sz := (cur_basis.z * aabb_sz.z).length()
			var max_dim := maxf(sx, maxf(sy, sz))
			if max_dim < 1.8:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 1100.0
			elif max_dim < 3.8:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 3600.0
			elif max_dim < 8.0:
				mi.visibility_range_end = 8500.0
	for ch in node.get_children():
		_apply_world_lod_rec(ch, cur_basis, skip)


static func _add_chunked_multimesh(
		world_root: Node3D, base_name: String, mesh: Mesh, mat: Material,
		xfs: Array, cols: Array, cast_sh: GeometryInstance3D.ShadowCastingSetting,
		vis_end: float = 0.0, cell_size: float = 7000.0) -> void:
	if xfs.is_empty():
		return
	var use_col := (cols.size() == xfs.size())
	var buckets := {}
	for i in range(xfs.size()):
		var xf: Transform3D = xfs[i]
		var cx := int(floor(xf.origin.x / cell_size))
		var cz := int(floor(xf.origin.z / cell_size))
		var key := Vector2i(cx, cz)
		if not buckets.has(key):
			buckets[key] = [[], []]
		var bk: Array = buckets[key]
		(bk[0] as Array).append(xf)
		if use_col:
			(bk[1] as Array).append(cols[i])
	var grp := Node3D.new()
	grp.name = base_name
	world_root.add_child(grp)
	for key in buckets.keys():
		var bk: Array = buckets[key]
		var b_xfs: Array = bk[0]
		var b_cols: Array = bk[1]
		var ctr := Vector3.ZERO
		for xf in b_xfs:
			ctr += (xf as Transform3D).origin
		ctr /= float(b_xfs.size())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = use_col
		mm.mesh = mesh
		mm.instance_count = b_xfs.size()
		for i in range(b_xfs.size()):
			var lx: Transform3D = b_xfs[i]
			lx.origin -= ctr
			mm.set_instance_transform(i, lx)
			if use_col:
				mm.set_instance_color(i, b_cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [base_name, (key as Vector2i).x, (key as Vector2i).y]
		mmi.position = ctr
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = cast_sh
		mmi.visibility_range_end = vis_end
		grp.add_child(mmi)


static func clear_colliders() -> void:
	_col_cells.clear()
	_col_count = 0
	_max_col_y = 60.0
	_bridges.clear()


static func get_collider_count() -> int:
	return _col_count


static func _col_key(cx: int, cz: int) -> int:
	return (cx + 2048) * 4096 + (cz + 2048)


static func _insert_col_entry(entry: Array, min_x: float, max_x: float, min_z: float, max_z: float, y_max: float) -> void:
	var x0 := int(floor(min_x / COL_CELL))
	var x1 := int(floor(max_x / COL_CELL))
	var z0 := int(floor(min_z / COL_CELL))
	var z1 := int(floor(max_z / COL_CELL))
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var k := _col_key(cx, cz)
			if not _col_cells.has(k):
				_col_cells[k] = [entry]
			else:
				(_col_cells[k] as Array).append(entry)
	_col_count += 1
	if y_max > _max_col_y:
		_max_col_y = y_max


static func add_box_collider(cx: float, y_min: float, y_max: float, cz: float, size_x: float, size_z: float, rot_y: float = 0.0, is_bridge: bool = false) -> void:
	if size_x <= 0.1 or size_z <= 0.1 or y_max <= y_min:
		return
	var hx := size_x * 0.5
	var hz := size_z * 0.5
	var cy := cos(rot_y)
	var sy := sin(rot_y)
	var rx := hx * absf(cy) + hz * absf(sy)
	var rz := hx * absf(sy) + hz * absf(cy)
	# Entry layout: [kind(0=box,1=cyl), cx, y_min, y_max, cz, hx, hz, cos_y, sin_y, is_bridge]
	var entry := [0, cx, y_min, y_max, cz, hx, hz, cy, sy, is_bridge]
	_insert_col_entry(entry, cx - rx, cx + rx, cz - rz, cz + rz, y_max)


static func add_cyl_collider(cx: float, y_min: float, y_max: float, cz: float, radius: float) -> void:
	if radius <= 0.1 or y_max <= y_min:
		return
	var entry := [1, cx, y_min, y_max, cz, radius, radius, 1.0, 0.0, false]
	_insert_col_entry(entry, cx - radius, cx + radius, cz - radius, cz + radius, y_max)


static func bridge_deck_y(wx: float, wz: float, margin: float = 1.5) -> float:
	for br in _bridges:
		var dx := wx - float(br[0])
		var dz := wz - float(br[1])
		var cy := float(br[5]); var sy := float(br[6])
		var lx := dx * cy - dz * sy
		var lz := dx * sy + dz * cy
		if absf(lx) <= float(br[2]) + margin and absf(lz) <= float(br[3]) + margin:
			return float(br[4])
	return -9999.0


static func road_surface_y(wx: float, wz: float) -> float:
	var ty := terrain_height(wx, wz)
	var by := bridge_deck_y(wx, wz, 2.0)
	return maxf(ty, by)


static func _hit_entry_point(e: Array, pos: Vector3, r: float) -> bool:
	var y0 := float(e[2]) - r
	var y1 := float(e[3]) + r
	if pos.y < y0 or pos.y > y1:
		return false
	var dx := pos.x - float(e[1])
	var dz := pos.z - float(e[4])
	if int(e[0]) == 1:
		var rr := float(e[5]) + r
		return dx * dx + dz * dz <= rr * rr
	var cy := float(e[7]); var sy := float(e[8])
	var lx := dx * cy - dz * sy
	var lz := dx * sy + dz * cy
	return absf(lx) <= float(e[5]) + r and absf(lz) <= float(e[6]) + r


static func check_point_collision(pos: Vector3, r: float = 0.0, skip_bridge_decks: bool = false) -> Dictionary:
	if _col_count == 0 or pos.y > _max_col_y + r:
		return {"hit": false}
	var x0 := int(floor((pos.x - r) / COL_CELL))
	var x1 := int(floor((pos.x + r) / COL_CELL))
	var z0 := int(floor((pos.z - r) / COL_CELL))
	var z1 := int(floor((pos.z + r) / COL_CELL))
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var bucket = _col_cells.get(_col_key(cx, cz), null)
			if bucket == null:
				continue
			for e_raw in (bucket as Array):
				var e: Array = e_raw
				if skip_bridge_decks and bool(e[9]):
					continue
				if _hit_entry_point(e, pos, r):
					return {"hit": true, "pos": pos, "y_top": float(e[3]), "is_bridge": bool(e[9])}
	return {"hit": false}


static func _seg_hit_entry(e: Array, p0: Vector3, p1: Vector3, r: float) -> float:
	var y0 := float(e[2]) - r
	var y1 := float(e[3]) + r
	var seg_min_y := minf(p0.y, p1.y)
	var seg_max_y := maxf(p0.y, p1.y)
	if seg_max_y < y0 or seg_min_y > y1:
		return -1.0
	var dy := p1.y - p0.y
	var tmin := 0.0
	var tmax := 1.0
	if absf(dy) > 1e-6:
		var ty0 := (y0 - p0.y) / dy
		var ty1 := (y1 - p0.y) / dy
		if ty0 > ty1:
			var tmp := ty0; ty0 = ty1; ty1 = tmp
		tmin = maxf(tmin, ty0)
		tmax = minf(tmax, ty1)
		if tmin > tmax:
			return -1.0
	var cx := float(e[1]); var cz := float(e[4])
	if int(e[0]) == 1:
		# Exact 2D segment vs circle test on clamped [tmin, tmax]
		var rr := float(e[5]) + r
		var ax := (p0.x - cx) + (p1.x - p0.x) * tmin
		var az := (p0.z - cz) + (p1.z - p0.z) * tmin
		var vx := (p1.x - p0.x) * (tmax - tmin)
		var vz := (p1.z - p0.z) * (tmax - tmin)
		var a := vx * vx + vz * vz
		var b := 2.0 * (ax * vx + az * vz)
		var c := ax * ax + az * az - rr * rr
		if c <= 0.0:
			return tmin
		if a < 1e-6:
			return -1.0
		var disc := b * b - 4.0 * a * c
		if disc < 0.0:
			return -1.0
		var u := (-b - sqrt(disc)) / (2.0 * a)
		if u >= 0.0 and u <= 1.0:
			return tmin + u * (tmax - tmin)
		return -1.0
	# Exact 2D slab test against local OBB [-hx-r..hx+r, -hz-r..hz+r]
	var cy := float(e[7]); var sy := float(e[8])
	var d0x := p0.x - cx; var d0z := p0.z - cz
	var d1x := p1.x - cx; var d1z := p1.z - cz
	var l0x := d0x * cy - d0z * sy; var l0z := d0x * sy + d0z * cy
	var l1x := d1x * cy - d1z * sy; var l1z := d1x * sy + d1z * cy
	var hx := float(e[5]) + r; var hz := float(e[6]) + r
	var ldx := l1x - l0x
	if absf(ldx) < 1e-6:
		if absf(l0x) > hx:
			return -1.0
	else:
		var tx0 := (-hx - l0x) / ldx
		var tx1 := ( hx - l0x) / ldx
		if tx0 > tx1:
			var tm := tx0; tx0 = tx1; tx1 = tm
		tmin = maxf(tmin, tx0); tmax = minf(tmax, tx1)
		if tmin > tmax:
			return -1.0
	var ldz := l1z - l0z
	if absf(ldz) < 1e-6:
		if absf(l0z) > hz:
			return -1.0
	else:
		var tz0 := (-hz - l0z) / ldz
		var tz1 := ( hz - l0z) / ldz
		if tz0 > tz1:
			var tm2 := tz0; tz0 = tz1; tz1 = tm2
		tmin = maxf(tmin, tz0); tmax = minf(tmax, tz1)
		if tmin > tmax:
			return -1.0
	return tmin if (tmin >= 0.0 and tmin <= 1.0) else -1.0


static func check_seg_collision(p0: Vector3, p1: Vector3, r: float = 0.0, skip_bridge_decks: bool = false) -> Dictionary:
	if _col_count == 0 or minf(p0.y, p1.y) > _max_col_y + r:
		return {"hit": false}
	var best_t := 2.0
	var best_top := 0.0
	var horiz := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n_steps := clampi(int(ceil(horiz / (COL_CELL * 0.72))), 1, 64)
	var visited := {}
	for s in range(n_steps + 1):
		var frac := float(s) / float(n_steps)
		var sp := p0.lerp(p1, frac)
		if sp.y > _max_col_y + r + 35.0:
			continue
		var cx0 := int(floor((sp.x - r) / COL_CELL))
		var cx1 := int(floor((sp.x + r) / COL_CELL))
		var cz0 := int(floor((sp.z - r) / COL_CELL))
		var cz1 := int(floor((sp.z + r) / COL_CELL))
		for cz in range(cz0, cz1 + 1):
			for cx in range(cx0, cx1 + 1):
				var k := _col_key(cx, cz)
				if visited.has(k):
					continue
				visited[k] = true
				var bucket = _col_cells.get(k, null)
				if bucket == null:
					continue
				for e_raw in (bucket as Array):
					var e: Array = e_raw
					if skip_bridge_decks and bool(e[9]):
						continue
					var ht := _seg_hit_entry(e, p0, p1, r)
					if ht >= 0.0 and ht < best_t:
						best_t = ht
						best_top = float(e[3])
	if best_t <= 1.0:
		return {"hit": true, "t": best_t, "pos": p0.lerp(p1, best_t), "y_top": best_top}
	return {"hit": false}


static func resolve_ground_circle(pos_xz: Vector2, foot_y: float, radius: float, height: float = 6.5) -> Vector2:
	if _col_count == 0:
		return pos_xz
	var out := pos_xz
	for _pass in range(2):
		var x0 := int(floor((out.x - radius - 2.0) / COL_CELL))
		var x1 := int(floor((out.x + radius + 2.0) / COL_CELL))
		var z0 := int(floor((out.y - radius - 2.0) / COL_CELL))
		var z1 := int(floor((out.y + radius + 2.0) / COL_CELL))
		for cz in range(z0, z1 + 1):
			for cx in range(x0, x1 + 1):
				var bucket = _col_cells.get(_col_key(cx, cz), null)
				if bucket == null:
					continue
				for e_raw in (bucket as Array):
					var e: Array = e_raw
					if bool(e[9]):
						continue # never block driving onto flat bridge deck!
					if float(e[3]) <= foot_y + 1.4 or float(e[2]) >= foot_y + height:
						continue
					var ecx := float(e[1]); var ecz := float(e[4])
					if int(e[0]) == 1:
						var dv := Vector2(out.x - ecx, out.y - ecz)
						var rr := float(e[5]) + radius
						var d2 := dv.length_squared()
						if d2 < rr * rr:
							var d := sqrt(maxf(1e-6, d2))
							var n := dv / d if d > 0.001 else Vector2(1.0, 0.0)
							out = Vector2(ecx, ecz) + n * (rr + 0.05)
					else:
						var cy := float(e[7]); var sy := float(e[8])
						var dx := out.x - ecx; var dz := out.y - ecz
						var lx := dx * cy - dz * sy
						var lz := dx * sy + dz * cy
						var hx := float(e[5]); var hz := float(e[6])
						var clx := clampf(lx, -hx, hx)
						var clz := clampf(lz, -hz, hz)
						var ox := lx - clx; var oz := lz - clz
						var d2 := ox * ox + oz * oz
						if d2 < radius * radius:
							var push_l := Vector2.ZERO
							if d2 > 1e-6:
								var d := sqrt(d2)
								push_l = Vector2(ox / d, oz / d) * (radius - d + 0.05)
							else:
								var px := (hx + radius) - absf(lx)
								var pz := (hz + radius) - absf(lz)
								if px < pz:
									push_l = Vector2((1.0 if lx >= 0.0 else -1.0) * (px + 0.05), 0.0)
								else:
									push_l = Vector2(0.0, (1.0 if lz >= 0.0 else -1.0) * (pz + 0.05))
							# Rotate local push back to world (+yaw)
							out.x += push_l.x * cy + push_l.y * sy
							out.y += -push_l.x * sy + push_l.y * cy
	return out


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func main_river_x(wz: float) -> float:
	return sin(wz * 0.00018) * 3800.0 + sin(wz * 0.00043 + 1.2) * 1100.0 - 400.0


static func west_trib_z(wx: float) -> float:
	return sin(wx * 0.00022 - 0.6) * 2000.0 - 4200.0


static func east_trib_z(wx: float) -> float:
	return cos(wx * 0.00020 + 0.4) * 1700.0 + 4200.0


static func dist_to_nearest_river(wx: float, wz: float) -> float:
	var mrx := main_river_x(wz)
	var d_min := absf(wx - mrx)
	if wx < mrx + 260.0 and wx > -20500.0:
		d_min = minf(d_min, absf(wz - west_trib_z(wx)))
	if wx > mrx - 260.0 and wx < 20500.0:
		d_min = minf(d_min, absf(wz - east_trib_z(wx)))
	return d_min


static func is_over_water(wx: float, wz: float) -> bool:
	return terrain_height(wx, wz) < 0.25


static func _analytic_terrain_height(wx: float, wz: float) -> float:
	# 1. Flat plateaus around BOTH airfields (ZERO runway clipping!)
	var d_ru := Vector2(wx - BASE_RU.x, wz - BASE_RU.z).length()
	var d_us := Vector2(wx - BASE_US.x, wz - BASE_US.z).length()
	var base_flat := _smoothstep(2600.0, 4400.0, minf(d_ru, d_us))

	# 2. Vast open desert plains with gentle rolling sand dunes (NO giant central mountains!)
	var h := (
		sin(wx * 0.00014 + 0.4) * cos(wz * 0.00015 - 0.3) * 18.0 +
		sin(wx * 0.00048 - wz * 0.00042) * 8.5 +
		cos(wx * 0.00008 + wz * 0.00009) * 11.0 +
		sin(wx * 0.0011 + wz * 0.0009) * 2.8 +
		26.0
	)

	# Very subtle low desert rim mesas strictly along the extreme outer horizon (>29 km away!)
	var edge_n := _smoothstep(-23000.0, -37000.0, wz)
	var edge_x := _smoothstep(29000.0, 41000.0, absf(wx))
	var rim_env := maxf(edge_n, edge_x)
	if rim_env > 0.001:
		var mesa := (0.45 + 0.55 * absf(sin(wx * 0.00025 + wz * 0.00021))) * 195.0
		# Soft stepped plateau profile like Iranian Zagros distant foothills
		mesa = clampf(mesa, 0.0, 210.0)
		h += rim_env * mesa

	# Smooth flat city, oil refinery & village pads so NO skyscraper, refinery tank or house EVER floats!
	var city_flat := 1.0
	for cs in CITY_SPECS:
		var dc := Vector2(wx - float(cs[1]), wz - float(cs[2])).length()
		var cr: float = float(cs[3])
		if dc < cr * 1.45:
			city_flat = minf(city_flat, _smoothstep(cr * 0.92, cr * 1.45, dc))
	for rs in REFINERY_SPECS:
		var dr := Vector2(wx - float(rs[0]), wz - float(rs[1])).length()
		var rr: float = float(rs[2])
		if dr < rr * 1.75:
			city_flat = minf(city_flat, _smoothstep(rr * 1.08, rr * 1.75, dr))
	for vs in VILLAGE_SPECS:
		var dv := Vector2(wx - float(vs[0]), wz - float(vs[1])).length()
		var vr: float = float(vs[2])
		if dv < vr * 1.55:
			city_flat = minf(city_flat, _smoothstep(vr * 0.92, vr * 1.55, dv))
	h = lerpf(21.0, h, city_flat)

	# 3. Main North-South meandering desert river (Karun / Euphrates style, carved smooth & wide!)
	var mrx := main_river_x(wz)
	var riv_m := 1.0 - _smoothstep(240.0, 620.0, absf(wx - mrx))
	h = lerpf(h, -8.5, riv_m)

	# 4. Small Western oasis tributary flowing into the main river
	if wx < mrx + 260.0 and wx > -20500.0:
		var end_w := _smoothstep(-20500.0, -17500.0, wx)
		var tm1 := (1.0 - _smoothstep(185.0, 470.0, absf(wz - west_trib_z(wx)))) * end_w
		h = lerpf(h, -6.5, tm1)

	# 5. Small Eastern oasis tributary branching east
	if wx > mrx - 260.0 and wx < 20500.0:
		var end_e := _smoothstep(20500.0, 17500.0, wx)
		var tm2 := (1.0 - _smoothstep(185.0, 470.0, absf(wz - east_trib_z(wx)))) * end_e
		h = lerpf(h, -6.5, tm2)

	# 6. Far southern Persian Gulf coast (>29 km south — leaves almost entire map arid desert!)
	if wz > 29000.0:
		h -= (wz - 29000.0) * 0.055

	var raw_h := maxf(-45.0, h)
	return lerpf(AIRFIELD_ELEV, raw_h, base_flat)


static func surface_height(wx: float, wz: float) -> float:
	# Exact barycentric interpolation matching the EXACT rendered GPU triangle diagonal split!
	if _t_segs <= 0 or _t_grid.is_empty():
		return _analytic_terrain_height(wx, wz)
	var half := TERRAIN_SIZE * 0.5
	var inv_step := float(_t_segs) / TERRAIN_SIZE
	var gx := clampf((wx + half) * inv_step, 0.0, float(_t_segs) - 0.0001)
	var gz := clampf((wz + half) * inv_step, 0.0, float(_t_segs) - 0.0001)
	var ix := int(floor(gx))
	var iz := int(floor(gz))
	var fx := gx - float(ix)
	var fz := gz - float(iz)
	var stride := _t_segs + 1
	var r0 := iz * stride + ix
	var r1 := r0 + stride
	if fx + fz <= 1.0:
		var h00 := _t_grid[r0]
		return h00 + (_t_grid[r0 + 1] - h00) * fx + (_t_grid[r1] - h00) * fz
	else:
		var h11 := _t_grid[r1 + 1]
		return h11 + (_t_grid[r1] - h11) * (1.0 - fx) + (_t_grid[r0 + 1] - h11) * (1.0 - fz)


static func terrain_height(wx: float, wz: float) -> float:
	return surface_height(wx, wz)


static func _analytic_terrain_normal(wx: float, wz: float, eps: float = 28.0) -> Vector3:
	var hx0 := _analytic_terrain_height(wx - eps, wz)
	var hx1 := _analytic_terrain_height(wx + eps, wz)
	var hz0 := _analytic_terrain_height(wx, wz - eps)
	var hz1 := _analytic_terrain_height(wx, wz + eps)
	return Vector3(hx0 - hx1, 2.0 * eps, hz0 - hz1).normalized()


static func terrain_normal(wx: float, wz: float, eps: float = 28.0) -> Vector3:
	var hx0 := terrain_height(wx - eps, wz)
	var hx1 := terrain_height(wx + eps, wz)
	var hz0 := terrain_height(wx, wz - eps)
	var hz1 := terrain_height(wx, wz + eps)
	return Vector3(hx0 - hx1, 2.0 * eps, hz0 - hz1).normalized()


static func has_terrain_los(a: Vector3, b: Vector3, steps: int = 14, clearance: float = 4.0) -> bool:
	var dist := a.distance_to(b)
	if dist < 200.0:
		return not bool(check_seg_collision(a, b, 0.0, true)["hit"])
	var n := clampi(int(dist / 700.0), 6, maxi(steps, 18))
	var inv_n := 1.0 / float(n)
	for i in range(1, n):
		var t := float(i) * inv_n
		var p := a.lerp(b, t)
		if p.y < terrain_height(p.x, p.z) + clearance:
			return false
	if minf(a.y, b.y) <= _max_col_y + 2.0 and dist < 24000.0:
		if bool(check_seg_collision(a, b, 0.0, true)["hit"]):
			return false
	return true


static func _seg_dist_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / maxf(0.001, ba.dot(ba)), 0.0, 1.0)
	return (pa - ba * h).length()


static func _near_any_highway(wx: float, wz: float, margin: float) -> bool:
	var p := Vector2(wx, wz)
	for seg in HIGHWAY_SEGS:
		if _seg_dist_2d(p, seg[0], seg[1]) < margin:
			return true
	return false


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
		ch.free()

	var radar_dishes: Array = []
	var cloud_centers: Array = []
	var cloud_nodes: Array = []
	var ground_targets: Array = []

	clear_colliders()

	# 1. Vast 84x84 km Iranian desert terrain mesh with analytic normals & cached exact barycentric height grid!
	var segs := 160 if settings.terrain_detail == 0 else (208 if settings.terrain_detail == 1 else 256)
	var half := TERRAIN_SIZE * 0.5
	var step := TERRAIN_SIZE / float(segs)
	var verts_count := (segs + 1) * (segs + 1)
	var v_arr := PackedVector3Array(); v_arr.resize(verts_count)
	var n_arr := PackedVector3Array(); n_arr.resize(verts_count)
	var uv_arr := PackedVector2Array(); uv_arr.resize(verts_count)
	_t_grid = PackedFloat32Array()
	_t_grid.resize(verts_count)
	_t_segs = segs

	for iz in range(segs + 1):
		var wz := -half + float(iz) * step
		var row := iz * (segs + 1)
		for ix in range(segs + 1):
			var wx := -half + float(ix) * step
			var idx := row + ix
			var hy := _analytic_terrain_height(wx, wz)
			_t_grid[idx] = hy
			v_arr[idx] = Vector3(wx, hy, wz)
			n_arr[idx] = _analytic_terrain_normal(wx, wz, step * 0.45)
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
	terrain_mat.set_shader_parameter("road_diff", tex_cache["asphalt_diff_4k"])
	terrain_mat.set_shader_parameter("road_nor", tex_cache["asphalt_nor_4k"])
	terrain_mat.set_shader_parameter("road_wear", tex_cache["road_wear_4k"])
	terrain_mat.set_shader_parameter("fbm_tex", get_shared_fbm_tex(tex_cache))
	terrain_mat.set_shader_parameter("base_ru_xz", Vector2(BASE_RU.x, BASE_RU.z))
	terrain_mat.set_shader_parameter("base_us_xz", Vector2(BASE_US.x, BASE_US.z))
	terrain_mi.material_override = terrain_mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(terrain_mi)

	# 2. Seamless 140x140 km water plane feeding meandering desert rivers, tributaries & southern Gulf!
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var pm := PlaneMesh.new()
	pm.size = Vector2(140000.0, 140000.0)
	var o_sub := 12 if settings.water_quality == 0 else (32 if settings.water_quality == 1 else (56 if settings.water_quality == 2 else 72))
	pm.subdivide_width = o_sub
	pm.subdivide_depth = o_sub
	ocean.mesh = pm
	var ocean_mat := ShaderMaterial.new()
	ocean_mat.shader = load("res://shaders/ocean.gdshader")
	ocean_mat.set_shader_parameter("base_ru_xz", Vector2(BASE_RU.x, BASE_RU.z))
	ocean_mat.set_shader_parameter("base_us_xz", Vector2(BASE_US.x, BASE_US.z))
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ocean.position.y = 0.0
	world_root.add_child(ocean)

	# 3. 8 Living Desert Cities (2,600+ skyscrapers, apartment towers, mosques, rooftops, oil refinery, villages!)
	var flare_positions := _build_desert_cities(world_root, tex_cache, settings.terrain_detail, settings.quality_preset, ground_targets)

	# 4. Multi-span 3D Concrete River Highway Bridges (casting crisp shadows across the desert rivers!)
	_build_river_bridges(world_root, tex_cache, settings.quality_preset)

	# 5. Live Desert Highway & City Boulevard Traffic (160 GPU-instanced moving vehicles, 1 draw call!)
	var traffic_data := _build_desert_traffic(world_root, settings.quality_preset)

	# 6. Oasis Date-Palms & Desert Riverside Tree Groves (casting real grounded shadows!)
	var foliage_mats := _build_oasis_groves(world_root, tex_cache, settings.terrain_detail, settings.quality_preset)

	# 7. High-altitude sparse fair-weather sunlit desert cumulus banks (way up at 5.5 - 8.8 km!)
	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = load("res://shaders/cloud_soft.gdshader")
	var c_mesh := SphereMesh.new()
	c_mesh.radius = 480.0; c_mesh.height = 210.0; c_mesh.radial_segments = 16; c_mesh.rings = 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 202690
	var c_count := 18 if settings.terrain_detail == 0 else 30
	for i in range(c_count):
		var cg := Node3D.new()
		var cpos := Vector3(rng.randf_range(-34000.0, 34000.0), rng.randf_range(5400.0, 8800.0), rng.randf_range(-30000.0, 30000.0))
		cg.position = cpos
		cloud_centers.append(cpos)
		var puffs := rng.randi_range(2, 3)
		for k in range(puffs):
			var cm := MeshInstance3D.new()
			cm.mesh = c_mesh
			cm.material_override = cloud_mat
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := (float(k) / float(puffs)) * TAU + rng.randf_range(-0.35, 0.35)
			var rad := 0.0 if k == 0 else rng.randf_range(520.0, 880.0)
			cm.position = Vector3(cos(ang) * rad, rng.randf_range(-30.0, 70.0), sin(ang) * rad)
			var sx := rng.randf_range(2.6, 4.2) if k == 0 else rng.randf_range(1.6, 3.0)
			var sy := rng.randf_range(0.70, 1.15)
			cm.scale = Vector3(sx, sy, rng.randf_range(2.0, 3.5))
			cg.add_child(cm)
		world_root.add_child(cg)
		cloud_nodes.append(cg)

	# 8. Detailed Desert Military Airfields (RU West & US East — 46.4 km apart!)
	var af_mats := _build_airfields(world_root, tex_cache, radar_dishes, ground_targets)

	# 9. Widely Distributed Desert SAM/AAA Umbrella + 20 Desert-Camo MBTs & Armored Convoys!
	_spawn_ground_forces(world_root, tex_cache, mesh_cache, ground_rig, ground_targets)

	# 10. ILS Glideslope Corridor Gates at player home airfield
	var ils_gates := _build_ils_gates(world_root, selected_faction)

	# 11. 3D CCIP Bomb Impact Reticle (crisp green laser ground ring + center cross!)
	var ccip_node := Node3D.new()
	ccip_node.visible = false
	var ccip_ring := MeshInstance3D.new()
	var ct := TorusMesh.new(); ct.inner_radius = 28.0; ct.outer_radius = 35.0; ct.rings = 32; ct.ring_segments = 8
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.22, 1.0, 0.48, 0.90)
	cmat.emission_enabled = true; cmat.emission = Color(0.18, 0.98, 0.44); cmat.emission_energy_multiplier = 4.2
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ccip_ring.mesh = ct; ccip_ring.material_override = cmat
	ccip_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ccip_node.add_child(ccip_ring)
	var ccip_dot := MeshInstance3D.new()
	var cdm := CylinderMesh.new(); cdm.top_radius = 5.5; cdm.bottom_radius = 5.5; cdm.height = 1.2
	ccip_dot.mesh = cdm; ccip_dot.material_override = cmat
	ccip_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ccip_node.add_child(ccip_dot)
	world_root.add_child(ccip_node)

	# 3D GPU-instanced blowing desert sand & dust volume (strict >=9.0m camera exclusion, 1 draw call!)
	var dust_node := _build_desert_dust_volume(world_root)

	# Zero-loss native C++ visibility_range culling for distant sub-pixel ground details & micro-shadows
	var lod_skip := {terrain_mi: true, ocean: true, ils_gates: true, ccip_node: true, dust_node: true}
	for cg_n in cloud_nodes:
		lod_skip[cg_n] = true
	_apply_world_lod_rec(world_root, Basis.IDENTITY, lod_skip)

	return {
		"terrain_mat": terrain_mat,
		"ocean_mat": ocean_mat,
		"cloud_mat": cloud_mat,
		"runway_mat": af_mats["runway_mat"],
		"concrete_mat": af_mats["concrete_mat"],
		"struct_mats": af_mats["struct_mats"],
		"foliage_mats": foliage_mats,
		"rain_node": dust_node,
		"radar_dishes": radar_dishes,
		"cloud_centers": cloud_centers,
		"cloud_nodes": cloud_nodes,
		"ground_targets": ground_targets,
		"ils_gates": ils_gates,
		"ccip_marker": ccip_node,
		"traffic_mm": traffic_data["mm"],
		"traffic_mms": traffic_data["mms"],
		"traffic_list": traffic_data["list"],
		"flare_positions": flare_positions,
	}


# ============================================================================
# LIVING IRANIAN DESERT CITIES, SKYSCRAPERS, MOSQUES & OIL REFINERY
# ============================================================================
static func _build_desert_cities(
	world_root: Node3D,
	tex_cache: Dictionary,
	detail_level: int,
	preset: String,
	ground_targets: Array
) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 774209
	var density_mul := 0.52 if detail_level == 0 else (0.78 if detail_level == 1 else 1.0)
	var cast_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset != "ulq" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cast_detail := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset in ["medium", "high", "movie"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bld_xf: Array[Transform3D] = []; var bld_col: Array[Color] = []
	var roof_xf: Array[Transform3D] = []
	var dome_xf: Array[Transform3D] = []; var dome_col: Array[Color] = []
	var min_xf: Array[Transform3D] = []
	var tank_xf: Array[Transform3D] = []
	var mast_xf: Array[Transform3D] = []
	var flare_positions: Array = []

	# Warm sunlit Iranian / Gulf architectural facade tints (limestone, cream, sand, terracotta, pale slate)
	var tints_house := [
		Color(0.76, 0.67, 0.53), Color(0.82, 0.75, 0.63), Color(0.71, 0.57, 0.43),
		Color(0.68, 0.61, 0.50), Color(0.79, 0.65, 0.49), Color(0.74, 0.69, 0.61),
	]
	var tints_tower := [
		Color(0.84, 0.80, 0.73), Color(0.76, 0.72, 0.66), Color(0.70, 0.68, 0.65),
		Color(0.80, 0.74, 0.64), Color(0.64, 0.68, 0.72), Color(0.78, 0.70, 0.59),
	]

	for ci in range(CITY_SPECS.size()):
		var cs: Array = CITY_SPECS[ci]
		var cx: float = float(cs[1]); var cz: float = float(cs[2])
		var rad: float = float(cs[3]); var tier: int = int(cs[4]); var max_h: float = float(cs[5])

		# Place buildings cleanly inside city blocks (matching the 135m shader street grid!)
		var grid_step := 135.0
		var n_cells := int(ceil(rad / grid_step))
		for gz in range(-n_cells, n_cells + 1):
			for gx in range(-n_cells, n_cells + 1):
				var bx: float = floorf((cx + float(gx) * grid_step) / grid_step) * grid_step + grid_step * 0.5
				var bz: float = floorf((cz + float(gz) * grid_step) / grid_step) * grid_step + grid_step * 0.5
				var dc := Vector2(bx - cx, bz - cz).length()
				if dc > rad:
					continue
				if _near_any_highway(bx, bz, 62.0):
					continue
				var norm_d := dc / rad
				var gh := terrain_height(bx, bz)
				if gh < 7.5:
					continue

				# Leave occasional central square/park for breathing room & iconic mosque!
				if gx == 0 and gz == 0 and tier >= 2:
					# Grand desert mosque courtyard base + gleaming dome + 2 slender minarets (with deep buried foundation & 3D colliders!)
					var mh := 18.0
					bld_xf.append(Transform3D(Basis().scaled(Vector3(54.0, mh + 6.0, 54.0)), Vector3(bx, gh + mh * 0.5 - 3.0, bz)))
					bld_col.append(Color(0.88, 0.82, 0.70, 0.14))
					add_box_collider(bx, gh - 4.0, gh + mh, bz, 54.0, 54.0, 0.0)
					dome_xf.append(Transform3D(Basis().scaled(Vector3(21.0, 17.0, 21.0)), Vector3(bx, gh + mh + 2.5, bz)))
					dome_col.append(Color(0.12, 0.56, 0.62) if (ci % 2 == 0) else Color(0.92, 0.76, 0.28))
					add_cyl_collider(bx, gh + mh, gh + mh + 18.0, bz, 19.5)
					for mx_s in [-24.0, 24.0]:
						min_xf.append(Transform3D(Basis().scaled(Vector3(3.6, 62.0, 3.6)), Vector3(bx + mx_s, gh + 25.0, bz - 22.0)))
						add_cyl_collider(bx + float(mx_s), gh - 4.0, gh + 56.0, bz - 22.0, 3.8)
					continue

				# Density falls off organically toward desert outskirts
				var keep_p := (0.94 - norm_d * 0.52) * density_mul
				if rng.randf() > keep_p:
					continue

				var sub_count := 2 if (norm_d < 0.45 and tier >= 2) else (rng.randi_range(2, 3) if norm_d < 0.78 else rng.randi_range(1, 2))
				if detail_level == 0:
					sub_count = 1
				for si in range(sub_count):
					var ox := (rng.randf_range(-34.0, 34.0) if sub_count > 1 else rng.randf_range(-16.0, 16.0))
					var oz := (rng.randf_range(-34.0, 34.0) if sub_count > 1 else rng.randf_range(-16.0, 16.0))
					var wx := bx + ox; var wz := bz + oz
					var h_gnd := terrain_height(wx, wz)
					if h_gnd < 7.0 or _near_any_highway(wx, wz, 46.0):
						continue

					# Dramatic Tehran / Middle-East high-rise skyline core + mid-rise ring + low-rise residential!
					var is_core := norm_d < (0.48 if tier == 3 else (0.40 if tier == 2 else 0.30))
					var is_mid := norm_d < 0.74
					var bw: float; var bd: float; var bh: float; var style_a: float; var col: Color

					if is_core and rng.randf() < (0.72 if tier == 3 else 0.58):
						# Tall high-rise skyscraper / apartment tower (48..148 m — casts HUGE dramatic shadows!)
						bw = rng.randf_range(20.0, 36.0)
						bd = rng.randf_range(18.0, 34.0)
						bh = rng.randf_range(44.0, max_h * (1.08 - norm_d * 0.72))
						style_a = rng.randf_range(0.68, 0.96) if rng.randf() < 0.48 else rng.randf_range(0.38, 0.58)
						col = tints_tower[rng.randi() % tints_tower.size()]
						# Optional stepped modern skyscraper setback crown + roof spire/AC!
						if bh > 72.0:
							var cw := bw * 0.64; var cd := bd * 0.64; var ch := bh * 0.22
							bld_xf.append(Transform3D(Basis().scaled(Vector3(cw, ch + 2.0, cd)), Vector3(wx, h_gnd + bh + ch * 0.5 - 1.0, wz)))
							bld_col.append(Color(col.r * 0.96, col.g * 0.96, col.b * 0.98, style_a))
							add_box_collider(wx, h_gnd + bh - 1.0, h_gnd + bh + ch, wz, cw, cd, 0.0)
							roof_xf.append(Transform3D(Basis().scaled(Vector3(cw * 0.45, 5.2, cd * 0.45)), Vector3(wx, h_gnd + bh + ch + 1.0, wz)))
							if bh > 105.0:
								mast_xf.append(Transform3D(Basis().scaled(Vector3(1.1, 26.0, 1.1)), Vector3(wx, h_gnd + bh + ch + 14.0, wz)))
								add_cyl_collider(wx, h_gnd + bh + ch, h_gnd + bh + ch + 26.0, wz, 1.8)
						else:
							roof_xf.append(Transform3D(Basis().scaled(Vector3(bw * 0.40, 4.2, bd * 0.36)), Vector3(wx + bw * 0.14, h_gnd + bh + 1.2, wz)))
					elif is_mid and rng.randf() < 0.74:
						# Mid-rise desert apartment block (18..48 m, 5–12 stories with balconies!)
						bw = rng.randf_range(18.0, 38.0)
						bd = rng.randf_range(16.0, 32.0)
						bh = rng.randf_range(18.0, 48.0 * (1.0 - norm_d * 0.25))
						style_a = rng.randf_range(0.34, 0.56)
						col = tints_house[rng.randi() % tints_house.size()]
						if rng.randf() < 0.65:
							roof_xf.append(Transform3D(Basis().scaled(Vector3(bw * 0.32, 3.4, bd * 0.30)), Vector3(wx - bw * 0.15, h_gnd + bh + 0.8, wz + bd * 0.1)))
					else:
						# Low-rise stucco/terracotta desert house / warehouse (7..18 m)
						bw = rng.randf_range(14.0, 28.0)
						bd = rng.randf_range(12.0, 26.0)
						bh = rng.randf_range(7.5, 18.0)
						style_a = rng.randf_range(0.08, 0.24)
						col = tints_house[rng.randi() % tints_house.size()]

					var v_jit := rng.randf_range(0.88, 1.10)
					var rot_y := (PI * 0.5) * float(rng.randi() % 4)
					var bh_vis := bh + 7.0
					var bas := Basis(Vector3.UP, rot_y).scaled(Vector3(bw, bh_vis, bd))
					bld_xf.append(Transform3D(bas, Vector3(wx, h_gnd + bh - bh_vis * 0.5, wz)))
					bld_col.append(Color(clampf(col.r * v_jit, 0.1, 0.95), clampf(col.g * v_jit, 0.1, 0.95), clampf(col.b * v_jit, 0.1, 0.95), style_a))
					add_box_collider(wx, h_gnd - 4.0, h_gnd + bh, wz, bw, bd, rot_y)

		# Add extra secondary mosque dome on large cities
		if tier == 3:
			var mx := cx + 620.0; var mz := cz - 540.0
			var mgh := terrain_height(mx, mz)
			if mgh > 8.0:
				dome_xf.append(Transform3D(Basis().scaled(Vector3(16.0, 14.0, 16.0)), Vector3(mx, mgh + 17.0, mz)))
				dome_col.append(Color(0.14, 0.52, 0.60))
				min_xf.append(Transform3D(Basis().scaled(Vector3(3.0, 54.0, 3.0)), Vector3(mx + 18.0, mgh + 21.0, mz)))
				bld_xf.append(Transform3D(Basis().scaled(Vector3(40.0, 22.0, 40.0)), Vector3(mx, mgh + 5.0, mz)))
				bld_col.append(Color(0.86, 0.79, 0.66, 0.15))
				add_box_collider(mx, mgh - 4.0, mgh + 16.0, mz, 40.0, 40.0, 0.0)
				add_cyl_collider(mx + 18.0, mgh - 4.0, mgh + 48.0, mz, 3.2)

	# Small desert villages & roadside checkpoints (buried 6m foundations + solid 3D colliders!)
	for vs in VILLAGE_SPECS:
		var vx: float = float(vs[0]); var vz: float = float(vs[1]); var vr: float = float(vs[2])
		var vc := int(round(28.0 * density_mul))
		for _k in range(vc):
			var ang := rng.randf_range(0.0, TAU)
			var rr := sqrt(rng.randf()) * vr
			var wx := vx + cos(ang) * rr; var wz := vz + sin(ang) * rr
			if _near_any_highway(wx, wz, 52.0):
				continue
			var gh := terrain_height(wx, wz)
			if gh < 7.5:
				continue
			var bw := rng.randf_range(12.0, 26.0); var bd := rng.randf_range(11.0, 22.0)
			var bh := rng.randf_range(6.5, 22.0 if rr < vr * 0.38 else 12.5)
			var c: Color = tints_house[rng.randi() % tints_house.size()]
			var vrot := rng.randf_range(0.0, TAU)
			var bh_vis := bh + 7.0
			var bas := Basis(Vector3.UP, vrot).scaled(Vector3(bw, bh_vis, bd))
			bld_xf.append(Transform3D(bas, Vector3(wx, gh + bh - bh_vis * 0.5, wz)))
			bld_col.append(Color(c.r, c.g, c.b, 0.35 if bh > 16.0 else 0.14))
			add_box_collider(wx, gh - 4.0, gh + bh, wz, bw, bd, vrot)

	# High-detail industrial Middle-East Oil Refineries (distillation towers, Horton LPG spheres, pipe racks, berms & flares!)
	GroundBuilder.build_detailed_refinery(
		world_root, 4650.0, 11200.0, terrain_height(4650.0, 11200.0),
		"US", "Нефтеперераб. завод «Абадан-Юг»", tex_cache, flare_positions, ground_targets, cast_sh, true
	)
	GroundBuilder.build_detailed_refinery(
		world_root, -4800.0, -11600.0, terrain_height(-4800.0, -11600.0),
		"RU", "Нефтеперераб. завод «Дешт-Север»", tex_cache, flare_positions, ground_targets, cast_sh, false
	)

	# Create MultiMeshInstance3D batches (ONLY ~6 draw calls for entire desert civilization!!)
	var bld_mat := ShaderMaterial.new()
	bld_mat.shader = load("res://shaders/city_building.gdshader")
	bld_mat.set_shader_parameter("concrete_tex", tex_cache["asphalt_diff_4k"])
	bld_mat.set_shader_parameter("concrete_nor", tex_cache["asphalt_nor_4k"])

	if not bld_xf.is_empty():
		var bm := BoxMesh.new(); bm.size = Vector3.ONE
		_add_chunked_multimesh(world_root, "DesertCityBuildings", bm, bld_mat, bld_xf, bld_col, cast_sh, 0.0, 6500.0)

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.56, 0.53, 0.48); roof_mat.roughness = 0.84; roof_mat.metallic = 0.14
	if not roof_xf.is_empty():
		var rm := BoxMesh.new(); rm.size = Vector3.ONE
		_add_chunked_multimesh(world_root, "CityRooftopUnits", rm, roof_mat, roof_xf, [], cast_detail, 13000.0, 6500.0)

	if not dome_xf.is_empty():
		var dm := SphereMesh.new(); dm.radius = 1.0; dm.height = 2.0; dm.radial_segments = 16; dm.rings = 10
		var dmat := StandardMaterial3D.new()
		dmat.vertex_color_use_as_albedo = true; dmat.metallic = 0.62; dmat.roughness = 0.22; dmat.clearcoat_enabled = true; dmat.clearcoat = 0.8
		_add_chunked_multimesh(world_root, "MosqueDomes", dm, dmat, dome_xf, dome_col, cast_sh, 0.0, 6500.0)

	if not min_xf.is_empty():
		var cm := CylinderMesh.new(); cm.top_radius = 0.72; cm.bottom_radius = 1.0; cm.height = 1.0; cm.radial_segments = 10
		var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.84, 0.78, 0.66); cmat.roughness = 0.78; cmat.metallic = 0.12
		_add_chunked_multimesh(world_root, "MinaretsAndTowers", cm, cmat, min_xf, [], cast_sh, 0.0, 6500.0)

	if not tank_xf.is_empty():
		var tm := CylinderMesh.new(); tm.top_radius = 1.0; tm.bottom_radius = 1.0; tm.height = 1.0; tm.radial_segments = 16
		var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.86, 0.83, 0.77); tmat.roughness = 0.44; tmat.metallic = 0.36
		_add_chunked_multimesh(world_root, "OilRefineryTanks", tm, tmat, tank_xf, [], cast_sh, 0.0, 6500.0)

	if not mast_xf.is_empty():
		var spm := CylinderMesh.new(); spm.top_radius = 0.25; spm.bottom_radius = 1.0; spm.height = 1.0; spm.radial_segments = 6
		var spmat := StandardMaterial3D.new(); spmat.albedo_color = Color(0.75, 0.75, 0.76); spmat.metallic = 0.7; spmat.roughness = 0.38
		_add_chunked_multimesh(world_root, "SkyscraperSpires", spm, spmat, mast_xf, [], cast_detail, 14000.0, 6500.0)

	# Glowing orange gas-flare tips atop refinery stacks!
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.72, 0.24); fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.56, 0.14); fmat.emission_energy_multiplier = 9.0
	var fsph := SphereMesh.new(); fsph.radius = 4.2; fsph.height = 11.0; fsph.radial_segments = 8; fsph.rings = 5
	for fp in flare_positions:
		var fm := MeshInstance3D.new(); fm.mesh = fsph; fm.material_override = fmat
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fm.position = fp; world_root.add_child(fm)

	return flare_positions


# ============================================================================
# REAL 3D MULTI-SPAN CONCRETE RIVER HIGHWAY BRIDGES
# ============================================================================
static func _build_river_bridges(world_root: Node3D, tex_cache: Dictionary, preset: String) -> void:
	var cast_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset != "ulq" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_texture = tex_cache["asphalt_diff_4k"]
	deck_mat.albedo_color = Color(0.42, 0.40, 0.38)
	deck_mat.roughness = 0.80; deck_mat.uv1_scale = Vector3(1.0, 16.0, 1.0)
	var pier_mat := StandardMaterial3D.new()
	pier_mat.albedo_color = Color(0.76, 0.70, 0.60); pier_mat.roughness = 0.88
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.78, 0.30); line_mat.roughness = 0.65

	# Scan every highway segment for spans where terrain drops below y = 7.5 m (river channels!)
	for seg in HIGHWAY_SEGS:
		var a: Vector2 = seg[0]; var b: Vector2 = seg[1]
		var seg_len := a.distance_to(b)
		var dir := (b - a) / maxf(1.0, seg_len)
		var steps := int(ceil(seg_len / 55.0))
		var in_span := false
		var span_start := 0.0
		for i in range(steps + 1):
			var d := minf(float(i) * 55.0, seg_len)
			var pt := a + dir * d
			var low := terrain_height(pt.x, pt.y) < 8.5
			if low and not in_span:
				in_span = true; span_start = maxf(0.0, d - 120.0)
			elif (not low or i == steps) and in_span:
				in_span = false
				var span_end := minf(seg_len, d + 120.0)
				var blen := span_end - span_start
				if blen < 140.0:
					continue
				var mid := a + dir * ((span_start + span_end) * 0.5)
				var yaw := atan2(-dir.x, -dir.y)
				var deck_y := 16.5
				var bn := Node3D.new(); bn.name = "RiverBridge"
				bn.position = Vector3(mid.x, deck_y, mid.y)
				bn.rotation.y = yaw
				world_root.add_child(bn)

				var d_mi := MeshInstance3D.new()
				var dm := BoxMesh.new(); dm.size = Vector3(38.0, 3.8, blen)
				d_mi.mesh = dm; d_mi.material_override = deck_mat; d_mi.cast_shadow = cast_sh
				bn.add_child(d_mi)
				for rx in [-18.2, 18.2]:
					var r_mi := MeshInstance3D.new()
					var rm := BoxMesh.new(); rm.size = Vector3(1.8, 3.4, blen)
					r_mi.mesh = rm; r_mi.material_override = pier_mat; r_mi.cast_shadow = cast_sh
					r_mi.position = Vector3(rx, 3.2, 0.0); bn.add_child(r_mi)
				var cl := MeshInstance3D.new()
				var clm := BoxMesh.new(); clm.size = Vector3(1.1, 0.2, blen * 0.96)
				cl.mesh = clm; cl.material_override = line_mat; cl.position = Vector3(0.0, 2.0, 0.0)
				bn.add_child(cl)

				# Twin concrete bridge piers planted deep into riverbed every 115 m + exact abutment & deck colliders!
				var cy_b := cos(yaw); var sy_b := sin(yaw)
				_bridges.append([mid.x, mid.y, 19.0, blen * 0.5, deck_y + 1.9, cy_b, sy_b])
				add_box_collider(mid.x, deck_y - 1.9, deck_y + 1.9, mid.y, 38.0, blen, yaw, true)
				for rx_c in [-18.2, 18.2]:
					var rwx := mid.x + float(rx_c) * cy_b
					var rwz := mid.y - float(rx_c) * sy_b
					add_box_collider(rwx, deck_y + 1.5, deck_y + 4.9, rwz, 2.0, blen, yaw, false)
				var n_piers := maxi(2, int(blen / 115.0))
				var pm_box := BoxMesh.new(); pm_box.size = Vector3(32.0, 44.0, 7.5)
				for pi in range(1, n_piers):
					var pz := -blen * 0.5 + (float(pi) / float(n_piers)) * blen
					var p_mi := MeshInstance3D.new(); p_mi.mesh = pm_box; p_mi.material_override = pier_mat
					p_mi.cast_shadow = cast_sh; p_mi.position = Vector3(0.0, -23.5, pz)
					bn.add_child(p_mi)
					var pwx := mid.x + pz * sy_b
					var pwz := mid.y + pz * cy_b
					add_box_collider(pwx, deck_y - 44.0, deck_y - 1.5, pwz, 32.0, 7.5, yaw, false)
				# Solid sloped earthen/concrete end abutments sealing bridge ends to riverbanks
				for end_s in [-1.0, 1.0]:
					var ab_mi := MeshInstance3D.new()
					var ab_m := BoxMesh.new(); ab_m.size = Vector3(38.0, 26.0, 18.0)
					ab_mi.mesh = ab_m; ab_mi.material_override = pier_mat; ab_mi.cast_shadow = cast_sh
					ab_mi.position = Vector3(0.0, -14.2, float(end_s) * (blen * 0.5 - 6.0))
					bn.add_child(ab_mi)


# ============================================================================
# LIVE DESERT HIGHWAY & CITY BOULEVARD TRAFFIC (168 INDESTRUCTIBLE 3D VEHICLES!)
# 4 real 3D vehicle classes (KamAZ-55111 truck, Stryker 8x8 APC, HMMWV, pickup)
# GPU-instanced in just 4 MultiMesh draw calls — purely ambient, cannot be destroyed!
# ============================================================================
static func create_road_vehicle_material(vtype: int) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/road_vehicle_pbr.gdshader")
	sm.set_shader_parameter("vehicle_type", vtype)
	var a_alb: Texture2D = load("res://assets/textures/ground/armor_detail_albedo.png") as Texture2D
	var a_nor: Texture2D = load("res://assets/textures/ground/armor_detail_normal.png") as Texture2D
	var a_wr: Texture2D = load("res://assets/textures/ground/armor_rough_wear.png") as Texture2D
	var t_alb: Texture2D = load("res://assets/textures/ground/road_veh_tarp_alb.png") as Texture2D
	var t_nor: Texture2D = load("res://assets/textures/ground/road_veh_tarp_nor.png") as Texture2D
	var tr_nor: Texture2D = load("res://assets/textures/ground/tracks_normal.png") as Texture2D
	if a_alb: sm.set_shader_parameter("armor_alb", a_alb)
	if a_nor: sm.set_shader_parameter("armor_nor", a_nor)
	if a_wr: sm.set_shader_parameter("armor_wear", a_wr)
	if t_alb: sm.set_shader_parameter("tarp_alb", t_alb)
	elif a_alb: sm.set_shader_parameter("tarp_alb", a_alb)
	if t_nor: sm.set_shader_parameter("tarp_nor", t_nor)
	elif a_nor: sm.set_shader_parameter("tarp_nor", a_nor)
	if tr_nor: sm.set_shader_parameter("tire_nor", tr_nor)
	elif a_nor: sm.set_shader_parameter("tire_nor", a_nor)
	return sm


static func _build_desert_traffic(world_root: Node3D, preset: String) -> Dictionary:
	var count := 64 if preset == "ulq" else (112 if preset == "low" else 168)
	var mesh_paths := [
		"res://assets/models/sam_real/road_kamaz.obj",
		"res://assets/models/sam_real/road_stryker.obj",
		"res://assets/models/sam_real/road_humvee.obj",
		"res://assets/models/sam_real/road_pickup.obj",
	]
	var type_scales := [1.55, 1.48, 1.45, 1.42]
	var type_palettes := [
		[Color(0.46, 0.44, 0.31), Color(0.58, 0.50, 0.36), Color(0.36, 0.39, 0.28), Color(0.66, 0.58, 0.42)], # KamAZ trucks (olive/sand/khaki)
		[Color(0.62, 0.54, 0.40), Color(0.51, 0.46, 0.35), Color(0.44, 0.43, 0.34)],                          # Stryker 8x8 APCs (CARC desert/olive)
		[Color(0.68, 0.58, 0.42), Color(0.56, 0.49, 0.36), Color(0.41, 0.42, 0.33)],                          # HMMWV patrol
		[Color(0.78, 0.74, 0.66), Color(0.58, 0.48, 0.36), Color(0.28, 0.29, 0.31), Color(0.56, 0.28, 0.22), Color(0.32, 0.42, 0.48)], # Desert pickups
	]
	var loaded_meshes: Array = []
	for mp in mesh_paths:
		var m_res: Mesh = load(mp) as Mesh
		if m_res == null:
			var fb := BoxMesh.new(); fb.size = Vector3(2.8, 2.4, 7.2)
			m_res = fb
		loaded_meshes.append(m_res)

	var rng := RandomNumberGenerator.new(); rng.seed = 44128
	var buckets := [[], [], [], []]
	for i in range(count):
		var si := i % HIGHWAY_SEGS.size()
		var seg: Array = HIGHWAY_SEGS[si]
		var a: Vector2 = seg[0]; var b: Vector2 = seg[1]
		var dir_sign := 1.0 if (i % 2 == 0) else -1.0
		var t := rng.randf()
		var roll := rng.randf()
		var vtype := 0 if roll < 0.30 else (1 if roll < 0.52 else (2 if roll < 0.76 else 3))
		var spd := rng.randf_range(16.0, 24.0) if vtype <= 1 else rng.randf_range(24.0, 36.0)
		var base_s: float = float(type_scales[vtype]) * rng.randf_range(0.94, 1.06)
		var sc := Vector3(base_s, base_s, base_s)
		var pal: Array = type_palettes[vtype]
		var c: Color = pal[rng.randi() % pal.size()]
		var seg_len := maxf(1.0, a.distance_to(b))
		var d2 := (b - a) / seg_len
		var perp := Vector2(-d2.y, d2.x) * (7.6 * dir_sign)
		var p2 := a.lerp(b, t) + perp
		var yaw := atan2(-(d2.x * dir_sign), -(d2.y * dir_sign)) + (PI if vtype == 0 else 0.0)
		var item := {
			"vtype": vtype, "slot": (buckets[vtype] as Array).size(),
			"a": a, "b": b, "len": seg_len, "d2": d2, "perp": perp,
			"t": t, "sign": dir_sign, "spd": spd, "sc": sc, "yaw": yaw, "col": c, "p2": p2
		}
		(buckets[vtype] as Array).append(item)

	var mm_list: Array = []
	var all_list: Array = []
	var tnames := ["RoadTraffic_KamAZ", "RoadTraffic_Stryker", "RoadTraffic_HMMWV", "RoadTraffic_Pickup"]
	for vt in range(4):
		var bk: Array = buckets[vt]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = loaded_meshes[vt]
		mm.instance_count = bk.size()
		for k in range(bk.size()):
			var tv: Dictionary = bk[k]
			var p2: Vector2 = tv["p2"]
			var fwd2: Vector2 = (tv["d2"] as Vector2) * float(tv["sign"])
			var py := road_surface_y(p2.x, p2.y)
			var py_f := road_surface_y(p2.x + fwd2.x * 5.0, p2.y + fwd2.y * 5.0)
			var pitch_s := clampf(atan2(py_f - py, 5.0), -0.32, 0.32) * (-1.0 if vt == 0 else 1.0)
			var bs := Basis(Vector3.UP, float(tv["yaw"])) * Basis(Vector3.RIGHT, pitch_s)
			mm.set_instance_color(k, tv["col"])
			mm.set_instance_transform(k, Transform3D(bs.scaled(tv["sc"]), Vector3(p2.x, py + 0.04, p2.y)))
			all_list.append(tv)
		var mmi := MultiMeshInstance3D.new(); mmi.name = tnames[vt]
		mmi.multimesh = mm
		mmi.material_override = create_road_vehicle_material(vt)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset in ["medium", "high", "movie"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 18000.0
		world_root.add_child(mmi)
		mm_list.append(mm)
	return {"mm": mm_list[0], "mms": mm_list, "list": all_list}


# ============================================================================
# DETAILED 3D DATE PALMS & RIVERSIDE OASIS TREES (with solid curved trunks!)
# ============================================================================
static func _add_branch_tube(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, segs: int = 5) -> void:
	var axis := p1 - p0
	var length := axis.length()
	if length < 0.01:
		return
	var up := axis / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var t1 := up.cross(ref).normalized()
	var t2 := up.cross(t1).normalized()
	for i in range(segs):
		var a0 := (float(i) / segs) * TAU
		var a1 := (float(i + 1) / segs) * TAU
		var d0 := t1 * cos(a0) + t2 * sin(a0)
		var d1 := t1 * cos(a1) + t2 * sin(a1)
		var v00 := p0 + d0 * r0
		var v10 := p0 + d1 * r0
		var v01 := p1 + d0 * r1
		var v11 := p1 + d1 * r1
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var v_top := length * 0.28
		st.set_normal(d0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
		st.set_normal(d0); st.set_uv(Vector2(u0, v_top)); st.add_vertex(v01)
		st.set_normal(d1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(v10)
		st.set_normal(d1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(v10)
		st.set_normal(d0); st.set_uv(Vector2(u0, v_top)); st.add_vertex(v01)
		st.set_normal(d1); st.set_uv(Vector2(u1, v_top)); st.add_vertex(v11)


static func _add_leaf_card(st: SurfaceTool, center: Vector3, right: Vector3, up_dir: Vector3, w: float, h: float, arch: float = 0.22) -> void:
	var hw := w * 0.5
	var n := right.cross(up_dir).normalized()
	var bl := center - right * hw
	var br := center + right * hw
	var ml := center - right * hw + up_dir * (h * 0.5) + n * (h * arch)
	var mr := center + right * hw + up_dir * (h * 0.5) + n * (h * arch)
	var tl := center - right * (hw * 0.85) + up_dir * h
	var tr := center + right * (hw * 0.85) + up_dir * h
	st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(bl)
	st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(br)
	st.set_normal(n); st.set_uv(Vector2(0, 0.5)); st.add_vertex(ml)
	st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(br)
	st.set_normal(n); st.set_uv(Vector2(1, 0.5)); st.add_vertex(mr)
	st.set_normal(n); st.set_uv(Vector2(0, 0.5)); st.add_vertex(ml)
	st.set_normal(n); st.set_uv(Vector2(0, 0.5)); st.add_vertex(ml)
	st.set_normal(n); st.set_uv(Vector2(1, 0.5)); st.add_vertex(mr)
	st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(tl)
	st.set_normal(n); st.set_uv(Vector2(1, 0.5)); st.add_vertex(mr)
	st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(tr)
	st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(tl)


static func _build_date_palm_meshes() -> Array:
	# Authentic curved Iranian date-palm: 3-segment tapered ringed trunk + 9 arching frond cards!
	var st_w := SurfaceTool.new(); st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_l := SurfaceTool.new(); st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p0 := Vector3(0.0, -2.8, 0.0)
	var p1 := Vector3(0.45, 4.6, 0.18)
	var p2 := Vector3(0.95, 9.8, 0.35)
	var p3 := Vector3(1.10, 14.2, 0.40)
	_add_branch_tube(st_w, p0, p1, 0.58, 0.44, 6)
	_add_branch_tube(st_w, p1, p2, 0.44, 0.34, 6)
	_add_branch_tube(st_w, p2, p3, 0.34, 0.28, 6)
	for i in range(8):
		var a := (float(i) / 8.0) * TAU + 0.2
		var dir := Vector3(cos(a), 0.28 if (i % 2 == 0) else -0.06, sin(a)).normalized()
		var right := dir.cross(Vector3.UP).normalized()
		_add_leaf_card(st_l, p3 - Vector3(0.0, 0.4, 0.0), right, dir, 3.6, 6.8, -0.34)
	for j in range(4):
		var a := (float(j) / 4.0) * TAU + 0.65
		var dir := Vector3(cos(a) * 0.55, 0.84, sin(a) * 0.55).normalized()
		var right := dir.cross(Vector3.UP).normalized()
		_add_leaf_card(st_l, p3, right, dir, 3.2, 5.2, -0.22)
	st_w.generate_tangents()
	return [st_w.commit(), st_l.commit()]


static func _build_oasis_tree_meshes() -> Array:
	# Desert olive/tamarisk broadleaf tree: solid forked trunk + 5 limbs + lush arched 4K leaf crowns
	var st_w := SurfaceTool.new(); st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_l := SurfaceTool.new(); st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_branch_tube(st_w, Vector3(0.0, -2.8, 0.0), Vector3(0.15, 5.8, -0.10), 0.78, 0.46, 6)
	var boughs := [
		[Vector3(0.12, 5.0, -0.08), Vector3( 3.6, 10.2,  1.8), 0.32],
		[Vector3(0.12, 5.2, -0.08), Vector3(-3.4, 10.5,  2.2), 0.30],
		[Vector3(0.12, 5.4, -0.08), Vector3(-2.4, 10.8, -3.2), 0.30],
		[Vector3(0.12, 5.1, -0.08), Vector3( 3.0, 10.0, -2.9), 0.28],
		[Vector3(0.15, 5.6, -0.10), Vector3( 0.2, 13.0,  0.3), 0.32],
	]
	for b in boughs:
		var p0: Vector3 = b[0]; var p1: Vector3 = b[1]; var r0: float = b[2]
		_add_branch_tube(st_w, p0, p1, r0, r0 * 0.25, 5)
		var out_d := (p1 - p0).normalized()
		var r1 := out_d.cross(Vector3.UP)
		if r1.length_squared() < 0.04: r1 = Vector3.RIGHT
		r1 = r1.normalized()
		var r2 := out_d.cross(r1).normalized()
		var ctr := p1 - Vector3(0.0, 1.35, 0.0)
		_add_leaf_card(st_l, ctr, r1, Vector3.UP, 6.4, 6.2, 0.24)
		_add_leaf_card(st_l, ctr, r2, (Vector3.UP * 0.85 + out_d * 0.52).normalized(), 6.2, 6.0, 0.22)
	st_w.generate_tangents()
	return [st_w.commit(), st_l.commit()]


static func _build_oasis_groves(world_root: Node3D, tex_cache: Dictionary, detail_level: int, preset: String) -> Array:
	var target := 1100 if detail_level == 0 else (2100 if detail_level == 1 else 3200)
	var rng := RandomNumberGenerator.new(); rng.seed = 90881
	var palm_xf: Array[Transform3D] = []; var palm_col: Array[Color] = []
	var oak_xf: Array[Transform3D] = []; var oak_col: Array[Color] = []

	# 1. Lush date-palm & olive groves hugging the main desert river + both tributaries!
	for _i in range(int(target * 0.68)):
		var wx: float; var wz: float
		var branch := rng.randf()
		if branch < 0.58:
			wz = rng.randf_range(-26000.0, 26000.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wx = main_river_x(wz) + side * rng.randf_range(380.0, 1280.0)
		elif branch < 0.80:
			wx = rng.randf_range(-19200.0, -600.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wz = west_trib_z(wx) + side * rng.randf_range(300.0, 980.0)
		else:
			wx = rng.randf_range(600.0, 19200.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wz = east_trib_z(wx) + side * rng.randf_range(300.0, 980.0)
		var h := terrain_height(wx, wz)
		if h < 4.5 or _near_any_highway(wx, wz, 55.0):
			continue
		if Vector2(wx - 4650.0, wz - 11200.0).length() < 380.0 or Vector2(wx + 4800.0, wz + 11600.0).length() < 360.0:
			continue
		var sc := rng.randf_range(0.95, 1.85)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.88, 1.25), sc)), Vector3(wx, h - 0.85, wz))
		var v := rng.randf_range(0.82, 1.16)
		if rng.randf() < 0.65:
			palm_xf.append(xf); palm_col.append(Color(0.88 * v, 1.02 * v, 0.72 * v))
		else:
			oak_xf.append(xf); oak_col.append(Color(0.84 * v, 0.94 * v, 0.64 * v))

	# 2. Airbase perimeter palms & city park oasis trees (visible right on takeoff!)
	for bp in [BASE_RU, BASE_US]:
		for _g in range(85):
			var lx := rng.randf_range(-1100.0, 1100.0)
			var lz := rng.randf_range(-1450.0, 1450.0)
			if lx > -320.0 and lx < 420.0 and absf(lz) < 1380.0: continue
			if absf(lx) < 230.0: continue
			var wx: float = bp.x + lx; var wz: float = bp.z + lz
			var h := terrain_height(wx, wz)
			var sc := rng.randf_range(1.0, 1.65)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc)), Vector3(wx, h - 0.85, wz))
			var v := rng.randf_range(0.86, 1.15)
			if rng.randf() < 0.70:
				palm_xf.append(xf); palm_col.append(Color(0.90 * v, 1.00 * v, 0.72 * v))
			else:
				oak_xf.append(xf); oak_col.append(Color(0.86 * v, 0.92 * v, 0.64 * v))

	for cs in CITY_SPECS:
		var cx: float = float(cs[1]); var cz: float = float(cs[2]); var cr: float = float(cs[3])
		for _k in range(int(60 * (float(target) / 3200.0))):
			var ang := rng.randf_range(0.0, TAU); var rr := rng.randf_range(cr * 0.72, cr * 1.32)
			var wx := cx + cos(ang) * rr; var wz := cz + sin(ang) * rr
			var h := terrain_height(wx, wz)
			if h < 6.0 or _near_any_highway(wx, wz, 50.0): continue
			if Vector2(wx - 4650.0, wz - 11200.0).length() < 380.0 or Vector2(wx + 4800.0, wz + 11600.0).length() < 360.0: continue
			if bool(check_point_collision(Vector3(wx, h + 2.0, wz), 5.0)["hit"]): continue
			var sc := rng.randf_range(0.95, 1.55)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc)), Vector3(wx, h - 0.85, wz))
			palm_xf.append(xf); palm_col.append(Color(0.88, 0.98, 0.70))

	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_texture = tex_cache["tree_bark_diff"]
	bark_mat.albedo_color = Color(0.88, 0.76, 0.62)
	bark_mat.normal_enabled = true
	bark_mat.normal_texture = tex_cache["tree_bark_nor"]
	bark_mat.normal_scale = 0.85
	bark_mat.roughness = 0.94
	bark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var fol_sh: Shader = load("res://shaders/foliage_tree.gdshader")
	var palm_mat := ShaderMaterial.new(); palm_mat.shader = fol_sh
	palm_mat.set_shader_parameter("leaf_tex", tex_cache["tree_pine_bough_4k"])
	palm_mat.set_shader_parameter("alpha_cutoff", 0.34)
	var oak_mat := ShaderMaterial.new(); oak_mat.shader = fol_sh
	oak_mat.set_shader_parameter("leaf_tex", tex_cache["tree_broadleaf_4k"])
	oak_mat.set_shader_parameter("alpha_cutoff", 0.36)

	var cast_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset in ["medium", "high", "movie"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var palm_m := _build_date_palm_meshes()
	var oak_m := _build_oasis_tree_meshes()

	for spec in [
		["Palm", palm_xf, palm_col, palm_m[0], palm_m[1], palm_mat],
		["OasisOak", oak_xf, oak_col, oak_m[0], oak_m[1], oak_mat],
	]:
		var sname: String = spec[0]; var xfs: Array = spec[1]; var cols: Array = spec[2]
		if xfs.is_empty(): continue
		_add_chunked_multimesh(world_root, sname + "Trunks", spec[3], bark_mat, xfs, [], cast_sh, 24000.0, 5500.0)
		_add_chunked_multimesh(world_root, sname + "Foliage4K", spec[4], spec[5], xfs, cols, cast_sh, 24000.0, 5500.0)

	return [palm_mat, oak_mat]


static func _build_arched_shelter_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var w := 42.0; var h := 26.0; var l := 72.0
	for s in range(segs):
		var a0 := (float(s) / segs) * PI
		var a1 := (float(s + 1) / segs) * PI
		var x0 := cos(a0) * w * 0.5; var y0 := sin(a0) * h
		var x1 := cos(a1) * w * 0.5; var y1 := sin(a1) * h
		var n0 := Vector3(cos(a0), sin(a0), 0.0).normalized()
		var n1 := Vector3(cos(a1), sin(a1), 0.0).normalized()
		var v00 := Vector3(x0, y0, -l * 0.5); var v01 := Vector3(x0, y0, l * 0.5)
		var v10 := Vector3(x1, y1, -l * 0.5); var v11 := Vector3(x1, y1, l * 0.5)
		st.set_normal(n0); st.set_uv(Vector2(float(s) / segs, 0)); st.add_vertex(v00)
		st.set_normal(n1); st.set_uv(Vector2(float(s + 1) / segs, 0)); st.add_vertex(v10)
		st.set_normal(n0); st.set_uv(Vector2(float(s) / segs, 1)); st.add_vertex(v01)
		st.set_normal(n1); st.set_uv(Vector2(float(s + 1) / segs, 0)); st.add_vertex(v10)
		st.set_normal(n1); st.set_uv(Vector2(float(s + 1) / segs, 1)); st.add_vertex(v11)
		st.set_normal(n0); st.set_uv(Vector2(float(s) / segs, 1)); st.add_vertex(v01)
		# Back solid wall
		var bc := Vector3(0.0, 0.0, -l * 0.5)
		st.set_normal(Vector3.FORWARD); st.add_vertex(bc)
		st.set_normal(Vector3.FORWARD); st.add_vertex(v10)
		st.set_normal(Vector3.FORWARD); st.add_vertex(v00)
	st.generate_tangents()
	return st.commit()


static func _build_airfields(world_root: Node3D, tex_cache: Dictionary, radar_dishes: Array, ground_targets: Array) -> Dictionary:
	var rwy_sh: Shader = load("res://shaders/runway_asphalt.gdshader")
	var asph_mat := ShaderMaterial.new(); asph_mat.shader = rwy_sh
	asph_mat.set_shader_parameter("albedo_tex", tex_cache["asphalt_diff_4k"])
	asph_mat.set_shader_parameter("normal_tex", tex_cache["asphalt_nor_4k"])
	asph_mat.set_shader_parameter("rough_tex", tex_cache["asphalt_rough_4k"])
	asph_mat.set_shader_parameter("wear_tex", tex_cache["road_wear_4k"])
	asph_mat.set_shader_parameter("base_tint", Color(0.42, 0.40, 0.37))
	asph_mat.set_shader_parameter("is_runway", 1.0)
	asph_mat.set_shader_parameter("is_concrete", 0.0)
	asph_mat.set_shader_parameter("uv_scale_m", 0.042)

	var concrete_mat := ShaderMaterial.new(); concrete_mat.shader = rwy_sh
	concrete_mat.set_shader_parameter("albedo_tex", tex_cache["asphalt_diff_4k"])
	concrete_mat.set_shader_parameter("normal_tex", tex_cache["asphalt_nor_4k"])
	concrete_mat.set_shader_parameter("rough_tex", tex_cache["asphalt_rough_4k"])
	concrete_mat.set_shader_parameter("wear_tex", tex_cache["road_wear_4k"])
	concrete_mat.set_shader_parameter("base_tint", Color(0.74, 0.69, 0.60))
	concrete_mat.set_shader_parameter("is_runway", 0.0)
	concrete_mat.set_shader_parameter("is_concrete", 1.0)
	concrete_mat.set_shader_parameter("uv_scale_m", 0.048)

	var paint_white := StandardMaterial3D.new()
	paint_white.albedo_color = Color(0.88, 0.85, 0.78); paint_white.roughness = 0.76
	var paint_yellow := StandardMaterial3D.new()
	paint_yellow.albedo_color = Color(0.90, 0.72, 0.22); paint_yellow.roughness = 0.70

	# Desert-camo weathered concrete HAS shelters, sandstone ATC tower & white fuel tanks!
	var conc_sh: Shader = load("res://shaders/concrete_hangar.gdshader")
	var has_mat := ShaderMaterial.new(); has_mat.shader = conc_sh
	has_mat.set_shader_parameter("albedo_tex", tex_cache["metal_diff_4k"])
	has_mat.set_shader_parameter("normal_tex", tex_cache["metal_nor_4k"])
	has_mat.set_shader_parameter("base_tint", Color(0.68, 0.59, 0.45))
	has_mat.set_shader_parameter("base_metallic", 0.14)
	has_mat.set_shader_parameter("base_roughness", 0.78)
	has_mat.set_shader_parameter("uv_freq", 0.075)

	var tower_mat := ShaderMaterial.new(); tower_mat.shader = conc_sh
	tower_mat.set_shader_parameter("albedo_tex", tex_cache["asphalt_diff_4k"])
	tower_mat.set_shader_parameter("normal_tex", tex_cache["asphalt_nor_4k"])
	tower_mat.set_shader_parameter("base_tint", Color(0.82, 0.76, 0.66))
	tower_mat.set_shader_parameter("base_metallic", 0.04)
	tower_mat.set_shader_parameter("base_roughness", 0.80)
	tower_mat.set_shader_parameter("uv_freq", 0.06)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.06, 0.16, 0.22)
	glass_mat.metallic = 0.86; glass_mat.roughness = 0.03; glass_mat.clearcoat_enabled = true; glass_mat.clearcoat = 1.0

	var fuel_mat := ShaderMaterial.new(); fuel_mat.shader = conc_sh
	fuel_mat.set_shader_parameter("albedo_tex", tex_cache["metal_diff_4k"])
	fuel_mat.set_shader_parameter("normal_tex", tex_cache["metal_nor_4k"])
	fuel_mat.set_shader_parameter("base_tint", Color(0.84, 0.86, 0.85))
	fuel_mat.set_shader_parameter("base_metallic", 0.36)
	fuel_mat.set_shader_parameter("base_roughness", 0.42)
	fuel_mat.set_shader_parameter("uv_freq", 0.09)

	var truck_mat := StandardMaterial3D.new()
	truck_mat.albedo_color = Color(0.64, 0.56, 0.41); truck_mat.roughness = 0.74; truck_mat.metallic = 0.12

	var light_amber := StandardMaterial3D.new()
	light_amber.albedo_color = Color(1.0, 0.90, 0.42); light_amber.emission_enabled = true
	light_amber.emission = Color(1.0, 0.82, 0.22); light_amber.emission_energy_multiplier = 2.6
	var light_green := StandardMaterial3D.new()
	light_green.albedo_color = Color(0.25, 1.0, 0.48); light_green.emission_enabled = true
	light_green.emission = Color(0.20, 0.98, 0.45); light_green.emission_energy_multiplier = 3.2
	var light_red := StandardMaterial3D.new()
	light_red.albedo_color = Color(1.0, 0.24, 0.20); light_red.emission_enabled = true
	light_red.emission = Color(1.0, 0.20, 0.16); light_red.emission_energy_multiplier = 3.8

	var has_mesh := _build_arched_shelter_mesh()
	var l_sph := SphereMesh.new(); l_sph.radius = 1.15; l_sph.height = 2.3; l_sph.radial_segments = 8; l_sph.rings = 4

	for pair in [["RU", BASE_RU], ["US", BASE_US]]:
		var fac: String = pair[0]; var bp: Vector3 = pair[1]
		var bg := Node3D.new(); bg.name = "Airfield_" + fac
		var gy := AIRFIELD_ELEV + 0.6
		bg.position = Vector3(bp.x, gy, bp.z)
		world_root.add_child(bg)

		# Massive 3,000 m x 114 m real-scale desert military runway!
		var rwy := MeshInstance3D.new()
		var rb := BoxMesh.new(); rb.size = Vector3(114.0, 4.0, 3000.0)
		rwy.mesh = rb; rwy.material_override = asph_mat; rwy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bg.add_child(rwy)

		var taxi := MeshInstance3D.new()
		var txb := BoxMesh.new(); txb.size = Vector3(44.0, 3.6, 2750.0)
		taxi.mesh = txb; taxi.material_override = concrete_mat; taxi.position = Vector3(135.0, -0.1, 0.0)
		bg.add_child(taxi)
		for cz in [-1220.0, -420.0, 420.0, 1220.0]:
			var conn := MeshInstance3D.new()
			var cnb := BoxMesh.new(); cnb.size = Vector3(85.0, 3.6, 38.0)
			conn.mesh = cnb; conn.material_override = concrete_mat; conn.position = Vector3(82.0, -0.1, cz)
			bg.add_child(conn)
		var apron := MeshInstance3D.new()
		var apb := BoxMesh.new(); apb.size = Vector3(170.0, 3.5, 1260.0)
		apron.mesh = apb; apron.material_override = concrete_mat; apron.position = Vector3(230.0, -0.15, 0.0)
		bg.add_child(apron)

		var dash_m := BoxMesh.new(); dash_m.size = Vector3(2.8, 0.16, 48.0)
		for dz in range(-1320, 1321, 96):
			var dm := MeshInstance3D.new(); dm.mesh = dash_m; dm.material_override = paint_white
			dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dm.position = Vector3(0.0, 2.04, float(dz)); bg.add_child(dm)
		var key_m := BoxMesh.new(); key_m.size = Vector3(4.2, 0.16, 56.0)
		for end_z in [-1445.0, 1445.0]:
			for kx in [-40.0, -30.0, -20.0, -10.0, 10.0, 20.0, 30.0, 40.0]:
				var km := MeshInstance3D.new(); km.mesh = key_m; km.material_override = paint_white
				km.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				km.position = Vector3(kx, 2.04, end_z); bg.add_child(km)
		var edge_m := BoxMesh.new(); edge_m.size = Vector3(1.8, 0.16, 2960.0)
		for ex in [-51.0, 51.0]:
			var em := MeshInstance3D.new(); em.mesh = edge_m; em.material_override = paint_white
			em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			em.position = Vector3(ex, 2.04, 0.0); bg.add_child(em)
		var tline_m := BoxMesh.new(); tline_m.size = Vector3(1.4, 0.16, 2680.0)
		var tlm := MeshInstance3D.new(); tlm.mesh = tline_m; tlm.material_override = paint_yellow
		tlm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tlm.position = Vector3(135.0, 1.74, 0.0); bg.add_child(tlm)

		for lz in range(-1420, 1421, 200):
			for sx in [-60.0, 60.0]:
				var lm := MeshInstance3D.new(); lm.mesh = l_sph; lm.material_override = light_amber
				lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lm.position = Vector3(sx, 3.2, float(lz)); bg.add_child(lm)
		for tx in [-42.0, -21.0, 0.0, 21.0, 42.0]:
			var lg := MeshInstance3D.new(); lg.mesh = l_sph; lg.material_override = light_green
			lg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lg.position = Vector3(tx, 3.2, 1495.0); bg.add_child(lg)
			var lr := MeshInstance3D.new(); lr.mesh = l_sph; lr.material_override = light_red
			lr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lr.position = Vector3(tx, 3.2, -1495.0); bg.add_child(lr)

		# 7 Desert-Camo Hardened Aircraft Shelters (HAS) — blast doors, JBD, bowsers & T-walls added via GroundBuilder!
		for hi in range(-3, 4):
			var hz_s := float(hi) * 180.0
			var hm := MeshInstance3D.new()
			hm.mesh = has_mesh; hm.material_override = has_mat
			hm.rotation_degrees.y = -90.0
			hm.position = Vector3(252.0, 1.0, hz_s)
			bg.add_child(hm)
			add_box_collider(bp.x + 252.0, gy - 2.0, gy + 26.5, bp.z + hz_s, 72.0, 42.0, 0.0)

		# Create depot_root FIRST so hazard stripes, roofs, stairs & valves stay bound inside depot_root (ZERO floating rings!)
		var depot_root := Node3D.new(); depot_root.position = Vector3(-230.0, 0.0, 360.0); bg.add_child(depot_root)
		var tank_cyl := CylinderMesh.new(); tank_cyl.top_radius = 18.0; tank_cyl.bottom_radius = 18.0; tank_cyl.height = 24.0; tank_cyl.radial_segments = 22
		for fi in [-2, -1, 0, 1, 2]:
			var fz_l := float(fi) * 48.0
			var fm := MeshInstance3D.new(); fm.mesh = tank_cyl; fm.material_override = fuel_mat
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			fm.position = Vector3(0.0, 9.0, fz_l); depot_root.add_child(fm)
			add_cyl_collider(bp.x - 230.0, gy - 3.0, gy + 21.6, bp.z + 360.0 + fz_l, 18.4)

		GroundBuilder.enhance_airfield_base(
			bg, bp, gy, fac, tex_cache, radar_dishes, light_red, light_amber,
			has_mat, tower_mat, fuel_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, depot_root
		)

		# Multi-tier ATC Control Tower + spinning surveillance radar + radome + exact 3D colliders!
		var t_base := MeshInstance3D.new()
		var tbc := CylinderMesh.new(); tbc.top_radius = 12.0; tbc.bottom_radius = 16.0; tbc.height = 62.0; tbc.radial_segments = 8
		t_base.mesh = tbc; t_base.material_override = tower_mat; t_base.position = Vector3(-142.0, 27.0, -140.0)
		bg.add_child(t_base)
		var t_cab := MeshInstance3D.new()
		var tcc := CylinderMesh.new(); tcc.top_radius = 19.0; tcc.bottom_radius = 15.0; tcc.height = 14.0; tcc.radial_segments = 8
		t_cab.mesh = tcc; t_cab.material_override = glass_mat; t_cab.position = Vector3(-142.0, 64.0, -140.0)
		bg.add_child(t_cab)
		var t_roof := MeshInstance3D.new()
		var trc := CylinderMesh.new(); trc.top_radius = 21.0; trc.bottom_radius = 19.5; trc.height = 3.5; trc.radial_segments = 8
		t_roof.mesh = trc; t_roof.material_override = tower_mat; t_roof.position = Vector3(-142.0, 72.5, -140.0)
		bg.add_child(t_roof)
		add_cyl_collider(bp.x - 142.0, gy - 4.0, gy + 58.0, bp.z - 140.0, 16.5)
		add_cyl_collider(bp.x - 142.0, gy + 57.0, gy + 88.0, bp.z - 140.0, 20.5)
		var beacon := MeshInstance3D.new()
		beacon.mesh = l_sph; beacon.material_override = light_red; beacon.position = Vector3(-142.0, 90.0, -140.0)
		beacon.scale = Vector3(2.2, 2.2, 2.2); bg.add_child(beacon)

		var dish := Node3D.new(); dish.position = Vector3(-142.0, 80.0, -140.0); bg.add_child(dish)
		var d_bar := MeshInstance3D.new()
		var dbm := BoxMesh.new(); dbm.size = Vector3(32.0, 8.5, 2.8)
		d_bar.mesh = dbm; d_bar.material_override = paint_white; dish.add_child(d_bar)
		var d_mast := MeshInstance3D.new()
		var dmm := CylinderMesh.new(); dmm.top_radius = 1.6; dmm.bottom_radius = 2.4; dmm.height = 9.0
		d_mast.mesh = dmm; d_mast.material_override = tower_mat; d_mast.position = Vector3(0.0, -4.5, 0.0); dish.add_child(d_mast)
		radar_dishes.append(dish)

		var dome := MeshInstance3D.new()
		var d_sph := SphereMesh.new(); d_sph.radius = 18.0; d_sph.height = 36.0; d_sph.radial_segments = 16; d_sph.rings = 10
		dome.mesh = d_sph; dome.material_override = paint_white; dome.position = Vector3(-200.0, 22.0, -260.0)
		bg.add_child(dome)
		add_cyl_collider(bp.x - 200.0, gy - 4.0, gy + 39.0, bp.z - 260.0, 18.5)

		ground_targets.append({
			"faction": fac, "kind": "RADAR", "tag": "[РЛС]", "name": "РЛС аэродрома",
			"pos": Vector3(bp.x - 142.0, gy + 45.0, bp.z - 140.0),
			"node": dish, "hp": 190.0, "max_hp": 190.0, "alive": true, "sam_cd": 99.0
		})
		var rwy_mark := Node3D.new(); rwy_mark.position = Vector3(bp.x, gy + 3.0, bp.z); world_root.add_child(rwy_mark)
		ground_targets.append({
			"faction": fac, "kind": "RWY", "tag": "[ВПП]", "name": "Инфраструктура ВПП",
			"pos": Vector3(bp.x, gy + 3.0, bp.z),
			"node": rwy_mark, "hp": 280.0, "max_hp": 280.0, "alive": true, "sam_cd": 99.0
		})
		ground_targets.append({
			"faction": fac, "kind": "DEPOT", "tag": "[СКЛАД]", "name": "Склад ГСМ базы",
			"pos": Vector3(bp.x - 230.0, gy + 12.0, bp.z + 360.0),
			"node": depot_root, "hp": 180.0, "max_hp": 180.0, "alive": true, "sam_cd": 99.0
		})
	return {"runway_mat": asph_mat, "concrete_mat": concrete_mat, "struct_mats": [has_mat, tower_mat, fuel_mat]}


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


# ============================================================================
# WIDELY DISTRIBUTED DESERT AIR-DEFENSE UMBRELLA + ARMORED TANK BATTALIONS!
# ============================================================================
static func _spawn_ground_forces(
	world_root: Node3D,
	tex_cache: Dictionary,
	mesh_cache: Dictionary,
	ground_rig: Dictionary,
	ground_targets: Array
) -> void:
	var tnor: Texture2D = tex_cache.get("terrain_nor_4k", null)
	var mats_ru := [
		make_ground_armor_mat(tex_cache, 0, 0), make_ground_armor_mat(tex_cache, 0, 1),
		make_ground_armor_mat(tex_cache, 0, 2), make_ground_armor_mat(tex_cache, 0, 3),
		make_ground_armor_mat(tex_cache, 0, 4),
	]
	var mats_us := [
		make_ground_armor_mat(tex_cache, 1, 0), make_ground_armor_mat(tex_cache, 1, 1),
		make_ground_armor_mat(tex_cache, 1, 2), make_ground_armor_mat(tex_cache, 1, 3),
		make_ground_armor_mat(tex_cache, 1, 4),
	]

	var sandbag_mat := StandardMaterial3D.new()
	sandbag_mat.albedo_color = Color(0.62, 0.51, 0.35); sandbag_mat.roughness = 0.96
	if tnor:
		sandbag_mat.normal_enabled = true; sandbag_mat.normal_texture = tnor
		sandbag_mat.normal_scale = 0.75; sandbag_mat.uv1_scale = Vector3(6.0, 2.0, 1.0)

	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.88, 0.38); flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.72, 0.16); flash_mat.emission_energy_multiplier = 7.5
	var flash_sph := SphereMesh.new(); flash_sph.radius = 0.48; flash_sph.height = 1.4

	var berm_tor := TorusMesh.new()
	berm_tor.inner_radius = 12.2; berm_tor.outer_radius = 18.4; berm_tor.rings = 20; berm_tor.ring_segments = 10

	var aa_hull := _get_m(mesh_cache, "res://assets/models/aa_hull.obj")
	var aa_turret := _get_m(mesh_cache, "res://assets/models/aa_turret.obj")
	var aa_guns := _get_m(mesh_cache, "res://assets/models/aa_guns.obj")
	var aa_radar := _get_m(mesh_cache, "res://assets/models/aa_radar.obj")
	var sam_hull := _get_m(mesh_cache, "res://assets/models/sam_hull.obj")
	var sam_turret := _get_m(mesh_cache, "res://assets/models/sam_turret.obj")
	var sam_launcher := _get_m(mesh_cache, "res://assets/models/sam_launcher.obj")
	var tank_mesh := _get_m(mesh_cache, "res://assets/models/ground_tank.obj")

	var aa_rig: Dictionary = ground_rig.get("aa", {})
	var aa_tpiv: Array = aa_rig.get("turret_pivot", [0.0, 2.75, -0.25])
	var aa_gpiv: Array = aa_rig.get("guns_local_pivot", [0.0, 0.79, -1.84])
	var aa_rpiv: Array = aa_rig.get("radar_local_pivot", [0.0, 1.35, 2.81])
	var aa_muzzles: Array = aa_rig.get("muzzle_offsets", [[-0.48, 0.24, -3.4], [0.48, 0.24, -3.4], [-0.48, -0.14, -3.4], [0.48, -0.14, -3.4]])
	var sam_rig: Dictionary = ground_rig.get("sam", {})
	var sam_tpiv: Array = sam_rig.get("turret_pivot", [0.0, 2.53, -0.83])
	var sam_lpiv: Array = sam_rig.get("launcher_local_pivot", [0.0, 1.35, 4.83])

	# WIDELY DISTRIBUTED AIR DEFENSE ACROSS 84x84 KM DESERT (6 SAM + 9 AAA per side = 30 air-defense units!)
	var placements := [
		# --- RU Distributed IADS (1:1 anti-aircraft complexes, no ABM) ---
		["RU", "SAM", Vector3(BASE_RU.x + 880.0, 0.0, BASE_RU.z + 620.0),   "ЗРК С-400 «Триумф» (Авиабаза)"],
		["RU", "SAM", Vector3(-16100.0, 0.0, -3400.0),                       "ЗРК Бук-М2 (Шираз-Запад)"],
		["RU", "SAM", Vector3(-11400.0, 0.0, -7200.0),                       "ЗРПК Панцирь-С1 (Оазис Запад)"],
		["RU", "SAM", Vector3(-4800.0,  0.0, -2800.0),                       "ЗРК Тор-М2 (Аль-Карун З)"],
		["RU", "SAM", Vector3(-3900.0,  0.0, -12400.0),                      "ЗРК Оса-АКМ (Дешт-Север)"],
		["RU", "SAM", Vector3(-8600.0,  0.0,  6200.0),                       "ЗРК Бук-М3 (Юж. пустыня)"],
		["RU", "AAA", Vector3(BASE_RU.x - 620.0, 0.0, BASE_RU.z + 1150.0),   "ЗСУ-23-4 «Шилка» (База Ю)"],
		["RU", "AAA", Vector3(BASE_RU.x + 640.0, 0.0, BASE_RU.z - 1150.0),   "ЗСУ-23-4 «Шилка» (База С)"],
		["RU", "AAA", Vector3(-17400.0, 0.0, -220.0),                        "ЗСУ-23-4 «Шилка» (Пригород)"],
		["RU", "AAA", Vector3(-13800.0, 0.0, -3800.0),                       "ЗСУ-23-4 «Шилка» (Трасса З)"],
		["RU", "AAA", Vector3(-9200.0,  0.0, -4100.0),                       "ЗСУ-23-4 «Шилка» (Переправа З)"],
		["RU", "AAA", Vector3(-4200.0,  0.0,  400.0),                        "ЗСУ-23-4 «Шилка» (Мост Запад)"],
		["RU", "AAA", Vector3(-1400.0,  0.0, -3600.0),                       "ЗСУ-23-4 «Шилка» (Аль-Карун С)"],
		["RU", "AAA", Vector3(-2800.0,  0.0, -10400.0),                      "ЗСУ-23-4 «Шилка» (НПЗ Север)"],
		["RU", "AAA", Vector3(-6800.0,  0.0,  4800.0),                       "ЗСУ-23-4 «Шилка» (Барханы ЮЗ)"],
		# --- US Distributed IADS (1:1 anti-aircraft complexes, no ABM) ---
		["US", "SAM", Vector3(BASE_US.x - 880.0, 0.0, BASE_US.z - 620.0),    "Patriot GEM-T (Авиабаза)"],
		["US", "SAM", Vector3(16100.0,  0.0,  3600.0),                       "NASAMS-3 (Бендер-Восток)"],
		["US", "SAM", Vector3(11400.0,  0.0,  7100.0),                       "IRIS-T SLM (Оазис Восток)"],
		["US", "SAM", Vector3(4900.0,   0.0,  2600.0),                       "SAMP/T Aster-30 (Аль-Карун В)"],
		["US", "SAM", Vector3(5400.0,   0.0,  11800.0),                      "Crotale NG (Абадан-Юг НПЗ)"],
		["US", "SAM", Vector3(8800.0,   0.0, -6400.0),                       "M727 I-Hawk (Сев. пустыня)"],
		["US", "AAA", Vector3(BASE_US.x + 620.0, 0.0, BASE_US.z - 1150.0),   "M163 Vulcan (База С)"],
		["US", "AAA", Vector3(BASE_US.x - 640.0, 0.0, BASE_US.z + 1150.0),   "M163 Vulcan (База Ю)"],
		["US", "AAA", Vector3(17300.0,  0.0,  280.0),                        "M163 Vulcan (Пригород В)"],
		["US", "AAA", Vector3(13800.0,  0.0,  3600.0),                       "M163 Vulcan (Трасса В)"],
		["US", "AAA", Vector3(9200.0,   0.0,  3800.0),                       "M163 Vulcan (Переправа В)"],
		["US", "AAA", Vector3(4200.0,   0.0, -350.0),                        "M163 Vulcan (Мост Восток)"],
		["US", "AAA", Vector3(1650.0,   0.0,  3400.0),                       "M163 Vulcan (Аль-Карун Ю)"],
		["US", "AAA", Vector3(3900.0,   0.0,  9600.0),                       "M163 Vulcan (НПЗ Юг)"],
		["US", "AAA", Vector3(6900.0,   0.0, -4900.0),                       "M163 Vulcan (Барханы СВ)"],
	]

	# Diverse real-world 1:1 anti-aircraft SAM types across the 84x84 km desert theater (NO ABM systems!)
	var ru_sam_types := ["s400", "bukm2", "pantsir", "torm2", "osa", "bukm3"]
	var us_sam_types := ["patriot", "nasams", "irist", "sampt", "crotale", "hawk"]
	var ru_sam_i := 0
	var us_sam_i := 0
	for item in placements:
		var fac: String = item[0]; var kind: String = item[1]
		var wp: Vector3 = item[2]; var uname: String = item[3]
		var gy := terrain_height(wp.x, wp.z)
		var gpos := Vector3(wp.x, gy - 0.06, wp.z)
		var vmats: Array = mats_ru if fac == "RU" else mats_us
		var init_yaw := (-PI * 0.5) if fac == "RU" else (PI * 0.5)

		var berm := MeshInstance3D.new()
		berm.mesh = berm_tor; berm.material_override = sandbag_mat
		berm.scale = Vector3(1.15, 0.58, 1.15); berm.position = Vector3(wp.x, gy + 0.35, wp.z)
		world_root.add_child(berm)

		var root := Node3D.new(); root.position = gpos
		world_root.add_child(root)

		var turret_piv: Node3D = null; var guns_piv: Node3D = null
		var radar_piv: Node3D = null; var flash_node: MeshInstance3D = null
		var long_slots: Array = []; var short_slots: Array = []; var sam_spec: Dictionary = {}
		var gun_muzzles: Array = aa_muzzles
		if kind == "AAA":
			root.scale = Vector3(2.05, 2.05, 2.05)
			var hmi := MeshInstance3D.new()
			hmi.mesh = aa_hull; hmi.material_override = vmats[0]; hmi.rotation.y = init_yaw; hmi.visibility_range_end = 5200.0; root.add_child(hmi)
			turret_piv = Node3D.new(); turret_piv.position = Vector3(float(aa_tpiv[0]), float(aa_tpiv[1]), float(aa_tpiv[2])); turret_piv.rotation.y = init_yaw; root.add_child(turret_piv)
			var tmi := MeshInstance3D.new(); tmi.mesh = aa_turret; tmi.material_override = vmats[1]; tmi.visibility_range_end = 5200.0; turret_piv.add_child(tmi)
			guns_piv = Node3D.new(); guns_piv.position = Vector3(float(aa_gpiv[0]), float(aa_gpiv[1]), float(aa_gpiv[2])); guns_piv.rotation.x = 0.28; turret_piv.add_child(guns_piv)
			var gmi := MeshInstance3D.new(); gmi.mesh = aa_guns; gmi.material_override = vmats[2]; gmi.visibility_range_end = 4200.0; guns_piv.add_child(gmi)
			flash_node = MeshInstance3D.new(); flash_node.mesh = flash_sph; flash_node.material_override = flash_mat
			flash_node.rotation_degrees.x = 90.0; flash_node.position = Vector3(0.0, 0.08, float(aa_rig.get("muzzle_z", -3.4)) - 0.5)
			flash_node.visible = false; flash_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; guns_piv.add_child(flash_node)
			radar_piv = Node3D.new(); radar_piv.position = Vector3(float(aa_rpiv[0]), float(aa_rpiv[1]), float(aa_rpiv[2])); turret_piv.add_child(radar_piv)
			var rmi := MeshInstance3D.new(); rmi.mesh = aa_radar; rmi.material_override = vmats[3]; rmi.visibility_range_end = 4200.0; radar_piv.add_child(rmi)
		else:
			var sid := ""
			if fac == "RU":
				sid = ru_sam_types[ru_sam_i % ru_sam_types.size()]; ru_sam_i += 1
			else:
				sid = us_sam_types[us_sam_i % us_sam_types.size()]; us_sam_i += 1
			sam_spec = GroundBuilder.find_sam_spec(fac, sid)
			var built_s := GroundBuilder.build_sam_vehicle(sam_spec, fac, tex_cache, root, 1.85, 6800.0)
			var vroot: Node3D = built_s["root"]
			vroot.rotation.y = init_yaw
			turret_piv = built_s["turret_node"]
			guns_piv = built_s["guns_node"]
			radar_piv = built_s["radar_node"]
			flash_node = built_s["flash_node"]
			long_slots = built_s["long_slots"]
			short_slots = built_s["short_slots"]
			gun_muzzles = built_s["gun_muzzles"]
			uname = "%s (%s)" % [String(sam_spec["name"]), uname.get_slice("(", 1).trim_suffix(")") if "(" in uname else "Сектор"]

		ground_targets.append({
			"faction": fac, "kind": kind, "tag": "[ЗРК]" if kind == "SAM" else "[ЗСУ]", "name": uname,
			"pos": gpos + Vector3(0.0, 4.0, 0.0), "node": root,
			"turret_node": turret_piv, "guns_node": guns_piv, "radar_node": radar_piv,
			"flash_node": flash_node, "flash_t": 0.0, "muzzles": gun_muzzles, "barrel_idx": 0,
			"long_slots": long_slots, "short_slots": short_slots, "sam_spec": sam_spec,
			"ai_ammo": int(sam_spec.get("long_ammo", 4)),
			"yaw": init_yaw, "pitch": 0.25, "hull_yaw": init_yaw,
			"hp": 180.0 if kind == "SAM" else 115.0, "max_hp": 180.0 if kind == "SAM" else 115.0,
			"alive": true, "sam_cd": randf_range(6.0, 12.0), "gun_cd": randf_range(0.2, 0.9),
			"burst_rem": 0, "burst_pause": 0.0, "flak_cd": randf_range(2.5, 5.2),
			"track_pos": Vector3.ZERO, "target_jet": null, "is_player_sam": false,
		})

	# 24 DESERT-CAMO MAIN BATTLE TANKS (moving armored columns + bridgehead/city garrisons!)
	var tank_columns := [
		# [faction, name, start_xz, end_xz, count, moving]
		["RU", "Т-90М (Колонна З)",   Vector2(-15800.0, -2400.0), Vector2(-11600.0, -4600.0), 4, true],
		["RU", "Т-72Б3 (Аль-Карун)",  Vector2(-7800.0,  -3600.0), Vector2(-3600.0,  -1900.0), 4, true],
		["RU", "Т-72Б3 (Дешт-Север)", Vector2(-2100.0,  -9200.0), Vector2(-2100.0,  -5200.0), 4, false],
		["US", "M1A2 Abrams (Кол. В)",Vector2( 15800.0,  2400.0), Vector2( 11600.0,  4300.0), 4, true],
		["US", "M1A2 Abrams (Мост)",  Vector2( 7800.0,   3500.0), Vector2( 3600.0,   1800.0), 4, true],
		["US", "M1A2 Abrams (Абадан)",Vector2( 2800.0,   8800.0), Vector2( 2600.0,   4800.0), 4, false],
	]
	for col in tank_columns:
		var fac: String = col[0]; var tname: String = col[1]
		var pa: Vector2 = col[2]; var pb: Vector2 = col[3]
		var cnt: int = int(col[4]); var moving: bool = bool(col[5])
		var dir := (pb - pa).normalized()
		var yaw := atan2(-dir.x, -dir.y)
		var tmat: ShaderMaterial = mats_ru[0] if fac == "RU" else mats_us[0]
		for k in range(cnt):
			var frac := 0.12 + float(k) * 0.22
			var p2 := pa.lerp(pb, frac) + Vector2(-dir.y, dir.x) * (float((k % 2) * 2 - 1) * 42.0)
			var gy := maxf(0.2, terrain_height(p2.x, p2.y))
			var tn := Node3D.new(); tn.position = Vector3(p2.x, gy - 0.05, p2.y)
			tn.rotation.y = yaw
			GroundBuilder.build_detailed_tank(fac, tex_cache, tn, 2.05, 5200.0)
			world_root.add_child(tn)
			ground_targets.append({
				"faction": fac, "kind": "TANK", "tag": "[ТАНК]", "name": "%s #%d" % [tname, k + 1],
				"pos": Vector3(p2.x, gy + 3.2, p2.y), "node": tn,
				"hp": 95.0, "max_hp": 95.0, "alive": true, "sam_cd": 99.0,
				"moving": moving, "patrol_a": pa, "patrol_b": pb, "patrol_t": frac,
				"patrol_dir": 1.0, "lat_off": Vector2(-dir.y, dir.x) * (float((k % 2) * 2 - 1) * 42.0),
				"move_spd": 11.5,
			})


static func _build_ils_gates(world_root: Node3D, selected_faction: String) -> Node3D:
	var ils := Node3D.new(); ils.visible = false; world_root.add_child(ils)
	rebuild_ils_position(ils, selected_faction)
	return ils


static func rebuild_ils_position(ils: Node3D, selected_faction: String) -> void:
	for ch in ils.get_children():
		ils.remove_child(ch); ch.queue_free()
	var home: Vector3 = BASE_RU if selected_faction == "RU" else BASE_US
	var gy := AIRFIELD_ELEV + 2.6
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.18, 0.96, 0.48, 0.36)
	gmat.emission_enabled = true; gmat.emission = Color(0.15, 0.95, 0.45); gmat.emission_energy_multiplier = 2.8
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for gs in [
		[1750.0, 62.0, 125.0, 60.0],
		[2600.0, 148.0, 155.0, 72.0],
		[3500.0, 240.0, 185.0, 84.0],
		[4500.0, 345.0, 220.0, 98.0],
	]:
		var gate := Node3D.new()
		gate.position = Vector3(home.x, gy + float(gs[1]), home.z + float(gs[0]))
		ils.add_child(gate)
		var gw: float = gs[2]; var gh: float = gs[3]
		var bar_h := BoxMesh.new(); bar_h.size = Vector3(gw, 3.0, 3.0)
		var bar_v := BoxMesh.new(); bar_v.size = Vector3(3.0, gh, 3.0)
		for def in [[bar_h, Vector3(0, gh * 0.5, 0)], [bar_h, Vector3(0, -gh * 0.5, 0)], [bar_v, Vector3(-gw * 0.5, 0, 0)], [bar_v, Vector3(gw * 0.5, 0, 0)]]:
			var m := MeshInstance3D.new(); m.mesh = def[0]; m.material_override = gmat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = def[1]; gate.add_child(m)


# ============================================================================
# SINGLE LOCKED WEATHER: BLAZING HIGH-NOON SUNNY DESERT + ULTRA-CRISP SHADOWS
# ============================================================================
static func _build_desert_dust_volume(world_root: Node3D) -> MultiMeshInstance3D:
	# 360 GPU-instanced translucent golden blowing sand wisps & elongated dust streaks
	# Strict >= 9.5m horizontal exclusion from center + pixel alpha fade (8.5..16m) so ZERO streak clips camera!
	var rng := RandomNumberGenerator.new()
	rng.seed = 40773
	var cnt := 360
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 0.62)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dmat.billboard_keep_scale = true
	dmat.vertex_color_use_as_albedo = true
	dmat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	dmat.distance_fade_min_distance = 9.0
	dmat.distance_fade_max_distance = 17.5
	# Soft turbulent organic wispy sand-plume alpha texture (128x64 procedural — negligible VRAM!)
	var img := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	for py in range(64):
		var vy := (float(py) + 0.5) / 64.0 * 2.0 - 1.0
		for px in range(128):
			var vx := (float(px) + 0.5) / 128.0 * 2.0 - 1.0
			var d := sqrt(vx * vx + vy * vy)
			var curl := 0.68 + 0.22 * sin(vx * 5.2 + vy * 3.1) * cos(vy * 4.8 - vx * 2.4) + 0.14 * sin(vx * 11.0 - vy * 8.5)
			var a := clampf(pow(maxf(0.0, 1.0 - d), 2.35) * curl, 0.0, 1.0)
			var lit := clampf(0.88 + (-vy * 0.14) + (curl - 0.68) * 0.22, 0.72, 1.08)
			img.set_pixel(px, py, Color(1.0 * lit, 0.90 * lit, 0.72 * lit, a))
	dmat.albedo_texture = ImageTexture.create_from_image(img)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = cnt
	for i in range(cnt):
		var ang := rng.randf_range(0.0, TAU)
		var rad := rng.randf_range(11.0, 135.0)
		var y := rng.randf_range(-18.0, 42.0)
		var pos := Vector3(cos(ang) * rad, y, sin(ang) * rad)
		var is_wisp := (i % 2 == 0)
		var sx := rng.randf_range(3.2, 9.6) if is_wisp else rng.randf_range(0.95, 2.4)
		var sy := rng.randf_range(1.3, 3.6) if is_wisp else rng.randf_range(0.11, 0.22)
		var basis := Basis(Vector3.FORWARD, rng.randf_range(-0.10, 0.10)).scaled(Vector3(sx, sy, 1.0))
		mm.set_instance_transform(i, Transform3D(basis, pos))
		var warm := rng.randf_range(0.84, 1.02)
		var alpha := rng.randf_range(0.085, 0.165) if is_wisp else rng.randf_range(0.12, 0.22)
		mm.set_instance_color(i, Color(0.88 * warm, 0.71 * warm, 0.44 * warm, alpha))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DesertDustVolume"
	mmi.multimesh = mm
	mmi.material_override = dmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 180.0
	world_root.add_child(mmi)
	return mmi


static func apply_environment(
	world_env: WorldEnvironment,
	sun_light: DirectionalLight3D,
	cam: Camera3D,
	hdris: Dictionary,
	terrain_mat: ShaderMaterial,
	ocean_mat: ShaderMaterial,
	cloud_mat: ShaderMaterial,
	settings: SettingsManager,
	runway_mat: Material = null,
	concrete_mat: Material = null,
	hangar_pad_mat: Material = null,
	struct_mats: Array = [],
	foliage_mats: Array = []
) -> ShaderMaterial:
	settings.weather = "clear"
	var is_ulq := settings.quality_preset == "ulq"
	var is_low := settings.quality_preset in ["ulq", "low"]
	var is_med := settings.quality_preset == "medium"
	var is_rt := settings.ray_tracing_enabled

	# Scorching golden summer desert sun (~25 deg elevation ahead-right — radiant visible sun disc + long dramatic shadows!)
	settings.apply_shadow_size(sun_light)
	sun_light.light_color = Color(1.0, 0.88, 0.66)
	sun_light.light_energy = 2.95
	sun_light.light_indirect_energy = 0.78
	sun_light.light_angular_distance = 0.55
	sun_light.rotation_degrees = Vector3(-22.0, 148.0, 0.0)
	var toward_sun := sun_light.global_transform.basis.z.normalized()

	var env := Environment.new()
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if is_ulq else (Sky.RADIANCE_SIZE_256 if not is_rt else Sky.RADIANCE_SIZE_512)
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky_atmosphere.gdshader")
	sky_mat.set_shader_parameter("source_panorama", hdris.get("clear"))
	sky_mat.set_shader_parameter("sun_dir", toward_sun)
	sky_mat.set_shader_parameter("sun_color", sun_light.light_color)
	sky_mat.set_shader_parameter("weather_id", 0)
	sky_mat.set_shader_parameter("energy_mul", 0.98)
	sky_mat.set_shader_parameter("lightning_flash", 0.0)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	# High-contrast sunlit desert shadow punch (deep cool-tinted shadows against blazing golden sand!)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.48 if is_ulq else (0.62 if is_low else 0.78)
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if is_ulq else Environment.REFLECTION_SOURCE_SKY

	match settings.tonemap_mode:
		"linear":
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		"aces":
			env.tonemap_mode = Environment.TONE_MAPPER_ACES
			env.tonemap_white = 6.2
		_:
			env.tonemap_mode = Environment.TONE_MAPPER_AGX
			env.tonemap_agx_white = 8.8
			env.tonemap_agx_contrast = 1.28 if is_rt else 1.24
	var base_exp := 0.90 if settings.tonemap_mode == "agx" else 0.78
	env.tonemap_exposure = base_exp * clampf(settings.exposure_bias, 0.75, 1.35)
	env.adjustment_enabled = not is_ulq
	env.adjustment_contrast = clampf(settings.contrast_val * 1.09, 0.90, 1.36)
	env.adjustment_saturation = clampf(settings.saturation_val * 1.08, 0.75, 1.40)

	env.glow_enabled = settings.bloom_enabled
	env.glow_normalized = true
	env.glow_intensity = 0.34 if is_rt else 0.28
	env.glow_bloom = 0.025
	env.glow_hdr_threshold = 1.65

	# Grounded high-noon ambient occlusion under buildings, wings, pylons & vehicles
	env.ssao_enabled = settings.ssao_enabled
	env.ssao_radius = 3.6 if is_rt else 3.0
	env.ssao_intensity = 1.85 if is_rt else 1.55
	env.ssao_power = 1.6
	env.ssil_enabled = settings.ssil_enabled
	env.ssil_intensity = 0.72 if is_rt else 0.55

	env.ssr_enabled = settings.ssr_enabled or is_rt
	env.ssr_max_steps = 44 if is_rt else 32
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 2.4
	env.ssr_depth_tolerance = 0.85

	env.sdfgi_enabled = is_rt
	if is_rt:
		env.sdfgi_use_occlusion = false
		env.sdfgi_read_sky_light = true
		env.sdfgi_bounce_feedback = 0.52
		env.sdfgi_cascades = 3
		env.sdfgi_min_cell_size = 4.2
		env.sdfgi_normal_bias = 1.6
		env.sdfgi_probe_bias = 1.4
		env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
		env.sdfgi_energy = 0.95

	# Warm golden-ochre suspended desert dust blanket hugging plains & cities (crisp high-altitude sky above!)
	env.fog_enabled = settings.fog_enabled
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	var dist_scale := clampf(68000.0 / maxf(28000.0, settings.draw_distance), 0.72, 1.65)
	env.fog_density = 0.0000072 * dist_scale
	env.fog_light_color = Color(0.95, 0.76, 0.44)
	env.fog_light_energy = 1.02
	env.fog_sun_scatter = 0.42
	env.fog_aerial_perspective = 0.54
	env.fog_height = 420.0
	env.fog_height_density = 0.00012 if is_low else 0.00028
	env.fog_sky_affect = 0.26

	env.volumetric_fog_enabled = settings.volumetric_fog
	env.volumetric_fog_density = 0.00028
	env.volumetric_fog_albedo = Color(0.94, 0.80, 0.57)
	env.volumetric_fog_length = 820.0
	env.volumetric_fog_sky_affect = 0.28
	world_env.environment = env

	if cam != null:
		cam.far = maxf(settings.draw_distance, 42000.0)

	var wave_mul := 0.32 if is_low else 0.82
	var q_lvl := 0.0 if is_ulq else (0.4 if is_low else 1.0)

	if terrain_mat != null:
		terrain_mat.set_shader_parameter("cloud_shadow_strength", 0.0 if is_low else 0.14)
		terrain_mat.set_shader_parameter("weather_wetness", 0.0)
	for pm in [runway_mat, concrete_mat, hangar_pad_mat]:
		if pm is ShaderMaterial:
			(pm as ShaderMaterial).set_shader_parameter("weather_wetness", 0.0)
			(pm as ShaderMaterial).set_shader_parameter("quality_level", q_lvl)
	for st_m in struct_mats:
		if st_m is ShaderMaterial:
			(st_m as ShaderMaterial).set_shader_parameter("weather_wetness", 0.0)
	for fm in foliage_mats:
		if fm is ShaderMaterial:
			(fm as ShaderMaterial).set_shader_parameter("weather_wetness", 0.0)
			(fm as ShaderMaterial).set_shader_parameter("wind_strength", 0.22)

	if ocean_mat != null:
		ocean_mat.set_shader_parameter("sun_dir", toward_sun)
		ocean_mat.set_shader_parameter("sun_color", Vector3(sun_light.light_color.r, sun_light.light_color.g, sun_light.light_color.b))
		ocean_mat.set_shader_parameter("water_quality", float(settings.water_quality))
		ocean_mat.set_shader_parameter("reflect_quality", 0.0 if is_ulq else (0.35 if is_low else (0.62 if is_med else (1.0 if not is_rt else 1.18))))
		# Authentic sunlit Iranian desert river & Persian Gulf turquoise-emerald palette!
		ocean_mat.set_shader_parameter("deep_color", Vector3(0.012, 0.068, 0.095))
		ocean_mat.set_shader_parameter("shallow_color", Vector3(0.052, 0.175, 0.168))
		ocean_mat.set_shader_parameter("shore_sand_color", Vector3(0.46, 0.37, 0.25))
		ocean_mat.set_shader_parameter("sky_reflect_color", Vector3(0.42, 0.66, 0.90))
		ocean_mat.set_shader_parameter("wave_strength", 0.11 * wave_mul)
		ocean_mat.set_shader_parameter("roughness_val", 0.032)

	if cloud_mat != null:
		cloud_mat.set_shader_parameter("sun_dir", toward_sun)
		cloud_mat.set_shader_parameter("horizon_color", env.fog_light_color)
		cloud_mat.set_shader_parameter("lit_color", Color(1.04, 1.02, 0.97))
		cloud_mat.set_shader_parameter("shade_color", Color(0.66, 0.72, 0.80))
		cloud_mat.set_shader_parameter("base_alpha", 0.24)
	return sky_mat
