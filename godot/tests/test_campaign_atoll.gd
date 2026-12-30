extends SceneTree
func _initialize() -> void:
	call_deferred("_run_test")
func _run_test() -> void:
	var atoll_script := load("res://scripts/campaign_atoll_site.gd") as Script
	if atoll_script == null:
		push_error("FAIL: Kylan Atoll campaign site script is missing.")
		quit(1)
		return
	var atoll := Node3D.new()
	atoll.set_script(atoll_script)
	root.add_child(atoll)
	await process_frame
	var land := atoll.get_node_or_null("AtollRingLand") as MeshInstance3D
	var collision_body := atoll.get_node_or_null("AtollTerrainCollision") as StaticBody3D
	var collision := collision_body.get_child(0) as CollisionShape3D if collision_body != null and collision_body.get_child_count() > 0 else null
	if land == null or land.mesh == null or land.mesh.get_surface_count() != 1 or collision == null or collision.shape == null:
		push_error("FAIL: Kylan Atoll must generate a walkable ring island with collision.")
		atoll.queue_free(); quit(1); return
	if float(atoll.call("get_island_radius")) < 300.0 or float(atoll.call("get_lagoon_radius")) < 100.0:
		push_error("FAIL: Atoll geometry must preserve its outer island and inner lagoon dimensions.")
		atoll.queue_free(); quit(1); return
	var mesh_bounds := land.mesh.get_aabb()
	var arrays: Array = land.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var mean_up := 0.0
	for normal in normals:
		mean_up += normal.y
	mean_up /= float(normals.size())
	if mean_up <= 0.0:
		push_error("FAIL: Kylan Atoll shoreline triangles must face upward.")
		atoll.queue_free(); quit(1); return
	if mesh_bounds.size.x < 600.0 or mesh_bounds.size.z < 600.0 or mesh_bounds.position.y < -0.1 or mesh_bounds.size.y < 5.0:
		push_error("FAIL: Atoll terrain mesh must cover the full shoreline and raised ring above sea level.")
		atoll.queue_free(); quit(1); return
	if atoll.get_node_or_null("ShallowLagoon") == null:
		push_error("FAIL: Atoll must include its distinct shallow lagoon water surface.")
		atoll.queue_free(); quit(1); return
	var palms := 0
	for child in atoll.get_children():
		if str(child.name).begins_with("AtollPalm_") and child.get_node_or_null("Fronds") != null:
			palms += 1
	if palms != 8:
		push_error("FAIL: Atoll must build eight reusable procedural palm trees; found " + str(palms))
		atoll.queue_free(); quit(1); return
	var dock := atoll.get_node_or_null("AtollExtractionPier")
	if dock == null or dock.get_node_or_null("AtollExtractionSkiff") == null:
		push_error("FAIL: Extraction dock must contain the original Kivala rescue skiff prop.")
		atoll.queue_free(); quit(1); return
	for expected in ["CoastalRelayTower", "RelayGeneratorShed", "EncryptedArchiveTerminal", "AtollExtractionPier"]:
		if atoll.get_node_or_null(expected) == null:
			push_error("FAIL: Kylan Atoll must contain its authored mission landmark: " + expected)
			atoll.queue_free(); quit(1); return
	if atoll.get_tree().get_nodes_in_group("campaign_objectives").size() < 4:
		push_error("FAIL: Kylan Atoll must register all four playable M01 objectives.")
		atoll.queue_free(); quit(1); return
	atoll.queue_free(); await process_frame
	print("CAMPAIGN_ATOLL_GEOMETRY_TESTS=PASS (walkable ring mesh, lagoon, collision, four mission landmarks and four objective actors)")
	quit(0)
