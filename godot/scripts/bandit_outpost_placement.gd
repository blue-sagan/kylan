extends Node3D

const OUTPOST_SCENE: PackedScene = preload("res://scenes/assets/nderaforest_bandit_hideout.tscn")
const OUTPOST_MAP_KM := Vector2(15.375, 10.375)


func _ready() -> void:
    call_deferred("_place_outpost")


func _place_outpost() -> void:
    var world := get_parent()
    if world == null:
        push_warning("Ndera outpost placement has no world parent.")
        return
    var city_builder := world.get_node_or_null("KaloCity")
    if city_builder == null:
        push_warning("Ndera outpost placement could not find the Kalo city boundary data.")
        return
    if bool(city_builder.call("_is_inside_city", OUTPOST_MAP_KM)):
        push_error("Ndera outpost site unexpectedly falls inside Kalo City.")
        return

    var geography: Dictionary = world.get("geography")
    var landcover: Array = geography.get("landcover_raster", [])
    var forest_mask: Array = geography.get("forest_mask", [])
    var row := clampi(floori(OUTPOST_MAP_KM.y * 4.0), 0, 119)
    var col := clampi(floori(OUTPOST_MAP_KM.x * 4.0), 0, 119)
    if landcover.is_empty() or forest_mask.is_empty():
        push_warning("Ndera outpost placement has no geography rasters.")
        return
    if str(landcover[row][col]) != "dense_forest" or not bool(forest_mask[row][col]):
        push_error("Ndera outpost site is not in the validated dense-forest biome.")
        return

    var offset_x := OUTPOST_MAP_KM.x * 4.0 - float(col)
    var offset_y := OUTPOST_MAP_KM.y * 4.0 - float(row)
    var ground_height := float(world.call("_height_at_cell_offset", row, col, offset_x, offset_y))
    var world_position: Vector3 = world.call("_world_position", OUTPOST_MAP_KM.x, OUTPOST_MAP_KM.y, ground_height + 0.03)

    var outpost := OUTPOST_SCENE.instantiate() as Node3D
    if outpost == null:
        push_error("Ndera Forest hideout scene failed to instantiate.")
        return
    outpost.name = "NderaForest_BanditHideout"
    outpost.position = world_position
    add_child(outpost)
    print("Ndera Forest bandit hideout placed at map %s km, elevation %.1fm." % [str(OUTPOST_MAP_KM), ground_height])
