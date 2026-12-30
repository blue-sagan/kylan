extends SceneTree

func _initialize() -> void:
    var builder_script = load("res://scripts/kivala_world_builder.gd")
    if builder_script == null:
        push_error("Kivala world builder script did not load.")
        quit(1)
        return
    var builder = builder_script.new()
    if not builder.load_world_data():
        push_error("World builder rejected generated map data.")
        quit(1)
        return
    assert(builder.elevation.size() == 121)
    assert(builder.landcover.size() == 120)
    assert(builder.forest_mask.size() == 120)
    assert(builder.geography.get("mountains", []).size() == 2)
    assert(builder.geography.get("hills", []).size() == 32)
    assert(builder.geography.get("lakes", []).size() == 5)
    assert(builder.geography.get("rivers", []).size() == 5)
    var forest_cells := 0
    for row in builder.forest_mask:
        for cell in row:
            if cell:
                forest_cells += 1
    assert(forest_cells == 9792)
    print("KIVALA_WORLD_DATA_TESTS=PASS (dimensions, feature counts, 68% forest)")
    builder.free()
    quit(0)
