extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var geography: Dictionary = _load_json("res://data/geography.json")
	var elevation: Array = _load_json("res://data/elevation.json")
	var regions: Dictionary = _load_json("res://data/region_polygons.json")
	var script := load("res://scripts/kalo_city_builder.gd")
	if geography.is_empty() or elevation.is_empty() or regions.is_empty() or script == null:
		push_error("FAIL: City source data or city builder is unavailable.")
		quit(1)
		return
	var builder := script.new() as Node3D
	root.add_child(builder)
	builder.call("configure", geography, elevation, geography.get("landcover_raster", []), regions["kalo_city"]["vertices_km"])
	if not builder.has_method("update_streaming"):
		push_error("FAIL: Kalo city builder must expose player-centred city streaming.")
		builder.queue_free()
		quit(1)
		return
	builder.call("build_city")
	builder.call("update_streaming", Vector3(3125.0, 0.0, -125.0), 1)
	var active: Dictionary = builder.get("_active_city_chunks")
	var source: Dictionary = builder.get("_city_chunk_data")
	if source.size() == 0 or active.size() > 9:
		push_error("FAIL: City geometry must be partitioned into chunks and active chunk count bounded by radius.")
		builder.queue_free()
		quit(1)
		return
	var building_total := 0
	var road_total := 0
	for key in active:
		var chunk: Node = active[key]
		var buildings := chunk.get_node_or_null("Buildings") as MeshInstance3D
		var roads := chunk.get_node_or_null("Roads") as MeshInstance3D
		var body := chunk.get_node_or_null("Collision") as StaticBody3D
		if body == null:
			push_error("FAIL: Active city chunk is missing its local collision body.")
			builder.queue_free()
			quit(1)
			return
		if buildings != null:
			building_total += buildings.mesh.surface_get_array_len(0) / 36
		if roads != null:
			road_total += roads.mesh.surface_get_array_len(0) / 36
	var initial_keys := active.keys()
	builder.call("update_streaming", Vector3(8125.0, 0.0, -125.0), 1)
	active = builder.get("_active_city_chunks")
	var evicted_chunk := false
	for old_key in initial_keys:
		if not active.has(old_key):
			evicted_chunk = true
	if active.size() > 9 or not evicted_chunk:
		push_error("FAIL: City chunk streaming must evict previously active distant chunks after player movement.")
		builder.queue_free()
		quit(1)
		return
	if int(builder.get("building_count")) < building_total or int(builder.get("road_segment_count")) < road_total:
		push_error("FAIL: Global city content counts must remain stable while chunks stream.")
		builder.queue_free()
		quit(1)
		return
	builder.queue_free()
	print("CITY_STREAMING_TESTS=PASS (partitioned city geometry, bounded active chunks, local collisions, boundary eviction)")
	quit(0)

func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())

