"""Generate the six original bestiary windup cues with the standard library."""
from math import exp, sin, tau
from random import Random

from chimes import OUT_DIR, RATE, remove_dc_and_normalize, write_wav


def windup(seed, duration, pitch, harmonics, air, flutter, fall):
    rng = Random(seed)
    samples = []
    noise = phase = 0.0
    for i in range(round(duration * RATE)):
        t = i / RATE
        proportion = t / duration
        noise += air * (rng.uniform(-1, 1) - noise)
        phase += tau * pitch * (1 - fall * proportion) / RATE
        voice = sum(weight * sin(phase * ratio) for ratio, weight in harmonics)
        envelope = min(t / .025, 1) * (1 - proportion) ** 2 * exp(-2 * proportion)
        pulse = .76 + .24 * sin(tau * flutter * t)
        samples.append(envelope * pulse * (voice + noise))
    return remove_dc_and_normalize(samples)


def main():
    cues = {
        "zmeu_steel": (.22, 380, [(1, .16), (2.91, .21), (5.82, .14)], .48, 9, .38),
        "strigoi_breath": (.31, 83, [(1, .21), (2, .08), (4.2, .12)], .25, 16, -.37),
        "muma_roots": (.37, 132, [(1, .14), (1.98, .15), (3.17, .08)], .44, 24, .24),
        "balaur_hiss": (.42, 68, [(1, .19), (2, .21), (4, .11)], .63, 12, -.46),
        "zgrip_wings": (.33, 164, [(1, .12), (1.62, .08)], .38, 21, .46),
        "zmeu_mace": (.28, 108, [(1, .32), (1.79, .29), (3.1, .14)], .22, 6, .18),
    }
    for seed, (name, parameters) in enumerate(cues.items()):
        write_wav(OUT_DIR / f"{name}.wav", windup(seed, *parameters))


if __name__ == "__main__":
    main()
