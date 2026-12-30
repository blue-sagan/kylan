extends Node3D

const MINIBUS_SCENE: PackedScene = preload("res://scenes/assets/kivala_commuter_minibus.tscn")
const TERMINAL_PLACEMENT_PATH := NodePath("BusTerminalPlacement/Kalo_RegionalBusTerminal")
const TERMINAL_BAY_POSITION := Vector3(-12.0, 0.04, 1.0)

var placed_minibus: VehicleBody3D

func _ready() -> void:
	call_deferred("_place_minibus")

func _place_minibus() -> void:
	var world := get_parent()
	if world == null:
		push_warning("Commuter minibus placement has no world parent.")
		return
	var terminal := world.get_node_or_null(TERMINAL_PLACEMENT_PATH) as Node3D
	for _frame in range(360):
		if terminal != null:
			break
		await get_tree().process_frame
		terminal = world.get_node_or_null(TERMINAL_PLACEMENT_PATH) as Node3D
	if terminal == null:
		push_warning("Commuter minibus placement skipped: Kalo regional bus terminal is not ready.")
		return
	var minibus := MINIBUS_SCENE.instantiate() as VehicleBody3D
	if minibus == null:
		push_error("Mwangaza commuter minibus scene failed to instantiate.")
		return
	minibus.name = "Kalo_MwangazaCommuterMinibus"
	add_child(minibus)
	minibus.global_transform = terminal.global_transform * Transform3D(Basis.IDENTITY, TERMINAL_BAY_POSITION)
	placed_minibus = minibus
	print("Mwangaza 14-seat commuter minibus parked in Kalo regional terminal bay.")
