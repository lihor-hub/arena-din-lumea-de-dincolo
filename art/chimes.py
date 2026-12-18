#!/usr/bin/env python3
"""Offline procedural bell-puzzle chimes & brook/watermill ambience generator.

Synthesizes lightweight 22.05 kHz 16-bit mono WAV assets into godot/sounds/
(tone1.wav .. tone4.wav and tone_water.wav) using only the Python standard
library (zero runtime or third-party dependencies).
"""

from pathlib import Path
import math
import random
import struct

RATE = 22050
TAU = math.tau
ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "godot" / "sounds"


def write_wav(path: Path, samples: list[float], loop: bool = False) -> None:
    n = len(samples)
    pcm = bytearray(n * 2)
    pack_into = struct.pack_into
    for i, s in enumerate(samples):
        if s > 0.995:
            s = 0.995
        elif s < -0.995:
            s = -0.995
        pack_into("<h", pcm, i * 2, int(round(s * 32767.0)))

    fmt_chunk = struct.pack("<4sIHHIIHH", b"fmt ", 16, 1, 1, RATE, RATE * 2, 2, 16)
    data_chunk = struct.pack("<4sI", b"data", len(pcm)) + bytes(pcm)
    smpl_chunk = b""
    if loop and n > 1:
        sample_period = int(round(1_000_000_000 / RATE))
        smpl_body = struct.pack(
            "<9I6I",
            0, 0, sample_period, 60, 0, 0, 0, 1, 0,
            0, 0, 0, n - 1, 0, 0,
        )
        smpl_chunk = struct.pack("<4sI", b"smpl", len(smpl_body)) + smpl_body

    body = b"WAVE" + fmt_chunk + data_chunk + smpl_chunk
    header = struct.pack("<4sI", b"RIFF", len(body))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + body)


def remove_dc_and_normalize(buf: list[float], target_peak: float = 0.62) -> list[float]:
    n = len(buf)
    if n == 0:
        return buf
    mean = sum(buf) / n
    peak = 0.0
    for i in range(n):
        v = buf[i] - mean
        buf[i] = v
        av = abs(v)
        if av > peak:
            peak = av
    if peak > 1e-6:
        gain = target_peak / peak
        for i in range(n):
            buf[i] *= gain
    return buf


def add_courtyard_tail(buf: list[float], wet: float = 0.18, decay: float = 0.30) -> list[float]:
    """Subtle non-circular stone-courtyard air reflections for bells."""
    n = len(buf)
    out = buf[:]
    taps = (
        (int(0.031 * RATE), 0.28),
        (int(0.061 * RATE), 0.21),
        (int(0.107 * RATE), 0.14),
        (int(0.163 * RATE), 0.09),
    )
    for delay, gain in taps:
        g = gain * wet
        for i in range(n - delay):
            out[i + delay] += buf[i] * g

    delay = int(0.083 * RATE)
    comb = [0.0] * n
    lp = 0.0
    for i in range(n):
        prev = comb[i - delay] if i >= delay else 0.0
        lp = lp * 0.55 + prev * 0.45
        comb[i] = buf[i] + lp * decay
    g = wet * 0.42
    for i in range(n):
        out[i] += comb[i] * g
    return out


def gen_bell_tone(
    fundamental_hz: float,
    dur_s: float,
    seed: int,
    warmth: float = 1.0,
) -> list[float]:
    """Synthesize a pure, luminous cast-bronze folklore puzzle bell.

    Uses a dominant prime (1.0x) and harmonic octave (2.0x) so pitch identity
    is unmistakable in interactive puzzles, enriched with gentle bronze hum,
    fifth, delicate high shimmer, subtle twin-mode beating, and soft mallet strike.
    """
    rng = random.Random(seed)
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    # (ratio, amp, decay_rate, beat_hz, phase_offset)
    partials = (
        (0.500, 0.20 * warmth, 1.45, 0.35, 0.1),    # warm bronze hum
        (1.000, 0.78, 1.75, 0.55, 0.0),             # unmistakable prime fundamental
        (1.500, 0.14, 3.20, 0.75, 0.7),             # soft fifth bloom
        (2.000, 0.46, 2.55, 0.90, 0.3),             # clear octave ring
        (2.996, 0.16, 4.40, 1.25, 1.1),             # silvery twelfth
        (4.012, 0.11 / warmth, 6.20, 1.65, 1.8),    # luminous bronze shimmer
        (5.404, 0.05 / warmth, 9.50, 2.10, 2.4),    # brief metallic strike ping
    )

    # Soft resonant mallet click
    mallet_lp = 0.0
    mallet_bp = 0.0
    fade_tail = int(round(0.10 * RATE))
    tail_start = n - fade_tail

    for i in range(n):
        t = i * inv_rate
        s = 0.0
        for ratio, amp, dec, beat_hz, ph in partials:
            f = fundamental_hz * ratio
            if f >= RATE * 0.46:
                continue
            env = exp(-dec * t)
            s += amp * env * (
                0.68 * sin(TAU * f * t + ph)
                + 0.32 * sin(TAU * (f + beat_hz) * t + ph + 0.5)
            )

        # Gentle wooden/brass clapper transient
        w = rng.uniform(-1.0, 1.0)
        mallet_lp = mallet_lp * 0.74 + w * 0.26
        mallet_bp = mallet_bp * 0.55 + (mallet_lp - mallet_bp) * 0.45
        strike = (mallet_bp * 0.22 + 0.14 * sin(TAU * fundamental_hz * 2.4 * t)) * exp(-t / 0.0085)

        atk = min(1.0, t / 0.0038)
        sample = (s + strike) * atk
        if i >= tail_start:
            u = (n - i) / fade_tail
            sample *= u * u
        buf[i] = sample

    buf = add_courtyard_tail(buf, wet=0.16, decay=0.26)
    # Re-apply smooth end fade after reflections so tail ends cleanly at zero
    for i in range(tail_start, n):
        u = (n - i) / fade_tail
        buf[i] *= u * u
    return remove_dc_and_normalize(buf, target_peak=0.62)


def gen_water_ambience() -> list[float]:
    """Gentle seamless loop: Carpathian brook, spring droplets, breeze, and distant watermill."""
    rng = random.Random(707)
    dur_s = 6.4  # 8 gentle waterwheel paddle cycles (0.8s each) -> seamless rhythmic loop
    n = int(round(dur_s * RATE))
    fade = int(round(1.2 * RATE))
    total = n + fade
    raw = [0.0] * total

    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    exp = math.exp

    # Filter states for layered water current, high stream sparkle, and gentle brook breeze
    pink = 0.0
    y1_low = y2_low = 0.0
    y1_mid = y2_mid = 0.0
    y1_air = y2_air = 0.0
    y1_mill = y2_mill = 0.0

    for i in range(total):
        t = i * inv_rate
        white = rng.uniform(-1.0, 1.0)
        pink = pink * 0.89 + white * 0.11

        # 1. Soft mountain breeze / spring bed (~300..440 Hz)
        f_low = 355.0 + 68.0 * sin(TAU * t / dur_s + 0.3)
        r_low = 0.945
        bp_low = (1.0 - r_low) * pink + 2.0 * r_low * cos(TAU * f_low * inv_rate) * y1_low - (r_low * r_low) * y2_low
        y2_low, y1_low = y1_low, bp_low

        # 2. Steady rippling brook current (~780..1260 Hz)
        f_mid = 980.0 + 210.0 * sin(TAU * 2.0 * t / dur_s + 1.1) + 95.0 * sin(TAU * 5.0 * t / dur_s)
        r_mid = 0.89
        bp_mid = (1.0 - r_mid) * white + 2.0 * r_mid * cos(TAU * f_mid * inv_rate) * y1_mid - (r_mid * r_mid) * y2_mid
        y2_mid, y1_mid = y1_mid, bp_mid

        # 3. Delicate airy spray / spring mist (~2100..2950 Hz)
        f_air = 2480.0 + 380.0 * sin(TAU * 3.0 * t / dur_s + 2.2)
        r_air = 0.84
        bp_air = (1.0 - r_air) * white + 2.0 * r_air * cos(TAU * f_air * inv_rate) * y1_air - (r_air * r_air) * y2_air
        y2_air, y1_air = y1_air, bp_air

        # 4. Distant wooden watermill wheel cadence (8 soft paddle washes per 6.4s)
        wheel_phase = (t / 0.8) % 1.0
        # Soft scoop + splash envelope per paddle
        paddle = exp(-((wheel_phase - 0.22) ** 2) / 0.016) * 0.65 + exp(-((wheel_phase - 0.56) ** 2) / 0.045) * 0.35
        f_mill = 215.0 + 95.0 * paddle
        r_mill = 0.92
        bp_mill = (1.0 - r_mill) * pink + 2.0 * r_mill * cos(TAU * f_mill * inv_rate) * y1_mill - (r_mill * r_mill) * y2_mill
        y2_mill, y1_mill = y1_mill, bp_mill

        swell = 0.86 + 0.14 * sin(TAU * t / dur_s)
        raw[i] = (
            bp_low * 0.88
            + bp_mid * 0.56
            + bp_air * 0.24
            + bp_mill * (0.28 + 0.52 * paddle)
        ) * swell

    # Seamless equal-power circular crossfade
    buf = raw[:n]
    for i in range(fade):
        u = i / fade
        w_head = sin(u * math.pi * 0.5)
        w_tail = cos(u * math.pi * 0.5)
        buf[i] = buf[i] * w_head + raw[n + i] * w_tail

    # 5. Layer organic spring/pebble water droplets (circularly wrapped -> zero seam click)
    drop_count = 36
    for _ in range(drop_count):
        start_i = rng.randrange(0, n)
        d_dur = rng.uniform(0.016, 0.036)
        d_len = int(round(d_dur * RATE))
        f0 = rng.uniform(540.0, 1480.0)
        sweep = rng.uniform(1.45, 2.05)
        amp = rng.uniform(0.018, 0.048)
        phase = 0.0
        for j in range(d_len):
            u = j / d_len
            # Minnaert bubble upward chirp
            f = f0 * (1.0 + (sweep - 1.0) * (u * u))
            phase += TAU * f * inv_rate
            env = sin(math.pi * u) * exp(-2.2 * u)
            buf[(start_i + j) % n] += sin(phase) * env * amp

    return remove_dc_and_normalize(buf, target_peak=0.38)


# D Dorian / Romanian folk pentatonic puzzle bells: D4 -> F4 -> A4 -> D5
ASSETS = (
    ("tone1.wav", lambda: gen_bell_tone(293.66, 1.55, 801, warmth=1.18), False),
    ("tone2.wav", lambda: gen_bell_tone(349.23, 1.42, 802, warmth=1.05), False),
    ("tone3.wav", lambda: gen_bell_tone(440.00, 1.32, 803, warmth=0.95), False),
    ("tone4.wav", lambda: gen_bell_tone(587.33, 1.22, 804, warmth=0.82), False),
    ("tone_water.wav", gen_water_ambience, True),
)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    total_bytes = 0
    for filename, builder, loop in ASSETS:
        samples = builder()
        path = OUT_DIR / filename
        write_wav(path, samples, loop=loop)
        size = path.stat().st_size
        total_bytes += size
        seam = abs(samples[0] - samples[-1]) if loop and samples else 0.0
        print(
            f"wrote {path.relative_to(ROOT)} "
            f"({len(samples)/RATE:.2f}s, {size/1024:.1f} KiB, loop={loop}, seam={seam:.4f})"
        )
    print(f"total: {total_bytes/1024:.1f} KiB across {len(ASSETS)} files")


if __name__ == "__main__":
    main()
