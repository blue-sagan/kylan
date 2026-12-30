extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/assets/kivala_utility_4x4.tscn") as PackedScene
    assert(packed != null, "Kivala Ranger 4x4 scene must load")
    var vehicle := packed.instantiate() as VehicleBody3D
    assert(vehicle != null, "Vehicle scene root must be VehicleBody3D")
    root.add_child(vehicle)
    await process_frame
    assert(vehicle.get_node_or_null("BodyVisual") != null, "Vehicle must have LOD0 body")
    assert(vehicle.get_node_or_null("BodyVisualLOD1") != null, "Vehicle must have LOD1 body")
    assert(vehicle.get_node_or_null("Collision") is CollisionShape3D, "Vehicle must have chassis collision")
    assert(vehicle.get_node_or_null("FrontLeftWheel") is VehicleWheel3D, "Front-left wheel physics must exist")
    assert(vehicle.get_node_or_null("FrontRightWheel") is VehicleWheel3D, "Front-right wheel physics must exist")
    assert(vehicle.get_node_or_null("RearLeftWheel") is VehicleWheel3D, "Rear-left wheel physics must exist")
    assert(vehicle.get_node_or_null("RearRightWheel") is VehicleWheel3D, "Rear-right wheel physics must exist")
    assert(vehicle.get_node_or_null("CameraRig/Camera3D") is Camera3D, "Vehicle chase camera must exist")
    assert(root.get_tree().get_nodes_in_group("drivable_vehicles").has(vehicle), "Vehicle must register as drivable")
    assert(_count_meshes(vehicle.get_node("BodyVisual")) >= 1, "Body GLB must import as mesh")
    for wheel_name in ["FrontLeftWheel","FrontRightWheel","RearLeftWheel","RearRightWheel"]:
        var wheel := vehicle.get_node(wheel_name) as VehicleWheel3D
        assert(wheel.use_as_traction, "%s must provide traction" % wheel_name)
        assert(_count_meshes(wheel) >= 2, "%s must contain LOD0 and LOD1 wheel visuals" % wheel_name)
    print("KIVALA_4X4_SCENE_TESTS=PASS wheels=4 body_lod=present wheel_lod=present")
    vehicle.queue_free()
    await process_frame
    quit(0)

func _count_meshes(node: Node) -> int:
    var count := 1 if node is MeshInstance3D else 0
    for child in node.get_children():
        count += _count_meshes(child)
    return count
