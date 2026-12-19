//! yulecore: festive game engine for Christmas Fortune.
//!
//! Includes 3 themed 5x4 slot halls, 4 volatility profiles, the Frost Charge
//! Meter & Multiplier Blizzard mechanic, North Pole Expedition 10-Stage Road,
//! Holiday Cup Tournament, Timed Blitz Challenges, and Santa's Workshop mini-games.

pub mod extras;
pub mod ghost;
pub mod phrasebook;
pub mod phrasebook_data;
pub mod player;
pub mod progress;
pub mod seal;
pub mod shoe;
pub mod slots;
pub mod wire;

use extras::*;
use phrasebook::Phrasebook;
use player::{prefs, Player};
use progress::{quest, stat, ACHIEVEMENTS, BETS};
use shoe::{knot, Shoe};
use slots::{feature, vol, Hold, MACHINES, MACHINE_COUNT};
use wire::{Slate, Spool};

const WIN_LADDER: [u64; 5] = [10, 25, 50, 100, 250];

pub mod op {
    pub const HELLO: u32 = 0x3A11;
    pub const HUB: u32 = 0x3A12;
    pub const SET_BET: u32 = 0x3B01;
    pub const SET_VOLATILITY: u32 = 0x3B02;
    pub const SPIN: u32 = 0x3C10;
    pub const GAMBLE: u32 = 0x3C20;
    pub const GAMBLE_END: u32 = 0x3C21;
    pub const HOLD_VIEW: u32 = 0x3D10;
    pub const HOLD_STEP: u32 = 0x3D11;
    pub const PICK_VIEW: u32 = 0x3E10;
    pub const PICK_CHOOSE: u32 = 0x3E11;
    pub const VAULT_OPEN: u32 = 0x3E12;
    pub const WHEEL_VIEW: u32 = 0x3F10;
    pub const WHEEL_SPIN: u32 = 0x3F11;
    pub const SCRATCH_VIEW: u32 = 0x4010;
    pub const SCRATCH_PLAY: u32 = 0x4011;
    pub const DAILY_VIEW: u32 = 0x4110;
    pub const DAILY_CLAIM: u32 = 0x4111;
    pub const HOURLY_CLAIM: u32 = 0x4112;
    pub const MISSIONS: u32 = 0x4210;
    pub const MISSION_CLAIM: u32 = 0x4211;
    pub const ACHIEVEMENTS: u32 = 0x4310;
    pub const ACH_CLAIM: u32 = 0x4311;
    pub const STATS: u32 = 0x4312;
    pub const SWITCH: u32 = 0x4410;
    pub const WIPE: u32 = 0x4411;
    pub const SAVE: u32 = 0x4412;
    pub const TEXT: u32 = 0x4510;
    pub const TEXT_COUNT: u32 = 0x4511;
    pub const REFILL: u32 = 0x4610;
    pub const PAYTABLE: u32 = 0x4611;
    pub const FREE_VIEW: u32 = 0x4612;
    pub const TOURNEY_VIEW: u32 = 0x4710;
    pub const TOURNEY_CLAIM: u32 = 0x4711;
    pub const TOURNEY_JOIN: u32 = 0x4712;
    pub const CHALLENGE_VIEW: u32 = 0x4810;
    pub const CHALLENGE_START: u32 = 0x4811;
    pub const CHALLENGE_CLAIM: u32 = 0x4812;
    pub const ROAD_VIEW: u32 = 0x4910;
    pub const ROAD_CLAIM: u32 = 0x4911;
}

pub mod refusal {
    pub const NONE: u8 = 0;
    pub const LOCKED: u8 = 1;
    pub const COINS: u8 = 2;
    pub const BUSY: u8 = 3;
}

pub struct YuleEngine {
    player: Player,
    book: Phrasebook,
    rng: Shoe,
    key: u64,
    inbound: u64,
    outbound: u64,
    gamble_pot: u64,
    gamble_rounds: u8,
    level_ups: u32,
    level_bonus: u64,
    dirty: bool,
}

fn until(last: i64, gap: i64, now: i64) -> u32 {
    let left = last.saturating_add(gap) - now;
    left.clamp(0, u32::MAX as i64) as u32
}

impl YuleEngine {
    fn rise(blob: &[u8], seed: u64) -> Self {
        let player = Player::unpack(blob, seed).unwrap_or_else(|| Player::fresh(seed));
        YuleEngine {
            player,
            book: Phrasebook::open(),
            rng: Shoe::cut(knot(&[seed, 0x5955_4C45])),
            key: seal::k_link(seed),
            inbound: 0,
            outbound: 0,
            gamble_pot: 0,
            gamble_rounds: 0,
            level_ups: 0,
            level_bonus: 0,
            dirty: false,
        }
    }

    fn level(&self) -> u32 {
        self.player.level
    }

    fn max_seat(&self) -> usize {
        progress::max_bet_seat(self.player.level)
    }

    fn bet(&self) -> u64 {
        BETS[(self.player.bet_seat as usize).min(self.max_seat())]
    }

    fn is_practice(&self) -> bool {
        self.player.switches & prefs::PRACTICE != 0
    }

    fn credit(&mut self, amount: u64) {
        if amount == 0 {
            return;
        }
        self.player.coins.add(amount);
        self.player.bump(stat::WON_TOTAL, amount);
        self.player.peak(stat::BIGGEST, amount);
        self.note(quest::WIN_COINS, amount);
        self.dirty = true;
    }

    fn gift(&mut self, amount: u64) {
        self.player.coins.add(amount);
        self.dirty = true;
    }

    fn note(&mut self, kind: u8, amount: u64) {
        for mission in self.player.missions.iter_mut() {
            if mission.kind == kind && !mission.claimed {
                mission.progress = (mission.progress + amount).min(mission.target);
            }
        }
    }

    fn gain_xp(&mut self, amount: u64) {
        let player = &mut self.player;
        if player.level >= progress::LEVEL_CAP {
            return;
        }
        player.xp += amount;
        while player.level < progress::LEVEL_CAP && player.xp >= progress::xp_need(player.level) {
            player.xp -= progress::xp_need(player.level);
            player.level += 1;
            let reward = progress::level_reward(player.level);
            player.coins.add(reward);
            self.level_ups += 1;
            self.level_bonus += reward;
        }
    }

    fn refresh_day(&mut self) {
        let today = self.player.today();
        if today != self.player.mission_day {
            self.player.mission_day = today;
            self.player.missions = progress::roll_missions(today, self.player.seed, self.player.level);
            self.dirty = true;
        }
    }

    fn missions_ready(&self) -> u8 {
        self.player.missions.iter().filter(|m| m.ready()).count() as u8
    }

    fn achievements_ready(&self) -> u8 {
        ACHIEVEMENTS
            .iter()
            .enumerate()
            .filter(|(index, (which, need, _))| {
                self.player.achieved & (1 << index) == 0 && self.player.stat_value(*which) >= *need
            })
            .count() as u8
    }

    fn road_ready(&self) -> u8 {
        let spins = self.player.stats[stat::SPINS];
        ROAD_REQUIREMENTS
            .iter()
            .enumerate()
            .filter(|(idx, (need, _))| self.player.road_claimed & (1 << idx) == 0 && spins >= *need)
            .count() as u8
    }

    fn feature_busy(&self) -> bool {
        self.player.hold.active || self.player.pick.active
    }

    fn challenge_secs_left(&self) -> u32 {
        if !self.player.challenge_active {
            return 0;
        }
        (self.player.challenge_until - self.player.clock).clamp(0, u32::MAX as i64) as u32
    }

    fn challenge_target(&self) -> u64 {
        CHALLENGES[(self.player.challenge_kind as usize).min(CHALLENGE_KINDS - 1)].target
    }

    fn challenge_ready(&self) -> bool {
        self.player.challenge_active
            && !self.player.challenge_claimed
            && self.player.challenge_progress >= self.challenge_target()
    }

    fn tourney_secs_left(&self) -> u32 {
        let elapsed = (self.player.clock - self.player.tourney_start).max(0);
        (TOURNEY_SPAN - elapsed).clamp(0, u32::MAX as i64) as u32
    }

    fn tourney_rank(&self) -> usize {
        let elapsed = (self.player.clock - self.player.tourney_start).clamp(0, TOURNEY_SPAN);
        let heat_seed = self.player.seed ^ (self.player.tourney_start as u64);
        let mut ahead = 0usize;
        for rival in 0..TOURNEY_RIVALS {
            if tourney_rival_score(rival, heat_seed, elapsed) > self.player.tourney_score {
                ahead += 1;
            }
        }
        ahead
    }

    fn serve(&mut self, code: u32, body: &[u8]) -> Vec<u8> {
        let mut eye = Spool::on(body);
        let tz = eye.i32() as i64;
        let unix = eye.i64();
        self.player.wind(unix, tz);
        self.refresh_day();
        if code != op::GAMBLE {
            self.gamble_pot = 0;
            self.gamble_rounds = 0;
        }

        let mut pen = Slate::new();
        pen.u16(code as u16).u8(0x40);

        match code {
            op::HELLO | op::HUB => self.emit_hub(&mut pen),
            op::SET_BET => {
                let seat = eye.u8() as usize;
                let busy = self.player.free_left > 0;
                if seat <= self.max_seat() && !busy {
                    self.player.bet_seat = seat as u8;
                    self.dirty = true;
                }
                self.emit_hub(&mut pen);
            }
            op::SET_VOLATILITY => {
                let v = eye.u8().min(vol::COUNT - 1);
                if self.player.free_left == 0 && !self.feature_busy() {
                    self.player.volatility = v;
                    self.dirty = true;
                }
                self.emit_hub(&mut pen);
            }
            op::SPIN => {
                let machine = eye.u8() as usize;
                self.spin(machine, &mut pen);
            }
            op::GAMBLE => {
                let choice = eye.u8() & 1;
                self.gamble(choice, &mut pen);
            }
            op::GAMBLE_END => self.emit_purse(&mut pen),
            op::HOLD_VIEW => self.emit_hold(&mut pen, 0),
            op::HOLD_STEP => {
                let mut paid = 0;
                if self.player.hold.active && !self.player.hold.done {
                    let finished = self.player.hold.step(&mut self.rng);
                    self.dirty = true;
                    if finished {
                        paid = self.settle_hold();
                    }
                }
                self.emit_hold(&mut pen, paid);
                if paid > 0 || self.player.hold.done {
                    self.player.hold = Hold::idle();
                }
            }
            op::PICK_VIEW => self.emit_pick(&mut pen, false),
            op::PICK_CHOOSE => {
                let tile = eye.u8() as usize;
                let mut prize = 0;
                let mut opened = false;
                if let Some(found) = self.player.pick.choose(tile) {
                    prize = found;
                    opened = true;
                    self.dirty = true;
                }
                let finished = self.player.pick.active && self.player.pick.done;
                if finished {
                    let total = self.player.pick.total;
                    if !self.is_practice() || self.player.pick.source == pick_source::VAULT {
                        self.credit(total);
                    }
                }
                pen.bit(opened).u64(prize);
                self.emit_pick(&mut pen, finished);
                if finished {
                    self.player.pick = Pick::idle();
                }
            }
            op::VAULT_OPEN => {
                let now = self.player.clock;
                let ready = until(self.player.last_vault, VAULT_GAP, now) == 0;
                let ok = ready && !self.feature_busy();
                if ok {
                    self.player.last_vault = now;
                    self.player.pick = Pick::open(pick_source::VAULT, vault_unit(self.level()), &mut self.rng);
                    self.player.bump(stat::PICKS, 1);
                    self.dirty = true;
                }
                pen.bit(ok);
                self.emit_pick(&mut pen, false);
            }
            op::WHEEL_VIEW => self.emit_wheel(&mut pen),
            op::WHEEL_SPIN => {
                let now = self.player.clock;
                let ok = until(self.player.last_wheel, WHEEL_GAP, now) == 0;
                let mut slice = 0usize;
                let mut prize = 0u64;
                if ok {
                    slice = wheel_roll(&mut self.rng);
                    prize = WHEEL_MULTS[slice] * wheel_unit(self.level());
                    self.player.last_wheel = now;
                    self.gift(prize);
                    self.player.bump(stat::WHEEL, 1);
                    self.note(quest::WHEEL, 1);
                }
                pen.bit(ok).u8(slice as u8).u64(prize);
                self.emit_wheel(&mut pen);
            }
            op::SCRATCH_VIEW => self.emit_scratch(&mut pen),
            op::SCRATCH_PLAY => {
                let now = self.player.clock;
                let ok = until(self.player.last_scratch, SCRATCH_GAP, now) == 0;
                pen.bit(ok);
                if ok {
                    let card = scratch_card(self.level(), &mut self.rng);
                    self.player.last_scratch = now;
                    self.gift(card.prize);
                    self.player.bump(stat::SCRATCH, 1);
                    self.note(quest::SCRATCH, 1);
                    pen.bytes.extend_from_slice(&card.cells);
                    pen.u8(card.symbol).bit(card.won).u64(card.prize);
                } else {
                    pen.bytes.extend_from_slice(&[0u8; 9]);
                    pen.u8(0).bit(false).u64(0);
                }
                self.emit_scratch(&mut pen);
            }
            op::DAILY_VIEW => self.emit_daily(&mut pen),
            op::DAILY_CLAIM => {
                let today = self.player.today();
                let ok = self.player.daily_day != today;
                let mut prize = 0;
                if ok {
                    if self.player.daily_day == today - 1 {
                        self.player.daily_streak += 1;
                    } else {
                        self.player.daily_streak = 1;
                    }
                    self.player.daily_day = today;
                    let seat = (self.player.daily_streak as usize - 1) % 7;
                    prize = daily_prize(seat, self.level());
                    self.gift(prize);
                    self.player.bump(stat::DAILY, 1);
                }
                pen.bit(ok).u64(prize);
                self.emit_daily(&mut pen);
            }
            op::HOURLY_CLAIM => {
                let now = self.player.clock;
                let ok = until(self.player.last_hourly, HOURLY_GAP, now) == 0;
                let mut prize = 0;
                if ok {
                    prize = hourly_prize(self.level());
                    self.player.last_hourly = now;
                    self.gift(prize);
                    self.player.bump(stat::HOURLY, 1);
                }
                pen.bit(ok).u64(prize);
                self.emit_hub(&mut pen);
            }
            op::MISSIONS => self.emit_missions(&mut pen),
            op::MISSION_CLAIM => {
                let seat = (eye.u8() as usize).min(2);
                let mission = self.player.missions[seat];
                let ok = mission.ready();
                if ok {
                    self.player.missions[seat].claimed = true;
                    self.gift(mission.reward);
                    self.player.bump(stat::MISSIONS, 1);
                }
                pen.bit(ok).u64(if ok { mission.reward } else { 0 });
                self.emit_missions(&mut pen);
            }
            op::ACHIEVEMENTS => self.emit_achievements(&mut pen),
            op::ACH_CLAIM => {
                let index = eye.u8() as usize;
                let mut reward = 0;
                if let Some((which, need, prize)) = ACHIEVEMENTS.get(index).copied() {
                    let open = self.player.achieved & (1 << index) == 0;
                    if open && self.player.stat_value(which) >= need {
                        self.player.achieved |= 1 << index;
                        reward = prize;
                        self.gift(prize);
                    }
                }
                pen.bit(reward > 0).u64(reward);
                self.emit_achievements(&mut pen);
            }
            op::STATS => {
                pen.len16(stat::COUNT);
                for value in self.player.stats {
                    pen.u64(value);
                }
                pen.u32(self.player.achieved.count_ones())
                    .u32(ACHIEVEMENTS.len() as u32);
                self.emit_purse(&mut pen);
            }
            op::SWITCH => {
                let bit = eye.u32();
                let on = eye.bit();
                if on {
                    self.player.switches |= bit;
                } else {
                    self.player.switches &= !bit;
                }
                self.dirty = true;
                self.emit_hub(&mut pen);
            }
            op::WIPE => {
                let keep = self.player.switches
                    & (prefs::ADULT | prefs::SOUND | prefs::MUSIC | prefs::HAPTICS | prefs::TURBO);
                let (clock, tz) = (self.player.clock, self.player.tz);
                let seed = self.rng.deal();
                self.player = Player::fresh(seed);
                self.player.switches = keep;
                self.player.wind(clock, tz);
                self.refresh_day();
                self.dirty = true;
                self.emit_hub(&mut pen);
            }
            op::SAVE => {
                let blob = self.player.pack();
                pen.blob(&blob);
                self.dirty = false;
            }
            op::TEXT => {
                let id = eye.u16();
                pen.blob(self.book.entry(id));
            }
            op::TEXT_COUNT => {
                pen.u32(self.book.len() as u32);
            }
            op::REFILL => {
                let ok = self.player.coins() < BETS[0] && !self.feature_busy() && self.player.free_left == 0;
                if ok {
                    self.gift(REFILL);
                }
                pen.bit(ok).u64(if ok { REFILL } else { 0 });
                self.emit_hub(&mut pen);
            }
            op::PAYTABLE => {
                let machine = (eye.u8() as usize).min(MACHINE_COUNT - 1);
                self.emit_paytable(machine, &mut pen);
            }
            op::FREE_VIEW => {
                let player = &self.player;
                pen.u32(player.free_left)
                    .u32(player.free_total)
                    .u64(player.free_win)
                    .u64(player.free_bet)
                    .u32(slots::FREE_MULT);
                self.emit_purse(&mut pen);
            }
            op::TOURNEY_VIEW => self.emit_tourney(&mut pen),
            op::TOURNEY_CLAIM => {
                let can_claim = !self.player.tourney_claimed
                    && (self.tourney_secs_left() == 0 || self.player.tourney_score >= 250);
                let mut prize = 0;
                let rank = self.tourney_rank();
                if can_claim {
                    prize = tourney_prize(rank, self.level());
                    self.player.tourney_claimed = true;
                    self.gift(prize);
                }
                pen.bit(can_claim).u8(rank as u8).u64(prize);
                self.emit_tourney(&mut pen);
            }
            op::TOURNEY_JOIN => {
                self.player.tourney_start = self.player.clock;
                self.player.tourney_score = 0;
                self.player.tourney_claimed = false;
                self.dirty = true;
                self.emit_tourney(&mut pen);
            }
            op::CHALLENGE_VIEW => self.emit_challenges(&mut pen),
            op::CHALLENGE_START => {
                let kind = (eye.u8() as usize).min(CHALLENGE_KINDS - 1);
                let spec = CHALLENGES[kind];
                self.player.challenge_active = true;
                self.player.challenge_kind = kind as u8;
                self.player.challenge_until = self.player.clock + spec.duration_secs as i64;
                self.player.challenge_progress = 0;
                self.player.challenge_claimed = false;
                self.dirty = true;
                self.emit_challenges(&mut pen);
            }
            op::CHALLENGE_CLAIM => {
                let ok = self.challenge_ready();
                let mut prize = 0;
                if ok {
                    prize = challenge_reward(self.player.challenge_kind as usize, self.level());
                    self.player.challenge_claimed = true;
                    self.player.challenge_active = false;
                    self.gift(prize);
                }
                pen.bit(ok).u64(prize);
                self.emit_challenges(&mut pen);
            }
            op::ROAD_VIEW => self.emit_road(&mut pen),
            op::ROAD_CLAIM => {
                let stage = (eye.u8() as usize).min(ROAD_STAGES - 1);
                let (need, base_prize) = ROAD_REQUIREMENTS[stage];
                let unlocked = self.player.stats[stat::SPINS] >= need;
                let unclaimed = self.player.road_claimed & (1 << stage) == 0;
                let ok = unlocked && unclaimed;
                let prize = if ok {
                    self.player.road_claimed |= 1 << stage;
                    let amount = base_prize * (10 + self.level() as u64) / 10;
                    self.gift(amount);
                    amount
                } else {
                    0
                };
                pen.bit(ok).u64(prize);
                self.emit_road(&mut pen);
            }
            _ => {}
        }

        let mut frame = pen.into_bytes();
        if frame.len() > 2 {
            frame[2] |= self.dirty as u8;
        }
        frame
    }

    fn spin(&mut self, machine: usize, pen: &mut Slate) {
        let practice = self.is_practice();
        let refusal = if machine >= MACHINE_COUNT || (!practice && self.level() < MACHINES[machine].unlock) {
            refusal::LOCKED
        } else if self.feature_busy() || (machine != 0 && self.player.free_left > 0) {
            refusal::BUSY
        } else {
            refusal::NONE
        };
        if refusal != refusal::NONE {
            pen.bit(false).u8(refusal);
            self.emit_purse(pen);
            return;
        }

        let free = machine == 0 && self.player.free_left > 0;
        let bet = if free { self.player.free_bet } else { self.bet() };
        if !free && !practice && !self.player.coins.take(bet) {
            pen.bit(false).u8(refusal::COINS);
            self.emit_purse(pen);
            return;
        }
        self.dirty = true;

        let mult = if free { slots::FREE_MULT } else { 1 };
        let vol_mode = self.player.volatility;
        let mut result = slots::spin_with_vol(machine, bet, mult, vol_mode, &mut self.rng);
        let cascades = result.steps.len().saturating_sub(1) as u64;

        // Frost Charge Meter & Multiplier Blizzard mechanic
        let charge_gain = (16 + cascades.min(6) * 7) as u8;
        let next_charge = self.player.frost_charge.saturating_add(charge_gain);
        let mut blizzard_mult: u8 = 1;
        let mut blizzard_bonus: u64 = 0;
        if next_charge >= 100 {
            self.player.frost_charge = 0;
            blizzard_mult = (2 + self.rng.under(3)) as u8;
            if result.total > 0 {
                blizzard_bonus = result.total.saturating_mul((blizzard_mult - 1) as u64);
                result.total = result.total.saturating_add(blizzard_bonus);
            } else {
                blizzard_bonus = bet.saturating_mul(blizzard_mult as u64);
                result.total = blizzard_bonus;
            }
        } else {
            self.player.frost_charge = next_charge;
        }

        let ratio = result.total / bet.max(1);
        let tier = WIN_LADDER.iter().filter(|step| ratio >= **step).count() as u8;

        if !practice {
            let player = &mut self.player;
            player.bump(stat::SPINS, 1);
            player.bump(stat::SPINS_A + machine, 1);
            if !free {
                player.bump(stat::BET_TOTAL, bet);
            }
            player.peak(stat::MAX_CASCADE, cascades);
            if bet > 0 {
                player.peak(stat::BEST_MULT, ratio);
            }

            self.note(quest::SPIN_ANY, 1);
            self.note(quest::SPIN_A + machine as u8, 1);
            if !free {
                self.note(quest::BET_COINS, bet);
            }
            if result.steps.len() >= 4 {
                self.note(quest::CASCADE, 1);
            }

            if tier > 0 {
                self.player.bump(stat::BIG_WINS, 1);
                self.note(quest::BIG_WIN, 1);
            }
            self.credit(result.total);
            if !free {
                self.gain_xp(progress::xp_for_bet(bet));
            }

            if self.tourney_secs_left() > 0 && !self.player.tourney_claimed {
                let pts = 12 + ratio.min(250) * 6 + (tier as u64) * 45 + cascades * 15;
                self.player.tourney_score = self.player.tourney_score.saturating_add(pts);
            }
        }

        if self.player.challenge_active && self.challenge_secs_left() > 0 && !self.player.challenge_claimed {
            let target = self.challenge_target();
            let next_prog = match self.player.challenge_kind {
                0 => self.player.challenge_progress + 1,
                1 => self.player.challenge_progress + if tier > 0 { 1 } else { 0 },
                2 => self.player.challenge_progress + cascades,
                _ => self.player.challenge_progress.max(ratio),
            };
            self.player.challenge_progress = next_prog.min(target);
        } else if self.player.challenge_active && self.challenge_secs_left() == 0 && !self.challenge_ready() {
            self.player.challenge_active = false;
        }

        if free {
            self.player.free_left -= 1;
            self.player.free_win += result.total;
        }
        match result.feature {
            feature::FREE => {
                if free {
                    self.player.free_left += result.free_award;
                    self.player.free_total += result.free_award;
                } else {
                    self.player.free_left = result.free_award;
                    self.player.free_total = result.free_award;
                    self.player.free_win = 0;
                    self.player.free_bet = bet;
                }
                if !practice {
                    self.player.bump(stat::FREE_TRIGGERS, 1);
                    self.note(quest::FEATURE, 1);
                }
            }
            feature::HOLD => {
                self.player.hold = Hold::open(bet, result.gem_mask, &mut self.rng);
                if !practice {
                    self.player.bump(stat::HOLD_TRIGGERS, 1);
                    self.note(quest::FEATURE, 1);
                }
            }
            feature::PICK => {
                self.player.pick = Pick::open(pick_source::SLOT, bet, &mut self.rng);
                if !practice {
                    self.player.bump(stat::PICKS, 1);
                    self.note(quest::FEATURE, 1);
                }
            }
            _ => {}
        }
        let free_over = free && self.player.free_left == 0;
        let gamble_ok = !free && !practice && result.total > 0 && result.feature == feature::NONE;
        if gamble_ok {
            self.gamble_pot = result.total;
            self.gamble_rounds = 0;
        }

        pen.bit(true).u8(refusal::NONE);
        pen.u8(machine as u8).u64(bet).bit(free);
        pen.len16(result.steps.len());
        for step in &result.steps {
            pen.bytes.extend_from_slice(&step.grid);
            pen.u32(step.mult).u64(step.pay).u32(step.cleared);
            pen.len16(step.wins.len());
            for win in &step.wins {
                pen.u8(win.kind)
                    .u8(win.line)
                    .u8(win.symbol)
                    .u8(win.count)
                    .u16(win.ways)
                    .u32(win.mask)
                    .u64(win.amount);
            }
        }
        let player = &self.player;
        pen.u8(result.scatters)
            .u32(result.scatter_mask)
            .u64(result.scatter_pay)
            .u32(result.gem_mask)
            .u64(result.total)
            .u8(result.feature)
            .u32(result.free_award)
            .u32(player.free_left)
            .u32(player.free_total)
            .u64(player.free_win)
            .bit(free_over)
            .bit(gamble_ok)
            .u8(tier)
            .u32(self.level_ups)
            .u64(self.level_bonus)
            .u8(self.max_seat() as u8)
            .u8(self.missions_ready())
            .u8(self.player.volatility)
            .bit(practice)
            .u64(self.player.tourney_score)
            .u8(self.tourney_rank() as u8)
            .bit(self.player.challenge_active)
            .u32(self.challenge_secs_left())
            .u64(self.player.challenge_progress)
            .u64(self.challenge_target())
            .bit(self.challenge_ready())
            .u8(self.player.frost_charge)
            .u8(blizzard_mult)
            .u64(blizzard_bonus);
        self.level_ups = 0;
        self.level_bonus = 0;
        self.emit_purse(pen);
    }

    fn gamble(&mut self, choice: u8, pen: &mut Slate) {
        let pot = self.gamble_pot;
        if pot == 0 || self.gamble_rounds >= GAMBLE_ROUNDS {
            pen.bit(false).u8(0).bit(false).u64(0).u8(0).bit(false);
            self.emit_purse(pen);
            return;
        }
        let face = self.rng.under(2) as u8;
        let won = face == choice;
        if won {
            self.player.coins.add(pot);
            self.player.bump(stat::WON_TOTAL, pot);
            self.player.peak(stat::BIGGEST, pot * 2);
            self.player.bump(stat::GAMBLE_WINS, 1);
            self.note(quest::GAMBLE, 1);
            self.gamble_pot = pot * 2;
            self.gamble_rounds += 1;
        } else {
            if !self.player.coins.take(pot) {
                let all = self.player.coins();
                self.player.coins.take(all);
            }
            self.gamble_pot = 0;
        }
        self.dirty = true;
        let more = won && self.gamble_rounds < GAMBLE_ROUNDS && self.gamble_pot * 2 <= GAMBLE_CAP;
        pen.bit(true)
            .u8(face)
            .bit(won)
            .u64(self.gamble_pot)
            .u8(self.gamble_rounds)
            .bit(more);
        if !more {
            self.gamble_pot = 0;
        }
        self.emit_purse(pen);
    }

    fn settle_hold(&mut self) -> u64 {
        let hold = self.player.hold.clone();
        let total = hold.total();
        if !self.is_practice() {
            let jackpots = hold.tags.iter().filter(|t| **t >= slots::tag::MINI).count() as u64
                + hold.grand as u64;
            self.player.bump(stat::JACKPOTS, jackpots);
            self.credit(total);
            if total >= hold.bet * 10 {
                self.player.bump(stat::BIG_WINS, 1);
                self.note(quest::BIG_WIN, 1);
            }
        }
        total.max(1)
    }

    fn emit_purse(&self, pen: &mut Slate) {
        let player = &self.player;
        pen.u64(player.coins())
            .u32(player.level)
            .u64(player.xp)
            .u64(progress::xp_need(player.level));
    }

    fn emit_hub(&self, pen: &mut Slate) {
        let player = &self.player;
        let now = player.clock;
        let today = player.today();
        self.emit_purse(pen);
        pen.u8((player.bet_seat as usize).min(self.max_seat()) as u8)
            .u8(self.max_seat() as u8)
            .len16(BETS.len());
        for bet in BETS {
            pen.u64(bet);
        }
        pen.u32(player.switches)
            .u32(until(player.last_hourly, HOURLY_GAP, now))
            .u64(hourly_prize(player.level))
            .u32(until(player.last_wheel, WHEEL_GAP, now))
            .u32(until(player.last_scratch, SCRATCH_GAP, now))
            .u32(until(player.last_vault, VAULT_GAP, now))
            .bit(player.daily_day != today)
            .u32(player.seconds_to_midnight() as u32)
            .u8(self.missions_ready())
            .u8(self.achievements_ready())
            .bit(player.coins() < BETS[0] && !self.feature_busy() && player.free_left == 0)
            .len16(MACHINE_COUNT);
        for machine in &MACHINES {
            pen.u32(machine.unlock).bit(player.level >= machine.unlock);
        }
        pen.u32(player.free_left)
            .bit(player.hold.active)
            .bit(player.pick.active)
            .u8(player.pick.source)
            .u64(player.stats[stat::SPINS])
            .u64(player.stats[stat::BIGGEST])
            .u8(player.volatility)
            .u8(self.tourney_rank() as u8)
            .u32(self.tourney_secs_left())
            .bit(self.player.challenge_active)
            .u32(self.challenge_secs_left())
            .bit(self.challenge_ready())
            .u8(self.road_ready())
            .u8(self.player.frost_charge);
    }

    fn emit_hold(&self, pen: &mut Slate, paid: u64) {
        let hold = &self.player.hold;
        pen.bit(hold.active).u64(hold.bet).u8(hold.respins).len16(slots::CELLS);
        for index in 0..slots::CELLS {
            pen.u64(hold.cells[index]).u8(hold.tags[index]);
        }
        pen.u32(hold.fresh)
            .bit(hold.grand)
            .bit(hold.done)
            .u64(hold.total())
            .u64(paid);
        for multiple in [slots::JACKPOTS[2], slots::JACKPOTS[3], slots::JACKPOTS[4], slots::GRAND] {
            pen.u64(hold.bet * multiple);
        }
        self.emit_purse(pen);
    }

    fn emit_pick(&self, pen: &mut Slate, finished: bool) {
        let pick = &self.player.pick;
        pen.bit(pick.active)
            .u8(pick.source)
            .u64(pick.unit)
            .len16(PICK_TILES);
        for tile in 0..PICK_TILES {
            let open = pick.revealed & (1 << tile) != 0;
            pen.bit(open);
            pen.u64(if open || finished { pick.board[tile] } else { 0 });
        }
        pen.u8(pick.picks_left)
            .u64(pick.total)
            .bit(pick.done)
            .bit(finished);
        self.emit_purse(pen);
    }

    fn emit_wheel(&self, pen: &mut Slate) {
        let player = &self.player;
        let unit = wheel_unit(player.level);
        pen.u32(until(player.last_wheel, WHEEL_GAP, player.clock))
            .len16(WHEEL_SLICES);
        for mult in WHEEL_MULTS {
            pen.u64(mult * unit);
        }
        self.emit_purse(pen);
    }

    fn emit_scratch(&self, pen: &mut Slate) {
        let player = &self.player;
        let unit = scratch_unit(player.level);
        pen.u32(until(player.last_scratch, SCRATCH_GAP, player.clock))
            .len16(SCRATCH_MULTS.len());
        for mult in SCRATCH_MULTS {
            pen.u64(mult * unit);
        }
        self.emit_purse(pen);
    }

    fn emit_daily(&self, pen: &mut Slate) {
        let player = &self.player;
        let today = player.today();
        let ready = player.daily_day != today;
        let alive = player.daily_day >= today - 1;
        let done_in_cycle = if alive { player.daily_streak as usize % 7 } else { 0 };
        let claimed = if !ready && done_in_cycle == 0 && player.daily_streak > 0 {
            7
        } else {
            done_in_cycle
        };
        pen.bit(ready)
            .u8(claimed as u8)
            .u32(player.seconds_to_midnight() as u32)
            .len16(7);
        for seat in 0..7 {
            pen.u64(daily_prize(seat, player.level));
        }
        self.emit_purse(pen);
    }

    fn emit_missions(&self, pen: &mut Slate) {
        let player = &self.player;
        pen.u32(player.seconds_to_midnight() as u32).len16(3);
        for mission in &player.missions {
            pen.u8(mission.kind)
                .u64(mission.target)
                .u64(mission.progress.min(mission.target))
                .u64(mission.reward)
                .bit(mission.claimed)
                .bit(mission.ready());
        }
        self.emit_purse(pen);
    }

    fn emit_achievements(&self, pen: &mut Slate) {
        let player = &self.player;
        pen.len16(ACHIEVEMENTS.len());
        for (index, (which, need, reward)) in ACHIEVEMENTS.iter().enumerate() {
            let claimed = player.achieved & (1 << index) != 0;
            let have = player.stat_value(*which);
            pen.u8(*which as u8)
                .u64(*need)
                .u64(have.min(*need))
                .u64(*reward)
                .bit(claimed)
                .bit(!claimed && have >= *need);
        }
        self.emit_purse(pen);
    }

    fn emit_paytable(&self, machine: usize, pen: &mut Slate) {
        let spec = &MACHINES[machine];
        let bet = self.bet();
        pen.u8(spec.mode).u32(spec.unlock).u64(bet).len16(spec.set.len());
        for strip in spec.set {
            pen.u8(strip.symbol).u8(strip.role);
            for count in 0..3 {
                let pay = strip.pays[count] as u64;
                let coins = if strip.role == slots::role::SCATTER {
                    bet * pay
                } else if spec.mode == slots::mode::WAYS {
                    bet * pay / 1000
                } else {
                    bet * pay / 20
                };
                pen.u64(coins);
            }
        }
        pen.len16(slots::PAYLINES.len());
        for line in slots::PAYLINES {
            pen.bytes.extend_from_slice(&line);
        }
        for award in slots::FREE_AWARD {
            pen.u32(award);
        }
        pen.u32(slots::FREE_RETRIGGER).u32(slots::FREE_MULT);
        for multiple in [slots::JACKPOTS[2], slots::JACKPOTS[3], slots::JACKPOTS[4], slots::GRAND] {
            pen.u64(bet * multiple);
        }
        pen.len16(slots::CASCADE_MULTS.len());
        for mult in slots::CASCADE_MULTS {
            pen.u32(mult);
        }
        self.emit_purse(pen);
    }

    fn emit_tourney(&self, pen: &mut Slate) {
        let elapsed = (self.player.clock - self.player.tourney_start).clamp(0, TOURNEY_SPAN);
        let heat_seed = self.player.seed ^ (self.player.tourney_start as u64);
        let secs = self.tourney_secs_left();
        let rank = self.tourney_rank();
        let can_claim = !self.player.tourney_claimed && (secs == 0 || self.player.tourney_score >= 250);
        pen.u32(secs)
            .u64(self.player.tourney_score)
            .u8(rank as u8)
            .bit(self.player.tourney_claimed)
            .bit(can_claim)
            .u64(tourney_prize(rank, self.level()))
            .len16(TOURNEY_RIVALS);
        for rival in 0..TOURNEY_RIVALS {
            pen.u8(rival as u8)
                .u64(tourney_rival_score(rival, heat_seed, elapsed))
                .u64(tourney_prize(rival, self.level()));
        }
        self.emit_purse(pen);
    }

    fn emit_challenges(&self, pen: &mut Slate) {
        let secs = self.challenge_secs_left();
        let active = self.player.challenge_active && (secs > 0 || self.challenge_ready());
        pen.bit(active)
            .u8(self.player.challenge_kind)
            .u32(secs)
            .u64(self.player.challenge_progress)
            .u64(self.challenge_target())
            .bit(self.challenge_ready())
            .bit(self.player.challenge_claimed)
            .len16(CHALLENGE_KINDS);
        for idx in 0..CHALLENGE_KINDS {
            let spec = CHALLENGES[idx];
            pen.u8(spec.kind)
                .u32(spec.duration_secs)
                .u64(spec.target)
                .u64(challenge_reward(idx, self.level()));
        }
        self.emit_purse(pen);
    }

    fn emit_road(&self, pen: &mut Slate) {
        let spins = self.player.stats[stat::SPINS];
        pen.u64(spins).len16(ROAD_STAGES);
        for (idx, (need, base_prize)) in ROAD_REQUIREMENTS.iter().enumerate() {
            let claimed = self.player.road_claimed & (1 << idx) != 0;
            let ready = !claimed && spins >= *need;
            let prize = base_prize * (10 + self.level() as u64) / 10;
            pen.u8(idx as u8)
                .u64(*need)
                .u64(spins.min(*need))
                .u64(prize)
                .bit(claimed)
                .bit(ready);
        }
        self.emit_purse(pen);
    }
}

// --- exported C ABI functions ---------------------------------------------------

fn slice_from_raw<'a>(ptr: *const u8, len: usize) -> &'a [u8] {
    if ptr.is_null() || len == 0 {
        &[]
    } else {
        unsafe { core::slice::from_raw_parts(ptr, len) }
    }
}

#[no_mangle]
pub extern "C" fn yc_session_init(
    save: *const u8,
    save_len: usize,
    entropy: u64,
    session_token: *mut u64,
) -> *mut YuleEngine {
    let engine = Box::new(YuleEngine::rise(slice_from_raw(save, save_len), entropy));
    if let Some(slot) = unsafe { session_token.as_mut() } {
        *slot = engine.key;
    }
    Box::into_raw(engine)
}

#[no_mangle]
pub extern "C" fn yc_session_dispatch(
    engine: *mut YuleEngine,
    opcode: u32,
    payload: *const u8,
    payload_len: usize,
    out_len: *mut usize,
) -> *mut u8 {
    let (Some(engine), Some(out_len)) = (unsafe { engine.as_mut() }, unsafe { out_len.as_mut() }) else {
        return core::ptr::null_mut();
    };
    let mut request = slice_from_raw(payload, payload_len).to_vec();
    seal::stir(&mut request, engine.key, engine.inbound, seal::DIR_UP);
    engine.inbound = engine.inbound.wrapping_add(1);
    let mut reply = engine.serve(opcode, &request);
    seal::stir(&mut reply, engine.key, engine.outbound, seal::DIR_DOWN);
    engine.outbound = engine.outbound.wrapping_add(1);
    reply.shrink_to_fit();
    let mut reply = core::mem::ManuallyDrop::new(reply);
    *out_len = reply.len();
    reply.as_mut_ptr()
}

#[no_mangle]
pub extern "C" fn yc_buffer_release(ptr: *mut u8, len: usize) {
    if !ptr.is_null() {
        unsafe { drop(Vec::from_raw_parts(ptr, len, len)) };
    }
}

#[no_mangle]
pub extern "C" fn yc_session_close(engine: *mut YuleEngine) {
    if !engine.is_null() {
        unsafe { drop(Box::from_raw(engine)) };
    }
}

#[cfg(test)]
mod checks;
