extends SceneTree

func _initialize() -> void:
    var builder_script := load("res://scripts/kivala_world_builder.gd")
    if builder_script == null:
        push_error("FAIL: Could not load KivalaWorldBuilder.")
        quit(1)
        return

    var builder: Node = builder_script.new()
    if not builder.has_method("grid_cell_to_world"):
        push_error("FAIL: Grid-to-world coordinate helper is missing.")
        builder.free()
        quit(1)
        return

    var southwest: Vector3 = builder.call("grid_cell_to_world", 0, 0, 0.0)
    if not southwest.is_equal_approx(Vector3(-14875.0, 0.0, 14875.0)):
        push_error("FAIL: First raster cell does not map to the southwest world cell.")
        builder.free()
        quit(1)
        return

    var northeast: Vector3 = builder.call("grid_cell_to_world", 119, 119, 0.0)
    if not northeast.is_equal_approx(Vector3(14875.0, 0.0, -14875.0)):
        push_error("FAIL: Last raster cell does not map to the northeast world cell.")
        builder.free()
        quit(1)
        return

    builder.free()
    print("WORLD_COORDINATE_MAPPING_TESTS=PASS")
    quit(0)
