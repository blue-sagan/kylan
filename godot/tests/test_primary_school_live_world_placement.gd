extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null, "Main world scene must load")
	var world := main_scene.instantiate() as Node3D
	assert(world != null, "Main world must instantiate")
	root.add_child(world)
	var placement := world.get_node_or_null("PrimarySchoolPlacement")
	assert(placement != null, "Main world must include primary school placement")

	var school: Node3D
	for _frame in range(300):
		await process_frame
		school = placement.get_node_or_null("Kalo_CommunityPrimarySchool") as Node3D
		if school != null:
			break
	assert(school != null, "Community primary school must be placed in live Kalo")
	assert(school.get_node_or_null("Visual/LOD0") != null, "Placed school must contain detailed LOD0")
	assert(school.get_node_or_null("Visual/LOD1") != null, "Placed school must contain batched LOD1")
	assert(school.get_node_or_null("Collision") is StaticBody3D, "Placed school must contain compound collision")
	var city := world.get_node_or_null("KaloCity")
	assert(city != null, "Kalo City must exist")
	var map_point := Vector2((school.global_position.x+15000.0)/1000.0,(15000.0-school.global_position.z)/1000.0)
	assert(bool(city.call("_is_inside_city",map_point)), "School must be inside Kalo")
	var clinic_placement := world.get_node_or_null("HealthCentrePlacement")
	var clinic := clinic_placement.get_node_or_null("Kalo_CommunityHealthCentre") if clinic_placement != null else null
	if clinic is Node3D:
		assert(school.global_position.distance_to(clinic.global_position)>=42.0,"School must have safe clearance from health centre")
	print("KIVALA_PRIMARY_SCHOOL_LIVE_PLACEMENT=PASS map=%.3f,%.3f LOD0=%d LOD1=%d" % [map_point.x,map_point.y,_count_meshes(school.get_node("Visual/LOD0")),_count_meshes(school.get_node("Visual/LOD1"))])
	world.queue_free()
	await process_frame
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total
