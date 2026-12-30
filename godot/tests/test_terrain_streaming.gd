extends SceneTree

func _initialize() -> void:
	var builder_script := load("res://scripts/kivala_world_builder.gd")
	if builder_script == null:
		push_error("FAIL: Could not load KivalaWorldBuilder.")
		quit(1)
		return
	var builder: Node = builder_script.new()
	if not builder.has_method("_world_to_chunk_coords") or not builder.has_method("_required_chunk_keys"):
		push_error("FAIL: Terrain streaming coordinate helpers are missing.")
		builder.free()
		quit(1)
		return
	var center: Vector2i = builder.call("_world_to_chunk_coords", Vector3(3125.0, 0.0, -125.0))
	if center != Vector2i(7, 6):
		push_error("FAIL: Player spawn should map to terrain chunk (7, 6), got " + str(center))
		builder.free()
		quit(1)
		return
	var west_boundary: Vector2i = builder.call("_world_to_chunk_coords", Vector3(-15000.0, 0.0, 15000.0))
	if west_boundary != Vector2i(0, 0):
		push_error("FAIL: Northwest world boundary maps to chunk (0, 0).")
		builder.free()
		quit(1)
		return
	var required: Array = builder.call("_required_chunk_keys", Vector3(3125.0, 0.0, -125.0), 1)
	if required.size() != 9 or not required.has("6:7") or not required.has("5:6"):
		push_error("FAIL: Radius-one streaming must request the surrounding 3x3 chunk neighborhood.")
		builder.free()
		quit(1)
		return
	var edge_required: Array = builder.call("_required_chunk_keys", Vector3(-15000.0, 0.0, 15000.0), 1)
	if edge_required.size() != 4:
		push_error("FAIL: World-edge streaming must clamp to four valid chunks, got " + str(edge_required.size()))
		builder.free()
		quit(1)
		return
	if not builder.call("load_world_data"):
		push_error("FAIL: World data must load before terrain chunk generation.")
		builder.free()
		quit(1)
		return
	builder.call("_build_terrain")
	builder.call("_build_forest_chunks")
	builder.call("_build_grass_chunks")
	builder.call("_update_terrain_streaming", Vector3(3125.0, 0.0, -125.0))
	var chunks: Dictionary = builder.get("_terrain_chunks")
	var forests: Dictionary = builder.get("_forest_chunks")
	var grass: Dictionary = builder.get("_grass_chunks")
	if chunks.size() != 9:
		push_error("FAIL: Initial streaming must instantiate exactly nine terrain chunks, got " + str(chunks.size()))
		builder.free()
		quit(1)
		return
	if forests.size() > 9 or grass.size() > 9:
		push_error("FAIL: Active forest and grass chunks must be bounded by the terrain streaming radius.")
		builder.free()
		quit(1)
		return
	for chunk_key in chunks:
		var chunk: Node = chunks[chunk_key]
		var surface := chunk.get_node_or_null("Surface") as MeshInstance3D
		var collision_root := chunk.get_node_or_null("Collision")
		var collision := collision_root.get_child(0) as CollisionShape3D if collision_root != null and collision_root.get_child_count() > 0 else null
		if surface == null or surface.mesh == null or collision == null or collision.shape == null:
			push_error("FAIL: Streamed chunk must contain render geometry and collision: " + str(chunk_key))
			builder.free()
			quit(1)
			return
		var mesh_arrays: Array = surface.mesh.surface_get_arrays(0)
		var normals_value: Variant = mesh_arrays[Mesh.ARRAY_NORMAL]
		var vertices: PackedVector3Array = mesh_arrays[Mesh.ARRAY_VERTEX]
		if typeof(normals_value) != TYPE_PACKED_VECTOR3_ARRAY or normals_value.size() != vertices.size() or normals_value.is_empty():
			push_error("FAIL: Terrain chunk vertex normals must be generated for lit PBR materials.")
			builder.free()
			quit(1)
			return
		var normals: PackedVector3Array = normals_value
		var mean_up := 0.0
		for normal in normals:
			mean_up += normal.y
		mean_up /= float(normals.size())
		if mean_up <= 0.0:
			push_error("FAIL: Terrain triangle winding must produce upward-facing surface normals. Mean Y=" + str(mean_up))
			builder.free()
			quit(1)
			return
			builder.free()
			quit(1)
			return
	builder.call("_update_terrain_streaming", Vector3(5625.0, 0.0, -125.0))
	chunks = builder.get("_terrain_chunks")
	forests = builder.get("_forest_chunks")
	grass = builder.get("_grass_chunks")
	if chunks.size() != 9 or not chunks.has("6:9") or chunks.has("6:6"):
		push_error("FAIL: Crossing a chunk boundary must load new terrain and evict distant chunks without duplicates.")
		builder.free()
		quit(1)
		return
	if forests.size() > 9 or grass.size() > 9:
		push_error("FAIL: Forest and grass streaming must evict distant vegetation when crossing a chunk boundary.")
		builder.free()
		quit(1)
		return
	builder.free()
	print("TERRAIN_STREAMING_LIFECYCLE_TESTS=PASS (9 active terrain chunks, mesh+collision, bounded forest+grass, boundary unload/load)")
	quit(0)

