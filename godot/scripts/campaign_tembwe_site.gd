extends Node3D
class_name KylanTembweCampaignSite

const MISSION_ID := "M02_CANOPY_FIRE"
const DEPLOY_MAP_POSITION := Vector2(11.32, 15.12)
const SITE_MAP_POSITION := Vector2(11.62, 15.12)
const SAFE_MAP_POSITION := Vector2(11.79, 15.24)
const DEPLOY_YAW := 0.34

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _fire_nodes: Array[Node3D] = []
var _fire_active: Array[bool] = [true, true]
var _objective_actors: Array[Node3D] = []
var _residents: Node3D
var _lookout: CharacterBody3D

func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "TembweCampaignSite"
	visible = false
	_build_village()
	_build_grain_store()
	_build_fire_front()
	_build_records_shelter()
	_build_red_dust_lookout()
	_build_safe_zone()
	_build_resident_group()
	_build_forest_backdrop()
	_build_village_paths()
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
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3.UP

func get_deployment_yaw() -> float:
	return DEPLOY_YAW

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world):
		return "6:4"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords", position)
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

func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != MISSION_ID:
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()

func begin_resident_evacuation(player: Node) -> bool:
	if not is_instance_valid(_residents) or not is_instance_valid(player) or player != _player:
		return false
	return bool(_residents.call("begin_following", player))

func is_escorting_residents() -> bool:
	return is_instance_valid(_residents) and bool(_residents.call("is_following"))

func are_residents_safe() -> bool:
	return is_instance_valid(_residents) and bool(_residents.call("are_at_safe_zone")) and are_all_fires_suppressed()

func finish_resident_evacuation() -> void:
	if is_instance_valid(_residents):
		_residents.call("settle_at_safe_zone")

func is_fire_active(index: int) -> bool:
	return index >= 0 and index < _fire_active.size() and _fire_active[index]

func are_all_fires_suppressed() -> bool:
	for active in _fire_active:
		if active:
			return false
	return true

func suppress_fire(index: int) -> bool:
	if not _site_active or not is_instance_valid(_progression):
		return false
	if str(_progression.get("active_mission_id")) != MISSION_ID or str(_progression.get("progression_state")) != "active" or int(_progression.get("current_objective_index")) != 0:
		return false
	if index < 0 or index >= _fire_active.size() or not _fire_active[index]:
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "fire_front_%d_suppressed" % index, true)):
		return false
	_fire_active[index] = false
	if index < _fire_nodes.size() and is_instance_valid(_fire_nodes[index]):
		var fx := _fire_nodes[index].get_node_or_null("FireFX") as Node3D
		if fx != null:
			fx.visible = false
			for particle in fx.find_children("*", "CPUParticles3D", true, false):
				(particle as CPUParticles3D).emitting = false
	return true

func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == MISSION_ID and str(_progression.get("progression_state")) in ["active", "failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid", false)):
			_home_position = saved_return.get("position", _home_position)
			_home_yaw = float(saved_return.get("yaw", _home_yaw))
		_activate_site()
		_restore_mission_state()
	else:
		_deactivate_site()

func _restore_mission_state() -> void:
	for index in range(_fire_active.size()):
		_fire_active[index] = not bool(_progression.call("get_mission_choice", MISSION_ID, "fire_front_%d_suppressed" % index, false))
		if index < _fire_nodes.size() and is_instance_valid(_fire_nodes[index]):
			var fx := _fire_nodes[index].get_node_or_null("FireFX") as Node3D
			if fx != null:
				fx.visible = _fire_active[index]
				for particle in fx.find_children("*", "CPUParticles3D", true, false):
					(particle as CPUParticles3D).emitting = _fire_active[index]
	if is_instance_valid(_residents):
		if bool(_progression.call("get_mission_choice", MISSION_ID, "residents_safe", false)):
			_residents.call("settle_at_safe_zone")
		elif bool(_progression.call("get_mission_choice", MISSION_ID, "evacuation_started", false)) and is_instance_valid(_player):
			_residents.call("resume_following", _player)

func _on_mission_started(mission_id: String) -> void:
	if mission_id == MISSION_ID:
		_sync_site_state()

func _on_mission_completed(mission_id: String, _outcome_branch: String) -> void:
	if mission_id != MISSION_ID:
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
	print("Tembwe evacuation complete. The village records and Red Dust payment trail are secured.")

func _activate_site() -> void:
	if _site_active:
		return
	_site_active = true
	visible = true
	_set_site_collisions_enabled(true)
	if is_instance_valid(_lookout):
		_lookout.set("target", _player)
		_lookout.set_physics_process(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	for index in range(_fire_nodes.size()):
		var fx := _fire_nodes[index].get_node_or_null("FireFX") as Node3D
		if fx != null:
			fx.visible = _fire_active[index]
			for particle in fx.find_children("*", "CPUParticles3D", true, false):
				(particle as CPUParticles3D).emitting = _fire_active[index]
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position if is_instance_valid(_player) else position)

func _deactivate_site() -> void:
	_site_active = false
	visible = false
	for fire_site in _fire_nodes:
		if is_instance_valid(fire_site):
			var fx := fire_site.get_node_or_null("FireFX") as Node3D
			if fx != null:
				fx.visible = false
				for particle in fx.find_children("*", "CPUParticles3D", true, false):
					(particle as CPUParticles3D).emitting = false
	_set_site_collisions_enabled(false)
	if is_instance_valid(_lookout):
		_lookout.set("target", null)
		_lookout.set_physics_process(false)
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
	var height := 1500.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset", row, col, col_float - float(col), row_float - float(row)))
	return Vector3(map_position.x * 1000.0 - 15000.0, height, 15000.0 - map_position.y * 1000.0)

func _local_map_position(map_position: Vector2) -> Vector3:
	return _map_position_to_world(map_position) - _map_position_to_world(SITE_MAP_POSITION)

func _build_village() -> void:
	var village := Node3D.new()
	village.name = "TembweVillage"
	add_child(village)
	var school_position := _local_map_position(Vector2(11.45,14.96))
	_add_box(village,"CommunitySchool",Vector3(8.0,3.0,6.0),school_position,Color(0.55,0.43,0.29))
	_add_box(village,"SchoolRoof",Vector3(8.5,0.25,6.5),school_position+Vector3(0.0,3.05,0.0),Color(0.22,0.24,0.19))
	_add_box(village,"SchoolDoor",Vector3(1.3,2.25,0.12),school_position+Vector3(0.0,1.12,3.08),Color(0.18,0.16,0.12))
	_add_box(village,"SchoolWindowWest",Vector3(0.9,0.75,0.10),school_position+Vector3(-2.1,1.65,3.08),Color(0.13,0.25,0.28))
	_add_box(village,"SchoolWindowEast",Vector3(0.9,0.75,0.10),school_position+Vector3(2.1,1.65,3.08),Color(0.13,0.25,0.28))
	var school_roof_west := _add_box(village,"SchoolRoofWest",Vector3(4.3,0.22,6.5),school_position+Vector3(-1.85,3.15,0.0),Color(0.19,0.22,0.17))
	school_roof_west.rotation.z = 0.48
	var school_roof_east := _add_box(village,"SchoolRoofEast",Vector3(4.3,0.22,6.5),school_position+Vector3(1.85,3.15,0.0),Color(0.19,0.22,0.17))
	school_roof_east.rotation.z = -0.48
	var home_position := _local_map_position(Vector2(11.35,14.84))
	_add_box(village,"NaliaHome",Vector3(5.0,2.7,4.2),home_position,Color(0.48,0.37,0.25))
	_add_box(village,"NaliaRoof",Vector3(5.5,0.22,4.7),home_position+Vector3(0.0,2.85,0.0),Color(0.20,0.23,0.19))
	_add_box(village,"NaliaDoor",Vector3(1.15,2.1,0.12),home_position+Vector3(0.0,1.05,2.16),Color(0.17,0.14,0.10))
	_add_box(village,"NaliaWindowWest",Vector3(0.8,0.7,0.1),home_position+Vector3(-1.55,1.6,2.16),Color(0.12,0.24,0.28))
	_add_box(village,"NaliaWindowEast",Vector3(0.8,0.7,0.1),home_position+Vector3(1.55,1.6,2.16),Color(0.12,0.24,0.28))
	var nalia_roof_west := _add_box(village,"NaliaRoofWest",Vector3(2.9,0.22,4.8),home_position+Vector3(-1.15,3.15,0.0),Color(0.17,0.20,0.16))
	nalia_roof_west.rotation.z = 0.5
	var nalia_roof_east := _add_box(village,"NaliaRoofEast",Vector3(2.9,0.22,4.8),home_position+Vector3(1.15,3.15,0.0),Color(0.17,0.20,0.16))
	nalia_roof_east.rotation.z = -0.5
	_add_box(village,"NaliaPorch",Vector3(3.4,0.18,1.4),home_position+Vector3(0.0,0.10,2.7),Color(0.32,0.27,0.20))
	_add_box(village,"VillageWaterPoint",Vector3(1.8,1.2,1.8),_local_map_position(Vector2(11.49,15.07))+Vector3(0.0,0.6,0.0),Color(0.22,0.39,0.42))
	_add_cylinder(village,"WaterTank",0.9,1.0,2.4,_local_map_position(Vector2(11.47,15.17))+Vector3(0.0,1.2,0.0),Color(0.28,0.39,0.39))
	var nalia := Node3D.new()
	nalia.name = "NaliaTembwe"
	nalia.position = _local_map_position(Vector2(11.42,14.94))
	village.add_child(nalia)
	_add_character(nalia,"NaliaVisual",Color(0.25,0.35,0.27),Color(0.32,0.20,0.14))
	var actor := _create_actor("NaliaObjective","nalia",0,"Speak with Nalia and organize the evacuation",Vector3(0.0,0.0,1.6))
	nalia.add_child(actor)

func _build_grain_store() -> void:
	var store := Node3D.new()
	store.name = "CommunityGrainStore"
	store.position = _local_map_position(Vector2(11.65,15.00))
	add_child(store)
	_add_box(store,"StoreWalls",Vector3(7.0,3.0,5.0),Vector3(0.0,1.5,0.0),Color(0.48,0.37,0.24))
	_add_box(store,"StoreRoof",Vector3(7.5,0.25,5.5),Vector3(0.0,3.12,0.0),Color(0.19,0.22,0.17))
	_add_box(store,"StoreDoor",Vector3(2.4,2.4,0.14),Vector3(0.0,1.2,2.58),Color(0.18,0.16,0.12))
	var store_roof_west := _add_box(store,"StoreRoofWest",Vector3(3.9,0.22,5.8),Vector3(-1.65,3.65,0.0),Color(0.16,0.20,0.16))
	store_roof_west.rotation.z = 0.45
	var store_roof_east := _add_box(store,"StoreRoofEast",Vector3(3.9,0.22,5.8),Vector3(1.65,3.65,0.0),Color(0.16,0.20,0.16))
	store_roof_east.rotation.z = -0.45
	_add_box(store,"StoreVent",Vector3(0.5,0.8,0.5),Vector3(-2.7,3.1,-1.7),Color(0.24,0.25,0.21))
	for index in range(6):
		_add_sphere(store,"GrainSack_%02d" % index,0.48,Vector3(-2.1+float(index%3)*2.0,0.5+float(index/3)*0.65,-0.8),Color(0.64,0.54,0.36))
func _build_fire_front() -> void:
	var front := Node3D.new()
	front.name = "ForestEdgeFireFront"
	add_child(front)
	for index in range(2):
		var fire_site := Node3D.new()
		fire_site.name = "FireFrontWest" if index == 0 else "FireFrontEast"
		fire_site.position = _local_map_position(Vector2(11.49 + float(index) * 0.30,15.24 + float(index) * 0.10))
		front.add_child(fire_site)
		var fx := Node3D.new()
		fx.name = "FireFX"
		fire_site.add_child(fx)
		var flame := MeshInstance3D.new()
		flame.name = "FlameCore"
		var flame_mesh := SphereMesh.new()
		flame_mesh.radius = 0.9
		flame_mesh.height = 2.6
		flame.mesh = flame_mesh
		var flame_material := StandardMaterial3D.new()
		flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame_material.albedo_color = Color(1.0,0.30,0.045)
		flame_material.emission_enabled = true
		flame_material.emission = Color(1.0,0.16,0.015)
		flame_material.emission_energy_multiplier = 2.5
		flame.material_override = flame_material
		flame.position.y = 1.0
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(flame)
		var smoke := CPUParticles3D.new()
		smoke.name = "Smoke"
		smoke.amount = 12
		smoke.lifetime = 3.0
		smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		smoke.emission_sphere_radius = 0.65
		smoke.direction = Vector3(0.1,1.0,0.0)
		smoke.spread = 25.0
		smoke.initial_velocity_min = 0.8
		smoke.initial_velocity_max = 1.6
		smoke.gravity = Vector3(0.0,0.2,0.0)
		smoke.scale_amount_min = 0.35
		smoke.scale_amount_max = 0.9
		smoke.color = Color(0.16,0.15,0.13,0.58)
		smoke.position.y = 1.6
		fx.add_child(smoke)
		var water_point := Node3D.new()
		water_point.name = "WaterPointWest" if index == 0 else "WaterPointEast"
		water_point.position = Vector3(3.2 if index == 0 else -3.2,0.0,3.0)
		fire_site.add_child(water_point)
		_add_cylinder(water_point,"WaterDrum",0.48,0.5,1.1,Vector3(0.0,0.55,0.0),Color(0.24,0.39,0.42))
		var response := _create_actor("FireResponseWest" if index == 0 else "FireResponseEast", "fire_response", 0, "Suppress the west fire front" if index == 0 else "Suppress the east fire front", Vector3(0.0,0.0,0.9))
		response.set("fire_index", index)
		water_point.add_child(response)
		_fire_nodes.append(fire_site)

func _build_records_shelter() -> void:
	var shelter := Node3D.new()
	shelter.name = "VillageRecordsShelter"
	shelter.position = _local_map_position(Vector2(11.75,15.03))
	add_child(shelter)
	_add_box(shelter,"CouncilShelter",Vector3(6.0,2.8,4.5),Vector3(0.0,1.4,0.0),Color(0.43,0.36,0.25))
	_add_box(shelter,"ShelterRoof",Vector3(6.5,0.22,5.0),Vector3(0.0,2.95,0.0),Color(0.17,0.22,0.18))
	_add_box(shelter,"RecordsCabinet",Vector3(1.4,1.8,0.9),Vector3(-1.4,0.9,1.7),Color(0.26,0.31,0.27))
	_add_box(shelter,"RecordsDoor",Vector3(1.2,2.1,0.12),Vector3(1.6,1.05,2.3),Color(0.17,0.15,0.12))
	var records_roof_west := _add_box(shelter,"RecordsRoofWest",Vector3(3.3,0.2,5.0),Vector3(-1.35,3.25,0.0),Color(0.18,0.21,0.17))
	records_roof_west.rotation.z = 0.48
	var records_roof_east := _add_box(shelter,"RecordsRoofEast",Vector3(3.3,0.2,5.0),Vector3(1.35,3.25,0.0),Color(0.18,0.21,0.17))
	records_roof_east.rotation.z = -0.48
	var elder := Node3D.new()
	elder.name = "ElderNjoroge"
	elder.position = Vector3(1.8,0.0,1.2)
	shelter.add_child(elder)
	_add_character(elder,"ElderNjorogeVisual",Color(0.38,0.34,0.25),Color(0.27,0.17,0.12))
	var actor := _create_actor("ElderRecordsArchive","records",1,"Preserve Elder Njoroge's village records",Vector3(0.0,0.0,3.0))
	shelter.add_child(actor)
func _build_safe_zone() -> void:
	var safe := Node3D.new()
	safe.name = "TembweSafeZone"
	safe.position = _local_map_position(SAFE_MAP_POSITION)
	add_child(safe)
	_add_box(safe,"ReliefShelter",Vector3(8.0,0.18,5.0),Vector3(0.0,2.5,0.0),Color(0.42,0.36,0.27))
	for side in [-1.0,1.0]:
		_add_cylinder(safe,"ShelterPost_%s" % str(side),0.09,0.11,2.5,Vector3(side*3.6,1.25,0.0),Color(0.25,0.25,0.2))
	_add_box(safe,"WaterAndFirstAid",Vector3(2.0,1.0,1.0),Vector3(4.2,0.5,1.8),Color(0.25,0.42,0.43))
	var sign := Label3D.new()
	sign.name = "TembweSafeZoneSign"
	sign.text = "TEMBWE COMMUNITY SAFE ZONE\nEVACUATION / FIRST AID"
	sign.font_size = 20
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.80,0.92,0.79)
	sign.position = Vector3(0.0,3.2,2.8)
	safe.add_child(sign)
	safe.add_child(_create_actor("ResidentSafeZone","safe_zone",0,"Confirm residents are safe",Vector3(0.0,0.0,3.5)))
	var board := Node3D.new()
	board.name = "RedDustRelocationBoard"
	board.position = _local_map_position(Vector2(11.83,15.10))
	add_child(board)
	_add_box(board,"AlteredEvacuationMap",Vector3(2.5,1.8,0.12),Vector3(0.0,1.4,0.0),Color(0.36,0.31,0.23))
	_add_box(board,"RedDustMarking",Vector3(0.6,0.6,0.14),Vector3(0.75,1.45,0.09),Color(0.55,0.12,0.08))
	_add_box(board,"PaymentEnvelope",Vector3(0.7,0.12,0.45),Vector3(0.0,0.35,0.0),Color(0.62,0.54,0.37))
	board.add_child(_create_actor("PaymentNoticeEvidence","payment_evidence",2,"Identify who paid for the relocation notices",Vector3(0.0,0.0,1.8)))

func _build_red_dust_lookout() -> void:
	var packed := load("res://scenes/enemy.tscn") as PackedScene
	if packed == null:
		push_error("Red Dust lookout enemy scene could not be loaded.")
		return
	_lookout = packed.instantiate() as CharacterBody3D
	if _lookout == null:
		push_error("Red Dust lookout scene did not instantiate as a CharacterBody3D.")
		return
	_lookout.name = "RedDustLookout"
	_lookout.position = _local_map_position(Vector2(11.865,15.10))
	_lookout.set("max_health",45.0)
	_lookout.set("detection_range",42.0)
	_lookout.set("move_speed",2.0)
	_lookout.set("attack_range",1.8)
	_lookout.set("attack_damage",6.0)
	_lookout.set("attack_interval",1.5)
	_lookout.set_physics_process(false)
	add_child(_lookout)
	var visual := _lookout.get_node_or_null("Visual") as MeshInstance3D
	if visual != null:
		var armband := MeshInstance3D.new()
		armband.name = "RedDustArmband"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12,0.18,0.4)
		armband.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.48,0.09,0.06)
		material.roughness = 0.9
		armband.material_override = material
		armband.position = Vector3(0.32,0.15,0.0)
		armband.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(armband)
func _build_forest_backdrop() -> void:
	var forest := Node3D.new()
	forest.name = "TembweForestBackdrop"
	add_child(forest)
	var points: Array[Vector2] = [Vector2(11.36,15.02),Vector2(11.36,15.25),Vector2(11.43,15.35),Vector2(11.55,15.38),Vector2(11.69,15.38),Vector2(11.84,15.34),Vector2(11.88,15.22),Vector2(11.88,15.02),Vector2(11.80,14.88),Vector2(11.66,14.88),Vector2(11.48,14.88),Vector2(11.34,14.92),Vector2(11.30,15.12),Vector2(11.49,15.48),Vector2(11.72,15.48)]
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.36
	trunk_mesh.height = 7.2
	trunk_mesh.radial_segments = 7
	var trunk_multi := MultiMesh.new()
	trunk_multi.transform_format = MultiMesh.TRANSFORM_3D
	trunk_multi.mesh = trunk_mesh
	trunk_multi.instance_count = points.size()
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 3.2
	canopy_mesh.height = 6.2
	canopy_mesh.radial_segments = 8
	canopy_mesh.rings = 4
	var canopy_multi := MultiMesh.new()
	canopy_multi.transform_format = MultiMesh.TRANSFORM_3D
	canopy_multi.mesh = canopy_mesh
	canopy_multi.instance_count = points.size()
	for index in range(points.size()):
		var tree_position := _local_map_position(points[index])
		trunk_multi.set_instance_transform(index,Transform3D(Basis.IDENTITY,tree_position+Vector3(0.0,3.6,0.0)))
		canopy_multi.set_instance_transform(index,Transform3D(Basis.IDENTITY,tree_position+Vector3(0.0,8.0,0.0)))
	var trunks := MultiMeshInstance3D.new()
	trunks.name = "ForestTreeTrunks"
	trunks.multimesh = trunk_multi
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.20,0.15,0.10)
	bark.roughness = 0.98
	trunks.material_override = bark
	trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forest.add_child(trunks)
	var canopies := MultiMeshInstance3D.new()
	canopies.name = "ForestCanopies"
	canopies.multimesh = canopy_multi
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = Color(0.11,0.24,0.13)
	foliage.roughness = 0.96
	canopies.material_override = foliage
	canopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forest.add_child(canopies)

func _build_village_paths() -> void:
	var paths := Node3D.new()
	paths.name = "TembweVillagePaths"
	add_child(paths)
	var nalia := _local_map_position(Vector2(11.42,14.94))
	var store := _local_map_position(Vector2(11.65,15.00))
	var records := _local_map_position(Vector2(11.75,15.03))
	var safe := _local_map_position(SAFE_MAP_POSITION)
	_add_path_segment(paths,"NaliaToGrainPath",nalia,store,2.8)
	_add_path_segment(paths,"GrainToRecordsPath",store,records,2.6)
	_add_path_segment(paths,"RecordsToSafeZonePath",records,safe,3.0)

func _add_path_segment(parent: Node3D, node_name: String, start: Vector3, finish: Vector3, width: float) -> void:
	var delta := finish - start
	var path := MeshInstance3D.new()
	path.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width,0.07,maxf(delta.length(),1.0))
	path.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34,0.28,0.19)
	material.roughness = 1.0
	path.material_override = material
	path.position = (start+finish)*0.5 + Vector3(0.0,0.06,0.0)
	path.rotation.y = atan2(delta.x,delta.z)
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(path)
func _build_resident_group() -> void:
	var group_script := load("res://scripts/tembwe_resident_group.gd") as Script
	if group_script == null:
		push_error("Tembwe resident escort group script could not be loaded.")
		return
	_residents = Node3D.new()
	_residents.name = "TembweResidents"
	_residents.set_script(group_script)
	_residents.position = _local_map_position(Vector2(11.39,14.90))
	_residents.call("configure", _map_position_to_world(SAFE_MAP_POSITION))
	add_child(_residents)

func _build_objective_actor_nodes() -> void:
	_objective_actors.clear()
	for node in find_children("*", "Node", true, false):
		if node.is_in_group("campaign_objectives"):
			_objective_actors.append(node as Node3D)

func _create_actor(node_name: String, kind: String, index: int, label_text: String, local_position: Vector3) -> Node3D:
	var actor := Node3D.new()
	actor.name = node_name
	actor.set_script(load("res://scripts/tembwe_objective_actor.gd"))
	actor.call("configure", _progression, self, kind, index, label_text, local_position)
	return actor

func _add_character(parent: Node3D, node_name: String, clothing_color: Color, skin_color: Color) -> void:
	var character := Node3D.new()
	character.name = node_name
	parent.add_child(character)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.27
	capsule.height = 1.45
	capsule.radial_segments = 8
	capsule.rings = 3
	body.mesh = capsule
	var clothing := StandardMaterial3D.new()
	clothing.albedo_color = clothing_color
	clothing.roughness = 0.94
	body.material_override = clothing
	body.position.y = 0.86
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	character.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 0.38
	sphere.radial_segments = 10
	head.mesh = sphere
	var skin := StandardMaterial3D.new()
	skin.albedo_color = skin_color
	skin.roughness = 0.96
	head.material_override = skin
	head.position.y = 1.72
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	character.add_child(head)

func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	node.material_override = material
	node.position = local_position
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
	material.roughness = 0.9
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _add_sphere(parent: Node3D, node_name: String, radius: float, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node











