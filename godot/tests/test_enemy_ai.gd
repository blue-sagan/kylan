extends SceneTree

class DamageablePlayer:
	extends CharacterBody3D
	var health: float = 100.0
	func apply_damage(amount: float) -> void:
		health = maxf(0.0, health - amount)

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var enemy := CharacterBody3D.new()
	enemy.set_script(load("res://scripts/enemy_ai.gd"))
	enemy.set("max_health", 60.0)
	root.add_child(enemy)
	await process_frame

	var failures := 0
	if not is_equal_approx(float(enemy.get("current_health")), 60.0):
		push_error("FAIL: Enemy must initialize at its configured health.")
		failures += 1
	enemy.call("apply_damage", 20.0)
	if not is_equal_approx(float(enemy.get("current_health")), 40.0):
		push_error("FAIL: Enemy damage must reduce health.")
		failures += 1
	if bool(enemy.get("is_dead")):
		push_error("FAIL: Non-lethal damage must not kill the enemy.")
		failures += 1

	var player := DamageablePlayer.new()
	root.add_child(player)
	player.global_position = Vector3.ZERO
	enemy.global_position = Vector3(10.0, 0.0, 0.0)
	enemy.call("set_target", player)
	enemy.call("_physics_process", 0.1)
	await physics_frame
	if str(enemy.get("state")) != "chasing":
		push_error("FAIL: Enemy must enter chase state when the player is inside detection range.")
		failures += 1
	if enemy.global_position.x >= 10.0:
		push_error("FAIL: Chasing enemy must move toward its target.")
		failures += 1

	enemy.set("attack_range", 3.0)
	enemy.global_position = Vector3(1.0, 0.0, 0.0)
	await physics_frame
	if str(enemy.get("state")) != "attacking" or float(player.get("health")) >= 100.0:
		push_error("FAIL: Enemy must damage the player when inside attack range.")
		failures += 1

	enemy.call("apply_damage", 1000.0)
	if not bool(enemy.get("is_dead")) or str(enemy.get("state")) != "dead":
		push_error("FAIL: Lethal damage must transition the enemy to dead.")
		failures += 1
	if float(enemy.get("current_health")) != 0.0:
		push_error("FAIL: Enemy health must clamp to zero.")
		failures += 1
	enemy.call("apply_damage", 10.0)
	if float(enemy.get("current_health")) != 0.0:
		push_error("FAIL: Dead enemies must not receive more damage.")
		failures += 1

	enemy.queue_free()
	if failures == 0:
		print("ENEMY_AI_TESTS=PASS (health, damage, lethal and dead-state handling)")
	quit(1 if failures > 0 else 0)
