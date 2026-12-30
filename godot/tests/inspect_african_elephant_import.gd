extends SceneTree

func _initialize() -> void:
	var packed := load("res://assets/wildlife/large_mammals/african_elephant/african_elephant.glb") as PackedScene
	if packed == null:
		push_error("African elephant GLB did not import as PackedScene")
		quit(1)
		return
	var instance := packed.instantiate()
	root.add_child(instance)
	print("=== ELEPHANT IMPORT TREE ===")
	instance.print_tree_pretty()
	var players := instance.find_children("*", "AnimationPlayer", true, false)
	for player_node in players:
		var player := player_node as AnimationPlayer
		print("ANIMATION_PLAYER=", player.get_path())
		print("ANIMATIONS=", player.get_animation_list())
		for anim_name in player.get_animation_list():
			var anim := player.get_animation(anim_name)
			print("ANIMATION=", anim_name, " LENGTH=", anim.length, " TRACKS=", anim.get_track_count())
	var skeletons := instance.find_children("*", "Skeleton3D", true, false)
	for skeleton_node in skeletons:
		var skeleton := skeleton_node as Skeleton3D
		print("SKELETON=", skeleton.get_path(), " BONES=", skeleton.get_bone_count())
		for i in range(skeleton.get_bone_count()):
			print("BONE=", skeleton.get_bone_name(i))
	instance.queue_free()
	quit(0)
