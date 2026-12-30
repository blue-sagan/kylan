extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main_scene := load("res://scenes/main.tscn") as PackedScene
    assert(main_scene != null, "Main world scene must load")
    var world := main_scene.instantiate() as Node3D
    assert(world != null, "Main world scene must instantiate")
    root.add_child(world)

    await process_frame
    await process_frame
    await process_frame

    var player := world.get_node_or_null("Player")
    assert(player != null, "World builder must create the player")
    var city := world.get_node_or_null("KaloCity")
    assert(city != null, "World builder must create Kalo City")

    var shop_placement := world.get_node_or_null("RuralMarketShopPlacement")
    assert(shop_placement != null, "Main world must contain the shop placement component")
    var shop := shop_placement.get_node_or_null("Kalo_RuralMarketShop")
    assert(shop != null, "Rural market shop must be placed in the live Kalo world")
    assert(shop.get_node_or_null("Visual") != null, "Placed shop must include its GLB model")
    assert(shop.get_node_or_null("Collision") is StaticBody3D, "Placed shop must include collision")

    var stall_placement := world.get_node_or_null("MarketStallPlacement")
    assert(stall_placement != null, "Main world must contain the market stall placement component")
    var stall := stall_placement.get_node_or_null("Kalo_FreshProduceStall")
    assert(stall != null, "Fresh-produce stall must be placed in the live Kalo market")
    assert(stall.get_node_or_null("Visual") != null, "Placed stall must include its GLB model")
    assert(stall.get_node_or_null("Collision") is StaticBody3D, "Placed stall must include collision")
    assert(shop.global_position.distance_to(stall.global_position) >= 12.0, "Market stall must not overlap the shop")

    var outpost_placement := world.get_node_or_null("BanditOutpostPlacement")
    assert(outpost_placement != null, "Main world must contain the forest outpost placement component")
    var outpost := outpost_placement.get_node_or_null("NderaForest_BanditHideout")
    assert(outpost != null, "Ndera Forest hideout must be placed in the live world")
    assert(outpost.get_node_or_null("Visual") != null, "Placed outpost must include its GLB model")
    assert(outpost.get_node_or_null("Collision") is StaticBody3D, "Placed outpost must include collision")
    var outpost_map := Vector2((outpost.global_position.x + 15000.0) / 1000.0, (15000.0 - outpost.global_position.z) / 1000.0)
    assert(outpost_map.distance_to(Vector2(15.375, 10.375)) < 0.002, "Outpost must be placed at the validated Ndera forest site")
    assert(not bool(city.call("_is_inside_city", outpost_map)), "Forest hideout must be outside Kalo City")
    assert(bool(world.call("_is_in_world_clearing", outpost_map.x, outpost_map.y)), "Outpost site must be cleared of streamed trees and grass")

    print("KIVALA_LIVE_WORLD_ASSETS=PASS player=present city=present shop=placed stall=placed forest_outpost=placed")
    world.queue_free()
    await process_frame
    quit(0)
