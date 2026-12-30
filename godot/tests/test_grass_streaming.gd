extends SceneTree

func _initialize() -> void:
	var script := load("res://scripts/kivala_world_builder.gd")
	var builder: Node = script.new()
	if not builder.has_method("_create_grass_chunk") or not builder.has_method("_make_grass_mesh"):
		push_error("FAIL: World builder must provide a reusable grass mesh and chunk generator.")
		quit(1)
		return
	if not builder.call("load_world_data"):
		push_error("FAIL: Grass streaming requires valid Kivala biome/elevation data.")
		quit(1)
		return
	root.add_child(builder)
	builder.call("_build_grass_chunks")
	var grass_mesh := builder.call("_make_grass_mesh") as ArrayMesh
	if grass_mesh == null or grass_mesh.get_surface_count() != 1:
		push_error("FAIL: Procedural grass must use a reusable single-surface tuft mesh.")
		builder.queue_free()
		quit(1)
		return
	var chunk := builder.call("_create_grass_chunk", 5, 6) as MultiMeshInstance3D
	if chunk == null or chunk.multimesh == null or chunk.multimesh.instance_count <= 0:
		push_error("FAIL: Grass chunk must instantiate biome-aware vegetation around Kalo.")
		builder.queue_free()
		quit(1)
		return
	if chunk.multimesh.instance_count > 2400:
		push_error("FAIL: Grass chunk instance budget must stay below 2,400 tufts.")
		builder.free()
		quit(1)
		return
	var expected_origin := Vector3(1250.0, 0.0, 1250.0)
	if not chunk.position.is_equal_approx(expected_origin):
		push_error("FAIL: Grass chunk visibility origin must be centred on its streamed terrain cell. Expected=" + str(expected_origin) + " Actual=" + str(chunk.position))
		chunk.free()
		builder.free()
		quit(1)
		return
	var first_local_transform := chunk.multimesh.get_instance_transform(0)
	var first_world_position := chunk.position + first_local_transform.origin
	if first_world_position.x < 0.0 or first_world_position.x > 2500.0 or first_world_position.z < 0.0 or first_world_position.z > 2500.0:
		push_error("FAIL: Grass transforms must be local to their chunk while preserving world positions.")
		chunk.free()
		builder.free()
		quit(1)
		return
		builder.queue_free()
		quit(1)
		return
	var duplicate := builder.call("_create_grass_chunk", 5, 6) as MultiMeshInstance3D
	if duplicate == null or duplicate.multimesh.instance_count != chunk.multimesh.instance_count:
		push_error("FAIL: Grass placement must be deterministic for revisited chunks.")
		builder.queue_free()
		quit(1)
		return
	chunk.free()
	duplicate.free()
	builder.free()
	print("GRASS_CHUNK_TESTS=PASS (procedural tuft mesh, biome scatter, deterministic placement, per-chunk instance budget)")
	quit(0)
