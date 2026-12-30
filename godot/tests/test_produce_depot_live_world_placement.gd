extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null, "Main world scene must load")
	var world := main_scene.instantiate() as Node3D
	assert(world != null, "Main world must instantiate")
	root.add_child(world)
	var placement := world.get_node_or_null("ProduceDepotPlacement")
	assert(placement != null, "Main world must include produce depot placement")

	var depot: Node3D
	for _frame in range(360):
		await process_frame
		depot = placement.get_node_or_null("Kalo_AgriculturalProduceDepot") as Node3D
		if depot != null:break
	assert(depot != null, "Produce depot must be placed in live Kalo")
	assert(depot.get_node_or_null("Visual/LOD0") != null, "Depot must include detailed LOD0")
	assert(depot.get_node_or_null("Visual/LOD1") != null, "Depot must include batched LOD1")
	assert(depot.get_node_or_null("Collision") is StaticBody3D, "Depot must include compound collision")
	var city := world.get_node_or_null("KaloCity")
	assert(city != null, "Kalo City must exist")
	var map_point := Vector2((depot.global_position.x+15000.0)/1000.0,(15000.0-depot.global_position.z)/1000.0)
	assert(bool(city.call("_is_inside_city",map_point)), "Depot must be inside Kalo")
	var school_placement := world.get_node_or_null("PrimarySchoolPlacement")
	var school := school_placement.get_node_or_null("Kalo_CommunityPrimarySchool") if school_placement != null else null
	if school is Node3D:
		assert(depot.global_position.distance_to(school.global_position)>=50.0,"Depot must have safe clearance from school")
	print("KIVALA_PRODUCE_DEPOT_LIVE_PLACEMENT=PASS map=%.3f,%.3f LOD0=%d LOD1=%d" % [map_point.x,map_point.y,_count_meshes(depot.get_node("Visual/LOD0")),_count_meshes(depot.get_node("Visual/LOD1"))])
	world.queue_free()
	await process_frame
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():total += _count_meshes(child)
	return total
