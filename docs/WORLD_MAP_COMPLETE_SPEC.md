# KYLAN Complete Physical World Map — Implementation Brief

## Mission
Finish the authoritative, complete physical master map for KYLAN: Shadows of Kivala in the existing C:\\KYLAN repository. This is a geography-first milestone. Do not start settlements, missions, roads, gameplay, NPCs, props or foliage scene instancing beyond what is needed to validate the physical map. Deliver a coherent map with rivers, Indian Ocean, lakes, exactly two major mountains, exactly 32 named hills and 68% thick forest coverage.

## Non-negotiable project constraints
- Preserve Godot 4.8 Compatibility renderer, Rust GDExtension, player controller, Mavuno scene and existing tests.
- Windows 11, Intel i5-8365U, 8 GB RAM, Intel UHD 620. Use deterministic Python standard library only; no large deps, no paid services, no API keys.
- Existing 30 x 30 km playable land footprint = 900 km², seven existing regions and coordinate convention (x east, y north, elevation metres). Keep the existing 900 land sectors and do not silently change the country size.
- Ocean is displayed beyond the eastern coast as a cartographic/map margin and as a distinct water layer; do not count ocean in the 900 km² terrestrial land denominator.
- Do not commit, push, merge, delete user data, change settings or restructure the project.
- Inspect current files and git status before edits. Use TDD: add failing tests for each new requirement before implementing.
- Load and follow installed gamedev-skills router first. Then use relevant Godot 4.8, procedural-gen, game-visuals, create-game-assets (only if assets are actually needed), performance-optimization and level-design skills. Cite skill folder names in docs/implementation report. Do not copy copyrighted game maps/assets.

## Exact physical geography requirements
1. Two and only two named major mountain massifs:
   - Kivala Crown in the north-west/highlands, summit 3,800–4,200 m.
   - Iron Ridge Massif in the north-east, summit 2,800–3,300 m.
   They must be distinct landforms with coherent slopes, foothills, saddles/passes, ridgelines and drainage. No third feature may be classified as a major mountain.
2. Exactly 32 distinct, named hill landforms in the canonical source data. Stable IDs HILL_001..HILL_032; each has region, centre x/y km, base radius, summit elevation, prominence and shape descriptor. Distribute plausibly across Mavuno, Ndera, Kalo outskirts, Red Valley and Iron Ridge foothills; don't place all in one area. Hills are subordinate to the two massifs and must not be counted as extra mountains.
3. Hydrology:
   - A named, ordered river network with multiple tributaries and at least one major trunk river; every consecutive river point flows downhill or is level only where explicitly flagged as a lake/delta reach.
   - At least 3 named freshwater lakes with closed shorelines/basins, area/shoreline data and elevation consistent with surrounding terrain.
   - Seasonal streams/wetlands may be included as additional distinct classes.
   - Ocean is a named Indian Ocean-inspired body east of the Eastport coastline, with coastline polyline, beaches/cliffs/mangrove/estuary segments and map-margin sea fill.
   - River mouths must reach a lake, wetland, estuary or ocean. No river terminates inland without a documented sink.
4. Forest:
   - Target 68.0% forest coverage of terrestrial land cells, excluding ocean and lake surfaces. Compute exact percentage from the 120x120 250m biome/land-cover grid (and report numerator/denominator and actual percentage); target tolerance +/-0.25 percentage points.
   - Forest must be thick, not sparse tree scatter: dense multi-layer evergreen/seasonal tropical and montane forest, canopy closure 75–95%, understory/shrub layer, emergent trees, lianas/ferns where biome-appropriate, dense edge transition, occasional clearings, riparian corridors and realistic canopy variation.
   - Distinguish montane rainforest, moist tropical forest, bamboo forest, riverine forest, coastal forest and mangrove. Do not label agricultural mosaic, savanna, scrub, urban, lake or ocean as forest.
   - Generate forest coverage as a spatially coherent mask/polygons/raster, not random independent pixels. Create stable forest patch IDs and canopy density values. Future runtime foliage instancing is out of scope; deliver efficient mask/patch data for streaming.
5. Terrain:
   - 121x121 elevation grid, 250m spacing, deterministic seed.
   - Coherent East African topography: Great Rift escarpment/floor, highland plateaus, volcanic massif, forested ravines, valleys, savanna lowlands, coastal plain and realistic bathymetry only if ocean raster is supplied.
   - Smooth transitions without abrupt region-boundary cliffs. Terrain must not be a generic sine-wave texture. Use landform control points / radial kernels + deterministic multi-scale noise and drainage-aware erosion approximation; document method and limitations.
6. Cartography:
   - Produce a polished, legible SVG at least 2000px high/wide for land plus eastern ocean margin.
   - Draw shaded relief or hypsometric elevation, contours, region borders/labels, exactly 2 mountain symbols/labels, all 32 numbered/labelled hills, all lakes, all rivers and tributaries, coast/ocean, forest cover/forest density overlays, legend, north arrow, coordinate ticks, 1km grid and 5km scale bar.
   - SVG generated only from canonical source/generated data; no manually divergent map.
7. Canonical and generated data:
   - Authoritative source files for landforms, hydrology, forest coverage and coastline.
   - Generated 900 sector records; 121x121 elevation; 120x120 biome/land-cover raster; 120x120 forest mask/density raster; structured feature index.
   - Keep data compact and streamable. Do not create 900 individual Godot scenes or millions of foliage objects.
8. Tests:
   - Exactly 2 major mountains, 32 unique hill IDs, stable feature bounds and sensible summit/prominence.
   - 3+ lakes and 1+ named ocean, river network connectivity and downhill flow; river mouths reach valid water sinks.
   - 68% forest coverage within tolerance, no ocean/lake counted as land forest, no urban/savanna/agriculture classified forest, contiguous forest patch distribution and canopy density in expected ranges.
   - Elevation/raster dimensions and finite values, plausible regional elevation ranges, no holes/overlaps in region assignment, 900 sectors.
   - SVG includes all feature labels/layers and scale/grid/legend.
   - deterministic reproducibility: repeated generation yields identical JSON/SVG bytes.
9. Documentation:
   - Write world physical geography design doc explaining watersheds, mountains, hills, forest distribution, coast and biome transitions.
   - Document coverage calculation, raster conventions, streaming plan and generation commands.
10. Verification:
   - Run the generator, persistent map tests, deterministic repeat/hash check, inspect SVG output (render to PNG only if a local tool already exists), run Godot headless startup/regression and git diff --check.
   - Inspect artifacts rather than trusting logs. Report exact commands, counts, measured forest coverage, feature names/counts and test outcomes. Never claim unrun checks passed.

## Design choices / guardrails
- Existing seven region layout remains: Kalo City, Mavuno, Ndera Forest, Kivala Highlands, Eastport, Red Valley, Iron Ridge.
- Keep the current region polygons unless a test proves they cannot support a coherent continuous landmass. If any geometry must change, explain and validate the complete tiling and region area.
- Use exactly two major mountain objects; smaller landform hill catalog exactly 32.
- Forest area target is a measured raster statistic, not just a metadata claim. Since the 120x120 grid has 14,400 cells and some lake cells may be water, solve the exact count against land cells.
- Ocean lies outside the 30x30 land boundary in an eastward cartographic margin. The land coastline is the eastern edge; Eastport is coastal.
- Do not overstate this milestone as a fully playable 900 km² world. This is the complete physical master map/data pipeline; runtime terrain and foliage streaming is a later integration phase.
