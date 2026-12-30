extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for i in range(6): await process_frame
	var vehicles := get_nodes_in_group("drivable_vehicles")
	print("DRIVABLE_VEHICLES=",vehicles.size())
	for vehicle in vehicles: print("VEHICLE_PATH=",vehicle.get_path()," POS=",vehicle.global_position," GROUPS=",vehicle.get_groups())
	world.queue_free(); await process_frame; quit(0)
