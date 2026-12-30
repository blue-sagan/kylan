# KYLAN Asset Library Status

**Last updated:** 29 December 2026  
**Project:** `C:\KYLAN` · Godot 4.8 · Blender 5.3.1

## Godot-integrated production assets and prototypes

| ID | Asset | Category | LOD0 | LOD1 | Godot scene | Status / live placement |
|---|---|---|---:|---:|---|---|
| KYL-ARCH-RURAL-MARKET-001 | Kivala Rural Market Shop | Commercial architecture | 22,692 tris | 14,175 tris | `scenes/assets/rural_market_shop.tscn` | Complete; Kalo, 18.217 / 15.163 km |
| KYL-PROP-MARKET-STALL-001 | Kivala Fresh Produce Stall | Market prop | 20,856 tris | 10,980 tris | `scenes/assets/kivala_market_stall.tscn` | Complete; Kalo, 18.231 / 15.163 km |
| KYL-OUTPOST-NDERA-001 | Ndera Forest Bandit Hideout | Forest outpost | 20,034 tris | 11,002 tris | `scenes/assets/nderaforest_bandit_hideout.tscn` | Complete; Ndera Forest, 15.375 / 10.375 km |
| KYL-WLD-ELEPHANT-001 | African Savannah Elephant | Large mammal | 43,728 tris | 22,668 tris | `scenes/assets/wildlife/african_elephant.tscn` | Live-placed at validated savannah habitat (11.875 / 8.125 km); terrain collision and direct-steering tests pass |
| KYL-VEH-4X4-001 | Kivala Ranger Utility 4x4 | Off-road vehicle | 32,344 tris (4 wheels) | 18,492 tris (4 wheels) | `scenes/assets/kivala_utility_4x4.tscn` | Drivable prototype placed in Kalo market district (18.200 / 15.146 km); four-wheel physics and enter/exit tests pass |

**Library total:** 5 assets in Godot · 359 LOD0 mesh instances · 139,654 LOD0 triangles · 77,317 LOD1 triangles · 47 `CollisionShape3D` shapes, plus four `VehicleWheel3D` physics wheels. Five assets are placed in the live world; the elephant awaits final visual approval, herd behaviour and target-hardware validation; the Ranger 4x4 awaits target-hardware and packaged-build validation.

The first three architecture/prop assets have editable Blender sources, GLB exports, LOD1 exports, manifests and Godot scenes, and are placed in the live world. The elephant has its editable Blender source, hero and LOD1 GLBs, PBR maps, 16-bone articulated rig, idle/walk animations, Godot scene, collision, NavigationAgent3D and an idle/wander/flee controller. One individual is live-placed in a validated savannah cell at 11.875 / 8.125 km; its remote terrain/vegetation chunk is retained by the world streamer, and direct-steering, habitat placement, terrain collision, LOD and threat-response tests pass. Full navmesh pathfinding, herd/habitat simulation, final visual approval and target-hardware validation remain pending. The Kivala Ranger 4x4 has an editable Blender source, body/wheel hero and LOD1 GLBs, 18 PBR texture maps, a Godot VehicleBody3D scene, chassis collision, four VehicleWheel3D nodes, 100 m LOD switching, 4 km culling, driving controls, lighting, chase camera and player entry/exit; scene, drive, interaction and live-world placement tests pass. Target-hardware validation, damage/audio/traffic systems and packaged-build validation remain pending.

## Production backlog

| Category | Remaining scope |
|---|---|
| Residential buildings | Rural homesteads, low/middle/luxury homes, apartments, gated compounds, abandoned/unfinished houses |
| Commercial buildings | Shops, restaurants, hotels, garages, clinics, markets, transport offices and supermarkets |
| Civic buildings | Schools, universities, hospitals, police, administration, fire, terminals and community buildings |
| Industrial buildings | Factories, workshops, warehouses, processing, utilities and construction sites |
| Towns | Four distinct, populated and explorable towns |
| Bandit outposts | Roadside posts, rural camps, abandoned-building occupations, more forest variants |
| African wildlife | Species-compliant mammals, predators, small mammals, birds, reptiles, amphibians and aquatic animals |
| Animal production | Rigs, species-specific animation, LODs, collision, habitat AI, herds/packs and predator-prey systems |
| Vehicles | One original off-road utility 4x4 prototype exists; civilian, luxury, armoured, motorcycles, minibuses, buses and trucks remain |
| Vehicle systems | Basic 4x4 driving, steering, suspension, lights, player entry/exit, chase camera and Kalo placement pass tests; damage, audio, traffic, broader vehicle types and terrain/performance validation remain |
| Environmental props | Street, rural, industrial, agricultural and wildlife props |
| Integration | Interiors, navigation, collision, lighting, world population, streaming, performance and packaged-build tests |

## Technical rules

- Keep all source and exports inside the KYLAN project.
- Use original models and fictional vehicle brands; do not copy commercial game assets.
- Use PBR materials, UVs, LODs, collision proxies and Godot scenes.
- Place assets only after checking geography, biome and existing world geometry.
- Use isolated asset directories and one active writer per asset directory.
- Do not run 50+ concurrent local agents on the 8 GB machine. Use bounded, isolated work packages and resume parallel dispatch only when memory and CLI provider availability permit.
- Do not mark an asset complete merely because a Blender file exists. Require GLB import, Godot scene, collision/LOD tests, world placement and an inspected rendered preview.

## Agent execution status

- 61 specialist definitions are available in `.claude/agents/`, converted from `.claude/kylan_specialists.json`.
- No specialist subagent is confirmed dispatched or completed. A Claude Code background orchestration session was started, but it displayed an API Usage Billing mode and an agent-description token-limit warning; it was stopped before any specialist execution was confirmed to avoid unapproved API usage.
- Gemini CLI returned a confirmed free-tier daily quota error (HTTP 429; retry window reported as approximately 6 hours 37 minutes at inspection).
- OpenCode is installed with stored provider entries, but no provider call was made in this batch because free quota and billing status were not verified.
- A file-ownership conflict was found: K01 and K04 both own `godot/scripts/kivala_world_builder.gd`; they must never run concurrently.
- Do not launch 50+ local processes simultaneously on the 8 GB PC. Resume bounded dispatch only after an approved non-billable provider path is confirmed and the custom-agent description limit is corrected.

## Current report

See `docs/asset_reports/KYLAN_3D_ASSET_PRODUCTION_REPORT.md` for the detailed production and verification record.
