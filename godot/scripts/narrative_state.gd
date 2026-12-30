extends RefCounted
class_name KylanNarrativeState

const SCHEMA_VERSION := 1

var _values: Dictionary = {
	"kc_trust": 1,
	"grace_trust": 0,
	"amina_saved": false,
	"broadcast_live": false,
	"tariq_trust": 1,
	"leah_trust": 1,
	"civilian_trust": 1,
	"evidence_strength": 1,
	"constitutional_evidence": false,
	"corporate_evidence": false,
	"dam_evidence_verified": false,
	"witness_protection": false,
	"greenfront_support": 1,
	"loyalty_guard_support": 0,
	"worker_support": 0,
	"civilian_harm": 0,
	"infrastructure_plan_ready": false,
	"irg_betrayal_exposed": false,
	"muli_status": "hostile",
	"grace_ally": false,
	"public_support": 0,
}

var _choice_history: Array = []

func get_values() -> Dictionary:
	return _values.duplicate(true)

func get_value(key: String) -> Variant:
	return _values.get(key)

func get_choice_history() -> Array:
	return _choice_history.duplicate(true)

func set_value(key: String, value: Variant, event_id: String, source: String) -> bool:
	if not _values.has(key):
		return false
	if not _value_is_valid(key, value):
		return false
	var previous: Variant = _values[key]
	if previous == value:
		return true
	_values[key] = value
	_choice_history.append({
		"event_id": event_id,
		"source": source,
		"key": key,
		"previous": previous,
		"new": value,
		"timestamp_msec": Time.get_unix_time_from_system() * 1000,
	})
	return true

func to_dictionary() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"values": _values.duplicate(true),
		"choice_history": _choice_history.duplicate(true),
	}

func from_dictionary(payload: Dictionary) -> bool:
	if int(payload.get("schema_version", -1)) != SCHEMA_VERSION:
		return false
	var values: Variant = payload.get("values", null)
	if typeof(values) != TYPE_DICTIONARY:
		return false
	var restored: Dictionary = values
	for key in _values:
		if not restored.has(key) or not _value_is_valid(str(key), restored[key]):
			return false
	_values = restored.duplicate(true)
	var history: Variant = payload.get("choice_history", [])
	if typeof(history) != TYPE_ARRAY:
		return false
	_choice_history = (history as Array).duplicate(true)
	return true

func reset() -> void:
	_values = {
		"kc_trust": 1,
		"grace_trust": 0,
		"amina_saved": false,
		"broadcast_live": false,
		"tariq_trust": 1,
		"leah_trust": 1,
		"civilian_trust": 1,
		"evidence_strength": 1,
		"constitutional_evidence": false,
		"corporate_evidence": false,
		"dam_evidence_verified": false,
		"witness_protection": false,
		"greenfront_support": 1,
		"loyalty_guard_support": 0,
		"worker_support": 0,
		"civilian_harm": 0,
		"infrastructure_plan_ready": false,
		"irg_betrayal_exposed": false,
		"muli_status": "hostile",
		"grace_ally": false,
		"public_support": 0,
	}
	_choice_history.clear()

func _value_is_valid(key: String, value: Variant) -> bool:
	var integer_keys := [
		"kc_trust", "grace_trust", "tariq_trust", "leah_trust", "civilian_trust",
		"evidence_strength", "greenfront_support", "loyalty_guard_support",
		"worker_support", "civilian_harm", "public_support",
	]
	if key in integer_keys:
		if typeof(value) != TYPE_INT:
			return false
		if key == "evidence_strength":
			return value >= 0 and value <= 10
		if key == "civilian_harm":
			return value >= 0 and value <= 10
		return value >= 0 and value <= 5
	var boolean_keys := [
		"amina_saved", "broadcast_live", "constitutional_evidence", "corporate_evidence",
		"dam_evidence_verified", "witness_protection", "infrastructure_plan_ready",
		"irg_betrayal_exposed", "grace_ally",
	]
	if key in boolean_keys:
		return typeof(value) == TYPE_BOOL
	if key == "muli_status":
		return typeof(value) == TYPE_STRING and str(value) in ["hostile", "exposed", "detained", "negotiated", "killed"]
	return false
