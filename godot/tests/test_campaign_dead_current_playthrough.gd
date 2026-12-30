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
	player.rotation.y = 0.12
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY","M04A_MISSING_VOTES"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()):
			progression.call("advance_objective",mission_id,index)
		var outcome := "A" if mission_id == "M04_SPLIT_FREQUENCY" else "default"
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
			progression.call("record_mission_choice",mission_id,"broadcast_live",false)
		if not bool(progression.call("complete_active_mission",outcome)):
			push_error("FAIL: Could not complete M04B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_dead_current_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M04B_DEAD_CURRENT")):
		push_error("FAIL: Dead Current must unlock after Paper Republic.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M04B_DEAD_CURRENT",home_position,home_yaw)
	await process_frame
	var shipping := site.get_node("ShippingRecordTerminal") as Node3D
	var equipment_log := site.get_node("DamagedEquipmentLog") as Node3D
	var nuru := site.get_node("NuruContact") as Node3D
	var service := site.get_node("FerryServiceControl") as Node3D
	var boat := site.get_node("FerryVessel") as Node3D
	if bool(equipment_log.call("interact_with_player",player)):
		push_error("FAIL: Damaged equipment log must remain locked until the shipping manifest is traced.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = shipping.global_position + Vector3(0.0,0.0,1.0)
	if not bool(shipping.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1 or not bool(progression.call("get_mission_choice","M04B_DEAD_CURRENT","shipping_record_traced",false)):
		push_error("FAIL: Kivo shipping ledger must reveal the contractor communication route and advance the first objective.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = nuru.global_position + Vector3(0.0,0.0,1.0)
	if not bool(nuru.call("interact_with_player",player)) or not bool(progression.call("get_mission_choice","M04B_DEAD_CURRENT","nuru_contacted",false)):
		push_error("FAIL: Nuru's fishing-cooperative contact must be available as an optional civilian lead.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = equipment_log.global_position + Vector3(0.0,0.0,1.0)
	if not bool(equipment_log.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or not bool(progression.call("get_mission_choice","M04B_DEAD_CURRENT","damaged_equipment_log_recovered",false)):
		push_error("FAIL: Damaged equipment log must be recoverable after the shipping manifest is traced.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)) or int(progression.get("current_objective_index")) != 2 or not bool(progression.call("get_mission_choice","M04B_DEAD_CURRENT","damaged_equipment_log_recovered",false)):
		push_error("FAIL: M04B shipping/equipment records must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	boat.set("crossing_duration",0.25)
	var boat_start := boat.global_position
	player.global_position = service.global_position + Vector3(0.0,0.0,1.0)
	if not bool(service.call("interact_with_player",player)) or not bool(boat.call("is_crossing_active")) or not bool(boat.call("has_passenger")) or not boat.is_in_group("world_stream_anchors"):
		push_error("FAIL: Restored ferry service must board Jabari and start a streamed crossing of Lake Kivo.")
		world.queue_free(); await process_frame; quit(1); return
	await boat.crossing_completed
	if int(boat.get("completed_crossings")) != 1 or bool(boat.call("is_crossing_active")) or bool(boat.call("has_passenger")) or boat.is_in_group("world_stream_anchors") or boat.global_position.distance_to(boat_start) < 1000.0:
		push_error("FAIL: Ferry must reach the opposite fishing-family landing, unload Jabari and release its temporary stream anchor.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M04B_DEAD_CURRENT"):
		push_error("FAIL: Completed ferry crossing must finish M04B and enter campaign history.")
		world.queue_free(); await process_frame; quit(1); return
	for key in ["shipping_record_traced","contractor_radio_channel_identified","damaged_equipment_log_recovered","civilian_ferry_restored","ferry_crossing_completed"]:
		if not bool(progression.call("get_mission_choice","M04B_DEAD_CURRENT",key,false)):
			push_error("FAIL: M04B must persist required evidence and completed civilian ferry service: " + key)
			world.queue_free(); await process_frame; quit(1); return
	if int(progression.call("get_mission_choice","M04B_DEAD_CURRENT","evidence_strength_delta",0)) != 2 or int(progression.call("get_mission_choice","M04B_DEAD_CURRENT","civilian_trust_delta",0)) != 2:
		push_error("FAIL: Ferry restoration must accumulate its evidence/trust increments on top of shipping evidence and Nuru's fishing-community contact.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M04B completion must return Jabari to Kalo and release the Lake Kivo site anchor.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_DEAD_CURRENT_PLAYTHROUGH=PASS (shipping manifest, Nuru contact, equipment log, save/restore, passenger boarding, lake crossing, ferry restoration, evidence/civilian trust and Kalo return)")
	world.queue_free(); await process_frame; quit(0)
