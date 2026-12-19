//! Levels, bet ladder, daily missions and achievements.

use crate::shoe::{knot, Shoe};

pub const BETS: [u64; 10] = [100, 250, 500, 1_000, 2_500, 5_000, 10_000, 25_000, 50_000, 100_000];
pub const LEVEL_CAP: u32 = 100;
pub const START_COINS: u64 = 30_000;

pub fn xp_need(level: u32) -> u64 {
    let n = level.saturating_sub(1) as u64;
    150 + 100 * n + 20 * n * n
}

pub fn xp_for_bet(bet: u64) -> u64 {
    (bet / 20).max(1)
}

pub fn level_reward(level: u32) -> u64 {
    2_500 * level as u64
}

pub fn max_bet_seat(level: u32) -> usize {
    (3 + level as usize / 3).min(BETS.len() - 1)
}

// --- stats ------------------------------------------------------------------

pub mod stat {
    pub const SPINS: usize = 0;
    pub const BET_TOTAL: usize = 1;
    pub const WON_TOTAL: usize = 2;
    pub const BIGGEST: usize = 3;
    pub const BIG_WINS: usize = 4;
    pub const FREE_TRIGGERS: usize = 5;
    pub const HOLD_TRIGGERS: usize = 6;
    pub const PICKS: usize = 7;
    pub const WHEEL: usize = 8;
    pub const SCRATCH: usize = 9;
    pub const GAMBLE_WINS: usize = 10;
    pub const MAX_CASCADE: usize = 11;
    pub const JACKPOTS: usize = 12;
    pub const DAILY: usize = 13;
    pub const HOURLY: usize = 14;
    pub const MISSIONS: usize = 15;
    pub const SPINS_A: usize = 16;
    pub const SPINS_B: usize = 17;
    pub const SPINS_C: usize = 18;
    pub const BEST_MULT: usize = 19;
    pub const COUNT: usize = 20;
    pub const LEVEL: usize = 99;
}

// --- missions ---------------------------------------------------------------

pub mod quest {
    pub const SPIN_ANY: u8 = 0;
    pub const WIN_COINS: u8 = 1;
    pub const BIG_WIN: u8 = 2;
    pub const SPIN_A: u8 = 3;
    pub const SPIN_B: u8 = 4;
    pub const SPIN_C: u8 = 5;
    pub const FEATURE: u8 = 6;
    pub const WHEEL: u8 = 7;
    pub const SCRATCH: u8 = 8;
    pub const BET_COINS: u8 = 9;
    pub const CASCADE: u8 = 10;
    pub const GAMBLE: u8 = 11;
    pub const KINDS: u8 = 12;
}

#[derive(Clone, Copy)]
pub struct Mission {
    pub kind: u8,
    pub target: u64,
    pub progress: u64,
    pub reward: u64,
    pub claimed: bool,
}

impl Mission {
    pub fn blank() -> Self {
        Mission {
            kind: 0,
            target: 1,
            progress: 0,
            reward: 0,
            claimed: false,
        }
    }

    pub fn ready(&self) -> bool {
        !self.claimed && self.progress >= self.target
    }
}

fn mission_open(kind: u8, level: u32) -> bool {
    match kind {
        quest::SPIN_B => level >= super::slots::MACHINES[1].unlock,
        quest::SPIN_C | quest::CASCADE => level >= super::slots::MACHINES[2].unlock,
        _ => true,
    }
}

pub fn roll_missions(day: i64, seed: u64, level: u32) -> [Mission; 3] {
    let mut rng = Shoe::cut(knot(&[day as u64, seed, 0x51]));
    let mut kinds: Vec<u8> = (0..quest::KINDS).filter(|k| mission_open(*k, level)).collect();
    rng.riffle(&mut kinds);
    let top_bet = BETS[max_bet_seat(level).min(4)];
    let scale = 10 + level as u64;
    core::array::from_fn(|seat| {
        let kind = kinds[seat % kinds.len()];
        let (target, reward) = match kind {
            quest::SPIN_ANY => (30 + 10 * rng.under(5) as u64, 300 * scale),
            quest::WIN_COINS => (top_bet * (20 + 10 * rng.under(4) as u64), 500 * scale),
            quest::BIG_WIN => (1 + rng.under(2) as u64, 600 * scale),
            quest::SPIN_A | quest::SPIN_B | quest::SPIN_C => (20 + 5 * rng.under(5) as u64, 400 * scale),
            quest::FEATURE => (1, 700 * scale),
            quest::WHEEL | quest::SCRATCH => (1, 250 * scale),
            quest::BET_COINS => (top_bet * (40 + 20 * rng.under(3) as u64), 450 * scale),
            quest::CASCADE => (3, 600 * scale),
            _ => (1 + rng.under(2) as u64, 400 * scale),
        };
        Mission {
            kind,
            target,
            progress: 0,
            reward,
            claimed: false,
        }
    })
}

// --- achievements -----------------------------------------------------------

pub const ACHIEVEMENTS: [(usize, u64, u64); 25] = [
    (stat::SPINS, 50, 5_000),
    (stat::SPINS, 500, 25_000),
    (stat::SPINS, 2_500, 100_000),
    (stat::SPINS, 10_000, 500_000),
    (stat::WON_TOTAL, 100_000, 10_000),
    (stat::WON_TOTAL, 1_000_000, 50_000),
    (stat::WON_TOTAL, 10_000_000, 250_000),
    (stat::WON_TOTAL, 100_000_000, 1_000_000),
    (stat::BIG_WINS, 1, 5_000),
    (stat::BIG_WINS, 10, 30_000),
    (stat::BIG_WINS, 50, 150_000),
    (stat::FREE_TRIGGERS, 1, 10_000),
    (stat::FREE_TRIGGERS, 10, 75_000),
    (stat::HOLD_TRIGGERS, 1, 10_000),
    (stat::HOLD_TRIGGERS, 10, 75_000),
    (stat::MAX_CASCADE, 4, 20_000),
    (stat::MAX_CASCADE, 6, 60_000),
    (stat::LEVEL, 5, 15_000),
    (stat::LEVEL, 10, 50_000),
    (stat::LEVEL, 25, 250_000),
    (stat::JACKPOTS, 1, 50_000),
    (stat::WHEEL, 10, 20_000),
    (stat::SCRATCH, 10, 20_000),
    (stat::GAMBLE_WINS, 5, 15_000),
    (stat::PICKS, 5, 25_000),
];

pub const ACHIEVEMENT_COUNT: usize = ACHIEVEMENTS.len();
