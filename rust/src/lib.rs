use godot::prelude::*;

pub mod health;
pub mod movement;
pub mod player;

struct KylanExtension;

#[gdextension]
unsafe impl ExtensionLibrary for KylanExtension {}
