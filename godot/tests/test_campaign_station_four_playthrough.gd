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
	player.rotation.y = 0.3
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_station_four_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M03B_STATION_FOUR")):
		push_error("FAIL: Old Growth must unlock after A Name in the Dust.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M03B_STATION_FOUR",home_position,home_yaw)
	await process_frame
	var drives := site.get_node("MonitoringDriveArchive") as Node3D
	player.global_position = drives.global_position + Vector3(0.0,0.0,1.0)
	if not bool(drives.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Wildlife monitoring drives must be recovered first.")
		world.queue_free(); await process_frame; quit(1); return
	var records := site.get_node("CommunityLandRecordTerminal") as Node3D
	player.global_position = records.global_position + Vector3(0.0,0.0,1.0)
	if not bool(records.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or int(progression.call("get_mission_choice","M03B_STATION_FOUR","corroborating_evidence_strength",0)) != 2:
		push_error("FAIL: Monitoring drives must be compared with the protected community land-record copy.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M03B monitoring and corroboration evidence must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	var wait := site.get_node("WaitForCorroborationChoice") as Node3D
	player.global_position = wait.global_position + Vector3(0.0,0.0,1.0)
	if not bool(wait.call("interact_with_player",player)):
		push_error("FAIL: Player must be able to wait for corroboration before publishing ecological evidence.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M03B_STATION_FOUR"):
		push_error("FAIL: M03B publication choice must complete the campaign mission.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.call("get_mission_choice","M03B_STATION_FOUR","publication_timing","")) != "wait" or int(progression.call("get_mission_choice","M03B_STATION_FOUR","leah_trust",0)) != 1 or int(progression.call("get_mission_choice","M03B_STATION_FOUR","tariq_trust",0)) != 0 or bool(progression.call("get_mission_choice","M03B_STATION_FOUR","public_release",true)):
		push_error("FAIL: Waiting must improve Leah's trust and hold public release for corroboration.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M03B must return the player to Kalo and release Ranger Station 4's forest chunk.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_STATION_FOUR_PLAYTHROUGH=PASS (monitoring drives, community land-record corroboration, save/restore and wait-for-corroboration choice)")
	world.queue_free(); await process_frame; quit(0)
