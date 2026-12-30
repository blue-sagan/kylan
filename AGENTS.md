# KYLAN — Shared AI Agent Instructions

## Project
KYLAN: Shadows of Kivala is an original single-player East African open-world FPS. The current Windows workspace is `C:\KYLAN`. Use the existing GitHub repository `blue-sagan/kylan`, on the current feature branch. Never create a second repository.

## Fixed technology and hardware constraints
- Godot 4.8 Stable, Compatibility renderer.
- Rust + godot-rust GDExtension for gameplay/performance-critical code.
- GDScript for Godot scene/editor integration only where useful.
- Windows 11 x64; Intel Core i5-8365U, 8 GB RAM, Intel UHD 620.
- Keep memory, draw calls, texture sizes and active simulation conservative.
- No Unreal Engine, no new paid services, no API-key/provider changes.

## Preserve the existing project
- Inspect before editing.
- Preserve the existing player controller, Rust GDExtension, Mavuno blockout and tests.
- Do not replace or restructure working systems without a demonstrated need.
- Keep changes scoped to the requested world-map milestone.
- Do not run destructive cleanup commands.
- Do not commit, push, merge, or change repository settings unless explicitly requested.
- Do not change API keys, authentication, billing or paid-provider settings.

## World design target
- Kivala is a fictional, geographically coherent East African country.
- Long-term world footprint: 30 km × 30 km (900 km²).
- Seven regions: Kalo City, Mavuno, Ndera Forest, Kivala Highlands, Eastport, Red Valley and Iron Ridge.
- Reference the exploration scale of Just Cause 2 and the dense tropical environmental character of Far Cry 3, but create wholly original geography, layouts, names, art and assets.
- Use East African physical geography: Great Rift Valley formations, volcanic highlands, escarpments, savanna, acacia woodland, montane/tropical forest, bamboo, freshwater lakes, rivers, seasonal wetlands, drylands and Indian Ocean coast.
- The world must be continuous, not seven disconnected levels.

## Coordinate convention
Unless the existing project already establishes a better documented convention, use:
- Master map coordinates in kilometres.
- Origin (0,0) at the south-west corner; X increases east, Y increases north.
- Extents 0..30 km on both axes.
- Elevation in metres above sea level.
- Godot conversion: world X = (map X km - 15) × 1000; world Z = (15 - map Y km) × 1000; world Y = elevation metres.
- Document any deviations explicitly and keep all tools/data consistent.

## Quality and verification
- Follow test-driven development for behavior and data-generation logic.
- Prefer deterministic, dependency-free tools and reproducible outputs.
- Validate geometry, sector coverage, feature coordinates, river flow, road connectivity and generated artifact dimensions.
- Run focused tests and the complete relevant test suite.
- Run Godot headless import/startup checks after any Godot integration.
- Report exact commands and results; never claim unrun tests passed.

For any game-development task, load the OpenCode project skill game-development-router first. It routes to godot-mcp-workflow, kylan-world-simulation, kylan-gameplay-systems, kylan-3d-asset-production and kylan-qa-performance-release. Use kylan-specialist-dispatch and kylan-workpackage-orchestrator for the 61 task-scoped KYLAN agents; do not confuse them with the 66 generic read-only specialist profiles.
