extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var elevation: Array = []
	var stream_update_count := 0
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var site_script := load("res://scripts/campaign_tembwe_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: Tembwe campaign site, progression and registry scripts must load.")
		quit(1); return
	var geo_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	if geo_file == null or elevation_file == null:
		push_error("FAIL: Tembwe site requires canonical landcover and elevation data.")
		quit(1); return
	var geography: Dictionary = JSON.parse_string(geo_file.get_as_text())
	var world := TestWorld.new()
	world.landcover = geography.get("landcover_raster", [])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0, 150.0, -280.0)
	world.add_child(player)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure", world, progression, player)
	world.add_child(site)
	await process_frame
	for expected in ["TembweVillage", "CommunityGrainStore", "TembweVillage/NaliaTembwe", "VillageRecordsShelter/ElderNjoroge", "ForestEdgeFireFront", "VillageRecordsShelter", "RedDustRelocationBoard", "RedDustLookout", "TembweResidents", "TembweSafeZone"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: M02 Tembwe site missing required story asset: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M02 site must remain dormant before deployment.")
		world.queue_free(); await process_frame; quit(1); return
	var actor_count := 0
	for actor in get_nodes_in_group("campaign_objectives"):
		if site.is_ancestor_of(actor as Node): actor_count += 1
	if actor_count != 6:
		push_error("FAIL: M02 requires Nalia, two fire response, safe-zone, records and payment-trace actors; found " + str(actor_count))
		world.queue_free(); await process_frame; quit(1); return
	for map_position in [Vector2(11.38,14.88), Vector2(11.62,14.88), Vector2(11.88,14.88), Vector2(11.38,15.12), Vector2(11.62,15.12), Vector2(11.88,15.38)]:
		if str(site.call("get_landcover_at_map_position", map_position)) != "dense_forest":
			push_error("FAIL: Tembwe village and forest-edge locations must be grounded in dense-forest raster: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	var forest_backdrop := site.get_node_or_null("TembweForestBackdrop") as Node3D
	var forest_canopies := site.get_node_or_null("TembweForestBackdrop/ForestCanopies") as MultiMeshInstance3D
	var village_paths := site.get_node_or_null("TembweVillagePaths") as Node3D
	if forest_backdrop == null or forest_canopies == null or forest_canopies.multimesh.instance_count != 15 or village_paths == null or village_paths.get_child_count() != 3:
		push_error("FAIL: Tembwe must include its 15-tree forest backdrop and three connected village paths.")
		world.queue_free(); await process_frame; quit(1); return
	for detail in ["TembweVillage/NaliaDoor", "TembweVillage/NaliaWindowWest", "TembweVillage/NaliaRoofWest", "CommunityGrainStore/StoreDoor", "VillageRecordsShelter/RecordsDoor"]:
		if site.get_node_or_null(detail) == null:
			push_error("FAIL: Tembwe building detail missing: " + detail)
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "6:4":
		push_error("FAIL: Tembwe site must resolve to its canonical streamed forest chunk 6:4.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: Could not prepare M02 prerequisite path.")
		world.queue_free(); await process_frame; quit(1); return
	for index in range(4): progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)
	progression.call("complete_active_mission", "default")
	for mission_id in ["M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT"]:
		if not bool(progression.call("start_mission", mission_id)):
			push_error("FAIL: Could not prepare M02 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission", mission_id)
		var objectives: Array = mission.get("objectives", [])
		for index in range(objectives.size()): progression.call("advance_objective", mission_id, index)
		progression.call("complete_active_mission", "default")
	if not progression.call("get_available_missions").has("M02_CANOPY_FIRE"):
		push_error("FAIL: M02 must unlock only after the three Act I chapters.")
		world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location", player.global_position, player.global_rotation.y)
	if not bool(progression.call("start_mission", "M02_CANOPY_FIRE")):
		push_error("FAIL: M02 must start after its prerequisites.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission", "M02_CANOPY_FIRE", player.global_position, player.global_rotation.y)
	var lookout := site.get_node_or_null("RedDustLookout") as CharacterBody3D
	if lookout == null or lookout.get("target") != player or not lookout.is_physics_processing():
		push_error("FAIL: The optional Red Dust lookout must activate its hostile AI only during M02.")
		world.queue_free(); await process_frame; quit(1); return
	if not site.visible or not site.is_in_group("world_stream_anchors") or world.stream_update_count < 1:
		push_error("FAIL: M02 deployment must activate the site and pin its forest chunk.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(site.call("is_fire_active", 0)) or not bool(site.call("is_fire_active", 1)):
		push_error("FAIL: Both forest-edge fire fronts must be active on deployment.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_TEMBWE_SITE_TESTS=PASS (forest-edge raster, Tembwe village, grain store, Nalia, Elder Njoroge, two active fire fronts, residents, six objective actors, prerequisite unlock and streamed activation)")
	world.queue_free(); await process_frame; quit(0)










