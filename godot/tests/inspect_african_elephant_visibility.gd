extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/assets/wildlife/african_elephant_showcase.tscn") as PackedScene
	if packed == null:
		push_error("Showcase scene failed to load")
		quit(1)
		return
	var showcase := packed.instantiate()
	root.add_child(showcase)
	await process_frame
	var camera := showcase.get_node_or_null("Camera3D") as Camera3D
	print("CAMERA_POSITION=", camera.global_position, " CAMERA_FORWARD=", -camera.global_basis.z, " CURRENT=", camera.current)
	var elephant := showcase.get_node_or_null("Elephant")
	print("ELEPHANT_ROOT=", elephant.global_position, " VISIBLE=", elephant.visible)
	for model_name in ["Model", "LOD1"]:
		var model := elephant.get_node_or_null(model_name)
		print("MODEL=", model_name, " POS=", model.global_position, " BASIS=", model.global_basis)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var visible_count := 0
		for node in meshes:
			var mesh_instance := node as MeshInstance3D
			var aabb := mesh_instance.get_aabb()
			if mesh_instance.is_visible_in_tree():
				visible_count += 1
			if visible_count <= 5:
				var material := mesh_instance.get_active_material(0)
				var material_info := "none"
				if material is StandardMaterial3D:
					material_info = "color=" + str(material.albedo_color) + " texture=" + str(material.albedo_texture) + " transparency=" + str(material.transparency) + " cull=" + str(material.cull_mode)
				print("MESH=", mesh_instance.name, " POS=", mesh_instance.global_position, " VISIBLE=", mesh_instance.is_visible_in_tree(), " RANGE=", mesh_instance.visibility_range_begin, "..", mesh_instance.visibility_range_end, " AABB=", aabb, " SURFACES=", mesh_instance.mesh.get_surface_count(), " MAT=", material_info, " BEHIND_CAMERA=", camera.is_position_behind(mesh_instance.global_position))
		print("MESH_COUNT=", meshes.size(), " VISIBLE_COUNT=", visible_count)
	quit(0)
