extends SceneTree

class MockWorld:
    extends Node3D
    var elevation: Array = []
    func _height_at_cell_offset(_row: int, _col: int, _x: float, _y: float) -> float:
        return 48.0
    func _world_position(map_x: float, map_y: float, height: float) -> Vector3:
        return Vector3(map_x * 1000.0 - 15000.0, height, 15000.0 - map_y * 1000.0)

class MockCityBuilder:
    extends Node3D
    var _building_transforms: Array[Transform3D] = []
    var _road_transforms: Array[Transform3D] = []
    func _is_inside_city(_point: Vector2) -> bool:
        return true

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main_scene := load("res://scenes/main.tscn") as PackedScene
    assert(main_scene != null, "Main world scene must load with the asset placement node")

    var shop_scene := load("res://scenes/assets/rural_market_shop.tscn") as PackedScene
    assert(shop_scene != null, "Reusable rural market shop scene must load")

    var world := MockWorld.new()
    world.elevation.resize(121)
    root.add_child(world)

    var city := MockCityBuilder.new()
    city.name = "KaloCity"
    world.add_child(city)

    var placement := Node3D.new()
    placement.name = "RuralMarketShopPlacement"
    placement.set_script(load("res://scripts/rural_market_shop_placement.gd"))
    world.add_child(placement)

    await process_frame
    await process_frame

    var placed := placement.get_node_or_null("Kalo_RuralMarketShop") as Node3D
    assert(placed != null, "Placement script must instantiate the shop in an available city parcel")
    assert(placed.get_node_or_null("Visual") != null, "Placed shop must include its GLB visual")
    assert(placed.get_node_or_null("Collision") is StaticBody3D, "Placed shop must include collision")

    print("RURAL_MARKET_SHOP_PLACEMENT_TESTS=PASS main_scene=loadable world_placement=instantiated")
    quit(0)
