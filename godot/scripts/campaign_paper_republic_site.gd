extends Node3D
class_name KylanPaperRepublicCampaignSite

const MISSION_ID := "M04A_MISSING_VOTES"
const DEPLOY_MAP_POSITION := Vector2(19.125,15.375)
const SITE_MAP_POSITION := Vector2(19.125,15.375)
const DEPLOY_YAW := 0.62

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
	name = "PaperRepublicCampaignSite"
	visible = false
	_build_records_annex()
	_build_press_equipment()
	_build_characters()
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
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3.UP

func get_deployment_yaw() -> float:
	return DEPLOY_YAW

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world):
		return "6:7"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world):
		return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty():
		return "unknown"
	var row := clampi(floori(map_position.y*4.0),0,raster.size()-1)
	var col := clampi(floori(map_position.x*4.0),0,raster[row].size()-1)
	return str(raster[row][col])

func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != MISSION_ID:
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()

func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == MISSION_ID and str(_progression.get("progression_state")) in ["active","failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid",false)):
			_home_position = saved_return.get("position",_home_position)
			_home_yaw = float(saved_return.get("yaw",_home_yaw))
		_activate_site()
		if is_instance_valid(_clerk) and bool(_progression.call("get_mission_choice",MISSION_ID,"clerk_protection_started",false)) and not bool(_progression.call("get_mission_choice",MISSION_ID,"clerk_protected",false)):
			_clerk.call("begin_following",_player)
		else:
			if is_instance_valid(_clerk):
				_clerk.call("stop_following")
	else:
		_deactivate_site()

func _on_mission_started(mission_id: String) -> void:
	if mission_id == MISSION_ID:
		_sync_site_state()

func _on_mission_completed(mission_id: String, _branch: String) -> void:
	if mission_id != MISSION_ID:
		return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0,_home_yaw,0.0)
		_player.velocity = Vector3.ZERO
	if is_instance_valid(_clerk):
		_clerk.call("stop_following")
		_clerk.reparent(_world,true)
		_clerk.global_position = _map_position_to_world(SITE_MAP_POSITION) + Vector3(28.0,0.0,-8.0)
		_clerk.add_to_group("protected_witnesses")
		_clerk.add_to_group("campaign_contacts")
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city):
			city.call("update_streaming",_player.global_position,1)
	print("Paper Republic complete. The independent parliamentary record copies are with Amara.")

func _activate_site() -> void:
	if _site_active:
		return
	_site_active = true
	visible = true
	_set_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position if is_instance_valid(_player) else position)

func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_collisions_enabled(false)
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)

func _set_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if actor == _clerk and is_instance_valid(_clerk) and _clerk.get_parent() != self:
			continue
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled",enabled)

func _build_records_annex() -> void:
	var annex := Node3D.new()
	annex.name = "MawinguCivicRecordsAnnex"
	add_child(annex)
	_add_box(annex,"CivicAnnexWalls",Vector3(26.0,5.0,15.0),Vector3(0.0,2.5,0.0),Color(0.43,0.42,0.37))
	_add_box(annex,"FlatConcreteRoof",Vector3(27.0,0.32,16.0),Vector3(0.0,5.16,0.0),Color(0.2,0.22,0.21))
	_add_box(annex,"MainEntrance",Vector3(2.0,2.8,0.16),Vector3(0.0,1.4,7.58),Color(0.13,0.16,0.15))
	_add_box(annex,"WestWindow",Vector3(3.0,1.3,0.12),Vector3(-8.0,2.7,7.58),Color(0.08,0.17,0.2))
	_add_box(annex,"EastWindow",Vector3(3.0,1.3,0.12),Vector3(8.0,2.7,7.58),Color(0.08,0.17,0.2))
	_add_box(annex,"OfficialSealPanel",Vector3(3.2,1.5,0.12),Vector3(0.0,4.0,7.58),Color(0.16,0.25,0.27))
	var cabinet := Node3D.new()
	cabinet.name = "ParliamentaryRecordCabinet"
	cabinet.position = Vector3(0.0,0.0,-3.0)
	_add_box(cabinet,"CabinetBody",Vector3(4.5,2.7,1.2),Vector3(0.0,1.35,0.0),Color(0.24,0.27,0.27))
	_add_box(cabinet,"CabinetDoorLeft",Vector3(2.15,2.45,0.08),Vector3(-1.08,1.35,0.64),Color(0.34,0.36,0.34))
	_add_box(cabinet,"CabinetDoorRight",Vector3(2.15,2.45,0.08),Vector3(1.08,1.35,0.64),Color(0.34,0.36,0.34))
	annex.add_child(cabinet)
	var notice := Node3D.new()
	notice.name = "PublicNoticeArchive"
	notice.position = Vector3(-18.0,0.0,12.0)
	_add_box(notice,"NoticeBoard",Vector3(4.8,3.2,0.24),Vector3(0.0,1.6,0.0),Color(0.31,0.28,0.21))
	for index in range(4):
		_add_box(notice,"PostedNotice_%d" % index,Vector3(0.8,1.0,0.08),Vector3(-1.5+float(index)*1.0,1.7,0.18),Color(0.74,0.68,0.51))
	add_child(notice)

func _build_press_equipment() -> void:
	var press := Node3D.new()
	press.name = "BikoPressEquipment"
	press.position = Vector3(-20.0,0.0,-10.0)
	_add_box(press,"PrintingPressBase",Vector3(5.0,1.2,3.0),Vector3(0.0,0.6,0.0),Color(0.18,0.22,0.24))
	_add_box(press,"PressRoller",Vector3(3.8,0.9,1.1),Vector3(0.0,1.65,0.0),Color(0.37,0.39,0.37))
	_add_box(press,"PaperTray",Vector3(3.0,0.16,2.0),Vector3(0.0,2.1,1.5),Color(0.72,0.68,0.55))
	_add_box(press,"PortableRecorder",Vector3(0.9,0.45,0.5),Vector3(3.2,1.1,-0.7),Color(0.12,0.18,0.2))
	var label := Label3D.new()
	label.text = "BIKO — INDEPENDENT PRESS"
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0,3.0,0.0)
	label.outline_size = 5
	press.add_child(label)
	add_child(press)

func _build_characters() -> void:
	var clerk_script := load("res://scripts/mawingu_records_clerk_contact.gd") as Script
	if clerk_script == null:
		push_error("M04A records clerk script unavailable.")
		return
	_clerk = CharacterBody3D.new()
	_clerk.name = "RecordsClerk"
	_clerk.position = Vector3(-2.0,0.0,-15.0)
	_clerk.set_script(clerk_script)
	_clerk.call("configure",_progression)
	add_child(_clerk)
	_objective_actors.append(_clerk)
	var amara_office := Node3D.new()
	amara_office.name = "AmaraLegalAidOffice"
	amara_office.position = Vector3(23.0,0.0,9.0)
	_add_box(amara_office,"OfficeWalls",Vector3(10.0,3.4,8.0),Vector3(0.0,1.7,0.0),Color(0.48,0.43,0.34))
	_add_box(amara_office,"OfficeRoof",Vector3(10.8,0.24,8.8),Vector3(0.0,3.52,0.0),Color(0.18,0.22,0.2))
	_add_box(amara_office,"OfficeDoor",Vector3(1.1,2.2,0.12),Vector3(0.0,1.1,4.08),Color(0.15,0.16,0.14))
	var amara_label := Label3D.new()
	amara_label.text = "AMARA DUBE — INDEPENDENT LEGAL AID"
	amara_label.font_size = 18
	amara_label.pixel_size = 0.007
	amara_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	amara_label.position.y = 4.0
	amara_label.outline_size = 5
	amara_office.add_child(amara_label)
	add_child(amara_office)

func _build_objective_interactions() -> void:
	var record_script := load("res://scripts/parliament_record_copy_interactable.gd") as Script
	var route_script := load("res://scripts/clerk_safe_route_interactable.gd") as Script
	var amara_script := load("res://scripts/amara_records_delivery_desk.gd") as Script
	if record_script == null or route_script == null or amara_script == null:
		push_error("M04A record-copy, safe-route or Amara delivery script unavailable.")
		return
	var copy_a := Node3D.new()
	copy_a.name = "IndependentRecordCopyA"
	copy_a.position = Vector3(-7.0,0.2,2.0)
	copy_a.set_script(record_script)
	copy_a.call("configure",_progression,"copy_a")
	add_child(copy_a)
	_objective_actors.append(copy_a)
	var copy_b := Node3D.new()
	copy_b.name = "IndependentRecordCopyB"
	copy_b.position = Vector3(7.0,0.2,2.0)
	copy_b.set_script(record_script)
	copy_b.call("configure",_progression,"copy_b")
	add_child(copy_b)
	_objective_actors.append(copy_b)
	var safe_route := Node3D.new()
	safe_route.name = "ClerkSafeRoute"
	safe_route.position = Vector3(0.0,0.2,-29.0)
	safe_route.set_script(route_script)
	safe_route.call("configure",_progression,_clerk)
	add_child(safe_route)
	_objective_actors.append(safe_route)
	var delivery := Node3D.new()
	delivery.name = "AmaraDeliveryDesk"
	delivery.position = Vector3(23.0,0.2,9.0)
	delivery.set_script(amara_script)
	delivery.call("configure",_progression)
	add_child(delivery)
	_objective_actors.append(delivery)

func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color) -> MeshInstance3D:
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
