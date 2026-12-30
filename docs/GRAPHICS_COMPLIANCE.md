# KYLAN graphics specification compliance register

This register preserves every requested feature name, including the repeated **subsurface scattering** and **hit makers** occurrences. A feature is not COMPLETE just because a shader compiles or an add-on contains a capability. Visual, functional and performance verification require evidence from the running game.

## Status definition

- **NOT STARTED** — not implemented in the game project.
- **IN PROGRESS** — a related foundation exists, but the specified feature is incomplete.
- **IMPLEMENTED** — feature functionality is present in project source; not necessarily visually verified.
- **VISUALLY VERIFIED** — visible in a captured running-game scene.
- **FUNCTIONALLY VERIFIED** — actual gameplay behaviour has passed tests.
- **PERFORMANCE VERIFIED** — measured on target hardware/preset.
- **COMPLETE** — all relevant visual, functional and performance checks have passed.

## Evidence policy

Add-on capability is not game integration. Terrain3D/Proton Scatter sample shaders do not count until connected to KYLAN scenes and verified in gameplay. No feature below is marked COMPLETE without runtime screenshot, functional test and target-performance evidence.

## Compliance table

| Area | Exact requested terminology | Status | Current evidence | Remaining verification/action |
|---|---|---|---|---|
| DRIVING | **displacement** | NOT STARTED | Terrain elevation is generated as vertex geometry; no vehicle deformation/displacement feature is integrated. | Implement vehicle/surface deformation and inspect on a test track. |
| DRIVING | **emissive bloom** | NOT STARTED | No vehicle emissive bloom effect is configured. | Add vehicle-light emissive materials and renderer-supported glow; compare presets. |
| DRIVING | **instancing** | IMPLEMENTED | Forest vegetation uses per-chunk MultiMesh instancing with deterministic placement. | Visually inspect density, overdraw and LOD on target GPU. |
| DRIVING | **normal maps** | IN PROGRESS | The Kivala Ranger body and wheel materials include imported 256×256 normal maps for steel, paint, rubber, interior, seats and glass. | Capture the maps in a running scene, validate channel/orientation and inspect at grazing angles; extend to roads and the wider fleet. |
| DRIVING | **roughness maps** | IN PROGRESS | The Kivala Ranger body and wheel materials include imported 256×256 roughness maps for the current material set. | Verify roughness response under changing daylight/weather and extend to the wider vehicle and road libraries. |
| DRIVING | **ambient occlusion** | NOT STARTED | No game-owned AO setting/effect is validated in the active renderer. | Add renderer-safe AO or contact-shadow fallback and profile. |
| DRIVING | **soft shadows** | IN PROGRESS | A directional light casts shadows; softness and quality tiers are not verified. | Implement soft-shadow tiers and capture vehicle-shadow evidence. |
| DRIVING | **subsurface scattering (occurrence 1)** | NOT STARTED | No vehicle material uses subsurface scattering. | Use on suitable translucent vehicle materials or document fallback. |
| DRIVING | **planar reflections on water** | NOT STARTED | Water geometry exists, but no planar reflection pass is integrated. | Implement low-cost planar reflection fallback and inspect. |
| DRIVING | **procedural noise** | NOT STARTED | No vehicle/tire procedural-noise material or shader is integrated. | Add deterministic noise for dirt, tires and surface response. |
| DRIVING | **HDRI sky** | NOT STARTED | World uses a procedural sky, not a verified HDRI environment. | Add licensed low-resolution HDRI option and compare cost. |
| DRIVING | **subsurface scattering (occurrence 2)** | NOT STARTED | Repeated requested occurrence retained; no second independent vehicle SSS integration. | Track this repeated requirement separately and verify its use. |
| DRIVING | **scid decals** | NOT STARTED | No project-owned SCID decal system has been implemented. | Implement and inspect tire, scuff and road-contact decals. |
| DRIVING | **particles** | NOT STARTED | Addon particle support exists; driving dust/smoke effects are not wired into gameplay. | Add bounded vehicle particles with speed/surface gating. |
| DRIVING | **volumetric smoke** | NOT STARTED | No vehicle smoke system is integrated. | Create scalable smoke with non-volumetric fallback for UHD 620. |
| DRIVING | **heat haze distortion** | NOT STARTED | No heat-haze material/effect is integrated into vehicle scenes. | Implement limited distortion and inspect artifacting. |
| DRIVING | **God rays** | NOT STARTED | No volumetric light shafts are configured in the game world. | Add scalable sun-shaft approximation and profile. |
| DRIVING | **motion blur** | NOT STARTED | No motion-blur option/effect is integrated. | Implement optional low-cost blur only if renderer performance is acceptable. |
| DRIVING | **ripple simulation** | NOT STARTED | Lake/river surfaces exist, but no dynamic ripple response is integrated. | Add ripples for tire/water contact and inspect stability. |
| DRIVING | **volumetric light** | NOT STARTED | No volumetric lighting effect is enabled in the world. | Add distance-limited volumetric-look effect with fallback. |
| ANIMALS AND PEOPLE | **photo scanned assets** | NOT STARTED | Current civilian/hostile visuals are procedural blockout meshes; no scanned-asset provenance pipeline is complete. | Integrate licensed scanned assets and record provenance. |
| ANIMALS AND PEOPLE | **skeletal animation** | IN PROGRESS | The African savannah elephant prototype has a 16-bone rig and imported idle/walk animation clips with a passing animation-sync test. | Add remaining animal and human rigs, animation states, transitions, retargeting and in-world locomotion QA. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **golden hour** | IN PROGRESS | DayNightCycle computes warm sunrise/sunset light and sky tint; visual capture/performance verification is pending. | Add sunrise/sunset lighting and capture comparisons. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **procedural grass** | FUNCTIONALLY VERIFIED | `godot/scripts/kivala_world_builder.gd:445–555` builds seeded biome-aware grass MultiMeshes; `godot/tests/test_grass_streaming.gd` and `godot/tests/test_streamed_world_integration.gd` pass instance-budget and bounded-streaming checks. | Capture representative in-world grass across biomes and measure frame-time/RAM on the Intel UHD 620 before visual/performance completion. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **partical dust when walking** | NOT STARTED | No footstep-triggered surface dust is integrated. | Implement surface-specific particles and verify on foot. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **procedural modeling** | IMPLEMENTED | Terrain, forests and 2,213-building Kalo blockout are generated procedurally. | Improve architectural detail and inspect biome/settlement styles. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **clearcoat flake shader** | NOT STARTED | No project-owned clearcoat/flaked-paint shader exists. | Implement compatible shader and inspect hero assets. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **dynamic reflections** | NOT STARTED | No dynamic reflection system is integrated. | Implement quality-tiered reflections with low-end fallback. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **parallax occlusion mapping** | NOT STARTED | No project material uses parallax occlusion mapping. | Implement only where compatible and profile fill-rate cost. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **leaf translucency** | NOT STARTED | Tree sprites are alpha billboards; physical leaf translucency is not implemented. | Add light-transmitting leaf shader and inspect backlighting. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **cascaded shadow maps** | IN PROGRESS | Directional shadows are enabled; cascade tuning and transitions are unverified. | Configure and inspect distance cascade transitions. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **bevels** | NOT STARTED | Procedural box geometry does not use bevelled model edges. | Add bevel geometry to architecture/props. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **rigging** | IN PROGRESS | One African savannah elephant prototype has an imported 16-bone rig and passes rig/animation structural checks. | Build rigs for the rest of the wildlife and character roster; verify skinning, deformation and animation in live scenes. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **materials** | IMPLEMENTED | Terrain and city use StandardMaterial3D with colour/roughness values. | Build consistent PBR material library and inspect textures. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **procedural geometry** | IMPLEMENTED | Terrain chunks and city buildings/roads are generated as runtime meshes. | Add detailed meshes, seams, collision LOD and visual evidence. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **PBR textures** | IN PROGRESS | The Kivala Ranger has 18 base-colour, normal and roughness maps at 256×256 across body/wheel materials; other architecture and world assets still use limited material coverage. | Expand the project-owned PBR library across architecture, terrain, weapons, wildlife and the remaining fleet; verify import, colour space and runtime appearance. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **atmospheric scattering** | IN PROGRESS | Procedural sky/ambient environment exists; scattering is not implemented. | Add scalable atmospheric-scattering approximation. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **volumetric clouds** | NOT STARTED | No volumetric cloud system is integrated. | Add quality-tiered clouds and inspect horizon artefacts. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **GPU particles** | NOT STARTED | Add-ons expose GPU particle support; no gameplay GPU particle effect is validated. | Wire bounded effects into scenes and verify renderer fallback. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **high poly models** | IN PROGRESS | The elephant prototype is 43,728 LOD0 / 22,668 LOD1 triangles; the Ranger 4x4 has 32,344 LOD0 / 18,492 LOD1 triangles with source Blender files and distance LOD. | Create and integrate the remaining hero architecture, vehicles, wildlife and character assets; visually inspect silhouettes/material quality and profile memory/LOD transitions. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **ridged noise** | NOT STARTED | No project-owned ridged-noise terrain/material shader is integrated. | Add deterministic multi-scale noise within terrain budget. |
| ENVIRONMENT, RELIEF FEATURES, PHYSICAL FEATURES AND OBJECTS | **edge wear** | NOT STARTED | No edge-wear shader/material is integrated. | Add wear masks to props/vehicles and inspect scale. |
| GUN FIGHTS | **hit makers (occurrence 1)** | NOT STARTED | Weapon logic and mission damage work; no visual hit-marker feedback is verified. | Add hit-confirmation UI with hit/kill/block states. |
| GUN FIGHTS | **PBR materials** | IN PROGRESS | Basic StandardMaterial3D colour/roughness is used; weapon/character texture sets are missing. | Add licensed albedo/normal/roughness maps and inspect. |
| GUN FIGHTS | **global illumination** | NOT STARTED | No verified GI solution is enabled in the Compatibility renderer. | Use target-compatible baked/ambient approximation and profile. |
| GUN FIGHTS | **muzzle flash** | NOT STARTED | Weapon firing works, but no muzzle-flash effect is integrated. | Add flash particles/light and test lifetime. |
| GUN FIGHTS | **ragdoll physics** | NOT STARTED | Enemy death/state logic exists; no skeletal ragdoll is integrated. | Implement rigged ragdoll with bounded physics bodies. |
| GUN FIGHTS | **depth of field** | NOT STARTED | No depth-of-field effect or setting is integrated. | Add optional focal effect only if renderer cost is acceptable. |
| GUN FIGHTS | **dynamic shadows** | IN PROGRESS | Directional world shadow exists; dynamic weapon/explosion shadow response is not verified. | Add bounded dynamic lights/shadows and test toggles. |
| GUN FIGHTS | **sky atmosphere** | IN PROGRESS | Procedural sky and ambient environment are configured; combat atmosphere is not verified. | Integrate sky profiles and inspect combat contrast. |
| GUN FIGHTS | **spring recoil** | NOT STARTED | Weapon controller handles firing/ammo/cooldown; no spring recoil is implemented. | Add damped recoil response and deterministic tests. |
| GUN FIGHTS | **dynamic lights** | NOT STARTED | No muzzle/explosion dynamic-light system is integrated. | Add pooled short-lived lights and Low-preset fallback. |
| GUN FIGHTS | **hit makers (occurrence 2)** | NOT STARTED | Repeated requested occurrence retained; no second independent hit-maker integration. | Track separate hit-confirmation/impact feedback path. |
| GUN FIGHTS | **layered gun sounds** | NOT STARTED | Weapon firing has no verified layered shot/reload/impact audio. | Add original/licensed sounds and test bus routing. |
| EXPLOSIVES | **camera shake** | NOT STARTED | No explosive system or impact shake is integrated. | Add bounded impulse-based camera shake. |
| EXPLOSIVES | **dynamic lighting** | NOT STARTED | No explosion light system is integrated. | Add pooled flash lighting with quality scaling. |
| EXPLOSIVES | **shockwave** | NOT STARTED | No explosion shockwave visual/gameplay impulse is integrated. | Implement expanding ring/distortion alternative and test radius. |
| EXPLOSIVES | **flipbook simulation** | NOT STARTED | No explosion flipbook particles are integrated. | Implement spritesheet particles and inspect animation. |
| EXPLOSIVES | **burn decals** | NOT STARTED | No persistent burn-mark decals are integrated. | Add pooled decals with lifetime/cleanup tests. |
| EXPLOSIVES | **curl noise** | NOT STARTED | No curl-noise particle simulation is integrated. | Use bounded curl-noise motion for smoke/debris. |

## Summary

- Total tracked occurrences: **60** (duplicates retained).
- NOT STARTED: **43**.
- IN PROGRESS: **12**.
- IMPLEMENTED: **4**.
- VISUALLY VERIFIED: **0**.
- FUNCTIONALLY VERIFIED: **1**.
- PERFORMANCE VERIFIED: **0**.
- COMPLETE: **0**.

Basic procedural terrain/building geometry and MultiMesh forest instancing are implemented, but the full graphical brief is not. The Compatibility renderer and target GPU require per-feature fallbacks and measured budgets.
