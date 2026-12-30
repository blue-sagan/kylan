extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	world.add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	ground_mesh.mesh = plane
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(120, 0.2, 120)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground.add_child(ground_collision)

	var packed := load("res://scenes/assets/kivala_executive_suv.tscn") as PackedScene
	assert(packed != null, "Executive SUV scene must load")
	var vehicle := packed.instantiate() as VehicleBody3D
	assert(vehicle != null, "Executive SUV must be a VehicleBody3D")
	world.add_child(vehicle)
	vehicle.position = Vector3(0, 0.05, 0)
	vehicle.set_physics_process(false)
	vehicle.brake = 0.0
	for _frame in range(60):
		await physics_frame
	print("SUV_WHEEL_CONTACTS_BEFORE=", [vehicle.get_node("FrontLeftWheel").is_in_contact(), vehicle.get_node("FrontRightWheel").is_in_contact(), vehicle.get_node("RearLeftWheel").is_in_contact(), vehicle.get_node("RearRightWheel").is_in_contact()])
	vehicle.engine_force = 5500.0
	for _frame in range(240):
		await physics_frame
	vehicle.engine_force = 0.0
	var moved_distance := absf(vehicle.global_position.z)
	var speed := vehicle.linear_velocity.length()
	print("SUV_WHEEL_CONTACTS_AFTER=", [vehicle.get_node("FrontLeftWheel").is_in_contact(), vehicle.get_node("FrontRightWheel").is_in_contact(), vehicle.get_node("RearLeftWheel").is_in_contact(), vehicle.get_node("RearRightWheel").is_in_contact()])
	assert(moved_distance > 0.75 or speed > 1.0, "Executive SUV must move under engine force (distance=%.2f speed=%.2f)" % [moved_distance, speed])
	print("KIVALA_EXECUTIVE_SUV_DRIVE_TESTS=PASS distance=%.2fm speed=%.2fmps" % [moved_distance, speed])
	world.queue_free()
	await process_frame
	quit(0)
