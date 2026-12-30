extends Node3D

const VEHICLE_SCENE: PackedScene = preload("res://scenes/assets/kivala_utility_4x4.tscn")
const SEARCH_RADII_METRES := [24.0, 32.0, 40.0, 48.0, 56.0, 64.0, 72.0, 80.0]
const SEARCH_ANGLES := 16
const MIN_SHOP_CLEARANCE_METRES := 18.0
const MIN_STALL_CLEARANCE_METRES := 18.0
const MAX_FOOTPRINT_HEIGHT_DELTA_METRES := 0.8

var placed_vehicle: VehicleBody3D


func _ready() -> void:
    call_deferred("_place_vehicle")


func _place_vehicle() -> void:
    var world := get_parent()
    if world == null:
        push_warning("4x4 placement has no world parent.")
        return

    var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
    if shop_placement == null:
        push_warning("4x4 placement could not find the market shop placement component.")
        return

    var shop := shop_placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    if shop == null:
        await get_tree().process_frame
        shop = shop_placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    if shop == null:
        push_warning("4x4 placement skipped because the market shop is not ready.")
        return

    var stall_placement := world.get_node_or_null("MarketStallPlacement")
    var stall := stall_placement.get_node_or_null("Kalo_FreshProduceStall") as Node3D if stall_placement != null else null
    if stall == null:
        await get_tree().process_frame
        if stall_placement != null:
            stall = stall_placement.get_node_or_null("Kalo_FreshProduceStall") as Node3D

    var city_builder := world.get_node_or_null("KaloCity")
    if city_builder == null:
        push_warning("4x4 placement could not find Kalo City.")
        return

    for radius in SEARCH_RADII_METRES:
        for angle_index in range(SEARCH_ANGLES):
            var angle := TAU * float(angle_index) / float(SEARCH_ANGLES)
            var offset := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
            var candidate := shop.global_position + offset
            var map_x := (candidate.x + 15000.0) / 1000.0
            var map_y := (15000.0 - candidate.z) / 1000.0
            if map_x < 0.5 or map_x > 29.5 or map_y < 0.5 or map_y > 29.5:
                continue
            if not bool(city_builder.call("_is_inside_city", Vector2(map_x, map_y))):
                continue
            if shop.global_position.distance_to(candidate) < MIN_SHOP_CLEARANCE_METRES:
                continue
            if stall != null and stall.global_position.distance_to(candidate) < MIN_STALL_CLEARANCE_METRES:
                continue

            var ground_height := _ground_height_at_map_point(world, map_x, map_y)
            if is_nan(ground_height) or not _has_vehicle_footprint_clearance(world, map_x, map_y, ground_height):
                continue

            var world_position: Vector3 = world.call("_world_position", map_x, map_y, ground_height + 0.03)
            if not bool(shop_placement.call("_is_clear_of_city_geometry", city_builder, world_position)):
                continue

            var vehicle := VEHICLE_SCENE.instantiate() as VehicleBody3D
            if vehicle == null:
                push_error("Kivala Ranger 4x4 scene failed to instantiate.")
                return
            vehicle.name = "Kalo_KivalaRanger4x4"
            vehicle.position = world_position
            vehicle.rotation.y = angle
            add_child(vehicle)
            placed_vehicle = vehicle
            var repair_script := load("res://scripts/vehicle_repair_station.gd") as Script
            if repair_script != null:
                var repair_station := Node3D.new()
                repair_station.name = "Kalo_VehicleRepairStation"
                repair_station.set_script(repair_script)
                add_child(repair_station)
                repair_station.global_position = vehicle.global_position + vehicle.global_basis.x.normalized() * 4.8
                repair_station.global_rotation.y = vehicle.global_rotation.y
            else:
                push_error("Vehicle repair station script could not be loaded.")
            print("Kivala Ranger 4x4 parked at map %.3f, %.3f km / world %s." % [
                map_x, map_y, str(world_position)
            ])
            return

    push_warning("No safe, gently sloped parking parcel was found for the Kivala Ranger 4x4; the reusable vehicle scene remains available.")


func _ground_height_at_map_point(world: Node, map_x: float, map_y: float) -> float:
    var col := clampi(floori(map_x * 4.0), 0, 119)
    var row := clampi(floori(map_y * 4.0), 0, 119)
    var offset_x := map_x * 4.0 - float(col)
    var offset_y := map_y * 4.0 - float(row)
    return float(world.call("_height_at_cell_offset", row, col, offset_x, offset_y))


func _has_vehicle_footprint_clearance(world: Node, map_x: float, map_y: float, center_height: float) -> bool:
    var minimum_height := center_height
    var maximum_height := center_height
    for local_x in [-2.2, 2.2]:
        for local_z in [-2.2, 2.2]:
            var sample_map_x := map_x + float(local_x) / 1000.0
            var sample_map_y := map_y - float(local_z) / 1000.0
            var sample_height := _ground_height_at_map_point(world, sample_map_x, sample_map_y)
            minimum_height = minf(minimum_height, sample_height)
            maximum_height = maxf(maximum_height, sample_height)
    return maximum_height - minimum_height <= MAX_FOOTPRINT_HEIGHT_DELTA_METRES
