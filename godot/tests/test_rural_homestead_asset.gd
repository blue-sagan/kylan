extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/assets/rural_homestead.tscn") as PackedScene
    assert(packed != null, "Rural homestead scene must load")
    var home := packed.instantiate() as Node3D
    assert(home != null, "Rural homestead root must be Node3D")
    root.add_child(home)
    await process_frame
    await physics_frame

    var visual := home.get_node_or_null("Visual")
    var collision := home.get_node_or_null("Collision") as StaticBody3D
    assert(visual != null, "Rural homestead GLB visual must be present")
    assert(collision != null, "Rural homestead collision body must be present")
    var mesh_count := _count_meshes(visual)
    var collision_count := _count_shapes(collision)
    var material_count := _count_materials(visual)
    assert(mesh_count >= 70, "Rural homestead should retain its detailed meshes; got %d" % mesh_count)
    assert(collision_count >= 9, "Rural homestead needs floor, walls and partition collision; got %d" % collision_count)
    assert(material_count >= 8, "Rural homestead should import the shared PBR material library; got %d" % material_count)

    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.8
    var space := root.world_3d.direct_space_state
    for entrance_z in [-3.48, 3.48]:
        var entrance_query := PhysicsShapeQueryParameters3D.new()
        entrance_query.shape = capsule
        entrance_query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, entrance_z))
        var entrance_hits := space.intersect_shape(entrance_query, 16)
        assert(entrance_hits.is_empty(), "Central homestead doorway must remain collision-free at z=%s; colliders=%s" % [entrance_z, entrance_hits.map(func(hit: Dictionary) -> String: return str(hit.collider.name))])

    var wall_query := PhysicsShapeQueryParameters3D.new()
    wall_query.shape = capsule
    wall_query.transform = Transform3D(Basis.IDENTITY, Vector3(-3.98, 1.25, 0.0))
    assert(not space.intersect_shape(wall_query, 16).is_empty(), "Exterior wall must have collision")

    print("RURAL_HOMESTEAD_SCENE_TESTS=PASS meshes=%d collision_shapes=%d materials=%d front_and_rear_entrances=clear exterior_wall=collidable" % [mesh_count, collision_count, material_count])
    quit(0)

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
