/// Player health rules shared by the player controller and combat systems.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Health {
    maximum: f32,
    current: f32,
}

impl Health {
    pub fn new(maximum: f32) -> Self {
        let maximum = if maximum.is_finite() { maximum.max(0.0) } else { 0.0 };
        Self { maximum, current: maximum }
    }

    pub fn current(&self) -> f32 { self.current }
    pub fn maximum(&self) -> f32 { self.maximum }
    pub fn is_alive(&self) -> bool { self.current > 0.0 }

    pub fn apply_damage(&mut self, amount: f32) {
        if amount.is_finite() && amount > 0.0 {
            self.current = (self.current - amount).max(0.0);
        }
    }

    pub fn heal(&mut self, amount: f32) {
        if amount.is_finite() && amount > 0.0 {
            self.current = (self.current + amount).min(self.maximum);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::Health;

    #[test]
    fn starts_at_maximum_health() {
        let health = Health::new(100.0);
        assert_eq!(health.current(), 100.0);
        assert!(health.is_alive());
    }

    #[test]
    fn damage_cannot_reduce_health_below_zero() {
        let mut health = Health::new(100.0);
        health.apply_damage(150.0);
        assert_eq!(health.current(), 0.0);
        assert!(!health.is_alive());
    }

    #[test]
    fn healing_cannot_exceed_maximum_health() {
        let mut health = Health::new(100.0);
        health.apply_damage(40.0);
        health.heal(80.0);
        assert_eq!(health.current(), 100.0);
    }

    #[test]
    fn invalid_or_negative_amounts_do_not_change_health() {
        let mut health = Health::new(100.0);
        health.apply_damage(f32::NAN);
        health.heal(-5.0);
        assert_eq!(health.current(), 100.0);
    }
}
