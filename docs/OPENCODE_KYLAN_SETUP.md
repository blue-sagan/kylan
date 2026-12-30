# KYLAN OpenCode setup

Last verified: 2026-12-29 (EAT)
Project: C:\KYLAN
OpenCode: 2.6.7
Godot: 4.8 Stable
Godot MCP server and project add-on: zeegzoog/godot-mcp 0.21.0

## Installed project skills

The project-local skills live under .opencode/skills and are loaded by OpenCode for this repository:

- game-development-router
- godot-mcp-workflow
- kylan-world-simulation
- kylan-gameplay-systems
- kylan-3d-asset-production
- kylan-qa-performance-release
- kylan-specialist-dispatch

AGENTS.md directs game-development tasks to load game-development-router first.

## Agent registries

The two registries are intentionally separate:

- 66 generic specialist-* review agents, migrated to OpenCode V2 permission syntax and read-only permissions.
- 61 task-scoped kylan-01-* through kylan-61-* agents, generated from docs/kylan-specialist-workpackages.json and their matching .claude/agents definitions.
- kylan-orchestrator is the project primary agent and is the default for new KYLAN sessions.
- kylan-workpackage-orchestrator coordinates the 61 task agents.

The 61 package agents can edit only their registered implementation files and focused test paths. Their shell actions require approval; they cannot spawn child agents. Generic reviewers cannot edit, run shell commands or spawn child agents. Environment-file reads retain approval gates.

## Dispatch safety

Maximum task-agent concurrency: six, suitable for the 8 GB target PC.

The only cross-agent implementation-file collision currently identified is:

- K01 kylan-01-world-architect and K04 kylan-04-terrain-streaming-qa both own godot/scripts/kivala_world_builder.gd. They must be dispatched in separate batches.

See .opencode/skills/kylan-specialist-dispatch/references/file-ownership-conflicts.md.

## Existing local toolchain

Already installed and verified:

- Godot 4.8 Stable at C:\Godot engine\Godot_v4.8-stable_win64_console.exe
- Godot MCP bridge and project add-on 0.21.0
- Rust 1.100.1 and Cargo 1.100.1
- Python 3.15.2
- Node.js 26.13.1
- Git 2.56.1
- Blender 5.3.1 at C:\Program Files\Blender Foundation\Blender 5.3\blender.exe

No additional engine, SDK or Python environment manager was required for the present project scripts.

## MCP status

Game-relevant integrations verified connected after reload:

- godot
- github
- context7

Other existing global integrations were left unchanged. At the last check, deskmcp was unavailable at localhost:8765, n8n returned HTTP 404, and Supabase required authentication; these are not required for the local Godot game build and were not modified.

## Preservation and execution status

- Original .opencode/agents and AGENTS.md were backed up to C:\KYLAN-recovery\opencode-install-backup-20261229 before migration.
- Global provider definitions, API keys, credentials and billing settings were not changed.
- No additional third-party OpenCode plugins or paid services were installed.
- No KYLAN specialist batch was launched as part of this setup.
- No commit, push, deployment or publishing action was performed.
- Existing OpenCode sessions/tabs were left in place. The project default applies to new KYLAN sessions; it does not rewrite the agent already selected in an existing session.

## Verification

- OpenCode CLI loaded all 66 generic specialist agents and all 61 task-scoped KYLAN agents.
- OpenCode loaded all seven project skills and the project-local default_agent configuration.
- OpenCode reload completed successfully.
- Godot MCP remained connected.
- File ownership collision report generated and verified.
