extends SceneTree

class DamageTarget:
	extends Node
	var health: float = 100.0
	func apply_damage(amount: float) -> void:
		health = maxf(0.0, health - amount)

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var weapon := Node.new()
	weapon.set_script(load("res://scripts/weapon_controller.gd"))
	weapon.set("magazine_capacity", 2)
	weapon.set("starting_reserve_ammo", 3)
	weapon.set("damage", 25.0)
	root.add_child(weapon)
	await process_frame

	var target := DamageTarget.new()
	root.add_child(target)
	var failures := 0

	if not bool(weapon.call("fire_at", target)):
		push_error("FAIL: A loaded weapon must fire.")
		failures += 1
	if not is_equal_approx(target.health, 75.0):
		push_error("FAIL: A successful hit must apply configured damage.")
		failures += 1
	if int(weapon.get("ammo_in_mag")) != 1:
		push_error("FAIL: Firing must consume exactly one round.")
		failures += 1
	if bool(weapon.call("fire_at", target)):
		push_error("FAIL: Fire-rate cooldown must reject an immediate second shot.")
		failures += 1

	weapon.call("tick", 0.25)
	if not bool(weapon.call("fire_at", target)):
		push_error("FAIL: Weapon should fire again after cooldown.")
		failures += 1
	if int(weapon.get("ammo_in_mag")) != 0:
		push_error("FAIL: Magazine must reach zero without going negative.")
		failures += 1
	if bool(weapon.call("fire_at", target)):
		push_error("FAIL: An empty magazine must not fire.")
		failures += 1

	if not bool(weapon.call("start_reload")):
		push_error("FAIL: Reload should start when reserve ammo is available.")
		failures += 1
	weapon.call("tick", 1.5)
	if int(weapon.get("ammo_in_mag")) != 2 or int(weapon.get("reserve_ammo")) != 1:
		push_error("FAIL: Reload must transfer only the required reserve rounds.")
		failures += 1

	if bool(weapon.call("start_reload")):
		push_error("FAIL: A full magazine must not start reloading.")
		failures += 1

	target.queue_free()
	weapon.queue_free()
	if failures == 0:
		print("WEAPON_CONTROLLER_TESTS=PASS (ammo, damage, cooldown, empty fire and reload)")
	quit(1 if failures > 0 else 0)
