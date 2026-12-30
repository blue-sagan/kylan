extends SceneTree
func _initialize() -> void:
	var script := load("res://scripts/wildlife/wildlife_ungulate_controller.gd") as Script
	print("SCRIPT_LOADED=",script!=null)
	var scene := load("res://scenes/assets/wildlife/african_giraffe_vinish.tscn") as PackedScene
	var animal := scene.instantiate() as CharacterBody3D
	print("ANIMAL_TYPE=",animal.get_class()," SCRIPT=",animal.get_script()," HAS_HOME=",animal.has_method("set_home_position")," HAS_HERD=",animal.has_method("set_herd_leader")," HAS_UPDATE=",animal.has_method("_update_herd_follow"))
	var methods := animal.get_method_list().filter(func(m): return str(m.name).contains("herd") or str(m.name).contains("home"))
	print("ANIMAL_METHODS=",methods)
	animal.free()
	quit(0)
