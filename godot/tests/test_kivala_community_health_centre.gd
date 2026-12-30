extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/kivala_community_health_centre.tscn") as PackedScene
	assert(packed != null, "Community health centre scene must load")
	var clinic := packed.instantiate() as Node3D
	assert(clinic != null, "Health centre root must be Node3D")
	root.add_child(clinic)
	await process_frame
	await physics_frame

	var visual := clinic.get_node_or_null("Visual")
	var collision := clinic.get_node_or_null("Collision") as StaticBody3D
	assert(visual != null, "LOD visual root must be present")
	assert(collision != null, "Health centre needs a static collision body")
	var lod0 := visual.get_node_or_null("LOD0")
	var lod1 := visual.get_node_or_null("LOD1")
	assert(lod0 != null and lod1 != null, "Health centre must include detailed and batched LOD scenes")
	var lod0_mesh_count := _count_meshes(lod0)
	var lod1_mesh_count := _count_meshes(lod1)
	var mesh_count := _count_meshes(visual)
	var material_count := _count_materials(visual)
	var collision_count := _count_shapes(collision)
	assert(lod0_mesh_count >= 210, "LOD0 must retain detailed architecture; got %d meshes" % lod0_mesh_count)
	assert(lod1_mesh_count <= 12, "LOD1 must batch distant architecture to 12 meshes or fewer; got %d" % lod1_mesh_count)
	assert(_first_mesh(lod0).visibility_range_end == 85.0, "LOD0 must stop rendering at the 85m transition")
	assert(_first_mesh(lod1).visibility_range_begin == 85.0, "LOD1 must begin rendering at the 85m transition")
	assert(mesh_count >= 220, "Health centre must include both detailed and batched representations; got %d meshes" % mesh_count)
	assert(material_count >= 8, "Health centre must import its distinct architectural materials; got %d" % material_count)
	assert(collision_count >= 14, "Health centre needs floor, exterior and interior collision; got %d" % collision_count)

	var space := root.world_3d.direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.8
	var entrance := PhysicsShapeQueryParameters3D.new()
	entrance.shape = capsule
	entrance.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -4.0))
	assert(space.intersect_shape(entrance, 32).is_empty(), "Main accessible entrance must remain walkable")

	var wall := PhysicsShapeQueryParameters3D.new()
	wall.shape = capsule
	wall.transform = Transform3D(Basis.IDENTITY, Vector3(-5.34, 1.25, -3.65))
	assert(not space.intersect_shape(wall, 32).is_empty(), "Exterior side wall must block player movement")

	var window := PhysicsShapeQueryParameters3D.new()
	window.shape = capsule
	window.transform = Transform3D(Basis.IDENTITY, Vector3(5.34, 1.5, -2.65))
	assert(space.intersect_shape(window, 32).is_empty(), "Side window opening must not be filled by a solid collision wall")

	print("KIVALA_HEALTH_CENTRE_TESTS=PASS LOD0=%d LOD1=%d total_meshes=%d materials=%d collision_shapes=%d transition=85m entrance_clear=1 wall_collision=1 window_opening=1" % [lod0_mesh_count, lod1_mesh_count, mesh_count, material_count, collision_count])
	clinic.queue_free()
	await process_frame
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total

func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null

func _count_shapes(node: Node) -> int:
	var total := 1 if node is CollisionShape3D else 0
	for child in node.get_children():
		total += _count_shapes(child)
	return total

func _count_materials(node: Node) -> int:
	var seen := {}
	_collect_materials(node, seen)
	return seen.size()

func _collect_materials(node: Node, seen: Dictionary) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for surface in range(node.mesh.get_surface_count()):
			var material: Material = node.get_active_material(surface)
			if material != null:
				seen[material.get_instance_id()] = true
	for child in node.get_children():
		_collect_materials(child, seen)
