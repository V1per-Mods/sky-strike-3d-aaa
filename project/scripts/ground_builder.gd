class_name GroundBuilder
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.0 — AAA REAL-WORLD 1:1 GROUND FORCES, SAM/SPAA ROSTER,
#                     MBT TANKS, OIL REFINERIES & AIRBASE INFRASTRUCTURE
# - 16 real-world 1:1 playable SAM / SPAA complexes (8 RU + 8 US/NATO)
# - Every launcher tracks physical 3D missiles / VLS canister lids so shots
#   visibly empty rails or blow open burnt hollow launch tubes!
# - High-detail T-90M «Прорыв» & M1A2 SEP v3 Abrams MBTs w/ weathered armor
# - Industrial Iranian/Middle-East Oil Refineries (distillation towers,
#   catwalks, Horton LPG spheres, pipe racks, berms, flare trusses)
# - Detailed Military Airbases (HAS blast doors, upgraded ATC tower, JBD
#   deflectors, multi-part fuel bowsers, guard watchtowers, T-walls, radar!)
# - 100% shared cached unit meshes & PBR ShaderMaterials (ultra-low VRAM!)
# ============================================================================

const SAM_ROSTER := {
	"RU": [
		{
			"id": "s400", "name": "С-400 «Триумф»", "short": "5П85СМ2 · 4×48Н6Е3",
			"role": "ЗРК большой дальности (холодный старт)", "chassis": "baz8",
			"launch_style": "vls_cold", "eject_delay": 0.70, "eject_spd": 46.0,
			"radar_km": 62.0, "long_km": 58.0, "short_km": 0.0,
			"long_ammo": 4, "short_ammo": 0, "reload_batch": 2,
			"long_name": "48Н6Е3", "short_name": "",
			"long_dmg": 170.0, "short_dmg": 0.0,
			"long_spd": 1520.0, "short_spd": 0.0,
			"long_life": 72.0, "short_life": 0.0, "max_g": 32.0, "prox_r": 42.0,
			"boost_s": 8.0, "sust_s": 28.0, "drag_k": 0.000018, "loft": 0.22, "prop_type": "dual_pulse", "seeker_type": "ARH", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 18000.0, "eccm": 0.84, "induced_k": 0.0055, "dry_frac": 0.56,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 360.0, "move_spd": 22.0, "reload_s": 14.0, "kmh": 60,
			"desc": "1:1 ПУ 5П85СМ2 на БАЗ-6909 (8×8). Только 4 гигантских вертикальных ТПК с зенитными ракетами 48Н6Е3 (180 кг ОФ БЧ) — без пулемётов. Холодный миномётный старт + разворот на цель!"
		},
		{
			"id": "s300", "name": "С-300ПМУ-2 «Фаворит»", "short": "5П85ТЭ2 · 4×48Н6Е2",
			"role": "ЗРК большой дальности (холодный старт)", "chassis": "maz8",
			"launch_style": "vls_cold", "eject_delay": 0.68, "eject_spd": 44.0,
			"radar_km": 54.0, "long_km": 50.0, "short_km": 0.0,
			"long_ammo": 4, "short_ammo": 0, "reload_batch": 2,
			"long_name": "48Н6Е2", "short_name": "",
			"long_dmg": 155.0, "short_dmg": 0.0,
			"long_spd": 1420.0, "short_spd": 0.0,
			"long_life": 64.0, "short_life": 0.0, "max_g": 28.0, "prox_r": 40.0,
			"boost_s": 7.5, "sust_s": 24.0, "drag_k": 0.000020, "loft": 0.20, "prop_type": "dual_pulse", "seeker_type": "SARH", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.72, "induced_k": 0.0062, "dry_frac": 0.58,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 340.0, "move_spd": 21.0, "reload_s": 13.0, "kmh": 58,
			"desc": "1:1 ПУ 5П85ТЭ2 на МАЗ-543М (8×8) с двойной раздельной кабиной. 4 вертикальных ТПК 48Н6Е2 против всех типов самолётов — классический холодный катапультный выброс!"
		},
		{
			"id": "bukm3", "name": "9К317М «Бук-М3»", "short": "9А317М · 6×9М317М",
			"role": "ЗРК средней дальности (6 ТПК)", "chassis": "gm_track",
			"launch_style": "slant_cold", "eject_delay": 0.34, "eject_spd": 60.0,
			"radar_km": 48.0, "long_km": 45.0, "short_km": 0.0,
			"long_ammo": 6, "short_ammo": 0, "reload_batch": 2,
			"long_name": "9М317М", "short_name": "",
			"long_dmg": 142.0, "short_dmg": 0.0,
			"long_spd": 1360.0, "short_spd": 0.0,
			"long_life": 54.0, "short_life": 0.0, "max_g": 34.0, "prox_r": 36.0,
			"boost_s": 6.5, "sust_s": 20.0, "drag_k": 0.000024, "loft": 0.16, "prop_type": "dual_pulse", "seeker_type": "ARH", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 14000.0, "eccm": 0.78, "induced_k": 0.0056, "dry_frac": 0.60,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 385.0, "move_spd": 25.0, "reload_s": 11.5, "kmh": 70,
			"desc": "1:1 СОУ 9А317М. Ровно 6 герметичных наклонных ТПК 9М317М с активной ГСН — крышка каждого контейнера отстреливается при пуске!"
		},
		{
			"id": "bukm2", "name": "9К317 «Бук-М2»", "short": "СОУ 9А317 · 4×9М317",
			"role": "ЗРК средней дальности (открытые балки)", "chassis": "gm_track",
			"launch_style": "rail_hot", "eject_delay": 0.20, "eject_spd": 68.0,
			"radar_km": 42.0, "long_km": 38.0, "short_km": 0.0,
			"long_ammo": 4, "short_ammo": 0, "reload_batch": 2,
			"long_name": "9М317", "short_name": "",
			"long_dmg": 136.0, "short_dmg": 0.0,
			"long_spd": 1260.0, "short_spd": 0.0,
			"long_life": 48.0, "short_life": 0.0, "max_g": 30.0, "prox_r": 36.0,
			"boost_s": 6.0, "sust_s": 17.0, "drag_k": 0.000028, "loft": 0.14, "prop_type": "solid", "seeker_type": "SARH", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.66, "induced_k": 0.0064, "dry_frac": 0.62,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 360.0, "move_spd": 24.0, "reload_s": 11.0, "kmh": 65,
			"desc": "1:1 СОУ 9А317 на шасси ГМ-569 с ФАР 9С36. 4 крупные открытые ракеты 9М317 — каждая реально исчезает с балки при пуске!"
		},
		{
			"id": "pantsir", "name": "96К6 «Панцирь-С1»", "short": "КамАЗ 8×8 · 12 ЗУР + 4×30мм",
			"role": "ЗРПК (12 ТПК + 2×2 30мм 2А38М)", "chassis": "kamaz8",
			"launch_style": "slant_cold", "eject_delay": 0.22, "eject_spd": 74.0,
			"radar_km": 36.0, "long_km": 30.0, "short_km": 0.0,
			"long_ammo": 12, "short_ammo": 0, "reload_batch": 4,
			"long_name": "57Э6Е", "short_name": "",
			"long_dmg": 110.0, "short_dmg": 0.0,
			"long_spd": 1300.0, "short_spd": 0.0,
			"long_life": 36.0, "short_life": 0.0, "max_g": 38.0, "prox_r": 32.0,
			"boost_s": 4.2, "sust_s": 14.0, "drag_k": 0.000032, "loft": 0.06, "prop_type": "two_stage_dart", "seeker_type": "CLOS", "tvc_burn": false, "booster_drop_s": 2.2, "pitbull_m": 0.0, "eccm": 0.90, "induced_k": 0.0046, "dry_frac": 0.46,
			"has_gun": true, "gun_name": "2×2 30мм 2А38М", "gun_cd": 0.036, "gun_dmg": 26.0, "gun_range": 5200.0, "gun_sfx": "gsh30",
			"hp": 350.0, "move_spd": 30.0, "reload_s": 10.0, "kmh": 90,
			"desc": "1:1 КамАЗ-6560 8×8. 12 бикалиберных ТПК 57Э6Е (6+6 по бортам) и две реальные спаренные 30-мм автопушки 2А38М (5000 выстр/мин)!"
		},
		{
			"id": "torm2", "name": "9К332 «Тор-М2»", "short": "9А331М2 · 16×9М338К",
			"role": "ЗРК мал. дальности (верт. хол. старт)", "chassis": "gm_track",
			"launch_style": "vls_cold", "eject_delay": 0.54, "eject_spd": 42.0,
			"radar_km": 32.0, "long_km": 26.0, "short_km": 0.0,
			"long_ammo": 16, "short_ammo": 0, "reload_batch": 4,
			"long_name": "9М338К", "short_name": "",
			"long_dmg": 112.0, "short_dmg": 0.0,
			"long_spd": 1140.0, "short_spd": 0.0,
			"long_life": 34.0, "short_life": 0.0, "max_g": 42.0, "prox_r": 32.0,
			"boost_s": 4.8, "sust_s": 12.0, "drag_k": 0.000034, "loft": 0.05, "prop_type": "solid", "seeker_type": "CMD", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.82, "induced_k": 0.0048, "dry_frac": 0.62,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 390.0, "move_spd": 26.0, "reload_s": 10.0, "kmh": 65,
			"desc": "1:1 БМ 9А331М2 на ГМ-5955. Реальный удвоенный боекомплект из 16 вертикальных ячеек 9М338К (холодный старт + резкий разворот на цель 42 G)!"
		},
		{
			"id": "osa", "name": "9К33М3 «Оса-АКМ»", "short": "БАЗ-5937 6×6 · 6×9М33М3",
			"role": "Мобильный ЗРК (6×6 амфибия)", "chassis": "baz6",
			"launch_style": "slant_cold", "eject_delay": 0.26, "eject_spd": 64.0,
			"radar_km": 30.0, "long_km": 22.0, "short_km": 0.0,
			"long_ammo": 6, "short_ammo": 0, "reload_batch": 2,
			"long_name": "9М33М3", "short_name": "",
			"long_dmg": 104.0, "short_dmg": 0.0,
			"long_spd": 1020.0, "short_spd": 0.0,
			"long_life": 30.0, "short_life": 0.0, "max_g": 32.0, "prox_r": 30.0,
			"boost_s": 4.2, "sust_s": 11.0, "drag_k": 0.000038, "loft": 0.04, "prop_type": "solid", "seeker_type": "CLOS", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.68, "induced_k": 0.0065, "dry_frac": 0.64,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "cannon",
			"hp": 325.0, "move_spd": 29.0, "reload_s": 9.0, "kmh": 80,
			"desc": "1:1 автономный ЗРК на бронированном шасси БАЗ-5937 (6×6). 6 квадратных ТПК 9М33М3 (3+3), верхняя овальная РЛС СОЦ и антенна сопровождения."
		},
		{
			"id": "tunguska", "name": "2К22М1 «Тунгуска-М1»", "short": "2С6М1 · 8 ЗУР + 4×30мм",
			"role": "Гусеничный ЗРПК (шквальный огонь)", "chassis": "gm_track",
			"launch_style": "slant_cold", "eject_delay": 0.20, "eject_spd": 68.0,
			"radar_km": 26.0, "long_km": 20.0, "short_km": 0.0,
			"long_ammo": 8, "short_ammo": 0, "reload_batch": 2,
			"long_name": "9М311-1М", "short_name": "",
			"long_dmg": 98.0, "short_dmg": 0.0,
			"long_spd": 1040.0, "short_spd": 0.0,
			"long_life": 28.0, "short_life": 0.0, "max_g": 36.0, "prox_r": 28.0,
			"boost_s": 3.8, "sust_s": 10.5, "drag_k": 0.000040, "loft": 0.0, "prop_type": "two_stage_dart", "seeker_type": "CLOS", "tvc_burn": false, "booster_drop_s": 2.4, "pitbull_m": 0.0, "eccm": 0.88, "induced_k": 0.0048, "dry_frac": 0.48,
			"has_gun": true, "gun_name": "2×2 30мм 2А38М", "gun_cd": 0.034, "gun_dmg": 28.0, "gun_range": 5400.0, "gun_sfx": "flak_35mm",
			"hp": 410.0, "move_spd": 26.0, "reload_s": 9.0, "kmh": 65,
			"desc": "1:1 2С6М1 на ГМ-352. 8 бортовых ТПК 9М311-1М (4+4) + 4 реальных ствола 30-мм 2А38М и складной параболический радар 1РЛ144!"
		},
	],
	"US": [
		{
			"id": "patriot", "name": "MIM-104E «Patriot» GEM-T", "short": "M901 · 4×GEM-T (ПВО)",
			"role": "ЗРК большой дальности (против авиации)", "chassis": "hemtt8",
			"launch_style": "slant_cold", "eject_delay": 0.38, "eject_spd": 58.0,
			"radar_km": 62.0, "long_km": 58.0, "short_km": 0.0,
			"long_ammo": 4, "short_ammo": 0, "reload_batch": 2,
			"long_name": "MIM-104E GEM-T", "short_name": "",
			"long_dmg": 168.0, "short_dmg": 0.0,
			"long_spd": 1520.0, "short_spd": 0.0,
			"long_life": 72.0, "short_life": 0.0, "max_g": 32.0, "prox_r": 42.0,
			"boost_s": 8.0, "sust_s": 28.0, "drag_k": 0.000018, "loft": 0.22, "prop_type": "dual_pulse", "seeker_type": "ARH", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 18000.0, "eccm": 0.85, "induced_k": 0.0054, "dry_frac": 0.57,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 360.0, "move_spd": 23.0, "reload_s": 14.0, "kmh": 68,
			"desc": "1:1 зенитная ПУ M901 с 4 крупными прямоугольными ТПК MIM-104E GEM-T (91 кг ОФ БЧ, заточена именно под самолёты, без ПРО-кинетики и без пулемётов)!"
		},
		{
			"id": "sampt", "name": "SAMP/T «Mamba»", "short": "Astra 8×8 · 8×Aster-30",
			"role": "ЗРК большой дальности (верт. старт)", "chassis": "man8",
			"launch_style": "vls_cold", "eject_delay": 0.62, "eject_spd": 48.0,
			"radar_km": 56.0, "long_km": 52.0, "short_km": 0.0,
			"long_ammo": 8, "short_ammo": 0, "reload_batch": 2,
			"long_name": "Aster-30", "short_name": "",
			"long_dmg": 150.0, "short_dmg": 0.0,
			"long_spd": 1480.0, "short_spd": 0.0,
			"long_life": 64.0, "short_life": 0.0, "max_g": 42.0, "prox_r": 38.0,
			"boost_s": 7.0, "sust_s": 24.0, "drag_k": 0.000020, "loft": 0.18, "prop_type": "dual_pulse", "seeker_type": "ARH", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 16500.0, "eccm": 0.88, "induced_k": 0.0044, "dry_frac": 0.56,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 340.0, "move_spd": 26.0, "reload_s": 13.0, "kmh": 80,
			"desc": "1:1 европейский ЗРК 8×8 с 8 вертикальными ТПК Aster-30 и вращающейся ФАР Arabel. Холодный старт вверх + газодинамический доворот PIF-PAF (42 G)!"
		},
		{
			"id": "irist", "name": "IRIS-T SLM", "short": "MAN HX 8×8 · 8×IRIS-T",
			"role": "ЗРК средней дальности (верт. старт)", "chassis": "man8",
			"launch_style": "vls_cold", "eject_delay": 0.50, "eject_spd": 46.0,
			"radar_km": 46.0, "long_km": 42.0, "short_km": 0.0,
			"long_ammo": 8, "short_ammo": 0, "reload_batch": 2,
			"long_name": "IRIS-T SLM", "short_name": "",
			"long_dmg": 128.0, "short_dmg": 0.0,
			"long_spd": 1260.0, "short_spd": 0.0,
			"long_life": 52.0, "short_life": 0.0, "max_g": 46.0, "prox_r": 34.0,
			"boost_s": 6.0, "sust_s": 18.0, "drag_k": 0.000025, "loft": 0.14, "prop_type": "solid", "seeker_type": "IR", "tvc_burn": true, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.90, "induced_k": 0.0044, "dry_frac": 0.62,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 335.0, "move_spd": 28.0, "reload_s": 11.5, "kmh": 88,
			"desc": "1:1 MAN HX 8×8, ровно 8 вертикальных квадратных контейнеров IRIS-T SLM и РЛС TRML-4D. УВТ-доворот на цель (46 G) прямо после выхода из шахты!"
		},
		{
			"id": "nasams", "name": "NASAMS-3", "short": "FMTV 6×6 · 6×AMRAAM-ER",
			"role": "ЗРК средней дальности (6 ТПК)", "chassis": "fmtv6",
			"launch_style": "slant_cold", "eject_delay": 0.30, "eject_spd": 64.0,
			"radar_km": 42.0, "long_km": 38.0, "short_km": 0.0,
			"long_ammo": 6, "short_ammo": 0, "reload_batch": 2,
			"long_name": "AMRAAM-ER", "short_name": "",
			"long_dmg": 126.0, "short_dmg": 0.0,
			"long_spd": 1300.0, "short_spd": 0.0,
			"long_life": 48.0, "short_life": 0.0, "max_g": 38.0, "prox_r": 34.0,
			"boost_s": 5.5, "sust_s": 17.0, "drag_k": 0.000026, "loft": 0.14, "prop_type": "dual_pulse", "seeker_type": "ARH", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 14500.0, "eccm": 0.78, "induced_k": 0.0058, "dry_frac": 0.60,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 315.0, "move_spd": 31.0, "reload_s": 10.5, "kmh": 92,
			"desc": "1:1 мобильная ПУ с 6 квадратными контейнерами AIM-120 AMRAAM-ER (активная АРГСН) и РЛС Sentinel — без лишнего оружия."
		},
		{
			"id": "hawk", "name": "MIM-23B «I-Hawk» SP", "short": "M727 · 3×MIM-23B Hawk",
			"role": "Классический ЗРК (открытые балки)", "chassis": "gm_track",
			"launch_style": "rail_hot", "eject_delay": 0.22, "eject_spd": 66.0,
			"radar_km": 38.0, "long_km": 34.0, "short_km": 0.0,
			"long_ammo": 3, "short_ammo": 0, "reload_batch": 1,
			"long_name": "MIM-23B Hawk", "short_name": "",
			"long_dmg": 146.0, "short_dmg": 0.0,
			"long_spd": 1180.0, "short_spd": 0.0,
			"long_life": 44.0, "short_life": 0.0, "max_g": 28.0, "prox_r": 36.0,
			"boost_s": 5.5, "sust_s": 16.0, "drag_k": 0.000028, "loft": 0.12, "prop_type": "solid", "seeker_type": "SARH", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.58, "induced_k": 0.0070, "dry_frac": 0.64,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 345.0, "move_spd": 23.0, "reload_s": 10.0, "kmh": 62,
			"desc": "1:1 самоходная M727 SP-Hawk. Ровно 3 крупные открытые дельта-ракеты MIM-23B (74 кг БЧ) — сходят с балок по одной!"
		},
		{
			"id": "crotale", "name": "Crotale NG (VT-1)", "short": "XA-181 6×6 · 8×VT-1 (M3.5)",
			"role": "Скоростной ЗРК (охотник за авиацией)", "chassis": "baz6",
			"launch_style": "slant_cold", "eject_delay": 0.20, "eject_spd": 78.0,
			"radar_km": 34.0, "long_km": 26.0, "short_km": 0.0,
			"long_ammo": 8, "short_ammo": 0, "reload_batch": 2,
			"long_name": "VT-1 (M3.5)", "short_name": "",
			"long_dmg": 114.0, "short_dmg": 0.0,
			"long_spd": 1250.0, "short_spd": 0.0,
			"long_life": 32.0, "short_life": 0.0, "max_g": 42.0, "prox_r": 30.0,
			"boost_s": 4.2, "sust_s": 12.0, "drag_k": 0.000032, "loft": 0.04, "prop_type": "solid", "seeker_type": "CLOS", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.78, "induced_k": 0.0052, "dry_frac": 0.60,
			"has_gun": false, "gun_name": "Нет (чистый ЗРК)", "gun_cd": 0.0, "gun_dmg": 0.0, "gun_range": 0.0, "gun_sfx": "vulcan",
			"hp": 330.0, "move_spd": 31.0, "reload_s": 9.5, "kmh": 95,
			"desc": "1:1 легендарный ЗРК ближнего действия (как ItO 90M / Crotale NG) на 6×6 XA-181. 8 сверхбыстрых ракет VT-1 (M3.5, 42 G) в пакетах 4+4!"
		},
		{
			"id": "adats", "name": "MIM-146 ADATS", "short": "M2 Bradley · 8 ЗУР + 25мм",
			"role": "ЗРПК (8 ТПК + 25мм M242)", "chassis": "bradley",
			"launch_style": "slant_cold", "eject_delay": 0.20, "eject_spd": 76.0,
			"radar_km": 30.0, "long_km": 24.0, "short_km": 0.0,
			"long_ammo": 8, "short_ammo": 0, "reload_batch": 2,
			"long_name": "MIM-146", "short_name": "",
			"long_dmg": 122.0, "short_dmg": 0.0,
			"long_spd": 1180.0, "short_spd": 0.0,
			"long_life": 30.0, "short_life": 0.0, "max_g": 40.0, "prox_r": 30.0,
			"boost_s": 4.0, "sust_s": 11.0, "drag_k": 0.000034, "loft": 0.02, "prop_type": "solid", "seeker_type": "CLOS", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.86, "induced_k": 0.0058, "dry_frac": 0.64,
			"has_gun": true, "gun_name": "25мм M242 Bushmaster", "gun_cd": 0.068, "gun_dmg": 30.0, "gun_range": 4800.0, "gun_sfx": "flak_35mm",
			"hp": 410.0, "move_spd": 27.0, "reload_s": 9.5, "kmh": 66,
			"desc": "1:1 на шасси M2 Bradley. 8 бортовых ТПК MIM-146 (4+4), реальная 25-мм пушка M242 Bushmaster и двойная оптика FLIR/ТВ!"
		},
		{
			"id": "gepard", "name": "FlakPz «Gepard» 1A2", "short": "Leopard 1 · 2×35мм + 4 Stinger",
			"role": "ЗСУ + ПЗРК (сверхплотный огонь)", "chassis": "leopard",
			"launch_style": "rail_hot", "eject_delay": 0.16, "eject_spd": 72.0,
			"radar_km": 26.0, "long_km": 18.0, "short_km": 0.0,
			"long_ammo": 4, "short_ammo": 0, "reload_batch": 2,
			"long_name": "FIM-92K Stinger", "short_name": "",
			"long_dmg": 88.0, "short_dmg": 0.0,
			"long_spd": 980.0, "short_spd": 0.0,
			"long_life": 24.0, "short_life": 0.0, "max_g": 36.0, "prox_r": 26.0,
			"boost_s": 3.4, "sust_s": 9.0, "drag_k": 0.000040, "loft": 0.0, "prop_type": "solid", "seeker_type": "IR", "tvc_burn": false, "booster_drop_s": 0.0, "pitbull_m": 0.0, "eccm": 0.74, "induced_k": 0.0060, "dry_frac": 0.66,
			"has_gun": true, "gun_name": "2×35мм Oerlikon KDA", "gun_cd": 0.032, "gun_dmg": 32.0, "gun_range": 5800.0, "gun_sfx": "flak_35mm",
			"hp": 440.0, "move_spd": 28.0, "reload_s": 8.5, "kmh": 68,
			"desc": "1:1 на шасси Leopard 1. Две реальные 35-мм пушки Oerlikon KDA, передняя тарелка сопровождения и 4 открытых Stinger (2+2) на кожухах пушек!"
		},
	],
}

# Static shared caches (100% reused across every vehicle, tank, refinery & base — negligible VRAM!)
static var _mc: Dictionary = {}
static var _matc: Dictionary = {}


static func find_sam_spec(fac: String, sam_id: String) -> Dictionary:
	var lst: Array = SAM_ROSTER.get(fac, SAM_ROSTER["RU"])
	for sp in lst:
		if String(sp["id"]) == sam_id:
			return sp
	return lst[0]


static func _box() -> BoxMesh:
	if not _mc.has("box"):
		var b := BoxMesh.new(); b.size = Vector3.ONE; _mc["box"] = b
	return _mc["box"]


static func _cyl(segs: int = 16) -> CylinderMesh:
	var k := "cyl_%d" % segs
	if not _mc.has(k):
		var c := CylinderMesh.new(); c.top_radius = 0.5; c.bottom_radius = 0.5; c.height = 1.0; c.radial_segments = segs
		_mc[k] = c
	return _mc[k]


static func _cone(segs: int = 14) -> CylinderMesh:
	var k := "cone_%d" % segs
	if not _mc.has(k):
		var c := CylinderMesh.new(); c.top_radius = 0.02; c.bottom_radius = 0.5; c.height = 1.0; c.radial_segments = segs
		_mc[k] = c
	return _mc[k]


static func _sph(segs: int = 16, rings: int = 10) -> SphereMesh:
	var k := "sph_%d_%d" % [segs, rings]
	if not _mc.has(k):
		var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = segs; s.rings = rings
		_mc[k] = s
	return _mc[k]


static func _tor(inner: float = 0.42, outer: float = 0.50) -> TorusMesh:
	var k := "tor_%.2f_%.2f" % [inner, outer]
	if not _mc.has(k):
		var t := TorusMesh.new(); t.inner_radius = inner; t.outer_radius = outer; t.rings = 18; t.ring_segments = 6
		_mc[k] = t
	return _mc[k]


static func _real_mesh(fname: String) -> Mesh:
	var k := "real_" + fname
	if not _mc.has(k):
		var p := "res://assets/models/sam_real/" + fname
		var res := load(p) as Mesh
		_mc[k] = res
	return _mc[k]


static func _add_cap_slot(parent: Node3D, pos: Vector3, rot_deg: Vector3, diam: float, is_square: bool, fac: String, tex_cache: Dictionary, slots_out: Array, vis_end: float, visible_lid: bool = true) -> void:
	# Flush removable protective cap lid + burnt hollow disk mapped onto real 1:1 model canister mouths!
	var holder := Node3D.new()
	holder.position = pos; holder.rotation_degrees = rot_deg
	parent.add_child(holder)
	var mesh_t: Mesh = _box() if is_square else _cyl(12)
	var hole := _add_part(holder, mesh_t, _get_mat("hole_burnt", tex_cache), Vector3(0.0, 0.01, 0.0), Vector3(diam * 0.82, 0.04, diam * 0.82), Vector3.ZERO, vis_end)
	hole.visible = false
	var cap_mat := _get_mat("cap_ru" if fac == "RU" else "cap_us", tex_cache)
	var cap := _add_part(holder, mesh_t, cap_mat, Vector3(0.0, 0.03, 0.0), Vector3(diam * 0.90, 0.08, diam * 0.90), Vector3.ZERO, vis_end)
	cap.visible = visible_lid
	var emit := Node3D.new()
	emit.position = Vector3(0.0, 0.36, 0.0)
	holder.add_child(emit)
	slots_out.append({"kind": "canister", "cap": cap, "hole": hole, "emit": emit, "used": false, "hide_lid": not visible_lid})


static func _get_mat(key: String, tex_cache: Dictionary) -> Material:
	if _matc.has(key):
		return _matc[key]
	var sh_arm: Shader = load("res://shaders/ground_armor.gdshader")
	var sh_msl: Shader = load("res://shaders/missile_weathered.gdshader")
	var m: Material = null
	match key:
		"ru_hull", "us_hull", "ru_turr", "us_turr", "ru_tube", "us_tube", "ru_dish", "us_dish", "ref_steel", "ref_tank":
			var sm := ShaderMaterial.new(); sm.shader = sh_arm
			var is_us := key.begins_with("us_") or key == "ref_tank"
			var pk := 0
			if key.ends_with("_turr"): pk = 1
			elif key.ends_with("_dish"): pk = 3
			elif key.ends_with("_tube"): pk = 6
			elif key.begins_with("ref_"): pk = 5
			sm.set_shader_parameter("faction_id", 1 if is_us else 0)
			sm.set_shader_parameter("part_kind", pk)
			sm.set_shader_parameter("rust_amount", 0.72 if key.begins_with("ref_") else 0.50)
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
			m = sm
		"gunmetal":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.18, 0.19, 0.21); s.metallic = 0.88; s.roughness = 0.30
			m = s
		"dark_steel":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.14, 0.15, 0.15); s.metallic = 0.72; s.roughness = 0.48
			m = s
		"rust_iron":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.28, 0.21, 0.16); s.metallic = 0.56; s.roughness = 0.76
			var ma: Texture2D = tex_cache.get("metal_diff_4k", tex_cache.get("armor_detail_albedo", null))
			var mn: Texture2D = tex_cache.get("metal_nor_4k", tex_cache.get("armor_detail_normal", null))
			if ma: s.albedo_texture = ma
			if mn: s.normal_enabled = true; s.normal_texture = mn; s.normal_scale = 0.55
			m = s
		"rubber":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.11, 0.105, 0.095); s.metallic = 0.05; s.roughness = 0.92
			m = s
		"tracks":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.24, 0.21, 0.17); s.metallic = 0.48; s.roughness = 0.84
			var ta: Texture2D = tex_cache.get("tracks_albedo", null)
			var tn: Texture2D = tex_cache.get("tracks_normal", null)
			if ta: s.albedo_texture = ta
			if tn: s.normal_enabled = true; s.normal_texture = tn; s.normal_scale = 0.9
			m = s
		"glass":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.05, 0.14, 0.18); s.metallic = 0.78; s.roughness = 0.04
			s.clearcoat_enabled = true; s.clearcoat = 1.0
			m = s
		"optic":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.06, 0.24, 0.16); s.metallic = 0.65; s.roughness = 0.03
			s.clearcoat_enabled = true; s.clearcoat = 1.0
			m = s
		"phased":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.56, 0.49, 0.34); s.metallic = 0.14; s.roughness = 0.54
			m = s
		"cap_ru", "cap_us":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.42, 0.14, 0.11) if key == "cap_ru" else Color(0.66, 0.56, 0.36)
			s.metallic = 0.18; s.roughness = 0.62
			m = s
		"hole_burnt":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.025, 0.022, 0.022); s.metallic = 0.05; s.roughness = 0.98
			m = s
		"hazard_y":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.86, 0.64, 0.14); s.roughness = 0.62; s.metallic = 0.12
			m = s
		"hazard_r":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.74, 0.18, 0.14); s.roughness = 0.58; s.metallic = 0.14
			m = s
		"white_paint":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.84, 0.80, 0.72); s.roughness = 0.68; s.metallic = 0.10
			m = s
		"berm_sand":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.56, 0.45, 0.30); s.roughness = 0.97
			var tnor: Texture2D = tex_cache.get("terrain_nor_4k", null)
			if tnor: s.normal_enabled = true; s.normal_texture = tnor; s.normal_scale = 0.75
			m = s
		"headlight":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(1.0, 0.96, 0.82); s.emission_enabled = true
			s.emission = Color(1.0, 0.92, 0.72); s.emission_energy_multiplier = 2.0
			m = s
		"msl_ru", "msl_us":
			var sm := ShaderMaterial.new(); sm.shader = sh_msl
			sm.set_shader_parameter("ord_kind", 2)
			sm.set_shader_parameter("body_color", Color(0.74, 0.76, 0.69) if key == "msl_ru" else Color(0.86, 0.86, 0.83))
			sm.set_shader_parameter("nose_color", Color(0.92, 0.92, 0.89) if key == "msl_ru" else Color(0.28, 0.30, 0.34))
			sm.set_shader_parameter("band1_color", Color(0.90, 0.74, 0.14))
			sm.set_shader_parameter("band2_color", Color(0.76, 0.16, 0.12))
			sm.set_shader_parameter("rust_scale", 1.25)
			m = sm
		_:
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.45, 0.42, 0.36); s.roughness = 0.78
			m = s
	_matc[key] = m
	return m


static func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, sc: Vector3, rot_deg: Vector3 = Vector3.ZERO, vis_end: float = 0.0, seed_val: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh; mi.material_override = mat
	mi.position = pos; mi.scale = sc; mi.rotation_degrees = rot_deg
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
	if seed_val >= 0.0:
		mi.set_instance_shader_parameter("wear_seed", seed_val)
	parent.add_child(mi)
	return mi


# ============================================================================
# SHARED CHASSIS BUILDERS (Wheeled 8x8/6x6 military trucks & tracked hulls)
# Local space: -Z = forward, +Y = up, ground at Y = 0.0
# ============================================================================
static func _build_wheeled_chassis(root: Node3D, style: String, hull_mat: Material, tex_cache: Dictionary, vis_end: float) -> float:
	var rub := _get_mat("rubber", tex_cache)
	var dst := _get_mat("dark_steel", tex_cache)
	var gls := _get_mat("glass", tex_cache)
	var hlt := _get_mat("headlight", tex_cache)
	var rst := _get_mat("rust_iron", tex_cache)

	var axles: Array = [-2.9, 0.2, 2.8] if style == "baz6" else ([-2.9, 1.3, 3.1] if style == "fmtv6" else [-3.9, -1.6, 1.8, 3.8])
	var hull_len := 10.6 if style in ["baz8", "maz8", "hemtt8"] else (9.6 if style in ["kamaz8", "man8"] else (8.6 if style == "baz6" else 8.0))
	var hull_w := 2.95 if style in ["baz8", "maz8"] else (2.82 if style == "baz6" else 2.65)
	var wheel_r := 0.72 if style in ["baz8", "maz8", "hemtt8"] else (0.65 if style == "baz6" else 0.62)
	var deck_y := wheel_r * 2.0 + 0.25

	# Heavy steel longitudinal ladder frame + axles
	_add_part(root, _box(), dst, Vector3(0.0, wheel_r + 0.22, 0.0), Vector3(hull_w * 0.56, 0.42, hull_len * 0.94), Vector3.ZERO, vis_end)
	_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y, 0.35), Vector3(hull_w, 0.48, hull_len * 0.88), Vector3.ZERO, vis_end)
	# Side fuel tanks, battery boxes & exhaust stacks (with slight rust patina!)
	_add_part(root, _cyl(12), rst, Vector3(-hull_w * 0.46, wheel_r + 0.34, 0.1), Vector3(0.55, 1.85, 0.55), Vector3(90, 0, 0), vis_end)
	_add_part(root, _box(), dst, Vector3(hull_w * 0.45, wheel_r + 0.34, 0.1), Vector3(0.45, 0.52, 1.65), Vector3.ZERO, vis_end)
	# Rear stabilizer outrigger jacks (iconic S-400 / Patriot / SAMP-T / IRIS-T look!)
	if style in ["baz8", "maz8", "hemtt8", "man8"]:
		for sx in [-1.0, 1.0]:
			var sx_f: float = float(sx)
			for sz in [-0.2, hull_len * 0.42]:
				var sz_f: float = float(sz)
				_add_part(root, _box(), dst, Vector3(sx_f * (hull_w * 0.54), deck_y * 0.52, sz_f), Vector3(0.32, deck_y * 0.88, 0.32), Vector3.ZERO, vis_end)
				_add_part(root, _box(), rst, Vector3(sx_f * (hull_w * 0.54), 0.10, sz_f), Vector3(0.56, 0.14, 0.56), Vector3.ZERO, vis_end)

	# Heavy treaded off-road wheels + armored wheel hubs + mudguards
	for az in axles:
		var zf := float(az)
		_add_part(root, _cyl(10), dst, Vector3(0.0, wheel_r, zf), Vector3(0.26, hull_w * 0.96, 0.26), Vector3(0, 0, 90), vis_end)
		for sx in [-1.0, 1.0]:
			var wx: float = float(sx) * (hull_w * 0.49)
			_add_part(root, _cyl(16), rub, Vector3(wx, wheel_r, zf), Vector3(wheel_r * 2.0, 0.54, wheel_r * 2.0), Vector3(0, 0, 90), vis_end)
			_add_part(root, _cyl(12), hull_mat, Vector3(wx + sx * 0.04, wheel_r, zf), Vector3(wheel_r * 0.98, 0.52, wheel_r * 0.98), Vector3(0, 0, 90), vis_end)
			_add_part(root, _cyl(8), dst, Vector3(wx + sx * 0.27, wheel_r, zf), Vector3(wheel_r * 0.42, 0.12, wheel_r * 0.42), Vector3(0, 0, 90), vis_end)
			_add_part(root, _box(), hull_mat, Vector3(wx, wheel_r * 2.0 + 0.08, zf), Vector3(0.62, 0.12, wheel_r * 2.24), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(wx, wheel_r * 1.48, zf + wheel_r * 1.08), Vector3(0.54, 0.52, 0.06), Vector3(8, 0, 0), vis_end)

	# Authentic cab silhouette per real military truck (sunk slightly into frame deck — zero daylight gap!)
	var cab_z := -hull_len * 0.38
	if style == "baz6":
		# Iconic armored amphibious 6x6 hull (BAZ-5937 Osa-AKM / Sisu XA-181 Crotale NG!)
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.28, 0.18), Vector3(hull_w * 0.98, 1.18, hull_len * 0.86), Vector3.ZERO, vis_end)
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.14, -hull_len * 0.43), Vector3(hull_w * 0.94, 0.94, 1.52), Vector3(36, 0, 0), vis_end)
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y - 0.36, -hull_len * 0.46), Vector3(hull_w * 0.88, 0.62, 1.25), Vector3(-34, 0, 0), vis_end)
		_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.04, -hull_len * 0.52), Vector3(hull_w * 0.82, 0.24, 0.08), Vector3(24, 0, 0), vis_end)
		for sx in [-1.0, 1.0]:
			var sxf: float = float(sx)
			_add_part(root, _box(), dst, Vector3(sxf * 0.68, deck_y + 0.56, -hull_len * 0.415), Vector3(0.84, 0.50, 0.10), Vector3(-26, 0, 0), vis_end)
			_add_part(root, _box(), gls, Vector3(sxf * 0.68, deck_y + 0.56, -hull_len * 0.425), Vector3(0.74, 0.42, 0.08), Vector3(-26, 0, 0), vis_end)
			_add_part(root, _box(), gls, Vector3(sxf * (hull_w * 0.495), deck_y + 0.56, -hull_len * 0.26), Vector3(0.06, 0.34, 0.68), Vector3.ZERO, vis_end)
			_add_part(root, _box(), hlt, Vector3(sxf * hull_w * 0.36, deck_y + 0.06, -hull_len * 0.51), Vector3(0.28, 0.18, 0.08), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(sxf * (hull_w * 0.51), deck_y + 0.18, 0.85), Vector3(0.18, 0.38, 1.85), Vector3.ZERO, vis_end)
		_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.88, hull_len * 0.28), Vector3(hull_w * 0.66, 0.12, 1.95), Vector3.ZERO, vis_end)
		for ax in [-0.95, 0.95]:
			_add_part(root, _cyl(6), dst, Vector3(float(ax), deck_y + 2.05, hull_len * 0.38), Vector3(0.045, 2.35, 0.045), Vector3(6, 0, 0), vis_end)
		return deck_y + 0.82
	elif style == "maz8":
		for sx in [-1.0, 1.0]:
			_add_part(root, _box(), hull_mat, Vector3(sx * 0.96, deck_y + 0.84, cab_z), Vector3(0.98, 1.62, 2.75), Vector3.ZERO, vis_end)
			_add_part(root, _box(), gls, Vector3(sx * 0.96, deck_y + 1.12, cab_z - 1.38), Vector3(0.76, 0.56, 0.08), Vector3(-12, 0, 0), vis_end)
		_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.60, cab_z + 0.25), Vector3(0.92, 1.12, 2.65), Vector3.ZERO, vis_end)
	elif style == "baz8":
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.84, cab_z), Vector3(hull_w * 0.96, 1.64, 2.65), Vector3.ZERO, vis_end)
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.44, cab_z - 1.45), Vector3(hull_w * 0.92, 0.76, 0.48), Vector3(18, 0, 0), vis_end)
		_add_part(root, _box(), gls, Vector3(0.0, deck_y + 1.15, cab_z - 1.33), Vector3(hull_w * 0.78, 0.56, 0.08), Vector3(-16, 0, 0), vis_end)
	else:
		# Detailed armored tactical cab (MAN HX81 / Renault Kerax / FMTV / KamAZ-6560 / HEMTT!)
		var cab_h := 1.76 if style in ["kamaz8", "man8"] else 1.58
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + cab_h * 0.5 - 0.02, cab_z), Vector3(hull_w * 0.96, cab_h + 0.16, 2.48), Vector3.ZERO, vis_end)
		_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + cab_h + 0.06, cab_z + 0.08), Vector3(hull_w * 0.90, 0.14, 2.22), Vector3.ZERO, vis_end)
		_add_part(root, _cyl(12), dst, Vector3(0.45, deck_y + cab_h + 0.16, cab_z + 0.12), Vector3(0.72, 0.12, 0.72), Vector3.ZERO, vis_end)
		_add_part(root, _box(), dst, Vector3(0.0, deck_y + cab_h * 0.68, cab_z - 1.24), Vector3(hull_w * 0.84, 0.68, 0.08), Vector3(-8, 0, 0), vis_end)
		for sx in [-1.0, 1.0]:
			var sxf: float = float(sx)
			_add_part(root, _box(), gls, Vector3(sxf * hull_w * 0.21, deck_y + cab_h * 0.68, cab_z - 1.26), Vector3(hull_w * 0.36, 0.56, 0.07), Vector3(-8, 0, 0), vis_end)
			_add_part(root, _box(), gls, Vector3(sxf * (hull_w * 0.485), deck_y + cab_h * 0.68, cab_z - 0.18), Vector3(0.06, 0.54, 0.92), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(sxf * (hull_w * 0.52), deck_y - 0.18, cab_z - 0.08), Vector3(0.16, 0.52, 0.56), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(sxf * (hull_w * 0.56), deck_y + cab_h * 0.68, cab_z - 0.92), Vector3(0.08, 0.42, 0.18), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(sxf * (hull_w * 0.52), deck_y + cab_h * 0.82, cab_z - 0.92), Vector3(0.18, 0.04, 0.04), Vector3.ZERO, vis_end)
		_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.42, cab_z - 1.25), Vector3(hull_w * 0.78, 0.50, 0.08), Vector3.ZERO, vis_end)
		for li in [-0.14, 0.0, 0.14]:
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.42 + float(li), cab_z - 1.29), Vector3(hull_w * 0.72, 0.055, 0.05), Vector3.ZERO, vis_end)
		_add_part(root, _cyl(14), rub, Vector3(-hull_w * 0.24, deck_y + 0.78, cab_z + 1.56), Vector3(wheel_r * 1.82, 0.48, wheel_r * 1.82), Vector3(90, 0, 0), vis_end)
		_add_part(root, _cyl(10), hull_mat, Vector3(-hull_w * 0.24, deck_y + 0.78, cab_z + 1.58), Vector3(wheel_r * 0.88, 0.50, wheel_r * 0.88), Vector3(90, 0, 0), vis_end)
		_add_part(root, _cyl(6), dst, Vector3(hull_w * 0.40, deck_y + cab_h + 1.15, cab_z + 1.02), Vector3(0.04, 2.25, 0.04), Vector3(5, 0, 0), vis_end)
	_add_part(root, _box(), dst, Vector3(0.0, deck_y - 0.16, -hull_len * 0.50), Vector3(hull_w * 1.02, 0.38, 0.38), Vector3.ZERO, vis_end)
	for sx in [-1.0, 1.0]:
		var sxf2: float = float(sx)
		_add_part(root, _box(), hlt, Vector3(sxf2 * hull_w * 0.38, deck_y - 0.12, -hull_len * 0.518), Vector3(0.28, 0.18, 0.08), Vector3.ZERO, vis_end)
		_add_part(root, _box(), rst, Vector3(sxf2 * hull_w * 0.22, deck_y - 0.18, -hull_len * 0.525), Vector3(0.14, 0.20, 0.14), Vector3.ZERO, vis_end)
		_add_part(root, _cyl(8), rst, Vector3(sxf2 * hull_w * 0.48, deck_y + 1.40, cab_z + 1.32), Vector3(0.14, 1.95, 0.14), Vector3.ZERO, vis_end)
	return deck_y + 0.20


static func _build_tracked_chassis(root: Node3D, style: String, hull_mat: Material, tex_cache: Dictionary, vis_end: float) -> float:
	var trk := _get_mat("tracks", tex_cache)
	var dst := _get_mat("dark_steel", tex_cache)
	var rub := _get_mat("rubber", tex_cache)
	var hlt := _get_mat("headlight", tex_cache)
	var rst := _get_mat("rust_iron", tex_cache)

	var hlen := 8.8 if style == "gm_heavy" else (7.6 if style in ["gm_track", "leopard"] else 6.8)
	var hw := 3.45 if style == "gm_heavy" else 3.22
	var hh := 1.42 if style == "bradley" else 1.24
	var wheels := 7 if style in ["gm_heavy", "leopard"] else 6
	var wr := 0.39

	# Main armored lower & upper sloped glacis hull
	_add_part(root, _box(), hull_mat, Vector3(0.0, 0.62 + hh * 0.42, 0.0), Vector3(hw * 0.78, hh, hlen * 0.88), Vector3.ZERO, vis_end)
	_add_part(root, _box(), hull_mat, Vector3(0.0, 0.58 + hh * 0.68, 0.05), Vector3(hw * 1.01, hh * 0.36, hlen * 0.94), Vector3.ZERO, vis_end)
	# Sloped front glacis armor plate
	_add_part(root, _box(), hull_mat, Vector3(0.0, 0.98, -hlen * 0.46), Vector3(hw * 0.94, 0.72, 1.15), Vector3(32, 0, 0), vis_end)
	# Rear engine deck dark radiator grilles & exhaust pipes
	_add_part(root, _box(), dst, Vector3(0.0, 0.62 + hh * 0.92, hlen * 0.29), Vector3(hw * 0.64, 0.12, hlen * 0.26), Vector3.ZERO, vis_end)
	_add_part(root, _box(), rst, Vector3(hw * 0.44, 1.15, hlen * 0.34), Vector3(0.28, 0.28, 1.1), Vector3.ZERO, vis_end)
	# Continuous armored tracks, road wheels, drive sprockets & armored side skirts
	for sx in [-1.0, 1.0]:
		var tx: float = float(sx) * (hw * 0.43)
		_add_part(root, _box(), trk, Vector3(tx, 0.11, 0.0), Vector3(0.62, 0.16, hlen * 0.82), Vector3.ZERO, vis_end)
		_add_part(root, _box(), trk, Vector3(tx, 0.98, 0.0), Vector3(0.62, 0.14, hlen * 0.88), Vector3.ZERO, vis_end)
		_add_part(root, _box(), trk, Vector3(tx, 0.54, -hlen * 0.43), Vector3(0.62, 0.86, 0.16), Vector3(30, 0, 0), vis_end)
		_add_part(root, _box(), trk, Vector3(tx, 0.54, hlen * 0.43), Vector3(0.62, 0.86, 0.16), Vector3(-28, 0, 0), vis_end)
		# Rubber/ERA side skirts
		_add_part(root, _box(), hull_mat, Vector3(sx * (hw * 0.51), 0.98, 0.0), Vector3(0.11, 0.52, hlen * 0.92), Vector3.ZERO, vis_end)
		for wi in range(wheels):
			var frac := (float(wi) / float(wheels - 1)) - 0.5
			var wz := frac * (hlen * 0.72)
			_add_part(root, _cyl(14), rub, Vector3(tx, wr + 0.08, wz), Vector3(wr * 2.0, 0.54, wr * 2.0), Vector3(0, 0, 90), vis_end)
			_add_part(root, _cyl(10), hull_mat, Vector3(tx + sx * 0.05, wr + 0.08, wz), Vector3(wr * 1.18, 0.50, wr * 1.18), Vector3(0, 0, 90), vis_end)
		# Sprocket & idler
		for ez in [-hlen * 0.41, hlen * 0.41]:
			_add_part(root, _cyl(12), dst, Vector3(tx, 0.72, ez), Vector3(0.62, 0.54, 0.62), Vector3(0, 0, 90), vis_end)
		_add_part(root, _box(), hlt, Vector3(sx * hw * 0.36, 1.24, -hlen * 0.48), Vector3(0.24, 0.16, 0.10), Vector3.ZERO, vis_end)
	return 0.62 + hh * 0.88


# Helper: add a sealed missile canister tube with blow-off cap & burnt hollow interior!
static func _add_canister_slot(parent: Node3D, pos: Vector3, rot_deg: Vector3, diam: float, length: float, is_square: bool, tube_mat: Material, tex_cache: Dictionary, fac: String, slots_out: Array, vis_end: float) -> void:
	var holder := Node3D.new()
	holder.position = pos; holder.rotation_degrees = rot_deg
	parent.add_child(holder)
	var mesh_t: Mesh = _box() if is_square else _cyl(14)
	_add_part(holder, mesh_t, tube_mat, Vector3(0.0, length * 0.5, 0.0), Vector3(diam, length, diam), Vector3.ZERO, vis_end)
	# Stiffening reinforcement clamp rings along tube
	var dst := _get_mat("dark_steel", tex_cache)
	for rf in [0.16, 0.50, 0.84]:
		var rm: Mesh = _box() if is_square else _cyl(14)
		_add_part(holder, rm, dst, Vector3(0.0, length * rf, 0.0), Vector3(diam * 1.07, 0.14, diam * 1.07), Vector3.ZERO, vis_end)
	# Rear gas-exhaust ring
	_add_part(holder, mesh_t, dst, Vector3(0.0, 0.04, 0.0), Vector3(diam * 1.04, 0.12, diam * 1.04), Vector3.ZERO, vis_end)
	# Deep charred hollow interior disk (exposed when lid blows off after launch!)
	var hole_m: Mesh = _box() if is_square else _cyl(12)
	var hole := _add_part(holder, hole_m, _get_mat("hole_burnt", tex_cache), Vector3(0.0, length + 0.015, 0.0), Vector3(diam * 0.84, 0.05, diam * 0.84), Vector3.ZERO, vis_end)
	hole.visible = false
	# Sealed protective painted end-cap lid (vanishes / flips blown-open on launch!)
	var cap_mat := _get_mat("cap_ru" if fac == "RU" else "cap_us", tex_cache)
	var cap := _add_part(holder, mesh_t, cap_mat, Vector3(0.0, length + 0.05, 0.0), Vector3(diam * 0.96, 0.12, diam * 0.96), Vector3.ZERO, vis_end)
	# Exact missile spawn emitter node (+Y local = tube exit axis!)
	var emit := Node3D.new()
	emit.position = Vector3(0.0, length + 0.35, 0.0)
	holder.add_child(emit)
	slots_out.append({"kind": "canister", "cap": cap, "hole": hole, "emit": emit, "used": false})


# Helper: add an exposed high-detail 3D missile seated on a steel launch rail (physically disappears on launch!)
static func _add_rail_missile_slot(parent: Node3D, pos: Vector3, rot_deg: Vector3, diam: float, length: float, fac: String, tex_cache: Dictionary, slots_out: Array, vis_end: float, seed_val: float) -> void:
	var holder := Node3D.new()
	holder.position = pos; holder.rotation_degrees = rot_deg
	parent.add_child(holder)
	var dst := _get_mat("dark_steel", tex_cache)
	# Permanent steel launch rail & locking clamps (stays visible when missile is gone!)
	_add_part(holder, _box(), dst, Vector3(0.0, -diam * 0.58, 0.0), Vector3(diam * 0.38, 0.18, length * 0.86), Vector3.ZERO, vis_end)
	for cz in [-length * 0.25, length * 0.22]:
		_add_part(holder, _box(), dst, Vector3(0.0, -diam * 0.42, cz), Vector3(diam * 0.65, 0.22, 0.16), Vector3.ZERO, vis_end)
	# Detailed removable missile mesh (local -Z = nose forward!)
	var msl := Node3D.new()
	holder.add_child(msl)
	var mmat := _get_mat("msl_ru" if fac == "RU" else "msl_us", tex_cache)
	var gmet := _get_mat("gunmetal", tex_cache)
	_add_part(msl, _cyl(14), mmat, Vector3(0.0, 0.0, 0.15), Vector3(diam, length * 0.78, diam), Vector3(90, 0, 0), vis_end, seed_val)
	_add_part(msl, _cone(14), mmat, Vector3(0.0, 0.0, -length * 0.38), Vector3(diam, length * 0.28, diam), Vector3(-90, 0, 0), vis_end, seed_val)
	# Rear nozzle collar + cruciform mid-body wings & steering tail fins
	_add_part(msl, _cyl(10), gmet, Vector3(0.0, 0.0, length * 0.54), Vector3(diam * 0.72, 0.22, diam * 0.72), Vector3(90, 0, 0), vis_end)
	for fa in [0.0, 90.0]:
		_add_part(msl, _box(), mmat, Vector3(0.0, 0.0, 0.06), Vector3(diam * 2.55, 0.045, length * 0.30), Vector3(0, 0, fa + 45.0), vis_end, seed_val)
		_add_part(msl, _box(), gmet, Vector3(0.0, 0.0, length * 0.42), Vector3(diam * 2.25, 0.04, length * 0.12), Vector3(0, 0, fa + 45.0), vis_end)
	var emit := Node3D.new()
	emit.position = Vector3(0.0, 0.0, -length * 0.20)
	emit.rotation_degrees = Vector3(-90, 0, 0) # align +Y along -Z nose exit axis!
	holder.add_child(emit)
	slots_out.append({"kind": "missile", "node": msl, "emit": emit, "used": false})


# ============================================================================
# REAL 1:1 DOWNLOADED OPEN-SOURCE 3D SAM / SPAA MODELS (16 of 16 systems!)
# Sources: FlightGear OPRF Assets (GPLv2) & community open models + Poly Haven CC0 PBR
# ============================================================================
static func _build_real_sam_model(
	sid: String, fac: String,
	root: Node3D, turret_piv: Node3D, guns_piv: Node3D, radar_piv: Node3D,
	hull_mat: Material, turr_mat: Material, tube_mat: Material, dish_mat: Material,
	_gmet: Material, dst: Material, _pha: Material,
	tex_cache: Dictionary, long_slots: Array, gun_muzzles: Array, vis_end: float
) -> bool:
	match sid:
		"s400":
			# Watertight real OPRF 5P85 8x8 chassis + distinct 92N6E Grave Stone rotating radar mast + 4 towering 8.5m 48N6E3 cold-launch TPKs!
			var mh4 := _real_mesh("s300_hull.obj")
			if mh4 == null: return false
			_add_part(root, mh4, hull_mat, Vector3.ZERO, Vector3(1.04, 1.04, 1.08), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(14), dst, Vector3(0.0, 2.65, -0.55), Vector3(1.05, 0.85, 1.05), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 2.95, -0.55)
			_add_part(radar_piv, _cyl(12), dst, Vector3(0.0, 0.42, 0.0), Vector3(0.48, 1.15, 0.48), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 1.32, 0.0), Vector3(2.45, 1.35, 0.56), Vector3(-16, 0, 0), vis_end)
			_add_part(radar_piv, _box(), _pha, Vector3(0.0, 1.32, -0.30), Vector3(2.18, 1.12, 0.07), Vector3(-16, 0, 0), vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.88, 4.12), Vector3(3.08, 0.88, 2.86), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 5.40, 4.12), Vector3(2.88, 0.34, 2.55), Vector3.ZERO, vis_end)
			for hx in [-1.25, 1.25]:
				_add_part(root, _cyl(10), dst, Vector3(float(hx), 3.35, 2.65), Vector3(0.24, 3.65, 0.24), Vector3(28, 0, 0), vis_end)
			for gx in [-0.80, 0.80]:
				for gz in [3.32, 4.92]:
					_add_canister_slot(root, Vector3(float(gx), 2.12, float(gz)), Vector3.ZERO, 1.14, 8.65, false, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"s300":
			var mh := _real_mesh("s300_hull.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, vis_end)
			# 4 real removable vertical 48N6E2 TPKs seated on rear hinge of the real OPRF MAZ-543M 5P85S 8x8 truck!
			_add_part(root, _box(), dst, Vector3(0.0, 1.82, 3.82), Vector3(2.88, 0.84, 2.68), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 4.95, 3.82), Vector3(2.68, 0.30, 2.38), Vector3.ZERO, vis_end)
			for hx in [-1.18, 1.18]:
				_add_part(root, _cyl(10), dst, Vector3(float(hx), 3.10, 2.45), Vector3(0.22, 3.35, 0.22), Vector3(26, 0, 0), vis_end)
			for gx in [-0.74, 0.74]:
				for gz in [3.10, 4.55]:
					_add_canister_slot(root, Vector3(float(gx), 2.02, float(gz)), Vector3.ZERO, 1.06, 7.75, false, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"bukm2":
			var mh := _real_mesh("buk_hull.obj")
			var mt := _real_mesh("buk_turret.obj")
			if mh == null or mt == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3(0.76, 0.88, 0.96), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.72, 0.20), Vector3(2.15, 0.56, 2.15), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.74, 0.20)
			_add_part(turret_piv, mt, turr_mat, Vector3.ZERO, Vector3(0.95, 0.90, 0.88), Vector3.ZERO, vis_end)
			for tx_b in [-0.95, 0.95]:
				_add_part(turret_piv, _box(), dst, Vector3(float(tx_b), 1.25, 0.55), Vector3(0.28, 0.82, 0.62), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 1.54, 0.55)
			guns_piv.rotation_degrees.x = 28.0
			_add_part(guns_piv, _box(), dst, Vector3(0.0, -0.08, 0.0), Vector3(2.58, 0.28, 3.30), Vector3.ZERO, vis_end)
			var bi := 0
			for mx in [-0.98, -0.33, 0.33, 0.98]:
				_add_rail_missile_slot(guns_piv, Vector3(float(mx), 0.38, -0.35), Vector3.ZERO, 0.39, 5.25, fac, tex_cache, long_slots, vis_end, 0.18 + float(bi) * 0.23)
				bi += 1
			return true

		"bukm3":
			var mh := _real_mesh("buk_hull.obj")
			var mt := _real_mesh("buk_turret.obj")
			if mh == null or mt == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3(0.78, 0.90, 0.98), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.78, 0.15), Vector3(2.25, 0.58, 2.25), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.80, 0.15)
			_add_part(turret_piv, mt, turr_mat, Vector3.ZERO, Vector3(1.02, 0.92, 0.90), Vector3.ZERO, vis_end)
			for tx_b in [-1.06, 1.06]:
				_add_part(turret_piv, _box(), dst, Vector3(float(tx_b), 1.25, 0.55), Vector3(0.30, 0.84, 0.68), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 1.54, 0.55)
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.06, 0.18), Vector3(2.98, 0.32, 3.15), Vector3(-52, 0, 0), vis_end)
			for mx in [-1.14, -0.68, -0.23, 0.23, 0.68, 1.14]:
				_add_canister_slot(guns_piv, Vector3(float(mx), -0.52, 1.40), Vector3(-52, 0, 0), 0.42, 5.4, false, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"pantsir":
			var mh := _real_mesh("pantsir_hull.obj")
			var mt := _real_mesh("pantsir_turret.obj")
			if mh == null or mt == null: return false
			# Flip KamAZ-6560 8x8 hull 180 deg so armored cab sits cleanly at FRONT (-Z)!
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3(0.0, 180.0, 0.0), vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 2.02, 1.35), Vector3(2.22, 0.78, 2.22), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 2.12, 1.35)
			_add_part(turret_piv, mt, turr_mat, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.68, 0.05), Vector3(1.12, 0.82, 1.25), Vector3.ZERO, vis_end)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				for by in [1.18, 1.42]:
					gun_muzzles.append(Vector3(sxf * 0.98, float(by), -2.85))
				for row in range(3):
					for ci in range(2):
						var tx: float = sxf * (1.28 + float(ci) * 0.24)
						var ty: float = 1.05 + float(row) * 0.28
						_add_cap_slot(turret_piv, Vector3(tx, ty, -1.65), Vector3(-72, 0, 0), 0.16, false, fac, tex_cache, long_slots, vis_end, false)
			return true

		"torm2":
			var mh := _real_mesh("tor_hull.obj")
			var mt := _real_mesh("tor_turret.obj")
			if mh == null or mt == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE * 1.08, Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.05, 0.0), Vector3(2.05, 0.78, 4.35), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.56, -0.15), Vector3(2.45, 0.66, 2.45), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.58, -0.15)
			_add_part(turret_piv, mt, turr_mat, Vector3.ZERO, Vector3.ONE * 1.08, Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.88, -0.05), Vector3(1.65, 1.15, 1.85), Vector3.ZERO, vis_end)
			# 16 real vertical 4x4 9M338K cold-launch emitters inside roof hatch (zero floating lid tiles!)
			for rz in [-0.72, -0.26, 0.20, 0.66]:
				for rx in [-0.66, -0.22, 0.22, 0.66]:
					_add_cap_slot(turret_piv, Vector3(float(rx), 1.98, float(rz)), Vector3.ZERO, 0.20, false, fac, tex_cache, long_slots, vis_end, false)
			return true

		"osa":
			var mf := _real_mesh("osa_full.obj")
			if mf == null: return false
			_add_part(root, mf, hull_mat, Vector3.ZERO, Vector3.ONE * 1.08, Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.38, 0.15), Vector3(1.75, 0.82, 4.85), Vector3.ZERO, vis_end)
			for sx in [-1.0, 1.0]:
				for ci in range(3):
					var ox: float = float(sx) * (0.68 + float(ci) * 0.26)
					_add_cap_slot(root, Vector3(ox, 3.35, -1.65), Vector3(-68, 0, 0), 0.18, true, fac, tex_cache, long_slots, vis_end, false)
			return true

		"tunguska":
			var mf := _real_mesh("tunguska_full.obj")
			if mf == null: return false
			_add_part(root, mf, hull_mat, Vector3.ZERO, Vector3.ONE * 1.24, Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.18, 0.0), Vector3(2.15, 0.72, 4.55), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(16), dst, Vector3(0.0, 2.02, -0.10), Vector3(1.92, 0.72, 1.92), Vector3.ZERO, vis_end)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				for by in [2.65, 2.95]:
					gun_muzzles.append(Vector3(sxf * 1.42, float(by), -4.15))
				for row in range(2):
					for ci in range(2):
						_add_cap_slot(root, Vector3(sxf * (1.62 + float(ci) * 0.24), 2.55 + float(row) * 0.30, -1.85), Vector3(-70, 0, 0), 0.16, false, fac, tex_cache, long_slots, vis_end, false)
			return true

		"patriot":
			var mh := _real_mesh("patriot_hull.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, vis_end)
			# 4 large iconic rectangular 2x2 MIM-104E GEM-T canisters elevated on the real OPRF HEMTT 8x8 chassis!
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.76, 2.55), Vector3(2.58, 0.78, 2.58), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.88, 2.55)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.20, 0.25), Vector3(2.88, 0.52, 2.65), Vector3.ZERO, vis_end)
			for hx in [-1.18, 1.18]:
				_add_part(turret_piv, _cyl(10), dst, Vector3(float(hx), 1.45, -0.42), Vector3(0.20, 2.55, 0.20), Vector3(-12, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 0.34, 0.0)
			for row in range(2):
				for col_i in range(2):
					var px := (float(col_i) - 0.5) * 1.24
					var py := 0.35 + float(row) * 1.08
					_add_canister_slot(guns_piv, Vector3(px, py, 1.75), Vector3(-52, 0, 0), 1.04, 6.0, true, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"hawk":
			var mf := _real_mesh("hawk_launcher.obj")
			if mf == null: return false
			_add_part(root, _cyl(16), dst, Vector3(0.0, 0.38, 0.0), Vector3(1.88, 0.76, 1.88), Vector3.ZERO, vis_end)
			_add_part(turret_piv, mf, turr_mat, Vector3.ZERO, Vector3.ONE * 1.12, Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 1.45, 0.05), Vector3(1.05, 0.85, 1.25), Vector3.ZERO, vis_end)
			for mx in [-1.25, 0.0, 1.25]:
				_add_cap_slot(turret_piv, Vector3(float(mx), 3.10, -2.25), Vector3(-58, 0, 0), 0.24, false, fac, tex_cache, long_slots, vis_end, false)
			return true

		"adats":
			var mh := _real_mesh("adats_hull.obj")
			var mt := _real_mesh("adats_turret.obj")
			if mh == null or mt == null: return false
			# Flip both hull & turret 180 deg so sloped glacis & FLIR turret face FRONT (-Z), search radar in REAR (+Z)!
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE * 1.10, Vector3(0.0, 180.0, 0.0), vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.18, 0.0), Vector3(1.88, 0.78, 3.65), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 2.02, -0.05), Vector3(2.12, 0.72, 2.12), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 2.08, -0.05)
			_add_part(turret_piv, mt, turr_mat, Vector3.ZERO, Vector3.ONE * 1.10, Vector3(0.0, 180.0, 0.0), vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.62, 0.0), Vector3(1.12, 0.66, 1.25), Vector3.ZERO, vis_end)
			gun_muzzles.append(Vector3(0.0, 1.02, -3.05))
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				for row in range(2):
					for ci in range(2):
						_add_cap_slot(turret_piv, Vector3(sxf * (1.22 + float(ci) * 0.26), 0.92 + float(row) * 0.30, -1.75), Vector3(-70, 0, 0), 0.16, false, fac, tex_cache, long_slots, vis_end, false)
			return true

		"gepard":
			var mh := _real_mesh("gepard_hull.obj")
			var mt := _real_mesh("gepard_turret.obj")
			if mh == null or mt == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE * 1.08, Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 0.96, 0.0), Vector3(2.08, 0.68, 4.45), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.44, -0.10), Vector3(2.26, 0.66, 2.26), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.44, -0.10)
			# Seat Z-up gepardturret.stl ring dead-flush, upright (+Y) and twin 35mm barrels dead-forward (-Z)!
			_add_part(turret_piv, mt, turr_mat, Vector3(-1.38, 1.48, -0.35), Vector3.ONE * 1.08, Vector3(0.0, 180.0, 90.0), vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.62, 0.05), Vector3(1.22, 0.68, 1.42), Vector3.ZERO, vis_end)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				gun_muzzles.append(Vector3(sxf * 1.32, 0.98, -3.75))
				_add_part(turret_piv, _box(), dst, Vector3(sxf * 1.40, 0.88, -0.10), Vector3(0.56, 0.42, 0.88), Vector3.ZERO, vis_end)
				# 4 real removable exposed FIM-92K Stinger missiles (2+2) on Gepard 1A2 side pods!
				for row in range(2):
					_add_rail_missile_slot(turret_piv, Vector3(sxf * 1.62, 0.78 + float(row) * 0.26, -0.10), Vector3.ZERO, 0.14, 1.88, fac, tex_cache, long_slots, vis_end, 0.15 + float(row) * 0.35)
			return true

		"sampt":
			# 1:1 SAMP/T «Mamba» on real OPRF 8x8 heavy missile tractor (sam_tractor8_hull.obj): 8 vertical Aster-30 VLS TPKs + Arabel dome!
			var mh := _real_mesh("sam_tractor8_hull.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, vis_end)
			# Rear flatbed equipment shelter (desert camo matched to truck!) & hydraulic stabilizer outriggers
			_add_part(root, _box(), hull_mat, Vector3(0.0, 2.04, 0.85), Vector3(2.56, 0.68, 6.38), Vector3.ZERO, vis_end)
			for ox in [-1.52, 1.52]:
				for oz in [1.10, 4.35]:
					_add_part(root, _cyl(8), dst, Vector3(float(ox), 0.92, float(oz)), Vector3(0.26, 1.84, 0.26), Vector3.ZERO, vis_end)
					_add_part(root, _box(), dst, Vector3(float(ox), 0.08, float(oz)), Vector3(0.58, 0.16, 0.58), Vector3.ZERO, vis_end)
			# Rotating Arabel phased-array radar turret behind cab
			radar_piv.position = Vector3(0.0, 2.48, -1.05)
			_add_part(radar_piv, _cyl(12), dst, Vector3(0.0, 0.55, 0.0), Vector3(0.62, 1.15, 0.62), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 1.55, 0.0), Vector3(2.10, 1.38, 0.95), Vector3(-12, 0, 0), vis_end)
			_add_part(radar_piv, _box(), _pha, Vector3(0.0, 1.55, -0.50), Vector3(1.86, 1.14, 0.08), Vector3(-12, 0, 0), vis_end)
			# Heavy steel erection frame + EXACTLY 8 vertical Aster-30 canisters (4 cols x 2 rows) at rear!
			_add_part(root, _box(), dst, Vector3(0.0, 2.46, 3.25), Vector3(2.76, 0.42, 2.15), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 5.20, 3.25), Vector3(2.68, 0.26, 1.96), Vector3.ZERO, vis_end)
			for hx in [-1.18, 1.18]:
				_add_part(root, _cyl(10), dst, Vector3(float(hx), 3.70, 1.92), Vector3(0.20, 3.30, 0.20), Vector3(26, 0, 0), vis_end)
			for cx_s in [-0.96, -0.32, 0.32, 0.96]:
				for cz_s in [2.68, 3.82]:
					_add_canister_slot(root, Vector3(float(cx_s), 2.58, float(cz_s)), Vector3.ZERO, 0.56, 5.85, true, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"irist":
			# 1:1 IRIS-T SLM on real 8x8 cab-over military truck (pantsir_hull.obj): 8 vertical IRIS-T TPKs + TRML-4D AESA radar!
			var mh := _real_mesh("pantsir_hull.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3(0.0, 180.0, 0.0), vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 1.92, 0.80), Vector3(2.54, 0.56, 5.95), Vector3.ZERO, vis_end)
			for ox in [-1.48, 1.48]:
				for oz in [1.20, 3.85]:
					_add_part(root, _cyl(8), dst, Vector3(float(ox), 0.88, float(oz)), Vector3(0.22, 1.76, 0.22), Vector3.ZERO, vis_end)
			# Rotating TRML-4D angled AESA radar unit mid-chassis
			radar_piv.position = Vector3(0.0, 2.25, -0.75)
			_add_part(radar_piv, _cyl(12), dst, Vector3(0.0, 0.45, 0.0), Vector3(0.46, 0.95, 0.46), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 1.45, 0.0), Vector3(2.38, 1.24, 0.48), Vector3(-18, 0, 0), vis_end)
			_add_part(radar_piv, _box(), _pha, Vector3(0.0, 1.45, -0.26), Vector3(2.16, 1.02, 0.07), Vector3(-18, 0, 0), vis_end)
			# Heavy steel cradle + EXACTLY 8 vertical IRIS-T SLM canisters (4x2) at rear!
			_add_part(root, _box(), dst, Vector3(0.0, 2.24, 2.75), Vector3(2.64, 0.36, 1.92), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, 4.72, 2.75), Vector3(2.58, 0.24, 1.78), Vector3.ZERO, vis_end)
			for hx in [-1.14, 1.14]:
				_add_part(root, _cyl(8), dst, Vector3(float(hx), 3.35, 1.52), Vector3(0.18, 2.85, 0.18), Vector3(26, 0, 0), vis_end)
			for cx_i in [-0.88, -0.29, 0.29, 0.88]:
				for cz_i in [2.25, 3.25]:
					_add_canister_slot(root, Vector3(float(cx_i), 2.38, float(cz_i)), Vector3.ZERO, 0.46, 4.95, true, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"nasams":
			# 1:1 NASAMS-3 on real OPRF armored tracked launcher carrier (sam_mlrs_hull.obj): 6 elevating AMRAAM-ER canisters + Sentinel radar!
			var mh := _real_mesh("sam_mlrs_hull.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 1.48, 0.95), Vector3(2.38, 0.56, 2.38), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 1.62, 0.95)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.28, 0.0), Vector3(2.52, 0.54, 2.65), Vector3.ZERO, vis_end)
			# Compact AN/MPQ-64 Sentinel radar atop armored cab/pedestal
			radar_piv.position = Vector3(0.0, 1.85, 1.15)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.40, 0.0), Vector3(0.32, 0.82, 0.32), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.08, 0.0), Vector3(1.85, 0.98, 0.42), Vector3(-16, 0, 0), vis_end)
			_add_part(radar_piv, _box(), _pha, Vector3(0.0, 1.08, -0.23), Vector3(1.64, 0.80, 0.06), Vector3(-16, 0, 0), vis_end)
			# Elevating 6-cell (3x2) AIM-120 AMRAAM-ER rectangular canister rack!
			guns_piv.position = Vector3(0.0, 0.45, 0.10)
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.16, 0.15), Vector3(2.58, 0.28, 2.95), Vector3(-38, 0, 0), vis_end)
			for row_n in range(2):
				for col_n in range(3):
					var nx := (float(col_n) - 1.0) * 0.72
					var ny := 0.32 + float(row_n) * 0.66
					_add_canister_slot(guns_piv, Vector3(nx, ny, 1.35), Vector3(-52, 0, 0), 0.58, 4.45, true, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true

		"crotale":
			# 1:1 Crotale NG (VT-1) on real OPRF 8x8 armored APC hull (road_stryker.obj): 8 VT-1 tubes (4+4) + optical FLIR + TRS 2630 radar!
			var mh := _real_mesh("road_stryker.obj")
			if mh == null: return false
			_add_part(root, mh, hull_mat, Vector3.ZERO, Vector3.ONE * 1.18, Vector3.ZERO, vis_end)
			_add_part(root, _cyl(18), dst, Vector3(0.0, 2.02, 0.28), Vector3(2.05, 0.54, 2.05), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, 2.18, 0.28)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.62, 0.05), Vector3(1.68, 1.18, 2.10), Vector3.ZERO, vis_end)
			# Central Ku-band tracking radar dish + EO/IR thermal sensor ball
			_add_part(turret_piv, _sph(14, 8), dish_mat, Vector3(0.0, 0.78, -1.06), Vector3(0.86, 0.86, 0.34), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _sph(12, 8), _get_mat("optic", tex_cache), Vector3(0.54, 1.36, -0.68), Vector3(0.42, 0.42, 0.42), Vector3.ZERO, vis_end)
			# Tall rotating S-band TRS 2630 surveillance radar!
			radar_piv.position = Vector3(0.0, 1.24, 0.48)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.42, 0.0), Vector3(0.28, 0.88, 0.28), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.05, 0.0), Vector3(2.28, 0.74, 0.26), Vector3(-10, 0, 0), vis_end)
			_add_part(radar_piv, _box(), _pha, Vector3(0.0, 1.05, -0.15), Vector3(2.06, 0.58, 0.06), Vector3(-10, 0, 0), vis_end)
			# EXACTLY 8 sleek VT-1 launch canisters (4 left + 4 right, 2x2 pods!)
			guns_piv.position = Vector3(0.0, 0.68, 0.05)
			for sx_c in [-1.0, 1.0]:
				var sxf_c := float(sx_c)
				_add_part(guns_piv, _box(), dst, Vector3(sxf_c * 1.12, 0.0, 0.0), Vector3(0.42, 0.68, 1.45), Vector3.ZERO, vis_end)
				for row_c in range(2):
					for col_c in range(2):
						var tx_c := sxf_c * (1.28 + float(col_c) * 0.36)
						var ty_c := -0.18 + float(row_c) * 0.36
						_add_canister_slot(guns_piv, Vector3(tx_c, ty_c, 1.25), Vector3(-66, 0, 0), 0.30, 2.95, false, tube_mat, tex_cache, fac, long_slots, vis_end)
			return true
	return false


# ============================================================================
# BUILD ANY OF THE 16 REAL-WORLD 1:1 SAM / SPAA VEHICLES!
# ============================================================================
static func build_sam_vehicle(spec: Dictionary, fac: String, tex_cache: Dictionary, parent: Node3D, scale_mul: float = 1.0, vis_end: float = 0.0) -> Dictionary:
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_mul
	parent.add_child(root)

	var sid := String(spec.get("id", "bukm2"))
	var ch_style := String(spec.get("chassis", "gm_track"))
	var is_ru := (fac == "RU")
	var hull_mat := _get_mat("ru_hull" if is_ru else "us_hull", tex_cache)
	var turr_mat := _get_mat("ru_turr" if is_ru else "us_turr", tex_cache)
	var tube_mat := _get_mat("ru_tube" if is_ru else "us_tube", tex_cache)
	var dish_mat := _get_mat("ru_dish" if is_ru else "us_dish", tex_cache)
	var gmet := _get_mat("gunmetal", tex_cache)
	var dst := _get_mat("dark_steel", tex_cache)
	var opt := _get_mat("optic", tex_cache)
	var pha := _get_mat("phased", tex_cache)
	var wht := _get_mat("white_paint", tex_cache)

	var real_ids := [
		"s400", "s300", "bukm2", "bukm3", "pantsir", "torm2", "osa", "tunguska",
		"patriot", "sampt", "irist", "nasams", "hawk", "crotale", "adats", "gepard",
	]
	var use_real := (sid in real_ids)
	var deck_y := 0.0
	if not use_real:
		if ch_style in ["baz8", "maz8", "kamaz8", "hemtt8", "man8", "fmtv6", "baz6"]:
			deck_y = _build_wheeled_chassis(root, ch_style, hull_mat, tex_cache, vis_end)
		else:
			deck_y = _build_tracked_chassis(root, ch_style, hull_mat, tex_cache, vis_end)

	var turret_piv := Node3D.new()
	turret_piv.position = Vector3(0.0, deck_y, 0.0 if ch_style == "baz6" else (0.65 if (not use_real and ch_style in ["baz8", "maz8", "kamaz8", "hemtt8", "man8", "fmtv6"]) else 0.0))
	root.add_child(turret_piv)
	var guns_piv := Node3D.new()
	turret_piv.add_child(guns_piv)
	var radar_piv := Node3D.new()
	turret_piv.add_child(radar_piv)

	var long_slots: Array = []
	var short_slots: Array = []
	var gun_muzzles: Array = []

	if use_real:
		var built_ok := _build_real_sam_model(sid, fac, root, turret_piv, guns_piv, radar_piv, hull_mat, turr_mat, tube_mat, dish_mat, gmet, dst, pha, tex_cache, long_slots, gun_muzzles, vis_end)
		if not built_ok:
			use_real = false
			if ch_style in ["baz8", "maz8", "kamaz8", "hemtt8", "man8", "fmtv6", "baz6"]:
				deck_y = _build_wheeled_chassis(root, ch_style, hull_mat, tex_cache, vis_end)
			else:
				deck_y = _build_tracked_chassis(root, ch_style, hull_mat, tex_cache, vis_end)
			turret_piv.position.y = deck_y

	match ("" if use_real else sid):
		"":
			pass
		"s400", "s300":
			# 1:1 5P85SM2 / 5P85TE2 TEL: equipment bay + 92N6E radar + EXACTLY 4 massive vertical cold-launch ТПК (NO fake roof gun!)
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.92, -0.75), Vector3(2.45, 1.75, 3.15), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.85, -1.35)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.55, 0.0), Vector3(0.45, 1.1, 0.45), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 1.45, 0.0), Vector3(2.2, 1.25, 0.55), Vector3(-16, 0, 0), vis_end)
			_add_part(radar_piv, _box(), pha, Vector3(0.0, 1.45, -0.30), Vector3(1.95, 1.02, 0.08), Vector3(-16, 0, 0), vis_end)
			# Heavy steel cradle + 4 giant vertical 7.8m 48N6E canisters at rear (exact 1:1!)
			_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.35, 3.35), Vector3(2.96, 0.55, 2.65), Vector3.ZERO, vis_end)
			for gx in [-0.78, 0.78]:
				for gz in [2.58, 4.12]:
					_add_canister_slot(root, Vector3(float(gx), deck_y + 0.55, float(gz)), Vector3.ZERO, 1.12, 7.8, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"osa":
			# 1:1 9K33M3 Osa-AKM (9A33BM3) on amphibious 6x6 BAZ-5937: 6 square TPKs (3+3) + oval search radar + central round tracker + twin command dishes!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.62, 0.15), Vector3(2.15, 1.15, 2.35), Vector3.ZERO, vis_end)
			# Central round target-tracking radar dish + twin flanking missile-command dishes
			_add_part(turret_piv, _sph(16, 10), dish_mat, Vector3(0.0, 1.55, -0.58), Vector3(1.38, 1.38, 0.42), Vector3(-10, 0, 0), vis_end)
			for sx in [-1.0, 1.0]:
				_add_part(turret_piv, _sph(12, 8), dish_mat, Vector3(float(sx) * 0.92, 1.32, -0.68), Vector3(0.56, 0.56, 0.24), Vector3.ZERO, vis_end)
			# Tall rotating oval surveillance radar (1S51 Land Roll) seated solidly on turret roof collar
			radar_piv.position = Vector3(0.0, 1.15, 0.28)
			_add_part(radar_piv, _cyl(12), dst, Vector3(0.0, 0.08, 0.0), Vector3(0.56, 0.22, 0.56), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.72, 0.0), Vector3(0.32, 1.48, 0.32), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.48, 0.0), Vector3(2.65, 0.78, 0.28), Vector3(-8, 0, 0), vis_end)
			# EXACTLY 6 rectangular 9M33M3 sealed launch containers (3 left + 3 right) elevating with guns_piv!
			guns_piv.position = Vector3(0.0, 0.85, 0.15)
			for sx in [-1.0, 1.0]:
				for ci in range(3):
					var ox: float = float(sx) * (1.28 + float(ci) * 0.36)
					_add_canister_slot(guns_piv, Vector3(ox, -0.10, 1.35), Vector3(-68, 0, 0), 0.33, 3.45, true, tube_mat, tex_cache, fac, long_slots, vis_end)

		"bukm2":
			# 1:1 BUK-M2 TELAR (9A317): armored turret + sloped 9S36 front phased-array + EXACTLY 4 EXPOSED 9M317 missiles!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.72, 0.25), Vector3(2.55, 1.32, 3.45), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), pha, Vector3(0.0, 1.05, -1.58), Vector3(2.05, 1.12, 0.85), Vector3(-28, 0, 0), vis_end)
			_add_part(turret_piv, _box(), opt, Vector3(0.95, 1.48, -0.95), Vector3(0.42, 0.36, 0.45), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 1.55, 0.65)
			guns_piv.rotation_degrees.x = 28.0
			_add_part(guns_piv, _box(), dst, Vector3(0.0, -0.10, 0.0), Vector3(2.65, 0.28, 3.6), Vector3.ZERO, vis_end)
			var bi := 0
			for mx in [-1.02, -0.34, 0.34, 1.02]:
				_add_rail_missile_slot(guns_piv, Vector3(float(mx), 0.48, -0.35), Vector3.ZERO, 0.42, 5.45, fac, tex_cache, long_slots, vis_end, 0.18 + float(bi) * 0.23)
				bi += 1

		"bukm3":
			# 1:1 Modernized BUK-M3 (9A317M): EXACTLY 6 angled sealed 9M317M canister tubes + sharp phased-array turret!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.78, 0.20), Vector3(2.70, 1.42, 3.60), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), pha, Vector3(0.0, 1.12, -1.68), Vector3(2.20, 1.18, 0.75), Vector3(-26, 0, 0), vis_end)
			_add_part(turret_piv, _box(), opt, Vector3(-1.05, 1.58, -0.85), Vector3(0.45, 0.42, 0.48), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 1.48, 0.65)
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.12, 0.20), Vector3(3.05, 0.32, 3.2), Vector3(-52, 0, 0), vis_end)
			for mx in [-1.18, -0.71, -0.24, 0.24, 0.71, 1.18]:
				_add_canister_slot(guns_piv, Vector3(float(mx), -0.55, 1.45), Vector3(-52, 0, 0), 0.44, 5.5, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"pantsir":
			# 1:1 Pantsir-S1 8x8 KamAZ: EXACTLY 12 side 57E6E TPKs (6+6) + 2x2 30mm 2A38M cannons + dual-face SOC radar!
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.85, 0.55), Vector3(2.55, 1.62, 5.85), Vector3.ZERO, vis_end)
			turret_piv.position = Vector3(0.0, deck_y + 1.66, 0.85)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.78, 0.0), Vector3(1.88, 1.48, 2.25), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), pha, Vector3(0.0, 1.15, -1.16), Vector3(1.25, 0.92, 0.24), Vector3(-14, 0, 0), vis_end)
			_add_part(turret_piv, _sph(12, 8), opt, Vector3(0.68, 1.68, -0.68), Vector3(0.46, 0.46, 0.46), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.85, 0.35)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.32, 0.0), Vector3(0.36, 0.65, 0.36), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.18, 0.0), Vector3(2.45, 1.15, 0.28), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), pha, Vector3(0.0, 1.18, -0.16), Vector3(2.20, 0.92, 0.06), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 0.92, 0.0)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				_add_part(guns_piv, _box(), dst, Vector3(sxf * 1.12, -0.05, -0.25), Vector3(0.36, 0.56, 1.35), Vector3.ZERO, vis_end)
				for by in [-0.14, 0.14]:
					_add_part(guns_piv, _cyl(8), gmet, Vector3(sxf * 1.14, float(by), -1.95), Vector3(0.09, 2.95, 0.09), Vector3(90, 0, 0), vis_end)
					gun_muzzles.append(Vector3(sxf * 1.14, float(by), -3.45))
				for row in range(3):
					for col_i in range(2):
						var tx: float = sxf * (1.48 + float(col_i) * 0.29)
						var ty := -0.35 + float(row) * 0.34
						_add_canister_slot(guns_piv, Vector3(tx, ty, 1.45), Vector3(-68, 0, 0), 0.25, 3.35, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"torm2":
			# 1:1 Tor-M2 (9A331M2): tall turret housing EXACTLY 16 vertical cold-launch 9M338K cells (4x4 grid inside roof!)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 1.25, 0.0), Vector3(2.85, 2.38, 3.55), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), pha, Vector3(0.0, 1.55, -1.84), Vector3(1.85, 1.35, 0.32), Vector3(-18, 0, 0), vis_end)
			_add_part(turret_piv, _sph(12, 8), opt, Vector3(-1.02, 2.02, -1.45), Vector3(0.46, 0.46, 0.46), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 2.58, 1.15)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.35, 0.0), Vector3(0.38, 0.72, 0.38), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.05, 0.0), Vector3(2.85, 0.78, 0.42), Vector3(-10, 0, 0), vis_end)
			for sx in [-1.0, 1.0]:
				_add_part(turret_piv, _box(), dst, Vector3(float(sx) * 1.24, 2.75, -0.15), Vector3(0.14, 0.85, 2.15), Vector3(0, 0, float(sx) * -18), vis_end)
			for rz in [-0.88, -0.34, 0.20, 0.74]:
				for rx in [-0.75, -0.25, 0.25, 0.75]:
					_add_canister_slot(turret_piv, Vector3(float(rx), 1.25, float(rz)), Vector3.ZERO, 0.34, 1.28, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"tunguska":
			# 1:1 2S6M1 Tunguska: wide turret + 4x30mm 2A38M + EXACTLY 8 side 9M311-1M canisters (4+4) + rear radar + front dish!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.72, 0.0), Vector3(2.45, 1.32, 2.75), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _sph(14, 8), dish_mat, Vector3(0.0, 0.88, -1.45), Vector3(1.18, 1.18, 0.42), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.55, 0.92)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.42, 0.0), Vector3(0.32, 0.84, 0.32), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _sph(14, 8), dish_mat, Vector3(0.0, 1.18, 0.0), Vector3(2.45, 0.92, 0.45), Vector3(-12, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 0.78, -0.15)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				_add_part(guns_piv, _box(), dst, Vector3(sxf * 1.36, 0.0, -0.25), Vector3(0.38, 0.56, 1.4), Vector3.ZERO, vis_end)
				for by in [-0.14, 0.14]:
					_add_part(guns_piv, _cyl(8), gmet, Vector3(sxf * 1.38, float(by), -2.1), Vector3(0.095, 3.25, 0.095), Vector3(90, 0, 0), vis_end)
					gun_muzzles.append(Vector3(sxf * 1.38, float(by), -3.7))
				for row in range(2):
					for ci in range(2):
						_add_canister_slot(guns_piv, Vector3(sxf * (1.76 + float(ci) * 0.28), -0.16 + float(row) * 0.32, 1.25), Vector3(-72, 0, 0), 0.24, 2.75, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"patriot":
			# 1:1 MIM-104E Patriot PAC-2 GEM-T (anti-aircraft M901 launcher): EXACTLY 4 large rectangular tilted canisters (2x2) + AN/MPQ-65 radar!
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.65, -0.75), Vector3(2.45, 1.25, 2.65), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.35, -1.45)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 0.95, 0.0), Vector3(2.25, 1.65, 0.68), Vector3(-28, 0, 0), vis_end)
			_add_part(radar_piv, _cyl(18), pha, Vector3(0.0, 0.95, -0.36), Vector3(1.55, 0.08, 1.55), Vector3(62, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 0.45, 1.95)
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.20, 0.20), Vector3(2.95, 0.42, 2.65), Vector3.ZERO, vis_end)
			for row in range(2):
				for col_i in range(2):
					var px := (float(col_i) - 0.5) * 1.28
					var py := 0.45 + float(row) * 1.12
					_add_canister_slot(guns_piv, Vector3(px, py, 1.85), Vector3(-52, 0, 0), 1.08, 6.15, true, tube_mat, tex_cache, fac, long_slots, vis_end)

		"crotale":
			_add_part(turret_piv, _cyl(18), dst, Vector3(0.0, 0.04, 0.0), Vector3(1.96, 0.34, 1.96), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.64, 0.0), Vector3(1.78, 1.24, 2.08), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.64, -1.04), Vector3(1.52, 0.96, 0.34), Vector3(16, 0, 0), vis_end)
			_add_part(turret_piv, _sph(16, 10), dish_mat, Vector3(0.0, 0.78, -1.20), Vector3(0.96, 0.96, 0.34), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _cyl(10), dst, Vector3(0.0, 0.78, -1.36), Vector3(0.18, 0.22, 0.18), Vector3(90, 0, 0), vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.62, 0.92, -0.98), Vector3(0.44, 0.44, 0.38), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _cyl(10), opt, Vector3(0.62, 0.92, -1.18), Vector3(0.28, 0.06, 0.28), Vector3(90, 0, 0), vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(-0.62, 0.92, -0.98), Vector3(0.36, 0.34, 0.34), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _cyl(10), opt, Vector3(-0.62, 0.92, -1.16), Vector3(0.20, 0.06, 0.20), Vector3(90, 0, 0), vis_end)
			radar_piv.position = Vector3(0.0, 1.20, 0.36)
			_add_part(radar_piv, _cyl(14), dst, Vector3(0.0, 0.08, 0.0), Vector3(0.62, 0.28, 0.62), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.48, 0.0), Vector3(0.34, 1.06, 0.34), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.02, 0.0), Vector3(2.48, 0.66, 0.30), Vector3(-12, 0, 0), vis_end)
			_add_part(radar_piv, _box(), pha, Vector3(0.0, 1.02, -0.16), Vector3(2.22, 0.48, 0.06), Vector3(-12, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 0.72, 0.0)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				_add_part(guns_piv, _box(), dst, Vector3(sxf * 1.12, 0.16, 0.0), Vector3(0.88, 0.56, 1.15), Vector3(20, 0, 0), vis_end)
				_add_part(guns_piv, _cyl(12), dst, Vector3(sxf * 0.92, 0.06, 0.0), Vector3(0.46, 0.34, 0.46), Vector3(0, 0, 90), vis_end)
				for row in range(2):
					for ci in range(2):
						_add_canister_slot(guns_piv, Vector3(sxf * (1.16 + float(ci) * 0.32), -0.18 + float(row) * 0.34, 1.10), Vector3(-70, 0, 0), 0.28, 2.85, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"sampt", "irist":
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.78, -0.45), Vector3(2.50, 1.66, 3.25), Vector3.ZERO, vis_end)
			for sx in [-1.0, 1.0]:
				_add_part(root, _box(), dst, Vector3(float(sx) * 1.26, deck_y + 0.86, -0.45), Vector3(0.06, 0.72, 1.65), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(14), dst, Vector3(0.0, deck_y + 1.62, -0.50), Vector3(0.92, 0.32, 0.92), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.56, -1.15)
			_add_part(radar_piv, _cyl(12), dst, Vector3(0.0, 0.48, 0.0), Vector3(0.46, 1.12, 0.46), Vector3.ZERO, vis_end)
			if sid == "sampt":
				_add_part(radar_piv, _sph(16, 10), wht, Vector3(0.0, 1.38, 0.0), Vector3(1.98, 1.48, 1.18), Vector3.ZERO, vis_end)
				_add_part(radar_piv, _cyl(14), dst, Vector3(0.0, 0.88, 0.0), Vector3(1.12, 0.18, 1.12), Vector3.ZERO, vis_end)
			else:
				_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 1.45, 0.0), Vector3(2.58, 1.48, 0.38), Vector3(-16, 0, 0), vis_end)
				_add_part(radar_piv, _box(), pha, Vector3(0.0, 1.45, -0.21), Vector3(2.34, 1.24, 0.06), Vector3(-16, 0, 0), vis_end)
			var is_sq := (sid == "irist")
			var t_h := 5.8 if sid == "sampt" else 4.9
			_add_part(root, _box(), dst, Vector3(0.0, deck_y + 0.22, 2.84), Vector3(2.78, 0.56, 1.72), Vector3.ZERO, vis_end)
			_add_part(root, _box(), dst, Vector3(0.0, deck_y + t_h * 0.52, 2.84), Vector3(2.68, 0.26, 1.56), Vector3.ZERO, vis_end)
			for hx in [-1.18, 1.18]:
				_add_part(root, _cyl(10), dst, Vector3(float(hx), deck_y + 1.55, 1.62), Vector3(0.20, 2.95, 0.20), Vector3(32, 0, 0), vis_end)
			for col_i in range(4):
				for row in range(2):
					var px := (float(col_i) - 1.5) * 0.66
					var pz := 2.45 + float(row) * 0.78
					_add_canister_slot(root, Vector3(px, deck_y + 0.30, pz), Vector3.ZERO, 0.56, t_h, is_sq, tube_mat, tex_cache, fac, long_slots, vis_end)

		"nasams":
			_add_part(root, _box(), hull_mat, Vector3(0.0, deck_y + 0.32, -0.72), Vector3(2.35, 0.74, 1.68), Vector3.ZERO, vis_end)
			_add_part(root, _cyl(14), dst, Vector3(0.0, deck_y + 0.68, -0.70), Vector3(0.76, 0.26, 0.76), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 0.92, -1.35)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, -0.18, 0.0), Vector3(0.38, 1.48, 0.38), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), turr_mat, Vector3(0.0, 0.65, 0.0), Vector3(1.88, 1.08, 0.38), Vector3(-18, 0, 0), vis_end)
			_add_part(radar_piv, _box(), pha, Vector3(0.0, 0.65, -0.21), Vector3(1.66, 0.86, 0.06), Vector3(-18, 0, 0), vis_end)
			_add_part(turret_piv, _cyl(18), dst, Vector3(0.0, 0.16, 0.55), Vector3(2.38, 0.52, 2.38), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.38, 0.65), Vector3(2.42, 0.32, 1.95), Vector3.ZERO, vis_end)
			for tx_n in [-1.14, 1.14]:
				_add_part(turret_piv, _box(), turr_mat, Vector3(float(tx_n), 0.78, 0.72), Vector3(0.24, 0.76, 0.72), Vector3.ZERO, vis_end)
				_add_part(turret_piv, _cyl(8), dst, Vector3(float(tx_n) * 0.82, 1.08, 0.02), Vector3(0.16, 1.52, 0.16), Vector3(-18, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 0.58, 0.85)
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.56, 0.12), Vector3(2.32, 1.54, 0.34), Vector3(-56, 0, 0), vis_end)
			for row in range(2):
				for col_i in range(3):
					var px := (float(col_i) - 1.0) * 0.72
					var py := 0.20 + float(row) * 0.68
					_add_canister_slot(guns_piv, Vector3(px, py, 1.35), Vector3(-56, 0, 0), 0.60, 4.45, true, tube_mat, tex_cache, fac, long_slots, vis_end)

		"hawk":
			# 1:1 M727 SP I-Hawk: EXACTLY 3 massive classic exposed white MIM-23B Hawk missiles + twin illuminator dishes!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.62, 0.0), Vector3(2.55, 1.12, 2.95), Vector3.ZERO, vis_end)
			radar_piv.position = Vector3(0.0, 1.32, -0.85)
			for dx in [-0.72, 0.72]:
				_add_part(radar_piv, _sph(14, 8), dish_mat, Vector3(float(dx), 0.62, 0.0), Vector3(1.15, 1.15, 0.42), Vector3(-14, 0, 0), vis_end)
			guns_piv.position = Vector3(0.0, 1.35, 0.65)
			guns_piv.rotation_degrees.x = 26.0
			_add_part(guns_piv, _box(), dst, Vector3(0.0, 0.0, 0.0), Vector3(3.05, 0.28, 2.2), Vector3.ZERO, vis_end)
			var hi := 0
			for mx in [-1.15, 0.0, 1.15]:
				_add_rail_missile_slot(guns_piv, Vector3(float(mx), 0.62, -0.15), Vector3.ZERO, 0.42, 5.25, fac, tex_cache, long_slots, vis_end, 0.14 + float(hi) * 0.28)
				hi += 1

		"adats":
			# 1:1 MIM-146 ADATS on M2 Bradley: FLIR turret + 25mm M242 Bushmaster + EXACTLY 8 side canisters (4+4)!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.75, 0.0), Vector3(2.35, 1.38, 2.65), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _box(), dst, Vector3(0.0, 0.85, -1.42), Vector3(0.95, 0.78, 0.45), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _cyl(12), opt, Vector3(-0.24, 0.88, -1.66), Vector3(0.32, 0.08, 0.32), Vector3(90, 0, 0), vis_end)
			_add_part(turret_piv, _cyl(12), opt, Vector3(0.24, 0.88, -1.66), Vector3(0.32, 0.08, 0.32), Vector3(90, 0, 0), vis_end)
			radar_piv.position = Vector3(0.0, 1.62, 0.82)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 0.55, 0.0), Vector3(2.15, 0.65, 0.32), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 0.88, -0.15)
			_add_part(guns_piv, _cyl(10), gmet, Vector3(0.0, 0.0, -2.25), Vector3(0.11, 2.85, 0.11), Vector3(90, 0, 0), vis_end)
			gun_muzzles.append(Vector3(0.0, 0.0, -3.7))
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				for row in range(2):
					for ci in range(2):
						_add_canister_slot(guns_piv, Vector3(sxf * (1.42 + float(ci) * 0.32), -0.14 + float(row) * 0.34, 1.15), Vector3(-70, 0, 0), 0.27, 2.85, false, tube_mat, tex_cache, fac, long_slots, vis_end)

		"gepard", _:
			# 1:1 FlakPz Gepard 1A2 on Leopard 1: twin external 35mm Oerlikon KDA + front/rear radars + EXACTLY 4 exposed Stingers (2+2)!
			_add_part(turret_piv, _box(), turr_mat, Vector3(0.0, 0.72, 0.0), Vector3(2.38, 1.32, 2.95), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _sph(16, 10), dish_mat, Vector3(0.0, 0.92, -1.68), Vector3(1.38, 1.38, 0.45), Vector3.ZERO, vis_end)
			_add_part(turret_piv, _cyl(10), dst, Vector3(0.0, 0.92, -1.92), Vector3(0.22, 0.35, 0.22), Vector3(90, 0, 0), vis_end)
			radar_piv.position = Vector3(0.0, 1.56, 1.05)
			_add_part(radar_piv, _cyl(10), dst, Vector3(0.0, 0.48, 0.0), Vector3(0.32, 0.96, 0.32), Vector3.ZERO, vis_end)
			_add_part(radar_piv, _box(), dish_mat, Vector3(0.0, 1.15, 0.0), Vector3(2.85, 0.62, 0.36), Vector3.ZERO, vis_end)
			guns_piv.position = Vector3(0.0, 0.80, 0.0)
			for sx in [-1.0, 1.0]:
				var sxf: float = float(sx)
				_add_part(guns_piv, _box(), turr_mat, Vector3(sxf * 1.48, 0.0, 0.0), Vector3(0.56, 0.68, 1.85), Vector3.ZERO, vis_end)
				_add_part(guns_piv, _cyl(10), gmet, Vector3(sxf * 1.48, 0.04, -2.55), Vector3(0.13, 3.85, 0.13), Vector3(90, 0, 0), vis_end)
				_add_part(guns_piv, _cyl(10), dst, Vector3(sxf * 1.48, 0.04, -4.42), Vector3(0.19, 0.42, 0.19), Vector3(90, 0, 0), vis_end)
				gun_muzzles.append(Vector3(sxf * 1.48, 0.04, -4.65))
				for row in range(2):
					_add_rail_missile_slot(guns_piv, Vector3(sxf * 1.92, -0.14 + float(row) * 0.28, -0.15), Vector3.ZERO, 0.15, 1.95, fac, tex_cache, long_slots, vis_end, randf())

	# Muzzle flash node attached to guns_piv
	var fl_mat := StandardMaterial3D.new()
	fl_mat.albedo_color = Color(1.0, 0.90, 0.42); fl_mat.emission_enabled = true
	fl_mat.emission = Color(1.0, 0.72, 0.16); fl_mat.emission_energy_multiplier = 8.0
	var flash_node := _add_part(guns_piv, _sph(8, 5), fl_mat, Vector3(0.0, 0.08, -3.6), Vector3(0.8, 0.8, 1.9), Vector3.ZERO)
	flash_node.visible = false
	flash_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return {
		"root": root,
		"turret_node": turret_piv,
		"guns_node": guns_piv,
		"radar_node": radar_piv,
		"flash_node": flash_node,
		"long_slots": long_slots,
		"short_slots": short_slots,
		"gun_muzzles": gun_muzzles,
		"spec": spec,
	}


# Visually synchronize physical missiles on rails & blown-open VLS canister lids with live ammo counts!
static func sync_sam_visual_ammo(sam: Dictionary, long_cur: int, short_cur: int) -> void:
	for pair in [[sam.get("long_slots", []), long_cur], [sam.get("short_slots", []), short_cur]]:
		var slots: Array = pair[0]
		var rem: int = int(pair[1])
		var n := slots.size()
		for i in range(n):
			var sl: Dictionary = slots[i]
			var loaded := (i < rem)
			sl["used"] = not loaded
			if String(sl["kind"]) == "missile":
				var mn: Node3D = sl.get("node", null)
				if mn != null and is_instance_valid(mn):
					mn.visible = loaded
			else:
				var cap: Node3D = sl.get("cap", null)
				var hole: Node3D = sl.get("hole", null)
				var hl := bool(sl.get("hide_lid", false))
				if cap != null and is_instance_valid(cap):
					cap.visible = loaded and not hl
				if hole != null and is_instance_valid(hole):
					hole.visible = (not loaded) and not hl


# Consume the top-most loaded physical slot and return its EXACT 3D world spawn point & launch direction!
static func pop_sam_launch_slot(sam: Dictionary, is_long: bool, new_ammo: int, fallback_pos: Vector3, fallback_dir: Vector3) -> Dictionary:
	var slots: Array = sam.get("long_slots" if is_long else "short_slots", [])
	var emit_pos := fallback_pos
	var emit_dir := fallback_dir
	if not slots.is_empty():
		var idx := clampi(new_ammo, 0, slots.size() - 1)
		var sl: Dictionary = slots[idx]
		var em: Node3D = sl.get("emit", null)
		if em != null and is_instance_valid(em):
			emit_pos = em.global_position
			emit_dir = em.global_transform.basis.y.normalized()
	return {"pos": emit_pos, "dir": emit_dir}


# ============================================================================
# HIGH-DETAIL WEATHERED MAIN BATTLE TANKS (T-90M «Прорыв» & M1A2 SEP v3 Abrams)
# ============================================================================
static func build_detailed_tank(fac: String, tex_cache: Dictionary, parent: Node3D, scale_mul: float = 1.0, vis_end: float = 4800.0) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_mul
	parent.add_child(root)

	var is_ru := (fac == "RU")
	var tid := "t90m" if is_ru else "t84"
	var hmat := _get_mat("ru_hull" if is_ru else "us_hull", tex_cache)
	var tmat := _get_mat("ru_turr" if is_ru else "us_turr", tex_cache)
	var gmet := _get_mat("gunmetal", tex_cache)

	var h_path := "res://assets/models/urban/tank_%s_hull.obj" % tid
	var t_path := "res://assets/models/urban/tank_%s_turret.obj" % tid
	var b_path := "res://assets/models/urban/tank_%s_barrel.obj" % tid
	var h_mesh: Mesh = load(h_path) as Mesh if ResourceLoader.exists(h_path) else null
	var t_mesh: Mesh = load(t_path) as Mesh if ResourceLoader.exists(t_path) else null
	var b_mesh: Mesh = load(b_path) as Mesh if ResourceLoader.exists(b_path) else null
	if h_mesh != null and t_mesh != null and b_mesh != null:
		var h_mi := MeshInstance3D.new()
		h_mi.mesh = h_mesh; h_mi.material_override = hmat
		h_mi.visibility_range_end = vis_end; h_mi.visibility_range_end_margin = 200.0
		root.add_child(h_mi)
		var tur_piv := Node3D.new()
		tur_piv.position = Vector3(0.0, 1.38 if is_ru else 1.42, -0.05 if is_ru else -0.10)
		root.add_child(tur_piv)
		var t_mi := MeshInstance3D.new()
		t_mi.mesh = t_mesh; t_mi.material_override = tmat
		t_mi.visibility_range_end = vis_end; t_mi.visibility_range_end_margin = 200.0
		tur_piv.add_child(t_mi)
		var b_mi := MeshInstance3D.new()
		b_mi.mesh = b_mesh; b_mi.material_override = gmet
		b_mi.position = Vector3(0.0, 0.30, -1.25)
		b_mi.visibility_range_end = vis_end; b_mi.visibility_range_end_margin = 200.0
		tur_piv.add_child(b_mi)
		return root

	var dst := _get_mat("dark_steel", tex_cache)
	var opt := _get_mat("optic", tex_cache)
	var rst := _get_mat("rust_iron", tex_cache)
	var deck_y := _build_tracked_chassis(root, "gm_track" if is_ru else "leopard", hmat, tex_cache, vis_end)

	if is_ru:
		# === T-90M «ПРОРЫВ» ===
		# Glacis Relikt ERA explosive reactive armor brick array
		for ei in range(-3, 4):
			_add_part(root, _box(), tmat, Vector3(float(ei) * 0.40, 1.24, -3.15), Vector3(0.36, 0.16, 0.62), Vector3(26, 0, 0), vis_end)
		# Low-profile welded hexagonal turret + signature V-wedge Relikt ERA cheek blocks!
		var tur := Node3D.new(); tur.position = Vector3(0.0, deck_y + 0.04, -0.15); root.add_child(tur)
		_add_part(tur, _cyl(10), tmat, Vector3(0.0, 0.38, 0.0), Vector3(2.82, 0.72, 2.75), Vector3.ZERO, vis_end)
		_add_part(tur, _box(), tmat, Vector3(0.0, 0.42, 1.32), Vector3(1.92, 0.62, 1.05), Vector3.ZERO, vis_end) # bustle ammo box
		for sx in [-1.0, 1.0]:
			_add_part(tur, _box(), hmat, Vector3(sx * 0.84, 0.38, -1.16), Vector3(1.18, 0.56, 0.42), Vector3(14, sx * -32, 0), vis_end)
			# 3+3 81mm Tucha smoke grenade dischargers
			for si in range(3):
				_add_part(tur, _cyl(8), dst, Vector3(sx * (1.25 + float(si) * 0.06), 0.56, -0.45 + float(si) * 0.22), Vector3(0.11, 0.36, 0.11), Vector3(-52, sx * -28, 0), vis_end)
		# Sosna-U gunner thermal sight + P05-01 commander panoramic sight + remote 12.7mm Kord RWS MG
		_add_part(tur, _box(), dst, Vector3(-0.62, 0.88, -0.78), Vector3(0.38, 0.34, 0.44), Vector3.ZERO, vis_end)
		_add_part(tur, _box(), opt, Vector3(-0.62, 0.88, -1.01), Vector3(0.28, 0.22, 0.06), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(10), tmat, Vector3(0.68, 0.92, 0.15), Vector3(0.56, 0.34, 0.56), Vector3.ZERO, vis_end)
		_add_part(tur, _box(), opt, Vector3(0.68, 1.15, -0.04), Vector3(0.26, 0.22, 0.26), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(8), gmet, Vector3(0.68, 1.32, -0.58), Vector3(0.06, 1.35, 0.06), Vector3(90, 0, 0), vis_end)
		# 125mm 2A46M-5 smoothbore cannon + thermal sleeve + bore evacuator!
		_add_part(tur, _box(), dst, Vector3(0.0, 0.42, -1.42), Vector3(0.68, 0.46, 0.55), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(12), gmet, Vector3(0.0, 0.42, -3.95), Vector3(0.21, 5.15, 0.21), Vector3(90, 0, 0), vis_end)
		_add_part(tur, _cyl(12), tmat, Vector3(0.0, 0.42, -3.55), Vector3(0.32, 0.92, 0.32), Vector3(90, 0, 0), vis_end)
		# Twin rear external cylindrical fuel drums (matching weathered armor camo w/ dark steel straps!) + unditching log
		for sx in [-0.76, 0.76]:
			_add_part(root, _cyl(14), hmat, Vector3(sx, 1.48, 3.62), Vector3(0.58, 1.08, 0.58), Vector3(0, 0, 90), vis_end)
			_add_part(root, _cyl(12), dst, Vector3(sx, 1.48, 3.62), Vector3(0.61, 0.14, 0.61), Vector3(0, 0, 90), vis_end)
		_add_part(root, _cyl(10), rst, Vector3(0.0, 1.06, 3.74), Vector3(0.28, 2.75, 0.28), Vector3(0, 0, 90), vis_end)
	else:
		# === M1A2 SEP v3 ABRAMS ===
		# TUSK side ERA armor skirt blocks
		for sx in [-1.0, 1.0]:
			for bi in range(-2, 3):
				_add_part(root, _box(), tmat, Vector3(sx * 1.72, 0.98, float(bi) * 1.05), Vector3(0.18, 0.46, 0.96), Vector3.ZERO, vis_end)
		# Iconic angular chiseled composite turret + massive rear bustle rack w/ blowout panels!
		var tur := Node3D.new(); tur.position = Vector3(0.0, deck_y + 0.04, -0.10); root.add_child(tur)
		_add_part(tur, _box(), tmat, Vector3(0.0, 0.44, 0.35), Vector3(3.15, 0.78, 3.85), Vector3.ZERO, vis_end)
		for sx in [-1.0, 1.0]:
			_add_part(tur, _box(), tmat, Vector3(sx * 0.96, 0.44, -1.68), Vector3(1.28, 0.76, 1.15), Vector3(22, sx * -26, 0), vis_end)
			# Rear bustle wire stowage rack frame
			_add_part(tur, _box(), dst, Vector3(sx * 1.12, 0.48, 2.55), Vector3(0.85, 0.52, 0.72), Vector3.ZERO, vis_end)
			# Smoke discharger box clusters
			_add_part(tur, _box(), dst, Vector3(sx * 1.56, 0.56, -0.82), Vector3(0.28, 0.28, 0.42), Vector3(-28, sx * -18, 0), vis_end)
		# GPS gunner doghouse + CITV thermal viewer + CROWS M2HB .50 cal + cross-wind mast
		_add_part(tur, _box(), tmat, Vector3(0.88, 0.96, -1.08), Vector3(0.62, 0.36, 0.68), Vector3.ZERO, vis_end)
		_add_part(tur, _box(), opt, Vector3(0.88, 0.96, -1.43), Vector3(0.46, 0.24, 0.06), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(10), opt, Vector3(-0.78, 1.06, -0.45), Vector3(0.38, 0.42, 0.38), Vector3.ZERO, vis_end)
		_add_part(tur, _box(), dst, Vector3(0.76, 1.05, 0.22), Vector3(0.46, 0.42, 0.52), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(8), gmet, Vector3(0.76, 1.24, -0.48), Vector3(0.065, 1.42, 0.065), Vector3(90, 0, 0), vis_end)
		_add_part(tur, _cyl(6), dst, Vector3(0.0, 1.18, 2.05), Vector3(0.06, 0.85, 0.06), Vector3.ZERO, vis_end)
		# 120mm M256 smoothbore gun + fume extractor + mantlet
		_add_part(tur, _box(), dst, Vector3(0.0, 0.46, -1.92), Vector3(0.88, 0.58, 0.65), Vector3.ZERO, vis_end)
		_add_part(tur, _cyl(12), gmet, Vector3(0.0, 0.46, -4.35), Vector3(0.21, 4.95, 0.21), Vector3(90, 0, 0), vis_end)
		_add_part(tur, _cyl(12), tmat, Vector3(0.0, 0.46, -3.55), Vector3(0.34, 0.95, 0.34), Vector3(90, 0, 0), vis_end)
		# Whip comms antennas
		for ax in [-1.25, 1.25]:
			_add_part(tur, _cyl(6), dst, Vector3(ax, 1.65, 1.95), Vector3(0.03, 2.1, 0.03), Vector3.ZERO, vis_end)
	return root


# ============================================================================
# DETAILED INDUSTRIAL DESERT OIL REFINERY (НПЗ: Towers, Horton LPG Spheres,
# Floating-Roof Crude Tank Farms, Pipe Racks, Berms, Catwalks & Flare Stacks!)
# ============================================================================
static func build_detailed_refinery(
	world_root: Node3D,
	cx: float, cz: float, base_y: float,
	fac: String, title: String,
	tex_cache: Dictionary,
	flare_positions: Array,
	ground_targets: Array,
	cast_sh: int,
	is_large: bool = true
) -> void:
	var rr := Node3D.new(); rr.name = "OilRefinery_" + fac
	rr.position = Vector3(cx, base_y, cz)
	world_root.add_child(rr)

	var st_mat := _get_mat("ref_steel", tex_cache)
	var tk_mat := _get_mat("ref_tank", tex_cache)
	var dst := _get_mat("dark_steel", tex_cache)
	var rst := _get_mat("rust_iron", tex_cache)
	var berm_m := _get_mat("berm_sand", tex_cache)
	var haz_r := _get_mat("hazard_r", tex_cache)
	var haz_y := _get_mat("hazard_y", tex_cache)
	var conc_m := _get_mat("ru_hull", tex_cache)

	var pad_w := 560.0 if is_large else 440.0
	var pad_d := 520.0 if is_large else 420.0
	# Deeply buried industrial concrete-gravel foundation apron (-12 m skirt so ZERO corner ever floats!)
	var pad := _add_part(rr, _box(), berm_m, Vector3(0.0, -5.6, 0.0), Vector3(pad_w, 12.8, pad_d))
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_part(rr, _box(), dst, Vector3(0.0, 0.9, -pad_d * 0.5 + 1.6), Vector3(pad_w, 1.8, 3.2), Vector3.ZERO, 16000.0)
	_add_part(rr, _box(), dst, Vector3(0.0, 0.9,  pad_d * 0.5 - 1.6), Vector3(pad_w, 1.8, 3.2), Vector3.ZERO, 16000.0)
	_add_part(rr, _box(), dst, Vector3(-pad_w * 0.5 + 1.6, 0.9, 0.0), Vector3(3.2, 1.8, pad_d), Vector3.ZERO, 16000.0)
	_add_part(rr, _box(), dst, Vector3( pad_w * 0.5 - 1.6, 0.9, 0.0), Vector3(3.2, 1.8, pad_d), Vector3.ZERO, 16000.0)

	# 1. Central Catalytic Cracking & Fractional Distillation Columns (4 tall rusted-silver towers w/ ringed catwalks + 3D colliders!)
	var cols := [
		[-55.0, -25.0, 9.5, 68.0], [-18.0, -25.0, 7.2, 82.0],
		[ 22.0, -25.0, 11.0, 58.0], [ 58.0, -25.0, 8.0, 74.0]
	]
	for cd in cols:
		var tx: float = cd[0]; var tz: float = cd[1]; var td: float = cd[2]; var th: float = cd[3]
		_add_part(rr, _cyl(16), st_mat, Vector3(tx, th * 0.5 - 1.0, tz), Vector3(td, th + 2.0, td), Vector3.ZERO, 0.0).cast_shadow = cast_sh
		_add_part(rr, _sph(14, 8), st_mat, Vector3(tx, th, tz), Vector3(td, td * 0.72, td), Vector3.ZERO, 22000.0)
		_add_part(rr, _box(), dst, Vector3(tx, 2.5, tz), Vector3(td * 1.48, 9.0, td * 1.48), Vector3.ZERO, 16000.0)
		WorldBuilder.add_cyl_collider(cx + tx, base_y - 4.0, base_y + th + td * 0.35, cz + tz, td * 0.62)
		for frac in [0.28, 0.52, 0.74, 0.90]:
			_add_part(rr, _cyl(16), dst, Vector3(tx, th * frac, tz), Vector3(td * 1.48, 0.9, td * 1.48), Vector3.ZERO, 12000.0)
			_add_part(rr, _tor(0.47, 0.50), rst, Vector3(tx, th * frac + 1.4, tz), Vector3(td * 1.50, 1.4, td * 1.50), Vector3.ZERO, 9500.0)
		_add_part(rr, _cyl(12), haz_r, Vector3(tx, th * 0.84, tz), Vector3(td * 1.03, 4.2, td * 1.03), Vector3.ZERO, 18000.0)
		_add_part(rr, _cyl(8), rst, Vector3(tx + td * 0.62, th * 0.46, tz), Vector3(1.5, th * 0.90, 1.5), Vector3.ZERO, 9500.0)

	# 2. Steel Structural Cracking Furnace & Heat-Exchanger Unit + Elevated Double Pipe-Rack Bridges!
	_add_part(rr, _box(), st_mat, Vector3(0.0, 12.0, 42.0), Vector3(92.0, 30.0, 34.0), Vector3.ZERO, 0.0).cast_shadow = cast_sh
	_add_part(rr, _box(), dst, Vector3(0.0, 27.6, 42.0), Vector3(88.0, 1.8, 30.0), Vector3.ZERO, 16000.0)
	WorldBuilder.add_box_collider(cx, base_y - 4.0, base_y + 28.5, cz + 42.0, 92.0, 34.0, 0.0)
	for sx in [-32.0, 0.0, 32.0]:
		_add_part(rr, _cyl(10), dst, Vector3(sx, 39.0, 42.0), Vector3(4.2, 22.0, 4.2), Vector3.ZERO, 18000.0)
		WorldBuilder.add_cyl_collider(cx + float(sx), base_y + 27.0, base_y + 50.0, cz + 42.0, 2.5)
	for pz in [-80.0, 8.0, 86.0]:
		for po in [-2.6, 0.0, 2.6]:
			_add_part(rr, _cyl(8), st_mat if po == 0.0 else rst, Vector3(0.0, 12.5, pz + po), Vector3(1.65, pad_w * 0.78, 1.65), Vector3(0, 0, 90), 14000.0)
		WorldBuilder.add_box_collider(cx, base_y + 10.8, base_y + 13.8, cz + float(pz), pad_w * 0.78, 7.6, 0.0)
		for bx in range(-int(pad_w * 0.36), int(pad_w * 0.37), 44):
			_add_part(rr, _box(), dst, Vector3(float(bx), 5.2, pz), Vector3(1.5, 14.8, 8.8), Vector3.ZERO, 11000.0)
			WorldBuilder.add_box_collider(cx + float(bx), base_y - 2.0, base_y + 12.6, cz + float(pz), 2.0, 8.8, 0.0)

	# 3. Spherical LPG Horton Pressure Storage Tanks (4 iconic white-rust spheres on concrete plinths & steel legs!)
	var sph_n := 4 if is_large else 2
	for si in range(sph_n):
		var sx := -145.0 + float(si % 2) * 52.0
		var sz := -105.0 + float(si / 2) * 52.0
		var sd := 27.0
		_add_part(rr, _cyl(16), dst, Vector3(sx, -0.2, sz), Vector3(sd * 1.04, 3.6, sd * 1.04), Vector3.ZERO, 14000.0)
		_add_part(rr, _sph(18, 12), tk_mat, Vector3(sx, sd * 0.62 + 6.0, sz), Vector3(sd, sd, sd), Vector3.ZERO, 0.0).cast_shadow = cast_sh
		_add_part(rr, _cyl(16), haz_y, Vector3(sx, sd * 0.62 + 6.0, sz), Vector3(sd * 1.015, 2.2, sd * 1.015), Vector3.ZERO, 16000.0)
		for li in range(6):
			var la := (float(li) / 6.0) * TAU
			_add_part(rr, _cyl(8), dst, Vector3(sx + cos(la) * sd * 0.44, 10.5, sz + sin(la) * sd * 0.44), Vector3(1.7, 23.0, 1.7), Vector3.ZERO, 11000.0)
		WorldBuilder.add_cyl_collider(cx + sx, base_y - 2.0, base_y + sd + 10.0, cz + sz, sd * 0.52)

	# 4. Large Floating-Roof Crude Oil Storage Tank Farms surrounded by Earthen Containment Berms!
	var rows := [-165.0, 155.0]
	var cols_x := [-180.0, -108.0, -36.0, 36.0, 108.0, 180.0] if is_large else [-130.0, -45.0, 45.0, 130.0]
	for rz in rows:
		_add_part(rr, _box(), berm_m, Vector3(0.0, 2.2, rz - 38.0), Vector3(pad_w * 0.86, 8.4, 7.8), Vector3.ZERO, 18000.0)
		_add_part(rr, _box(), berm_m, Vector3(0.0, 2.2, rz + 38.0), Vector3(pad_w * 0.86, 8.4, 7.8), Vector3.ZERO, 18000.0)
		_add_part(rr, _box(), berm_m, Vector3(-pad_w * 0.43, 2.2, rz), Vector3(7.8, 8.4, 82.0), Vector3.ZERO, 18000.0)
		_add_part(rr, _box(), berm_m, Vector3( pad_w * 0.43, 2.2, rz), Vector3(7.8, 8.4, 82.0), Vector3.ZERO, 18000.0)
		WorldBuilder.add_box_collider(cx, base_y - 2.0, base_y + 6.4, cz + float(rz) - 38.0, pad_w * 0.86, 7.8, 0.0)
		WorldBuilder.add_box_collider(cx, base_y - 2.0, base_y + 6.4, cz + float(rz) + 38.0, pad_w * 0.86, 7.8, 0.0)
		for tx in cols_x:
			var rad := 46.0 if (int(absf(tx)) % 72 == 0) else 40.0
			var th := 22.0 if rad > 42.0 else 19.0
			_add_part(rr, _cyl(20), dst, Vector3(tx, -0.4, rz), Vector3(rad * 1.06, 3.2, rad * 1.06), Vector3.ZERO, 16000.0)
			_add_part(rr, _cyl(20), tk_mat, Vector3(tx, th * 0.5 - 1.0, rz), Vector3(rad, th + 2.0, rad), Vector3.ZERO, 0.0).cast_shadow = cast_sh
			_add_part(rr, _cyl(20), st_mat, Vector3(tx, th + 0.35, rz), Vector3(rad * 0.94, 0.8, rad * 0.94), Vector3.ZERO, 16000.0)
			_add_part(rr, _tor(0.47, 0.50), dst, Vector3(tx, th + 0.9, rz), Vector3(rad * 0.99, 1.2, rad * 0.99), Vector3.ZERO, 12000.0)
			_add_part(rr, _cyl(20), haz_r if int(tx) % 2 == 0 else haz_y, Vector3(tx, th * 0.78, rz), Vector3(rad * 1.012, 2.0, rad * 1.012), Vector3.ZERO, 18000.0)
			_add_part(rr, _box(), dst, Vector3(tx + rad * 0.51, th * 0.48, rz), Vector3(2.2, th * 1.08, 4.2), Vector3(22, 0, 0), 10000.0)
			WorldBuilder.add_cyl_collider(cx + float(tx), base_y - 3.0, base_y + th + 1.2, cz + float(rz), rad * 0.51)

	# 5. Corrugated Industrial Pump Houses, Maintenance Warehouses & Cooling Tower Block
	for wx in [158.0, 212.0]:
		_add_part(rr, _box(), st_mat, Vector3(wx, 8.0, -24.0), Vector3(38.0, 22.0, 62.0), Vector3.ZERO, 0.0).cast_shadow = cast_sh
		_add_part(rr, _box(), rst, Vector3(wx, 19.2, -24.0), Vector3(40.0, 1.8, 64.0), Vector3.ZERO, 16000.0)
		WorldBuilder.add_box_collider(cx + float(wx), base_y - 3.0, base_y + 20.0, cz - 24.0, 39.0, 63.0, 0.0)
	_add_part(rr, _box(), conc_m, Vector3(-185.0, 10.5, 42.0), Vector3(58.0, 27.0, 44.0), Vector3.ZERO, 0.0).cast_shadow = cast_sh
	WorldBuilder.add_box_collider(cx - 185.0, base_y - 3.0, base_y + 24.0, cz + 42.0, 58.0, 44.0, 0.0)

	# 6. Tall Steel Lattice Gas-Flare Stacks w/ Glowing Blazing HDR Flames!
	var fl_xs := [-115.0, 115.0] if is_large else [105.0]
	for fx in fl_xs:
		var fh := 92.0 if is_large else 80.0
		_add_part(rr, _box(), dst, Vector3(fx, 1.5, -75.0), Vector3(12.0, 7.0, 12.0), Vector3.ZERO, 14000.0)
		_add_part(rr, _cyl(10), dst, Vector3(fx, fh * 0.5 - 1.0, -75.0), Vector3(3.6, fh + 2.0, 3.6), Vector3.ZERO, 0.0).cast_shadow = cast_sh
		for la in [0.0, 120.0, 240.0]:
			var rad_a := deg_to_rad(la)
			_add_part(rr, _cyl(6), rst, Vector3(fx + cos(rad_a) * 4.5, fh * 0.34, -75.0 + sin(rad_a) * 4.5), Vector3(1.1, fh * 0.74, 1.1), Vector3(sin(rad_a) * 6.0, 0.0, -cos(rad_a) * 6.0), 14000.0)
		_add_part(rr, _cyl(10), haz_r, Vector3(fx, fh * 0.88, -75.0), Vector3(4.1, 7.0, 4.1), Vector3.ZERO, 20000.0)
		WorldBuilder.add_cyl_collider(cx + float(fx), base_y - 3.0, base_y + fh + 2.0, cz - 75.0, 3.2)
		flare_positions.append(Vector3(cx + fx, base_y + fh + 2.5, cz - 75.0))

	# Destructible strategic refinery target marker
	var ref_node := Node3D.new(); ref_node.position = Vector3(cx, base_y + 20.0, cz); world_root.add_child(ref_node)
	ground_targets.append({
		"faction": fac, "kind": "DEPOT", "tag": "[НПЗ]", "name": title,
		"pos": Vector3(cx, base_y + 22.0, cz), "node": ref_node,
		"hp": 320.0 if is_large else 280.0, "max_hp": 320.0 if is_large else 280.0, "alive": true, "sam_cd": 99.0
	})


# ============================================================================
# DETAILED AIRFIELD & MILITARY BASE UPGRADE (HAS Blast Doors, ATC Mullions,
# Fuel Bowsers, Jet Blast Deflectors, T-Walls, Watchtowers, Radars & Windsock!)
# ============================================================================
static func enhance_airfield_base(
	bg: Node3D, bp: Vector3, gy: float, fac: String,
	tex_cache: Dictionary,
	radar_dishes: Array,
	light_red: Material, light_amber: Material,
	has_mat: Material, tower_mat: Material, fuel_mat: Material,
	cast_sh: int,
	depot_root: Node3D = null
) -> void:
	var dst := _get_mat("dark_steel", tex_cache)
	var rst := _get_mat("rust_iron", tex_cache)
	var rub := _get_mat("rubber", tex_cache)
	var gls := _get_mat("glass", tex_cache)
	var haz_y := _get_mat("hazard_y", tex_cache)
	var haz_r := _get_mat("hazard_r", tex_cache)
	var wht := _get_mat("white_paint", tex_cache)
	var berm_m := _get_mat("berm_sand", tex_cache)
	var st_m := _get_mat("ref_steel", tex_cache)
	var truck_m := _get_mat("ru_hull" if fac == "RU" else "us_hull", tex_cache)

	# 1. Upgrade all 7 Hardened Aircraft Shelters (HAS) w/ sliding blast doors, dark hollow bays, exhaust chimneys & hazard chevrons!
	for hi in range(-3, 4):
		var hz := float(hi) * 180.0
		# Dark recessed interior cavity wall + heavy blast doors slightly open
		_add_part(bg, _box(), _get_mat("hole_burnt", tex_cache), Vector3(235.0, 9.2, hz), Vector3(1.8, 15.0, 32.0), Vector3.ZERO, 9500.0)
		_add_part(bg, _box(), dst, Vector3(229.0, 9.2, hz - 15.5), Vector3(2.4, 15.8, 12.5), Vector3.ZERO, 12000.0).cast_shadow = cast_sh
		_add_part(bg, _box(), dst, Vector3(229.0, 9.2, hz + 15.5), Vector3(2.4, 15.8, 12.5), Vector3.ZERO, 12000.0).cast_shadow = cast_sh
		# Yellow/black hazard threshold beam over door + rear jet exhaust blast-vent stack
		_add_part(bg, _box(), haz_y, Vector3(228.5, 17.6, hz), Vector3(2.6, 1.4, 34.0), Vector3.ZERO, 11000.0)
		_add_part(bg, _cyl(10), rst, Vector3(282.0, 9.5, hz), Vector3(4.2, 16.0, 4.2), Vector3(0, 0, -24), 10000.0)
		# Apron yellow parking lead-in centerline & bay box per HAS
		_add_part(bg, _box(), haz_y, Vector3(182.0, 1.76, hz), Vector3(92.0, 0.14, 1.2), Vector3.ZERO, 8000.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Concrete Jet Blast Deflector (JBD) barrier behind outdoor standby parking bay
		if hi % 2 == 0:
			_add_part(bg, _box(), has_mat, Vector3(204.0, 4.2, hz + 82.0), Vector3(4.8, 8.2, 36.0), Vector3(0, 0, -28), 11000.0).cast_shadow = cast_sh
			_add_part(bg, _box(), haz_r, Vector3(202.2, 7.4, hz + 82.0), Vector3(1.0, 1.1, 35.0), Vector3.ZERO, 9000.0)
			WorldBuilder.add_box_collider(bp.x + 204.0, gy - 1.0, gy + 8.0, bp.z + hz + 82.0, 6.8, 36.0, 0.0)
		# Stacked weathered rusty aviation fuel barrels beside shelter entrance
		for bi in range(4):
			_add_part(bg, _cyl(10), rst if bi % 2 == 0 else haz_r, Vector3(223.0 + float(bi % 2) * 1.7, 2.8, hz - 25.0 + float(bi / 2) * 1.7), Vector3(1.3, 2.2, 1.3), Vector3.ZERO, 4800.0)

	# 2. Multi-part Detailed Desert Fuel Bowser & Ordnance Support Trucks (cab + windshield + tank cylinder + 6 wheels!)
	for ti in range(-2, 3):
		var tr := Node3D.new()
		tr.position = Vector3(186.0, 1.7, float(ti) * 180.0 + 48.0)
		tr.rotation_degrees.y = 14.0 * float(ti)
		bg.add_child(tr)
		_add_part(tr, _box(), dst, Vector3(0, 1.25, 0), Vector3(2.4, 0.55, 11.8), Vector3.ZERO, 6500.0)
		_add_part(tr, _box(), truck_m, Vector3(0, 2.85, -4.3), Vector3(3.1, 2.6, 2.9), Vector3.ZERO, 6500.0).cast_shadow = cast_sh
		_add_part(tr, _box(), gls, Vector3(0, 3.25, -5.78), Vector3(2.55, 0.95, 0.12), Vector3(-10, 0, 0), 5000.0)
		_add_part(tr, _cyl(14), st_m, Vector3(0, 3.15, 1.45), Vector3(3.0, 7.8, 2.55), Vector3(90, 0, 0), 6500.0).cast_shadow = cast_sh
		_add_part(tr, _cyl(14), haz_r, Vector3(0, 3.15, 1.45), Vector3(3.04, 1.1, 2.58), Vector3(90, 0, 0), 5500.0)
		for wz in [-4.0, 1.2, 3.8]:
			for sx in [-1.55, 1.55]:
				_add_part(tr, _cyl(12), rub, Vector3(sx, 0.92, wz), Vector3(1.85, 0.62, 1.85), Vector3(0, 0, 90), 5000.0)

	# 3. Architectural ATC Control Tower Enhancements (buttress ribs, window mullions, rooftop railing & ops annex building!)
	var atc_x := -142.0; var atc_z := -140.0
	for ri in range(8):
		var ra := (float(ri) / 8.0) * TAU
		_add_part(bg, _box(), tower_mat, Vector3(atc_x + cos(ra) * 14.2, 29.0, atc_z + sin(ra) * 14.2), Vector3(2.4, 58.0, 3.2), Vector3(0, -rad_to_deg(ra), 0), 16000.0)
		_add_part(bg, _box(), dst, Vector3(atc_x + cos(ra) * 17.5, 64.0, atc_z + sin(ra) * 17.5), Vector3(0.9, 14.5, 0.9), Vector3(0, -rad_to_deg(ra), 0), 12000.0)
	_add_part(bg, _tor(0.48, 0.50), dst, Vector3(atc_x, 76.2, atc_z), Vector3(42.0, 2.4, 42.0), Vector3.ZERO, 12000.0)
	# Flight operations HQ annex building attached to ATC tower base
	_add_part(bg, _box(), tower_mat, Vector3(atc_x - 28.0, 6.5, atc_z + 18.0), Vector3(44.0, 20.0, 56.0), Vector3.ZERO, 0.0).cast_shadow = cast_sh
	_add_part(bg, _box(), gls, Vector3(atc_x - 5.6, 10.5, atc_z + 18.0), Vector3(0.6, 4.2, 42.0), Vector3.ZERO, 12000.0)
	_add_part(bg, _box(), rst, Vector3(atc_x - 28.0, 17.2, atc_z + 18.0), Vector3(12.0, 2.2, 14.0), Vector3.ZERO, 9000.0)
	WorldBuilder.add_box_collider(bp.x + atc_x - 28.0, gy - 3.0, gy + 17.5, bp.z + atc_z + 18.0, 44.0, 56.0, 0.0)

	# 4. Radome Pedestal + Early-Warning Lattice Radar Tower + Red/White Striped Microwave Comms Mast!
	_add_part(bg, _cyl(14), tower_mat, Vector3(-200.0, 6.0, -260.0), Vector3(26.0, 18.0, 26.0), Vector3.ZERO, 16000.0)
	_add_part(bg, _box(), dst, Vector3(-186.5, 3.0, -260.0), Vector3(2.2, 8.0, 4.2), Vector3.ZERO, 8000.0)
	var ew_x := -185.0; var ew_z := -440.0
	_add_part(bg, _box(), dst, Vector3(ew_x, 17.0, ew_z), Vector3(8.5, 42.0, 8.5), Vector3.ZERO, 18000.0).cast_shadow = cast_sh
	WorldBuilder.add_box_collider(bp.x + ew_x, gy - 3.0, gy + 48.0, bp.z + ew_z, 10.0, 10.0, 0.0)
	var ew_dish := Node3D.new(); ew_dish.position = Vector3(ew_x, 42.0, ew_z); bg.add_child(ew_dish)
	_add_part(ew_dish, _box(), st_m, Vector3(0, 0, 0), Vector3(28.0, 10.5, 1.8), Vector3(-10, 0, 0), 22000.0)
	_add_part(ew_dish, _box(), haz_r, Vector3(0, 5.4, 0), Vector3(28.2, 1.0, 2.0), Vector3(-10, 0, 0), 18000.0)
	radar_dishes.append(ew_dish)
	var cm_x := -170.0; var cm_z := 60.0
	_add_part(bg, _box(), dst, Vector3(cm_x, 0.5, cm_z), Vector3(9.5, 6.0, 9.5), Vector3.ZERO, 14000.0)
	for si in range(6):
		_add_part(bg, _cyl(8), haz_r if si % 2 == 0 else wht, Vector3(cm_x, 9.0 + float(si) * 16.0, cm_z), Vector3(4.2 - float(si) * 0.45, 16.0, 4.2 - float(si) * 0.45), Vector3.ZERO, 20000.0)
	_add_part(bg, _sph(8, 5), light_red, Vector3(cm_x, 106.0, cm_z), Vector3(3.2, 3.2, 3.2), Vector3.ZERO, 24000.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldBuilder.add_cyl_collider(bp.x + cm_x, gy - 3.0, gy + 108.0, bp.z + cm_z, 3.8)

	# 5. Upgraded Base Fuel Depot — bands/roofs/stairs parented DIRECTLY inside depot_root so ZERO floating rings EVER occur!
	var dp_x := -230.0; var dp_z := 360.0
	_add_part(bg, _box(), berm_m, Vector3(dp_x, -1.6, dp_z), Vector3(72.0, 4.2, 282.0), Vector3.ZERO, 15000.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_part(bg, _box(), berm_m, Vector3(dp_x - 34.0, 2.2, dp_z), Vector3(6.8, 8.4, 286.0), Vector3.ZERO, 15000.0)
	_add_part(bg, _box(), berm_m, Vector3(dp_x + 34.0, 2.2, dp_z), Vector3(6.8, 8.4, 286.0), Vector3.ZERO, 15000.0)
	_add_part(bg, _box(), berm_m, Vector3(dp_x, 2.2, dp_z - 140.0), Vector3(74.0, 8.4, 6.8), Vector3.ZERO, 15000.0)
	_add_part(bg, _box(), berm_m, Vector3(dp_x, 2.2, dp_z + 140.0), Vector3(74.0, 8.4, 6.8), Vector3.ZERO, 15000.0)
	WorldBuilder.add_box_collider(bp.x + dp_x - 34.0, gy - 2.0, gy + 6.4, bp.z + dp_z, 6.8, 286.0, 0.0)
	WorldBuilder.add_box_collider(bp.x + dp_x + 34.0, gy - 2.0, gy + 6.4, bp.z + dp_z, 6.8, 286.0, 0.0)
	WorldBuilder.add_box_collider(bp.x + dp_x, gy - 2.0, gy + 6.4, bp.z + dp_z - 140.0, 74.0, 6.8, 0.0)
	WorldBuilder.add_box_collider(bp.x + dp_x, gy - 2.0, gy + 6.4, bp.z + dp_z + 140.0, 74.0, 6.8, 0.0)
	_add_part(bg, _cyl(8), rst, Vector3(dp_x + 22.0, 6.5, dp_z), Vector3(1.6, 250.0, 1.6), Vector3(90, 0, 0), 12000.0)
	for psz in range(-120, 121, 28):
		_add_part(bg, _box(), dst, Vector3(dp_x + 22.0, 2.6, dp_z + float(psz)), Vector3(1.4, 8.2, 1.4), Vector3.ZERO, 10000.0)
	var dp_parent: Node3D = depot_root if depot_root != null else bg
	var dp_ox := 0.0 if depot_root != null else dp_x
	var dp_oz := 0.0 if depot_root != null else dp_z
	for fi in [-2, -1, 0, 1, 2]:
		var fz := dp_oz + float(fi) * 48.0
		_add_part(dp_parent, _cyl(20), dst, Vector3(dp_ox, -0.2, fz), Vector3(38.2, 3.6, 38.2), Vector3.ZERO, 15000.0)
		_add_part(dp_parent, _cyl(22), haz_r, Vector3(dp_ox, 17.5, fz), Vector3(36.35, 2.2, 36.35), Vector3.ZERO, 15000.0)
		_add_part(dp_parent, _cyl(22), rst, Vector3(dp_ox, 21.1, fz), Vector3(35.6, 0.75, 35.6), Vector3.ZERO, 14000.0)
		_add_part(dp_parent, _cyl(12), dst, Vector3(dp_ox, 22.0, fz), Vector3(3.8, 1.5, 3.8), Vector3.ZERO, 11000.0)
		_add_part(dp_parent, _box(), dst, Vector3(dp_ox + 18.2, 10.2, fz), Vector3(1.6, 21.5, 2.8), Vector3(18, 0, 0), 9500.0)
	for hi in range(3):
		var htz := dp_z - 60.0 + float(hi) * 26.0
		_add_part(bg, _cyl(14), fuel_mat, Vector3(dp_x - 62.0, 6.2, htz), Vector3(10.0, 34.0, 10.0), Vector3(0, 0, 90), 12000.0).cast_shadow = cast_sh
		_add_part(bg, _cyl(14), haz_r, Vector3(dp_x - 62.0, 6.2, htz), Vector3(10.18, 2.0, 10.18), Vector3(0, 0, 90), 11000.0)
		for sx_c in [-11.5, 0.0, 11.5]:
			_add_part(bg, _box(), dst, Vector3(dp_x - 62.0 + float(sx_c), 1.6, htz), Vector3(2.4, 7.2, 8.8), Vector3.ZERO, 10000.0)
		WorldBuilder.add_box_collider(bp.x + dp_x - 62.0, gy - 2.0, gy + 11.5, bp.z + htz, 34.5, 10.5, 0.0)
	for mz in [640.0, 760.0]:
		_add_part(bg, _box(), berm_m, Vector3(-220.0, 5.5, mz), Vector3(54.0, 18.0, 76.0), Vector3.ZERO, 16000.0).cast_shadow = cast_sh
		_add_part(bg, _box(), dst, Vector3(-192.5, 4.5, mz), Vector3(2.2, 11.5, 18.0), Vector3.ZERO, 11000.0)
		_add_part(bg, _box(), haz_y, Vector3(-192.0, 11.2, mz), Vector3(2.5, 1.4, 20.0), Vector3.ZERO, 10000.0)
		WorldBuilder.add_box_collider(bp.x - 220.0, gy - 3.0, gy + 14.5, bp.z + float(mz), 54.0, 76.0, 0.0)

	# 6. Perimeter Security T-Walls, Guard Watchtowers, Apron Floodlight Masts, Runway Aiming Blocks & Windsock!
	for wz in [-680.0, 0.0, 680.0]:
		_add_part(bg, _box(), tower_mat, Vector3(-295.0, 3.0, wz), Vector3(2.6, 10.6, 620.0), Vector3.ZERO, 12000.0)
		_add_part(bg, _box(), tower_mat, Vector3(345.0, 3.0, wz), Vector3(2.6, 10.6, 620.0), Vector3.ZERO, 12000.0)
		WorldBuilder.add_box_collider(bp.x - 295.0, gy - 2.0, gy + 8.3, bp.z + float(wz), 2.8, 620.0, 0.0)
		WorldBuilder.add_box_collider(bp.x + 345.0, gy - 2.0, gy + 8.3, bp.z + float(wz), 2.8, 620.0, 0.0)
	for gpos in [Vector3(-295, 0, -980), Vector3(-295, 0, 980), Vector3(345, 0, -980), Vector3(345, 0, 980)]:
		var gp: Vector3 = gpos
		_add_part(bg, _box(), dst, gp + Vector3(0, 8.0, 0), Vector3(4.5, 20.0, 4.5), Vector3.ZERO, 11000.0)
		_add_part(bg, _box(), tower_mat, gp + Vector3(0, 20.0, 0), Vector3(8.5, 5.2, 8.5), Vector3.ZERO, 11000.0)
		_add_part(bg, _box(), gls, gp + Vector3(0, 20.5, 0), Vector3(8.7, 1.8, 8.7), Vector3.ZERO, 9000.0)
		WorldBuilder.add_box_collider(bp.x + gp.x, gy - 2.0, gy + 23.0, bp.z + gp.z, 8.8, 8.8, 0.0)
	for fz in range(-540, 541, 180):
		_add_part(bg, _cyl(8), dst, Vector3(162.0, 13.5, float(fz) + 90.0), Vector3(0.95, 30.0, 0.95), Vector3.ZERO, 8500.0)
		_add_part(bg, _box(), light_amber, Vector3(163.5, 28.2, float(fz) + 90.0), Vector3(1.2, 1.8, 5.5), Vector3.ZERO, 8500.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldBuilder.add_cyl_collider(bp.x + 162.0, gy - 2.0, gy + 29.0, bp.z + float(fz) + 90.0, 1.2)
	# Wide white runway touchdown aiming-point blocks
	for ez in [-1080.0, 1080.0]:
		for ax in [-22.0, 22.0]:
			_add_part(bg, _box(), wht, Vector3(ax, 2.05, ez), Vector3(12.5, 0.16, 68.0), Vector3.ZERO, 18000.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Orange-white striped desert windsock beside runway midfield
	_add_part(bg, _cyl(8), wht, Vector3(-76.0, 9.0, 80.0), Vector3(0.45, 16.0, 0.45), Vector3.ZERO, 5500.0)
	for wi in range(5):
		_add_part(bg, _cyl(10), haz_r if wi % 2 == 0 else wht, Vector3(-73.5 + float(wi) * 1.45, 16.4 - float(wi) * 0.12, 80.0), Vector3(1.45 - float(wi) * 0.18, 1.45, 1.45 - float(wi) * 0.18), Vector3(0, 0, 84), 5500.0)
