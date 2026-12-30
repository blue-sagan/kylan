extends Node3D
class_name KylanLakeKivoFerryBoat

signal crossing_completed

const MISSION_ID := "M04B_DEAD_CURRENT"

var _world: Node3D
var _site: Node3D
var _progression: Node
var _destination_local_position := Vector3(1900.0,0.35,42.0)
var _passenger: CharacterBody3D
var _passenger_had_physics := true
var _crossing_active := false
var crossing_duration := 6.0
var completed_crossings := 0
var last_arrival_position := Vector3.ZERO

func configure(world: Node3D, site: Node3D, progression: Node, destination_local: Vector3) -> void:
	_world = world
	_site = site
	_progression = progression
	_destination_local_position = destination_local

func is_crossing_active() -> bool:
	return _crossing_active

func has_passenger() -> bool:
	return is_instance_valid(_passenger)

func start_crossing(player: CharacterBody3D) -> bool:
	if _crossing_active or not is_instance_valid(player) or not is_instance_valid(_world) or not is_instance_valid(_progression):
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 2:
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"damaged_equipment_log_recovered",false)):
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"shipping_record_traced",false)):
		return false
	_crossing_active = true
	_passenger = player
	_passenger_had_physics = player.is_physics_processing()
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.reparent(self,true)
	player.global_position = global_position + Vector3(0.0,2.0,0.0)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",player.global_position)
	call_deferred("_animate_crossing")
	print("Lake Kivo passenger ferry departing the western landing.")
	return true

func _animate_crossing() -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self,"position",_destination_local_position,maxf(0.1,crossing_duration))
	await tween.finished
	if is_instance_valid(_passenger):
		_passenger.reparent(_world,true)
		_passenger.global_position = global_position + Vector3(0.0,1.1,8.0)
		_passenger.velocity = Vector3.ZERO
		_passenger.set_physics_process(_passenger_had_physics)
	var passenger_position := _passenger.global_position if is_instance_valid(_passenger) else global_position
	_passenger = null
	last_arrival_position = global_position
	completed_crossings += 1
	_crossing_active = false
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",passenger_position)
	_progression.call("record_mission_choice",MISSION_ID,"civilian_ferry_restored",true)
	_progression.call("record_mission_choice",MISSION_ID,"ferry_crossing_completed",true)
	var prior_civilian_trust := int(_progression.call("get_mission_choice",MISSION_ID,"civilian_trust_delta",0))
	var prior_evidence_strength := int(_progression.call("get_mission_choice",MISSION_ID,"evidence_strength_delta",0))
	_progression.call("record_mission_choice",MISSION_ID,"civilian_trust_delta",prior_civilian_trust + 1)
	_progression.call("record_mission_choice",MISSION_ID,"evidence_strength_delta",prior_evidence_strength + 1)
	_progression.call("advance_objective",MISSION_ID,2)
	_progression.call("complete_active_mission","default")
	if is_instance_valid(_world) and is_instance_valid(_passenger) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_passenger.global_position)
	crossing_completed.emit()
	print("Lake Kivo ferry reached the eastern fishing-community landing.")
