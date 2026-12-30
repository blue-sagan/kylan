extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert(packed != null,"Kivala main world must load")
	var world := packed.instantiate() as Node3D
	assert(world != null,"Kivala main world must instantiate")
	root.add_child(world)
	var placement := world.get_node_or_null("MwangazaCommuterMinibusDeployment") as Node3D
	assert(placement != null,"Main world must include the minibus deployment scene")
	var minibus: VehicleBody3D
	for _frame in range(480):
		await process_frame
		minibus = placement.get_node_or_null("Kalo_MwangazaCommuterMinibus") as VehicleBody3D
		if minibus != null:
			break
	assert(minibus != null,"Mwangaza commuter minibus must spawn at the live Kalo terminal")
	var terminal := world.get_node_or_null("BusTerminalPlacement/Kalo_RegionalBusTerminal") as Node3D
	assert(terminal != null,"Live regional terminal must exist")
	var local_position := terminal.to_local(minibus.global_position)
	assert(local_position.distance_to(Vector3(-12.0,0.04,1.0)) < 0.1,"Minibus must occupy the clear covered bus bay")
	assert(minibus.get_node_or_null("BodyVisual") != null,"Placed minibus must have its visual body")
	assert(minibus.is_in_group("drivable_vehicles"),"Placed minibus must be discoverable by vehicle interaction")
	print("KIVALA_COMMUTER_MINIBUS_LIVE_WORLD_TESTS=PASS terminal=1 bay=1 vehicle_group=1")
	world.queue_free()
	await process_frame
	quit(0)
