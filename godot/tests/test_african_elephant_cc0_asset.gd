extends SceneTree

const SCENE_PATH := "res://scenes/assets/wildlife/african_elephant_cc0.tscn"
const REQUIRED_ANIMATIONS := [
	"Elephant_Attack", "Elephant_Call", "Elephant_Die", "Elephant_Eat",
	"Elephant_Hit", "Elephant_Idle", "Elephant_Jump", "Elephant_LookAround",
	"Elephant_Run", "Elephant_Trot", "Elephant_Walk"
]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("CC0 elephant gameplay scene must load")
		return
	var animal := packed.instantiate() as CharacterBody3D
	if animal == null:
		_fail("CC0 elephant root must be CharacterBody3D")
		return
	root.add_child(animal)
	await process_frame

	var collision := animal.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or collision.shape == null:
		_fail("CC0 elephant must have a collision shape")
		return
	if animal.get_node_or_null("NavigationAgent3D") == null:
		_fail("CC0 elephant must have a NavigationAgent3D")
		return
	var model := animal.get_node_or_null("Model")
	if model == null:
		_fail("CC0 animated GLB must be integrated as Model")
		return

	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or skeleton.get_bone_count() != 24:
		_fail("CC0 elephant must import its 24-bone skeleton")
		return
	var animation_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		_fail("CC0 GLB must import an AnimationPlayer")
		return
	for animation_name in REQUIRED_ANIMATIONS:
		if not animation_player.has_animation(animation_name):
			_fail("Missing imported animation: " + animation_name)
			return

	var meshes := model.find_children("*", "GeometryInstance3D", true, false)
	if meshes.size() != 3:
		_fail("The GLB must expose exactly three skinned LOD meshes")
		return
	var hero_mesh := model.find_child("African Elephant", true, false) as MeshInstance3D
	if hero_mesh == null or hero_mesh.mesh == null or hero_mesh.mesh.get_surface_count() == 0:
		_fail("Hero elephant mesh must contain a renderable surface")
		return
	var hero_material := hero_mesh.mesh.surface_get_material(0) as StandardMaterial3D
	if hero_material == null or hero_material.albedo_texture == null:
		_fail("Hero elephant must import its PBR base-colour texture")
		return
	if not hero_material.normal_enabled or hero_material.normal_texture == null:
		_fail("Hero elephant must import its PBR normal map")
		return
	if hero_material.roughness_texture == null:
		_fail("Hero elephant must import its packed roughness map")
		return
	var lod_ranges := {}
	for node in meshes:
		var geometry := node as GeometryInstance3D
		lod_ranges[geometry.name] = [geometry.visibility_range_begin, geometry.visibility_range_end]
	if not lod_ranges.has("African Elephant") or not lod_ranges.has("African Elephant LOD1") or not lod_ranges.has("African Elephant LOD2"):
		_fail("All three named elephant LOD meshes must import")
		return
	if not is_equal_approx(lod_ranges["African Elephant"][1], 45.0):
		_fail("Hero mesh must end at 45 metres")
		return
	if not is_equal_approx(lod_ranges["African Elephant LOD1"][0], 45.0) or not is_equal_approx(lod_ranges["African Elephant LOD1"][1], 105.0):
		_fail("LOD1 must cover 45 to 105 metres")
		return
	if not is_equal_approx(lod_ranges["African Elephant LOD2"][0], 105.0):
		_fail("LOD2 must activate beyond 105 metres")
		return

	animation_player.play("Elephant_Walk")
	await process_frame
	if animation_player.current_animation != "Elephant_Walk":
		_fail("Imported walking animation must play")
		return
	if not animal.has_method("react_to_threat") or not animal.has_method("get_wildlife_state_name"):
		_fail("CC0 controller must expose threat response and state query")
		return
	animal.react_to_threat(Vector3(0.0, 0.0, 5.0))
	if animal.get_wildlife_state_name() != "flee":
		_fail("Threat response must switch to flee state")
		return
	if animation_player.current_animation != "Elephant_Run":
		_fail("Threat response must play the running animation")
		return

	print("PASS: CC0 elephant scene, 24-bone rig, 11 animations, 3 LODs, collision, navigation and threat response")
	animal.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
