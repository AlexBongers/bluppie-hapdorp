"""Generate charming Nintendo/Kirby-inspired procedural WAV audio effects and cozy village music."""
import math
import os
import random
import struct
import wave

OUT_DIR = "/home/exl999/.gemini/antigravity/scratch/bluppie-hapdorp/godot/assets/audio"
SR = 44100
os.makedirs(OUT_DIR, exist_ok=True)


def save_wav(filename: str, samples: list[float], sample_rate: int = SR):
    path = os.path.join(OUT_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / peak if peak > 0.88 else 1.0
    raw = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        raw += struct.pack("<h", int(v * 32767))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(raw))
    print(f"[WAV] {filename} ({len(samples)/sample_rate:.2f}s)")


def make_inhale_loop():
    """Seamlessly looping soft swirling wind vacuum whoosh (2.0s)."""
    dur = 2.0
    n = int(SR * dur)
    rng = random.Random(42)
    # Periodic pink-ish filtered noise + gentle swirling tonal wind
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    # Smooth two-pass circular lowpass / bandpass filter so start == end seamlessly
    buf = list(raw)
    for _ in range(3):
        nxt = [0.0] * n
        for i in range(n):
            nxt[i] = 0.25 * buf[(i - 1) % n] + 0.50 * buf[i] + 0.25 * buf[(i + 1) % n]
        buf = nxt

    out = []
    for i in range(n):
        t = i / SR
        lfo = 0.65 + 0.35 * math.sin(2.0 * math.pi * 2.0 * t)
        swirl = 0.14 * math.sin(2.0 * math.pi * (210.0 * t + 6.0 * math.sin(2.0 * math.pi * 1.5 * t)))
        swirl += 0.08 * math.sin(2.0 * math.pi * (330.0 * t + 4.0 * math.cos(2.0 * math.pi * 1.0 * t)))
        out.append((buf[i] * 0.72 * lfo + swirl * lfo) * 0.65)
    save_wav("inhale_loop.wav", out)


def make_gulp(big: bool = False):
    """Satisfying Kirby-style juicy pop-gulp sound."""
    dur = 0.42 if big else 0.24
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        if big:
            # Deep chomp sweep + sparkling high chime
            freq = 160.0 + 380.0 * (p ** 0.7) if p < 0.45 else 420.0 + 240.0 * math.sin(p * 12.0) * (1.0 - p)
            env = math.sin(min(1.0, p * 6.0) * math.pi * 0.5) * ((1.0 - p) ** 1.3)
            phase += 2.0 * math.pi * freq / SR
            chime = 0.35 * math.sin(2.0 * math.pi * 659.25 * t) * math.exp(-t * 9.0) if t > 0.08 else 0.0
            chime += 0.28 * math.sin(2.0 * math.pi * 880.0 * t) * math.exp(-t * 8.0) if t > 0.12 else 0.0
            s = (math.sin(phase) * 0.8 + 0.25 * math.sin(phase * 2.0)) * env + chime
        else:
            freq = 280.0 + 540.0 * (p ** 0.65)
            env = math.sin(min(1.0, p * 8.0) * math.pi * 0.5) * ((1.0 - p) ** 1.5)
            phase += 2.0 * math.pi * freq / SR
            s = (math.sin(phase) + 0.22 * math.sin(phase * 2.0)) * env
        out.append(s * 0.8)
    save_wav("gulp_big.wav" if big else "gulp.wav", out)


def make_jump():
    dur = 0.22
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        freq = 250.0 + 480.0 * (1.0 - (1.0 - p) ** 2)
        env = math.sin(min(1.0, p * 9.0) * math.pi * 0.5) * ((1.0 - p) ** 1.6)
        phase += 2.0 * math.pi * freq / SR
        out.append((math.sin(phase) * 0.85 + 0.15 * math.sin(phase * 2.0)) * env * 0.72)
    save_wav("jump.wav", out)


def make_flutter():
    dur = 0.16
    n = int(SR * dur)
    rng = random.Random(7)
    out = []
    phase = 0.0
    prev = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        env = math.sin(p * math.pi) ** 1.2
        freq = 390.0 + 180.0 * p
        phase += 2.0 * math.pi * freq / SR
        noise = 0.6 * prev + 0.4 * rng.uniform(-1.0, 1.0)
        prev = noise
        out.append((math.sin(phase) * 0.45 + noise * 0.35) * env * 0.65)
    save_wav("flutter.wav", out)


def make_spit():
    dur = 0.26
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        # Quick punchy descending-then-pop *PTOEW!*
        freq = 640.0 * math.exp(-p * 2.8) + 190.0
        env = math.sin(min(1.0, p * 14.0) * math.pi * 0.5) * ((1.0 - p) ** 1.4)
        phase += 2.0 * math.pi * freq / SR
        out.append((math.sin(phase) * 0.8 + 0.3 * math.sin(phase * 1.5)) * env * 0.82)
    save_wav("spit.wav", out)


def make_note_samples(freq: float, dur: float, amp: float = 0.6):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        attack = min(1.0, t / 0.012)
        decay = math.exp(-t * 5.2)
        s = (
            math.sin(2.0 * math.pi * freq * t)
            + 0.35 * math.sin(2.0 * math.pi * freq * 2.0 * t) * math.exp(-t * 8.0)
            + 0.15 * math.sin(2.0 * math.pi * freq * 3.0 * t) * math.exp(-t * 14.0)
        )
        out.append(s * attack * decay * amp)
    return out


def make_tier_up():
    notes = [(523.25, 0.0, 0.22), (659.25, 0.11, 0.22), (783.99, 0.22, 0.24), (1046.50, 0.34, 0.52)]
    dur = 0.92
    out = [0.0] * int(SR * dur)
    for freq, start, ndur in notes:
        ns = make_note_samples(freq, ndur, 0.55)
        st = int(start * SR)
        for j, v in enumerate(ns):
            if st + j < len(out):
                out[st + j] += v
    save_wav("tier_up.wav", out)


def make_victory():
    notes = [
        (523.25, 0.00, 0.18), (659.25, 0.13, 0.18), (783.99, 0.26, 0.18),
        (1046.50, 0.39, 0.30), (783.99, 0.62, 0.16), (1046.50, 0.78, 0.75),
        (659.25, 0.78, 0.75), (523.25, 0.78, 0.75),
    ]
    dur = 1.65
    out = [0.0] * int(SR * dur)
    for freq, start, ndur in notes:
        ns = make_note_samples(freq, ndur, 0.42)
        st = int(start * SR)
        for j, v in enumerate(ns):
            if st + j < len(out):
                out[st + j] += v
    save_wav("victory.wav", out)


def make_hole_fall():
    """Cartoon descending slide whistle + resonant abyssal plop!"""
    dur = 0.68
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        if t < 0.44:
            wp = t / 0.44
            freq = 920.0 * ((240.0 / 920.0) ** (wp ** 1.15))
            env = math.sin(min(1.0, wp * 10.0) * math.pi * 0.5) * (1.0 - wp * 0.35)
            phase += 2.0 * math.pi * freq / SR
            s = math.sin(phase) * env * 0.55
        else:
            pt = t - 0.44
            pp = pt / 0.24
            freq = 120.0 + 340.0 * math.exp(-pt * 14.0) * math.sin(pt * 40.0)
            freq = max(90.0, 190.0 + 180.0 * pp)
            phase += 2.0 * math.pi * freq / SR
            env = math.exp(-pt * 13.0)
            s = (math.sin(phase) + 0.3 * math.sin(phase * 2.0)) * env * 0.85
        out.append(s)
    save_wav("hole_fall.wav", out)


def make_hole_launch():
    """Playful bouncy spring cannon *BOIOIOING!* shooting Bluppie back out of Het Gat!"""
    dur = 0.55
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        wobble = 1.0 + 0.16 * math.sin(2.0 * math.pi * 16.0 * t)
        freq = (180.0 + 620.0 * (p ** 0.7)) * wobble
        env = math.sin(min(1.0, p * 12.0) * math.pi * 0.5) * ((1.0 - p) ** 1.2)
        phase += 2.0 * math.pi * freq / SR
        out.append((math.sin(phase) * 0.8 + 0.25 * math.sin(phase * 2.0)) * env * 0.82)
    save_wav("hole_launch.wav", out)


def make_village_music():
    """Sunny, cheerful 8-bar cozy storybook marimba + warm bass loop (12.8s at 150 BPM)."""
    bpm = 150.0
    beat = 60.0 / bpm  # 0.4s per beat
    total_beats = 32   # 8 bars of 4/4 -> 12.8s seamless loop!
    dur = total_beats * beat
    n = int(SR * dur)
    out = [0.0] * n

    # C major / G major playful Kirby-town melody (beat_pos, freq, dur_beats)
    N = {
        "C3": 130.81, "F3": 174.61, "G3": 196.00, "A3": 220.00,
        "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.00, "A4": 440.00, "B4": 493.88,
        "C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.00,
    }
    melody = [
        # Bar 1-2 (C -> G)
        (0.0, "E5", 0.5), (0.5, "G5", 0.5), (1.0, "E5", 0.5), (1.5, "C5", 0.5),
        (2.0, "D5", 1.0), (3.0, "E5", 0.5), (3.5, "C5", 0.5),
        (4.0, "D5", 0.5), (4.5, "G5", 0.5), (5.0, "F5", 0.5), (5.5, "D5", 0.5),
        (6.0, "E5", 1.5),
        # Bar 3-4 (F -> C -> G)
        (8.0, "A5", 0.5), (8.5, "G5", 0.5), (9.0, "F5", 0.5), (9.5, "E5", 0.5),
        (10.0, "D5", 0.5), (10.5, "E5", 0.5), (11.0, "C5", 1.0),
        (12.0, "D5", 0.5), (12.5, "E5", 0.5), (13.0, "F5", 0.5), (13.5, "E5", 0.5),
        (14.0, "D5", 1.5),
        # Bar 5-6 (C -> Am)
        (16.0, "C5", 0.5), (16.5, "E5", 0.5), (17.0, "G5", 1.0),
        (18.0, "A5", 0.5), (18.5, "G5", 0.5), (19.0, "E5", 1.0),
        (20.0, "F5", 0.5), (20.5, "E5", 0.5), (21.0, "D5", 0.5), (21.5, "C5", 0.5),
        (22.0, "E5", 1.5),
        # Bar 7-8 (F -> G -> C)
        (24.0, "F5", 0.5), (24.5, "A5", 0.5), (25.0, "G5", 0.5), (25.5, "F5", 0.5),
        (26.0, "E5", 0.5), (26.5, "G5", 0.5), (27.0, "D5", 0.5), (27.5, "E5", 0.5),
        (28.0, "C5", 1.0), (29.0, "E5", 0.5), (29.5, "G5", 0.5),
        (30.0, "C5", 1.5),
    ]
    bass_prog = [
        (0, "C3"), (2, "G3"), (4, "G3"), (6, "C3"),
        (8, "F3"), (10, "C3"), (12, "F3"), (14, "G3"),
        (16, "C3"), (18, "A3"), (20, "F3"), (22, "C3"),
        (24, "F3"), (26, "G3"), (28, "C3"), (30, "G3"),
    ]

    for bpos, name, bdur in melody:
        freq = N[name]
        st = int(bpos * beat * SR)
        ns = make_note_samples(freq, bdur * beat + 0.14, amp=0.30)
        for j, v in enumerate(ns):
            out[(st + j) % n] += v

    for bpos, name in bass_prog:
        freq = N[name]
        st = int(bpos * beat * SR)
        bdur = 1.6 * beat
        ln = int(SR * bdur)
        for j in range(ln):
            t = j / SR
            env = min(1.0, t / 0.02) * math.exp(-t * 3.8)
            v = (math.sin(2.0 * math.pi * freq * t) + 0.25 * math.sin(2.0 * math.pi * freq * 2.0 * t)) * env * 0.24
            out[(st + j) % n] += v

    save_wav("village_music.wav", out)


if __name__ == "__main__":
    make_inhale_loop()
    make_gulp(False)
    make_gulp(True)
    make_jump()
    make_flutter()
    make_spit()
    make_tier_up()
    make_victory()
    make_hole_fall()
    make_hole_launch()
    make_village_music()
