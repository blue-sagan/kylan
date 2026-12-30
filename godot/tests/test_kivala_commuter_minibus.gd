extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/kivala_commuter_minibus.tscn") as PackedScene
	assert(packed != null,"Mwangaza Shuttle scene must load")
	var vehicle := packed.instantiate() as VehicleBody3D
	assert(vehicle != null,"Minibus root must be VehicleBody3D")
	root.add_child(vehicle)
	await process_frame
	assert(vehicle.is_in_group("drivable_vehicles"),"Minibus must join shared drivable vehicle group")
	assert(vehicle.get_node_or_null("BodyVisual") != null,"Minibus body must be present")
	assert(vehicle.get_node_or_null("BodyVisualLOD1") != null,"Minibus LOD1 body must be present")
	assert(vehicle.get_node_or_null("CameraRig/Camera3D") is Camera3D,"Minibus must have a driving camera")
	assert(vehicle.get_node_or_null("Headlights/LeftHeadlight") is SpotLight3D,"Left headlight must exist")
	assert(vehicle.get_node_or_null("Headlights/RightHeadlight") is SpotLight3D,"Right headlight must exist")
	assert(vehicle.get_node_or_null("BrakeLights/LeftBrakeLight") is OmniLight3D,"Left brake light must exist")
	assert(vehicle.get_node_or_null("BrakeLights/RightBrakeLight") is OmniLight3D,"Right brake light must exist")
	for wheel_name in ["FrontLeftWheel","FrontRightWheel","RearLeftWheel","RearRightWheel"]:
		var wheel := vehicle.get_node_or_null(wheel_name) as VehicleWheel3D
		assert(wheel != null,"%s must be a VehicleWheel3D" % wheel_name)
		assert(wheel.get_node_or_null("WheelVisual") != null,"%s needs a visible wheel" % wheel_name)
	assert(vehicle.get_node("FrontLeftWheel").use_as_steering)
	assert(vehicle.get_node("FrontRightWheel").use_as_steering)
	assert(vehicle.get_node("RearLeftWheel").use_as_traction)
	assert(vehicle.get_node("RearRightWheel").use_as_traction)
	assert(vehicle.get_node("Collision") is CollisionShape3D,"Minibus needs a chassis collision shape")
	assert(vehicle.get("max_speed_mps") <= 23.0,"Commuter minibus should have a bus-appropriate speed cap")
	print("KIVALA_COMMUTER_MINIBUS_ASSET_TESTS=PASS wheels=4 steering=2 traction=2 camera=1 lights=4 LOD=1 collision=1")
	vehicle.queue_free()
	await process_frame
	quit(0)
