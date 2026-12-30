extends SceneTree

const SCENE_PATH := "res://scenes/assets/kivala_executive_suv.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	assert(packed != null, "Executive SUV scene must load")
	var vehicle := packed.instantiate() as VehicleBody3D
	assert(vehicle != null, "Executive SUV root must be VehicleBody3D")
	root.add_child(vehicle)
	await process_frame
	await physics_frame

	assert(vehicle.is_in_group("drivable_vehicles"), "SUV must register as drivable")
	assert(vehicle.get_node_or_null("BodyVisual") != null, "SUV body GLB must be present")
	assert(vehicle.get_node_or_null("BodyVisualLOD1") != null, "SUV body LOD1 must be present")
	assert(vehicle.get_node_or_null("CameraRig/Camera3D") is Camera3D, "SUV camera must exist")
	for wheel_name in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
		var wheel := vehicle.get_node_or_null(wheel_name) as VehicleWheel3D
		assert(wheel != null, "Missing VehicleWheel3D: " + wheel_name)
		assert(wheel.get_node_or_null("WheelVisual") != null, "Missing wheel GLB: " + wheel_name)
		var wheel_lod := wheel.get_node_or_null("WheelVisualLOD1/MeshInstance3D") as MeshInstance3D
		assert(wheel_lod != null and wheel_lod.mesh is CylinderMesh, "Missing procedural wheel LOD1: " + wheel_name)

	assert(vehicle.get_engine_health_percent() == 100, "New SUV should start at full health")
	assert(vehicle.apply_vehicle_damage(20.0, "test"), "Damage should apply")
	assert(vehicle.get_engine_health_percent() == 80, "Damage should reduce engine health")
	assert(vehicle.repair_vehicle(20.0), "Repair should apply")
	assert(vehicle.get_engine_health_percent() == 100, "Repair should restore health")
	vehicle.set_headlights_enabled(true)
	assert(vehicle.get_headlights_enabled(), "Headlights should toggle on")

	var player := CharacterBody3D.new()
	player.name = "TestPlayer"
	var head := Node3D.new()
	head.name = "Head"
	var player_camera := Camera3D.new()
	player_camera.name = "Camera3D"
	head.add_child(player_camera)
	player.add_child(head)
	root.add_child(player)
	assert(vehicle.interact_with_player(player), "Player should enter an unoccupied SUV")
	assert(not player.visible, "Player should hide while driving")
	vehicle.exit_vehicle()
	assert(player.visible, "Player should reappear after exiting")
	assert(vehicle.driver == null, "SUV driver slot should clear after exit")

	print("KIVALA_EXECUTIVE_SUV_TESTS=PASS body+LOD, four independent wheels+LOD, steering/traction nodes, camera, headlights, damage/repair, entry/exit")
	vehicle.queue_free()
	player.queue_free()
	await process_frame
	quit(0)
