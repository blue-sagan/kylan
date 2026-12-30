use godot::classes::{CharacterBody3D, ICharacterBody3D};
use godot::prelude::*;

use crate::health::Health;
use crate::movement;

#[derive(GodotClass)]
#[class(base=CharacterBody3D)]
pub struct KylanPlayer {
    #[base]
    base: Base<CharacterBody3D>,
    health: Health,
    #[export]
    move_speed: f32,
    #[export]
    sprint_multiplier: f32,
    #[export]
    jump_velocity: f32,
    #[export]
    gravity_strength: f32,
    #[export]
    acceleration: f32,
    #[export]
    deceleration: f32,
    #[export]
    mouse_sensitivity: f32,
}

#[godot_api]
impl ICharacterBody3D for KylanPlayer {
    fn init(base: Base<CharacterBody3D>) -> Self {
        Self {
            base,
            health: Health::new(100.0),
            move_speed: 5.0,
            sprint_multiplier: 1.55,
            jump_velocity: 4.8,
            gravity_strength: 18.0,
            acceleration: 24.0,
            deceleration: 30.0,
            mouse_sensitivity: 0.0025,
        }
    }
}

#[godot_api]
impl KylanPlayer {
    /// Current player health, clamped to the configured maximum.
    #[func]
    pub fn get_health(&self) -> f32 {
        self.health.current()
    }

    /// Maximum player health.
    #[func]
    pub fn get_max_health(&self) -> f32 {
        self.health.maximum()
    }

    /// Apply positive finite damage to the player.
    #[func]
    pub fn apply_damage(&mut self, amount: f32) {
        self.health.apply_damage(amount);
    }

    /// Restore positive finite health, never exceeding the maximum.
    #[func]
    pub fn heal(&mut self, amount: f32) {
        self.health.heal(amount);
    }

    /// Whether the player currently has health remaining.
    #[func]
    pub fn is_alive(&self) -> bool {
        self.health.is_alive()
    }

    /// Exposed for deterministic movement tests and AI/navigation callers.
    #[func]
    pub fn calculate_planar_velocity(
        &self,
        input: Vector2,
        yaw: f32,
        sprinting: bool,
    ) -> Vector3 {
        let speed = if sprinting {
            self.move_speed * self.sprint_multiplier
        } else {
            self.move_speed
        };
        movement::planar_velocity(input, yaw, speed)
    }

    /// Applies controller input and advances the CharacterBody3D using Godot physics.
    #[func]
    pub fn update_controller(
        &mut self,
        input: Vector2,
        jump_pressed: bool,
        sprinting: bool,
        delta: f64,
    ) {
        let dt = if delta.is_finite() {
            (delta as f32).clamp(0.0, 0.1)
        } else {
            0.0
        };
        let yaw = self.base().get_rotation().y;
        let target = self.calculate_planar_velocity(input, yaw, sprinting);
        let mut velocity = self.base().get_velocity();
        let has_input = input.length_squared() > 0.0001;
        let rate = if has_input { self.acceleration } else { self.deceleration };

        velocity.x = movement::move_toward(velocity.x, target.x, rate * dt);
        velocity.z = movement::move_toward(velocity.z, target.z, rate * dt);

        if self.base().is_on_floor() {
            if jump_pressed {
                velocity.y = self.jump_velocity;
            } else if velocity.y < 0.0 {
                velocity.y = 0.0;
            }
        } else {
            velocity.y -= self.gravity_strength * dt;
        }

        self.base_mut().set_velocity(velocity);
        self.base_mut().move_and_slide();
    }
}
