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
	var site_script := load("res://scripts/campaign_ash_line_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: M02A site, campaign progression and mission registry must load.")
		quit(1); return
	var geo_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	var world := TestWorld.new()
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster", [])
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
	for expected in ["AshLineHomesteads", "OriginalLandRegister", "HouseholdNorthInterview", "HouseholdSouthInterview", "RevisedMiningSurvey", "WanyagaFootpaths", "AshLineForestBackdrop"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: M02A site missing required investigation asset: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M02A must remain dormant before deployment.")
		world.queue_free(); await process_frame; quit(1); return
	for map_position in [Vector2(12.125,14.375), Vector2(12.375,14.375), Vector2(12.625,14.125), Vector2(12.125,14.625), Vector2(11.875,14.875), Vector2(11.875,15.125)]:
		if str(site.call("get_landcover_at_map_position", map_position)) != "dense_forest":
			push_error("FAIL: M02A homesteads and foothill investigation points must use the validated dense-forest raster: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "5:4":
		push_error("FAIL: M02A site must be located in canonical foothill stream chunk 5:4.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_ASH_LINE_SITE_TESTS=PASS (dense-forest foothill location, two household sites, original register, revised survey, footpaths and dormant streaming state)")
	world.queue_free(); await process_frame; quit(0)
