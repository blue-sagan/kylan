extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures := 0
	var npc_script: Script = load("res://scripts/civilian_npc.gd")
	if npc_script == null:
		push_error("FAIL: Civilian NPC script must exist.")
		quit(1)
		return
	var npc := CharacterBody3D.new()
	npc.set_script(npc_script)
	root.add_child(npc)
	await process_frame
	if not npc.is_in_group("civilian_npcs"):
		push_error("FAIL: Civilian NPCs must register in the civilian_npcs group.")
		failures += 1
	if str(npc.get("display_name")).is_empty():
		push_error("FAIL: Civilian NPCs must have a display name.")
		failures += 1
	var first_line := str(npc.call("interact"))
	var second_line := str(npc.call("interact"))
	if first_line.is_empty() or second_line.is_empty() or first_line == second_line:
		push_error("FAIL: Interacting must return rotating, non-empty dialogue lines.")
		failures += 1
	if bool(npc.get("is_hostile")):
		push_error("FAIL: Civilian NPCs must not be hostile combat targets.")
		failures += 1
	var origin := npc.global_position
	npc.set("_wander_target", Vector3(10.0, 0.0, 0.0))
	npc.set("wander_enabled", true)
	npc.call("_physics_process", 0.1)
	if float(npc.velocity.x) <= 0.0:
		push_error("FAIL: Civilian NPC must move toward its selected wander target.")
		failures += 1
	if npc.global_position.distance_to(origin) > 1.0:
		push_error("FAIL: Civilian NPC must not teleport during a single movement update.")
		failures += 1
	npc.queue_free()
	if failures == 0:
		print("CIVILIAN_NPC_TESTS=PASS (registration, identity, dialogue, non-hostile movement)")
	quit(1 if failures > 0 else 0)
