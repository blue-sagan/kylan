extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://scenes/assets/kivala_utility_4x4.tscn") as PackedScene
	if scene == null:
		push_error("FAIL: Vehicle scene is unavailable.")
		quit(1)
		return
	var world := Node3D.new()
	root.add_child(world)
	var vehicle := scene.instantiate() as VehicleBody3D
	world.add_child(vehicle)
	await process_frame
	if vehicle.get_node_or_null("DamageSmoke") == null:
		push_error("FAIL: Vehicle must create a bounded damage smoke effect node.")
		world.queue_free(); quit(1); return
	if not vehicle.call("apply_vehicle_damage", 70.0, "test"):
		push_error("FAIL: Severe vehicle damage must be accepted.")
		world.queue_free(); quit(1); return
	var smoke := vehicle.get_node("DamageSmoke") as CPUParticles3D
	if not smoke.emitting:
		push_error("FAIL: Severe damage must enable the smoke feedback effect.")
		world.queue_free(); quit(1); return
	if smoke.amount > 24 or smoke.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		push_error("FAIL: Damage smoke must remain bounded and shadowless for low-end hardware.")
		world.queue_free(); quit(1); return
	vehicle.call("repair_vehicle", 40.0)
	if smoke.emitting:
		push_error("FAIL: Repair above the severe-damage threshold must clear smoke emission.")
		world.queue_free(); quit(1); return
	vehicle.linear_velocity = Vector3(18.0, 0.0, 0.0)
	vehicle.call("_physics_process", 0.016)
	var impact_body := StaticBody3D.new()
	vehicle.call("_on_vehicle_body_entered", impact_body)
	var collision_damaged_health := float(vehicle.call("get_vehicle_health"))
	if collision_damaged_health >= 70.0 or collision_damaged_health <= 0.0:
		push_error("FAIL: High-speed collision must inflict bounded vehicle damage.")
		impact_body.free(); world.queue_free(); quit(1); return
	vehicle.call("_on_vehicle_body_entered", impact_body)
	impact_body.free()
	if not is_equal_approx(float(vehicle.call("get_vehicle_health")), collision_damaged_health):
		push_error("FAIL: Collision debounce must prevent repeated damage from one impact.")
		world.queue_free(); quit(1); return
	world.queue_free()
	await process_frame
	print("VEHICLE_COLLISION_SMOKE_REPAIR_TESTS=PASS (collision damage, debounce, smoke quality cap and repair cleanup)")
	quit(0)
