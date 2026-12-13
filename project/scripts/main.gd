extends Node3D

# ============================================================================
# SKY STRIKE 3D — AAA REMAKE (Godot 4.3 Forward+ Vulkan)
# Modular Architecture:
#   SettingsManager  — Persistent user://settings.cfg, full key rebinding, 5 audio buses
#   AircraftSpecs    — 25 aircraft (12 RU + 13 US), ordnance physics, Jet 6-DOF state
#   AircraftBuilder  — Smooth normal/UV meshes, NACA control surfaces, TVC nozzles, cockpit
#   WorldBuilder     — 38x38 km multi-biome terrain, canyon passes, LOS, forests, airfields
#   VfxPool          — Zero-allocation pools (tracers, smoke, flak, explosions, craters)
#   FlightPhysics    — Fixed 60Hz 6-DOF aerodynamics, asymmetric ordnance
#   HudCanvas        — Vector HUD (horizon, FPM, AoA, subsystem/pylon diagram, RWR)
#   UiBuilder        — Persistent HUD panels + 7-tab Settings & Keybinding Menu
# ============================================================================

const CAM_MODE_NAMES := [
	"3-е лицо (Chase)",
	"Кабина (Cockpit)",
	"С носа (Чистый ИЛС)",
	"Орбита (360°)",
	"Фокус на цели (Padlock)",
]

# Core managers
const FrustumStreamerScript = preload("res://scripts/frustum_streamer.gd")
const MissionManagerScript = preload("res://scripts/mission_manager.gd")
const NavalManagerScript = preload("res://scripts/naval_manager.gd")
const ProfileManagerScript = preload("res://scripts/profile_manager.gd")
const UrbanCombatScript = preload("res://scripts/urban_combat.gd")

const SANDBOX_SPAWNS := [
	["ВПП (Аэродром)",        "runway"],
	["Главный мегаполис",     "metro"],
	["Южный порт (Залив)",    "port_s"],
	["Северный порт (Лиман)", "port_n"],
	["Нефтезавод (НПЗ)",      "refinery"],
	["Старый город",          "historic"],
	["Случайный город",       "random"],
]
var active_map_seed: int = 0
var _boot_world_fresh: bool = false
var _boot_world_sandbox: bool = false
var _boot_world_preset: String = ""
var _boot_world_faction: String = ""
const CockpitBuilderScript = preload("res://scripts/cockpit_builder.gd")
var settings: SettingsManager
var builder: AircraftBuilder
var vfx: VfxPool
var ui_builder: UiBuilder
var frustum_streamer = FrustumStreamerScript.new()
var profile_mgr = null
var urban_combat = UrbanCombatScript.new()

# Cached resources
var hdris: Dictionary = {}
var tex_cache: Dictionary = {}
var mesh_cache: Dictionary = {}
var mesh_rigs: Dictionary = {}
var ground_rig: Dictionary = {}
var livery_shader: Shader
var ab_shader: Shader
var sfx_streams: Dictionary = {}
var sfx_players: Array = []
var sfx_idx: int = 0
var eng_player: AudioStreamPlayer
var ab_player: AudioStreamPlayer
var wheel_player: AudioStreamPlayer
var msl_flame_mesh: Mesh
var msl_flame_mat: StandardMaterial3D

# Scene nodes
var world_root: Node3D
var hangar_root: Node3D
var hangar_preview_holder: Node3D
var hangar_ring_mat: StandardMaterial3D
var hangar_pad_mat: Material
var hangar_refl_probe: ReflectionProbe
var hangar_cam_angle: float = 1.48
var hangar_cam_pitch: float = 0.14
var hangar_cam_dist: float = 30.5
var hangar_dragging: bool = false
var hangar_fps_timer: float = 0.0
var intro_active: bool = false
var intro_elapsed: float = 0.0
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var lightning_light: OmniLight3D
var cam: Camera3D

var terrain_mat: ShaderMaterial
var ocean_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var runway_mat: Material
var concrete_mat: Material
var struct_mats: Array = []
var foliage_mats: Array = []
var rain_node: MultiMeshInstance3D
var rain_overlay_rect: ColorRect
var rain_overlay_mat: ShaderMaterial
var rain_fall_y: float = 0.0
var hangar_lightning_cd: float = 4.5
var eject_state: Dictionary = {}
var radar_dishes: Array = []
var cloud_centers: Array = []
var cloud_nodes: Array = []
var ils_gates_node: Node3D
var ccip_marker_node: Node3D
var traffic_mm: MultiMesh = null
var traffic_mms: Array = []
var traffic_list: Array = []
var flare_positions: Array = []
var flare_smoke_cd: float = 0.0
var dust_wash_cd: float = 0.0
var ambient_dust_cd: float = 0.0
var ai_chutes: Array = []
var severed_parts: Array = []
var dmg_fire_outer_mat: Material = null
var dmg_fire_core_mat: Material = null
var dmg_spar_mat: StandardMaterial3D = null
var dmg_ember_mat: StandardMaterial3D = null

# Selection & Mode State
var selected_faction: String = "RU"
var selected_ac_id: String = "su35"
var selected_sam_id: String = "s400"
var selected_tank_id: String = "t90m"
var selected_inf_id: String = "ru_rifle"
var game_role: String = "pilot"   # pilot | sam | tank | infantry
var cam_mode: int = 0             # 0=Chase, 1=Cockpit, 2=Nose, 3=Orbit, 4=Target
var orbit_angle_x: float = 0.35
var orbit_angle_y: float = 0.22
var cp_look_yaw: float = 0.0
var cp_look_pitch: float = 0.0
var cp_g_dip: float = 0.0

# Playable SAM/AAA Operator Mode (16 real-world 1:1 systems, unlimited 84x84 km movement!)
var sam_active: bool = false
var player_sam = null
var sam_spec: Dictionary = {}
var sam_yaw: float = 0.0
var sam_hull_yaw: float = 0.0
var sam_pitch: float = 0.26
var sam_zoom: bool = false
var sam_zoom_tier: int = 0        # 0=1x(66deg), 1=3x(26deg), 2=6x(12deg), 3=12x(5deg)
var sam_radar_on: bool = true
var sam_wpn: int = 0              # 0=1:1 Real SAM Missile, 2=Real Autocannon (ONLY if has_gun!)
var sam_ammo: Dictionary = {"long": 4, "short": 8}
var sam_reload_t: float = 0.0
var sam_fire_cd: float = 0.0
var sam_gun_cd: float = 0.0
var sam_dust_cd: float = 0.0
var sam_radar_sweep: float = 0.0

# Online 1v1 Duel or 6v6 (ENet UDP + Auto UPnP + LAN/Radmin Discovery + RTT Ping + Chat)
const NET_DISC_PORT := 24566
var net_mode: String = "solo"     # solo | host | client
var net_peer: ENetMultiplayerPeer = null
var net_friend_id: int = 0
var net_friend_ac_id: String = "f22"
var net_host_ac_id: String = "su35"
var net_host_name: String = "HOST"
var net_friend_name: String = "ОЖИДАНИЕ..."
var net_host_ready: bool = false
var net_client_ready: bool = false
var net_ping_ms: int = -1
var net_ping_timer: float = 0.0
var net_udp_tx: PacketPeerUDP = null
var net_udp_rx: PacketPeerUDP = null
var net_disc_timer: float = 0.0
var net_discovered: Dictionary = {}
var net_disc_sig: String = ""
var net_chat_lines: Array[String] = []
var net_duel_only: bool = false
var net_ext_ip: String = ""
var net_upnp_thread: Thread = null
var net_sync_timer: float = 0.0
var remote_player_jet: AircraftSpecs.Jet = null

# Active Match State
var running: bool = false
var paused: bool = true
var match_over: bool = false
var score: Dictionary = {"RU": 0, "US": 0}
var ground_kills: Dictionary = {"RU": 0, "US": 0}
var radar_alive: Dictionary = {"RU": true, "US": true}
var rwy_alive: Dictionary = {"RU": true, "US": true}

var jets: Array = []
var ground_targets: Array = []
var player_jet: AircraftSpecs.Jet = null
var missiles: Array = []
var bombs: Array = []

var locked_target: AircraftSpecs.Jet = null
var manual_target_uid: String = ""
var lock_progress: float = 0.0
var was_locked: bool = false
var locked_ground_target = null
var ground_lock_prog: float = 0.0
var fcs_dlz_rmax: float = 0.0
var fcs_dlz_rne: float = 0.0
var fcs_dlz_rmin: float = 0.0
var fcs_dlz_dist: float = 0.0
var fcs_dlz_vc: float = 0.0
var fcs_in_range: bool = false
var fcs_in_nez: bool = false
var fcs_ground_tti: float = 0.0
var fcs_ground_in_range: bool = false
var ccip_impact_pos: Vector3 = Vector3.ZERO
var ccip_valid: bool = false
var banner_text: String = ""
var banner_timer: float = 0.0
var banner_color: Color = Color(1.0, 0.88, 0.28)
var sub_warn_cd: float = 0.0

var ai_tick: float = 0.0
var storm_timer: float = 4.0
var match_time: float = 0.0
var shake_mag: float = 0.0
var rwr_beep_cd: float = 0.0
var lock_beep_cd: float = 0.0
var hud_text_timer: float = 0.0
var cam_pos_smooth: Vector3 = Vector3.ZERO
var cam_look_smooth: Vector3 = Vector3.ZERO
var cam_fwd_smooth: Vector3 = Vector3(0.0, 0.0, -1.0)
var cam_up_smooth: Vector3 = Vector3.UP
var cam_dist_smooth: float = 34.0
var cam_h_smooth: float = 7.6
var _is_loading: bool = false
var world_built_detail: int = -1

# UI Node Refs (populated once by UiBuilder)
var ui_layer: CanvasLayer
var menu_panel: Control
var hud_overlay: HudCanvas
var hud_root: Control
var lbl_score: Label
var hud_alert_panel: PanelContainer
var hud_alert_sb: StyleBoxFlat
var lbl_alert: Label
var hud_banner_panel: PanelContainer
var lbl_banner: Label
var lbl_jet_hp: Label
var bar_hp: ProgressBar
var bar_hp_fill: StyleBoxFlat
var lbl_speed_alt: Label
var lbl_throttle: Label
var bar_throttle: ProgressBar
var bar_throttle_fill: StyleBoxFlat
var lbl_fuel_g: Label
var lbl_payload: Label
var lbl_gear_apu: Label
var lbl_stealth: Label
var lbl_hud_hints: Label
var wpn_slot_sbs: Array = []
var wpn_slot_titles: Array = []
var wpn_slot_subs: Array = []
var menu_card_buttons: Array = []
var btn_role_pilot: Button
var btn_role_sam: Button
var btn_role_tank: Button
var btn_role_inf: Button
var btn_fac_ru: Button
var btn_fac_us: Button
var lbl_menu_status: Label
var btn_resume: Button
var btn_quick_restart: Button
var btn_start_main: Button
var btn_start_sandbox: Button
var btn_sandbox_spawn: Button
var btn_reroll_mission: Button
var lbl_mission_preview: Label
var mission_mgr: MissionManagerScript
var naval_mgr: NavalManagerScript
var sandbox_mode: bool = false
var sandbox_spawn_idx: int = 0
var _sandbox_city_idx: int = 0
var _mission_poll_t: float = 0.0
var active_menu_tab: String = "hangar"
var menu_tab_pages: Dictionary = {}
var menu_tab_btns: Dictionary = {}
var lbl_spec_name: Label
var lbl_spec_role: Label
var bar_spec_spd: ProgressBar
var bar_spec_trn: ProgressBar
var bar_spec_stl: ProgressBar
var bar_spec_hp: ProgressBar
var lbl_spec_wpns: Label
var lbl_hero_kicker: Label
var lbl_hero_name: Label
var lbl_hero_role: Label
var lbl_hero_chips: Label
var net_callsign_input: LineEdit
var net_ip_input: LineEdit
var net_port_input: LineEdit
var lbl_net_ip_info: Label
var lbl_net_status: Label
var lbl_net_slot_host: Label
var lbl_net_slot_client: Label
var lbl_net_badge_host: Label
var lbl_net_badge_client: Label
var lbl_net_ping: Label
var btn_net_copy_ip: Button
var btn_net_paste_ip: Button
var btn_net_mode_toggle: Button
var btn_net_score_limit: Button
var btn_net_ready: Button
var btn_net_host: Button
var btn_net_join: Button
var btn_net_start: Button
var btn_net_leave: Button
var net_lan_list: VBoxContainer
var lbl_net_chat: Label
var net_chat_scroll: ScrollContainer
var net_chat_input: LineEdit
var btn_net_chat_send: Button
var gameover_panel: PanelContainer
var eject_overlay: PanelContainer = null
var lbl_eject_status: Label = null
var btn_eject_ally: Button = null
var eject_auto_bar: ProgressBar = null
var lbl_go_title: Label
var lbl_go_sub: Label


func _ready() -> void:
	settings = SettingsManager.new()
	settings.load_settings()
	net_host_name = settings.callsign
	selected_faction = settings.last_faction
	selected_ac_id = String(AircraftSpecs.find_spec(selected_faction, settings.last_aircraft)["id"])
	selected_sam_id = "s400" if selected_faction == "RU" else "patriot"
	sam_spec = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
	game_role = settings.last_role

	_preload_assets()

	builder = AircraftBuilder.new()
	builder.setup(livery_shader, ab_shader, mesh_cache, mesh_rigs, tex_cache)
	builder.ua_livery_overrides = settings.ua_liveries
	profile_mgr = ProfileManagerScript.new()
	_sync_profile_to_settings()
	mission_mgr = MissionManagerScript.new()
	naval_mgr = NavalManagerScript.new()
	active_map_seed = randi_range(10000, 999999)
	WorldBuilder.generate_random_layout(active_map_seed)
	mission_mgr.roll_preview(selected_faction, 0, game_role)

	vfx = VfxPool.new()
	vfx.init_shared_assets()

	_setup_audio_pool()
	_setup_scene_roots()
	_setup_multiplayer_signals()

	ui_builder = UiBuilder.new()
	ui_builder.build_all(self)
	if rain_overlay_mat != null:
		rain_overlay_mat.set_shader_parameter("fbm_tex", WorldBuilder.get_shared_fbm_tex(tex_cache))

	_rebuild_world()
	_boot_world_fresh = true
	_boot_world_sandbox = sandbox_mode
	_boot_world_preset = settings.quality_preset
	_boot_world_faction = selected_faction
	_build_hangar_stage()
	_rebuild_hangar_preview()
	apply_all_graphics(false)
	_update_net_ui("ОФФЛАЙН  //  СОЛО 6 × 6  ·  6-DOF  ·  ПВО")
	_append_net_chat("СИСТЕМА", "Брифинг-комната готова. LAN / Radmin автопоиск: UDP %d." % NET_DISC_PORT)
	_refresh_menu_cards()
	_refresh_hud_hints()
	ui_builder.show_brand_splash(self)


func _preload_assets() -> void:
	livery_shader = load("res://shaders/aircraft_livery.gdshader")
	ab_shader = load("res://shaders/afterburner.gdshader")
	hdris["clear"] = load("res://assets/hdri/clear_4k.hdr")
	# Locked sunny desert weather — reuse clear_4k.hdr to save ~260 MB GPU VRAM!
	hdris["sunset"] = hdris["clear"]
	hdris["storm"] = hdris["clear"]

	for k in [
		"terrain_diff_4k", "terrain_nor_4k", "terrain_rough_4k",
		"asphalt_diff_4k", "asphalt_nor_4k", "asphalt_rough_4k",
		"metal_diff_4k", "metal_nor_4k", "metal_rough_4k"
	]:
		tex_cache[k] = load("res://assets/textures/%s.jpg" % k)
	for ak in [
		"aircraft_panel_albedo", "aircraft_panel_normal", "aircraft_panel_roughness",
		"titanium_heat_albedo", "titanium_heat_normal", "radome_composite_normal"
	]:
		tex_cache[ak] = load("res://assets/textures/aircraft/%s.png" % ak)
	for vk in [
		"tree_pine_bough_4k", "tree_broadleaf_4k", "tree_bark_diff", "tree_bark_nor", "road_wear_4k"
	]:
		tex_cache[vk] = load("res://assets/textures/v2/%s.png" % vk)
	for gk in [
		"armor_detail_albedo", "armor_detail_normal", "armor_rough_wear",
		"tracks_albedo", "tracks_normal"
	]:
		tex_cache[gk] = load("res://assets/textures/ground/%s.png" % gk)
	tex_cache["brand_icon"] = load("res://assets/branding/icon.png")
	tex_cache["brand_splash"] = load("res://assets/branding/splash_sky_strike.jpg")

	for s_name in [
		"cannon", "gsh30", "vulcan", "gau8", "flak_35mm",
		"missile", "missile_eject", "missile_ignite", "sam_cold_launch", "sam_radar_lock",
		"flare", "explosion", "impact_boom", "eject", "chute", "thunder",
		"gear", "apu", "rwr", "lock_tone", "engine_loop", "afterburner_loop",
		"wheel_roll", "belly_scrape", "sonic_boom"
	]:
		var spath := "res://assets/audio/%s.wav" % s_name
		if ResourceLoader.exists(spath):
			sfx_streams[s_name] = load(spath)
	if not sfx_streams.has("gsh30"): sfx_streams["gsh30"] = sfx_streams.get("cannon")
	if not sfx_streams.has("vulcan"): sfx_streams["vulcan"] = sfx_streams.get("cannon")
	if not sfx_streams.has("gau8"): sfx_streams["gau8"] = sfx_streams.get("cannon")
	if not sfx_streams.has("flak_35mm"): sfx_streams["flak_35mm"] = sfx_streams.get("cannon")
	if not sfx_streams.has("missile_eject"): sfx_streams["missile_eject"] = sfx_streams.get("gear")
	if not sfx_streams.has("missile_ignite"): sfx_streams["missile_ignite"] = sfx_streams.get("missile")
	if not sfx_streams.has("sam_cold_launch"): sfx_streams["sam_cold_launch"] = sfx_streams.get("eject")
	if not sfx_streams.has("sam_radar_lock"): sfx_streams["sam_radar_lock"] = sfx_streams.get("lock_tone")
	if not sfx_streams.has("impact_boom"): sfx_streams["impact_boom"] = sfx_streams.get("explosion")
	if not sfx_streams.has("eject"): sfx_streams["eject"] = sfx_streams.get("explosion")
	if not sfx_streams.has("chute"): sfx_streams["chute"] = sfx_streams.get("gear")

	# Accurate WAV loop_end considering bit-depth & stereo channels!
	for loop_key in ["engine_loop", "afterburner_loop", "wheel_roll"]:
		var st = sfx_streams.get(loop_key, null)
		if st is AudioStreamWAV:
			var wav: AudioStreamWAV = st
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bps := 1 if wav.format == AudioStreamWAV.FORMAT_8_BITS else 2
			var ch := 2 if wav.stereo else 1
			wav.loop_end = maxi(1, int(wav.data.size() / (bps * ch)))

	# Preload EVERY mesh (including B-1B swing wings & split AA/SAM turrets — zero mid-fight stalls!)
	var preload_paths := [
		"res://assets/models/msl_ir.obj", "res://assets/models/msl_arh.obj",
		"res://assets/models/bomb_kab.obj", "res://assets/models/bomb_fab.obj",
		"res://assets/models/pylon.obj",
		"res://assets/models/f14_wing_l.obj", "res://assets/models/f14_wing_r.obj",
		"res://assets/models/ground_tank.obj",
		"res://assets/models/aa_hull.obj", "res://assets/models/aa_turret.obj",
		"res://assets/models/aa_guns.obj", "res://assets/models/aa_radar.obj",
		"res://assets/models/sam_hull.obj", "res://assets/models/sam_turret.obj",
		"res://assets/models/sam_launcher.obj",
	]
	for p in preload_paths:
		if not mesh_cache.has(p):
			mesh_cache[p] = load(p)
	for fac in ["RU", "US"]:
		for sp in AircraftSpecs.DATA[fac]:
			var mp := String(sp["mesh"])
			if not mesh_cache.has(mp):
				mesh_cache[mp] = load(mp)

	mesh_rigs = _load_json_dict("res://assets/models/mesh_rig.json")
	ground_rig = _load_json_dict("res://assets/models/ground_rig.json")

	var f_cyl := CylinderMesh.new()
	f_cyl.top_radius = 0.04; f_cyl.bottom_radius = 0.44; f_cyl.height = 3.8; f_cyl.radial_segments = 10
	msl_flame_mesh = f_cyl
	msl_flame_mat = StandardMaterial3D.new()
	msl_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	msl_flame_mat.albedo_color = Color(1.0, 0.90, 0.48)
	msl_flame_mat.emission_enabled = true; msl_flame_mat.emission = Color(1.0, 0.60, 0.14); msl_flame_mat.emission_energy_multiplier = 9.5


func _load_json_dict(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	# Strip UTF-8 BOM defensively if ever present
	if txt.begins_with("\ufeff"):
		txt = txt.substr(1)
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


func _setup_audio_pool() -> void:
	settings.setup_audio_buses()
	sfx_players.clear()
	for _i in range(22):
		var ap := AudioStreamPlayer.new()
		ap.bus = SettingsManager.BUS_WEAPONS
		add_child(ap)
		sfx_players.append(ap)

	eng_player = AudioStreamPlayer.new()
	eng_player.bus = SettingsManager.BUS_ENGINE
	eng_player.stream = sfx_streams.get("engine_loop")
	eng_player.volume_db = -50.0
	add_child(eng_player)

	ab_player = AudioStreamPlayer.new()
	ab_player.bus = SettingsManager.BUS_ENGINE
	ab_player.stream = sfx_streams.get("afterburner_loop")
	ab_player.volume_db = -60.0
	add_child(ab_player)

	wheel_player = AudioStreamPlayer.new()
	wheel_player.bus = SettingsManager.BUS_ENGINE
	wheel_player.stream = sfx_streams.get("wheel_roll")
	wheel_player.volume_db = -60.0
	add_child(wheel_player)


func _play_sfx_bus(sname: String, vol_db: float = -6.0, bus_name: String = SettingsManager.BUS_WEAPONS, pitch_var: float = 0.04) -> void:
	var st = sfx_streams.get(sname, null)
	if st == null or sfx_players.is_empty():
		return
	var ap: AudioStreamPlayer = sfx_players[sfx_idx]
	sfx_idx = (sfx_idx + 1) % sfx_players.size()
	ap.bus = bus_name
	ap.stream = st
	ap.volume_db = vol_db
	ap.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var) if pitch_var > 0.0 else 1.0
	ap.play()


func _stop_loop_audio() -> void:
	if eng_player and eng_player.playing: eng_player.stop()
	if ab_player and ab_player.playing: ab_player.stop()
	if wheel_player and wheel_player.playing: wheel_player.stop()


func _show_banner(txt: String, col: Color = Color(1.0, 0.88, 0.30), dur: float = 3.2) -> void:
	banner_text = txt
	banner_color = col
	banner_timer = dur


func _setup_scene_roots() -> void:
	world_root = Node3D.new(); world_root.name = "WorldRoot"; add_child(world_root)
	hangar_root = Node3D.new(); hangar_root.name = "HangarRoot"; add_child(hangar_root)
	world_env = WorldEnvironment.new(); add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.6
	add_child(sun_light)

	lightning_light = OmniLight3D.new()
	lightning_light.light_color = Color(0.84, 0.94, 1.0)
	lightning_light.light_energy = 0.0
	lightning_light.omni_range = 14000.0
	add_child(lightning_light)

	cam = Camera3D.new()
	cam.far = settings.draw_distance
	cam.near = 0.35
	cam.fov = 50.0
	cam.position = Vector3(0.0, 740.0, 1200.0)
	add_child(cam)
	cam.make_current()


func _rebuild_world(seed_override: int = 0) -> void:
	# Free any leftover active dynamic missiles/bombs first so zero orphan nodes exist
	_clear_dynamic_projectiles()
	if seed_override != 0:
		active_map_seed = 10000 + (absi(seed_override) % 989999)
	elif active_map_seed == 0:
		active_map_seed = randi_range(10000, 999999)
	var res := WorldBuilder.build_world(world_root, tex_cache, mesh_cache, ground_rig, settings, selected_faction, sandbox_mode, active_map_seed)
	if naval_mgr == null:
		naval_mgr = NavalManagerScript.new()
	naval_mgr.spawn_fleet(world_root, res["ground_targets"], sandbox_mode, active_map_seed)
	_sync_hangar_airbase_pos()
	terrain_mat = res["terrain_mat"]
	ocean_mat = res["ocean_mat"]
	cloud_mat = res["cloud_mat"]
	runway_mat = res["runway_mat"]
	concrete_mat = res["concrete_mat"]
	struct_mats = res.get("struct_mats", [])
	foliage_mats = res.get("foliage_mats", [])
	rain_node = res.get("rain_node", null)
	radar_dishes = res["radar_dishes"]
	cloud_centers = res["cloud_centers"]
	cloud_nodes = res["cloud_nodes"]
	ground_targets = res["ground_targets"]
	ils_gates_node = res["ils_gates"]
	ccip_marker_node = res["ccip_marker"]
	traffic_mm = res.get("traffic_mm", null)
	traffic_mms = res.get("traffic_mms", [])
	traffic_list = res.get("traffic_list", [])
	flare_positions = res.get("flare_positions", [])
	for ac_ch in ai_chutes:
		var rn = ac_ch.get("root", null)
		if rn != null and is_instance_valid(rn): (rn as Node).queue_free()
	ai_chutes.clear()
	for sp_d in severed_parts:
		var sn = sp_d.get("node", null)
		if sn != null and is_instance_valid(sn): (sn as Node).queue_free()
	severed_parts.clear()
	var vfx_lvl := -1 if (settings.quality_preset in ["ulq", "potato"]) else settings.terrain_detail
	vfx.build_pools(world_root, vfx_lvl)
	world_built_detail = settings.terrain_detail
	sky_mat = WorldBuilder.apply_environment(world_env, sun_light, cam, hdris, terrain_mat, ocean_mat, cloud_mat, settings, runway_mat, concrete_mat, hangar_pad_mat, struct_mats, foliage_mats)
	_sync_aircraft_weather_wetness()
	_refresh_hangar_reflection_probe()


func apply_all_graphics(rebuild_terrain: bool = false) -> void:
	settings.apply_display(get_viewport())
	settings.apply_audio()
	if rebuild_terrain and not running:
		_rebuild_world()
		_boot_world_fresh = true
		_boot_world_sandbox = sandbox_mode
		_boot_world_preset = settings.quality_preset
		_boot_world_faction = selected_faction
	else:
		sky_mat = WorldBuilder.apply_environment(world_env, sun_light, cam, hdris, terrain_mat, ocean_mat, cloud_mat, settings, runway_mat, concrete_mat, hangar_pad_mat, struct_mats, foliage_mats)
		_sync_aircraft_weather_wetness()
		_refresh_hangar_reflection_probe()
	if ui_builder != null:
		ui_builder.refresh_display_telemetry(self)


func _sync_aircraft_weather_wetness() -> void:
	if builder == null:
		return
	var is_low := settings.quality_preset in ["ulq", "potato", "low"]
	var wet := 0.0 if is_low else (0.72 if (settings.weather == "storm" and settings.ray_tracing_enabled) else (0.55 if settings.weather == "storm" else 0.0))
	for m in builder.livery_mat_cache.values():
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("weather_wetness", wet)


func _refresh_hangar_reflection_probe() -> void:
	if hangar_refl_probe != null and is_instance_valid(hangar_refl_probe):
		hangar_refl_probe.visible = (not (settings.quality_preset in ["ulq", "potato", "low"])) and (not running or paused)
		if hangar_refl_probe.visible:
			hangar_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE


func _sync_hangar_airbase_pos() -> void:
	if hangar_root == null:
		return
	var bp: Vector3 = WorldBuilder.BASE_RU if selected_faction == "RU" else WorldBuilder.BASE_US
	# Park showcase jet on the REAL grounded military airbase apron (between runway, ATC tower & HAS shelters!)
	hangar_root.position = Vector3(bp.x + 135.0, WorldBuilder.AIRFIELD_ELEV + 2.32, bp.z + 92.0)


func _build_hangar_stage() -> void:
	for ch in hangar_root.get_children():
		hangar_root.remove_child(ch)
		ch.queue_free()
	_sync_hangar_airbase_pos()

	# Serious War Thunder 4K PBR poured-concrete aircraft parking apron (uniform shader, puddles & rain ripples!)
	var pad := MeshInstance3D.new()
	var pbox := BoxMesh.new(); pbox.size = Vector3(58.0, 0.36, 58.0)
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/runway_asphalt.gdshader")
	pmat.set_shader_parameter("albedo_tex", tex_cache["asphalt_diff_4k"])
	pmat.set_shader_parameter("normal_tex", tex_cache["asphalt_nor_4k"])
	pmat.set_shader_parameter("rough_tex", tex_cache["asphalt_rough_4k"])
	pmat.set_shader_parameter("wear_tex", tex_cache["road_wear_4k"])
	pmat.set_shader_parameter("base_tint", Color(0.44, 0.46, 0.48))
	pmat.set_shader_parameter("is_runway", 0.0)
	pmat.set_shader_parameter("is_concrete", 1.0)
	pmat.set_shader_parameter("uv_scale_m", 0.055)
	hangar_pad_mat = pmat
	pad.mesh = pbox; pad.material_override = pmat; pad.position = Vector3(0.0, -0.18, 0.0)
	hangar_root.add_child(pad)

	# Authentic painted yellow military parking box lines & centerline taxi lead-in
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.84, 0.66, 0.18)
	line_mat.roughness = 0.62; line_mat.metallic = 0.0
	hangar_ring_mat = line_mat
	for ldef in [
		[Vector3(0.0, 0.015, -24.5), Vector3(46.0, 0.03, 0.65)],
		[Vector3(0.0, 0.015,  24.5), Vector3(46.0, 0.03, 0.65)],
		[Vector3(-23.0, 0.015, 0.0), Vector3(0.65, 0.03, 49.0)],
		[Vector3( 23.0, 0.015, 0.0), Vector3(0.65, 0.03, 49.0)],
		[Vector3(0.0, 0.015, -6.0),  Vector3(0.42, 0.03, 36.0)],
		[Vector3(0.0, 0.015, -13.5), Vector3(7.5,  0.03, 0.55)],
	]:
		var lm := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = ldef[1]
		lm.mesh = bm; lm.material_override = line_mat; lm.position = ldef[0]
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hangar_root.add_child(lm)

	# Subtle red/amber recessed apron taxiway corner marker lights + 2 military floodlight masts
	var mast_mat := StandardMaterial3D.new()
	mast_mat.albedo_color = Color(0.24, 0.26, 0.28); mast_mat.metallic = 0.65; mast_mat.roughness = 0.48
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.92, 0.76); lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.88, 0.66); lamp_mat.emission_energy_multiplier = 4.2
	var bollard_mat := StandardMaterial3D.new()
	bollard_mat.albedo_color = Color(0.95, 0.68, 0.16); bollard_mat.emission_enabled = true
	bollard_mat.emission = Color(0.95, 0.62, 0.12); bollard_mat.emission_energy_multiplier = 2.6
	for cx in [-24.5, 24.5]:
		for cz in [-24.5, 24.5]:
			var bl := MeshInstance3D.new()
			var bcy := CylinderMesh.new(); bcy.top_radius = 0.22; bcy.bottom_radius = 0.28; bcy.height = 0.65; bcy.radial_segments = 8
			bl.mesh = bcy; bl.material_override = bollard_mat; bl.position = Vector3(cx, 0.32, cz)
			bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hangar_root.add_child(bl)
	for mpos in [Vector3(34.0, 0.0, -30.0), Vector3(-34.0, 0.0, 30.0)]:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.18; pm.bottom_radius = 0.30; pm.height = 14.5; pm.radial_segments = 8
		pole.mesh = pm; pole.material_override = mast_mat; pole.position = mpos + Vector3(0.0, 7.25, 0.0)
		hangar_root.add_child(pole)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new(); hm.size = Vector3(2.4, 0.6, 0.8)
		head.mesh = hm; head.material_override = lamp_mat; head.position = mpos + Vector3(0.0, 14.5, 0.0)
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hangar_root.add_child(head)

	# Local HDR ReflectionProbe capturing the REAL military airbase, tarmac & sky onto the parked jet!
	hangar_refl_probe = ReflectionProbe.new()
	hangar_refl_probe.name = "HangarReflectionProbe"
	hangar_refl_probe.intensity = 1.35
	hangar_refl_probe.max_distance = 180.0
	hangar_refl_probe.box_projection = true
	hangar_refl_probe.position = Vector3(0.0, 6.0, 0.0)
	hangar_refl_probe.size = Vector3(96.0, 56.0, 96.0)
	hangar_refl_probe.enable_shadows = false
	hangar_refl_probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	hangar_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	hangar_root.add_child(hangar_refl_probe)

	# Realistic military apron floodlight 3-point accents (warm tungsten key + cool sky fill + crisp rim)
	for ldef in [
		[Vector3(22.0, 14.5, -19.0), Color(1.0, 0.90, 0.74), 7.4],
		[Vector3(-21.0, 13.5, -12.0), Color(0.76, 0.86, 1.0), 4.6],
		[Vector3(-18.0, 12.0, 21.0), Color(0.95, 0.88, 0.76), 5.2],
	]:
		var ol := OmniLight3D.new()
		ol.position = ldef[0]; ol.light_color = ldef[1]; ol.light_energy = ldef[2]; ol.omni_range = 88.0
		hangar_root.add_child(ol)

	hangar_preview_holder = Node3D.new()
	hangar_preview_holder.rotation_degrees.y = -132.0
	hangar_root.add_child(hangar_preview_holder)


func _rebuild_hangar_preview() -> void:
	if hangar_preview_holder == null:
		return
	_sync_hangar_airbase_pos()
	for ch in hangar_preview_holder.get_children():
		hangar_preview_holder.remove_child(ch)
		ch.queue_free()
	if hangar_ring_mat != null:
		var rc := Color(0.84, 0.66, 0.18)
		hangar_ring_mat.albedo_color = rc
	_refresh_hangar_reflection_probe()

	if game_role == "sam":
		# Showcase the EXACT selected high-detail 1:1 SAM/SPAA vehicle cleanly framed in full height!
		sam_spec = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
		selected_sam_id = String(sam_spec["id"])
		var is_tall := String(sam_spec.get("id", "")) in ["s400", "s300", "patriot", "sampt", "irist"]
		var built_sam := GroundBuilder.build_sam_vehicle(sam_spec, selected_faction, tex_cache, hangar_preview_holder, 1.08 if is_tall else 1.38, 0.0)
		var sr: Node3D = built_sam["root"]
		sr.position = Vector3(0.0, 0.05, 0.0)
		sr.rotation_degrees.y = 148.0
		return
	if game_role == "tank":
		var tsp := UrbanCombatScript.find_tank_spec(selected_faction, selected_tank_id)
		selected_tank_id = String(tsp["id"])
		var bt: Dictionary = urban_combat.build_tank_visual(tsp, hangar_preview_holder)
		var tr: Node3D = bt["root"]
		tr.scale = Vector3(1.38, 1.38, 1.38)
		tr.position = Vector3(0.0, 0.02, 0.0)
		tr.rotation_degrees.y = 148.0
		return
	if game_role == "infantry":
		var isp := UrbanCombatScript.find_inf_spec(selected_faction, selected_inf_id)
		selected_inf_id = String(isp["id"])
		var bi: Dictionary = urban_combat.build_soldier_visual(isp, hangar_preview_holder)
		var ir: Node3D = bi["root"]
		ir.scale = Vector3(3.6, 3.6, 3.6)
		ir.position = Vector3(0.0, 0.02, 0.0)
		ir.rotation_degrees.y = 160.0
		return

	var sp: Dictionary = AircraftSpecs.find_spec(selected_faction, selected_ac_id)
	var built := builder.build_jet_assembly(sp, hangar_preview_holder, false, false)
	_sync_aircraft_weather_wetness()
	var root_n: Node3D = built["root"]
	root_n.position = Vector3(0.0, -float(built["gear_ground_y"]), 0.0)
	(built["gear"] as Node3D).visible = true
	for fp in built["ab_pivots"]:
		(fp as Node3D).visible = false
	for gm in built["noz_glow_mats"]:
		(gm as StandardMaterial3D).emission_energy_multiplier = 0.0
	var wl = built["wing_l"]; var wr = built["wing_r"]
	var sw_k := String(sp.get("swing_wings", ""))
	if wl != null and wr != null:
		if sw_k == "bomber":
			wl.rotation_degrees.y = -30.0; wr.rotation_degrees.y = 30.0
		elif sw_k == "f14":
			wl.rotation_degrees.y = 4.0; wr.rotation_degrees.y = -4.0


func _clear_dynamic_projectiles() -> void:
	_clear_ejection()
	for m in missiles:
		if m.has("node") and is_instance_valid(m["node"]):
			m["node"].queue_free()
	missiles.clear()
	for bm in bombs:
		if bm.has("node") and is_instance_valid(bm["node"]):
			bm["node"].queue_free()
	bombs.clear()


func _pick_squad(fac: String, forced_lead_id: String = "", rng_in: RandomNumberGenerator = null) -> Array:
	var pool: Array = AircraftSpecs.DATA[fac].duplicate()
	var chosen := []
	var lead_id := forced_lead_id if forced_lead_id != "" else (selected_ac_id if fac == selected_faction else "")
	if lead_id != "":
		for s in pool:
			if String(s["id"]) == lead_id:
				chosen.append(s); pool.erase(s); break
	if rng_in != null:
		for k in range(pool.size() - 1, 0, -1):
			var sw := rng_in.randi_range(0, k)
			var tmp = pool[k]; pool[k] = pool[sw]; pool[sw] = tmp
	else:
		pool.shuffle()
	while chosen.size() < AircraftSpecs.SQUAD_SIZE and pool.size() > 0:
		chosen.append(pool.pop_back())
	return chosen


func reroll_random_mission() -> void:
	if mission_mgr == null:
		mission_mgr = MissionManagerScript.new()
	mission_mgr.roll_preview(selected_faction, 0, game_role)
	refresh_mission_ui()


func refresh_mission_ui() -> void:
	if lbl_mission_preview == null or mission_mgr == null:
		return
	var map_lbl := "КАРТА #%d · %s" % [WorldBuilder.current_map_seed, WorldBuilder.current_biome_name]
	lbl_mission_preview.text = "%s\nКаждый вылет — случайное расположение карты и комбинированная операция (1–3 задачи: воздух, ПВО, флот, танки, колонны, НПЗ, мосты)." % map_lbl


func _resolve_sandbox_spawn_xz(kind: String, rng: RandomNumberGenerator) -> Vector2:
	var cities: Array = WorldBuilder.CITY_SPECS
	if cities.is_empty():
		return Vector2.ZERO
	match kind:
		"metro":
			return Vector2(float(cities[0][1]), float(cities[0][2]))
		"port_s":
			for cs in cities:
				if String(cs[6]) == "port" and float(cs[2]) > 0.0:
					return Vector2(float(cs[1]), float(cs[2]))
		"port_n":
			for cs in cities:
				if String(cs[6]) == "port" and float(cs[2]) < 0.0:
					return Vector2(float(cs[1]), float(cs[2]))
		"refinery":
			if not WorldBuilder.REFINERY_SPECS.is_empty():
				var rs: Array = WorldBuilder.REFINERY_SPECS[rng.randi() % WorldBuilder.REFINERY_SPECS.size()]
				return Vector2(float(rs[0]), float(rs[1]))
		"historic":
			for cs in cities:
				if String(cs[6]) == "historic":
					return Vector2(float(cs[1]), float(cs[2]))
	var cp: Array = cities[rng.randi() % cities.size()]
	return Vector2(float(cp[1]), float(cp[2]))


func cycle_sandbox_spawn() -> void:
	sandbox_spawn_idx = (sandbox_spawn_idx + 1) % SANDBOX_SPAWNS.size()
	if btn_sandbox_spawn != null:
		btn_sandbox_spawn.text = "📍 " + String(SANDBOX_SPAWNS[sandbox_spawn_idx][0])


func teleport_sandbox_next_city() -> void:
	if not sandbox_mode or player_jet == null or player_jet.state == "dead":
		return
	var cities: Array = WorldBuilder.CITY_SPECS
	_sandbox_city_idx = (_sandbox_city_idx + 1) % cities.size()
	var cs: Array = cities[_sandbox_city_idx]
	var cx := float(cs[1]); var cz := float(cs[2])
	var gy := maxf(0.0, WorldBuilder.terrain_height(cx, cz))
	player_jet.pos = Vector3(cx - 2400.0, gy + 680.0, cz + 2400.0)
	player_jet.prev_pos = player_jet.pos
	var yaw := atan2(2400.0, -2400.0) + PI
	player_jet.set_basis_from_euler(0.0, yaw, 0.0)
	player_jet.speed = maxf(220.0, float(player_jet.spec["min_spd"]) * 1.65)
	player_jet.vel = player_jet.forward() * player_jet.speed
	player_jet.throttle = 0.78
	player_jet.state = "flying"; player_jet.gear_down = false; player_jet.gear_anim = 0.0
	player_jet.fuel = 1.0
	cam_fwd_smooth = player_jet.forward()
	cam_pos_smooth = player_jet.pos - cam_fwd_smooth * 34.0 + Vector3(0.0, 8.0, 0.0)
	cam_look_smooth = player_jet.pos + cam_fwd_smooth * 120.0
	_show_banner("ПЕСОЧНИЦА  ·  %s (%s)  ·  [F6] СЛЕД. ГОРОД" % [String(cs[0]), String(cs[6]).to_upper()], Color(0.42, 0.92, 1.0), 4.0)


func start_sandbox() -> void:
	if _is_loading:
		return
	if net_mode != "solo":
		_show_banner("ПЕСОЧНИЦА ДОСТУПНА В ОДИНОЧНОМ РЕЖИМЕ", Color(0.98, 0.78, 0.28), 2.8)
		return
	sandbox_mode = true
	var ru_ids := [selected_ac_id] if selected_faction == "RU" else []
	var us_ids := [selected_ac_id] if selected_faction == "US" else []
	_start_match_internal(ru_ids, us_ids, randi(), false)


func start_match() -> void:
	if _is_loading:
		return
	if net_mode == "host":
		sandbox_mode = false
		_start_online_match_host()
		return
	elif net_mode == "client":
		_show_banner("ОЖИДАЙТЕ ЗАПУСКА БОЯ ОТ ХОСТА...", Color(0.45, 0.85, 1.0), 2.5)
		return
	sandbox_mode = false
	var ru_sq := _pick_squad("RU", selected_ac_id if selected_faction == "RU" else "")
	var us_sq := _pick_squad("US", selected_ac_id if selected_faction == "US" else "")
	var ru_ids := []; for s in ru_sq: ru_ids.append(String(s["id"]))
	var us_ids := []; for s in us_sq: us_ids.append(String(s["id"]))
	_start_match_internal(ru_ids, us_ids, randi(), false)


func _start_match_internal(ru_ids: Array, us_ids: Array, seed_val: int, is_online: bool) -> void:
	if _is_loading:
		return
	_is_loading = true
	running = false
	paused = true
	if menu_panel != null: menu_panel.visible = false
	if gameover_panel != null: gameover_panel.visible = false
	if hud_overlay != null: hud_overlay.visible = false
	if hud_root != null: hud_root.visible = false
	_stop_loop_audio()

	var sp_cur: Dictionary = AircraftSpecs.find_spec(selected_faction, selected_ac_id)
	var wn_cur: Array = sp_cur.get("wpns", ["Пушка", "ИК", "АРГСН", "КАБ", "ФАБ"])
	var am_cur: Array = sp_cur.get("ammo", [0, 0, 0, 0])
	var u_txt := "%s\n%s\n\nВооружение:\n• %s (∞)\n• %s ×%d\n• %s ×%d\n• %s ×%d\n• %s ×%d" % [
		String(sp_cur.get("name", "")), String(sp_cur.get("role", "")),
		String(wn_cur[0]), String(wn_cur[1]), int(am_cur[0]), String(wn_cur[2]), int(am_cur[1]),
		String(wn_cur[3]), int(am_cur[2]), String(wn_cur[4]), int(am_cur[3])
	]
	if game_role == "sam":
		var ss_b := GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
		u_txt = "%s\n%s\nРЛС: %.0f км  ·  ЗУР ×%d  ·  %.0f G" % [String(ss_b["name"]), String(ss_b["role"]), float(ss_b["radar_km"]), int(ss_b["long_ammo"]), float(ss_b.get("max_g", 30.0))]
	elif game_role == "tank":
		var ts_b := UrbanCombatScript.find_tank_spec(selected_faction, selected_tank_id)
		u_txt = "%s\n%s\n%s · Броня %d ХП" % [String(ts_b["name"]), String(ts_b["role"]), String(ts_b["gun_name"]), int(ts_b["hp"])]
	elif game_role == "infantry":
		var is_b := UrbanCombatScript.find_inf_spec(selected_faction, selected_inf_id)
		u_txt = "%s\n%s\n%s + %s" % [String(is_b["name"]), String(is_b["role"]), String(is_b["weapon_name"]), String(is_b["at_name"])]

	var m_txt := "ПЕСОЧНИЦА — Свободный полёт над картой 180×180 км (14 городов, без врагов)." if sandbox_mode else (
		"ОНЛАЙН БОЙ 6×6 — ВКС РФ против НАТО / ПС ЗСУ." if is_online else "СЛУЧАЙНАЯ КОМБИНИРОВАННАЯ ОПЕРАЦИЯ\n• Авиация 6×6 + ПВО + Военно-морской флот + Уличные бои [BETA]\n• Динамические цели обновляются в реальном времени."
	)
	var meta_txt := "КАРТА #%d  ·  %s" % [10000 + (absi(seed_val) % 989999), "ПЕСОЧНИЦА" if sandbox_mode else "БОЕВОЙ СЕКТОР 180×180 КМ"]
	if ui_builder != null:
		ui_builder.set_loading_state(true, 8.0, "Инициализация боевого сектора и генерация рельефа...", u_txt, m_txt, meta_txt)
	await get_tree().process_frame
	await get_tree().process_frame

	_clear_dynamic_projectiles()
	jets.clear()
	remote_player_jet = null
	player_jet = null
	score = {"RU": 0, "US": 0}
	ground_kills = {"RU": 0, "US": 0}
	radar_alive = {"RU": true, "US": true}
	rwy_alive = {"RU": true, "US": true}
	match_over = false
	locked_target = null; manual_target_uid = ""; lock_progress = 0.0; was_locked = false
	locked_ground_target = null; ground_lock_prog = 0.0
	ccip_valid = false; shake_mag = 0.0; ai_tick = 0.0; match_time = 0.0
	hud_text_timer = 0.0; net_sync_timer = 0.0; sub_warn_cd = 0.0

	var can_reuse_boot := (
		_boot_world_fresh and not is_online and
		sandbox_mode == _boot_world_sandbox and
		settings.quality_preset == _boot_world_preset and
		selected_faction == _boot_world_faction and
		world_built_detail == settings.terrain_detail
	)
	_boot_world_fresh = false
	if not can_reuse_boot:
		if ui_builder != null:
			ui_builder.set_loading_state(true, 24.0, "Генерация ландшафта, городов, рек и авиабаз (180×180 км)...")
		await get_tree().process_frame
		_rebuild_world(seed_val)
	if ui_builder != null:
		ui_builder.set_loading_state(true, 46.0, "Развёртывание флота, ЗРК ПВО и атмосферных эффектов...")
	await get_tree().process_frame

	if mission_mgr != null and not sandbox_mode and not is_online:
		mission_mgr.roll_preview(selected_faction, 0, game_role)

	var rng := RandomNumberGenerator.new(); rng.seed = seed_val
	var squads := {"RU": ru_ids, "US": us_ids}
	var total_spawn := maxi(1, ru_ids.size() + us_ids.size())
	var spawned_n := 0
	for fac in ["RU", "US"]:
		var ids: Array = squads[fac]
		for idx in range(ids.size()):
			var sp: Dictionary = AircraftSpecs.find_spec(fac, String(ids[idx]))
			var is_pl: bool = (String(fac) == selected_faction and idx == 0)
			var is_rem: bool = is_online and (String(fac) != selected_faction and idx == 0) and (
				(net_mode == "host" and net_friend_id != 0) or (net_mode == "client")
			)
			var built := builder.build_jet_assembly(sp, world_root, is_pl or (fac == selected_faction), is_pl)
			var j := AircraftSpecs.Jet.new()
			j.uid = "%s_%d" % [fac, idx]
			j.slot_idx = idx; j.faction = fac; j.spec = sp; j.is_player = is_pl; j.is_remote_human = is_rem
			j.root = built["root"]; j.model_node = built["model"]
			j.wing_l_mesh = built["wing_l_mesh"]; j.wing_r_mesh = built["wing_r_mesh"]
			j.ab_node = built["ab"]; j.ab_pivots = built["ab_pivots"]
			j.noz_pivots = built["noz_pivots"]; j.noz_petal_groups = built["noz_petal_groups"]
			j.noz_glow_mats = built["noz_glow_mats"]; j.ab_light = built["ab_light"]
			j.gear_node = built["gear"]; j.gear_pivots = built["gear_pivots"]
			j.gear_ground_y = float(built["gear_ground_y"])
			j.chute_node = built["chute"]; j.airbrake_node = built["airbrake"]
			j.wing_l_node = built["wing_l"]; j.wing_r_node = built["wing_r"]
			j.aileron_l = built["aileron_l"]; j.aileron_r = built["aileron_r"]
			j.flap_l = built["flap_l"]; j.flap_r = built["flap_r"]
			j.elevator_l = built["elevator_l"]; j.elevator_r = built["elevator_r"]
			j.rudders = built["rudders"]; j.stations = built["stations"]
			j.cockpit_node = built["cockpit"]; j.cockpit_refs = built.get("cockpit_refs", {}); j.wingtip_local = built["wingtip_local"]
			j.model_scale = 1.5
			j.update_damage_shader()

			var hp_mul := 1.10 if (not is_online and fac != selected_faction) else 1.0
			j.hp = float(sp["hp"]) * hp_mul; j.max_hp = j.hp
			var am: Array = sp["ammo"]
			var fl_cnt := 0 if bool(sp.get("no_flares", false)) else int(sp.get("flares", 64))
			j.ammo = {"ir": int(am[0]), "arh": int(am[1]), "kab": int(am[2]), "fab": int(am[3]), "flares": fl_cnt}
			j.max_ammo = j.ammo.duplicate()
			j.selected_wpn = 2 if int(am[1]) > 0 else (1 if int(am[0]) > 0 else 0)
			j.flank_side = 1.0 if idx % 2 == 0 else -1.0
			j.evade_dir = j.flank_side
			j.ai_think_cd = float(idx) * 0.024 + (0.012 if fac == "US" else 0.0)
			j.recalc_loadout_physics()
			j.reset_subsystems()

			if is_pl or is_rem:
				var home: Vector3 = AircraftSpecs.BASE_RU if fac == "RU" else AircraftSpecs.BASE_US
				var rwy_surf_y := WorldBuilder.AIRFIELD_ELEV + 2.6
				var sb_def: Array = SANDBOX_SPAWNS[clampi(sandbox_spawn_idx, 0, SANDBOX_SPAWNS.size() - 1)]
				if is_pl and sandbox_mode and String(sb_def[1]) != "runway":
					var sp_xz := _resolve_sandbox_spawn_xz(String(sb_def[1]), rng)
					var gy_s := maxf(0.0, WorldBuilder.terrain_height(sp_xz.x, sp_xz.y))
					j.pos = Vector3(sp_xz.x - 2400.0, gy_s + 720.0, sp_xz.y + 2400.0)
					j.prev_pos = j.pos
					j.set_basis_from_euler(0.0, atan2(2400.0, -2400.0) + PI, 0.0)
					j.speed = maxf(230.0, float(sp["min_spd"]) * 1.65)
					j.throttle = 0.78; j.vel = j.forward() * j.speed
					j.state = "flying"; j.gear_down = false; j.gear_anim = 0.0; j.apu_active = false
				else:
					j.pos = Vector3(home.x, rwy_surf_y - j.gear_ground_y, home.z + 1240.0)
					j.prev_pos = j.pos
					j.set_basis_from_euler(0.0, 0.0, 0.0)
					j.speed = 0.0; j.throttle = 0.0; j.vel = Vector3.ZERO
					j.state = "runway"; j.gear_down = true; j.gear_anim = 1.0; j.apu_active = true
				j.net_tgt_pos = j.pos; j.net_tgt_basis = j.rot
				if is_pl: player_jet = j
				if is_rem: remote_player_jet = j
			else:
				var xmin := -30500.0 if fac == "RU" else 13500.0
				var xmax := -13500.0 if fac == "RU" else 30500.0
				var z_bias := 0.0
				if mission_mgr != null and not mission_mgr.current.is_empty():
					z_bias = clampf(float(mission_mgr.current["pos"].z) * 0.45, -18000.0, 18000.0)
				var sx := rng.randf_range(xmin, xmax)
				var sz := z_bias + rng.randf_range(-19500.0, 19500.0)
				for _t in range(20):
					var cx := rng.randf_range(xmin, xmax)
					var cz := z_bias + rng.randf_range(-19500.0, 19500.0)
					var ok := true
					for other in jets:
						if other.faction == fac and Vector2(cx - other.pos.x, cz - other.pos.z).length() < 4200.0:
							ok = false; break
					if ok: sx = cx; sz = cz; break
				var sy := maxf(WorldBuilder.terrain_height(sx, sz) + 1200.0, rng.randf_range(2200.0, 6200.0))
				j.pos = Vector3(sx, sy, sz); j.prev_pos = j.pos
				var yw := atan2(-sx, -sz) + PI + rng.randf_range(-0.5, 0.5)
				j.set_basis_from_euler(0.0, yw, 0.0)
				j.speed = (float(sp["min_spd"]) + float(sp["max_spd"])) * 0.62
				j.vel = j.forward() * j.speed
				j.state = "flying"; j.gear_down = false; j.gear_anim = 0.0
				j.net_tgt_pos = j.pos; j.net_tgt_basis = j.rot

			builder.sync_jet_visuals(j, 0.016, false)
			jets.append(j)
			spawned_n += 1
			if spawned_n % 3 == 0:
				var jp := lerpf(50.0, 78.0, float(spawned_n) / float(total_spawn))
				if ui_builder != null:
					ui_builder.set_loading_state(true, jp, "Сборка эскадрилий и подвеска вооружения (%d/%d)..." % [spawned_n, total_spawn])
				await get_tree().process_frame

	_assign_ai_targets()
	_sync_aircraft_weather_wetness()

	# Setup automatic random combined operation across the newly generated 180x180 km map!
	if mission_mgr != null:
		if not sandbox_mode and not is_online:
			var act_m: Dictionary = mission_mgr.activate_in_world(world_root, tex_cache, ground_targets, selected_faction, game_role)
			refresh_mission_ui()
			var mut_s := ("  ·  " + String(act_m["mutator"])) if not String(act_m.get("mutator", "")).is_empty() else ""
			_show_banner("КАРТА #%d (%s)  ·  %s: %s%s" % [WorldBuilder.current_map_seed, WorldBuilder.current_biome_name, String(act_m["title"]), String(act_m["brief"]), mut_s], act_m["color"], 6.0)
		else:
			mission_mgr.current["active"] = false
			if sandbox_mode:
				refresh_mission_ui()
				_show_banner("ПЕСОЧНИЦА · КАРТА #%d (%s) · БЕЗ ВРАГОВ · [F6] ГОРОД" % [WorldBuilder.current_map_seed, WorldBuilder.current_biome_name], Color(0.42, 0.92, 1.0), 5.2)

	# Setup playable 1:1 SAM operator vehicle (exact chosen complex from 16-SAM roster!)
	sam_active = (game_role == "sam" and not is_online and not sandbox_mode)
	sam_spec = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
	selected_sam_id = String(sam_spec["id"])
	player_sam = null
	var max_l := int(sam_spec.get("long_ammo", 4))
	sam_ammo = {"long": max_l, "short": 0}
	sam_reload_t = 0.0; sam_fire_cd = 0.0; sam_gun_cd = 0.0; sam_dust_cd = 0.0
	sam_wpn = 0; sam_zoom = false; sam_zoom_tier = 0; sam_radar_on = true; sam_pitch = 0.22
	sam_yaw = -PI * 0.5 if selected_faction == "RU" else PI * 0.5
	sam_hull_yaw = sam_yaw
	for gt in ground_targets:
		if gt["alive"] and String(gt["kind"]) == "SAM" and String(gt["faction"]) == selected_faction:
			player_sam = gt
			gt["is_player_sam"] = true
			gt["sam_spec"] = sam_spec
			gt["hp"] = float(sam_spec.get("hp", 360.0)); gt["max_hp"] = float(sam_spec.get("hp", 360.0))
			gt["name"] = "Ваш %s" % String(sam_spec["name"])
			# Rebuild node geometry to match player's EXACT selected SAM system w/ removable missiles & VLS caps!
			var holder: Node3D = gt["node"]
			for ch in holder.get_children():
				holder.remove_child(ch); ch.queue_free()
			holder.scale = Vector3.ONE
			var rebuilt := GroundBuilder.build_sam_vehicle(sam_spec, selected_faction, tex_cache, holder, 1.85, 0.0)
			var vr: Node3D = rebuilt["root"]
			vr.rotation.y = sam_hull_yaw
			gt["vroot"] = vr
			gt["turret_node"] = rebuilt["turret_node"]
			gt["guns_node"] = rebuilt["guns_node"]
			gt["radar_node"] = rebuilt["radar_node"]
			gt["flash_node"] = rebuilt["flash_node"]
			gt["long_slots"] = rebuilt["long_slots"]
			gt["short_slots"] = rebuilt["short_slots"]
			gt["muzzles"] = rebuilt["gun_muzzles"]
			GroundBuilder.sync_sam_visual_ammo(gt, max_l, 0)
			break

	# Spawn UNIFIED Combined-Arms Urban Skirmish (Tanks + Infantry inside a live city on the SAME battlefield as Aviation & SAMs!)
	if urban_combat != null:
		if not sandbox_mode:
			urban_combat.spawn_urban_battle(self, world_root, game_role, selected_faction, selected_tank_id, selected_inf_id)
		else:
			urban_combat.clear_battle()

	if game_role in ["tank", "infantry"] and not sandbox_mode:
		sam_active = false
		if player_jet != null:
			player_jet.is_player = false
			var sx_u := -7600.0 if selected_faction == "RU" else 7600.0
			var sz_u := -1400.0 if selected_faction == "RU" else 1400.0
			player_jet.pos = Vector3(sx_u, maxf(WorldBuilder.terrain_height(sx_u, sz_u) + 920.0, 1450.0), sz_u)
			player_jet.set_basis_from_euler(0.0, atan2(-sx_u, -sz_u) + PI, 0.0)
			player_jet.speed = (float(player_jet.spec["min_spd"]) + float(player_jet.spec["max_spd"])) * 0.65
			player_jet.vel = player_jet.forward() * player_jet.speed
			player_jet.state = "flying"; player_jet.gear_down = false; player_jet.gear_anim = 0.0
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif sam_active and player_sam != null:
		if player_jet != null:
			player_jet.is_player = false
			var sx := -7600.0 if selected_faction == "RU" else 7600.0
			var sz := -1400.0 if selected_faction == "RU" else 1400.0
			player_jet.pos = Vector3(sx, maxf(WorldBuilder.terrain_height(sx, sz) + 920.0, 1450.0), sz)
			player_jet.set_basis_from_euler(0.0, atan2(-sx, -sz) + PI, 0.0)
			player_jet.speed = (float(player_jet.spec["min_spd"]) + float(player_jet.spec["max_spd"])) * 0.65
			player_jet.vel = player_jet.forward() * player_jet.speed
			player_jet.state = "flying"; player_jet.gear_down = false; player_jet.gear_anim = 0.0
		var sp_pos: Vector3 = player_sam["pos"]
		cam_pos_smooth = sp_pos + Vector3(0.0, 18.0, 26.0)
		cam_look_smooth = sp_pos + Vector3(120.0 if selected_faction == "RU" else -120.0, 42.0, 0.0)
	else:
		sam_active = false
		if player_jet != null:
			cam_fwd_smooth = player_jet.forward()
			cam_up_smooth = Vector3.UP
			cam_dist_smooth = 34.0; cam_h_smooth = 7.6
			cam_pos_smooth = player_jet.pos - cam_fwd_smooth * cam_dist_smooth + Vector3(0, cam_h_smooth, 0)
			cam_look_smooth = player_jet.pos + cam_fwd_smooth * 120.0

	if ui_builder != null:
		ui_builder.set_loading_state(true, 92.0, "Синхронизация систем СУО, РЛС и выход на ВПП...")
	await get_tree().process_frame
	if ui_builder != null:
		ui_builder.set_loading_state(true, 100.0, "ГОТОВО К ВЫЛЕТУ!")
	await get_tree().process_frame
	if ui_builder != null:
		ui_builder.set_loading_state(false, 100.0, "")

	hangar_root.visible = false
	running = true
	paused = false
	_is_loading = false
	menu_panel.visible = false
	gameover_panel.visible = false
	hud_overlay.visible = true
	hud_root.visible = true
	_play_sfx_bus("apu", -8.0, SettingsManager.BUS_ENGINE, 0.0)

	var tk_up := settings.get_primary_key_name("throttle_up")
	var tk_ab := settings.get_primary_key_name("afterburner")
	if game_role == "tank":
		var tn_n := String(UrbanCombatScript.find_tank_spec(selected_faction, selected_tank_id)["name"])
		_show_banner("УЛИЧНЫЙ БОЙ [BETA] · %s  //  [WASD] ход · [ЛКМ] пушка · [ПКМ] пулемёт · [V] оптика · [%s] в небо" % [tn_n, settings.get_primary_key_name("switch_role")], Color(1.0, 0.80, 0.28), 6.0)
	elif game_role == "infantry":
		var in_n := String(UrbanCombatScript.find_inf_spec(selected_faction, selected_inf_id)["name"])
		_show_banner("УЛИЧНЫЙ БОЙ [BETA] · %s  //  [WASD/Shift] бег · [ЛКМ/ПКМ] огонь/прицел · [1/2] винтовка/РПГ · [G] граната · [R] перезарядка" % in_n, Color(0.42, 0.96, 0.62), 6.0)
	elif sam_active:
		var w_hint := "[1–2]: ЗУР/ЗСУ" if bool(sam_spec.get("has_gun", false)) else "[1]: ЗУР (1:1)"
		_show_banner("ДЕЖУРСТВО ПВО  //  [WASD/Мышь]: наведение · [Space/ЛКМ]: огонь · %s · [%s]: авиация" % [w_hint, settings.get_primary_key_name("switch_role")], Color(0.32, 0.94, 0.54), 5.5)
	elif is_online:
		_show_banner("ОНЛАЙН 6 НА 6 · [%s] / [%s]: ТЯГА И ФОРСАЖ ДЛЯ ВЗЛЁТА!" % [tk_up, tk_ab], Color(0.38, 0.92, 1.0), 5.0)
	else:
		_show_banner("БОЙ 6 НА 6 · 180×180 КМ · [%s] / [%s]: ВЗЛЁТ · [%s]: КАТАПУЛЬТА" % [tk_up, tk_ab, settings.get_primary_key_name("eject")], Color(0.34, 0.96, 0.56), 5.0)
	if profile_mgr != null and not sandbox_mode:
		var is_ua_ac: bool = bool(sp_cur.get("ua_locked", false)) or (selected_faction == "US" and bool(settings.ua_liveries.get(selected_ac_id, bool(sp_cur.get("ua_default", false)))))
		profile_mgr.record_event("sortie", {"ac_id": selected_ac_id, "is_ua": is_ua_ac})
	_refresh_hud_hints()
	_update_hud_panels()


func resume_match() -> void:
	if not running:
		return
	ui_builder.cancel_rebind(self)
	paused = false
	menu_panel.visible = false
	hud_overlay.visible = true
	hud_root.visible = true
	hangar_root.visible = false
	if game_role in ["tank", "infantry"] and not sandbox_mode:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_refresh_hud_hints()
	_update_hud_panels()


func open_pause_menu(from_gameover: bool = false) -> void:
	ui_builder.cancel_rebind(self)
	paused = true
	if from_gameover:
		gameover_panel.visible = false
	menu_panel.visible = true
	hud_overlay.visible = false
	hud_root.visible = false
	hangar_root.visible = true
	btn_resume.visible = running and not match_over
	btn_quick_restart.visible = running and net_mode == "solo"
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_stop_loop_audio()
	_refresh_menu_cards()
	_update_net_ui()
	_rebuild_hangar_preview()


# ---------- Fixed 60 Hz Physics Step (100% Frame-Rate Independent!) ----------
func _physics_process(delta: float) -> void:
	var dt := minf(0.04, delta)
	if _is_loading or not running or paused:
		return

	# Storm lightning
	if settings.weather == "storm":
		storm_timer -= dt
		if storm_timer <= 0.0:
			storm_timer = randf_range(3.8, 8.5)
			var ctr := player_jet.pos if player_jet != null else Vector3.ZERO
			vfx.spawn_lightning(world_root, lightning_light, ctr)
			shake_mag = maxf(shake_mag, 0.12)
			_play_sfx_bus("thunder", -6.5, SettingsManager.BUS_ENV, 0.08)

	# Staggered AI target assignment
	ai_tick += dt
	if ai_tick >= 0.72:
		ai_tick = 0.0
		_assign_ai_targets()
	_sync_aircraft_weather_wetness()

	# Active Anti-Aircraft Guns («Зенитки» ZSU-23-4) & BUK-M2 SAM Batteries (with true Terrain LOS!)
	_step_ground_defenses(dt)

	# Step all jets (player 6-DOF, bots, dying spins, remote human)
	for j in jets:
		for k in range(5):
			if float(j.cd[k]) > 0.0:
				j.cd[k] = maxf(0.0, float(j.cd[k]) - dt)
		if j.flare_cd > 0.0:
			j.flare_cd = maxf(0.0, j.flare_cd - dt)
		if j.state == "dead":
			continue
		if j.state == "dying":
			_step_dying_jet(j, dt)
			continue

		if j.is_player:
			var evt := FlightPhysics.step_player_flight(j, dt, settings, get_viewport(), vfx, not match_over)
			_handle_player_flight_event(j, evt)
			if j.state == "flying" and not match_over:
				_step_player_sensors_and_fire(j, dt)
		elif j.is_remote_human or (net_mode == "client"):
			var t := 1.0 - exp(-14.0 * dt)
			j.prev_pos = j.pos
			j.pos = j.pos.lerp(j.net_tgt_pos, t)
			j.rot = j.rot.slerp(j.net_tgt_basis, t).orthonormalized()
			j.vel = j.forward() * j.speed
			j.sync_euler_from_basis()
		else:
			_step_bot(j, dt)

		_check_sonic_boom(j, dt)

		# Localized War Thunder fuel-leak vapor & engine exhaust smoke (fires handled per exact hit spot below!)
		if j.state == "flying":
			if j.fire_spots.is_empty() and (j.sub_engine < 0.72 or j.fuel_leak > 0.01):
				j.smoke_cd -= dt
				if j.smoke_cd <= 0.0:
					j.smoke_cd = 0.068 if j.sub_engine < 0.45 else 0.095
					if j.sub_engine < 0.72:
						var side_eng := -1.6 if j.sub_engine_l < j.sub_engine_r else (1.6 if j.sub_engine_r < j.sub_engine_l else 0.0)
						var emit_p: Vector3 = j.pos + j.rot * Vector3(side_eng, -0.35, 11.5)
						vfx.spawn_smoke(emit_p, 1, lerpf(0.95, 1.85, 1.0 - j.sub_engine), 2.1, Vector3(0, 5.0, 0), 2.15)
					elif j.fuel_leak > 0.01:
						var leak_w: Vector3 = j.pos + j.rot * j.fuel_leak_pos
						vfx.spawn_smoke(leak_w, 2, 0.58, 1.25, Vector3.ZERO, 1.65)

			# Crisp wingtip vortices during high-G turns / high AoA (suppressed automatically on a severed wing!)
			if (absf(j.g_load) > 2.6 or absf(j.aoa_rad) > 0.22) and (j.is_player or j.pos.distance_squared_to(cam.position) < 2800.0 * 2800.0):
				j.vortex_cd -= dt
				if j.vortex_cd <= 0.0:
					j.vortex_cd = 0.036
					var wt: Vector3 = j.wingtip_local
					var vsc := clampf(0.32 + (absf(j.g_load) - 2.2) * 0.06, 0.30, 0.68)
					if not j.wing_l_torn:
						vfx.spawn_smoke(j.pos + j.rot * Vector3(-wt.x, wt.y, wt.z), 2, vsc, 0.72, Vector3.ZERO, 1.15)
					if not j.wing_r_torn:
						vfx.spawn_smoke(j.pos + j.rot * Vector3( wt.x, wt.y, wt.z), 2, vsc, 0.72, Vector3.ZERO, 1.15)

	# Step localized per-hit-spot aircraft fires & tumbling severed wings/tails!
	_step_jet_fires_and_debris(dt)

	# Swept segment collision for ALL cannon & AA tracer bullets (zero tunneling, zero phantom hits!)
	_step_bullets(dt)
	# 3-stage boost/sustainer/burnout Proportional Navigation missiles
	_step_missiles(dt)
	# Guided KAB & ballistic FAB bombs
	_step_bombs(dt)
	# Live desert highway traffic, patrolling tank columns, refinery flares & AI ejected parachutes
	_step_living_desert(dt)

	if sam_active:
		_step_player_sam(dt)

	# Online 20 Hz state sync
	if net_mode != "solo":
		net_sync_timer += dt
		if net_sync_timer >= 0.05:
			net_sync_timer = 0.0
			_send_net_sync()


# ---------- Smooth Render Frame Step (Camera, Visuals, Audio, HUD) ----------
func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	if ui_builder != null:
		ui_builder.step_brand_splash(dt, self)
		ui_builder.step_ach_toast(dt, self)
		hangar_fps_timer += dt
		if hangar_fps_timer >= 0.45 and ui_builder.lbl_top_fps != null:
			hangar_fps_timer = 0.0
			ui_builder.lbl_top_fps.text = "VULKAN  |  %d FPS" % Engine.get_frames_per_second()
	_step_online_lobby_net(dt)
	for d in radar_dishes:
		if is_instance_valid(d):
			(d as Node3D).rotate_y(dt * 1.35)

	# Gentle atmospheric cloud drift
	for cn in cloud_nodes:
		var n: Node3D = cn
		n.position.x += dt * 11.0
		if n.position.x > 16500.0:
			n.position.x = -16500.0

	if frustum_streamer != null:
		frustum_streamer.update(dt, cam, settings, cloud_nodes, ground_targets, hangar_root, (not running or paused))

	if _is_loading:
		return
	if not running or paused:
		_stop_loop_audio()
		if hangar_root != null:
			hangar_root.visible = true
			var h_ctr := hangar_root.position + Vector3(0.0, 2.7, 0.0)
			if intro_active and ui_builder != null:
				# Cinematic low-angle 3D dolly sweep across tarmac past fighter nose & canopy!
				var t := clampf(intro_elapsed / maxf(1.0, ui_builder.splash_duration), 0.0, 1.0)
				var ease_t := 1.0 - pow(1.0 - t, 3.0)
				var a0 := 3.65
				var a1 := hangar_cam_angle
				var ang := lerpf(a0, a1, ease_t)
				var dist := lerpf(17.5, hangar_cam_dist, ease_t)
				var elev := lerpf(2.3, sin(hangar_cam_pitch) * hangar_cam_dist + 1.2, ease_t)
				cam.fov = lerpf(32.0, 40.0, ease_t)
				cam.position = h_ctr + Vector3(cos(ang) * dist, elev, sin(ang) * dist)
				var tgt := h_ctr + Vector3(0.0, lerpf(-0.4, 0.4, ease_t), lerpf(-2.4, 0.0, ease_t))
				VfxPool.safe_look_at(cam, tgt)
			else:
				if not hangar_dragging:
					hangar_cam_angle += dt * 0.042
				var cp := clampf(hangar_cam_pitch, 0.05, 0.58)
				var horiz_r := cos(cp) * hangar_cam_dist
				var vert_h := sin(cp) * hangar_cam_dist + 0.35
				cam.near = 0.45
				cam.fov = lerpf(cam.fov, 41.0, 1.0 - exp(-5.0 * dt))
				cam.position = h_ctr + Vector3(cos(hangar_cam_angle) * horiz_r, vert_h, sin(hangar_cam_angle) * horiz_r)
				# Frame jet majestically above the bottom carousel & slightly left of the right dossier card
				var cam_right := (cam.position - h_ctr).cross(Vector3.UP).normalized()
				var look_shift := -cam_right * 2.5 + Vector3(0.0, -0.85, 0.0)
				VfxPool.safe_look_at(cam, h_ctr + look_shift)
		_update_storm_rain_and_lightning(dt, true)
		if vfx != null:
			vfx.step_visual_fx(dt, cam.position)
		return

	hangar_root.visible = false
	match_time += dt
	shake_mag = maxf(0.0, shake_mag - dt * 3.2)
	rwr_beep_cd = maxf(0.0, rwr_beep_cd - dt)
	lock_beep_cd = maxf(0.0, lock_beep_cd - dt)
	sub_warn_cd = maxf(0.0, sub_warn_cd - dt)
	if banner_timer > 0.0:
		banner_timer = maxf(0.0, banner_timer - dt)
	if lightning_light.light_energy > 0.0:
		lightning_light.light_energy = maxf(0.0, lightning_light.light_energy - dt * 44.0)
	_update_storm_rain_and_lightning(dt, false)

	# Sync animated jet meshes (control surfaces, TVC nozzles, iris petals, gear, airbrake, pylons)
	var is_cp := (not sam_active and cam_mode == 1)
	var cam_p := cam.position
	for j in jets:
		if j.state != "dead":
			builder.sync_jet_visuals(j, dt, is_cp and j.is_player, j.pos.distance_squared_to(cam_p))

	# Step pooled combat VFX
	vfx.step_visual_fx(dt, cam.position)

	# Step live combined-arms urban battle (tanks & infantry inside the contested city, visible & targetable by jets!)
	if urban_combat != null and not sandbox_mode:
		urban_combat.step(dt, self)

	# Update camera, ILS/CCIP markers & continuous audio (or follow ejected pilot under parachute!)
	if game_role in ["tank", "infantry"] and not sandbox_mode:
		if ils_gates_node: ils_gates_node.visible = false
		if ccip_marker_node: ccip_marker_node.visible = false
		_stop_loop_audio()
	elif bool(eject_state.get("active", false)):
		if ils_gates_node: ils_gates_node.visible = false
		if ccip_marker_node: ccip_marker_node.visible = false
		_stop_loop_audio()
		_step_ejection(dt)
	elif sam_active:
		if ils_gates_node: ils_gates_node.visible = false
		if ccip_marker_node: ccip_marker_node.visible = false
		_stop_loop_audio()
		_update_sam_camera(dt)
	elif player_jet != null and player_jet.state != "dead":
		_update_pilot_camera_and_audio(player_jet, dt)

	# Step live sailing naval fleet (patrols, wave bobbing, spinning radars, damage smoke & sinking physics!)
	if naval_mgr != null:
		naval_mgr.step_fleet(dt, vfx)

	# Sandbox infinite fuel/flares & dynamic random mission progress + auto-chaining!
	if sandbox_mode and player_jet != null and player_jet.state != "dead":
		player_jet.fuel = 1.0
		if int(player_jet.max_ammo.get("flares", 0)) > 0:
			player_jet.ammo["flares"] = int(player_jet.max_ammo["flares"])
	elif not sandbox_mode and net_mode == "solo" and mission_mgr != null and not match_over:
		mission_mgr.step_timer(dt)
		_mission_poll_t += dt
		if _mission_poll_t >= 0.35:
			_mission_poll_t = 0.0
			var op_done := mission_mgr.poll_ground_progress()
			var sub_done := mission_mgr.pop_newly_done_labels()
			if op_done:
				var rew := int(mission_mgr.current.get("reward_score", 2))
				score[selected_faction] = int(score[selected_faction]) + rew
				_show_banner("✓ %s ВЫПОЛНЕНА! (+%d ОЧК. · #%d) — НОВАЯ ЧЕРЕЗ 6 С..." % [String(mission_mgr.current.get("title", "ОПЕРАЦИЯ")), rew, mission_mgr.completed_count], Color(0.32, 1.0, 0.56), 5.8)
			elif not sub_done.is_empty():
				_show_banner("✓ ЗАДАЧА ВЫПОЛНЕНА: %s" % String(sub_done[0]), Color(0.42, 0.98, 0.62), 3.6)
		if mission_mgr.next_mission_cd > 0.0:
			mission_mgr.next_mission_cd -= dt
			if mission_mgr.next_mission_cd <= 0.0:
				mission_mgr.roll_preview(selected_faction, 0, game_role)
				var nm: Dictionary = mission_mgr.activate_in_world(world_root, tex_cache, ground_targets, selected_faction, game_role)
				refresh_mission_ui()
				_show_banner("НОВАЯ ОПЕРАЦИЯ %s — %s" % [String(nm["codename"]), String(nm["brief"])], nm["color"], 5.6)

	hud_text_timer += dt
	if hud_text_timer >= 0.055:
		hud_text_timer = 0.0
		_update_hud_panels()
	hud_overlay.queue_redraw()


func _handle_player_flight_event(j: AircraftSpecs.Jet, evt: Dictionary) -> void:
	match String(evt["event"]):
		"takeoff":
			_show_banner("ОТРЫВ ОТ ВПП! УБОРКА ШАССИ НА H > 32м · [%s]: КАМЕРА" % settings.get_primary_key_name("camera_switch"), Color(0.32, 0.90, 1.0), 2.8)
		"gear_retract":
			_play_sfx_bus("gear", -7.0, SettingsManager.BUS_ENGINE, 0.0)
			_show_banner("ШАССИ УБРАНЫ · ЧИСТАЯ АЭРОДИНАМИКА", Color(0.42, 0.96, 0.64), 2.2)
		"landed":
			_play_sfx_bus("apu", -6.0, SettingsManager.BUS_ENGINE, 0.0)
			_show_banner("МЯГКАЯ ПОСАДКА! ТОРМОЖЕНИЕ, РЕМОНТ ПОДСИСТЕМ И ПЕРЕВООРУЖЕНИЕ...", Color(0.32, 0.98, 0.56), 4.0)
		"serviced":
			_play_sfx_bus("flare", -7.0, SettingsManager.BUS_UI, 0.0)
			_show_banner("ОБСЛУЖИВАНИЕ ЗАВЕРШЕНО: 100% ХП, ПОДСИСТЕМЫ, ТОПЛИВО И ВСЕ ПИЛОНЫ!", Color(0.34, 1.0, 0.56), 3.8)
		"scrape":
			vfx.spawn_debris(j.pos - Vector3(0, 2.2, 0), j.vel, 12, true)
			_play_sfx_bus("belly_scrape", -3.0, SettingsManager.BUS_ENV, 0.05)
			shake_mag = maxf(shake_mag, 0.55)
			_show_banner("СКРЕЖЕТ ФЮЗЕЛЯЖА О ВПП! ВЫПУСТИТЕ ШАССИ [%s] И СНИЗЬТЕ СКОРОСТЬ!" % settings.get_primary_key_name("gear_toggle"), Color(1.0, 0.30, 0.20), 3.4)
			_damage_jet(j, float(evt["dmg"]), j.pos + Vector3(0, -3.0, 2.0))
		"crash":
			_damage_jet(j, 9999.0, j.pos)


func _step_player_sensors_and_fire(j: AircraftSpecs.Jet, dt: float) -> void:
	# CCIP ballistic calculation
	if j.selected_wpn == 4 or j.selected_wpn == 3:
		ccip_impact_pos = _compute_ccip(j)
	else:
		ccip_valid = false

	# Air-to-Air seeker lock (supports manual target cycling via lock_target [T]!)
	var is_ir := (j.selected_wpn == 1)
	var is_arh := (j.selected_wpn == 2)
	var seeker_ir := is_ir or (not is_arh and int(j.ammo["ir"]) > 0 and int(j.ammo["arh"]) <= 0)
	var fwd := j.forward()
	var rdr_mul := 1.0 if bool(radar_alive.get(j.faction, true)) else 0.60
	var best_e: AircraftSpecs.Jet = null
	var best_sc := 1e9

	var mp_sel := AircraftSpecs.get_missile_profile(j.spec, "ir" if seeker_ir else "arh")
	var base_lock_r := float(mp_sel["lock_range"])
	var base_fov := float(mp_sel["seeker_fov"])
	for e in jets:
		if e.faction == j.faction or e.state != "flying": continue
		var d := j.pos.distance_to(e.pos)
		var max_r := base_lock_r * (1.22 if (seeker_ir and e.afterburner) else 1.0) if seeker_ir else base_lock_r * float(j.spec["rmul"]) * rdr_mul * maxf(0.50, AircraftSpecs.effective_rcs(e))
		if d > max_r or d < 140.0: continue
		if not WorldBuilder.has_terrain_los(j.pos, e.pos, 12, 5.0): continue
		var ang := acos(clampf(fwd.dot((e.pos - j.pos).normalized()), -1.0, 1.0))
		var fov := base_fov
		if ang < fov:
			var bonus := -4500.0 if (manual_target_uid != "" and e.uid == manual_target_uid) else 0.0
			var sc := ang * 14000.0 + d * 0.38 + bonus
			if sc < best_sc:
				best_sc = sc; best_e = e

	if best_e != null:
		if locked_target != best_e:
			locked_target = best_e; lock_progress = 0.16
		else:
			var diff_s := settings.get_diff_params()
			var d_e := maxf(140.0, j.pos.distance_to(best_e.pos))
			var sig_m := 1.0
			if seeker_ir:
				sig_m = (1.35 if best_e.afterburner else 0.85) * lerpf(1.15, 0.70, clampf(d_e / maxf(1.0, base_lock_r), 0.0, 1.0))
			else:
				sig_m = clampf(AircraftSpecs.effective_rcs(best_e) * lerpf(1.20, 0.72, clampf(d_e / maxf(1.0, base_lock_r * float(j.spec["rmul"])), 0.0, 1.0)), 0.45, 1.45)
			var lock_spd := (2.1 if seeker_ir else 1.70) * sig_m * float(diff_s["lock_speed"])
			lock_progress = minf(1.0, lock_progress + dt * lock_spd)
		# Compute real-time Dynamic Launch Zone (DLZ) & closure velocity Vc
		var r_v := best_e.pos - j.pos
		var d_now := r_v.length()
		var los := r_v / maxf(1.0, d_now)
		var vc := (j.vel - best_e.vel).dot(los)
		var alt_b := clampf(j.pos.y / 12000.0, 0.0, 1.0)
		var spd_b := clampf((j.speed - 220.0) / 360.0, -0.15, 0.35)
		var vc_b := clampf(vc / 650.0, -0.25, 0.35)
		var rmax_kin := float(mp_sel["lock_range"]) * (0.92 + 0.32 * alt_b + spd_b + vc_b)
		var rmin_kin := 620.0 if seeker_ir else 1350.0
		var rne_frac := float(mp_sel.get("dlz_ne_frac", 0.36))
		fcs_dlz_rmax = maxf(rmin_kin + 1500.0, rmax_kin)
		fcs_dlz_rne = lerpf(rmin_kin, fcs_dlz_rmax, rne_frac)
		fcs_dlz_rmin = rmin_kin
		fcs_dlz_dist = d_now
		fcs_dlz_vc = vc
		fcs_in_range = (d_now >= fcs_dlz_rmin and d_now <= fcs_dlz_rmax)
		fcs_in_nez = (d_now >= fcs_dlz_rmin and d_now <= fcs_dlz_rne)
	else:
		lock_progress = maxf(0.0, lock_progress - dt * 2.4)
		if lock_progress <= 0.02:
			locked_target = null
			lock_progress = 0.0
		fcs_in_range = false; fcs_in_nez = false; fcs_dlz_dist = 0.0; fcs_dlz_vc = 0.0

	# Ground TGP / TERCOM SPI lock for guided KAB / JDAM / Storm Shadow
	var is_ss_jet := (String(j.spec.get("id", "")) == "su24m_ua" and String(j.spec.get("kab_id", "")) == "storm_shadow")
	var max_g_rng := 38000.0 if is_ss_jet else 22000.0
	var best_gt = null; var best_gsc := 1e9
	if j.selected_wpn == 3 or settings.is_action_held("fire_agm"):
		for gt in ground_targets:
			if not gt["alive"] or String(gt["faction"]) == j.faction: continue
			var gpos: Vector3 = gt["pos"]
			var d := j.pos.distance_to(gpos)
			if d > max_g_rng or d < 160.0: continue
			var ang := acos(clampf(fwd.dot((gpos - j.pos).normalized()), -1.0, 1.0))
			if ang < 0.72:
				var sc := ang * 12000.0 + d * 0.35
				if sc < best_gsc: best_gsc = sc; best_gt = gt
	if best_gt != null:
		if locked_ground_target != best_gt:
			locked_ground_target = best_gt; ground_lock_prog = 0.22
		else:
			ground_lock_prog = minf(1.0, ground_lock_prog + dt * 2.1)
		var gd_now := j.pos.distance_to(best_gt["pos"])
		fcs_ground_tti = gd_now / (295.0 if is_ss_jet else 255.0)
		fcs_ground_in_range = (gd_now >= 750.0 and gd_now <= max_g_rng)
	else:
		locked_ground_target = null; ground_lock_prog = 0.0
		fcs_ground_tti = 0.0; fcs_ground_in_range = false

	# Keyboard-first weapon firing (+ optional mouse LMB/RMB)
	var m_fire := settings.mouse_fire_enabled
	var fire_gun := settings.is_action_held("fire_gun") or (m_fire and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var fire_aam := settings.is_action_held("fire_aam")
	var fire_agm := settings.is_action_held("fire_agm")
	var fire_sel := m_fire and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

	if fire_gun:
		if net_mode == "client" and float(j.cd[0]) <= 0.0: _rpc_client_fire.rpc_id(1, "CANNON", "")
		_fire_cannon(j)

	var lk_uid := locked_target.uid if locked_target != null else ""
	if fire_aam:
		# Dedicated Air-to-Air Missile button: fires selected AAM slot, or whichever AAM still has ammo!
		var use_ir := (j.selected_wpn == 1 and int(j.ammo["ir"]) > 0) or (int(j.ammo["arh"]) <= 0 and int(j.ammo["ir"]) > 0)
		var sk := "IR" if use_ir else "ARH"
		var sidx := 1 if use_ir else 2
		var akey := "ir" if use_ir else "arh"
		if net_mode == "client" and float(j.cd[sidx]) <= 0.0 and int(j.ammo[akey]) > 0:
			_rpc_client_fire.rpc_id(1, sk, lk_uid)
		_fire_missile(j, locked_target, sk)

	if fire_agm:
		var use_kab := (j.selected_wpn == 3 and int(j.ammo["kab"]) > 0) or (int(j.ammo["fab"]) <= 0 and int(j.ammo["kab"]) > 0)
		var bk := "KAB" if use_kab else "FAB"
		var bidx := 3 if use_kab else 4
		var bkey := "kab" if use_kab else "fab"
		if net_mode == "client" and float(j.cd[bidx]) <= 0.0 and int(j.ammo[bkey]) > 0:
			_rpc_client_fire.rpc_id(1, bk, "")
		_drop_bomb(j, bk, locked_ground_target if use_kab else null)

	if fire_sel:
		match j.selected_wpn:
			0:
				if net_mode == "client" and float(j.cd[0]) <= 0.0: _rpc_client_fire.rpc_id(1, "CANNON", "")
				_fire_cannon(j)
			1:
				if net_mode == "client" and float(j.cd[1]) <= 0.0 and int(j.ammo["ir"]) > 0: _rpc_client_fire.rpc_id(1, "IR", lk_uid)
				_fire_missile(j, locked_target, "IR")
			2:
				if net_mode == "client" and float(j.cd[2]) <= 0.0 and int(j.ammo["arh"]) > 0: _rpc_client_fire.rpc_id(1, "ARH", lk_uid)
				_fire_missile(j, locked_target, "ARH")
			3:
				if net_mode == "client" and float(j.cd[3]) <= 0.0 and int(j.ammo["kab"]) > 0: _rpc_client_fire.rpc_id(1, "KAB", "")
				_drop_bomb(j, "KAB", locked_ground_target)
			4:
				if net_mode == "client" and float(j.cd[4]) <= 0.0 and int(j.ammo["fab"]) > 0: _rpc_client_fire.rpc_id(1, "FAB", "")
				_drop_bomb(j, "FAB", null)


func _cycle_manual_target(j: AircraftSpecs.Jet) -> void:
	var cands := []
	for e in jets:
		if e.faction != j.faction and e.state == "flying":
			var d := j.pos.distance_to(e.pos)
			if d < 19500.0:
				cands.append([d, e])
	if cands.is_empty():
		manual_target_uid = ""; locked_target = null; lock_progress = 0.0
		_show_banner("НЕТ ВОЗДУШНЫХ ЦЕЛЕЙ В СЕКТОРЕ", Color(0.85, 0.85, 0.90), 1.6)
		return
	cands.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var cur_i := -1
	for i in range(cands.size()):
		if (cands[i][1] as AircraftSpecs.Jet).uid == manual_target_uid:
			cur_i = i; break
	var picked: AircraftSpecs.Jet = cands[(cur_i + 1) % cands.size()][1]
	manual_target_uid = picked.uid
	locked_target = picked
	lock_progress = 0.45
	_play_sfx_bus("lock_tone", -12.0, SettingsManager.BUS_UI, 0.0)
	_show_banner("ЦЕЛЬ: %s (%.1f км)" % [String(picked.spec["name"]), j.pos.distance_to(picked.pos) / 1000.0], Color(1.0, 0.82, 0.25), 2.0)


# ---------- Per-Station Asymmetric Ordnance Release ----------
func _consume_station(j: AircraftSpecs.Jet, slot_key: String) -> Dictionary:
	# Picks exact left or right hardpoint station so odd launches produce REAL asymmetry!
	var prefer_side: int = j.next_side_toggle if j.salvo_mode == 0 else (-1 if j.salvo_mode == 1 else 1)
	var picked = null
	# Prefer outboard-most occupied station on preferred side (strongest realistic torque & visuals!)
	var best_arm := -1.0
	for st in j.stations:
		if String(st["slot"]) == slot_key and int(st["count"]) > 0 and int(st["side"]) == prefer_side:
			var a := absf(float(st["arm_x"]))
			if a > best_arm:
				best_arm = a; picked = st
	if picked == null:
		for st in j.stations:
			if String(st["slot"]) == slot_key and int(st["count"]) > 0:
				var a := absf(float(st["arm_x"]))
				if a > best_arm:
					best_arm = a; picked = st

	var launch_pos := j.pos + j.right_vec() * (float(prefer_side) * 5.2) - j.up_vec() * 1.4
	var used_side := prefer_side
	if picked != null:
		picked["count"] = int(picked["count"]) - 1
		used_side = int(picked["side"])
		var lpos: Vector3 = picked["local_pos"]
		launch_pos = j.pos + j.rot * lpos
		j.next_side_toggle = -used_side
	else:
		j.next_side_toggle = -j.next_side_toggle

	j.ammo[slot_key] = maxi(0, int(j.ammo[slot_key]) - 1)
	j.recalc_loadout_physics()
	j.sync_station_visuals()
	FlightPhysics.apply_ordnance_release_impulse(j, slot_key, used_side)
	return {"pos": launch_pos, "side": used_side}


func _fire_cannon(j: AircraftSpecs.Jet) -> void:
	if float(j.cd[0]) > 0.0:
		return
	var gp := AircraftSpecs.get_gun_profile(j.spec)
	j.cd[0] = float(gp["rpm_cd"])
	var fwd := j.forward()
	var b_spd := j.speed + float(gp["spd"])
	if j.is_player:
		var best_dir := Vector3.ZERO
		var best_ang := 0.088
		for e in jets:
			if e.faction == j.faction or e.state != "flying": continue
			var d := j.pos.distance_to(e.pos)
			if d > 80.0 and d < 3200.0:
				var lead: Vector3 = e.pos + e.vel * (d / b_spd)
				var dr := (lead - j.pos).normalized()
				var ang := acos(clampf(fwd.dot(dr), -1.0, 1.0))
				if ang < best_ang:
					best_ang = ang; best_dir = dr
		if best_dir.length_squared() > 0.5:
			fwd = fwd.lerp(best_dir, 0.68).normalized()

	var sp_v := float(gp["spread"])
	var spread := Vector3(randf_range(-sp_v, sp_v), randf_range(-sp_v, sp_v), randf_range(-sp_v, sp_v))
	var dir := (fwd + spread).normalized()
	var p := j.pos + fwd * 22.0 + j.right_vec() * randf_range(-0.7, 0.7)
	vfx.spawn_bullet(p, dir * b_spd, j.faction, float(gp["dmg"]), 2.6, j, false)
	if net_mode == "host" and net_friend_id != 0 and not j.is_remote_human:
		_rpc_host_fx.rpc_id(net_friend_id, "CANNON", j.uid, "", p, dir, b_spd)
	if j.is_player or j.pos.distance_squared_to(cam.position) < 3800.0 * 3800.0:
		_play_sfx_bus(String(gp["sfx"]), -9.5 if j.is_player else -17.0, SettingsManager.BUS_WEAPONS, 0.05)


func _fire_missile(j: AircraftSpecs.Jet, tgt, seeker: String) -> bool:
	var is_ir := (seeker == "IR")
	var slot := 1 if is_ir else 2
	var key := "ir" if is_ir else "arh"
	if float(j.cd[slot]) > 0.0 or int(j.ammo[key]) <= 0:
		return false

	var mp: Dictionary = AircraftSpecs.get_missile_profile(j.spec, key)
	j.cd[slot] = float(mp["cooldown"])
	var rel := _consume_station(j, key)
	var p: Vector3 = rel["pos"] + j.forward() * 2.5
	var used_side: int = int(rel["side"])
	var fwd := j.forward()

	var m := MeshInstance3D.new()
	m.mesh = mesh_cache["res://assets/models/msl_ir.obj" if is_ir else "res://assets/models/msl_arh.obj"]
	m.material_override = builder.msl_ir_mat if is_ir else builder.msl_arh_mat
	m.set_instance_shader_parameter("wear_seed", randf())
	var msc: Vector3 = mp.get("mesh_scale", Vector3.ONE)
	m.scale = msc * 1.85
	m.position = p
	world_root.add_child(m)
	VfxPool.safe_look_at(m, p + fwd)

	var flame := MeshInstance3D.new()
	flame.mesh = msl_flame_mesh; flame.material_override = msl_flame_mat
	flame.rotation_degrees.x = 90.0
	flame.position = Vector3(0.0, 0.0, 3.35)
	flame.visible = false # Starts UNLIT during pneumatic mechanical ejection!
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(flame)

	var spd_diff_mul := float(settings.get_diff_params().get("msl_spd_mul", 0.90)) if (tgt != null and tgt.is_player and not j.is_player) else 1.0
	var init_spd := maxf(j.speed + float(mp["launch_bonus"]) * spd_diff_mul, float(mp["min_launch_spd"]) * spd_diff_mul)
	var is_drop := (not is_ir) or bool(j.spec.get("internal_bay", false))
	var ej_dur := 0.30 if is_drop else 0.14
	var ej_vel: Vector3 = j.vel + fwd * (6.0 if is_drop else 24.0) - j.up_vec() * (10.5 if is_drop else 1.2)

	var mp_prop := String(mp.get("prop_type", "solid"))
	var boost_t := float(mp["boost_time"])
	var sust_t := float(mp["sust_time"])
	missiles.append({
		"owner": j, "faction": j.faction, "seeker": seeker,
		"guidance": String(mp.get("guidance", "ir" if is_ir else "arh")),
		"seeker_type": String(mp.get("guidance", "ir" if is_ir else "arh")).to_upper(),
		"prop_type": mp_prop,
		"dry_frac": float(mp.get("dry_frac", 0.62)),
		"tvc_burn": bool(mp.get("tvc_burn", false)),
		"mach_drag_k": float(mp.get("mach_drag_k", 1.0)),
		"induced_k": float(mp.get("induced_k", 0.006)),
		"pitbull_m": float(mp.get("pitbull_m", 0.0)),
		"pitbull": (float(mp.get("pitbull_m", 0.0)) <= 0.0),
		"aspect_ir": String(mp.get("aspect_ir", "all")),
		"flare_irccm": float(mp.get("flare_irccm", mp.get("eccm", 0.55))),
		"booster_drop_s": 0.0, "booster_dropped": false,
		"eccm": float(mp.get("eccm", 0.55)),
		"loft": float(mp.get("loft", 0.0)),
		"pn_gain": float(mp.get("pn_gain", 4.0)),
		"smoke_alpha": float(mp.get("smoke_alpha", 0.65)),
		"smoke_scale": float(mp.get("smoke_scale", 1.0)),
		"node": m, "flame": flame, "is_sam": false,
		"is_player_shot": j.is_player,
		"launch_style": "drop" if is_drop else "rail",
		"eject_t": ej_dur, "eject_dur": ej_dur, "eject_vel": ej_vel,
		"ignited": false, "thruster_puffed": false, "ign_flash_t": 0.0,
		"post_ign_spd": init_spd, "target_dir": fwd,
		"pos": p, "prev_pos": p, "dir": fwd,
		"speed": maxf(80.0, j.speed),
		"max_spd": float(mp["max_spd"]) * spd_diff_mul,
		"min_spd": float(mp["min_spd"]),
		"boost": boost_t, "boost_total": boost_t,
		"sust": sust_t, "sust_total": sust_t,
		"boost_acc": float(mp["boost_acc"]) * spd_diff_mul,
		"sust_acc": float(mp["sust_acc"]),
		"drag_k": float(mp["drag_k"]),
		"turn_rate": float(mp["turn_rate"]),
		"max_g": float(mp["max_g"]),
		"prox_r": float(mp["prox_radius"]),
		"target": tgt, "dmg": float(mp["dmg"]),
		"life": float(mp["life"]), "age": 0.0,
		"smoke_cd": 0.0, "los_cd": 0.25, "los_loss_t": 0.0,
		"spoofed": false, "notch": 0.0, "clutter": 0.0
	})
	# Subtle pneumatic ejector gas puff right at pylon/bay release (before mid-air motor ignition!)
	vfx.spawn_smoke(p, 2, 0.75, 0.55, j.vel * 0.25 - j.up_vec() * 4.0, 1.8)
	if net_mode == "host" and net_friend_id != 0 and not j.is_remote_human:
		var t_uid: String = (tgt as AircraftSpecs.Jet).uid if (tgt is AircraftSpecs.Jet) else ""
		_rpc_host_fx.rpc_id(net_friend_id, seeker, j.uid, t_uid, p, fwd, init_spd)
	if j.is_player:
		var g_tag := " [ПАРГСН · ДЕРЖИТЕ ЗАХВАТ]" if String(mp.get("guidance", "")) == "sarh" else ""
		_show_banner("СБРОС %s%s" % [String(mp["label"]), g_tag], Color(1.0, 0.82, 0.34), 1.8)
		_play_sfx_bus("missile_eject", -3.2, SettingsManager.BUS_WEAPONS, 0.05)
	elif j.pos.distance_squared_to(cam.position) < 5500.0 * 5500.0:
		_play_sfx_bus("missile_eject", -12.0, SettingsManager.BUS_WEAPONS, 0.05)
	return true


func _launch_sam_missile(
	origin: Vector3, fac: String, tgt: AircraftSpecs.Jet,
	is_long: bool = true, is_player_shot: bool = false,
	launch_dir_in: Vector3 = Vector3.ZERO,
	spec_in: Dictionary = {}
) -> void:
	var sp: Dictionary = spec_in if not spec_in.is_empty() else (sam_spec if is_player_shot and not sam_spec.is_empty() else GroundBuilder.find_sam_spec(fac, "s400" if fac == "RU" else "patriot"))
	var lstyle := String(sp.get("launch_style", "vls_cold"))
	var is_heavy := float(sp.get("long_km", 40.0)) >= 28.0
	var to_tgt := ((tgt.pos - origin).normalized() + Vector3(0.0, 0.14, 0.0)).normalized() if tgt != null else Vector3(-sin(sam_yaw) * cos(sam_pitch), maxf(0.24, sin(sam_pitch)), -cos(sam_yaw) * cos(sam_pitch)).normalized()
	var init_dir := Vector3.UP if lstyle == "vls_cold" else (launch_dir_in.normalized() if launch_dir_in.length_squared() > 0.1 else to_tgt)

	var m := MeshInstance3D.new()
	m.mesh = mesh_cache["res://assets/models/msl_arh.obj" if is_heavy else "res://assets/models/msl_ir.obj"]
	m.material_override = builder.msl_sam_mat
	m.set_instance_shader_parameter("wear_seed", randf())
	m.scale = Vector3(2.45, 2.45, 2.55) if is_heavy else Vector3(1.95, 1.95, 2.08)
	m.position = origin
	world_root.add_child(m)
	VfxPool.safe_look_at(m, origin + init_dir)

	var flame := MeshInstance3D.new()
	flame.mesh = msl_flame_mesh; flame.material_override = msl_flame_mat
	flame.rotation_degrees.x = 90.0
	flame.position = Vector3(0.0, 0.0, 3.45)
	flame.visible = false # Starts UNLIT during mechanical cold-launch mortar ejection!
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(flame)

	var sam_spd_m := float(settings.get_diff_params().get("msl_spd_mul", 0.90)) if (tgt != null and tgt.is_player and not is_player_shot) else 1.0
	var max_s := maxf(680.0, float(sp.get("long_spd", 1380.0))) * sam_spd_m
	var dmg_v := maxf(55.0, float(sp.get("long_dmg", 145.0))) * (1.0 if is_player_shot else 0.72)
	var life_v := maxf(24.0, float(sp.get("long_life", 52.0)))
	var max_g_v := float(sp.get("max_g", 32.0)) if is_player_shot else maxf(20.0, float(sp.get("max_g", 28.0)) * 0.72)
	var boost_v := float(sp.get("boost_s", 6.5 if is_heavy else 4.2))
	var sust_v := float(sp.get("sust_s", 22.0 if is_heavy else 12.0))
	var drag_v := float(sp.get("drag_k", 0.000020 if is_heavy else 0.000032))
	var prox_v := float(sp.get("prox_r", 38.0 if is_heavy else 30.0))
	var loft_v := float(sp.get("loft", 0.18 if is_heavy else 0.04))
	var ej_dur := float(sp.get("eject_delay", 0.68 if lstyle == "vls_cold" else 0.34))
	var ej_spd := float(sp.get("eject_spd", 46.0 if lstyle == "vls_cold" else 60.0))
	var post_spd := (310.0 if lstyle == "vls_cold" else 420.0) * sam_spd_m
	var boost_acc_v := maxf(220.0, (max_s - post_spd) / maxf(1.8, boost_v * 0.66)) * (1.0 if is_player_shot else 0.80)

	var sam_seeker := String(sp.get("seeker_type", "ARH"))
	var sam_prop := String(sp.get("prop_type", "solid"))
	var sam_pit := float(sp.get("pitbull_m", 0.0))
	var sam_eccm := float(sp.get("eccm", 0.72 if is_heavy else 0.62))
	missiles.append({
		"owner": null, "faction": fac,
		"seeker": "IR" if sam_seeker == "IR" else "ARH",
		"guidance": sam_seeker.to_lower(),
		"seeker_type": sam_seeker,
		"prop_type": sam_prop,
		"dry_frac": float(sp.get("dry_frac", 0.60)),
		"tvc_burn": bool(sp.get("tvc_burn", lstyle == "vls_cold")),
		"mach_drag_k": 0.96 if is_heavy else 1.04,
		"induced_k": float(sp.get("induced_k", 0.0056)),
		"pitbull_m": sam_pit, "pitbull": (sam_pit <= 0.0),
		"aspect_ir": "all",
		"flare_irccm": sam_eccm,
		"booster_drop_s": float(sp.get("booster_drop_s", 0.0)), "booster_dropped": false,
		"node": m, "flame": flame, "is_sam": true,
		"is_player_shot": is_player_shot,
		"launch_style": lstyle,
		"eject_t": ej_dur, "eject_dur": ej_dur, "eject_vel": init_dir * ej_spd,
		"ignited": false, "thruster_puffed": false, "ign_flash_t": 0.0,
		"post_ign_spd": post_spd, "target_dir": to_tgt,
		"smoke_alpha": 0.90, "smoke_scale": 1.35 if is_heavy else 1.02,
		"pos": origin, "prev_pos": origin, "dir": init_dir,
		"speed": ej_spd,
		"max_spd": max_s,
		"min_spd": 240.0,
		"boost": boost_v, "boost_total": boost_v,
		"sust": sust_v, "sust_total": sust_v,
		"boost_acc": boost_acc_v,
		"sust_acc": 52.0,
		"drag_k": drag_v,
		"turn_rate": 4.8 if is_heavy else (5.8 if is_player_shot else 3.4),
		"max_g": max_g_v,
		"pn_gain": 4.4,
		"eccm": sam_eccm,
		"prox_r": prox_v,
		"loft": loft_v,
		"target": tgt, "dmg": dmg_v,
		"life": life_v, "age": 0.0,
		"smoke_cd": 0.0, "los_cd": 0.25, "los_loss_t": 0.0,
		"spoofed": false, "notch": 0.0, "clutter": 0.0
	})
	# Dense pressurized catapult mortar gas cloud erupting straight out of the TPK canister mouth!
	vfx.spawn_smoke(origin, 0, 2.2 if lstyle == "vls_cold" else 1.6, 2.8, init_dir * 16.0 + Vector3(3.0, 4.0, 1.5), 2.7)
	vfx.spawn_smoke(origin - init_dir * 2.0, 4, 2.8, 3.2, Vector3(randf_range(-10, 10), 2.5, randf_range(-10, 10)), 2.5)
	if net_mode == "host" and net_friend_id != 0:
		var st_uid: String = (tgt as AircraftSpecs.Jet).uid if (tgt is AircraftSpecs.Jet) else ""
		_rpc_host_fx.rpc_id(net_friend_id, "SAM", fac, st_uid, origin, to_tgt, 1.0 if (is_long or is_heavy) else 0.0)
	var d_cam_sq := origin.distance_squared_to(cam.position)
	if d_cam_sq < 8500.0 * 8500.0:
		var ej_sfx := "sam_cold_launch" if lstyle != "rail_hot" else "missile_eject"
		_play_sfx_bus(ej_sfx, -1.8 if is_player_shot else -9.5, SettingsManager.BUS_WEAPONS, 0.04)


func _drop_bomb(j: AircraftSpecs.Jet, kind: String, gt_target = null) -> bool:
	var is_kab := (kind == "KAB")
	var slot := 3 if is_kab else 4
	var key := "kab" if is_kab else "fab"
	if float(j.cd[slot]) > 0.0 or int(j.ammo[key]) <= 0:
		return false
	var ospec: Dictionary = AircraftSpecs.ORDNANCE_SPECS[key]
	var bprof: Dictionary = AircraftSpecs.get_bomb_profile(j.spec, key)
	j.cd[slot] = float(ospec["cooldown"])
	var rel := _consume_station(j, key)
	var p: Vector3 = rel["pos"] - j.up_vec() * 0.9

	var is_ss := is_kab and String(j.spec.get("kab_id", "")) == "storm_shadow" and String(j.spec.get("id", "")) == "su24m_ua"
	var m: Node3D
	var ss_wl: Node3D = null
	var ss_wr: Node3D = null
	var ss_fl: Node3D = null
	if is_ss:
		var ssd := builder.build_storm_shadow_node(false)
		m = ssd["root"]
		ss_wl = ssd["wing_l"]; ss_wr = ssd["wing_r"]; ss_fl = ssd["flame"]
		m.scale = Vector3.ONE * 1.72
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh_cache["res://assets/models/bomb_kab.obj" if is_kab else "res://assets/models/bomb_fab.obj"]
		mi.material_override = builder.bomb_kab_mat if is_kab else builder.bomb_fab_mat
		var bsc: Vector3 = bprof.get("scale", Vector3.ONE)
		mi.scale = bsc * 2.05
		m = mi
	m.position = p
	world_root.add_child(m)

	var init_vel := j.vel - j.up_vec() * (6.0 if is_kab else 14.0)
	VfxPool.safe_look_at(m, p + (init_vel.normalized() if init_vel.length_squared() > 1.0 else j.forward()))
	var lock_pt: Vector3 = gt_target["pos"] if (is_kab and gt_target != null) else ccip_impact_pos
	bombs.append({
		"owner": j, "faction": j.faction, "kind": kind, "node": m,
		"is_storm_shadow": is_ss,
		"wing_l": ss_wl, "wing_r": ss_wr, "flame": ss_fl,
		"wing_deploy": 0.0, "ss_phase": "drop",
		"pos": p, "vel": init_vel, "age": 0.0, "life": (145.0 if is_ss else (115.0 if is_kab else 65.0)),
		"drag_k": float(bprof["drag_k"]),
		"glide_lift": float(bprof["glide_lift"]),
		"blast_r": float(bprof["blast_r"]),
		"blast_dmg": float(bprof["dmg"]),
		"fx_scale": float(bprof["fx_scale"]),
		"target_gt": gt_target if is_kab else null,
		"target_pos": lock_pt,
		"guided": is_kab and (gt_target != null or ccip_valid),
		"avoid_side": 0.0,
		"smoke_cd": 0.0
	})
	if j.is_player:
		_play_sfx_bus("gear", -7.5, SettingsManager.BUS_WEAPONS, 0.06)
	return true


func _compute_ccip(j: AircraftSpecs.Jet) -> Vector3:
	var key := "kab" if j.selected_wpn == 3 else "fab"
	var bprof := AircraftSpecs.get_bomb_profile(j.spec, key)
	var dk := float(bprof["drag_k"])
	var p := j.pos - j.up_vec() * 2.5
	var v := j.vel - j.up_vec() * 14.0
	var step_dt := 0.10
	ccip_valid = false
	for _s in range(340):
		var rho := clampf(exp(-maxf(0.0, p.y) / 9800.0), 0.25, 1.0)
		var spd := v.length()
		if spd > 1.0:
			v -= (v / spd) * (dk * rho * spd * spd * step_dt)
		v.y -= AircraftSpecs.BOMB_GRAVITY * step_dt
		var nxt := p + v * step_dt
		var sc_cc := WorldBuilder.check_seg_collision(p, nxt, 0.8)
		if bool(sc_cc["hit"]):
			ccip_valid = true
			return Vector3(sc_cc["pos"])
		var gy := maxf(0.0, WorldBuilder.terrain_height(nxt.x, nxt.z))
		if nxt.y <= gy:
			var frac := clampf((p.y - gy) / maxf(0.001, p.y - nxt.y), 0.0, 1.0)
			ccip_valid = true
			return p.lerp(nxt, frac)
		p = nxt
	return p


func _deploy_flares(j: AircraftSpecs.Jet) -> void:
	if j == null or j.state != "flying" or j.flare_cd > 0.0:
		return
	if int(j.ammo["flares"]) <= 0:
		return
	var burst := mini(4, int(j.ammo["flares"]))
	j.ammo["flares"] = int(j.ammo["flares"]) - burst
	j.flare_cd = AircraftSpecs.FLARE_COOLDOWN
	j.chaff_active = 2.6 # Chaff cloud disrupts incoming ARH radar Doppler!

	var fwd := j.forward(); var rgt := j.right_vec(); var up := j.up_vec()
	var spawned_ir := []
	for i in range(burst):
		var s := 1.0 if i % 2 == 0 else -1.0
		var p := j.pos - fwd * 14.0 - up * 1.4
		var vel := j.vel * 0.38 + rgt * (s * randf_range(72.0, 128.0)) - up * randf_range(26.0, 48.0)
		var is_chaff := (i == burst - 1 and burst >= 3)
		var fp := vfx.spawn_flare(p, vel, j, is_chaff, 3.2)
		if not fp.is_empty() and not is_chaff:
			spawned_ir.append(fp)

	if not spawned_ir.is_empty():
		for m in missiles:
			if _missile_targets_jet(m, j) and String(m["seeker"]) == "IR":
				var d: float = (m["pos"] as Vector3).distance_to(j.pos)
				if d < 4000.0:
					# Cutting afterburner + high-G break dramatically increases IR flare success!
					var diff_f := settings.get_diff_params()
					var p_spoof := 0.52
					if not j.afterburner: p_spoof += 0.28
					if absf(j.g_load) > 3.2: p_spoof += 0.16
					if j.is_player: p_spoof *= float(diff_f["flare_bonus"])
					if randf() < clampf(p_spoof, 0.30, 0.96):
						m["spoofed"] = true
						m["target"] = spawned_ir[randi() % spawned_ir.size()]
	if net_mode == "host" and net_friend_id != 0 and not j.is_remote_human:
		_rpc_host_fx.rpc_id(net_friend_id, "FLARE", j.uid, "", j.pos, fwd, 0.0)
	if j.is_player or j.pos.distance_squared_to(cam.position) < 3400.0 * 3400.0:
		_play_sfx_bus("flare", -7.0 if j.is_player else -14.0, SettingsManager.BUS_WEAPONS, 0.08)


# ---------- Active Anti-Aircraft Guns («Зенитки» ZSU-23-4) & SAM Batteries ----------
func _step_ground_defenses(dt: float) -> void:
	if net_mode != "solo" and net_duel_only:
		return
	for gt in ground_targets:
		if not gt["alive"]:
			continue
		var kind := String(gt["kind"])
		if kind != "AAA" and kind != "SAM" and kind != "SHIP":
			continue
		if sam_active and gt == player_sam:
			continue

		var gpos: Vector3 = gt["pos"]
		var gfac := String(gt["faction"])

		# Spin ZSU RPK-2 radar dish
		var rnode = gt.get("radar_node", null)
		if rnode != null and is_instance_valid(rnode):
			(rnode as Node3D).rotate_y(dt * 3.1)
		var fnode = gt.get("flash_node", null)
		if fnode != null and is_instance_valid(fnode) and float(gt["flash_t"]) > 0.0:
			gt["flash_t"] = maxf(0.0, float(gt["flash_t"]) - dt)
			(fnode as Node3D).visible = float(gt["flash_t"]) > 0.0

		if kind == "AAA":
			# Acquire nearest enemy aircraft within 4.7 km with TRUE terrain Line-of-Sight!
			var tgt: AircraftSpecs.Jet = gt["target_jet"]
			if tgt == null or tgt.state != "flying" or gpos.distance_to(tgt.pos) > 4900.0:
				tgt = null
				var best_d := 4700.0
				for j in jets:
					if j.faction != gfac and j.state == "flying":
						var d := gpos.distance_to(j.pos)
						if d < best_d and WorldBuilder.has_terrain_los(gpos + Vector3(0, 6.0, 0), j.pos, 14, 4.0):
							best_d = d; tgt = j
				gt["target_jet"] = tgt
				if tgt != null:
					gt["track_pos"] = tgt.pos

			if tgt == null:
				continue
			var d_t := gpos.distance_to(tgt.pos)
			# Re-check terrain masking occasionally
			if not WorldBuilder.has_terrain_los(gpos + Vector3(0, 6.0, 0), tgt.pos, 12, 4.0):
				gt["target_jet"] = null
				gt["burst_rem"] = 0
				continue

			# Ballistic lead prediction with realistic angular lag (high-G jinking & jinking defeats aim!)
			var proj_spd := 1280.0
			var tof := d_t / proj_spd
			var lag_rate := 3.8
			var raw_lead := tgt.pos + tgt.vel * tof
			gt["track_pos"] = (gt["track_pos"] as Vector3).lerp(raw_lead, 1.0 - exp(-lag_rate * dt))
			var aim_v := ((gt["track_pos"] as Vector3) - (gpos + Vector3(0, 5.5, 0)))
			if aim_v.length_squared() < 1.0:
				continue
			var aim_d := aim_v.normalized()
			var des_yaw := atan2(-aim_d.x, -aim_d.z)
			var des_pitch := clampf(asin(clampf(aim_d.y, -0.1, 0.96)), -0.04, 1.38)
			var cur_yaw := float(gt["yaw"])
			var cur_pitch := float(gt["pitch"])
			var diff_aa := settings.get_diff_params()
			var aa_slew := float(diff_aa["aa_slew"]) if tgt.is_player else 1.0
			var aa_spread := float(diff_aa["aa_spread"]) if tgt.is_player else 1.0
			var aa_cd_m := float(diff_aa["aa_cd"]) if tgt.is_player else 1.0
			var dy := wrapf(des_yaw - cur_yaw, -PI, PI)
			cur_yaw = wrapf(cur_yaw + clampf(dy, -2.1 * aa_slew * dt, 2.1 * aa_slew * dt), -PI, PI)
			cur_pitch = move_toward(cur_pitch, des_pitch, 1.85 * aa_slew * dt)
			gt["yaw"] = cur_yaw; gt["pitch"] = cur_pitch

			var tnode: Node3D = gt["turret_node"]
			var gnode: Node3D = gt["guns_node"]
			if tnode != null and is_instance_valid(tnode):
				tnode.rotation.y = cur_yaw
			if gnode != null and is_instance_valid(gnode):
				gnode.rotation.x = cur_pitch

			# 1. Quad-23mm glowing tracer burst when barrels aligned (< 3.8 km)
			var aligned := absf(dy) < 0.22 and absf(des_pitch - cur_pitch) < 0.22
			gt["burst_pause"] = maxf(0.0, float(gt["burst_pause"]) - dt)
			gt["gun_cd"] = maxf(0.0, float(gt["gun_cd"]) - dt)
			if aligned and d_t < 3850.0:
				if int(gt["burst_rem"]) <= 0 and float(gt["burst_pause"]) <= 0.0:
					gt["burst_rem"] = randi_range(7, 13)
				if int(gt["burst_rem"]) > 0 and float(gt["gun_cd"]) <= 0.0:
					gt["gun_cd"] = 0.082 * aa_cd_m
					gt["burst_rem"] = int(gt["burst_rem"]) - 1
					if int(gt["burst_rem"]) == 0:
						gt["burst_pause"] = randf_range(1.15, 2.05) * aa_cd_m
					var barrel_dir := Vector3(-sin(cur_yaw) * cos(cur_pitch), sin(cur_pitch), -cos(cur_yaw) * cos(cur_pitch)).normalized()
					var disp := (0.028 * aa_spread) if tgt.is_player else 0.036
					var shot_d := (barrel_dir + Vector3(randf_range(-disp, disp), randf_range(-disp, disp), randf_range(-disp, disp))).normalized()
					var muzzles: Array = gt["muzzles"]
					var bi := int(gt["barrel_idx"]) % muzzles.size()
					gt["barrel_idx"] = bi + 1
					var moff: Array = muzzles[bi]
					var muzzle_w := gnode.to_global(Vector3(float(moff[0]), float(moff[1]), float(moff[2]))) if (gnode != null and is_instance_valid(gnode)) else (gpos + Vector3(0, 6.0, 0))
					vfx.spawn_bullet(muzzle_w, shot_d * proj_spd, gfac, 10.5, 3.1, null, true)
					if fnode != null and is_instance_valid(fnode):
						(fnode as Node3D).visible = true
						gt["flash_t"] = 0.045
					if gpos.distance_squared_to(cam.position) < 3400.0 * 3400.0:
						_play_sfx_bus("cannon", -15.5, SettingsManager.BUS_ENV, 0.12)

			# 2. Medium-altitude 57mm/85mm Flak Airburst shell (iconic War Thunder black-orange puffs!)
			gt["flak_cd"] = float(gt["flak_cd"]) - dt
			if d_t > 850.0 and d_t < 4600.0 and float(gt["flak_cd"]) <= 0.0:
				gt["flak_cd"] = randf_range(2.6, 4.6) * aa_cd_m
				var scatter := (88.0 if absf(tgt.g_load) > 3.2 else 52.0) * aa_spread
				var burst_p: Vector3 = raw_lead + Vector3(randf_range(-scatter, scatter), randf_range(-scatter * 0.6, scatter * 0.6), randf_range(-scatter, scatter))
				burst_p.y = maxf(burst_p.y, WorldBuilder.terrain_height(burst_p.x, burst_p.z) + 28.0)
				vfx.spawn_flak_burst(burst_p, randf_range(1.15, 1.65))
				var d_cam := burst_p.distance_to(cam.position)
				if d_cam < 3200.0:
					_play_sfx_bus("explosion", lerpf(-20.0, -7.5, 1.0 - d_cam / 3200.0), SettingsManager.BUS_ENV, 0.18)
				if burst_p.distance_to(tgt.pos) < 58.0:
					var shrap_dmg := lerpf(18.0, 5.0, burst_p.distance_to(tgt.pos) / 58.0)
					_damage_jet(tgt, shrap_dmg, burst_p)
					if tgt.is_player:
						shake_mag = maxf(shake_mag, 0.36)
		else:
			# Real-world 1:1 AI SAM Battery — spins radar, tracks w/ turret, cold-launches & depletes physical missiles!
			var srnode = gt.get("radar_node", null)
			if srnode != null and is_instance_valid(srnode):
				(srnode as Node3D).rotation.y += dt * 1.85
			gt["sam_cd"] = float(gt["sam_cd"]) - dt
			var ai_sp: Dictionary = gt.get("sam_spec", {})
			var tgt_j: AircraftSpecs.Jet = null
			var ai_range := minf(22000.0, float(ai_sp.get("long_km", 28.0)) * 480.0)
			var best_d := ai_range
			for j in jets:
				if j.faction != gfac and j.state == "flying":
					if _is_low_masked(j): continue
					var det_r := ai_range * pow(AircraftSpecs.effective_rcs(j), 1.15)
					var d := gpos.distance_to(j.pos)
					if d < det_r and d < best_d:
						if WorldBuilder.has_terrain_los(gpos + Vector3(0, 8.0, 0), j.pos, 16, 5.0):
							best_d = d; tgt_j = j
			if tgt_j != null:
				var aim_d := (tgt_j.pos - gpos).normalized()
				var des_yaw := atan2(-aim_d.x, -aim_d.z)
				var dy := wrapf(des_yaw - float(gt["yaw"]), -PI, PI)
				gt["yaw"] = wrapf(float(gt["yaw"]) + clampf(dy, -1.2 * dt, 1.2 * dt), -PI, PI)
				var tnode: Node3D = gt["turret_node"]
				if tnode != null and is_instance_valid(tnode):
					tnode.rotation.y = float(gt["yaw"]) - float(gt.get("hull_yaw", 0.0))
				if float(gt["sam_cd"]) <= 0.0 and absf(dy) < 0.45:
					var dp_s := settings.get_diff_params()
					var max_inc := int(dp_s.get("max_inc_msl", 2))
					var allow_fire := true
					if tgt_j.is_player:
						if match_time < 10.0 or _count_incoming_missiles(tgt_j) >= max_inc:
							allow_fire = false
					if allow_fire:
						var sam_cd_m := float(dp_s["sam_cd"]) if tgt_j.is_player else 1.0
						gt["sam_cd"] = randf_range(15.5, 22.0) * sam_cd_m
						var max_l_ai := maxi(1, int(ai_sp.get("long_ammo", 4)))
						var ai_rem := int(gt.get("ai_ammo", max_l_ai))
						if ai_rem <= 0: ai_rem = max_l_ai
						ai_rem -= 1
						gt["ai_ammo"] = ai_rem
						var pop_ai := GroundBuilder.pop_sam_launch_slot(gt, true, ai_rem, gpos + Vector3(0, 12.0, 0), Vector3.UP)
						GroundBuilder.sync_sam_visual_ammo(gt, ai_rem, 0)
						_launch_sam_missile(pop_ai["pos"], gfac, tgt_j, true, false, pop_ai["dir"], ai_sp)
					else:
						gt["sam_cd"] = 2.0
			elif float(gt["sam_cd"]) <= 0.0:
				gt["sam_cd"] = 1.2


# ---------- Swept Segment Bullet Collisions (Zero Tunneling!) ----------
func _step_bullets(dt: float) -> void:
	const JET_HIT_R_SQ := 21.0 * 21.0 # realistic aircraft wingspan radius (swept along segment!)
	const GND_HIT_R_SQ := 32.0 * 32.0
	for b in vfx.bullet_pool:
		if not b["active"]:
			continue
		var prev: Vector3 = b["pos"]
		var nxt := prev + (b["vel"] as Vector3) * dt
		b["prev_pos"] = prev
		b["pos"] = nxt
		(b["node"] as Node3D).position = nxt
		b["life"] = float(b["life"]) - dt
		var bfac := String(b["faction"])
		var hit := false

		for j in jets:
			if j.faction != bfac and j.state == "flying":
				if VfxPool.seg_point_dist_sq(prev, nxt, j.pos) <= JET_HIT_R_SQ:
					_damage_jet(j, float(b["dmg"]), prev.lerp(nxt, 0.5))
					vfx.spawn_debris(j.pos, j.vel, 3, true)
					hit = true; break
		if not hit and not bool(b["is_aa"]):
			for gt in ground_targets:
				if gt["alive"] and String(gt["faction"]) != bfac:
					var g_hr := float(gt.get("hit_radius", 32.0))
					if VfxPool.seg_point_dist_sq(prev, nxt, gt["pos"]) <= g_hr * g_hr:
						_damage_ground_target(gt, float(b["dmg"]) * 1.45, bfac)
						vfx.spawn_debris(gt["pos"], Vector3(0, 35, 0), 3, true)
						hit = true; break
		if not hit:
			var sc_b := WorldBuilder.check_seg_collision(prev, nxt, 0.45)
			if bool(sc_b["hit"]):
				var hp_b := Vector3(sc_b["pos"])
				vfx.spawn_smoke(hp_b + Vector3(0, 0.8, 0), 4, 0.72, 0.65, Vector3(0, 6, 0), 1.45)
				vfx.spawn_debris(hp_b, Vector3(0, 18, 0), 2, true)
				hit = true
		if not hit and nxt.y <= WorldBuilder.terrain_height(nxt.x, nxt.z):
			vfx.spawn_smoke(nxt + Vector3(0, 1.5, 0), 4, 0.85, 0.7, Vector3(0, 8, 0), 1.6)
			hit = true
		if hit or float(b["life"]) <= 0.0:
			b["active"] = false
			(b["node"] as Node3D).visible = false


# ---------- 3-Stage Proportional Navigation Missiles ----------
func _step_missiles(dt: float) -> void:
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		m["age"] = float(m["age"]) + dt
		m["life"] = float(m["life"]) - dt
		var mpos: Vector3 = m["pos"]
		m["prev_pos"] = mpos
		var tgt = m["target"]

		if tgt is AircraftSpecs.Jet and (tgt.state == "dead" or tgt.state == "dying"):
			m["target"] = null; tgt = null
		elif tgt is Dictionary and (not bool(tgt.get("active", false)) or float(tgt.get("life", 0.0)) <= 0.0):
			m["target"] = null; tgt = null

		var is_sam_m := bool(m.get("is_sam", false))
		var ej_dur_m := float(m.get("eject_dur", 0.5 if is_sam_m else 0.2))
		var ej_t_pre := float(m.get("eject_t", 0.0))
		var age_m := float(m["age"])
		var allow_spoof := (ej_t_pre <= 0.0) and (age_m >= ej_dur_m + (2.2 if is_sam_m else 0.45))

		# Countermeasures (ECCM-aware IR flare rejection, SARH radar illumination check, notch & clutter!)
		# NEVER drop lock inside the ground launch canister / during cold-launch ejection or initial climb!
		var gmode := String(m.get("guidance", "ir" if String(m["seeker"]) == "IR" else "arh"))
		var eccm := float(m.get("eccm", 0.55))
		if allow_spoof and not bool(m["spoofed"]) and tgt is AircraftSpecs.Jet and tgt.state == "flying":
			var jt: AircraftSpecs.Jet = tgt
			var tgt_rcs := AircraftSpecs.effective_rcs(jt)
			if gmode == "sarh":
				var ow = m.get("owner", null)
				if ow == null or not (ow is AircraftSpecs.Jet) or ow.state != "flying":
					m["spoofed"] = true; m["target"] = null; tgt = null
				else:
					var ow_j: AircraftSpecs.Jet = ow as AircraftSpecs.Jet
					var ow_to_t: Vector3 = (jt.pos - ow_j.pos).normalized()
					if ow_j.forward().dot(ow_to_t) < 0.42:
						m["notch"] = float(m["notch"]) + dt * 1.65
						if float(m["notch"]) >= 0.85:
							m["spoofed"] = true; m["target"] = null; tgt = null
			var seeker_up := String(m.get("seeker_type", String(m["seeker"])))
			if not bool(m["spoofed"]) and seeker_up == "IR":
				var irccm := float(m.get("flare_irccm", eccm))
				var flare_r := lerpf(420.0, 200.0, irccm)
				# Rear-aspect IR (R-60M) is weaker frontally and more easily decoyed; modern IIR (AIM-9X/IRIS-T) resists flares!
				var aspect_m := 1.0
				if String(m.get("aspect_ir", "all")) == "rear":
					var t_fwd := jt.forward()
					var rear_cos := (mpos - jt.pos).normalized().dot(-t_fwd)
					aspect_m = lerpf(0.55, 1.15, clampf((rear_cos + 0.3) / 1.3, 0.0, 1.0))
				var heat_m := 0.62 if jt.afterburner else (1.35 if jt.throttle < 0.45 else 1.05)
				var spoof_p := clampf((1.0 - irccm * 0.86) * heat_m * (2.0 - aspect_m) * dt * 4.8, 0.015, 0.90)
				for fl in vfx.flare_pool:
					if fl["active"] and not bool(fl["is_chaff"]) and fl["owner"] == jt and mpos.distance_squared_to(fl["pos"]) < flare_r * flare_r:
						if randf() < spoof_p:
							m["spoofed"] = true; m["target"] = fl; tgt = fl; break
			elif not bool(m["spoofed"]) and seeker_up in ["CLOS", "CMD"]:
				# Command / Beam-riding CLOS (Pantsir / Tunguska / Osa / ADATS / Tor): immune to chaff/flares, only defeated by terrain LOS loss!
				m["los_cd"] = float(m["los_cd"]) - dt
				if float(m["los_cd"]) <= 0.0:
					m["los_cd"] = 0.25
					if not WorldBuilder.has_terrain_los(mpos, jt.pos, 10, 4.0):
						m["los_loss_t"] = float(m.get("los_loss_t", 0.0)) + 0.25
						if float(m["los_loss_t"]) >= 1.15:
							m["spoofed"] = true; m["target"] = null; tgt = null
					else:
						m["los_loss_t"] = 0.0
			elif not bool(m["spoofed"]):
				# SARH requires continuous shooter illumination within radar gimbal (< 68 deg)
				if seeker_up == "SARH" and m.get("owner") is AircraftSpecs.Jet:
					var sh_j: AircraftSpecs.Jet = m["owner"]
					if sh_j == null or sh_j.state != "flying" or sh_j.forward().dot((jt.pos - sh_j.pos).normalized()) < 0.37:
						m["spoofed"] = true; m["target"] = null; tgt = null
				if not bool(m["spoofed"]):
					# ARH Pitbull handoff check
					var pit_m := float(m.get("pitbull_m", 0.0))
					if pit_m > 0.0 and not bool(m.get("pitbull", false)) and mpos.distance_to(jt.pos) <= pit_m:
						m["pitbull"] = true
					m["los_cd"] = float(m["los_cd"]) - dt
					if float(m["los_cd"]) <= 0.0:
						m["los_cd"] = 0.25
						if not WorldBuilder.has_terrain_los(mpos, jt.pos, 10, 4.0):
							if is_sam_m:
								m["los_loss_t"] = float(m.get("los_loss_t", 0.0)) + 0.25
								if float(m["los_loss_t"]) >= 1.25:
									m["spoofed"] = true; m["target"] = null; tgt = null
							else:
								m["los_loss_t"] = float(m.get("los_loss_t", 0.0)) + 0.25
								if float(m["los_loss_t"]) >= 0.50:
									m["spoofed"] = true; m["target"] = null; tgt = null
						else:
							m["los_loss_t"] = 0.0
					if not bool(m["spoofed"]):
						var agl := jt.pos.y - maxf(0.0, WorldBuilder.terrain_height(jt.pos.x, jt.pos.z))
						var clutter_h := 95.0 if (is_sam_m and bool(m.get("is_player_shot", false))) else 180.0
						if (is_sam_m and agl < clutter_h) or (not is_sam_m and agl < 175.0 and mpos.distance_to(jt.pos) < 8200.0):
							m["clutter"] = float(m["clutter"]) + dt
							var cl_lim := (0.48 if (is_sam_m or tgt_rcs < 0.72) else 0.58) * (0.75 + eccm * 0.5)
							if float(m["clutter"]) >= cl_lim:
								m["spoofed"] = true; m["target"] = null; tgt = null
						else:
							m["clutter"] = maxf(0.0, float(m["clutter"]) - dt * 0.85)
					if not bool(m["spoofed"]):
						var inc_dir := (jt.pos - mpos).normalized()
						var vel_dir := jt.vel.normalized() if jt.speed > 20.0 else jt.forward()
						var chaff_on := jt.chaff_active > 0.0
						var beam_lim := (0.28 if jt.is_player else 0.18) if chaff_on else (0.19 if jt.is_player else 0.08)
						var beaming := absf(vel_dir.dot(inc_dir)) < beam_lim
						var notch_ok := (beaming and (chaff_on or (jt.is_player and absf(jt.g_load) > 3.6) or (not jt.is_player and absf(jt.g_load) > 7.2 and tgt_rcs < 0.65)))
						if notch_ok and mpos.distance_to(jt.pos) < 8800.0:
							var rate_m := (1.45 if chaff_on else 0.75) * (1.20 - eccm * 0.55)
							m["notch"] = float(m["notch"]) + dt * rate_m
							var n_lim := (0.38 if jt.is_player else 0.55) if tgt_rcs < 0.72 else (0.68 if jt.is_player else 0.95)
							if float(m["notch"]) >= n_lim:
								m["spoofed"] = true; m["target"] = null; tgt = null
						else:
							m["notch"] = maxf(0.0, float(m["notch"]) - dt * 0.75)

		# PHASE 1: Realistic Mechanical Cold-Launch / Pneumatic Ejection BEFORE Rocket Motor Ignition!
		var ej_t := float(m.get("eject_t", 0.0))
		if ej_t > 0.0:
			ej_t = maxf(0.0, ej_t - dt)
			m["eject_t"] = ej_t
			var lstyle := String(m.get("launch_style", "rail"))
			var evel: Vector3 = m.get("eject_vel", Vector3(m["dir"]) * 48.0)
			evel.y -= 9.81 * dt # Real gravity deceleration during unlit ballistic coast!
			m["eject_vel"] = evel
			var nxt_e := mpos + evel * dt
			var cur_d: Vector3 = m["dir"]
			var t_dir: Vector3 = m.get("target_dir", cur_d)
			if tgt is AircraftSpecs.Jet:
				t_dir = ((tgt.pos - nxt_e).normalized() + Vector3(0.0, 0.14, 0.0)).normalized()
			elif tgt is Dictionary:
				t_dir = (Vector3(tgt["pos"]) - nxt_e).normalized()
			if lstyle == "vls_cold":
				# Iconic S-400 / S-300 / Tor-M2 mid-air gas-dynamic pitch-over maneuver right before motor ignites!
				var ej_frac := 1.0 - (ej_t / maxf(0.05, float(m.get("eject_dur", 0.68))))
				if ej_frac > 0.48:
					if not bool(m.get("thruster_puffed", false)):
						m["thruster_puffed"] = true
						var side_p := (cur_d - t_dir).normalized()
						vfx.spawn_smoke(nxt_e + cur_d * 3.8, 0, 0.72, 0.95, side_p * 26.0, 1.9)
					var pitch_a := clampf((ej_frac - 0.48) / 0.52, 0.0, 1.0)
					cur_d = Vector3.UP.slerp(t_dir, pitch_a * 0.76).normalized()
					m["dir"] = cur_d
			elif lstyle == "slant_cold":
				var ej_f2 := 1.0 - (ej_t / maxf(0.05, float(m.get("eject_dur", 0.36))))
				if ej_f2 > 0.45:
					cur_d = cur_d.slerp(t_dir, dt * 3.6).normalized()
					m["dir"] = cur_d
			elif lstyle == "drop":
				cur_d = (cur_d + Vector3(0.0, -0.05 * dt, 0.0)).normalized()
				m["dir"] = cur_d
			m["smoke_cd"] = float(m["smoke_cd"]) - dt
			if float(m["smoke_cd"]) <= 0.0:
				m["smoke_cd"] = 0.065
				vfx.spawn_smoke(nxt_e - cur_d * 2.8, 2, 0.55 if bool(m["is_sam"]) else 0.32, 0.9, Vector3(0, 2.5, 0), 1.65)
			m["pos"] = nxt_e
			var mn_e: Node3D = m["node"]
			mn_e.position = nxt_e
			VfxPool.safe_look_at(mn_e, nxt_e + cur_d)
			var fl_e: Node3D = m["flame"]
			if fl_e and is_instance_valid(fl_e):
				fl_e.visible = false
			if ej_t <= 0.0 and not bool(m.get("ignited", false)):
				# PHASE 2: REALISTIC MID-AIR SOLID ROCKET MOTOR IGNITION (soft billowing exhaust, zero faceted ball!)
				m["ignited"] = true
				m["ign_flash_t"] = 0.16
				m["speed"] = maxf(float(m.get("post_ign_spd", 320.0)), evel.length())
				var tail_p := nxt_e - cur_d * (3.6 if bool(m["is_sam"]) else 2.4)
				vfx.spawn_smoke(tail_p, 0, 1.35 if bool(m["is_sam"]) else 0.78, 2.4, -cur_d * 24.0 + Vector3(0, 2.2, 0), 2.15)
				vfx.spawn_smoke(tail_p - cur_d * 2.2, 2, 1.15 if bool(m["is_sam"]) else 0.62, 1.15, -cur_d * 34.0, 1.95)
				if fl_e and is_instance_valid(fl_e):
					fl_e.visible = true
					fl_e.scale = Vector3(0.95, 1.25, 0.95)
				if nxt_e.distance_squared_to(cam.position) < 9500.0 * 9500.0:
					var is_ps := bool(m.get("is_player_shot", false))
					_play_sfx_bus("missile_ignite", -1.2 if is_ps else -8.5, SettingsManager.BUS_WEAPONS, 0.06)
					if is_ps and bool(m["is_sam"]):
						shake_mag = maxf(shake_mag, 0.26)
			continue

		if float(m.get("ign_flash_t", 0.0)) > 0.0:
			m["ign_flash_t"] = maxf(0.0, float(m["ign_flash_t"]) - dt)

		var old_dir: Vector3 = m["dir"]
		var spd := float(m["speed"])
		var m_rho := clampf(exp(-maxf(0.0, mpos.y) / 8500.0), 0.08, 1.0)
		var q_norm := clampf((m_rho * spd * spd) / (380.0 * 380.0), 0.12, 1.35)
		var motor_lit := (float(m["boost"]) > 0.0 or float(m["sust"]) > 0.0)
		var has_tvc_m := bool(m.get("tvc_burn", false)) and motor_lit
		var in_tvc_turn := (is_sam_m and age_m < ej_dur_m + 3.2) or has_tvc_m
		if tgt != null and age_m > 0.14:
			var tpos: Vector3 = tgt.pos if tgt is AircraftSpecs.Jet else tgt["pos"]
			var tvel: Vector3 = tgt.vel if tgt is AircraftSpecs.Jet else tgt["vel"]
			var r_vec := tpos - mpos
			var dist := maxf(1.0, r_vec.length())
			var los_dir := r_vec / dist
			var in_grace := (age_m < ej_dur_m + (5.2 if is_sam_m else 1.05))
			var min_gimbal := -0.15 if is_sam_m else 0.12
			if not in_grace and old_dir.dot(los_dir) < min_gimbal and not bool(m["spoofed"]):
				m["target"] = null; tgt = null
			else:
				var max_g := float(m["max_g"])
				if tgt is AircraftSpecs.Jet and tgt.is_player:
					max_g *= float(settings.get_diff_params()["msl_g"])
				if tgt is AircraftSpecs.Jet and String(m["seeker"]) == "ARH" and AircraftSpecs.effective_rcs(tgt) < 0.70:
					max_g *= 0.80
				var avail_g := max_g * clampf(q_norm, 0.16, 1.0)
				if has_tvc_m:
					avail_g = maxf(avail_g, max_g * 0.78)
				var max_turn_rad := minf(float(m["turn_rate"]) * clampf(q_norm, 0.35, 1.25), (avail_g * 9.81) / maxf(80.0, spd))
				if is_sam_m and age_m < ej_dur_m + 3.2:
					max_turn_rad = maxf(max_turn_rad, 3.0)

				# 2-iteration predictive ballistic lead-intercept vector
				var eff_spd := maxf(260.0, spd)
				var t_go1 := clampf(dist / maxf(260.0, eff_spd + maxf(0.0, -tvel.dot(los_dir))), 0.0, 26.0)
				var pred1 := tpos + tvel * (t_go1 * 0.94)
				var t_go2 := clampf(pred1.distance_to(mpos) / eff_spd, 0.0, 26.0)
				var pred_pt := tpos + tvel * (t_go2 * 0.96)
				var lead_dir := (pred_pt - mpos).normalized()

				# Realistic BVR Lofting (climb into thin air on long >14 km shots, pull cleanly down in terminal!)
				var loft_k := float(m.get("loft", 0.0))
				var loft_y := 0.0
				var loft_min_d := 14000.0 if is_sam_m else 10500.0
				if loft_k > 0.02 and dist > loft_min_d and mpos.y < 13500.0 and age_m < 14.0:
					loft_y = clampf((dist - loft_min_d) / 18000.0, 0.0, 1.0) * loft_k * 0.85

				var des_dir := lead_dir
				var align := old_dir.dot(lead_dir)
				if align < 0.86 or (is_sam_m and age_m < ej_dur_m + 3.8):
					# Direct command-datalink turnover straight onto predictive intercept heading (zero 90-deg dead-zone!)
					des_dir = (lead_dir + Vector3(0.0, loft_y, 0.0)).normalized()
				else:
					# True Velocity-Normal Augmented PN: omega x old_dir (always normal to missile velocity, zero stall!)
					var mvel := old_dir * spd
					var rel_v := tvel - mvel
					var omega := r_vec.cross(rel_v) / maxf(80.0, dist * dist)
					var v_close := maxf(180.0, -rel_v.dot(los_dir))
					var pn_gain := float(m.get("pn_gain", 4.2))
					var pn_acc := omega.cross(old_dir) * (pn_gain * v_close)
					var pn_dir := (mvel + pn_acc * dt).normalized() if pn_acc.length_squared() > 0.25 else lead_dir
					# Close-in pure lead blend ensures razor-sharp center-mass hits on fast crossing jets
					var lead_w := 0.35 if dist > 1200.0 else 0.22
					des_dir = (pn_dir.lerp(lead_dir, lead_w) + Vector3(0.0, loft_y * 0.45, 0.0)).normalized()

				# Ground-clearance safety during low off-axis SAM turnover
				if is_sam_m and age_m < ej_dur_m + 4.0:
					var gnd_clr := maxf(0.0, WorldBuilder.terrain_height(mpos.x, mpos.z)) + 90.0
					if mpos.y < gnd_clr:
						des_dir = Vector3(des_dir.x, maxf(des_dir.y, 0.14), des_dir.z).normalized()

				var ang := acos(clampf(old_dir.dot(des_dir), -1.0, 1.0))
				if ang > 0.0005:
					var frac := minf(1.0, (max_turn_rad * dt) / ang)
					if frac >= 0.999:
						m["dir"] = des_dir
					elif ang < 0.025:
						m["dir"] = old_dir.lerp(des_dir, frac).normalized()
					elif ang > PI - 0.025:
						var perp_ax := old_dir.cross(Vector3.UP if absf(old_dir.y) < 0.9 else Vector3.RIGHT).normalized()
						m["dir"] = old_dir.rotated(perp_ax, max_turn_rad * dt).normalized()
					else:
						m["dir"] = old_dir.slerp(des_dir, frac).normalized()
		elif is_sam_m and bool(m.get("is_player_shot", false)) and not bool(m["spoofed"]) and sam_active and not sam_radar_on and player_sam != null:
			# Authentic SACLOS optical beam-riding when player shoots in silent radar-off ambush mode!
			var s_orig: Vector3 = Vector3(player_sam["pos"]) + Vector3(0.0, 12.5, 0.0)
			var s_aim := Vector3(-sin(sam_yaw) * cos(sam_pitch), sin(sam_pitch), -cos(sam_yaw) * cos(sam_pitch)).normalized()
			var rng_along := clampf((mpos - s_orig).length() + 480.0, 600.0, 32000.0)
			var beam_pt := s_orig + s_aim * rng_along
			var b_dir := (beam_pt - mpos).normalized()
			var b_ang := acos(clampf(old_dir.dot(b_dir), -1.0, 1.0))
			if b_ang > 0.0005:
				var b_rate := 2.8 if in_tvc_turn else 2.1
				var b_frac := minf(1.0, (b_rate * dt) / b_ang)
				if b_frac >= 0.999:
					m["dir"] = b_dir
				elif b_ang < 0.025:
					m["dir"] = old_dir.lerp(b_dir, b_frac).normalized()
				elif b_ang > PI - 0.025:
					var bp_ax := old_dir.cross(Vector3.UP if absf(old_dir.y) < 0.9 else Vector3.RIGHT).normalized()
					m["dir"] = old_dir.rotated(bp_ax, b_rate * dt).normalized()
				else:
					m["dir"] = old_dir.slerp(b_dir, b_frac).normalized()

		# 1:1 Propulsion, Mach Wave Drag, Propellant Burn Mass & G^2 Induced Bleed!
		var cur_dir: Vector3 = m["dir"]
		var prop_type := String(m.get("prop_type", "solid"))
		if prop_type == "two_stage_dart" and not bool(m.get("booster_dropped", false)):
			var bdrop_s := float(m.get("booster_drop_s", 2.2))
			if age_m >= ej_dur_m + bdrop_s:
				m["booster_dropped"] = true
				m["drag_k"] = float(m["drag_k"]) * 0.42
				m["smoke_alpha"] = 0.08
				vfx.spawn_smoke(mpos - cur_dir * 3.0, 0, 1.15, 1.4, -cur_dir * 18.0, 1.8)

		var turn_ang := acos(clampf(old_dir.dot(cur_dir), -1.0, 1.0))
		var pulled_g := clampf((turn_ang / maxf(0.001, dt)) * spd / 9.81, 0.0, 60.0)
		var ind_k := float(m.get("induced_k", 0.006))
		var induced_bleed := ind_k * (pulled_g * pulled_g) / maxf(0.25, q_norm) * dt
		var a_snd := lerpf(340.3, 295.1, clampf(mpos.y / 11000.0, 0.0, 1.0))
		var m_mach := spd / a_snd
		var cd_mach := 1.0
		if m_mach >= 0.85 and m_mach < 1.12:
			cd_mach = lerpf(1.0, 2.35, (m_mach - 0.85) / 0.27)
		elif m_mach >= 1.12:
			cd_mach = lerpf(2.35, 1.18, clampf((m_mach - 1.12) / 2.2, 0.0, 1.0))
		var aero_drag := float(m["drag_k"]) * float(m.get("mach_drag_k", 1.0)) * cd_mach * m_rho * spd * spd * dt
		var grav_path := 9.81 * cur_dir.y * dt

		var tot_burn := maxf(0.1, float(m.get("boost_total", 3.0)) + float(m.get("sust_total", 4.0)))
		var rem_burn := maxf(0.0, float(m["boost"]) + float(m["sust"]))
		var mass_r := lerpf(float(m.get("dry_frac", 0.62)), 1.0, clampf(rem_burn / tot_burn, 0.0, 1.0))

		var flame: Node3D = m["flame"]
		var stage := 0 # 0=coast, 1=sustainer, 2=boost
		if float(m["boost"]) > 0.0:
			stage = 2
			m["boost"] = maxf(0.0, float(m["boost"]) - dt)
			spd = minf(float(m["max_spd"]), spd + (float(m["boost_acc"]) / mass_r) * dt - aero_drag * 0.45 - induced_bleed * 0.55 - grav_path)
			if flame and is_instance_valid(flame):
				var fmul := 1.0 + float(m.get("ign_flash_t", 0.0)) * 1.4
				flame.visible = true; flame.scale = Vector3(0.68 * fmul, 1.05 * randf_range(0.92, 1.14) * fmul, 0.68 * fmul)
		elif float(m["sust"]) > 0.0:
			stage = 1
			m["sust"] = maxf(0.0, float(m["sust"]) - dt)
			var sust_mul := clampf(m_rho, 0.25, 1.0) if prop_type == "ramjet" else 1.0
			spd = clampf(spd + ((float(m["sust_acc"]) * sust_mul) / mass_r) * dt - aero_drag * 0.72 - induced_bleed * 0.75 - grav_path, float(m["min_spd"]), float(m["max_spd"]))
			if flame and is_instance_valid(flame):
				flame.visible = true; flame.scale = Vector3(0.65, randf_range(0.75, 1.05), 0.65)
		else:
			spd = maxf(float(m["min_spd"]), spd - aero_drag - induced_bleed - grav_path)
			if flame and is_instance_valid(flame):
				flame.visible = false
		m["speed"] = spd

		var nxt := mpos + cur_dir * spd * dt
		# Slight gravity droop when burned out and unguided
		if stage == 0 and tgt == null:
			nxt.y -= 14.0 * dt
		m["pos"] = nxt
		var mn: Node3D = m["node"]
		mn.position = nxt
		VfxPool.safe_look_at(mn, nxt + cur_dir)

		# Distinct per-missile motor smoke trail (smokeless AIM-9X/AIM-120D vs heavy R-27ER/Phoenix plume!)
		m["smoke_cd"] = float(m["smoke_cd"]) - dt
		var s_alpha := float(m.get("smoke_alpha", 0.65))
		var s_sc := float(m.get("smoke_scale", 1.0))
		if stage > 0 and float(m["smoke_cd"]) <= 0.0:
			var is_smokeless := s_alpha < 0.34
			m["smoke_cd"] = (0.068 if is_smokeless else 0.032) if stage == 2 else 0.088
			var st_style := 2 if (is_smokeless or stage == 1) else 0
			vfx.spawn_smoke(nxt - cur_dir * 6.0, st_style, (0.95 if stage == 2 else 0.55) * s_sc, (1.95 if not is_smokeless else 0.78), Vector3.ZERO, 2.2)

		# Swept proximity fuse detonation (zero tunneling, zero phantom 115m hits!)
		var prox_r := float(m["prox_r"])
		var prox_sq := prox_r * prox_r
		var boom := false
		if not bool(m["spoofed"]) and float(m["age"]) > 0.22:
			for j in jets:
				if j.faction != String(m["faction"]) and j.state == "flying":
					var d_sq := VfxPool.seg_point_dist_sq(mpos, nxt, j.pos)
					if d_sq <= prox_sq:
						var falloff := clampf(1.0 - (sqrt(d_sq) / prox_r) * 0.42, 0.58, 1.0)
						_spawn_expl_with_sfx(nxt, 1.9, true, false, false)
						_damage_jet(j, float(m["dmg"]) * falloff, nxt)
						boom = true; break
		elif tgt is Dictionary and bool(tgt.get("active", false)):
			if VfxPool.seg_point_dist_sq(mpos, nxt, tgt["pos"]) <= 38.0 * 38.0:
				_spawn_expl_with_sfx(nxt, 0.95, false, false, false)
				boom = true

		var hit_struct := false
		if not boom and age_m > (ej_dur_m + 0.42):
			var sc_m := WorldBuilder.check_seg_collision(mpos, nxt, 1.2)
			if bool(sc_m["hit"]):
				nxt = Vector3(sc_m["pos"])
				_spawn_expl_with_sfx(nxt, 1.45, false, false, false)
				vfx.spawn_debris(nxt, Vector3(0, 28, 0), 5, true)
				hit_struct = true
				boom = true
		var hit_gnd := (not hit_struct) and (nxt.y <= maxf(0.0, WorldBuilder.terrain_height(nxt.x, nxt.z)))
		if hit_gnd and not boom:
			_spawn_expl_with_sfx(nxt, 1.35, false, true, false)
			boom = true
		if boom or float(m["life"]) <= 0.0 or (stage == 0 and spd <= float(m["min_spd"]) + 5.0):
			mn.queue_free()
			missiles.remove_at(i)


func _step_bombs(dt: float) -> void:
	for i in range(bombs.size() - 1, -1, -1):
		var bm: Dictionary = bombs[i]
		bm["age"] = float(bm["age"]) + dt
		bm["life"] = float(bm["life"]) - dt
		var bpos: Vector3 = bm["pos"]
		var bvel: Vector3 = bm["vel"]
		var is_kab := String(bm["kind"]) == "KAB"

		# Realistic aerodynamic bomb drag + glide-fin guidance for JDAM / Paveway / KAB!
		var b_rho := clampf(exp(-maxf(0.0, bpos.y) / 9800.0), 0.25, 1.0)
		var dk := float(bm.get("drag_k", 0.00024))
		var bspd0 := bvel.length()
		if bspd0 > 1.0:
			bvel -= (bvel / bspd0) * (dk * b_rho * bspd0 * bspd0 * dt)
		bvel.y -= AircraftSpecs.BOMB_GRAVITY * dt

		var is_ss := bool(bm.get("is_storm_shadow", false))
		if is_ss:
			var w_dep := clampf((float(bm["age"]) - 0.08) / 0.45, 0.0, 1.0)
			bm["wing_deploy"] = w_dep
			var s_wl = bm.get("wing_l", null); var s_wr = bm.get("wing_r", null); var s_fl = bm.get("flame", null)
			if s_wl != null and is_instance_valid(s_wl): (s_wl as Node3D).rotation_degrees.y = lerpf(72.0, 0.0, w_dep)
			if s_wr != null and is_instance_valid(s_wr): (s_wr as Node3D).rotation_degrees.y = lerpf(-72.0, 0.0, w_dep)
			if s_fl != null and is_instance_valid(s_fl): (s_fl as Node3D).visible = float(bm["age"]) >= 0.45

		if is_kab and bool(bm["guided"]) and float(bm["age"]) > 0.14:
			var tpos: Vector3 = bm["target_pos"]
			if bm["target_gt"] != null and bool(bm["target_gt"]["alive"]):
				tpos = bm["target_gt"]["pos"]
				bm["target_pos"] = tpos
			bvel.y += AircraftSpecs.BOMB_GRAVITY * dt
			var to_vec := tpos - bpos
			var hvec := Vector3(to_vec.x, 0.0, to_vec.z)
			var hdist := hvec.length()
			var hdir := (hvec / hdist) if hdist > 1.0 else Vector3(bvel.x, 0.0, bvel.z).normalized()
			if hdir.length_squared() < 0.01:
				hdir = Vector3.FORWARD
			var right_h := Vector3(-hdir.z, 0.0, hdir.x)

			var gnd_now := maxf(0.0, WorldBuilder.terrain_height(bpos.x, bpos.z))
			var desired_dir := to_vec.normalized()
			var turn_r := 5.8
			var bspd := bvel.length()

			if is_ss:
				# 1:1 Storm Shadow / SCALP-EG: Drop -> Wing Unfold -> Ultra-Low TERCOM (44m AGL) -> Pop-Up Bunt -> Top-Attack!
				if float(bm["age"]) < 0.55:
					bm["ss_phase"] = "drop"
					desired_dir = (hdir * 0.96 + Vector3(0.0, -0.18, 0.0)).normalized()
					bspd = clampf(maxf(bspd, 225.0), 215.0, 310.0)
					turn_r = 4.2
				elif hdist > 1150.0:
					bm["ss_phase"] = "tercom"
					var max_gnd := gnd_now
					for ld in [90.0, 220.0, 460.0, 820.0]:
						if float(ld) < hdist:
							var lp := bpos + hdir * float(ld)
							var lh := maxf(0.0, WorldBuilder.terrain_height(lp.x, lp.z))
							if lh > max_gnd: max_gnd = lh
					var cruise_y := max_gnd + 44.0
					if bpos.y > cruise_y + 45.0:
						cruise_y = lerpf(cruise_y, bpos.y - 26.0, 0.42)
					var look_len := minf(hdist - 120.0, 920.0)
					var obs_hit := WorldBuilder.check_seg_collision(bpos, bpos + hdir * look_len, 18.0)
					var avoid_lat: float = float(bm.get("avoid_side", 0.0))
					if bool(obs_hit["hit"]):
						cruise_y = maxf(cruise_y, bpos.y + 85.0)
						var hit_l := bool(WorldBuilder.check_seg_collision(bpos + right_h * -95.0, bpos + right_h * -95.0 + hdir * look_len, 16.0)["hit"])
						var hit_r := bool(WorldBuilder.check_seg_collision(bpos + right_h * 95.0, bpos + right_h * 95.0 + hdir * look_len, 16.0)["hit"])
						if hit_l and not hit_r: avoid_lat = 1.0
						elif hit_r and not hit_l: avoid_lat = -1.0
						elif absf(avoid_lat) < 0.2: avoid_lat = 1.0 if fmod(absf(bpos.x + bpos.z), 2.0) > 1.0 else -1.0
						bm["avoid_side"] = avoid_lat
					else:
						avoid_lat = lerpf(avoid_lat, 0.0, clampf(dt * 2.2, 0.0, 1.0))
						bm["avoid_side"] = avoid_lat
					var steer_h := (hdir + right_h * (avoid_lat * 0.45)).normalized()
					var alt_err := cruise_y - bpos.y
					var climb_y := clampf(alt_err * 0.85, -195.0, 320.0)
					if bpos.y < gnd_now + 32.0:
						climb_y = maxf(climb_y, 280.0)
					desired_dir = (steer_h * 560.0 + Vector3(0.0, climb_y, 0.0)).normalized()
					turn_r = 7.4 if (bpos.y < gnd_now + 44.0 or bool(obs_hit["hit"])) else 6.0
					bspd = lerpf(bspd, 295.0, clampf(dt * 3.5, 0.0, 1.0))
				elif hdist > 340.0:
					bm["ss_phase"] = "popup"
					var bunt_pt := Vector3(tpos.x, maxf(tpos.y + 255.0, gnd_now + 240.0), tpos.z)
					desired_dir = (bunt_pt - bpos).normalized()
					bspd = lerpf(bspd, 285.0, clampf(dt * 3.0, 0.0, 1.0))
					turn_r = 6.8
				else:
					bm["ss_phase"] = "terminal"
					desired_dir = (tpos - bpos).normalized()
					bspd = lerpf(bspd, 335.0, clampf(dt * 4.2, 0.0, 1.0))
					turn_r = 8.8
			elif hdist > 460.0:
				# Ultra-Low Nap-of-the-Earth KAB / JDAM / AASM-Hammer (~62 m AGL terrain-following!)
				var max_gnd := gnd_now
				for ld in [100.0, 250.0, 520.0, 920.0]:
					if float(ld) < hdist:
						var lp := bpos + hdir * float(ld)
						var lh := maxf(0.0, WorldBuilder.terrain_height(lp.x, lp.z))
						if lh > max_gnd: max_gnd = lh
				var cruise_y := maxf(max_gnd + 62.0, tpos.y + 52.0)
				if bpos.y > cruise_y + 65.0:
					cruise_y = lerpf(cruise_y, bpos.y - 30.0, 0.45)

				var look_len := minf(hdist - 90.0, 950.0)
				var obs_hit := WorldBuilder.check_seg_collision(bpos, bpos + hdir * look_len, 20.0)
				var avoid_lat: float = float(bm.get("avoid_side", 0.0))
				if bool(obs_hit["hit"]):
					cruise_y = maxf(cruise_y, bpos.y + 95.0)
					var hit_l := bool(WorldBuilder.check_seg_collision(bpos + right_h * -105.0, bpos + right_h * -105.0 + hdir * look_len, 18.0)["hit"])
					var hit_r := bool(WorldBuilder.check_seg_collision(bpos + right_h * 105.0, bpos + right_h * 105.0 + hdir * look_len, 18.0)["hit"])
					if hit_l and not hit_r: avoid_lat = 1.0
					elif hit_r and not hit_l: avoid_lat = -1.0
					elif absf(avoid_lat) < 0.2: avoid_lat = 1.0 if fmod(absf(bpos.x + bpos.z), 2.0) > 1.0 else -1.0
					bm["avoid_side"] = avoid_lat
				else:
					avoid_lat = lerpf(avoid_lat, 0.0, clampf(dt * 2.0, 0.0, 1.0))
					bm["avoid_side"] = avoid_lat

				var steer_h := (hdir + right_h * (avoid_lat * 0.44)).normalized()
				var alt_err := cruise_y - bpos.y
				var climb_y := clampf(alt_err * 0.80, -210.0, 320.0)
				if bpos.y < gnd_now + 40.0:
					climb_y = maxf(climb_y, 260.0)
				desired_dir = (steer_h * 580.0 + Vector3(0.0, climb_y, 0.0)).normalized()
				turn_r = 7.4 if (bpos.y < gnd_now + 55.0 or bool(obs_hit["hit"])) else 5.6
				bspd = clampf(maxf(bspd, 245.0), 245.0, 520.0)
			else:
				var term_pt := tpos
				if hdist > 125.0:
					var los_hit := WorldBuilder.check_seg_collision(bpos, tpos + Vector3(0.0, 12.0, 0.0), 10.0)
					if bool(los_hit["hit"]):
						term_pt = tpos + Vector3(0.0, maxf(120.0, hdist * 0.50), 0.0)
					else:
						term_pt = tpos + Vector3(0.0, clampf((hdist - 125.0) * 0.18, 0.0, 55.0), 0.0)
				desired_dir = (term_pt - bpos).normalized()
				turn_r = 8.2
				bspd = clampf(maxf(bspd, 270.0), 270.0, 540.0)

			var cur_dir := bvel.normalized() if bvel.length_squared() > 1.0 else desired_dir
			var new_dir := cur_dir.slerp(desired_dir, 1.0 - exp(-turn_r * dt)).normalized()
			bvel = new_dir * bspd
			bm["smoke_cd"] = float(bm["smoke_cd"]) - dt
			if float(bm["smoke_cd"]) <= 0.0:
				bm["smoke_cd"] = 0.095
				vfx.spawn_smoke(bpos - new_dir * 4.5, 2, 0.34 if is_ss else 0.38, 0.65, Vector3.ZERO, 1.2)

		var prev := bpos
		bpos += bvel * dt
		bm["pos"] = bpos; bm["vel"] = bvel
		var bn: Node3D = bm["node"]
		bn.position = bpos
		if bvel.length_squared() > 1.0:
			VfxPool.safe_look_at(bn, bpos + bvel.normalized())

		var gy := maxf(0.0, WorldBuilder.terrain_height(bpos.x, bpos.z))
		var hit_gt := false
		if is_kab and bm["target_gt"] != null and bool(bm["target_gt"]["alive"]):
			if VfxPool.seg_point_dist_sq(prev, bpos, bm["target_gt"]["pos"]) < 38.0 * 38.0:
				hit_gt = true
		var hit_sb := false
		if not hit_gt and float(bm["age"]) > 0.25:
			var sc_bm := WorldBuilder.check_seg_collision(prev, bpos, 1.2)
			if bool(sc_bm["hit"]):
				bpos = Vector3(sc_bm["pos"])
				hit_sb = true
		if hit_gt or hit_sb or bpos.y <= gy + 2.0 or float(bm["life"]) <= 0.0:
			var blast_r := float(bm.get("blast_r", 220.0))
			var blast_dmg := float(bm.get("blast_dmg", 250.0))
			var fx_sc := float(bm.get("fx_scale", 1.55)) * 2.05
			var bfac := String(bm["faction"])
			_spawn_expl_with_sfx(bpos, fx_sc, true, true, fx_sc >= 2.8)
			vfx.spawn_debris(bpos + Vector3(0, 10, 0), Vector3(0, 92, 0), 9, false)
			for gt in ground_targets:
				if gt["alive"] and String(gt["faction"]) != bfac:
					var dg := bpos.distance_to(gt["pos"])
					var eff_r := blast_r + (float(gt.get("hit_radius", 0.0)) * 0.65 if String(gt["kind"]) == "SHIP" else 0.0)
					if dg < eff_r:
						var fo := clampf(1.0 - (dg / eff_r) * 0.55, 0.45, 1.0)
						_damage_ground_target(gt, blast_dmg * fo, bfac, is_kab)
			for j in jets:
				if j.faction != bfac and j.state == "flying" and bpos.distance_to(j.pos) < blast_r * 0.65:
					_damage_jet(j, blast_dmg * 0.75, bpos)
			bn.queue_free(); bombs.remove_at(i)


func _spawn_expl_with_sfx(pos: Vector3, sc: float, with_sw: bool, with_crater: bool, with_col: bool) -> void:
	vfx.spawn_explosion(pos, sc, with_sw, with_crater, with_col)
	if net_mode == "host" and net_friend_id != 0:
		_rpc_host_fx.rpc_id(net_friend_id, "EXPL", "", "", pos, Vector3.UP, sc)
	var d := pos.distance_to(cam.position)
	if d < 1400.0:
		shake_mag = maxf(shake_mag, clampf((1.0 - d / 1400.0) * 0.30 * minf(sc, 1.8), 0.0, 0.34))
	if d < 14000.0:
		var sfx_k := "impact_boom" if (with_crater or sc >= 2.8) else "explosion"
		_play_sfx_bus(sfx_k, lerpf(-22.0, -2.5, clampf(1.0 - d / 14000.0, 0.0, 1.0)), SettingsManager.BUS_ENV, 0.14)


func _count_incoming_missiles(tgt: AircraftSpecs.Jet) -> int:
	var n := 0
	for m in missiles:
		if _missile_targets_jet(m, tgt):
			n += 1
	return n


# ---------- Subsystem & Ground Damage ----------
func _damage_ground_target(gt: Dictionary, dmg: float, attacker_fac: String, by_kab: bool = false) -> void:
	if net_mode == "client":
		return
	if not bool(gt["alive"]):
		return
	gt["hp"] = float(gt["hp"]) - dmg
	if float(gt["hp"]) <= 0.0:
		gt["hp"] = 0.0; gt["alive"] = false
		var gpos: Vector3 = gt["pos"]
		var gfac := String(gt["faction"])
		var gkind := String(gt["kind"])
		var ex_sc := 5.6 if (gkind == "SHIP" and String(gt.get("ship_class", "")) == "cruiser") else (4.4 if gkind == "SHIP" else (3.8 if gkind == "DEPOT" else 2.7))
		_spawn_expl_with_sfx(gpos, ex_sc, true, true, true)
		vfx.spawn_debris(gpos + Vector3(0, 8, 0), Vector3(0, 85 if gkind == "SHIP" else 75, 0), 14 if gkind == "SHIP" else 8, false)
		# Warships stay visible while listing, burning & sinking beneath the waves in NavalManager.step_fleet!
		if gkind != "SHIP" and gt["node"] != null and is_instance_valid(gt["node"]):
			(gt["node"] as Node3D).visible = false
		ground_kills[attacker_fac] = int(ground_kills[attacker_fac]) + 1
		if attacker_fac == selected_faction and profile_mgr != null and not sandbox_mode:
			profile_mgr.record_event("ground_kill", {"kind": gkind, "by_kab": by_kab})

		if gkind == "SHIP" and attacker_fac == selected_faction:
			_show_banner("⚓ ПОТОПЛЕН: %s! (%d/6 ДО СТРАТ. ПОБЕДЫ)" % [String(gt["name"]).to_upper(), int(ground_kills[attacker_fac])], Color(0.24, 0.96, 1.0), 4.6)
		elif gkind == "RADAR":
			radar_alive[gfac] = false
			_show_banner("РЛС БАЗЫ УНИЧТОЖЕНА! РАДАР %s ОСЛЕПЛЁН НА 40%%!" % ("ВРАГА" if attacker_fac == selected_faction else "НАШ"), Color(0.28, 1.0, 0.55) if attacker_fac == selected_faction else Color(1.0, 0.30, 0.22), 4.5)
		elif gkind == "RWY":
			rwy_alive[gfac] = false
			_show_banner("ВПП %s РАЗРУШЕНА!" % ("ПРОТИВНИКА" if attacker_fac == selected_faction else "НАШЕЙ БАЗЫ"), Color(0.32, 1.0, 0.55) if attacker_fac == selected_faction else Color(1.0, 0.28, 0.20), 4.5)
		elif attacker_fac == selected_faction:
			_show_banner("УНИЧТОЖЕНО: %s (%d/6 ДО СТРАТ. ПОБЕДЫ)" % [String(gt["name"]).to_upper(), int(ground_kills[attacker_fac])], Color(0.32, 1.0, 0.52), 3.6)

		if not match_over and (int(ground_kills[attacker_fac]) >= 6 or (not bool(rwy_alive[gfac]) and int(ground_kills[attacker_fac]) >= 4)):
			match_over = true
			var won := (attacker_fac == selected_faction)
			lbl_go_title.text = "СТРАТЕГИЧЕСКАЯ ПОБЕДА!" if won else "БАЗА РАЗГРОМЛЕНА"
			lbl_go_sub.text = "Наземка/ПВО: РФ %d : %d USAF  |  Воздух: РФ %d : %d USAF" % [
				int(ground_kills["RU"]), int(ground_kills["US"]), int(score["RU"]), int(score["US"])
			]
			gameover_panel.visible = true
			if net_mode == "host" and net_friend_id != 0:
				_rpc_host_match_over.rpc_id(net_friend_id, attacker_fac, lbl_go_sub.text, true)


func _ensure_damage_fx_mats() -> void:
	if dmg_fire_outer_mat != null:
		return
	var fsh := Shader.new()
	fsh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 col_hot : source_color = vec3(1.0, 0.92, 0.55);
uniform vec3 col_mid : source_color = vec3(1.0, 0.36, 0.04);
uniform float intensity = 3.6;
float h21(vec2 p){ p = fract(p * vec2(127.1, 311.7)); p += dot(p, p + 34.23); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment(){
	// UV.y = 1 at open tail (aft), 0 at root tip (forward) on CylinderMesh -> soft dissolve at BOTH ends!
	float t = UV.y;
	float edge_f = smoothstep(0.0, 0.18, t) * smoothstep(1.0, 0.22, t);
	float ndv = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.15);
	float turb = vn(vec2(UV.x * 7.0, t * 4.5 - TIME * 12.0)) * 0.65 + vn(vec2(UV.x * 14.0 + 3.1, t * 9.0 - TIME * 19.0)) * 0.35;
	float flame = clamp(edge_f * ndv * smoothstep(0.18, 0.88, turb + (1.0 - t) * 0.48), 0.0, 1.0);
	vec3 col = mix(col_mid, col_hot, smoothstep(0.68, 0.12, t) * (0.55 + 0.45 * turb));
	ALBEDO = col * intensity;
	ALPHA = flame * 0.92;
}
"""
	var fom := ShaderMaterial.new(); fom.shader = fsh
	fom.set_shader_parameter("col_hot", Color(1.0, 0.78, 0.24))
	fom.set_shader_parameter("col_mid", Color(1.0, 0.24, 0.02))
	fom.set_shader_parameter("intensity", 3.4)
	dmg_fire_outer_mat = fom

	var fcm := ShaderMaterial.new(); fcm.shader = fsh
	fcm.set_shader_parameter("col_hot", Color(1.0, 0.98, 0.82))
	fcm.set_shader_parameter("col_mid", Color(1.0, 0.64, 0.14))
	fcm.set_shader_parameter("intensity", 4.8)
	dmg_fire_core_mat = fcm

	dmg_spar_mat = StandardMaterial3D.new()
	dmg_spar_mat.albedo_color = Color(0.14, 0.13, 0.13)
	dmg_spar_mat.metallic = 0.72
	dmg_spar_mat.roughness = 0.58

	dmg_ember_mat = StandardMaterial3D.new()
	dmg_ember_mat.albedo_color = Color(0.95, 0.28, 0.04)
	dmg_ember_mat.emission_enabled = true
	dmg_ember_mat.emission = Color(1.0, 0.32, 0.04)
	dmg_ember_mat.emission_energy_multiplier = 3.2
	dmg_ember_mat.roughness = 0.72


func _attach_localized_fire(v: AircraftSpecs.Jet, local_pos: Vector3, zone: String, intensity: float = 1.0, life_s: float = 18.0, reanchor: bool = false) -> void:
	_ensure_damage_fx_mats()
	# Merge with existing fire in same zone / close proximity (re-anchor to new spar edge when a wing/tail rips!)
	for fsp in v.fire_spots:
		if String(fsp["zone"]) == zone or (fsp["local"] as Vector3).distance_to(local_pos) < 2.2:
			fsp["intensity"] = minf(1.85, maxf(float(fsp["intensity"]), intensity) + 0.22)
			fsp["life"] = maxf(float(fsp["life"]), life_s)
			if reanchor:
				fsp["local"] = local_pos
				var fn_ex = fsp.get("node", null)
				if fn_ex != null and is_instance_valid(fn_ex) and fn_ex is Node3D:
					(fn_ex as Node3D).position = local_pos
			return
	if v.fire_spots.size() >= 4:
		var old_f: Dictionary = v.fire_spots.pop_front()
		var old_n = old_f.get("node", null)
		if old_n != null and is_instance_valid(old_n):
			(old_n as Node).queue_free()
	var fn := Node3D.new()
	fn.position = local_pos
	# Sleek tapered supersonic flame tongue anchored at hit point & streaming AFT (+Z) in slipstream!
	# (eng_unit_plume has wide top=+Y, sharp tip=-Y -> -90 deg X maps wide base to -Z (root) and tip to +Z (aft), matching afterburner!)
	var out_c := MeshInstance3D.new()
	out_c.mesh = builder.eng_unit_plume
	out_c.material_override = dmg_fire_outer_mat
	out_c.rotation_degrees.x = -90.0
	out_c.position = Vector3(0.0, 0.0, 2.4 * intensity)
	out_c.scale = Vector3(0.75 * intensity, 4.8 * intensity, 0.62 * intensity)
	out_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fn.add_child(out_c)
	var cor_c := MeshInstance3D.new()
	cor_c.mesh = builder.eng_unit_plume
	cor_c.material_override = dmg_fire_core_mat
	cor_c.rotation_degrees.x = -90.0
	cor_c.position = Vector3(0.0, 0.0, 1.35 * intensity)
	cor_c.scale = Vector3(0.42 * intensity, 2.6 * intensity, 0.36 * intensity)
	cor_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fn.add_child(cor_c)
	if v.root != null and is_instance_valid(v.root):
		v.root.add_child(fn)
		v.tear_caps.append(fn)
	v.fire_spots.append({
		"local": local_pos, "zone": zone, "intensity": intensity,
		"life": life_s, "smoke_cd": 0.0, "node": fn, "outer": out_c, "core": cor_c, "phase": randf() * TAU
	})


func _rip_aircraft_part(v: AircraftSpecs.Jet, part: String, cut_root_coord: float) -> void:
	_ensure_damage_fx_mats()
	var inv_s := 1.0 / maxf(0.1, v.model_scale)
	var wt: Vector3 = v.wingtip_local
	var hs := maxf(6.5, absf(wt.x))
	var pal_col := Color(0.68, 0.58, 0.44)
	if v.spec.has("id"):
		var id_s := String(v.spec["id"])
		if id_s in ["su57", "f22", "f35"]:
			pal_col = Color(0.56, 0.54, 0.50)

	var deb_node := Node3D.new()
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = pal_col; d_mat.roughness = 0.52; d_mat.metallic = 0.25
	var spawn_local := Vector3.ZERO
	var kick_vel := Vector3.ZERO

	if part == "wing_l" or part == "wing_r":
		var is_l := (part == "wing_l")
		if (is_l and v.wing_l_torn) or ((not is_l) and v.wing_r_torn):
			return
		var sgn := -1.0 if is_l else 1.0
		var cut_x := clampf(absf(cut_root_coord), hs * 0.34, hs * 0.68)
		if is_l:
			v.wing_l_torn = true; v.wing_l_cut = cut_x * inv_s; v.sub_wing_l = 0.0
			if v.aileron_l != null and is_instance_valid(v.aileron_l): v.aileron_l.visible = false
			if cut_x < hs * 0.54 and v.flap_l != null and is_instance_valid(v.flap_l): v.flap_l.visible = false
			if v.wing_l_node != null and is_instance_valid(v.wing_l_node) and cut_x < hs * 0.50: v.wing_l_node.visible = false
		else:
			v.wing_r_torn = true; v.wing_r_cut = cut_x * inv_s; v.sub_wing_r = 0.0
			if v.aileron_r != null and is_instance_valid(v.aileron_r): v.aileron_r.visible = false
			if cut_x < hs * 0.54 and v.flap_r != null and is_instance_valid(v.flap_r): v.flap_r.visible = false
			if v.wing_r_node != null and is_instance_valid(v.wing_r_node) and cut_x < hs * 0.50: v.wing_r_node.visible = false
		# Drop/hide ALL pylons, tip rails, racks, missiles & bombs outboard of the severed wing spar!
		var lost_ord := false
		for st in v.stations:
			var ax: float = float(st["arm_x"])
			if (is_l and ax < -cut_x * 0.72) or ((not is_l) and ax > cut_x * 0.72):
				var mn_s = st.get("mount_node", null)
				if mn_s != null and is_instance_valid(mn_s) and mn_s is Node3D:
					(mn_s as Node3D).visible = false
				var wn = st.get("node", null)
				if wn != null and is_instance_valid(wn):
					var par = (wn as Node).get_parent()
					if par != null and par != v.root and par is Node3D:
						(par as Node3D).visible = false
				var cnt_old := int(st["count"])
				if cnt_old > 0:
					var sk := String(st["slot"])
					v.ammo[sk] = maxi(0, int(v.ammo.get(sk, 0)) - cnt_old)
					st["count"] = 0
					lost_ord = true
		v.sync_station_visuals()
		if lost_ord:
			pass
		v.recalc_loadout_physics()

		# Query REAL .obj wing cross-section at signed X so spar cap, glowing rim & fire sit 100% FLUSH on metal!
		var wsl := builder.get_wing_slice(v.spec, sgn * cut_x)
		var tear_y := float(wsl["y_mid"]) if bool(wsl["ok"]) else wt.y * 0.85
		var tear_z := float(wsl["z_mid"]) if bool(wsl["ok"]) else lerpf(1.6, wt.z, cut_x / hs)
		var rib_thick := float(wsl["thick"]) if bool(wsl["ok"]) else 0.34
		var rib_chord := float(wsl["chord"]) if bool(wsl["ok"]) else clampf(4.6 * (1.0 - (cut_x / hs) * 0.45), 1.8, 4.4)
		var tear_pos := Vector3(sgn * cut_x, tear_y, tear_z)
		v.record_hit_spot(tear_pos, maxf(1.9, rib_chord * 0.58))
		v.fuel_leak = minf(1.5, v.fuel_leak + 0.55)
		v.fuel_leak_pos = tear_pos

		# Charred jagged internal wing-box spar ribs + glowing rim cap directly at the exact aircraft tear face!
		if v.root != null and is_instance_valid(v.root):
			var cap := Node3D.new()
			cap.position = tear_pos
			var box_c := MeshInstance3D.new()
			box_c.mesh = builder.eng_unit_box; box_c.material_override = dmg_spar_mat
			box_c.scale = Vector3(0.32, rib_thick * 0.92, rib_chord * 0.94)
			cap.add_child(box_c)
			var emb_c := MeshInstance3D.new()
			emb_c.mesh = builder.eng_unit_box; emb_c.material_override = dmg_ember_mat
			emb_c.position = Vector3(sgn * 0.12, 0.0, 0.0)
			emb_c.scale = Vector3(0.14, rib_thick * 0.68, rib_chord * 0.82)
			cap.add_child(emb_c)
			for si in range(4):
				var sp_bar := MeshInstance3D.new()
				sp_bar.mesh = builder.eng_unit_box; sp_bar.material_override = builder.gear_metal_mat
				sp_bar.position = Vector3(sgn * randf_range(0.14, 0.52), randf_range(-rib_thick * 0.22, rib_thick * 0.22), (float(si) - 1.5) * rib_chord * 0.21)
				sp_bar.scale = Vector3(randf_range(0.38, 0.85), minf(0.09, rib_thick * 0.24), 0.11)
				sp_bar.rotation_degrees = Vector3(0.0, randf_range(-14, 14), randf_range(-10, 10))
				cap.add_child(sp_bar)
			v.root.add_child(cap)
			v.tear_caps.append(cap)

		# Pull ANY pre-existing fires outboard of the severed wing spar straight onto the glowing tear face (zero floating wingtip fires!)
		var tear_fire_pos := tear_pos + Vector3(0.0, 0.02, rib_chord * 0.08)
		for fsp in v.fire_spots:
			var flp: Vector3 = fsp["local"]
			if String(fsp["zone"]) == part or (is_l and flp.x < -cut_x) or ((not is_l) and flp.x > cut_x):
				fsp["local"] = tear_fire_pos
				var fn_w = fsp.get("node", null)
				if fn_w != null and is_instance_valid(fn_w) and fn_w is Node3D:
					(fn_w as Node3D).position = tear_fire_pos
		_attach_localized_fire(v, tear_fire_pos, part, 1.18, 24.0, true)
		# Crisp sudden roll impulse toward the torn wing!
		v.ang_vel.z += sgn * 2.1
		v.ang_vel.y += sgn * 0.55

		# Sculpted spinning 3D severed wing chunk tumbling away in the slipstream!
		var rem_span := maxf(2.4, hs - cut_x)
		var w_chord := rib_chord * 0.92
		var wm := MeshInstance3D.new()
		wm.mesh = builder.eng_unit_box; wm.material_override = d_mat
		wm.scale = Vector3(rem_span, 0.28, w_chord)
		wm.rotation_degrees.y = sgn * -22.0
		deb_node.add_child(wm)
		var tip_m := MeshInstance3D.new()
		tip_m.mesh = builder.eng_unit_box; tip_m.material_override = dmg_ember_mat
		tip_m.position = Vector3(-sgn * rem_span * 0.48, 0.0, -0.3)
		tip_m.scale = Vector3(0.28, 0.30, w_chord * 0.88)
		deb_node.add_child(tip_m)
		var char_m := MeshInstance3D.new()
		char_m.mesh = builder.eng_unit_box; char_m.material_override = dmg_spar_mat
		char_m.position = Vector3(-sgn * rem_span * 0.34, 0.0, -0.15)
		char_m.scale = Vector3(rem_span * 0.28, 0.31, w_chord * 0.96)
		deb_node.add_child(char_m)
		spawn_local = tear_pos + Vector3(sgn * rem_span * 0.52, 0.0, 0.8)
		kick_vel = v.right_vec() * (sgn * 34.0) + v.up_vec() * 16.0 - v.forward() * 28.0
	else:
		# Tail / vertical stabilizer rip-off!
		if v.tail_torn:
			return
		v.tail_torn = true; v.tail_cut = clampf(cut_root_coord, 5.2, 8.8) * inv_s
		v.sub_tail = 0.0; v.sub_controls = minf(v.sub_controls, 0.28)
		if v.elevator_l != null and is_instance_valid(v.elevator_l): v.elevator_l.visible = false
		if v.elevator_r != null and is_instance_valid(v.elevator_r): v.elevator_r.visible = false
		for rn in v.rudders:
			if rn != null and is_instance_valid(rn): (rn as Node3D).visible = false
		var cut_tz := clampf(cut_root_coord, 5.2, 8.8)
		var tsl := builder.get_tail_slice(v.spec, cut_tz)
		var t_pos := Vector3(tsl["pos"]) if bool(tsl["ok"]) else builder.snap_hit_to_surface(v.spec, Vector3(0.0, 1.35, cut_tz))
		v.record_hit_spot(t_pos, 2.5)
		for fsp in v.fire_spots:
			var flp_t: Vector3 = fsp["local"]
			if String(fsp["zone"]) == "tail" or (flp_t.z > cut_tz and flp_t.y > 0.35):
				fsp["local"] = t_pos
				var fn_t = fsp.get("node", null)
				if fn_t != null and is_instance_valid(fn_t) and fn_t is Node3D:
					(fn_t as Node3D).position = t_pos
		_attach_localized_fire(v, t_pos, "tail", 1.12, 22.0, true)
		v.ang_vel.x -= 1.2; v.ang_vel.y += randf_range(-1.1, 1.1)

		var fm := MeshInstance3D.new()
		fm.mesh = builder.eng_unit_box; fm.material_override = d_mat
		fm.scale = Vector3(0.28, 3.6, 3.4)
		fm.rotation_degrees.x = -26.0
		deb_node.add_child(fm)
		var base_e := MeshInstance3D.new()
		base_e.mesh = builder.eng_unit_box; base_e.material_override = dmg_ember_mat
		base_e.position = Vector3(0.0, -1.6, 0.0)
		base_e.scale = Vector3(0.36, 0.35, 3.1)
		deb_node.add_child(base_e)
		spawn_local = t_pos + Vector3(0.0, 1.4, 1.2)
		kick_vel = v.up_vec() * 28.0 + v.right_vec() * randf_range(-18, 18) - v.forward() * 35.0

	var wp := v.pos + v.rot * spawn_local
	deb_node.position = wp
	deb_node.basis = v.rot
	world_root.add_child(deb_node)
	vfx.spawn_smoke(wp, 0, 1.65, 1.5, kick_vel * 0.25, 2.2)
	vfx.spawn_debris(wp, v.vel * 0.45 + kick_vel, 6, true)
	severed_parts.append({
		"node": deb_node, "pos": wp,
		"vel": v.vel * 0.72 + kick_vel,
		"ang": Vector3(randf_range(-5.5, 5.5), randf_range(-4.5, 4.5), randf_range(-7.5, 7.5)),
		"life": 18.0, "smoke_cd": 0.0
	})
	v.update_damage_shader()


func _step_jet_fires_and_debris(dt: float) -> void:
	var tm := Time.get_ticks_msec() * 0.001
	for j_raw in jets:
		var j: AircraftSpecs.Jet = j_raw
		if j.state == "dead" or j.fire_spots.is_empty():
			continue
		var is_flying: bool = (j.state == "flying")
		for fi in range(j.fire_spots.size() - 1, -1, -1):
			var fsp: Dictionary = j.fire_spots[fi]
			var zone := String(fsp["zone"])
			var life_v := float(fsp["life"])
			# Cutting throttle to idle helps starve & extinguish an engine fire (real life / War Thunder!)
			var decay := 1.0
			if is_flying and (zone == "engine_l" or zone == "engine_r") and j.throttle < 0.25:
				decay = 3.2
			life_v -= dt * decay
			fsp["life"] = life_v
			var intens := float(fsp["intensity"]) * clampf(life_v / 3.0, 0.25, 1.0)
			var fn: Node3D = fsp.get("node", null)
			var out_c: Node3D = fsp.get("outer", null)
			var cor_c: Node3D = fsp.get("core", null)
			var ph := float(fsp["phase"])
			if life_v <= 0.0 and is_flying:
				if fn != null and is_instance_valid(fn):
					fn.queue_free()
				j.fire_spots.remove_at(fi)
				if j.is_player:
					_show_banner("[ OK ] ПОЖАР ПОТУШЕН", Color(0.32, 0.94, 0.54), 2.2)
				continue
			if out_c != null and is_instance_valid(out_c):
				var flk := 0.84 + 0.24 * sin(tm * 24.0 + ph) + 0.12 * cos(tm * 39.0 + ph * 1.7)
				var len_s := (2.9 + clampf(j.speed / 160.0, 0.4, 2.0)) * intens * flk
				out_c.scale = Vector3(0.64 * intens * (0.9 + 0.16 * flk), len_s, 0.54 * intens)
				out_c.position = Vector3(0.0, 0.0, len_s * 0.32)
			if cor_c != null and is_instance_valid(cor_c):
				var flk2 := 0.86 + 0.20 * cos(tm * 31.0 + ph)
				var len_c := (1.55 + clampf(j.speed / 280.0, 0.25, 1.0)) * intens * flk2
				cor_c.scale = Vector3(0.36 * intens, len_c, 0.30 * intens)
				cor_c.position = Vector3(0.0, 0.0, len_c * 0.26)
			# Billowing dense black soot trail directly from the EXACT burning local coordinate!
			fsp["smoke_cd"] = float(fsp["smoke_cd"]) - dt
			if float(fsp["smoke_cd"]) <= 0.0:
				fsp["smoke_cd"] = 0.045 if (j.is_player or j.state == "dying") else 0.078
				var wp := j.pos + j.rot * (Vector3(fsp["local"]) + Vector3(0.0, 0.0, 2.4 * intens))
				vfx.spawn_smoke(wp, 1, randf_range(1.15, 1.95) * intens, randf_range(2.6, 4.4), Vector3(randf_range(-4, 4), 6.5, randf_range(-4, 4)), 2.35)
			# Active fire slowly damages airframe HP
			if is_flying and net_mode != "client":
				j.hp = maxf(1.0, j.hp - (1.85 * intens) * dt)

	# Step spinning tumbling severed wings / tail fins until desert impact!
	for si in range(severed_parts.size() - 1, -1, -1):
		var sd: Dictionary = severed_parts[si]
		sd["life"] = float(sd["life"]) - dt
		var vel: Vector3 = sd["vel"]
		vel *= exp(-0.26 * dt) # strong flat-plate tumbling aerodynamic drag!
		vel.y -= 28.0 * dt
		var pos: Vector3 = Vector3(sd["pos"]) + vel * dt
		sd["vel"] = vel; sd["pos"] = pos
		var dn: Node3D = sd["node"]
		if dn != null and is_instance_valid(dn):
			dn.position = pos
			var av: Vector3 = sd["ang"]
			dn.rotate_object_local(Vector3.RIGHT, av.x * dt)
			dn.rotate_object_local(Vector3.UP, av.y * dt)
			dn.rotate_object_local(Vector3.FORWARD, av.z * dt)
		sd["smoke_cd"] = float(sd["smoke_cd"]) - dt
		if float(sd["smoke_cd"]) <= 0.0:
			sd["smoke_cd"] = 0.068
			vfx.spawn_smoke(pos, 1, randf_range(0.75, 1.35), 2.1, Vector3(0, 4.0, 0), 2.0)
		var gy := maxf(0.0, WorldBuilder.terrain_height(pos.x, pos.z))
		var hit_d_str := bool(WorldBuilder.check_point_collision(pos, 1.6)["hit"])
		if pos.y <= gy + 1.0 or hit_d_str or float(sd["life"]) <= 0.0:
			if pos.y <= gy + 2.0 or hit_d_str:
				var puff_y := pos.y if hit_d_str else (gy + 1.5)
				vfx.spawn_smoke(Vector3(pos.x, puff_y, pos.z), 4, 2.2, 2.6, Vector3(0, 12.0, 0), 2.5)
				vfx.spawn_smoke(Vector3(pos.x, puff_y + 0.3, pos.z), 1, 1.8, 3.2, Vector3(0, 10.0, 0), 2.2)
			if dn != null and is_instance_valid(dn):
				dn.queue_free()
			severed_parts.remove_at(si)


func _damage_jet(v: AircraftSpecs.Jet, dmg: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if net_mode == "client":
		return
	if v.state == "dead" or v.state == "dying":
		return
	var eff_dmg := dmg
	if v.is_player and dmg < 5000.0:
		eff_dmg *= float(settings.get_diff_params()["player_dmg"])
	v.hp -= eff_dmg
	v.damage_flash = minf(1.0, v.damage_flash + clampf(eff_dmg / 45.0, 0.28, 0.90))

	# Convert world impact point into EXACT aircraft local space & SNAP onto REAL .obj metal skin!
	# (Proximity missile detonations 25..42 m out in open sky project cleanly onto the blast-facing wing/fuselage/tail — ZERO floating damage or fires!)
	var hs := maxf(6.5, absf(v.wingtip_local.x))
	var raw_local := v.rot.inverse() * (hit_pos - v.pos) if hit_pos != Vector3.ZERO else Vector3(randf_range(-hs * 0.72, hs * 0.72), randf_range(-0.3, 1.4), randf_range(-5.5, 8.5))
	var local_hit := builder.snap_hit_to_surface(v.spec, raw_local)
	# Never place new damage/fire on already-severed phantom outer wing or tail geometry!
	if v.wing_l_torn and local_hit.x < -(v.wing_l_cut * v.model_scale):
		var cxl := -(v.wing_l_cut * v.model_scale)
		var wsl_c := builder.get_wing_slice(v.spec, cxl)
		local_hit = Vector3(cxl, float(wsl_c["y_mid"]), float(wsl_c["z_mid"])) if bool(wsl_c["ok"]) else Vector3(cxl, local_hit.y, local_hit.z)
	elif v.wing_r_torn and local_hit.x > (v.wing_r_cut * v.model_scale):
		var cxr := v.wing_r_cut * v.model_scale
		var wsr_c := builder.get_wing_slice(v.spec, cxr)
		local_hit = Vector3(cxr, float(wsr_c["y_mid"]), float(wsr_c["z_mid"])) if bool(wsr_c["ok"]) else Vector3(cxr, local_hit.y, local_hit.z)
	elif v.tail_torn and local_hit.z > (v.tail_cut * v.model_scale) and local_hit.y > 0.42:
		var ctz := v.tail_cut * v.model_scale
		var tsl_c := builder.get_tail_slice(v.spec, ctz)
		local_hit = Vector3(tsl_c["pos"]) if bool(tsl_c["ok"]) else Vector3(local_hit.x, local_hit.y, ctz)

	# Stamp localized charred impact crater + molten rim ONLY at the hit spot!
	var crater_r := clampf(0.85 + (dmg / 65.0) * 1.45, 0.90, 3.35)
	v.record_hit_spot(local_hit, crater_r)

	var ac_id := String(v.spec.get("id", ""))
	# Authentic 1:1 structural toughness (A-10C & Su-25SM armored titanium spars resist snapping!)
	var spar_armor := 0.58 if ac_id in ["a10c", "su25"] else (1.22 if ac_id in ["mig21", "f16c"] else 1.0)
	var single_eng := ac_id in ["mig21", "f16c", "f35"]
	var frac := clampf(dmg / maxf(1.0, v.max_hp), 0.05, 0.92) * spar_armor
	var warn_msg := ""
	var fatal_rip := false
	var hit_zone := "fuselage"

	if local_hit.x < -1.95:
		hit_zone = "wing_l"
		v.sub_wing_l = maxf(0.0, v.sub_wing_l - frac * 1.28)
		if dmg >= 28.0 and randf() < 0.55:
			v.fuel_leak = minf(1.4, v.fuel_leak + 0.42)
			v.fuel_leak_pos = local_hit
		if (dmg >= 55.0 or v.sub_wing_l < 0.45) and randf() < 0.65:
			_attach_localized_fire(v, local_hit, "wing_l", clampf(0.75 + dmg / 140.0, 0.75, 1.45), 18.0)
		var can_snap_l := (not v.wing_l_torn) and (v.sub_wing_l <= 0.16 or (dmg >= 78.0 * (1.0 / spar_armor) and absf(local_hit.x) > hs * 0.42 and v.sub_wing_l < 0.54))
		if can_snap_l:
			var cx_l := clampf(absf(local_hit.x), hs * 0.34, hs * 0.66)
			_rip_aircraft_part(v, "wing_l", cx_l)
			if v.wing_r_torn or cx_l < hs * 0.40:
				fatal_rip = true
				warn_msg = "💥 ЛЕВОЕ КРЫЛО ОТОРВАНО У КОРНЯ — КАТАПУЛЬТИРУЙТЕСЬ [K]!"
			else:
				warn_msg = "⚠ ОТОРВАНА КОНСОЛЬ ЛЕВОГО КРЫЛА! СИЛЬНЫЙ КРЕН ВЛЕВО!"
		else:
			warn_msg = "⚠ ПРОБИТО ЛЕВОЕ КРЫЛО (%d%%) · КРЕН ВЛЕВО!" % int(v.sub_wing_l * 100.0)
	elif local_hit.x > 1.95:
		hit_zone = "wing_r"
		v.sub_wing_r = maxf(0.0, v.sub_wing_r - frac * 1.28)
		if dmg >= 28.0 and randf() < 0.55:
			v.fuel_leak = minf(1.4, v.fuel_leak + 0.42)
			v.fuel_leak_pos = local_hit
		if (dmg >= 55.0 or v.sub_wing_r < 0.45) and randf() < 0.65:
			_attach_localized_fire(v, local_hit, "wing_r", clampf(0.75 + dmg / 140.0, 0.75, 1.45), 18.0)
		var can_snap_r := (not v.wing_r_torn) and (v.sub_wing_r <= 0.16 or (dmg >= 78.0 * (1.0 / spar_armor) and absf(local_hit.x) > hs * 0.42 and v.sub_wing_r < 0.54))
		if can_snap_r:
			var cx_r := clampf(absf(local_hit.x), hs * 0.34, hs * 0.66)
			_rip_aircraft_part(v, "wing_r", cx_r)
			if v.wing_l_torn or cx_r < hs * 0.40:
				fatal_rip = true
				warn_msg = "💥 ПРАВОЕ КРЫЛО ОТОРВАНО У КОРНЯ — КАТАПУЛЬТИРУЙТЕСЬ [K]!"
			else:
				warn_msg = "⚠ ОТОРВАНА КОНСОЛЬ ПРАВОГО КРЫЛА! СИЛЬНЫЙ КРЕН ВПРАВО!"
		else:
			warn_msg = "⚠ ПРОБИТО ПРАВОЕ КРЫЛО (%d%%) · КРЕН ВПРАВО!" % int(v.sub_wing_r * 100.0)
	elif local_hit.z > 4.2 and local_hit.y > 0.42:
		hit_zone = "tail"
		v.sub_tail = maxf(0.0, v.sub_tail - frac * 1.35)
		v.sub_controls = maxf(0.18, v.sub_controls - frac * 0.85)
		if v.sub_tail <= 0.15 and not v.tail_torn:
			_rip_aircraft_part(v, "tail", local_hit.z)
			warn_msg = "💥 ОТОРВАН ХВОСТ / КИЛЬ! ПОТЕРЯ СТАБИЛЬНОСТИ!"
		else:
			if dmg >= 48.0:
				_attach_localized_fire(v, local_hit, "tail", 0.92, 15.0)
			warn_msg = "⚠ ПОВРЕЖДЕНО ОПЕРЕНИЕ / КИЛЬ (%d%%) · РАСКАЧКА!" % int(v.sub_tail * 100.0)
	elif local_hit.z > 2.2:
		if single_eng:
			hit_zone = "engine_l"
			v.sub_engine_l = maxf(0.10, v.sub_engine_l - frac * 1.25)
			v.sub_engine_r = v.sub_engine_l
			v.sub_engine = v.sub_engine_l
			if dmg >= 36.0 or v.sub_engine < 0.55:
				_attach_localized_fire(v, builder.get_engine_fire_pos(v.spec, 0), "engine_l", 1.15, 20.0)
				warn_msg = "🔥 ПОЖАР ДВИГАТЕЛЯ (%d%%) · СБРОСЬТЕ ТЯГУ!" % int(v.sub_engine * 100.0)
			else:
				warn_msg = "⚠ ПОВРЕЖДЁН ДВИГАТЕЛЬ (%d%%) · ПАДЕНИЕ ТЯГИ!" % int(v.sub_engine * 100.0)
		elif local_hit.x <= 0.0:
			hit_zone = "engine_l"
			v.sub_engine_l = maxf(0.0, v.sub_engine_l - frac * 1.45)
			v.sub_engine = (v.sub_engine_l + v.sub_engine_r) * 0.5
			if dmg >= 34.0 or v.sub_engine_l < 0.55:
				_attach_localized_fire(v, builder.get_engine_fire_pos(v.spec, -1), "engine_l", 1.12, 20.0)
				warn_msg = "🔥 ПОЖАР ЛЕВОГО ДВИГАТЕЛЯ (%d%%) · УВОД ВЛЕВО!" % int(v.sub_engine_l * 100.0)
			else:
				warn_msg = "⚠ ПОВРЕЖДЁН ЛЕВЫЙ ДВИГАТЕЛЬ (%d%%)!" % int(v.sub_engine_l * 100.0)
		else:
			hit_zone = "engine_r"
			v.sub_engine_r = maxf(0.0, v.sub_engine_r - frac * 1.45)
			v.sub_engine = (v.sub_engine_l + v.sub_engine_r) * 0.5
			if dmg >= 34.0 or v.sub_engine_r < 0.55:
				_attach_localized_fire(v, builder.get_engine_fire_pos(v.spec, 1), "engine_r", 1.12, 20.0)
				warn_msg = "🔥 ПОЖАР ПРАВОГО ДВИГАТЕЛЯ (%d%%) · УВОД ВПРАВО!" % int(v.sub_engine_r * 100.0)
			else:
				warn_msg = "⚠ ПОВРЕЖДЁН ПРАВЫЙ ДВИГАТЕЛЬ (%d%%)!" % int(v.sub_engine_r * 100.0)
		v.sub_controls = maxf(0.22, v.sub_controls - frac * 0.35)
	elif local_hit.z < -2.6:
		hit_zone = "nose"
		v.sub_nose = maxf(0.15, v.sub_nose - frac * 1.25)
		warn_msg = "⚠ ПОВРЕЖДЕНА НОСОВАЯ РЛС (%d%%)!" % int(v.sub_nose * 100.0)
	else:
		v.sub_controls = maxf(0.20, v.sub_controls - frac * 0.90)
		if dmg >= 18.0 and randf() < 0.45:
			v.fuel_leak = minf(1.35, v.fuel_leak + 0.48)
			v.fuel_leak_pos = local_hit
			warn_msg = "⚠ ПРОБИТ ФЮЗЕЛЯЖНЫЙ БАК! УТЕЧКА ТОПЛИВА!"
		else:
			warn_msg = "⚠ ПОВРЕЖДЕНА ГИДРАВЛИКА (%d%%) · ТУГОЕ УПРАВЛЕНИЕ!" % int(v.sub_controls * 100.0)
		if dmg >= 62.0:
			_attach_localized_fire(v, local_hit, "fuselage", 1.0, 18.0)

	v.update_damage_shader()
	if v.is_player and v.hp > 0.0 and not fatal_rip:
		shake_mag = maxf(shake_mag, clampf(dmg / 82.0, 0.14, 0.52))
		if sub_warn_cd <= 0.0 and warn_msg != "":
			sub_warn_cd = 1.8
			_show_banner(warn_msg, Color(1.0, 0.36, 0.18), 2.8)

	if v.hp <= 0.0 or fatal_rip:
		v.hp = 0.0; v.state = "dying"
		v.dying_timer = 16.0
		v.ai_ejected = false; v.crash_fire_cd = 0.0
		# Dramatic realistic structural kill: snap off the hit wing or tail on heavy impact!
		if not v.wing_l_torn and not v.wing_r_torn and not v.tail_torn and dmg < 5000.0:
			if hit_zone == "wing_l" or (local_hit.x < -0.5 and randf() < 0.72):
				_rip_aircraft_part(v, "wing_l", maxf(hs * 0.38, absf(local_hit.x)))
			elif hit_zone == "wing_r" or (local_hit.x > 0.5 and randf() < 0.72):
				_rip_aircraft_part(v, "wing_r", maxf(hs * 0.38, absf(local_hit.x)))
			elif hit_zone == "tail" or randf() < 0.55:
				_rip_aircraft_part(v, "tail", 6.8)
		if v.fire_spots.is_empty():
			_attach_localized_fire(v, local_hit, hit_zone, 1.35, 22.0)
		var spin_dir := -1.0 if v.wing_l_torn else (1.0 if v.wing_r_torn else (1.0 if randf() < 0.5 else -1.0))
		v.spin_rate = randf_range(2.2, 4.1) * spin_dir
		_spawn_expl_with_sfx(hit_pos if hit_pos != Vector3.ZERO else v.pos, 2.25, true, false, false)
		vfx.spawn_debris(v.pos, v.vel, 10, false)

		var efac := "US" if v.faction == "RU" else "RU"
		score[efac] = int(score[efac]) + 1
		if efac == selected_faction and profile_mgr != null and not sandbox_mode:
			profile_mgr.record_event("air_kill", {})
		if not sandbox_mode and net_mode == "solo" and mission_mgr != null:
			var op_done_a := mission_mgr.on_air_kill(efac, v.pos)
			var sub_done_a := mission_mgr.pop_newly_done_labels()
			if op_done_a:
				var rew_a := int(mission_mgr.current.get("reward_score", 2))
				score[selected_faction] = int(score[selected_faction]) + rew_a
				if profile_mgr != null:
					profile_mgr.record_event("op_done", {})
				_show_banner("✓ %s ВЫПОЛНЕНА! (+%d ОЧК. · #%d) — НОВАЯ ЧЕРЕЗ 6 С..." % [String(mission_mgr.current.get("title", "ОПЕРАЦИЯ")), rew_a, mission_mgr.completed_count], Color(0.32, 1.0, 0.56), 5.8)
			elif not sub_done_a.is_empty():
				_show_banner("✓ ЗАДАЧА ВЫПОЛНЕНА: %s" % String(sub_done_a[0]), Color(0.42, 0.98, 0.62), 3.6)
		if v.is_player:
			for ally in jets:
				if ally.faction == selected_faction and ally.state != "dead" and ally.state != "dying":
					v.is_player = false; ally.is_player = true; player_jet = ally
					locked_target = null; manual_target_uid = ""; lock_progress = 0.0
					_show_banner("ВАШ БОРТ СБИТ! ПЕРЕКЛЮЧЕНИЕ НА СОЮЗНИКА: %s" % String(ally.spec["name"]), Color(1.0, 0.55, 0.25), 3.6)
					break

		var ru_a := 0; var us_a := 0
		for j in jets:
			if j.state != "dead" and j.state != "dying":
				if j.faction == "RU": ru_a += 1
				else: us_a += 1
		var hit_limit := (net_mode == "host" and (int(score["RU"]) >= settings.net_score_limit or int(score["US"]) >= settings.net_score_limit))
		if sandbox_mode:
			if v.is_player:
				_show_banner("БОРТ РАЗБИТ · [F5] БЫСТРЫЙ РЕСПАВН В ПЕСОЧНИЦЕ", Color(0.98, 0.72, 0.24), 6.0)
		elif not match_over and (ru_a == 0 or us_a == 0 or hit_limit):
			match_over = true
			var win_fac := "RU" if (us_a == 0 or (hit_limit and int(score["RU"]) >= int(score["US"]))) else "US"
			var won := (win_fac == selected_faction)
			lbl_go_title.text = "ПОБЕДА ЭСКАДРИЛЬИ!" if won else "ПОРАЖЕНИЕ"
			lbl_go_sub.text = "Воздух: РФ %d : %d USAF  |  Наземка/ПВО: РФ %d : %d USAF" % [
				int(score["RU"]), int(score["US"]), int(ground_kills["RU"]), int(ground_kills["US"])
			]
			gameover_panel.visible = true
			if net_mode == "host" and net_friend_id != 0:
				net_host_ready = false; net_client_ready = false
				_push_lobby_meta()
				_append_net_chat("МАТЧ", "Бой завершён (%s победа). Лобби готово к реваншу!" % ("ВКС РФ" if win_fac == "RU" else "USAF"))
				_rpc_host_match_over.rpc_id(net_friend_id, win_fac, lbl_go_sub.text, false)


func _step_dying_jet(j: AircraftSpecs.Jet, dt: float) -> void:
	# Dramatic War Thunder burning flat-spin / nose-down crash into the desert floor!
	j.dying_timer -= dt
	j.pitch = lerpf(j.pitch, -0.96, 1.0 - exp(-0.85 * dt))
	j.bank += j.spin_rate * dt
	j.yaw += j.spin_rate * 0.28 * dt
	j.set_basis_from_euler(j.pitch, j.yaw, j.bank)
	j.speed = maxf(110.0, j.speed * exp(-0.08 * dt))
	j.vel = j.forward() * (j.speed * 0.86) + Vector3(0.0, -56.0 - (16.0 - j.dying_timer) * 4.5, 0.0)
	j.pos += j.vel * dt
	if j.root != null and is_instance_valid(j.root):
		j.root.position = j.pos
		j.root.basis = j.rot

	# Auto-eject AI pilot with a visible 16-gore orange/white parachute before ground impact!
	if not j.ai_ejected and not j.is_player and j.dying_timer < 15.1 and j.pos.y > WorldBuilder.terrain_height(j.pos.x, j.pos.z) + 120.0:
		j.ai_ejected = true
		_spawn_ai_ejection_chute(j)

	# Secondary sparks/debris flaking off burning zones (localized flame tongues + soot handled by _step_jet_fires_and_debris!)
	j.crash_fire_cd -= dt
	if j.crash_fire_cd <= 0.0:
		j.crash_fire_cd = 0.14
		var src_l: Vector3 = (j.fire_spots[0]["local"] as Vector3) if not j.fire_spots.is_empty() else Vector3(0.0, 0.0, 6.0)
		var fpos := j.pos + j.rot * src_l
		vfx.spawn_smoke(fpos, 1, randf_range(1.9, 3.1), randf_range(3.2, 5.2), Vector3(randf_range(-5, 5), 10.0, randf_range(-5, 5)), 2.55)
		if randf() < 0.28:
			vfx.spawn_debris(fpos, j.vel * 0.45 + Vector3(randf_range(-32, 32), randf_range(8, 35), randf_range(-32, 32)), 1, true)

	var gy := maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
	if j.pos.y <= gy + 9.0 or j.dying_timer <= 0.0:
		var hit_g := j.pos.y <= gy + 24.0
		var ipos := Vector3(j.pos.x, gy + 3.0, j.pos.z) if hit_g else j.pos
		_spawn_expl_with_sfx(ipos, 4.4 if hit_g else 3.2, true, hit_g, hit_g)
		vfx.spawn_debris(ipos + Vector3(0, 10, 0), j.vel * 0.25 + Vector3(0, 95, 0), 14, false)
		j.state = "dead"
		if j.root != null and is_instance_valid(j.root):
			j.root.visible = false


func _spawn_ai_ejection_chute(j: AircraftSpecs.Jet) -> void:
	if ai_chutes.size() >= 10:
		return
	var r := Node3D.new()
	r.position = j.pos + j.up_vec() * 14.0
	var pb := AircraftBuilder.build_detailed_pilot_and_seat(j.faction, String(j.spec.get("id", "")))
	var seat_n: Node3D = pb["seat"]
	seat_n.visible = false
	r.add_child(pb["root"])
	var ch := AircraftBuilder.build_parachute_canopy()
	ch.position = Vector3(0.0, 0.85, 0.0)
	ch.scale = Vector3(0.2, 0.2, 0.2)
	r.add_child(ch)
	r.scale = Vector3(1.85, 1.85, 1.85)
	world_root.add_child(r)
	vfx.spawn_smoke(j.pos + j.up_vec() * 6.0, 0, 2.0, 1.8, Vector3(0, 16, 0), 2.2)
	ai_chutes.append({"root": r, "chute": ch, "pos": r.position, "vel": j.vel * 0.20 + Vector3(0, 32.0, 0), "age": 0.0})


func _step_living_desert(dt: float) -> void:
	# 1. 168 GPU-instanced live INDESTRUCTIBLE 3D highway vehicles (KamAZ, Stryker 8x8, HMMWV, pickup — 4 draw calls!)
	if not traffic_mms.is_empty() and not traffic_list.is_empty():
		for i in range(traffic_list.size()):
			var tv: Dictionary = traffic_list[i]
			var t := float(tv["t"]) + (float(tv["spd"]) * float(tv["sign"]) * dt) / float(tv["len"])
			if t > 1.0: t = 0.0
			elif t < 0.0: t = 1.0
			tv["t"] = t
			var d2: Vector2 = tv["d2"]
			var sgn := float(tv["sign"])
			var p2: Vector2 = (tv["a"] as Vector2).lerp(tv["b"], t) + (tv["perp"] as Vector2)
			var py := WorldBuilder.road_surface_y(p2.x, p2.y)
			var py_f := WorldBuilder.road_surface_y(p2.x + d2.x * sgn * 5.0, p2.y + d2.y * sgn * 5.0)
			var vt := int(tv["vtype"])
			var pitch_s := clampf(atan2(py_f - py, 5.0), -0.32, 0.32) * (-1.0 if vt == 0 else 1.0)
			if vt >= 0 and vt < traffic_mms.size():
				var bs := Basis(Vector3.UP, float(tv["yaw"])) * Basis(Vector3.RIGHT, pitch_s)
				(traffic_mms[vt] as MultiMesh).set_instance_transform(int(tv["slot"]), Transform3D(bs.scaled(tv["sc"]), Vector3(p2.x, py + 0.04, p2.y)))

	# 2. Patrolling desert-camo MBT tank columns + rolling dusty sand trails
	var spawn_tank_dust := false
	ambient_dust_cd -= dt
	if ambient_dust_cd <= 0.0:
		ambient_dust_cd = 0.36
		spawn_tank_dust = true
	for gt in ground_targets:
		if bool(gt.get("alive", false)) and bool(gt.get("moving", false)):
			var pa: Vector2 = gt["patrol_a"]; var pb: Vector2 = gt["patrol_b"]
			var slen := maxf(1.0, pa.distance_to(pb))
			var pt := float(gt["patrol_t"]) + (float(gt["move_spd"]) * float(gt["patrol_dir"]) * dt) / slen
			if pt >= 0.96: pt = 0.96; gt["patrol_dir"] = -1.0
			elif pt <= 0.04: pt = 0.04; gt["patrol_dir"] = 1.0
			gt["patrol_t"] = pt
			var p2 := pa.lerp(pb, pt) + (gt["lat_off"] as Vector2)
			var gy := maxf(4.0, WorldBuilder.terrain_height(p2.x, p2.y))
			gt["pos"] = Vector3(p2.x, gy + 3.2, p2.y)
			var tn: Node3D = gt["node"]
			var d2 := (pb - pa).normalized() * float(gt["patrol_dir"])
			if tn != null and is_instance_valid(tn):
				tn.position = Vector3(p2.x, gy, p2.y)
				tn.rotation.y = atan2(-d2.x, -d2.y)
			if spawn_tank_dust and (gt["pos"] as Vector3).distance_squared_to(cam.position) < 9500.0 * 9500.0:
				var back_p := Vector3(p2.x - d2.x * 8.0, gy + 2.2, p2.y - d2.y * 8.0)
				vfx.spawn_smoke(back_p, 4, randf_range(1.6, 2.7), randf_range(2.6, 4.2), Vector3(14.0, 2.8, 5.0), 2.8)

	# 2b. Blazing dry desert jet-wash sand kick-up behind low-flying / runway jets + tarmac dust gusts!
	dust_wash_cd -= dt
	if dust_wash_cd <= 0.0:
		dust_wash_cd = 0.075
		if player_jet != null and player_jet.state != "dead":
			var p_gnd := maxf(18.0, WorldBuilder.terrain_height(player_jet.pos.x, player_jet.pos.z))
			var p_agl := player_jet.pos.y - p_gnd
			if p_agl < 135.0 and (player_jet.throttle > 0.25 or player_jet.speed > 45.0):
				var prox := clampf(1.0 - p_agl / 135.0, 0.0, 1.0)
				var pwr := clampf(player_jet.throttle + (0.65 if player_jet.afterburner else 0.0), 0.25, 1.65)
				var back_v: Vector3 = -player_jet.forward()
				var right_v: Vector3 = player_jet.right_vec()
				var wash_cnt := 2 if (player_jet.afterburner or p_agl < 42.0) else 1
				for wi in range(wash_cnt):
					var side := (1.0 if wi == 0 else -1.0) * randf_range(2.2, 10.0 + (1.0 - prox) * 14.0)
					var wpos := Vector3(
						player_jet.pos.x + back_v.x * randf_range(16.0, 32.0) + right_v.x * side,
						p_gnd + randf_range(1.4, 4.8),
						player_jet.pos.z + back_v.z * randf_range(16.0, 32.0) + right_v.z * side
					)
					var wvel := Vector3(
						back_v.x * 26.0 * pwr + right_v.x * side * 1.4 + 12.0,
						randf_range(3.5, 10.5) * prox * pwr,
						back_v.z * 26.0 * pwr + right_v.z * side * 1.4 + 4.0
					)
					vfx.spawn_smoke(wpos, 4, randf_range(2.1, 4.2) * (0.65 + 0.55 * prox) * minf(pwr, 1.35), randf_range(1.8, 3.2), wvel, 2.75)
	if spawn_tank_dust and cam != null:
		var c_gnd := maxf(18.0, WorldBuilder.terrain_height(cam.position.x, cam.position.z))
		if cam.position.y - c_gnd < 320.0:
			# Ambient wind-swept ground dust wisps drifting across desert tarmac & plains
			var ang := randf_range(0.0, TAU)
			var dist := randf_range(42.0, 185.0)
			var dp := Vector3(cam.position.x + cos(ang) * dist, c_gnd + randf_range(1.2, 5.5), cam.position.z + sin(ang) * dist)
			vfx.spawn_smoke(dp, 4, randf_range(3.2, 6.2), randf_range(3.6, 5.6), Vector3(19.0, randf_range(0.4, 2.0), 6.5), 1.95)

	# 3. Drifting oil refinery gas-flare dark smoke plumes
	if not flare_positions.is_empty():
		flare_smoke_cd -= dt
		if flare_smoke_cd <= 0.0:
			flare_smoke_cd = 0.42
			for fp in flare_positions:
				if (fp as Vector3).distance_squared_to(cam.position) < 28000.0 * 28000.0:
					vfx.spawn_smoke(fp + Vector3(0, 6.0, 0), 1, 2.8, 5.2, Vector3(11.0, 18.0, 4.0), 2.4)

	# 4. AI ejected rescue parachutes descending peacefully to the desert sand
	for ci in range(ai_chutes.size() - 1, -1, -1):
		var ac: Dictionary = ai_chutes[ci]
		var age := float(ac["age"]) + dt
		ac["age"] = age
		var ch: Node3D = ac["chute"]
		var r: Node3D = ac["root"]
		if r == null or not is_instance_valid(r):
			ai_chutes.remove_at(ci); continue
		var infl := clampf(age / 0.85, 0.15, 1.0)
		ch.scale = Vector3(infl, infl, infl)
		var vel: Vector3 = ac["vel"]
		vel.x *= exp(-1.8 * dt); vel.z *= exp(-1.8 * dt)
		vel.y = lerpf(vel.y, -7.2, 1.0 - exp(-2.5 * dt))
		var pos: Vector3 = (ac["pos"] as Vector3) + vel * dt
		var gy := maxf(0.0, WorldBuilder.terrain_height(pos.x, pos.z))
		if pos.y <= gy + 1.0 or age > 75.0:
			r.queue_free(); ai_chutes.remove_at(ci); continue
		ac["pos"] = pos; ac["vel"] = vel
		r.position = pos
		r.rotation = Vector3(sin(age * 1.4) * 0.11, 0.0, cos(age * 1.1) * 0.09)


# ---------- Smart AI Squadron 7v7 ----------
func _assign_ai_targets() -> void:
	for fac in ["RU", "US"]:
		var efac := "US" if fac == "RU" else "RU"
		var bots := []; var enemies := []
		for j in jets:
			if j.state != "flying": continue
			if j.faction == fac and not j.is_player: bots.append(j)
			elif j.faction == efac: enemies.append(j)
		if bots.is_empty() or enemies.is_empty(): continue
		var claimed := {}
		for b in bots:
			var found := false
			for e in enemies:
				if e.uid == b.ai_target_uid and not claimed.has(e.uid):
					claimed[e.uid] = true; found = true; break
			if not found: b.ai_target_uid = ""
		for b in bots:
			if b.ai_target_uid != "": continue
			var best: AircraftSpecs.Jet = null; var best_d := 1e9
			for e in enemies:
				if claimed.has(e.uid): continue
				var d: float = b.pos.distance_to(e.pos)
				if AircraftSpecs.effective_rcs(e) < 0.70 and d > 7800.0: continue
				if d < best_d: best_d = d; best = e
			if best == null:
				for e in enemies:
					var d: float = b.pos.distance_to(e.pos)
					if d < best_d: best_d = d; best = e
			if best != null:
				b.ai_target_uid = best.uid; claimed[best.uid] = true


func _step_bot(j: AircraftSpecs.Jet, dt: float) -> void:
	j.prev_pos = j.pos
	if j.crank_timer > 0.0: j.crank_timer = maxf(0.0, j.crank_timer - dt)
	if j.chaff_active > 0.0: j.chaff_active = maxf(0.0, j.chaff_active - dt)

	j.ai_think_cd -= dt
	if j.ai_think_cd <= 0.0:
		j.ai_think_cd = 0.12
		var inc = null; var inc_d := 6500.0
		for m in missiles:
			if _missile_targets_jet(m, j):
				var d: float = (m["pos"] as Vector3).distance_to(j.pos)
				if d < inc_d: inc_d = d; inc = m
		if inc != null and inc_d < 3900.0 and j.flare_cd <= 0.0:
			if String(inc["seeker"]) == "IR" and randf() < 0.78:
				_deploy_flares(j)
			elif String(inc["seeker"]) == "ARH" and randf() < 0.35:
				_deploy_flares(j) # chaff!

		var calc_dir := j.forward()
		var des_thr := 0.84
		if inc != null:
			var to_m: Vector3 = ((inc["pos"] as Vector3) - j.pos).normalized()
			calc_dir = Vector3(-to_m.z * j.evade_dir, -0.34 if String(inc["seeker"]) == "ARH" else 0.18, to_m.x * j.evade_dir).normalized()
			des_thr = 1.15 if String(inc["seeker"]) == "ARH" else 0.48
		else:
			var bomber_ran := false
			if bool(j.spec.get("is_bomber", false)) and (int(j.ammo["kab"]) > 0 or int(j.ammo["fab"]) > 0):
				var best_gt = null; var best_gd := 1e9
				for gt in ground_targets:
					if gt["alive"] and String(gt["faction"]) != j.faction:
						var dg := j.pos.distance_to(gt["pos"])
						if dg < best_gd: best_gd = dg; best_gt = gt
				if best_gt != null:
					bomber_ran = true
					var gpos: Vector3 = best_gt["pos"]
					calc_dir = (Vector3(gpos.x, gpos.y + 880.0, gpos.z) - j.pos).normalized()
					des_thr = 0.90
					var h_dist := Vector2(j.pos.x - gpos.x, j.pos.z - gpos.z).length()
					if h_dist < 4200.0 and int(j.ammo["kab"]) > 0 and float(j.cd[3]) <= 0.0:
						_drop_bomb(j, "KAB", best_gt); j.cd[3] = 3.0
					elif h_dist < 1550.0 and int(j.ammo["fab"]) > 0 and float(j.cd[4]) <= 0.0:
						_drop_bomb(j, "FAB", null); j.cd[4] = 0.72

			if not bomber_ran:
				var tgt: AircraftSpecs.Jet = null
				for e in jets:
					if e.uid == j.ai_target_uid and e.state == "flying": tgt = e; break
				if tgt == null:
					for e in jets:
						if e.faction != j.faction and e.state == "flying": tgt = e; break
				if tgt != null:
					var d := j.pos.distance_to(tgt.pos)
					var lead_vel := tgt.vel
					var aim_pt := tgt.pos + lead_vel * clampf(d / 1250.0, 0.14, 1.25)
					var head_on := j.forward().dot(tgt.forward()) < -0.65 and d < 2200.0 and d > 650.0
					if d > 8500.0 or j.crank_timer > 0.0 or head_on:
						var to_t := (aim_pt - j.pos).normalized()
						var off_d := 1600.0 if head_on else 2800.0
						aim_pt += Vector3(-to_t.z * j.flank_side * off_d, 240.0 if head_on else 0.0, to_t.x * j.flank_side * off_d)
					calc_dir = (aim_pt - j.pos).normalized()
					var ang := acos(clampf(j.forward().dot((tgt.pos - j.pos).normalized()), -1.0, 1.0))
					var tgt_rcs := AircraftSpecs.effective_rcs(tgt)
					var rdr_mul := 1.0 if bool(radar_alive.get(j.faction, true)) else 0.60
					var arh_max := 15500.0 * float(j.spec["rmul"]) * rdr_mul * pow(tgt_rcs, 2.2)
					var diff_b := settings.get_diff_params()
					var b_cd_m := float(diff_b["bot_fire_cd"]) if (j.faction != selected_faction) else 1.0
					var can_msl_tgt := true
					if tgt.is_player:
						if match_time < 10.0 or _count_incoming_missiles(tgt) >= int(diff_b.get("max_inc_msl", 2)):
							can_msl_tgt = false
					if can_msl_tgt and d > 3500.0 and d < arh_max and ang < 0.28 and int(j.ammo["arh"]) > 0 and float(j.cd[2]) <= 0.0:
						if WorldBuilder.has_terrain_los(j.pos, tgt.pos, 12, 5.0):
							_fire_missile(j, tgt, "ARH"); j.cd[2] = randf_range(9.5, 14.5) * b_cd_m; j.crank_timer = 4.2; j.evade_dir = -j.evade_dir
					elif can_msl_tgt and d > 920.0 and d < 6100.0 and ang < 0.34 and int(j.ammo["ir"]) > 0 and float(j.cd[1]) <= 0.0:
						if WorldBuilder.has_terrain_los(j.pos, tgt.pos, 10, 4.0):
							_fire_missile(j, tgt, "IR"); j.cd[1] = randf_range(8.0, 12.5) * b_cd_m
					elif d < 2100.0 and ang < 0.18:
						_fire_cannon(j)

		# Separation from allies & terrain avoidance
		for a in jets:
			if a != j and a.faction == j.faction and a.state == "flying":
				var da := j.pos.distance_to(a.pos)
				if da > 1.0 and da < 2800.0:
					calc_dir += (j.pos - a.pos).normalized() * ((2800.0 - da) / 2800.0)
		var ahead_p := j.pos + j.forward() * 680.0
		var gy_chk := maxf(0.0, maxf(WorldBuilder.terrain_height(j.pos.x, j.pos.z), WorldBuilder.terrain_height(ahead_p.x, ahead_p.z)))
		if j.pos.y < gy_chk + 420.0:
			calc_dir.y = maxf(calc_dir.y, 0.58)
		if absf(j.pos.x) > AircraftSpecs.WORLD_LIMIT * 0.84 or absf(j.pos.z) > AircraftSpecs.WORLD_LIMIT * 0.84:
			calc_dir = Vector3(-j.pos.x, 0.0, -j.pos.z).normalized()
		j.ai_des_dir = calc_dir.normalized()
		j.ai_des_thr = des_thr

	var des_dir := j.ai_des_dir
	var diff_bt := float(settings.get_diff_params()["bot_turn"]) if (net_mode == "solo" and j.faction != selected_faction) else 1.0
	var ace_mul := (1.06 * diff_bt) if (net_mode == "solo" and j.faction != selected_faction) else 1.0
	var dmg_turn := lerpf(0.48, 1.0, j.sub_controls) / j.mass_ratio
	var des_yaw := atan2(-des_dir.x, -des_dir.z)
	var dy := wrapf(des_yaw - j.yaw, -PI, PI)
	var max_dy := float(j.spec["turn"]) * ace_mul * dmg_turn * dt
	j.yaw += clampf(dy, -max_dy, max_dy)
	var des_pitch := clampf(asin(clampf(des_dir.y, -0.84, 0.84)), -0.92, 0.92)
	j.pitch = lerpf(j.pitch, des_pitch, 1.0 - exp(-3.2 * dt))
	var tgt_bank := clampf(dy * 0.90 + j.asym_roll_torque * 0.4, -1.15, 1.15)
	j.bank = lerpf(j.bank, tgt_bank, 1.0 - exp(-5.8 * dt))
	j.in_roll = clampf(-dy * 1.4, -1.0, 1.0)
	j.in_pitch = clampf((des_pitch - j.pitch) * 2.5 + absf(dy) * 0.8, -1.0, 1.0)
	j.in_yaw = clampf(-dy * 0.6, -1.0, 1.0)
	j.set_basis_from_euler(j.pitch, j.yaw, j.bank)
	j.g_load = lerpf(j.g_load, clampf(1.0 + absf(dy) * 5.2, 1.0, 9.2), 1.0 - exp(-5.0 * dt))
	j.aoa_rad = clampf(j.g_load * 0.025, 0.0, 0.30)

	j.throttle = lerpf(j.throttle, j.ai_des_thr, 1.0 - exp(-2.5 * dt))
	j.afterburner = j.throttle > 1.01 and j.sub_engine > 0.42
	var spd_mul := lerpf(0.45, 1.0, j.sub_engine) / (1.0 + j.payload_drag * 0.30)
	var tgt_spd := float(j.spec["max_spd"]) * (1.22 if j.afterburner else j.throttle) * spd_mul
	# Energy bleed on tight turn & dive gravity
	tgt_spd -= maxf(0.0, j.g_load - 2.0) * 14.0
	j.speed = lerpf(j.speed, clampf(tgt_spd, float(j.spec["min_spd"]) * 0.88, float(j.spec["max_spd"]) * 1.32), 1.0 - exp(-2.0 * dt))
	j.speed = clampf(j.speed - sin(j.pitch) * 24.0 * dt, float(j.spec["min_spd"]) * 0.82, float(j.spec["max_spd"]) * 1.38)
	j.vel = j.forward() * j.speed
	j.pos += j.vel * dt
	var gy := maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
	j.pos.y = clampf(j.pos.y, gy + 95.0, 5600.0)


func _check_sonic_boom(j: AircraftSpecs.Jet, dt: float) -> void:
	if j.boom_cd > 0.0:
		j.boom_cd = maxf(0.0, j.boom_cd - dt)
	if j.state != "flying":
		j.was_supersonic = false; j.was_hypersonic = false
		return
	var mach := j.mach()
	if mach >= 1.0 and not j.was_supersonic and j.boom_cd <= 0.0:
		j.was_supersonic = true; j.boom_cd = 3.5
		var d := j.pos.distance_to(cam.position)
		if j.is_player or d < 4800.0:
			vfx.spawn_vapor_cone(j, false)
			_play_sfx_bus("sonic_boom", -2.0 if j.is_player else lerpf(-16.0, -5.0, 1.0 - d / 4800.0), SettingsManager.BUS_ENV, 0.04)
		if j.is_player:
			shake_mag = maxf(shake_mag, 0.18)
			_show_banner("ЗВУКОВОЙ БАРЬЕР ПРОЙДЕН  //  MACH %.2f" % mach, Color(0.92, 0.74, 0.28), 2.4)
	elif mach < 0.94:
		j.was_supersonic = false
	if mach >= 5.0 and not j.was_hypersonic:
		j.was_hypersonic = true
		if j.is_player:
			vfx.spawn_vapor_cone(j, true)
			_play_sfx_bus("sonic_boom", -3.0, SettingsManager.BUS_ENV, 0.02)
			shake_mag = maxf(shake_mag, 0.24)
			_show_banner("🔥 ГИПЕРЗВУК MACH %.1f!" % mach, Color(0.68, 0.52, 1.0), 2.8)
	elif mach < 4.5:
		j.was_hypersonic = false


# ---------- 5 Gimbal-Safe Camera Modes & Multi-Bus Continuous Audio ----------
func _update_pilot_camera_and_audio(p: AircraftSpecs.Jet, dt: float) -> void:
	var home: Vector3 = AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US
	if ils_gates_node:
		ils_gates_node.visible = (p.state == "flying" or p.state == "landing") and p.pos.distance_to(home) < 4800.0
	if ccip_marker_node:
		ccip_marker_node.visible = (p.state == "flying" and p.selected_wpn == 4 and ccip_valid)
		if ccip_marker_node.visible:
			ccip_marker_node.position = ccip_impact_pos + Vector3(0.0, 3.0, 0.0)

	var fwd := p.forward()
	var up := p.up_vec()
	var vel_d := p.vel.normalized() if p.speed > 35.0 else fwd
	var zoom_held := settings.is_action_held("camera_zoom")
	var free_look := settings.is_action_held("camera_freelook")
	var max_ab := float(p.spec["max_spd"]) * (1.44 if bool(p.spec.get("is_hypersonic", false)) else 1.30)
	var spd_r := clampf((p.speed - float(p.spec["min_spd"])) / maxf(1.0, max_ab - float(p.spec["min_spd"])), 0.0, 1.0)

	var base_fov := 72.0 if cam_mode == 1 else (62.0 if p.airbrake else lerpf(64.0, 73.0, spd_r * (1.0 if p.afterburner else 0.55)))
	if zoom_held:
		base_fov = 28.0 if cam_mode == 1 else 26.0
	cam.near = 0.10 if cam_mode == 1 else 0.55
	cam.fov = lerpf(cam.fov, base_fov, 1.0 - exp(-7.5 * dt))

	p.root.visible = (cam_mode != 2)

	# Rock-steady camera in cruise, subtle runway/stall/hit shake
	var rwy_r := 0.025 * clampf(p.speed / 150.0, 0.0, 1.0) if (p.state == "runway" or p.state == "servicing") else 0.0
	var stall_r := p.stall_factor * 0.085
	var cam_sh := minf(0.45, rwy_r + stall_r + shake_mag * 0.38)
	var t_sh := Time.get_ticks_msec() * 0.001
	var sh := Vector3(
		sin(t_sh * 23.0) * 0.52 + sin(t_sh * 13.7) * 0.30,
		cos(t_sh * 19.4) * 0.52 + sin(t_sh * 11.1) * 0.30,
		0.0
	) * cam_sh

	if cam_mode == 0:
		# CHASE CAM: continuous gimbal-free parallel transport
		var norm_follow := FlightPhysics.chase_cam_follow_dir(fwd, vel_d, p.speed, float(p.spec.get("min_spd", 160.0)))
		var tgt_dist := 30.5 if p.airbrake else lerpf(33.0, 38.0, spd_r * (1.0 if p.afterburner else 0.45))
		var tgt_h := 7.0 if p.airbrake else lerpf(7.5, 8.2, spd_r * 0.45)
		cam_dist_smooth = lerpf(cam_dist_smooth, tgt_dist, 1.0 - exp(-5.0 * dt))
		cam_h_smooth = lerpf(cam_h_smooth, tgt_h, 1.0 - exp(-5.0 * dt))

		var cs: Array = FlightPhysics.chase_cam_step(cam_fwd_smooth, cam_up_smooth, norm_follow, up, p.right_vec(), dt)
		cam_fwd_smooth = cs[0]
		cam_up_smooth = cs[1]

		var eff_fwd := cam_fwd_smooth
		var eff_up := (cam_up_smooth - eff_fwd * cam_up_smooth.dot(eff_fwd)).normalized()
		if eff_up.length_squared() < 1e-4:
			eff_up = p.right_vec().cross(eff_fwd).normalized()

		if free_look:
			_apply_orbit_cam(p, 35.0, dt)
		else:
			var cpos := p.pos - eff_fwd * cam_dist_smooth + eff_up * cam_h_smooth
			cpos.y = maxf(cpos.y, WorldBuilder.terrain_height(cpos.x, cpos.z) + 3.5)
			cam.position = cpos + sh
			var look_pt := p.pos + eff_fwd * 115.0
			var ld := (look_pt - cam.position).normalized()
			# Construct strictly orthonormal basis directly from parallel-transported eff_up (zero look_at flip!)
			var lu := eff_up - ld * eff_up.dot(ld)
			if lu.length_squared() < 1e-4:
				lu = up - ld * up.dot(ld)
			if lu.length_squared() < 1e-4:
				lu = p.right_vec().cross(ld)
			lu = lu.normalized()
			var lr := ld.cross(lu).normalized()
			lu = lr.cross(ld).normalized()
			cam.basis = Basis(lr, lu, -ld).orthonormalized()
	elif cam_mode == 1:
		# Lazy-build real 1:1 3D cockpit if player switched into an allied bot jet!
		if p.cockpit_refs.is_empty() and p.root != null and is_instance_valid(p.root):
			var mk_cp := String(p.spec.get("mesh", ""))
			var rig_cp: Dictionary = mesh_rigs.get(mk_cp, {})
			var pal_cp: Array = p.spec.get("pal", [Color(0.50, 0.48, 0.44)])
			var built_cp: Dictionary = CockpitBuilderScript.build_cockpit_interior(p.spec, rig_cp, pal_cp[0])
			var cn_new: Node3D = built_cp["root"]
			p.root.add_child(cn_new)
			p.cockpit_node = cn_new
			p.cockpit_refs = built_cp
			cn_new.visible = true
		# COCKPIT CAM (real 1:1 FlightGear 3D cabin + G-force head sway + [C] freelook + animated controls!)
		var eye_l := p.cockpit_node.position if p.cockpit_node != null else Vector3(0.0, 2.2, -5.8)
		var tgt_dip := clampf((p.g_load - 1.0) * -0.011, -0.075, 0.055)
		cp_g_dip = lerpf(cp_g_dip, tgt_dip, 1.0 - exp(-7.0 * dt))
		var head_lean := Vector3(-clampf(p.ctrl_ail_anim, -1.0, 1.0) * 0.045, cp_g_dip, clampf(p.throttle - 0.7, -0.4, 0.5) * 0.032)
		if free_look:
			var vp_cp := get_viewport().get_visible_rect().size
			if vp_cp.x > 1.0 and vp_cp.y > 1.0:
				var mp_cp := get_viewport().get_mouse_position()
				var nx_cp := clampf((mp_cp.x / vp_cp.x) * 2.0 - 1.0, -1.0, 1.0)
				var ny_cp := clampf((mp_cp.y / vp_cp.y) * 2.0 - 1.0, -1.0, 1.0)
				cp_look_yaw = lerpf(cp_look_yaw, deg_to_rad(-nx_cp * 132.0), 1.0 - exp(-12.0 * dt))
				cp_look_pitch = lerpf(cp_look_pitch, deg_to_rad(clampf(-ny_cp * 72.0, -55.0, 82.0)), 1.0 - exp(-12.0 * dt))
		else:
			cp_look_yaw = lerpf(cp_look_yaw, 0.0, 1.0 - exp(-9.5 * dt))
			cp_look_pitch = lerpf(cp_look_pitch, 0.0, 1.0 - exp(-9.5 * dt))
		var look_basis := Basis(Vector3.UP, cp_look_yaw) * Basis(Vector3.RIGHT, cp_look_pitch)
		cam.position = p.pos + p.rot * (eye_l + head_lean) + sh * 0.085
		cam.basis = (p.rot * look_basis).orthonormalized()
		var is_lk_cp := (locked_target != null and lock_progress >= 0.80) or (locked_ground_target != null and ground_lock_prog >= 0.65)
		var has_inc_cp := false
		for m_cp in missiles:
			if _missile_targets_jet(m_cp, p):
				has_inc_cp = true; break
		CockpitBuilderScript.animate_cockpit(p.cockpit_refs, p, is_lk_cp, has_inc_cp)
	elif cam_mode == 2:
		# NOSE / CLEAN HUD CAM
		cam.position = p.pos + fwd * 14.5 + up * 1.8 + sh * 0.12
		cam.basis = p.rot
	elif cam_mode == 3:
		# CINEMATIC 360 ORBIT CAM
		orbit_angle_x += dt * 0.45
		_apply_orbit_cam(p, 36.0, dt, false)
	else:
		# TARGET PADLOCK CAM (frames player jet while locking gaze on nearest/locked enemy!)
		var tgt := locked_target
		if tgt == null or tgt.state != "flying":
			var bd := 1e9
			for e in jets:
				if e.faction != p.faction and e.state == "flying":
					var d := p.pos.distance_to(e.pos)
					if d < bd: bd = d; tgt = e
		if tgt != null:
			var to_e := (tgt.pos - p.pos).normalized()
			var cpos := p.pos - to_e * 36.0 + Vector3(0.0, 8.5, 0.0)
			cpos.y = maxf(cpos.y, WorldBuilder.terrain_height(cpos.x, cpos.z) + 4.0)
			cam.position = cam.position.lerp(cpos, 1.0 - exp(-8.0 * dt)) + sh * 0.5
			VfxPool.safe_look_at(cam, tgt.pos)
		else:
			cam_mode = 0

	# Multi-bus continuous engine, afterburner, wheel roll, lock & RWR tones
	if eng_player and eng_player.stream != null:
		if not eng_player.playing: eng_player.play()
		var eng_mod := lerpf(0.68, 1.0, p.sub_engine)
		eng_player.pitch_scale = lerpf(0.72, 1.38, clampf(p.throttle, 0.0, 1.18)) * eng_mod
		eng_player.volume_db = lerpf(-24.0, -7.0, clampf(p.throttle, 0.0, 1.0))
	if ab_player and ab_player.stream != null:
		if not ab_player.playing: ab_player.play()
		var tgt_ab := -5.5 if p.afterburner else -58.0
		ab_player.volume_db = lerpf(ab_player.volume_db, tgt_ab, 1.0 - exp(-8.0 * dt))
		ab_player.pitch_scale = lerpf(0.92, 1.10, clampf(p.speed / maxf(1.0, float(p.spec["max_spd"])), 0.0, 1.25))
	if wheel_player and wheel_player.stream != null:
		var rolling := (p.state == "runway" or p.state == "servicing") and p.speed > 4.0
		if rolling:
			if not wheel_player.playing: wheel_player.play()
			var sn := clampf(p.speed / 160.0, 0.0, 1.2)
			wheel_player.pitch_scale = lerpf(0.72, 1.45, sn)
			wheel_player.volume_db = lerpf(-22.0, -4.5, sn)
		elif wheel_player.playing:
			wheel_player.stop()

	var is_air_lk := locked_target != null and lock_progress >= 0.80 and (p.selected_wpn == 1 or p.selected_wpn == 2)
	var is_gnd_lk := locked_ground_target != null and ground_lock_prog >= 0.65 and p.selected_wpn == 3
	var locked_now := is_air_lk or is_gnd_lk
	if locked_now and (not was_locked or lock_beep_cd <= 0.0):
		lock_beep_cd = 1.15
		_play_sfx_bus("lock_tone", -14.5, SettingsManager.BUS_UI, 0.0)
	was_locked = locked_now

	for m in missiles:
		if _missile_targets_jet(m, p) and rwr_beep_cd <= 0.0:
			rwr_beep_cd = 0.65 if String(m["seeker"]) == "ARH" else 0.95
			_play_sfx_bus("rwr", -13.5, SettingsManager.BUS_UI, 0.0)
			break


func _apply_orbit_cam(p: AircraftSpecs.Jet, dist: float, dt: float, use_mouse: bool = true) -> void:
	if use_mouse:
		var vp := get_viewport().get_visible_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var mp := get_viewport().get_mouse_position()
			var nx := clampf((mp.x / vp.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny := clampf(-((mp.y / vp.y) * 2.0 - 1.0), -1.0, 1.0)
			orbit_angle_x = p.yaw - nx * PI
			orbit_angle_y = clampf(ny * 1.05, -0.58, 0.95)
	else:
		if settings.is_action_held("yaw_left"): orbit_angle_x += 1.6 * dt
		if settings.is_action_held("yaw_right"): orbit_angle_x -= 1.6 * dt
	var off := Vector3(sin(orbit_angle_x) * cos(orbit_angle_y) * dist, sin(orbit_angle_y) * dist + 5.2, cos(orbit_angle_x) * cos(orbit_angle_y) * dist)
	var cp := p.pos + off
	cp.y = maxf(cp.y, WorldBuilder.terrain_height(cp.x, cp.z) + 3.5)
	cam.position = cp
	VfxPool.safe_look_at(cam, p.pos)


# ---------- Playable 1:1 SAM / AAA Operator Mode (16 Real Systems · Full 84x84 km Roaming!) ----------
func get_sam_radar_range_m() -> float:
	if sam_spec.is_empty():
		sam_spec = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
	return float(sam_spec.get("radar_km", 58.0)) * 1000.0


func _step_player_sam(dt: float) -> void:
	if player_sam == null or not bool(player_sam["alive"]):
		sam_active = false
		_show_banner("ВАШ ЗРК УНИЧТОЖЕН! ПЕРЕКЛЮЧЕНИЕ В КАБИНУ СОЮЗНОГО ИСТРЕБИТЕЛЯ!", Color(1.0, 0.30, 0.22), 4.5)
		for j in jets:
			if j.faction == selected_faction and j.state == "flying":
				j.is_player = true; player_jet = j; break
		_update_hud_panels()
		return

	var sam: Dictionary = player_sam
	var sp: Dictionary = sam.get("sam_spec", sam_spec)
	if sp.is_empty():
		sp = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
	sam_spec = sp
	var sam_pos: Vector3 = sam["pos"]
	var sam_fac := String(sam["faction"])
	sam_radar_sweep = wrapf(sam_radar_sweep + dt * 2.2, 0.0, TAU)
	sam_fire_cd = maxf(0.0, sam_fire_cd - dt)
	sam_gun_cd = maxf(0.0, sam_gun_cd - dt)
	sam_dust_cd = maxf(0.0, sam_dust_cd - dt)

	var max_l := int(sp.get("long_ammo", 4))
	var has_gun := bool(sp.get("has_gun", false))
	if sam_wpn != 0 and not (sam_wpn == 2 and has_gun):
		sam_wpn = 0
	var rld_s := float(sp.get("reload_s", 11.0))
	var rld_batch := maxi(1, int(sp.get("reload_batch", 2)))
	if int(sam_ammo["long"]) < max_l:
		sam_reload_t += dt
		if sam_reload_t >= rld_s:
			sam_reload_t = 0.0
			var prev_l := int(sam_ammo["long"])
			var next_l := mini(max_l, prev_l + rld_batch)
			sam_ammo["long"] = next_l
			sam_ammo["short"] = 0
			GroundBuilder.sync_sam_visual_ammo(sam, next_l, 0)
			_play_sfx_bus("gear", -8.0, SettingsManager.BUS_ENV, 0.0)
			_show_banner("%s: ДОЗАРЯДКА ЗУР (+%d %s · %d/%d)!" % [String(sp["name"]), next_l - prev_l, String(sp["long_name"]), next_l, max_l], Color(0.32, 0.96, 0.58), 2.2)

	var hold_zoom := settings.is_action_held("camera_zoom") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var eff_tier := maxi(sam_zoom_tier, 2 if (sam_zoom or hold_zoom) else 0)
	var slew_scale: float = float([1.95, 1.05, 0.48, 0.20][clampi(eff_tier, 0, 3)])

	# Keyboard turret slew (full 360 deg yaw & -7..+85 deg overhead pitch!)
	var ky := (1.0 if settings.is_action_held("roll_right") else 0.0) - (1.0 if settings.is_action_held("roll_left") else 0.0)
	var kp := (1.0 if settings.is_action_held("pitch_down") else 0.0) - (1.0 if settings.is_action_held("pitch_up") else 0.0)
	if absf(ky) > 0.01 or absf(kp) > 0.01:
		sam_yaw = wrapf(sam_yaw - ky * slew_scale * dt, -PI, PI)
		sam_pitch = clampf(sam_pitch + kp * slew_scale * 0.80 * dt, -0.12, 1.48)
	elif settings.control_mode == "mouse_kb":
		var vp := get_viewport().get_visible_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var mp := get_viewport().get_mouse_position()
			var nx := clampf((mp.x / vp.x - 0.5) * 2.0, -1.0, 1.0)
			var ny := clampf((mp.y / vp.y - 0.5) * 2.0, -1.0, 1.0)
			var dz_x := 0.0 if absf(nx) < 0.06 else (nx - signf(nx) * 0.06) / 0.94
			var dz_y := 0.0 if absf(ny) < 0.06 else (ny - signf(ny) * 0.06) / 0.94
			sam_yaw = wrapf(sam_yaw - dz_x * slew_scale * dt, -PI, PI)
			sam_pitch = clampf(sam_pitch - dz_y * slew_scale * 0.80 * dt, -0.12, 1.48)

	# UNLIMITED 84x84 KM DESERT MOVEMENT! (No 2.4 km leash — drive through cities, bridges & enemy rear!)
	var mv_f := (1.0 if settings.is_action_held("throttle_up") else 0.0) - (1.0 if settings.is_action_held("throttle_down") else 0.0)
	var mv_r := (1.0 if settings.is_action_held("yaw_right") else 0.0) - (1.0 if settings.is_action_held("yaw_left") else 0.0)
	if absf(mv_f) > 0.01 or absf(mv_r) > 0.01:
		var hf := Vector3(-sin(sam_yaw), 0.0, -cos(sam_yaw))
		var hr := Vector3(cos(sam_yaw), 0.0, -sin(sam_yaw))
		var move_dir := (hf * mv_f + hr * mv_r).normalized()
		var drv_spd := float(sp.get("move_spd", 26.0)) * 1.45
		var nxt_p := sam_pos + move_dir * drv_spd * dt
		nxt_p.x = clampf(nxt_p.x, -39500.0, 39500.0)
		nxt_p.z = clampf(nxt_p.z, -39500.0, 39500.0)
		var gy_pre := maxf(0.4, WorldBuilder.road_surface_y(nxt_p.x, nxt_p.z))
		var resolved_xz := WorldBuilder.resolve_ground_circle(Vector2(nxt_p.x, nxt_p.z), gy_pre, 6.2, 8.5)
		nxt_p.x = resolved_xz.x
		nxt_p.z = resolved_xz.y
		var gy := maxf(0.4, WorldBuilder.road_surface_y(nxt_p.x, nxt_p.z))
		sam_pos = Vector3(nxt_p.x, gy + 4.0, nxt_p.z)
		sam["pos"] = sam_pos
		var tgt_hy := atan2(-move_dir.x, -move_dir.z)
		sam_hull_yaw = wrapf(sam_hull_yaw + clampf(wrapf(tgt_hy - sam_hull_yaw, -PI, PI), -2.4 * dt, 2.4 * dt), -PI, PI)
		sam["hull_yaw"] = sam_hull_yaw
		if sam_dust_cd <= 0.0:
			sam_dust_cd = 0.14
			var perp := Vector3(-move_dir.z, 0.0, move_dir.x)
			for side_s in [-3.2, 3.2]:
				var dp := Vector3(sam_pos.x, gy + 1.4, sam_pos.z) - move_dir * 7.5 + perp * float(side_s)
				vfx.spawn_smoke(dp, 4, randf_range(1.5, 2.6), randf_range(2.2, 3.6), -move_dir * 4.5 + Vector3(8.0, 2.6, 3.0), 2.45)

	var sn: Node3D = sam["node"]
	sn.position = sam_pos - Vector3(0.0, 4.0, 0.0)
	var vroot = sam.get("vroot", null)
	if vroot != null and is_instance_valid(vroot):
		(vroot as Node3D).rotation.y = sam_hull_yaw
	var tnode = sam.get("turret_node", null)
	if tnode != null and is_instance_valid(tnode):
		(tnode as Node3D).rotation.y = sam_yaw - sam_hull_yaw
	var rnode = sam.get("radar_node", null)
	if rnode != null and is_instance_valid(rnode) and sam_radar_on:
		(rnode as Node3D).rotation.y += dt * 2.1
	var gnode = sam.get("guns_node", null)
	if gnode != null and is_instance_valid(gnode) and String(sp.get("launch_style", "")) != "vls_cold":
		var sid_p := String(sp.get("id", ""))
		if sid_p in ["bukm2", "pantsir", "tunguska", "hawk", "adats", "gepard", "osa", "crotale"]:
			(gnode as Node3D).rotation.x = clampf(sam_pitch, -0.08, 1.32)

	var aim_dir := Vector3(-sin(sam_yaw) * cos(sam_pitch), sin(sam_pitch), -cos(sam_yaw) * cos(sam_pitch)).normalized()
	var cam_piv := sam_pos + Vector3(0.0, 12.5, 0.0)

	# Full theater-scale Terrain-LOS-aware radar target lock (up to 58 km for S-400 & Patriot GEM-T!)
	var best_t: AircraftSpecs.Jet = null; var best_ang := 0.28
	if sam_radar_on and sam_wpn == 0:
		var max_r := float(sp.get("long_km", 42.0)) * 1000.0
		for j in jets:
			if j.faction == sam_fac or j.state != "flying": continue
			var j_agl: float = float(j.pos.y) - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
			if j_agl < 95.0: continue
			var d := sam_pos.distance_to(j.pos)
			if d < max_r * pow(AircraftSpecs.effective_rcs(j), 0.55):
				var ang := acos(clampf(aim_dir.dot((j.pos - cam_piv).normalized()), -1.0, 1.0))
				if ang < best_ang and WorldBuilder.has_terrain_los(cam_piv, j.pos, 18, 4.0):
					best_ang = ang; best_t = j
	if best_t != null:
		if locked_target != best_t: locked_target = best_t; lock_progress = 0.0
		lock_progress = minf(1.0, lock_progress + dt * 1.65)
		if lock_progress >= 0.72 and lock_beep_cd <= 0.0:
			lock_beep_cd = 0.48; _play_sfx_bus("sam_radar_lock", -8.5, SettingsManager.BUS_UI, 0.0)
	else:
		locked_target = null; lock_progress = 0.0

	var want_fire := settings.is_action_held("fire_gun") or settings.is_action_held("fire_aam") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if want_fire:
		if sam_wpn == 2 and has_gun:
			if sam_gun_cd <= 0.0:
				sam_gun_cd = float(sp.get("gun_cd", 0.055))
				var g_rng := float(sp.get("gun_range", 4800.0))
				var g_dmg := float(sp.get("gun_dmg", 24.0))
				var b_spd := 1850.0; var fd := aim_dir; var ba := 0.16
				for e in jets:
					if e.faction == sam_fac or e.state != "flying": continue
					var d := cam_piv.distance_to(e.pos)
					if d > 50.0 and d < g_rng:
						var lead: Vector3 = e.pos + e.vel * (d / b_spd)
						var dr := (lead - cam_piv).normalized()
						var ang := acos(clampf(aim_dir.dot(dr), -1.0, 1.0))
						if ang < ba: ba = ang; fd = dr
				vfx.spawn_bullet(cam_piv + fd * 9.5, fd * b_spd, sam_fac, g_dmg, g_rng / b_spd + 0.3, null, true)
				_play_sfx_bus(String(sp.get("gun_sfx", "flak_35mm")), -7.5, SettingsManager.BUS_WEAPONS, 0.06)
		elif sam_fire_cd <= 0.0:
			if int(sam_ammo["long"]) <= 0:
				_show_banner("ПУСКОВАЯ ПУСТА (%s) — ИДЁТ ДОЗАРЯДКА!" % String(sp["long_name"]), Color(1.0, 0.65, 0.22), 1.8)
				sam_fire_cd = 0.6
			elif sam_radar_on and (locked_target == null or lock_progress < 0.72):
				var alt_hint := " ИЛИ ЗСУ [2]!" if has_gun else " ИЛИ ЗАСАДА [R]!"
				_show_banner("НЕТ ЗАХВАТА РЛС! НАВЕДИТЕ НА ЦЕЛЬ (%.0f км, H>95м)%s" % [float(sp.get("long_km", 40.0)), alt_hint], Color(1.0, 0.76, 0.24), 2.0)
				sam_fire_cd = 0.5
			else:
				var new_cnt := int(sam_ammo["long"]) - 1
				sam_ammo["long"] = new_cnt
				sam_ammo["short"] = 0
				sam_fire_cd = 1.25 if float(sp.get("long_km", 40.0)) >= 35.0 else 0.78
				var pop := GroundBuilder.pop_sam_launch_slot(sam, true, new_cnt, cam_piv + Vector3(0, 5.5, 0), aim_dir)
				GroundBuilder.sync_sam_visual_ammo(sam, new_cnt, 0)
				_launch_sam_missile(pop["pos"], sam_fac, locked_target if sam_radar_on else null, true, true, pop["dir"], sp)
				var st_lbl := "ХОЛ. СТАРТ " if String(sp.get("launch_style", "")) == "vls_cold" else "ПУСК "
				var mode_lbl := "" if sam_radar_on else " [SACLOS]"
				_show_banner("%s%s%s (осталось %d/%d)" % [st_lbl, String(sp["long_name"]), mode_lbl, new_cnt, max_l], Color(0.36, 0.96, 0.62), 1.6)
				shake_mag = maxf(shake_mag, 0.22)


func _update_sam_camera(dt: float) -> void:
	if player_sam == null: return
	var sam_pos: Vector3 = player_sam["pos"]
	var hold_zoom := settings.is_action_held("camera_zoom") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var eff_tier := maxi(sam_zoom_tier, 2 if (sam_zoom or hold_zoom) else 0)
	var tgt_fov: float = float([66.0, 26.0, 12.0, 4.8][clampi(eff_tier, 0, 3)])
	var aim_dir := Vector3(-sin(sam_yaw) * cos(sam_pitch), sin(sam_pitch), -cos(sam_yaw) * cos(sam_pitch)).normalized()
	var piv := sam_pos + Vector3(0.0, 13.5, 0.0)
	cam.fov = lerpf(cam.fov, tgt_fov, 1.0 - exp(-10.0 * dt))
	if eff_tier >= 2:
		cam_pos_smooth = piv + Vector3(0.0, 6.2, 0.0) + aim_dir * 3.0
		cam_look_smooth = cam_pos_smooth + aim_dir * 800.0
	else:
		var back_d := 34.0 if eff_tier == 0 else 20.0
		var up_h := 11.5 if eff_tier == 0 else 6.5
		var horiz_back := Vector3(sin(sam_yaw), 0.0, cos(sam_yaw))
		var des := piv + horiz_back * back_d - Vector3(0.0, sin(sam_pitch) * 10.0, 0.0) + Vector3(0.0, up_h, 0.0)
		des.y = maxf(des.y, WorldBuilder.terrain_height(des.x, des.z) + 4.8)
		cam_pos_smooth = cam_pos_smooth.lerp(des, 1.0 - exp(-10.0 * dt))
		cam_look_smooth = cam_look_smooth.lerp(piv + aim_dir * 340.0, 1.0 - exp(-12.0 * dt))
	var t_sam := Time.get_ticks_msec() * 0.001
	var sam_sh := Vector3(sin(t_sam * 19.0), cos(t_sam * 15.5), 0.0) * minf(0.18, shake_mag * 0.25)
	cam.position = cam_pos_smooth + sam_sh
	VfxPool.safe_look_at(cam, cam_look_smooth)


# ---------- Input Routing (All Rebindable Actions + Live Key Capture!) ----------
func _input(event: InputEvent) -> void:
	if ui_builder != null and ui_builder.splash_overlay != null:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			ui_builder.dismiss_brand_splash(self)
			get_viewport().set_input_as_handled()
			return
	# Interactive War Thunder 360-degree hangar orbit (drag) & zoom (scroll) in open viewport center!
	if (not running or paused) and (ui_builder == null or ui_builder.splash_overlay == null):
		var vp_sz_h := get_viewport().get_visible_rect().size
		var is_hangar_open := (active_menu_tab == "hangar")
		var left_x := 16.0 if is_hangar_open else (vp_sz_h.x - 326.0)
		var right_x := vp_sz_h.x - 328.0
		var bot_y := vp_sz_h.y - 144.0 if is_hangar_open else vp_sz_h.y - 16.0
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			var in_center := is_hangar_open and mb.position.x > left_x and mb.position.x < right_x and mb.position.y > 56.0 and mb.position.y < bot_y
			if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
				hangar_dragging = mb.pressed and in_center
			elif mb.pressed and in_center and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				hangar_cam_dist = clampf(hangar_cam_dist - 1.8, 12.5, 46.0)
			elif mb.pressed and in_center and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				hangar_cam_dist = clampf(hangar_cam_dist + 1.8, 12.5, 46.0)
		elif event is InputEventMouseMotion and hangar_dragging:
			var mm := event as InputEventMouseMotion
			hangar_cam_angle += mm.relative.x * 0.0065
			hangar_cam_pitch = clampf(hangar_cam_pitch + mm.relative.y * 0.0048, 0.05, 0.58)
	if event is InputEventMouseMotion and running and not paused and game_role in ["tank", "infantry"] and not sandbox_mode:
		var mm_u := event as InputEventMouseMotion
		if urban_combat != null:
			urban_combat.handle_mouse_motion(mm_u.relative, settings.mouse_sens)
	if event is InputEventKey and ui_builder != null and ui_builder.listening_action != "":
		if ui_builder.handle_rebind_event(self, event):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var ek: InputEventKey = event

	if bool(eject_state.get("active", false)):
		if ek.keycode == KEY_SPACE or ek.keycode == KEY_1:
			_on_eject_ally_pressed()
			return
		elif ek.keycode == KEY_F5 or ek.keycode == KEY_2 or settings.matches_key_event(ek, "quick_restart"):
			_on_eject_restart()
			return
		elif ek.keycode == KEY_ESCAPE or ek.keycode == KEY_3 or settings.matches_key_event(ek, "pause"):
			_on_eject_lobby()
			return

	if settings.matches_key_event(ek, "pause") or ek.keycode == KEY_ESCAPE:
		if menu_panel.visible and running and not match_over:
			resume_match()
		else:
			open_pause_menu(false)
		return

	if settings.matches_key_event(ek, "quick_restart") and running and net_mode == "solo":
		if sandbox_mode:
			start_sandbox()
		else:
			start_match()
		return

	if ek.keycode == KEY_F6 and running and not paused and sandbox_mode:
		teleport_sandbox_next_city()
		return

	if not running or paused:
		return

	if game_role in ["tank", "infantry"] and not sandbox_mode:
		if game_role == "tank":
			if settings.matches_key_event(ek, "camera_switch") or ek.keycode == KEY_V:
				urban_combat.cycle_tank_optics(); _update_hud_panels()
		else:
			if ek.keycode == KEY_1:
				urban_combat.switch_infantry_weapon(0); _update_hud_panels()
			elif ek.keycode == KEY_2:
				urban_combat.switch_infantry_weapon(1); _update_hud_panels()
		if settings.matches_key_event(ek, "switch_role") and net_mode == "solo":
			urban_combat.detach_infantry_viewmodel()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			game_role = "pilot"
			for j in jets:
				if j.faction == selected_faction and j.state == "flying":
					j.is_player = true; player_jet = j
					_show_banner("ПЕРЕХОД В КАБИНУ: %s (УЛИЧНЫЙ БОЙ ПРОДОЛЖАЕТСЯ ВНИЗУ!)" % String(j.spec["name"]), Color(0.38, 0.88, 1.0), 3.0)
					_update_hud_panels(); break
		return

	if sam_active:
		var cur_has_gun := bool(sam_spec.get("has_gun", false))
		if ek.keycode == KEY_1:
			sam_wpn = 0; _update_hud_panels()
		elif ek.keycode == KEY_2 or ek.keycode == KEY_3:
			if cur_has_gun:
				sam_wpn = 2; _update_hud_panels()
			else:
				sam_wpn = 0
				_show_banner("У %s нет пушки — только ЗУР [1] (1:1)!" % String(sam_spec.get("name", "ЗРК")), Color(0.98, 0.74, 0.28), 1.8)
				_update_hud_panels()
		elif settings.matches_key_event(ek, "switch_weapon"):
			if cur_has_gun:
				sam_wpn = 2 if sam_wpn == 0 else 0
			else:
				sam_wpn = 0
			_update_hud_panels()
		elif settings.matches_key_event(ek, "camera_switch"):
			sam_zoom_tier = (sam_zoom_tier + 1) % 4
			sam_zoom = (sam_zoom_tier > 0)
			_update_hud_panels()
		elif settings.matches_key_event(ek, "afterburner") or ek.keycode == KEY_R:
			sam_radar_on = not sam_radar_on
			_play_sfx_bus("gear", -9.0, SettingsManager.BUS_UI, 0.0)
			_show_banner("РЛС ЗРК АКТИВНА (%.0f КМ)" % (get_sam_radar_range_m() / 1000.0) if sam_radar_on else "РЛС ВЫКЛЮЧЕНА (ЗАСАДА)", Color(0.32, 0.96, 0.62) if sam_radar_on else Color(0.98, 0.80, 0.30), 2.4)
			_update_hud_panels()
		elif settings.matches_key_event(ek, "switch_role") and net_mode == "solo":
			for j in jets:
				if j.faction == selected_faction and j.state == "flying":
					sam_active = false; j.is_player = true; player_jet = j
					_show_banner("ПЕРЕХОД В КАБИНУ: %s" % String(j.spec["name"]), Color(0.38, 0.88, 1.0), 2.6)
					_update_hud_panels(); break
		return

	if player_jet == null:
		return
	var p := player_jet
	if settings.matches_key_event(ek, "eject"):
		if not bool(eject_state.get("active", false)) and p.state != "dead":
			trigger_ejection()
		return
	if bool(eject_state.get("active", false)):
		return

	# Direct numeric weapon slots 1..5 always remain convenient
	match ek.keycode:
		KEY_1: p.selected_wpn = 0; _update_hud_panels(); return
		KEY_2: p.selected_wpn = 1; _update_hud_panels(); return
		KEY_3: p.selected_wpn = 2; _update_hud_panels(); return
		KEY_4: p.selected_wpn = 3; _update_hud_panels(); return
		KEY_5: p.selected_wpn = 4; _update_hud_panels(); return

	if settings.matches_key_event(ek, "afterburner"):
		p.ab_toggled = not p.ab_toggled
		if p.ab_toggled:
			if p.sub_engine <= 0.42:
				p.ab_toggled = false
				_show_banner("ФОРСАЖ НЕДОСТУПЕН: ДВИГАТЕЛЬ СИЛЬНО ПОВРЕЖДЁН!", Color(1.0, 0.34, 0.22), 2.2)
			else:
				p.apu_active = false
				p.throttle = maxf(p.throttle, 1.05)
				_show_banner("ФОРСАЖ ВКЛЮЧЁН  //  118%", Color(0.98, 0.66, 0.18), 1.6)
		else:
			p.throttle = minf(p.throttle, 0.94)
			_show_banner("● МАКСИМАЛ / КРЕЙСЕР (94%)", Color(0.42, 0.90, 1.0), 1.4)
	elif settings.matches_key_event(ek, "switch_weapon"):
		p.selected_wpn = (p.selected_wpn + 1) % 5
		_update_hud_panels()
	elif settings.matches_key_event(ek, "lock_target"):
		_cycle_manual_target(p)
	elif settings.matches_key_event(ek, "countermeasures"):
		_deploy_flares(p)
		if net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_rpc_client_fire.rpc_id(1, "FLARE", "")
	elif settings.matches_key_event(ek, "salvo_side"):
		p.salvo_mode = (p.salvo_mode + 1) % 3
		var slbls := ["БОРТ ПУСКА: АВТО (ЧЕРЕДОВАНИЕ Л/П)", "БОРТ ПУСКА: СНАЧАЛА ЛЕВОЕ КРЫЛО", "БОРТ ПУСКА: СНАЧАЛА ПРАВОЕ КРЫЛО"]
		_show_banner(slbls[p.salvo_mode], Color(0.96, 0.84, 0.36), 2.2)
	elif settings.matches_key_event(ek, "trim_toggle"):
		settings.auto_trim = not settings.auto_trim
		settings.save_settings()
		ui_builder.sync_settings_widgets(self)
		_show_banner("АВТО-ТРИММЕР АСИММЕТРИИ: %s" % ("ВКЛ" if settings.auto_trim else "ВЫКЛ (РЕАЛЬНЫЙ КРЕН!)"), Color(0.42, 0.94, 0.72), 2.2)
	elif settings.matches_key_event(ek, "camera_switch"):
		cam_mode = (cam_mode + 1) % CAM_MODE_NAMES.size()
		_show_banner("КАМЕРА: %s" % CAM_MODE_NAMES[cam_mode], Color(0.45, 0.90, 1.0), 1.8)
	elif settings.matches_key_event(ek, "wing_sweep"):
		var sw_k := String(p.spec.get("swing_wings", ""))
		if sw_k != "" and sw_k != "f14_fixed":
			p.wing_sweep_mode = (p.wing_sweep_mode + 1) % 3
			var sw_lbls := ["КРЫЛЬЯ: АВТО (ПО МАХУ)", "КРЫЛЬЯ: СТРЕЛА (+СКОРОСТЬ)", "КРЫЛЬЯ: РАСКРЫТЫ (+МАНЁВР)"]
			_play_sfx_bus("gear", -8.0, SettingsManager.BUS_ENGINE, 0.0)
			_show_banner(sw_lbls[p.wing_sweep_mode], Color(0.45, 0.90, 1.0), 2.2)
	elif settings.matches_key_event(ek, "gear_toggle"):
		if p.state == "flying":
			p.gear_down = not p.gear_down; p.takeoff_auto_retract = false
			_play_sfx_bus("gear", -7.0, SettingsManager.BUS_ENGINE, 0.0)
			_show_banner("ШАССИ ВЫПУЩЕНЫ" if p.gear_down else "ШАССИ УБРАНЫ", Color(0.98, 0.85, 0.35), 1.8)
			_update_hud_panels()
	elif settings.matches_key_event(ek, "autoland"):
		var home: Vector3 = AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US
		if p.state == "flying" and Vector2(p.pos.x - home.x, p.pos.z - home.z).length() < 4800.0:
			p.state = "landing"; p.gear_down = true; p.apu_active = true
			_play_sfx_bus("gear", -7.0, SettingsManager.BUS_ENGINE, 0.0)
		elif p.state == "landing":
			p.state = "flying"; p.gear_down = false
			_play_sfx_bus("gear", -7.0, SettingsManager.BUS_ENGINE, 0.0)
		_update_hud_panels()
	elif settings.matches_key_event(ek, "switch_role") and net_mode == "solo":
		if player_sam != null and bool(player_sam["alive"]) and game_role == "sam":
			p.is_player = false; p.root.visible = true; sam_active = true
			_show_banner("ВОЗВРАТ ЗА ПУЛЬТ ЗРК ПВО!", Color(0.32, 0.96, 0.58), 2.2)
			_update_hud_panels(); return
		var allies := []
		for j in jets:
			if j.faction == selected_faction and j.state != "dead" and j.state != "dying":
				allies.append(j)
		if allies.size() > 1:
			p.is_player = false; p.root.visible = true
			var nxt: AircraftSpecs.Jet = allies[(allies.find(p) + 1) % allies.size()]
			nxt.is_player = true; player_jet = nxt
			locked_target = null; manual_target_uid = ""; lock_progress = 0.0; was_locked = false
			_show_banner("ПЕРЕКЛЮЧЕНИЕ НА БОРТ: %s" % String(nxt.spec["name"]), Color(0.40, 0.90, 1.0), 2.2)
			_update_hud_panels()


# ---------- Helpers ----------
func _missile_targets_jet(m: Dictionary, j: AircraftSpecs.Jet) -> bool:
	if bool(m["spoofed"]): return false
	var t = m["target"]
	return (t is AircraftSpecs.Jet) and (t == j)


func _is_low_masked(j: AircraftSpecs.Jet) -> bool:
	return (j.pos.y - maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))) < 200.0


# ---------- HUD & Hangar Text Refresh ----------
func _refresh_hud_hints() -> void:
	if lbl_hud_hints == null: return
	var s := settings
	lbl_hud_hints.text = "[%s/%s]Тяга [%s]Форс [%s]Торм [%s]Трим [%s]Вид" % [
		s.get_primary_key_name("throttle_up"), s.get_primary_key_name("throttle_down"),
		s.get_primary_key_name("afterburner"), s.get_primary_key_name("airbrake"),
		s.get_primary_key_name("trim_toggle"),
		s.get_primary_key_name("camera_switch")
	]


func _update_hud_panels() -> void:
	if not running or not hud_root.visible:
		return
	var ru_a := 0; var us_a := 0
	for j in jets:
		if j.state != "dead" and j.state != "dying":
			if j.faction == "RU": ru_a += 1
			else: us_a += 1
	if sandbox_mode:
		lbl_score.text = "☀ ПЕСОЧНИЦА  ·  180×180 КМ  ·  14 ГОРОДОВ  ·  БЕЗ ВРАГОВ  ·  [F6] СЛЕД. ГОРОД  |  %d FPS" % Engine.get_frames_per_second()
	else:
		var ping_s := ("  |  PING %d мс" % net_ping_ms) if (net_mode != "solo" and net_ping_ms >= 0) else ""
		var tag := " [ОНЛАЙН]" if net_mode != "solo" else (" [ПВО]" if sam_active else "")
		lbl_score.text = "ВКС РФ %d (%d/%d · ПВО:%d)  :  (ПВО:%d · %d/%d) %d USAF%s%s  |  %d FPS" % [
			int(score["RU"]), ru_a, AircraftSpecs.SQUAD_SIZE, int(ground_kills["RU"]),
			int(ground_kills["US"]), us_a, AircraftSpecs.SQUAD_SIZE, int(score["US"]), tag, ping_s, Engine.get_frames_per_second()
		]

	if game_role in ["tank", "infantry"] and not sandbox_mode and urban_combat != null:
		var usum: Dictionary = urban_combat.get_hud_summary()
		var pu: Dictionary = usum.get("player", {})
		if not pu.is_empty():
			var usp: Dictionary = pu["spec"]
			var hp_u := clampf(float(pu["hp"]) / maxf(1.0, float(pu["max_hp"])) * 100.0, 0.0, 100.0)
			lbl_jet_hp.text = "%s  |  %d%%" % [String(usp["name"]), int(hp_u)]
			bar_hp.value = hp_u
			if game_role == "tank":
				var opt_lbl: String = String(["3-е лицо", "1× Прицел", "4× Оптика", "8× Тепловизор"][clampi(int(usum["optic_mode"]), 0, 3)])
				var rld_t := float(pu["fire_cd"])
				var rld_pct := clampf((1.0 - rld_t / maxf(0.1, float(usp["reload_s"]))) * 100.0, 0.0, 100.0)
				lbl_speed_alt.text = "ХОД: %d КМ/Ч  |  ОПТИКА: %s  |  %s" % [int(absf(float(pu["speed"])) * 3.6), opt_lbl, String(usum["city"])]
				lbl_throttle.text = "ОРУДИЕ: %s" % ("ГОТОВО К ВЫСТРЕЛУ!" if rld_t <= 0.05 else ("ЗАРЯЖАНИЕ %.1f с" % rld_t))
				bar_throttle.value = rld_pct
				bar_throttle_fill.bg_color = Color(0.28, 0.96, 0.56) if rld_t <= 0.05 else Color(0.98, 0.62, 0.18)
				lbl_fuel_g.text = "ГОРОДСКОЙ БОЙ · ЗСУ: %dТ/%dП  vs  ВС РФ: %dТ/%dП" % [int(usum["ua_tanks"]), int(usum["ua_inf"]), int(usum["ru_tanks"]), int(usum["ru_inf"])]
				lbl_payload.text = "[ЛКМ] %s · [ПКМ] %s" % [String(usp["gun_name"]), String(usp["mg_name"])]
				lbl_gear_apu.text = "[WASD] движение · [V] оптика 1×/4×/8× · [%s] в самолёт" % settings.get_primary_key_name("switch_role")
				lbl_stealth.text = "АВИАЦИЯ В НЕБЕ НАД ГОРОДОМ! ПОДДЕРЖКА С ВОЗДУХА АКТИВНА"
				var tt := ["[ЛКМ] Пушка", "[ПКМ] Пулемёт", "[V] Оптика", "[WASD] Ход", "ЗСУ / РФ", "[%s] В небо" % settings.get_primary_key_name("switch_role")]
				var ts := ["ГОТОВО" if rld_t <= 0.05 else ("%.1fс" % rld_t), "∞", opt_lbl, "%d км/ч" % int(absf(float(pu["speed"])) * 3.6), "%d:%d" % [int(usum["ua_tanks"]), int(usum["ru_tanks"])], "Авиация"]
				for i in range(6): wpn_slot_titles[i].text = tt[i]; wpn_slot_subs[i].text = ts[i]
			else:
				var slot_i := int(usum["wpn_slot"])
				var rld_i := float(pu["reload_t"])
				lbl_speed_alt.text = "СЕКТОР: %s  |  ОРУЖИЕ: %s" % [String(usum["city"]), String(usp["weapon_name"]) if slot_i == 0 else String(usp["at_name"])]
				lbl_throttle.text = "ПАТРОНЫ: %d / %d%s" % [int(pu["mag"]), int(pu["max_mag"]), " (ПЕРЕЗАРЯДКА...)" if rld_i > 0.0 else ""]
				bar_throttle.value = clampf(float(pu["mag"]) / maxf(1.0, float(pu["max_mag"])) * 100.0, 0.0, 100.0)
				bar_throttle_fill.bg_color = Color(0.32, 0.92, 1.0) if rld_i <= 0.0 else Color(0.98, 0.62, 0.18)
				lbl_fuel_g.text = "ГОРОДСКОЙ БОЙ · ЗСУ: %dТ/%dП  vs  ВС РФ: %dТ/%dП" % [int(usum["ua_tanks"]), int(usum["ua_inf"]), int(usum["ru_tanks"]), int(usum["ru_inf"])]
				lbl_payload.text = "[1] %s · [2] %s ×%d · [G] Гранаты ×%d" % [String(usp["weapon_name"]), String(usp["at_name"]), int(pu["at_ammo"]), int(pu["grenades"])]
				lbl_gear_apu.text = "[ЛКМ] огонь · [ПКМ] прицел · [R] перезарядка · [%s] в самолёт" % settings.get_primary_key_name("switch_role")
				lbl_stealth.text = "ЕДИНОЕ ПОЛЕ БОЯ: ПВО + ТАНКИ + ПЕХОТА + АВИАЦИЯ"
				var it := ["[1] %s" % String(usp["weapon_name"]), "[2] %s" % String(usp["at_name"]), "[G] Граната", "[ПКМ] Прицел", "[R] Перезарядка", "[%s] В небо" % settings.get_primary_key_name("switch_role")]
				var isub := ["%d/%d" % [int(pu["mag"]), int(pu["max_mag"])], "×%d" % int(pu["at_ammo"]), "×%d" % int(pu["grenades"]), "ADS", "МАГ", "Авиация"]
				for i in range(6): wpn_slot_titles[i].text = it[i]; wpn_slot_subs[i].text = isub[i]
		hud_banner_panel.visible = (banner_timer > 0.0 and banner_text != "")
		if hud_banner_panel.visible:
			lbl_banner.text = banner_text; lbl_banner.add_theme_color_override("font_color", banner_color)
		return

	if sam_active and player_sam != null:
		var sam: Dictionary = player_sam
		var sp_hud: Dictionary = sam.get("sam_spec", sam_spec)
		if sp_hud.is_empty(): sp_hud = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
		var max_lh := int(sp_hud.get("long_ammo", 4))
		var has_gun_h := bool(sp_hud.get("has_gun", false))
		var r_km := float(sp_hud.get("radar_km", 58.0))
		var z_tx: String = String(["1×", "3×", "6×", "12×"][clampi(sam_zoom_tier, 0, 3)])
		var hp_p := clampf(float(sam["hp"]) / maxf(1.0, float(sam["max_hp"])) * 100.0, 0.0, 100.0)
		lbl_jet_hp.text = "%s  |  БРОНЯ: %d%%" % [String(sp_hud["name"]), int(hp_p)]
		bar_hp.value = hp_p
		lbl_speed_alt.text = "АЗИМУТ: %03d°  |  УГОЛ: %+d°  |  ОПТИКА: %s" % [int(posmod(rad_to_deg(-sam_yaw), 360.0)), int(rad_to_deg(sam_pitch)), z_tx]
		var lk_p := int(clampf(lock_progress * 100.0, 0.0, 100.0))
		lbl_throttle.text = "ЗАХВАТ РЛС: %d%% %s" % [lk_p, "▲ ПУСК!" if lk_p >= 72 else ("● ПОИСК" if sam_radar_on else "▼ ЗАСАДА (SACLOS)")]
		bar_throttle.value = float(lk_p)
		bar_throttle_fill.bg_color = Color(1.0, 0.24, 0.24) if lk_p >= 72 else Color(0.24, 0.96, 0.56)
		var rld_s_h := float(sp_hud.get("reload_s", 11.0))
		var rld := int(ceilf(maxf(0.0, rld_s_h - sam_reload_t))) if int(sam_ammo["long"]) < max_lh else 0
		var sp_p: Vector3 = sam["pos"]
		lbl_fuel_g.text = "ДОЗАРЯДКА: %s  |  X:%.1f Z:%.1f км" % [(("через %d с" % rld) if rld > 0 else "ПОЛНЫЙ БК"), sp_p.x / 1000.0, sp_p.z / 1000.0]
		lbl_payload.text = "РЛС [R]: %s · [Shift/Ctrl/Q/E]: ход" % (("ВКЛ (%.0f км)" % r_km) if sam_radar_on else "ВЫКЛ (SACLOS)")
		lbl_gear_apu.text = "Тип пуска: %s · [%s]: в самолёт" % [("Холодный ВПУ" if String(sp_hud.get("launch_style", "")) == "vls_cold" else "Наклонный / рельсы"), settings.get_primary_key_name("switch_role")]
		lbl_stealth.text = "Цели < 95м бейте ЗСУ [2]! [V] — зум 1–12×" if has_gun_h else "Чистый ЗРК (1:1, без пушки) · [R] SACLOS · [V] зум"
		var st := [
			"[1] %s" % String(sp_hud["long_name"]),
			("[2] %s" % String(sp_hud["gun_name"])) if has_gun_h else "[2] Пушка",
			"Наведение",
			"[R] Радар РЛС",
			"[V] Оптика",
			"[%s] В самолёт" % settings.get_primary_key_name("switch_role")
		]
		var ss := [
			"%d / %d" % [int(sam_ammo["long"]), max_lh],
			("∞ · %.1fкм" % (float(sp_hud.get("gun_range", 4800.0)) / 1000.0)) if has_gun_h else "НЕТ (1:1)",
			"РЛС · PN" if sam_radar_on else "SACLOS",
			"ВКЛ" if sam_radar_on else "ВЫКЛ",
			z_tx,
			"Смена роли"
		]
		var act_slot := 1 if (sam_wpn == 2 and has_gun_h) else 0
		for i in range(6):
			wpn_slot_titles[i].text = st[i]; wpn_slot_subs[i].text = ss[i]
			var ssb: StyleBoxFlat = wpn_slot_sbs[i]
			if i == act_slot:
				ssb.bg_color = Color(0.08, 0.20, 0.12, 0.92)
				ssb.border_color = Color(0.28, 0.94, 0.52, 0.96)
				ssb.border_width_top = 3
			elif i == 1 and not has_gun_h:
				ssb.bg_color = Color(0.05, 0.04, 0.04, 0.62)
				ssb.border_color = Color(0.26, 0.20, 0.20, 0.45)
				ssb.border_width_top = 1
			else:
				ssb.bg_color = Color(0.042, 0.050, 0.062, 0.84)
				ssb.border_color = Color(0.24, 0.28, 0.34, 0.52)
				ssb.border_width_top = 1
		hud_alert_panel.visible = (locked_target != null and lock_progress >= 0.72 and sam_radar_on)
		if hud_alert_panel.visible:
			hud_alert_sb.bg_color = Color(0.46, 0.08, 0.07, 0.92)
			hud_alert_sb.border_color = Color(1.0, 0.28, 0.20, 0.96)
			lbl_alert.text = "ЗАХВАТ: %s  (%.1f КМ)  //  ОГОНЬ" % [String(locked_target.spec["name"]), Vector3(sam["pos"]).distance_to(locked_target.pos) / 1000.0]
		hud_banner_panel.visible = (banner_timer > 0.0 and banner_text != "")
		if hud_banner_panel.visible:
			lbl_banner.text = banner_text; lbl_banner.add_theme_color_override("font_color", banner_color)
		return

	if player_jet == null: return
	var p := player_jet
	var hp_pct := clampf(p.hp / maxf(1.0, p.max_hp) * 100.0, 0.0, 100.0)
	lbl_jet_hp.text = "%s  |  ХП: %d%%  |  ДВГ:%d%%  ГИДР:%d%%" % [
		String(p.spec["name"]), int(hp_pct), int(p.sub_engine * 100.0), int(p.sub_controls * 100.0)
	]
	bar_hp.value = hp_pct
	bar_hp_fill.bg_color = Color(0.24, 0.92, 0.46) if hp_pct > 55 else (Color(0.98, 0.76, 0.18) if hp_pct > 28 else Color(1.0, 0.24, 0.20))

	var kmh := int(p.kmh()); var mach := p.mach()
	var agl := int(maxf(0.0, p.pos.y - maxf(0.0, WorldBuilder.terrain_height(p.pos.x, p.pos.z))))
	var mtag := " [ФОРСАЖ]" if p.afterburner else (" [ТОРМОЗ]" if p.airbrake else "")
	lbl_speed_alt.text = "СКР: %d км/ч (M%.2f)%s  |  AGL: %d м" % [kmh, mach, mtag, agl]

	var thr_pct := int(clampf(p.throttle * 100.0, 0.0, 118.0))
	lbl_throttle.text = "РУД: %d%%  %s" % [thr_pct, "▼ ВОЗД. ТОРМОЗ" if p.airbrake else ("▲ ФОРСАЖ" if p.afterburner else "● СУХАЯ ТЯГА")]
	bar_throttle.value = float(thr_pct)
	bar_throttle_fill.bg_color = Color(0.98, 0.28, 0.22) if p.airbrake else (Color(1.0, 0.58, 0.14) if p.afterburner else Color(0.22, 0.85, 0.98))

	var leak_s := " [УТЕЧКА!]" if p.fuel_leak > 0.01 else ""
	lbl_fuel_g.text = "ТОПЛ: %d%%%s  |  AoA: %+.1f°  |  %.1f G" % [int(p.fuel), leak_s, rad_to_deg(p.aoa_rad), p.g_load]

	var cg_pct := int(round(p.cg_offset_norm * 100.0))
	var cg_txt := "РОВНО" if abs(cg_pct) < 5 else (("+%d%% ПРАВО" % cg_pct) if cg_pct > 0 else ("+%d%% ЛЕВО" % -cg_pct))
	var salvo_s := "АВТО" if p.salvo_mode == 0 else ("ЛЕВ" if p.salvo_mode == 1 else "ПРАВ")
	lbl_payload.text = "ГРУЗ: +%d кг (×%.2f) | БАЛАНС: %s | ПУСК:%s" % [int(p.payload_mass_kg), p.mass_ratio, cg_txt, salvo_s]
	lbl_payload.add_theme_color_override("font_color", Color(1.0, 0.38, 0.26) if abs(cg_pct) > 35 else (Color(1.0, 0.82, 0.30) if abs(cg_pct) >= 5 else Color(0.62, 0.94, 0.74)))

	lbl_gear_apu.text = "ШАССИ: %s | РЕЖИМ: %s | ВИД: %s" % [
		"ВЫП." if p.gear_down else "УБР.",
		"ЭДСУ",
		CAM_MODE_NAMES[cam_mode].split(" ")[0]
	]
	lbl_gear_apu.add_theme_color_override("font_color", Color(0.95, 0.80, 0.30) if p.gear_down else Color(0.36, 0.90, 0.56))

	var eff_rcs := AircraftSpecs.effective_rcs(p)
	var base_st := float(p.spec["stealth"])
	var low_m := _is_low_masked(p) and p.state == "flying"
	var st_part := "СТЕЛС: ПРИЗРАК (ЭПР %.2f)" % eff_rcs if base_st <= 0.38 else ("СТЕЛС: %s (ЭПР %.2f)" % ["ЗАСВЕТ ФОРСАЖ" if p.afterburner else "СКРЫТ", eff_rcs] if base_st <= 0.68 else "ЭПР: %.2f" % eff_rcs)
	lbl_stealth.text = st_part + (" · ПВО СЛЕПЫ (<200м)" if low_m else "")
	lbl_stealth.add_theme_color_override("font_color", Color(0.28, 0.96, 0.72) if (low_m or (base_st <= 0.68 and not p.afterburner)) else Color(0.76, 0.84, 0.92))

	# 6 Weapon slots
	var wn: Array = p.spec["wpns"]
	var no_fl := bool(p.spec.get("no_flares", false))
	var k_cm := settings.get_primary_key_name("countermeasures")
	var titles := ["[1] " + String(wn[0]), "[2] " + String(wn[1]), "[3] " + String(wn[2]), "[4] " + String(wn[3]), "[5] " + String(wn[4]), "[%s] ЛТЦ+ДО" % k_cm]
	var is_ss_wpn := (String(p.spec.get("id", "")) == "su24m_ua" and String(p.spec.get("kab_id", "")) == "storm_shadow")
	var subs := [
		"∞ · [%s]" % settings.get_primary_key_name("fire_gun"),
		"%d · ИК [%s]" % [int(p.ammo["ir"]), settings.get_primary_key_name("fire_aam")],
		"%d · РЛС [%s]" % [int(p.ammo["arh"]), settings.get_primary_key_name("fire_aam")],
		"%d · %s [%s]" % [int(p.ammo["kab"]), "КР TERCOM" if is_ss_wpn else "КАБ", settings.get_primary_key_name("fire_agm")],
		"%d · ФАБ [%s]" % [int(p.ammo["fab"]), settings.get_primary_key_name("fire_agm")],
		"НЕТ" if no_fl else "%d шт." % int(p.ammo["flares"])
	]
	for i in range(6):
		wpn_slot_titles[i].text = titles[i]; wpn_slot_subs[i].text = subs[i]
		var act := (i == p.selected_wpn)
		var ssb: StyleBoxFlat = wpn_slot_sbs[i]
		if act:
			var bg_a := Color(0.10, 0.13, 0.16, 0.94)
			var bd_a := Color(0.84, 0.89, 0.94, 0.96)
			if i == 1:
				bg_a = Color(0.16, 0.12, 0.04, 0.94); bd_a = Color(0.96, 0.72, 0.18, 0.98)
			elif i == 2:
				bg_a = Color(0.20, 0.06, 0.05, 0.94); bd_a = Color(1.0, 0.28, 0.22, 0.98)
			elif i == 3:
				bg_a = Color(0.05, 0.14, 0.17, 0.94); bd_a = Color(0.32, 0.86, 0.96, 0.98)
			elif i == 4:
				bg_a = Color(0.06, 0.16, 0.09, 0.94); bd_a = Color(0.28, 0.92, 0.48, 0.98)
			ssb.bg_color = bg_a
			ssb.border_color = bd_a
			ssb.border_width_top = 3
		else:
			ssb.bg_color = Color(0.042, 0.050, 0.062, 0.84)
			ssb.border_color = Color(0.24, 0.28, 0.34, 0.52)
			ssb.border_width_top = 1

	# Alerts
	var inc_arh := 99.0; var inc_ir := 99.0
	for m in missiles:
		if _missile_targets_jet(m, p):
			var tti := (m["pos"] as Vector3).distance_to(p.pos) / maxf(1.0, float(m["speed"]))
			if String(m["seeker"]) == "ARH": inc_arh = minf(inc_arh, tti)
			else: inc_ir = minf(inc_ir, tti)
	var home_p: Vector3 = AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US
	var d_home := p.pos.distance_to(home_p)
	var show_a := true
	if inc_arh < 12.0:
		hud_alert_sb.bg_color = Color(0.46, 0.06, 0.05, 0.94)
		hud_alert_sb.border_color = Color(1.0, 0.24, 0.18, 0.98)
		lbl_alert.text = "[ ! ] АРГСН / ЗУР — %.1f с  //  ОТВОРОТ 90° + ДО [%s] / НИЖЕ 200м" % [inc_arh, k_cm]
	elif inc_ir < 10.0:
		hud_alert_sb.bg_color = Color(0.42, 0.24, 0.03, 0.94)
		hud_alert_sb.border_color = Color(0.98, 0.72, 0.16, 0.98)
		lbl_alert.text = "[ ! ] ИК-РАКЕТА — %.1f с  //  СБРОС ФОРСАЖА + ЛТЦ [%s]" % [inc_ir, k_cm] if not no_fl else "[ ! ] ИК-РАКЕТА — %.1f с  //  УХОД НА ГИПЕРЗВУКЕ" % inc_ir
	elif p.stall_factor > 0.45:
		hud_alert_sb.bg_color = Color(0.48, 0.08, 0.05, 0.94)
		hud_alert_sb.border_color = Color(1.0, 0.28, 0.18, 0.98)
		lbl_alert.text = "[ ! ] СВАЛИВАНИЕ  //  НОС ВНИЗ [%s] + ФОРСАЖ [%s]" % [settings.get_primary_key_name("pitch_down"), settings.get_primary_key_name("afterburner")]
	elif agl < 52 and p.vel.y < -22.0 and p.state == "flying":
		hud_alert_sb.bg_color = Color(0.50, 0.07, 0.05, 0.95)
		hud_alert_sb.border_color = Color(1.0, 0.24, 0.16, 0.98)
		lbl_alert.text = "[ ! ] ОПАСНАЯ ВЫСОТА  //  РУЧКУ НА СЕБЯ [%s]" % settings.get_primary_key_name("pitch_up")
	elif p.state == "runway":
		hud_alert_sb.bg_color = Color(0.06, 0.24, 0.14, 0.88)
		hud_alert_sb.border_color = Color(0.32, 0.84, 0.50, 0.86)
		lbl_alert.text = "ВПП ГОТОВА  //  УДЕРЖИВАЙТЕ [%s] ИЛИ [%s] ДЛЯ ВЗЛЁТА" % [settings.get_primary_key_name("throttle_up"), settings.get_primary_key_name("afterburner")]
	elif p.state == "servicing":
		hud_alert_sb.bg_color = Color(0.06, 0.24, 0.15, 0.88)
		hud_alert_sb.border_color = Color(0.34, 0.86, 0.54, 0.86)
		lbl_alert.text = "ОБСЛУЖИВАНИЕ НА ВПП: РЕМОНТ · ТОПЛИВО · БК (%d%%)" % int(p.service_prog * 100.0)
	elif p.state == "landing":
		hud_alert_sb.bg_color = Color(0.05, 0.22, 0.14, 0.88)
		hud_alert_sb.border_color = Color(0.32, 0.84, 0.52, 0.86)
		lbl_alert.text = "АВТОПОСАДКА ILS  //  [%s] ОТМЕНА" % settings.get_primary_key_name("autoland")
	elif d_home < 4200.0 and p.state == "flying" and match_time > 20.0 and (p.forward().dot(((AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US) - p.pos).normalized()) > 0.25 or p.gear_down):
		hud_alert_sb.bg_color = Color(0.05, 0.20, 0.13, 0.86)
		hud_alert_sb.border_color = Color(0.32, 0.84, 0.52, 0.82)
		lbl_alert.text = "ГЛИССАДА ILS (%.1f км)  ·  [%s] ШАССИ  ·  [%s] АВТОПОСАДКА" % [d_home / 1000.0, settings.get_primary_key_name("gear_toggle"), settings.get_primary_key_name("autoland")]
	else:
		show_a = false
	hud_alert_panel.visible = show_a

	hud_banner_panel.visible = (banner_timer > 0.0 and banner_text != "")
	if hud_banner_panel.visible:
		lbl_banner.text = banner_text
		lbl_banner.add_theme_color_override("font_color", banner_color)


func _refresh_menu_cards() -> void:
	if btn_fac_ru != null and btn_fac_us != null:
		if game_role == "sam":
			btn_fac_ru.text = "ПВО РФ  ·  8 ЗРК"; btn_fac_us.text = "ПВО НАТО  ·  8 ЗРК"
		elif game_role == "tank":
			btn_fac_ru.text = "ВС РФ  ·  3 ОБТ"; btn_fac_us.text = "ЗСУ  ·  3 ОБТ"
		elif game_role == "infantry":
			btn_fac_ru.text = "ВС РФ  ·  АКМ"; btn_fac_us.text = "ЗСУ  ·  M4"
		else:
			btn_fac_ru.text = "ВКС РФ  ·  11 БОРТОВ"; btn_fac_us.text = "НАТО / ПС ЗСУ  ·  11"
		ui_builder._set_card_selected(btn_fac_ru, selected_faction == "RU")
		ui_builder._set_card_selected(btn_fac_us, selected_faction == "US")

	if game_role == "tank":
		var tlist: Array = UrbanCombatScript.TANK_ROSTER.get(selected_faction, UrbanCombatScript.TANK_ROSTER["US"])
		var cur_t := UrbanCombatScript.find_tank_spec(selected_faction, selected_tank_id)
		selected_tank_id = String(cur_t["id"])
		for i in range(menu_card_buttons.size()):
			var b: Button = menu_card_buttons[i]
			if i < tlist.size():
				var sp: Dictionary = tlist[i]
				var sel := (String(sp["id"]) == selected_tank_id)
				b.visible = true
				b.text = "%s%s\n%s\n%d КМ/Ч · %d ХП" % ["▸ " if sel else "", String(sp["name"]), String(sp["short"]), int(sp["kmh"]), int(sp["hp"])]
				ui_builder._set_carousel_selected(b, sel)
			else:
				b.visible = false
	elif game_role == "infantry":
		var ilist: Array = UrbanCombatScript.INFANTRY_ROSTER.get(selected_faction, UrbanCombatScript.INFANTRY_ROSTER["US"])
		var cur_i := UrbanCombatScript.find_inf_spec(selected_faction, selected_inf_id)
		selected_inf_id = String(cur_i["id"])
		for i in range(menu_card_buttons.size()):
			var b: Button = menu_card_buttons[i]
			if i < ilist.size():
				var sp: Dictionary = ilist[i]
				var sel := (String(sp["id"]) == selected_inf_id)
				b.visible = true
				b.text = "%s%s\n%s\nРПГ ×%d · %d ХП" % ["▸ " if sel else "", String(sp["name"]), String(sp["short"]), int(sp["at_ammo"]), int(sp["hp"])]
				ui_builder._set_carousel_selected(b, sel)
			else:
				b.visible = false
	elif game_role == "sam":
		var slist: Array = GroundBuilder.SAM_ROSTER.get(selected_faction, GroundBuilder.SAM_ROSTER["RU"])
		sam_spec = GroundBuilder.find_sam_spec(selected_faction, selected_sam_id)
		selected_sam_id = String(sam_spec["id"])
		for i in range(menu_card_buttons.size()):
			var b: Button = menu_card_buttons[i]
			if i < slist.size():
				var sp: Dictionary = slist[i]
				var sel := (String(sp["id"]) == selected_sam_id)
				var cold_b := " [ВПУ]" if String(sp.get("launch_style", "")) == "vls_cold" else ""
				b.visible = true
				b.text = "%s%s%s\n%s · РЛС %.0f км" % ["▸ " if sel else "", String(sp["name"]), cold_b, String(sp["short"]), float(sp["radar_km"])]
				ui_builder._set_carousel_selected(b, sel)
			else:
				b.visible = false
	else:
		var list: Array = AircraftSpecs.DATA[selected_faction]
		for i in range(menu_card_buttons.size()):
			var b: Button = menu_card_buttons[i]
			if i < list.size():
				var sp: Dictionary = list[i]
				var sel := (String(sp["id"]) == selected_ac_id)
				var cbadge := " [УВТ]" if bool(sp.get("tvc", false)) else ""
				b.visible = true
				b.text = "%s%s%s\n%s\n%d КМ/Ч · %d ХП" % ["▸ " if sel else "", String(sp["name"]), cbadge, String(sp["role"]), int(sp["kmh"]), int(sp["hp"])]
				ui_builder._set_carousel_selected(b, sel)
			else:
				b.visible = false

	ui_builder._set_card_selected(btn_role_pilot, game_role == "pilot")
	ui_builder._set_card_selected(btn_role_sam, game_role == "sam")
	if btn_role_tank != null: ui_builder._set_card_selected(btn_role_tank, game_role == "tank")
	if btn_role_inf != null: ui_builder._set_card_selected(btn_role_inf, game_role == "infantry")

	if game_role == "tank":
		var tsp := UrbanCombatScript.find_tank_spec(selected_faction, selected_tank_id)
		lbl_spec_name.text = String(tsp["name"])
		lbl_spec_role.text = String(tsp["role"])
		bar_spec_spd.value = clampf(float(tsp["kmh"]) / 78.0 * 100.0, 20.0, 100.0)
		bar_spec_trn.value = clampf(float(tsp["turret_spd"]) / 2.5 * 100.0, 20.0, 100.0)
		bar_spec_stl.value = clampf(float(tsp["shell_dmg"]) / 230.0 * 100.0, 25.0, 100.0)
		bar_spec_hp.value = clampf(float(tsp["hp"]) / 620.0 * 100.0, 25.0, 100.0)
		lbl_spec_wpns.text = (
			"ГОРОДСКИЕ БОИ [BETA НОВОЕ] · КАК В WAR THUNDER!\n"
			+ "Скорость: %d км/ч · Перезарядка: %.1f с · Броня: %d ХП\n\n" % [int(tsp["kmh"]), float(tsp["reload_s"]), int(tsp["hp"])]
			+ "ВООРУЖЕНИЕ:\n• [ЛКМ] %s (урон %d)\n• [ПКМ] %s (против пехоты)\n• [V] Оптика 1× / 4× / 8× · [Y] Пересесть в самолёт\n\n" % [String(tsp["gun_name"]), int(tsp["shell_dmg"]), String(tsp["mg_name"])]
			+ String(tsp["desc"])
		)
		if lbl_hero_kicker != null:
			lbl_hero_kicker.text = "//  %s  ·  БРОНЕТЕХНИКА · УЛИЧНЫЕ БОИ [BETA]" % ("ЗСУ (УКРАИНА)" if selected_faction == "US" else "ВС РФ")
			lbl_hero_name.text = String(tsp["name"]).to_upper()
			lbl_hero_role.text = String(tsp["role"])
			lbl_hero_chips.text = "%s  ·  %d КМ/Ч  ·  %d ХП  ·  ЕДИНЫЙ БОЙ С АВИАЦИЕЙ" % [String(tsp["gun_name"]), int(tsp["kmh"]), int(tsp["hp"])]
	elif game_role == "infantry":
		var isp := UrbanCombatScript.find_inf_spec(selected_faction, selected_inf_id)
		lbl_spec_name.text = String(isp["name"])
		lbl_spec_role.text = String(isp["role"])
		bar_spec_spd.value = 72.0; bar_spec_trn.value = 88.0; bar_spec_stl.value = 92.0; bar_spec_hp.value = 48.0
		lbl_spec_wpns.text = (
			"ГОРОДСКИЕ БОИ [BETA НОВОЕ] · ПЕХОТА 1-Е ЛИЦО!\n"
			+ "Экипировка: %s\n\n" % String(isp["role"])
			+ "ВООРУЖЕНИЕ:\n• [1] %s (%d патр., [ПКМ] прицел, [R] перезарядка)\n• [2] %s (×%d против танков!)\n• [G] Осколочная граната (×%d)\n• [Y] Переключиться на авиацию над городом\n\n" % [String(isp["weapon_name"]), int(isp["mag"]), String(isp["at_name"]), int(isp["at_ammo"]), int(isp["grenades"])]
			+ String(isp["desc"])
		)
		if lbl_hero_kicker != null:
			lbl_hero_kicker.text = "//  %s  ·  ПЕХОТА · УЛИЧНЫЕ БОИ [BETA]" % ("ЗСУ (УКРАИНА)" if selected_faction == "US" else "ВС РФ")
			lbl_hero_name.text = String(isp["name"]).to_upper()
			lbl_hero_role.text = String(isp["role"])
			lbl_hero_chips.text = "%s  ·  %s ×%d  ·  АВИАЦИЯ В НЕБЕ НАД ГОРОДОМ" % [String(isp["weapon_name"]), String(isp["at_name"]), int(isp["at_ammo"])]
	elif game_role == "sam":
		var sp: Dictionary = sam_spec
		var l_lbl := "Вертик. холодный (катапульта!)" if String(sp.get("launch_style", "")) == "vls_cold" else ("Наклонный вышибной ТПК" if String(sp.get("launch_style", "")) == "slant_cold" else "Открытые рельсы (сход с балки)")
		lbl_spec_name.text = String(sp["name"])
		lbl_spec_role.text = String(sp["role"])
		bar_spec_spd.value = clampf(float(sp.get("kmh", 65)) / 100.0 * 100.0, 20.0, 100.0)
		bar_spec_trn.value = clampf(float(sp.get("radar_km", 40.0)) / 68.0 * 100.0, 22.0, 100.0)
		bar_spec_stl.value = clampf(float(sp.get("max_g", 30.0)) / 44.0 * 100.0, 25.0, 100.0)
		bar_spec_hp.value = clampf(float(sp.get("hp", 350.0)) / 450.0 * 100.0, 25.0, 100.0)
		var has_gun_s := bool(sp.get("has_gun", false))
		var gun_line := ("• [2] %s (∞ · %.1f км)\n" % [String(sp["gun_name"]), float(sp["gun_range"]) / 1000.0]) if has_gun_s else "• Пушечное вооружение: ОТСУТСТВУЕТ (1:1)\n"
		lbl_spec_wpns.text = (
			"Дальность РЛС: %.0f км (360°, против авиации)\n" % float(sp["radar_km"])
			+ "Старт: %s\n" % l_lbl
			+ "Ход: %d км/ч · ВСЯ КАРТА 84×84 км!\n" % int(sp["kmh"])
			+ "Броня: %d ХП · Дозарядка: +%d / %.0f с\n\n" % [int(sp["hp"]), maxi(1, int(sp.get("reload_batch", 2))), float(sp["reload_s"])]
			+ "ВООРУЖЕНИЕ 1:1 (визуальный расход!):\n"
			+ "• [1] %s × %d (%.0f км · %d ур. · %.0f G)\n" % [String(sp["long_name"]), int(sp["long_ammo"]), float(sp["long_km"]), int(sp["long_dmg"]), float(sp.get("max_g", 30.0))]
			+ gun_line
			+ "• [R] РЛС / SACLOS · [V] Оптика 1×/3×/6×/12×\n\n"
			+ String(sp.get("desc", ""))
		)
		if lbl_hero_kicker != null:
			lbl_hero_kicker.text = "//  %s  ·  ЗЕНИТНО-РАКЕТНЫЙ КОМПЛЕКС  ·  1:1" % ("ПВО РФ" if selected_faction == "RU" else "ПВО НАТО")
			lbl_hero_name.text = String(sp["name"]).to_upper()
			lbl_hero_role.text = String(sp["role"])
			lbl_hero_chips.text = "РЛС %.0f КМ  ·  ЗУР ×%d  ·  %.0f G  ·  ХОД %d КМ/Ч  ·  %d ХП" % [
				float(sp["radar_km"]), int(sp["long_ammo"]), float(sp.get("max_g", 30.0)), int(sp["kmh"]), int(sp["hp"])
			]
	else:
		var cur: Dictionary = AircraftSpecs.find_spec(selected_faction, selected_ac_id)
		lbl_spec_name.text = String(cur["name"])
		lbl_spec_role.text = String(cur["role"])
		bar_spec_spd.value = clampf(float(cur["kmh"]) / 38.0, 12.0, 100.0)
		bar_spec_trn.value = clampf((float(cur["turn"]) - 0.72) / 0.92 * 100.0, 12.0, 100.0)
		bar_spec_stl.value = clampf((1.22 - float(cur["stealth"])) / 0.92 * 100.0, 10.0, 100.0)
		bar_spec_hp.value = clampf(float(cur["hp"]) / 355.0 * 100.0, 15.0, 100.0)
		var wn: Array = cur["wpns"]; var am: Array = cur["ammo"]
		var no_fl := bool(cur.get("no_flares", false))
		var fl_cnt := int(cur.get("flares", 64))
		var max_pay := (
			int(am[0]) * float(AircraftSpecs.ORDNANCE_SPECS["ir"]["mass_kg"])
			+ int(am[1]) * float(AircraftSpecs.ORDNANCE_SPECS["arh"]["mass_kg"])
			+ int(am[2]) * float(AircraftSpecs.ORDNANCE_SPECS["kab"]["mass_kg"])
			+ int(am[3]) * float(AircraftSpecs.ORDNANCE_SPECS["fab"]["mass_kg"])
		)
		var sw_note := "\n• Изм. крыло [%s]" % settings.get_primary_key_name("wing_sweep") if String(cur.get("swing_wings", "")) in ["f14", "bomber"] else ""
		var tvc_note := " · УВТ сопла" if bool(cur.get("tvc", false)) else ""
		var bay_note := " (внутр. отсек)" if bool(cur.get("internal_bay", false)) else " (внешн. пилоны)"
		lbl_spec_wpns.text = (
			"Скорость: %d км/ч (M%.1f) · Макс. %.1f G\n" % [int(cur["kmh"]), float(cur["kmh"]) / 1225.0, float(cur.get("max_g", 9.0))]
			+ "Масса пуст.: %d кг · Подвеска: +%d кг%s\n" % [int(cur.get("empty_mass", 16000)), int(max_pay), bay_note]
			+ "УВТ / Стелс: %s%s\nЭПР (стелс): %.2f  ·  ХП: %d\n\n" % ["УВТ сопла" if bool(cur.get("tvc", false)) else "Классич. сопла", "", float(cur["stealth"]), int(cur["hp"])]
			+ "ВООРУЖЕНИЕ:\n• [1] %s (∞)\n• [2] %s × %d\n• [3] %s × %d\n• [4] %s × %d\n• [5] %s × %d\n• Защита: %s%s" % [
				String(wn[0]), String(wn[1]), int(am[0]), String(wn[2]), int(am[1]),
				String(wn[3]), int(am[2]), String(wn[4]), int(am[3]),
				"БЕЗ ЛТЦ (Гипер + Стелс)" if no_fl else ("%d ЛТЦ + ДО + СПО" % fl_cnt), sw_note
			]
		)
		if lbl_hero_kicker != null:
			var is_ua_cur: bool = bool(cur.get("ua_locked", false)) or (selected_faction == "US" and bool(settings.ua_liveries.get(selected_ac_id, bool(cur.get("ua_default", false)))))
			var fac_hdr := "ВКС РФ" if selected_faction == "RU" else ("ПС ЗСУ (УКРАИНА)" if is_ua_cur else "ВВС США / НАТО")
			lbl_hero_kicker.text = "//  %s  ·  АВИАЦИЯ 1:1  ·  3D КОКПИТ" % fac_hdr
			lbl_hero_name.text = String(cur["name"]).to_upper()
			lbl_hero_role.text = String(cur["role"])
			lbl_hero_chips.text = "%d КМ/Ч  ·  M%.1f  ·  %.1f G  ·  ЭПР %.2f  ·  %d ХП%s" % [
				int(cur["kmh"]), float(cur["kmh"]) / 1225.0, float(cur.get("max_g", 9.0)), float(cur["stealth"]), int(cur["hp"]), ("  ·  ★ STORM SHADOW" if String(cur.get("kab_id", "")) == "storm_shadow" else "")
			]

	if ui_builder != null and ui_builder.btn_livery_ua != null:
		var can_ua: bool = (game_role == "pilot") and (selected_ac_id in SettingsManager.UA_LIVERY_JETS)
		ui_builder.btn_livery_ua.visible = can_ua
		if can_ua:
			var ua_on: bool = bool(settings.ua_liveries.get(selected_ac_id, true))
			ui_builder.btn_livery_ua.text = "★ КАМУФЛЯЖ: ПС ЗСУ (УКРАИНА)" if ua_on else "КАМУФЛЯЖ: НАТО / США  (→ ПС ЗСУ)"
			ui_builder._set_card_selected(ui_builder.btn_livery_ua, ua_on)

	var g_map := {"ulq": "POTATO", "potato": "POTATO", "low": "Низкие", "medium": "Средние", "high": "Высокие", "movie": "Кино + RT"}
	var cm_map := {"kb_assisted": "Клавиатура (СДУ)", "kb_full": "Клавиатура (Full-Real)", "mouse_kb": "Мышь + Клав."}
	lbl_menu_status.text = "СЛОЖНОСТЬ: %s  ·  %s\nГРАФИКА: %s  ·  ТВД: ИРАН 180×180" % [
		settings.get_diff_label().to_upper(),
		String(cm_map.get(settings.control_mode, "Клавиатура")),
		String(g_map.get(settings.quality_preset, "Высокие"))
	]


func toggle_selected_ua_livery() -> void:
	if not (selected_ac_id in SettingsManager.UA_LIVERY_JETS):
		return
	var cur_ua: bool = bool(settings.ua_liveries.get(selected_ac_id, true))
	settings.ua_liveries[selected_ac_id] = not cur_ua
	settings.save_settings()
	if builder != null:
		builder.ua_livery_overrides = settings.ua_liveries
	_refresh_menu_cards()
	_rebuild_hangar_preview()


func _sync_profile_to_settings() -> void:
	if profile_mgr == null:
		return
	if not profile_mgr.is_guest():
		settings.callsign = profile_mgr.get_online_callsign()
		settings.save_settings()
	if ui_builder != null:
		ui_builder.refresh_profile_ui(self)
	if net_mode != "solo":
		_update_net_ui()


func _on_menu_card_pressed(slot_idx: int) -> void:
	if game_role == "tank":
		var tlist: Array = UrbanCombatScript.TANK_ROSTER.get(selected_faction, UrbanCombatScript.TANK_ROSTER["US"])
		if slot_idx >= 0 and slot_idx < tlist.size():
			selected_tank_id = String(tlist[slot_idx]["id"])
			_refresh_menu_cards(); _rebuild_hangar_preview(); _update_net_ui()
		return
	if game_role == "infantry":
		var ilist: Array = UrbanCombatScript.INFANTRY_ROSTER.get(selected_faction, UrbanCombatScript.INFANTRY_ROSTER["US"])
		if slot_idx >= 0 and slot_idx < ilist.size():
			selected_inf_id = String(ilist[slot_idx]["id"])
			_refresh_menu_cards(); _rebuild_hangar_preview(); _update_net_ui()
		return
	if game_role == "sam":
		var slist: Array = GroundBuilder.SAM_ROSTER.get(selected_faction, GroundBuilder.SAM_ROSTER["RU"])
		if slot_idx >= 0 and slot_idx < slist.size():
			selected_sam_id = String(slist[slot_idx]["id"])
			sam_spec = slist[slot_idx]
			_refresh_menu_cards(); _rebuild_hangar_preview(); _update_net_ui()
		return
	var list: Array = AircraftSpecs.DATA[selected_faction]
	if slot_idx >= 0 and slot_idx < list.size():
		game_role = "pilot"
		selected_ac_id = String(list[slot_idx]["id"])
		settings.last_role = "pilot"; settings.last_aircraft = selected_ac_id; settings.save_settings()
		_refresh_menu_cards(); _rebuild_hangar_preview(); _update_net_ui()
		if net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			net_client_ready = false
			_rpc_client_pick_ac.rpc_id(1, selected_ac_id)
			_push_lobby_meta()
		elif net_mode == "host":
			net_host_ac_id = selected_ac_id
			net_host_ready = false
			if net_friend_id != 0:
				_rpc_host_pick_ac.rpc_id(net_friend_id, selected_ac_id, net_duel_only)
				_push_lobby_meta()
		_update_net_ui()


# ---------- Beta Online 1v1 + 12 Bots (ENet UDP, guarded signals!) ----------
func _setup_multiplayer_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_net_peer_connected):
		multiplayer.peer_connected.connect(_on_net_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_net_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_net_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_net_connected_ok):
		multiplayer.connected_to_server.connect(_on_net_connected_ok)
	if not multiplayer.connection_failed.is_connected(_on_net_connection_failed):
		multiplayer.connection_failed.connect(_on_net_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_net_server_disconnected):
		multiplayer.server_disconnected.connect(_on_net_server_disconnected)


func _get_local_lan_ip() -> String:
	var best_lan := ""
	for ip in IP.get_local_addresses():
		var s := String(ip)
		if s.begins_with("26."):
			return s # Radmin VPN priority for friend play!
		if best_lan == "" and (s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172.")):
			best_lan = s
	return best_lan if best_lan != "" else "127.0.0.1"


func _format_ip_summary() -> String:
	var vpn_ips: Array[String] = []
	var lan_ips: Array[String] = []
	for ip in IP.get_local_addresses():
		var s := String(ip)
		if ":" in s or s == "127.0.0.1" or s.begins_with("169.254."):
			continue
		if s.begins_with("26.") or s.begins_with("25."):
			vpn_ips.append(s)
		elif s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172."):
			lan_ips.append(s)
	var lines := []
	if not vpn_ips.is_empty():
		lines.append("• VPN IP (Radmin/Hamachi): %s  ← скиньте другу!" % ", ".join(vpn_ips))
	if not lan_ips.is_empty():
		lines.append("• Локальный LAN IP: %s" % ", ".join(lan_ips))
	if net_ext_ip != "":
		lines.append("• Внешний IP (UPnP открыт!): %s" % net_ext_ip)
	if lines.is_empty():
		lines.append("• Локальный IP: 127.0.0.1")
	lines.append("• Инструкция: 1) Хост жмёт «Создать лобби» → «Копир. IP». 2) Друг вставляет IP и жмёт «Подключиться». Через интернет: UPnP или Radmin VPN.")
	return "\n".join(lines)


func _copy_host_ip_to_clipboard() -> void:
	var best_ip := net_ext_ip if net_ext_ip != "" else _get_local_lan_ip()
	var port := clampi(int(net_port_input.text) if (net_port_input and net_port_input.text.is_valid_int()) else settings.net_last_port, 1024, 65535)
	var invite := "%s:%d" % [best_ip, port]
	DisplayServer.clipboard_set(invite)
	_append_net_chat("СИСТЕМА", "Инвайт скопирован: %s" % invite)
	_update_net_ui("[ OK ] СКОПИРОВАНО: %s  (ОТПРАВЬТЕ ДРУГУ)" % invite)


func _paste_and_fill_ip() -> void:
	var raw := DisplayServer.clipboard_get().strip_edges()
	if raw == "":
		_update_net_ui("[ ! ] БУФЕР ОБМЕНА ПУСТ")
		return
	raw = raw.replace(" ", "")
	var ip_part := raw
	var port_part := ""
	if ":" in raw and raw.count(":") == 1:
		var sp := raw.split(":")
		ip_part = sp[0].strip_edges()
		port_part = sp[1].strip_edges()
	if net_ip_input != null and ip_part != "":
		net_ip_input.text = ip_part
	if net_port_input != null and port_part.is_valid_int():
		net_port_input.text = str(clampi(int(port_part), 1024, 65535))
	_update_net_ui("[ OK ] ВСТАВЛЕНО: %s%s" % [ip_part, (":" + port_part) if port_part != "" else ""])


func _on_callsign_changed(new_txt: String) -> void:
	var clean := new_txt.strip_edges().left(16).to_upper()
	if clean == "":
		clean = "PILOT-01"
	settings.callsign = clean
	settings.save_settings()
	if net_mode == "host" or net_mode == "solo":
		net_host_name = clean
	elif net_mode == "client":
		net_friend_name = clean
	_push_lobby_meta()
	_update_net_ui()


func _cycle_net_score_limit() -> void:
	if net_mode == "client":
		return
	var opts := [10, 15, 20, 30]
	var cur_i := opts.find(settings.net_score_limit)
	settings.net_score_limit = int(opts[(cur_i + 1) % opts.size()])
	settings.save_settings()
	_append_net_chat("ЛОББИ", "Лимит очков боя: %d" % settings.net_score_limit)
	_push_lobby_meta()
	_update_net_ui()


func _toggle_net_ready() -> void:
	if net_mode == "solo":
		return
	if net_mode == "host":
		net_host_ready = not net_host_ready
		_append_net_chat(settings.callsign, "ГОТОВ К ВЫЛЕТУ" if net_host_ready else "СНЯЛ ГОТОВНОСТЬ")
	elif net_mode == "client":
		net_client_ready = not net_client_ready
		_append_net_chat(settings.callsign, "ГОТОВ К ВЫЛЕТУ" if net_client_ready else "СНЯЛ ГОТОВНОСТЬ")
	_push_lobby_meta()
	_update_net_ui()


func _append_net_chat(sender: String, msg: String) -> void:
	var clean := msg.strip_edges().left(140)
	if clean == "":
		return
	var tm := Time.get_time_dict_from_system()
	var line := "[%02d:%02d:%02d] %s: %s" % [int(tm["hour"]), int(tm["minute"]), int(tm["second"]), sender, clean]
	net_chat_lines.append(line)
	while net_chat_lines.size() > 36:
		net_chat_lines.pop_front()
	if lbl_net_chat != null:
		lbl_net_chat.text = "\n".join(net_chat_lines)
	if net_chat_scroll != null:
		net_chat_scroll.call_deferred("set_v_scroll", 999999)


func _send_net_chat_msg() -> void:
	if net_chat_input == null:
		return
	var txt := net_chat_input.text.strip_edges().left(120)
	net_chat_input.text = ""
	if txt == "":
		return
	var who := settings.callsign if settings.callsign != "" else "PILOT"
	_append_net_chat(who, txt)
	if net_mode == "host" and net_friend_id != 0:
		_rpc_lobby_chat.rpc_id(net_friend_id, who, txt)
	elif net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_rpc_lobby_chat.rpc_id(1, who, txt)


func _push_lobby_meta() -> void:
	if net_mode == "host" and net_friend_id != 0:
		_rpc_lobby_meta.rpc_id(net_friend_id, true, settings.callsign, selected_ac_id, net_host_ready, net_duel_only, settings.net_score_limit)
	elif net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_rpc_lobby_meta.rpc_id(1, false, settings.callsign, selected_ac_id, net_client_ready, net_duel_only, settings.net_score_limit)


func _close_udp_discovery() -> void:
	if net_udp_tx != null:
		net_udp_tx.close(); net_udp_tx = null
	if net_udp_rx != null:
		net_udp_rx.close(); net_udp_rx = null


func _join_discovered_lobby(ip: String, port: int) -> void:
	if net_ip_input != null: net_ip_input.text = ip
	if net_port_input != null: net_port_input.text = str(port)
	_append_net_chat("LAN", "Подключение к найденному лобби %s:%d..." % [ip, port])
	_join_online_lobby()


func _refresh_lan_list_ui() -> void:
	if net_lan_list == null:
		return
	var keys := net_discovered.keys()
	keys.sort()
	var sig := ""
	for k in keys:
		var d: Dictionary = net_discovered[k]
		sig += "%s|%s|%s|%s;" % [k, String(d.get("host", "")), String(d.get("ac", "")), str(d.get("duel", false))]
	if sig == net_disc_sig:
		return
	net_disc_sig = sig
	for ch in net_lan_list.get_children():
		net_lan_list.remove_child(ch)
		ch.queue_free()
	if keys.is_empty():
		var le := Label.new()
		le.text = "Поиск лобби в LAN / Radmin VPN (UDP %d)..." % NET_DISC_PORT
		le.add_theme_font_size_override("font_size", 10)
		le.add_theme_color_override("font_color", Color(0.58, 0.54, 0.48))
		net_lan_list.add_child(le)
		return
	for k in keys:
		var d: Dictionary = net_discovered[k]
		var ip_s := String(d.get("ip", "127.0.0.1"))
		var pt := int(d.get("port", AircraftSpecs.NET_DEFAULT_PORT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var lb := Label.new()
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.clip_text = true
		lb.text = "● %s  [%s]  ·  %s  ·  %s:%d" % [
			String(d.get("host", "HOST")),
			String(d.get("ac", "su35")).to_upper(),
			"1×1" if bool(d.get("duel", false)) else "6×6",
			ip_s, pt
		]
		lb.add_theme_font_size_override("font_size", 10)
		lb.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
		var jb := Button.new()
		jb.text = "ВОЙТИ"
		jb.custom_minimum_size = Vector2(68, 24)
		jb.add_theme_font_size_override("font_size", 10)
		if ui_builder != null:
			ui_builder._style_btn(jb, ui_builder.style_btn_norm, ui_builder.style_btn_hov, ui_builder.style_btn_press, Color(0.98, 0.86, 0.48))
		jb.pressed.connect(func(): _join_discovered_lobby(ip_s, pt))
		row.add_child(lb); row.add_child(jb)
		net_lan_list.add_child(row)


func _step_online_lobby_net(dt: float) -> void:
	# 1. Real-time ENet RTT Ping Heartbeat (1 Hz in lobby & active match!)
	var is_conn := (net_mode == "host" and net_friend_id != 0) or (net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)
	if is_conn:
		net_ping_timer += dt
		if net_ping_timer >= 1.0:
			net_ping_timer = 0.0
			var peer_tgt := net_friend_id if net_mode == "host" else 1
			_rpc_net_ping.rpc_id(peer_tgt, Time.get_ticks_msec())
	else:
		net_ping_ms = -1
		net_ping_timer = 0.0

	# 2. UDP LAN / Radmin Auto-Discovery Beacon (host broadcasts while waiting in lobby)
	if net_mode == "host" and net_friend_id == 0 and not running:
		net_disc_timer += dt
		if net_disc_timer >= 1.2:
			net_disc_timer = 0.0
			if net_udp_tx == null:
				net_udp_tx = PacketPeerUDP.new()
				net_udp_tx.set_broadcast_enabled(true)
			var payload := JSON.stringify({
				"app": "SkyStrike3D_22",
				"host": settings.callsign,
				"ac": selected_ac_id,
				"duel": net_duel_only,
				"limit": settings.net_score_limit,
				"ip": _get_local_lan_ip(),
				"port": settings.net_last_port,
			}).to_utf8_buffer()
			net_udp_tx.set_dest_address("255.255.255.255", NET_DISC_PORT)
			net_udp_tx.put_packet(payload)
	elif net_udp_tx != null:
		net_udp_tx.close(); net_udp_tx = null

	# 3. UDP Discovery Listener (active only when viewing ONLINE tab in solo mode)
	if net_mode == "solo" and not running and active_menu_tab == "online":
		if net_udp_rx == null:
			var rx := PacketPeerUDP.new()
			if rx.bind(NET_DISC_PORT) == OK:
				net_udp_rx = rx
		if net_udp_rx != null:
			var now_ms := Time.get_ticks_msec()
			while net_udp_rx.get_available_packet_count() > 0:
				var pkt := net_udp_rx.get_packet()
				var from_ip := net_udp_rx.get_packet_ip()
				var parsed = JSON.parse_string(pkt.get_string_from_utf8())
				if parsed is Dictionary and String(parsed.get("app", "")) == "SkyStrike3D_22":
					var ip_use := from_ip if (from_ip != "" and from_ip != "0.0.0.0") else String(parsed.get("ip", "127.0.0.1"))
					var pt_use := clampi(int(parsed.get("port", AircraftSpecs.NET_DEFAULT_PORT)), 1024, 65535)
					var key := "%s:%d" % [ip_use, pt_use]
					net_discovered[key] = {
						"ip": ip_use, "port": pt_use,
						"host": String(parsed.get("host", "HOST")).left(16),
						"ac": String(parsed.get("ac", "su35")),
						"duel": bool(parsed.get("duel", false)),
						"limit": int(parsed.get("limit", 15)),
						"seen_ms": now_ms,
					}
			for k in net_discovered.keys().duplicate():
				if now_ms - int((net_discovered[k] as Dictionary).get("seen_ms", 0)) > 5000:
					net_discovered.erase(k)
			_refresh_lan_list_ui()
	elif net_udp_rx != null:
		net_udp_rx.close(); net_udp_rx = null


func _toggle_net_duel_mode() -> void:
	if net_mode == "client":
		return
	net_duel_only = not net_duel_only
	if btn_net_mode_toggle:
		btn_net_mode_toggle.text = "ФОРМАТ: 1 × 1 ДУЭЛЬ  (БЕЗ БОТОВ)" if net_duel_only else "ФОРМАТ: 6 × 6  (БОТЫ + ПВО)"
	_append_net_chat("ЛОББИ", "Режим боя: %s" % ("1×1 Дуэль" if net_duel_only else "6×6 + ПВО"))
	if net_mode == "host" and net_friend_id != 0:
		_rpc_host_pick_ac.rpc_id(net_friend_id, selected_ac_id, net_duel_only)
		_push_lobby_meta()
	_update_net_ui()


func _try_upnp_forward(port: int) -> void:
	var upnp := UPNP.new()
	var d_res := upnp.discover(2200, 2, "InternetGatewayDevice")
	if d_res == UPNP.UPNP_RESULT_SUCCESS and upnp.get_device_count() > 0:
		var dev := upnp.get_gateway()
		if dev != null and dev.is_valid_gateway():
			var map_res := upnp.add_port_mapping(port, port, "SkyStrike3D", "UDP", 0)
			var ext := upnp.query_external_address()
			if map_res == UPNP.UPNP_RESULT_SUCCESS and ext != "":
				call_deferred("_on_upnp_ready", ext, port)


func _on_upnp_ready(ext_ip: String, port: int) -> void:
	net_ext_ip = ext_ip
	if lbl_net_ip_info:
		lbl_net_ip_info.text = _format_ip_summary()
	if net_mode == "host" and net_friend_id == 0:
		_update_net_ui("● ЛОББИ СОЗДАНО (1/2) · UPnP ОК! Внешний IP: %s:%d · LAN: %s" % [ext_ip, port, _get_local_lan_ip()])


func _host_online_lobby() -> void:
	_leave_online_lobby()
	var port := clampi(int(net_port_input.text) if (net_port_input and net_port_input.text.is_valid_int()) else AircraftSpecs.NET_DEFAULT_PORT, 1024, 65535)
	settings.net_last_port = port; settings.save_settings()
	net_peer = ENetMultiplayerPeer.new()
	var err := net_peer.create_server(port, 1)
	if err != OK:
		net_peer = null; _update_net_ui("[ ! ] Ошибка запуска сервера на порту %d (код %d)" % [port, err]); return
	multiplayer.multiplayer_peer = net_peer
	net_mode = "host"; net_friend_id = 0; selected_faction = "RU"
	net_host_name = settings.callsign; net_friend_name = "ОЖИДАНИЕ..."
	net_host_ready = false; net_client_ready = false; net_ping_ms = -1; net_disc_timer = 1.2
	if String(AircraftSpecs.find_spec("RU", selected_ac_id)["id"]) != selected_ac_id: selected_ac_id = "su35"
	net_host_ac_id = selected_ac_id
	_refresh_menu_cards(); _rebuild_hangar_preview()
	_append_net_chat("СИСТЕМА", "Лобби создано (%s:%d). Маяк LAN/Radmin активен." % [_get_local_lan_ip(), port])
	_update_net_ui("ЛОББИ СОЗДАНО (1/2)  ·  ХОСТ: ВКС РФ  ·  IP %s:%d" % [_get_local_lan_ip(), port])
	# Non-blocking background UPnP attempt for direct internet play!
	if net_upnp_thread != null and net_upnp_thread.is_started():
		net_upnp_thread.wait_to_finish()
	net_upnp_thread = Thread.new()
	net_upnp_thread.start(_try_upnp_forward.bind(port))


func _join_online_lobby() -> void:
	_leave_online_lobby()
	var ip_s := net_ip_input.text.strip_edges() if net_ip_input else "127.0.0.1"
	if ip_s == "": ip_s = "127.0.0.1"
	var port := clampi(int(net_port_input.text) if (net_port_input and net_port_input.text.is_valid_int()) else AircraftSpecs.NET_DEFAULT_PORT, 1024, 65535)
	settings.net_last_ip = ip_s; settings.net_last_port = port; settings.save_settings()
	net_peer = ENetMultiplayerPeer.new()
	if net_peer.create_client(ip_s, port) != OK:
		net_peer = null; _update_net_ui("[ ! ] Не удалось подключиться к %s:%d" % [ip_s, port]); return
	multiplayer.multiplayer_peer = net_peer
	net_mode = "client"; selected_faction = "US"
	net_friend_name = settings.callsign; net_host_name = "ПОДКЛЮЧЕНИЕ..."
	net_host_ready = false; net_client_ready = false; net_ping_ms = -1
	if String(AircraftSpecs.find_spec("US", selected_ac_id)["id"]) != selected_ac_id: selected_ac_id = "f22"
	_refresh_menu_cards(); _rebuild_hangar_preview()
	_append_net_chat("СИСТЕМА", "Подключение к %s:%d..." % [ip_s, port])
	_update_net_ui("[ ... ] ПОДКЛЮЧЕНИЕ К %s:%d (USAF)..." % [ip_s, port])


func _leave_online_lobby() -> void:
	if net_peer != null:
		net_peer.close(); net_peer = null
	multiplayer.multiplayer_peer = null
	_close_udp_discovery()
	net_mode = "solo"; net_friend_id = 0; remote_player_jet = null
	net_host_name = settings.callsign; net_friend_name = "ОЖИДАНИЕ..."
	net_host_ready = false; net_client_ready = false; net_ping_ms = -1
	_update_net_ui("ОФФЛАЙН  //  СОЛО 6 × 6  ·  6-DOF  ·  ПВО")


func _exit_tree() -> void:
	_close_udp_discovery()
	if net_upnp_thread != null and net_upnp_thread.is_started():
		net_upnp_thread.wait_to_finish()
		net_upnp_thread = null


func _update_net_ui(status_msg: String = "") -> void:
	if lbl_net_status and status_msg != "": lbl_net_status.text = status_msg
	var is_conn := (net_mode == "host" and net_friend_id != 0) or (net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)
	if lbl_net_slot_host != null:
		var h_id := selected_ac_id if (net_mode == "host" or (net_mode == "solo" and selected_faction == "RU")) else net_host_ac_id
		var h_sp := AircraftSpecs.find_spec("RU", h_id)
		var h_nm := settings.callsign if (net_mode == "host" or net_mode == "solo") else net_host_name
		lbl_net_slot_host.text = "%s\n%s  ·  %d км/ч" % [h_nm, String(h_sp["name"]), int(h_sp["kmh"])]
	if lbl_net_slot_client != null:
		if net_mode == "client":
			var c_sp := AircraftSpecs.find_spec("US", selected_ac_id)
			lbl_net_slot_client.text = "%s\n%s  ·  %d км/ч" % [settings.callsign, String(c_sp["name"]), int(c_sp["kmh"])]
		elif net_mode == "host" and net_friend_id != 0:
			var f_sp := AircraftSpecs.find_spec("US", net_friend_ac_id)
			lbl_net_slot_client.text = "%s\n%s  ·  %d км/ч" % [net_friend_name, String(f_sp["name"]), int(f_sp["kmh"])]
		else:
			lbl_net_slot_client.text = "ПУСТОЙ СЛОТ\nОжидание подключения игрока 2..."
	if lbl_net_badge_host != null:
		var hb_txt := "● ГОТОВ" if net_host_ready else ("● В ЛОББИ" if net_mode != "solo" else "● ЛОКАЛЬНО")
		lbl_net_badge_host.text = hb_txt
		lbl_net_badge_host.add_theme_color_override("font_color", Color(0.32, 0.96, 0.54) if net_host_ready else Color(0.94, 0.72, 0.24))
	if lbl_net_badge_client != null:
		var cb_txt := "● ГОТОВ" if net_client_ready else ("● В СЕТИ" if is_conn else "○ ОЖИДАНИЕ")
		lbl_net_badge_client.text = cb_txt
		lbl_net_badge_client.add_theme_color_override("font_color", Color(0.32, 0.96, 0.54) if net_client_ready else (Color(0.42, 0.84, 1.0) if is_conn else Color(0.56, 0.52, 0.46)))
	if lbl_net_ping != null:
		if is_conn and net_ping_ms >= 0:
			lbl_net_ping.text = "PING\n%d мс" % net_ping_ms
			lbl_net_ping.add_theme_color_override("font_color", Color(0.32, 0.96, 0.54) if net_ping_ms < 65 else (Color(0.96, 0.76, 0.20) if net_ping_ms < 140 else Color(1.0, 0.32, 0.24)))
		else:
			lbl_net_ping.text = "VS\n%s" % ("1×1" if net_duel_only else "6×6")
			lbl_net_ping.add_theme_color_override("font_color", Color(0.94, 0.68, 0.20))
	if btn_net_ready != null:
		btn_net_ready.visible = (net_mode != "solo")
		var my_rdy := net_host_ready if net_mode == "host" else net_client_ready
		btn_net_ready.text = "✓ ГОТОВ К ВЫЛЕТУ  (ОТМЕНИТЬ)" if my_rdy else "ПОДТВЕРДИТЬ ГОТОВНОСТЬ"
	if btn_net_score_limit != null:
		btn_net_score_limit.disabled = (net_mode == "client")
		btn_net_score_limit.text = "ЛИМИТ: %d ОЧК." % settings.net_score_limit
	if btn_net_start:
		btn_net_start.visible = (net_mode == "host"); btn_net_start.disabled = (net_friend_id == 0)
		var both_rdy := net_host_ready and net_client_ready
		btn_net_start.text = ("СТАРТ БОЯ  (2/2 · ВСЕ ГОТОВЫ!)" if both_rdy else "ЗАПУСТИТЬ ОНЛАЙН  (2/2)") if net_friend_id != 0 else "ОЖИДАНИЕ ДРУГА  (1/2)..."
	if btn_net_leave: btn_net_leave.visible = (net_mode != "solo")
	if btn_net_host: btn_net_host.disabled = (net_mode != "solo")
	if btn_net_join: btn_net_join.disabled = (net_mode != "solo")
	if btn_net_mode_toggle:
		btn_net_mode_toggle.disabled = (net_mode == "client")
		btn_net_mode_toggle.text = "ФОРМАТ: 1 × 1 ДУЭЛЬ  (БЕЗ БОТОВ)" if net_duel_only else "ФОРМАТ: 6 × 6  (БОТЫ + ПВО)"
	if btn_start_main:
		if net_mode == "host":
			btn_start_main.text = "СТАРТ ОНЛАЙН  //  2/2" if net_friend_id != 0 else "ОЖИДАНИЕ ДРУГА..."
			btn_start_main.disabled = (net_friend_id == 0)
		elif net_mode == "client":
			btn_start_main.text = "ОЖИДАНИЕ ХОСТА..."; btn_start_main.disabled = true
		else:
			btn_start_main.text = "ДЕЖУРСТВО ПВО  //  6 × 6" if game_role == "sam" else "В БОЙ  //  6 × 6"
			btn_start_main.disabled = false


func _on_net_peer_connected(id: int) -> void:
	if net_mode == "host":
		net_friend_id = id
		net_client_ready = false
		net_ping_timer = 1.0
		_rpc_host_pick_ac.rpc_id(id, selected_ac_id, net_duel_only)
		_push_lobby_meta()
		_append_net_chat("СИСТЕМА", "Игрок 2 (USAF) подключился к брифингу!")
		_update_net_ui("[ OK ] ДРУГ ПОДКЛЮЧЁН (2/2)  ·  ВЫБИРАЙТЕ БОРТЫ И ЖМИТЕ СТАРТ")


func _on_net_peer_disconnected(id: int) -> void:
	if net_mode == "host" and id == net_friend_id:
		net_friend_id = 0
		net_friend_name = "ОЖИДАНИЕ..."
		net_client_ready = false; net_ping_ms = -1
		if remote_player_jet: remote_player_jet.is_remote_human = false; remote_player_jet = null
		_append_net_chat("СИСТЕМА", "Игрок 2 отключился — борт передан боту.")
		_update_net_ui("[ ! ] ДРУГ ОТКЛЮЧИЛСЯ — БОРТ ПЕРЕДАН БОТУ")


func _on_net_connected_ok() -> void:
	net_client_ready = false
	net_ping_timer = 1.0
	_rpc_client_pick_ac.rpc_id(1, selected_ac_id)
	_push_lobby_meta()
	_append_net_chat("СИСТЕМА", "Успешное подключение к хосту (вы за USAF)!")
	_update_net_ui("[ OK ] ПОДКЛЮЧЕНО (2/2)  ·  ВЫ ЗА USAF  ·  ОЖИДАЙТЕ СТАРТА")


func _on_net_connection_failed() -> void:
	_leave_online_lobby(); _update_net_ui("[ ! ] ОШИБКА ПОДКЛЮЧЕНИЯ — ПРОВЕРЬТЕ IP, ПОРТ И RADMIN VPN")


func _on_net_server_disconnected() -> void:
	_leave_online_lobby(); _update_net_ui("[ ! ] ХОСТ ЗАКРЫЛ ЛОББИ")
	if running: open_pause_menu(false)


func _start_online_match_host() -> void:
	if net_mode != "host": return
	var sv := randi(); var rng := RandomNumberGenerator.new(); rng.seed = sv
	var ru_ids := []
	var us_ids := []
	if net_duel_only:
		ru_ids = [selected_ac_id]
		us_ids = [net_friend_ac_id]
	else:
		for s in _pick_squad("RU", selected_ac_id, rng): ru_ids.append(String(s["id"]))
		for s in _pick_squad("US", net_friend_ac_id, rng): us_ids.append(String(s["id"]))
	_rpc_start_online_match.rpc(ru_ids, us_ids, settings.weather, sv, net_duel_only)


func _send_net_sync() -> void:
	if net_mode == "host" and net_friend_id != 0:
		var snap := []
		for idx_j in range(jets.size()):
			var sj: AircraftSpecs.Jet = jets[idx_j]
			var tmask := (1 if sj.wing_l_torn else 0) | (2 if sj.wing_r_torn else 0) | (4 if sj.tail_torn else 0)
			snap.append([idx_j, sj.pos, sj.rot.get_rotation_quaternion(), sj.speed, sj.throttle, sj.afterburner, sj.hp, sj.state, sj.gear_down, 0, sj.airbrake, tmask])
		var gt_mask := 0
		for gi in range(mini(ground_targets.size(), 60)):
			if bool(ground_targets[gi]["alive"]):
				gt_mask |= (1 << gi)
		_rpc_sync_world_state.rpc_id(net_friend_id, snap, int(score["RU"]), int(score["US"]), int(ground_kills["RU"]), int(ground_kills["US"]), gt_mask)
	elif net_mode == "client" and player_jet != null:
		var pj := player_jet
		_rpc_client_jet_state.rpc_id(1, pj.pos, pj.rot.get_rotation_quaternion(), pj.speed, pj.throttle, pj.afterburner, pj.airbrake, pj.gear_down, pj.wing_sweep_anim, pj.state, 0)


@rpc("any_peer", "reliable")
func _rpc_client_pick_ac(ac_id: String) -> void:
	if net_mode == "host":
		net_friend_ac_id = ac_id
		_update_net_ui("[ OK ] ДРУГ (USAF) ВЫБРАЛ %s  ·  ГОТОВ К СТАРТУ" % ac_id.to_upper())


@rpc("authority", "reliable")
func _rpc_host_pick_ac(ac_id: String, duel_only: bool) -> void:
	if net_mode == "client":
		net_host_ac_id = ac_id
		net_duel_only = duel_only
		var mode_s := "ДУЭЛЬ 1v1" if duel_only else "БОЙ 6 НА 6"
		_update_net_ui("[ OK ] ПОДКЛЮЧЕНО  ·  ХОСТ (ВКС РФ): %s  ·  %s" % [ac_id.to_upper(), mode_s])


@rpc("any_peer", "reliable")
func _rpc_lobby_meta(is_host: bool, cs: String, ac_id: String, rdy: bool, duel_only: bool, score_lim: int) -> void:
	var clean_cs := cs.strip_edges().left(16).to_upper()
	if clean_cs == "": clean_cs = "PILOT"
	if is_host and net_mode == "client":
		net_host_name = clean_cs
		net_host_ac_id = ac_id
		net_host_ready = rdy
		net_duel_only = duel_only
		settings.net_score_limit = clampi(score_lim, 5, 50)
		_update_net_ui()
	elif (not is_host) and net_mode == "host":
		net_friend_name = clean_cs
		net_friend_ac_id = ac_id
		net_client_ready = rdy
		_update_net_ui()


@rpc("any_peer", "reliable")
func _rpc_lobby_chat(sender: String, msg: String) -> void:
	_append_net_chat(sender.left(16), msg.left(120))


@rpc("any_peer", "unreliable")
func _rpc_net_ping(t_ms: int) -> void:
	var from_id := multiplayer.get_remote_sender_id()
	if from_id > 0:
		_rpc_net_pong.rpc_id(from_id, t_ms)


@rpc("any_peer", "unreliable")
func _rpc_net_pong(t_ms: int) -> void:
	net_ping_ms = clampi(Time.get_ticks_msec() - t_ms, 0, 9999)
	if not running or paused:
		_update_net_ui()


@rpc("authority", "call_local", "reliable")
func _rpc_start_online_match(ru_ids: Array, us_ids: Array, weather_k: String, seed_val: int, duel_only: bool = false) -> void:
	_close_udp_discovery()
	net_host_ready = false; net_client_ready = false
	settings.weather = weather_k
	net_duel_only = duel_only
	if net_mode == "client": selected_faction = "US"; selected_ac_id = String(us_ids[0])
	elif net_mode == "host": selected_faction = "RU"; selected_ac_id = String(ru_ids[0])
	_start_match_internal(ru_ids, us_ids, seed_val, true)


@rpc("any_peer", "unreliable_ordered")
func _rpc_client_jet_state(pos: Vector3, quat: Quaternion, spd: float, thr: float, ab: bool, brk: bool, gear: bool, sw: float, st: String, cph: int = 0) -> void:
	if net_mode != "host" or remote_player_jet == null: return
	var r := remote_player_jet
	if r.state == "dead" or r.state == "dying": return
	r.net_tgt_pos = pos; r.net_tgt_basis = Basis(quat).orthonormalized()
	r.speed = spd; r.throttle = thr; r.afterburner = ab; r.airbrake = brk; r.gear_down = gear
	r.wing_sweep_anim = sw; r.state = st


@rpc("authority", "unreliable_ordered")
func _rpc_sync_world_state(jets_snap: Array, sc_ru: int, sc_us: int, gk_ru: int, gk_us: int, gt_mask: int = -1) -> void:
	if net_mode != "client" or not running: return
	score["RU"] = sc_ru; score["US"] = sc_us; ground_kills["RU"] = gk_ru; ground_kills["US"] = gk_us
	if gt_mask >= 0:
		for gi in range(mini(ground_targets.size(), 60)):
			var al := ((gt_mask & (1 << gi)) != 0)
			if bool(ground_targets[gi]["alive"]) != al:
				ground_targets[gi]["alive"] = al
				var gn = ground_targets[gi]["node"]
				if gn != null and is_instance_valid(gn):
					(gn as Node3D).visible = al
	for item in jets_snap:
		var idx := int(item[0])
		if idx < 0 or idx >= jets.size(): continue
		var j: AircraftSpecs.Jet = jets[idx]
		if j == player_jet:
			var new_hp := float(item[6])
			if new_hp < j.hp - 1.0:
				j.damage_flash = minf(1.0, j.damage_flash + 0.45)
				shake_mag = maxf(shake_mag, 0.28)
			j.hp = new_hp
			j.update_damage_shader()
			if String(item[7]) in ["dying", "dead"] and j.state != String(item[7]):
				j.state = String(item[7])
			continue
		j.net_tgt_pos = item[1]; j.net_tgt_basis = Basis(item[2] as Quaternion).orthonormalized()
		j.speed = float(item[3]); j.throttle = float(item[4]); j.afterburner = bool(item[5])
		j.hp = float(item[6]); j.state = String(item[7]); j.gear_down = bool(item[8])
		if item.size() > 10:
			j.airbrake = bool(item[10])
		if item.size() > 11:
			var tm_s := int(item[11])
			var wl_t := (tm_s & 1) != 0
			var wr_t := (tm_s & 2) != 0
			var tl_t := (tm_s & 4) != 0
			if wl_t != j.wing_l_torn or wr_t != j.wing_r_torn or tl_t != j.tail_torn:
				j.wing_l_torn = wl_t; j.wing_r_torn = wr_t; j.tail_torn = tl_t
				if wl_t: j.wing_l_cut = minf(j.wing_l_cut, 2.8)
				if wr_t: j.wing_r_cut = minf(j.wing_r_cut, 2.8)
				if tl_t: j.tail_cut = minf(j.tail_cut, 5.2)
				j.update_damage_shader()
		j.root.visible = (j.state != "dead")


@rpc("authority", "reliable")
func _rpc_host_fx(kind: String, shooter_uid: String, target_uid: String, pos: Vector3, dir: Vector3, extra: float) -> void:
	if net_mode != "client" or not running: return
	var shooter: AircraftSpecs.Jet = null
	var tgt: AircraftSpecs.Jet = null
	for e in jets:
		if shooter_uid != "" and e.uid == shooter_uid: shooter = e
		if target_uid != "" and e.uid == target_uid: tgt = e
	match kind:
		"CANNON":
			var fac := shooter.faction if shooter != null else "RU"
			vfx.spawn_bullet(pos, dir.normalized() * extra, fac, 0.0, 2.0, shooter, false)
			if pos.distance_squared_to(cam.position) < 2600.0 * 2600.0:
				_play_sfx_bus("cannon", -15.0, SettingsManager.BUS_WEAPONS, 0.06)
		"IR", "ARH":
			if shooter != null:
				shooter.cd[1 if kind == "IR" else 2] = 0.0
				_fire_missile(shooter, tgt, kind)
		"SAM":
			_launch_sam_missile(pos, shooter_uid, tgt, extra > 0.5, false)
		"FLARE":
			if shooter != null:
				shooter.flare_cd = 0.0
				_deploy_flares(shooter)
		"EXPL":
			vfx.spawn_explosion(pos, extra, true, false, false)
			var d := pos.distance_to(cam.position)
			if d < 7500.0:
				_play_sfx_bus("explosion", lerpf(-20.0, -5.0, clampf(1.0 - d / 7500.0, 0.0, 1.0)), SettingsManager.BUS_ENV, 0.14)


@rpc("authority", "reliable")
func _rpc_host_match_over(win_fac: String, sub_txt: String, is_strat: bool) -> void:
	if net_mode != "client" or match_over: return
	match_over = true
	var won := (win_fac == selected_faction)
	lbl_go_title.text = ("СТРАТЕГИЧЕСКАЯ ПОБЕДА!" if won else "БАЗА РАЗГРОМЛЕНА") if is_strat else ("ПОБЕДА!" if won else "ПОРАЖЕНИЕ")
	lbl_go_sub.text = sub_txt
	gameover_panel.visible = true


@rpc("any_peer", "reliable")
func _rpc_client_fire(kind: String, target_uid: String) -> void:
	if net_mode != "host" or remote_player_jet == null or remote_player_jet.state != "flying": return
	var r := remote_player_jet
	var tgt: AircraftSpecs.Jet = null
	if target_uid != "":
		for e in jets:
			if e.uid == target_uid and e.state == "flying": tgt = e; break
	match kind:
		"CANNON": _fire_cannon(r)
		"IR": _fire_missile(r, tgt, "IR")
		"ARH": _fire_missile(r, tgt, "ARH")
		"KAB": _drop_bomb(r, "KAB", null)
		"FAB": _drop_bomb(r, "FAB", null)
		"FLARE": _deploy_flares(r)


# ============================================================================
# SKY STRIKE 3D 2.0 — 4K RAINDROPS, 3D STORM RAIN & LIGHTNING + EJECTION SYSTEM
# ============================================================================
func _update_storm_rain_and_lightning(dt: float, in_hangar: bool) -> void:
	# Single locked blazing sunny arid desert daylight — drives blowing 3D sand wisps & heat-dust atmosphere!
	if lightning_light != null:
		lightning_light.light_energy = 0.0
	if sky_mat != null:
		sky_mat.set_shader_parameter("lightning_flash", 0.0)

	var is_ulq := settings.quality_preset == "ulq"
	var cam_pos := cam.global_position if cam != null else Vector3.ZERO
	var gnd_y := maxf(18.0, WorldBuilder.terrain_height(cam_pos.x, cam_pos.z))
	var agl := maxf(0.0, cam_pos.y - gnd_y)
	# Thick dusty sand close to desert floor/runway/hangar, clearing gently above 3,200 m AGL
	var alt_dust := 1.0 if in_hangar else clampf(1.0 - agl / 3200.0, 0.22, 1.0)
	var spd_f := 0.22 if in_hangar else clampf((player_jet.speed if player_jet != null else 0.0) / 380.0, 0.15, 1.25)

	if rain_node != null and is_instance_valid(rain_node):
		var show_3d := (not is_ulq) and (in_hangar or agl < 2800.0)
		rain_node.visible = show_3d
		if show_3d:
			rain_fall_y = fmod(rain_fall_y + dt * (11.5 + spd_f * 14.0), 48.0)
			# Drift sideways across the desert wind while staying wrapped safely around camera (>=9.5m inner hole)
			var snap_x := floorf(cam_pos.x / 48.0) * 48.0
			var snap_z := floorf(cam_pos.z / 48.0) * 48.0
			var drift_x := fmod(rain_fall_y, 48.0) - 24.0
			var drift_z := fmod(rain_fall_y * 0.34, 48.0) - 24.0
			# Keep camera strictly inside the safe exclusion center on hangar orbit, subtle wrap drift in flight
			if in_hangar:
				rain_node.global_position = Vector3(cam_pos.x, maxf(gnd_y + 10.0, cam_pos.y), cam_pos.z)
				rain_node.rotation.y += dt * 0.045
			else:
				rain_node.global_position = Vector3(cam_pos.x, maxf(gnd_y + 14.0, cam_pos.y), cam_pos.z)
				rain_node.rotation.y = fmod(rain_node.rotation.y + dt * (0.06 + spd_f * 0.05), TAU)
				var _unused := Vector2(snap_x + drift_x, snap_z + drift_z)

	if rain_overlay_rect != null and rain_overlay_mat != null:
		rain_overlay_rect.visible = not is_ulq
		if not is_ulq:
			var low_ab_boost := 0.22 if (not in_hangar and player_jet != null and player_jet.afterburner and agl < 160.0) else 0.0
			rain_overlay_mat.set_shader_parameter("dust_intensity", (0.94 if in_hangar else (0.28 + alt_dust * 0.70 + low_ab_boost)))
			rain_overlay_mat.set_shader_parameter("shimmer_amount", 0.0) # Disabled screen warp (prevents low-alt swimming!)
			rain_overlay_mat.set_shader_parameter("speed_factor", spd_f)
			if cam != null and sun_light != null:
				var sun_dir := sun_light.global_transform.basis.z.normalized()
				var cam_fwd := -cam.global_transform.basis.z
				var sun_dot := sun_dir.dot(cam_fwd)
				var vp_sz := get_viewport().get_visible_rect().size
				var sx := clampf(0.5 + sun_dir.dot(cam.global_transform.basis.x) * 0.55, -0.25, 1.25)
				var sy := clampf(0.5 - sun_dir.dot(cam.global_transform.basis.y) * 0.55, -0.25, 1.25)
				var sun_far := cam.global_position + sun_dir * 50000.0
				if sun_dot > 0.12 and vp_sz.x > 1.0 and vp_sz.y > 1.0 and not cam.is_position_behind(sun_far):
					var sp := cam.unproject_position(sun_far)
					sx = clampf(sp.x / vp_sz.x, -0.35, 1.35)
					sy = clampf(sp.y / vp_sz.y, -0.35, 1.35)
				var edge_fade := clampf(1.0 - maxf(0.0, maxf(absf(sx - 0.5) - 0.52, absf(sy - 0.5) - 0.52)) * 2.4, 0.0, 1.0)
				var s_vis := clampf((sun_dot - 0.15) / 0.50, 0.0, 1.0) * edge_fade
				rain_overlay_mat.set_shader_parameter("sun_screen_x", sx)
				rain_overlay_mat.set_shader_parameter("sun_screen_y", sy)
				rain_overlay_mat.set_shader_parameter("sun_visible", s_vis)

	# In hangar, gently spawn rolling golden wind-blown dust wisps across the far apron behind the jet!
	if in_hangar and not is_ulq and vfx != null:
		ambient_dust_cd -= dt
		if ambient_dust_cd <= 0.0:
			ambient_dust_cd = 0.55
			var h_c := Vector3(-23000.0, 20.0, -3200.0) if selected_faction == "RU" else Vector3(23000.0, 20.0, 3200.0)
			if cam != null:
				var fwd_c := -cam.global_transform.basis.z
				fwd_c.y = 0.0
				if fwd_c.length_squared() > 0.01:
					fwd_c = fwd_c.normalized()
					var r_c := cam.global_transform.basis.x
					var dp := cam_pos + fwd_c * randf_range(38.0, 125.0) + r_c * randf_range(-58.0, 58.0)
					dp.y = h_c.y + randf_range(1.2, 6.0)
					vfx.spawn_smoke(dp, 4, randf_range(2.8, 5.2), randf_range(3.8, 5.8), r_c * 14.5 + Vector3(0.0, 0.65, 0.0), 1.85)


func _clear_ejection() -> void:
	if eject_overlay != null and is_instance_valid(eject_overlay):
		eject_overlay.visible = false
	for k in ["pilot_root", "seat_sep_node", "canopy_node"]:
		var n = eject_state.get(k, null)
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	eject_state.clear()


func _find_alive_ally_jet() -> AircraftSpecs.Jet:
	if sandbox_mode or net_mode != "solo":
		return null
	var ppos := Vector3(eject_state.get("pos", Vector3.ZERO))
	var best: AircraftSpecs.Jet = null
	var best_d := 1e12
	for j in jets:
		if j.faction == selected_faction and j.state == "flying" and j.hp > 0.0 and not bool(j.ai_ejected):
			var d: float = j.pos.distance_squared_to(ppos)
			if d < best_d:
				best_d = d; best = j
	return best


func _switch_after_ejection_to_ally(ally: AircraftSpecs.Jet) -> void:
	if ally == null or ally.state != "flying":
		return
	_clear_ejection()
	for j in jets:
		j.is_player = false
	ally.is_player = true
	player_jet = ally
	game_role = "pilot"
	sam_active = false
	locked_target = null; manual_target_uid = ""; lock_progress = 0.0; was_locked = false
	if hud_root != null: hud_root.visible = true
	if hud_overlay != null: hud_overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if cam != null:
		cam.position = ally.pos - ally.forward() * 18.0 + ally.up_vec() * 4.5
	_show_banner("ПЕРЕКЛЮЧЕНИЕ НА СОЮЗНЫЙ БОРТ: %s" % String(ally.spec["name"]), Color(0.34, 0.96, 0.62), 3.6)
	_refresh_hud_hints()
	_update_hud_panels()


func _on_eject_ally_pressed() -> void:
	var ally := _find_alive_ally_jet()
	if ally != null:
		_switch_after_ejection_to_ally(ally)


func _on_eject_restart() -> void:
	_clear_ejection()
	if sandbox_mode:
		start_sandbox()
	else:
		start_match()


func _on_eject_lobby() -> void:
	_clear_ejection()
	open_pause_menu(false)


func trigger_ejection() -> void:
	if player_jet == null or player_jet.state == "dead" or bool(eject_state.get("active", false)):
		return
	var p := player_jet
	var fac := p.faction
	var jet_up := p.up_vec()
	var jet_fwd := p.forward()
	var jet_pos := p.pos
	var jet_vel := p.vel if p.state == "flying" else Vector3.ZERO

	# Hide seated cockpit pilot & canopy glass inside the now-unmanned fighter jet!
	var jet_node: Node3D = p.root
	if jet_node != null and is_instance_valid(jet_node):
		var cp_pilot := jet_node.find_child("CockpitPilotSeat", true, false)
		if cp_pilot is Node3D:
			(cp_pilot as Node3D).visible = false
		var cp_glass := jet_node.find_child("CanopyGlassMesh", true, false)
		if cp_glass is Node3D:
			(cp_glass as Node3D).visible = false

	# 1. Spawn tumbling jettisoned canopy glass shell
	var can_root := Node3D.new()
	can_root.position = jet_pos + jet_fwd * 4.2 + jet_up * 1.4
	var cm := MeshInstance3D.new()
	var cap := CapsuleMesh.new(); cap.radius = 0.62; cap.height = 3.1; cap.radial_segments = 12
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.16, 0.28, 0.36, 0.55); cmat.roughness = 0.04; cmat.metallic = 0.25
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.mesh = cap; cm.material_override = cmat; cm.rotation_degrees.x = 90.0
	can_root.add_child(cm)
	world_root.add_child(can_root)

	# 2. Spawn full-scale detailed articulated 3D pilot + K-36D / ACES II rocket ejection seat!
	var built := AircraftBuilder.build_detailed_pilot_and_seat(fac, String(p.spec.get("id", "")) if p != null else "")
	var p_root: Node3D = built["root"]
	var seat_n: Node3D = built["seat"]
	var rockets_n: Node3D = built["rockets"]
	p_root.scale = Vector3(1.65, 1.65, 1.65)
	p_root.position = jet_pos + jet_fwd * 3.8 + jet_up * 1.8
	p_root.basis = p.rot
	rockets_n.visible = true
	world_root.add_child(p_root)

	# Pre-attach folded 16-gore orange/white rescue parachute (inflates smoothly at t = 1.35s!)
	var chute := AircraftBuilder.build_parachute_canopy()
	chute.visible = false
	chute.scale = Vector3(0.05, 0.05, 0.05)
	p_root.add_child(chute)

	# Make unmanned jet lose throttle and gently pitch/roll away dramatically!
	p.is_player = false
	p.afterburner = false
	p.throttle = 0.0
	# Send abandoned unmanned jet into a dramatic burning crash spiral into the desert!
	p.in_roll = 0.42
	p.in_pitch = -0.22
	p.hp = 0.0
	p.state = "dying"
	p.dying_timer = 14.0
	p.ai_ejected = true
	p.spin_rate = 1.65

	# Pyrotechnic canopy separation + rocket catapult audio + smoke/flash burst!
	_play_sfx_bus("eject", -2.5, SettingsManager.BUS_WEAPONS, 0.0)
	_play_sfx_bus("missile", -1.5, SettingsManager.BUS_WEAPONS, 0.0)
	vfx.spawn_smoke(p_root.position, 5, 1.4, 0.35, jet_vel * 0.15 + jet_up * 12.0, 1.7)
	vfx.spawn_smoke(p_root.position, 0, 2.4, 2.4, jet_vel * 0.2, 2.6)

	eject_state = {
		"active": true,
		"t": 0.0,
		"pos": p_root.position,
		"vel": jet_vel * 0.42 + jet_up * 54.0 - jet_fwd * 8.0,
		"pilot_root": p_root,
		"seat_node": seat_n,
		"rockets_node": rockets_n,
		"chute_node": chute,
		"seat_separated": false,
		"seat_sep_node": null,
		"seat_pos": Vector3.ZERO,
		"seat_vel": Vector3.ZERO,
		"canopy_node": can_root,
		"canopy_pos": can_root.position,
		"canopy_vel": jet_vel * 0.35 + jet_up * 26.0 - jet_fwd * 28.0,
		"chute_open": false,
		"landed": false,
		"smoke_cd": 0.0,
		"cam_yaw": 0.55,
		"jet_ref": p,
		"auto_switch_t": 4.0,
		"overlay_shown": false,
	}
	_show_banner("КАТАПУЛЬТИРОВАНИЕ!  РАКЕТНОЕ КРЕСЛО АКТИВИРОВАНО!", Color(0.98, 0.72, 0.18), 2.8)


func _step_ejection(dt: float) -> void:
	if not bool(eject_state.get("active", false)):
		return
	var t: float = float(eject_state["t"]) + dt
	eject_state["t"] = t

	# 1. Tumble jettisoned canopy
	var can_n: Node3D = eject_state.get("canopy_node", null)
	if can_n != null and is_instance_valid(can_n):
		var cv: Vector3 = eject_state["canopy_vel"]
		cv.y -= 14.0 * dt
		cv *= exp(-0.45 * dt)
		var cp: Vector3 = eject_state["canopy_pos"] + cv * dt
		eject_state["canopy_vel"] = cv; eject_state["canopy_pos"] = cp
		can_n.position = cp
		can_n.rotate_x(dt * 5.2); can_n.rotate_z(dt * 3.1)
		if t > 10.0 or cp.y < WorldBuilder.terrain_height(cp.x, cp.z):
			can_n.queue_free(); eject_state["canopy_node"] = null

	# 2. Pilot & rocket seat physics
	var p_root: Node3D = eject_state["pilot_root"]
	var seat_n: Node3D = eject_state["seat_node"]
	var rockets_n: Node3D = eject_state["rockets_node"]
	var chute: Node3D = eject_state["chute_node"]
	var pos: Vector3 = eject_state["pos"]
	var vel: Vector3 = eject_state["vel"]
	var landed: bool = bool(eject_state["landed"])

	if not landed:
		if t < 0.72:
			# Under-seat solid rocket boost burn!
			vel += Vector3.UP * (26.0 * dt)
			rockets_n.visible = true
			var scd: float = float(eject_state["smoke_cd"]) - dt
			if scd <= 0.0:
				scd = 0.032
				vfx.spawn_smoke(pos - Vector3.UP * 1.4, 0, 1.35, 3.4, Vector3(randf_range(-2, 2), -4.0, randf_range(-2, 2)), 2.2)
			eject_state["smoke_cd"] = scd
		else:
			rockets_n.visible = false

		# Separate seat & deploy 16-gore orange/white parachute at t = 1.25s!
		if t >= 1.25 and not bool(eject_state["chute_open"]):
			eject_state["chute_open"] = true
			chute.visible = true
			_play_sfx_bus("chute", -3.0, SettingsManager.BUS_ENV, 0.0)
			if seat_n != null and is_instance_valid(seat_n) and not bool(eject_state["seat_separated"]):
				eject_state["seat_separated"] = true
				var sep_xf := seat_n.global_transform
				seat_n.get_parent().remove_child(seat_n)
				world_root.add_child(seat_n)
				seat_n.global_transform = sep_xf
				eject_state["seat_sep_node"] = seat_n
				eject_state["seat_pos"] = sep_xf.origin
				eject_state["seat_vel"] = vel + Vector3(randf_range(-4, 4), -6.0, randf_range(-4, 4))

		if bool(eject_state["chute_open"]):
			var ch_t := clampf((t - 1.25) / 0.65, 0.0, 1.0)
			var infl := 1.0 - pow(1.0 - ch_t, 3.0)
			chute.scale = Vector3(infl, infl, infl)
			# Smooth aerodynamic drag -> gentle ~6.2 m/s canopy descent
			vel.x *= exp(-2.4 * dt)
			vel.z *= exp(-2.4 * dt)
			vel.y = lerpf(vel.y, -6.2, 1.0 - exp(-3.4 * dt))
			# Gentle realistic pendulum sway under parachute canopy
			var sway_x := sin(t * 1.45) * 0.11
			var sway_z := cos(t * 1.15) * 0.09
			p_root.basis = p_root.basis.slerp(Basis.from_euler(Vector3(sway_x, float(eject_state["cam_yaw"]) * 0.25, sway_z)), minf(1.0, dt * 4.5)).scaled(Vector3(1.65, 1.65, 1.65)) if false else Basis.from_euler(Vector3(sway_x, 0.0, sway_z))
			p_root.scale = Vector3(1.65, 1.65, 1.65)
		else:
			vel.y -= 9.81 * dt
			vel *= exp(-0.35 * dt)
			p_root.rotation.x = lerpf(p_root.rotation.x, -0.25, dt * 2.5)
			p_root.rotation.z = lerpf(p_root.rotation.z, 0.0, dt * 3.0)

		pos += vel * dt
		var floor_h := maxf(0.0, WorldBuilder.terrain_height(pos.x, pos.z)) + 0.6
		if pos.y <= floor_h:
			pos.y = floor_h
			vel = Vector3.ZERO
			eject_state["landed"] = true
			chute.visible = false
			_show_banner("ПИЛОТ УСПЕШНО ПРИЗЕМЛИЛСЯ!  ·  [%s] НОВЫЙ ВЫЛЕТ" % settings.get_primary_key_name("quick_restart"), Color(0.32, 0.92, 0.56), 15.0)
		eject_state["pos"] = pos; eject_state["vel"] = vel
		p_root.position = pos

	# Show Post-Ejection Choice Overlay (Allied Bot / Restart / Lobby) once parachute deploys!
	if t >= 1.35:
		var ally := _find_alive_ally_jet()
		if not bool(eject_state.get("overlay_shown", false)):
			eject_state["overlay_shown"] = true
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			if eject_overlay != null:
				eject_overlay.visible = true
		if ally != null:
			var rem := maxf(0.0, float(eject_state.get("auto_switch_t", 4.0)) - dt)
			eject_state["auto_switch_t"] = rem
			if btn_eject_ally != null:
				btn_eject_ally.visible = true
				btn_eject_ally.text = "[SPACE / 1]  ЗА БОТА: %s" % String(ally.spec["name"]).left(16)
			if eject_auto_bar != null:
				eject_auto_bar.visible = true
				eject_auto_bar.value = rem
			if lbl_eject_status != null:
				lbl_eject_status.text = "Переход за союзный борт (%s) через %.1f с — или выберите действие:" % [String(ally.spec["name"]), rem]
			if rem <= 0.0:
				_switch_after_ejection_to_ally(ally)
				return
		else:
			if btn_eject_ally != null:
				btn_eject_ally.visible = false
			if eject_auto_bar != null:
				eject_auto_bar.visible = false
			if lbl_eject_status != null:
				lbl_eject_status.text = "Союзных бортов в воздухе нет — начните заново или вернитесь в лобби."

	# 3. Tumble separated ejection seat away to the ground
	var sep_n: Node3D = eject_state.get("seat_sep_node", null)
	if sep_n != null and is_instance_valid(sep_n):
		var sv: Vector3 = eject_state["seat_vel"]
		sv.y -= 16.0 * dt
		var sp: Vector3 = eject_state["seat_pos"] + sv * dt
		eject_state["seat_vel"] = sv; eject_state["seat_pos"] = sp
		sep_n.position = sp
		sep_n.rotate_x(dt * 3.8); sep_n.rotate_y(dt * 2.4)
		if sp.y < WorldBuilder.terrain_height(sp.x, sp.z) - 2.0:
			sep_n.queue_free(); eject_state["seat_sep_node"] = null

	# 4. Dramatic smooth chase camera showcasing the detailed pilot, parachute & departing jet!
	var cyaw: float = float(eject_state["cam_yaw"]) + dt * 0.22
	eject_state["cam_yaw"] = cyaw
	var c_dist := 24.5 if bool(eject_state["chute_open"]) else 10.5
	var c_h := 3.8 if bool(eject_state["chute_open"]) else 2.2
	var des_cam := pos + Vector3(cos(cyaw) * c_dist, c_h, sin(cyaw) * c_dist)
	cam.position = cam.position.lerp(des_cam, 1.0 - exp(-6.0 * dt))
	cam.fov = lerpf(cam.fov, 48.0, 1.0 - exp(-4.0 * dt))
	var look_tgt := pos + Vector3(0.0, 5.6 if bool(eject_state["chute_open"]) else 0.9, 0.0)
	VfxPool.safe_look_at(cam, look_tgt)
