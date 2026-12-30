extends Node3D

@onready var camera: Camera3D = $Camera3D
const OUTPUT_PATH := "C:/KYLAN/godot/assets/wildlife/large_mammals/african_elephant/african_elephant_cc0_godot_preview.png"

func _ready() -> void:
	camera.look_at(Vector3(0.0, 1.55, 0.0), Vector3.UP)
	var elephant := get_node_or_null("AfricanElephant") as CharacterBody3D
	if elephant != null:
		elephant.set_physics_process(false)
		var animation_player := elephant.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if animation_player != null and animation_player.has_animation("Elephant_Idle"):
			animation_player.play("Elephant_Idle")
	call_deferred("_capture_preview")


func _capture_preview() -> void:
	for _frame in range(8):
		await get_tree().process_frame
	var viewport_image := get_viewport().get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		push_error("Godot showcase viewport did not produce an image")
		get_tree().quit(1)
		return
	var error := viewport_image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save Godot elephant preview: " + str(error))
		get_tree().quit(1)
		return
	print("GODOT_ELEPHANT_PREVIEW_SAVED=" + OUTPUT_PATH)
	get_tree().quit(0)
