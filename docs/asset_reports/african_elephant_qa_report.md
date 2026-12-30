# African Savannah Elephant — Asset QA Report

**Asset ID:** `KYL-WLD-ELEPHANT-001`  
**Species:** `Loxodonta africana`  
**Project:** KYLAN · Godot 4.8 · Blender 5.3.1  
**Date:** 29 December 2026  
**Status:** Godot-integrated prototype; world placement and final visual polish pending.

## Deliverables

| Item | Location |
|---|---|
| Blender source | `art_source/wildlife/african_elephant.blend` |
| Blender build script | `tools/asset_production/build_african_elephant.py` |
| Hero GLB | `godot/assets/wildlife/large_mammals/african_elephant/african_elephant.glb` |
| LOD1 GLB | `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_lod1.glb` |
| PBR maps | `godot/assets/wildlife/large_mammals/african_elephant/` |
| Godot scene | `godot/scenes/assets/wildlife/african_elephant.tscn` |
| Wildlife controller | `godot/scripts/wildlife/african_elephant.gd` |
| Showcase scene | `godot/scenes/assets/wildlife/african_elephant_showcase.tscn` |
| Automated test | `godot/tests/test_african_elephant_asset.gd` |
| LOD inspection test | `godot/tests/inspect_african_elephant_lod.gd` |
| Preview render | `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_preview.png` |
| Manifest | `godot/assets/wildlife/large_mammals/african_elephant/asset_manifest.json` |

## Geometry and LOD

| Measure | Hero | LOD1 |
|---|---:|---:|
| Mesh components | 61 | 61 |
| Triangles | 43,728 | 22,668 |
| Triangle reduction | — | 48.17% |

- 16-bone articulated rig.
- Two exported animation clips: `Elephant_Idle` and `Elephant_Walk`.
- Skin and inner-ear base-color, normal and roughness maps at 256×256.
- Godot LOD switch configured at 45 metres.
- LOD1 is separately exported and included in the gameplay scene; both animation players are synchronized.

## Godot integration

The reusable scene includes:
- `CharacterBody3D` root.
- `CapsuleShape3D` collision.
- `NavigationAgent3D`.
- Full-detail and LOD1 GLB instances.
- Distance-based visibility ranges.
- Synchronized animation players.
- Wildlife controller with idle, wander and flee states.

## Verification evidence

| Check | Result |
|---|---|
| Blender source generation and export | PASS · exit code 0 |
| Godot 4.8 import of both GLBs | PASS |
| Full-detail geometry measurement | PASS · 43,728 triangles |
| LOD1 geometry measurement | PASS · 22,668 triangles |
| 16-bone skeleton import | PASS |
| Idle and walk animation import/playback | PASS |
| Collision resource presence | PASS |
| NavigationAgent3D presence | PASS |
| LOD range configuration at 45 m | PASS |
| Threat response state transition | PASS |
| Flee target points away from threat | PASS |
| Full/LOD animation synchronization | PASS |

Commands executed:

```powershell
& 'C:\Godot engine\Godot_v4.8-stable_win64_console.exe' --headless --editor --path 'C:\KYLAN\godot' --quit
& 'C:\Godot engine\Godot_v4.8-stable_win64_console.exe' --headless --path 'C:\KYLAN\godot' --script 'res://tests/test_african_elephant_asset.gd'
& 'C:\Godot engine\Godot_v4.8-stable_win64_console.exe' --headless --path 'C:\KYLAN\godot' --script 'res://tests/inspect_african_elephant_lod.gd'
```

The scene test reports:

`PASS: African elephant scene, collision, navigation, 16-bone rig, dual-LOD animation, 45m LOD switching and flee response`

The LOD inspection reports 43,728 hero triangles and 22,668 LOD1 triangles.

## Known limitations — not yet accepted as final art

1. The model is a procedural first-pass asset. It is not yet at final hero-character visual quality; proportions, surface transitions and detail need further refinement.
2. The current rig uses articulated bone-parented mesh sections, not continuous weighted skin deformation.
3. The walking clip is a basic gait; foot planting and anatomical deformation require further animation work.
4. NavigationAgent3D path following has not been tested on a baked in-world navigation mesh.
5. Collision dimensions and ground contact have not been validated during live gameplay.
6. The controller has idle, wander and flee logic only. Herds, feeding, drinking, habitat spawning, predator/prey behaviour and day/night schedules are not implemented.
7. The asset has not yet been placed in the live world. Habitat placement must be selected from the validated savannah/woodland geography.
8. The Blender preview was inspected. Godot scene import and automated QA passed, but a clean Godot in-game screenshot remains pending.

**Acceptance state:** prototype integrated and automated checks passing; not marked as fully complete until visual polish, in-world habitat placement, navigation/physics validation and population-system integration pass.
