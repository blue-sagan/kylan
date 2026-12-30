extends Node3D

const ELEPHANT_SCENE: PackedScene = preload("res://scenes/assets/wildlife/african_elephant_cc0.tscn")
const LION_SCENE: PackedScene = preload("res://scenes/assets/wildlife/african_lion_cc0.tscn")
const GIRAFFE_SCENE: PackedScene = preload("res://scenes/assets/wildlife/african_giraffe_vinish.tscn")
const ZEBRA_SCENE: PackedScene = preload("res://scenes/assets/wildlife/plains_zebra_vinish.tscn")
const RHINO_SCENE: PackedScene = preload("res://scenes/assets/wildlife/white_rhinoceros_vinish.tscn")
const HIPPO_SCENE: PackedScene = preload("res://scenes/assets/wildlife/hippopotamus_vinish.tscn")
const CAMEL_SCENE: PackedScene = preload("res://scenes/assets/wildlife/dromedary_camel_vinish.tscn")
const DOG_SCENE: PackedScene = preload("res://scenes/assets/wildlife/domestic_dog_vinish.tscn")
const CAT_SCENE: PackedScene = preload("res://scenes/assets/wildlife/domestic_cat_vinish.tscn")
const SAVANNAH_ANCHOR_KM := Vector2(11.875, 8.125)
const LION_SAVANNAH_ANCHOR_KM := Vector2(15.125, 9.625)
const GIRAFFE_SAVANNAH_ANCHOR_KM := Vector2(11.825, 8.125)
const ZEBRA_SAVANNAH_ANCHOR_KM := Vector2(11.925, 8.125)
const RHINO_SAVANNAH_ANCHOR_KM := Vector2(11.875, 8.225)
const HIPPO_WETLAND_ANCHOR_KM := Vector2(18.375, 4.875)
const CAMEL_SCRUB_ANCHOR_KM := Vector2(15.625, 7.625)
const DOG_URBAN_ANCHOR_KM := Vector2(18.18, 15.16)
const CAT_URBAN_ANCHOR_KM := Vector2(18.25, 15.15)
const HABITAT_VALIDATION_RADIUS_CELLS := 1
const LION_HABITAT_VALIDATION_RADIUS_CELLS := 0
const FOOTPRINT_SAMPLE_OFFSET_METRES := 15.0
const LION_FOOTPRINT_SAMPLE_OFFSET_METRES := 10.0
const MAX_FOOTPRINT_HEIGHT_DELTA_METRES := 2.0


func _ready() -> void:
    call_deferred("_place_elephant")
    call_deferred("_place_lion")
    call_deferred("_place_giraffe")
    call_deferred("_place_zebra")
    call_deferred("_place_rhino")
    call_deferred("_place_hippo")
    call_deferred("_place_camel")
    call_deferred("_place_dog")
    call_deferred("_place_cat")


func _place_elephant() -> void:
    var world := get_parent()
    if world == null or not world.has_method("_height_at_cell_offset") or not world.has_method("_world_position"):
        push_warning("Savannah wildlife placement requires the Kivala world builder.")
        return

    var landcover: Array = world.get("landcover")
    if landcover.size() != 120:
        push_warning("Savannah wildlife placement skipped: landcover grid is unavailable.")
        return

    var map_x := SAVANNAH_ANCHOR_KM.x
    var map_y := SAVANNAH_ANCHOR_KM.y
    var col := floori(map_x * 4.0)
    var row := floori(map_y * 4.0)
    if not _is_savannah_habitat(landcover, row, col):
        push_warning("Savannah wildlife placement skipped: habitat anchor is no longer a continuous savannah patch.")
        return

    var center_height := _height_at_map_point(world, map_x, map_y)
    var minimum_height := center_height
    var maximum_height := center_height
    for offset_x in [-FOOTPRINT_SAMPLE_OFFSET_METRES, FOOTPRINT_SAMPLE_OFFSET_METRES]:
        for offset_z in [-FOOTPRINT_SAMPLE_OFFSET_METRES, FOOTPRINT_SAMPLE_OFFSET_METRES]:
            var sample_x := map_x + float(offset_x) / 1000.0
            var sample_y := map_y - float(offset_z) / 1000.0
            var sample_height := _height_at_map_point(world, sample_x, sample_y)
            minimum_height = minf(minimum_height, sample_height)
            maximum_height = maxf(maximum_height, sample_height)
    if maximum_height - minimum_height > MAX_FOOTPRINT_HEIGHT_DELTA_METRES:
        push_warning("Savannah wildlife placement skipped: selected habitat parcel exceeds the local slope limit.")
        return

    var ground_position: Vector3 = world.call("_world_position", map_x, map_y, center_height)
    var elephant := ELEPHANT_SCENE.instantiate() as CharacterBody3D
    if elephant == null:
        push_error("African savannah elephant scene failed to instantiate.")
        return

    elephant.name = "Kivala_Savannah_Elephant"
    elephant.position = ground_position
    elephant.add_to_group("wildlife_animals")
    elephant.add_to_group("world_stream_anchors")
    add_child(elephant)
    if elephant.has_method("set_home_position"):
        elephant.call("set_home_position", elephant.global_position)
    else:
        push_error("African elephant controller is missing set_home_position().")
        elephant.queue_free()
        return

    # Ask the world streamer to retain this one remote habitat chunk. The
    # player's normal 3x3 chunk radius remains unchanged.
    var player := world.get_node_or_null("Player") as Node3D
    if player != null:
        world.call("_update_terrain_streaming", player.global_position)

    print("African savannah elephant placed at map %.3f, %.3f km / world %s." % [
        map_x, map_y, str(elephant.global_position)
    ])


func _place_lion() -> void:
    var world := get_parent()
    if world == null or not world.has_method("_height_at_cell_offset") or not world.has_method("_world_position"):
        push_warning("Lion wildlife placement requires the Kivala world builder.")
        return

    var landcover: Array = world.get("landcover")
    if landcover.size() != 120:
        push_warning("Lion wildlife placement skipped: landcover grid is unavailable.")
        return

    var map_x := LION_SAVANNAH_ANCHOR_KM.x
    var map_y := LION_SAVANNAH_ANCHOR_KM.y
    var col := floori(map_x * 4.0)
    var row := floori(map_y * 4.0)
    for offset_y in range(-LION_HABITAT_VALIDATION_RADIUS_CELLS, LION_HABITAT_VALIDATION_RADIUS_CELLS + 1):
        for offset_x in range(-LION_HABITAT_VALIDATION_RADIUS_CELLS, LION_HABITAT_VALIDATION_RADIUS_CELLS + 1):
            var sample_row := row + offset_y
            var sample_col := col + offset_x
            if sample_row < 0 or sample_row >= 120 or sample_col < 0 or sample_col >= 120:
                push_warning("Lion wildlife placement skipped: habitat anchor is outside the world grid.")
                return
            if str(landcover[sample_row][sample_col]) != "savanna":
                push_warning("Lion wildlife placement skipped: selected habitat cell is no longer savannah.")
                return

    var center_height := _height_at_map_point(world, map_x, map_y)
    var minimum_height := center_height
    var maximum_height := center_height
    for offset_x in [-LION_FOOTPRINT_SAMPLE_OFFSET_METRES, LION_FOOTPRINT_SAMPLE_OFFSET_METRES]:
        for offset_z in [-LION_FOOTPRINT_SAMPLE_OFFSET_METRES, LION_FOOTPRINT_SAMPLE_OFFSET_METRES]:
            var sample_x := map_x + float(offset_x) / 1000.0
            var sample_y := map_y - float(offset_z) / 1000.0
            var sample_height := _height_at_map_point(world, sample_x, sample_y)
            minimum_height = minf(minimum_height, sample_height)
            maximum_height = maxf(maximum_height, sample_height)
    if maximum_height - minimum_height > MAX_FOOTPRINT_HEIGHT_DELTA_METRES:
        push_warning("Lion wildlife placement skipped: selected habitat parcel exceeds the local slope limit.")
        return

    var ground_position: Vector3 = world.call("_world_position", map_x, map_y, center_height)
    var lion := LION_SCENE.instantiate() as CharacterBody3D
    if lion == null:
        push_error("African savannah lion scene failed to instantiate.")
        return

    lion.name = "Kivala_Savannah_Lion"
    lion.position = ground_position
    lion.add_to_group("wildlife_animals")
    lion.add_to_group("world_stream_anchors")
    add_child(lion)
    if lion.has_method("set_home_position"):
        lion.call("set_home_position", lion.global_position)
    else:
        push_error("African lion controller is missing set_home_position().")
        lion.queue_free()
        return

    var player := world.get_node_or_null("Player") as Node3D
    if player != null:
        world.call("_update_terrain_streaming", player.global_position)

    print("African savannah lion placed at map %.3f, %.3f km / world %s." % [
        map_x, map_y, str(lion.global_position)
    ])


func _place_giraffe() -> void:
    var leader := _place_species(GIRAFFE_SCENE, "Kivala_Savannah_Giraffe_Lead", GIRAFFE_SAVANNAH_ANCHOR_KM, "savanna", 1, FOOTPRINT_SAMPLE_OFFSET_METRES)
    var follower := _place_species(GIRAFFE_SCENE, "Kivala_Savannah_Giraffe_Follower", Vector2(11.96, 8.20), "savanna", 1, FOOTPRINT_SAMPLE_OFFSET_METRES)
    if leader != null and follower != null:
        if follower.has_method("set_herd_leader"):
            follower.call("set_herd_leader", leader, Vector3(7.0, 0.0, -5.0))
        else:
            push_error("Giraffe follower controller is missing set_herd_leader().")


func _place_zebra() -> void:
    var leader := _place_species(ZEBRA_SCENE, "Kivala_Plains_Zebra_Lead", ZEBRA_SAVANNAH_ANCHOR_KM, "savanna", 1, FOOTPRINT_SAMPLE_OFFSET_METRES)
    var offsets := [
        { "anchor": Vector2(11.76, 8.04), "follow": Vector3(-6.0, 0.0, 4.0) },
        { "anchor": Vector2(11.96, 8.04), "follow": Vector3(6.0, 0.0, 4.0) },
        { "anchor": Vector2(11.76, 8.21), "follow": Vector3(-6.0, 0.0, -4.0) }
    ]
    if leader == null:
        return
    for i in range(offsets.size()):
        var follower := _place_species(ZEBRA_SCENE, "Kivala_Plains_Zebra_%02d" % (i + 1), offsets[i]["anchor"], "savanna", 1, FOOTPRINT_SAMPLE_OFFSET_METRES)
        if follower != null:
            if follower.has_method("set_herd_leader"):
                follower.call("set_herd_leader", leader, offsets[i]["follow"])
            else:
                push_error("Zebra follower controller is missing set_herd_leader().")


func _place_rhino() -> void:
    _place_species(RHINO_SCENE, "Kivala_African_Rhinoceros", RHINO_SAVANNAH_ANCHOR_KM, "savanna", 1, FOOTPRINT_SAMPLE_OFFSET_METRES)


func _place_hippo() -> void:
    var leader := _place_species(HIPPO_SCENE, "Kivala_Wetland_Hippopotamus_Lead", HIPPO_WETLAND_ANCHOR_KM, "wetland", 0, LION_FOOTPRINT_SAMPLE_OFFSET_METRES)
    var follower := _place_species(HIPPO_SCENE, "Kivala_Wetland_Hippopotamus_Follower", Vector2(18.625, 4.875), "wetland", 0, LION_FOOTPRINT_SAMPLE_OFFSET_METRES)
    if leader != null and follower != null:
        follower.call("set_herd_leader", leader, Vector3(5.0, 0.0, -3.0))


func _place_camel() -> void:
    var leader := _place_species(CAMEL_SCENE, "Kivala_Dromedary_Camel_Lead", CAMEL_SCRUB_ANCHOR_KM, "scrub", 0, LION_FOOTPRINT_SAMPLE_OFFSET_METRES)
    var follower := _place_species(CAMEL_SCENE, "Kivala_Dromedary_Camel_Follower", Vector2(15.875, 7.625), "scrub", 0, LION_FOOTPRINT_SAMPLE_OFFSET_METRES)
    if leader != null and follower != null:
        follower.call("set_herd_leader", leader, Vector3(5.0, 0.0, 3.0))


func _place_dog() -> void:
    _place_species(DOG_SCENE, "Kalo_Domestic_Dog", DOG_URBAN_ANCHOR_KM, "urban", 0, 5.0, "domestic_animals")


func _place_cat() -> void:
    _place_species(CAT_SCENE, "Kalo_Domestic_Cat", CAT_URBAN_ANCHOR_KM, "urban", 0, 5.0, "domestic_animals")


func _place_species(
    scene: PackedScene,
    animal_name: String,
    anchor_km: Vector2,
    required_biome: String,
    validation_radius_cells: int,
    footprint_sample_offset_metres: float,
    population_group: String = "wildlife_animals"
) -> CharacterBody3D:
    var world := get_parent()
    if world == null or not world.has_method("_height_at_cell_offset") or not world.has_method("_world_position"):
        push_warning("%s placement requires the Kivala world builder." % animal_name)
        return null

    var landcover: Array = world.get("landcover")
    if landcover.size() != 120:
        push_warning("%s placement skipped: landcover grid is unavailable." % animal_name)
        return null

    var map_x := anchor_km.x
    var map_y := anchor_km.y
    var cell_x := map_x * 4.0
    var cell_y := map_y * 4.0
    var col := floori(cell_x)
    var row := floori(cell_y)
    for offset_y in range(-validation_radius_cells, validation_radius_cells + 1):
        for offset_x in range(-validation_radius_cells, validation_radius_cells + 1):
            var sample_row := row + offset_y
            var sample_col := col + offset_x
            if sample_row < 0 or sample_row >= 120 or sample_col < 0 or sample_col >= 120:
                push_warning("%s placement skipped: habitat anchor is outside the world grid." % animal_name)
                return null
            var landcover_row: Array = landcover[sample_row]
            if str(landcover_row[sample_col]) != required_biome:
                push_warning("%s placement skipped: selected habitat is not continuous %s." % [animal_name, required_biome])
                return null

    var center_height := _height_at_map_point(world, map_x, map_y)
    var minimum_height := center_height
    var maximum_height := center_height
    for offset_x in [-footprint_sample_offset_metres, footprint_sample_offset_metres]:
        for offset_z in [-footprint_sample_offset_metres, footprint_sample_offset_metres]:
            var sample_x := map_x + float(offset_x) / 1000.0
            var sample_y := map_y - float(offset_z) / 1000.0
            var sample_height := _height_at_map_point(world, sample_x, sample_y)
            minimum_height = minf(minimum_height, sample_height)
            maximum_height = maxf(maximum_height, sample_height)
    if maximum_height - minimum_height > MAX_FOOTPRINT_HEIGHT_DELTA_METRES:
        push_warning("%s placement skipped: habitat parcel exceeds the local slope limit." % animal_name)
        return null

    var ground_position: Vector3 = world.call("_world_position", map_x, map_y, center_height)
    var animal := scene.instantiate() as CharacterBody3D
    if animal == null:
        push_error("%s scene failed to instantiate." % animal_name)
        return null

    animal.name = animal_name
    animal.position = ground_position
    animal.add_to_group(population_group)
    animal.add_to_group("world_stream_anchors")
    add_child(animal)
    if not animal.has_method("set_home_position"):
        push_error("%s controller is missing set_home_position()." % animal_name)
        animal.queue_free()
        return null
    animal.call("set_home_position", animal.global_position)

    var player := world.get_node_or_null("Player") as Node3D
    if player != null:
        world.call("_update_terrain_streaming", player.global_position)

    print("%s placed in %s at map %.3f, %.3f km / world %s." % [
        animal_name, required_biome, map_x, map_y, str(animal.global_position)
    ])
    return animal


func _is_savannah_habitat(landcover: Array, row: int, col: int) -> bool:
    for offset_y in range(-HABITAT_VALIDATION_RADIUS_CELLS, HABITAT_VALIDATION_RADIUS_CELLS + 1):
        for offset_x in range(-HABITAT_VALIDATION_RADIUS_CELLS, HABITAT_VALIDATION_RADIUS_CELLS + 1):
            var sample_row := row + offset_y
            var sample_col := col + offset_x
            if sample_row < 0 or sample_row >= 120 or sample_col < 0 or sample_col >= 120:
                return false
            var landcover_row: Array = landcover[sample_row]
            if str(landcover_row[sample_col]) != "savanna":
                return false
    return true


func _height_at_map_point(world: Node, map_x: float, map_y: float) -> float:
    var cell_x := map_x * 4.0
    var cell_y := map_y * 4.0
    var col := clampi(floori(cell_x), 0, 119)
    var row := clampi(floori(cell_y), 0, 119)
    return float(world.call(
        "_height_at_cell_offset",
        row,
        col,
        cell_x - float(col),
        cell_y - float(row)
    ))
