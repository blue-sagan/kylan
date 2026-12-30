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
	var geo_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster", [])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0, 150.0, -280.0)
	player.rotation.y = 0.42
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT", "M02_CANOPY_FIRE"]:
		if not bool(progression.call("start_mission", mission_id)):
			push_error("FAIL: Could not complete M02A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission", mission_id)
		var objectives: Array = mission.get("objectives", [])
		for index in range(objectives.size()): progression.call("advance_objective", mission_id, index)
		if not bool(progression.call("complete_active_mission", "default")):
			push_error("FAIL: Could not complete M02A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location", home_position, home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_ash_line_site.gd"))
	site.call("configure", world, progression, player)
	world.add_child(site)
	if not bool(progression.call("start_mission", "M02A_ASH_LINE")):
		push_error("FAIL: M02A must unlock after Roots & Smoke.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission", "M02A_ASH_LINE", home_position, home_yaw)
	await process_frame
	var original := site.get_node("OriginalLandRegister") as Node3D
	var north := site.get_node("HouseholdNorthInterview") as Node3D
	var south := site.get_node("HouseholdSouthInterview") as Node3D
	var revised := site.get_node("RevisedMiningSurvey") as Node3D
	player.global_position = original.global_position + Vector3(0.0,0.0,1.0)
	if not bool(original.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Recovering the original land register must unlock the two-household testimony objective.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = north.global_position + Vector3(0.0,0.0,1.0)
	if not bool(north.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: One household interview must not complete the two-household testimony objective.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary", snapshot)):
		push_error("FAIL: M02A evidence must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	if bool(north.call("interact_with_player", player)):
		push_error("FAIL: A household testimony must not be counted twice.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = south.global_position + Vector3(0.0,0.0,1.0)
	if not bool(south.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 2:
		push_error("FAIL: Both household interviews must be required before the revised survey becomes available.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = revised.global_position + Vector3(0.0,0.0,1.0)
	if not bool(revised.call("interact_with_player", player)):
		push_error("FAIL: Recovering the revised mining survey must complete M02A.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M02A_ASH_LINE"):
		push_error("FAIL: M02A completion must be committed to campaign progression.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice", "M02A_ASH_LINE", "interview_household_north", false)) or not bool(progression.call("get_mission_choice", "M02A_ASH_LINE", "interview_household_south", false)) or not bool(progression.call("get_mission_choice", "M02A_ASH_LINE", "original_land_register_recovered", false)):
		push_error("FAIL: M02A must retain both household testimonies and original land-record evidence.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M02A completion must return the player to Kalo and release its forest stream pin.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_ASH_LINE_PLAYTHROUGH_TESTS=PASS (original register, two distinct household testimonies, duplicate-interview guard, save/restore, revised survey, evidence persistence and Kalo return)")
	world.queue_free(); await process_frame; quit(0)
