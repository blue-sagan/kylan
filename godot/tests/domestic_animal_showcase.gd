extends Node3D

const OUTPUT_PATH := "C:/KYLAN/godot/assets/wildlife/domestic_animals_godot_preview.png"

func _ready() -> void:
	for node_name in ["Camel", "Dog", "Cat"]:
		var animal := get_node_or_null(node_name) as CharacterBody3D
		if animal == null:
			continue
		animal.set_physics_process(false)
		var animation_player := animal.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if animation_player != null and animation_player.has_animation("Idle"):
			animation_player.play("Idle")
	$Camera3D.look_at(Vector3(0.0, 1.1, 0.0), Vector3.UP)
	call_deferred("_capture_preview")


func _capture_preview() -> void:
	for _frame in range(8):
		await get_tree().process_frame
	var viewport_image := get_viewport().get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		push_error("Domestic animal showcase viewport did not produce an image")
		get_tree().quit(1)
		return
	var error := viewport_image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save domestic animal preview: " + str(error))
		get_tree().quit(1)
		return
	print("GODOT_DOMESTIC_PREVIEW_SAVED=" + OUTPUT_PATH)
	get_tree().quit(0)
