//! Side games, timed gifts, tournaments, timed challenges and the 10-stage
//! Holiday Road progression.

use crate::shoe::Shoe;

pub const HOUR: i64 = 3_600;
pub const DAY: i64 = 86_400;

pub const HOURLY_GAP: i64 = HOUR;
pub const WHEEL_GAP: i64 = 4 * HOUR;
pub const SCRATCH_GAP: i64 = 2 * HOUR;
pub const VAULT_GAP: i64 = 8 * HOUR;

pub fn hourly_prize(level: u32) -> u64 {
    1_200 + 300 * level as u64
}

// --- wheel ------------------------------------------------------------------

pub const WHEEL_SLICES: usize = 12;
pub const WHEEL_MULTS: [u64; WHEEL_SLICES] = [2, 5, 3, 10, 2, 4, 25, 3, 6, 2, 8, 50];
const WHEEL_WEIGHTS: [u32; WHEEL_SLICES] = [160, 80, 130, 40, 160, 100, 12, 130, 70, 160, 50, 4];

pub fn wheel_unit(level: u32) -> u64 {
    500 + 100 * level as u64
}

pub fn wheel_roll(rng: &mut Shoe) -> usize {
    rng.tilt(&WHEEL_WEIGHTS)
}

// --- scratch ----------------------------------------------------------------

pub const SCRATCH_MULTS: [u64; 9] = [25, 4, 6, 5, 12, 8, 3, 15, 10];
const SCRATCH_ODDS: [u32; 9] = [3, 22, 15, 18, 7, 10, 25, 5, 8];

pub fn scratch_unit(level: u32) -> u64 {
    300 + 100 * level as u64
}

pub struct Scratch {
    pub cells: [u8; 9],
    pub symbol: u8,
    pub won: bool,
    pub prize: u64,
}

pub fn scratch_card(level: u32, rng: &mut Shoe) -> Scratch {
    let unit = scratch_unit(level);
    let won = rng.odds(540);
    let mut cells = [0u8; 9];
    let mut counts = [0u8; 9];
    let mut symbol = 0u8;
    let mut taken = 0usize;
    if won {
        symbol = rng.tilt(&SCRATCH_ODDS) as u8;
        for slot in cells.iter_mut().take(3) {
            *slot = symbol;
        }
        counts[symbol as usize] = 3;
        taken = 3;
    }
    while taken < 9 {
        let pick = rng.under(9) as u8;
        if pick == symbol && won {
            continue;
        }
        if counts[pick as usize] >= 2 {
            continue;
        }
        counts[pick as usize] += 1;
        cells[taken] = pick;
        taken += 1;
    }
    rng.riffle(&mut cells);
    let prize = if won {
        unit * SCRATCH_MULTS[symbol as usize]
    } else {
        unit / 2
    };
    Scratch {
        cells,
        symbol,
        won,
        prize,
    }
}

// --- gift pick --------------------------------------------------------------

pub const PICK_TILES: usize = 9;
pub mod pick_source {
    pub const SLOT: u8 = 0;
    pub const VAULT: u8 = 1;
}

const SLOT_PRIZES: [u64; 11] = [1, 2, 2, 3, 3, 5, 5, 8, 10, 15, 25];
const VAULT_PRIZES: [u64; 9] = [1, 1, 2, 2, 3, 4, 5, 8, 12];

pub fn vault_unit(level: u32) -> u64 {
    450 + 150 * level as u64
}

#[derive(Clone)]
pub struct Pick {
    pub active: bool,
    pub source: u8,
    pub unit: u64,
    pub board: [u64; PICK_TILES],
    pub revealed: u16,
    pub picks_left: u8,
    pub total: u64,
    pub done: bool,
}

impl Pick {
    pub fn idle() -> Self {
        Pick {
            active: false,
            source: 0,
            unit: 0,
            board: [0; PICK_TILES],
            revealed: 0,
            picks_left: 0,
            total: 0,
            done: false,
        }
    }

    pub fn open(source: u8, unit: u64, rng: &mut Shoe) -> Self {
        let mut pick = Pick::idle();
        pick.active = true;
        pick.source = source;
        pick.unit = unit;
        if source == pick_source::SLOT {
            let mut pool = SLOT_PRIZES;
            rng.riffle(&mut pool);
            for seat in 0..7 {
                pick.board[seat] = pool[seat] * unit;
            }
            pick.board[7] = 0;
            pick.board[8] = 0;
            pick.picks_left = PICK_TILES as u8;
        } else {
            for (seat, prize) in VAULT_PRIZES.iter().enumerate() {
                pick.board[seat] = prize * unit;
            }
            pick.picks_left = 3;
        }
        rng.riffle(&mut pick.board);
        pick
    }

    pub fn choose(&mut self, tile: usize) -> Option<u64> {
        if !self.active || self.done || tile >= PICK_TILES || self.revealed & (1 << tile) != 0 {
            return None;
        }
        self.revealed |= 1 << tile;
        let prize = self.board[tile];
        self.total += prize;
        self.picks_left = self.picks_left.saturating_sub(1);
        if prize == 0 || self.picks_left == 0 || self.revealed.count_ones() as usize == PICK_TILES {
            self.done = true;
        }
        Some(prize)
    }
}

// --- daily streak -----------------------------------------------------------

pub const DAILY_BASE: [u64; 7] = [2_000, 3_000, 5_000, 7_500, 10_000, 15_000, 30_000];

pub fn daily_prize(seat: usize, level: u32) -> u64 {
    DAILY_BASE[seat % 7] * (10 + level as u64) / 10
}

// --- gamble -----------------------------------------------------------------

pub const GAMBLE_ROUNDS: u8 = 5;
pub const GAMBLE_CAP: u64 = 50_000_000;

// --- refill -----------------------------------------------------------------

pub const REFILL: u64 = 12_500;

// --- tournament (Holiday Cup) -----------------------------------------------

pub const TOURNEY_SPAN: i64 = 15 * 60; // 15-minute tournament heats
pub const TOURNEY_RIVALS: usize = 5;
pub const TOURNEY_PRIZES: [u64; 6] = [50_000, 30_000, 18_000, 10_000, 6_000, 3_000];

/// Base rival score targets over a full 15-minute heat.
pub const RIVAL_TARGETS: [u64; TOURNEY_RIVALS] = [1_450, 1_100, 820, 540, 290];

pub fn tourney_rival_score(rival: usize, seed: u64, elapsed: i64) -> u64 {
    let base = RIVAL_TARGETS[rival.min(TOURNEY_RIVALS - 1)];
    let jitter = ((seed.wrapping_add(rival as u64 * 97)) % 140) as u64;
    let full = base + jitter;
    let clamped = elapsed.clamp(30, TOURNEY_SPAN) as u64;
    (full * clamped / TOURNEY_SPAN as u64).max(20)
}

pub fn tourney_prize(rank: usize, level: u32) -> u64 {
    let base = TOURNEY_PRIZES[rank.min(TOURNEY_PRIZES.len() - 1)];
    base * (10 + level as u64) / 10
}

// --- timed challenges (Blitz Challenges) ------------------------------------

pub const CHALLENGE_KINDS: usize = 4;

#[derive(Clone, Copy)]
pub struct ChallengeSpec {
    pub kind: u8,
    pub duration_secs: u32,
    pub target: u64,
    pub base_reward: u64,
}

/// 4 selectable timed challenges:
/// 0: Spin Sprint — 20 spins in 120s
/// 1: Big Win Blitz — 2 Big Wins in 180s
/// 2: Cascade Rush — 4 Cascades in 180s
/// 3: High Multiplier — Reach 15x bet in a single spin within 180s
pub const CHALLENGES: [ChallengeSpec; CHALLENGE_KINDS] = [
    ChallengeSpec { kind: 0, duration_secs: 120, target: 20, base_reward: 15_000 },
    ChallengeSpec { kind: 1, duration_secs: 180, target: 2, base_reward: 25_000 },
    ChallengeSpec { kind: 2, duration_secs: 180, target: 4, base_reward: 22_000 },
    ChallengeSpec { kind: 3, duration_secs: 180, target: 15, base_reward: 30_000 },
];

pub fn challenge_reward(kind: usize, level: u32) -> u64 {
    let spec = CHALLENGES[kind.min(CHALLENGE_KINDS - 1)];
    spec.base_reward * (10 + level as u64) / 10
}

// --- 10-Stage Holiday Road (using lvls_buttons 1..10) -----------------------

pub const ROAD_STAGES: usize = 10;
/// Spins required to clear each of the 10 festive stages, and its coin reward.
pub const ROAD_REQUIREMENTS: [(u64, u64); ROAD_STAGES] = [
    (10, 5_000),
    (25, 8_000),
    (50, 12_000),
    (90, 18_000),
    (140, 25_000),
    (200, 35_000),
    (280, 50_000),
    (380, 75_000),
    (500, 110_000),
    (650, 200_000),
];
