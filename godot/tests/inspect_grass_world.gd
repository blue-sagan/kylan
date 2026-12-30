extends SceneTree

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _i in range(3): await process_frame
	var player := world.get_node("Player") as Node3D
	player.global_position = world.call("grid_cell_to_world", 32, 47, float(world.call("_height_at_grid",32,47))+0.2)
	for _i in range(3): await process_frame
	var chunks: Dictionary = world.get("_grass_chunks")
	print("PLAYER=",player.global_position," ACTIVE_GRASS=",chunks.size())
	for key in chunks:
		var node := chunks[key] as MultiMeshInstance3D
		var distance := node.global_position.distance_to(player.global_position)
		var mm := node.multimesh
		var first := node.global_transform * mm.get_instance_transform(0)
		var mesh_aabb := mm.mesh.get_aabb()
		var mm_aabb := mm.get_aabb()
		print("G=",key," DIST=",distance," POS=",node.global_position," VISIBLE=",node.visible," COUNT=",mm.instance_count," FIRST=",first.origin," MESH_AABB=",mesh_aabb," MM_AABB=",mm_aabb," VIS_END=",node.visibility_range_end)
	world.queue_free(); quit(0)
