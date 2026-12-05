class_name AircraftSpecs
extends RefCounted

# ============================================================================
# Master Aircraft Database (25 Jets: 12 RU + 13 US), Ordnance Physical Specs,
# and 6-DOF Jet State Container (Aerodynamics, Cobra, Hardpoints, Subsystems)
# ============================================================================

const WORLD_LIMIT: float = 17500.0
const FLARE_COOLDOWN: float = 0.55
const BOMB_GRAVITY: float = 54.0
const SQUAD_SIZE: int = 7
const NET_DEFAULT_PORT: int = 24565
const BASE_RU := Vector3(-10600.0, 20.0, -2400.0)
const BASE_US := Vector3(10600.0, 20.0, 2400.0)

# Physical ordnance table — directly affects total aircraft mass, drag,
# moment of inertia, asymmetric wing roll/yaw torque, and recoil impulse!
const ORDNANCE_SPECS := {
	"ir": {
		"mass_kg": 115.0,
		"drag": 0.036,
		"recoil_pitch": -0.025,
		"recoil_roll": 0.24,
		"recoil_vel": 3.5,
		"boost_time": 2.1,
		"sust_time": 1.8,
		"boost_acc": 165.0,
		"sust_acc": 22.0,
		"launch_bonus": 195.0,
		"min_launch_spd": 610.0,
		"max_spd": 1020.0,
		"min_spd": 260.0,
		"drag_k": 0.000155,
		"turn_rate": 4.9,
		"max_g": 34.0,
		"prox_radius": 28.0,
		"dmg": 88.0,
		"life": 17.0,
		"lock_range": 9200.0,
		"seeker_fov": 0.64,
		"cooldown": 0.85,
	},
	"arh": {
		"mass_kg": 225.0,
		"drag": 0.062,
		"recoil_pitch": -0.045,
		"recoil_roll": 0.42,
		"recoil_vel": 6.0,
		"boost_time": 3.0,
		"sust_time": 4.6,
		"boost_acc": 175.0,
		"sust_acc": 38.0,
		"launch_bonus": 220.0,
		"min_launch_spd": 680.0,
		"max_spd": 1240.0,
		"min_spd": 310.0,
		"drag_k": 0.000105,
		"turn_rate": 3.4,
		"max_g": 24.0,
		"prox_radius": 32.0,
		"dmg": 112.0,
		"life": 28.0,
		"lock_range": 18500.0,
		"seeker_fov": 0.56,
		"cooldown": 1.30,
	},
	"kab": {
		"mass_kg": 540.0,
		"drag": 0.095,
		"recoil_pitch": 0.04,
		"recoil_roll": 0.65,
		"recoil_vel": 2.0,
		"cooldown": 0.85,
	},
	"fab": {
		"mass_kg": 470.0,
		"drag": 0.088,
		"recoil_pitch": 0.035,
		"recoil_roll": 0.58,
		"recoil_vel": 1.5,
		"cooldown": 0.28,
	},
}

const DATA := {
	"RU": [
		{"id": "su57", "faction": "RU", "name": "Су-57 (Т-50)", "role": "Стелс 5-го пок. · УВТ · Кобра",
		 "mesh": "res://assets/models/t50.obj", "has_chute": true, "internal_bay": true, "tvc": true,
		 "empty_mass": 18500.0, "cobra_tier": 2, "cobra_aoa": 108.0, "max_g": 10.5, "cd0": 0.017, "cl_slope": 4.6,
		 "max_spd": 490.0, "min_spd": 165.0, "kmh": 2450, "turn": 1.48, "roll_rate": 2.85, "hp": 162.0, "stealth": 0.56, "rmul": 1.20,
		 "dmg": 20.0, "flares": 64, "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77М (АРГСН)", "КАБ-500С", "ФАБ-500"], "ammo": [4, 6, 4, 6]},
		{"id": "su35", "faction": "RU", "name": "Су-35С", "role": "Сверхманёвр. УВТ · Кобра 112°",
		 "mesh": "res://assets/models/su37.obj", "has_chute": true, "tvc": true,
		 "empty_mass": 18400.0, "cobra_tier": 2, "cobra_aoa": 112.0, "max_g": 10.8, "cd0": 0.020, "cl_slope": 4.9,
		 "max_spd": 478.0, "min_spd": 158.0, "kmh": 2390, "turn": 1.60, "roll_rate": 2.95, "hp": 166.0, "stealth": 0.98, "rmul": 1.14,
		 "dmg": 20.0, "flares": 64, "wpns": ["ГШ-30-1", "Р-73М (ИК)", "Р-77-1 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 6, 4, 6]},
		{"id": "su30sm", "faction": "RU", "name": "Су-30СМ", "role": "Многоцелевой ПГО · УВТ · Кобра",
		 "mesh": "res://assets/models/su37.obj", "has_chute": true, "tvc": true,
		 "empty_mass": 18800.0, "cobra_tier": 2, "cobra_aoa": 108.0, "max_g": 10.2, "cd0": 0.021, "cl_slope": 4.8,
		 "max_spd": 462.0, "min_spd": 160.0, "kmh": 2125, "turn": 1.52, "roll_rate": 2.75, "hp": 176.0, "stealth": 1.02, "rmul": 1.10,
		 "dmg": 20.0, "flares": 64, "wpns": ["ГШ-30-1", "Р-73 (ИК)", "Р-77-1 (АРГСН)", "КАБ-500С", "ФАБ-500"], "ammo": [4, 6, 4, 6]},
		{"id": "su27sm", "faction": "RU", "name": "Су-27СМ", "role": "Легенда Кобры Пугачёва",
		 "mesh": "res://assets/models/su27.obj", "has_chute": true,
		 "empty_mass": 16400.0, "cobra_tier": 2, "cobra_aoa": 110.0, "max_g": 10.0, "cd0": 0.020, "cl_slope": 4.8,
		 "max_spd": 476.0, "min_spd": 158.0, "kmh": 2430, "turn": 1.54, "roll_rate": 2.85, "hp": 165.0, "stealth": 1.04, "rmul": 1.08,
		 "dmg": 20.0, "flares": 64, "wpns": ["ГШ-30-1", "Р-73 (ИК)", "Р-77 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 6, 4, 6]},
		{"id": "su34", "faction": "RU", "name": "Су-34", "role": "Фронтовой бомбардировщик",
		 "mesh": "res://assets/models/su27.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 22500.0, "cobra_tier": 1, "cobra_aoa": 72.0, "max_g": 7.8, "cd0": 0.024, "cl_slope": 4.2,
		 "max_spd": 420.0, "min_spd": 162.0, "kmh": 1900, "turn": 1.18, "roll_rate": 2.15, "hp": 240.0, "stealth": 1.04, "rmul": 0.98,
		 "dmg": 21.0, "flares": 80, "wpns": ["ГШ-30-1", "Р-73 (ИК)", "Р-77 (АРГСН)", "КАБ-500С", "ФАБ-500"], "ammo": [4, 4, 8, 10]},
		{"id": "mig31", "faction": "RU", "name": "МиГ-31БМ", "role": "Высотный BVR-перехватчик",
		 "mesh": "res://assets/models/mig29.obj", "has_chute": true, "long_range_msl": true,
		 "empty_mass": 21800.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 6.8, "cd0": 0.019, "cl_slope": 3.7,
		 "max_spd": 560.0, "min_spd": 205.0, "kmh": 3000, "turn": 1.06, "roll_rate": 2.05, "hp": 185.0, "stealth": 1.10, "rmul": 1.44,
		 "dmg": 18.0, "flares": 48, "wpns": ["ГШ-6-23М", "Р-73 (ИК)", "Р-37М (АРГСН)", "КАБ-500", "ФАБ-500"], "ammo": [2, 6, 2, 4]},
		{"id": "mig29smt", "faction": "RU", "name": "МиГ-29СМТ", "role": "Фронтовой истреб. · Кобра",
		 "mesh": "res://assets/models/mig29.obj", "has_chute": true,
		 "empty_mass": 11600.0, "cobra_tier": 2, "cobra_aoa": 100.0, "max_g": 10.2, "cd0": 0.021, "cl_slope": 4.7,
		 "max_spd": 470.0, "min_spd": 156.0, "kmh": 2400, "turn": 1.56, "roll_rate": 3.15, "hp": 148.0, "stealth": 0.90, "rmul": 1.02,
		 "dmg": 20.0, "flares": 60, "wpns": ["ГШ-30-1", "Р-73Э (ИК)", "Р-77 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 4, 4, 4]},
		{"id": "mig21", "faction": "RU", "name": "МиГ-21бис", "role": "Лёгкий сверхзвуковой",
		 "mesh": "res://assets/models/mig21.obj", "has_chute": true,
		 "empty_mass": 5850.0, "cobra_tier": 1, "cobra_aoa": 78.0, "max_g": 9.2, "cd0": 0.022, "cl_slope": 4.1,
		 "max_spd": 465.0, "min_spd": 175.0, "kmh": 2175, "turn": 1.44, "roll_rate": 3.40, "hp": 128.0, "stealth": 0.90, "rmul": 0.88,
		 "dmg": 19.0, "flares": 40, "wpns": ["ГШ-23Л", "Р-60М (ИК)", "Р-3Р (АРГСН)", "КАБ-250", "ФАБ-500"], "ammo": [4, 2, 2, 4]},
		{"id": "mig15", "faction": "RU", "name": "МиГ-15бис", "role": "Классика реакт. эры",
		 "mesh": "res://assets/models/mig15.obj", "has_chute": false,
		 "empty_mass": 3680.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 8.6, "cd0": 0.024, "cl_slope": 4.4,
		 "max_spd": 350.0, "min_spd": 130.0, "kmh": 1076, "turn": 1.62, "roll_rate": 3.30, "hp": 124.0, "stealth": 0.88, "rmul": 0.78,
		 "dmg": 28.0, "flares": 32, "wpns": ["Н-37Д + НР-23", "Р-3С (ИК)", "Р-27 (АРГСН)", "КАБ-250", "ФАБ-250"], "ammo": [2, 0, 2, 4]},
		{"id": "su25", "faction": "RU", "name": "Су-25СМ", "role": "Бронированный штурмовик",
		 "mesh": "res://assets/models/su25.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 9800.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 7.4, "cd0": 0.029, "cl_slope": 4.5,
		 "max_spd": 355.0, "min_spd": 138.0, "kmh": 980, "turn": 1.32, "roll_rate": 2.35, "hp": 275.0, "stealth": 1.00, "rmul": 0.85,
		 "dmg": 28.0, "flares": 96, "wpns": ["ГШ-30-2", "Р-73 (ИК)", "Р-77 (АРГСН)", "КАБ-500Л", "ФАБ-500"], "ammo": [4, 2, 8, 10]},
		{"id": "su25t", "faction": "RU", "name": "Су-25Т", "role": "Противотанковый штурм.",
		 "mesh": "res://assets/models/su25.obj", "has_chute": true, "is_bomber": true,
		 "empty_mass": 10600.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 7.2, "cd0": 0.030, "cl_slope": 4.5,
		 "max_spd": 350.0, "min_spd": 140.0, "kmh": 950, "turn": 1.28, "roll_rate": 2.25, "hp": 285.0, "stealth": 1.00, "rmul": 0.88,
		 "dmg": 28.0, "flares": 96, "wpns": ["ГШ-30-2", "Р-73 (ИК)", "Р-77 (АРГСН)", "КАБ-500Кр", "ФАБ-500"], "ammo": [4, 2, 10, 10]},
		{"id": "tu160", "faction": "RU", "name": "Ту-160М", "role": "Страт. бомб. · Изм. крыло",
		 "mesh": "res://assets/models/b1b.obj", "has_chute": true, "is_bomber": true, "internal_bay": true, "swing_wings": "bomber",
		 "empty_mass": 62000.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 4.8, "cd0": 0.022, "cl_slope": 3.8,
		 "max_spd": 485.0, "min_spd": 182.0, "kmh": 2220, "turn": 0.90, "roll_rate": 1.45, "hp": 350.0, "stealth": 1.12, "rmul": 1.15,
		 "dmg": 22.0, "flares": 112, "wpns": ["Оборона 30мм", "Р-73 (ИК)", "Р-77М (АРГСН)", "КАБ-1500", "ФАБ-500"], "ammo": [2, 4, 12, 14]}
	],
	"US": [
		{"id": "f22", "faction": "US", "name": "F-22 Raptor", "role": "Стелс 5-го пок. · УВТ · Кобра",
		 "mesh": "res://assets/models/f22.obj", "has_chute": false, "internal_bay": true, "tvc": true,
		 "empty_mass": 19700.0, "cobra_tier": 2, "cobra_aoa": 106.0, "max_g": 10.6, "cd0": 0.017, "cl_slope": 4.7,
		 "max_spd": 495.0, "min_spd": 165.0, "kmh": 2410, "turn": 1.50, "roll_rate": 3.00, "hp": 162.0, "stealth": 0.54, "rmul": 1.22,
		 "dmg": 19.0, "flares": 64, "wpns": ["M61A2 Vulcan", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-32 JDAM", "Mk-82"], "ammo": [4, 6, 4, 6]},
		{"id": "f35", "faction": "US", "name": "F-35A Lightning II", "role": "Стелс-ударный истреб.",
		 "mesh": "res://assets/models/f35.obj", "has_chute": false, "internal_bay": true,
		 "empty_mass": 13300.0, "cobra_tier": 1, "cobra_aoa": 84.0, "max_g": 9.4, "cd0": 0.019, "cl_slope": 4.3,
		 "max_spd": 452.0, "min_spd": 162.0, "kmh": 1960, "turn": 1.36, "roll_rate": 2.75, "hp": 166.0, "stealth": 0.58, "rmul": 1.18,
		 "dmg": 20.0, "flares": 64, "wpns": ["GAU-22/A", "AIM-9X (ИК)", "AIM-120C (АРГСН)", "GBU-31 JDAM", "Mk-82"], "ammo": [4, 6, 6, 6]},
		{"id": "f15ex", "faction": "US", "name": "F-15EX Eagle II", "role": "Ракетный крейсер",
		 "mesh": "res://assets/models/f15.obj", "has_chute": false,
		 "empty_mass": 14800.0, "cobra_tier": 1, "cobra_aoa": 80.0, "max_g": 9.2, "cd0": 0.020, "cl_slope": 4.3,
		 "max_spd": 515.0, "min_spd": 172.0, "kmh": 2650, "turn": 1.32, "roll_rate": 2.70, "hp": 198.0, "stealth": 1.06, "rmul": 1.24,
		 "dmg": 19.0, "flares": 72, "wpns": ["M61A1 Vulcan", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-31 JDAM", "Mk-82"], "ammo": [4, 8, 6, 8]},
		{"id": "f15c", "faction": "US", "name": "F-15C Eagle", "role": "Истребитель завоевания",
		 "mesh": "res://assets/models/f15.obj", "has_chute": false,
		 "empty_mass": 12700.0, "cobra_tier": 1, "cobra_aoa": 84.0, "max_g": 9.6, "cd0": 0.019, "cl_slope": 4.4,
		 "max_spd": 510.0, "min_spd": 168.0, "kmh": 2655, "turn": 1.38, "roll_rate": 2.85, "hp": 176.0, "stealth": 1.04, "rmul": 1.18,
		 "dmg": 19.0, "flares": 64, "wpns": ["M61A1 Vulcan", "AIM-9M (ИК)", "AIM-120C (АРГСН)", "GBU-32 JDAM", "Mk-82"], "ammo": [4, 6, 4, 6]},
		{"id": "fa18e", "faction": "US", "name": "F/A-18E Super Hornet", "role": "Палубный · High-AoA",
		 "mesh": "res://assets/models/f14.obj", "has_chute": false, "swing_wings": "f14_fixed",
		 "empty_mass": 14550.0, "cobra_tier": 1, "cobra_aoa": 92.0, "max_g": 9.6, "cd0": 0.022, "cl_slope": 4.6,
		 "max_spd": 445.0, "min_spd": 150.0, "kmh": 1915, "turn": 1.48, "roll_rate": 2.90, "hp": 172.0, "stealth": 0.90, "rmul": 1.08,
		 "dmg": 19.0, "flares": 64, "wpns": ["M61A2 Vulcan", "AIM-9X (ИК)", "AIM-120C (АРГСН)", "GBU-32 JDAM", "Mk-82"], "ammo": [4, 6, 6, 8]},
		{"id": "f16c", "faction": "US", "name": "F-16C Viper", "role": "Лёгкий виражный истреб.",
		 "mesh": "res://assets/models/f16.obj", "has_chute": false,
		 "empty_mass": 8570.0, "cobra_tier": 1, "cobra_aoa": 86.0, "max_g": 10.2, "cd0": 0.019, "cl_slope": 4.6,
		 "max_spd": 466.0, "min_spd": 156.0, "kmh": 2170, "turn": 1.56, "roll_rate": 3.45, "hp": 144.0, "stealth": 0.92, "rmul": 1.06,
		 "dmg": 19.0, "flares": 60, "wpns": ["M61A1 Vulcan", "AIM-9X (ИК)", "AIM-120C (АРГСН)", "GBU-38 JDAM", "Mk-82"], "ammo": [4, 4, 4, 6]},
		{"id": "f14d", "faction": "US", "name": "F-14D Tomcat", "role": "Изм. крыло · BVR Phoenix",
		 "mesh": "res://assets/models/f14.obj", "has_chute": false, "swing_wings": "f14", "long_range_msl": true,
		 "empty_mass": 19800.0, "cobra_tier": 1, "cobra_aoa": 80.0, "max_g": 9.0, "cd0": 0.020, "cl_slope": 4.3,
		 "max_spd": 520.0, "min_spd": 160.0, "kmh": 2485, "turn": 1.42, "roll_rate": 2.65, "hp": 184.0, "stealth": 1.06, "rmul": 1.40,
		 "dmg": 19.0, "flares": 64, "wpns": ["M61A1 Vulcan", "AIM-9M (ИК)", "AIM-54C (АРГСН)", "GBU-31 JDAM", "Mk-82"], "ammo": [4, 6, 4, 6]},
		{"id": "a10c", "faction": "US", "name": "A-10C Thunderbolt II", "role": "Тяжёлый штурмовик GAU-8",
		 "mesh": "res://assets/models/a10.obj", "has_chute": false, "is_bomber": true,
		 "empty_mass": 11300.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 7.4, "cd0": 0.031, "cl_slope": 4.7,
		 "max_spd": 345.0, "min_spd": 132.0, "kmh": 830, "turn": 1.36, "roll_rate": 2.25, "hp": 288.0, "stealth": 1.04, "rmul": 0.85,
		 "dmg": 31.0, "flares": 112, "wpns": ["GAU-8 Avenger", "AIM-9M (ИК)", "AIM-120B (АРГСН)", "GBU-38 JDAM", "Mk-82"], "ammo": [4, 2, 10, 10]},
		{"id": "f117", "faction": "US", "name": "F-117A Nighthawk", "role": "Ночной стелс-бомб.",
		 "mesh": "res://assets/models/f117.obj", "has_chute": true, "is_bomber": true, "internal_bay": true,
		 "empty_mass": 13380.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 6.5, "cd0": 0.025, "cl_slope": 3.7,
		 "max_spd": 395.0, "min_spd": 158.0, "kmh": 1100, "turn": 1.15, "roll_rate": 2.10, "hp": 188.0, "stealth": 0.46, "rmul": 0.90,
		 "dmg": 17.0, "flares": 48, "wpns": ["Пушка 20мм", "AIM-9M (ИК)", "AIM-120C (АРГСН)", "GBU-27 Paveway", "Mk-82"], "ammo": [2, 2, 10, 8]},
		{"id": "b1b", "faction": "US", "name": "B-1B Lancer", "role": "Страт. бомб. · Изм. крыло",
		 "mesh": "res://assets/models/b1b.obj", "has_chute": false, "is_bomber": true, "internal_bay": true, "swing_wings": "bomber",
		 "empty_mass": 58000.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 5.0, "cd0": 0.022, "cl_slope": 3.9,
		 "max_spd": 462.0, "min_spd": 178.0, "kmh": 1440, "turn": 0.94, "roll_rate": 1.55, "hp": 340.0, "stealth": 0.86, "rmul": 1.10,
		 "dmg": 19.0, "flares": 112, "wpns": ["Оборона 20мм", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-31 JDAM", "Mk-82"], "ammo": [2, 4, 12, 14]},
		{"id": "sr71", "faction": "US", "name": "SR-71 Blackbird", "role": "Сверхзвуковой Мах 3.2",
		 "mesh": "res://assets/models/sr71.obj", "has_chute": true, "internal_bay": true,
		 "empty_mass": 30600.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 5.5, "cd0": 0.014, "cl_slope": 3.5,
		 "max_spd": 595.0, "min_spd": 215.0, "kmh": 3540, "turn": 0.98, "roll_rate": 1.95, "hp": 172.0, "stealth": 0.64, "rmul": 1.35,
		 "dmg": 17.0, "flares": 48, "wpns": ["M61A1 Vulcan", "AIM-9X (ИК)", "AIM-120D (АРГСН)", "GBU-32 JDAM", "Mk-82"], "ammo": [2, 4, 4, 4]},
		{"id": "sr72", "faction": "US", "name": "SR-72 Darkstar [ФАН]", "role": "Мах 5.0 · Стелс · Без ЛТЦ",
		 "mesh": "res://assets/models/sr71.obj", "has_chute": true, "no_flares": true, "is_bomber": true, "is_hypersonic": true, "internal_bay": true, "long_range_msl": true,
		 "empty_mass": 28000.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 6.2, "cd0": 0.012, "cl_slope": 3.6,
		 "max_spd": 685.0, "min_spd": 210.0, "kmh": 6150, "turn": 1.05, "roll_rate": 2.15, "hp": 148.0, "stealth": 0.34, "rmul": 1.38,
		 "dmg": 23.0, "flares": 0, "wpns": ["Гиперпушка 30мм", "AIM-9X Mk3", "AIM-260 JATM", "GBU-57 ГиперКАБ", "ФАБ-500"], "ammo": [4, 6, 4, 6]},
		{"id": "f4e", "faction": "US", "name": "F-4E Phantom II", "role": "Легендарный перехватчик",
		 "mesh": "res://assets/models/f15.obj", "has_chute": true,
		 "empty_mass": 13750.0, "cobra_tier": 0, "cobra_aoa": 0.0, "max_g": 8.4, "cd0": 0.023, "cl_slope": 4.0,
		 "max_spd": 475.0, "min_spd": 176.0, "kmh": 2370, "turn": 1.24, "roll_rate": 2.55, "hp": 180.0, "stealth": 1.08, "rmul": 1.05,
		 "dmg": 19.0, "flares": 48, "wpns": ["M61A1 Vulcan", "AIM-9J (ИК)", "AIM-7E (АРГСН)", "GBU-12", "Mk-82"], "ammo": [4, 4, 6, 8]}
	]
}


static func find_spec(fac: String, ac_id: String) -> Dictionary:
	var list: Array = DATA.get(fac, DATA["RU"])
	for sp in list:
		if String(sp["id"]) == ac_id:
			return sp
	return list[0]


static func effective_rcs(j: Jet) -> float:
	var base_rcs: float = float(j.spec["stealth"])
	var ab_spike: float = (0.07 if bool(j.spec.get("is_hypersonic", false)) else 0.14) if j.afterburner else 0.0
	# External carried ordnance slightly increases radar signature on non-stealth jets!
	var ext_spike := 0.0
	if not bool(j.spec.get("internal_bay", false)):
		ext_spike = minf(0.12, j.payload_mass_kg * 0.000018)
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
	var wing_sweep_mode: int = 0 # 0=AUTO, 1=SWEPT, 2=OPEN
	var wing_sweep_anim: float = 0.0

	# Sonic boom state
	var was_supersonic: bool = false
	var was_hypersonic: bool = false
	var boom_cd: float = 0.0

	# Per-station ordnance hardpoints:
	# {slot: "ir"|"arh"|"kab"|"fab", side: -1|+1, arm_x: float, local_pos: Vector3, node: MeshInstance3D, count: int, max_count: int}
	var stations: Array = []
	var salvo_mode: int = 0 # 0=AUTO (L then R), 1=LEFT FIRST, 2=RIGHT FIRST
	var next_side_toggle: int = -1 # alternates -1, +1 so EVERY odd launch gives realistic asymmetry!

	# Computed dynamic payload aerodynamics
	var payload_mass_kg: float = 0.0
	var empty_mass_kg: float = 16000.0
	var mass_ratio: float = 1.0
	var payload_drag: float = 0.0
	var inertia_roll_mul: float = 1.0
	var inertia_pitch_mul: float = 1.0
	var asym_roll_torque: float = 0.0   # rad/s^2 steady roll tendency (+ = roll right, - = roll left)
	var asym_yaw_torque: float = 0.0    # rad/s^2 steady yaw tendency from uneven drag
	var cg_offset_norm: float = 0.0     # -1.0 (heavy left) .. +1.0 (heavy right) for HUD bar
	var roll_trim: float = 0.0          # auto-trim counter-roll

	# True 6-DOF Quaternion/Basis Flight State (ZERO gimbal lock!)
	var pos: Vector3 = Vector3.ZERO
	var prev_pos: Vector3 = Vector3.ZERO
	var rot: Basis = Basis.IDENTITY
	var vel: Vector3 = Vector3(0.0, 0.0, -250.0)
	var ang_vel: Vector3 = Vector3.ZERO # local-frame (pitch_rate, yaw_rate, roll_rate) in rad/s
	var speed: float = 260.0
	var aoa_rad: float = 0.0            # positive = nose above velocity vector
	var sideslip_rad: float = 0.0
	var stall_factor: float = 0.0       # 0..1 buffet/stall warning
	var g_load: float = 1.0
	var g_blackout: float = 0.0         # -1 (redout) .. +1 (blackout)

	# Smoothed control inputs
	var in_pitch: float = 0.0
	var in_roll: float = 0.0
	var in_yaw: float = 0.0
	var mouse_smooth: Vector2 = Vector2.ZERO
	var mouse_aim_world: Vector3 = Vector3(0.0, 0.0, -1.0)

	# Legacy scalar Euler readout (for bot steering, HUD, net sync)
	var yaw: float = 0.0
	var pitch: float = 0.0
	var bank: float = 0.0

	# Manual Supermaneuverability / Pugachev's Cobra Mode (toggled via [Z] — ZERO autopilot!)
	var maneuver_mode: bool = false     # false = FBW AoA limiter ON, true = AoA limiter OFF (manual 90-112 deg Cobra!)
	var cobra_phase: int = 0            # derived telemetry: 0=normal, 1=pulling >48 deg, 2=deep Cobra >72 deg
	var cobra_timer: float = 0.0
	var cobra_cd: float = 0.0
	var cobra_entry_vel_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	var cobra_entry_right: Vector3 = Vector3.RIGHT
	var cobra_entry_up: Vector3 = Vector3.UP
	var cobra_target_aoa: float = 1.82
	var cobra_cur_angle: float = 0.0
	var cobra_entry_speed: float = 0.0
	var cobra_stall_risk: bool = false
	var manual_cobra_peak_aoa: float = 0.0

	# Propulsion & Systems
	var throttle: float = 0.72          # 0.0 .. 1.0 dry, 1.0 .. 1.18 afterburner
	var ab_toggled: bool = false
	var afterburner: bool = false
	var airbrake: bool = false
	var airbrake_anim: float = 0.0
	var fuel: float = 100.0
	var hp: float = 160.0
	var max_hp: float = 160.0

	# Subsystem Damage (1.0 = healthy, 0.0 = destroyed/critical)
	var sub_engine: float = 1.0         # degrades thrust & triggers dark engine smoke
	var sub_wing_l: float = 1.0         # degrades lift & induces roll pull left
	var sub_wing_r: float = 1.0         # degrades lift & induces roll pull right
	var sub_controls: float = 1.0       # degrades pitch/roll/yaw authority & Cobra
	var fuel_leak: float = 0.0          # extra % fuel burned per second
	var damage_flash: float = 0.0       # HUD hit flash timer

	# Lifecycle & Airfield state
	var state: String = "flying"        # flying | landing | servicing | runway | dying | dead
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
		var ms: float = maxf(1.0, float(spec.get("max_spd", 460.0)))
		return (speed / ms) * float(spec.get("kmh", 2200.0))

	func mach() -> float:
		return kmh() / 1225.0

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
		var moment_mass := 0.0  # sum(mass * arm_x): + right heavy, - left heavy
		var moment_drag := 0.0  # sum(drag * arm_x): + right drag, - left drag
		var roll_inertia_add := 0.0

		for st in stations:
			var cnt: int = int(st["count"])
			if cnt <= 0:
				continue
			var key: String = String(st["slot"])
			var ospec: Dictionary = ORDNANCE_SPECS.get(key, ORDNANCE_SPECS["ir"])
			var m_each: float = float(ospec["mass_kg"])
			var d_each: float = float(ospec["drag"]) * (0.08 if is_internal else 1.0)
			var ax: float = float(st["arm_x"]) # negative = left wing, positive = right wing
			var stack_m := m_each * float(cnt)
			var stack_d := d_each * float(cnt)
			tot_mass += stack_m
			tot_drag += stack_d
			# Internal-bay stealth jets have tiny lever arm (~1.1m) vs external wing pylons (3..11m)
			var eff_arm := ax * (0.28 if is_internal else 1.0)
			moment_mass += stack_m * eff_arm
			moment_drag += stack_d * eff_arm
			roll_inertia_add += stack_m * (eff_arm * eff_arm)

		payload_mass_kg = tot_mass
		# Strong, palpable weight impact (noticeable difference between full strike load & clean fighter!)
		mass_ratio = 1.0 + (tot_mass / empty_mass_kg) * 1.35
		payload_drag = tot_drag * 0.42
		var ref_i := empty_mass_kg * (half_span * 0.36) * (half_span * 0.36)
		inertia_roll_mul = clampf(1.0 + (roll_inertia_add / maxf(1000.0, ref_i)) * 1.45, 1.0, 2.35)
		inertia_pitch_mul = clampf(1.0 + (tot_mass / empty_mass_kg) * 0.85, 1.0, 1.85)

		# Strong asymmetric roll & yaw forces when one wing is heavier than the other!
		# Positive arm_x (+X = right wing) causes RIGHT wing down -> negative Z roll in Godot (-Z forward, +X right, +Y up)
		# We store + = pulls RIGHT wing down (converted cleanly in FlightPhysics!)
		var norm_m := moment_mass / (empty_mass_kg * half_span * 0.14)
		cg_offset_norm = clampf(norm_m * 2.4, -1.0, 1.0)
		asym_roll_torque = clampf(norm_m * 1.18, -0.82, 0.82)
		asym_yaw_torque = clampf((moment_drag / maxf(1.0, half_span * 0.5)) * 0.46, -0.32, 0.32)

	func sync_station_visuals() -> void:
		for st in stations:
			var wn = st.get("node", null)
			if wn != null and is_instance_valid(wn):
				wn.visible = int(st["count"]) > 0
			var wn2 = st.get("node_rack2", null)
			if wn2 != null and is_instance_valid(wn2):
				wn2.visible = int(st["count"]) > 1

	func reset_subsystems() -> void:
		sub_engine = 1.0
		sub_wing_l = 1.0
		sub_wing_r = 1.0
		sub_controls = 1.0
		fuel_leak = 0.0
		damage_flash = 0.0
		update_damage_shader()

	func overall_damage() -> float:
		return clampf(1.0 - (hp / maxf(1.0, max_hp)), 0.0, 1.0)

	func update_damage_shader() -> void:
		var dl := overall_damage()
		if model_node != null and is_instance_valid(model_node):
			model_node.set_instance_shader_parameter("damage_level", dl)
		if wing_l_mesh != null and is_instance_valid(wing_l_mesh):
			wing_l_mesh.set_instance_shader_parameter("damage_level", maxf(dl * 0.7, 1.0 - sub_wing_l))
		if wing_r_mesh != null and is_instance_valid(wing_r_mesh):
			wing_r_mesh.set_instance_shader_parameter("damage_level", maxf(dl * 0.7, 1.0 - sub_wing_r))
