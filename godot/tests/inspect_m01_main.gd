extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for i in range(8): await process_frame
	var chunks: Dictionary = world.get("_terrain_chunks")
	print("CHUNK_COUNT=",chunks.size()," KEYS=",chunks.keys())
	for anchor in get_nodes_in_group("world_stream_anchors"):
		if anchor is Node3D:
			print("ANCHOR=",anchor.get_path()," POS=",(anchor as Node3D).global_position," CHUNK=",world.call("_world_to_chunk_coords",(anchor as Node3D).global_position))
	print("ATOLL_VISIBLE=",(world.get_node_or_null("KylanAtollSite") as Node3D).visible if world.get_node_or_null("KylanAtollSite") != null else false," ATOLL_GROUP=",world.get_node_or_null("KylanAtollSite").is_in_group("world_stream_anchors") if world.get_node_or_null("KylanAtollSite") != null else false)
	world.queue_free(); await process_frame; quit(0)
