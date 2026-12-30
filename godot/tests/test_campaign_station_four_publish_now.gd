extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var progression: Node = load("res://scripts/campaign_progression.gd").new()
	world.add_child(progression)
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	progression.call("configure",registry)
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03B publication-choice prerequisite " + mission_id)
			progression.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03B publication-choice prerequisite " + mission_id)
			progression.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("start_mission","M03B_STATION_FOUR")):
		push_error("FAIL: M03B must unlock after M03A.")
		progression.queue_free(); await process_frame; quit(1); return
	progression.call("record_mission_choice","M03B_STATION_FOUR","monitoring_drives_recovered",true)
	progression.call("advance_objective","M03B_STATION_FOUR",0)
	progression.call("record_mission_choice","M03B_STATION_FOUR","community_land_records_compared",true)
	progression.call("record_mission_choice","M03B_STATION_FOUR","corroborating_evidence_strength",2)
	progression.call("advance_objective","M03B_STATION_FOUR",1)
	var choice := Node3D.new()
	choice.set_script(load("res://scripts/station_four_publication_choice.gd"))
	choice.call("configure",progression,"publish_now")
	world.add_child(choice)
	var player := CharacterBody3D.new()
	world.add_child(player)
	player.global_position = choice.global_position + Vector3(0.0,0.0,1.0)
	if not bool(choice.call("interact_with_player",player)):
		push_error("FAIL: Player must be able to publish verified ecological evidence immediately.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.call("get_mission_choice","M03B_STATION_FOUR","publication_timing","")) != "publish_now" or not bool(progression.call("get_mission_choice","M03B_STATION_FOUR","public_release",false)) or int(progression.call("get_mission_choice","M03B_STATION_FOUR","tariq_trust",0)) != 1 or int(progression.call("get_mission_choice","M03B_STATION_FOUR","leah_trust",0)) != 0:
		push_error("FAIL: Immediate publication must set the public-release outcome and Ranger Tariq's trust.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_STATION_FOUR_PUBLISH_NOW=PASS (immediate public release, Tariq trust and alternate outcome)")
	world.queue_free(); await process_frame; quit(0)
