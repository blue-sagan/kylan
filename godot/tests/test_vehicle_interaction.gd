extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var player_scene := load("res://scenes/player.tscn") as PackedScene
    var vehicle_scene := load("res://scenes/assets/kivala_utility_4x4.tscn") as PackedScene
    assert(player_scene != null, "Player scene must load")
    assert(vehicle_scene != null, "Vehicle scene must load")
    var world := Node3D.new()
    root.add_child(world)
    var vehicle := vehicle_scene.instantiate() as VehicleBody3D
    world.add_child(vehicle)
    var player := player_scene.instantiate() as CharacterBody3D
    world.add_child(player)
    vehicle.position = Vector3.ZERO
    player.global_position = Vector3(0, 0, 2.2)
    await process_frame
    await physics_frame
    var entered := bool(player.call("interact_with_nearest_civilian"))
    assert(entered, "Player interact action must enter the nearby drivable vehicle")
    assert(vehicle.get("driver") == player, "Vehicle must retain the player as driver")
    assert(not player.visible, "Player avatar must be hidden while driving")
    var vehicle_camera := vehicle.get_node("CameraRig/Camera3D") as Camera3D
    var player_camera := player.get_node("Head/Camera3D") as Camera3D
    assert(vehicle_camera.current, "Vehicle chase camera must become active")
    assert(not player_camera.current, "Player camera must be inactive while driving")
    vehicle.call("exit_vehicle")
    assert(vehicle.get("driver") == null, "Vehicle must release the driver on exit")
    assert(player.visible, "Player avatar must become visible on exit")
    assert(player_camera.current, "Player camera must reactivate on exit")
    print("VEHICLE_INTERACTION_TESTS=PASS enter=ok exit=ok cameras=switched")
    world.queue_free()
    await process_frame
    quit(0)
