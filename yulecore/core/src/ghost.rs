//! Tamper-evident masked counter for in-memory coin balances.

use super::shoe::mix;

#[derive(Clone)]
pub struct Ghost {
    mask_hi: u64,
    encoded: u64,
    guard: u32,
}

impl Ghost {
    pub fn new(value: u64, salt: u64) -> Self {
        let mut g = Ghost {
            mask_hi: mix(salt ^ 0x5A3C_91E7),
            encoded: 0,
            guard: 0,
        };
        g.put(value);
        g
    }

    fn tag(mask: u64, value: u64) -> u32 {
        (mix(value.rotate_left(13) ^ mask.rotate_right(23)) >> 19) as u32
    }

    pub fn peek(&self) -> Option<u64> {
        let value = (self.encoded ^ self.mask_hi).rotate_right(29);
        (Self::tag(self.mask_hi, value) == self.guard).then_some(value)
    }

    pub fn get(&self) -> u64 {
        self.peek().unwrap_or(0)
    }

    pub fn put(&mut self, value: u64) {
        self.mask_hi = mix(self.mask_hi.wrapping_add(0x6C8E_9CF5_7093_2BD5));
        self.encoded = value.rotate_left(29) ^ self.mask_hi;
        self.guard = Self::tag(self.mask_hi, value);
    }

    pub fn add(&mut self, amount: u64) {
        let now = self.get();
        self.put(now.saturating_add(amount));
    }

    pub fn take(&mut self, amount: u64) -> bool {
        let now = self.get();
        if now < amount {
            return false;
        }
        self.put(now - amount);
        true
    }
}
