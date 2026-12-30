extends Node3D

## One-shot visual QA capture for the African elephant showcase scene.
func _ready() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var output_path := ProjectSettings.globalize_path("res://assets/wildlife/large_mammals/african_elephant/african_elephant_godot_preview.png")
	var error := image.save_png(output_path)
	print("GODOT_ELEPHANT_PREVIEW_PATH=", output_path)
	print("GODOT_ELEPHANT_PREVIEW_SIZE=", image.get_width(), "x", image.get_height())
	print("GODOT_ELEPHANT_PREVIEW_SAVE_ERROR=", error)
	get_tree().quit()
