extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/kivala_regional_bus_terminal.tscn") as PackedScene
	assert(packed != null,"Regional bus terminal scene must load")
	var terminal := packed.instantiate() as Node3D
	assert(terminal != null,"Terminal root must be Node3D")
	root.add_child(terminal)
	await process_frame
	await physics_frame
	var visual := terminal.get_node_or_null("Visual")
	var collision := terminal.get_node_or_null("Collision") as StaticBody3D
	assert(visual != null and collision != null,"Terminal needs visual and static collision roots")
	var lod0 := visual.get_node_or_null("LOD0")
	var lod1 := visual.get_node_or_null("LOD1")
	assert(lod0 != null and lod1 != null,"Terminal needs LOD0 and LOD1")
	var count0 := _count_meshes(lod0)
	var count1 := _count_meshes(lod1)
	var shapes := _count_shapes(collision)
	assert(count0 >= 170,"Terminal LOD0 should retain structural detail; got %d" % count0)
	assert(count1 <= 10,"Terminal LOD1 must batch distant geometry; got %d" % count1)
	assert(_first_mesh(lod0).visibility_range_end == 120.0,"LOD0 transition must be 120m")
	assert(_first_mesh(lod1).visibility_range_begin == 120.0,"LOD1 transition must be 120m")
	assert(shapes >= 18,"Terminal needs hall, canopy and boarding-island collision; got %d" % shapes)
	var space := root.world_3d.direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius=.28
	capsule.height=1.8
	var bay := PhysicsShapeQueryParameters3D.new()
	bay.shape=capsule
	bay.transform=Transform3D(Basis.IDENTITY,Vector3(-12,1.6,1))
	assert(space.intersect_shape(bay,32).is_empty(),"Bus boarding lane must remain walkable")
	var column := PhysicsShapeQueryParameters3D.new()
	column.shape=capsule
	column.transform=Transform3D(Basis.IDENTITY,Vector3(-16,3.2,-4))
	assert(not space.intersect_shape(column,32).is_empty(),"Canopy column must block movement")
	print("KIVALA_BUS_TERMINAL_TESTS=PASS LOD0=%d LOD1=%d collision_shapes=%d transition=120m bus_lane_clear=1 column_collision=1" % [count0,count1,shapes])
	terminal.queue_free()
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
