extends SceneTree


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var hud_script := load("res://scripts/game_hud.gd") as Script
	if progression_script == null or registry_script == null or hud_script == null:
		push_error("FAIL: Campaign progression, registry or game HUD script is missing.")
		quit(1)
		return
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	progression.call("configure", registry)
	root.add_child(progression)
	var hud := CanvasLayer.new()
	hud.set_script(hud_script)
	root.add_child(hud)
	hud.call("bind_campaign_progression", progression)
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: HUD test could not start M01.")
		quit(1)
		return
	var status: Label = hud.get("_status_text")
	var title: Label = hud.get("_mission_text")
	var objective: Label = hud.get("_objective_text")
	if status == null or title == null or objective == null or not status.text.is_empty():
		push_error("FAIL: An active opening mission must show its objective without a completion banner.")
		quit(1)
		return
	for index in range(4):
		if not bool(progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)):
			push_error("FAIL: HUD test could not advance M01 objective " + str(index))
			quit(1)
			return
	if not bool(progression.call("complete_active_mission", "default")) or status.text != "MISSION COMPLETE":
		push_error("FAIL: Completing M01 must show its completion status.")
		quit(1)
		return
	if not bool(progression.call("start_mission", "M01B_BANDARI_CROSSING")):
		push_error("FAIL: HUD test could not start unlocked M01B.")
		quit(1)
		return
	if status.text != "" or title.text != "KYLAN  //  No Safe Harbor" or objective.text != "Find Nuru":
		push_error("FAIL: Starting M01B must replace the prior mission text and clear the stale MISSION COMPLETE banner.")
		quit(1)
		return
	if not bool(progression.call("fail_active_mission", "HUD test")) or status.text != "MISSION FAILED":
		push_error("FAIL: A failed active campaign mission must display the failure state.")
		quit(1)
		return
	if not bool(progression.call("retry_failed_mission")) or status.text != "" or objective.text != "Find Nuru":
		push_error("FAIL: Retrying M01B must clear the failure banner and restore its first objective.")
		quit(1)
		return
	print("CAMPAIGN_HUD_TESTS=PASS (active, completion, next mission, failure and retry banner lifecycle)")
	hud.queue_free()
	progression.queue_free()
	await process_frame
	quit(0)
