# KYLAN Full-Game Execution Plan

## Baseline
- Engine: Godot 4.8.8 Compatibility.
- Existing vertical slice: Perimeter Breach, 2.5 km streaming, Kalo civilians, vehicle, elephant, weather, day/night, save/load and main menu.
- Complete campaign: 23 authored main-mission briefs exist in documentation but are not implemented.
- This plan prioritizes reusable campaign/narrative foundations first, then mission content, systems integration, graphics, performance and packaging.

## Architecture Decisions
- Keep narrative state independent from mission-specific code.
- Use a versioned JSON/Dictionary narrative state with stable event IDs and choice history.
- Define mission resources as JSON for portability and testability.
- Extend the existing SaveSystem rather than add a competing save manager.
- Keep the existing vertical-slice MissionDirector until the new campaign director is integrated and tested.

## Task List

### Phase 1 — Persistent campaign foundation
- [ ] Task 1: Add NarrativeState with every core choice variable and exact defaults from docs/STORY/12.
- [ ] Task 2: Add mission registry for all 23 stable mission IDs and prerequisite metadata.
- [ ] Task 3: Implement M01 campaign mission state, objectives, evidence reward and recovery outcome.
- [ ] Task 4: Integrate narrative save/load migration with existing save format.
- [ ] Task 5: Add chapter HUD and journal review for campaign evidence/choices.

### Phase 2 — Mission breadth
- [ ] Implement M01B and M01C, then Act I gating.
- [ ] Implement representative missions for Acts II–V.
- [ ] Implement all 23 mission briefs only after mission framework is stable.
- [ ] Add companion, faction, evidence and world-state directors.

### Phase 3 — Systems completeness
- [ ] Improve enemy tactics and stealth.
- [ ] Add civilian schedules and faction reactions.
- [ ] Add inventory, progression, checkpoints and difficulty.
- [ ] Complete vehicle physics, traffic, audio and effects.
- [ ] Expand wildlife species and animation hooks.
- [ ] Add combat/explosion feedback and local audio assets.

### Phase 4 — Graphics and performance
- [ ] Render-inspect ocean, terrain, city, weather, vehicle and wildlife.
- [ ] Implement scalable settings per Low/Balanced/High/Cinematic presets.
- [ ] Measure actual FPS/RAM on the target PC.
- [ ] Add testable equivalents for required graphics specifications.
- [ ] Prepare Windows export preset and clean package.

### Checkpoints
- [ ] Phase 1: narrative state round-trip tests, M01 success/recovery tests and full suite pass.
- [ ] Phase 2: 23 mission resources validate, all mission prerequisites resolve, campaign route test passes.
- [ ] Phase 3: critical gameplay flows run without placeholders.
- [ ] Phase 4: actual screenshots and performance data exist, export starts on Windows.

## Risks and Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| 23 missions are mostly narrative briefs | High | Build a data-driven resource framework and implement/review missions in vertical slices. |
| Physical hardware unavailable | High | Record headless/automated limits and do not claim target-PC performance. |
| Asset licensing unknown | High | Use original/procedural assets and provenance checks; no external unlicensed download. |
| Existing uncommitted work | High | Preserve files, file-own changes and run diff checks after every phase. |

## Agent/CLI Usage
- Claude Code: implementation and independent review.
- OpenCode: bounded specialist reviews and code quality where availability permits.
- Gemini CLI: independent alternative review and verification where quota permits.
- Custom subagents: use only available local subagent registry; record session IDs and never claim unexecuted packages.
