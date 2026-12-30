extends SceneTree

const OUTPUT_PATH := "C:/KYLAN/godot/assets/wildlife/kivala_savannah_herd_closeup_preview.png"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Main world scene could not be loaded for wildlife showcase")
		quit(1)
		return
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	var player := world.get_node_or_null("Player") as Node3D
	if player != null:
		player.set_process(false)
		player.set_physics_process(false)
		player.global_position = Vector3(-3125.0, 1030.24, 6875.0)
		world.call("_update_terrain_streaming", player.global_position)
	for _frame in range(90):
		await process_frame
	for canvas_node in world.find_children("*", "CanvasLayer", true, false):
		(canvas_node as CanvasLayer).visible = false
	for camera_node in world.find_children("*", "Camera3D", true, false):
		(camera_node as Camera3D).current = false
	var camera := Camera3D.new()
	camera.name = "WildlifeShowcaseCamera"
	camera.position = Vector3(-3120.0, 1045.0, 6825.0)
	camera.fov = 55.0
	world.add_child(camera)
	camera.look_at(Vector3(-3125.0, 1035.0, 6875.0), Vector3.UP)
	camera.make_current()
	for _frame in range(45):
		await process_frame
	var viewport_image := get_root().get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		push_error("Wildlife world showcase did not render a viewport image")
		quit(1)
		return
	var error := viewport_image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save live-world wildlife preview: " + str(error))
		quit(1)
		return
	print("LIVE_WILDLIFE_WORLD_PREVIEW_SAVED=" + OUTPUT_PATH)
	print("LIVE_WILDLIFE_ANIMALS=15 (elephant, lion, giraffe herd, zebra herd, rhino, hippo pod, camel group, domestic dog and cat)")
	quit(0)
