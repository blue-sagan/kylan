extends Node3D
class_name KylanGreenFrontCampaignSite

const DEPLOY_MAP_POSITION := Vector2(27.80, 11.35)
const SITE_MAP_POSITION := Vector2(27.65, 11.45)
const DEPLOY_YAW := -0.88
const SITE_WORLD_POSITION := Vector3(12650.0, 154.23, 3550.0)

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _households: Node3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []


func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = SITE_WORLD_POSITION
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y


func _ready() -> void:
	name = "GreenFrontCampaignSite"
	visible = false
	_build_former_ranger_station()
	_build_register_cache()
	_build_displaced_household_camp()
	_build_green_front_safehouse()
	_build_household_group()
	_build_objective_actor_nodes()
	_set_site_collisions_enabled(false)
	if is_instance_valid(_progression):
		if not _progression.is_connected("mission_started", _on_mission_started):
			_progression.connect("mission_started", _on_mission_started)
		if not _progression.is_connected("mission_completed", _on_mission_completed):
			_progression.connect("mission_completed", _on_mission_completed)
		if not _progression.is_connected("progression_changed", _sync_site_state):
			_progression.connect("progression_changed", _sync_site_state)
		_sync_site_state()


func get_deployment_world_position() -> Vector3:
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3(0.0, 1.0, 0.0)


func get_deployment_yaw() -> float:
	return DEPLOY_YAW


func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world):
		return "4:11"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords", SITE_WORLD_POSITION)
	return "%d:%d" % [chunk.y, chunk.x]


func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world):
		return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty():
		return "unknown"
	var row := clampi(floori(map_position.y * 4.0), 0, raster.size() - 1)
	var row_values: Array = raster[row]
	if row_values.is_empty():
		return "unknown"
	var col := clampi(floori(map_position.x * 4.0), 0, row_values.size() - 1)
	return str(row_values[col])


func is_escorting_households() -> bool:
	return is_instance_valid(_households) and bool(_households.call("is_following"))


func are_households_at_safehouse() -> bool:
	return is_instance_valid(_households) and bool(_households.call("are_at_safehouse"))


func begin_household_relocation(player: Node) -> bool:
	if not is_instance_valid(_households) or not is_instance_valid(player) or player != _player:
		return false
	if not bool(_households.call("begin_following", player)):
		return false
	print("Displaced households are following Jabari toward the Green Front safehouse.")
	return true


func finish_household_relocation() -> void:
	if is_instance_valid(_households):
		_households.call("settle_at_safehouse")


func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != "M01C_GREEN_FRONT":
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()


func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == "M01C_GREEN_FRONT" and str(_progression.get("progression_state")) in ["active", "failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid", false)):
			_home_position = saved_return.get("position", _home_position)
			_home_yaw = float(saved_return.get("yaw", _home_yaw))
		_activate_site()
		_restore_household_progress()
	else:
		_deactivate_site()


func _restore_household_progress() -> void:
	if not is_instance_valid(_households):
		return
	if bool(_progression.call("get_mission_choice", "M01C_GREEN_FRONT", "displaced_households_relocated", false)):
		_households.call("settle_at_safehouse")
	elif bool(_progression.call("get_mission_choice", "M01C_GREEN_FRONT", "households_escort_started", false)) and is_instance_valid(_player):
		_households.call("resume_following", _player)


func _on_mission_started(mission_id: String) -> void:
	if mission_id == "M01C_GREEN_FRONT":
		_sync_site_state()


func _on_mission_completed(mission_id: String, _outcome_branch: String) -> void:
	if mission_id != "M01C_GREEN_FRONT":
		return
	var saved_return: Dictionary = _progression.call("get_return_location")
	if bool(saved_return.get("valid", false)):
		_home_position = saved_return.get("position", _home_position)
		_home_yaw = float(saved_return.get("yaw", _home_yaw))
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0, _home_yaw, 0.0)
		_player.velocity = Vector3.ZERO
	_deactivate_site()
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city):
			city.call("update_streaming", _player.global_position, 1)
	print("The KWFS register is with Leah. The route into Kivu-Nyika is open.")


func _activate_site() -> void:
	if _site_active:
		return
	_site_active = true
	visible = true
	_set_site_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position if is_instance_valid(_player) else SITE_WORLD_POSITION)


func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_site_collisions_enabled(false)
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)


func _set_site_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled", enabled)


func _map_position_to_world(map_position: Vector2) -> Vector3:
	var row_float := clampf(map_position.y * 4.0, 0.0, 119.999)
	var col_float := clampf(map_position.x * 4.0, 0.0, 119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var offset_x := col_float - float(col)
	var offset_y := row_float - float(row)
	var height := SITE_WORLD_POSITION.y
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset", row, col, offset_x, offset_y))
	var x := map_position.x * 1000.0 - 15000.0
	var z := 15000.0 - map_position.y * 1000.0
	return Vector3(x, height, z)


func _local_map_position(map_position: Vector2) -> Vector3:
	return _map_position_to_world(map_position) - SITE_WORLD_POSITION


func _build_former_ranger_station() -> void:
	var station := Node3D.new()
	station.name = "FormerKWFSTrailStation"
	station.position = _local_map_position(Vector2(27.55, 11.40))
	add_child(station)
	_add_box(station, "StationShell", Vector3(11.0, 4.2, 8.0), Vector3.ZERO, Color(0.38, 0.37, 0.29), Vector3.ZERO)
	_add_box(station, "StationRoof", Vector3(11.6, 0.28, 8.6), Vector3(0.0, 4.22, 0.0), Color(0.18, 0.23, 0.21), Vector3.ZERO)
	_add_box(station, "StationDoor", Vector3(1.35, 2.25, 0.14), Vector3(0.0, -0.95, 4.08), Color(0.17, 0.16, 0.12), Vector3.ZERO)
	for side in [-1.0, 1.0]:
		_add_box(station, "StationWindowFrame_%s" % str(side), Vector3(1.4, 1.1, 0.16), Vector3(side * 3.0, 0.25, 4.1), Color(0.12, 0.16, 0.15), Vector3.ZERO)
		_add_box(station, "StationWindowGlass_%s" % str(side), Vector3(1.12, 0.82, 0.06), Vector3(side * 3.0, 0.25, 4.2), Color(0.18, 0.32, 0.34), Vector3.ZERO)
	var sign := Label3D.new()
	sign.name = "KWFSStationSign"
	sign.text = "KIVALA WILDLIFE & FOREST SERVICE\\nFIELD STATION / OUT OF SERVICE"
	sign.font_size = 19
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.83, 0.9, 0.77)
	sign.position = Vector3(0.0, 3.35, 4.35)
	station.add_child(sign)
	_add_cylinder(station, "RadioMast", 0.06, 0.08, 6.0, Vector3(4.5, 7.2, -2.5), Color(0.16, 0.2, 0.18))
	_add_box(station, "OldFieldNoticeBoard", Vector3(2.1, 1.5, 0.15), Vector3(-6.1, 1.2, 0.0), Color(0.27, 0.27, 0.22), Vector3.ZERO)


func _build_register_cache() -> void:
	var cache_site := Node3D.new()
	cache_site.name = "MissingKWFSRegisterSite"
	cache_site.position = _local_map_position(Vector2(27.92, 11.45))
	add_child(cache_site)
	_add_box(cache_site, "FieldCabinet", Vector3(2.2, 1.8, 1.1), Vector3(0.0, 0.9, 0.0), Color(0.23, 0.29, 0.24), Vector3.ZERO)
	_add_box(cache_site, "CabinetDoor", Vector3(0.08, 1.5, 0.95), Vector3(-1.12, 0.9, 0.0), Color(0.13, 0.17, 0.15), Vector3.ZERO)
	_add_box(cache_site, "SurveyCase", Vector3(1.0, 0.22, 0.72), Vector3(0.0, 1.92, 0.0), Color(0.46, 0.35, 0.2), Vector3.ZERO)
	var actor := Node3D.new()
	actor.name = "KWFSRegisterCache"
	actor.set_script(load("res://scripts/green_front_objective_actor.gd"))
	actor.call("configure", _progression, self, "register", 0, "Recover the missing KWFS register", Vector3(0.0, 0.0, 2.3))
	cache_site.add_child(actor)


func _build_displaced_household_camp() -> void:
	var camp := Node3D.new()
	camp.name = "DisplacedHouseholdsCamp"
	camp.position = _local_map_position(Vector2(27.72, 11.72))
	add_child(camp)
	_add_box(camp, "TemporaryShelterRoof", Vector3(9.5, 0.18, 5.5), Vector3(0.0, 2.7, 0.0), Color(0.35, 0.32, 0.25), Vector3.ZERO)
	for side in [-1.0, 1.0]:
		_add_box(camp, "ShelterSupport_%s" % str(side), Vector3(0.18, 2.55, 0.18), Vector3(side * 4.4, 1.27, 0.0), Color(0.22, 0.23, 0.2), Vector3.ZERO)
	for index in range(3):
		_add_box(camp, "TravelBag_%02d" % index, Vector3(0.75, 0.45, 0.52), Vector3(-2.8 + float(index) * 2.1, 0.28, 2.1), Color(0.34, 0.28, 0.2), Vector3.ZERO)
	_add_box(camp, "RelocationNotice", Vector3(1.8, 1.8, 0.12), Vector3(5.1, 1.4, -1.7), Color(0.45, 0.4, 0.3), Vector3.ZERO)
	var actor := Node3D.new()
	actor.name = "StartHouseholdRelocation"
	actor.set_script(load("res://scripts/green_front_objective_actor.gd"))
	actor.call("configure", _progression, self, "household_start", 1, "Help the displaced households", Vector3(0.0, 0.0, 3.2))
	camp.add_child(actor)


func _build_green_front_safehouse() -> void:
	var safehouse := Node3D.new()
	safehouse.name = "GreenFrontSafehouse"
	safehouse.position = _local_map_position(Vector2(27.52, 11.42))
	add_child(safehouse)
	_add_box(safehouse, "SafehouseShell", Vector3(10.0, 4.0, 7.0), Vector3(0.0, 2.0, 0.0), Color(0.43, 0.4, 0.31), Vector3.ZERO)
	_add_box(safehouse, "SafehouseRoof", Vector3(10.5, 0.25, 7.5), Vector3(0.0, 4.12, 0.0), Color(0.18, 0.25, 0.21), Vector3.ZERO)
	_add_box(safehouse, "SafehouseDoor", Vector3(1.25, 2.2, 0.12), Vector3(0.0, 1.1, 3.58), Color(0.18, 0.16, 0.12), Vector3.ZERO)
	_add_box(safehouse, "ReliefWaterPoint", Vector3(1.2, 1.1, 1.2), Vector3(6.0, 0.55, 2.0), Color(0.24, 0.4, 0.44), Vector3.ZERO)
	_add_box(safehouse, "CommunityNoticeBoard", Vector3(2.2, 1.8, 0.12), Vector3(-6.0, 1.6, 1.0), Color(0.32, 0.3, 0.24), Vector3.ZERO)
	var sign := Label3D.new()
	sign.name = "GreenFrontSafehouseSign"
	sign.text = "GREEN FRONT SAFEHOUSE\\nCOMMUNITY RELIEF POINT"
	sign.font_size = 21
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.77, 0.91, 0.77)
	sign.position = Vector3(0.0, 4.65, 3.95)
	safehouse.add_child(sign)
	var safe_actor := Node3D.new()
	safe_actor.name = "HouseholdSafeZone"
	safe_actor.set_script(load("res://scripts/green_front_objective_actor.gd"))
	safe_actor.call("configure", _progression, self, "safe_zone", 1, "Confirm households are safe", Vector3(0.0, 0.0, 5.0))
	safehouse.add_child(safe_actor)
	var leah_visual := Node3D.new()
	leah_visual.name = "LeahWambuiVisual"
	leah_visual.position = Vector3(1.9, 0.0, 4.0)
	safehouse.add_child(leah_visual)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.3, 0.19, 0.13)
	skin.roughness = 0.94
	var field_vest := StandardMaterial3D.new()
	field_vest.albedo_color = Color(0.22, 0.34, 0.25)
	field_vest.roughness = 0.91
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color(0.16, 0.2, 0.17)
	trousers.roughness = 0.95
	_add_capsule(leah_visual, "FieldVest", 0.33, 1.0, Vector3(0.0, 1.15, 0.0), field_vest)
	_add_sphere(leah_visual, "Head", 0.2, Vector3(0.0, 1.88, 0.0), skin)
	_add_capsule(leah_visual, "LegLeft", 0.12, 0.7, Vector3(-0.14, 0.42, 0.0), trousers)
	_add_capsule(leah_visual, "LegRight", 0.12, 0.7, Vector3(0.14, 0.42, 0.0), trousers)
	var leah_actor := Node3D.new()
	leah_actor.name = "LeahWambui"
	leah_actor.set_script(load("res://scripts/green_front_objective_actor.gd"))
	leah_actor.call("configure", _progression, self, "leah", 2, "Speak with Leah Wambui", Vector3(1.9, 0.0, 6.0))
	safehouse.add_child(leah_actor)


func _build_household_group() -> void:
	var group_script := load("res://scripts/green_front_household_group.gd") as Script
	if group_script == null:
		push_error("Green Front displaced household group script could not be loaded.")
		return
	_households = Node3D.new()
	_households.name = "GreenFrontHouseholds"
	_households.set_script(group_script)
	_households.position = _local_map_position(Vector2(27.72, 11.72))
	_households.call("configure", _map_position_to_world(Vector2(27.52, 11.42)))
	add_child(_households)


func _build_objective_actor_nodes() -> void:
	_objective_actors.clear()
	for node in find_children("*", "Node", true, false):
		if node.is_in_group("campaign_objectives"):
			_objective_actors.append(node as Node3D)


func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color, local_rotation: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	node.material_override = material
	node.position = local_position
	node.rotation = local_rotation
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _add_cylinder(parent: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 10
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _add_capsule(parent: Node3D, node_name: String, radius: float, height: float, local_position: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	node.mesh = mesh
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _add_sphere(parent: Node3D, node_name: String, radius: float, local_position: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	node.mesh = mesh
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
