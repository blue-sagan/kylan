extends SceneTree

const SHOP_SCENE := "res://scenes/assets/rural_market_shop.tscn"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load(SHOP_SCENE) as PackedScene
    assert(packed != null, "Rural market shop PackedScene must load")
    var shop := packed.instantiate()
    assert(shop is Node3D, "Shop root must be Node3D")
    root.add_child(shop)
    await process_frame
    await physics_frame

    var visual := shop.get_node_or_null("Visual")
    assert(visual != null, "LOD0 GLB visual instance must exist")
    var mesh_count := _count_meshes(visual)
    assert(mesh_count >= 80, "Expected detailed LOD0 mesh components; got %d" % mesh_count)

    var lod1 := shop.get_node_or_null("VisualLOD1")
    assert(lod1 != null, "LOD1 GLB visual instance must exist")
    var lod1_mesh_count := _count_meshes(lod1)
    assert(lod1_mesh_count >= 1, "LOD1 must contain an optimized visual mesh")

    var high_mesh := _first_mesh(visual)
    var low_mesh := _first_mesh(lod1)
    assert(high_mesh != null and is_equal_approx(high_mesh.visibility_range_end, 85.0), "LOD0 must switch out at 85m")
    assert(low_mesh != null and is_equal_approx(low_mesh.visibility_range_begin, 85.0), "LOD1 must switch in at 85m")

    var collision := shop.get_node_or_null("Collision") as StaticBody3D
    assert(collision != null, "Shop must have StaticBody3D collision root")
    var collision_count := _count_collision_shapes(collision)
    assert(collision_count >= 16, "Expected 16 aligned building collision shapes; got %d" % collision_count)

    # A capsule at the front threshold must pass through the open central entrance.
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.8
    var space := root.world_3d.direct_space_state
    var entrance_query := PhysicsShapeQueryParameters3D.new()
    entrance_query.shape = capsule
    entrance_query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, 3.50))
    var entrance_hits := space.intersect_shape(entrance_query, 16)
    assert(entrance_hits.is_empty(), "Walk-in entrance must be collision-free")

    # The same capsule must collide with the rear wall.
    var wall_query := PhysicsShapeQueryParameters3D.new()
    wall_query.shape = capsule
    wall_query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, -3.48))
    var wall_hits := space.intersect_shape(wall_query, 16)
    assert(not wall_hits.is_empty(), "Rear wall collision must be present")

    var materials := _count_materials(visual)
    assert(materials >= 8, "Expected multi-material PBR asset; got %d" % materials)
    print("RURAL_MARKET_SHOP_TESTS=PASS lod0_meshes=%d lod1_meshes=%d collision_shapes=%d materials=%d lod_switch=85m entrance=clear wall=collidable" % [mesh_count, lod1_mesh_count, collision_count, materials])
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
    var total := 0
    if node is MeshInstance3D:
        total += 1
    for child in node.get_children():
        total += _count_meshes(child)
    return total

func _count_collision_shapes(node: Node) -> int:
    var total := 0
    if node is CollisionShape3D:
        total += 1
    for child in node.get_children():
        total += _count_collision_shapes(child)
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
