"""Croiește straturile originale. Python cu bpy 4.5; ieșire lângă sursă."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def linear(value):
    value /= 255
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


def color(code):
    return tuple(linear(int(code[i:i + 2], 16)) for i in (0, 2, 4))


def material(name, code, roughness=.92):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color(code), 1)
    bsdf.inputs['Roughness'].default_value = roughness
    return mat


def mesh(name, verts, faces, mat, tones=None):
    shape = bpy.data.meshes.new(name)
    shape.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    shape.update()
    obj = bpy.data.objects.new(name, shape)
    bpy.context.collection.objects.link(obj)
    shape.materials.append(mat)
    for face in shape.polygons:
        face.use_smooth = True
    if tones:
        attr = shape.color_attributes.new(name='Ton', type='FLOAT_COLOR', domain='POINT')
        for entry, rgb in zip(attr.data, tones):
            entry.color = (*rgb, 1)
    return obj


def threads(name, paths, radius, mat):
    verts, faces = [], []
    sides = 7
    for path in paths:
        start = len(verts)
        for i, val in enumerate(path):
            tangent = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(0, i - 1)])).normalized()
            normal = tangent.cross(Vector((0, 0, 1)))
            if normal.length_squared < .01:
                normal = tangent.cross(Vector((0, 1, 0)))
            normal.normalize()
            bi = tangent.cross(normal)
            verts.extend(Vector(val) + radius * (cos(k * tau / sides) * normal + sin(k * tau / sides) * bi)
                         for k in range(sides))
            if i:
                a = start + (i - 1) * sides
                b = a + sides
                faces.extend((a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides))
        faces.append(tuple(start + k for k in range(sides - 1, -1, -1)))
        faces.append(tuple(start + (len(path) - 1) * sides + k for k in range(sides)))
    return mesh(name, verts, faces, mat)


def export(name):
    bpy.ops.export_scene.gltf(filepath=str(HERE / name), export_format='GLB', export_yup=True,
                              export_vertex_color='ACTIVE', export_texcoords=False, export_animations=False)


def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.context.scene.unit_settings.system = 'METRIC'


def smooth(x):
    x = max(0, min(1, x))
    return x * x * (3 - 2 * x)


def lerp(a, b, t):
    return a * (1 - t) + b * t


# Raze în mm: dinspre frunte, tâmplă, ureche, parietal spre ceafă.
CROWN = [
    (.032, (99, 103, 106, 99, 104, 108, 110)),
    (.075, (106, 118, 122, 114, 120, 124, 125)),
    (.125, (118, 124, 128, 120, 128, 133, 134)),
    (.15, (125, 128, 130, 123, 130, 136, 135)),
    (.215, (142, 142, 135, 122, 128, 132, 133)),
    (.245, (134, 133, 124, 112, 115, 121, 119)),
    (.275, (110, 108, 94, 79, 81, 83, 87)),
    (.293, (69, 61, 58, 52, 53, 56, 59)),
    (.305, (51, 45, 44, 43, 42, 43, 46)),
    (.313, (34, 32, 31, 31, 30, 30, 32)),
    (.317, (18, 18, 18, 17, 17, 17, 18)),
    (.319, (2, 2, 2, 2, 2, 2, 2)),
]


def profile(y, a):
    turn = abs(a) * 6 / pi
    i = min(5, int(turn))
    for (lo, r), (hi, s) in zip(CROWN, CROWN[1:]):
        if y <= hi:
            return .001 * lerp(lerp(r[i], r[i + 1], turn - i), lerp(s[i], s[i + 1], turn - i), (y - lo) / (hi - lo))
    return .002


def hair():
    mat = material('Păr castaniu pieptănat', 'ffffff', .88)
    root, light, silver, under = map(color, ('885637', 'ad7951', 'a69882', '89583b'))
    verts, tones, faces = [], [], []
    around, rows = 132, 34
    for j in range(rows):
        v = j / (rows - 1)
        for i in range(around):
            a = (2 * i / around - 1) * pi
            part = -.42 + .37 * sin(v * pi * .70)
            delta = (a - part + pi) % tau - pi
            flow = a + .46 * v + .22 * sin(a + 2.4 * v)
            by_temple = exp(-((abs(a) - 1.30) / .40) ** 2)
            front = max(0, cos(a))
            hem = .038 + .167 * front ** .57 + .029 * exp(-((abs(a) - 1.53) / .24) ** 2)
            hem += .014 * exp(-((a + .48) / .25) ** 2) - .010 * exp(-((a - .45) / .33) ** 2)
            hem += .0024 * sin(11 * a) + .0013 * sin(23 * a + .5)
            y = lerp(hem, .319, v)
            ridges = cos(13 * flow) + .27 * cos(35 * flow + .5)
            edge = smooth(v / .18)
            spread = edge * smooth((1 - v) / .27)
            r = profile(y, a) - .003 * (1 - edge)
            r += spread * (.006 + .0028 * ridges + .005 * exp(-((a - .34) / .91) ** 2))
            r -= .003 * by_temple * exp(-((y - .111) / .044) ** 2)
            r -= .0050 * spread * exp(-(delta / .057) ** 2)
            shift = -.019 * smooth((y - .238) / .082)
            verts.append((sin(a) * r + shift, y, -.009 + cos(a) * r))
            strand = .35 + .16 * ridges + .17 * cos(6 * flow) + .17 * cos(11 * flow - 2.1 * v)
            strand = max(0, min(1, strand)) * (1 - .66 * exp(-(delta / .062) ** 2))
            grey = .30 * by_temple * (1 - smooth(v / .62)) * max(0, cos(48 * flow - 1.3)) ** 4
            tone = [lerp(lerp(x, z, strand), g, grey) for x, z, g in zip(root, light, silver)]
            tones.append(tuple(lerp(b, a, .29 + .71 * edge) for a, b in zip(tone, under)))
    for j in range(rows - 1):
        for i in range(around):
            a = j * around
            k = (i + 1) % around
            faces.append((a + i, a + k, a + around + k, a + around + i))
    faces.append(tuple((rows - 1) * around + k for k in range(around)))
    mesh('Pieptănătură cu cărare oblică', verts, faces, mat, tones)
    export('pieptanatura.glb')


def clothes():
    wool = material('Lână pieptănată', '49596c', .96)
    fold = material('Margine de postav întoarsă', '71818a', .95)
    dark = material('Fir răsucit de in vopsit', '384956')
    linen = material('Pânză ceruită deasă', '8c7050')
    back = material('Cant de piele flexibilă', '513c2d')
    flap = material('Clapă îndoită și răscroită', 'a2845d')
    sew = material('Ață de in spălată', 'c5ad7f')
    cord = material('Șnur de cânepă vechi', '614d38')
    mend = material('Fir deschis de cârpeală', 'd4b88e')
    paper = material('Foi strânse la mijloc', 'd5c7a6')
    horn = material('Nasture mic de corn', '47332b', .75)
    ink = material('Cerneală uscată', '41404b')

    # Fețele de prindere, frecate la masă, sunt cusute separat de corpul vestei.
    rows = [(.122, .089, .107, .026), (.191, .088, .112, .029), (.284, .093, .125, .032),
            (.393, .104, .128, .032), (.471, .113, .116, .028), (.528, .111, .099, .024),
            (.569, .095, .081, .023), (.586, .069, .067, .016)]
    stitches, edging = [], []
    for side in (-1, 1):
        verts = [(side * (x + sweep * w), y, z - sweep * w * .62 + .0045 * sin(pi * sweep))
                 for y, x, z, w in rows for sweep in (0, .35, 1)]
        faces = [(3 * i + j, 3 * i + j + 1, 3 * i + j + 4, 3 * i + j + 3)
                 for i in range(len(rows) - 1) for j in range(2)]
        mesh('Fețe de închidere ale vestei', verts, faces if side > 0 else [f[::-1] for f in faces], wool)
        edging.append([verts[i] for i in range(0, len(verts), 3)])
        for a, b in zip(rows, rows[1:]):
            for i in range(1, 9):
                y, x, z, _ = [lerp(p, q, i / 9) for p, q in zip(a, b)]
                stitches.append([(side * (x + .006), y - .0015, z + .0013),
                                 (side * (x + .008), y + .0014, z + .0014)])
    threads('Paspoal de postav și rezerve întoarse', edging, .0037, fold)
    threads('Tighele vizibile pe fețele vestei', stitches, .0007, dark)

    # Portfila stă lată, prinsă sub marginea vestei; brâul rămâne liber.
    def held(v):
        x, y, depth = v
        return (-.031 + x * .993 - y * .118, .416 + y * .993 + x * .118,
                .129 + depth - .48 * (x - .018) ** 2)

    outline = [(-.086, -.050), (-.078, -.059), (-.051, -.062), (.063, -.055), (.078, -.046),
               (.081, .027), (.075, .052), (.062, .057), (-.063, .056), (-.083, .049), (-.089, .028)]
    n = len(outline)
    verts = [held((x * scale, y * scale, depth)) for depth, scale in ((-.017, .89), (.003, 1), (.014, .94)) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(2 * n, 3 * n))]
    faces.extend((a + i, a + (i + 1) % n, a + (i + 1) % n + n, a + i + n) for a in (0, n) for i in range(n))
    wallet = mesh('Burduf pliat al portfilei', verts, faces, linen)
    wallet.data.materials.append(back)
    for p in list(wallet.data.polygons)[2:2 + n]:
        p.material_index = 1
    threads('Cant întors pe fundul portfilei', [[*verts[n:2 * n], verts[n]]], .0022, back)

    lip = [(-.074, .054, .009), (-.063, .049, .021), (-.030, .047, .026),
           (.019, .042, .027), (.057, .044, .025), (.072, .051, .009)]
    low = [(-.074, .015, .015), (-.056, .003, .021), (-.027, -.006, .025),
           (.011, -.013, .026), (.056, .003, .024), (.073, .013, .016)]
    mesh('Clapa cu fald moale', [held(v) for v in low + lip], [(i, i + 1, i + 7, i + 6) for i in range(5)], flap)
    threads('Margine pliată a clapei', [[held(v) for v in low]], .0025, back)
    stitches = []
    for start, end in zip(low, low[1:]):
        for i in range(1, 7):
            x, y, z = [lerp(a, b, i / 7) for a, b in zip(start, end)]
            stitches.append([held((x - .0015, y + .004, z + .0015)), held((x + .0018, y + .005, z + .0015))])
    threads('Tiv cusut cu pași scurți', stitches, .00067, sew)
    for i in range(3):
        dx = i * .007
        mesh('Colț de filă păstrat sub clapă', [held((x + dx, y, z + i * .0009)) for x, y, z in
             [(.021, -.003, .021), (.064, .010, .020), (.063, .027, .021), (.014, .015, .022)]], [(0, 1, 2, 3)], paper)
    threads('Șnur tocit trecut peste clapă', [[held(p) for p in [(-.067, .047, .022), (-.045, .031, .031),
            (-.021, .011, .033), (.003, -.012, .032), (.013, -.027, .027), (.002, -.036, .026),
            (-.007, -.027, .030), (.003, -.012, .032)]]], .0028, cord)
    threads('Înnăditură din fir deschis', [[held((-.041 + .005 * t + .0042 * cos(2 * tau * t),
                                              .029 - .005 * t + .004 * cos(2 * tau * t),
                                              .032 + .0044 * sin(2 * tau * t)))
                                             for t in (i / 26 for i in range(27))]], .0015, mend)
    threads('Ochiul lateral de prindere în vestă', [[held((-.082, -.016, -.010)), held((-.103, -.005, -.022)),
            held((-.107, .022, -.023)), held((-.092, .039, -.012)), held((-.083, .036, .001))]], .004, back)
    threads('Nasturele mic de corn', [[held((.001, -.026, .014)), held((.001, -.026, .025)),
            held((.001, -.026, .029))]], .0077, horn)
    mesh('Urmă seacă de cerneală lângă șnur', [held(p) for p in [(-.059, .037, .025), (-.050, .040, .026),
         (-.043, .048, .025), (-.050, .048, .025), (-.057, .045, .024)]], [(0, 1, 2, 3, 4)], ink)
    export('vesta-portfila.glb')


if __name__ == '__main__':
    reset()
    hair()
    reset()
    clothes()
