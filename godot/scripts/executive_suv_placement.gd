extends Node3D

const VEHICLE_SCENE: PackedScene = preload("res://scenes/assets/kivala_executive_suv.tscn")
const MIN_CLEARANCE_METRES := 7.5

var placed_vehicle: VehicleBody3D


func _ready() -> void:
	call_deferred("_place_vehicle")


func _place_vehicle() -> void:
	var world := get_parent()
	if world == null:
		push_warning("Executive SUV placement has no world parent.")
		return

	var base_placement := world.get_node_or_null("VehiclePlacement")
	if base_placement == null:
		push_warning("Executive SUV placement is waiting for the utility 4x4 placement component.")
		return

	for _attempt in range(8):
		var base_vehicle := base_placement.get_node_or_null("Kalo_KivalaRanger4x4") as VehicleBody3D
		if base_vehicle != null:
			var city_builder := world.get_node_or_null("KaloCity")
			if city_builder == null:
				push_warning("Executive SUV placement could not find Kalo City.")
				return

			var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
			var candidate := base_vehicle.global_position + base_vehicle.global_basis.x.normalized() * 8.0
			var map_x := (candidate.x + 15000.0) / 1000.0
			var map_y := (15000.0 - candidate.z) / 1000.0
			if map_x < 0.5 or map_x > 29.5 or map_y < 0.5 or map_y > 29.5:
				push_warning("Executive SUV placement candidate falls outside the playable map.")
				return
			if not bool(city_builder.call("_is_inside_city", Vector2(map_x, map_y))):
				push_warning("Executive SUV placement candidate is outside Kalo City.")
				return

			var row := clampi(floori(map_y * 4.0), 0, 119)
			var col := clampi(floori(map_x * 4.0), 0, 119)
			var fx := map_x * 4.0 - float(col)
			var fy := map_y * 4.0 - float(row)
			var ground_height := float(world.call("_height_at_cell_offset", row, col, fx, fy))
			if is_nan(ground_height) or is_inf(ground_height):
				push_warning("Executive SUV placement found invalid terrain height.")
				return

			var world_position: Vector3 = world.call("_world_position", map_x, map_y, ground_height + 0.03)
			if shop_placement != null and not bool(shop_placement.call("_is_clear_of_city_geometry", city_builder, world_position)):
				push_warning("Executive SUV placement candidate intersects Kalo City geometry.")
				return

			if base_vehicle.global_position.distance_to(world_position) < MIN_CLEARANCE_METRES:
				push_warning("Executive SUV placement candidate is too close to the utility 4x4.")
				return

			var vehicle := VEHICLE_SCENE.instantiate() as VehicleBody3D
			if vehicle == null:
				push_error("Kivala Executive SUV scene failed to instantiate.")
				return
			vehicle.name = "Kalo_KivalaExecutiveSUV"
			add_child(vehicle)
			vehicle.global_position = world_position
			vehicle.global_rotation.y = base_vehicle.global_rotation.y
			placed_vehicle = vehicle
			print("Kivala Executive LX parked in Kalo market district at map %.3f, %.3f km." % [map_x, map_y])
			return
		await get_tree().process_frame

	push_warning("Executive SUV placement skipped because the utility 4x4 did not finish placement.")
