extends SceneTree

func _initialize() -> void:
	call_deferred("_capture_atoll")

func _capture_atoll() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("ATOLL_CAPTURE_FAILED: main scene missing")
		quit(1)
		return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8):
		await process_frame
	var player := world.get_node("Player") as CharacterBody3D
	var terminal := world.get_node("KaloCampaignDeploymentTerminal")
	if not bool(terminal.call("interact_with_player", player)):
		push_error("ATOLL_CAPTURE_FAILED: M01 deployment could not be started")
		world.queue_free(); quit(1); return
	for _frame in range(4):
		await process_frame
	var atoll := world.get_node("KylanAtollSite") as Node3D
	if not atoll.visible:
		push_error("ATOLL_CAPTURE_FAILED: atoll did not become visible after deployment")
		world.queue_free(); quit(1); return
	var camera := player.get_node("Head/Camera3D") as Camera3D
	camera.current = true
	camera.fov = 58.0
	camera.global_position = atoll.global_position + Vector3(420.0, 340.0, -420.0)
	camera.look_at(atoll.global_position + Vector3(0.0, 2.0, 0.0), Vector3.UP)
	for _frame in range(45):
		await process_frame
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.is_empty():
		push_error("ATOLL_CAPTURE_FAILED: OpenGL viewport returned no image")
		world.queue_free(); quit(1); return
	var screenshot_path := "C:/KYLAN/qa-m01-atoll-open-water.png"
	var screenshot_error := screenshot.save_png(screenshot_path)
	if screenshot_error != OK:
		push_error("ATOLL_CAPTURE_FAILED: could not save rendered viewport image: " + str(screenshot_error))
		world.queue_free(); quit(1); return
	var frame_ms: Array[float] = []
	for _sample in range(120):
		var begin := Time.get_ticks_usec()
		await process_frame
		frame_ms.append(float(Time.get_ticks_usec() - begin) / 1000.0)
	frame_ms.sort()
	var average: float = 0.0
	for value in frame_ms:
		average += value
	average /= float(frame_ms.size())
	var p95: float = frame_ms[roundi(float(frame_ms.size() - 1) * 0.95)]
	var worst: float = frame_ms.back()
	var chunks: Dictionary = world.get("_terrain_chunks")
	print("M01_ATOLL_RENDER_JSON=" + JSON.stringify({
		"renderer": "OpenGL Compatibility / Intel UHD 620",
		"resolution": [screenshot.get_width(), screenshot.get_height()],
		"atoll_visible": atoll.visible,
		"atoll_outer_radius_m": atoll.call("get_island_radius"),
		"atoll_lagoon_radius_m": atoll.call("get_lagoon_radius"),
		"active_terrain_chunks": chunks.size(),
		"average_frame_ms": average,
		"p95_frame_ms": p95,
		"worst_frame_ms": worst,
		"average_observed_fps": 1000.0 / average,
		"screenshot": screenshot_path,
		"save_error": screenshot_error
	}))
	world.queue_free()
	await process_frame
	quit(0)

