"""Croiala Dobrei, ținătoarea Bolniței Sfântului Ilie din Munții de Sticlă.

Rulează cu Python și modulul bpy din Blender 4.5:
    python modele.py <rigle> <ieșire>
<rigle> vine din rigla.gd: plasele canonice ale actorului `glass/Dobra` în spațiul fiecărei
articulații. Croiala se lipește de ele, nu de măsuri ghicite. Toate măsurile sunt în metri,
în coordonatele Godot ale articulației (Y sus, +Z în față); conversia la Blender e (x,-z,y).

Patru piese, toate originale:
  naframa.glb  - broboada de lucru din in nealbit, legată peste marama de sărbătoare.
                 Tivul îndoit acoperă banda cu bănuți, nodul și cozile cad sub urechea stângă,
                 cârpitură pe tâmpla dreaptă.
  broboada.glb - șal de lână groasă încrucișat pe piept și prins sub brâu (stratul de frig)
                 și fașa curată cu dunga cenușie, împăturită pe umărul drept.
  buzunar.glb  - buzunar de pânză cusut pe șorț, în stânga, cu feși de schimb; un colț atârnă afară.
  manseta.glb  - mânecar de in legat peste mâneca cusută, pentru lucrul la paturi (ambele coate).
"""
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
import numpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

RULERS = Path(sys.argv[1])
OUT = Path(sys.argv[2])


# ---------------------------------------------------------------- materiale și plase

def material(name, color, roughness=.9):
    dye = bpy.data.materials.new(name)
    dye.use_nodes = True
    shader = dye.node_tree.nodes.get("Principled BSDF")
    rgb = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    shader.inputs["Base Color"].default_value = (
        *(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb), 1)
    shader.inputs["Roughness"].default_value = roughness
    return dye


def mesh(name, points, faces, dye, grain=0.0, thickness=0.0):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(dye)
    for polygon in data.polygons:
        polygon.use_smooth = True
    # Firul țesăturii: o variație mică de ton, la fel în toate piesele, ca să se poată uni.
    colors = data.color_attributes.new(name="Fibre", type="FLOAT_COLOR", domain="POINT")
    for color, (x, y, z) in zip(colors.data, points):
        ply = .94 + .04 * sin(930 * x + 170 * z) * cos(1100 * y + 71 * x) + .03 * sin(185 * x + 230 * z + 50 * y)
        shade = 1 - grain * (1 - ply)
        color.color = (shade, shade, shade, 1)
    if thickness:
        solid = obj.modifiers.new("Grosimea pânzei", "SOLIDIFY")
        solid.thickness = thickness
        solid.offset = 0
    return obj


def grid(name, rows, dye, grain=.8, thickness=.003, closed=False):
    """rows: listă de rânduri de puncte, toate de aceeași lungime."""
    n = len(rows[0])
    points = [p for row in rows for p in row]
    faces = []
    span = n if closed else n - 1
    for j in range(len(rows) - 1):
        for i in range(span):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    return mesh(name, points, faces, dye, grain, thickness)


def frames(points):
    tangents = []
    for i in range(len(points)):
        a = points[max(i - 1, 0)]
        b = points[min(i + 1, len(points) - 1)]
        tangents.append((b - a).normalized())
    up = Vector((0, 1, 0)) if abs(tangents[0].y) < .9 else Vector((1, 0, 0))
    normal = tangents[0].cross(up).normalized()
    result = []
    for t in tangents:
        normal = (normal - t * normal.dot(t)).normalized()
        result.append((t, normal, t.cross(normal).normalized()))
    return result


def tube(name, points, radius, dye, sides=8, closed=False, grain=.3):
    points = [Vector(p) for p in points]
    if closed:
        points = points + [points[0]]
    rows = []
    for k, (p, (t, n, b)) in enumerate(zip(points, frames(points))):
        r = radius(k / (len(points) - 1)) if callable(radius) else radius
        rows.append([p + (n * cos(tau * s / sides) + b * sin(tau * s / sides)) * r for s in range(sides)])
    obj = grid(name, [[tuple(v) for v in row] for row in rows], dye, grain, 0, closed=True)
    if not closed:  # capace
        data = obj.data
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(data)
        bm.verts.ensure_lookup_table()
        last = len(bm.verts) - sides
        bm.faces.new([bm.verts[i] for i in reversed(range(sides))])
        bm.faces.new([bm.verts[last + i] for i in range(sides)])
        bm.to_mesh(data)
        bm.free()
    return obj


def ball(name, centre, radii, dye, rings=7, segments=12, grain=.3):
    cx, cy, cz = centre
    rows = []
    for j in range(1, rings):
        e = -pi / 2 + pi * j / rings
        rows.append([(cx + radii[0] * cos(e) * sin(tau * i / segments), cy + radii[1] * sin(e),
                      cz + radii[2] * cos(e) * cos(tau * i / segments)) for i in range(segments)])
    obj = grid(name, rows, dye, grain, 0, closed=True)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    south = bm.verts.new((cx, -cz, cy - radii[1]))
    north = bm.verts.new((cx, -cz, cy + radii[1]))
    bm.verts.ensure_lookup_table()
    top = (rings - 2) * segments
    for i in range(segments):
        bm.faces.new((south, bm.verts[(i + 1) % segments], bm.verts[i]))
        bm.faces.new((north, bm.verts[top + i], bm.verts[top + (i + 1) % segments]))
    bm.to_mesh(obj.data)
    bm.free()
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def stitch(name, at, along, out, dye, length=.006, width=.0012):
    """Împunsătură de mână: un dreptunghi mic, puțin deasupra pânzei."""
    at, along, out = Vector(at), Vector(along).normalized(), Vector(out).normalized()
    side = along.cross(out).normalized()
    p = at + out * .0012
    corners = [p + along * a * length / 2 + side * s * width / 2 for a, s in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    lift = out * .0009
    points = [tuple(c) for c in corners] + [tuple(c + lift) for c in corners]
    faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    return mesh(name, points, faces, dye)


# ---------------------------------------------------------------- rigle

def ruler(name, keep):
    """Triunghiurile canonice alese din rigla `name`, în coordonate Godot."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(RULERS / f"{name}.glb"))
    parts = {}
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        data = obj.data
        data.calc_loop_triangles()
        points = [obj.matrix_world @ v.co for v in data.vertices]
        points = [Vector((p.x, p.z, -p.y)) for p in points]
        parts[obj.name] = (points, [tuple(t.vertices) for t in data.loop_triangles])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    chosen = {k: v for k, v in parts.items() if keep(k, v)}
    assert chosen, f"Rigla {name}: nicio plasă potrivită"
    return chosen


def tree(parts):
    points, triangles = [], []
    for p, t in parts.values():
        base = len(points)
        points += p
        triangles += [tuple(base + i for i in tri) for tri in t]
    return BVHTree.FromPolygons(points, triangles)


def bounds(points):
    return (Vector([min(p[i] for p in points) for i in range(3)]),
            Vector([max(p[i] for p in points) for i in range(3)]))


def outer(bvh, centre, direction, reach=.7):
    """Prima suprafață întâlnită venind din afară spre `centre` pe `direction`."""
    direction = direction.normalized()
    hit = bvh.ray_cast(centre + direction * reach, -direction, reach)
    if hit[0] is None or (hit[0] - centre).dot(direction) <= 0:
        return None
    return (hit[0] - centre).dot(direction)


def relax(values, rounds, wrap=True):
    """Netezește o hartă 2D de raze; None rămâne gol."""
    for _ in range(rounds):
        nxt = [row[:] for row in values]
        for j, row in enumerate(values):
            for i, v in enumerate(row):
                if v is None:
                    continue
                around = [v]
                for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    jj, ii = j + dj, i + di
                    if wrap:
                        ii %= len(row)
                    if 0 <= jj < len(values) and 0 <= ii < len(row) and values[jj][ii] is not None:
                        around.append(values[jj][ii])
                nxt[j][i] = sum(around) / len(around)
        values = nxt
    return values


def dilate(values):
    nxt = [row[:] for row in values]
    for j, row in enumerate(values):
        for i, v in enumerate(row):
            if v is None:
                continue
            for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                jj, ii = j + dj, (i + di) % len(row)
                if 0 <= jj < len(values) and values[jj][ii] is not None:
                    nxt[j][i] = max(nxt[j][i], values[jj][ii])
    return nxt


def boundary_loops(faces):
    count = {}
    for f in faces:
        for k in range(len(f)):
            e = (f[k], f[(k + 1) % len(f)])
            key = tuple(sorted(e))
            count[key] = count.get(key, 0) + 1
    edges = [e for e, c in count.items() if c == 1]
    links = {}
    for a, b in edges:
        links.setdefault(a, []).append(b)
        links.setdefault(b, []).append(a)
    loops, seen = [], set()
    for start in links:
        if start in seen:
            continue
        loop, prev, cur = [start], None, start
        seen.add(start)
        while True:
            options = [n for n in links[cur] if n != prev and n not in seen]
            if not options:
                break
            prev, cur = cur, options[0]
            seen.add(cur)
            loop.append(cur)
        loops.append(loop)
    return loops


# ---------------------------------------------------------------- broboada de lucru (cap)

def head():
    parts = ruler("head", lambda k, v: k.startswith("head") and "SculptedHead" not in k
                  and "dab26a" not in k and "bf9466" not in k)
    plain = [k for k in parts if "-ffffff" in k]
    # Marama e plasa albă cea mai înaltă; calota de păr de sub ea nu intră în tipar.
    marama = max(plain, key=lambda k: bounds(parts[k][0])[1].y)
    for k in plain:
        if k != marama:
            parts.pop(k)
    bvh = tree(parts)
    tails = ruler("head", lambda k, v: k.startswith("head") and "dab26a" in k)

    linen = material("In nealbit de lucru", "c4b79c")
    fold = material("Tiv îndoit", "b2a487")
    thread = material("Ață roșcată", "80554d")
    darn = material("Cârpitură", "d6ccb6")
    darn_thread = material("Ață de cârpit", "80554d")

    centre = Vector((0, .105, -.015))
    na, ne = 112, 56
    elev = [-1.08 + (1.53 + 1.08) * j / ne for j in range(ne + 1)]
    dirs = [[Vector((sin(tau * i / na) * cos(e), sin(e), cos(tau * i / na) * cos(e))) for i in range(na)] for e in elev]
    radius = [[outer(bvh, centre, d) for d in row] for row in dirs]
    # Creștetul maramei e o calotă închisă: razele care trec printr-un vârf de plasă se umplu
    # din vecini, ca broboada să nu aibă găuri acolo unde marama n-are.
    # Golurile dintre bănuți și fereastra feței se umplu la fel; fereastra se taie apoi după poziție.
    for _ in range(40):
        for j, e in enumerate(elev):
            for i in range(na):
                if radius[j][i] is None:
                    near = [radius[jj][ii % na] for jj, ii in ((j - 1, i), (j + 1, i), (j, i - 1), (j, i + 1))
                            if 0 <= jj <= ne and radius[jj][ii % na] is not None]
                    if near:
                        radius[j][i] = sum(near) / len(near)
    radius = relax(dilate(dilate(radius)), 3)

    def keep(p):
        if p.y < -.088:
            return False
        if p.z > .07 and p.y < .188:
            return False  # fereastra feței: ochi, pleoape, gură
        if p.y < .07 and p.z > -.03 and abs(p.x) < .128:
            return False  # sub bărbie rămâne gâtul liber: broboada nu e gimpă de călugăriță
        return True

    points, index = [], {}
    for j, row in enumerate(dirs):
        for i, d in enumerate(row):
            r = radius[j][i]
            if r is None:
                continue
            p = centre + d * (r + .0095)
            # Falduri moi care pornesc de sub creștet și se adâncesc spre poale.
            fall = min(1, max(0, (.2 - p.y) / .25))
            p += d * (.0042 * fall * sin(9 * tau * i / na + .7) + .0018 * fall * sin(23 * tau * i / na))
            # Pânza moale cade puțin sub propria greutate pe lateral și la ceafă.
            if p.y < .12:
                p += Vector((0, 0, -.004)) * (.12 - p.y) / .2
            if keep(p):
                index[(j, i)] = len(points)
                points.append(p)
    pole = len(points)
    points.append(centre + Vector((0, 1, 0)) * (max(r for r in radius[-1] if r) + .0095))
    faces = []
    for j in range(ne):
        for i in range(na):
            q = [(j, i), (j, (i + 1) % na), (j + 1, (i + 1) % na), (j + 1, i)]
            if all(k in index for k in q):
                faces.append(tuple(index[k] for k in q))
    for i in range(na):
        a, b = (ne, i), (ne, (i + 1) % na)
        if a in index and b in index:
            faces.append((index[a], index[b], pole))
    # Marginea tăiată se netezește de-a lungul ei, ca tivul să curgă fără trepte.
    loops = [loop for loop in boundary_loops(faces) if len(loop) >= 6]
    for _ in range(6):
        for loop in loops:
            closed = (points[loop[0]] - points[loop[-1]]).length < .03
            moved = {}
            for k, i in enumerate(loop):
                if not closed and k in (0, len(loop) - 1):
                    continue
                a, b = loop[k - 1], loop[(k + 1) % len(loop)]
                moved[i] = points[i] * .5 + (points[a] + points[b]) * .25
            for i, p in moved.items():
                points[i] = p
    mesh("Broboada de lucru", [tuple(p) for p in points], faces, linen, grain=.9, thickness=.0032)

    # Tivul: pe frunte e îndoit gros, peste banda cu bănuți; în rest e un tiv mărunt.
    for n, loop in enumerate(loops):
        ring = [points[i] for i in loop]
        if (ring[0] - ring[-1]).length < .03:
            ring.append(ring[0])
        sizes = [.0062 if p.z > .02 and p.y > .15 else .0034 for p in ring]
        tube(f"Tiv {n}", ring, lambda t, sizes=sizes: sizes[round(t * (len(sizes) - 1))], fold, sides=7)
        # Împunsături pe tivul frunții.
        for k in range(1, len(ring) - 1, 3):
            p = ring[k]
            if p.z > .04 and p.y > .16:
                out = (p - centre).normalized()
                stitch("Împunsătură", p + out * .005, ring[k + 1] - ring[k - 1], out, thread, .0055)

    # Cârpitura de pe tâmpla dreaptă: un petic pătrat cu fire încrucișate.
    a0, e0 = 1.72, .32
    patch_rows = []
    for v in range(6):
        row = []
        for u in range(6):
            a = a0 + (u - 2.5) * .075
            e = e0 + (v - 2.5) * .085
            d = Vector((sin(a) * cos(e), sin(e), cos(a) * cos(e)))
            r = outer(bvh, centre, d) or .16
            row.append(tuple(centre + d * (r + .0145)))
        patch_rows.append(row)
    grid("Cârpitura de pe tâmplă", patch_rows, darn, .5, .0015)
    for k in range(1, 5):
        for line in ([patch_rows[k][0], patch_rows[k][5]], [patch_rows[0][k], patch_rows[5][k]]):
            tube("Fir de cârpit", [Vector(line[0]) + (Vector(line[0]) - centre).normalized() * .0012,
                                   Vector(line[1]) + (Vector(line[1]) - centre).normalized() * .0012],
                 .0009, darn_thread, sides=5)

    # Cozile broboadei, legate sub urechea stângă: învelesc cozile maramei de sărbătoare.
    for n, (pts, _) in enumerate(sorted(tails.values(), key=lambda v: bounds(v[0])[0].x)):
        arr = numpy.array([tuple(p) for p in pts])
        mid = arr.mean(axis=0)
        w, vec = numpy.linalg.eigh(numpy.cov((arr - mid).T))
        axis_up = Vector(vec[:, 2])
        side_a, side_b = Vector(vec[:, 1]), Vector(vec[:, 0])
        proj = (arr - mid) @ vec
        lo, hi = proj[:, 2].min(), proj[:, 2].max()
        sign = 1 if axis_up.y > 0 else -1
        start, end = (hi, lo) if sign > 0 else (lo, hi)
        start, end = start + sign * .010, end - sign * .012  # de sub nod până sub vârful cozii vechi
        rows = []
        steps = 9
        for s in range(steps + 1):
            t = s / steps
            h = start + (end - start) * t
            near = numpy.abs(proj[:, 2] - h) < (hi - lo) * .2
            sel = proj[near] if near.any() else proj
            ra = numpy.abs(sel[:, 1]).max() + .0065
            rb = numpy.abs(sel[:, 0]).max() + .0055
            flare = 1 + .25 * t * t
            centre_t = Vector(mid) + axis_up * h
            ring = []
            for i in range(14):
                a = tau * i / 14
                wobble = 1 + .06 * sin(3 * a + n) * t
                ring.append(tuple(centre_t + side_a * cos(a) * ra * flare * wobble
                                  + side_b * sin(a) * rb * (1 - .25 * t) * wobble))
            rows.append(ring)
        grid(f"Coada broboadei {n}", rows, linen, .9, 0, closed=True)
        tube(f"Tivul cozii {n}", [Vector(p) for p in rows[-1]] + [Vector(rows[-1][0])], .0025, fold, sides=5)


# ---------------------------------------------------------------- șalul și fașa (piept)

def catmull(points, samples):
    pts = [Vector(p) for p in points]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    result = []
    for s in range(samples + 1):
        t = s / samples * (len(pts) - 3)
        k = min(int(t), len(pts) - 4)
        u = t - k
        p0, p1, p2, p3 = pts[k:k + 4]
        result.append(.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                            + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u))
    return result


def drape(bvh, axis_top, path, width, lift, across=7, samples=46, bump=None):
    """Panglică lipită de trup: fiecare punct e proiectat pe cea mai apropiată suprafață."""
    line = catmull(path, samples)

    def land(p, extra):
        hit = bvh.find_nearest(p)
        q, n = hit[0], hit[1]
        ref = Vector((0, min(q.y, axis_top), 0))
        if n.dot(q - ref) < 0:
            n = -n
        return q + n * ((lift(q) if callable(lift) else lift) + extra), n

    rows = []
    for k, p in enumerate(line):
        q, n = land(p, 0)
        t = (line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)]).normalized()
        side = t.cross(n).normalized()
        row = []
        for s in range(across):
            u = -1 + 2 * s / (across - 1)
            extra = bump(p) if bump else 0
            # Lâna groasă face o muchie rotunjită: marginile coboară spre trup.
            extra += .0035 * (1 - u * u)
            r, _ = land(p + side * u * width / 2, extra)
            row.append(r)
        rows.append(row)
    for _ in range(3):  # netezire pe lungime
        rows = [rows[0]] + [[(rows[k - 1][s] + rows[k][s] * 2 + rows[k + 1][s]) / 4 for s in range(across)]
                            for k in range(1, len(rows) - 1)] + [rows[-1]]
    return rows


def torso():
    parts = ruler("torso", lambda k, v: k.startswith("torso") and ("FittedTunic" in k or "ShoulderCap" in k))
    bvh = tree(parts)
    wool = material("Lână de oaie, groasă", "857767")
    border = material("Vârstă de lână neagră", "4d433c")
    line = material("Fir de lână albă", "b9aa8c")
    clean = material("Fașă curată", "e4ddcd")
    grey = material("Dunga cenușie", "7f7f7a")

    crossing = Vector((0, .33, .19))
    bump = lambda p: .0085 * exp(-((p - crossing).length / .075) ** 2)
    bands = [
        # din spatele umărului drept, peste piept, sub brâu la stânga
        ([(.15, .565, -.165), (.155, .638, -.03), (.135, .575, .145), (.06, .42, .19), (-.04, .25, .195),
          (-.105, .10, .19), (-.125, .028, .182)], 0.0, "Șal, aripa dreaptă"),
        ([(-.15, .565, -.165), (-.155, .638, -.03), (-.135, .575, .145), (-.06, .42, .19), (.04, .25, .195),
          (.105, .10, .19), (.125, .028, .182)], 1.0, "Șal, aripa stângă"),
    ]
    for path, over, name in bands:
        rows = drape(bvh, .47, path, .105, .0085, bump=bump if over else None)
        if not over:
            right_wing = [row[len(row) // 2] for row in rows]
        grid(name, [[tuple(p) for p in row] for row in rows], wool, 1.0, .0055)
        for s, dye, r in ((0, border, .0036), (len(rows[0]) - 1, border, .0036)):
            tube(name + " · vârstă", [row[s] for row in rows], r, dye, sides=6)
        tube(name + " · fir", [row[1] + (row[1] - row[0]) * .2 for row in rows], .0014, line, sides=5)
        # Capătul vârât sub brâu: o cută strânsă.
        end = rows[-1]
        tube(name + " · cută", [p + Vector((0, -.004, .002)) for p in end], .0042, wool, sides=6)

    # Fașa curată, împăturită în patru, pe umărul drept, peste șal.
    path = [(.172, .53, -.178), (.175, .645, -.02), (.168, .565, .158), (.162, .44, .196), (.158, .385, .2)]
    near = lambda q: min((q - c).length for c in right_wing)
    rows = drape(bvh, .47, path, .052, lambda q: .0105 + .0105 * exp(-(near(q) / .05) ** 2), across=5, samples=30)
    grid("Fașa de pe umăr", [[tuple(p) for p in row] for row in rows], clean, .35, .006)
    stripe = [row[1] + (row[2] - row[1]) * .5 for row in rows]
    out = [(row[2] - Vector((0, .47, 0))).normalized() for row in rows]
    tube("Dunga cenușie", [p + o * .0034 for p, o in zip(stripe, out)], .0027, grey, sides=6)
    # Capetele împăturite: două straturi trepte.
    for row in (rows[-1], rows[0]):
        tube("Pliul fașei", row, .0045, clean, sides=6)


# ---------------------------------------------------------------- buzunarul cu feși (șold)

def hips():
    parts = ruler("hips", lambda k, v: k.startswith("hips") and "PleatedSkirt" in k)
    bvh = tree(parts)
    cloth = material("Pânză de buzunar", "b3a586")
    cord = material("Șnur roșcat", "80554d")
    clean = material("Feși de schimb", "e4ddcd")
    grey = material("Dunga cenușie", "7f7f7a")

    # Cusut pe șorț, în stânga feței, sub mâna care ține fașa și departe de mâna liberă.
    facing = Vector((-.36, 0, .93)).normalized()
    side = Vector((0, 1, 0)).cross(facing).normalized()  # spre față-dreapta, pe orizontală
    up = Vector((0, 1, 0))
    top_y, height, half = -.105, .13, .056

    def skin(u, v, extra=0.0):
        """Punctul de pe fustă din dreptul (u,v) al buzunarului, plus o depărtare."""
        guess = Vector((0, top_y - v * height, 0)) + side * u * half
        r = outer(bvh, Vector((0, guess.y, 0)) + side * u * half, facing) or .22
        return Vector((0, guess.y, 0)) + side * u * half + facing * (r + extra)

    rows = []
    for j in range(13):
        v = j / 12
        row = []
        for i in range(15):
            u = -1 + 2 * i / 14
            belly = .032 * sqrt(max(0, 1 - u * u)) * sin(pi * min(1, v * 1.15 + .05)) ** .6
            sag = .006 * (1 - u * u) * v
            p = skin(u * (1 - .08 * v * v), v, .0075 + belly)
            row.append(tuple(p - up * sag))
        rows.append(row)
    grid("Buzunarul de la șold", rows, cloth, .9, .0035)
    # Gura buzunarului: tiv și șnur.
    lip = [Vector(p) for p in rows[0]]
    tube("Gura buzunarului", lip, .0042, cloth, sides=6)
    tube("Șnurul gurii", [p + up * .003 + facing * .002 for p in lip], .0017, cord, sides=5)
    ball("Nodul șnurului", tuple(lip[2] + up * .004 + facing * .004), (.0055, .005, .005), cord, 5, 8)
    for k, dx in enumerate((-.006, .004)):
        tube("Capăt de șnur", [lip[2] + facing * .004, lip[2] + facing * .007 + side * dx - up * (.018 + .005 * k)],
             .0016, cord, sides=5)
    # Cusătura de pe margini.
    for j in range(1, 12, 2):
        for i in (0, 14):
            p, q = Vector(rows[j][i]), Vector(rows[j + 1][i])
            stitch("Cusătură de buzunar", p, q - p, facing, cord, .006)

    # Trei feși împăturite stau drepte în buzunar.
    for n, (u, tilt, rise) in enumerate(((-.42, -.08, .024), (.02, .05, .03), (.44, .13, .019))):
        base = Vector(rows[0][int((u + 1) * 7)]) - facing * .016
        w, t, h = .036, .011, .05
        across = (side * cos(tilt) + up * sin(tilt)).normalized()
        lift = (up - across * up.dot(across)).normalized()
        corners = []
        for dy in (-h + rise, rise):
            for dx, dz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                corners.append(tuple(base + across * dx * w / 2 + facing * dz * t / 2 + lift * dy))
        faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
        mesh(f"Fașă de schimb {n}", corners, faces, clean, .3)
        top = base + lift * rise
        tube("Dunga cenușie", [top + across * -w * .45 + facing * (t / 2 + .0012) - lift * .006,
                               top + across * w * .45 + facing * (t / 2 + .0012) - lift * .006], .0022, grey, sides=5)
    # Colțul lăsat afară: un capăt de fașă cade peste gura buzunarului.
    root = Vector(rows[0][9])
    flap = []
    for j in range(7):
        v = j / 6
        drop = skin(.32, v * .34, .0075 + .034 + .006 - .02 * v)
        centre = root.lerp(drop, v) + facing * .006 * sin(pi * v) + up * .012 * (1 - v)
        width = .034 * (1 - .55 * v)
        flap.append([tuple(centre + side * width * (-1 + 2 * i / 4)) for i in range(5)])
    grid("Colțul fașei", flap, clean, .3, .003)
    tube("Dunga cenușie pe colț", [Vector(r[1]) + facing * .0026 for r in flap], .0019, grey, sides=5)


# ---------------------------------------------------------------- mânecarul (cot)

def elbow():
    parts = ruler("elbow_r", lambda k, v: k.startswith("elbow_r__") and ("SundayLower" in k or "ElbowCap" in k))
    bvh = tree(parts)
    linen = material("In de mânecar", "b8ab92")
    fold = material("Tiv de mânecar", "a7987d")
    cord = material("Șnur de legat", "6b5a4c")
    rows = []
    ys = [-.018 - (.252 - .018) * j / 20 for j in range(21)]
    n = 24
    radii = [[outer(bvh, Vector((0, y, .012)), Vector((sin(tau * i / n), 0, cos(tau * i / n))), .4) or .07
              for i in range(n)] for y in ys]
    radii = relax(dilate(radii), 2)
    for j, y in enumerate(ys):
        t = j / 20
        row = []
        for i in range(n):
            a = tau * i / n
            r = radii[j][i] + .0075
            # Încrețit sub șnurul de sus, falduri care se deschid spre încheietură.
            r += (.0045 * (1 - t) ** 3) * sin(12 * a) + .003 * t * sin(5 * a + 1.3)
            if t < .12:
                r -= .006 * (1 - t / .12)
            row.append((r * sin(a), y - .006 * t * cos(a), .012 + r * cos(a)))
        rows.append(row)
    grid("Mânecar de in", rows, linen, .85, .0032, closed=True)
    lo = [Vector(p) for p in rows[-1]]
    tube("Tivul răsfrânt", lo + [lo[0]], .0055, fold, sides=7)
    hi = [Vector(p) for p in rows[2]]
    tie = [Vector((p.x, p.y, p.z)) * 1.0 + (Vector((p.x, 0, p.z - .012)).normalized() * .0035) for p in hi]
    tube("Șnurul de sus", tie + [tie[0]], .0023, cord, sides=6)
    knot = max(tie, key=lambda p: p.z)
    ball("Nodul mânecarului", tuple(knot + Vector((0, 0, .004))), (.0065, .0055, .0055), cord, 5, 8)
    for k, dx in enumerate((-.012, .011)):
        tube("Capăt de șnur", [knot, knot + Vector((dx, -.022 - .006 * k, .006))], .0019, cord, sides=5)


# ---------------------------------------------------------------- export

def export(filename, build, title):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    pieces = [o for o in bpy.context.collection.objects if o.type == "MESH"]
    for piece in pieces:
        bpy.context.view_layer.objects.active = piece
        for modifier in list(piece.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        piece.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    bpy.context.object.name = title
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / filename), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_vertex_color="ACTIVE",
                              export_animations=False, export_skins=False, export_morph=False,
                              export_cameras=False, export_lights=False)
    print("Exportat", filename, len(bpy.context.object.data.polygons), "fețe")


if __name__ == "__main__":
    export("naframa.glb", head, "Broboada de lucru peste maramă")
    export("broboada.glb", torso, "Șal de lână și fașa de pe umăr")
    export("buzunar.glb", hips, "Buzunarul cu feși de schimb")
    export("manseta.glb", elbow, "Mânecar de in")
