# KYLAN — Playable Vertical Slice

## Current playable milestone

The Godot 4.8 main scene now boots into a small first-person encounter called **Perimeter Breach**. It reuses the existing Kivala geography, Kalo City generator, player controller, health component and Rust GDExtension. At mission start, one hostile scout is placed ahead of the player. The mission completes when the scout is eliminated; player health reaching zero produces a mission-failed state.

This is a functional gameplay slice, not a finished campaign or a claim that the entire 900 km² open world is content-complete.

## Controls

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Move | W A S D | Left stick |
| Look | Mouse | Right stick |
| Jump | Space | A |
| Sprint | Shift | Left-stick click |
| Fire | Left mouse button | Right trigger |
| Reload | R | X |
| Pause / resume | Esc | B |
| Quick-save | F5 | Pause menu |
| Quick-load | F9 | Pause menu |

The mouse is captured for first-person aiming. Click the game window to recapture the mouse after releasing it.

## Mission flow

1. Launch the main scene. The world and Kalo City are generated, then the Perimeter Breach mission is initialized.
2. Locate the hostile scout ahead of the player and use the hitscan rifle. The prototype rifle has a 12-round magazine, 48 reserve rounds and a timed reload.
3. The hostile detects the player, pursues within its configured detection distance and attacks at close range.
4. Eliminate the target to complete the mission. If player health reaches zero, the game pauses and presents Load or Restart.
5. Use Esc to pause at any time. The pause panel provides Resume, Save, Load and Restart while the player is alive.

## Save data

The local save is stored at "user://kylan_savegame.json". It records player position and yaw, player health, magazine and reserve ammunition, hostile health and mission state, time of day, weather, the Ranger 4x4 transform/velocity/headlights and whether the player is driving. Campaign progression (completed and active mission IDs, status and outcome history) is stored in save schema version 4. Version-one and version-two saves remain loadable; absent fields are left unchanged during migration. The save format is versioned and validates incoming values before changing gameplay state. Writes use a temporary file and backup/rollback path; a missing primary save can be recovered from the backup. No cloud account or network connection is required.

## Build and test

Run the game:

\`\`\`powershell
& 'C:\Godot engine\Godot_v4.8-stable_win64_console.exe' --path 'C:\KYLAN\godot'
\`\`\`

Run the repository verification script:

\`\`\`powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\KYLAN\build.ps1'
\`\`\`

The Godot test suite includes focused tests for weapons, enemy health and combat states, mission completion, full scene integration, save/load and pause/defeat behavior. Python and Rust geography/GDExtension regression checks are run by the same verification script.

## Current limits and next milestones

- The encounter currently has one primitive capsule hostile and one objective. Add authored character models, rigging, animation, voice and sound.
- Enemy pursuit uses direct movement; it does not yet use NavigationServer3D, navmesh pathfinding, line-of-sight, cover, flanking or coordinated squad tactics.
- The current weapon is a single hitscan rifle. Weapon selection, pickups, attachments, inventory, recoil/weapon animations and additional weapon families remain future work.
- The first mission has no branching campaign, cutscenes, faction reputation, persistent relationship/dialogue progression, complete wildlife/hunting gameplay, traffic system or mission hub. Eight Kalo civilians and contextual dialogue are present; the Kivala Ranger Utility 4x4 now has a drivable live-world prototype, but the wider vehicle fleet, damage, audio, persistence and terrain-specific handling remain outstanding.
- Runtime terrain/forest streaming, water/terrain seam polish, city interior traversal and world-scale performance tuning still require profiling and iteration on the target PC.
- No measured frame-rate claim is made here. The game was started on the Intel UHD 620 system and the project is verified with headless/runtime checks; representative in-world performance still needs a measured play session.

## Master map cartography update

The canonical geography JSON remains unchanged. The SVG renderer in tools/world_map/generate_geography.py now renders the existing generated data as a 2600 × 2400 map with subtle hypsometric relief and 250 m elevation contours, a five-kilometre eastern Indian Ocean margin, a one-kilometre coordinate grid, a five-kilometre scale bar, north arrow, labelled regions, lakes and rivers, two mountain symbols and a numbered 32-hill index.

Regenerate only the map SVG (this does not run the full geography generator or overwrite Godot data):

\`\`\`powershell
python -B -c "import json; from pathlib import Path; from tools.world_map.generate_geography import generate_svg; data=json.loads(Path('output/geography.json').read_text(encoding='utf-8')); polygons=json.loads(Path('world/region_polygons.json').read_text(encoding='utf-8')); generate_svg(data,polygons)"
\`\`\`

## Kalo City civilian NPCs

The current vertical slice spawns eight named, non-hostile residents around the Kalo City player start: Amina (market trader), Tendai (bus conductor), Nia (student), Baraka (mechanic), Zuri (nurse), Kato (taxi driver), Imani (journalist), and Sefu (street vendor). They use low-poly humanoid meshes, collision, short-radius ambient wandering, and rotating contextual dialogue. Approach a resident and press **E** to talk; their dialogue appears above them briefly. Civilians are in the `civilian_npcs` group and are not registered as mission combat targets. The current movement is lightweight local wandering, not full NavMesh pathfinding or crowd simulation.

## K.C. — The Silent Blade

K.C. is a named elite assassin who stalks the perimeter independently of the opening scout objective. The character uses a dark hooded low-poly model with a red accent, 140 health, faster pursuit movement, and heavier close-range attacks. K.C. remains visually concealed until the player enters a 22 m reveal radius, then the model and nameplate appear. The assassin is a separate encounter and is deliberately not counted as the opening Perimeter Breach scout target. K.C. uses the existing enemy damage/death combat interface; this first version does not yet include a dedicated boss mission, cinematic introduction, advanced stealth takedowns, or persistent boss save state.


## Kalo market vehicle — drivable prototype

A Kivala Ranger Utility 4x4 is now placed on a terrain-validated parcel in Kalo's market district (map coordinate 18.200 / 15.146 km). The 4.8 m × 2.1 m vehicle uses a VehicleBody3D chassis, four VehicleWheel3D suspension/traction nodes, body/wheel LODs, headlights, brake lights and a spring-arm chase camera. Its spawn routine searches for a parcel with building/road/shop/stall clearance, checks the four footprint corners for a gentle slope and aligns the chassis to sampled terrain height.

- Approach the vehicle and press **E** to enter; the player avatar hides and the vehicle camera becomes active.
- **W A S D** / left stick drives and steers; **Space** brakes; **L** toggles headlights; **E** exits and restores the player camera.
- Automated tests verify the vehicle scene, four-wheel structure, drive displacement, player entry/exit, camera switching and live-world placement. The test vehicle achieved 45.06 m displacement and 19.37 m/s.
- Vehicle position, orientation, linear/angular velocity, headlights and driver ownership are part of save schema version 4. Vehicle durability, damage smoke state, fuel, repair costs, tyre/suspension damage and traffic state remain outside the save format. Manual visual inspection, target-GPU performance and packaged Windows validation remain outstanding.
## Savannah wildlife — live-placed starter animal

One African savannah elephant is now instantiated in the main world at the verified savannah habitat anchor (map coordinate 11.875 / 8.125 km). Its placement checks a 3×3 biome neighbourhood and terrain slope before spawning. The world streamer retains the elephant's remote terrain/vegetation/collision chunk while keeping the player’s ordinary nine-chunk streaming radius bounded.

The starter elephant has idle, wander and flee states. A direct-steering fallback allows it to move and escape threats before a baked navigation region is available.

- Automated checks verify the savannah biome, sampled ground height, retained terrain chunk and collision, wildlife group registration and threat response.
- A separate motion test verifies wandering and fleeing without a baked NavigationRegion3D.
- Full herd behaviour, additional animal species, feeding/drinking, predator-prey ecology, navmesh pathfinding, final art approval and target-hardware profiling remain unfinished.

## Campaign registry and progression foundation

The canonical main-mission database is loaded from `res://data/campaign_missions.json`. It contains the 23 stable mission records from the story bible with act, region, characters, objectives, gameplay tags, outcome metadata and prerequisite links. `CampaignProgression` gates mission starts, records completion/failure, permits retry and serializes active/completed campaign state.

This is the campaign data and progression foundation, not a claim that all 23 missions are playable. The current in-game encounter remains Perimeter Breach; mission-specific authored gameplay, branch logic, dialogue, final choices and endings still require implementation and full-playthrough QA.


## Ranger durability and service bay

The Ranger 4×4 has a 100-point durability model. High-speed collisions apply bounded damage with a debounce; remaining durability scales engine output and steering authority, and zero health disables propulsion. Severe damage emits a bounded 18-particle smoke cue. The Kalo service bay, beside the parked vehicle, can be used with the normal E interaction to fully repair a stationary, unoccupied vehicle. Vehicle health is saved in schema version 4; version-three vehicle saves without the health field load at full durability.

Wheel-specific damage, tyre/suspension failures, visual deformation, fuel and repair costs are not implemented yet.

## Playable campaign chapters — M01 and M01B

The Kalo deployment terminal first offers M01 **Dead Signal**. Completing M01 unlocks M01B **No Safe Harbor** at Bandari on the Eastport coast. M01B begins by meeting Nuru Bakari at the Bandari Port Workers' Association office. The player may escort three stranded family members to the inland safe district or explicitly proceed without them; either decision is retained in campaign state with a corresponding trust value. The player then recovers the port ledger and inspects the cargo manifest, identifying IRG and its public contractor cover. Completing the chapter returns Jabari to the saved mainland position and releases the Bandari terrain-stream anchor.

Campaign progression schema 2 stores the mainland return position/heading and per-mission choices in the existing top-level save version 4. Legacy campaign schema 1 remains loadable. Automated acceptance covers both rescue paths, save/restore, prerequisite-aware deployment, HUD status transitions and the full streamed-world integration.

Bandari's current office, stalls, crane, cargo yard, relief point and people are low-poly blockout assets assembled from primitive meshes. They establish correct location, interaction and gameplay flow; final materials, character rigging/animation, detailed architecture and polished cinematic presentation remain outstanding. The complete main story remains unfinished: M01C and the subsequent canonical missions are not yet playable.

## M01C — The Green Line

M01C is unlocked after M01 and M01B. Jabari is sent to the former KWFS Ranger Station approach to recover a missing register, help displaced households reach the Green Front Safehouse, and bring the register to Leah Wambui. Leah's canonical community-first dialogue is available before the objectives; her final handoff is gated on both evidence recovery and household relocation. Completion records Leah's trust, the register handoff and the Kivu-Nyika route unlock. The main Kalo terminal advances to M02 only after this chapter completes.

The site is dormant until M01C starts and pins its forest-edge terrain chunk while active. The F5/F9 version-4 save test covers a partially completed M01C, including the recovered KWFS register, dialogue state, return transform and completed M01/M01B history. The full 60-test suite passes on this checkpoint.

The station, cache, shelter, safehouse and characters are low-poly blockout assets, not final photorealistic art. The remaining main campaign is unfinished: M02 and later canonical missions still need playable locations, objectives and story progression.
