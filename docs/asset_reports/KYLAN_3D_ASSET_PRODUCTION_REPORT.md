# KYLAN 3D Asset Production Report

**Project:** KYLAN  
**Root:** `C:\KYLAN`  
**Engine:** Godot 4.8  
**Modelling:** Blender 5.3.1  
**Report date:** 29 December 2026  
**Status:** Five assets are placed in the live world; the African elephant is live-placed in a validated savannah habitat with retained terrain collision and automated tests; the Kivala Ranger 4x4 is live-placed and passes automated placement, driving and entry/exit tests; the full production directive remains in progress.

## 1. Environment inspection and execution constraints

- Confirmed the project root, existing work and asset directories.
- Confirmed Blender 5.3.1 and Godot 4.8 installations.
- Claude Code, OpenCode and Gemini CLI are installed.
- The project contains 68 generic `.opencode/agents/` profile files and 61 Kylan-specific work-package definitions mirrored as 61 `.claude/agents/` files; these are separate inventories. OpenCode's kickoff session briefly showed 3 and then 1 subagent; its later timeline showed a read-only code-explorer review, a hydrology correction and full source-suite verification, but no evidence-backed 66-agent/11-batch execution. The separate `KYLAN 66-specialist end-to-end build` session failed on a provider message-role enum error and session compaction; no provider settings or credentials were changed.
- The PC has 8 GB RAM and Intel UHD 620. Free RAM was approximately 0.85 GB during initial inspection and approximately 1.30 GB during the later check. Fifty simultaneous local processes would risk exhausting memory.
- Claude Code is authenticated, but its inspected session displayed `API Usage Billing` and a 16.1k-token custom-agent description warning; the background orchestrator was stopped before any further specialist execution was confirmed. Gemini CLI returned HTTP 429 with a daily free-tier quota exhausted message and a reported retry window of about 6h37. OpenCode's separate `KYLAN 66-specialist end-to-end build` session switched to Cloudflare Workers AI / Llama Guard 3 8B, then failed with `AiError: Bad input: enum system not in user,assistant` and `Session compaction failed`. The other `KYLAN Shadows of Kivala workflow kickoff` session remained active on GitHub Copilot / Auto Intelligence and its context panel showed `$1.21`; whether that UI amount represents billable spend has not been verified. No provider credentials or settings were changed.
- A file-ownership conflict was found between K01 and K04: both own `godot/scripts/kivala_world_builder.gd`; they must never run concurrently. Asset production therefore proceeded directly through Blender and Godot in isolated batches.
- Existing terrain, city, NPC and gameplay work was preserved.

## 2. Asset batch summary

Three original architecture/prop assets have been modelled, textured, exported, imported, tested and placed in the live world. A fourth asset — the African savannah elephant — has been modelled, rigged, textured, exported, integrated into a reusable Godot scene and placed in a validated savannah cell; a remote terrain-streaming anchor keeps its collision/vegetation chunk loaded. Habitat, direct-steering, terrain placement, rig, LOD and threat-response tests pass; navmesh pathfinding, herd simulation, final visual approval and target-hardware validation remain pending. A fifth asset — the Kivala Ranger Utility 4x4 — has editable Blender source, body/wheel hero and LOD1 GLBs, PBR maps, a drivable Godot VehicleBody3D scene and passing scene, driving, player entry/exit and live-world placement tests; target-hardware and packaged-build validation remain pending.

| Asset | LOD0 triangles | LOD1 triangles | Mesh components | Godot collision |
|---|---:|---:|---:|---:|
| Kivala Rural Market Shop | 22,692 | 14,175 | 93 | 16 shapes |
| Kivala Fresh Produce Stall | 20,856 | 10,980 | 94 | 8 shapes |
| Ndera Forest Bandit Hideout | 20,034 | 11,002 | 106 | 21 shapes |
| African Savannah Elephant (prototype) | 43,728 | 22,668 | 61 | 1 capsule |
| Kivala Ranger Utility 4x4 (prototype) | 32,344 (body + 4 wheels) | 18,492 (body + 4 wheels) | 5 mesh instances | 1 chassis shape + 4 physics wheels |
| **Combined** | **139,654** | **77,317** | **359** | **47 shapes + 4 physics wheels** |

All five assets have distance-based LOD. The shop and stall switch at 85 metres; the hideout switches at 100 metres and is culled beyond 2.3 km; the elephant switches to LOD1 at 45 metres; the Ranger 4x4 switches body and wheel LODs at 100 metres and is culled beyond 4 km. The shared architectural material library contains 12 PBR materials and 36 unique 512×512 texture maps. The elephant has dedicated 256×256 skin and inner-ear base-color, normal and roughness maps.

## 3. Asset 1 — Kivala Rural Market Shop

**Asset ID:** `KYL-ARCH-RURAL-MARKET-001`

| Deliverable | Location |
|---|---|
| Editable Blender source | `art_source/architecture/rural_market_shop.blend` |
| Full-detail GLB | `godot/assets/architecture/rural_market_shop/rural_market_shop.glb` |
| LOD1 GLB | `godot/assets/architecture/rural_market_shop/rural_market_shop_lod1.glb` |
| PBR texture maps | `godot/assets/architecture/rural_market_shop/textures/` |
| Asset manifest | `godot/assets/architecture/rural_market_shop/asset_manifest.json` |
| Reusable Godot scene | `godot/scenes/assets/rural_market_shop.tscn` |
| Blender preview | `godot/assets/architecture/rural_market_shop/rural_market_shop_preview.png` |

### Geometry and materials

- 93 LOD0 mesh components and 22,692 exported triangles.
- LOD1: 14,175 triangles, approximately 37.5% fewer than LOD0.
- 12 PBR materials and 36 maps: base color, normal and roughness.
- Texture resolution: 512×512.
- Godot LOD switch: 85 metres.

### Features

- Concrete foundation and entry apron.
- Open storefront with a central walk-in entrance.
- Main door leaf and separate service-room door.
- Interior sales counter and display shelving.
- Stock cartons, sacks and exterior crates.
- Pitched corrugated-metal roof and timber structure.
- Roof water tank and steel stand.
- Shop awning, windows, frames, gutters and downpipe.
- Sign board, shop lettering, utility meter and vents.

### Collision and access

The Godot scene uses a `StaticBody3D` with 16 aligned `BoxShape3D` collision shapes. The full-width front sill was split to preserve a walk-in entrance. Physics tests confirm the central entrance is clear and the rear wall is collidable.

## 4. Asset 2 — Kivala Fresh Produce Market Stall

**Asset ID:** `KYL-PROP-MARKET-STALL-001`

| Deliverable | Location |
|---|---|
| Editable Blender source | `art_source/props/kivala_market_stall.blend` |
| Full-detail GLB | `godot/assets/props/kivala_market_stall/kivala_market_stall.glb` |
| LOD1 GLB | `godot/assets/props/kivala_market_stall/kivala_market_stall_lod1.glb` |
| Asset manifest | `godot/assets/props/kivala_market_stall/asset_manifest.json` |
| Reusable Godot scene | `godot/scenes/assets/kivala_market_stall.tscn` |
| Blender preview | `godot/assets/props/kivala_market_stall/kivala_market_stall_preview.png` |

### Geometry and materials

- 94 LOD0 mesh components and 20,856 exported triangles.
- LOD1: 10,980 triangles, approximately 47.4% fewer than LOD0.
- Shared 512×512 PBR texture library.
- 8 materials verified in the Godot import.
- Godot LOD switch: 85 metres.

### Features

- Four timber support posts and cross-braced roof frame.
- Corrugated roof canopy.
- Striped fabric awning and front fascia.
- Raised FRESH PRODUCE sign.
- Main sales counter and rear display table.
- Produce crates, fruit baskets and grain sacks.
- Hanging weighing scale and dish.
- Customer bench and side shade screen.
- Pendant lamp mesh.

### Collision and access

The Godot scene uses a `StaticBody3D` with 8 collision shapes for posts, counter, display table, shade screen and bench. Physics tests confirm customer access is open and support-post collision is present.

## 5. Asset 3 — Ndera Forest Bandit Hideout

**Asset ID:** `KYL-OUTPOST-NDERA-001`

| Deliverable | Location |
|---|---|
| Editable Blender source | `art_source/outposts/nderaforest_bandit_hideout.blend` |
| Full-detail GLB | `godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout.glb` |
| LOD1 GLB | `godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout_lod1.glb` |
| Asset manifest | `godot/assets/outposts/nderaforest_bandit_hideout/asset_manifest.json` |
| Reusable Godot scene | `godot/scenes/assets/nderaforest_bandit_hideout.tscn` |
| Godot preview | `docs/asset_reports/nderaforest_hideout_godot_preview.png` |

### Geometry and materials

- 106 LOD0 mesh components and 20,034 exported triangles.
- LOD1: 11,002 triangles, approximately 45.1% fewer than LOD0.
- Shared PBR material and texture library.
- 9 material definitions.
- Godot LOD switch: 100 metres; visibility ends at 2.3 km.

### Features

- Timber lean-to shelter with corrugated roof and canvas side walls.
- Raised sleeping platform and bedroll.
- Separate A-frame canvas tent.
- Elevated watch platform with ladder and railings.
- Split improvised barricade with a 2.6-metre central walk-through entrance.
- Tyre stacks and sandbag bundles.
- Supply crates, storage drums and pallets.
- Campfire ring, cooking pot and stools.
- Faction banner and BANDIT TERRITORY sign.
- Water jerrycans and wash station.

### Collision and access

The Godot scene uses a `StaticBody3D` with 21 collision shapes. Physics tests confirm the central entrance is clear and the barricade beam segments are collidable.

### Geography and world integration

The site was selected from the actual world geography:
- Map position: **15.375 km, 10.375 km**.
- Region: **Ndera Forest**.
- Land cover: dense forest; forest mask enabled.
- Elevation: approximately **1,444.1 metres**.
- Site is outside the Kalo City polygon.

The world builder now skips streamed trees and grass within a 75-metre clearing around the hideout. The clearing query is covered by a separate automated test.

## 6. Live world integration

All five assets are instantiated from the main world scene, not left as disconnected Blender files.

- Main scene: `godot/scenes/main.tscn`
- Shop placement: `godot/scripts/rural_market_shop_placement.gd`
- Stall placement: `godot/scripts/market_stall_placement.gd`
- Hideout placement: `godot/scripts/bandit_outpost_placement.gd`
- World vegetation clearing: `godot/scripts/kivala_world_builder.gd`
- Market cluster preview: `docs/asset_reports/kalo_market_cluster_godot_preview.png`
- Hideout preview: `docs/asset_reports/nderaforest_hideout_godot_preview.png`
- 4x4 placement: `godot/scripts/vehicle_placement.gd`
- Wildlife placement: `godot/scripts/wildlife_placement.gd`

The live-world test confirmed:
- Kalo City generated 2,213 buildings.
- Kalo City generated 2,772 road segments and 7 landmarks.
- The rural market shop was placed at map coordinates **18.217 km, 15.163 km**.
- The fresh-produce stall was placed at **18.231 km, 15.163 km**, around 14 metres from the shop.
- The forest hideout was placed at **15.375 km, 10.375 km**, at approximately 1,444.1 metres elevation.
- The hideout is outside Kalo City and inside the validated Ndera Forest clearing.
- The Kivala Ranger 4x4 is placed in the Kalo market district with terrain-aligned footprint and clearance from buildings, roads, the shop and produce stall.
- One African savannah elephant is placed in a verified savannah biome; its remote habitat terrain/vegetation collision chunk remains loaded through the world-stream anchor.

## 7. Verification

| Check | Result |
|---|---|
| Blender source generation for all three assets | PASS |
| LOD0 GLB exports | PASS |
| LOD1 GLB exports | PASS |
| PBR texture generation and import | PASS |
| Godot import of all twelve GLBs | PASS |
| Rural market shop scene and LOD | PASS |
| Market stall scene and LOD | PASS |
| Forest hideout scene and LOD | PASS |
| Shop collision and entrance physics queries | PASS |
| Stall collision and customer entrance physics queries | PASS |
| Hideout collision and central entrance physics queries | PASS |
| Hideout barricade collision physics query | PASS |
| Ndera Forest clearing logic | PASS |
| Live Kalo shop, stall and outpost placement | PASS |
| Godot rendered previews captured and inspected for the three live-world architecture/outpost assets | PASS |
| African elephant Blender source, hero and LOD1 GLBs | PASS |
| African elephant Godot import and 16-bone skeleton | PASS |
| African elephant idle/walk animation import and playback | PASS |
| African elephant collision resource and NavigationAgent3D presence | PASS |
| African elephant LOD1 reduction (43,728 → 22,668 triangles) | PASS |
| African elephant 45 m LOD range and synchronized animation | PASS |
| African elephant threat response and flee destination | PASS |
| African elephant verified savannah habitat placement (11.875 / 8.125 km), streaming terrain collision and direct-steering tests | PASS |
| African elephant final in-game screenshot, navmesh pathfinding, herd simulation and target-hardware validation | PENDING |
| Ranger 4x4 scene, chassis collision, four wheel physics nodes and LODs | PASS |
| Ranger 4x4 drive movement (45.06 m test displacement) | PASS |
| Ranger 4x4 player enter/exit and camera switching | PASS |
| Ranger 4x4 placement in Kalo market district (18.200 / 15.146 km) with road/building/shop/stall clearance and terrain alignment | PASS |
| Ranger 4x4 final in-game screenshot and manual test drive on target hardware | PENDING |

Test scripts:
- `godot/tests/test_rural_market_shop.gd`
- `godot/tests/test_kivala_market_stall.gd`
- `godot/tests/test_nderaforest_bandit_hideout.gd`
- `godot/tests/test_rural_market_shop_placement.gd`
- `godot/tests/test_rural_market_shop_live_world.gd`
- `godot/tests/test_world_clearings.gd`
- `godot/tests/test_african_elephant_asset.gd`
- `godot/tests/test_african_elephant_wandering.gd`
- `godot/tests/test_savannah_wildlife_placement.gd`
- `godot/tests/test_kivala_utility_4x4.gd`
- `godot/tests/test_kivala_utility_4x4_drive.gd`
- `godot/tests/test_vehicle_interaction.gd`
- `godot/tests/test_4x4_live_world_placement.gd`
- `godot/tests/test_streamed_world_integration.gd`
- `godot/tests/inspect_african_elephant_lod.gd`

## 8. Safe compatibility repair

The Godot editor reported scene parse errors at line 1 in three existing scene files. Their first bytes confirmed a UTF-8 BOM. The BOM was removed without changing the remaining file contents:

- `godot/scenes/main_menu.tscn`
- `godot/scenes/assassin_kc.tscn`
- `godot/scenes/civilian_npc.tscn`

This was a format-only repair intended to let Godot parse the scenes.

## 9. Known limitations

These are initial integrated production passes, not final AAA art sign-offs.

- The shop doors are static; interactive door animation is not implemented.
- The stall has no vendor NPC, produce interaction or dynamic weighing system.
- The hideout has no bandit NPCs, faction AI or territory-control logic.
- The hideout tent interior and player traversal need a manual walkthrough.
- Day/night lighting, campfire effects and animated camp activity remain.
- Fine art polish, wear variation, occlusion and distance profiling remain.
- None of the five assets has been validated in a packaged Windows build.

## 10. Wider asset library status

| Workstream | Status |
|---|---|
| Commercial architecture | 1 shop integrated |
| Market props | 1 stall integrated |
| Forest bandit outposts | 1 hideout integrated |
| Residential architecture | Not started as a library |
| Civic architecture | Not started |
| Industrial architecture | Not started |
| Four distinct towns | Not completed |
| Roadside and rural outpost variants | Not completed |
| African wildlife models | One African savannah elephant prototype integrated; the broader species roster remains outstanding |
| Animal rigs and animation | Elephant has a 16-bone articulated rig and idle/walk clips; remaining species-specific rigs, animation and behaviour remain outstanding |
| Vehicle fleet | One original off-road utility 4x4 prototype integrated; civilian, luxury, armoured and other fleet classes remain |
| Drivable vehicle systems | Basic 4x4 drive, steering, suspension, lights, entry/exit and chase camera verified; damage, audio, traffic AI, wider vehicle classes and terrain/performance validation remain |
| Broader environmental prop library | Not started |
| Full town population and traffic | Not completed |
| Final performance and Windows release | Not completed |

## 11. Next production sequence

1. Build additional roadside and rural bandit outpost variants.
2. Build residential, civic and industrial architecture variants.
3. Expand modular street, rural and industrial prop kits.
4. Develop four distinct town modules and integrate them with world geography.
5. Build geographically compliant African wildlife models, rigs and behaviour.
6. Expand the existing drivable 4x4 prototype into civilian, armoured and luxury vehicle classes; add damage, audio, traffic AI and terrain-specific handling.
7. Expand interiors, LODs, collision, world placement and performance optimization.
8. Run visual, gameplay, performance and Windows-build verification.
9. Revisit multi-agent dispatch when the local CLI provider sessions and memory headroom allow safe parallel execution.

## 12. Asset 4 — African Savannah Elephant (wildlife prototype)

**Asset ID:** `KYL-WLD-ELEPHANT-001`  
**Species:** `Loxodonta africana`  
**Status:** Live-placed single-animal wildlife prototype; visual polish, navmesh pathfinding and full wildlife simulation pending.

| Deliverable | Location |
|---|---|
| Editable Blender source | `art_source/wildlife/african_elephant.blend` |
| Blender build script | `tools/asset_production/build_african_elephant.py` |
| Hero GLB | `godot/assets/wildlife/large_mammals/african_elephant/african_elephant.glb` |
| LOD1 GLB | `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_lod1.glb` |
| PBR texture maps | `godot/assets/wildlife/large_mammals/african_elephant/` |
| Godot scene | `godot/scenes/assets/wildlife/african_elephant.tscn` |
| Controller | `godot/scripts/wildlife/african_elephant.gd` |
| Showcase scene | `godot/scenes/assets/wildlife/african_elephant_showcase.tscn` |
| QA report | `docs/asset_reports/african_elephant_qa_report.md` |

### Geometry, rig and LOD

- 61 mesh components and 43,728 hero triangles.
- LOD1: 22,668 triangles, a measured 48.17% reduction.
- 16-bone articulated rig with separately animated trunk sections, ears, head, legs and tail.
- Two exported animation clips: `Elephant_Idle` and `Elephant_Walk`.
- Dedicated 256×256 base-color, normal and roughness maps for skin and inner-ear material.
- Full-detail and LOD1 instances are integrated into the Godot scene; the switch is configured at 45 metres and both animation players are synchronized.

### Godot behaviour

- `CharacterBody3D` root, `CapsuleShape3D` collision and `NavigationAgent3D`.
- Basic states: idle, wander and flee; a bounded direct-steering fallback lets the starter animal move in an unbaked habitat rather than remaining stationary.
- `react_to_threat()` switches to flee, selects a destination away from the threat and synchronizes the walking animation across both LODs.
- `wildlife_placement.gd` places one individual at the data-validated savannah anchor (11.875 / 8.125 km), checks a 3×3 savannah-cell neighbourhood and a 30 m terrain footprint, and retains its 2.5 km home terrain/vegetation chunk using the `world_stream_anchors` group.
- The broader population/biome manager, navmesh baking, herd ecology and additional species remain outstanding.

### Automated verification

- Blender generation, source save, preview render and hero/LOD1 exports: PASS.
- Godot import of both GLBs, 16-bone skeleton, idle/walk animation playback: PASS.
- Collision and navigation node presence: PASS.
- LOD geometry comparison: 43,728 → 22,668 triangles: PASS.
- 45-metre LOD range and synchronized animation: PASS.
- Threat response state, flee destination and walking animation: PASS.

The Godot scene test reports: `PASS: African elephant scene, collision, navigation, 16-bone rig, dual-LOD animation, 45m LOD switching and flee response`.

### Known limitations

- The model is a procedural first-pass asset and is not yet at final hero-character visual quality. Surface transitions, anatomy and detailing need further refinement.
- The rig uses articulated bone-parented mesh sections, not continuous weighted skin deformation. The walk cycle needs improved foot planting and anatomical motion.
- NavigationAgent3D path following and collision fit have not been validated on a baked in-world navigation mesh.
- Only one elephant is placed. Herds, feeding, drinking, predator-prey interactions, day/night schedules, navmesh-based path following and distant simulation are outstanding.
- A clean in-game screenshot, final visual approval and packaged Windows/target-hardware validation remain pending.

## 13. Asset 5 — Kivala Ranger Utility 4x4 (drivable prototype)

**Asset ID:** `KYL-VEH-4X4-001`  
**Brand / model:** Kivala Motors Ranger Utility 4x4  
**Status:** Godot-integrated, drivable prototype placed in Kalo; broader vehicle systems, target-hardware and packaged-build validation pending.

| Deliverable | Location |
|---|---|
| Editable Blender source | `art_source/vehicles/kivala_utility_4x4.blend` |
| Body hero / LOD1 GLBs | `godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_body.glb`, `..._body_lod1.glb` |
| Wheel hero / LOD1 GLBs | `godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_wheel.glb`, `..._wheel_lod1.glb` |
| PBR maps and manifest | `godot/assets/vehicles/kivala_utility_4x4/` |
| Godot scene | `godot/scenes/assets/kivala_utility_4x4.tscn` |
| Vehicle controller | `godot/scripts/kivala_utility_4x4_controller.gd` |

### Geometry, materials and optimization

- Body: 15,608 LOD0 triangles; wheel mesh: 4,184 triangles, instanced four times; total vehicle geometry: 32,344 triangles.
- Body LOD1: 8,116 triangles (48% reduction); wheel LOD1: 2,594 triangles (38% reduction); total LOD1 geometry: 18,492 triangles.
- The body and reusable wheel preserve 11 body material slots and 3 wheel material surfaces; 18 dedicated texture maps at 256×256.
- Vehicle manifest estimates 23 draw calls after body/wheel mesh consolidation.
- Dimensions: 4.8 × 2.1 × 2.4 metres. Godot body visibility switches to LOD1 at 100 metres and culls the vehicle beyond 4 kilometres.

### Godot vehicle and player integration

- `VehicleBody3D` root, 1,350 kg mass and a chassis `BoxShape3D` collision proxy.
- Four `VehicleWheel3D` nodes with suspension and traction; front wheels steer and all four wheels provide traction.
- Driving, steering, braking, headlights, brake lights and a spring-arm chase camera.
- Player interaction enters the nearby vehicle, hides the player avatar, switches to the vehicle camera and restores the player/camera state on exit.
- Player interaction keeps the existing `interact_with_nearest_civilian()` input entry point so the same interact action can address a nearby drivable vehicle before falling back to civilian dialogue.

### Automated verification

- Vehicle scene, four-wheel structure, body/wheel LODs and chassis collision: PASS.
- Driving movement test: PASS; 45.06 m test displacement at 19.37 m/s.
- Player enter/exit, driver assignment, avatar visibility and camera switching: PASS.
- The interaction test waits for a physics frame before querying the 3D physics space; without that wait the test queried before the vehicle collision had entered the physics space.
- Regression coverage was added to the main `build.ps1` verification list.

### Known limitations

- The prototype is placed in the Kalo market district but has not yet been manually inspected or test-driven on the target Intel UHD 620 hardware.
- No damage model, mechanical/audio layers, traffic AI, civilian vehicle fleet, motorcycles, minibuses, buses, trucks or armoured/luxury variants.
- No terrain-specific traction/suspension profiles, vehicle persistence or packaged Windows build verification.
- A clean in-game screenshot, manual live-world test drive and packaged Windows validation remain pending.

**Overall directive status: IN PROGRESS.** Five assets are integrated and placed in the live world; the African elephant is placed in a validated savannah habitat and passes terrain-streaming, direct-steering and threat-response tests, but awaits final visual approval, navmesh pathfinding, herd simulation and target-hardware validation; the Kivala Ranger 4x4 is live-placed in Kalo and passes scene, driving, entry/exit and placement tests but awaits target-hardware and packaged-build validation. The wider architecture library, towns, outposts, wildlife roster, vehicle fleet and gameplay integration remain outstanding.
