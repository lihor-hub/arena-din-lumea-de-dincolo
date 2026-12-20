"""Modele originale pentru îmbinările Folk ale lui Nistor. Necesită bpy 4.5."""

from math import cos, exp, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def blender(point):
    x, y, z = point
    return (x, -z, y)


def linear(value):
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


def material(name, hex_color, roughness=.87):
    rgb = tuple(linear(int(hex_color[index:index + 2], 16) / 255)
                for index in (0, 2, 4))
    paint = bpy.data.materials.new(name)
    paint.use_nodes = True
    shader = paint.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    return paint


def mesh(name, vertices, faces, paints, coloring=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([blender(point) for point in vertices], [], faces)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for paint in paints:
        data.materials.append(paint)
    for face in data.polygons:
        face.use_smooth = True
        if coloring:
            face.material_index = coloring(face.index)
    return obj


def grid(rows, cols):
    return [(v, v + 1, v + cols + 1, v + cols)
            for row in range(rows - 1) for col in range(cols - 1)
            for v in (row * cols + col,)]


class Cords:
    """Fire, muchii și şuvițe, grupate după material pentru export."""
    def __init__(self):
        self.vertices = []
        self.faces = []

    def add(self, points, radii, sides=6):
        path = [Vector(point) for point in points]
        start = len(self.vertices)
        for index, point in enumerate(path):
            tangent = (path[min(len(path) - 1, index + 1)] -
                       path[max(0, index - 1)]).normalized()
            direction = Vector((0, 0, 1)) if abs(tangent.z) < .88 else Vector((0, 1, 0))
            along = tangent.cross(direction).normalized()
            across = tangent.cross(along)
            for side in range(sides):
                angle = tau * side / sides
                self.vertices.append(point + (along * cos(angle) + across * sin(angle)) * radii[index])
        for row in range(len(path) - 1):
            for side in range(sides):
                one = start + row * sides + side
                two = start + row * sides + (side + 1) % sides
                self.faces.append((one, two, two + sides, one + sides))
        self.faces.append(tuple(reversed(range(start, start + sides))))
        last = start + (len(path) - 1) * sides
        self.faces.append(tuple(range(last, last + sides)))

    def finish(self, name, paint):
        mesh(name, self.vertices, self.faces, [paint])


def cap_point(row, angle):
    y, width, depth, center_x, center_z = row
    warp = .0020 * cos(angle * 5 + y * 29) + .0021 * sin(angle * 3 - y * 19)
    return (center_x + (width + warp) * sin(angle),
            y - .007 * sin(angle) + .004 * cos(angle * 2),
            center_z + (depth + warp) * cos(angle))


def cap():
    wool = material("Postav cafeniu", "544843")
    turnup = material("Margine întoarsă dublu", "6b5548")
    fold = material("Cută de asamblare", "473b35")
    yarn = material("Ață de in stinsă", "9a7f69")

    # Volum croit în lobi. Partea din dreapta cade peste tâmplă.
    rows = [
        (.182, .152, .149, .002, .003), (.204, .164, .156, .004, .003),
        (.220, .163, .155, .004, .001), (.237, .155, .150, .004, .000),
        (.283, .151, .146, .009, .000), (.344, .147, .140, .012, .000),
        (.395, .141, .133, .010, .001), (.416, .124, .122, .007, .004),
        (.427, .100, .102, .006, .002), (.437, .063, .065, .005, .000),
        (.442, .021, .026, .004, -.003),
    ]
    n = 64
    points = [cap_point(row, i * tau / n) for row in rows for i in range(n)]
    faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i)
             for r in range(len(rows) - 1) for i in range(n)]
    faces += [tuple(reversed(range(n))), tuple(range((len(rows)-1) * n, len(rows) * n))]
    mesh("Căciulă de postav cu margine dublată", points, faces, [wool, turnup],
         lambda index: int(index < n * 3))
    # Fața de sus cade pe cusătura coroanei, iar firul de la manșetă se vede rar.
    seams = Cords()
    for angle in (-2.46, -.89, .86, 2.45):
        path = []
        for row in rows[3:]:
            x, y, z = cap_point(row, angle)
            path.append((x + sin(angle) * .0014, y + .0013, z + cos(angle) * .0014))
        seams.add(path, [.0018] * len(path))
    seams.finish("Cusături de la calotă", fold)
    threads = Cords()
    rng = Random(23)
    for index in range(44):
        angle = index * tau / 44
        x, y, z = cap_point(rows[2], angle)
        start = (x + .0016 * sin(angle), y - .006, z + .0016 * cos(angle))
        end = (start[0] + .006 * cos(angle), start[1] + rng.uniform(.002, .004),
               start[2] - .006 * sin(angle))
        threads.add([start, end], [.0007, .0006])
    threads.finish("Tiv cusut cu împunsături scurte", yarn)


def hair():
    dark = material("Păr brun", "3e342d")
    mid = material("Păr brun luminat", "493b31")
    ash = material("Fire cărunte la tâmplă", "726456")
    beard = Cords()
    grey = Cords()

    # Pană de păr coborâtă spre perciune, în fața helixului. Lobul rămâne liber.
    for side in (-1, 1):
        reach = .010 if side == 1 else 0
        vertices = [
            (side * .101, .199, .101), (side * .128, .190, .071), (side * .145, .179, .037),
            (side * .116, .166, .078), (side * .132, .157, .067), (side * .143, .150, .041),
            (side * .125, .129, .049), (side * .134, .120, .049), (side * .141, .112, .042),
            (side * .127, .099 - reach, .042), (side * .132, .088 - reach, .039), (side * .137, .102, .035),
        ]
        faces = grid(4, 3)
        if side < 0:
            faces = [face[::-1] for face in faces]
        mesh("Perciune tuns", vertices, faces, [dark])

        for index in range(7):
            v = index / 6
            path = [(side * (.111 + .033 * v), .197 - .014 * v, .096 - .054 * v),
                    (side * (.122 + .021 * v), .165 - .013 * v, .079 - .031 * v),
                    (side * (.126 + .015 * v), .133 - .011 * v, .054 - .009 * v),
                    (side * (.128 + .005 * v), .104 - reach * v, .044 - .004 * v)]
            group = grey if index in (1, 4) and side == 1 or index == 3 else beard
            group.add(path, [.0011, .0015, .0012, .0003])

    beard.finish("Șuvițe la tâmple", mid)
    grey.finish("Fire răzlețe la tâmple", ash)


def ears():
    skin = material("Piele la marginea urechii", "a37560")
    root = material("Umbra pavilionului urechii", "946451")
    for side in (-1, 1):
        # Conturul helixului, mai înalt în spate, și lobul liber. Fața canonică umple deschiderea.
        rim = [
            (.140, .084, .030), (.147, .093, .032), (.152, .102, .036), (.155, .112, .038),
            (.154, .120, .038), (.151, .128, .037), (.146, .136, .035), (.140, .132, .029),
            (.138, .119, .021), (.141, .106, .020), (.140, .096, .022),
        ]
        vertices = []
        for lift, inward in ((-.0055, 0), (.002, 0), (.0062, .28), (-.004, .63)):
            for x, y, z in rim:
                if side == -1:
                    y = .109 + (y - .109) * .93 - .003
                vertices.append((side * (x + lift), y + (.109 - y) * inward,
                                 z + (.028 - z) * inward))
        faces = grid(4, len(rim))
        mesh("Pavilion · helix și lob", vertices, faces, [skin, root],
             lambda index: int(index >= 2 * (len(rim) - 1)))


def apron_point(row, u):
    y, width, depth, turn, center = row
    return (center + width * u,
            y + .005 * sin(u * pi + y * 11) + .003 * u,
            depth + .009 - .76 * turn * u * u + .0022 * cos(u * 7 - y * 9))


def apron():
    leather = material("Piele afumată, fața netedă", "71503d")
    flesh = material("Dosul pielii și tăietura", "52382d")
    patch = material("Întăritură de piele mai nouă", "826049")
    yarn = material("Fir ceruit", "ba9874")
    strap = material("Bretele de piele", "66493a")

    # Șorț de protecție, croit evazat sub brâu și întors la margine.
    rows = [
        (-.466, .189, .278, .125, -.006), (-.435, .189, .278, .129, -.006),
        (-.365, .185, .270, .121, -.004), (-.260, .171, .262, .106, -.003),
        (-.130, .157, .257, .090, -.002), (-.035, .151, .267, .104, .000),
        (.095, .149, .262, .095, .000), (.166, .143, .256, .087, .000),
        (.228, .135, .258, .087, .001), (.318, .127, .252, .078, .004),
        (.426, .115, .250, .074, .008), (.446, .108, .248, .072, .008),
    ]
    n = 25
    vertices = [apron_point(row, -1 + 2 * col / (n - 1)) for row in rows for col in range(n)]
    obj = mesh("Șorț croit, cu marginea suflecată", vertices, grid(len(rows), n), [leather, flesh])
    backing = obj.modifiers.new("Grosimea pielii", "SOLIDIFY")
    backing.thickness = .004
    backing.material_offset = 1
    backing.material_offset_rim = 1

    edging = Cords()
    for u in (-1, 1):
        edging.add([apron_point(row, u) for row in rows], [.0035] * len(rows))
    for row in (rows[0], rows[-1]):
        edging.add([apron_point(row, -1 + 2 * col / 18) for col in range(19)], [.003] * 19)
    edging.finish("Margini întoarse", flesh)
    seams = Cords()
    rng = Random(96)
    for upper, lower in zip(rows, rows[1:]):
        count = round((lower[0] - upper[0]) / .012)
        for i in range(count):
            for side in (-1, 1):
                u = side * (.935 + rng.uniform(-.012, .012))
                a = Vector(apron_point(upper, u))
                b = Vector(apron_point(lower, u))
                start = a.lerp(b, i / count) + Vector((0, 0, .003))
                end = a.lerp(b, (i + .45) / count) + Vector((0, 0, .003))
                seams.add([start, end], [.0009, .00085])

    reinforcement = [
        (.296, .063, .249, .033, -.048), (.328, .064, .254, .034, -.051),
        (.376, .052, .253, .028, -.055), (.418, .055, .252, .036, -.055),
        (.438, .048, .248, .032, -.055),
    ]
    # Peticul pornește din umărul de povară și acoperă colțul șorțului unde se sprijină fierul.
    def patch_point(row, u):
        x, y, _ = apron_point(row, u)
        return (x, y + .012 * u, .277 - 3.4 * x * x)

    verts = [patch_point(row, -1 + col / 5) for row in reinforcement for col in range(11)]
    obj = mesh("Petec la colțul pe care se sprijină pana",
               verts, grid(len(reinforcement), 11), [patch, flesh])
    facing = obj.modifiers.new("Piele pliată", "SOLIDIFY")
    facing.thickness = .0038
    facing.material_offset_rim = 1
    for a, b in zip(reinforcement, reinforcement[1:]):
        for i in range(3):
            for u in (-.88, .85):
                exterior = Vector(patch_point(a, u))
                interior = Vector(patch_point(b, u))
                p = exterior.lerp(interior, i / 3)
                q = exterior.lerp(interior, (i + .55) / 3)
                seams.add([p + Vector((-.003, .001, .002)), q + Vector((.003, -.001, .002))],
                          [.0011, .001])
    seams.finish("Cusături ceruite, cu pas neregulat", yarn)



    # Baretă continuă, prinsă sub colțurile bavetei și întoarsă pe după gât.
    half = [
        (.080, .424, .227, .027), (.094, .454, .176, .026),
        (.100, .477, .151, .026), (.100, .505, .138, .026),
        (.101, .542, .114, .026), (.096, .568, .101, .027),
        (.088, .586, .080, .027), (.089, .603, .048, .026),
        (.090, .602, .015, .025), (.088, .599, -.027, .025),
        (.079, .598, -.052, .025), (.064, .598, -.069, .025),
        (.040, .600, -.081, .025), (.018, .600, -.086, .025),
    ]
    loop = [(-x, y, z, w) for x, y, z, w in half]
    loop += [(0, .600, -.088, .025)] + list(reversed(half))
    verts = []
    for i, (x, y, z, width) in enumerate(loop):
        p = Vector((x, y, z))
        along = Vector(loop[min(i + 1, len(loop) - 1)][:3]) - Vector(loop[max(0, i - 1)][:3])
        # Pe piept bareta e plată în X. Peste umeri se așază pe planul aproape orizontal.
        normal = Vector((0, .94, .35)) if y > .58 else Vector((0, .54, .84))
        across = along.normalized().cross(normal).normalized()
        verts.extend(p + delta * width * across for delta in (-.5, .5))
    obj = mesh("Baretă continuă de piele", verts, grid(len(loop), 2), [strap, flesh])
    backing = obj.modifiers.new("Grosimea baretei", "SOLIDIFY")
    backing.thickness = .004
    backing.material_offset_rim = 1

    scuffs = Cords()
    worn = material("Urme de frecare pe întăritură", "95745a")
    for x, y, length in [(-.083, .345, .037), (-.070, .339, .041), (-.058, .354, .026)]:
        path = []
        for i in range(5):
            u = i / 4
            at = x + .012 * u
            path.append((at, y + length * u, .2774 - 3.4 * at * at))
        scuffs.add(path, [.0006, .0011, .0013, .00095, .0004])
    scuffs.finish("Frecare de la pana purtată", worn)


def export(filename):
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        normals = bmesh.new()
        normals.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(normals, faces=list(normals.faces))
        normals.to_mesh(obj.data)
        normals.free()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / filename), export_format="GLB",
        export_animations=False, export_lights=False, export_cameras=False,
    )
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cap()
    hair()
    ears()
    export("caciula-si-tample.glb")
    apron()
    export("port-de-schimb.glb")
