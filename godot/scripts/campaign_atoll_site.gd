extends Node3D
class_name KylanAtollCampaignSite

const ATOLL_MAP_POSITION := Vector2(29.5, 9.5)
const ATOLL_WORLD_POSITION := Vector3(14500.0, 0.0, 5500.0)
const OUTER_RADIUS := 340.0
const LAGOON_RADIUS := 150.0
const RADIAL_SEGMENTS := 64
const RADIAL_SAMPLES := [150.0, 170.0, 190.0, 215.0, 240.0, 270.0, 305.0, 340.0]
const RADIAL_HEIGHTS := [0.6, 2.0, 5.0, 8.0, 10.0, 7.0, 3.0, 0.45]

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _relay_lights: Array[OmniLight3D] = []
var _archive_node: Node3D
var _is_active := false


func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y
	position = ATOLL_WORLD_POSITION


func _ready() -> void:
	name = "KylanAtollSite"
	visible = false
	_build_island()
	_build_lagoon_surface()
	_build_tropical_vegetation()
	_build_relay_structure()
	_build_generator_structure()
	_build_archive_structure()
	_build_extraction_dock()
	_build_objectives()
	_set_atoll_collisions_enabled(false)
	if is_instance_valid(_progression):
		if not _progression.is_connected("mission_started", _on_campaign_mission_started):
			_progression.connect("mission_started", _on_campaign_mission_started)
		if not _progression.is_connected("mission_completed", _on_campaign_mission_completed):
			_progression.connect("mission_completed", _on_campaign_mission_completed)
		if not _progression.is_connected("progression_changed", _sync_campaign_state):
			_progression.connect("progression_changed", _sync_campaign_state)
		_sync_campaign_state()


func get_landing_world_position() -> Vector3:
	return ATOLL_WORLD_POSITION + Vector3(-300.0, _height_at_radius(300.0) + 1.0, 0.0)


func get_relay_world_position() -> Vector3:
	return ATOLL_WORLD_POSITION + Vector3(-235.0, _height_at_radius(253.5) + 1.0, -95.0)


func get_island_radius() -> float:
	return OUTER_RADIUS


func get_lagoon_radius() -> float:
	return LAGOON_RADIUS


func _sync_campaign_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == "M01_BLACKOUT_ATOLL" and str(_progression.get("progression_state")) in ["active", "failed"]:
		_activate_atoll()
	else:
		_deactivate_atoll()


func _on_campaign_mission_started(mission_id: String) -> void:
	if mission_id == "M01_BLACKOUT_ATOLL":
		_activate_atoll()


func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != "M01_BLACKOUT_ATOLL":
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_atoll()


func _on_campaign_mission_completed(mission_id: String, _outcome_branch: String) -> void:
	if mission_id != "M01_BLACKOUT_ATOLL":
		return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0, _home_yaw, 0.0)
		_player.velocity = Vector3.ZERO
	_deactivate_atoll()
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city):
			city.call("update_streaming", _player.global_position, 1)
	print("Kylan Atoll extraction confirmed. Mainland return complete.")


func _activate_atoll() -> void:
	if _is_active:
		return
	_is_active = true
	visible = true
	_set_atoll_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)


func _deactivate_atoll() -> void:
	_is_active = false
	visible = false
	_set_atoll_collisions_enabled(false)
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)


func _set_atoll_collisions_enabled(enabled: bool) -> void:
	var terrain_body := get_node_or_null("AtollTerrainCollision") as StaticBody3D
	if terrain_body != null:
		terrain_body.collision_layer = 1 if enabled else 0
		terrain_body.collision_mask = 1 if enabled else 0
	for objective in get_tree().get_nodes_in_group("campaign_objectives"):
		if objective is Node and is_ancestor_of(objective as Node) and objective.has_method("set_interaction_enabled"):
			objective.call("set_interaction_enabled", enabled)


func _build_island() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring_index in range(RADIAL_SAMPLES.size() - 1):
		var inner_radius: float = RADIAL_SAMPLES[ring_index]
		var outer_radius: float = RADIAL_SAMPLES[ring_index + 1]
		var inner_height: float = RADIAL_HEIGHTS[ring_index]
		var outer_height: float = RADIAL_HEIGHTS[ring_index + 1]
		for segment in range(RADIAL_SEGMENTS):
			var angle0 := TAU * float(segment) / float(RADIAL_SEGMENTS)
			var angle1 := TAU * float(segment + 1) / float(RADIAL_SEGMENTS)
			var variation0 := _height_variation(angle0, ring_index)
			var variation1 := _height_variation(angle1, ring_index)
			var inner0 := Vector3(cos(angle0) * inner_radius, inner_height + variation0 * 0.55, sin(angle0) * inner_radius)
			var inner1 := Vector3(cos(angle1) * inner_radius, inner_height + variation1 * 0.55, sin(angle1) * inner_radius)
			var outer0 := Vector3(cos(angle0) * outer_radius, outer_height + variation0, sin(angle0) * outer_radius)
			var outer1 := Vector3(cos(angle1) * outer_radius, outer_height + variation1, sin(angle1) * outer_radius)
			var inner_color := _terrain_color(inner_height)
			var outer_color := _terrain_color(outer_height)
			# Keep both radial-band triangles counter-clockwise from above (+Y normals).
			_add_colored_vertex(surface, inner0, inner_color)
			_add_colored_vertex(surface, outer0, outer_color)
			_add_colored_vertex(surface, inner1, inner_color)
			_add_colored_vertex(surface, inner1, inner_color)
			_add_colored_vertex(surface, outer0, outer_color)
			_add_colored_vertex(surface, outer1, outer_color)
	surface.generate_normals()
	var mesh := surface.commit() as ArrayMesh
	if mesh == null:
		push_error("Kylan Atoll ring island mesh could not be generated.")
		return
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var island := MeshInstance3D.new()
	island.name = "AtollRingLand"
	island.mesh = mesh
	island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(island)
	var collision_body := StaticBody3D.new()
	collision_body.name = "AtollTerrainCollision"
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	collision_body.add_child(collision)
	add_child(collision_body)


func _build_lagoon_surface() -> void:
	var lagoon := MeshInstance3D.new()
	lagoon.name = "ShallowLagoon"
	var mesh := CylinderMesh.new()
	mesh.top_radius = LAGOON_RADIUS - 1.0
	mesh.bottom_radius = LAGOON_RADIUS - 1.0
	mesh.height = 0.12
	mesh.radial_segments = 64
	lagoon.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.39, 0.48)
	material.roughness = 0.17
	material.metallic = 0.08
	lagoon.material_override = material
	lagoon.position.y = 0.08
	lagoon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lagoon)


func _build_tropical_vegetation() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 6.2
	trunk_mesh.radial_segments = 8
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.38, 0.25, 0.14)
	trunk_material.roughness = 0.98
	trunk_mesh.material = trunk_material
	var frond_mesh := _create_palm_frond_mesh()
	var angles: Array[float] = [18.0, 55.0, 92.0, 132.0, 218.0, 258.0, 302.0, 344.0]
	var radii: Array[float] = [205.0, 226.0, 214.0, 246.0, 232.0, 212.0, 246.0, 222.0]
	for i in range(angles.size()):
		var angle := deg_to_rad(angles[i])
		var radius := radii[i]
		var palm := Node3D.new()
		palm.name = "AtollPalm_%02d" % i
		palm.position = Vector3(cos(angle) * radius, _height_at_radius(radius), sin(angle) * radius)
		palm.rotation.y = angle
		add_child(palm)
		var trunk := MeshInstance3D.new()
		trunk.name = "Trunk"
		trunk.mesh = trunk_mesh
		trunk.position.y = 3.1
		palm.add_child(trunk)
		var fronds := MeshInstance3D.new()
		fronds.name = "Fronds"
		fronds.mesh = frond_mesh
		fronds.position.y = 5.45
		fronds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		palm.add_child(fronds)


func _create_palm_frond_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color(0.07, 0.23, 0.07)
	var light := Color(0.30, 0.43, 0.13)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x)
		for j in range(7):
			var a := float(j) / 7.0
			var b := float(j + 1) / 7.0
			var c0 := direction * (0.25 + a * 5.9) + Vector3.UP * (0.15 + sin(a * PI) * 1.05 - a * 0.78)
			var c1 := direction * (0.25 + b * 5.9) + Vector3.UP * (0.15 + sin(b * PI) * 1.05 - b * 0.78)
			var w0 := 0.10 + sin((a + 0.08) * PI) * 0.17
			var w1 := 0.10 + sin((b + 0.08) * PI) * 0.17
			var left0 := c0 - side * w0
			var right0 := c0 + side * w0
			var left1 := c1 - side * w1
			var right1 := c1 + side * w1
			surface.set_color(dark.lerp(light, a)); surface.add_vertex(left0)
			surface.set_color(dark.lerp(light, a)); surface.add_vertex(right0)
			surface.set_color(dark.lerp(light, b)); surface.add_vertex(left1)
			surface.set_color(dark.lerp(light, a)); surface.add_vertex(right0)
			surface.set_color(dark.lerp(light, b)); surface.add_vertex(right1)
			surface.set_color(dark.lerp(light, b)); surface.add_vertex(left1)
	surface.generate_normals()
	var mesh := surface.commit() as ArrayMesh
	if mesh != null:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.95
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, material)
	return mesh


func _add_colored_vertex(surface: SurfaceTool, point: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(point)


func _height_variation(angle: float, ring_index: int) -> float:
	var strength := 0.55 if ring_index > 0 and ring_index < RADIAL_SAMPLES.size() - 2 else 0.18
	return (sin(angle * 3.0 + 0.65) * 0.65 + sin(angle * 7.0 - 1.1) * 0.35) * strength


func _terrain_color(height: float) -> Color:
	if height <= 2.2:
		return Color(0.76, 0.67, 0.46)
	if height <= 6.0:
		return Color(0.48, 0.47, 0.25)
	return Color(0.22, 0.34, 0.16)


func _height_at_radius(radius: float) -> float:
	for index in range(RADIAL_SAMPLES.size() - 1):
		if radius <= RADIAL_SAMPLES[index + 1]:
			var width: float = float(RADIAL_SAMPLES[index + 1]) - float(RADIAL_SAMPLES[index])
			var weight: float = clampf((radius - float(RADIAL_SAMPLES[index])) / width, 0.0, 1.0)
			return lerpf(RADIAL_HEIGHTS[index], RADIAL_HEIGHTS[index + 1], weight)
	return RADIAL_HEIGHTS[-1]


func _build_relay_structure() -> void:
	var tower := Node3D.new()
	tower.name = "CoastalRelayTower"
	tower.position = Vector3(-235.0, _height_at_radius(253.5), -95.0)
	add_child(tower)
	_add_box(tower, "RelayBase", Vector3(2.8, 2.2, 2.8), Vector3(0.0, 1.1, 0.0), Color(0.22, 0.25, 0.26))
	_add_cylinder(tower, "RelayMast", 0.11, 0.11, 17.0, Vector3(0.0, 9.6, 0.0), Color(0.42, 0.48, 0.49))
	_add_box(tower, "RelayCrossarm", Vector3(4.8, 0.16, 0.18), Vector3(0.0, 15.4, 0.0), Color(0.35, 0.4, 0.42))
	var beacon := OmniLight3D.new()
	beacon.name = "RelayBeacon"
	beacon.light_color = Color(1.0, 0.14, 0.07)
	beacon.light_energy = 1.8
	beacon.omni_range = 22.0
	beacon.shadow_enabled = false
	beacon.position = Vector3(0.0, 17.8, 0.0)
	beacon.visible = false
	tower.add_child(beacon)
	_relay_lights.append(beacon)
	var second_beacon := OmniLight3D.new()
	second_beacon.name = "RelayStatusBeacon"
	second_beacon.light_color = Color(0.16, 0.84, 0.42)
	second_beacon.light_energy = 0.9
	second_beacon.omni_range = 14.0
	second_beacon.shadow_enabled = false
	second_beacon.position = Vector3(0.0, 16.2, 0.0)
	second_beacon.visible = false
	tower.add_child(second_beacon)
	_relay_lights.append(second_beacon)


func _build_generator_structure() -> void:
	var shed := Node3D.new()
	shed.name = "RelayGeneratorShed"
	shed.position = Vector3(-185.0, _height_at_radius(244.0), -160.0)
	add_child(shed)
	_add_box(shed, "GeneratorCabinet", Vector3(3.2, 2.8, 2.2), Vector3(0.0, 1.4, 0.0), Color(0.23, 0.25, 0.23))
	_add_box(shed, "GeneratorRoof", Vector3(3.6, 0.18, 2.6), Vector3(0.0, 2.85, 0.0), Color(0.13, 0.15, 0.15))
	_add_box(shed, "GeneratorAccessPanel", Vector3(0.75, 1.0, 0.06), Vector3(0.0, 1.35, 1.14), Color(0.64, 0.43, 0.18))


func _build_archive_structure() -> void:
	_archive_node = Node3D.new()
	_archive_node.name = "EncryptedArchiveTerminal"
	_archive_node.position = Vector3(-270.0, _height_at_radius(281.5), -80.0)
	add_child(_archive_node)
	_add_box(_archive_node, "ArchiveConsole", Vector3(1.6, 1.5, 0.8), Vector3(0.0, 0.75, 0.0), Color(0.12, 0.18, 0.21))
	var screen := MeshInstance3D.new()
	screen.name = "EncryptedScreen"
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(1.2, 0.7, 0.06)
	screen.mesh = screen_mesh
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.015, 0.075, 0.095)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.02, 0.16, 0.21)
	screen_material.emission_energy_multiplier = 0.5
	screen.material_override = screen_material
	screen.position = Vector3(0.0, 1.55, -0.12)
	_archive_node.add_child(screen)


func _build_extraction_dock() -> void:
	var dock := Node3D.new()
	dock.name = "AtollExtractionPier"
	dock.position = Vector3(-300.0, _height_at_radius(300.0), 0.0)
	add_child(dock)
	for plank_index in range(7):
		var plank := MeshInstance3D.new()
		plank.name = "PierPlank_%02d" % plank_index
		var plank_mesh := BoxMesh.new()
		plank_mesh.size = Vector3(4.2, 0.18, 3.0)
		plank.mesh = plank_mesh
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.34, 0.22, 0.13)
		wood.roughness = 0.95
		plank.material_override = wood
		plank.position = Vector3(-float(plank_index) * 3.0, 0.7, 0.0)
		dock.add_child(plank)
	_build_extraction_skiff(dock)


func _build_extraction_skiff(dock: Node3D) -> void:
	var skiff := Node3D.new()
	skiff.name = "AtollExtractionSkiff"
	skiff.position = Vector3(-325.0, 0.45, 0.0)
	dock.add_child(skiff)
	var hull_surface := SurfaceTool.new()
	hull_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keel_bow := Vector3(-2.8, -0.42, 0.0)
	var keel_stern := Vector3(2.55, -0.42, 0.0)
	var bow_port := Vector3(-1.95, 0.25, -0.86)
	var bow_starboard := Vector3(-1.95, 0.25, 0.86)
	var stern_port := Vector3(2.35, 0.25, -0.98)
	var stern_starboard := Vector3(2.35, 0.25, 0.98)
	var hull_color := Color(0.13, 0.22, 0.23)
	for point in [keel_bow, bow_port, keel_stern, bow_port, stern_port, keel_stern, keel_bow, keel_stern, bow_starboard, bow_starboard, keel_stern, stern_starboard, keel_bow, bow_starboard, bow_port, keel_stern, stern_port, stern_starboard]:
		hull_surface.set_color(hull_color)
		hull_surface.add_vertex(point)
	hull_surface.generate_normals()
	var hull_mesh := hull_surface.commit() as ArrayMesh
	if hull_mesh != null:
		var hull_material := StandardMaterial3D.new()
		hull_material.vertex_color_use_as_albedo = true
		hull_material.roughness = 0.46
		hull_material.metallic = 0.12
		hull_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		hull_mesh.surface_set_material(0, hull_material)
		var hull := MeshInstance3D.new()
		hull.name = "Hull"
		hull.mesh = hull_mesh
		skiff.add_child(hull)
	_add_box(skiff, "ForwardBench", Vector3(1.1, 0.18, 1.25), Vector3(-0.65, 0.22, 0.0), Color(0.34, 0.23, 0.13))
	_add_box(skiff, "AftBench", Vector3(0.95, 0.18, 1.25), Vector3(1.55, 0.22, 0.0), Color(0.34, 0.23, 0.13))
	_add_box(skiff, "OutboardMotor", Vector3(0.48, 0.82, 0.42), Vector3(2.76, 0.12, 0.0), Color(0.17, 0.19, 0.20))
	_add_cylinder(skiff, "PropellerShaft", 0.045, 0.045, 0.72, Vector3(2.82, -0.43, 0.0), Color(0.48, 0.52, 0.54))


func _build_objectives() -> void:
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	if objective_script == null:
		push_error("Campaign objective interactable script could not be loaded.")
		return
	var objectives: Array[Dictionary] = [
		{"index": 0, "label": "Reach the relay area", "position": Vector3(-235.0, _height_at_radius(253.5), -95.0)},
		{"index": 1, "label": "restore enough local power to retrieve the stored message", "position": Vector3(-185.0, _height_at_radius(244.0), -160.0)},
		{"index": 2, "label": "recover Amina's encrypted fragment", "position": Vector3(-270.0, _height_at_radius(281.5), -80.0)},
		{"index": 3, "label": "escape the atoll and reach the mainland", "position": Vector3(-300.0, _height_at_radius(300.0), 0.0), "outcome": "default"},
	]
	for objective_data in objectives:
		var objective := Node3D.new()
		objective.name = "M01_Objective_%02d" % int(objective_data["index"])
		objective.set_script(objective_script)
		objective.call(
			"configure",
			_progression,
			"M01_BLACKOUT_ATOLL",
			int(objective_data["index"]),
			str(objective_data["label"]),
			str(objective_data.get("outcome", ""))
		)
		objective.position = objective_data["position"]
		add_child(objective)
		objective.connect("objective_completed", _on_atoll_objective_completed)


func _on_atoll_objective_completed(_mission_id: String, objective_index: int) -> void:
	if objective_index == 1:
		for relay_light in _relay_lights:
			relay_light.visible = true
		if is_instance_valid(_archive_node):
			var screen := _archive_node.get_node_or_null("EncryptedScreen") as MeshInstance3D
			if screen != null and screen.material_override is StandardMaterial3D:
				var material := (screen.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
				material.albedo_color = Color(0.06, 0.23, 0.15)
				material.emission = Color(0.08, 0.8, 0.32)
				material.emission_energy_multiplier = 1.4
				screen.material_override = material


func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	node.material_override = material
	node.position = local_position
	parent.add_child(node)
	return node


func _add_cylinder(parent: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.58
	material.roughness = 0.5
	node.material_override = material
	node.position = local_position
	parent.add_child(node)
	return node

