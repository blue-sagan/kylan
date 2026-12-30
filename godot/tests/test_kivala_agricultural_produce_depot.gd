extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/kivala_agricultural_produce_depot.tscn") as PackedScene
	assert(packed != null, "Agricultural produce depot scene must load")
	var depot := packed.instantiate() as Node3D
	assert(depot != null, "Produce depot root must be Node3D")
	root.add_child(depot)
	await process_frame
	await physics_frame

	var visual := depot.get_node_or_null("Visual")
	var collision := depot.get_node_or_null("Collision") as StaticBody3D
	assert(visual != null and collision != null, "Depot needs visual and static collision roots")
	var lod0 := visual.get_node_or_null("LOD0")
	var lod1 := visual.get_node_or_null("LOD1")
	assert(lod0 != null and lod1 != null, "Depot needs detailed and batched LOD scenes")
	var lod0_count := _count_meshes(lod0)
	var lod1_count := _count_meshes(lod1)
	var collision_count := _count_shapes(collision)
	assert(lod0_count >= 365, "Depot LOD0 should retain warehouse and silo detail; got %d" % lod0_count)
	assert(lod1_count <= 10, "Depot LOD1 must batch distant geometry; got %d" % lod1_count)
	assert(_first_mesh(lod0).visibility_range_end == 110.0, "Depot LOD0 transition must be 110m")
	assert(_first_mesh(lod1).visibility_range_begin == 110.0, "Depot LOD1 transition must be 110m")
	assert(collision_count >= 16, "Depot needs warehouse, office, silo and dock collision; got %d" % collision_count)

	var space := root.world_3d.direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.8
	var loading_bay := PhysicsShapeQueryParameters3D.new()
	loading_bay.shape = capsule
	loading_bay.transform = Transform3D(Basis.IDENTITY, Vector3(-7.0, 2.5, -9.05))
	assert(space.intersect_shape(loading_bay, 32).is_empty(), "Left loading bay must remain open")
	var wall := PhysicsShapeQueryParameters3D.new()
	wall.shape = capsule
	wall.transform = Transform3D(Basis.IDENTITY, Vector3(14.05, 2.5, 0.0))
	assert(not space.intersect_shape(wall, 32).is_empty(), "Warehouse side wall must block player movement")

	print("KIVALA_PRODUCE_DEPOT_TESTS=PASS LOD0=%d LOD1=%d collision_shapes=%d transition=110m loading_bay_clear=1 wall_collision=1" % [lod0_count,lod1_count,collision_count])
	depot.queue_free()
	await process_frame
	quit(0)

func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:return node
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:return found
	return null

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():total += _count_meshes(child)
	return total

func _count_shapes(node: Node) -> int:
	var total := 1 if node is CollisionShape3D else 0
	for child in node.get_children():total += _count_shapes(child)
	return total
