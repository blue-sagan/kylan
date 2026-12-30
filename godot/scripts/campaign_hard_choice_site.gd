extends Node3D
class_name KylanHardChoiceCampaignSite

const MISSION_ID := "M04_SPLIT_FREQUENCY"
const DEPLOY_MAP_POSITION := Vector2(19.125,14.125)
const SITE_MAP_POSITION := Vector2(19.125,14.125)
const DEPLOY_YAW := -0.28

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
	name = "HardChoiceCampaignSite"
	visible = false
	_build_safehouse()
	_build_broadcast_hill()
	_build_contacts_and_lead()
	_build_branch_interactions()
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
	if not is_instance_valid(_world): return "5:7"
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

func _on_mission_completed(mission_id: String,branch: String) -> void:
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
	print("The Hard Choice resolved on branch ",branch,". Evidence chain protected.")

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

func _build_safehouse() -> void:
	var safehouse := Node3D.new()
	safehouse.name = "MawinguSafehouse"
	add_child(safehouse)
	_add_box(safehouse,"SafehouseShell",Vector3(18.0,4.5,13.0),Vector3(0.0,2.25,0.0),Color(0.42,0.39,0.32))
	_add_box(safehouse,"SafehouseRoof",Vector3(18.8,0.25,13.8),Vector3(0.0,4.6,0.0),Color(0.16,0.19,0.18))
	_add_box(safehouse,"FrontDoor",Vector3(1.4,2.5,0.12),Vector3(0.0,1.25,6.56),Color(0.12,0.15,0.14))
	_add_box(safehouse,"WindowLeft",Vector3(2.4,1.2,0.12),Vector3(-5.0,2.5,6.56),Color(0.08,0.18,0.22))
	_add_box(safehouse,"WindowRight",Vector3(2.4,1.2,0.12),Vector3(5.0,2.5,6.56),Color(0.08,0.18,0.22))
	_add_box(safehouse,"OperationsTable",Vector3(5.0,0.8,2.0),Vector3(0.0,0.8,-1.0),Color(0.23,0.2,0.15))
	_add_box(safehouse,"RadioRack",Vector3(2.0,2.0,0.8),Vector3(-6.0,1.0,-3.0),Color(0.16,0.21,0.23))

func _build_broadcast_hill() -> void:
	var hill := Node3D.new()
	hill.name = "BroadcastHill"
	hill.position = Vector3(18.0,0.0,-12.0)
	_add_box(hill,"BroadcastMast",Vector3(0.24,15.0,0.24),Vector3(0.0,7.5,0.0),Color(0.18,0.22,0.22))
	_add_box(hill,"AntennaCrossbar",Vector3(5.0,0.18,0.18),Vector3(0.0,11.0,0.0),Color(0.22,0.25,0.25))
	_add_box(hill,"SignalDish",Vector3(1.6,0.2,1.6),Vector3(0.0,12.5,0.0),Color(0.55,0.57,0.52))
	add_child(hill)

func _build_contacts_and_lead() -> void:
	var lead := Node3D.new()
	lead.name = "Quarry9LeadBoard"
	lead.position = Vector3(-14.0,0.2,10.0)
	_add_box(lead,"QuarryMapBoard",Vector3(3.2,2.2,0.2),Vector3(0.0,1.1,0.0),Color(0.34,0.38,0.3))
	var lead_label := Label3D.new()
	lead_label.text = "QUARRY 9 // TRANSFER LEAD"
	lead_label.font_size = 18
	lead_label.pixel_size = 0.007
	lead_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lead_label.position.y = 2.5
	lead.add_child(lead_label)
	add_child(lead)
	var tariq := Node3D.new()
	tariq.name = "TariqContact"
	tariq.position = Vector3(4.0,0.0,3.0)
	_add_box(tariq,"RangerUniform",Vector3(0.75,1.45,0.4),Vector3(0.0,0.95,0.0),Color(0.2,0.29,0.21))
	var tariq_label := Label3D.new()
	tariq_label.text = "TARIQ // RADIO NETWORK"
	tariq_label.font_size = 18
	tariq_label.pixel_size = 0.007
	tariq_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tariq_label.position.y = 2.2
	tariq.add_child(tariq_label)
	add_child(tariq)
	var kc := Node3D.new()
	kc.name = "KCAssistContact"
	kc.position = Vector3(-4.0,0.0,3.0)
	_add_box(kc,"EncryptedRadio",Vector3(1.1,1.3,0.4),Vector3(0.0,0.8,0.0),Color(0.14,0.19,0.22))
	var kc_label := Label3D.new()
	kc_label.text = "K.C. // SECURE FIELD LINK"
	kc_label.font_size = 18
	kc_label.pixel_size = 0.007
	kc_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kc_label.position.y = 1.9
	kc.add_child(kc_label)
	add_child(kc)

func _build_branch_interactions() -> void:
	var branch_script := load("res://scripts/hard_choice_branch_interactable.gd") as Script
	var objective_script := load("res://scripts/hard_choice_selected_objective.gd") as Script
	var vault_script := load("res://scripts/hard_choice_evidence_vault.gd") as Script
	if branch_script == null or objective_script == null or vault_script == null:
		push_error("M04 branch, selected objective or evidence vault script unavailable.")
		return
	var rescue_choice := Node3D.new()
	rescue_choice.name = "RescueAminaFirstChoice"
	rescue_choice.position = Vector3(-5.0,0.2,-5.0)
	rescue_choice.set_script(branch_script)
	rescue_choice.call("configure",_progression,"A")
	add_child(rescue_choice)
	_objective_actors.append(rescue_choice)
	var broadcast_choice := Node3D.new()
	broadcast_choice.name = "ProtectBroadcastFirstChoice"
	broadcast_choice.position = Vector3(5.0,0.2,-5.0)
	broadcast_choice.set_script(branch_script)
	broadcast_choice.call("configure",_progression,"B")
	add_child(broadcast_choice)
	_objective_actors.append(broadcast_choice)
	var amina := Node3D.new()
	amina.name = "AminaTransferConsole"
	amina.position = Vector3(-5.0,0.2,2.0)
	amina.set_script(objective_script)
	amina.call("configure",_progression,"A")
	add_child(amina)
	_objective_actors.append(amina)
	var tariq := Node3D.new()
	tariq.name = "TariqBroadcastConsole"
	tariq.position = Vector3(5.0,0.2,2.0)
	tariq.set_script(objective_script)
	tariq.call("configure",_progression,"B")
	add_child(tariq)
	_objective_actors.append(tariq)
	var vault := Node3D.new()
	vault.name = "EvidenceChainVault"
	vault.position = Vector3(0.0,0.2,10.0)
	vault.set_script(vault_script)
	vault.call("configure",_progression)
	add_child(vault)
	_objective_actors.append(vault)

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
	var height := 1100.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(map_position.x*1000.0-15000.0,height,15000.0-map_position.y*1000.0)
