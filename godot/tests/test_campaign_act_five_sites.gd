extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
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
	var site_script := load("res://scripts/campaign_act_five_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	if site_script == null or progression_script == null:
		push_error("FAIL: Act-four Ndovu investigation and convoy site scripts must load.")
		quit(1); return
	var geo_file := FileAccess.open("res://data/geography.json",FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json",FileAccess.READ)
	var world := TestWorld.new()
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster",[])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression: Node = progression_script.new()
	world.add_child(progression)
	progression.call("configure")
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	world.add_child(player)
	var configs := [
		{"id":"M05A_NDOVU_JUNCTION","name":"NdovuJunction","map":Vector2(23.125,13.125),"chunk":"5:9","nodes":["NdovuJunction","WorkerHouseholdSurvey","ClinicCommittee","WageRelocationArchive"]},
		{"id":"M05B_FUEL_FOR_THE_FIRE","name":"NdovuSolisConvoyYard","map":Vector2(21.125,17.125),"chunk":"6:8","nodes":["NdovuSolisConvoyYard","SupplyManifestTerminal","GreenFrontReliefChoice","LoyaltyGuardClinicRouteChoice","DeliveryImpactRecorder"]}
	]
	for config in configs:
		var site := Node3D.new()
		site.name = str(config.name)
		site.set_script(site_script)
		site.call("configure",world,progression,player,str(config.id),str(config.name),config.map)
		world.add_child(site)
		await process_frame
		for expected in config.nodes:
			if site.get_node_or_null(str(expected)) == null:
				push_error("FAIL: " + str(config.id) + " site missing required asset " + str(expected))
				world.queue_free(); await process_frame; quit(1); return
		if site.visible or site.is_in_group("world_stream_anchors") or str(site.call("get_stream_chunk_key")) != str(config.chunk) or str(site.call("get_landcover_at_map_position",config.map)) != "urban_fringe":
			push_error("FAIL: " + str(config.id) + " must remain dormant and match validated Ndovu corridor raster/chunk.")
			world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_ACT_FIVE_SITE_TESTS=PASS (Ndovu worker junction, clinic/committee, wage records and convoy yard)")
	world.queue_free(); await process_frame; quit(0)
