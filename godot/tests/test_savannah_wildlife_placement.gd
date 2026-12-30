extends SceneTree


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    assert(packed != null, "Main scene must load")
    var world := packed.instantiate() as Node3D
    root.add_child(world)
    await process_frame
    await process_frame
    await process_frame
    await process_frame

    var placement := world.get_node_or_null("WildlifePlacement") as Node3D
    assert(placement != null, "Main world must contain the savannah wildlife placement component")
    var elephant := placement.get_node_or_null("Kivala_Savannah_Elephant") as CharacterBody3D
    assert(elephant != null, "The African elephant must be placed in the live savannah world")
    assert(elephant.is_in_group("wildlife_animals"), "The elephant must register with the wildlife group")
    assert(elephant.is_in_group("world_stream_anchors"), "The elephant must retain its remote home terrain chunk")
    var habitat_chunks: Dictionary = world.get("_terrain_chunks")
    assert(habitat_chunks.has("3:4"), "The elephant habitat's terrain chunk must be retained by the world streamer")
    var habitat_chunk := habitat_chunks["3:4"] as Node3D
    assert(habitat_chunk != null and habitat_chunk.get_node_or_null("Collision") is StaticBody3D, "The elephant habitat must have streamed terrain collision")
    assert(elephant.has_method("get_wildlife_state_name"), "The elephant must use its wildlife controller")
    assert(elephant.has_method("react_to_threat"), "The elephant must react to threats")
    var lion := placement.get_node_or_null("Kivala_Savannah_Lion") as CharacterBody3D
    assert(lion != null, "The African savannah lion must be placed in its verified habitat")
    assert(lion.is_in_group("wildlife_animals") and lion.is_in_group("world_stream_anchors"), "The lion must register as a retained wildlife habitat anchor")
    assert(habitat_chunks.has("3:6"), "The lion habitat terrain chunk must be retained by the world streamer")
    assert(lion.has_method("get_wildlife_state_name") and lion.has_method("react_to_threat"), "The lion must use the wildlife controller")

    var lion_map_position := Vector2((lion.global_position.x + 15000.0) / 1000.0, (15000.0 - lion.global_position.z) / 1000.0)
    assert(lion_map_position.distance_to(Vector2(15.125, 9.625)) < 0.01, "Lion must remain at its checked savannah habitat anchor")

    var map_position := Vector2((elephant.global_position.x + 15000.0) / 1000.0, (15000.0 - elephant.global_position.z) / 1000.0)
    assert(map_position.distance_to(Vector2(11.875, 8.125)) < 0.01, "Elephant must use the validated savannah habitat anchor")
    var col := clampi(floori(map_position.x * 4.0), 0, 119)
    var row := clampi(floori(map_position.y * 4.0), 0, 119)
    assert(str(world.get("landcover")[row][col]) == "savanna", "Elephant must spawn on a savannah cell")
    var expected_height := float(world.call("_height_at_cell_offset", row, col, map_position.x * 4.0 - float(col), map_position.y * 4.0 - float(row)))
    assert(absf(elephant.global_position.y - expected_height) < 0.25, "Elephant must align with sampled terrain height")

    elephant.call("react_to_threat", elephant.global_position + Vector3(0.0, 0.0, 5.0))
    assert(str(elephant.call("get_wildlife_state_name")) == "flee", "The live elephant must enter flee state when threatened")

    print("SAVANNA_WILDLIFE_PLACEMENT_TESTS=PASS (elephant+lion biome anchors, elevation alignment, retained habitats, wildlife groups, threat response)")
    world.queue_free()
    await process_frame
    quit(0)
