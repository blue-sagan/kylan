extends SceneTree


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var packed := load("res://scenes/assets/wildlife/african_elephant.tscn") as PackedScene
    assert(packed != null, "African elephant scene must load")
    var elephant := packed.instantiate() as CharacterBody3D
    assert(elephant != null, "African elephant must instantiate")
    elephant.set("idle_duration_min", 1.0)
    elephant.set("idle_duration_max", 1.0)
    elephant.set("wander_radius", 8.0)
    root.add_child(elephant)

    var start := elephant.global_position
    for _frame in range(120):
        await physics_frame
    var wander_delta := Vector2(elephant.global_position.x - start.x, elephant.global_position.z - start.z).length()
    assert(wander_delta > 0.4, "The elephant must move toward its wander target even without a baked NavigationRegion3D")

    var threat_position := elephant.global_position + Vector3(0.0, 0.0, 5.0)
    var flee_start := elephant.global_position
    elephant.call("react_to_threat", threat_position)
    for _frame in range(30):
        await physics_frame
    var moved_from_threat := elephant.global_position.distance_to(flee_start)
    assert(moved_from_threat > 0.5, "The elephant must move away from a threat without a baked NavigationRegion3D")
    assert(str(elephant.call("get_wildlife_state_name")) == "flee", "The threat response must retain its flee state")

    print("ELEPHANT_FALLBACK_STEERING_TESTS=PASS (wandering and threat escape without baked navigation)")
    elephant.queue_free()
    await process_frame
    quit(0)
