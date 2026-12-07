#!/usr/bin/env python3
"""Synthesises festive sound effects and a holiday chime music loop so Christmas
Fortune ships with original offline audio. Writes 22 kHz mono WAVs into
ChristmasFortune/App/Audio and converts the music loop to AAC (m4a).
"""
import math
import os
import random
import struct
import subprocess
import wave

RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "ChristmasFortune", "App", "Audio")


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def tone(freq, length, volume=0.5, attack=0.005, decay=None, shape="sine", bend=0.0):
    count = int(RATE * length)
    decay = decay if decay is not None else length
    out = []
    phase = 0.0
    for i in range(count):
        t = i / RATE
        f = freq * (1 + bend * t / max(length, 1e-6))
        phase += 2 * math.pi * f / RATE
        if shape == "sine":
            v = math.sin(phase) + 0.3 * math.sin(2 * phase) + 0.12 * math.sin(3 * phase)
        elif shape == "square":
            v = 0.55 if math.sin(phase) >= 0 else -0.55
        else:
            v = 2 * (phase / (2 * math.pi) % 1) - 1
        env = min(1.0, t / attack) * math.exp(-t * 4.0 / decay)
        out.append(v * env * volume)
    return out


def mix(*tracks):
    size = max(len(t) for t in tracks)
    out = [0.0] * size
    for track in tracks:
        for i, v in enumerate(track):
            out[i] += v
    return out


def place(base, track, at):
    start = int(at * RATE)
    need = start + len(track)
    if len(base) < need:
        base.extend([0.0] * (need - len(base)))
    for i, v in enumerate(track):
        base[start + i] += v
    return base


def noise(length, volume=0.3, decay=0.05):
    rng = random.Random(12)
    count = int(RATE * length)
    return [(rng.random() * 2 - 1) * volume * math.exp(-i / RATE / decay) for i in range(count)]


def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.89 / peak if peak > 0.89 else 1.0
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in samples))
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    save("cf_click", mix(tone(1560, 0.06, 0.5, decay=0.03), noise(0.02, 0.14, 0.005)))
    spin = []
    for k in range(10):
        place(spin, tone(760 + 50 * (k % 3), 0.04, 0.25, decay=0.02, shape="sine"), k * 0.05)
    save("cf_spin", spin)
    save("cf_stop", mix(tone(210, 0.12, 0.7, decay=0.06), noise(0.05, 0.22, 0.01)))
    win = []
    for k, n in enumerate([72, 76, 79, 84]):
        place(win, tone(note(n), 0.32, 0.36, decay=0.26), k * 0.07)
    save("cf_win", win)
    big = []
    for k, n in enumerate([60, 64, 67, 72, 76, 79, 84, 88, 91]):
        place(big, tone(note(n), 0.5, 0.32, decay=0.42), k * 0.075)
    place(big, mix(tone(note(72), 1.3, 0.25, decay=1.1), tone(note(76), 1.3, 0.2, decay=1.1), tone(note(79), 1.3, 0.2, decay=1.1)), 0.68)
    save("cf_big", big)
    coin = mix(tone(note(88), 0.18, 0.35, decay=0.12), tone(note(95), 0.25, 0.28, decay=0.18))
    save("cf_coin", place([0.0] * int(RATE * 0.04), coin, 0.0))
    bonus = []
    for k, n in enumerate([67, 71, 74, 79, 76, 79, 83, 86]):
        place(bonus, tone(note(n), 0.24, 0.35, decay=0.22), k * 0.085)
    save("cf_bonus", bonus)
    save("cf_tick", tone(2350, 0.03, 0.35, decay=0.012))
    save("cf_lose", mix(tone(note(64), 0.5, 0.35, decay=0.4, bend=-0.25), tone(note(60), 0.6, 0.25, decay=0.5, bend=-0.2)))

    # Festive celesta / music-box loop in C major / A minor
    beat = 0.35
    chords = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]
    melody = [72, 71, 69, 67, 69, 71, 72, 67, 76, 74, 72, 71, 69, 71, 72, 72]
    music = []
    for bar in range(8):
        chord = chords[bar % 4]
        t0 = bar * beat * 4
        place(music, tone(note(chord[0] - 12), beat * 4, 0.20, attack=0.02, decay=beat * 4), t0)
        for step in range(8):
            n = chord[step % 3] + (12 if step >= 4 else 0)
            place(music, tone(note(n), beat * 0.85, 0.10, attack=0.01, decay=beat * 0.75), t0 + step * beat / 2)
        m_note = melody[(bar * 2) % len(melody)]
        place(music, tone(note(m_note), beat * 1.6, 0.11, attack=0.01, decay=beat * 1.4), t0)
        m_note2 = melody[(bar * 2 + 1) % len(melody)]
        place(music, tone(note(m_note2), beat * 1.6, 0.11, attack=0.01, decay=beat * 1.4), t0 + beat * 2)
    total = int(8 * beat * 4 * RATE)
    music = music[:total] + [0.0] * max(0, total - len(music))
    save("cf_music", music)
    raw = os.path.join(OUT, "cf_music_raw.wav")
    if os.path.exists(raw):
        os.remove(raw)
    print("audio written to", OUT)


if __name__ == "__main__":
    main()
