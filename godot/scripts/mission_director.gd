extends Node
class_name MissionDirector

signal mission_updated(title: String, objective: String, state: String)
signal mission_completed

@export var mission_title: String = "PERIMETER BREACH"
@export var active_objective: String = "Eliminate the hostile scout."
@export var completed_objective: String = "Perimeter secured. Mission complete."

var mission_state: StringName = &"inactive"
var objective_text: String = "Awaiting orders."
var remaining_targets: int = 0
var _targets: Array[Node] = []

func register_target(target: Node) -> void:
	if not is_instance_valid(target) or not target.has_signal("died") or _targets.has(target):
		return
	_targets.append(target)
	target.connect("died", _on_target_died)
	remaining_targets = _count_live_targets()
	if mission_state == &"active":
		_refresh_objective()

func start_mission() -> void:
	if mission_state == &"completed":
		return
	mission_state = &"active"
	remaining_targets = _count_live_targets()
	if remaining_targets <= 0:
		_complete_mission()
	else:
		_refresh_objective()

func _on_target_died(_enemy: Node) -> void:
	remaining_targets = _count_live_targets()
	if mission_state == &"active" and remaining_targets <= 0:
		_complete_mission()
	elif mission_state == &"active":
		_refresh_objective()

func _count_live_targets() -> int:
	var count := 0
	for target in _targets:
		if is_instance_valid(target) and not bool(target.get("is_dead")):
			count += 1
	return count

func restore_saved_state(saved_state: String) -> void:
	if saved_state == "completed":
		_complete_mission()
	else:
		mission_state = &"active"
		remaining_targets = _count_live_targets()
		_refresh_objective()


func _refresh_objective() -> void:
	objective_text = active_objective
	if remaining_targets > 1:
		objective_text += " (%d remaining)" % remaining_targets
	mission_updated.emit(mission_title, objective_text, str(mission_state))

func _complete_mission() -> void:
	mission_state = &"completed"
	remaining_targets = 0
	objective_text = completed_objective
	mission_updated.emit(mission_title, objective_text, str(mission_state))
	mission_completed.emit()
