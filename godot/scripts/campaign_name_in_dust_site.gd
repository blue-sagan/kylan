extends Node3D
class_name KylanNameInDustCampaignSite

const MISSION_ID := "M03A_THE_WITNESS"
const DEPLOY_MAP_POSITION := Vector2(15.75,20.125)
const SITE_MAP_POSITION := Vector2(15.75,20.125)
const DEPLOY_YAW := 0.45

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []
var _clerk: CharacterBody3D

func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "NameInDustCampaignSite"
	visible = false
	_build_settlement()
	_build_clerk_and_contacts()
	_build_evidence_interactions()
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
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3.UP

func get_deployment_yaw() -> float:
	return DEPLOY_YAW

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world): return "8:6"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world): return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty(): return "unknown"
	var row := clampi(floori(map_position.y*4.0),0,raster.size()-1)
	var col := clampi(floori(map_position.x*4.0),0,raster[row].size()-1)
	return str(raster[row][col])

func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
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
		if is_instance_valid(_clerk) and bool(_progression.call("get_mission_choice",MISSION_ID,"witness_protected",false)):
			_clerk.call("begin_following",_player)
	else:
		_deactivate_site()

func _on_mission_started(mission_id: String) -> void:
	if mission_id == MISSION_ID: _sync_site_state()

func _on_mission_completed(mission_id: String, _branch: String) -> void:
	if mission_id != MISSION_ID: return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0,_home_yaw,0.0)
		_player.velocity = Vector3.ZERO
	if is_instance_valid(_clerk):
		if bool(_progression.call("get_mission_choice",MISSION_ID,"witness_protected",false)):
			_clerk.call("stop_following")
			_clerk.reparent(_world,true)
			_clerk.global_position = _map_position_to_world(SITE_MAP_POSITION) + Vector3(9.0,0.0,9.0)
			_clerk.add_to_group("protected_witnesses")
		else:
			_clerk.call("set_withdrawn",true)
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city): city.call("update_streaming",_player.global_position,1)
	print("The clerk's testimony is secured with legal aid.")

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

func _on_objective_completed(mission_id: String, objective_index: int) -> void:
	if mission_id == MISSION_ID and objective_index == 0:
		_progression.call("record_mission_choice",MISSION_ID,"clerk_located",true)

func _build_settlement() -> void:
	var settlement := Node3D.new()
	settlement.name = "WanyagaWorkersSettlement"
	add_child(settlement)
	var accommodation := Node3D.new()
	accommodation.name = "WorkerAccommodation"
	settlement.add_child(accommodation)
	for index in range(3):
		var unit := Node3D.new()
		unit.name = "PrefabricatedWorkerUnit_%d" % index
		unit.position = Vector3(float(index-1)*13.0,0.0,-7.0)
		accommodation.add_child(unit)
		_add_box(unit,"MasonryBase",Vector3(8.0,2.8,5.0),Vector3(0.0,1.4,0.0),Color(0.47,0.4,0.31))
		_add_box(unit,"CorrugatedRoof",Vector3(8.6,0.22,5.6),Vector3(0.0,2.95,0.0),Color(0.21,0.24,0.22))
		_add_box(unit,"Door",Vector3(1.0,2.0,0.12),Vector3(0.0,1.0,2.56),Color(0.17,0.13,0.1))
	var cache := Node3D.new()
	cache.name = "ClerkDocumentCache"
	cache.position = Vector3(-13.0,0.0,8.0)
	settlement.add_child(cache)
	_add_box(cache,"WeatherproofCabinet",Vector3(2.0,2.2,1.0),Vector3(0.0,1.1,0.0),Color(0.3,0.32,0.29))
	_add_box(cache,"CabinetLabel",Vector3(1.3,0.25,0.08),Vector3(0.0,1.5,0.55),Color(0.72,0.63,0.38))
	var tank := MeshInstance3D.new()
	tank.name = "WaterTank"
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 1.2
	tank_mesh.bottom_radius = 1.2
	tank_mesh.height = 3.4
	tank.mesh = tank_mesh
	tank.position = Vector3(25.0,1.7,-12.0)
	var tank_mat := StandardMaterial3D.new()
	tank_mat.albedo_color = Color(0.2,0.33,0.39)
	tank.material_override = tank_mat
	settlement.add_child(tank)
	var clinic := Node3D.new()
	clinic.name = "ClinicShelter"
	clinic.position = Vector3(19.0,0.0,12.0)
	_add_box(clinic,"ClinicWalls",Vector3(8.0,2.8,6.0),Vector3(0.0,1.4,0.0),Color(0.72,0.69,0.58))
	_add_box(clinic,"ClinicCanopy",Vector3(9.0,0.2,7.0),Vector3(0.0,3.0,0.0),Color(0.22,0.31,0.29))
	settlement.add_child(clinic)

func _build_clerk_and_contacts() -> void:
	var witness_script := load("res://scripts/witness_escort_contact.gd") as Script
	if witness_script == null:
		push_error("M03A witness escort script unavailable.")
		return
	_clerk = CharacterBody3D.new()
	_clerk.name = "FormerRecordsClerk"
	_clerk.position = Vector3(0.0,0.0,-5.0)
	_clerk.set_script(witness_script)
	_clerk.call("configure",_progression)
	add_child(_clerk)
	_objective_actors.append(_clerk)
	var leah := Node3D.new()
	leah.name = "LeahLegalAidContact"
	leah.position = Vector3(19.0,0.0,12.0)
	_add_box(leah,"LegalAidVest",Vector3(0.75,1.4,0.4),Vector3(0.0,0.9,0.0),Color(0.18,0.28,0.32))
	var label := Label3D.new()
	label.text = "LEAH — LEGAL AID"
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.1
	leah.add_child(label)
	add_child(leah)

func _build_evidence_interactions() -> void:
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	var choice_script := load("res://scripts/witness_protection_choice.gd") as Script
	var legal_script := load("res://scripts/legal_aid_copy_desk.gd") as Script
	if objective_script == null or choice_script == null or legal_script == null:
		push_error("M03A objective or witness-choice scripts unavailable.")
		return
	var notice := Node3D.new()
	notice.name = "ClerkNoticeBoard"
	notice.position = Vector3(-13.0,0.2,8.0)
	notice.set_script(objective_script)
	notice.call("configure",_progression,MISSION_ID,0,"Find the former records clerk")
	add_child(notice)
	notice.connect("objective_completed",_on_objective_completed)
	_objective_actors.append(notice)
	var protect := Node3D.new()
	protect.name = "WitnessProtectionChoice"
	protect.position = Vector3(5.0,0.2,7.0)
	protect.set_script(choice_script)
	protect.call("configure",_progression,_clerk,"protect")
	add_child(protect)
	_objective_actors.append(protect)
	var withdraw := Node3D.new()
	withdraw.name = "LeaveClerkUnprotectedChoice"
	withdraw.position = Vector3(10.0,0.2,7.0)
	withdraw.set_script(choice_script)
	withdraw.call("configure",_progression,_clerk,"withdraw")
	add_child(withdraw)
	_objective_actors.append(withdraw)
	var legal := Node3D.new()
	legal.name = "LegalAidCopyDesk"
	legal.position = Vector3(19.0,0.2,12.0)
	legal.set_script(legal_script)
	legal.call("configure",_progression,_clerk)
	add_child(legal)
	_objective_actors.append(legal)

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
