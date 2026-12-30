extends Node3D
class_name KylanActThreeInvestigationSite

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
	name = site_name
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
	match mission_id:
		"M04A_MISSING_VOTES": return -0.15
		"M04B_DEAD_CURRENT": return 1.2
		"M04C_BELOW_THE_LEASE": return -0.8
	return 0.0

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
	print("Act-three investigation completed: ",mission_id)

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
	match mission_id:
		"M04A_MISSING_VOTES":
			var annex := Node3D.new()
			annex.name = "MawinguCivicRecordsAnnex"
			_add_box(annex,"CivicAnnex",Vector3(18.0,4.5,12.0),Vector3.ZERO+Vector3(0.0,2.25,0.0),Color(0.49,0.45,0.36))
			_add_box(annex,"CivicAnnexRoof",Vector3(18.8,0.25,12.8),Vector3(0.0,4.6,0.0),Color(0.18,0.21,0.2))
			_add_box(annex,"VoterRollShelf",Vector3(6.0,2.3,0.8),Vector3(-5.0,1.15,-4.0),Color(0.28,0.25,0.2))
			add_child(annex)
		"M04B_DEAD_CURRENT":
			var port := Node3D.new()
			port.name = "KivoFerryPort"
			_add_box(port,"FerryDock",Vector3(28.0,0.5,4.0),Vector3(0.0,0.3,-6.0),Color(0.28,0.22,0.16))
			_add_box(port,"PortOffice",Vector3(12.0,3.8,8.0),Vector3(-12.0,1.9,3.0),Color(0.42,0.4,0.34))
			_add_box(port,"FerryHull",Vector3(14.0,1.2,4.0),Vector3(8.0,0.8,-10.0),Color(0.17,0.25,0.3))
			_add_box(port,"FerryCabin",Vector3(4.0,2.0,3.0),Vector3(8.0,2.3,-10.0),Color(0.62,0.64,0.59))
			var water := MeshInstance3D.new()
			water.name = "LakeKivoWaterSurface"
			var water_mesh := PlaneMesh.new()
			water_mesh.size = Vector2(72.0,48.0)
			water.mesh = water_mesh
			water.position = Vector3(0.0,0.12,-25.0)
			var water_material := StandardMaterial3D.new()
			water_material.albedo_color = Color(0.08,0.25,0.34,0.78)
			water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			water_material.roughness = 0.22
			water.material_override = water_material
			port.add_child(water)
			add_child(port)
		"M04C_BELOW_THE_LEASE":
			var quarry := Node3D.new()
			quarry.name = "Quarry9IndustrialBasin"
			_add_box(quarry,"LeaseOffice",Vector3(13.0,4.0,9.0),Vector3(-12.0,2.0,0.0),Color(0.42,0.39,0.32))
			_add_box(quarry,"CrusherFrame",Vector3(8.0,6.0,7.0),Vector3(13.0,3.0,-6.0),Color(0.29,0.32,0.31))
			_add_box(quarry,"ConveyorBelt",Vector3(22.0,0.5,3.0),Vector3(13.0,5.0,0.0),Color(0.18,0.21,0.2))
			_add_box(quarry,"SublevelEntrance",Vector3(6.0,4.0,0.6),Vector3(0.0,2.0,9.0),Color(0.13,0.15,0.14))
			add_child(quarry)

func _build_objectives() -> void:
	var script := load("res://scripts/act_three_objective_interactable.gd") as Script
	if script == null:
		push_error("Act-three objective interaction script unavailable.")
		return
	var definitions: Array[Dictionary] = []
	match mission_id:
		"M04A_MISSING_VOTES":
			definitions = [
				{"name":"IndependentRecordsArchive","key":"independent_records_recovered","label":"INDEPENDENT VOTER ROLLS"},
				{"name":"ClerkProtectionContact","key":"records_clerk_protected","label":"PROTECT THE RECORDS CLERK"},
				{"name":"AmaraDeliveryDesk","key":"verified_copies_delivered","label":"DELIVER VERIFIED COPIES TO AMARA"}
			]
		"M04B_DEAD_CURRENT":
			definitions = [
				{"name":"ShippingRecordTerminal","key":"shipping_record_traced","label":"TRACE SHIPPING RECORD"},
				{"name":"DamagedEquipmentLog","key":"equipment_log_recovered","label":"RECOVER DAMAGED EQUIPMENT LOG"},
				{"name":"FerryServiceControl","key":"civilian_ferry_restored","label":"RESTORE CIVILIAN FERRY"}
			]
		"M04C_BELOW_THE_LEASE":
			definitions = [
				{"name":"Quarry9LeaseArchive","key":"lease_archive_found","label":"FIND QUARRY 9 LEASE ARCHIVE"},
				{"name":"ContractChainVerifier","key":"contract_chain_verified","label":"VERIFY CONTRACT CHAIN"},
				{"name":"LegalAidPressCopyDesk","key":"legal_aid_press_copies_secured","label":"SECURE LEGAL AID AND PRESS COPIES"}
			]
	for index in range(definitions.size()):
		var definition: Dictionary = definitions[index]
		var actor := Node3D.new()
		actor.name = str(definition.name)
		actor.position = Vector3(-9.0+float(index)*9.0,0.2,7.0)
		actor.set_script(script)
		actor.call("configure",_progression,mission_id,index,str(definition.key),str(definition.label))
		add_child(actor)
		_objective_actors.append(actor)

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
	var height := 1000.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(point.x*1000.0-15000.0,height,15000.0-point.y*1000.0)
