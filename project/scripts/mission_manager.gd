class_name MissionManager
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 3.0 — PROCEDURAL COMBINED MULTI-OBJECTIVE OPERATION GENERATOR
# Composes 100% random, combined 1..3-task military operations dynamically on
# top of the current seeded 180x180 km random map (cities, ports, 3 refineries,
# and live cable-stayed river bridges!). Ready for Stage 2 Naval & Stage 4 Urban.
# ============================================================================

const ATOM_KINDS := [
	"AIR",
	"INTERCEPT",
	"SAM",
	"TANK",
	"CONVOY",
	"INFRA",
	"BRIDGE",
	"NAVAL",
	"URBAN",
]

# Gender-matched Russian codename pairs for crisp authentic operation names!
const _ADJ_M := [
	"ПЕСЧАНЫЙ", "ЖЕЛЕЗНЫЙ", "СТАЛЬНОЙ", "ОГНЕННЫЙ", "СТЕПНОЙ", "СОЛНЕЧНЫЙ",
	"ЧЁРНЫЙ", "ГРОЗОВОЙ", "РАСКАЛЁННЫЙ", "БЫСТРЫЙ", "ПУСТЫННЫЙ", "СЕВЕРНЫЙ",
	"ЮЖНЫЙ", "ТИХИЙ", "БАГРОВЫЙ", "ВОСТОЧНЫЙ",
]
const _NOUN_M := [
	"МОЛОТ", "ВИХРЬ", "ГРОМ", "СОКОЛ", "ЩИТ", "КЛИНОК", "МИРАЖ",
	"БАРХАН", "ШКВАЛ", "КУЛАК", "ПРОРЫВ", "УДАР", "ЗАСЛОН", "КАПКАН",
	"ЯСТРЕБ", "САМУМ",
]
const _ADJ_F := [
	"СТАЛЬНАЯ", "ОГНЕННАЯ", "ПЕСЧАНАЯ", "ГРОЗОВАЯ", "ПУСТЫННАЯ", "БЫСТРАЯ",
	"ЖЕЛЕЗНАЯ", "БАГРОВАЯ", "СОЛНЕЧНАЯ", "ЮЖНАЯ",
]
const _NOUN_F := [
	"БУРЯ", "СТРЕЛА", "МОЛНИЯ", "ВОЛНА", "ДУГА", "ЗАРЯ", "КОБРА", "ОСАДА",
	"ЛАВИНА", "КОРОНА",
]
const _SECTORS := ["А", "Б", "В", "Г", "Д", "К", "М", "Н", "Р", "С"]

const _ATOM_META := {
	"AIR":       {"tag": "ВОЗДУХ",   "col": Color(0.32, 0.86, 1.00)},
	"INTERCEPT": {"tag": "ПЕРЕХВАТ", "col": Color(1.00, 0.44, 0.30)},
	"SAM":       {"tag": "SEAD",     "col": Color(1.00, 0.58, 0.20)},
	"TANK":      {"tag": "ШТУРМ",    "col": Color(0.38, 0.96, 0.54)},
	"CONVOY":    {"tag": "КОЛОННА",  "col": Color(0.98, 0.80, 0.24)},
	"INFRA":     {"tag": "НПЗ",      "col": Color(1.00, 0.64, 0.16)},
	"BRIDGE":    {"tag": "МОСТ",     "col": Color(0.76, 0.68, 1.00)},
	"NAVAL":     {"tag": "ФЛОТ",     "col": Color(0.18, 0.90, 0.98)},
	"URBAN":     {"tag": "ГОРОД",    "col": Color(1.00, 0.68, 0.22)},
}

var rng := RandomNumberGenerator.new()
var current: Dictionary = {}
var completed_count: int = 0
var next_mission_cd: float = -1.0
var _last_sig: String = ""
var _last_city: String = ""


func _init() -> void:
	rng.randomize()


func _roll_codename() -> String:
	var sec := "%s-%d" % [String(_SECTORS[rng.randi() % _SECTORS.size()]), rng.randi_range(1, 9)]
	if rng.randf() < 0.62:
		return "«%s %s» [%s]" % [
			String(_ADJ_M[rng.randi() % _ADJ_M.size()]),
			String(_NOUN_M[rng.randi() % _NOUN_M.size()]),
			sec,
		]
	return "«%s %s» [%s]" % [
		String(_ADJ_F[rng.randi() % _ADJ_F.size()]),
		String(_NOUN_F[rng.randi() % _NOUN_F.size()]),
		sec,
	]


func _pick_city(player_faction: String, prefer_enemy_half: bool, exclude: Array) -> Array:
	var cities: Array = WorldBuilder.CITY_SPECS
	if cities.is_empty():
		return ["Сектор Центр", 0.0, 0.0, 1500.0, 2, 100.0, "metropolis"]
	var best: Array = cities[rng.randi() % cities.size()]
	for _try in range(14):
		var cand: Array = cities[rng.randi() % cities.size()]
		var nm := String(cand[0])
		if nm in exclude or nm == _last_city:
			continue
		var cx := float(cand[1]); var cz := float(cand[2])
		var rx := WorldBuilder.main_river_x(cz)
		var good_side := true
		if prefer_enemy_half:
			good_side = (cx >= rx - 8000.0) if player_faction == "RU" else (cx <= rx + 8000.0)
		best = cand
		if good_side:
			return cand
	return best


func _pick_refinery(player_faction: String) -> Array:
	var refs: Array = WorldBuilder.REFINERY_META
	if refs.is_empty():
		return ["НПЗ Центр", 10000.0, 10000.0, "US" if player_faction == "RU" else "RU"]
	var enemy_refs: Array = []
	for r in refs:
		if String(r[3]) != player_faction:
			enemy_refs.append(r)
	var src: Array = enemy_refs if not enemy_refs.is_empty() else refs
	return src[rng.randi() % src.size()]


func _pick_bridge() -> Array:
	var brs: Array = WorldBuilder.BRIDGE_POINTS
	if not brs.is_empty():
		return brs[rng.randi() % brs.size()]
	# Preview fallback before bridges exist: pick central river crossing point
	var bz := rng.randf_range(-12000.0, 12000.0)
	return [Vector3(WorldBuilder.main_river_x(bz), 28.0, bz), 900.0]


func roll_preview(player_faction: String, seed_override: int = 0, role: String = "pilot") -> Dictionary:
	if seed_override != 0:
		rng.seed = seed_override
	var enemy_fac := "US" if player_faction == "RU" else "RU"

	# Decide how many sub-objectives to combine (~84% COMBINED 2..3 tasks, ~16% intense 1-task blitz!)
	var task_count := 1
	if role == "sam":
		task_count = 2 if rng.randf() < 0.70 else 1
	else:
		var r_cnt := rng.randf()
		task_count = 3 if r_cnt < 0.36 else (2 if r_cnt < 0.84 else 1)

	# Build randomized distinct combination of objective atoms (avoid repeating last combo signature!)
	var chosen_kinds: Array = []
	for _attempt in range(8):
		chosen_kinds.clear()
		if role == "sam":
			chosen_kinds.append("AIR")
			if task_count >= 2:
				chosen_kinds.append("INTERCEPT")
			break
		if role in ["tank", "infantry"]:
			chosen_kinds.append("URBAN")
			if task_count >= 2:
				chosen_kinds.append("TANK")
			break
		var ground_pool := ["SAM", "TANK", "CONVOY", "INFRA", "BRIDGE", "NAVAL", "URBAN"]
		var air_pool := ["AIR", "INTERCEPT"]
		if task_count == 1:
			var all_p := ["AIR", "INTERCEPT", "SAM", "TANK", "CONVOY", "INFRA", "BRIDGE", "NAVAL", "URBAN"]
			chosen_kinds.append(all_p[rng.randi() % all_p.size()])
		elif task_count == 2:
			# 62% Air+Ground combined, 38% Ground+Ground combined (e.g. SEAD+НПЗ, МОСТ+КОЛОННА, SEAD+ШТУРМ!)
			if rng.randf() < 0.62:
				chosen_kinds.append(ground_pool[rng.randi() % ground_pool.size()])
				chosen_kinds.append(air_pool[rng.randi() % air_pool.size()])
			else:
				var g1: String = ground_pool[rng.randi() % ground_pool.size()]
				ground_pool.erase(g1)
				var g2: String = ground_pool[rng.randi() % ground_pool.size()]
				chosen_kinds.append(g1); chosen_kinds.append(g2)
		else:
			# 3-task Grand Combined Operation: 1 Air + 2 distinct Ground (e.g. SEAD + НПЗ + ВОЗДУХ!)
			var g_a: String = ground_pool[rng.randi() % ground_pool.size()]
			ground_pool.erase(g_a)
			var g_b: String = ground_pool[rng.randi() % ground_pool.size()]
			var a_a: String = air_pool[rng.randi() % air_pool.size()]
			chosen_kinds.append(g_a); chosen_kinds.append(g_b); chosen_kinds.append(a_a)
		var sig := "+".join(chosen_kinds)
		if sig != _last_sig:
			_last_sig = sig
			break

	# Choose primary operational hub city (60% share 1 hot-zone, 40% span 2 adjacent random sectors!)
	var multi_sector := (task_count >= 2 and rng.randf() < 0.42)
	var used_cities: Array = []
	var hub_city := _pick_city(player_faction, true, used_cities)
	var hub_name := String(hub_city[0])
	used_cities.append(hub_name)
	_last_city = hub_name

	var objectives: Array = []
	var total_goal := 0
	var tags: Array = []
	var brief_parts: Array = []
	var first_pos := Vector3.ZERO
	var first_col := Color(1.0, 0.78, 0.24)

	for oi in range(chosen_kinds.size()):
		var kind := String(chosen_kinds[oi])
		var meta: Dictionary = _ATOM_META.get(kind, {"tag": kind, "col": Color(1.0, 0.78, 0.24)})
		var otag := String(meta["tag"])
		var ocol: Color = meta["col"]
		var o_loc := hub_name
		var o_xz := Vector2(float(hub_city[1]), float(hub_city[2]))
		var o_rad := maxf(2600.0, float(hub_city[3]) * 1.45)
		var o_alt := 110.0
		var o_goal := 2
		var o_label := ""
		var is_air := (kind in ["AIR", "INTERCEPT"])

		if oi > 0 and multi_sector and kind in ["SAM", "TANK", "CONVOY"]:
			var alt_c := _pick_city(player_faction, true, used_cities)
			o_loc = String(alt_c[0]); used_cities.append(o_loc)
			o_xz = Vector2(float(alt_c[1]), float(alt_c[2]))
			o_rad = maxf(2600.0, float(alt_c[3]) * 1.45)

		match kind:
			"AIR":
				o_goal = rng.randi_range(2, 4) if task_count == 1 else rng.randi_range(1, 2)
				o_alt = 3200.0; o_rad = 26000.0
				o_label = "Сбить самолёты (%d)" % o_goal
			"INTERCEPT":
				o_goal = rng.randi_range(2, 3) if task_count == 1 else rng.randi_range(1, 2)
				o_alt = 3900.0; o_rad = 34000.0
				o_label = "Перехват целей (%d)" % o_goal
			"SAM":
				o_goal = rng.randi_range(2, 3) if task_count == 1 else rng.randi_range(1, 2)
				o_label = "Подавить ЗРК у «%s»" % o_loc.get_slice(" ", 0)
			"TANK":
				o_goal = rng.randi_range(3, 5) if task_count == 1 else rng.randi_range(2, 3)
				o_label = "Танки у «%s»" % o_loc.get_slice(" ", 0)
			"CONVOY":
				o_goal = rng.randi_range(3, 4) if task_count == 1 else rng.randi_range(2, 3)
				o_label = "Колонна (%s)" % o_loc.get_slice(" ", 0)
			"INFRA":
				var rf := _pick_refinery(player_faction)
				o_loc = String(rf[0])
				o_xz = Vector2(float(rf[1]), float(rf[2]))
				o_rad = 3400.0
				o_goal = rng.randi_range(2, 3) if task_count <= 2 else 2
				o_label = "Удар по %s" % o_loc
			"BRIDGE":
				var br := _pick_bridge()
				var bp: Vector3 = br[0]
				o_loc = "Переправа (%.0f, %.0f км)" % [bp.x / 1000.0, bp.z / 1000.0]
				o_xz = Vector2(bp.x, bp.z)
				o_rad = 3200.0
				o_goal = rng.randi_range(2, 3) if task_count <= 2 else 2
				o_label = "Охрана речного моста"
			"NAVAL":
				var gz_n := WorldBuilder._dune_params.z
				var zone_r := rng.randf()
				if zone_r < 0.42:
					o_loc = "Персидский залив"
					o_xz = Vector2(WorldBuilder.main_river_x(gz_n), gz_n + 9000.0)
				elif zone_r < 0.72:
					o_loc = "Северный лиман"
					o_xz = Vector2(WorldBuilder._river_params2.z, WorldBuilder._river_params2.w)
				else:
					o_loc = "Русло реки"
					o_xz = Vector2(WorldBuilder.main_river_x(0.0), 0.0)
				o_rad = 18000.0
				o_goal = rng.randi_range(2, 3) if task_count == 1 else rng.randi_range(1, 2)
				o_label = "Потопить корабли (%d)" % o_goal
			"URBAN":
				o_goal = rng.randi_range(3, 5)
				o_rad = maxf(2400.0, float(hub_city[3]) * 1.15)
				o_label = "Уличный бой в «%s» (танки/пехота)" % o_loc.get_slice(" ", 0)

		var gy := maxf(0.0, WorldBuilder.terrain_height(o_xz.x, o_xz.y))
		var opos := Vector3(o_xz.x, o_alt if is_air else gy + o_alt, o_xz.y)
		if oi == 0:
			first_pos = opos; first_col = ocol
		tags.append(otag)
		brief_parts.append("%s ×%d" % [otag, o_goal])
		total_goal += o_goal
		objectives.append({
			"id": oi,
			"kind": kind,
			"is_air": is_air,
			"tag": otag,
			"label": o_label,
			"location": o_loc,
			"pos": opos,
			"radius": o_rad,
			"goal": o_goal,
			"progress": 0,
			"done": false,
			"color": ocol,
			"tracked_gt": [],
		})

	# Random tactical mutator (~45% chance!)
	var mut_text := ""
	var bonus_timer := -1.0
	var bonus_score := 0
	var base_score := 2 if task_count == 1 else (4 if task_count == 2 else 6)
	var base_xp := 280 if task_count == 1 else (520 if task_count == 2 else 820)
	var m_roll := rng.randf()
	if m_roll < 0.24:
		var mins := 4 if task_count <= 2 else 5
		bonus_timer = float(mins * 60)
		bonus_score = 2
		mut_text = "⚡ БЛИЦ %dм (+2)" % mins
	elif m_roll < 0.44:
		base_score += 1
		base_xp = int(round(float(base_xp) * 1.35))
		mut_text = "★ ПРИОРИТЕТ ×1.4"

	var codename := _roll_codename()
	var combo_tag := "+".join(tags)
	var combo_title := "ОПЕРАЦИЯ " + codename
	var loc_str := String(objectives[0]["location"])
	if used_cities.size() >= 2:
		loc_str = "%s ↔ %s" % [String(used_cities[0]).get_slice(" ", 0), String(used_cities[1]).get_slice(" ", 0)]

	current = {
		"id": rng.randi(),
		"type": String(chosen_kinds[0]) if task_count == 1 else "COMBINED",
		"kinds": chosen_kinds.duplicate(),
		"codename": codename,
		"stars": task_count,
		"player_faction": player_faction,
		"enemy_faction": enemy_fac,
		"role": role,
		"location": loc_str,
		"pos": first_pos,
		"radius": float(objectives[0]["radius"]),
		"title": combo_title,
		"tag": combo_tag,
		"brief": " · ".join(brief_parts),
		"mutator": mut_text,
		"bonus_timer": bonus_timer,
		"bonus_score": bonus_score,
		"goal": total_goal,
		"progress": 0,
		"reward_score": base_score,
		"reward_xp": base_xp,
		"active": false,
		"done": false,
		"objectives": objectives,
		"tracked_gt": [],
		"newly_done": [],
		"color": first_col if task_count == 1 else Color(1.0, 0.78, 0.24),
	}
	return current


func activate_in_world(world_root: Node3D, tex_cache: Dictionary, ground_targets: Array, player_faction: String, role: String = "pilot") -> Dictionary:
	if current.is_empty() or String(current.get("player_faction", "")) != player_faction or String(current.get("role", "pilot")) != role:
		roll_preview(player_faction, 0, role)
	var m := current
	m["active"] = true
	m["done"] = false
	m["progress"] = 0
	m["newly_done"] = []
	next_mission_cd = -1.0

	var efac := String(m["enemy_faction"])
	var all_tracked: Array = []
	var used_ids := {}
	var objs: Array = m.get("objectives", [])
	var ru_sams := ["torm2", "bukm2", "pantsir", "osa", "bukm3"]
	var us_sams := ["irist", "nasams", "crotale", "hawk", "sampt"]

	for o_raw in objs:
		var obj: Dictionary = o_raw
		obj["progress"] = 0
		obj["done"] = false
		var tracked: Array = []
		var kind := String(obj["kind"])
		var goal := int(obj["goal"])

		# Refresh bridge position from real built bridges in world!
		if kind == "BRIDGE" and not WorldBuilder.BRIDGE_POINTS.is_empty():
			var br: Array = WorldBuilder.BRIDGE_POINTS[rng.randi() % WorldBuilder.BRIDGE_POINTS.size()]
			var bp: Vector3 = br[0]
			obj["pos"] = Vector3(bp.x, bp.y + 85.0, bp.z)
			obj["location"] = "Мост (%.0f, %.0f км)" % [bp.x / 1000.0, bp.z / 1000.0]

		if kind == "NAVAL":
			# Bind directly to live sailing enemy warships across river, Northern Bay & Persian Gulf!
			var ship_cands: Array = []
			for gti in range(ground_targets.size()):
				if used_ids.has(gti): continue
				var gt: Dictionary = ground_targets[gti]
				if bool(gt.get("alive", false)) and String(gt.get("faction", "")) == efac and String(gt.get("kind", "")) == "SHIP":
					ship_cands.append([gti, gt])
			# Shuffle ship order randomly so each naval op targets different corvettes/frigates/cruisers!
			for si in range(ship_cands.size() - 1, 0, -1):
				var sj := rng.randi_range(0, si)
				var tmp = ship_cands[si]; ship_cands[si] = ship_cands[sj]; ship_cands[sj] = tmp
			for sc in ship_cands:
				if tracked.size() >= goal: break
				var gti_s: int = int(sc[0]); var gt_s: Dictionary = sc[1]
				gt_s["is_mission_target"] = true
				used_ids[gti_s] = true
				tracked.append(gt_s)
				all_tracked.append(gt_s)
			if tracked.is_empty():
				# All enemy ships already sunk -> gracefully convert to SAM target so op stays completable!
				kind = "SAM"; obj["kind"] = "SAM"; obj["tag"] = "SEAD"; obj["label"] = "Подавить ЗРК"
			else:
				obj["goal"] = tracked.size()
				obj["label"] = "Потопить корабли (%d)" % tracked.size()
				var sum_sp := Vector3.ZERO
				for tg_s in tracked:
					sum_sp += tg_s["pos"] as Vector3
				obj["pos"] = (sum_sp / float(tracked.size())) + Vector3(0.0, 95.0, 0.0)
				obj["tracked_gt"] = tracked
				continue

		var center := Vector2(float(obj["pos"].x), float(obj["pos"].z))
		if not bool(obj["is_air"]):
			# Link nearby existing unallocated enemy ground targets first
			for gti in range(ground_targets.size()):
				if tracked.size() >= goal:
					break
				if used_ids.has(gti):
					continue
				var gt: Dictionary = ground_targets[gti]
				if not bool(gt.get("alive", false)) or String(gt.get("faction", "")) != efac:
					continue
				var gp: Vector3 = gt["pos"]
				var d := Vector2(gp.x - center.x, gp.z - center.y).length()
				if d <= (3800.0 if kind == "BRIDGE" else 5600.0):
					var gk := String(gt.get("kind", ""))
					var ok_k := false
					if kind == "SAM": ok_k = gk in ["SAM", "AAA"]
					elif kind in ["TANK", "CONVOY"]: ok_k = gk in ["TANK", "AAA"]
					elif kind == "URBAN": ok_k = gk in ["TANK", "INFANTRY"]
					elif kind == "INFRA": ok_k = gk in ["IND", "REFINERY", "TANK", "SAM", "AAA"]
					elif kind == "BRIDGE": ok_k = gk in ["SAM", "AAA", "TANK"]
					if ok_k:
						gt["is_mission_target"] = true
						used_ids[gti] = true
						tracked.append(gt)
						all_tracked.append(gt)

			# Spawn any remaining bonus targets on VERIFIED DRY flat ground!
			var need := goal - tracked.size()
			for i in range(need):
				var r_lo := 480.0 if kind == "BRIDGE" else (750.0 if kind == "TANK" else 1250.0)
				var r_hi := 2200.0 if kind == "BRIDGE" else 3100.0
				var spawn_xz := _find_dry_spot_near(center, r_lo, r_hi)
				var gy := WorldBuilder.terrain_height(spawn_xz.x, spawn_xz.y)
				var spawn_sam := (kind == "SAM") or (kind == "BRIDGE" and i == 0) or (kind == "INFRA" and i == 0)
				if spawn_sam:
					var sp_list := ru_sams if efac == "RU" else us_sams
					var sid := String(sp_list[rng.randi() % sp_list.size()])
					var sspec := GroundBuilder.find_sam_spec(efac, sid)
					var sroot := Node3D.new()
					sroot.position = Vector3(spawn_xz.x, gy - 0.05, spawn_xz.y)
					world_root.add_child(sroot)
					var init_yaw := rng.randf_range(0.0, TAU)
					var bs := GroundBuilder.build_sam_vehicle(sspec, efac, tex_cache, sroot, 1.85, 7200.0)
					(bs["root"] as Node3D).rotation.y = init_yaw
					var sentry := {
						"faction": efac, "kind": "SAM", "tag": "[ЦЕЛЬ-ЗРК]",
						"name": "★ %s (%s)" % [String(sspec["name"]), String(obj["tag"])],
						"pos": Vector3(spawn_xz.x, gy + 4.0, spawn_xz.y), "node": sroot,
						"turret_node": bs["turret_node"], "guns_node": bs["guns_node"],
						"radar_node": bs["radar_node"], "flash_node": bs["flash_node"],
						"flash_t": 0.0, "muzzles": bs["gun_muzzles"], "barrel_idx": 0,
						"long_slots": bs["long_slots"], "short_slots": bs["short_slots"],
						"sam_spec": sspec, "ai_ammo": int(sspec.get("long_ammo", 4)),
						"yaw": init_yaw, "pitch": 0.25, "hull_yaw": init_yaw,
						"hp": 150.0, "max_hp": 150.0, "alive": true,
						"sam_cd": rng.randf_range(6.0, 11.0), "gun_cd": 0.5,
						"burst_rem": 0, "burst_pause": 0.0, "flak_cd": 3.5,
						"track_pos": Vector3.ZERO, "target_jet": null, "is_player_sam": false,
						"is_mission_target": true,
					}
					ground_targets.append(sentry)
					tracked.append(sentry)
					all_tracked.append(sentry)
				else:
					var end_xz := spawn_xz + Vector2(0.0, 1600.0)
					var can_mv := false
					if kind == "CONVOY":
						for _tm in range(14):
							var cand_e := _find_dry_spot_near(spawn_xz, 1100.0, 2600.0)
							if _path_is_dry(spawn_xz, cand_e):
								end_xz = cand_e; can_mv = true; break
					var dir := (end_xz - spawn_xz).normalized()
					var yaw := atan2(-dir.x, -dir.y)
					var troot := Node3D.new()
					troot.position = Vector3(spawn_xz.x, gy - 0.05, spawn_xz.y)
					troot.rotation.y = yaw
					GroundBuilder.build_detailed_tank(efac, tex_cache, troot, 2.05, 5800.0)
					world_root.add_child(troot)
					var ru_tl := ["Т-90М", "Т-72Б3"]
					var us_tl := ["Т-84 «Оплот»", "Leopard 2A4", "Т-64БВ"]
					var lbl := String(ru_tl[rng.randi() % ru_tl.size()]) if efac == "RU" else String(us_tl[rng.randi() % us_tl.size()])
					var tentry := {
						"faction": efac, "kind": "TANK", "tag": "[ЦЕЛЬ]",
						"name": "★ %s (%s #%d)" % [lbl, String(obj["tag"]), i + 1],
						"pos": Vector3(spawn_xz.x, gy + 3.2, spawn_xz.y), "node": troot,
						"hp": 90.0, "max_hp": 90.0, "alive": true, "sam_cd": 99.0,
						"moving": can_mv, "patrol_a": spawn_xz, "patrol_b": end_xz,
						"patrol_t": 0.05, "patrol_dir": 1.0, "lat_off": Vector2.ZERO,
						"move_spd": 12.0 if can_mv else 0.0,
						"is_mission_target": true,
					}
					ground_targets.append(tentry)
					tracked.append(tentry)
					all_tracked.append(tentry)
			if not tracked.is_empty():
				var sum_p := Vector3.ZERO
				for tg in tracked:
					sum_p += tg["pos"] as Vector3
				obj["pos"] = (sum_p / float(tracked.size())) + Vector3(0.0, 85.0, 0.0)
		obj["tracked_gt"] = tracked

	m["tracked_gt"] = all_tracked
	_recompute_totals()
	return m


func _path_is_dry(a: Vector2, b: Vector2) -> bool:
	for i in range(17):
		var p := a.lerp(b, float(i) / 16.0)
		if WorldBuilder.terrain_height(p.x, p.y) < 6.0:
			return false
	return true


func _find_dry_spot_near(center: Vector2, r_min: float, r_max: float) -> Vector2:
	for ring_mul in [1.0, 1.55, 2.3]:
		for _k in range(26):
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(r_min, r_max * float(ring_mul))
			var p := center + Vector2(cos(a) * r, sin(a) * r)
			p.x = clampf(p.x, -72000.0, 72000.0)
			p.y = clampf(p.y, -72000.0, WorldBuilder.gulf_coast_z(p.x) - 650.0)
			var hy := WorldBuilder.terrain_height(p.x, p.y)
			if hy > 8.5:
				var col_hit := WorldBuilder.check_point_collision(Vector3(p.x, hy + 3.0, p.y), 14.0, true)
				if not bool(col_hit.get("hit", false)):
					return p
	return WorldBuilder._ensure_dry_xz(center.x + r_min, center.y, 7.5)


func _recompute_totals() -> bool:
	if current.is_empty():
		return false
	var objs: Array = current.get("objectives", [])
	var tot_p := 0; var tot_g := 0; var all_done := not objs.is_empty()
	var focus_set := false
	for o_raw in objs:
		var obj: Dictionary = o_raw
		tot_p += int(obj["progress"])
		tot_g += int(obj["goal"])
		if not bool(obj["done"]):
			all_done = false
			if not focus_set:
				current["pos"] = obj["pos"]
				focus_set = true
	current["progress"] = tot_p
	current["goal"] = maxi(1, tot_g)
	if all_done and not bool(current.get("done", false)):
		current["done"] = true
		if float(current.get("bonus_timer", -1.0)) > 0.0:
			current["reward_score"] = int(current["reward_score"]) + int(current.get("bonus_score", 0))
		completed_count += 1
		next_mission_cd = 6.0
		return true
	return false


func pop_newly_done_labels() -> Array:
	if current.is_empty():
		return []
	var arr: Array = current.get("newly_done", [])
	if arr.is_empty():
		return []
	var out := arr.duplicate()
	arr.clear()
	return out


func step_timer(dt: float) -> void:
	if current.is_empty() or not bool(current.get("active", false)) or bool(current.get("done", false)):
		return
	var bt := float(current.get("bonus_timer", -1.0))
	if bt > 0.0:
		current["bonus_timer"] = maxf(0.0, bt - dt)


func on_air_kill(killer_fac: String, victim_pos: Vector3) -> bool:
	if current.is_empty() or not bool(current.get("active", false)) or bool(current.get("done", false)):
		return false
	if killer_fac != String(current["player_faction"]):
		return false
	var changed := false
	var objs: Array = current.get("objectives", [])
	for o_raw in objs:
		var obj: Dictionary = o_raw
		if not bool(obj["is_air"]) or bool(obj["done"]):
			continue
		var opos: Vector3 = obj["pos"]
		var d := Vector2(victim_pos.x - opos.x, victim_pos.z - opos.z).length()
		if d <= float(obj["radius"]) * 2.0 or String(obj["kind"]) == "INTERCEPT":
			obj["progress"] = mini(int(obj["goal"]), int(obj["progress"]) + 1)
			changed = true
			if int(obj["progress"]) >= int(obj["goal"]):
				obj["done"] = true
				(current["newly_done"] as Array).append("%s (%d/%d)" % [String(obj["label"]), int(obj["goal"]), int(obj["goal"])])
			break # credit 1 air sub-objective per kill so combined air ops feel crisp!
	return _recompute_totals() if changed else false


func poll_ground_progress() -> bool:
	if current.is_empty() or not bool(current.get("active", false)) or bool(current.get("done", false)):
		return false
	var objs: Array = current.get("objectives", [])
	var changed := false
	for o_raw in objs:
		var obj: Dictionary = o_raw
		if bool(obj["is_air"]) or bool(obj["done"]):
			continue
		var tracked: Array = obj.get("tracked_gt", [])
		if tracked.is_empty():
			continue
		var dead := 0
		var live_pos := Vector3.ZERO
		var live_cnt := 0
		for gt in tracked:
			if not bool(gt.get("alive", false)):
				dead += 1
			else:
				live_pos += gt["pos"] as Vector3
				live_cnt += 1
		var np := mini(int(obj["goal"]), dead)
		if np != int(obj["progress"]):
			obj["progress"] = np
			changed = true
		if live_cnt > 0:
			obj["pos"] = (live_pos / float(live_cnt)) + Vector3(0.0, 85.0, 0.0)
		if np >= int(obj["goal"]) and not bool(obj["done"]):
			obj["done"] = true
			changed = true
			(current["newly_done"] as Array).append("%s (%d/%d)" % [String(obj["label"]), int(obj["goal"]), int(obj["goal"])])
	return _recompute_totals() if changed else false


func get_menu_summary() -> String:
	if current.is_empty():
		return "Авто-генерация при вылете"
	var stars_s := "★".repeat(clampi(int(current.get("stars", 1)), 1, 3))
	return "%s %s · %s" % [stars_s, String(current.get("codename", "")), String(current.get("brief", ""))]
