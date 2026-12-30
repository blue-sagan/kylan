extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var vehicle_scene := load("res://scenes/assets/kivala_utility_4x4.tscn") as PackedScene
	var player_scene := load("res://scenes/player.tscn") as PackedScene
	var station_script := load("res://scripts/vehicle_repair_station.gd") as Script
	if vehicle_scene == null or player_scene == null or station_script == null:
		push_error("FAIL: Vehicle, player or repair station resource is unavailable.")
		quit(1)
		return
	var world := Node3D.new()
	root.add_child(world)
	var vehicle := vehicle_scene.instantiate() as VehicleBody3D
	vehicle.position = Vector3.ZERO
	world.add_child(vehicle)
	var station := station_script.new() as Node3D
	station.position = Vector3(4.8, 0.0, 0.0)
	world.add_child(station)
	var player := player_scene.instantiate() as CharacterBody3D
	player.position = Vector3(4.8, 0.0, 3.0)
	world.add_child(player)
	await process_frame
	vehicle.call("apply_vehicle_damage", 50.0, "repair-station-test")
	if float(vehicle.call("get_vehicle_health")) != 50.0:
		push_error("FAIL: Repair test setup must apply vehicle damage.")
		world.queue_free(); quit(1); return
	if not bool(player.call("interact_with_nearest_civilian", 3.5)):
		push_error("FAIL: Player E interaction must reach the nearby vehicle repair station.")
		world.queue_free(); quit(1); return
	if not is_equal_approx(float(vehicle.call("get_vehicle_health")), 100.0):
		push_error("FAIL: Repair station interaction must restore vehicle to full health.")
		world.queue_free(); quit(1); return
	vehicle.call("apply_vehicle_damage", 25.0, "repair-station-test")
	vehicle.linear_velocity = Vector3(4.0, 0.0, 0.0)
	if bool(station.call("interact_with_player", player)) or not is_equal_approx(float(vehicle.call("get_vehicle_health")), 75.0):
		push_error("FAIL: Moving vehicles must not be repaired.")
		world.queue_free(); quit(1); return
	vehicle.linear_velocity = Vector3.ZERO
	if not bool(vehicle.call("interact_with_player", player)):
		push_error("FAIL: Player must be able to enter the vehicle to test occupied repair rejection.")
		world.queue_free(); quit(1); return
	if bool(station.call("interact_with_player", player)) or not is_equal_approx(float(vehicle.call("get_vehicle_health")), 75.0):
		push_error("FAIL: Occupied vehicles must not be repaired at the station.")
		world.queue_free(); quit(1); return
	vehicle.call("exit_vehicle")
	player.global_position = Vector3(45.0, 0.0, 45.0)
	if bool(station.call("interact_with_player", player)):
		push_error("FAIL: Repair station must reject players outside interaction range.")
		world.queue_free(); quit(1); return
	world.queue_free()
	await process_frame
	print("VEHICLE_REPAIR_STATION_TESTS=PASS (player E interaction, full repair, moving/occupied/range rejection)")
	quit(0)
