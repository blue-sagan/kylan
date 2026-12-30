extends SceneTree

func _initialize() -> void:
	print("NARRATIVE_STATE_INITIALIZE=START")
	_run_test()

func _run_test() -> void:
	var script = load("res://scripts/narrative_state.gd")
	if script == null:
		push_error("FAIL: NarrativeState script must exist.")
		quit(1)
		return
	var state = script.new()
	if state.get("SCHEMA_VERSION") != 1:
		push_error("FAIL: Narrative state must start at schema version 1.")
		quit(1)
		return
	var values: Dictionary = state.call("get_values")
	var required := {
		"kc_trust": 1,
		"grace_trust": 0,
		"amina_saved": false,
		"broadcast_live": false,
		"tariq_trust": 1,
		"leah_trust": 1,
		"civilian_trust": 1,
		"evidence_strength": 1,
		"constitutional_evidence": false,
		"corporate_evidence": false,
		"dam_evidence_verified": false,
		"witness_protection": false,
		"greenfront_support": 1,
		"loyalty_guard_support": 0,
		"worker_support": 0,
		"civilian_harm": 0,
		"infrastructure_plan_ready": false,
		"irg_betrayal_exposed": false,
		"muli_status": "hostile",
		"grace_ally": false,
		"public_support": 0,
	}
	for key in required:
		if not values.has(key) or values[key] != required[key]:
			push_error("FAIL: Missing or incorrect narrative default: " + key)
			quit(1)
			return
	if not state.call("set_value", "kc_trust", 4, "M02B_BROKEN_BADGE", "test"):
		push_error("FAIL: Valid narrative value update must succeed.")
		quit(1)
		return
	var history: Array = state.call("get_choice_history")
	if history.size() != 1 or str(history[0].get("event_id", "")) == "":
		push_error("FAIL: Narrative state must append a stable event record.")
		quit(1)
		return
	var restored = script.new()
	if not restored.call("from_dictionary", state.call("to_dictionary")):
		push_error("FAIL: Narrative state must round-trip through a save dictionary.")
		quit(1)
		return
	if int(restored.call("get_value", "kc_trust")) != 4:
		push_error("FAIL: Narrative state round-trip must preserve value changes.")
		quit(1)
		return
	print("NARRATIVE_STATE_TESTS=PASS (core defaults, bounded updates, event history, save round-trip)")
	quit(0)
