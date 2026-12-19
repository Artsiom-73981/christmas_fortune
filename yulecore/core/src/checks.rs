use super::*;
use crate::slots::{mode, spin_with_vol, vol, CELLS};

fn call(core: &mut YuleEngine, code: u32, args: &[u8], unix: i64) -> Vec<u8> {
    let mut body = Vec::new();
    body.extend_from_slice(&0i32.to_le_bytes());
    body.extend_from_slice(&unix.to_le_bytes());
    body.extend_from_slice(args);
    core.serve(code, &body)
}

fn rtp(machine: usize, vol_mode: u8, rounds: u32, seed: u64) -> f64 {
    let mut rng = Shoe::cut(seed);
    let bet = 1_000u64;
    let mut paid = 0u64;
    let mut won = 0u64;
    for _ in 0..rounds {
        paid += bet;
        let first = spin_with_vol(machine, bet, 1, vol_mode, &mut rng);
        won += first.total;
        match first.feature {
            feature::FREE => {
                let mut left = first.free_award;
                while left > 0 {
                    left -= 1;
                    let free = spin_with_vol(machine, bet, slots::FREE_MULT, vol_mode, &mut rng);
                    won += free.total;
                    left += free.free_award;
                }
            }
            feature::HOLD => {
                let mut hold = Hold::open(bet, first.gem_mask, &mut rng);
                while !hold.step(&mut rng) {}
                won += hold.total();
            }
            feature::PICK => {
                let mut pick = Pick::open(pick_source::SLOT, bet, &mut rng);
                let mut tile = 0;
                while !pick.done {
                    pick.choose(tile);
                    tile += 1;
                }
                won += pick.total;
            }
            _ => {}
        }
    }
    won as f64 / paid as f64
}

#[test]
fn every_machine_returns_a_fair_share() {
    for machine in 0..MACHINE_COUNT {
        let ratio = rtp(machine, vol::MEDIUM, 250_000, 0xA11CE + machine as u64);
        println!("machine {machine}: rtp {:.4}", ratio);
        assert!(
            (0.91..=0.99).contains(&ratio),
            "machine {machine} pays {ratio:.4}, outside the social-casino band"
        );
    }
}

#[test]
fn all_volatilities_work_cleanly() {
    for v in [vol::LOW, vol::MEDIUM, vol::HIGH, vol::EXTREME] {
        let ratio = rtp(0, v, 80_000, 0xB0B + v as u64);
        assert!(ratio > 0.85 && ratio < 1.10, "vol {v} rtp {ratio:.4}");
    }
}

#[test]
fn practice_mode_does_not_touch_wallet() {
    let mut core = YuleEngine::rise(&[], 5);
    let before = core.player.coins();
    let mut switch_args = Vec::new();
    switch_args.extend_from_slice(&prefs::PRACTICE.to_le_bytes());
    switch_args.push(0xD5);
    call(&mut core, op::SWITCH, &switch_args, 1_800_000_000);
    assert!(core.is_practice());
    for _ in 0..20 {
        let frame = call(&mut core, op::SPIN, &[2], 1_800_000_000);
        assert_eq!(frame[3], 0xD5, "practice mode opens all machines");
    }
    assert_eq!(core.player.coins(), before, "practice spins never change coin balance");
}

#[test]
fn frost_charge_triggers_multiplier_blizzard() {
    let mut core = YuleEngine::rise(&[], 77);
    core.player.frost_charge = 90;
    let _ = call(&mut core, op::SPIN, &[0], 1_800_000_000);
    assert_eq!(core.player.frost_charge, 0, "frost charge resets after blizzard");
}

#[test]
fn tournament_and_timed_challenge_advance() {
    let mut core = YuleEngine::rise(&[], 19);
    let now = 1_800_000_000;
    call(&mut core, op::CHALLENGE_START, &[0], now);
    assert!(core.player.challenge_active);
    call(&mut core, op::SPIN, &[0], now + 5);
    assert!(core.player.tourney_score > 0);
    assert_eq!(core.player.challenge_progress, 1);
}

#[test]
fn profile_survives_the_seal() {
    let mut player = Player::fresh(9);
    player.coins.add(1234);
    player.level = 7;
    player.volatility = vol::HIGH;
    player.frost_charge = 65;
    player.stats[stat::SPINS] = 42;
    player.hold = Hold::open(500, 0b111111, &mut Shoe::cut(1));
    let back = Player::unpack(&player.pack(), 3).expect("sealed player should reopen");
    assert_eq!(back.coins(), progress::START_COINS + 1234);
    assert_eq!(back.level, 7);
    assert_eq!(back.volatility, vol::HIGH);
    assert_eq!(back.frost_charge, 65);
    assert_eq!(back.stats[stat::SPINS], 42);
    assert!(back.hold.active);
    assert_eq!(back.hold.cells, player.hold.cells);
}

#[test]
fn a_tampered_save_is_refused() {
    let player = Player::fresh(9);
    let mut blob = player.pack();
    blob[14] ^= 0x40;
    assert!(Player::unpack(&blob, 3).is_none());
}

#[test]
fn a_poked_balance_reads_as_nothing() {
    let mut held = ghost::Ghost::new(5_000, 99);
    assert_eq!(held.get(), 5_000);
    let raw = &mut held as *mut ghost::Ghost as *mut u64;
    unsafe {
        *raw.add(1) ^= 0xFF;
    }
    assert_eq!(held.peek(), None);
}

#[test]
fn the_bridge_veil_round_trips() {
    let mut bytes = b"yulecore frame".to_vec();
    let original = bytes.clone();
    seal::stir(&mut bytes, 0x1234, 7, seal::DIR_DOWN);
    assert_ne!(bytes, original);
    seal::stir(&mut bytes, 0x1234, 7, seal::DIR_DOWN);
    assert_eq!(bytes, original);
}

#[test]
fn hold_and_win_always_ends() {
    let mut rng = Shoe::cut(11);
    for _ in 0..1_000 {
        let mut hold = Hold::open(100, 0b11_1111, &mut rng);
        let mut ghost = 0;
        while !hold.step(&mut rng) {
            ghost += 1;
            assert!(ghost < 500);
        }
        assert!(hold.total() > 0);
        assert!(hold.filled() <= CELLS);
    }
}

#[test]
fn ways_machine_cascades_end() {
    let mut rng = Shoe::cut(13);
    for _ in 0..10_000 {
        let result = slots::spin(2, 1_000, 1, &mut rng);
        assert!(result.steps.len() <= 25);
        assert_eq!(MACHINES[2].mode, mode::WAYS);
    }
}

#[test]
fn the_text_table_unwraps() {
    let book = Phrasebook::open();
    assert!(book.len() > 50);
    assert!(!book.entry(0).is_empty());
}
