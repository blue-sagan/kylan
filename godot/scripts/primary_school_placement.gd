extends Node3D

const SCHOOL_SCENE: PackedScene = preload("res://scenes/assets/kivala_community_primary_school.tscn")
const TARGET_MAP_KM := Vector2(17.85, 15.72)
const SEARCH_STEP_KM := 0.06
const SEARCH_ANGLES := 24
const MIN_OTHER_ASSET_CLEARANCE := 42.0

var placed_school: Node3D


func _ready() -> void:
	call_deferred("_place_school")


func _place_school() -> void:
	var world := get_parent()
	if world == null:
		push_warning("Primary school placement has no world parent.")
		return
	for _frame in range(180):
		var elevation: Array = world.get("elevation")
		if elevation.size() == 121 and world.get_node_or_null("KaloCity") != null:
			break
		await get_tree().process_frame

	var elevation: Array = world.get("elevation")
	var city_builder := world.get_node_or_null("KaloCity")
	if elevation.size() != 121 or city_builder == null:
		push_warning("Primary school placement skipped: Kalo terrain or city geometry did not initialize.")
		return

	var selected_map_point := Vector2(-1.0, -1.0)
	var selected_world_position := Vector3.ZERO
	var radius := 0.18
	while radius <= 1.55 and selected_map_point.x < 0.0:
		for angle_index in range(SEARCH_ANGLES):
			var angle := TAU * float(angle_index) / float(SEARCH_ANGLES)
			var candidate := TARGET_MAP_KM + Vector2(cos(angle), sin(angle)) * radius
			if candidate.x < 0.5 or candidate.x > 29.5 or candidate.y < 0.5 or candidate.y > 29.5:
				continue
			if not bool(city_builder.call("_is_inside_city", candidate)):
				continue
			var col := clampi(floori(candidate.x * 4.0), 0, 119)
			var row := clampi(floori(candidate.y * 4.0), 0, 119)
			var fx := candidate.x * 4.0 - float(col)
			var fy := candidate.y * 4.0 - float(row)
			var ground := float(world.call("_height_at_cell_offset", row, col, fx, fy))
			var world_position: Vector3 = world.call("_world_position", candidate.x, candidate.y, ground + 0.04)
			if not _clear_of_city_geometry(city_builder, world_position):
				continue
			if not _clear_of_existing_placements(world, world_position):
				continue
			selected_map_point = candidate
			selected_world_position = world_position
			break
		radius += SEARCH_STEP_KM

	if selected_map_point.x < 0.0:
		push_warning("Primary school placement found no safe Kalo parcel; reusable school scene remains available.")
		return
	placed_school = SCHOOL_SCENE.instantiate() as Node3D
	if placed_school == null:
		push_error("Kivala Community Primary School scene failed to instantiate.")
		return
	placed_school.name = "Kalo_CommunityPrimarySchool"
	add_child(placed_school)
	placed_school.global_position = selected_world_position
	print("Kivala Community Primary School placed in Kalo at map %.3f, %.3f km." % [selected_map_point.x, selected_map_point.y])


func _clear_of_city_geometry(city_builder: Node, world_position: Vector3) -> bool:
	var building_transforms: Array = city_builder.get("_building_transforms")
	for building_transform: Transform3D in building_transforms:
		var half_width := building_transform.basis.x.length() * 0.5
		var half_depth := building_transform.basis.z.length() * 0.5
		var clearance := sqrt(half_width * half_width + half_depth * half_depth) + 15.0
		var planar_distance := Vector2(building_transform.origin.x-world_position.x, building_transform.origin.z-world_position.z).length()
		if planar_distance < clearance:
			return false
	var road_transforms: Array = city_builder.get("_road_transforms")
	for road_transform: Transform3D in road_transforms:
		var local_position: Vector3 = road_transform.affine_inverse() * world_position
		var road_length := maxf(1.0, road_transform.basis.x.length())
		var road_width := maxf(1.0, road_transform.basis.z.length())
		if absf(local_position.x) < 0.5+18.0/road_length and absf(local_position.z) < 0.5+18.0/road_width:
			return false
	return true


func _clear_of_existing_placements(world: Node, world_position: Vector3) -> bool:
	for placement_name in ["RuralMarketShopPlacement", "MarketStallPlacement", "VehiclePlacement", "ExecutiveSUVPlacement", "BanditOutpostPlacement", "HealthCentrePlacement"]:
		var placement := world.get_node_or_null(placement_name)
		if placement == null:
			continue
		for child in placement.get_children():
			if child is Node3D and child.global_position.distance_to(world_position) < MIN_OTHER_ASSET_CLEARANCE:
				return false
	return true
