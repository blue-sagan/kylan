extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var elevation: Array = []
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0),floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void: pass

func _initialize() -> void:
	call_deferred("_run_test")

func _run_branch(branch: String) -> bool:
	var world := TestWorld.new()
	var geo_file := FileAccess.open("res://data/geography.json",FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json",FileAccess.READ)
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster",[])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression: Node = load("res://scripts/campaign_progression.gd").new()
	world.add_child(progression)
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	progression.call("configure",registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	player.rotation.y = -0.3
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04 prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M04 prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_hard_choice_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M04_SPLIT_FREQUENCY")):
		push_error("FAIL: The Hard Choice must unlock after Old Growth.")
		world.queue_free(); await process_frame; return false
	site.call("begin_campaign_mission","M04_SPLIT_FREQUENCY",home_position,home_yaw)
	await process_frame
	var branch_node := site.get_node("RescueAminaFirstChoice" if branch == "A" else "ProtectBroadcastFirstChoice") as Node3D
	player.global_position = branch_node.global_position + Vector3(0.0,0.0,1.0)
	if not bool(branch_node.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: M04 branch " + branch + " priority choice must unlock its selected objective.")
		world.queue_free(); await process_frame; return false
	var selected_node := site.get_node("AminaTransferConsole" if branch == "A" else "TariqBroadcastConsole") as Node3D
	player.global_position = selected_node.global_position + Vector3(0.0,0.0,1.0)
	if not bool(selected_node.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2:
		push_error("FAIL: M04 branch " + branch + " selected objective must complete.")
		world.queue_free(); await process_frame; return false
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M04 branch " + branch + " must survive campaign save/restore before evidence-chain protection.")
		world.queue_free(); await process_frame; return false
	var vault := site.get_node("EvidenceChainVault") as Node3D
	player.global_position = vault.global_position + Vector3(0.0,0.0,1.0)
	if not bool(vault.call("interact_with_player",player)):
		push_error("FAIL: M04 branch " + branch + " must protect the evidence chain and complete.")
		world.queue_free(); await process_frame; return false
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M04_SPLIT_FREQUENCY") or str(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","priority","")) != branch or not bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","evidence_chain_protected",false)):
		push_error("FAIL: M04 branch " + branch + " must commit the selected priority and protected evidence chain.")
		world.queue_free(); await process_frame; return false
	if branch == "A":
		if not bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_saved",false)) or bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","broadcast_live",true)) or str(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_location","")) != "safehouse":
			push_error("FAIL: Branch A must rescue Amina first and defer the broadcast.")
			world.queue_free(); await process_frame; return false
	else:
		if bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_saved",true)) or not bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","broadcast_live",false)) or str(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_location","")) != "moved" or not bool(progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","m04d_unlocked",false)):
			push_error("FAIL: Branch B must protect the broadcast and unlock Amina's later recovery.")
			world.queue_free(); await process_frame; return false
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M04 branch " + branch + " must return to Kalo and release the urban site stream pin.")
		world.queue_free(); await process_frame; return false
	world.queue_free()
	await process_frame
	return true

func _run_test() -> void:
	if not await _run_branch("A"):
		quit(1); return
	if not await _run_branch("B"):
		quit(1); return
	print("CAMPAIGN_HARD_CHOICE_PLAYTHROUGH=PASS (Amina-first and broadcast-first branches, save/restore, evidence-chain protection and M04D branch-B unlock)")
	quit(0)
