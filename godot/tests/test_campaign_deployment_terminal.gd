extends SceneTree

class MockMissionSite:
	extends Node3D
	var last_mission_id := ""
	var last_home_position := Vector3.ZERO
	var last_home_yaw := 0.0
	var begin_count := 0
	func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
		last_mission_id = mission_id
		last_home_position = home_position
		last_home_yaw = home_yaw
		begin_count += 1


func _initialize() -> void:
	var terminal_script := load("res://scripts/campaign_deployment_terminal.gd") as Script
	if terminal_script == null:
		push_error("FAIL: Campaign deployment terminal script must exist.")
		quit(1)
		return
	var world := Node3D.new()
	root.add_child(world)
	var progression: Node = (load("res://scripts/campaign_progression.gd") as Script).new()
	world.add_child(progression)
	progression.call("configure")
	var player := CharacterBody3D.new()
	player.position = Vector3.ZERO
	world.add_child(player)
	var terminal := Node3D.new()
	terminal.set_script(terminal_script)
	world.add_child(terminal)
	terminal.call("configure", world, progression, player, Vector3(1200.0, 20.0, 400.0), 1.2)
	await process_frame
	if not bool(terminal.call("interact_with_player", player)):
		push_error("FAIL: Campaign deployment terminal must start the available M01 mission.")
		world.queue_free(); quit(1); return
	if str(progression.get("active_mission_id")) != "M01_BLACKOUT_ATOLL" or str(progression.get("progression_state")) != "active":
		push_error("FAIL: Deploying must activate M01 campaign progression.")
		world.queue_free(); quit(1); return
	if not player.global_position.is_equal_approx(Vector3(1200.0,20.0,400.0)) or not is_equal_approx(player.rotation.y,1.2):
		push_error("FAIL: Deployment terminal must move the player to the destination and orientation.")
		world.queue_free(); quit(1); return
	if bool(terminal.call("interact_with_player", player)):
		push_error("FAIL: A terminal must not start an overlapping mission while one is active.")
		world.queue_free(); quit(1); return
	var return_before_m01: Dictionary = progression.call("get_return_location")
	if not bool(return_before_m01.get("valid", false)) or not (return_before_m01.get("position", Vector3.ZERO) as Vector3).is_equal_approx(Vector3.ZERO) or not is_equal_approx(float(return_before_m01.get("yaw", 1.2)), 0.0):
		push_error("FAIL: Deployment terminal must persist the player's mainland return transform before starting M01.")
		world.queue_free(); quit(1); return
	for objective_index in range(4):
		if not bool(progression.call("advance_objective", "M01_BLACKOUT_ATOLL", objective_index)):
			push_error("FAIL: Test must complete the canonical M01 objective sequence before testing the next deployment route.")
			world.queue_free(); quit(1); return
	if not bool(progression.call("complete_active_mission", "default")):
		push_error("FAIL: M01 must complete before the Bandari route becomes available.")
		world.queue_free(); quit(1); return
	var bandari_site := MockMissionSite.new()
	bandari_site.name = "BandariCampaignSite"
	world.add_child(bandari_site)
	if not bool(terminal.call("register_route", "M01B_BANDARI_CROSSING", Vector3(13500.0, 44.45, 4500.0), -0.4, bandari_site)):
		push_error("FAIL: Campaign terminal must register the unlocked Bandari deployment route.")
		world.queue_free(); quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M01B_BANDARI_CROSSING":
		push_error("FAIL: Terminal must select the next available prerequsite-satisfied mission route.")
		world.queue_free(); quit(1); return
	player.global_position = Vector3(3.0, 0.0, 0.0)
	player.global_rotation = Vector3(0.0, 0.75, 0.0)
	var bandari_home := player.global_position
	if not bool(terminal.call("interact_with_player", player)):
		push_error("FAIL: Terminal must deploy the newly unlocked M01B route after M01 completion.")
		world.queue_free(); quit(1); return
	if str(progression.get("active_mission_id")) != "M01B_BANDARI_CROSSING" or not player.global_position.is_equal_approx(Vector3(13500.0, 44.45, 4500.0)) or not is_equal_approx(player.rotation.y, -0.4):
		push_error("FAIL: M01B deployment must activate the route and place the player at Bandari with its heading.")
		world.queue_free(); quit(1); return
	var bandari_return: Dictionary = progression.call("get_return_location")
	if not (bandari_return.get("position", Vector3.ZERO) as Vector3).is_equal_approx(bandari_home) or not is_equal_approx(float(bandari_return.get("yaw", 0.0)), 0.75):
		push_error("FAIL: M01B must persist the second deployment's own mainland return transform.")
		world.queue_free(); quit(1); return
	if bandari_site.last_mission_id != "M01B_BANDARI_CROSSING" or not bandari_site.last_home_position.is_equal_approx(bandari_home) or bandari_site.begin_count != 1:
		push_error("FAIL: The selected campaign site must receive the mission ID and saved return transform.")
		world.queue_free(); quit(1); return
	if str(terminal.call("get_next_mission_id")) != "":
		push_error("FAIL: Terminal must not offer another route while a mission is active.")
		world.queue_free(); quit(1); return
	for objective_index in range(4):
		if not bool(progression.call("advance_objective", "M01B_BANDARI_CROSSING", objective_index)):
			push_error("FAIL: Terminal test could not complete all M01B objectives before unlocking M01C.")
			world.queue_free(); quit(1); return
	if not bool(progression.call("complete_active_mission", "default")):
		push_error("FAIL: M01B must complete before the Green Front route is available.")
		world.queue_free(); quit(1); return
	var green_front_site := MockMissionSite.new()
	green_front_site.name = "GreenFrontCampaignSite"
	world.add_child(green_front_site)
	var green_front_destination := Vector3(12800.0, 152.16, 3650.0)
	if not bool(terminal.call("register_route", "M01C_GREEN_FRONT", green_front_destination, -0.88, green_front_site)):
		push_error("FAIL: Campaign terminal must register the unlocked Green Front route.")
		world.queue_free(); quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M01C_GREEN_FRONT":
		push_error("FAIL: Completing M01B must make M01C the next available deployment route.")
		world.queue_free(); quit(1); return
	player.global_position = Vector3(2.0, 0.0, 0.0)
	player.global_rotation = Vector3(0.0, -0.2, 0.0)
	var green_front_home := player.global_position
	if not bool(terminal.call("interact_with_player", player)):
		push_error("FAIL: Kalo terminal must deploy M01C after M01 and M01B are complete.")
		world.queue_free(); quit(1); return
	if str(progression.get("active_mission_id")) != "M01C_GREEN_FRONT" or not player.global_position.is_equal_approx(green_front_destination) or green_front_site.last_mission_id != "M01C_GREEN_FRONT" or green_front_site.begin_count != 1:
		push_error("FAIL: The M01C deployment route must activate the real Green Front site and destination.")
		world.queue_free(); quit(1); return
	var green_front_return: Dictionary = progression.call("get_return_location")
	if not (green_front_return.get("position", Vector3.ZERO) as Vector3).is_equal_approx(green_front_home) or not is_equal_approx(float(green_front_return.get("yaw", 0.0)), -0.2):
		push_error("FAIL: M01C deployment must persist a fresh mainland return transform.")
		world.queue_free(); quit(1); return
	if str(terminal.call("get_next_mission_id")) != "":
		push_error("FAIL: Terminal must not offer overlapping deployment while M01C is active.")
		world.queue_free(); quit(1); return
	world.queue_free(); await process_frame
	print("CAMPAIGN_DEPLOYMENT_TERMINAL_TESTS=PASS (M01, M01B and M01C prerequisite order, return transforms, site handoff and active-mission guard)")
	quit(0)

