"""Modelele lui Lazăr, paznicul stăvilarului, pentru Blender 4.5 (modulul bpy).

python modele.py RIGLE VOINIC [ținta]
RIGLE este dosarul produs de rigla.gd (actorul canonic din Tărâm și Fighter-ul
„warden” de la stăvilar). VOINIC este art/voinic.glb, capul canonic al Fighter-ului.
Riglele servesc doar la potrivire și nu intră în exporturi. Toate coordonatele de
mai jos sunt în spațiul Godot al articulației (Y în sus); conversia spre Blender
este (x, -z, y), iar exportul glTF cu +Y Up le întoarce în Godot.
Geometria este originală și deterministă (fără zgomot aleator).
"""

from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE
# Antebrațul Fighter-ului este scalat pe Y cu lungimea osului (0,392 m).
BRACER_Y = .392


def blender(point):
    x, y, z = point
    return Vector((x, -z, y))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, roughness=.9, metal=0.0):
    def linear(channel):
        return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4

    rgb = tuple(linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    mat.use_backface_culling = False
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


def palette():
    return {
        "dimie": material("Dimie sură de strajă", "5f5b4b"),
        "uda": material("Dimie udă la tiv", "3d3b32", .95),
        "fasie": material("Fâșie de dimie", "6d6755"),
        "fasie_uda": material("Fâșie udată de apă", "4a4639", .95),
        "fir": material("Fir de cânepă", "8d7f5c"),
        "cositor": material("Nasture de cositor tocit", "8c8b83", .45, .65),
        "corn": material("Nasture de corn ros", "c2ae84", .55),
        "corn_ros": material("Marginea roasă a cornului", "6e5f43", .8),
        "petec": material("Petec de dimie mai nouă", "6f6a58"),
        "pasla": material("Pâslă de căciulă veche", "4a4540"),
        "toggle": material("Cep de corn", "9a8862", .6),
    }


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


def grid(name, columns, rows, point, mat, *, wrap=False):
    width = columns if wrap else columns + 1
    points = [point(i / columns, j / rows) for j in range(rows + 1) for i in range(width)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * width + i
            b = j * width + (i + 1) % width
            faces.append((a, b, b + width, a + width))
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
    data.resolution_u = 2
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for control, point in zip(spline.points, points, strict=True):
        control.co = (*blender(point), 1)
    spline.use_cyclic_u = closed
    data.use_fill_caps = True
    obj = bpy.data.objects.new(name, data)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def blob(name, centre, axes, mat, segments=12, rings=7, frame=None):
    """Elipsoid; axes în cadrul (t, b, n) dat sau în axele articulației."""
    t, b, n = frame or (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
    c = Vector(centre)
    points, faces = [], []
    for j in range(rings + 1):
        phi = pi * j / rings - pi / 2
        for i in range(segments):
            th = tau * i / segments
            local = (cos(phi) * cos(th) * axes[0], cos(phi) * sin(th) * axes[1], sin(phi) * axes[2])
            points.append(tuple(c + t * local[0] + b * local[1] + n * local[2]))
    for j in range(rings):
        for i in range(segments):
            a = j * segments + i
            b2 = j * segments + (i + 1) % segments
            faces.append((a, b2, b2 + segments, a + segments))
    return mesh(name, points, faces, mat)


def disc(name, centre, frame, radius, depth, mat, *, bite=0.0, segments=18, dome=0.0):
    """Nasture: prismă rotundă pe normală; bite scoate o margine roasă, dome bombează fața."""
    t, b, n = frame
    c = Vector(centre)
    ring = []
    for i in range(segments):
        a = tau * i / segments
        r = radius
        if bite:
            # O muşcătură neregulată în sfertul dinspre încheietură.
            gap = (a - 4.2 + pi) % tau - pi
            if abs(gap) < .85:
                r *= 1 - bite * (1 - (gap / .85) ** 2) * (.82 + .18 * cos(9 * a))
        ring.append((cos(a) * r, sin(a) * r))
    points = [tuple(c + t * x + b * y) for x, y in ring]
    points += [tuple(c + t * x + b * y + n * depth) for x, y in ring]
    points += [tuple(c), tuple(c + n * (depth + dome))]
    faces = []
    s = segments
    for i in range(s):
        j = (i + 1) % s
        faces.append((i, j, s + j, s + i))
        faces.append((2 * s, j, i))
        faces.append((s + i, s + j, 2 * s + 1))
    return mesh(name, points, faces, mat)


def load_points(path, owners, scale_y=1.0):
    """Puncte pe suprafața riglei în coordonate Godot, pentru grupurile cerute.

    Fețele mari ale plaselor low-poly sunt eșantionate la ~8 mm, nu doar vârfurile."""
    reset()
    bpy.ops.import_scene.gltf(filepath=str(path))
    points = []
    for obj in bpy.data.objects:
        if obj.type != "MESH" or not obj.data.vertices:
            continue
        if obj.name.split("__")[0] not in owners and obj.name not in owners:
            continue
        world = [obj.matrix_world @ v.co for v in obj.data.vertices]
        world = [Vector((w.x, w.z * scale_y, -w.y)) for w in world]
        points += world
        obj.data.calc_loop_triangles()
        for tri in obj.data.loop_triangles:
            a, b, c = (world[i] for i in tri.vertices)
            steps = min(int(max((a - b).length, (b - c).length, (c - a).length) / .008), 40)
            for i in range(1, steps):
                for j in range(0, steps - i):
                    u, v = i / steps, j / steps
                    points.append(a + (b - a) * u + (c - a) * v)
    reset()
    return points


class Envelope:
    """Raza maximă a corpului în jurul unei axe verticale, pe unghi și înălțime.

    unghiul 0 privește spre `front` (+Z pentru Folk, +X pentru Fighter)."""

    def __init__(self, points, centre, y0, y1, rows=28, columns=72, front="z"):
        self.cx, self.cz = centre
        self.y0, self.y1, self.rows, self.columns = y0, y1, rows, columns
        self.front = front
        cells = [[0.0] * columns for _ in range(rows + 1)]
        step = (y1 - y0) / rows
        for p in points:
            j = round((p.y - y0) / step)
            if not 0 <= j <= rows:
                continue
            dx, dz = p.x - self.cx, p.z - self.cz
            a = atan2(dx, dz) if front == "z" else atan2(dz, dx)
            i = round(a / tau * columns) % columns
            cells[j][i] = max(cells[j][i], sqrt(dx * dx + dz * dz))
        for row in cells:
            known = [i for i, v in enumerate(row) if v > 0]
            if not known:
                continue
            for i in range(columns):
                if row[i] > 0:
                    continue
                before = max((k for k in known if k < i), default=known[-1] - columns)
                after = min((k for k in known if k > i), default=known[0] + columns)
                f = (i - before) / (after - before)
                row[i] = row[before % columns] * (1 - f) + row[after % columns] * f
        filled = [j for j, row in enumerate(cells) if max(row) > 0]
        for j in range(rows + 1):
            if max(cells[j]) == 0:
                near = min(filled, key=lambda k: abs(k - j))
                cells[j] = list(cells[near])
        # Dilatare și netezire: stofa nu intră în adâncituri mici.
        for _ in range(2):
            cells = [[max(row[(i - 1) % columns], row[i], row[(i + 1) % columns]) for i in range(columns)]
                     for row in cells]
        for _ in range(3):
            cells = [[.25 * row[(i - 1) % columns] + .5 * row[i] + .25 * row[(i + 1) % columns]
                      for i in range(columns)] for row in cells]
            cells = [[.25 * cells[max(j - 1, 0)][i] + .5 * cells[j][i] + .25 * cells[min(j + 1, rows)][i]
                      for i in range(columns)] for j in range(rows + 1)]
        self.cells = cells

    def radius(self, angle, y):
        f = (y - self.y0) / (self.y1 - self.y0) * self.rows
        f = min(max(f, 0), self.rows)
        j0 = min(int(f), self.rows - 1)
        fy = f - j0
        g = (angle / tau * self.columns) % self.columns
        i0 = int(g) % self.columns
        fx = g - int(g)
        i1 = (i0 + 1) % self.columns
        top = self.cells[j0][i0] * (1 - fx) + self.cells[j0][i1] * fx
        low = self.cells[j0 + 1][i0] * (1 - fx) + self.cells[j0 + 1][i1] * fx
        return top * (1 - fy) + low * fy

    def direction(self, angle):
        if self.front == "z":
            return Vector((sin(angle), 0, cos(angle)))
        return Vector((cos(angle), 0, sin(angle)))

    def at(self, angle, y, r):
        d = self.direction(angle)
        return Vector((self.cx + d.x * r, y, self.cz + d.z * r))

    def drape(self, angle, top, y, samples=10):
        """Raza maximă de la guler până la rândul curent: pânza cade, nu se lipește."""
        return max(self.radius(angle, top + (y - top) * k / samples) for k in range(samples + 1))


def frame_on(env, angle, y):
    n = env.direction(angle)
    b = Vector((0, 1, 0))
    t = b.cross(n).normalized()
    return t, b, n


def convert_curves():
    for obj in list(bpy.context.scene.objects):
        if obj.type == "CURVE":
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.convert(target="MESH")


def export(filename, scale_y=1.0):
    convert_curves()
    by_material = {}
    for obj in bpy.context.scene.objects:
        by_material.setdefault(obj.data.materials[0].name, []).append(obj)
    for name, objects in by_material.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        objects[0].name = name
        if scale_y != 1.0:
            objects[0].scale = (1, 1, scale_y)  # Blender Z = Godot Y
    bpy.ops.export_scene.gltf(filepath=str(OUT / filename), export_format="GLB",
                              export_yup=True, export_animations=False, export_skins=False,
                              export_cameras=False, export_lights=False, export_apply=True)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects for p in o.data.polygons)
    print(f"Exportat {filename}: {tris} triunghiuri")
    reset()


# --- Piese comune ----------------------------------------------------------------

def wrap_band(env, mats, y_low, y_high, offset, knot_angle, *, tilt=None, tails=(.12, .09)):
    """Fâșie de dimie înfășurată de două ori peste banda căciulii, cu nod la ceafă.

    Acoperă banda și insigna, deci nicio margine aurie nu rămâne la vedere."""
    tilt = tilt or (lambda angle: 0.0)
    rows = 6

    def point(u, v, lift=0.0):
        angle = u * tau
        y = y_low + (y_high - y_low) * v + tilt(angle)
        # Două spire: muchia celei de-a doua spire urcă oblic pe jumătate de tur.
        ridge = .0022 * max(0.0, sin(pi * ((v * 2 + u * 1.0) % 1.0)))
        r = max(env.radius(angle, y), env.radius(angle, y - .01), env.radius(angle, y + .01))
        return tuple(env.at(angle, y, r + offset + ridge + lift))

    band = grid("Fâșia înfășurată", 64, rows, point, mats["fasie"], wrap=True)
    thickness(band, .004)
    # Linia de apă: partea de jos a fâșiei e mai întunecată, a stat udă.
    wet = grid("Dunga udă a fâșiei", 64, 1,
               lambda u, v: point(u, .0 + v * .3, .0021), mats["fasie_uda"], wrap=True)
    thickness(wet, .002)
    yk = y_low + (y_high - y_low) * .5 + tilt(knot_angle)
    rk = env.radius(knot_angle, yk) + offset
    t, b, n = frame_on(env, knot_angle, yk)
    knot = env.at(knot_angle, yk, rk + .012)
    blob("Nodul fâșiei", knot, (.020, .017, .013), mats["fasie"], frame=(t, b, n))
    blob("Bucla nodului", knot + t * .018 + b * .004, (.012, .010, .008), mats["fasie"], frame=(t, b, n))
    for k, (drop, side) in enumerate(zip(tails, (-1, 1))):
        def tail(u, v, k=k, drop=drop, side=side):
            # u: lățime, v: lungime. Capătul se lărgește puțin și e destrămat.
            width = .013 + .004 * v
            fray = .006 * v ** 6 * (1 if int(u * 6) % 2 else -.2)
            along = b * (-(drop + fray) * v) + t * (side * (.006 + .014 * v))
            out = n * (.004 + .010 * v)
            return tuple(knot + along + out + t * ((u - .5) * 2 * width))
        ribbon = grid(f"Capătul fâșiei {k}", 6, 8, tail, mats["fasie"])
        thickness(ribbon, .003)
        cord(f"Fir destrămat {k}", [tail(.3, 1.0), tuple(Vector(tail(.3, 1.0)) - b * .012 + t * side * .003)],
             .0011, mats["fir"])
        cord(f"Fir destrămat {k}b", [tail(.75, 1.0), tuple(Vector(tail(.75, 1.0)) - b * .009 - t * side * .002)],
             .0011, mats["fir"])


def button_row(env, mats, angle, ys, radius, offset, gnawed_index, scale=1.0):
    """Nasturi pe manșetă. Unul singur e de corn, ros, pus în locul celui de strajă."""
    for k, y in enumerate(ys):
        r = env.radius(angle, y) + offset
        t, b, n = frame_on(env, angle, y)
        c = env.at(angle, y, r)
        if k == gnawed_index:
            # Corn deschis, plat, cu o margine roasă și miezul tocit mai închis.
            disc("Nasturele de corn", c, (t, b, n), radius * 1.28 * scale, .0030 * scale, mats["corn"],
                 bite=.42, segments=24)
            disc("Muchia roasă", c + n * .0024 * scale, (t, b, n), radius * .72 * scale, .0010 * scale,
                 mats["corn_ros"], bite=.30, segments=16)
            for s in (-1, 1):
                hole = c + n * (.0036 * scale) + t * (s * .0021 * scale)
                cord(f"Fir prin gaura {s}", [tuple(hole - b * .0018 * scale), tuple(hole + b * .0018 * scale)],
                     .0008 * scale, mats["fir"])
        else:
            blob(f"Nasture de cositor {k}", c + n * .0008 * scale, (radius * scale, radius * scale, .0030 * scale),
                 mats["cositor"], segments=14, rings=6, frame=(t, b, n))
        # Bara de fir a butonierei, pe marginea clapei.
        start = c - t * (radius * 1.7 * scale) + n * .0006 * scale
        cord(f"Butonieră {k}", [tuple(start), tuple(start - t * radius * 1.3 * scale)], .0012 * scale, mats["fir"])


def cuff(env, mats, y_low, y_high, offset, opening, *, buttons=None, scale=1.0):
    """Manșetă strânsă de dimie peste capătul mânecii, cu clapă încheiată pe partea nasturilor."""

    def radius(angle, y):
        return max(env.radius(angle, y), env.radius(angle, y + .008)) + offset

    def point(u, v, lift=0.0):
        angle = opening + u * tau
        y = y_low + (y_high - y_low) * v
        squeeze = .0012 * scale * sin(pi * v)
        return tuple(env.at(angle, y, radius(angle, y) + squeeze + lift))

    band = grid("Manșeta strânsă", 40, 6, point, mats["dimie"], wrap=True)
    thickness(band, .0035 * scale)
    wet = grid("Tivul ud al manșetei", 40, 1, lambda u, v: point(u, v * .2, .0012 * scale), mats["uda"],
               wrap=True)
    thickness(wet, .0035 * scale)
    # Clapa peste despicătură: o fâșie dublă, puțin ridicată, pe care stau nasturii.
    flap = grid("Clapa manșetei", 3, 6, lambda u, v: point((u - .5) * .085, .04 + v * .92, .0032 * scale),
                mats["dimie"])
    thickness(flap, .0028 * scale)
    cord("Muchia clapei", [point(-.043, .04 + .92 * k / 8, .0048 * scale) for k in range(9)], .0009 * scale,
         mats["fir"])
    # Tivul de sus, întors, cusut cu fir de cânepă.
    cord("Cusătura de sus", [point(i / 30, .9, .0018 * scale) for i in range(31)], .0009 * scale,
         mats["fir"], closed=True)
    if buttons:
        ys, gnawed = buttons
        button_row(env, mats, opening, ys, .0078, offset + .0062 * scale, gnawed, scale)


def capelet(env, mats, top, hem, collar_offset, gap, front_angle=0.0, *, folds=9, patch=True,
            toggle_y=None, flare=.02):
    """Pelerină scurtă de dimie: cade de la guler peste umeri, tivul e îmbibat de apă."""
    span = tau - 2 * gap
    rows = 14

    def point(u, v, extra=0.0):
        angle = front_angle + gap + u * span
        y_hem = hem(angle)
        y = top + (y_hem - top) * v
        r = env.drape(angle, top, y) + collar_offset
        r += flare * v * v + .006 * v * sin(folds * angle + .7) + extra
        return tuple(env.at(angle, y, r))

    body = grid("Pelerina de dimie", 72, rows, point, mats["dimie"])
    thickness(body, .006)
    wet = grid("Tivul îmbibat de apă", 72, 2,
               lambda u, v: point(u, .84 + .16 * v, .0035), mats["uda"])
    thickness(wet, .004)
    # Gulerul răsfrânt: o bandă dublă în jurul gâtului.
    collar = grid("Gulerul răsfrânt", 72, 2, lambda u, v: point(u, v * .12, .006), mats["dimie"])
    thickness(collar, .005)
    cord("Tivul gulerului", [point(i / 60, .12, .009) for i in range(61)], .0016, mats["fir"])
    cord("Cusătura tivului", [point(i / 60, .83, .0045) for i in range(61)], .0011, mats["fir"])
    # Cep de corn și bucla de șnur la gât; pelerina rămâne desfăcută dedesubt.
    ty = toggle_y if toggle_y is not None else top + (hem(front_angle) - top) * .2
    left = front_angle + gap + .03
    right = front_angle - gap - .03
    t, b, n = frame_on(env, left, ty)
    peg = env.at(left, ty, env.drape(left, top, ty) + collar_offset + .012)
    blob("Cep de corn", peg, (.016, .0045, .0045), mats["toggle"], segments=10, rings=5,
         frame=(Vector((0, 1, 0)).cross(n).normalized() * -1, b, n))
    hook = env.at(right, ty, env.drape(right, top, ty) + collar_offset + .010)
    cord("Bucla de șnur", [tuple(hook), tuple(hook.lerp(peg, .55) + n * .006 + b * .006),
                           tuple(peg - b * .002)], .0016, mats["fir"])
    if patch:
        # Petec mai nou pe spate, prins cu împunsături mari, unde bate ploaia pe umăr.
        pa, pv = front_angle + pi + .55, .45

        def patch_point(u, v):
            return point(u * .085 + (pa - front_angle - gap) / span - .04, pv - .12 + v * .24, .0055)

        p = grid("Petec pe umăr", 4, 4, patch_point, mats["petec"])
        thickness(p, .003)
        edge = [Vector(patch_point(0, 0)), Vector(patch_point(1, 0)), Vector(patch_point(1, 1)),
                Vector(patch_point(0, 1))]
        middle = sum(edge, Vector()) / 4
        for i in range(4):
            a, c = edge[i], edge[(i + 1) % 4]
            for k in range(4):
                m = a.lerp(c, (k + .5) / 4)
                across = (middle - m).normalized() * .0045
                cord(f"Împunsătură petec {i}{k}", [tuple(m + across), tuple(m - across * .6)], .0008, mats["fir"])


# --- Tărâmul: Lazăr la stăvilar (rig Folk) ------------------------------------------

def folk_head(rulers):
    pts = load_points(rulers / "beyond_head.glb", {"head__11", "head__12", "head__13", "head__16"})
    env = Envelope(pts, (0.0, -.004), .15, .27, rows=12)
    mats = palette()
    wrap_band(env, mats, .171, .25, .004, pi, tails=(.11, .085))
    export("legatura.glb")


def folk_torso(rulers):
    owners = {"torso", "upper_l", "upper_r"}
    pts = [p for p in load_points(rulers / "beyond_torso.glb", owners) if p.y > .36]
    env = Envelope(pts, (0.0, -.005), .36, .70, rows=24)
    for y in (.66, .62, .58, .54, .50):
        print(f"  pelerină y={y:.2f} față={env.radius(0, y):.3f} umăr={env.radius(pi / 2, y):.3f} "
              f"spate={env.radius(pi, y):.3f}")
    mats = palette()

    def hem(angle):
        side = abs(sin(angle))
        back = (1 - cos(angle)) / 2
        return .505 - .03 * side - .035 * back

    capelet(env, mats, .665, hem, .012, .30, folds=11)
    export("pelerina.glb")


def folk_cuff(rulers, socket, filename, buttons):
    pts = [p for p in load_points(rulers / f"beyond_{socket}.glb", {socket}) if -.31 < p.y < -.12]
    xs = [p.x for p in pts if -.29 < p.y < -.16]
    zs = [p.z for p in pts if -.29 < p.y < -.16]
    centre = ((min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2)
    env = Envelope(pts, centre, -.31, -.12, rows=19, columns=48)
    print(f"  {socket}: centru {centre[0]:+.3f},{centre[1]:+.3f}, rază {env.radius(0, -.22):.3f}")
    mats = palette()
    # Despicătura și nasturii pe partea din afară-față a antebrațului.
    out = {"elbow_l": atan2(-.73, .69), "elbow_r": atan2(.72, .55)}[socket]
    cuff(env, mats, -.292, -.182, .0032, out,
         buttons=((-.203, -.233, -.263), 2) if buttons == "ros" else ((-.203, -.233, -.263), None))
    export(filename)


# --- Lupta de la stăvilar: Paznicul (rig Fighter, capul privește spre +X) -------------

def bout_head(voinic):
    pts = load_points(voinic, {"Voinic"})
    env = Envelope(pts, (-.03, 0.0), -.24, .30, rows=36, columns=72, front="x")
    mats = palette()

    def base(angle):
        return .100 - .060 * (1 - cos(angle)) / 2

    crown, top_y, rows = .255, .40, 16

    def body(angle, y):
        # Raza capului canonic (cu căciula și pana lui) plus grosimea pâslei.
        return max(env.radius(angle, y), env.radius(angle, y + .015), env.radius(angle, y - .01)) + .013

    # Peretele căciulii e drept: raza maximă pe toată înălțimea, netezită pe unghi,
    # ca pâsla să acopere căciula și pana voinicului fără cocoașe.
    columns = 64
    wall_r = [max(body(i / columns * tau, base(i / columns * tau) + (crown - base(i / columns * tau)) * k / 12)
                  for k in range(13)) for i in range(columns)]
    for _ in range(3):
        wall_r = [max(wall_r[(i - 1) % columns], wall_r[i], wall_r[(i + 1) % columns]) for i in range(columns)]
    for _ in range(6):
        wall_r = [.25 * wall_r[(i - 1) % columns] + .5 * wall_r[i] + .25 * wall_r[(i + 1) % columns]
                  for i in range(columns)]

    def radius_at(angle):
        g = (angle / tau * columns) % columns
        i = int(g) % columns
        f = g - int(g)
        return wall_r[i] * (1 - f) + wall_r[(i + 1) % columns] * f

    def wall(u, v):
        angle = u * tau
        y0 = base(angle)
        if v <= .55:
            y = y0 + (crown - y0) * v / .55
            r = radius_at(angle) * (1 - .03 * v)
        else:
            w = (v - .55) / .45
            y = crown + (top_y - crown) * sin(w * pi / 2)
            r = radius_at(angle) * (1 - .03 * .55) * cos(w * pi / 2 * .92)
        # Vârful pâslei vechi se lasă spre ceafă.
        slump = Vector((-.07 * max(0.0, v - .5) ** 2, 0, 0))
        return tuple(env.at(angle, y, r) + slump)

    cap = grid("Căciula de pâslă", 64, rows, wall, mats["pasla"], wrap=True)
    thickness(cap, .006)
    ring = [Vector(wall(i / 64, 1.0)) for i in range(64)]
    centre = sum(ring, Vector()) / 64 + Vector((0, .008, 0))
    lid = mesh("Fundul căciulii", [*map(tuple, ring), tuple(centre)], [(i, (i + 1) % 64, 64) for i in range(64)],
               mats["pasla"])
    thickness(lid, .006)
    # Cută de pâslă ruptă și cârpită pe creștet, spre ceafă.
    cord("Cusătura de pe creștet", [wall(.42 + k * .016, .88) for k in range(9)], .0016, mats["fir"])
    # Apărătoarea de ceafă: pâslă care coboară peste părul canonic, lăsând fața liberă.
    edge = 1.25  # marginea dinspre față, ~72° de la nas

    def flap(u, v):
        angle = edge + u * (tau - 2 * edge)
        y0 = base(angle) + .012
        low = -.165 + .09 * max(0.0, cos(angle) + .32)
        y = y0 + (low - y0) * v
        r_top = body(angle, y0)
        r = max(env.radius(angle, y), env.radius(angle, y + .02), .82 * r_top) + .012 + .008 * v * v
        return tuple(env.at(angle, y, r))

    neck = grid("Apărătoarea de ceafă", 40, 10, flap, mats["dimie"])
    thickness(neck, .005)
    wet = grid("Tivul ud al apărătorii", 40, 1, lambda u, v: flap(u, .86 + .14 * v), mats["uda"])
    thickness(wet, .0055)
    cord("Cusătura apărătorii", [flap(i / 40, .80) for i in range(41)], .0011, mats["fir"])
    # Aceeași fâșie înnodată la ceafă ca la actorul din Tărâm, peste marginea căciulii.
    shell = [Vector(wall(i / 64, k / rows)) for i in range(64) for k in range(rows + 1)]
    env_cap = Envelope(shell, (-.03, 0.0), .0, .42, rows=28, columns=64, front="x")
    wrap_band(env_cap, mats, .0, .05, .002, pi, tilt=lambda a: base(a) + .006, tails=(.10, .075))
    export("caciula-lupta.glb")


def bout_chest(rulers):
    pts = load_points(rulers / "bout_chest.glb", {"chest__2"})
    env = Envelope(pts, (0.0, 0.0), .40, .76, rows=24, front="x")
    for y in (.74, .70, .66, .62, .58):
        print(f"  lupta y={y:.2f} față={env.radius(0, y):.3f} umăr={env.radius(pi / 2, y):.3f} "
              f"spate={env.radius(pi, y):.3f}")
    mats = palette()

    def hem(angle):
        side = abs(sin(angle))
        back = (1 - cos(angle)) / 2
        return .455 + .045 * side - .025 * back

    capelet(env, mats, .735, hem, .012, .32, folds=10, patch=True)
    export("pelerina-lupta.glb")


def bout_cuff(rulers):
    pts = load_points(rulers / "bout_elbow_l.glb", {"elbow_l"}, scale_y=BRACER_Y)
    # Coordonate metrice pe Y; exportul împarte la lungimea osului.
    env = Envelope([p for p in pts if p.y < 0], (0.0, 0.0), -.215, -.02, rows=20, columns=48)
    print(f"  antebraț lupta: rază {env.radius(0, -.15):.3f} la -0,15 m, {env.radius(0, -.19):.3f} la -0,19 m")
    mats = palette()
    cuff(env, mats, -.192, -.100, .004, atan2(.1, 1.0), buttons=((-.118, -.146, -.174), 2), scale=1.25)
    export("manseta-lupta.glb", scale_y=1 / BRACER_Y)


def main():
    global OUT
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    rulers, voinic = Path(args[0]), Path(args[1])
    if len(args) > 2:
        OUT = Path(args[2])
    reset()
    folk_head(rulers)
    folk_torso(rulers)
    folk_cuff(rulers, "elbow_l", "manseta-nasture.glb", "ros")
    folk_cuff(rulers, "elbow_r", "manseta.glb", "cositor")
    bout_head(voinic)
    bout_chest(rulers)
    bout_cuff(rulers)


if __name__ == "__main__":
    main()
