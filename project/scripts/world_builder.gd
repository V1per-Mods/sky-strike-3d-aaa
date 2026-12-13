class_name WorldBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.0 — REAL-SCALE 180x180 KM MIDDLE-EAST DESERT THEATER (v3.0)
# - Vast open arid desert plains, gentle dunes, dry wadis & salt flats
#   (~77.6 km between RU & US bases; Zagros mesas strictly on >50 km rim!)
# - Wide navigable main river (1,120..2,900 m) + 2 wide oasis tributaries
#   + Northern Delta Inland Bay + Southern Persian Gulf naval basin
# - 14 remade multi-district cities & 2 naval/cargo ports + 3 oil refineries
#   + 12 desert villages (real Poly Haven CC0 PBR textures, chunked MultiMesh)
# - 256 GPU-instanced live highway & boulevard vehicles + 28m cable-stayed bridges
# - Widely distributed desert-camo SAM/AAA network + 32 MBT armor columns
#   (skipped cleanly in Sandbox mode!)
# ============================================================================

# Dynamic seeded airbases (~68..84 km apart — synced automatically to AircraftSpecs!)
static var BASE_RU := Vector3(-38500.0, 20.0, -4800.0)
static var BASE_US := Vector3( 38500.0, 20.0,  4800.0)
const TERRAIN_SIZE := 180000.0
const AIRFIELD_ELEV := 18.0

# Active procedural map seed & synced waterway/dune/biome parameters
static var current_map_seed: int = 0
static var current_biome_name: String = "Золотая пустыня"
static var _desert_tint_id: float = 0.0
static var _river_params := Vector4(0.0, 1.1, 6800.0, -600.0)       # phase_a, phase_b, amp_a, base_x_off
static var _river_params2 := Vector4(2100.0, 1.0, -1400.0, -34500.0)# amp_b, width_scale, bay_x, bay_z
static var _trib_params := Vector4(-0.5, -8600.0, 0.4, 8400.0)      # wt_phase, wt_z_off, et_phase, et_z_off
static var _dune_params := Vector4(0.4, -0.3, 39750.0, 0.0)         # phase_x, phase_z, gulf_z, gulf_wave_phase
static var _port_north_side: float = 1.0                            # +1 east shore, -1 west shore of north bay
static var BRIDGE_POINTS: Array = []                                # [Vector3(x, deck_y, z), blen] for procedural missions!

const _CITY_NAME_POOL := [
	"Аль-Карун", "Шираз", "Керман", "Ахваз", "Эль-Фаллуджа", "Бендер-Аббас",
	"Басра", "Киркук", "Мосул", "Дешт-Кевир", "Абадан", "Исфахан",
	"Эрбиль", "Наджаф", "Самарра", "Рамади", "Бушер", "Йезд",
	"Тикрит", "Кербела", "Хамадан", "Дизфуль", "Эль-Кут", "Насирия",
	"Сулеймания", "Захедан",
]
const _BIOME_NAMES := [
	"Золотая пустыня",
	"Красное нагорье",
	"Солончаки юга",
	"Месопотамия",
]

# 14 distinct multi-district cities & ports across the 180x180 km desert theater (regenerated per seed!):
# [name, x, z, radius, tier (3=metropolis, 2=regional, 1=town), max_tower_h, theme]
static var CITY_SPECS: Array = [
	["Аль-Карун Запад",    -4400.0,  -2600.0, 2350.0, 3, 182.0, "metropolis"],
	["Аль-Карун Восток",    5400.0,   2400.0, 2250.0, 3, 168.0, "metropolis"],
	["Шираз-Запад",       -29800.0,  -2400.0, 1550.0, 2, 114.0, "historic"],
	["Керман-Оазис",      -20500.0, -16800.0, 1320.0, 2,  88.0, "oasis"],
	["Ахваз-Переправа",   -14800.0,  -1200.0, 1450.0, 2, 104.0, "industrial"],
	["Эль-Фаллуджа ЮЗ",   -21800.0,  14800.0, 1320.0, 2,  92.0, "historic"],
	["Бендер-Восток",      29600.0,   2600.0, 1550.0, 2, 114.0, "metropolis"],
	["Басра-Оазис",        20800.0,  17200.0, 1340.0, 2,  90.0, "oasis"],
	["Киркук-Переправа",   15200.0,   1400.0, 1450.0, 2, 106.0, "industrial"],
	["Мосул-СВ",           21600.0, -14400.0, 1320.0, 2,  94.0, "historic"],
	["Дешт-Север (НПЗ)",   -9800.0, -21800.0, 1480.0, 2,  98.0, "industrial"],
	["Порт-Север (Лиман)",  4800.0, -34200.0, 1450.0, 2, 104.0, "port"],
	["Абадан-Юг (НПЗ)",    10800.0,  23800.0, 1580.0, 3, 124.0, "industrial"],
	["Порт-Хормуз (Залив)",-10800.0, 38800.0, 1680.0, 3, 136.0, "port"],
]

# 12 small desert villages & oasis outposts scattered between the 14 cities (regenerated per seed!)
static var VILLAGE_SPECS: Array = [
	[-34200.0,  -3600.0, 480.0],
	[-22400.0,  -1800.0, 520.0],
	[ -9600.0,  -2000.0, 480.0],
	[ 10200.0,   1900.0, 480.0],
	[ 22400.0,   2100.0, 520.0],
	[ 34000.0,   3800.0, 480.0],
	[-25200.0,  -9800.0, 460.0],
	[ -7200.0, -12400.0, 480.0],
	[ 13600.0, -24200.0, 460.0],
	[ 25600.0,  -5800.0, 460.0],
	[-18400.0,   7200.0, 480.0],
	[-16200.0,  27400.0, 500.0],
]

# Dynamic highway road segments shared by terrain shader, bridges, convoys & live traffic!
static var HIGHWAY_SEGS: Array = [
	[Vector2(-38180.0,  -4800.0), Vector2(-29800.0,  -2400.0)],
	[Vector2(-29800.0,  -2400.0), Vector2(-14800.0,  -1200.0)],
	[Vector2(-14800.0,  -1200.0), Vector2( -4400.0,  -2600.0)],
	[Vector2( -4400.0,  -2600.0), Vector2(  5400.0,   2400.0)],
	[Vector2(  5400.0,   2400.0), Vector2( 15200.0,   1400.0)],
	[Vector2( 15200.0,   1400.0), Vector2( 29600.0,   2600.0)],
	[Vector2( 29600.0,   2600.0), Vector2( 38180.0,   4800.0)],
	[Vector2(-29800.0,  -2400.0), Vector2(-20500.0, -16800.0)],
	[Vector2(-20500.0, -16800.0), Vector2( -9800.0, -21800.0)],
	[Vector2( -9800.0, -21800.0), Vector2( -4400.0,  -2600.0)],
	[Vector2( -9800.0, -21800.0), Vector2(  4800.0, -34200.0)],
	[Vector2(  4800.0, -34200.0), Vector2( 21600.0, -14400.0)],
	[Vector2( 21600.0, -14400.0), Vector2( 29600.0,   2600.0)],
	[Vector2(-14800.0,  -1200.0), Vector2(-21800.0,  14800.0)],
	[Vector2(-21800.0,  14800.0), Vector2(-10800.0,  38800.0)],
	[Vector2(  5400.0,   2400.0), Vector2( 10800.0,  23800.0)],
	[Vector2( 10800.0,  23800.0), Vector2( 20800.0,  17200.0)],
	[Vector2( 20800.0,  17200.0), Vector2( 29600.0,   2600.0)],
	[Vector2(-10800.0,  38800.0), Vector2( 10800.0,  23800.0)],
]

# 3 Oil refinery flat-pad specifications: [x, z, flat_radius] & metadata: [name, x, z, faction]
static var REFINERY_SPECS: Array = [
	[ 13400.0,  23800.0, 860.0],
	[-12400.0, -21800.0, 860.0],
	[-25600.0,  15600.0, 820.0],
]
static var REFINERY_META: Array = [
	["НПЗ «Абадан-Юг»",   13400.0,  23800.0, "US"],
	["НПЗ «Дешт-Север»", -12400.0, -21800.0, "RU"],
	["НПЗ «Запад-Нефть»",-25600.0,  15600.0, "RU"],
]

# Static exact rendered-triangle terrain grid (focused inner corridor, 0.00 m visual vs physics error!)
const _INNER_HALF := 44000.0
static var _t_grid: PackedFloat32Array = PackedFloat32Array()
static var _t_segs: int = 0


static func _grid_idx_to_world(i: int, segs: int) -> float:
	var half := TERRAIN_SIZE * 0.5
	var on: int = maxi(1, segs / 10)
	var inn: int = maxi(1, segs - on * 2)
	if i <= on:
		return lerpf(-half, -_INNER_HALF, float(i) / float(on))
	elif i <= on + inn:
		return lerpf(-_INNER_HALF, _INNER_HALF, float(i - on) / float(inn))
	return lerpf(_INNER_HALF, half, float(i - on - inn) / float(on))


static func _world_to_grid_f(w: float, segs: int) -> float:
	var half := TERRAIN_SIZE * 0.5
	var on: int = maxi(1, segs / 10)
	var inn: int = maxi(1, segs - on * 2)
	var wc := clampf(w, -half, half)
	if wc <= -_INNER_HALF:
		return ((wc + half) / (half - _INNER_HALF)) * float(on)
	elif wc <= _INNER_HALF:
		return float(on) + ((wc + _INNER_HALF) / (_INNER_HALF * 2.0)) * float(inn)
	return float(on + inn) + ((wc - _INNER_HALF) / (half - _INNER_HALF)) * float(on)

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
	BRIDGE_POINTS.clear()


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
	# Entry layout: [cx, cz, hw, hz, y_neg_z, y_pos_z, cos_y, sin_y] (supports both flat spans & sloped ramps!)
	var best := -9999.0
	for br in _bridges:
		var dx := wx - float(br[0])
		var dz := wz - float(br[1])
		var cy := float(br[6]); var sy := float(br[7])
		var lx := dx * cy - dz * sy
		var lz := dx * sy + dz * cy
		var hz := float(br[3])
		if absf(lx) <= float(br[2]) + margin and absf(lz) <= hz + margin:
			var t := clampf((lz + hz) / maxf(0.01, hz * 2.0), 0.0, 1.0)
			var y_val := lerpf(float(br[4]), float(br[5]), t)
			if y_val > best:
				best = y_val
	return best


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
	if is_equal_approx(edge0, edge1):
		return 0.0 if x < edge0 else 1.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func gulf_coast_z(wx: float) -> float:
	return _dune_params.z + sin(wx * 0.000085 + _dune_params.w) * 1650.0


static func main_river_x(wz: float) -> float:
	return sin(wz * 0.000095 + _river_params.x) * _river_params.z + sin(wz * 0.00023 + _river_params.y) * _river_params2.x + _river_params.w


static func main_river_hw(wz: float) -> float:
	# Wide navigable channel: ~1,120..1,680 m mid-river, flaring to ~2,950 m southern Gulf estuary!
	var est := _smoothstep(_dune_params.z - 18000.0, _dune_params.z + 2000.0, wz)
	return (620.0 + 160.0 * sin(wz * 0.00014 + _river_params.x + 0.5) + est * 820.0) * _river_params2.y


static func west_trib_z(wx: float) -> float:
	return sin(wx * 0.00012 + _trib_params.x) * 3200.0 + _trib_params.y


static func east_trib_z(wx: float) -> float:
	return cos(wx * 0.00011 + _trib_params.z) * 3000.0 + _trib_params.w


static func dist_to_nearest_river(wx: float, wz: float) -> float:
	var mrx := main_river_x(wz)
	var d_min := maxf(0.0, absf(wx - mrx) - main_river_hw(wz) * 0.65)
	if wx < mrx + 420.0 and wx > -33000.0:
		d_min = minf(d_min, maxf(0.0, absf(wz - west_trib_z(wx)) - 310.0))
	if wx > mrx - 420.0 and wx < 33000.0:
		d_min = minf(d_min, maxf(0.0, absf(wz - east_trib_z(wx)) - 310.0))
	var ldx := (wx - _river_params2.z) / 4900.0
	var ldz := (wz - _river_params2.w) / 3400.0
	var lr := sqrt(ldx * ldx + ldz * ldz)
	if lr < 1.8:
		d_min = minf(d_min, maxf(0.0, (lr - 0.90) * 3900.0))
	return d_min


static func _raw_water_clearance(wx: float, wz: float) -> float:
	var mrx := main_river_x(wz)
	var d_min := absf(wx - mrx) - main_river_hw(wz) * 1.25
	if wx < mrx + 500.0 and wx > -33500.0:
		d_min = minf(d_min, absf(wz - west_trib_z(wx)) - 720.0)
	if wx > mrx - 500.0 and wx < 33500.0:
		d_min = minf(d_min, absf(wz - east_trib_z(wx)) - 720.0)
	var ldx := (wx - _river_params2.z) / 5300.0
	var ldz := (wz - _river_params2.w) / 3700.0
	var lr := sqrt(ldx * ldx + ldz * ldz)
	d_min = minf(d_min, (lr - 1.12) * 4000.0)
	d_min = minf(d_min, gulf_coast_z(wx) - wz)
	return d_min


static func _seg_hits_bay_core(a: Vector2, b: Vector2) -> bool:
	var bx := _river_params2.z; var bz := _river_params2.w
	for i in range(1, 16):
		var p := a.lerp(b, float(i) / 16.0)
		var ldx := (p.x - bx) / 4800.0
		var ldz := (p.y - bz) / 3350.0
		if ldx * ldx + ldz * ldz < 0.98:
			return true
		if p.y > gulf_coast_z(p.x) - 250.0:
			return true
	return false


static func _seg_water_penalty(a: Vector2, b: Vector2) -> float:
	var pen := 0.0
	var wet_steps := 0
	for i in range(1, 20):
		var p := a.lerp(b, float(i) / 20.0)
		if _raw_water_clearance(p.x, p.y) < 0.0:
			wet_steps += 1
	if wet_steps > 5:
		pen += float(wet_steps - 5) * 4200.0 # avoid highways running parallel down rivers!
	if _seg_hits_bay_core(a, b):
		pen += 120000.0
	return pen


static func generate_random_layout(seed_val: int) -> void:
	# Deterministic seeded 180x180 km desert theater generator (synced CPU + GPU shaders + ENet online!)
	var s := absi(seed_val)
	if s == 0:
		s = 20260301
	current_map_seed = s
	var rng := RandomNumberGenerator.new()
	rng.seed = s

	# 1. Pick visual desert theater biome variant
	var b_idx := rng.randi() % _BIOME_NAMES.size()
	_desert_tint_id = float(b_idx)
	current_biome_name = String(_BIOME_NAMES[b_idx])

	# 2. Randomize wide navigable main river, tributaries, connected Northern Bay & undulating Gulf coast!
	var rp_a := rng.randf_range(0.0, TAU)
	var rp_b := rng.randf_range(0.0, TAU)
	var amp_a := rng.randf_range(4400.0, 7400.0)
	var amp_b := rng.randf_range(1200.0, 2400.0)
	var base_x := rng.randf_range(-3800.0, 3800.0)
	var w_scale := rng.randf_range(0.94, 1.20)
	var bay_z := rng.randf_range(-35400.0, -31800.0)
	_river_params = Vector4(rp_a, rp_b, amp_a, base_x)
	_river_params2 = Vector4(amp_b, w_scale, 0.0, bay_z)
	var bay_x := clampf(main_river_x(bay_z) + rng.randf_range(-1600.0, 1600.0), -11500.0, 11500.0)
	_river_params2.z = bay_x

	var flip_tribs := (rng.randf() < 0.5)
	var wt_z := rng.randf_range(-16200.0, -6800.0) * (-1.0 if flip_tribs else 1.0)
	var et_z := rng.randf_range(6800.0, 16200.0) * (-1.0 if flip_tribs else 1.0)
	_trib_params = Vector4(rng.randf_range(0.0, TAU), wt_z, rng.randf_range(0.0, TAU), et_z)
	_dune_params = Vector4(
		rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU),
		rng.randf_range(38600.0, 40400.0), rng.randf_range(0.0, TAU)
	)
	_port_north_side = 1.0 if (bay_x < 4500.0 and (bay_x < -4500.0 or rng.randf() < 0.5)) else -1.0

	# 3. Randomize opposite-side military airfields (~70..83 km apart, guaranteed flat & dry!)
	var ru_x := rng.randf_range(-40200.0, -34200.0)
	var ru_z := rng.randf_range(-14500.0, 14500.0)
	for _t in range(24):
		if _raw_water_clearance(ru_x, ru_z) > 4800.0:
			break
		ru_z = rng.randf_range(-18000.0, 18000.0)
	var us_x := rng.randf_range(34200.0, 40200.0)
	var us_z := clampf(-ru_z * rng.randf_range(0.35, 1.05) + rng.randf_range(-5500.0, 5500.0), -16500.0, 16500.0)
	for _t in range(24):
		if _raw_water_clearance(us_x, us_z) > 4800.0:
			break
		us_z = rng.randf_range(-18000.0, 18000.0)
	BASE_RU = Vector3(ru_x, 20.0, ru_z)
	BASE_US = Vector3(us_x, 20.0, us_z)
	AircraftSpecs.BASE_RU = BASE_RU
	AircraftSpecs.BASE_US = BASE_US

	# 4. Shuffle authentic Middle-East city names
	var names: Array = []
	for nm in _CITY_NAME_POOL:
		names.append(String(nm))
	for i in range(names.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = names[i]; names[i] = names[j]; names[j] = tmp
	var ni := 0

	var new_cities: Array = []
	# #0 & #1: Twin waterfront Metropolises flanking opposite sides of the main river!
	var twin_base: String = names[ni]; ni += 1
	var mz_w := rng.randf_range(-6500.0, 6500.0)
	for _t in range(20):
		var cand_x := main_river_x(mz_w) - main_river_hw(mz_w) * 1.35 - rng.randf_range(3100.0, 4400.0)
		if _raw_water_clearance(cand_x, mz_w) > 2500.0:
			new_cities.append([twin_base + " Запад", snappedf(cand_x, 100.0), snappedf(mz_w, 100.0), 2320.0, 3, rng.randf_range(168.0, 192.0), "metropolis"])
			break
		mz_w = rng.randf_range(-10500.0, 10500.0)
	if new_cities.is_empty():
		var fb_wx := main_river_x(0.0) - 5200.0
		new_cities.append([twin_base + " Запад", snappedf(fb_wx, 100.0), 0.0, 2250.0, 3, 178.0, "metropolis"])

	var mz_e := clampf(-mz_w + rng.randf_range(-3800.0, 3800.0), -9500.0, 9500.0)
	for _t in range(20):
		var cand_xe := main_river_x(mz_e) + main_river_hw(mz_e) * 1.35 + rng.randf_range(3100.0, 4400.0)
		if _raw_water_clearance(cand_xe, mz_e) > 2500.0:
			new_cities.append([twin_base + " Восток", snappedf(cand_xe, 100.0), snappedf(mz_e, 100.0), 2240.0, 3, rng.randf_range(158.0, 184.0), "metropolis"])
			break
		mz_e = rng.randf_range(-10500.0, 10500.0)
	if new_cities.size() < 2:
		var fb_ex := main_river_x(2400.0) + 5400.0
		new_cities.append([twin_base + " Восток", snappedf(fb_ex, 100.0), 2400.0, 2200.0, 3, 168.0, "metropolis"])

	# #2: Southern Persian Gulf Naval & Cargo Port pinned RIGHT onto exact undulating coastline!
	var est_x := main_river_x(_dune_params.z)
	var sp_x := -12800.0 if (est_x > -2000.0 and rng.randf() < 0.65) else 12800.0
	for _t in range(24):
		var cx_p := rng.randf_range(-24000.0, 24000.0)
		if absf(cx_p - est_x) > 6800.0:
			sp_x = snappedf(cx_p, 100.0)
			break
	var sp_z := snappedf(gulf_coast_z(sp_x) - 1080.0, 100.0)
	var sp_name: String = "Порт-" + names[ni] + " (Залив)"; ni += 1
	new_cities.append([sp_name, sp_x, sp_z, 1660.0, 3, 136.0, "port"])

	# #3: Northern Delta Bay Naval & Cargo Port pinned RIGHT onto east or west bay shoreline!
	var np_x := snappedf(bay_x + _port_north_side * 6150.0, 100.0)
	var np_z := snappedf(bay_z + rng.randf_range(-400.0, 400.0), 100.0)
	var np_name: String = "Порт-" + names[ni] + " (Лиман)"; ni += 1
	new_cities.append([np_name, np_x, np_z, 1450.0, 2, 106.0, "port"])

	# #4..#13: 10 diverse themed regional cities distributed across the whole 180x180 km map!
	var sector_defs := [
		[-31000.0, -23000.0, -11000.0,  11000.0, "historic",   1540.0, 2, 114.0],
		[-27000.0, -14000.0, -26000.0, -10000.0, "oasis",      1340.0, 2,  90.0],
		[-21000.0, -10500.0,  -9000.0,   9000.0, "industrial", 1460.0, 2, 106.0],
		[-28000.0, -14000.0,  11000.0,  27000.0, "historic",   1360.0, 2,  94.0],
		[-16000.0,  -5500.0, -27000.0, -14500.0, "industrial", 1480.0, 2, 100.0],
		[ 23000.0,  31000.0, -11000.0,  11000.0, "metropolis", 1560.0, 2, 118.0],
		[ 14000.0,  27000.0,  10000.0,  26000.0, "oasis",      1340.0, 2,  92.0],
		[ 10500.0,  21000.0,  -9000.0,   9000.0, "industrial", 1460.0, 2, 108.0],
		[ 14000.0,  28000.0, -26000.0, -10000.0, "historic",   1340.0, 2,  96.0],
		[  6500.0,  17500.0,  16000.0,  29500.0, "industrial", 1560.0, 3, 124.0],
	]
	var themes_extra := ["historic", "industrial", "oasis", "metropolis"]
	for sd in sector_defs:
		var x0: float = float(sd[0]); var x1: float = float(sd[1])
		var z0: float = float(sd[2]); var z1: float = float(sd[3])
		var thm: String = String(sd[4])
		if rng.randf() < 0.30:
			thm = String(themes_extra[rng.randi() % themes_extra.size()])
		var rad_c: float = float(sd[5]) * rng.randf_range(0.92, 1.08)
		var tier_c: int = int(sd[6])
		var max_h: float = float(sd[7]) * rng.randf_range(0.90, 1.12)
		var best_p := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
		var best_sc := -1e9
		for _try in range(42):
			var px := rng.randf_range(x0, x1)
			var pz := rng.randf_range(z0, z1)
			var wc := _raw_water_clearance(px, pz)
			var min_cd := 1e9
			for ec in new_cities:
				min_cd = minf(min_cd, Vector2(px - float(ec[1]), pz - float(ec[2])).length())
			var min_bd := minf(Vector2(px - BASE_RU.x, pz - BASE_RU.z).length(), Vector2(px - BASE_US.x, pz - BASE_US.z).length())
			var sc := minf(wc - (rad_c + 900.0), 1200.0) + minf(min_cd - 8600.0, 0.0) * 2.0 + minf(min_bd - 6400.0, 0.0) * 2.5
			if sc > best_sc:
				best_sc = sc; best_p = Vector2(px, pz)
			if wc > rad_c + 1250.0 and min_cd > 8800.0 and min_bd > 6800.0:
				break
		var sfx := ""
		if thm == "oasis": sfx = "-Оазис"
		elif thm == "industrial": sfx = "-Пром"
		new_cities.append([String(names[ni]) + sfx, snappedf(best_p.x, 100.0), snappedf(best_p.y, 100.0), snappedf(rad_c, 10.0), tier_c, snappedf(max_h, 1.0), thm])
		ni = (ni + 1) % names.size()
	CITY_SPECS = new_cities

	# 5. Place 3 High-Detail Oil Refineries on guaranteed dry flat pads beside regional cities!
	var new_refs: Array = []
	var new_ref_meta: Array = []
	var ru_hosts: Array = []; var us_hosts: Array = []
	for ci in range(4, CITY_SPECS.size()):
		var cs: Array = CITY_SPECS[ci]
		if float(cs[1]) < 0.0: ru_hosts.append(cs)
		else: us_hosts.append(cs)
	var pick_list: Array = []
	if not us_hosts.is_empty(): pick_list.append([us_hosts[rng.randi() % us_hosts.size()], "US"])
	if not ru_hosts.is_empty(): pick_list.append([ru_hosts[rng.randi() % ru_hosts.size()], "RU"])
	if us_hosts.size() >= 2 and rng.randf() < 0.5:
		var h2: Array = us_hosts[0] if us_hosts[0] != pick_list[0][0] else us_hosts[1]
		pick_list.append([h2, "US"])
	elif ru_hosts.size() >= 2:
		var h2r: Array = ru_hosts[0] if ru_hosts[0] != pick_list[1][0] else ru_hosts[1]
		pick_list.append([h2r, "RU"])
	for ri in range(pick_list.size()):
		var hcs: Array = pick_list[ri][0]
		var rfac: String = String(pick_list[ri][1])
		var hc := Vector2(float(hcs[1]), float(hcs[2]))
		var hrad := float(hcs[3])
		var rp := hc + Vector2(hrad + 1700.0, 0.0)
		var best_wc := -1e9
		for ak in range(18):
			var ang := float(ak) * (TAU / 18.0) + rng.randf_range(-0.1, 0.1)
			var cand := hc + Vector2(cos(ang), sin(ang)) * (hrad + rng.randf_range(1650.0, 2250.0))
			var wc := _raw_water_clearance(cand.x, cand.y)
			var bd := minf(cand.distance_to(Vector2(BASE_RU.x, BASE_RU.z)), cand.distance_to(Vector2(BASE_US.x, BASE_US.z)))
			if bd < 5400.0: continue
			if wc > best_wc:
				best_wc = wc; rp = cand
			if wc > 2000.0:
				break
		var rname := "НПЗ «%s»" % String(hcs[0]).get_slice("-", 0)
		new_refs.append([snappedf(rp.x, 50.0), snappedf(rp.y, 50.0), 860.0])
		new_ref_meta.append([rname, snappedf(rp.x, 50.0), snappedf(rp.y, 50.0), rfac])
	REFINERY_SPECS = new_refs
	REFINERY_META = new_ref_meta

	# 6. Build connected organic Highway Network via Prim's MST + 4 clean ring/cross-river chords (<=19 segs)!
	var nodes: Array[Vector2] = [
		Vector2(BASE_RU.x + 360.0, BASE_RU.z),
		Vector2(BASE_US.x - 360.0, BASE_US.z),
	]
	for cs in CITY_SPECS:
		nodes.append(Vector2(float(cs[1]), float(cs[2])))
	var n_cnt := nodes.size()
	var in_tree := {}
	in_tree[0] = true
	var edges: Array = []
	var edge_set := {}
	while in_tree.size() < n_cnt:
		var best_u := -1; var best_v := -1; var best_w := 1e12
		for u in in_tree.keys():
			for v in range(n_cnt):
				if in_tree.has(v): continue
				if (u == 0 and v == 1) or (u == 1 and v == 0): continue
				var d := nodes[u].distance_to(nodes[v])
				var w := d + _seg_water_penalty(nodes[u], nodes[v])
				if w < best_w:
					best_w = w; best_u = u; best_v = v
		if best_v < 0: break
		in_tree[best_v] = true
		var a_i := mini(best_u, best_v); var b_i := maxi(best_u, best_v)
		edge_set["%d_%d" % [a_i, b_i]] = true
		edges.append([nodes[a_i], nodes[b_i]])

	# Ensure central twin-metropolis river crossing link exists (iconic cable-stayed bridge!)
	if not edge_set.has("2_3") and edges.size() < 19:
		edge_set["2_3"] = true
		edges.append([nodes[2], nodes[3]])

	# Add up to 19 total edges with shortest clean loop chords (avoiding bay interior & acute overlaps!)
	var cands: Array = []
	for u in range(2, n_cnt):
		for v in range(u + 1, n_cnt):
			var ek := "%d_%d" % [u, v]
			if edge_set.has(ek): continue
			if _seg_hits_bay_core(nodes[u], nodes[v]): continue
			var d := nodes[u].distance_to(nodes[v])
			if d < 32000.0:
				cands.append([d + _seg_water_penalty(nodes[u], nodes[v]), u, v])
	cands.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for cd in cands:
		if edges.size() >= 19: break
		var u: int = int(cd[1]); var v: int = int(cd[2])
		var ek := "%d_%d" % [u, v]
		edge_set[ek] = true
		edges.append([nodes[u], nodes[v]])
	HIGHWAY_SEGS = edges

	# 7. Scatter 12 dry desert villages along highway flanks & desert oases!
	var new_vills: Array = []
	for _vi in range(12):
		var placed := false
		for _try in range(36):
			var seg: Array = HIGHWAY_SEGS[rng.randi() % HIGHWAY_SEGS.size()]
			var t := rng.randf_range(0.28, 0.72)
			var mid_p: Vector2 = (seg[0] as Vector2).lerp(seg[1] as Vector2, t)
			var sd2 := ((seg[1] as Vector2) - (seg[0] as Vector2)).normalized()
			var vp := mid_p + Vector2(-sd2.y, sd2.x) * (rng.randf_range(520.0, 1400.0) * (1.0 if rng.randf() < 0.5 else -1.0))
			if _raw_water_clearance(vp.x, vp.y) < 950.0: continue
			if vp.distance_to(Vector2(BASE_RU.x, BASE_RU.z)) < 5000.0 or vp.distance_to(Vector2(BASE_US.x, BASE_US.z)) < 5000.0: continue
			var ok := true
			for cs in CITY_SPECS:
				if vp.distance_to(Vector2(float(cs[1]), float(cs[2]))) < float(cs[3]) + 1500.0:
					ok = false; break
			if not ok: continue
			for rs in REFINERY_SPECS:
				if vp.distance_to(Vector2(float(rs[0]), float(rs[1]))) < 1900.0:
					ok = false; break
			if not ok: continue
			for ev in new_vills:
				if vp.distance_to(Vector2(float(ev[0]), float(ev[1]))) < 4200.0:
					ok = false; break
			if ok:
				new_vills.append([snappedf(vp.x, 50.0), snappedf(vp.y, 50.0), rng.randf_range(440.0, 540.0)])
				placed = true; break
		if not placed:
			var fx := rng.randf_range(-28000.0, 28000.0); var fz := rng.randf_range(-24000.0, 24000.0)
			if _raw_water_clearance(fx, fz) > 1000.0:
				new_vills.append([snappedf(fx, 50.0), snappedf(fz, 50.0), 470.0])
	VILLAGE_SPECS = new_vills


static func apply_layout_shader_uniforms(terrain_mat: ShaderMaterial, ocean_mat: ShaderMaterial) -> void:
	var c_arr: Array[Vector4] = []
	for i in range(14):
		if i < CITY_SPECS.size():
			var cs: Array = CITY_SPECS[i]
			c_arr.append(Vector4(float(cs[1]), float(cs[2]), float(cs[3]) + 100.0, float(cs[4])))
		else:
			c_arr.append(Vector4(9e6, 9e6, 1.0, 0.0))
	var h_arr: Array[Vector4] = []
	for i in range(20):
		if i < HIGHWAY_SEGS.size():
			var sg: Array = HIGHWAY_SEGS[i]
			var a: Vector2 = sg[0]; var b: Vector2 = sg[1]
			h_arr.append(Vector4(a.x, a.y, b.x, b.y))
		else:
			h_arr.append(Vector4(9e6, 9e6, 9e6, 9e6))
	if terrain_mat != null:
		terrain_mat.set_shader_parameter("base_ru_xz", Vector2(BASE_RU.x, BASE_RU.z))
		terrain_mat.set_shader_parameter("base_us_xz", Vector2(BASE_US.x, BASE_US.z))
		terrain_mat.set_shader_parameter("river_params", _river_params)
		terrain_mat.set_shader_parameter("river_params2", _river_params2)
		terrain_mat.set_shader_parameter("trib_params", _trib_params)
		terrain_mat.set_shader_parameter("dune_params", _dune_params)
		terrain_mat.set_shader_parameter("desert_tint_id", _desert_tint_id)
		terrain_mat.set_shader_parameter("city_count", mini(14, CITY_SPECS.size()))
		terrain_mat.set_shader_parameter("city_data", c_arr)
		terrain_mat.set_shader_parameter("hseg_count", mini(20, HIGHWAY_SEGS.size()))
		terrain_mat.set_shader_parameter("hseg_data", h_arr)
	if ocean_mat != null:
		ocean_mat.set_shader_parameter("base_ru_xz", Vector2(BASE_RU.x, BASE_RU.z))
		ocean_mat.set_shader_parameter("base_us_xz", Vector2(BASE_US.x, BASE_US.z))
		ocean_mat.set_shader_parameter("river_params", _river_params)
		ocean_mat.set_shader_parameter("river_params2", _river_params2)
		ocean_mat.set_shader_parameter("trib_params", _trib_params)
		ocean_mat.set_shader_parameter("dune_params", _dune_params)


static func is_over_water(wx: float, wz: float) -> bool:
	return terrain_height(wx, wz) < 0.25


static func _analytic_terrain_height(wx: float, wz: float) -> float:
	# 1. Flat plateaus around BOTH airfields (ZERO runway clipping!)
	var d_ru := Vector2(wx - BASE_RU.x, wz - BASE_RU.z).length()
	var d_us := Vector2(wx - BASE_US.x, wz - BASE_US.z).length()
	var base_flat := _smoothstep(2800.0, 4800.0, minf(d_ru, d_us))

	# 2. Huge 180x180 km open arid desert plains with gentle rolling sand dunes (+12..+55 m, seeded!)
	var h := (
		sin(wx * 0.00010 + _dune_params.x) * cos(wz * 0.00011 + _dune_params.y) * 11.5 +
		sin(wx * 0.00038 - wz * 0.00034 + _dune_params.x * 0.7) * 5.2 +
		cos(wx * 0.00006 + wz * 0.00007 + _dune_params.y * 0.6) * 7.5 +
		sin(wx * 0.00095 + wz * 0.00080) * 2.4 +
		27.0
	)
	h = maxf(12.0, h)

	# Dramatic stratified Zagros desert rim mesas strictly along the extreme outer horizon (>50 km away!)
	var edge_n := _smoothstep(50000.0, 82000.0, -wz)
	var edge_x := _smoothstep(56000.0, 84000.0, absf(wx))
	var rim_env := maxf(edge_n, edge_x)
	if rim_env > 0.001:
		var mesa := (0.42 + 0.58 * absf(sin(wx * 0.00016 + wz * 0.00014))) * 360.0
		mesa = clampf(mesa, 0.0, 380.0)
		h += rim_env * mesa

	# Smooth flat city, oil refinery & village pads so NO skyscraper, port pier, tank or house EVER floats!
	var city_flat := 1.0
	for cs in CITY_SPECS:
		var dc := Vector2(wx - float(cs[1]), wz - float(cs[2])).length()
		var cr: float = float(cs[3])
		if dc < cr * 1.42:
			city_flat = minf(city_flat, _smoothstep(cr * 0.92, cr * 1.42, dc))
	for rs in REFINERY_SPECS:
		var dr := Vector2(wx - float(rs[0]), wz - float(rs[1])).length()
		var rr: float = float(rs[2])
		if dr < rr * 1.70:
			city_flat = minf(city_flat, _smoothstep(rr * 1.06, rr * 1.70, dr))
	for vs in VILLAGE_SPECS:
		var dv := Vector2(wx - float(vs[0]), wz - float(vs[1])).length()
		var vr: float = float(vs[2])
		if dv < vr * 1.50:
			city_flat = minf(city_flat, _smoothstep(vr * 0.90, vr * 1.50, dv))
	h = lerpf(21.0, h, city_flat)

	# 3. Wide navigable North-South desert river + estuary (smooth gentle banks, -18 m deep for warships!)
	var mrx := main_river_x(wz)
	var mhw := main_river_hw(wz)
	var riv_m := 1.0 - _smoothstep(mhw * 0.58, mhw * 1.24, absf(wx - mrx))
	h = lerpf(h, -18.0, riv_m)

	# 4. Wide navigable Western oasis tributary (680..1,360 m wide, -12.5 m deep)
	if wx < mrx + 420.0 and wx > -33000.0:
		var end_w := _smoothstep(-33000.0, -28500.0, wx)
		var tm1 := (1.0 - _smoothstep(280.0, 680.0, absf(wz - west_trib_z(wx)))) * end_w
		h = lerpf(h, -12.5, tm1)

	# 5. Wide navigable Eastern oasis tributary (680..1,360 m wide, -12.5 m deep)
	if wx > mrx - 420.0 and wx < 33000.0:
		var end_e := 1.0 - _smoothstep(28500.0, 33000.0, wx)
		var tm2 := (1.0 - _smoothstep(280.0, 680.0, absf(wz - east_trib_z(wx)))) * end_e
		h = lerpf(h, -12.5, tm2)

	# 6. Northern Delta Inland Bay / Oasis Lake (connected right into main river mouth, -20 m deep!)
	var ldx := (wx - _river_params2.z) / 4900.0
	var ldz := (wz - _river_params2.w) / 3400.0
	var lr2 := ldx * ldx + ldz * ldz
	if lr2 < 1.32:
		var lm := 1.0 - _smoothstep(0.72, 1.12, sqrt(lr2))
		h = lerpf(h, -20.0, lm)

	# 7. Southern Persian Gulf open sea (gently undulating shoreline right under southern port piers!)
	var gz_shore := gulf_coast_z(wx)
	var gulf_m := _smoothstep(gz_shore, gz_shore + 750.0, wz)
	h = lerpf(h, -24.0, gulf_m)
	if wz > gz_shore + 750.0:
		h -= (wz - (gz_shore + 750.0)) * 0.004

	var raw_h := maxf(-48.0, h)
	return lerpf(AIRFIELD_ELEV, raw_h, base_flat)


static func surface_height(wx: float, wz: float) -> float:
	# Exact barycentric interpolation matching the EXACT rendered GPU triangle diagonal split!
	if _t_segs <= 0 or _t_grid.is_empty():
		return _analytic_terrain_height(wx, wz)
	var gx := clampf(_world_to_grid_f(wx, _t_segs), 0.0, float(_t_segs) - 0.0001)
	var gz := clampf(_world_to_grid_f(wz, _t_segs), 0.0, float(_t_segs) - 0.0001)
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
	selected_faction: String,
	is_sandbox: bool = false,
	map_seed: int = 0
) -> Dictionary:
	for ch in world_root.get_children():
		world_root.remove_child(ch)
		ch.free()

	if map_seed != 0 and map_seed != current_map_seed:
		generate_random_layout(map_seed)

	var radar_dishes: Array = []
	var cloud_centers: Array = []
	var cloud_nodes: Array = []
	var ground_targets: Array = []

	clear_colliders()

	# 1. HUGE 180x180 km desert & Persian Gulf terrain mesh (focused ~275m inner corridor quads, 0.00m error!)
	var is_potato := settings.quality_preset in ["ulq", "potato"]
	var segs := 112 if is_potato else (240 if settings.terrain_detail == 0 else (310 if settings.terrain_detail == 1 else 400))
	var stride := segs + 1
	var verts_count := stride * stride
	var v_arr := PackedVector3Array(); v_arr.resize(verts_count)
	var n_arr := PackedVector3Array(); n_arr.resize(verts_count)
	var t_arr := PackedFloat32Array(); t_arr.resize(verts_count * 4)
	var uv_arr := PackedVector2Array(); uv_arr.resize(verts_count)
	_t_grid = PackedFloat32Array()
	_t_grid.resize(verts_count)
	_t_segs = segs
	var axis_x := PackedFloat32Array(); axis_x.resize(stride)
	var wt_z_arr := PackedFloat32Array(); wt_z_arr.resize(stride)
	var et_z_arr := PackedFloat32Array(); et_z_arr.resize(stride)
	var gc_z_arr := PackedFloat32Array(); gc_z_arr.resize(stride)
	var edge_x_arr := PackedFloat32Array(); edge_x_arr.resize(stride)
	var end_w_arr := PackedFloat32Array(); end_w_arr.resize(stride)
	var end_e_arr := PackedFloat32Array(); end_e_arr.resize(stride)
	var sin_wx1 := PackedFloat32Array(); sin_wx1.resize(stride)
	var dp_x := _dune_params.x
	var dp_y := _dune_params.y
	for i in range(stride):
		var wx_i := _grid_idx_to_world(i, segs)
		axis_x[i] = wx_i
		wt_z_arr[i] = west_trib_z(wx_i)
		et_z_arr[i] = east_trib_z(wx_i)
		gc_z_arr[i] = gulf_coast_z(wx_i)
		edge_x_arr[i] = _smoothstep(56000.0, 84000.0, absf(wx_i))
		end_w_arr[i] = _smoothstep(-33000.0, -28500.0, wx_i)
		end_e_arr[i] = 1.0 - _smoothstep(28500.0, 33000.0, wx_i)
		sin_wx1[i] = sin(wx_i * 0.00010 + dp_x) * 11.5

	# Pre-pack city / refinery / village flattening circles for O(1)-per-row fast exact height fill!
	var pad_n := CITY_SPECS.size() + REFINERY_SPECS.size() + VILLAGE_SPECS.size()
	var pad_cx := PackedFloat32Array(); pad_cx.resize(pad_n)
	var pad_cz := PackedFloat32Array(); pad_cz.resize(pad_n)
	var pad_rin := PackedFloat32Array(); pad_rin.resize(pad_n)
	var pad_rout := PackedFloat32Array(); pad_rout.resize(pad_n)
	var pad_r2 := PackedFloat32Array(); pad_r2.resize(pad_n)
	var pad_inv := PackedFloat32Array(); pad_inv.resize(pad_n)
	var pk_i := 0
	for cs in CITY_SPECS:
		var cr := float(cs[3]); var rin := cr * 0.92; var rout := cr * 1.42
		pad_cx[pk_i] = float(cs[1]); pad_cz[pk_i] = float(cs[2])
		pad_rin[pk_i] = rin; pad_rout[pk_i] = rout; pad_r2[pk_i] = rout * rout
		pad_inv[pk_i] = 1.0 / maxf(0.0001, rout - rin); pk_i += 1
	for rs in REFINERY_SPECS:
		var rr := float(rs[2]); var rin := rr * 1.06; var rout := rr * 1.70
		pad_cx[pk_i] = float(rs[0]); pad_cz[pk_i] = float(rs[1])
		pad_rin[pk_i] = rin; pad_rout[pk_i] = rout; pad_r2[pk_i] = rout * rout
		pad_inv[pk_i] = 1.0 / maxf(0.0001, rout - rin); pk_i += 1
	for vs in VILLAGE_SPECS:
		var vr := float(vs[2]); var rin := vr * 0.90; var rout := vr * 1.50
		pad_cx[pk_i] = float(vs[0]); pad_cz[pk_i] = float(vs[1])
		pad_rin[pk_i] = rin; pad_rout[pk_i] = rout; pad_r2[pk_i] = rout * rout
		pad_inv[pk_i] = 1.0 / maxf(0.0001, rout - rin); pk_i += 1

	var bru_x := BASE_RU.x; var bru_z := BASE_RU.z
	var bus_x := BASE_US.x; var bus_z := BASE_US.z
	var bay_cx := _river_params2.z; var bay_cz := _river_params2.w
	var inv_bay_x := 1.0 / 4900.0; var inv_bay_z := 1.0 / 3400.0
	var dp_x07 := dp_x * 0.7; var dp_y06 := dp_y * 0.6
	var inv_base_span := 1.0 / 2000.0
	var inv_trib_span := 1.0 / 400.0
	var inv_bay_span := 1.0 / 0.40
	var inv_gulf_span := 1.0 / 750.0
	var row_pads: Array[int] = []

	# Pass 1: Exact analytic height evaluation (bit-equivalent to _analytic_terrain_height, ~8x faster!)
	for iz in range(stride):
		var wz := axis_x[iz]
		var row := iz * stride
		var mrx := main_river_x(wz)
		var mhw := main_river_hw(wz)
		var mhw_in := mhw * 0.58
		var mhw_out := mhw * 1.24
		var inv_mhw := 1.0 / maxf(0.0001, mhw_out - mhw_in)
		var edge_n := _smoothstep(50000.0, 82000.0, -wz)
		var cos_wz1 := cos(wz * 0.00011 + dp_y)
		var wz_d2 := -wz * 0.00034 + dp_x07
		var wz_d3 := wz * 0.00007 + dp_y06
		var wz_d4 := wz * 0.00080
		var wz_ms := wz * 0.00014
		var dz_ru := wz - bru_z; var dz_ru2 := dz_ru * dz_ru
		var dz_us := wz - bus_z; var dz_us2 := dz_us * dz_us
		var near_ru_z := dz_ru2 < 23040000.0
		var near_us_z := dz_us2 < 23040000.0
		var ldz := (wz - bay_cz) * inv_bay_z
		var ldz2 := ldz * ldz
		var row_bay := ldz2 < 1.32
		var mrx_w := mrx + 420.0
		var mrx_e := mrx - 420.0
		row_pads.clear()
		for k in range(pad_n):
			if absf(wz - pad_cz[k]) < pad_rout[k]:
				row_pads.append(k)
		var n_rp := row_pads.size()
		var uv_v := wz * 0.002

		for ix in range(stride):
			var wx := axis_x[ix]
			var idx := row + ix

			var h := (
				sin_wx1[ix] * cos_wz1 +
				sin(wx * 0.00038 + wz_d2) * 5.2 +
				cos(wx * 0.00006 + wz_d3) * 7.5 +
				sin(wx * 0.00095 + wz_d4) * 2.4 +
				27.0
			)
			if h < 12.0:
				h = 12.0

			var rim_env := edge_n
			var ex := edge_x_arr[ix]
			if ex > rim_env:
				rim_env = ex
			if rim_env > 0.001:
				var mesa := (0.42 + 0.58 * absf(sin(wx * 0.00016 + wz_ms))) * 360.0
				if mesa > 380.0:
					mesa = 380.0
				h += rim_env * mesa

			if n_rp > 0:
				var city_flat := 1.0
				for rpi in range(n_rp):
					var k := row_pads[rpi]
					var dxp := wx - pad_cx[k]
					var dzp := wz - pad_cz[k]
					var d2 := dxp * dxp + dzp * dzp
					if d2 < pad_r2[k]:
						var dc := sqrt(d2)
						var tc := clampf((dc - pad_rin[k]) * pad_inv[k], 0.0, 1.0)
						var sc_f := tc * tc * (3.0 - 2.0 * tc)
						if sc_f < city_flat:
							city_flat = sc_f
				if city_flat < 1.0:
					h = 21.0 + (h - 21.0) * city_flat

			var adx_r := absf(wx - mrx)
			if adx_r < mhw_out:
				var tr := clampf((adx_r - mhw_in) * inv_mhw, 0.0, 1.0)
				var riv_m := 1.0 - tr * tr * (3.0 - 2.0 * tr)
				h += (-18.0 - h) * riv_m

			if wx < mrx_w and wx > -33000.0:
				var adz_w := absf(wz - wt_z_arr[ix])
				if adz_w < 680.0:
					var tw := clampf((adz_w - 280.0) * inv_trib_span, 0.0, 1.0)
					var tm1 := (1.0 - tw * tw * (3.0 - 2.0 * tw)) * end_w_arr[ix]
					h += (-12.5 - h) * tm1

			if wx > mrx_e and wx < 33000.0:
				var adz_e := absf(wz - et_z_arr[ix])
				if adz_e < 680.0:
					var te := clampf((adz_e - 280.0) * inv_trib_span, 0.0, 1.0)
					var tm2 := (1.0 - te * te * (3.0 - 2.0 * te)) * end_e_arr[ix]
					h += (-12.5 - h) * tm2

			if row_bay:
				var ldx := (wx - bay_cx) * inv_bay_x
				var lr2 := ldx * ldx + ldz2
				if lr2 < 1.32:
					var tb := clampf((sqrt(lr2) - 0.72) * inv_bay_span, 0.0, 1.0)
					var lm := 1.0 - tb * tb * (3.0 - 2.0 * tb)
					h += (-20.0 - h) * lm

			var gz_shore := gc_z_arr[ix]
			if wz > gz_shore:
				var tg := clampf((wz - gz_shore) * inv_gulf_span, 0.0, 1.0)
				var gulf_m := tg * tg * (3.0 - 2.0 * tg)
				h += (-24.0 - h) * gulf_m
				if wz > gz_shore + 750.0:
					h -= (wz - (gz_shore + 750.0)) * 0.004

			if h < -48.0:
				h = -48.0

			if near_ru_z or near_us_z:
				var dmin2 := 23040000.0
				if near_ru_z:
					var dx_ru := wx - bru_x
					var dr2 := dx_ru * dx_ru + dz_ru2
					if dr2 < dmin2: dmin2 = dr2
				if near_us_z:
					var dx_us := wx - bus_x
					var du2 := dx_us * dx_us + dz_us2
					if du2 < dmin2: dmin2 = du2
				if dmin2 < 23040000.0:
					var tbf := clampf((sqrt(dmin2) - 2800.0) * inv_base_span, 0.0, 1.0)
					var bf := tbf * tbf * (3.0 - 2.0 * tbf)
					h = AIRFIELD_ELEV + (h - AIRFIELD_ELEV) * bf

			_t_grid[idx] = h
			v_arr[idx] = Vector3(wx, h, wz)
			uv_arr[idx] = Vector2(wx * 0.002, uv_v)

	# Pass 2: Fast central-difference normals & exact world-space tangents directly from _t_grid (~250x faster than 4x analytic + SurfaceTool!)
	var inv_dx_arr := PackedFloat32Array(); inv_dx_arr.resize(stride)
	for i in range(stride):
		inv_dx_arr[i] = 1.0 / maxf(0.001, axis_x[mini(segs, i + 1)] - axis_x[maxi(0, i - 1)])
	for iz in range(stride):
		var row := iz * stride
		var r_prev := maxi(0, iz - 1) * stride
		var r_next := mini(segs, iz + 1) * stride
		var inv_dz := inv_dx_arr[iz]
		for ix in range(stride):
			var idx := row + ix
			var ix0 := ix - 1 if ix > 0 else 0
			var ix1 := ix + 1 if ix < segs else segs
			var nx := (_t_grid[row + ix0] - _t_grid[row + ix1]) * inv_dx_arr[ix]
			var nz := (_t_grid[r_prev + ix] - _t_grid[r_next + ix]) * inv_dz
			var inv_l := 1.0 / sqrt(nx * nx + 1.0 + nz * nz)
			n_arr[idx] = Vector3(nx * inv_l, inv_l, nz * inv_l)
			var inv_t := 1.0 / sqrt(1.0 + nx * nx)
			var ti := idx * 4
			t_arr[ti] = inv_t
			t_arr[ti + 1] = -nx * inv_t
			t_arr[ti + 2] = 0.0
			t_arr[ti + 3] = -1.0

	var idx_arr := PackedInt32Array()
	idx_arr.resize(segs * segs * 6)
	var wi := 0
	for iz in range(segs):
		var r0 := iz * stride
		var r1 := r0 + stride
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
	arrays[Mesh.ARRAY_TANGENT] = t_arr
	arrays[Mesh.ARRAY_TEX_UV] = uv_arr
	arrays[Mesh.ARRAY_INDEX] = idx_arr
	var t_mesh := ArrayMesh.new()
	t_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "Terrain"
	terrain_mi.mesh = t_mesh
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
	if not tex_cache.has("city_plaza_diff"):
		tex_cache["city_plaza_diff"] = load("res://assets/textures/city/city_plaza_diff.jpg")
	var plaza_d: Texture2D = tex_cache["city_plaza_diff"] as Texture2D
	terrain_mat.set_shader_parameter("plaza_diff", plaza_d if plaza_d != null else tex_cache["asphalt_diff_4k"])
	terrain_mi.material_override = terrain_mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(terrain_mi)

	# 2. Seamless 280x280 km water plane feeding wide navigable rivers, northern bay & Persian Gulf!
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var pm := PlaneMesh.new()
	pm.size = Vector2(280000.0, 280000.0)
	var o_sub := 8 if is_potato else (16 if settings.water_quality == 0 else (40 if settings.water_quality == 1 else (64 if settings.water_quality == 2 else 84)))
	pm.subdivide_width = o_sub
	pm.subdivide_depth = o_sub
	ocean.mesh = pm
	var ocean_mat := ShaderMaterial.new()
	ocean_mat.shader = load("res://shaders/ocean.gdshader")
	apply_layout_shader_uniforms(terrain_mat, ocean_mat)
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ocean.position.y = 0.0
	world_root.add_child(ocean)

	# 3. 14 Remade Multi-District Desert Cities, Bazaars, 2 Ports, 3 Oil Refineries & 12 Villages!
	var city_gt: Array = [] if is_sandbox else ground_targets
	var flare_positions := _build_desert_cities(world_root, tex_cache, settings.terrain_detail, settings.quality_preset, city_gt)

	# 4. High-Clearance Multi-Span Cable/Concrete River Bridges (28m clearance for warships!)
	_build_river_bridges(world_root, tex_cache, settings.quality_preset)

	# 5. Live Desert Highway & City Boulevard Traffic (256 GPU-instanced vehicles, 4 draw calls!)
	var traffic_data := _build_desert_traffic(world_root, settings.quality_preset)

	# 6. Oasis Date-Palms & Desert Riverside Tree Groves (casting real grounded shadows!)
	var foliage_mats := _build_oasis_groves(world_root, tex_cache, settings.terrain_detail, settings.quality_preset)

	# 7. High-altitude sparse fair-weather sunlit desert cumulus banks across 180x180 km!
	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = load("res://shaders/cloud_soft.gdshader")
	var c_mesh := SphereMesh.new()
	c_mesh.radius = 520.0; c_mesh.height = 240.0; c_mesh.radial_segments = 14; c_mesh.rings = 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 202690
	var c_count := 8 if is_potato else (24 if settings.terrain_detail == 0 else 42)
	for i in range(c_count):
		var cg := Node3D.new()
		var cpos := Vector3(rng.randf_range(-68000.0, 68000.0), rng.randf_range(2600.0, 6200.0), rng.randf_range(-62000.0, 62000.0))
		cg.position = cpos
		cloud_centers.append(cpos)
		var puffs := rng.randi_range(3, 4)
		for k in range(puffs):
			var cm := MeshInstance3D.new()
			cm.mesh = c_mesh
			cm.material_override = cloud_mat
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cm.visibility_range_end = 34000.0
			var ang := (float(k) / float(puffs)) * TAU + rng.randf_range(-0.35, 0.35)
			var rad := 0.0 if k == 0 else rng.randf_range(440.0, 780.0)
			cm.position = Vector3(cos(ang) * rad, rng.randf_range(-35.0, 85.0), sin(ang) * rad)
			var sx := rng.randf_range(2.4, 3.8) if k == 0 else rng.randf_range(1.6, 2.8)
			var sy := rng.randf_range(0.75, 1.25)
			cm.scale = Vector3(sx, sy, rng.randf_range(1.9, 3.2))
			cg.add_child(cm)
		world_root.add_child(cg)
		cloud_nodes.append(cg)

	# 8. Detailed Desert Military Airfields (RU West & US East — 77.6 km apart!)
	var af_gt: Array = [] if is_sandbox else ground_targets
	var af_mats := _build_airfields(world_root, tex_cache, radar_dishes, af_gt)

	# 9. Distributed Desert SAM/AAA Umbrella & MBT Columns (skipped cleanly in Sandbox mode!)
	if not is_sandbox:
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

	# 3D GPU-instanced blowing desert sand & dust volume (skipped on POTATO ultra-low preset!)
	var dust_node := _build_desert_dust_volume(world_root)
	if is_potato and dust_node != null:
		dust_node.visible = false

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
# FULL REMAKE: 14 MULTI-DISTRICT DESERT CITIES, BAZAARS, 2 NAVAL PORTS & 3 НПЗ
# Rich architectural variety via chunked MultiMesh (zero FPS loss on RTX 3060!):
#   - 5 CC0 Poly Haven PBR material channels (plaster, sandstone, apt, corrugated, glass)
#   - Cylindrical & Hexagonal modern landmark glass skyscrapers
#   - Pitched-roof industrial warehouses & cylindrical silos
#   - Grand 4-minaret mosques & courtyard arcades with gold/turquoise/emerald domes
#   - Stone-paved bazaar plazas with colorful shaded market awnings & water fountains
#   - 2 Naval & cargo ports (concrete piers, colorful 40ft containers, harbor cranes!)
#   - Wide 160m War-Thunder-ready urban combat streets + concrete jersey barriers!
# ============================================================================
static func _build_desert_cities(
	world_root: Node3D,
	tex_cache: Dictionary,
	detail_level: int,
	preset: String,
	ground_targets: Array
) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 774309
	var is_potato := preset in ["ulq", "potato"]
	var density_mul := 0.24 if is_potato else (0.48 if detail_level == 0 else (0.76 if detail_level == 1 else 1.0))
	var cast_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not is_potato else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cast_detail := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset in ["medium", "high", "movie"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bld_xf: Array[Transform3D] = []; var bld_col: Array[Color] = []
	var cyl_bld_xf: Array[Transform3D] = []; var cyl_bld_col: Array[Color] = []
	var hex_bld_xf: Array[Transform3D] = []; var hex_bld_col: Array[Color] = []
	var pitch_xf: Array[Transform3D] = []; var pitch_col: Array[Color] = []
	var roof_xf: Array[Transform3D] = []
	var dome_xf: Array[Transform3D] = []; var dome_col: Array[Color] = []
	var min_xf: Array[Transform3D] = []
	var silo_xf: Array[Transform3D] = []
	var mast_xf: Array[Transform3D] = []
	var cont_xf: Array[Transform3D] = []; var cont_col: Array[Color] = []
	var awning_xf: Array[Transform3D] = []; var awning_col: Array[Color] = []
	var cover_xf: Array[Transform3D] = []
	var crane_xf: Array[Transform3D] = []; var crane_col: Array[Color] = []
	var quay_xf: Array[Transform3D] = []
	var plaza_xf: Array[Transform3D] = []
	var flare_positions: Array = []

	var tints_adobe := [
		Color(0.84, 0.72, 0.56), Color(0.88, 0.79, 0.65), Color(0.77, 0.60, 0.44),
		Color(0.74, 0.64, 0.50), Color(0.85, 0.68, 0.50), Color(0.80, 0.74, 0.63),
	]
	var tints_stone := [
		Color(0.90, 0.83, 0.70), Color(0.84, 0.76, 0.62), Color(0.79, 0.69, 0.55),
		Color(0.87, 0.78, 0.63),
	]
	var tints_tower := [
		Color(0.86, 0.84, 0.79), Color(0.76, 0.78, 0.80), Color(0.70, 0.74, 0.79),
		Color(0.84, 0.77, 0.66), Color(0.66, 0.74, 0.76), Color(0.82, 0.73, 0.61),
	]
	var tints_ind := [
		Color(0.72, 0.71, 0.67), Color(0.64, 0.66, 0.68), Color(0.76, 0.68, 0.58),
		Color(0.60, 0.63, 0.64),
	]
	var container_cols := [
		Color(0.74, 0.19, 0.14), Color(0.14, 0.34, 0.58), Color(0.18, 0.46, 0.28),
		Color(0.82, 0.46, 0.12), Color(0.82, 0.68, 0.18), Color(0.78, 0.76, 0.72),
	]
	var awning_cols := [
		Color(0.86, 0.30, 0.16), Color(0.90, 0.66, 0.14), Color(0.16, 0.46, 0.62),
		Color(0.24, 0.50, 0.30), Color(0.88, 0.82, 0.68), Color(0.72, 0.22, 0.28),
	]
	var dome_palette := [
		Color(0.10, 0.58, 0.66), Color(0.94, 0.76, 0.24), Color(0.14, 0.48, 0.42),
		Color(0.18, 0.42, 0.68),
	]

	for ci in range(CITY_SPECS.size()):
		var cs: Array = CITY_SPECS[ci]
		var cx: float = float(cs[1]); var cz: float = float(cs[2])
		var rad: float = float(cs[3]); var tier: int = int(cs[4]); var max_h: float = float(cs[5])
		var theme: String = String(cs[6]) if cs.size() > 6 else "metropolis"

		# Wide 160m city block grid matching terrain_wt.gdshader (wide streets for tank/infantry urban battles!)
		var grid_step := 160.0
		var n_cells := int(ceil(rad / grid_step))
		for gz in range(-n_cells, n_cells + 1):
			for gx in range(-n_cells, n_cells + 1):
				var bx: float = floorf((cx + float(gx) * grid_step) / grid_step) * grid_step + grid_step * 0.5
				var bz: float = floorf((cz + float(gz) * grid_step) / grid_step) * grid_step + grid_step * 0.5
				var dc := Vector2(bx - cx, bz - cz).length()
				if dc > rad:
					continue
				if _near_any_highway(bx, bz, 68.0):
					continue
				var norm_d := dc / rad
				var gh := terrain_height(bx, bz)
				if gh < 8.5:
					continue

				# Iconic central Grand Mosque plaza + gleaming dome + 2 or 4 slender minarets!
				if gx == 0 and gz == 0:
					plaza_xf.append(Transform3D(Basis().scaled(Vector3(118.0, 0.5, 118.0)), Vector3(bx, gh + 0.12, bz)))
					var mh := 22.0 if tier == 3 else 17.5
					var mw := 64.0 if tier == 3 else 50.0
					bld_xf.append(Transform3D(Basis().scaled(Vector3(mw, mh + 6.0, mw)), Vector3(bx, gh + mh * 0.5 - 3.0, bz)))
					bld_col.append(Color(0.92, 0.86, 0.74, 0.30))
					add_box_collider(bx, gh - 4.0, gh + mh, bz, mw, mw, 0.0)
					# Secondary side arcade wings
					for ax_s in [-mw * 0.56, mw * 0.56]:
						bld_xf.append(Transform3D(Basis().scaled(Vector3(12.0, mh * 0.55 + 5.0, mw * 0.88)), Vector3(bx + float(ax_s), gh + mh * 0.275 - 2.5, bz)))
						bld_col.append(Color(0.89, 0.82, 0.69, 0.29))
					var dr := 24.0 if tier == 3 else 19.0
					dome_xf.append(Transform3D(Basis().scaled(Vector3(dr, dr * 0.85, dr)), Vector3(bx, gh + mh + 2.2, bz)))
					dome_col.append(dome_palette[ci % dome_palette.size()])
					add_cyl_collider(bx, gh + mh, gh + mh + dr * 0.88, bz, dr * 0.92)
					var m_off := mw * 0.48
					var m_pairs := [[-m_off, -m_off], [m_off, -m_off]]
					if tier == 3 or theme == "historic":
						m_pairs.append([-m_off, m_off]); m_pairs.append([m_off, m_off])
					var m_ht := 76.0 if tier == 3 else 58.0
					for mp in m_pairs:
						var mxp: float = bx + float(mp[0]); var mzp: float = bz + float(mp[1])
						min_xf.append(Transform3D(Basis().scaled(Vector3(3.8, m_ht, 3.8)), Vector3(mxp, gh + m_ht * 0.44, mzp)))
						dome_xf.append(Transform3D(Basis().scaled(Vector3(3.3, 4.4, 3.3)), Vector3(mxp, gh + m_ht * 0.94, mzp)))
						dome_col.append(dome_palette[(ci + 1) % dome_palette.size()])
						add_cyl_collider(mxp, gh - 4.0, gh + m_ht * 0.92, mzp, 4.0)
					continue

				# Open-air Bazaar / Market Square blocks (colorful shaded awnings + fountain + tactical tank square!)
				var is_bazaar := ((absi(gx) == 2 and gz == 0) or (gx == 0 and absi(gz) == 2)) and (theme in ["historic", "oasis", "metropolis"]) and tier >= 2
				if is_bazaar:
					plaza_xf.append(Transform3D(Basis().scaled(Vector3(114.0, 0.45, 114.0)), Vector3(bx, gh + 0.10, bz)))
					# Central octagonal fountain rim
					silo_xf.append(Transform3D(Basis().scaled(Vector3(9.5, 2.4, 9.5)), Vector3(bx, gh + 1.0, bz)))
					add_cyl_collider(bx, gh - 1.0, gh + 2.2, bz, 9.5)
					# Colorful shaded market stall awnings in neat bazaar rows (wide lane in center for tanks!)
					for row_z in [-34.0, -18.0, 18.0, 34.0]:
						for col_x in [-34.0, -18.0, 18.0, 34.0]:
							if rng.randf() < 0.22:
								continue
							var axp := bx + float(col_x) + rng.randf_range(-1.8, 1.8)
							var azp := bz + float(row_z) + rng.randf_range(-1.8, 1.8)
							var arot := (PI * 0.5) * float(rng.randi() % 2)
							awning_xf.append(Transform3D(Basis(Vector3.UP, arot).scaled(Vector3(10.5, 0.45, 6.2)), Vector3(axp, gh + 3.8, azp)))
							awning_col.append(awning_cols[rng.randi() % awning_cols.size()])
							cover_xf.append(Transform3D(Basis(Vector3.UP, arot).scaled(Vector3(8.4, 1.6, 3.2)), Vector3(axp, gh + 0.8, azp)))
					continue

				# Determine local district archetype by quadrant + city theme!
				var quad_ang := atan2(bz - cz, bx - cx)
				var district := "res"
				if norm_d < (0.44 if tier == 3 else 0.36):
					district = "historic" if theme == "historic" else ("industrial" if theme == "industrial" else "downtown")
				elif theme == "port" and norm_d > 0.56 and quad_ang > 0.25 and ((gx + gz) % 3 == 0):
					district = "port_yard"
				elif theme == "industrial" or (theme == "port" and norm_d > 0.45 and quad_ang > 0.15) or (quad_ang < -1.1 and norm_d > 0.46):
					district = "industrial"
				elif theme == "historic" or (quad_ang > 1.3 and norm_d < 0.72):
					district = "historic"
				elif norm_d < 0.74:
					district = "apt"
				else:
					district = "res"

				# Organic density falloff toward desert dunes (richer cores in historic medinas & industrial parks!)
				var base_keep := 0.96 if district in ["historic", "downtown"] else (0.94 if district == "industrial" else 0.91)
				var keep_p := (base_keep - norm_d * 0.44) * density_mul
				if rng.randf() > keep_p:
					continue

				# Port terminal yard block: real cargo warehouse + office + concrete apron + container stacks (NO empty dirt blocks!)
				if district == "port_yard":
					plaza_xf.append(Transform3D(Basis().scaled(Vector3(122.0, 0.45, 122.0)), Vector3(bx, gh + 0.12, bz)))
					var wh_col: Color = tints_ind[rng.randi() % tints_ind.size()]
					var wh_w := 44.0; var wh_d := 26.0; var wh_h := 14.0
					var wh_x := bx - 22.0; var wh_z := bz - 26.0
					bld_xf.append(Transform3D(Basis().scaled(Vector3(wh_w, wh_h + 4.0, wh_d)), Vector3(wh_x, gh + wh_h * 0.5 - 2.0, wh_z)))
					bld_col.append(Color(wh_col.r, wh_col.g, wh_col.b, 0.72))
					pitch_xf.append(Transform3D(Basis().scaled(Vector3(wh_w * 1.03, 4.4, wh_d * 1.03)), Vector3(wh_x, gh + wh_h + 2.1, wh_z)))
					pitch_col.append(wh_col.darkened(0.16))
					add_box_collider(wh_x, gh - 2.0, gh + wh_h + 3.5, wh_z, wh_w, wh_d, 0.0)
					# Port control office block on east corner
					var of_x := bx + 30.0; var of_z := bz - 26.0; var of_h := 22.0
					bld_xf.append(Transform3D(Basis().scaled(Vector3(20.0, of_h + 4.0, 18.0)), Vector3(of_x, gh + of_h * 0.5 - 2.0, of_z)))
					bld_col.append(Color(wh_col.r * 0.94, wh_col.g * 0.96, wh_col.b, 0.52))
					add_box_collider(of_x, gh - 2.0, gh + of_h, of_z, 20.0, 18.0, 0.0)
					# Cargo container stacks along south quay half
					for rz in [8.0, 22.0, 36.0]:
						for rx in [-32.0, -8.0, 16.0, 36.0]:
							if rng.randf() < 0.18: continue
							var stacks := 2 if rng.randf() < 0.62 else 3
							for st_i in range(stacks):
								var cpos := Vector3(bx + float(rx), gh + 1.55 + float(st_i) * 3.05, bz + float(rz))
								cont_xf.append(Transform3D(Basis().scaled(Vector3(14.5, 2.95, 3.4)), cpos))
								cont_col.append(container_cols[rng.randi() % container_cols.size()])
							add_box_collider(bx + float(rx), gh - 1.0, gh + float(stacks) * 3.05, bz + float(rz), 14.5, 3.4, 0.0)
					continue

				# Clean non-overlapping 2x2 block quadrant slots (wide 160m main streets + cozy inner alleys!)
				var slots := [Vector2(-30.0, -30.0), Vector2(30.0, -30.0), Vector2(-30.0, 30.0), Vector2(30.0, 30.0)]
				for sw_i in range(3, 0, -1):
					var sw_j := rng.randi_range(0, sw_i)
					var sw_tmp: Vector2 = slots[sw_i]; slots[sw_i] = slots[sw_j]; slots[sw_j] = sw_tmp
				var sub_count := 1
				if detail_level == 0:
					sub_count = 2 if (district == "historic" and norm_d < 0.65) else 1
				elif district == "historic":
					sub_count = rng.randi_range(3, 4) if norm_d < 0.68 else rng.randi_range(2, 3)
					if norm_d < 0.52 and rng.randf() < 0.55:
						plaza_xf.append(Transform3D(Basis().scaled(Vector3(114.0, 0.35, 114.0)), Vector3(bx, gh + 0.06, bz)))
				elif district == "industrial":
					sub_count = rng.randi_range(2, 3) if norm_d < 0.78 else 2
				elif district == "downtown":
					sub_count = rng.randi_range(2, 3) if (tier == 3 and norm_d < 0.55) else 2
				else:
					sub_count = rng.randi_range(2, 3) if norm_d < 0.74 else rng.randi_range(1, 2)
				for si in range(mini(sub_count, 4)):
					var sl: Vector2 = slots[si]
					var ox := (sl.x + rng.randf_range(-5.5, 5.5)) if sub_count > 1 else rng.randf_range(-12.0, 12.0)
					var oz := (sl.y + rng.randf_range(-5.5, 5.5)) if sub_count > 1 else rng.randf_range(-12.0, 12.0)
					var wx := bx + ox; var wz := bz + oz
					var h_gnd := terrain_height(wx, wz)
					if h_gnd < 8.0 or _near_any_highway(wx, wz, 52.0):
						continue

					var bw: float; var bd: float; var bh: float; var style_a: float; var col: Color
					var rot_y := (PI * 0.5) * float(rng.randi() % 4)

					if district == "downtown" and rng.randf() < (0.78 if tier == 3 else 0.62):
						bh = rng.randf_range(52.0, max_h * (1.10 - norm_d * 0.68))
						style_a = rng.randf_range(0.84, 0.98) if rng.randf() < 0.62 else rng.randf_range(0.46, 0.60)
						col = tints_tower[rng.randi() % tints_tower.size()]
						var shape_r := rng.randf()
						if shape_r < 0.16 and bh > 65.0:
							# Landmark cylindrical modern glass skyscraper!
							var rad_t := rng.randf_range(12.5, 19.5)
							var bh_v := bh + 8.0
							cyl_bld_xf.append(Transform3D(Basis().scaled(Vector3(rad_t, bh_v, rad_t)), Vector3(wx, h_gnd + bh - bh_v * 0.5, wz)))
							cyl_bld_col.append(Color(col.r, col.g, col.b, 0.92))
							add_cyl_collider(wx, h_gnd - 4.0, h_gnd + bh, wz, rad_t)
							if bh > 95.0:
								cyl_bld_xf.append(Transform3D(Basis().scaled(Vector3(rad_t * 0.64, bh * 0.18, rad_t * 0.64)), Vector3(wx, h_gnd + bh + bh * 0.08, wz)))
								cyl_bld_col.append(Color(col.r * 0.95, col.g * 0.98, col.b, 0.95))
								mast_xf.append(Transform3D(Basis().scaled(Vector3(1.1, 30.0, 1.1)), Vector3(wx, h_gnd + bh + bh * 0.17 + 15.0, wz)))
								add_cyl_collider(wx, h_gnd + bh, h_gnd + bh + bh * 0.17 + 28.0, wz, 2.0)
							continue
						elif shape_r < 0.30 and bh > 62.0:
							# Landmark hexagonal / beveled crystal tower!
							var rad_h := rng.randf_range(13.0, 21.0)
							var bh_vh := bh + 8.0
							hex_bld_xf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(rad_h, bh_vh, rad_h)), Vector3(wx, h_gnd + bh - bh_vh * 0.5, wz)))
							hex_bld_col.append(Color(col.r, col.g, col.b, 0.89))
							add_cyl_collider(wx, h_gnd - 4.0, h_gnd + bh, wz, rad_h * 0.94)
							mast_xf.append(Transform3D(Basis().scaled(Vector3(1.0, 24.0, 1.0)), Vector3(wx, h_gnd + bh + 12.0, wz)))
							continue
						bw = rng.randf_range(22.0, 38.0); bd = rng.randf_range(20.0, 36.0)
						if bh > 76.0:
							# Stepped modern setback crown + spire
							var cw := bw * 0.62; var cd := bd * 0.62; var ch := bh * 0.24
							bld_xf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(cw, ch + 2.0, cd)), Vector3(wx, h_gnd + bh + ch * 0.5 - 1.0, wz)))
							bld_col.append(Color(col.r * 0.96, col.g * 0.97, col.b, style_a))
							add_box_collider(wx, h_gnd + bh - 1.0, h_gnd + bh + ch, wz, cw, cd, rot_y)
							roof_xf.append(Transform3D(Basis().scaled(Vector3(cw * 0.44, 5.2, cd * 0.44)), Vector3(wx, h_gnd + bh + ch + 1.2, wz)))
							if bh > 110.0:
								mast_xf.append(Transform3D(Basis().scaled(Vector3(1.2, 32.0, 1.2)), Vector3(wx, h_gnd + bh + ch + 16.0, wz)))
								add_cyl_collider(wx, h_gnd + bh + ch, h_gnd + bh + ch + 30.0, wz, 2.0)
						else:
							roof_xf.append(Transform3D(Basis().scaled(Vector3(bw * 0.38, 4.4, bd * 0.34)), Vector3(wx + bw * 0.12, h_gnd + bh + 1.2, wz)))
					elif district == "industrial":
						if rng.randf() < 0.22:
							# Twin industrial grain / chemical storage silos!
							var sr := rng.randf_range(7.0, 11.5); var sh_t := rng.randf_range(16.0, 32.0)
							silo_xf.append(Transform3D(Basis().scaled(Vector3(sr, sh_t + 5.0, sr)), Vector3(wx, h_gnd + sh_t * 0.5 - 2.5, wz)))
							add_cyl_collider(wx, h_gnd - 2.0, h_gnd + sh_t, wz, sr)
							if rng.randf() < 0.65:
								silo_xf.append(Transform3D(Basis().scaled(Vector3(sr * 0.85, sh_t * 0.88 + 5.0, sr * 0.85)), Vector3(wx + sr * 2.15, h_gnd + sh_t * 0.44 - 2.5, wz)))
								add_cyl_collider(wx + sr * 2.15, h_gnd - 2.0, h_gnd + sh_t * 0.88, wz, sr * 0.85)
							continue
						bw = rng.randf_range(22.0, 44.0); bd = rng.randf_range(16.0, 28.0)
						bh = rng.randf_range(10.0, 19.5)
						style_a = rng.randf_range(0.66, 0.78)
						col = tints_ind[rng.randi() % tints_ind.size()]
						# Gabled pitched warehouse roof!
						var p_h := rng.randf_range(3.6, 6.2)
						pitch_xf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(bw * 1.03, p_h, bd * 1.02)), Vector3(wx, h_gnd + bh + p_h * 0.48, wz)))
						pitch_col.append(col.darkened(0.14))
						if rng.randf() < 0.40:
							cont_xf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(12.5, 2.9, 3.2)), Vector3(wx + bw * 0.35, h_gnd + 1.45, wz + bd * 0.62)))
							cont_col.append(container_cols[rng.randi() % container_cols.size()])
					elif district == "historic":
						# Carved Middle-East sandstone medina buildings, windcatchers & small domes!
						bw = rng.randf_range(16.0, 32.0); bd = rng.randf_range(15.0, 28.0)
						bh = rng.randf_range(10.5, 34.0 * (1.0 - norm_d * 0.35))
						style_a = rng.randf_range(0.25, 0.38) if rng.randf() < 0.68 else rng.randf_range(0.08, 0.20)
						col = tints_stone[rng.randi() % tints_stone.size()]
						if rng.randf() < 0.16:
							var sdr := minf(bw, bd) * 0.34
							dome_xf.append(Transform3D(Basis().scaled(Vector3(sdr, sdr * 0.78, sdr)), Vector3(wx, h_gnd + bh + sdr * 0.12, wz)))
							dome_col.append(dome_palette[(ci + rng.randi()) % dome_palette.size()])
						elif rng.randf() < 0.45:
							roof_xf.append(Transform3D(Basis().scaled(Vector3(bw * 0.28, 4.8, bd * 0.24)), Vector3(wx, h_gnd + bh + 1.6, wz)))
					elif district == "apt":
						bw = rng.randf_range(19.0, 38.0); bd = rng.randf_range(17.0, 32.0)
						bh = rng.randf_range(20.0, 54.0 * (1.0 - norm_d * 0.28))
						style_a = rng.randf_range(0.43, 0.60)
						col = tints_adobe[rng.randi() % tints_adobe.size()]
						if rng.randf() < 0.70:
							roof_xf.append(Transform3D(Basis().scaled(Vector3(bw * 0.32, 3.6, bd * 0.28)), Vector3(wx - bw * 0.16, h_gnd + bh + 0.9, wz + bd * 0.10)))
					else:
						# Low-rise sun-baked adobe/terracotta villa + optional awning!
						bw = rng.randf_range(13.0, 26.0); bd = rng.randf_range(12.0, 24.0)
						bh = rng.randf_range(6.8, 16.5)
						style_a = rng.randf_range(0.06, 0.20)
						col = tints_adobe[rng.randi() % tints_adobe.size()]
						if rng.randf() < 0.24:
							awning_xf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(bw * 0.72, 0.35, 4.2)), Vector3(wx, h_gnd + 3.4, wz + bd * 0.56)))
							awning_col.append(awning_cols[rng.randi() % awning_cols.size()])

					var v_jit := rng.randf_range(0.89, 1.09)
					var bh_vis := bh + 8.0
					var bas := Basis(Vector3.UP, rot_y).scaled(Vector3(bw, bh_vis, bd))
					bld_xf.append(Transform3D(bas, Vector3(wx, h_gnd + bh - bh_vis * 0.5, wz)))
					bld_col.append(Color(clampf(col.r * v_jit, 0.12, 0.96), clampf(col.g * v_jit, 0.12, 0.96), clampf(col.b * v_jit, 0.12, 0.96), style_a))
					add_box_collider(wx, h_gnd - 4.0, h_gnd + bh, wz, bw, bd, rot_y)

				# Tactical urban street cover (concrete jersey barriers & low walls near block corners for Stage 4 tank/infantry fights!)
				if detail_level >= 1 and norm_d < 0.72 and rng.randf() < 0.42:
					var side_x := 64.0 if (rng.randf() < 0.5) else -64.0
					var jx := bx + side_x; var jz := bz + rng.randf_range(-42.0, 42.0)
					var jh := terrain_height(jx, jz)
					if jh > 8.0 and not _near_any_highway(jx, jz, 34.0):
						cover_xf.append(Transform3D(Basis().scaled(Vector3(1.4, 1.5, 11.0)), Vector3(jx, jh + 0.72, jz)))
						add_box_collider(jx, jh - 0.5, jh + 1.5, jz, 1.6, 11.0, 0.0)

		# Elevated concrete water tower landmark on outskirts of every regional/metro city
		var wtx := cx + rad * 0.62; var wtz := cz - rad * 0.36
		var wtgh := terrain_height(wtx, wtz)
		if wtgh > 8.5 and not _near_any_highway(wtx, wtz, 48.0):
			min_xf.append(Transform3D(Basis().scaled(Vector3(3.4, 34.0, 3.4)), Vector3(wtx, wtgh + 14.0, wtz)))
			silo_xf.append(Transform3D(Basis().scaled(Vector3(10.5, 9.5, 10.5)), Vector3(wtx, wtgh + 34.0, wtz)))
			add_cyl_collider(wtx, wtgh - 2.0, wtgh + 39.0, wtz, 10.5)

		# Naval & Cargo Port waterfront seawall apron + 3 deep-water finger piers, anchored dynamically to exact shoreline!
		if theme == "port":
			var is_south := (cz > 0.0)
			var bay_cx := _river_params2.z
			var gulf_zp := gulf_coast_z(cx)
			var n_side := _port_north_side
			# Continuous anchored concrete waterfront seawall tying all 3 piers cleanly into dry shore on ANY map seed!
			var sw_pos := Vector3(cx, -5.0, gulf_zp + 180.0) if is_south else Vector3(bay_cx + n_side * 4740.0, -5.0, cz)
			var sw_sz := Vector3(1460.0, 24.0, 420.0) if is_south else Vector3(440.0, 24.0, 1460.0)
			quay_xf.append(Transform3D(Basis().scaled(sw_sz), sw_pos))
			add_box_collider(sw_pos.x, -17.0, 7.0, sw_pos.z, sw_sz.x, sw_sz.z, 0.0)
			for pi in range(3):
				var px := (cx + float(pi - 1) * 440.0) if is_south else (bay_cx + n_side * 4120.0)
				var pz := (gulf_coast_z(px) + 690.0) if is_south else (cz + float(pi - 1) * 440.0)
				var p_sz := Vector3(114.0, 24.0, 740.0) if is_south else Vector3(820.0, 24.0, 114.0)
				quay_xf.append(Transform3D(Basis().scaled(p_sz), Vector3(px, -5.4, pz)))
				add_box_collider(px, -17.4, 6.6, pz, p_sz.x, p_sz.z, 0.0)
				# Twin tall red/white harbor gantry cranes per pier!
				for ci_g in [-1.0, 1.0]:
					var gx_p := px + (float(ci_g) * 32.0 if is_south else float(ci_g) * 150.0)
					var gz_p := pz + (float(ci_g) * 150.0 if is_south else float(ci_g) * 32.0)
					var g_rot := 0.0 if is_south else (PI * 0.5)
					crane_xf.append(Transform3D(Basis(Vector3.UP, g_rot).scaled(Vector3(4.8, 44.0, 16.0)), Vector3(gx_p, 27.0, gz_p)))
					crane_col.append(Color(0.86, 0.22, 0.14))
					crane_xf.append(Transform3D(Basis(Vector3.UP, g_rot).scaled(Vector3(68.0, 3.8, 5.4)), Vector3(gx_p, 46.0, gz_p)))
					crane_col.append(Color(0.94, 0.92, 0.88))
					add_box_collider(gx_p, 6.0, 49.0, gz_p, 18.0, 18.0, g_rot)
				# Pier container stacks (twin parallel lanes)
				for sk in range(6):
					var so := (float(sk) - 2.5) * 48.0
					var scx := px + (0.0 if is_south else so)
					var scz := pz + (so if is_south else 0.0)
					var c_sz := Vector3(16.0, 5.8, 7.6) if is_south else Vector3(7.6, 5.8, 16.0)
					cont_xf.append(Transform3D(Basis().scaled(c_sz), Vector3(scx, 9.5, scz)))
					cont_col.append(container_cols[(pi + sk) % container_cols.size()])
					add_box_collider(scx, 6.6, 12.4, scz, c_sz.x, c_sz.z, 0.0)

	# 12 Small desert villages & roadside checkpoints (buried foundations + solid 3D colliders!)
	for vs in VILLAGE_SPECS:
		var vx: float = float(vs[0]); var vz: float = float(vs[1]); var vr: float = float(vs[2])
		var vc := int(round(28.0 * density_mul))
		for _k in range(vc):
			var ang := rng.randf_range(0.0, TAU)
			var rr := sqrt(rng.randf()) * vr
			var wx := vx + cos(ang) * rr; var wz := vz + sin(ang) * rr
			if _near_any_highway(wx, wz, 56.0):
				continue
			var gh := terrain_height(wx, wz)
			if gh < 8.0:
				continue
			var bw := rng.randf_range(12.0, 26.0); var bd := rng.randf_range(11.0, 22.0)
			var bh := rng.randf_range(6.2, 20.0 if rr < vr * 0.34 else 11.5)
			var c: Color = tints_adobe[rng.randi() % tints_adobe.size()]
			var vrot := rng.randf_range(0.0, TAU)
			var bh_vis := bh + 8.0
			var bas := Basis(Vector3.UP, vrot).scaled(Vector3(bw, bh_vis, bd))
			bld_xf.append(Transform3D(bas, Vector3(wx, gh + bh - bh_vis * 0.5, wz)))
			bld_col.append(Color(c.r, c.g, c.b, 0.30 if bh > 14.0 else 0.12))
			add_box_collider(wx, gh - 4.0, gh + bh, wz, bw, bd, vrot)

	# 3 High-detail industrial Middle-East Oil Refineries placed dynamically per map seed!
	for ri in range(REFINERY_META.size()):
		var rm: Array = REFINERY_META[ri]
		var rname := String(rm[0])
		var rx := float(rm[1]); var rz := float(rm[2])
		var rfac := String(rm[3])
		GroundBuilder.build_detailed_refinery(
			world_root, rx, rz, terrain_height(rx, rz),
			rfac, rname, tex_cache, flare_positions, ground_targets, cast_sh, (ri == 0)
		)

	# Load real photographic Poly Haven CC0 PBR architectural textures (cached in tex_cache!)
	for tk_pair in [
		["city_plaster_diff", "res://assets/textures/city/city_plaster_diff.jpg"],
		["city_plaster_nor", "res://assets/textures/city/city_plaster_nor.jpg"],
		["city_sandstone_diff", "res://assets/textures/city/city_sandstone_diff.jpg"],
		["city_sandstone_nor", "res://assets/textures/city/city_sandstone_nor.jpg"],
		["city_corrugated_diff", "res://assets/textures/city/city_corrugated_diff.jpg"],
		["city_corrugated_nor", "res://assets/textures/city/city_corrugated_nor.jpg"],
		["city_plaza_diff", "res://assets/textures/city/city_plaza_diff.jpg"],
		["city_plaza_nor", "res://assets/textures/city/city_plaza_nor.jpg"],
	]:
		if not tex_cache.has(tk_pair[0]):
			tex_cache[tk_pair[0]] = load(tk_pair[1])
	var tx_pl_d: Texture2D = tex_cache["city_plaster_diff"] as Texture2D
	var tx_pl_n: Texture2D = tex_cache["city_plaster_nor"] as Texture2D
	var tx_st_d: Texture2D = tex_cache["city_sandstone_diff"] as Texture2D
	var tx_st_n: Texture2D = tex_cache["city_sandstone_nor"] as Texture2D
	var tx_co_d: Texture2D = tex_cache["city_corrugated_diff"] as Texture2D
	var tx_co_n: Texture2D = tex_cache["city_corrugated_nor"] as Texture2D
	var tx_pz_d: Texture2D = tex_cache["city_plaza_diff"] as Texture2D
	var tx_pz_n: Texture2D = tex_cache["city_plaza_nor"] as Texture2D

	var bld_mat := ShaderMaterial.new()
	bld_mat.shader = load("res://shaders/city_building.gdshader")
	bld_mat.set_shader_parameter("plaster_tex", tx_pl_d if tx_pl_d != null else tex_cache["asphalt_diff_4k"])
	bld_mat.set_shader_parameter("plaster_nor", tx_pl_n if tx_pl_n != null else tex_cache["asphalt_nor_4k"])
	bld_mat.set_shader_parameter("sandstone_tex", tx_st_d if tx_st_d != null else tex_cache["asphalt_diff_4k"])
	bld_mat.set_shader_parameter("sandstone_nor", tx_st_n if tx_st_n != null else tex_cache["asphalt_nor_4k"])
	bld_mat.set_shader_parameter("corrugated_tex", tx_co_d if tx_co_d != null else tex_cache["asphalt_diff_4k"])
	bld_mat.set_shader_parameter("corrugated_nor", tx_co_n if tx_co_n != null else tex_cache["asphalt_nor_4k"])
	bld_mat.set_shader_parameter("concrete_tex", tex_cache["asphalt_diff_4k"])
	bld_mat.set_shader_parameter("concrete_nor", tex_cache["asphalt_nor_4k"])

	var city_vis_mul := 0.38 if is_potato else 1.0
	if not bld_xf.is_empty():
		var bm := BoxMesh.new(); bm.size = Vector3.ONE
		_add_chunked_multimesh(world_root, "DesertCityBuildings", bm, bld_mat, bld_xf, bld_col, cast_sh, 54000.0 * city_vis_mul, 9500.0)
	if not cyl_bld_xf.is_empty():
		var cbm := CylinderMesh.new(); cbm.top_radius = 1.0; cbm.bottom_radius = 1.0; cbm.height = 1.0; cbm.radial_segments = 8 if is_potato else 18
		_add_chunked_multimesh(world_root, "CityCylTowers", cbm, bld_mat, cyl_bld_xf, cyl_bld_col, cast_sh, 62000.0 * city_vis_mul, 9500.0)
	if not hex_bld_xf.is_empty():
		var hbm := CylinderMesh.new(); hbm.top_radius = 0.94; hbm.bottom_radius = 1.02; hbm.height = 1.0; hbm.radial_segments = 6
		_add_chunked_multimesh(world_root, "CityHexTowers", hbm, bld_mat, hex_bld_xf, hex_bld_col, cast_sh, 62000.0 * city_vis_mul, 9500.0)

	if not pitch_xf.is_empty() and not is_potato:
		var prm := PrismMesh.new(); prm.size = Vector3.ONE; prm.left_to_right = 0.5
		var prmat := StandardMaterial3D.new()
		prmat.vertex_color_use_as_albedo = true; prmat.roughness = 0.54; prmat.metallic = 0.52
		if tx_co_d != null: prmat.albedo_texture = tx_co_d; prmat.uv1_triplanar = true; prmat.uv1_scale = Vector3(0.18, 0.18, 0.18)
		if tx_co_n != null: prmat.normal_enabled = true; prmat.normal_texture = tx_co_n; prmat.normal_scale = 0.65
		_add_chunked_multimesh(world_root, "WarehouseRoofs", prm, prmat, pitch_xf, pitch_col, cast_detail, 24000.0, 9500.0)

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.58, 0.55, 0.50); roof_mat.roughness = 0.84; roof_mat.metallic = 0.16
	if not roof_xf.is_empty() and not is_potato:
		var rm := BoxMesh.new(); rm.size = Vector3.ONE
		_add_chunked_multimesh(world_root, "CityRooftopUnits", rm, roof_mat, roof_xf, [], cast_detail, 13500.0, 9500.0)

	if not dome_xf.is_empty():
		var dm := SphereMesh.new(); dm.radius = 1.0; dm.height = 2.0; dm.radial_segments = 8 if is_potato else 16; dm.rings = 5 if is_potato else 10
		var dmat := StandardMaterial3D.new()
		dmat.vertex_color_use_as_albedo = true; dmat.metallic = 0.66; dmat.roughness = 0.19; dmat.clearcoat_enabled = not is_potato; dmat.clearcoat = 0.88
		_add_chunked_multimesh(world_root, "MosqueDomes", dm, dmat, dome_xf, dome_col, cast_sh, 46000.0 * city_vis_mul, 9500.0)

	if not min_xf.is_empty():
		var cm := CylinderMesh.new(); cm.top_radius = 0.68; cm.bottom_radius = 1.0; cm.height = 1.0; cm.radial_segments = 10
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.88, 0.82, 0.69); cmat.roughness = 0.80; cmat.metallic = 0.08
		if tx_st_d != null: cmat.albedo_texture = tx_st_d; cmat.uv1_scale = Vector3(2.0, 8.0, 1.0)
		if tx_st_n != null: cmat.normal_enabled = true; cmat.normal_texture = tx_st_n; cmat.normal_scale = 0.55
		_add_chunked_multimesh(world_root, "MinaretsAndTowers", cm, cmat, min_xf, [], cast_sh, 42000.0, 9500.0)

	if not silo_xf.is_empty():
		var tm := CylinderMesh.new(); tm.top_radius = 1.0; tm.bottom_radius = 1.0; tm.height = 1.0; tm.radial_segments = 16
		var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.76, 0.72, 0.64); tmat.roughness = 0.56; tmat.metallic = 0.36
		if tx_co_d != null: tmat.albedo_texture = tx_co_d; tmat.uv1_scale = Vector3(4.0, 2.0, 1.0)
		if tx_co_n != null: tmat.normal_enabled = true; tmat.normal_texture = tx_co_n; tmat.normal_scale = 0.48
		_add_chunked_multimesh(world_root, "CitySilosAndTanks", tm, tmat, silo_xf, [], cast_detail, 26000.0, 9500.0)

	if not mast_xf.is_empty():
		var spm := CylinderMesh.new(); spm.top_radius = 0.22; spm.bottom_radius = 1.0; spm.height = 1.0; spm.radial_segments = 6
		var spmat := StandardMaterial3D.new(); spmat.albedo_color = Color(0.82, 0.34, 0.26); spmat.metallic = 0.62; spmat.roughness = 0.38
		_add_chunked_multimesh(world_root, "SkyscraperSpires", spm, spmat, mast_xf, [], cast_detail, 18000.0, 9500.0)

	if not cont_xf.is_empty():
		var ctm := BoxMesh.new(); ctm.size = Vector3.ONE
		var ctmat := StandardMaterial3D.new(); ctmat.vertex_color_use_as_albedo = true; ctmat.roughness = 0.52; ctmat.metallic = 0.56
		if tx_co_n != null: ctmat.normal_enabled = true; ctmat.normal_texture = tx_co_n; ctmat.normal_scale = 0.75; ctmat.uv1_triplanar = true; ctmat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		_add_chunked_multimesh(world_root, "PortContainers", ctm, ctmat, cont_xf, cont_col, cast_detail, 12000.0, 9500.0)

	if not awning_xf.is_empty() and not is_potato:
		var awm := BoxMesh.new(); awm.size = Vector3.ONE
		var awmat := StandardMaterial3D.new(); awmat.vertex_color_use_as_albedo = true; awmat.roughness = 0.88; awmat.metallic = 0.0
		_add_chunked_multimesh(world_root, "BazaarAwnings", awm, awmat, awning_xf, awning_col, cast_detail, 7500.0, 9500.0)

	if not cover_xf.is_empty() and not is_potato:
		var cvm := BoxMesh.new(); cvm.size = Vector3.ONE
		var cvmat := StandardMaterial3D.new(); cvmat.albedo_color = Color(0.66, 0.61, 0.53); cvmat.roughness = 0.90
		if tx_st_d != null: cvmat.albedo_texture = tx_st_d
		_add_chunked_multimesh(world_root, "UrbanStreetCover", cvm, cvmat, cover_xf, [], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, 3200.0, 8000.0)

	if not quay_xf.is_empty():
		var qm := BoxMesh.new(); qm.size = Vector3.ONE
		var qmat := StandardMaterial3D.new(); qmat.albedo_color = Color(0.68, 0.64, 0.57); qmat.roughness = 0.86
		if tx_pz_d != null: qmat.albedo_texture = tx_pz_d; qmat.uv1_triplanar = true; qmat.uv1_scale = Vector3(0.04, 0.04, 0.04)
		if tx_pz_n != null and not is_potato: qmat.normal_enabled = true; qmat.normal_texture = tx_pz_n; qmat.normal_scale = 0.55
		_add_chunked_multimesh(world_root, "NavalPortQuays", qm, qmat, quay_xf, [], cast_sh, 46000.0 * city_vis_mul, 12000.0)

	if not crane_xf.is_empty() and not is_potato:
		var gcm := BoxMesh.new(); gcm.size = Vector3.ONE
		var gcmat := StandardMaterial3D.new(); gcmat.vertex_color_use_as_albedo = true; gcmat.roughness = 0.42; gcmat.metallic = 0.62
		_add_chunked_multimesh(world_root, "PortGantryCranes", gcm, gcmat, crane_xf, crane_col, cast_sh, 38000.0, 12000.0)

	if not plaza_xf.is_empty() and not is_potato:
		var pzm := BoxMesh.new(); pzm.size = Vector3.ONE
		var pzmat := StandardMaterial3D.new(); pzmat.albedo_color = Color(0.84, 0.77, 0.66); pzmat.roughness = 0.84
		if tx_pz_d != null: pzmat.albedo_texture = tx_pz_d; pzmat.uv1_triplanar = true; pzmat.uv1_scale = Vector3(0.06, 0.06, 0.06)
		if tx_pz_n != null: pzmat.normal_enabled = true; pzmat.normal_texture = tx_pz_n; pzmat.normal_scale = 0.50
		_add_chunked_multimesh(world_root, "CityStonePlazas", pzm, pzmat, plaza_xf, [], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, 14000.0, 9500.0)

	# Glowing orange gas-flare tips atop refinery stacks!
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.72, 0.24); fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.56, 0.14); fmat.emission_energy_multiplier = 9.0
	var fsph := SphereMesh.new(); fsph.radius = 4.6; fsph.height = 12.0; fsph.radial_segments = 8; fsph.rings = 5
	for fp in flare_positions:
		var fm := MeshInstance3D.new(); fm.mesh = fsph; fm.material_override = fmat
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fm.position = fp; world_root.add_child(fm)

	return flare_positions


# ============================================================================
# REAL 3D MULTI-SPAN RIVER BRIDGES WITH SEAMLESS SLOPED APPROACH RAMPS!
# - Zero vertical cliff walls at bridge ends (flush asphalt ramps into roads!)
# - Continuous buried concrete/sand embankments & deep-seated riverbed piers
# - High-clearance 28m central ship channel (240m span) for cruisers/corvettes
# - Exact sloped bridge_deck_y() interpolation so live traffic climbs smoothly!
# ============================================================================
static func _add_bridge_ramp(
	world_root: Node3D, a: Vector2, dir: Vector2, yaw: float, cy_b: float, sy_b: float,
	d0: float, d1: float, y_top_0: float, y_top_1: float,
	deck_mat: Material, pier_mat: Material, line_mat: Material, edge_mat: Material,
	emb_mat: Material, cast_sh: GeometryInstance3D.ShadowCastingSetting,
	lip_is_d0: bool
) -> void:
	var hlen := d1 - d0
	if hlen < 18.0:
		return
	var dy := y_top_1 - y_top_0
	var hyp := sqrt(hlen * hlen + dy * dy)
	var mid_xz := a + dir * ((d0 + d1) * 0.5)
	var mid_y := (y_top_0 + y_top_1) * 0.5
	var rx := atan2(dy, hlen) # local -Z is +dir -> +rx lifts -Z (d1) up!

	var rn := Node3D.new()
	rn.name = "BridgeRamp"
	rn.position = Vector3(mid_xz.x, mid_y, mid_xz.y)
	rn.rotation = Vector3(rx, yaw, 0.0)
	world_root.add_child(rn)

	# Asphalt ramp deck (top face sits at local y = 0.0, extending 20m buried past outer road lip so even cross-sloped banks seal 0-gap!)
	var d_ext := 20.0
	var d_shift := (d_ext * 0.5) if lip_is_d0 else (-d_ext * 0.5)
	var dm := BoxMesh.new(); dm.size = Vector3(40.0, 4.0, hyp + d_ext)
	var d_mi := MeshInstance3D.new(); d_mi.mesh = dm; d_mi.material_override = deck_mat
	d_mi.cast_shadow = cast_sh; d_mi.position = Vector3(0.0, -2.0, d_shift)
	rn.add_child(d_mi)

	# Continuous buried concrete abutment/embankment sealing underside completely to terrain!
	var em := BoxMesh.new(); em.size = Vector3(38.2, 26.0, maxf(10.0, hyp + 4.0))
	var e_mi := MeshInstance3D.new(); e_mi.mesh = em; e_mi.material_override = emb_mat
	e_mi.cast_shadow = cast_sh; e_mi.position = Vector3(0.0, -16.8, d_shift * 0.25)
	rn.add_child(e_mi)

	# Sloped concrete jersey side-parapets (recessed 12m back from outer road lip for clean entry!)
	var par_len := maxf(10.0, hyp - 14.0)
	var par_shift := (-7.0) if lip_is_d0 else 7.0
	var rm := BoxMesh.new(); rm.size = Vector3(1.8, 2.2, par_len)
	for rx_s in [-19.1, 19.1]:
		var r_mi := MeshInstance3D.new(); r_mi.mesh = rm; r_mi.material_override = pier_mat
		r_mi.cast_shadow = cast_sh; r_mi.position = Vector3(float(rx_s), 1.05, par_shift)
		rn.add_child(r_mi)

	# Sloped yellow centerline & crisp white shoulder edge stripes matching highway shader!
	var clm := BoxMesh.new(); clm.size = Vector3(1.1, 0.16, hyp * 0.96)
	var cl := MeshInstance3D.new(); cl.mesh = clm; cl.material_override = line_mat
	cl.position = Vector3(0.0, 0.08, 0.0); cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rn.add_child(cl)
	var edm := BoxMesh.new(); edm.size = Vector3(0.75, 0.14, hyp * 0.96)
	for ex in [-15.6, 15.6]:
		var ed := MeshInstance3D.new(); ed.mesh = edm; ed.material_override = edge_mat
		ed.position = Vector3(float(ex), 0.07, 0.0); ed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rn.add_child(ed)

	# Deep-seated vertical support piers anywhere ramp underside rises well above ground/water
	var n_sub := maxi(1, int(hlen / 110.0))
	for si in range(1, n_sub):
		var frac := float(si) / float(n_sub)
		var pd := lerpf(d0, d1, frac)
		var pt_xz := a + dir * pd
		var r_top := lerpf(y_top_0, y_top_1, frac)
		var ty := terrain_height(pt_xz.x, pt_xz.y)
		if r_top - 4.0 > ty + 1.5:
			var bot_y := minf(ty, -22.0) - 6.0
			var ph := (r_top - 2.0) - bot_y
			var pm_i := MeshInstance3D.new()
			var pmb := BoxMesh.new(); pmb.size = Vector3(34.0, ph, 7.6)
			pm_i.mesh = pmb; pm_i.material_override = pier_mat; pm_i.cast_shadow = cast_sh
			pm_i.position = Vector3(pt_xz.x, bot_y + ph * 0.5, pt_xz.y)
			pm_i.rotation.y = yaw
			world_root.add_child(pm_i)

	# Register exact sloped ramp surface in _bridges: local -Z is d1 (+dir), local +Z is d0 (-dir)!
	_bridges.append([mid_xz.x, mid_xz.y, 20.5, hlen * 0.5 + 1.5, y_top_1, y_top_0, cy_b, sy_b])
	add_box_collider(mid_xz.x, minf(y_top_0, y_top_1) - 10.0, maxf(y_top_0, y_top_1), mid_xz.y, 40.0, hlen, yaw, true)


static func _build_river_bridges(world_root: Node3D, tex_cache: Dictionary, preset: String) -> void:
	var cast_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset != "ulq" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_texture = tex_cache["asphalt_diff_4k"]
	deck_mat.albedo_color = Color(0.38, 0.36, 0.34)
	deck_mat.roughness = 0.82; deck_mat.uv1_scale = Vector3(1.0, 14.0, 1.0)
	var pier_mat := StandardMaterial3D.new()
	pier_mat.albedo_color = Color(0.75, 0.69, 0.59); pier_mat.roughness = 0.88
	var emb_mat := StandardMaterial3D.new()
	emb_mat.albedo_color = Color(0.64, 0.56, 0.44); emb_mat.roughness = 0.94
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.78, 0.30); line_mat.roughness = 0.65
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.86, 0.83, 0.76); edge_mat.roughness = 0.72
	var joint_mat := StandardMaterial3D.new()
	joint_mat.albedo_color = Color(0.28, 0.28, 0.30); joint_mat.metallic = 0.65; joint_mat.roughness = 0.42
	var bcn_mat := StandardMaterial3D.new()
	bcn_mat.albedo_color = Color(1.0, 0.28, 0.16); bcn_mat.emission_enabled = true
	bcn_mat.emission = Color(1.0, 0.24, 0.12); bcn_mat.emission_energy_multiplier = 5.5

	# Scan every highway segment at fine 25m resolution for actual water crossings!
	var br_idx := 0
	for seg in HIGHWAY_SEGS:
		var a: Vector2 = seg[0]; var b: Vector2 = seg[1]
		var seg_len := a.distance_to(b)
		if seg_len < 400.0:
			continue
		var dir := (b - a) / seg_len
		var step_m := 25.0
		var steps := int(ceil(seg_len / step_m))
		var raw_spans: Array = []
		var in_span := false
		var sp_start := 0.0
		var min_h := 999.0
		for i in range(steps + 1):
			var d := minf(float(i) * step_m, seg_len)
			var pt := a + dir * d
			var th_b := terrain_height(pt.x, pt.y)
			var wet := th_b < 5.5
			if wet and not in_span:
				in_span = true; sp_start = d; min_h = th_b
			elif wet and in_span:
				min_h = minf(min_h, th_b)
			elif (not wet or i == steps) and in_span:
				in_span = false
				if min_h < 1.2 and (d - sp_start) >= 90.0:
					raw_spans.append([sp_start, d])
		if raw_spans.is_empty():
			continue

		# Merge nearby crossings (< 380m apart) into one clean continuous viaduct!
		var spans: Array = [raw_spans[0]]
		for si in range(1, raw_spans.size()):
			var prev: Array = spans[spans.size() - 1]
			var cur: Array = raw_spans[si]
			if float(cur[0]) - float(prev[1]) < 380.0:
				prev[1] = float(cur[1])
			else:
				spans.append(cur)

		var yaw := atan2(-dir.x, -dir.y)
		var cy_b := cos(yaw); var sy_b := sin(yaw)

		for sp in spans:
			var w0 := maxf(260.0, float(sp[0]) - 55.0)
			var w1 := minf(seg_len - 260.0, float(sp[1]) + 55.0)
			var blen := w1 - w0
			if blen < 120.0:
				continue

			# Walk outward along BOTH banks to find solid dry highway anchor points for smooth sloped ramps!
			var is_major := blen > 580.0
			var deck_y := 28.0 if is_major else 21.0
			var r0 := w0 - 190.0
			var y0 := 18.0
			for _k in range(18):
				r0 = maxf(40.0, r0)
				var p0 := a + dir * r0
				y0 = terrain_height(p0.x, p0.y)
				var req := clampf(absf((deck_y + 2.0) - y0) * 14.5, 165.0, 420.0)
				if y0 >= 11.5 and (w0 - r0) >= req:
					break
				if r0 <= 40.0 or (w0 - r0) >= 440.0:
					break
				r0 -= 25.0
			var r1 := w1 + 190.0
			var y1 := 18.0
			for _k in range(18):
				r1 = minf(seg_len - 40.0, r1)
				var p1 := a + dir * r1
				y1 = terrain_height(p1.x, p1.y)
				var req := clampf(absf((deck_y + 2.0) - y1) * 14.5, 165.0, 420.0)
				if y1 >= 11.5 and (r1 - w1) >= req:
					break
				if r1 >= seg_len - 40.0 or (r1 - w1) >= 440.0:
					break
				r1 += 25.0

			# Raise deck slightly if bank terrain exceeds nominal deck so ramps ALWAYS grade smoothly upward!
			var max_bank := maxf(y0, y1)
			deck_y = clampf(maxf(deck_y, max_bank + 1.8), 21.0, 38.0)
			var flat_top := deck_y + 2.0

			var mid := a + dir * ((w0 + w1) * 0.5)
			var bn := Node3D.new(); bn.name = "RiverBridge_%d" % br_idx; br_idx += 1
			bn.position = Vector3(mid.x, deck_y, mid.y)
			bn.rotation.y = yaw
			world_root.add_child(bn)
			BRIDGE_POINTS.append([Vector3(mid.x, flat_top, mid.y), blen])

			# Flat high-clearance center deck over water
			var d_mi := MeshInstance3D.new()
			var dm := BoxMesh.new(); dm.size = Vector3(40.0, 4.0, blen + 2.0)
			d_mi.mesh = dm; d_mi.material_override = deck_mat; d_mi.cast_shadow = cast_sh
			bn.add_child(d_mi)
			for rx_s in [-19.1, 19.1]:
				var r_mi := MeshInstance3D.new()
				var rm := BoxMesh.new(); rm.size = Vector3(1.8, 2.2, blen + 2.0)
				r_mi.mesh = rm; r_mi.material_override = pier_mat; r_mi.cast_shadow = cast_sh
				r_mi.position = Vector3(float(rx_s), 3.05, 0.0); bn.add_child(r_mi)
			var cl := MeshInstance3D.new()
			var clm := BoxMesh.new(); clm.size = Vector3(1.1, 0.16, blen * 0.99)
			cl.mesh = clm; cl.material_override = line_mat; cl.position = Vector3(0.0, 2.08, 0.0)
			cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bn.add_child(cl)
			var edm := BoxMesh.new(); edm.size = Vector3(0.75, 0.14, blen * 0.99)
			for ex in [-15.6, 15.6]:
				var ed := MeshInstance3D.new(); ed.mesh = edm; ed.material_override = edge_mat
				ed.position = Vector3(float(ex), 2.07, 0.0); ed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bn.add_child(ed)
			# Steel expansion-joint collars at both ramp-to-deck seams
			var jm := BoxMesh.new(); jm.size = Vector3(40.6, 4.3, 3.6)
			for end_s in [-1.0, 1.0]:
				var j_mi := MeshInstance3D.new(); j_mi.mesh = jm; j_mi.material_override = joint_mat
				j_mi.position = Vector3(0.0, 0.04, float(end_s) * blen * 0.5)
				j_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bn.add_child(j_mi)

			# Register flat center deck in _bridges & 3D collision spatial hash
			_bridges.append([mid.x, mid.y, 20.5, blen * 0.5 + 1.5, flat_top, flat_top, cy_b, sy_b])
			add_box_collider(mid.x, deck_y - 2.0, flat_top, mid.y, 40.0, blen, yaw, true)
			for rx_c in [-19.1, 19.1]:
				var rwx := mid.x + float(rx_c) * cy_b
				var rwz := mid.y - float(rx_c) * sy_b
				add_box_collider(rwx, deck_y + 1.5, deck_y + 4.2, rwz, 2.0, blen, yaw, false)

			# Twin monumental cable-stayed bridge pylons flanking wide 240m central navigation span!
			if is_major and blen > 640.0:
				var tow_m := BoxMesh.new(); tow_m.size = Vector3(4.8, 102.0, 6.2)
				var xbm := BoxMesh.new(); xbm.size = Vector3(42.0, 4.4, 5.2)
				var bcn_m := SphereMesh.new(); bcn_m.radius = 1.6; bcn_m.height = 3.2
				var cab_mat := StandardMaterial3D.new()
				cab_mat.albedo_color = Color(0.84, 0.82, 0.78); cab_mat.metallic = 0.74; cab_mat.roughness = 0.32
				for tz in [-132.0, 132.0]:
					for tx in [-19.0, 19.0]:
						var tm_i := MeshInstance3D.new(); tm_i.mesh = tow_m; tm_i.material_override = pier_mat
						tm_i.cast_shadow = cast_sh; tm_i.position = Vector3(float(tx), 18.0, float(tz))
						bn.add_child(tm_i)
						var bm_i := MeshInstance3D.new(); bm_i.mesh = bcn_m; bm_i.material_override = bcn_mat
						bm_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						bm_i.position = Vector3(float(tx), 70.0, float(tz)); bm_i.visibility_range_end = 18000.0
						bn.add_child(bm_i)
						if not (preset in ["ulq", "potato"]):
							for dir_z in [-1.0, 1.0]:
								for ci_c in range(5):
									var dz_c := float(dir_z) * (28.0 + float(ci_c) * 23.0)
									var p_top := Vector3(float(tx), 64.0 - float(ci_c) * 4.0, float(tz))
									var p_bot := Vector3(float(tx), 2.2, float(tz) + dz_c)
									var dv_c := p_bot - p_top
									var c_mi := MeshInstance3D.new()
									var cm_b := BoxMesh.new(); cm_b.size = Vector3(0.55, dv_c.length(), 0.55)
									c_mi.mesh = cm_b; c_mi.material_override = cab_mat
									c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
									c_mi.position = (p_top + p_bot) * 0.5
									c_mi.rotation.x = atan2(dv_c.z, -dv_c.y)
									c_mi.visibility_range_end = 16000.0
									bn.add_child(c_mi)
					var xb_i := MeshInstance3D.new(); xb_i.mesh = xbm; xb_i.material_override = pier_mat
					xb_i.cast_shadow = cast_sh; xb_i.position = Vector3(0.0, 64.0, float(tz))
					bn.add_child(xb_i)

			# Deep-seated riverbed concrete piers (including ramp-joint piers at ±blen*0.5!)
			var n_piers := maxi(2, int(blen / 180.0))
			for pi in range(0, n_piers + 1):
				var pz := -blen * 0.5 + (float(pi) / float(n_piers)) * blen
				if is_major and blen > 640.0 and absf(pz) < 116.0:
					continue # Wide 232m clear channel for cruisers & corvettes!
				var pwx := mid.x + pz * sy_b
				var pwz := mid.y + pz * cy_b
				var bed_y := minf(terrain_height(pwx, pwz), -24.0) - 8.0
				var ph := (deck_y - 1.5) - bed_y
				var p_mi := MeshInstance3D.new()
				var pm_box := BoxMesh.new(); pm_box.size = Vector3(34.5, ph, 8.6)
				p_mi.mesh = pm_box; p_mi.material_override = pier_mat
				p_mi.cast_shadow = cast_sh; p_mi.position = Vector3(0.0, (bed_y + ph * 0.5) - deck_y, pz)
				bn.add_child(p_mi)
				add_box_collider(pwx, bed_y, deck_y - 1.5, pwz, 34.5, 8.6, yaw, false)

			# TWO SEAMLESS SLOPED APPROACH RAMPS tucked flush into dry bank highway asphalt (0 vertical cliff!)
			_add_bridge_ramp(
				world_root, a, dir, yaw, cy_b, sy_b,
				r0, w0, y0 - 0.24, flat_top,
				deck_mat, pier_mat, line_mat, edge_mat, emb_mat, cast_sh, true
			)
			_add_bridge_ramp(
				world_root, a, dir, yaw, cy_b, sy_b,
				w1, r1, flat_top, y1 - 0.24,
				deck_mat, pier_mat, line_mat, edge_mat, emb_mat, cast_sh, false
			)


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
	var count := 20 if (preset in ["ulq", "potato"]) else (140 if preset == "low" else 256)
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
	var is_potato := preset in ["ulq", "potato"]
	var target := 220 if is_potato else (1200 if detail_level == 0 else (2600 if detail_level == 1 else 4200))
	var rng := RandomNumberGenerator.new(); rng.seed = 90881
	var palm_xf: Array[Transform3D] = []; var palm_col: Array[Color] = []
	var oak_xf: Array[Transform3D] = []; var oak_col: Array[Color] = []

	# 1. Lush date-palm & olive groves hugging the widened navigable river, tributaries & northern delta bay!
	for _i in range(int(target * 0.62)):
		var wx: float; var wz: float
		var branch := rng.randf()
		if branch < 0.50:
			wz = rng.randf_range(-42000.0, 38000.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wx = main_river_x(wz) + side * (main_river_hw(wz) + rng.randf_range(260.0, 1420.0))
		elif branch < 0.70:
			wx = rng.randf_range(-31500.0, -1200.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wz = west_trib_z(wx) + side * rng.randf_range(580.0, 1520.0)
		elif branch < 0.90:
			wx = rng.randf_range(1200.0, 31500.0)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			wz = east_trib_z(wx) + side * rng.randf_range(580.0, 1520.0)
		else:
			var la := rng.randf_range(0.0, TAU)
			wx = -1400.0 + cos(la) * rng.randf_range(4900.0, 6100.0)
			wz = -34500.0 + sin(la) * rng.randf_range(3700.0, 4700.0)
		var h := terrain_height(wx, wz)
		if h < 5.5 or _near_any_highway(wx, wz, 58.0):
			continue
		var near_ref := false
		for rs in REFINERY_SPECS:
			if Vector2(wx - float(rs[0]), wz - float(rs[1])).length() < 480.0:
				near_ref = true; break
		if near_ref:
			continue
		if bool(check_point_collision(Vector3(wx, h + 2.0, wz), 5.0)["hit"]):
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
		for _k in range(int(58 * (float(target) / 4200.0))):
			var ang := rng.randf_range(0.0, TAU); var rr := rng.randf_range(cr * 0.68, cr * 1.32)
			var wx := cx + cos(ang) * rr; var wz := cz + sin(ang) * rr
			var h := terrain_height(wx, wz)
			if h < 6.5 or _near_any_highway(wx, wz, 54.0): continue
			var nr := false
			for rs in REFINERY_SPECS:
				if Vector2(wx - float(rs[0]), wz - float(rs[1])).length() < 480.0:
					nr = true; break
			if nr: continue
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
	if not tex_cache.has("sam_pbr_diff"):
		tex_cache["sam_pbr_diff"] = load("res://assets/textures/ground/sam_pbr_diff.jpg")
		tex_cache["sam_pbr_nor"] = load("res://assets/textures/ground/sam_pbr_nor.jpg")
		tex_cache["sam_pbr_rough"] = load("res://assets/textures/ground/sam_pbr_rough.jpg")
	var pd: Texture2D = tex_cache["sam_pbr_diff"] as Texture2D
	var pn: Texture2D = tex_cache["sam_pbr_nor"] as Texture2D
	var pr: Texture2D = tex_cache["sam_pbr_rough"] as Texture2D
	if pd != null and pn != null and pr != null:
		sm.set_shader_parameter("pbr_metal_diff", pd)
		sm.set_shader_parameter("pbr_metal_nor", pn)
		sm.set_shader_parameter("pbr_metal_rgh", pr)
		sm.set_shader_parameter("has_pbr_metal", 1.0)
	return sm


# ============================================================================
# WIDELY DISTRIBUTED DESERT AIR-DEFENSE UMBRELLA + ARMORED TANK BATTALIONS!
# ============================================================================
static func _ensure_dry_xz(x: float, z: float, min_h: float = 4.0) -> Vector2:
	if terrain_height(x, z) >= min_h:
		return Vector2(x, z)
	for rad_raw in [260.0, 520.0, 880.0, 1350.0, 1900.0, 2600.0]:
		var rad := float(rad_raw)
		for k in range(12):
			var a := float(k) * (TAU / 12.0)
			var nx := x + cos(a) * rad
			var nz := z + sin(a) * rad
			if terrain_height(nx, nz) >= min_h:
				return Vector2(nx, nz)
	return Vector2(x, z)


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

	# DYNAMICALLY DISTRIBUTED AIR DEFENSE ACROSS THE SEEDED 180x180 KM MAP (36 IADS units: 16 SAM + 20 AAA!)
	var g_rng := RandomNumberGenerator.new()
	g_rng.seed = (current_map_seed * 73856093 + 19349663) if current_map_seed != 0 else 884211
	var placements: Array = [
		["RU", "SAM", Vector3(BASE_RU.x + 880.0, 0.0, BASE_RU.z + 620.0),   "ЗРК (Авиабаза)"],
		["RU", "AAA", Vector3(BASE_RU.x - 620.0, 0.0, BASE_RU.z + 1150.0),  "ЗСУ-23-4 «Шилка» (База Ю)"],
		["RU", "AAA", Vector3(BASE_RU.x + 640.0, 0.0, BASE_RU.z - 1150.0),  "ЗСУ-23-4 «Шилка» (База С)"],
		["US", "SAM", Vector3(BASE_US.x - 880.0, 0.0, BASE_US.z - 620.0),   "ЗРК (Авиабаза)"],
		["US", "AAA", Vector3(BASE_US.x + 620.0, 0.0, BASE_US.z - 1150.0),  "M163 Vulcan (База С)"],
		["US", "AAA", Vector3(BASE_US.x - 640.0, 0.0, BASE_US.z + 1150.0),  "M163 Vulcan (База Ю)"],
	]
	# Place 1 SAM + 1 AAA battery guarding each of the 14 randomized cities (balanced RU west / US east)!
	for ci_p in range(CITY_SPECS.size()):
		var cs_p: Array = CITY_SPECS[ci_p]
		var cname_p := String(cs_p[0])
		var cx_p := float(cs_p[1]); var cz_p := float(cs_p[2]); var crad_p := float(cs_p[3])
		var fac_p := "RU" if cx_p < main_river_x(cz_p) else "US"
		var a1 := g_rng.randf_range(0.0, TAU)
		var sp_off := Vector2(cos(a1), sin(a1)) * (crad_p + g_rng.randf_range(520.0, 1050.0))
		var sam_xy := _ensure_dry_xz(cx_p + sp_off.x, cz_p + sp_off.y, 7.5)
		placements.append([fac_p, "SAM", Vector3(sam_xy.x, 0.0, sam_xy.y), "ЗРК (%s)" % cname_p])
		var a2 := a1 + PI * g_rng.randf_range(0.65, 1.35)
		var ap_off := Vector2(cos(a2), sin(a2)) * (crad_p + g_rng.randf_range(460.0, 980.0))
		var aaa_xy := _ensure_dry_xz(cx_p + ap_off.x, cz_p + ap_off.y, 7.5)
		var aa_lbl := "ЗСУ-23-4 «Шилка»" if fac_p == "RU" else "M163 Vulcan"
		placements.append([fac_p, "AAA", Vector3(aaa_xy.x, 0.0, aaa_xy.y), "%s (%s)" % [aa_lbl, cname_p]])
	# Extra AAA batteries guarding the 3 randomized oil refineries!
	for rm_p in REFINERY_META:
		var rfac_p := String(rm_p[3])
		var rxy := _ensure_dry_xz(float(rm_p[1]) + g_rng.randf_range(-650.0, 650.0), float(rm_p[2]) + g_rng.randf_range(620.0, 960.0), 7.5)
		var raa_lbl := "ЗСУ-23-4 «Шилка»" if rfac_p == "RU" else "M163 Vulcan"
		placements.append([rfac_p, "AAA", Vector3(rxy.x, 0.0, rxy.y), "%s (%s)" % [raa_lbl, String(rm_p[0])]])

	# Diverse real-world 1:1 anti-aircraft SAM types across the 84x84 km desert theater (NO ABM systems!)
	var ru_sam_types := ["s400", "bukm2", "pantsir", "torm2", "osa", "bukm3"]
	var us_sam_types := ["patriot", "nasams", "irist", "sampt", "crotale", "hawk"]
	var ru_sam_i := 0
	var us_sam_i := 0
	for item in placements:
		var fac: String = item[0]; var kind: String = item[1]
		var wp_raw: Vector3 = item[2]; var uname: String = item[3]
		var dry_xz := _ensure_dry_xz(wp_raw.x, wp_raw.z, 4.5)
		var wp := Vector3(dry_xz.x, 0.0, dry_xz.y)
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

	# 32 DYNAMIC DESERT-CAMO MAIN BATTLE TANKS (8 platoons × 4 tanks, 100% verified dry routes on EVERY seed!)
	var ru_tanks := ["Т-90М", "Т-72Б3", "Т-90М", "Т-72Б3"]
	var us_tanks := ["Т-84 «Оплот»", "Leopard 2A4", "Т-64БВ", "M1A1 Abrams"]
	var ru_cnt := 0; var us_cnt := 0
	var tank_columns: Array = []
	for ci_t in range(CITY_SPECS.size()):
		if ru_cnt >= 4 and us_cnt >= 4: break
		var cs_t: Array = CITY_SPECS[ci_t]
		var cx_t := float(cs_t[1]); var cz_t := float(cs_t[2]); var rad_t := float(cs_t[3])
		var fac_t := "RU" if cx_t < main_river_x(cz_t) else "US"
		if fac_t == "RU" and ru_cnt >= 4: continue
		if fac_t == "US" and us_cnt >= 4: continue
		var base_xy := _ensure_dry_xz(cx_t + (rad_t + 1150.0) * (-1.0 if fac_t == "RU" else 1.0), cz_t + g_rng.randf_range(-1200.0, 1200.0), 8.5)
		var pa := base_xy
		var pb := base_xy + Vector2(0.0, 2200.0)
		var can_move := false
		for _try_m in range(16):
			var ang_m := g_rng.randf_range(0.0, TAU)
			var len_m := g_rng.randf_range(3400.0, 6200.0)
			var ca := _ensure_dry_xz(cx_t + cos(ang_m) * (rad_t + 1100.0), cz_t + sin(ang_m) * (rad_t + 1100.0), 8.5)
			var tang := ang_m + PI * 0.5 + g_rng.randf_range(-0.35, 0.35)
			var cb := ca + Vector2(cos(tang), sin(tang)) * len_m
			var dry_ok := true
			var d_m := (cb - ca).normalized()
			var perp_m := Vector2(-d_m.y, d_m.x) * 48.0
			for si_m in range(25):
				var pp := ca.lerp(cb, float(si_m) / 24.0)
				if terrain_height(pp.x, pp.y) < 5.5 or terrain_height(pp.x + perp_m.x, pp.y + perp_m.y) < 5.5 or terrain_height(pp.x - perp_m.x, pp.y - perp_m.y) < 5.5:
					dry_ok = false; break
			if dry_ok:
				pa = ca; pb = cb; can_move = ((ru_cnt + us_cnt) % 4 != 2)
				break
		var lbl_t: String = (ru_tanks[ru_cnt] if fac_t == "RU" else us_tanks[us_cnt])
		if fac_t == "RU": ru_cnt += 1
		else: us_cnt += 1
		tank_columns.append([fac_t, "%s (%s)" % [lbl_t, String(cs_t[0]).get_slice(" ", 0)], pa, pb, 4, can_move])
	for col in tank_columns:
		var fac: String = col[0]; var tname: String = col[1]
		var pa: Vector2 = col[2]; var pb: Vector2 = col[3]
		var cnt: int = int(col[4]); var moving: bool = bool(col[5])
		var dir := (pb - pa).normalized()
		var yaw := atan2(-dir.x, -dir.y)
		for k in range(cnt):
			var frac := 0.12 + float(k) * 0.22
			var p2_raw := pa.lerp(pb, frac) + Vector2(-dir.y, dir.x) * (float((k % 2) * 2 - 1) * 42.0)
			var p2 := p2_raw if moving else _ensure_dry_xz(p2_raw.x, p2_raw.y, 5.5)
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
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if not is_rt else Sky.RADIANCE_SIZE_256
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
	env.glow_intensity = 0.48 if is_rt else 0.42
	env.glow_bloom = 0.09
	env.glow_hdr_threshold = 1.25

	# Fast half-res SSAO + crisp War Thunder Sky/Metal/Water SSR reflections!
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 2, 35.0, 100.0)
	env.ssao_enabled = settings.ssao_enabled
	env.ssao_radius = 3.2 if is_rt else 2.6
	env.ssao_intensity = 1.65 if is_rt else 1.40
	env.ssao_power = 1.5
	env.ssil_enabled = settings.ssil_enabled and is_rt
	env.ssil_intensity = 0.62

	env.ssr_enabled = (not is_low) or settings.ssr_enabled or is_rt
	env.ssr_max_steps = 26 if is_rt else 18
	env.ssr_fade_in = 0.14
	env.ssr_fade_out = 1.8
	env.ssr_depth_tolerance = 0.72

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
