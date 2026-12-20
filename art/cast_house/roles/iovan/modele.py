"""Modelele lui Iovan pentru Blender 4.5. Rulează cu Python care are modulul bpy.

python modele.py RIGLE watch.glb [ținta]
RIGLE este dosarul produs de rigla.gd din actorii canonici (court, beyond și
Fighter-ul luptei „bell”). watch.glb este capul canonic din art/atelier/heads.
Riglele servesc doar la potrivire. GLB-urile exportate conțin numai piesele noi,
în spațiul local al articulației, cu Y în sus în Godot.
"""

from math import atan2, cos, exp, pi, radians, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
OUT = HERE


def blender(point):
    x, y, z = point
    return Vector((x, -z, y))


def godot(vector):
    return Vector((vector.x, vector.z, -vector.y))


def material(name, color, roughness=.88, metal=0.0):
    def linear(channel):
        return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4

    rgb = tuple(linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


def mesh(name, points, faces, mat, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([blender(point) for point in points], [], faces)
    data.update()
    data.materials.append(mat)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    return obj


def grid(name, columns, rows, point, mat, *, wrap=False, backwards=False):
    width = columns if wrap else columns + 1
    points = [point(i / columns, j / rows) for j in range(rows + 1) for i in range(width)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * width + i
            b = j * width + (i + 1) % width
            face = (a, b, b + width, a + width)
            faces.append(face[::-1] if backwards else face)
    return mesh(name, points, faces, mat)


def thickness(obj, depth):
    mod = obj.modifiers.new("Grosimea stofei", "SOLIDIFY")
    mod.thickness = depth
    mod.offset = 0
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def cord(name, points, radius, mat, closed=False):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.bevel_depth = radius
    data.bevel_resolution = 1
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for control, point in zip(spline.points, points, strict=True):
        control.co = (*blender(point), 1)
    spline.use_cyclic_u = closed
    data.use_fill_caps = True
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj.select_set(False)
    return obj


def bead(name, center, size, mat, segments=10):
    """Elipsoid mic: picătură de bronz, bumb, nod."""
    cx, cy, cz = center
    sx, sy, sz = size
    rows = segments // 2

    def point(u, v):
        a, e = tau * u, pi * (v - .5)
        return (cx + sx * cos(e) * sin(a), cy + sy * sin(e), cz + sz * cos(e) * cos(a))

    return grid(name, segments, rows, point, mat, wrap=True)


class Ruler:
    """Suprafața canonică a unei articulații, citită din GLB-ul riglei."""

    def __init__(self, path, owners, names=None, skip=()):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path))
        vertices, faces = [], []
        for obj in set(bpy.data.objects) - before:
            key = obj.name.split("__")[0]
            if obj.name in skip:
                continue
            if obj.type == "MESH" and (key in owners or (names and obj.name in names)):
                base = len(vertices)
                vertices += [obj.matrix_world @ v.co for v in obj.data.vertices]
                faces += [[base + i for i in p.vertices] for p in obj.data.polygons]
        for obj in set(bpy.data.objects) - before:
            bpy.data.objects.remove(obj, do_unlink=True)
        self.tree = BVHTree.FromPolygons(vertices, faces)

    def outer(self, origin, direction, reach=1.5):
        """Cel mai exterior punct de pe raza origin + t·direction, în coordonate Godot."""
        d = blender(direction).normalized()
        start = blender(origin) + d * reach
        hit, _, _, distance = self.tree.ray_cast(start, -d, reach)
        return None if hit is None else reach - distance


def radial(ruler, center, direction, offset, fallback):
    distance = ruler.outer(center, direction)
    d = Vector(direction).normalized()
    distance = fallback if distance is None else distance
    return tuple(Vector(center) + d * (distance + offset))


def frame_on(point, normal, up=(0, 1, 0)):
    n = Vector(normal).normalized()
    u = Vector(up).cross(n).normalized()
    v = n.cross(u).normalized()
    return Vector(point), u, v, n


def crescent(name, frame, outer, inner, shift, mat, depth=.0015, segments=24, turn=0.0):
    """Semilună: discul mare minus discul mutat cu shift, pusă plan pe suprafață."""
    origin, u, v, n = frame
    xi = (outer ** 2 - inner ** 2 + shift ** 2) / (2 * shift)
    yi = sqrt(max(outer ** 2 - xi ** 2, 0))
    a0, b0 = atan2(yi, xi), atan2(yi, xi - shift)
    c, s = cos(turn), sin(turn)

    def place(x, y):
        x, y = x * c - y * s, x * s + y * c
        return tuple(origin + u * x + v * y + n * depth)

    points = []
    for k in range(segments + 1):
        t = k / segments
        a = a0 + (tau - 2 * a0) * t
        b = b0 + (tau - 2 * b0) * t
        points.append(place(outer * cos(a), outer * sin(a)))
        points.append(place(shift + inner * cos(b), inner * sin(b)))
    faces = [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(segments)]
    obj = mesh(name, points, faces, mat, smooth=False)
    thickness(obj, depth)
    return obj


def export(filename):
    by_material = {}
    for obj in bpy.context.scene.objects:
        by_material.setdefault(obj.data.materials[0], []).append(obj)
    for mat, objects in by_material.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        objects[0].name = mat.name
    bpy.ops.export_scene.gltf(filepath=str(OUT / filename), export_format="GLB",
                              export_yup=True, export_animations=False, export_skins=False,
                              export_cameras=False, export_lights=False, export_apply=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)


# --- Târgul: străjerul fără chip la clopot -------------------------------------------

def hood(rulers):
    """Glugă din dimie pâslită peste masca canonică. Masca rămâne în deschizătură."""
    mask = Ruler(rulers / "court_head.glb", {"head"})
    felt = material("Dimie pâslită, cafeniu închis", "30282a")
    binding = material("Tiv răsucit din lână", "8b6c4c")
    thread = material("Ață de cânepă", "b49a72")
    center = Vector((0, .15, .02))
    theta0, phi_c, phi0 = radians(64), radians(-6), radians(41)

    def opening(phi):
        q = 1 - ((phi - phi_c) / phi0) ** 2
        return theta0 * sqrt(q) if q > 0 else 0.0

    def cap(u, v, lift=0.0):
        phi = radians(-62) + radians(150) * v
        a = opening(phi)
        theta = a + (tau - 2 * a) * u
        direction = (sin(theta) * cos(phi), sin(phi), cos(theta) * cos(phi))
        back = max(0.0, -cos(theta))
        peak = .052 * exp(-((theta - pi) / .55) ** 2) * exp(-((phi - radians(48)) / radians(22)) ** 2)
        fold = .0026 * cos(7 * theta + 3 * phi) * (1 - abs(sin(phi)))
        offset = .013 + .007 * back + peak + fold + lift
        x, y, z = radial(mask, center, direction, offset, .17)
        return x, y, z - .6 * peak

    shell = grid("Gluga", 56, 30, cap, felt)
    thickness(shell, .006)

    # Poala glugii coboară peste gât și intră sub mantie.
    def skirt(u, v):
        x, y, z = cap(u, 0)
        theta = tau * u
        bottom = (.150 * sin(theta), -.052 + .010 * max(0, -cos(theta)), .004 + (.158 if cos(theta) > 0 else .140) * cos(theta))
        t = v
        bulge = .008 * sin(pi * t)
        p = [a + (b - a) * t for a, b in zip((x, y, z), bottom)]
        r = Vector((p[0], 0, p[2] - .012))
        if r.length > 0:
            r.normalize()
        return p[0] + r.x * bulge, p[1], p[2] + r.z * bulge

    collar = grid("Poala glugii", 56, 6, skirt, felt)
    thickness(collar, .006)

    edge = []
    for i in range(61):
        t = tau * i / 60
        theta = theta0 * .985 * cos(t)
        phi = phi_c + phi0 * .985 * sin(t)
        direction = (sin(theta) * cos(phi), sin(phi), cos(theta) * cos(phi))
        edge.append(radial(mask, center, direction, .016, .17))
    cord("Marginea răsucită a deschizăturii", edge, .0062, binding, closed=True)
    seam = [cap(.5, j / 30, .0035) for j in range(31)]
    cord("Cusătura din spate", seam, .0022, binding)
    for j in range(2, 29, 2):
        a = cap(.488, j / 30, .0045)
        b = cap(.512, (j + .6) / 30, .0045)
        cord("Împunsătură peste cusătură", [a, b], .0011, thread)
    hem = [skirt(i / 56, 1) for i in range(57)]
    cord("Tivul poalei", hem, .0042, binding)
    export("gluga.glb")


def yoke(rulers):
    """Guler-pelerină scurt peste umerii hainei și peste mantie, încheiat cu un cep."""
    body = Ruler(rulers / "court_torso.glb", {"torso"})
    felt = material("Dimie pentru umeri", "362b29")
    patch = material("Petec de piele roasă de funie", "6d4c33", .72)
    binding = material("Tiv de lână", "8b6c4c")
    thread = material("Ață de cânepă", "b49a72")
    wood = material("Cep de corn", "4a3626", .55)
    loop = material("Bridă de curea", "3a2a1e", .7)
    axis_z = -.03

    def edge(theta):
        side = sin(theta) ** 2
        return .45 + .125 * side - .02 * max(0, -cos(theta))

    top_y, columns, rows = .648, 96, 24

    def height(theta, v):
        return top_y + (edge(theta) - top_y) * v

    # Tabelul razelor: suprafața hainei și a mantiei, fără trepte spre interior.
    table = []
    for i in range(columns):
        theta = tau * i / columns
        column, last = [], .074
        for j in range(rows + 1):
            v = j / rows
            distance = body.outer((0, height(theta, v), axis_z), (sin(theta), 0, cos(theta)))
            distance = last if distance is None else distance
            last = max(last + .0008, distance)
            column.append(last)
        table.append(column)
    raw = [column[:] for column in table]
    for _ in range(3):
        table = [[(table[i - 1][j] + 2 * table[i][j] + table[(i + 1) % columns][j]) / 4
                  for j in range(rows + 1)] for i in range(columns)]
        table = [[max(table[i][j], table[i][j - 1] + .0008) if j else table[i][j]
                  for j in range(rows + 1)] for i in range(columns)]
    table = [[max(table[i][j], raw[i][j]) for j in range(rows + 1)] for i in range(columns)]

    def sample(theta, v):
        x = (theta % tau) / tau * columns
        y = min(max(v, 0), 1) * rows
        i, j = int(x) % columns, min(int(y), rows - 1)
        fx, fy = x - int(x), y - j
        a = table[i][j] * (1 - fx) + table[(i + 1) % columns][j] * fx
        b = table[i][j + 1] * (1 - fx) + table[(i + 1) % columns][j + 1] * fx
        return a * (1 - fy) + b * fy

    def point(u, v, lift=0.0):
        theta = tau * u
        y = height(theta, v)
        drop = .004 * cos(9 * theta) * v ** 2
        reach = sample(theta, v) + .011 + .006 * v + drop + lift
        x, z = sin(theta) * reach, axis_z + cos(theta) * reach
        # Lângă umăr gulerul rămâne pe trunchi, sub capul brațului.
        if z > axis_z:
            x = max(-.205, min(.205, x))
        return x, y, z

    cape = grid("Gulerul de dimie", 96, 24, point, felt, wrap=True)
    thickness(cape, .006)
    cord("Tivul gulerului", [point(i / 72, 1, .002) for i in range(73)], .0040, binding, closed=True)
    cord("Gura gulerului", [point(i / 72, 0, .003) for i in range(73)], .0045, binding, closed=True)

    # Funia clopotului roade umărul dinspre −X, la spate: petec cusut în tighel.
    def mend(u, v, lift=0.0):
        return point(.585 + .10 * u, .18 + .62 * v, .0035 + lift)

    leather = grid("Petec de umăr", 8, 8, mend, patch)
    thickness(leather, .002)
    for j in range(9):
        cord("Tighel la petec", [mend(0, j / 8, .002), mend(.07, (j + .5) / 8, .002)], .0010, thread)
        cord("Tighel la petec", [mend(1, j / 8, .002), mend(.93, (j + .5) / 8, .002)], .0010, thread)

    # Încheietoarea din față: cep de corn și bridă.
    x, y, z = point(0, .58, .004)
    bead("Cep de corn", (x - .006, y, z + .004), (.017, .0065, .0065), wood)
    cord("Brida cepului", [(x - .03, y + .008, z - .002), (x - .012, y + .009, z + .006),
                           (x + .004, y + .005, z + .007), (x + .004, y - .005, z + .007),
                           (x - .012, y - .009, z + .006), (x - .03, y - .008, z - .002)], .0024, loop)
    export("guler.glb")


def shoulder(rulers):
    """Căpăcel de dimie pe capul brațului; același fișier pe ambele brațe."""
    arm = Ruler(rulers / "court_upper_l.glb", {"upper_l"})
    felt = material("Dimie pentru umeri", "362b29")
    binding = material("Tiv de lână", "8b6c4c")
    thread = material("Ață de cânepă", "b49a72")

    def point(u, v, lift=0.0):
        theta = tau * u
        y = .045 - .215 * v
        direction = (sin(theta), 0, cos(theta))
        distance = arm.outer((0, y, -.006), direction) or .09
        wave = .003 * sin(6 * theta) * v ** 2
        return tuple(Vector((0, y, -.006)) + Vector(direction) * (distance + .010 + .008 * v + wave + lift))

    sleeve = grid("Căpăcelul de umăr", 40, 12, point, felt, wrap=True)
    thickness(sleeve, .006)

    def dome(u, v):
        theta = tau * u
        x, y, z = point(u, 0)
        r = Vector((x, 0, z + .006))
        k = cos(v * pi / 2)
        return r.x * k, y + .028 * sin(v * pi / 2), r.z * k - .006

    top = grid("Creștetul căpăcelului", 40, 5, dome, felt, wrap=True)
    thickness(top, .006)
    cord("Tivul căpăcelului", [point(i / 40, 1, .002) for i in range(41)], .0038, binding, closed=True)
    for side in (0, .5):
        cord("Cusătura căpăcelului", [point(side, j / 12, .0035) for j in range(13)], .0018, binding)
        for j in range(1, 12):
            cord("Împunsătură", [point(side - .012, j / 12, .004), point(side + .012, (j + .4) / 12, .004)],
                 .0009, thread)
    export("umar.glb")


# --- Manșeta cu semiluna, aceeași pe toate ipostazele -------------------------------

def cuff(ruler_path, owner, filename, top, bottom, axis, scale=1.0, front=(-.78, 0, .62)):
    """Manșetă de piele groasă, încheiată cu șiret, cu semiluna arsă deasupra încheieturii."""
    sleeve = Ruler(ruler_path, {owner})
    leather = material("Piele de manșetă", "6a4a32", .66)
    edge = material("Muchie tocită de piele", "4a3324", .7)
    burnt = material("Semilună arsă în piele", "211814", .9)
    singe = material("Piele pârlită", "8f5d3b", .8)
    lace = material("Șiret de curea", "3a2a1e", .7)
    ax, az = axis

    def point(u, v, lift=0.0):
        theta = tau * u
        y = top + (bottom - top) * v
        direction = (sin(theta), 0, cos(theta))
        distance = sleeve.outer((ax, y, az), direction) or .08 * scale
        swell = .0012 * scale * sin(pi * v)
        return tuple(Vector((ax, y, az)) + Vector(direction) * (distance + .0045 * scale + swell + lift * scale))

    band = grid("Manșeta", 40, 8, point, leather, wrap=True)
    thickness(band, .0035 * scale)
    for v in (0, 1):
        cord("Muchia manșetei", [point(i / 40, v, .0015) for i in range(41)], .0026 * scale, edge, closed=True)
    # Șiretul trece prin patru perechi de găuri pe partea dinăuntru a încheieturii.
    lace_u = .26
    for j in range(4):
        v = .16 + .23 * j
        a, b = point(lace_u - .035, v, .002), point(lace_u + .035, v, .002)
        c = point(lace_u + .035, v + .23, .002) if j < 3 else b
        cord("Șiret în cruce", [a, point(lace_u, v + .115, .0035), c], .0013 * scale, lace)
        for p in (a, b):
            bead("Ochi de șiret", p, (.0024 * scale, .0024 * scale, .0024 * scale), edge, 8)
    tail = point(lace_u, 1, .002)
    cord("Capătul șiretului", [tail, (tail[0], tail[1] - .018 * scale, tail[2] + .002 * scale)],
         .0012 * scale, lace)
    # Semiluna, pe dosul încheieturii, unde o vede cine întinde mâna.
    theta = atan2(front[0], front[2])
    u = (theta % tau) / tau
    mid = Vector(point(u, .5, .0))
    normal = Vector((sin(theta), 0, cos(theta)))
    frame = frame_on(mid, normal)
    crescent("Pârlitura din jurul semilunii", frame, .0215 * scale, .0195 * scale, .0072 * scale, singe,
             .0009 * scale, turn=.35)
    crescent("Semiluna arsă", frame, .0180 * scale, .0168 * scale, .0062 * scale, burnt,
             .0018 * scale, turn=.35)
    export(filename)


# --- Tărâmul: turnătorul cu capul descoperit -----------------------------------------

def headband(head_glb):
    """Legătoare de cânepă peste păr, înnodată la ceafă, pârlită la tâmpla cu arsura.

    Capul rămâne descoperit: fâșia ține părul strâns la vatră și lasă liberă fruntea.
    """
    bpy.ops.import_scene.gltf(filepath=str(head_glb))
    vertices, faces = [], []
    for key in ("Hair", "SculptedHead"):
        obj = bpy.data.objects[key]
        base = len(vertices)
        vertices += [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
        faces += [[base + i for i in polygon.vertices] for polygon in obj.data.polygons]
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    tree = BVHTree.FromPolygons(vertices, faces)
    linen = material("Cânepă topită, nevopsită", "958a6f")
    hem = material("Tivul legătoarei", "6f6652")
    scorch = material("Pârlitură", "2a201a", .95)
    singed = material("Vârfuri de păr pârlite", "2b201a")
    axis = (0, 0, -.012)
    width, columns = .028, 72

    def centre_y(theta):
        return .232 + .026 * cos(theta)

    def outer(theta, y):
        d = blender((sin(theta), 0, cos(theta)))
        start = blender((axis[0], y, axis[2])) + d
        hit, _, _, distance = tree.ray_cast(start, -d, 1.0)
        return .12 if hit is None else 1.0 - distance

    # Raza fiecărei coloane acoperă tot ce iese sub lățimea fâșiei.
    reach = []
    for i in range(columns):
        theta = tau * i / columns
        y = centre_y(theta)
        reach.append(max(outer(theta, y + k * width / 4) for k in (-2, -1, 0, 1, 2)))
    for _ in range(2):
        reach = [max((reach[i - 1] + 2 * reach[i] + reach[(i + 1) % columns]) / 4, reach[i])
                 for i in range(columns)]

    def radius(theta):
        x = (theta % tau) / tau * columns
        i, f = int(x) % columns, x - int(x)
        return reach[i] * (1 - f) + reach[(i + 1) % columns] * f

    def band(u, v, lift=0.0):
        theta = tau * u
        y = centre_y(theta) + width * (v - .5)
        r = radius(theta) + .0022 + .0012 * sin(pi * v) + lift
        return sin(theta) * r, y, axis[2] + cos(theta) * r

    strip = grid("Legătoarea", columns, 4, band, linen, wrap=True)
    thickness(strip, .0025)
    for v in (0, 1):
        cord("Tivul legătoarei", [band(i / columns, v, .001) for i in range(columns + 1)], .0016, hem, closed=True)
    # Nodul și capetele de la ceafă.
    kx, ky, kz = band(.5, .5, .004)
    bead("Nodul legătoarei", (kx, ky, kz - .004), (.015, .012, .010), linen)
    for side in (-1, 1):
        points = []
        for j in range(8):
            y = ky - .008 - .011 * j
            theta = pi - side * (.10 + .015 * j)
            r = outer(theta, y) + .007 + .002 * j
            points.append((sin(theta) * r, y, axis[2] + cos(theta) * r))
        def tail(u, v, points=points, side=side):
            i = min(int(v * 7), 6)
            f = v * 7 - i
            p = Vector(points[i]).lerp(Vector(points[i + 1]), f)
            across = Vector((cos(pi - side * .1), 0, -sin(pi - side * .1))) * (.022 * (1 - .3 * v))
            return tuple(p + across * (u - .5))

        flap = grid("Capăt de legătoare", 2, 14, tail, linen)
        thickness(flap, .002)
    # Arsura de la jar a prins și marginea fâșiei deasupra tâmplei.
    for i, (t, dv, size) in enumerate(((.128, .22, .0075), (.137, .30, .0055), (.120, .12, .0045))):
        x, y, z = band(t, dv, .0012)
        normal = Vector((x, 0, z - axis[2])).normalized()
        o, uu, vv, n = frame_on((x, y, z), normal)
        pts = [tuple(o + uu * (size * (1 + .3 * sin(4 * a + i)) * cos(a)) + vv * (size * .7 * sin(a)))
               for a in [tau * k / 12 for k in range(12)]]
        blot = mesh("Pârlitură pe legătoare", pts + [tuple(o)], [(12, k, (k + 1) % 12) for k in range(12)],
                    scorch, False)
        thickness(blot, .0006)
    # Fire scurte, încrețite de căldură, ies de sub tivul de jos lângă arsură.
    for i in range(16):
        theta = radians(38 + 2.4 * i)
        y = centre_y(theta) - width / 2 - .002 - .004 * (i % 3)
        r = outer(theta, y) + .0012
        base = Vector((sin(theta) * r, y, axis[2] + cos(theta) * r))
        out = Vector((sin(theta), 0, cos(theta)))
        tip = base + out * .0045 + Vector((0, -.004, 0))
        curl = tip + out * .001 + Vector((.0018 * (-1) ** i, .0022, 0))
        cord("Fir pârlit", [tuple(base), tuple(tip), tuple(curl)], .0007, singed)
    export("legatoare.glb")


def apron(rulers):
    """Șorț de piele peste șorțul de pânză, cu semiluna cusută peste o gaură arsă."""
    body = Ruler(rulers / "beyond_torso.glb", {"torso"})
    leather = material("Piele groasă de turnătorie", "56392a", .62)
    binding = material("Tiv de piele cusut", "3a2a1e", .68)
    scorch = material("Pârlitură", "1f1712", .95)
    bronze = material("Stropi de bronz", "9a6c3b", .42, .65)
    patch = material("Petec de piele în semilună", "7c5537", .7)
    thread = material("Ață cerată", "c6a97a", .6)
    top, bottom, half = .135, -.41, .168

    def front(x, y, lift=0.0):
        z = body.outer((x, y, 0), (0, 0, 1))
        z = .25 if z is None else z
        return x, y, z + .0085 + lift

    def panel(u, v, lift=0.0):
        y = top + (bottom - top) * v
        w = half * (1 - .10 * v ** 3)
        x = -w + 2 * w * u
        sag = .0025 * sin(pi * u) * v
        return front(x, y, sag + lift)

    sheet = grid("Șorțul de piele", 22, 26, panel, leather)
    thickness(sheet, .004)
    border = ([panel(i / 22, 0, .0025) for i in range(23)] + [panel(1, j / 26, .0025) for j in range(1, 27)]
              + [panel(1 - i / 22, 1, .0025) for i in range(1, 23)] + [panel(0, 1 - j / 26, .0025) for j in range(1, 26)])
    cord("Tivul șorțului", border, .0034, binding, closed=True)

    # Baierele trec pe sub brațe și se înnoadă la spate.
    def waist(t):
        theta = -pi * .62 + pi * 1.24 * t
        theta = theta + pi
        direction = (sin(theta), 0, cos(theta))
        r = body.outer((0, top + .006, .04), direction) or .2
        return tuple(Vector((0, top + .006, .04)) + Vector(direction) * (r + .006))

    for side in (-1, 1):
        start = panel(0 if side < 0 else 1, 0, .002)
        ring = [waist(i / 20) for i in range(21)]
        ring = [p for p in ring if p[0] * side > .12]
        ring.sort(key=lambda p: -p[2])
        cord("Baieră", [start] + ring, .0032, binding)
    knot_center = waist(.5)
    bead("Nodul baierelor", knot_center, (.014, .010, .008), binding)
    for side in (-1, 1):
        x, y, z = knot_center
        cord("Capăt de baieră", [(x, y, z), (x + side * .012, y - .03, z - .004),
                                 (x + side * .016, y - .065, z - .006)], .0030, binding)

    # Gaura arsă, cârpită cu o semilună de piele mai deschisă și tighel des.
    cx, cy = .072, .02
    origin = Vector(front(cx, cy, .0042))
    frame = frame_on(origin, (0, 0, 1))
    crescent("Petecul în semilună", frame, .034, .031, .012, patch, .0022, turn=.5)
    for i in range(18):
        a = -pi * .78 + pi * 1.56 * i / 17
        r = .0365
        p = origin + frame[1] * (r * cos(a + .5)) + frame[2] * (r * sin(a + .5)) + frame[3] * .0045
        q = origin + frame[1] * ((r - .006) * cos(a + .5)) + frame[2] * ((r - .006) * sin(a + .5)) + frame[3] * .0048
        cord("Tighel de ață cerată", [tuple(p), tuple(q)], .0008, thread)

    # Pârlituri și picături de bronz unde cade metalul, mai dese spre tiv.
    seeds = [(-.11, -.30, .016), (-.06, -.36, .011), (.02, -.33, .019), (.10, -.38, .012),
             (-.13, -.17, .010), (.13, -.24, .014), (-.02, -.22, .009), (.06, -.15, .008)]
    for x, y, r in seeds:
        o = Vector(front(x, y, .0025))
        fr = frame_on(o, (0, 0, 1))
        pts = [tuple(o + fr[1] * (r * (1 + .25 * sin(5 * a + x * 40)) * cos(a))
                     + fr[2] * (r * .7 * (1 + .2 * cos(3 * a + y * 30)) * sin(a)))
               for a in [tau * k / 14 for k in range(14)]]
        blot = mesh("Pârlitură", pts + [tuple(o)], [(14, k, (k + 1) % 14) for k in range(14)], scorch, False)
        thickness(blot, .0008)
    drops = [(-.09, -.27), (-.085, -.29), (.04, -.31), (.05, -.345), (.115, -.33),
             (-.03, -.385), (-.14, -.35), (.09, -.21)]
    for i, (x, y) in enumerate(drops):
        p = front(x, y, .0028)
        s = .0045 + .002 * (i % 3)
        bead("Strop de bronz", p, (s, s * .8, .0022), bronze, 8)
    export("sort.glb")


# --- Lupta „bell”: Straja clopotului ------------------------------------------------

def bell_helm(rulers):
    """Buza turnată a coifului-clopot și gluga de dimie care acoperă ceafa. Fața spre +X."""
    head = Ruler(rulers / "bout_head.glb", {"head"})
    bronze = material("Bronz de clopot", "8e6337", .42, .7)
    bright = material("Muchie lustruită", "b98a52", .35, .75)
    felt = material("Dimie pentru gluga străjii", "2f2730")
    binding = material("Tiv răsucit din lână", "8b6c4c")
    burnt = material("Semilună arsă în piele", "211814", .9)
    # Coiful canonic: trunchi de con de la y .13 (raza .192) la y .31 (raza .10).

    def lip(u, v):
        theta = tau * u
        y = .113 + .046 * v
        flare = .214 - .022 * v + .005 * sin(pi * v)
        return flare * cos(theta), y, flare * sin(theta)

    ring = grid("Buza coifului", 64, 5, lip, bronze, wrap=True)
    thickness(ring, .008)
    cord("Brâul buzei", [(.222 * cos(tau * i / 64), .118, .222 * sin(tau * i / 64)) for i in range(65)],
         .0055, bright, closed=True)
    cord("Al doilea brâu", [(.197 * cos(tau * i / 64), .168, .197 * sin(tau * i / 64)) for i in range(65)],
         .0035, bronze, closed=True)
    # Semiluna turnată în brâu, pe obrazul coifului dinspre +Z.
    theta = radians(62)
    origin = Vector((.205 * cos(theta), .139, .205 * sin(theta)))
    crescent("Semiluna din bronz", frame_on(origin, (cos(theta), .0, sin(theta))), .022, .020, .008,
             burnt, .0025, turn=1.2)

    # Gluga de dimie urmează masca de sub coif, de la buza clopotului până pe ceafă,
    # și lasă fața liberă spre +X, ca la gluga din Târg.
    centre = Vector((.03, .088, 0))
    theta0 = radians(62)

    def hood(u, v, lift=0.0):
        theta = theta0 + (tau - 2 * theta0) * u
        phi = radians(10) - radians(84) * v
        direction = (cos(theta) * cos(phi), sin(phi), sin(theta) * cos(phi))
        distance = head.outer(tuple(centre), direction) or .16
        back = max(0.0, -cos(theta))
        fold = .0045 * cos(9 * (theta - theta0)) * v ** 1.3
        offset = .012 + .010 * back * v + fold + .012 * max(0.0, v - .7) / .3 + lift
        p = centre + Vector(direction) * (distance + offset)
        return p.x, max(p.y, -.075), p.z

    def brim(u, v):
        x, y, z = hood(u, 0)
        theta = theta0 + (tau - 2 * theta0) * u
        r = .206 - .004 * v
        return (x + (r * cos(theta) - x) * v, y + (.118 - y) * v, z + (r * sin(theta) - z) * v)

    cloth = grid("Gluga străjii", 60, 16, hood, felt)
    thickness(cloth, .007)
    lip_band = grid("Gluga prinsă sub buză", 60, 3, brim, felt)
    thickness(lip_band, .006)
    hem = [hood(i / 60, 1, .003) for i in range(61)]
    cord("Tivul glugii", hem, .0048, binding)
    for u in (0, 1):
        cord("Marginea glugii", [hood(u, j / 16, .004) for j in range(17)], .0050, binding)
    export("coif.glb")


def bell_mantle(rulers):
    """Funia clopotului strânsă în bandulieră, cu un colac la șold. Fața luptei spre +X."""
    # Eșarfa canonică (chest__4) este o foaie lungă pe spate; funia urmează doar armura.
    chest = Ruler(rulers / "bout_chest.glb", {"chest"}, skip={"chest__4"})
    rope = material("Funie de cânepă", "a08a62", .95)
    dark = material("Fir de cânepă afumat", "6d5a3e", .95)
    wood = material("Mâner de lemn al funiei", "5a3d27", .6)
    binding = material("Legătură de sfoară", "3a2a1e", .8)
    # Pieptul canonic: y de la -.18 la .74, |z| ≤ .27, pauldroane la (-.06, .41, ±.306).

    def surface(y, z):
        x = chest.outer((0, y, z), (1, 0, 0))
        return .24 if x is None else x

    def sash(t):
        y = .615 - .515 * t
        z = .17 - .36 * t
        return surface(y, z) + .016, y, z

    path = [sash(i / 36) for i in range(37)]
    # Peste umăr funia urmează pieptul în arc, apoi coboară pe spate spre șoldul celălalt.
    top_y, top_z = path[0][1], path[0][2]
    # Peste umăr funia stă pe muchia armurii: raze de sus în jos pe linia z a funiei.
    back_x = chest.outer((0, top_y - .08, top_z), (-1, 0, 0)) or .2
    arc = []
    for i in range(1, 16):
        x = path[0][0] + (-back_x - .016 - path[0][0]) * i / 16
        y = chest.outer((x, 0, top_z), (0, 1, 0))
        if y is None:
            continue
        arc.append((x, min(y + .016, .705), top_z))
    back = []
    for i in range(1, 25):
        t = i / 24
        y = (arc[-1][1] if arc else top_y) - ((arc[-1][1] if arc else top_y) - .10) * t
        z = top_z - (top_z + .17) * t
        x = chest.outer((0, y, z), (-1, 0, 0))
        x = .2 if x is None else x
        back.append((-x - .016, y, z))
    full = back[::-1] + arc[::-1] + path

    def strands(points, radius, mats):
        tangent = [Vector(points[min(i + 1, len(points) - 1)]) - Vector(points[max(i - 1, 0)])
                   for i in range(len(points))]
        for k, mat in enumerate(mats):
            twist = []
            for i, p in enumerate(points):
                t = tangent[i].normalized()
                side = t.cross(Vector((1, 0, 0)))
                if side.length < .1:
                    side = t.cross(Vector((0, 1, 0)))
                side.normalize()
                up = t.cross(side).normalized()
                a = 1.3 * i + k * tau / 3
                twist.append(tuple(Vector(p) + (side * cos(a) + up * sin(a)) * radius * .55))
            cord("Toron de funie", twist, radius * .62, mat)

    strands(full, .012, (rope, rope, dark))
    # Colacul de la șold: trei ochiuri strânse cu sfoară, cu mânerul de lemn la capăt.
    ex, ey, ez = path[-1]
    for k in range(3):
        loop = []
        for i in range(25):
            a = tau * i / 24
            loop.append((ex + .010 + .006 * k + .012 * cos(a), ey - .058 + .056 * sin(a), ez - .020 + .036 * cos(a) + .004 * k))
        strands(loop, .010, (rope, dark, rope))
    cord("Legătura colacului", [(ex + .028, ey - .004 + .006 * cos(tau * i / 12), ez - .020 + .010 * sin(tau * i / 12))
                                for i in range(13)], .0035, binding, closed=True)
    bead("Mânerul funiei", (ex + .030, ey - .125, ez - .018), (.017, .034, .017), wood)
    export("umeri.glb")


def main():
    global OUT
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if len(args) < 2:
        raise SystemExit(__doc__)
    rulers, head = Path(args[0]), Path(args[1])
    if len(args) > 2:
        OUT = Path(args[2])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hood(rulers)
    yoke(rulers)
    shoulder(rulers)
    cuff(rulers / "court_elbow_l.glb", "elbow_l", "manseta.glb", -.180, -.282, (0, .006))
    cuff(rulers / "beyond_elbow_l.glb", "elbow_l", "manseta-taram.glb", -.180, -.282, (0, .008))
    cuff(rulers / "bout_elbow_l.glb", "elbow_l", "manseta-lupta.glb", -.10, -.31, (0, 0), 2.35, (0, 0, 1))
    headband(head)
    apron(rulers)
    bell_helm(rulers)
    bell_mantle(rulers)


if __name__ == "__main__":
    main()
