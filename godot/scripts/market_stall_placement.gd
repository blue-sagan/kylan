extends Node3D

const STALL_SCENE: PackedScene = preload("res://scenes/assets/kivala_market_stall.tscn")
const SEARCH_RADII_METERS := [14.0, 22.0, 30.0, 38.0, 46.0]
const SEARCH_ANGLES := 16


func _ready() -> void:
    call_deferred("_place_market_stall")


func _place_market_stall() -> void:
    var world := get_parent()
    if world == null:
        push_warning("Market stall placement has no world parent.")
        return

    var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
    if shop_placement == null:
        push_warning("Market stall placement could not find the rural shop placement node.")
        return

    var shop := shop_placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    if shop == null:
        await get_tree().process_frame
        shop = shop_placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    if shop == null:
        push_warning("Market stall placement skipped because the market shop was not placed.")
        return

    var city_builder := world.get_node_or_null("KaloCity")
    if city_builder == null:
        push_warning("Market stall placement could not find Kalo City.")
        return

    var selected_world_position := Vector3.ZERO
    var found := false
    for radius in SEARCH_RADII_METERS:
        for angle_index in range(SEARCH_ANGLES):
            var angle := TAU * float(angle_index) / float(SEARCH_ANGLES)
            var candidate := shop.global_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
            var map_x := (candidate.x + 15000.0) / 1000.0
            var map_y := (15000.0 - candidate.z) / 1000.0
            if map_x < 0.5 or map_x > 29.5 or map_y < 0.5 or map_y > 29.5:
                continue
            if not bool(city_builder.call("_is_inside_city", Vector2(map_x, map_y))):
                continue

            var col := clampi(floori(map_x * 4.0), 0, 119)
            var row := clampi(floori(map_y * 4.0), 0, 119)
            var offset_x := map_x * 4.0 - float(col)
            var offset_y := map_y * 4.0 - float(row)
            var ground := float(world.call("_height_at_cell_offset", row, col, offset_x, offset_y))
            var world_position: Vector3 = world.call("_world_position", map_x, map_y, ground + 0.03)
            if shop.global_position.distance_to(world_position) < 12.0:
                continue
            if not bool(shop_placement.call("_is_clear_of_city_geometry", city_builder, world_position)):
                continue
            selected_world_position = world_position
            found = true
            break
        if found:
            break

    if not found:
        push_warning("No clear parcel found for the Kalo fresh-produce market stall.")
        return

    var stall := STALL_SCENE.instantiate() as Node3D
    if stall == null:
        push_error("Kivala market stall scene failed to instantiate.")
        return
    stall.name = "Kalo_FreshProduceStall"
    stall.position = selected_world_position
    stall.rotation.y = deg_to_rad(0.0)
    add_child(stall)
    print("Kalo fresh-produce stall placed near the rural market shop at world %s." % str(selected_world_position))
