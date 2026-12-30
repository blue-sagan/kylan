extends Node3D
class_name KylanStationFourCampaignSite

const MISSION_ID := "M03B_STATION_FOUR"
const DEPLOY_MAP_POSITION := Vector2(12.125,18.125)
const SITE_MAP_POSITION := Vector2(12.125,18.125)
const DEPLOY_YAW := 0.18

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []

func configure(world: Node3D,progression: Node,player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "StationFourCampaignSite"
	visible = false
	_build_station()
	_build_monitoring_assets()
	_build_ranger_contact()
	_build_interactions()
	_set_collisions_enabled(false)
	if is_instance_valid(_progression):
		if not _progression.is_connected("mission_started",_on_mission_started):
			_progression.connect("mission_started",_on_mission_started)
		if not _progression.is_connected("mission_completed",_on_mission_completed):
			_progression.connect("mission_completed",_on_mission_completed)
		if not _progression.is_connected("progression_changed",_sync_site_state):
			_progression.connect("progression_changed",_sync_site_state)
		_sync_site_state()

func get_deployment_world_position() -> Vector3:
	return _map_position_to_world(DEPLOY_MAP_POSITION)+Vector3.UP

func get_deployment_yaw() -> float:
	return DEPLOY_YAW

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world): return "7:4"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world): return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty(): return "unknown"
	var row := clampi(floori(map_position.y*4.0),0,raster.size()-1)
	var col := clampi(floori(map_position.x*4.0),0,raster[row].size()-1)
	return str(raster[row][col])

func begin_campaign_mission(mission_id: String,home_position: Vector3,home_yaw: float) -> void:
	if mission_id != MISSION_ID: return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()

func _sync_site_state() -> void:
	if not is_instance_valid(_progression): return
	if str(_progression.get("active_mission_id")) == MISSION_ID and str(_progression.get("progression_state")) in ["active","failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid",false)):
			_home_position = saved_return.get("position",_home_position)
			_home_yaw = float(saved_return.get("yaw",_home_yaw))
		_activate_site()
	else:
		_deactivate_site()

func _on_mission_started(mission_id: String) -> void:
	if mission_id == MISSION_ID: _sync_site_state()

func _on_mission_completed(mission_id: String,_branch: String) -> void:
	if mission_id != MISSION_ID: return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0,_home_yaw,0.0)
		_player.velocity = Vector3.ZERO
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city): city.call("update_streaming",_player.global_position,1)
	print("Ranger Station 4 ecological evidence secured. Publication choice recorded.")

func _activate_site() -> void:
	if _site_active: return
	_site_active = true
	visible = true
	_set_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"): add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position if is_instance_valid(_player) else position)

func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_collisions_enabled(false)
	if is_in_group("world_stream_anchors"): remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)

func _set_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled",enabled)

func _build_station() -> void:
	var station := Node3D.new()
	station.name = "RangerStation4"
	add_child(station)
	_add_box(station,"RangerOffice",Vector3(14.0,4.0,10.0),Vector3(0.0,2.0,0.0),Color(0.43,0.4,0.32))
	_add_box(station,"CorrugatedRoof",Vector3(14.8,0.25,10.8),Vector3(0.0,4.15,0.0),Color(0.18,0.23,0.22))
	_add_box(station,"FrontDoor",Vector3(1.2,2.4,0.12),Vector3(0.0,1.2,5.06),Color(0.15,0.18,0.16))
	_add_box(station,"RadioMast",Vector3(0.18,12.0,0.18),Vector3(5.0,6.0,-3.0),Color(0.2,0.22,0.21))
	_add_box(station,"SolarPanel",Vector3(4.5,0.16,2.5),Vector3(-5.0,4.4,-2.0),Color(0.08,0.16,0.24))
	_add_box(station,"VehicleBay",Vector3(22.0,0.35,9.0),Vector3(-16.0,0.2,10.0),Color(0.3,0.33,0.29))
	var vehicle := Node3D.new()
	vehicle.name = "RangerVehicleBay"
	vehicle.position = Vector3(-16.0,0.4,10.0)
	_add_box(vehicle,"Ranger4x4Body",Vector3(4.6,1.2,2.2),Vector3(0.0,1.2,0.0),Color(0.24,0.31,0.25))
	_add_box(vehicle,"Ranger4x4Cab",Vector3(2.2,1.0,2.0),Vector3(0.0,2.2,0.0),Color(0.18,0.23,0.19))
	station.add_child(vehicle)

func _build_monitoring_assets() -> void:
	var tower := Node3D.new()
	tower.name = "WildlifeMonitoringTower"
	tower.position = Vector3(10.0,0.0,-12.0)
	add_child(tower)
	_add_box(tower,"TowerMast",Vector3(0.35,11.0,0.35),Vector3(0.0,5.5,0.0),Color(0.22,0.25,0.22))
	_add_box(tower,"ObservationPlatform",Vector3(4.0,0.25,4.0),Vector3(0.0,9.0,0.0),Color(0.3,0.32,0.28))
	_add_box(tower,"CameraHousing",Vector3(1.2,0.7,0.8),Vector3(0.0,9.8,-1.4),Color(0.1,0.17,0.19))
	var cameras := Node3D.new()
	cameras.name = "WildlifeCameraArray"
	add_child(cameras)
	for index in range(3):
		var camera := Node3D.new()
		camera.name = "TrailCamera_%d" % index
		camera.position = Vector3(float(index-1)*13.0,0.0,18.0)
		_add_box(camera,"CameraPost",Vector3(0.18,2.8,0.18),Vector3(0.0,1.4,0.0),Color(0.2,0.22,0.18))
		_add_box(camera,"CameraUnit",Vector3(0.65,0.45,0.3),Vector3(0.0,2.7,0.2),Color(0.1,0.16,0.18))
		cameras.add_child(camera)

func _build_ranger_contact() -> void:
	var ranger := Node3D.new()
	ranger.name = "RangerTariq"
	ranger.position = Vector3(5.0,0.0,7.0)
	_add_box(ranger,"RangerUniform",Vector3(0.75,1.45,0.4),Vector3(0.0,0.95,0.0),Color(0.2,0.29,0.21))
	var label := Label3D.new()
	label.text = "RANGER TARIQ"
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.25
	ranger.add_child(label)
	add_child(ranger)

func _build_interactions() -> void:
	var drive_script := load("res://scripts/monitoring_drive_interactable.gd") as Script
	var records_script := load("res://scripts/community_land_record_terminal.gd") as Script
	var choice_script := load("res://scripts/station_four_publication_choice.gd") as Script
	if drive_script == null or records_script == null or choice_script == null:
		push_error("M03B monitoring drive, land record or publication choice script unavailable.")
		return
	var drives := Node3D.new()
	drives.name = "MonitoringDriveArchive"
	drives.position = Vector3(-5.0,0.2,5.0)
	drives.set_script(drive_script)
	drives.call("configure",_progression)
	add_child(drives)
	_objective_actors.append(drives)
	var records := Node3D.new()
	records.name = "CommunityLandRecordTerminal"
	records.position = Vector3(5.0,0.2,5.0)
	records.set_script(records_script)
	records.call("configure",_progression)
	add_child(records)
	_objective_actors.append(records)
	var publish := Node3D.new()
	publish.name = "PublishImmediatelyChoice"
	publish.position = Vector3(-5.0,0.2,13.0)
	publish.set_script(choice_script)
	publish.call("configure",_progression,"publish_now")
	add_child(publish)
	_objective_actors.append(publish)
	var wait := Node3D.new()
	wait.name = "WaitForCorroborationChoice"
	wait.position = Vector3(5.0,0.2,13.0)
	wait.set_script(choice_script)
	wait.call("configure",_progression,"wait")
	add_child(wait)
	_objective_actors.append(wait)

func _add_box(parent: Node3D,node_name: String,size: Vector3,local_position: Vector3,color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = local_position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

func _map_position_to_world(map_position: Vector2) -> Vector3:
	var row_float := clampf(map_position.y*4.0,0.0,119.999)
	var col_float := clampf(map_position.x*4.0,0.0,119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var height := 1500.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(map_position.x*1000.0-15000.0,height,15000.0-map_position.y*1000.0)
