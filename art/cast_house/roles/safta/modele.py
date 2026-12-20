"""Construiește piesele statice ale Saftei în Blender, pornind de la articulații."""
from math import cos, exp, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector


DESTINATION = Path(__file__).resolve().parent


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def linear(srgb):
    return srgb / 12.92 if srgb < .04045 else ((srgb + .055) / 1.055) ** 2.4


def rgba(code):
    return tuple(linear(int(code[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.,)


def material(name, code, roughness=.87, metal=0, cloth=False):
    item = bpy.data.materials.new(name)
    item.use_nodes = True
    item.use_backface_culling = False
    nodes = item.node_tree.nodes
    surface = nodes.get("Principled BSDF")
    surface.inputs["Base Color"].default_value = rgba(code)
    surface.inputs["Roughness"].default_value = roughness
    surface.inputs["Metallic"].default_value = metal
    if cloth:
        vertex_color = nodes.new("ShaderNodeVertexColor")
        vertex_color.layer_name = "Pânză"
        item.node_tree.links.new(vertex_color.outputs["Color"], surface.inputs["Base Color"])
    return item


def xyz(point):
    x, y, z = point
    return (x, -z, y)


def mesh(name, points, faces, mat, paint=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(p) for p in points], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for poly in data.polygons:
        poly.use_smooth = True
    colors = data.color_attributes.new(name="Pânză", type="FLOAT_COLOR",
                                       domain="POINT")
    for color, point in zip(colors.data, points):
        color.color = paint(point) if paint else (1., 1., 1., 1.)
    return obj


def sheet(name, nx, ny, position, mat, paint=None, thickness=.003, wrap=False):
    columns = nx if wrap else nx + 1
    vertices = [position(x / nx, y / ny)
                for y in range(ny + 1) for x in range(columns)]
    faces = []
    for y in range(ny):
        for x in range(nx):
            a = y * columns + x
            b = y * columns + (x + 1) % columns
            faces.append((a, b, b + columns, a + columns))
    obj = mesh(name, vertices, faces, mat, paint)
    if thickness:
        edge = obj.modifiers.new("Margini întoarse", "SOLIDIFY")
        edge.thickness = thickness
        edge.offset = 0
    return obj


def cord(name, path, width, mat, taper=0):
    vertices = []
    points = [Vector(p) for p in path]
    for i, center in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        across = tangent.cross(Vector((0, 0, 1))).normalized()
        if across.length < .02:
            across = tangent.cross(Vector((0, 1, 0))).normalized()
        normal = tangent.cross(across)
        radius = width * (1 - taper * abs(2 * i / (len(points) - 1) - 1) ** 2)
        for j in range(6):
            angle = j * tau / 6
            vertices.append(center + radius * (cos(angle) * across + sin(angle) * normal))
    faces = [(i * 6 + j, i * 6 + (j + 1) % 6,
              (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j)
             for i in range(len(points) - 1) for j in range(6)]
    faces.extend((tuple(reversed(range(6))), tuple(range(len(vertices) - 6, len(vertices)))))
    mesh(name, vertices, faces, mat)


def shade(base, light):
    return tuple(min(1, channel * light) for channel in rgba(base)[:3]) + (1.,)


def stitch_row(name, path, count, gap, width, mat):
    for i in range(count):
        cord(name, [path((i + t) / count) for t in (0, gap / 2, gap)],
             width, mat, .45)


def kerchief():
    linen = material("In cenușiu", "a49a80", cloth=True)
    selvage = material("Tiv îndoit", "645c4c")
    thread = material("Ață de in", "b6a58e")
    hair = material("Păr pieptănat", "493631", .75, cloth=True)

    def linen_color(p):
        x, y, z = p
        tooth = .065 * sin(x * 390 + y * 140) * sin(z * 219 - y * 420)
        fade = .10 * exp(-((y - .207) / .026) ** 2)
        return shade("ae9e85", .90 + tooth + fade + .062 * sin(x * 81 + z * 34 + y * 43))

    def crown(u, v):
        a = (u - .5) * tau
        start = .188 + .017 * cos(a) + .008 * sin(a + .45) - .009 * sin(a) ** 2
        y = start + (.303 - start) * v
        # Secțiune asimetrică, aplatizată peste cărarea părului.
        t = min(1, max(0, (y - .206) / .099))
        dome = (1 - t ** 2.4) ** .64
        fold = (.0046 * sin(7 * a + v * 3) + .0034 * sin(13 * a - 4 * v)) * (1 - .85 * v)
        rx = (.163 + fold) * dome
        rz = (.161 + fold + .012 * exp(-((y - .234) / .026) ** 2) * max(0, cos(a)) ** 4) * dome
        return sin(a) * rx - .006 * sin(v * pi / 2), y, cos(a) * rz - .020 * v

    sheet("Calotă strânsă peste cărare", 88, 42, crown, linen, linen_color, .003, True)
    cord("Margine întoarsă",
         [crown(i / 110, .02) for i in range(111)], .003, selvage)
    stitch_row("Punct de tiv", lambda p: (lambda x, y, z:
               (x * 1.014, y, z * 1.014))(*crown(p, .027)), 92, .57, .0008, thread)

    def back(u, v):
        boundary = .805 + .050 * sin(pi * v)
        a = boundary + (tau - 2 * boundary) * u
        edge = abs(2 * u - 1) ** 14
        fold = (.007 * cos(a * 11 + 3 * v) + .003 * sin(a * 17 - v)) * (1 - .55 * v)
        y = -.133 + .059 * edge + (.340 - .058 * edge) * v + .011 * cos(a) * (1 - v)
        radius = .174 - .019 * v + fold
        x = radius * sin(a) - .010 * exp(-((a - 4.65) / .59) ** 2) * (1 - v)
        z = radius * cos(a) - .018 - .004 * v
        return x, y, z

    sheet("Pânza petrecută peste ceafă", 70, 38, back, linen, linen_color, .0035)
    cord("Tiv la ceafă", [back(i / 83, .016) for i in range(84)], .003, selvage)
    for edge in (0, 1):
        cord("Muchie pe lângă ureche", [back(edge, j / 39) for j in range(40)], .003, selvage)
    # Capăt lat pe stânga, adunat peste pliurile din pânza de dedesubt.
    def left_fold(u, v):
        return (-.116 - .093 * v + (.073 - .026 * v) * (u - .5),
                .045 - .198 * v + .017 * sin(pi * u) * v,
                .005 - .059 * v + .011 * sin(pi * u))
    sheet("Capăt lat, petrecut în stânga", 17, 26, left_fold, linen, linen_color, .004)
    cord("Lizieră la capătul petrecut", [left_fold(i / 23, .972) for i in range(24)], .0023, selvage)

    for side in (-1, 1):
        for offset in range(3):
            def lock(u, v):
                root = v * v
                x = side * (.087 + .020 * root + .006 * offset + .009 * (u - .5) * sin(pi * v))
                y = .199 - (.094 - offset * .009) * v + .005 * offset
                z = .111 - .072 * root + .005 * sin(pi * u) + .004 * offset
                return x, y, z
            sheet("Șuviță netezită", 7, 18, lock, hair,
                  lambda p: shade("493631", .78 + .29 * sin(p[0] * 1340 + p[1] * 53) ** 2),
                  .0012)
        for i in range(4):
            path = [(side * (.091 + i * .0035 + .023 * t * t),
                     .195 - (.079 - i * .008) * t, .120 + i * .002 - .062 * t * t)
                    for t in [j / 17 for j in range(18)]]
            cord("Fir cărunt la tâmplă", path, .00068,
                 material(f"Argintiu stins {side} {i}", "71635a" if i % 2 else "8c7d72"), .8)

    # Pliuri oblice la ceafă și capete scurte, înfășurate sub nod.
    for i in range(3):
        cord("Pliu strâns spre ceafă",
             [(.138 - .055 * t, -.049 - .058 * t + i * .011,
               -.094 - .088 * sin(t * pi / 2)) for t in [j / 25 for j in range(26)]],
             .0043, selvage, .68)
    for i in range(2):
        def knot_tail(u, v):
            width = (.011 + .023 * sin(pi * v / 2)) * (u - .5)
            x = .079 + (.052 if i == 0 else -.035) * v + width
            y = -.085 - (.073 if i == 0 else .043) * v + .013 * sin(u * pi) * v
            z = -.179 + .061 * v - .019 * sin(u * pi) - .009 * i
            return x, y, z
        sheet("Capăt băgat sub nod", 12, 16, knot_tail, linen, linen_color, .004)
    cord("Nod plat de ceafă",
         [(.061 + .043 * (j / 26), -.091 + .015 * sin(j * pi / 26),
           -.173 - .014 * sin(j * pi / 26)) for j in range(27)], .012, selvage, .72)


def canvas_color(p):
    x, y, z = p
    crease = .079 * sin(x * 95 + y * 19) + .038 * sin(x * 305 - y * 271)
    worn = .11 * exp(-((y + .52) / .08) ** 2)
    dust = exp(-((x + .082) / .12) ** 2 - ((y + .24) / .22) ** 2)
    blend = .37 * dust * (.74 + .26 * sin(x * 290 + y * 144) ** 2)
    canvas = shade("416763", 1.0 + crease + worn)
    flour = rgba("aaa78f")
    return tuple(a * (1 - blend) + b * blend for a, b in zip(canvas, flour))


def bib():
    canvas = material("Pânză deasă", "416763", cloth=True)
    edging = material("Pânză pe bie", "314b46")
    thread = material("Tighel", "9caa93")
    ties = material("Legături din in", "bdb294")

    def front(u, v):
        side = 2 * u - 1
        x = side * (.172 - .046 * v + .015 * sin(pi * v))
        y = -.009 + .421 * v + .013 * side * side * v ** 5
        z = .185 + .006 * sin(pi * v) - .057 * side * side
        z += (.0035 * sin(u * 33 + v * 3) + .0025 * cos(u * 16)) * (1 - .66 * v)
        
        if v < .16:
            z += .032 * (1 - v / .16) * (1 - .32 * side * side)
        return x, y, z

    sheet("Bavetă de cernut", 34, 30, front, canvas, canvas_color, .008)
    for u in (0, 1):
        cord("Rezervă de cusătură", [front(u, i / 39) for i in range(40)], .006, edging)
    cord("Tiv la piept", [front(i / 45, 1) for i in range(46)], .006, edging)
    stitch_row("Tighel la piept", lambda t: (lambda x, y, z: (x, y, z + .005))(
        *front(.03 + .94 * t, .973)), 29, .66, .0011, thread)

    for side in (-1, 1):
        def strap(u, v):
            # Îngustă pe piept și lată unde trece peste umăr.
            angle = pi * v
            x = side * (.108 + .018 * sin(angle)) + .019 * (u - .5)
            y = .414 + .173 * sin(angle) + .010 * v
            z = .156 * cos(angle) - .009 * sin(angle)
            return x, y, z
        sheet("Bretea de pânză", 6, 26, strap, ties, thickness=.005)
        for u in (0, 1):
            cord("Margine de bretea", [strap(u, i / 30) for i in range(31)], .002, edging)
        cord("Șnur lateral la talie",
             [(side * (.170 + .045 * sin(pi * t)), .028 - .012 * t,
               .147 * cos(pi * t)) for t in [i / 29 for i in range(30)]],
             .0055, ties)


def apron():
    canvas = material("Șorț de lucru", "416763", cloth=True)
    edging = material("Dosul tivului", "344d47")
    thread = material("Tighel deschis", "acaf93")
    pocket_mat = material("Buzunar întărit", "304e4c", cloth=True)
    cloth = material("Fâșie tivită din in", "d5c9a6")
    wire = material("Sârmă înnegrită", "53504b", .57, .41)
    end = material("Zgârietură pe sârmă", "938980", .54, .50)

    def front(u, v):
        a = (2 * u - 1) * (1.048 + .028 * sin(pi * v))
        # Pliurile strânse la brâu se deschid către poale.
        width = .351 - .138 * v
        depth = .274 - .085 * v
        fold = (.009 * sin(16 * a + .51 * v) + .005 * cos(28 * a - 1.2 * v))
        y = -.693 + .747 * v + (.014 * cos(a * 2.9) + .006 * sin(a * 21)) * (1 - v) ** 5
        x = sin(a) * (width + fold)
        z = cos(a) * (depth + fold) + .046 + .014 * exp(-((a + .709) / .34) ** 4) * smooth(.35, .57, v)
        return x, y, z

    sheet("Șorț cu falduri și poale spălate", 52, 48, front, canvas, canvas_color, .005)
    for u in (0, 1):
        cord("Lizieră prinsă în dos", [front(u, j / 50) for j in range(51)], .0032, edging)
    for v in (.015, .048):
        cord("Tiv dublu spălat", [front(j / 65, v) for j in range(66)], .0031, edging)
    stitch_row("Punct lung la poale", lambda t: (lambda x, y, z: (x, y, z + .003))(
        *front(.025 + .95 * t, .037)), 55, .50, .0009, thread)

    def pocket(u, v):
        pu = .676 + .236 * u
        pv = .627 + .231 * v - .034 * u + .012 * sin(pi * u)
        x, y, z = front(pu, pv)
        return x, y, z + .004 + .021 * sin(pi * u) * (.27 + .73 * v)
    sheet("Buzunar de reparații", 22, 18, pocket, pocket_mat,
          lambda p: shade("304e4c", 1 + .11 * sin(p[0] * 167 - p[1] * 213)), .005)
    for u in (0, 1):
        cord("Cusătură pe lateral", [pocket(u, j / 18) for j in range(19)], .0021, thread)
    cord("Gură de buzunar dublată", [pocket(j / 28, 1) for j in range(29)], .0048, edging)

    def strip(u, v):
        x, y, z = pocket(.19 + .37 * u, 1)
        return x - .018 * v, y - .034 + .093 * v - .010 * sin(pi * u) * v, z - .006 + .009 * v
    sheet("Fâșia de pânză pentru mâner", 12, 14, strip, cloth, thickness=.005)
    cord("Tivul fâșiei", [strip(0, j / 17) for j in range(18)], .00165, thread)

    x, y, z = pocket(.71, 1)
    def ring(t):
        return (x + .027 * cos(t) + .003 * (t / tau), y + .022 + .028 * sin(t),
                z + .005 * cos(2 * t) + .002 * t / tau)
    cord("Sârmă pliată pentru sită", [ring(j * tau / 40) for j in range(87)], .0022, wire)
    tip = ring(86 * tau / 40)
    cord("Capăt îndoit al sârmei", [tip, (tip[0] + .003, tip[1] - .009, tip[2] + .002),
         (tip[0] - .004, tip[1] - .013, tip[2] + .002)], .0021, end)

    # Urme scurte, mate, acolo unde marginea sitei scutură făină spre șorț.
    rng = Random(87)
    powder = [material("Făină pe pânză", color) for color in ("a5a28b", "beb9a1", "888d7b")]
    for _ in range(86):
        u = rng.gauss(.39, .093)
        v = rng.gauss(.62, .095)
        if not (.08 < u < .65 and .33 < v < .86):
            continue
        x, y, z = front(u, v)
        size = rng.uniform(.0007, .0026)
        mesh("Praf prins în urzeală", [(x - size, y, z + .004), (x, y - .4 * size, z + .004),
             (x + size, y + .29 * size, z + .004), (x + .2 * size, y + size, z + .004)],
             [(0, 1, 2, 3)], rng.choice(powder))


def export(name, build):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    build()
    bpy.ops.object.select_all(action="SELECT")
    # Unește geometria și păstrează culorile de vârf după îngroșarea stofei.
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.export_scene.gltf(filepath=str(DESTINATION / f"{name}.glb"),
                              export_format="GLB", use_selection=True,
                              export_vertex_color="MATERIAL", export_yup=True)


if __name__ == "__main__":
    for key, build in (("marama", kerchief), ("baveta", bib), ("sort", apron)):
        export(key, build)
