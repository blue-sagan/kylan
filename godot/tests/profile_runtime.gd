extends SceneTree

const SAMPLE_FRAMES := 180
const WARMUP_FRAMES := 45
const CAPTURE_PATH := "C:/KYLAN/qa-main-world.png"

func _initialize() -> void:
	call_deferred("_run_profile")

func _run_profile() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("RUNTIME_PROFILE_FAIL: main scene missing")
		quit(1)
		return
	var world := packed.instantiate()
	root.add_child(world)
	for _i in range(WARMUP_FRAMES):
		await process_frame
	var capture := root.get_texture().get_image()
	if capture == null or capture.is_empty():
		push_error("RUNTIME_PROFILE_FAIL: renderer did not provide a viewport image")
		world.queue_free()
		quit(1)
		return
	var capture_error := capture.save_png(CAPTURE_PATH)
	if capture_error != OK:
		push_error("RUNTIME_PROFILE_FAIL: screenshot save failed: " + str(capture_error))
		world.queue_free()
		quit(1)
		return
	var grass_chunks: Dictionary = world.get("_grass_chunks")
	var grass_instance_total := 0
	var grass_chunk_counts: Array[int] = []
	for grass_key in grass_chunks:
		var grass_node := grass_chunks[grass_key] as MultiMeshInstance3D
		var count := grass_node.multimesh.instance_count if grass_node.multimesh != null else 0
		grass_instance_total += count
		grass_chunk_counts.append(count)
	grass_chunk_counts.sort()
	print("VEGETATION_COUNTS_JSON=" + JSON.stringify({"grass_chunk_count": grass_chunks.size(), "grass_instance_count": grass_instance_total, "grass_per_chunk": grass_chunk_counts, "forest_chunk_count": (world.get("_forest_chunks") as Dictionary).size()}))
	var frame_times: Array[float] = []
	var process_times: Array[float] = []
	var minimum_fps := INF
	var maximum_fps := 0.0
	for _i in range(SAMPLE_FRAMES):
		var frame_start_usec := Time.get_ticks_usec()
		await process_frame
		var frame_delta: float = float(Time.get_ticks_usec() - frame_start_usec) / 1000000.0
		var safe_delta: float = maxf(frame_delta, 0.000001)
		var fps := 1.0 / safe_delta
		frame_times.append(safe_delta * 1000.0)
		process_times.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
		minimum_fps = minf(minimum_fps, fps)
		maximum_fps = maxf(maximum_fps, fps)
	frame_times.sort()
	process_times.sort()
	var total := 0.0
	for ms in frame_times:
		total += ms
	var average_ms := total / float(frame_times.size())
	var p95_index := clampi(roundi(float(frame_times.size() - 1) * 0.95), 0, frame_times.size() - 1)
	var p95_ms := frame_times[p95_index]
	var process_total := 0.0
	for ms in process_times:
		process_total += ms
	var process_avg := process_total / float(process_times.size())
	var static_memory_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var video_memory_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	print("RUNTIME_PROFILE_JSON=" + JSON.stringify({
		"renderer": "Godot Compatibility / actual non-headless process",
		"resolution": [root.size.x, root.size.y],
		"warmup_frames": WARMUP_FRAMES,
		"sample_frames": SAMPLE_FRAMES,
		"average_frame_ms": average_ms,
		"p95_frame_ms": p95_ms,
		"min_observed_fps": minimum_fps,
		"max_observed_fps": maximum_fps,
		"average_script_process_ms": process_avg,
		"static_memory_mb": static_memory_mb,
		"video_memory_mb": video_memory_mb,
		"object_count": Performance.get_monitor(Performance.OBJECT_COUNT),
		"render_objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"render_primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"capture_path": CAPTURE_PATH
	}))
	world.queue_free()
	await process_frame
	quit(0)

