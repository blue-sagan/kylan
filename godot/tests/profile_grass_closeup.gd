extends SceneTree
const CAPTURE_PATH := "C:/KYLAN/qa-grass-closeup.png"
func _initialize() -> void:
	call_deferred("_capture")
func _capture() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _i in range(3): await process_frame
	var player := world.get_node("Player") as Node3D
	var spawn_height := float(world.call("_height_at_grid",32,47))+0.2
	player.global_position = world.call("grid_cell_to_world",32,47,spawn_height)
	for _i in range(3): await process_frame
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var grass_chunks: Dictionary = world.get("_grass_chunks")
	var nearest_position := Vector3.ZERO
	var nearest_distance := INF
	var nearest_key := ""
	for key in grass_chunks:
		var node := grass_chunks[key] as MultiMeshInstance3D
		if node.multimesh == null: continue
		for i in range(node.multimesh.instance_count):
			var point := node.global_transform * node.multimesh.get_instance_transform(i)
			var distance := point.origin.distance_to(player.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_position = point.origin
				nearest_key = str(key)
	print("GRASS_CLOSEST=",nearest_key," POINT=",nearest_position," DIST=",nearest_distance)
	camera.global_position = nearest_position + Vector3(2.3,1.6,3.2)
	camera.look_at(nearest_position + Vector3(0.0,0.3,0.0),Vector3.UP)
	camera.fov = 62.0
	for _i in range(35): await process_frame
	var capture := root.get_texture().get_image()
	if capture == null or capture.is_empty():
		push_error("GRASS_CAPTURE_FAILED")
		world.queue_free(); quit(1); return
	var error := capture.save_png(CAPTURE_PATH)
	print("GRASS_CLOSEUP_CAPTURE=",CAPTURE_PATH," ERROR=",error," RES=",capture.get_size())
	world.queue_free(); await process_frame; quit(0)
