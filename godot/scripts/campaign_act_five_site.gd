extends Node3D
class_name KylanActFiveCampaignSite

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var mission_id := ""
var site_name := ""
var map_position := Vector2.ZERO
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []

func configure(world: Node3D,progression: Node,player: CharacterBody3D,mission: String,name_value: String,map_value: Vector2) -> void:
	_world = world
	_progression = progression
	_player = player
	mission_id = mission
	site_name = name_value
	map_position = map_value
	position = _map_position_to_world(map_position)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	visible = false
	_build_location_assets()
	_build_objectives()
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
	return _map_position_to_world(map_position)+Vector3.UP

func get_deployment_yaw() -> float:
	if mission_id == "M05A_NDOVU_JUNCTION": return -0.35
	if mission_id == "M05B_FUEL_FOR_THE_FIRE": return 0.62
	return -0.1

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world): return "0:0"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_landcover_at_map_position(point: Vector2) -> String:
	if not is_instance_valid(_world): return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty(): return "unknown"
	var row := clampi(floori(point.y*4.0),0,raster.size()-1)
	var col := clampi(floori(point.x*4.0),0,raster[row].size()-1)
	return str(raster[row][col])

func begin_campaign_mission(mission: String,home_position: Vector3,home_yaw: float) -> void:
	if mission != mission_id: return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()

func _sync_site_state() -> void:
	if not is_instance_valid(_progression): return
	if str(_progression.get("active_mission_id")) == mission_id and str(_progression.get("progression_state")) in ["active","failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid",false)):
			_home_position = saved_return.get("position",_home_position)
			_home_yaw = float(saved_return.get("yaw",_home_yaw))
		_activate_site()
	else:
		_deactivate_site()

func _on_mission_started(mission: String) -> void:
	if mission == mission_id: _sync_site_state()

func _on_mission_completed(mission: String,_branch: String) -> void:
	if mission != mission_id: return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0,_home_yaw,0.0)
		_player.velocity = Vector3.ZERO
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city): city.call("update_streaming",_player.global_position,1)
	print("Act-four mission completed: ",mission_id)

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

func _build_location_assets() -> void:
	if mission_id == "M05A_NDOVU_JUNCTION":
		var junction := Node3D.new()
		junction.name = "NdovuJunction"
		for index in range(4):
			_add_box(junction,"WorkerAccommodation_%d" % index,Vector3(7.0,2.8,5.0),Vector3(float(index%2)*10.0-5.0,1.4,float(index/2)*9.0-4.0),Color(0.47,0.42,0.33))
		_add_box(junction,"CommunityClinic",Vector3(10.0,3.2,7.0),Vector3(20.0,1.6,0.0),Color(0.68,0.66,0.56))
		_add_box(junction,"WorkerCommitteeOffice",Vector3(9.0,3.2,7.0),Vector3(-20.0,1.6,0.0),Color(0.4,0.43,0.36))
		add_child(junction)
	elif mission_id == "M05B_FUEL_FOR_THE_FIRE":
		var yard := Node3D.new()
		yard.name = "NdovuSolisConvoyYard"
		_add_box(yard,"ConvoyYardOffice",Vector3(12.0,3.6,8.0),Vector3(-18.0,1.8,0.0),Color(0.42,0.39,0.32))
		_add_box(yard,"FuelTank",Vector3(5.0,4.0,5.0),Vector3(-5.0,2.0,-12.0),Color(0.25,0.32,0.3))
		_add_box(yard,"SupplyTruck",Vector3(5.0,1.4,2.5),Vector3(12.0,1.4,0.0),Color(0.28,0.34,0.29))
		_add_box(yard,"TruckCab",Vector3(2.0,1.5,2.4),Vector3(13.0,2.8,0.0),Color(0.2,0.27,0.24))
		_add_box(yard,"RoadBarrier",Vector3(4.0,1.0,0.5),Vector3(22.0,0.5,9.0),Color(0.55,0.34,0.16))
		add_child(yard)
	else:
		var civic_hall := Node3D.new()
		civic_hall.name = "KirinyagaTownCivicHall"
		_add_box(civic_hall,"CivicHallBuilding",Vector3(18.0,5.0,12.0),Vector3(0.0,2.5,0.0),Color(0.45,0.43,0.36))
		_add_box(civic_hall,"CivicHallRoof",Vector3(18.8,0.25,12.8),Vector3(0.0,5.1,0.0),Color(0.18,0.22,0.2))
		_add_box(civic_hall,"CouncilTable",Vector3(6.0,0.8,2.0),Vector3(0.0,0.8,-1.0),Color(0.23,0.2,0.15))
		_add_box(civic_hall,"WitnessSafeRoom",Vector3(7.0,3.0,6.0),Vector3(19.0,1.5,5.0),Color(0.37,0.4,0.34))
		_add_box(civic_hall,"GuardPost",Vector3(5.0,3.2,5.0),Vector3(-18.0,1.6,5.0),Color(0.34,0.37,0.32))
		add_child(civic_hall)
		var grace := Node3D.new()
		grace.name = "Grace"
		grace.position = Vector3(-5.0,0.0,3.0)
		_add_box(grace,"GraceCivicClothing",Vector3(0.75,1.5,0.4),Vector3(0.0,0.95,0.0),Color(0.26,0.36,0.42))
		var grace_label := Label3D.new()
		grace_label.text = "GRACE // CIVIC INQUIRY"
		grace_label.font_size = 19
		grace_label.pixel_size = 0.007
		grace_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		grace_label.position.y = 2.2
		grace.add_child(grace_label)
		add_child(grace)
		var commander := Node3D.new()
		commander.name = "CommanderSefu"
		commander.position = Vector3(6.0,0.0,3.0)
		_add_box(commander,"CommanderUniform",Vector3(0.75,1.5,0.4),Vector3(0.0,0.95,0.0),Color(0.21,0.29,0.23))
		var commander_label := Label3D.new()
		commander_label.text = "COMMANDER SEFU"
		commander_label.font_size = 19
		commander_label.pixel_size = 0.007
		commander_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		commander_label.position.y = 2.2
		commander.add_child(commander_label)
		add_child(commander)

func _build_objectives() -> void:
	var objective_script := load("res://scripts/act_five_objective_interactable.gd") as Script
	if objective_script == null:
		push_error("Act-five objective script unavailable.")
		return
	var definitions: Array[Dictionary] = []
	if mission_id == "M05A_NDOVU_JUNCTION":
		definitions = [
			{"name":"WorkerHouseholdSurvey","key":"affected_households_documented","label":"DOCUMENT AFFECTED HOUSEHOLDS"},
			{"name":"ClinicCommittee","key":"clinic_committee_supported","label":"HELP CLINIC AND WORKER COMMITTEE"},
			{"name":"WageRelocationArchive","key":"wage_relocation_records_secured","label":"SECURE WAGE AND RELOCATION RECORDS"}
		]
	elif mission_id == "M05B_FUEL_FOR_THE_FIRE":
		definitions = [
			{"name":"SupplyManifestTerminal","key":"supply_manifest_secured","label":"SECURE SUPPLY MANIFEST"},
			{"name":"DeliveryImpactRecorder","key":"delivery_impact_recorded","label":"PROTECT DELIVERY AND RECORD IMPACT"}
		]
	else:
		definitions = [
			{"name":"GraceEvidenceDesk","key":"verified_records_present","label":"PRESENT VERIFIED RECORDS TO GRACE"},
			{"name":"WitnessProtectionCheckpoint","key":"witness_protection_checkpoint","label":"PROTECT OFFICERS WHO TESTIFY"}
		]
	for index in range(definitions.size()):
		var definition: Dictionary = definitions[index]
		var actor := Node3D.new()
		actor.name = str(definition.name)
		actor.position = Vector3(-10.0+float(index)*10.0,0.2,8.0)
		actor.set_script(objective_script)
		actor.call("configure",_progression,mission_id,index if mission_id == "M05A_NDOVU_JUNCTION" else (0 if index == 0 else 2),str(definition.key),str(definition.label))
		add_child(actor)
		_objective_actors.append(actor)
	if mission_id == "M05B_FUEL_FOR_THE_FIRE":
		var choice_script := load("res://scripts/supply_recipient_choice.gd") as Script
		if choice_script == null:
			push_error("Supply recipient choice script unavailable.")
			return
		var relief := Node3D.new()
		relief.name = "GreenFrontReliefChoice"
		relief.position = Vector3(-6.0,0.2,-3.0)
		relief.set_script(choice_script)
		relief.call("configure",_progression,"green_front_relief")
		add_child(relief)
		_objective_actors.append(relief)
		var guard := Node3D.new()
		guard.name = "LoyaltyGuardClinicRouteChoice"
		guard.position = Vector3(6.0,0.2,-3.0)
		guard.set_script(choice_script)
		guard.call("configure",_progression,"loyalty_guard_clinic_route")
		add_child(guard)
		_objective_actors.append(guard)
	elif mission_id == "M05C_SOLDIER_OATH":
		var choice_script := load("res://scripts/civic_inquiry_choice.gd") as Script
		if choice_script == null:
			push_error("Civic inquiry choice script unavailable.")
			return
		var support := Node3D.new()
		support.name = "SupportLawfulInquiryChoice"
		support.position = Vector3(-6.0,0.2,-3.0)
		support.set_script(choice_script)
		support.call("configure",_progression,true)
		add_child(support)
		_objective_actors.append(support)
		var decline := Node3D.new()
		decline.name = "DeclineLawfulInquiryChoice"
		decline.position = Vector3(6.0,0.2,-3.0)
		decline.set_script(choice_script)
		decline.call("configure",_progression,false)
		add_child(decline)
		_objective_actors.append(decline)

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

func _map_position_to_world(point: Vector2) -> Vector3:
	var row_float := clampf(point.y*4.0,0.0,119.999)
	var col_float := clampf(point.x*4.0,0.0,119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var height := 950.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(point.x*1000.0-15000.0,height,15000.0-point.y*1000.0)
