extends "res://scripts/enemy_ai.gd"
class_name KCAssassin

@export var assassin_name: String = "K.C."
@export var codename: String = "The Silent Blade"
@export_range(5.0, 100.0, 1.0) var reveal_distance: float = 22.0

func _ready() -> void:
	max_health = 140.0
	detection_range = 90.0
	move_speed = 4.4
	attack_range = 2.2
	attack_damage = 16.0
	attack_interval = 1.0
	super._ready()
	add_to_group("assassin_characters")
	set_meta("character_identity", assassin_name)
	_update_stealth_visibility()

func _process(_delta: float) -> void:
	_update_stealth_visibility()

func _update_stealth_visibility() -> void:
	var revealed := false
	if is_instance_valid(target):
		revealed = global_position.distance_to(target.global_position) <= reveal_distance
	var visual := get_node_or_null("Visual") as Node3D
	var nameplate := get_node_or_null("Nameplate") as Node3D
	if visual != null:
		visual.visible = revealed and not is_dead
	if nameplate != null:
		nameplate.visible = revealed and not is_dead
