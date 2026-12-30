extends Node3D
class_name KylanWeaponCaptureTarget

var health := 100.0
func apply_damage(amount: float) -> void:
    health = maxf(0.0, health - amount)
