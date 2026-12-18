#!/usr/bin/env python3
"""Offline procedural Sânziene prologue dance music & omen cue generator.

Synthesizes lightweight 22.05 kHz 16-bit mono WAV assets into godot/sounds/
using only the Python standard library (zero runtime or third-party deps):

  - sanziene_feast.wav : 25.000s exact seamless D-Dorian Romanian village
                         dance loop (fiddle / cobza / pan flute / tobă).
  - sanziene_omen.wav  : 7.000s exact dramatic omen cue:
                           0.00s       Toll 1 (great village bronze bell)
                           1.45s       Toll 2 (heavier bronze bell, choked by 2.88s)
                           2.90s-3.60s Missing 3rd toll (0.70s beat of silence)
                           3.60s-5.12s Startled village watchdogs barking
                           3.75s-6.86s Supernatural time-reversed brook/water cue
                                       (swells on brook cut 3.75s, phantom shimmer 5.55s,
                                       crests at 6.68s, vacuum-cuts to 0.0 at 6.86s)
                           6.86s-7.00s Dead silence (zero residual audio tail)
"""

from pathlib import Path
import math
import random
import struct

RATE = 22050
TAU = math.tau
ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "godot" / "sounds"

# Exact timing constants exported for verification & visual synchronization.
FEAST_BEAT_S = 0.390625   # 153.6 BPM lively Hora de Sânziene
FEAST_BEATS = 64          # 16 bars of 4/4 -> exact 25.000s seamless loop
FEAST_DUR_S = FEAST_BEATS * FEAST_BEAT_S

OMEN_DUR_S = 7.000
OMEN_TIMING = {
    "toll_1_s": 0.00,
    "toll_2_s": 1.45,
    "toll_2_choke_end_s": 2.88,
    "silence_beat_start_s": 2.90,
    "silence_beat_end_s": 3.60,
    "dogs_start_s": 3.60,
    "dogs_end_s": 5.12,
    "reverse_water_start_s": 3.75,
    "reverse_water_solo_s": 5.12,
    "phantom_swell_s": 5.55,
    "reverse_water_peak_s": 6.68,
    "reverse_water_cut_s": 6.86,
    "total_dur_s": OMEN_DUR_S,
}


def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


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


def peak_normalize(buf: list[float], target_peak: float = 0.70) -> list[float]:
    """Peak-normalize without shifting silent regions off exact 0.0."""
    peak = max((abs(v) for v in buf), default=0.0)
    if peak > 1e-6:
        gain = target_peak / peak
        for i in range(len(buf)):
            buf[i] *= gain
    return buf


def soft_limit(buf: list[float], drive: float = 1.15) -> list[float]:
    tanh = math.tanh
    inv = 1.0 / tanh(drive) if drive > 0.0 else 1.0
    for i, v in enumerate(buf):
        buf[i] = tanh(v * drive) * inv
    return buf


def add_space(buf: list[float], wet: float = 0.24, decay: float = 0.38, circular: bool = True) -> list[float]:
    """Warm Midsummer village courtyard reflections with optional circular loop wrap."""
    n = len(buf)
    out = buf[:]
    taps = (
        (int(0.031 * RATE), 0.24),
        (int(0.059 * RATE), 0.18),
        (int(0.097 * RATE), 0.14),
        (int(0.151 * RATE), 0.09),
    )
    for delay, gain in taps:
        g = gain * wet
        if circular:
            for i in range(n):
                out[(i + delay) % n] += buf[i] * g
        else:
            for i in range(n - delay):
                out[i + delay] += buf[i] * g

    for delay, fb in ((int(0.079 * RATE), decay), (int(0.119 * RATE), decay * 0.90)):
        comb = [0.0] * n
        lp = 0.0
        passes = 2 if circular else 1
        for _ in range(passes):
            for i in range(n):
                prev = comb[(i - delay) % n] if (circular or i >= delay) else 0.0
                lp = lp * 0.50 + prev * 0.50
                comb[i] = buf[i] + lp * fb
        g = wet * 0.42
        for i in range(n):
            out[i] += comb[i] * g
    return out


# ---------------------------------------------------------------------------
# Instrument synthesizers for Sânziene village dance
# ---------------------------------------------------------------------------

def _violin_harmonic_weights(base_hz: float) -> list[tuple[int, float]]:
    """Warm wooden violin body resonance curve across harmonics 1..8."""
    weights: list[tuple[int, float]] = []
    exp = math.exp
    nyquist = RATE * 0.44
    for k in range(1, 9):
        f = base_hz * k
        if f >= nyquist:
            break
        air = 0.34 * exp(-((f - 285.0) / 140.0) ** 2)
        wood = 0.48 * exp(-((f - 540.0) / 240.0) ** 2)
        bridge = 0.42 * exp(-((f - 2450.0) / 920.0) ** 2)
        rolloff = 1.0 / (1.0 + (f / 4200.0) ** 2)
        w = (1.0 / (k ** 1.08)) * (0.72 + air + wood + bridge) * rolloff
        weights.append((k, w))
    return weights


def add_fiddle(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    scoop_cents: float = -28.0,
    vib_hz: float = 5.6,
    vib_cents: float = 15.0,
    rosin: float = 0.045,
    circular: bool = True,
) -> None:
    """Warm rustic Romanian village fiddle (vioară) with bow bite and wood resonance."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    rel = min(0.085, max(0.045, dur_s * 0.32))
    length = int(round((dur_s + rel) * RATE))
    base_hz = midi_hz(midi)
    harmonics = _violin_harmonic_weights(base_hz)

    phase = rng.uniform(0.0, TAU)
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    bp_y1 = 0.0
    bp_y2 = 0.0
    r = 0.84
    a1 = -2.0 * r * math.cos(TAU * 2550.0 * inv_rate)
    a2 = r * r

    atk = min(0.028, dur_s * 0.22)
    for i in range(length):
        t = i * inv_rate
        if t < atk:
            u = t / atk
            env = u * u * (3.0 - 2.0 * u)
        elif t < dur_s:
            u = (t - atk) / max(0.02, dur_s - atk)
            env = 0.90 + 0.12 * sin(math.pi * u)
        else:
            u = (t - dur_s) / rel
            env = max(0.0, (1.0 - u) * (1.0 - u)) * 0.90

        scoop = scoop_cents * exp(-t / 0.028)
        vib_env = 1.0 - exp(-max(0.0, t - 0.075) / 0.11)
        vib = vib_cents * vib_env * sin(TAU * vib_hz * t)
        hz = base_hz * (2.0 ** ((scoop + vib) / 1200.0))
        phase += TAU * hz * inv_rate
        if phase > TAU:
            phase -= TAU

        tone = 0.0
        for k, w in harmonics:
            tone += w * sin(k * phase)

        white = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * white - a1 * bp_y1 - a2 * bp_y2
        bp_y2 = bp_y1
        bp_y1 = bp
        bow_noise = bp * rosin * (0.42 + 1.55 * exp(-t / 0.026))

        sample = (tone * 0.56 + bow_noise) * env * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_nai(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    breath: float = 0.072,
    scoop_cents: float = -22.0,
    vib_hz: float = 5.9,
    vib_cents: float = 12.0,
    circular: bool = True,
) -> None:
    """Bright airy Romanian pan flute (nai): closed-cane odd harmonics + crisp lip chiff."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    rel = min(0.095, max(0.045, dur_s * 0.35))
    length = int(round((dur_s + rel) * RATE))
    base_hz = midi_hz(midi)
    phase = rng.uniform(0.0, TAU)

    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    bp_y1 = 0.0
    bp_y2 = 0.0
    f_air = min(RATE * 0.42, base_hz * 2.15)
    r = 0.86
    a1 = -2.0 * r * math.cos(TAU * f_air * inv_rate)
    a2 = r * r

    atk = min(0.024, dur_s * 0.24)
    nyq = RATE * 0.45
    has_h3 = base_hz * 3.0 < nyq
    has_h5 = base_hz * 5.0 < nyq

    for i in range(length):
        t = i * inv_rate
        if t < atk:
            u = t / atk
            env = u * u * (3.0 - 2.0 * u)
        elif t < dur_s:
            u = (t - atk) / max(0.02, dur_s - atk)
            env = 0.88 + 0.14 * sin(math.pi * u)
        else:
            u = (t - dur_s) / rel
            env = max(0.0, (1.0 - u) * (1.0 - u)) * 0.88

        scoop = scoop_cents * exp(-t / 0.022)
        vib_env = 1.0 - exp(-max(0.0, t - 0.065) / 0.10)
        vib = vib_cents * vib_env * sin(TAU * vib_hz * t)
        hz = base_hz * (2.0 ** ((scoop + vib) / 1200.0))
        phase += TAU * hz * inv_rate
        if phase > TAU:
            phase -= TAU

        tone = sin(phase) + 0.11 * sin(2.0 * phase)
        if has_h3:
            tone += 0.21 * sin(3.0 * phase)
        if has_h5:
            tone += 0.055 * sin(5.0 * phase)

        white = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * white - a1 * bp_y1 - a2 * bp_y2
        bp_y2 = bp_y1
        bp_y1 = bp
        chiff = bp * breath * (0.48 + 1.85 * exp(-t / 0.030))

        sample = (tone * 0.72 + chiff) * env * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_nai_gliss(
    buf: list[float],
    start_s: float,
    notes: tuple[float, ...],
    step_s: float,
    amp: float,
    rng: random.Random,
    circular: bool = True,
) -> None:
    """Quick breathy Romanian nai cane-run (tirată) ornament."""
    for idx, m in enumerate(notes):
        t = start_s + idx * step_s
        scale = 0.62 + 0.38 * (idx / max(1, len(notes) - 1))
        add_nai(
            buf, t, step_s * 1.45, m, amp * scale, rng,
            breath=0.105, scoop_cents=-10.0, vib_cents=4.0, circular=circular,
        )


def add_cobza(
    buf: list[float],
    start_s: float,
    midi: float,
    amp: float,
    dur_s: float,
    rng: random.Random,
    brightness: float = 0.56,
    damping: float = 0.990,
    circular: bool = True,
) -> None:
    """Karplus-Strong plucked wooden Romanian cobza string."""
    n = len(buf)
    hz = midi_hz(midi)
    period = max(8, int(round(RATE / hz)))
    length = int(round(dur_s * RATE))
    start_i = int(round(start_s * RATE))

    ring = [0.0] * period
    lp = 0.0
    for k in range(period):
        raw = rng.uniform(-1.0, 1.0)
        lp = lp * (1.0 - brightness) + raw * brightness
        ring[k] = lp + 0.34 * math.sin(TAU * k / period)
    mean = sum(ring) / period
    for k in range(period):
        ring[k] -= mean

    body = 0.0
    prev_out = 0.0
    p = 0
    atk_samples = 48
    inv_len = 1.0 / max(1, length)
    for i in range(length):
        cur = ring[p]
        nxt = ring[(p + 1) % period]
        ring[p] = (cur * 0.56 + nxt * 0.44) * damping
        p = (p + 1) % period

        body = body * 0.86 + cur * 0.14
        out = cur * 0.66 + body * 0.54 - prev_out * 0.06
        prev_out = cur
        if i < atk_samples:
            out *= i / atk_samples
        u = i * inv_len
        if u > 0.84:
            out *= (1.0 - u) / 0.16

        sample = out * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_cobza_chord(
    buf: list[float],
    start_s: float,
    notes: tuple[float, ...],
    amp: float,
    dur_s: float,
    rng: random.Random,
    strum_s: float = 0.011,
    brightness: float = 0.56,
    damping: float = 0.989,
    circular: bool = True,
) -> None:
    scale = amp / max(1.0, math.sqrt(len(notes)))
    for idx, m in enumerate(notes):
        add_cobza(
            buf,
            start_s + idx * strum_s,
            m,
            scale * (1.0 - 0.06 * idx),
            dur_s,
            rng,
            brightness=brightness,
            damping=damping,
            circular=circular,
        )


def add_toba(
    buf: list[float],
    start_s: float,
    amp: float,
    rng: random.Random,
    low_hz: float = 58.0,
    circular: bool = True,
) -> None:
    """Warm village goatskin frame drum (tobă) dance pulse."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(0.24 * RATE))
    phase = 0.0
    skin_lp = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(length):
        t = i * inv_rate
        hz = low_hz + 42.0 * exp(-t / 0.020)
        phase += TAU * hz * inv_rate
        body = sin(phase) * exp(-t / 0.088)
        skin_lp = skin_lp * 0.70 + rng.uniform(-1.0, 1.0) * 0.30
        hit = skin_lp * exp(-t / 0.014) * 0.30
        atk = min(1.0, t / 0.0035)
        sample = (body + hit) * atk * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


# ---------------------------------------------------------------------------
# 1. Playable Prologue Music: Hora de Sânziene (25.000s seamless D-Dorian loop)
# ---------------------------------------------------------------------------

def gen_sanziene_feast() -> list[float]:
    """Warm festive Romanian village fiddle / cobza / pan flute D-Dorian dance loop."""
    rng = random.Random(2406)  # June 24 — Sânziene
    beat = FEAST_BEAT_S
    n = int(round(FEAST_DUR_S * RATE))  # Exact 551,250 samples (25.000s)
    buf = [0.0] * n

    # 16-bar D-Dorian dance progression: (bass_1, bass_3, chop_chord)
    bars = (
        # Phrase A (bars 0..3): Fiddle opens the circle dance
        (50, 57, (57, 62, 65)),      # 0: Dm
        (43, 50, (55, 59, 62)),      # 1: G  (Dorian B natural!)
        (48, 55, (55, 60, 64)),      # 2: C
        (50, 45, (52, 57, 60)),      # 3: Dm -> Am
        # Phrase A' (bars 4..7): Fiddle climbs + nai answers
        (50, 57, (57, 62, 65)),      # 4: Dm
        (43, 50, (55, 59, 62)),      # 5: G
        (41, 48, (53, 57, 60)),      # 6: F -> C lift
        (45, 50, (57, 62, 65)),      # 7: Am -> Dm cadence
        # Phrase B (bars 8..11): Bright pan flute (nai) solo in the sunlight
        (43, 50, (55, 59, 62)),      # 8: G
        (48, 55, (55, 60, 64)),      # 9: C
        (50, 43, (55, 59, 62)),      # 10: Dm -> G
        (45, 52, (52, 57, 64)),      # 11: Am open turnaround
        # Phrase A'' (bars 12..15): Full village fiddle + nai celebratory duet
        (50, 57, (57, 62, 65)),      # 12: Dm
        (43, 50, (55, 59, 62)),      # 13: G
        (48, 43, (55, 59, 62)),      # 14: C -> G
        (45, 50, (57, 62, 65)),      # 15: Am -> Dm home
    )

    for bar_idx, (b1, b3, chop) in enumerate(bars):
        b0 = bar_idx * 4.0
        add_cobza(buf, b0 * beat, b1, 0.34, 0.68, rng, brightness=0.46, damping=0.992)
        add_toba(buf, b0 * beat, 0.25, rng, low_hz=58.0)

        add_cobza_chord(buf, (b0 + 1.0) * beat, chop, 0.30, 0.34, rng, strum_s=0.009, brightness=0.62, damping=0.985)
        add_toba(buf, (b0 + 1.0) * beat, 0.13, rng, low_hz=92.0)

        if bar_idx % 2 == 0:
            add_cobza_chord(buf, (b0 + 1.5) * beat, chop[1:], 0.16, 0.22, rng, strum_s=0.007, brightness=0.60, damping=0.983)

        add_cobza(buf, (b0 + 2.0) * beat, b3, 0.30, 0.60, rng, brightness=0.48, damping=0.991)
        add_toba(buf, (b0 + 2.0) * beat, 0.21, rng, low_hz=64.0)

        add_cobza_chord(buf, (b0 + 3.0) * beat, chop, 0.29, 0.32, rng, strum_s=0.009, brightness=0.63, damping=0.985)
        add_toba(buf, (b0 + 3.0) * beat, 0.14, rng, low_hz=96.0)
        add_cobza(buf, (b0 + 3.5) * beat, chop[0], 0.15, 0.22, rng, brightness=0.58, damping=0.984)

    # --- Village Fiddle (Vioară) melody & harmonic double-stops ---
    fiddle_notes = (
        # Phrase A (bars 0..3)
        (0.0, 0.48, 62, 0.34, -26.0),
        (0.5, 0.48, 65, 0.34, -18.0),
        (1.0, 0.95, 69, 0.38, -32.0),
        (2.0, 0.48, 67, 0.34, -15.0),
        (2.5, 0.48, 65, 0.33, -12.0),
        (3.0, 0.48, 64, 0.32, -16.0),
        (3.5, 0.48, 62, 0.32, -14.0),

        (4.0, 0.48, 67, 0.35, -24.0),
        (4.5, 0.48, 69, 0.35, -18.0),
        (5.0, 0.96, 71, 0.39, -35.0),
        (6.0, 0.48, 69, 0.35, -14.0),
        (6.5, 0.48, 71, 0.34, -18.0),
        (7.0, 0.92, 67, 0.35, -20.0),

        (8.0, 0.72, 72, 0.38, -28.0),
        (8.75, 0.24, 71, 0.30, -10.0),
        (9.0, 0.48, 69, 0.35, -15.0),
        (9.5, 0.48, 67, 0.34, -14.0),
        (10.0, 0.92, 64, 0.34, -24.0),
        (11.0, 0.48, 67, 0.33, -18.0),
        (11.5, 0.48, 69, 0.35, -20.0),

        (12.0, 0.48, 65, 0.35, -18.0),
        (12.5, 0.48, 64, 0.33, -14.0),
        (13.0, 0.90, 62, 0.35, -22.0),
        (14.0, 0.48, 64, 0.33, -18.0),
        (14.5, 0.48, 67, 0.34, -18.0),
        (15.0, 0.88, 69, 0.36, -26.0),

        # Phrase A' (bars 4..7)
        (16.0, 0.48, 69, 0.36, -25.0),
        (16.5, 0.48, 71, 0.36, -18.0),
        (17.0, 0.48, 72, 0.38, -16.0),
        (17.5, 0.48, 74, 0.40, -24.0),
        (18.0, 0.48, 72, 0.36, -14.0),
        (18.5, 0.48, 69, 0.35, -14.0),
        (19.0, 0.90, 65, 0.34, -22.0),

        (20.0, 0.48, 67, 0.36, -24.0),
        (20.5, 0.48, 71, 0.36, -20.0),
        (21.0, 0.96, 74, 0.40, -34.0),
        (22.0, 0.48, 71, 0.35, -14.0),
        (22.5, 0.48, 69, 0.34, -14.0),
        (23.0, 0.88, 67, 0.34, -20.0),

        (24.0, 0.48, 69, 0.36, -22.0),
        (24.5, 0.48, 67, 0.34, -14.0),
        (25.0, 0.90, 65, 0.35, -24.0),
        (26.0, 0.48, 67, 0.34, -16.0),
        (26.5, 0.48, 69, 0.35, -18.0),
        (27.0, 0.48, 67, 0.34, -12.0),
        (27.5, 0.48, 64, 0.33, -14.0),

        (28.0, 0.48, 64, 0.34, -18.0),
        (28.5, 0.48, 65, 0.34, -16.0),
        (29.0, 0.48, 64, 0.33, -12.0),
        (29.5, 0.48, 60, 0.32, -16.0),
        (30.0, 1.35, 62, 0.36, -26.0),

        # Phrase B (bars 8..11): warm rhythmic fiddle counter-drone under pan flute lead
        (32.0, 1.75, 59, 0.21, -12.0),
        (34.0, 1.75, 62, 0.22, -12.0),
        (36.0, 1.75, 60, 0.21, -12.0),
        (38.0, 1.75, 64, 0.22, -12.0),
        (40.0, 1.75, 62, 0.22, -12.0),
        (42.0, 1.75, 59, 0.22, -12.0),
        (44.0, 1.85, 60, 0.22, -12.0),
        (46.0, 1.80, 64, 0.24, -16.0),

        # Phrase A'' (bars 12..15): celebratory fiddle + nai duet climax
        (48.0, 0.48, 74, 0.37, -26.0),
        (48.5, 0.48, 72, 0.35, -14.0),
        (49.0, 0.95, 69, 0.37, -26.0),
        (50.0, 0.48, 65, 0.34, -16.0),
        (50.5, 0.48, 67, 0.35, -16.0),
        (51.0, 0.90, 69, 0.36, -22.0),

        (52.0, 0.48, 71, 0.37, -26.0),
        (52.5, 0.48, 72, 0.36, -16.0),
        (53.0, 0.96, 74, 0.39, -30.0),
        (54.0, 0.48, 71, 0.35, -14.0),
        (54.5, 0.48, 69, 0.35, -14.0),
        (55.0, 0.90, 67, 0.35, -20.0),

        (56.0, 0.48, 69, 0.36, -20.0),
        (56.5, 0.48, 67, 0.34, -14.0),
        (57.0, 0.90, 64, 0.34, -22.0),
        (58.0, 0.48, 67, 0.35, -18.0),
        (58.5, 0.48, 69, 0.36, -18.0),
        (59.0, 0.92, 71, 0.37, -24.0),

        (60.0, 0.48, 69, 0.36, -18.0),
        (60.5, 0.48, 67, 0.35, -14.0),
        (61.0, 0.48, 65, 0.35, -14.0),
        (61.5, 0.48, 64, 0.34, -14.0),
        (62.0, 1.38, 62, 0.37, -24.0),
        (63.5, 0.46, 60, 0.29, -16.0),
    )
    for b, dur_b, m, a, sc in fiddle_notes:
        add_fiddle(buf, b * beat, dur_b * beat, m, a, rng, scoop_cents=sc)

    for b, m in ((0.0, 57), (4.0, 62), (16.0, 62), (20.0, 62), (48.0, 62), (52.0, 62), (62.0, 57)):
        add_fiddle(buf, b * beat, 1.45 * beat, m, 0.13, rng, scoop_cents=-8.0, vib_cents=5.0, rosin=0.025)

    # --- Pan Flute (Nai): sparkling fills, bright Section B solo, celebratory A'' duet ---
    nai_notes = (
        (19.0, 0.42, 74, 0.24, -18.0),
        (19.5, 0.45, 76, 0.26, -16.0),
        (22.5, 0.42, 76, 0.25, -14.0),
        (23.0, 0.82, 74, 0.27, -20.0),

        # Phrase B (bars 8..11)
        (32.0, 0.72, 79, 0.35, -24.0),
        (32.75, 0.24, 77, 0.28, -10.0),
        (33.0, 0.48, 76, 0.33, -16.0),
        (33.5, 0.48, 74, 0.33, -14.0),
        (34.0, 0.96, 71, 0.34, -26.0),
        (35.0, 0.48, 74, 0.32, -16.0),
        (35.5, 0.48, 76, 0.33, -16.0),

        (36.0, 0.48, 76, 0.34, -18.0),
        (36.5, 0.48, 74, 0.32, -14.0),
        (37.0, 0.95, 72, 0.34, -24.0),
        (38.0, 0.48, 74, 0.32, -16.0),
        (38.5, 0.48, 76, 0.34, -18.0),
        (39.0, 0.90, 79, 0.36, -28.0),

        (40.0, 0.48, 77, 0.35, -20.0),
        (40.5, 0.48, 76, 0.33, -14.0),
        (41.0, 0.92, 74, 0.35, -24.0),
        (42.0, 0.48, 71, 0.32, -18.0),
        (42.5, 0.48, 72, 0.33, -16.0),
        (43.0, 0.92, 74, 0.35, -22.0),

        (44.0, 0.48, 72, 0.33, -18.0),
        (44.5, 0.48, 71, 0.32, -14.0),
        (45.0, 1.15, 69, 0.33, -24.0),
        (46.5, 0.46, 72, 0.31, -16.0),
        (47.0, 0.46, 74, 0.33, -16.0),
        (47.5, 0.46, 76, 0.35, -18.0),

        # Phrase A'' (bars 12..15)
        (48.0, 0.48, 77, 0.28, -20.0),
        (48.5, 0.48, 76, 0.27, -14.0),
        (49.0, 0.95, 74, 0.29, -24.0),
        (50.0, 0.48, 69, 0.25, -14.0),
        (50.5, 0.48, 71, 0.26, -14.0),
        (51.0, 0.90, 74, 0.28, -20.0),

        (52.0, 0.48, 74, 0.28, -20.0),
        (52.5, 0.48, 76, 0.28, -14.0),
        (53.0, 0.96, 79, 0.31, -28.0),
        (54.0, 0.48, 74, 0.27, -14.0),
        (54.5, 0.48, 72, 0.26, -14.0),
        (55.0, 0.90, 71, 0.27, -20.0),

        (56.0, 0.48, 72, 0.27, -18.0),
        (56.5, 0.48, 71, 0.26, -14.0),
        (57.0, 0.90, 67, 0.26, -20.0),
        (58.0, 0.48, 71, 0.27, -16.0),
        (58.5, 0.48, 72, 0.28, -16.0),
        (59.0, 0.92, 74, 0.29, -22.0),

        (60.0, 0.48, 76, 0.28, -18.0),
        (60.5, 0.48, 74, 0.27, -14.0),
        (61.0, 0.48, 72, 0.27, -14.0),
        (61.5, 0.48, 71, 0.26, -14.0),
        (62.0, 1.32, 74, 0.29, -24.0),
    )
    for b, dur_b, m, a, sc in nai_notes:
        add_nai(buf, b * beat, dur_b * beat, m, a, rng, scoop_cents=sc)

    add_nai_gliss(buf, 31.15 * beat, (69, 71, 72, 74, 76, 77), 0.052, 0.24, rng)
    add_nai_gliss(buf, 47.45 * beat, (72, 74, 76), 0.048, 0.22, rng)

    buf = add_space(buf, wet=0.25, decay=0.40, circular=True)
    buf = soft_limit(buf, 1.18)
    return remove_dc_and_normalize(buf, target_peak=0.62)


# ---------------------------------------------------------------------------
# 2. Dramatic Omen Cue: 7.000s exact (synced to solstice.gd beats)
# ---------------------------------------------------------------------------

def add_omen_bell(
    buf: list[float],
    start_s: float,
    dur_s: float,
    amp: float,
    rng: random.Random,
    nominal_hz: float = 196.0,
) -> None:
    """Deep solemn Romanian Orthodox great bronze bell (clopot mare)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    partials = (
        (0.500, 0.50, 0.58, 0.35, 0.0),    # deep 98 Hz hum
        (1.000, 0.62, 0.78, 0.55, 0.2),    # prime 196 Hz
        (1.189, 0.54, 0.92, 0.85, 0.7),    # ominous minor-third tierce
        (1.498, 0.30, 1.25, 0.65, 1.2),    # quint
        (2.000, 0.44, 1.50, 1.05, 0.4),    # nominal octave
        (2.514, 0.20, 2.15, 1.35, 1.8),    # dark bronze tenth
        (3.000, 0.16, 2.75, 1.10, 2.2),    # twelfth
        (4.060, 0.12, 3.90, 1.65, 0.9),    # metallic strike shimmer
    )
    clapper_lp = 0.0
    thump_ph = 0.0

    for i in range(length):
        idx = start_i + i
        if idx >= n:
            break
        t = i * inv_rate
        s = 0.0
        for ratio, p_amp, dec, beat_hz, ph in partials:
            f = nominal_hz * ratio
            env = exp(-dec * t)
            s += p_amp * env * (
                0.60 * sin(TAU * f * t + ph)
                + 0.40 * sin(TAU * (f + beat_hz) * t + ph + 0.5)
            )

        thump_ph += TAU * (82.0 + 95.0 * exp(-t / 0.016)) * inv_rate
        thump = sin(thump_ph) * exp(-t / 0.045) * 0.45
        clapper_lp = clapper_lp * 0.72 + rng.uniform(-1.0, 1.0) * 0.28
        clapper = clapper_lp * exp(-t / 0.018) * 0.68

        atk = min(1.0, t / 0.0045)
        buf[idx] += (s + thump + clapper) * atk * amp


def add_dog_bark(
    buf: list[float],
    start_s: float,
    dur_s: float,
    f0_start: float,
    f0_peak: float,
    f0_end: float,
    amp: float,
    rng: random.Random,
    f1_hz: float = 610.0,
    f2_hz: float = 1320.0,
    f3_hz: float = 2420.0,
) -> None:
    """Formant-filtered glottal-pulse village watchdog bark with outdoor courtyard slapback."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    exp = math.exp

    y1a = y2a = 0.0
    y1b = y2b = 0.0
    y1c = y2c = 0.0
    r1, r2, r3 = 0.895, 0.875, 0.845

    phase = 0.0
    growl_ph = rng.uniform(0.0, TAU)
    bark = [0.0] * length

    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)

        if u < 0.34:
            k = u / 0.34
            f0 = f0_start + (f0_peak - f0_start) * (k * (2.0 - k))
        else:
            k = (u - 0.34) / 0.66
            f0 = f0_peak + (f0_end - f0_peak) * (k * k)

        growl_ph += TAU * 46.0 * inv_rate
        f0_mod = f0 * (1.0 + 0.055 * sin(growl_ph) + rng.uniform(-0.015, 0.015))
        phase += TAU * f0_mod * inv_rate
        if phase > TAU:
            phase -= TAU

        glottal = (
            sin(phase)
            + 0.72 * sin(2.0 * phase + 0.2)
            + 0.50 * sin(3.0 * phase + 0.5)
            + 0.36 * sin(4.0 * phase + 0.9)
            + 0.24 * sin(5.0 * phase + 1.2)
            + 0.15 * sin(6.0 * phase + 1.6)
        )
        aspiration = rng.uniform(-1.0, 1.0) * (0.28 + 0.72 * exp(-t / 0.022))
        exc = glottal * 0.42 + aspiration * 0.52

        jaw = sin(math.pi * min(1.0, u * 1.15))
        cf1 = f1_hz * (0.88 + 0.26 * jaw)
        cf2 = f2_hz * (0.86 + 0.28 * jaw)
        cf3 = f3_hz * (0.94 + 0.14 * jaw)

        bp1 = (1.0 - r1) * exc + 2.0 * r1 * cos(TAU * cf1 * inv_rate) * y1a - (r1 * r1) * y2a
        y2a, y1a = y1a, bp1

        bp2 = (1.0 - r2) * exc + 2.0 * r2 * cos(TAU * cf2 * inv_rate) * y1b - (r2 * r2) * y2b
        y2b, y1b = y1b, bp2

        bp3 = (1.0 - r3) * exc + 2.0 * r3 * cos(TAU * cf3 * inv_rate) * y1c - (r3 * r3) * y2c
        y2c, y1c = y1c, bp3

        if u < 0.09:
            env = u / 0.09
        elif u < 0.52:
            env = 1.0 - 0.18 * ((u - 0.09) / 0.43)
        else:
            tail_u = (u - 0.52) / 0.48
            env = 0.82 * ((1.0 - tail_u) ** 1.7)

        bark[i] = (bp1 * 1.15 + bp2 * 0.92 + bp3 * 0.44) * env * amp

    echoes = ((0, 1.0), (int(0.082 * RATE), 0.20), (int(0.158 * RATE), 0.10))
    for delay, gain in echoes:
        lp = 0.0
        for i in range(length):
            idx = start_i + delay + i
            if idx >= n:
                break
            s = bark[i]
            if delay > 0:
                lp = lp * 0.62 + s * 0.38
                s = lp
            buf[idx] += s * gain


def gen_reverse_water(dur_s: float, rng: random.Random) -> list[float]:
    """Supernatural time-reversed brook torrent, backward bubbles, and ghostly harmonic pull.

    Spans 3.75s -> 6.86s (3.11s): rises from brook cut (3.75s), deepens with phantom
    harmonic shimmer at 5.55s, crests at 6.68s (fade start), and cuts to 0.0 at 6.86s.
    """
    n = int(round(dur_s * RATE))
    fwd = [0.0] * n
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    exp = math.exp

    pink = 0.0
    y1_lo = y2_lo = 0.0
    y1_mid = y2_mid = 0.0
    y1_hi = y2_hi = 0.0

    # Eerie supernatural bell/water shimmer (strongest in forward 0.0..1.35s -> reversed 5.51s..6.86s!)
    ghost_freqs = (
        (73.42, 0.28, 1.15),     # deep D2 undertow
        (293.66, 0.17, 1.45),    # D4
        (415.30, 0.16, 1.65),    # G#4 tritone dread
        (622.25, 0.11, 1.95),    # D#5 eerie shimmer
        (880.00, 0.08, 2.35),    # A5
    )

    for i in range(n):
        t = i * inv_rate
        white = rng.uniform(-1.0, 1.0)
        pink = pink * 0.88 + white * 0.12

        # Forward decay -> reversed uphill pull across 3.75s..6.86s
        surge = exp(-t / 0.85) * 0.85 + exp(-t / 2.40) * 0.28
        # Four wooden waterwheel splash surges in forward time -> reverse uphill brook pulls
        # (t_fwd=0.18s -> t_cue=6.68s crest; t_fwd=1.28s -> t_cue=5.58s phantom cut!)
        wheel = (
            exp(-((t - 0.18) ** 2) / 0.014) * 1.00
            + exp(-((t - 0.74) ** 2) / 0.022) * 0.62
            + exp(-((t - 1.28) ** 2) / 0.026) * 0.56
            + exp(-((t - 2.02) ** 2) / 0.036) * 0.34
        )
        env = min(1.0, t / 0.055) * (surge + wheel * 0.62)

        f_lo = 250.0 + 185.0 * exp(-t / 0.55)
        r_lo = 0.92
        bp_lo = (1.0 - r_lo) * pink + 2.0 * r_lo * cos(TAU * f_lo * inv_rate) * y1_lo - (r_lo * r_lo) * y2_lo
        y2_lo, y1_lo = y1_lo, bp_lo

        f_mid = 860.0 + 480.0 * exp(-t / 0.65) + 180.0 * sin(TAU * 3.4 * t)
        r_mid = 0.87
        bp_mid = (1.0 - r_mid) * white + 2.0 * r_mid * cos(TAU * f_mid * inv_rate) * y1_mid - (r_mid * r_mid) * y2_mid
        y2_mid, y1_mid = y1_mid, bp_mid

        f_hi = 2400.0 + 760.0 * exp(-t / 0.45)
        r_hi = 0.82
        bp_hi = (1.0 - r_hi) * white + 2.0 * r_hi * cos(TAU * f_hi * inv_rate) * y1_hi - (r_hi * r_hi) * y2_hi
        y2_hi, y1_hi = y1_hi, bp_hi

        # Ghostly reversed harmonic undertow blooming around phantom reveal (5.55s..6.86s)
        ghost = 0.0
        for gf, ga, gdec in ghost_freqs:
            ghost += ga * exp(-gdec * t) * sin(TAU * gf * t + 0.4 * sin(TAU * 1.8 * t))
        ghost *= min(1.0, t / 0.045)

        fwd[i] = (bp_lo * 1.05 + bp_mid * 0.84 + bp_hi * 0.42) * env + ghost * 0.52

    # 84 forward Minnaert water droplets -> uncanny downward-zipping reversed drops!
    for d_idx in range(84):
        u_pos = (d_idx / 84.0) ** 1.25
        t_start = 0.08 + u_pos * (dur_s - 0.18)
        start_i = int(round(t_start * RATE))
        d_dur = rng.uniform(0.022, 0.056)
        d_len = int(round(d_dur * RATE))
        f0 = rng.uniform(420.0, 1540.0)
        sweep = rng.uniform(1.65, 2.35)
        amp = rng.uniform(0.045, 0.115) * (1.0 - 0.42 * u_pos)
        ph = 0.0
        for j in range(d_len):
            idx = start_i + j
            if idx >= n:
                break
            u = j / d_len
            f = f0 * (1.0 + (sweep - 1.0) * (u * u))
            ph += TAU * f * inv_rate
            d_env = sin(math.pi * u) * exp(-2.0 * u)
            fwd[idx] += sin(ph) * d_env * amp

    fwd = add_space(fwd, wet=0.22, decay=0.32, circular=False)

    mean = sum(fwd) / n
    for i in range(n):
        fwd[i] -= mean

    # TIME-REVERSE the entire water buffer!
    rev = fwd[::-1]

    # Smooth onset fade-in (0.30s from 3.75s) and dramatic sharp vacuum cut (6.74s -> 6.86s)
    fade_in = int(round(0.30 * RATE))
    for i in range(min(fade_in, n)):
        u = i / fade_in
        rev[i] *= u * u

    cut_len = int(round(0.12 * RATE))
    cut_start = max(0, n - cut_len)
    for i in range(cut_start, n):
        u = (n - 1 - i) / max(1, cut_len - 1)
        rev[i] *= u * u * u

    return peak_normalize(rev, target_peak=0.66)


def gen_sanziene_omen() -> list[float]:
    """7.000s dramatic omen: 2 great tolls, missing-3rd silence beat, dog barks, reverse water."""
    rng = random.Random(6240)
    n = int(round(OMEN_DUR_S * RATE))  # Exact 154,350 samples (7.000s)

    # 1. Two solemn bronze bell tolls (0.00s and 1.45s), choked cleanly by 2.88s
    bell_buf = [0.0] * n
    add_omen_bell(bell_buf, OMEN_TIMING["toll_1_s"], 2.20, 0.84, rng, nominal_hz=196.0)
    add_omen_bell(bell_buf, OMEN_TIMING["toll_2_s"], 1.50, 0.88, rng, nominal_hz=196.0)
    bell_buf = add_space(bell_buf, wet=0.26, decay=0.38, circular=False)

    choke_a = int(round(2.52 * RATE))
    choke_b = int(round(OMEN_TIMING["toll_2_choke_end_s"] * RATE))
    bell_mean = sum(bell_buf[:choke_b]) / max(1, choke_b)
    for i in range(choke_b):
        bell_buf[i] -= bell_mean
    for i in range(choke_a, min(choke_b, n)):
        u = (i - choke_a) / max(1, choke_b - choke_a)
        bell_buf[i] *= 0.5 * (1.0 + math.cos(math.pi * u))
    for i in range(choke_b, n):
        bell_buf[i] = 0.0
    bell_buf = peak_normalize(bell_buf, target_peak=0.68)

    # 2. Startled village watchdogs erupt right after the 0.70s silence beat (3.60s..5.12s)
    dog_buf = [0.0] * n
    # Lead watchdog (deep, close)
    add_dog_bark(dog_buf, 3.60, 0.20, 235.0, 348.0, 192.0, 0.88, rng, 580.0, 1260.0, 2320.0)
    add_dog_bark(dog_buf, 3.92, 0.21, 248.0, 372.0, 202.0, 0.96, rng, 600.0, 1310.0, 2400.0)
    add_dog_bark(dog_buf, 4.30, 0.23, 262.0, 396.0, 212.0, 0.92, rng, 630.0, 1370.0, 2480.0)
    add_dog_bark(dog_buf, 4.86, 0.24, 252.0, 362.0, 178.0, 0.72, rng, 570.0, 1240.0, 2260.0)
    # Second distant farm dog (higher, urgent answering barks)
    add_dog_bark(dog_buf, 4.10, 0.17, 342.0, 478.0, 286.0, 0.50, rng, 720.0, 1520.0, 2680.0)
    add_dog_bark(dog_buf, 4.54, 0.16, 358.0, 504.0, 298.0, 0.48, rng, 740.0, 1560.0, 2740.0)
    add_dog_bark(dog_buf, 4.74, 0.18, 348.0, 484.0, 276.0, 0.46, rng, 710.0, 1500.0, 2650.0)
    dog_buf = peak_normalize(dog_buf, target_peak=0.56)

    # 3. Supernatural time-reversed water cue (3.75s..6.86s, phantom swell 5.55s, crest 6.68s)
    water_start = int(round(OMEN_TIMING["reverse_water_start_s"] * RATE))
    water_dur = OMEN_TIMING["reverse_water_cut_s"] - OMEN_TIMING["reverse_water_start_s"]
    rev_water = gen_reverse_water(water_dur, rng)

    buf = [0.0] * n
    for i in range(n):
        buf[i] = bell_buf[i] + dog_buf[i]
    for i, s in enumerate(rev_water):
        idx = water_start + i
        if idx < n:
            buf[idx] += s

    buf = soft_limit(buf, 1.15)
    buf = peak_normalize(buf, target_peak=0.70)
    return buf


ASSETS = (
    ("sanziene_feast.wav", gen_sanziene_feast, True),
    ("sanziene_omen.wav", gen_sanziene_omen, False),
)


def _rms_db(samples: list[float], t0: float, t1: float) -> float:
    i0 = max(0, int(round(t0 * RATE)))
    i1 = min(len(samples), int(round(t1 * RATE)))
    if i1 <= i0:
        return -120.0
    acc = 0.0
    for i in range(i0, i1):
        v = samples[i]
        acc += v * v
    rms = math.sqrt(acc / (i1 - i0))
    return 20.0 * math.log10(rms) if rms > 1e-6 else -120.0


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
        rms = _rms_db(samples, 0.0, len(samples) / RATE)
        print(
            f"wrote {path.relative_to(ROOT)} "
            f"({len(samples)/RATE:.3f}s, {size/1024:.1f} KiB, loop={loop}, "
            f"seam={seam:.4f}, rms={rms:.1f} dBFS)"
        )
        if filename == "sanziene_omen.wav":
            windows = (
                ("toll_1", 0.00, 1.40),
                ("toll_2", 1.45, 2.55),
                ("silence_beat", 2.90, 3.59),
                ("dogs+brook", 3.60, 5.12),
                ("rev_water_solo", 5.12, 5.55),
                ("phantom_swell", 5.55, 6.74),
                ("zero_tail", 6.86, 7.00),
            )
            summary = ", ".join(f"{name}={_rms_db(samples, a, b):.1f}dB" for name, a, b in windows)
            print(f"  omen envelope: {summary}")
    print(f"total: {total_bytes/1024:.1f} KiB across {len(ASSETS)} files")


if __name__ == "__main__":
    main()
