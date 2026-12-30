extends Node3D

const SHOP_SCENE: PackedScene = preload("res://scenes/assets/rural_market_shop.tscn")
const TARGET_MAP_KM := Vector2(18.125, 15.125)
const MAX_SEARCH_RADIUS_KM := 0.9
const SEARCH_RING_STEP_KM := 0.04
const SEARCH_ANGLES := 16

var placed_shop: Node3D


func _ready() -> void:
    # The world root loads geography and builds Kalo City in its own _ready().
    # Defer placement until that initialization has completed.
    call_deferred("_place_market_shop")


func _place_market_shop() -> void:
    var world := get_parent()
    if world == null:
        push_warning("Rural market shop placement has no world parent.")
        return

    var elevation: Array = world.get("elevation")
    if elevation.size() != 121:
        push_warning("Rural market shop placement deferred: world elevation is not ready.")
        return

    var city_builder := world.get_node_or_null("KaloCity")
    if city_builder == null:
        push_warning("Rural market shop placement could not find Kalo City.")
        return

    var selected_map_point := Vector2(-1.0, -1.0)
    var selected_world_position := Vector3.ZERO
    var radius := 0.10
    while radius <= MAX_SEARCH_RADIUS_KM and selected_map_point.x < 0.0:
        for angle_index in range(SEARCH_ANGLES):
            var angle := TAU * float(angle_index) / float(SEARCH_ANGLES)
            var candidate := TARGET_MAP_KM + Vector2(cos(angle), sin(angle)) * radius
            if candidate.x < 0.5 or candidate.x > 29.5 or candidate.y < 0.5 or candidate.y > 29.5:
                continue
            if not bool(city_builder.call("_is_inside_city", candidate)):
                continue
            var col := clampi(floori(candidate.x * 4.0), 0, 119)
            var row := clampi(floori(candidate.y * 4.0), 0, 119)
            var offset_x := candidate.x * 4.0 - float(col)
            var offset_y := candidate.y * 4.0 - float(row)
            var ground := float(world.call("_height_at_cell_offset", row, col, offset_x, offset_y))
            var world_position: Vector3 = world.call("_world_position", candidate.x, candidate.y, ground + 0.03)
            if _is_clear_of_city_geometry(city_builder, world_position):
                selected_map_point = candidate
                selected_world_position = world_position
                break
        radius += SEARCH_RING_STEP_KM

    if selected_map_point.x < 0.0:
        push_warning("Rural market shop placement found no safe open parcel inside Kalo City; asset remains available as a reusable scene.")
        return

    placed_shop = SHOP_SCENE.instantiate() as Node3D
    if placed_shop == null:
        push_error("Rural market shop scene failed to instantiate.")
        return
    placed_shop.name = "Kalo_RuralMarketShop"
    placed_shop.position = selected_world_position
    add_child(placed_shop)
    print("Kalo rural market shop placed at map %.3f, %.3f km / world %s." % [
        selected_map_point.x, selected_map_point.y, str(selected_world_position)
    ])


func _is_clear_of_city_geometry(city_builder: Node, world_position: Vector3) -> bool:
    var building_transforms: Array = city_builder.get("_building_transforms")
    for building_transform: Transform3D in building_transforms:
        var half_width := building_transform.basis.x.length() * 0.5
        var half_depth := building_transform.basis.z.length() * 0.5
        var clearance := maxf(half_width, half_depth) + 9.0
        var planar_distance := Vector2(
            building_transform.origin.x - world_position.x,
            building_transform.origin.z - world_position.z
        ).length()
        if planar_distance < clearance:
            return false

    var road_transforms: Array = city_builder.get("_road_transforms")
    for road_transform: Transform3D in road_transforms:
        var local_position: Vector3 = road_transform.affine_inverse() * world_position
        var road_length := maxf(1.0, road_transform.basis.x.length())
        var road_width := maxf(1.0, road_transform.basis.z.length())
        if absf(local_position.x) < 0.5 + 8.0 / road_length and absf(local_position.z) < 0.5 + 8.0 / road_width:
            return false
    return true
