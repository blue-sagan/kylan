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
	world.add_child(player)
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER"]:
		progression.call("start_mission",mission_id)
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		progression.call("complete_active_mission","default")
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_name_in_dust_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	progression.call("start_mission","M03A_THE_WITNESS")
	site.call("begin_campaign_mission","M03A_THE_WITNESS",player.global_position,player.global_rotation.y)
	await process_frame
	var notice := site.get_node("ClerkNoticeBoard") as Node3D
	var clerk := site.get_node("FormerRecordsClerk") as CharacterBody3D
	var withdraw := site.get_node("LeaveClerkUnprotectedChoice") as Node3D
	player.global_position = notice.global_position + Vector3(0.0,0.0,1.0)
	if not bool(notice.call("interact_with_player",player)):
		push_error("FAIL: Withdrawal path must find the clerk first.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = clerk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(clerk.call("interact_with_player",player)):
		push_error("FAIL: Withdrawal path must establish credibility before testimony choice.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = withdraw.global_position + Vector3(0.0,0.0,1.0)
	if not bool(withdraw.call("interact_with_player",player)):
		push_error("FAIL: Player must be able to mishandle and lose the witness testimony.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice","M03A_THE_WITNESS","clerk_withdrew",false)) or int(progression.call("get_mission_choice","M03A_THE_WITNESS","witness_protection",1)) != 0 or int(progression.call("get_mission_choice","M03A_THE_WITNESS","evidence_strength",0)) != 1 or bool(progression.call("get_mission_choice","M03A_THE_WITNESS","second_copy_preserved",false)):
		push_error("FAIL: Mishandled testimony must withdraw the clerk and leave only corroborative evidence.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or clerk.visible:
		push_error("FAIL: Clerk withdrawal outcome must complete the mission and remove the witness from the settlement.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_NAME_IN_DUST_WITHDRAWAL=PASS (credibility, unprotected testimony, clerk withdrawal and corroborative-only evidence)")
	world.queue_free(); await process_frame; quit(0)
