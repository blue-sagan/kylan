extends Node3D
class_name KylanLastTransmissionCampaignSite

const MISSION_ID := "M04D_THE_LAST_TRANSMISSION"
const DEPLOY_MAP_POSITION := Vector2(18.875,4.125)
const SITE_MAP_POSITION := Vector2(18.875,4.125)
const DEPLOY_YAW := 0.72

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []
var _amina_archive: Node3D
var _amina_rescue: Node3D

func configure(world: Node3D,progression: Node,player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "LastTransmissionCampaignSite"
	visible = false
	_build_lake_kivo_service_site()
	_build_dam_and_annex()
	_build_contacts()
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
	if not is_instance_valid(_world): return "1:7"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords",position)
	return "%d:%d" % [chunk.y,chunk.x]

func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world): return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty(): return "unknown"
	var row := clampi(floori(map_position.y*4.0),0,raster.size()-1)
	var col := clampi(floori(map_position.x*4.0),0,raster[row].size()-1)
	return str(raster[row][col])

func get_river_mask_at_map_position(map_position: Vector2) -> bool:
	if not is_instance_valid(_world): return false
	var raster: Array = _world.get("river_mask")
	if raster.is_empty(): return false
	var row := clampi(floori(map_position.y*4.0),0,raster.size()-1)
	var col := clampi(floori(map_position.x*4.0),0,raster[row].size()-1)
	return bool(raster[row][col])

func get_lake_name_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world): return ""
	var lakes: Array = _world.get("lakes")
	for lake_value in lakes:
		if typeof(lake_value) != TYPE_DICTIONARY: continue
		var lake: Dictionary = lake_value
		var center: Array = lake.get("center_km",[])
		var radii: Array = lake.get("radii_km",[])
		if center.size() != 2 or radii.size() != 2: continue
		var dx := (map_position.x-float(center[0]))/maxf(float(radii[0]),0.01)
		var dy := (map_position.y-float(center[1]))/maxf(float(radii[1]),0.01)
		if dx*dx+dy*dy <= 1.5*1.5:
			return str(lake.get("name",""))
	return ""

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
		_configure_amina_route()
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
	print("Amina's testimony and dam evidence secured. Essential-service safeguards agreed.")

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

func _configure_amina_route() -> void:
	if not is_instance_valid(_progression): return
	var already_saved := bool(_progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_saved",false))
	if is_instance_valid(_amina_archive):
		_amina_archive.visible = already_saved
		_amina_archive.call("set_interaction_enabled",already_saved and _site_active)
	if is_instance_valid(_amina_rescue):
		_amina_rescue.visible = not already_saved
		_amina_rescue.call("set_interaction_enabled",not already_saved and _site_active)

func _build_lake_kivo_service_site() -> void:
	var lake := Node3D.new()
	lake.name = "LakeKivoServiceSite"
	add_child(lake)
	var water := MeshInstance3D.new()
	water.name = "ReservoirWaterSurface"
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(68.0,42.0)
	water.mesh = water_mesh
	water.position = Vector3(0.0,0.35,-23.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08,0.26,0.34,0.78)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.24
	water.material_override = water_material
	lake.add_child(water)
	_add_box(lake,"ServiceJetty",Vector3(18.0,0.5,3.0),Vector3(-5.0,0.4,-4.0),Color(0.28,0.23,0.16))
	_add_box(lake,"PumpHousing",Vector3(5.0,3.2,4.0),Vector3(25.0,1.6,-15.0),Color(0.32,0.37,0.34))

func _build_dam_and_annex() -> void:
	var dam := Node3D.new()
	dam.name = "KivalaDamSpillway"
	dam.position = Vector3(0.0,0.0,-3.0)
	_add_box(dam,"ConcreteSpillway",Vector3(64.0,7.0,5.0),Vector3(0.0,3.5,0.0),Color(0.42,0.43,0.4))
	for index in range(5):
		_add_box(dam,"Gate_%d" % index,Vector3(1.2,5.0,0.25),Vector3(-25.0+float(index)*12.5,4.0,2.65),Color(0.15,0.19,0.2))
	add_child(dam)
	var annex := Node3D.new()
	annex.name = "TanaKivalaEngineeringAnnex"
	annex.position = Vector3(-25.0,0.0,15.0)
	_add_box(annex,"EngineeringBuilding",Vector3(18.0,4.2,11.0),Vector3(0.0,2.1,0.0),Color(0.47,0.45,0.37))
	_add_box(annex,"EngineeringRoof",Vector3(18.8,0.25,11.8),Vector3(0.0,4.35,0.0),Color(0.18,0.22,0.2))
	_add_box(annex,"AnnexDoor",Vector3(1.2,2.3,0.12),Vector3(0.0,1.15,5.56),Color(0.14,0.18,0.17))
	add_child(annex)

func _build_contacts() -> void:
	var elias := Node3D.new()
	elias.name = "DrEliasMbeki"
	elias.position = Vector3(-18.0,0.0,18.0)
	_add_box(elias,"EliasLabCoat",Vector3(0.75,1.5,0.42),Vector3(0.0,0.95,0.0),Color(0.68,0.69,0.64))
	var elias_label := Label3D.new()
	elias_label.text = "DR. ELIAS MBEKI"
	elias_label.font_size = 19
	elias_label.pixel_size = 0.007
	elias_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	elias_label.position.y = 2.25
	elias.add_child(elias_label)
	add_child(elias)
	var kc := Node3D.new()
	kc.name = "KCFieldLink"
	kc.position = Vector3(-8.0,0.0,18.0)
	_add_box(kc,"EncryptedRadio",Vector3(1.1,1.3,0.4),Vector3(0.0,0.8,0.0),Color(0.14,0.19,0.22))
	var kc_label := Label3D.new()
	kc_label.text = "K.C. // SECURE FIELD LINK"
	kc_label.font_size = 18
	kc_label.pixel_size = 0.007
	kc_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kc_label.position.y = 1.9
	kc.add_child(kc_label)
	add_child(kc)

func _build_interactions() -> void:
	var amina_script := load("res://scripts/last_transmission_amina_interactable.gd") as Script
	var vault_script := load("res://scripts/dam_evidence_vault.gd") as Script
	var safeguards_script := load("res://scripts/essential_services_safeguards_console.gd") as Script
	if amina_script == null or vault_script == null or safeguards_script == null:
		push_error("M04D Amina, dam evidence or safeguards script unavailable.")
		return
	_amina_archive = Node3D.new()
	_amina_archive.name = "AminaEngineeringArchive"
	_amina_archive.position = Vector3(-18.0,0.2,5.0)
	_amina_archive.set_script(amina_script)
	_amina_archive.call("configure",_progression,"archive")
	add_child(_amina_archive)
	_objective_actors.append(_amina_archive)
	_amina_rescue = Node3D.new()
	_amina_rescue.name = "AminaRescueTrail"
	_amina_rescue.position = Vector3(18.0,0.2,5.0)
	_amina_rescue.set_script(amina_script)
	_amina_rescue.call("configure",_progression,"rescue")
	add_child(_amina_rescue)
	_objective_actors.append(_amina_rescue)
	var vault := Node3D.new()
	vault.name = "DamEvidenceVault"
	vault.position = Vector3(0.0,0.2,12.0)
	vault.set_script(vault_script)
	vault.call("configure",_progression)
	add_child(vault)
	_objective_actors.append(vault)
	var safeguards := Node3D.new()
	safeguards.name = "EssentialServicesSafeguardsConsole"
	safeguards.position = Vector3(12.0,0.2,18.0)
	safeguards.set_script(safeguards_script)
	safeguards.call("configure",_progression)
	add_child(safeguards)
	_objective_actors.append(safeguards)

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
	var height := 950.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(map_position.x*1000.0-15000.0,height,15000.0-map_position.y*1000.0)
