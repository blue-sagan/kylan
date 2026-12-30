extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("BANDARI_CAPTURE_FAILED: main scene unavailable")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression")
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal")
	var bandari := world.get_node_or_null("BandariCampaignSite") as Node3D
	if player == null or progression == null or terminal == null or bandari == null:
		push_error("BANDARI_CAPTURE_FAILED: required main-world campaign nodes missing")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("start_mission", "M01_BLACKOUT_ATOLL")):
		push_error("BANDARI_CAPTURE_FAILED: could not unlock M01B by starting M01")
		world.queue_free(); await process_frame; quit(1); return
	for index in range(4): progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)
	if not bool(progression.call("complete_active_mission", "default")):
		push_error("BANDARI_CAPTURE_FAILED: M01 could not be completed for M01B route")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(terminal.call("interact_with_player", player)):
		push_error("BANDARI_CAPTURE_FAILED: Kalo terminal did not select the unlocked M01B route")
		world.queue_free(); await process_frame; quit(1); return
	for _frame in range(8): await process_frame
	if not bandari.visible:
		push_error("BANDARI_CAPTURE_FAILED: Bandari did not activate after deployment")
		world.queue_free(); await process_frame; quit(1); return
	var camera := player.get_node("Head/Camera3D") as Camera3D
	camera.current = true
	camera.fov = 38.0
	camera.global_position = bandari.global_position + Vector3(-90.0, 35.0, -40.0)
	camera.look_at(bandari.global_position + Vector3(-45.0, 8.0, 30.0), Vector3.UP)
	for _frame in range(45): await process_frame
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("BANDARI_CAPTURE_FAILED: rendered viewport image is empty")
		world.queue_free(); await process_frame; quit(1); return
	var path := "C:/KYLAN/qa-m01b-bandari-port.png"
	var error := image.save_png(path)
	# Capture the separate IRG cargo yard/manifest at a closer, more useful angle.
	camera.fov = 42.0
	camera.global_position = bandari.global_position + Vector3(150.0, 48.0, -165.0)
	camera.look_at(bandari.global_position + Vector3(72.0, 10.0, -58.0), Vector3.UP)
	for _frame in range(25): await process_frame
	var cargo_image := root.get_texture().get_image()
	var cargo_path := "C:/KYLAN/qa-m01b-bandari-cargo-yard.png"
	var cargo_error := ERR_INVALID_DATA
	if cargo_image != null and not cargo_image.is_empty():
		cargo_error = cargo_image.save_png(cargo_path)
	print("BANDARI_VISUAL_CAPTURE=" + JSON.stringify({"size":[image.get_width(),image.get_height()],"bandari_visible":bandari.visible,"port_sign":bandari.get_node_or_null("BandariPortSign")!=null,"nuru_model":bandari.get_node_or_null("PortWorkersAssociationOffice/NuruBakariVisual")!=null,"cargo_manifest":bandari.get_node_or_null("IRGCargoManifestBoard/ManifestSheet")!=null,"port_screenshot":path,"port_error":error,"cargo_screenshot":cargo_path,"cargo_error":cargo_error}))
	world.queue_free(); await process_frame; quit(0)

