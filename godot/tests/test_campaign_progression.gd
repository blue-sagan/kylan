extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if progression_script == null or registry_script == null:
		push_error("FAIL: Campaign progression or registry script is missing.")
		quit(1)
		return
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	progression.call("configure", registry)
	root.add_child(progression)
	if progression.call("get_available_missions") != ["M01_BLACKOUT_ATOLL"]:
		push_error("FAIL: A fresh campaign must offer only M01.")
		quit(1)
		return
	if progression.call("start_mission", "M01B_BANDARI_CROSSING"):
		push_error("FAIL: Campaign progression must reject missions whose prerequisites are incomplete.")
		quit(1)
		return
	if not progression.call("start_mission", "M01_BLACKOUT_ATOLL"):
		push_error("FAIL: Campaign progression must start the available opening mission.")
		quit(1)
		return
	if progression.call("start_mission", "M01_BLACKOUT_ATOLL"):
		push_error("FAIL: Campaign progression must not start a second mission while one is active.")
		quit(1)
		return
	var first_objective := str(progression.call("get_current_objective"))
	if first_objective != "Reach the relay area":
		push_error("FAIL: M01 must start at its first canonical objective. Got: " + first_objective)
		quit(1)
		return
	if progression.call("advance_objective", "M01_BLACKOUT_ATOLL", 1):
		push_error("FAIL: Campaign progression must reject out-of-order objective advancement.")
		quit(1)
		return
	if progression.call("complete_active_mission", "default"):
		push_error("FAIL: Campaign progression must not complete a mission before its objectives are done.")
		quit(1)
		return
	if not progression.call("fail_active_mission", "radio relay lost"):
		push_error("FAIL: Active mission failure must be recorded as recoverable.")
		quit(1)
		return
	if not progression.call("retry_failed_mission"):
		push_error("FAIL: A failed mission must be retryable without losing campaign progress.")
		quit(1)
		return
	if int(progression.get("current_objective_index")) != 0:
		push_error("FAIL: Retrying a failed mission must reset its objective index to the first objective.")
		quit(1)
		return
	for objective_index in range(4):
		if not bool(progression.call("advance_objective", "M01_BLACKOUT_ATOLL", objective_index)):
			push_error("FAIL: Campaign progression must advance the next ordered M01 objective: " + str(objective_index))
			quit(1)
			return
	if str(progression.call("get_current_objective")) != "Objectives complete — choose the mission outcome.":
		push_error("FAIL: Campaign progression must expose an outcome-ready state after the last objective.")
		quit(1)
		return
	if progression.call("advance_objective", "M01_BLACKOUT_ATOLL", 4):
		push_error("FAIL: Campaign progression must reject advancing beyond the objective list.")
		quit(1)
		return
	if not progression.call("complete_active_mission", "default"):
		push_error("FAIL: A valid mission outcome must complete the active mission.")
		quit(1)
		return
	if progression.call("complete_active_mission", "default"):
		push_error("FAIL: A mission must not complete twice without being started again.")
		quit(1)
		return
	var completed: Array = progression.call("get_completed_mission_ids")
	if completed != ["M01_BLACKOUT_ATOLL"]:
		push_error("FAIL: Completed mission IDs must be persisted exactly once.")
		quit(1)
		return
	if progression.call("get_available_missions") != ["M01B_BANDARI_CROSSING"]:
		push_error("FAIL: Completing M01 must unlock M01B.")
		quit(1)
		return
	if not progression.call("start_mission", "M01B_BANDARI_CROSSING"):
		push_error("FAIL: Newly unlocked M01B must be startable.")
		quit(1)
		return
	if not bool(progression.call("advance_objective", "M01B_BANDARI_CROSSING", 0)):
		push_error("FAIL: A new mission must advance its first objective in order.")
		quit(1)
		return
	if not bool(progression.call("set_return_location", Vector3(13500.0, 44.45, 4500.0), -0.3)):
		push_error("FAIL: Campaign must store the mainland return location before deployment.")
		quit(1)
		return
	if not bool(progression.call("record_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "escorted")):
		push_error("FAIL: Active campaign must persist the civilian rescue choice.")
		quit(1)
		return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if int(snapshot.get("schema_version", -1)) != 2 or not bool(snapshot.get("has_return_location", false)):
		push_error("FAIL: Campaign progression schema two must persist a validated return location.")
		quit(1)
		return
	if not snapshot.has("return_position") or not snapshot.has("return_yaw") or str(snapshot.get("mission_context", {}).get("M01B_BANDARI_CROSSING", {}).get("civilian_rescue", "")) != "escorted":
		push_error("FAIL: Campaign saves must persist the return transform and M01B rescue choice.")
		quit(1)
		return
	if int(snapshot.get("current_objective_index", -1)) != 1:
		push_error("FAIL: Objective index must be serialised for campaign save/restore.")
		quit(1)
		return
	if not bool(progression.call("validate_dictionary", snapshot)):
		push_error("FAIL: Active campaign state must pass its save validator.")
		quit(1)
		return
	var restored: Node = progression_script.new()
	root.add_child(restored)
	restored.call("configure", registry)
	if not restored.call("from_dictionary", snapshot):
		push_error("FAIL: Campaign progression must restore from a valid save dictionary.")
		quit(1)
		return
	if str(restored.get("active_mission_id")) != "M01B_BANDARI_CROSSING" or restored.call("get_completed_mission_ids") != completed or int(restored.get("current_objective_index")) != 1:
		push_error("FAIL: Campaign restore must preserve completed mission state and the active objective index.")
		quit(1)
		return
	var restored_location: Dictionary = restored.call("get_return_location")
	if not bool(restored_location.get("valid", false)) or not (restored_location.get("position", Vector3.ZERO) as Vector3).is_equal_approx(Vector3(13500.0, 44.45, 4500.0)) or not is_equal_approx(float(restored_location.get("yaw", 0.0)), -0.3):
		push_error("FAIL: Loading campaign progression must restore its exact mainland return transform.")
		quit(1)
		return
	if str(restored.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "missing")) != "escorted":
		push_error("FAIL: Loading campaign progression must restore the civilian rescue choice.")
		quit(1)
		return
		quit(1)
		return
	var invalid_snapshot := snapshot.duplicate(true)
	invalid_snapshot["active_mission_id"] = "M05_DAM_RECKONING"
	if bool(restored.call("from_dictionary", invalid_snapshot)):
		push_error("FAIL: Invalid campaign save with unmet prerequisites must be rejected.")
		quit(1)
		return
	if str(restored.get("active_mission_id")) != "M01B_BANDARI_CROSSING" or int(restored.get("current_objective_index")) != 1:
		push_error("FAIL: Rejected campaign save must not partially mutate progression state.")
		quit(1)
		return
	var invalid_return_snapshot := snapshot.duplicate(true)
	invalid_return_snapshot["return_position"] = [40000.0, 0.0, 0.0]
	if bool(restored.call("from_dictionary", invalid_return_snapshot)):
		push_error("FAIL: Campaign save validation must reject return locations outside the game world.")
		quit(1)
		return
	if not (restored.call("get_return_location").get("position", Vector3.ZERO) as Vector3).is_equal_approx(Vector3(13500.0, 44.45, 4500.0)):
		push_error("FAIL: Rejecting an invalid return transform must not partially mutate campaign state.")
		quit(1)
		return
	var invalid_choice_snapshot := snapshot.duplicate(true)
	invalid_choice_snapshot["mission_context"]["M99_UNKNOWN"] = {"choice": "invalid"}
	if bool(restored.call("from_dictionary", invalid_choice_snapshot)):
		push_error("FAIL: Campaign save validation must reject mission context for unknown mission IDs.")
		quit(1)
		return
	var legacy_snapshot := snapshot.duplicate(true)
	legacy_snapshot["schema_version"] = 1
	legacy_snapshot.erase("has_return_location")
	legacy_snapshot.erase("return_position")
	legacy_snapshot.erase("return_yaw")
	legacy_snapshot.erase("mission_context")
	if not bool(restored.call("from_dictionary", legacy_snapshot)):
		push_error("FAIL: Legacy campaign schema-one saves must remain loadable after return-location migration.")
		quit(1)
		return
	if bool(restored.call("get_return_location").get("valid", true)) or str(restored.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "")) != "":
		push_error("FAIL: Legacy campaign saves must migrate with no invented return location or mission choice.")
		quit(1)
		return
	var invalid_objective_snapshot := snapshot.duplicate(true)
	invalid_objective_snapshot["current_objective_index"] = 999
	if bool(restored.call("from_dictionary", invalid_objective_snapshot)):
		push_error("FAIL: Campaign save must reject objective indexes beyond the canonical mission list.")
		quit(1)
		return
	print("CAMPAIGN_PROGRESSION_TESTS=PASS (ordered objectives, outcome gate, fail/retry, completion, unlock, save/restore and invalid-state rejection)")
	quit(0)
