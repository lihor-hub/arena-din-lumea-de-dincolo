"""Modele originale pe articulațiile Folk. Rulare cu Python care are modulul bpy."""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parent


def begin():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, hex_rgb, roughness=.87):
    channels = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    color = [((c + .055) / 1.055) ** 2.4 if c > .04045 else c / 12.92 for c in channels]
    paint = bpy.data.materials.new(name)
    paint.use_nodes = True
    paint.diffuse_color = (*color, 1)
    shader = paint.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return paint


def mesh(name, points, faces, paints, bands=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    for paint in paints:
        data.materials.append(paint)
    for i, face in enumerate(data.polygons):
        face.use_smooth = True
        if bands:
            face.material_index = bands[i]
    editable = bmesh.new()
    editable.from_mesh(data)
    bmesh.ops.recalc_face_normals(editable, faces=list(editable.faces))
    editable.to_mesh(data)
    editable.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def tube(name, rings, paints, n=14, twist=0, pigment=None):
    """Un loft în jurul unei axe curbate. Rândul este (centru, raze u și v)."""
    centers = [Vector(row[0]) for row in rings]
    overall = (centers[-1] - centers[0]).normalized()
    guide = Vector((0, 0, 1)) if abs(overall.z) < .75 else Vector((1, 0, 0))
    points = []
    for j, (center, (_, ru, rv)) in enumerate(zip(centers, rings)):
        axis = (centers[min(j + 1, len(centers) - 1)] - centers[max(0, j - 1)]).normalized()
        u = axis.cross(guide).normalized()
        v = axis.cross(u)
        for i in range(n):
            angle = tau * i / n + twist * j
            points.append(center + u * (ru * cos(angle)) + v * (rv * sin(angle)))
    faces = [tuple(reversed(range(n)))]
    bands = [0]
    for j in range(len(rings) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
            bands.append(pigment(j, i) if pigment else 0)
    faces.append(tuple(range(len(points) - n, len(points))))
    bands.append(bands[-1])
    return mesh(name, points, faces, paints, bands)


def cord(name, points, radius, paint):
    tube(name, [(point, radius, radius) for point in points], [paint], 7)


def panel(name, rows, paints, pattern=None):
    """O bucată de stofă, cu dos și cant la fiecare margine."""
    width = len(rows[0])
    points = [Vector(point) for row in rows for point in row]
    count = len(points)
    for point in points[:]:
        pull = Vector((point.x, 0, point.z)).normalized() * .004
        points.append(point - pull)
    faces, bands = [], []
    for j in range(len(rows) - 1):
        for i in range(width - 1):
            a = j * width + i
            face = (a, a + 1, a + width + 1, a + width)
            faces.extend((face, tuple(k + count for k in reversed(face))))
            bands.extend((pattern(j, i) if pattern else 0, 0))
    border = list(range(width))
    border.extend(range(width * 2 - 1, count, width))
    border.extend(range(count - 2, count - width - 1, -1))
    border.extend(range(count - width * 2, 0, -width))
    for a, b in zip(border, border[1:] + border[:1]):
        faces.append((a, a + count, b + count, b))
        bands.append(0)
    mesh(name, points, faces, paints, bands)


def save(name):
    objects = list(bpy.context.scene.objects)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    objects[0].name = name.capitalize()
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / (name + ".glb")),
        export_format="GLB",
        export_apply=True,
        export_animations=False,
        export_yup=True,
    )


def head():
    begin()
    root = material("Corn la rădăcină", "715039")
    ridge = material("Muchie de corn", "967251")
    bone = material("Vârf tocit", "b8936b")
    hair = material("Păr la tâmplă", "514232")
    hair_light = material("Șuviță pe muchie", "5a4938")
    binding = material("Ață de legat părul", "9f8768")

    profile = [
        (.103, .218, -.051, .022, .025),
        (.128, .236, -.076, .028, .026),
        (.146, .260, -.095, .025, .022),
        (.157, .276, -.114, .021, .019),
        (.162, .283, -.134, .017, .015),
        (.164, .290, -.148, .014, .011),
        (.161, .294, -.166, .009, .008),
        (.156, .299, -.180, .005, .005),
        (.148, .302, -.190, .001, .001),
    ]
    for side in (-1, 1):
        rings = [
            ((x * side, y - (.008 if side == 1 else 0), z), ru, rv)
            for x, y, z, ru, rv in profile
        ]
        tube("Corn pieptănat", rings, [root, ridge, bone], 18,
             pigment=lambda j, i: 2 if j >= 7 else int(j > 2 and i in (2, 3, 11, 12)))
        # Șuvițele pleacă din masa părului și se reîntorc în ea la ceafă.
        for i in range(3):
            x = .112 - i * .002
            y = .174 + i * .011
            tube("Șuviță strânsă", [
                ((side * (x -.025), y + .011, .084 - i * .016), .001, .001),
                ((side * (x + .009), y -.003, .026 - i * .012), .008, .006),
                ((side * (x + .010), y -.025, -.039 - i * .007), .009, .006),
                ((side * (x -.005), y -.042, -.096), .008, .005),
                ((side * (x -.026), y -.054, -.131), .003, .003),
            ], [hair, hair_light], 10, pigment=lambda j, strand: int(strand == 4))

    tail = [
        ((-.045, .171, -.126), .025, .018),
        ((-.041, .154, -.148), .025, .015),
        ((-.026, .126, -.159), .026, .016),
        ((-.018, .101, -.162), .021, .014),
        ((-.019, .081, -.155), .020, .013),
        ((-.024, .061, -.147), .013, .011),
        ((-.028, .049, -.136), .004, .005),
    ]
    tube("Smoc legat la ceafă", tail, [hair, hair_light], 16, .21,
         pigment=lambda j, i: int(i in (1, 6, 11)))
    tube("Legătura de la ceafă", [
        ((-.018, .101, -.162), .022, .016), ((-.019, .089, -.159), .022, .015)
    ], [binding], 16)
    save("tample")


def coat():
    begin()
    wool = material("Postav cenușiu de strajă", "405754")
    folds = material("Muchii lustruite de purtare", "4b625e")
    edging = material("Găitan de lână", "303e39")
    thread = material("Ață de cânepă", "c0aa80")
    leather = material("Piele de teacă", "48342a")
    wear = material("Piele lustruită", "635043")
    hilt = material("Piele închisă", "3a302a")
    iron = material("Fier mat", "665f58", .62)
    linen = material("Pânză refolosită", "b2a17b")
    crease = material("Cută în pânză", "917c5e")

    # Pieptar petrecut peste bluza și poalele existente. Deschizătura crește spre
    # gât și se abate de la centru, ca să lase loc bărbii și cotului.
    sections = [
        (.149, .183, .157, -.014, .47, .24),
        (.173, .186, .156, -.009, .48, .27),
        (.255, .200, .171, -.001, .52, .35),
        (.336, .218, .175, .007, .60, .46),
        (.417, .225, .167, .001, .72, .62),
        (.475, .218, .156, -.004, .80, .74),
        (.522, .198, .141, -.013, .83, .79),
        (.567, .167, .119, -.011, .88, .87),
        (.593, .115, .097, -.007, .94, .94),
    ]
    n = 48
    rows = []
    for j, (y, rx, rz, z, start, end) in enumerate(sections):
        row = []
        for i in range(n + 1):
            a = start + (tau - end - start) * i / n
            fold = .0032 * sin(7 * a + j * .39) + .002 * cos(13 * a - j * .2)
            hem = (1 - min(j, 2) / 2) * (.018 * sin(a) - .010 * max(0, cos(a)))
            row.append(((rx + fold) * sin(a), y + hem, (rz + fold) * cos(a) + z))
        rows.append(row)
    panel("Foi de postav, cu clin la spate", rows, [wool, folds],
          lambda j, i: int(i in (2, 15, 32, 45)))
    cord("Tiv întors", rows[0], .006, edging)
    for edge in (0, n):
        border = [row[edge] for row in rows]
        cord("Marginea petrecută", border, .006, edging)
        for k in range(len(border) - 1):
            a, b = Vector(border[k]), Vector(border[k + 1])
            for t in (.20, .58, .87):
                p = a.lerp(b, t) + Vector((0, 0, .006))
                cord("Punct de tiv", [p, p + Vector((.006, .004, -.001))], .00135, thread)
    for row in (rows[2], rows[3]):
        right, left = Vector(row[0]), Vector(row[-1])
        points = [left, left.lerp(right, .35) + Vector((0, -.012, .027)),
                  left.lerp(right, .7) + Vector((0, -.016, .027)), right]
        cord("Cheotoare", points, .0047, edging)
        p = Vector(right) + Vector((0, 0, .006))
        tube("Nasture de corn", [(p + Vector((0, dy, 0)), r, r)
             for dy, r in [(-.011, .004), (-.007,.008), (.009,.008), (.012,.004)]], [iron])

    # Teaca rămâne un obiect de port, prins de brâu. Lama nu se modelează.
    mouth = Vector((-.115, .055, .144))
    tip = Vector((-.261, -.454, .135))

    def location(t):
        return mouth.lerp(tip, t) + Vector((-.017 * sin(pi * t), 0, .013 * sin(pi * t)))

    tube("Teacă ușor curbată", [(location(t), w, d) for t, w, d in [
        (0,.032,.016), (.06,.033,.016), (.36,.030,.015), (.64,.026,.014),
        (.84,.023,.013), (.95,.017,.011), (1.0,.008,.007),
    ]], [leather, wear], 18, pigment=lambda j, i: int(i in (3, 4, 12, 13)))
    tube("Buza tecii", [(location(t), .035, .019) for t in (-.014, .023)], [wear], 18)
    grip = [(location(t), r, d) for t, r, d in [
        (-.255,.008,.008),(-.242,.019,.016),(-.22,.016,.014),
        (-.066,.014,.013),(-.046,.018,.014),(-.036,.016,.013),
    ]]
    tube("Mâner în teacă", grip, [hilt])
    p = location(-.039)
    tube("Gardă simplă", [(p + Vector((dx, dy, 0)), r, r * .93) for dx, dy, r in [
        (-.056,.004,.004),(-.043,0,.009),(0,0,.011),(.043,.008,.008),(.054,.013,.004)
    ]], [iron])
    for t in (-.20, -.17, -.14, -.11, -.08):
        tube("Răsucitură pe mâner", [(location(t), .015, .014),
             (location(t+.005), .0155, .0145)], [wear])
    for a, b, c in [
        ((-.158,.071,.104),(-.153,.041,.157),(-.153,.004,.166)),
        ((-.090,.078,.147),(-.090,.035,.175),(-.127,-.078,.174)),
    ]:
        tube("Curelușă prinsă în brâu", [(p, .011, .005) for p in (a,b,c)], [leather, wear])
    for t in (.07, .24):
        tube("Inel de piele răsucită", [(location(t), .035, .020),
             (location(t + .026), .033, .018)], [wear], 18)

    # Pânza acoperă capătul care atinge genunchiul. Foaia se petrece elicoidal
    # într-un singur strat și e legată separat cu cânepă.
    rows = []
    for i in range(87):
        ph = i * tau / 18
        t = .70 + .29 * i / 86
        row = []
        for j in range(5):
            d = t + (j - 2) * .013
            wx = .029 - max(0, d - .85) * .066
            wz = .019 - max(0, d - .85) * .023
            row.append(location(d) + Vector((wx * cos(ph), .003 * cos(ph), wz * sin(ph))))
        rows.append(row)
    panel("Fâșie înfășurată pe vârf", rows, [linen, crease],
          lambda j, i: int(i == 0 or (i == 3 and j % 19 == 3)))
    for t in (.895, .922):
        tube("Sfoara de pe pânză", [(location(t), .028, .021),
             (location(t + .007), .028, .020)], [thread], 18)
    p = location(.907) + Vector((-.021,0,.016))
    cord("Nod desfăcut dintr-o tragere",
         [p, p+Vector((-.014,-.008,.005)), p+Vector((-.023,-.010,.007)),
          p+Vector((-.020,.001,.010)), p+Vector((-.007,.003,.008)),
          p+Vector((-.024,-.020,.006))], .003, thread)
    save("haina")


def cuff():
    begin()
    wool = material("Postav întors la manșetă", "405754")
    edge = material("Tiv bătut", "596760")
    thread = material("Ață de cânepă", "b8a580")
    rows = []
    for j in range(4):
        y = -.223 - j * .017
        r = (.063, .061, .057, .055)[j]
        rows.append([(r * cos(a), y + .003 * cos(a), r * sin(a) + .004)
                     for a in [-.15 + i*4.55/24 for i in range(25)]])
    panel("Întăritură de manșetă", rows, [wool, edge], lambda j, i: int(j == 2))
    cord("Marginea îndoită", rows[-1], .004, edge)
    for i in range(2, 24, 2):
        p = Vector(rows[1][i])
        p += Vector((p.x, 0, p.z)).normalized() * .002
        cord("Punct de întărire", [p, p+Vector((.003,-.008,-.001))], .0016, thread)
    save("manseta")


if __name__ == "__main__":
    head()
    coat()
    cuff()
