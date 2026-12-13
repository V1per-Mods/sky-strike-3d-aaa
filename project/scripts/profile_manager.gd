class_name ProfileManager
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 3.0 — FREE LOCAL ACCOUNT, PILOT RANKS, XP & MINI ACHIEVEMENTS
# - 100% local & free (user://profiles_v3.json) — zero server/API needed!
# - Salted SHA-256 password hashing + instant 1-click Guest mode (never blocks!)
# - Portable Save Code (SS3D-<base64> + SHA-256 checksum) for PC transfer
# - 10 military pilot ranks + 9 non-intrusive mini achievement toast unlocks
# - ENet multiplayer callsign + rank tag formatting ("[КП] CALLSIGN")
# ============================================================================

const SAVE_PATH := "user://profiles_v3.json"

const RANKS := [
	{"xp": 0,     "name": "Курсант",         "tag": "КР", "col": Color(0.68, 0.78, 0.88)},
	{"xp": 150,   "name": "Мл. лейтенант",   "tag": "МЛ", "col": Color(0.45, 0.84, 0.96)},
	{"xp": 400,   "name": "Лейтенант",       "tag": "ЛТ", "col": Color(0.36, 0.92, 0.72)},
	{"xp": 800,   "name": "Ст. лейтенант",   "tag": "СЛ", "col": Color(0.42, 0.96, 0.56)},
	{"xp": 1400,  "name": "Капитан",         "tag": "КП", "col": Color(0.96, 0.86, 0.30)},
	{"xp": 2300,  "name": "Майор",           "tag": "МЙ", "col": Color(1.00, 0.74, 0.22)},
	{"xp": 3600,  "name": "Подполковник",    "tag": "ПП", "col": Color(1.00, 0.58, 0.24)},
	{"xp": 5400,  "name": "Полковник",       "tag": "ПЛ", "col": Color(0.98, 0.44, 0.34)},
	{"xp": 8000,  "name": "Генерал-майор",   "tag": "ГМ", "col": Color(0.86, 0.54, 1.00)},
	{"xp": 12000, "name": "Маршал авиации",  "tag": "МА", "col": Color(1.00, 0.88, 0.38)},
]

const ACHIEVEMENTS := [
	{"id": "first_sortie",  "title": "Первый вылет",     "desc": "Взлететь в боевой вылет",            "xp": 50},
	{"id": "first_air",     "title": "Боевое крещение",  "desc": "Сбить первый вражеский самолёт",     "xp": 80},
	{"id": "ace_pilot",     "title": "Воздушный ас",     "desc": "5 воздушных побед на профиле",       "xp": 200},
	{"id": "sead_hunter",   "title": "Гроза ПВО",        "desc": "Уничтожить 3 цели ПВО / ЗРК",        "xp": 150},
	{"id": "naval_striker", "title": "Гроза морей",      "desc": "Потопить боевой корабль",            "xp": 180},
	{"id": "kab_sniper",    "title": "Снайпер КАБ",      "desc": "Поразить цель управляемой КАБ",      "xp": 120},
	{"id": "ace_bvr",       "title": "Мастер ДВБ / БВБ", "desc": "Сбить 5 самолётов ракетами",          "xp": 140},
	{"id": "op_hero",       "title": "Герой операции",   "desc": "Выполнить комбинированную операцию", "xp": 160},
	{"id": "mirage_pilot",  "title": "Крылья ЗСУ",       "desc": "Вылет на Mirage 2000-5F / ПС ЗСУ",   "xp": 100},
]

var accounts: Dictionary = {}   # lowercase_login -> account dict
var active_key: String = ""     # "" means Guest mode
var guest_profile: Dictionary = {}
var pending_toasts: Array = []  # queue of {"title", "sub", "col"}


func _init() -> void:
	guest_profile = _make_blank_profile("ГОСТЬ", true)
	load_all()


static func _make_blank_profile(callsign_str: String, is_guest_flag: bool = false) -> Dictionary:
	return {
		"callsign": callsign_str,
		"is_guest": is_guest_flag,
		"salt": "",
		"pass_hash": "",
		"xp": 0,
		"stats": {
			"air_kills": 0,
			"ground_kills": 0,
			"sam_kills": 0,
			"naval_kills": 0,
			"kab_kills": 0,
			"ops_done": 0,
			"sorties": 0,
			"bvr_kills": 0,
		},
		"ach": {},
	}


static func _gen_salt() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s := ""
	for _i in range(16):
		s += "%02x" % rng.randi_range(0, 255)
	return s


static func _hash_pw(salt: String, password: String) -> String:
	return ("SS3D::" + salt + "::" + password).sha256_text()


func load_all(path: String = SAVE_PATH) -> void:
	accounts.clear()
	active_key = ""
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var raw_acc = parsed.get("accounts", {})
	if raw_acc is Dictionary:
		for k in raw_acc.keys():
			if raw_acc[k] is Dictionary:
				accounts[String(k)] = _normalize_profile(raw_acc[k])
	var ak := String(parsed.get("active_key", ""))
	if ak != "" and accounts.has(ak):
		active_key = ak
	var gp = parsed.get("guest", null)
	if gp is Dictionary:
		guest_profile = _normalize_profile(gp)
		guest_profile["is_guest"] = true


func _normalize_profile(p: Dictionary) -> Dictionary:
	var out := _make_blank_profile(String(p.get("callsign", "ПИЛОТ")).strip_edges().left(16), bool(p.get("is_guest", false)))
	out["salt"] = String(p.get("salt", ""))
	out["pass_hash"] = String(p.get("pass_hash", ""))
	out["xp"] = maxi(0, int(p.get("xp", 0)))
	var st = p.get("stats", {})
	if st is Dictionary:
		for sk in out["stats"].keys():
			out["stats"][sk] = maxi(0, int(st.get(sk, 0)))
	var ac = p.get("ach", {})
	if ac is Dictionary:
		for ak in ac.keys():
			if bool(ac[ak]):
				out["ach"][String(ak)] = true
	return out


func save_all(path: String = SAVE_PATH) -> int:
	var payload := {
		"version": 3,
		"active_key": active_key,
		"accounts": accounts,
		"guest": guest_profile,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_CREATE
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	return OK


func get_active() -> Dictionary:
	if active_key != "" and accounts.has(active_key):
		return accounts[active_key]
	return guest_profile


func is_guest() -> bool:
	return active_key == "" or not accounts.has(active_key)


func get_callsign() -> String:
	return String(get_active().get("callsign", "ГОСТЬ"))


func get_xp() -> int:
	return int(get_active().get("xp", 0))


func get_rank_info(xp_val: int = -1) -> Dictionary:
	var x := get_xp() if xp_val < 0 else xp_val
	var cur: Dictionary = RANKS[0]
	var next_xp: int = int(RANKS[1]["xp"])
	for i in range(RANKS.size()):
		if x >= int(RANKS[i]["xp"]):
			cur = RANKS[i]
			next_xp = int(RANKS[i + 1]["xp"]) if (i + 1 < RANKS.size()) else int(cur["xp"])
	var prev_xp := int(cur["xp"])
	var prog := 1.0 if next_xp <= prev_xp else clampf(float(x - prev_xp) / float(next_xp - prev_xp), 0.0, 1.0)
	return {
		"name": String(cur["name"]),
		"tag": String(cur["tag"]),
		"col": cur["col"],
		"xp": x,
		"next_xp": next_xp,
		"progress": prog,
	}


func get_online_callsign() -> String:
	var ri := get_rank_info()
	return "[%s] %s" % [String(ri["tag"]), get_callsign()]


func get_badge_text() -> String:
	var ri := get_rank_info()
	var mode_s := "ГОСТЬ" if is_guest() else String(ri["name"])
	return "★ [%s] %s  ·  %d XP (%s)" % [String(ri["tag"]), get_callsign(), int(ri["xp"]), mode_s]


func register(callsign_raw: String, password: String) -> Dictionary:
	var cs := callsign_raw.strip_edges().left(16)
	if cs.length() < 2:
		return {"ok": false, "msg": "Позывной от 2 до 16 символов."}
	if password.length() < 3:
		return {"ok": false, "msg": "Пароль минимум 3 символа."}
	var key := cs.to_lower()
	if accounts.has(key):
		return {"ok": false, "msg": "Аккаунт «%s» уже существует — нажмите ВОЙТИ." % cs}
	var prof := _make_blank_profile(cs, false)
	var salt := _gen_salt()
	prof["salt"] = salt
	prof["pass_hash"] = _hash_pw(salt, password)
	# Carry over guest XP & achievements smoothly so new registration never loses progress!
	if int(guest_profile.get("xp", 0)) > 0:
		prof["xp"] = int(guest_profile["xp"])
		prof["stats"] = (guest_profile["stats"] as Dictionary).duplicate(true)
		prof["ach"] = (guest_profile["ach"] as Dictionary).duplicate(true)
	accounts[key] = prof
	active_key = key
	save_all()
	return {"ok": true, "msg": "Аккаунт «%s» создан! Прогресс сохранён." % cs}


func login(callsign_raw: String, password: String) -> Dictionary:
	var cs := callsign_raw.strip_edges().left(16)
	var key := cs.to_lower()
	if not accounts.has(key):
		return {"ok": false, "msg": "Аккаунт «%s» не найден — нажмите РЕГИСТРАЦИЯ." % cs}
	var prof: Dictionary = accounts[key]
	var expected := _hash_pw(String(prof.get("salt", "")), password)
	if expected != String(prof.get("pass_hash", "")):
		return {"ok": false, "msg": "Неверный пароль для «%s»." % String(prof["callsign"])}
	active_key = key
	save_all()
	return {"ok": true, "msg": "Вход выполнен: [%s] %s" % [String(get_rank_info()["tag"]), String(prof["callsign"])]}


func use_guest() -> Dictionary:
	active_key = ""
	save_all()
	return {"ok": true, "msg": "Активен гостевой режим (без привязки пароля)."}


func export_code() -> String:
	var prof := get_active().duplicate(true)
	# Strip local password hash from portable transfer code (safe to share/backup!)
	prof["salt"] = ""
	prof["pass_hash"] = ""
	var js := JSON.stringify(prof)
	var chk := ("SS3D_CODE::" + js).sha256_text().left(10)
	var raw := chk + "|" + js
	return "SS3D-" + Marshalls.utf8_to_base64(raw)


func import_code(code_raw: String, new_password: String = "") -> Dictionary:
	var c := code_raw.strip_edges()
	if not c.begins_with("SS3D-"):
		return {"ok": false, "msg": "Неверный формат кода (ожидается SS3D-...)."}
	var b64 := c.substr(5)
	if b64.length() < 16 or (b64.length() % 4) != 0:
		return {"ok": false, "msg": "Код повреждён или скопирован не полностью."}
	var dec := Marshalls.base64_to_utf8(b64)
	var sep := dec.find("|")
	if sep != 10:
		return {"ok": false, "msg": "Код повреждён."}
	var chk := dec.left(10)
	var js := dec.substr(11)
	if ("SS3D_CODE::" + js).sha256_text().left(10) != chk:
		return {"ok": false, "msg": "Ошибка контрольной суммы кода."}
	var parsed = JSON.parse_string(js)
	if not (parsed is Dictionary):
		return {"ok": false, "msg": "Некорректные данные профиля."}
	var prof := _normalize_profile(parsed)
	var cs := String(prof["callsign"]).strip_edges().left(16)
	if cs.length() < 2 or bool(prof["is_guest"]):
		guest_profile = prof
		guest_profile["is_guest"] = true
		active_key = ""
		save_all()
		return {"ok": true, "msg": "Гостевой прогресс импортирован (%d XP)." % int(prof["xp"])}
	var key := cs.to_lower()
	if new_password.length() >= 3:
		var salt := _gen_salt()
		prof["salt"] = salt
		prof["pass_hash"] = _hash_pw(salt, new_password)
	elif accounts.has(key):
		prof["salt"] = accounts[key]["salt"]
		prof["pass_hash"] = accounts[key]["pass_hash"]
	else:
		var salt := _gen_salt()
		prof["salt"] = salt
		prof["pass_hash"] = _hash_pw(salt, "1234")
	prof["is_guest"] = false
	accounts[key] = prof
	active_key = key
	save_all()
	return {"ok": true, "msg": "Профиль «%s» восстановлен (%d XP)!" % [cs, int(prof["xp"])]}


func add_xp(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	var prof := get_active()
	var old_rank := String(get_rank_info()["name"])
	prof["xp"] = int(prof.get("xp", 0)) + amount
	var new_ri := get_rank_info()
	if String(new_ri["name"]) != old_rank:
		pending_toasts.append({
			"title": "НОВОЕ ЗВАНИЕ: %s" % String(new_ri["name"]).to_upper(),
			"sub": "[%s] %s · %d XP" % [String(new_ri["tag"]), get_callsign(), int(new_ri["xp"])],
			"col": new_ri["col"],
		})
	var _r := reason
	save_all()


func unlock_ach(ach_id: String) -> bool:
	var prof := get_active()
	var a_dict: Dictionary = prof["ach"]
	if bool(a_dict.get(ach_id, false)):
		return false
	for ad in ACHIEVEMENTS:
		if String(ad["id"]) == ach_id:
			a_dict[ach_id] = true
			var bonus := int(ad["xp"])
			pending_toasts.append({
				"title": "★ %s (+%d XP)" % [String(ad["title"]), bonus],
				"sub": String(ad["desc"]),
				"col": Color(0.98, 0.84, 0.28),
			})
			add_xp(bonus, String(ad["title"]))
			return true
	return false


func record_event(ev_kind: String, meta: Dictionary = {}) -> void:
	var prof := get_active()
	var st: Dictionary = prof["stats"]
	match ev_kind:
		"sortie":
			st["sorties"] = int(st.get("sorties", 0)) + 1
			unlock_ach("first_sortie")
			var ac_id := String(meta.get("ac_id", ""))
			if ac_id == "mirage2000" or bool(meta.get("is_ua", false)):
				unlock_ach("mirage_pilot")
			add_xp(25)
		"air_kill":
			st["air_kills"] = int(st.get("air_kills", 0)) + 1
			add_xp(85)
			unlock_ach("first_air")
			if int(st["air_kills"]) >= 5:
				unlock_ach("ace_pilot")
		"ground_kill":
			st["ground_kills"] = int(st.get("ground_kills", 0)) + 1
			var gk := String(meta.get("kind", "")).to_upper()
			if gk == "SAM" or gk == "AA" or gk == "RADAR":
				st["sam_kills"] = int(st.get("sam_kills", 0)) + 1
				add_xp(75)
				if int(st["sam_kills"]) >= 3:
					unlock_ach("sead_hunter")
			elif gk == "SHIP":
				st["naval_kills"] = int(st.get("naval_kills", 0)) + 1
				add_xp(120)
				unlock_ach("naval_striker")
			else:
				add_xp(55)
			if bool(meta.get("by_kab", false)):
				st["kab_kills"] = int(st.get("kab_kills", 0)) + 1
				unlock_ach("kab_sniper")
		"missile_kill":
			st["bvr_kills"] = int(st.get("bvr_kills", 0)) + 1
			if int(st["bvr_kills"]) >= 5:
				unlock_ach("ace_bvr")
		"op_done":
			st["ops_done"] = int(st.get("ops_done", 0)) + 1
			add_xp(140)
			unlock_ach("op_hero")
	save_all()


func pop_toast() -> Dictionary:
	if pending_toasts.is_empty():
		return {}
	return pending_toasts.pop_front()


func get_unlocked_count() -> int:
	return (get_active().get("ach", {}) as Dictionary).size()
