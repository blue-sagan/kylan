extends Node3D
class_name KylanAshLineCampaignSite

const MISSION_ID := "M02A_ASH_LINE"
const DEPLOY_MAP_POSITION := Vector2(12.375, 14.375)
const SITE_MAP_POSITION := Vector2(12.125, 14.625)
const DEPLOY_YAW := 0.22

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []

func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "AshLineCampaignSite"
	visible = false
	_build_homesteads()
	_build_records_shelter()
	_build_forest_backdrop()
	_build_footpaths()
	_build_objectives()
	_set_collisions_enabled(false)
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
		return "5:4"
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

func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == MISSION_ID and str(_progression.get("progression_state")) in ["active", "failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid", false)):
			_home_position = saved_return.get("position", _home_position)
			_home_yaw = float(saved_return.get("yaw", _home_yaw))
		_activate_site()
	else:
		_deactivate_site()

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
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city):
			city.call("update_streaming", _player.global_position, 1)
	print("Ash Line evidence secured. Kalo return complete.")

func _activate_site() -> void:
	if _site_active:
		return
	_site_active = true
	visible = true
	_set_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position if is_instance_valid(_player) else position)

func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_collisions_enabled(false)
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position)

func _set_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled", enabled)

func _on_objective_completed(mission_id: String, objective_index: int) -> void:
	if mission_id != MISSION_ID or not is_instance_valid(_progression):
		return
	if objective_index == 0:
		_progression.call("record_mission_choice", MISSION_ID, "original_land_register_recovered", true)
	elif objective_index == 2:
		_progression.call("record_mission_choice", MISSION_ID, "revised_mining_survey_recovered", true)

func _build_homesteads() -> void:
	var group := Node3D.new()
	group.name = "AshLineHomesteads"
	add_child(group)
	_build_masonry_home(group, "NorthHomestead", Vector3(-34.0, 0.0, -8.0), Color(0.57,0.43,0.29))
	_build_masonry_home(group, "SouthHomestead", Vector3(28.0, 0.0, 22.0), Color(0.62,0.52,0.37))

func _build_masonry_home(parent: Node3D, node_name: String, local_pos: Vector3, wall_color: Color) -> void:
	var home := Node3D.new()
	home.name = node_name
	home.position = local_pos
	parent.add_child(home)
	var wall := BoxMesh.new()
	wall.size = Vector3(12.0, 3.2, 8.0)
	_add_mesh(home, "MasonryWalls", wall, Vector3(0.0, 1.6, 0.0), wall_color)
	var roof := BoxMesh.new()
	roof.size = Vector3(12.8, 0.28, 8.8)
	_add_mesh(home, "SheetMetalRoof", roof, Vector3(0.0, 3.34, 0.0), Color(0.22,0.25,0.24))
	var porch := BoxMesh.new()
	porch.size = Vector3(5.0, 0.18, 2.2)
	_add_mesh(home, "Veranda", porch, Vector3(0.0, 0.12, 5.0), Color(0.43,0.36,0.27))
	var door := BoxMesh.new()
	door.size = Vector3(1.1, 2.25, 0.12)
	_add_mesh(home, "FrontDoor", door, Vector3(0.0, 1.12, 4.08), Color(0.16,0.12,0.08))
	var window := BoxMesh.new()
	window.size = Vector3(1.4, 1.0, 0.1)
	_add_mesh(home, "Window", window, Vector3(-3.4, 1.9, 4.08), Color(0.12,0.2,0.23))

func _build_records_shelter() -> void:
	var shelter := Node3D.new()
	shelter.name = "VillageRecordsShelter"
	shelter.position = Vector3(5.0, 0.0, -12.0)
	add_child(shelter)
	var walls := BoxMesh.new()
	walls.size = Vector3(10.0, 3.0, 7.0)
	_add_mesh(shelter, "RecordsShelterWalls", walls, Vector3(0.0, 1.5, 0.0), Color(0.53,0.48,0.37))
	var roof := BoxMesh.new()
	roof.size = Vector3(10.8, 0.25, 7.8)
	_add_mesh(shelter, "RecordsShelterRoof", roof, Vector3(0.0, 3.12, 0.0), Color(0.2,0.24,0.22))
	var shelf := BoxMesh.new()
	shelf.size = Vector3(4.5, 1.7, 0.45)
	_add_mesh(shelter, "ArchiveShelves", shelf, Vector3(0.0, 1.0, -2.8), Color(0.31,0.24,0.16))

func _build_forest_backdrop() -> void:
	var forest := Node3D.new()
	forest.name = "AshLineForestBackdrop"
	add_child(forest)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.24
	mesh.height = 2.8
	mesh.radial_segments = 6
	var canopy := SphereMesh.new()
	canopy.radius = 2.2
	canopy.height = 4.0
	var tree := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(mesh, 0, Transform3D.IDENTITY)
	var stem := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	st2.append_from(canopy, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 2.2))
	var crown := st2.commit()
	var combine := ArrayMesh.new()
	for surface_index in range(stem.get_surface_count()):
		var arrays: Array = stem.surface_get_arrays(surface_index)
		combine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for surface_index in range(crown.get_surface_count()):
		var arrays: Array = crown.surface_get_arrays(surface_index)
		combine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	multimesh.mesh = combine
	multimesh.instance_count = 12
	for index in range(12):
		var angle := float(index) * TAU / 12.0
		var radius := 76.0 + float(index % 3) * 12.0
		var transform := Transform3D(Basis.IDENTITY, Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
		transform = transform.scaled(Vector3.ONE * (0.85 + float(index % 4) * 0.08))
		multimesh.set_instance_transform(index, transform)
	var instance := MultiMeshInstance3D.new()
	instance.name = "FoothillCanopies"
	instance.multimesh = multimesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.09,0.2,0.09)
	material.roughness = 1.0
	instance.material_override = material
	forest.add_child(instance)

func _build_footpaths() -> void:
	var paths := Node3D.new()
	paths.name = "WanyagaFootpaths"
	add_child(paths)
	for index in range(3):
		var path_mesh := BoxMesh.new()
		path_mesh.size = Vector3(46.0, 0.08, 2.2)
		var segment := MeshInstance3D.new()
		segment.name = "Footpath_%d" % index
		segment.mesh = path_mesh
		segment.position = Vector3(0.0, 0.05, float(index - 1) * 14.0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.39,0.32,0.22)
		material.roughness = 1.0
		segment.material_override = material
		paths.add_child(segment)

func _build_objectives() -> void:
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	var interview_script := load("res://scripts/ash_line_household_interview.gd") as Script
	if objective_script == null or interview_script == null:
		push_error("M02A objective or household interview script is unavailable.")
		return
	var original := Node3D.new()
	original.name = "OriginalLandRegister"
	original.position = Vector3(5.0, 0.2, -12.0)
	original.set_script(objective_script)
	original.call("configure", _progression, MISSION_ID, 0, "Recover original community land register")
	add_child(original)
	original.connect("objective_completed", _on_objective_completed)
	_objective_actors.append(original)
	var north := Node3D.new()
	north.name = "HouseholdNorthInterview"
	north.position = Vector3(-34.0, 0.0, -8.0)
	north.set_script(interview_script)
	north.call("configure", _progression, "household_north", "North household testimony")
	add_child(north)
	_objective_actors.append(north)
	var south := Node3D.new()
	south.name = "HouseholdSouthInterview"
	south.position = Vector3(28.0, 0.0, 22.0)
	south.set_script(interview_script)
	south.call("configure", _progression, "household_south", "South household testimony")
	add_child(south)
	_objective_actors.append(south)
	var revised := Node3D.new()
	revised.name = "RevisedMiningSurvey"
	revised.position = Vector3(5.0, 0.2, -12.0)
	revised.set_script(objective_script)
	revised.call("configure", _progression, MISSION_ID, 2, "Recover revised mining survey", "default")
	add_child(revised)
	_objective_actors.append(revised)

func _add_mesh(parent: Node3D, node_name: String, mesh: Mesh, local_position: Vector3, color: Color) -> MeshInstance3D:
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
	var row_float := clampf(map_position.y * 4.0, 0.0, 119.999)
	var col_float := clampf(map_position.x * 4.0, 0.0, 119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var height := 1500.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset", row, col, col_float - float(col), row_float - float(row)))
	return Vector3(map_position.x * 1000.0 - 15000.0, height, 15000.0 - map_position.y * 1000.0)
