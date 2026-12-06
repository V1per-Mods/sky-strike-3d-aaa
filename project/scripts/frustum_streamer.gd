class_name FrustumStreamer
extends RefCounted

# ============================================================================
# Smart View-Frustum World, Light & Detail Streaming Mod
# Renders & updates only clouds, ground objects, and dynamic lights that are
# inside the active camera's field of view (FOV frustum) and preset distance!
# ============================================================================

var enabled: bool = true
var update_interval: float = 0.033  # ~30 Hz frustum pass (zero CPU overhead)
var _accum: float = 0.0

# Live telemetry for UI / diagnostics
var visible_objects: int = 0
var culled_objects: int = 0
var active_lights: int = 0
var culled_lights: int = 0


func reset_stats() -> void:
	visible_objects = 0
	culled_objects = 0
	active_lights = 0
	culled_lights = 0


static func _sphere_in_frustum(planes: Array[Plane], center: Vector3, radius: float) -> bool:
	for p in planes:
		if p.distance_to(center) > radius:
			return false
	return true


func update(
	dt: float,
	cam: Camera3D,
	settings: SettingsManager,
	cloud_nodes: Array,
	ground_targets: Array,
	hangar_root: Node3D,
	in_menu: bool
) -> void:
	if cam == null or not is_instance_valid(cam):
		return
	_accum += dt
	if _accum < update_interval:
		return
	_accum = 0.0

	enabled = settings.frustum_culling_enabled
	reset_stats()

	# Preset-scaled streaming distances (dramatic Low vs Ultra difference!)
	var obj_max_dist: float = settings.draw_distance
	var cloud_max_dist: float = settings.draw_distance * 0.85
	match settings.quality_preset:
		"ulq":
			obj_max_dist = minf(obj_max_dist, 8000.0)
			cloud_max_dist = minf(cloud_max_dist, 7000.0)
		"low":
			obj_max_dist = minf(obj_max_dist, 12000.0)
			cloud_max_dist = minf(cloud_max_dist, 10500.0)
		"medium":
			obj_max_dist = minf(obj_max_dist, 19000.0)
			cloud_max_dist = minf(cloud_max_dist, 19000.0)
		"high":
			obj_max_dist = minf(obj_max_dist, 28000.0)
			cloud_max_dist = minf(cloud_max_dist, 26000.0)
		_:
			obj_max_dist = settings.draw_distance
			cloud_max_dist = settings.draw_distance * 0.92

	if not enabled:
		# Restore everything visible when mod is toggled OFF
		for cn in cloud_nodes:
			if cn != null and is_instance_valid(cn):
				(cn as Node3D).visible = true
				visible_objects += 1
		for gt in ground_targets:
			var gn: Node3D = gt.get("node", null)
			if gn != null and is_instance_valid(gn):
				gn.visible = bool(gt.get("alive", true))
				visible_objects += 1
		if hangar_root != null and is_instance_valid(hangar_root):
			for ch in hangar_root.get_children():
				if ch is Light3D:
					(ch as Light3D).visible = true
					active_lights += 1
		return

	var planes: Array[Plane] = cam.get_frustum()
	var cam_pos: Vector3 = cam.global_position
	var obj_max_sq: float = obj_max_dist * obj_max_dist
	var cloud_max_sq: float = cloud_max_dist * cloud_max_dist

	# 1. Stream clouds only inside the player's field of view + distance budget
	var cloud_step: int = 2 if settings.quality_preset == "low" else 1
	for i in range(cloud_nodes.size()):
		var cn: Node3D = cloud_nodes[i]
		if cn == null or not is_instance_valid(cn):
			continue
		if cloud_step > 1 and (i % cloud_step) != 0:
			cn.visible = false
			culled_objects += 1
			continue
		var cpos: Vector3 = cn.global_position
		if cam_pos.distance_squared_to(cpos) > cloud_max_sq:
			cn.visible = false
			culled_objects += 1
			continue
		# Generous 780m bounding radius so wide volumetric clouds never pop at FOV edges
		var in_fov := _sphere_in_frustum(planes, cpos, 780.0)
		cn.visible = in_fov
		if in_fov:
			visible_objects += 1
		else:
			culled_objects += 1

	# 2. Stream ground targets (SAM/AAA units) only inside FOV + distance budget
	for gt in ground_targets:
		var gn: Node3D = gt.get("node", null)
		if gn == null or not is_instance_valid(gn):
			continue
		if not bool(gt.get("alive", true)):
			gn.visible = false
			continue
		var gpos: Vector3 = gn.global_position
		if cam_pos.distance_squared_to(gpos) > obj_max_sq:
			gn.visible = false
			culled_objects += 1
			continue
		var in_fov := _sphere_in_frustum(planes, gpos, 140.0)
		gn.visible = in_fov
		if in_fov:
			visible_objects += 1
		else:
			culled_objects += 1

	# 3. Stream hangar studio lights & ReflectionProbe: active ONLY in menu / when camera sees hangar
	if hangar_root != null and is_instance_valid(hangar_root):
		var hangar_dist_sq := cam_pos.distance_squared_to(hangar_root.global_position)
		var hangar_seen := in_menu or (hangar_dist_sq < 240.0 * 240.0 and _sphere_in_frustum(planes, hangar_root.global_position, 65.0))
		for ch in hangar_root.get_children():
			if ch is Light3D:
				var l := ch as Light3D
				l.visible = hangar_seen
				if hangar_seen:
					active_lights += 1
				else:
					culled_lights += 1
			elif ch is ReflectionProbe:
				(ch as ReflectionProbe).visible = hangar_seen and (settings.quality_preset != "low")


func format_status() -> String:
	if not enabled:
		return "FOV-стриминг: ВЫКЛ (весь мир рендерится целиком)"
	return "FOV-стриминг: ВКЛ · В кадре: %d · Скрыто вне взгляда: %d · Свет: %d/%d" % [
		visible_objects, culled_objects, active_lights, active_lights + culled_lights
	]
