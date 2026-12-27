use godot::prelude::*;

/// Converts local WASD-style input into a normalized world-space movement vector.
pub fn planar_velocity(input: Vector2, yaw: f32, speed: f32) -> Vector3 {
    let input = if input.length_squared() > 1.0 {
        input.normalized()
    } else {
        input
    };
    let sin_yaw = yaw.sin();
    let cos_yaw = yaw.cos();
    Vector3::new(
        (input.x * cos_yaw + input.y * sin_yaw) * speed,
        0.0,
        (-input.x * sin_yaw + input.y * cos_yaw) * speed,
    )
}

pub fn move_toward(current: f32, target: f32, max_delta: f32) -> f32 {
    if !current.is_finite() || !target.is_finite() || !max_delta.is_finite() {
        return 0.0;
    }
    if (target - current).abs() <= max_delta.max(0.0) {
        target
    } else if target > current {
        current + max_delta.max(0.0)
    } else {
        current - max_delta.max(0.0)
    }
}
