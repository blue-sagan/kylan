extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/assets/kivala_market_stall.tscn") as PackedScene
    assert(packed != null, "Market stall scene must load")
    var stall := packed.instantiate()
    root.add_child(stall)
    await process_frame
    await physics_frame

    var visual := stall.get_node_or_null("Visual")
    var lod1 := stall.get_node_or_null("VisualLOD1")
    var collision := stall.get_node_or_null("Collision") as StaticBody3D
    assert(visual != null, "Market stall LOD0 must exist")
    assert(lod1 != null, "Market stall LOD1 must exist")
    assert(_count_meshes(visual) >= 80, "Market stall should contain detailed mesh components")
    assert(_count_meshes(lod1) >= 1, "Market stall LOD1 must contain a mesh")
    assert(collision != null, "Market stall collision root must exist")
    assert(_count_shapes(collision) >= 8, "Market stall needs collision for posts, counters and screen")

    var high_mesh := _first_mesh(visual)
    var low_mesh := _first_mesh(lod1)
    assert(high_mesh != null and is_equal_approx(high_mesh.visibility_range_end, 85.0), "Market stall LOD0 must switch out at 85m")
    assert(low_mesh != null and is_equal_approx(low_mesh.visibility_range_begin, 85.0), "Market stall LOD1 must switch in at 85m")

    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.8
    var space := root.world_3d.direct_space_state
    var entrance_query := PhysicsShapeQueryParameters3D.new()
    entrance_query.shape = capsule
    entrance_query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, 2.3))
    assert(space.intersect_shape(entrance_query, 16).is_empty(), "Market stall customer access must remain open")

    var post_query := PhysicsShapeQueryParameters3D.new()
    post_query.shape = capsule
    post_query.transform = Transform3D(Basis.IDENTITY, Vector3(-2.15, 1.6, 1.55))
    assert(not space.intersect_shape(post_query, 16).is_empty(), "Market stall support post collision must be present")

    var material_count := _count_materials(visual)
    assert(material_count >= 8, "Market stall needs textured PBR materials")
    print("KIVALA_MARKET_STALL_TESTS=PASS lod0_meshes=%d lod1_meshes=%d collision_shapes=%d materials=%d lod_switch=85m entrance=clear" % [_count_meshes(visual), _count_meshes(lod1), _count_shapes(collision), material_count])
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
