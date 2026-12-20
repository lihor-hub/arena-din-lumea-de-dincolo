"""Construiește straturile lui Achim în Blender. Unități: metri, axe Godot."""
from math import asin, cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def xyz(p):
    x, y, z = p
    return x, -z, y


def liniar(value):
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


def culoare(rgb):
    return tuple(liniar(int(rgb[i:i + 2], 16) / 255) for i in (0, 2, 4))


def material(nume, rgb, roughness=.87):
    mat = bpy.data.materials.new(nume)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*culoare(rgb), 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def grilă(nume, rows, mat, reverse=False, solid=0):
    width = len(rows[0])
    faces = []
    for r in range(len(rows) - 1):
        for i in range(width - 1):
            a = r * width + i
            quad = (a, a + 1, a + width + 1, a + width)
            faces.append(quad[::-1] if reverse else quad)
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([xyz(p) for row in rows for p in row], [], faces)
    mesh.update()
    mesh.materials.append(mat)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    if solid:
        grosime = obj.modifiers.new("Margine întoarsă", "SOLIDIFY")
        grosime.thickness = solid
        grosime.offset = -1
    return obj


def fir(nume, puncte, rază, mat, laturi=7):
    points = [Vector(p) for p in puncte]
    rings = []
    for i, p in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        axis = Vector((0, 0, 1))
        if abs(axis.dot(tangent)) > .92:
            axis = Vector((1, 0, 0))
        side = axis.cross(tangent).normalized()
        depth = tangent.cross(side).normalized()
        r = rază[i] if isinstance(rază, list) else rază
        rings.append([p + r * (side * cos(tau * j / laturi) + depth * sin(tau * j / laturi))
                      for j in range(laturi + 1)])
    grilă(nume, rings, mat)


def clopot(x, width):
    return exp(-(x / width) ** 2)


def amestec(a, b, t):
    return a + (b - a) * t


# Repere măsurate pe capul villager. Coordonate locale, înainte de scala profilului.
CALOTĂ = [
    (.035, .106, .098, -.104), (.070, .111, .102, -.118),
    (.105, .116, .110, -.124), (.138, .115, .106, -.128),
    (.169, .114, .114, -.127), (.200, .114, .118, -.123),
    (.225, .105, .108, -.114), (.251, .080, .083, -.091),
    (.275, .038, .040, -.057), (.286, .011, .012, -.032),
]


def profil(y):
    for i, (high, *upper) in enumerate(CALOTĂ[1:]):
        if y <= high:
            low, *lower = CALOTĂ[i]
            w = (y - low) / (high - low)
            before = CALOTĂ[max(0, i - 1)]
            after = CALOTĂ[min(len(CALOTĂ) - 1, i + 2)]
            span = high - low
            return [
                amestec(u, v, w * w * (3 - 2 * w)) + w * (1 - w) * span * (
                    (1 - w) * (v - a) / (high - before[0])
                    - w * (b - u) / (after[0] - low)
                )
                for u, v, a, b in zip(lower, upper, before[1:], after[1:])
            ]
    return CALOTĂ[-1][1:]


def suprafață(y, angle):
    half, front, back = profil(y)
    c = cos(angle)
    return half * sin(angle), (front + back) / 2 + (front - back) / 2 * (
        abs(c) ** .76 * (1 if c >= 0 else -1))


def păr():
    brun = material("Păr brun", "3c2c24", .89)
    sur = material("Fire sure la tâmplă", "6a5a4d", .91)
    rows = []
    for i in range(37):
        t = i / 36
        row = []
        for j in range(113):
            a = -pi + tau * j / 112
            front = max(0, cos(a))
            # Cărare deasupra tâmplei și șuviță trasă pieziș peste frunte.
            margine = .038 + .153 * front ** .57 + .018 * clopot(a + .57, .25)
            margine -= .020 * clopot(a - .42, .30) + .008 * clopot(a - 1.36, .31)
            margine += .004 * sin(a * 12) * clopot(a - .35, 1.05)
            y = amestec(margine, .286, t)
            direcție = a - .30 * sin(pi * t) * (1 + .21 * cos(a - .35))
            x, z = suprafață(y, direcție)
            # Volumul îngust al cefei se ridică spre suvița pieptănată.
            spin = a * 31 + 6 * t + 2 * sin(3 * a + 4 * t)
            pieptene = (.5 + .5 * cos(spin)) ** 3
            ridge = .006 * sin(a * 7 - t * 9) * sin(pi * t)
            bulk = (.024 + .012 * clopot(a - .82, .98) + .0036 * pieptene + ridge) * (1 - .78 * t ** 5)
            val = .038 * clopot(a - .30, .55) * sin(pi * t) ** 2
            y += (.016 + val) * sin(pi * t / 2)
            row.append((x + sin(direcție) * bulk, y, z + cos(direcție) * bulk))
        rows.append(row)
    # Margine întoarsă sub tunsoarea existentă și un punct de închidere la creștet.
    margin = [(x * .79, y + .002, z * .86) for x, y, z in rows[0]]
    crown = [(.00001 * sin(tau * j / 112), .304, -.012 + .00001 * cos(tau * j / 112))
             for j in range(113)]
    grilă("Păr pieptănat peste tâmplă", [margin, *rows, crown], brun)
    for șuviță in (35, 36, 39, 77, 79, 81):
        points, widths = [], []
        for r in range(13):
            x, y, z = rows[r + 2 + șuviță % 3][șuviță]
            points.append((x * 1.005, y, z * 1.005))
            widths.append(.00016 + .00055 * sin(pi * r / 12))
        fir("Fir sur la tâmplă", points, widths, sur, laturi=5)


def adâncime_nas(x, y):
    u = abs(x)
    nu = 1.065
    l = 1.02
    _, front, back = profil(y)
    width = profil(y)[0]
    c = cos(asin(min(.999, u / width)))
    z = (front + back) / 2 + (front - back) / 2 * c ** .68
    z += .020 * .99 * clopot(u - .072, .035) * clopot(y - .099 * l, .027)
    z += .014 * clopot(u - .050, .053) * clopot(y - .160 * l, .018)
    z -= .012 * clopot(u - .044, .027) * clopot(y - .133, .027)
    z -= .012 * .42 * clopot(u - .054, .036) * clopot(y - .108 * l, .015)
    axă = .003 * .16 * clopot(y - .089 * l, .065)
    punte = .025 * clopot(y - .132 * l, .037) + .035 * clopot(y - .089, .0185)
    z += nu * punte * clopot(x - axă, .018 + .007 * clopot(y - .087 * l, .022))
    z += .019 * nu * clopot(u - .019 * nu, .010) * clopot(y - .076 * l, .012)
    z -= .009 * clopot(u - .018 * nu, .007) * clopot(y - .066 * l, .005)
    z += .010 * clopot(x, .050) * clopot(y - .054 * l, .028)
    z -= .0026 * clopot(x, .007) * clopot(y - .061 * l, .015)
    return z


def nas():
    piele = material("Puntea nasului", "cb906c", .82)
    rows = []
    for r in range(29):
        y = amestec(.084, .151, r / 28)
        row = []
        for i in range(25):
            u = (i - 12) / 12
            x = .015 * u
            # Cocoașă mică de profil, cu rădăcina și aripile sub suprafața de bază.
            lift = .0095 * clopot(y - .120, .025) * (1 - u * u) ** 2
            z = adâncime_nas(x, y) + lift * sin(pi * r / 28) ** 2 - .0032
            row.append((x + .0013 * sin(pi * r / 28) * (1 - u * u), y, z))
        rows.append(row)
    grilă("Punte înaltă a nasului", rows, piele)


def mustață():
    păr_facial = material("Mustață brună tunsă cu foarfeca", "3e2b23", .88)
    for side in (-1, 1):
        rows = []
        for k in range(16):
            u = k / 15
            x = side * (.001 + .046 * u)
            row = []
            for j in range(9):
                v = (j - 4) / 4
                y = .051 + .0077 * sin(pi * u) - .013 * u ** 2
                y += (.005 + .0055 * sin(pi * u)) * v
                z = adâncime_nas(x, max(.037, y)) + .002 + .0026 * (1 - v * v)
                z += .0035 * clopot(u - .39, .50) - .004 * u ** 4
                row.append((x, y + side * .0015 * u, z))
            rows.append(row)
        grilă("Aripa mustății", rows, păr_facial, reverse=side > 0)


def chip():
    păr()
    nas()
    mustață()


# Foi de suman subțire: despicătura e în față, răscroielile brațelor sunt
# ridicate din panou. Veșmântul se oprește la șold ca să lase pasul liber.
VESTĂ = [
    (.021, .200, .169, -.002), (.046, .203, .171, -.002),
    (.095, .201, .172, -.001), (.158, .188, .172, -.001),
    (.23, .192, .173, .003), (.32, .206, .174, .010),
    (.40, .211, .173, .009), (.48, .214, .160, .002),
    (.52, .203, .147, -.006), (.56, .180, .121, -.010),
    (.593, .133, .090, -.011), (.611, .091, .070, -.009),
]


def suman(row, s, lift=0):
    y, width, depth, offset = row
    a = amestec(-.099 - .44 * max(0, (y - .43) / .181), tau -
                (.012 + .33 * max(0, (y - .43) / .181)), s)
    armhole = clopot(abs(sin(a)) - 1, .32)
    y -= armhole * .016 * clopot(y - .47, .12)
    folds = 1 + .018 * sin(5 * a + 17 * y) + .009 * cos(a * 13 - y * 30)
    return (sin(a) * (width * folds + lift), y, (depth * folds + lift) * cos(a) + offset)


def vestă():
    lână = material("Lână brună, foi tăiate și înnădite", "5c5343")
    umed = material("Lână umezită la tiv", "554a3a")
    bord = material("Tiv legat cu postav mai des", "544836")
    dos = material("Dublură de piele ceruită", "72513e", .72)
    gaică = material("Gaică din piele lustruită de fier", "423328", .66)
    ață = material("Ață de in, unsă", "b19a79")
    rows = [[suman(row, i / 56) for i in range(57)] for row in VESTĂ]
    haină = grilă("Foi de lână petrecute la piept", rows, lână, solid=.0025)
    haină.data.materials.append(umed)
    for polygon in haină.data.polygons:
        if polygon.index < 56:
            polygon.material_index = 1
    # Marginea stângă și fața petrecută ies din aceeași foaie.
    for s in (0, .967):
        fir("Cant încheiat de mână", [suman(row, s, .004) for row in VESTĂ], .004, bord)
    for r in (0, len(VESTĂ) - 1):
        fir("Tiv îndoit", [suman(VESTĂ[r], i / 56, .003) for i in range(57)], .0032, bord)
    for s in (.258, .756):
        fir("Îmbinarea panoului lateral", [suman(row, s, .003) for row in VESTĂ[:-2]], .0025, bord)

    for side in (-1, 1):
        skew = side * .024
        for i in range(5):
            x = side * (.125 + .009 * i)
            y = .323 + skew - .007 * i
            z = .155 - .009 * i
            fir("Surfilare la clin", [(x - .002, y, z), (x, y + .002, z + .001),
                                    (x + .002, y, z - .002)], .0009, bord)

    # Fâșia e prinsă prin piele și lână. Gaica stă deschisă când cârligul e în mână.
    corners = [
        [(.073, .045, .171), (.104, .039, .165), (.135, .046, .148)],
        [(.075, .088, .174), (.108, .085, .162), (.141, .092, .143)],
        [(.080, .144, .162), (.113, .152, .149), (.149, .140, .128)],
    ]
    # Toate cusăturile gaicii sunt în fața brâului îmbrăcat.
    strap_lift = .010
    corners = [[(x, y, z + strap_lift) for x, y, z in row] for row in corners]
    grilă("Întăritură sub cârlig", corners, dos, solid=.005)
    outline = [*corners[0], corners[1][-1], *reversed(corners[2]), corners[1][0], corners[0][0]]
    fir("Muchie tocită pe întăritură", outline, .0029, gaică)
    for i in range(6):
        w = i / 5
        for sign in (-1, 1):
            x = (.081 if sign < 0 else .132) + .011 * w
            z = (.175 if sign < 0 else .152) - .010 * w + strap_lift
            y = .056 + .015 * i
            fir("Punct de cusătură", [(x - .003, y - .001, z), (x, y, z + .0016),
                                     (x + .003, y + .001, z - .002)], .00135, ață)
    grid = []
    for i in range(13):
        t = i / 12
        z = amestec(.167, .152, t) + strap_lift + .023 * sin(pi * t)
        grid.append([(.087 + t * .042, .089 + .007 * t + j * .007, z) for j in (-1, 0, 1)])
    grilă("Gaica întoarsă, deschisă", grid, gaică, reverse=True, solid=.004)
    for j in (0, -1):
        fir("Buzele gaicii", [row[j] for row in grid], .0019, dos)
    fir("Fir tras deasupra gaicii", [(.104, .110, .184), (.108, .111, .187),
                                   (.114, .109, .185)], .0016, ață)


def exportă(nume, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume), export_yup=True, export_materials="EXPORT",
        export_apply=True, export_texcoords=False, export_normals=True,
        export_animations=False, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    exportă("chip.glb", chip)
    exportă("vesta.glb", vestă)
