"""Modelele originale ale lui Toma, fierarul din Târg, pentru actorul din Tărâm.

Rulare: python-cu-bpy modele.py RIGLE CAP_FORGE
  RIGLE     dosarul cu toma_torso.glb și toma_elbow_r.glb exportate de rigla.gd
  CAP_FORGE godot/art/atelier/heads/forge.glb din instantaneul atelierului
Riglele servesc numai la proiecție; nu intră în exporturi. Coordonatele din cod
sunt Godot (x, y sus, z înainte), convertite la (x, -z, y) pentru glTF +Y Up.
"""
import sys
from math import cos, pi, radians, sin, tau
from pathlib import Path

import bpy
import bmesh  # noqa: E402  (bpy încarcă modulul)
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parent
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
RULERS, FORGE_HEAD = Path(ARGS[0]), Path(ARGS[1])


def to_b(p):
    return Vector((p[0], -p[2], p[1]))


def to_g(p):
    return Vector((p[0], p[2], -p[1]))


def begin():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def surface(path, names):
    """BVH în coordonate Godot pentru plasele numite dintr-un GLB."""
    begin()
    bpy.ops.import_scene.gltf(filepath=str(path))
    gathered = bmesh.new()
    for obj in bpy.data.objects:
        if obj.type == "MESH" and any(n in obj.name for n in names):
            part = bmesh.new()
            part.from_mesh(obj.data)
            part.transform(obj.matrix_world)
            for v in part.verts:
                v.co = to_g(v.co)
            temp = bpy.data.meshes.new("temp")
            part.to_mesh(temp)
            gathered.from_mesh(temp)
            part.free()
    tree = BVHTree.FromBMesh(gathered)
    gathered.free()
    return tree


def material(name, hex_rgb, roughness=.88):
    channels = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    color = [((c + .055) / 1.055) ** 2.4 if c > .04045 else c / 12.92 for c in channels]
    paint = bpy.data.materials.new(name)
    paint.use_nodes = True
    paint.diffuse_color = (*color, 1)
    shader = paint.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return paint


def mesh(name, points, faces, paint):
    data = bpy.data.meshes.new(name)
    data.from_pydata([to_b(p) for p in points], [], faces)
    data.materials.append(paint)
    for face in data.polygons:
        face.use_smooth = True
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def tube(name, centers, radii, paint, n=8, up=None):
    """Tub închis de-a lungul unei curbe; raza: număr, (ru, rv) sau listă pe inele."""
    centers = [Vector(c) for c in centers]
    points = []
    for j, c in enumerate(centers):
        axis = (centers[min(j + 1, len(centers) - 1)] - centers[max(j - 1, 0)]).normalized()
        guide = Vector(up) if up else (Vector((0, 1, 0)) if abs(axis.y) < .8 else Vector((1, 0, 0)))
        u = axis.cross(guide).normalized()
        v = axis.cross(u)
        r = radii[j] if isinstance(radii, list) else radii
        ru, rv = r if isinstance(r, tuple) else (r, r)
        for i in range(n):
            a = tau * i / n
            points.append(c + u * (ru * cos(a)) + v * (rv * sin(a)))
    faces = [tuple(reversed(range(n)))]
    for j in range(len(centers) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(range(len(points) - n, len(points))))
    return mesh(name, points, faces, paint)


def sheet(name, grid, normals, thick, paint):
    """Foaie cu grosime: grid[j][i] puncte de față, normals la fel; dos și cant."""
    rows, cols = len(grid), len(grid[0])
    front = [Vector(p) for row in grid for p in row]
    back = [Vector(p) - Vector(nr) * thick for row_p, row_n in zip(grid, normals)
            for p, nr in zip(row_p, row_n)]
    points = front + back
    count = len(front)
    faces = []
    for j in range(rows - 1):
        for i in range(cols - 1):
            a = j * cols + i
            f = (a, a + 1, a + cols + 1, a + cols)
            faces.append(f)
            faces.append(tuple(k + count for k in reversed(f)))
    ring = [i for i in range(cols)] + [j * cols + cols - 1 for j in range(1, rows)]
    ring += [(rows - 1) * cols + i for i in range(cols - 2, -1, -1)]
    ring += [j * cols for j in range(rows - 2, 0, -1)]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        faces.append((a, b, b + count, a + count))
    return mesh(name, points, faces, paint)


def save(name):
    objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    objects[0].name = name.capitalize()
    bpy.ops.export_scene.gltf(filepath=str(ROOT / (name + ".glb")), export_format="GLB",
                              export_apply=True, export_animations=False, export_yup=True)


def keep_only(made):
    for o in list(bpy.context.scene.objects):
        if o not in made:
            bpy.data.objects.remove(o, do_unlink=True)


# ---------------------------------------------------------------- capul
def scufie():
    """Scufie de pâslă împinsă spre ceafă, cu marginea răsfrântă și un petec cârpit."""
    tree = surface(FORGE_HEAD, ["Hair", "SculptedHead"])
    before = set(bpy.data.objects)
    felt = material("Pâslă afumată", "3e3732")
    rim = material("Margine răsfrântă", "4d443c")
    patch = material("Petec de pâslă nouă", "5f5446")
    thread = material("Ață de cânepă", "bfb299")
    singe = material("Pârlitură", "1d1714")
    center = Vector((0, .12, -.012))

    def radius(el, az):
        d = Vector((sin(az) * cos(el), sin(el), cos(az) * cos(el)))
        hit = tree.ray_cast(center + d * .5, -d)
        r = (hit[0] - center).length if hit[0] else .16
        return d, r

    def edge(az):
        front = ((1 + cos(az)) / 2) ** 1.4
        return radians(5 + 41 * front)

    cols, rows = 48, 12
    grid, norms = [], []
    for j in range(rows):
        row_p, row_n = [], []
        for i in range(cols + 1):
            az = tau * i / cols
            el0 = edge(az)
            el = el0 + (radians(89) - el0) * (j / (rows - 1)) ** .9
            d, r = radius(el, az)
            # Coroana moale se lasă puțin spre ceafă, ca o pâslă purtată.
            sag = .006 * sin(el) * (1 - cos(az)) / 2
            p = center + d * (r + .011 + .016 * sin(el) ** 3) + Vector((0, -sag, -sag))
            row_p.append(p)
            row_n.append(d)
        grid.append(row_p)
        norms.append(row_n)
    # Închide cusătura de la i=cols cu i=0, apoi capul coroanei.
    sheet("Scufie", grid, norms, .004, felt)
    top = center + Vector((0, 1, 0)) * (radius(radians(90), 0)[1] + .03)
    cap_ring = grid[-1]
    pts = [top] + cap_ring
    faces = [(0, i + 1, i + 2) for i in range(cols)]
    mesh("Creștet", pts, faces, felt)
    # Marginea răsfrântă: un sul de pâslă pe tot conturul.
    ring = []
    for i in range(cols + 1):
        az = tau * i / cols
        d, r = radius(edge(az) + radians(2), az)
        ring.append(center + d * (r + .017))
    tube("Margine", ring, (.0085, .0105), rim, 9)
    # Petec cârpit pe spatele creștetului, cu împunsături în cruce.
    pg, pn = [], []
    for j in range(5):
        rp, rn = [], []
        for i in range(5):
            el = radians(46 + j * 4.2)
            az = radians(212 + i * 7)
            d, r = radius(el, az)
            rp.append(center + d * (r + .011 + .016 * sin(el) ** 3 + .0045))
            rn.append(d)
        pg.append(rp)
        pn.append(rn)
    sheet("Petec", pg, pn, .003, patch)
    for k in range(6):
        t = k / 5
        el = radians(45 + 18.5 * t)
        for az0, az1 in ((210, 215), (245, 240)):
            a = center + radius(el, radians(az0))[0] * (radius(el, radians(az0))[1] + .0245)
            b = center + radius(el + radians(2.5), radians(az1))[0] * (radius(el, radians(az1))[1] + .0245)
            tube("Împunsătură", [a, b], .0011, thread, 5)
    # O pârlitură mică pe margine, deasupra tâmplei, de la o scânteie.
    for k, (az, el, s) in enumerate(((-38, 31, .009), (-31, 35, .005))):
        d, r = radius(radians(el), radians(az))
        c = center + d * (r + .0205)
        u = d.cross(Vector((0, 1, 0))).normalized()
        v = d.cross(u)
        pts = [c + d * .001] + [c + u * s * cos(a) + v * s * .7 * sin(a) for a in [tau * q / 9 for q in range(9)]]
        mesh("Pârlitură", pts, [(0, q + 1, (q + 1) % 9 + 1) for q in range(9)], singe)
    keep_only([o for o in bpy.data.objects if o not in before])
    save("scufie")


# ---------------------------------------------------------------- trunchiul
def sort_mostenit():
    """Detaliile șorțului moștenit de la tată: baiere la gât, tiv răsucit,
    semnul ciocanului ars pe un petec, arsuri mărunte și cârpa de pus fierul."""
    tree = surface(RULERS / "toma_torso.glb", ["FittedTunic"])
    before = set(bpy.data.objects)
    leather = material("Piele de șorț, unsă", "4c3324", .74)
    hem = material("Tiv de piele tocit", "3a271c", .7)
    patch = material("Petec de piele mai deschisă", "6e4c33", .8)
    burn = material("Semnul ciocanului, ars", "1e1612", .9)
    thread = material("Ață cerată", "a58f6a", .6)
    scorch = material("Arsuri de scântei", "2a1e18", .92)
    cloth = material("Cârpă de cânepă afumată", "b4aa94", .95)
    soot = material("Funingine pe cârpă", "6d665a", .95)

    def front(x, y, off):
        hit = tree.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)))
        p, n = (hit[0], hit[1]) if hit[0] else (Vector((x, y, .2)), Vector((0, 0, 1)))
        if n.z < 0:
            n = -n
        return p + n * off, n

    def down(x, z, off):
        hit = tree.ray_cast(Vector((x, 1.0, z)), Vector((0, -1, 0)))
        p, n = (hit[0], hit[1]) if hit[0] else (Vector((x, .56, z)), Vector((0, 1, 0)))
        if n.y < 0:
            n = -n
        return p + n * off, n

    def radial(y, ang, off):
        d = Vector((sin(ang), 0, cos(ang)))
        o = Vector((0, y, -.01))
        hit = tree.ray_cast(o + d * .6, -d)
        p, n = (hit[0], hit[1]) if hit[0] else (o + d * .2, d)
        if n.dot(d) < 0:
            n = -n
        return p + n * off, n

    def ribbon(name, centers, normals, width, thick, paint):
        grid, norms = [], []
        for j, (c, n) in enumerate(zip(centers, normals)):
            axis = (centers[min(j + 1, len(centers) - 1)] - centers[max(j - 1, 0)]).normalized()
            side = axis.cross(n).normalized()
            grid.append([c - side * width / 2, c + side * width / 2])
            norms.append([n, n])
        return sheet(name, grid, norms, thick, paint)

    # Tivul de sus al șorțului, răsucit și cusut.
    hem_pts = [front(-.096 + .2 * t / 20, .424, .004)[0] for t in range(21)]
    tube("Tiv de sus", hem_pts, (.0062, .0075), hem, 8)
    for k in range(10):
        x = -.088 + k * .02
        a, _ = front(x, .419, .0035)
        b, _ = front(x + .004, .409, .0035)
        tube("Cusătura tivului", [a, b], .0012, thread, 5)

    # Baierele de la gât: urcă din colțurile șorțului și ocolesc ceafa.
    for side in (-1, 1):
        xc = .006 + side * .094
        pts, nrm = [], []
        for t in range(9):
            y = .424 + t * .015
            x = xc + side * (-.006 * t)
            p, n = front(x, y, .0035)
            pts.append(p)
            nrm.append(n)
        # Peste umăr, apoi spre ceafă.
        for t in range(1, 10):
            ang = side * radians(38 + t * 15)
            x, z = .084 * sin(ang), .078 * cos(ang) - .006
            p, n = down(x, z, .0035)
            pts.append(p)
            nrm.append(n)
        ribbon("Baieră", pts, nrm, .019, .0032, leather)
        # Catarama de fier ponosit pe care o poate lega și fără să se uite.
        c, n = pts[3], nrm[3]
        tube("Cataramă", [c + n * .0015 + Vector((0, -.008, 0)), c + n * .0015 + Vector((0, .008, 0))],
             (.0035, .0022), burn, 6)

    # Petecul cu semnul ciocanului, pe pieptul șorțului.
    cx, cy, w, h = -.028, .318, .068, .058
    grid, norms = [], []
    for j in range(7):
        rp, rn = [], []
        for i in range(7):
            x = cx - w / 2 + w * i / 6
            y = cy - h / 2 + h * j / 6
            # Colțuri tăiate rotund.
            dx, dy = (i - 3) / 3, (j - 3) / 3
            if abs(dx) == 1 and abs(dy) == 1:
                x -= .006 * dx
                y -= .006 * dy
            p, n = front(x, y, .0028)
            rp.append(p)
            rn.append(n)
        grid.append(rp)
        norms.append(rn)
    sheet("Petec", grid, norms, .002, patch)
    # Ciocanul ars: capul (bara) și coada; ușor strâmb, făcut cu fierul cald.
    # Fața ciocanului e lată, pana se subțiază spre dreapta; coada e puțin strâmbă.
    head_bar = [front(cx - .021 + .042 * t / 8, cy + .014 + .0012 * t / 8, .0046)[0] for t in range(9)]
    tube("Capul ciocanului", head_bar, [(.0072 - .0042 * (t / 8) ** 1.5, .0024) for t in range(9)],
         burn, 6, up=(0, 0, 1))
    shaft = [front(cx - .006 - .0025 * t / 6, cy + .010 - .036 * t / 6, .0046)[0] for t in range(7)]
    tube("Coada ciocanului", shaft, [(.0034 + .0008 * t / 6, .0022) for t in range(7)], burn, 6, up=(0, 0, 1))
    # Împunsăturile din jurul petecului.
    border = []
    for i in range(6):
        border.append((cx - w / 2 + .004 + (w - .008) * i / 5, cy + h / 2 - .004))
    for j in range(1, 5):
        border.append((cx + w / 2 - .004, cy + h / 2 - .004 - (h - .008) * j / 5))
    for i in range(6):
        border.append((cx + w / 2 - .004 - (w - .008) * i / 5, cy - h / 2 + .004))
    for j in range(1, 5):
        border.append((cx - w / 2 + .004, cy - h / 2 + .004 + (h - .008) * j / 5))
    for x, y in border:
        a, n = front(x, y, .004)
        tube("Împunsătură", [a - Vector((.0026, .0026, 0)), a + Vector((.0026, .0026, 0))], .0011, thread, 5)

    # Arsuri mărunte jos pe șorț, unde sar scânteile de la nicovală.
    for k, (x, y, s) in enumerate(((.035, -.12, .010), (-.06, -.21, .007), (.07, -.29, .012),
                                    (-.015, -.33, .006), (.02, -.05, .006), (-.085, -.36, .009))):
        c, n = front(x, y, .0018)
        u = n.cross(Vector((0, 1, 0))).normalized()
        v = n.cross(u)
        ring = [c + u * s * cos(a) * (1 + .25 * sin(3 * a + k)) + v * s * .75 * sin(a) for a in
                [tau * q / 10 for q in range(10)]]
        mesh("Arsură", [c + n * .0008] + ring, [(0, q + 1, (q + 1) % 10 + 1) for q in range(10)], scorch)

    # Cârpa de pus fierul, vârâtă sub brâu pe șold, cu un capăt îndoit peste.
    grid, norms = [], []
    for j in range(9):
        y = .026 - j * .021
        rp, rn = [], []
        for i in range(5):
            ang = radians(68 + i * 7.5 + j * .6)
            p, n = radial(y, ang, .017 + .004 * (j / 8) + .0015 * sin(i * 1.7 + j))
            rp.append(p)
            rn.append(n)
        grid.append(rp)
        norms.append(rn)
    sheet("Cârpă", grid, norms, .003, cloth)
    fold = [radial(.028, radians(66 + i * 8), .022)[0] for i in range(6)]
    tube("Îndoitura cârpei", fold, (.0075, .006), cloth, 8)
    for i, (j0, ang) in enumerate(((4, 79), (6, 88))):
        a = radial(.026 - j0 * .021, radians(ang), .0215)[0]
        b = radial(.026 - (j0 + 1.6) * .021, radians(ang + 4), .0215)[0]
        tube("Dâră de funingine", [a, b], (.0032, .0012), soot, 6)
    keep_only([o for o in bpy.data.objects if o not in before])
    save("sort_mostenit")


# ---------------------------------------------------------------- încheietura
def fasie_alba():
    """Fâșia albă de pânză legată deasupra încheieturii mâinii care ține fierul."""
    tree = surface(RULERS / "toma_elbow_r.glb", ["PlainLower"])
    before = set(bpy.data.objects)
    linen = material("Pânză albă de in", "e8e2d2", .9)
    worn = material("Muchie roasă", "cbc2ad", .92)

    def around(y, ang, off):
        d = Vector((cos(ang), 0, sin(ang)))
        o = Vector((0, y, 0))
        hit = tree.ray_cast(o + d * .3, -d)
        p, n = (hit[0], hit[1]) if hit[0] else (o + d * .065, d)
        return p + d * off, d

    # Două ture în spirală, a doua peste prima.
    turns, steps = 2.15, 60
    grid_a, grid_b, norms = [], [], []
    for s in range(steps + 1):
        t = s / steps
        ang = tau * turns * t
        y = -.205 - .036 * t
        off = .0045 + .0028 * t
        p, n = around(y, ang, off)
        grid_a.append(p + Vector((0, .0085, 0)))
        grid_b.append(p - Vector((0, .0085, 0)))
        norms.append(n)
    sheet("Fâșie", [[a, b] for a, b in zip(grid_a, grid_b)], [[n, n] for n in norms], .0022, linen)
    # Muchia de jos, roasă și puțin mai închisă.
    edge = [around(-.205 - .036 * s / steps - .0085, tau * turns * s / steps, .0052 + .0028 * s / steps)[0]
            for s in range(0, steps + 1, 3)]
    tube("Muchie", edge, .0012, worn, 5)
    # Nodul strâns pe partea dinafară și cele două capete scurte.
    k_ang = tau * turns
    kc, kn = around(-.243, k_ang, .011)
    knot = [kc + kn * .002 + Vector((0, .006, 0)), kc + kn * .006, kc + kn * .002 - Vector((0, .006, 0))]
    tube("Nod", knot, [.0062, .0085, .0062], linen, 10)
    for side, lean in ((1, .35), (-1, -.15)):
        base = kc + kn * .004
        tail = []
        for q in range(6):
            t = q / 5
            ang = k_ang + side * .22 * t
            p, n = around(-.247 - .022 * t, ang, .009 + .003 * t)
            tail.append(p + Vector((0, 0, lean * .004 * t)))
        tail[0] = base
        tube("Capăt", tail, [(.0065 * (1 - .4 * q / 5), .0016) for q in range(6)], linen, 6)
    keep_only([o for o in bpy.data.objects if o not in before])
    save("fasie_alba")


scufie()
sort_mostenit()
fasie_alba()
print("Modele Toma: gata")
