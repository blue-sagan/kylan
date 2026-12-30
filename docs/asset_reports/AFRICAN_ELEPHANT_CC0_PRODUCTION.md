# KYLAN — African Savannah Elephant CC0 Production Report

**Asset ID:** `KYL-WLD-ELEPHANT-CC0-002`  
**Species:** African savannah elephant (`Loxodonta africana`)  
**Production date:** 2026-12-29  
**Engine:** Godot 4.8  
**Status:** Integrated into the live savannah world; automated asset, behaviour and showcase-render checks pass. Final in-world lighting and hardware profiling remain.

## Deliverables

- Blender source: `art_source/wildlife/animated_cc0/african_elephant_cc0_production.blend`
- Exported model: `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_cc0_animated_lods.glb`
- Godot gameplay scene: `godot/scenes/assets/wildlife/african_elephant_cc0.tscn`
- Wildlife controller: `godot/scripts/wildlife/african_elephant_cc0.gd`
- Blender preview render: `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_cc0_production_preview.png`
- Godot 4.8 in-engine render: `godot/assets/wildlife/large_mammals/african_elephant/african_elephant_cc0_godot_preview.png`
- Machine-readable manifest: `godot/assets/wildlife/large_mammals/african_elephant/asset_manifest_cc0.json`

## Geometry, rig and materials

| Item | Verified result |
|---|---:|
| Hero mesh | 18,564 triangles |
| LOD 1 mesh | 9,282 triangles |
| LOD 2 mesh | 4,084 triangles |
| Skeleton | 24 joints |
| Animation clips | 11 |
| Animation channels | 72 per clip |
| Texture resolution | 2,048 × 2,048 |
| Embedded GLB PBR maps | Base colour, normal, packed ORM |
| GLB size | 5,927,484 bytes |

The Godot import was inspected directly. All three LOD meshes import with a `StandardMaterial3D`; the albedo, normal and packed roughness textures are present. The LOD meshes share the same imported material and skeleton.

## Animation set

`Elephant_Attack`, `Elephant_Call`, `Elephant_Die`, `Elephant_Eat`, `Elephant_Hit`, `Elephant_Idle`, `Elephant_Jump`, `Elephant_LookAround`, `Elephant_Run`, `Elephant_Trot`, `Elephant_Walk`.

## Godot integration

- Capsule collision: radius 0.9 m, height 3.8 m.
- Navigation agent: radius 0.9 m, height 3.8 m.
- LOD switching: hero 0–45 m, LOD1 45–105 m, LOD2 from 105 m.
- Controller supports idle, habitat-bounded wandering and threat-driven fleeing.
- The live wildlife placement component now spawns this CC0 scene at the validated savannah habitat anchor. The existing older elephant scene and its original asset tests remain intact.

## Verification results

| Check | Result |
|---|---|
| GLB header, version and declared length | PASS |
| Three embedded PBR images | PASS |
| 24-bone skeleton and 11 animation clips | PASS |
| Three LOD mesh triangle counts | PASS |
| Godot 4.8 editor scan and GLB import | PASS |
| Godot scene, collision, navigation and LOD test | PASS |
| Base-colour, normal and roughness texture import | PASS |
| Walk animation playback and threat-to-run transition | PASS |
| Wandering and threat escape without baked navigation | PASS |
| Main-world savannah placement, terrain height, groups and streamed habitat chunk | PASS |
| Godot 4.8 showcase render on Intel UHD 620 | PASS |

## Remaining QA

- Review the elephant under the final in-world day/night lighting and biome weather conditions.
- Profile GPU memory and frame-time impact on the target Intel UHD 620 / 8 GB machine.
- Add herd/social behaviours and water-seeking before treating the species AI as feature-complete.

## Rights

The source model is listed by Mint as CC0 1.0 Universal. The model was modified for KYLAN by tinting the skin base-colour map, creating two decimated skinned LOD meshes, renaming clips and integrating a custom Godot controller and gameplay scene. No Far Cry source model or texture was used.
