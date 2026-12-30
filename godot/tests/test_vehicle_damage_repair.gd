extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/assets/kivala_utility_4x4.tscn") as PackedScene
	if scene == null:
		push_error("FAIL: Kivala Ranger 4x4 scene could not be loaded.")
		quit(1)
		return
	var vehicle := scene.instantiate() as VehicleBody3D
	if not vehicle.has_method("apply_vehicle_damage") or not vehicle.has_method("repair_vehicle") or not vehicle.has_method("get_vehicle_health"):
		push_error("FAIL: Drivable vehicle must expose damage, repair and health APIs.")
		quit(1)
		return
	if int(vehicle.call("get_vehicle_health")) != 100:
		push_error("FAIL: A new vehicle must begin at 100 health.")
		quit(1)
		return
	if bool(vehicle.call("apply_vehicle_damage", -5.0)) or bool(vehicle.call("apply_vehicle_damage", 0.0)):
		push_error("FAIL: Non-positive damage must not be accepted.")
		quit(1)
		return
	if not bool(vehicle.call("apply_vehicle_damage", 35.0)) or int(vehicle.call("get_vehicle_health")) != 65:
		push_error("FAIL: Positive damage must reduce vehicle health by the exact amount.")
		quit(1)
		return
	if int(vehicle.call("get_engine_health_percent")) != 65:
		push_error("FAIL: Vehicle engine-health factor must follow remaining durability.")
		quit(1)
		return
	if not bool(vehicle.call("apply_vehicle_damage", 1000.0)) or int(vehicle.call("get_vehicle_health")) != 0 or not bool(vehicle.call("is_vehicle_disabled")):
		push_error("FAIL: Lethal damage must clamp at zero and disable the vehicle.")
		quit(1)
		return
	if bool(vehicle.call("repair_vehicle", 0.0)) or bool(vehicle.call("repair_vehicle", -10.0)):
		push_error("FAIL: Invalid repairs must be rejected.")
		quit(1)
		return
	if not bool(vehicle.call("repair_vehicle", 40.0)) or int(vehicle.call("get_vehicle_health")) != 40 or bool(vehicle.call("is_vehicle_disabled")):
		push_error("FAIL: Partial repair must restore durability and re-enable the vehicle.")
		quit(1)
		return
	if not bool(vehicle.call("repair_vehicle", 100.0)) or int(vehicle.call("get_vehicle_health")) != 100:
		push_error("FAIL: Repair must clamp at maximum vehicle health.")
		quit(1)
		return
	print("VEHICLE_DAMAGE_REPAIR_TESTS=PASS (damage bounds, engine-health scaling, disabled state, partial/full repair)")
	vehicle.free()
	quit(0)
