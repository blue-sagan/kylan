extends SceneTree
func _initialize():
    var config = ConfigFile.new()
    var err = config.load("res://kylan.gdextension")
    print("CONFIG_LOAD_ERROR=", err)
    print("ENTRY_SYMBOL=", config.get_value("configuration", "entry_symbol", "MISSING"))
    print("COMPATIBILITY=", config.get_value("configuration", "compatibility_minimum", "MISSING"))
    print("DEBUG_LIBRARY=", config.get_value("libraries", "windows.debug.x86_64", "MISSING"))
    quit()
