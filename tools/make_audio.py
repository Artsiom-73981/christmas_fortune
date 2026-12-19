#!/usr/bin/env python3
"""Synthesises 44.1 kHz festive sleigh-bell and celesta audio for Christmas Fortune.
Writes unique yule_*.wav files into ChristmasFortune/App/Audio.
"""
import math
import os
import random
import shutil
import struct
import wave

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "ChristmasFortune", "App", "Audio")


def note(n):
    return 440.0 * (2.0 ** ((n - 69) / 12.0))


def celesta(freq, length, volume=0.48, attack=0.004, decay=None, bend=0.0):
    count = int(RATE * length)
    decay = decay if decay is not None else length
    out = []
    phase = 0.0
    for i in range(count):
        t = i / RATE
        f = freq * (1.0 + bend * t / max(length, 1e-6))
        phase += 2.0 * math.pi * f / RATE
        bell = (
            math.sin(phase)
            + 0.38 * math.sin(2.0 * phase)
            + 0.18 * math.sin(3.0 * phase)
            + 0.09 * math.sin(5.04 * phase)
        )
        env = min(1.0, t / attack) * math.exp(-t * 4.4 / decay)
        out.append(bell * env * volume)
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


def shimmer(length, volume=0.22, decay=0.045):
    rng = random.Random(202612)
    count = int(RATE * length)
    return [
        (rng.random() * 2.0 - 1.0) * math.sin(i * 0.35) * volume * math.exp(-i / RATE / decay)
        for i in range(count)
    ]


def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.87 / peak if peak > 0.87 else 1.0
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(
            b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples)
        )
    return path


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT, exist_ok=True)

    save("yule_click", mix(celesta(1820, 0.055, 0.46, decay=0.028), shimmer(0.022, 0.12, 0.006)))

    spin = []
    for k in range(12):
        place(spin, celesta(680 + 65 * (k % 4), 0.042, 0.24, decay=0.022), k * 0.044)
    save("yule_spin", spin)

    save("yule_stop", mix(celesta(245, 0.13, 0.65, decay=0.065), shimmer(0.055, 0.18, 0.012)))

    win = []
    for k, n in enumerate([74, 78, 81, 86]):
        place(win, celesta(note(n), 0.34, 0.38, decay=0.28), k * 0.068)
    save("yule_win", win)

    big = []
    for k, n in enumerate([62, 66, 69, 74, 78, 81, 86, 90, 93]):
        place(big, celesta(note(n), 0.52, 0.33, decay=0.44), k * 0.072)
    place(
        big,
        mix(
            celesta(note(74), 1.35, 0.24, decay=1.15),
            celesta(note(78), 1.35, 0.20, decay=1.15),
            celesta(note(81), 1.35, 0.20, decay=1.15),
        ),
        0.70,
    )
    save("yule_big", big)

    coin = mix(celesta(note(90), 0.19, 0.34, decay=0.13), celesta(note(98), 0.26, 0.27, decay=0.19))
    save("yule_coin", place([0.0] * int(RATE * 0.03), coin, 0.0))

    bonus = []
    for k, n in enumerate([69, 73, 76, 81, 78, 81, 85, 88]):
        place(bonus, celesta(note(n), 0.25, 0.35, decay=0.22), k * 0.082)
    save("yule_bonus", bonus)

    save("yule_tick", celesta(2580, 0.028, 0.34, decay=0.011))
    save(
        "yule_lose",
        mix(
            celesta(note(66), 0.48, 0.34, decay=0.38, bend=-0.22),
            celesta(note(61), 0.58, 0.24, decay=0.48, bend=-0.18),
        ),
    )

    # D-major / B-minor winter sleigh-bell & celesta carol loop
    beat = 0.33
    chords = [[62, 66, 69], [59, 62, 66], [55, 59, 62], [57, 61, 64]]
    melody = [74, 73, 71, 69, 71, 73, 74, 69, 78, 76, 74, 73, 71, 73, 74, 74]
    music = []
    for bar in range(8):
        chord = chords[bar % 4]
        t0 = bar * beat * 4
        place(music, celesta(note(chord[0] - 12), beat * 4, 0.19, attack=0.018, decay=beat * 4), t0)
        for step in range(8):
            n = chord[step % 3] + (12 if step >= 4 else 0)
            place(music, celesta(note(n), beat * 0.82, 0.095, attack=0.008, decay=beat * 0.72), t0 + step * beat / 2)
        m1 = melody[(bar * 2) % len(melody)]
        place(music, celesta(note(m1), beat * 1.55, 0.11, attack=0.008, decay=beat * 1.35), t0)
        m2 = melody[(bar * 2 + 1) % len(melody)]
        place(music, celesta(note(m2), beat * 1.55, 0.11, attack=0.008, decay=beat * 1.35), t0 + beat * 2)
    total = int(8 * beat * 4 * RATE)
    music = music[:total] + [0.0] * max(0, total - len(music))
    save("yule_music", music)
    print("44.1 kHz yule audio written to", OUT)


if __name__ == "__main__":
    main()
