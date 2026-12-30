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

func _run_recipient(recipient: String) -> bool:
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
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY","M04A_MISSING_VOTES","M04B_DEAD_CURRENT","M04C_BELOW_THE_LEASE","M04D_THE_LAST_TRANSMISSION"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M05 prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
		if not bool(progression.call("complete_active_mission","A" if mission_id == "M04_SPLIT_FREQUENCY" else "default")):
			push_error("FAIL: Could not complete M05 prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
	var site_a := Node3D.new()
	site_a.set_script(load("res://scripts/campaign_act_five_site.gd"))
	site_a.call("configure",world,progression,player,"M05A_NDOVU_JUNCTION","NdovuJunction",Vector2(23.125,13.125))
	world.add_child(site_a)
	progression.call("set_return_location",home_position,home_yaw)
	if not bool(progression.call("start_mission","M05A_NDOVU_JUNCTION")):
		push_error("FAIL: The Cost of Steel must unlock after Voice Under Water.")
		world.queue_free(); await process_frame; return false
	site_a.call("begin_campaign_mission","M05A_NDOVU_JUNCTION",home_position,home_yaw)
	await process_frame
	for actor_name in ["WorkerHouseholdSurvey","ClinicCommittee","WageRelocationArchive"]:
		var actor := site_a.get_node(actor_name) as Node3D
		player.global_position = actor.global_position + Vector3(0.0,0.0,1.0)
		if not bool(actor.call("interact_with_player",player)):
			push_error("FAIL: M05A community objective must complete: " + actor_name)
			world.queue_free(); await process_frame; return false
	if int(progression.call("get_mission_choice","M05A_NDOVU_JUNCTION","worker_support",0)) != 1 or int(progression.call("get_mission_choice","M05A_NDOVU_JUNCTION","civilian_trust",0)) != 1:
		push_error("FAIL: M05A must increase worker support and civilian trust.")
		world.queue_free(); await process_frame; return false
	var site_b := Node3D.new()
	site_b.set_script(load("res://scripts/campaign_act_five_site.gd"))
	site_b.call("configure",world,progression,player,"M05B_FUEL_FOR_THE_FIRE","NdovuSolisConvoyYard",Vector2(21.125,17.125))
	world.add_child(site_b)
	if not bool(progression.call("start_mission","M05B_FUEL_FOR_THE_FIRE")):
		push_error("FAIL: Fuel for the Fire must unlock after The Cost of Steel.")
		world.queue_free(); await process_frame; return false
	site_b.call("begin_campaign_mission","M05B_FUEL_FOR_THE_FIRE",home_position,home_yaw)
	await process_frame
	var manifest := site_b.get_node("SupplyManifestTerminal") as Node3D
	player.global_position = manifest.global_position + Vector3(0.0,0.0,1.0)
	if not bool(manifest.call("interact_with_player",player)):
		push_error("FAIL: M05B must secure the supply manifest first.")
		world.queue_free(); await process_frame; return false
	var choice := site_b.get_node("GreenFrontReliefChoice" if recipient == "green_front_relief" else "LoyaltyGuardClinicRouteChoice") as Node3D
	player.global_position = choice.global_position + Vector3(0.0,0.0,1.0)
	if not bool(choice.call("interact_with_player",player)):
		push_error("FAIL: M05B must let the player choose a supply recipient.")
		world.queue_free(); await process_frame; return false
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M05B recipient and faction support must survive campaign save/restore.")
		world.queue_free(); await process_frame; return false
	var delivery := site_b.get_node("DeliveryImpactRecorder") as Node3D
	player.global_position = delivery.global_position + Vector3(0.0,0.0,1.0)
	if not bool(delivery.call("interact_with_player",player)):
		push_error("FAIL: M05B must protect delivery and record public impact.")
		world.queue_free(); await process_frame; return false
	if str(progression.get("progression_state")) != "idle" or str(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","recipient","")) != recipient or not bool(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","delivery_protected",false)) or not bool(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","public_impact_recorded",false)) or str(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","faction_balance","")) != recipient:
		push_error("FAIL: M05B must persist the recipient, delivery protection and public impact.")
		world.queue_free(); await process_frame; return false
	if recipient == "green_front_relief":
		if int(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","greenfront_support",0)) != 1 or int(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","loyalty_guard_support",1)) != 0:
			push_error("FAIL: Green Front relief route must update the correct faction balance.")
			world.queue_free(); await process_frame; return false
	else:
		if int(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","loyalty_guard_support",0)) != 1 or int(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","greenfront_support",1)) != 0:
			push_error("FAIL: Loyalty Guard clinic route must update the correct faction balance.")
			world.queue_free(); await process_frame; return false
	world.queue_free()
	await process_frame
	return true

func _run_test() -> void:
	if not await _run_recipient("green_front_relief"):
		quit(1); return
	if not await _run_recipient("loyalty_guard_clinic_route"):
		quit(1); return
	print("CAMPAIGN_ACT_FIVE_PLAYTHROUGH=PASS (worker displacement/clinic support and both convoy recipient outcomes with save/restore and faction balance)")
	quit(0)
