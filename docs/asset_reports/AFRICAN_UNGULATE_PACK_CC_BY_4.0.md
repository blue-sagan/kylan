# KYLAN — African Wildlife and Domestic Animal Pack

**Production date:** 2026-12-29  
**Engine:** Godot 4.8  
**Status:** Seven textured, animated species imported, tested and placed in the live world. They form 13 live individuals across four leader-following groups; the complete wildlife population currently contains 15 individuals across 9 species.

## Included species

| Species | Source mesh triangles | Texture images | Animations | Live population / habitat |
|---|---:|---:|---|---|
| African giraffe | 8,092 | 4 | Idle, Walk, Run | 2-member following herd / savannah |
| Plains zebra | 8,632 | 4 | Idle, Walk, Run | 4-member following herd / savannah |
| African rhinoceros (generic source model) | 12,212 | 4 | Idle, Walk, Run | 1 / savannah |
| Hippopotamus | 10,784 | 2 | Idle, Walk, Run | 2-member following pod / wetland beside lake |
| Dromedary camel | 10,424 | 4 | Idle, Walk, Run | 2-member following group / scrub |
| Domestic dog | 6,872 | 3 | Idle, Walk, Run | 1 / Kalo City |
| Domestic cat | 5,484 | 3 | Idle, Walk, Run | 1 / Kalo City |

## Source and licensing

The seven source GLBs come from the `Wildlife` pack by vinish.dev, licensed CC BY 4.0. The full license and attribution files are stored at:

- `godot/assets/wildlife/LICENSE_VINISH_CC_BY_4.0.txt`
- `godot/assets/wildlife/ATTRIBUTION_VINISH.txt`

Original GLBs are retained under `art_source/wildlife/vinish_wildlife_ccby4/wildlife/`. Editable Blender source files are saved under `art_source/wildlife/vinish_wildlife_ccby4/blender_sources/`.

## Godot integration

- Shared controller: `godot/scripts/wildlife/wildlife_ungulate_controller.gd`.
- Separate reusable scenes exist for each species.
- Each scene includes a species-sized capsule collision and NavigationAgent3D.
- Model roots are aligned to Godot's forward axis.
- Godot 4.8 automatic mesh LOD generation is enabled in each `.glb.import` sidecar.
- Wildlife species are registered in `wildlife_animals`; dogs and cats use `domestic_animals`. All seven are registered in `world_stream_anchors`.
- Savannah species use a validated 3×3 savannah habitat patch with terrain-slope checks.
- The hippopotamus uses a validated wetland cell with adjacent lake/river cells and a low-slope footprint.

## Automated verification

`godot/tests/test_african_ungulate_pack.gd` verifies all seven imported scenes, their animated mesh parts, Idle/Walk/Run clips, textured albedo and normal materials, automatic LOD import settings, collision, navigation and threat response.

`godot/tests/test_wildlife_population_placement.gd` verifies each animal's live-world placement, correct biome, terrain elevation, wildlife registration and remote terrain-streaming anchor. The hippo test also checks adjacency to a lake or river cell.

Godot previews are saved at `godot/assets/wildlife/ungulate_pack_godot_preview.png` (giraffe, zebra, rhino and hippo) and `godot/assets/wildlife/domestic_animals_godot_preview.png` (camel, dog and cat). Live-world screenshots are `godot/assets/wildlife/kivala_savannah_herd_world_preview.png` and `godot/assets/wildlife/kivala_savannah_herd_closeup_preview.png`. All were rendered on Intel UHD 620 using the Godot 4.8 Compatibility renderer. The live-world images are integration evidence, not final environment-art acceptance; vegetation density, final lighting and close-up visual quality remain in progress.

## Quality qualification

These are real textured and animated game assets, not greybox placeholders. Their animations are node-driven across separate mesh parts; they do **not** yet have full skeletal rigs. Their source detail and visual style are suitable for secondary/mid-distance wildlife populations, but they are not accepted as final close-up hero animals. A later production pass must add skeletal rigs, richer species-specific animation, higher-detail hero variants and final-world lighting review.
