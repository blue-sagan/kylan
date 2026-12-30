extends SceneTree

func _initialize() -> void:
    var builder_script := load("res://scripts/kivala_world_builder.gd") as Script
    assert(builder_script != null, "World builder script must load")
    var builder := builder_script.new() as Node3D
    assert(builder != null, "World builder instance must be created")
    assert(builder.has_method("_is_in_world_clearing"), "World builder must expose the clearing query")
    assert(bool(builder.call("_is_in_world_clearing", 15.375, 10.375)), "Hideout center must be inside the clearing")
    assert(bool(builder.call("_is_in_world_clearing", 15.44, 10.375)), "Point 65m from hideout center must remain cleared")
    assert(not bool(builder.call("_is_in_world_clearing", 15.46, 10.375)), "Point 85m from hideout center must remain populated")
    assert(not bool(builder.call("_is_in_world_clearing", 14.0, 10.375)), "Unrelated forest areas must remain populated")
    builder.free()
    print("WORLD_CLEARING_TESTS=PASS")
    quit(0)
