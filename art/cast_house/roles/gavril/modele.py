"""Straturile statice ale lui Gavril, pentru Blender 4.5 (modulul bpy).

python modele.py RIGLA [ținta]

RIGLA este dosarul scris de rigla.gd din actorul canonic al Munților
(plasele vizibile în spațiul articulațiilor head, torso și elbow_l), folosit
numai ca reper de montaj. Marginea glugii urmează cotele glugii `hood` din
folk.gd. GLB-urile exportate conțin doar geometria nouă, în metri, cu Y în
sus în Godot.
"""
from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
RIGLA = Path(ARGS[0])
ȚINTA = Path(ARGS[1]) if len(ARGS) > 1 else Path(__file__).resolve().parent

# Culori comune: lâna glugii, ața de in natural (pânza lui Sima) și firul
# verde-cenușiu de cusătură, același pe toate reparațiile.
IN_NATURAL = "c3aa82"
FIR = "4d5c5c"


def b(p):
    """Godot (x,y,z) -> Blender (x,-z,y)."""
    return Vector((p[0], -p[2], p[1]))


def g(v):
    return Vector((v.x, v.z, -v.y))


def liniar(c):
    c /= 255
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def material(name, color, roughness=.9):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = tuple(liniar(int(color[i:i + 2], 16)) for i in (0, 2, 4))
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    mat.diffuse_color = (*rgb, 1)
    return mat


def obiect(name, verts, faces, mat, smooth=True, recalc=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([b(v) for v in verts], [], faces)
    if recalc:
        hull = bmesh.new()
        hull.from_mesh(data)
        bmesh.ops.recalc_face_normals(hull, faces=list(hull.faces))
        hull.to_mesh(data)
        hull.free()
    data.update()
    data.materials.append(mat)
    for poly in data.polygons:
        poly.use_smooth = smooth
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def foaie(name, rows, mat, wrap=False, both=False):
    """Suprafață din rânduri de puncte Godot; cu both, și fața din spate."""
    n = len(rows[0])
    verts = [p for row in rows for p in row]
    faces = []
    for r in range(len(rows) - 1):
        a, c = r * n, (r + 1) * n
        for i in range(n if wrap else n - 1):
            j = (i + 1) % n
            faces.append((a + i, a + j, c + j, c + i))
    if both:
        m = len(verts)
        faces += [tuple(m + k for k in reversed(f)) for f in faces]
        verts = verts + verts
    return obiect(name, verts, faces, mat)


def cadre(path, lateral):
    """Cadre de-a lungul unei căi: tangentă, axa A (lateral) și axa B."""
    pts = [Vector(p) for p in path]
    out = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = Vector(lateral(p, t) if callable(lateral) else lateral)
        a = (side - side.dot(t) * t).normalized()
        out.append((p, t, a, t.cross(a)))
    return out


def tub(name, path, ra, rb, mat, sides=8, lateral=(0, 0, 1), caps=True):
    """Tub cu secțiune eliptică: ra pe axa laterală, rb pe cealaltă."""
    n = len(path)
    ra = ra if isinstance(ra, (list, tuple)) else [ra] * n
    rb = rb if isinstance(rb, (list, tuple)) else [rb] * n
    verts, faces = [], []
    for i, (p, _t, a, c) in enumerate(cadre(path, lateral)):
        for k in range(sides):
            w = k * tau / sides
            verts.append(tuple(p + ra[i] * cos(w) * a + rb[i] * sin(w) * c))
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((i * sides + k, i * sides + j, (i + 1) * sides + j, (i + 1) * sides + k))
    if caps:
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple(range((n - 1) * sides, n * sides)))
    return obiect(name, verts, faces, mat, recalc=True)


def nod(name, center, axis, radius, thick, mat, turns=3, lean=.0):
    """Nod rotunjit: câteva spire strânse în jurul funiei."""
    axis = Vector(axis).normalized()
    ref = Vector((1, 0, 0)) if abs(axis.x) < .9 else Vector((0, 0, 1))
    u = axis.cross(ref).normalized()
    v = axis.cross(u)
    steps = 26 * turns
    path = []
    for s in range(steps + 1):
        f = s / steps
        w = f * turns * tau
        bulge = radius * (.72 + .28 * sin(f * pi))
        h = (f - .5) * thick * 2 + lean * sin(w)
        path.append(tuple(Vector(center) + bulge * (cos(w) * u + sin(w) * v) + h * axis))
    return tub(name, path, radius * .55, radius * .55, mat, sides=7,
               lateral=lambda p, t: (Vector(p) - Vector(center)).normalized())


def arbore(path, prefix):
    bpy.ops.import_scene.gltf(filepath=str(path))
    imported = list(bpy.context.selected_objects)
    verts, tris = [], []
    for obj in imported:
        if obj.type != "MESH" or not obj.name.startswith(prefix) or not obj.data.vertices:
            continue
        mesh = obj.data
        mesh.calc_loop_triangles()
        base = len(verts)
        verts += [obj.matrix_world @ v.co for v in mesh.vertices]
        tris += [tuple(base + i for i in t.vertices) for t in mesh.loop_triangles]
    for obj in imported:
        bpy.data.objects.remove(obj, do_unlink=True)
    return BVHTree.FromPolygons(verts, tris, all_triangles=True)


def suprafață(tree, x, y, front=True):
    """Primul punct Godot al riglei pe raza paralelă cu Z (față sau spate)."""
    start = Vector((x, -1 if front else 1, y))
    hit = tree.ray_cast(start, Vector((0, 1 if front else -1, 0)))
    return None if hit[0] is None else g(hit[0])


def salvează(filename):
    for mat in list(bpy.data.materials):
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.materials[0] == mat]
        if len(objs) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()
        objs[0].name = mat.name
    ȚINTA.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(ȚINTA / filename), export_format="GLB",
                              export_animations=False, export_yup=True,
                              export_vertex_color="ACTIVE")


# ---------------------------------------------------------------- gluga.glb

def cale_tiv():
    """Marginea deschiderii glugii: de la falca din dreapta privitorului, peste frunte."""
    half = [(-.084, -.112, .075), (-.091, -.086, .072), (-.119, -.012, .0615),
            (-.140, .040, .053), (-.147, .070, .051), (-.1288, .130, .055),
            (-.112, .190, .059), (-.093, .224, .055), (-.050, .233, .053), (0, .234, .053)]
    full = half + [(-x, y, z) for x, y, z in reversed(half[:-1])]
    # Raze: subțire la falcă, groasă la frunte, unde tivul întors acoperă marginea veche.
    ra, rb = [], []
    for x, y, _z in full:
        top = max(0, min(1, (y - .15) / .07))
        jaw = max(0, min(1, (.0 - y) / .1))
        ra.append(.0305 + .0235 * top - .004 * jaw)
        rb.append(.0305 + .0170 * top - .003 * jaw)
    return full, ra, rb


def tiv_lateral(p, t):
    # Axa A stă în planul feței, perpendiculară pe margine.
    return Vector(t).cross(Vector((0, 0, 1)))


def punct_tiv(frames, ra, rb, s, w, extra):
    i = min(int(s), len(frames) - 2)
    f = s - i
    p0, t0, a0, c0 = frames[i]
    p1, t1, a1, c1 = frames[i + 1]
    p = p0.lerp(p1, f)
    a = a0.lerp(a1, f).normalized()
    c = c0.lerp(c1, f).normalized()
    r_a = ra[i] + (ra[i + 1] - ra[i]) * f + extra
    r_b = rb[i] + (rb[i + 1] - rb[i]) * f + extra
    return p + r_a * cos(w) * a + r_b * sin(w) * c


def gluga():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wool = material("Lână de glugă, tivul întors", "5d5c49")
    rubbed = material("Lână frecată de piatră", "8b8670")
    linen = material("Ață de in natural", IN_NATURAL)
    thread = material("Fir verde-cenușiu", FIR)

    path, ra, rb = cale_tiv()
    tub("Tiv rulat de glugă", path, ra, rb, wool, sides=14, lateral=tiv_lateral)
    frames = cadre(path, tiv_lateral)
    # În cadrul tivului, w = π privește în afară și w = 3π/2 în față.
    W0, WS = 3.20, 1.45

    # Locul ros, pe partea -X: o cârpitură țesută cu ață de in.
    s0, s1 = 2.2, 4.6
    rows = []
    for k in range(9):
        w = W0 + k * (WS / 8)
        rows.append([tuple(punct_tiv(frames, ra, rb, s0 + (s1 - s0) * j / 10, w, .0018)) for j in range(11)])
    foaie("Petic ros", rows, rubbed)
    for j in range(1, 10, 2):
        s = s0 + (s1 - s0) * j / 10
        line = [tuple(punct_tiv(frames, ra, rb, s, W0 + k * WS / 6, .0034)) for k in range(7)]
        tub("Fir de cârpitură", line, .0013, .0013, linen, sides=5)
    for k in (1, 3, 5, 7):
        w = W0 + k * WS / 8
        line = [tuple(punct_tiv(frames, ra, rb, s0 + (s1 - s0) * j / 8, w, .0040)) for j in range(9)]
        tub("Fir de cârpitură", line, .0012, .0012, linen, sides=5)
    # Trei împunsături de întărire la capătul de jos al locului ros.
    for k in range(3):
        w = W0 + .25 + k * .45
        a = punct_tiv(frames, ra, rb, s0 - .05, w, .0035)
        c = punct_tiv(frames, ra, rb, s0 + .35, w + .12, .0035)
        tub("Împunsătură de întărire", [tuple(a), tuple(c)], .0014, .0014, thread, sides=5)

    salvează("gluga.glb")


# ---------------------------------------------------------------- piept.glb

def pe_haină(tree, x, y, lift):
    hit = suprafață(tree, x, y)
    return (x, y, hit.z + lift)


def piept():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tree = arbore(RIGLA / "torso.glb", "torso__FittedTunic")
    cord = material("Șnur împletit de broască", "46585a")
    horn = material("Nasture de corn lustruit", "b19b74", .55)
    hemp = material("Funie de cânepă", "b79d74", .95)
    hemp_dark = material("Cânepă strânsă în nod", "9c8460", .95)
    patch = material("Bandă de lână nevopsită", "a99b7e")
    thread = material("Fir verde-cenușiu", FIR)

    # Două broaște de târg peste deschiderea hainei: stofă bună sub lâna de drum.
    for y0 in (.445, .375):
        loop = []
        for k in range(25):
            f = k / 24
            w = f * tau
            x = .088 - (.133 * (1 - cos(w)) / 2)
            y = y0 + .0068 * sin(w) * (1 + .4 * sin(w) ** 2)
            loop.append(pe_haină(tree, x, y, .0052))
        tub("Bucla broaștei", loop, .0026, .0026, cord, sides=6, caps=True)
        for side in (-1, 1):
            cx = side * .094
            for ang in (-1.0, 0.0, 1.0):
                d = Vector((side * cos(ang), sin(ang)))
                q = Vector((-d.y, d.x))
                pts = []
                for k in range(15):
                    w = k / 14 * tau
                    r = .0155 * (1 - cos(w)) / 2
                    o = r * d + .0042 * sin(w) * q
                    pts.append(pe_haină(tree, cx + o.x, y0 + o.y, .0048))
                tub("Treflă de șnur", pts, .0021, .0021, cord, sides=6)
        tog = [pe_haină(tree, x, y0, .0085) for x in (-.060, -.054, -.045, -.036, -.030)]
        tub("Nasture de corn", tog, [.0018, .0052, .0058, .0052, .0018], [.0014, .0044, .0048, .0044, .0014],
            horn, sides=10, lateral=(0, 1, 0))
        tub("Prinderea nasturelui", [pe_haină(tree, -.088, y0, .0048), pe_haină(tree, -.060, y0, .0056)],
            .0022, .0022, cord, sides=6)

    # Funia de la brâu: nodul mic marchează lungimea poliței, cel mare e capătul de apucat.
    x0 = -.108
    over = [pe_haină(tree, x0 + .010, .082, .010), pe_haină(tree, x0 + .006, .060, .012),
            pe_haină(tree, x0 + .002, .030, .013), pe_haină(tree, x0, .000, .013)]
    hang_z = over[-1][2]
    hang = [(x0 - .001, -.03, hang_z + .002), (x0 - .002, -.07, hang_z + .004),
            (x0 - .001, -.12, hang_z + .006), (x0 + .001, -.17, hang_z + .007),
            (x0 + .002, -.205, hang_z + .007)]
    behind = [pe_haină(tree, x0 + .030, .084, .006), pe_haină(tree, x0 + .018, .088, .009)]
    tub("Funie de cânepă", behind + over + hang, .0058, .0058, hemp, sides=8)
    nod("Nodul mic, de măsură", hang[1], (0, 1, 0), .0098, .006, hemp_dark, turns=2)
    nod("Nodul mare, de apucat", (x0 + .0015, -.188, hang_z + .007), (0, 1, 0), .0165, .012, hemp_dark, turns=3, lean=.002)
    for k in range(5):
        w = k * tau / 5
        start = Vector((x0 + .002 + .003 * cos(w), -.202, hang_z + .007 + .003 * sin(w)))
        end = start + Vector((.004 * cos(w), -.022 - .004 * (k % 2), .004 * sin(w)))
        tub("Fire destrămate", [tuple(start), tuple(start.lerp(end, .5) + Vector((0, 0, .001))), tuple(end)],
            [.0018, .0014, .0007], [.0018, .0014, .0007], hemp, sides=5)

    # Tivul hainei, ros pe partea -X și îmbrăcat cu o bandă nouă de lână.
    rows = []
    xs = [-.188 + i * (.058 / 12) for i in range(13)]
    for y, lift in ((-.404, .0035), (-.424, .0040), (-.441, .0038)):
        rows.append([pe_haină(tree, x, y, lift) for x in xs])
    bottom = [(p[0], -.448, p[2] - .004) for p in rows[-1]]
    under = [(p[0], -.449, p[2] - .016) for p in rows[-1]]
    foaie("Banda tivului", rows + [bottom, under], patch)
    for i in range(1, 12):
        x = xs[0] + (xs[-1] - xs[0]) * i / 12
        top = pe_haină(tree, x, -.408, .0052)
        low = pe_haină(tree, x + .0035, -.441, .0055)
        edge = (x + .005, -.4505, low[2] - .007)
        tub("Punct de surfilat", [top, low, edge], .0013, .0013, thread, sides=5)
    salvează("piept.glb")


# ---------------------------------------------------------------- cot.glb

def cot():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tree = arbore(RIGLA / "elbow_l.glb", "elbow_l__")
    patch = material("Petic de lână nevopsită", "a99b7e")
    edge = material("Margine răsucită", "8f8167")
    thread = material("Fir verde-cenușiu", FIR)
    cx, cy, hx, hy = -.006, -.030, .034, .046

    def at(u, v, lift):
        x, y = cx + hx * u, cy + hy * v
        hit = suprafață(tree, x, y, front=False)
        return (x, y, hit.z - lift)

    rows = []
    for j in range(11):
        v = -1 + 2 * j / 10
        span = (1 - v * v) ** .5
        rows.append([at(span * (-1 + 2 * i / 10), v, .0032) for i in range(11)])
    foaie("Petic la cot", rows, patch)
    rim = []
    for k in range(41):
        w = k / 40 * tau
        rim.append(at(.98 * cos(w), .98 * sin(w), .0040))
    tub("Marginea peticului", rim, .0023, .0023, edge, sides=6)
    for k in range(18):
        w = k / 18 * tau
        p = at(.80 * cos(w), .80 * sin(w), .0052)
        q = at(.80 * cos(w + .17), .80 * sin(w + .17), .0052)
        tub("Împunsătură", [p, q], .0012, .0012, thread, sides=5)
    salvează("cot.glb")


if __name__ == "__main__":
    gluga()
    piept()
    cot()
