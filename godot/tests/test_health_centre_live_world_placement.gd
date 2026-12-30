extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null, "Main world scene must load")
	var world := main_scene.instantiate() as Node3D
	assert(world != null, "Main world must instantiate")
	root.add_child(world)

	var placement := world.get_node_or_null("HealthCentrePlacement")
	assert(placement != null, "Main world must include health centre placement")
	var clinic: Node3D
	for _frame in range(240):
		await process_frame
		clinic = placement.get_node_or_null("Kalo_CommunityHealthCentre") as Node3D
		if clinic != null:
			break

	assert(clinic != null, "Community health centre must be placed inside live Kalo")
	assert(clinic.get_node_or_null("Visual") != null, "Placed health centre must include the GLB model")
	assert(clinic.get_node_or_null("Collision") is StaticBody3D, "Placed health centre must include collision")
	assert(_count_meshes(clinic.get_node("Visual")) >= 170, "Placed health centre must preserve the detailed model")
	var city := world.get_node_or_null("KaloCity")
	assert(city != null, "Kalo City must exist")
	var map_point := Vector2((clinic.global_position.x + 15000.0) / 1000.0, (15000.0 - clinic.global_position.z) / 1000.0)
	assert(bool(city.call("_is_inside_city", map_point)), "Health centre must be inside Kalo City")

	var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
	var shop := shop_placement.get_node_or_null("Kalo_RuralMarketShop") if shop_placement != null else null
	if shop is Node3D:
		assert(clinic.global_position.distance_to(shop.global_position) >= 26.0, "Health centre must not overlap the rural market shop")

	print("KIVALA_HEALTH_CENTRE_LIVE_PLACEMENT=PASS map=%.3f,%.3f meshes=%d" % [map_point.x, map_point.y, _count_meshes(clinic.get_node("Visual"))])
	world.queue_free()
	await process_frame
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total
