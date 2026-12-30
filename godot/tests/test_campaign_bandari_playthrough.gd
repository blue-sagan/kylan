extends SceneTree

class TestWorld:
	extends Node3D
	var stream_update_count := 0
	func _height_at_cell_offset(row: int, _col: int, _x: float, _y: float) -> float:
		return 42.0 + float(row % 7) * 1.5
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1


func _initialize() -> void:
	call_deferred("_run_test")


func _create_scenario() -> Dictionary:
	var world := TestWorld.new()
	root.add_child(world)
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var site_script := load("res://scripts/campaign_bandari_site.gd") as Script
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	world.add_child(progression)
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(310.0, 52.0, -125.0)
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := 0.65
	player.global_rotation = Vector3(0.0, home_yaw, 0.0)
	progression.call("start_mission", "M01_BLACKOUT_ATOLL")
	for index in range(4):
		progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)
	progression.call("complete_active_mission", "default")
	progression.call("set_return_location", home_position, home_yaw)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure", world, progression, player)
	world.add_child(site)
	progression.call("start_mission", "M01B_BANDARI_CROSSING")
	site.call("begin_campaign_mission", "M01B_BANDARI_CROSSING", home_position, home_yaw)
	return {
		"world": world,
		"progression": progression,
		"player": player,
		"site": site,
		"home_position": home_position,
		"home_yaw": home_yaw,
	}


func _run_test() -> void:
	var actor_script := load("res://scripts/bandari_objective_actor.gd") as Script
	var escort_script := load("res://scripts/bandari_civilian_escort_group.gd") as Script
	if actor_script == null or escort_script == null:
		push_error("FAIL: Bandari mission actor or escort group script is missing.")
		quit(1)
		return
	for rescue_choice in ["escorted", "skipped"]:
		var scenario := _create_scenario()
		var world: TestWorld = scenario["world"]
		var progression: Node = scenario["progression"]
		var player: CharacterBody3D = scenario["player"]
		var site: Node3D = scenario["site"]
		await process_frame
		if not bool(site.visible) or not site.is_in_group("world_stream_anchors"):
			push_error("FAIL: Active M01B must reveal Bandari and retain its Eastport terrain chunk.")
			world.queue_free(); await process_frame; quit(1); return
		if str(progression.call("get_current_objective")) != "Find Nuru":
			push_error("FAIL: M01B must start with the canonical Nuru objective.")
			world.queue_free(); await process_frame; quit(1); return
		var nuru := site.get_node("PortWorkersAssociationOffice/NuruBakari") as Node3D
		player.global_position = nuru.global_position + Vector3(0.0, 0.0, 1.0)
		if not bool(nuru.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 1:
			push_error("FAIL: Speaking to Nuru must advance the first objective.")
			world.queue_free(); await process_frame; quit(1); return
		if str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "port_contact", "")) != "Nuru Bakari":
			push_error("FAIL: The campaign must record Nuru as the port contact.")
			world.queue_free(); await process_frame; quit(1); return
		if rescue_choice == "escorted":
			var start := site.get_node("StrandedFamiliesHoldingArea/StartCivilianEscort") as Node3D
			var safe := site.get_node("BandariSafeDistrict/CivilianSafeDistrictObjective") as Node3D
			var group := site.get_node("BandariStrandedCivilianGroup") as Node3D
			player.global_position = start.global_position + Vector3(0.0, 0.0, 1.0)
			if not bool(start.call("interact_with_player", player)) or not bool(site.call("is_escorting_civilians")):
				push_error("FAIL: E-starting the rescue must set the stranded families following the player.")
				world.queue_free(); await process_frame; quit(1); return
			if bool(safe.call("is_available_for_player")):
				push_error("FAIL: The safe district must not accept the escort before the families arrive.")
				world.queue_free(); await process_frame; quit(1); return
			var safe_world: Vector3 = site.call("_map_position_to_world", Vector2(28.24, 11.10))
			group.global_position = safe_world
			group.call("stop_following")
			player.global_position = safe.global_position + Vector3(0.0, 0.0, 1.0)
			if not bool(site.call("are_civilians_at_safe_district")) or not bool(safe.call("interact_with_player", player)):
				push_error("FAIL: Escorting families to Bandari safe district must complete the rescue objective.")
				world.queue_free(); await process_frame; quit(1); return
			if str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "")) != "escorted" or int(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_trust", 0)) != 1:
				push_error("FAIL: Civilian escort choice must persist the positive trust outcome.")
				world.queue_free(); await process_frame; quit(1); return
		else:
			var skip := site.get_node("StrandedFamiliesHoldingArea/ProceedWithoutRescue") as Node3D
			player.global_position = skip.global_position + Vector3(0.0, 0.0, 1.0)
			if not bool(skip.call("interact_with_player", player)):
				push_error("FAIL: The player must be able to explicitly proceed without rescuing the families.")
				world.queue_free(); await process_frame; quit(1); return
			if str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "")) != "skipped" or int(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_trust", 0)) != -1:
				push_error("FAIL: Skipping the rescue must record the negative civilian-trust choice.")
				world.queue_free(); await process_frame; quit(1); return
		var ledger := site.get_node("BandariPortLedgerOffice/PortLedgerCopy") as Node3D
		player.global_position = ledger.global_position + Vector3(0.0, 0.0, 1.0)
		if not bool(ledger.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 3:
			push_error("FAIL: Recovering the port ledger must advance the third objective.")
			world.queue_free(); await process_frame; quit(1); return
		if not bool(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "port_ledger_recovered", false)):
			push_error("FAIL: The recovered ledger evidence must be persisted.")
			world.queue_free(); await process_frame; quit(1); return
		var snapshot: Dictionary = progression.call("to_dictionary")
		if not bool(progression.call("validate_dictionary", snapshot)):
			push_error("FAIL: M01B return transform and choice context must form a valid save snapshot.")
			world.queue_free(); await process_frame; quit(1); return
		var previous_choice: String = str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", ""))
		progression.call("record_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "mutated-for-test")
		if not bool(progression.call("from_dictionary", snapshot)) or str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "")) != previous_choice:
			push_error("FAIL: Loading M01B campaign state must restore the original rescue choice.")
			world.queue_free(); await process_frame; quit(1); return
		var manifest := site.get_node("IRGCargoManifestBoard/CargoContractorEvidence") as Node3D
		player.global_position = manifest.global_position + Vector3(0.0, 0.0, 1.0)
		if not bool(manifest.call("interact_with_player", player)):
			push_error("FAIL: Inspecting the final cargo manifest must complete M01B.")
			world.queue_free(); await process_frame; quit(1); return
		if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M01B_BANDARI_CROSSING"):
			push_error("FAIL: M01B must be recorded complete only after identifying IRG.")
			world.queue_free(); await process_frame; quit(1); return
		if str(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "cargo_contractor", "")) != "IRG" or not bool(progression.call("get_mission_choice", "M01B_BANDARI_CROSSING", "green_front_contact_revealed", false)):
			push_error("FAIL: Completing the manifest must record IRG and reveal the Green Front contact.")
			world.queue_free(); await process_frame; quit(1); return
		if not player.global_position.is_equal_approx(scenario["home_position"]) or site.visible or site.is_in_group("world_stream_anchors"):
			push_error("FAIL: Completing M01B must return the player to Kalo and release the Bandari terrain anchor.")
			world.queue_free(); await process_frame; quit(1); return
		world.queue_free()
		await process_frame
	print("CAMPAIGN_BANDARI_PLAYTHROUGH_TESTS=PASS (Nuru, escort/skip choice, safe-district gate, ledger, IRG evidence, save/restore and Kalo return)")
	quit(0)
