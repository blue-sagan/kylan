extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/assets/wildlife/african_elephant_cc0.tscn") as PackedScene
	assert(packed != null, "CC0 elephant scene must load")
	var elephant := packed.instantiate() as CharacterBody3D
	assert(elephant != null, "CC0 elephant must instantiate")
	elephant.set("idle_duration_min", 1.0)
	elephant.set("idle_duration_max", 1.0)
	elephant.set("wander_radius", 8.0)
	root.add_child(elephant)
	await process_frame

	var start := elephant.global_position
	for _frame in range(150):
		await physics_frame
	var wander_delta := Vector2(elephant.global_position.x - start.x, elephant.global_position.z - start.z).length()
	assert(wander_delta > 0.4, "CC0 elephant must wander without a baked NavigationRegion3D")

	var threat_position := elephant.global_position + Vector3(0.0, 0.0, 5.0)
	var flee_start := elephant.global_position
	elephant.call("react_to_threat", threat_position)
	for _frame in range(45):
		await physics_frame
	var moved_from_threat := elephant.global_position.distance_to(flee_start)
	assert(moved_from_threat > 0.5, "CC0 elephant must move away from a threat without baked navigation")
	assert(str(elephant.call("get_wildlife_state_name")) == "flee", "Threat response must retain flee state")

	print("PASS: CC0 elephant wandering and threat escape without baked navigation")
	elephant.queue_free()
	await process_frame
	quit(0)
