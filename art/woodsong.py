#!/usr/bin/env python3
"""Offline procedural Carpathian forest ambience & haunting Iele music generator.

Synthesizes lightweight, seamless 22.05 kHz 16-bit mono WAV assets into
godot/sounds/ using only the Python standard library (zero runtime or
third-party dependencies; total size < 2.5 MB):

  - codru_ambience.wav : 18.000s seamless Carpathian forest bed (spruce/beech
                         canopy wind, swaying creaking branches, leaf rustles,
                         distant blackbird phrases, cuckoo & woodland chirps).
  - codru_iele.wav     : 25.600s seamless haunting Iele / Sânziene forest music
                         (ethereal formant choir harmonies, whispering wind
                         voices, distant echoing nai, moonlit glade shimmer).
"""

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


def write_wav(path: Path, samples: list[float], loop: bool = True) -> None:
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


def remove_dc_and_normalize(buf: list[float], target_peak: float = 0.56) -> list[float]:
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


def add_forest_space(buf: list[float], wet: float = 0.34, decay: float = 0.50) -> list[float]:
    """Lush circular forest-glade reverb with soft timber reflections and airy tail."""
    n = len(buf)
    out = buf[:]
    taps = (
        (int(0.047 * RATE), 0.22),
        (int(0.089 * RATE), 0.18),
        (int(0.149 * RATE), 0.14),
        (int(0.227 * RATE), 0.10),
        (int(0.317 * RATE), 0.07),
    )
    for delay, gain in taps:
        g = gain * wet
        for i in range(n):
            out[(i + delay) % n] += buf[i] * g

    for delay, fb in ((int(0.113 * RATE), decay), (int(0.173 * RATE), decay * 0.92)):
        comb = [0.0] * n
        lp = 0.0
        for _ in range(2):  # 2 circular passes -> exact loop continuity
            for i in range(n):
                prev = comb[(i - delay) % n]
                lp = lp * 0.54 + prev * 0.46
                comb[i] = buf[i] + lp * fb
        g = wet * 0.46
        for i in range(n):
            out[i] += comb[i] * g
    return out


# ---------------------------------------------------------------------------
# 1. Forest Ambience Helpers (codru_ambience.wav)
# ---------------------------------------------------------------------------

def add_branch_creak(
    buf: list[float],
    start_s: float,
    dur_s: float,
    base_hz: float,
    amp: float,
    rng: random.Random,
) -> None:
    """Organic swaying spruce/beech limb creak via resonant stick-slip wood pulses."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos
    exp = math.exp

    y1a = y2a = 0.0
    y1b = y2b = 0.0
    r1, r2 = 0.962, 0.945
    slip_phase = 0.0
    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)
        # Slow bend rate rising then easing like wind leaning on an old trunk
        rate_hz = 11.0 + 26.0 * sin(math.pi * u) ** 1.4
        slip_phase += rate_hz * inv_rate
        pulse = 0.0
        if slip_phase >= 1.0:
            slip_phase -= 1.0
            pulse = rng.uniform(0.65, 1.0)
        # Stick-slip impulse + faint bark friction
        exc = pulse * 1.6 + rng.uniform(-0.08, 0.08) * sin(math.pi * u)

        f1 = base_hz * (1.0 + 0.14 * sin(math.pi * u) - 0.08 * u)
        f2 = f1 * 2.38
        bp1 = (1.0 - r1) * exc + 2.0 * r1 * cos(TAU * f1 * inv_rate) * y1a - (r1 * r1) * y2a
        y2a, y1a = y1a, bp1
        bp2 = (1.0 - r2) * exc + 2.0 * r2 * cos(TAU * f2 * inv_rate) * y1b - (r2 * r2) * y2b
        y2b, y1b = y1b, bp2

        env = (sin(math.pi * u) ** 1.5) * (1.0 - 0.15 * exp(-t / 0.08))
        buf[(start_i + i) % n] += (bp1 * 1.1 + bp2 * 0.45) * env * amp


def add_leaf_rustle(
    buf: list[float],
    start_s: float,
    dur_s: float,
    center_hz: float,
    amp: float,
    rng: random.Random,
) -> None:
    """Gentle gust ruffling beech leaves / pine needles."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos

    y1 = y2 = 0.0
    r = 0.87
    for i in range(length):
        u = i / max(1, length)
        f = center_hz * (0.88 + 0.24 * sin(math.pi * u))
        w = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * w + 2.0 * r * cos(TAU * f * inv_rate) * y1 - (r * r) * y2
        y2, y1 = y1, bp
        flutter = 0.72 + 0.28 * sin(TAU * 9.5 * (i * inv_rate) + 0.4)
        env = (sin(math.pi * u) ** 1.6) * flutter
        buf[(start_i + i) % n] += bp * env * amp


def add_blackbird_phrase(
    buf: list[float],
    start_s: float,
    notes: tuple[tuple[float, float, float, float], ...],
    amp: float,
    rng: random.Random,
) -> None:
    """Melodic Carpathian blackbird (mierlă) flute-like twilight song phrase.

    Each note tuple is (offset_s, dur_s, f_start_hz, f_end_hz).
    """
    n = len(buf)
    inv_rate = 1.0 / RATE
    sin = math.sin

    for off_s, dur_s, f0, f1 in notes:
        start_i = int(round((start_s + off_s) * RATE))
        length = int(round(dur_s * RATE))
        phase = rng.uniform(0.0, TAU)
        vib_hz = rng.uniform(16.0, 24.0)
        for i in range(length):
            t = i * inv_rate
            u = t / max(0.01, dur_s)
            # Expressive syrinx pitch glide with slight sweet warble
            glide = u * u * (3.0 - 2.0 * u)
            f = f0 + (f1 - f0) * glide
            f *= 1.0 + 0.014 * sin(TAU * vib_hz * t) * sin(math.pi * u)
            phase += TAU * f * inv_rate
            if phase > TAU:
                phase -= TAU
            env = (sin(math.pi * u) ** 0.85)
            tone = sin(phase) + 0.14 * sin(2.0 * phase + 0.3)
            s = tone * env * amp
            # Direct + subtle distant woodland echo
            buf[(start_i + i) % n] += s
            buf[(start_i + i + int(0.145 * RATE)) % n] += s * 0.22


def add_cuckoo(buf: list[float], start_s: float, high_hz: float, amp: float) -> None:
    """Soft distant Eurasian cuckoo (cuc) minor-third woodland call."""
    n = len(buf)
    inv_rate = 1.0 / RATE
    sin = math.sin
    low_hz = high_hz / (2.0 ** (3.0 / 12.0))  # exact minor third down
    syllables = ((0.0, 0.145, high_hz, 0.92), (0.275, 0.215, low_hz, 1.0))
    for off_s, dur_s, f_base, gain in syllables:
        start_i = int(round((start_s + off_s) * RATE))
        length = int(round(dur_s * RATE))
        phase = 0.0
        for i in range(length):
            t = i * inv_rate
            u = t / max(0.01, dur_s)
            f = f_base * (1.0 + 0.018 * (1.0 - u) - 0.015 * u * u)
            phase += TAU * f * inv_rate
            env = (sin(math.pi * u) ** 1.1)
            s = (sin(phase) + 0.07 * sin(2.0 * phase)) * env * amp * gain
            buf[(start_i + i) % n] += s
            buf[(start_i + i + int(0.21 * RATE)) % n] += s * 0.26


def add_robin_trill(buf: list[float], start_s: float, amp: float, rng: random.Random) -> None:
    """Delicate high woodland robin / warbler twittering sparkle."""
    n = len(buf)
    inv_rate = 1.0 / RATE
    sin = math.sin
    chirps = (
        (0.00, 0.065, 3450.0, 4120.0),
        (0.085, 0.055, 3980.0, 3260.0),
        (0.160, 0.075, 3520.0, 4380.0),
        (0.255, 0.080, 4200.0, 3180.0),
    )
    for off_s, dur_s, f0, f1 in chirps:
        start_i = int(round((start_s + off_s) * RATE))
        length = int(round(dur_s * RATE))
        phase = rng.uniform(0.0, TAU)
        for i in range(length):
            u = i / max(1, length)
            f = f0 + (f1 - f0) * u
            phase += TAU * f * inv_rate
            env = sin(math.pi * u) ** 1.2
            buf[(start_i + i) % n] += sin(phase) * env * amp


def gen_codru_ambience() -> list[float]:
    """18.000s seamless Carpathian old-growth forest ambience."""
    rng = random.Random(1806)
    dur_s = 18.0
    n = int(round(dur_s * RATE))
    fade = int(round(2.4 * RATE))
    total = n + fade
    raw = [0.0] * total

    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos

    pink = 0.0
    brown = 0.0
    y1_lo = y2_lo = 0.0
    y1_mid = y2_mid = 0.0
    y1_hi = y2_hi = 0.0

    for i in range(total):
        t = i * inv_rate
        white = rng.uniform(-1.0, 1.0)
        pink = pink * 0.90 + white * 0.10
        brown = brown * 0.965 + white * 0.035

        # 1. Deep pine-canopy wind sigh (~210..330 Hz)
        f_lo = 265.0 + 58.0 * sin(TAU * t / dur_s + 0.4) + 24.0 * sin(TAU * 2.0 * t / dur_s + 1.9)
        r_lo = 0.962
        bp_lo = (1.0 - r_lo) * brown + 2.0 * r_lo * cos(TAU * f_lo * inv_rate) * y1_lo - (r_lo * r_lo) * y2_lo
        y2_lo, y1_lo = y1_lo, bp_lo

        # 2. Mid-canopy beech foliage rustle (~680..1080 Hz)
        f_mid = 860.0 + 185.0 * sin(TAU * t / dur_s + 2.1) + 75.0 * sin(TAU * 3.0 * t / dur_s)
        r_mid = 0.935
        bp_mid = (1.0 - r_mid) * pink + 2.0 * r_mid * cos(TAU * f_mid * inv_rate) * y1_mid - (r_mid * r_mid) * y2_mid
        y2_mid, y1_mid = y1_mid, bp_mid

        # 3. Delicate high spruce-needle air (~2250..2950 Hz)
        f_hi = 2580.0 + 340.0 * sin(TAU * 2.0 * t / dur_s + 1.1)
        r_hi = 0.89
        bp_hi = (1.0 - r_hi) * white + 2.0 * r_hi * cos(TAU * f_hi * inv_rate) * y1_hi - (r_hi * r_hi) * y2_hi
        y2_hi, y1_hi = y1_hi, bp_hi

        gust = 0.72 + 0.22 * sin(TAU * t / dur_s + 0.7) + 0.10 * sin(TAU * 3.0 * t / dur_s + 2.5)
        raw[i] = (bp_lo * 2.25 + bp_mid * 0.78 + bp_hi * 0.16) * gust

    # Equal-power circular crossfade for zero wind seam
    buf = raw[:n]
    for i in range(fade):
        u = i / fade
        buf[i] = buf[i] * sin(u * math.pi * 0.5) + raw[n + i] * cos(u * math.pi * 0.5)

    # Layer organic swaying timber creaks (circularly wrapped)
    add_branch_creak(buf, 2.30, 1.35, 195.0, 0.24, rng)
    add_branch_creak(buf, 9.10, 1.60, 162.0, 0.20, rng)
    add_branch_creak(buf, 14.80, 1.15, 224.0, 0.18, rng)

    # Gentle breeze leaf-rustle gusts
    add_leaf_rustle(buf, 0.90, 2.10, 1450.0, 0.048, rng)
    add_leaf_rustle(buf, 6.20, 2.40, 1280.0, 0.055, rng)
    add_leaf_rustle(buf, 12.10, 2.20, 1620.0, 0.045, rng)
    add_leaf_rustle(buf, 16.40, 1.90, 1380.0, 0.042, rng)

    # Authentic Carpathian forest birdsong (spaced with tranquil woodland silence)
    add_blackbird_phrase(
        buf, 1.45,
        (
            (0.00, 0.22, 2080.0, 2340.0),
            (0.25, 0.18, 2560.0, 2180.0),
            (0.46, 0.26, 2220.0, 2760.0),
            (0.75, 0.24, 2480.0, 1940.0),
        ),
        0.044, rng,
    )
    add_cuckoo(buf, 5.10, 704.0, 0.042)  # F5 -> D5 soft distant cuckoo
    add_robin_trill(buf, 7.85, 0.028, rng)
    add_blackbird_phrase(
        buf, 10.60,
        (
            (0.00, 0.20, 2320.0, 2680.0),
            (0.23, 0.17, 2820.0, 2420.0),
            (0.43, 0.30, 2180.0, 2590.0),
        ),
        0.038, rng,
    )
    add_cuckoo(buf, 13.75, 698.0, 0.032)  # slightly farther echo answer
    add_robin_trill(buf, 16.05, 0.025, rng)

    buf = add_forest_space(buf, wet=0.22, decay=0.34)
    buf = soft_limit(buf, 1.08)
    return remove_dc_and_normalize(buf, target_peak=0.46)


# ---------------------------------------------------------------------------
# 2. Haunting Iele Music Helpers (codru_iele.wav)
# ---------------------------------------------------------------------------

def add_iele_choir_voice(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    f1_hz: float = 420.0,
    f2_hz: float = 980.0,
    f3_hz: float = 2620.0,
    vib_hz: float = 4.6,
) -> None:
    """Ethereal breathy Iele spirit choir voice using dual-detuned vowel formants."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    base_hz = midi_hz(midi)
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos

    ph1 = rng.uniform(0.0, TAU)
    ph2 = rng.uniform(0.0, TAU)
    y1a = y2a = 0.0
    y1b = y2b = 0.0
    y1c = y2c = 0.0
    r1, r2, r3 = 0.945, 0.935, 0.915

    # Precompute slow cosine fade-in / fade-out (breath swell)
    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)
        env = sin(math.pi * u) ** 1.35

        vib = 1.0 + 0.0055 * sin(TAU * vib_hz * t + 0.5)
        hz1 = base_hz * vib * 0.9978
        hz2 = base_hz * vib * 1.0022
        ph1 += TAU * hz1 * inv_rate
        ph2 += TAU * hz2 * inv_rate
        if ph1 > TAU:
            ph1 -= TAU
        if ph2 > TAU:
            ph2 -= TAU

        # Soft vocal glottal source (two slightly detuned singers + airy breath)
        glottal = (
            0.55 * (sin(ph1) + sin(ph2))
            + 0.34 * (sin(2.0 * ph1) + sin(2.0 * ph2))
            + 0.22 * (sin(3.0 * ph1) + sin(3.0 * ph2))
            + 0.14 * (sin(4.0 * ph1) + sin(4.0 * ph2))
            + 0.09 * (sin(5.0 * ph1) + sin(5.0 * ph2))
        )
        breath = rng.uniform(-1.0, 1.0) * 0.11
        exc = glottal * 0.45 + breath

        # Gentle vowel drift (oo -> ah -> oo) so voices feel alive and otherworldly
        morph = sin(math.pi * u)
        cf1 = f1_hz * (0.90 + 0.18 * morph)
        cf2 = f2_hz * (0.88 + 0.22 * morph)
        cf3 = f3_hz

        bp1 = (1.0 - r1) * exc + 2.0 * r1 * cos(TAU * cf1 * inv_rate) * y1a - (r1 * r1) * y2a
        y2a, y1a = y1a, bp1
        bp2 = (1.0 - r2) * exc + 2.0 * r2 * cos(TAU * cf2 * inv_rate) * y1b - (r2 * r2) * y2b
        y2b, y1b = y1b, bp2
        bp3 = (1.0 - r3) * exc + 2.0 * r3 * cos(TAU * cf3 * inv_rate) * y1c - (r3 * r3) * y2c
        y2c, y1c = y1c, bp3

        sample = (bp1 * 1.10 + bp2 * 0.72 + bp3 * 0.28 + sin(ph1) * 0.12) * env * amp
        buf[(start_i + i) % n] += sample


def add_whisper_phrase(
    buf: list[float],
    start_s: float,
    dur_s: float,
    syllables: int,
    amp: float,
    rng: random.Random,
) -> None:
    """Eerie, delicate forest-spirit whispering (syllabic breathy vocal formants)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    length = int(round(dur_s * RATE))
    inv_rate = 1.0 / RATE
    sin = math.sin
    cos = math.cos

    y1a = y2a = 0.0
    y1b = y2b = 0.0
    y1s = y2s = 0.0
    ra, rb, rs = 0.915, 0.905, 0.85

    f_base_a = rng.uniform(720.0, 960.0)
    f_base_b = rng.uniform(1750.0, 2350.0)
    f_sib = rng.uniform(3900.0, 4800.0)

    for i in range(length):
        t = i * inv_rate
        u = t / max(0.01, dur_s)
        # Phrase envelope + hushed multi-syllable cadence
        phrase_env = sin(math.pi * u) ** 1.15
        syl = 0.25 + 0.75 * (abs(sin(math.pi * syllables * u)) ** 1.4)
        w = rng.uniform(-1.0, 1.0)

        fa = f_base_a + 220.0 * sin(TAU * 1.5 * u + 0.3)
        fb = f_base_b + 380.0 * cos(TAU * 2.0 * u)
        bpa = (1.0 - ra) * w + 2.0 * ra * cos(TAU * fa * inv_rate) * y1a - (ra * ra) * y2a
        y2a, y1a = y1a, bpa
        bpb = (1.0 - rb) * w + 2.0 * rb * cos(TAU * fb * inv_rate) * y1b - (rb * rb) * y2b
        y2b, y1b = y1b, bpb
        bps = (1.0 - rs) * w + 2.0 * rs * cos(TAU * f_sib * inv_rate) * y1s - (rs * rs) * y2s
        y2s, y1s = y1s, bps

        # Subtle sibilant hush on syllable onsets ("shhh... sss...")
        sib_gate = 0.22 + 0.78 * (max(0.0, sin(TAU * syllables * u)) ** 2.0)
        sample = (bpa * 0.65 + bpb * 0.85 + bps * 0.32 * sib_gate) * phrase_env * syl * amp
        buf[(start_i + i) % n] += sample


def add_distant_nai(
    buf: list[float],
    start_s: float,
    dur_s: float,
    midi: float,
    amp: float,
    rng: random.Random,
    scoop_cents: float = -38.0,
    vib_hz: float = 4.5,
    vib_cents: float = 15.0,
) -> None:
    """Haunting distant Romanian pan flute (nai) with airy cane chiff and glade echo."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    rel = 0.22
    length = int(round((dur_s + rel) * RATE))
    base_hz = midi_hz(midi)
    phase = rng.uniform(0.0, TAU)
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp

    bp_y1 = bp_y2 = 0.0
    f_air = min(RATE * 0.42, base_hz * 2.05)
    r = 0.88
    a1 = -2.0 * r * math.cos(TAU * f_air * inv_rate)
    a2 = r * r

    atk = min(0.095, dur_s * 0.28)
    nyq = RATE * 0.44
    has_h3 = base_hz * 3.0 < nyq
    echo_1 = int(0.36 * RATE)
    echo_2 = int(0.71 * RATE)

    for i in range(length):
        t = i * inv_rate
        if t < atk:
            u = t / atk
            env = u * u * (3.0 - 2.0 * u)
        elif t < dur_s:
            u = (t - atk) / max(0.04, dur_s - atk)
            env = 0.90 + 0.10 * sin(math.pi * u)
        else:
            u = (t - dur_s) / rel
            env = max(0.0, (1.0 - u) * (1.0 - u)) * 0.90

        scoop = scoop_cents * exp(-t / 0.055)
        vib_env = 1.0 - exp(-max(0.0, t - 0.14) / 0.22)
        vib = vib_cents * vib_env * sin(TAU * vib_hz * t)
        hz = base_hz * (2.0 ** ((scoop + vib) / 1200.0))
        phase += TAU * hz * inv_rate
        if phase > TAU:
            phase -= TAU

        tone = sin(phase) + 0.09 * sin(2.0 * phase)
        if has_h3:
            tone += 0.18 * sin(3.0 * phase)

        white = rng.uniform(-1.0, 1.0)
        bp = (1.0 - r) * white - a1 * bp_y1 - a2 * bp_y2
        bp_y2, bp_y1 = bp_y1, bp
        chiff = bp * 0.088 * (0.48 + 1.65 * exp(-t / 0.065))

        s = (tone * 0.72 + chiff) * env * amp
        idx = start_i + i
        buf[idx % n] += s
        buf[(idx + echo_1) % n] += s * 0.26
        buf[(idx + echo_2) % n] += s * 0.11


def add_moon_chime(buf: list[float], start_s: float, midi: float, amp: float) -> None:
    """Translucent lake-dew harmonic overtone shimmer (glassy silver bell whisper)."""
    n = len(buf)
    start_i = int(round(start_s * RATE))
    dur_s = 2.6
    length = int(round(dur_s * RATE))
    f0 = midi_hz(midi)
    inv_rate = 1.0 / RATE
    sin = math.sin
    exp = math.exp
    for i in range(length):
        t = i * inv_rate
        atk = min(1.0, t / 0.065)
        s = (
            0.70 * sin(TAU * f0 * t) * exp(-1.15 * t)
            + 0.22 * sin(TAU * f0 * 2.003 * t + 0.4) * exp(-1.90 * t)
            + 0.08 * sin(TAU * f0 * 2.997 * t + 1.1) * exp(-2.70 * t)
        ) * atk * amp
        buf[(start_i + i) % n] += s


def gen_codru_iele() -> list[float]:
    """25.600s seamless haunting Iele forest music (choir, whispers, distant nai, moon shimmer)."""
    rng = random.Random(2560)
    beat = 0.80  # slow, hypnotic nocturnal forest breathing pulse
    total_beats = 32  # exact 25.600s seamless circular loop
    n = int(round(total_beats * beat * RATE))
    buf = [0.0] * n

    # 1. Deep nocturnal D2/A2 misty drone breath beneath the choir (circularly continuous)
    inv_rate = 1.0 / RATE
    sin = math.sin
    f_d2 = midi_hz(38)
    f_a2 = midi_hz(45)
    f_d3 = midi_hz(50)
    dur_s = total_beats * beat
    for i in range(n):
        t = i * inv_rate
        swell = 0.72 + 0.28 * sin(TAU * t / dur_s - 0.6)
        pulse = 0.88 + 0.12 * sin(TAU * 4.0 * t / dur_s)
        drone = (
            0.055 * sin(TAU * f_d2 * t)
            + 0.042 * sin(TAU * f_a2 * t + 0.5)
            + 0.025 * sin(TAU * f_d3 * t + 1.1)
        ) * swell * pulse
        buf[i] += drone

    # 2. Ethereal Iele vocal choir pads (overlapping suspended D-Dorian / mystic harmonies)
    # (start_beat, dur_beats, chord_midis, amp, f1, f2)
    pads = (
        (0.0, 9.2, (57, 62, 65, 69), 0.135, 380.0, 860.0),      # Dm (oo-ah)
        (7.5, 9.2, (55, 62, 67, 71), 0.132, 460.0, 1060.0),     # Gsus/G (Dorian B!)
        (15.5, 9.2, (53, 60, 65, 69), 0.135, 420.0, 940.0),     # Fmaj7 ethereal lift
        (23.5, 9.5, (52, 59, 64, 69), 0.132, 360.0, 820.0),     # Em7/A -> resolves to Dm at 0.0
    )
    for b0, d_b, notes, amp, f1, f2 in pads:
        for idx, m in enumerate(notes):
            add_iele_choir_voice(
                buf,
                (b0 + idx * 0.22) * beat,
                d_b * beat,
                m,
                amp * (1.0 - 0.09 * idx),
                rng,
                f1_hz=f1 + idx * 35.0,
                f2_hz=f2 + idx * 75.0,
                vib_hz=4.3 + idx * 0.25,
            )

    # Floating high siren/Iele overtone soprano sighs
    siren_notes = (
        (3.5, 4.5, 74, 0.072),   # D5
        (11.0, 4.8, 76, 0.075),  # E5
        (19.0, 4.6, 72, 0.070),  # C5
        (27.0, 4.8, 71, 0.072),  # B4 -> floats into D5/A4
    )
    for b0, d_b, m, a in siren_notes:
        add_iele_choir_voice(buf, b0 * beat, d_b * beat, m, a, rng, f1_hz=480.0, f2_hz=1240.0, vib_hz=5.1)

    # 3. Whispering forest voices drifting among the trees
    whispers = (
        (1.8, 2.6, 3, 0.062),
        (8.6, 2.9, 4, 0.058),
        (14.2, 2.3, 3, 0.054),
        (21.4, 3.1, 4, 0.062),
        (28.2, 2.8, 3, 0.056),
    )
    for b0, d_b, syl, a in whispers:
        add_whisper_phrase(buf, b0 * beat, d_b * beat, syl, a, rng)

    # 4. Distant haunting Romanian nai (pan flute) doină phrases with wide space
    nai_melody = (
        # Call 1 (beats 1.5..8.5): plaintive Dorian climb with grace ornament
        (1.5, 1.6, 69, 0.22, -38.0),    # A4
        (3.2, 0.22, 72, 0.16, -15.0),   # C5 grace
        (3.4, 1.4, 71, 0.24, -26.0),    # B4 (Dorian mystic glow)
        (5.0, 1.2, 69, 0.22, -22.0),    # A4
        (6.4, 2.1, 65, 0.21, -34.0),    # F4 -> echoes into mist

        # Answer 1 (beats 11.5..17.5): high silver lament
        (11.5, 1.5, 74, 0.22, -36.0),   # D5
        (13.2, 1.1, 76, 0.23, -24.0),   # E5
        (14.5, 0.22, 77, 0.15, -12.0),  # F5 grace
        (14.7, 1.5, 74, 0.22, -28.0),   # D5
        (16.4, 1.8, 72, 0.20, -32.0),   # C5

        # Call 2 (beats 21.0..28.5): haunting augmented-second Carpathian turn -> D4 rest
        (21.0, 1.3, 69, 0.21, -34.0),   # A4
        (22.5, 1.1, 68, 0.22, -40.0),   # G#4 (haunting folklore tension)
        (23.8, 1.1, 65, 0.20, -26.0),   # F4
        (25.1, 1.2, 64, 0.19, -24.0),   # E4
        (26.5, 2.5, 62, 0.22, -36.0),   # D4 peaceful nocturnal rest
    )
    for b0, d_b, m, a, sc in nai_melody:
        add_distant_nai(buf, b0 * beat, d_b * beat, m, a, rng, scoop_cents=sc)

    # 5. Sparse moonlit lake/altar crystalline dew chimes
    for b0, m, a in ((0.2, 74, 0.048), (8.2, 79, 0.044), (16.2, 81, 0.042), (24.2, 76, 0.046)):
        add_moon_chime(buf, b0 * beat, m, a)

    buf = add_forest_space(buf, wet=0.44, decay=0.56)
    buf = soft_limit(buf, 1.12)
    return remove_dc_and_normalize(buf, target_peak=0.54)


ASSETS = (
    ("codru_ambience.wav", gen_codru_ambience, True),
    ("codru_iele.wav", gen_codru_iele, True),
)


def _rms_db(samples: list[float]) -> float:
    if not samples:
        return -120.0
    rms = math.sqrt(sum(s * s for s in samples) / len(samples))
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
        rms = _rms_db(samples)
        print(
            f"wrote {path.relative_to(ROOT)} "
            f"({len(samples)/RATE:.3f}s, {size/1024:.1f} KiB, loop={loop}, "
            f"seam={seam:.4f}, rms={rms:.1f} dBFS)"
        )
    print(f"total: {total_bytes/1024:.1f} KiB ({total_bytes/(1024*1024):.2f} MiB) across {len(ASSETS)} files")


if __name__ == "__main__":
    main()
