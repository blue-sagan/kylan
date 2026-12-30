extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var elevation: Array = []
	var stream_update_count := 0
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var world := TestWorld.new()
	var geo_file := FileAccess.open("res://data/geography.json",FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json",FileAccess.READ)
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster",[])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure",registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	player.rotation.y = 0.3
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER":
			progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_name_in_dust_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M03A_THE_WITNESS")):
		push_error("FAIL: A Name in the Dust must unlock after Ghost of 2021.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M03A_THE_WITNESS",home_position,home_yaw)
	await process_frame
	var notice := site.get_node("ClerkNoticeBoard") as Node3D
	player.global_position = notice.global_position + Vector3(0.0,0.0,1.0)
	if not bool(notice.call("interact_with_player",player)) or not bool(progression.call("get_mission_choice","M03A_THE_WITNESS","clerk_located",false)):
		push_error("FAIL: The notice board must locate the former records clerk.")
		world.queue_free(); await process_frame; quit(1); return
	var clerk := site.get_node("FormerRecordsClerk") as CharacterBody3D
	player.global_position = clerk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(clerk.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or not bool(progression.call("get_mission_choice","M03A_THE_WITNESS","credibility_established",false)):
		push_error("FAIL: Samuel's journal must establish credibility with the former clerk.")
		world.queue_free(); await process_frame; quit(1); return
	var protect := site.get_node("WitnessProtectionChoice") as Node3D
	player.global_position = protect.global_position + Vector3(0.0,0.0,1.0)
	if not bool(protect.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 3 or not bool(clerk.call("is_following")):
		push_error("FAIL: Protecting testimony must begin the clerk escort to legal aid.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M03A credibility and witness-protection state must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	var legal := site.get_node("LegalAidCopyDesk") as Node3D
	clerk.global_position = legal.global_position + Vector3(0.0,0.0,1.0)
	player.global_position = legal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(legal.call("interact_with_player",player)):
		push_error("FAIL: Legal aid must preserve a second copy when the protected clerk is escorted to the desk.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M03A_THE_WITNESS"):
		push_error("FAIL: M03A protected-witness route must complete campaign progression.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice","M03A_THE_WITNESS","second_copy_preserved",false)) or int(progression.call("get_mission_choice","M03A_THE_WITNESS","evidence_strength",0)) != 2 or int(progression.call("get_mission_choice","M03A_THE_WITNESS","witness_protection",0)) != 1:
		push_error("FAIL: M03A must preserve the legal-aid copy and high-strength protected testimony.")
		world.queue_free(); await process_frame; quit(1); return
	if clerk.get_parent() != world or not clerk.is_in_group("protected_witnesses") or bool(clerk.call("is_following")):
		push_error("FAIL: Protected clerk must remain with legal aid in the persistent world after completion.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M03A must return the player to Kalo and release the Wanyaga stream pin.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_NAME_IN_DUST_PLAYTHROUGH=PASS (clerk search, credibility, escort/protection, save/restore, legal-aid second copy, evidence strength and persistent protected witness)")
	world.queue_free(); await process_frame; quit(0)
