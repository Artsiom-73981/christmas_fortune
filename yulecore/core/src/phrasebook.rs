//! Encrypted lexicon table unpacked in memory at startup (Little-Endian layout).

use crate::phrasebook_data::INK;
use crate::seal::{k_text, uncase};

pub struct Phrasebook {
    text: Vec<u8>,
    marks: Vec<(usize, usize)>,
}

impl Phrasebook {
    pub fn open() -> Self {
        let text = uncase(INK, k_text()).unwrap_or_default();
        let mut marks = Vec::new();
        if text.len() >= 2 {
            let count = u16::from_le_bytes([text[0], text[1]]) as usize;
            let mut at = 2;
            for _ in 0..count {
                if at + 2 > text.len() {
                    break;
                }
                let n = u16::from_le_bytes([text[at], text[at + 1]]) as usize;
                at += 2;
                let end = (at + n).min(text.len());
                marks.push((at, end));
                at = end;
            }
        }
        Phrasebook { text, marks }
    }

    pub fn entry(&self, index: u16) -> &[u8] {
        match self.marks.get(index as usize) {
            Some(&(a, b)) => &self.text[a..b],
            None => &[],
        }
    }

    pub fn len(&self) -> usize {
        self.marks.len()
    }
}
