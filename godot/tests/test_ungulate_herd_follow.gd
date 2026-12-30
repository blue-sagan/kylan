extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var scene := load("res://scenes/assets/wildlife/african_giraffe_vinish.tscn") as PackedScene
	if scene == null:
		push_error("FAIL: Giraffe scene unavailable for herd-follow regression.")
		quit(1); return
	var leader := scene.instantiate() as CharacterBody3D
	var follower := scene.instantiate() as CharacterBody3D
	if leader == null or follower == null:
		push_error("FAIL: Giraffe pack must instantiate both members.")
		quit(1); return
	root.add_child(leader)
	root.add_child(follower)
	leader.global_position = Vector3(40.0, 10.0, 40.0)
	follower.global_position = Vector3.ZERO
	if not leader.has_method("set_home_position") or not follower.has_method("set_herd_leader") or not follower.has_method("_update_herd_follow"):
		push_error("FAIL: Ungulate scenes must expose home-position and herd-follow controller APIs.")
		quit(1); return
	follower.call("set_herd_leader", leader, Vector3(7.0, 0.0, -5.0))
	follower.call("_update_herd_follow", 1.0)
	var expected := leader.global_position + Vector3(7.0, 0.0, -5.0)
	var first_target: Vector3 = follower.get_node("NavigationAgent3D").get("target_position")
	if not first_target.is_equal_approx(expected) or follower.get_wildlife_state_name() != "wander":
		push_error("FAIL: A distant follower must path toward its leader's saved formation offset.")
		quit(1); return
	leader.global_position += Vector3(12.0, 0.0, 0.0)
	follower.call("_update_herd_follow", 1.0)
	var second_target: Vector3 = follower.get_node("NavigationAgent3D").get("target_position")
	if not second_target.is_equal_approx(leader.global_position + Vector3(7.0, 0.0, -5.0)):
		push_error("FAIL: Herd follower must refresh its target when the leader moves.")
		quit(1); return
	follower.global_position = second_target
	follower.call("_update_herd_follow", 1.0)
	if follower.get_wildlife_state_name() != "idle":
		push_error("FAIL: A follower that reaches formation distance must settle into idle.")
		quit(1); return
	follower.call("react_to_threat", follower.global_position + Vector3(0.0, 0.0, 5.0))
	var flee_target: Vector3 = follower.get_node("NavigationAgent3D").get("target_position")
	follower.call("_update_herd_follow", 1.0)
	if follower.get_wildlife_state_name() != "flee" or not (follower.get_node("NavigationAgent3D").get("target_position") as Vector3).is_equal_approx(flee_target):
		push_error("FAIL: Herd following must never overwrite an active threat-response flee target.")
		quit(1); return
	leader.free(); follower.free()
	print("UNGULATE_HERD_FOLLOW_TESTS=PASS (formation offsets, leader tracking, settle behaviour and threat-response priority)")
	quit(0)
