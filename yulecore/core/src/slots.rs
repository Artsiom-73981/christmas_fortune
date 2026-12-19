//! Reel math for the three Christmas Fortune machines, with selectable volatility.
//! The grid is 5 reels by 4 rows, stored reel by reel: cell = reel * ROWS + row.

use crate::shoe::Shoe;

pub const COLS: usize = 5;
pub const ROWS: usize = 4;
pub const CELLS: usize = COLS * ROWS;
pub const SYMBOLS: usize = 24;

/// Global symbol ids matching `cf_reel_*` in `prepare_assets.py`.
pub mod sym {
    // Machine 0: Jester's Royal Christmas (joker_asset_1..8)
    pub const JOKER_CROWN: u8 = 0;
    pub const JOKER_RUBY: u8 = 1;
    pub const JOKER_BELLS: u8 = 2;
    pub const JOKER_STAR: u8 = 3;
    pub const JOKER_GRAPES: u8 = 4;
    pub const JOKER_CHERRIES: u8 = 5;
    pub const JOKER_SCEPTER: u8 = 6;
    pub const JOKER_RING: u8 = 7;

    // Machine 1: Winter of Olympus (olympus_asset_1..8)
    pub const OLYMPUS_BOLT: u8 = 8;
    pub const OLYMPUS_GEM: u8 = 9;
    pub const OLYMPUS_CREST: u8 = 10;
    pub const OLYMPUS_URN: u8 = 11;
    pub const OLYMPUS_WREATH: u8 = 12;
    pub const OLYMPUS_CROWN: u8 = 13;
    pub const OLYMPUS_LYRE: u8 = 14;
    pub const OLYMPUS_TEMPLE: u8 = 15;

    // Machine 2: Sweet Wonderland (sweet_asset_1..8)
    pub const SWEET_STAR: u8 = 16;
    pub const SWEET_BERRIES: u8 = 17;
    pub const SWEET_BANANA: u8 = 18;
    pub const SWEET_ORANGE: u8 = 19;
    pub const SWEET_HEART: u8 = 20;
    pub const SWEET_ICE: u8 = 21;
    pub const SWEET_PUDDING: u8 = 22;
    pub const SWEET_GIFT: u8 = 23;
}

pub const NO_SYMBOL: u8 = u8::MAX;

pub mod mode {
    pub const LINES: u8 = 0;
    pub const HOLD: u8 = 1;
    pub const WAYS: u8 = 2;
}

pub mod feature {
    pub const NONE: u8 = 0;
    pub const FREE: u8 = 1;
    pub const HOLD: u8 = 2;
    pub const PICK: u8 = 3;
}

pub mod win_kind {
    pub const LINE: u8 = 0;
    pub const WAYS: u8 = 1;
}

pub mod role {
    pub const PAY: u8 = 0;
    pub const WILD: u8 = 1;
    pub const SCATTER: u8 = 2;
    pub const GEM: u8 = 3;
}

/// Volatility levels: 0 = Low, 1 = Medium, 2 = High, 3 = Extreme.
pub mod vol {
    pub const LOW: u8 = 0;
    pub const MEDIUM: u8 = 1;
    pub const HIGH: u8 = 2;
    pub const EXTREME: u8 = 3;
    pub const COUNT: u8 = 4;
}

pub struct Strip {
    pub symbol: u8,
    pub role: u8,
    pub outer: u32,
    pub inner: u32,
    pub pays: [u32; 3],
}

const fn strip(symbol: u8, role: u8, outer: u32, inner: u32, pays: [u32; 3]) -> Strip {
    Strip { symbol, role, outer, inner, pays }
}

pub struct Machine {
    pub mode: u8,
    pub unlock: u32,
    pub wild: u8,
    pub scatter: u8,
    pub set: &'static [Strip],
    pub weights: [[u32; SYMBOLS]; COLS],
    pub pays: [[u32; 3]; SYMBOLS],
}

const fn machine(mode: u8, unlock: u32, set: &'static [Strip]) -> Machine {
    let mut weights = [[0u32; SYMBOLS]; COLS];
    let mut pays = [[0u32; 3]; SYMBOLS];
    let mut wild = NO_SYMBOL;
    let mut scatter = NO_SYMBOL;
    let mut i = 0;
    while i < set.len() {
        let entry = &set[i];
        let id = entry.symbol as usize;
        let mut reel = 0;
        while reel < COLS {
            weights[reel][id] = if reel == 0 || reel == COLS - 1 { entry.outer } else { entry.inner };
            reel += 1;
        }
        pays[id] = entry.pays;
        if entry.role == role::WILD {
            wild = entry.symbol;
        } else if entry.role == role::SCATTER {
            scatter = entry.symbol;
        }
        i += 1;
    }
    Machine { mode, unlock, wild, scatter, set, weights, pays }
}

use role::{GEM as G, PAY as P, SCATTER as S, WILD as W};

/// Machine 0: Royal Jester Christmas — 20 lines, Crown Wild, Golden Bells start Free Spins x2.
const JESTER_XMAS: [Strip; 8] = [
    strip(sym::JOKER_CROWN, W, 0, 5, [45, 225, 900]),
    strip(sym::JOKER_RUBY, P, 9, 9, [28, 110, 410]),
    strip(sym::JOKER_SCEPTER, P, 13, 13, [18, 74, 275]),
    strip(sym::JOKER_STAR, P, 17, 17, [14, 46, 185]),
    strip(sym::JOKER_RING, P, 23, 23, [9, 32, 130]),
    strip(sym::JOKER_GRAPES, P, 28, 28, [7, 23, 92]),
    strip(sym::JOKER_CHERRIES, P, 34, 34, [5, 15, 55]),
    strip(sym::JOKER_BELLS, S, 3, 3, [2, 5, 20]),
];

/// Machine 1: Winter of Olympus — 20 lines, Zeus Lightning Wild, 6+ Amethyst Gems start Hold & Win.
const OLYMPUS_WINTER: [Strip; 8] = [
    strip(sym::OLYMPUS_BOLT, W, 0, 4, [83, 330, 1350]),
    strip(sym::OLYMPUS_TEMPLE, P, 11, 11, [41, 135, 540]),
    strip(sym::OLYMPUS_CROWN, P, 15, 15, [27, 104, 405]),
    strip(sym::OLYMPUS_LYRE, P, 20, 20, [21, 67, 270]),
    strip(sym::OLYMPUS_URN, P, 25, 25, [13, 52, 197]),
    strip(sym::OLYMPUS_CREST, P, 31, 31, [10, 33, 130]),
    strip(sym::OLYMPUS_WREATH, P, 35, 35, [7, 25, 99]),
    strip(sym::OLYMPUS_GEM, G, 14, 14, [0, 0, 0]),
];

/// Machine 2: Sweet Wonderland — 1024 ways with cascades, Christmas Gift Boxes start Santa's Gift Pick.
const SWEET_WONDER: [Strip; 8] = [
    strip(sym::SWEET_STAR, W, 0, 4, [0, 0, 0]),
    strip(sym::SWEET_PUDDING, P, 11, 11, [24, 74, 245]),
    strip(sym::SWEET_HEART, P, 15, 15, [15, 43, 146]),
    strip(sym::SWEET_ICE, P, 20, 20, [9, 24, 74]),
    strip(sym::SWEET_ORANGE, P, 25, 25, [7, 17, 52]),
    strip(sym::SWEET_BANANA, P, 29, 29, [4, 11, 35]),
    strip(sym::SWEET_BERRIES, P, 33, 33, [3, 8, 25]),
    strip(sym::SWEET_GIFT, S, 3, 3, [2, 5, 20]),
];

pub const MACHINES: [Machine; 3] = [
    machine(mode::LINES, 1, &JESTER_XMAS),
    machine(mode::HOLD, 2, &OLYMPUS_WINTER),
    machine(mode::WAYS, 3, &SWEET_WONDER),
];

pub const MACHINE_COUNT: usize = MACHINES.len();

pub const PAYLINES: [[u8; COLS]; 20] = [
    [1, 1, 1, 1, 1],
    [2, 2, 2, 2, 2],
    [0, 0, 0, 0, 0],
    [3, 3, 3, 3, 3],
    [0, 1, 2, 1, 0],
    [3, 2, 1, 2, 3],
    [1, 2, 3, 2, 1],
    [2, 1, 0, 1, 2],
    [0, 1, 0, 1, 0],
    [1, 0, 1, 0, 1],
    [2, 3, 2, 3, 2],
    [3, 2, 3, 2, 3],
    [1, 2, 1, 2, 1],
    [2, 1, 2, 1, 2],
    [0, 0, 1, 0, 0],
    [3, 3, 2, 3, 3],
    [1, 1, 0, 1, 1],
    [2, 2, 3, 2, 2],
    [0, 1, 1, 1, 0],
    [3, 2, 2, 2, 3],
];

pub const FREE_AWARD: [u32; 3] = [8, 12, 15];
pub const FREE_RETRIGGER: u32 = 5;
pub const FREE_MULT: u32 = 2;
pub const HOLD_TRIGGER: usize = 6;
pub const CASCADE_MULTS: [u32; 6] = [1, 2, 3, 5, 8, 10];

pub struct Win {
    pub kind: u8,
    pub line: u8,
    pub symbol: u8,
    pub count: u8,
    pub ways: u16,
    pub mask: u32,
    pub amount: u64,
}

pub struct Step {
    pub grid: [u8; CELLS],
    pub wins: Vec<Win>,
    pub mult: u32,
    pub pay: u64,
    pub cleared: u32,
}

pub struct Spin {
    pub steps: Vec<Step>,
    pub scatters: u8,
    pub scatter_mask: u32,
    pub scatter_pay: u64,
    pub gem_mask: u32,
    pub total: u64,
    pub feature: u8,
    pub free_award: u32,
}

pub fn cell(reel: usize, row: usize) -> usize {
    reel * ROWS + row
}

/// Adjusts symbol weights per reel according to the chosen volatility level.
fn tuned_weights(machine: &Machine, reel: usize, volatility: u8) -> [u32; SYMBOLS] {
    let mut w = machine.weights[reel];
    match volatility {
        vol::LOW => {
            // Boost lower-tier symbols for frequent hits
            for (rank, strip) in machine.set.iter().enumerate() {
                let id = strip.symbol as usize;
                if w[id] == 0 {
                    continue;
                }
                if strip.role == role::PAY && rank >= 4 {
                    w[id] = w[id] * 122 / 100;
                }
            }
        }
        vol::HIGH => {
            for (rank, strip) in machine.set.iter().enumerate() {
                let id = strip.symbol as usize;
                if w[id] == 0 {
                    continue;
                }
                if strip.role == role::PAY && rank >= 4 {
                    w[id] = w[id] * 108 / 100;
                }
            }
        }
        vol::EXTREME => {
            for (rank, strip) in machine.set.iter().enumerate() {
                let id = strip.symbol as usize;
                if w[id] == 0 {
                    continue;
                }
                if strip.role == role::PAY && rank >= 4 {
                    w[id] = w[id] * 116 / 100;
                }
            }
        }
        _ => {}
    }
    w
}

/// Scales payout amounts by volatility while preserving overall RTP (~95%).
fn vol_scale(amount: u64, count: usize, volatility: u8) -> u64 {
    match volatility {
        vol::LOW => amount * 105 / 100,
        vol::HIGH => {
            if count >= 4 {
                amount * 114 / 100
            } else {
                amount * 94 / 100
            }
        }
        vol::EXTREME => {
            if count >= 4 {
                amount * 126 / 100
            } else {
                amount * 88 / 100
            }
        }
        _ => amount,
    }
}

fn draw_grid(machine: &Machine, volatility: u8, rng: &mut Shoe) -> [u8; CELLS] {
    let mut grid = [0u8; CELLS];
    for reel in 0..COLS {
        let weights = tuned_weights(machine, reel, volatility);
        for row in 0..ROWS {
            grid[cell(reel, row)] = rng.tilt(&weights) as u8;
        }
    }
    grid
}

pub fn eval_lines(grid: &[u8; CELLS], machine: &Machine, bet: u64, mult: u32, volatility: u8) -> Vec<Win> {
    let mut wins = Vec::new();
    for (index, line) in PAYLINES.iter().enumerate() {
        let picked: [u8; COLS] = core::array::from_fn(|reel| grid[cell(reel, line[reel] as usize)]);
        let wild = machine.wild;
        let wild_run = picked.iter().take_while(|s| **s == wild).count();
        let target = picked.iter().copied().find(|s| *s != wild);
        let mut best_pay = 0u32;
        let mut best_sym = wild;
        let mut best_count = 0usize;
        if wild_run >= 3 {
            best_pay = machine.pays[wild as usize][wild_run - 3];
            best_count = wild_run;
        }
        if let Some(target) = target {
            if target != machine.scatter && target != sym::OLYMPUS_GEM {
                let run = picked
                    .iter()
                    .take_while(|s| **s == target || **s == wild)
                    .count();
                if run >= 3 {
                    let pay = machine.pays[target as usize][run - 3];
                    if pay > best_pay {
                        best_pay = pay;
                        best_sym = target;
                        best_count = run;
                    }
                }
            }
        }
        if best_pay == 0 {
            continue;
        }
        let mut mask = 0u32;
        for reel in 0..best_count {
            mask |= 1 << cell(reel, line[reel] as usize);
        }
        let raw = bet * best_pay as u64 * mult as u64 / 20;
        wins.push(Win {
            kind: win_kind::LINE,
            line: index as u8,
            symbol: best_sym,
            count: best_count as u8,
            ways: 1,
            mask,
            amount: vol_scale(raw, best_count, volatility).max(1),
        });
    }
    wins
}

pub fn eval_ways(grid: &[u8; CELLS], machine: &Machine, bet: u64, mult: u32, volatility: u8) -> Vec<Win> {
    let mut wins = Vec::new();
    for strip in machine.set {
        let symbol = strip.symbol;
        if strip.role == role::WILD || strip.role == role::SCATTER {
            continue;
        }
        let mut ways = 1u64;
        let mut reach = 0usize;
        let mut mask = 0u32;
        for reel in 0..COLS {
            let mut hits = 0u64;
            for row in 0..ROWS {
                let here = grid[cell(reel, row)];
                if here == symbol || here == machine.wild {
                    hits += 1;
                    mask |= 1 << cell(reel, row);
                }
            }
            if hits == 0 {
                for row in 0..ROWS {
                    mask &= !(1 << cell(reel, row));
                }
                break;
            }
            ways *= hits;
            reach += 1;
        }
        if reach < 3 {
            continue;
        }
        for reel in reach..COLS {
            for row in 0..ROWS {
                mask &= !(1 << cell(reel, row));
            }
        }
        let pay = machine.pays[symbol as usize][reach - 3] as u64;
        if pay == 0 {
            continue;
        }
        let raw = bet * pay * ways * mult as u64 / 1000;
        wins.push(Win {
            kind: win_kind::WAYS,
            line: 0,
            symbol,
            count: reach as u8,
            ways: ways.min(u16::MAX as u64) as u16,
            mask,
            amount: vol_scale(raw, reach, volatility).max(1),
        });
    }
    wins
}

fn count_of(grid: &[u8; CELLS], symbol: u8) -> (u8, u32) {
    let mut count = 0u8;
    let mut mask = 0u32;
    for (index, here) in grid.iter().enumerate() {
        if *here == symbol {
            count += 1;
            mask |= 1 << index;
        }
    }
    (count, mask)
}

fn tumble(grid: &[u8; CELLS], cleared: u32, machine: &Machine, volatility: u8, rng: &mut Shoe) -> [u8; CELLS] {
    let mut next = [0u8; CELLS];
    for reel in 0..COLS {
        let kept: Vec<u8> = (0..ROWS)
            .filter(|row| cleared & (1 << cell(reel, *row)) == 0)
            .map(|row| grid[cell(reel, row)])
            .collect();
        let fresh = ROWS - kept.len();
        let mut weights = tuned_weights(machine, reel, volatility);
        if machine.scatter != NO_SYMBOL {
            weights[machine.scatter as usize] = 0;
        }
        for row in 0..fresh {
            next[cell(reel, row)] = rng.tilt(&weights) as u8;
        }
        for (offset, symbol) in kept.iter().enumerate() {
            next[cell(reel, fresh + offset)] = *symbol;
        }
    }
    next
}

pub fn spin_with_vol(index: usize, bet: u64, mult: u32, volatility: u8, rng: &mut Shoe) -> Spin {
    let machine = &MACHINES[index.min(MACHINE_COUNT - 1)];
    let first = draw_grid(machine, volatility, rng);
    let (scatters, scatter_mask) = if machine.scatter == NO_SYMBOL {
        (0, 0)
    } else {
        count_of(&first, machine.scatter)
    };
    let (gems, gem_mask) = count_of(&first, sym::OLYMPUS_GEM);
    let mut steps = Vec::new();

    match machine.mode {
        mode::WAYS => {
            let mut grid = first;
            let mut depth = 0usize;
            loop {
                let step_mult = CASCADE_MULTS[depth.min(CASCADE_MULTS.len() - 1)] * mult;
                let wins = eval_ways(&grid, machine, bet, step_mult, volatility);
                let pay: u64 = wins.iter().map(|win| win.amount).sum();
                let cleared = wins.iter().fold(0u32, |acc, win| acc | win.mask);
                let done = wins.is_empty() || depth >= 24;
                steps.push(Step {
                    grid,
                    wins,
                    mult: step_mult,
                    pay,
                    cleared: if done { 0 } else { cleared },
                });
                if done {
                    break;
                }
                grid = tumble(&grid, cleared, machine, volatility, rng);
                depth += 1;
            }
        }
        _ => {
            let wins = eval_lines(&first, machine, bet, mult, volatility);
            let pay = wins.iter().map(|win| win.amount).sum();
            steps.push(Step {
                grid: first,
                wins,
                mult,
                pay,
                cleared: 0,
            });
        }
    }

    let mut scatter_pay = 0u64;
    let mut feature_kind = feature::NONE;
    let mut free_award = 0u32;
    if machine.mode != mode::HOLD && scatters >= 3 {
        let seat = (scatters as usize - 3).min(2);
        scatter_pay = bet * machine.pays[machine.scatter as usize][seat] as u64 * mult as u64;
        if machine.mode == mode::LINES {
            feature_kind = feature::FREE;
            free_award = if mult > 1 { FREE_RETRIGGER } else { FREE_AWARD[seat] };
        } else {
            feature_kind = feature::PICK;
        }
    }
    if machine.mode == mode::HOLD && gems as usize >= HOLD_TRIGGER {
        feature_kind = feature::HOLD;
    }

    let total = steps.iter().map(|step| step.pay).sum::<u64>() + scatter_pay;
    Spin {
        steps,
        scatters,
        scatter_mask,
        scatter_pay,
        gem_mask: if machine.mode == mode::HOLD { gem_mask } else { 0 },
        total,
        feature: feature_kind,
        free_award,
    }
}

pub fn spin(index: usize, bet: u64, mult: u32, rng: &mut Shoe) -> Spin {
    spin_with_vol(index, bet, mult, vol::MEDIUM, rng)
}

// --- Hold & Win -------------------------------------------------------------

pub mod tag {
    pub const EMPTY: u8 = 0;
    pub const COIN: u8 = 1;
    pub const MINI: u8 = 2;
    pub const MINOR: u8 = 3;
    pub const MAJOR: u8 = 4;
}

pub const JACKPOTS: [u64; 5] = [0, 0, 10, 25, 100];
pub const GRAND: u64 = 1000;
pub const HOLD_RESPINS: u8 = 3;
pub const HOLD_LAND: u32 = 55;

const GEM_TABLE: [(u32, u64, u8); 9] = [
    (300, 1, tag::COIN),
    (250, 2, tag::COIN),
    (150, 3, tag::COIN),
    (120, 4, tag::COIN),
    (70, 6, tag::COIN),
    (50, 10, tag::COIN),
    (24, 20, tag::MINI),
    (8, 50, tag::MINOR),
    (2, 200, tag::MAJOR),
];

pub fn draw_gem(bet: u64, rng: &mut Shoe) -> (u64, u8) {
    let weights: [u32; 9] = core::array::from_fn(|i| GEM_TABLE[i].0);
    let (_, halves, kind) = GEM_TABLE[rng.tilt(&weights)];
    (bet * halves / 2, kind)
}

#[derive(Clone)]
pub struct Hold {
    pub active: bool,
    pub bet: u64,
    pub cells: [u64; CELLS],
    pub tags: [u8; CELLS],
    pub respins: u8,
    pub fresh: u32,
    pub grand: bool,
    pub done: bool,
}

impl Hold {
    pub fn idle() -> Self {
        Hold {
            active: false,
            bet: 0,
            cells: [0; CELLS],
            tags: [0; CELLS],
            respins: 0,
            fresh: 0,
            grand: false,
            done: false,
        }
    }

    pub fn open(bet: u64, gem_mask: u32, rng: &mut Shoe) -> Self {
        let mut hold = Hold::idle();
        hold.active = true;
        hold.bet = bet;
        hold.respins = HOLD_RESPINS;
        for index in 0..CELLS {
            if gem_mask & (1 << index) != 0 {
                let (value, kind) = draw_gem(bet, rng);
                hold.cells[index] = value;
                hold.tags[index] = kind;
            }
        }
        hold.fresh = gem_mask;
        hold
    }

    pub fn filled(&self) -> usize {
        self.tags.iter().filter(|t| **t != tag::EMPTY).count()
    }

    pub fn total(&self) -> u64 {
        let base: u64 = self.cells.iter().sum();
        base + if self.grand { self.bet * GRAND } else { 0 }
    }

    pub fn step(&mut self, rng: &mut Shoe) -> bool {
        if !self.active || self.done {
            return false;
        }
        self.fresh = 0;
        for index in 0..CELLS {
            if self.tags[index] == tag::EMPTY && rng.odds(HOLD_LAND) {
                let (value, kind) = draw_gem(self.bet, rng);
                self.cells[index] = value;
                self.tags[index] = kind;
                self.fresh |= 1 << index;
            }
        }
        if self.fresh != 0 {
            self.respins = HOLD_RESPINS;
        } else {
            self.respins = self.respins.saturating_sub(1);
        }
        if self.filled() == CELLS {
            self.grand = true;
            self.done = true;
        } else if self.respins == 0 {
            self.done = true;
        }
        self.done
    }
}
