extends RefCounted
class_name KylanCampaignMissionRegistry

const MISSION_DATA_PATH := "res://data/campaign_missions.json"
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
const REQUIRED_FIELDS := [
	"id", "title", "act", "act_title", "region_id", "region_label",
	"characters", "story", "objectives", "gameplay_tags", "outcomes",
	"prerequisite_mission_ids",
]

var _missions: Dictionary = {}
var _load_error := ""


func _init() -> void:
	_load_missions()


func _load_missions() -> void:
	_missions.clear()
	if not FileAccess.file_exists(MISSION_DATA_PATH):
		_load_error = "Campaign mission data file is missing: " + MISSION_DATA_PATH
		return
	var file := FileAccess.open(MISSION_DATA_PATH, FileAccess.READ)
	if file == null:
		_load_error = "Campaign mission data file could not be opened."
		return
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or typeof(parser.data) != TYPE_ARRAY:
		_load_error = "Campaign mission data must be a valid JSON array."
		return
	for raw_record in parser.data:
		if typeof(raw_record) != TYPE_DICTIONARY:
			_load_error = "Campaign mission data contains a non-dictionary record."
			_missions.clear()
			return
		var mission: Dictionary = raw_record
		var mission_id := str(mission.get("id", ""))
		if mission_id.is_empty() or _missions.has(mission_id):
			_load_error = "Campaign mission data contains an empty or duplicate ID."
			_missions.clear()
			return
		_missions[mission_id] = mission.duplicate(true)


func get_mission_ids() -> Array:
	return MISSION_IDS.duplicate()


func is_known_mission(mission_id: String) -> bool:
	return MISSION_IDS.has(mission_id) and _missions.has(mission_id)


func get_mission(mission_id: String) -> Dictionary:
	var mission: Variant = _missions.get(mission_id, null)
	if typeof(mission) != TYPE_DICTIONARY:
		return {}
	return (mission as Dictionary).duplicate(true)


func get_available_missions(completed_mission_ids: Array) -> Array[String]:
	var completed: Dictionary = {}
	for mission_id in completed_mission_ids:
		if typeof(mission_id) == TYPE_STRING and MISSION_IDS.has(mission_id):
			completed[mission_id] = true
	var available: Array[String] = []
	for mission_id in MISSION_IDS:
		if not _missions.has(mission_id) or completed.has(mission_id):
			continue
		var mission: Dictionary = _missions[mission_id]
		var prerequisites: Array = mission.get("prerequisite_mission_ids", [])
		var ready := true
		for prerequisite in prerequisites:
			if not completed.has(prerequisite):
				ready = false
				break
		if ready:
			available.append(mission_id)
	return available


func get_missions_for_act(act_number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mission_id in MISSION_IDS:
		if not _missions.has(mission_id):
			continue
		var mission: Dictionary = _missions[mission_id]
		if int(mission.get("act", -1)) == act_number:
			result.append(mission.duplicate(true))
	return result


func validate_registry() -> Dictionary:
	var issues: Array[String] = []
	if not _load_error.is_empty():
		issues.append(_load_error)
	var missing: Array[String] = []
	var unexpected: Array[String] = []
	for mission_id in MISSION_IDS:
		if not _missions.has(mission_id):
			missing.append(mission_id)
	for mission_id in _missions:
		if not MISSION_IDS.has(mission_id):
			unexpected.append(str(mission_id))
	for index in range(MISSION_IDS.size()):
		var mission_id: String = MISSION_IDS[index]
		if not _missions.has(mission_id):
			continue
		var mission: Dictionary = _missions[mission_id]
		for field in REQUIRED_FIELDS:
			if not mission.has(field):
				issues.append("%s is missing field %s." % [mission_id, field])
		if str(mission.get("id", "")) != mission_id:
			issues.append("%s has a mismatched record ID." % mission_id)
		if str(mission.get("title", "")).strip_edges().is_empty():
			issues.append("%s has no title." % mission_id)
		if int(mission.get("act", 0)) < 1 or int(mission.get("act", 0)) > 5:
			issues.append("%s has an invalid act number." % mission_id)
		for array_field in ["characters", "objectives", "gameplay_tags", "outcomes", "prerequisite_mission_ids"]:
			if typeof(mission.get(array_field)) != TYPE_ARRAY:
				issues.append("%s field %s must be an array." % [mission_id, array_field])
			elif array_field != "prerequisite_mission_ids" and (mission[array_field] as Array).is_empty():
				issues.append("%s field %s must not be empty." % [mission_id, array_field])
		for prerequisite in mission.get("prerequisite_mission_ids", []):
			if not MISSION_IDS.has(prerequisite):
				issues.append("%s references unknown prerequisite %s." % [mission_id, prerequisite])
			elif MISSION_IDS.find(prerequisite) >= index:
				issues.append("%s has a forward or cyclic prerequisite %s." % [mission_id, prerequisite])
	return {
		"valid": issues.is_empty() and missing.is_empty() and unexpected.is_empty(),
		"missing": missing,
		"unexpected": unexpected,
		"issues": issues,
		"mission_count": _missions.size(),
	}
