extends SceneTree

class TestWorld:
	extends Node3D
	var stream_update_count := 0
	var landcover: Array = []
	func _height_at_cell_offset(_row: int, _col: int, _x: float, _y: float) -> float:
		return 45.0 + float(_row % 5) * 1.5
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var site_script := load("res://scripts/campaign_bandari_site.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if site_script == null or progression_script == null or registry_script == null:
		push_error("FAIL: Bandari site, campaign progression or registry script is unavailable.")
		quit(1)
		return
	var world := TestWorld.new()
	var geography_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	if geography_file == null:
		push_error("FAIL: Bandari site test requires canonical geography landcover.")
		quit(1); return
	var geography_data: Dictionary = JSON.parse_string(geography_file.get_as_text())
	world.landcover = geography_data.get("landcover_raster", [])
	root.add_child(world)
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	world.add_child(progression)
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(120.0, 50.0, -40.0)
	world.add_child(player)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure", world, progression, player)
	world.add_child(site)
	await process_frame
	for expected in ["PortWorkersAssociationOffice", "BandariCargoYard", "StrandedFamiliesHoldingArea", "BandariSafeDistrict", "BandariPortLedgerOffice", "IRGCargoManifestBoard"]:
		if site.get_node_or_null(expected) == null:
			push_error("FAIL: Bandari is missing its authored port location: " + expected)
			world.queue_free(); await process_frame; quit(1); return
	if site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Bandari must remain dormant and unpinned before M01B starts.")
		world.queue_free(); await process_frame; quit(1); return
	var nuru_actor := site.get_node_or_null("PortWorkersAssociationOffice/NuruBakari")
	if site.get_node_or_null("PortWorkersAssociationOffice/NuruBakariVisual") == null or nuru_actor == null or nuru_actor.get_node_or_null("NuruDialogue") == null:
		push_error("FAIL: Bandari must place a visible Nuru Bakari character and his in-world dialogue cue.")
		world.queue_free(); await process_frame; quit(1); return
	var office_windows := site.get_node("PortWorkersAssociationOffice").find_children("OfficeWindowGlass_*", "MeshInstance3D", true, false)
	if site.get_node_or_null("BandariCargoGantryCrane/CraneGantryBeam") == null or office_windows.size() != 2 or site.get_node_or_null("BandariFishStall_00/FishBasket") == null:
		push_error("FAIL: Bandari port must include a gantry crane, glazed office windows and stocked fish-market stalls.")
		world.queue_free(); await process_frame; quit(1); return
	var actor_count := 0
	for actor in get_nodes_in_group("campaign_objectives"):
		if site.is_ancestor_of(actor as Node):
			actor_count += 1
	if actor_count != 6:
		push_error("FAIL: Bandari must register six objective/choice actors; found " + str(actor_count))
		world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_stream_chunk_key")) != "4:11":
		push_error("FAIL: Bandari must resolve to Eastport coastal terrain chunk 4:11.")
		world.queue_free(); await process_frame; quit(1); return
	var beach_sites: Array[Vector2] = [
		Vector2(28.60, 11.10), Vector2(28.69, 11.10), Vector2(28.60, 11.10),
		Vector2(28.58, 11.11), Vector2(28.70, 11.14), Vector2(28.68, 11.17),
		Vector2(28.56, 11.08), Vector2(28.69, 11.18), Vector2(28.70, 11.10),
	]
	for map_position in beach_sites:
		if str(site.call("get_landcover_at_map_position", map_position)) != "beach":
			push_error("FAIL: Bandari port structures and deployment points must sit on beach cells, not river/water cells. Site: " + str(map_position))
			world.queue_free(); await process_frame; quit(1); return
	if str(site.call("get_landcover_at_map_position", Vector2(28.24, 11.10))) != "dense_forest":
		push_error("FAIL: Bandari's inland civilian safe district must remain on the mapped forest-side relief site.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: Bandari site test must complete M01 before activating M01B.")
		world.queue_free(); await process_frame; quit(1); return
	for objective_index in range(4):
		if not bool(progression.call("advance_objective", "M01_BLACKOUT_ATOLL", objective_index)):
			push_error("FAIL: Bandari site test could not advance M01 objective " + str(objective_index))
			world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("complete_active_mission", "default")):
		push_error("FAIL: Bandari site test could not complete M01.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("set_return_location", player.global_position, player.global_rotation.y)) or not bool(progression.call("start_mission", "M01B_BANDARI_CROSSING")):
		push_error("FAIL: Bandari site test could not start unlocked M01B.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission", "M01B_BANDARI_CROSSING", player.global_position, player.global_rotation.y)
	if not site.visible or not site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Starting M01B must reveal Bandari and pin its coastal terrain chunk.")
		world.queue_free(); await process_frame; quit(1); return
	var collision_actor := site.get_node("PortWorkersAssociationOffice/NuruBakari")
	var collision_body := collision_actor.get_node("InteractionCollider") as StaticBody3D
	if collision_body.collision_layer == 0:
		push_error("FAIL: Bandari objective interaction colliders must enable while M01B is active.")
		world.queue_free(); await process_frame; quit(1); return
	if world.stream_update_count < 1:
		push_error("FAIL: Activating Bandari must request a terrain streaming refresh.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_BANDARI_SITE_TESTS=PASS (port locations, six mission actors, dormant state, Eastport chunk 4:11, activation and collision/stream pin)")
	world.queue_free()
	await process_frame
	quit(0)
