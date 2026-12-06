class_name NavalManager
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 3.0 — LIVE NAVAL FLEET MANAGER (180x180 KM RANDOM THEATER)
# Real GPL FlightGear warships (Corvettes, Frigates, Stealth Ships, Cruisers)
# sailing wide meandering rivers (passing cleanly under 28m cable-stayed
# bridges!), Northern Delta Inland Bay & Southern Persian Gulf!
# - Animated Kelvin V-wakes & bow spray foam (1 quad per ship)
# - Real Poly Haven CC0 marine steel + native UV textures + waterline rust
# - Spinning 3D radar arrays, tracking naval guns, shipborne VLS SAMs & CIWS
# - Progressive scorch/ember battle damage & realistic listing/sinking physics!
# ============================================================================

const RIG_PATH := "res://assets/models/naval/naval_rig.json"

var fleet: Array = []
var _rig: Dictionary = {}
var _ship_shader: Shader
var _wake_shader: Shader
var _mesh_cache: Dictionary = {}
var _shared_tex: Dictionary = {}
var _time: float = 0.0


func _load_shared_assets() -> void:
	if _ship_shader == null:
		_ship_shader = load("res://shaders/naval_ship_pbr.gdshader") as Shader
	if _wake_shader == null:
		_wake_shader = load("res://shaders/naval_wake.gdshader") as Shader
	if _rig.is_empty() and FileAccess.file_exists(RIG_PATH):
		var f := FileAccess.open(RIG_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_rig = parsed
			f.close()
	var tex_defs := {
		"steel_diff": "res://assets/textures/naval/naval_steel_diff.jpg",
		"steel_nor":  "res://assets/textures/naval/naval_steel_nor.jpg",
		"steel_rgh":  "res://assets/textures/naval/naval_steel_rough.jpg",
		"hull_diff":  "res://assets/textures/naval/naval_hull_diff.jpg",
		"hull_nor":   "res://assets/textures/naval/naval_hull_nor.jpg",
		"rust_diff":  "res://assets/textures/naval/naval_rust_diff.jpg",
		"rust_nor":   "res://assets/textures/naval/naval_rust_nor.jpg",
	}
	for k in tex_defs.keys():
		if not _shared_tex.has(k):
			_shared_tex[k] = load(String(tex_defs[k])) as Texture2D


func _get_ship_mesh(model_id: String) -> Mesh:
	if _mesh_cache.has(model_id):
		return _mesh_cache[model_id] as Mesh
	var entry: Dictionary = _rig.get(model_id, {})
	var mp := String(entry.get("mesh", ""))
	var m: Mesh = (load(mp) as Mesh) if (not mp.is_empty() and ResourceLoader.exists(mp)) else null
	if m == null:
		var fb := BoxMesh.new(); fb.size = Vector3(14.0, 12.0, 80.0)
		m = fb
	_mesh_cache[model_id] = m
	return m


func _make_ship_mat(model_id: String, faction: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _ship_shader
	var entry: Dictionary = _rig.get(model_id, {})
	var ntex_p := String(entry.get("native_tex", ""))
	var ntex: Texture2D = (load(ntex_p) as Texture2D) if (not ntex_p.is_empty() and ResourceLoader.exists(ntex_p)) else null
	if ntex != null:
		sm.set_shader_parameter("native_tex", ntex)
		sm.set_shader_parameter("has_native_tex", 1.0)
	else:
		sm.set_shader_parameter("native_tex", _shared_tex.get("hull_diff", null))
		sm.set_shader_parameter("has_native_tex", 0.0)
	for k in ["steel_diff", "steel_nor", "steel_rgh", "hull_diff", "hull_nor", "rust_diff", "rust_nor"]:
		if _shared_tex.get(k, null) != null:
			sm.set_shader_parameter(k, _shared_tex[k])
	sm.set_shader_parameter("faction_id", 0.0 if faction == "RU" else 1.0)
	sm.set_shader_parameter("damage_frac", 0.0)
	sm.set_shader_parameter("ship_len", float(entry.get("length", 120.0)))
	sm.set_shader_parameter("mast_h", float(entry.get("mast_y", 22.0)))
	return sm


func clear_fleet() -> void:
	fleet.clear()
	_time = 0.0


func build_ship_visual_only(parent: Node3D, model_id: String, faction: String, scale_mul: float = 1.0) -> Dictionary:
	# Helper also usable in visual verification close-up sheets!
	_load_shared_assets()
	var entry: Dictionary = _rig.get(model_id, {})
	var slen := float(entry.get("length", 100.0))
	var sbeam := float(entry.get("beam", 15.0))
	var mast_y := float(entry.get("mast_y", 20.0))

	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_mul
	parent.add_child(root)

	var hull_piv := Node3D.new()
	hull_piv.name = "HullPivot"
	root.add_child(hull_piv)

	var smat := _make_ship_mat(model_id, faction)
	var hmi := MeshInstance3D.new()
	hmi.name = "ShipHull"
	hmi.mesh = _get_ship_mesh(model_id)
	hmi.material_override = smat
	hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hmi.visibility_range_end = 42000.0
	hull_piv.add_child(hmi)

	# Animated spinning 3D naval search radar atop main mast!
	var rp: Array = entry.get("radar_pos", [0.0, mast_y * 0.78, -slen * 0.08])
	var radar_piv := Node3D.new()
	radar_piv.position = Vector3(float(rp[0]), minf(mast_y - 0.6, float(rp[1])), float(rp[2]))
	hull_piv.add_child(radar_piv)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.84, 0.85, 0.86) if faction == "US" else Color(0.62, 0.66, 0.70)
	rmat.metallic = 0.65; rmat.roughness = 0.34
	var rbar := MeshInstance3D.new()
	var rbm := BoxMesh.new(); rbm.size = Vector3(clampf(sbeam * 0.42, 4.2, 8.2), 1.15, 0.85)
	rbar.mesh = rbm; rbar.material_override = rmat
	rbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rbar.visibility_range_end = 14000.0
	radar_piv.add_child(rbar)

	# Rotating forward dual-purpose naval gun turret / CIWS mount + flash node!
	var gp: Array = entry.get("gun_fwd_pos", [0.0, minf(8.5, mast_y * 0.28), -slen * 0.33])
	var turret_piv := Node3D.new()
	turret_piv.position = Vector3(float(gp[0]), float(gp[1]), float(gp[2]))
	hull_piv.add_child(turret_piv)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.42, 0.45, 0.48) if faction == "US" else Color(0.28, 0.32, 0.37)
	gmat.metallic = 0.45; gmat.roughness = 0.44
	var th := MeshInstance3D.new()
	var thm := BoxMesh.new(); thm.size = Vector3(1.85, 1.35, 2.35)
	th.mesh = thm; th.material_override = gmat; th.visibility_range_end = 10000.0
	turret_piv.add_child(th)
	var guns_piv := Node3D.new(); guns_piv.position = Vector3(0.0, 0.22, -1.05)
	turret_piv.add_child(guns_piv)
	var brl := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 0.11; bm.bottom_radius = 0.17; bm.height = 4.2; bm.radial_segments = 8
	brl.mesh = bm; brl.material_override = gmat; brl.rotation_degrees.x = 90.0; brl.position = Vector3(0.0, 0.0, -2.0)
	brl.visibility_range_end = 10000.0
	guns_piv.add_child(brl)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.90, 0.42); fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.72, 0.18); fmat.emission_energy_multiplier = 9.0
	var flash_mi := MeshInstance3D.new()
	var fsm := SphereMesh.new(); fsm.radius = 1.4; fsm.height = 3.6
	flash_mi.mesh = fsm; flash_mi.material_override = fmat
	flash_mi.rotation_degrees.x = 90.0; flash_mi.position = Vector3(0.0, 0.0, -5.8)
	flash_mi.visible = false; flash_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guns_piv.add_child(flash_mi)

	# Subtle red/green maritime port/starboard bridge navigation lights (crisp atmosphere!)
	for side_def in [[-1.0, Color(1.0, 0.20, 0.14)], [1.0, Color(0.18, 1.0, 0.38)]]:
		var nl := MeshInstance3D.new()
		var nlm := SphereMesh.new(); nlm.radius = 0.55; nlm.height = 1.1; nlm.radial_segments = 6; nlm.rings = 4
		var nmat := StandardMaterial3D.new()
		var nc: Color = side_def[1]
		nmat.albedo_color = nc; nmat.emission_enabled = true; nmat.emission = nc; nmat.emission_energy_multiplier = 4.5
		nl.mesh = nlm; nl.material_override = nmat
		nl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nl.position = Vector3(float(side_def[0]) * sbeam * 0.44, minf(mast_y * 0.48, 13.5), -slen * 0.10)
		nl.visibility_range_end = 9000.0
		hull_piv.add_child(nl)

	# Animated Kelvin V-wake & bow foam ribbon riding flat on ocean surface (y = 0.26m)!
	var wake_mat := ShaderMaterial.new()
	wake_mat.shader = _wake_shader
	wake_mat.set_shader_parameter("speed_factor", 1.0)
	var wake_mi := MeshInstance3D.new()
	wake_mi.name = "NavalWake"
	var wpm := PlaneMesh.new()
	var wake_len := slen * 2.85
	var wake_w := maxf(sbeam * 3.8, 52.0)
	wpm.size = Vector2(wake_w, wake_len)
	wake_mi.mesh = wpm
	wake_mi.material_override = wake_mat
	wake_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake_mi.position = Vector3(0.0, 0.28, -slen * 0.54 + wake_len * 0.5)
	wake_mi.visibility_range_end = 28000.0
	root.add_child(wake_mi)

	return {
		"root": root,
		"hull_piv": hull_piv,
		"ship_mat": smat,
		"wake_mat": wake_mat,
		"wake_mi": wake_mi,
		"radar_node": radar_piv,
		"turret_node": turret_piv,
		"guns_node": guns_piv,
		"flash_node": flash_mi,
		"length": slen,
		"beam": sbeam,
		"mast_y": mast_y,
	}


func spawn_fleet(world_root: Node3D, ground_targets: Array, is_sandbox: bool, map_seed: int) -> Array:
	clear_fleet()
	if is_sandbox:
		return fleet
	_load_shared_assets()

	var rng := RandomNumberGenerator.new()
	rng.seed = (map_seed * 2654435761 + 918273) if map_seed != 0 else 551923

	var bay_x := WorldBuilder._river_params2.z
	var bay_z := WorldBuilder._river_params2.w
	var n_side := WorldBuilder._port_north_side
	# Keep bay patrol center shifted gently away from Northern Port piers!
	var bay_cx := bay_x - n_side * 650.0
	var gz_mid := WorldBuilder._dune_params.z
	var est_x := WorldBuilder.main_river_x(gz_mid)

	# 10 Live Sailing Warships (5 RU + 5 US/UA Coalition):
	# - River ships strictly use mast_y <= 22.6m (clears ALL 28m cable-stayed bridges safely!)
	# - Heavy Guided-Missile Cruisers (mast_y 31..33m) patrol the wide open Persian Gulf!
	var specs := [
		# --- 4 River & Estuary Corvettes (sail under cable-stayed bridges!) ---
		{
			"fac": "RU", "class": "corvette", "tag": "[КОРВЕТ]", "model": "corvette_psc9",
			"name": "МРК пр. 21631 «Буян-М»", "hp": 360.0, "spd": 16.5, "hit_r": 32.0,
			"mode": "river", "z_min": -24500.0, "z_max": -2500.0, "z_cur": rng.randf_range(-21000.0, -6000.0),
			"dir": 1.0, "lane": -95.0, "sam_id": "torm2", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "RU", "class": "corvette", "tag": "[КОРВЕТ]", "model": "frigate_ffg7", "scale": 0.76,
			"name": "Корвет «Стерегущий»", "hp": 430.0, "spd": 15.5, "hit_r": 36.0,
			"mode": "river", "z_min": -9000.0, "z_max": 16500.0, "z_cur": rng.randf_range(-4000.0, 11000.0),
			"dir": -1.0, "lane": -115.0, "sam_id": "torm2", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "US", "class": "corvette", "tag": "[КОРВЕТ]", "model": "frigate_ffg7", "scale": 0.76,
			"name": "Корвет «Гетман Мазепа»", "hp": 430.0, "spd": 16.0, "hit_r": 36.0,
			"mode": "river", "z_min": -14500.0, "z_max": 11500.0, "z_cur": rng.randf_range(-9000.0, 7000.0),
			"dir": 1.0, "lane": 105.0, "sam_id": "crotale", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "US", "class": "corvette", "tag": "[КОРВЕТ]", "model": "corvette_psc9",
			"name": "Корвет «Циклон» (PC-9)", "hp": 360.0, "spd": 17.0, "hit_r": 32.0,
			"mode": "river", "z_min": 6500.0, "z_max": 29500.0, "z_cur": rng.randf_range(10000.0, 25000.0),
			"dir": -1.0, "lane": 110.0, "sam_id": "crotale", "has_sam": true, "has_gun": true,
		},
		# --- 2 Guided-Missile Frigates (1 lower river/estuary, 1 Northern Bay) ---
		{
			"fac": "RU", "class": "frigate", "tag": "[ФРЕГАТ]", "model": "frigate_ffg7",
			"name": "Фрегат «Адм. Григорович»", "hp": 640.0, "spd": 13.5, "hit_r": 46.0,
			"mode": "river", "z_min": 15000.0, "z_max": 35500.0, "z_cur": rng.randf_range(19000.0, 32000.0),
			"dir": 1.0, "lane": -120.0, "sam_id": "bukm2", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "US", "class": "frigate", "tag": "[ФРЕГАТ]", "model": "frigate_ffg7",
			"name": "Фрегат «Oliver H. Perry»", "hp": 640.0, "spd": 13.5, "hit_r": 46.0,
			"mode": "bay", "cx": bay_cx, "cz": bay_z, "rx": 1850.0, "rz": 1350.0,
			"ang": rng.randf_range(0.0, TAU), "ang_spd": 0.0068, "sam_id": "irist", "has_sam": true, "has_gun": true,
		},
		# --- 2 Stealth-Mast Warships (1 Northern Bay, 1 Gulf flank) ---
		{
			"fac": "RU", "class": "warship", "tag": "[КОРАБЛЬ]", "model": "warship_lpd17",
			"name": "БДК «Иван Грен»", "hp": 760.0, "spd": 11.5, "hit_r": 50.0,
			"mode": "bay", "cx": bay_cx, "cz": bay_z, "rx": 2450.0, "rz": 1750.0,
			"ang": rng.randf_range(0.0, TAU) + PI, "ang_spd": -0.0052, "sam_id": "pantsir", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "US", "class": "warship", "tag": "[КОРАБЛЬ]", "model": "warship_lpd17",
			"name": "УДК «San Antonio» (LPD-17)", "hp": 780.0, "spd": 11.5, "hit_r": 50.0,
			"mode": "gulf", "cx": clampf(est_x + 11500.0, -24000.0, 28000.0), "cz": gz_mid + 6800.0,
			"rx": 6400.0, "rz": 2100.0, "ang": rng.randf_range(0.0, TAU), "ang_spd": 0.0028, "sam_id": "nasams", "has_sam": true, "has_gun": true,
		},
		# --- 2 Heavy Guided-Missile Cruisers (open Southern Persian Gulf flagships!) ---
		{
			"fac": "RU", "class": "cruiser", "tag": "[КРЕЙСЕР]", "model": "cruiser_cg47",
			"name": "РКР «Варяг» (пр. 1164)", "hp": 1150.0, "spd": 12.0, "hit_r": 62.0,
			"mode": "gulf", "cx": clampf(est_x - 13500.0, -30000.0, 22000.0), "cz": gz_mid + 9600.0,
			"rx": 8200.0, "rz": 2600.0, "ang": rng.randf_range(0.0, TAU), "ang_spd": 0.0022, "sam_id": "s300", "has_sam": true, "has_gun": true,
		},
		{
			"fac": "US", "class": "cruiser", "tag": "[КРЕЙСЕР]", "model": "cruiser_cg57",
			"name": "Крейсер «Lake Champlain» (CG-57)", "hp": 1180.0, "spd": 12.2, "hit_r": 62.0,
			"mode": "gulf", "cx": clampf(est_x + 15000.0, -22000.0, 30000.0), "cz": gz_mid + 12200.0,
			"rx": 8600.0, "rz": 2800.0, "ang": rng.randf_range(0.0, TAU) + 1.5, "ang_spd": -0.0021, "sam_id": "patriot", "has_sam": true, "has_gun": true,
		},
	]

	var grp := Node3D.new()
	grp.name = "NavalFleet"
	world_root.add_child(grp)

	for i in range(specs.size()):
		var sd: Dictionary = specs[i]
		var fac := String(sd["fac"])
		var mid := String(sd["model"])
		var sc_m := float(sd.get("scale", 1.0))
		var vis := build_ship_visual_only(grp, mid, fac, sc_m)
		var root: Node3D = vis["root"]
		root.name = "Warship_%d_%s" % [i, mid]

		var sam_spec := GroundBuilder.find_sam_spec(fac, String(sd.get("sam_id", "torm2" if fac == "RU" else "irist")))
		var pos_yaw := _eval_nav_pose(sd)
		var p3: Vector3 = pos_yaw["pos"]
		var yaw: float = float(pos_yaw["yaw"])
		root.position = p3
		root.rotation.y = yaw

		var ship_entry := {
			"faction": fac,
			"kind": "SHIP",
			"ship_class": String(sd["class"]),
			"model_id": mid,
			"tag": String(sd["tag"]),
			"name": String(sd["name"]),
			"pos": p3 + Vector3(0.0, float(vis["mast_y"]) * 0.32, 0.0),
			"node": root,
			"hull_piv": vis["hull_piv"],
			"ship_mat": vis["ship_mat"],
			"wake_mat": vis["wake_mat"],
			"wake_mi": vis["wake_mi"],
			"turret_node": vis["turret_node"],
			"guns_node": vis["guns_node"],
			"radar_node": vis["radar_node"],
			"flash_node": vis["flash_node"],
			"flash_t": 0.0,
			"muzzles": [Vector3(0.0, 0.0, -5.6)],
			"barrel_idx": 0,
			"long_slots": [],
			"short_slots": [],
			"sam_spec": sam_spec,
			"ai_ammo": 8 if String(sd["class"]) == "cruiser" else (6 if String(sd["class"]) in ["frigate", "warship"] else 4),
			"yaw": yaw,
			"pitch": 0.28,
			"hull_yaw": yaw,
			"hp": float(sd["hp"]),
			"max_hp": float(sd["hp"]),
			"hit_radius": float(sd["hit_r"]),
			"length": float(vis["length"]) * sc_m,
			"beam": float(vis["beam"]) * sc_m,
			"mast_y": float(vis["mast_y"]) * sc_m,
			"alive": true,
			"sinking": false,
			"sink_t": 0.0,
			"sink_roll_dir": 1.0 if (i % 2 == 0) else -1.0,
			"sink_pitch_dir": 1.0 if ((i / 2) % 2 == 0) else -1.0,
			"sink_smoke_cd": 0.0,
			"bob_phase": rng.randf_range(0.0, TAU),
			"sam_cd": rng.randf_range(8.0, 15.0),
			"gun_cd": rng.randf_range(0.25, 0.9),
			"burst_rem": 0,
			"burst_pause": 0.0,
			"flak_cd": rng.randf_range(3.0, 6.0),
			"track_pos": Vector3.ZERO,
			"target_jet": null,
			"is_player_sam": false,
			"nav": sd,
		}
		fleet.append(ship_entry)
		ground_targets.append(ship_entry)
	return fleet


func _eval_river_x(z: float, lane: float) -> float:
	var mrx := WorldBuilder.main_river_x(z)
	var mhw := WorldBuilder.main_river_hw(z)
	# Funnel gently toward river center when passing under cable-stayed bridges (232m clear channel!)
	var funnel := 1.0
	for br in WorldBuilder.BRIDGE_POINTS:
		var bp: Vector3 = br[0]
		var dz := absf(z - bp.z)
		if dz < 950.0 and absf(bp.x - mrx) < mhw * 1.1:
			funnel = minf(funnel, clampf((dz - 180.0) / 770.0, 0.22, 1.0))
	var safe_off := clampf(lane * funnel, -mhw * 0.28, mhw * 0.28)
	return mrx + safe_off


func _eval_nav_pose(sd: Dictionary) -> Dictionary:
	var mode := String(sd["mode"])
	if mode == "river":
		var z := float(sd["z_cur"])
		var dir := float(sd["dir"])
		var lane := float(sd["lane"])
		var x := _eval_river_x(z, lane)
		var z_ahead := z + dir * 90.0
		var x_ahead := _eval_river_x(z_ahead, lane)
		var dx := x_ahead - x
		var dz := z_ahead - z
		# Local -Z is ship forward bow!
		var yaw := atan2(-dx, -dz)
		return {"pos": Vector3(x, 0.0, z), "yaw": yaw}
	else:
		# Smooth elliptical patrol inside Northern Delta Bay or open Persian Gulf!
		var ang := float(sd["ang"])
		var aspd := float(sd["ang_spd"])
		var cx := float(sd["cx"]); var cz := float(sd["cz"])
		var rx := float(sd["rx"]); var rz := float(sd["rz"])
		var x := cx + cos(ang) * rx
		var z := cz + sin(ang) * rz
		# For open Gulf, guarantee ship stays strictly >= 2,400m seaward of undulating coastline!
		if mode == "gulf":
			var min_z := WorldBuilder.gulf_coast_z(x) + 2600.0
			if z < min_z:
				z = min_z
		var da := 0.05 if aspd >= 0.0 else -0.05
		var xn := cx + cos(ang + da) * rx
		var zn := cz + sin(ang + da) * rz
		if mode == "gulf":
			zn = maxf(zn, WorldBuilder.gulf_coast_z(xn) + 2600.0)
		var yaw := atan2(-(xn - x), -(zn - z))
		return {"pos": Vector3(x, 0.0, z), "yaw": yaw}


func step_fleet(dt: float, vfx = null) -> void:
	if fleet.is_empty():
		return
	_time += dt
	for sh_raw in fleet:
		var sh: Dictionary = sh_raw
		var root: Node3D = sh.get("node", null)
		if root == null or not is_instance_valid(root):
			continue
		var hull_piv: Node3D = sh.get("hull_piv", null)
		var smat: ShaderMaterial = sh.get("ship_mat", null)
		var wmat: ShaderMaterial = sh.get("wake_mat", null)
		var alive := bool(sh.get("alive", false))

		if alive:
			var nav: Dictionary = sh["nav"]
			var mode := String(nav["mode"])
			if mode == "river":
				var spd := float(nav["spd"])
				var z_next := float(nav["z_cur"]) + float(nav["dir"]) * spd * dt
				var z_min := float(nav["z_min"]); var z_max := float(nav["z_max"])
				if z_next > z_max:
					z_next = z_max; nav["dir"] = -1.0
				elif z_next < z_min:
					z_next = z_min; nav["dir"] = 1.0
				nav["z_cur"] = z_next
			else:
				nav["ang"] = fmod(float(nav["ang"]) + float(nav["ang_spd"]) * dt + TAU, TAU)

			var pose := _eval_nav_pose(nav)
			var p3: Vector3 = pose["pos"]
			var tyaw: float = float(pose["yaw"])
			var cur_yaw := float(sh["hull_yaw"])
			cur_yaw = lerp_angle(cur_yaw, tyaw, clampf(dt * 1.4, 0.0, 1.0))
			sh["hull_yaw"] = cur_yaw
			root.position = p3
			root.rotation.y = cur_yaw
			sh["pos"] = p3 + Vector3(0.0, float(sh["mast_y"]) * 0.30, 0.0)

			# Subtle physical wave pitch/roll bobbing (larger ships steadier!)
			if hull_piv != null:
				var ph := float(sh["bob_phase"])
				var cls := String(sh["ship_class"])
				var r_amp := 0.028 if cls == "corvette" else (0.015 if cls in ["frigate", "warship"] else 0.009)
				var p_amp := r_amp * 0.60
				hull_piv.rotation.z = sin(_time * 0.85 + ph) * r_amp
				hull_piv.rotation.x = cos(_time * 0.62 + ph * 1.3) * p_amp
				hull_piv.position.y = sin(_time * 0.72 + ph) * (0.28 if cls == "corvette" else 0.16)

			# Spin 3D search radar antenna smoothly
			var rdr: Node3D = sh.get("radar_node", null)
			if rdr != null:
				rdr.rotation.y += dt * (2.6 if String(sh["ship_class"]) == "corvette" else 1.75)

			# Progressive scorch/fire damage shader + light battle smoke when hurt (< 65% HP!)
			var dmg_f := clampf(1.0 - (float(sh["hp"]) / maxf(1.0, float(sh["max_hp"]))), 0.0, 1.0)
			if smat != null:
				smat.set_shader_parameter("damage_frac", dmg_f)
			if dmg_f > 0.35 and vfx != null:
				sh["sink_smoke_cd"] = float(sh["sink_smoke_cd"]) - dt
				if float(sh["sink_smoke_cd"]) <= 0.0:
					sh["sink_smoke_cd"] = lerpf(0.85, 0.30, dmg_f)
					var sp_p := p3 + Vector3(randf_range(-4.0, 4.0), float(sh["mast_y"]) * 0.36, randf_range(-10.0, 10.0))
					vfx.spawn_smoke(sp_p, Color(0.11, 0.10, 0.10, 0.72), 4.5 + dmg_f * 5.0, 5.5, Vector3(0.0, 7.5, 0.0))
		else:
			# Dramatic sinking physics: progressive list/roll + pitch dip + rising smoke until submerged!
			if not bool(sh.get("sinking", false)):
				sh["sinking"] = true
				sh["sink_t"] = 0.0
				root.visible = true # keep visible while sinking (main.gd hides destroyed land units!)
				if smat != null:
					smat.set_shader_parameter("damage_frac", 1.0)
			var st := float(sh["sink_t"]) + dt
			sh["sink_t"] = st
			if st < 24.0:
				var f := clampf(st / 24.0, 0.0, 1.0)
				var f2 := f * f
				if hull_piv != null:
					hull_piv.rotation.z = float(sh["sink_roll_dir"]) * lerpf(0.0, 0.72, pow(f, 0.78))
					hull_piv.rotation.x = float(sh["sink_pitch_dir"]) * lerpf(0.0, 0.36, f)
					hull_piv.position.y = -f2 * (float(sh["mast_y"]) + 16.0)
				if wmat != null:
					wmat.set_shader_parameter("speed_factor", maxf(0.0, 1.0 - f * 2.5))
				var wmi: MeshInstance3D = sh.get("wake_mi", null)
				if wmi != null and f > 0.78:
					wmi.visible = false
				if vfx != null and f < 0.72:
					sh["sink_smoke_cd"] = float(sh["sink_smoke_cd"]) - dt
					if float(sh["sink_smoke_cd"]) <= 0.0:
						sh["sink_smoke_cd"] = 0.28
						var sp2 := root.position + Vector3(randf_range(-8.0, 8.0), maxf(1.5, (1.0 - f) * 9.0), randf_range(-16.0, 16.0))
						vfx.spawn_smoke(sp2, Color(0.09, 0.08, 0.08, 0.80), 8.5, 6.2, Vector3(0.0, 10.5, 0.0))
			else:
				root.visible = false
