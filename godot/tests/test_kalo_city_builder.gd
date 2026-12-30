extends SceneTree

func _initialize() -> void:
    var geography: Dictionary = _load_json("res://data/geography.json")
    var elevation: Array = _load_json("res://data/elevation.json")
    var regions: Dictionary = _load_json("res://data/region_polygons.json")
    if geography.is_empty() or elevation.is_empty() or regions.is_empty():
        push_error("FAIL: Required city source data could not be loaded.")
        quit(1)
        return

    var city_region: Dictionary = regions.get("kalo_city", {})
    var polygon: Array = city_region.get("vertices_km", [])
    if polygon.size() < 3:
        push_error("FAIL: Kalo City boundary polygon is missing.")
        quit(1)
        return

    var builder_script := load("res://scripts/kalo_city_builder.gd")
    if builder_script == null:
        push_error("FAIL: KaloCityBuilder script is missing.")
        quit(1)
        return

    var builder: Node3D = builder_script.new()
    root.add_child(builder)
    if not builder.has_method("configure") or not builder.has_method("build_city"):
        push_error("FAIL: KaloCityBuilder public API is incomplete.")
        builder.queue_free()
        quit(1)
        return

    builder.call("configure", geography, elevation, geography.get("landcover_raster", []), polygon)
    builder.call("build_city")

    var sampled_city_height := float(builder.call("_height_at_map", 18.125, 15.125))
    if sampled_city_height < 1000.0 or sampled_city_height > 1200.0:
        push_error("FAIL: City elevation sampling must use kilometre-to-grid conversion correctly.")
        builder.queue_free()
        quit(1)
        return

    var urban_cells := int(builder.get("urban_cell_count"))
    var fringe_cells := int(builder.get("urban_fringe_cell_count"))
    var building_count := int(builder.get("building_count"))
    var road_count := int(builder.get("road_segment_count"))
    var landmark_count := int(builder.get("landmark_count"))

    if urban_cells != 384 or fringe_cells != 1098:
        push_error("FAIL: City builder did not consume the complete Kalo City landcover footprint.")
        builder.queue_free()
        quit(1)
        return
    if building_count < 2000:
        push_error("FAIL: City blockout has too few buildings.")
        builder.queue_free()
        quit(1)
        return
    if road_count < 1000:
        push_error("FAIL: City blockout has too few road segments.")
        builder.queue_free()
        quit(1)
        return
    if landmark_count != 7:
        push_error("FAIL: City blockout must contain seven named landmarks.")
        builder.queue_free()
        quit(1)
        return

    builder.call("update_streaming", Vector3(5000.0, 0.0, 0.0), 4)
    var active_chunks: Dictionary = builder.get("_active_city_chunks")
    if active_chunks.is_empty():
        push_error("FAIL: City geometry must be emitted as streamed chunks near the capital.")
        builder.queue_free()
        quit(1)
        return
    var visible_building_vertices := 0
    var visible_road_vertices := 0
    var collision_face_count := 0
    for chunk_key in active_chunks:
        var city_chunk: Node = active_chunks[chunk_key]
        var building_node := city_chunk.get_node_or_null("Buildings") as MeshInstance3D
        var road_node := city_chunk.get_node_or_null("Roads") as MeshInstance3D
        var body := city_chunk.get_node_or_null("Collision") as StaticBody3D
        if body == null:
            push_error("FAIL: Every active city chunk must have its own collision body.")
            builder.queue_free()
            quit(1)
            return
        if building_node != null and building_node.mesh != null:
            if building_node.mesh.get_surface_count() != 1:
                push_error("FAIL: Each city chunk must use a single combined building surface.")
                builder.queue_free()
                quit(1)
                return
            visible_building_vertices += building_node.mesh.surface_get_array_len(0)
        if road_node != null and road_node.mesh != null:
            if road_node.mesh.get_surface_count() != 1:
                push_error("FAIL: Each city chunk must use a single combined road surface.")
                builder.queue_free()
                quit(1)
                return
            visible_road_vertices += road_node.mesh.surface_get_array_len(0)
        var collision_shape := body.get_node_or_null("BuildingCollision") as CollisionShape3D
        if collision_shape != null and collision_shape.shape is ConcavePolygonShape3D:
            collision_face_count += (collision_shape.shape as ConcavePolygonShape3D).get_faces().size()
    if visible_building_vertices != building_count * 36:
        push_error("FAIL: Streamed city building meshes must preserve all generated buildings when fully loaded.")
        builder.queue_free()
        quit(1)
        return
    if visible_road_vertices != road_count * 36:
        push_error("FAIL: Streamed city road meshes must preserve all generated roads when fully loaded.")
        builder.queue_free()
        quit(1)
        return
    if collision_face_count != building_count * 36:
        push_error("FAIL: Per-chunk building collision must preserve all generated collision faces.")
        builder.queue_free()
        quit(1)
        return

    print("KALO_CITY_BUILDER_TESTS=PASS (streamed render and collision chunks, ", urban_cells, " urban cells, ", fringe_cells, " fringe cells, ", building_count, " buildings, ", road_count, " road segments, ", landmark_count, " landmarks)")
    builder.queue_free()
    quit(0)


func _load_json(path: String) -> Variant:
    if not FileAccess.file_exists(path):
        return null
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return null
    var parser := JSON.new()
    if parser.parse(file.get_as_text()) != OK:
        return null
    return parser.data
