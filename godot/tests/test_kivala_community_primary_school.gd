extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/kivala_community_primary_school.tscn") as PackedScene
	assert(packed != null, "Primary school scene must load")
	var school := packed.instantiate() as Node3D
	assert(school != null, "Primary school root must be Node3D")
	root.add_child(school)
	await process_frame
	await physics_frame

	var visual := school.get_node_or_null("Visual")
	var collision := school.get_node_or_null("Collision") as StaticBody3D
	assert(visual != null and collision != null, "School needs visual and static collision roots")
	var lod0 := visual.get_node_or_null("LOD0")
	var lod1 := visual.get_node_or_null("LOD1")
	assert(lod0 != null and lod1 != null, "School needs both LOD levels")
	var lod0_count := _count_meshes(lod0)
	var lod1_count := _count_meshes(lod1)
	var collision_count := _count_shapes(collision)
	assert(lod0_count >= 430, "School LOD0 should retain detailed classrooms and compound; got %d" % lod0_count)
	assert(lod1_count <= 10, "School LOD1 must batch distant geometry; got %d" % lod1_count)
	assert(_first_mesh(lod0).visibility_range_end == 95.0, "School LOD0 transition must be 95m")
	assert(_first_mesh(lod1).visibility_range_begin == 95.0, "School LOD1 transition must be 95m")
	assert(collision_count >= 30, "School needs compound and classroom collision; got %d" % collision_count)

	var space := root.world_3d.direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.8
	var entrance := PhysicsShapeQueryParameters3D.new()
	entrance.shape = capsule
	entrance.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -4.05))
	assert(space.intersect_shape(entrance, 32).is_empty(), "Central classroom entrance must remain walkable")
	var wall := PhysicsShapeQueryParameters3D.new()
	wall.shape = capsule
	wall.transform = Transform3D(Basis.IDENTITY, Vector3(-12.55, 1.5, 0.0))
	assert(not space.intersect_shape(wall, 32).is_empty(), "School side wall must block player movement")

	print("KIVALA_PRIMARY_SCHOOL_TESTS=PASS LOD0=%d LOD1=%d collision_shapes=%d transition=95m classroom_entrance_clear=1 wall_collision=1" % [lod0_count, lod1_count, collision_count])
	school.queue_free()
	await process_frame
	quit(0)

func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total

func _count_shapes(node: Node) -> int:
	var total := 1 if node is CollisionShape3D else 0
	for child in node.get_children():
		total += _count_shapes(child)
	return total
