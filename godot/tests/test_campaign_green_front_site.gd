extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var elevation: Array = []
	var stream_update_count := 0
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col])
		var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col])
		var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0:
			return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var site_script := load("res://scripts/campaign_green_front_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: Green Front site, campaign progression or registry script is missing.")
		quit(1)
		return
	var geography_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	if geography_file == null or elevation_file == null:
		push_error("FAIL: Green Front location tests require canonical terrain and landcover data.")
		quit(1)
		return
	var geography: Dictionary = JSON.parse_string(geography_file.get_as_text())
	var elevation: Array = JSON.parse_string(elevation_file.get_as_text())
	var world := TestWorld.new()
	world.landcover = geography.get("landcover_raster", [])
	world.elevation = elevation
	root.add_child(world)
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	world.add_child(progression)
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(500.0, 155.0, -300.0)
	world.add_child(player)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure", world, progression, player)
	world.add_child(site)
	await process_frame
	for expected in ["FormerKWFSTrailStation", "MissingKWFSRegisterSite", "DisplacedHouseholdsCamp", "GreenFrontSafehouse", "GreenFrontHouseholds"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: Green Front mission site is missing its story location/group: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Green Front mission site must remain dormant before M01C is active.")
		world.queue_free(); await process_frame; quit(1); return
	var actor_count := 0
	for actor in get_nodes_in_group("campaign_objectives"):
		if site.is_ancestor_of(actor as Node): actor_count += 1
	if actor_count != 4:
		push_error("FAIL: M01C requires four register/escort/safehouse/Leah interaction actors; found " + str(actor_count))
		world.queue_free(); await process_frame; quit(1); return
	var forest_sites: Array[Vector2] = [Vector2(27.80,11.35), Vector2(27.92,11.45), Vector2(27.72,11.72), Vector2(27.52,11.42), Vector2(27.65,11.45)]
	for map_position in forest_sites:
		if str(site.call("get_landcover_at_map_position", map_position)) != "dense_forest":
			push_error("FAIL: M01C ranger and relief locations must remain on the mapped forest edge: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "4:11":
		push_error("FAIL: M01C site must resolve to the Eastport/Bandari outskirts terrain chunk 4:11.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: M01C site test could not begin the prerequisite campaign path.")
		world.queue_free(); await process_frame; quit(1); return
	for index in range(4): progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)
	progression.call("complete_active_mission", "default")
	if not bool(progression.call("start_mission", "M01B_BANDARI_CROSSING")):
		push_error("FAIL: M01C site test could not start the second prerequisite chapter.")
		world.queue_free(); await process_frame; quit(1); return
	for index in range(4): progression.call("advance_objective", "M01B_BANDARI_CROSSING", index)
	progression.call("complete_active_mission", "default")
	progression.call("set_return_location", player.global_position, player.global_rotation.y)
	if not bool(progression.call("start_mission", "M01C_GREEN_FRONT")):
		push_error("FAIL: M01C must unlock after both M01 and M01B.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission", "M01C_GREEN_FRONT", player.global_position, player.global_rotation.y)
	if not site.visible or not site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Starting M01C must activate Green Front and pin its forest-edge chunk.")
		world.queue_free(); await process_frame; quit(1); return
	if world.stream_update_count < 1:
		push_error("FAIL: Starting M01C must request terrain streaming for the deployed site.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_GREEN_FRONT_SITE_TESTS=PASS (former KWFS station, register cache, displaced households, safehouse, Leah, four actors, forest landcover, dormant/active state and chunk pin)")
	world.queue_free()
	await process_frame
	quit(0)
