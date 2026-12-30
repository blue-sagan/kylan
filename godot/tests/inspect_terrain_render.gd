extends SceneTree

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var world := packed.instantiate()
	root.add_child(world)
	for _i in range(3):
		await process_frame
	var player := world.get_node("Player") as Node3D
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var chunks: Dictionary = world.get("_terrain_chunks")
	print("PLAYER_POS=", player.global_position, " CAMERA_POS=", camera.global_position, " CAMERA_ROT=", camera.global_rotation_degrees, " CURRENT=", camera.current)
	print("TERRAIN_CHUNKS=", chunks.size(), " KEYS=", chunks.keys())
	for key in chunks:
		var chunk: Node = chunks[key]
		var mesh_instance := chunk.get_node("Surface") as MeshInstance3D
		var mesh := mesh_instance.mesh
		var arrays: Array = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		print("CHUNK=",key," AABB=",mesh.get_aabb()," VERTICES=",verts.size()," NORMALS=",normals.size()," COLORS=",colors.size()," FIRST=",verts[0]," C0=",colors[0] if colors.size()>0 else Color.BLACK," N0=",normals[0] if normals.size()>0 else Vector3.ZERO)
		break
	var from := camera.global_position
	var target := from + Vector3.DOWN * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, target)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
	print("RAY_HIT=",hit)
	world.queue_free()
	quit(0)

