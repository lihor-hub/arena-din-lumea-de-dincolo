"""Forme originale pentru Floarea. Rulează cu Python din mediul Blender/bpy."""
import json
from math import cos, pi, sin
import struct
from pathlib import Path

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent
TAU = 2 * pi


def linear(value):
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


def material(name, color, roughness=.92):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(linear(int(color[i:i + 2], 16) / 255)
                              for i in (0, 2, 4)) + (1.0,)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = mat.diffuse_color
    shader.inputs['Roughness'].default_value = roughness
    return mat


def mesh(name, points, faces, mat, thickness=0, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    if thickness:
        solid = obj.modifiers.new("Margini întoarse", 'SOLIDIFY')
        solid.thickness = thickness
        solid.offset = -1
    return obj


def grid(name, mat, shape, across, down, thickness=.002, closed=False, reverse=False):
    width = across if closed else across + 1
    points = [shape(col / across, row / down)
              for row in range(down + 1) for col in range(width)]
    faces = []
    for row in range(down):
        for col in range(across):
            a = row * width + col
            b = row * width + (col + 1) % width
            face = (a, a + width, b + width, b)
            faces.append(face[::-1] if reverse else face)
    return mesh(name, points, faces, mat, thickness)


def cord(name, path, radius, mat, sides=6):
    points = []
    vectors = list(map(Vector, path))
    for index, p in enumerate(vectors):
        tangent = (vectors[min(index + 1, len(path) - 1)] -
                   vectors[max(index - 1, 0)]).normalized()
        guide = Vector((0, 0, 1)) if abs(tangent.z) < .9 else Vector((1, 0, 0))
        first = tangent.cross(guide).normalized()
        second = tangent.cross(first)
        r = radius(index / (len(path) - 1)) if callable(radius) else radius
        points.extend(p + r * (cos(k * TAU / sides) * first + sin(k * TAU / sides) * second)
                      for k in range(sides))
    faces = [tuple(reversed(range(sides)))]
    for i in range(len(path) - 1):
        for j in range(sides):
            a = i * sides + j
            b = i * sides + (j + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(len(points) - sides, len(points))))
    return mesh(name, points, faces, mat)


def path(fn, count=32):
    return [fn(i / count) for i in range(count + 1)]


def arc(u, knots):
    """Catmull–Rom, cu câte un capăt repetat pentru margini."""
    where = max(0, min(1, u)) * (len(knots) - 1)
    i = min(int(where), len(knots) - 2)
    t = where - i
    a, b, c, d = (Vector(knots[max(0, i - 1)]), Vector(knots[i]),
                  Vector(knots[i + 1]), Vector(knots[min(len(knots) - 1, i + 2)]))
    return .5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                 + (-a + 3 * b - 3 * c + d) * t * t * t)


def raised(p, depth):
    return p[0], p[1], p[2] + depth


def head():
    basma = material("Basma de pânză deasă", "45484d")
    selvedge = material("Lizieră rulată cenușie", "646069")
    inner = material("Pânza întoarsă la ceafă", "3b3d45")
    silver = material("Fire cărunte", "b6a58f")
    dark = material("Păr pieptănat", "827569")
    skin = material("Pielea de pe mandibulă", "d99670", .93)
    # Marginea se ridică la frunte și cade repede după tâmplă.
    edge = [
        (0, .203, .179), (.056, .206, .174), (.105, .201, .144),
        (.134, .169, .111), (.145, .109, .084), (.160, .037, .070),
        (.176, -.038, .031), (.182, -.088, -.069),
        (.100, -.091, -.154), (0, -.084, -.179),
    ]

    def hood(u, v):
        side = 1 if u <= .5 else -1
        a = min(u, 1 - u) * 2
        x, y, z = arc(a, edge)
        bend = sin(v * pi * .5)
        crease = (.004 * sin(a * TAU * 7 + v * 3) + .002 * cos(a * TAU * 11)) * bend
        front = max(0, (z + .02) / .191)
        crown = .299 + side * .005 * sin(a * pi)
        y = crown + (y - crown) * v ** (3.7 - 2.05 * front)
        x = side * (x * bend + crease * sin(a * pi))
        z = -.013 + (z + .013) * bend + crease * (.42 + .58 * abs(2 * a - 1))
        x += .007 * sin(v * pi) + .008 * v * sin(a * pi) * (1 if side == 1 else .27)
        y += side * .011 * sin(a * pi) * v
        return x, y, z

    grid("Basma croită, strânsă la ceafă", basma, hood, 88, 34, .0028, True)

    def edge_at(t):
        x, y, z = hood(.13 + t * .74, 1)
        return x * 1.006, y - .001, z + .001

    cord("Tivul din jurul feței", path(lambda t: hood((-.127 + t * .254) % 1, 1), 44), .0039, selvedge)
    cord("Marginea întoarsă sub urechi", path(edge_at, 60), .0031, inner)

    # Pânza e adunată într-o singură prindere, la stânga cefei.
    def tuck(u, v):
        a = u * TAU
        y = -.013 - .059 * v
        swell = sin(pi * v) ** .68
        return (-.151 - .012 * v + .026 * cos(a) * swell, y + .008 * sin(a) * swell,
                -.099 + .023 * v + .037 * sin(a) * swell)

    grid("Capăt împins sub legătura basmalei", inner, tuck, 26, 16, .002, True)
    cord("Muchie de cută la legătură", path(lambda t: tuck(.21, t), 28), .0021, selvedge)

    # Păr prins sub basma, cu cărare deplasată; firele se întorc spre tâmple.
    for side in (-1, 1):
        for i in range(6):
            def strand(t):
                return (side * (.017 + .110 * t + i * .0014) - .009,
                        .213 - .056 * t * t - i * .00225,
                        .143 - .057 * t ** 2 + .003 * sin(t * pi) - i * .001)
            cord(f"Șuviță {side} {i}", path(strand, 18),
                 lambda t: .0018 + .0012 * sin(pi * t), silver if i % 3 == 1 else dark)
    # Volum jos, la unghiul mandibulei. Contururile intră în obrazul existent;
    # pomeții mobili, orbitele și buzele rămân pe capul animat.
    # Adâncimi de montaj măsurate la intervale regulate, ca proba de croi.
    # Plasa nouă îngroașă discret mandibula în fața ramurii ascendente.
    depth_rows = [
        (.014, .0914, .0856, .0783, .0685, .0515, .0140),
        (.028, .0891, .0832, .0763, .0668, .0520, .0165),
        (.045, .0875, .0809, .0738, .0640, .0509, .0175),
        (.060, .0906, .0834, .0759, .0663, .0540, .0328),
        (.076, .0988, .0939, .0866, .0767, .0638, .0450),
        (.090, .1079, .1057, .0999, .0900, .0761, .0559),
    ]
    for side in (-1, 1):
        def jaw(u, v, relief=True):
            y, *row = arc(v, depth_rows)
            span = .08 + u * .90
            query = [(d, 0) for d in row]
            depth = arc(span, query).x
            lift = .0068 * sin(pi * u) ** 2 * sin(pi * v) ** 2 if relief else 0
            return side * (.060 + span * .050), y, depth + lift - .0020

        plane = grid("Relieful mandibulei", skin, jaw, 24, 24, 0, reverse=side > 0)
        color = plane.data.color_attributes.new(name="Nuanța pielii", type='FLOAT_COLOR',
                                                domain='POINT')
        normals = []
        for vertex in plane.data.vertices:
            u = (vertex.index % 25) / 24
            v = (vertex.index // 25) / 24
            height = vertex.co.z
            warmth = max(0, min(1, (height - .061) / .029))
            alpha = sin(pi * u) ** 1.7 * sin(pi * v) ** 1.7
            color.data[vertex.index].color = (.948 + .015 * warmth, .963 - .053 * warmth,
                                              .950 - .051 * warmth, alpha)
            dx = Vector(jaw(min(u + .01, 1), v, False)) - Vector(jaw(max(u - .01, 0), v, False))
            dy = Vector(jaw(u, min(v + .01, 1), False)) - Vector(jaw(u, max(v - .01, 0), False))
            nx, ny, nz = side * dx.cross(dy).normalized()
            normals.append((nx, -nz, ny))
        plane.data.normals_split_custom_set_from_vertices(normals)

def chest():
    linen = material("Pânză spălată", "b7ad95")
    crease = material("Tiv îndoit", "9c917b")
    fabric = material("Mostră de pânză", "cbc1a5")
    yarn = material("Fir tors ocru", "b56343")
    strand = material("Răsucirea firului", "d68e5e")
    stitch = material("Împunsături de in", "d5c3a2")
    # Pieptar de lucru, cu panou îngust pe piept și gâtul lăsat liber.
    rows = [(.15, .108, .134), (.23, .125, .142), (.34, .137, .153),
            (.43, .133, .143), (.51, .115, .121), (.563, .067, .092)]

    def bib(u, v):
        y, width, depth = arc(v, rows)
        k = 2 * u - 1
        return (k * width, y - .012 * k + v**9 * .023 * abs(k),
                depth - .024 * k*k + .0035 * cos(k * (5.9 + v) * pi + v*3))

    grid("Panou de piept cu gura răscroită", linen, bib, 32, 24, reverse=True)
    for u in (0, 1):
        cord("Întăritură de margine", path(lambda v: raised(bib(u, v), .003)), .0032, crease)
        for i in range(15):
            v = .08 + i * .057
            cord("Cusătură cu pas neregulat",
                 [raised(bib(u * .96 + .02, v), .004),
                  raised(bib(u * .96 + .02, v + .016 + .003 * sin(i)), .004)], .0011, stitch)
    cord("Tivul gâtului", path(lambda u: raised(bib(u, 1), .002)), .0032, crease)

    def sample(u, v):
        k = 2 * u - 1
        return (.026 + k * (.031 - .005 * v) - .024 * v,
                .418 - .145 * v - .019 * u,
                .164 + .008 * sin(u*pi) + .010 * sin(v*pi) + .004 * u)

    grid("Mostra prinsă sub marginea pieptarului", fabric, sample, 20, 20, .0028)
    cord("Tiv strâns la mostră", path(lambda v: raised(sample(.91, v), .004)),
         .0034, crease)
    # Fir continuu: ochiul trece o dată sub și o dată peste, la marginea pânzei.
    knot = [
        (.037, .375, .177), (.052, .362, .184), (.065, .364, .185),
        (.070, .376, .192), (.066, .384, .202), (.057, .383, .201),
        (.055, .378, .196), (.060, .369, .190), (.070, .369, .198),
        (.074, .380, .203), (.080, .382, .198), (.084, .376, .196),
        (.081, .366, .194), (.068, .360, .193), (.060, .352, .192),
        (.073, .340, .181), (.065, .326, .179), (.070, .306, .176),
        (.059, .295, .172), (.061, .284, .166),
    ]
    cord("Firul Floarei și nodul de lângă capăt", path(lambda u: arc(u, knot), 100),
         lambda u: .0029 * (1 - .50 * u**8), yarn, 8)
    cord("Torsiunea firului",
         path(lambda t: arc(t, knot) + Vector((.002 * cos(t * 55 * TAU), 0,
                                               .0024 * sin(t * 55 * TAU))), 400),
         lambda t: .00085 * (1 - .46 * t**8), strand)


def skirt():
    wool = material("Șorț de lână cenușie", "515347")
    border = material("Urzeală deasă la tiv", "3a433b")
    line = material("Vargă stinsă", "a77962")
    patch = material("Petic netezit de mâini", "767463")
    sewing = material("Ață aspră de petic", "b1a38b")
    rows = [(.048, .136, .187), (-.042, .149, .190), (-.16, .168, .225),
            (-.32, .190, .258), (-.50, .202, .281), (-.641, .209, .291),
            (-.708, .202, .277)]

    def apron(u, v):
        y, width, depth = arc(v, rows)
        k = u * 2 - 1
        return (width * k + .009 * sin(pi * v),
                y - .022 * k * v - .009 * sin(k * pi),
                depth - .058 * k * k + (.004 + .005 * sin(v*pi)) *
                sin(k * (4 + 2*v) * pi + v*4))
    grid("Foia din față, încrețită sub brâu", wool,
         lambda u, v: apron(u, v), 40, 35, .003)
    grid("Tiv dublat", border, lambda u, v: raised(apron(u, .957 + .043*v), .002),
         40, 5, .0033)
    grid("Varga țesută", line, lambda u, v: raised(apron(u, .932 + .012*v), .002),
         40, 3, .001)
    for u in (0, 1):
        cord("Muchie tivită", path(lambda v: raised(apron(u, v), .002)), .0028, border)

    def mend(u, v):
        return raised(apron(.70 + .17*u + .045*v, .71 + .185*v + .021*u), .004)

    grid("Petic croit pe fir la colțul șorțului", patch,
         lambda u, v: mend(u, v), 10, 10, .002)
    for t in range(8):
        v = (t + .45) / 8
        for u, direction in ((0, 1), (1, -1)):
            cord("Cusătură peste petic", [raised(mend(u, v), .003),
                 raised(mend(u + direction*.12, v + .036), .003)], .0014, sewing)
    for t in range(5):
        u = (t + .2) / 5
        for v, direction in ((0, 1), (1, -1)):
            cord("Tiv la petic", [raised(mend(u, v), .003),
                 raised(mend(u + .082, v + direction * .07), .003)], .0014, sewing)


def cuff():
    linen = material("In strâns la încheietură", "868271")
    fold = material("Răsfrântură de pânză", "9d947d")
    thread = material("Cusătură de manșetă", "b3a68e")

    profile = [(-.273, .048, -.002), (-.274, .055, -.002), (-.267, .061, -.003),
               (-.245, .075, -.004), (-.225, .082, -.006), (-.221, .079, -.006),
               (-.223, .065, -.006)]

    def wrap(u, v):
        a = u * TAU
        y, radius, center = arc(v, profile)
        r = radius + .0013 * sin(a * 6 + v)
        return .96 * r * sin(a), y + .0015 * cos(a), center + r * cos(a)

    grid("Bentița manșetei", linen, wrap, 44, 16, .002, True, reverse=True)
    for fraction in (1 / 6, 4 / 6):
        cord("Muchie răsfrântă", path(lambda u: wrap(u, fraction), 60), .0027, fold)
    for i in range(29):
        u = i / 29
        points = []
        for u1, v in ((u, .25), (u + .013, .42)):
            x, y, z = wrap(u1, v)
            points.append((x * 1.038, y, z * 1.038))
        cord("Pas de ață", points, .0010, thread, 5)


def export_vertex_alpha(file):
    """Marchează numai relieful mandibulei pentru tranziția de la margine."""
    payload = file.read_bytes()
    length, kind = struct.unpack_from("<II", payload, 12)
    header = json.loads(payload[20:20 + length])
    for index, material in enumerate(header["materials"]):
        if material["name"] != "Pielea de pe mandibulă":
            continue
        material["alphaMode"] = "BLEND"
        for mesh_data in header["meshes"]:
            for primitive in mesh_data["primitives"]:
                if primitive.get("material") == index:
                    attrs = primitive["attributes"]
                    # bpy exportă întâi albul implicit al materialului, apoi nuanța desenată.
                    attrs["COLOR_0"] = attrs.pop("COLOR_1")
    data = json.dumps(header, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    data += b" " * (-len(data) % 4)
    buffer = payload[20 + length:]
    file.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 20 + len(data) + len(buffer),
                                 len(data), kind) + data + buffer)


for name, create in (("basma_si_chip", head), ("panza_cu_nod", chest),
                     ("sort_de_lucru", skirt), ("manseta", cuff)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    create()
    file = OUT / (name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=str(file),
        export_format='GLB', export_yup=True, export_animations=False,
        export_skins=False, export_morph=False, export_apply=True,
        export_cameras=False, export_lights=False,
    )

    if create is head:
        export_vertex_alpha(file)
