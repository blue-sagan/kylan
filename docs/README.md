# KYLAN: Shadows of Kivala

## Development baseline

- Engine: Godot 4.8 Stable (existing installation at `C:\Godot engine`)
- Gameplay systems: Rust through godot-rust / GDExtension
- Renderer: Compatibility (OpenGL), targeting Intel UHD-class integrated graphics
- Platform: Windows 64-bit
- Initial scope: a small, streamed Mavuno prototype; not the full open world at once

## Workspace

- `godot/`: Godot project, scenes, assets, UI and rendering
- `rust/`: Rust GDExtension crate and gameplay systems
- `docs/`: design and technical documentation

## Performance constraints

The development PC has 8 GB RAM and Intel UHD 620 integrated graphics. Keep geometry, texture sizes, shadow counts and active NPC counts conservative. Use LODs, baked lighting where practical, and build the world in small regions.

## Current bootstrap

The Godot project starts in a minimal 40 m test scene. The Rust crate is a GDExtension skeleton; it must be compiled and registered before Godot can load it. No external assets are included yet.
