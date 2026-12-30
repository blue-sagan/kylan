extends SceneTree

func _initialize() -> void:
    var builder_script := load("res://scripts/kivala_world_builder.gd")
    if builder_script == null:
        push_error("FAIL: Could not load world builder.")
        quit(1)
        return

    var builder: Node = builder_script.new()
    if not builder.has_method("_make_tree_mesh"):
        push_error("FAIL: Forest sprite mesh factory is missing.")
        builder.free()
        quit(1)
        return

    var mesh := builder.call("_make_tree_mesh") as QuadMesh
    if mesh == null:
        push_error("FAIL: Forest trees must use a billboard QuadMesh sprite.")
        builder.free()
        quit(1)
        return

    if not mesh.size.is_equal_approx(Vector2(4.0, 8.0)):
        push_error("FAIL: Tree sprite dimensions must be 4m by 8m.")
        builder.free()
        quit(1)
        return

    var material := mesh.material as StandardMaterial3D
    if material == null or material.albedo_texture == null:
        push_error("FAIL: Tree sprite material or texture is missing.")
        builder.free()
        quit(1)
        return

    if material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
        push_error("FAIL: Tree sprite material must support alpha transparency.")
        builder.free()
        quit(1)
        return

    if material.billboard_mode != BaseMaterial3D.BILLBOARD_ENABLED:
        push_error("FAIL: Tree sprites must billboard toward the camera.")
        builder.free()
        quit(1)
        return

    var texture_image := (material.albedo_texture as Texture2D).get_image()
    if texture_image == null or texture_image.get_size() != Vector2i(64, 128):
        push_error("FAIL: Tree sprite texture must be 64x128 pixels.")
        builder.free()
        quit(1)
        return

    if texture_image.get_pixel(0, 0).a > 0.01:
        push_error("FAIL: Tree sprite background must be transparent.")
        builder.free()
        quit(1)
        return

    if texture_image.get_pixel(32, 40).a < 0.9 or texture_image.get_pixel(32, 110).a < 0.9:
        push_error("FAIL: Tree sprite must contain both canopy and trunk pixels.")
        builder.free()
        quit(1)
        return

    builder.free()
    print("FOREST_SPRITE_TESTS=PASS")
    quit(0)
