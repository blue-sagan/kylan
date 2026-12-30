extends Node
class_name KylanCampaignProgression

signal mission_started(mission_id: String)
signal mission_completed(mission_id: String, outcome_branch: String)
signal mission_failed(mission_id: String, reason: String)
signal progression_changed
signal mission_updated(title: String, objective: String, state: String)

const SCHEMA_VERSION := 2
const VALID_STATES := ["idle", "active", "failed"]

var active_mission_id := ""
var current_objective_index := 0
var progression_state := "idle"
var completed_mission_ids: Array[String] = []
var mission_history: Array[Dictionary] = []
var has_return_location := false
var return_position := Vector3.ZERO
var return_yaw := 0.0
var mission_context: Dictionary = {}
var _registry: RefCounted


func _ready() -> void:
	if _registry == null:
		_registry = (load("res://scripts/campaign_mission_registry.gd") as Script).new()


func configure(registry: RefCounted = null) -> void:
	if registry != null:
		_registry = registry
	elif _registry == null:
		var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
		if registry_script != null:
			_registry = registry_script.new()


func set_return_location(position: Vector3, yaw: float) -> bool:
	if not _is_valid_world_position(position) or not is_finite(yaw) or absf(yaw) > 100.0:
		return false
	return_position = position
	return_yaw = yaw
	has_return_location = true
	progression_changed.emit()
	return true


func clear_return_location() -> void:
	has_return_location = false
	return_position = Vector3.ZERO
	return_yaw = 0.0
	progression_changed.emit()


func get_return_location() -> Dictionary:
	return {
		"valid": has_return_location,
		"position": return_position,
		"yaw": return_yaw,
	}


func record_mission_choice(mission_id: String, key: String, value: Variant) -> bool:
	if progression_state != "active" or active_mission_id != mission_id or _registry == null:
		return false
	if not bool(_registry.call("is_known_mission", mission_id)) or key.strip_edges().is_empty() or key.length() > 64:
		return false
	if not _is_valid_context_value(value):
		return false
	if not mission_context.has(mission_id):
		mission_context[mission_id] = {}
	var choices: Dictionary = mission_context[mission_id]
	choices[key] = value
	mission_context[mission_id] = choices
	progression_changed.emit()
	return true


func get_mission_choice(mission_id: String, key: String, default_value: Variant = null) -> Variant:
	var choices: Variant = mission_context.get(mission_id, {})
	if typeof(choices) != TYPE_DICTIONARY:
		return default_value
	return (choices as Dictionary).get(key, default_value)


func get_mission_context(mission_id: String) -> Dictionary:
	var choices: Variant = mission_context.get(mission_id, {})
	if typeof(choices) != TYPE_DICTIONARY:
		return {}
	return (choices as Dictionary).duplicate(true)


func _is_valid_world_position(position: Vector3) -> bool:
	return position.is_finite() and absf(position.x) <= 30000.0 and absf(position.y) <= 30000.0 and absf(position.z) <= 30000.0


func _is_valid_context_value(value: Variant) -> bool:
	match typeof(value):
		TYPE_STRING:
			return str(value).length() <= 512
		TYPE_BOOL, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(float(value)) and absf(float(value)) <= 1000000.0
	return false


func _validate_mission_context(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY or _registry == null:
		return false
	var context: Dictionary = value
	for mission_id in context:
		if typeof(mission_id) != TYPE_STRING or not bool(_registry.call("is_known_mission", str(mission_id))):
			return false
		if typeof(context[mission_id]) != TYPE_DICTIONARY:
			return false
		var choices: Dictionary = context[mission_id]
		for key in choices:
			if typeof(key) != TYPE_STRING or str(key).strip_edges().is_empty() or str(key).length() > 64:
				return false
			if not _is_valid_context_value(choices[key]):
				return false
	return true


func is_known_mission(mission_id: String) -> bool:
	return _registry != null and bool(_registry.call("is_known_mission", mission_id))


func get_mission_title(mission_id: String) -> String:
	if _registry == null:
		return mission_id
	var mission: Dictionary = _registry.call("get_mission", mission_id)
	return str(mission.get("title", mission_id))


func get_available_missions() -> Array[String]:
	if _registry == null:
		return []
	var available: Array = _registry.call("get_available_missions", completed_mission_ids)
	var result: Array[String] = []
	for mission_id in available:
		if str(mission_id) != active_mission_id:
			result.append(str(mission_id))
	return result


func start_mission(mission_id: String) -> bool:
	if _registry == null or progression_state == "active" or progression_state == "failed":
		return false
	if not get_available_missions().has(mission_id):
		return false
	active_mission_id = mission_id
	current_objective_index = 0
	progression_state = "active"
	mission_started.emit(mission_id)
	progression_changed.emit()
	_emit_mission_update()
	return true


func fail_active_mission(reason: String) -> bool:
	if progression_state != "active" or active_mission_id.is_empty():
		return false
	progression_state = "failed"
	mission_history.append({
		"mission_id": active_mission_id,
		"status": "failed",
		"reason": reason.strip_edges(),
		"timestamp": int(Time.get_unix_time_from_system()),
	})
	mission_failed.emit(active_mission_id, reason)
	progression_changed.emit()
	_emit_mission_update()
	return true


func retry_failed_mission() -> bool:
	if progression_state != "failed" or active_mission_id.is_empty():
		return false
	if not _registry.call("is_known_mission", active_mission_id):
		return false
	progression_state = "active"
	current_objective_index = 0
	mission_started.emit(active_mission_id)
	progression_changed.emit()
	_emit_mission_update()
	return true


func get_current_mission_title() -> String:
	if active_mission_id.is_empty() or _registry == null:
		return "CAMPAIGN"
	var mission: Dictionary = _registry.call("get_mission", active_mission_id)
	return str(mission.get("title", active_mission_id))


func get_current_objective() -> String:
	if active_mission_id.is_empty() or _registry == null:
		return ""
	var mission: Dictionary = _registry.call("get_mission", active_mission_id)
	var objectives: Array = mission.get("objectives", [])
	if current_objective_index >= objectives.size():
		return "Objectives complete — choose the mission outcome."
	if current_objective_index < 0:
		return ""
	return str(objectives[current_objective_index])


func get_current_objective_index() -> int:
	return current_objective_index


func advance_objective(mission_id: String, expected_objective_index: int) -> bool:
	if progression_state != "active" or active_mission_id != mission_id or _registry == null:
		return false
	if expected_objective_index != current_objective_index:
		return false
	var mission: Dictionary = _registry.call("get_mission", active_mission_id)
	var objectives: Array = mission.get("objectives", [])
	if current_objective_index < 0 or current_objective_index >= objectives.size():
		return false
	current_objective_index += 1
	progression_changed.emit()
	_emit_mission_update()
	return true


func complete_active_mission(outcome_branch: String = "default") -> bool:
	if progression_state != "active" or active_mission_id.is_empty() or _registry == null:
		return false
	var mission: Dictionary = _registry.call("get_mission", active_mission_id)
	if mission.is_empty():
		return false
	var objectives: Array = mission.get("objectives", [])
	if current_objective_index < objectives.size():
		return false
	var outcomes: Array = mission.get("outcomes", [])
	var branch_found := false
	for outcome in outcomes:
		if typeof(outcome) == TYPE_DICTIONARY and str(outcome.get("branch", "default")) == outcome_branch:
			branch_found = true
			break
	if not branch_found:
		return false
	var completed_id := active_mission_id
	if not completed_mission_ids.has(completed_id):
		completed_mission_ids.append(completed_id)
	mission_history.append({
		"mission_id": completed_id,
		"status": "completed",
		"outcome_branch": outcome_branch,
		"timestamp": int(Time.get_unix_time_from_system()),
	})
	active_mission_id = ""
	current_objective_index = 0
	progression_state = "idle"
	mission_completed.emit(completed_id, outcome_branch)
	progression_changed.emit()
	mission_updated.emit(str(mission.get("title", completed_id)), "Mission complete — new campaign leads are available.", "completed")
	return true


func _emit_mission_update() -> void:
	if active_mission_id.is_empty() or _registry == null:
		return
	var mission: Dictionary = _registry.call("get_mission", active_mission_id)
	if mission.is_empty():
		return
	var status_text := get_current_objective()
	if progression_state == "failed":
		status_text = "Mission failed — retry to resume from the first objective."
	mission_updated.emit(str(mission.get("title", active_mission_id)), status_text, progression_state)


func get_completed_mission_ids() -> Array[String]:
	return completed_mission_ids.duplicate()


func get_mission_history() -> Array[Dictionary]:
	return mission_history.duplicate(true)


func to_dictionary() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"active_mission_id": active_mission_id,
		"current_objective_index": current_objective_index,
		"progression_state": progression_state,
		"completed_mission_ids": completed_mission_ids.duplicate(),
		"mission_history": mission_history.duplicate(true),
		"has_return_location": has_return_location,
		"return_position": [return_position.x, return_position.y, return_position.z],
		"return_yaw": return_yaw,
		"mission_context": mission_context.duplicate(true),
	}


func validate_dictionary(payload: Dictionary) -> bool:
	var save_schema := int(payload.get("schema_version", -1))
	if save_schema != 1 and save_schema != SCHEMA_VERSION:
		return false
	var saved_state: Variant = payload.get("progression_state", null)
	var saved_active: Variant = payload.get("active_mission_id", null)
	var saved_objective_index: Variant = payload.get("current_objective_index", 0)
	var saved_completed: Variant = payload.get("completed_mission_ids", null)
	var saved_history: Variant = payload.get("mission_history", null)
	if typeof(saved_state) != TYPE_STRING or not VALID_STATES.has(saved_state):
		return false
	if typeof(saved_active) != TYPE_STRING or not _is_nonnegative_integer(saved_objective_index) or typeof(saved_completed) != TYPE_ARRAY or typeof(saved_history) != TYPE_ARRAY:
		return false
	if _registry == null:
		return false
	if save_schema >= 2:
		if typeof(payload.get("has_return_location", null)) != TYPE_BOOL:
			return false
		if not _is_valid_world_position(_vector3_from_array(payload.get("return_position", null))):
			return false
		var saved_yaw: Variant = payload.get("return_yaw", null)
		if (typeof(saved_yaw) != TYPE_INT and typeof(saved_yaw) != TYPE_FLOAT) or not is_finite(float(saved_yaw)) or absf(float(saved_yaw)) > 100.0:
			return false
		if not _validate_mission_context(payload.get("mission_context", null)):
			return false
	var completed_seen: Dictionary = {}
	for mission_id in saved_completed:
		if typeof(mission_id) != TYPE_STRING or completed_seen.has(mission_id):
			return false
		if not bool(_registry.call("is_known_mission", mission_id)):
			return false
		var mission: Dictionary = _registry.call("get_mission", mission_id)
		for prerequisite in mission.get("prerequisite_mission_ids", []):
			if not completed_seen.has(prerequisite):
				return false
		completed_seen[mission_id] = true
	if saved_state == "idle":
		if not str(saved_active).is_empty() or int(saved_objective_index) != 0:
			return false
	elif saved_state == "active" or saved_state == "failed":
		if str(saved_active).is_empty() or completed_seen.has(saved_active):
			return false
		if not bool(_registry.call("is_known_mission", saved_active)):
			return false
		var active_mission: Dictionary = _registry.call("get_mission", saved_active)
		var active_objectives: Array = active_mission.get("objectives", [])
		if int(saved_objective_index) > active_objectives.size():
			return false
		for prerequisite in active_mission.get("prerequisite_mission_ids", []):
			if not completed_seen.has(prerequisite):
				return false
	for entry in saved_history:
		if typeof(entry) != TYPE_DICTIONARY:
			return false
		if not bool(_registry.call("is_known_mission", str(entry.get("mission_id", "")))):
			return false
		if not ["completed", "failed"].has(str(entry.get("status", ""))):
			return false
	return true


func _vector3_from_array(value: Variant) -> Vector3:
	if typeof(value) != TYPE_ARRAY or value.size() != 3:
		return Vector3(NAN, NAN, NAN)
	for component in value:
		if typeof(component) != TYPE_INT and typeof(component) != TYPE_FLOAT:
			return Vector3(NAN, NAN, NAN)
		if not is_finite(float(component)):
			return Vector3(NAN, NAN, NAN)
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _is_nonnegative_integer(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var numeric := float(value)
	return is_finite(numeric) and numeric >= 0.0 and is_equal_approx(numeric, roundf(numeric))


func from_dictionary(payload: Dictionary) -> bool:
	if not validate_dictionary(payload):
		return false
	active_mission_id = str(payload["active_mission_id"])
	current_objective_index = int(payload.get("current_objective_index", 0))
	progression_state = str(payload["progression_state"])
	completed_mission_ids.clear()
	for mission_id in payload["completed_mission_ids"]:
		completed_mission_ids.append(str(mission_id))
	mission_history.clear()
	for entry in payload["mission_history"]:
		mission_history.append((entry as Dictionary).duplicate(true))	
	if int(payload.get("schema_version", 1)) >= 2:
		has_return_location = bool(payload["has_return_location"])
		return_position = _vector3_from_array(payload["return_position"])
		return_yaw = float(payload["return_yaw"])
		mission_context = (payload["mission_context"] as Dictionary).duplicate(true)
	else:
		has_return_location = false
		return_position = Vector3.ZERO
		return_yaw = 0.0
		mission_context.clear()
	progression_changed.emit()
	if progression_state == "active" or progression_state == "failed":
		_emit_mission_update()
	return true
