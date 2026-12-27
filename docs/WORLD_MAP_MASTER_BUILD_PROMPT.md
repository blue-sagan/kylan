# Claude Code task — Build KYLAN's authoritative world map

You are the primary implementation agent. Work directly in the existing workspace `C:\KYLAN` and the already configured Git branch `world-map/phase-1-master-geography` in `blue-sagan/kylan`. First inspect the whole project and current git status. Do not overwrite the existing player, Rust extension, Mavuno scene, or tests. Do not create another repository. Do not commit or push.

## Objective
Build the first real production deliverable for the world of **KYLAN: Shadows of Kivala**: an extensive, continuous, geographically believable fictional East African country map. Target the freedom and geographical variety associated with Just Cause 2 and the lush, explorable tropical environments associated with Far Cry 3, without copying either game's map, assets, names, or layouts.

This milestone is the authoritative geographical master map and reproducible data pipeline—not the complete playable terrain yet. It must be useful as the source of truth for future terrain generation, region streaming, roads, missions, settlements, wildlife and navigation.

## Fixed world specification
- 30 km × 30 km = 900 km² nominal country footprint.
- Seven connected regions: Kalo City, Mavuno, Ndera Forest, Kivala Highlands, Eastport, Red Valley and Iron Ridge.
- Eastport meets an Indian Ocean-inspired coastline on the eastern edge.
- The seven regions must form one coherent country with believable adjacency and natural transitions. Do not make seven isolated islands/levels.
- Coordinate system: origin at south-west; X east, Y north; map extents 0..30 km; elevations in metres above sea level. Godot mapping: X_world=(X_km-15)*1000, Z_world=(15-Y_km)*1000, Y_world=elevation_m.
- 30×30 = 900 one-kilometre strategic sectors. Each 1 km sector can later contain sixteen 250 m terrain streaming chunks. 250 m cells across the map are 120×120 (14,400 cells).
- A 121×121 elevation sample grid at 250 m spacing is appropriate for the initial coarse heightfield.

## Geographic character
Design coherent East African-inspired landforms and biomes:
- Great Rift Valley-style escarpments and fault valleys.
- Volcanic mountain ranges, highland plateaus, ridges, mountain passes and crater lakes.
- Rolling agricultural hills and fertile river valleys.
- Dense tropical and montane rainforest, bamboo forest, waterfalls, ravines and caves.
- Savanna grassland, acacia woodland, thorn scrub and semi-arid plains.
- Freshwater lakes, connected river/tributary networks, seasonal streams and wetlands.
- Indian Ocean-style coastline, beaches, cliffs, mangroves, lagoons, estuaries and islands if geographically justified.
- Rocky industrial/mining terrain and rugged woodland.
Transitions must be driven by elevation, rainfall, drainage and regional climate, not straight artificial biome bands. Rivers should originate in high terrain and flow downhill to lakes, wetlands or the coast. Give the country a coherent watershed system.

## Seven region identities
1. **Kalo City:** capital, government district, commercial centre, informal settlements, suburbs, markets, transport terminals, industrial areas, river corridors and surrounding hills.
2. **Mavuno:** fertile agricultural heartland, farms, plantations, villages, rolling hills, red-earth roads, rivers, bridges and acacia woodland. Preserve the existing Mavuno prototype; do not replace it.
3. **Ndera Forest:** dense tropical/montane forest, rivers, waterfalls, ravines, caves, forest trails, remote communities and wildlife corridors.
4. **Kivala Highlands:** volcanic/highland massifs, plateaus, steep ridges, mountain forests, moorland, cold valleys, passes and isolated settlements.
5. **Eastport:** coastal port, shipping/industrial facilities, beaches, mangroves, fishing communities, lagoons, estuaries and coastal forest.
6. **Red Valley:** Rift Valley-inspired escarpments, dry savanna, red-earth plains, rocky canyons, crater lakes, seasonal rivers and thorn scrub.
7. **Iron Ridge:** mineral-rich rocky mountains, mines, quarries, industrial compounds, tunnels, mountain roads and rugged valleys.

## Required outputs
Create a clean, discoverable map workspace, preferably under `world/` and `tools/world_map/`, with:

1. **Canonical source data** (JSON or another dependency-free structured format) describing:
   - world dimensions, coordinate convention, scale and seed;
   - seven region polygons and metadata;
   - major elevation control points / landform descriptors;
   - lakes, rivers and tributaries with ordered coordinate/elevation points;
   - biome definitions and their climate/elevation rules;
   - primary/secondary roads, trails, rail, bridges, ports and airstrips;
   - capital, towns, villages, landmarks, industrial/military sites;
   - wildlife habitat zones;
   - sector/streaming metadata.
2. **Generated machine-readable outputs:**
   - 900 unique 1 km sector records with stable IDs and region/biome assignment;
   - 121×121 deterministic elevation samples at 250 m spacing;
   - 120×120 biome classification raster at 250 m cell size;
   - a compact game-facing JSON index with feature IDs and world coordinates.
3. **A polished top-down SVG map** (at least 1600×1600 logical pixels) with:
   - all seven region boundaries and labels;
   - topographic/elevation shading or contours;
   - lakes, rivers and coast;
   - national highways, secondary roads, tracks and rail where appropriate;
   - settlements and important landmarks;
   - 30×30 km boundary, 1 km grid references, north arrow, scale bar, legend and coordinate labels.
   Make it legible at both full-map and zoomed viewing scales. The SVG must be generated from the canonical data, not hand-maintained separately.
4. **A world design document** explaining regional adjacency, mountain systems, rift alignment, watersheds, climate/biome transitions, settlements and transport logic.
5. **A reproducible generator** using Python standard library only unless the repository already has an installed dependency that is clearly justified. Avoid adding large packages.
6. **Automated validation tests** for:
   - exactly seven unique regions;
   - all region polygons and feature coordinates within bounds;
   - every one of the 900 sector centres assigned to exactly one region (no holes or ambiguous overlaps);
   - 900 unique stable sector IDs;
   - exact elevation and biome raster dimensions;
   - finite, plausible elevation ranges;
   - rivers flow downhill at every consecutive point;
   - all named settlements/landmarks fall in their declared region;
   - roads/major routes form a connected national network linking the capital to every regional hub;
   - generated SVG includes all region labels, legend, scale and grid.
7. **A one-command build/test script** for regenerating the map and running validation.

## Cartographic layout guidance
Use a thoughtful regional arrangement rather than arbitrary rectangles. A plausible starting arrangement:
- Kivala Highlands in the north-west / northern interior.
- Ndera Forest in the west-central watershed below the highlands.
- Mavuno in the south-west and fertile central-west.
- Iron Ridge in the north-east.
- Kalo City in the central/eastern river-confluence corridor.
- Red Valley in the south-central/eastern rift basin.
- Eastport in the south-east/eastern coastal belt.
Adjust boundaries as needed to make the geography coherent and ensure every sector centre belongs to one region. Keep the coast and rivers physically consistent with elevation.

## Performance and architecture
The target PC is an Intel Core i5-8365U, 8 GB RAM, Intel UHD 620. This is a long-term 900 km² world, not a 900 km² active scene. Never load all terrain, foliage, props, NPCs or wildlife at once. Keep the data format streamable and deterministic. Avoid giant per-object scenes. Plan 1 km sectors containing sixteen 250 m terrain chunks; active terrain should be player-neighbourhood only. Do not promise performance without measurements.

## Working rules
1. Inspect `C:\KYLAN`, the current branch and all existing files before editing.
2. Read the shared `AGENTS.md` instructions.
3. Preserve the working Godot/Rust player and Mavuno prototype.
4. Write tests before implementing generator logic; demonstrate the tests fail, then make them pass.
5. Keep source data authoritative and generated outputs reproducible.
6. Use stable IDs and document coordinate transforms.
7. Do not introduce copyrighted game assets or copied maps.
8. Do not add paid services, API keys, external accounts, cloud resources or billing.
9. Do not commit, push, merge, delete files or change repository settings.
10. Run all map tests, generator, and Godot headless checks if Godot files changed.
11. Inspect generated SVG and data outputs for obvious cartographic errors.
12. If blocked, diagnose and find a safe local alternative; do not silently skip a requirement.

## Completion report
When finished, report:
- files created/changed;
- map dimensions, sector/chunk counts and region layout;
- generated artifacts and how to open the SVG;
- exact tests and commands run with their actual outcomes;
- any limitations or unfinished work.
Do not claim the entire playable 900 km² terrain is finished. This milestone is the validated master map and data pipeline.