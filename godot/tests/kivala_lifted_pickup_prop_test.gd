extends SceneTree

const SCENE_PATH := "res://scenes/assets/kivala_lifted_pickup_prop.tscn"

func _initialize() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		push_error("Lifted pickup prop scene failed to load.")
		quit(1)
		return
	var instance := packed.instantiate()
	if not instance is StaticBody3D:
		push_error("Lifted pickup root is not a StaticBody3D.")
		instance.free()
		quit(1)
		return
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	var collisions := instance.find_children("*", "CollisionShape3D", true, false)
	if meshes.is_empty() or collisions.size() != 1:
		push_error("Expected at least one pickup visual mesh and exactly one collision shape.")
		instance.free()
		quit(1)
		return
	var visual := meshes[0] as MeshInstance3D
	if visual.mesh == null or visual.mesh.get_aabb().size.length() < 1.0:
		push_error("Imported lifted pickup mesh is empty or has invalid bounds.")
		instance.free()
		quit(1)
		return
	print("KIVALA_LIFTED_PICKUP_PROP_PASS meshes=", meshes.size(), " collision_shapes=", collisions.size(), " bounds=", visual.mesh.get_aabb())
	instance.free()
	quit(0)
