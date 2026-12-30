extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var full := _measure("res://assets/wildlife/large_mammals/african_elephant/african_elephant.glb")
	var lod := _measure("res://assets/wildlife/large_mammals/african_elephant/african_elephant_lod1.glb")
	print("FULL_TRIANGLES=", full.triangles, " MESHES=", full.meshes)
	print("LOD1_TRIANGLES=", lod.triangles, " MESHES=", lod.meshes)
	if full.triangles <= 0 or lod.triangles <= 0:
		push_error("Both full and LOD1 models must contain triangle geometry")
		quit(1)
		return
	if lod.triangles >= full.triangles:
		push_error("LOD1 must contain fewer triangles than the full-detail model")
		quit(1)
		return
	print("PASS: LOD1 geometry is lower density than the hero model")
	quit(0)

func _measure(path: String) -> Dictionary:
	var packed := load(path) as PackedScene
	if packed == null:
		return {"triangles": 0, "meshes": 0}
	var instance := packed.instantiate()
	root.add_child(instance)
	var total_triangles := 0
	var mesh_count := 0
	for node in instance.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		mesh_count += 1
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var arrays := mesh_instance.mesh.surface_get_arrays(surface)
			var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
			var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			if indices.size() > 0:
				total_triangles += indices.size() / 3
			else:
				total_triangles += vertices.size() / 3
	instance.queue_free()
	return {"triangles": total_triangles, "meshes": mesh_count}
