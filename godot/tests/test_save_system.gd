extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		push_error("FAIL: Main scene could not be loaded.")
		quit(1)
		return
	var world := packed_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var player := world.get_node("Player")
	var weapon := player.get_node("WeaponController")
	var enemy := world.get_node("PerimeterHostile")
	var mission := world.get_node("MissionDirector")
	var save_system := Node.new()
	save_system.set_script(load("res://scripts/save_system.gd"))
	root.add_child(save_system)
	var day_night := world.get_node_or_null("DayNightCycle")
	var weather := world.get_node_or_null("WeatherSystem")
	var campaign := world.get_node_or_null("CampaignProgression")
	var vehicles := get_nodes_in_group("drivable_vehicles")
	var vehicle: VehicleBody3D = vehicles[0] as VehicleBody3D if not vehicles.is_empty() else null
	if day_night == null or weather == null or campaign == null or vehicle == null:
		push_error("FAIL: Main world must provide day/night and weather systems for save/load integration.")
		world.queue_free()
		quit(1)
		return
	save_system.call("configure", player, weapon, enemy, mission, day_night, weather, campaign)
	if not bool(campaign.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("FAIL: Save test must start M01 before completing its campaign objectives.")
		world.queue_free()
		quit(1)
		return
	for objective_index in range(4):
		if not bool(campaign.call("advance_objective", "M01_BLACKOUT_ATOLL", objective_index)):
			push_error("FAIL: Save test must advance each ordered M01 objective before completion.")
			world.queue_free()
			quit(1)
			return
	if not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M01B_BANDARI_CROSSING")) or not bool(campaign.call("advance_objective", "M01B_BANDARI_CROSSING", 0)) or not bool(campaign.call("record_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "escorted")):
		push_error("FAIL: Save test must create completed M01 and a partially active M01B before snapshotting.")
		world.queue_free()
		quit(1)
		return
	for objective_index in range(1, 4):
		if not bool(campaign.call("advance_objective", "M01B_BANDARI_CROSSING", objective_index)):
			push_error("FAIL: Save test must complete the remaining M01B objectives before starting M01C.")
			world.queue_free()
			quit(1)
			return
	if not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M01C_GREEN_FRONT")) or not bool(campaign.call("advance_objective", "M01C_GREEN_FRONT", 0)):
		push_error("FAIL: Save test must create a partially active M01C after completing M01B.")
		world.queue_free()
		quit(1)
		return
	if not bool(campaign.call("set_return_location", Vector3(12800.0, 152.16, 3650.0), -0.88)) or not bool(campaign.call("record_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", true)) or not bool(campaign.call("record_mission_choice", "M01C_GREEN_FRONT", "leah_dialogue_step", 3)):
		push_error("FAIL: Save test must persist the M01C return transform, recovered KWFS register and Leah dialogue state.")
		world.queue_free()
		quit(1)
		return
	var save_path := "user://kylan_test_save.json"
	var failures := 0

	player.call("apply_damage", 32.0)
	player.position = Vector3(12.0, 3.0, -8.0)
	weapon.call("fire_at", enemy)
	weapon.call("tick", 0.3)
	enemy.call("apply_damage", 15.0)
	var expected_health := float(player.call("get_health"))
	var expected_enemy_health := float(enemy.get("current_health"))
	var expected_ammo := int(weapon.get("ammo_in_mag"))
	vehicle.global_position = Vector3(3333.0, 1111.0, -222.0)
	vehicle.global_rotation = Vector3(0.0, 0.7, 0.0)
	vehicle.linear_velocity = Vector3(4.0, 0.0, -3.0)
	vehicle.angular_velocity = Vector3(0.0, 0.15, 0.0)
	vehicle.call("set_headlights_enabled", true)
	vehicle.call("apply_vehicle_damage", 35.0, "save-test")
	var expected_vehicle_health := float(vehicle.call("get_vehicle_health"))
	var expected_vehicle_position: Vector3 = vehicle.global_position
	var expected_vehicle_rotation: Vector3 = vehicle.global_rotation
	var expected_vehicle_velocity: Vector3 = vehicle.linear_velocity
	var expected_vehicle_angular_velocity: Vector3 = vehicle.angular_velocity
	day_night.call("set_time_of_day", 18.25)
	weather.call("set_weather", "storm")

	if not bool(save_system.call("save_to_path", save_path)):
		push_error("FAIL: Save system must write a valid snapshot.")
		failures += 1
	else:
		var snapshot_file := FileAccess.open(save_path, FileAccess.READ)
		var saved_snapshot: Dictionary = JSON.parse_string(snapshot_file.get_as_text())
		snapshot_file.close()
		if int(saved_snapshot.get("version", -1)) != 4 or not saved_snapshot.has("campaign_progression") or not saved_snapshot.has("vehicle_state"):
			push_error("FAIL: New saves must use schema version four and include campaign progression and the live vehicle snapshot.")
			failures += 1
		else:
			var campaign_snapshot: Dictionary = saved_snapshot["campaign_progression"]
			var saved_context: Dictionary = campaign_snapshot.get("mission_context", {})
			var green_front_context: Dictionary = saved_context.get("M01C_GREEN_FRONT", {})
			if int(campaign_snapshot.get("schema_version", -1)) != 2 or str(saved_context.get("M01B_BANDARI_CROSSING", {}).get("civilian_rescue", "")) != "escorted" or not bool(green_front_context.get("kwfs_register_recovered", false)) or int(green_front_context.get("leah_dialogue_step", -1)) != 3:
				push_error("FAIL: Top-level save v4 must include campaign schema v2, the M01B rescue choice and active M01C register/dialogue state.")
				failures += 1

	player.call("apply_damage", 40.0)
	player.position = Vector3(-99.0, 0.0, 99.0)
	vehicle.global_position = Vector3(-5000.0, 50.0, 5000.0)
	vehicle.global_rotation = Vector3(0.1, 2.2, 0.2)
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	vehicle.call("set_headlights_enabled", false)
	vehicle.call("repair_vehicle", 100.0)
	day_night.call("set_time_of_day", 9.5)
	weather.call("set_weather", "clear")
	campaign.call("record_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "skipped")
	campaign.call("record_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", false)
	campaign.call("record_mission_choice", "M01C_GREEN_FRONT", "leah_dialogue_step", 0)
	campaign.call("set_return_location", Vector3(-1000.0, 12.0, 900.0), -1.2)
	campaign.call("fail_active_mission", "save-test mutation")
	weapon.call("fire_at", null)
	weapon.call("tick", 0.3)
	enemy.call("apply_damage", 30.0)
	var backup_move_error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(save_path),
		ProjectSettings.globalize_path(save_path + ".bak")
	)
	if backup_move_error != OK:
		push_error("FAIL: Test must be able to simulate an interrupted atomic save.")
		failures += 1

	if not bool(save_system.call("load_from_path", save_path)):
		push_error("FAIL: Save system must restore a valid snapshot.")
		failures += 1
	if not is_equal_approx(float(player.call("get_health")), expected_health):
		push_error("FAIL: Loading must restore player health.")
		failures += 1
	if not player.position.is_equal_approx(Vector3(12.0, 3.0, -8.0)):
		push_error("FAIL: Loading must restore player position.")
		failures += 1
	if int(weapon.get("ammo_in_mag")) != expected_ammo:
		push_error("FAIL: Loading must restore magazine ammunition.")
		failures += 1
	if not is_equal_approx(float(enemy.get("current_health")), expected_enemy_health):
		push_error("FAIL: Loading must restore hostile health.")
		failures += 1
	if not is_equal_approx(float(day_night.get("time_of_day_hours")), 18.25):
		push_error("FAIL: Loading must restore day/night time of day.")
		failures += 1
	if str(weather.call("get_weather_state")) != "storm":
		push_error("FAIL: Loading must restore the saved weather state.")
		failures += 1
	if str(campaign.get("active_mission_id")) != "M01C_GREEN_FRONT" or campaign.call("get_completed_mission_ids") != ["M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING"] or int(campaign.get("current_objective_index")) != 1:
		push_error("FAIL: Loading must restore completed M01/M01B history and the partially completed M01C objective index.")
		failures += 1
	var restored_bandari_return: Dictionary = campaign.call("get_return_location")
	if not bool(restored_bandari_return.get("valid", false)) or not (restored_bandari_return.get("position", Vector3.ZERO) as Vector3).is_equal_approx(Vector3(12800.0, 152.16, 3650.0)) or not is_equal_approx(float(restored_bandari_return.get("yaw", 0.0)), -0.88):
		push_error("FAIL: Loading must restore the saved M01C Green Front deployment return transform.")
		failures += 1
	if str(campaign.call("get_mission_choice", "M01B_BANDARI_CROSSING", "civilian_rescue", "")) != "escorted":
		push_error("FAIL: Loading must restore the saved Bandari civilian-rescue choice.")
		failures += 1
	if not bool(campaign.call("get_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", false)) or int(campaign.call("get_mission_choice", "M01C_GREEN_FRONT", "leah_dialogue_step", -1)) != 3:
		push_error("FAIL: Loading must restore the recovered KWFS register and Leah dialogue progress in M01C.")
		failures += 1
	if not vehicle.global_position.is_equal_approx(expected_vehicle_position) or not vehicle.global_rotation.is_equal_approx(expected_vehicle_rotation):
		push_error("FAIL: Loading must restore the saved vehicle position and orientation.")
		failures += 1
	if not vehicle.linear_velocity.is_equal_approx(expected_vehicle_velocity) or not vehicle.angular_velocity.is_equal_approx(expected_vehicle_angular_velocity):
		push_error("FAIL: Loading must restore the saved vehicle linear and angular velocity.")
		failures += 1
	if not bool(vehicle.call("get_headlights_enabled")):
		push_error("FAIL: Loading must restore the saved vehicle headlight state.")
		failures += 1
	if not is_equal_approx(float(vehicle.call("get_vehicle_health")), expected_vehicle_health):
		push_error("FAIL: Loading must restore saved vehicle durability.")
		failures += 1
	var driver_save_path := "user://kylan_driver_save.json"
	player.global_position = vehicle.global_position + Vector3(0.0, 0.0, 2.2)
	if not bool(vehicle.call("interact_with_player", player)):
		push_error("FAIL: Test must enter the vehicle before recording the driver state.")
		failures += 1
	if not bool(save_system.call("save_to_path", driver_save_path)):
		push_error("FAIL: Save while driving must succeed.")
		failures += 1
	else:
		var driver_snapshot_file := FileAccess.open(driver_save_path, FileAccess.READ)
		var driver_snapshot: Dictionary = JSON.parse_string(driver_snapshot_file.get_as_text())
		driver_snapshot_file.close()
		if not bool(driver_snapshot.get("vehicle_state", {}).get("player_is_driver", false)):
			push_error("FAIL: Vehicle snapshot must record whether the player is driving.")
			failures += 1
	vehicle.call("exit_vehicle")
	vehicle.global_position += Vector3(20.0, 0.0, 0.0)
	if not bool(save_system.call("load_from_path", driver_save_path)):
		push_error("FAIL: Driving save must restore successfully.")
		failures += 1
	if vehicle.get("driver") != player or player.visible or not (vehicle.get_node("CameraRig/Camera3D") as Camera3D).current:
		push_error("FAIL: Loading a driving save must restore driver ownership, hidden player avatar and vehicle camera.")
		failures += 1
	vehicle.call("exit_vehicle")
	if str(mission.get("mission_state")) != "active":
		push_error("FAIL: Loading a live mission must restore its active state.")
		failures += 1
	if bool(enemy.get("is_dead")) or int(enemy.get("collision_layer")) == 0:
		push_error("FAIL: Loading a live save must restore enemy visibility and collision.")
		failures += 1

	enemy.call("apply_damage", 1000.0)
	if str(mission.get("mission_state")) != "completed":
		push_error("FAIL: Test setup must complete the mission before saving the completed state.")
		failures += 1
	if not bool(save_system.call("save_to_path", save_path)):
		push_error("FAIL: Completed mission snapshot must save.")
		failures += 1
	if FileAccess.file_exists(save_path + ".tmp") or FileAccess.file_exists(save_path + ".bak"):
		push_error("FAIL: Successful atomic save must not leave temporary or backup files behind.")
		failures += 1
	enemy.call("restore_health", 40.0)
	mission.call("restore_saved_state", "active")
	if not bool(save_system.call("load_from_path", save_path)):
		push_error("FAIL: Completed mission snapshot must load.")
		failures += 1
	if not bool(enemy.get("is_dead")) or str(mission.get("mission_state")) != "completed":
		push_error("FAIL: Loading a completed save must restore the defeated hostile and completed mission.")
		failures += 1

	var valid_file := FileAccess.open(save_path, FileAccess.READ)
	var valid_payload: Dictionary = JSON.parse_string(valid_file.get_as_text())
	valid_file.close()
	var legacy_path := "user://kylan_legacy_v1_save.json"
	var legacy_payload: Dictionary = valid_payload.duplicate(true)
	legacy_payload["version"] = 1
	legacy_payload.erase("time_of_day_hours")
	legacy_payload.erase("weather_state")
	var legacy_file := FileAccess.open(legacy_path, FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify(legacy_payload))
	legacy_file.close()
	day_night.call("set_time_of_day", 7.75)
	weather.call("set_weather", "rain")
	if not bool(save_system.call("load_from_path", legacy_path)):
		push_error("FAIL: Legacy version-one saves must remain loadable after the save schema upgrade.")
		failures += 1
	if not is_equal_approx(float(day_night.get("time_of_day_hours")), 7.75) or str(weather.call("get_weather_state")) != "rain":
		push_error("FAIL: Loading a legacy save must preserve current environment values when the old schema did not store them.")
		failures += 1
	if str(campaign.get("active_mission_id")) != "M01C_GREEN_FRONT" or int(campaign.get("current_objective_index")) != 1:
		push_error("FAIL: Loading a legacy version-one save must not reset M01C campaign progress.")
		failures += 1

	var legacy_v2_path := "user://kylan_legacy_v2_save.json"
	var legacy_v2_payload: Dictionary = valid_payload.duplicate(true)
	legacy_v2_payload["version"] = 2
	legacy_v2_payload.erase("campaign_progression")
	legacy_v2_payload["time_of_day_hours"] = 16.0
	legacy_v2_payload["weather_state"] = "cloudy"
	var legacy_v2_file := FileAccess.open(legacy_v2_path, FileAccess.WRITE)
	legacy_v2_file.store_string(JSON.stringify(legacy_v2_payload))
	legacy_v2_file.close()
	campaign.call("fail_active_mission", "migration-test")
	day_night.call("set_time_of_day", 5.0)
	weather.call("set_weather", "clear")
	if not bool(save_system.call("load_from_path", legacy_v2_path)):
		push_error("FAIL: Legacy version-two saves must remain loadable after the campaign schema upgrade.")
		failures += 1
	if not is_equal_approx(float(day_night.get("time_of_day_hours")), 16.0) or str(weather.call("get_weather_state")) != "cloudy":
		push_error("FAIL: Version-two migration must still restore saved environment values.")
		failures += 1
	if str(campaign.get("progression_state")) != "failed" or str(campaign.get("active_mission_id")) != "M01C_GREEN_FRONT" or int(campaign.get("current_objective_index")) != 1:
		push_error("FAIL: Version-two saves without campaign data must preserve the current M01C campaign state.")
		failures += 1

	var legacy_v3_path := "user://kylan_legacy_v3_save.json"
	var legacy_v3_payload: Dictionary = valid_payload.duplicate(true)
	legacy_v3_payload["version"] = 3
	legacy_v3_payload["vehicle_state"].erase("vehicle_health")
	var legacy_v3_file := FileAccess.open(legacy_v3_path, FileAccess.WRITE)
	legacy_v3_file.store_string(JSON.stringify(legacy_v3_payload))
	legacy_v3_file.close()
	vehicle.call("apply_vehicle_damage", 50.0, "migration-test")
	if not bool(save_system.call("load_from_path", legacy_v3_path)):
		push_error("FAIL: Legacy version-three vehicle saves must remain loadable after the durability schema upgrade.")
		failures += 1
	if not is_equal_approx(float(vehicle.call("get_vehicle_health")), 100.0):
		push_error("FAIL: Version-three vehicles without a durability field must migrate to full health.")
		failures += 1

	var bad_environment_path := "user://kylan_bad_environment_save.json"
	var invalid_environment_payload: Dictionary = valid_payload.duplicate(true)
	invalid_environment_payload["time_of_day_hours"] = 24.0
	var invalid_environment_file := FileAccess.open(bad_environment_path, FileAccess.WRITE)
	invalid_environment_file.store_string(JSON.stringify(invalid_environment_payload))
	invalid_environment_file.close()
	player.global_position = Vector3(44.0, 2.0, 55.0)
	day_night.call("set_time_of_day", 8.5)
	weather.call("set_weather", "clear")
	var position_before_environment_error: Vector3 = player.global_position
	if bool(save_system.call("load_from_path", bad_environment_path)):
		push_error("FAIL: Out-of-range time-of-day data must be rejected.")
		failures += 1
	if not player.global_position.is_equal_approx(position_before_environment_error) or not is_equal_approx(float(day_night.get("time_of_day_hours")), 8.5) or str(weather.call("get_weather_state")) != "clear":
		push_error("FAIL: Invalid environment data must not partially mutate player or environment state.")
		failures += 1
	invalid_environment_payload["time_of_day_hours"] = 12.0
	invalid_environment_payload["weather_state"] = "hurricane"
	invalid_environment_file = FileAccess.open(bad_environment_path, FileAccess.WRITE)
	invalid_environment_file.store_string(JSON.stringify(invalid_environment_payload))
	invalid_environment_file.close()
	if bool(save_system.call("load_from_path", bad_environment_path)):
		push_error("FAIL: Unsupported saved weather names must be rejected.")
		failures += 1
	if not player.global_position.is_equal_approx(position_before_environment_error) or not is_equal_approx(float(day_night.get("time_of_day_hours")), 8.5) or str(weather.call("get_weather_state")) != "clear":
		push_error("FAIL: Unsupported weather data must not partially mutate player or environment state.")
		failures += 1

	var bad_path := "user://kylan_bad_test_save.json"
	var bad_file := FileAccess.open(bad_path, FileAccess.WRITE)
	if bad_file != null:
		bad_file.store_string("{not valid json")
		bad_file.close()
	if bool(save_system.call("load_from_path", bad_path)):
		push_error("FAIL: Corrupt save data must be rejected safely.")
		failures += 1
	if bad_file == null:
		push_error("FAIL: Test fixture for corrupt JSON must be writable.")
		failures += 1
	else:
		var typed_bad_file := FileAccess.open(bad_path, FileAccess.WRITE)
		typed_bad_file.store_string(JSON.stringify({
			"version": 2,
			"player_position": ["north", 0, 0],
			"player_health": 100.0,
			"player_rotation_y": 0.0,
			"enemy_health": 60.0,
			"ammo_in_mag": 12,
			"reserve_ammo": 48,
			"mission_state": "active",
			"time_of_day_hours": 12.0,
			"weather_state": "clear"
		}))
		typed_bad_file.close()
		var position_before_bad_load: Vector3 = player.global_position
		if bool(save_system.call("load_from_path", bad_path)):
			push_error("FAIL: Save values with wrong types must be rejected.")
			failures += 1
		if not player.global_position.is_equal_approx(position_before_bad_load):
			push_error("FAIL: Invalid save data must not partially mutate the game state.")
			failures += 1

	if bool(save_system.call("load_from_path", "user://file_that_does_not_exist_kylan.json")):
		push_error("FAIL: Loading a missing save must fail safely.")
		failures += 1

	var m02_save_path := "user://kylan_m02_campaign_save.json"
	if not bool(campaign.call("advance_objective", "M01C_GREEN_FRONT", 1)) or not bool(campaign.call("advance_objective", "M01C_GREEN_FRONT", 2)) or not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M02_CANOPY_FIRE")):
		push_error("FAIL: Save test must unlock and start M02 after completing the three Act I chapters.")
		failures += 1
	else:
		campaign.call("set_return_location", Vector3(-3550.0, 1580.0, 0.0), 0.34)
		campaign.call("record_mission_choice", "M02_CANOPY_FIRE", "nalia_dialogue_step", 2)
		campaign.call("record_mission_choice", "M02_CANOPY_FIRE", "evacuation_started", true)
		campaign.call("record_mission_choice", "M02_CANOPY_FIRE", "fire_front_0_suppressed", true)
		if not bool(save_system.call("save_to_path", m02_save_path)):
			push_error("FAIL: Active M02 fire-response progress must save through the top-level save system.")
			failures += 1
		else:
			campaign.call("record_mission_choice", "M02_CANOPY_FIRE", "fire_front_0_suppressed", false)
			campaign.call("fail_active_mission", "M02 save/restore mutation")
			if not bool(save_system.call("load_from_path", m02_save_path)):
				push_error("FAIL: Active M02 campaign save must restore through the top-level save system.")
				failures += 1
			if str(campaign.get("active_mission_id")) != "M02_CANOPY_FIRE" or str(campaign.get("progression_state")) != "active" or int(campaign.get("current_objective_index")) != 0 or not bool(campaign.call("get_mission_choice", "M02_CANOPY_FIRE", "fire_front_0_suppressed", false)):
				push_error("FAIL: M02 restore must retain the active chapter, objective index and suppressed fire front.")
				failures += 1
		var tembwe_site := world.get_node_or_null("TembweCampaignSite") as Node3D
		if tembwe_site == null or not tembwe_site.visible or not tembwe_site.is_in_group("world_stream_anchors") or bool(tembwe_site.call("is_fire_active", 0)) or not bool(tembwe_site.call("is_fire_active", 1)):
			push_error("FAIL: Loading M02 must reactivate the forest site and restore individual fire-front state.")
			failures += 1

	var m02a_save_path := "user://kylan_m02a_campaign_save.json"
	if not bool(campaign.call("advance_objective", "M02_CANOPY_FIRE", 0)) or not bool(campaign.call("advance_objective", "M02_CANOPY_FIRE", 1)) or not bool(campaign.call("advance_objective", "M02_CANOPY_FIRE", 2)) or not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M02A_ASH_LINE")):
		push_error("FAIL: Save test must unlock M02A after completing Roots & Smoke.")
		failures += 1
	else:
		campaign.call("set_return_location", Vector3(-2900.0, 1565.0, 850.0), 0.22)
		campaign.call("record_mission_choice", "M02A_ASH_LINE", "original_land_register_recovered", true)
		campaign.call("record_mission_choice", "M02A_ASH_LINE", "interview_household_north", true)
		campaign.call("record_mission_choice", "M02A_ASH_LINE", "interview_household_south", true)
		if not bool(campaign.call("advance_objective", "M02A_ASH_LINE", 0)) or not bool(campaign.call("advance_objective", "M02A_ASH_LINE", 1)):
			push_error("FAIL: M02A save test must reach the revised-survey objective after both interviews.")
			failures += 1
		if not bool(save_system.call("save_to_path", m02a_save_path)):
			push_error("FAIL: M02A original register and both household testimonies must save through the top-level save system.")
			failures += 1
		else:
			campaign.call("record_mission_choice", "M02A_ASH_LINE", "interview_household_north", false)
			campaign.call("fail_active_mission", "M02A save/restore mutation")
			if not bool(save_system.call("load_from_path", m02a_save_path)):
				push_error("FAIL: M02A campaign save must restore through the top-level save system.")
				failures += 1
			if str(campaign.get("active_mission_id")) != "M02A_ASH_LINE" or int(campaign.get("current_objective_index")) != 2 or not bool(campaign.call("get_mission_choice", "M02A_ASH_LINE", "original_land_register_recovered", false)) or not bool(campaign.call("get_mission_choice", "M02A_ASH_LINE", "interview_household_north", false)) or not bool(campaign.call("get_mission_choice", "M02A_ASH_LINE", "interview_household_south", false)):
				push_error("FAIL: M02A restore must retain objective index, original land register and both household testimonies.")
				failures += 1
		var ash_line_site := world.get_node_or_null("AshLineCampaignSite") as Node3D
		if ash_line_site == null or not ash_line_site.visible or not ash_line_site.is_in_group("world_stream_anchors"):
			push_error("FAIL: Loading M02A must reactivate its foothill investigation site and terrain anchor.")
			failures += 1

	var m02b_save_path := "user://kylan_m02b_campaign_save.json"
	if not bool(campaign.call("advance_objective", "M02A_ASH_LINE", 2)) or not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M02B_BROKEN_BADGE")):
		push_error("FAIL: Save test must unlock Chain of Custody after Smoke on the Ridge.")
		failures += 1
	else:
		campaign.call("set_return_location", Vector3(-500.0, 2880.0, -5125.0), -0.35)
		var chain_site := world.get_node_or_null("ChainOfCustodyCampaignSite") as Node3D
		var substation_gate := chain_site.get_node("SubstationGate") as Node3D if chain_site != null else null
		var kc_contact := chain_site.get_node("KCContact") as CharacterBody3D if chain_site != null else null
		if substation_gate == null or kc_contact == null:
			push_error("FAIL: M02B save test must load the substation gate and K.C. contact.")
			failures += 1
		else:
			player.global_position = substation_gate.global_position + Vector3(0.0, 0.0, 1.0)
			if not bool(substation_gate.call("interact_with_player", player)):
				push_error("FAIL: M02B save test must reach the MP substation before contacting K.C.")
				failures += 1
			player.global_position = kc_contact.global_position + Vector3(0.0, 0.0, 1.0)
			if not bool(kc_contact.call("interact_with_player", player)):
				push_error("FAIL: M02B save test must preserve the manifest with K.C. before saving.")
				failures += 1
			if not bool(save_system.call("save_to_path", m02b_save_path)):
				push_error("FAIL: M02B K.C. manifest and trust state must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice", "M02B_BROKEN_BADGE", "kc_trust", 0)
				campaign.call("fail_active_mission", "M02B save/restore mutation")
				if not bool(save_system.call("load_from_path", m02b_save_path)):
					push_error("FAIL: M02B campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M02B_BROKEN_BADGE" or int(campaign.get("current_objective_index")) != 2 or not bool(campaign.call("get_mission_choice", "M02B_BROKEN_BADGE", "kc_manifest_preserved", false)) or int(campaign.call("get_mission_choice", "M02B_BROKEN_BADGE", "kc_trust", 0)) != 1:
					push_error("FAIL: M02B restore must retain K.C. manifest evidence, trust and the active extraction objective.")
					failures += 1
			if not chain_site.visible or not chain_site.is_in_group("world_stream_anchors") or not bool(kc_contact.call("is_following")):
				push_error("FAIL: Loading M02B must reactivate the substation and restore K.C.'s companion-follow state.")
				failures += 1

	var m03_save_path := "user://kylan_m03_campaign_save.json"
	if not bool(campaign.call("advance_objective", "M02B_BROKEN_BADGE", 2)) or not bool(campaign.call("complete_active_mission", "default")) or not bool(campaign.call("start_mission", "M03_FATHERS_LEDGER")):
		push_error("FAIL: Save test must unlock Ghost of 2021 after Chain of Custody.")
		failures += 1
	else:
		campaign.call("set_return_location", Vector3(5875.0, 3084.0, -6125.0), -0.62)
		var ghost_site := world.get_node_or_null("Ghost2021CampaignSite") as Node3D
		var kc_field := ghost_site.get_node_or_null("KCFieldContact") as CharacterBody3D if ghost_site != null else null
		var rail_archive := ghost_site.get_node_or_null("RailSurveyArchive") as Node3D if ghost_site != null else null
		var journal_actor := ghost_site.get_node_or_null("SamuelFieldJournal") as Node3D if ghost_site != null else null
		if kc_field == null or rail_archive == null or journal_actor == null:
			push_error("FAIL: M03 save test must load K.C., rail archive and Samuel's journal.")
			failures += 1
		else:
			player.global_position = kc_field.global_position + Vector3(0.0,0.0,1.0)
			if not bool(kc_field.call("interact_with_player",player)):
				push_error("FAIL: M03 save test must verify the transfer discrepancy with K.C.")
				failures += 1
			player.global_position = rail_archive.global_position + Vector3(0.0,0.0,1.0)
			if not bool(rail_archive.call("interact_with_player",player)):
				push_error("FAIL: M03 save test must locate the correct rail survey archive.")
				failures += 1
			player.global_position = journal_actor.global_position + Vector3(0.0,0.0,1.0)
			if not bool(journal_actor.call("interact_with_player",player)):
				push_error("FAIL: M03 save test must recover Samuel's 2021 journal before saving.")
				failures += 1
			if not bool(save_system.call("save_to_path",m03_save_path)):
				push_error("FAIL: M03 K.C., archive and journal evidence must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M03_FATHERS_LEDGER","samuel_journal_recovered",false)
				campaign.call("fail_active_mission","M03 save/restore mutation")
				if not bool(save_system.call("load_from_path",m03_save_path)):
					push_error("FAIL: M03 campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M03_FATHERS_LEDGER" or int(campaign.get("current_objective_index")) != 2 or not bool(campaign.call("get_mission_choice","M03_FATHERS_LEDGER","kc_transfer_discrepancy_verified",false)) or not bool(campaign.call("get_mission_choice","M03_FATHERS_LEDGER","correct_archive_located",false)) or not bool(campaign.call("get_mission_choice","M03_FATHERS_LEDGER","samuel_journal_recovered",false)):
					push_error("FAIL: M03 restore must retain K.C. discrepancy, archive location and Samuel's journal evidence.")
					failures += 1
			if not ghost_site.visible or not ghost_site.is_in_group("world_stream_anchors") or not bool(kc_field.call("is_following")):
				push_error("FAIL: Loading M03 must reactivate the Solis rail depot and restore K.C.'s companion-follow state.")
				failures += 1

	var m03a_save_path := "user://kylan_m03a_campaign_save.json"
	if not bool(campaign.call("advance_objective","M03_FATHERS_LEDGER",2)) or not bool(campaign.call("complete_active_mission","default")) or not bool(campaign.call("start_mission","M03A_THE_WITNESS")):
		push_error("FAIL: Save test must unlock A Name in the Dust after Ghost of 2021.")
		failures += 1
	else:
		campaign.call("set_return_location",Vector3(750.0,2850.0,-5125.0),0.45)
		var witness_site := world.get_node_or_null("NameInDustCampaignSite") as Node3D
		var notice := witness_site.get_node_or_null("ClerkNoticeBoard") as Node3D if witness_site != null else null
		var clerk := witness_site.get_node_or_null("FormerRecordsClerk") as CharacterBody3D if witness_site != null else null
		var protection := witness_site.get_node_or_null("WitnessProtectionChoice") as Node3D if witness_site != null else null
		var legal_desk := witness_site.get_node_or_null("LegalAidCopyDesk") as Node3D if witness_site != null else null
		if notice == null or clerk == null or protection == null or legal_desk == null:
			push_error("FAIL: M03A save test must load notice board, clerk, protection choice and legal aid desk.")
			failures += 1
		else:
			player.global_position = notice.global_position + Vector3(0.0,0.0,1.0)
			if not bool(notice.call("interact_with_player",player)):
				push_error("FAIL: M03A save test must find the former records clerk.")
				failures += 1
			player.global_position = clerk.global_position + Vector3(0.0,0.0,1.0)
			if not bool(clerk.call("interact_with_player",player)):
				push_error("FAIL: M03A save test must establish credibility with the clerk.")
				failures += 1
			player.global_position = protection.global_position + Vector3(0.0,0.0,1.0)
			if not bool(protection.call("interact_with_player",player)):
				push_error("FAIL: M03A save test must protect the clerk's testimony before saving.")
				failures += 1
			if not bool(save_system.call("save_to_path",m03a_save_path)):
				push_error("FAIL: M03A witness-protection and evidence-strength state must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M03A_THE_WITNESS","witness_protection",0)
				campaign.call("record_mission_choice","M03A_THE_WITNESS","evidence_strength",1)
				campaign.call("fail_active_mission","M03A save/restore mutation")
				if not bool(save_system.call("load_from_path",m03a_save_path)):
					push_error("FAIL: M03A campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M03A_THE_WITNESS" or int(campaign.get("current_objective_index")) != 3 or not bool(campaign.call("get_mission_choice","M03A_THE_WITNESS","witness_protected",false)) or int(campaign.call("get_mission_choice","M03A_THE_WITNESS","evidence_strength",0)) != 2:
					push_error("FAIL: M03A restore must retain protected testimony, evidence strength and the legal-aid objective.")
					failures += 1
			if not witness_site.visible or not witness_site.is_in_group("world_stream_anchors") or not bool(clerk.call("is_following")):
				push_error("FAIL: Loading M03A must reactivate Wanyaga and restore the witness escort.")
				failures += 1
			clerk.global_position = legal_desk.global_position + Vector3(0.0,0.0,1.0)
			player.global_position = legal_desk.global_position + Vector3(0.0,0.0,1.0)
			if not bool(legal_desk.call("interact_with_player",player)) or not bool(campaign.call("get_mission_choice","M03A_THE_WITNESS","second_copy_preserved",false)):
				push_error("FAIL: Restored M03A must complete the legal-aid second-copy handoff.")
				failures += 1

	var m03b_save_path := "user://kylan_m03b_campaign_save.json"
	if not bool(campaign.call("start_mission","M03B_STATION_FOUR")):
		push_error("FAIL: Save test must unlock Old Growth after A Name in the Dust.")
		failures += 1
	else:
		campaign.call("set_return_location",Vector3(-2875.0,1530.0,-3125.0),0.18)
		var station_site := world.get_node_or_null("StationFourCampaignSite") as Node3D
		var drives := station_site.get_node_or_null("MonitoringDriveArchive") as Node3D if station_site != null else null
		var records := station_site.get_node_or_null("CommunityLandRecordTerminal") as Node3D if station_site != null else null
		if drives == null or records == null:
			push_error("FAIL: M03B save test must load monitoring drives and community records.")
			failures += 1
		else:
			player.global_position = drives.global_position + Vector3(0.0,0.0,1.0)
			if not bool(drives.call("interact_with_player",player)):
				push_error("FAIL: M03B save test must recover monitoring drives.")
				failures += 1
			player.global_position = records.global_position + Vector3(0.0,0.0,1.0)
			if not bool(records.call("interact_with_player",player)):
				push_error("FAIL: M03B save test must compare community land records.")
				failures += 1
			if not bool(save_system.call("save_to_path",m03b_save_path)):
				push_error("FAIL: M03B monitoring and corroboration evidence must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M03B_STATION_FOUR","monitoring_drives_recovered",false)
				campaign.call("fail_active_mission","M03B save/restore mutation")
				if not bool(save_system.call("load_from_path",m03b_save_path)):
					push_error("FAIL: M03B campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M03B_STATION_FOUR" or int(campaign.get("current_objective_index")) != 2 or not bool(campaign.call("get_mission_choice","M03B_STATION_FOUR","monitoring_drives_recovered",false)) or not bool(campaign.call("get_mission_choice","M03B_STATION_FOUR","community_land_records_compared",false)) or int(campaign.call("get_mission_choice","M03B_STATION_FOUR","corroborating_evidence_strength",0)) != 2:
					push_error("FAIL: M03B restore must retain monitoring drives, community record comparison and evidence strength.")
					failures += 1
			if not station_site.visible or not station_site.is_in_group("world_stream_anchors"):
				push_error("FAIL: Loading M03B must reactivate Ranger Station 4 and its forest chunk.")
				failures += 1

	var m04_save_path := "user://kylan_m04_campaign_save.json"
	if not bool(campaign.call("advance_objective","M03B_STATION_FOUR",2)) or not bool(campaign.call("complete_active_mission","default")) or not bool(campaign.call("start_mission","M04_SPLIT_FREQUENCY")):
		push_error("FAIL: Save test must unlock The Hard Choice after Old Growth.")
		failures += 1
	else:
		campaign.call("set_return_location",Vector3(4125.0,1100.0,875.0),-0.28)
		var hard_choice_site := world.get_node_or_null("HardChoiceCampaignSite") as Node3D
		var branch_b := hard_choice_site.get_node_or_null("ProtectBroadcastFirstChoice") as Node3D if hard_choice_site != null else null
		var broadcast_console := hard_choice_site.get_node_or_null("TariqBroadcastConsole") as Node3D if hard_choice_site != null else null
		var evidence_vault := hard_choice_site.get_node_or_null("EvidenceChainVault") as Node3D if hard_choice_site != null else null
		if branch_b == null or broadcast_console == null or evidence_vault == null:
			push_error("FAIL: M04 save test must load broadcast choice, Tariq console and evidence vault.")
			failures += 1
		else:
			player.global_position = branch_b.global_position + Vector3(0.0,0.0,1.0)
			if not bool(branch_b.call("interact_with_player",player)):
				push_error("FAIL: M04 save test must select the broadcast-first branch.")
				failures += 1
			player.global_position = broadcast_console.global_position + Vector3(0.0,0.0,1.0)
			if not bool(broadcast_console.call("interact_with_player",player)):
				push_error("FAIL: M04 save test must protect the broadcast before saving.")
				failures += 1
			if not bool(save_system.call("save_to_path",m04_save_path)):
				push_error("FAIL: M04 branch-B state must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M04_SPLIT_FREQUENCY","priority","A")
				campaign.call("record_mission_choice","M04_SPLIT_FREQUENCY","broadcast_live",false)
				campaign.call("fail_active_mission","M04 save/restore mutation")
				if not bool(save_system.call("load_from_path",m04_save_path)):
					push_error("FAIL: M04 branch-B campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M04_SPLIT_FREQUENCY" or int(campaign.get("current_objective_index")) != 2 or str(campaign.call("get_mission_choice","M04_SPLIT_FREQUENCY","priority","")) != "B" or not bool(campaign.call("get_mission_choice","M04_SPLIT_FREQUENCY","broadcast_live",false)) or not bool(campaign.call("get_mission_choice","M04_SPLIT_FREQUENCY","m04d_unlocked",false)):
					push_error("FAIL: M04 restore must retain broadcast-first branch and M04D unlock.")
					failures += 1
			if not hard_choice_site.visible or not hard_choice_site.is_in_group("world_stream_anchors"):
				push_error("FAIL: Loading M04 must reactivate the Mawingu safehouse and urban chunk.")
				failures += 1
			player.global_position = evidence_vault.global_position + Vector3(0.0,0.0,1.0)
			if not bool(evidence_vault.call("interact_with_player",player)) or str(campaign.call("get_mission_history").back().get("outcome_branch","")) != "B":
				push_error("FAIL: Restored M04 branch B must complete and preserve its branch history.")

	var m04a_save_path := "user://kylan_m04a_campaign_save.json"
	if not bool(campaign.call("start_mission","M04A_MISSING_VOTES")):
		push_error("FAIL: Save test must unlock Paper Republic after The Hard Choice.")
		failures += 1
	else:
		campaign.call("set_return_location",Vector3(4125.0,1100.0,875.0),0.62)
		var paper_site := world.get_node_or_null("PaperRepublicCampaignSite") as Node3D
		var copy_a := paper_site.get_node_or_null("IndependentRecordCopyA") as Node3D if paper_site != null else null
		var copy_b := paper_site.get_node_or_null("IndependentRecordCopyB") as Node3D if paper_site != null else null
		var records_clerk := paper_site.get_node_or_null("RecordsClerk") as CharacterBody3D if paper_site != null else null
		var safe_route := paper_site.get_node_or_null("ClerkSafeRoute") as Node3D if paper_site != null else null
		var amara_desk := paper_site.get_node_or_null("AmaraDeliveryDesk") as Node3D if paper_site != null else null
		if copy_a == null or copy_b == null or records_clerk == null or safe_route == null or amara_desk == null:
			push_error("FAIL: M04A save test must load both parliamentary records, the clerk, safe route and Amara's desk.")
			failures += 1
		else:
			player.global_position = copy_a.global_position + Vector3(0.0,0.0,1.0)
			if not bool(copy_a.call("interact_with_player",player)):
				push_error("FAIL: M04A save test must recover the first independent record.")
				failures += 1
			player.global_position = copy_b.global_position + Vector3(0.0,0.0,1.0)
			if not bool(copy_b.call("interact_with_player",player)):
				push_error("FAIL: M04A save test must recover the second independent record.")
				failures += 1
			player.global_position = records_clerk.global_position + Vector3(0.0,0.0,1.0)
			if not bool(records_clerk.call("interact_with_player",player)):
				push_error("FAIL: M04A save test must start the clerk escort before saving.")
				failures += 1
			if not bool(save_system.call("save_to_path",m04a_save_path)):
				push_error("FAIL: M04A document and active clerk-escort state must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M04A_MISSING_VOTES","independent_record_copy_a_recovered",false)
				campaign.call("fail_active_mission","M04A save/restore mutation")
				if not bool(save_system.call("load_from_path",m04a_save_path)):
					push_error("FAIL: M04A campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M04A_MISSING_VOTES" or int(campaign.get("current_objective_index")) != 1 or not bool(campaign.call("get_mission_choice","M04A_MISSING_VOTES","independent_record_copy_a_recovered",false)) or not bool(campaign.call("get_mission_choice","M04A_MISSING_VOTES","independent_record_copy_b_recovered",false)) or not bool(campaign.call("get_mission_choice","M04A_MISSING_VOTES","clerk_protection_started",false)):
					push_error("FAIL: M04A restore must retain both record copies and the active clerk-protection objective.")
					failures += 1
			if not paper_site.visible or not paper_site.is_in_group("world_stream_anchors") or not bool(records_clerk.call("is_following")):
				push_error("FAIL: Loading M04A must reactivate the civic archive and restore the clerk escort.")
				failures += 1
			if is_instance_valid(safe_route) and is_instance_valid(amara_desk):
				records_clerk.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
				player.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
				if not bool(safe_route.call("interact_with_player",player)):
					push_error("FAIL: Restored M04A clerk must reach the secure civic safe route.")
					failures += 1
				player.global_position = amara_desk.global_position + Vector3(0.0,0.0,1.0)
				if not bool(amara_desk.call("interact_with_player",player)):
					push_error("FAIL: Restored M04A verified record copies must be delivered to Amara.")
					failures += 1
			if str(campaign.get("progression_state")) != "idle" or not bool(campaign.call("get_mission_choice","M04A_MISSING_VOTES","constitutional_evidence",false)) or not bool(campaign.call("get_mission_choice","M04A_MISSING_VOTES","verified_copies_delivered",false)):
				push_error("FAIL: M04A completion after restore must preserve constitutional evidence and Amara delivery.")

	var m04b_save_path := "user://kylan_m04b_campaign_save.json"
	if not bool(campaign.call("start_mission","M04B_DEAD_CURRENT")):
		push_error("FAIL: Save test must unlock Dead Current after Paper Republic.")
		failures += 1
	else:
		campaign.call("set_return_location",Vector3(540.0,1100.0,-280.0),0.12)
		var kivo_site := world.get_node_or_null("KivoFerryPort") as Node3D
		var shipping_record := kivo_site.get_node_or_null("ShippingRecordTerminal") as Node3D if kivo_site != null else null
		var equipment_log := kivo_site.get_node_or_null("DamagedEquipmentLog") as Node3D if kivo_site != null else null
		var nuru_contact := kivo_site.get_node_or_null("NuruContact") as Node3D if kivo_site != null else null
		var ferry_service := kivo_site.get_node_or_null("FerryServiceControl") as Node3D if kivo_site != null else null
		var ferry := kivo_site.get_node_or_null("FerryVessel") as Node3D if kivo_site != null else null
		if shipping_record == null or equipment_log == null or nuru_contact == null or ferry_service == null or ferry == null:
			push_error("FAIL: M04B save test must load shipping record, equipment log, Nuru, ferry service and vessel.")
			failures += 1
		else:
			player.global_position = shipping_record.global_position + Vector3(0.0,0.0,1.0)
			if not bool(shipping_record.call("interact_with_player",player)):
				push_error("FAIL: M04B save test must trace shipping manifest before recovering equipment log.")
				failures += 1
			player.global_position = nuru_contact.global_position + Vector3(0.0,0.0,1.0)
			if not bool(nuru_contact.call("interact_with_player",player)):
				push_error("FAIL: M04B save test must preserve the optional fishing-cooperative contact.")
				failures += 1
			player.global_position = equipment_log.global_position + Vector3(0.0,0.0,1.0)
			if not bool(equipment_log.call("interact_with_player",player)):
				push_error("FAIL: M04B save test must recover the damaged equipment log.")
				failures += 1
			if not bool(save_system.call("save_to_path",m04b_save_path)):
				push_error("FAIL: M04B shipping/equipment evidence must save through the top-level save system.")
				failures += 1
			else:
				campaign.call("record_mission_choice","M04B_DEAD_CURRENT","shipping_record_traced",false)
				campaign.call("record_mission_choice","M04B_DEAD_CURRENT","damaged_equipment_log_recovered",false)
				campaign.call("fail_active_mission","M04B save/restore mutation")
				if not bool(save_system.call("load_from_path",m04b_save_path)):
					push_error("FAIL: M04B campaign save must restore through the top-level save system.")
					failures += 1
				if str(campaign.get("active_mission_id")) != "M04B_DEAD_CURRENT" or int(campaign.get("current_objective_index")) != 2 or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","shipping_record_traced",false)) or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","contractor_radio_channel_identified",false)) or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","damaged_equipment_log_recovered",false)) or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","nuru_contacted",false)):
					push_error("FAIL: M04B restore must retain shipping/equipment records, contractor channel and Nuru contact.")
					failures += 1
			if not kivo_site.visible or not kivo_site.is_in_group("world_stream_anchors"):
				push_error("FAIL: Loading M04B must reactivate Lake Kivo and its shoreline stream anchor.")
				failures += 1
			ferry.set("crossing_duration",0.15)
			player.global_position = ferry_service.global_position + Vector3(0.0,0.0,1.0)
			if not bool(ferry_service.call("interact_with_player",player)):
				push_error("FAIL: Restored M04B must allow Jabari to board the operating ferry.")
				failures += 1
			else:
				await ferry.crossing_completed
			if str(campaign.get("progression_state")) != "idle" or not campaign.call("get_completed_mission_ids").has("M04B_DEAD_CURRENT") or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","civilian_ferry_restored",false)) or not bool(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","ferry_crossing_completed",false)) or int(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","civilian_trust_delta",0)) != 2 or int(campaign.call("get_mission_choice","M04B_DEAD_CURRENT","evidence_strength_delta",0)) != 2:
				push_error("FAIL: Restored M04B ferry crossing must complete the mission and preserve civilian/evidence trust outcomes.")
				failures += 1
			if not player.global_position.is_equal_approx(Vector3(540.0,1100.0,-280.0)) or kivo_site.visible or kivo_site.is_in_group("world_stream_anchors"):
				push_error("FAIL: Restored M04B completion must return the player to Kalo and release the Lake Kivo site.")
				failures += 1

	for cleanup_path in [save_path, save_path + ".tmp", save_path + ".bak", driver_save_path, driver_save_path + ".tmp", driver_save_path + ".bak", bad_path, legacy_path, legacy_v2_path, legacy_v3_path, bad_environment_path, bad_environment_path + ".tmp", bad_environment_path + ".bak", m02_save_path, m02_save_path + ".tmp", m02_save_path + ".bak", m02a_save_path, m02a_save_path + ".tmp", m02a_save_path + ".bak", m02b_save_path, m02b_save_path + ".tmp", m02b_save_path + ".bak", m03_save_path, m03_save_path + ".tmp", m03_save_path + ".bak", m03a_save_path, m03a_save_path + ".tmp", m03a_save_path + ".bak", m03b_save_path, m03b_save_path + ".tmp", m03b_save_path + ".bak", m04_save_path, m04_save_path + ".tmp", m04_save_path + ".bak", m04a_save_path, m04a_save_path + ".tmp", m04a_save_path + ".bak", m04b_save_path, m04b_save_path + ".tmp", m04b_save_path + ".bak"]:
		if FileAccess.file_exists(cleanup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(cleanup_path))
	save_system.queue_free()
	world.queue_free()
	if failures == 0:
		print("SAVE_SYSTEM_TESTS=PASS (player, weapon, enemy, mission, vehicle, day/night, weather, campaign M01/M01B/M01C/M02/M02A/M02B/M03/M03A/M03B/M04/M04A/M04B branch state, v1/v2/v3 migration and corrupt/missing-file handling)")
	quit(1 if failures > 0 else 0)

