extends SceneTree

const SCENE_PATH := "res://scenes/assets/wildlife/african_elephant.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("African elephant gameplay scene must load")
		return
	var animal := packed.instantiate() as CharacterBody3D
	if animal == null:
		_fail("African elephant root must be CharacterBody3D")
		return
	root.add_child(animal)
	var collision := animal.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or collision.shape == null:
		_fail("African elephant must have a physics collision shape")
		return
	var navigation := animal.get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	if navigation == null:
		_fail("African elephant must have a NavigationAgent3D")
		return
	var model := animal.get_node_or_null("Model")
	if model == null:
		_fail("African elephant model instance must be integrated")
		return
	var lod_model := animal.get_node_or_null("LOD1")
	if lod_model == null:
		_fail("African elephant LOD1 model must be integrated")
		return
	var lod_meshes := lod_model.find_children("*", "GeometryInstance3D", true, false)
	if lod_meshes.is_empty():
		_fail("African elephant LOD1 must contain renderable meshes")
		return
	for lod_mesh in lod_meshes:
		if not is_equal_approx((lod_mesh as GeometryInstance3D).visibility_range_begin, 45.0):
			_fail("LOD1 must activate at the configured 45 metre range")
			return
	var full_meshes := model.find_children("*", "GeometryInstance3D", true, false)
	if full_meshes.is_empty():
		_fail("African elephant hero model must contain renderable meshes")
		return
	for full_mesh in full_meshes:
		if not is_equal_approx((full_mesh as GeometryInstance3D).visibility_range_end, 45.0):
			_fail("Hero model must switch to LOD1 at 45 metres")
			return
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or skeleton.get_bone_count() < 16:
		_fail("African elephant must import its 16-bone articulated rig")
		return
	var animation_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		_fail("African elephant must import its animation player")
		return
	var lod_animation_player := lod_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if lod_animation_player == null:
		_fail("LOD1 must retain its animation player")
		return
	for animation_name in ["Elephant_Idle", "Elephant_Walk"]:
		if not animation_player.has_animation(animation_name) or not lod_animation_player.has_animation(animation_name):
			_fail("Full and LOD1 models must both contain " + animation_name)
			return
	animation_player.play("Elephant_Walk")
	await process_frame
	if animation_player.current_animation != "Elephant_Walk":
		_fail("Walking animation must play in the integrated scene")
		return
	if not animal.has_method("react_to_threat"):
		_fail("Wildlife controller must expose a threat response")
		return
	animal.react_to_threat(Vector3(0.0, 0.0, 5.0))
	if animal.get_wildlife_state_name() != "flee":
		_fail("Threat response must transition the animal into flee state")
		return
	if navigation.target_position.z >= animal.global_position.z:
		_fail("Threat response must choose a destination away from the threat")
		return
	if animation_player.current_animation != "Elephant_Walk" or lod_animation_player.current_animation != "Elephant_Walk":
		_fail("Threat response must synchronize walking animation across both LODs")
		return
	print("PASS: African elephant scene, collision, navigation, 16-bone rig, dual-LOD animation, 45m LOD switching and flee response")
	quit(0)

func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
