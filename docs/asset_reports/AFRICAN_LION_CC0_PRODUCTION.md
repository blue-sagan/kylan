# KYLAN — African Lion CC0 Production Report

**Asset ID:** `KYL-WLD-LION-CC0-001`  
**Species:** African lion (`Panthera leo`)  
**Production date:** 2026-12-29  
**Engine:** Godot 4.8  
**Status:** Integrated into a validated savannah cell in the live world; automated asset, AI and showcase-render tests pass. Final in-world lighting and hardware profiling remain.

## Deliverables

- Blender source: `art_source/wildlife/animated_cc0/african_lion_cc0_production.blend`
- Exported model: `godot/assets/wildlife/large_mammals/african_lion/african_lion_cc0_animated_lods.glb`
- Godot gameplay scene: `godot/scenes/assets/wildlife/african_lion_cc0.tscn`
- Wildlife controller: `godot/scripts/wildlife/african_lion_cc0.gd`
- Blender preview: `godot/assets/wildlife/large_mammals/african_lion/african_lion_cc0_production_preview.png`
- Godot 4.8 in-engine preview: `godot/assets/wildlife/large_mammals/african_lion/african_lion_cc0_godot_preview.png`
- Machine-readable manifest: `godot/assets/wildlife/large_mammals/african_lion/asset_manifest_cc0.json`

## Geometry, rig and materials

| Item | Verified result |
|---|---:|
| Hero mesh | 19,282 triangles |
| LOD 1 mesh | 9,641 triangles |
| LOD 2 mesh | 4,242 triangles |
| Skeleton | 24 joints |
| Animation clips | 11 |
| Animation channels | 72 per clip |
| Texture resolution | 2,048 × 2,048 |
| Embedded GLB PBR maps | Base colour, normal, packed ORM |
| GLB size | 6,848,368 bytes |

The base-colour map was warmed to a tawny African lion coat. The normal and packed ORM maps were retained. All three LOD meshes share the imported PBR material and skeleton.

## Animation set

`Lion_Attack`, `Lion_Call`, `Lion_Die`, `Lion_Eat`, `Lion_Hit`, `Lion_Idle`, `Lion_Jump`, `Lion_LookAround`, `Lion_Run`, `Lion_Trot`, `Lion_Walk`.

## Godot integration

- Capsule collision: radius 0.45 m, height 1.5 m.
- Navigation agent: radius 0.45 m, height 1.5 m.
- LOD switching: hero 0–40 m, LOD1 40–95 m, LOD2 from 95 m.
- Controller supports idle, wandering, stalking distant prey, pursuing nearby prey, close-range attack events and defensive retreat.
- The main wildlife placement component now spawns the lion at the validated savannah cell `(15.125 km, 9.625 km)`, elevation approximately 944.78 m, and registers it with the wildlife and world-streaming groups.

## Verification results

| Check | Result |
|---|---|
| GLB header, version and declared length | PASS |
| Three embedded PBR images | PASS |
| 24-bone skeleton and 11 animation clips | PASS |
| Three LOD mesh triangle counts | PASS |
| Godot 4.8 import and scene load | PASS |
| Base-colour, normal and packed roughness texture import | PASS |
| Walk animation playback | PASS |
| Prey stalking and close-range attack event | PASS |
| Defensive threat response | PASS |
| Live-world savannah placement, terrain height and groups | PASS |
| Godot 4.8 showcase render on Intel UHD 620 | PASS |

## Remaining QA

- Review the lion under final in-world day/night lighting and weather.
- Profile GPU memory and frame-time impact on the target Intel UHD 620 / 8 GB machine.
- Extend herd/pride social behaviour, cubs and coordinated hunting before treating the species AI as feature-complete.

## Rights

The source model is listed by Mint as CC0 1.0 Universal. KYLAN uses a modified tawny coat map, two decimated skinned LOD meshes, renamed animation clips and an original Godot controller and gameplay scene. No Far Cry source model or texture was used.
