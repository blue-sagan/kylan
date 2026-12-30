extends SceneTree

func _initialize() -> void:
	var packed := load("res://assets/wildlife/large_mammals/african_elephant/african_elephant_cc0_animated_lods.glb") as PackedScene
	assert(packed != null, "CC0 elephant GLB must import")
	var instance := packed.instantiate()
	root.add_child(instance)
	print("=== CC0 ELEPHANT IMPORT TREE ===")
	instance.print_tree_pretty()
	for node in instance.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		print("MESH=", mesh_node.name, " SURFACES=", mesh_node.mesh.get_surface_count())
		for surface in range(mesh_node.mesh.get_surface_count()):
			var material := mesh_node.mesh.surface_get_material(surface)
			print("MATERIAL=", material, " TYPE=", material.get_class() if material != null else "NULL")
			if material is BaseMaterial3D:
				print("  ALBEDO_TEXTURE=", (material as BaseMaterial3D).albedo_texture, " NORMAL_ENABLED=", (material as BaseMaterial3D).normal_enabled, " NORMAL_TEXTURE=", (material as BaseMaterial3D).normal_texture, " ROUGHNESS_TEXTURE=", (material as BaseMaterial3D).roughness_texture)
	for node in instance.find_children("*", "AnimationPlayer", true, false):
		print("ANIMATIONS=", (node as AnimationPlayer).get_animation_list())
	instance.queue_free()
	quit(0)
