extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	world.add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100,100)
	mesh.mesh = plane
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(100,.2,100)
	collision.shape = shape
	collision.position.y = -.1
	ground.add_child(collision)
	var packed := load("res://scenes/assets/kivala_commuter_minibus.tscn") as PackedScene
	assert(packed != null,"Minibus scene must load for physics test")
	var vehicle := packed.instantiate() as VehicleBody3D
	world.add_child(vehicle)
	vehicle.position = Vector3(0,.08,0)
	vehicle.set_physics_process(false)
	vehicle.brake = 0.0
	for _i in range(60):
		await physics_frame
	vehicle.engine_force = 2400.0
	for _i in range(240):
		await physics_frame
	vehicle.engine_force = 0.0
	var distance := absf(vehicle.global_position.z)
	var speed := vehicle.linear_velocity.length()
	assert(distance > .5 or speed > .8,"Minibus must accelerate under engine force (distance=%.2f speed=%.2f)" % [distance,speed])
	var player := CharacterBody3D.new()
	world.add_child(player)
	player.position = vehicle.global_position + Vector3(3,0,0)
	var entered: bool = bool(vehicle.call("interact_with_player",player))
	assert(entered,"Minibus must accept a nearby CharacterBody3D driver")
	assert(vehicle.get("driver") == player,"Minibus must retain its driver")
	assert(vehicle.get_node("CameraRig/Camera3D").current,"Minibus camera must activate on entry")
	vehicle.call("exit_vehicle")
	assert(vehicle.get("driver") == null,"Minibus must clear driver on exit")
	assert(player.visible,"Player must become visible after exit")
	var damaged: bool = bool(vehicle.call("apply_vehicle_damage",20.0,"test"))
	assert(damaged and is_equal_approx(float(vehicle.call("get_vehicle_health")),80.0),"Minibus damage must be tracked")
	assert(vehicle.call("repair_vehicle",10.0),"Minibus must support repairs")
	assert(is_equal_approx(float(vehicle.call("get_vehicle_health")),90.0),"Minibus repair must restore health")
	print("KIVALA_COMMUTER_MINIBUS_DRIVE_TESTS=PASS distance=%.2fm speed=%.2fmps entry=1 exit=1 damage=1 repair=1" % [distance,speed])
	world.queue_free()
	await process_frame
	quit(0)
