extends SceneTree


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var main_scene := load("res://scenes/main.tscn") as PackedScene
    assert(main_scene != null, "Main world scene must load")
    var world := main_scene.instantiate() as Node3D
    assert(world != null, "Main world must instantiate")
    root.add_child(world)

    await process_frame
    await process_frame
    await process_frame

    var vehicle_placement := world.get_node_or_null("VehiclePlacement") as Node3D
    assert(vehicle_placement != null, "Main world must contain the live vehicle placement component")

    await process_frame
    await process_frame
    await physics_frame

    var vehicle := vehicle_placement.get_node_or_null("Kalo_KivalaRanger4x4") as VehicleBody3D
    assert(vehicle != null, "Vehicle placement must add the Kivala Ranger to the live world")
    assert(vehicle.is_in_group("drivable_vehicles"), "Placed 4x4 must register as a drivable vehicle")
    assert(vehicle.get_node_or_null("Collision") is CollisionShape3D, "Placed 4x4 must have a chassis collision proxy")
    assert(vehicle.get_node_or_null("BodyVisual") != null, "Placed 4x4 must include its imported body GLB")
    for wheel_name in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
        assert(vehicle.get_node_or_null(wheel_name) is VehicleWheel3D, "All four physics wheels must exist: " + wheel_name)

    var city := world.get_node_or_null("KaloCity")
    assert(city != null, "Vehicle placement must use the live Kalo city")
    var map_position := Vector2((vehicle.global_position.x + 15000.0) / 1000.0, (15000.0 - vehicle.global_position.z) / 1000.0)
    assert(bool(city.call("_is_inside_city", map_position)), "The 4x4 must be parked within Kalo City")
    assert(map_position.distance_to(Vector2(18.217, 15.163)) < 0.2, "The 4x4 must be in the Kalo market district")
    var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
    var shop := shop_placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    assert(shop != null and vehicle.global_position.distance_to(shop.global_position) >= 18.0, "The 4x4 must have safe clearance from the market shop")
    var stall_placement := world.get_node_or_null("MarketStallPlacement")
    var stall := stall_placement.get_node_or_null("Kalo_FreshProduceStall") as Node3D
    assert(stall != null and vehicle.global_position.distance_to(stall.global_position) >= 18.0, "The 4x4 must have safe clearance from the produce stall")

    var ground_height := float(world.call("_height_at_cell_offset", floori(map_position.y * 4.0), floori(map_position.x * 4.0), map_position.x * 4.0 - floori(map_position.x * 4.0), map_position.y * 4.0 - floori(map_position.y * 4.0)))
    assert(absf(vehicle.global_position.y - (ground_height + 0.03)) < 0.01, "The 4x4 must align with the sampled terrain height")

    print("KIVALA_4X4_LIVE_PLACEMENT_TESTS=PASS (Kalo market parcel, ground alignment, shop/stall clearance, body, chassis and four drivable wheels)")
    world.queue_free()
    await process_frame
    quit(0)
