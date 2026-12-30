extends Node3D
class_name KivalaWorldBuilder

const WORLD_METRES := 30000.0
const GRID_CELLS := 120
const CELL_METRES := 250.0
const CHUNK_CELLS := 10
const TERRAIN_CHUNK_METRES := CELL_METRES * CHUNK_CELLS
const TERRAIN_STREAM_RADIUS := 1
const TREE_INSTANCES_PER_FOREST_CELL := 5
const TREE_VISIBILITY_METRES := 4200.0
const DATA_DIR := "res://data/"
const CIVILIAN_NPC_COUNT := 8
const CIVILIAN_STREAM_RADIUS_METRES := 650.0
const BANDIT_HIDEOUT_CLEARING_KM := Vector2(15.375, 10.375)
const BANDIT_HIDEOUT_CLEARING_RADIUS_KM := 0.075

var geography: Dictionary
var elevation: Array
var landcover: Array
var forest_mask: Array
var _rng := RandomNumberGenerator.new()
var _terrain_chunks: Dictionary = {}
var _forest_chunks: Dictionary = {}
var _grass_chunks: Dictionary = {}
var _tree_mesh: QuadMesh
var _grass_mesh: ArrayMesh
var _terrain_chunk_root: Node3D
var _city_builder: Node3D
var _world_environment: WorldEnvironment
var _stream_player: Node3D
var _last_stream_center := Vector2i(-999, -999)
var _civilian_population_root: Node3D
var _civilian_npc_scene: PackedScene
var _civilian_spawn_definitions: Array[Dictionary] = []
var _active_civilians: Dictionary = {}

const LAND_COLORS := {
	"dense_forest": Color(0.055, 0.19, 0.085),
	"coastal_woodland": Color(0.16, 0.27, 0.13),
	"farmland": Color(0.43, 0.35, 0.16),
	"savanna": Color(0.30, 0.35, 0.18),
	"scrub": Color(0.27, 0.31, 0.17),
	"wetland": Color(0.18, 0.30, 0.24),
	"urban": Color(0.36, 0.34, 0.31),
	"urban_fringe": Color(0.38, 0.37, 0.25),
	"beach": Color(0.72, 0.64, 0.43),
	"ocean": Color(0.025, 0.20, 0.34),
	"lake": Color(0.025, 0.29, 0.43),
	"river": Color(0.035, 0.34, 0.48)
}

func _ready() -> void:
	_rng.seed = 20261227
	if not load_world_data():
		return
	build_world()

func _process(_delta: float) -> void:
	if is_instance_valid(_stream_player):
		var center := _world_to_chunk_coords(_stream_player.global_position)
		if center != _last_stream_center:
			_update_terrain_streaming(_stream_player.global_position)
			if is_instance_valid(_city_builder):
				_city_builder.call("update_streaming", _stream_player.global_position, TERRAIN_STREAM_RADIUS)
	_update_civilian_population_streaming()

func load_world_data() -> bool:
	geography = _read_json(DATA_DIR + "geography.json")
	elevation = _read_json(DATA_DIR + "elevation.json")
	var biomes: Variant = _read_json(DATA_DIR + "biome_raster.json")
	if geography.is_empty() or elevation.size() != 121:
		push_error("Kivala world data is missing or has invalid elevation dimensions. Expected 121 rows.")
		return false
	landcover = geography.get("landcover_raster", [])
	forest_mask = geography.get("forest_mask", [])
	if landcover.size() != GRID_CELLS or forest_mask.size() != GRID_CELLS:
		push_error("Kivala landcover and forest masks must be 120 x 120.")
		return false
	for row in range(GRID_CELLS):
		if elevation[row].size() != 121 or landcover[row].size() != GRID_CELLS or forest_mask[row].size() != GRID_CELLS:
			push_error("Kivala map data contains an invalid row.")
			return false
	# Validate feature counts matching test expectations
	var mountains: Array = geography.get("mountains", [])
	var hills: Array = geography.get("hills", [])
	var lakes: Array = geography.get("lakes", [])
	var rivers: Array = geography.get("rivers", [])
	if mountains.size() != 2:
		push_error("Kivala world expects 2 mountains, found " + str(mountains.size()))
		return false
	if hills.size() != 32:
		push_error("Kivala world expects 32 hills, found " + str(hills.size()))
		return false
	if lakes.size() != 5:
		push_error("Kivala world expects 5 lakes, found " + str(lakes.size()))
		return false
	if rivers.size() != 5:
		push_error("Kivala world expects 5 rivers, found " + str(rivers.size()))
		return false
	# Validate forest coverage matching test expectations
	var forest_cells := 0
	for row in forest_mask:
		for cell in row:
			if cell:
				forest_cells += 1
	if forest_cells != 9792:
		push_error("Kivala world expects 9792 forest cells (68% coverage), found " + str(forest_cells))
		return false
	return true

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing world data file: " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Unable to open world data file: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("Invalid JSON in world data file: " + path)
		return {}
	return parsed

func build_world() -> void:
	_build_terrain()
	_build_ocean()
	_build_lakes()
	_build_rivers()
	_build_forest_chunks()
	_build_grass_chunks()
	_build_kalo_city()
	_build_landmark_labels()
	_build_lighting()
	_place_player()
	_build_civilian_population()
	_build_vertical_slice()
	_spawn_kc_assassin()

func _world_position(map_x_km: float, map_y_km: float, height_m: float) -> Vector3:
	return Vector3(map_x_km * 1000.0 - WORLD_METRES * 0.5, height_m, WORLD_METRES * 0.5 - map_y_km * 1000.0)

func grid_cell_to_world(row: int, col: int, height_m: float, offset_x: float = 0.5, offset_y: float = 0.5) -> Vector3:
	var map_x_km := (float(col) + offset_x) * CELL_METRES / 1000.0
	var map_y_km := (float(row) + offset_y) * CELL_METRES / 1000.0
	return _world_position(map_x_km, map_y_km, height_m)

func _height_at_grid(row: int, col: int) -> float:
	return float(elevation[clampi(row, 0, 120)][clampi(col, 0, 120)])


func _height_at_cell_offset(row: int, col: int, offset_x: float, offset_y: float) -> float:
	var x := clampf(offset_x, 0.0, 1.0)
	var y := clampf(offset_y, 0.0, 1.0)
	var h00 := _height_at_grid(row, col)
	var h01 := _height_at_grid(row, col + 1)
	var h10 := _height_at_grid(row + 1, col)
	var h11 := _height_at_grid(row + 1, col + 1)
	if x + y <= 1.0:
		return h00 * (1.0 - x - y) + h01 * x + h10 * y
	return h01 * (1.0 - y) + h10 * (1.0 - x) + h11 * (x + y - 1.0)

func _world_to_chunk_coords(world_position: Vector3) -> Vector2i:
	var chunk_col := clampi(floori((world_position.x + WORLD_METRES * 0.5) / TERRAIN_CHUNK_METRES), 0, GRID_CELLS / CHUNK_CELLS - 1)
	var chunk_row := clampi(floori((WORLD_METRES * 0.5 - world_position.z) / TERRAIN_CHUNK_METRES), 0, GRID_CELLS / CHUNK_CELLS - 1)
	return Vector2i(chunk_col, chunk_row)

func _required_chunk_keys(world_position: Vector3, radius: int) -> Array[String]:
	var center := _world_to_chunk_coords(world_position)
	var chunk_count := GRID_CELLS / CHUNK_CELLS
	var keys: Array[String] = []
	for row in range(maxi(0, center.y - radius), mini(chunk_count, center.y + radius + 1)):
		for col in range(maxi(0, center.x - radius), mini(chunk_count, center.x + radius + 1)):
			keys.append("%d:%d" % [row, col])
	return keys

func _build_terrain() -> void:
	# Terrain is generated in independently-collidable 2.5 km chunks around the player.
	# This avoids a 30 km world-sized trimesh and keeps distant terrain out of memory.
	_terrain_chunk_root = Node3D.new()
	_terrain_chunk_root.name = "StreamedTerrain"
	add_child(_terrain_chunk_root)

func _create_terrain_chunk(chunk_row: int, chunk_col: int) -> Node3D:
	var row_start := chunk_row * CHUNK_CELLS
	var col_start := chunk_col * CHUNK_CELLS
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(row_start, row_start + CHUNK_CELLS):
		for col in range(col_start, col_start + CHUNK_CELLS):
			var cover: String = str(landcover[row][col])
			var color: Color = LAND_COLORS.get(cover, Color(0.24, 0.30, 0.18))
			var x0 := -WORLD_METRES * 0.5 + col * CELL_METRES
			var x1 := x0 + CELL_METRES
			var z0 := WORLD_METRES * 0.5 - row * CELL_METRES
			var z1 := z0 - CELL_METRES
			var h00 := _height_at_grid(row, col)
			var h01 := _height_at_grid(row, col + 1)
			var h10 := _height_at_grid(row + 1, col)
			var h11 := _height_at_grid(row + 1, col + 1)
			# SurfaceTool's generated normals follow triangle winding. Keep both
			# cell triangles ordered counter-clockwise from above (+Y).
			surface.set_color(color)
			surface.add_vertex(Vector3(x0, h00, z0))
			surface.set_color(color)
			surface.add_vertex(Vector3(x0, h10, z1))
			surface.set_color(color)
			surface.add_vertex(Vector3(x1, h01, z0))
			surface.set_color(color)
			surface.add_vertex(Vector3(x1, h01, z0))
			surface.set_color(color)
			surface.add_vertex(Vector3(x0, h10, z1))
			surface.set_color(color)
			surface.add_vertex(Vector3(x1, h11, z1))
	surface.generate_normals()
	var mesh := surface.commit()
	if mesh == null:
		push_error("Failed to generate terrain chunk %d:%d." % [chunk_row, chunk_col])
		return null
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var chunk := Node3D.new()
	chunk.name = "TerrainChunk_%02d_%02d" % [chunk_row, chunk_col]
	var terrain := MeshInstance3D.new()
	terrain.name = "Surface"
	terrain.mesh = mesh
	chunk.add_child(terrain)
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	chunk.add_child(body)
	return chunk

func _update_terrain_streaming(world_position: Vector3) -> void:
	if _terrain_chunk_root == null:
		return
	var required := _required_chunk_keys(world_position, TERRAIN_STREAM_RADIUS)
	var required_lookup: Dictionary = {}
	for key in required:
		required_lookup[key] = true

	# Persistent wildlife anchors keep their home terrain/vegetation chunk loaded
	# without expanding the player's normal streaming radius.
	if is_inside_tree():
		var active_tree := get_tree()
		for anchor in active_tree.get_nodes_in_group("world_stream_anchors"):
			if not anchor is Node3D:
				continue
			for key in _required_chunk_keys((anchor as Node3D).global_position, 0):
				if not required_lookup.has(key):
					required.append(key)
					required_lookup[key] = true
	for key in _terrain_chunks.keys():
		if not required_lookup.has(key):
			var old_chunk: Node = _terrain_chunks[key]
			_terrain_chunks.erase(key)
			old_chunk.queue_free()
	for key in _forest_chunks.keys():
		if not required_lookup.has(key):
			var old_forest: Node = _forest_chunks[key]
			_forest_chunks.erase(key)
			old_forest.queue_free()
	for key in _grass_chunks.keys():
		if not required_lookup.has(key):
			var old_grass: Node = _grass_chunks[key]
			_grass_chunks.erase(key)
			old_grass.queue_free()
	for key in required:
		var parts := key.split(":")
		var row := int(parts[0])
		var col := int(parts[1])
		if not _terrain_chunks.has(key):
			var chunk := _create_terrain_chunk(row, col)
			if chunk != null:
				_terrain_chunk_root.add_child(chunk)
				_terrain_chunks[key] = chunk
		if not _forest_chunks.has(key):
			var forest := _create_forest_chunk(row, col)
			if forest != null:
				_terrain_chunk_root.add_child(forest)
				_forest_chunks[key] = forest
		if not _grass_chunks.has(key):
			var grass := _create_grass_chunk(row, col)
			if grass != null:
				_terrain_chunk_root.add_child(grass)
				_grass_chunks[key] = grass
	_last_stream_center = _world_to_chunk_coords(world_position)


func _build_ocean() -> void:
	var coastline: Array = geography.get("ocean", {}).get("coastline_km", [])
	if coastline.size() < 2:
		push_error("Kivala ocean requires at least two coastline points.")
		return
	for point in coastline:
		if not (point is Array) or point.size() < 2:
			push_error("Kivala ocean coastline contains an invalid point.")
			return

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(coastline.size() - 1):
		var coast_start: Array = coastline[i]
		var coast_end: Array = coastline[i + 1]
		var vertex_start := vertices.size()
		vertices.append(_world_position(float(coast_start[0]), float(coast_start[1]), 0.0))
		vertices.append(_world_position(WORLD_METRES / 1000.0, float(coast_start[1]), 0.0))
		vertices.append(_world_position(float(coast_end[0]), float(coast_end[1]), 0.0))
		vertices.append(_world_position(WORLD_METRES / 1000.0, float(coast_end[1]), 0.0))
		for _vertex in range(4):
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([
			vertex_start, vertex_start + 1, vertex_start + 3,
			vertex_start, vertex_start + 3, vertex_start + 2
		]))

	var surface_arrays: Array = []
	surface_arrays.resize(Mesh.ARRAY_MAX)
	surface_arrays[Mesh.ARRAY_VERTEX] = vertices
	surface_arrays[Mesh.ARRAY_NORMAL] = normals
	surface_arrays[Mesh.ARRAY_INDEX] = indices
	var ocean_mesh := ArrayMesh.new()
	ocean_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_arrays)

	var ocean := MeshInstance3D.new()
	ocean.name = "EasternOcean"
	ocean.mesh = ocean_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.018, 0.16, 0.28)
	mat.roughness = 0.24
	mat.metallic = 0.12
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ocean.material_override = mat
	add_child(ocean)

func _build_lakes() -> void:
	for lake in geography.get("lakes", []):
		var radii: Array = lake.get("radii_km", [0.5, 0.5])
		var center: Array = lake.get("center_km", [0.0, 0.0])
		var surface := float(lake.get("surface_m", 0.0))
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.height = 1.2
		mesh.radial_segments = 32
		var node := MeshInstance3D.new()
		node.name = str(lake.get("name", "Lake")).replace(" ", "")
		node.mesh = mesh
		node.scale = Vector3(float(radii[0]) * 1000.0, 1.0, float(radii[1]) * 1000.0)
		node.position = _world_position(float(center[0]), float(center[1]), surface + 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.025, 0.28, 0.42)
		mat.roughness = 0.2
		node.material_override = mat
		add_child(node)

func _build_rivers() -> void:
	for river in geography.get("rivers", []):
		var points: Array = river.get("points_km", [])
		var levels: Array = river.get("water_levels_m", [])
		var widths: Array = river.get("width_m", [])
		for i in range(points.size() - 1):
			var a: Array = points[i]
			var b: Array = points[i + 1]
			var pa := _world_position(float(a[0]), float(a[1]), float(levels[i]) + 1.0)
			var pb := _world_position(float(b[0]), float(b[1]), float(levels[i + 1]) + 1.0)
			var delta := pb - pa
			var length := delta.length()
			if length < 1.0:
				continue
			var box := BoxMesh.new()
			box.size = Vector3((float(widths[i]) + float(widths[i + 1])) * 0.5, 2.0, length + 4.0)
			var segment := MeshInstance3D.new()
			segment.mesh = box
			segment.position = (pa + pb) * 0.5
			segment.rotation.y = atan2(delta.x, delta.z)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.035, 0.31, 0.47)
			mat.roughness = 0.2
			segment.material_override = mat
			segment.name = str(river.get("id", "River")) + "_segment_" + str(i)
			add_child(segment)

func _make_tree_sprite_texture() -> ImageTexture:
	var image := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for py in range(10, 80):
		for px in range(4, 60):
			var dx_main := (float(px) - 32.0) / 27.0
			var dy_main := (float(py) - 42.0) / 31.0
			var dx_left := (float(px) - 18.0) / 15.0
			var dy_left := (float(py) - 52.0) / 16.0
			var dx_right := (float(px) - 46.0) / 15.0
			var dy_right := (float(py) - 52.0) / 16.0
			var inside_canopy := dx_main * dx_main + dy_main * dy_main <= 1.0
			inside_canopy = inside_canopy or dx_left * dx_left + dy_left * dy_left <= 1.0
			inside_canopy = inside_canopy or dx_right * dx_right + dy_right * dy_right <= 1.0
			if inside_canopy:
				var variation := float((px * 13 + py * 7) % 17) / 100.0
				image.set_pixel(px, py, Color(0.09 + variation * 0.25, 0.26 + variation, 0.07 + variation * 0.1, 1.0))
	for py in range(58, 128):
		var half_width := 2 if py > 78 else 1
		for px in range(32 - half_width, 33 + half_width):
			image.set_pixel(px, py, Color(0.26, 0.15, 0.08, 1.0))
	for step in range(0, 22):
		var branch_y := 60 + step
		var branch_offset := int(float(step) * 0.6)
		for px in range(32 - branch_offset, 33):
			image.set_pixel(px, branch_y, Color(0.25, 0.14, 0.07, 1.0))
		for px in range(32, 33 + branch_offset):
			image.set_pixel(px, branch_y, Color(0.25, 0.14, 0.07, 1.0))
	return ImageTexture.create_from_image(image)


func _make_tree_mesh() -> QuadMesh:
	var tree := QuadMesh.new()
	tree.size = Vector2(4.0, 8.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _make_tree_sprite_texture()
	material.albedo_color = Color.WHITE
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	tree.material = material
	return tree

func _build_forest_chunks() -> void:
	# Cache the shared billboard mesh only; individual vegetation chunks are
	# instantiated and released by the same player-centred streamer as terrain.
	_tree_mesh = _make_tree_mesh()

func _create_forest_chunk(chunk_row: int, chunk_col: int) -> MultiMeshInstance3D:
	if _tree_mesh == null:
		return null
	var tree_tints: Array[Color] = [
		Color(0.82, 0.94, 0.78),
		Color(0.96, 0.91, 0.72),
		Color(0.76, 0.91, 0.74)
	]
	var chunk_rng := RandomNumberGenerator.new()
	chunk_rng.seed = 20261227 + chunk_row * 1009 + chunk_col * 9176
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for row in range(chunk_row * CHUNK_CELLS, (chunk_row + 1) * CHUNK_CELLS):
		for col in range(chunk_col * CHUNK_CELLS, (chunk_col + 1) * CHUNK_CELLS):
			if not bool(forest_mask[row][col]):
				continue
			for _n in range(TREE_INSTANCES_PER_FOREST_CELL):
				var scale := chunk_rng.randf_range(0.75, 1.45)
				var scale_y := chunk_rng.randf_range(0.9, 1.8)
				var offset_x := chunk_rng.randf_range(0.12, 0.88)
				var offset_y := chunk_rng.randf_range(0.12, 0.88)
				var map_x_km := (float(col) + offset_x) * CELL_METRES / 1000.0
				var map_y_km := (float(row) + offset_y) * CELL_METRES / 1000.0
				if _is_in_world_clearing(map_x_km, map_y_km):
					continue
				var height := _height_at_cell_offset(row, col, offset_x, offset_y) + 4.0 * scale_y
				var tree_position := grid_cell_to_world(row, col, height, offset_x, offset_y)
				var basis := Basis(Vector3.UP, chunk_rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale_y, scale))
				transforms.append(Transform3D(basis, tree_position))
				colors.append(tree_tints[chunk_rng.randi_range(0, tree_tints.size() - 1)])
	if transforms.is_empty():
		return null
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _tree_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var forest := MultiMeshInstance3D.new()
	forest.name = "ForestChunk_%02d_%02d" % [chunk_row, chunk_col]
	forest.multimesh = multimesh
	forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forest.visibility_range_end = TREE_VISIBILITY_METRES
	forest.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return forest

func _build_grass_chunks() -> void:
	_grass_mesh = _make_grass_mesh()


func _make_grass_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade_colors: Array[Color] = [
		Color(0.055, 0.17, 0.045),
		Color(0.13, 0.31, 0.075),
		Color(0.25, 0.40, 0.11)
	]
	for blade_index in range(3):
		var angle := float(blade_index) * TAU / 3.0
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x) * 0.085
		var bend := direction * 0.12
		var left := -side
		var right := side
		var tip := bend + Vector3(0.0, 0.72, 0.0)
		surface.set_color(blade_colors[0])
		surface.add_vertex(left)
		surface.set_color(blade_colors[0])
		surface.add_vertex(right)
		surface.set_color(blade_colors[2])
		surface.add_vertex(tip)
	# A second crossed side gives the low-poly tuft volume from every viewpoint.
	var second_direction := Vector3(0.0, 0.0, 1.0)
	var second_side := Vector3(0.09, 0.0, 0.0)
	surface.set_color(blade_colors[0])
	surface.add_vertex(-second_side)
	surface.set_color(blade_colors[0])
	surface.add_vertex(second_side)
	surface.set_color(blade_colors[1])
	surface.add_vertex(second_direction * 0.08 + Vector3.UP * 0.58)
	surface.generate_normals()
	var mesh := surface.commit() as ArrayMesh
	if mesh == null:
		return null
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mesh.surface_set_material(0, material)
	return mesh


func _create_grass_chunk(chunk_row: int, chunk_col: int) -> MultiMeshInstance3D:
	if _grass_mesh == null:
		return null
	var chunk_rng := RandomNumberGenerator.new()
	chunk_rng.seed = 20261229 + chunk_row * 7919 + chunk_col * 104729
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var chunk_origin := Vector3(
		-WORLD_METRES * 0.5 + (float(chunk_col * CHUNK_CELLS) + float(CHUNK_CELLS) * 0.5) * CELL_METRES,
		0.0,
		WORLD_METRES * 0.5 - (float(chunk_row * CHUNK_CELLS) + float(CHUNK_CELLS) * 0.5) * CELL_METRES
	)
	var densities := {
		"dense_forest": 12,
		"coastal_woodland": 14,
		"farmland": 10,
		"savanna": 22,
		"scrub": 16,
		"wetland": 9,
		"beach": 4,
		"urban_fringe": 2
	}
	for row in range(chunk_row * CHUNK_CELLS, (chunk_row + 1) * CHUNK_CELLS):
		for col in range(chunk_col * CHUNK_CELLS, (chunk_col + 1) * CHUNK_CELLS):
			var biome := str(landcover[row][col])
			var density := int(densities.get(biome, 0))
			if density <= 0:
				continue
			for _instance in range(density):
				var offset_x := chunk_rng.randf_range(0.08, 0.92)
				var offset_y := chunk_rng.randf_range(0.08, 0.92)
				var map_x_km := (float(col) + offset_x) * CELL_METRES / 1000.0
				var map_y_km := (float(row) + offset_y) * CELL_METRES / 1000.0
				if _is_in_world_clearing(map_x_km, map_y_km):
					continue
				var world_position := grid_cell_to_world(row, col, _height_at_cell_offset(row, col, offset_x, offset_y) + 0.035, offset_x, offset_y)
				var local_position := world_position - chunk_origin
				var scale := chunk_rng.randf_range(0.55, 1.25)
				var basis := Basis(Vector3.UP, chunk_rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale, scale))
				transforms.append(Transform3D(basis, local_position))
				var variation := chunk_rng.randf_range(0.78, 1.18)
				var tint := Color(variation * 0.86, variation, variation * 0.78, 1.0)
				if biome == "savanna" or biome == "scrub":
					tint = Color(variation * 0.72, variation * 0.82, variation * 0.56, 1.0)
				colors.append(tint)
	if transforms.is_empty():
		return null
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _grass_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "GrassChunk_%02d_%02d" % [chunk_row, chunk_col]
	grass.position = chunk_origin
	grass.multimesh = multimesh
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.visibility_range_end = 1800.0
	grass.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return grass


func _is_in_world_clearing(map_x_km: float, map_y_km: float) -> bool:
	return Vector2(map_x_km, map_y_km).distance_to(BANDIT_HIDEOUT_CLEARING_KM) <= BANDIT_HIDEOUT_CLEARING_RADIUS_KM


func _build_kalo_city() -> void:
	var region_data: Dictionary = _read_json("res://data/region_polygons.json")
	var city_region: Dictionary = region_data.get("kalo_city", {})
	var vertices: Array = city_region.get("vertices_km", [])
	if vertices.size() < 3:
		push_warning("Kalo City region polygon is missing; city blockout skipped.")
		return

	var city_builder_script: Script = load("res://scripts/kalo_city_builder.gd") as Script
	if city_builder_script == null:
		push_error("Kalo City builder script could not be loaded.")
		return

	var city_builder: Node3D = city_builder_script.new()
	city_builder.name = "KaloCity"
	_city_builder = city_builder
	add_child(city_builder)
	city_builder.call("configure", geography, elevation, landcover, vertices)
	city_builder.call("build_city")
	print(
		"Kalo City built: %d buildings, %d road segments, %d landmarks."
		% [
			int(city_builder.get("building_count")),
			int(city_builder.get("road_segment_count")),
			int(city_builder.get("landmark_count"))
		]
	)

func _build_landmark_labels() -> void:
	for mountain in geography.get("mountains", []):
		_add_label(str(mountain.get("name", "Mountain")), mountain.get("center_km", [0.0, 0.0]), float(mountain.get("summit_m", 0.0)) + 120.0)
	for region in _read_json("res://data/regions.json"):
		var center: Dictionary = region.get("centroid_km", {})
		_add_label(str(region.get("name", "Region")), [float(center.get("x", 0.0)), float(center.get("y", 0.0))], 120.0)

func _add_label(label_text: String, center: Array, height: float) -> void:
	var label := Label3D.new()
	label.text = label_text
	label.font_size = 48
	label.pixel_size = 0.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 8
	label.position = _world_position(float(center[0]), float(center[1]), height)
	add_child(label)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "KivalaSun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var environment := WorldEnvironment.new()
	_world_environment = environment
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.60, 0.69)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)
	var day_night_script := load("res://scripts/day_night_cycle.gd") as Script
	if day_night_script == null:
		push_error("Day/night cycle script could not be loaded.")
		return
	var day_night := Node.new()
	day_night.name = "DayNightCycle"
	day_night.set_script(day_night_script)
	add_child(day_night)
	day_night.call("configure", sun, environment, 8.0, 1800.0)

func _place_player() -> void:
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	if player_scene == null:
		push_error("Player scene could not be loaded.")
		return
	var player := player_scene.instantiate()
	player.name = "Player"
	var spawn_col := 72
	var spawn_row := 60
	player.position = grid_cell_to_world(
		spawn_row,
		spawn_col,
		_height_at_grid(spawn_row, spawn_col) + 0.15
	)
	player.rotation.y = -PI * 0.5
	add_child(player)
	_stream_player = player
	_update_terrain_streaming(player.global_position)
	_build_weather_system(player)
	if is_instance_valid(_city_builder):
		_city_builder.call("update_streaming", player.global_position, TERRAIN_STREAM_RADIUS)


func _build_weather_system(player: Node3D) -> void:
	var weather_script := load("res://scripts/weather_system.gd") as Script
	if weather_script == null or not is_instance_valid(_world_environment):
		push_error("Weather system could not access its script or world environment.")
		return
	var weather: Node3D = weather_script.new() as Node3D
	weather.name = "WeatherSystem"
	add_child(weather)
	weather.call("configure", player, _world_environment, 0.45, 20261229)
	weather.call("set_weather", "clear")


func _build_vertical_slice() -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	if player == null:
		push_error("Vertical slice could not find the player.")
		return

	var enemy_scene := load("res://scenes/enemy.tscn") as PackedScene
	if enemy_scene == null:
		push_error("Vertical slice enemy scene could not be loaded.")
		return
	var hostile := enemy_scene.instantiate() as CharacterBody3D
	hostile.name = "PerimeterHostile"
	hostile.position = player.position + Vector3(42.0, 0.0, 0.0)
	add_child(hostile)
	hostile.look_at(player.global_position, Vector3.UP)
	hostile.call("set_target", player)

	var director_script := load("res://scripts/mission_director.gd") as Script
	var hud_script := load("res://scripts/game_hud.gd") as Script
	if director_script == null or hud_script == null:
		push_error("Vertical slice mission or HUD script could not be loaded.")
		return
	var director := Node.new()
	director.name = "MissionDirector"
	director.set_script(director_script)
	add_child(director)
	director.call("register_target", hostile)
	director.call("start_mission")

	var campaign_script := load("res://scripts/campaign_progression.gd") as Script
	if campaign_script == null:
		push_error("Campaign progression script could not be loaded.")
		return
	var campaign_progression := Node.new()
	campaign_progression.name = "CampaignProgression"
	campaign_progression.set_script(campaign_script)
	add_child(campaign_progression)
	campaign_progression.call("configure")

	var atoll_script := load("res://scripts/campaign_atoll_site.gd") as Script
	var bandari_script := load("res://scripts/campaign_bandari_site.gd") as Script
	var green_front_script := load("res://scripts/campaign_green_front_site.gd") as Script
	var tembwe_script := load("res://scripts/campaign_tembwe_site.gd") as Script
	var ash_line_script := load("res://scripts/campaign_ash_line_site.gd") as Script
	var chain_of_custody_script := load("res://scripts/campaign_chain_of_custody_site.gd") as Script
	var ghost_2021_script := load("res://scripts/campaign_ghost_2021_site.gd") as Script
	var name_in_dust_script := load("res://scripts/campaign_name_in_dust_site.gd") as Script
	var station_four_script := load("res://scripts/campaign_station_four_site.gd") as Script
	var hard_choice_script := load("res://scripts/campaign_hard_choice_site.gd") as Script
	var paper_republic_script := load("res://scripts/campaign_paper_republic_site.gd") as Script
	var dead_current_script := load("res://scripts/campaign_dead_current_site.gd") as Script
	var act_three_site_script := load("res://scripts/campaign_act_three_site.gd") as Script
	var act_five_site_script := load("res://scripts/campaign_act_five_site.gd") as Script
	var last_transmission_script := load("res://scripts/campaign_last_transmission_site.gd") as Script
	var terminal_script := load("res://scripts/campaign_deployment_terminal.gd") as Script
	if atoll_script == null or bandari_script == null or green_front_script == null or tembwe_script == null or ash_line_script == null or chain_of_custody_script == null or ghost_2021_script == null or name_in_dust_script == null or station_four_script == null or hard_choice_script == null or paper_republic_script == null or dead_current_script == null or act_three_site_script == null or act_five_site_script == null or last_transmission_script == null or terminal_script == null:
		push_error("Campaign atoll, Bandari, Green Front, Tembwe, Ash Line, Chain of Custody, Ghost of 2021, Name in the Dust, Ranger Station 4, Hard Choice, act-three investigations, Last Transmission or deployment terminal could not be loaded.")
		return
	var atoll_site := Node3D.new()
	atoll_site.name = "KylanAtollSite"
	atoll_site.set_script(atoll_script)
	atoll_site.call("configure", self, campaign_progression, player)
	add_child(atoll_site)
	var bandari_site := Node3D.new()
	bandari_site.name = "BandariCampaignSite"
	bandari_site.set_script(bandari_script)
	bandari_site.call("configure", self, campaign_progression, player)
	add_child(bandari_site)
	var green_front_site := Node3D.new()
	green_front_site.name = "GreenFrontCampaignSite"
	green_front_site.set_script(green_front_script)
	green_front_site.call("configure", self, campaign_progression, player)
	add_child(green_front_site)
	var tembwe_site := Node3D.new()
	tembwe_site.name = "TembweCampaignSite"
	tembwe_site.set_script(tembwe_script)
	tembwe_site.call("configure", self, campaign_progression, player)
	add_child(tembwe_site)
	var ash_line_site := Node3D.new()
	ash_line_site.name = "AshLineCampaignSite"
	ash_line_site.set_script(ash_line_script)
	ash_line_site.call("configure", self, campaign_progression, player)
	add_child(ash_line_site)
	var chain_of_custody_site := Node3D.new()
	chain_of_custody_site.name = "ChainOfCustodyCampaignSite"
	chain_of_custody_site.set_script(chain_of_custody_script)
	chain_of_custody_site.call("configure", self, campaign_progression, player)
	add_child(chain_of_custody_site)
	var ghost_2021_site := Node3D.new()
	ghost_2021_site.name = "Ghost2021CampaignSite"
	ghost_2021_site.set_script(ghost_2021_script)
	ghost_2021_site.call("configure", self, campaign_progression, player)
	add_child(ghost_2021_site)
	var name_in_dust_site := Node3D.new()
	name_in_dust_site.name = "NameInDustCampaignSite"
	name_in_dust_site.set_script(name_in_dust_script)
	name_in_dust_site.call("configure", self, campaign_progression, player)
	add_child(name_in_dust_site)
	var station_four_site := Node3D.new()
	station_four_site.name = "StationFourCampaignSite"
	station_four_site.set_script(station_four_script)
	station_four_site.call("configure", self, campaign_progression, player)
	add_child(station_four_site)
	var hard_choice_site := Node3D.new()
	hard_choice_site.name = "HardChoiceCampaignSite"
	hard_choice_site.set_script(hard_choice_script)
	hard_choice_site.call("configure", self, campaign_progression, player)
	add_child(hard_choice_site)
	var paper_republic_site := Node3D.new()
	paper_republic_site.name = "PaperRepublicCampaignSite"
	paper_republic_site.set_script(paper_republic_script)
	paper_republic_site.call("configure", self, campaign_progression, player)
	add_child(paper_republic_site)
	var kivo_ferry_site := Node3D.new()
	kivo_ferry_site.name = "KivoFerryPort"
	kivo_ferry_site.set_script(dead_current_script)
	kivo_ferry_site.call("configure", self, campaign_progression, player)
	add_child(kivo_ferry_site)
	var quarry9_site := Node3D.new()
	quarry9_site.name = "Quarry9IndustrialBasin"
	quarry9_site.set_script(act_three_site_script)
	quarry9_site.call("configure", self, campaign_progression, player, "M04C_BELOW_THE_LEASE", "Quarry9IndustrialBasin", Vector2(24.5,12.125))
	add_child(quarry9_site)
	var last_transmission_site := Node3D.new()
	last_transmission_site.name = "LastTransmissionCampaignSite"
	last_transmission_site.set_script(last_transmission_script)
	last_transmission_site.call("configure", self, campaign_progression, player)
	add_child(last_transmission_site)
	var ndovu_junction_site := Node3D.new()
	ndovu_junction_site.name = "NdovuJunctionCampaignSite"
	ndovu_junction_site.set_script(act_five_site_script)
	ndovu_junction_site.call("configure", self, campaign_progression, player, "M05A_NDOVU_JUNCTION", "NdovuJunction", Vector2(23.125,13.125))
	add_child(ndovu_junction_site)
	var convoy_yard_site := Node3D.new()
	convoy_yard_site.name = "NdovuSolisConvoyCampaignSite"
	convoy_yard_site.set_script(act_five_site_script)
	convoy_yard_site.call("configure", self, campaign_progression, player, "M05B_FUEL_FOR_THE_FIRE", "NdovuSolisConvoyYard", Vector2(21.125,17.125))
	add_child(convoy_yard_site)
	var deployment_terminal := Node3D.new()
	deployment_terminal.name = "KaloCampaignDeploymentTerminal"
	deployment_terminal.position = player.position + Vector3(0.0, 0.0, 3.0)
	deployment_terminal.set_script(terminal_script)
	deployment_terminal.call(
		"configure",
		self,
		campaign_progression,
		player,
		atoll_site.call("get_landing_world_position"),
		-atan2(65.0, 95.0)
	)
	add_child(deployment_terminal)
	if not bool(deployment_terminal.call(
		"register_route",
		"M01B_BANDARI_CROSSING",
		bandari_site.call("get_deployment_world_position"),
		bandari_site.call("get_deployment_yaw"),
		bandari_site
	)):
		push_error("Bandari campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M01C_GREEN_FRONT",
		green_front_site.call("get_deployment_world_position"),
		green_front_site.call("get_deployment_yaw"),
		green_front_site
	)):
		push_error("Green Front campaign route could not be registered at the Kalo deployment terminal.")

	if not bool(deployment_terminal.call(
		"register_route",
		"M02_CANOPY_FIRE",
		tembwe_site.call("get_deployment_world_position"),
		tembwe_site.call("get_deployment_yaw"),
		tembwe_site
	)):
		push_error("Tembwe campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M02A_ASH_LINE",
		ash_line_site.call("get_deployment_world_position"),
		ash_line_site.call("get_deployment_yaw"),
		ash_line_site
	)):
		push_error("Ash Line campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M02B_BROKEN_BADGE",
		chain_of_custody_site.call("get_deployment_world_position"),
		chain_of_custody_site.call("get_deployment_yaw"),
		chain_of_custody_site
	)):
		push_error("Chain of Custody campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M03_FATHERS_LEDGER",
		ghost_2021_site.call("get_deployment_world_position"),
		ghost_2021_site.call("get_deployment_yaw"),
		ghost_2021_site
	)):
		push_error("Ghost of 2021 campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M03A_THE_WITNESS",
		name_in_dust_site.call("get_deployment_world_position"),
		name_in_dust_site.call("get_deployment_yaw"),
		name_in_dust_site
	)):
		push_error("A Name in the Dust campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M03B_STATION_FOUR",
		station_four_site.call("get_deployment_world_position"),
		station_four_site.call("get_deployment_yaw"),
		station_four_site
	)):
		push_error("Old Growth campaign route could not be registered at the Kalo deployment terminal.")
	if not bool(deployment_terminal.call(
		"register_route",
		"M04_SPLIT_FREQUENCY",
		hard_choice_site.call("get_deployment_world_position"),
		hard_choice_site.call("get_deployment_yaw"),
		hard_choice_site
	)):
		push_error("The Hard Choice campaign route could not be registered at the Kalo deployment terminal.")
	for route in [
		{"id":"M04A_MISSING_VOTES","site":paper_republic_site},
		{"id":"M04B_DEAD_CURRENT","site":kivo_ferry_site},
		{"id":"M04C_BELOW_THE_LEASE","site":quarry9_site},
		{"id":"M04D_THE_LAST_TRANSMISSION","site":last_transmission_site}
	]:
		var route_site: Node3D = route.site
		if not bool(deployment_terminal.call("register_route",str(route.id),route_site.call("get_deployment_world_position"),route_site.call("get_deployment_yaw"),route_site)):
			push_error("Campaign route could not be registered at Kalo terminal: " + str(route.id))
	for route in [
		{"id":"M05A_NDOVU_JUNCTION","site":ndovu_junction_site},
		{"id":"M05B_FUEL_FOR_THE_FIRE","site":convoy_yard_site}
	]:
		var route_site: Node3D = route.site
		if not bool(deployment_terminal.call("register_route",str(route.id),route_site.call("get_deployment_world_position"),route_site.call("get_deployment_yaw"),route_site)):
			push_error("Campaign route could not be registered at Kalo terminal: " + str(route.id))
	var hud := CanvasLayer.new()
	hud.name = "GameHUD"
	hud.set_script(hud_script)
	add_child(hud)
	hud.call("bind_player", player)
	hud.call("bind_weapon", player.get_node("WeaponController"))
	hud.call("bind_mission_director", director)
	hud.call("bind_campaign_progression", campaign_progression)

	var save_script := load("res://scripts/save_system.gd") as Script
	if save_script == null:
		push_error("Save system script could not be loaded.")
		return
	var save_system := Node.new()
	save_system.name = "SaveSystem"
	save_system.set_script(save_script)
	add_child(save_system)
	save_system.call("configure", player, player.get_node("WeaponController"), hostile, director, get_node_or_null("DayNightCycle"), get_node_or_null("WeatherSystem"), campaign_progression)
	hud.call("bind_save_system", save_system)
	print("Playable mission initialized: PERIMETER BREACH (1 hostile target). F5 saves, F9 loads; ESC pauses.")

func _build_civilian_population() -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	_civilian_npc_scene = load("res://scenes/civilian_npc.tscn") as PackedScene
	if player == null or _civilian_npc_scene == null:
		push_error("Civilian population could not find the player or NPC scene.")
		return
	_civilian_population_root = Node3D.new()
	_civilian_population_root.name = "StreamedCivilianPopulation"
	add_child(_civilian_population_root)
	var residents: Array[Dictionary] = [
		{"name": "Amina", "role": "Market trader", "offset": Vector3(-12.0, 0.0, -7.0), "color": Color(0.55, 0.24, 0.16)},
		{"name": "Tendai", "role": "Bus conductor", "offset": Vector3(11.0, 0.0, -10.0), "color": Color(0.18, 0.34, 0.48)},
		{"name": "Nia", "role": "University student", "offset": Vector3(-8.0, 0.0, 13.0), "color": Color(0.38, 0.25, 0.48)},
		{"name": "Baraka", "role": "Mechanic", "offset": Vector3(14.0, 0.0, 8.0), "color": Color(0.45, 0.38, 0.18)},
		{"name": "Zuri", "role": "Nurse", "offset": Vector3(-16.0, 0.0, 3.0), "color": Color(0.72, 0.72, 0.62)},
		{"name": "Kato", "role": "Taxi driver", "offset": Vector3(4.0, 0.0, -17.0), "color": Color(0.20, 0.40, 0.31)},
		{"name": "Imani", "role": "Journalist", "offset": Vector3(17.0, 0.0, -2.0), "color": Color(0.48, 0.22, 0.25)},
		{"name": "Sefu", "role": "Street vendor", "offset": Vector3(-4.0, 0.0, 18.0), "color": Color(0.52, 0.37, 0.22)}
	]
	_civilian_spawn_definitions.clear()
	for index in range(mini(CIVILIAN_NPC_COUNT, residents.size())):
		var resident: Dictionary = residents[index].duplicate(true)
		resident["world_position"] = player.global_position + resident["offset"]
		resident["wander_radius"] = 7.0 + float(index % 3) * 2.0
		resident["walk_speed"] = 0.9 + float(index % 4) * 0.12
		_civilian_spawn_definitions.append(resident)
	_update_civilian_population_streaming()
	print("Kalo City civilian population definitions registered: %d residents (distance streamed)." % _civilian_spawn_definitions.size())


func _update_civilian_population_streaming() -> void:
	if not is_instance_valid(_stream_player) or not is_instance_valid(_civilian_population_root) or _civilian_npc_scene == null:
		return
	var player_position := _stream_player.global_position
	var active_wanted: Dictionary = {}
	var radius_squared := CIVILIAN_STREAM_RADIUS_METRES * CIVILIAN_STREAM_RADIUS_METRES
	for resident in _civilian_spawn_definitions:
		var resident_name := str(resident["name"])
		var anchor: Vector3 = resident["world_position"]
		if player_position.distance_squared_to(anchor) <= radius_squared:
			active_wanted[resident_name] = resident
	for active_name in _active_civilians.keys():
		if not active_wanted.has(active_name):
			var distant_npc: Node = _active_civilians[active_name]
			_active_civilians.erase(active_name)
			if is_instance_valid(distant_npc):
				distant_npc.queue_free()
	for resident_name in active_wanted.keys():
		if _active_civilians.has(resident_name):
			continue
		var resident: Dictionary = active_wanted[resident_name]
		var npc := _civilian_npc_scene.instantiate() as CharacterBody3D
		if npc == null:
			push_error("Failed to instantiate civilian resident: " + str(resident_name))
			continue
		npc.name = "Civilian_" + str(resident_name)
		npc.position = resident["world_position"]
		npc.set("display_name", str(resident_name))
		npc.set("wander_radius", float(resident["wander_radius"]))
		npc.set("walk_speed", float(resident["walk_speed"]))
		npc.set("dialogue_lines", PackedStringArray([
			"I'm %s. I work as a %s here in Kalo." % [resident_name, resident["role"]],
			"Things have been uneasy around the perimeter. Please be careful.",
			"If you need news, supplies or directions, ask around the market."
		]))
		var visual := npc.get_node_or_null("Visual") as MeshInstance3D
		if visual != null:
			var material := StandardMaterial3D.new()
			material.albedo_color = resident["color"]
			material.roughness = 0.9
			visual.material_override = material
		_civilian_population_root.add_child(npc)
		_active_civilians[resident_name] = npc



func _spawn_kc_assassin() -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	var assassin_scene := load("res://scenes/assassin_kc.tscn") as PackedScene
	if player == null or assassin_scene == null:
		push_error("K.C. assassin could not find the player or assassin scene.")
		return
	var assassin := assassin_scene.instantiate() as CharacterBody3D
	assassin.name = "KC_Assassin"
	assassin.position = player.position + Vector3(-58.0, 0.0, 22.0)
	add_child(assassin)
	assassin.call("set_target", player)
	assassin.look_at(player.global_position, Vector3.UP)
	print("K.C. ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â The Silent Blade is stalking the perimeter.")
