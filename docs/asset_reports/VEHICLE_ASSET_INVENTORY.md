# KYLAN — Vehicle Asset Inventory

**Updated:** 2026-12-29  
**Engine:** Godot 4.8  
**Project:** `C:\KYLAN`

## Current production assets

| Asset | Model / scene | Gameplay state | Verification |
|---|---|---|---|
| Kivala Ranger Utility 4x4 | `godot/assets/vehicles/kivala_utility_4x4/`; `godot/scenes/assets/kivala_utility_4x4.tscn` | Drivable VehicleBody3D; four VehicleWheel3D nodes; player entry/exit; lights; damage; repair; LOD | Existing live-world placement and vehicle-system tests documented in its manifest |
| Kivala Armoured Utility 4x4 | `godot/assets/vehicles/kivala_armoured_utility_4x4/`; `godot/scenes/assets/kivala_armoured_utility_4x4_prop.tscn` | Static world prop only; integrated mesh and collision; not drivable | Blender source/preview and GLB export succeeded; Godot 4.8 import completed; headless scene test passed |
| Kivala Lifted Utility Pickup | `godot/assets/vehicles/kivala_lifted_pickup/`; `godot/scenes/assets/kivala_lifted_pickup_prop.tscn` | Static world prop only; integrated mesh and collision; not drivable | Blender source/preview and GLB export succeeded; Godot 4.8 import completed; headless scene test passed |

## Armoured Utility 4x4 — current details

- Blender source: `art_source/vehicles/kivala_armoured_utility_4x4_source.blend`
- Export: GLB/glTF 2.0, approximately 2.16 MB.
- Model: one integrated mesh primitive, one PBR material, three embedded texture images.
- Approximate intended dimensions after scene scaling: 4.37 m long × 2.24 m wide × 2.35 m high.
- Godot scene: `scenes/assets/kivala_armoured_utility_4x4_prop.tscn`.
- Test: `tests/armoured_utility_prop_test.gd` — verifies successful scene loading, imported mesh presence and collision shape.
- Preview: `assets/vehicles/kivala_armoured_utility_4x4_preview.png`.
- Source licence is not yet independently confirmed; do not distribute the source-derived model until the licence is verified.

## Lifted Utility Pickup — current details

- Blender source: `art_source/vehicles/kivala_lifted_pickup_source.blend`.
- Export: GLB/glTF 2.0, approximately 2.47 MB.
- Model: one integrated mesh primitive, one exported PBR material and three embedded texture images.
- Approximate intended dimensions after scene scaling: 4.56 m long × 2.23 m wide × 2.24 m high.
- Godot scene: `scenes/assets/kivala_lifted_pickup_prop.tscn`.
- Test: `tests/kivala_lifted_pickup_prop_test.gd` — verifies successful scene loading, imported mesh presence and collision shape.
- Preview: `assets/vehicles/kivala_lifted_pickup_preview.png`.
- Source licence is not yet independently confirmed; do not distribute the source-derived model until the licence is verified.

## Remaining vehicle production

The fleet is not complete. Still required:

- Separate, animated wheel/body components and drivable armoured SUV, patrol SUV, pickup, van and personnel transport variants.
- Multiple civilian hatchbacks, sedans, station wagons, taxis, minibuses, commuter vans, delivery vehicles, buses, trucks, motorcycles and three-wheelers.
- Luxury and premium SUVs with original fictional brand styling and detailed interiors.
- Vehicle-specific damage states, doors, indicators, passenger seating, camera positions, audio, mud/dust/water effects and validated physics.
- Additional source models, Blender originals, GLB exports, LODs, PBR textures and in-engine previews.
- Target-hardware performance and packaged-build verification on Intel UHD 620 / 8 GB.

This inventory separates a drivable vehicle from a static vehicle prop; neither is counted as completion of the full fleet.
