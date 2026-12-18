"""Generate Blender 4.5 landmarks for the Carpathian village.

Coordinates are in Godot local metres with +Z toward the front.
The mill exports a separate MillWheel mesh with its pivot at the axle.
"""

import argparse
from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Quaternion

# Keep regeneration limited to the requested sources and exports.
sys.dont_write_bytecode = True
from village import (
    Building, DARK, GOLD, GREEN, METALS, OAK, PLASTER, RED, SHAKE, STONE, TERRA, WOOD,
    carved_post, chimney, courses, diamond, door, eave_brace, logs, roof, steps, window, woven,
)


OUTPUT = Path(__file__).resolve().parents[1] / "godot/art/landmarks"
WHEEL_PIVOT = (1.55, 1.50, .50)
WHEEL_RADIUS = 1.32
WHEEL_YAW = -34 * pi / 180
WATER = ("3e8580", "61a293", "3e7778", "a6caac", "53938e")
MOSS = ("66694a", "77794d", "565c43")


def polar(radius, angle):
    return radius * cos(angle), radius * sin(angle)


def disc(m, x, y, z, radius, depth, color, sides=12, kind="solid"):
    outline = [(x + radius * cos(i * tau / sides), y + radius * sin(i * tau / sides))
               for i in range(sides)]
    m.panel(outline, z, depth, color, kind)


def arc(m, x, y, z, inner, outer, a, b, depth, color, kind="solid", segments=1):
    for i in range(segments):
        start, end = a + (b - a) * i / segments, a + (b - a) * (i + 1) / segments
        outline = [(x + r * cos(t), y + r * sin(t))
                   for r, t in [(inner, start), (outer, start), (outer, end), (inner, end)]]
        m.panel(outline, z, depth, color, kind)


def hollow_ring(m, x, z, y, height, inside, outside, sides, colors, phase=0, kind="solid"):
    """Build the rim and inner wall of an open basin or bucket."""
    for i in range(sides):
        a, b = phase + i * tau / sides, phase + (i + 1) * tau / sides
        outline = [(x + r * cos(t), y, z + r * sin(t))
                   for r, t in [(inside, a), (outside, a), (outside, b), (inside, b)]]
        m.prism(outline, (0, height, 0), colors[i % len(colors)], kind)


def make_wheel():
    # Build in XY, then turn the mesh so its spin axis is local X in Godot.
    m = Building(772)
    spokes = 12
    rim = WHEEL_RADIUS
    for side in (-1, 1):
        for i in range(spokes):
            a = (i - .5) * tau / spokes
            b = (i + .5) * tau / spokes
            z = .35 * side - .074
            arc(m, 0, 0, z, 1.055, rim, a + .010, b - .010, .148, OAK[i % 4], segments=2)
            arc(m, 0, 0, z + side * .048, 1.214, 1.287, a, b, .148,
                METALS[2], "metal", segments=2)
            u, v = polar(1.165, i * tau / spokes)
            disc(m, u, v, side * .451 - .014, .039, .028, GOLD, 6, "metal")
            u, v = polar(1.127, i * tau / spokes)
            p, q = polar(.195, i * tau / spokes + .094)
            m.beam((p, q, side * .331), (u, v, side * .331), .153, .113, WOOD[i % 4])
            pp, qq = polar(.38, i * tau / spokes + .057)
            uu, vv = polar(.887, i * tau / spokes + .009)
            m.beam((pp, qq, side * .395), (uu, vv, side * .395), .031, .025, OAK[2])
    for i in range(18):
        t = i * tau / 18 + .027
        a, b = polar(.976, t - .034), polar(1.287, t + .052)
        c, d = polar(1.29, t + .091), polar(.974, t + .018)
        profile = [(u, v, -.316) for u, v in (a, b, c, d)]
        m.prism(profile, (.026 * cos(t), .026 * sin(t), .634), WOOD[(i + 1) % 4])
        u, v = polar(1.269, t + .06)
        m.beam((u, v, -.31), (u, v, .334), .048, .052, OAK[(i + 2) % 4])

    disc(m, 0, 0, -.433, .269, .866, WOOD[1], 10)
    disc(m, 0, 0, -.467, .211, .934, METALS[1], 10, "metal")
    disc(m, 0, 0, -.644, .127, 1.288, WOOD[3], 8)
    for side in (-1, 1):
        disc(m, 0, 0, side * .563 - .037, .172, .074, METALS[2], 10, "metal")
        disc(m, 0, 0, side * .649 - .033, .101, .066, METALS[0], 8, "metal")
        for i in range(6):
            u, v = polar(.165, i * tau / 6)
            disc(m, u, v, side * .476 - .025, .026, .05, GOLD, 6, "metal")
    m.vertices = [(z, y, -x) for x, y, z in m.vertices]
    return m


def cask(m, x, y, z, r=.23):
    m.tower([(x, y, z, r * .8, r * .8), (x, y + .205, z, r, r),
             (x, y + .44, z, r * .83, r * .83)], 10, OAK[0])
    for height, scale in [(.084, .91), (.34, .94)]:
        m.tower([(x, y + height, z, r * scale, r * scale),
                 (x, y + height + .041, z, r * scale, r * scale)], 10, METALS[2], kind="metal")
    m.tower([(x, y + .441, z, r * .735, r * .735), (x, y + .456, z, r * .735, r * .735)],
            10, WOOD[3])
    for off in (-.078, .042):
        m.box(x + off, y + .458, z, .015, .009, .296, WOOD[0])


def mill():
    m = Building(276)
    x = -1.238
    m.box(x, .18, 0, 2.88, .36, 3.25, STONE[4])
    m.box(x, 1.441, 0, 2.66, 2.20, 3.12, WOOD[4])
    for angle, u, z, span in [(0, x, 1.58, 2.84), (pi, x, -1.58, 2.84),
                                (pi / 2, x + 1.343, 0, 3.21), (-pi / 2, x - 1.343, 0, 3.21)]:
        m.place(u, z, angle, courses, span, .018, .348, 0, 2, 6)
        m.place(u, z, angle, logs, span - .045, .34, 2.57, 0, 13)
        m.place(u, z, angle, woven, 0, 2.49, .113, span - .045, 9, base=GREEN)
    for u in (-2.54, .061):
        for z in (-1.54, 1.54):
            carved_post(m, u, z, .349, 2.663, .154, wood=WOOD[1])
    m.place(x, 1.697, 0, door, -.315, .343, .92, 1.91)
    m.place(x, 1.697, 0, window, .70, 1.428, .51, .694, shutters=True)
    m.place(x - 1.47, -.11, -pi / 2, window, 0, 1.49, .59, .759, shutters=True)
    m.place(x, -1.697, pi, window, 0, 1.49, .78, .68, arch=True, trim=OAK[1])
    roof(m, 3.20, 4.12, 2.66, 4.237, .92, SHAKE, 8, 14, x=x)
    chimney(m, -1.93, -.60, 3.19, 4.108, slate=True)
    # Loading apron stays inside the eaves; the shallow stone course anchors the scale.
    for i in range(5):
        u = -1.556 + (i - 2) * .192
        m.beam((u, .081, 2.127), (u, .35, 1.713), .186, .053, OAK[i % 4])
    cask(m, -.658, .04, 1.918, .19)
    m.tower([(-.29, 0, 1.887, .19, .16), (-.29, .26, 1.887, .209, .17),
             (-.30, .41, 1.887, .137, .13), (-.285, .482, 1.887, .081, .079)],
            8, "bc9568")
    m.box(-.285, .449, 2.001, .101, .045, .018, RED)

    # Offset bearing frames support the axle on either side of the waterwheel.
    def bearing(shape):
        for u in (-.708, .707):
            shape.box(u, .182, 0, .35, .36, .51, STONE[1])
            shape.box(u, .793, 0, .216, 1.25, .237, WOOD[1])
            shape.box(u, 1.48, 0, .22, .294, .324, WOOD[0])
            shape.box(u, 1.524, 0, .235, .204, .224, METALS[2], "metal")
            for side in (-1, 1):
                shape.beam((u, .383, side * .384), (u, 1.15, 0), .104, .108, OAK[0])
    m.place(WHEEL_PIVOT[0], WHEEL_PIVOT[2], WHEEL_YAW, bearing)

    # Stone-edged wheel race and a raised timber chute spilling onto the paddles.
    m.box(1.60, .058, -.564, 2.64, .116, 1.29, STONE[4])
    for j in range(11):
        u = .334 + .238 * j
        for z in (-1.14, -.03):
            height = .145 + m.random.uniform(-.031, .038)
            m.box(u, height / 2, z, .222, height, .26, m.random.choice(STONE))
    m.box(1.575, .117, -.584, 2.607, .016, .855, WATER[2])
    for j in range(18):
        u = .37 + .14 * j
        z = -.58 + m.random.uniform(-.36, .36)
        m.prism([(u, .128, z), (u + .116, .128, z + .018), (u + .167, .128, z + .054),
                 (u + .035, .128, z + .036)], (0, -.008, 0), WATER[j % 5])

    m.place(1.231, 1.648, 49 * pi / 180, mill_flume)
    return m, make_wheel()


def mill_flume(m):
    for u in (1.83, 2.67):
        for z in (-.46, -.855):
            m.box(u, .16, z, .31, .32, .29, STONE[2])
            carved_post(m, u, z, .28, 2.96 + .20 * (u - 1.83), .153)
        m.beam((u, .45, -.85), (u, 2.63, -.46), .094, .098, WOOD[3])
        m.box(u, 2.88 + .20 * (u - 1.83), -.643, .19, .206, .66, WOOD[1])
    for z in (-.88, -.404):
        m.beam((1.14, 2.86, z), (2.79, 3.145, z), .164, .138, OAK[0])
        m.beam((1.15, 2.96, z), (2.78, 3.245, z), .145, .077, WOOD[3])
    m.beam((1.12, 2.889, -.643), (2.79, 3.175, -.643), .347, .051, WATER[1])
    # Small crest foam at the chute mouth, with the terrain supplying the stream.
    for i in range(5):
        z = -.774 + .065 * i
        m.prism([(1.163, 2.892, z), (1.115, 2.889, z + .016),
                 (1.055, 2.742 + .027 * i, z + .037), (1.102, 2.787, z + .055)],
                (0, .003, .005), WATER[i % 5])


def rosette(m, x, y, z, radius, field=GREEN, petals=8):
    disc(m, x, y, z, radius, .033, WOOD[4], 16)
    disc(m, x, y, z + .031, radius * .875, .015, field, 16)
    for i in range(petals):
        a = i * tau / petals
        petal = [(x + r * cos(t), y + r * sin(t))
                 for r, t in [(.20 * radius, a), (.53 * radius, a - .16),
                              (.80 * radius, a), (.53 * radius, a + .16)]]
        m.inlay(petal, z + .048, GOLD if i % 2 == 0 else PLASTER[1])
    disc(m, x, y, z + .047, .186 * radius, .02, RED, 8)
    disc(m, x, y, z + .066, .080 * radius, .012, GOLD, 8)


def votive(m, x, y, z, size=.14):
    m.tower([(x, y, z, size * .82, size * .82),
             (x, y + .064, z, size, size)], 8, METALS[0], kind="metal")
    m.tower([(x, y + .057, z, size * .81, size * .81),
             (x, y + .222, z, size * .73, size * .73)], 8, "ffca75", kind="glass")
    for j in range(4):
        u, v = polar(size * .79, (j + .5) * tau / 4)
        m.box(x + u, y + .141, z + v, .016, .17, .016, METALS[2], "metal")
    m.tower([(x, y + .211, z, size * .88, size * .88),
             (x, y + .293, z, size * .49, size * .49),
             (x, y + .32, z, size * .19, size * .19)], 8, METALS[0], kind="metal")


def apron(m, x, z, width, bottom, top):
    outline = [(x - width / 2, top), (x + width / 2, top)]
    outline.extend((x + width / 2 - i * width / 16,
                    bottom + (.045 if i % 2 else 0)) for i in range(17))
    m.panel(outline, z, .028, "d9c09a")
    m.box(x, bottom + .102, z + .028, width, .103, .012, RED)
    for i in range(6):
        u = x + (i - 2.5) * width / 6.4
        m.inlay(diamond(u, bottom + .102, width * .085, .071), z + .035, GOLD)
    for side in (-1, 1):
        m.box(x + side * width * .414, (bottom + top) / 2, z + .031, .027,
              top - bottom - .03, .015, GREEN)


def spring():
    m = Building(822)
    m.tower([(0, 0, 0, 2.18, 1.83), (0, .151, 0, 2.16, 1.80),
             (0, .208, 0, 2.035, 1.698)], 8, STONE[4])
    # Broken-edged paving around an octagonal carved stone basin.
    for i in range(12):
        a = i * tau / 12
        for radius in (1.39, 1.74):
            x, z = radius * cos(a), radius * .79 * sin(a)
            m.tower([(x, .184, z, .162, .154), (x, .221 + m.random.uniform(-.003, .019),
                       z, .153, .151)], 6, m.random.choice(STONE))
    m.tower([(0, .182, .015, 1.102, .956), (0, .314, .015, 1.093, .946),
             (0, .371, .015, 1.012, .891)], 12, STONE[4], pi / 12)
    hollow_ring(m, 0, .015, .306, .473, .837, 1.029, 12, STONE, pi / 12)
    hollow_ring(m, 0, .015, .400, .142, 1.017, 1.045, 12, (GREEN, "60928a"), pi / 12)
    hollow_ring(m, 0, .015, .670, .123, 1.00, 1.061, 12, (STONE[1], STONE[4]), pi / 12)
    hollow_ring(m, 0, .015, .759, .094, .801, 1.083, 12, STONE, pi / 12)
    hollow_ring(m, 0, .015, .850, .022, .802, 1.061, 12, (STONE[2], STONE[3]), pi / 12)
    m.tower([(0, .583, .015, .852, .852), (0, .601, .015, .852, .852)],
            12, WATER[0], pi / 12)
    for j in range(12):
        a = j * tau / 12
        r = m.random.uniform(.21, .493)
        x, z = polar(r, a)
        u, v = polar(.16 + m.random.uniform(-.06, .07), a + .49)
        m.prism([(x, .604, z), (x + u * .92, .604, z + v * .90),
                 (x + u * 1.46, .604, z + v * 1.54), (x + .057, .604, z + .036)],
                (0, -.009, 0), WATER[(j + 1) % 5])
    for i in range(12):
        a = i * tau / 12
        m.place(1.015 * sin(a), .015 + 1.015 * cos(a), a, Building.inlay,
                diamond(0, .476, .179, .103), .043, GOLD)
    # Back stela, brass spout, faceted rivulet and ripples.
    m.box(0, .744, -.552, .823, .232, .291, STONE[2])
    m.panel([(-.35, .793), (-.35, 1.311), (-.27, 1.492), (0, 1.66),
             (.27, 1.492), (.35, 1.311), (.35, .793)], -.693, .274, STONE[1])
    m.panel([(-.255, .842), (-.251, 1.297), (0, 1.527), (.251, 1.297),
             (.255, .842)], -.417, .047, "607f76")
    rosette(m, 0, 1.278, -.373, .158, field=RED)
    for side in (-1, 1):
        m.inlay(diamond(side * .18, 1.051, .098, .249), -.367, GOLD)
    m.beam((0, 1.033, -.412), (0, 1.033, -.154), .105, .094, METALS[0], "metal")
    m.beam((0, 1.015, -.159), (.006, .955, -.144), .094, .09, METALS[0], "metal")
    m.beam((0, .953, -.141), (.004, .764, -.125), .048, .052, WATER[1])
    m.beam((.004, .764, -.125), (.017, .607, -.104), .039, .048, WATER[3])
    for j in range(3):
        radii = (.072 + j * .077, .093 + j * .086)
        for i in range(9):
            a, b = i * tau / 9 + .036, (i + 1) * tau / 9 - .036
            patch = [(r * cos(t) + .019, .609 + .001 * j, r * sin(t) - .108)
                     for r, t in [(radii[0], a), (radii[1], a), (radii[1], b), (radii[0], b)]]
            m.add(patch, [(0, 1, 2, 3)], WATER[(j + 2) % 5])

    for x in (-1.397, 1.397):
        for z in (-1.067, 1.067):
            m.box(x, .247, z, .323, .194, .322, STONE[3])
            carved_post(m, x, z, .323, 2.661, .200, wood=OAK[0])
            m.beam((x, 2.05, z), (x, 2.598, z * .492), .119, .108, WOOD[2])
            eave_brace(m, x, 2.596, z, 1 if x < 0 else -1, .53, OAK[2])
    for z in (-1.07, 1.07):
        m.box(0, 2.603, z, 3.064, .227, .200, WOOD[1])
        woven(m, 0, 2.608, z + .116, 2.745, 12, base=GREEN)
    roof(m, 3.93, 3.34, 2.763, 4.12, 1.28, TERRA, 8, 16)
    woven(m, 0, 2.739, 1.728, 3.31, 14, base=GREEN)
    rosette(m, 0, 2.687, 1.772, .193, field=RED)
    for x in (-1.389, 1.389):
        m.beam((x, 2.435, 1.20), (x, 2.17, 1.28), .021, .021, METALS[2], "metal")
        votive(m, x, 1.867, 1.28, .111)
    steps(m, 0, 1.482, 1.21, .202)

    # Open wooden bucket on a shelf, with a forged carry handle.
    m.box(1.401, .742, -.564, .621, .099, .482, OAK[0])
    m.beam((1.393, .443, -.885), (1.393, .729, -.557), .092, .104, WOOD[1])
    hollow_ring(m, 1.44, -.56, .795, .31, .137, .176, 10, OAK)
    hollow_ring(m, 1.44, -.56, 1.079, .050, .163, .190, 10, (METALS[2],), kind="metal")
    arc(m, 1.44, 1.075, -.566, .163, .191, 0, pi, .023, METALS[2], "metal", 9)
    return m, None


def shrine():
    m = Building(130)
    m.tower([(0, 0, 0, 1.433, 1.03), (0, .177, 0, 1.4, .996),
             (0, .242, 0, 1.323, .912)], 8, STONE[4])
    m.box(0, .267, -.109, 2.231, .120, 1.487, STONE[2])
    steps(m, 0, .679, 1.29, .207)
    for side in (-1, 1):
        x = .87 * side
        carved_post(m, x, .499, .322, 2.649, .167, wood=OAK[0])
        carved_post(m, x, -.545, .323, 2.649, .167)
        m.box(x, 1.48, -.549, .16, 2.18, .234, WOOD[1])
        m.beam((x, 2.12, .495), (x, 2.57, -.035), .089, .125, OAK[0])
        eave_brace(m, x, 2.582, .501, -side, .38, OAK[2])
        for j in range(7):
            y = .482 + j * .275
            m.box(.919 * side, y, -.352, .113, .266, .486, WOOD[(j + side) % 5])
        m.panel(diamond(x, 1.710, .169, .285), .594, .019, GREEN)
        m.inlay(diamond(x, 1.710, .094, .169), .616, GOLD)
    for i in range(11):
        x = (i - 5) * .156
        m.box(x, 1.446, -.635, .149, 2.115, .121, WOOD[i % 5])
    for y in (.478, 2.403):
        m.box(0, y, -.535, 1.785, .116, .191, OAK[1])
    # Broad roadside cross, with a carved star and coloured icon panel.
    m.panel([(-.14, .384), (.14, .384), (.17, 1.676), (.626, 1.676),
             (.66, 1.901), (.172, 1.901), (.172, 2.407), (0, 2.548),
             (-.172, 2.407), (-.172, 1.901), (-.66, 1.901), (-.626, 1.676),
             (-.17, 1.676)], -.416, .197, OAK[0])
    m.box(0, 1.468, -.194, .211, 1.91, .073, GREEN)
    m.box(0, 1.802, -.194, 1.20, .141, .074, GREEN)
    for x in (-.516, 0, .516):
        rosette(m, x, 1.805, -.146, .113 if x else .209, field=RED if x else GREEN)
    for y in (.71, 2.147, 2.293):
        m.inlay(diamond(0, y, .130, .157), -.151, GOLD)
    m.box(0, 1.063, .007, 1.343, .122, .699, WOOD[1])
    apron(m, 0, .367, .83, .725, 1.119)
    for x in (-.395, .395):
        votive(m, x, 1.12, .16, .08)
    m.panel([(-.163, 1.135), (.163, 1.135), (.163, 1.442), (0, 1.582),
             (-.163, 1.442)], .006, .044, WOOD[4])
    m.panel([(-.130, 1.169), (.130, 1.169), (.130, 1.428), (0, 1.532),
             (-.130, 1.428)], .05, .013, "a9743d")
    m.panel([(-.093, 1.176), (-.071, 1.279), (0, 1.329), (.071, 1.279),
             (.093, 1.176)], .064, .01, RED)
    disc(m, 0, 1.351, .064, .069, .012, GOLD, 12)
    disc(m, 0, 1.341, .077, .038, .008, PLASTER[0], 10)
    roof(m, 2.80, 2.14, 2.661, 3.558, .89, SHAKE, 7, 11)
    # Forehead fascia and hanging scallops beneath the shingled shelter.
    woven(m, 0, 2.607, 1.053, 2.514, 10, base=RED)
    for i in range(11):
        x = (i - 5) * .225
        m.panel([(x - .077, 2.534), (x + .077, 2.534), (x + .047, 2.458),
                 (x, 2.422 + .007 * (i % 3)), (x - .047, 2.458)], 1.030, .065, OAK[2])
    m.box(0, 3.745, 0, .107, .537, .117, OAK[1])
    m.box(0, 3.812, 0, .452, .098, .108, OAK[1])
    for x, y in [(0, 3.984), (-.202, 3.811), (.202, 3.811)]:
        m.panel(diamond(x, y, .109, .129), .058, .026, GOLD)
    return m, None


def ruined_wall(m, left, right, entrance):
    """One side of the open octagonal shell, including its exposed inner stone."""
    w = 1.69
    knots = [(-w / 2, left), (-.46, left + .095), (-.37, left - .104),
             (.07, (left + right) / 2 - .119), (.30, right + .06),
             (.45, right - .084), (w / 2, right)]

    def cap(x):
        for (u, a), (v, b) in zip(knots, knots[1:]):
            if x <= v:
                return a + (b - a) * (x - u) / (v - u)
        return right

    if entrance:
        spring_y, radius = 1.592, .501
        curve = [(radius * cos(pi * i / 12), spring_y + radius * sin(pi * i / 12))
                 for i in range(13)]
        profile = [(-w / 2, .22), (-radius, .22), *reversed(curve),
                   (radius, .22), (w / 2, .22), *reversed(knots)]
        m.panel(profile, -.405, .406, STONE[4])
        for i in range(11):
            a, b = i * pi / 11 + .019, (i + 1) * pi / 11 - .019
            arc(m, 0, spring_y, -.428, radius, .706, a, b, .536,
                STONE[(i * 3 + i // 4) % len(STONE)])
            # Separate weathered outer faces mask the dark mortar at the chipped arch.
            arc(m, 0, spring_y, .11, radius + .022, .693, a + .010, b - .013, .023,
                STONE[(i + 2) % len(STONE)])
        for side in (-1, 1):
            for j in range(5):
                m.box(side * .573, .357 + j * .271, .060, .171 + .032 * (j % 2), .254,
                      .211, STONE[(j + 1) % len(STONE)])
            m.box(side * .606, 1.613, .108, .221, .117, .201, STONE[2])
    else:
        m.panel([(-w / 2, .22), (w / 2, .22), *reversed(knots)], -.405, .406, STONE[4])

    rows = 17
    for row in range(rows):
        y0 = .235 + row * .349
        y1 = y0 + .334
        cuts = [-w / 2, w / 2]
        cuts.extend(-w / 2 + (i + (.5 if row % 2 else 0)) * w / 4
                    + m.random.uniform(-.059, .059)
                    for i in range(0 if row % 2 else 1, 4))
        if entrance and y0 < 2.302:
            half = .673 if y0 < 1.590 else max(.105, (.705**2 - (y0 - 1.590)**2) ** .5)
            cuts.extend((-half, half))
        else:
            half = 0
        cuts.sort()
        for a, b in zip(cuts, cuts[1:]):
            if b - a < .099 or abs((a + b) / 2) < half:
                continue
            a, b = a + .008, b - .009
            top_a, top_b = min(y1, cap(a)), min(y1, cap(b))
            if min(top_a, top_b) < y0 + .095:
                continue
            c = min(.044, (b - a) / 4)
            clipping = [(a + c, y0), (b - c, y0), (b, y0 + c),
                        (b, top_b - c), (b - c, top_b), (a + c, top_a),
                        (a, top_a - c), (a, y0 + c)]
            z = .030 + m.random.uniform(.012, .105)
            tint = m.random.choice(STONE)
            front = [(x, y, z - .016) for x, y in clipping]
            toe = [(x, y, -.016) for x, y in clipping[:2]]
            m.add([*front, *toe], [tuple(range(8)), (1, 0, 8, 9)], tint)
            # Inner return is visible from the valley road and from above.
            if row > 4:
                m.inlay(clipping, -.413 - .012 * (row % 2), STONE[(row + 2) % len(STONE)])
            if (row + int((a + .94) * 7)) % 11 == 2:
                cx = (a + b) / 2
                m.inlay([(a + .03, y0 + .037), (cx, y0 + .09),
                         (b - .031, y0 + .067), (b - .046, y0 + .023),
                         (cx - .043, y0 + .022)], z - .012, m.random.choice(MOSS))
    for i, ((a, u), (b, v)) in enumerate(zip(knots, knots[1:])):
        y_a, y_b = u + .015, v + .018
        m.prism([(a + .005, y_a, .048), (b - .005, y_b, .034),
                 (b - .013, y_b + .024, -.36), (a + .011, y_a + .029, -.401)],
                (0, -.105, 0), STONE[(i + 1) % len(STONE)])


def beacon(m, x, y, z):
    for i in range(3):
        a = i * tau / 3 + .24
        u, v = polar(.333, a)
        p, q = polar(.209, a)
        m.beam((x + u, y + .02, z + v), (x + p, y + .593, z + q),
               .083, .076, METALS[2], "metal")
        u, v = polar(.388, a)
        m.box(x + u, y + .025, z + v, .155, .047, .141, METALS[1], "metal")
    m.tower([(x, y + .403, z, .24, .24), (x, y + .488, z, .294, .294),
             (x, y + .64, z, .424, .423), (x, y + .723, z, .435, .434)],
            12, METALS[2], kind="metal")
    hollow_ring(m, x, z, y + .674, .086, .344, .453,
                12, (METALS[1], METALS[0], METALS[2]), kind="metal")
    for j in range(8):
        a = tau * j / 8
        u, v = polar(.269, a)
        p, q = polar(.10, a + .48)
        m.beam((x + u, y + .758, z + v), (x + p, y + .797, z + q),
               .11, .081, ("60362a", "bd4c23", "ef6e21")[j % 3],
               "solid" if j % 3 == 0 else "fire")
    for j in range(7):
        a = tau * j / 7
        u, v = polar(.231 if j else .045, a)
        h = m.random.uniform(.265, .56) + (.17 if j == 0 else 0)
        m.tower([(x + u, y + .756, z + v, .115, .121),
                 (x + .056 + u * .80, y + .756 + h * .55, z + v * .55, .077, .063),
                 (x + .080 + u * .6, y + .756 + h, z + v * .45, .012, .011)],
                5, ("ffe693", "ffbb50", "f68932")[j % 3], kind="fire")


def watch():
    m = Building(972)
    m.tower([(0, 0, 0, 2.344, 2.344), (0, .167, 0, 2.344, 2.344),
             (0, .263, 0, 2.253, 2.253)], 8, STONE[4], pi / 8)
    heights = [3.42, 3.52, 4.26, 5.22, 5.94, 5.63, 5.11, 3.87]
    for i, h in enumerate(heights):
        a = i * tau / 8
        m.place(2.036 * sin(a), 2.036 * cos(a), a, ruined_wall,
                h, heights[i - 1], i == 0)
    steps(m, 0, 2.112, 1.16, .225)

    # Breakaway stones and surviving merlons along the higher rear edge.
    for i in range(15):
        a = tau * i / 15 + .065
        radius = m.random.uniform(1.910, 2.094)
        x, z = radius * sin(a), radius * cos(a)
        if z > 1.55 and abs(x) < .83:
            continue
        top = m.random.uniform(.227, .48)
        m.tower([(x, .076, z, .221, .213), (x + .014, top - .095, z, .23, .216),
                 (x + .019, top, z, .126, .182)], 5, m.random.choice(STONE), a)
        if i % 4 == 0:
            m.tower([(x + .022, top - .054, z, .126, .147),
                     (x + .022, top + .006, z, .108, .126)], 5, MOSS[i % 3], a)
    for a, u, y, h in [(3 * pi / 4, .44, 5.08, .68), (pi, -.49, 5.80, .66),
                        (pi, .45, 5.45, .57), (5 * pi / 4, -.31, 5.48, .71),
                        (3 * pi / 2, -.56, 4.78, .44)]:
        m.place(2.036 * sin(a), 2.036 * cos(a), a, Building.panel,
                [(u - .238, y), (u + .229, y), (u + .199, y + h * .75),
                 (u + .114, y + h), (u - .179, y + h - .09)],
                -.40, .455, STONE[1])
        for offset in (.16, .34):
            m.place(2.036 * sin(a), 2.036 * cos(a), a, Building.box,
                    u, y + offset, .056, .421, .135, .111, STONE[2])

    # The lookout and its brazier stand inside the broken front parapet.
    for j in range(15):
        x = (j - 7) * .198
        depth = 2.917 - .385 * (abs(x) / 1.51) ** 2
        m.box(x, 3.293, -.187, .192, .108, depth, WOOD[(j * 3) % 5])
    for z in (-1.20, .87):
        m.box(0, 3.185, z, 3.281, .163, .191, WOOD[1])
    for x in (-1.208, 1.208):
        m.beam((x, 2.66, -.978), (x, 3.22, -1.667), .193, .191, OAK[0])
    for x in (-.678, -.238):
        m.beam((x, .245, .955), (x, 3.337, -.85), .105, .121, WOOD[2])
    for i in range(11):
        t = (i + 1) / 12
        m.box(-.458, .245 + t * 3.092, .955 - t * 1.805, .527, .059, .102, OAK[0])
    m.tower([(.36, 3.346, .523, .588, .585), (.36, 3.424, .523, .571, .563)],
            8, STONE[2], pi / 8)
    beacon(m, .36, 3.424, .523)
    # Frayed signal pennant on a surviving beam.
    m.beam((-1.16, 3.294, -1.282), (-1.16, 5.795, -1.282), .092, .095, WOOD[1])
    m.panel([(-1.156, 5.683), (-.657, 5.624), (-.818, 5.484), (-.736, 5.328),
             (-.921, 5.366), (-.960, 5.301), (-1.156, 5.364)],
            -1.256, .034, RED)
    m.inlay(diamond(-.978, 5.510, .117, .124), -1.218, GOLD)
    return m, None


BUILDERS = {"mill": mill, "spring": spring, "shrine": shrine, "watch": watch}


def center_footprint(building):
    """Move the ground-level origin to the centre of the plan."""
    xs, ys, zs = zip(*building.vertices)
    x_center, z_center, floor = (min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2, min(ys)
    building.vertices = [(x - x_center, y - floor, z - z_center)
                         for x, y, z in building.vertices]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    parser.add_argument("models", nargs="*", metavar="MODEL", help=", ".join(BUILDERS))
    options = parser.parse_args()
    for name in options.models:
        if name not in BUILDERS:
            parser.error(f"unknown landmark {name!r}")
    if bpy.app.version[:2] != (4, 5):
        raise SystemExit("Run with Blender 4.5's Python module")
    options.out.mkdir(parents=True, exist_ok=True)
    for name in options.models or BUILDERS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        body, wheel = BUILDERS[name]()
        if wheel is None:
            center_footprint(body)
        obj = body.mesh(name.title())
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        if wheel is not None:
            rotor = wheel.mesh("MillWheel")
            x, y, z = WHEEL_PIVOT
            rotor.location = (x, -z, y)
            rotor.rotation_mode = "QUATERNION"
            rotor.rotation_quaternion = Quaternion((0, 0, 1), WHEEL_YAW)
            rotor.select_set(True)
        bpy.ops.export_scene.gltf(
            filepath=str(options.out / f"{name}.glb"),
            export_format="GLB",
            export_yup=True,
            export_animations=False,
            export_cameras=False,
            export_lights=False,
            export_vertex_color="MATERIAL",
            use_selection=True,
        )


if __name__ == "__main__":
    main()
