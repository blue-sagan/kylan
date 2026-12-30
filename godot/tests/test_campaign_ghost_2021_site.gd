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
	var site_script := load("res://scripts/campaign_ghost_2021_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: M03 Solis rail-depot site, progression and registry must load.")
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
	player.position = Vector3(540.0,150.0,-280.0)
	world.add_child(player)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure",world,progression,player)
	world.add_child(site)
	await process_frame
	for expected in ["SolisPlateauRailDepot","SolisPlateauRailDepot/WanyagaRailLine","SolisPlateauRailDepot/FreightWagon","RailSurveyArchive","SamuelFieldJournal","KCFieldContact","ColonelGraceOduor","DetainedOfficers","OfficerReleaseChoice","OfficerFormalReviewChoice"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: M03 rail-depot site missing required story asset: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M03 site must remain dormant before deployment.")
		world.queue_free(); await process_frame; quit(1); return
	for map_position in [Vector2(20.875,21.125),Vector2(21.125,21.125),Vector2(20.625,21.125),Vector2(20.875,21.375)]:
		if str(site.call("get_landcover_at_map_position",map_position)) != "dense_forest":
			push_error("FAIL: Solis plateau rail-depot placement must use validated Iron Ridge forest-edge raster: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "8:8":
		push_error("FAIL: Solis rail depot must use streamed terrain chunk 8:8.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_GHOST_2021_SITE_TESTS=PASS (Iron Ridge plateau, rail yard, freight wagon, archive, journal, K.C., Grace and officer-choice actors)")
	world.queue_free(); await process_frame; quit(0)
