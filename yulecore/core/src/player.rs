//! Persistent player state and its encrypted save format.

use crate::extras::{Pick, PICK_TILES};
use crate::ghost::Ghost;
use crate::progress::{self, stat, Mission};
use crate::seal::{encase, k_store, uncase};
use crate::slots::{vol, Hold, CELLS};
use crate::wire::{Slate, Spool};

const FORMAT: u8 = 0x7A;

pub mod prefs {
    pub const HAPTICS: u32 = 1 << 0;
    pub const TUTOR_DONE: u32 = 1 << 1;
    pub const SOUND: u32 = 1 << 2;
    pub const NOTICE_ASKED: u32 = 1 << 3;
    pub const TURBO: u32 = 1 << 4;
    pub const MUSIC: u32 = 1 << 5;
    pub const NOTICE_ON: u32 = 1 << 6;
    pub const ADULT: u32 = 1 << 7;
    pub const PRACTICE: u32 = 1 << 8;
    pub const DEFAULTS: u32 = SOUND | MUSIC | HAPTICS;
}

pub struct Player {
    pub coins: Ghost,
    pub xp: u64,
    pub level: u32,
    pub bet_seat: u8,
    pub volatility: u8,
    pub frost_charge: u8,
    pub seed: u64,
    pub clock: i64,
    pub tz: i64,
    pub last_hourly: i64,
    pub last_wheel: i64,
    pub last_scratch: i64,
    pub last_vault: i64,
    pub daily_day: i64,
    pub daily_streak: u32,
    pub mission_day: i64,
    pub missions: [Mission; 3],
    pub achieved: u32,
    pub stats: [u64; stat::COUNT],
    pub switches: u32,
    pub free_left: u32,
    pub free_total: u32,
    pub free_win: u64,
    pub free_bet: u64,
    pub hold: Hold,
    pub pick: Pick,
    pub tourney_start: i64,
    pub tourney_score: u64,
    pub tourney_claimed: bool,
    pub challenge_active: bool,
    pub challenge_kind: u8,
    pub challenge_until: i64,
    pub challenge_progress: u64,
    pub challenge_claimed: bool,
    pub road_claimed: u16,
}

impl Player {
    pub fn fresh(seed: u64) -> Self {
        Player {
            coins: Ghost::new(progress::START_COINS, seed ^ 0xA9),
            xp: 0,
            level: 1,
            bet_seat: 1,
            volatility: vol::MEDIUM,
            frost_charge: 20,
            seed,
            clock: 0,
            tz: 0,
            last_hourly: i64::MIN / 4,
            last_wheel: i64::MIN / 4,
            last_scratch: i64::MIN / 4,
            last_vault: i64::MIN / 4,
            daily_day: i64::MIN / 4,
            daily_streak: 0,
            mission_day: i64::MIN / 4,
            missions: [Mission::blank(); 3],
            achieved: 0,
            stats: [0; stat::COUNT],
            switches: prefs::DEFAULTS,
            free_left: 0,
            free_total: 0,
            free_win: 0,
            free_bet: 0,
            hold: Hold::idle(),
            pick: Pick::idle(),
            tourney_start: 0,
            tourney_score: 0,
            tourney_claimed: false,
            challenge_active: false,
            challenge_kind: 0,
            challenge_until: 0,
            challenge_progress: 0,
            challenge_claimed: false,
            road_claimed: 0,
        }
    }

    pub fn coins(&self) -> u64 {
        self.coins.get()
    }

    pub fn wind(&mut self, unix: i64, tz: i64) {
        if unix > self.clock {
            self.clock = unix;
        }
        self.tz = tz.clamp(-14 * 3_600, 14 * 3_600);
        if self.tourney_start == 0 && self.clock > 0 {
            self.tourney_start = self.clock;
        }
    }

    pub fn today(&self) -> i64 {
        (self.clock + self.tz).div_euclid(crate::extras::DAY)
    }

    pub fn seconds_to_midnight(&self) -> i64 {
        let local = self.clock + self.tz;
        crate::extras::DAY - local.rem_euclid(crate::extras::DAY)
    }

    pub fn bump(&mut self, index: usize, amount: u64) {
        self.stats[index] = self.stats[index].saturating_add(amount);
    }

    pub fn peak(&mut self, index: usize, value: u64) {
        if value > self.stats[index] {
            self.stats[index] = value;
        }
    }

    pub fn stat_value(&self, index: usize) -> u64 {
        if index == stat::LEVEL {
            self.level as u64
        } else {
            self.stats.get(index).copied().unwrap_or(0)
        }
    }

    pub fn pack(&self) -> Vec<u8> {
        let mut pen = Slate::new();
        pen.u8(FORMAT)
            .u64(self.coins())
            .u64(self.xp)
            .u32(self.level)
            .u8(self.bet_seat)
            .u8(self.volatility)
            .u8(self.frost_charge)
            .u64(self.seed)
            .i64(self.clock)
            .i64(self.tz)
            .i64(self.last_hourly)
            .i64(self.last_wheel)
            .i64(self.last_scratch)
            .i64(self.last_vault)
            .i64(self.daily_day)
            .u32(self.daily_streak)
            .i64(self.mission_day);
        for mission in &self.missions {
            pen.u8(mission.kind)
                .u64(mission.target)
                .u64(mission.progress)
                .u64(mission.reward)
                .bit(mission.claimed);
        }
        pen.u32(self.achieved);
        for value in &self.stats {
            pen.u64(*value);
        }
        pen.u32(self.switches)
            .u32(self.free_left)
            .u32(self.free_total)
            .u64(self.free_win)
            .u64(self.free_bet);

        let hold = &self.hold;
        pen.bit(hold.active)
            .u64(hold.bet)
            .u8(hold.respins)
            .u32(hold.fresh)
            .bit(hold.grand)
            .bit(hold.done);
        for index in 0..CELLS {
            pen.u64(hold.cells[index]).u8(hold.tags[index]);
        }

        let pick = &self.pick;
        pen.bit(pick.active)
            .u8(pick.source)
            .u64(pick.unit)
            .u16(pick.revealed)
            .u8(pick.picks_left)
            .u64(pick.total)
            .bit(pick.done);
        for prize in &pick.board {
            pen.u64(*prize);
        }

        pen.i64(self.tourney_start)
            .u64(self.tourney_score)
            .bit(self.tourney_claimed)
            .bit(self.challenge_active)
            .u8(self.challenge_kind)
            .i64(self.challenge_until)
            .u64(self.challenge_progress)
            .bit(self.challenge_claimed)
            .u16(self.road_claimed);

        encase(&pen.into_bytes(), k_store())
    }

    pub fn unpack(blob: &[u8], fallback_seed: u64) -> Option<Self> {
        let plain = uncase(blob, k_store())?;
        let mut eye = Spool::on(&plain);
        if eye.u8() != FORMAT {
            return None;
        }
        let coins = eye.u64();
        let mut player = Player::fresh(fallback_seed);
        player.coins = Ghost::new(coins, fallback_seed ^ 0x6B);
        player.xp = eye.u64();
        player.level = eye.u32().clamp(1, progress::LEVEL_CAP);
        player.bet_seat = eye.u8();
        player.volatility = eye.u8().min(vol::COUNT - 1);
        player.frost_charge = eye.u8().min(100);
        player.seed = eye.u64();
        player.clock = eye.i64();
        player.tz = eye.i64();
        player.last_hourly = eye.i64();
        player.last_wheel = eye.i64();
        player.last_scratch = eye.i64();
        player.last_vault = eye.i64();
        player.daily_day = eye.i64();
        player.daily_streak = eye.u32();
        player.mission_day = eye.i64();
        for mission in player.missions.iter_mut() {
            mission.kind = eye.u8();
            mission.target = eye.u64().max(1);
            mission.progress = eye.u64();
            mission.reward = eye.u64();
            mission.claimed = eye.bit();
        }
        player.achieved = eye.u32();
        for value in player.stats.iter_mut() {
            *value = eye.u64();
        }
        player.switches = eye.u32();
        player.free_left = eye.u32();
        player.free_total = eye.u32();
        player.free_win = eye.u64();
        player.free_bet = eye.u64();

        let hold = &mut player.hold;
        hold.active = eye.bit();
        hold.bet = eye.u64();
        hold.respins = eye.u8();
        hold.fresh = eye.u32();
        hold.grand = eye.bit();
        hold.done = eye.bit();
        for index in 0..CELLS {
            hold.cells[index] = eye.u64();
            hold.tags[index] = eye.u8();
        }

        let pick = &mut player.pick;
        pick.active = eye.bit();
        pick.source = eye.u8();
        pick.unit = eye.u64();
        pick.revealed = eye.u16();
        pick.picks_left = eye.u8();
        pick.total = eye.u64();
        pick.done = eye.bit();
        for seat in 0..PICK_TILES {
            pick.board[seat] = eye.u64();
        }

        player.tourney_start = eye.i64();
        player.tourney_score = eye.u64();
        player.tourney_claimed = eye.bit();
        player.challenge_active = eye.bit();
        player.challenge_kind = eye.u8().min(crate::extras::CHALLENGE_KINDS as u8 - 1);
        player.challenge_until = eye.i64();
        player.challenge_progress = eye.u64();
        player.challenge_claimed = eye.bit();
        player.road_claimed = eye.u16();
        Some(player)
    }
}
