extends Node3D

# ============================================================================
# SKY STRIKE 3D — AAA REMAKE (Godot 4.3 Forward+ Vulkan)
# Modular Architecture:
#   SettingsManager  — Persistent user://settings.cfg, full key rebinding, 5 audio buses
#   AircraftSpecs    — 25 aircraft (12 RU + 13 US), ordnance physics, Jet 6-DOF state
#   AircraftBuilder  — Smooth normal/UV meshes, NACA control surfaces, TVC nozzles, cockpit
#   WorldBuilder     — 38x38 km multi-biome terrain, canyon passes, LOS, forests, airfields
#   VfxPool          — Zero-allocation pools (tracers, smoke, flak, explosions, craters)
#   FlightPhysics    — Fixed 60Hz 6-DOF aerodynamics, Pugachev's Cobra, asymmetric ordnance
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
var settings: SettingsManager
var builder: AircraftBuilder
var vfx: VfxPool
var ui_builder: UiBuilder
var frustum_streamer = FrustumStreamerScript.new()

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
var msl_flame_mesh: SphereMesh
var msl_flame_mat: StandardMaterial3D

# Scene nodes
var world_root: Node3D
var hangar_root: Node3D
var hangar_preview_holder: Node3D
var hangar_ring_mat: StandardMaterial3D
var hangar_cam_angle: float = 0.55
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var lightning_light: OmniLight3D
var cam: Camera3D

var terrain_mat: ShaderMaterial
var ocean_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var radar_dishes: Array = []
var cloud_centers: Array = []
var cloud_nodes: Array = []
var ils_gates_node: Node3D
var ccip_marker_node: Node3D

# Selection & Mode State
var selected_faction: String = "RU"
var selected_ac_id: String = "su35"
var game_role: String = "pilot"   # pilot | sam
var cam_mode: int = 0             # 0=Chase, 1=Cockpit, 2=Nose, 3=Orbit, 4=Target
var orbit_angle_x: float = 0.35
var orbit_angle_y: float = 0.22

# Playable SAM/AAA Operator Mode
var sam_active: bool = false
var player_sam = null
var sam_yaw: float = 0.0
var sam_pitch: float = 0.26
var sam_zoom: bool = false
var sam_radar_on: bool = true
var sam_wpn: int = 0              # 0=Long SAM, 1=Short SAM, 2=30mm AAA/CIWS
var sam_ammo: Dictionary = {"long": 8, "short": 12}
var sam_reload_t: float = 0.0
var sam_fire_cd: float = 0.0
var sam_gun_cd: float = 0.0
var sam_radar_sweep: float = 0.0

# Online 1v1 Duel or 7v7 (ENet UDP + Auto UPnP + Full FX Sync)
var net_mode: String = "solo"     # solo | host | client
var net_peer: ENetMultiplayerPeer = null
var net_friend_id: int = 0
var net_friend_ac_id: String = "f22"
var net_host_ac_id: String = "su35"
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
var cobra_cam_locked: bool = false
var cobra_cam_fwd: Vector3 = Vector3.FORWARD
var cobra_cam_hold_t: float = 0.0
var cobra_cam_blend: float = 0.0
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
var lbl_menu_status: Label
var btn_resume: Button
var btn_quick_restart: Button
var btn_start_main: Button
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
var net_ip_input: LineEdit
var net_port_input: LineEdit
var lbl_net_ip_info: Label
var lbl_net_status: Label
var btn_net_copy_ip: Button
var btn_net_mode_toggle: Button
var btn_net_host: Button
var btn_net_join: Button
var btn_net_start: Button
var btn_net_leave: Button
var gameover_panel: PanelContainer
var lbl_go_title: Label
var lbl_go_sub: Label


func _ready() -> void:
	settings = SettingsManager.new()
	settings.load_settings()
	selected_faction = settings.last_faction
	selected_ac_id = String(AircraftSpecs.find_spec(selected_faction, settings.last_aircraft)["id"])
	game_role = settings.last_role

	_preload_assets()

	builder = AircraftBuilder.new()
	builder.setup(livery_shader, ab_shader, mesh_cache, mesh_rigs, tex_cache)

	vfx = VfxPool.new()
	vfx.init_shared_assets()

	_setup_audio_pool()
	_setup_scene_roots()
	_setup_multiplayer_signals()

	ui_builder = UiBuilder.new()
	ui_builder.build_all(self)

	_rebuild_world()
	_build_hangar_stage()
	_rebuild_hangar_preview()
	apply_all_graphics(false)
	_update_net_ui("ОФФЛАЙН (СОЛО 7 НА 7 · 6-DOF · ПВО)")
	_refresh_menu_cards()
	_refresh_hud_hints()
	ui_builder.show_brand_splash(self)


func _preload_assets() -> void:
	livery_shader = load("res://shaders/aircraft_livery.gdshader")
	ab_shader = load("res://shaders/afterburner.gdshader")
	hdris["clear"] = load("res://assets/hdri/clear_4k.hdr")
	hdris["sunset"] = load("res://assets/hdri/sunset_4k.hdr")
	hdris["storm"] = load("res://assets/hdri/storm_4k.hdr")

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
	for gk in [
		"armor_detail_albedo", "armor_detail_normal", "armor_rough_wear",
		"tracks_albedo", "tracks_normal"
	]:
		tex_cache[gk] = load("res://assets/textures/ground/%s.png" % gk)
	tex_cache["brand_icon"] = load("res://assets/branding/icon.png")
	tex_cache["brand_splash"] = load("res://assets/branding/splash_sky_strike.jpg")

	for s_name in [
		"cannon", "missile", "flare", "explosion", "thunder",
		"gear", "apu", "rwr", "lock_tone", "engine_loop", "afterburner_loop",
		"wheel_roll", "belly_scrape", "sonic_boom"
	]:
		sfx_streams[s_name] = load("res://assets/audio/%s.wav" % s_name)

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
		"res://assets/models/b1b_wing_l.obj", "res://assets/models/b1b_wing_r.obj",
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

	msl_flame_mesh = SphereMesh.new()
	msl_flame_mesh.radius = 0.48; msl_flame_mesh.height = 1.9; msl_flame_mesh.radial_segments = 8; msl_flame_mesh.rings = 4
	msl_flame_mat = StandardMaterial3D.new()
	msl_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	msl_flame_mat.albedo_color = Color(1.0, 0.85, 0.34)
	msl_flame_mat.emission_enabled = true; msl_flame_mat.emission = Color(1.0, 0.62, 0.14); msl_flame_mat.emission_energy_multiplier = 7.0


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


func _rebuild_world() -> void:
	# Free any leftover active dynamic missiles/bombs first so zero orphan nodes exist
	_clear_dynamic_projectiles()
	var res := WorldBuilder.build_world(world_root, tex_cache, mesh_cache, ground_rig, settings, selected_faction)
	terrain_mat = res["terrain_mat"]
	ocean_mat = res["ocean_mat"]
	cloud_mat = res["cloud_mat"]
	radar_dishes = res["radar_dishes"]
	cloud_centers = res["cloud_centers"]
	cloud_nodes = res["cloud_nodes"]
	ground_targets = res["ground_targets"]
	ils_gates_node = res["ils_gates"]
	ccip_marker_node = res["ccip_marker"]
	vfx.build_pools(world_root, settings.terrain_detail)
	world_built_detail = settings.terrain_detail
	WorldBuilder.apply_environment(world_env, sun_light, cam, hdris, terrain_mat, ocean_mat, cloud_mat, settings)


func apply_all_graphics(rebuild_terrain: bool = false) -> void:
	settings.apply_display(get_viewport())
	settings.apply_audio()
	if rebuild_terrain and not running:
		_rebuild_world()
	else:
		WorldBuilder.apply_environment(world_env, sun_light, cam, hdris, terrain_mat, ocean_mat, cloud_mat, settings)


func _build_hangar_stage() -> void:
	for ch in hangar_root.get_children():
		hangar_root.remove_child(ch)
		ch.queue_free()
	hangar_root.position = Vector3(0.0, 920.0, 0.0)

	var pad := MeshInstance3D.new()
	var pcyl := CylinderMesh.new(); pcyl.top_radius = 29.0; pcyl.bottom_radius = 31.5; pcyl.height = 1.8; pcyl.radial_segments = 64
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = tex_cache["asphalt_diff_4k"]
	pmat.normal_enabled = true; pmat.normal_texture = tex_cache["asphalt_nor_4k"]
	pmat.roughness_texture = tex_cache["asphalt_rough_4k"]
	pmat.roughness = 0.54; pmat.metallic = 0.18; pmat.uv1_scale = Vector3(4.5, 4.5, 1.0)
	pad.mesh = pcyl; pad.material_override = pmat; pad.position = Vector3(0, -0.9, 0)
	hangar_root.add_child(pad)

	var ring := MeshInstance3D.new()
	var rtor := TorusMesh.new(); rtor.inner_radius = 25.2; rtor.outer_radius = 25.8; rtor.rings = 64; rtor.ring_segments = 10
	hangar_ring_mat = StandardMaterial3D.new()
	hangar_ring_mat.albedo_color = Color(0.24, 0.82, 1.0)
	hangar_ring_mat.emission_enabled = true; hangar_ring_mat.emission = Color(0.20, 0.78, 1.0); hangar_ring_mat.emission_energy_multiplier = 2.8
	ring.mesh = rtor; ring.material_override = hangar_ring_mat; ring.position = Vector3(0, 0.08, 0)
	hangar_root.add_child(ring)

	# 3-point War Thunder/Ace Combat studio lighting showing smooth aircraft curves & camo
	for ldef in [
		[Vector3(20.0, 16.0, -18.0), Color(1.0, 0.96, 0.90), 8.2],
		[Vector3(-18.0, 14.0, -14.0), Color(0.84, 0.92, 1.0), 5.6],
		[Vector3(0.0, 11.0, 22.0), Color(0.46, 0.82, 1.0), 6.8],
	]:
		var ol := OmniLight3D.new()
		ol.position = ldef[0]; ol.light_color = ldef[1]; ol.light_energy = ldef[2]; ol.omni_range = 82.0
		hangar_root.add_child(ol)

	hangar_preview_holder = Node3D.new()
	hangar_root.add_child(hangar_preview_holder)


func _rebuild_hangar_preview() -> void:
	if hangar_preview_holder == null:
		return
	for ch in hangar_preview_holder.get_children():
		hangar_preview_holder.remove_child(ch)
		ch.queue_free()
	if hangar_ring_mat != null:
		var rc := Color(0.22, 0.88, 0.56) if selected_faction == "RU" else Color(0.24, 0.78, 1.0)
		hangar_ring_mat.albedo_color = rc; hangar_ring_mat.emission = rc

	if game_role == "sam":
		var fid := 0 if selected_faction == "RU" else 1
		var m_hull := WorldBuilder.make_ground_armor_mat(tex_cache, fid, 0)
		var m_turr := WorldBuilder.make_ground_armor_mat(tex_cache, fid, 1)
		var m_guns := WorldBuilder.make_ground_armor_mat(tex_cache, fid, 2)
		var m_radr := WorldBuilder.make_ground_armor_mat(tex_cache, fid, 3)
		var m_lnch := WorldBuilder.make_ground_armor_mat(tex_cache, fid, 4)
		# Showcase BOTH BUK-M2 SAM and ZSU-23-4 Shilka side-by-side with full multi-zone PBR armor!
		var sam_r := Node3D.new(); sam_r.position = Vector3(-6.2, 0.05, 0.0); sam_r.scale = Vector3(1.5, 1.5, 1.5)
		hangar_preview_holder.add_child(sam_r)
		var sh := MeshInstance3D.new(); sh.mesh = mesh_cache["res://assets/models/sam_hull.obj"]; sh.material_override = m_hull; sam_r.add_child(sh)
		var stp: Array = ground_rig.get("sam", {}).get("turret_pivot", [0.0, 2.53, -0.83])
		var slp: Array = ground_rig.get("sam", {}).get("launcher_local_pivot", [0.0, 1.35, 4.83])
		var st := MeshInstance3D.new(); st.mesh = mesh_cache["res://assets/models/sam_turret.obj"]; st.material_override = m_turr
		st.position = Vector3(stp[0], stp[1], stp[2]); sam_r.add_child(st)
		var sl := MeshInstance3D.new(); sl.mesh = mesh_cache["res://assets/models/sam_launcher.obj"]; sl.material_override = m_lnch
		sl.position = Vector3(slp[0], slp[1], slp[2]); st.add_child(sl)

		var aa_r := Node3D.new(); aa_r.position = Vector3(6.8, 0.05, 1.2); aa_r.scale = Vector3(1.5, 1.5, 1.5)
		hangar_preview_holder.add_child(aa_r)
		var ah := MeshInstance3D.new(); ah.mesh = mesh_cache["res://assets/models/aa_hull.obj"]; ah.material_override = m_hull; aa_r.add_child(ah)
		var atp: Array = ground_rig.get("aa", {}).get("turret_pivot", [0.0, 2.75, -0.25])
		var agp: Array = ground_rig.get("aa", {}).get("guns_local_pivot", [0.0, 0.79, -1.84])
		var arp: Array = ground_rig.get("aa", {}).get("radar_local_pivot", [0.0, 1.35, 2.81])
		var at := MeshInstance3D.new(); at.mesh = mesh_cache["res://assets/models/aa_turret.obj"]; at.material_override = m_turr
		at.position = Vector3(atp[0], atp[1], atp[2]); aa_r.add_child(at)
		var ag := MeshInstance3D.new(); ag.mesh = mesh_cache["res://assets/models/aa_guns.obj"]; ag.material_override = m_guns
		ag.position = Vector3(agp[0], agp[1], agp[2]); ag.rotation_degrees.x = 20.0; at.add_child(ag)
		var ar := MeshInstance3D.new(); ar.mesh = mesh_cache["res://assets/models/aa_radar.obj"]; ar.material_override = m_radr
		ar.position = Vector3(arp[0], arp[1], arp[2]); at.add_child(ar)
		return

	var sp: Dictionary = AircraftSpecs.find_spec(selected_faction, selected_ac_id)
	var built := builder.build_jet_assembly(sp, hangar_preview_holder, false, false)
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


func start_match() -> void:
	if net_mode == "host":
		_start_online_match_host()
		return
	elif net_mode == "client":
		_show_banner("ОЖИДАЙТЕ ЗАПУСКА БОЯ ОТ ХОСТА...", Color(0.45, 0.85, 1.0), 2.5)
		return
	var ru_sq := _pick_squad("RU", selected_ac_id if selected_faction == "RU" else "")
	var us_sq := _pick_squad("US", selected_ac_id if selected_faction == "US" else "")
	var ru_ids := []; for s in ru_sq: ru_ids.append(String(s["id"]))
	var us_ids := []; for s in us_sq: us_ids.append(String(s["id"]))
	_start_match_internal(ru_ids, us_ids, randi(), false)


func _start_match_internal(ru_ids: Array, us_ids: Array, seed_val: int, is_online: bool) -> void:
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
	cobra_cam_locked = false; cobra_cam_hold_t = 0.0; cobra_cam_blend = 0.0
	hud_text_timer = 0.0; net_sync_timer = 0.0; sub_warn_cd = 0.0

	_rebuild_world()

	var rng := RandomNumberGenerator.new(); rng.seed = seed_val
	var squads := {"RU": ru_ids, "US": us_ids}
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
			j.cockpit_node = built["cockpit"]; j.wingtip_local = built["wingtip_local"]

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
				j.pos = Vector3(home.x, rwy_surf_y - j.gear_ground_y, home.z + 940.0)
				j.prev_pos = j.pos
				j.set_basis_from_euler(0.0, 0.0, 0.0)
				j.speed = 0.0; j.throttle = 0.0; j.vel = Vector3.ZERO
				j.state = "runway"; j.gear_down = true; j.gear_anim = 1.0; j.apu_active = true
				j.net_tgt_pos = j.pos; j.net_tgt_basis = j.rot
				if is_pl: player_jet = j
				if is_rem: remote_player_jet = j
			else:
				var xmin := -11400.0 if fac == "RU" else 6000.0
				var xmax := -6000.0 if fac == "RU" else 11400.0
				var sx := rng.randf_range(xmin, xmax)
				var sz := rng.randf_range(-8200.0, 5600.0)
				for _t in range(20):
					var cx := rng.randf_range(xmin, xmax)
					var cz := rng.randf_range(-8200.0, 5600.0)
					var ok := true
					for other in jets:
						if other.faction == fac and Vector2(cx - other.pos.x, cz - other.pos.z).length() < 2200.0:
							ok = false; break
					if ok: sx = cx; sz = cz; break
				var sy := maxf(WorldBuilder.terrain_height(sx, sz) + 780.0, rng.randf_range(1250.0, 2450.0))
				j.pos = Vector3(sx, sy, sz); j.prev_pos = j.pos
				var yw := atan2(-sx, -sz) + PI + rng.randf_range(-0.5, 0.5)
				j.set_basis_from_euler(0.0, yw, 0.0)
				j.speed = (float(sp["min_spd"]) + float(sp["max_spd"])) * 0.62
				j.vel = j.forward() * j.speed
				j.state = "flying"; j.gear_down = false; j.gear_anim = 0.0
				j.net_tgt_pos = j.pos; j.net_tgt_basis = j.rot

			builder.sync_jet_visuals(j, 0.016, false)
			jets.append(j)

	_assign_ai_targets()

	# Setup SAM operator station (always assignable via switch_role key too!)
	sam_active = (game_role == "sam" and not is_online)
	player_sam = null
	sam_ammo = {"long": 8, "short": 12}
	sam_reload_t = 0.0; sam_fire_cd = 0.0; sam_gun_cd = 0.0
	sam_wpn = 0; sam_zoom = false; sam_radar_on = true; sam_pitch = 0.24
	sam_yaw = -PI * 0.5 if selected_faction == "RU" else PI * 0.5
	for gt in ground_targets:
		if gt["alive"] and String(gt["kind"]) == "SAM" and String(gt["faction"]) == selected_faction:
			player_sam = gt
			gt["is_player_sam"] = true
			gt["hp"] = 340.0; gt["max_hp"] = 340.0
			gt["name"] = "Ваш ЗРК С-400 / Бук-М2" if selected_faction == "RU" else "Ваш ЗРК Patriot PAC-3"
			break

	if sam_active and player_sam != null:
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

	hangar_root.visible = false
	running = true
	paused = false
	menu_panel.visible = false
	gameover_panel.visible = false
	hud_overlay.visible = true
	hud_root.visible = true
	_play_sfx_bus("apu", -8.0, SettingsManager.BUS_ENGINE, 0.0)

	var tk_up := settings.get_primary_key_name("throttle_up")
	var tk_ab := settings.get_primary_key_name("afterburner")
	var tk_cb := settings.get_primary_key_name("cobra")
	if sam_active:
		_show_banner("🛡 ДЕЖУРСТВО ПВО · [WASD/Мышь]: наведение | [Space/ЛКМ]: огонь | [1–3]: оружие | [%s]: в самолёт!" % settings.get_primary_key_name("switch_role"), Color(0.32, 0.96, 0.58), 5.5)
	elif is_online:
		_show_banner("ОНЛАЙН 7 НА 7 · [%s] / [%s]: ТЯГА И ФОРСАЖ ДЛЯ ВЗЛЁТА!" % [tk_up, tk_ab], Color(0.38, 0.92, 1.0), 5.0)
	else:
		_show_banner("БОЙ 7 НА 7 · НА ВПП — УДЕРЖИВАЙТЕ [%s] ИЛИ НАЖМИТЕ [%s] ДЛЯ ВЗЛЁТА! · [%s]: КОБРА" % [tk_up, tk_ab, tk_cb], Color(0.34, 0.96, 0.56), 6.0)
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
	_stop_loop_audio()
	_refresh_menu_cards()
	_rebuild_hangar_preview()


# ---------- Fixed 60 Hz Physics Step (100% Frame-Rate Independent!) ----------
func _physics_process(delta: float) -> void:
	var dt := minf(0.04, delta)
	if not running or paused:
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

	# Active Anti-Aircraft Guns («Зенитки» ZSU-23-4) & BUK-M2 SAM Batteries (with true Terrain LOS!)
	_step_ground_defenses(dt)

	# Step all 14 jets (player 6-DOF + Cobra, bots, dying spins, remote human)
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

		# Engine/airframe damage dark smoke & fuel-leak vapor trail
		if j.state == "flying":
			var dmg_smoke: bool = j.sub_engine < 0.72 or j.hp < j.max_hp * 0.58
			if dmg_smoke or j.fuel_leak > 0.01:
				j.smoke_cd -= dt
				if j.smoke_cd <= 0.0:
					j.smoke_cd = 0.062 if j.sub_engine < 0.45 else 0.088
					var emit_p: Vector3 = j.pos - j.forward() * 14.5
					if dmg_smoke:
						vfx.spawn_smoke(emit_p, 1, lerpf(1.2, 2.1, 1.0 - j.sub_engine), 2.1, Vector3(0, 6.0, 0), 2.2)
					elif j.fuel_leak > 0.01:
						vfx.spawn_smoke(emit_p, 0, 0.72, 1.15, Vector3.ZERO, 1.5)

			# Crisp wingtip vortices during high-G turns / high AoA (exact calibrated wingtip position!)
			if (absf(j.g_load) > 2.6 or absf(j.aoa_rad) > 0.22) and (j.is_player or j.pos.distance_squared_to(cam.position) < 2800.0 * 2800.0):
				j.vortex_cd -= dt
				if j.vortex_cd <= 0.0:
					j.vortex_cd = 0.036
					var wt: Vector3 = j.wingtip_local
					var lp: Vector3 = j.pos + j.rot * Vector3(-wt.x, wt.y, wt.z)
					var rp: Vector3 = j.pos + j.rot * Vector3( wt.x, wt.y, wt.z)
					var vsc := clampf(0.32 + (absf(j.g_load) - 2.2) * 0.06, 0.30, 0.68)
					vfx.spawn_smoke(lp, 2, vsc, 0.72, Vector3.ZERO, 1.15)
					vfx.spawn_smoke(rp, 2, vsc, 0.72, Vector3.ZERO, 1.15)

	# Swept segment collision for ALL cannon & AA tracer bullets (zero tunneling, zero phantom hits!)
	_step_bullets(dt)
	# 3-stage boost/sustainer/burnout Proportional Navigation missiles
	_step_missiles(dt)
	# Guided KAB & ballistic FAB bombs
	_step_bombs(dt)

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
		ui_builder.step_brand_splash(dt)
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

	if not running or paused:
		_stop_loop_audio()
		if hangar_root != null:
			hangar_root.visible = true
			hangar_cam_angle += dt * 0.22
			var h_ctr := hangar_root.position + Vector3(0.0, 4.0, 0.0)
			var orbit_r := 32.5
			cam.fov = lerpf(cam.fov, 45.0, 1.0 - exp(-4.5 * dt))
			cam.position = h_ctr + Vector3(cos(hangar_cam_angle) * orbit_r, 8.2, sin(hangar_cam_angle) * orbit_r)
			var look_shift := (cam.position - h_ctr).cross(Vector3.UP).normalized() * 5.8
			VfxPool.safe_look_at(cam, h_ctr + look_shift)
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

	# Sync animated jet meshes (control surfaces, TVC nozzles, iris petals, gear, airbrake, pylons)
	var is_cp := (not sam_active and cam_mode == 1)
	for j in jets:
		if j.state != "dead":
			builder.sync_jet_visuals(j, dt, is_cp and j.is_player)

	# Step pooled combat VFX
	vfx.step_visual_fx(dt, cam.position)

	# Update camera, ILS/CCIP markers & continuous audio
	if sam_active:
		if ils_gates_node: ils_gates_node.visible = false
		if ccip_marker_node: ccip_marker_node.visible = false
		_stop_loop_audio()
		_update_sam_camera(dt)
	elif player_jet != null and player_jet.state != "dead":
		_update_pilot_camera_and_audio(player_jet, dt)

	hud_text_timer += dt
	if hud_text_timer >= 0.055:
		hud_text_timer = 0.0
		_update_hud_panels()
	hud_overlay.queue_redraw()


func _handle_player_flight_event(j: AircraftSpecs.Jet, evt: Dictionary) -> void:
	match String(evt["event"]):
		"takeoff":
			_show_banner("ОТРЫВ ОТ ВПП! УБОРКА ШАССИ НА H > 32м · [%s]: КОБРА" % settings.get_primary_key_name("cobra"), Color(0.32, 0.90, 1.0), 2.8)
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

	for e in jets:
		if e.faction == j.faction or e.state != "flying": continue
		var d := j.pos.distance_to(e.pos)
		var max_r := 9500.0 if seeker_ir else 19000.0 * float(j.spec["rmul"]) * rdr_mul * maxf(0.55, AircraftSpecs.effective_rcs(e))
		if d > max_r or d < 160.0: continue
		if not WorldBuilder.has_terrain_los(j.pos, e.pos, 12, 5.0): continue
		var ang := acos(clampf(fwd.dot((e.pos - j.pos).normalized()), -1.0, 1.0))
		var fov := 0.72 if (seeker_ir or j.cobra_phase != 0) else 0.58
		if ang < fov:
			var bonus := -4500.0 if (manual_target_uid != "" and e.uid == manual_target_uid) else 0.0
			var sc := ang * 14000.0 + d * 0.38 + bonus
			if sc < best_sc:
				best_sc = sc; best_e = e

	if best_e != null:
		if locked_target != best_e:
			locked_target = best_e; lock_progress = 0.22
		else:
			var diff_s := settings.get_diff_params()
			var lock_spd := (2.3 if seeker_ir else 1.85) * float(diff_s["lock_speed"])
			lock_progress = minf(1.0, lock_progress + dt * lock_spd)
	else:
		locked_target = null; lock_progress = 0.0

	# Ground TGP lock for guided KAB / JDAM
	var best_gt = null; var best_gsc := 1e9
	if j.selected_wpn == 3 or settings.is_action_held("fire_agm"):
		for gt in ground_targets:
			if not gt["alive"] or String(gt["faction"]) == j.faction: continue
			var gpos: Vector3 = gt["pos"]
			var d := j.pos.distance_to(gpos)
			if d > 13000.0 or d < 160.0: continue
			var ang := acos(clampf(fwd.dot((gpos - j.pos).normalized()), -1.0, 1.0))
			if ang < 0.70:
				var sc := ang * 12000.0 + d * 0.35
				if sc < best_gsc: best_gsc = sc; best_gt = gt
	if best_gt != null:
		if locked_ground_target != best_gt:
			locked_ground_target = best_gt; ground_lock_prog = 0.25
		else:
			ground_lock_prog = minf(1.0, ground_lock_prog + dt * 2.2)
	else:
		locked_ground_target = null; ground_lock_prog = 0.0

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
	j.cd[0] = 0.072
	var fwd := j.forward()
	var b_spd := j.speed + 1550.0
	# Mild subtle precision gun-tracking aid ONLY in narrow 4.5-deg cone for player keyboard playability
	if j.is_player:
		var best_dir := Vector3.ZERO
		var best_ang := 0.095
		for e in jets:
			if e.faction == j.faction or e.state != "flying": continue
			var d := j.pos.distance_to(e.pos)
			if d > 80.0 and d < 2600.0:
				var lead: Vector3 = e.pos + e.vel * (d / b_spd)
				var dr := (lead - j.pos).normalized()
				var ang := acos(clampf(fwd.dot(dr), -1.0, 1.0))
				if ang < best_ang:
					best_ang = ang; best_dir = dr
		if best_dir.length_squared() > 0.5:
			fwd = fwd.lerp(best_dir, 0.72).normalized()

	var spread := Vector3(randf_range(-0.004, 0.004), randf_range(-0.004, 0.004), randf_range(-0.004, 0.004))
	var dir := (fwd + spread).normalized()
	var p := j.pos + fwd * 22.0 + j.right_vec() * randf_range(-0.8, 0.8)
	vfx.spawn_bullet(p, dir * b_spd, j.faction, float(j.spec["dmg"]), 2.1, j, false)
	if net_mode == "host" and net_friend_id != 0 and not j.is_remote_human:
		_rpc_host_fx.rpc_id(net_friend_id, "CANNON", j.uid, "", p, dir, b_spd)
	if j.is_player or j.pos.distance_squared_to(cam.position) < 2600.0 * 2600.0:
		_play_sfx_bus("cannon", -11.0 if j.is_player else -17.0, SettingsManager.BUS_WEAPONS, 0.06)


func _fire_missile(j: AircraftSpecs.Jet, tgt, seeker: String) -> bool:
	var is_ir := (seeker == "IR")
	var slot := 1 if is_ir else 2
	var key := "ir" if is_ir else "arh"
	if float(j.cd[slot]) > 0.0 or int(j.ammo[key]) <= 0:
		return false

	var ospec: Dictionary = AircraftSpecs.ORDNANCE_SPECS[key]
	j.cd[slot] = float(ospec["cooldown"])
	var rel := _consume_station(j, key)
	var p: Vector3 = rel["pos"] + j.forward() * 2.5
	var used_side: int = int(rel["side"])
	var fwd := j.forward()

	var m := MeshInstance3D.new()
	m.mesh = mesh_cache["res://assets/models/msl_ir.obj" if is_ir else "res://assets/models/msl_arh.obj"]
	m.material_override = builder.msl_ir_mat if is_ir else builder.msl_arh_mat
	m.scale = Vector3(1.85, 1.85, 1.85)
	m.position = p
	world_root.add_child(m)
	VfxPool.safe_look_at(m, p + fwd)

	var flame := MeshInstance3D.new()
	flame.mesh = msl_flame_mesh; flame.material_override = msl_flame_mat
	flame.position = Vector3(0.0, 0.0, 2.2)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(flame)

	# Long-range interceptor missile boost (MiG-31 R-37M, F-14D AIM-54C, SR-72 AIM-260)
	var lr_mul := 1.24 if (not is_ir and bool(j.spec.get("long_range_msl", false))) else 1.0
	var spd_diff_mul := float(settings.get_diff_params().get("msl_spd_mul", 0.90)) if (tgt != null and tgt.is_player and not j.is_player) else 1.0
	var init_spd := maxf(j.speed + float(ospec["launch_bonus"]) * spd_diff_mul, float(ospec["min_launch_spd"]) * spd_diff_mul)

	missiles.append({
		"owner": j, "faction": j.faction, "seeker": seeker, "node": m, "flame": flame, "is_sam": false,
		"pos": p, "prev_pos": p, "dir": fwd,
		"speed": init_spd,
		"max_spd": float(ospec["max_spd"]) * lr_mul * spd_diff_mul,
		"min_spd": float(ospec["min_spd"]),
		"boost": float(ospec["boost_time"]) * lr_mul,
		"sust": float(ospec["sust_time"]) * lr_mul,
		"boost_acc": float(ospec["boost_acc"]) * spd_diff_mul,
		"sust_acc": float(ospec["sust_acc"]),
		"drag_k": float(ospec["drag_k"]) / lr_mul,
		"turn_rate": float(ospec["turn_rate"]),
		"max_g": float(ospec["max_g"]),
		"prox_r": float(ospec["prox_radius"]),
		"target": tgt, "dmg": float(ospec["dmg"]),
		"life": float(ospec["life"]) * lr_mul, "age": 0.0,
		"smoke_cd": 0.0, "los_cd": 0.25,
		"spoofed": false, "notch": 0.0, "clutter": 0.0
	})
	# Crisp ignition smoke puff at pylon (no annoying camera jerk on launch!)
	vfx.spawn_smoke(p - fwd * 3.5, 0, 1.5, 1.35, -fwd * 25.0, 2.0)
	if net_mode == "host" and net_friend_id != 0 and not j.is_remote_human:
		var t_uid: String = (tgt as AircraftSpecs.Jet).uid if (tgt is AircraftSpecs.Jet) else ""
		_rpc_host_fx.rpc_id(net_friend_id, seeker, j.uid, t_uid, p, fwd, init_spd)
	if j.is_player:
		var side_str := "ЛЕВОГО" if used_side < 0 else "ПРАВОГО"
		if absf(j.cg_offset_norm) > 0.14 and not bool(j.spec.get("internal_bay", false)):
			var heavy_str := "ПРАВОЕ" if j.cg_offset_norm > 0.0 else "ЛЕВОЕ"
			_show_banner("ПУСК С %s ПИЛОНА · АСИММЕТРИЯ: ТЯЖЁЛОЕ %s КРЫЛО (%d%%)" % [side_str, heavy_str, int(absf(j.cg_offset_norm) * 100.0)], Color(1.0, 0.80, 0.30), 2.4)
		_play_sfx_bus("missile", -5.5, SettingsManager.BUS_WEAPONS, 0.05)
	elif j.pos.distance_squared_to(cam.position) < 4200.0 * 4200.0:
		_play_sfx_bus("missile", -12.0, SettingsManager.BUS_WEAPONS, 0.05)
	return true


func _launch_sam_missile(origin: Vector3, fac: String, tgt: AircraftSpecs.Jet, is_long: bool = false, is_player_shot: bool = false) -> void:
	var dir := ((tgt.pos - origin).normalized() + Vector3(0.0, 0.18, 0.0)).normalized() if tgt != null else Vector3(0, 0.4, -1).normalized()
	var m := MeshInstance3D.new()
	m.mesh = mesh_cache["res://assets/models/msl_arh.obj" if is_long else "res://assets/models/msl_ir.obj"]
	m.material_override = builder.msl_sam_mat
	m.scale = Vector3(2.35, 2.35, 2.35) if is_long else Vector3(2.05, 2.05, 2.05)
	m.position = origin
	world_root.add_child(m)
	VfxPool.safe_look_at(m, origin + dir)

	var flame := MeshInstance3D.new()
	flame.mesh = msl_flame_mesh; flame.material_override = msl_flame_mat
	flame.position = Vector3(0.0, 0.0, 2.2)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(flame)

	var sam_spd_m := float(settings.get_diff_params().get("msl_spd_mul", 0.90)) if (tgt != null and tgt.is_player and not is_player_shot) else 1.0
	missiles.append({
		"owner": null, "faction": fac, "seeker": "ARH", "node": m, "flame": flame, "is_sam": true,
		"pos": origin, "prev_pos": origin, "dir": dir,
		"speed": (640.0 if is_player_shot else 520.0) * sam_spd_m,
		"max_spd": (1160.0 if is_long else 940.0) * sam_spd_m,
		"min_spd": 290.0,
		"boost": 4.0 if is_long else 2.8,
		"sust": 4.2 if is_long else 2.4,
		"boost_acc": 160.0 if is_player_shot else 125.0,
		"sust_acc": 32.0,
		"drag_k": 0.00011 if is_long else 0.00014,
		"turn_rate": 3.4 if is_long else (4.8 if is_player_shot else 2.8),
		"max_g": 26.0 if is_player_shot else 19.0,
		"prox_r": 32.0,
		"target": tgt, "dmg": 135.0 if is_long else (105.0 if is_player_shot else 76.0),
		"life": 24.0 if is_long else 16.0, "age": 0.0,
		"smoke_cd": 0.0, "los_cd": 0.25,
		"spoofed": false, "notch": 0.0, "clutter": 0.0
	})
	vfx.spawn_smoke(origin, 0, 2.8, 2.4, Vector3(0, 10.0, 0), 2.5)
	if net_mode == "host" and net_friend_id != 0:
		var st_uid: String = (tgt as AircraftSpecs.Jet).uid if (tgt is AircraftSpecs.Jet) else ""
		_rpc_host_fx.rpc_id(net_friend_id, "SAM", fac, st_uid, origin, dir, 1.0 if is_long else 0.0)
	if origin.distance_squared_to(cam.position) < 6000.0 * 6000.0:
		_play_sfx_bus("missile", -4.0 if is_player_shot else -10.0, SettingsManager.BUS_ENV, 0.05)


func _drop_bomb(j: AircraftSpecs.Jet, kind: String, gt_target = null) -> bool:
	var is_kab := (kind == "KAB")
	var slot := 3 if is_kab else 4
	var key := "kab" if is_kab else "fab"
	if float(j.cd[slot]) > 0.0 or int(j.ammo[key]) <= 0:
		return false
	var ospec: Dictionary = AircraftSpecs.ORDNANCE_SPECS[key]
	j.cd[slot] = float(ospec["cooldown"])
	var rel := _consume_station(j, key)
	var p: Vector3 = rel["pos"] - j.up_vec() * 0.9

	var m := MeshInstance3D.new()
	m.mesh = mesh_cache["res://assets/models/bomb_kab.obj" if is_kab else "res://assets/models/bomb_fab.obj"]
	m.material_override = builder.bomb_kab_mat if is_kab else builder.bomb_fab_mat
	m.scale = Vector3(2.1, 2.1, 2.1)
	m.position = p
	world_root.add_child(m)

	var init_vel := j.vel - j.up_vec() * 12.0
	VfxPool.safe_look_at(m, p + (init_vel.normalized() if init_vel.length_squared() > 1.0 else j.forward()))
	var lock_pt: Vector3 = gt_target["pos"] if (is_kab and gt_target != null) else ccip_impact_pos
	bombs.append({
		"owner": j, "faction": j.faction, "kind": kind, "node": m,
		"pos": p, "vel": init_vel, "age": 0.0, "life": 28.0,
		"target_gt": gt_target if is_kab else null,
		"target_pos": lock_pt,
		"guided": is_kab and (gt_target != null or ccip_valid),
		"smoke_cd": 0.0
	})
	if j.is_player:
		_play_sfx_bus("gear", -8.0, SettingsManager.BUS_WEAPONS, 0.06)
	return true


func _compute_ccip(j: AircraftSpecs.Jet) -> Vector3:
	var p := j.pos - j.up_vec() * 2.5
	var v := j.vel - j.up_vec() * 12.0
	var step_dt := 0.08
	ccip_valid = false
	for _s in range(180):
		v.y -= AircraftSpecs.BOMB_GRAVITY * step_dt
		var nxt := p + v * step_dt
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
	if bool(j.spec.get("no_flares", false)) or int(j.ammo["flares"]) <= 0:
		if j.is_player and bool(j.spec.get("no_flares", false)):
			_show_banner("НА SR-72 НЕТ ЛТЦ — УХОДИТЕ НА ГИПЕРЗВУКЕ ИЛИ СТЕЛСЕ!", Color(0.68, 0.58, 1.0), 2.2)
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
					if j.cobra_phase != 0: p_spoof += 0.14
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
		if kind != "AAA" and kind != "SAM":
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

			# Ballistic lead prediction with realistic angular lag (high-G jinking & Cobra defeat aim!)
			var proj_spd := 1280.0
			var tof := d_t / proj_spd
			var lag_rate := 1.4 if tgt.cobra_phase != 0 else 3.8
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
				var scatter := (88.0 if (absf(tgt.g_load) > 3.2 or tgt.cobra_phase != 0) else 52.0) * aa_spread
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
			# BUK-M2 / Patriot SAM Battery — tracks with turret rotation + true Terrain LOS + <200m blind!
			gt["sam_cd"] = float(gt["sam_cd"]) - dt
			var tgt_j: AircraftSpecs.Jet = null
			var best_d := 6800.0
			for j in jets:
				if j.faction != gfac and j.state == "flying":
					if _is_low_masked(j): continue
					var det_r := 6600.0 * pow(AircraftSpecs.effective_rcs(j), 1.9)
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
					tnode.rotation.y = float(gt["yaw"])
				if float(gt["sam_cd"]) <= 0.0 and absf(dy) < 0.35:
					var dp_s := settings.get_diff_params()
					var max_inc := int(dp_s.get("max_inc_msl", 2))
					var allow_fire := true
					if tgt_j.is_player:
						if match_time < 10.0 or _count_incoming_missiles(tgt_j) >= max_inc:
							allow_fire = false
					if allow_fire:
						var sam_cd_m := float(dp_s["sam_cd"]) if tgt_j.is_player else 1.0
						gt["sam_cd"] = randf_range(14.5, 20.5) * sam_cd_m
						_launch_sam_missile(gpos + Vector3(0, 12.0, 0), gfac, tgt_j, false, false)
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
					if VfxPool.seg_point_dist_sq(prev, nxt, gt["pos"]) <= GND_HIT_R_SQ:
						_damage_ground_target(gt, float(b["dmg"]) * 1.45, bfac)
						vfx.spawn_debris(gt["pos"], Vector3(0, 35, 0), 3, true)
						hit = true; break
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

		# Countermeasures, Ground Clutter, Terrain LOS, Doppler Notch & Cobra Notch!
		if not bool(m["spoofed"]) and tgt is AircraftSpecs.Jet and tgt.state == "flying":
			var jt: AircraftSpecs.Jet = tgt
			var tgt_rcs := AircraftSpecs.effective_rcs(jt)
			if String(m["seeker"]) == "IR":
				for fl in vfx.flare_pool:
					if fl["active"] and not bool(fl["is_chaff"]) and fl["owner"] == jt and mpos.distance_squared_to(fl["pos"]) < 360.0 * 360.0:
						m["spoofed"] = true; m["target"] = fl; tgt = fl; break
			else:
				# Terrain ridge masking breaks ARH/SAM lock!
				m["los_cd"] = float(m["los_cd"]) - dt
				if float(m["los_cd"]) <= 0.0:
					m["los_cd"] = 0.25
					if not WorldBuilder.has_terrain_los(mpos, jt.pos, 10, 4.0):
						m["spoofed"] = true; m["target"] = null; tgt = null
				if not bool(m["spoofed"]):
					var agl := jt.pos.y - maxf(0.0, WorldBuilder.terrain_height(jt.pos.x, jt.pos.z))
					var is_sam := bool(m.get("is_sam", false))
					if (is_sam and agl < 200.0) or (agl < 215.0 and mpos.distance_to(jt.pos) < 6200.0):
						m["clutter"] = float(m["clutter"]) + dt
						var cl_lim := 0.24 if (is_sam or tgt_rcs < 0.72) else 0.52
						if float(m["clutter"]) >= cl_lim:
							m["spoofed"] = true; m["target"] = null; tgt = null
				if not bool(m["spoofed"]):
					var inc_dir := (jt.pos - mpos).normalized()
					var vel_dir := jt.vel.normalized() if jt.speed > 20.0 else jt.forward()
					var beaming := absf(vel_dir.dot(inc_dir)) < 0.44
					var in_cobra := (jt.cobra_phase == 1 or jt.cobra_phase == 2)
					var chaff_on := jt.chaff_active > 0.0
					var notch_g := 1.6 if (tgt_rcs < 0.72 or chaff_on) else 2.8
					if (in_cobra or (beaming and (absf(jt.g_load) > notch_g or chaff_on))) and mpos.distance_to(jt.pos) < 6800.0:
						var rate_m := 1.85 if in_cobra else (1.55 if chaff_on else 1.0)
						m["notch"] = float(m["notch"]) + dt * rate_m
						var n_lim := 0.26 if tgt_rcs < 0.72 else 0.58
						if float(m["notch"]) >= n_lim:
							m["spoofed"] = true; m["target"] = null; tgt = null

		# Proportional Navigation (PN) guidance capped by seeker gimbal & real lateral G!
		var old_dir: Vector3 = m["dir"]
		var spd := float(m["speed"])
		if tgt != null and float(m["age"]) > 0.14:
			var tpos: Vector3 = tgt.pos if tgt is AircraftSpecs.Jet else tgt["pos"]
			var tvel: Vector3 = tgt.vel if tgt is AircraftSpecs.Jet else tgt["vel"]
			var r_vec := tpos - mpos
			var dist := maxf(1.0, r_vec.length())
			var los_dir := r_vec / dist
			# Seeker gimbal limit (~72 deg)
			if old_dir.dot(los_dir) < 0.30 and not bool(m["spoofed"]):
				m["target"] = null; tgt = null
			else:
				var mvel := old_dir * spd
				var rel_v := tvel - mvel
				var omega := r_vec.cross(rel_v) / maxf(100.0, dist * dist)
				var v_close := maxf(80.0, -rel_v.dot(los_dir))
				var pn_acc := omega.cross(los_dir) * (3.6 * v_close)
				# Stealth penalty softens ARH lock precision slightly
				var max_g := float(m["max_g"])
				if tgt is AircraftSpecs.Jet and tgt.is_player:
					max_g *= float(settings.get_diff_params()["msl_g"])
				if tgt is AircraftSpecs.Jet and String(m["seeker"]) == "ARH" and AircraftSpecs.effective_rcs(tgt) < 0.70:
					max_g *= 0.72
				# Energy-based control authority: slow post-burnout missiles turn much wider!
				var q_turn := clampf(spd / 520.0, 0.32, 1.15)
				var max_turn_rad := minf(float(m["turn_rate"]) * q_turn, (max_g * 22.0) / maxf(150.0, spd))
				var des_dir := (mvel + pn_acc * dt).normalized() if pn_acc.length_squared() > 1.0 else los_dir
				var ang := acos(clampf(old_dir.dot(des_dir), -1.0, 1.0))
				if ang > 0.0001:
					var frac := minf(1.0, (max_turn_rad * dt) / ang)
					m["dir"] = old_dir.slerp(des_dir, frac).normalized()

		# 3-Stage Propulsion: BOOST -> SUSTAINER -> BURNOUT COAST!
		var cur_dir: Vector3 = m["dir"]
		var turn_ang := acos(clampf(old_dir.dot(cur_dir), -1.0, 1.0))
		var induced_bleed := (turn_ang / maxf(0.001, dt)) * spd * 0.095 * dt
		var aero_drag := float(m["drag_k"]) * spd * spd * dt
		var flame: Node3D = m["flame"]
		var stage := 0 # 0=coast, 1=sustainer, 2=boost
		if float(m["boost"]) > 0.0:
			stage = 2
			m["boost"] = maxf(0.0, float(m["boost"]) - dt)
			spd = minf(float(m["max_spd"]), spd + float(m["boost_acc"]) * dt - aero_drag * 0.35 - induced_bleed * 0.45)
			if flame and is_instance_valid(flame):
				flame.visible = true; flame.scale = Vector3(1.15, 1.15, randf_range(1.25, 1.55))
		elif float(m["sust"]) > 0.0:
			stage = 1
			m["sust"] = maxf(0.0, float(m["sust"]) - dt)
			spd = clampf(spd + float(m["sust_acc"]) * dt - aero_drag * 0.65 - induced_bleed * 0.75, float(m["min_spd"]), float(m["max_spd"]))
			if flame and is_instance_valid(flame):
				flame.visible = true; flame.scale = Vector3(0.68, 0.68, randf_range(0.70, 0.92))
		else:
			spd = maxf(float(m["min_spd"]), spd - aero_drag - induced_bleed)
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

		# Motor smoke trail (thick in boost, light in sustainer, off on burnout!)
		m["smoke_cd"] = float(m["smoke_cd"]) - dt
		if stage > 0 and float(m["smoke_cd"]) <= 0.0:
			m["smoke_cd"] = 0.036 if stage == 2 else 0.075
			vfx.spawn_smoke(nxt - cur_dir * 6.0, 0 if stage == 2 else 2, 1.05 if stage == 2 else 0.58, 1.65 if stage == 2 else 0.85, Vector3.ZERO, 2.0)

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

		var hit_gnd := nxt.y <= maxf(0.0, WorldBuilder.terrain_height(nxt.x, nxt.z))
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

		if is_kab and bool(bm["guided"]) and float(bm["age"]) > 0.50:
			var tpos: Vector3 = bm["target_pos"]
			if bm["target_gt"] != null and bool(bm["target_gt"]["alive"]):
				tpos = bm["target_gt"]["pos"]
			var to_t := (tpos - bpos).normalized()
			var bspd := clampf(bvel.length() + 45.0 * dt, 260.0, 490.0)
			var new_dir := bvel.normalized().slerp(to_t, 1.0 - exp(-3.8 * dt)).normalized()
			bvel = new_dir * bspd
			bm["smoke_cd"] = float(bm["smoke_cd"]) - dt
			if float(bm["smoke_cd"]) <= 0.0:
				bm["smoke_cd"] = 0.075
				vfx.spawn_smoke(bpos - new_dir * 4.5, 2, 0.52, 0.9, Vector3.ZERO, 1.5)
		else:
			bvel.y -= AircraftSpecs.BOMB_GRAVITY * dt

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
		if hit_gt or bpos.y <= gy + 2.0 or float(bm["life"]) <= 0.0:
			var ow = bm["owner"]
			var is_bmb := (ow is AircraftSpecs.Jet) and bool(ow.spec.get("is_bomber", false))
			var blast_r := (360.0 if is_kab else 290.0) if is_bmb else (245.0 if is_kab else 195.0)
			var blast_dmg := (440.0 if is_kab else 310.0) if is_bmb else (260.0 if is_kab else 180.0)
			var bfac := String(bm["faction"])
			_spawn_expl_with_sfx(bpos, (4.0 if is_kab else 3.2) if is_bmb else (2.8 if is_kab else 2.3), true, true, false)
			vfx.spawn_debris(bpos + Vector3(0, 8, 0), Vector3(0, 72, 0), 5, false)
			for gt in ground_targets:
				if gt["alive"] and String(gt["faction"]) != bfac:
					var dg := bpos.distance_to(gt["pos"])
					if dg < blast_r:
						var fo := clampf(1.0 - (dg / blast_r) * 0.55, 0.45, 1.0)
						_damage_ground_target(gt, blast_dmg * fo, bfac)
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
	if d < 7500.0:
		_play_sfx_bus("explosion", lerpf(-20.0, -4.5, clampf(1.0 - d / 7500.0, 0.0, 1.0)), SettingsManager.BUS_ENV, 0.14)


func _count_incoming_missiles(tgt: AircraftSpecs.Jet) -> int:
	var n := 0
	for m in missiles:
		if _missile_targets_jet(m, tgt):
			n += 1
	return n


# ---------- Subsystem & Ground Damage ----------
func _damage_ground_target(gt: Dictionary, dmg: float, attacker_fac: String) -> void:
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
		var ex_sc := 3.8 if gkind == "DEPOT" else 2.7
		_spawn_expl_with_sfx(gpos, ex_sc, true, true, true)
		vfx.spawn_debris(gpos + Vector3(0, 8, 0), Vector3(0, 75, 0), 8, false)
		if gt["node"] != null and is_instance_valid(gt["node"]):
			(gt["node"] as Node3D).visible = false
		ground_kills[attacker_fac] = int(ground_kills[attacker_fac]) + 1

		if gkind == "RADAR":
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

	# Localized subsystem degradation!
	var frac := clampf(dmg / maxf(1.0, v.max_hp), 0.04, 0.85)
	var local_hit := v.rot.inverse() * (hit_pos - v.pos) if hit_pos != Vector3.ZERO else Vector3(randf_range(-5, 5), 0.0, randf_range(-4, 6))
	var warn_msg := ""
	if local_hit.x < -1.8:
		v.sub_wing_l = maxf(0.15, v.sub_wing_l - frac * 1.15)
		warn_msg = "⚠ ПОВРЕЖДЕНО ЛЕВОЕ КРЫЛО · ПОТЕРЯ ПОДЪЁМНОЙ СИЛЫ И КРЕН!"
	elif local_hit.x > 1.8:
		v.sub_wing_r = maxf(0.15, v.sub_wing_r - frac * 1.15)
		warn_msg = "⚠ ПОВРЕЖДЕНО ПРАВОЕ КРЫЛО · ПОТЕРЯ ПОДЪЁМНОЙ СИЛЫ И КРЕН!"
	elif local_hit.z > 1.8:
		v.sub_engine = maxf(0.18, v.sub_engine - frac * 1.25)
		v.sub_controls = maxf(0.22, v.sub_controls - frac * 0.55)
		warn_msg = "⚠ ПОВРЕЖДЁН ДВИГАТЕЛЬ (%d%%) · ПАДЕНИЕ ТЯГИ!" % int(v.sub_engine * 100.0)
	else:
		v.sub_controls = maxf(0.20, v.sub_controls - frac * 0.95)
		v.sub_engine = maxf(0.25, v.sub_engine - frac * 0.50)
		if dmg >= 16.0 and randf() < 0.42:
			v.fuel_leak = minf(1.35, v.fuel_leak + 0.48)
			warn_msg = "⚠ ПРОБИТ ТОПЛИВНЫЙ БАК И ГИДРАВЛИКА! ВОЗВРАЩАЙТЕСЬ НА ВПП!"
		else:
			warn_msg = "⚠ ПОВРЕЖДЕНА ГИДРАВЛИКА (%d%%) · ТУГОЕ УПРАВЛЕНИЕ!" % int(v.sub_controls * 100.0)

	v.update_damage_shader()
	if v.is_player and v.hp > 0.0:
		shake_mag = maxf(shake_mag, clampf(dmg / 90.0, 0.14, 0.45))
		if sub_warn_cd <= 0.0 and warn_msg != "":
			sub_warn_cd = 2.4
			_show_banner(warn_msg, Color(1.0, 0.36, 0.22), 2.8)

	if v.hp <= 0.0:
		v.hp = 0.0; v.state = "dying"; v.cobra_phase = 0
		v.dying_timer = 5.2
		v.spin_rate = randf_range(2.5, 4.4) * (1.0 if randf() < 0.5 else -1.0)
		_spawn_expl_with_sfx(v.pos, 2.0, true, false, false)
		vfx.spawn_debris(v.pos, v.vel, 6, false)

		var efac := "US" if v.faction == "RU" else "RU"
		score[efac] = int(score[efac]) + 1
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
		if not match_over and (ru_a == 0 or us_a == 0):
			match_over = true
			var win_fac := "RU" if us_a == 0 else "US"
			var won := (win_fac == selected_faction)
			lbl_go_title.text = "ПОБЕДА ЭСКАДРИЛЬИ!" if won else "ПОРАЖЕНИЕ"
			lbl_go_sub.text = "Воздух: РФ %d : %d USAF  |  Наземка/ПВО: РФ %d : %d USAF" % [
				int(score["RU"]), int(score["US"]), int(ground_kills["RU"]), int(ground_kills["US"])
			]
			gameover_panel.visible = true
			if net_mode == "host" and net_friend_id != 0:
				_rpc_host_match_over.rpc_id(net_friend_id, win_fac, lbl_go_sub.text, false)


func _step_dying_jet(j: AircraftSpecs.Jet, dt: float) -> void:
	j.dying_timer -= dt
	j.pitch = lerpf(j.pitch, -1.08, 1.0 - exp(-1.6 * dt))
	j.bank += j.spin_rate * dt
	j.yaw += j.spin_rate * 0.35 * dt
	j.set_basis_from_euler(j.pitch, j.yaw, j.bank)
	j.vel = j.forward() * (j.speed * 0.84) + Vector3(0.0, -48.0, 0.0)
	j.pos += j.vel * dt
	j.smoke_cd -= dt
	if j.smoke_cd <= 0.0:
		j.smoke_cd = 0.05
		vfx.spawn_smoke(j.pos, 1, 2.3, 2.4, Vector3(0, 8, 0), 2.2)
	var gy := maxf(0.0, WorldBuilder.terrain_height(j.pos.x, j.pos.z))
	if j.pos.y <= gy + 10.0 or j.dying_timer <= 0.0:
		_spawn_expl_with_sfx(j.pos, 3.0, true, j.pos.y <= gy + 18.0, j.pos.y <= gy + 18.0)
		j.state = "dead"; j.root.visible = false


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
					# Target performing Pugachev's Cobra spoils enemy bot lead estimation & causes overshoot!
					var lead_vel := tgt.vel * (1.75 if tgt.cobra_phase != 0 else 1.0)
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
					elif d < 2100.0 and ang < 0.18 and tgt.cobra_phase == 0:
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
			_show_banner("⚡ ХЛОПОК ЗВУКОВОГО БАРЬЕРА · MACH %.2f!" % mach, Color(0.45, 0.92, 1.0), 2.4)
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

	var base_fov := 62.0 if p.airbrake else lerpf(64.0, 73.0, spd_r * (1.0 if p.afterburner else 0.55))
	if p.cobra_phase != 0:
		base_fov = 75.0
	if zoom_held:
		base_fov = 26.0
	cam.fov = lerpf(cam.fov, base_fov, 1.0 - exp(-7.5 * dt))

	p.root.visible = (cam_mode != 2)

	# Rock-steady silky camera: subtle organic sinusoidal rumble ONLY on real hits, stall, or runway roll!
	var rwy_r := 0.025 * clampf(p.speed / 150.0, 0.0, 1.0) if (p.state == "runway" or p.state == "servicing") else 0.0
	var stall_r := p.stall_factor * 0.065
	var cobra_r := 0.045 if p.cobra_phase != 0 else 0.0
	var cam_sh := minf(0.28, rwy_r + stall_r + cobra_r + shake_mag * 0.34)
	var t_sh := Time.get_ticks_msec() * 0.001
	var sh := Vector3(sin(t_sh * 21.0) * 0.65 + sin(t_sh * 13.3) * 0.35, cos(t_sh * 18.2) * 0.65 + sin(t_sh * 10.7) * 0.35, 0.0) * cam_sh

	# Strict Cobra Camera Lock: freezes camera heading & level horizon from entry until FULL exit (no spinning/flipping!)
	var high_aoa_man := p.maneuver_mode and (p.cobra_phase != 0 or p.aoa_rad > deg_to_rad(30.0))
	if high_aoa_man and p.state == "flying":
		if not cobra_cam_locked:
			cobra_cam_locked = true
			var base_f := cam_fwd_smooth if cam_fwd_smooth.length_squared() > 0.2 else fwd
			var flat_f := Vector3(base_f.x, clampf(base_f.y, -0.32, 0.32), base_f.z)
			cobra_cam_fwd = flat_f.normalized() if flat_f.length_squared() > 0.04 else Vector3(0.0, 0.0, -1.0)
		cobra_cam_hold_t = 0.45
	elif cobra_cam_locked:
		if p.state != "flying" or (p.cobra_phase == 0 and p.aoa_rad < deg_to_rad(24.0)):
			cobra_cam_hold_t = maxf(0.0, cobra_cam_hold_t - dt)
			if cobra_cam_hold_t <= 0.0:
				cobra_cam_locked = false
	cobra_cam_blend = lerpf(cobra_cam_blend, 1.0 if cobra_cam_locked else 0.0, 1.0 - exp((-10.0 if cobra_cam_locked else -3.8) * dt))

	if cam_mode == 0:
		# CHASE CAM: completely locked heading & level world-UP during Cobra so camera NEVER rotates, flips, or glitches!
		var norm_follow := vel_d.lerp(fwd, 0.72).normalized()
		var tgt_dist := 42.0 if cobra_cam_locked else (30.5 if p.airbrake else lerpf(33.0, 38.0, spd_r * (1.0 if p.afterburner else 0.45)))
		var tgt_h := 9.2 if cobra_cam_locked else (7.0 if p.airbrake else lerpf(7.5, 8.2, spd_r * 0.45))
		cam_dist_smooth = lerpf(cam_dist_smooth, tgt_dist, 1.0 - exp(-5.0 * dt))
		cam_h_smooth = lerpf(cam_h_smooth, tgt_h, 1.0 - exp(-5.0 * dt))

		if cobra_cam_locked:
			cam_fwd_smooth = cobra_cam_fwd
			cam_up_smooth = Vector3.UP
		else:
			cam_fwd_smooth = cam_fwd_smooth.slerp(norm_follow, 1.0 - exp(-7.0 * dt)).normalized()
			var tgt_up := up.lerp(Vector3.UP, 0.52).normalized()
			if tgt_up.length_squared() < 0.01: tgt_up = Vector3.UP
			cam_up_smooth = cam_up_smooth.lerp(tgt_up, 1.0 - exp(-4.8 * dt)).normalized()

		var eff_fwd := cam_fwd_smooth.slerp(cobra_cam_fwd, cobra_cam_blend).normalized()
		var eff_up := cam_up_smooth.lerp(Vector3.UP, cobra_cam_blend).normalized()
		if eff_up.length_squared() < 0.01: eff_up = Vector3.UP

		if free_look and not cobra_cam_locked:
			_apply_orbit_cam(p, 35.0, dt)
		else:
			var cpos := p.pos - eff_fwd * cam_dist_smooth + eff_up * cam_h_smooth
			cpos.y = maxf(cpos.y, WorldBuilder.terrain_height(cpos.x, cpos.z) + 3.5)
			cam.position = cpos + sh
			var look_pt := p.pos + eff_fwd * lerpf(115.0, 28.0, cobra_cam_blend)
			var lu := eff_up
			var ld := (look_pt - cam.position).normalized()
			if absf(ld.dot(lu)) > 0.96:
				lu = Vector3.UP if absf(ld.y) < 0.90 else p.right_vec()
			cam.look_at(look_pt, lu)
	elif cam_mode == 1:
		# COCKPIT CAM (full 3D roll inside sculpted canopy bow + HUD combiner!)
		var eye_l := p.cockpit_node.position if p.cockpit_node != null else Vector3(0.0, 2.2, -5.8)
		cam.position = p.pos + p.rot * eye_l + sh * 0.14
		cam.basis = p.rot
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


# ---------- Playable SAM / AAA Operator Mode (Keyboard + Optional Mouse!) ----------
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
	var sam_pos: Vector3 = sam["pos"]
	var sam_fac := String(sam["faction"])
	sam_radar_sweep = wrapf(sam_radar_sweep + dt * 2.2, 0.0, TAU)
	sam_fire_cd = maxf(0.0, sam_fire_cd - dt)
	sam_gun_cd = maxf(0.0, sam_gun_cd - dt)

	if int(sam_ammo["long"]) < 8 or int(sam_ammo["short"]) < 12:
		sam_reload_t += dt
		if sam_reload_t >= 9.0:
			sam_reload_t = 0.0
			sam_ammo["long"] = mini(8, int(sam_ammo["long"]) + 2)
			sam_ammo["short"] = mini(12, int(sam_ammo["short"]) + 3)
			_play_sfx_bus("gear", -9.0, SettingsManager.BUS_ENV, 0.0)
			_show_banner("ЗРК: ДОЗАРЯДКА ЗУР (+2 ДАЛЬНИЕ / +3 БЛ. БОЯ)!", Color(0.32, 0.96, 0.58), 2.2)

	var zoom_now := sam_zoom or settings.is_action_held("camera_zoom") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var turn_spd := 0.72 if zoom_now else 1.75

	# Keyboard turret slew (roll/pitch keys!)
	var ky := (1.0 if settings.is_action_held("roll_right") else 0.0) - (1.0 if settings.is_action_held("roll_left") else 0.0)
	var kp := (1.0 if settings.is_action_held("pitch_down") else 0.0) - (1.0 if settings.is_action_held("pitch_up") else 0.0)
	if absf(ky) > 0.01 or absf(kp) > 0.01:
		sam_yaw = wrapf(sam_yaw - ky * turn_spd * dt, -PI, PI)
		sam_pitch = clampf(sam_pitch + kp * turn_spd * 0.78 * dt, -0.04, 1.38)
	elif settings.control_mode == "mouse_kb":
		var vp := get_viewport().get_visible_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var mp := get_viewport().get_mouse_position()
			var nx := clampf((mp.x / vp.x - 0.5) * 2.0, -1.0, 1.0)
			var ny := clampf((mp.y / vp.y - 0.5) * 2.0, -1.0, 1.0)
			var dz_x := 0.0 if absf(nx) < 0.06 else (nx - signf(nx) * 0.06) / 0.94
			var dz_y := 0.0 if absf(ny) < 0.06 else (ny - signf(ny) * 0.06) / 0.94
			sam_yaw = wrapf(sam_yaw - dz_x * turn_spd * dt, -PI, PI)
			sam_pitch = clampf(sam_pitch - dz_y * turn_spd * 0.78 * dt, -0.04, 1.38)

	# Relocate tracked SAM chassis with Q/E or throttle keys
	var mv_f := (1.0 if settings.is_action_held("throttle_up") else 0.0) - (1.0 if settings.is_action_held("throttle_down") else 0.0)
	var mv_r := (1.0 if settings.is_action_held("yaw_right") else 0.0) - (1.0 if settings.is_action_held("yaw_left") else 0.0)
	if absf(mv_f) > 0.01 or absf(mv_r) > 0.01:
		var hf := Vector3(-sin(sam_yaw), 0.0, -cos(sam_yaw))
		var hr := Vector3(cos(sam_yaw), 0.0, -sin(sam_yaw))
		var nxt_p := sam_pos + (hf * mv_f + hr * mv_r).normalized() * 28.0 * dt
		var hc: Vector3 = AircraftSpecs.BASE_RU if sam_fac == "RU" else AircraftSpecs.BASE_US
		if Vector2(nxt_p.x - hc.x, nxt_p.z - hc.z).length() < 2400.0:
			sam_pos = Vector3(nxt_p.x, maxf(2.0, WorldBuilder.terrain_height(nxt_p.x, nxt_p.z)) + 4.0, nxt_p.z)
			sam["pos"] = sam_pos

	var sn: Node3D = sam["node"]
	sn.position = sam_pos - Vector3(0, 4.0, 0)
	var tnode = sam.get("turret_node", null)
	if tnode != null and is_instance_valid(tnode):
		(tnode as Node3D).rotation.y = sam_yaw

	var aim_dir := Vector3(-sin(sam_yaw) * cos(sam_pitch), sin(sam_pitch), -cos(sam_yaw) * cos(sam_pitch)).normalized()
	var cam_piv := sam_pos + Vector3(0.0, 10.5, 0.0)

	# Terrain-LOS-aware radar target lock
	var best_t: AircraftSpecs.Jet = null; var best_ang := 0.25
	if sam_radar_on and sam_wpn < 2:
		var max_r := 17200.0 if sam_wpn == 0 else 8800.0
		for j in jets:
			if j.faction == sam_fac or j.state != "flying" or _is_low_masked(j): continue
			var d := sam_pos.distance_to(j.pos)
			if d < max_r * pow(AircraftSpecs.effective_rcs(j), 1.45):
				var ang := acos(clampf(aim_dir.dot((j.pos - cam_piv).normalized()), -1.0, 1.0))
				if ang < best_ang and WorldBuilder.has_terrain_los(cam_piv, j.pos, 16, 4.0):
					best_ang = ang; best_t = j
	if best_t != null:
		if locked_target != best_t: locked_target = best_t; lock_progress = 0.0
		lock_progress = minf(1.0, lock_progress + dt * (1.35 if sam_wpn == 0 else 1.85))
		if lock_progress >= 0.75 and lock_beep_cd <= 0.0:
			lock_beep_cd = 0.55; _play_sfx_bus("lock_tone", -10.0, SettingsManager.BUS_UI, 0.0)
	else:
		locked_target = null; lock_progress = 0.0

	var want_fire := settings.is_action_held("fire_gun") or settings.is_action_held("fire_aam") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if want_fire:
		if sam_wpn == 2:
			if sam_gun_cd <= 0.0:
				sam_gun_cd = 0.055
				var b_spd := 1750.0; var fd := aim_dir; var ba := 0.14
				for e in jets:
					if e.faction == sam_fac or e.state != "flying": continue
					var d := cam_piv.distance_to(e.pos)
					if d > 60.0 and d < 4600.0:
						var lead: Vector3 = e.pos + e.vel * (d / b_spd)
						var dr := (lead - cam_piv).normalized()
						var ang := acos(clampf(aim_dir.dot(dr), -1.0, 1.0))
						if ang < ba: ba = ang; fd = dr
				vfx.spawn_bullet(cam_piv + fd * 9.0, fd * b_spd, sam_fac, 22.0, 2.8, null, true)
				_play_sfx_bus("cannon", -9.0, SettingsManager.BUS_WEAPONS, 0.06)
		elif sam_fire_cd <= 0.0:
			var is_l := (sam_wpn == 0)
			var key := "long" if is_l else "short"
			if int(sam_ammo[key]) <= 0:
				_show_banner("КАССЕТА ПУСТА — ИДЁТ АВТОДОЗАРЯДКА ЗУР!", Color(1.0, 0.65, 0.22), 1.8)
				sam_fire_cd = 0.6
			elif sam_radar_on and (locked_target == null or lock_progress < 0.75):
				_show_banner("НЕТ ЗАХВАТА РЛС! НАВЕДИТЕ НА ЦЕЛЬ ВЫШЕ 200м (ИЛИ ЗСУ [3]!)", Color(1.0, 0.76, 0.24), 2.0)
				sam_fire_cd = 0.5
			else:
				sam_ammo[key] = int(sam_ammo[key]) - 1
				sam_fire_cd = 1.55 if is_l else 0.90
				_launch_sam_missile(cam_piv + Vector3(0, 4.5, 0), sam_fac, locked_target if sam_radar_on else null, is_l, true)
				shake_mag = maxf(shake_mag, 0.18)


func _update_sam_camera(dt: float) -> void:
	if player_sam == null: return
	var sam_pos: Vector3 = player_sam["pos"]
	var zoom_now := sam_zoom or settings.is_action_held("camera_zoom") or (settings.mouse_fire_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var aim_dir := Vector3(-sin(sam_yaw) * cos(sam_pitch), sin(sam_pitch), -cos(sam_yaw) * cos(sam_pitch)).normalized()
	var piv := sam_pos + Vector3(0.0, 10.5, 0.0)
	cam.fov = lerpf(cam.fov, 18.0 if zoom_now else 54.0, 1.0 - exp(-10.0 * dt))
	if zoom_now:
		cam_pos_smooth = piv + Vector3(0, 2.2, 0) + aim_dir * 2.5
		cam_look_smooth = cam_pos_smooth + aim_dir * 400.0
	else:
		var des := piv - aim_dir * 26.0 + Vector3(0.0, 7.0, 0.0)
		des.y = maxf(des.y, WorldBuilder.terrain_height(des.x, des.z) + 4.5)
		cam_pos_smooth = cam_pos_smooth.lerp(des, 1.0 - exp(-10.0 * dt))
		cam_look_smooth = cam_look_smooth.lerp(piv + aim_dir * 220.0, 1.0 - exp(-12.0 * dt))
	var t_sam := Time.get_ticks_msec() * 0.001
	var sam_sh := Vector3(sin(t_sam * 19.0), cos(t_sam * 15.5), 0.0) * minf(0.18, shake_mag * 0.25)
	cam.position = cam_pos_smooth + sam_sh
	VfxPool.safe_look_at(cam, cam_look_smooth)


# ---------- Input Routing (All Rebindable Actions + Live Key Capture!) ----------
func _input(event: InputEvent) -> void:
	if ui_builder != null and ui_builder.splash_overlay != null:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			ui_builder.dismiss_brand_splash()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and ui_builder != null and ui_builder.listening_action != "":
		if ui_builder.handle_rebind_event(self, event):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var ek: InputEventKey = event

	if settings.matches_key_event(ek, "pause") or ek.keycode == KEY_ESCAPE:
		if menu_panel.visible and running and not match_over:
			resume_match()
		else:
			open_pause_menu(false)
		return

	if settings.matches_key_event(ek, "quick_restart") and running and net_mode == "solo":
		start_match()
		return

	if not running or paused:
		return

	if sam_active:
		if ek.keycode == KEY_1: sam_wpn = 0; _update_hud_panels()
		elif ek.keycode == KEY_2: sam_wpn = 1; _update_hud_panels()
		elif ek.keycode == KEY_3: sam_wpn = 2; _update_hud_panels()
		elif settings.matches_key_event(ek, "switch_weapon"): sam_wpn = (sam_wpn + 1) % 3; _update_hud_panels()
		elif settings.matches_key_event(ek, "camera_switch"): sam_zoom = not sam_zoom
		elif settings.matches_key_event(ek, "afterburner") or ek.keycode == KEY_R:
			sam_radar_on = not sam_radar_on
			_play_sfx_bus("gear", -9.0, SettingsManager.BUS_UI, 0.0)
			_show_banner("РЛС ЗРК АКТИВНА (17.2 КМ)" if sam_radar_on else "РЛС ВЫКЛЮЧЕНА (ЗАСАДА)", Color(0.32, 0.96, 0.62) if sam_radar_on else Color(0.98, 0.80, 0.30), 2.4)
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

	# Direct numeric weapon slots 1..5 always remain convenient
	match ek.keycode:
		KEY_1: p.selected_wpn = 0; _update_hud_panels(); return
		KEY_2: p.selected_wpn = 1; _update_hud_panels(); return
		KEY_3: p.selected_wpn = 2; _update_hud_panels(); return
		KEY_4: p.selected_wpn = 3; _update_hud_panels(); return
		KEY_5: p.selected_wpn = 4; _update_hud_panels(); return

	if settings.matches_key_event(ek, "cobra"):
		var cr := FlightPhysics.toggle_maneuver_mode(p)
		if String(cr["msg"]) != "":
			_show_banner(String(cr["msg"]), cr["color"], 3.0)
		if bool(cr["ok"]):
			# Distinct cockpit mode-switch audio cue (crisp high chirp ON, low tone OFF!)
			_play_sfx_bus("lock_tone", -6.5, SettingsManager.BUS_UI, 0.02)
			if bool(cr["enabled"]):
				pass
	elif settings.matches_key_event(ek, "afterburner"):
		p.ab_toggled = not p.ab_toggled
		if p.ab_toggled:
			if p.sub_engine <= 0.42:
				p.ab_toggled = false
				_show_banner("ФОРСАЖ НЕДОСТУПЕН: ДВИГАТЕЛЬ СИЛЬНО ПОВРЕЖДЁН!", Color(1.0, 0.34, 0.22), 2.2)
			else:
				p.apu_active = false
				p.throttle = maxf(p.throttle, 1.05)
				_show_banner("🔥 ФОРСАЖ ВКЛЮЧЁН (118%)", Color(1.0, 0.68, 0.22), 1.6)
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
	lbl_hud_hints.text = "[%s/%s]Тяга [%s]Форс [%s]Торм [%s]Кобра [%s]Трим [%s]Вид" % [
		s.get_primary_key_name("throttle_up"), s.get_primary_key_name("throttle_down"),
		s.get_primary_key_name("afterburner"), s.get_primary_key_name("airbrake"),
		s.get_primary_key_name("cobra"), s.get_primary_key_name("trim_toggle"),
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
	var tag := " [ОНЛАЙН]" if net_mode != "solo" else (" [ПВО]" if sam_active else "")
	lbl_score.text = "ВКС РФ %d (%d/%d · ПВО:%d)  :  (ПВО:%d · %d/%d) %d USAF%s  |  %d FPS" % [
		int(score["RU"]), ru_a, AircraftSpecs.SQUAD_SIZE, int(ground_kills["RU"]),
		int(ground_kills["US"]), us_a, AircraftSpecs.SQUAD_SIZE, int(score["US"]), tag, Engine.get_frames_per_second()
	]

	if sam_active and player_sam != null:
		var sam: Dictionary = player_sam
		var hp_p := clampf(float(sam["hp"]) / maxf(1.0, float(sam["max_hp"])) * 100.0, 0.0, 100.0)
		lbl_jet_hp.text = "%s  |  БРОНЯ: %d%%" % ["ЗРК С-400 / Бук-М2" if String(sam["faction"]) == "RU" else "MIM-104 Patriot PAC-3", int(hp_p)]
		bar_hp.value = hp_p
		lbl_speed_alt.text = "АЗИМУТ: %03d°  |  УГОЛ: +%d°  |  ОПТИКА: %s" % [int(posmod(rad_to_deg(-sam_yaw), 360.0)), int(rad_to_deg(sam_pitch)), "4×" if sam_zoom else "1×"]
		var lk_p := int(clampf(lock_progress * 100.0, 0.0, 100.0))
		lbl_throttle.text = "ЗАХВАТ РЛС: %d%% %s" % [lk_p, "▲ ПУСК!" if lk_p >= 75 else ("● ПОИСК" if sam_radar_on else "▼ ЗАСАДА")]
		bar_throttle.value = float(lk_p)
		bar_throttle_fill.bg_color = Color(1.0, 0.24, 0.24) if lk_p >= 75 else Color(0.24, 0.96, 0.56)
		var rld := int(ceilf(maxf(0.0, 9.0 - sam_reload_t))) if (int(sam_ammo["long"]) < 8 or int(sam_ammo["short"]) < 12) else 0
		lbl_fuel_g.text = "ДОЗАРЯДКА: %s" % (("через %d с" % rld) if rld > 0 else "ПОЛНЫЙ БК")
		lbl_payload.text = "РЛС [R]: %s · [Shift/Ctrl/Q/E]: ход" % ("ВКЛ (17.2 км)" if sam_radar_on else "ВЫКЛ")
		lbl_gear_apu.text = "Режим: Оператор ПВО · [%s]: в самолёт" % settings.get_primary_key_name("switch_role")
		lbl_stealth.text = "Цели < 200м и за горами РЛС не видит — бейте ЗСУ [3]!"
		var st := ["[1] ЗУР Дальн.", "[2] ЗУР Бл.Боя", "[3] ЗСУ 30мм", "[R] Радар РЛС", "[V] Оптика", "[%s] В самолёт" % settings.get_primary_key_name("switch_role")]
		var ss := ["%d / 8" % int(sam_ammo["long"]), "%d / 12" % int(sam_ammo["short"]), "∞ · <200м", "ВКЛ" if sam_radar_on else "ВЫКЛ", "4×" if sam_zoom else "1×", "Смена роли"]
		for i in range(6):
			wpn_slot_titles[i].text = st[i]; wpn_slot_subs[i].text = ss[i]
			wpn_slot_sbs[i].bg_color = Color(0.20, 0.78, 0.45, 0.44) if i == sam_wpn else Color(1, 1, 1, 0.06)
		hud_alert_panel.visible = (locked_target != null and lock_progress >= 0.75 and sam_radar_on)
		if hud_alert_panel.visible:
			hud_alert_sb.bg_color = Color(0.68, 0.12, 0.12, 0.90)
			lbl_alert.text = "ЗАХВАТ: %s (%.1f км) — ОГОНЬ!" % [String(locked_target.spec["name"]), Vector3(sam["pos"]).distance_to(locked_target.pos) / 1000.0]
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
	var mtag := " [КОБРА!]" if p.cobra_phase != 0 else (" [УА ОТКЛ]" if p.maneuver_mode else (" [ФОРСАЖ]" if p.afterburner else (" [ТОРМОЗ]" if p.airbrake else "")))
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
		"СВЕРХМАНЁВР" if p.maneuver_mode else "ЭДСУ",
		CAM_MODE_NAMES[cam_mode].split(" ")[0]
	]
	lbl_gear_apu.add_theme_color_override("font_color", Color(0.96, 0.54, 1.0) if p.maneuver_mode else (Color(0.98, 0.85, 0.35) if p.gear_down else Color(0.38, 0.92, 0.62)))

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
	var subs := [
		"∞ · [%s]" % settings.get_primary_key_name("fire_gun"),
		"%d · ИК [%s]" % [int(p.ammo["ir"]), settings.get_primary_key_name("fire_aam")],
		"%d · РЛС [%s]" % [int(p.ammo["arh"]), settings.get_primary_key_name("fire_aam")],
		"%d · КАБ [%s]" % [int(p.ammo["kab"]), settings.get_primary_key_name("fire_agm")],
		"%d · ФАБ [%s]" % [int(p.ammo["fab"]), settings.get_primary_key_name("fire_agm")],
		"НЕТ" if no_fl else "%d шт." % int(p.ammo["flares"])
	]
	for i in range(6):
		wpn_slot_titles[i].text = titles[i]; wpn_slot_subs[i].text = subs[i]
		var act := (i == p.selected_wpn)
		var bc := Color(0.22, 0.65, 0.95, 0.44) if act else Color(1, 1, 1, 0.06)
		if act and i == 1: bc = Color(0.95, 0.78, 0.12, 0.38)
		elif act and i == 2: bc = Color(0.95, 0.28, 0.28, 0.42)
		elif act and i == 3: bc = Color(0.20, 0.85, 0.95, 0.42)
		elif act and i == 4: bc = Color(0.22, 0.88, 0.42, 0.44)
		wpn_slot_sbs[i].bg_color = bc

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
		hud_alert_sb.bg_color = Color(0.70, 0.08, 0.08, 0.92)
		lbl_alert.text = "⚠ АРГСН / ЗУР — %.1f с! ОТВОРОТ 90° + ДО [%s] / НИЖЕ 200м / ЗА ХРЕБЕТ!" % [inc_arh, k_cm]
	elif inc_ir < 10.0:
		hud_alert_sb.bg_color = Color(0.68, 0.44, 0.04, 0.92)
		lbl_alert.text = "⚠ ИК-РАКЕТА — %.1f с! СБРОСЬТЕ ФОРСАЖ + ЛТЦ [%s]!" % [inc_ir, k_cm] if not no_fl else "⚠ ИК-РАКЕТА — %.1f с! УХОДИТЕ НА ГИПЕРЗВУКЕ!" % inc_ir
	elif p.cobra_phase != 0:
		hud_alert_sb.bg_color = Color(0.46, 0.12, 0.56, 0.90)
		lbl_alert.text = "🐍 КОБРА ПУГАЧЁВА · AoA %.0f° · СКР %d км/ч" % [rad_to_deg(p.aoa_rad), kmh]
	elif p.stall_factor > 0.45:
		hud_alert_sb.bg_color = Color(0.72, 0.14, 0.08, 0.92)
		lbl_alert.text = "⚠ СВАЛИВАНИЕ! НОС ВНИЗ [%s] И ПОЛНЫЙ ФОРСАЖ [%s]!" % [settings.get_primary_key_name("pitch_down"), settings.get_primary_key_name("afterburner")]
	elif agl < 52 and p.vel.y < -22.0 and p.state == "flying":
		hud_alert_sb.bg_color = Color(0.74, 0.12, 0.08, 0.94)
		lbl_alert.text = "⚠ ОПАСНАЯ ВЫСОТА! ТЯНИТЕ НА СЕБЯ [%s]!" % settings.get_primary_key_name("pitch_up")
	elif p.state == "runway":
		hud_alert_sb.bg_color = Color(0.08, 0.48, 0.26, 0.90)
		lbl_alert.text = "ВПП ГОТОВА — УДЕРЖИВАЙТЕ [%s] ИЛИ НАЖМИТЕ [%s] ДЛЯ ВЗЛЁТА!" % [settings.get_primary_key_name("throttle_up"), settings.get_primary_key_name("afterburner")]
	elif p.state == "servicing":
		hud_alert_sb.bg_color = Color(0.06, 0.46, 0.28, 0.90)
		lbl_alert.text = "ОБСЛУЖИВАНИЕ НА ВПП: РЕМОНТ ПОДСИСТЕМ · ТОПЛИВО · ПИЛОНЫ (%d%%)" % int(p.service_prog * 100.0)
	elif p.state == "landing":
		hud_alert_sb.bg_color = Color(0.06, 0.44, 0.26, 0.90)
		lbl_alert.text = "АВТОПОСАДКА ILS · [%s] ОТМЕНА" % settings.get_primary_key_name("autoland")
	elif d_home < 4200.0 and p.state == "flying" and match_time > 20.0 and (p.forward().dot(((AircraftSpecs.BASE_RU if p.faction == "RU" else AircraftSpecs.BASE_US) - p.pos).normalized()) > 0.25 or p.gear_down):
		hud_alert_sb.bg_color = Color(0.05, 0.38, 0.24, 0.88)
		lbl_alert.text = "ГЛИССАДА ILS (%.1f км) · [%s] ШАССИ · [%s] АВТОПОСАДКА" % [d_home / 1000.0, settings.get_primary_key_name("gear_toggle"), settings.get_primary_key_name("autoland")]
	else:
		show_a = false
	hud_alert_panel.visible = show_a

	hud_banner_panel.visible = (banner_timer > 0.0 and banner_text != "")
	if hud_banner_panel.visible:
		lbl_banner.text = banner_text
		lbl_banner.add_theme_color_override("font_color", banner_color)


func _refresh_menu_cards() -> void:
	var list: Array = AircraftSpecs.DATA[selected_faction]
	for i in range(menu_card_buttons.size()):
		var b: Button = menu_card_buttons[i]
		if i < list.size():
			var sp: Dictionary = list[i]
			var sel := (String(sp["id"]) == selected_ac_id and game_role == "pilot")
			var cbadge := " 🐍" if int(sp.get("cobra_tier", 0)) >= 2 else ""
			b.visible = true
			b.text = "%s%s%s\n%s · %d км/ч" % ["▶ " if sel else "", String(sp["name"]), cbadge, String(sp["role"]), int(sp["kmh"])]
			b.add_theme_stylebox_override("normal", ui_builder.style_card_sel if sel else ui_builder.style_card_norm)
		else:
			b.visible = false

	btn_role_pilot.add_theme_stylebox_override("normal", ui_builder.style_card_sel if game_role == "pilot" else ui_builder.style_card_norm)
	btn_role_sam.add_theme_stylebox_override("normal", ui_builder.style_card_sel if game_role == "sam" else ui_builder.style_card_norm)

	if game_role == "sam":
		var is_ru := (selected_faction == "RU")
		lbl_spec_name.text = "ЗРК С-400 / Бук-М2" if is_ru else "MIM-104 Patriot PAC-3"
		lbl_spec_role.text = "ОПЕРАТОР ПВО · ПРИКРЫТИЕ БАЗЫ + ЗСУ"
		bar_spec_spd.value = 18.0; bar_spec_trn.value = 88.0; bar_spec_stl.value = 72.0; bar_spec_hp.value = 96.0
		lbl_spec_wpns.text = "Дальность РЛС: 17.2 км (360°, учёт рельефа LOS)\nБроня: 340 ХП · Ход: [Shift/Ctrl/Q/E]\nНаведение: [W/A/S/D] или мышь\n\nВООРУЖЕНИЕ ПВО:\n• [1] Дальняя ЗУР × 8 (17.2 км · 135 ур.)\n• [2] ЗУР Бл. Боя × 12 (маневр. · 8.8 км)\n• [3] ЗСУ 30мм CIWS (∞ · против <200м!)\n• [R] РЛС вкл/выкл · [V/Alt] Оптика 4×"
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
		var ctier := int(cur.get("cobra_tier", 0))
		var cstr := ("Да — до %.0f° AoA!" % float(cur["cobra_aoa"])) if ctier == 2 else (("High-AoA до %.0f°" % float(cur["cobra_aoa"])) if ctier == 1 else "Нет (тяжёлый/классик)")
		var sw_note := "\n• Изм. крыло [%s]" % settings.get_primary_key_name("wing_sweep") if String(cur.get("swing_wings", "")) in ["f14", "bomber"] else ""
		var tvc_note := " · УВТ сопла" if bool(cur.get("tvc", false)) else ""
		var bay_note := " (внутр. отсек)" if bool(cur.get("internal_bay", false)) else " (внешн. пилоны)"
		lbl_spec_wpns.text = (
			"Скорость: %d км/ч (M%.1f) · Макс. %.1f G\n" % [int(cur["kmh"]), float(cur["kmh"]) / 1225.0, float(cur.get("max_g", 9.0))]
			+ "Масса пуст.: %d кг · Подвеска: +%d кг%s\n" % [int(cur.get("empty_mass", 16000)), int(max_pay), bay_note]
			+ "Кобра Пугачёва: %s%s\nЭПР (стелс): %.2f  ·  ХП: %d\n\n" % [cstr, tvc_note, float(cur["stealth"]), int(cur["hp"])]
			+ "ВООРУЖЕНИЕ:\n• [1] %s (∞)\n• [2] %s × %d\n• [3] %s × %d\n• [4] %s × %d\n• [5] %s × %d\n• Защита: %s%s" % [
				String(wn[0]), String(wn[1]), int(am[0]), String(wn[2]), int(am[1]),
				String(wn[3]), int(am[2]), String(wn[4]), int(am[3]),
				"БЕЗ ЛТЦ (Гипер + Стелс)" if no_fl else ("%d ЛТЦ + ДО + СПО" % fl_cnt), sw_note
			]
		)

	var w_map := {"clear": "Ясно 4K", "sunset": "Закат 4K", "storm": "Гроза"}
	var g_map := {"low": "Низкие", "medium": "Средние (WT)", "high": "Высокие", "ultra": "Ультра"}
	var cm_map := {"kb_assisted": "Клавиатура (СДУ)", "kb_full": "Клавиатура (Full-Real)", "mouse_kb": "Мышь + Клав."}
	lbl_menu_status.text = "Сложность: %s · %s\nПогода: %s · Графика: %s" % [
		settings.get_diff_label(),
		String(cm_map.get(settings.control_mode, "Клавиатура")),
		String(w_map.get(settings.weather, "Ясно")),
		String(g_map.get(settings.quality_preset, "Средние"))
	]


func _on_menu_card_pressed(slot_idx: int) -> void:
	var list: Array = AircraftSpecs.DATA[selected_faction]
	if slot_idx >= 0 and slot_idx < list.size():
		game_role = "pilot"
		selected_ac_id = String(list[slot_idx]["id"])
		settings.last_role = "pilot"; settings.last_aircraft = selected_ac_id; settings.save_settings()
		_refresh_menu_cards(); _rebuild_hangar_preview(); _update_net_ui()
		if net_mode == "client" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_rpc_client_pick_ac.rpc_id(1, selected_ac_id)
		elif net_mode == "host" and net_friend_id != 0:
			net_host_ac_id = selected_ac_id
			_rpc_host_pick_ac.rpc_id(net_friend_id, selected_ac_id, net_duel_only)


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
	lines.append("• Как играть с другом: 1) Хост жмёт «Создать лобби» → «📋 Мой IP». 2) Друг вставляет IP и жмёт «Подключиться». Через интернет: UPnP или Radmin VPN.")
	return "\n".join(lines)


func _copy_host_ip_to_clipboard() -> void:
	var best_ip := net_ext_ip if net_ext_ip != "" else _get_local_lan_ip()
	DisplayServer.clipboard_set(best_ip)
	_update_net_ui("📋 Скопировано в буфер: %s (отправьте другу!)" % best_ip)


func _toggle_net_duel_mode() -> void:
	if net_mode == "client":
		return
	net_duel_only = not net_duel_only
	if btn_net_mode_toggle:
		btn_net_mode_toggle.text = "🎯 РЕЖИМ БОЯ: ЧИСТАЯ ДУЭЛЬ 1v1 (БЕЗ БОТОВ И ПВО)" if net_duel_only else "⚔ РЕЖИМ БОЯ: 7 НА 7 (С БОТАМИ И ПВО)"
	if net_mode == "host" and net_friend_id != 0:
		_rpc_host_pick_ac.rpc_id(net_friend_id, selected_ac_id, net_duel_only)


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
		net_peer = null; _update_net_ui("❌ Ошибка запуска сервера на порту %d (код %d)" % [port, err]); return
	multiplayer.multiplayer_peer = net_peer
	net_mode = "host"; net_friend_id = 0; selected_faction = "RU"
	if String(AircraftSpecs.find_spec("RU", selected_ac_id)["id"]) != selected_ac_id: selected_ac_id = "su35"
	net_host_ac_id = selected_ac_id
	_refresh_menu_cards(); _rebuild_hangar_preview()
	_update_net_ui("● ЛОББИ СОЗДАНО (1/2) · ХОСТ: ВКС РФ · IP %s:%d (жмём «📋 Мой IP»)" % [_get_local_lan_ip(), port])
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
		net_peer = null; _update_net_ui("❌ Не удалось подключиться к %s:%d" % [ip_s, port]); return
	multiplayer.multiplayer_peer = net_peer
	net_mode = "client"; selected_faction = "US"
	if String(AircraftSpecs.find_spec("US", selected_ac_id)["id"]) != selected_ac_id: selected_ac_id = "f22"
	_refresh_menu_cards(); _rebuild_hangar_preview()
	_update_net_ui("⏳ ПОДКЛЮЧЕНИЕ К %s:%d (USAF)..." % [ip_s, port])


func _leave_online_lobby() -> void:
	if net_peer != null:
		net_peer.close(); net_peer = null
	multiplayer.multiplayer_peer = null
	net_mode = "solo"; net_friend_id = 0; remote_player_jet = null
	_update_net_ui("ОФФЛАЙН (СОЛО 7 НА 7 · 6-DOF · ПВО)")


func _exit_tree() -> void:
	if net_upnp_thread != null and net_upnp_thread.is_started():
		net_upnp_thread.wait_to_finish()
		net_upnp_thread = null


func _update_net_ui(status_msg: String = "") -> void:
	if lbl_net_status and status_msg != "": lbl_net_status.text = status_msg
	if btn_net_start:
		btn_net_start.visible = (net_mode == "host"); btn_net_start.disabled = (net_friend_id == 0)
		btn_net_start.text = "🚀 ЗАПУСТИТЬ ОНЛАЙН (2/2)!" if net_friend_id != 0 else "⏳ ОЖИДАНИЕ ДРУГА (1/2)..."
	if btn_net_leave: btn_net_leave.visible = (net_mode != "solo")
	if btn_net_host: btn_net_host.disabled = (net_mode != "solo")
	if btn_net_join: btn_net_join.disabled = (net_mode != "solo")
	if btn_net_mode_toggle:
		btn_net_mode_toggle.disabled = (net_mode == "client")
		btn_net_mode_toggle.text = "🎯 РЕЖИМ БОЯ: ЧИСТАЯ ДУЭЛЬ 1v1 (БЕЗ БОТОВ И ПВО)" if net_duel_only else "⚔ РЕЖИМ БОЯ: 7 НА 7 (С БОТАМИ И ПВО)"
	if btn_start_main:
		if net_mode == "host":
			btn_start_main.text = "🚀 СТАРТ ОНЛАЙН (2/2)" if net_friend_id != 0 else "⏳ ЖДЁМ ДРУГА..."
			btn_start_main.disabled = (net_friend_id == 0)
		elif net_mode == "client":
			btn_start_main.text = "⏳ ОЖИДАНИЕ ХОСТА..."; btn_start_main.disabled = true
		else:
			btn_start_main.text = "🛡 ЗАСТУПИТЬ НА ПВО (7 НА 7)" if game_role == "sam" else "🛫 ВЗЛЁТ В БОЙ (7 НА 7)"
			btn_start_main.disabled = false


func _on_net_peer_connected(id: int) -> void:
	if net_mode == "host":
		net_friend_id = id
		_rpc_host_pick_ac.rpc_id(id, selected_ac_id, net_duel_only)
		_update_net_ui("✅ ДРУГ ПОДКЛЮЧЁН (2/2)! ВЫБИРАЙТЕ САМОЛЁТЫ И ЖМИТЕ СТАРТ!")


func _on_net_peer_disconnected(id: int) -> void:
	if net_mode == "host" and id == net_friend_id:
		net_friend_id = 0
		if remote_player_jet: remote_player_jet.is_remote_human = false; remote_player_jet = null
		_update_net_ui("⚠ ДРУГ ОТКЛЮЧИЛСЯ — БОРТ ПЕРЕДАН БОТУ")


func _on_net_connected_ok() -> void:
	_rpc_client_pick_ac.rpc_id(1, selected_ac_id)
	_update_net_ui("✅ ПОДКЛЮЧЕНО (2/2)! ВЫ ЗА USAF. ВЫБЕРИТЕ САМОЛЁТ В АНГАРЕ И ЖДИТЕ СТАРТА!")


func _on_net_connection_failed() -> void:
	_leave_online_lobby(); _update_net_ui("❌ НЕ УДАЛОСЬ ПОДКЛЮЧИТЬСЯ — ПРОВЕРЬТЕ IP, ПОРТ И ФАЕРВОЛ/RADMIN VPN")


func _on_net_server_disconnected() -> void:
	_leave_online_lobby(); _update_net_ui("⚠ ХОСТ ЗАКРЫЛ ЛОББИ")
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
			snap.append([idx_j, sj.pos, sj.rot.get_rotation_quaternion(), sj.speed, sj.throttle, sj.afterburner, sj.hp, sj.state, sj.gear_down, sj.cobra_phase])
		var gt_mask := 0
		for gi in range(mini(ground_targets.size(), 60)):
			if bool(ground_targets[gi]["alive"]):
				gt_mask |= (1 << gi)
		_rpc_sync_world_state.rpc_id(net_friend_id, snap, int(score["RU"]), int(score["US"]), int(ground_kills["RU"]), int(ground_kills["US"]), gt_mask)
	elif net_mode == "client" and player_jet != null:
		var pj := player_jet
		_rpc_client_jet_state.rpc_id(1, pj.pos, pj.rot.get_rotation_quaternion(), pj.speed, pj.throttle, pj.afterburner, pj.airbrake, pj.gear_down, pj.wing_sweep_anim, pj.state, pj.cobra_phase)


@rpc("any_peer", "reliable")
func _rpc_client_pick_ac(ac_id: String) -> void:
	if net_mode == "host":
		net_friend_ac_id = ac_id
		_update_net_ui("✅ ДРУГ (USAF) ВЫБРАЛ %s · МОЖНО СТАРТОВАТЬ!" % ac_id.to_upper())


@rpc("authority", "reliable")
func _rpc_host_pick_ac(ac_id: String, duel_only: bool) -> void:
	if net_mode == "client":
		net_host_ac_id = ac_id
		net_duel_only = duel_only
		var mode_s := "ДУЭЛЬ 1v1" if duel_only else "БОЙ 7 НА 7"
		_update_net_ui("✅ ПОДКЛЮЧЕНО · ХОСТ (ВКС РФ): %s · РЕЖИМ: %s" % [ac_id.to_upper(), mode_s])


@rpc("authority", "call_local", "reliable")
func _rpc_start_online_match(ru_ids: Array, us_ids: Array, weather_k: String, seed_val: int, duel_only: bool = false) -> void:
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
	r.wing_sweep_anim = sw; r.state = st; r.cobra_phase = cph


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
		if item.size() > 9:
			j.cobra_phase = int(item[9])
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
