# KYLAN production ledger

Last updated: 2026-12-29 (EAT)
Project: `C:\KYLAN\godot` — Godot 4.8, Windows x64, Compatibility renderer.
Protected branch: `world-map/phase-1-master-geography`.

## Preservation and baseline

- [x] Inspected repository status and current branch; one commit ahead of `origin/main` at inspection time.
- [x] Captured all tracked and untracked project files in `C:\KYLAN-recovery\20261229-000207` (Git internals and regenerable `.godot` / Rust `target` caches excluded).
- [x] Preserved the existing Godot project, player, Rust extension, world data, Terrain3D/Proton Scatter addons, NPC work, K.C. and all existing tests.
- [x] Verified Godot 4.8.0 stable, Rust/Cargo, Python and Node are installed.
- [x] Baseline offline build passed: Python geography and map validation; Rust build and 4 unit tests; Godot headless startup; existing Godot script tests; `git diff --check`.

## Completed in this build session

- [x] Added a real boot menu as the project's startup scene: New Game, Continue, Settings, Credits and Exit.
- [x] Added persistent audio volume, mouse sensitivity, subtitle, fullscreen and graphics-preset settings.
- [x] Added five selectable graphics presets and applies render scale / frame-rate caps appropriate to the preset.
- [x] Added automated main-menu validation and registered it in `build.ps1`.
- [x] Corrected four inaccurate region centroids (Kalo City, Mavuno, Ndera Forest and Red Valley) using polygon-derived centroids.
- [x] Added region metadata consistency tests and registered them in the build.
- [x] Removed a malformed duplicate UTF-8/BOM config entry from `godot/project.godot`.
- [x] Re-ran the full offline build successfully after menu integration.

## Specialist dispatch status — honest accounting

The repository contains 68 generic OpenCode specialist profile files, while the Kylan-specific register contains 61 task-scoped work packages mirrored as 61 Claude agent definitions. These counts describe different things; the separate session title 'KYLAN 66-specialist end-to-end build' is not evidence that a 66-agent dispatch occurred. No 66-agent dispatch is claimed. Current agent capacity is unavailable without paid usage: OpenCode free usage limit reached; Gemini CLI returned a temporary 503 and then a free-tier 429 quota response; Claude's background-agent registry reported no running agents; Codex CLI is signed in but refused the read-only review because its usage limit is reached (retry date shown by Codex: 2027-01-06). The Codex CLI wrapper also pointed at an older package path; the current executable was located and its auth status checked. No paid trial, plan upgrade, credits or provider changes were initiated. Work is continuing through the local toolchain and lead engineering pass.

## Active production work / release blockers

- [x] Replace the single 30 km terrain mesh and world-sized trimesh collider with bounded 2.5 km terrain chunks and player-centred streaming.
- [x] Stream forest vegetation with the same player-centred chunk neighbourhood and deterministic per-chunk placement.
- [x] Partition Kalo City buildings and roads into 2.5 km spatial chunks with per-chunk collision and player-centred loading/unloading.
- [x] Distance-stream the eight named Kalo civilians within 650 m, retaining their world spawn anchors for reload.
- [ ] Extend streaming to additional population zones, enemy patrols, wildlife, traffic and general world actors.
- [ ] Complete the seven-region world geometry and validate river elevation/drainage and terrain-water alignment.
- [ ] Expand Kalo City interiors, mission spaces, roads and transport.
- [ ] Complete NPC schedules, persistent dialogue state, faction simulation and advanced enemy tactics.
- [ ] Implement wildlife models, animation and habitat-driven behaviour.
- [ ] Implement vehicle entry/exit, driving physics, traffic and vehicle audio.
- [ ] Implement a complete multi-mission campaign, side missions, rewards, story conclusion and campaign persistence.
- [ ] Complete inventory, progression, explosives and world-interaction persistence.
- [ ] Complete full settings surface and control remapping; physical controller validation remains outstanding.
- [ ] Add robust save migration and persist campaign/NPC/world state beyond the current vertical-slice entities.
- [ ] Measure FPS, frame-time, RAM and streaming stalls on the actual Intel UHD 620 target PC.
- [ ] Install/verify official Godot export templates, create Windows export preset, export and test release build.
- [ ] Run automated UI/button coverage and full campaign playthrough; current automated suite is not equivalent to full gameplay QA.
- [ ] Capture in-game screenshots and produce final competition package.

## External / user-only actions

- Physical gamepad test on the target PC.
- Final playtest and visual review on the target PC.
- Any legal/competition account submission or publishing action (not performed).

## Release rule

KYLAN is not release-complete until all critical blockers above have verified evidence. A passing source verification build is not a playable Windows release and does not prove target-hardware performance.

## 2026-12-29 — Terrain and vegetation streaming milestone

### Implemented and verified
- Replaced the single 30 km terrain mesh and world-sized trimesh collider with player-centred 2.5 km terrain chunks.
- Active terrain radius is one chunk in each direction (up to 3 x 3 = 9 chunks); map-edge neighbourhoods are clamped to valid chunks.
- Every generated terrain chunk has its own render mesh and collision shape.
- Added boundary-aware chunk coordinate mapping, duplicate prevention, loading of newly required chunks, and queued unloading of chunks outside the active neighbourhood.
- Converted forest generation from all-world startup instancing to matching streamed forest chunks. Tree sprite mesh is shared; each chunk uses deterministic local random seeding so vegetation placement is stable when revisiting an area.
- Added a procedural three-blade grass tuft mesh and biome-aware deterministic MultiMesh scatter, streamed/unloaded in the same bounded terrain neighbourhood; per-chunk grass is capped at 2,400 instances and shadows are disabled.
- Terrain and vegetation share the same active chunk neighbourhood and unload together.
- Added `godot/tests/test_terrain_streaming.gd` and `godot/tests/test_streamed_world_integration.gd`, both registered in `build.ps1`.
- Added an integration test that loads the actual main scene, verifies initial terrain/forest chunk bounds, moves the player across a chunk boundary, and confirms streaming responds in the live scene.

### Verification
- TDD RED observed: the initial streaming test failed because the chunk-coordinate API did not exist; the forest extension test failed because streamed forest state did not exist.
- TDD GREEN: `TERRAIN_STREAMING_LIFECYCLE_TESTS=PASS` — nine active terrain chunks, render geometry and collision per chunk, bounded vegetation, and boundary unload/load.
- Full `build.ps1` verification completed with exit code 0.
- Passed: 6 geography tests, 9 master-map regression tests, 2 region metadata tests, Rust offline build, 4 Rust unit tests, Godot headless startup, and all 19 registered Godot script tests (including terrain lifecycle and live-world streaming integration tests).
- `git diff --check` passed. Only line-ending normalization warnings were reported.
- Full build log: `C:/KYLAN/full-build-streaming-final.log`.

### Remaining scope / limitations
- Kalo City retains all spatial building/road transform definitions in memory for deterministic reconstruction; only nearby chunk meshes and building collision are instantiated.
- NPCs, enemies, mission actors, labels, lakes, rivers and other world entities are not yet governed by a general-purpose world entity streamer.
- Terrain chunk streaming has not yet been profiled on the actual Intel UHD 620 / 8 GB target PC. No FPS, RAM or frame-time target is claimed.
- This milestone is not a complete game, campaign, or Windows release build. Campaign content, AI depth, vehicles, wildlife, interiors, full settings/input remapping, export templates, packaging and full playthrough validation remain release blockers.

## 2026-12-29 — City, civilian and graphics compliance milestone

### Implemented
- Kalo City geometry partitions into 2.5 km cells. Active chunks create combined local building/road meshes and per-chunk static building collision instead of one city-wide mesh/collider.
- Player-centred city streaming is connected to the main-world movement loop. Existing counts remain 2,213 buildings, 2,772 road segments and 7 landmarks.
- Eight named Kalo civilians have fixed world spawn anchors and are instantiated within a 650 m streaming radius; distant residents are released and reloaded on return.
- Terrain chunks now generate vertex normals for lit material response.
- Integrated `DayNightCycle` into the main world: a continuous 24-hour cycle modulates sun angle/energy/shadows, ambient light and procedural-sky colours, including warm golden-hour windows.
- Integrated `WeatherSystem` into the main world with clear, cloudy, rain and storm states, player-following bounded CPU rain particles, wind response, fog/sky adjustments and a pooled storm-lightning node. Quality caps rain particles; weather transitions restore original sky colours rather than accumulating tints.
- Improved the main-menu layout with explicit full-viewport centering and a new automated alignment assertion.
- Added focused tests: `test_city_streaming.gd`, `test_npc_population_streaming.gd`, `test_day_night_cycle.gd`, `test_weather_system.gd` and `test_grass_streaming.gd`; updated city-builder, main-menu layout, main-scene visibility and streamed-world integration regressions.
- Prepared 61 distinct task-scoped specialist definitions in 11 batches. Definitions/register are preparation only; no specialist dispatch is claimed.
- Added docs/GRAPHICS_COMPLIANCE.md with all 60 requested feature occurrences, retaining duplicate subsurface-scattering and hit-makers rows. No advanced graphics feature is marked COMPLETE without evidence.

### Verification
- City streamer: CITY_STREAMING_TESTS=PASS (partitioned geometry, bounded active chunks, local collisions and boundary eviction).
- Civilian population: NPC_POPULATION_STREAMING_TESTS=PASS (eight residents, distance unload, return reload and stable world anchors).
- Main-scene integration: STREAMED_WORLD_INTEGRATION_TESTS=PASS (terrain, forest, city, day/night and weather integration).
- Terrain lifecycle: TERRAIN_STREAMING_LIFECYCLE_TESTS=PASS including generated vertex normals.
- Day/night: `DAY_NIGHT_CYCLE_TESTS=PASS` for noon lighting, golden-hour tint, night darkness and 24-hour wrap.
- Weather: `WEATHER_SYSTEM_TESTS=PASS` for states, rain particles, player following, lightning node, quality caps, invalid-state rejection and reversible sky tint.
- Latest full build log: `C:/KYLAN/verification-weather-build.log` (exit code 0; 23 Godot script tests).

### Remaining scope / limitations
- Eight civilians currently form one Kalo starting-zone population. NPC schedules, dialogue persistence, other district populations, factions, and enemy/wildlife/traffic streaming remain unfinished.
- Active city chunks still use procedural box-based blockout buildings, not finished realistic assets or enterable interiors.
- Target-PC FPS, frame-time, RAM and visual-quality profiling have not been measured. Physical gamepad validation and full campaign playthrough remain outstanding.
- The 60 graphics feature occurrences are inventoried; most remain NOT STARTED or IN PROGRESS. Procedural grass is implemented and test-verified; rendered-scene and target-GPU verification remains pending. Golden-hour and weather logic are implemented and script-tested, but rendered-scene visual verification and target-GPU performance verification remain open. No graphical completion is claimed.

## 2026-12-29 — expanded game directive checkpoint

### Preservation and recovery
- [x] Confirmed branch `world-map/phase-1-master-geography`; existing user changes remain present and untouched except the player-interaction slice recorded below.
- [x] Verified the existing recovery checkpoint directory `C:\KYLAN-recovery\20261229-000207` still exists.
- [x] No map/geography inputs or generated outputs were modified; no destructive Git commands, commits, pushes, deployments, publishing, credentials, or paid services were used.

### Tool availability
- [x] Godot console: `4.8.stable.official.6b1d9928d`.
- [x] Claude Code CLI: `2.1.358`; OpenCode CLI: `2.6.7`; Gemini CLI: `0.74.1`. Version/help checks succeeded using the installed `.cmd` shims where PowerShell blocked `.ps1` wrappers.
- [x] OpenCode's six read-only specialist reviews completed for the first six registered domains. The repository register contains 61 Kylan-specific work packages; available `.opencode/agents` are generic specialist profiles, so no custom Kylan CLI agent execution is claimed.
- [ ] Do not use paid inference. The prior ledger records OpenCode/Gemini quota limits; check non-paid availability before any further CLI inference. Claude/Gemini PowerShell wrappers are policy-blocked; `.cmd` wrappers are the supported local route.
- [ ] No game-development router or game-specific procedural/level-design skill was found in the installed catalog. Context7 supplied Godot documentation, but noted exact 4.8 version alignment was not confirmed.

### Implemented increments
- [x] `godot/scripts/player_controller.gd`: civilian interaction selects the nearest visible resident and requires an unobstructed physics ray from the player's view.
- [x] `godot/tests/test_vertical_slice.gd`: added blocked/clear interaction assertions and verifies the aimed crosshair ray reaches the active hostile before checking mission completion.
- [x] TDD evidence for civilian interaction: focused vertical-slice test failed on the through-wall interaction assertion before implementation and passed afterward.
- [x] `godot/scripts/kivala_world_builder.gd`: replaced the full-map ocean plane at -3 m with a single indexed mesh following `geography.ocean.coastline_km` to the eastern 30 km boundary at 0 m ASL.
- [x] `godot/tests/test_streamed_world_integration.gd`: validates one quad per authoritative coastline segment, exact coast/east-edge vertices, 0 m surface height and expected eastern bounds.
- [x] TDD evidence for ocean: the focused integration test failed against the old PlaneMesh, then passed against the coast-following sea-level mesh.

### Verification
- [x] All 24 Godot 4.8 regression scripts listed in `build.ps1` passed using equivalent direct Godot CLI invocations.
- [x] Focused `res://tests/test_streamed_world_integration.gd` passed again after strengthening the coastline-vertex assertions.
- [x] Godot 4.8 headless startup passed.
- [x] Python checks passed: `test_geography.py` (6 tests), `validate_map.py` (9 tests), `test_region_metadata.py` (2 tests).
- [x] `git diff --check` passed; Git only emitted existing LF-to-CRLF notices.
- [x] Rust build and unit tests passed using the already-installed `C:\Users\User\.cargo\bin\cargo.exe` (`build --locked --offline`; `test --locked --offline`, 4 tests). Cargo was absent from PATH; no installation or PATH change was made.
- [x] The safe build wrapper was ultimately executed in a child PowerShell process with process-scoped `-ExecutionPolicy Bypass`; no machine or user execution policy setting was permanently changed.
- [ ] The ocean surface has not been visually re-captured after this change; no ocean visual-correctness or target-hardware performance claim is made.

### Specialist review checkpoint
- [x] Read-only findings K07–K12 were received from generic specialist profiles: city landmarks remain box blockouts; enterable city interiors are absent; roads lack bridge/connectivity validation; the ocean previously used the wrong level and extent (fixed above); gameplay weather remains clear-only; day/night is integrated but not persisted.
- [ ] These specialist reviews are not executions of the 61 registered Kylan CLI work packages. The register remains authoritative; no package is claimed complete without its named agent run and deliverable.

### Current completion state and next work
- [ ] The existing Perimeter Breach is a playable vertical slice, not a complete open-world action-adventure. Campaign depth, territory liberation, advanced stealth/tactics, wildlife/hunting, inventory/crafting, vehicles, dialogue progression, audio, interiors, performance profiling and Windows packaging remain incomplete as recorded above.
- [ ] Remaining first-six review follow-up: correct runtime region-label metadata, implement active-path terrain LOD, test physics collider eviction, measure grass budgets, and add forest variety/provenance checks. Ocean plane height/extent has a functionally verified fix; rendered-scene verification remains open.
- [ ] Before further CLI specialist assignments, confirm permitted non-paid inference availability; keep dispatch batches sequential and maintain separate file ownership. Do not mark any registered Kylan package complete from a generic profile review alone.


## 2026-12-29 — African savannah elephant habitat integration and QA

### Implemented
- [x] Added a single African savannah elephant to the live main scene at the validated habitat anchor 11.875 / 8.125 km.
- [x] Verified a 3×3 savannah land-cover neighbourhood and 30 m terrain footprint slope before placement.
- [x] Added a persistent world-stream anchor so the elephant's remote terrain, vegetation and collision chunk remains loaded while the player's normal 3×3 streaming radius stays bounded.
- [x] Added a direct-steering fallback for wander/flee when there is no baked NavigationRegion3D path available.
- [x] Added test_savannah_wildlife_placement.gd, test_african_elephant_wandering.gd and updated test_streamed_world_integration.gd to validate the remote habitat chunk and its collision.
- [x] Corrected an isolated-test lifecycle regression by checking is_inside_tree() before querying the SceneTree; no terrain-streaming errors remain in the final full build.

### Verification
- [x] Savannah biome, habitat anchor, terrain height, streaming chunk and collision checks pass.
- [x] Elephant wandering and fleeing tests pass without a baked navigation mesh.
- [x] Main-world streamed integration passes with nine player chunks plus the remote savannah habitat chunk.
- [x] Full build.ps1 verification passed with exit code 0 after these changes: 17 Python tests, 4 offline Rust tests, Godot 4.8 startup and all 38 registered Godot script tests.
- [ ] Visual inspection, final art approval, navmesh pathfinding, herd behaviour and Intel UHD 620 hardware profiling remain outstanding.

### Remaining wildlife and game scope
- [ ] Add habitat-population management and additional species, herds/packs, feeding/drinking, predator-prey behaviour and day/night ecology.
- [ ] Bake and test real navigation regions and collision interactions for all wildlife.
- [ ] Complete target-hardware and packaged Windows validation.

## 2026-12-29 — Kivala Ranger 4x4 live-world integration and QA

### Implemented
- [x] Completed an original Kivala Ranger Utility 4x4 asset with editable Blender source, body and wheel GLBs, reduced LOD1 meshes, 18 PBR map files (base colour, normal and roughness), four reusable physics wheels and a Godot VehicleBody3D controller.
- [x] Integrated the vehicle into the main world scene through `VehiclePlacement`; the placement routine searches for a valid Kalo City parcel, excludes building/road/shop/stall clearance zones, samples terrain height at the four corners of the 4.8 m × 2.1 m footprint, rejects steep parcels and sets the body to terrain height.
- [x] Spawned the Ranger in Kalo's market district at map coordinate 18.200 / 15.146 km (world position approximately 3200.418, 1101.115, -146.298).
- [x] Connected the existing player interaction entry point to nearest drivable vehicles without removing civilian dialogue. Enter/exit now switches the player/vehicle visibility, driver state and active camera.
- [x] Added a physics-frame wait in the vehicle integration test so RayCast/3D physics-space checks run only after the physics server registers the scene collision.
- [x] Added `test_4x4_live_world_placement.gd` to the build suite. It verifies main-scene placement, Kalo location, terrain alignment, clearance from the two market assets, chassis collision, visual model and all four wheels.
- [x] Updated asset manifests, asset library status, production report and graphics-compliance counts. Rigging, skeletal animation, PBR textures, normal maps, roughness maps and high-poly models now reflect the verified partial asset work rather than being incorrectly marked NOT STARTED.

### Verification
- [x] Focused live-world vehicle placement test passed; it confirmed Kalo location, terrain grounding, safe market clearance and complete chassis/wheel structure.
- [x] Vehicle driving test passed: 45.06 m displacement and 19.37 m/s in the test scene.
- [x] Vehicle interaction passed: player entry, driver assignment, avatar hiding, camera switch, exit and camera/player restoration.
- [x] Full `build.ps1` verification passed with exit code 0 after the vehicle and elephant habitat integrations: 17 Python tests, 4 offline Rust tests, Godot 4.8 headless startup, all 38 registered Godot script tests and `git diff --check`.
- [x] The suite included the new vehicle placement regression and the coast-following sea-level integration checks.
- [ ] Manual visual inspection and live driving on the Intel UHD 620 target PC, FPS/RAM/frame-time profiling, and packaged Windows validation remain outstanding.

### Remaining vehicle and game scope
- [ ] Add vehicle damage/repair, sound layers, traffic AI, vehicle persistence and multiple vehicle classes.
- [ ] Add terrain-specific tyre grip, suspension and handling profiles; test mud, sand, gravel, asphalt, slopes and water crossings.
- [ ] Complete additional wildlife species, navmesh pathfinding, herd behaviour, feeding/drinking ecology and target-hardware validation for the live-placed elephant prototype.
- [ ] Continue campaign, NPC/faction, mission, city interior, world streaming, graphics and release tasks listed above. The current Perimeter Breach milestone is still a vertical slice, not the finished game.

## 2026-12-29 — Campaign registry, progression and expanded persistence

### Implemented
- Added `godot/data/campaign_missions.json` with all 23 canonical main-campaign records parsed from `docs/STORY/08_MAIN_MISSION_DATABASE.md`: stable ID, title, act, act title, story region label/slug, characters, story, structured objectives, gameplay tags, outcome branches and prerequisite mission IDs.
- Reworked `campaign_mission_registry.gd` to load the data file, return defensive deep copies, expose act groupings and available-mission queries, and validate required fields, prerequisite references and ordering.
- Added `campaign_progression.gd`: prerequisite-gated mission start, active/failed/idle state, fail/retry, branch-validated completion, completion history, and validated serialization/restore.
- Integrated `CampaignProgression` into the live `KivalaWorld` main scene. A new campaign exposes M01 as available; the separate Perimeter Breach vertical slice remains the current playable encounter and is not falsely marked as M01.
- Advanced the save schema to version 4. New saves now include campaign progression, current day/night hour, weather, vehicle transform and velocity, headlight state, driver ownership, and vehicle durability. Load validates all optional records before mutating gameplay state.
- Preserved compatibility with version-one player/mission saves, version-two environment saves, and version-three campaign/vehicle saves. Version-three vehicle snapshots without the durability field migrate to a healthy vehicle. Legacy versions without campaign data leave the current campaign state unchanged.
- Added public Ranger headlight get/set accessors to support reliable state persistence.

### Verification
- `MISSION_REGISTRY_TESTS=PASS`: all 23 mission records present, stable canonical order, required data fields, valid prerequisites, first-mission gating and M01B unlock.
- `CAMPAIGN_PROGRESSION_TESTS=PASS`: prerequisite gating, active mission guard, failure/retry, successful completion, unlock, save/restore and invalid-state rejection.
- `SAVE_SYSTEM_TESTS=PASS`: player, weapon, enemy, vertical-slice mission, campaign, day/night, weather, vehicle transform/velocities/headlights, save while driving, restore driver/avatar/camera, v1/v2 migration, corrupted data and missing file.
- `STREAMED_WORLD_INTEGRATION_TESTS=PASS`: live world starts with campaign progression and only M01 available, alongside existing streaming/day-night/weather/ocean/elephant integration checks.
- New campaign registry/progression tests and narrative-state regression are registered in `build.ps1`.

### Remaining scope / limitations
- The 23 records are authoritative campaign content data plus a prerequisite/progression framework. They are **not** 23 implemented playable missions. Objective interaction scenes, mission-specific NPCs, authored environments, branching dialogue, failure/recovery gameplay, act transitions, endings and complete campaign playthrough remain unfinished.
- The prerequisite list currently encodes the documented 23-mission order. The narrative's conditional M04 choices and four endings are not yet implemented as runtime branching logic beyond the stored outcome metadata.
- Vehicle persistence currently covers world transform, linear/angular velocity, headlights and player driver ownership; vehicle damage, fuel, repairs, wheel/suspension damage and traffic state remain unimplemented.
- The full regression build after these changes is the next verification checkpoint; the focused suites above have passed.

## 2026-12-29 — Vehicle damage, collision feedback and service station

### Implemented
- Added a vehicle durability system to the Kivala Ranger 4×4: 100-point health, bounded collision damage, engine/steering degradation, disabled-at-zero state, partial/full repair, and health-changed/disabled signals.
- Vehicle physics listens for body collisions and applies damage from the pre-impact speed with a 650 ms debounce, ignoring bodies in the `vehicle_damage_exempt` group.
- Severe damage enables a low-cost CPU smoke emitter (18 particles, no shadows). Repairing above the severe-damage threshold stops the effect.
- Added an original marked Kivala service bay beside the Kalo Ranger, with a sign and interaction collider. Pressing the existing E interaction while within range repairs the nearby unoccupied, almost-stationary vehicle. Moving, occupied, out-of-range or already healthy vehicles are rejected.
- Player interaction now checks a nearby vehicle repair station before attempting vehicle entry or civilian dialogue. Raycast visibility accepts a hit on a descendant collider of an interactable root.
- Advanced save schema to version 4 to persist vehicle health in addition to the version-3 transform, velocities, headlights and driver ownership. Version-3 vehicle saves without durability migrate to full vehicle health; versions 1–3 remain supported.

### Verification
- `VEHICLE_DAMAGE_REPAIR_TESTS=PASS`: damage validation, engine-health percentage, disabled state, partial repair and full repair.
- `VEHICLE_COLLISION_SMOKE_REPAIR_TESTS=PASS`: severe-damage smoke activation, 18-particle/shadowless budget, repair smoke cleanup, high-speed collision damage and impact debounce.
- `VEHICLE_REPAIR_STATION_TESTS=PASS`: player E interaction, full repair, moving/occupied/out-of-range rejection.
- `SAVE_SYSTEM_TESTS=PASS`: vehicle transform, linear/angular motion, headlights, health, driver ownership and camera restoration; version 3 vehicle-state migration.
- `STREAMED_WORLD_INTEGRATION_TESTS=PASS`: live main scene contains the Kalo service bay in the vehicle placement hierarchy and group registry.

### Remaining scope / limitations
- Vehicle damage currently covers chassis durability, collision damage, a bounded smoke cue and reduced propulsion/steering; wheel-specific damage, tyre punctures, suspension failures, body deformation, fuel, engine temperature and repair resource costs are not implemented.
- Repair uses a fixed instant full-service interaction through the Kalo service bay; no repair animations, cost or inventory consumption are yet wired.
- Smoke is a low-cost particle effect, not physically volumetric smoke. It has not yet received a rendered close-up capture on the target PC.

## 2026-12-29 — Wildlife habitat integration regression correction

- The main-world integration test was updated for both canonical wildlife habitat anchors. The player neighbourhood remains nine chunks; the elephant retains chunk `3:4` and the lion retains chunk `3:6`, for eleven total active terrain chunks while those two remote actors are retained.
- The same retained-anchor set applies to forest/grass streaming; tests enforce a hard upper bound of eleven and verify the player neighbourhood remains loaded after traversal.
- `test_savannah_wildlife_placement.gd` now verifies both species are present at their verified map coordinates, are registered as wildlife/stream anchors and retain both habitat chunks.
- `test_streamed_world_integration.gd` passes with the service bay, elephant and lion loaded and player-driven streaming.

## 2026-12-29 — Full regression checkpoint after streaming, campaign and vehicle work

- `build.ps1` completed with exit code **0**.
- **44/44 Godot script tests passed**, including terrain/forest/grass/city/NPC streaming, two-species wildlife habitat retention, campaign registry/progression, save migrations, menu/pause, driving, vehicle collision damage/smoke, repair station interaction, market/hideout placement and height interpolation.
- Python geography acceptance: **6 passed**. Master-map regression: **9 passed**. Region metadata consistency: **2 passed**.
- Rust GDExtension offline build passed; Rust unit tests: **4 passed**.
- `git diff --check` passed; Git only reported existing LF-to-CRLF working-copy warnings on tracked files.
- Full log: `C:/KYLAN/verification-wildlife-vehicle-service-20261229.log`.
- Current branch remains `world-map/phase-1-master-geography`; no commit, push, destructive Git operation or paid provider was used.
- This is a source verification checkpoint, not a full-game completion or Windows release. Campaign runtime still needs actual playable mission objectives; side missions, complete human/wildlife populations, boat/traffic, advanced graphics effects, visual evidence and release packaging remain open.

## 2026-12-29 — First playable campaign chapter: M01 Dead Signal / Kylan Atoll

### Implemented
- Added a Kalo campaign deployment terminal using the normal player E interaction. Starting M01 deploys the player to Kylan Atoll, updates terrain/city streaming, and activates the atoll site anchor.
- Added a separate, stream-pinned Kylan Atoll ring island (outer radius 340 m) with a 150 m shallow lagoon, generated collision, eight reusable procedural palm canopies, relay tower and powered status beacons, generator shed, encrypted archive terminal, extraction pier and an original rescue skiff prop.
- Added four canonical ordered M01 objective actors matching the campaign database objective strings: reach the relay area; restore enough local power to retrieve the stored message; recover Amina's encrypted fragment; escape the atoll and reach the mainland.
- All objectives use the real player E interaction, proximity and line-of-sight checks. The generator objective lights the relay and changes the archive screen. The final extraction outcome completes M01, returns the player to the Kalo deployment position and releases the atoll terrain pin.
- Atoll terrain and objective colliders are disabled while the mission is inactive and enabled while M01 is active. Objective interactability follows the progression index so failure/retry can restore the first objective.
- Added an atoll visual/profile harness for an actual non-headless OpenGL renderer capture and 120-frame sample. Earlier atoll capture at 1280×720 measured approx. 16.62 ms average / 18.08 ms p95 before the additional palm/lagoon detail; the final relocated atoll capture is pending confirmation in this checkpoint.
- Fixed an ungulate controller integration defect in the live renderer path and added herd-follow regression coverage for leader tracking, formation offsets, settling and threat-response priority.

### Focused tests added or expanded
- `test_campaign_atoll.gd`: ring dimensions, positive-up terrain normals, collision, lagoon, palms, landmarks, rescue skiff and four objective actors.
- `test_campaign_deployment_terminal.gd`: starts available M01, moves player and prevents overlapping mission starts.
- `test_campaign_objective_interactions.gd`: sequential E interactions, distance gate, duplicate prevention and failure/retry availability.
- `test_campaign_atoll_playthrough.gd`: starts from the real main scene; deploys; activates atoll; performs all four objective interactions; checks generator beacon; verifies M01 completion, atoll deactivation, terrain-anchor release and return to Kalo.
- `test_ungulate_herd_follow.gd`: verifies herd formation offsets, target updates, idle at formation and priority of flee response.
- Save-system test continues to cover campaign objective index persistence and schema version-four vehicle/campaign state.

### Important limitations
- M01 currently uses a charter-style instant deployment and extraction interaction. The skiff is a static visual prop; a physically drivable boat and boat-handling objective are not implemented yet.
- M01’s atoll is a procedural low-poly environment. It is a functional first campaign slice, not Far Cry 6-level environmental art. The other 22 mission records are still data/progression entries, not fully playable authored missions.
- No claim is made that the entire campaign, full game, graphics brief or Windows release is complete.


### M01 offshore chunk pin and release verification
- The Kylan Atoll is centred at world `(14500, 0, 5500)`, mapping to streamed terrain chunk `3:11` on the 30 km grid.
- The full M01 playthrough test now asserts chunk `3:11` is retained when the player deploys, and that it is released after extraction while the three remote wildlife habitat anchors remain.
- This specifically validates that the mission-only terrain is streamed in and out without losing the elephant, lion and hippo habitat chunks.

## 2026-12-29 — Verified full regression after M01 and interaction fixes

- `build.ps1` completed successfully with exit code **0**.
- **49/49 registered Godot tests passed**.
- Python geography acceptance: **6 passed**.
- Python master-map regression and region metadata consistency suites passed.
- Rust GDExtension offline build passed; Rust unit tests: **4 passed**.
- `git diff --check` passed (only Git LF/CRLF informational warnings were emitted).
- Full verification log: `C:/KYLAN/verification-final-resume-20261229.log`.
- The run includes the fixed main-world wildlife anchor node path, civilian/terminal facing priority, full M01 playthrough and mid-mission save/resume, four campaign objective tests, vehicle collision/damage/repair/service-bay tests and ungulate herd-follow coverage.
- No commit or push was performed; branch remains `world-map/phase-1-master-geography`.

### Interaction regression correction
- Campaign terminals and objective actors now require the player to face them before they can consume the E interaction. This prevents the deployment terminal behind the player at the starting location from intercepting nearby civilian dialogue.
- Kalo deployment terminal orientation now points the deployed player toward the first relay objective. The M01 playthrough test turns toward the terminal before deployment and toward each objective before interaction.
- `test_vertical_slice.gd` passes with opaque-wall blocking and civilian interaction restored.

## 2026-12-29 — First-person rifle feedback

### Implemented
- Added `first_person_weapon_view.gd`, attached to the player camera by the existing `WeaponController`.
- Builds an original low-poly first-person rifle from reusable primitive meshes: stock, receiver, handguard, barrel, muzzle, magazine, pistol grip, optic rail, sights, charging handle and rails. Adds lightweight sleeve/cuff/glove geometry for both hands to avoid a floating weapon. View-model parts do not cast shadows, keeping this affordable for the Compatibility renderer.
- Every successful shot triggers a short emissive muzzle flash and shadowless muzzle light.
- Added spring-damped position/rotation recoil using bounded 1/120-second integration substeps, so unusually slow frames do not reverse or destabilise the impulse.
- The HUD now shows a brief hit marker only on the weapon's `target_hit` signal; firing into empty space does not show a hit.
- Added `test_first_person_weapon_feedback.gd` and registered it in the production test suite.

### Focused verification
- First-person weapon feedback test passes: model assembly, flash/light activation, visible recoil impulse, return-to-rest, visual effect expiry, confirmed-hit marker and miss suppression.
- Existing 49-test checkpoint log remains at `verification-final-resume-20261229.log`; the newly registered combat-feedback test increases the production gate to 50 tests and requires a fresh full run.

## 2026-12-29 — 50-test combat-feedback checkpoint

- `build.ps1` completed with exit code **0**; **50/50 Godot tests passed**.
- Python geography acceptance (6), master-map regressions (9), region metadata consistency (2), Rust offline GDExtension build and Rust unit tests (4) passed.
- `git diff --check` passed; Git emitted only LF-to-CRLF informational warnings.
- Full log: `C:/KYLAN/verification-weapon-feedback-20261229.log`.
- Added and passed `test_first_person_weapon_feedback.gd`, covering camera-mounted rifle assembly, muzzle flash/light, recoil and recovery, actual target-hit marker and no marker on a miss.
- Rendered QA capture: `C:/KYLAN/qa-first-person-rifle-feedback.png` (1280×720, Intel UHD 620, OpenGL Compatibility; view model, muzzle flash and HUD hit marker were all reported visible by the capture harness).
- The weapon model and arms use untextured low-poly primitive geometry; sleeves/gloves are static capsule segments, not skinned animated hands. This is a functional first-person presentation upgrade, not finished photorealistic weapon art or final hand animation.


### OpenGL visual QA after rounded first-person arm pass
- Replaced box sleeves/gloves with low-poly capsule forearm, cuff and glove segments; the focused weapon-feedback test now asserts the rounded geometry types.
- Fresh OpenGL Compatibility capture was rendered by the Intel UHD 620 at 1280×720: `C:/KYLAN/qa-first-person-rifle-feedback.png`.
- Capture harness confirmed `view_model_present=true`, `sleeves_present=true`, `muzzle_flash_visible=true`, `hit_marker_visible=true`, `pause_panel_visible=false`, a successful damage event, and PNG error code 0.
- The result remains deliberately low-poly and static. Animated skeletal hands/arms and detailed weapon materials are outstanding.
## 2026-12-29 — Kivala Executive LX luxury SUV integration

### Implemented
- Added the Kivala Executive LX luxury SUV asset from the documented CC0 source, with a Blender source, separated body/wheel GLBs, body LOD1, and a procedural low-cost wheel LOD.
- Added a Godot 4.8 `VehicleBody3D` scene with four physics wheels, chassis collision, camera rig, headlights/brake lights, and the shared vehicle health/damage/repair/entry/exit controller behaviour.
- Added `ExecutiveSUVPlacement` to the live main world. It waits for the existing Kivala Ranger 4x4, samples the Kalo terrain, checks city membership and clearance, then places the luxury SUV in the Kalo market district.
- Added an asset manifest and dedicated scene/live-world acceptance tests.

### Verification
- `kivala_executive_suv_test.gd`: PASS (scene load, body and LOD, four wheel nodes and LOD, camera, lights, damage/repair and player entry/exit).
- `test_executive_suv_live_world_placement.gd`: PASS (main scene, Kalo placement, clearance from utility 4x4, body, chassis and four physics wheels).
- `test_4x4_live_world_placement.gd`: PASS after the new SUV integration (existing utility 4x4 remains correctly placed and drivable).
- Test logs: `tools/asset_production/executive_suv_live_world_test.log` and `tools/asset_production/utility_4x4_regression_after_suv.log`.

### Remaining work
- Resolve GLB external texture UID warnings (Godot currently falls back to the valid texture paths).
- Capture and inspect the SUV in the live OpenGL Compatibility renderer; the available preview is a model preview, not live-world visual QA.
- Exercise acceleration, steering, braking and suspension under real input, and profile on Intel UHD 620 / 8 GB RAM.
- The SUV is one integrated vehicle asset; the wider multi-town, outpost, wildlife and vehicle production directive remains substantially incomplete.

### Final verification after luxury SUV physics correction
- Corrected all four SUV wheel pivots to the same positive suspension height convention used by the verified Kivala Ranger. The initial drive test exposed the incorrect wheel pivot placement; the corrected SUV now drives under physics force.
- Added `test_executive_suv_drive.gd` to `build.ps1`. The SUV moved **59.18 m** and reached **25.22 m/s** in the headless physics acceptance test, with all four wheels initially reporting ground contact.
- Fresh complete verification: **55/55 Godot tests passed**, all **3 Python suites passed** (6 geography, 9 master-map, 2 region metadata tests), Rust offline build passed, Rust unit tests passed, and `git diff --check` passed.
- Full log: `C:/KYLAN/verification-executive-suv-final-20261229.log`.

## 2026-12-29 — M01B Bandari chapter, campaign save schema and 58-test acceptance

### Implemented
- Added the playable M01B campaign chapter **No Safe Harbor** at Bandari on the Eastport coast. The Kalo deployment terminal now selects the next prerequisite-satisfied route; M01B remains locked until M01 is completed.
- Added the Bandari port-workers' office and a visible low-poly Nuru Bakari figure with an in-world dialogue cue, fish market stalls, quay, cargo containers and gantry crane, port ledger office, stranded-family holding area, and forest-side civilian relief district.
- Added two explicit player paths: escort the stranded families to the safe district, or proceed without rescuing them. The selected route writes `civilian_rescue` and trust state into the M01B campaign context. The safe-district objective is available only after the family group has arrived and settled.
- Added the port ledger interaction and cargo-manifest evidence identifying Ironclad Risk Group (IRG) under its documented public cover. The final objective completes M01B and returns Jabari to the saved mainland/Kalo transform.
- Campaign progression nested schema is now version 2. It serializes the return transform and per-mission choice context inside the existing top-level save version 4; schema-one campaign snapshots still migrate without inventing a return location or choices.
- Fixed the campaign HUD lifecycle so starting a new mission clears the previous mission's completion banner; failed/retried missions also display the correct state.
- Moved the Bandari port cluster onto the mapped flat beach terrace (approximately 150 m elevation); the inland relief point remains on dense forest. Site tests assert landcover and elevation at the actual port/deployment points.
- Added low-poly canopy supports, stocked fish stalls, glazed office windows and a cargo gantry crane. Rendered the M01B port and cargo-yard QA captures using Godot 4.8 OpenGL Compatibility on Intel UHD 620: `C:/KYLAN/qa-m01b-bandari-port.png` and `C:/KYLAN/qa-m01b-bandari-cargo-yard.png` (1280×720).

### Verified
- `test_campaign_bandari_site.gd`: PASS (dormant/active site state, six objective/choice actors, beach/forest terrain classes, port details, Eastport streaming anchor).
- `test_campaign_bandari_playthrough.gd`: PASS for both escorted and skipped civilian paths, Nuru contact, safe-zone arrival gate, recovered ledger, IRG manifest, saved choice/return transform, mission completion and Kalo return.
- `test_campaign_deployment_terminal.gd`: PASS for M01 start, return transform persistence, M01B prerequisite unlock and site handoff.
- `test_campaign_hud.gd`: PASS for active, completed, next mission, failed and retry banner states.
- Full production `build.ps1`: exit code 0, **58/58 Godot tests passed**, 6 Python geography acceptance tests, 9 master-map regressions, 2 region metadata consistency tests, offline Rust GDExtension build and 4 Rust unit tests all passed. `git diff --check` passed. The Git line-ending messages are informational.
- Full log: `C:/KYLAN/verification-final-58-tests-20261229.log`; summary: `C:/KYLAN/verification-final-58-tests-20261229.summary.json`.

### Quality and remaining scope
- Bandari's new structures and people are low-poly blockout/primitive assemblies; this is a playable mission and interaction pass, not final photorealistic environment art, detailed character rigging, or finished animation. The screenshots show the current Compatibility-renderer blockout.
- M01 and M01B are the only fully implemented main campaign chapters. The other canonical mission records remain narrative metadata, not playable missions. M01C, The Green Line, is the next implementation target.

## 2026-12-29 — Kivala Community Health Centre

### Implemented
- Created an original Blender 5.3.1 civic health-centre model and source file: `art_source/architecture/kivala_community_health_centre.blend`.
- Exported `godot/assets/architecture/kivala_health_centre/kivala_community_health_centre.glb` with 213 mesh instances and 12 materials.
- Generated 36 256×256 PBR texture maps across base colour, normal and roughness channels. These are procedural subtle-variation maps; hand-painted/scanned surface detailing remains an art-quality improvement.
- Added accessible ramp and entrance, window openings, security grilles, roof and gable infill, rainwater tank, solar panels, signage, reception and examination furniture.
- Added reusable Godot scene with 16 compound collision shapes and a terrain-aware placement component. Main world now places the health centre in Kalo at map 18.540, 15.480 km, with clearance checks against city geometry and existing placed assets.
- Added a Blender preview render and an asset manifest.

### Verification
- Blender export completed with exit code 0 (`tools/asset_production/health_centre_blender_export.log`).
- Godot 4.8 import/reimport completed with exit code 0 (`tools/asset_production/health_centre_reimport_final.log`).
- `test_kivala_community_health_centre.gd`: PASS — 213 meshes, 12 materials, 16 collision shapes, walkable entrance, collidable exterior wall and clear side window opening.
- `test_health_centre_live_world_placement.gd`: PASS — live Kalo city placement, GLB and collision presence, 213 mesh instances.

### Remaining work
- Build and validate a reduced-distance LOD.
- Inspect a live Godot/OpenGL renderer capture and manually traverse the building.
- Add interactive doors and improve hand-authored surface wear/aging.
- The larger four-town, outpost, wildlife and vehicle production directive remains incomplete.

### Complete verification gate after health-centre integration
- `build.ps1` completed successfully with exit code 0.
- **58/58 Godot tests passed**, including the two new health-centre asset and live-placement acceptance tests.
- **17/17 Python tests passed** across geography (6), master-map regressions (9), and region metadata (2).
- Rust offline GDExtension build and Rust unit-test stages both passed.
- `git diff --check` passed. No commit, push, reset, stash or world regeneration was performed.
- Full verification log: `C:/KYLAN/verification-health-centre-20261229.log`.
- The first Eevee preview refresh hit the Intel UHD 620/Vulkan fallback issue; switched the preview-only render to Blender Workbench and successfully regenerated the final gable-infill preview at 960×720. Live Godot renderer visual sign-off is still outstanding.

### Health-centre LOD optimization
- Added a batched distant GLB representation. LOD0 retains 213 mesh instances; LOD1 removes small trim/repeated details and batches remaining geometry into 11 mesh instances (about 94.8% fewer mesh nodes than LOD0).
- Added a Godot LOD controller switching at 85 m and updated the asset scene to load both representations.
- Expanded the focused test to assert both LOD mesh counts, the 85 m transition, entrance clearance, wall collision and open window collision.
- Focused tests passed after LOD integration: `KIVALA_HEALTH_CENTRE_TESTS=PASS LOD0=213 LOD1=11 total_meshes=224 materials=23 collision_shapes=16 transition=85m`; live-world placement test also passed.

### Final verification after two-level health-centre LOD
- Fresh `build.ps1` run completed with exit code 0.
- **60/60 Godot tests passed**, including the LOD0/LOD1 mesh-budget and 85 m transition checks plus live-world placement.
- **17/17 Python tests passed** (6 geography, 9 master-map, 2 region metadata).
- Rust offline GDExtension build and Rust unit tests passed; `git diff --check` passed.
- Full log: `C:/KYLAN/verification-health-centre-lod-20261229.log`.

## 2026-12-29 — M01C Green Front playable chapter and 60-test acceptance

### Implemented
- Added playable M01C **The Green Line** at the Bandari outskirts / former Kivala Wildlife & Forest Service (KWFS) Ranger Station approach. It becomes the next Kalo terminal route only after both M01 and M01B are complete.
- Added the former KWFS field station, missing-register cache, displaced-household camp, Green Front Safehouse, four interaction actors and a low-poly Leah Wambui figure.
- The player recovers the missing KWFS register, hears Leah's canonical community-first dialogue, starts the household relocation, escorts the group to the safehouse and hands the register to Leah.
- Leah's handoff is gated on both register recovery and confirmed household arrival. The successful route records `leah_trust=1`, `kwfs_register_delivered_to_leah=true` and `ndovu_route_unlocked=true`; M02 becomes available only after M01C completion.
- Added M01C save/resume coverage in the real top-level version-4 save test. It now snapshots an active M01C after register recovery and verifies that the completed M01/M01B history, objective index, M01B civilian-rescue choice, M01C register evidence, Leah dialogue progress and Green Front return transform survive save/load. Versions 1–3 migration remains covered.

### Verified
- `test_campaign_green_front_site.gd`: PASS (dormant/active site, former station, register cache, displaced households, safehouse, Leah, four objective actors, dense-forest landcover and streamed anchor).
- `test_campaign_green_front_playthrough.gd`: PASS (Leah dialogue, register recovery, household escort/arrival, gated handoff, trust, Kivu-Nyika unlock, save/restore and Kalo return).
- `test_campaign_deployment_terminal.gd`: PASS (M01 → M01B → M01C prerequisite order, fresh return transforms, site handoff and no overlapping mission deployment).
- `test_save_system.gd`: PASS with the live M01C campaign state and choices stored in top-level save version 4; legacy migration tests also pass.
- Full production `build.ps1`: exit code 0, **60/60 Godot tests passed**, 6 Python geography acceptance tests, 9 master-map regressions, 2 region metadata checks, offline Rust GDExtension build and 4 Rust unit tests passed. `git diff --check` passed; only informational line-ending warnings remain.
- Full log: `C:/KYLAN/verification-final-60-tests-20261229.log`; summary: `C:/KYLAN/verification-final-60-tests-20261229.summary.json`.

### Quality and remaining scope
- Green Front's structures and people use low-poly primitive blockout assets. The chapter's objectives, choices, persistence, terminal routing and streamed site are playable, but it is not final photorealistic architecture, character rigging, facial animation or finished cinematic art.
- M01, M01B and M01C are the only fully playable main campaign chapters. The remaining canonical records are story/mission metadata, not playable levels. M02 **Roots & Smoke** is the next implementation target.

## 2026-12-29 — Kivala Community Primary School

### Implemented
- Created an original three-classroom rural primary-school compound in Blender 5.3.1, including classroom furniture, chalkboards, a continuous veranda, accessible ramp, assembly pavilion, flagpole, rainwater tank, separate sanitation block, playground markings and perimeter fence.
- Saved the Blender source at `art_source/architecture/kivala_community_primary_school.blend` and exported the detailed GLB at `godot/assets/architecture/kivala_primary_school/kivala_community_primary_school.glb`.
- LOD0 has 440 mesh instances; batched LOD1 has 10 mesh instances, with a Godot 95 m visibility transition. The school uses the shared PBR library (36 embedded base-colour, normal and roughness maps across 12 materials).
- Added a reusable Godot scene with 36 compound collision shapes and terrain-aware live placement in Kalo at map 18.030, 15.720 km, with clearance checks against city geometry and existing placed assets.
- Added an inspected Blender Workbench preview and an asset manifest.

### Verification
- Blender LOD0 and LOD1 exports completed successfully.
- Godot 4.8 imported the school GLBs and loaded the scene.
- `test_kivala_community_primary_school.gd`: PASS — 440 LOD0 meshes, 10 LOD1 meshes, 36 collision shapes, 95 m transition, walkable central classroom entrance and collidable side wall.
- `test_primary_school_live_world_placement.gd`: PASS — school placed in live Kalo with both LODs and collision present.
- Fresh complete `build.ps1`: **62/62 Godot tests passed**, **17/17 Python tests passed**, both Rust build/test stages passed, and `git diff --check` passed. Exit code 0.
- Full verification log: `C:/KYLAN/verification-primary-school-20261229.log`.

### Remaining work
- Add manual Godot renderer inspection and in-game traversal, interactive doors and classroom lighting checks.
- Build additional settlement, civic, industrial and outpost architecture; the multi-town, wildlife and full vehicle directives remain incomplete.

## 2026-12-29 — Kivala Agricultural Produce Depot

### Implemented
- Built an original industrial/agricultural warehouse with two roller-shutter loading bays, raised loading docks, separate office annex, three grain silos, elevated conveyor, roof extraction fans, rainwater goods, security lighting, produce pallets/crates/sacks, loading-yard markings and perimeter fencing.
- Saved Blender source at `art_source/architecture/kivala_agricultural_produce_depot.blend`; exported LOD0 with **367 mesh instances** and batched LOD1 with **10 mesh instances**.
- Reused and embedded the shared PBR library: 11 materials and 33 base-colour/normal/roughness maps.
- Added a Godot 4.8 scene with 17 compound collision shapes and 110 m LOD transition. Terrain-aware placement puts the depot in Kalo at map 19.350, 15.050 km, checking clearance from roads, generated buildings and other placed assets.
- Added an inspected Blender Workbench preview, asset manifest, and two acceptance tests.

### Verification
- Blender LOD0 and LOD1 exports passed.
- Godot 4.8 import passed.
- `test_kivala_agricultural_produce_depot.gd`: PASS — 367 LOD0 meshes, 10 LOD1 meshes, 17 collision shapes, 110 m transition, open loading bay and collidable warehouse wall.
- `test_produce_depot_live_world_placement.gd`: PASS — depot placed in live Kalo with both LODs and collision present.
- Fresh complete `build.ps1`: **64/64 Godot tests passed**, **17/17 Python tests passed**, both Rust build/test stages passed, and `git diff --check` passed. Exit code 0.
- Full verification log: `C:/KYLAN/verification-produce-depot-20261229.log`.

### Remaining work
- Add live Godot renderer inspection and vehicle loading/unloading interactions.
- Build additional industrial, residential, commercial and outpost assets; all four towns, wildlife species, and the complete vehicle fleet are still outstanding.

## 2026-12-29 — Agricultural Produce Depot and 64-test production gate

### Verified production checkpoint
- Fresh `build.ps1` completed successfully with exit code 0.
- **64/64 Godot tests passed**, including the new agricultural produce depot asset and live-world placement checks, M01/M01B/M01C campaign playthroughs, save migration/resume, vehicle repair and wildlife/streaming coverage.
- **17/17 Python tests passed**: 6 geography acceptance tests, 9 master-map regressions and 2 region-metadata checks.
- Offline Rust GDExtension build passed; Rust unit tests passed (4/4).
- `git diff --check` passed. Existing line-ending notices are informational. No commit, push, reset, stash, merge, or world regeneration was performed.
- Full verification log: `C:/KYLAN/verification-kylan-final-20261229.log`; summary: `C:/KYLAN/verification-kylan-final-20261229.summary.json`.
- The 12-chunk main-world streaming integration test passed on a fresh rerun after an earlier transient failure; the successful full gate also passed it.

### Current campaign scope
- M01 Blackout Atoll, M01B Bandari and M01C Green Front are the three playable main-campaign chapters.
- Remaining canonical mission entries are still metadata, not implemented playable chapters. M02 Roots & Smoke is the next planned chapter; do not mark the whole game complete.

### Visual and release limitations
- The atoll renderer screenshot/profile and complete visual sign-off still need a fresh run after the latest island changes.
- The game is not yet a finished full campaign or release build. Remaining work includes the other main missions, side missions, polished character/vehicle animation, expanded interiors/interactions, broader AI/faction systems, full input/settings coverage, and Windows export validation.


## 2026-12-30 — M02 Canopy Fire, first-person weapon feedback and 69-test production gate

### Implemented and integrated
- Added playable M02 **Canopy Fire** at Tembwe, a forest-edge settlement. Kalo's deployment terminal exposes M02 only after M01 Blackout Atoll, M01B No Safe Harbor and M01C The Green Line are complete.
- Added the Tembwe village, community grain store, Nalia Tembwe, Elder Njoroge and the village records shelter, two active forest-edge fire fronts and water-point response interactions, resident evacuation group, protected safe zone, Red Dust relocation evidence and optional hostile lookout.
- M02 objective flow requires starting the resident evacuation, suppressing both fire fronts, confirming residents are safe, preserving village records and tracing the Red Dust payment evidence. Community trust, fire response, records preservation and payment-trail choices are recorded in campaign progression.
- M02 restores fire and evacuation state from campaign save data, activates its terrain chunk only during deployment, enables the optional lookout only while active, and returns the player to the saved Kalo transform after completion.
- Added the live main-world deployment regression proving the Kalo terminal unlocks and deploys M02 and pins Tembwe's forest terrain chunk `6:4`.
- Added a procedural first-person rifle view model with low-poly arms/gloves, rifle components, a short-lived muzzle-flash mesh and light, spring-damped recoil, and a HUD hit-confirmation marker that appears on hits and expires. Misses do not trigger the hit marker.

### Verification — fresh full gate on 2026-12-30
- `build.ps1` completed with exit code 0. Summary: `C:\KYLAN\verification-kylan-current-20261230.summary.json`; full log: `C:\KYLAN\verification-kylan-current-20261230.log`.
- **69/69 registered Godot tests passed**, including the live M02 Tembwe deployment and complete automated M02 objective playthrough, M01/M01B/M01C playthroughs, save/migration, weapon feedback, streaming, wildlife, vehicle, civic-building and interaction regressions.
- Python geography acceptance tests (6), master-map regression tests (9) and region metadata consistency tests (2) passed: **17/17 Python tests**.
- Rust GDExtension offline build passed; Rust unit tests passed: **4/4**.
- Godot 4.8 main-scene headless startup passed. `git diff --check` passed. No world-data regeneration was performed.
- The streamed-world integration test passed in the fresh full gate; its earlier failure in the previous log was not reproduced in the isolated rerun or the full gate.
- Branch remained `world-map/phase-1-master-geography`, one commit ahead of `origin/main` at the verification snapshot. No commit, push, merge, rebase, reset, stash or deployment was performed.

### Quality and remaining scope
- M02's authored story interactions and progression are automated-test verified, but the Tembwe village, forest, fires and people remain procedural/low-poly production assets rather than final high-detail environment art, character animation or cinematic presentation.
- The first-person weapon feedback is procedural and low-cost; no claim is made for final weapon animation, audio, shell ejection, reload choreography, multiplayer replication or target-hardware visual performance.
- The four playable main-campaign chapters are M01, M01B, M01C and M02. The other canonical campaign records and side missions are not thereby implemented. The complete game, full campaign ending, broader faction/NPC simulation, traffic, wildlife ecology, interiors, full settings/input remapping, target-hardware profiling and Windows export/release remain outstanding.
- This passing source verification gate is not a packaged Windows release and does not establish final Intel UHD 620 performance or competition readiness.


## 2026-12-30 — M02A Smoke on the Ridge and 75-test production gate

### Implemented
- Added playable M02A **Smoke on the Ridge** at the Tembwe boundary / Wanyaga foothills, using validated dense-forest raster cells and streamed terrain chunk `5:4`.
- Added two masonry homesteads with sheet-metal roofs and verandas, a village records shelter, archive shelving, a revised-survey evidence point, three connected footpaths and a lightweight 12-instance forest backdrop.
- Added an original land-register interaction, two distinct household testimony interactions and the revised mining survey interaction. The second household interview is required before the survey objective unlocks; repeat interviews are rejected.
- Persisted original-register recovery, each household interview and revised-survey recovery in campaign mission choices. The playthrough test round-trips progression after the first testimony and verifies both records survive.
- Integrated the dormant Ash Line site into the main world and registered M02A at the Kalo deployment terminal. The mission is prerequisite-gated after M02 Roots & Smoke, activates its forest chunk while deployed and returns the player to the saved Kalo transform on completion.
- Added three automated regressions: `test_campaign_ash_line_site.gd`, `test_campaign_ash_line_playthrough.gd` and `test_campaign_ash_line_live_deployment.gd`. Updated main-world streaming integration and `build.ps1`.

### Verification
- TDD RED: the new site acceptance test first failed because `campaign_ash_line_site.gd` did not exist. TDD GREEN: the site, playthrough and live-deployment tests now pass.
- Focused tests passed for dense-forest site placement, original register, two unique household interviews, duplicate-interview rejection, save/restore, revised-survey completion, Kalo return, Kalo-terminal prerequisite routing and chunk `5:4` retention.
- Fresh full `build.ps1` completed with exit code 0: **75/75 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m02a.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m02a.summary.json`.

### Quality and remaining scope
- M02A's mission interactions, prerequisites, streaming activation and progression are test-verified. Its environment is still a low-poly procedural blockout; final art, bespoke character models/animation, voice/dialogue audio, authored terrain dressing and visual sign-off remain outstanding.
- Campaign chapters M01, M01B, M01C, M02 and M02A now have playable mission flows. Remaining campaign records, side missions, broader faction simulation, complete world interactions, target-PC profiling and Windows release packaging remain unfinished.


## 2026-12-30 — M02B Chain of Custody and 78-test production gate

### Implemented
- Added playable M02B **Chain of Custody** at the Kirinyaga Town abandoned Military Police substation, placed in the Kivala Highlands forest-edge raster and streamed chunk `8:6`.
- Added the substation control building, MP insignia panel, perimeter fence, generator, K.C. contact, damageable IRG saboteur and two manifest evidence choices (original or verified copy).
- Added the mission flow: reach the substation, contact K.C. and preserve the manifest, then extract either the original record or verified copy. The optional saboteur can be neutralised with the existing damageable enemy controller.
- Added K.C.'s companion-contact behaviour: after the manifest is secured, K.C. follows Jabari; on successful mission completion she is reparented into the persistent world and registered in `campaign_contacts` and `campaign_companions`.
- Persisted the manifest-preserved flag, K.C. trust, evidence type and optional saboteur-neutralised outcome in campaign progression. Active M02B save restoration reactivates the substation and resumes K.C.'s follow state.
- Integrated the dormant site into the main world and Kalo deployment terminal after M02A. Added site, full playthrough and live-deployment tests, plus top-level save/restore coverage for M02A and M02B.

### Verification
- Focused M02B site, playthrough and live-deployment tests passed. The playthrough verifies optional saboteur neutralisation, substation access, K.C. interaction, manifest preservation, trust, verified-copy extraction, persistent companion registration and return to Kalo.
- `test_save_system.gd` passed with top-level save/restore coverage for M02A household evidence and M02B K.C. manifest/trust/companion state.
- Fresh full `build.ps1` completed with exit code 0: **78/78 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m02b.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m02b.summary.json`.

### Quality and remaining scope
- M02B is a test-verified playable mission flow with a working damageable hostile and a persistent companion contact. The substation and K.C. character are procedural low-poly blockouts; final rigged character animation, voice acting, authored combat encounter, cover/stealth routes, weapon/audio polish and visual sign-off remain outstanding.
- M01, M01B, M01C, M02, M02A and M02B now have playable mission flows. The remaining campaign entries, side missions, deeper companion/faction AI, full world simulation, target-PC profiling and Windows export/release remain unfinished.


## 2026-12-30 — M03 Ghost of 2021 and 81-test production gate

### Implemented
- Added playable M03 **Ghost of 2021** at the Solis Plateau / Wanyaga Rail Depot in the Iron Ridge forest-edge region, using validated terrain cells and streamed chunk `8:8`.
- Added the rail depot office, loading platform, 95-m rail segment with sleepers, freight wagon and wheel assemblies, survey archive, Samuel's field-journal evidence point, Colonel Grace Oduor, two detained-officer figures and two distinct officer-handling choices.
- Reused the persistent K.C. companion from M02B: she is brought into the active rail-depot site, identifies the discrepancy in the arms-transfer record, and remains a following companion after the mission. Fixed cross-site interaction-state ownership so a previously completed site cannot disable a companion after it has been reparented into a later mission.
- M03 requires K.C.'s transfer discrepancy before the correct rail archive can be located, then requires recovery of Samuel's 2021 journal, and finally lets the player release the detained officers after statements or request formal review. The choice records `officer_handling`, `grace_trust` and `kc_trust`.
- Integrated M03 into the main world and Kalo deployment terminal after M02B. Added dormant site registration, mission deployment and streaming tests.
- Extended top-level save-system regression coverage through M03: K.C.'s discrepancy, archive location, journal recovery, active objective and companion-follow state are saved and restored.

### Verification
- TDD RED: the M03 site test first failed because the mission site script did not exist. TDD GREEN: M03 site, full playthrough and live deployment tests passed after integration.
- Focused checks passed for the Iron Ridge location, rail yard, journal, K.C. handoff, archive gating, officer choice, K.C./Grace trust, companion persistence, Kalo return and chunk `8:8` streaming.
- Top-level save-system test passed for M01, M01B, M01C, M02, M02A, M02B and M03 mission state, including the existing v1/v2/v3 migrations and corrupt/missing-save handling.
- Fresh full `build.ps1` completed with exit code 0: **81/81 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m03.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m03.summary.json`.

### Quality and remaining scope
- M03 is a test-verified mission flow. The depot, freight wagon, Colonel Grace and detained officers are still procedural low-poly blockouts; final rail assets, rigged character animation, dialogue, voice/audio, stealth routes and polished combat/choice cinematics remain outstanding.
- M01, M01B, M01C, M02, M02A, M02B and M03 now have playable mission flows. M03A and later campaign chapters, side missions, full companion/faction systems, target-hardware profiling and Windows export/release remain unfinished.


## 2026-12-30 — M03A A Name in the Dust and 85-test production gate

### Implemented
- Added playable M03A **A Name in the Dust** at the Wanyaga Highlands seasonal-workers' settlement, using validated dense-forest raster cells and streamed terrain chunk `8:6`.
- Added modular prefabricated worker accommodation with masonry bases and corrugated roofs, a weatherproof clerk-document cache, water tank, clinic shelter, notice board, former records clerk, Leah's legal-aid desk and the witness-protection interaction points.
- Added the four-step investigation/escort flow: find the clerk, establish credibility using Samuel's M03 journal, protect the testimony, and escort the clerk to legal aid to preserve a second copy.
- Added a real alternative outcome: if the player leaves the clerk unprotected, the clerk withdraws, the second copy is not preserved and the evidence remains corroborative (evidence strength 1). Protecting and escorting the clerk preserves the second copy and stronger evidence (evidence strength 2).
- Added a follow/escort controller for the former records clerk. On the protected route, the witness is transferred into the persistent world and registered in `protected_witnesses`; on the withdrawal route, the clerk withdraws from the settlement.
- Integrated M03A as the next Kalo deployment-terminal route after M03. Updated main-world dormant-site/streaming integration and added protected-route, withdrawal-route and live-deployment tests.
- Extended top-level save-system coverage through M03A: witness-protection state, evidence strength, current objective and escort-follow state restore correctly, and the restored mission can finish the legal-aid handoff.

### Verification
- TDD RED: the M03A site test first failed because the site script did not exist. TDD GREEN: site, protected-witness playthrough, withdrawal branch, live deployment and top-level save/restore tests passed.
- Fresh full `build.ps1` completed with exit code 0: **85/85 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m03a.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m03a.summary.json`.

### Quality and remaining scope
- M03A's protected and withdrawal branches are test-verified. The settlement, clerk, legal-aid contact and props remain procedural low-poly blockouts; final character art/rigs, voice acting, dialogue scenes, authored settlement dressing and cinematic presentation remain outstanding.
- M01, M01B, M01C, M02, M02A, M02B, M03 and M03A now have playable mission flows. M03B and later chapters, side missions, complete companion/faction simulation, target-hardware performance profiling and Windows export/release remain unfinished.


## 2026-12-30 — M03B Old Growth / Ranger Station 4 and 89-test production gate

### Implemented
- Added playable M03B **Old Growth** at Ranger Station 4 in the Kivu-Nyika forest, using validated dense-forest raster cells and streamed terrain chunk `7:4`.
- Added a ranger-station office, radio mast, solar panel, vehicle bay and Ranger 4x4 blockout, wildlife-monitoring tower, three trail cameras, monitoring-drive archive, community land-record terminal, Ranger Tariq and two publication choices.
- Mission flow recovers the wildlife-monitoring drives, compares them with the M03A community land-record copy, and then chooses whether to publish immediately or wait for corroboration.
- The land-record comparison derives corroboration strength from the M03A witness outcome: a preserved legal-aid copy supplies stronger corroboration; a withdrawn witness leaves weaker corroborative evidence.
- The immediate-publication route records public release and Ranger Tariq's trust. The wait route holds public release and improves Leah's trust. Both routes are covered by separate tests.
- Integrated Ranger Station 4 into the main world, Kalo deployment terminal and dormant-site streaming checks. Extended top-level save/restore coverage through M03B's recovered drives, land-record comparison and evidence strength.

### Verification
- TDD RED: the M03B site test first failed because the Ranger Station 4 site script did not exist. TDD GREEN: station site, wait-for-corroboration playthrough, immediate-publication alternate branch, live deployment and save/restore tests passed.
- Focused tests passed for Kivu-Nyika dense-forest placement, Ranger Station 4 assets, monitoring-drive recovery, land-record comparison, both publication outcomes, evidence strength, Kalo return and chunk `7:4` streaming.
- Fresh full `build.ps1` completed with exit code 0: **89/89 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m03b.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m03b.summary.json`.

### Quality and remaining scope
- M03B is a test-verified evidence/publication mission. Ranger Station 4, its monitoring tower, vehicle and Ranger Tariq remain procedural low-poly blockouts; final models, wildlife camera footage/visual playback, voice/dialogue, authored forest dressing and cinematic presentation remain outstanding.
- M01, M01B, M01C, M02, M02A, M02B, M03, M03A and M03B now have playable mission flows. M04 and later campaign chapters, side missions, full faction simulation, final art/animation, target-hardware profiling and Windows export/release remain unfinished.


## 2026-12-30 — M04 The Hard Choice and 92-test production gate

### Implemented
- Added playable M04 **The Hard Choice** at the Mawingu safehouse in Kalo City, using validated urban raster cells and streamed chunk `5:7`.
- Added the Mawingu safehouse, operations table, radio rack, Broadcast Hill antenna, Quarry 9 lead board, Amina transfer console, Tariq broadcast console, K.C. secure field-link prop and evidence-chain vault.
- Added two mutually exclusive, persistent campaign branches. **Branch A** prioritises rescuing Amina, records her safehouse location and defers the broadcast. **Branch B** protects Tariq's broadcast first, records Amina as moved and sets the M04D later-recovery unlock flag.
- Both branches require the final evidence-chain protection interaction and are recorded as distinct `A`/`B` mission-history outcomes.
- Integrated M04 into the main world and Kalo deployment terminal after M03B. Added site, full two-branch playthrough, live-deployment and save/restore coverage. The save-system regression restores branch B, the broadcast state and M04D unlock flag, then completes the branch with the correct history.

### Verification
- TDD RED: the M04 site test first failed because the Hard Choice site script did not exist. TDD GREEN: site, both branch playthroughs, live deployment and top-level save/restore passed.
- Fresh full `build.ps1` completed with exit code 0: **92/92 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m04.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m04.summary.json`.

### Quality and remaining scope
- M04's two branch outcomes are test-verified. The safehouse, Broadcast Hill antenna, consoles, Quarry 9 lead board and evidence vault remain procedural low-poly blockouts; final character animation, broadcast UI/voice, Amina's cinematic rescue sequence, authored urban interiors and audio/lighting polish remain outstanding.
- M01 through M04 now have playable mission flows (including M01B, M01C, M02A, M02B and M03A/M03B branches). M04D and later campaign chapters, side missions, complete faction simulation, final art/animation, target-hardware profiling and Windows export/release remain unfinished.


## 2026-12-30 — M04 The Hard Choice and 92-test production gate

### Implemented
- Added playable M04 **The Hard Choice** at the Mawingu safehouse / Quarry 9 transfer lead in the Kalo urban district, using validated urban raster cells and streamed chunk `5:7`.
- Added the Mawingu safehouse shell and operations table/radio rack, Broadcast Hill antenna mast and dish, Quarry 9 transfer-lead board, Amina extraction console, Tariq broadcast console, secure evidence-chain vault and two explicit priority choices.
- Implemented two separate mission paths: **A — Rescue Amina first**, which defers the broadcast and records Amina safe at the safehouse; **B — Protect the broadcast first**, which sends the broadcast live, records Amina as moved and flags the later recovery chapter M04D as unlocked.
- Both paths require the selected branch-specific objective before the evidence chain can be protected and the mission completed. The selected branch and all consequences are persisted in campaign mission context and completion history.
- Integrated M04 into the main world and Kalo deployment terminal after M03B. Added dormant site, full branch-A/branch-B playthroughs (including save/restore before final evidence sealing), live terminal deployment, streaming activation and M04 top-level save/restore regression.

### Verification
- Focused tests passed for the Mawingu urban location, both complete priority branches, branch-B M04D flag, evidence-chain completion, mission history and live Kalo-terminal deployment.
- Top-level `test_save_system.gd` passed with M04 branch-B state save/load and evidence-vault completion after restore.
- Fresh full `build.ps1` completed with exit code 0: **92/92 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed. The verification log contained zero `ERROR`, `FAIL` or failed-exit matches.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m04.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m04.summary.json`.

### Quality and remaining scope
- M04 is a test-verified two-branch mission flow. The safehouse, antenna, evidence board and character contacts are still procedural low-poly blockouts; final character animation, voice acting, cinematic branch presentation, environmental detail, combat and target-hardware visual tuning remain outstanding.
- M01, M01B, M01C, M02, M02A, M02B, M03, M03A, M03B and M04 now have playable mission flows. M04A–M04D, M05 chapters, full endgame, remaining side missions, full faction simulation, final asset art, target-PC profiling and Windows release packaging remain unfinished.


## 2026-12-30 — M04A/M04B/M04C investigations, M04D Voice Under Water and 96-test production gate

### Implemented
- Added **M04A Paper Republic** at the Mawingu Civic Records Annex: independent voter-roll recovery, records-clerk protection and verified copies delivered to Amara. Records constitutional evidence and civic trust.
- Added **M04B Dead Current** at Kivo Ferry Port on the validated Lake Nyota water body (used as the Kivo local service/port location): shipping-record tracing, damaged-equipment log recovery and civilian ferry restoration. Added dock, port office, ferry hull/cabin and lake water surface.
- Added **M04C Below the Lease** at Quarry 9 in the Ndovu Industrial Basin: lease archive, contract-chain verification and legal-aid/press copies. Records corporate evidence and exposes the Voss/Karanja/Vance conflict.
- Added **M04D Voice Under Water** at the Lake Kivo service site and Tana-Kivala engineering annex. The site is placed on the validated Lake Nyota water body and streamed chunk `1:7`, with a dam spillway, service reservoir, pump housing, engineering annex, Amina contact routes, Dr. Elias Mbeki and K.C. secure field link.
- M04D branches from the M04 outcome: if Amina was already rescued, the player verifies her engineering archive; if she was moved, the player follows the rescue contact. Both routes recover Amina's testimony, preserve dam evidence and agree water/power continuity safeguards with independent engineers.
- Integrated M04A, M04B, M04C and M04D into the Kalo deployment terminal and main-world dormant-site streaming registry. Updated the M04D playthrough test to complete the actual M04A/B/C prerequisite missions before M04D.

### Verification
- TDD RED: the M04A/B/C site test first failed because the generic act-three site script did not exist; the M04D site test also first failed because the dam site script did not exist. TDD GREEN: civic, ferry, quarry and dam site tests passed.
- Focused playthrough verified M04D on both M04 branches: Amina's already-rescued engineering-archive route and the moved-Amina rescue route. Both verified evidence preservation, campaign snapshot/restore and essential-service safeguards.
- Live main-world deployment verified the actual Kalo terminal sequence M04A → M04B → M04C → M04D, each streamed site chunk and the M04D Amina-archive route.
- Fresh full `build.ps1` completed with exit code 0: **96/96 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m04d.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m04d.summary.json`.

### Quality and remaining scope
- M04A/B/C use a shared procedural mission-site framework with distinct location assets and objective records. M04D's dam, service reservoir, annex and character contacts are still blockouts; final ferry/dam vehicles, character rigs and animation, cinematic dialogue, voice/audio, full boat navigation and water simulation remain outstanding.
- M01 through M04D now have playable mission flows, including the M04 branch outcomes and mandatory M04A/B/C investigations. The remaining campaign missions, side missions, final art/animation, complete faction simulation, target-hardware performance profiling and Windows export/release remain unfinished.


## 2026-12-30 — M05A The Cost of Steel, M05B Fuel for the Fire and 102-test production gate

### Implemented
- Added **M05A The Cost of Steel** at Ndovu Junction, using validated urban-fringe raster cells and streamed chunk `5:9`. Added worker accommodation, community clinic, worker committee office, household survey, clinic/committee support and wage/relocation records.
- Added **M05B Fuel for the Fire** at the Ndovu–Solis convoy yard, using validated urban-fringe raster cells and streamed chunk `6:8`. Added convoy office, fuel tank, supply truck, road barrier, manifest terminal and public-impact recorder.
- M05B now offers two persistent supply-recipient outcomes: Green Front relief or the Loyalty Guard clinic route. The selection records the recipient and faction support balance; completing the protected delivery records public impact and the selected faction balance.
- Integrated both sites into the main world, Kalo deployment terminal and dormant-site streaming checks after M04D. Fixed the site-root naming issue so streamed site nodes retain their stable main-world identities.

### Verification
- TDD RED: the M05 site test first failed because the act-five site script did not exist. TDD GREEN: site, both recipient playthroughs, save/restore, live main-world deployment and M04D regression passed.
- Live main-world test verified the M05A → M05B terminal sequence, chunks `5:9` and `6:8`, worker/clinic support and the Green Front delivery outcome. The separate playthrough test verifies both Green Front and Loyalty Guard recipient paths.
- Fresh full `build.ps1` completed with exit code 0: **102/102 Godot tests passed**, **17/17 Python tests passed**, Rust offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed and `git diff --check` passed.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m05b.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m05b.summary.json`.

### Quality and remaining scope
- M05A and M05B have playable, test-verified mission flows. Worker housing, clinic, convoy yard, supply truck and fuel tanks remain procedural blockouts; final character models/animations, full convoy driving and escort AI, boat/ferry navigation, voice/audio and cinematic presentation remain outstanding.
- The campaign now has playable flows through M05B, including 16 implemented mission IDs (M01, M01B, M01C, M02, M02A, M02B, M03, M03A, M03B, M04, M04A, M04B, M04C, M04D, M05A and M05B). Later campaign missions, side missions, complete faction simulation, final art/animation, target-hardware performance profiling and Windows export/release remain unfinished.


## 2026-12-30 — M04A Paper Republic and 102-test production gate

### Implemented
- Replaced the generic M04A placeholder with a dedicated playable **Paper Republic** site at the Mawingu Civic Records Annex, using verified Kalo urban raster cells and streamed chunk `6:7`.
- Added the civic records annex, nested parliamentary record cabinet, public-notice archive, Biko Matenje's independent press equipment, Amara Dube's legal-aid office/delivery desk, two separate independent parliamentary record copies, the copied-records clerk and a secure civic safe route.
- Mission requires both independently recovered record copies; a single copy cannot finish the records objective and a recovered copy cannot be counted twice. The second copy unlocks the clerk contact/protection step.
- The clerk follows the player to a secure civic route. Amara accepts the verified copies only after the clerk is protected. Delivery records `verified_copies_delivered`, `constitutional_evidence`, `civic_trust_delta` and `evidence_strength_delta`; the protected clerk persists in the world as a protected witness/contact after the player returns to Kalo.
- Integrated the dedicated site into main-world dormant-site registration and Kalo deployment terminal. Updated the Act Three deployment regression to run the dedicated M04A experience before generic M04B/M04C and M04D. Top-level save-system coverage now restores both documents and the active clerk escort, then completes secure delivery to Amara.

### Verification
- TDD RED: site acceptance test first failed because `campaign_paper_republic_site.gd` did not exist. TDD GREEN: site, complete playthrough, live main-world/Kalo deployment and stream-pinning tests passed.
- M04A playthrough passed for two distinct copies, duplicate guard, clerk escort, protected safe-route, campaign snapshot restore, Amara delivery, constitutional proof and persistent witness.
- Act Three site and live deployment regression passed with Paper Republic as the dedicated M04A location; Kivo Ferry Port and Quarry 9 remain M04B/M04C generic authored placeholders, and M04D route remains in its separate Last Transmission site.
- Top-level save-system test passed through M04A: both parliamentary records, active clerk-protection state, mission objective, site reactivation, escort restoration and delivery to Amara after restore.
- Fresh full `build.ps1` completed with exit code 0: **102/102 Godot tests passed**, **17/17 Python tests passed**, Rust GDExtension offline build passed, Rust unit tests passed (4/4), Godot 4.8 main-scene headless startup passed, and `git diff --check` passed. The generated summary records zero errors.
- Full log: `C:\KYLAN\verification-kylan-current-20261230-m04a-final2.log`; summary: `C:\KYLAN\verification-kylan-current-20261230-m04a-final2.summary.json`.

### Quality and remaining scope
- Paper Republic's mission logic, evidence gating, clerk protection, deployment, streaming and save restoration are verified. The civic annex, press equipment, records desk, legal-aid office and character actors are still procedural low-poly blockouts; final art/rigs, voiced dialogue, authored document UI, cinematic staging and target-hardware profiling remain outstanding.
- M04A now has its own dedicated playable scene/mission flow. M04B Dead Current and M04C Below the Lease still use the generic Act Three site framework, and need bespoke ferry/boat and quarry/lease environments and story interactions. Later campaign missions, side missions, complete faction simulation, target-PC performance sign-off and Windows export/release remain unfinished.
