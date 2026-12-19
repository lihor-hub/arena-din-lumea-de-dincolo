"""Paint repeatable hero finish tiles. Run with Pillow; RGB is pigment, alpha is roughness."""

from math import floor, pi, sin
from pathlib import Path
from random import Random

from PIL import Image

SIZE = 192
OUT = Path(__file__).resolve().parents[2] / "godot/art/atelier/skin"


def noise(seed, width, height):
    rng = Random(seed)
    cells = [[rng.uniform(-1, 1) for _ in range(width)] for _ in range(height)]

    def sample(u, v):
        x, y = u * width, v * height
        i, j = floor(x), floor(y)
        s, t = x - i, y - j
        s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
        a, b = cells[j % height], cells[(j + 1) % height]
        start, end = i % width, (i + 1) % width
        return (a[start] * (1 - s) + a[end] * s) * (1 - t) + (b[start] * (1 - s) + b[end] * s) * t

    return sample


wash = noise(86, 5, 6)
stipple = noise(20, 42, 42)
fleck = noise(52, 16, 20)
strand = noise(742, 58, 4)
kink = noise(17, 7, 5)


def complexion(u, v):
    patch = wash(u, v)
    pores = max(0, -stipple(u, v) - .31)
    mark = max(0, fleck(u, v) - .58)
    tint = .986 + .020 * patch - .044 * pores - .071 * mark
    return tint + .011 * patch, tint - .007 * patch - .025 * mark, tint, .970 + .018 * patch + .018 * pores


def locks(u, v):
    line = strand(u + .007 * kink(u, v), v)
    cluster = fleck(u, v * .999)
    dye = .940 + .077 * line + .026 * cluster
    return dye + .014 * cluster, dye, dye - .017 * cluster, .938 + .046 * line + .022 * cluster


def wool(u, v):
    shift = .029 * wash(u, v)
    warp, weft = sin(2 * pi * (46 * u + shift)), sin(2 * pi * (48 * v + shift))
    crossing = warp * weft
    slub = fleck(u, v)
    yarn = .942 + .039 * crossing + .043 * slub + .033 * stipple(u, v)
    return yarn, yarn * .993, yarn + .013 * slub, .963 + .022 * crossing + .014 * slub


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, paint in {"complexion": complexion, "locks": locks, "wool": wool}.items():
        image = Image.new("RGBA", (SIZE, SIZE))
        image.putdata([
            tuple(round(255 * min(1.0, max(0.0, value))) for value in paint((x + .5) / SIZE, (y + .5) / SIZE))
            for y in range(SIZE) for x in range(SIZE)
        ])
        image.save(OUT / (name + ".png"), optimize=True)
