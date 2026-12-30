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
	player.rotation.y = -0.1
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_ghost_2021_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M03_FATHERS_LEDGER")):
		push_error("FAIL: Ghost of 2021 must unlock after Chain of Custody.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M03_FATHERS_LEDGER",home_position,home_yaw)
	await process_frame
	var kc := site.get_node("KCFieldContact") as CharacterBody3D
	player.global_position = kc.global_position + Vector3(0.0,0.0,1.0)
	if not bool(kc.call("interact_with_player",player)) or not bool(progression.call("get_mission_choice","M03_FATHERS_LEDGER","kc_transfer_discrepancy_verified",false)):
		push_error("FAIL: K.C. must identify the discrepancy in the rail transfer record.")
		world.queue_free(); await process_frame; quit(1); return
	var archive := site.get_node("RailSurveyArchive") as Node3D
	player.global_position = archive.global_position + Vector3(0.0,0.0,1.0)
	if not bool(archive.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: The verified rail discrepancy must reveal the correct archive.")
		world.queue_free(); await process_frame; quit(1); return
	var journal := site.get_node("SamuelFieldJournal") as Node3D
	player.global_position = journal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(journal.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or not bool(progression.call("get_mission_choice","M03_FATHERS_LEDGER","samuel_journal_recovered",false)):
		push_error("FAIL: Samuel's original 2021 field journal must be recovered after the archive is located.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M03 archive, journal and K.C. evidence must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	var release := site.get_node("OfficerReleaseChoice") as Node3D
	player.global_position = release.global_position + Vector3(0.0,0.0,1.0)
	if not bool(release.call("interact_with_player",player)):
		push_error("FAIL: Player must be able to release detained officers after their statements.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M03_FATHERS_LEDGER"):
		push_error("FAIL: M03 must complete and enter campaign history.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.call("get_mission_choice","M03_FATHERS_LEDGER","officer_handling","")) != "release" or int(progression.call("get_mission_choice","M03_FATHERS_LEDGER","grace_trust",0)) != 1 or int(progression.call("get_mission_choice","M03_FATHERS_LEDGER","kc_trust",0)) != 2:
		push_error("FAIL: M03 must persist the officer decision, Grace trust and K.C. trust.")
		world.queue_free(); await process_frame; quit(1); return
	if not is_instance_valid(kc) or kc.get_parent() != world or not kc.is_in_group("campaign_companions") or not bool(kc.call("is_following")):
		push_error("FAIL: K.C. must remain an active companion after the rail-depot mission.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M03 must return the player to Kalo and release the Solis rail-depot stream pin.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_GHOST_2021_PLAYTHROUGH=PASS (K.C. discrepancy, correct archive, Samuel journal, save/restore, detained-officer release, Grace/K.C. trust and persistent companion)")
	world.queue_free(); await process_frame; quit(0)
