extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null, "Main world scene must load")
	var world := main_scene.instantiate() as Node3D
	assert(world != null, "Main world must instantiate")
	root.add_child(world)

	for _frame in range(12):
		await process_frame
	await physics_frame

	var placement := world.get_node_or_null("ExecutiveSUVPlacement")
	assert(placement != null, "Main world must include executive SUV placement")
	var vehicle := placement.get_node_or_null("Kalo_KivalaExecutiveSUV") as VehicleBody3D
	assert(vehicle != null, "Executive SUV must be placed in the live Kalo world")
	assert(vehicle.is_in_group("drivable_vehicles"), "Placed SUV must register as drivable")
	assert(vehicle.get_node_or_null("BodyVisual") != null, "Placed SUV must contain imported body")
	assert(vehicle.get_node_or_null("Collision") is CollisionShape3D, "Placed SUV must have chassis collision")
	for wheel_name in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
		assert(vehicle.get_node_or_null(wheel_name) is VehicleWheel3D, "Placed SUV needs four physics wheels")

	var utility_placement := world.get_node_or_null("VehiclePlacement")
	var utility := utility_placement.get_node_or_null("Kalo_KivalaRanger4x4") as VehicleBody3D
	assert(utility != null, "Existing utility 4x4 must remain placed")
	assert(vehicle.global_position.distance_to(utility.global_position) >= 7.5, "SUV must not overlap the utility 4x4")

	var city := world.get_node_or_null("KaloCity")
	assert(city != null, "Kalo City must exist")
	var map_position := Vector2((vehicle.global_position.x + 15000.0) / 1000.0, (15000.0 - vehicle.global_position.z) / 1000.0)
	assert(bool(city.call("_is_inside_city", map_position)), "SUV must be inside Kalo City")

	print("KIVALA_EXECUTIVE_SUV_LIVE_WORLD_TESTS=PASS (main scene, Kalo placement, utility vehicle clearance, body, chassis and four physics wheels)")
	world.queue_free()
	await process_frame
	quit(0)
