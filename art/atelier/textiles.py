#!/usr/bin/env python3
"""Paint toroidal dye-neutral atelier maps. Regenerate with `python art/atelier/textiles.py`."""

import argparse
import math
from pathlib import Path
import struct
import zlib

SIZE = 128
OUTPUT = Path(__file__).resolve().parents[2] / "godot/art/atelier/textiles"
TAU = math.tau


def clamp(value, lo=0.0, hi=1.0):
    return max(lo, min(hi, value))


def ease(value):
    value = clamp(value)
    return value * value * (3 - 2 * value)


def mix(low, high, amount):
    return low + (high - low) * amount


def salt(x, y, seed):
    word = (x * 0x9E3779B1 + y * 0x85EBCA77 + seed * 0xC2B2AE3D) & 0xFFFFFFFF
    word = ((word ^ (word >> 16)) * 0x7FEB352D) & 0xFFFFFFFF
    return ((word ^ (word >> 15)) & 0xFFFF) / 65535


def wash(u, v, cols, rows, seed):
    x, y = u * cols, v * rows
    i, j = math.floor(x), math.floor(y)
    a, b = ease(x - i), ease(y - j)
    lo = mix(salt(i % cols, j % rows, seed), salt((i + 1) % cols, j % rows, seed), a)
    hi = mix(salt(i % cols, (j + 1) % rows, seed), salt((i + 1) % cols, (j + 1) % rows, seed), a)
    return mix(lo, hi, b)


def cells(u, v, cols, rows, seed):
    x, y = u * cols, v * rows
    i, j = math.floor(x), math.floor(y)
    first, second, stain = 9.0, 9.0, 0.0
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = i + dx, j + dy
            a, b = cx % cols, cy % rows
            px = cx + .12 + .76 * salt(a, b, seed)
            py = cy + .12 + .76 * salt(a, b, seed + 1)
            distance = (x - px) ** 2 + (y - py) ** 2
            if distance < first:
                first, second, stain = distance, first, salt(a, b, seed + 3)
            elif distance < second:
                second = distance
    return math.sqrt(first), math.sqrt(second), stain


def thread(coord):
    # Rounded yarn, with its narrow shadow remaining between crossings.
    return math.sin(math.pi * (coord % 1)) ** .66


def linen(u, v):
    slub = wash(u, v, 7, 17, 7)
    x = 26 * u + .24 * (wash(u, v, 17, 6, 8) - .5)
    y = 22 * v + .22 * (wash(u, v, 5, 14, 11) - .5)
    yarn = mix(thread(x), thread(y), .72 if (math.floor(x) + math.floor(y)) % 2 else .28)
    lint = wash(u, v, 59, 47, 21)
    return .841 + .10 * yarn + .042 * slub + .020 * lint, .112 * yarn + .029 * slub + .014 * lint


def wool(u, v):
    drift = wash(u, v, 11, 12, 41)
    x = 16 * u + .50 * (drift - .5)
    y = 16 * v + .44 * (wash(u, v, 11, 10, 4) - .5)
    cord = thread(x * .5 + y * .50 + .18 * math.sin(TAU * y))
    crossing = mix(thread(x), thread(y), .75 if (math.floor(x) - math.floor(y)) % 4 < 2 else .25)
    nap = wash(u, v, 47, 69, 19)
    knots = ease((wash(u, v, 35, 29, 17) - .64) * 5)
    return .817 + .067 * cord + .049 * crossing + .036 * nap - .025 * knots, .122 * cord + .047 * crossing + .028 * nap + .019 * knots


def leather(u, v):
    grain, neighbour, pore = cells(u + .021 * math.sin(TAU * v), v, 25, 30, 52)
    relief = ease((neighbour - grain) * 3.8)
    pebble = relief * (.65 + .35 * pore)
    wrinkle = math.sin(TAU * (3 * v + .48 * math.sin(TAU * u) + .21 * wash(u, v, 4, 7, 9)))
    patina = wash(u, v, 6, 9, 62)
    grain_pores = ease((wash(u, v, 64, 64, 22) - .65) * 5)
    return .815 + .088 * pebble + .065 * patina + .014 * wrinkle - .034 * grain_pores, .125 * pebble + .033 * wrinkle - .028 * grain_pores


def wood(u, v):
    warp = .024 * math.sin(TAU * v) + .012 * math.sin(TAU * (2 * v + .7))
    knot = 0.0
    for x, y, strength in ((.22, .31, .078), (.69, .79, -.047)):
        dx, dy = (u - x + .5) % 1 - .5, (v - y + .5) % 1 - .5
        warp += strength * math.exp(-((dx / .14) ** 2 + (dy / .18) ** 2)) * math.sin(TAU * (v-y))
        radius = math.hypot(dx / .046, dy / .093)
        knot += math.exp(-radius ** 2) * (.5 + .5 * math.cos(TAU * radius))
    flow = u + warp + .036 * (wash(u, v, 7, 5, 63)-.5)
    latewood = (.5 + .5 * math.sin(TAU * (9 * flow + .38 * wash(u, v, 5, 3, 64)))) ** 4
    fibers = wash(flow, v, 57, 6, 62)
    chisel = ease((wash(u + warp * .8, v, 13, 9, 70) - .55) * 4) * (.5 + .5 * math.sin(TAU * (17 * flow + 2 * v)))
    washout = wash(u, v, 5, 7, 67)
    return .961 - .074 * latewood - .065 * chisel - .038 * fibers + .020 * washout - .061 * knot, -.100 * latewood - .102 * chisel + .021 * fibers - .077 * knot


def iron(u, v):
    distance, _, struck = cells(u, v, 12, 15, 80)
    dent = (1 - ease(distance / .63)) * (.44 + .56 * struck)
    lip = math.exp(-((distance - .25) / .16) ** 2) * struck
    scale = wash(u, v, 37, 39, 81)
    oxides = wash(u, v, 6, 8, 84)
    pits = ease((wash(u, v, 48, 57, 82) - .69) * 4)
    return .875 + .078 * lip - .092 * dent + .056 * oxides - .051 * pits, -.198 * dent + .058 * lip + .022 * scale - .022 * pits


def png(path, pixels):
    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))

    raw = b"".join(b"\0" + pixels[i:i + SIZE * 3] for i in range(0, len(pixels), SIZE * 3))
    hdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", hdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def paint(kind, recipe, out):
    tones, height = [], []
    for y in range(SIZE):
        for x in range(SIZE):
            pigment, relief = recipe((x + .5) / SIZE, (y + .5) / SIZE)
            tones.extend([round(255 * clamp(pigment))] * 3)
            height.append(relief)

    def get(x, y):
        return height[(y % SIZE) * SIZE + x % SIZE]

    slopes = []
    for y in range(SIZE):
        for x in range(SIZE):
            dx = (get(x - 1, y) - get(x + 1, y)) * 2.45
            dy = (get(x, y + 1) - get(x, y - 1)) * 2.45
            length = math.sqrt(dx * dx + dy * dy + 1)
            slopes.extend(round(127.5 + 127.5 * n / length) for n in (dx, dy, 1))
    png(out / f"{kind}_color.png", bytes(tones))
    png(out / f"{kind}_normal.png", bytes(slopes))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for recipe in (linen, wool, leather, wood, iron):
        paint(recipe.__name__, recipe, args.out)


if __name__ == "__main__":
    main()
