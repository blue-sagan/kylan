extends SceneTree

const SCENE_PATH := "res://scenes/assets/wildlife/african_lion_cc0.tscn"
const REQUIRED_ANIMATIONS := [
	"Lion_Attack", "Lion_Call", "Lion_Die", "Lion_Eat", "Lion_Hit",
	"Lion_Idle", "Lion_Jump", "Lion_LookAround", "Lion_Run", "Lion_Trot", "Lion_Walk"
]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("CC0 lion gameplay scene must load")
		return
	var lion := packed.instantiate() as CharacterBody3D
	if lion == null:
		_fail("CC0 lion root must be CharacterBody3D")
		return
	root.add_child(lion)
	await process_frame

	var collision := lion.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or collision.shape == null or lion.get_node_or_null("NavigationAgent3D") == null:
		_fail("CC0 lion must have collision and navigation resources")
		return
	var model := lion.get_node_or_null("Model")
	if model == null:
		_fail("CC0 animated GLB must be integrated as Model")
		return
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or skeleton.get_bone_count() != 24:
		_fail("CC0 lion must import its 24-bone skeleton")
		return
	var animation_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		_fail("CC0 lion GLB must import an AnimationPlayer")
		return
	for animation_name in REQUIRED_ANIMATIONS:
		if not animation_player.has_animation(animation_name):
			_fail("Missing imported animation: " + animation_name)
			return

	var hero_mesh := model.find_child("African Lion", true, false) as MeshInstance3D
	if hero_mesh == null or hero_mesh.mesh == null or hero_mesh.mesh.get_surface_count() == 0:
		_fail("Hero lion mesh must contain a renderable surface")
		return
	var hero_material := hero_mesh.mesh.surface_get_material(0) as StandardMaterial3D
	if hero_material == null or hero_material.albedo_texture == null or not hero_material.normal_enabled or hero_material.normal_texture == null or hero_material.roughness_texture == null:
		_fail("Lion PBR base-colour, normal and packed roughness textures must import")
		return

	var meshes := model.find_children("*", "GeometryInstance3D", true, false)
	if meshes.size() != 3:
		_fail("The lion GLB must expose exactly three skinned LOD meshes")
		return
	var lod_ranges := {}
	for node in meshes:
		var geometry := node as GeometryInstance3D
		lod_ranges[geometry.name] = [geometry.visibility_range_begin, geometry.visibility_range_end]
	if not lod_ranges.has("African Lion") or not lod_ranges.has("African Lion LOD1") or not lod_ranges.has("African Lion LOD2"):
		_fail("All three named lion LOD meshes must import")
		return
	if not is_equal_approx(lod_ranges["African Lion"][1], 40.0) or not is_equal_approx(lod_ranges["African Lion LOD1"][0], 40.0) or not is_equal_approx(lod_ranges["African Lion LOD1"][1], 95.0) or not is_equal_approx(lod_ranges["African Lion LOD2"][0], 95.0):
		_fail("Lion LOD ranges must be 0–40, 40–95 and 95+ metres")
		return

	animation_player.play("Lion_Walk")
	await process_frame
	if animation_player.current_animation != "Lion_Walk":
		_fail("Imported lion walking animation must play")
		return

	var attacks: Array[Node3D] = []
	lion.hunt_attack_requested.connect(func(target: Node3D) -> void: attacks.append(target))
	var distant_prey := Node3D.new()
	root.add_child(distant_prey)
	distant_prey.global_position = lion.global_position + Vector3(0.0, 0.0, 20.0)
	lion.start_hunt(distant_prey)
	if lion.get_wildlife_state_name() != "stalk" or animation_player.current_animation != "Lion_Walk":
		_fail("Lion must stalk distant prey")
		return
	var close_prey := Node3D.new()
	root.add_child(close_prey)
	close_prey.global_position = lion.global_position + Vector3(0.0, 0.0, 1.5)
	lion.start_hunt(close_prey)
	if attacks.size() != 1 or animation_player.current_animation != "Lion_Attack":
		_fail("Lion must emit an attack event and play attack animation at close range")
		return
	lion.react_to_threat(lion.global_position + Vector3(0.0, 0.0, 5.0))
	if lion.get_wildlife_state_name() != "flee" or animation_player.current_animation != "Lion_Run":
		_fail("Lion must enter flee state and run when threatened")
		return

	print("PASS: CC0 lion scene, 24-bone rig, 11 animations, PBR, 3 LODs, collision, navigation, stalking, attack event and threat response")
	lion.queue_free()
	distant_prey.queue_free()
	close_prey.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
