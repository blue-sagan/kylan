extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	if progression_script == null or registry_script == null or objective_script == null:
		push_error("FAIL: Campaign progression, registry or objective interaction script is missing.")
		quit(1)
		return
	var registry: RefCounted = registry_script.new()
	var world := Node3D.new()
	root.add_child(world)
	var progression := progression_script.new() as Node
	world.add_child(progression)
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3.ZERO
	world.add_child(player)
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: Campaign objective test must activate M01.")
		world.queue_free(); quit(1); return
	var objectives: Array[Node3D] = []
	var labels := ["Relay perimeter", "Power generator", "Message archive", "Extraction dock"]
	for index in range(labels.size()):
		var objective := Node3D.new()
		objective.set_script(objective_script)
		objective.call("configure", progression, "M01_BLACKOUT_ATOLL", index, labels[index], "default" if index == labels.size() - 1 else "")
		objective.position = Vector3(float(index) * 5.0, 0.0, 0.0)
		world.add_child(objective)
		objectives.append(objective)
	await process_frame
	if bool(objectives[1].call("interact_with_player", player)):
		push_error("FAIL: A future objective must not advance before its prerequisite objective.")
		world.queue_free(); quit(1); return
	player.position = Vector3(0.0, 0.0, 0.0)
	if not bool(objectives[0].call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Reaching the relay objective must advance M01 to power restoration.")
		world.queue_free(); quit(1); return
	if bool(objectives[0].call("interact_with_player", player)):
		push_error("FAIL: A completed objective must not be repeatable while the next objective is active.")
		world.queue_free(); quit(1); return
	if not bool(progression.call("fail_active_mission", "objective retry test")) or not bool(progression.call("retry_failed_mission")):
		push_error("FAIL: Objective interaction test must support mission failure and retry.")
		world.queue_free(); quit(1); return
	if not bool(objectives[0].call("is_available_for_player")) or not bool(objectives[0].call("interact_with_player", player)):
		push_error("FAIL: The first objective must become interactable again after a mission retry resets objective progress.")
		world.queue_free(); quit(1); return
	player.position = Vector3(5.0, 0.0, 0.0)
	if not bool(objectives[1].call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 2:
		push_error("FAIL: Power restoration must advance to evidence retrieval.")
		world.queue_free(); quit(1); return
	player.position = Vector3(10.0, 0.0, 0.0)
	if not bool(objectives[2].call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 3:
		push_error("FAIL: Evidence retrieval must advance to atoll extraction.")
		world.queue_free(); quit(1); return
	if str(progression.get("progression_state")) != "active":
		push_error("FAIL: Mission must remain active until the final extraction interaction.")
		world.queue_free(); quit(1); return
	player.position = Vector3(15.0, 0.0, 0.0)
	if not bool(objectives[3].call("interact_with_player", player)):
		push_error("FAIL: Final extraction interaction must complete M01 with its default outcome.")
		world.queue_free(); quit(1); return
	if str(progression.get("progression_state")) != "idle" or progression.call("get_completed_mission_ids") != ["M01_BLACKOUT_ATOLL"]:
		push_error("FAIL: Completing extraction must record M01 exactly once.")
		world.queue_free(); quit(1); return
	world.queue_free()
	await process_frame
	print("CAMPAIGN_OBJECTIVE_INTERACTION_TESTS=PASS (objective order, proximity, repeat blocking, outcome gate and mission completion)")
	quit(0)
