"""Sursa pieselor lui Sima din Tărâm (`sima`, forma `beyond`). Python + bpy (Blender 4.5).

python modele.py -- RIGLA [ȚINTA]

RIGLA este dosarul exportat de rigla.gd (plasele actorului canonic în spațiul
articulațiilor). Rigla servește doar la așezarea pe suprafață prin raze; nu intră
în GLB. Toată geometria de mai jos e generată aici, fără imagini sau modele străine.
Coordonatele sunt scrise în spațiul Godot (Y în sus, +Z în față) și convertite
la (x, -z, y) pentru exportul glTF cu +Y Up.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import random
import sys

import bpy
import bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RIGLA = Path(ARGS[0])
OUT = Path(ARGS[1]) if len(ARGS) > 1 else Path(__file__).parent
rng = random.Random(1709)

bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------- unelte ----------
def G(x, y, z):
    """Godot -> Blender."""
    return Vector((x, -z, y))


def B(v):
    """Blender -> Godot."""
    return Vector((v.x, v.z, -v.y))


def linear(rgb):
    s = [int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in s)


MATS = {}


def mat(name, rgb, rough=.86):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*linear(rgb), 1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = 0
    MATS[name] = m
    return m


def mesh(name, vs, fs, m, coll, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([G(*v) for v in vs], [], fs)
    data.validate()
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    obj.data.materials.append(m)
    for p in data.polygons:
        p.use_smooth = smooth
    return obj


def frame(t):
    t = t.normalized()
    up = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
    u = t.cross(up).normalized()
    return u, t.cross(u).normalized()


def tube(name, path, r, m, coll, n=8, loop=False):
    """Tub în jurul unei curbe (puncte Godot). r constant sau listă."""
    pts = [Vector(p) for p in path]
    k = len(pts)
    rows = []
    for i, p in enumerate(pts):
        a = pts[(i - 1) % k] if (loop or i) else p
        b = pts[(i + 1) % k] if (loop or i < k - 1) else p
        u, v = frame(b - a)
        w = r[i] if isinstance(r, (list, tuple)) else r
        rows.append([p + w * (u * cos(j * tau / n) + v * sin(j * tau / n)) for j in range(n)])
    vs = [tuple(q) for row in rows for q in row]
    fs = [(i * n + j, i * n + (j + 1) % n, ((i + 1) % k) * n + (j + 1) % n, ((i + 1) % k) * n + j)
          for i in range(k if loop else k - 1) for j in range(n)]
    if not loop:
        c0 = len(vs); vs.append(tuple(pts[0]))
        c1 = len(vs); vs.append(tuple(pts[-1]))
        fs += [(c0, (j + 1) % n, j) for j in range(n)]
        fs += [(c1, (k - 1) * n + j, (k - 1) * n + (j + 1) % n) for j in range(n)]
    return mesh(name, vs, fs, m, coll)


def blob(name, c, rad, m, coll, seg=10, rings=6, jitter=0.0):
    """Elipsoid mic (nasture, nod, bob de sare)."""
    c = Vector(c)
    vs = []
    for i in range(1, rings):
        th = pi * i / rings
        for j in range(seg):
            ph = tau * j / seg
            e = 1 + (rng.uniform(-jitter, jitter) if jitter else 0)
            vs.append(tuple(c + Vector((rad[0] * sin(th) * cos(ph) * e, rad[1] * cos(th) * e,
                                        rad[2] * sin(th) * sin(ph) * e))))
    top = len(vs); vs.append(tuple(c + Vector((0, rad[1], 0))))
    bot = len(vs); vs.append(tuple(c - Vector((0, rad[1], 0))))
    fs = []
    for i in range(rings - 2):
        for j in range(seg):
            a, b2 = i * seg + j, i * seg + (j + 1) % seg
            fs.append((a, b2, b2 + seg, a + seg))
    fs += [(top, (j + 1) % seg, j) for j in range(seg)]
    last = (rings - 2) * seg
    fs += [(bot, last + j, last + (j + 1) % seg) for j in range(seg)]
    return mesh(name, vs, fs, m, coll)




# ---------- rigla ----------
def target(glb, part):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(RIGLA / glb))
    new = [o for o in bpy.data.objects if o not in before]
    objs = [o for o in new if o.type == 'MESH' and part in o.name]
    verts, polys = [], []
    for o in objs:
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    return BVHTree.FromPolygons(verts, polys)


def hit(tree, origin, direction):
    loc, nor, _, _ = tree.ray_cast(G(*origin), G(*direction).normalized())
    if loc is None:
        raise ValueError(f'Raza nu atinge rigla: {origin} {direction}')
    n = B(nor)
    return B(loc), n.normalized()


def collection(name):
    c = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c


def export(coll, filename):
    bpy.ops.object.select_all(action='DESELECT')
    for o in coll.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / filename), export_format='GLB', use_selection=True,
                              export_yup=True, export_apply=True, export_animations=False,
                              export_skins=False, export_morph=False, export_cameras=False,
                              export_lights=False)


# ---------- culori (rigul lui Sima și rima cu Gavril) ----------
LANA_SURA = mat('Lână verde-cenușie, cusătura casei', '5b7272')
IN = mat('Ață de in nevopsit', 'c3aa82')
COAJA = mat('Coajă de covrig copt', 'a5652f', .72)
MIEZ = mat('Miez de covrig, crăpătura', 'd4a464', .8)
SARE = mat('Sare grunjoasă', 'ebe6da', .55)
PAR = mat('Păr castaniu', '50312d', .7)
OS_ = mat('Bumb de os', 'ddd0b4', .5)
GULER = mat('Pânza gulerului, mai deasă', 'b8a07a')
VESTA = mat('Lână de vestă, petic mai închis', '585c3b', .92)
DEGET = mat('Covrigei uscați pe șnur', 'b37a3f', .75)


def twist_ring(name_root, center, axis_u, axis_v, radius_fn, strand_r, coll, turns=7, n=96,
               skin=COAJA, salt=0, salt_side=None):
    """Covrig din două vițe răsucite, pe un inel strâmb definit de radius_fn(t)."""
    c = Vector(center); u = Vector(axis_u).normalized(); v = Vector(axis_v).normalized()
    w = u.cross(v).normalized()
    line = []
    for i in range(n):
        t = tau * i / n
        r = radius_fn(t)
        line.append(c + r * (cos(t) * u + sin(t) * v) + w * (.0035 * sin(3 * t + .4)))
    for k in range(2):
        path = []
        for i in range(n):
            t = tau * i / n
            p = line[i]
            radial = (p - c - w * (p - c).dot(w)).normalized()
            ph = turns * t + k * pi
            path.append(p + .55 * strand_r * (cos(ph) * radial + sin(ph) * w))
        tube(f'{name_root}_vita{k}', path, strand_r, skin, coll, n=7, loop=True)
    # crăpătura de miez dintre vițe, puțin retrasă
    tube(f'{name_root}_miez', line, strand_r * .82, MIEZ, coll, n=7, loop=True)
    for s in range(salt):
        t = rng.uniform(0, tau) if salt_side is None else rng.uniform(*salt_side)
        r = radius_fn(t)
        p = c + r * (cos(t) * u + sin(t) * v)
        radial = (p - c).normalized()
        q = p + radial * strand_r * rng.uniform(.6, 1.0) + w * strand_r * rng.uniform(-.9, .9)
        blob(f'{name_root}_sare{s}', q, (.0016, .0013, .0016), SARE, coll, seg=5, rings=3, jitter=.25)
    return line


# =====================================================================
# 1) CAP · palarie.glb — șnurul casei, covrigul strâmb legat deoparte, buclele de la ceafă
# =====================================================================
head = collection('palarie')
HAIR = target('head.glb', '_72_')   # părul canonic
CROWN_R, BAND_Y = .1055, .2455

# Șnur de lână răsucit din două vițe: verde-cenușie (cusătura lui Gavril) și in.
for k, m in enumerate((LANA_SURA, IN)):
    path = []
    for i in range(160):
        t = tau * i / 160
        ph = 22 * t + k * pi
        r = CROWN_R + .0024 * cos(ph)
        path.append((r * sin(t), BAND_Y + .0035 * sin(ph), r * cos(t)))
    tube(f'snur_vita{k}', path, .0036, m, head, n=7, loop=True)

# Nodul și cele două capete, pe partea −X, spre spate.
KA = -2.05  # unghiul nodului (de la +Z spre +X)
knot = Vector((CROWN_R * sin(KA), BAND_Y, CROWN_R * cos(KA)))
out = Vector((sin(KA), 0, cos(KA)))
blob('nod', knot + out * .004, (.0095, .0075, .0095), LANA_SURA, head, jitter=.18)
blob('nod_in', knot + out * .007 + Vector((0, .002, .004)), (.006, .005, .006), IN, head, jitter=.2)
for k, (m, spread) in enumerate(((LANA_SURA, -.22), (IN, .16))):
    a = KA + spread
    path = []
    for i in range(9):
        f = i / 8
        r = CROWN_R + .006 + .04 * f
        y = BAND_Y - .004 - .014 * f + .006 * f * f
        path.append((r * sin(a + .05 * f), max(y, .236), r * cos(a + .05 * f)))
    tube(f'capat{k}', path, [.0033 * (1 - .45 * i / 8) for i in range(9)], m, head, n=6)
    blob(f'ciucure{k}', Vector(path[-1]) + Vector(path[-1]).normalized() * .002 * 0,
         (.0045, .0035, .0045), m, head, seg=6, rings=4, jitter=.35)

# Covrigul strâmb, legat cu ață de șnur pe partea −X a calapodului.
# Inelul stă vertical, în planul tangent la calapod, cu o latură turtită și una umflată.
CA = -1.30
cdir = Vector((sin(CA), 0, cos(CA)))
tang = Vector((cos(CA), 0, -sin(CA)))
cc = cdir * (CROWN_R + .019) + Vector((0, .312, 0))


def crooked(t):
    # o latură turtită la copt, una umflată și o cocoașă unde s-au lipit vițele
    return .0285 * (1 + .20 * sin(t + .9) - .10 * cos(2 * t) + .07 * sin(3 * t + 1.3))


TILT = Matrix.Rotation(-.30, 3, cdir) @ Matrix.Rotation(.42, 3, Vector((0, 1, 0)))   # stă puțin aplecat pe ață
twist_ring('covrig_stramb', cc, TILT @ tang, TILT @ Vector((0, 1, 0)), crooked, .0080, head, turns=9,
           salt=16, salt_side=(.3, 2.6))
# Ața: o buclă prin inel, prinsă de șnur.
low = cc - TILT @ Vector((0, crooked(-pi / 2), 0)) + tang * .002
loop_path = []
for i in range(14):
    t = i / 13
    p = low.lerp(Vector((CROWN_R * sin(CA + .05), BAND_Y + .002, CROWN_R * cos(CA + .05))), t)
    p += cdir * (.006 * sin(pi * t)) + tang * (.004 * sin(2 * pi * t))
    loop_path.append(tuple(p))
tube('ata_covrig', loop_path, .0016, IN, head, n=5)
blob('ata_nod', loop_path[-1], (.003, .0026, .003), IN, head, seg=6, rings=4)

# Bucle castanii scăpate sub bor, la ceafă, pe suprafața părului canonic.
for i, x in enumerate((-.092, -.062, -.030, .002, .034, .066, .094)):
    base, n = hit(HAIR, (x, .050 + .010 * (i % 2), -.4), (0, 0, 1))
    base += n * -.002
    curl = []
    L = .034 + .007 * (i % 3)
    side = 1 if i % 2 else -1
    for j in range(12):
        f = j / 11
        curl.append(tuple(base + Vector((side * .006 * sin(pi * f * 1.6), -L * f + .006 * f * f,
                                         -.008 * f - .006 * sin(pi * f)))))
    tube(f'bucla{i}', curl, [.0072 * (1 - .65 * j / 11) for j in range(12)], PAR, head, n=6)

export(head, 'palarie.glb')

# =====================================================================
# 2) TORS · camasa.glb — cămașa încheiată, gulerul cu cusătura casei, șirul de socotit, peticul
# =====================================================================
torso = collection('camasa')
TUNIC = target('torso.glb', 'FittedTunic')

# Guler drept, pe spate și pe laturi (fața rămâne sub barbă și sub falcă).
rows = []
ANG = [a / 24 for a in range(0, 25)]
for f in ANG:
    a = (75 + 210 * f) * pi / 180  # de la +X prin spate la −X
    ring = []
    for y in (.566, .584, .603):
        p, n = hit(TUNIC, (2 * sin(a), y, 2 * cos(a)), (-sin(a), 0, -cos(a)))
        ring.append(p + n * .006)
    top = ring[-1] + Vector((sin(a), 0, cos(a))) * .002 + Vector((0, .007, 0))
    ring.append(top)
    rows.append(ring)
# grosime: fața exterioară și interioară
vs, fs = [], []
k = len(rows); h = len(rows[0])
for ring in rows:
    for p in ring:
        vs.append(tuple(p))
for ring, f in zip(rows, ANG):
    a = (75 + 210 * f) * pi / 180
    for p in ring:
        vs.append(tuple(p - Vector((sin(a), 0, cos(a))) * .004))
off = k * h
for i in range(k - 1):
    for j in range(h - 1):
        a0, a1 = i * h + j, (i + 1) * h + j
        fs.append((a0, a1, a1 + 1, a0 + 1))
        fs.append((off + a0 + 1, off + a1 + 1, off + a1, off + a0))
for i in range(k - 1):
    fs.append((i * h + h - 1, (i + 1) * h + h - 1, off + (i + 1) * h + h - 1, off + i * h + h - 1))
    fs.append((off + i * h, off + (i + 1) * h, (i + 1) * h, i * h))
for i in (0, k - 1):
    for j in range(h - 1):
        fs.append((i * h + j, i * h + j + 1, off + i * h + j + 1, off + i * h + j))
mesh('guler', vs, fs, GULER, torso)
# Cusătura casei: zigzag verde-cenușiu pe muchia gulerului, ca la Gavril.
zig = []
for i, ring in enumerate(rows):
    q = ring[2].lerp(ring[3], .5) if i % 2 else ring[1].lerp(ring[2], .5)
    a = (75 + 210 * ANG[i]) * pi / 180
    zig.append(tuple(q + Vector((sin(a), 0, cos(a))) * .0016))
tube('cusatura_guler', zig, .0017, LANA_SURA, torso, n=5)
# Capetele gulerului: câte un bumb de os cu bridă de in, sub falcă.
for side, f in ((1, 0), (-1, 1)):
    ring = rows[0] if f == 0 else rows[-1]
    a = (75 + 210 * f) * pi / 180
    c = ring[1].lerp(ring[2], .5) + Vector((sin(a), 0, cos(a))) * .004
    blob(f'bumb_guler{side}', c, (.0052, .0052, .0035), OS_, torso, seg=8, rings=5)

# Pieptul încheiat până sus: bumbi de os cu bride de in, sub barbă.
for i, y in enumerate((.505, .468, .431, .394)):
    p, n = hit(TUNIC, (0, y, 2), (0, 0, -1))
    c = p + n * .0045
    blob(f'bumb{i}', c, (.0068, .0068, .0042), OS_, torso, seg=8, rings=5)
    t = Vector((1, 0, 0))
    bride = [tuple(c + t * (.010 * s) + n * .001 + Vector((0, .0025 * (1 - s * s), 0))) for s in
             (-1, -.5, 0, .5, 1)]
    tube(f'brida{i}', bride, .0014, IN, torso, n=5)

# Șirul de socotit: covrigei uscați pe un șnur prins de vestă, pe partea −X.
# Trei deasupra nodului („de dat”), doi dedesubt („de luat”).
anchor, an = hit(TUNIC, (-.128, .492, 2), (0, 0, -1))
anchor += an * .006
blob('nod_agatatoare', anchor, (.0055, .0055, .0045), LANA_SURA, torso)
path = [anchor]
ys = [anchor.y - .006 * i for i in range(1, 27)]
for y in ys:
    p, n = hit(TUNIC, (-.131 + .0006 * (anchor.y - y) * 10, y, 2), (0, 0, -1))
    path.append(p + n * .016)
tube('snur_socotit', [tuple(p) for p in path], .0018, LANA_SURA, torso, n=6)
slots = [3, 6, 9, 17, 20]
for s, idx in enumerate(slots):
    p = path[idx]
    tdir = (path[idx + 1] - path[idx - 1]).normalized()
    _, n = hit(TUNIC, (p.x, p.y, 2), (0, 0, -1))
    side = tdir.cross(n).normalized()
    rad = .0128 + .001 * rng.uniform(-1, 1)
    twist_ring(f'covrigel{s}', p + n * .0005, side.lerp(n, .25).normalized(), tdir, lambda t, r=rad: r,
               .0040, torso, turns=6, n=48, skin=DEGET, salt=3)
mid = path[13]
blob('nod_socoteala', mid, (.0052, .0048, .0048), IN, torso)

# Peticul de pe spatele vestei (partea +X, deasupra brâului), cusut în pătrat cu in.
cx, cy, wdt, hgt = .085, .165, .050, .040
grid = []
for j in range(5):
    row = []
    for i in range(6):
        x = cx - wdt / 2 + wdt * i / 5
        y = cy - hgt / 2 + hgt * j / 4
        p, n = hit(TUNIC, (x, y, -2), (0, 0, 1))
        row.append((p + n * .0022, n))
    grid.append(row)
vs = [tuple(p) for row in grid for p, _ in row] + [tuple(p - n * .0016) for row in grid for p, n in row]
fs = []
W, H = 6, 5
for j in range(H - 1):
    for i in range(W - 1):
        a = j * W + i
        fs.append((a, a + 1, a + W + 1, a + W))
        fs.append((W * H + a + W, W * H + a + W + 1, W * H + a + 1, W * H + a))
for j in range(H - 1):
    for i in (0, W - 1):
        a = j * W + i
        fs.append((a, a + W, W * H + a + W, W * H + a) if i == 0 else (a + W, a, W * H + a, W * H + a + W))
for i in range(W - 1):
    for j in (0, H - 1):
        a = j * W + i
        fs.append((a + 1, a, W * H + a, W * H + a + 1) if j == 0 else (a, a + 1, W * H + a + 1, W * H + a))
mesh('petic_vesta', vs, fs, VESTA, torso)
edge = [grid[0][i] for i in range(W)] + [grid[j][W - 1] for j in range(1, H)] + \
       [grid[H - 1][i] for i in range(W - 2, -1, -1)] + [grid[j][0] for j in range(H - 2, 0, -1)]
for s, (p, n) in enumerate(edge):
    q, _ = edge[(s + 1) % len(edge)]
    inward = (Vector((cx, cy, p.z)) - p).normalized() * .004
    tube(f'impunsatura{s}', [tuple(p + n * .0012 - inward), tuple(p.lerp(q, .5) + n * .0012 + inward)],
         .0011, IN, torso, n=4)
# o cruce verde-cenușie în colț, semnul casei
p, n = grid[3][4]
for d in ((1, 1), (1, -1)):
    v = Vector((d[0] * .004, d[1] * .004, 0))
    tube(f'cruce{d[1]}', [tuple(p + n * .0013 - v), tuple(p + n * .0013 + v)], .0012, LANA_SURA, torso, n=4)

export(torso, 'camasa.glb')
print('Exportat', OUT)
