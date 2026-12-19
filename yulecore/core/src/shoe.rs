//! SFC64-inspired pseudo-random generator and SplitMix64 whitening functions
//! for the YuleCore festive engine.

const WEYL: u64 = 0x9E37_79B9_7F4A_7C15;

/// SplitMix64 finaliser used for seed expansion and key schedule diffusion.
pub fn mix(mut z: u64) -> u64 {
    z ^= z >> 30;
    z = z.wrapping_mul(0xBF58_476D_1CE4_E5B9);
    z ^= z >> 27;
    z = z.wrapping_mul(0x94D0_49BB_1331_11EB);
    z ^ (z >> 31)
}

#[derive(Clone, Copy)]
pub struct Shoe {
    a: u64,
    b: u64,
    c: u64,
    counter: u64,
}

impl Shoe {
    pub fn cut(seed: u64) -> Self {
        let s0 = mix(seed.wrapping_add(WEYL));
        let s1 = mix(s0.wrapping_add(WEYL));
        let s2 = mix(s1.wrapping_add(WEYL));
        let mut rng = Shoe {
            a: s0,
            b: s1 ^ 0x4F1B_BCDA_2042_E1BD,
            c: s2 | 1,
            counter: 1,
        };
        for _ in 0..16 {
            rng.deal();
        }
        rng
    }

    pub fn deal(&mut self) -> u64 {
        let out = self.a.wrapping_add(self.b).wrapping_add(self.counter);
        self.counter = self.counter.wrapping_add(1);
        self.a = self.b ^ (self.b >> 11);
        self.b = self.c.wrapping_add(self.c << 3);
        self.c = self.c.rotate_left(24).wrapping_add(out);
        out
    }

    /// Uniform value in `0..span`.
    pub fn under(&mut self, span: u32) -> u32 {
        if span <= 1 {
            return 0;
        }
        let floor = (span.wrapping_neg() % span) as u64;
        let span = span as u64;
        loop {
            let wide = (self.deal() >> 32) * span;
            if (wide & 0xFFFF_FFFF) >= floor {
                return (wide >> 32) as u32;
            }
        }
    }

    /// True `permille` times out of a thousand.
    pub fn odds(&mut self, permille: u32) -> bool {
        self.under(1000) < permille
    }

    /// Index chosen with probability proportional to its weight.
    pub fn tilt(&mut self, weights: &[u32]) -> usize {
        let total: u32 = weights.iter().sum();
        if total == 0 {
            return 0;
        }
        let mut ticket = self.under(total);
        let mut seat = 0;
        while seat + 1 < weights.len() && ticket >= weights[seat] {
            ticket -= weights[seat];
            seat += 1;
        }
        seat
    }

    /// Forward Fisher–Yates shuffle.
    pub fn riffle<T>(&mut self, deck: &mut [T]) {
        let n = deck.len();
        for i in 0..n.saturating_sub(1) {
            let j = i + self.under((n - i) as u32) as usize;
            deck.swap(i, j);
        }
    }
}

/// 64-bit keyed ARX digest of a byte slice (little-endian lanes).
pub fn stamp(bytes: &[u8], key: u64) -> u64 {
    let mut h = key.rotate_left(17) ^ 0x736F_6D65_7073_6575 ^ (bytes.len() as u64).wrapping_mul(WEYL);
    for chunk in bytes.chunks(8) {
        let mut lane = 0u64;
        for (i, b) in chunk.iter().enumerate() {
            lane |= (*b as u64) << (i * 8);
        }
        h = (h.wrapping_add(lane)).wrapping_mul(0xD6E8_FEB8_6659_FD93);
        h = h.rotate_left(31) ^ (h >> 23);
    }
    mix(h)
}

/// Folds several values into a single deterministic seed.
pub fn knot(parts: &[u64]) -> u64 {
    parts
        .iter()
        .enumerate()
        .fold(0xC3A5_C85C_97CB_3127u64, |acc, (i, part)| {
            mix(acc.rotate_left(19) ^ part.wrapping_add((i as u64 + 1).wrapping_mul(WEYL)))
        })
}
