extends Node3D
class_name KylanGhost2021CampaignSite

const MISSION_ID := "M03_FATHERS_LEDGER"
const DEPLOY_MAP_POSITION := Vector2(20.875,21.125)
const SITE_MAP_POSITION := Vector2(20.875,21.125)
const DEPLOY_YAW := -0.62

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []
var _kc: CharacterBody3D

func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "Ghost2021CampaignSite"
	visible = false
	_build_rail_depot()
	_build_archive_and_journal()
	_build_contacts_and_officers()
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
		return "8:8"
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
		if is_instance_valid(_kc) and bool(_progression.call("get_mission_choice",MISSION_ID,"kc_transfer_discrepancy_verified",false)):
			_kc.call("begin_following",_player)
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
	if is_instance_valid(_kc) and _kc.has_method("promote_to_companion"):
		_kc.call("promote_to_companion",_world,_player)
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city): city.call("update_streaming",_player.global_position,1)
	print("Samuel's 2021 field journal recovered. Wanyaga rail-depot evidence secured.")

func _activate_site() -> void:
	if _site_active: return
	_adopt_persistent_kc_contact()
	if is_instance_valid(_kc):
		if not _objective_actors.has(_kc):
			_objective_actors.append(_kc)
		if _kc.has_method("set_interaction_enabled"):
			_kc.call("set_interaction_enabled",true)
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

func _adopt_persistent_kc_contact() -> void:
	if not is_instance_valid(_world): return
	for candidate in get_tree().get_nodes_in_group("campaign_companions"):
		if candidate == _kc or not candidate is CharacterBody3D:
			continue
		if is_instance_valid(_kc) and _kc.get_parent() == self:
			remove_child(_kc)
			_kc.queue_free()
		_kc = candidate as CharacterBody3D
		_kc.name = "KCFieldContact"
		_kc.reparent(self,true)
		_kc.global_position = global_position + Vector3(-5.0,0.0,-4.0)
		if _kc.has_method("set_interaction_enabled"):
			_kc.call("set_interaction_enabled",true)
		return

func _set_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if actor == _kc and is_instance_valid(_kc) and _kc.get_parent() != self:
			continue
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled",enabled)

func _on_journal_completed(mission_id: String, objective_index: int) -> void:
	if mission_id == MISSION_ID and objective_index == 1:
		_progression.call("record_mission_choice",MISSION_ID,"samuel_journal_recovered",true)

func _build_rail_depot() -> void:
	var depot := Node3D.new()
	depot.name = "SolisPlateauRailDepot"
	add_child(depot)
	_add_box(depot,"RailDepotOffice",Vector3(14.0,4.2,9.0),Vector3(-12.0,2.1,0.0),Color(0.47,0.43,0.35))
	_add_box(depot,"OfficeRoof",Vector3(14.8,0.3,9.8),Vector3(-12.0,4.35,0.0),Color(0.19,0.22,0.2))
	_add_box(depot,"LoadingPlatform",Vector3(52.0,0.65,7.0),Vector3(4.0,0.32,4.0),Color(0.35,0.34,0.3))
	var rail_line := Node3D.new()
	rail_line.name = "WanyagaRailLine"
	depot.add_child(rail_line)
	_add_box(rail_line,"RailLeft",Vector3(95.0,0.18,0.22),Vector3(0.0,0.18,-1.0),Color(0.12,0.13,0.14))
	_add_box(rail_line,"RailRight",Vector3(95.0,0.18,0.22),Vector3(0.0,0.18,1.0),Color(0.12,0.13,0.14))
	for index in range(22):
		_add_box(rail_line,"Sleeper_%02d" % index,Vector3(0.24,0.16,3.3),Vector3(-44.0+float(index)*4.2,0.08,0.0),Color(0.23,0.17,0.11))
	var wagon := Node3D.new()
	wagon.name = "FreightWagon"
	wagon.position = Vector3(18.0,0.0,0.0)
	depot.add_child(wagon)
	_add_box(wagon,"WagonChassis",Vector3(12.0,1.1,3.0),Vector3(0.0,1.3,0.0),Color(0.25,0.3,0.29))
	_add_box(wagon,"CargoContainer",Vector3(10.8,3.2,2.7),Vector3(0.0,3.4,0.0),Color(0.36,0.4,0.37))
	for wheel_index in range(4):
		var wheel := MeshInstance3D.new()
		wheel.name = "WagonWheel_%d" % wheel_index
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.48
		cylinder.bottom_radius = 0.48
		cylinder.height = 0.22
		wheel.mesh = cylinder
		wheel.position = Vector3(-4.0 if wheel_index < 2 else 4.0,0.62,-1.45 if wheel_index % 2 == 0 else 1.45)
		wheel.rotation_degrees.z = 90.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.08,0.08,0.08)
		wheel.material_override = mat
		wagon.add_child(wheel)

func _build_archive_and_journal() -> void:
	var archive_script := load("res://scripts/ghost_2021_archive_interactable.gd") as Script
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	if archive_script == null or objective_script == null:
		push_error("M03 archive or objective script unavailable.")
		return
	var archive := Node3D.new()
	archive.name = "RailSurveyArchive"
	archive.position = Vector3(-12.0,0.2,0.0)
	archive.set_script(archive_script)
	archive.call("configure",_progression)
	add_child(archive)
	_objective_actors.append(archive)
	var journal := Node3D.new()
	journal.name = "SamuelFieldJournal"
	journal.position = Vector3(12.0,0.2,0.0)
	journal.set_script(objective_script)
	journal.call("configure",_progression,MISSION_ID,1,"Recover Samuel's 2021 field journal")
	add_child(journal)
	journal.connect("objective_completed",_on_journal_completed)
	_objective_actors.append(journal)

func _build_contacts_and_officers() -> void:
	var kc_script := load("res://scripts/kc_companion_contact.gd") as Script
	var choice_script := load("res://scripts/ghost_2021_officer_choice.gd") as Script
	if kc_script == null or choice_script == null:
		push_error("M03 K.C. contact or officer choice script unavailable.")
		return
	_kc = CharacterBody3D.new()
	_kc.name = "KCFieldContact"
	_kc.position = Vector3(-5.0,0.0,-4.0)
	_kc.set_script(kc_script)
	_kc.call("configure",_progression)
	add_child(_kc)
	_objective_actors.append(_kc)
	var grace := Node3D.new()
	grace.name = "ColonelGraceOduor"
	grace.position = Vector3(5.0,0.0,9.0)
	_add_box(grace,"GraceUniform",Vector3(0.75,1.45,0.4),Vector3(0.0,0.95,0.0),Color(0.17,0.21,0.25))
	var grace_label := Label3D.new()
	grace_label.text = "COLONEL GRACE ODUOR"
	grace_label.font_size = 20
	grace_label.pixel_size = 0.007
	grace_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	grace_label.position.y = 2.3
	grace.add_child(grace_label)
	add_child(grace)
	var officers := Node3D.new()
	officers.name = "DetainedOfficers"
	officers.position = Vector3(9.0,0.0,11.0)
	add_child(officers)
	for index in range(2):
		var officer := MeshInstance3D.new()
		officer.name = "DetainedOfficer_%d" % index
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.3
		capsule.height = 1.7
		officer.mesh = capsule
		officer.position = Vector3(float(index)*1.2,0.9,0.0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.32,0.34,0.31)
		officer.material_override = material
		officers.add_child(officer)
	var release := Node3D.new()
	release.name = "OfficerReleaseChoice"
	release.position = Vector3(4.0,0.2,12.0)
	release.set_script(choice_script)
	release.call("configure",_progression,"release")
	add_child(release)
	_objective_actors.append(release)
	var review := Node3D.new()
	review.name = "OfficerFormalReviewChoice"
	review.position = Vector3(8.0,0.2,12.0)
	review.set_script(choice_script)
	review.call("configure",_progression,"formal_review")
	add_child(review)
	_objective_actors.append(review)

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
