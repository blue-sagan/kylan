extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/assets/nderaforest_bandit_hideout.tscn") as PackedScene
    assert(packed != null, "Ndera Forest hideout scene must load")
    var outpost := packed.instantiate()
    root.add_child(outpost)
    await process_frame
    await physics_frame
    var visual := outpost.get_node_or_null("Visual")
    var lod1 := outpost.get_node_or_null("VisualLOD1")
    var collision := outpost.get_node_or_null("Collision") as StaticBody3D
    assert(visual != null, "Outpost LOD0 must exist")
    assert(lod1 != null, "Outpost LOD1 must exist")
    assert(_count_meshes(visual) >= 100, "Outpost should contain detailed mesh components")
    assert(_count_meshes(lod1) >= 1, "Outpost LOD1 must contain a mesh")
    assert(collision != null, "Outpost collision root must exist")
    assert(_count_shapes(collision) >= 21, "Outpost should have collision for shelters, tower, barricade and storage")

    var high_mesh := _first_mesh(visual)
    var low_mesh := _first_mesh(lod1)
    assert(high_mesh != null and is_equal_approx(high_mesh.visibility_range_end, 100.0), "Outpost LOD0 must switch out at 100m")
    assert(low_mesh != null and is_equal_approx(low_mesh.visibility_range_begin, 100.0), "Outpost LOD1 must switch in at 100m")
    assert(low_mesh != null and is_equal_approx(low_mesh.visibility_range_end, 2300.0), "Outpost LOD1 must hide beyond 2.3km")
    assert(_count_materials(visual) >= 8, "Outpost should import its PBR material set")

    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.8
    var space := root.world_3d.direct_space_state
    var entrance_query := PhysicsShapeQueryParameters3D.new()
    entrance_query.shape = capsule
    entrance_query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, 5.5))
    assert(space.intersect_shape(entrance_query, 16).is_empty(), "Hideout barricade must leave a clear central entrance")

    var barricade_query := PhysicsShapeQueryParameters3D.new()
    barricade_query.shape = capsule
    barricade_query.transform = Transform3D(Basis.IDENTITY, Vector3(-3.7, 1.45, 5.5))
    assert(not space.intersect_shape(barricade_query, 16).is_empty(), "Barricade beam collision must be present")

    print("NDERA_HIDEOUT_TESTS=PASS lod0_meshes=%d lod1_meshes=%d collision_shapes=%d" % [_count_meshes(visual), _count_meshes(lod1), _count_shapes(collision)])
    outpost.queue_free()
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
    var count := 1 if node is MeshInstance3D else 0
    for child in node.get_children():
        count += _count_meshes(child)
    return count

func _count_shapes(node: Node) -> int:
    var count := 1 if node is CollisionShape3D else 0
    for child in node.get_children():
        count += _count_shapes(child)
    return count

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
