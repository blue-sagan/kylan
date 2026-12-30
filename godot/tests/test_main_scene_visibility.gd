extends SceneTree

func _initialize() -> void:
    var packed_scene := load("res://scenes/main.tscn") as PackedScene
    if packed_scene == null:
        push_error("FAIL: Could not load the main scene.")
        quit(1)
        return

    var world := packed_scene.instantiate() as Node3D
    if world == null:
        push_error("FAIL: Main scene root is not a Node3D.")
        quit(1)
        return

    if not world.visible:
        push_error("FAIL: Main world root is hidden; the game cannot render.")
        world.free()
        quit(1)
        return

    root.add_child(world)
    await process_frame
    var player := world.get_node_or_null("Player") as CharacterBody3D
    if player == null:
        push_error("FAIL: Main world did not create the playable player.")
        world.queue_free()
        quit(1)
        return

    var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
    var city_builder := world.get_node_or_null("KaloCity")
    if camera == null or city_builder == null:
        push_error("FAIL: Player camera or Kalo City streaming root is missing.")
        world.queue_free()
        quit(1)
        return
    var active_city_chunks: Dictionary = city_builder.get("_active_city_chunks")
    if active_city_chunks.is_empty() or active_city_chunks.size() > 9:
        push_error("FAIL: Kalo City must have a non-empty, bounded active chunk neighbourhood around the player.")
        world.queue_free()
        quit(1)
        return
    if int(city_builder.get("building_count")) < 2000:
        push_error("FAIL: Kalo City spatial partitioning must preserve the generated building population.")
        world.queue_free()
        quit(1)
        return
    var visible_building_vertices := 0
    var visible_city_bounds := AABB()
    var has_city_bounds := false
    for chunk_key in active_city_chunks:
        var city_chunk: Node = active_city_chunks[chunk_key]
        var city_buildings := city_chunk.get_node_or_null("Buildings") as MeshInstance3D
        if city_buildings == null or city_buildings.mesh == null:
            continue
        visible_building_vertices += city_buildings.mesh.surface_get_array_len(0)
        var chunk_bounds := city_buildings.global_transform * city_buildings.get_aabb()
        if has_city_bounds:
            visible_city_bounds = visible_city_bounds.merge(chunk_bounds)
        else:
            visible_city_bounds = chunk_bounds
            has_city_bounds = true
    if visible_building_vertices <= 0 or not has_city_bounds:
        push_error("FAIL: Active streamed Kalo City chunks must contain visible building geometry.")
        world.queue_free()
        quit(1)
        return
    var city_target := Vector3(4200.0, 1150.0, -100.0)
    var to_city := (city_target - camera.global_position).normalized()
    var camera_forward := (-camera.global_transform.basis.z).normalized()
    if camera_forward.dot(to_city) < 0.95:
        push_error("FAIL: Player camera is not oriented toward Kalo City.")
        world.queue_free()
        quit(1)
        return
    if visible_city_bounds.size.x <= 0.0 or visible_city_bounds.size.z <= 0.0:
        push_error("FAIL: Active Kalo City chunk bounds must contain non-degenerate building geometry.")
        world.queue_free()
        quit(1)
        return

    var spawn_map_x := (player.position.x + 15000.0) / 1000.0
    var spawn_map_y := (15000.0 - player.position.z) / 1000.0
    if not is_equal_approx(spawn_map_x, 18.125) or not is_equal_approx(spawn_map_y, 15.125):
        push_error("FAIL: Player must spawn inside Kalo City near the central urban district.")
        world.queue_free()
        quit(1)
        return
    if not is_equal_approx(player.rotation.y, -PI * 0.5):
        push_error("FAIL: Player must face east toward the Kalo City centre on spawn.")
        world.queue_free()
        quit(1)
        return

    print("PASS: Main world is visible and the player spawns facing Kalo City.")
    world.free()
    quit(0)
