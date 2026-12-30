extends SceneTree
func _initialize() -> void:
	print("USER_DATA_DIR=",OS.get_user_data_dir())
	print("SAVE_PATH=",ProjectSettings.globalize_path("user://kylan_m01_mid_mission.json"))
	quit(0)
