"""Build five rigid Carpathian village modules with Blender 4.5.

Run with python art/village.py in an environment with bpy 4.5. Geometry is
authored in Godot metres with +Z toward the front and Y up.
"""

import argparse
from functools import lru_cache
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parents[1] / "godot/art/village"
WOOD = ("563529", "674333", "78503b", "8e6145", "422c27")
OAK = ("924c31", "ad6240", "ba7248", "a15938")
STONE = ("77716e", "817978", "918784", "a3988e", "6e696b", "888881")
PLASTER = ("e4c9a1", "eddbb6", "dabb92", "cfab81")
TERRA = ("ab5741", "b76148", "914338", "c47754", "9c4636", "a2543f")
STRAW = ("b68a53", "c19350", "d0a65e", "aa7742", "b38345", "d8af6a")
SHAKE = ("554e52", "65565a", "736264", "68545a", "4f4b51", "78666a")
GOLD = "d8a355"
RED = "a7473d"
GREEN = "447774"
DARK = "352729"
METALS = ("9a7750", "675b50", "444650")


@lru_cache(maxsize=None)
def rgba(rgb):
    components = (int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
                 for c in components) + (1.0,)


def material(name, roughness, metallic=0, emission=None, strength=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    tint = nodes.new("ShaderNodeVertexColor")
    tint.layer_name = "Paint"
    mat.node_tree.links.new(tint.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if emission:
        shader.inputs["Emission Color"].default_value = rgba(emission)
        shader.inputs["Emission Strength"].default_value = strength
    return mat


class Building:
    def __init__(self, seed):
        self.vertices = []
        self.faces = []
        self.paint = []
        self.random = Random(seed)

    def mesh(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        editable = bmesh.new()
        editable.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(editable, faces=list(editable.faces))
        editable.to_mesh(mesh)
        editable.free()

        slots = {"solid": material("Painted wood, stone and roof", .88),
                 "metal": material("Forged metal", .64, .48),
                 "glass": material("Amber window glass", .58, emission="f99a42", strength=.78),
                 "fire": material("Furnace fire", .8, emission="ff5b1d", strength=1.6)}
        active = {kind for _, kind in self.paint}
        indices = {}
        for kind, mat in slots.items():
            if kind in active:
                indices[kind] = len(mesh.materials)
                mesh.materials.append(mat)
        paint = mesh.color_attributes.new(name="Paint", type="FLOAT_COLOR", domain="CORNER")
        for face, (rgb, kind) in zip(mesh.polygons, self.paint, strict=True):
            face.material_index = indices[kind]
            for i in face.loop_indices:
                paint.data[i].color = rgba(rgb)
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj

    def add(self, vertices, faces, color, kind="solid"):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(offset + i for i in face) for face in faces)
        self.paint.extend([(color, kind)] * len(faces))

    def prism(self, face, offset, color, kind="solid"):
        n = len(face)
        back = [(x + offset[0], y + offset[1], z + offset[2]) for x, y, z in face]
        sides = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        self.add([*face, *back], [tuple(range(n)), tuple(reversed(range(n, 2 * n))), *sides],
                 color, kind)

    def box(self, x, y, z, w, h, d, color, kind="solid"):
        self.prism([(x - w / 2, y - h / 2, z - d / 2),
                    (x + w / 2, y - h / 2, z - d / 2),
                    (x + w / 2, y + h / 2, z - d / 2),
                    (x - w / 2, y + h / 2, z - d / 2)], (0, 0, d), color, kind)

    def panel(self, outline, z, thickness, color, kind="solid"):
        self.prism([(x, y, z) for x, y in outline], (0, 0, thickness), color, kind)

    def inlay(self, outline, z, color):
        vertices = [(x, y, z) for x, y in reversed(outline)]
        self.add(vertices, [tuple(range(len(vertices)))], color)

    def beam(self, a, b, w, d, color, kind="solid"):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        reference = Vector((0, 0, 1)) if abs(axis.z) < .9 else Vector((1, 0, 0))
        side = axis.cross(reference).normalized() * (w / 2)
        depth = axis.cross(side).normalized() * (d / 2)
        self.prism([a - side - depth, a + side - depth, a + side + depth, a - side + depth],
                   b - a, color, kind)

    def tower(self, rings, sides, color, phase=0, kind="solid"):
        vertices = [(x + rx * cos(phase + tau * i / sides), y, z + rz * sin(phase + tau * i / sides))
                    for x, y, z, rx, rz in rings for i in range(sides)]
        faces = [tuple(reversed(range(sides)))]
        for row in range(len(rings) - 1):
            a = row * sides
            for i in range(sides):
                j = (i + 1) % sides
                faces.append((a + i, a + j, a + j + sides, a + i + sides))
        end = len(vertices)
        faces.append(tuple(range(end - sides, end)))
        self.add(vertices, faces, color, kind)

    def place(self, x, z, angle, draw, *args, **kwargs):
        start = len(self.vertices)
        draw(self, *args, **kwargs)
        c, s = cos(angle), sin(angle)
        self.vertices[start:] = [(x + u * c + v * s, y, z - u * s + v * c)
                                 for u, y, v in self.vertices[start:]]


def diamond(x, y, w, h):
    return [(x - w / 2, y), (x, y + h / 2), (x + w / 2, y), (x, y - h / 2)]


def woven(m, x, y, z, width, n, base=RED, stitch=GOLD):
    m.box(x, y, z, width, .177, .048, base)
    for offset in (-.069, .069):
        m.box(x, y + offset, z + .027, width, .017, .015, stitch)
    step = (width - .12) / n
    for i in range(n):
        u = x + step * (i - (n - 1) / 2)
        m.inlay(diamond(u, y, min(.202, step * .72), .111), z + .036, stitch)
        m.inlay(diamond(u, y, min(.101, step * .38), .057), z + .038, base)
        if i < n - 1:
            m.inlay(diamond(u + step / 2, y, .024, .031), z + .035, PLASTER[1])


def carved_post(m, x, z, bottom, top, width, wood=WOOD[1]):
    m.box(x, (top + bottom) / 2, z, width, top - bottom, width, wood)
    for y in (bottom + .09, top - .095):
        m.box(x, y, z, width + .083, .115, width + .072, WOOD[4])
        m.box(x, y + .064, z, width + .047, .035, width + .05, OAK[2])
    for y in (bottom + .28, top - .30):
        m.panel(diamond(x, y, width * .83, .195), z + width / 2, .021, GOLD)
        m.panel(diamond(x, y, width * .40, .106), z + width / 2 + .019, .011, RED)


def window(m, x, y, w, h, shutters=False, arch=False, trim=WOOD[1]):
    """Front-mounted window on the wall plane at Z = 0."""
    if arch:
        spring = y + h * .10
        rim = [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2)]
        rim.extend((x + w / 2 * cos(i * pi / 6), spring + h * .40 * sin(i * pi / 6))
                   for i in range(7))
    else:
        rim = [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2),
               (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)]
    m.panel(rim, -.018, .080, trim)
    panes = [(x + (u - x) * .75, y + (v - y) * .79) for u, v in rim]
    m.panel(panes, .063, .023, "ffd082", "glass")
    m.box(x, y - .018, .096, .81 * w, .044, .044, trim)
    m.box(x, y - h * .035, .096, .045, .84 * h, .044, trim)
    m.box(x, y - h / 2 - .025, .083, w + .164, .075, .224, OAK[1])
    if not arch:
        m.box(x, y + h / 2 + .032, .084, w + .145, .068, .191, OAK[1])
    if shutters:
        for side in (-1, 1):
            u = x + side * w * .69
            for i in range(3):
                m.box(u + (i - 1) * w * .119, y, .056, w * .114, h * 1.02, .090,
                      GREEN if i != 1 else "518680")
            for off in (-.31, .31):
                m.box(u, y + off * h, .111, w * .374, .051, .029, WOOD[1])
            m.panel(diamond(u, y, w * .24, h * .29), .105, .027, GOLD)


def door(m, x, bottom, w, h, trim=WOOD[1], color=OAK, arch=False):
    spring = bottom + h - w / 2
    if arch:
        border = [(x - w / 2, bottom), (x + w / 2, bottom)]
        border.extend((x + w / 2 * cos(i * pi / 10), spring + w / 2 * sin(i * pi / 10))
                      for i in range(11))
        m.panel(border, -.035, .11, trim)
    else:
        m.box(x, bottom + h / 2, .025, w, h, .12, trim)
    step = (w - .174) / 7
    for i in range(7):
        u = x + (i - 3) * step
        height = h - .102
        if arch:
            height = spring - bottom + ((w / 2 - .077) ** 2 - (u - x) ** 2) ** .5
        m.box(u, bottom + height / 2, .094, step - .014, height, .045, color[i % len(color)])
    for y in (bottom + .32, bottom + h * .69):
        m.box(x, y, .126, w * .79, .085, .047, METALS[2], "metal")
        for i in range(5):
            m.box(x + (i - 2) * w * .15, y, .159, .033, .04, .025, METALS[0], "metal")
    m.box(x + w * .29, bottom + h * .47, .144, .086, .185, .038, METALS[1], "metal")
    m.box(x + w * .29, bottom + h * .48, .185, .126, .047, .064, GOLD, "metal")
    m.box(x, bottom + .027, .091, w + .161, .074, .269, STONE[2])


def courses(m, width, bottom, top, z, rows, columns, colors=STONE, recess=None):
    """Staggered courses of coarse stone on an exterior face."""
    row_h = (top - bottom) / rows
    span = width / columns
    for row in range(rows):
        y = bottom + (row + .5) * row_h
        gaps = recess(y) if recess else []
        cuts = [-width / 2, width / 2]
        cuts.extend(-width / 2 + (i + (.5 if row % 2 else 0)) * span
                    + m.random.uniform(-.082, .082) for i in range(1 if row % 2 == 0 else 0, columns))
        cuts.extend(edge for pair in gaps for edge in pair)
        cuts.sort()
        for a, b in zip(cuts, cuts[1:]):
            if b - a < .11:
                continue
            if any(start < (a + b) / 2 < end for start, end in gaps):
                continue
            lift = m.random.uniform(.049, .105)
            clip = min(.058, (b - a) * .15, row_h * .24)
            y0, y1 = y - row_h * .46, y + row_h * .46
            outline = [(a + clip, y0), (b - clip, y0), (b - .016, y0 + clip),
                       (b - .021, y1 - clip), (b - clip, y1), (a + clip, y1),
                       (a + .016, y1 - clip), (a + .014, y0 + clip)]
            front = [(u, v, z + lift - .023) for u, v in outline]
            toe = [(u, v, z - .023) for u, v, _ in front[:2]]
            m.add([*front, *toe], [tuple(range(8)), (1, 0, 8, 9)], m.random.choice(colors))


def roof(m, width, depth, eave, ridge, hip, colors, rows, cols, x=0, z=0):
    """Four-sided roof with staggered individually shaped tiles; hip=0 is gabled."""
    hx, hz = width / 2, depth / 2
    base = [(x - hx, eave, z + hz), (x + hx, eave, z + hz),
            (x + hx, eave, z - hz), (x - hx, eave, z - hz)]
    peak_a, peak_b = (x - hx + hip, ridge, z), (x + hx - hip, ridge, z)
    peaks = (peak_a, peak_b, peak_b, peak_a)

    for face, (a, b) in enumerate(zip(base, base[1:] + base[:1])):
        c, d = peaks[(face + 1) % 4], peaks[face]
        av, bv, cv, dv = [Vector(p) for p in (a, b, c, d)]
        m.beam(a, b, .159, .164, WOOD[1])
        if hip == 0 and face % 2:
            m.prism([a, b, c], ((-.045 if face == 1 else .045), 0, 0), WOOD[2])
            for i in range(1, rows):
                t = i / rows
                p, q = av.lerp(cv, t), bv.lerp(cv, t)
                shift = Vector((.018 if face == 1 else -.018, 0, 0))
                m.beam(p + shift, q + shift, .058, .047, WOOD[i % len(WOOD)])
            continue
        backing = [a, b, c] if c == d else [a, b, c, d]
        m.prism(backing, (0, -.081, 0), colors[0])

        def point(u, v, lift):
            return av.lerp(dv, v).lerp(bv.lerp(cv, v), u) + Vector((0, lift, 0))

        for row in range(rows):
            t0, t1 = row / rows, (row + 1) / rows
            length = (point(1, t0, 0) - point(0, t0, 0)).length
            count = max(1, round(cols * length / width))
            step = 1 / count
            cuts = [0, 1]
            cuts.extend((i + (.5 if row % 2 else 0)) * step
                        for i in range(0 if row % 2 else 1, count))
            cuts.sort()
            for u, v in zip(cuts, cuts[1:]):
                gap = min((v - u) * .085, .007)
                lift = m.random.uniform(.028, .067)
                border = min((v - u) * .17, .013)
                a0, b0 = u + gap, v - gap
                outline = [point(a0, t0 + .020, lift), point(a0 + border, t0, lift),
                           point(b0 - border, t0, lift), point(b0, t0 + .020, lift),
                           point(b0, min(t1 + .014, .995), .034),
                           point(a0, min(t1 + .014, .995), .034)]
                toe = [point(a0 + border, t0, lift - .052), point(b0 - border, t0, lift - .052)]
                m.add([*outline, *toe], [tuple(range(6)), (2, 1, 6, 7)], m.random.choice(colors))
    if (Vector(peak_a) - Vector(peak_b)).length > .02:
        length = peak_b[0] - peak_a[0]
        caps = max(2, round(length / .25))
        for i in range(caps):
            left = peak_a[0] + i * length / caps
            m.prism([(left, ridge - .046, z - .108), (left, ridge + .071, z),
                     (left, ridge - .046, z + .108), (left, ridge - .066, z)],
                    (length / caps * .98, 0, 0), colors[(i + 2) % len(colors)])


def steps(m, x, z, w, rise=.16):
    for i in range(3):
        h = rise * (3 - i) / 3
        m.box(x, h / 2, z + .125 * i, w + .073 * i, h, .26,
              STONE[(i + 2) % len(STONE)])


def chimney(m, x, z, bottom, top, slate=False):
    colors = STONE if slate else TERRA
    m.box(x, (top + bottom) / 2, z, .47, top - bottom, .43, colors[2])
    for i in range(6):
        y = bottom + (top - bottom) * (i + .5) / 6
        m.box(x, y, z, .483 + (i % 2) * .044, (top - bottom) / 6 - .013,
              .452, colors[i % len(colors)])
        m.box(x + (-.103 if i % 2 else .104), y, z + .23, .019, (top - bottom) / 6 - .025,
              .012, colors[2])
    m.box(x, top, z, .60, .12, .55, colors[1])
    m.box(x, top + .066, z, .36, .025, .315, DARK)


def eave_brace(m, x, y, z, direction, length, color=WOOD[3]):
    m.beam((x, y - length, z), (x + direction * length, y, z), .135, .160, color)


def cottage():
    m = Building(318)
    m.box(0, .129, 0, 4.63, .258, 3.40, STONE[4])
    m.box(0, 1.30, 0, 4.42, 2.10, 3.22, PLASTER[0])
    for angle, x, z, span in [(0, 0, 1.69, 4.62), (pi, 0, -1.69, 4.62),
                              (pi / 2, 2.305, 0, 3.36), (-pi / 2, -2.305, 0, 3.36)]:
        m.place(x, z, angle, courses, span, .015, .255, 0, 2, 9)
        m.place(x * .962, z * .962, angle, cottage_wall, span - .21, angle != 0)
    steps(m, -.66, 1.88, 1.04, .267)
    m.place(0, 1.652, 0, door, -.66, .266, 1.01, 1.94)
    m.place(0, 1.652, 0, window, .99, 1.382, .75, .83, shutters=True)
    m.place(-2.219, 0, -pi / 2, window, .16, 1.368, .65, .71, shutters=True)
    m.place(2.219, 0, pi / 2, window, -.18, 1.368, .65, .71, shutters=True)
    woven(m, 0, 2.36, 1.714, 4.46, 15)
    roof(m, 5.57, 4.49, 2.50, 4.24, 1.16, STRAW, 8, 29)
    for z in (-2.249, 2.249):
        for i in range(44):
            x = (i - 21.5) * .124
            tip = 2.428 + m.random.uniform(-.063, .035)
            tuft = [(x - .057, 2.551), (x + .057, 2.548),
                    (x + .043, tip + .024), (x - .008, tip), (x - .056, tip + .020)]
            m.prism([(u, y, z) for u, y in tuft], (0, 0, .051 if z > 0 else -.051),
                    m.random.choice(STRAW))
    chimney(m, 1.37, -.62, 3.45, 4.42)
    return m


def cottage_wall(m, width, side):
    m.box(0, .324, 0, width + .08, .141, .115, WOOD[2])
    m.box(0, 2.24, 0, width + .08, .170, .126, WOOD[1])
    for x in (-width / 2 + .10, width / 2 - .10):
        carved_post(m, x, .005, .28, 2.28, .155)
        eave_brace(m, x, 2.23, .022, 1 if x < 0 else -1, .49)
    for x in ((-.71, .66) if side else (.085,)):
        m.box(x, 1.321, .007, .112, 1.97, .119, WOOD[3])
    for x in (-width / 2 + .36, width / 2 - .36):
        n = 1 if x < 0 else -1
        m.beam((x, .37, .007), (x + n * .36, .80, .007), .099, .10, WOOD[3])
    for i in range(6):
        x = (i - 2.5) * (width - .43) / 6
        m.box(x, 2.25, .085, .067, .055, .029, OAK[2])


def forge():
    m = Building(136)
    m.box(0, .082, 0, 5.25, .164, 4.37, STONE[4])
    for i in range(10):
        for j in range(8):
            x = (i - 4.5) * .51 + m.random.uniform(-.020, .020)
            z = (j - 3.5) * .52 + m.random.uniform(-.025, .025)
            m.box(x, .155, z, .475, .063 + m.random.uniform(0, .021), .49,
                  m.random.choice(STONE))
    for j in range(12):
        y = .275 + j * .199
        for i in range(8):
            m.box((i - 3.5) * .61, y, -1.982, .604, .189, .157,
                  WOOD[(i + 2 * j) % len(WOOD)])
        for side in (-1, 1):
            m.box(2.436 * side, y, -1.243, .145, .192, 1.53, WOOD[(side + j) % len(WOOD)])

    for x in (-2.386, 2.386):
        for z in (-1.985, 1.746):
            carved_post(m, x, z, .172, 2.69, .218)
        m.beam((x, 2.557, -2.05), (x, 2.557, 1.96), .191, .201, WOOD[1])
    for z in (-1.931, 1.749):
        m.box(0, 2.612, z, 5.22, .258, .217, WOOD[1])
        for x in (-2.353, 2.353):
            eave_brace(m, x, 2.55, z, 1 if x < 0 else -1, .53)
    woven(m, 0, 2.614, 1.875, 3.91, 13, base=GREEN)
    roof(m, 5.75, 4.75, 2.77, 4.49, .85, TERRA, 8, 19)
    chimney(m, -1.33, -1.08, 3.51, 4.76, slate=True)

    # Stepped masonry hearth, with a recessed orange firebox beneath its hood.
    x = -1.35
    m.box(x, .325, -.64, 1.73, .345, 1.38, STONE[3])
    m.box(x, .588, -1.015, 1.47, .28, .729, STONE[5])
    m.box(x, .881, -1.35, 1.52, .673, .447, STONE[1])
    for side in (-1, 1):
        m.box(x + side * .641, .893, -.96, .26, .675, .939, STONE[2])
    m.box(x, .711, -.881, .984, .075, .722, DARK)
    m.box(x, 1.246, -.951, 1.52, .20, 1.02, STONE[3])
    m.tower([(x, 1.33, -.951, 1.00, .69), (x, 1.52, -.988, .93, .64),
             (x, 2.32, -1.081, .37, .36), (x, 2.49, -1.081, .37, .36)],
            4, STONE[4], pi / 4)
    for i in range(7):
        a, b = i * pi / 7, (i + 1) * pi / 7
        arch = [(x + rx * cos(t), .915 + ry * sin(t))
                for rx, ry, t in [(.673, .375, a), (.673, .375, b),
                                  (.497, .224, b), (.497, .224, a)]]
        m.panel(arch, -.483, .132, STONE[(i + 2) % len(STONE)])
    for side in (-1, 1):
        for j in range(3):
            m.box(x + .587 * side, .635 + j * .112, -.419, .197, .103, .14,
                  STONE[(j + side) % len(STONE)])

    for i in range(12):
        u, v = x + m.random.uniform(-.436, .436), m.random.uniform(-1.11, -.55)
        m.tower([(u, .744, v, .077, .081), (u, .805, v, .080, .083)],
                5, ("a23a27", "d44b29", "ff9339")[i % 3], kind="fire")
    for i in range(7):
        u, v = x + (i - 3) * .12, -.95 + (i % 3) * .097
        h = m.random.uniform(.16, .37)
        m.tower([(u, .771, v, .090, .076), (u + .056, .771 + h * .53, v, .042, .041),
                 (u + .065, .771 + h, v - .019, .008, .007)],
                5, ("ffaf35", "ffd078", "ff7428")[i % 3], kind="fire")

    # Anvil, quench barrel, bench and blacksmith's hammer.
    m.tower([(.89, .168, .60, .414, .331), (.92, .247, .60, .395, .320),
             (.94, .759, .60, .340, .291)], 10, WOOD[2])
    m.box(.94, .782, .60, .52, .117, .37, METALS[2], "metal")
    m.box(.95, .895, .60, .342, .19, .249, METALS[2], "metal")
    m.prism([(.48, 1.036, .445), (1.29, 1.036, .445), (1.55, 1.059, .559),
             (1.55, 1.059, .625), (1.29, 1.036, .765), (.48, 1.036, .765)],
            (0, -.108, 0), METALS[1], "metal")
    m.box(.50, .972, .60, .23, .169, .321, METALS[2], "metal")
    m.beam((.76, 1.075, .471), (1.09, 1.075, .656), .052, .057, OAK[2])
    m.box(1.088, 1.105, .653, .124, .106, .222, METALS[2], "metal")

    for x_pos, z_pos in [(1.862, .032), (-1.907, .738)]:
        m.tower([(x_pos, .168, z_pos, .249, .246), (x_pos, .526, z_pos, .316, .311),
                 (x_pos, .823, z_pos, .263, .267)], 12, OAK[0])
        for y, rad in [(.258, .269), (.38, .293), (.722, .286), (.80, .273)]:
            m.tower([(x_pos, y, z_pos, rad, rad), (x_pos, y + .051, z_pos, rad, rad)],
                    12, METALS[2], kind="metal")
        m.tower([(x_pos, .822, z_pos, .223, .223), (x_pos, .828, z_pos, .22, .22)],
                12, GREEN)
    m.box(1.222, .913, -1.47, 1.69, .13, .52, WOOD[2])
    for x_pos in (.53, 1.91):
        m.box(x_pos, .546, -1.47, .14, .685, .366, WOOD[1])
    m.place(0, -1.885, 0, window, .70, 1.749, .79, .64, trim=WOOD[4])
    return m


def logs(m, span, bottom, top, z, rows):
    h = (top - bottom) / rows
    for i in range(rows):
        shade = m.random.choice(WOOD)
        y = bottom + (i + .5) * h
        half = span / 2 + (.078 if i % 2 == 0 else 0)
        section = [(-half, y - h * .405, z), (-half, y - h * .298, z + .088),
                   (-half, y + h * .298, z + .088), (-half, y + h * .405, z)]
        m.prism(section, (half * 2, 0, 0), shade)


def spire(m, center_z, profile, colors, sides=8):
    """Nested shake courses following an octagonal bell spire profile."""
    m.tower([(0, y, center_z, rad - .024, rad - .024) for y, rad in profile],
            sides, colors[0], pi / sides)
    for row, ((y0, r0), (y1, r1)) in enumerate(zip(profile, profile[1:])):
        for j in range(sides):
            a, b = (j + .5) * tau / sides, (j + 1.5) * tau / sides

            def point(u, y, rad):
                return (rad * ((1 - u) * cos(a) + u * cos(b)), y,
                        center_z + rad * ((1 - u) * sin(a) + u * sin(b)))

            for col in range(3 if row < 6 else 2):
                count = 3 if row < 6 else 2
                u0, u1 = (col + .024) / count, (col + .976) / count
                front = [point(u0, y0, r0), point(u1, y0, r0),
                         point(u1, y1 + .014, r1 + .016), point(u0, y1 + .014, r1 + .016)]
                toe = [point(u0, y0 - .033, r0 - .015), point(u1, y0 - .033, r0 - .015)]
                m.add([*front, *toe], [(0, 1, 2, 3), (1, 0, 4, 5)], m.random.choice(colors))


def church():
    m = Building(888)
    m.box(0, .122, -.187, 3.75, .244, 3.68, STONE[4])
    m.box(0, 1.34, -.187, 3.53, 2.32, 3.56, WOOD[4])
    for angle, x, z, span in [(0, 0, 1.61, 3.65), (pi, 0, -1.99, 3.65),
                              (pi / 2, 1.788, -.19, 3.58), (-pi / 2, -1.788, -.19, 3.58)]:
        m.place(x, z, angle, courses, span, .019, .235, 0, 2, 8)
        m.place(x, z, angle, logs, span, .23, 2.56, 0, 13)

    for x, angle in [(-1.874, -pi / 2), (1.874, pi / 2)]:
        for z in (-1.04, .525):
            m.place(x, z, angle, window, 0, 1.618, .47, .865, arch=True, trim=OAK[1])
    for x in (-1.245, 1.245):
        m.place(0, 1.698, 0, window, x, 1.49, .382, .665, arch=True)
    for x in (-.81, .81):
        carved_post(m, x, 1.96, .227, 2.66, .162, wood=OAK[0])
    steps(m, 0, 1.980, 1.31, .224)
    m.place(0, 1.699, 0, door, 0, .229, 1.21, 2.04, arch=True)
    woven(m, 0, 2.299, 2.014, 1.78, 6, base=RED)
    m.beam((-.98, 2.365, 1.997), (0, 2.72, 1.997), .154, .22, OAK[1])
    m.beam((.98, 2.365, 1.997), (0, 2.72, 1.997), .154, .22, OAK[1])
    for x in (-.81, .81):
        eave_brace(m, x, 2.348, 1.955, 1 if x < 0 else -1, .36)
    roof(m, 4.62, 4.80, 2.57, 4.29, 1.60, SHAKE, 9, 17)
    m.tower([(0, 3.69, .75, .935, .866), (0, 4.31, .75, .935, .866),
             (0, 4.53, .75, .865, .809)], 4, WOOD[1], pi / 4)
    m.box(0, 4.48, .75, 1.565, .136, 1.483, OAK[0])
    for angle, x, z in [(0, 0, 1.44), (pi, 0, .062), (pi / 2, .70, .75), (-pi / 2, -.70, .75)]:
        m.place(x, z, angle, woven, 0, 4.325, 0, 1.31, 5, base=GREEN)
    for x in (-.58, .58):
        for z in (.19, 1.31):
            carved_post(m, x, z, 4.49, 5.798, .15, wood=OAK[0])
    for z in (.19, 1.31):
        for x in (-.57, .57):
            eave_brace(m, x, 5.723, z, 1 if x < 0 else -1, .34)
    m.box(0, 5.736, .75, 1.39, .142, 1.31, WOOD[2])
    m.beam((-.44, 5.607, .75), (.44, 5.607, .75), .13, .135, WOOD[0])
    m.tower([(0, 4.896, .75, .349, .349), (0, 4.969, .75, .325, .325),
             (0, 5.093, .75, .250, .25), (0, 5.371, .75, .207, .207),
             (0, 5.425, .75, .128, .128)], 12, METALS[0], kind="metal")
    m.tower([(0, 4.79, .75, .074, .074), (0, 5.015, .75, .06, .06)],
            8, METALS[2], kind="metal")
    spire(m, .75, [(5.79, 1.034), (5.97, .967), (6.19, .798), (6.39, .653),
                   (6.65, .538), (6.92, .431), (7.21, .351), (7.53, .277),
                   (7.86, .206), (8.19, .136), (8.53, .07), (8.70, .033)], SHAKE)
    m.tower([(0, 8.67, .75, .096, .096), (0, 8.79, .75, .081, .081),
             (0, 8.853, .75, .041, .041)], 8, METALS[0], kind="metal")
    m.box(0, 9.114, .75, .075, .608, .067, METALS[0], "metal")
    m.box(0, 9.218, .75, .486, .062, .067, METALS[0], "metal")
    m.beam((-.12, 8.999, .75), (.12, 9.071, .75), .055, .061, METALS[0], "metal")
    return m


def manor():
    m = Building(1972)
    m.box(0, .182, -.218, 5.29, .364, 3.64, STONE[4])
    m.box(0, 1.33, -.218, 5.09, 2.03, 3.43, PLASTER[0])
    m.box(0, 3.468, -.218, 5.23, 2.28, 3.55, PLASTER[1])
    for angle, x, z, width in [(0, 0, 1.602, 5.24), (pi, 0, -2.039, 5.24),
                               (pi / 2, 2.648, -.218, 3.62), (-pi / 2, -2.648, -.218, 3.62)]:
        m.place(x, z, angle, courses, width, .014, .359, 0, 2, 9)
        m.place(x * .97, z * .976, angle, manor_wall, width, angle == 0)

    steps(m, 0, 1.767, 1.37, .334)
    m.place(0, 1.507, 0, door, 0, .344, 1.34, 1.99, trim=WOOD[4], arch=True)
    for x in (-1.59, 1.59):
        m.place(0, 1.507, 0, window, x, 1.435, .73, .85, shutters=True)
    for x in (-1.72, 0, 1.72):
        m.place(0, 1.583, 0, window, x, 3.507, .84, 1.14, shutters=True, arch=True, trim=OAK[0])
    for x, angle in [(-2.629, -pi / 2), (2.629, pi / 2)]:
        for z in (-1.05, .618):
            m.place(x, z, angle, window, 0, 3.493, .675, .919, shutters=True, arch=True)
        m.place(x, -.192, angle, window, 0, 1.478, .55, .676, shutters=True)
    for x in (-1.59, 1.59):
        m.place(x, -2.005, pi, window, 0, 3.475, .72, .989, arch=True)

    # Deep carved gallery with woven rails, returns, and stone footings.
    m.box(0, 2.368, 1.869, 5.45, .186, .952, WOOD[1])
    for i in range(24):
        m.box((i - 11.5) * .224, 2.467, 1.867, .218, .057, .92,
              WOOD[i % len(WOOD)])
    for x in (-2.505, -1.368, 1.368, 2.505):
        m.box(x, .234, 2.187, .28, .465, .308, STONE[2])
        carved_post(m, x, 2.187, .45, 2.379, .168)
        carved_post(m, x, 2.187, 2.447, 4.609, .168, wood=OAK[0])
        eave_brace(m, x, 4.542, 2.183, 1 if x < 0 else -1, .327, OAK[2])
    for left, right in [(-2.676, -1.361), (-1.361, 1.361), (1.361, 2.676)]:
        rail(m, (left + right) / 2, right - left, 2.215)
    for sign in (-1, 1):
        m.place(2.612 * sign, 1.893, sign * pi / 2, rail, 0, .685, 0)

    woven(m, 0, 4.582, 2.19, 5.37, 17)
    roof(m, 5.80, 4.82, 4.68, 6.32, 1.36, TERRA, 8, 17)
    chimney(m, -1.54, -.73, 5.43, 6.62, slate=True)
    chimney(m, 1.54, -.73, 5.43, 6.62, slate=True)
    return m


def manor_wall(m, width, front):
    for y, h in [(.417, .144), (2.265, .196), (4.505, .154)]:
        m.box(0, y, .018, width, h, .148, WOOD[1])
    for x in (-width / 2 + .093, width / 2 - .093):
        m.box(x, 2.452, .017, .167, 4.17, .157, WOOD[1])
        eave_brace(m, x, 4.469, .031, 1 if x < 0 else -1, .463)
    for x in (-width * .205, width * .205):
        m.box(x, 3.39, .03, .133, 2.11, .129, WOOD[3])
    if not front:
        woven(m, 0, 2.285, .104, width - .141, max(5, round(width * 3)), base=GREEN)


def rail(m, x, width, z):
    for y in (2.588, 3.142):
        m.box(x, y, z, width, .092, .139, WOOD[0])
    n = max(3, round(width / .237))
    step = (width - .082) / n
    for i in range(n):
        u = x + (i - (n - 1) / 2) * step
        m.box(u, 2.86, z, .044, .538, .071, OAK[1])
        m.panel(diamond(u, 2.87, step * .69, .311), z + .03, .035, GREEN)
        m.inlay(diamond(u, 2.87, step * .363, .159), z + .068, GOLD)


def slit(m, x, y, w, h):
    m.panel([(x - w * .57, y - h * .53), (x + w * .57, y - h * .53),
             (x + w * .40, y + h * .36), (x, y + h * .61), (x - w * .40, y + h * .36)],
            -.02, .09, STONE[4])
    m.panel([(x - w * .31, y - h * .44), (x + w * .31, y - h * .44),
             (x + w * .208, y + h * .32), (x, y + h * .47), (x - w * .208, y + h * .32)],
            .072, .011, DARK)
    m.box(x, y - .035, .085, w * .24, h * .644, .015, "ffb457", "glass")
    m.box(x, y - h * .539, .036, w + .185, .091, .201, STONE[2])


def fort():
    m = Building(1404)
    m.box(0, .134, 0, 5.41, .268, 4.50, STONE[4])
    m.box(0, .306, 0, 5.24, .20, 4.36, STONE[1])
    m.box(0, 2.306, 0, 4.85, 3.842, 4.03, STONE[4])
    m.box(0, 4.27, 0, 5.06, .192, 4.23, STONE[3])

    for angle, x, z, width in [(0, 0, 2.016, 4.83), (pi, 0, -2.016, 4.83),
                               (pi / 2, 2.434, 0, 4.016), (-pi / 2, -2.434, 0, 4.016)]:
        openings = [(-1.51, 2.961), (1.51, 2.961)] if angle == 0 else [(0, 2.66)]
        for u, y in openings:
            m.place(x, z, angle, slit, u, y, .22, .704)

        def recess(y):
            gaps = [(u - .126, u + .126) for u, height in openings if abs(y - height) < .425]
            if angle == 0 and y < 2.53:
                half = max(.14, .80 - max(0, y - 1.93) * .82)
                gaps.append((-half, half))
            return gaps

        m.place(x, z, angle, courses, width, .398, 4.188, 0, 10, 8, recess=recess)
        for u in (-width / 2 + .133, width / 2 - .133):
            for i in range(10):
                length = .331 if i % 2 else .487
                corner = u + (.068 if u < 0 else -.068)
                m.place(x, z, angle, Building.box, corner, .59 + .351 * i, .059,
                        length, .241, .14, STONE[(i + 2) % len(STONE)])

    m.place(0, 2.029, 0, door, 0, .374, 1.53, 2.11, trim=WOOD[4],
            color=(WOOD[0], WOOD[1], WOOD[2]), arch=True)
    steps(m, 0, 2.029, 1.72, .373)
    for side in (-1, 1):
        for j in range(5):
            m.box(side * .823, .521 + j * .245, 2.101, .26, .231, .244, STONE[(j + 2) % 6])
    for i in range(11):
        a, b = i * pi / 11 + .019, (i + 1) * pi / 11 - .019
        rim = [(rx * cos(t), 1.719 + rx * sin(t))
               for rx, t in [(.958, a), (.958, b), (.716, b), (.716, a)]]
        m.panel(rim, 2.040, .235, STONE[(i + 3) % 6])

    # The upper watch floor projects over the limestone with heavy timber corbels.
    m.box(0, 4.55, 0, 5.29, .404, 4.29, WOOD[1])
    m.box(0, 5.231, 0, 5.18, 1.245, 4.22, WOOD[4])
    for angle, x, z, width in [(0, 0, 2.12, 5.24), (pi, 0, -2.12, 5.24),
                               (pi / 2, 2.602, 0, 4.22), (-pi / 2, -2.602, 0, 4.22)]:
        m.place(x, z, angle, gallery, width)
    m.panel([(-.394, 4.965), (-.397, 5.570), (0, 5.652), (.397, 5.570),
             (.394, 4.965), (0, 4.72)], 2.23, .097, WOOD[0])
    m.panel([(-.318, 4.99), (-.324, 5.524), (0, 5.591), (.324, 5.524),
             (.318, 4.99), (0, 4.807)], 2.322, .035, RED)
    m.panel(diamond(0, 5.239, .391, .416), 2.352, .031, GOLD)
    for a, b in [((0, 5.441), (0, 5.04)), ((-.15, 5.261), (.15, 5.261))]:
        m.beam((*a, 2.396), (*b, 2.396), .068, .038, METALS[2], "metal")
    roof(m, 5.62, 4.82, 5.91, 7.873, 2.24, TERRA, 8, 16)
    m.tower([(0, 7.871, 0, .174, .174), (0, 8.061, 0, .136, .136),
             (0, 8.196, 0, .032, .032)], 8, METALS[0], kind="metal")
    m.box(0, 8.337, 0, .046, .388, .048, METALS[2], "metal")
    m.panel([(.012, 8.516), (.631, 8.468), (.481, 8.354), (.632, 8.237), (.012, 8.298)],
            -.029, .058, RED)
    m.panel(diamond(.25, 8.370, .142, .11), .028, .009, GOLD)
    return m


def gallery(m, width):
    n = round(width / .237)
    span = width / n
    for i in range(n):
        x = (i - (n - 1) / 2) * span
        if not (i % 5 == 2):
            m.box(x, 5.24, .065, span - .017, 1.13, .16, WOOD[i % len(WOOD)])
        else:
            m.box(x, 4.989, .065, span - .019, .62, .16, WOOD[3])
            m.box(x, 5.713, .065, span - .019, .183, .16, WOOD[3])
            m.place(x, .071, 0, slit, 0, 5.432, .147, .311)
    for y in (4.647, 5.838):
        m.box(0, y, .078, width + .051, .114, .219, WOOD[1])
    corbels = round(width / .70)
    for i in range(corbels):
        x = (i - (corbels - 1) / 2) * (width - .224) / corbels
        m.box(x, 4.505, .144, .193, .208, .279, OAK[1])
        m.beam((x, 4.158, -.061), (x, 4.476, .211), .149, .158, WOOD[2])
    woven(m, 0, 5.698, .152, width - .11, round(width / .36), base=RED)


BUILDERS = {"house": cottage, "forge": forge, "church": church, "manor": manor, "fort": fort}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    parser.add_argument("models", nargs="*", metavar="MODEL", help=", ".join(BUILDERS))
    options = parser.parse_args()
    for name in options.models:
        if name not in BUILDERS:
            parser.error(f"unknown village module {name!r}")
    if bpy.app.version[:2] != (4, 5):
        raise SystemExit("Run with Blender 4.5's Python module")
    options.out.mkdir(parents=True, exist_ok=True)
    for name in options.models or BUILDERS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obj = BUILDERS[name]().mesh(name.title())
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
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
