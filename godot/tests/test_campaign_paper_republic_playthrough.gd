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

func _run_test() -> void:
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
	player.rotation.y = 0.25
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()):
			progression.call("advance_objective",mission_id,index)
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
			progression.call("record_mission_choice",mission_id,"broadcast_live",false)
		if not bool(progression.call("complete_active_mission","A" if mission_id == "M04_SPLIT_FREQUENCY" else "default")):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_paper_republic_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M04A_MISSING_VOTES")):
		push_error("FAIL: Paper Republic must unlock after The Hard Choice.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M04A_MISSING_VOTES",home_position,home_yaw)
	await process_frame
	var copy_a := site.get_node("IndependentRecordCopyA") as Node3D
	var copy_b := site.get_node("IndependentRecordCopyB") as Node3D
	var clerk := site.get_node("RecordsClerk") as CharacterBody3D
	var safe_route := site.get_node("ClerkSafeRoute") as Node3D
	var amara := site.get_node("AmaraDeliveryDesk") as Node3D
	player.global_position = copy_a.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_a.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 0:
		push_error("FAIL: One parliamentary record copy must not satisfy the independent-records objective.")
		world.queue_free(); await process_frame; quit(1); return
	if bool(copy_a.call("interact_with_player",player)):
		push_error("FAIL: Recovered parliamentary record copies must not be counted twice.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = copy_b.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_b.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Both independent record copies must unlock the clerk-protection objective.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = clerk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(clerk.call("interact_with_player",player)) or not bool(clerk.call("is_following")):
		push_error("FAIL: Records clerk must agree to leave after both record copies are secured.")
		world.queue_free(); await process_frame; quit(1); return
	clerk.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	player.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	if not bool(safe_route.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or bool(clerk.call("is_following")):
		push_error("FAIL: Clerk must reach the secure civic route before the mission proceeds to Amara.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M04A records and witness-protection state must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = amara.global_position + Vector3(0.0,0.0,1.0)
	if not bool(amara.call("interact_with_player",player)):
		push_error("FAIL: Amara must accept the verified record copies only after clerk protection.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M04A_MISSING_VOTES"):
		push_error("FAIL: Paper Republic must complete and enter campaign history.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice","M04A_MISSING_VOTES","independent_records_verified",false)) or not bool(progression.call("get_mission_choice","M04A_MISSING_VOTES","clerk_protected",false)) or not bool(progression.call("get_mission_choice","M04A_MISSING_VOTES","verified_copies_delivered",false)) or not bool(progression.call("get_mission_choice","M04A_MISSING_VOTES","constitutional_evidence",false)) or not bool(progression.call("get_mission_choice","M04A_MISSING_VOTES","witness_protection",false)):
		push_error("FAIL: M04A must preserve independent evidence, witness protection, Amara delivery and constitutional proof.")
		world.queue_free(); await process_frame; quit(1); return
	if clerk.get_parent() != world or not clerk.is_in_group("protected_witnesses") or not clerk.is_in_group("campaign_contacts"):
		push_error("FAIL: Protected parliamentary clerk must persist in the world after delivery to Amara.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Paper Republic must return the player to Kalo and release the civic archive stream pin.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_PAPER_REPUBLIC_PLAYTHROUGH=PASS (two independent records, duplicate guard, clerk escort/protection, save/restore, Amara delivery, constitutional evidence and persistent witness)")
	world.queue_free(); await process_frame; quit(0)
