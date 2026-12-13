class_name AircraftSpecs
extends RefCounted

# ============================================================================
# SKY STRIKE 3D 2.0 — REAL-SCALE DESERT THEATER AIRCRAFT & 1:1 ORDNANCE DB
# - 12 pure, iconic, 100% unique-mesh combat jets (6 RU + 6 US)
#   (Removed SR-71, SR-72, F-117, B-1B, Tu-160, MiG-15 & duplicate clones)
# - Authentic 1:1 real-world armament & station layouts per aircraft
# - Distinct physical profiles per missile, bomb & autocannon (lofting, SARH vs
#   ARH vs IR, flare/chaff ECCM, dual-pulse boost-coast, aerodynamic bomb drag!)
# ============================================================================

const WORLD_LIMIT: float = 86000.0
const CEILING_MAX_M: float = 19500.0
const FLARE_COOLDOWN: float = 0.55
const BOMB_GRAVITY: float = 34.0
const SQUAD_SIZE: int = 6
const NET_DEFAULT_PORT: int = 24565

# Dynamic airbase coordinates (~68..84 km apart across the HUGE 180x180 km randomized desert theater!)
static var BASE_RU := Vector3(-38500.0, 20.0, -4800.0)
static var BASE_US := Vector3( 38500.0, 20.0,  4800.0)

# Real-world autocannon profiles (distinct fire rate, sound, ballistic punch & velocity!)
const GUN_PROFILES := {
	"gsh30_1": {"name": "ГШ-30-1 (30мм)",   "sfx": "gsh30",  "rpm_cd": 0.068, "spd": 1320.0, "dmg": 24.0, "spread": 0.0045, "splash": 10.0, "color": Color(1.0, 0.78, 0.32)},
	"gsh30_2": {"name": "ГШ-30-2 (2×30мм)", "sfx": "gsh30",  "rpm_cd": 0.044, "spd": 1260.0, "dmg": 28.0, "spread": 0.0065, "splash": 16.0, "color": Color(1.0, 0.68, 0.24)},
	"gsh23":   {"name": "ГШ-23Л (23мм)",    "sfx": "cannon", "rpm_cd": 0.048, "spd": 1180.0, "dmg": 17.0, "spread": 0.0072, "splash": 8.0,  "color": Color(1.0, 0.85, 0.42)},
	"vulcan":  {"name": "M61A1/A2 (20мм)",  "sfx": "vulcan", "rpm_cd": 0.028, "spd": 1460.0, "dmg": 13.5, "spread": 0.0060, "splash": 6.5,  "color": Color(1.0, 0.90, 0.55)},
	"gau22":   {"name": "GAU-22/A (25мм)",  "sfx": "vulcan", "rpm_cd": 0.042, "spd": 1410.0, "dmg": 20.0, "spread": 0.0042, "splash": 11.0, "color": Color(1.0, 0.84, 0.45)},
	"gau8":    {"name": "GAU-8/A (30мм)",   "sfx": "gau8",   "rpm_cd": 0.026, "spd": 1440.0, "dmg": 26.0, "spread": 0.0068, "splash": 22.0, "color": Color(1.0, 0.62, 0.20)},
	"defa554": {"name": "DEFA 554 (2×30мм)","sfx": "gsh30",  "rpm_cd": 0.038, "spd": 1340.0, "dmg": 25.0, "spread": 0.0052, "splash": 14.0, "color": Color(1.0, 0.80, 0.36)},
	"bk27":    {"name": "Mauser BK-27 (27мм)","sfx": "vulcan","rpm_cd": 0.036, "spd": 1420.0, "dmg": 22.0, "spread": 0.0044, "splash": 11.5, "color": Color(1.0, 0.86, 0.48)},
	"gsh6_23": {"name": "ГШ-6-23М (6×23мм)","sfx": "vulcan", "rpm_cd": 0.022, "spd": 1240.0, "dmg": 16.0, "spread": 0.0075, "splash": 12.0, "color": Color(1.0, 0.78, 0.34)},
}

# Authentic per-missile aerodynamic & guidance profiles (each behaves genuinely differently!)
const MISSILE_PROFILES := {
	# --- Infrared Short-Range Dogfight Missiles ---
	"r74m2":  {"slot": "ir", "label": "Р-74М2 (ИК)", "guidance": "ir", "mass_kg": 105.0, "drag": 0.032,
		"boost_time": 2.4, "sust_time": 1.6, "boost_acc": 210.0, "sust_acc": 28.0, "launch_bonus": 185.0, "min_launch_spd": 560.0,
		"max_spd": 1100.0, "min_spd": 230.0, "drag_k": 0.000145, "turn_rate": 6.4, "max_g": 48.0, "pn_gain": 4.6,
		"prox_radius": 28.0, "dmg": 92.0, "life": 19.0, "lock_range": 13500.0, "seeker_fov": 0.78, "eccm": 0.82,
		"loft": 0.0, "smoke_alpha": 0.45, "smoke_scale": 0.9, "mesh_scale": Vector3(1.04, 1.04, 1.08), "cooldown": 0.75, "prop_type": "solid", "dry_frac": 0.64, "tvc_burn": true, "mach_drag_k": 0.96, "induced_k": 0.0052, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.82, "dlz_ne_frac": 0.44},
	"r73m":   {"slot": "ir", "label": "Р-73М (ИК)",  "guidance": "ir", "mass_kg": 110.0, "drag": 0.036,
		"boost_time": 2.2, "sust_time": 1.4, "boost_acc": 195.0, "sust_acc": 22.0, "launch_bonus": 175.0, "min_launch_spd": 540.0,
		"max_spd": 1040.0, "min_spd": 220.0, "drag_k": 0.000158, "turn_rate": 5.8, "max_g": 42.0, "pn_gain": 4.3,
		"prox_radius": 27.0, "dmg": 88.0, "life": 17.5, "lock_range": 11800.0, "seeker_fov": 0.74, "eccm": 0.68,
		"loft": 0.0, "smoke_alpha": 0.62, "smoke_scale": 1.0, "mesh_scale": Vector3(1.06, 1.06, 1.08), "cooldown": 0.82, "prop_type": "solid", "dry_frac": 0.65, "tvc_burn": true, "mach_drag_k": 1.02, "induced_k": 0.0058, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.68, "dlz_ne_frac": 0.38},
	"r60m":   {"slot": "ir", "label": "Р-60М (ИК)",  "guidance": "ir", "mass_kg": 45.0, "drag": 0.022,
		"boost_time": 1.6, "sust_time": 0.8, "boost_acc": 205.0, "sust_acc": 14.0, "launch_bonus": 160.0, "min_launch_spd": 500.0,
		"max_spd": 940.0, "min_spd": 210.0, "drag_k": 0.000215, "turn_rate": 5.2, "max_g": 30.0, "pn_gain": 3.8,
		"prox_radius": 22.0, "dmg": 68.0, "life": 12.0, "lock_range": 7400.0, "seeker_fov": 0.60, "eccm": 0.28,
		"loft": 0.0, "smoke_alpha": 0.58, "smoke_scale": 0.72, "mesh_scale": Vector3(0.78, 0.78, 0.78), "cooldown": 0.62, "prop_type": "solid", "dry_frac": 0.62, "tvc_burn": false, "mach_drag_k": 1.24, "induced_k": 0.0078, "pitbull_m": 0.0, "aspect_ir": "rear", "flare_irccm": 0.16, "dlz_ne_frac": 0.24},
	"aim9x":  {"slot": "ir", "label": "AIM-9X (ИК)", "guidance": "ir", "mass_kg": 85.0, "drag": 0.028,
		"boost_time": 2.5, "sust_time": 1.5, "boost_acc": 215.0, "sust_acc": 26.0, "launch_bonus": 190.0, "min_launch_spd": 560.0,
		"max_spd": 1110.0, "min_spd": 230.0, "drag_k": 0.000140, "turn_rate": 6.8, "max_g": 50.0, "pn_gain": 4.8,
		"prox_radius": 27.0, "dmg": 88.0, "life": 19.5, "lock_range": 14000.0, "seeker_fov": 0.82, "eccm": 0.86,
		"loft": 0.0, "smoke_alpha": 0.24, "smoke_scale": 0.65, "mesh_scale": Vector3(0.96, 0.96, 1.02), "cooldown": 0.72, "prop_type": "solid", "dry_frac": 0.63, "tvc_burn": true, "mach_drag_k": 0.92, "induced_k": 0.0046, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.88, "dlz_ne_frac": 0.48},
	"aim9m":  {"slot": "ir", "label": "AIM-9M (ИК)", "guidance": "ir", "mass_kg": 88.0, "drag": 0.030,
		"boost_time": 2.3, "sust_time": 1.1, "boost_acc": 185.0, "sust_acc": 18.0, "launch_bonus": 170.0, "min_launch_spd": 530.0,
		"max_spd": 1000.0, "min_spd": 220.0, "drag_k": 0.000168, "turn_rate": 4.9, "max_g": 32.0, "pn_gain": 4.0,
		"prox_radius": 26.0, "dmg": 82.0, "life": 16.0, "lock_range": 10200.0, "seeker_fov": 0.58, "eccm": 0.58,
		"loft": 0.0, "smoke_alpha": 0.22, "smoke_scale": 0.60, "mesh_scale": Vector3(0.96, 0.96, 1.00), "cooldown": 0.80, "prop_type": "solid", "dry_frac": 0.66, "tvc_burn": false, "mach_drag_k": 1.08, "induced_k": 0.0066, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.56, "dlz_ne_frac": 0.32},
	"mica_ir":{"slot": "ir", "label": "MICA IR (ИК)", "guidance": "ir", "mass_kg": 112.0, "drag": 0.030,
		"boost_time": 2.6, "sust_time": 2.2, "boost_acc": 215.0, "sust_acc": 32.0, "launch_bonus": 190.0, "min_launch_spd": 570.0,
		"max_spd": 1160.0, "min_spd": 240.0, "drag_k": 0.000130, "turn_rate": 6.6, "max_g": 50.0, "pn_gain": 4.7,
		"prox_radius": 28.0, "dmg": 92.0, "life": 22.0, "lock_range": 16500.0, "seeker_fov": 0.80, "eccm": 0.88,
		"loft": 0.08, "smoke_alpha": 0.22, "smoke_scale": 0.65, "mesh_scale": Vector3(0.98, 0.98, 1.04), "cooldown": 0.74, "prop_type": "dual_pulse", "dry_frac": 0.60, "tvc_burn": true, "mach_drag_k": 0.94, "induced_k": 0.0048, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.88, "dlz_ne_frac": 0.46},
	"irist_aam":{"slot": "ir", "label": "IRIS-T (ИК)", "guidance": "ir", "mass_kg": 87.0, "drag": 0.026,
		"boost_time": 2.6, "sust_time": 1.8, "boost_acc": 220.0, "sust_acc": 28.0, "launch_bonus": 195.0, "min_launch_spd": 575.0,
		"max_spd": 1150.0, "min_spd": 235.0, "drag_k": 0.000134, "turn_rate": 7.0, "max_g": 56.0, "pn_gain": 4.9,
		"prox_radius": 28.0, "dmg": 90.0, "life": 21.0, "lock_range": 15500.0, "seeker_fov": 0.84, "eccm": 0.90,
		"loft": 0.0, "smoke_alpha": 0.20, "smoke_scale": 0.60, "mesh_scale": Vector3(0.95, 0.95, 1.02), "cooldown": 0.70, "prop_type": "solid", "dry_frac": 0.62, "tvc_burn": true, "mach_drag_k": 0.90, "induced_k": 0.0044, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.91, "dlz_ne_frac": 0.50},

	# --- Medium & Long-Range Radar Missiles (ARH Active Lofting & SARH Semi-Active!) ---
	"r77m":   {"slot": "arh", "label": "Р-77М (АРГСН)",  "guidance": "arh", "mass_kg": 190.0, "drag": 0.048,
		"boost_time": 3.4, "sust_time": 6.2, "boost_acc": 205.0, "sust_acc": 52.0, "launch_bonus": 230.0, "min_launch_spd": 680.0,
		"max_spd": 1480.0, "min_spd": 310.0, "drag_k": 0.000072, "turn_rate": 4.5, "max_g": 38.0, "pn_gain": 4.6,
		"prox_radius": 32.0, "dmg": 116.0, "life": 44.0, "lock_range": 36000.0, "seeker_fov": 0.62, "eccm": 0.78,
		"loft": 0.28, "smoke_alpha": 0.32, "smoke_scale": 1.0, "mesh_scale": Vector3(1.06, 1.06, 1.12), "cooldown": 1.15, "prop_type": "dual_pulse", "dry_frac": 0.58, "tvc_burn": false, "mach_drag_k": 0.92, "induced_k": 0.0054, "pitbull_m": 16000.0, "aspect_ir": "all", "flare_irccm": 0.78, "dlz_ne_frac": 0.42},
	"r77_1":  {"slot": "arh", "label": "Р-77-1 (АРГСН)", "guidance": "arh", "mass_kg": 190.0, "drag": 0.054,
		"boost_time": 3.1, "sust_time": 5.0, "boost_acc": 190.0, "sust_acc": 44.0, "launch_bonus": 215.0, "min_launch_spd": 660.0,
		"max_spd": 1380.0, "min_spd": 300.0, "drag_k": 0.000086, "turn_rate": 4.1, "max_g": 33.0, "pn_gain": 4.3,
		"prox_radius": 32.0, "dmg": 110.0, "life": 38.0, "lock_range": 29500.0, "seeker_fov": 0.58, "eccm": 0.68,
		"loft": 0.24, "smoke_alpha": 0.48, "smoke_scale": 1.1, "mesh_scale": Vector3(1.06, 1.06, 1.10), "cooldown": 1.25, "prop_type": "dual_pulse", "dry_frac": 0.60, "tvc_burn": false, "mach_drag_k": 1.00, "induced_k": 0.0062, "pitbull_m": 13500.0, "aspect_ir": "all", "flare_irccm": 0.68, "dlz_ne_frac": 0.34},
	"r27er":  {"slot": "arh", "label": "Р-27ЭР (ПАРГСН)","guidance": "sarh", "mass_kg": 350.0, "drag": 0.078,
		"boost_time": 4.2, "sust_time": 5.4, "boost_acc": 225.0, "sust_acc": 48.0, "launch_bonus": 240.0, "min_launch_spd": 700.0,
		"max_spd": 1520.0, "min_spd": 320.0, "drag_k": 0.000090, "turn_rate": 3.4, "max_g": 24.0, "pn_gain": 4.1,
		"prox_radius": 36.0, "dmg": 132.0, "life": 40.0, "lock_range": 31000.0, "seeker_fov": 0.54, "eccm": 0.54,
		"loft": 0.16, "smoke_alpha": 0.90, "smoke_scale": 1.55, "mesh_scale": Vector3(1.22, 1.22, 1.38), "cooldown": 1.45, "prop_type": "solid", "dry_frac": 0.62, "tvc_burn": false, "mach_drag_k": 1.06, "induced_k": 0.0074, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.54, "dlz_ne_frac": 0.28},
	"r3r":    {"slot": "arh", "label": "Р-3Р (ПАРГСН)",  "guidance": "sarh", "mass_kg": 84.0, "drag": 0.036,
		"boost_time": 2.1, "sust_time": 1.0, "boost_acc": 165.0, "sust_acc": 16.0, "launch_bonus": 165.0, "min_launch_spd": 540.0,
		"max_spd": 960.0, "min_spd": 240.0, "drag_k": 0.000180, "turn_rate": 2.4, "max_g": 14.0, "pn_gain": 3.2,
		"prox_radius": 24.0, "dmg": 78.0, "life": 18.0, "lock_range": 12000.0, "seeker_fov": 0.44, "eccm": 0.25,
		"loft": 0.0, "smoke_alpha": 0.85, "smoke_scale": 1.15, "mesh_scale": Vector3(0.92, 0.92, 0.98), "cooldown": 1.10, "prop_type": "solid", "dry_frac": 0.68, "tvc_burn": false, "mach_drag_k": 1.35, "induced_k": 0.0095, "pitbull_m": 0.0, "aspect_ir": "all", "flare_irccm": 0.25, "dlz_ne_frac": 0.20},
	"aim120d":{"slot": "arh", "label": "AIM-120D (АРГСН)","guidance": "arh", "mass_kg": 162.0, "drag": 0.044,
		"boost_time": 3.5, "sust_time": 6.6, "boost_acc": 200.0, "sust_acc": 54.0, "launch_bonus": 225.0, "min_launch_spd": 680.0,
		"max_spd": 1490.0, "min_spd": 310.0, "drag_k": 0.000068, "turn_rate": 4.4, "max_g": 36.0, "pn_gain": 4.6,
		"prox_radius": 32.0, "dmg": 112.0, "life": 46.0, "lock_range": 38000.0, "seeker_fov": 0.62, "eccm": 0.80,
		"loft": 0.30, "smoke_alpha": 0.26, "smoke_scale": 0.85, "mesh_scale": Vector3(1.02, 1.02, 1.10), "cooldown": 1.15, "prop_type": "dual_pulse", "dry_frac": 0.57, "tvc_burn": false, "mach_drag_k": 0.90, "induced_k": 0.0052, "pitbull_m": 16500.0, "aspect_ir": "all", "flare_irccm": 0.80, "dlz_ne_frac": 0.43},
	"aim120c":{"slot": "arh", "label": "AIM-120C-7 (АРГСН)","guidance": "arh", "mass_kg": 156.0, "drag": 0.046,
		"boost_time": 3.1, "sust_time": 5.2, "boost_acc": 192.0, "sust_acc": 45.0, "launch_bonus": 215.0, "min_launch_spd": 660.0,
		"max_spd": 1400.0, "min_spd": 300.0, "drag_k": 0.000080, "turn_rate": 4.1, "max_g": 32.0, "pn_gain": 4.4,
		"prox_radius": 31.0, "dmg": 108.0, "life": 40.0, "lock_range": 31000.0, "seeker_fov": 0.60, "eccm": 0.72,
		"loft": 0.26, "smoke_alpha": 0.28, "smoke_scale": 0.85, "mesh_scale": Vector3(1.00, 1.00, 1.08), "cooldown": 1.20, "prop_type": "dual_pulse", "dry_frac": 0.60, "tvc_burn": false, "mach_drag_k": 0.96, "induced_k": 0.0060, "pitbull_m": 13500.0, "aspect_ir": "all", "flare_irccm": 0.72, "dlz_ne_frac": 0.35},
	"aim54c": {"slot": "arh", "label": "AIM-54C Phoenix", "guidance": "arh", "mass_kg": 465.0, "drag": 0.095,
		"boost_time": 6.2, "sust_time": 11.0, "boost_acc": 195.0, "sust_acc": 58.0, "launch_bonus": 235.0, "min_launch_spd": 720.0,
		"max_spd": 1680.0, "min_spd": 340.0, "drag_k": 0.000056, "turn_rate": 2.7, "max_g": 18.0, "pn_gain": 4.0,
		"prox_radius": 46.0, "dmg": 168.0, "life": 58.0, "lock_range": 48000.0, "seeker_fov": 0.56, "eccm": 0.62,
		"loft": 0.42, "smoke_alpha": 0.82, "smoke_scale": 1.75, "mesh_scale": Vector3(1.42, 1.42, 1.32), "cooldown": 1.65, "prop_type": "solid", "dry_frac": 0.56, "tvc_burn": false, "mach_drag_k": 1.04, "induced_k": 0.0082, "pitbull_m": 18000.0, "aspect_ir": "all", "flare_irccm": 0.62, "dlz_ne_frac": 0.30},
	"mica_em":{"slot": "arh", "label": "MICA EM (АРГСН)", "guidance": "arh", "mass_kg": 112.0, "drag": 0.036,
		"boost_time": 3.0, "sust_time": 4.8, "boost_acc": 205.0, "sust_acc": 46.0, "launch_bonus": 215.0, "min_launch_spd": 650.0,
		"max_spd": 1390.0, "min_spd": 285.0, "drag_k": 0.000084, "turn_rate": 5.2, "max_g": 44.0, "pn_gain": 4.6,
		"prox_radius": 30.0, "dmg": 106.0, "life": 36.0, "lock_range": 30000.0, "seeker_fov": 0.66, "eccm": 0.82,
		"loft": 0.24, "smoke_alpha": 0.24, "smoke_scale": 0.78, "mesh_scale": Vector3(0.98, 0.98, 1.06), "cooldown": 1.05, "prop_type": "dual_pulse", "dry_frac": 0.60, "tvc_burn": true, "mach_drag_k": 0.94, "induced_k": 0.0050, "pitbull_m": 11500.0, "aspect_ir": "all", "flare_irccm": 0.82, "dlz_ne_frac": 0.40},
	"meteor": {"slot": "arh", "label": "MBDA Meteor (ПВРД)", "guidance": "arh", "mass_kg": 190.0, "drag": 0.044,
		"boost_time": 3.4, "sust_time": 11.5, "boost_acc": 215.0, "sust_acc": 68.0, "launch_bonus": 235.0, "min_launch_spd": 710.0,
		"max_spd": 1640.0, "min_spd": 360.0, "drag_k": 0.000054, "turn_rate": 4.6, "max_g": 38.0, "pn_gain": 4.8,
		"prox_radius": 34.0, "dmg": 122.0, "life": 54.0, "lock_range": 46000.0, "seeker_fov": 0.64, "eccm": 0.86,
		"loft": 0.34, "smoke_alpha": 0.20, "smoke_scale": 0.82, "mesh_scale": Vector3(1.04, 1.04, 1.14), "cooldown": 1.15, "prop_type": "ramjet", "dry_frac": 0.66, "tvc_burn": false, "mach_drag_k": 0.88, "induced_k": 0.0046, "pitbull_m": 17000.0, "aspect_ir": "all", "flare_irccm": 0.86, "dlz_ne_frac": 0.58},
	"r37m":   {"slot": "arh", "label": "Р-37М (Гиперзв.)", "guidance": "arh", "mass_kg": 510.0, "drag": 0.098,
		"boost_time": 6.4, "sust_time": 13.0, "boost_acc": 230.0, "sust_acc": 72.0, "launch_bonus": 265.0, "min_launch_spd": 780.0,
		"max_spd": 1920.0, "min_spd": 380.0, "drag_k": 0.000048, "turn_rate": 2.9, "max_g": 22.0, "pn_gain": 4.3,
		"prox_radius": 48.0, "dmg": 182.0, "life": 64.0, "lock_range": 56000.0, "seeker_fov": 0.56, "eccm": 0.76,
		"loft": 0.44, "smoke_alpha": 0.78, "smoke_scale": 1.65, "mesh_scale": Vector3(1.36, 1.36, 1.40), "cooldown": 1.65, "prop_type": "dual_pulse", "dry_frac": 0.55, "tvc_burn": false, "mach_drag_k": 0.96, "induced_k": 0.0076, "pitbull_m": 19000.0, "aspect_ir": "all", "flare_irccm": 0.76, "dlz_ne_frac": 0.38},
}

# Authentic per-bomb aerodynamic & blast profiles (realistic air drag, glide fin lift & crater size!)
const BOMB_PROFILES := {
	"kab500s":  {"guided": true,  "mass_kg": 560.0, "drag_k": 0.00018, "glide_lift": 0.52, "blast_r": 215.0, "dmg": 265.0, "scale": Vector3(1.06, 1.06, 1.08), "fx_scale": 1.55},
	"kab500kr": {"guided": true,  "mass_kg": 525.0, "drag_k": 0.00019, "glide_lift": 0.48, "blast_r": 205.0, "dmg": 255.0, "scale": Vector3(1.04, 1.04, 1.06), "fx_scale": 1.48},
	"kab500l":  {"guided": true,  "mass_kg": 525.0, "drag_k": 0.00018, "glide_lift": 0.54, "blast_r": 210.0, "dmg": 260.0, "scale": Vector3(1.04, 1.04, 1.08), "fx_scale": 1.50},
	"gbu31":    {"guided": true,  "mass_kg": 925.0, "drag_k": 0.00014, "glide_lift": 0.58, "blast_r": 310.0, "dmg": 385.0, "scale": Vector3(1.30, 1.30, 1.32), "fx_scale": 2.25},
	"gbu32":    {"guided": true,  "mass_kg": 460.0, "drag_k": 0.00017, "glide_lift": 0.54, "blast_r": 210.0, "dmg": 255.0, "scale": Vector3(1.02, 1.02, 1.06), "fx_scale": 1.50},
	"gbu38":    {"guided": true,  "mass_kg": 241.0, "drag_k": 0.00020, "glide_lift": 0.50, "blast_r": 165.0, "dmg": 195.0, "scale": Vector3(0.86, 0.86, 0.90), "fx_scale": 1.18},
	"gbu24":    {"guided": true,  "mass_kg": 1050.0,"drag_k": 0.00013, "glide_lift": 0.62, "blast_r": 330.0, "dmg": 410.0, "scale": Vector3(1.34, 1.34, 1.40), "fx_scale": 2.40},
	"aasm250":  {"guided": true,  "mass_kg": 340.0, "drag_k": 0.00015, "glide_lift": 0.64, "blast_r": 195.0, "dmg": 240.0, "scale": Vector3(0.94, 0.94, 0.98), "fx_scale": 1.42},
	"kab1500l": {"guided": true,  "mass_kg": 1525.0,"drag_k": 0.00012, "glide_lift": 0.56, "blast_r": 385.0, "dmg": 485.0, "scale": Vector3(1.34, 1.34, 1.40), "fx_scale": 2.65},
	"storm_shadow":{"guided": true, "cruise_missile": true, "cruise_spd": 295.0, "tercom_agl": 44.0, "popup_dist": 1150.0, "popup_agl": 255.0, "mass_kg": 1300.0,"drag_k": 0.00009, "glide_lift": 0.80, "blast_r": 385.0, "dmg": 485.0, "scale": Vector3(1.22, 1.18, 1.46), "fx_scale": 2.75},
	"fab500":   {"guided": false, "mass_kg": 500.0, "drag_k": 0.00028, "glide_lift": 0.0,  "blast_r": 230.0, "dmg": 270.0, "scale": Vector3(1.08, 1.08, 1.08), "fx_scale": 1.65},
	"fab250":   {"guided": false, "mass_kg": 250.0, "drag_k": 0.00033, "glide_lift": 0.0,  "blast_r": 165.0, "dmg": 185.0, "scale": Vector3(0.86, 0.86, 0.88), "fx_scale": 1.22},
	"mk82":     {"guided": false, "mass_kg": 227.0, "drag_k": 0.00026, "glide_lift": 0.0,  "blast_r": 160.0, "dmg": 180.0, "scale": Vector3(0.85, 0.85, 0.92), "fx_scale": 1.20},
}

# Fallback slot defaults (still used by legacy queries & load recoil calculations)
const ORDNANCE_SPECS := {
	"ir":  {"mass_kg": 100.0, "drag": 0.032, "recoil_pitch": -0.022, "recoil_roll": 0.22, "recoil_vel": 3.2,
		"boost_time": 2.2, "sust_time": 1.4, "boost_acc": 195.0, "sust_acc": 22.0, "launch_bonus": 180.0, "min_launch_spd": 540.0,
		"max_spd": 1040.0, "min_spd": 220.0, "drag_k": 0.000155, "turn_rate": 5.8, "max_g": 42.0,
		"prox_radius": 27.0, "dmg": 88.0, "life": 18.0, "lock_range": 12000.0, "seeker_fov": 0.72, "cooldown": 0.80},
	"arh": {"mass_kg": 210.0, "drag": 0.056, "recoil_pitch": -0.042, "recoil_roll": 0.40, "recoil_vel": 5.5,
		"boost_time": 3.2, "sust_time": 5.4, "boost_acc": 195.0, "sust_acc": 46.0, "launch_bonus": 220.0, "min_launch_spd": 660.0,
		"max_spd": 1420.0, "min_spd": 300.0, "drag_k": 0.000080, "turn_rate": 4.0, "max_g": 32.0,
		"prox_radius": 32.0, "dmg": 112.0, "life": 42.0, "lock_range": 32000.0, "seeker_fov": 0.58, "cooldown": 1.25},
	"kab": {"mass_kg": 520.0, "drag": 0.088, "recoil_pitch": 0.038, "recoil_roll": 0.62, "recoil_vel": 2.0, "cooldown": 0.80},
	"fab": {"mass_kg": 380.0, "drag": 0.082, "recoil_pitch": 0.032, "recoil_roll": 0.54, "recoil_vel": 1.5, "cooldown": 0.24},
}

# 22 BALANCED REAL COMBAT AIRCRAFT (11 ВКС РФ + 11 НАТО / ПС ЗСУ) — 1:1 AUTHENTIC LOADOUTS!
const DATA := {
	"RU": [
		{"id": "su57", "faction": "RU", "name": "Су-57", "role": "ВКС РФ · 5-е пок. · УВТ",
		 "mesh": "res://assets/models/t50.obj", "has_chute": true, "internal_bay": true, "tvc": true,
		 "empty_mass": 18500.0, "max_g": 10.5, "cd0": 0.016, "cl_slope": 4.7,
		 "max_spd": 510.0, "min_spd": 160.0, "kmh": 2440, "turn": 1.52, "roll_rate": 2.90, "hp": 165.0, "stealth": 0.50, "rmul": 1.28,
		 "dmg": 24.0, "flares": 64, "gun_id": "gsh30_1", "ir_id": "r74m2", "arh_id": "r77m", "kab_id": "kab500s", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-74М2 (ИК)", "Р-77М (АРГСН)", "КАБ-500С", "—"], "ammo": [2, 4, 2, 0]},

		{"id": "su35", "faction": "RU", "name": "Су-35С", "role": "ВКС РФ · 4++ · 12 точек · УВТ",
		 "mesh": "res://assets/models/su37.obj", "has_chute": true, "tvc": true,
		 "empty_mass": 18400.0, "max_g": 10.8, "cd0": 0.019, "cl_slope": 4.9,
		 "max_spd": 495.0, "min_spd": 156.0, "kmh": 2400, "turn": 1.62, "roll_rate": 2.98, "hp": 170.0, "stealth": 0.94, "rmul": 1.22,
		 "dmg": 24.0, "flares": 72, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab500kr", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77-1 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 6, 2, 2]},

		{"id": "su34", "faction": "RU", "name": "Су-34", "role": "ВКС РФ · Фронтовой бомбардировщик",
		 "mesh": "res://assets/models/su34.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 22500.0, "max_g": 8.4, "cd0": 0.022, "cl_slope": 4.6,
		 "max_spd": 470.0, "min_spd": 152.0, "kmh": 1900, "turn": 1.32, "roll_rate": 2.48, "hp": 265.0, "stealth": 1.02, "rmul": 1.18,
		 "dmg": 24.0, "flares": 96, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab1500l", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77-1 (АРГСН)", "КАБ-1500Л", "ФАБ-500"], "ammo": [2, 2, 4, 6]},

		{"id": "su30sm", "faction": "RU", "name": "Су-30СМ", "role": "ВКС РФ · Многоцел. 4+ · ПГО · УВТ",
		 "mesh": "res://assets/models/su37.obj", "has_chute": true, "tvc": true,
		 "empty_mass": 18800.0, "max_g": 10.4, "cd0": 0.020, "cl_slope": 4.85,
		 "max_spd": 488.0, "min_spd": 155.0, "kmh": 2125, "turn": 1.58, "roll_rate": 2.92, "hp": 182.0, "stealth": 0.98, "rmul": 1.18,
		 "dmg": 24.0, "flares": 76, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab500kr", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77-1 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 4, 4, 2]},

		{"id": "su27sm", "faction": "RU", "name": "Су-27СМ", "role": "ВКС РФ · Тяж. истреб. · 10 точек",
		 "mesh": "res://assets/models/su27.obj", "has_chute": true,
		 "empty_mass": 16400.0, "max_g": 10.0, "cd0": 0.020, "cl_slope": 4.8,
		 "max_spd": 490.0, "min_spd": 156.0, "kmh": 2430, "turn": 1.56, "roll_rate": 2.86, "hp": 168.0, "stealth": 1.04, "rmul": 1.12,
		 "dmg": 24.0, "flares": 64, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r27er", "kab_id": "kab500kr", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-27ЭР (ПАРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 4, 2, 2]},

		{"id": "su24m", "faction": "RU", "name": "Су-24М", "role": "ВКС РФ · Фронтовой ударный · УМПК",
		 "mesh": "res://assets/models/su24m.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 22300.0, "max_g": 7.6, "cd0": 0.024, "cl_slope": 4.4,
		 "max_spd": 456.0, "min_spd": 150.0, "kmh": 1700, "turn": 1.24, "roll_rate": 2.32, "hp": 255.0, "stealth": 1.06, "rmul": 0.96,
		 "dmg": 16.0, "flares": 96, "gun_id": "gsh6_23", "ir_id": "r60m", "arh_id": "r77_1", "kab_id": "kab1500l", "fab_id": "fab500",
		 "wpns": ["ГШ-6-23М", "Р-60М (ИК)", "—", "КАБ-1500Л", "ФАБ-500"], "ammo": [2, 0, 4, 6]},

		{"id": "mig31bm", "faction": "RU", "name": "МиГ-31БМ", "role": "ВКС РФ · Перехватчик 3000 км/ч · Р-37М",
		 "mesh": "res://assets/models/mig31.obj", "has_chute": true, "long_range_msl": true,
		 "empty_mass": 21820.0, "max_g": 7.8, "cd0": 0.019, "cl_slope": 4.1,
		 "max_spd": 565.0, "min_spd": 180.0, "kmh": 3000, "turn": 1.18, "roll_rate": 2.28, "hp": 210.0, "stealth": 1.12, "rmul": 1.62,
		 "dmg": 16.0, "flares": 64, "gun_id": "gsh6_23", "ir_id": "r73m", "arh_id": "r37m", "kab_id": "kab500kr", "fab_id": "fab500",
		 "wpns": ["ГШ-6-23М", "Р-73М (ИК)", "Р-37М (Гиперзв.)", "—", "—"], "ammo": [2, 4, 0, 0]},

		{"id": "mig29smt", "faction": "RU", "name": "МиГ-29СМТ", "role": "ВКС РФ · Фронтовой истреб. · 6 пилонов",
		 "mesh": "res://assets/models/mig29.obj", "has_chute": true,
		 "empty_mass": 11600.0, "max_g": 10.2, "cd0": 0.021, "cl_slope": 4.7,
		 "max_spd": 482.0, "min_spd": 154.0, "kmh": 2400, "turn": 1.58, "roll_rate": 3.18, "hp": 150.0, "stealth": 0.90, "rmul": 1.04,
		 "dmg": 24.0, "flares": 60, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab500kr", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77-1 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [2, 2, 2, 2]},

		{"id": "mig21", "faction": "RU", "name": "МиГ-21бис", "role": "ВКС РФ · Лёгкий сверхзв. · 4 пилона",
		 "mesh": "res://assets/models/mig21.obj", "has_chute": true,
		 "empty_mass": 5850.0, "max_g": 9.2, "cd0": 0.022, "cl_slope": 4.1,
		 "max_spd": 468.0, "min_spd": 174.0, "kmh": 2175, "turn": 1.44, "roll_rate": 3.45, "hp": 130.0, "stealth": 0.88, "rmul": 0.86,
		 "dmg": 17.0, "flares": 40, "gun_id": "gsh23", "ir_id": "r60m", "arh_id": "r3r", "kab_id": "kab500l", "fab_id": "fab250",
		 "wpns": ["ГШ-23Л", "Р-60М (ИК)", "Р-3Р (ПАРГСН)", "—", "ФАБ-250"], "ammo": [4, 2, 0, 2]},

		{"id": "su25", "faction": "RU", "name": "Су-25СМ", "role": "ВКС РФ · Штурмовик · ГШ-30-2",
		 "mesh": "res://assets/models/su25.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 9800.0, "max_g": 7.4, "cd0": 0.029, "cl_slope": 4.5,
		 "max_spd": 362.0, "min_spd": 134.0, "kmh": 975, "turn": 1.32, "roll_rate": 2.35, "hp": 290.0, "stealth": 1.00, "rmul": 0.82,
		 "dmg": 28.0, "flares": 128, "gun_id": "gsh30_2", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab500l", "fab_id": "fab500",
		 "wpns": ["ГШ-30-2", "Р-73М (ИК)", "—", "КАБ-500Л", "ФАБ-500"], "ammo": [2, 0, 4, 8]},

		{"id": "yak130", "faction": "RU", "name": "Як-130", "role": "ВКС РФ · Лёгкий штурмовик · 6 пилонов",
		 "mesh": "res://assets/models/yak130.obj", "has_chute": false, "is_bomber": true,
		 "empty_mass": 4600.0, "max_g": 8.4, "cd0": 0.025, "cl_slope": 4.7,
		 "max_spd": 374.0, "min_spd": 124.0, "kmh": 1060, "turn": 1.50, "roll_rate": 2.95, "hp": 175.0, "stealth": 0.86, "rmul": 0.84,
		 "dmg": 17.0, "flares": 64, "gun_id": "gsh23", "ir_id": "r73m", "arh_id": "r77_1", "kab_id": "kab500l", "fab_id": "fab250",
		 "wpns": ["ГШ-23Л", "Р-73М (ИК)", "—", "КАБ-500Л", "ФАБ-250"], "ammo": [2, 0, 2, 4]},
	],
	"US": [
		{"id": "f22", "faction": "US", "name": "F-22A Raptor", "role": "ВВС США · 5-е пок. · УВТ",
		 "mesh": "res://assets/models/f22.obj", "has_chute": false, "internal_bay": true, "tvc": true,
		 "empty_mass": 19700.0, "max_g": 10.6, "cd0": 0.016, "cl_slope": 4.7,
		 "max_spd": 514.0, "min_spd": 162.0, "kmh": 2410, "turn": 1.54, "roll_rate": 3.05, "hp": 164.0, "stealth": 0.46, "rmul": 1.30,
		 "dmg": 13.5, "flares": 64, "gun_id": "vulcan", "ir_id": "aim9x", "arh_id": "aim120d", "kab_id": "gbu32", "fab_id": "mk82",
		 "wpns": ["M61A2 Vulcan", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-32 JDAM", "—"], "ammo": [2, 6, 2, 0]},

		{"id": "f35", "faction": "US", "name": "F-35A Lightning II", "role": "ВВС США · 5-е пок. · Ударный стелс",
		 "mesh": "res://assets/models/f35.obj", "has_chute": false, "internal_bay": true,
		 "empty_mass": 13300.0, "max_g": 9.4, "cd0": 0.018, "cl_slope": 4.3,
		 "max_spd": 468.0, "min_spd": 160.0, "kmh": 1960, "turn": 1.38, "roll_rate": 2.78, "hp": 168.0, "stealth": 0.52, "rmul": 1.24,
		 "dmg": 20.0, "flares": 64, "gun_id": "gau22", "ir_id": "aim9x", "arh_id": "aim120c", "kab_id": "gbu31", "fab_id": "mk82",
		 "wpns": ["GAU-22/A", "AIM-9X (ИК)", "AIM-120C-7", "GBU-31 JDAM", "—"], "ammo": [2, 4, 2, 0]},

		{"id": "f15ex", "faction": "US", "name": "F-15EX Eagle II", "role": "ВВС США · Тяж. ударный · CFT",
		 "mesh": "res://assets/models/f15.obj", "has_chute": false,
		 "empty_mass": 14800.0, "max_g": 9.4, "cd0": 0.019, "cl_slope": 4.4,
		 "max_spd": 528.0, "min_spd": 168.0, "kmh": 2655, "turn": 1.36, "roll_rate": 2.76, "hp": 198.0, "stealth": 1.04, "rmul": 1.28,
		 "dmg": 13.5, "flares": 80, "gun_id": "vulcan", "ir_id": "aim9x", "arh_id": "aim120d", "kab_id": "gbu31", "fab_id": "mk82",
		 "wpns": ["M61A1 Vulcan", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-31 JDAM", "Mk-82"], "ammo": [4, 8, 2, 4]},

		{"id": "f14d", "faction": "US", "name": "F-14D Tomcat", "role": "ВМС США · Изм. крыло · 6× Phoenix",
		 "mesh": "res://assets/models/f14.obj", "has_chute": false, "swing_wings": "f14", "long_range_msl": true,
		 "empty_mass": 19800.0, "max_g": 9.0, "cd0": 0.020, "cl_slope": 4.3,
		 "max_spd": 532.0, "min_spd": 158.0, "kmh": 2485, "turn": 1.44, "roll_rate": 2.68, "hp": 186.0, "stealth": 1.06, "rmul": 1.52,
		 "dmg": 13.5, "flares": 64, "gun_id": "vulcan", "ir_id": "aim9m", "arh_id": "aim54c", "kab_id": "gbu24", "fab_id": "mk82",
		 "wpns": ["M61A1 Vulcan", "AIM-9M (ИК)", "AIM-54C Phoenix", "GBU-24 Paveway", "—"], "ammo": [2, 6, 2, 0]},

		{"id": "a10c", "faction": "US", "name": "A-10C Thunderbolt II", "role": "ВВС США · Штурмовик · GAU-8 30мм",
		 "mesh": "res://assets/models/a10.obj", "has_chute": false, "is_bomber": true,
		 "empty_mass": 11300.0, "max_g": 7.4, "cd0": 0.031, "cl_slope": 4.7,
		 "max_spd": 350.0, "min_spd": 128.0, "kmh": 830, "turn": 1.38, "roll_rate": 2.28, "hp": 300.0, "stealth": 1.04, "rmul": 0.80,
		 "dmg": 26.0, "flares": 144, "gun_id": "gau8", "ir_id": "aim9m", "arh_id": "aim120c", "kab_id": "gbu38", "fab_id": "mk82",
		 "wpns": ["GAU-8 Avenger", "AIM-9M (ИК)", "—", "GBU-38 JDAM", "Mk-82"], "ammo": [2, 0, 6, 10]},

		{"id": "f16c", "faction": "US", "name": "F-16AM (ПС ЗСУ)", "role": "ПС ЗСУ / США · Законцовки · 9 точек",
		 "mesh": "res://assets/models/f16.obj", "has_chute": false, "ua_default": true,
		 "empty_mass": 8570.0, "max_g": 10.2, "cd0": 0.019, "cl_slope": 4.6,
		 "max_spd": 480.0, "min_spd": 154.0, "kmh": 2170, "turn": 1.58, "roll_rate": 3.48, "hp": 148.0, "stealth": 0.90, "rmul": 1.12,
		 "dmg": 13.5, "flares": 68, "gun_id": "vulcan", "ir_id": "aim9x", "arh_id": "aim120c", "kab_id": "gbu38", "fab_id": "mk82",
		 "wpns": ["M61A1 Vulcan", "AIM-9X (ИК)", "AIM-120C-7", "GBU-38 JDAM", "Mk-82"], "ammo": [2, 2, 2, 4]},

		{"id": "gripen", "faction": "US", "name": "JAS 39C Gripen", "role": "ПС ЗСУ · ПГО · Meteor + IRIS-T",
		 "mesh": "res://assets/models/gripen.obj", "has_chute": false, "ua_default": true,
		 "empty_mass": 6800.0, "max_g": 10.4, "cd0": 0.017, "cl_slope": 4.8,
		 "max_spd": 496.0, "min_spd": 144.0, "kmh": 2200, "turn": 1.64, "roll_rate": 3.68, "hp": 154.0, "stealth": 0.78, "rmul": 1.26,
		 "dmg": 22.0, "flares": 80, "gun_id": "bk27", "ir_id": "irist_aam", "arh_id": "meteor", "kab_id": "gbu38", "fab_id": "mk82",
		 "wpns": ["BK-27 (27мм)", "IRIS-T (ИК)", "MBDA Meteor", "GBU-38 JDAM", "Mk-82"], "ammo": [2, 4, 2, 2]},

		{"id": "mirage2000", "faction": "US", "name": "Mirage 2000-5F", "role": "ПС ЗСУ · Дельта · MICA + AASM",
		 "mesh": "res://assets/models/mirage2000.obj", "has_chute": false, "ua_default": true,
		 "empty_mass": 7500.0, "max_g": 10.0, "cd0": 0.018, "cl_slope": 4.65,
		 "max_spd": 506.0, "min_spd": 148.0, "kmh": 2335, "turn": 1.62, "roll_rate": 3.62, "hp": 152.0, "stealth": 0.84, "rmul": 1.18,
		 "dmg": 25.0, "flares": 72, "gun_id": "defa554", "ir_id": "mica_ir", "arh_id": "mica_em", "kab_id": "aasm250", "fab_id": "mk82",
		 "wpns": ["DEFA 554 (2×30)", "MICA IR (ИК)", "MICA EM (АРГСН)", "AASM-250 Hammer", "Mk-82"], "ammo": [2, 4, 4, 2]},

		{"id": "su27_ua", "faction": "US", "name": "Су-27П1М (ПС ЗСУ)", "role": "ПС ЗСУ · Пиксель · 10 точек",
		 "mesh": "res://assets/models/su27.obj", "has_chute": true, "ua_default": true, "ua_locked": true,
		 "empty_mass": 16400.0, "max_g": 10.0, "cd0": 0.020, "cl_slope": 4.8,
		 "max_spd": 490.0, "min_spd": 156.0, "kmh": 2430, "turn": 1.56, "roll_rate": 2.86, "hp": 168.0, "stealth": 1.04, "rmul": 1.14,
		 "dmg": 24.0, "flares": 68, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r27er", "kab_id": "gbu38", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-27ЭР (ПАРГСН)", "GBU-38 JDAM", "ФАБ-500"], "ammo": [4, 4, 2, 2]},

		{"id": "mig29_ua", "faction": "US", "name": "МиГ-29МУ1 (ПС ЗСУ)", "role": "ПС ЗСУ · Фронтовой пиксель · JDAM",
		 "mesh": "res://assets/models/mig29.obj", "has_chute": true, "ua_default": true, "ua_locked": true,
		 "empty_mass": 11200.0, "max_g": 10.2, "cd0": 0.021, "cl_slope": 4.7,
		 "max_spd": 482.0, "min_spd": 154.0, "kmh": 2400, "turn": 1.60, "roll_rate": 3.22, "hp": 152.0, "stealth": 0.90, "rmul": 1.06,
		 "dmg": 24.0, "flares": 64, "gun_id": "gsh30_1", "ir_id": "r73m", "arh_id": "r27er", "kab_id": "gbu38", "fab_id": "fab500",
		 "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-27ЭР (ПАРГСН)", "GBU-38 JDAM", "ФАБ-500"], "ammo": [2, 2, 2, 2]},

		{"id": "su24m_ua", "faction": "US", "name": "Су-24М (ПС ЗСУ)", "role": "ПС ЗСУ · Storm Shadow / SCALP",
		 "mesh": "res://assets/models/su24m.obj", "has_chute": true, "is_bomber": true, "ua_default": true, "ua_locked": true,
		 "empty_mass": 22300.0, "max_g": 7.6, "cd0": 0.024, "cl_slope": 4.4,
		 "max_spd": 456.0, "min_spd": 150.0, "kmh": 1700, "turn": 1.24, "roll_rate": 2.32, "hp": 255.0, "stealth": 1.06, "rmul": 1.02,
		 "dmg": 16.0, "flares": 96, "gun_id": "gsh6_23", "ir_id": "r60m", "arh_id": "mica_em", "kab_id": "storm_shadow", "fab_id": "fab500",
		 "wpns": ["ГШ-6-23М", "Р-60М (ИК)", "—", "Storm Shadow", "ФАБ-500"], "ammo": [2, 0, 2, 4]},
	]
}


static func get_gun_profile(spec: Dictionary) -> Dictionary:
	return GUN_PROFILES.get(String(spec.get("gun_id", "gsh30_1")), GUN_PROFILES["gsh30_1"])


static func get_missile_profile(spec: Dictionary, slot: String) -> Dictionary:
	var key := String(spec.get("ir_id" if slot == "ir" else "arh_id", "r73m" if slot == "ir" else "r77_1"))
	return MISSILE_PROFILES.get(key, MISSILE_PROFILES["r73m" if slot == "ir" else "r77_1"])


static func get_bomb_profile(spec: Dictionary, slot: String) -> Dictionary:
	var key := String(spec.get("kab_id" if slot == "kab" else "fab_id", "kab500s" if slot == "kab" else "fab500"))
	return BOMB_PROFILES.get(key, BOMB_PROFILES["kab500s" if slot == "kab" else "fab500"])


static func find_spec(fac: String, ac_id: String) -> Dictionary:
	var list: Array = DATA.get(fac, DATA["RU"])
	for sp in list:
		if String(sp["id"]) == ac_id:
			return sp
	return list[0]


static func effective_rcs(j: Jet) -> float:
	var base_rcs: float = float(j.spec["stealth"])
	var ab_spike: float = 0.14 if j.afterburner else 0.0
	var ext_spike := 0.0
	if not bool(j.spec.get("internal_bay", false)):
		ext_spike = minf(0.14, j.payload_mass_kg * 0.000018)
	return clampf(base_rcs + ab_spike + ext_spike, 0.24, 1.38)


class Jet:
	var uid: String = ""
	var slot_idx: int = 0
	var faction: String = "RU"
	var spec: Dictionary = {}
	var is_player: bool = false
	var is_remote_human: bool = false
	var net_tgt_pos: Vector3 = Vector3.ZERO
	var net_tgt_basis: Basis = Basis.IDENTITY

	# 3D Scene Nodes
	var root: Node3D
	var model_node: MeshInstance3D
	var wing_l_mesh: MeshInstance3D
	var wing_r_mesh: MeshInstance3D
	var ab_node: Node3D
	var ab_pivots: Array = []
	var noz_pivots: Array = []
	var noz_petal_groups: Array = []
	var noz_glow_mats: Array = []
	var ab_light: OmniLight3D = null
	var gear_node: Node3D
	var gear_pivots: Array = []
	var gear_ground_y: float = -5.5
	var chute_node: Node3D
	var airbrake_node: Node3D
	var wing_l_node: Node3D
	var wing_r_node: Node3D
	var cockpit_node: Node3D
	var cockpit_refs: Dictionary = {}
	var wingtip_local: Vector3 = Vector3(10.0, 0.0, 4.0)

	# Animated aerodynamic control surfaces
	var aileron_l: Node3D
	var aileron_r: Node3D
	var flap_l: Node3D
	var flap_r: Node3D
	var elevator_l: Node3D
	var elevator_r: Node3D
	var rudders: Array = []
	var ctrl_ail_anim: float = 0.0
	var ctrl_elv_anim: float = 0.0
	var ctrl_rud_anim: float = 0.0
	var ctrl_flp_anim: float = 0.0

	# Swing-wing state
	var wing_sweep_mode: int = 0
	var wing_sweep_anim: float = 0.0

	# Sonic boom state
	var was_supersonic: bool = false
	var was_hypersonic: bool = false
	var boom_cd: float = 0.0

	# Per-station ordnance hardpoints
	var stations: Array = []
	var salvo_mode: int = 0
	var next_side_toggle: int = -1

	# Computed dynamic payload aerodynamics
	var payload_mass_kg: float = 0.0
	var empty_mass_kg: float = 16000.0
	var mass_ratio: float = 1.0
	var payload_drag: float = 0.0
	var inertia_roll_mul: float = 1.0
	var inertia_pitch_mul: float = 1.0
	var asym_roll_torque: float = 0.0
	var asym_yaw_torque: float = 0.0
	var cg_offset_norm: float = 0.0
	var roll_trim: float = 0.0

	# True 6-DOF Quaternion/Basis Flight State
	var pos: Vector3 = Vector3.ZERO
	var prev_pos: Vector3 = Vector3.ZERO
	var rot: Basis = Basis.IDENTITY
	var vel: Vector3 = Vector3(0.0, 0.0, -250.0)
	var ang_vel: Vector3 = Vector3.ZERO
	var speed: float = 260.0
	var aoa_rad: float = 0.0
	var sideslip_rad: float = 0.0
	var stall_factor: float = 0.0
	var g_load: float = 1.0
	var g_blackout: float = 0.0

	var in_pitch: float = 0.0
	var in_roll: float = 0.0
	var in_yaw: float = 0.0
	var mouse_smooth: Vector2 = Vector2.ZERO
	var mouse_aim_world: Vector3 = Vector3(0.0, 0.0, -1.0)

	var yaw: float = 0.0
	var pitch: float = 0.0
	var bank: float = 0.0

	# Aerodynamic & Stall state

	# Propulsion & Systems
	var throttle: float = 0.72
	var ab_toggled: bool = false
	var afterburner: bool = false
	var airbrake: bool = false
	var airbrake_anim: float = 0.0
	var fuel: float = 100.0
	var hp: float = 160.0
	var max_hp: float = 160.0

	# Localized War Thunder Subsystem & Structural Damage
	var sub_engine: float = 1.0
	var sub_engine_l: float = 1.0
	var sub_engine_r: float = 1.0
	var sub_wing_l: float = 1.0
	var sub_wing_r: float = 1.0
	var sub_tail: float = 1.0
	var sub_nose: float = 1.0
	var sub_controls: float = 1.0
	var wing_l_cut: float = 99.0  # shader lp |x| distance; 99 = intact
	var wing_r_cut: float = 99.0
	var tail_cut: float = 99.0    # shader lp z distance; 99 = intact
	var wing_l_torn: bool = false
	var wing_r_torn: bool = false
	var tail_torn: bool = false
	var model_scale: float = 1.5
	var dmg_hits: Array = []      # up to 4 Vector4(lp.x, lp.y, lp.z, radius)
	var fire_spots: Array = []    # [{local: Vector3, intensity: float, life: float, smoke_cd: float, flame_cd: float, zone: String}]
	var tear_caps: Array = []     # charred internal spar rib caps attached to root at tear faces
	var fuel_leak: float = 0.0
	var fuel_leak_pos: Vector3 = Vector3(0.0, -0.3, 2.5)
	var damage_flash: float = 0.0
	var ai_ejected: bool = false
	var crash_fire_cd: float = 0.0

	# Lifecycle & Airfield state
	var state: String = "flying" # flying | landing | servicing | runway | dying | dead
	var gear_down: bool = false
	var gear_anim: float = 0.0
	var chute_deployed: bool = false
	var apu_active: bool = false
	var service_prog: float = 0.0
	var takeoff_auto_retract: bool = false
	var smoke_cd: float = 0.0
	var vortex_cd: float = 0.0
	var lerx_cd: float = 0.0
	var dying_timer: float = 0.0
	var spin_rate: float = 2.6

	# Weapons
	var selected_wpn: int = 2
	var ammo: Dictionary = {}
	var max_ammo: Dictionary = {}
	var cd: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	var flare_cd: float = 0.0
	var chaff_active: float = 0.0
	var buffet_phase: float = 0.0
	var _last_station_sig: int = -1

	# AI state
	var ai_target_uid: String = ""
	var ai_des_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	var ai_des_thr: float = 0.80
	var ai_think_cd: float = 0.0
	var flank_side: float = 1.0
	var evade_dir: float = 1.0
	var crank_timer: float = 0.0

	func forward() -> Vector3:
		return (-rot.z).normalized()

	func right_vec() -> Vector3:
		return rot.x.normalized()

	func up_vec() -> Vector3:
		return rot.y.normalized()

	func kmh() -> float:
		var ms: float = maxf(1.0, float(spec.get("max_spd", 480.0)))
		return (speed / ms) * float(spec.get("kmh", 2300.0))

	func mach() -> float:
		# Real altitude speed of sound drops from 1225 km/h at sea level to ~1062 km/h at 11 km+!
		var sos_kmh := lerpf(1225.0, 1062.0, clampf(pos.y / 11500.0, 0.0, 1.0))
		return kmh() / sos_kmh

	func sync_euler_from_basis() -> void:
		var f := forward()
		pitch = asin(clampf(f.y, -1.0, 1.0))
		yaw = atan2(-f.x, -f.z)
		var r_flat := Vector3(cos(yaw), 0.0, -sin(yaw))
		var u_flat := r_flat.cross(f).normalized()
		if u_flat.length_squared() > 0.01:
			bank = atan2(right_vec().dot(u_flat), right_vec().dot(r_flat))
		else:
			bank = 0.0

	func set_basis_from_euler(p: float, y: float, b: float) -> void:
		pitch = p; yaw = y; bank = b
		rot = Basis.from_euler(Vector3(p, y, b), EULER_ORDER_YXZ).orthonormalized()
		if root != null:
			root.basis = rot

	func recalc_loadout_physics() -> void:
		empty_mass_kg = maxf(3000.0, float(spec.get("empty_mass", 16000.0)))
		var is_internal := bool(spec.get("internal_bay", false))
		var half_span := maxf(5.0, absf(wingtip_local.x))
		var tot_mass := 0.0
		var tot_drag := 0.0
		var moment_mass := 0.0
		var moment_drag := 0.0
		var roll_inertia_add := 0.0

		for st in stations:
			var cnt: int = int(st["count"])
			if cnt <= 0:
				continue
			var key: String = String(st["slot"])
			var m_each := 110.0
			var d_each := 0.036
			if key in ["ir", "arh"]:
				var mp := AircraftSpecs.get_missile_profile(spec, key)
				m_each = float(mp["mass_kg"]); d_each = float(mp["drag"])
			elif key in ["kab", "fab"]:
				var bp := AircraftSpecs.get_bomb_profile(spec, key)
				m_each = float(bp["mass_kg"]); d_each = 0.088 if m_each > 450.0 else 0.056
			d_each *= (0.06 if (is_internal and not bool(st.get("external_tip", false))) else 1.0)
			var ax: float = float(st["arm_x"])
			var stack_m := m_each * float(cnt)
			var stack_d := d_each * float(cnt)
			tot_mass += stack_m
			tot_drag += stack_d
			var eff_arm := ax * (0.22 if is_internal else 1.0)
			moment_mass += stack_m * eff_arm
			moment_drag += stack_d * eff_arm
			roll_inertia_add += stack_m * (eff_arm * eff_arm)

		payload_mass_kg = tot_mass
		mass_ratio = 1.0 + (tot_mass / empty_mass_kg) * 1.32
		payload_drag = tot_drag * 0.40
		var ref_i := empty_mass_kg * (half_span * 0.36) * (half_span * 0.36)
		inertia_roll_mul = clampf(1.0 + (roll_inertia_add / maxf(1000.0, ref_i)) * 1.40, 1.0, 2.35)
		inertia_pitch_mul = clampf(1.0 + (tot_mass / empty_mass_kg) * 0.85, 1.0, 1.85)
		var norm_m := moment_mass / (empty_mass_kg * half_span * 0.14)
		cg_offset_norm = clampf(norm_m * 2.4, -1.0, 1.0)
		asym_roll_torque = clampf(norm_m * 1.15, -0.82, 0.82)
		asym_yaw_torque = clampf((moment_drag / maxf(1.0, half_span * 0.5)) * 0.44, -0.32, 0.32)

	func sync_station_visuals() -> void:
		var sig: int = (1 if wing_l_torn else 0) | (2 if wing_r_torn else 0) | (4 if tail_torn else 0)
		for st in stations:
			sig = (sig << 2) | clampi(int(st["count"]), 0, 3)
		if sig == _last_station_sig:
			return
		_last_station_sig = sig
		for st in stations:
			var cnt: int = int(st["count"])
			var wn = st.get("node", null)
			if wn != null and is_instance_valid(wn):
				wn.visible = cnt > 0
			var wn2 = st.get("node_rack2", null)
			if wn2 != null and is_instance_valid(wn2):
				wn2.visible = cnt > 1
			var wn3 = st.get("node_rack3", null)
			if wn3 != null and is_instance_valid(wn3):
				wn3.visible = cnt > 2

	func reset_subsystems() -> void:
		sub_engine = 1.0; sub_engine_l = 1.0; sub_engine_r = 1.0
		sub_wing_l = 1.0; sub_wing_r = 1.0; sub_tail = 1.0; sub_nose = 1.0
		sub_controls = 1.0; fuel_leak = 0.0; damage_flash = 0.0
		fuel_leak_pos = Vector3(0.0, -0.3, 2.5)
		wing_l_cut = 99.0; wing_r_cut = 99.0; tail_cut = 99.0
		wing_l_torn = false; wing_r_torn = false; tail_torn = false
		dmg_hits.clear()
		fire_spots.clear()
		for tc in tear_caps:
			if tc != null and is_instance_valid(tc):
				(tc as Node).queue_free()
		tear_caps.clear()
		if aileron_l != null and is_instance_valid(aileron_l): aileron_l.visible = true
		if aileron_r != null and is_instance_valid(aileron_r): aileron_r.visible = true
		if flap_l != null and is_instance_valid(flap_l): flap_l.visible = true
		if flap_r != null and is_instance_valid(flap_r): flap_r.visible = true
		if elevator_l != null and is_instance_valid(elevator_l): elevator_l.visible = true
		if elevator_r != null and is_instance_valid(elevator_r): elevator_r.visible = true
		for rn in rudders:
			if rn != null and is_instance_valid(rn): (rn as Node3D).visible = true
		if wing_l_node != null and is_instance_valid(wing_l_node): wing_l_node.visible = true
		if wing_r_node != null and is_instance_valid(wing_r_node): wing_r_node.visible = true
		for st in stations:
			var mn_p = st.get("mount_node", null)
			if mn_p != null and is_instance_valid(mn_p) and mn_p is Node3D:
				(mn_p as Node3D).visible = true
			var wn = st.get("node", null)
			if wn != null and is_instance_valid(wn):
				var par = (wn as Node).get_parent()
				if par != null and par != root and par is Node3D:
					(par as Node3D).visible = true
		ai_ejected = false; crash_fire_cd = 0.0
		_last_station_sig = -1
		update_damage_shader()

	func overall_damage() -> float:
		return clampf(1.0 - (hp / maxf(1.0, max_hp)), 0.0, 1.0)

	func record_hit_spot(local_root_pos: Vector3, radius_root: float) -> void:
		var inv_s := 1.0 / maxf(0.1, model_scale)
		var lp := local_root_pos * inv_s
		var r := clampf(radius_root * inv_s, 0.55, 2.65)
		var v4 := Vector4(lp.x, lp.y, lp.z, r)
		# Merge if very close to an existing crater (grows the blasted hole!)
		for i in range(dmg_hits.size()):
			var ex: Vector4 = dmg_hits[i]
			if Vector3(ex.x - lp.x, ex.y - lp.y, ex.z - lp.z).length() < 0.85:
				dmg_hits[i] = Vector4(lerpf(ex.x, lp.x, 0.35), lerpf(ex.y, lp.y, 0.35), lerpf(ex.z, lp.z, 0.35), minf(2.9, maxf(ex.w, r) + 0.25))
				return
		if dmg_hits.size() >= 4:
			dmg_hits.remove_at(0)
		dmg_hits.append(v4)

	func _push_dmg_to_mesh(mi: MeshInstance3D, dl: float, dz: Vector4, tc: Vector4) -> void:
		if mi == null or not is_instance_valid(mi):
			return
		mi.set_instance_shader_parameter("damage_level", dl)
		mi.set_instance_shader_parameter("dmg_zones", dz)
		mi.set_instance_shader_parameter("tear_cuts", tc)
		for hi in range(4):
			var hv: Vector4 = dmg_hits[hi] if hi < dmg_hits.size() else Vector4.ZERO
			mi.set_instance_shader_parameter("dmg_hit%d" % hi, hv)

	func update_damage_shader() -> void:
		var dl := overall_damage()
		var dz := Vector4(
			clampf(1.0 - sub_wing_l, 0.0, 1.0),
			clampf(1.0 - sub_wing_r, 0.0, 1.0),
			clampf(1.0 - sub_tail, 0.0, 1.0),
			clampf(1.0 - sub_engine, 0.0, 1.0)
		)
		var tc := Vector4(wing_l_cut, wing_r_cut, tail_cut, clampf(1.0 - sub_nose, 0.0, 1.0))
		_push_dmg_to_mesh(model_node, dl, dz, tc)
		_push_dmg_to_mesh(wing_l_mesh, maxf(dl * 0.35, 1.0 - sub_wing_l), dz, tc)
		_push_dmg_to_mesh(wing_r_mesh, maxf(dl * 0.35, 1.0 - sub_wing_r), dz, tc)
