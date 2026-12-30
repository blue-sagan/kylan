extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for i in range(8): await process_frame
	var vehicle_placement := world.get_node_or_null("VehiclePlacement")
	var station := world.get_node_or_null("VehiclePlacement/Kalo_VehicleRepairStation")
	print("REPAIR_STATION_PRESENT=",station!=null," GROUPED=",get_nodes_in_group("vehicle_repair_stations").size()," VEHICLES=",get_nodes_in_group("drivable_vehicles").size())
	world.queue_free(); await process_frame; quit(0)
