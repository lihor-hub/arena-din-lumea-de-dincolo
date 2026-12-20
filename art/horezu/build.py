"""Model the fictional Hurez valley in metres, using the village mesh toolkit."""

import argparse
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random
import struct
import sys
import zlib

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from village import Building, courses, door, logs, roof, steps
from landmarks import hollow_ring

STONE = ("827a70", "96887a", "776e65", "a59b87", "8b8178")
OAK = ("70503c", "855d45", "966c50", "795642")
SHAKE = ("625850", "6e635b", "7a6b60", "6b5b51", "75675d", "857569")
DARK = "493b35"
IRON = "554a42"


def footing(m, x, z, w, d, height, bottom=0):
    m.box(x, (height + bottom) / 2, z, w, height - bottom, d, "6c6156")
    for dx, dz, angle, width in (
        (0, d / 2, 0, w), (0, -d / 2, pi, w),
        (w / 2, 0, pi / 2, d), (-w / 2, 0, -pi / 2, d),
    ):
        m.place(x + dx, z + dz, angle, courses, width, max(0, bottom), height, 0,
                2 if height > .22 else 1, max(2, round(width / .45)), colors=STONE)


def opening(m, x, y, z, w, h, trim, shutters=False):
    m.box(x, y, z + .018, w + .09, h + .09, .058, trim)
    m.box(x, y, z + .052, w, h, .023, DARK)
    m.box(x, y - h / 2 - .034, z + .061, w + .14, .048, .135, OAK[2])
    if shutters:
        for side in (-1, 1):
            left = x + side * w * .73
            for i in (-1, 0, 1):
                m.box(left + i * w / 6, y, z + .065, w * .15, h, .06, trim)
            m.box(left, y + .09, z + .102, w * .49, .04, .025, OAK[1])
    else:
        m.box(x, y, z + .068, .038, h, .024, OAK[0])


def post(m, x, z, start, top, size, wood=OAK[1]):
    m.tower([(x, start, z, size, size),
             (x, start + .16, z, size, size),
             (x, top - .23, z, size * .72, size * .72),
             (x, top, z, size, size)], 4, wood, pi / 4)
    for y in (start + .12, top - .21):
        m.box(x, y, z, size * 1.65, .072, size * 1.65, OAK[0])


def parish():
    # Local origin = centre of the nave. The west entry faces -X.
    m = Building(871)
    footing(m, 0, 0, 5.52, 2.82, .35)
    m.box(0, 1.48, 0, 5.47, 2.29, 2.75, DARK)
    for x, z, angle, width in (
        (0, 1.37, 0, 5.52), (0, -1.37, pi, 5.52),
        (-2.72, 0, -pi / 2, 2.74), (2.72, 0, pi / 2, 2.74),
    ):
        m.place(x, z, angle, logs, width, .35, 2.68, 0, 11)
    roof(m, 6.05, 3.48, 2.67, 4.07, .66, SHAKE, 7, 17)
    for x in (-1.39, .87, 1.88):
        opening(m, x, 1.68, 1.46, .22, .45, "99795c")
    m.place(0, -1.46, pi, opening, -.86, 1.70, 0, .23, .42, "99795c")

    # Polygonal sanctuary with its own lower roof.
    ring = [(2.70, -1.04), (3.33, -1.04), (3.85, -.61),
            (3.85, .61), (3.33, 1.04), (2.70, 1.04)]
    m.prism([(x, 0, z) for x, z in ring], (0, .30, 0), STONE[1])
    m.prism([(x, .30, z) for x, z in ring], (0, 1.81, 0), DARK)
    for i, ((ax, az), (bx, bz)) in enumerate(zip(ring, ring[1:])):
        for j in range(9):
            y = .37 + j * .194
            m.beam((ax, y, az), (bx, y, bz), .161, .096, OAK[(i + j) % 4])
    m.place(3.88, 0, pi / 2, opening, 0, 1.52, 0, .18, .38, "a0866a")
    roof(m, 1.64, 2.48, 2.10, 2.80, .53, SHAKE, 4, 6, x=3.17)

    # A stone step and braces leave the porch visually open.
    m.box(-3.59, .079, 0, 1.54, .158, 1.96, STONE[2])
    m.box(-4.27, .034, 0, .28, .068, 1.34, STONE[1])
    m.place(-2.83, 0, -pi / 2, door, 0, .158, .97, 1.68, OAK[2], OAK)
    for side in (-1, 1):
        z = side * .86
        post(m, -4.15, z, .158, 2.14, .096)
        m.beam((-4.15, 1.78, z), (-4.15, 2.14, side * .47), .091, .105, OAK[0])
        m.beam((-4.15, 1.81, z), (-3.81, 2.15, z), .088, .09, OAK[0])
    roof(m, 1.89, 2.16, 2.18, 2.74, .22, SHAKE, 4, 7, x=-3.51)
    m.box(-1.88, 4.42, 0, .095, .72, .12, IRON)
    m.box(-1.88, 4.54, 0, .51, .082, .11, IRON)
    m.box(-1.88, 4.27, 0, .30, .055, .097, IRON)
    return m


def house(variant):
    m = Building(880 + variant)
    w, d = ((3.4, 2.7), (3.0, 2.8), (3.0, 2.9))[variant]
    z = d / 2 - .63
    back = -d / 2
    body_depth = z - back
    base = (.26, .24, .33)[variant]
    footing(m, 0, 0, w - .10, d - .09, base)
    m.box(0, (base + 1.88) / 2, (back + z) / 2,
          w - .13, 1.88 - base, body_depth, ("d5ba95", "594438", "c6ad90")[variant])
    if variant == 1:
        for angle, x, front, span in (
            (0, 0, z, w - .08), (pi, 0, back, w - .08),
            (pi / 2, w / 2 - .05, (z + back) / 2, body_depth),
            (-pi / 2, -w / 2 + .05, (z + back) / 2, body_depth),
        ):
            m.place(x, front, angle, logs, span, base, 1.86, 0, 8)
    else:
        m.box(0, base + .062, (z + back) / 2, w - .10, .121, body_depth + .037, "a18d77")
    door_x = (-.59, .48, -.36)[variant]
    m.place(0, z, 0, door, door_x, base, .58, 1.32, OAK[0], OAK)
    opening(m, -door_x, 1.14, z, .37, .42, ("65736c", "ad835e", "817252")[variant], True)
    for x in (-w / 2 + .19, w / 2 - .19):
        front = d / 2 - .14
        post(m, x, front, base, 1.88, .080)
        side = 1 if x < 0 else -1
        m.beam((x, 1.57, front), (x + .29 * side, 1.88, front), .071, .082, OAK[0])
    rail_side = 1 if door_x < 0 else -1
    m.box(rail_side * .89, .63, d / 2 - .15, w / 2 - .14, .105, .094, OAK[0])
    steps(m, door_x, d / 2 - .17, .57, base * .84)
    roof(m, w + .39, d + .37, 1.86, 2.885, (.98, 1.12, .89)[variant],
         SHAKE[variant:] + SHAKE[:variant], 5, 12)
    return m


def workshop():
    m = Building(892)
    footing(m, 0, -.42, 2.5, 1.44, .23)
    m.box(0, .90, -1.065, 2.48, 1.41, .15, DARK)
    m.box(-1.19, .90, -.39, .16, 1.41, 1.40, DARK)
    m.box(1.19, .90, -.39, .16, 1.41, 1.40, DARK)
    m.place(0, -1.147, pi, logs, 2.47, .24, 1.62, 0, 7)
    for side in (-1, 1):
        m.place(side * 1.256, -.38, side * pi / 2, logs, 1.45, .24, 1.64, 0, 7)
        post(m, side * 1.12, 1.04, .04, 1.62, .105)
        m.beam((side * 1.12, 1.29, 1.04), (side * .72, 1.60, 1.04), .086, .105, OAK[0])
    roof(m, 2.86, 2.66, 1.60, 2.375, 0, SHAKE, 5, 10)
    # Low counter and wheel under cover. The shed plot is a closed footprint.
    m.box(-.65, .65, .22, .86, .087, .47, OAK[2])
    for x in (-.98, -.32):
        m.box(x, .35, .22, .09, .62, .39, OAK[0])
    m.tower([(.49, .01, .53, .32, .32), (.49, .10, .53, .32, .32),
             (.49, .17, .53, .22, .22)], 12, OAK[0])
    m.box(.49, .34, .53, .09, .46, .09, DARK)
    m.tower([(.49, .52, .53, .25, .25), (.49, .58, .53, .25, .25)], 12, OAK[2])
    return m


def vessel(m, x, y, z, r, h, shape, color):
    profiles = {
        "jar": [(0, .64), (.14, .79), (.48, 1), (.73, .84), (.89, .57), (1, .61)],
        "bowl": [(0, .51), (.14, .58), (.62, .93), (1, 1)],
        "pitcher": [(0, .68), (.22, .94), (.47, 1), (.75, .57), (1, .53)],
    }
    # The return profile gives the rims readable interior shadows.
    profile = profiles[shape]
    inner = [(level, ratio * .79) for level, ratio in reversed(profile[2:])]
    m.tower([(x, y + level * h, z, r * ratio, r * ratio)
             for level, ratio in profile + inner], 8, color)
    if shape == "pitcher":
        points = [(x + r * px, y + h * py, z)
                  for px, py in ((.42, .93), (1.13, .86), (1.24, .64), (.94, .46))]
        for a, b in zip(points, points[1:]):
            m.beam(a, b, .033, .045, color)


def rack():
    m = Building(893)
    for x in (-.65, .65):
        for z in (-.23, .23):
            m.box(x, .505, z, .095, 1.01, .093, OAK[0])
    for y in (.50, .79):
        m.box(0, y, 0, 1.45, .069, .58, OAK[2])
    m.box(.035, .951, .188, .54, .047, .196, OAK[2])
    for x, y, r, h, shape, color in [
        (-.49, .825, .116, .195, "jar", "a56c55"),
        (-.19, .825, .103, .102, "bowl", "b67b61"),
        (.12, .825, .122, .212, "pitcher", "b77750"),
        (.51, .825, .127, .164, "jar", "9c6049"),
        (-.41, .535, .126, .105, "bowl", "a26751"),
        (.13, .535, .131, .184, "jar", "a26b4c"),
        (.50, .535, .108, .134, "pitcher", "996249"),
    ]:
        vessel(m, x, y, -.068, r, h, shape, color)
    return m


def kiln():
    m = Building(894)
    profile = [(0, .58), (.13, .61), (.50, .59), (.76, .48), (.95, .34), (1.02, .25)]
    for i, ((y0, r0), (y1, r1)) in enumerate(zip(profile, profile[1:])):
        m.tower([(0, y0, 0, r0, r0), (0, y1, 0, r1, r1)], 14,
                ("8f715c", "a57256", "b57a5a", "a36d51", "9d694f")[i])
    # Arch and stone apron show the fire mouth from the lane.
    mouth = [(-.24, .07), (.24, .07), (.23, .22), (.16, .32), (0, .37),
             (-.16, .32), (-.23, .22)]
    m.panel(mouth, .572, .016, "3a302a")
    for a, b in zip(mouth[1:], mouth[2:]):
        m.beam((*a, .588), (*b, .588), .058, .07, "bd8c70")
    m.box(0, .049, .53, .64, .096, .49, STONE[1])
    hollow_ring(m, 0, 0, 1.02, .06, .161, .251, 12, ("926b51", "a37963"))
    return m


def well():
    m = Building(896)
    for i in range(3):
        hollow_ring(m, 0, 0, i * .183, .175, .38, .577 - i * .01, 11, STONE, phase=i * .27)
    hollow_ring(m, 0, 0, .539, .12, .375, .589, 11, STONE, phase=.22)
    m.tower([(0, .026, 0, .391, .391), (0, .055, 0, .391, .391)], 11, "3e5650")
    for side in (-1, 1):
        post(m, side * .55, 0, .05, 1.9, .089)
        m.beam((side * .55, 1.56, 0), (side * .27, 1.88, 0), .075, .087, OAK[0])
    m.beam((-.62, 1.31, 0), (.67, 1.31, 0), .11, .11, OAK[2])
    m.beam((.67, 1.31, 0), (.67, 1.53, .16), .053, .059, IRON)
    m.beam((.67, 1.53, .16), (.79, 1.53, .16), .046, .05, OAK[0])
    m.beam((.045, 1.3, .035), (.045, .891, .035), .018, .018, "9e865e")
    vessel(m, .045, .675, .036, .143, .199, "bowl", OAK[0])
    roof(m, 1.52, 1.47, 1.90, 2.325, 0, SHAKE, 4, 6)
    return m


def rail_fence(m, length, gate_end=0):
    # Local +X follows the fence and +Z is the approach side.
    for y in (.31, .62):
        m.box(0, y, 0, length, .093, .074, OAK[1])
    count = max(1, round(length / 1.03))
    for i in range(count + 1):
        x = (i / count - .5) * length
        is_gate = (gate_end == -1 and i == 0) or (gate_end == 1 and i == count)
        strength = .17 if is_gate else .104
        h = 1.25 if is_gate else .85
        m.box(x, (h - .079) / 2, 0, strength, h - .079, strength, OAK[0])
        m.tower([(x, h - .107, 0, strength * .76, strength * .76),
                 (x, h, 0, .028, .028)], 4, OAK[2], pi / 4)
        if is_gate:
            m.box(x, .23, 0, strength + .035, .096, strength + .026, STONE[2])
            m.box(x + gate_end * .073, .50, .031, .07, .122, .037, IRON)
    if gate_end:
        end = length * gate_end / 2
        m.beam((end - gate_end * min(.71, length * .82), .27, .059),
               (end, .65, .059), .087, .056, OAK[2])


def fence_at(m, x, z, width, depth, gate_end=0):
    angle = 0 if width > depth else pi / 2
    m.place(x, z, angle, rail_fence, max(width, depth), gate_end)


def churchyard():
    m = Building(899)
    # Relative to (-19.1, 0, -22.2). The far ends of the graves are old slabs.
    for x, z, w, d, gate_end in [
        (2.10, 8.875, 4.20, .15, 1), (10.125, 8.875, .85, .15, -1),
        (0, 7.075, .16, 3.75, 1), (0, 1.005, .16, 1.85, -1),
        (5.275, .08, 10.55, .16, 0),
    ]:
        fence_at(m, x, z, w, d, gate_end)
    for i, (x, z) in enumerate(((3.75, 7.80), (2.58, 7.80), (1.41, 7.80),
                                (3.75, 5.59), (2.58, 5.59))):
        for side in (-1, 1):
            for j in range(3):
                m.box(x + side * .377, .041, z + .25 + j * .305, .139,
                      .084, .278, STONE[(i + j) % len(STONE)])
        m.box(x, .037, z + 1.038, .62, .074, .146, STONE[(i + 2) % len(STONE)])
    return m


def plots():
    m = Building(904)
    # Gate leaves folded into the fence line with a 1.55 m open tending gap.
    fence_at(m, -1.395, 0, .64, .12, 1)
    fence_at(m, 1.025, 0, .70, .12, -1)
    for side in (-1, 1):
        fence_at(m, side * 1.38, -.66, .12, 1.33)
    # Three growing beds, leaf shapes and furrows share one mesh.
    for row in (-1, 0, 1):
        x = .76 * row
        m.box(x, .034, -.76, .53, .072, .94, "6d5542")
        for j in range(4):
            z = -.44 - .209 * j
            for k in range(4):
                a = k * pi / 2 + j * .42
                reach = .102 + m.random.uniform(-.027, .025)
                m.add([(x, .066, z),
                       (x + reach * cos(a - .36), .12, z + reach * sin(a - .36)),
                       (x + reach * cos(a), .19, z + reach * sin(a)),
                       (x + reach * cos(a + .36), .12, z + reach * sin(a + .36))],
                      [(0, 1, 2, 3)], ("697953", "827e51", "71855c")[row + 1])
    return m


def abbey_wing():
    m = Building(905)
    footing(m, 0, 0, .90, .38, .26, -.25)
    m.box(0, .61, 0, .91, .79, .37, "cbbb9d")
    m.box(-.30, .875, 0, .27, 1.72, .40, "d3c3a9")
    m.box(-.30, .30, 0, .32, .10, .42, STONE[2])
    m.box(-.30, 1.61, 0, .30, .11, .43, "b29b85")
    roof(m, .98, .52, 1.00, 1.185, 0, SHAKE, 2, 5)
    roof(m, .38, .51, 1.71, 1.90, .11, SHAKE, 2, 2, x=-.30)
    return m


def cells():
    m = Building(910)
    footing(m, 0, 0, 1.53, 2.94, .26, -.48)
    m.box(0, 1.02, 0, 1.49, 1.53, 2.91, "cdbb9c")
    for offset in (-.89, .70):
        m.place(.753, offset, pi / 2, opening, 0, 1.20, 0, .30, .50, OAK[1])
    m.place(0, 1.46, 0, door, 0, .211, .68, 1.40, OAK[0], OAK)
    m.place(0, 0, pi / 2, roof, 3.21, 2.06, 1.76, 2.62, .34, SHAKE, 5, 11)
    return m


def surface_texture(path):
    """Write an original neutral grain. Vertex paint supplies the regional colour."""
    side = 64
    rng = Random(2607)
    rows = bytearray()
    for y in range(side):
        rows.append(0)  # PNG filter: none
        for x in range(side):
            grain = 2 * cos(tau * (y * 17 + 3 * sin(x * tau / side)) / side)
            tooth = 3 * sin(tau * (x * 4 + y * 7) / side)
            rows.append(round(242 + grain + tooth + rng.uniform(-5, 5)))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    path.write_bytes(b"\x89PNG\r\n\x1a\n" +
                     chunk(b"IHDR", struct.pack(">IIBBBBB", side, side, 8, 0, 0, 0, 0)) +
                     chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def apply_grain(mesh, path):
    uv = mesh.uv_layers.new(name="Grain")
    for face in mesh.polygons:
        n = face.normal
        axis = max(range(3), key=lambda k: abs(n[k]))
        u, v = ((1, 2), (0, 2), (0, 1))[axis]
        for index in face.loop_indices:
            p = mesh.vertices[mesh.loops[index].vertex_index].co
            uv.data[index].uv = p[u] * 1.17, p[v] * 1.17
    mat = mesh.materials[0]
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(str(path), check_existing=True)
    image.image.pack()
    # glTF multiplies baseColorTexture by COLOR_0 automatically.
    links.new(image.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--scratch", type=Path, required=True)
    parser.add_argument("models", nargs="*")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    options.scratch.mkdir(parents=True, exist_ok=True)
    grain = options.scratch / "horezu_grain.png"
    surface_texture(grain)
    models = {
        "parish": parish, "plaster_house": lambda: house(0), "timber_house": lambda: house(1),
        "orchard_house": lambda: house(2), "workshop": workshop, "rack": rack, "kiln": kiln,
        "well": well, "churchyard": churchyard, "plots": plots,
        "abbey_wing": abbey_wing, "cells": cells,
    }
    for name in options.models or models:
        if name not in models:
            parser.error(f"unknown model {name!r}")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obj = models[name]().mesh(name)
        # One rough surface pass per prop. Pigment also supplies the iron accents.
        for face in obj.data.polygons:
            face.material_index = 0
        while len(obj.data.materials) > 1:
            obj.data.materials.pop(index=1)
        obj.data.validate(clean_customdata=False)
        apply_grain(obj.data, grain)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(
            filepath=str(options.out / f"{name}.glb"), export_format="GLB",
            export_yup=True, export_animations=False, export_cameras=False, export_lights=False,
            export_vertex_color="ACTIVE", use_selection=True,
        )


if __name__ == "__main__":
    main()
