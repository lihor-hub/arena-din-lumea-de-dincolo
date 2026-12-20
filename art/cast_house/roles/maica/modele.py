"""Modelele Maicii de Aramă pentru Blender 4.5. Rulează cu Python care are modulul bpy.

python modele.py RIGLE [ținta]

RIGLE este dosarul produs de rigla.gd: plasele canonice ale martorei de la roată (copper)
și ale Fighter-ului „mother” din lupta de sub stăvilar, fiecare în spațiul articulației.
Riglele servesc doar la proiecție. GLB-urile exportate conțin numai piesele noi, în
spațiul local al articulației, cu Y în sus în Godot. Toată geometria e generată aici.
"""

from math import cos, pi, sin, tau
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
RULERS = Path(ARGS[0])
OUT = Path(ARGS[1]) if len(ARGS) > 1 else HERE


def blender(p):
    return Vector((p[0], -p[2], p[1]))


def godot(v):
    return Vector((v.x, v.z, -v.y))


def material(name, color, roughness=.9, metal=0.0, glow=None, strength=0.0):
    def linear(c):
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4

    rgb = tuple(linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    if glow:
        g = tuple(linear(int(glow[i:i + 2], 16) / 255) for i in (0, 2, 4))
        shader.inputs["Emission Color"].default_value = (*g, 1)
        shader.inputs["Emission Strength"].default_value = strength
    return mat


def mesh(name, points, faces, mat, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([blender(p) for p in points], [], faces)
    data.validate()
    data.update()
    data.materials.append(mat)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for poly in data.polygons:
        poly.use_smooth = smooth
    return obj


def grid(name, columns, rows, point, mat, wrap=False, smooth=True):
    width = columns if wrap else columns + 1
    points = [point(i / columns, j / rows) for j in range(rows + 1) for i in range(width)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * width + i
            b = j * width + (i + 1) % width
            faces.append((a, b, b + width, a + width))
    return mesh(name, points, faces, mat, smooth)


def solid(obj, depth):
    mod = obj.modifiers.new("Grosime", "SOLIDIFY")
    mod.thickness = depth
    mod.offset = 0
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def cord(name, points, radius, mat, sides=6):
    """Tub cu capete închise pe o linie frântă, în coordonate Godot."""
    pts = [Vector(p) for p in points]
    rings, verts = [], []
    for k, p in enumerate(pts):
        t = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
        up = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
        n = t.cross(up).normalized()
        b = t.cross(n).normalized()
        ring = []
        for s in range(sides):
            a = tau * s / sides
            ring.append(len(verts))
            verts.append(tuple(p + (n * cos(a) + b * sin(a)) * radius))
        rings.append(ring)
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for s in range(sides):
            faces.append((r0[s], r0[(s + 1) % sides], r1[(s + 1) % sides], r1[s]))
    faces.append(tuple(reversed(rings[0])))
    faces.append(tuple(rings[-1]))
    return mesh(name, verts, faces, mat)


def bead(name, center, size, mat, segments=10, rows=None, smooth=True):
    cx, cy, cz = center
    sx, sy, sz = size
    rows = rows or segments // 2
    verts = [(cx, cy - sy, cz)]
    for j in range(1, rows):
        e = pi * (j / rows - .5)
        for i in range(segments):
            a = tau * i / segments
            verts.append((cx + sx * cos(e) * sin(a), cy + sy * sin(e), cz + sz * cos(e) * cos(a)))
    verts.append((cx, cy + sy, cz))
    top = len(verts) - 1
    faces = []
    for i in range(segments):
        faces.append((0, 1 + (i + 1) % segments, 1 + i))
    for j in range(rows - 2):
        for i in range(segments):
            a = 1 + j * segments + i
            b = 1 + j * segments + (i + 1) % segments
            faces.append((a, b, b + segments, a + segments))
    base = 1 + (rows - 2) * segments
    for i in range(segments):
        faces.append((base + i, base + (i + 1) % segments, top))
    return mesh(name, verts, faces, mat, smooth)


class Ruler:
    """Suprafața canonică dintr-o riglă; `keep(nume, vârfuri, min, max)` alege plasele."""

    def __init__(self, path, keep):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path))
        verts, faces, self.names = [], [], []
        new = set(bpy.data.objects) - before
        for obj in sorted(new, key=lambda o: o.name):
            if obj.type != "MESH" or not obj.data.vertices:
                continue
            world = [godot(obj.matrix_world @ v.co) for v in obj.data.vertices]
            lo = Vector([min(p[i] for p in world) for i in range(3)])
            hi = Vector([max(p[i] for p in world) for i in range(3)])
            if keep(obj.name.split("__")[0], len(world), lo, hi):
                self.names.append(obj.name)
                base = len(verts)
                verts += [obj.matrix_world @ v.co for v in obj.data.vertices]
                faces += [[base + i for i in p.vertices] for p in obj.data.polygons]
        for obj in new:
            bpy.data.objects.remove(obj, do_unlink=True)
        assert verts, f"Rigla goală: {path}"
        self.tree = BVHTree.FromPolygons(verts, faces)

    def outer(self, origin, direction, reach=1.0):
        """Punctul cel mai exterior de pe raza origin + t·direction, în Godot; None dacă nu atinge."""
        d = blender(direction).normalized()
        start = blender(origin) + d * reach
        hit, normal, _, _ = self.tree.ray_cast(start, -d, reach)
        if hit is None:
            return None, None
        n = godot(normal).normalized()
        out = Vector(direction).normalized()
        return godot(hit), (n if n.dot(out) > 0 else -n)

    def gap(self, point):
        hit, _, _, dist = self.tree.find_nearest(blender(point))
        return dist


def wipe():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.curves, bpy.data.images):
        for item in list(block):
            block.remove(item)


def export(name):
    objs = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = name.replace(".glb", "").replace("-", "_")
    tris = sum(len(p.vertices) - 2 for p in joined.data.polygons)
    bpy.ops.export_scene.gltf(filepath=str(OUT / name), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_normals=True,
                              export_texcoords=False, export_materials="EXPORT",
                              export_extras=False, export_cameras=False, export_lights=False,
                              export_animations=False, export_skins=False, export_morph=False)
    print(f"Exportat {name}: {tris} triunghiuri")
    wipe()


# ---------------------------------------------------------------- culori comune
COPPER = "b9774a"     # aramă proaspăt frecată
PATINA = "4f8f7c"     # cocleală (verde de apă)
LINEN = "e2d6bd"      # in nespălat de apă
THREAD = "6f8a5a"     # ață răsucită, înverzită
WET = "5a5541"        # tiv ud, cu mâl
SILT = "7a6a50"


def copper_bead(name, center, radius, mats):
    """Mărgica: aramă cu fațete, brâu adâncit și o licărire de apă care nu e a lumii."""
    cx, cy, cz = center
    bead(name, center, (radius, radius * .86, radius), mats["bead"], segments=8, rows=5, smooth=False)
    belt = []
    for i in range(13):
        a = tau * i / 12
        belt.append((cx + sin(a) * radius * 1.02, cy, cz + cos(a) * radius * 1.02))
    cord(name + "_brau", belt, radius * .16, mats["dark"], sides=4)
    bead(name + "_gaura", (cx, cy + radius * .86, cz), (radius * .32, radius * .1, radius * .32), mats["dark"], 6, 3)


# ---------------------------------------------------------------- copper / head
def naframa():
    """Năframa martorei: nod la tâmplă, mărgica pe ață, tivul ud și cusătura de mână."""
    mats = {
        "knot": material("in_naframa", "7d6b51", .97),
        "wet": material("tiv_ud", WET, .98),
        "patina": material("coclea", PATINA, .7, .1),
        "stitch": material("cusatura_in", "d8ccb0", .9),
        "thread": material("ata_verde", THREAD, .9),
        "bead": material("margica_arama", COPPER, .32, .9, glow="ffc48a", strength=.22),
        "dark": material("aramă_inchisa", "5a3523", .6, .6),
    }
    veil = Ruler(RULERS / "copper_head.glb",
                 lambda key, n, lo, hi: key == "head" and n > 900 and lo.z < -.15)
    body = Ruler(RULERS / "copper_head.glb", lambda key, n, lo, hi: key != "head")
    # Nodul: colțul năframei strâns pe partea stângă a feței, sub ureche.
    centre = Vector((0, .055, .0))
    knot_at, normal = veil.outer(centre, Vector((1, 0, .55)))
    assert knot_at is not None, "năframa nu a fost găsită"
    knot = knot_at + normal * .012
    bead("nod", tuple(knot), (.015, .017, .013), mats["knot"], 9, 6)
    for i, dy in enumerate((-.012, 0, .012)):
        ring = [tuple(knot + Vector((sin(a) * .014, dy + cos(a) * .004, cos(a) * .013 - .001)))
                for a in [tau * k / 10 for k in range(11)]]
        cord(f"nod_strans_{i}", ring, .0022, mats["knot"], 4)
    # Două cozi de pânză, cu muchia tivită, căzute peste umărul năframei.
    for side, (dx, dz, length) in enumerate(((.008, .012, .036), (-.006, -.012, .028))):
        def tail(u, v, dx=dx, dz=dz, length=length):
            w = .03 * (1 - .25 * v)
            return tuple(knot + Vector((dx + .006 * v + (u - .5) * w * .4, -.012 - v * length,
                                        dz + (u - .5) * w + .01 * v * v)) + normal * (.004 + .006 * v))
        solid(grid(f"coada_{side}", 3, 6, tail, mats["knot"]), .003)
    # Mărgica stă în nodul năframei: se vede doar o semilună de aramă între falduri, iar
    # capătul verde al aței iese din nod. Așa se citește după oricare dintre cele două alegeri.
    nest = knot + normal * .0125 + Vector((0, -.003, .002))
    copper_bead("margica", tuple(nest), .0105, mats)
    for i, a in enumerate((-.9, .9)):
        lip = [tuple(nest + Vector((sin(a + t) * .0105, cos(a + t) * .0105, 0)) + normal * .0012)
               for t in [k * .35 - .7 for k in range(5)]]
        cord(f"fald_peste_margica_{i}", lip, .0026, mats["knot"], 5)
    tail_top = knot + Vector((-.004, -.019, .004)) + normal * .006
    thread = [tuple(tail_top + Vector((sin(k * 1.7) * .0012 + .0015 * k, -.0055 * k, cos(k * 1.7) * .0012)) + normal * (.0007 * k))
              for k in range(7)]
    cord("ata", thread, .0011, mats["thread"], 4)
    end = Vector(thread[-1])
    for k, ang in enumerate((-.6, .1, .7)):
        cord(f"ata_capat_{k}", [tuple(end), tuple(end + Vector((sin(ang) * .005, -.006, .001)))], .0006, mats["thread"], 4)
    beadc = nest
    # Tivul ud al năframei, pe laturi și la spate; urmele cusăturii de mână.
    # Pentru fiecare unghi se caută marginea de jos a năframei, apoi tivul urcă 4 cm pe pânză.
    band = []
    angles = [pi * .30 + (tau - pi * .60) * k / 30 for k in range(31)]
    for a in angles:
        d = Vector((sin(a), 0, cos(a)))
        y = -.02
        while y > -.2:
            hit, n = veil.outer(Vector((0, y - .003, -.02)), d)
            if hit is None:
                break
            y -= .003
        col = []
        for t in (0, .5, 1):
            hit, n = veil.outer(Vector((0, y + .006 + .038 * t, -.02)), d)
            col.append(hit + n * .0025)
        band.append(col)
    verts = [tuple(p) for col in band for p in col]
    faces = []
    for k in range(len(band) - 1):
        for j in range(2):
            a = k * 3 + j
            faces.append((a, a + 3, a + 4, a + 1))
    solid(mesh("tiv_ud", verts, faces, mats["wet"]), .0016)
    rng = random.Random(1650)
    for k in range(2, len(band) - 2, 2):
        p, q = band[k][2], band[k + 1][2]
        cord(f"impunsatura_{k}", [tuple(p.lerp(q, .2) + Vector((0, .004, 0))), tuple(p.lerp(q, .7) + Vector((0, .004, 0)))],
             .0011, mats["stitch"], 4)
    for k in range(1, len(band) - 1, 3):
        n = (band[k][1] - Vector((0, band[k][1].y, -.02))).normalized()
        c = band[k][1].lerp(band[k][2], rng.uniform(.2, .8)) + n * .0035
        bead(f"pata_{k}", tuple(c), (.007 * rng.uniform(.8, 1.3), .005, .0035), mats["patina"], 7, 3)
    export("naframa.glb")


# ---------------------------------------------------------------- copper / torso
def piept():
    """Locul plăcii, gol: pânza rămasă curată sub cocleală și sfoara tăiată la gât."""
    mats = {
        "clean": material("in_curat", "d8c29d", .92),
        "rim": material("coclea_margine", PATINA, .75, .1),
        "cord": material("sfoara_gudron", "3e3226", .85),
        "fray": material("fir_destramat", "8d7a5e", .9),
    }
    shirt = Ruler(RULERS / "copper_torso.glb", lambda key, n, lo, hi: key == "torso" and n > 700)
    cx, cy, w, h = 0.0, .405, .088, .118

    def onshirt(x, y, lift):
        hit, n = shirt.outer(Vector((x * .6, y, 0)), Vector((x * 1.2, 0, 1)))
        return hit + n * lift

    def patch(u, v):
        x = cx + (u - .5) * w
        y = cy + (v - .5) * h
        return tuple(onshirt(x, y, .0032))

    solid(grid("urma_placii", 6, 8, patch, mats["clean"]), .0012)
    rim = [patch(u, 0) for u in [k / 6 for k in range(7)]] + [patch(1, v) for v in [k / 8 for k in range(1, 9)]]
    rim += [patch(u, 1) for u in [1 - k / 6 for k in range(1, 7)]] + [patch(0, v) for v in [1 - k / 8 for k in range(1, 9)]]
    rim = [tuple(Vector(p) + Vector((0, 0, .0012))) for p in rim]
    cord("cocleala_ramei", rim, .0042, mats["rim"], 5)
    # Două găuri de sfoară sus și sfoara rămasă la gât, tăiată deasupra plăcii.
    left = Vector(patch(.18, .96))
    right = Vector(patch(.82, .96))
    for i, p in enumerate((left, right)):
        bead(f"gaura_{i}", tuple(p + Vector((0, 0, .001))), (.0055, .0055, .002), mats["cord"], 8, 4)
    neck_l = onshirt(-.058, .618, .006)
    neck_r = onshirt(.058, .618, .006)
    mid_l = onshirt(-.034, .555, .006)
    mid_r = onshirt(.040, .552, .006)
    cut = onshirt(.015, .515, .007)
    cord("sfoara", [tuple(neck_l + Vector((-.006, .012, -.01))), tuple(neck_l), tuple(mid_l), tuple(cut + Vector((-.006, .006, 0)))], .0024, mats["cord"])
    cord("sfoara_2", [tuple(neck_r + Vector((.006, .012, -.01))), tuple(neck_r), tuple(mid_r), tuple(cut + Vector((.004, .003, 0)))], .0024, mats["cord"])
    for k, ang in enumerate((-.5, .15, .7)):
        end = cut + Vector((sin(ang) * .012, -.011 - .003 * k, .001))
        cord(f"capat_{k}", [tuple(cut), tuple(end)], .0009, mats["fray"], 4)
    export("piept.glb")


# ---------------------------------------------------------------- copper / hips
def poala():
    """Poala grea de apă: tiv ud cu mâl, falduri calme pe față."""
    mats = {
        "wet": material("poala_uda", "2f3b36", .97),
        "silt": material("mal", SILT, .98),
        "fold": material("falduri", "46594f", .97),
        "patina": material("coclea_poala", PATINA, .75, .1),
    }
    skirt = Ruler(RULERS / "copper_hips.glb", lambda key, n, lo, hi: key == "hips" and n > 400)
    rng = random.Random(1700)
    count = 48
    tops = [-.64 + .035 * sin(k * .9) * sin(k * .37 + 1) + rng.uniform(-.012, .012) for k in range(count)]
    ring = []
    for k in range(count):
        a = tau * k / count
        col = []
        for j in range(4):
            y = -.724 + (tops[k] + .724) * j / 3
            hit, n = skirt.outer(Vector((0, y, .02)), Vector((sin(a), 0, cos(a))))
            col.append(hit + n * .0035)
        ring.append(col)
    verts = [tuple(p) for col in ring for p in col]
    faces = []
    m = 4
    for k in range(count):
        for j in range(m - 1):
            a = k * m + j
            b = ((k + 1) % count) * m + j
            faces.append((a, b, b + 1, a + 1))
    solid(mesh("tiv_ud", verts, faces, mats["wet"]), .002)
    for k in range(0, count, 3):
        n = (ring[k][0] - Vector((0, ring[k][0].y, .02))).normalized()
        if k % 2 == 0:
            p = ring[k][0] + n * .005
            bead(f"mal_{k}", tuple(p + Vector((0, .007, 0))), (.013, .006, .008), mats["silt"], 7, 4)
        else:
            p = ring[k][2] + n * .0045
            bead(f"coclea_{k}", tuple(p), (.007, .005, .003), mats["patina"], 6, 3)
    for i, x in enumerate((-.12, -.05, .03, .10)):
        line = []
        for k in range(6):
            y = -.32 - k * .052
            hit, n = skirt.outer(Vector((x * .5, y, 0)), Vector((x * .6, 0, 1)))
            if hit is not None:
                line.append(tuple(hit + n * .0035 + Vector((.006 * sin(k * .8 + i), 0, 0))))
        if len(line) > 3:
            cord(f"fald_{i}", line, .0085 + .002 * (i % 2), mats["fold"], 8)
    export("poala.glb")


# ---------------------------------------------------------------- copper_bout / head
def tipar():
    """Capul din tipar: bavura matriței, năframa prinsă în aramă, ața și mărgica rămase vii."""
    mats = {
        "fin": material("bavura", "c58552", .5, .35),
        "cast": material("naframa_turnata", "6aa595", .6, .25),
        "sprue": material("ciot_turnare", "b37446", .5, .35),
        "thread": material("ata_vie", THREAD, .9),
        "bead": material("margica_arama_vie", COPPER, .32, .9, glow="ffc48a", strength=.22),
        "dark": material("aramă_inchisa_lupta", "5a3523", .6, .6),
        "linen": material("in_sub_arama", LINEN, .92),
    }
    head = Ruler(RULERS / "bout_head.glb", lambda key, n, lo, hi: key == "head" and n == 70 and hi.y > .25)
    centre = Vector((.044, .11, 0))
    # Bavura: din fruntea de deasupra ochilor, peste creștet, până la ceafă (planul z=0).
    fin_out, fin_in = [], []
    for k in range(19):
        a = .50 + (pi * .92) * k / 18          # unghi în planul x-y, de la față spre spate
        d = Vector((cos(a), sin(a), 0))
        hit, n = head.outer(centre, d)
        h = .011 + .004 * sin(pi * k / 18)
        fin_in.append(hit - n * .002)
        fin_out.append(hit + n * h)
    verts = [tuple(p) for pair in zip(fin_in, fin_out) for p in pair]
    faces = [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(len(fin_in) - 1)]
    solid(mesh("bavura", verts, faces, mats["fin"], smooth=False), .007)
    top, n = head.outer(centre, Vector((-.15, 1, 0)))
    cord("ciot", [tuple(top - n * .004), tuple(top + n * .026)], .012, mats["sprue"], 7)
    # Marginea năframei, turnată o dată cu arama: o bandă cu tiv vălurit deasupra ochilor,
    # de jur împrejurul capului, coborâtă la ceafă unde se strângea nodul.
    cols = 36
    band = []
    for k in range(cols + 1):
        a = tau * k / cols
        drop = .07 * max(0., -cos(a)) ** 2
        lower = .196 - drop + .006 * sin(k * 2.0)
        upper = .236 - drop * .8
        d = Vector((cos(a), 0, sin(a)))
        col = []
        for y in (lower, (lower + upper) / 2, upper):
            hit, nn = head.outer(Vector((.044, y, 0)), d)
            col.append(hit + nn * (.006 if y == lower else .0035))
        band.append(col)
    verts = [tuple(p) for col in band for p in col]
    faces = [(k * 3 + j, (k + 1) * 3 + j, (k + 1) * 3 + j + 1, k * 3 + j + 1) for k in range(cols) for j in range(2)]
    solid(mesh("tiv_turnat", verts, faces, mats["cast"]), .006)
    back, bn = head.outer(Vector((.044, .14, 0)), Vector((-1, 0, 0)))
    bead("nod_turnat", tuple(back + bn * .012), (.022, .026, .03), mats["cast"], 8, 5, smooth=False)
    for i, z in enumerate((-.016, .018)):
        tail = [tuple(back + bn * (.014 + .006 * k) + Vector((0, -.02 - .028 * k, z + .006 * k * (1 if z > 0 else -1)))) for k in range(4)]
        cord(f"coada_turnata_{i}", tail, .009 - .0015 * i, mats["cast"], 6)
    # Colțul de in rămas neturnat la tâmpla stângă, cu ața și mărgica.
    body = Ruler(RULERS / "bout_head.glb", lambda key, n, lo, hi: key != "head")
    t_hit, t_n = head.outer(Vector((.03, .0, 0)), Vector((-.2, -.05, 1)))
    corner = t_hit + t_n * .006

    def flap(u, v):
        return tuple(corner + Vector((-.018 + .04 * u, -.06 * v, 0)) + t_n * (.002 + .008 * v * u))

    solid(grid("colt_in", 3, 4, flap, mats["linen"]), .0025)
    tie = corner + Vector((.004, -.06, 0)) + t_n * .006
    beadc = tie + Vector((.006, -.026, 0)) + t_n * .006
    cord("ata_lupta", [tuple(tie), tuple(tie.lerp(beadc, .5) + Vector((.002, 0, .002))), tuple(beadc)], .0013, mats["thread"], 4)
    copper_bead("margica_lupta", tuple(beadc + Vector((0, -.014, 0))), .015, mats)
    print("distanța mărgicii de corp în luptă:", round(body.gap(beadc + Vector((0, -.014, 0))), 3))
    export("tipar.glb")


# ---------------------------------------------------------------- copper_bout / chest
def camasa():
    """Cămașa de aramă: sfoara plăcii întoarse, o crăpătură cu in dedesubt și dâre de cocleală."""
    mats = {
        "cord": material("sfoara_placii", "3e3226", .85),
        "linen": material("in_crapat", LINEN, .92),
        "edge": material("margine_rupta", "c8875a", .38, .85),
        "patina": material("dare_cocleala", "6fb39b", .7, .15),
        "stitch": material("cusatura", "8c7a5c", .9),
    }
    chest = Ruler(RULERS / "bout_chest.glb", lambda key, n, lo, hi: key == "chest" and n > 1500)
    plate = Ruler(RULERS / "bout_chest.glb", lambda key, n, lo, hi: key == "chest" and n == 24 and lo.x > .23)
    # Sfoara: de după gât, culcată pe pieptul de aramă, până la colțurile plăcii întoarse.
    whole = Ruler(RULERS / "bout_chest.glb", lambda key, n, lo, hi: key == "chest" and n < 1500 and n != 450 or key == "chest" and n > 1500)
    for i, z in enumerate((.0, .147)):
        end = Vector((.268, .462, z + (.012 if i == 0 else -.012)))
        start_z = -.075 if i == 0 else .19
        line = []
        for k in range(9):
            t = k / 8
            y = .62 + (end.y - .62) * t
            zz = start_z + (end.z - start_z) * t
            hit, n = whole.outer(Vector((0, y, zz * .5)), Vector((1, .35 * (1 - t), zz * .8)))
            if hit is not None:
                line.append(tuple(hit + n * .006))
        line.append(tuple(end + Vector((.004, 0, 0))))
        cord(f"sfoara_{i}", line, .0045, mats["cord"])
        bead(f"nod_{i}", tuple(end + Vector((.004, 0, 0))), (.008, .008, .008), mats["cord"], 7, 4)
    # Crăpătura: aramă ruptă pe flancul drept, cu in alb dedesubt și o cusătură veche.
    rng = random.Random(1521)
    centre = Vector((0, .2, -.115))
    outline = []
    for k in range(14):
        a = tau * k / 14
        r = (.034 if k % 2 == 0 else .022) * rng.uniform(.85, 1.15)
        y = .20 + sin(a) * r * 1.6
        z = -.115 + cos(a) * r
        hit, n = chest.outer(Vector((0, y, z * .5)), Vector((1, 0, z * 1.4)))
        outline.append((hit, n))
    hub, hub_n = chest.outer(Vector((0, .2, -.06)), Vector((1, 0, -.16)))
    verts = [tuple(hub + hub_n * .0025)] + [tuple(h + n * .0025) for h, n in outline]
    faces = [(0, 1 + k, 1 + (k + 1) % 14) for k in range(14)]
    solid(mesh("in_crapat", verts, faces, mats["linen"]), .0012)
    rim = [tuple(h + n * .004) for h, n in outline] + [tuple(outline[0][0] + outline[0][1] * .004)]
    cord("margine_rupta", rim, .0045, mats["edge"], 5)
    for k in range(3):
        y = .19 + .014 * k
        a, an = chest.outer(Vector((0, y, -.13 * .5)), Vector((1, 0, -.13 * 1.4)))
        b, bn = chest.outer(Vector((0, y + .004, -.10 * .5)), Vector((1, 0, -.10 * 1.4)))
        cord(f"cusatura_{k}", [tuple(a + an * .005), tuple(b + bn * .005)], .0014, mats["stitch"], 4)
    # Dâre de cocleală pe unde a curs apa din răsuflare, sub guler.
    for k, z in enumerate((-.12, -.05, .03, .10)):
        line = []
        length = .12 + .05 * (k % 2)
        for j in range(6):
            y = .40 - j * length / 5
            hit, n = chest.outer(Vector((0, y, z * .6)), Vector((1, 0, z)))
            if hit is not None:
                line.append(tuple(hit + n * .0035))
        if len(line) > 2:
            cord(f"dara_{k}", line, .0032 - .0004 * k, mats["patina"], 5)
    export("camasa.glb")


if __name__ == "__main__":
    wipe()
    for build in (naframa, piept, poala, tipar, camasa):
        build()
