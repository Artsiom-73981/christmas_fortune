//! The dealing shoe: a xoshiro256** generator plus hashing helpers.
//! Self-contained so the reel maths never depends on an outside crate.

const GOLDEN: u64 = 0xD1B5_4A32_D192_ED03;

/// Moremur-style finaliser; used to expand seeds and to whiten hashes.
pub fn mix(mut z: u64) -> u64 {
    z ^= z >> 27;
    z = z.wrapping_mul(0x3C79_AC49_2BA7_B653);
    z ^= z >> 33;
    z = z.wrapping_mul(0x1C69_B3F7_4AC4_AE35);
    z ^ (z >> 27)
}

#[derive(Clone, Copy)]
pub struct Shoe {
    s: [u64; 4],
}

impl Shoe {
    pub fn cut(seed: u64) -> Self {
        let mut walk = seed;
        let mut s = [0u64; 4];
        for word in s.iter_mut() {
            walk = walk.wrapping_add(GOLDEN);
            *word = mix(walk);
        }
        if s.iter().all(|w| *w == 0) {
            s[0] = GOLDEN;
        }
        let mut shoe = Shoe { s };
        for _ in 0..12 {
            shoe.deal();
        }
        shoe
    }

    pub fn deal(&mut self) -> u64 {
        let out = self.s[1].wrapping_mul(5).rotate_left(7).wrapping_mul(9);
        let t = self.s[1] << 17;
        self.s[2] ^= self.s[0];
        self.s[3] ^= self.s[1];
        self.s[1] ^= self.s[2];
        self.s[0] ^= self.s[3];
        self.s[2] ^= t;
        self.s[3] = self.s[3].rotate_left(45);
        out
    }

    /// Uniform value in `0..span` (Lemire's widening multiply); 0 for span <= 1.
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

    /// Forward Fisher–Yates.
    pub fn riffle<T>(&mut self, deck: &mut [T]) {
        let n = deck.len();
        for i in 0..n.saturating_sub(1) {
            let j = i + self.under((n - i) as u32) as usize;
            deck.swap(i, j);
        }
    }
}

/// 64-bit keyed digest of a byte run.
pub fn stamp(bytes: &[u8], key: u64) -> u64 {
    let mut h = key ^ 0x2D35_8DCC_AA6C_78A5 ^ (bytes.len() as u64).wrapping_mul(GOLDEN);
    for chunk in bytes.chunks(8) {
        let mut lane = 0u64;
        for (i, b) in chunk.iter().enumerate() {
            lane |= (*b as u64) << (i * 8);
        }
        h = (h ^ lane).wrapping_mul(0x9FB2_1C65_1E98_DF25);
        h = h.rotate_left(29) ^ (h >> 17);
    }
    mix(h)
}

/// Folds several numbers into one seed.
pub fn knot(parts: &[u64]) -> u64 {
    parts
        .iter()
        .enumerate()
        .fold(0x6A5D_39EA_E116_586Du64, |acc, (i, part)| {
            mix(acc.rotate_left(11) ^ part ^ (i as u64 + 1).wrapping_mul(GOLDEN))
        })
}
