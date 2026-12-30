extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert(packed != null, "Main scene must load")
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	for _frame in range(5):
		await process_frame
	var placement := world.get_node_or_null("WildlifePlacement") as Node3D
	assert(placement != null, "Main world must contain wildlife placement component")
	var lion := placement.get_node_or_null("Kivala_Savannah_Lion") as CharacterBody3D
	assert(lion != null, "African lion must be placed in the live savannah world")
	assert(lion.is_in_group("wildlife_animals"), "Lion must register with wildlife population")
	assert(lion.is_in_group("world_stream_anchors"), "Lion habitat chunk must be retained by world streaming")
	assert(lion.has_method("start_hunt") and lion.has_method("react_to_threat"), "Lion must expose hunt and threat behaviour")
	var map_position := Vector2((lion.global_position.x + 15000.0) / 1000.0, (15000.0 - lion.global_position.z) / 1000.0)
	assert(map_position.distance_to(Vector2(15.125, 9.625)) < 0.01, "Lion must use the validated savannah anchor")
	var col := clampi(floori(map_position.x * 4.0), 0, 119)
	var row := clampi(floori(map_position.y * 4.0), 0, 119)
	assert(str(world.get("landcover")[row][col]) == "savanna", "Lion must spawn in a savannah cell")
	var expected_height := float(world.call("_height_at_cell_offset", row, col, map_position.x * 4.0 - float(col), map_position.y * 4.0 - float(row)))
	assert(absf(lion.global_position.y - expected_height) < 0.25, "Lion must align with sampled terrain height")
	var prey := Node3D.new()
	root.add_child(prey)
	prey.global_position = lion.global_position + Vector3(0.0, 0.0, 20.0)
	lion.start_hunt(prey)
	assert(str(lion.call("get_wildlife_state_name")) == "stalk", "Lion must stalk distant prey")
	lion.react_to_threat(lion.global_position + Vector3(0.0, 0.0, 5.0))
	assert(str(lion.call("get_wildlife_state_name")) == "flee", "Lion must flee from a close threat")
	print("LION_SAVANNAH_PLACEMENT_TESTS=PASS (verified biome, elevation, wildlife groups, world streaming anchor, stalking and threat response)")
	world.queue_free()
	prey.queue_free()
	await process_frame
	quit(0)
