extends SceneTree

const MISSION_IDS := [
	"M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT",
	"M02_CANOPY_FIRE", "M02A_ASH_LINE", "M02B_BROKEN_BADGE",
	"M03_FATHERS_LEDGER", "M03A_THE_WITNESS", "M03B_STATION_FOUR",
	"M04_SPLIT_FREQUENCY", "M04A_MISSING_VOTES", "M04B_DEAD_CURRENT",
	"M04C_BELOW_THE_LEASE", "M04D_THE_LAST_TRANSMISSION",
	"M05A_NDOVU_JUNCTION", "M05B_FUEL_FOR_THE_FIRE", "M05C_SOLDIER_OATH",
	"M05D_LANDLORDS_WAR", "M05E_HEART_OF_THE_BASIN", "M05F_CITY_OF_VOICES",
	"M05G_THE_LAST_HEARING", "M05H_LONG_ROAD_HOME", "M05_DAM_RECKONING",
]

func _initialize() -> void:
	print("MISSION_REGISTRY_INITIALIZE=START")
	_run_test()

func _run_test() -> void:
	var script = load("res://scripts/campaign_mission_registry.gd")
	if script == null:
		push_error("FAIL: Campaign mission registry script must exist.")
		quit(1)
		return
	var registry = script.new()
	var ids: Array = registry.call("get_mission_ids")
	if ids != MISSION_IDS:
		push_error("FAIL: Campaign registry must expose all 23 stable mission IDs in canonical story order.")
		quit(1)
		return
	var seen: Dictionary = {}
	for index in range(MISSION_IDS.size()):
		var mission_id: String = MISSION_IDS[index]
		if seen.has(mission_id) or not bool(registry.call("is_known_mission", mission_id)):
			push_error("FAIL: Mission ID must be unique and recognised: " + mission_id)
			quit(1)
			return
		seen[mission_id] = true
		var mission: Dictionary = registry.call("get_mission", mission_id)
		if mission.is_empty() or str(mission.get("id", "")) != mission_id:
			push_error("FAIL: Campaign mission metadata is missing or mismatched: " + mission_id)
			quit(1)
			return
		for key in ["title", "act_title", "region_label", "characters", "story", "objectives", "gameplay_tags", "outcomes", "prerequisite_mission_ids"]:
			if not mission.has(key):
				push_error("FAIL: Mission metadata field " + key + " is missing for " + mission_id)
				quit(1)
				return
		if str(mission["title"]).is_empty() or str(mission["story"]).is_empty():
			push_error("FAIL: Mission title and story must not be empty: " + mission_id)
			quit(1)
			return
		if not mission["objectives"] is Array or mission["objectives"].is_empty():
			push_error("FAIL: Mission must contain at least one playable objective definition: " + mission_id)
			quit(1)
			return
		if not mission["characters"] is Array or mission["characters"].is_empty():
			push_error("FAIL: Mission must identify its canonical characters: " + mission_id)
			quit(1)
			return
		for prerequisite in mission["prerequisite_mission_ids"]:
			if not MISSION_IDS.has(prerequisite) or MISSION_IDS.find(prerequisite) >= index:
				push_error("FAIL: Mission prerequisites must reference earlier stable campaign IDs: " + mission_id)
				quit(1)
				return
	var m01: Dictionary = registry.call("get_mission", "M01_BLACKOUT_ATOLL")
	if str(m01.get("title", "")) != "Dead Signal" or not m01["prerequisite_mission_ids"].is_empty():
		push_error("FAIL: M01 title and no-prerequisite opening metadata are invalid.")
		quit(1)
		return
	var m01b: Dictionary = registry.call("get_mission", "M01B_BANDARI_CROSSING")
	if not m01b["prerequisite_mission_ids"].has("M01_BLACKOUT_ATOLL"):
		push_error("FAIL: M01B must follow M01 in the campaign sequence.")
		quit(1)
		return
	var available: Array = registry.call("get_available_missions", [])
	if available != ["M01_BLACKOUT_ATOLL"]:
		push_error("FAIL: A new campaign must expose only its opening mission.")
		quit(1)
		return
	available = registry.call("get_available_missions", ["M01_BLACKOUT_ATOLL"])
	if available != ["M01B_BANDARI_CROSSING"]:
		push_error("FAIL: Completing M01 must unlock M01B only.")
		quit(1)
		return
	var validation: Dictionary = registry.call("validate_registry")
	if not bool(validation.get("valid", false)):
		push_error("FAIL: Full campaign registry validation failed: " + str(validation))
		quit(1)
		return
	print("MISSION_REGISTRY_TESTS=PASS (23 complete mission records, canonical order, prerequisites, availability and registry validation)")
	quit(0)
