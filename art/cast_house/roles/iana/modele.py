"""Croiala Ianei. Rulează cu Python și modulul bpy din Blender 4.5.

Toate măsurile sunt în metri, în coordonatele articulației Godot.
"""
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def material(name, color, roughness=.87):
    dye = bpy.data.materials.new(name)
    dye.use_nodes = True
    shader = dye.node_tree.nodes.get("Principled BSDF")
    rgb = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    shader.inputs["Base Color"].default_value = (
        *(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb), 1
    )
    shader.inputs["Roughness"].default_value = roughness
    return dye


def blender(point):
    x, y, z = point
    return x, -z, y


def surface(name, points, faces, dye, thickness=0, grain=0):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([blender(point) for point in points], [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(dye)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    colors = mesh.color_attributes.new(name="Fibre", type="FLOAT_COLOR", domain="POINT")
    for color, (x, y, z) in zip(colors.data, points):
        ply = .94 + .04 * sin(930 * x + 170 * z) * cos(1100 * y + 71 * x)
        ply += .032 * sin(185 * x + 230 * z + 50 * y)
        shade = 1 - grain * (1 - ply)
        color.color = (shade, shade, shade, 1)
    if thickness:
        solidify = obj.modifiers.new("Margini întoarse", "SOLIDIFY")
        solidify.thickness = thickness
        solidify.offset = 0


def sheet(name, point, dye, nu=36, nv=22, thickness=.0025, grain=1):
    points = [point(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
    faces = []
    for j in range(nv):
        for i in range(nu):
            k = j * (nu + 1) + i
            faces.append((k, k + 1, k + nu + 2, k + nu + 1))
    surface(name, points, faces, dye, thickness, grain)


def cord(name, path, radius, dye, sides=6):
    points = []
    for i, point in enumerate(path):
        tangent = (Vector(path[min(i + 1, len(path) - 1)]) -
                   Vector(path[max(i - 1, 0)])).normalized()
        axis = Vector((0, 0, 1))
        if abs(tangent.dot(axis)) > .90:
            axis = Vector((1, 0, 0))
        left = tangent.cross(axis).normalized()
        up = tangent.cross(left)
        size = radius if isinstance(radius, float) else radius[i]
        for j in range(sides):
            direction = tau * j / sides
            points.append(Vector(point) + size * (left * cos(direction) + up * sin(direction)))
    faces = [tuple(range(sides - 1, -1, -1))]
    for i in range(len(path) - 1):
        for j in range(sides):
            a = i * sides + j
            b = i * sides + (j + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(len(points) - sides, len(points))))
    surface(name, points, faces, dye)


def seam(name, point, dye, radius=.0017, count=36):
    cord(name, [point(i / count) for i in range(count + 1)], radius, dye)


def stitches(name, point, dye, count, radius=.001):
    for i in range(count):
        u = i / count
        cord(f"{name} {i + 1:02}", [point(u), point(u + .55 / count)], radius, dye)


def profile(rows, v):
    index = min(int(v * (len(rows) - 1)), len(rows) - 2)
    t = v * (len(rows) - 1) - index
    return tuple(a + (b - a) * t for a, b in zip(rows[index], rows[index + 1]))


def head():
    cloth = material("In cenușiu spălat", "766e74")
    fold = material("Dosul basmalei", "5f5760")
    hem = material("Tiv din fir răsucit", "8e8284")
    dark_hair = material("Argint la tâmplă, umbră", "8f7c6d")
    light_hair = material("Argint la tâmplă", "c6b5a7")

    def crown(u, v):
        a = (2 * u - 1) * pi
        # Foaie pe bie, cu cele două margini trase spre nod.
        y, width, depth = profile([
            (.178, .154, .169), (.218, .156, .170), (.251, .131, .140),
            (.275, .097, .108), (.289, .053, .060), (.295, .004, .007),
        ], v)
        drape = sin(pi * v) * (.0037 * sin(8 * a + 8 * v) + .0021 * cos(15 * a + 5 * v))
        y += (1 - v) * (.022 * max(cos(a), 0) + .009 * sin(a + .30))
        return (sin(a) * (width + drape), y, -.015 + cos(a) * (depth + drape))

    sheet("Basmaua pe bie", crown, cloth, 48, 30)
    seam("Cută joasă pe frunte", lambda u: crown(u, .085), hem, .0028, 64)
    seam("Margine întoarsă", lambda u: crown(u, 0), fold, .0031, 64)
    stitches("Tiv la frunte", lambda u: crown(.34 + .32 * u, .024), hem, 24)

    def back(u, v):
        a = .81 + (tau - 1.64) * u + .07 * sin(pi * v) * (1 - 2 * u)
        # Fața rămâne liberă. Două pliuri mai adânci duc pânza la ceafă.
        width = .170 - .021 * v
        depth = .177 - .026 * v
        pleat = (1 - .5 * v) * (.004 * sin(a * 12 + v * 3) + .003 * cos(a * 7 - v * 2))
        low = -.119 + .027 * abs(2 * u - 1)**8 + .014 * sin(5 * a)
        high = .189 + .009 * sin(pi * u)
        return (sin(a) * (width + pleat), low + (high - low) * v,
                -.015 + cos(a) * (depth + pleat))

    sheet("Foaia coboară la ceafă", back, cloth, 46, 28)
    seam("Tivul dinspre ceafă", lambda u: back(u, .012), fold, .0031, 50)
    for edge in (0, 1):
        seam("Mucul basmalei", lambda v: back(edge, v), hem, .0022)
    for i in range(2):
        def tie(u, v):
            s = (u - .5) * 2
            return (-.151 - (.035 + .017 * i) * v + s * (.031 - .013 * v),
                    -.007 - (.133 - .024 * i) * v + .011 * s * v,
                    -.053 - .035 * i - .022 * v + .016 * sin(pi * u) + .012 * s * v)

        sheet("Capătul înnodat", tie, cloth if i == 0 else fold, 14, 14)

    seam("Nod la stânga", lambda u: (-.153 + .038 * sin(tau * u),
         -.013 + .019 * cos(tau * u), -.052 - .019 * sin(tau * u + .5)), fold, .013)
    # Șuvițele sub marginea basmalei încadrează tâmpla și fruntea.
    # Gura, nasul, pleoapele și sprâncenele rămân ale rigului animat.
    for side in (-1, 1):
        def lock(u, v):
            y = .199 - (.043 + .014 * (side == 1)) * v
            x = side * (.043 + .058 * v + .024 * (u - .5) * sin(pi * v))
            z = .120 - .064 * v**1.65 + .005 * sin(pi * u)
            return x, y, z

        sheet("Șuviță netezită la tâmplă", lock, dark_hair, 14, 24)
        for i in range(3):
            seam("Fir încărunțit", lambda v: lock(.24 + .18 * i, v), light_hair, .0011)


def bib():
    linen = material("Pânza șorțului", "b6aa90")
    selvage = material("Tiv întors", "9a8b76")
    thread = material("Ață cărămizie", "864b41")
    dressings = material("In albit", "e6dcc1")
    recess = material("Dosul feșei", "b6a48b")

    def panel(u, v):
        s = 2 * u - 1
        width = .151 - .045 * v + .013 * sin(pi * v)
        z = profile([(.212,), (.177,), (.184,), (.194,), (.185,), (.168,)], v)[0]
        return (s * width - .006 * v, .051 + .390 * v + .010 * s * v,
                z - .047 * s * s + .004 * cos(tau * s * 2.1 + 1.7 * v))
    sheet("Pieptar detașabil al șorțului", panel, linen)
    for u in (0, 1):
        seam("Tiv vertical", lambda v: panel(u, v), selvage, .0028)
    seam("Tiv la piept", lambda u: panel(u, 1), selvage, .004)
    stitches("Împunsături la piept", lambda u: panel(u, .975), thread, 26, .0013)

    def shoulder(u, v, side):
        w = (u - .5) * 2
        y, z, x = profile([
            (.423, .158, .090), (.487, .153, .107), (.547, .101, .120),
            (.568, .006, .128), (.536, -.103, .113), (.444, -.135, .111),
            (.312, -.158, .081), (.112, -.151, .034),
        ], v)
        return ((x + .027 * w) * side, y + .009 * sin(pi * v) * w, z + .004 * cos(w * 4))
    for side in (-1, 1):
        sheet("Bretea cu răscroială", lambda u, v: shoulder(u, v, side), linen, 12, 36)
        for u in (0, 1):
            seam("Margine de bretea", lambda v: shoulder(u, v, side), selvage, .0021)

    def sash(u, v):
        a = tau * u
        radius = 1 + .014 * cos(9 * a + 3 * v)
        return (sin(a) * .192 * radius, .022 + v * .068 + .008 * sin(a), cos(a) * .169 * radius)
    sheet("Brâu de lucru din pânză", sash, selvage, 54, 7)
    for v in (.13, .86):
        seam("Margine brâu", lambda u: sash(u, v), linen, .0025, 64)

    def bandage(u, v, layer):
        a = tau * u
        # Secțiune dreptunghiulară rotunjită și ușor tasată sub legătură.
        x = .059 * abs(cos(a))**.45 * (1 if cos(a) >= 0 else -1)
        z = .030 * abs(sin(a))**.54 * (1 if sin(a) >= 0 else -1)
        y = (.010 + .023 * layer + .017 * v) + x * .19
        radius = sin(pi * (.16 + .68 * v))**.22
        return (-.135 + x * radius, y, .177 + z * radius + .0012 * cos(3 * a + layer))
    for layer in range(4):
        sheet(f"Fașă, pliu {layer + 1}", lambda u, v: bandage(u, v, layer), dressings, 32, 7)
        seam("Umbra dintre foi", lambda u: bandage(u, .14, layer), recess, .0018)
    seam("Muchie cusută", lambda u: bandage(u, .90, 3), thread, .0025, 44)
    seam("Legătură pentru feșe", lambda u: (-.132, .054 + .054 * cos(tau * u),
                                           .168 + .047 * sin(tau * u)), selvage, .0048)
    seam("Nod dublu", lambda u: (-.131 + .013 * sin(tau * u), .058 + .009 * cos(tau * u),
                                 .217 + .003 * sin(tau * u)), linen, .0053, 22)
    cord("Capătul aței", [(-.126, .058, .221), (-.114, .044, .224), (-.117, .027, .216)], .0026, linen)


def apron():
    linen = material("In de spălătorie", "ad9e84")
    hem = material("Tiv spălat la muchie", "c8ba9c")
    thread = material("Ață cărămizie", "8c5248")
    repair = material("Clin peticit de două ori", "978b78")

    apron_rows = [
        (-.680, .300, .255, .014), (-.651, .302, .260, .016), (-.490, .288, .244, .018),
        (-.280, .254, .205, .013), (-.095, .208, .172, .010), (.034, .171, .158, .008),
        (.065, .168, .154, .007),
    ]
    skirt_rows = [
        (-.737, .304, .244, .004), (-.711, .307, .247, .004), (-.590, .288, .228, .005),
        (-.380, .264, .206, .001), (-.200, .223, .177, 0), (-.052, .179, .145, 0),
        (.039, .168, .135, 0), (.065, .162, .129, 0),
    ]

    def envelope(x, y, rows, fold):
        for a, b in zip(rows, rows[1:]):
            if y <= b[0]:
                t = (y - a[0]) / (b[0] - a[0])
                width, depth, offset = [q + (r - q) * t for q, r in zip(a[1:], b[1:])]
                return sqrt(max(0, 1 - (x / (width * fold + .007))**2)) * (depth * fold + .008) + offset
        return 0

    def panel(u, v):
        s = 2 * u - 1
        width = .228 - .097 * v**1.25
        x = s * width + .012 * (1 - v)
        y = -.649 + .700 * v + (1 - v) * (.023 * s + .004 * cos(s * 5))
        under = max(envelope(x, y, apron_rows, 1.046), envelope(x, y, skirt_rows, 1.075))
        gather = (1 - v) * .014 + .006
        z = under + .008 + gather * (.5 + .5 * cos(s * tau * 1.6 + v * .6))
        return x, y, z
    sheet("Șorț cu falduri și poale drepte", panel, linen, 44, 32)
    for edge in (0, 1):
        seam("Muchie întoarsă", lambda v: panel(edge, v), hem, .004)
    seam("Poala dublă", lambda u: panel(u, .009), hem, .0043, 54)
    seam("Dunga țesută", lambda u: panel(u, .036), thread, .0022, 52)
    for i in range(7):
        u = (i + 2) / 11
        seam("Cuta prinsă în talie", lambda v: panel(u - .016 * v, .89 + .11 * v), hem, .002,
             count=9)

    def patch(u, v):
        x, y, z = panel(.73 + .18 * u + .014 * sin(pi * v), .13 + .15 * v + .027 * u)
        return x, y, z + .0033
    sheet("Întăritură pentru colțul apucat la spălat", patch, repair, 9, 8, .0015)
    for u in (.03, .97):
        stitches("Tighele vizibile", lambda v: patch(u, v), hem, 10, .00125)
    for v in (.03, .97):
        stitches("Tighele vizibile", lambda u: patch(u, v), hem, 9, .00125)


def cuff():
    linen = material("In răsfrânt", "c4b8a0")
    seam_dye = material("Ață de manșetă", "a99b87")

    def sleeve(u, v):
        a = tau * u
        y, width, depth, offset = profile([
            (-.289, .043, .044, .001), (-.270, .063, .061, .002),
            (-.244, .082, .081, .002), (-.215, .097, .095, .005),
            (-.191, .103, .101, .007),
        ], v)
        wrinkle = 1 + .037 * sin(a * 8 + v * 3)
        return (width * cos(a) * wrinkle, y + .003 * sin(3 * a), depth * sin(a) * wrinkle + offset)
    sheet("Manșeta răsfrântă peste cămașa lungă", sleeve, linen, 36, 16)
    for v in (.075, .19, .88):
        seam("Dungă de pliu", lambda u: sleeve(u, v), seam_dye, .0021, 44)
    stitches("Cusătura de manșetă", lambda u: sleeve(u, .34), seam_dye, 31, .00105)


def export(filename, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    pieces = list(bpy.context.collection.objects)
    for piece in pieces:
        bpy.context.view_layer.objects.active = piece
        for modifier in list(piece.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        piece.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    bpy.context.object.name = {
        "basma.glb": "Basma cu nod lateral",
        "sort_brat.glb": "Bretele și feși de schimb",
        "sort_falduri.glb": "Șorț cu falduri și petic",
        "manseta.glb": "Manșetă răsfrântă",
    }[filename]
    bpy.ops.export_scene.gltf(filepath=str(DEST / filename), export_format="GLB",
                              export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE")


if __name__ == "__main__":
    export("basma.glb", head)
    export("sort_brat.glb", bib)
    export("sort_falduri.glb", apron)
    export("manseta.glb", cuff)
