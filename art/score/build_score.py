#!/usr/bin/env python3
"""Offline Romanian folklore regional score & feedback synthesizer.

Generates 24 compact, seamless 22.05 kHz 16-bit mono WAV assets into
godot/score/assets/ using only the Python standard library (zero runtime
DSP, zero third-party dependencies, deterministic seeds).

Regions of "Jurământul celor Trei Clopote":
  - court  (Târgul cu ziduri · Clopotul Morții)
  - copper (Câmpia de Aramă · Morții pe care îi pot numi)
  - glass  (Munții de Sticlă · Oameni în oglindă)
  - beyond (Tărâmul Celălalt · Satul uitat)

Each region receives:
  - <region>_music.wav    : compact seamless exploration loop (12.0–14.4 s)
  - <region>_ambience.wav : compact seamless environment bed (8.0–8.8 s)
  - <region>_clash.wav    : compact seamless encounter/combat loop (7.68–8.0 s)

Plus 12 tactile one-shot gameplay feedback cues covering the Three Bells,
clues, seals, puzzle boards, portals, copper mechanisms, glass mirrors,
and Mărioara's loom.
"""

from pathlib import Path
import math
import random
import struct
import time

RATE = 22050
TAU = math.tau
PI = math.pi
ROOT = Path(__file__).resolve().parent.parent.parent
OUT_DIR = ROOT / "godot" / "score" / "assets"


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


def remove_dc_and_normalize(buf: list[float], target_peak: float = 0.52) -> list[float]:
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


def soft_limit(buf: list[float], drive: float = 1.12) -> list[float]:
    tanh = math.tanh
    inv = 1.0 / tanh(drive) if drive > 0.0 else 1.0
    for i, v in enumerate(buf):
        buf[i] = tanh(v * drive) * inv
    return buf


def rms_db(samples: list[float]) -> float:
    if not samples:
        return -120.0
    rms = math.sqrt(sum(s * s for s in samples) / len(samples))
    return 20.0 * math.log10(rms) if rms > 1e-6 else -120.0


def add_space(
    buf: list[float],
    wet: float = 0.28,
    decay: float = 0.42,
    circular: bool = True,
    scale: float = 1.0,
    damp: float = 0.50,
) -> list[float]:
    """Algorithmic stone/valley/ridge reverb with circular wrap for seamless loops."""
    n = len(buf)
    out = buf[:]
    taps = (
        (max(1, int(0.031 * scale * RATE)), 0.23),
        (max(1, int(0.059 * scale * RATE)), 0.18),
        (max(1, int(0.103 * scale * RATE)), 0.14),
        (max(1, int(0.167 * scale * RATE)), 0.10),
        (max(1, int(0.241 * scale * RATE)), 0.07),
    )
    for delay, gain in taps:
        g = gain * wet
        if circular:
            for i in range(n):
                out[(i + delay) % n] += buf[i] * g
        else:
            for i in range(max(0, n - delay)):
                out[i + delay] += buf[i] * g

    combs = (
        (max(1, int(0.083 * scale * RATE)), decay),
        (max(1, int(0.127 * scale * RATE)), decay * 0.91),
    )
    keep = 1.0 - damp
    for delay, fb in combs:
        comb = [0.0] * n
        lp = 0.0
        passes = 2 if circular else 1
        for _ in range(passes):
            for i in range(n):
                prev = comb[(i - delay) % n] if (circular or i >= delay) else 0.0
                lp = lp * damp + prev * keep
                comb[i] = buf[i] + lp * fb
        g = wet * 0.44
        for i in range(n):
            out[i] += comb[i] * g
    return out


# ---------------------------------------------------------------------------
# Romanian folk & world acoustic voices
# ---------------------------------------------------------------------------

def add_woodwind(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    style: str = "fluier",
    scoop_cents: float = -32.0,
    vib_hz: float = 4.6,
    vib_cents: float = 11.0,
    circular: bool = True,
) -> None:
    """Romanian woodwinds: 'fluier', 'caval' (low/breathy), 'tilinca' (overtone flute)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    rel = 0.18 if style == "tilinca" else (0.16 if style == "caval" else 0.13)
    length = int(round((dur_s + rel) * RATE))
    base_hz = midi_hz(midi)
    phase = rng.uniform(0.0, TAU)
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    if style == "caval":
        breath = 0.072
        h2, h3, h4 = 0.14, 0.11, 0.025
        atk = min(0.10, dur_s * 0.28)
    elif style == "tilinca":
        breath = 0.082
        h2, h3, h4 = 0.08, 0.19, 0.04
        atk = min(0.11, dur_s * 0.30)
    else:  # fluier
        breath = 0.044
        h2, h3, h4 = 0.22, 0.075, 0.02
        atk = min(0.075, dur_s * 0.24)

    bp_y1 = bp_y2 = 0.0
    f_air = min(RATE * 0.42, base_hz * (2.15 if style == "tilinca" else 1.85))
    r = 0.88 if style == "tilinca" else 0.85
    a1 = -2.0 * r * math.cos(TAU * f_air * inv_rate)
    a2 = r * r
    nyq = RATE * 0.45
    has_h3 = base_hz * 3.0 < nyq
    has_h4 = base_hz * 4.0 < nyq

    for i in range(length):
        t = i * inv_rate
        if t < atk:
            u = t / atk
            env = u * u * (3.0 - 2.0 * u)
        elif t < dur_s:
            u = (t - atk) / max(0.04, dur_s - atk)
            env = 0.91 + 0.09 * sin(PI * u)
        else:
            u = (t - dur_s) / rel
            env = max(0.0, (1.0 - u) * (1.0 - u)) * 0.91

        scoop = scoop_cents * exp(-t / 0.048)
        vib_depth = vib_cents * (1.0 - exp(-max(0.0, t - 0.12) / 0.19))
        vib = vib_depth * sin(TAU * vib_hz * t)
        hz = base_hz * (2.0 ** ((scoop + vib) / 1200.0))
        phase += TAU * hz * inv_rate
        if phase > TAU:
            phase -= TAU

        tone = sin(phase) + h2 * sin(2.0 * phase)
        if has_h3:
            tone += h3 * sin(3.0 * phase)
        if has_h4:
            tone += h4 * sin(4.0 * phase)

        w = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * w - a1 * bp_y1 - a2 * bp_y2
        bp_y2, bp_y1 = bp_y1, bp
        chiff = breath * (0.45 + 1.45 * exp(-t / 0.055)) * bp

        sample = (tone * 0.76 + chiff) * env * amp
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
    brightness: float = 0.50,
    damping: float = 0.992,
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
    atk_samples = 52
    inv_len = 1.0 / max(1, length)
    for i in range(length):
        cur = ring[p]
        nxt = ring[(p + 1) % period]
        ring[p] = (cur * 0.56 + nxt * 0.44) * damping
        p = (p + 1) % period

        body = body * 0.86 + cur * 0.14
        out = cur * 0.66 + body * 0.52 - prev_out * 0.06
        prev_out = cur
        if i < atk_samples:
            out *= i / atk_samples
        u = i * inv_len
        if u > 0.88:
            out *= (1.0 - u) / 0.12

        idx = start_i + i
        if circular:
            buf[idx % n] += out * amp
        elif 0 <= idx < n:
            buf[idx] += out * amp


def add_cobza_chord(
    buf: list[float],
    start_s: float,
    notes: tuple[float, ...],
    amp: float,
    dur_s: float,
    rng: random.Random,
    strum_s: float = 0.016,
    brightness: float = 0.48,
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


def add_tambal(
    buf: list[float],
    start_s: float,
    midi: float,
    amp: float,
    dur_s: float,
    rng: random.Random,
    metallic: float = 0.65,
    damping: float = 0.9945,
    circular: bool = True,
) -> None:
    """Romanian țambal (cimbalom) hammered double-string pluck with felt-mallet attack."""
    n = len(buf)
    hz = midi_hz(midi)
    period_a = max(6, int(round(RATE / hz)))
    period_b = max(6, int(round(RATE / (hz * 1.0018))))
    length = int(round(dur_s * RATE))
    start_i = int(round(start_s * RATE))

    def make_ring(period: int) -> list[float]:
        r = [0.0] * period
        lp = 0.0
        for k in range(period):
            w = rng.uniform(-1.0, 1.0)
            lp = lp * (1.0 - metallic) + w * metallic
            r[k] = lp * 0.72 + 0.36 * math.sin(TAU * k / period) + 0.14 * math.sin(2.0 * TAU * k / period)
        m = sum(r) / period
        return [v - m for v in r]

    ra = make_ring(period_a)
    rb = make_ring(period_b)
    pa = pb = 0
    board = 0.0
    inv_len = 1.0 / max(1, length)
    inv_rate = 1.0 / RATE
    exp = math.exp

    for i in range(length):
        ca = ra[pa]
        ra[pa] = (ca * 0.58 + ra[(pa + 1) % period_a] * 0.42) * damping
        pa = (pa + 1) % period_a

        cb = rb[pb]
        rb[pb] = (cb * 0.58 + rb[(pb + 1) % period_b] * 0.42) * damping
        pb = (pb + 1) % period_b

        s = 0.54 * ca + 0.46 * cb
        board = board * 0.82 + s * 0.18
        t = i * inv_rate
        mallet = rng.uniform(-0.18, 0.18) * exp(-t / 0.0045)
        out = s * 0.78 + board * 0.36 + mallet
        if i < 28:
            out *= i / 28.0
        u = i * inv_len
        if u > 0.86:
            out *= (1.0 - u) / 0.14

        idx = start_i + i
        if circular:
            buf[idx % n] += out * amp
        elif 0 <= idx < n:
            buf[idx] += out * amp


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
    length = int(round(0.30 * RATE))
    phase = 0.0
    skin_lp = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(length):
        t = i * inv_rate
        hz = low_hz + 44.0 * exp(-t / 0.024)
        phase += TAU * hz * inv_rate
        body = sin(phase) * exp(-t / 0.105)
        skin_lp = skin_lp * 0.72 + rng.uniform(-1.0, 1.0) * 0.28
        hit = skin_lp * exp(-t / 0.015) * 0.26
        atk = min(1.0, t / 0.0035)
        sample = (body + hit) * atk * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_toaca(
    buf: list[float],
    start_s: float,
    amp: float,
    rng: random.Random,
    base_hz: float = 520.0,
    circular: bool = True,
) -> None:
    """Traditional Romanian maple-wood plank (toacă) resonant strike."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(0.24 * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    lp = 0.0
    for i in range(length):
        t = i * inv_rate
        wood = (
            0.55 * sin(TAU * base_hz * t) * exp(-18.0 * t)
            + 0.34 * sin(TAU * base_hz * 1.47 * t + 0.5) * exp(-26.0 * t)
            + 0.18 * sin(TAU * base_hz * 2.71 * t + 1.1) * exp(-38.0 * t)
        )
        lp = lp * 0.55 + rng.uniform(-1.0, 1.0) * 0.45
        knock = lp * exp(-t / 0.004) * 0.42
        atk = min(1.0, t / 0.0018)
        sample = (wood + knock) * atk * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_copper_strike(
    buf: list[float],
    start_s: float,
    amp: float,
    rng: random.Random,
    base_hz: float = 290.0,
    dur_s: float = 0.72,
    circular: bool = True,
) -> None:
    """Warm damped hammered-copper plate / foundry harmonic pulse."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    modes = (
        (1.000, 0.44, 4.6),
        (1.585, 0.32, 6.2),
        (2.310, 0.24, 8.8),
        (3.420, 0.14, 13.5),
        (4.850, 0.08, 19.0),
    )
    lp = 0.0
    for i in range(length):
        t = i * inv_rate
        s = 0.0
        for ratio, a, dec in modes:
            s += a * sin(TAU * base_hz * ratio * t) * exp(-dec * t)
        lp = lp * 0.60 + rng.uniform(-1.0, 1.0) * 0.40
        impact = lp * exp(-t / 0.006) * 0.32
        atk = min(1.0, t / 0.0022)
        tail = 1.0 if i < length - 400 else (length - i) / 400.0
        sample = (s + impact) * atk * tail * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_glass_pad(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    circular: bool = True,
) -> None:
    """Translucent bowed-glass / mountain-mirror harmonic swell."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    f0 = midi_hz(midi)
    inv_rate = 1.0 / RATE
    sin = math.sin
    ph1 = rng.uniform(0.0, TAU)
    ph2 = rng.uniform(0.0, TAU)
    ph3 = rng.uniform(0.0, TAU)
    nyq = RATE * 0.44
    has_p3 = f0 * 2.756 < nyq
    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)
        env = sin(PI * u) ** 1.45
        shimmer = 0.86 + 0.14 * sin(TAU * 1.15 * t + 0.3)
        s = (
            0.58 * sin(TAU * f0 * t + ph1)
            + 0.28 * sin(TAU * (f0 * 1.0024) * t + ph2)
            + 0.14 * sin(TAU * (f0 * 2.001) * t + ph3) * shimmer
        )
        if has_p3:
            s += 0.065 * sin(TAU * (f0 * 2.756) * t + ph1) * shimmer
        sample = s * env * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_glass_drop(
    buf: list[float],
    start_s: float,
    midi: float,
    amp: float,
    dur_s: float = 1.85,
    circular: bool = True,
) -> None:
    """Crystalline high mirror-glass harmonic ping with faint echo."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    f0 = midi_hz(midi)
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    echo = int(0.34 * RATE)
    for i in range(length):
        t = i * inv_rate
        atk = min(1.0, t / 0.008)
        s = (
            0.66 * sin(TAU * f0 * t) * exp(-2.2 * t)
            + 0.24 * sin(TAU * f0 * 2.004 * t + 0.4) * exp(-3.8 * t)
            + 0.10 * sin(TAU * f0 * 3.012 * t + 1.0) * exp(-5.6 * t)
        ) * atk * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += s
            buf[(idx + echo) % n] += s * 0.24
        else:
            if 0 <= idx < n:
                buf[idx] += s
            if 0 <= idx + echo < n:
                buf[idx + echo] += s * 0.24


def add_choir_hum(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    f1_hz: float = 360.0,
    f2_hz: float = 820.0,
    circular: bool = True,
) -> None:
    """Warm, intimate closed-mouth vocal hum (doină memory pad, not spooky)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    base_hz = midi_hz(midi)
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    ph1 = rng.uniform(0.0, TAU)
    ph2 = rng.uniform(0.0, TAU)
    y1a = y2a = y1b = y2b = 0.0
    r1, r2 = 0.945, 0.930
    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)
        env = sin(PI * u) ** 1.3
        vib = 1.0 + 0.0042 * sin(TAU * 4.2 * t + 0.4)
        ph1 += TAU * base_hz * vib * 0.9982 * inv_rate
        ph2 += TAU * base_hz * vib * 1.0018 * inv_rate
        if ph1 > TAU:
            ph1 -= TAU
        if ph2 > TAU:
            ph2 -= TAU
        src = (
            0.58 * (sin(ph1) + sin(ph2))
            + 0.28 * (sin(2.0 * ph1) + sin(2.0 * ph2))
            + 0.14 * (sin(3.0 * ph1) + sin(3.0 * ph2))
        ) * 0.46 + rng.uniform(-0.05, 0.05)
        cf1 = f1_hz * (0.94 + 0.12 * sin(PI * u))
        cf2 = f2_hz * (0.92 + 0.15 * sin(PI * u))
        bp1 = (1.0 - r1) * src + 2.0 * r1 * cos(TAU * cf1 * inv_rate) * y1a - (r1 * r1) * y2a
        y2a, y1a = y1a, bp1
        bp2 = (1.0 - r2) * src + 2.0 * r2 * cos(TAU * cf2 * inv_rate) * y1b - (r2 * r2) * y2b
        y2b, y1b = y1b, bp2
        sample = (bp1 * 1.05 + bp2 * 0.45 + sin(ph1) * 0.16) * env * amp
        idx = start_i + i
        if circular:
            buf[idx % n] += sample
        elif 0 <= idx < n:
            buf[idx] += sample


def add_rain_drip(
    buf: list[float],
    start_s: float,
    base_hz: float,
    amp: float,
    circular: bool = True,
) -> None:
    """Delicate stone-courtyard eaves water droplet (pitch-rising bubble pop)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    dur_s = 0.055
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    phase = 0.0
    for i in range(length):
        t = i * inv_rate
        u = t / dur_s
        hz = base_hz * (1.0 + 0.85 * u * u)
        phase += TAU * hz * inv_rate
        env = sin(PI * u) * exp(-28.0 * t)
        idx = start_i + i
        if circular:
            buf[idx % n] += sin(phase) * env * amp
        elif 0 <= idx < n:
            buf[idx] += sin(phase) * env * amp


def make_looping_bed(
    dur_s: float,
    fade_s: float,
    rng: random.Random,
    bands: tuple[tuple[str, float, float, float, float, float], ...],
    swell_depth: float = 0.22,
    swell_phase: float = 0.4,
) -> list[float]:
    """Generate a seamless equal-power crossfaded multi-band ambient bed.

    Each band tuple: (noise_kind, center_hz, mod_hz, mod_cycles, resonance_r, gain)
      noise_kind in ('white', 'pink', 'brown')
    """
    n = int(round(dur_s * RATE))
    fade = int(round(fade_s * RATE))
    total = n + fade
    raw = [0.0] * total
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos

    state = [[0.0, 0.0] for _ in bands]
    pink = 0.0
    brown = 0.0

    for i in range(total):
        t = i * inv_rate
        w = rng.uniform(-1.0, 1.0)
        pink = pink * 0.90 + w * 0.10
        brown = brown * 0.968 + w * 0.032

        acc = 0.0
        for b_idx, (kind, f0, fmod, cyc, r, gain) in enumerate(bands):
            src = w if kind == "white" else (pink if kind == "pink" else brown)
            fc = f0 + fmod * sin(TAU * cyc * t / dur_s + b_idx * 1.7)
            y1, y2 = state[b_idx]
            bp = (1.0 - r) * src + 2.0 * r * cos(TAU * fc * inv_rate) * y1 - (r * r) * y2
            state[b_idx][1] = y1
            state[b_idx][0] = bp
            acc += bp * gain

        swell = (1.0 - swell_depth) + swell_depth * sin(TAU * t / dur_s + swell_phase)
        raw[i] = acc * swell

    buf = raw[:n]
    for i in range(fade):
        u = i / fade
        buf[i] = buf[i] * sin(u * PI * 0.5) + raw[n + i] * cos(u * PI * 0.5)
    return buf


# ---------------------------------------------------------------------------
# 1. COURT — Târgul cu ziduri · Clopotul Morții (E Phrygian)
# ---------------------------------------------------------------------------

def gen_court_music() -> list[float]:
    """12.80s E Phrygian courtyard score: muted țambal, dry cobză, watchful fluier."""
    rng = random.Random(1101)
    beat = 0.40
    total_beats = 32  # 12.80 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    # Grounding cobză fifths (Em -> F -> Dm/E -> Em)
    chords = (
        (0.0, (52, 59, 64), 0.29, 2.2),    # E3/B3/E4
        (4.0, (52, 59, 67), 0.21, 1.8),    # Em
        (8.0, (53, 60, 65), 0.28, 2.2),    # F (Phrygian bII weight)
        (12.0, (52, 59, 64), 0.22, 1.8),   # E5
        (16.0, (50, 57, 62), 0.27, 2.2),   # Dm
        (20.0, (53, 60, 65), 0.24, 1.9),   # F
        (24.0, (47, 54, 59), 0.24, 2.0),   # B5 cadence
        (28.0, (52, 59, 64), 0.30, 2.4),   # E resolve
    )
    for b, notes, a, d in chords:
        add_cobza_chord(buf, b * beat, notes, a, d, rng, strum_s=0.020, brightness=0.44, damping=0.992)

    # Muted țambal ledger-scribe arpeggios (steady civic pulse)
    tambal_seq = (
        (0.0, 64, 0.16), (1.0, 71, 0.13), (2.0, 67, 0.15), (3.0, 64, 0.12),
        (6.0, 65, 0.14), (7.0, 64, 0.12),
        (8.0, 65, 0.16), (9.0, 69, 0.13), (10.0, 67, 0.14), (11.0, 65, 0.12),
        (14.0, 64, 0.14), (15.0, 59, 0.11),
        (16.0, 62, 0.16), (17.0, 69, 0.13), (18.0, 65, 0.14), (19.0, 62, 0.12),
        (20.0, 65, 0.15), (21.0, 67, 0.13), (22.0, 65, 0.14), (23.0, 64, 0.12),
        (24.0, 59, 0.15), (25.0, 64, 0.13), (26.0, 62, 0.13),
        (28.0, 64, 0.16), (30.0, 59, 0.12),
    )
    for b, m, a in tambal_seq:
        add_tambal(buf, b * beat, m, a, 1.15, rng, metallic=0.58, damping=0.9935)

    # Questioning fluier melody with quiet courtyard pauses
    melody = (
        (1.5, 1.6, 64, 0.27),    # E4
        (3.3, 1.1, 65, 0.29),    # F4 (Phrygian sigh)
        (4.6, 1.5, 67, 0.28),    # G4
        (6.3, 2.2, 64, 0.26),    # E4
        # Quiet breathing space beats 8.8..15.5
        (16.5, 1.3, 69, 0.26),   # A4
        (18.0, 1.1, 67, 0.28),   # G4
        (19.3, 0.22, 69, 0.20),  # A4 grace
        (19.5, 1.4, 65, 0.29),   # F4
        (21.2, 1.6, 64, 0.27),   # E4
        (23.0, 1.3, 62, 0.24),   # D4
        (24.6, 2.6, 64, 0.27),   # E4 solemn settle
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="fluier", scoop_cents=-28.0)

    # Subtle distant toacă wood-tap punctuation
    for b in (0.0, 16.0):
        add_toaca(buf, b * beat, 0.08, rng, base_hz=470.0)

    buf = add_space(buf, wet=0.30, decay=0.40, circular=True, scale=0.88)
    buf = soft_limit(buf, 1.14)
    return remove_dc_and_normalize(buf, target_peak=0.48)


def gen_court_ambience() -> list[float]:
    """8.00s walled-town stone courtyard air, eaves rain drips & timber creak."""
    rng = random.Random(1102)
    dur_s = 8.0
    buf = make_looping_bed(
        dur_s, 1.6, rng,
        bands=(
            ("brown", 185.0, 32.0, 1.0, 0.968, 1.55),  # stone courtyard air
            ("pink", 520.0, 75.0, 2.0, 0.945, 0.42),   # narrow lane draft
            ("white", 1680.0, 180.0, 1.0, 0.91, 0.09), # damp stone hiss
        ),
        swell_depth=0.20,
    )
    # Soft rhythmic eaves rain drips (echoes court.bell_guardian!)
    for t_s, hz, a in (
        (0.75, 1180.0, 0.065),
        (1.92, 1340.0, 0.048),
        (3.40, 1060.0, 0.060),
        (4.85, 1290.0, 0.044),
        (6.18, 1140.0, 0.058),
        (7.32, 1410.0, 0.042),
    ):
        add_rain_drip(buf, t_s, hz, a)

    # Distant muted bronze resonance in the town air
    add_glass_pad(buf, 2.2, 4.2, 52, 0.032, rng)
    buf = add_space(buf, wet=0.26, decay=0.34, circular=True, scale=0.82)
    return remove_dc_and_normalize(buf, target_peak=0.34)


def gen_court_clash() -> list[float]:
    """7.68s taut E Phrygian confrontation: insistent cobză, toacă, țambal & fluier."""
    rng = random.Random(1103)
    beat = 0.24
    total_beats = 32  # 7.68 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    for i in range(total_beats):
        t = i * beat
        bar = i // 8
        root = (52, 59, 64) if bar in (0, 3) else ((53, 60, 65) if bar == 1 else (50, 57, 62))
        if i % 4 == 0:
            add_cobza_chord(buf, t, root, 0.34, 0.72, rng, strum_s=0.009, brightness=0.60, damping=0.987)
            add_toba(buf, t, 0.28, rng, low_hz=56.0)
        elif i % 4 == 2:
            add_cobza_chord(buf, t, root[1:], 0.22, 0.48, rng, strum_s=0.008, brightness=0.58, damping=0.984)
            add_toaca(buf, t, 0.16, rng, base_hz=540.0 if bar % 2 == 0 else 495.0)
        elif i % 8 == 7:
            add_toba(buf, t, 0.16, rng, low_hz=72.0)
            add_tambal(buf, t, root[2] + 12, 0.16, 0.40, rng, metallic=0.70, damping=0.988)

    # Urgent țambal double-hits
    for b, m in ((1.0, 76), (3.0, 77), (5.0, 76), (9.0, 77), (11.0, 79), (17.0, 74), (19.0, 76), (25.0, 71), (27.0, 76)):
        add_tambal(buf, b * beat, m, 0.17, 0.55, rng, metallic=0.68, damping=0.990)

    # Sharp E Phrygian fluier warning phrases
    melody = (
        (0.5, 1.2, 76, 0.28),    # E5
        (2.0, 1.0, 77, 0.30),    # F5
        (3.2, 1.2, 74, 0.28),    # D5
        (4.6, 1.8, 71, 0.27),    # B4
        (16.5, 1.1, 74, 0.28),   # D5
        (17.8, 1.1, 77, 0.31),   # F5
        (19.1, 1.4, 76, 0.30),   # E5
        (20.8, 1.1, 72, 0.27),   # C5
        (22.1, 1.2, 71, 0.26),   # B4
        (23.5, 2.2, 64, 0.28),   # E4
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="fluier", scoop_cents=-36.0, vib_hz=5.4)

    buf = add_space(buf, wet=0.22, decay=0.32, circular=True, scale=0.80)
    buf = soft_limit(buf, 1.18)
    return remove_dc_and_normalize(buf, target_peak=0.52)


# ---------------------------------------------------------------------------
# 2. COPPER — Câmpia de Aramă · Morții pe care îi pot numi (D Dorian / Bronze)
# ---------------------------------------------------------------------------

def gen_copper_music() -> list[float]:
    """12.00s grounded D Dorian copper-floodplain score: bronze drone, warm caval, foundry pulse."""
    rng = random.Random(2201)
    beat = 0.40
    total_beats = 30  # 12.00 s (five 6-beat measures — swaying river & bellows feel)
    n = int(round(total_beats * beat * RATE))
    buf = [0.0] * n
    dur_s = total_beats * beat
    inv_rate = 1.0 / RATE
    sin = math.sin

    # Low warm copper/buhai drone breath (D2 + A2)
    f_d2 = midi_hz(38)
    f_a2 = midi_hz(45)
    for i in range(n):
        t = i * inv_rate
        swell = 0.72 + 0.28 * sin(TAU * t / dur_s + 0.3)
        bellows = 0.85 + 0.15 * sin(TAU * 5.0 * t / dur_s)
        buf[i] += (0.068 * sin(TAU * f_d2 * t) + 0.045 * sin(TAU * f_a2 * t + 0.6)) * swell * bellows

    # Sturdy low cobză chords (6-beat river-levee sway)
    chords = (
        (0.0, (50, 57, 62), 0.31, 2.2),   # D5
        (6.0, (48, 55, 60), 0.28, 2.2),   # C5
        (12.0, (46, 53, 58), 0.29, 2.2),  # Bb5
        (18.0, (45, 52, 57), 0.28, 2.1),  # A5
        (24.0, (50, 57, 62), 0.31, 2.4),  # D5
    )
    for b, notes, a, d in chords:
        add_cobza_chord(buf, b * beat, notes, a, d, rng, strum_s=0.019, brightness=0.42, damping=0.993)

    # Gentle foundry copper pulse & warm frame drum
    for measure in range(5):
        base = measure * 6.0
        add_toba(buf, base * beat, 0.20, rng, low_hz=50.0)
        add_copper_strike(buf, (base + 3.0) * beat, 0.105, rng, base_hz=293.66 if measure % 2 == 0 else 220.0, dur_s=0.85)

    # Warm, resolute low caval melody
    melody = (
        (0.8, 1.9, 57, 0.30),    # A3
        (2.9, 1.3, 60, 0.29),    # C4
        (4.4, 2.1, 62, 0.32),    # D4
        (7.0, 1.3, 64, 0.29),    # E4
        (8.5, 2.2, 62, 0.28),    # D4
        # Breathing marsh silence beats 11..15.5
        (15.5, 1.6, 65, 0.29),   # F4
        (17.3, 1.3, 64, 0.28),   # E4
        (18.8, 1.6, 62, 0.30),   # D4
        (20.6, 1.3, 60, 0.27),   # C4
        (22.1, 1.5, 57, 0.28),   # A3
        (24.0, 3.0, 62, 0.31),   # D4 grounded home
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="caval", scoop_cents=-38.0, vib_hz=4.2, vib_cents=12.0)

    buf = add_space(buf, wet=0.32, decay=0.44, circular=True, scale=1.05, damp=0.56)
    buf = soft_limit(buf, 1.14)
    return remove_dc_and_normalize(buf, target_peak=0.49)


def gen_copper_ambience() -> list[float]:
    """8.00s floodplain sluice water, marsh reeds & distant warm hearth bellows."""
    rng = random.Random(2202)
    dur_s = 8.0
    buf = make_looping_bed(
        dur_s, 1.8, rng,
        bands=(
            ("brown", 160.0, 28.0, 1.0, 0.962, 1.90),  # deep sluice rush
            ("pink", 480.0, 95.0, 2.0, 0.920, 0.85),   # floodwater wash
            ("pink", 1450.0, 240.0, 3.0, 0.905, 0.34), # marsh reed rustle
            ("white", 2650.0, 310.0, 2.0, 0.88, 0.10), # water spray & embers
        ),
        swell_depth=0.18,
    )
    # Subtle periodic hearth-bellows sigh (twice per loop)
    n = len(buf)
    inv_rate = 1.0 / RATE
    for start_s in (1.4, 5.4):
        s_i = int(start_s * RATE)
        l = int(1.35 * RATE)
        lp = 0.0
        for i in range(l):
            u = i / l
            w = rng.uniform(-1.0, 1.0)
            lp = lp * 0.84 + w * 0.16
            env = (math.sin(PI * u) ** 1.6) * 0.055
            buf[(s_i + i) % n] += lp * env

    buf = add_space(buf, wet=0.20, decay=0.30, circular=True, scale=0.95)
    return remove_dc_and_normalize(buf, target_peak=0.38)


def gen_copper_clash() -> list[float]:
    """7.68s driving D Carpathian Hijaz foundry/levee confrontation."""
    rng = random.Random(2203)
    beat = 0.24
    total_beats = 32  # 7.68 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    for i in range(total_beats):
        t = i * beat
        bar = i // 8
        root = (50, 57, 62) if bar in (0, 1) else ((48, 55, 60) if bar == 2 else (45, 52, 57))
        if i % 4 == 0:
            add_cobza_chord(buf, t, root, 0.34, 0.78, rng, strum_s=0.010, brightness=0.58, damping=0.988)
            add_toba(buf, t, 0.32, rng, low_hz=48.0)
        elif i % 4 == 2:
            add_copper_strike(buf, t, 0.17, rng, base_hz=330.0 if bar % 2 == 0 else 293.66, dur_s=0.36)
            add_toba(buf, t, 0.18, rng, low_hz=64.0)
        elif i % 8 == 6:
            add_cobza(buf, t, root[0], 0.22, 0.42, rng, brightness=0.56, damping=0.986)

    # Fierce low-mid caval Hijaz call
    melody = (
        (0.5, 1.3, 69, 0.31),    # A4
        (2.0, 1.0, 68, 0.32),    # G#4 (Carpathian tension)
        (3.2, 1.1, 65, 0.30),    # F4
        (4.5, 1.8, 64, 0.28),    # E4
        (16.5, 1.2, 65, 0.30),   # F4
        (17.9, 1.1, 68, 0.33),   # G#4
        (19.2, 1.5, 69, 0.33),   # A4
        (21.0, 1.0, 65, 0.29),   # F4
        (22.2, 1.1, 64, 0.28),   # E4
        (23.6, 2.3, 62, 0.31),   # D4
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="caval", scoop_cents=-42.0, vib_hz=5.0)

    buf = add_space(buf, wet=0.24, decay=0.36, circular=True, scale=0.95)
    buf = soft_limit(buf, 1.18)
    return remove_dc_and_normalize(buf, target_peak=0.52)


# ---------------------------------------------------------------------------
# 3. GLASS — Munții de Sticlă · Oameni în oglindă (A Frost-Dorian, eerie air)
# ---------------------------------------------------------------------------

def gen_glass_music() -> list[float]:
    """13.60s sparse crystalline ridge score with wide eerie silences."""
    rng = random.Random(3301)
    beat = 0.40
    total_beats = 34  # 13.60 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    # Slow bowed-glass mirror swells (wide pauses between chords)
    pads = (
        (0.0, 9.0, (57, 64, 69), 0.14),     # A3/E4/A4 open fifth
        (11.0, 8.5, (55, 62, 66), 0.13),    # G/D/F# (crystalline Lydian lift)
        (22.5, 9.5, (53, 60, 64), 0.13),    # F/C/E -> drifts back to A
    )
    for b0, d_b, notes, amp in pads:
        for idx, m in enumerate(notes):
            add_glass_pad(buf, (b0 + idx * 0.35) * beat, d_b * beat, m, amp * (1.0 - 0.12 * idx), rng)

    # Sparse brittle mirror-glass drops
    for b, m, a in (
        (1.2, 81, 0.11),   # A5
        (6.4, 76, 0.095),  # E5
        (13.0, 78, 0.105), # F#5
        (19.6, 74, 0.090), # D5
        (26.0, 76, 0.100), # E5
    ):
        add_glass_drop(buf, b * beat, m, a, dur_s=2.1)

    # Solitary distant tilincă (overtone flute) phrases separated by genuine stillness
    melody = (
        (2.5, 2.0, 69, 0.22),    # A4
        (4.8, 1.5, 72, 0.23),    # C5
        (6.6, 2.4, 71, 0.20),    # B4 -> hangs in icy air
        # Open eerie silence beats 9.5..21.0
        (21.5, 1.8, 76, 0.21),   # E5
        (23.6, 1.5, 74, 0.21),   # D5
        (25.4, 1.4, 72, 0.20),   # C5
        (27.2, 2.8, 69, 0.22),   # A4 dissolves into wind
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="tilinca", scoop_cents=-24.0, vib_hz=4.0, vib_cents=9.0)

    buf = add_space(buf, wet=0.46, decay=0.56, circular=True, scale=1.35, damp=0.38)
    buf = soft_limit(buf, 1.10)
    return remove_dc_and_normalize(buf, target_peak=0.42)


def gen_glass_ambience() -> list[float]:
    """8.40s Nefârtatul high-ridge whistling wind & faint crystalline frost shimmer."""
    rng = random.Random(3302)
    dur_s = 8.4
    buf = make_looping_bed(
        dur_s, 1.8, rng,
        bands=(
            ("brown", 240.0, 55.0, 1.0, 0.966, 1.35),  # mountain abyss wind
            ("pink", 740.0, 210.0, 1.0, 0.974, 0.55),  # whistling rock-fissure gust
            ("white", 2350.0, 420.0, 2.0, 0.935, 0.16),# crisp frozen air
        ),
        swell_depth=0.28,
        swell_phase=1.1,
    )
    # Barely-there wind-excited glass overtone across the ridge
    add_glass_pad(buf, 0.8, 5.6, 76, 0.036, rng)
    add_glass_pad(buf, 4.2, 4.8, 81, 0.026, rng)
    buf = add_space(buf, wet=0.34, decay=0.44, circular=True, scale=1.25, damp=0.36)
    return remove_dc_and_normalize(buf, target_peak=0.35)


def gen_glass_clash() -> list[float]:
    """7.80s razor-tense A minor / aug-2nd mountain confrontation (5-beat pulse)."""
    rng = random.Random(3303)
    beat = 0.26
    total_beats = 30  # 7.80 s (six 5-beat bars — off-kilter ridge footing!)
    buf = [0.0] * int(round(total_beats * beat * RATE))

    for i in range(total_beats):
        t = i * beat
        bar = i // 5
        sub = i % 5
        root = (57, 64, 69) if bar in (0, 2, 5) else ((53, 60, 65) if bar in (1, 3) else (52, 59, 64))
        if sub == 0:
            add_cobza_chord(buf, t, root, 0.30, 0.72, rng, strum_s=0.008, brightness=0.64, damping=0.986)
            add_toba(buf, t, 0.26, rng, low_hz=58.0)
        elif sub == 3:
            add_tambal(buf, t, root[2] + 12, 0.19, 0.45, rng, metallic=0.76, damping=0.990)
            add_toba(buf, t, 0.16, rng, low_hz=74.0)
        elif sub == 2:
            add_glass_drop(buf, t, root[2] + 12, 0.11, dur_s=0.55)

    # Tense bowed-glass swells under the action
    add_glass_pad(buf, 0.0, 3.8, 69, 0.12, rng)
    add_glass_pad(buf, 3.8, 4.0, 68, 0.12, rng)

    # Piercing tilincă mountain calls
    melody = (
        (0.5, 1.3, 76, 0.27),    # E5
        (2.0, 1.1, 75, 0.28),    # D#5 (sharp ridge tension)
        (3.3, 1.5, 72, 0.27),    # C5
        (10.5, 1.2, 74, 0.27),   # D5
        (12.0, 1.2, 76, 0.29),   # E5
        (15.5, 1.4, 81, 0.28),   # A5
        (17.2, 1.1, 76, 0.27),   # E5
        (18.6, 1.3, 75, 0.28),   # D#5
        (20.2, 1.4, 72, 0.26),   # C5
        (22.0, 2.4, 69, 0.28),   # A4
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="tilinca", scoop_cents=-30.0, vib_hz=5.5)

    buf = add_space(buf, wet=0.30, decay=0.40, circular=True, scale=1.20, damp=0.40)
    buf = soft_limit(buf, 1.16)
    return remove_dc_and_normalize(buf, target_peak=0.50)


# ---------------------------------------------------------------------------
# 4. BEYOND — Tărâmul Celălalt · Satul uitat (C# Dorian — shadow of Valley D)
# ---------------------------------------------------------------------------

def gen_beyond_music() -> list[float]:
    """14.40s tender uncanny shadow of the Valley motif in C# Dorian with eerie silences."""
    rng = random.Random(4401)
    beat = 0.60
    total_beats = 24  # 14.40 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    # Muted cobză memory chords (C# Dorian — exact half-step shadow of Valley D Dorian!)
    chords = (
        (0.0, (49, 56, 61), 0.25, 3.2),   # C#3/G#3/C#4
        (6.0, (47, 54, 59), 0.22, 3.0),   # B2/F#3/B3
        (12.0, (45, 52, 57), 0.24, 3.2),  # A2/E3/A3
        (18.0, (44, 51, 56), 0.23, 3.0),  # G#2/D#3/G#3
    )
    for b, notes, a, d in chords:
        add_cobza_chord(buf, b * beat, notes, a, d, rng, strum_s=0.030, brightness=0.34, damping=0.994)

    # Gentle wooden loom-shuttle / distant toacă quiet heartbeat
    for b, hz in ((0.0, 440.0), (4.0, 510.0), (12.0, 440.0), (16.0, 510.0)):
        add_toaca(buf, b * beat, 0.085, rng, base_hz=hz)

    # Warm, tender human doină hum (remembrance, never cheap horror)
    add_choir_hum(buf, 0.4 * beat, 7.6 * beat, 56, 0.12, rng, f1_hz=350.0, f2_hz=790.0)   # G#3
    add_choir_hum(buf, 1.0 * beat, 7.0 * beat, 61, 0.10, rng, f1_hz=390.0, f2_hz=860.0)   # C#4
    add_choir_hum(buf, 12.4 * beat, 7.8 * beat, 52, 0.11, rng, f1_hz=340.0, f2_hz=760.0)  # E3
    add_choir_hum(buf, 13.0 * beat, 7.2 * beat, 59, 0.10, rng, f1_hz=380.0, f2_hz=840.0)  # B3

    # Fragmented caval echo of the Valley melody transposed down a semitone (D->C#)
    melody = (
        (1.2, 1.6, 61, 0.25),    # C#4 (shadow of Valley D4)
        (3.0, 1.0, 64, 0.26),    # E4  (shadow of Valley F4)
        (4.2, 1.3, 66, 0.27),    # F#4 (shadow of Valley G4)
        (5.7, 2.2, 68, 0.26),    # G#4 -> breaks off into silence...
        # Eerie open silence beats 8.2..13.5
        (13.8, 1.4, 66, 0.24),   # F#4
        (15.5, 1.2, 64, 0.25),   # E4
        (17.0, 1.3, 63, 0.23),   # D#4
        (18.6, 2.8, 61, 0.26),   # C#4 quiet homecoming
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="caval", scoop_cents=-44.0, vib_hz=3.9, vib_cents=13.0)

    buf = add_space(buf, wet=0.44, decay=0.54, circular=True, scale=1.22, damp=0.52)
    buf = soft_limit(buf, 1.10)
    return remove_dc_and_normalize(buf, target_peak=0.43)


def gen_beyond_ambience() -> list[float]:
    """8.80s hushed twilight air over the inverted well & dry channel."""
    rng = random.Random(4402)
    dur_s = 8.8
    buf = make_looping_bed(
        dur_s, 2.0, rng,
        bands=(
            ("brown", 145.0, 22.0, 1.0, 0.972, 1.45),  # hollow well / dry channel air
            ("pink", 390.0, 52.0, 1.0, 0.960, 0.45),   # dusk breeze under eaves
            ("white", 1320.0, 160.0, 2.0, 0.925, 0.08),# woven linen flutter
        ),
        swell_depth=0.22,
        swell_phase=2.0,
    )
    # Two distant hollow water-well drips echoing from below
    add_rain_drip(buf, 2.35, 780.0, 0.055)
    add_rain_drip(buf, 6.60, 720.0, 0.048)
    # Faint warm C#3 hum of the inverted belfry
    add_glass_pad(buf, 1.2, 5.8, 49, 0.036, rng)
    buf = add_space(buf, wet=0.38, decay=0.48, circular=True, scale=1.18, damp=0.50)
    return remove_dc_and_normalize(buf, target_peak=0.33)


def gen_beyond_clash() -> list[float]:
    """8.00s solemn C# Hijaz confrontation (two pages, dry sluice, Old Zmeu's bell rope)."""
    rng = random.Random(4403)
    beat = 0.25
    total_beats = 32  # 8.00 s
    buf = [0.0] * int(round(total_beats * beat * RATE))

    for i in range(total_beats):
        t = i * beat
        bar = i // 8
        root = (49, 56, 61) if bar in (0, 3) else ((47, 54, 59) if bar == 1 else (44, 51, 56))
        if i % 4 == 0:
            add_cobza_chord(buf, t, root, 0.32, 0.82, rng, strum_s=0.011, brightness=0.52, damping=0.990)
            add_toba(buf, t, 0.30, rng, low_hz=46.0)
        elif i % 4 == 2:
            add_toaca(buf, t, 0.19, rng, base_hz=450.0 if bar % 2 == 0 else 520.0)
        elif i % 8 == 6:
            add_copper_strike(buf, t, 0.13, rng, base_hz=277.18, dur_s=0.45)  # C#4 bronze hum

    # Tense vocal-hum drone beneath the standoff
    add_choir_hum(buf, 0.0, 4.0, 56, 0.12, rng, f1_hz=370.0, f2_hz=840.0)
    add_choir_hum(buf, 4.0, 4.0, 55, 0.12, rng, f1_hz=360.0, f2_hz=810.0)

    # Solemn C# Hijaz caval
    melody = (
        (0.5, 1.3, 68, 0.30),    # G#4
        (2.0, 1.1, 67, 0.31),    # G4 (Hijaz pull)
        (3.3, 1.1, 64, 0.29),    # E4
        (4.6, 1.8, 63, 0.27),    # D#4
        (16.5, 1.2, 64, 0.29),   # E4
        (17.9, 1.1, 67, 0.32),   # G4
        (19.2, 1.5, 68, 0.32),   # G#4
        (21.0, 1.0, 64, 0.28),   # E4
        (22.2, 1.1, 63, 0.27),   # D#4
        (23.6, 2.4, 61, 0.31),   # C#4
    )
    for b, d_b, m, a in melody:
        add_woodwind(buf, b * beat, d_b * beat, m, a, rng, style="caval", scoop_cents=-40.0, vib_hz=4.8)

    buf = add_space(buf, wet=0.30, decay=0.42, circular=True, scale=1.10, damp=0.48)
    buf = soft_limit(buf, 1.16)
    return remove_dc_and_normalize(buf, target_peak=0.51)


# ---------------------------------------------------------------------------
# 5. Gameplay Feedback One-Shot Cues (12 bespoke cues)
# ---------------------------------------------------------------------------

def _synth_bell(
    dur_s: float,
    nominal_hz: float,
    partials: tuple[tuple[float, float, float, float], ...],
    seed: int,
    choke_s: float = -1.0,
    wet: float = 0.24,
) -> list[float]:
    rng = random.Random(seed)
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    sin = math.sin
    exp = math.exp
    inv_rate = 1.0 / RATE
    clapper_lp = 0.0
    for i in range(n):
        t = i * inv_rate
        s = 0.0
        for ratio, amp, dec, beat_hz in partials:
            f = nominal_hz * ratio
            env = exp(-dec * t)
            s += amp * env * (0.62 * sin(TAU * f * t) + 0.38 * sin(TAU * (f + beat_hz) * t + 0.4))
        clapper_lp = clapper_lp * 0.74 + rng.uniform(-1.0, 1.0) * 0.26
        clapper = clapper_lp * exp(-t / 0.011) * 0.42
        atk = min(1.0, t / 0.0045)
        gate = 1.0
        if choke_s > 0.0 and t > choke_s:
            # Choked/muffled bell: bright upper overtones die quickly, leaving hollow breath
            gate = exp(-(t - choke_s) / 0.085)
        tail = 1.0 if i < n - 1400 else (n - i) / 1400.0
        buf[i] = (s * gate + clapper) * atk * tail
    if choke_s > 0.0:
        # Add eerie hollow wind breath right after the choked strike
        y1 = y2 = 0.0
        r = 0.94
        c = math.cos(TAU * (nominal_hz * 0.75) * inv_rate)
        for i in range(n):
            t = i * inv_rate
            if t > choke_s - 0.04:
                u = min(1.0, (t - (choke_s - 0.04)) / max(0.1, dur_s - choke_s))
                w = rng.uniform(-1.0, 1.0)
                bp = (1.0 - r) * w + 2.0 * r * c * y1 - (r * r) * y2
                y2, y1 = y1, bp
                buf[i] += bp * math.sin(PI * u) * 0.22
    buf = add_space(buf, wet=wet, decay=0.34, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.60)


def gen_bell_life() -> list[float]:
    """Clopotul Vieții: warm luminous open-fifth/major-6th chapel bronze toll (A4)."""
    return _synth_bell(
        dur_s=1.90,
        nominal_hz=440.0,
        partials=(
            (0.500, 0.34, 0.60, 0.40),   # hum A3
            (1.000, 0.54, 0.85, 0.55),   # prime A4
            (1.260, 0.36, 1.05, 0.65),   # warm major third C#5
            (1.498, 0.34, 1.15, 0.50),   # open fifth E5
            (2.000, 0.38, 1.60, 0.80),   # octave A5
            (2.996, 0.14, 2.60, 0.90),   # bright twelfth
        ),
        seed=5101,
    )


def gen_bell_death() -> list[float]:
    """Clopotul Morții: solemn darker bronze toll with minor-third tierce (E4)."""
    return _synth_bell(
        dur_s=2.10,
        nominal_hz=329.63,
        partials=(
            (0.500, 0.46, 0.48, 0.35),   # deep hum E3
            (1.000, 0.54, 0.72, 0.50),   # prime E4
            (1.189, 0.45, 0.88, 0.72),   # solemn minor-third G4
            (1.498, 0.26, 1.20, 0.55),   # quint B4
            (2.000, 0.36, 1.65, 0.85),   # nominal E5
            (2.756, 0.14, 2.40, 1.05),   # dark metallic upper
        ),
        seed=5102,
    )


def gen_bell_covenant() -> list[float]:
    """Clopotul Învoielii: twin balanced bronze bells settling into a shared fifth (D4 + A4)."""
    a = _synth_bell(
        dur_s=2.20,
        nominal_hz=293.66,  # D4
        partials=(
            (0.500, 0.38, 0.52, 0.40),
            (1.000, 0.50, 0.76, 0.55),
            (1.498, 0.36, 0.98, 0.50),
            (2.000, 0.36, 1.45, 0.75),
        ),
        seed=5103,
        wet=0.22,
    )
    b = _synth_bell(
        dur_s=2.05,
        nominal_hz=440.0,   # A4 answers 0.15s later
        partials=(
            (0.500, 0.30, 0.58, 0.42),
            (1.000, 0.46, 0.86, 0.52),
            (1.498, 0.28, 1.15, 0.60),
            (2.000, 0.30, 1.65, 0.82),
        ),
        seed=5104,
        wet=0.20,
    )
    off = int(0.15 * RATE)
    for i, s in enumerate(b):
        if off + i < len(a):
            a[off + i] += s * 0.76
    return remove_dc_and_normalize(a, target_peak=0.62)


def gen_bell_absent() -> list[float]:
    """A treia bătaie lipsă: bronze strike that chokes into hollow silence."""
    return _synth_bell(
        dur_s=1.65,
        nominal_hz=349.23,  # F4 unresolved
        partials=(
            (0.500, 0.36, 0.55, 0.45),
            (1.000, 0.52, 0.78, 0.60),
            (1.189, 0.40, 0.95, 0.80),
            (1.414, 0.24, 1.30, 0.95),   # eerie tritone edge
            (2.000, 0.34, 1.65, 0.90),
        ),
        seed=5105,
        choke_s=0.26,
        wet=0.16,
    )


def gen_clue_found() -> list[float]:
    """Subtle discovery chime: warm țambal + cobză rising fifth."""
    rng = random.Random(5106)
    dur_s = 0.75
    buf = [0.0] * int(round(dur_s * RATE))
    add_tambal(buf, 0.00, 69, 0.46, 0.62, rng, metallic=0.62, damping=0.992, circular=False)  # A4
    add_tambal(buf, 0.095, 76, 0.42, 0.60, rng, metallic=0.60, damping=0.992, circular=False) # E5
    add_cobza(buf, 0.00, 57, 0.24, 0.55, rng, brightness=0.48, damping=0.990, circular=False) # A3 warmth
    buf = add_space(buf, wet=0.20, decay=0.30, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.56)


def gen_seal_stamp() -> list[float]:
    """Tactile wax/wood seal confirmation: wooden press thump + warm open-fifth settle."""
    rng = random.Random(5107)
    dur_s = 0.55
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    add_toba(buf, 0.0, 0.52, rng, low_hz=74.0, circular=False)
    add_toaca(buf, 0.008, 0.38, rng, base_hz=420.0, circular=False)
    add_cobza_chord(buf, 0.045, (62, 69), 0.36, 0.48, rng, strum_s=0.014, brightness=0.45, damping=0.989, circular=False)
    # Brief paper rustle
    lp = 0.0
    for i in range(int(0.11 * RATE)):
        t = i / RATE
        lp = lp * 0.55 + rng.uniform(-1.0, 1.0) * 0.45
        buf[i] += lp * math.exp(-t / 0.028) * 0.16
    return remove_dc_and_normalize(buf, target_peak=0.60)


def gen_board_step() -> list[float]:
    """Crisp tactile wood-and-latch click for puzzle board actions."""
    rng = random.Random(5108)
    dur_s = 0.20
    buf = [0.0] * int(round(dur_s * RATE))
    add_toaca(buf, 0.0, 0.58, rng, base_hz=640.0, circular=False)
    add_cobza(buf, 0.012, 74, 0.22, 0.16, rng, brightness=0.55, damping=0.982, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.54)


def gen_board_warn() -> list[float]:
    """Soft, non-punishing muffled wooden double-knock for board obstacles/warnings."""
    rng = random.Random(5109)
    dur_s = 0.34
    buf = [0.0] * int(round(dur_s * RATE))
    add_toaca(buf, 0.00, 0.52, rng, base_hz=330.0, circular=False)
    add_toaca(buf, 0.095, 0.44, rng, base_hz=285.0, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.52)


def gen_portal_step() -> list[float]:
    """Threshold crossing: soft air-shift whoosh + wooden step + faint bronze harmonic."""
    rng = random.Random(5110)
    dur_s = 0.85
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    y1 = y2 = 0.0
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    for i in range(n):
        t = i * inv_rate
        u = t / dur_s
        f = 220.0 + 520.0 * sin(PI * u)
        r = 0.92
        w = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * w + 2.0 * r * cos(TAU * f * inv_rate) * y1 - (r * r) * y2
        y2, y1 = y1, bp
        buf[i] += bp * (sin(PI * u) ** 1.4) * 0.42
    add_toba(buf, 0.08, 0.28, rng, low_hz=62.0, circular=False)
    add_glass_drop(buf, 0.18, 69, 0.18, dur_s=0.65, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.55)


def gen_copper_forge() -> list[float]:
    """Resonant struck copper plate + brief foundry bellows hiss."""
    rng = random.Random(5111)
    dur_s = 0.68
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    add_copper_strike(buf, 0.0, 0.72, rng, base_hz=311.13, dur_s=0.66, circular=False)
    add_copper_strike(buf, 0.055, 0.34, rng, base_hz=466.16, dur_s=0.58, circular=False)
    # Brief steam/bellows breath
    lp = 0.0
    for i in range(int(0.24 * RATE)):
        t = i / RATE
        lp = lp * 0.65 + rng.uniform(-1.0, 1.0) * 0.35
        buf[i] += lp * math.exp(-t / 0.08) * 0.18
    return remove_dc_and_normalize(buf, target_peak=0.62)


def gen_glass_chime() -> list[float]:
    """Translucent two-partial mirror-glass ring for lamp/mirror/reflection cues."""
    dur_s = 0.92
    buf = [0.0] * int(round(dur_s * RATE))
    add_glass_drop(buf, 0.00, 76, 0.56, dur_s=0.90, circular=False)  # E5
    add_glass_drop(buf, 0.07, 83, 0.38, dur_s=0.82, circular=False)  # B5
    buf = add_space(buf, wet=0.26, decay=0.34, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.56)


def gen_loom_shuttle() -> list[float]:
    """Wooden loom shuttle slide + taut warp-thread pluck + beater tap."""
    rng = random.Random(5113)
    dur_s = 0.45
    n = int(round(dur_s * RATE))
    buf = [0.0] * n
    # Soft wooden shuttle glide
    y1 = y2 = 0.0
    inv_rate = 1.0 / RATE
    for i in range(int(0.16 * RATE)):
        t = i * inv_rate
        u = t / 0.16
        f = 750.0 + 480.0 * u
        r = 0.89
        w = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * w + 2.0 * r * math.cos(TAU * f * inv_rate) * y1 - (r * r) * y2
        y2, y1 = y1, bp
        buf[i] += bp * math.sin(PI * u) * 0.35
    add_cobza(buf, 0.06, 68, 0.42, 0.36, rng, brightness=0.52, damping=0.988, circular=False)
    add_toaca(buf, 0.155, 0.46, rng, base_hz=490.0, circular=False)
    return remove_dc_and_normalize(buf, target_peak=0.56)


ASSETS = (
    # Regional exploration loops
    ("court_music.wav", gen_court_music, True),
    ("copper_music.wav", gen_copper_music, True),
    ("glass_music.wav", gen_glass_music, True),
    ("beyond_music.wav", gen_beyond_music, True),
    # Regional ambience beds
    ("court_ambience.wav", gen_court_ambience, True),
    ("copper_ambience.wav", gen_copper_ambience, True),
    ("glass_ambience.wav", gen_glass_ambience, True),
    ("beyond_ambience.wav", gen_beyond_ambience, True),
    # Regional encounter/combat loops
    ("court_clash.wav", gen_court_clash, True),
    ("copper_clash.wav", gen_copper_clash, True),
    ("glass_clash.wav", gen_glass_clash, True),
    ("beyond_clash.wav", gen_beyond_clash, True),
    # Gameplay feedback one-shots
    ("bell_life.wav", gen_bell_life, False),
    ("bell_death.wav", gen_bell_death, False),
    ("bell_covenant.wav", gen_bell_covenant, False),
    ("bell_absent.wav", gen_bell_absent, False),
    ("clue_found.wav", gen_clue_found, False),
    ("seal_stamp.wav", gen_seal_stamp, False),
    ("board_step.wav", gen_board_step, False),
    ("board_warn.wav", gen_board_warn, False),
    ("portal_step.wav", gen_portal_step, False),
    ("copper_forge.wav", gen_copper_forge, False),
    ("glass_chime.wav", gen_glass_chime, False),
    ("loom_shuttle.wav", gen_loom_shuttle, False),
)


def main() -> None:
    t0 = time.monotonic()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    total_bytes = 0
    max_seam = 0.0
    for filename, builder, loop in ASSETS:
        samples = builder()
        path = OUT_DIR / filename
        write_wav(path, samples, loop=loop)
        size = path.stat().st_size
        total_bytes += size
        seam = abs(samples[0] - samples[-1]) if loop and samples else 0.0
        if seam > max_seam:
            max_seam = seam
        peak = max(abs(s) for s in samples) if samples else 0.0
        print(
            f"wrote {path.relative_to(ROOT)} "
            f"({len(samples)/RATE:.2f}s, {size/1024:.1f} KiB, loop={loop}, "
            f"peak={peak:.2f}, rms={rms_db(samples):.1f} dBFS, seam={seam:.4f})"
        )
    elapsed = time.monotonic() - t0
    print(
        f"total: {total_bytes/1024:.1f} KiB ({total_bytes/(1024*1024):.2f} MiB) "
        f"across {len(ASSETS)} files in {elapsed:.1f}s (max loop seam={max_seam:.4f})"
    )


if __name__ == "__main__":
    main()
