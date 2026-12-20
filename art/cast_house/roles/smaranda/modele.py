"""Piesele Smarandei, olărița din Tărâm, pentru Blender 4.5 (modulul bpy).

python modele.py RIGLE [ținta]
RIGLE este dosarul produs de rigla.gd: plasele actorului canonic „Smaranda” în
spațiul fiecărei articulații. Ele servesc doar la potrivire și nu intră în exporturi.
Coordonatele de mai jos sunt în spațiul Godot al articulației (Y în sus, fața spre +Z).
Conversia spre Blender este (x, -z, y); exportul glTF cu +Y Up le întoarce în Godot.
Geometria este originală și deterministă (Random cu sămânță fixă).
"""

from math import atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

RULERS = Path(sys.argv[1])
OUT = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).resolve().parent


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def rgb(code, light=1.0):
    return tuple(min(1, linear(int(code[i:i + 2], 16) / 255) * light) for i in (0, 2, 4))


def encode(c):
    # Godot citește culoarea din vârfuri ca sRGB; amestecul se face liniar, apoi se codează.
    c = min(max(c, 0), 1)
    return c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055


def material(name, code, roughness=.9, cloth=False):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    mat["code"] = code
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb(code), 1)
    shader.inputs["Roughness"].default_value = roughness
    if cloth:
        # Țesătura: culoarea vine din vârfuri, cu firul și uzura desenate în cod.
        paint = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Pânză"
        mat.node_tree.links.new(paint.outputs["Color"], shader.inputs["Base Color"])
    return mat


def mesh(name, points, faces, mat, paint=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(p[0], -p[2], p[1]) for p in points], [], faces)
    data.update()
    data.materials.append(mat)
    for polygon in data.polygons:
        polygon.use_smooth = True
    colors = data.color_attributes.new(name="Pânză", type="FLOAT_COLOR", domain="POINT")
    for color, p in zip(colors.data, points):
        value = paint(p) if paint else rgb(mat["code"])
        color.color = (*(encode(c) for c in value), 1)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def grid(name, columns, rows, point, mat, paint=None, depth=0.0, wrap=False):
    width = columns if wrap else columns + 1
    points = [tuple(point(i / columns, j / rows)) for j in range(rows + 1) for i in range(width)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * width + i
            b = j * width + (i + 1) % width
            faces.append((a, b, b + width, a + width))
    obj = mesh(name, points, faces, mat, paint)
    if depth:
        mod = obj.modifiers.new("Grosimea stofei", "SOLIDIFY")
        mod.thickness = depth
        mod.offset = 0
    return obj


def cord(name, path, radius, mat, taper=0.0, sides=6, closed=False):
    pts = [Vector(p) for p in path]
    count = len(pts)
    vertices = []
    for i, c in enumerate(pts):
        if closed:
            t = (pts[(i + 1) % count] - pts[i - 1]).normalized()
        else:
            t = (pts[min(i + 1, count - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(Vector((0, 1, 0)))
        if a.length < .05:
            a = t.cross(Vector((1, 0, 0)))
        a.normalize()
        n = t.cross(a)
        r = radius * (1 - taper * abs(2 * i / max(count - 1, 1) - 1) ** 2)
        for j in range(sides):
            w = j * tau / sides
            vertices.append(c + r * (cos(w) * a + sin(w) * n))
    segments = count if closed else count - 1
    faces = [(i * sides + j, i * sides + (j + 1) % sides,
              ((i + 1) % count) * sides + (j + 1) % sides, ((i + 1) % count) * sides + j)
             for i in range(segments) for j in range(sides)]
    if not closed:
        faces += [tuple(reversed(range(sides))), tuple(range((count - 1) * sides, count * sides))]
    return mesh(name, [tuple(v) for v in vertices], faces, mat)


def blob(name, centre, axes, mat, frame=None, segments=12, rings=7):
    t, b, n = frame or (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
    c = Vector(centre)
    points, faces = [], []
    for j in range(rings + 1):
        phi = pi * j / rings - pi / 2
        for i in range(segments):
            th = tau * i / segments
            points.append(tuple(c + t * (cos(phi) * cos(th) * axes[0])
                                + b * (cos(phi) * sin(th) * axes[1]) + n * (sin(phi) * axes[2])))
    for j in range(rings):
        for i in range(segments):
            a = j * segments + i
            b2 = j * segments + (i + 1) % segments
            faces.append((a, b2, b2 + segments, a + segments))
    return mesh(name, points, faces, mat)


def load_points(path, keep):
    """Vârfurile și eșantioane pe fețele mari ale riglei, în coordonate Godot."""
    reset()
    bpy.ops.import_scene.gltf(filepath=str(path))
    points = []
    for obj in bpy.data.objects:
        if obj.type != "MESH" or not obj.data.vertices or not keep(obj.name):
            continue
        world = [obj.matrix_world @ v.co for v in obj.data.vertices]
        world = [Vector((w.x, w.z, -w.y)) for w in world]
        points += world
        obj.data.calc_loop_triangles()
        for tri in obj.data.loop_triangles:
            a, b, c = (world[i] for i in tri.vertices)
            steps = min(int(max((a - b).length, (b - c).length, (c - a).length) / .008), 30)
            for i in range(1, steps):
                for j in range(0, steps - i):
                    points.append(a + (b - a) * (i / steps) + (c - a) * (j / steps))
    reset()
    return points


class Envelope:
    """Raza maximă a corpului în jurul axei verticale, pe unghi (0 = +Z) și înălțime."""

    def __init__(self, points, centre, y0, y1, rows=30, columns=72):
        self.cx, self.cz = centre
        self.y0, self.y1, self.rows, self.columns = y0, y1, rows, columns
        cells = [[0.0] * columns for _ in range(rows + 1)]
        step = (y1 - y0) / rows
        for p in points:
            j = round((p.y - y0) / step)
            if not 0 <= j <= rows:
                continue
            dx, dz = p.x - self.cx, p.z - self.cz
            i = round(atan2(dx, dz) / tau * columns) % columns
            cells[j][i] = max(cells[j][i], sqrt(dx * dx + dz * dz))
        for row in cells:
            known = [i for i, v in enumerate(row) if v > 0]
            for i in range(columns):
                if not known or row[i] > 0:
                    continue
                before = max((k for k in known if k < i), default=known[-1] - columns)
                after = min((k for k in known if k > i), default=known[0] + columns)
                f = (i - before) / (after - before)
                row[i] = row[before % columns] * (1 - f) + row[after % columns] * f
        filled = [j for j, row in enumerate(cells) if max(row) > 0]
        for j in range(rows + 1):
            if max(cells[j]) == 0:
                cells[j] = list(cells[min(filled, key=lambda k: abs(k - j))])
        # Stofa nu intră în adâncituri mici: dilatare, apoi netezire.
        for _ in range(2):
            cells = [[max(r[(i - 1) % columns], r[i], r[(i + 1) % columns]) for i in range(columns)]
                     for r in cells]
            cells = [[max(cells[max(j - 1, 0)][i], cells[j][i], cells[min(j + 1, rows)][i])
                      for i in range(columns)] for j in range(rows + 1)]
        self.peaks = cells
        for _ in range(3):
            cells = [[.25 * r[(i - 1) % columns] + .5 * r[i] + .25 * r[(i + 1) % columns]
                      for i in range(columns)] for r in cells]
        self.cells = cells

    def peak(self, angle, y):
        """Raza dilatată, fără netezire: acoperă și vârfurile mici (mărgele, noduri)."""
        smooth, self.cells = self.cells, self.peaks
        try:
            return self.radius(angle, y)
        finally:
            self.cells = smooth

    def radius(self, angle, y):
        f = min(max((y - self.y0) / (self.y1 - self.y0) * self.rows, 0), self.rows)
        j0 = min(int(f), self.rows - 1)
        fy = f - j0
        g = (angle / tau * self.columns) % self.columns
        i0 = int(g) % self.columns
        i1 = (i0 + 1) % self.columns
        fx = g - int(g)
        top = self.cells[j0][i0] * (1 - fx) + self.cells[j0][i1] * fx
        low = self.cells[j0 + 1][i0] * (1 - fx) + self.cells[j0 + 1][i1] * fx
        return top * (1 - fy) + low * fy

    def drape(self, angle, top, y, samples=12):
        """Raza maximă de la brâu până la rândul curent: pânza cade, nu se lipește."""
        return max(self.radius(angle, top + (y - top) * k / samples) for k in range(samples + 1))

    def at(self, angle, y, r):
        return Vector((self.cx + sin(angle) * r, y, self.cz + cos(angle) * r))


def frame_at(angle):
    n = Vector((sin(angle), 0, cos(angle)))
    b = Vector((0, 1, 0))
    return b.cross(n).normalized(), b, n


def weave(code, seed=0.0):
    def paint(p):
        x, y, z = p
        tooth = .055 * sin(x * 410 + y * 150 + seed) * sin(z * 233 - y * 390)
        slub = .045 * sin(y * 61 + x * 23 + seed) + .03 * sin(x * 97 - z * 71)
        return rgb(code, .93 + tooth + slub)
    return paint


def export(name):
    for obj in list(bpy.context.scene.objects):
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.convert(target="MESH")
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB",
                              use_selection=True, export_yup=True, export_vertex_color="MATERIAL",
                              export_animations=False, export_skins=False, export_cameras=False,
                              export_lights=False, export_apply=True)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    print(f"Exportat {name}.glb: {tris} triunghiuri")
    reset()


def clay_patch(name, surface, u, v, size, rng, mat, stretch=(1.0, 1.0), lift=.0032, sides=11):
    """Pată de lut ca un evantai mic de puncte pe o suprafață parametrică (u, v)."""
    centre = Vector(surface(u, v))
    du = Vector(surface(u + .01, v)) - centre
    dv = Vector(surface(u, v + .01)) - centre
    normal = du.cross(dv).normalized()
    if normal.dot(Vector((centre.x, 0, centre.z))) < 0:
        normal = -normal
    t, b = du.normalized(), normal.cross(du.normalized())
    rim = []
    for k in range(sides):
        w = k * tau / sides
        r = size * (.62 + .38 * rng.random())
        rim.append(centre + normal * lift + r * (cos(w) * stretch[0] * t + sin(w) * stretch[1] * b))
    points = [tuple(centre + normal * (lift + size * .22))] + [tuple(p) for p in rim]
    faces = [(0, k + 1, (k + 1) % sides + 1) for k in range(sides)]
    return mesh(name, points, faces, mat)


def smear(name, surface, path_uv, width, mat, lift=.0032):
    """Dâră plată de lut pe o suprafață (u, v): urma unui deget, nu un bețișor."""
    rows = []
    count = len(path_uv)
    for i, (u, v) in enumerate(path_uv):
        centre = Vector(surface(u, v))
        du = Vector(surface(u + .01, v)) - centre
        dv = Vector(surface(u, v + .01)) - centre
        normal = du.cross(dv).normalized()
        if normal.dot(Vector((centre.x, 0, centre.z))) < 0:
            normal = -normal
        nxt = Vector(surface(*path_uv[min(i + 1, count - 1)])) - Vector(surface(*path_uv[max(i - 1, 0)]))
        side = nxt.cross(normal).normalized()
        w = width * sin(pi * (i + .5) / count) ** .5
        rows.append([tuple(centre + normal * lift + side * w * k) for k in (-1, 0, 1)])
    points = [p for row in rows for p in row]
    faces = [(i * 3 + k, i * 3 + k + 1, (i + 1) * 3 + k + 1, (i + 1) * 3 + k)
             for i in range(count - 1) for k in range(2)]
    return mesh(name, points, faces, mat)


# --- Capul: basma de lucru legată la ceafă -------------------------------------------

def head(rulers):
    pts = load_points(rulers / "beyond_head.glb", lambda n: n.startswith("head__"))
    env = Envelope(pts, (0, -.012), -.12, .30, rows=42, columns=96)
    linen = material("Cânepă de basma, spălată des", "8c7b68", cloth=True)
    hem = material("Tivul basmalei, răsucit", "6b5c4e")
    clay = material("Lut uscat, șters cu încheietura", "ad9c88", .97)
    hair = material("Păr închis, scăpat de sub basma", "4a3d39", .7)

    def centre(a):
        # Linia benzii: la frunte deasupra podoabei, coboară peste urechi spre ceafă.
        back = ((1 - cos(a)) / 2) ** 1.35
        return .228 - .154 * back

    def band(u, v):
        a = (u - .5) * tau
        half = .034 - .011 * ((1 - cos(a)) / 2)
        y = centre(a) + (v - .5) * 2 * half
        fold = .0014 * (1 + sin(9 * a + 2.2 * v)) * (1 - abs(2 * v - 1))
        # Mijlocul benzii trece peste podoabă, muchiile se strâng pe basma: pânză legată, nu bor.
        hug = env.radius(a, y) + .0022
        # Fruntea se mișcă cu sprâncenele (blend-shapes): muchia de jos păstrează rezervă.
        hug += .007 * max(0, cos(a)) ** 2 * (1 - v)
        over = max(env.radius(a, y + d) for d in (-.012, -.006, 0, .006, .012)) \
            + .0040 + .022 * max(0, cos(a)) ** 2 + fold
        lift = sin(pi * min(max(v, 0), 1)) ** .35
        return env.at(a, y, hug + (max(over, hug) - hug) * lift)

    grid("Banda de cânepă peste podoaba de sărbătoare", 120, 10, band, linen,
         weave("8c7b68"), .003, wrap=True)
    for v in (0.0, 1.0):
        cord("Muchie întoarsă", [band(i / 140, v) for i in range(140)], .0024, hem, closed=True)
    # Nodul plat la ceafă, peste pânza lungă, care o strânge ca într-un mănunchi.
    back = env.at(pi, centre(pi), env.radius(pi, centre(pi)) + .016)
    t, b, n = frame_at(pi)
    blob("Nod plat la ceafă", back, (.024, .017, .013), linen, (t, b, n))
    for side in (-1, 1):
        def tail(u, v, side=side):
            a = pi + side * (.10 + .14 * v)
            y = centre(pi) - .012 - .118 * v
            w = (u - .5) * (.022 + .016 * v)
            r = env.drape(a, centre(pi), y) + .012 + .004 * sin(pi * u)
            p = env.at(a, y, r)
            return p + Vector((cos(a), 0, -sin(a))) * w
        grid("Capăt scurt al basmalei", 6, 14, tail, linen, weave("82725f", 1.7), .003)
        cord("Tiv la capăt", [tail(i / 8, 1) for i in range(9)], .0019, hem)
    # Lutul de pe tâmpla dreaptă: încheietura trece peste bandă când își șterge fruntea.
    rng = Random(35)
    for k in range(2):
        v0 = .36 + .26 * k + .05 * rng.random()
        u0 = .600 + .012 * rng.random() + .01 * k
        smear("Lut șters pe bandă", band, [(u0 + (.05 - .015 * k) * q, v0 + .09 * q * (1 - q) - .05 * q)
              for q in (s / 8 for s in range(9))], .0048 - .0012 * k, clay, .0019)
    # Șuvițe scăpate la tâmpla stângă, departe de ochi (centrul ochilor la Y .13).
    for k in range(2):
        a = -.98 - .06 * k
        path = []
        for s in range(14):
            q = s / 13
            y = centre(a) - .028 - .062 * q
            path.append(env.at(a - .05 * q * q, y, env.radius(a, y) + .0026 + .0012 * k))
        cord("Șuviță scăpată", path, .0024, hair, .5)
    return env


# --- Șoldul: șorțul de cânepă groasă, pielița de netezit și coasta de lemn --------------

def hips(rulers):
    pts = load_points(rulers / "beyond_hips.glb",
                      lambda n: n.startswith(("hips__PleatedSkirt", "hips__Thigh", "torso__FittedTunic")))
    env = Envelope(pts, (0, .015), -.75, .10, rows=40, columns=96)
    hemp = material("Cânepă groasă de șorț", "7f735f", cloth=True)
    edge = material("Tivul ud al șorțului", "5f5546", .95)
    strap = material("Bârneț de lână", "5e4a3e")
    wet = material("Lut ud, cenușiu-ocru", "9a8672", .6)
    dry = material("Lut uscat, alburiu", "b7aa96", .97)
    leather = material("Pielița de netezit, udă", "6e5040", .45)
    wood = material("Coastă de lemn de păr", "94744f", .7)
    string = material("Sfoară de cânepă", "a08d6a")
    top = .012
    hem = -.505

    def apron(u, v):
        a = (2 * u - 1) * (1.18 - .06 * v)
        y = top + (hem - top) * v + .010 * sin(pi * u) * v * v
        fold = (.0055 * sin(11 * a + 1.3 * v) + .003 * cos(23 * a - 2 * v)) * v
        r = env.drape(a, top, y) + .010 + fold
        return env.at(a, y, r)

    def dirt(p):
        x, y, z = p
        base = weave("7f735f", .4)(p)
        # Poala udă și pătată de la roată, mai închisă spre tiv și în mijloc.
        lap = exp(-(x / .14) ** 2 - ((y + .26) / .17) ** 2)
        hemwet = exp(-((y - hem) / .05) ** 2)
        k = .30 * lap + .28 * hemwet
        clay = rgb("8a7a66")
        return tuple(c * (1 - k) + d * k for c, d in zip(base, clay))

    grid("Șorț de cânepă, purtat aproape de corp", 64, 44, apron, hemp, dirt, .0045)
    cord("Tiv dublu la poale", [apron(i / 70, .985) for i in range(71)], .0032, edge)
    for u in (0.0, 1.0):
        cord("Margine laterală", [apron(u, j / 40) for j in range(41)], .0026, edge)

    def belt(u, v):
        a = u * tau
        y = top + .016 + .046 * (v - .5)
        return env.at(a, y, max(env.radius(a, y + d) for d in (-.012, 0, .012)) + .006)

    grid("Bârneț înfășurat peste brâul de sărbătoare", 96, 4, belt, strap, weave("5e4a3e", 3.1), .004, wrap=True)
    knot = env.at(pi - .25, top + .010, env.radius(pi - .25, top) + .026)
    blob("Nodul bârnețului", knot, (.016, .012, .010), strap, frame_at(pi - .25))
    for k, swing in enumerate((-.03, .05)):
        path = [env.at(pi - .25 + swing * q, top - .085 * q, env.drape(pi - .25, top, top - .085 * q) + .024)
                for q in (s / 10 for s in range(11))]
        cord("Capăt de bârneț", path, .0045, strap, .3)

    # Lutul: stropi pe poală, scurgeri, apoi urmele degetelor șterse pe coapsa dreaptă.
    rng = Random(1690)
    for k in range(34):
        u = .5 + rng.gauss(0, .11)
        v = .45 + rng.gauss(0, .14)
        if not (.08 < u < .92 and .12 < v < .9):
            continue
        clay_patch("Strop de lut", apron, u, v, .004 + .008 * rng.random(), rng,
                   wet if rng.random() < .3 else dry)
    for k in range(5):
        u = .40 + .05 * k + .012 * rng.random()
        v0 = .38 + .2 * rng.random()
        smear("Scurgere de lut", apron, [(u + .004 * sin(q * 5), v0 + .13 * q) for q in (s / 8 for s in range(9))],
              .0045, wet)
    for finger in range(4):
        u = .68 + .024 * finger
        smear("Deget de lut șters", apron, [(u + .03 * q, .14 + .21 * q + .01 * finger) for q in (s / 9 for s in range(10))],
              .0055, dry)
    for finger in range(3):
        u = .24 - .022 * finger
        smear("Deget de lut șters", apron, [(u - .02 * q, .16 + .14 * q) for q in (s / 7 for s in range(8))],
              .0048, dry)

    # Pielița de netezit: o fâșie de piele udă, petrecută peste bârneț, pe dreapta.
    a0 = 1.02
    def skin(u, v):
        a = a0 + (u - .5) * .16
        if v < .3:
            # peste bârneț, în față
            y = top + .028 - .10 * v
            r = env.radius(a, top) + .028 + .004 * v
        else:
            y = top + .028 - .03 - .085 * (v - .3) / .7
            r = env.drape(a, top, y) + .022
        return env.at(a, y, r + .002 * sin(pi * u))
    grid("Pielița de netezit", 6, 12, skin, leather, None, .0025)
    # Coasta de lemn de olar, atârnată de o sfoară pe stânga.
    a1 = -1.08
    hook = env.at(a1, top, env.radius(a1, top) + .022)
    t, b, n = frame_at(a1)
    hang = hook + Vector((0, -.095, 0))
    rib_r = env.drape(a1, top, hang.y - .06) + .016
    hang = env.at(a1, hang.y, rib_r)
    cord("Sfoara coastei", [hook, hook.lerp(hang, .5) + n * .004, hang + Vector((0, .01, 0))], .0017, string)
    outline = []
    for k in range(18):
        w = k * tau / 18
        # Formă de rinichi: o margine dreaptă pentru buza vasului, una rotundă pentru pântec.
        r = .034 * (1 - .24 * max(0, sin(w)) ** 3)
        outline.append((cos(w) * r * 1.3, sin(w) * r * .85 - .03))
    for side in (-1, 1):
        face = [tuple(hang + t * x + b * y + n * (side * .0035)) for x, y in outline]
        mesh("Fața coastei", [tuple(hang + n * side * .0042 + b * -.026)] + face,
             [(0, k + 1, (k + 1) % 18 + 1) if side > 0 else (0, (k + 1) % 18 + 1, k + 1) for k in range(18)],
             wood)
    ring = [tuple(hang + t * x + b * y + n * (side * .0035)) for side in (-1, 1) for x, y in outline]
    mesh("Muchia coastei", ring, [(k, (k + 1) % 18, 18 + (k + 1) % 18, 18 + k) for k in range(18)], wood)
    clay_patch("Lut pe coastă", lambda u, v: hang + t * (.02 * (u - .5)) + b * (-.03 + .02 * (v - .5)) + n * .004,
               .5, .5, .007, rng, dry, lift=.0008)


# --- Antebrațele: mânecare de cânepă peste mâneca de sărbătoare ------------------------

def sleeve(rulers, side, seed):
    socket = f"elbow_{side}"
    pts = load_points(rulers / f"beyond_{socket}.glb", lambda n: n.startswith(socket + "__"))
    env = Envelope(pts, (0, .014), -.25, .03, rows=28, columns=64)
    hemp = material("Mânecar de cânepă", "85796a", cloth=True)
    roll = material("Pânză suflecată", "75695a")
    string = material("Sfoară legată sub cot", "a08d6a")
    wet = material("Lut ud pe mânecar", "9a8672", .6)
    dry = material("Lut uscat pe mânecar", "b7aa96", .97)
    y_top, y_low = -.012, -.226

    def shell(u, v):
        a = u * tau
        y = y_top + (y_low - y_top) * v
        r = max(env.radius(a, y + d) for d in (-.012, 0, .012)) + .0055
        r -= .010 * smooth(.7, 1, v) * (1 - .4 * sin(a * 6))  # strâns pe șnur la încheietură
        return env.at(a, y, r)

    def grime(p):
        base = weave("85796a", seed)(p)
        k = .35 * smooth(-.12, -.2, p[1])
        mix = rgb("9a8b78")
        return tuple(c * (1 - k) + d * k for c, d in zip(base, mix))

    grid("Mânecarul", 64, 22, shell, hemp, grime, .003, wrap=True)
    # Suflecătura de sus: un sul gros, legat cu sfoară; nodul spre exterior (+Z).
    sul = [env.at(i * tau / 64, y_top + .004, max(env.radius(i * tau / 64, y_top + d) for d in (-.01, 0, .01)) + .0105) for i in range(64)]
    cord("Sulul de pânză suflecată", sul, .0075, roll, closed=True, sides=8)
    tie = [env.at(i * tau / 64, y_top - .022, env.radius(i * tau / 64, y_top - .022) + .009) for i in range(64)]
    cord("Sfoara de sub cot", tie, .0018, string, closed=True)
    knot = env.at(0, y_top - .022, env.radius(0, y_top - .022) + .013)
    blob("Nod de sfoară", knot, (.006, .005, .004), string, frame_at(0))
    for k in (-1, 1):
        cord("Capăt de sfoară", [knot, knot + Vector((.006 * k, -.018, .003)), knot + Vector((.009 * k, -.034, .001))],
             .0014, string, .3)
    def outward(p, d):
        q = Vector(p)
        radial = Vector((q.x - env.cx, 0, q.z - env.cz)).normalized()
        return q + radial * d
    low = [outward(shell(i / 64, .985), .0022) for i in range(64)]
    cord("Șnurul de la încheietură", low, .0021, string, closed=True)
    rng = Random(seed)
    count = 26 if side == "r" else 14
    for k in range(count):
        v = 1 - abs(rng.gauss(0, .3))
        if v < .2:
            continue
        clay_patch("Lut pe mânecar", shell, rng.random(), min(v, .95), .004 + .006 * rng.random(), rng,
                   wet if rng.random() < .4 else dry, (1.0, 1.6), .0024)


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


if __name__ == "__main__":
    reset()
    head(RULERS)
    export("basma")
    hips(RULERS)
    export("sort")
    sleeve(RULERS, "l", 11)
    export("manecar_stang")
    sleeve(RULERS, "r", 29)
    export("manecar_drept")
