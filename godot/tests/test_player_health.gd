extends SceneTree

func _initialize() -> void:
    var packed_scene := load("res://scenes/player.tscn") as PackedScene
    if packed_scene == null:
        push_error("FAIL: Could not load player scene.")
        quit(1)
        return

    var player: Node3D = packed_scene.instantiate()
    root.add_child(player)

    for method_name in ["get_health", "get_max_health", "apply_damage", "heal", "is_alive"]:
        if not player.has_method(method_name):
            push_error("FAIL: Player health API is missing " + method_name + ".")
            player.queue_free()
            quit(1)
            return

    if not is_equal_approx(float(player.call("get_health")), 100.0):
        push_error("FAIL: Player must start at 100 health.")
        player.queue_free()
        quit(1)
        return
    if not is_equal_approx(float(player.call("get_max_health")), 100.0):
        push_error("FAIL: Player maximum health must be 100.")
        player.queue_free()
        quit(1)
        return

    player.call("apply_damage", 35.0)
    if not is_equal_approx(float(player.call("get_health")), 65.0):
        push_error("FAIL: Player damage was not applied.")
        player.queue_free()
        quit(1)
        return

    player.call("heal", 20.0)
    if not is_equal_approx(float(player.call("get_health")), 85.0):
        push_error("FAIL: Player healing was not applied.")
        player.queue_free()
        quit(1)
        return

    player.call("apply_damage", 200.0)
    if float(player.call("get_health")) != 0.0 or bool(player.call("is_alive")):
        push_error("FAIL: Player death state is incorrect.")
        player.queue_free()
        quit(1)
        return

    player.call("heal", 150.0)
    if not is_equal_approx(float(player.call("get_health")), 100.0) or not bool(player.call("is_alive")):
        push_error("FAIL: Player revive/heal must clamp to maximum health.")
        player.queue_free()
        quit(1)
        return

    player.queue_free()
    print("PLAYER_HEALTH_TESTS=PASS (5 API methods, damage, healing, death and recovery)")
    quit(0)
