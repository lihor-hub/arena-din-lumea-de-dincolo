#!/usr/bin/env python3
"""Character art fit corrections on top of Cast House Stage 2 (a40ab48 + handoff).

Seven roles, art-only: overlay GLBs in godot/atelier/cast_house/generated/ and the
matching paths in godot/atelier/cast_house/index.gd.  Nothing else is touched.

  costea/court   head : earmuff temple slabs + head collar removed; flush grey temples
                 torso: suman re-tailored onto the body (V-neck clears hood lappets),
                        low back collar, placket/buttons/pocket/coin re-seated
  toma/beyond    elbow_r: original white band moved above the wrist and fitted to the
                        forearm, compact knot + short tails; Stage 2 ring removed
                 wrist_r: (new layer) hammer held across the palm, follows the hand
                 head : crown patch + stitches seated flush on the cap
  logofat        head : clerk cap crown widened/raised over the base boyar cap
  gavril/glass   head : hood ear flaps get a wool skin outside the cheeks; worn patch
                        and threads lifted above the cowl (rolled rim unchanged)
                 torso: cowl rim lowered clear of the hood
  serban/copper  head : brim + band seated on the cap crown
                 torso: apron, bib, straps and waist strap fitted to the body
                 elbow_r: Stage 2 flared gauntlet removed, the original guard slimmed
                        to the forearm (burnt stripe "Dunga arsa" visible again)
  radu           torso (vale, interior): bell mantle replaced by a fitted capelet
  ionut/trace    ground: sack separated from the crate, flour dust off the plank

Run from the repository root with Blender 4.5 as a Python module (bpy):
    python refine_art_fixes.py                      # defaults: --godot godot
    python refine_art_fixes.py --godot godot --geom <dir with *.json.gz>
All paths are relative to the current directory unless absolute.  Inputs are the
Stage 2 GLBs named in index.gd and the runtime base geometry in geom/ (exported
from the a40ab48 actors by export_actors.gd).  Output GLBs are named
<role>_<sha256[:20]>.glb like the rest of the Cast House.  A manifest with every
old -> new path, byte size and triangle count is written next to this script
unless --manifest is given.  Each fitted part is checked against the base body on
its exported triangles ("clip ..." lines in the log); remaining crossings are
stepped out 1 mm at a time (resolve()).  Output is byte-deterministic.
"""
import argparse, gzip, hashlib, json, math, os, pathlib, re, sys
if os.environ.get('PYTHONHASHSEED') != '0':   # the glTF exporter iterates sets: pin hashing for byte-identical GLBs
    os.execve(sys.executable, [sys.executable] + sys.argv, dict(os.environ, PYTHONHASHSEED='0'))
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve().parent
ap = argparse.ArgumentParser()
ap.add_argument('--godot', default='godot')
ap.add_argument('--geom', default=str(HERE / 'geom'))
ap.add_argument('--manifest', default=str(HERE / 'refine_manifest.json'))
ap.add_argument('--only', default='', help='comma list of role/socket to run (debug)')
ap.add_argument('--keep-old', action='store_true', help='do not delete superseded GLBs')
args = ap.parse_args([a for a in sys.argv[1:] if a != '--'] if '--' not in sys.argv else sys.argv[sys.argv.index('--') + 1:])
GODOT = pathlib.Path(args.godot)
GEN = GODOT / 'atelier/cast_house/generated'
INDEX = GODOT / 'atelier/cast_house/index.gd'
GEOM = pathlib.Path(args.geom)
RES = 'res://atelier/cast_house/generated/'

# ---------------------------------------------------------------- coordinates
# Godot (x, y, z) Y-up  <->  Blender (x, -z, y) Z-up (glTF importer convention)
def g2b(p): return Vector((p[0], -p[2], p[1]))
def b2g(v): return np.array((v[0], v[2], -v[1]))

# ---------------------------------------------------------------- scene utils
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def import_glb(fn):
    reset()
    bpy.ops.import_scene.gltf(filepath=str(GEN / fn))
    for o in list(bpy.context.scene.objects):
        if o.type == 'MESH':
            o.select_set(True); bpy.context.view_layer.objects.active = o
    if bpy.context.selected_objects:
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.select_all(action='DESELECT')
    return {o.name: o for o in bpy.context.scene.objects if o.type == 'MESH'}

def obj(name):
    return bpy.data.objects[name]

def remove(*names):
    for n in names:
        o = bpy.data.objects.get(n)
        if o is None: raise KeyError(f'expected Stage 2 node {n!r}')
        bpy.data.objects.remove(o, do_unlink=True)

def mat(name, hex_rgb, rough=0.88, metal=0.0):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    c = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c]
    b.inputs['Base Color'].default_value = (*lin, 1.0)
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    return m

def mesh_obj(name, verts_g, faces, material, smooth=True, helper=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([g2b(v) for v in verts_g], [], [tuple(f) for f in faces])
    me.update()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    if material is not None: o.data.materials.append(material)
    for p in o.data.polygons: p.use_smooth = smooth
    if helper: o['helper'] = True; o.hide_render = True
    return o

def fix_normals(o, outward_from=None):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if outward_from is not None:
        c = g2b(outward_from); s = sum((f.calc_center_median() - c).dot(f.normal) * f.calc_area() for f in bm.faces)
        if s < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(o.data); bm.free(); o.data.update()

def apply_mod(o, kind, **kw):
    m = o.modifiers.new(kind.lower(), kind)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)

def shrinkwrap(o, target, offset, mode='OUTSIDE_SURFACE'):
    apply_mod(o, 'SHRINKWRAP', target=target, wrap_method='NEAREST_SURFACEPOINT', wrap_mode=mode, offset=offset)

def smooth(o, factor=0.5, iterations=4):
    apply_mod(o, 'SMOOTH', factor=factor, iterations=iterations)

def solidify(o, thickness):
    apply_mod(o, 'SOLIDIFY', thickness=thickness, offset=1.0, use_even_offset=True, use_rim=True)

def verts_g(o):
    return np.array([b2g(o.matrix_world @ v.co) for v in o.data.vertices])

def set_verts_g(o, arr):
    for v, p in zip(o.data.vertices, arr): v.co = g2b(p)
    o.data.update()

def tree(*objs):
    vs, fs, off = [], [], 0
    for o in objs:
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        fs += [tuple(i + off for i in p.vertices) for p in o.data.polygons]; off += len(o.data.vertices)
    return BVHTree.FromPolygons(vs, fs, epsilon=0.0)

def clip(label, o, *targets):
    """Self-check printed to the log: triangle-intersection pairs of `o` with `targets` (rest pose)."""
    triangulate(o); pairs = tree(o).overlap(tree(*targets)); n = len(pairs)
    print(f'clip {label}: {o.name} x {"+".join(t.name for t in targets)} = {n}')
    if n and os.environ.get('CLIP_DEBUG'):
        polys = sorted({i for i, _ in pairs}); c = np.array([b2g(o.matrix_world @ o.data.polygons[i].center) for i in polys])
        print('   at', np.round(c[:: max(1, len(c) // 12)], 3).tolist())
    return n

def resolve(o, targets, direction='normal', step=0.001, iters=15):
    """Remove residual triangle crossings: vertices of `o`'s crossing polygons step
    outward (`direction`: 'normal' = target's nearest normal, 'radial' = away from
    the socket Y axis, 'front' = +Z) by `step` until no crossing is left (or `iters`)."""
    triangulate(o)                       # the exported triangles, so the check is exact
    tt = tree(*targets)
    for it in range(iters):
        pairs = tree(o).overlap(tt)
        if not pairs: break
        vids = sorted({v for i, _ in pairs for v in o.data.polygons[i].vertices})
        mw = o.matrix_world; mi = mw.inverted()
        for vi in vids:
            w = mw @ o.data.vertices[vi].co
            if direction == 'front':
                dv = g2b((0.0, 0.0, 1.0))
            elif direction == 'radial':
                g = b2g(w); d = np.array((g[0], 0.0, g[2])); d /= np.linalg.norm(d) + 1e-12; dv = g2b(d)
            else:
                loc, n, _, _ = tt.find_nearest(w); dv = n.normalized()
            o.data.vertices[vi].co = mi @ (w + Vector(dv) * step)
        o.data.update()
    return len(tree(o).overlap(tt))

def triangulate(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='FIXED', ngon_method='EAR_CLIP')
    bm.to_mesh(o.data); bm.free(); o.data.update()

def ray(t, origin_g, dir_g):
    loc, n, i, d = t.ray_cast(g2b(origin_g), g2b(dir_g).normalized())
    return None if loc is None else (b2g(loc), b2g(n))

def nearest(t, p_g):
    loc, n, i, d = t.find_nearest(g2b(p_g))
    return b2g(loc), b2g(n), d

def translate(o, d):
    set_verts_g(o, verts_g(o) + np.asarray(d))

def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)

# ---------------------------------------------------------------- base geometry
_GEOM = {}
def base(label, socket, *patterns, name=None, parts_of=None):
    """Helper object (not exported) with the named base parts of a runtime actor
    that hang under socket `parts_of` (default: the same socket), expressed in
    the overlay socket's space."""
    if label not in _GEOM:
        _GEOM[label] = json.loads(gzip.decompress((GEOM / f'{label}.json.gz').read_bytes()))
    g = _GEOM[label]; a = g['sockets'][socket]
    M = np.eye(4); M[:3, :3] = np.array(a[:9]).reshape(3, 3).T; M[:3, 3] = a[9:12]; Mi = np.linalg.inv(M)
    vs, fs, off = [], [], 0
    for k, d in g['geo'].items():
        _, psock, part = k.split('__')[:3]
        if psock != (parts_of or socket): continue
        if not any(re.fullmatch(p, part) for p in patterns): continue
        v = np.array(d['v'], float).reshape(-1, 3); v = (Mi[:3, :3] @ v.T).T + Mi[:3, 3]
        f = np.array(d['i'], int).reshape(-1, 3)[:, ::-1] + off   # Godot CW -> CCW
        vs.append(v); fs.append(f); off += len(v)
    if not vs: raise KeyError(f'{label}/{socket}: no base part matches {patterns}')
    v = np.concatenate(vs); f = np.concatenate(fs)
    o = mesh_obj(name or f'_base_{socket}', v, f, None, helper=True)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
    return o

# ---------------------------------------------------------------- generators
def loft(name, rows, material, cols=40, closed=True, cap_top=False):
    """rows: list of (y, rx, rz, cx, cz, a0) in Godot socket space; a0 = half front
    opening in radians around +Z (0 = closed ring)."""
    V, F = [], []
    ncol = cols if closed else cols + 1
    for (y, rx, rz, cx, cz, a0) in rows:
        for i in range(ncol):
            if closed: a = 2 * math.pi * i / cols
            else: a = a0 + (2 * math.pi - 2 * a0) * i / cols
            V.append((cx + rx * math.sin(a), y, cz + rz * math.cos(a)))
    for r in range(len(rows) - 1):
        for i in range(cols):
            i2 = (i + 1) % ncol if closed else i + 1
            F.append((r * ncol + i, r * ncol + i2, (r + 1) * ncol + i2, (r + 1) * ncol + i))
    if cap_top and closed:
        top = len(rows) - 1; c = len(V); y, rx, rz, cx, cz, _ = rows[-1]; V.append((cx, y, cz))
        for i in range(cols): F.append((top * ncol + i, top * ncol + (i + 1) % ncol, c))
    return mesh_obj(name, V, F, material)

def ribbon(name, pts_g, width, thick, material, t_surface, offset=0.004, samples=24):
    """Flat strap lying on a surface: Catmull-Rom path through pts_g projected onto
    t_surface, `offset` above it, `width` wide, `thick` thick."""
    P = [np.array(p, float) for p in pts_g]
    path = []
    for s in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(s - 1, 0)], P[s], P[s + 1], P[min(s + 2, len(P) - 1)]
        for k in range(samples):
            t = k / samples
            path.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    path.append(P[-1])
    on, nn = [], []
    for p in path:
        q, n, _ = nearest(t_surface, p)
        if np.dot(p - q, n) < 0 and np.linalg.norm(p - q) > 1e-6: n = -n  # keep the side the path is on
        on.append(q); nn.append(n / (np.linalg.norm(n) + 1e-12))
    # smooth normals along the path
    nn = np.array(nn); nn = np.array([nn[max(i - 2, 0):i + 3].mean(0) for i in range(len(nn))]); nn /= np.linalg.norm(nn, axis=1)[:, None]
    V, F = [], []
    for i, (q, n) in enumerate(zip(on, nn)):
        t = on[min(i + 1, len(on) - 1)] - on[max(i - 1, 0)]; t /= np.linalg.norm(t) + 1e-12
        sd = np.cross(n, t); sd /= np.linalg.norm(sd) + 1e-12
        base_p = q + n * offset
        for h in (0.0, thick):
            for w in (-width / 2, width / 2):
                V.append(base_p + n * h + sd * w)
    for i in range(len(on) - 1):
        a, b = 4 * i, 4 * (i + 1)
        F += [(a, a + 1, b + 1, b), (a + 3, a + 2, b + 2, b + 3), (a + 2, a, b, b + 2), (a + 1, a + 3, b + 3, b + 1)]
    F += [(0, 2, 3, 1), (4 * (len(on) - 1), 4 * (len(on) - 1) + 1, 4 * (len(on) - 1) + 3, 4 * (len(on) - 1) + 2)]
    o = mesh_obj(name, V, F, material); fix_normals(o)
    return o

def tube(name, pts_g, radius, material, segs=10, closed=False):
    pts = [np.array(p, float) for p in pts_g]; n = len(pts); V, F = [], []
    for i, p in enumerate(pts):
        if closed: t = pts[(i + 1) % n] - pts[(i - 1) % n]
        else: t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        up = np.array((0, 1, 0)) if abs(t[1]) < 0.9 else np.array((1, 0, 0))
        u = np.cross(t, up); u /= np.linalg.norm(u); v = np.cross(t, u)
        r = radius[i] if hasattr(radius, '__len__') else radius
        for s in range(segs):
            a = 2 * math.pi * s / segs; V.append(p + (u * math.cos(a) + v * math.sin(a)) * r)
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        for s in range(segs):
            s2 = (s + 1) % segs; F.append((i * segs + s, i * segs + s2, j * segs + s2, j * segs + s))
    if not closed:
        F.append(tuple(reversed(range(segs)))); F.append(tuple((n - 1) * segs + s for s in range(segs)))
    o = mesh_obj(name, V, F, material); fix_normals(o)
    return o

def ellipsoid(name, center_g, radii_g, material, rot=None, segs=14, rings=9):
    """Lat-long ellipsoid built directly (bmesh create_uvsphere's face order is
    not stable between runs, which broke byte-identical output)."""
    c = np.asarray(center_g, float); r = np.asarray(radii_g, float)
    V = [c + np.array((0, r[1], 0))]
    for i in range(1, rings):
        t = math.pi * i / rings
        for j in range(segs):
            p = 2 * math.pi * j / segs
            V.append(c + (rot if rot is not None else np.eye(3)) @ (r * np.array((math.sin(t) * math.sin(p), math.cos(t), math.sin(t) * math.cos(p)))))
    V.append(c + np.array((0, -r[1], 0)))
    F = []
    ring = lambda i, j: 1 + (i - 1) * segs + (j % segs)
    for j in range(segs): F.append((0, ring(1, j), ring(1, j + 1)))
    for i in range(1, rings - 1):
        for j in range(segs): F.append((ring(i, j), ring(i + 1, j), ring(i + 1, j + 1), ring(i, j + 1)))
    last = len(V) - 1
    for j in range(segs): F.append((ring(rings - 1, j), last, ring(rings - 1, j + 1)))
    Fo = []  # CCW seen from outside (g2b is a proper rotation, winding carries over)
    for f in F:
        a_, b_, d_ = (np.asarray(V[k]) for k in f[:3]); n = np.cross(b_ - a_, d_ - a_)
        Fo.append(f if np.dot(n, np.mean([V[k] for k in f], 0) - c) > 0 else tuple(reversed(f)))
    return mesh_obj(name, V, Fo, material)

def box(name, center_g, size_g, material, basis=None, bevel=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    if bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel / max(min(size_g), 1e-6), segments=2, affect='EDGES')
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    R = np.eye(3) if basis is None else np.asarray(basis)
    V = [R @ (np.array((v.co.x, v.co.z, -v.co.y)) * np.asarray(size_g)) + np.asarray(center_g) for v in me.vertices]
    F = [tuple(p.vertices) for p in me.polygons]; bpy.data.meshes.remove(me)
    o = mesh_obj(name, V, F, material); fix_normals(o)
    return o

def cylinder(name, a_g, b_g, r_a, r_b, material, segs=12):
    a, b = np.asarray(a_g, float), np.asarray(b_g, float)
    return tube(name, [a, (a + b) / 2, b], [r_a, (r_a + r_b) / 2, r_b], material, segs=segs)

def seat(o, t_surface, ref_g, normal_hint, gap=0.002):
    """Translate an ornament so its deepest point along the surface normal at
    ref_g sits `gap` above the surface."""
    hit = ray(t_surface, np.asarray(ref_g) + np.asarray(normal_hint) * 0.3, -np.asarray(normal_hint))
    if hit is None: raise RuntimeError(f'seat: no surface under {o.name}')
    q, n = hit; n = n / np.linalg.norm(n)
    v = verts_g(o); depth = np.min((v - q) @ n)
    translate(o, n * (gap - depth))

def push_out(o, t_target, offset, inside_only=False):
    """Move only the vertices that are inside `t_target` (outward normals) or
    closer than `offset` to its surface, to surface + offset.  Others stay."""
    moved = 0
    for v in o.data.vertices:
        loc, n, i, d = t_target.find_nearest(o.matrix_world @ v.co)
        if loc is None: continue
        w = o.matrix_world @ v.co; inside = (w - loc).dot(n) < 0
        if inside or (not inside_only and d < offset):
            v.co = o.matrix_world.inverted() @ (loc + n.normalized() * offset); moved += 1
    o.data.update(); return moved

def radial_profile(t, y, axis=(0.0, 0.0), n=24):
    r = []
    for k in range(n):
        a = 2 * math.pi * k / n; d = np.array((math.sin(a), 0, math.cos(a)))
        h = ray(t, np.array((axis[0], y, axis[1])) + d * 0.5, -d)
        if h: r.append(np.hypot(h[0][0] - axis[0], h[0][2] - axis[1]))
    return max(r) if r else None

# ---------------------------------------------------------------- export
def export(role):
    # explicit fixed triangulation: the exporter's own quad split is not stable between runs
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and not o.get('helper'):
            triangulate(o)
    for o in bpy.context.scene.objects: o.select_set(o.type == 'MESH' and not o.get('helper'))
    tmp = GEN / f'.tmp_{role}.glb'
    bpy.ops.export_scene.gltf(filepath=str(tmp), export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    raw = tmp.read_bytes(); tmp.unlink()
    fn = f'{role}_{hashlib.sha256(raw).hexdigest()[:20]}.glb'
    (GEN / fn).write_bytes(raw)
    t = sum(tris(o) for o in bpy.context.scene.objects if o.type == 'MESH' and not o.get('helper'))
    return fn, len(raw), t

# =================================================================== fixes
def conform_loft(name, rows, t_body, offset, material, cols=44, smooth_iter=3, axis=(0.0, 0.0), dilate=0):
    """Garment shell on a body: for each (y, half_open_angle) row and column angle,
    a horizontal ray from outside finds the outermost body surface; the shell sits
    `offset` outside it.  Radii are smoothed along rows/columns but never go below
    the measured surface + offset.  Returns an open-front quad grid (no thickness)."""
    R = []; A = []
    for (y, a0) in rows:
        angs = [a0 + (2 * math.pi - 2 * a0) * i / cols for i in range(cols + 1)]
        rr = []
        for a in angs:
            d = np.array((math.sin(a), 0, math.cos(a)))
            o = np.array((axis[0], y, axis[1]))
            h = ray(t_body, o + d * 0.6, -d)
            rr.append(np.hypot(h[0][0] - axis[0], h[0][2] - axis[1]) if h else np.nan)
        R.append(rr); A.append(angs)
    R = np.array(R)
    for j in range(R.shape[1]):  # fill misses from the row below
        for i in range(R.shape[0]):
            if np.isnan(R[i, j]): R[i, j] = R[i - 1, j] if i else np.nanmin(R[:, j])
    floor = R + offset; S = floor.copy()
    for _ in range(dilate):   # grey dilation: drape over folds instead of tracing them
        P = np.pad(S, 1, mode='edge')
        S = np.max([P[1 + di:P.shape[0] - 1 + di, 1 + dj:P.shape[1] - 1 + dj] for di in (-1, 0, 1) for dj in (-1, 0, 1)], axis=0)
    for _ in range(smooth_iter):
        T = S.copy()
        T[:, 1:-1] = 0.25 * S[:, :-2] + 0.5 * S[:, 1:-1] + 0.25 * S[:, 2:]
        T[1:-1, :] = 0.25 * T[:-2, :] + 0.5 * T[1:-1, :] + 0.25 * T[2:, :]
        S = np.maximum(T, floor)
    V, F = [], []
    for i, (y, a0) in enumerate(rows):
        for j, a in enumerate(A[i]):
            V.append((axis[0] + S[i, j] * math.sin(a), y, axis[1] + S[i, j] * math.cos(a)))
    n = cols + 1
    for i in range(len(rows) - 1):
        for j in range(cols):
            F.append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j))
    o = mesh_obj(name, V, F, material)
    fix_normals(o, outward_from=(axis[0], rows[len(rows) // 2][0], axis[1]))
    return o, n

def costea_head(src):
    """Remove the slab 'temple' boxes and the head-socket collar.  The greyed
    temples are the role owner's own flush strands ('Fire sure și linia
    favoriților', material 'Fire cărunte la tâmple'); they are lightened from a
    dark taupe to a salt-and-pepper grey so they read without extra geometry."""
    import_glb(src)
    remove('SuvitaTampla-1', 'SuvitaTampla1', 'GulerCeafaCostea')
    m = next(m for m in bpy.data.materials if m.name.startswith('Fire cărunte la tâmple'))
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (0.42, 0.40, 0.375, 1.0)   # ~ #aca9a3 sRGB
    return export('costea')

def costea_torso(src):
    """Re-tailor the suman onto the body: a conformal shell 10 mm off the torso and
    shoulders, deep scoop neck so the custody hood lappets hang free, dark rolled
    edge, low stand collar at the back/sides; placket, toggles, pocket, worn coin
    and loose hem re-seated on the new surface."""
    import_glb(src)
    remove('SumanContinuu', 'GulerSuman')
    body = base('costea_custody', 'torso', 'Costea', name='_body')   # torso only: sleeve caps emerge at the armholes
    tb = tree(body)
    wool = bpy.data.materials['SumanDeTarg']; dark = bpy.data.materials['TivSuman']
    def half_open(y):  # half-width of the front opening (m) at height y
        if y <= 0.40: return 0.014
        if y <= 0.49: return 0.014 + (y - 0.40) / 0.09 * 0.086
        return min(0.175, 0.10 + (y - 0.49) / 0.045 * 0.06)
    ys = [0.05, 0.08, 0.11, 0.14, 0.17, 0.20, 0.23, 0.26, 0.29, 0.32, 0.35, 0.38, 0.40, 0.42, 0.44, 0.46, 0.48, 0.50, 0.52, 0.535, 0.55, 0.562, 0.574, 0.586, 0.597, 0.606]
    rows = [(y, math.asin(min(0.98, half_open(y) / 0.17))) for y in ys]
    s, n = conform_loft('SumanContinuu', rows, tb, 0.010, wool, cols=72, smooth_iter=6, dilate=2)
    fix_normals(body, outward_from=(0, 0.3, 0))
    push_out(s, tree(body), 0.009)          # rows bridging the shoulder tops must not dip in
    sv = verts_g(s)
    solidify(s, 0.009)
    # rolled dark edge along both front edges and the hem
    left = [sv[i * n] for i in range(len(ys))]; right = [sv[i * n + n - 1] for i in range(len(ys))]
    tube('TivReverStanga', left, 0.0055, dark, segs=8); tube('TivReverDreapta', right, 0.0055, dark, segs=8)
    tube('TivPoalaSuman', [sv[j] for j in range(n)], 0.005, dark, segs=8)
    # low stand collar round the back and sides of the neck
    neck = base('costea_custody', 'torso', 'SculptedHead', name='_neck', parts_of='head')
    fix_normals(neck, outward_from=(0, 0.75, 0.02))
    cs, cn = conform_loft('GulerSuman', [(0.574, math.radians(70)), (0.589, math.radians(72)), (0.603, math.radians(74))], tree(body, neck), 0.018, dark, cols=26, smooth_iter=2)
    push_out(cs, tree(neck), 0.016); push_out(cs, tree(body), 0.012)
    solidify(cs, 0.009)
    # placket ends below the scoop; toggles, pocket, coin and loose hem sit on the suman
    ts = tree(s)
    pl = obj('ClapaPiept'); pv = verts_g(pl)
    y0, y1, top = pv[:, 1].min(), pv[:, 1].max(), 0.395
    pv[:, 1] = y0 + (pv[:, 1] - y0) * (top - y0) / (y1 - y0)
    # project each placket vertex: outer face 4 mm above the suman, inner face 1 mm above
    zc = pv[:, 2].mean()
    out = []
    for p in pv:
        hb = ray(tb, (p[0], p[1], 0.6), (0, 0, -1)); hs = ray(ts, (p[0], p[1], 0.6), (0, 0, -1))
        zs = max(hb[0][2] + 0.019, hs[0][2] if hs else -1)   # on the suman, or bridging the closure gap
        out.append((p[0], p[1], zs + (0.001 if p[2] < zc else 0.007)))
    set_verts_g(pl, np.array(out))
    for i, y in enumerate((0.355, 0.27, 0.185)):
        b = obj(f'NastureSuman{i}'); bv = verts_g(b)
        translate(b, (0, y - bv[:, 1].mean(), 0)); seat(b, tree(pl), (0.024, y, 0.15), (0, 0, 1), 0.0005)
    for n in ('BuzunarBan', 'TivDesprins', 'BanMuchieTocita'):
        o = obj(n); cv = verts_g(o).mean(0)
        seat(o, ts if n != 'BanMuchieTocita' else tree(obj('BuzunarBan'), s), cv, (0, 0, 1), 0.001 if n != 'BanMuchieTocita' else 0.0)
    return export('costea')

def toma_elbow(src):
    """Original white band moved 7 cm up the forearm and fitted to it; compact
    knot + two short tails on the outer forearm; Stage 2 ring/knot/tails/hammer
    removed (the hammer moves to the wrist layer)."""
    import_glb(src)
    remove('FasieGroasaToma', 'NodFasieToma', 'CapFasie1', 'CapFasie2', 'CoadaToma', 'CapCiocanToma')
    arm = base('toma', 'elbow_r', 'PlainLower', name='_forearm')
    fix_normals(arm, outward_from=(0, -0.12, 0))
    ta = tree(arm)
    band = obj('Fasie_alba')
    apply_mod(band, 'SUBSURF', subdivision_type='SIMPLE', levels=1, render_levels=1)   # dense enough to follow the forearm
    v = verts_g(band); y0, y1 = v[:, 1].min(), v[:, 1].max()
    lift = (-0.130) - y1          # band spans ~7.7-15 cm above the wrist pivot
    v[:, 1] += lift
    # radial fit: each vertex keeps its angle and height, radius = forearm surface + 4..7 mm
    rmid = np.hypot(v[:, 0], v[:, 2]); rin = np.percentile(rmid, 30)
    out = []
    for p, r in zip(v, rmid):
        d = np.array((p[0], 0, p[2])); d /= np.linalg.norm(d) + 1e-9
        h = ray(ta, np.array((0, p[1], 0)) + d * 0.3, -d)
        rs = np.hypot(h[0][0], h[0][2]) if h else r
        e = rs + 0.003 + min(0.006, 0.5 * max(0.0, r - rin))
        out.append((d[0] * e, p[1], d[2] * e))
    set_verts_g(band, np.array(out))
    white = bpy.data.materials.get('Pânză albă de in') or mat('Pânză albă de in', 'efe9dc', 0.9)
    yk = 0.5 * (y0 + y1) + lift
    hk = ray(ta, (0.3, yk, 0.03), (-1, 0, 0)); q, n = hk; n = n / np.linalg.norm(n)
    hk = ray(tree(band), (0.3, yk, 0.03), (-1, 0, 0)) or hk; q, n = hk; n = n / np.linalg.norm(n)
    ellipsoid('NodFasie', q + n * 0.006, (0.0085, 0.010, 0.0075), white)
    for k, (dz, dy) in enumerate(((-0.008, 0.030), (0.009, 0.024))):
        ribbon(f'CapatFasie{k + 1}', [q + np.array((0, 0, dz * 0.3)), q + np.array((0, dy * 0.5, dz)), q + np.array((0, dy, dz * 1.4))],
               0.009, 0.0025, white, tree(arm, band), offset=0.003)
        push_out(obj(f'CapatFasie{k + 1}'), ta, 0.002)
    resolve(band, [arm], 'radial')
    clip('toma', band, arm); [clip('toma', obj(f'CapatFasie{k}'), arm) for k in (1, 2)]
    return export('toma')

def toma_wrist():
    """New wrist layer: small tapping hammer laid across the palm at the game's
    palm grip point (wrist space (0, -0.077, 0.040)), head on the thumb side."""
    reset()
    hand = base('toma', 'wrist_r', 'Hand', name='_hand')
    fix_normals(hand, outward_from=(0, -0.09, 0.0))
    th = tree(hand)
    wood = mat('CoadaCiocanelToma', '6d4a30', 0.86); iron = mat('CapCiocanelToma', '46494f', 0.42, 0.72)
    grip = np.array((0.0, -0.077, 0.040))
    d = np.array((-1.0, -0.10, 0.06)); d /= np.linalg.norm(d)
    # rest the handle on the palm: find the palm surface under the grip point
    hit = ray(th, grip + np.array((0, 0, 0.2)), (0, 0, -1))
    palm_z = hit[0][2] if hit else 0.02
    r = 0.0105
    c = np.array((grip[0], grip[1], palm_z + r + 0.001))
    a, b = c - d * 0.055, c + d * 0.175
    cylinder('CoadaToma', a, b, r * 0.95, r, wood, segs=12)
    up = np.array((0, 0, 1.0)); side = np.cross(d, up); side /= np.linalg.norm(side)
    R = np.stack([d, side, np.cross(d, side)], 1)  # columns: handle, side, normal
    # head: 9 cm long across the handle end, striking face toward the palm side normal
    Rh = np.stack([np.cross(d, side), d, side], 1)
    box('CapCiocanToma', b + d * 0.012, (0.032, 0.028, 0.086), iron, basis=Rh @ np.diag((1, 1, 1)) @ np.eye(3), bevel=0.004)
    return export('toma')

def toma_head(src):
    """Crown patch, its hemp stitches and the scorch marks seated on the cap: the
    patch/stitches floated 5-12 mm above the crown and the scorch marks 25-36 mm
    off the cap (the dark specks).  Each vertex goes to the nearest felt (or
    rolled-rim, for scorches) surface point, 1.2 / 2.2 / 0.8 mm proud."""
    import_glb(src)
    cap = obj('Scufie')
    names = [m.name for m in cap.data.materials]
    bm = bmesh.new(); bm.from_mesh(cap.data); bm.faces.ensure_lookup_table()
    co = [v.co.copy() for v in bm.verts]
    def surf(mats):
        fs = [tuple(v.index for v in f.verts) for f in bm.faces if names[f.material_index] in mats]
        return BVHTree.FromPolygons(co, fs, epsilon=0.0)
    felt = surf(('Pâslă afumată',)); felt_rim = surf(('Pâslă afumată', 'Margine răsfrântă'))
    centre = g2b((0, 0.14, -0.02))
    rules = {'Petec de pâslă nouă': (felt, 0.0012), 'Ață de cânepă': (felt, 0.0022), 'Pârlitură': (felt_rim, 0.0008)}
    done, moved = set(), 0
    for f in bm.faces:
        rule = rules.get(names[f.material_index])
        if not rule: continue
        t, lift = rule
        for v in f.verts:
            if v.index in done: continue
            loc, n, i, dist = t.find_nearest(co[v.index])
            if loc is None: continue
            if n.dot(loc - centre) < 0: n = -n
            v.co = loc + n.normalized() * lift; done.add(v.index); moved += 1
    bm.to_mesh(cap.data); bm.free(); cap.data.update()
    print('toma_head: reseated', moved, 'patch/stitch/scorch vertices')
    return export('toma')

def logofat_head(src):
    """Widen/raise the clerk cap so the base boyar cap never shows; keep it slender
    and tapered (Radu's islic is 0.20 m wide and flat-topped)."""
    import_glb(src)
    remove('BonetaLogofatCorp', 'BandaBoneta')
    capb = base('logofat', 'head', r'@MeshInstance3D@86[12]', name='_boyarcap')
    tc = tree(capb)
    # envelope of the base cap per height (max radius over angles)
    def env(y):
        r = []
        for k in range(24):
            a = 2 * math.pi * k / 24; d = np.array((math.sin(a), 0, math.cos(a)))
            h = ray(tc, np.array((0, y, -0.005)) + d * 0.5, -d)
            if h: r.append(np.hypot(h[0][0], h[0][2] + 0.005))
        return max(r) if r else 0.0
    m_cap = bpy.data.materials['BonetaLogofat']; m_rim = bpy.data.materials['TivBoneta']
    rows = []
    for y, taper in ((0.200, 0), (0.25, 0), (0.30, 0), (0.35, 0), (0.395, 0), (0.425, 0.012), (0.455, 0.036), (0.485, 0.075), (0.505, 0.115)):
        e = max(env(min(y, 0.413)), 0.13)
        r = e + 0.007 - taper
        rows.append((y, r * 1.0, r * 1.02, 0.0, -0.006, 0.0))
    body = loft('BonetaLogofatCorp', rows, m_cap, cols=26, closed=True, cap_top=True)
    fix_normals(body, outward_from=(0, 0.33, 0))
    solidify(body, 0.004)
    band = loft('BandaBoneta', [(0.198, rows[0][1] + 0.005, rows[0][2] + 0.005, 0, -0.006, 0), (0.240, rows[1][1] + 0.005, rows[1][2] + 0.005, 0, -0.006, 0)], m_rim, cols=26, closed=True)
    fix_normals(band, outward_from=(0, 0.22, 0)); solidify(band, 0.006)
    # back flap hangs from the new cap surface
    fl = obj('FaldBonetaSpate'); seat(fl, tree(body), verts_g(fl).mean(0), (0, 0, -1), 0.001)
    return export('logofat')

def gavril_head(src):
    """Hood ear flaps (trim-coloured base boxes the lowered cowl now shows) get a
    2 mm skin in the hood wool; the worn patch and its threads are lifted 4.5 cm
    up the right flap so their lower edge ends above the cowl, then seated on it.
    The role owner's rolled rim is unchanged."""
    import_glb(src)
    rim = obj('Tiv rulat de glugă')
    face = base('gavril', 'head', 'SculptedHead', name='_face'); fix_normals(face, outward_from=(0, 0.12, 0))
    hood = base('gavril', 'head', r'@MeshInstance3D@41[5-9]', r'@MeshInstance3D@420', name='_hood')
    # the hood's four ear flaps get a 2 mm wool skin in the hood colour (they are
    # trim-coloured boxes that the lowered cowl no longer hides)
    fl = base('gavril', 'head', r'@MeshInstance3D@41[6-9]', name='ClapeteGlugaLana')
    fl['helper'] = False; fl.hide_render = False; fix_normals(fl)
    fl.data.materials.append(rim.data.materials[0])
    apply_mod(fl, 'SUBSURF', subdivision_type='SIMPLE', levels=2, render_levels=2)
    apply_mod(fl, 'DISPLACE', strength=0.002, mid_level=0.0)
    push_out(fl, tree(face), 0.0015)      # base flaps dip into the cheeks; their skin stays outside
    resolve(fl, [face], 'radial', iters=30)
    clip('gavril', fl, face)
    for p in fl.data.polygons: p.use_smooth = True
    for n in ('Petic ros', 'Ață de in natural', 'Fir verde-cenușiu'):
        translate(obj(n), (0, 0.045, 0))
    tl = tree(hood, rim, fl)
    pt = obj('Petic ros'); seat(pt, tl, verts_g(pt).mean(0), (-1, 0, 0.35), 0.0015)
    for n in ('Ață de in natural', 'Fir verde-cenușiu'):
        o = obj(n); seat(o, tree(hood, rim, fl, pt), verts_g(o).mean(0), (-1, 0, 0.35), 0.0003)
    return export('gavril')

def gavril_torso(src):
    """Cowl rim lowered and fitted so the hood lappets hang outside it."""
    import_glb(src)
    cowl = obj('MantieCowlGavril')
    body = base('gavril', 'torso', 'FittedTunic', 'ShoulderCap2?', name='_body')
    fix_normals(body, outward_from=(0, 0.3, 0))
    v = verts_g(cowl)
    top = v[:, 1].max()
    # compress the upper 12 cm of the cowl down by up to 6 cm (rim ends below the jaw/lappets)
    k = np.clip((v[:, 1] - (top - 0.12)) / 0.12, 0, 1)
    v[:, 1] -= 0.06 * k
    set_verts_g(cowl, v)
    shrinkwrap(cowl, body, 0.012)
    return export('gavril')

def serban_head(src):
    """Brim and hat band seated on the Scufie crown (no floating halo): the brim's
    inner edge sits 1.5 mm off the crown, the band 2.5 mm."""
    import_glb(src)
    remove('BorSerban', 'CureaCapSerban')
    tcap = tree(obj('Scufie'), obj('Margine'))
    def r_at(y, a):
        d = np.array((math.sin(a), 0, math.cos(a))); h = ray(tcap, np.array((0, y, 0)) + d * 0.5, -d)
        return np.hypot(h[0][0], h[0][2]) if h else None
    felt = bpy.data.materials['BorTurnator']; band_m = bpy.data.materials['CureaPalariaSerban']
    cols = 32; V, F = [], []
    yb = 0.214
    for i in range(cols):
        a = 2 * math.pi * i / cols
        ri = r_at(yb + 0.004, a) or 0.16
        droop = 0.016 * max(0.0, math.cos(a)) + 0.008 * abs(math.sin(a))
        d = np.array((math.sin(a), 0, math.cos(a)))
        for rr, dy in ((ri + 0.0015, 0.0), (ri + 0.045, -droop * 0.5), (ri + 0.085, -droop)):
            V.append(d * rr + np.array((0, yb + dy, 0)))
    for i in range(cols):
        j = (i + 1) % cols
        for k in range(2): F.append((i * 3 + k, i * 3 + k + 1, j * 3 + k + 1, j * 3 + k))
    br = mesh_obj('BorSerban', V, F, felt); fix_normals(br); apply_mod(br, 'SOLIDIFY', thickness=0.008, offset=0.0, use_rim=True)
    V, F = [], []
    for yy in (0.218, 0.236, 0.254):
        for i in range(cols):
            a = 2 * math.pi * i / cols; d = np.array((math.sin(a), 0, math.cos(a)))
            V.append(d * ((r_at(yy, a) or 0.16) + 0.0025) + np.array((0, yy, 0)))
    for r in range(2):
        for i in range(cols):
            j = (i + 1) % cols; F.append((r * cols + i, r * cols + j, (r + 1) * cols + j, (r + 1) * cols + i))
    bd = mesh_obj('CureaCapSerban', V, F, band_m); fix_normals(bd, outward_from=(0, 0.236, 0)); solidify(bd, 0.004)
    cap = [obj('Scufie'), obj('Margine')]
    resolve(br, cap, 'radial'); resolve(bd, cap, 'radial')
    clip('serban', br, *cap); clip('serban', bd, *cap)
    return export('serban')

def serban_torso(src):
    """Apron, bib, shoulder straps and waist strap fitted to the body."""
    import_glb(src)
    remove('BreteaSerban-1', 'BreteaSerban1')
    body = base('serban', 'torso', 'FittedTunic', 'ShoulderCap2?', r'@MeshInstance3D@5(6[4-9]|7[0-2])', name='_body')
    fix_normals(body, outward_from=(0, 0.2, 0))
    legs = base('serban', 'torso', 'Thigh', name='_legs', parts_of='hips')
    tb = tree(body, legs)
    def panel(name, y0, y1, w0, w1, off, thick, material, nx=14, ny=12):
        V, F = [], []
        Z = np.zeros((ny + 1, nx + 1)); X = np.zeros_like(Z); Y = np.zeros_like(Z)
        for iy in range(ny + 1):
            y = y0 + (y1 - y0) * iy / ny; w = w0 + (w1 - w0) * iy / ny
            for ix in range(nx + 1):
                x = -w + 2 * w * ix / nx; h = ray(tb, (x, y, 0.6), (0, 0, -1))
                X[iy, ix], Y[iy, ix], Z[iy, ix] = x, y, (h[0][2] if h else np.nan)
        for iy in range(ny + 1):          # misses at the edges: nearest hit in the same row
            ok = ~np.isnan(Z[iy])
            if ok.any() and not ok.all(): Z[iy, ~ok] = np.interp(np.flatnonzero(~ok), np.flatnonzero(ok), Z[iy, ok])
        for iy in range(ny - 1, -1, -1):  # below the belly the cloth hangs (never tucks back under it)
            Z[iy] = np.fmax(Z[iy], Z[iy + 1] - (0.01 if Y[iy, 0] < 0.10 else 0.2))
        floor = Z + off; S = floor.copy()
        for _ in range(3):
            T = S.copy(); T[1:-1, :] = 0.25 * S[:-2, :] + 0.5 * S[1:-1, :] + 0.25 * S[2:, :]
            T[:, 1:-1] = 0.25 * T[:, :-2] + 0.5 * T[:, 1:-1] + 0.25 * T[:, 2:]; S = np.maximum(T, floor)
        for iy in range(ny + 1):
            for ix in range(nx + 1): V.append((X[iy, ix], Y[iy, ix], S[iy, ix]))
        n = nx + 1
        F = [(iy * n + ix, iy * n + ix + 1, (iy + 1) * n + ix + 1, (iy + 1) * n + ix) for iy in range(ny) for ix in range(nx)]
        o = mesh_obj(name, V, F, material); fix_normals(o, outward_from=(0, (y0 + y1) / 2, -0.2))
        solidify(o, thick)
        return o
    m_apron = obj('SortTurnatorFata').data.materials[0]; m_bib = obj('PieptarTurnator').data.materials[0]
    remove('SortTurnatorFata', 'PieptarTurnator')
    ap_ = panel('SortTurnatorFata', -0.34, 0.50, 0.255, 0.185, 0.007, 0.012, m_apron)
    resolve(ap_, [body], 'front', iters=30)
    clip('serban', ap_, body); clip('serban', ap_, legs)
    tb = tree(body, ap_)
    bib = panel('PieptarTurnator', 0.26, 0.52, 0.170, 0.155, 0.003, 0.008, m_bib, nx=10, ny=6)
    remove('CureaSpateSerban')
    belt, _ = conform_loft('CureaSpateSerban', [(0.08, 0.0), (0.115, 0.0), (0.15, 0.0)], tree(body, ap_), 0.004, obj('Carpa atarnata').data.materials[0] if False else bpy.data.materials['MargineSortSerban'], cols=40, smooth_iter=1)
    solidify(belt, 0.008)
    trim = bpy.data.materials['MargineSortSerban']
    for side in (-1, 1):
        ribbon(f'BreteaSerban{side}', [(side * 0.12, 0.50, 0.24), (side * 0.15, 0.60, 0.12), (side * 0.15, 0.63, -0.02),
               (side * 0.13, 0.58, -0.15), (-side * 0.02, 0.36, -0.20), (-side * 0.15, 0.13, -0.19)],
               0.034, 0.006, trim, tree(body, ap_, bib), offset=0.003 if side < 0 else 0.010)
    return export('serban')

def serban_elbow(src):
    """Stage 2 flared gauntlet + strap removed; the role owner's fitted guard
    (with the burnt stripe 'Dunga arsa', stitches, patch, strap, splashes) is
    slimmed radially so it sits 11 mm off the forearm and tapers to the wrist."""
    import_glb(src)
    remove('ManecarEvazat', 'CureaManecar1')
    arm = base('serban', 'elbow_r', 'PlainLower', name='_forearm'); ta = tree(arm)
    guard = [o for o in bpy.context.scene.objects if o.type == 'MESH' and not o.get('helper')]
    tm = tree(obj('Manecar'))
    ys = np.linspace(-0.30, -0.06, 16)
    prof = [(radial_profile(ta, y), radial_profile(tm, y)) for y in ys]
    print('serban_elbow: profile', [(round(y, 3), fr and round(fr, 3), gr and round(gr, 3)) for y, (fr, gr) in zip(ys, prof)])
    scale = np.array([min(1.0, max(0.74, (fr + 0.011) / gr)) if fr and gr else np.nan for fr, gr in prof])
    ok = ~np.isnan(scale); ys, scale = ys[ok], scale[ok]   # np.interp holds the end values beyond the guard
    for o in guard:
        v = verts_g(o)
        k = np.interp(v[:, 1], ys, scale)
        v[:, 0] *= k; v[:, 2] *= k
        set_verts_g(o, v)
    print('serban_elbow: radial scale', np.round(scale, 3).tolist())
    return export('serban')

def radu_torso(src):
    """Bell mantle replaced by a fitted capelet: a shell 8 mm outside the coat and
    shoulders whose lower edge rises over the shoulder caps at the sides (the arm
    root stays visible, so the arm reads whole - also when it is behind the
    back), fur edge along the hem; the gold seal and cord are seated on the coat."""
    import_glb(src)
    remove('GulerLatBoier', 'BorduraBlanaBoier')
    coat = obj('Trup croit al hainei')
    half = bpy.data.objects.get('Semigulere din blană tunsă') or obj('Muchia gulerului răsfrânt')  # vale / interior collar
    tun = base('radu_vale', 'torso', 'ShoulderCap2?', 'FittedTunic', name='_tunic')
    tu = tree(coat, half, tun)
    burg = mat('MantieRadu', '6f1f34', 0.86); fur = mat('GulerBlanaRadu', '4d2f24', 0.92)
    a0 = math.radians(16); cols = 44; nrow = 9
    angs = [a0 + (2 * math.pi - 2 * a0) * i / cols for i in range(cols + 1)]
    def y_of(u, a):
        yb = 0.455 + 0.085 * math.sin(a) ** 4
        return yb + (0.600 - yb) * u
    V = []; floor = []
    for r in range(nrow):
        u = r / (nrow - 1)
        row = []
        for a in angs:
            y = y_of(u, a); d = np.array((math.sin(a), 0, math.cos(a)))
            h = ray(tu, np.array((0, y, -0.005)) + d * 0.6, -d)
            row.append(np.hypot(h[0][0], h[0][2] + 0.005) if h else np.nan)
        floor.append(row)
    R = np.array(floor)
    for j in range(R.shape[1]):
        for i in range(R.shape[0]):
            if np.isnan(R[i, j]): R[i, j] = R[i - 1, j] if i else np.nanmax(R[:, j])
    F0 = R + 0.008; S = F0.copy()
    for _ in range(3):
        T = S.copy(); T[:, 1:-1] = 0.25 * S[:, :-2] + 0.5 * S[:, 1:-1] + 0.25 * S[:, 2:]
        T[1:-1, :] = 0.25 * T[:-2, :] + 0.5 * T[1:-1, :] + 0.25 * T[2:, :]; S = np.maximum(T, F0)
    for r in range(nrow):
        for j, a in enumerate(angs):
            V.append((S[r, j] * math.sin(a), y_of(r / (nrow - 1), a), -0.005 + S[r, j] * math.cos(a)))
    n = cols + 1; F = [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(nrow - 1) for j in range(cols)]
    cape = mesh_obj('PelerinaBoier', V, F, burg); fix_normals(cape, outward_from=(0, 0.55, 0))
    neck = base('radu_vale', 'torso', 'SculptedHead', name='_neck', parts_of='head'); fix_normals(neck, outward_from=(0, 0.72, 0.0))
    push_out(cape, tree(neck), 0.014)
    hem = [np.array(V[j]) for j in range(n)]
    solidify(cape, 0.008)
    # fur roll just outside the hem
    pts = [p + np.array((p[0], 0, p[2] + 0.005)) / (np.hypot(p[0], p[2] + 0.005) + 1e-9) * 0.011 for p in hem]
    tube('BorduraBlanaBoier', pts, 0.013, fur, segs=8)
    tc = tree(coat)
    for nme in ('PeceteConac', 'SnurPeceteRadu'):
        o = obj(nme); seat(o, tc, verts_g(o).mean(0), (0, 0, 1), 0.001)
    return export('radu')

def _inside_hull(pts2, q):
    # convex hull test (plank footprint is a rotated rectangle)
    hull = _hull(pts2)
    for i in range(len(hull)):
        a, b = hull[i], hull[(i + 1) % len(hull)]
        if (b[0] - a[0]) * (q[1] - a[1]) - (b[1] - a[1]) * (q[0] - a[0]) < 0: return False
    return True

def _hull(p):
    p = sorted(map(tuple, p))
    def cross(o, a, b): return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for q in p:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], q) <= 0: lo.pop()
        lo.append(q)
    for q in reversed(p):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], q) <= 0: hi.pop()
        hi.append(q)
    return lo[:-1] + hi[:-1]

def ionut_trace(src):
    """Sack leans against the crate with a 6 mm gap; flour dust lies on the crate top
    around (not under) the oak plank, plus a small spill on the ground by the sack."""
    import_glb(src)
    crate = obj('LadaFaina'); sack = obj('SacFainaCorp'); dust = obj('FainaPresarata')
    plank = obj('Capăt de scândură lăsat lângă moară')
    cv = verts_g(crate); c = cv.mean(0); xz = cv[:, [0, 2]] - c[[0, 2]]
    w, U = np.linalg.eigh(xz.T @ xz); ax = U[:, 1]
    pa = xz @ ax
    sv = verts_g(sack); sc = sv.mean(0)
    s_pa = (sv[:, [0, 2]] - c[[0, 2]]) @ ax
    sign = 1.0 if ((sc[[0, 2]] - c[[0, 2]]) @ ax) > 0 else -1.0
    shift = ((pa.max() + 0.006) - s_pa.min()) if sign > 0 else ((pa.min() - 0.006) - s_pa.max())
    translate(sack, np.array((ax[0], 0, ax[1])) * shift)
    sv = verts_g(sack); translate(sack, (0, -sv[:, 1].min(), 0))
    bpy.data.objects.remove(dust, do_unlink=True)
    flour = bpy.data.materials['PrafFaina']
    top = cv[:, 1].max()
    foot = [p for o in bpy.context.scene.objects if o.type == 'MESH' and o.name not in ('LadaFaina', 'SacFainaCorp')
            for p in verts_g(o)[:, [0, 2]]]
    # crate top rectangle (from the crate's top vertices)
    tv = cv[cv[:, 1] > top - 0.002][:, [0, 2]]
    hull_top = _hull(tv)
    # dust patches: small irregular blobs inside the crate top, outside the plank/cloth footprint (+12 mm)
    rng = np.random.default_rng(71)
    fh = _hull(np.array(foot))
    def clear(q, m=0.012):
        # distance outside the footprint hull
        if _inside_hull(np.array(fh), q): return False
        for i in range(len(fh)):
            a, b = np.array(fh[i]), np.array(fh[(i + 1) % len(fh)]); t = np.clip(np.dot(q - a, b - a) / np.dot(b - a, b - a), 0, 1)
            if np.linalg.norm(q - (a + t * (b - a))) < m: return False
        return True
    placed = 0
    lo, hi = tv.min(0), tv.max(0)
    for k in range(400):
        q = lo + rng.random(2) * (hi - lo)
        r = 0.018 + 0.02 * rng.random()
        ring = [q + r * np.array((math.cos(a) * (0.8 + 0.3 * rng.random()), math.sin(a) * (0.6 + 0.3 * rng.random()))) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]
        if not all(_inside_hull(np.array(hull_top), p) for p in ring): continue
        if not all(clear(p) for p in ring + [q]): continue
        V = [(q[0], top + 0.0012, q[1])] + [(p[0], top + 0.0008, p[1]) for p in ring]
        F = [(0, 1 + i, 1 + (i + 1) % 8) for i in range(8)]
        o = mesh_obj(f'FainaPresarata{placed}', V, F, flour, smooth=False); fix_normals(o, outward_from=(q[0], top - 0.1, q[1]))
        placed += 1
        if placed >= 4: break
    # a spill on the ground beside the sack
    sv = verts_g(sack); sc = sv.mean(0); out = np.array((ax[0], ax[1])) * sign
    g = sc[[0, 2]] + out * 0.09
    ring = [g + np.array((math.cos(a) * 0.07, math.sin(a) * 0.045)) for a in np.linspace(0, 2 * math.pi, 11)[:-1]]
    V = [(g[0], 0.0015, g[1])] + [(p[0], 0.001, p[1]) for p in ring]
    o = mesh_obj('FainaPresarataJos', V, [(0, 1 + i, 1 + (i + 1) % 10) for i in range(10)], flour, smooth=False)
    fix_normals(o, outward_from=(g[0], -0.1, g[1]))
    print('ionut_trace: dust patches on crate', placed)
    return export('ionut')

# =================================================================== driver
JOBS = [  # role, form, socket, fixer
    ('costea', 'court', 'head', costea_head),
    ('costea', 'court', 'torso', costea_torso),
    ('toma', 'beyond', 'elbow_r', toma_elbow),
    ('toma', 'beyond', 'wrist_r', None),          # new layer
    ('toma', 'beyond', 'head', toma_head),
    ('logofat', 'interior', 'head', logofat_head),
    ('gavril', 'glass', 'head', gavril_head),
    ('gavril', 'glass', 'torso', gavril_torso),
    ('serban', 'copper', 'head', serban_head),
    ('serban', 'copper', 'torso', serban_torso),
    ('serban', 'copper', 'elbow_r', serban_elbow),
    ('radu', 'vale', 'torso', radu_torso),
    ('radu', 'interior', 'torso', radu_torso),
    ('ionut', 'trace', 'ground', ionut_trace),
]

def main():
    text = INDEX.read_text(encoding='utf-8')
    manifest = {'base': 'a40ab48f78fc3438763333154e6c317ef29f2c2a + Cast House Stage 2 handoff', 'items': []}
    for role, form, sock, fixer in JOBS:
        if args.only and f'{role}/{sock}' not in args.only.split(',') and f'{role}/{form}/{sock}' not in args.only.split(','): continue
        m = re.search(rf'^  "{role}": .*?\n  \}}\}},?\n', text, re.S | re.M)
        if not m: raise SystemExit(f'index.gd: no role {role}')
        block = m.group(0)
        fm = re.search(rf'^    "{form}": \{{(.*)\}}', block, re.M)
        if not fm: raise SystemExit(f'index.gd: {role} has no form {form}')
        entries = dict(re.findall(r'"(\w+)": "res://atelier/cast_house/generated/([^"]+)"', fm.group(1)))
        old = entries.get(sock)
        if fixer is None:
            if old: raise SystemExit(f'{role}/{form}/{sock} already exists ({old}); refusing to add twice')
            new, size, t = toma_wrist()
            line = fm.group(0)
            new_line = line[:-1] + f', "{sock}": "{RES}{new}"' + '}'
            # keep keys sorted like the generator does
            items = dict(re.findall(r'"(\w+)": "(res://[^"]+)"', new_line))
            new_line = f'    "{form}": {{' + ', '.join(f'"{k}": "{v}"' for k, v in sorted(items.items())) + '}'
        else:
            if not old: raise SystemExit(f'index.gd: {role}/{form} has no {sock}')
            print(f'== {role}/{form}/{sock}: {old}', flush=True)
            new, size, t = fixer(old)
            new_line = fm.group(0).replace(f'{RES}{old}', f'{RES}{new}')
        new_block = block.replace(fm.group(0), new_line)
        text = text.replace(block, new_block)
        manifest['items'].append({'role': role, 'form': form, 'socket': sock, 'old': old, 'new': new, 'bytes': size, 'tris': t,
                                  'fix': (fixer or toma_wrist).__doc__.strip().split('\n')[0]})
        print(f'   -> {new} ({size} B, {t} tris)', flush=True)
    INDEX.write_text(text, encoding='utf-8')
    still = set(re.findall(r'generated/([^"]+\.glb)', text))
    removed = []
    if not args.keep_old:
        for it in manifest['items']:
            if it['old'] and it['old'] not in still and (GEN / it['old']).exists():
                (GEN / it['old']).unlink(); removed.append(it['old'])
                for extra in GEN.glob(it['old'][:-4] + '*'):
                    if extra.suffix in ('.import', '.png'): extra.unlink()
    manifest['removed'] = sorted(set(removed))
    manifest['glb_count'] = len(still)
    pathlib.Path(args.manifest).write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
    print('index.gd updated;', len(still), 'GLBs referenced;', len(set(removed)), 'superseded files removed')

main()
