extends Node3D
class_name KylanDeadCurrentCampaignSite

const MISSION_ID := "M04B_DEAD_CURRENT"
const DEPLOY_MAP_POSITION := Vector2(16.875,4.125)
const EAST_LANDING_MAP_POSITION := Vector2(18.875,4.625)
const DEPLOY_YAW := 0.12

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []
var _ferry: Node3D

func configure(world: Node3D,progression: Node,player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(DEPLOY_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "DeadCurrentCampaignSite"
	visible = false
	_build_port_and_water()
	_build_fishing_cooperative()
	_build_ferry_vessel()
	_build_story_contacts()
	_build_objective_interactions()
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
	if not is_instance_valid(_world): return "1:6"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_east_landing_world_position() -> Vector3:
	return _map_position_to_world(EAST_LANDING_MAP_POSITION)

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
	print("Dead Current complete. Shipping evidence recovered and Lake Kivo's civilian ferry is operating.")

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

func _build_port_and_water() -> void:
	var port := Node3D.new()
	port.name = "KivoFerryPort"
	add_child(port)
	_add_box(port,"WestPassengerDock",Vector3(74.0,0.55,7.0),Vector3(26.0,0.28,0.0),Color(0.31,0.25,0.18))
	_add_box(port,"WestDockPiles",Vector3(68.0,1.0,0.55),Vector3(26.0,-0.35,-3.4),Color(0.19,0.15,0.12))
	_add_box(port,"PortOffice",Vector3(13.0,4.0,9.0),Vector3(-15.0,2.0,-9.0),Color(0.46,0.42,0.34))
	_add_box(port,"PortOfficeRoof",Vector3(13.8,0.25,9.8),Vector3(-15.0,4.12,-9.0),Color(0.2,0.23,0.22))
	_add_box(port,"PassengerShelter",Vector3(12.0,0.25,7.0),Vector3(20.0,3.2,12.0),Color(0.28,0.29,0.26))
	for post_x in [14.0,26.0]:
		_add_box(port,"ShelterPost_%d" % int(post_x),Vector3(0.3,3.1,0.3),Vector3(post_x,1.55,12.0),Color(0.26,0.24,0.2))
	var notice := Label3D.new()
	notice.name = "FerryTimetable"
	notice.text = "KIVO PASSENGER FERRY // CIVILIAN SERVICE"
	notice.font_size = 18
	notice.pixel_size = 0.007
	notice.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	notice.position = Vector3(20.0,2.6,8.0)
	notice.outline_size = 5
	port.add_child(notice)
	var water := MeshInstance3D.new()
	water.name = "LakeKivoWaterSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(2200.0,760.0)
	water.mesh = plane
	water.position = Vector3(1100.0,0.12,-235.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.055,0.22,0.31,0.82)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.24
	water_material.metallic = 0.08
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	port.add_child(water)
	var east := Node3D.new()
	east.name = "EastPassengerDock"
	east.position = Vector3(1900.0,0.0,-500.0)
	_add_box(east,"EastTimberPier",Vector3(68.0,0.55,7.0),Vector3(0.0,0.28,0.0),Color(0.31,0.25,0.18))
	_add_box(east,"EastBoardingRamp",Vector3(14.0,0.3,6.0),Vector3(-39.0,0.12,0.0),Color(0.36,0.3,0.21))
	var east_sign := Label3D.new()
	east_sign.text = "EASTERN FISHING FAMILIES"
	east_sign.font_size = 18
	east_sign.pixel_size = 0.007
	east_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	east_sign.position = Vector3(0.0,2.5,6.0)
	east_sign.outline_size = 5
	east.add_child(east_sign)
	port.add_child(east)

func _build_fishing_cooperative() -> void:
	var cooperative := Node3D.new()
	cooperative.name = "FishingCooperative"
	cooperative.position = Vector3(10.0,0.0,35.0)
	_add_box(cooperative,"CooperativeOffice",Vector3(10.0,3.2,7.0),Vector3(0.0,1.6,0.0),Color(0.48,0.43,0.34))
	_add_box(cooperative,"OfficeCorrugatedRoof",Vector3(10.8,0.22,7.8),Vector3(0.0,3.25,0.0),Color(0.2,0.24,0.22))
	_add_box(cooperative,"FishCrateStack",Vector3(3.0,1.0,1.5),Vector3(8.0,0.5,3.0),Color(0.36,0.32,0.25))
	_add_box(cooperative,"NetDryingRack",Vector3(8.0,2.4,0.18),Vector3(-10.0,1.2,3.0),Color(0.24,0.25,0.2))
	add_child(cooperative)
	var family := Node3D.new()
	family.name = "FishingFamilyShelter"
	family.position = Vector3(45.0,0.0,42.0)
	for index in range(2):
		var dwelling := Node3D.new()
		dwelling.name = "MasonryDwelling_%d" % index
		dwelling.position.x = float(index)*17.0
		_add_box(dwelling,"MasonryWalls",Vector3(9.0,3.0,6.5),Vector3(0.0,1.5,0.0),Color(0.5,0.43,0.34))
		_add_box(dwelling,"SheetMetalRoof",Vector3(9.6,0.24,7.1),Vector3(0.0,3.12,0.0),Color(0.21,0.24,0.22))
		_add_box(dwelling,"Door",Vector3(1.0,2.1,0.12),Vector3(0.0,1.05,3.32),Color(0.16,0.13,0.1))
		family.add_child(dwelling)
	_add_box(family,"WaterStorageTank",Vector3(2.2,2.2,2.2),Vector3(40.0,1.1,-4.0),Color(0.2,0.33,0.38))
	add_child(family)

func _build_ferry_vessel() -> void:
	var boat_script := load("res://scripts/lake_kivo_ferry_boat.gd") as Script
	if boat_script == null:
		push_error("Lake Kivo ferry boat controller is unavailable.")
		return
	_ferry = Node3D.new()
	_ferry.name = "FerryVessel"
	_ferry.position = Vector3(118.0,0.32,-8.0)
	_ferry.set_script(boat_script)
	_ferry.call("configure",_world,self,_progression,Vector3(1900.0,0.32,-500.0))
	_add_box(_ferry,"Hull",Vector3(18.0,1.5,6.0),Vector3.ZERO,Color(0.17,0.27,0.32))
	_add_box(_ferry,"PassengerDeck",Vector3(14.0,0.25,5.0),Vector3(0.0,0.9,0.0),Color(0.4,0.35,0.25))
	_add_box(_ferry,"FerryCabin",Vector3(5.0,2.8,4.0),Vector3(-4.0,2.9,0.0),Color(0.63,0.64,0.58))
	_add_box(_ferry,"CabinWindows",Vector3(4.1,1.1,0.1),Vector3(-4.0,3.3,2.05),Color(0.1,0.24,0.29))
	_add_box(_ferry,"PortRail",Vector3(12.0,0.5,0.12),Vector3(2.0,1.6,-2.45),Color(0.14,0.17,0.17))
	_add_box(_ferry,"StarboardRail",Vector3(12.0,0.5,0.12),Vector3(2.0,1.6,2.45),Color(0.14,0.17,0.17))
	_add_box(_ferry,"LifeRing",Vector3(0.8,0.8,0.2),Vector3(7.0,1.4,0.0),Color(0.78,0.34,0.16))
	add_child(_ferry)

func _build_story_contacts() -> void:
	var mast := Node3D.new()
	mast.name = "ContractorRadioMast"
	mast.position = Vector3(-28.0,0.0,-18.0)
	_add_box(mast,"Mast",Vector3(0.22,13.0,0.22),Vector3(0.0,6.5,0.0),Color(0.2,0.23,0.23))
	_add_box(mast,"AntennaCrossbar",Vector3(3.5,0.15,0.15),Vector3(0.0,9.0,0.0),Color(0.23,0.25,0.25))
	add_child(mast)
	var nuru_script := load("res://scripts/lake_kivo_nuru_contact.gd") as Script
	if nuru_script == null:
		push_error("Lake Kivo fishing cooperative contact script is unavailable.")
		return
	var nuru := Node3D.new()
	nuru.name = "NuruContact"
	nuru.position = Vector3(16.0,0.0,23.0)
	nuru.set_script(nuru_script)
	nuru.call("configure",_progression)
	add_child(nuru)
	_objective_actors.append(nuru)

func _build_objective_interactions() -> void:
	var shipping_script := load("res://scripts/lake_kivo_shipping_record_interactable.gd") as Script
	var log_script := load("res://scripts/lake_kivo_equipment_log_interactable.gd") as Script
	var service_script := load("res://scripts/lake_kivo_ferry_service_control.gd") as Script
	if shipping_script == null or log_script == null or service_script == null or not is_instance_valid(_ferry):
		push_error("M04B shipping, damaged-log or ferry-service interaction scripts unavailable.")
		return
	var shipping := Node3D.new()
	shipping.name = "ShippingRecordTerminal"
	shipping.position = Vector3(-13.0,0.2,-1.0)
	shipping.set_script(shipping_script)
	shipping.call("configure",_progression)
	add_child(shipping)
	_objective_actors.append(shipping)
	var log := Node3D.new()
	log.name = "DamagedEquipmentLog"
	log.position = Vector3(-22.0,0.2,17.0)
	log.set_script(log_script)
	log.call("configure",_progression)
	add_child(log)
	_objective_actors.append(log)
	var service := Node3D.new()
	service.name = "FerryServiceControl"
	service.position = Vector3(12.0,0.2,5.0)
	service.set_script(service_script)
	service.call("configure",_progression,_ferry)
	add_child(service)
	_objective_actors.append(service)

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
	var height := 1000.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(map_position.x*1000.0-15000.0,height,15000.0-map_position.y*1000.0)
