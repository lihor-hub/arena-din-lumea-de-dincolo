#!/usr/bin/env python3
"""Offline procedural Romanian folk-inspired soundscape & SFX generator.

Synthesizes lightweight, seamless 22.05 kHz 16-bit mono WAV assets into
godot/sounds/ using only the Python standard library (zero runtime or
third-party dependencies).
"""

from array import array
from pathlib import Path
import math
import random
import struct

RATE = 22050
TAU = math.tau
ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "godot" / "sounds"


def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def write_wav(path: Path, samples: list[float] | array, loop: bool = False) -> None:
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


def remove_dc_and_normalize(buf: list[float], target_peak: float = 0.55) -> list[float]:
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


def soft_limit(buf: list[float], drive: float = 1.0) -> list[float]:
    tanh = math.tanh
    inv = 1.0 / tanh(drive) if drive > 0.0 else 1.0
    for i, v in enumerate(buf):
        buf[i] = tanh(v * drive) * inv
    return buf


def add_space(buf: list[float], wet: float = 0.28, decay: float = 0.42, circular: bool = True) -> list[float]:
    """Warm algorithmic valley/courtyard reverb with circular loop wrap."""
    n = len(buf)
    out = buf[:]
    # Early stone/timber reflections
    taps = (
        (int(0.037 * RATE), 0.24),
        (int(0.067 * RATE), 0.19),
        (int(0.113 * RATE), 0.15),
        (int(0.179 * RATE), 0.11),
        (int(0.257 * RATE), 0.08),
    )
    for delay, gain in taps:
        g = gain * wet
        if circular:
            for i in range(n):
                out[(i + delay) % n] += buf[i] * g
        else:
            for i in range(n - delay):
                out[i + delay] += buf[i] * g

    # Two damped feedback combs for airy tail
    for delay, fb in ((int(0.089 * RATE), decay), (int(0.131 * RATE), decay * 0.92)):
        comb = [0.0] * n
        lp = 0.0
        passes = 2 if circular else 1
        for _ in range(passes):
            for i in range(n):
                prev = comb[(i - delay) % n] if (circular or i >= delay) else 0.0
                lp = lp * 0.48 + prev * 0.52
                comb[i] = buf[i] + lp * fb
        g = wet * 0.45
        for i in range(n):
            out[i] += comb[i] * g

    return out


def add_flute(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    breath: float = 0.045,
    scoop_cents: float = -35.0,
    vib_hz: float = 4.7,
    vib_cents: float = 11.0,
    circular: bool = True,
) -> None:
    """Soft wooden Romanian fluier/caval voice with breath chiff and gentle scoop."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round((dur_s + 0.14) * RATE))
    base_hz = midi_hz(midi)
    phase = rng.uniform(0.0, TAU)
    # 1-pole bandpass state for breath air
    bp_y1 = 0.0
    bp_y2 = 0.0
    bw = min(0.32, (base_hz * 1.6) / RATE)
    cos_w = math.cos(TAU * min(0.45, (base_hz * 1.9) / RATE))
    r = max(0.72, 1.0 - bw)
    a1 = -2.0 * r * cos_w
    a2 = r * r

    sin = math.sin
    exp = math.exp
    atk = min(0.085, dur_s * 0.25)
    rel = 0.14
    inv_rate = 1.0 / RATE

    for i in range(length):
        t = i * inv_rate
        # Smooth breathy envelope
        if t < atk:
            u = t / atk
            env = u * u * (3.0 - 2.0 * u)
        elif t < dur_s:
            # Gentle phrasing swell
            env = 0.92 + 0.08 * sin(math.pi * (t - atk) / max(0.05, dur_s - atk))
        else:
            u = (t - dur_s) / rel
            env = max(0.0, (1.0 - u) * (1.0 - u)) * 0.92

        # Pitch scoop on onset + delayed subtle folk vibrato
        scoop = scoop_cents * exp(-t / 0.045)
        vib_depth = vib_cents * (1.0 - exp(-max(0.0, t - 0.11) / 0.18))
        vib = vib_depth * sin(TAU * vib_hz * t)
        hz = base_hz * (2.0 ** ((scoop + vib) / 1200.0))
        phase += TAU * hz * inv_rate
        if phase > TAU:
            phase -= TAU

        # Warm woody harmonics (fluier timbre)
        tone = (
            sin(phase)
            + 0.22 * sin(2.0 * phase)
            + 0.075 * sin(3.0 * phase)
            + 0.02 * sin(4.0 * phase)
        )

        # Filtered breath chiff stronger at onset
        white = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * white - a1 * bp_y1 - a2 * bp_y2
        bp_y2 = bp_y1
        bp_y1 = bp
        chiff = breath * (0.45 + 1.4 * exp(-t / 0.055)) * bp

        sample = (tone * 0.78 + chiff) * env * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_cobza(
    buf: list[float],
    start_s: float,
    midi: float,
    amp: float,
    dur_s: float,
    rng: random.Random,
    brightness: float = 0.56,
    damping: float = 0.992,
    circular: bool = True,
) -> None:
    """Karplus-Strong plucked wooden Romanian cobza string."""
    n = len(buf)
    hz = midi_hz(midi)
    period = max(8, int(round(RATE / hz)))
    length = int(round(dur_s * RATE))
    start_i = int(round(start_s * RATE))

    # Warm wood-shaped burst excitation (quill plectrum)
    ring = [0.0] * period
    lp = 0.0
    for k in range(period):
        raw = rng.uniform(-1.0, 1.0)
        lp = lp * (1.0 - brightness) + raw * brightness
        ring[k] = lp + 0.35 * math.sin(TAU * k / period)
    mean = sum(ring) / period
    for k in range(period):
        ring[k] -= mean

    body = 0.0
    prev_out = 0.0
    p = 0
    atk_samples = 56  # ~2.5ms warm quill pluck onset (zero click, seamless loop boundary)
    inv_len = 1.0 / max(1, length)
    for i in range(length):
        cur = ring[p]
        nxt = ring[(p + 1) % period]
        filtered = (cur * 0.56 + nxt * 0.44) * damping
        ring[p] = filtered
        p = (p + 1) % period

        body = body * 0.86 + cur * 0.14
        out = cur * 0.68 + body * 0.52 - prev_out * 0.06
        prev_out = cur
        if i < atk_samples:
            out *= i / atk_samples
        u = i * inv_len
        if u > 0.88:
            out *= (1.0 - u) / 0.12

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
    strum_s: float = 0.016,
    brightness: float = 0.52,
    damping: float = 0.9915,
    circular: bool = True,
) -> None:
    scale = amp / max(1.0, math.sqrt(len(notes)))
    for idx, m in enumerate(notes):
        add_cobza(
            buf,
            start_s + idx * strum_s,
            m,
            scale * (1.0 - 0.07 * idx),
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
    low_hz: float = 56.0,
    circular: bool = True,
) -> None:
    """Soft Carpathian goatskin frame drum (tobă) pulse."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(0.32 * RATE))
    phase = 0.0
    skin_lp = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(length):
        t = i * inv_rate
        hz = low_hz + 46.0 * exp(-t / 0.024)
        phase += TAU * hz * inv_rate
        body = sin(phase) * exp(-t / 0.11)
        skin_lp = skin_lp * 0.72 + rng.uniform(-1.0, 1.0) * 0.28
        hit = skin_lp * exp(-t / 0.016) * 0.28
        atk = min(1.0, t / 0.004)
        sample = (body + hit) * atk * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


# ---------------------------------------------------------------------------
# Musical scores (seamless loops)
# ---------------------------------------------------------------------------

def gen_village() -> list[float]:
    """Pastoral D-Dorian Romanian folk motif: soft fluier + cobza with open space."""
    rng = random.Random(101)
    beat = 0.40  # gentle pastoral pulse
    total_beats = 32  # 12.80 s seamless loop
    buf = [0.0] * int(round(total_beats * beat * RATE))

    chords = (
        (0, (50, 57, 62), 0.34, 2.2),     # D2/A2/D3
        (3, (57, 62, 65), 0.20, 1.5),     # soft off-beat brush
        (6, (50, 57, 62), 0.25, 1.8),
        (8, (48, 55, 60), 0.31, 2.2),     # C open
        (11, (55, 60, 64), 0.18, 1.5),
        (14, (50, 57, 62), 0.24, 1.8),
        (16, (46, 53, 58), 0.30, 2.2),    # Bb pastoral warmth
        (19, (53, 58, 62), 0.18, 1.5),
        (22, (48, 55, 60), 0.24, 1.7),    # C
        (24, (45, 52, 57), 0.30, 2.0),    # A open 5th
        (28, (50, 57, 62), 0.32, 2.6),    # resolve to D with open space
    )
    for b, notes, a, d in chords:
        add_cobza_chord(buf, b * beat, notes, a, d, rng, strum_s=0.018, brightness=0.46, damping=0.9925)

    melody = (
        # Call (beats 1..12)
        (1.0, 1.6, 62, 0.30),    # D4
        (2.8, 0.9, 65, 0.32),    # F4
        (3.8, 1.1, 67, 0.34),    # G4
        (5.0, 0.22, 70, 0.24),   # Bb4 grace ornament
        (5.2, 2.2, 69, 0.35),    # A4
        (7.8, 1.0, 67, 0.30),    # G4
        (9.0, 1.2, 65, 0.28),    # F4
        (10.4, 2.1, 64, 0.26),   # E4 -> open space
        # Answer (beats 17..27)
        (17.0, 1.4, 65, 0.29),   # F4
        (18.6, 1.0, 67, 0.31),   # G4
        (19.8, 0.2, 69, 0.23),   # A4 grace
        (20.0, 1.6, 67, 0.32),   # G4
        (21.8, 1.1, 65, 0.29),   # F4
        (23.1, 1.1, 64, 0.27),   # E4
        (24.4, 2.8, 62, 0.31),   # D4 peaceful cadence
    )
    for b, dur_b, m, a in melody:
        add_flute(buf, b * beat, dur_b * beat, m, a, rng, breath=0.042, scoop_cents=-32.0)

    buf = add_space(buf, wet=0.34, decay=0.46, circular=True)
    buf = soft_limit(buf, 1.15)
    return remove_dc_and_normalize(buf, target_peak=0.48)


def gen_duel() -> list[float]:
    """Taut Carpathian duel: rhythmic cobza pulse, soft frame drum, Hijaz fluier calls with space."""
    rng = random.Random(202)
    beat = 0.28
    total_beats = 32  # 8.96 s seamless loop
    buf = [0.0] * int(round(total_beats * beat * RATE))

    for i in range(total_beats):
        t = i * beat
        bar = i // 8
        if bar == 0:
            root = (50, 57, 62)   # D5
        elif bar == 1:
            root = (50, 57, 65)   # Dm
        elif bar == 2:
            root = (48, 55, 60)   # C5
        else:
            root = (45, 52, 57)   # A5 tension -> D

        if i % 4 == 0:
            add_cobza_chord(buf, t, root, 0.36, 0.85, rng, strum_s=0.011, brightness=0.62, damping=0.988)
            add_toba(buf, t, 0.30, rng, low_hz=54.0)
        elif i % 4 == 2:
            add_cobza_chord(buf, t, root[1:], 0.24, 0.55, rng, strum_s=0.009, brightness=0.58, damping=0.985)
            add_toba(buf, t, 0.18, rng, low_hz=68.0)
        elif i % 8 == 7:
            add_cobza(buf, t, root[0], 0.22, 0.45, rng, brightness=0.60, damping=0.985)
            add_toba(buf, t, 0.14, rng, low_hz=76.0)

    melody = (
        (0.5, 1.3, 74, 0.31),    # D5
        (2.0, 0.8, 72, 0.29),    # C5
        (3.0, 1.1, 69, 0.32),    # A4
        (4.3, 0.22, 70, 0.23),   # Bb4 grace
        (4.5, 1.4, 68, 0.33),    # G#4 (Carpathian augmented 2nd)
        (6.1, 0.9, 65, 0.30),    # F4
        (7.2, 2.2, 64, 0.28),    # E4
        # Space beats 9.5..16
        (16.5, 1.0, 65, 0.29),   # F4
        (17.7, 1.0, 68, 0.32),   # G#4
        (18.9, 1.4, 69, 0.34),   # A4
        (20.5, 0.9, 68, 0.30),   # G#4
        (21.6, 1.0, 65, 0.28),   # F4
        (22.8, 1.0, 64, 0.27),   # E4
        (24.0, 2.4, 62, 0.32),   # D4 resolve with breathing space
    )
    for b, dur_b, m, a in melody:
        add_flute(buf, b * beat, dur_b * beat, m, a, rng, breath=0.052, scoop_cents=-40.0, vib_hz=5.3)

    buf = add_space(buf, wet=0.25, decay=0.38, circular=True)
    buf = soft_limit(buf, 1.18)
    return remove_dc_and_normalize(buf, target_peak=0.52)


def gen_night() -> list[float]:
    """Spacious nocturnal doină: low breathy caval, sparse cobza harmonics, wide silence."""
    rng = random.Random(303)
    beat = 0.50
    total_beats = 24  # 12.00 s seamless loop
    buf = [0.0] * int(round(total_beats * beat * RATE))

    plucks = (
        (0.0, (45, 52, 57), 0.26, 3.6),   # A2/E3/A3
        (6.0, (52, 60), 0.16, 2.8),       # E3/C4
        (12.0, (43, 50, 57), 0.24, 3.6),  # G2/D3/A3
        (18.0, (45, 52), 0.19, 3.4),      # A2/E3
    )
    for b, notes, a, d in plucks:
        add_cobza_chord(buf, b * beat, notes, a, d, rng, strum_s=0.032, brightness=0.34, damping=0.994)

    melody = (
        (1.5, 2.4, 57, 0.28),    # A3
        (4.1, 1.3, 60, 0.27),    # C4
        (5.6, 2.5, 59, 0.25),    # B3 -> hangs in space
        # Open silence beats 8.5..13.5
        (13.5, 1.8, 64, 0.24),   # E4
        (15.5, 1.4, 62, 0.25),   # D4
        (17.1, 1.3, 60, 0.24),   # C4
        (18.6, 3.0, 57, 0.27),   # A3 deep rest
    )
    for b, dur_b, m, a in melody:
        add_flute(
            buf, b * beat, dur_b * beat, m, a, rng,
            breath=0.068, scoop_cents=-45.0, vib_hz=4.1, vib_cents=14.0,
        )

    buf = add_space(buf, wet=0.44, decay=0.54, circular=True)
    buf = soft_limit(buf, 1.12)
    return remove_dc_and_normalize(buf, target_peak=0.38)


def gen_wind() -> list[float]:
    """Soft seamless Carpathian valley wind bed (dual modulated bandpass noise)."""
    rng = random.Random(404)
    dur_s = 7.2
    n = int(round(dur_s * RATE))
    fade = int(round(1.6 * RATE))
    total = n + fade
    raw = [0.0] * total

    y1a = y2a = y1b = y2b = 0.0
    pink = 0.0
    cos = math.cos
    sin = math.sin
    inv_rate = 1.0 / RATE

    for i in range(total):
        t = i * inv_rate
        white = rng.uniform(-1.0, 1.0)
        pink = pink * 0.90 + white * 0.10

        f1 = 285.0 + 70.0 * sin(TAU * t / dur_s) + 30.0 * sin(TAU * 2.0 * t / dur_s + 0.8)
        r1 = 0.965
        bp1 = (1.0 - r1) * pink + 2.0 * r1 * cos(TAU * f1 * inv_rate) * y1a - (r1 * r1) * y2a
        y2a, y1a = y1a, bp1

        f2 = 760.0 + 130.0 * sin(TAU * t / dur_s + 2.1)
        r2 = 0.955
        bp2 = (1.0 - r2) * white + 2.0 * r2 * cos(TAU * f2 * inv_rate) * y1b - (r2 * r2) * y2b
        y2b, y1b = y1b, bp2

        swell = 0.72 + 0.28 * sin(TAU * t / dur_s + 0.4)
        raw[i] = (bp1 * 1.15 + bp2 * 0.24) * swell

    buf = raw[:n]
    for i in range(fade):
        u = i / fade
        w_head = math.sin(u * math.pi * 0.5)
        w_tail = math.cos(u * math.pi * 0.5)
        buf[i] = buf[i] * w_head + raw[n + i] * w_tail

    return remove_dc_and_normalize(buf, target_peak=0.35)


# ---------------------------------------------------------------------------
# One-shot cues (SFX)
# ---------------------------------------------------------------------------

def gen_step() -> list[float]:
    """Soft stone-bridge boot step with subtle gravel grit."""
    rng = random.Random(501)
    n = int(round(0.18 * RATE))
    buf = [0.0] * n
    lp = 0.0
    hp_prev = 0.0
    phase = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(n):
        t = i * inv_rate
        hz = 92.0 + 75.0 * exp(-t / 0.012)
        phase += TAU * hz * inv_rate
        thump = sin(phase) * exp(-t / 0.028) * 0.65

        w = rng.uniform(-1.0, 1.0)
        lp = lp * 0.62 + w * 0.38
        band = lp - hp_prev * 0.82
        hp_prev = lp
        env_grit = exp(-t / 0.024) + 0.48 * exp(-((t - 0.045) ** 2) / 0.00045)
        grit = band * env_grit * 0.55

        atk = min(1.0, t / 0.003)
        tail = 1.0 if i < n - 300 else (n - i) / 300.0
        buf[i] = (thump + grit) * atk * tail
    return remove_dc_and_normalize(buf, target_peak=0.58)


def gen_bell() -> list[float]:
    """Romanian Orthodox chapel bronze chime (clopot) with minor-third tierce."""
    rng = random.Random(502)
    dur_s = 2.6
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    nominal = 370.0  # F#4 warm chapel bell
    partials = (
        (0.500, 0.38, 0.45, 0.45),   # hum
        (1.000, 0.52, 0.65, 0.60),   # prime
        (1.189, 0.42, 0.82, 0.75),   # minor-third tierce
        (1.498, 0.28, 1.10, 0.55),   # quint
        (2.000, 0.45, 1.45, 0.90),   # nominal
        (2.756, 0.16, 2.20, 1.15),   # superquint
        (3.000, 0.14, 2.60, 0.80),   # twelfth
        (4.070, 0.10, 3.80, 1.30),   # double octave shimmer
    )
    sin = math.sin
    exp = math.exp
    inv_rate = 1.0 / RATE

    clapper_lp = 0.0
    for i in range(n):
        t = i * inv_rate
        s = 0.0
        for ratio, amp, dec, beat_hz in partials:
            f = nominal * ratio
            env = exp(-dec * t)
            s += amp * env * (0.62 * sin(TAU * f * t) + 0.38 * sin(TAU * (f + beat_hz) * t + 0.4))
        clapper_lp = clapper_lp * 0.75 + rng.uniform(-1.0, 1.0) * 0.25
        clapper = clapper_lp * exp(-t / 0.012) * 0.45
        atk = min(1.0, t / 0.005)
        tail = 1.0 if i < n - 1800 else (n - i) / 1800.0
        buf[i] = (s + clapper) * atk * tail

    buf = add_space(buf, wet=0.22, decay=0.35, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.62)


def gen_blade() -> list[float]:
    """Steel sword whoosh through air with subtle cold metallic sing."""
    rng = random.Random(503)
    dur_s = 0.32
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    y1 = y2 = 0.0
    phase = 0.0
    inv_rate = 1.0 / RATE
    cos = math.cos
    sin = math.sin
    exp = math.exp
    for i in range(n):
        t = i * inv_rate
        u = t / dur_s
        env = sin(math.pi * min(1.0, u ** 0.72)) * exp(-2.4 * u)
        freq = 360.0 + 1850.0 * sin(math.pi * min(1.0, u ** 0.65))
        r = 0.88
        w = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * w + 2.0 * r * cos(TAU * freq * inv_rate) * y1 - (r * r) * y2
        y2, y1 = y1, bp

        steel_hz = 1780.0 - 420.0 * u
        phase += TAU * steel_hz * inv_rate
        sing = sin(phase) * 0.08 * exp(-((t - 0.09) ** 2) / 0.0028)

        tail = 1.0 if i < n - 400 else (n - i) / 400.0
        buf[i] = (bp * 1.4 + sing) * env * tail
    return remove_dc_and_normalize(buf, target_peak=0.62)


def gen_impact() -> list[float]:
    """Weighty combat hit: deep body thud + crisp leather/steel cut."""
    rng = random.Random(504)
    dur_s = 0.34
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    phase = 0.0
    lp = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(n):
        t = i * inv_rate
        hz = 46.0 + 118.0 * exp(-t / 0.022)
        phase += TAU * hz * inv_rate
        thud = sin(phase) * exp(-t / 0.085) * 0.92

        w = rng.uniform(-1.0, 1.0)
        lp = lp * 0.52 + w * 0.48
        bite = lp * exp(-t / 0.026) * 0.72
        iron = (sin(TAU * 420.0 * t) * 0.22 + sin(TAU * 795.0 * t) * 0.14) * exp(-t / 0.055)
        atk = min(1.0, t / 0.0025)
        tail = 1.0 if i < n - 500 else (n - i) / 500.0
        buf[i] = (thud + bite + iron) * atk * tail
    buf = soft_limit(buf, 1.35)
    return remove_dc_and_normalize(buf, target_peak=0.72)


def gen_guard() -> list[float]:
    """Metallic steel-on-steel parry ring with crisp clash and shimmering modes."""
    rng = random.Random(505)
    dur_s = 0.60
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    modes = (
        (1140.0, 0.34, 6.2, 4.5),
        (1765.0, 0.42, 7.5, 6.0),
        (2590.0, 0.36, 9.2, 8.5),
        (3680.0, 0.24, 12.0, 11.0),
        (4920.0, 0.15, 16.0, 14.0),
        (6340.0, 0.08, 22.0, 9.0),
    )
    sin = math.sin
    exp = math.exp
    inv_rate = 1.0 / RATE
    for i in range(n):
        t = i * inv_rate
        ring = 0.0
        for f, amp, dec, beat_hz in modes:
            env = exp(-dec * t)
            ring += amp * env * (0.65 * sin(TAU * f * t) + 0.35 * sin(TAU * (f + beat_hz) * t + 0.7))
        clack = rng.uniform(-1.0, 1.0) * exp(-t / 0.0055) * 0.85
        atk = min(1.0, t / 0.0012)
        tail = 1.0 if i < n - 600 else (n - i) / 600.0
        buf[i] = (ring + clack) * atk * tail
    buf = add_space(buf, wet=0.14, decay=0.25, circular=False)
    buf = soft_limit(buf, 1.2)
    return remove_dc_and_normalize(buf, target_peak=0.68)


def gen_coin() -> list[float]:
    """Delicate twin silver coin (galben) clink."""
    rng = random.Random(506)
    dur_s = 0.48
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    sin = math.sin
    exp = math.exp
    inv_rate = 1.0 / RATE
    hits = ((0.0, 1.0, 1.0), (0.058, 0.62, 1.04))
    for onset, gain, pitch in hits:
        start_i = int(round(onset * RATE))
        for i in range(start_i, n):
            t = (i - start_i) * inv_rate
            s = (
                0.48 * sin(TAU * 3840.0 * pitch * t) * exp(-9.5 * t)
                + 0.34 * sin(TAU * 5790.0 * pitch * t + 0.3) * exp(-12.5 * t)
                + 0.18 * sin(TAU * 7960.0 * pitch * t + 1.1) * exp(-18.0 * t)
                + rng.uniform(-1.0, 1.0) * exp(-t / 0.0025) * 0.16
            )
            atk = min(1.0, t / 0.001)
            buf[i] += s * gain * atk
    for i in range(n - 500, n):
        buf[i] *= (n - i) / 500.0
    return remove_dc_and_normalize(buf, target_peak=0.56)


def gen_select() -> list[float]:
    """Subtle warm wooden cobza harmonic pluck for UI selection."""
    rng = random.Random(507)
    dur_s = 0.25
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    add_cobza(buf, 0.0, 69, 0.55, 0.24, rng, brightness=0.52, damping=0.986, circular=False)
    add_cobza(buf, 0.018, 76, 0.32, 0.22, rng, brightness=0.48, damping=0.984, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.52)


ASSETS = (
    ("village.wav", gen_village, True),
    ("duel.wav", gen_duel, True),
    ("night.wav", gen_night, True),
    ("wind.wav", gen_wind, True),
    ("step.wav", gen_step, False),
    ("bell.wav", gen_bell, False),
    ("blade.wav", gen_blade, False),
    ("impact.wav", gen_impact, False),
    ("guard.wav", gen_guard, False),
    ("coin.wav", gen_coin, False),
    ("select.wav", gen_select, False),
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
        print(f"wrote {path.relative_to(ROOT)} ({len(samples)/RATE:.2f}s, {size/1024:.1f} KiB, loop={loop}, seam={seam:.4f})")
    print(f"total: {total_bytes/1024:.1f} KiB across {len(ASSETS)} files")


if __name__ == "__main__":
    main()
