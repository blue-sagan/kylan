extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world scene could not be loaded.")
		quit(1)
		return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8):
		await process_frame
	var player := world.get_node_or_null("Player") as Node3D
	var repair_station := world.get_node_or_null("VehiclePlacement/Kalo_VehicleRepairStation")
	if repair_station == null or not repair_station.is_in_group("vehicle_repair_stations") or not repair_station.has_method("interact_with_player"):
		push_error("FAIL: Main world must place an interactive Kalo vehicle repair station beside the Ranger 4x4.")
		world.queue_free()
		quit(1)
		return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")	
	var forest_chunks: Dictionary = world.get("_forest_chunks")
	var grass_chunks: Dictionary = world.get("_grass_chunks")
	var city := world.get_node_or_null("KaloCity")
	var day_night := world.get_node_or_null("DayNightCycle")
	var weather := world.get_node_or_null("WeatherSystem")
	var campaign := world.get_node_or_null("CampaignProgression")
	var ocean := world.get_node_or_null("EasternOcean") as MeshInstance3D
	if campaign == null or campaign.get("progression_state") != "idle" or campaign.call("get_available_missions") != ["M01_BLACKOUT_ATOLL"]:
		push_error("FAIL: Main world must initialise persistent campaign progression with M01 available.")
		world.queue_free()
		quit(1)
		return
	var city_chunks: Dictionary = city.get("_active_city_chunks") if city != null else {}
	if ocean == null or not (ocean.mesh is ArrayMesh) or (ocean.mesh as ArrayMesh).get_surface_count() != 1:
		push_error("FAIL: Main world must build the eastern ocean as one bounded surface mesh.")
		world.queue_free()
		quit(1)
		return
	var ocean_arrays := (ocean.mesh as ArrayMesh).surface_get_arrays(0)
	var ocean_vertices: PackedVector3Array = ocean_arrays[Mesh.ARRAY_VERTEX]
	var world_geography: Dictionary = world.get("geography")
	var coastline: Array = world_geography.get("ocean", {}).get("coastline_km", [])
	if coastline.size() < 2 or ocean_vertices.size() != (coastline.size() - 1) * 4:
		push_error("FAIL: Eastern ocean mesh must contain exactly one quad per coastline segment.")
		world.queue_free()
		quit(1)
		return
	var min_ocean_x := ocean_vertices[0].x
	var max_ocean_x := ocean_vertices[0].x
	for i in range(coastline.size() - 1):
		var coast_start: Array = coastline[i]
		var coast_end: Array = coastline[i + 1]
		var expected_vertices := [
			Vector3(float(coast_start[0]) * 1000.0 - 15000.0, 0.0, 15000.0 - float(coast_start[1]) * 1000.0),
			Vector3(15000.0, 0.0, 15000.0 - float(coast_start[1]) * 1000.0),
			Vector3(float(coast_end[0]) * 1000.0 - 15000.0, 0.0, 15000.0 - float(coast_end[1]) * 1000.0),
			Vector3(15000.0, 0.0, 15000.0 - float(coast_end[1]) * 1000.0)
		]
		for j in range(4):
			var vertex := ocean_vertices[i * 4 + j]
			min_ocean_x = minf(min_ocean_x, vertex.x)
			max_ocean_x = maxf(max_ocean_x, vertex.x)
			if not vertex.is_equal_approx(expected_vertices[j]):
				push_error("FAIL: Eastern ocean mesh must follow the authoritative coastline to the eastern map edge.")
				world.queue_free()
				quit(1)
				return
			if not is_zero_approx(vertex.y):
				push_error("FAIL: Eastern ocean surface must align to 0 m sea level.")
				world.queue_free()
				quit(1)
				return
	if not is_equal_approx(min_ocean_x, 12000.0) or not is_equal_approx(max_ocean_x, 15000.0):
		push_error("FAIL: Eastern ocean must occupy only the coastline-to-map-edge margin.")
		world.queue_free()
		quit(1)
		return
	if weather == null or not weather.has_method("set_weather") or str(weather.call("get_weather_state")) != "clear":
		push_error("FAIL: Main world must initialise its weather controller in a valid clear state.")
		world.queue_free()
		quit(1)
		return
	if day_night == null or not day_night.has_method("get_daylight_level") or float(day_night.call("get_daylight_level")) <= 0.0:
		push_error("FAIL: Main world must initialise its dynamic day/night lighting controller.")
		world.queue_free()
		quit(1)
		return
	var habitat_elephant := world.get_node_or_null("WildlifePlacement/Kivala_Savannah_Elephant") as Node3D
	var habitat_lion := world.get_node_or_null("WildlifePlacement/Kivala_Savannah_Lion") as Node3D
	var habitat_hippo := world.get_node_or_null("WildlifePlacement/Kivala_Wetland_Hippopotamus_Lead") as Node3D
	var atoll := world.get_node_or_null("KylanAtollSite") as Node3D
	var bandari := world.get_node_or_null("BandariCampaignSite") as Node3D
	var green_front := world.get_node_or_null("GreenFrontCampaignSite") as Node3D
	var tembwe := world.get_node_or_null("TembweCampaignSite" ) as Node3D
	var ash_line := world.get_node_or_null("AshLineCampaignSite") as Node3D
	var chain_of_custody := world.get_node_or_null("ChainOfCustodyCampaignSite") as Node3D
	var ghost_2021 := world.get_node_or_null("Ghost2021CampaignSite") as Node3D
	var name_in_dust := world.get_node_or_null("NameInDustCampaignSite") as Node3D
	var station_four := world.get_node_or_null("StationFourCampaignSite") as Node3D
	var hard_choice := world.get_node_or_null("HardChoiceCampaignSite") as Node3D
	var paper_republic := world.get_node_or_null("PaperRepublicCampaignSite") as Node3D
	var kivo_ferry := world.get_node_or_null("DeadCurrentCampaignSite") as Node3D
	if kivo_ferry == null:
		kivo_ferry = world.get_node_or_null("KivoFerryPort") as Node3D
	var quarry9 := world.get_node_or_null("Quarry9IndustrialBasin") as Node3D
	var last_transmission := world.get_node_or_null("LastTransmissionCampaignSite") as Node3D
	var ndovu_junction := world.get_node_or_null("NdovuJunctionCampaignSite") as Node3D
	var convoy_yard := world.get_node_or_null("NdovuSolisConvoyCampaignSite") as Node3D
	var deployment_terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var habitat_chunk_present := terrain_chunks.has("3:4")
	var lion_habitat_chunk_present := terrain_chunks.has("3:6")
	var hippo_habitat_chunk_present := terrain_chunks.has("1:7")
	var player_required_chunks: Array = world.call("_required_chunk_keys", player.global_position, 1) if player != null else []
	var all_player_chunks_loaded := true
	for required_key in player_required_chunks:
		if not terrain_chunks.has(required_key):
			all_player_chunks_loaded = false
	if player == null or habitat_elephant == null or habitat_lion == null or habitat_hippo == null or terrain_chunks.size() != 12 or not habitat_chunk_present or not lion_habitat_chunk_present or not hippo_habitat_chunk_present or not all_player_chunks_loaded:
		push_error("FAIL: Main world must stream nine player chunks plus three retained wildlife habitat chunks for savannah and wetland actors.")
		world.queue_free()
		quit(1)
		return
	if forest_chunks.size() > 12 or grass_chunks.size() > 12 or world.get_node_or_null("KivalaTerrain_30km") != null:
		push_error("FAIL: Main world must not retain the old full-world terrain mesh or unbounded vegetation chunks.")
		world.queue_free()
		quit(1)
		return
	if city == null or not city.has_method("update_streaming") or city_chunks.size() > 9:
		push_error("FAIL: Main world must initialise Kalo City through its bounded spatial chunk streamer.")
		world.queue_free()
		quit(1)
		return
	var campaign_site_diagnostics := {}
	for node_name in ["KylanAtollSite", "BandariCampaignSite", "GreenFrontCampaignSite", "TembweCampaignSite", "AshLineCampaignSite", "ChainOfCustodyCampaignSite", "Ghost2021CampaignSite", "NameInDustCampaignSite", "StationFourCampaignSite", "HardChoiceCampaignSite", "PaperRepublicCampaignSite", "DeadCurrentCampaignSite", "KivoFerryPort", "Quarry9IndustrialBasin", "LastTransmissionCampaignSite", "NdovuJunctionCampaignSite", "NdovuSolisConvoyCampaignSite", "KaloCampaignDeploymentTerminal"]:
		var campaign_node := world.get_node_or_null(node_name) as Node3D
		campaign_site_diagnostics[node_name] = {
			"exists": campaign_node != null,
			"visible": campaign_node.visible if campaign_node != null else null,
			"stream_anchor": campaign_node.is_in_group("world_stream_anchors") if campaign_node != null else null,
			"deployment_terminal": campaign_node.is_in_group("campaign_deployment_terminals") if campaign_node != null else null
		}
	print("CAMPAIGN_SITE_DIAGNOSTICS=", JSON.stringify(campaign_site_diagnostics))
	if atoll == null or atoll.visible or atoll.is_in_group("world_stream_anchors") or bandari == null or bandari.visible or bandari.is_in_group("world_stream_anchors") or green_front == null or green_front.visible or green_front.is_in_group("world_stream_anchors") or tembwe == null or tembwe.visible or tembwe.is_in_group("world_stream_anchors") or ash_line == null or ash_line.visible or ash_line.is_in_group("world_stream_anchors") or chain_of_custody == null or chain_of_custody.visible or chain_of_custody.is_in_group("world_stream_anchors") or ghost_2021 == null or ghost_2021.visible or ghost_2021.is_in_group("world_stream_anchors") or name_in_dust == null or name_in_dust.visible or name_in_dust.is_in_group("world_stream_anchors") or station_four == null or station_four.visible or station_four.is_in_group("world_stream_anchors") or hard_choice == null or hard_choice.visible or hard_choice.is_in_group("world_stream_anchors") or paper_republic == null or paper_republic.visible or paper_republic.is_in_group("world_stream_anchors") or kivo_ferry == null or kivo_ferry.visible or kivo_ferry.is_in_group("world_stream_anchors") or kivo_ferry.get_node_or_null("KivoFerryPort") == null or quarry9 == null or quarry9.visible or quarry9.is_in_group("world_stream_anchors") or last_transmission == null or last_transmission.visible or last_transmission.is_in_group("world_stream_anchors") or ndovu_junction == null or ndovu_junction.visible or ndovu_junction.is_in_group("world_stream_anchors") or convoy_yard == null or convoy_yard.visible or convoy_yard.is_in_group("world_stream_anchors") or deployment_terminal == null or not deployment_terminal.is_in_group("campaign_deployment_terminals"):
		push_error("FAIL: Main world must initialise dormant Atoll, Bandari, Green Front and Tembwe campaign sites plus the Kalo deployment terminal.")
		world.queue_free()
		quit(1)
		return
	if str(deployment_terminal.call("get_next_mission_id")) != "M01_BLACKOUT_ATOLL":
		push_error("FAIL: Fresh campaign must only expose M01 at the Kalo deployment terminal, while M01B remains prereq-locked.")
		world.queue_free()
		quit(1)
		return
	if not bandari.has_method("get_deployment_world_position") or str(bandari.call("get_stream_chunk_key")) != "4:11":
		push_error("FAIL: Bandari must be prebuilt at its canonical Eastport deployment location and streamed chunk.")
	if not green_front.has_method("get_deployment_world_position") or str(green_front.call("get_stream_chunk_key")) != "4:11":
		push_error("FAIL: Green Front must be prebuilt at the Bandari outskirts/Ranger Station approach and share the bounded forest-edge stream chunk.")
		world.queue_free()
		quit(1)
		return
	if not tembwe.has_method("get_deployment_world_position") or str(tembwe.call("get_stream_chunk_key")) != "6:4":
		push_error("FAIL: Tembwe must be prebuilt at the canonical Kivu-Nyika forest-edge chunk 6:4.")
		world.queue_free()
		quit(1)
		return
	var initial_city_keys := city_chunks.keys()
	player.global_position = Vector3(5625.0, player.global_position.y, -125.0)
	await process_frame
	await process_frame
	terrain_chunks = world.get("_terrain_chunks")
	forest_chunks = world.get("_forest_chunks")
	grass_chunks = world.get("_grass_chunks")
	var moved_player_keys: Array = world.call("_required_chunk_keys", player.global_position, 1)
	var moved_player_chunks_loaded := true
	for required_key in moved_player_keys:
		if not terrain_chunks.has(required_key):
			moved_player_chunks_loaded = false
	if terrain_chunks.size() != 12 or not terrain_chunks.has("3:4") or not terrain_chunks.has("3:6") or not terrain_chunks.has("1:7") or not terrain_chunks.has("6:9") or terrain_chunks.has("6:6") or not moved_player_chunks_loaded:
		push_error("FAIL: Main scene player movement must drive terrain streaming while retaining all three wildlife habitat chunks.")
		world.queue_free()
		quit(1)
		return
	if forest_chunks.size() > 12 or grass_chunks.size() > 12:
		push_error("FAIL: Main scene forest and grass chunks must remain bounded after player movement.")
		world.queue_free()
		quit(1)
		return
	city_chunks = city.get("_active_city_chunks")
	if city_chunks.size() > 9 or city.get_node_or_null("Buildings") != null or city.get_node_or_null("Roads") != null:
		push_error("FAIL: Main scene must keep city render/collision resources in bounded child chunks, not global meshes.")
		world.queue_free()
		quit(1)
		return
	world.queue_free()
	print("STREAMED_WORLD_INTEGRATION_TESTS=PASS (main scene startup, terrain+forest+grass+city streaming, day/night, weather, campaign, repair-bay placement, elephant+lion+hippo habitat retention, global city meshes absent)")
	quit(0)






