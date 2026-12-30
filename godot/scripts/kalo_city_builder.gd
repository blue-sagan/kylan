extends Node3D
class_name KaloCityBuilder

const WORLD_METRES := 30000.0
const CELL_METRES := 250.0
const CELL_KM := 0.25
const GRID_CELLS := 120
const CITY_VISIBILITY_METRES := 12000.0

var geography: Dictionary = {}
var elevation: Array = []
var landcover: Array = []
var city_polygon: Array = []

var urban_cell_count: int = 0
var urban_fringe_cell_count: int = 0
var building_count: int = 0
var road_segment_count: int = 0
var landmark_count: int = 0

var building_mesh_instance: MeshInstance3D
var road_mesh_instance: MeshInstance3D
var collision_shape: CollisionShape3D

var _rng := RandomNumberGenerator.new()
var _building_transforms: Array[Transform3D] = []
var _building_colors: Array[Color] = []
var _road_transforms: Array[Transform3D] = []
var _landmark_targets: Array[Vector2] = []
var _city_chunk_data: Dictionary = {}
var _active_city_chunks: Dictionary = {}


func configure(
    geography_data: Dictionary,
    elevation_data: Array,
    landcover_data: Array,
    polygon_vertices: Array
) -> void:
    geography = geography_data
    elevation = elevation_data
    landcover = landcover_data
    city_polygon = polygon_vertices
    var world_data: Dictionary = geography.get("world", {})
    _rng.seed = int(world_data.get("seed", 20261227))


func build_city() -> void:
    urban_cell_count = 0
    urban_fringe_cell_count = 0
    building_count = 0
    road_segment_count = 0
    landmark_count = 0
    _building_transforms.clear()
    _building_colors.clear()
    _road_transforms.clear()
    _landmark_targets.clear()

    if elevation.size() != GRID_CELLS + 1 or landcover.size() != GRID_CELLS or city_polygon.size() < 3:
        push_error("KaloCityBuilder: invalid elevation, landcover, or city boundary data.")
        return

    var landmark_specs := _get_landmark_specs()
    for spec in landmark_specs:
        _landmark_targets.append(spec["target"])

    _build_regular_buildings()
    _build_landmark_buildings(landmark_specs)
    _build_roads()
    _partition_city_geometry()

    building_count = _building_transforms.size()
    road_segment_count = _road_transforms.size()


func _world_to_city_chunk(world_position: Vector3) -> Vector2i:
    var chunk_col := clampi(floori((world_position.x + WORLD_METRES * 0.5) / (CELL_METRES * 10.0)), 0, 11)
    var chunk_row := clampi(floori((WORLD_METRES * 0.5 - world_position.z) / (CELL_METRES * 10.0)), 0, 11)
    return Vector2i(chunk_col, chunk_row)


func _city_chunk_key(chunk_row: int, chunk_col: int) -> String:
    return "%d:%d" % [chunk_row, chunk_col]


func _partition_city_geometry() -> void:
    _city_chunk_data.clear()
    for index in range(_building_transforms.size()):
        var key := _city_chunk_key(_world_to_city_chunk(_building_transforms[index].origin).y, _world_to_city_chunk(_building_transforms[index].origin).x)
        if not _city_chunk_data.has(key):
            _city_chunk_data[key] = {"buildings": [], "colors": [], "roads": []}
        var entry: Dictionary = _city_chunk_data[key]
        var buildings: Array = entry["buildings"]
        var colors: Array = entry["colors"]
        buildings.append(_building_transforms[index])
        colors.append(_building_colors[index])
        entry["buildings"] = buildings
        entry["colors"] = colors
        _city_chunk_data[key] = entry
    for transform in _road_transforms:
        var coordinate := _world_to_city_chunk(transform.origin)
        var key := _city_chunk_key(coordinate.y, coordinate.x)
        if not _city_chunk_data.has(key):
            _city_chunk_data[key] = {"buildings": [], "colors": [], "roads": []}
        var entry: Dictionary = _city_chunk_data[key]
        var roads: Array = entry["roads"]
        roads.append(transform)
        entry["roads"] = roads
        _city_chunk_data[key] = entry


func update_streaming(world_position: Vector3, radius: int = 1) -> void:
    var center := _world_to_city_chunk(world_position)
    var required: Dictionary = {}
    var safe_radius := clampi(radius, 0, 4)
    for row in range(maxi(0, center.y - safe_radius), mini(12, center.y + safe_radius + 1)):
        for col in range(maxi(0, center.x - safe_radius), mini(12, center.x + safe_radius + 1)):
            var key := _city_chunk_key(row, col)
            if _city_chunk_data.has(key):
                required[key] = true
    for key in _active_city_chunks.keys():
        if not required.has(key):
            var old_chunk: Node = _active_city_chunks[key]
            _active_city_chunks.erase(key)
            old_chunk.queue_free()
    for key in required.keys():
        if _active_city_chunks.has(key):
            continue
        var entry: Dictionary = _city_chunk_data[key]
        var chunk := _create_city_chunk(str(key), entry)
        if chunk != null:
            add_child(chunk)
            _active_city_chunks[key] = chunk


func _create_city_chunk(key: String, entry: Dictionary) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "KaloCityChunk_" + key.replace(":", "_")
    var buildings: Array = entry.get("buildings", [])
    var colors: Array = entry.get("colors", [])
    var roads: Array = entry.get("roads", [])
    if not buildings.is_empty():
        var building_material := StandardMaterial3D.new()
        building_material.albedo_color = Color.WHITE
        building_material.vertex_color_use_as_albedo = true
        building_material.roughness = 0.92
        var building_node := MeshInstance3D.new()
        building_node.name = "Buildings"
        building_node.mesh = _build_combined_box_mesh(buildings, colors, building_material)
        building_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        building_node.visibility_range_end = CITY_VISIBILITY_METRES
        building_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
        chunk.add_child(building_node)
        var collision_body := _create_chunk_collision(buildings)
        chunk.add_child(collision_body)
    else:
        chunk.add_child(StaticBody3D.new())
    if not roads.is_empty():
        var road_material := StandardMaterial3D.new()
        road_material.albedo_color = Color(0.075, 0.085, 0.095)
        road_material.roughness = 0.98
        var road_node := MeshInstance3D.new()
        road_node.name = "Roads"
        road_node.mesh = _build_combined_box_mesh(roads, [], road_material)
        road_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        road_node.visibility_range_end = CITY_VISIBILITY_METRES
        road_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
        chunk.add_child(road_node)
    return chunk


func _create_chunk_collision(buildings: Array) -> StaticBody3D:
    var cube_vertices: Array[Vector3] = [
        Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5),
        Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5),
        Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5),
        Vector3(0.5, 0.5, 0.5), Vector3(-0.5, 0.5, 0.5)
    ]
    var triangle_indices: Array[int] = [
        0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7,
        0, 1, 5, 0, 5, 4, 3, 7, 6, 3, 6, 2,
        0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5
    ]
    var faces := PackedVector3Array()
    faces.resize(buildings.size() * triangle_indices.size())
    var cursor := 0
    for transform in buildings:
        for index in triangle_indices:
            faces[cursor] = transform * cube_vertices[index]
            cursor += 1
    var body := StaticBody3D.new()
    body.name = "Collision"
    var shape := CollisionShape3D.new()
    shape.name = "BuildingCollision"
    if not faces.is_empty():
        var concave := ConcavePolygonShape3D.new()
        concave.set_faces(faces)
        shape.shape = concave
    body.add_child(shape)
    return body


func _get_landmark_specs() -> Array[Dictionary]:
    return [
        {
            "name": "KALO CIVIC TOWER",
            "target": Vector2(19.2, 15.1),
            "width": 70.0,
            "depth": 70.0,
            "height": 120.0,
            "color": Color(0.34, 0.47, 0.58)
        },
        {
            "name": "NATIONAL ASSEMBLY",
            "target": Vector2(18.0, 16.2),
            "width": 110.0,
            "depth": 85.0,
            "height": 32.0,
            "color": Color(0.68, 0.58, 0.43)
        },
        {
            "name": "KALO CENTRAL HOSPITAL",
            "target": Vector2(17.1, 16.0),
            "width": 100.0,
            "depth": 80.0,
            "height": 26.0,
            "color": Color(0.72, 0.75, 0.72)
        },
        {
            "name": "KIVALA UNIVERSITY",
            "target": Vector2(16.2, 17.1),
            "width": 120.0,
            "depth": 95.0,
            "height": 38.0,
            "color": Color(0.63, 0.54, 0.40)
        },
        {
            "name": "CENTRAL MARKET",
            "target": Vector2(20.2, 14.1),
            "width": 140.0,
            "depth": 100.0,
            "height": 10.0,
            "color": Color(0.66, 0.35, 0.20)
        },
        {
            "name": "KALO TRANSIT TERMINAL",
            "target": Vector2(21.1, 14.2),
            "width": 120.0,
            "depth": 80.0,
            "height": 18.0,
            "color": Color(0.38, 0.43, 0.47)
        },
        {
            "name": "EAST INDUSTRIAL PARK",
            "target": Vector2(22.8, 12.1),
            "width": 160.0,
            "depth": 120.0,
            "height": 15.0,
            "color": Color(0.42, 0.45, 0.45)
        }
    ]


func _build_regular_buildings() -> void:
    var urban_offsets: Array[Vector2] = [
        Vector2(0.27, 0.28),
        Vector2(0.73, 0.30),
        Vector2(0.50, 0.73)
    ]

    for row in range(GRID_CELLS):
        for col in range(GRID_CELLS):
            var cell_type := str(landcover[row][col])
            if cell_type != "urban" and cell_type != "urban_fringe":
                continue

            var center := Vector2((float(col) + 0.5) * CELL_KM, (float(row) + 0.5) * CELL_KM)
            if not _is_inside_city(center):
                continue

            if cell_type == "urban":
                urban_cell_count += 1
                if _is_near_landmark(center):
                    continue
                for offset in urban_offsets:
                    var jitter := Vector2(_rng.randf_range(-0.035, 0.035), _rng.randf_range(-0.035, 0.035))
                    var map_x := (float(col) + offset.x + jitter.x) * CELL_KM
                    var map_y := (float(row) + offset.y + jitter.y) * CELL_KM
                    if _is_inside_city(Vector2(map_x, map_y)):
                        _append_building(map_x, map_y, true)
            else:
                urban_fringe_cell_count += 1
                if _is_near_landmark(center):
                    continue
                var map_x := (float(col) + _rng.randf_range(0.25, 0.75)) * CELL_KM
                var map_y := (float(row) + _rng.randf_range(0.25, 0.75)) * CELL_KM
                if _is_inside_city(Vector2(map_x, map_y)):
                    _append_building(map_x, map_y, false)


func _append_building(map_x: float, map_y: float, is_urban: bool) -> void:
    var profile := _building_profile(map_x, map_y, is_urban)
    var width := _rng.randf_range(float(profile["min_width"]), float(profile["max_width"]))
    var depth := _rng.randf_range(float(profile["min_depth"]), float(profile["max_depth"]))
    var height := _rng.randf_range(float(profile["min_height"]), float(profile["max_height"]))
    var ground := _height_at_map(map_x, map_y)
    var position := _world_position(map_x, map_y, ground + height * 0.5)
    var rotation := _rng.randf_range(0.0, TAU)
    var basis := Basis(Vector3.UP, rotation).scaled(Vector3(width, height, depth))
    _building_transforms.append(Transform3D(basis, position))
    _building_colors.append(profile["color"])


func _building_profile(map_x: float, map_y: float, is_urban: bool) -> Dictionary:
    if not is_urban:
        return {
            "min_width": 16.0,
            "max_width": 34.0,
            "min_depth": 16.0,
            "max_depth": 34.0,
            "min_height": 4.0,
            "max_height": 13.0,
            "color": Color(0.67, 0.58, 0.43)
        }

    var cbd_distance := Vector2(map_x - 19.2, map_y - 15.0).length()
    if cbd_distance < 1.5:
        return {
            "min_width": 28.0,
            "max_width": 52.0,
            "min_depth": 28.0,
            "max_depth": 52.0,
            "min_height": 24.0,
            "max_height": 82.0,
            "color": Color(0.42, 0.53, 0.61)
        }
    if map_x > 21.5 and map_y < 13.5:
        return {
            "min_width": 55.0,
            "max_width": 100.0,
            "min_depth": 42.0,
            "max_depth": 85.0,
            "min_height": 8.0,
            "max_height": 20.0,
            "color": Color(0.46, 0.49, 0.48)
        }
    if map_x < 18.5 and map_y > 15.0:
        return {
            "min_width": 35.0,
            "max_width": 70.0,
            "min_depth": 32.0,
            "max_depth": 65.0,
            "min_height": 15.0,
            "max_height": 42.0,
            "color": Color(0.70, 0.60, 0.45)
        }
    if map_x > 19.5 and map_y < 14.5:
        return {
            "min_width": 24.0,
            "max_width": 48.0,
            "min_depth": 24.0,
            "max_depth": 48.0,
            "min_height": 6.0,
            "max_height": 18.0,
            "color": Color(0.67, 0.39, 0.25)
        }
    return {
        "min_width": 25.0,
        "max_width": 52.0,
        "min_depth": 25.0,
        "max_depth": 52.0,
        "min_height": 10.0,
        "max_height": 32.0,
        "color": Color(0.65, 0.60, 0.50)
    }


func _build_landmark_buildings(specs: Array[Dictionary]) -> void:
    for spec in specs:
        var target: Vector2 = spec["target"]
        var map_position := _nearest_urban_position(target)
        if map_position.x < 0.0:
            continue

        var width := float(spec["width"])
        var depth := float(spec["depth"])
        var height := float(spec["height"])
        var ground := _height_at_map(map_position.x, map_position.y)
        var position := _world_position(map_position.x, map_position.y, ground + height * 0.5)
        var basis := Basis(Vector3.UP, 0.0).scaled(Vector3(width, height, depth))
        _building_transforms.append(Transform3D(basis, position))
        _building_colors.append(spec["color"])

        var label := Label3D.new()
        label.text = str(spec["name"])
        label.font_size = 36
        label.pixel_size = 0.35
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.outline_size = 6
        label.position = _world_position(map_position.x, map_position.y, ground + height + 14.0)
        add_child(label)
        landmark_count += 1


func _build_roads() -> void:
    for row in range(GRID_CELLS):
        for col in range(GRID_CELLS):
            if not _cell_is_city(row, col):
                continue

            if col + 1 < GRID_CELLS and _cell_is_city(row, col + 1):
                var map_x := float(col + 1) * CELL_KM
                var map_y := (float(row) + 0.5) * CELL_KM
                _append_road(map_x, map_y, false, row, col)

            if row + 1 < GRID_CELLS and _cell_is_city(row + 1, col):
                var map_x := (float(col) + 0.5) * CELL_KM
                var map_y := float(row + 1) * CELL_KM
                _append_road(map_x, map_y, true, row, col)


func _append_road(map_x: float, map_y: float, horizontal: bool, row: int, col: int) -> void:
    var road_width := 18.0 if row % 4 == 0 or col % 4 == 0 else 10.0
    var ground := _height_at_map(map_x, map_y)
    var position := _world_position(map_x, map_y, ground + 0.18)
    var angle := 0.0 if horizontal else PI * 0.5
    var basis := Basis(Vector3.UP, angle).scaled(Vector3(CELL_METRES, 0.36, road_width))
    _road_transforms.append(Transform3D(basis, position))


func _create_building_mesh() -> void:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color.WHITE
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.92

    building_mesh_instance = MeshInstance3D.new()
    building_mesh_instance.name = "KaloCityBuildings"
    building_mesh_instance.mesh = _build_combined_box_mesh(_building_transforms, _building_colors, material)
    building_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    building_mesh_instance.visibility_range_end = CITY_VISIBILITY_METRES
    building_mesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
    add_child(building_mesh_instance)


func _create_road_mesh() -> void:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.075, 0.085, 0.095)
    material.roughness = 0.98

    var no_colors: Array[Color] = []
    road_mesh_instance = MeshInstance3D.new()
    road_mesh_instance.name = "KaloCityRoads"
    road_mesh_instance.mesh = _build_combined_box_mesh(_road_transforms, no_colors, material)
    road_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    road_mesh_instance.visibility_range_end = CITY_VISIBILITY_METRES
    road_mesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
    add_child(road_mesh_instance)


func _build_combined_box_mesh(
    transforms: Array,
    instance_colors: Array,
    material: Material
) -> ArrayMesh:
    var cube_vertices: Array[Vector3] = [
        Vector3(-0.5, -0.5, -0.5),
        Vector3(0.5, -0.5, -0.5),
        Vector3(0.5, 0.5, -0.5),
        Vector3(-0.5, 0.5, -0.5),
        Vector3(-0.5, -0.5, 0.5),
        Vector3(0.5, -0.5, 0.5),
        Vector3(0.5, 0.5, 0.5),
        Vector3(-0.5, 0.5, 0.5)
    ]
    var triangle_indices: Array[int] = [
        0, 2, 1, 0, 3, 2,
        4, 5, 6, 4, 6, 7,
        0, 1, 5, 0, 5, 4,
        3, 7, 6, 3, 6, 2,
        0, 4, 7, 0, 7, 3,
        1, 2, 6, 1, 6, 5
    ]

    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var colors := PackedColorArray()
    vertices.resize(transforms.size() * triangle_indices.size())
    normals.resize(transforms.size() * triangle_indices.size())
    if instance_colors.size() == transforms.size():
        colors.resize(transforms.size() * triangle_indices.size())

    var cursor := 0
    for i in range(transforms.size()):
        for triangle_start in range(0, triangle_indices.size(), 3):
            var a: Vector3 = transforms[i] * cube_vertices[triangle_indices[triangle_start]]
            var b: Vector3 = transforms[i] * cube_vertices[triangle_indices[triangle_start + 1]]
            var c: Vector3 = transforms[i] * cube_vertices[triangle_indices[triangle_start + 2]]
            var normal: Vector3 = (b - a).cross(c - a).normalized()
            vertices[cursor] = a
            vertices[cursor + 1] = b
            vertices[cursor + 2] = c
            normals[cursor] = normal
            normals[cursor + 1] = normal
            normals[cursor + 2] = normal
            if not colors.is_empty():
                colors[cursor] = instance_colors[i]
                colors[cursor + 1] = instance_colors[i]
                colors[cursor + 2] = instance_colors[i]
            cursor += 3

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    if not colors.is_empty():
        arrays[Mesh.ARRAY_COLOR] = colors

    var combined_mesh := ArrayMesh.new()
    combined_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    combined_mesh.surface_set_material(0, material)
    return combined_mesh


func _create_building_collision() -> void:
    var cube_vertices: Array[Vector3] = [
        Vector3(-0.5, -0.5, -0.5),
        Vector3(0.5, -0.5, -0.5),
        Vector3(0.5, 0.5, -0.5),
        Vector3(-0.5, 0.5, -0.5),
        Vector3(-0.5, -0.5, 0.5),
        Vector3(0.5, -0.5, 0.5),
        Vector3(0.5, 0.5, 0.5),
        Vector3(-0.5, 0.5, 0.5)
    ]
    var triangle_indices: Array[int] = [
        0, 2, 1, 0, 3, 2,
        4, 5, 6, 4, 6, 7,
        0, 1, 5, 0, 5, 4,
        3, 7, 6, 3, 6, 2,
        0, 4, 7, 0, 7, 3,
        1, 2, 6, 1, 6, 5
    ]

    var faces := PackedVector3Array()
    faces.resize(_building_transforms.size() * triangle_indices.size())
    var cursor := 0
    for transform in _building_transforms:
        for index in triangle_indices:
            faces[cursor] = transform * cube_vertices[index]
            cursor += 1

    var shape := ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    var body := StaticBody3D.new()
    body.name = "KaloCityBuildingCollision"
    collision_shape = CollisionShape3D.new()
    collision_shape.name = "BuildingCollision"
    collision_shape.shape = shape
    body.add_child(collision_shape)
    add_child(body)


func _nearest_urban_position(target: Vector2) -> Vector2:
    var best_position := Vector2(-1.0, -1.0)
    var best_distance := INF
    for row in range(GRID_CELLS):
        for col in range(GRID_CELLS):
            if str(landcover[row][col]) != "urban":
                continue
            var candidate := Vector2((float(col) + 0.5) * CELL_KM, (float(row) + 0.5) * CELL_KM)
            if not _is_inside_city(candidate):
                continue
            var distance := candidate.distance_to(target)
            if distance < best_distance:
                best_distance = distance
                best_position = candidate
    return best_position


func _is_near_landmark(point: Vector2) -> bool:
    for target in _landmark_targets:
        if point.distance_to(target) < 0.22:
            return true
    return false


func _cell_is_city(row: int, col: int) -> bool:
    if row < 0 or row >= landcover.size():
        return false
    if col < 0 or col >= landcover[row].size():
        return false
    var cell_type := str(landcover[row][col])
    if cell_type != "urban" and cell_type != "urban_fringe":
        return false
    var center := Vector2((float(col) + 0.5) * CELL_KM, (float(row) + 0.5) * CELL_KM)
    return _is_inside_city(center)


func _is_inside_city(point: Vector2) -> bool:
    var inside := false
    var j := city_polygon.size() - 1
    for i in range(city_polygon.size()):
        var vertex_i: Dictionary = city_polygon[i]
        var vertex_j: Dictionary = city_polygon[j]
        var xi := float(vertex_i.get("x", 0.0))
        var yi := float(vertex_i.get("y", 0.0))
        var xj := float(vertex_j.get("x", 0.0))
        var yj := float(vertex_j.get("y", 0.0))
        var crosses := (yi > point.y) != (yj > point.y)
        if crosses and point.x < (xj - xi) * (point.y - yi) / (yj - yi + 0.000001) + xi:
            inside = not inside
        j = i
    return inside


func _height_at_map(map_x_km: float, map_y_km: float) -> float:
    var col_f := clampf(map_x_km * 1000.0 / CELL_METRES, 0.0, float(GRID_CELLS))
    var row_f := clampf(map_y_km * 1000.0 / CELL_METRES, 0.0, float(GRID_CELLS))
    var col0 := int(floor(col_f))
    var row0 := int(floor(row_f))
    var col1 := mini(col0 + 1, GRID_CELLS)
    var row1 := mini(row0 + 1, GRID_CELLS)
    var tx := col_f - float(col0)
    var ty := row_f - float(row0)
    var h00 := float(elevation[row0][col0])
    var h01 := float(elevation[row0][col1])
    var h10 := float(elevation[row1][col0])
    var h11 := float(elevation[row1][col1])
    return lerpf(lerpf(h00, h01, tx), lerpf(h10, h11, tx), ty)


func _world_position(map_x_km: float, map_y_km: float, height_m: float) -> Vector3:
    return Vector3(
        map_x_km * 1000.0 - WORLD_METRES * 0.5,
        height_m,
        WORLD_METRES * 0.5 - map_y_km * 1000.0
    )

