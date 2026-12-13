class_name CockpitBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.2 — REAL 1:1 FIGHTER COCKPITS & 3D PILOT BUILDER
# - Loads authentic GPL FlightGear multi-surface PBR .res meshes (12 jets,
#   3 distinct 3D fighter pilots, K-36DM & ACES II ejection seats, real sticks,
#   real throttle quadrants, real WAR / ILS-31 HUD frames)
# - Generates crisp cached high-res instrument & MFD / panoramic glass / Soviet
#   analog steam-gauge / caution annunciator / side switch-console textures
# - Live animation hooks: control stick pitch/roll, throttle quadrant, rudder
#   pedals, dynamic master-caution / AB / LOCK annunciator lamps!
# ============================================================================

static var _mesh_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _load_res(fname: String) -> Mesh:
	if _mesh_cache.has(fname):
		return _mesh_cache[fname]
	var path := "res://assets/models/cockpits/%s.res" % fname
	var m: Mesh = null
	if ResourceLoader.exists(path):
		m = load(path) as Mesh
	_mesh_cache[fname] = m
	return m


static func _solid_mat(key: String, col: Color, met: float = 0.25, rgh: float = 0.62, emis: Color = Color.BLACK, e_mul: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = met
	m.roughness = rgh
	if e_mul > 0.01:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = e_mul
	_mat_cache[key] = m
	return m


static func _screen_mat(key: String, tex: Texture2D, emit_str: float = 1.45, tint: Color = Color.WHITE) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	var is_matte := ("analog" in key or "side_con" in key)
	m.roughness = 0.68 if is_matte else 0.18
	m.metallic = 0.08
	m.emission_enabled = true
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = tex
	m.emission = tint
	m.emission_energy_multiplier = emit_str
	m.clearcoat_enabled = not is_matte
	if not is_matte:
		m.clearcoat = 0.28
		m.clearcoat_roughness = 0.12
	_mat_cache[key] = m
	return m


# ---------- Fast Procedural High-Res Avionics Image Drawing Helpers ----------
static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, c: Color) -> void:
	var x1 := mini(img.get_width(), x0 + w)
	var y1 := mini(img.get_height(), y0 + h)
	var sx := maxi(0, x0)
	var sy := maxi(0, y0)
	for y in range(sy, y1):
		for x in range(sx, x1):
			img.set_pixel(x, y, c)


static func _stroke_rect(img: Image, x0: int, y0: int, w: int, h: int, c: Color, t: int = 1) -> void:
	_fill_rect(img, x0, y0, w, t, c)
	_fill_rect(img, x0, y0 + h - t, w, t, c)
	_fill_rect(img, x0, y0, t, h, c)
	_fill_rect(img, x0 + w - t, y0, t, h, c)


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0); var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1; var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var x := x0; var y := y0
	while true:
		_px(img, x, y, c)
		if x == x1 and y == y1: break
		var e2 := 2 * err
		if e2 >= dy: err += dy; x += sx
		if e2 <= dx: err += dx; y += sy


static func _draw_circle(img: Image, cx: int, cy: int, rad: int, c: Color, filled: bool = false) -> void:
	var r2 := rad * rad
	if filled:
		for y in range(cy - rad, cy + rad + 1):
			var dy2 := (y - cy) * (y - cy)
			for x in range(cx - rad, cx + rad + 1):
				if (x - cx) * (x - cx) + dy2 <= r2:
					_px(img, x, y, c)
	else:
		var steps := maxi(24, rad * 6)
		for i in range(steps):
			var a := float(i) / float(steps) * TAU
			_px(img, cx + int(round(cos(a) * rad)), cy + int(round(sin(a) * rad)), c)


static func _get_avionics_tex(kind: String) -> Texture2D:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var img: Image
	match kind:
		"mfd_radar":
			img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.015, 0.042, 0.030))
			_stroke_rect(img, 2, 2, 252, 252, Color(0.16, 0.65, 0.36), 2)
			var g_dim := Color(0.08, 0.34, 0.19)
			var g_hi := Color(0.22, 0.96, 0.50)
			for i in [64, 128, 192]:
				_draw_line(img, i, 18, i, 238, g_dim)
				_draw_line(img, 18, i, 238, i, g_dim)
			for r in [46, 92, 138, 184]:
				for s in range(60):
					var a := lerpf(-PI * 0.80, -PI * 0.20, float(s) / 59.0)
					_px(img, 128 + int(cos(a) * r), 232 + int(sin(a) * r), Color(0.14, 0.58, 0.32))
			_draw_line(img, 128, 232, 34, 62, Color(0.20, 0.80, 0.44))
			_draw_line(img, 128, 232, 222, 62, Color(0.20, 0.80, 0.44))
			_draw_line(img, 128, 232, 168, 42, Color(0.32, 1.0, 0.58))
			# Target blips + lock gate
			for bp in [[96, 118, Color(1.0, 0.30, 0.20)], [162, 86, Color(1.0, 0.78, 0.18)], [138, 148, Color(0.30, 0.84, 1.0)]]:
				_fill_rect(img, bp[0] - 4, bp[1] - 4, 8, 8, bp[2])
			_stroke_rect(img, 86, 108, 20, 20, Color(1.0, 0.28, 0.18), 2)
			# Soft-key ticks along MFD bezel
			for k in range(5):
				var p := 34 + k * 46
				_fill_rect(img, p, 6, 18, 6, g_hi)
				_fill_rect(img, p, 244, 18, 6, g_hi)
		"mfd_adi":
			img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.02, 0.03, 0.04))
			# Artificial horizon ball (sky azure top, desert ochre bottom)
			_fill_rect(img, 24, 24, 208, 104, Color(0.11, 0.36, 0.62))
			_fill_rect(img, 24, 128, 208, 104, Color(0.46, 0.28, 0.13))
			_fill_rect(img, 24, 126, 208, 4, Color(0.95, 0.97, 1.0))
			for off in [-66, -44, -22, 22, 44, 66]:
				var hw := 36 if absi(off) == 44 else 22
				_fill_rect(img, 128 - hw, 128 + off, hw * 2, 2, Color(0.90, 0.96, 1.0))
			# Center yellow aircraft bars
			_fill_rect(img, 82, 125, 34, 6, Color(1.0, 0.80, 0.14))
			_fill_rect(img, 140, 125, 34, 6, Color(1.0, 0.80, 0.14))
			_fill_rect(img, 124, 124, 8, 8, Color(1.0, 0.85, 0.20))
			# SPD & ALT side vertical tapes
			_fill_rect(img, 6, 24, 18, 208, Color(0.02, 0.06, 0.05))
			_fill_rect(img, 232, 24, 18, 208, Color(0.02, 0.06, 0.05))
			for ty in range(32, 224, 16):
				_fill_rect(img, 14, ty, 10, 2, Color(0.26, 0.96, 0.54))
				_fill_rect(img, 232, ty, 10, 2, Color(0.26, 0.96, 0.54))
			_stroke_rect(img, 2, 2, 252, 252, Color(0.26, 0.82, 0.66), 2)
		"mfd_ew":
			img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.018, 0.032, 0.038))
			_stroke_rect(img, 2, 2, 252, 252, Color(0.86, 0.64, 0.20), 2)
			# Upper RWR scope
			_draw_circle(img, 82, 88, 62, Color(0.20, 0.82, 0.48), false)
			_draw_circle(img, 82, 88, 38, Color(0.12, 0.54, 0.32), false)
			_draw_line(img, 20, 88, 144, 88, Color(0.10, 0.42, 0.26))
			_draw_line(img, 82, 26, 82, 150, Color(0.10, 0.42, 0.26))
			_fill_rect(img, 78, 84, 8, 8, Color(0.26, 0.98, 0.54))
			_fill_rect(img, 114, 52, 7, 7, Color(1.0, 0.26, 0.18))
			_fill_rect(img, 42, 62, 7, 7, Color(0.98, 0.76, 0.18))
			# Right twin engine RPM / EGT / FUEL vertical bars
			var cols := [Color(0.24, 0.94, 0.50), Color(0.24, 0.94, 0.50), Color(0.98, 0.74, 0.18), Color(0.30, 0.82, 0.98)]
			var hs := [112, 110, 88, 124]
			for bi in range(4):
				var bx := 162 + bi * 21
				_stroke_rect(img, bx, 26, 14, 132, Color(0.28, 0.42, 0.48), 1)
				_fill_rect(img, bx + 2, 156 - hs[bi], 10, hs[bi], cols[bi])
			# Bottom stores / pylon silhouette
			_draw_line(img, 36, 206, 220, 206, Color(0.28, 0.92, 0.54))
			_fill_rect(img, 118, 178, 20, 48, Color(0.24, 0.84, 0.48))
			for px in [50, 74, 98, 154, 178, 202]:
				_fill_rect(img, px, 212, 8, 22, Color(0.96, 0.72, 0.18) if (px == 50 or px == 202) else Color(1.0, 0.34, 0.24))
		"mfd_pcd":
			# Wide 5th-gen / EX Panoramic Cockpit Glass Display (512x192)
			img = Image.create(512, 192, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.015, 0.028, 0.036))
			_stroke_rect(img, 2, 2, 508, 188, Color(0.26, 0.78, 0.88), 2)
			# Dividers into 3 live tiles: Left TSD desert map, Center EADI, Right Radar+Engines
			_fill_rect(img, 176, 4, 3, 184, Color(0.18, 0.45, 0.56))
			_fill_rect(img, 336, 4, 3, 184, Color(0.18, 0.45, 0.56))
			# Left: tactical moving desert map + cyan river + route line
			_fill_rect(img, 10, 12, 160, 168, Color(0.22, 0.17, 0.09))
			for gy in range(24, 176, 24):
				_draw_line(img, 10, gy, 170, gy, Color(0.14, 0.36, 0.24))
			for gx in range(28, 170, 28):
				_draw_line(img, gx, 12, gx, 180, Color(0.14, 0.36, 0.24))
			_draw_line(img, 76, 12, 104, 180, Color(0.14, 0.56, 0.72))
			_draw_line(img, 79, 12, 107, 180, Color(0.14, 0.56, 0.72))
			_draw_circle(img, 90, 96, 42, Color(0.96, 0.28, 0.18), false)
			_fill_rect(img, 86, 92, 8, 8, Color(0.26, 0.98, 0.52))
			# Center: crisp glass EADI
			_fill_rect(img, 196, 18, 122, 76, Color(0.10, 0.38, 0.68))
			_fill_rect(img, 196, 94, 122, 76, Color(0.46, 0.29, 0.12))
			_fill_rect(img, 196, 93, 122, 3, Color.WHITE)
			for off in [-42, -21, 21, 42]:
				_fill_rect(img, 236, 94 + off, 42, 2, Color(0.92, 0.97, 1.0))
			_fill_rect(img, 224, 92, 24, 4, Color(1.0, 0.80, 0.16))
			_fill_rect(img, 266, 92, 24, 4, Color(1.0, 0.80, 0.16))
			# Right: BVR radar + twin turbine bars
			_draw_line(img, 404, 170, 350, 30, Color(0.22, 0.90, 0.52))
			_draw_line(img, 404, 170, 458, 30, Color(0.22, 0.90, 0.52))
			for r in [40, 80, 120]:
				_draw_circle(img, 404, 170, r, Color(0.10, 0.44, 0.26), false)
			_fill_rect(img, 392, 68, 8, 8, Color(1.0, 0.28, 0.18))
			_stroke_rect(img, 386, 62, 20, 20, Color(1.0, 0.28, 0.18), 1)
			for bi in range(2):
				var bx := 470 + bi * 16
				_stroke_rect(img, bx, 20, 11, 146, Color(0.32, 0.62, 0.72), 1)
				_fill_rect(img, bx + 2, 46, 7, 118, Color(0.24, 0.96, 0.56))
		"analog_ru", "analog_us":
			img = Image.create(512, 224, false, Image.FORMAT_RGBA8)
			var is_ru := (kind == "analog_ru")
			img.fill(Color(0.16, 0.40, 0.43) if is_ru else Color(0.14, 0.16, 0.18))
			var dials := [[78, 64, 46], [190, 64, 52], [304, 64, 46], [420, 64, 44], [96, 166, 40], [206, 166, 42], [318, 166, 40], [420, 166, 38]]
			for di in range(dials.size()):
				var d: Array = dials[di]
				var cx: int = d[0]; var cy: int = d[1]; var rad: int = d[2]
				_draw_circle(img, cx, cy, rad + 4, Color(0.05, 0.06, 0.07), true)
				_draw_circle(img, cx, cy, rad, Color(0.025, 0.03, 0.035), true)
				_draw_circle(img, cx, cy, rad + 2, Color(0.34, 0.38, 0.42), false)
				if di == 1:
					# Attitude indicator ball (АГД / ADI)
					_fill_rect(img, cx - rad + 8, cy - rad + 10, (rad - 8) * 2, rad - 10, Color(0.14, 0.42, 0.68))
					_fill_rect(img, cx - rad + 8, cy, (rad - 8) * 2, rad - 10, Color(0.42, 0.25, 0.12))
					_draw_line(img, cx - rad + 6, cy, cx + rad - 6, cy, Color.WHITE)
					_fill_rect(img, cx - 20, cy - 2, 40, 4, Color(1.0, 0.78, 0.14))
				else:
					var tc := Color(0.76, 0.96, 0.72) if is_ru else Color(0.92, 0.94, 0.90)
					for tk in range(12):
						var a := float(tk) / 12.0 * TAU
						_draw_line(img, cx + int(cos(a) * (rad - 9)), cy + int(sin(a) * (rad - 9)), cx + int(cos(a) * (rad - 2)), cy + int(sin(a) * (rad - 2)), tc)
					var na := -1.2 + float(di) * 0.72
					_draw_line(img, cx, cy, cx + int(cos(na) * (rad - 10)), cy + int(sin(na) * (rad - 10)), Color(1.0, 0.44, 0.18) if di in [3, 7] else tc)
					_draw_circle(img, cx, cy, 4, Color(0.45, 0.48, 0.50), true)
		"side_console":
			img = Image.create(256, 512, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.07, 0.08, 0.09))
			for py in range(10, 490, 78):
				_fill_rect(img, 12, py, 232, 68, Color(0.11, 0.125, 0.14))
				_stroke_rect(img, 12, py, 232, 68, Color(0.32, 0.36, 0.40), 2)
				# Subtle green/amber backlit panel legend lines
				_fill_rect(img, 24, py + 8, 92, 4, Color(0.24, 0.76, 0.46))
				# Rows of silver toggle switches & rotary knobs
				for sx in range(28, 224, 28):
					_draw_circle(img, sx, py + 32, 6, Color(0.04, 0.045, 0.05), true)
					_draw_circle(img, sx, py + 32, 3, Color(0.68, 0.72, 0.76), true)
					_fill_rect(img, sx - 2, py + 48, 12, 8, Color(0.22, 0.25, 0.28))
			# Hazard yellow-black stripe trim along inner sill
			for hy in range(0, 512, 24):
				_fill_rect(img, 0, hy, 8, 12, Color(0.88, 0.66, 0.08))
				_fill_rect(img, 0, hy + 12, 8, 12, Color(0.06, 0.06, 0.06))
		"avionics_bay":
			# Detailed forward under-windscreen & aft turtledeck avionics bay deck (cooling fins, rivets, wire looms, placards)
			img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.09, 0.10, 0.115))
			# Structural cross-ribs & riveted metallic sub-plates
			for ry in [24, 88, 152, 216]:
				_fill_rect(img, 0, ry, 256, 7, Color(0.18, 0.20, 0.22))
				for rx in range(8, 252, 16):
					_fill_rect(img, rx, ry + 2, 3, 3, Color(0.42, 0.45, 0.49))
			# Black LRU avionics boxes with silver heatsink fins
			for bx in [18, 140]:
				_fill_rect(img, bx, 38, 98, 42, Color(0.055, 0.06, 0.07))
				_stroke_rect(img, bx, 38, 98, 42, Color(0.28, 0.31, 0.34), 2)
				for fx in range(bx + 8, bx + 90, 8):
					_fill_rect(img, fx, 44, 3, 30, Color(0.46, 0.50, 0.54))
			# High-contrast military cable looms (yellow-orange, slate-blue, braided grey)
			_fill_rect(img, 8, 104, 240, 6, Color(0.16, 0.16, 0.17))
			_fill_rect(img, 8, 112, 240, 4, Color(0.84, 0.44, 0.10))
			_fill_rect(img, 8, 118, 240, 4, Color(0.22, 0.44, 0.64))
			for cz in range(20, 240, 28):
				_fill_rect(img, cz, 102, 4, 22, Color(0.70, 0.72, 0.74))
			# Defog louver vent slots & white stencil maintenance placards
			_fill_rect(img, 24, 166, 112, 36, Color(0.04, 0.045, 0.05))
			for ly in range(170, 200, 6):
				_fill_rect(img, 28, ly, 104, 3, Color(0.24, 0.27, 0.30))
			_fill_rect(img, 152, 168, 76, 18, Color(0.82, 0.80, 0.72))
			_fill_rect(img, 156, 172, 52, 3, Color(0.12, 0.12, 0.12))
			_fill_rect(img, 156, 178, 64, 3, Color(0.76, 0.16, 0.12))
			# Subtle yellow-black safety band near aft bulkhead seam
			for hx in range(0, 256, 20):
				_fill_rect(img, hx, 232, 10, 12, Color(0.88, 0.66, 0.08))
				_fill_rect(img, hx + 10, 232, 10, 12, Color(0.06, 0.06, 0.06))
		"hazard_stripe":
			img = Image.create(128, 64, false, Image.FORMAT_RGBA8)
			for y in range(64):
				for x in range(128):
					var is_y := (((x + y) / 14) % 2) == 0
					img.set_pixel(x, y, Color(0.95, 0.74, 0.06) if is_y else Color(0.06, 0.06, 0.065))
		"hud_reticle_g", "hud_reticle_a":
			img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
			var is_amb := (kind == "hud_reticle_a")
			var bg := Color(0.95, 0.68, 0.14, 0.045) if is_amb else Color(0.10, 0.90, 0.54, 0.055)
			var fg := Color(1.0, 0.76, 0.20, 0.95) if is_amb else Color(0.22, 1.0, 0.58, 0.95)
			img.fill(bg)
			_stroke_rect(img, 3, 3, 250, 250, Color(fg.r, fg.g, fg.b, 0.55), 3)
			# Center gunsight piper ring + cross ticks + velocity vector
			_draw_circle(img, 128, 128, 42, fg, false)
			_draw_circle(img, 128, 128, 41, fg, false)
			_draw_circle(img, 128, 128, 5, fg, true)
			_fill_rect(img, 58, 126, 24, 4, fg)
			_fill_rect(img, 174, 126, 24, 4, fg)
			_fill_rect(img, 126, 58, 4, 24, fg)
			# Pitch ladder bars + heading tape at top
			for py in [72, 98, 158, 184]:
				_fill_rect(img, 76, py, 24, 3, fg)
				_fill_rect(img, 156, py, 24, 3, fg)
			_fill_rect(img, 42, 26, 172, 3, fg)
			for tx in range(48, 212, 24):
				_fill_rect(img, tx, 20, 3, 9, fg)
			# Left SPD & right ALT vertical tapes
			_fill_rect(img, 24, 52, 3, 152, fg)
			_fill_rect(img, 229, 52, 3, 152, fg)
			for ty in range(60, 202, 22):
				_fill_rect(img, 24, ty, 10, 3, fg)
				_fill_rect(img, 222, ty, 10, 3, fg)
		_:
			img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.1, 0.1, 0.1))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[kind] = tex
	return tex


static func _make_double_sided(m: Mesh) -> void:
	if m == null:
		return
	for si in range(m.get_surface_count()):
		var sm := m.surface_get_material(si)
		if sm is StandardMaterial3D:
			(sm as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


# ---------- Real 1:1 3D Fighter Pilot + Ejection Seat (External, Hangar & Ejection!) ----------
static func build_pilot_and_seat(faction: String = "RU", ac_id: String = "") -> Dictionary:
	var root := Node3D.new()
	root.name = "RealPilotAndSeat"
	var is_ru := (faction == "RU")
	var is_5g_us := (ac_id in ["f22", "f35"])
	var is_classic_ru := (ac_id in ["mig21", "mig29smt"])

	var seat := Node3D.new(); seat.name = "EjectionSeat"
	root.add_child(seat)
	var seat_mesh := _load_res("seat_k36" if is_ru else "seat_aces2")
	if seat_mesh != null:
		_make_double_sided(seat_mesh)
		var smi := MeshInstance3D.new()
		smi.name = "SeatMesh"
		smi.mesh = seat_mesh
		smi.position = Vector3(0.0, 0.0, 0.14)
		smi.scale = Vector3(0.96, 0.96, 0.96)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seat.add_child(smi)

	# Under-seat twin ejection rocket plume cones (hidden until K eject!)
	var rockets := Node3D.new(); rockets.name = "SeatRockets"; rockets.visible = false
	var m_flame := _solid_mat("eject_flame", Color(1.0, 0.85, 0.42), 0.0, 0.5, Color(1.0, 0.54, 0.12), 10.0)
	var rcone := CylinderMesh.new(); rcone.top_radius = 0.05; rcone.bottom_radius = 0.14; rcone.height = 1.65; rcone.radial_segments = 10
	for rx in [-0.14, 0.14]:
		var rm := MeshInstance3D.new(); rm.mesh = rcone; rm.material_override = m_flame
		rm.position = Vector3(rx, -0.82, 0.14)
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rockets.add_child(rm)
	seat.add_child(rockets)

	var pilot := Node3D.new(); pilot.name = "FighterPilot3D"
	root.add_child(pilot)
	var p_key := "pilot_ru_mig" if is_classic_ru else ("pilot_ru" if is_ru else ("pilot_us5" if is_5g_us else "pilot_us"))
	var p_mesh := _load_res(p_key)
	if p_mesh == null:
		p_mesh = _load_res("pilot_ru" if is_ru else "pilot_us")
	if p_mesh != null:
		_make_double_sided(p_mesh)
		var pmi := MeshInstance3D.new()
		pmi.name = "PilotMesh"
		pmi.mesh = p_mesh
		pmi.position = Vector3(0.0, 0.06, -0.02)
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pilot.add_child(pmi)

	return {"root": root, "seat": seat, "pilot": pilot, "rockets": rockets}


# ---------- Helpers for Sculpted 3D Cockpit Details ----------
static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, rot_deg: Vector3, mat: Material, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_mfd(parent: Node3D, w: float, h: float, pos: Vector3, rot_deg: Vector3, tex_kind: String, bezel_mat: Material, emit_str: float = 1.35) -> MeshInstance3D:
	var grp := Node3D.new(); grp.position = pos; grp.rotation_degrees = rot_deg
	parent.add_child(grp)
	_add_box(grp, Vector3(w + 0.044, h + 0.044, 0.032), Vector3(0, 0, -0.016), Vector3.ZERO, bezel_mat)
	# Crisp corner OSB pushbuttons around bezel
	var btn_m := _solid_mat("mfd_osb", Color(0.24, 0.27, 0.30), 0.45, 0.45)
	for bi in range(4):
		var bx := lerpf(-w * 0.38, w * 0.38, float(bi) / 3.0)
		_add_box(grp, Vector3(0.018, 0.011, 0.012), Vector3(bx, h * 0.5 + 0.012, 0.004), Vector3.ZERO, btn_m)
		_add_box(grp, Vector3(0.018, 0.011, 0.012), Vector3(bx, -h * 0.5 - 0.012, 0.004), Vector3.ZERO, btn_m)
	var scr := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(w, h)
	scr.mesh = pm
	scr.material_override = _screen_mat("scr_" + tex_kind, _get_avionics_tex(tex_kind), emit_str)
	scr.rotation_degrees.x = 90.0
	scr.position = Vector3(0, 0, 0.002)
	scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grp.add_child(scr)
	return scr


static func _build_canopy_arch(R: float, r: float, sx: float, sy: float, z_pos: float, y_off: float, mat: Material, a_start: float = -0.18, a_end: float = PI + 0.18) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_segs := 24; var t_segs := 10
	for i in range(a_segs):
		var a0 := lerpf(a_start, a_end, float(i) / a_segs)
		var a1 := lerpf(a_start, a_end, float(i + 1) / a_segs)
		for k in range(t_segs):
			var b0 := float(k) / t_segs * TAU; var b1 := float(k + 1) / t_segs * TAU
			var pts := []
			for pair in [[a0, b0], [a1, b0], [a1, b1], [a0, b1]]:
				var ca := cos(pair[0]); var sa := sin(pair[0])
				var cb := cos(pair[1]); var sb := sin(pair[1])
				var rad := R + r * cb
				pts.append(Vector3(ca * rad * sx, sa * rad * sy + y_off, r * sb + z_pos))
			st.add_vertex(pts[0]); st.add_vertex(pts[1]); st.add_vertex(pts[2])
			st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[3])
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _add_mirror(parent: Node3D, pos: Vector3, rot_deg: Vector3, frame_mat: Material) -> void:
	var mir_mat := _solid_mat("cp_mirror", Color(0.68, 0.78, 0.86), 0.96, 0.05)
	_add_box(parent, Vector3(0.15, 0.072, 0.022), pos, rot_deg, frame_mat)
	_add_box(parent, Vector3(0.132, 0.056, 0.006), pos + Vector3(0.0, 0.0, 0.012), rot_deg, mir_mat)


static func _build_canopy_glass_dome(tint: Color) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10; var segs := 20
	for iz in range(rings):
		var tz0 := float(iz) / rings; var tz1 := float(iz + 1) / rings
		var z0 := lerpf(-1.68, 1.05, tz0); var z1 := lerpf(-1.68, 1.05, tz1)
		var r0 := sin(clampf(tz0 * 0.88 + 0.10, 0.08, 0.98) * PI) * 0.96
		var r1 := sin(clampf(tz1 * 0.88 + 0.10, 0.08, 0.98) * PI) * 0.96
		for ia in range(segs):
			var a0 := lerpf(-0.18, PI + 0.18, float(ia) / segs)
			var a1 := lerpf(-0.18, PI + 0.18, float(ia + 1) / segs)
			var p00 := Vector3(cos(a0) * r0 * 1.02, sin(a0) * r0 * 0.82 - 0.14, z0)
			var p10 := Vector3(cos(a1) * r0 * 1.02, sin(a1) * r0 * 0.82 - 0.14, z0)
			var p01 := Vector3(cos(a0) * r1 * 1.02, sin(a0) * r1 * 0.82 - 0.14, z1)
			var p11 := Vector3(cos(a1) * r1 * 1.02, sin(a1) * r1 * 0.82 - 0.14, z1)
			st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p10)
			st.add_vertex(p10); st.add_vertex(p01); st.add_vertex(p11)
	st.generate_normals()
	var gm := StandardMaterial3D.new()
	gm.albedo_color = tint
	gm.roughness = 0.04
	gm.metallic = 0.18
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------- Build Complete Unique 1:1 Cockpit for ANY of the 12 Aircraft ----------
static func build_cockpit_interior(spec: Dictionary, rig: Dictionary, nose_col: Color = Color(0.55, 0.52, 0.44)) -> Dictionary:
	var id := String(spec.get("id", "su35"))
	var fac := String(spec.get("faction", "RU"))
	var is_ru := (fac == "RU")

	var cp := Node3D.new()
	cp.name = "Cockpit1to1_" + id
	cp.visible = false
	var sh: Dictionary = rig.get("shader", {})
	var cz0: float = float(sh.get("canopy_z0", -6.2)) * 1.5
	var cz1: float = float(sh.get("canopy_z1", -2.0)) * 1.5
	var cy: float = float(sh.get("canopy_y", 0.35)) * 1.5 + 1.08
	cp.position = Vector3(0.0, cy, lerpf(cz0, cz1, 0.46))

	# Per-aircraft authentic interior paint palette
	var is_turq := id in ["mig21", "mig29smt", "su27sm"]
	var is_dark_turq := (id == "su25")
	var is_stealth := id in ["f22", "f35"]
	var is_bubble := id in ["f16c", "f22", "f35"]
	var is_sidestick := id in ["f16c", "f22", "f35"]
	var is_armored_flat := id in ["a10c", "su25", "f14d", "mig21"]

	var p_col := Color(0.16, 0.40, 0.43) if is_turq else (
		Color(0.13, 0.28, 0.31) if is_dark_turq else (
		Color(0.09, 0.10, 0.12) if is_stealth else (
		Color(0.13, 0.17, 0.21) if is_ru else Color(0.16, 0.18, 0.20))))
	var m_panel := _solid_mat("cp_pan_" + id, p_col, 0.22, 0.66)
	var m_glare := _solid_mat("cp_glare", Color(0.065, 0.072, 0.082), 0.10, 0.88)
	var m_frame := _solid_mat("cp_frame_" + id, p_col.darkened(0.42), 0.36, 0.48)
	var m_bezel := _solid_mat("cp_bezel", Color(0.045, 0.052, 0.060), 0.32, 0.50)
	var m_metal := _solid_mat("cp_metal", Color(0.56, 0.60, 0.64), 0.82, 0.28)
	var m_hazard := _solid_mat("cp_hazard", Color(0.92, 0.68, 0.08), 0.15, 0.42)
	var m_red := _solid_mat("cp_red", Color(0.82, 0.14, 0.10), 0.20, 0.38)
	var m_console := _screen_mat("cp_side_con", _get_avionics_tex("side_console"), 0.24)
	var m_hud_glass := StandardMaterial3D.new()
	m_hud_glass.albedo_color = Color(0.95, 0.72, 0.20, 0.14) if id in ["mig21", "su25"] else Color(0.18, 0.96, 0.58, 0.13)
	m_hud_glass.emission_enabled = true
	m_hud_glass.emission = Color(0.95, 0.65, 0.14) if id in ["mig21", "su25"] else Color(0.14, 0.92, 0.52)
	m_hud_glass.emission_energy_multiplier = 0.55
	m_hud_glass.roughness = 0.04; m_hud_glass.metallic = 0.12
	m_hud_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_hud_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m_hud_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 1. REAL 1:1 FlightGear GPL 3D Cockpit Shell (calibrated per aircraft so ZERO shell clips lap or glowing displays!)
	var cp_alias := id
	if id in ["su30sm", "su34"]: cp_alias = "su35"
	elif id == "su27_ua": cp_alias = "su27sm"
	elif id == "mig29_ua": cp_alias = "mig29smt"
	elif id in ["su24m", "su24m_ua", "mig31bm", "yak130"]: cp_alias = "su25"
	elif id == "gripen": cp_alias = "mirage2000"
	var cp_res_name := "cp_" + cp_alias
	var cp_mesh := _load_res(cp_res_name)
	var shell_xforms := {
		"su57":     [Vector3(0.0, -0.94, -0.44), Vector3(0.92, 0.68, 0.86)],
		"su35":     [Vector3(0.0, -0.72, -0.26), Vector3(0.94, 0.74, 0.88)],
		"su30sm":   [Vector3(0.0, -0.72, -0.26), Vector3(0.94, 0.74, 0.88)],
		"su34":     [Vector3(0.0, -0.76, -0.30), Vector3(0.98, 0.72, 0.88)],
		"su27sm":   [Vector3(0.0, -0.72, -0.26), Vector3(0.94, 0.74, 0.88)],
		"su27_ua":  [Vector3(0.0, -0.72, -0.26), Vector3(0.94, 0.74, 0.88)],
		"su24m":    [Vector3(0.0, -1.08, -0.52), Vector3(0.96, 0.64, 0.84)],
		"su24m_ua": [Vector3(0.0, -1.08, -0.52), Vector3(0.96, 0.64, 0.84)],
		"mig31bm":  [Vector3(0.0, -1.04, -0.50), Vector3(0.96, 0.66, 0.84)],
		"mig29smt": [Vector3(0.0, -1.04, -0.52), Vector3(0.96, 0.66, 0.84)],
		"mig29_ua": [Vector3(0.0, -1.04, -0.52), Vector3(0.96, 0.66, 0.84)],
		"mig21":    [Vector3(0.0, -0.88, -0.38), Vector3(0.94, 0.68, 0.86)],
		"su25":     [Vector3(0.0, -1.12, -0.56), Vector3(0.94, 0.64, 0.84)],
		"yak130":   [Vector3(0.0, -1.06, -0.52), Vector3(0.92, 0.64, 0.84)],
		"f22":      [Vector3(0.0, -1.18, -0.60), Vector3(0.94, 0.64, 0.84)],
		"f35":      [Vector3(0.0, -0.72, -0.26), Vector3(0.94, 0.74, 0.88)],
		"f15ex":    [Vector3(0.0, -0.94, -0.44), Vector3(0.94, 0.70, 0.86)],
		"f16c":     [Vector3(0.0, -1.24, -0.64), Vector3(0.84, 0.62, 0.82)],
		"f14d":     [Vector3(0.0, -0.88, -0.38), Vector3(0.94, 0.70, 0.86)],
		"a10c":     [Vector3(0.0, -0.84, -0.38), Vector3(0.94, 0.70, 0.86)],
		"mirage2000": [Vector3(0.0, -1.10, -0.52), Vector3(0.88, 0.64, 0.84)],
		"gripen":   [Vector3(0.0, -1.08, -0.50), Vector3(0.88, 0.64, 0.84)],
	}
	if cp_mesh != null and shell_xforms.has(id):
		var sx_arr: Array = shell_xforms[id]
		var shell := MeshInstance3D.new()
		shell.name = "RealCockpitShell"
		shell.mesh = cp_mesh
		shell.position = sx_arr[0]
		shell.scale = sx_arr[1]
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(shell)

	# 2. Solid Watertight Tub Floor + Forward Footwell Firewall + Rear Seat Bulkhead + Main Instrument Backing Board!
	# Extended past all corners so ZERO daylight/desert ground slits ever appear looking left, right, down, or behind!
	_add_box(cp, Vector3(1.94, 0.10, 3.05), Vector3(0.0, -1.04, -0.38), Vector3.ZERO, m_glare)
	_add_box(cp, Vector3(1.92, 0.94, 0.10), Vector3(0.0, -0.64, -1.72), Vector3(10.0, 0.0, 0.0), m_glare)
	_add_box(cp, Vector3(1.92, 0.96, 0.10), Vector3(0.0, -0.60,  0.94), Vector3(-6.0, 0.0, 0.0), m_panel)
	# Rear horizontal avionics deck behind pilot seat bridging flush to rear bulkhead & canopy sill + lower skirt!
	_add_box(cp, Vector3(1.88, 0.08, 0.72), Vector3(0.0, -0.26,  0.66), Vector3.ZERO, m_glare)
	_add_box(cp, Vector3(1.88, 0.76, 0.10), Vector3(0.0, -0.64,  0.34), Vector3.ZERO, m_panel)
	# Full-width instrument backing firewall + forward upper deck sealing nose-to-glare corners!
	_add_box(cp, Vector3(1.82, 0.74, 0.08), Vector3(0.0, -0.64, -1.28), Vector3(-16.0, 0.0, 0.0), m_panel)
	_add_box(cp, Vector3(1.80, 0.08, 0.74), Vector3(0.0, -0.365, -1.52), Vector3(6.0, 0.0, 0.0), m_glare)
	# Lower center pedestal / knee skirt
	_add_box(cp, Vector3(0.36, 0.28, 0.14), Vector3(0.0, -0.86, -1.16), Vector3(-20.0, 0.0, 0.0), m_bezel)
	# Sleek thin curved leather/carbon anti-glare shield sitting STRICTLY ABOVE the instruments (never occludes MFDs!)
	var gs_mi := _add_cyl(cp, 0.78, 0.84, 0.44, Vector3(0.0, -0.335, -1.40), Vector3(90.0, 0.0, 0.0), m_glare, 24)
	gs_mi.scale = Vector3(1.06, 1.0, 0.068)
	# Side curved glare cheeks tapering smoothly into canopy sills (widened to seal left/right dashboard corners!)
	for sx in [-1.0, 1.0]:
		_add_box(cp, Vector3(0.36, 0.06, 0.58), Vector3(sx * 0.69, -0.33, -1.30), Vector3(4.0, sx * -16.0, sx * -16.0), m_glare)

	# 3. Left & Right Recessed Side Avionics Switch Consoles + Watertight Full-Length Hull Side Walls + Canopy Sills
	for sx in [-1.0, 1.0]:
		# Solid full-length hull side wall spanning ALL the way from front firewall (-1.75) to rear bulkhead (+0.98)!
		_add_box(cp, Vector3(0.12, 0.86, 2.78), Vector3(sx * 0.85, -0.64, -0.38), Vector3(0.0, 0.0, sx * -4.0), m_panel)
		# Upper horizontal sill seal shelf bridging side wall cleanly into the canopy rail (closes 9 cm sill gap!)
		_add_box(cp, Vector3(0.22, 0.06, 2.74), Vector3(sx * 0.82, -0.285, -0.38), Vector3.ZERO, m_frame)
		# Solid lower console pedestal skirt closing space under side consoles to floor pan!
		_add_box(cp, Vector3(0.36, 0.42, 2.50), Vector3(sx * 0.68, -0.84, -0.38), Vector3.ZERO, m_glare)
		# Sloped backlit avionics switch panel
		_add_box(cp, Vector3(0.32, 0.05, 1.72), Vector3(sx * 0.62, -0.64, -0.44), Vector3(0.0, 0.0, sx * 16.0), m_bezel)
		var sc_pl := MeshInstance3D.new()
		var spm := PlaneMesh.new(); spm.size = Vector2(0.28, 1.62)
		sc_pl.mesh = spm; sc_pl.material_override = m_console
		sc_pl.position = Vector3(sx * 0.61, -0.612, -0.44)
		sc_pl.rotation_degrees = Vector3(0.0, 0.0, sx * 16.0)
		sc_pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(sc_pl)
		# Machined upper canopy sill rail + front slanted sill into glare shield
		_add_cyl(cp, 0.036, 0.040, 2.18, Vector3(sx * 0.86, -0.26, -0.08), Vector3(90.0, 0.0, 0.0), m_frame, 12)
		var p_a := Vector3(sx * 0.86, -0.26, -1.10)
		var p_b := Vector3(sx * 0.72, -0.41, -1.68)
		var fsl := _add_cyl(cp, 0.028, 0.034, p_a.distance_to(p_b), (p_a + p_b) * 0.5, Vector3.ZERO, m_frame, 10)
		fsl.look_at_from_position(fsl.position, p_b, Vector3.UP)
		fsl.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# Yellow-black canopy lock lever (left sill) & emergency gear lever (right console)
	_add_box(cp, Vector3(0.03, 0.04, 0.16), Vector3(-0.79, -0.28, -0.66), Vector3(14.0, 0.0, 0.0), m_hazard)
	_add_box(cp, Vector3(0.03, 0.05, 0.12), Vector3(0.76, -0.34, -0.82), Vector3(-18.0, 0.0, 0.0), m_red)

	# 4. UNIQUE 1:1 PER-AIRCRAFT MAIN INSTRUMENT PANEL SUITE (unobstructed, angled straight toward pilot eye!)
	var p_z := -1.16
	var p_rot := Vector3(-16.0, 0.0, 0.0)
	match id:
		"f35":
			# Single massive 20x8" F-35 Panoramic Cockpit Display (PCD)
			_add_mfd(cp, 1.06, 0.36, Vector3(0.0, -0.58, p_z), p_rot, "mfd_pcd", m_bezel, 1.48)
		"f15ex":
			# Huge 10x19" Wide-Area LAD panoramic display + classic Eagle UFC keypad above
			_add_mfd(cp, 0.98, 0.35, Vector3(0.0, -0.60, p_z), p_rot, "mfd_pcd", m_bezel, 1.42)
			_add_box(cp, Vector3(0.28, 0.11, 0.09), Vector3(0.0, -0.36, p_z - 0.04), Vector3(-10.0, 0.0, 0.0), m_bezel)
		"f22":
			# 4-screen Raptor AMLCD suite (large center TSD + side MFDs + up-front ICP)
			_add_mfd(cp, 0.34, 0.31, Vector3(0.0, -0.60, p_z + 0.02), p_rot, "mfd_adi", m_bezel, 1.40)
			_add_mfd(cp, 0.27, 0.25, Vector3(-0.37, -0.58, p_z + 0.04), Vector3(-16.0, 12.0, 0.0), "mfd_radar", m_bezel, 1.40)
			_add_mfd(cp, 0.27, 0.25, Vector3( 0.37, -0.58, p_z + 0.04), Vector3(-16.0, -12.0, 0.0), "mfd_ew", m_bezel, 1.40)
			_add_box(cp, Vector3(0.30, 0.09, 0.08), Vector3(0.0, -0.38, p_z - 0.02), p_rot, m_bezel)
		"su57":
			# Twin huge 15" MFI panoramic glass displays + central backup indicator
			_add_mfd(cp, 0.44, 0.31, Vector3(-0.27, -0.58, p_z + 0.02), Vector3(-16.0, 6.0, 0.0), "mfd_radar", m_bezel, 1.44)
			_add_mfd(cp, 0.44, 0.31, Vector3( 0.27, -0.58, p_z + 0.02), Vector3(-16.0, -6.0, 0.0), "mfd_adi", m_bezel, 1.44)
			_add_mfd(cp, 0.20, 0.16, Vector3(0.0, -0.78, p_z + 0.09), Vector3(-22.0, 0.0, 0.0), "mfd_ew", m_bezel, 1.30)
		"su35", "su30sm", "su34", "yak130":
			# Twin huge 15" MFI-35 screens + lower center EW/backup strip
			_add_mfd(cp, 0.42, 0.30, Vector3(-0.25, -0.57, p_z + 0.02), Vector3(-15.0, 4.0, 0.0), "mfd_adi", m_bezel, 1.42)
			_add_mfd(cp, 0.42, 0.30, Vector3( 0.25, -0.57, p_z + 0.02), Vector3(-15.0, -4.0, 0.0), "mfd_radar", m_bezel, 1.42)
			_add_mfd(cp, 0.22, 0.14, Vector3(0.0, -0.76, p_z + 0.08), Vector3(-20.0, 0.0, 0.0), "mfd_ew", m_bezel, 1.28)
		"f16c":
			# Twin color MFDs + iconic center pedestal + up-front ICP keypad & amber DED!
			_add_mfd(cp, 0.27, 0.27, Vector3(-0.32, -0.60, p_z + 0.04), Vector3(-15.0, 8.0, 0.0), "mfd_radar", m_bezel, 1.42)
			_add_mfd(cp, 0.27, 0.27, Vector3( 0.32, -0.60, p_z + 0.04), Vector3(-15.0, -8.0, 0.0), "mfd_ew", m_bezel, 1.42)
			_add_mfd(cp, 0.22, 0.22, Vector3(0.0, -0.64, p_z + 0.03), p_rot, "mfd_adi", m_bezel, 1.32)
			_add_box(cp, Vector3(0.20, 0.13, 0.12), Vector3(0.0, -0.39, p_z + 0.04), Vector3(-8.0, 0.0, 0.0), m_bezel)
			_add_box(cp, Vector3(0.14, 0.045, 0.01), Vector3(0.23, -0.37, p_z + 0.05), Vector3(-10.0, -14.0, 0.0), _solid_mat("f16_ded", Color(0.95, 0.64, 0.12), 0.0, 0.3, Color(1.0, 0.68, 0.14), 2.0))
		"a10c":
			# Twin color MFCDs flanking classic central analog steam-gauge cluster!
			_add_mfd(cp, 0.27, 0.27, Vector3(-0.42, -0.58, p_z + 0.04), Vector3(-14.0, 10.0, 0.0), "mfd_radar", m_bezel, 1.38)
			_add_mfd(cp, 0.44, 0.27, Vector3(0.0, -0.58, p_z + 0.02), p_rot, "analog_us", m_bezel, 0.55)
			_add_mfd(cp, 0.27, 0.27, Vector3( 0.42, -0.58, p_z + 0.04), Vector3(-14.0, -10.0, 0.0), "mfd_ew", m_bezel, 1.38)
		"mirage2000", "gripen":
			# Authentic Mirage 2000-5F / JAS 39C Gripen triple wide glass MFDs!
			_add_mfd(cp, 0.28, 0.25, Vector3(-0.34, -0.58, p_z + 0.04), Vector3(-14.0, 8.0, 0.0), "mfd_adi", m_bezel, 1.46)
			_add_mfd(cp, 0.30, 0.27, Vector3( 0.00, -0.56, p_z + 0.02), p_rot, "mfd_radar", m_bezel, 1.50)
			_add_mfd(cp, 0.28, 0.25, Vector3( 0.34, -0.58, p_z + 0.04), Vector3(-14.0, -8.0, 0.0), "mfd_ew", m_bezel, 1.46)
		"f14d":
			# Tomcat center VDI CRT + lower HSD scope + flanking analog steam dials + wing-sweep lever!
			_add_mfd(cp, 0.28, 0.22, Vector3(0.0, -0.49, p_z + 0.02), Vector3(-12.0, 0.0, 0.0), "mfd_adi", m_bezel, 1.32)
			_add_mfd(cp, 0.24, 0.22, Vector3(0.0, -0.74, p_z + 0.08), Vector3(-20.0, 0.0, 0.0), "mfd_radar", m_bezel, 1.28)
			_add_mfd(cp, 0.32, 0.26, Vector3(-0.37, -0.60, p_z + 0.04), Vector3(-14.0, 8.0, 0.0), "analog_us", m_bezel, 0.52)
			_add_mfd(cp, 0.32, 0.26, Vector3( 0.37, -0.60, p_z + 0.04), Vector3(-14.0, -8.0, 0.0), "analog_us", m_bezel, 0.52)
			# Twin yellow-black GRU-7A overhead ejection pull handles!
			for lx in [-0.075, 0.075]:
				_add_cyl(cp, 0.014, 0.014, 0.14, Vector3(lx, 0.56, -0.94), Vector3(0.0, 0.0, 90.0), m_hazard, 10)
		"su27sm", "su27_ua", "mig31bm", "su24m", "su24m_ua":
			# Iconic Soviet emerald-turquoise steam gauges + right CRT IPV radar!
			_add_mfd(cp, 0.56, 0.30, Vector3(-0.14, -0.58, p_z + 0.02), p_rot, "analog_ru", m_panel, 0.58)
			_add_mfd(cp, 0.27, 0.27, Vector3( 0.34, -0.57, p_z + 0.04), Vector3(-14.0, -10.0, 0.0), "mfd_radar", m_bezel, 1.34)
		"mig29smt":
			# Turquoise panel + dual upgraded SMT MFDs + central analog backup!
			_add_mfd(cp, 0.26, 0.26, Vector3(-0.36, -0.58, p_z + 0.04), Vector3(-15.0, 10.0, 0.0), "mfd_adi", m_bezel, 1.38)
			_add_mfd(cp, 0.36, 0.26, Vector3(0.0, -0.59, p_z + 0.02), p_rot, "analog_ru", m_panel, 0.56)
			_add_mfd(cp, 0.26, 0.26, Vector3( 0.36, -0.58, p_z + 0.04), Vector3(-15.0, -10.0, 0.0), "mfd_radar", m_bezel, 1.38)
		"su25":
			# Armored Frogfoot dark turquoise analog cluster + SM3 right MFD!
			_add_mfd(cp, 0.54, 0.30, Vector3(-0.14, -0.58, p_z + 0.02), p_rot, "analog_ru", m_panel, 0.54)
			_add_mfd(cp, 0.26, 0.25, Vector3( 0.34, -0.58, p_z + 0.04), Vector3(-14.0, -8.0, 0.0), "mfd_ew", m_bezel, 1.30)
		_: # mig21
			# Classic vivid turquoise Cold War all-analog MiG-21bis + recessed green RP-22 radar scope!
			_add_mfd(cp, 0.62, 0.34, Vector3(-0.12, -0.59, p_z + 0.02), p_rot, "analog_ru", m_panel, 0.62)
			_add_mfd(cp, 0.24, 0.24, Vector3(0.32, -0.54, p_z + 0.05), Vector3(-14.0, -10.0, 0.0), "mfd_radar", m_glare, 1.45)
			# Upper sun-visor hood over RP-22 CRT
			_add_box(cp, Vector3(0.28, 0.02, 0.14), Vector3(0.32, -0.405, p_z + 0.09), Vector3(-8.0, -10.0, 0.0), m_glare)

	# 5. Live Illuminated Master-Caution / AB / LOCK Annunciator Lamps on Glare Lip!
	var make_lamp := func(x: float, c_col: Color) -> StandardMaterial3D:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = c_col.darkened(0.65)
		lm.emission_enabled = true; lm.emission = c_col; lm.emission_energy_multiplier = 0.25
		lm.roughness = 0.22
		_add_box(cp, Vector3(0.072, 0.024, 0.018), Vector3(x, -0.318, p_z - 0.02), Vector3(-18.0, 0.0, 0.0), m_bezel)
		_add_box(cp, Vector3(0.060, 0.015, 0.008), Vector3(x, -0.318, p_z - 0.010), Vector3(-18.0, 0.0, 0.0), lm)
		return lm
	var lamp_warn: StandardMaterial3D = make_lamp.call(-0.38, Color(1.0, 0.22, 0.14))
	var lamp_lock: StandardMaterial3D = make_lamp.call(-0.28, Color(1.0, 0.46, 0.10))
	var lamp_ab: StandardMaterial3D = make_lamp.call(0.28, Color(0.98, 0.72, 0.16))

	# 6. Authentic Holographic HUD Combiner Glass (ZERO opaque black dome blocking pilot view!)
	var hud_m := _load_res("hud_su27")
	if hud_m != null and is_ru and id not in ["mig21", "su25"]:
		var hmi := MeshInstance3D.new(); hmi.mesh = hud_m
		hmi.position = Vector3(0.0, -0.36, -1.36)
		hmi.scale = Vector3(0.72, 0.68, 0.72)
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(hmi)
	else:
		# Sleek machined WAR / F-16 / F-22 / F-15EX / reflector HUD collimator base housing
		var bw := 0.28 if id in ["mig21", "su25"] else 0.38
		_add_box(cp, Vector3(bw, 0.075, 0.24), Vector3(0.0, -0.305, -1.36), Vector3(0.0, 0.0, 0.0), m_bezel)
		_add_box(cp, Vector3(bw + 0.04, 0.022, 0.18), Vector3(0.0, -0.275, -1.34), Vector3(0.0, 0.0, 0.0), m_frame)
		if id == "f16c" or id == "f22" or id == "f15ex":
			# Curved wide-angle WAR top frame halo bar above clear glass
			for sx in [-1.0, 1.0]:
				_add_box(cp, Vector3(0.016, 0.26, 0.024), Vector3(sx * 0.20, -0.14, -1.33), Vector3(-24.0, 0.0, sx * -4.0), m_frame)
	# Glowing green/amber collimator projection lens ring + crystal-clear dual combiner glass plates
	var lens_col := Color(0.95, 0.68, 0.18) if id in ["mig21", "su25"] else Color(0.16, 0.94, 0.56)
	var lens_m := _solid_mat("hud_lens_" + ("a" if id in ["mig21", "su25"] else "g"), lens_col.darkened(0.55), 0.25, 0.05, lens_col, 1.35)
	_add_cyl(cp, 0.085, 0.098, 0.026, Vector3(0.0, -0.268, -1.34), Vector3.ZERO, lens_m, 20)
	var hw := 0.22 if id in ["mig21", "su25"] else 0.38
	var hh := 0.18 if id in ["mig21", "su25"] else 0.27
	for ho in [Vector3(0.0, -0.11, -1.31), Vector3(0.0, -0.15, -1.40)]:
		var hg := MeshInstance3D.new()
		var hpm := PlaneMesh.new(); hpm.size = Vector2(hw, hh)
		hg.mesh = hpm; hg.material_override = m_hud_glass
		hg.rotation_degrees.x = 50.0; hg.position = ho
		hg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(hg)
	for sx in [-1.0, 1.0]:
		_add_cyl(cp, 0.010, 0.013, hh + 0.05, Vector3(sx * (hw * 0.51), -0.14, -1.34), Vector3(-38.0, 0.0, 0.0), m_bezel, 8)

	# 7. LIVE ANIMATED REAL 3D CONTROL STICK (Center РУС or Right Sidestick!)
	var stick_pivot := Node3D.new(); stick_pivot.name = "LiveStickPivot"
	stick_pivot.position = Vector3(0.50, -0.66, -0.66) if is_sidestick else Vector3(0.0, -0.96, -0.78)
	cp.add_child(stick_pivot)
	var stk_key := "stick_mig21" if id == "mig21" else ("stick_ru57" if id in ["su57", "su35"] else ("stick_ru" if is_ru else ("stick_a10" if id == "a10c" else "stick_f15")))
	var stk_m := _load_res(stk_key)
	if stk_m != null:
		var sm := MeshInstance3D.new(); sm.mesh = stk_m
		sm.scale = Vector3(0.74, 0.74, 0.74) if is_sidestick else Vector3(1.12, 1.12, 1.12)
		sm.position = Vector3(0.0, 0.0, 0.0)
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stick_pivot.add_child(sm)
	else:
		_add_cyl(stick_pivot, 0.022, 0.028, 0.44, Vector3(0.0, 0.22, 0.0), Vector3.ZERO, m_bezel)
		_add_box(stick_pivot, Vector3(0.05, 0.04, 0.06), Vector3(0.0, 0.42, -0.02), Vector3.ZERO, m_red)
	# Rubber pleated stick boot at floor/console mount
	_add_cyl(cp, 0.055, 0.095, 0.07, stick_pivot.position + Vector3(0.0, 0.02, 0.0), Vector3.ZERO, m_glare, 12)

	# 8. LIVE ANIMATED REAL 3D LEFT THROTTLE QUADRANT (Twin or Single РУД!)
	var thr_pivot := Node3D.new(); thr_pivot.name = "LiveThrottlePivot"
	thr_pivot.position = Vector3(-0.56, -0.62, -0.74)
	cp.add_child(thr_pivot)
	var thr_m := _load_res("thr_ru57" if is_ru else "thr_a10")
	if thr_m != null:
		var tm := MeshInstance3D.new(); tm.mesh = thr_m
		tm.position = Vector3(0.0, 0.04, 0.0)
		tm.scale = Vector3(1.08, 1.08, 1.08)
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thr_pivot.add_child(tm)
	else:
		_add_box(thr_pivot, Vector3(0.11, 0.05, 0.09), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, m_bezel)
	# Throttle rail slot housing
	_add_box(cp, Vector3(0.15, 0.06, 0.34), Vector3(-0.56, -0.61, -0.74), Vector3(0.0, 0.0, 12.0), m_bezel)

	# 9. LIVE ANIMATED RUDDER PEDALS (deep in footwell)
	var ped_l := Node3D.new(); ped_l.position = Vector3(-0.20, -0.92, -1.24); cp.add_child(ped_l)
	var ped_r := Node3D.new(); ped_r.position = Vector3( 0.20, -0.92, -1.24); cp.add_child(ped_r)
	for pn in [ped_l, ped_r]:
		_add_box(pn, Vector3(0.12, 0.18, 0.025), Vector3(0.0, 0.08, 0.0), Vector3(-18.0, 0.0, 0.0), m_metal)
		_add_cyl(pn, 0.014, 0.014, 0.22, Vector3(0.0, 0.02, -0.06), Vector3(70.0, 0.0, 0.0), m_bezel, 8)

	# 10. AUTHENTIC PER-AIRCRAFT CANOPY WINDOWS, ARCH BOWS, ARMORED WINDSCREEN & MIRRORS!
	if not is_bubble:
		# Main windscreen canopy bow arch
		var arch_r := 0.036 if is_armored_flat else 0.028
		cp.add_child(_build_canopy_arch(0.92, arch_r, 0.96, 0.86, -1.04, -0.14, m_frame))
		if is_armored_flat:
			# Authentic twin slanted flat bulletproof windscreen vertical pillars!
			for sx in [-1.0, 1.0]:
				var pa := Vector3(sx * 0.42, 0.56, -1.04)
				var pb := Vector3(sx * 0.48, -0.35, -1.62)
				var pil := _add_cyl(cp, 0.022, 0.028, pa.distance_to(pb), (pa + pb) * 0.5, Vector3.ZERO, m_frame, 8)
				pil.look_at_from_position(pil.position, pb, Vector3.UP)
				pil.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		if id == "mig21":
			# Classic thin upper armored glass top frame & periscope housing
			_add_box(cp, Vector3(0.32, 0.045, 0.10), Vector3(0.0, 0.58, -1.04), Vector3.ZERO, m_frame)
		# Triple rear-view mirrors on Flanker / Eagle / Tomcat / MiG-29 / Warthog!
		if id in ["su35", "su27sm", "mig29smt", "f15ex", "f14d", "a10c"]:
			_add_mirror(cp, Vector3(0.0, 0.57, -1.01), Vector3(14.0, 0.0, 0.0), m_bezel)
			_add_mirror(cp, Vector3(-0.46, 0.45, -1.01), Vector3(12.0, 24.0, -14.0), m_bezel)
			_add_mirror(cp, Vector3( 0.46, 0.45, -1.01), Vector3(12.0, -24.0, 14.0), m_bezel)
	else:
		# Sleek stealth / Viper frameless bubble canopy (rear hinge arch safely behind head at z=+0.58!)
		cp.add_child(_build_canopy_arch(0.96, 0.028, 0.96, 0.88, 0.58, -0.14, m_frame))
		if id == "f35":
			# Authentic subtle F-35 forward-hinged internal support bow
			cp.add_child(_build_canopy_arch(0.96, 0.022, 0.96, 0.88, -0.58, -0.10, m_frame, 0.25, PI - 0.25))
	# Rear canopy spine arch behind pilot headrest (visible during [C] freelook!)
	cp.add_child(_build_canopy_arch(0.94, 0.036, 0.95, 0.84, 0.88, -0.18, m_frame))

	# Subtle tinted crystal-clear canopy glass shell (golden stealth tint on F-22/F-35/Su-57/F-16!)
	var g_tint := Color(0.88, 0.72, 0.34, 0.055) if id in ["f22", "f35", "f16c"] else (
		Color(0.78, 0.72, 0.54, 0.045) if id == "su57" else Color(0.76, 0.88, 0.94, 0.035))
	cp.add_child(_build_canopy_glass_dome(g_tint))

	# 11. REAL 3D Ejection Seat behind pilot (visible when looking around/back with [C]!)
	var s_mesh := _load_res("seat_k36" if is_ru else "seat_aces2")
	if s_mesh != null:
		var smi := MeshInstance3D.new(); smi.mesh = s_mesh
		smi.position = Vector3(0.0, -1.02, 0.46)
		smi.scale = Vector3(1.12, 1.08, 1.12)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(smi)

	# 12. Subtle Seated Pilot Flight-Suit Thighs & Kneeboard (visible looking down!)
	var m_suit := _solid_mat("cp_suit_" + fac, Color(0.24, 0.30, 0.37) if is_ru else Color(0.29, 0.32, 0.23), 0.04, 0.86)
	var m_boot := _solid_mat("cp_boot", Color(0.11, 0.11, 0.12), 0.06, 0.72)
	for sx in [-1.0, 1.0]:
		_add_cyl(cp, 0.095, 0.115, 0.56, Vector3(sx * 0.21, -0.86, -0.52), Vector3(84.0, sx * -4.0, 0.0), m_suit, 12)
		_add_cyl(cp, 0.072, 0.088, 0.46, Vector3(sx * 0.21, -0.94, -0.94), Vector3(52.0, 0.0, 0.0), m_suit, 12)
		_add_box(cp, Vector3(0.10, 0.09, 0.22), Vector3(sx * 0.21, -0.95, -1.16), Vector3(-14.0, 0.0, 0.0), m_boot)
	# Tactical kneeboard map pad strapped to right thigh
	_add_box(cp, Vector3(0.14, 0.02, 0.19), Vector3(0.21, -0.755, -0.56), Vector3(6.0, 0.0, 0.0), _solid_mat("cp_knee", Color(0.86, 0.83, 0.74), 0.0, 0.90))

	# 13. Authentic Exterior Forward Nose Radome Cone + Russian IRST ОЛС Ball peeking past windscreen!
	var m_nose := _solid_mat("cp_nose_" + id, nose_col, 0.22, 0.56)
	var n_cone := _add_cyl(cp, 0.08, 0.82, 4.6, Vector3(0.0, -0.92, -3.95), Vector3(84.0, 0.0, 0.0), m_nose, 20)
	n_cone.scale = Vector3(1.12, 1.0, 0.56)
	if id in ["su35", "su27sm", "mig29smt", "su57"]:
		var ols_x := 0.26 if id in ["su35", "mig29smt", "su57"] else 0.0
		var ols_glass := _solid_mat("cp_ols_g", Color(0.08, 0.12, 0.14), 0.85, 0.08)
		_add_cyl(cp, 0.08, 0.11, 0.22, Vector3(ols_x, -0.44, -1.86), Vector3(70.0, 0.0, 0.0), m_nose, 14)
		var sp_mi := MeshInstance3D.new()
		var sph := SphereMesh.new(); sph.radius = 0.085; sph.height = 0.17; sph.radial_segments = 16; sph.rings = 10
		sp_mi.mesh = sph; sp_mi.material_override = ols_glass
		sp_mi.position = Vector3(ols_x, -0.37, -1.90)
		sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(sp_mi)

	return {
		"root": cp,
		"stick": stick_pivot,
		"throttle": thr_pivot,
		"ped_l": ped_l,
		"ped_r": ped_r,
		"lamp_warn": lamp_warn,
		"lamp_lock": lamp_lock,
		"lamp_ab": lamp_ab,
	}


static func animate_cockpit(refs: Dictionary, j: AircraftSpecs.Jet, is_locked: bool = false, incoming_msl: bool = false) -> void:
	if refs.is_empty():
		return
	var stk = refs.get("stick", null)
	if stk is Node3D and is_instance_valid(stk):
		# Authentic control stick tilt with pitch & roll (smaller deflection on force-sensing sidestick!)
		var is_side := String(j.spec.get("id", "")) in ["f16c", "f22", "f35"]
		var p_mul := 8.5 if is_side else 18.0
		var r_mul := 9.0 if is_side else 20.0
		(stk as Node3D).rotation_degrees = Vector3(clampf(j.ctrl_elv_anim, -1.2, 1.2) * p_mul, 0.0, -clampf(j.ctrl_ail_anim, -1.0, 1.0) * r_mul)
	var thr = refs.get("throttle", null)
	if thr is Node3D and is_instance_valid(thr):
		var tn := clampf(j.throttle / 1.18, 0.0, 1.0)
		(thr as Node3D).position.z = lerpf(-0.64, -0.84, tn)
		(thr as Node3D).rotation_degrees.x = lerpf(16.0, -24.0, tn)
	var pl = refs.get("ped_l", null)
	var pr = refs.get("ped_r", null)
	if pl is Node3D and pr is Node3D:
		var yd := clampf(j.ctrl_rud_anim, -1.0, 1.0) * 0.075
		(pl as Node3D).position.z = -1.24 - yd
		(pr as Node3D).position.z = -1.24 + yd
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.016)
	var lw: StandardMaterial3D = refs.get("lamp_warn", null)
	if lw != null:
		var warn_on := incoming_msl or (j.hp / maxf(1.0, j.max_hp) < 0.45) or j.stall_factor > 0.42 or j.fuel < 18.0
		lw.emission_energy_multiplier = (4.8 * pulse) if warn_on else 0.14
	var ll: StandardMaterial3D = refs.get("lamp_lock", null)
	if ll != null:
		ll.emission_energy_multiplier = 4.2 if is_locked else 0.12
	var la: StandardMaterial3D = refs.get("lamp_ab", null)
	if la != null:
		la.emission_energy_multiplier = 4.4 if j.afterburner else (1.1 if j.throttle > 0.85 else 0.12)


# ============================================================================
# FULL 1:1 EXTERNAL COCKPIT EQUIPMENT (VISIBLE FROM OUTSIDE THROUGH CANOPY!)
# - Does NOT touch canopy glass or hull cutout (strictly fits inside hws_rim & roof_ys)
# - Authentic per-aircraft interior paint, forward under-windscreen avionics bay,
#   sculpted glare shield with warning lamps, 1:1 MFD/analog suite, 3D collimator HUD
#   with glowing optical lens & holographic reticle, backlit side switch consoles with
#   3D toggle switches / canopy lock levers / latch hooks, real FlightGear stick &
#   throttle, tandem 2-crew cockpits for F-14D (pilot+RIO) & F-15EX (pilot+WSO),
#   and rich aft turtledeck bay (chrome canopy actuator, O2 bottles, orange FDR, looms!)
# ============================================================================
static var _u_box: BoxMesh = null
static var _u_cyl: CylinderMesh = null
static var _u_cyl8: CylinderMesh = null
static var _u_sph: SphereMesh = null
static var _u_plane: PlaneMesh = null


static func _ensure_unit_meshes() -> void:
	if _u_box != null:
		return
	_u_box = BoxMesh.new(); _u_box.size = Vector3.ONE
	_u_cyl = CylinderMesh.new(); _u_cyl.top_radius = 0.5; _u_cyl.bottom_radius = 0.5; _u_cyl.height = 1.0; _u_cyl.radial_segments = 14
	_u_cyl8 = CylinderMesh.new(); _u_cyl8.top_radius = 0.5; _u_cyl8.bottom_radius = 0.5; _u_cyl8.height = 1.0; _u_cyl8.radial_segments = 8
	_u_sph = SphereMesh.new(); _u_sph.radius = 0.5; _u_sph.height = 1.0; _u_sph.radial_segments = 12; _u_sph.rings = 8
	_u_plane = PlaneMesh.new(); _u_plane.size = Vector2.ONE


static func get_interior_palette_color(ac_id: String, faction: String) -> Color:
	if ac_id in ["mig21", "mig29smt", "mig29_ua", "su27sm", "su27_ua", "su24m", "su24m_ua", "mig31bm"]:
		return Color(0.14, 0.39, 0.42) # Iconic Soviet emerald-turquoise!
	if ac_id == "su25":
		return Color(0.11, 0.27, 0.30) # Armored Frogfoot dark turquoise
	if ac_id in ["f22", "f35"]:
		return Color(0.085, 0.095, 0.112) # 5th-gen stealth dark carbon-anthracite
	if ac_id in ["mirage2000", "gripen"]:
		return Color(0.15, 0.17, 0.20) # European dark slate glass cockpit interior
	if ac_id == "su34":
		return Color(0.13, 0.30, 0.34) # Su-34 armored titanium bath turquoise-slate
	if faction == "RU":
		return Color(0.12, 0.16, 0.21) # Modern VKS dark slate-blue (Su-35S / Su-30SM / Su-57 / Yak-130)
	return Color(0.21, 0.23, 0.25) # Authentic USAF/USN FS 36231 Dark Gull Gray


static func _ext_part(parent: Node3D, mesh: Mesh, sc: Vector3, pos: Vector3, rot_deg: Vector3, mat: Material, lod_dist: float = 155.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = sc
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = lod_dist
	parent.add_child(mi)
	return mi


static func _ext_mat_tex(key: String, tex_kind: String, rgh: float = 0.62, met: float = 0.22, emit_e: float = 0.0, alpha: bool = false, dbl: bool = false) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex := _get_avionics_tex(tex_kind)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color.WHITE
	m.roughness = rgh
	m.metallic = met
	if emit_e > 0.01:
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = tex
		m.emission = Color.WHITE
		m.emission_energy_multiplier = emit_e
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if dbl:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m


static func _sample_arr(arr: Array, u: float) -> float:
	if arr.is_empty():
		return 0.3
	var n := arr.size() - 1
	var fu := clampf(u, 0.0, 1.0) * float(n)
	var i0 := clampi(int(floor(fu)), 0, n)
	var i1 := mini(n, i0 + 1)
	return lerpf(float(arr[i0]), float(arr[i1]), fu - float(i0))


static func _ext_mfd(parent: Node3D, w: float, h: float, pos: Vector3, rot_deg: Vector3, tex_kind: String, m_bezel: Material, m_btn: Material, emit_e: float = 1.55) -> void:
	var grp := Node3D.new(); grp.position = pos; grp.rotation_degrees = rot_deg
	parent.add_child(grp)
	var pad := minf(w, h) * 0.14
	var thick := maxf(0.008, minf(w, h) * 0.10)
	_ext_part(grp, _u_box, Vector3(w + pad, h + pad, thick), Vector3(0.0, 0.0, -thick * 0.5), Vector3.ZERO, m_bezel, 145.0)
	# Crisp micro OSB buttons along top & bottom of bezel
	var bw := w * 0.09
	var bh := maxf(0.004, pad * 0.34)
	for bi in range(4):
		var bx := lerpf(-w * 0.36, w * 0.36, float(bi) / 3.0)
		_ext_part(grp, _u_box, Vector3(bw, bh, thick * 0.35), Vector3(bx, h * 0.5 + pad * 0.28, thick * 0.12), Vector3.ZERO, m_btn, 95.0)
		_ext_part(grp, _u_box, Vector3(bw, bh, thick * 0.35), Vector3(bx, -h * 0.5 - pad * 0.28, thick * 0.12), Vector3.ZERO, m_btn, 95.0)
	var is_analog := ("analog" in tex_kind)
	var smat := _ext_mat_tex("ext_scr_" + tex_kind, tex_kind, 0.62 if is_analog else 0.14, 0.08, emit_e, false, false)
	_ext_part(grp, _u_plane, Vector3(w, 1.0, h), Vector3(0.0, 0.0, 0.002), Vector3(90.0, 0.0, 0.0), smat, 165.0)


static func _build_ext_dash_station(
		det: Node3D, ac_id: String, is_rear_ws: bool,
		z_dash: float, hw_d: float, floor_y: float, cy: float, roof_d: float,
		m_panel: Material, m_glare: Material, m_leather: Material, m_bezel: Material,
		m_chrome: Material, m_alu: Material, m_btn: Material, m_hazard: Material,
		m_cable_blk: Material, m_cable_org: Material) -> void:
	var hr := maxf(0.16, roof_d - floor_y)
	var pw := clampf(hw_d * 1.56, 0.24, 0.68)
	var ph := clampf(hr * (0.40 if is_rear_ws else 0.44), 0.085, 0.25)
	var top_y := minf(floor_y + ph, roof_d - (0.095 if is_rear_ws else 0.135))
	ph = maxf(0.075, top_y - (floor_y - 0.04))
	var mid_y := top_y - ph * 0.5
	var glare_d := clampf(pw * (0.34 if is_rear_ws else 0.44), 0.09, 0.24)

	# 1. Angled main instrument backing board in authentic interior color + lower center pedestal
	_ext_part(det, _u_box, Vector3(pw, ph, 0.032), Vector3(0.0, mid_y, z_dash), Vector3(-18.0, 0.0, 0.0), m_panel, 180.0)
	_ext_part(det, _u_box, Vector3(pw * 0.28, ph * 0.55, 0.055), Vector3(0.0, floor_y + ph * 0.16, z_dash + 0.035), Vector3(-20.0, 0.0, 0.0), m_bezel, 140.0)

	# 2. Sculpted multi-layer anti-glare coaming hood (NO blocky brick!)
	var g_th := clampf(hr * 0.055, 0.014, 0.032)
	# Curved center cowl dome
	_ext_part(det, _u_cyl, Vector3(pw * 0.96, glare_d * 1.04, g_th * 2.1), Vector3(0.0, top_y + g_th * 0.22, z_dash - glare_d * 0.34), Vector3(90.0, 0.0, 0.0), m_leather, 190.0)
	# Forward beveled extension deck sweeping smoothly beneath windscreen
	_ext_part(det, _u_box, Vector3(pw * 0.78, g_th * 0.85, glare_d * 0.76), Vector3(0.0, top_y - g_th * 0.25, z_dash - glare_d * 0.62), Vector3(11.0, 0.0, 0.0), m_glare, 175.0)
	# Soft padded rear coaming brow lip + subtle seam stitching line
	_ext_part(det, _u_cyl8, Vector3(g_th * 0.92, pw * 0.92, g_th * 0.92), Vector3(0.0, top_y + g_th * 0.42, z_dash + glare_d * 0.14), Vector3(0.0, 0.0, 90.0), m_leather, 140.0)
	# Left & right angled cheek fairings tucking into canopy sills + stainless defog vent slots
	for sx in [-1.0, 1.0]:
		_ext_part(det, _u_box, Vector3(pw * 0.22, g_th * 0.90, glare_d * 0.90), Vector3(sx * pw * 0.42, top_y - g_th * 0.12, z_dash - glare_d * 0.26), Vector3(6.0, sx * -16.0, sx * -20.0), m_glare, 150.0)
		_ext_part(det, _u_box, Vector3(pw * 0.22, 0.005, glare_d * 0.16), Vector3(sx * pw * 0.26, top_y + g_th * 0.86, z_dash - glare_d * 0.48), Vector3(4.0, sx * -12.0, 0.0), m_btn, 105.0)
		# Crisp metallic grab-handle / canopy sill handhold on coaming cheeks
		_ext_part(det, _u_cyl8, Vector3(0.007, pw * 0.14, 0.007), Vector3(sx * pw * 0.39, top_y + g_th * 0.95, z_dash + glare_d * 0.04), Vector3(0.0, sx * 22.0, 90.0), m_alu, 105.0)

	# 3. 4 Illuminated caution / status annunciator lamps along upper glare lip
	var lamp_specs := [
		[-0.31, Color(1.0, 0.22, 0.12), "ext_l_r", 2.2],
		[-0.21, Color(1.0, 0.56, 0.10), "ext_l_o", 1.8],
		[ 0.21, Color(0.98, 0.78, 0.14), "ext_l_a", 1.8],
		[ 0.31, Color(0.18, 0.98, 0.52), "ext_l_g", 2.0],
	]
	for ls in lamp_specs:
		var lmat := _solid_mat(String(ls[2]), (ls[1] as Color).darkened(0.35), 0.1, 0.2, ls[1], float(ls[3]))
		_ext_part(det, _u_box, Vector3(pw * 0.072, maxf(0.008, g_th * 0.52), 0.012), Vector3(float(ls[0]) * pw, top_y + g_th * 0.38, z_dash + glare_d * 0.16), Vector3(-16.0, 0.0, 0.0), m_bezel, 110.0)
		_ext_part(det, _u_box, Vector3(pw * 0.056, maxf(0.005, g_th * 0.32), 0.006), Vector3(float(ls[0]) * pw, top_y + g_th * 0.38, z_dash + glare_d * 0.167), Vector3(-16.0, 0.0, 0.0), lmat, 120.0)

	# 4. Authentic 1:1 Per-Aircraft Instrument Suite (visible from side & rear 3/4 exterior angles!)
	var pz := z_dash + 0.024
	var pr := Vector3(-18.0, 0.0, 0.0)
	var sh := ph * 0.62
	if is_rear_ws:
		if ac_id == "f14d":
			# Iconic F-14D RIO cockpit: giant center round Tactical Information Display (TID) + upper DDD + flanking dials!
			_ext_mfd(det, pw * 0.28, sh * 0.88, Vector3(0.0, mid_y - sh * 0.04, pz + 0.012), pr, "mfd_radar", m_bezel, m_btn, 1.85)
			_ext_part(det, _u_cyl, Vector3(pw * 0.26, 0.032, pw * 0.26), Vector3(0.0, mid_y - sh * 0.04, pz + 0.004), Vector3(72.0, 0.0, 0.0), m_bezel, 130.0)
			_ext_mfd(det, pw * 0.26, sh * 0.72, Vector3(-pw * 0.31, mid_y, pz + 0.008), Vector3(-18.0, 9.0, 0.0), "analog_us", m_bezel, m_btn, 0.72)
			_ext_mfd(det, pw * 0.26, sh * 0.72, Vector3( pw * 0.31, mid_y, pz + 0.008), Vector3(-18.0, -9.0, 0.0), "mfd_ew", m_bezel, m_btn, 1.55)
			# Upper rubber viewing hood over RIO TID/DDD screen!
			_ext_part(det, _u_cyl, Vector3(pw * 0.24, 0.075, sh * 0.32), Vector3(0.0, top_y + g_th * 1.15, z_dash - 0.01), Vector3(88.0, 0.0, 0.0), m_glare, 140.0)
		else:
			# F-15EX WSO cockpit: giant panoramic Wide-Area LAD + dual flanking MFDs + UFC!
			_ext_mfd(det, pw * 0.80, sh * 0.88, Vector3(0.0, mid_y, pz + 0.008), pr, "mfd_pcd", m_bezel, m_btn, 1.75)
			_ext_part(det, _u_box, Vector3(pw * 0.22, sh * 0.28, 0.036), Vector3(0.0, top_y + g_th * 1.1, z_dash + 0.01), Vector3(-12.0, 0.0, 0.0), m_bezel, 130.0)
	else:
		match ac_id:
			"f35":
				_ext_mfd(det, pw * 0.82, sh * 0.90, Vector3(0.0, mid_y, pz + 0.008), pr, "mfd_pcd", m_bezel, m_btn, 1.80)
			"f15ex":
				_ext_mfd(det, pw * 0.78, sh * 0.86, Vector3(0.0, mid_y, pz + 0.008), pr, "mfd_pcd", m_bezel, m_btn, 1.72)
				_ext_part(det, _u_box, Vector3(pw * 0.22, sh * 0.28, 0.038), Vector3(0.0, top_y + g_th * 0.72, z_dash + 0.015), Vector3(-10.0, 0.0, 0.0), m_bezel, 130.0)
			"f22":
				_ext_mfd(det, pw * 0.28, sh * 0.86, Vector3(0.0, mid_y, pz + 0.010), pr, "mfd_adi", m_bezel, m_btn, 1.72)
				_ext_mfd(det, pw * 0.23, sh * 0.76, Vector3(-pw * 0.30, mid_y, pz + 0.016), Vector3(-18.0, 12.0, 0.0), "mfd_radar", m_bezel, m_btn, 1.68)
				_ext_mfd(det, pw * 0.23, sh * 0.76, Vector3( pw * 0.30, mid_y, pz + 0.016), Vector3(-18.0, -12.0, 0.0), "mfd_ew", m_bezel, m_btn, 1.68)
				_ext_part(det, _u_box, Vector3(pw * 0.24, sh * 0.24, 0.035), Vector3(0.0, top_y + g_th * 0.70, z_dash + 0.01), pr, m_bezel, 130.0)
			"su57", "su35":
				_ext_mfd(det, pw * 0.36, sh * 0.88, Vector3(-pw * 0.21, mid_y, pz + 0.010), Vector3(-18.0, 5.0, 0.0), "mfd_adi" if ac_id == "su35" else "mfd_radar", m_bezel, m_btn, 1.75)
				_ext_mfd(det, pw * 0.36, sh * 0.88, Vector3( pw * 0.21, mid_y, pz + 0.010), Vector3(-18.0, -5.0, 0.0), "mfd_radar" if ac_id == "su35" else "mfd_adi", m_bezel, m_btn, 1.75)
			"f16c", "mirage2000":
				_ext_mfd(det, pw * 0.24, sh * 0.78, Vector3(-pw * 0.29, mid_y, pz + 0.014), Vector3(-18.0, 9.0, 0.0), "mfd_radar", m_bezel, m_btn, 1.70)
				_ext_mfd(det, pw * 0.22, sh * 0.72, Vector3(0.0, mid_y - sh * 0.06, pz + 0.010), pr, "mfd_adi", m_bezel, m_btn, 1.62)
				_ext_mfd(det, pw * 0.24, sh * 0.78, Vector3( pw * 0.29, mid_y, pz + 0.014), Vector3(-18.0, -9.0, 0.0), "mfd_ew", m_bezel, m_btn, 1.70)
				_ext_part(det, _u_box, Vector3(pw * 0.18, sh * 0.32, 0.042), Vector3(0.0, top_y + g_th * 0.78, z_dash + 0.022), Vector3(-8.0, 0.0, 0.0), m_bezel, 130.0)
				var ded_m := _solid_mat("ext_f16_ded", Color(0.95, 0.64, 0.12), 0.0, 0.25, Color(1.0, 0.68, 0.14), 2.4)
				_ext_part(det, _u_box, Vector3(pw * 0.13, sh * 0.14, 0.008), Vector3(pw * 0.20, top_y + g_th * 0.68, z_dash + 0.024), Vector3(-10.0, -14.0, 0.0), ded_m, 120.0)
			"a10c":
				_ext_mfd(det, pw * 0.24, sh * 0.80, Vector3(-pw * 0.31, mid_y, pz + 0.014), Vector3(-16.0, 10.0, 0.0), "mfd_radar", m_bezel, m_btn, 1.68)
				_ext_mfd(det, pw * 0.34, sh * 0.84, Vector3(0.0, mid_y, pz + 0.008), pr, "analog_us", m_bezel, m_btn, 0.75)
				_ext_mfd(det, pw * 0.24, sh * 0.80, Vector3( pw * 0.31, mid_y, pz + 0.014), Vector3(-16.0, -10.0, 0.0), "mfd_ew", m_bezel, m_btn, 1.68)
			"f14d":
				_ext_mfd(det, pw * 0.24, sh * 0.80, Vector3(0.0, mid_y, pz + 0.010), pr, "mfd_adi", m_bezel, m_btn, 1.62)
				_ext_mfd(det, pw * 0.26, sh * 0.78, Vector3(-pw * 0.30, mid_y, pz + 0.014), Vector3(-16.0, 8.0, 0.0), "analog_us", m_bezel, m_btn, 0.72)
				_ext_mfd(det, pw * 0.26, sh * 0.78, Vector3( pw * 0.30, mid_y, pz + 0.014), Vector3(-16.0, -8.0, 0.0), "analog_us", m_bezel, m_btn, 0.72)
			"mig29smt":
				_ext_mfd(det, pw * 0.24, sh * 0.80, Vector3(-pw * 0.30, mid_y, pz + 0.014), Vector3(-16.0, 10.0, 0.0), "mfd_adi", m_bezel, m_btn, 1.68)
				_ext_mfd(det, pw * 0.32, sh * 0.82, Vector3(0.0, mid_y, pz + 0.008), pr, "analog_ru", m_panel, m_btn, 0.78)
				_ext_mfd(det, pw * 0.24, sh * 0.80, Vector3( pw * 0.30, mid_y, pz + 0.014), Vector3(-16.0, -10.0, 0.0), "mfd_radar", m_bezel, m_btn, 1.68)
			"su27sm", "su25":
				_ext_mfd(det, pw * 0.46, sh * 0.86, Vector3(-pw * 0.14, mid_y, pz + 0.008), pr, "analog_ru", m_panel, m_btn, 0.78)
				_ext_mfd(det, pw * 0.25, sh * 0.78, Vector3( pw * 0.28, mid_y, pz + 0.014), Vector3(-16.0, -10.0, 0.0), "mfd_radar" if ac_id == "su27sm" else "mfd_ew", m_bezel, m_btn, 1.62)
			_: # mig21
				_ext_mfd(det, pw * 0.48, sh * 0.88, Vector3(-pw * 0.12, mid_y, pz + 0.008), pr, "analog_ru", m_panel, m_btn, 0.82)
				_ext_mfd(det, pw * 0.22, sh * 0.72, Vector3( pw * 0.26, mid_y + sh * 0.06, pz + 0.018), Vector3(-16.0, -10.0, 0.0), "mfd_radar", m_glare, m_btn, 1.75)
				# Classic RP-22 Sapfir radar scope tubular rubber sun-hood!
				_ext_part(det, _u_cyl, Vector3(pw * 0.20, 0.065, sh * 0.24), Vector3(pw * 0.26, top_y - 0.01, pz + 0.045), Vector3(82.0, -10.0, 0.0), m_glare, 130.0)

	# 5. Front station: Authentic 1:1 3D Collimator HUD + Glowing Optical Lens + Holographic Reticle!
	if not is_rear_ws:
		var avail_hud_h := maxf(0.03, (roof_d - 0.048) - (top_y + g_th * 0.55))
		var hz := z_dash - glare_d * 0.30
		var hy := top_y + g_th * 0.65
		if ac_id == "f35":
			# Real F-35 has NO HUD (everything projects into HMDS Gen III helmet visor!) — sleek optical head-tracker unit!
			_ext_part(det, _u_box, Vector3(pw * 0.24, minf(0.032, avail_hud_h * 0.42), glare_d * 0.44), Vector3(0.0, hy + 0.012, hz), Vector3(6.0, 0.0, 0.0), m_bezel, 155.0)
			var ir_lens := _solid_mat("ext_f35_ir", Color(0.06, 0.18, 0.24), 0.35, 0.04, Color(0.18, 0.82, 1.0), 1.8)
			for lx in [-pw * 0.065, pw * 0.065]:
				_ext_part(det, _u_cyl, Vector3(0.022, 0.010, 0.022), Vector3(lx, hy + 0.026, hz + 0.01), Vector3(72.0, 0.0, 0.0), ir_lens, 130.0)
			_ext_part(det, _u_box, Vector3(pw * 0.18, 0.008, 0.018), Vector3(0.0, hy + 0.028, hz - 0.03), Vector3.ZERO, m_hazard, 120.0)
		else:
			var is_amb := ac_id in ["mig21", "su25"]
			var is_ru_hud := ac_id in ["su57", "su35", "su27sm", "mig29smt"]
			var hud_w := clampf(pw * (0.28 if is_amb else 0.38), 0.085, 0.24)
			var hud_h := clampf(minf(hud_w * 0.78, avail_hud_h * 0.86), 0.045, 0.165)
			var base_h := clampf(hud_h * 0.24, 0.014, 0.038)
			# Cast metal projector chassis + silver side heatsink fins + optical bezel ring
			_ext_part(det, _u_box, Vector3(hud_w * 0.94, base_h, glare_d * 0.56), Vector3(0.0, hy + base_h * 0.45, hz), Vector3.ZERO, m_bezel, 180.0)
			_ext_part(det, _u_box, Vector3(hud_w * 1.06, base_h * 0.34, glare_d * 0.42), Vector3(0.0, hy + base_h * 0.92, hz + 0.008), Vector3.ZERO, m_alu, 155.0)
			# Iconic glowing round emerald / amber collimator optic lens (super recognizable from outside!)
			var l_col := Color(1.0, 0.68, 0.16) if is_amb else Color(0.14, 0.96, 0.58)
			var m_lens := _solid_mat("ext_hud_lens_" + ("a" if is_amb else "g"), l_col.darkened(0.45), 0.30, 0.03, l_col, 2.2)
			_ext_part(det, _u_cyl, Vector3(hud_w * 0.58, 0.010, hud_w * 0.58), Vector3(0.0, hy + base_h * 1.05, hz + 0.008), Vector3.ZERO, m_chrome, 145.0)
			_ext_part(det, _u_cyl, Vector3(hud_w * 0.50, 0.012, hud_w * 0.50), Vector3(0.0, hy + base_h * 1.08, hz + 0.008), Vector3.ZERO, m_lens, 165.0)
			# Dual angled optical combiner glass plates with crisp holographic reticle texture!
			var m_ret := _ext_mat_tex("ext_hud_ret_" + ("a" if is_amb else "g"), "hud_reticle_a" if is_amb else "hud_reticle_g", 0.03, 0.10, 1.85, true, true)
			var g_cy := hy + base_h + hud_h * 0.42
			_ext_part(det, _u_plane, Vector3(hud_w * 0.88, 1.0, hud_h * 0.84), Vector3(0.0, g_cy, hz + 0.016), Vector3(50.0, 0.0, 0.0), m_ret, 185.0)
			if not is_amb:
				_ext_part(det, _u_plane, Vector3(hud_w * 0.82, 1.0, hud_h * 0.72), Vector3(0.0, g_cy - hud_h * 0.10, hz - 0.022), Vector3(48.0, 0.0, 0.0), m_ret, 155.0)
			# Machined side frame struts & upper camera / WAR halo bar
			var st_th := maxf(0.0055, hud_w * 0.048)
			for sx in [-1.0, 1.0]:
				_ext_part(det, _u_box, Vector3(st_th, hud_h * 0.90, st_th * 1.5), Vector3(sx * hud_w * 0.47, g_cy, hz + 0.006), Vector3(-38.0, 0.0, 0.0), m_bezel, 165.0)
				_ext_part(det, _u_cyl8, Vector3(st_th * 0.9, hud_h * 0.55, st_th * 0.9), Vector3(sx * hud_w * 0.50, hy + base_h + hud_h * 0.24, hz - 0.024), Vector3(-28.0, 0.0, 0.0), m_alu, 130.0)
			if is_ru_hud:
				# ILS-31 / SHKAI upper bar + amber optical filter flip-mount + gun-camera box!
				_ext_part(det, _u_box, Vector3(hud_w * 0.96, st_th * 1.15, st_th * 1.4), Vector3(0.0, g_cy + hud_h * 0.34, hz - hud_h * 0.24), Vector3.ZERO, m_bezel, 150.0)
				_ext_part(det, _u_box, Vector3(hud_w * 0.24, st_th * 2.2, 0.032), Vector3(hud_w * 0.28, hy + base_h * 1.25, hz - 0.045), Vector3.ZERO, m_bezel, 125.0)
			elif ac_id in ["f16c", "f22", "f15ex"]:
				# Classic wide-angle WAR HUD thin top rim bridge
				_ext_part(det, _u_box, Vector3(hud_w * 0.94, st_th * 0.95, st_th * 1.3), Vector3(0.0, g_cy + hud_h * 0.32, hz - hud_h * 0.22), Vector3.ZERO, m_alu, 150.0)
			elif is_amb:
				# Soft dark rubber forehead crash pad & side sun-filter knob on ASP gun-sight
				_ext_part(det, _u_cyl8, Vector3(0.022, hud_w * 0.65, 0.022), Vector3(0.0, hy + base_h * 1.05, hz + glare_d * 0.28), Vector3(0.0, 0.0, 90.0), m_leather, 130.0)
			# Standby magnetic compass (KI-13 / whisky compass) & micro cable harness tucked beside HUD base
			_ext_part(det, _u_cyl, Vector3(0.024, 0.022, 0.024), Vector3(pw * 0.28, hy + 0.011, hz - 0.012), Vector3.ZERO, m_bezel, 110.0)
			_ext_part(det, _u_cyl8, Vector3(0.007, glare_d * 0.45, 0.007), Vector3(-hud_w * 0.56, hy + 0.005, hz - 0.02), Vector3(90.0, 14.0, 0.0), m_cable_blk, 100.0)
			_ext_part(det, _u_cyl8, Vector3(0.005, glare_d * 0.40, 0.005), Vector3( hud_w * 0.54, hy + 0.005, hz - 0.02), Vector3(90.0, -14.0, 0.0), m_cable_org, 100.0)


static func build_external_cockpit_interior(
		tub: Node3D, spec: Dictionary, rig: Dictionary,
		hws_rim: Array, hws_low: Array, roof_ys: Array, zs: Array, deep_y: float = -999.0) -> void:
	_ensure_unit_meshes()
	var ac_id := String(spec.get("id", "su35"))
	var faction := String(spec.get("faction", "RU"))
	var is_ru := (faction == "RU")
	var is_sidestick := ac_id in ["f16c", "f22", "f35"]
	var is_tandem := ac_id in ["f14d", "f15ex"] # Real 2-seat Tomcat (Pilot+RIO) & Strike Eagle II (Pilot+WSO)!

	var sh: Dictionary = rig.get("shader", {})
	var cz0: float = float(sh.get("canopy_z0", -6.0))
	var cz1: float = float(sh.get("canopy_z1", -2.5))
	var cy: float = float(sh.get("canopy_y", 0.20))
	var floor_y: float = float(sh.get("canopy_floor_y", cy - 0.11))
	var roof_y: float = float(sh.get("canopy_roof_y", cy + 0.45))
	if deep_y < -500.0:
		deep_y = floor_y - 0.35
	var eff_floor_y := minf(floor_y, deep_y + 0.06)
	var clen := maxf(0.8, cz1 - cz0)
	var headroom := maxf(0.28, roof_y - eff_floor_y)

	# Authentic 1:1 human-to-aircraft scale (normalized 20.0 OBJ length -> real length in meters)
	var real_lengths := {
		"yak130": 11.49, "gripen": 14.10, "mirage2000": 14.36, "mig21": 14.70,
		"f16c": 15.06, "su25": 15.53, "f35": 15.67, "a10c": 16.26,
		"mig29smt": 17.32, "mig29_ua": 17.32, "f22": 18.92, "f14d": 19.10,
		"f15ex": 19.43, "su57": 20.10, "su35": 21.94, "su30sm": 21.94,
		"su27sm": 21.94, "su27_ua": 21.94, "su24m": 22.53, "su24m_ua": 22.53,
		"mig31bm": 22.62, "su34": 23.34,
	}
	var real_len: float = float(real_lengths.get(ac_id, 18.5))
	var target_pilot_sc := clampf((20.0 / real_len) * 0.84, 0.72, 1.12)
	var u_seat_ref := 0.42 if is_tandem else 0.56
	var ref_roof := _sample_arr(roof_ys, u_seat_ref)
	var ref_hw := _sample_arr(hws_rim, u_seat_ref)
	var max_w_sc := (ref_hw * 1.92) / 0.64
	var max_h_sc := maxf(0.45, (ref_roof - 0.055) - (deep_y + 0.04)) / 1.14
	var pilot_sc := clampf(minf(target_pilot_sc, minf(max_w_sc, max_h_sc)), 0.62, 1.08)

	# Container node for crisp exterior cockpit equipment
	var det := Node3D.new()
	det.name = "ExtCockpitDetails"
	tub.add_child(det)

	# Shared cached PBR materials (0 per-jet shader recompiles!)
	var p_col := get_interior_palette_color(ac_id, faction)
	var m_panel := _solid_mat("ext_pan_" + ac_id, p_col, 0.20, 0.64)
	var m_sill := _solid_mat("ext_sill_" + ac_id, p_col.lightened(0.08), 0.34, 0.48)
	var m_glare := _solid_mat("ext_glare", Color(0.068, 0.074, 0.084), 0.10, 0.88)
	var m_leather := _solid_mat("ext_leather", Color(0.095, 0.10, 0.112), 0.06, 0.78)
	var m_bezel := _solid_mat("ext_bezel", Color(0.048, 0.054, 0.064), 0.36, 0.46)
	var m_chrome := _solid_mat("ext_chrome", Color(0.82, 0.85, 0.88), 0.95, 0.14)
	var m_alu := _solid_mat("ext_alu", Color(0.56, 0.60, 0.64), 0.80, 0.30)
	var m_btn := _solid_mat("ext_btn", Color(0.32, 0.35, 0.39), 0.55, 0.40)
	var m_red := _solid_mat("ext_red", Color(0.86, 0.14, 0.10), 0.18, 0.34)
	var m_fdr_org := _solid_mat("ext_fdr_org", Color(0.78, 0.31, 0.06), 0.18, 0.46)
	var m_o2 := _solid_mat("ext_o2_" + faction, Color(0.14, 0.36, 0.52) if is_ru else Color(0.19, 0.31, 0.17), 0.32, 0.48)
	var m_cable_blk := _solid_mat("ext_cblk", Color(0.05, 0.05, 0.055), 0.08, 0.72)
	var m_cable_org := _solid_mat("ext_corg", Color(0.86, 0.46, 0.10), 0.06, 0.60)
	var m_cable_blu := _solid_mat("ext_cblu", Color(0.20, 0.44, 0.68), 0.06, 0.60)
	var m_rubber := _solid_mat("ext_rubber", Color(0.042, 0.044, 0.048), 0.04, 0.90)
	var m_mirror := _solid_mat("ext_mirror", Color(0.76, 0.86, 0.94), 0.98, 0.04)
	var m_knee := _solid_mat("ext_knee", Color(0.88, 0.84, 0.74), 0.0, 0.88)
	var m_hazard := _ext_mat_tex("ext_hazard", "hazard_stripe", 0.38, 0.10, 0.0)
	var m_bay := _ext_mat_tex("ext_bay", "avionics_bay", 0.62, 0.32, 0.0)
	var m_con := _ext_mat_tex("ext_scon", "side_console", 0.58, 0.14, 0.38)

	var z0_in := float(zs[0])
	var z1_in := float(zs[zs.size() - 1])
	var in_len := maxf(0.6, z1_in - z0_in)

	# ------------------------------------------------------------------
	# 1. FORWARD UNDER-WINDSCREEN AVIONICS BAY (brightly visible from front 3/4!)
	# ------------------------------------------------------------------
	var u_fwd := 0.14
	var z_fwd := lerpf(z0_in, z1_in, u_fwd)
	var hw_fwd := _sample_arr(hws_rim, u_fwd)
	var r_fwd := _sample_arr(roof_ys, u_fwd)
	var bay_y := minf(cy - 0.015, r_fwd - 0.055)
	var bay_w := clampf(hw_fwd * 1.44, 0.16, 0.54)
	var bay_l := clampf(in_len * 0.19, 0.22, 0.56)
	_ext_part(det, _u_plane, Vector3(bay_w, 1.0, bay_l), Vector3(0.0, bay_y, z_fwd), Vector3(7.0, 0.0, 0.0), m_bay, 175.0)
	# 3 raised black/aluminum LRU electronics modules + heatsinks + wire harnesses under nose glass!
	var box_h := clampf(minf(0.032, (r_fwd - bay_y) * 0.36), 0.012, 0.034)
	_ext_part(det, _u_box, Vector3(bay_w * 0.34, box_h, bay_l * 0.42), Vector3(-bay_w * 0.24, bay_y + box_h * 0.45, z_fwd + bay_l * 0.04), Vector3(6.0, 0.0, 0.0), m_bezel, 140.0)
	_ext_part(det, _u_box, Vector3(bay_w * 0.30, box_h * 0.30, bay_l * 0.36), Vector3(-bay_w * 0.24, bay_y + box_h * 0.92, z_fwd + bay_l * 0.04), Vector3(6.0, 0.0, 0.0), m_alu, 120.0)
	_ext_part(det, _u_box, Vector3(bay_w * 0.30, box_h * 0.85, bay_l * 0.38), Vector3( bay_w * 0.25, bay_y + box_h * 0.38, z_fwd + bay_l * 0.06), Vector3(6.0, -5.0, 0.0), m_panel, 140.0)
	_ext_part(det, _u_cyl, Vector3(0.022, bay_l * 0.42, 0.022), Vector3(0.0, bay_y + box_h * 0.45, z_fwd - bay_l * 0.04), Vector3(96.0, 0.0, 0.0), m_alu, 125.0)
	# Colored avionics wire looms & brass/chrome connectors across forward deck
	_ext_part(det, _u_cyl8, Vector3(0.008, bay_w * 0.82, 0.008), Vector3(0.0, bay_y + 0.008, z_fwd + bay_l * 0.26), Vector3(0.0, 0.0, 90.0), m_cable_blk, 110.0)
	_ext_part(det, _u_cyl8, Vector3(0.006, bay_w * 0.76, 0.006), Vector3(0.0, bay_y + 0.007, z_fwd + bay_l * 0.31), Vector3(0.0, 0.0, 90.0), m_cable_org, 110.0)
	_ext_part(det, _u_cyl8, Vector3(0.006, bay_w * 0.72, 0.006), Vector3(0.0, bay_y + 0.007, z_fwd + bay_l * 0.36), Vector3(0.0, 0.0, 90.0), m_cable_blu, 110.0)
	# F-35 forward-hinged canopy lift actuator strut right in nose bay!
	if ac_id == "f35":
		for sx in [-1.0, 1.0]:
			_ext_part(det, _u_cyl8, Vector3(0.011, bay_l * 0.62, 0.011), Vector3(sx * bay_w * 0.34, bay_y + 0.018, z_fwd - bay_l * 0.06), Vector3(72.0, sx * 8.0, 0.0), m_chrome, 130.0)

	# ------------------------------------------------------------------
	# 2. INNER COAMING SILL RAILS, RUBBER PRESSURE SEALS, LOCK HOOKS & SIDE SWITCH CONSOLES
	# ------------------------------------------------------------------
	var con_u0 := 0.22
	var con_u1 := 0.80 if is_tandem else 0.74
	var con_segs := 4
	for sx in [-1.0, 1.0]:
		for si in range(con_segs):
			var ua := lerpf(con_u0, con_u1, float(si) / float(con_segs))
			var ub := lerpf(con_u0, con_u1, float(si + 1) / float(con_segs))
			var um := (ua + ub) * 0.5
			var za := lerpf(z0_in, z1_in, ua); var zb := lerpf(z0_in, z1_in, ub)
			var seg_l := maxf(0.10, zb - za)
			var hwa := _sample_arr(hws_rim, ua); var hwb := _sample_arr(hws_rim, ub)
			var hwm := (hwa + hwb) * 0.5
			var hw_lm := _sample_arr(hws_low, um)
			var yaw_s := rad_to_deg(atan2(sx * (hwb - hwa), seg_l))
			var sill_x: float = float(sx) * maxf(0.06, hwm * 0.85)
			var sill_y := cy - 0.022
			# Painted internal canopy rail + black pneumatic canopy seal tube (strictly inside hull!)
			_ext_part(det, _u_box, Vector3(0.022, 0.018, seg_l + 0.01), Vector3(sill_x, sill_y, (za + zb) * 0.5), Vector3(0.0, yaw_s, sx * -8.0), m_sill, 165.0)
			_ext_part(det, _u_cyl8, Vector3(0.010, seg_l + 0.01, 0.010), Vector3(sill_x - sx * 0.008, sill_y + 0.011, (za + zb) * 0.5), Vector3(90.0, yaw_s, 0.0), m_rubber, 130.0)
			# Machined steel canopy locking latch hook + vertical rib frame at each bay!
			_ext_part(det, _u_box, Vector3(0.014, 0.014, 0.026), Vector3(sill_x - sx * 0.010, sill_y + 0.014, (za + zb) * 0.5), Vector3(0.0, yaw_s, 0.0), m_chrome, 115.0)
			_ext_part(det, _u_box, Vector3(0.016, maxf(0.06, (cy - floor_y) * 0.95), 0.014), Vector3(sill_x - sx * 0.006, (cy + floor_y) * 0.5 - 0.02, za), Vector3.ZERO, m_sill, 120.0)

			# Recessed sloped backlit avionics switch console (left & right of pilot!)
			var con_w := clampf(hw_lm * 0.34, 0.055, 0.145)
			var con_x: float = float(sx) * maxf(con_w * 0.65, hwm * 0.64)
			var con_y := lerpf(floor_y, cy, 0.36)
			_ext_part(det, _u_box, Vector3(con_w, 0.024, seg_l * 0.96), Vector3(con_x, con_y - 0.012, (za + zb) * 0.5), Vector3(0.0, yaw_s, sx * 16.0), m_bezel, 165.0)
			_ext_part(det, _u_plane, Vector3(con_w * 0.88, 1.0, seg_l * 0.90), Vector3(con_x - sx * 0.003, con_y + 0.002, (za + zb) * 0.5), Vector3(0.0, yaw_s, sx * 16.0), m_con, 155.0)
			# 3D raised toggle switches, rotary knobs & red guarded switch cap!
			for ti in range(3):
				var tz := lerpf(za + seg_l * 0.18, zb - seg_l * 0.18, float(ti) / 2.0)
				_ext_part(det, _u_cyl8, Vector3(0.009, 0.012, 0.009), Vector3(con_x + sx * con_w * 0.16, con_y + 0.008, tz), Vector3.ZERO, m_alu if (ti % 2 == 0) else m_btn, 90.0)
				_ext_part(det, _u_box, Vector3(0.012, 0.009, 0.016), Vector3(con_x - sx * con_w * 0.18, con_y + 0.007, tz), Vector3.ZERO, m_red if (si == 1 and ti == 1 and sx > 0.0) else m_bezel, 90.0)

	# Yellow-black canopy lock/jettison lever (left sill) & red emergency gear/hook handle (right sill)
	var z_lev := lerpf(z0_in, z1_in, 0.38)
	var hw_lev := _sample_arr(hws_rim, 0.38)
	_ext_part(det, _u_box, Vector3(0.014, 0.016, 0.075), Vector3(-hw_lev * 0.76, cy - 0.006, z_lev), Vector3(14.0, 0.0, 0.0), m_hazard, 130.0)
	_ext_part(det, _u_box, Vector3(0.014, 0.020, 0.056), Vector3( hw_lev * 0.76, cy - 0.010, z_lev - 0.06), Vector3(-18.0, 0.0, 0.0), m_red, 130.0)

	# ------------------------------------------------------------------
	# 3. MAIN INSTRUMENT PANEL, GLARE SHIELD, 3D HUD & OPTIONAL REAR WSO/RIO STATION!
	# ------------------------------------------------------------------
	var u_dash := 0.24 if is_tandem else 0.29
	var z_dash := lerpf(z0_in, z1_in, u_dash)
	_build_ext_dash_station(
		det, ac_id, false, z_dash,
		_sample_arr(hws_rim, u_dash), floor_y, cy, _sample_arr(roof_ys, u_dash),
		m_panel, m_glare, m_leather, m_bezel, m_chrome, m_alu, m_btn, m_hazard, m_cable_blk, m_cable_org
	)

	# Live-styled real 3D FlightGear stick (sidestick on F-16/F-22/F-35, center stick otherwise), throttle & rudder pedals!
	var u_seat := 0.41 if is_tandem else 0.56
	var z_seat := lerpf(z0_in, z1_in, u_seat)
	var hw_st := _sample_arr(hws_rim, u_seat - 0.10)
	var stk_key := "stick_mig21" if ac_id == "mig21" else ("stick_ru57" if ac_id in ["su57", "su35"] else ("stick_ru" if is_ru else ("stick_a10" if ac_id == "a10c" else "stick_f15")))
	var stk_mesh := _load_res(stk_key)
	var ctrl_sc := clampf(headroom * 0.52, 0.18, 0.42)
	var stk_pos := Vector3(hw_st * 0.56, lerpf(floor_y, cy, 0.40), z_seat - clen * 0.09) if is_sidestick else Vector3(0.0, floor_y - 0.02, z_seat - clen * 0.12)
	if stk_mesh != null:
		var smi := MeshInstance3D.new(); smi.mesh = stk_mesh
		var s_f := ctrl_sc * (0.72 if is_sidestick else 0.96)
		smi.scale = Vector3(s_f, s_f, s_f); smi.position = stk_pos
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.visibility_range_end = 135.0
		det.add_child(smi)
	else:
		_ext_part(det, _u_cyl8, Vector3(0.014, ctrl_sc * 0.35, 0.014), stk_pos + Vector3(0.0, ctrl_sc * 0.16, 0.0), Vector3.ZERO, m_bezel, 120.0)
	_ext_part(det, _u_cyl8, Vector3(0.036, 0.022, 0.036), stk_pos + Vector3(0.0, 0.008, 0.0), Vector3.ZERO, m_rubber, 115.0)
	if is_sidestick:
		# Ergonomic padded forearm rest behind sidestick (signature Viper/Raptor/Lightning detail!)
		_ext_part(det, _u_box, Vector3(0.045, 0.020, 0.14), stk_pos + Vector3(0.01, -0.008, 0.10), Vector3(0.0, 0.0, 8.0), m_leather, 125.0)

	var thr_pos := Vector3(-hw_st * 0.58, lerpf(floor_y, cy, 0.42), z_seat - clen * 0.10)
	_ext_part(det, _u_box, Vector3(0.056, 0.024, 0.16), thr_pos, Vector3(0.0, 0.0, -14.0), m_bezel, 130.0)
	var thr_mesh := _load_res("thr_ru57" if is_ru else "thr_a10")
	if thr_mesh != null:
		var tmi := MeshInstance3D.new(); tmi.mesh = thr_mesh
		tmi.scale = Vector3(ctrl_sc * 0.85, ctrl_sc * 0.85, ctrl_sc * 0.85)
		tmi.position = thr_pos + Vector3(0.0, 0.012, -0.015)
		tmi.rotation_degrees.x = -12.0
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tmi.visibility_range_end = 135.0
		det.add_child(tmi)
	else:
		_ext_part(det, _u_box, Vector3(0.044, 0.020, 0.038), thr_pos + Vector3(0.0, 0.032, -0.02), Vector3.ZERO, m_bezel, 120.0)
	if ac_id == "f14d":
		# Iconic F-14D manual wing-sweep lever beside throttle with yellow cap!
		_ext_part(det, _u_box, Vector3(0.012, 0.032, 0.048), thr_pos + Vector3(0.036, 0.018, 0.02), Vector3(-16.0, 0.0, 0.0), m_hazard, 125.0)

	# Rudder pedals in footwell + tactical pilot kneeboard map pad!
	for sx in [-1.0, 1.0]:
		_ext_part(det, _u_box, Vector3(0.046, 0.068, 0.010), Vector3(sx * hw_st * 0.24, floor_y + 0.015, z_dash + 0.05), Vector3(-18.0, 0.0, 0.0), m_alu, 100.0)
	_ext_part(det, _u_box, Vector3(0.048, 0.008, 0.066), Vector3(hw_st * 0.22, floor_y + 0.065, z_seat - clen * 0.05), Vector3(8.0, -6.0, 0.0), m_knee, 110.0)

	# ------------------------------------------------------------------
	# 4. REAL 3D PILOT(S) + EJECTION SEAT(S) AT 1:1 HUMAN SCALE!
	# ------------------------------------------------------------------
	var seats_u: Array = [0.42, 0.72] if is_tandem else [0.58]
	for si in range(seats_u.size()):
		var su: float = float(seats_u[si])
		var sz := lerpf(z0_in, z1_in, su)
		# Keep pilot legs/boots safely behind tapered forward nose wall
		if not is_tandem and sz - 0.82 * pilot_sc < z0_in - 0.18:
			sz = minf(z1_in - 0.35, z0_in - 0.18 + 0.82 * pilot_sc)
		var sr_y := _sample_arr(roof_ys, su)
		var shw := _sample_arr(hws_rim, su)
		var seat_w_cap := (shw * 1.92) / 0.64
		var seat_h_cap := maxf(0.45, (sr_y - 0.055) - (deep_y + 0.04)) / 1.14
		var sc := clampf(minf(pilot_sc, minf(seat_w_cap, seat_h_cap)), 0.60, 1.08)
		var seat_base_y := maxf(deep_y + 0.03, (sr_y - 0.065) - 1.12 * sc)
		var built_p := build_pilot_and_seat(faction, ac_id)
		var p_root: Node3D = built_p["root"]
		p_root.name = "RealPilotAndSeat_%d" % si
		p_root.scale = Vector3(sc, sc, sc)
		p_root.position = Vector3(0.0, seat_base_y, sz)
		tub.add_child(p_root)
		# Crisp twin brushed-steel catapult rails + yellow-black EJECTION DANGER strips behind each seat!
		var rail_h := clampf(sc * 0.78, 0.24, maxf(0.24, (sr_y - 0.06) - seat_base_y))
		for sx in [-1.0, 1.0]:
			_ext_part(det, _u_box, Vector3(0.016, rail_h, 0.020), Vector3(sx * sc * 0.175, seat_base_y + rail_h * 0.44, sz + sc * 0.24), Vector3(-15.0, 0.0, 0.0), m_alu, 155.0)
			_ext_part(det, _u_box, Vector3(0.012, rail_h * 0.36, 0.022), Vector3(sx * sc * 0.205, seat_base_y + rail_h * 0.70, sz + sc * 0.21), Vector3(-15.0, 0.0, 0.0), m_hazard, 145.0)
			if is_ru:
				# Iconic K-36DM twin telescopic headrest stabilization booms!
				_ext_part(det, _u_cyl8, Vector3(0.008, sc * 0.26, 0.008), Vector3(sx * sc * 0.21, seat_base_y + rail_h * 0.92, sz + sc * 0.23), Vector3(48.0, 0.0, 0.0), m_chrome, 140.0)
		if ac_id == "f14d":
			# Legendary GRU-7A yellow-black twin overhead face-curtain ejection pull loops!
			for sx in [-1.0, 1.0]:
				_ext_part(det, _u_box, Vector3(sc * 0.09, sc * 0.05, sc * 0.018), Vector3(sx * sc * 0.065, seat_base_y + rail_h * 0.96, sz + sc * 0.17), Vector3(-18.0, 0.0, sx * 12.0), m_hazard, 165.0)

	# Tandem rear station divider bulkhead + full RIO / WSO instrument console!
	if is_tandem:
		var u_rd := 0.58
		var z_rd := lerpf(z0_in, z1_in, u_rd)
		_build_ext_dash_station(
			det, ac_id, true, z_rd,
			_sample_arr(hws_rim, u_rd), floor_y + 0.015, cy + 0.01, _sample_arr(roof_ys, u_rd),
			m_panel, m_glare, m_leather, m_bezel, m_chrome, m_alu, m_btn, m_hazard, m_cable_blk, m_cable_org
		)
		var rhw := _sample_arr(hws_rim, u_rd)
		# Inter-cockpit internal structural bow rail (strictly under glass)
		_ext_part(det, _u_box, Vector3(rhw * 1.54, 0.022, 0.036), Vector3(0.0, cy - 0.008, z_rd - 0.05), Vector3.ZERO, m_sill, 155.0)
		# Rear WSO/RIO stick / LANTIRN hand controller
		_ext_part(det, _u_cyl8, Vector3(0.016, ctrl_sc * 0.30, 0.016), Vector3(0.0, floor_y + ctrl_sc * 0.14, lerpf(z0_in, z1_in, 0.65)), Vector3(-6.0, 0.0, 0.0), m_bezel, 125.0)

	# ------------------------------------------------------------------
	# 5. TRIPLE INTERNAL REAR-VIEW MIRRORS (strictly inside glass canopy!)
	# ------------------------------------------------------------------
	if ac_id in ["su35", "su27sm", "mig29smt", "f15ex", "f14d", "a10c"]:
		var u_m := 0.36
		var z_m := lerpf(z0_in, z1_in, u_m)
		var r_m := _sample_arr(roof_ys, u_m)
		var hw_m := _sample_arr(hws_rim, u_m)
		var mw := clampf(hw_m * 0.17, 0.034, 0.068)
		var mh := mw * 0.46
		var my_c := r_m - 0.058
		if my_c > cy + 0.09:
			for mdef in [[0.0, my_c, Vector3(12.0, 0.0, 0.0)], [-hw_m * 0.34, my_c - 0.045, Vector3(10.0, 22.0, -14.0)], [hw_m * 0.34, my_c - 0.045, Vector3(10.0, -22.0, 14.0)]]:
				var mp := Vector3(float(mdef[0]), float(mdef[1]), z_m)
				var mr: Vector3 = mdef[2]
				_ext_part(det, _u_box, Vector3(mw, mh, 0.010), mp, mr, m_bezel, 130.0)
				_ext_part(det, _u_box, Vector3(mw * 0.86, mh * 0.78, 0.004), mp + Vector3(0.0, 0.0, 0.006), mr, m_mirror, 130.0)

	# ------------------------------------------------------------------
	# 6. RICH AFT TURTLEDECK & CANOPY MECHANISM BAY BEHIND SEAT!
	# ------------------------------------------------------------------
	var u_aft := 0.84 if is_tandem else 0.78
	var z_aft := lerpf(z0_in, z1_in, u_aft)
	var hw_a := _sample_arr(hws_rim, u_aft)
	var r_a := _sample_arr(roof_ys, u_aft)
	var bh_w := clampf(hw_a * 1.48, 0.18, 0.56)
	var bh_h := clampf(minf(headroom * 0.44, (r_a - 0.065) - floor_y), 0.065, 0.24)
	# Ribbed structural rear pressure bulkhead in authentic interior color
	_ext_part(det, _u_box, Vector3(bh_w, bh_h, 0.042), Vector3(0.0, floor_y + bh_h * 0.46, z_aft), Vector3(12.0, 0.0, 0.0), m_panel, 185.0)
	for rib_f in [-0.36, -0.14, 0.14, 0.36]:
		_ext_part(det, _u_box, Vector3(0.012, bh_h * 0.90, 0.052), Vector3(bh_w * rib_f, floor_y + bh_h * 0.46, z_aft), Vector3(12.0, 0.0, 0.0), m_sill, 145.0)

	# Sloped aft electronics & canopy-actuator turtledeck (z_aft .. z1_in - 0.04)
	var deck_l := maxf(0.14, (z1_in - 0.04) - z_aft)
	var deck_z := z_aft + deck_l * 0.50
	var hw_dk := _sample_arr(hws_rim, clampf(u_aft + 0.09, 0.0, 0.96))
	var r_dk := _sample_arr(roof_ys, clampf(u_aft + 0.09, 0.0, 0.96))
	var deck_w := clampf(hw_dk * 1.38, 0.14, 0.48)
	var deck_y := minf(floor_y + bh_h * 0.62, r_dk - 0.065)
	_ext_part(det, _u_box, Vector3(deck_w, 0.016, deck_l), Vector3(0.0, deck_y - 0.008, deck_z), Vector3(-6.0, 0.0, 0.0), m_glare, 175.0)
	_ext_part(det, _u_plane, Vector3(deck_w * 0.92, 1.0, deck_l * 0.90), Vector3(0.0, deck_y + 0.003, deck_z), Vector3(-6.0, 0.0, 0.0), m_bay, 165.0)

	var a_clr := maxf(0.018, (r_dk - 0.042) - deck_y)
	# Twin aviation oxygen / nitrogen pressure bottles (sky-blue RU / olive-green US!) in steel clamps
	var bot_r := clampf(minf(deck_w * 0.088, a_clr * 0.38), 0.011, 0.028)
	var bot_l := clampf(deck_l * 0.50, 0.08, 0.24)
	for sx in [-1.0, 1.0]:
		var bx: float = float(sx) * deck_w * 0.27
		_ext_part(det, _u_cyl, Vector3(bot_r * 2.0, bot_l, bot_r * 2.0), Vector3(bx, deck_y + bot_r, deck_z - deck_l * 0.04), Vector3(84.0, 0.0, 0.0), m_o2, 150.0)
		for strap_o in [-bot_l * 0.26, bot_l * 0.26]:
			_ext_part(det, _u_cyl8, Vector3(bot_r * 2.18, 0.012, bot_r * 2.18), Vector3(bx, deck_y + bot_r, deck_z - deck_l * 0.04 + strap_o), Vector3(84.0, 0.0, 0.0), m_alu, 115.0)

	# Bright aviation-orange flight data recorder / ELT beacon capsule (instant real-world fighter accent!)
	var fdr_s := clampf(minf(deck_w * 0.16, a_clr * 0.50), 0.016, 0.042)
	_ext_part(det, _u_cyl, Vector3(fdr_s, fdr_s * 1.45, fdr_s), Vector3(deck_w * 0.09, deck_y + fdr_s * 0.52, deck_z + deck_l * 0.16), Vector3(0.0, 12.0, 90.0), m_fdr_org, 155.0)
	# Ribbed aluminum ECS / avionics computer unit next to FDR
	_ext_part(det, _u_box, Vector3(deck_w * 0.24, fdr_s * 0.72, bot_l * 0.55), Vector3(-deck_w * 0.09, deck_y + fdr_s * 0.36, deck_z + deck_l * 0.12), Vector3(-5.0, 0.0, 0.0), m_bezel, 145.0)
	_ext_part(det, _u_box, Vector3(deck_w * 0.20, fdr_s * 0.18, bot_l * 0.48), Vector3(-deck_w * 0.09, deck_y + fdr_s * 0.75, deck_z + deck_l * 0.12), Vector3(-5.0, 0.0, 0.0), m_alu, 125.0)

	# Chrome telescopic hydraulic canopy-lift actuator strut + twin black hinge arms (aft on all except F-35!)
	if ac_id != "f35":
		var act_l := clampf(deck_l * 0.78, 0.12, 0.42)
		var act_r := clampf(minf(0.016, a_clr * 0.28), 0.008, 0.018)
		_ext_part(det, _u_cyl, Vector3(act_r * 1.45, act_l * 0.54, act_r * 1.45), Vector3(0.0, deck_y + act_r * 1.1, deck_z + act_l * 0.16), Vector3(80.0, 0.0, 0.0), m_bezel, 160.0)
		_ext_part(det, _u_cyl, Vector3(act_r * 0.92, act_l * 0.56, act_r * 0.92), Vector3(0.0, deck_y + act_r * 1.4, deck_z - act_l * 0.18), Vector3(80.0, 0.0, 0.0), m_chrome, 165.0)
		for sx in [-1.0, 1.0]:
			_ext_part(det, _u_box, Vector3(0.012, act_r * 1.1, act_l * 0.48), Vector3(sx * deck_w * 0.39, deck_y + act_r * 0.9, deck_z + act_l * 0.12), Vector3(-12.0, sx * -6.0, 0.0), m_bezel, 140.0)
	# Aft ECS corrugated ducting hose + cable bundles
	_ext_part(det, _u_cyl8, Vector3(0.012, deck_w * 0.84, 0.012), Vector3(0.0, deck_y + 0.010, z_aft + 0.045), Vector3(0.0, 0.0, 90.0), m_cable_blk, 120.0)
	_ext_part(det, _u_cyl8, Vector3(0.006, deck_w * 0.78, 0.006), Vector3(0.0, deck_y + 0.010, z_aft + 0.068), Vector3(0.0, 0.0, 90.0), m_cable_org, 115.0)
	_ext_part(det, _u_box, Vector3(deck_w * 0.76, 0.008, 0.018), Vector3(0.0, floor_y + bh_h * 0.88, z_aft - 0.018), Vector3(12.0, 0.0, 0.0), m_hazard, 140.0)

