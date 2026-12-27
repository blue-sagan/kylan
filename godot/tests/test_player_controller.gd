extends SceneTree

func _initialize():
    var failures := 0
    if not ClassDB.class_exists("KylanPlayer"):
        push_error("KylanPlayer GDExtension class is not registered")
        quit(1)
        return
    var player = ClassDB.instantiate("KylanPlayer")
    if not (player is CharacterBody3D):
        push_error("KylanPlayer must extend CharacterBody3D")
        player.free()
        quit(1)
        return
    if not is_equal_approx(player.move_speed, 5.0):
        push_error("Default walk speed must be 5 m/s")
        failures += 1
    var forward: Vector3 = player.calculate_planar_velocity(Vector2(0, -1), 0.0, false)
    if not forward.is_equal_approx(Vector3(0, 0, -5)):
        push_error("Forward input must produce -Z movement at walk speed")
        failures += 1
    var right: Vector3 = player.calculate_planar_velocity(Vector2(1, 0), 0.0, false)
    if not right.is_equal_approx(Vector3(5, 0, 0)):
        push_error("Right input must produce +X movement")
        failures += 1
    var diagonal: Vector3 = player.calculate_planar_velocity(Vector2(1, -1), 0.0, false)
    if not is_equal_approx(diagonal.length(), 5.0):
        push_error("Diagonal movement must be normalized to walk speed")
        failures += 1
    var sprint: Vector3 = player.calculate_planar_velocity(Vector2(0, -1), 0.0, true)
    if not is_equal_approx(sprint.length(), 7.75):
        push_error("Sprint speed must apply the 1.55 multiplier")
        failures += 1
    player.free()
    if failures == 0:
        print("PLAYER_CONTROLLER_TESTS=PASS (5 assertions)")
    quit(1 if failures > 0 else 0)
