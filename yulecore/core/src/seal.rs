//! ARX stream cipher and authenticated container for save files, lexicon data,
//! and bridge packets (Little-Endian layout).

use super::shoe::{mix, stamp};

const DELTA: u64 = 0x7F4A_7C15_9E37_79B9;

fn keystream_word(key: u64, block: u64) -> u64 {
    let mut v0 = (key as u32).wrapping_add(block as u32);
    let mut v1 = ((key >> 32) as u32) ^ ((block >> 32) as u32).wrapping_mul(0x85EB_CA6B);
    let k0 = (key as u32) ^ 0x27D4_EB2D;
    let k1 = ((key >> 16) as u32) ^ 0x1656_67B1;
    let k2 = ((key >> 32) as u32) ^ 0xD3A2_646C;
    let k3 = ((key >> 48) as u32) ^ 0xFD70_46C5;
    let keys = [k0, k1, k2, k3];
    let mut sum = 0u32;
    for _ in 0..6 {
        v0 = v0.wrapping_add((((v1 << 4) ^ (v1 >> 5)).wrapping_add(v1)) ^ sum.wrapping_add(keys[(sum & 3) as usize]));
        sum = sum.wrapping_add(0x9E37_79B9);
        v1 = v1.wrapping_add((((v0 << 4) ^ (v0 >> 5)).wrapping_add(v0)) ^ sum.wrapping_add(keys[((sum >> 11) & 3) as usize]));
    }
    mix(((v1 as u64) << 32) | (v0 as u64))
}

/// Layout: length (4, little-endian) | mac_tag (8, little-endian) | ciphertext.
pub fn encase(plain: &[u8], key: u64) -> Vec<u8> {
    let mut out = Vec::with_capacity(plain.len() + 12);
    out.extend_from_slice(&(plain.len() as u32).to_le_bytes());
    out.extend_from_slice(&[0u8; 8]);
    let mut chain: u8 = ((key >> 40) as u8).wrapping_add(0x3D);
    let mut word = 0u64;
    for (i, p) in plain.iter().enumerate() {
        if i % 8 == 0 {
            word = keystream_word(key, (i / 8) as u64);
        }
        let k = (word >> ((i % 8) * 8)) as u8;
        let c = p.wrapping_add(chain) ^ k;
        chain = c.rotate_left(3).wrapping_add(0x73);
        out.push(c);
    }
    let tag = stamp(&out[12..], key ^ DELTA ^ (plain.len() as u64));
    out[4..12].copy_from_slice(&tag.to_le_bytes());
    out
}

pub fn uncase(sealed: &[u8], key: u64) -> Option<Vec<u8>> {
    if sealed.len() < 12 {
        return None;
    }
    let span = u32::from_le_bytes([sealed[0], sealed[1], sealed[2], sealed[3]]) as usize;
    let body = &sealed[12..];
    if body.len() != span {
        return None;
    }
    let mut tag = [0u8; 8];
    tag.copy_from_slice(&sealed[4..12]);
    if stamp(body, key ^ DELTA ^ (span as u64)) != u64::from_le_bytes(tag) {
        return None;
    }
    let mut chain: u8 = ((key >> 40) as u8).wrapping_add(0x3D);
    let mut word = 0u64;
    let mut plain = Vec::with_capacity(span);
    for (i, c) in body.iter().enumerate() {
        if i % 8 == 0 {
            word = keystream_word(key, (i / 8) as u64);
        }
        let k = (word >> ((i % 8) * 8)) as u8;
        plain.push((*c ^ k).wrapping_sub(chain));
        chain = c.rotate_left(3).wrapping_add(0x73);
    }
    Some(plain)
}

/// Bridge channel tags for inbound/outbound traffic.
pub const DIR_UP: u64 = 0x45D9_F3B3_71A8_C629;
pub const DIR_DOWN: u64 = 0xB83A_29C7_E164_5D0F;

/// Symmetric stream transform for bridge packets; mirrored in Swift.
pub fn stir(bytes: &mut [u8], key: u64, seq: u64, dir: u64) {
    let base = key.rotate_right(19) ^ seq.wrapping_mul(DELTA) ^ dir;
    let mut word = 0u64;
    for (i, b) in bytes.iter_mut().enumerate() {
        if i % 8 == 0 {
            word = mix(base.wrapping_add((i as u64 / 8 + 1).wrapping_mul(0x9E37_79B9_7F4A_7C15)));
        }
        let lane = (word >> ((i % 8) * 8)) as u8;
        *b ^= lane.rotate_left(((i + seq as usize) & 3) as u32);
    }
}

fn fold(shards: &[u32], spice: u64) -> u64 {
    shards.iter().enumerate().fold(spice, |acc, (i, s)| {
        mix(acc.rotate_left(13) ^ ((*s as u64) << ((i % 2) * 32)) ^ (i as u64 + 1).wrapping_mul(DELTA))
    })
}

/// Save-container key.
pub fn k_store() -> u64 {
    fold(&[0x71E9_3A4C, 0xD82B_540F, 0x39C1_8E62, 0xA470_19DF, 0x5E8B_C231], 0x6F1A_9C84_E273_B50D)
}

/// Lexicon key.
pub fn k_text() -> u64 {
    fold(&[0x8B41_C92E, 0x17F3_6A80, 0xE529_4D1B, 0x4C98_73A6], 0xD182_47F9_3A6C_50E3)
}

/// Session bridge key derived from runtime entropy.
pub fn k_link(seed: u64) -> u64 {
    mix(seed ^ 0xA24B_ED79_6F13_8C55).rotate_right(17) ^ stamp(&seed.to_le_bytes(), 0x5C91_E83A_7402_BD6F)
}
