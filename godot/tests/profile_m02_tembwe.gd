extends SceneTree

func _initialize() -> void:
	call_deferred("_capture_tembwe")

func _capture_tembwe() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("TEMBWE_CAPTURE_FAILED: main scene missing")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node("Player") as CharacterBody3D
	var progression := world.get_node("CampaignProgression") as Node
	var terminal := world.get_node("KaloCampaignDeploymentTerminal") as Node3D
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var registry: RefCounted = registry_script.new()
	for mission_id in ["M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT"]:
		if not bool(progression.call("start_mission", mission_id)):
			push_error("TEMBWE_CAPTURE_FAILED: could not unlock M02 after " + mission_id)
			world.queue_free(); quit(1); return
		var mission: Dictionary = registry.call("get_mission", mission_id)
		var objectives: Array = mission.get("objectives", [])
		for index in range(objectives.size()): progression.call("advance_objective", mission_id, index)
		progression.call("complete_active_mission", "default")
	if not bool(terminal.call("interact_with_player", player)):
		push_error("TEMBWE_CAPTURE_FAILED: M02 terminal deployment failed")
		world.queue_free(); quit(1); return
	var site := world.get_node("TembweCampaignSite") as Node3D
	if not site.visible:
		push_error("TEMBWE_CAPTURE_FAILED: Tembwe site did not activate")
		world.queue_free(); quit(1); return
	var day_night := world.get_node_or_null("DayNightCycle")
	if day_night != null:
		day_night.call("set_time_of_day", 11.0)
	var first_person_camera := player.get_node("Head/Camera3D") as Camera3D
	first_person_camera.clear_current()
	var camera := Camera3D.new()
	camera.name = "TembweQaCamera"
	world.add_child(camera)
	camera.current = true
	camera.make_current()
	camera.fov = 55.0
	camera.near = 0.2
	camera.far = 1800.0
	var nalia := site.get_node("TembweVillage/NaliaHome") as Node3D
	camera.global_position = nalia.global_position + Vector3(16.0,12.0,20.0)
	camera.look_at(nalia.global_position + Vector3(0.0,1.5,0.0),Vector3.UP)
	print("M02_CAMERA_SITE_POSITION=",nalia.global_position," camera=",camera.global_position)
	for path in ["TembweVillage/NaliaHome","TembweVillage/CommunitySchool","CommunityGrainStore","ForestEdgeFireFront/FireFrontWest","VillageRecordsShelter"]:
		var item := site.get_node_or_null(path) as Node3D
		if item != null: print("M02_ASSET=",path," pos=",item.global_position," visible=",item.is_visible_in_tree())
	for _frame in range(60): await process_frame
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.is_empty():
		push_error("TEMBWE_CAPTURE_FAILED: OpenGL viewport returned no image")
		world.queue_free(); quit(1); return
	var screenshot_path := "C:/KYLAN/qa-m02-tembwe-village.png"
	var screenshot_error := screenshot.save_png(screenshot_path)
	if screenshot_error != OK:
		push_error("TEMBWE_CAPTURE_FAILED: could not save viewport: " + str(screenshot_error))
		world.queue_free(); quit(1); return
	var frame_ms: Array[float] = []
	for _sample in range(120):
		var begin := Time.get_ticks_usec()
		await process_frame
		frame_ms.append(float(Time.get_ticks_usec()-begin)/1000.0)
	frame_ms.sort()
	var average := 0.0
	for value in frame_ms: average += value
	average /= float(frame_ms.size())
	var p95 := frame_ms[roundi(float(frame_ms.size()-1)*0.95)]
	print("M02_TEMBWE_RENDER_JSON=" + JSON.stringify({"renderer":"OpenGL Compatibility / Intel UHD 620","resolution":[screenshot.get_width(),screenshot.get_height()],"site_visible":site.visible,"fire_fronts_active":int(site.call("is_fire_active",0))+int(site.call("is_fire_active",1)),"lookout_active":(site.get_node("RedDustLookout") as Node).is_physics_processing(),"active_terrain_chunks":(world.get("_terrain_chunks") as Dictionary).size(),"average_frame_ms":average,"p95_frame_ms":p95,"worst_frame_ms":frame_ms.back(),"average_observed_fps":1000.0/average,"screenshot":screenshot_path,"save_error":screenshot_error}))
	world.queue_free(); await process_frame; quit(0)










