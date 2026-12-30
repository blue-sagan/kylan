extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var director := Node.new()
	director.set_script(load("res://scripts/mission_director.gd"))
	root.add_child(director)

	var enemy := CharacterBody3D.new()
	enemy.set_script(load("res://scripts/enemy_ai.gd"))
	root.add_child(enemy)
	await process_frame

	var failures := 0
	director.call("register_target", enemy)
	director.call("start_mission")
	if str(director.get("mission_state")) != "active":
		push_error("FAIL: Starting a mission must set its state to active.")
		failures += 1
	if int(director.get("remaining_targets")) != 1:
		push_error("FAIL: Registered targets must be counted.")
		failures += 1

	enemy.call("apply_damage", 1000.0)
	if str(director.get("mission_state")) != "completed":
		push_error("FAIL: Eliminating the final target must complete the mission.")
		failures += 1
	if int(director.get("remaining_targets")) != 0:
		push_error("FAIL: Completing the target must reduce remaining count to zero.")
		failures += 1
	if str(director.get("objective_text")).is_empty():
		push_error("FAIL: Completed mission must expose a completion objective.")
		failures += 1

	enemy.queue_free()
	director.queue_free()
	if failures == 0:
		print("MISSION_DIRECTOR_TESTS=PASS (start, target tracking and completion)")
	quit(1 if failures > 0 else 0)
