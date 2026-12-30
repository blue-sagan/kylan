extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var river_mask: Array = []
	var lakes: Array = []
	var elevation: Array = []
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0),floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void: pass

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var site_script := load("res://scripts/campaign_last_transmission_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: M04D Lake Kivo dam site, progression and registry must load.")
		quit(1); return
	var geo_file := FileAccess.open("res://data/geography.json",FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json",FileAccess.READ)
	var geography: Dictionary = JSON.parse_string(geo_file.get_as_text())
	var world := TestWorld.new()
	world.landcover = geography.get("landcover_raster",[])
	world.river_mask = geography.get("river_mask",[])
	world.lakes = geography.get("lakes",[])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure",registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	world.add_child(player)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure",world,progression,player)
	world.add_child(site)
	await process_frame
	for expected in ["LakeKivoServiceSite","KivalaDamSpillway","LakeKivoServiceSite/ReservoirWaterSurface","TanaKivalaEngineeringAnnex","AminaEngineeringArchive","AminaRescueTrail","DamEvidenceVault","EssentialServicesSafeguardsConsole","DrEliasMbeki","KCFieldLink"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: M04D dam site missing required engineering/evidence asset: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M04D dam site must remain dormant before deployment.")
		world.queue_free(); await process_frame; quit(1); return
	for map_position in [Vector2(18.875,4.125),Vector2(18.875,4.375)]: 
		if str(site.call("get_landcover_at_map_position",map_position)) != "lake":
			push_error("FAIL: Lake Kivo service annex must use the validated Lake Nyota water-body raster: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_lake_name_at_map_position",Vector2(18.875,4.125))) != "Lake Nyota":
		push_error("FAIL: Lake Kivo service site must be grounded on the validated Lake Nyota water body.")
		world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "1:7":
		push_error("FAIL: Lake Kivo service site must use streamed chunk 1:7.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_LAST_TRANSMISSION_SITE_TESTS=PASS (Lake Kivo/Lake Nyota service site, dam spillway, engineering annex, Amina routes and safeguards)")
	world.queue_free(); await process_frame; quit(0)
