extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main scene unavailable for NPC population streaming test.")
		quit(1)
		return
	var world := packed.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	if not world.has_method("_update_civilian_population_streaming"):
		push_error("FAIL: World builder must expose distance-based civilian population streaming.")
		world.queue_free()
		quit(1)
		return
	var player := world.get_node_or_null("Player") as Node3D
	var active: Dictionary = world.get("_active_civilians")
	var definitions: Array = world.get("_civilian_spawn_definitions")
	if player == null or active.size() != 8 or definitions.size() != 8:
		push_error("FAIL: All eight Kalo residents must initially stream into the populated city area.")
		world.queue_free()
		quit(1)
		return
	var original_positions: Dictionary = {}
	for resident_definition in definitions:
		original_positions[str(resident_definition["name"])] = resident_definition["world_position"]
	player.global_position += Vector3(1200.0, 0.0, 0.0)
	await process_frame
	await process_frame
	active = world.get("_active_civilians")
	if not active.is_empty():
		push_error("FAIL: Distant civilian NPCs must be unloaded outside their streaming radius.")
		world.queue_free()
		quit(1)
		return
	player.global_position -= Vector3(1200.0, 0.0, 0.0)
	# Trigger the same streamer synchronously, then inspect before wander physics moves the residents.
	world.call("_update_civilian_population_streaming")
	active = world.get("_active_civilians")
	if active.size() != 8:
		push_error("FAIL: Residents must reload when the player returns to their city zone.")
		world.queue_free()
		quit(1)
		return
	for resident_name in active:
		var restored := (active[resident_name] as Node3D).global_position
		if restored.distance_to(original_positions[resident_name]) > 0.05:
			
			push_error("FAIL: Returning residents must use their saved spawn anchors, not the player's new position.")
			world.queue_free()
			quit(1)
			return
	world.queue_free()
	print("NPC_POPULATION_STREAMING_TESTS=PASS (8 residents, distance unload, return reload, stable world anchors)")
	quit(0)

