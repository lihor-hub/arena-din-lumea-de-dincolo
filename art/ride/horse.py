"""Murgul: original procedural mountain horse, skinned rig, tack and gait cycles.

Run with a Python 3.11 that provides the bpy 4.5 module:  python horse.py [--out DIR] [--preview DIR]
Writes murg.blend next to this file (or into --out) and murg.glb into
godot/ride/assets (or --out). Everything is generated from the numbers
below; no external image, mesh, scan or animation is read.

Coordinates in the tables are Godot horse space: metres, +X muzzle, +Y up,
+Z the horse's right. Blender uses (x, -z, y).
"""
import math
import os
import sys
import tempfile
from pathlib import Path

import bpy  # noqa: E402  (bpy first, it provides bmesh and mathutils)
import bmesh
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
ARGS = sys.argv[1:]


def _arg(flag, default=None):
    return ARGS[ARGS.index(flag) + 1] if flag in ARGS else default


OUT = Path(_arg("--out", HERE.parents[1] / "godot" / "ride" / "assets"))
BLEND = Path(_arg("--out", HERE)) / "murg.blend"
PREVIEW = _arg("--preview")
FAST = "--fast" in ARGS
VOXEL = .0085 if FAST else .0058
TEX = 512 if FAST else 1024
rng = np.random.default_rng(1856)


def B(x, y, z=0.0):
    return Vector((x, -z, y))


# ---------------------------------------------------------------- skeleton
# Rest joints (Godot space, right side; left mirrors Z). Chosen for a 1.38 m
# compact horse: vertical forearm/cannon column, 47 degree scapula, 60 degree
# pastern, hind cannon vertical under the point of hock.
FRONT = [("Scapula", (.385, 1.325, .135)), ("Humerus", (.665, 1.020, .170)),
         ("Forearm", (.482, .815, .165)), ("Cannon", (.520, .470, .142)),
         ("Pastern", (.530, .160, .140)), ("Hoof", (.567, .062, .140)),
         ("Toe", (.637, .002, .140))]
HIND = [("Femur", (-.470, 1.165, .150)), ("Tibia", (-.300, .925, .182)),
        ("Hock", (-.600, .505, .170)), ("Pastern", (-.600, .160, .160)),
        ("Hoof", (-.567, .058, .160)), ("Toe", (-.495, .002, .160))]
SPINE = [("Torso", (0.0, 1.07, 0), (.16, 1.09, 0), "Root"),
         ("Loin", (-.06, 1.22, 0), (-.36, 1.27, 0), "Torso"),
         ("Croup", (-.36, 1.27, 0), (-.70, 1.27, 0), "Loin"),
         ("Back", (-.06, 1.22, 0), (.30, 1.25, 0), "Torso"),
         ("Chest", (.30, 1.25, 0), (.56, 1.20, 0), "Back"),
         ("Neck1", (.56, 1.20, 0), (.69, 1.37, 0), "Chest"),
         ("Neck2", (.69, 1.37, 0), (.80, 1.52, 0), "Neck1"),
         ("Neck3", (.80, 1.52, 0), (.895, 1.655, 0), "Neck2"),
         ("Head", (.895, 1.655, 0), (1.245, 1.275, 0), "Neck3"),
         ("Ribs", (-.02, 1.00, 0), (-.02, .86, 0), "Torso"),
         ("Tail1", (-.70, 1.30, 0), (-.785, 1.215, 0), "Croup"),
         ("Tail2", (-.785, 1.215, 0), (-.825, 1.075, 0), "Tail1"),
         ("Tail3", (-.825, 1.075, 0), (-.835, .905, 0), "Tail2"),
         ("Tail4", (-.835, .905, 0), (-.835, .70, 0), "Tail3"),
         ("Tail5", (-.835, .70, 0), (-.83, .46, 0), "Tail4")]
SOLE = {"F": .560, "H": -.553}
EAR = ((.880, 1.735, .062), (.858, 1.875, .095))
STIRRUP_BAR = (.11, 1.335, .185)
STIRRUP_HANG = (.10, .705, .305)


def mirror(p, side):
    return (p[0], p[1], p[2] * side)


# --------------------------------------------------------------- utilities
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.unit_settings.system = "METRIC"
    s.render.fps = 60


def catmull(points, t):
    """Uniform Catmull-Rom through rows of numbers, t in [0, 1]."""
    p = np.asarray(points, float)
    n = len(p) - 1
    f = min(max(t, 0.0), 1.0) * n
    i = min(int(f), n - 1)
    u = f - i
    p0, p1, p2, p3 = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n)]
    return .5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                 + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3)


def mesh_object(name, verts, faces, collection=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    ob = bpy.data.objects.new(name, me)
    (collection or bpy.context.scene.collection).objects.link(ob)
    return ob


def loft(name, rings, cap=True):
    """rings: list of lists of Blender Vectors with equal length."""
    k = len(rings[0])
    verts = [v for ring in rings for v in ring]
    faces = []
    for r in range(len(rings) - 1):
        for j in range(k):
            a, b = r * k + j, r * k + (j + 1) % k
            faces.append((a, b, b + k, a + k))
    if cap:
        for idx, ring in ((0, rings[0]), (len(rings) - 1, rings[-1])):
            c = sum(ring, Vector()) / k
            verts.append(c)
            ci = len(verts) - 1
            base = idx * k
            for j in range(k):
                f = (base + j, base + (j + 1) % k, ci)
                faces.append(f if idx else f[::-1])
    return mesh_object(name, verts, faces)


def frame_along(path):
    """Tangent / up / lateral frames for a sagittal path of Blender Vectors."""
    out = []
    side = Vector((0, -1, 0))  # horse right
    for i, p in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        t = (b - a).normalized()
        lat = (side - t * side.dot(t)).normalized()
        up = lat.cross(t).normalized()
        if up.z < -.2 or (abs(up.z) <= .2 and up.x < 0):
            up = -up
        out.append((p, t, up, lat))
    return out


def ellipsoid(name, center, radii, rot=(0, 0, 0), seg=28, rings=18):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=B(*center))
    ob = bpy.context.object
    ob.name = name
    ob.scale = (radii[0], radii[2], radii[1])
    ob.rotation_euler = (rot[0], rot[2], rot[1])
    return ob


def superellipse(a, n):
    c, s = math.cos(a), math.sin(a)
    return math.copysign(abs(c) ** (2 / n), c), math.copysign(abs(s) ** (2 / n), s)


def apply_all(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = name
    ob.data.name = name
    return ob


# ------------------------------------------------------------ SDF sculpture
# The body is one implicit surface: anatomical primitives (slice-defined
# trunk, tapered tubes along joint chains, muscle ellipsoids) combined with
# smooth minimum so that every junction gets a fillet, then polygonised with
# surface nets. Units are metres in Godot horse space.
def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


class Field:
    def __init__(self, lo, hi, h):
        self.h = h
        self.lo = np.array(lo, float)
        self.n = (np.ceil((np.array(hi) - self.lo) / h) + 1).astype(int)
        self.f = np.full(self.n, .5, np.float32)
        self.ax = [(self.lo[i] + h * np.arange(self.n[i])).astype(np.float32) for i in range(3)]

    def apply(self, lo, hi, fn, k, sub=False):
        i0 = np.clip(np.floor((np.array(lo) - self.lo) / self.h).astype(int), 0, self.n)
        i1 = np.clip(np.ceil((np.array(hi) - self.lo) / self.h).astype(int) + 1, 0, self.n)
        for xa in range(i0[0], i1[0], 48):
            xb = min(xa + 48, i1[0])
            sl = (slice(xa, xb), slice(i0[1], i1[1]), slice(i0[2], i1[2]))
            X, Y, Z = np.meshgrid(self.ax[0][sl[0]], self.ax[1][sl[1]], self.ax[2][sl[2]],
                                  indexing="ij", copy=False)
            d = fn(X, Y, Z).astype(np.float32)
            self.f[sl] = smax(self.f[sl], -d, k) if sub else smin(self.f[sl], d, k)


def table(rows, t):
    rows = np.asarray(rows, float)
    return [np.interp(t, rows[:, 0], rows[:, i]) for i in range(1, rows.shape[1])]


def ellipsoid_sdf(c, r, pitch=0.0):
    c, r = np.array(c, float), np.array(r, float)
    co, si = math.cos(pitch), math.sin(pitch)

    def fn(X, Y, Z):
        x, y = X - c[0], Y - c[1]
        u, v = co * x + si * y, -si * x + co * y
        q = np.sqrt((u / r[0]) ** 2 + (v / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2)
        return (q - 1) * r.min()
    pad = r.max() + .05
    return fn, c - pad, c + pad


def tube_sdf(points, rows, n=2.0, up=False, caps=True):
    """Tapered tube along a polyline. rows: (s, half width, front depth, back
    depth, front bias). 'front' is +X for legs or the dorsal side when up=True."""
    P = np.array(points, float)
    seg = P[1:] - P[:-1]
    L = np.linalg.norm(seg, axis=1)
    cum = np.concatenate([[0], np.cumsum(L)])
    total = cum[-1]
    rows = np.asarray(rows, float)
    if rows.shape[1] == 4:
        rows = np.hstack([rows, np.zeros((len(rows), 1))])

    def fn(X, Y, Z):
        best = None
        for i in range(len(seg)):
            a, ab, l = P[i], seg[i], L[i]
            dx, dy, dz = X - a[0], Y - a[1], Z - a[2]
            proj = (dx * ab[0] + dy * ab[1] + dz * ab[2]) / (l * l)
            u = np.clip(proj, 0, 1)
            cx, cy, cz = dx - u * ab[0], dy - u * ab[1], dz - u * ab[2]
            s = (cum[i] + u * l) / total
            w, df, db, bias = (np.interp(s, rows[:, 0], rows[:, j]) for j in (1, 2, 3, 4))
            t2 = np.array([ab[0], ab[1]]) / max(np.hypot(ab[0], ab[1]), 1e-9)
            f2 = np.array([-t2[1], t2[0]])
            if (up and f2[1] < 0) or (not up and f2[0] < 0):
                f2 = -f2
            f = cx * f2[0] + cy * f2[1] - bias
            dd = np.where(f > 0, df, db)
            q = (np.abs(cz) / w) ** n + (np.abs(f) / dd) ** n
            rr = np.minimum(w, dd)
            ax = (proj - u) * l
            if not caps:
                ax = np.where((i == 0) & (proj < 0) | (i == len(seg) - 1) & (proj > 1), ax * 0 + 9, ax)
            d = (np.sqrt(q ** (2 / n) + (ax / rr) ** 2) - 1) * rr
            best = d if best is None else np.minimum(best, d)
        return best
    pad = rows[:, 1:4].max() + .05
    return fn, P.min(0) - pad, P.max(0) + pad


TORSO = [  # x, top, bottom, half width, widest at (0..1), top taper, exponent
    (.770, 1.100, .990, .060, .45, .2, 2.2),
    (.720, 1.200, .905, .150, .45, .25, 2.3),
    (.645, 1.285, .845, .200, .47, .35, 2.4),
    (.520, 1.350, .798, .212, .50, .62, 2.4),
    (.390, 1.392, .772, .226, .52, .74, 2.4),
    (.270, 1.350, .754, .250, .52, .56, 2.5),
    (.120, 1.305, .742, .274, .48, .38, 2.6),
    (-.050, 1.288, .742, .286, .47, .28, 2.6),
    (-.200, 1.300, .770, .282, .50, .22, 2.6),
    (-.330, 1.335, .836, .266, .55, .18, 2.5),
    (-.450, 1.385, .905, .250, .58, .10, 2.6),
    (-.530, 1.406, .935, .246, .58, .10, 2.7),
    (-.620, 1.390, .925, .232, .58, .12, 2.7),
    (-.695, 1.335, .925, .205, .58, .16, 2.6),
    (-.745, 1.245, .955, .150, .55, .2, 2.4),
    (-.772, 1.160, 1.020, .060, .50, .2, 2.2),
]


def torso_sdf():
    tab = np.array([catmull(TORSO, t) for t in np.linspace(0, 1, 301)])[::-1]
    x0, x1 = tab[0, 0], tab[-1, 0]

    def fn(X, Y, Z):
        top, bot, hw, yw, taper, n = (np.interp(X, tab[:, 0], tab[:, i]) for i in range(1, 7))
        ym = bot + yw * (top - bot)
        dy = Y - ym
        h = np.where(dy > 0, top - ym, ym - bot)
        v = np.clip(dy / h, 0, 1)
        hwe = hw * (1 - taper * v ** 3)
        low = np.clip(-dy / h, 0, 1)
        hwe = hwe * np.where(X > .45, 1 - .22 * low ** 3, 1.0)
        q = ((np.abs(Z) / hwe) ** n + (np.abs(dy) / h) ** n) ** (1 / n)
        rr = np.minimum(hwe, h)
        d = (q - 1) * rr
        # dorsal groove over loin and croup
        d += .009 * np.exp(-(Z / .03) ** 2) * v ** 6 * np.clip((-.22 - X) / .2, 0, 1)
        return np.maximum(d, np.maximum(X - x1, x0 - X))
    return fn, (x0 - .02, .70, -.31), (x1 + .02, 1.43, .31)


NECK_PATH = [(.46, 1.10), (.585, 1.285), (.695, 1.435), (.800, 1.555), (.880, 1.645)]
NECK = [  # s, half width, dorsal, ventral
    (0.00, .228, .270, .320),
    (.30, .190, .212, .250),
    (.60, .150, .165, .195),
    (.85, .115, .125, .150),
    (1.0, .095, .095, .110),
]
HEAD_AXIS = ((.880, 1.655), (1.240, 1.275))
HEAD = [  # t, half width, forehead side, jaw side
    (0.00, .078, .066, .080),
    (.10, .105, .090, .130),
    (.22, .120, .100, .170),
    (.34, .118, .100, .150),
    (.48, .100, .092, .112),
    (.63, .085, .083, .092),
    (.78, .076, .076, .085),
    (.88, .080, .078, .094),
    (.95, .076, .070, .088),
    (1.0, .044, .038, .050),
]


def head_point(t, f, lat):
    """Godot point on the head frame: t along poll->muzzle, f toward the forehead."""
    (ax, ay), (bx, by) = HEAD_AXIS
    d = Vector((bx - ax, by - ay)).normalized()
    n = Vector((-d.y, d.x))
    if n.y < 0:
        n = -n
    return (ax + (bx - ax) * t + n.x * f, ay + (by - ay) * t + n.y * f, lat)


FRONT_LOWER = [  # s along elbow -> carpus -> fetlock -> coffin
    (0.00, .072, .085, .110, 0), (.14, .062, .070, .080, 0), (.30, .046, .046, .050, 0),
    (.43, .046, .047, .047, 0), (.50, .036, .033, .043, 0), (.62, .028, .026, .040, 0),
    (.74, .030, .028, .042, 0), (.80, .039, .040, .052, 0), (.86, .034, .034, .038, 0),
    (.94, .036, .036, .040, 0), (1.0, .040, .040, .040, 0)]
HIND_LOWER = [  # s along stifle -> hock -> fetlock -> coffin
    (0.00, .085, .090, .105, 0), (.18, .070, .072, .090, 0), (.36, .052, .052, .070, 0),
    (.50, .048, .050, .068, 0), (.56, .038, .036, .050, 0), (.70, .028, .028, .041, 0),
    (.82, .030, .029, .043, 0), (.87, .039, .040, .052, 0), (.92, .034, .034, .038, 0),
    (.97, .036, .036, .040, 0), (1.0, .040, .040, .040, 0)]

# (kind, args, blend). Positions are right side; '±' parts mirror to the left.
PARTS = [
    ("torso", (), 0),
    ("tube", ([catmull(NECK_PATH, i / 24) for i in range(25)], NECK, 2.3, True), .075),
    ("head", (), .045),
    ("tube±", ([(.505, .875, .162), (.518, .470, .142), (.530, .160, .140), (.567, .062, .140)],
               FRONT_LOWER, 2.0), .035),
    ("tube±", ([(-.335, .925, .175), (-.600, .505, .170), (-.600, .160, .160), (-.567, .058, .160)],
               HIND_LOWER, 2.0), .030),
    ("tube±", ([(-.490, 1.130, .155), (-.420, .820, .162)], [(0, .110, .140, .125), (1, .080, .090, .100)], 2.2), .07),
    ("tube±", ([(-.725, 1.110, .105), (-.655, .700, .132)], [(0, .070, .070, .085), (1, .040, .045, .050)], 2.2), .06),
    ("tube±", ([(-.650, .800, .150), (-.650, .580, .168)], [(0, .020, .020, .024), (1, .016, .016, .020)], 2.0), .035),
    ("tube±", ([(.670, 1.020, .150), (.565, .855, .160)], [(0, .068, .066, .070), (1, .068, .066, .070)], 2.2), .05),
    ("tube", ([(-.690, 1.300, 0), (-.760, 1.235, 0), (-.800, 1.150, 0), (-.826, 1.050, 0)],
              [(0, .050, .050, .048), (1, .028, .028, .026)], 2.0, True), .035),
    ("ell±", ((-.500, 1.120, .150), (.255, .262, .118), -.25), .065),
    ("ell±", ((.515, 1.175, .160), (.215, .078, .050), -.82), .080),
    ("ell±", ((.455, .950, .158), (.130, .120, .075), .20), .060),
    ("ell±", ((.668, 1.018, .145), (.050, .055, .045), 0), .050),
    ("ell±", ((.680, .925, .082), (.080, .118, .080), .20), .050),
    ("ell±", ((.452, .850, .150), (.060, .070, .050), 0), .035),
    ("ell±", ((-.315, .930, .176), (.060, .075, .046), .20), .030),
    ("ell±", ((-.645, .560, .170), (.034, .052, .030), 0), .020),
    ("ell±", ((-.600, .505, .170), (.050, .056, .046), 0), .020),
    ("ell±", ((.525, .470, .142), (.044, .046, .046), 0), .015),
    ("ell±", ((.490, .485, .142), (.022, .032, .020), 0), .012),
    ("ell±", ((.500, .160, .140), (.024, .022, .022), 0), .015),
    ("ell±", ((-.630, .155, .160), (.025, .022, .022), 0), .015),
    ("ell±", ((.952, 1.500, .066), (.088, .094, .052), .40), .035),
    ("ell±", ((.992, 1.583, .078), (.040, .025, .030), -.70), .020),
    ("ell±", ((1.212, 1.302, .040), (.056, .050, .042), -.70), .030),
    ("ell", ((1.178, 1.236, 0), (.045, .032, .032), -.70), .025),
    ("ell±", ((1.200, 1.332, .052), (.040, .030, .026), -.80), .020),
    ("-ell±", ((1.224, 1.340, .058), (.034, .010, .014), -1.05), .010),
    ("-ell±", ((1.190, 1.262, .052), (.050, .004, .022), -.45), .005),
    ("-ell±", ((.984, 1.534, .114), (.024, .019, .015), 0), .010),
    ("-ell", ((.745, .930, 0), (.055, .110, .012), .20), .025),
]


def head_sdf():
    (ax, ay), (bx, by) = HEAD_AXIS
    rows = [(t, w, f, j) for t, w, f, j in HEAD]
    pts = [(ax, ay, 0), (bx, by, 0)]
    return tube_sdf(pts, rows, 2.35, True)


def body_field(h):
    F = Field((-.86, -.01, -.34), (1.33, 1.80, .34), h)
    for kind, args, k in PARTS:
        sides = (1, -1) if "±" in kind else (1,)
        sub = kind.startswith("-")
        base = kind.strip("-±")
        for side in sides:
            if base == "torso":
                fn, lo, hi = torso_sdf()
            elif base == "head":
                fn, lo, hi = head_sdf()
            elif base == "tube":
                pts = [(p[0], p[1], (p[2] if len(p) > 2 else 0) * side) for p in args[0]]
                fn, lo, hi = tube_sdf(pts, args[1], *args[2:])
            else:
                c, r, pitch = args
                fn, lo, hi = ellipsoid_sdf((c[0], c[1], c[2] * side), r, pitch)
            F.apply(lo, hi, fn, k, sub)
    return F


def surface_nets(F):
    f = F.f
    inside = f < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    nx, ny, nz = f.shape
    sl = lambda o: (slice(o[0], nx - 1 + o[0]), slice(o[1], ny - 1 + o[1]), slice(o[2], nz - 1 + o[2]))
    cnt = sum(inside[sl(c)].astype(np.int8) for c in corners)
    active = (cnt > 0) & (cnt < 8)
    del cnt
    acc = np.zeros(active.shape + (3,), np.float32)
    num = np.zeros(active.shape, np.int8)
    edges = [(a, b) for a in corners for b in corners
             if sum(abs(a[i] - b[i]) for i in range(3)) == 1 and a < b]
    for a, b in edges:
        fa, fb = f[sl(a)], f[sl(b)]
        cross = (fa < 0) != (fb < 0)
        t = np.where(cross, fa / np.where(cross, fa - fb, 1), 0).astype(np.float32)
        for i in range(3):
            acc[..., i] += np.where(cross, a[i] + t * (b[i] - a[i]), 0)
        num += cross
    idx = -np.ones(active.shape, np.int64)
    cells = np.argwhere(active)
    idx[active] = np.arange(len(cells))
    avg = acc[active] / num[active][:, None]
    verts = F.lo + F.h * (cells + avg)
    del acc, num
    faces = []
    for axis in range(3):
        o = [0, 0, 0]
        o[axis] = 1
        a = inside[:nx - o[0], :ny - o[1], :nz - o[2]]
        b = inside[o[0]:, o[1]:, o[2]:]
        e = np.argwhere(a != b)
        u, v = [i for i in range(3) if i != axis]
        e = e[(e[:, u] > 0) & (e[:, v] > 0) & (e[:, axis] < f.shape[axis] - 1)]
        e = e[(e[:, u] < f.shape[u] - 1) & (e[:, v] < f.shape[v] - 1)]
        flip = inside[tuple(e.T)]
        quads = []
        for du, dv in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            c = e.copy()
            c[:, u] += du
            c[:, v] += dv
            quads.append(idx[tuple(c.T)])
        q = np.stack(quads, 1)
        q[flip] = q[flip][:, ::-1]
        if axis == 1:
            q = q[:, ::-1]
        faces.append(q)
    faces = np.concatenate(faces)
    faces = faces[(faces >= 0).all(1)]
    return verts, faces


def numpy_mesh(name, verts_godot, faces):
    v = np.column_stack([verts_godot[:, 0], -verts_godot[:, 2], verts_godot[:, 1]]).astype(np.float32)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    nf = faces.shape[1]
    me.loops.add(len(faces) * nf)
    me.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
    me.polygons.add(len(faces))
    me.polygons.foreach_set("loop_start", np.arange(0, len(faces) * nf, nf, dtype=np.int32))
    me.update(calc_edges=True)
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def body_high():
    F = body_field(.0075 if FAST else .0048)
    verts, faces = surface_nets(F)
    ob = numpy_mesh("BodyHigh", verts, faces)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris(quad_method="BEAUTY")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    lap = ob.modifiers.new("relax", "SMOOTH")
    lap.factor = .5
    lap.iterations = 2 if FAST else 5
    apply_all(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


# ----------------------------------------------------------- conversions
def G2B(p):
    return Vector((p[0], -p[2], p[1]))


def B2G(v):
    return (v[0], v[2], -v[1])


def smooth01(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def tnoise(shape, cutoff, seed):
    """Tileable band-limited noise in [-1, 1] (FFT filtered white noise)."""
    g = np.random.default_rng(seed)
    w = g.standard_normal(shape)
    fy = np.fft.fftfreq(shape[0])[:, None]
    fx = np.fft.fftfreq(shape[1])[None, :]
    if np.isscalar(cutoff):
        cutoff = (cutoff, cutoff)
    k = np.exp(-((fy / cutoff[0]) ** 2 + (fx / cutoff[1]) ** 2))
    n = np.real(np.fft.ifft2(np.fft.fft2(w) * k))
    return n / (np.abs(n).max() + 1e-9)


def value_noise3(P, cell, seed):
    """Smooth 3D value noise at points P (N,3) with lattice spacing 'cell'."""
    g = np.random.default_rng(seed)
    table = g.random(4096)
    q = P / cell
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)

    def h(a, b, c):
        return table[(a * 73856093 ^ b * 19349663 ^ c * 83492791) & 4095]
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = ((f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1])
                     * (f[:, 2] if dz else 1 - f[:, 2]))
                out = out + w * h(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz)
    return out * 2 - 1


def image(name, size, pixels, color=True, path=None):
    """pixels: (h, w, 3|4) float linear (colour) or raw (data)."""
    h, w = pixels.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.colorspace_settings.name = "sRGB" if color else "Non-Color"
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = pixels[..., :3]
    if color:  # images.new expects display-referred values for sRGB buffers
        px[..., :3] = np.where(px[..., :3] <= .0031308, px[..., :3] * 12.92,
                               1.055 * np.power(np.clip(px[..., :3], 0, None), 1 / 2.4) - .055)
    img.pixels.foreach_set(px.ravel())
    finish_image(img)
    return img


def finish_image(img):
    img.file_format = "JPEG"
    tmp = Path(tempfile.gettempdir()) / f"murg-{img.name}.jpg"
    img.filepath_raw = str(tmp)
    bpy.context.scene.render.image_settings.quality = 88
    img.save()
    img.pack()
    try:
        tmp.unlink()
    except OSError:
        pass


def pbr(name, color=(.5, .5, .5), rough=.6, metal=0.0, albedo=None, normal=None,
        rough_map=None, normal_strength=1.0, uv_scale=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    mapping = None
    if uv_scale:
        uv = nt.nodes.new("ShaderNodeTexCoord")
        mapping = nt.nodes.new("ShaderNodeMapping")
        mapping.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1)
        nt.links.new(uv.outputs["UV"], mapping.inputs["Vector"])

    def tex(img):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        if mapping:
            nt.links.new(mapping.outputs["Vector"], n.inputs["Vector"])
        return n
    if albedo:
        nt.links.new(tex(albedo).outputs["Color"], bsdf.inputs["Base Color"])
    if normal:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = normal_strength
        nt.links.new(tex(normal).outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if rough_map:
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(tex(rough_map).outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    return mat


# ------------------------------------------------------------ small parts
def build_mesh(name, verts, faces, uvs=None, mat=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.validate()
    if uvs is not None:
        layer = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                layer.data[li].uv = uvs[me.loops[li].vertex_index]
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if mat:
        me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return ob


def grid_mesh(name, P, mat=None, closed_u=False, uv_scale=(1, 1)):
    """P: (nu, nv) list of Blender points."""
    nu, nv = len(P), len(P[0])
    verts, uvs, faces = [], [], []
    for i in range(nu):
        for j in range(nv):
            verts.append(P[i][j])
            uvs.append((i / (nu - 1) * uv_scale[0], j / (nv - 1) * uv_scale[1]))
    for i in range(nu - 1 + closed_u):
        for j in range(nv - 1):
            a, b = i * nv + j, ((i + 1) % nu) * nv + j
            faces.append((a, b, b + 1, a + 1))
    return build_mesh(name, verts, faces, uvs, mat)


def solidify(ob, thickness, offset=1.0):
    m = ob.modifiers.new("solid", "SOLIDIFY")
    m.thickness = thickness
    m.offset = offset
    m.use_even_offset = True
    m.use_rim = True
    apply_all(ob)
    return ob


def tube_mesh(name, pts, radius, seg=8, closed=False, mat=None, flat=1.0):
    pts = [Vector(p) for p in pts]
    n = len(pts)
    verts, faces, uvs = [], [], []
    ref = Vector((0, 0, 1))
    for i, p in enumerate(pts):
        a, b = pts[(i - 1) % n if closed else max(i - 1, 0)], pts[(i + 1) % n if closed else min(i + 1, n - 1)]
        t = (b - a).normalized()
        if abs(t.dot(ref)) > .9:
            ref = Vector((1, 0, 0))
        u = t.cross(ref).normalized()
        v = t.cross(u).normalized()
        r = radius(i / (n - 1)) if callable(radius) else radius
        for j in range(seg):
            ang = 2 * math.pi * j / seg
            verts.append(p + u * (r * math.cos(ang)) + v * (r * flat * math.sin(ang)))
            uvs.append((j / seg, i / max(n - 1, 1)))
    rings = n if closed else n - 1
    for i in range(rings):
        for j in range(seg):
            a, b = i * seg + j, i * seg + (j + 1) % seg
            c, d = ((i + 1) % n) * seg + (j + 1) % seg, ((i + 1) % n) * seg + j
            faces.append((a, b, c, d))
    if not closed:
        for end in (0, n - 1):
            c = sum(verts[end * seg:(end + 1) * seg], Vector()) / seg
            verts.append(c)
            uvs.append((.5, end / max(n - 1, 1)))
            ci = len(verts) - 1
            for j in range(seg):
                f = (end * seg + j, end * seg + (j + 1) % seg, ci)
                faces.append(f[::-1] if end == 0 else f)
    return build_mesh(name, verts, faces, uvs, mat)


HOOF = {"F": (.128, .115, .072), "H": (.118, .108, .066)}


def hoof_mesh(leg, side, mat):
    kind = leg[0]
    length, width, height = HOOF[kind]
    cx, cz = SOLE[kind], (.140 if kind == "F" else .160) * side
    k, levels = 32, 7
    verts, uvs = [], []
    for lv in range(levels):
        s = lv / (levels - 1)
        for j in range(k):
            a = 2 * math.pi * j / k
            c, sn = math.cos(a), math.sin(a)
            ht = height * (.56 + .44 * (.5 + .5 * c))
            y = ht * s
            back = c < 0
            rx = length / 2 * (1 if not back else .93)
            rz = width / 2 * (1 if not back else .90 + .1 * (1 + c))
            shrink = 1 - .19 * s
            setback = y / math.tan(math.radians(52)) * max(c, 0)
            x = cx + rx * c * shrink - setback * .9 + (.006 * s if back else 0)
            z = cz + rz * sn * (shrink + (.03 * s if back else 0))
            # heel bulbs swell at the back top
            if back and s > .6:
                x -= .010 * (s - .6) / .4 * (-c)
            verts.append(G2B((x, max(y, .0015) if lv else .0015, z)))
            uvs.append((j / k, .05 + .85 * s))
    faces = []
    for lv in range(levels - 1):
        for j in range(k):
            a, b = lv * k + j, lv * k + (j + 1) % k
            faces.append((a, b, b + k, a + k))
    # concave sole and a closed top hidden inside the pastern skin
    verts.append(G2B((cx, .008, cz)))
    uvs.append((.5, .02))
    sole = len(verts) - 1
    for j in range(k):
        faces.append((sole, (j + 1) % k, j))
    top = sum(verts[(levels - 1) * k:], Vector()) / k + Vector((0, 0, -.01))
    verts.append(top)
    uvs.append((.5, .97))
    ti = len(verts) - 1
    for j in range(k):
        faces.append(((levels - 1) * k + j, (levels - 1) * k + (j + 1) % k, ti))
    return build_mesh(f"Hoof{leg}{'R' if side > 0 else 'L'}", verts, faces, uvs, mat)


def ear_mesh(side, mat):
    base, tip = Vector(G2B(mirror(EAR[0], side))), Vector(G2B(mirror(EAR[1], side)))
    axis = (tip - base)
    L = axis.length
    axis.normalize()
    out = Vector((0, -side, 0))
    fwd = Vector((1, 0, 0))
    opening = (fwd * 1.0 + out * .55)
    opening = (opening - axis * opening.dot(axis)).normalized()
    across = axis.cross(opening).normalized()
    rings = []
    for i in range(13):
        t = i / 12
        w = .034 * math.sin(math.pi * min(.5 + .5 * t, 1.0) ** 1.0) * (1 - t ** 2.2) + .002
        w = (.026 + .014 * math.sin(math.pi * t ** .8)) * (1 - t ** 1.8) + .0015
        d = .017 * (1 - .7 * t) + .002
        c = base + axis * (L * t) - opening * (.012 * math.sin(math.pi * t))
        ring = []
        for j in range(20):
            a = 2 * math.pi * j / 20
            u = math.cos(a)
            front = math.sin(a) > 0
            if front:
                y = d * (.85 * abs(u) ** 3 - .35 * (1 - abs(u)))
            else:
                y = d * (.85 * abs(u) ** 3 - 1.15 * abs(math.sin(a)))
            ring.append(c + across * (w * u) + opening * y)
        rings.append(ring)
    ob = loft(f"Ear{'R' if side > 0 else 'L'}", rings)
    ob.data.materials.append(mat)
    layer = ob.data.uv_layers.new(name="UVMap")
    for poly in ob.data.polygons:
        for li in poly.loop_indices:
            vi = ob.data.loops[li].vertex_index
            layer.data[li].uv = ((vi % 20) / 20, min(vi // 20, 12) / 12)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


EYE = (.982, 1.536, .103)


def eye_mesh(side, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=.021,
                                         location=G2B(mirror(EYE, side)))
    ob = bpy.context.object
    ob.name = f"Eye{'R' if side > 0 else 'L'}"
    ob.scale = (1.1, .78, .92)
    apply_all(ob)
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


# ------------------------------------------------------------- surfaces
class Skin:
    """Ray and nearest queries against the sculpted body (Godot in, Blender out)."""

    def __init__(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(ob, dg)

    def ring(self, centre, direction, offset=0.0):
        c, d = G2B(centre), G2B(direction).normalized()
        hit = self.bvh.ray_cast(c + d * .9, -d, 2.0)
        if hit[0] is None:
            return c, d
        n = hit[1]
        if n.dot(d) < 0:
            n = -n
        return hit[0] + n * offset, n

    def nearest(self, p):
        loc, n, _, dist = self.bvh.find_nearest(p)
        return loc, n


def around(theta, top=1.0):
    """Direction in the horse cross-section: 0 = dorsal, + toward the right side."""
    return (0.0, math.cos(theta) * top, math.sin(theta))


def strap(name, points, normals, width, thick, mat, offset=.003, uv_len=.2):
    P = [p + n * (offset + thick / 2) for p, n in zip(points, normals)]
    verts, faces, uvs = [], [], []
    dist = 0.0
    for i, (p, n) in enumerate(zip(P, normals)):
        a, b = P[max(i - 1, 0)], P[min(i + 1, len(P) - 1)]
        t = (b - a).normalized()
        s = t.cross(n).normalized()
        nn = s.cross(t).normalized()
        if i:
            dist += (P[i] - P[i - 1]).length
        for cu, cv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            verts.append(p + s * (cu * width / 2) + nn * (cv * thick / 2))
            uvs.append(((cu + 1) / 2 * .25 + (.5 if cv > 0 else 0), dist / uv_len))
    for i in range(len(P) - 1):
        for j in range(4):
            a, b = i * 4 + j, i * 4 + (j + 1) % 4
            faces.append((a, b, b + 4, a + 4))
    faces.append((3, 2, 1, 0))
    m = (len(P) - 1) * 4
    faces.append((m, m + 1, m + 2, m + 3))
    return build_mesh(name, verts, faces, uvs, mat)


def resample(points, step):
    pts = [Vector(p) for p in points]
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, int((b - a).length / step))
        for i in range(1, n + 1):
            out.append(a.lerp(b, i / n))
    return out


def on_skin(skin, points_g, offset, push=.0):
    """Project Godot points to the body surface along the nearest normal."""
    P, N = [], []
    for p in points_g:
        loc, n = skin.nearest(G2B(p))
        P.append(loc + n * push)
        N.append(n)
    # smooth normals along the strap
    N2 = []
    for i in range(len(N)):
        acc = Vector()
        for j in range(max(0, i - 2), min(len(N), i + 3)):
            acc += N[j]
        N2.append(acc.normalized())
    return P, N2


def head_ring(skin, t, phi, offset=0.0):
    (ax, ay), (bx, by) = HEAD_AXIS
    centre = (ax + (bx - ax) * t, ay + (by - ay) * t, 0)
    d = Vector((bx - ax, by - ay)).normalized()
    n = Vector((-d.y, d.x))
    if n.y < 0:
        n = -n
    direction = (n.x * math.cos(phi), n.y * math.cos(phi), math.sin(phi))
    return skin.ring(centre, direction, offset)


# ------------------------------------------------------------------ hair
def lock(name_parts, root, n_root, length, side_dir, width, thick, skin, gravity=.30,
         segs=8, start=None, clearance=.006, jitter=None, mats=None):
    p = Vector(root)
    d = (start if start is not None else (n_root * .55 + side_dir * .45)).normalized()
    seg = length / segs
    pts = [p.copy()]
    for i in range(segs):
        d = (d + Vector((0, 0, -gravity * (1 + i * .15)))).normalized()
        if jitter is not None:
            d = (d + jitter * .06 * math.sin(i * 1.7 + jitter.x * 9)).normalized()
        q = p + d * seg
        loc, n = skin.nearest(q)
        gap = (q - loc).dot(n)
        if gap < clearance:
            q = loc + n * clearance
            d = (q - p).normalized()
        pts.append(q)
        p = q
    name_parts.append(pts)
    return pts


def lock_mesh(paths, widths, thick, name, mat, side_hint=None):
    verts, faces, uvs = [], [], []
    k = 4
    for li, pts in enumerate(paths):
        w0 = widths[li]
        base = len(verts)
        n = len(pts)
        u0 = (li * .137) % .8
        for i, p in enumerate(pts):
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
            t = (b - a).normalized()
            side = t.cross(Vector((0, 0, 1)))
            if side.length < .2:
                side = t.cross(Vector((1, 0, 0)))
            side.normalize()
            up = side.cross(t).normalized()
            s = i / (n - 1)
            w = w0 * (1 - .72 * s ** 1.3) + .0012
            th = thick * (1 - .6 * s) + .0008
            for j in range(k):
                ang = 2 * math.pi * j / k
                verts.append(p + side * (w * math.cos(ang)) + up * (th * math.sin(ang)))
                uvs.append((u0 + .2 * j / k, s))
        for i in range(n - 1):
            for j in range(k):
                a, b = base + i * k + j, base + i * k + (j + 1) % k
                faces.append((a, b, b + k, a + k))
        tip = len(verts)
        verts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * .01)
        uvs.append((u0 + .1, 1))
        for j in range(k):
            faces.append((base + (n - 1) * k + j, base + (n - 1) * k + (j + 1) % k, tip))
    return build_mesh(name, verts, faces, uvs, mat)


def mane_and_tail(skin, mat, lod=0):
    far = lod >= 2
    keep = 3 if far else 1
    widen = 2.2 if far else 1.0
    segs = 4 if far else 7
    g = np.random.default_rng(77)
    mane, mw = [], []
    count = 104
    for i in range(count):
        s = .985 - .80 * i / (count - 1)
        cx, cy = catmull(NECK_PATH, s)
        tx, ty = np.array(catmull(NECK_PATH, min(s + .02, 1))) - np.array(catmull(NECK_PATH, max(s - .02, 0)))
        dors = Vector((-ty, tx)).normalized()
        if dors.y < 0:
            dors = -dors
        row = (i % 2) * 2 - 1
        root, n = skin.ring((cx, cy, .006 * row), (dors.x, dors.y, .05 * row))
        if root.x < .41:
            break
        side = 1 if g.random() < .80 else -1
        if i % keep:
            continue
        t = min(i / (count * .78), 1)
        length = (.13 + .17 * math.sin(math.pi * (.15 + .85 * t)) ** .6) * (.82 + .36 * g.random())
        lat = Vector((0, -side, 0))
        start = (lat * .75 + n * .40 + Vector((-.18, 0, 0))).normalized()
        jitter = Vector((g.random(), g.random(), g.random()))
        lock(mane, root, n, length, lat, .02, .006, skin, gravity=.40, segs=segs, start=start,
             jitter=jitter, clearance=.004 + .010 * g.random())
        mw.append((.017 + .010 * g.random()) * widen)
    for i in range(0, 11, 2 if far else 1):
        lat = (i - 5) / 5
        root, n = head_ring(skin, .025, lat * .30)
        start = (Vector((1, 0, .25)) + n * .35 + Vector((0, -lat * .2, 0))).normalized()
        lock(mane, root, n, .15 + .06 * g.random(), Vector((0, -lat * .3, 0)), .012, .004, skin,
             gravity=.20, segs=segs, start=start, clearance=.004 + .004 * g.random())
        mw.append(.014 * widen)
    tail, tw = [], []
    dock = [Vector(G2B(p)) for p in ((-.690, 1.300, 0), (-.760, 1.235, 0), (-.800, 1.150, 0), (-.826, 1.050, 0))]
    n_tail = 104
    for i in range(0, n_tail, keep):
        s = .04 + .96 * ((i * .618) % 1)
        k = min(int(s * 3), 2)
        u = s * 3 - k
        a = dock[k].lerp(dock[k + 1], u)
        t = (dock[k + 1] - dock[k]).normalized()
        ang = (i * 2.399963) % (2 * math.pi)
        lat = Vector((0, math.cos(ang), 0))
        up = t.cross(Vector((0, 1, 0))).normalized()
        if up.z < 0:
            up = -up
        out = (lat + up * math.sin(ang)).normalized()
        if math.sin(ang) < -.5:
            out = (lat * 1.4 - up * .2).normalized()
        root = a + out * .040
        end_y = .36 + .10 * g.random() + .06 * (1 - s)
        drop = max(.25, root.z - end_y)
        start = (t * .65 + out * .35).normalized()
        lock(tail, root, out, drop * 1.08, Vector((-1, 0, 0)), .02, .008, skin, gravity=.55, segs=segs + 2,
             start=start, jitter=Vector((g.random(), g.random(), g.random())), clearance=.010 + .012 * g.random())
        tw.append((.012 + .009 * g.random()) * widen)
    m = lock_mesh(mane, mw, .006, f"Mane_LOD{lod}", mat)
    t = lock_mesh(tail, tw, .008, f"Tail_LOD{lod}", mat)
    return m, t


# ------------------------------------------------------------------ tack
SADDLE_X = (-.255, .215)


def saddle_set(skin, mats, lod=0):
    leather, wool, iron, dark = mats
    parts = []
    du = 1 if lod == 0 else 3
    nu = 18 // du

    def patch(name, xs, thetas, off, mat, thick, uvs=(1, 1), bump=None, yc=1.0):
        P = []
        for x in np.linspace(*xs, nu):
            row = []
            for th in np.linspace(*thetas, max(5, 13 // du)):
                o = off + (bump(x, th) if bump else 0)
                p, n = skin.ring((x, yc, 0), around(th), o)
                row.append(p)
            P.append(row)
        ob = grid_mesh(name, P, mat, uv_scale=uvs)
        return solidify(ob, thick)

    parts.append(patch("Blanket", (-.335, .300), (-1.24, 1.24), .006, wool, .010, (1, 3)))

    def seat_shape(x, th):
        pommel = .048 * math.exp(-((x - .180) / .045) ** 2) * max(0, 1 - (th / .70) ** 2)
        cantle = .060 * math.exp(-((x + .222) / .040) ** 2) * max(0, 1 - (th / .80) ** 2)
        return pommel + cantle + .012 * math.cos(th)
    parts.append(patch("Seat", SADDLE_X, (-.86, .86), .020, leather, .016, (2, 2), seat_shape))
    for side in ((1, -1) if lod < 2 else ()):
        parts.append(patch(f"Skirt{side}", (-.205, .245), tuple(sorted((side * .70, side * 1.24))), .019,
                           leather, .007, (2, 1)))
    # girth around the barrel behind the elbows
    P, N = [], []
    for th in np.linspace(1.10, 2 * math.pi - 1.10, 30 // du):
        p, n = skin.ring((.225, .98, 0), around(th), .0)
        P.append(p)
        N.append(n)
    parts.append(strap("Girth", P, N, .070, .007, dark, .004))
    if lod < 2:
        for side in (1, -1):
            p, n = skin.ring((.225, .98, 0), around(side * 1.18), .012)
            bpy.ops.mesh.primitive_cube_add(size=1, location=p)
            b = bpy.context.object
            b.name = f"Buckle{side}"
            b.scale = (.052, .012, .040)
            b.rotation_euler = (math.atan2(n.z, -n.y) - math.pi / 2, 0, 0)
            apply_all(b)
            b.data.materials.append(iron)
            parts.append(b)
    return parts


def stirrup_set(skin, mats, side, lod=0):
    leather, wool, iron, dark = mats
    bar = G2B(mirror(STIRRUP_BAR, side))
    eye = G2B(stirrup_eye(skin, side))
    pts = [bar]
    for y in np.linspace(1.25, .92, 6):
        p, n = skin.ring((.11, y, 0), (0, 0, side), .036)
        pts.append(p)
    pts.append(eye)
    pts = resample(pts, .03)
    N = [Vector((0, -side, 0)) for _ in pts]
    leathers = strap(f"Leather{'R' if side > 0 else 'L'}", pts, N, .028, .005, leather, 0.0)
    # iron: an arch in the plane of the horse's side while hanging free
    arch = []
    for a in np.linspace(0, 2 * math.pi, 26, endpoint=False):
        x = .058 * math.sin(a)
        y = -.058 + .060 * math.cos(a)
        if y < -.112:
            y = -.112
        arch.append(eye + Vector((x, 0, y)))
    seg = 8 if lod == 0 else 5
    iron_ob = tube_mesh(f"Iron{'R' if side > 0 else 'L'}", arch, .0065, seg, True, iron)
    bpy.ops.mesh.primitive_cube_add(size=1, location=eye + Vector((0, 0, -.116)))
    tread = bpy.context.object
    tread.name = f"Tread{side}"
    tread.scale = (.118, .052, .008)
    apply_all(tread)
    tread.data.materials.append(iron)
    return [leathers, iron_ob, tread]


def stirrup_eye(skin, side):
    p, n = skin.ring((.10, .95, 0), (0, 0, side), .0)
    g = B2G(p)
    return (.10, .80, (abs(g[2]) + .040) * side)


def bridle_set(skin, mats, lod=0):
    leather, wool, iron, dark = mats
    out = []
    step = 1 if lod == 0 else 2

    def path(name, samples, width=.018):
        P, N = [], []
        for t, phi in samples:
            p, n = head_ring(skin, t, phi, .0)
            P.append(p)
            N.append(n)
        out.append(strap(name, P, N, width, .004, leather, .003))
    path("Crown", [(.035, a) for a in np.linspace(-1.75, 1.75, 23 // step)])
    path("Brow", [(.125, a) for a in np.linspace(-1.45, 1.45, 17 // step)], .016)
    for side in (1, -1):
        path(f"Cheek{side}", [(t, side * (1.66 + .14 * (t - .04) / .7)) for t in np.linspace(.04, .74, 18 // step)])
        path(f"Throat{side}", [(t, side * a) for t, a in zip(np.linspace(.05, .0, 8), np.linspace(1.7, 3.1, 8))], .014)
    path("Nose", [(.585, a) for a in np.linspace(0, 2 * math.pi, 33 // step)], .022)
    for side in (1, -1):
        p, n = head_ring(skin, .76, side * 1.90, .010)
        ring = [p + Vector((.030 * math.cos(a), 0, .030 * math.sin(a))) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)]
        out.append(tube_mesh(f"BitRing{side}", ring, .004, 6 if lod == 0 else 4, True, iron))
    if lod < 2:
        a, _ = head_ring(skin, .76, 1.90, -.01)
        b, _ = head_ring(skin, .76, -1.90, -.01)
        out.append(tube_mesh("Mouthpiece", [a, (a + b) / 2 + Vector((-.006, 0, -.004)), b], .006, 6, False, iron))
    return out


def rest_reins(skin, mats):
    leather = mats[0]
    out = []
    for side in (1, -1):
        bit, _ = head_ring(skin, .76, side * 1.90, .010)
        g = [B2G(bit), (1.02, 1.32, .095 * side), (.90, 1.29, .135 * side), (.76, 1.29, .17 * side),
             (.63, 1.32, .195 * side), (.53, 1.37, .16 * side), (.47, 1.415, .07 * side), (.455, 1.43, 0)]
        g = [catmull(g, i / 40) for i in range(41)]
        P, N = on_skin(skin, g[1:], 0)
        pts = [bit] + [p + n * .009 for p, n in zip(P, N)]
        out.append(strap(f"Rein{side}", pts, [N[0]] + N, .016, .004, leather, .0))
    return out


# ------------------------------------------------------------------- rig
LEG_INDEX = {"HR": 0, "FR": 1, "HL": 2, "FL": 3}


def leg_bones(code):
    kind, s = code[0], code[1]
    if kind == "F":
        return [f"Scapula{s}", f"Humerus{s}", f"Forearm{s}", f"CannonF{s}", f"PasternF{s}", f"HoofF{s}"]
    return [f"Femur{s}", f"Tibia{s}", f"CannonH{s}", f"PasternH{s}", f"HoofH{s}"]


def build_rig():
    arm_data = bpy.data.armatures.new("MurgRig")
    arm = bpy.data.objects.new("MurgRig", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def bone(name, head, tail, parent=None, connect=False):
        b = eb.new(name)
        b.head, b.tail = G2B(head), G2B(tail)
        b.align_roll(Vector((0, -1, 0)) if abs((b.tail - b.head).normalized().y) < .9 else Vector((0, 0, 1)))
        if parent:
            b.parent = eb[parent]
            b.use_connect = connect
        return b
    bone("Root", (0, 0, 0), (0, .25, 0))
    for name, h, t, parent in SPINE:
        connect = parent != "Root" and (eb[parent].tail - G2B(h)).length < 1e-4
        bone(name, h, t, parent, connect)
    for side, s in ((1, "R"), (-1, "L")):
        names = leg_bones("F" + s)
        joints = [mirror(p, side) for _, p in FRONT]
        for i, n in enumerate(names):
            bone(n, joints[i], joints[i + 1], "Chest" if i == 0 else names[i - 1], i > 0)
        names = leg_bones("H" + s)
        joints = [mirror(p, side) for _, p in HIND]
        for i, n in enumerate(names):
            bone(n, joints[i], joints[i + 1], "Croup" if i == 0 else names[i - 1], i > 0)
        bone(f"Ear{s}", mirror(EAR[0], side), mirror(EAR[1], side), "Head")
        bone(f"Stirrup{s}", mirror(STIRRUP_BAR, side), (.10, .80, .27 * side), "Back")
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.data.bones["Root"].use_deform = False
    arm.show_in_front = True
    return arm


def set_stirrup_rest(arm, skin):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for side, s in ((1, "R"), (-1, "L")):
        arm.data.edit_bones[f"Stirrup{s}"].tail = G2B(stirrup_eye(skin, side))
    bpy.ops.object.mode_set(mode="OBJECT")


def parent_to(ob, arm, weights=None, auto=False):
    """Parent ob with an Armature modifier; weights: dict group -> list of (index, w)."""
    if auto:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        arm.select_set(True)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
        return ob
    ob.parent = arm
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    if weights:
        for g, items in weights.items():
            vg = ob.vertex_groups.get(g) or ob.vertex_groups.new(name=g)
            for i, w in items:
                vg.add([i], w, "REPLACE")
    return ob


def rigid(ob, arm, bone):
    return parent_to(ob, arm, {bone: [(v.index, 1.0) for v in ob.data.vertices]})


def transfer_weights(src, dst, arm, mapping="POLYINTERP_NEAREST"):
    dst.parent = arm
    for g in src.vertex_groups:
        if not dst.vertex_groups.get(g.name):
            dst.vertex_groups.new(name=g.name)
    m = dst.modifiers.new("dt", "DATA_TRANSFER")
    m.object = src
    m.use_vert_data = True
    m.data_types_verts = {"VGROUP_WEIGHTS"}
    m.vert_mapping = mapping
    m.layers_vgroup_select_src = "ALL"
    m.layers_vgroup_select_dst = "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    dst.select_set(True)
    bpy.context.view_layer.objects.active = dst
    bpy.ops.object.modifier_apply(modifier=m.name)
    a = dst.modifiers.new("Armature", "ARMATURE")
    a.object = arm
    return dst


def segment_weights(ob, arm, bones, power=4.0, top=2):
    """Inverse-distance weights to bone segments (hair, tail)."""
    segs = []
    for b in bones:
        bb = arm.data.bones[b]
        segs.append((b, Vector(bb.head_local), Vector(bb.tail_local)))
    groups = {b: [] for b in bones}
    for v in ob.data.vertices:
        p = v.co
        ds = []
        for b, h, t in segs:
            ab = t - h
            u = max(0, min(1, (p - h).dot(ab) / ab.length_squared))
            ds.append(((p - (h + ab * u)).length + 1e-4, b))
        ds.sort()
        ws = [(1 / d ** power, b) for d, b in ds[:top]]
        tot = sum(w for w, _ in ws)
        for w, b in ws:
            groups[b].append((v.index, w / tot))
    return parent_to(ob, arm, groups)


def clean_weights(ob, limit=4):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=limit)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)

# ------------------------------------------------------------- coat paint
def godot_coords(ob):
    co = np.zeros(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return np.column_stack([co[:, 0], co[:, 2], -co[:, 1]])


def coat_colours(P):
    """Per-vertex bay coat with black points (linear RGB) and roughness."""
    X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
    n_lo = value_noise3(P, .22, 3)
    n_mid = value_noise3(P, .06, 4)
    n_fine = value_noise3(P * np.array([.35, 1, 1]), .012, 5)
    bay = np.array([.138, .050, .020])
    dark = np.array([.062, .026, .013])
    light = np.array([.205, .098, .046])
    black = np.array([.016, .012, .010])
    skin = np.array([.030, .024, .022])
    dust = np.array([.105, .088, .066])
    col = bay[None] * (1 + .10 * n_lo[:, None] + .05 * n_mid[:, None])
    # countershading: darker topline and crest, lighter belly, flank and elbow
    top = smooth01(1.08, 1.40, Y) * np.exp(-(Z / .20) ** 2)
    crest = smooth01(.06, .0, np.abs(Z)) * smooth01(1.25, 1.55, Y) * (X > .35) * (X < .95)
    col = col * (1 - .45 * top[:, None]) + dark[None] * .45 * top[:, None]
    col = col * (1 - .6 * crest[:, None]) + black[None] * .6 * crest[:, None]
    belly = smooth01(.86, .74, Y) * (X > -.45) * (X < .52) * smooth01(.10, .22, np.abs(Z))
    inner = np.exp(-((X + .36) / .1) ** 2 - ((Y - .90) / .10) ** 2)
    col = col * (1 - .35 * (belly + inner)[:, None]) + light[None] * .35 * (belly + inner)[:, None]
    # faint dapples on barrel and quarters
    g = np.random.default_rng(11)
    seeds = np.column_stack([g.uniform(-.8, .7, 520), g.uniform(.8, 1.45, 520), g.uniform(-.32, .32, 520)])
    dmin = np.full(len(P), 9.0, np.float32)
    for a in range(0, len(seeds), 40):
        d = np.linalg.norm(P[:, None, :] - seeds[None, a:a + 40, :], axis=2).min(1)
        dmin = np.minimum(dmin, d)
    dap = smooth01(.022, .040, dmin) * smooth01(.85, 1.0, Y) * smooth01(.45, -.2, np.abs(X + .1) - .25)
    col *= (1 - .07 * dap)[:, None]
    # black points below the knees and hocks, irregular border
    edge = .045 * n_mid
    front = (X > .30) & (np.abs(Z) > .07)
    hind = (X < -.25) & (np.abs(Z) > .07)
    pts = np.where(front, smooth01(.62 + edge, .52 + edge, Y), 0.0)
    pts = np.maximum(pts, np.where(hind, smooth01(.66 + edge, .56 + edge, Y), 0.0))
    pts = np.maximum(pts, np.where(front, .5 * smooth01(.78, .62, Y) * smooth01(-.02, .03, X - .50), 0))
    col = col * (1 - pts[:, None]) + black[None] * pts[:, None]
    # head: dark muzzle skin, slightly mealy surround, eye ring
    (ax, ay), (bx, by) = HEAD_AXIS
    hv = np.array([bx - ax, by - ay])
    ht = ((X - ax) * hv[0] + (Y - ay) * hv[1]) / (hv @ hv)
    on_head = (X > .82) & (Y > 1.15)
    muzzle = smooth01(.84, .93, ht) * on_head
    mealy = np.exp(-((ht - .80) / .07) ** 2) * on_head * .45
    col = col * (1 - mealy[:, None]) + light[None] * mealy[:, None] * 1.05
    col = col * (1 - muzzle[:, None]) + skin[None] * muzzle[:, None]
    eye = np.exp(-(((X - EYE[0]) ** 2 + (Y - EYE[1]) ** 2 + (np.abs(Z) - EYE[2]) ** 2) / .026 ** 2))
    col = col * (1 - .7 * eye[:, None]) + skin[None] * .7 * eye[:, None]
    # chestnuts (horny patches inside forearm and hock)
    for c in ((.515, .64, .115), (-.60, .46, .135)):
        m = np.exp(-(((X - c[0]) / .018) ** 2 + ((Y - c[1]) / .03) ** 2 + ((np.abs(Z) - c[2]) / .03) ** 2))
        col = col * (1 - m[:, None]) + np.array([.03, .025, .02])[None] * m[:, None]
    # hair grain and road dust on the lower legs
    col *= (1 + .07 * n_fine)[:, None]
    dirt = smooth01(.30, .04, Y) * .5 + belly * .08
    col = col * (1 - dirt[:, None]) + dust[None] * dirt[:, None]
    rough = .60 + .06 * pts + .16 * dirt - .14 * muzzle + .04 * n_mid
    return np.clip(col, 0, 1), np.clip(rough, .2, .95)


def store_colour(ob, name, values):
    attr = ob.data.color_attributes.new(name=name, type="FLOAT_COLOR", domain="POINT")
    rgba = np.ones((len(values), 4), np.float32)
    rgba[:, :3] = values if values.ndim == 2 else values[:, None]
    attr.data.foreach_set("color", rgba.ravel())


def decimated(src, name, faces):
    me = src.data.copy()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ratio = min(1.0, faces / max(sum(len(p.vertices) - 2 for p in me.polygons), 1))
    m = ob.modifiers.new("dec", "DECIMATE")
    m.ratio = ratio
    m.use_collapse_triangulate = True
    apply_all(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    for n in [a.name for a in ob.data.color_attributes]:
        ob.data.color_attributes.remove(ob.data.color_attributes[n])
    ob.data.name = name
    return ob


def smart_uv(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.004, area_weight=0.0,
                             correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=.004, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake_body(high, low):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.render.bake.use_selected_to_active = True
    s.render.bake.cage_extrusion = .012
    s.render.bake.max_ray_distance = .03
    s.render.bake.margin = 8
    hm = bpy.data.materials.new("CoatSource")
    hm.use_nodes = True
    nt = hm.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "Coat"
    nt.links.new(attr.outputs["Color"], emit.inputs["Color"])
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    # hair grain for the normal pass: streaks along the body, down on the legs
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (20, 420, 260)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.0
    noise.inputs["Detail"].default_value = 3
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = .10
    bump.inputs["Distance"].default_value = .0015
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    high.data.materials.clear()
    high.data.materials.append(hm)

    lm = bpy.data.materials.new("BakeTarget")
    lm.use_nodes = True
    low.data.materials.clear()
    low.data.materials.append(lm)
    target = lm.node_tree.nodes.new("ShaderNodeTexImage")
    lm.node_tree.nodes.active = target

    def run(kind, samples):
        img = bpy.data.images.new(f"bake_{kind}", TEX, TEX, alpha=False, float_buffer=True)
        img.colorspace_settings.name = "Non-Color"
        target.image = img
        s.cycles.samples = samples
        bpy.ops.object.select_all(action="DESELECT")
        high.select_set(True)
        low.select_set(True)
        bpy.context.view_layer.objects.active = low
        bpy.ops.object.bake(type=kind, normal_space="TANGENT") if kind == "NORMAL" else bpy.ops.object.bake(type=kind)
        px = np.zeros(TEX * TEX * 4, np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        return px.reshape(TEX, TEX, 4)[..., :3]
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    albedo = run("EMIT", 4)
    attr.attribute_name = "Rough"
    rough = run("EMIT", 4)[..., 0]
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    normal = run("NORMAL", 4)
    ao = run("AO", 48 if not FAST else 12)[..., 0]
    albedo = albedo * (.38 + .62 * ao[..., None])
    orm = np.stack([ao, rough, np.zeros_like(ao)], -1)
    return (image("MurgCoat", TEX, albedo), image("MurgCoatNormal", TEX, normal, False),
            image("MurgCoatORM", TEX, orm, False))


def generated_textures():
    """Original procedural images for hair, horn, leather, wool and ears."""
    g = np.random.default_rng(5)
    # hair: fine strands along v, sun-bleached tips
    h, w = 512, 256
    strands = np.repeat(g.random((1, w)), h, 0)
    strands = .55 * strands + .45 * np.repeat(tnoise((1, w), .25, 6), h, 0)
    along = tnoise((h, w), (.02, .5), 7)
    v = np.linspace(0, 1, h)[:, None]
    base = np.array([.026, .019, .015])
    tip = np.array([.085, .050, .028])
    hair = base + (tip - base) * smooth01(.45, 1, v)[..., None]
    hair = hair * (.55 + .85 * strands[..., None] ** 2 + .20 * along[..., None])
    hair_img = image("MurgHair", 0, np.clip(hair, 0, 1))
    # horn: vertical growth rings on a dark grey-brown wall
    h = w = 256
    u = np.linspace(0, 1, w)[None, :]
    rings = .5 + .5 * np.sin(u * 2 * math.pi * 46 + 3 * tnoise((1, w), .1, 8))
    horn = np.array([.030, .026, .022]) * (.75 + .3 * rings[..., None] + .25 * tnoise((h, w), .06, 9)[..., None])
    vv = np.linspace(0, 1, h)[:, None]
    horn = horn * (1 + .6 * smooth01(.85, 1, vv))[..., None]
    horn[:12] = np.array([.035, .032, .028])
    horn_img = image("MurgHorn", 0, np.clip(np.broadcast_to(horn, (h, w, 3)), 0, 1))
    # leather: tanned brown with pebbled grain, scuffs and darker oiled edges
    s = 512
    grain = tnoise((s, s), .18, 10) * .5 + tnoise((s, s), .05, 11) * .5
    scuff = np.clip(tnoise((s, s), .015, 12) * 2.2 - 1.2, 0, 1)
    leather = np.array([.115, .052, .022]) * (1 + .18 * grain[..., None]) + scuff[..., None] * np.array([.05, .035, .02])
    leather_img = image("MurgLeather", 0, np.clip(leather, 0, 1))
    gy, gx = np.gradient(grain * 1.2)
    nrm = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    leather_n = image("MurgLeatherNormal", 0, nrm * .5 + .5, False)
    # wool blanket: original striped twill (madder red, walnut black, ochre, natural)
    s = 512
    yy, xx = np.mgrid[0:s, 0:s]
    bands = [(.22, (.30, .035, .022)), (.05, (.020, .016, .014)), (.08, (.42, .26, .055)),
             (.04, (.020, .016, .014)), (.10, (.55, .50, .40)), (.04, (.020, .016, .014)),
             (.08, (.42, .26, .055)), (.05, (.020, .016, .014)), (.34, (.30, .035, .022))]
    edges = np.cumsum([b[0] for b in bands])
    t = yy / s
    wool = np.zeros((s, s, 3))
    for (width, c), e in zip(bands, edges):
        m = (t < e) & (t >= e - width)
        wool[m] = c
    twill = .5 + .5 * np.sin((xx + yy) * 2 * math.pi / 6)
    fuzz = tnoise((s, s), .3, 13)
    wool = wool * (.78 + .22 * twill[..., None] + .10 * fuzz[..., None])
    wool_img = image("MurgWool", 0, np.clip(wool, 0, 1))
    # ear: dark rim, greyer hair inside the cup
    h, w = 64, 64
    uu = np.linspace(0, 1, w)[None, :]
    inside = (np.sin(uu * 2 * math.pi) > .15) * smooth01(.0, .25, np.abs(np.sin(uu * 2 * math.pi)))
    vv = np.linspace(0, 1, h)[:, None]
    ear = np.array([.085, .036, .018]) * (1 - smooth01(.55, .95, vv))[..., None] + np.array([.018, .014, .012])
    ear = ear * (1 - inside[..., None] * .2) + inside[..., None] * np.array([.10, .085, .075]) * .8
    ear_img = image("MurgEar", 0, np.clip(np.broadcast_to(ear, (h, w, 3)), 0, 1))
    return hair_img, horn_img, leather_img, leather_n, wool_img, ear_img


# --------------------------------------------------------------- motion
GAITS = {  # legs in contract order: hind right, fore right, hind left, fore left
    "walk": dict(period=1.12, speed=1.40, touch=(0, .25, .50, .75), support=(.60, .56, .60, .56),
                 centre=(.04, -.03), lift=(.070, .080), fold=(.85, 1.10), carpus=1.05, hock=.45,
                 load=.13, breakover=(.55, .60), bob=.010, bob_phase=.12, pitch=.006, roll=.020,
                 yaw=.020, nod=.055, tail=.10),
    "trot": dict(period=.72, speed=2.85, touch=(0, .52, .50, .02), support=(.44, .40, .44, .40),
                 centre=(.05, -.03), lift=(.125, .150), fold=(1.25, 1.85), carpus=1.55, hock=.72,
                 load=.24, breakover=(.65, .70), bob=.024, bob_phase=.22, pitch=.010, roll=.012,
                 yaw=.010, nod=.022, tail=.06),
    "canter_left": dict(period=.55, speed=4.40, touch=(0, .26, .24, .47), support=(.40, .34, .40, .34),
                        centre=(.07, -.01), lift=(.140, .160), fold=(1.15, 1.70), carpus=1.45, hock=.68,
                        load=.28, breakover=(.65, .70), bob=.034, bob_phase=.93, pitch=.065,
                        roll=.015, yaw=.020, nod=.10, tail=.12, lead=-1),
}
_c = dict(GAITS["canter_left"])
_c.update(touch=(.24, .47, 0, .26), support=(.40, .34, .40, .34), lead=1)
GAITS["canter_right"] = _c
LEGS = ("HR", "FR", "HL", "FL")
IDLE_SPEEDUP = 4
SCAP_K = .55
SCAP_PIVOT = .35


def Rsag(a):
    return Matrix.Rotation(a, 3, "Y")


def joint(a, b, pole, l1, l2):
    axis = b - a
    dist = axis.length
    d = axis / dist if dist > 1e-6 else Vector((0, 0, -1))
    length = min(max(dist, abs(l1 - l2) + 1e-4), l1 + l2 - 1e-4)
    along = (l1 * l1 - l2 * l2 + length * length) / (2 * length)
    bend = math.sqrt(max(0.0, l1 * l1 - along * along))
    out = pole - d * d.dot(pole)
    return a + d * along + out.normalized() * bend


def keys(rows, t):
    return float(catmull(rows, t)[1]) if False else float(np.interp(t, [r[0] for r in rows], [r[1] for r in rows]))


def smooth_keys(rows, t):
    xs = [r[0] for r in rows]
    for i in range(len(xs) - 1):
        if xs[i] <= t <= xs[i + 1]:
            u = (t - xs[i]) / (xs[i + 1] - xs[i])
            u = u * u * (3 - 2 * u)
            return rows[i][1] + (rows[i + 1][1] - rows[i][1]) * u
    return rows[-1][1]


class Rig:
    def __init__(self, arm):
        self.arm = arm
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.parent = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
        self.rel = {n: (self.rest[p].inverted() @ self.rest[n] if p else self.rest[n]) for n, p in self.parent.items()}
        self.legs = {}
        for code in LEGS:
            names = leg_bones(code)
            bones = [arm.data.bones[n] for n in names]
            joints = [Vector(b.head_local) for b in bones] + [Vector(bones[-1].tail_local)]
            kind = code[0]
            side = 1 if code[1] == "R" else -1
            sole = G2B((SOLE[kind], 0, (.140 if kind == "F" else .160) * side))
            self.legs[code] = dict(names=names, joints=joints, sole=Vector(sole),
                                   lengths=[(joints[i + 1] - joints[i]).length for i in range(len(joints) - 1)])

    def chain(self, name, M_parent, extra=None, pivot=None):
        base = M_parent @ self.rel[name]
        if extra is None:
            return base
        h = base.translation if pivot is None else pivot
        return Matrix.Translation(h) @ extra.to_4x4() @ Matrix.Translation(-h) @ base

    @staticmethod
    def aim(rest, head, tail):
        rest_rot = rest.to_3x3()
        rest_dir = (rest_rot @ Vector((0, 1, 0))).normalized()
        q = rest_dir.rotation_difference((tail - head).normalized())
        return Matrix.Translation(head) @ (q.to_matrix() @ rest_rot).to_4x4()


def body_pose(rig, g, p, M, lead=0):
    """Fill M with trunk, neck, head and tail matrices for gait g at phase p."""
    two = 4 * math.pi * (p - g["bob_phase"])
    one = 2 * math.pi * p
    if g.get("lead"):
        bob = g["bob"] * math.cos(2 * math.pi * (p - g["bob_phase"]))
        pitch = g["pitch"] * math.cos(2 * math.pi * (p - .15))
        nod = -g["nod"] * math.cos(2 * math.pi * (p - .30))
        lumbar = .07 * math.cos(2 * math.pi * (p - .10))
    else:
        bob = -g["bob"] * math.cos(two)
        pitch = g["pitch"] * math.sin(two)
        nod = g["nod"] * math.sin(two + .9)
        lumbar = .015 * math.sin(two)
    lead = g.get("lead", 0)
    roll = g["roll"] * math.sin(one) + .012 * lead
    yaw = g["yaw"] * math.sin(one + .6) + .01 * lead
    torso_head = Vector(rig.rest["Torso"].translation)
    R = (Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(roll, 3, "X") @ Matrix.Rotation(-pitch, 3, "Y"))
    M["Root"] = rig.rest["Root"]
    M["Torso"] = (Matrix.Translation(torso_head + Vector((0, 0, bob))) @ R.to_4x4()
                  @ Matrix.Translation(-torso_head) @ rig.rest["Torso"])
    M["Ribs"] = rig.chain("Ribs", M["Torso"])
    M["Back"] = rig.chain("Back", M["Torso"], Matrix.Rotation(lumbar * .3, 3, "Y"))
    M["Chest"] = rig.chain("Chest", M["Back"])
    M["Loin"] = rig.chain("Loin", M["Torso"], Matrix.Rotation(-lumbar * .5, 3, "Y"))
    M["Croup"] = rig.chain("Croup", M["Loin"], Matrix.Rotation(-lumbar * .5 + .3 * pitch, 3, "Y"))
    up = -nod
    M["Neck1"] = rig.chain("Neck1", M["Chest"], Matrix.Rotation(up * .45 + pitch * .7, 3, "Y"))
    M["Neck2"] = rig.chain("Neck2", M["Neck1"], Matrix.Rotation(up * .30, 3, "Y"))
    M["Neck3"] = rig.chain("Neck3", M["Neck2"], Matrix.Rotation(up * .15, 3, "Y"))
    M["Head"] = rig.chain("Head", M["Neck3"], Matrix.Rotation(-up * .55 - pitch * .5, 3, "Y"))
    swing = g["tail"] * math.sin(one + 1.2)
    lift = .08 if g.get("lead") else 0
    parent = M["Croup"]
    for i in range(1, 6):
        r = Matrix.Rotation(swing * (.4 + .25 * i), 3, "Z") @ Matrix.Rotation(lift * (1.2 - .25 * i), 3, "Y")
        parent = M[f"Tail{i}"] = rig.chain(f"Tail{i}", parent, r)
    for s, sign in (("R", 1), ("L", -1)):
        M[f"Ear{s}"] = rig.chain(f"Ear{s}", M["Head"], Matrix.Rotation(.05 * math.sin(one * 2 + sign), 3, "Y"))
        M[f"Stirrup{s}"] = rig.chain(f"Stirrup{s}", M["Back"],
                                     Matrix.Rotation(.06 * math.sin(one * 2) + 2.5 * bob, 3, "Y")
                                     @ Matrix.Rotation(sign * (.03 + .04 * abs(math.sin(one))), 3, "X"))


def foot_target(rig, g, p, code):
    """Sole centre, hoof pitch, pastern pitch and joint flexion for one leg."""
    i = LEGS.index(code)
    front = code[0] == "F"
    leg = rig.legs[code]
    s = g["support"][i]
    D = g["speed"] * g["period"]
    u = (p - g["touch"][i]) % 1.0
    sole0 = leg["sole"]
    x0 = sole0.x + g["centre"][front]
    land, lift_x = x0 + D * s / 2, x0 - D * s / 2
    joints = leg["joints"]
    C0, T0 = joints[-2], joints[-1]
    toe_off = Vector((T0.x - sole0.x, 0, T0.z))
    bo_max = g["breakover"][front]
    BO = .17

    def stance(a):
        x = land - D * s * a
        theta = 0.0
        P = Vector((x, sole0.y, 0))
        if a > 1 - BO:
            theta = bo_max * ((a - (1 - BO)) / BO) ** 1.6
            toe = Vector((x + toe_off.x, sole0.y, toe_off.z))
            P = toe - Rsag(theta) @ toe_off
        return P, theta
    if u < s:
        a = u / s
        P, theta = stance(a)
        load = g["load"] * math.sin(math.pi * min(a / .9, 1))
        return dict(P=P, theta=theta, pastern=-load + .35 * theta, flex=0.0, swing=False)
    b = (u - s) / (1 - s)
    P1, th1 = stance(1.0)
    P2 = Vector((land, sole0.y, 0))
    m = -D * (1 - s)
    h00, h10, h01, h11 = (2 * b ** 3 - 3 * b * b + 1, b ** 3 - 2 * b * b + b, -2 * b ** 3 + 3 * b * b, b ** 3 - b * b)
    x = h00 * P1.x + h10 * m * .6 + h01 * P2.x + h11 * m * .6
    fold = g["fold"][front]
    if front:
        th = smooth_keys([(0, th1), (.33, fold), (.78, .10), (.92, -.07), (1, -.03)], b)
        flex = smooth_keys([(0, .25), (.33, g["carpus"]), (.68, .30), (.86, 0), (1, 0)], b)
    else:
        th = smooth_keys([(0, th1), (.30, fold), (.74, .06), (.90, -.05), (1, -.02)], b)
        flex = smooth_keys([(0, .15), (.32, g["hock"]), (.72, .12), (.90, 0), (1, 0)], b)
    height = g["lift"][front] * math.sin(math.pi * b ** .85) ** 1.2
    z = P1.z * (1 - b) + P2.z * b + height
    P = Vector((x, sole0.y, z))
    return dict(P=P, theta=th, pastern=.55 * th, flex=flex, swing=True)


def leg_pose(rig, code, t, M):
    leg = rig.legs[code]
    names, J, L = leg["names"], leg["joints"], leg["lengths"]
    front = code[0] == "F"
    sole0 = leg["sole"]
    P, theta = t["P"], t["theta"]
    C0, T0 = J[-2], J[-1]
    F0 = J[-3]
    C = P + Rsag(theta) @ (C0 - sole0)
    # keep the hoof out of the ground in swing
    toe = C + Rsag(theta) @ (T0 - C0)
    heel = C + Rsag(theta) @ (sole0 + Vector((-.07, 0, 0)) - C0)
    low = min(toe.z, heel.z, (C + Rsag(theta) @ (sole0 - C0)).z)
    if t["swing"] and low < .004:
        C.z += .004 - low
    F = C + Rsag(t["pastern"]) @ (F0 - C0)
    if front:
        top = rig.chain(names[0], M["Chest"])
        U = top.translation
        scap = (top.to_3x3() @ Vector((0, 1, 0))) * L[0]
        lam0 = math.atan2(sole0.x - J[0].x, J[0].z - sole0.z)
        lam = math.atan2(P.x - U.x, U.z - P.z) - lam0
        S = U + scap * SCAP_PIVOT + Rsag(-SCAP_K * lam) @ (scap * (1 - SCAP_PIVOT))
        a, b, c = L[1], L[2], L[3]
        phi = t["flex"]
        d = math.sqrt(b * b + c * c + 2 * b * c * math.cos(phi))
        reach = (F - S).length
        if reach > a + d - 1e-4:
            # a planted hoof keeps its place: the pastern and fetlock give first
            base = t["pastern"]
            for step in range(1, 26):
                for sign in (1, -1):
                    trial = C + Rsag(base + sign * .02 * step) @ (F0 - C0)
                    if (trial - S).length <= a + d - 1e-4:
                        F = trial
                        break
                else:
                    continue
                break
            if (F - S).length > a + d - 1e-4:
                shift = (F - S).normalized() * (a + d - 1e-4) + S - F
                F, C = F + shift, C + shift
        E = joint(S, F, Vector((-1, 0, 0)), a, d)
        K = joint(E, F, Vector((1, 0, 0)), b, c)
        pts = [U, S, E, K, F, C]
    else:
        top = rig.chain(names[0], M["Croup"])
        H = top.translation
        lam0 = math.atan2(sole0.x - J[0].x, J[0].z - sole0.z)
        lam = math.atan2(P.x - H.x, H.z - P.z) - lam0
        beta = -.80 * lam - t["flex"]
        f_, ti, c = L[0], L[1], L[2]
        T = F + Vector((math.sin(beta) * c, J[2].y - F0.y, math.cos(beta) * c))
        if (T - H).length > f_ + ti - 1e-4:
            shift = (T - H).normalized() * (f_ + ti - 1e-4) + H - T
            T, F, C = T + shift, F + shift, C + shift
        K = joint(H, T, Vector((1, 0, 0)), f_, ti)
        pts = [H, K, T, F, C]
    parent = M["Chest" if front else "Croup"]
    for i, n in enumerate(names[:-1]):
        M[n] = rig.aim(rig.rest[n], pts[i], pts[i + 1])
    hoof = names[-1]
    rest_rot = rig.rest[hoof].to_3x3()
    M[hoof] = Matrix.Translation(C) @ (Rsag(theta) @ rest_rot).to_4x4()
    return C


def idle_pose(rig, time, M):
    """12 s standing loop: breathing, weight shift onto a resting hind leg, ears, tail."""
    g = dict(GAITS["walk"])
    g.update(bob=0, pitch=0, roll=0, yaw=0, nod=0, tail=0)
    body_pose(rig, g, 0, M)
    rest_w = smooth01(3.0, 4.2, time) * smooth01(10.2, 9.0, time)
    breath = .5 - .5 * math.cos(2 * math.pi * time / 4.0)
    torso_head = Vector(rig.rest["Torso"].translation)
    roll = .028 * rest_w + .004 * math.sin(2 * math.pi * time / 12)
    shift = Vector((.0, .012 * rest_w, .002 * breath - .010 * rest_w))
    R = Matrix.Rotation(roll, 3, "X") @ Matrix.Rotation(.01 * rest_w, 3, "Y")
    M["Torso"] = (Matrix.Translation(torso_head + shift) @ R.to_4x4()
                  @ Matrix.Translation(-torso_head) @ rig.rest["Torso"])
    sc = 1 + .022 * breath
    M["Ribs"] = rig.chain("Ribs", M["Torso"]) @ Matrix.Diagonal((sc, 1, sc, 1))
    M["Back"] = rig.chain("Back", M["Torso"])
    M["Chest"] = rig.chain("Chest", M["Back"])
    M["Loin"] = rig.chain("Loin", M["Torso"])
    M["Croup"] = rig.chain("Croup", M["Loin"], Matrix.Rotation(.03 * rest_w, 3, "X"))
    look = .10 * math.sin(2 * math.pi * time / 12 + .5) + .16 * rest_w
    turn = .10 * math.sin(2 * math.pi * time / 6) * smooth01(5, 6, time) * smooth01(8.5, 7.5, time)
    M["Neck1"] = rig.chain("Neck1", M["Chest"], Matrix.Rotation(look * .5, 3, "Y") @ Matrix.Rotation(turn * .4, 3, "Z"))
    M["Neck2"] = rig.chain("Neck2", M["Neck1"], Matrix.Rotation(look * .3, 3, "Y") @ Matrix.Rotation(turn * .3, 3, "Z"))
    M["Neck3"] = rig.chain("Neck3", M["Neck2"], Matrix.Rotation(look * .2, 3, "Y") @ Matrix.Rotation(turn * .3, 3, "Z"))
    M["Head"] = rig.chain("Head", M["Neck3"], Matrix.Rotation(-look * .45 + .015 * breath, 3, "Y"))
    swish = math.sin(2 * math.pi * (time - 7.0) / 1.1) * smooth01(6.9, 7.2, time) * smooth01(8.4, 8.0, time)
    parent = M["Croup"]
    for i in range(1, 6):
        r = Matrix.Rotation(.18 * swish * (.4 + .3 * i), 3, "Z")
        parent = M[f"Tail{i}"] = rig.chain(f"Tail{i}", parent, r)
    for s, sign, flick in (("R", 1, 2.0), ("L", -1, 6.4)):
        f = math.exp(-((time - flick) / .25) ** 2) + .8 * math.exp(-((time - 10.6) / .5) ** 2)
        M[f"Ear{s}"] = rig.chain(f"Ear{s}", M["Head"], Matrix.Rotation(sign * .9 * f, 3, "Z")
                                 @ Matrix.Rotation(.35 * f, 3, "Y"))
        M[f"Stirrup{s}"] = rig.chain(f"Stirrup{s}", M["Back"])
    for code in LEGS:
        leg = rig.legs[code]
        P = leg["sole"].copy()
        t = dict(P=P, theta=0.0, pastern=0.0, flex=0.0, swing=False)
        if code == "HR":
            # resting hind: hoof slides forward onto the toe, fetlock and hock flex
            toe_off = Vector((leg["joints"][-1].x - P.x, 0, leg["joints"][-1].z))
            th = .55 * rest_w
            toe = Vector((P.x + toe_off.x + .07 * rest_w, P.y + .02 * rest_w, toe_off.z))
            t = dict(P=toe - Rsag(th) @ toe_off, theta=th, pastern=.30 * th, flex=.18 * rest_w, swing=True)
        leg_pose(rig, code, t, M)


def to_basis(rig, M):
    out = {}
    for n, mat in M.items():
        p = rig.parent[n]
        base = (M[p] @ rig.rel[n]) if p else rig.rel[n]
        out[n] = base.inverted() @ mat
    return out


def bake_action(rig, name, frames, pose_fn, step=1):
    arm = rig.arm
    arm.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    prev = {}
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for k in range(0, frames + 1, step):
        M = {}
        pose_fn(k / frames, M)
        basis = to_basis(rig, M)
        for n, mat in basis.items():
            pb = arm.pose.bones[n]
            loc, q, sc = mat.decompose()
            if n in prev and prev[n].dot(q) < 0:
                q = -q
            prev[n] = q
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=k, group=n)
            if n == "Torso":
                pb.location = loc
                pb.keyframe_insert("location", frame=k, group=n)
            if n == "Ribs":
                pb.scale = sc
                pb.keyframe_insert("scale", frame=k, group=n)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, act)
    strip.frame_end = frames
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)
    return act


def animate(arm):
    rig = Rig(arm)
    fps = 60
    report = {}
    for name, g in GAITS.items():
        frames = round(g["period"] * fps)

        def fn(p, M, g=g):
            body_pose(rig, g, p, M)
            for code in LEGS:
                leg_pose(rig, code, foot_target(rig, g, p, code), M)
        bake_action(rig, name, frames, fn)
        report[name] = frames
    # idle is stored four times faster (3 s of keys at 60 Hz) and played at IDLE_RATE
    bake_action(rig, "idle", 12 * fps // IDLE_SPEEDUP, lambda p, M: idle_pose(rig, p * 12.0, M))
    return rig, report

# ------------------------------------------------------------ assembly
LEG_BONE_PREFIX = ("Scapula", "Humerus", "Forearm", "CannonF", "PasternF", "HoofF",
                   "Femur", "Tibia", "CannonH", "PasternH", "HoofH", "Ear", "Stirrup")


def strip_groups(ob, prefixes, keep_min=None):
    for vg in list(ob.vertex_groups):
        if vg.name.startswith(prefixes):
            ob.vertex_groups.remove(vg)
    clean_weights(ob)


def gradient_weights(ob, arm, lower, upper, y0, y1):
    groups = {lower: [], upper: []}
    for v in ob.data.vertices:
        y = v.co.z
        w = float(np.clip((y0 - y) / (y0 - y1), 0, 1))
        groups[lower].append((v.index, w))
        groups[upper].append((v.index, 1 - w))
    return parent_to(ob, arm, groups)


def falloff(y, y0, y1, floor):
    return floor + (1 - floor) * float(np.clip((y1 - y) / (y1 - y0), 0, 1))


def fix_body_weights(ob):
    """Keep the legs from pulling the barrel, chest wall and neck."""
    P = godot_coords(ob)
    idx = {vg.index: vg.name for vg in ob.vertex_groups}
    groups = {vg.name: vg for vg in ob.vertex_groups}
    for v, (x, y, z) in zip(ob.data.vertices, P):
        ws = {idx[g.group]: g.weight for g in v.groups}
        changed = False
        for name in list(ws):
            leg = name.startswith(("Humerus", "Forearm", "CannonF", "Femur", "Tibia", "CannonH", "Scapula"))
            if not leg:
                continue
            side = 1 if name.endswith("R") else -1
            # wrong side of the midline, or the barrel well inside the leg
            if z * side < .02:
                ws[name] = 0
                changed = True
            elif name.startswith(("Humerus", "Forearm")) and x < .36 and y > .74:
                ws[name] *= .15
                changed = True
            elif name.startswith(("Femur", "Tibia")) and x > -.26 and y > .80:
                ws[name] *= .15
                changed = True
            elif name.startswith("Scapula") and (y > 1.30 or x < .25):
                ws[name] *= .3
                changed = True
            if name.startswith("Femur") and y > 1.0:
                ws[name] *= falloff(y, 1.0, 1.18, .25)
                changed = True
            if name.startswith("Tibia") and y > .86:
                ws[name] *= falloff(y, .86, 1.0, .15)
                changed = True
            if name.startswith("Humerus") and y > .98:
                ws[name] *= falloff(y, .98, 1.12, .3)
                changed = True
        if changed:
            tot = sum(ws.values())
            if tot < 1e-4:
                ws = {"Torso": 1.0}
                if "Torso" not in groups:
                    groups["Torso"] = ob.vertex_groups.new(name="Torso")
                tot = 1.0
            for name, w in ws.items():
                groups[name].add([v.index], w / tot, "REPLACE")
    clean_weights(ob)


def join_named(objs, name):
    objs = [o for o in objs if o]
    ob = join(objs, name)
    return ob


def anchor(arm, name, pos, bone):
    e = bpy.data.objects.new("Anchor_" + name, None)
    bpy.context.scene.collection.objects.link(e)
    e.empty_display_size = .03
    e.parent = arm
    e.parent_type = "BONE"
    e.parent_bone = bone
    bpy.context.view_layer.update()
    e.matrix_world = Matrix.Translation(G2B(pos))
    return e


def seat_height(seat, x):
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(seat, dg)
    hit = bvh.ray_cast(G2B((x, 2.2, 0)), Vector((0, 0, -1)), 3)
    return B2G(hit[0])[1]


def triangles(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def build():
    import time
    t0 = time.time()
    reset()
    high = body_high()
    print("MURG high", len(high.data.polygons), f"{time.time() - t0:.1f}s")
    col, rough = coat_colours(godot_coords(high))
    store_colour(high, "Coat", col)
    store_colour(high, "Rough", rough)
    skin = Skin(high)
    # even intermediate topology before the decimation keeps the LODs free of slivers
    mid = decimated(high, "BodyMid", 10 ** 9)
    rem = mid.modifiers.new("even", "REMESH")
    rem.mode = "VOXEL"
    rem.voxel_size = .011
    apply_all(mid)
    sm = mid.modifiers.new("relax", "SMOOTH")
    sm.factor = .5
    sm.iterations = 2
    apply_all(mid)
    lod0 = decimated(mid, "Body_LOD0", 9000 if FAST else 12500)
    bpy.data.objects.remove(mid)
    smart_uv(lod0)
    coat, coat_n, coat_orm = bake_body(high, lod0)
    print("MURG baked", f"{time.time() - t0:.1f}s")
    coat_mat = pbr("Murg_par", albedo=coat, normal=coat_n, rough_map=coat_orm, normal_strength=1.0)
    lod0.data.materials.clear()
    lod0.data.materials.append(coat_mat)
    lod1 = decimated(lod0, "Body_LOD1", 4200)
    lod2 = decimated(lod0, "Body_LOD2", 1200)
    hair_img, horn_img, leather_img, leather_n, wool_img, ear_img = generated_textures()
    hair_mat = pbr("Murg_coama", albedo=hair_img, rough=.58)
    horn_mat = pbr("Murg_copita", albedo=horn_img, rough=.38)
    ear_mat = pbr("Murg_ureche", albedo=ear_img, rough=.6)
    eye_mat = pbr("Murg_ochi", color=(.012, .007, .005), rough=.04)
    leather_mat = pbr("Murg_piele", albedo=leather_img, normal=leather_n, rough=.48, uv_scale=(1, 1), normal_strength=.6)
    dark_mat = pbr("Murg_chinga", color=(.045, .030, .020), rough=.62)
    wool_mat = pbr("Murg_tol", albedo=wool_img, rough=.92)
    iron_mat = pbr("Murg_fier", color=(.26, .25, .23), rough=.46, metal=.92)
    mats = (leather_mat, wool_mat, iron_mat, dark_mat)

    arm = build_rig()
    set_stirrup_rest(arm, skin)
    no_auto = [b for b in arm.data.bones if b.name.startswith(("Ear", "Stirrup", "Tail4", "Tail5"))]
    for b in no_auto:
        b.use_deform = False
    parent_to(lod0, arm, auto=True)
    for b in no_auto:
        b.use_deform = True
    fix_body_weights(lod0)
    for lod in (lod1, lod2):
        transfer_weights(lod0, lod, arm)
        clean_weights(lod)
    print("MURG skinned", f"{time.time() - t0:.1f}s")

    ears = []
    for side, s in ((1, "R"), (-1, "L")):
        e = ear_mesh(side, ear_mat)
        groups = {f"Ear{s}": [], "Head": []}
        base = Vector(G2B(mirror(EAR[0], side)))
        for v in e.data.vertices:
            w = float(np.clip((v.co - base).length / .03, 0, 1))
            groups[f"Ear{s}"].append((v.index, w))
            groups["Head"].append((v.index, 1 - w))
        ears.append(parent_to(e, arm, groups))
    eyes = [rigid(eye_mesh(side, eye_mat), arm, "Head") for side in (1, -1)]
    hooves = []
    for code in LEGS:
        side = 1 if code[1] == "R" else -1
        hooves.append(rigid(hoof_mesh(code, side, horn_mat), arm, f"Hoof{code}"))
    detail = join_named(ears + eyes + hooves, "Murg_Details")

    hair = []
    for lod in (0, 2):
        m, t = mane_and_tail(skin, hair_mat, lod)
        transfer_weights(lod0, m, arm)
        strip_groups(m, LEG_BONE_PREFIX)
        segment_weights(t, arm, [f"Tail{i}" for i in range(1, 6)])
        hair.append(join_named([m, t], f"Hair_LOD{lod}"))

    tack = []
    seat_y = None
    for lod in (0, 2):
        parts = saddle_set(skin, mats, lod)
        if lod == 0:
            seat = [p for p in parts if p.name.startswith("Seat")][0]
            seat_y = seat_height(seat, -.02)
        for p in parts:
            transfer_weights(lod0, p, arm)
            strip_groups(p, LEG_BONE_PREFIX)
        head_parts = [rigid(p, arm, "Head") for p in bridle_set(skin, mats, lod)] if lod < 2 else []
        stir = []
        for side, s in (((1, "R"), (-1, "L")) if lod < 2 else ()):
            leathers, iron, tread = stirrup_set(skin, mats, side, lod)
            stir.append(gradient_weights(leathers, arm, f"Stirrup{s}", "Back", 1.22, .98))
            stir += [rigid(iron, arm, f"Stirrup{s}"), rigid(tread, arm, f"Stirrup{s}")]
        tack.append(join_named(parts + head_parts + stir, f"Tack_LOD{lod}"))
    reins = rest_reins(skin, mats)
    for r in reins:
        transfer_weights(lod0, r, arm)
        strip_groups(r, LEG_BONE_PREFIX)
    reins = join_named(reins, "Reins_Rest")
    print("MURG tack", f"{time.time() - t0:.1f}s", "seat", round(seat_y, 3))

    # anchors (empties become BoneAttachment3D children in Godot)
    hip_y = seat_y + .10
    anchor(arm, "Saddle", (-.02, seat_y, 0), "Back")
    anchor(arm, "RiderHip", (-.04, hip_y, 0), "Back")
    anchor(arm, "Girth", (.225, .745, 0), "Back")
    anchor(arm, "Withers", (.39, 1.392, 0), "Chest")
    anchor(arm, "Croup", (-.53, 1.406, 0), "Croup")
    anchor(arm, "Poll", (.885, 1.655, 0), "Head")
    anchor(arm, "Muzzle", (1.25, 1.27, 0), "Head")
    anchor(arm, "Camera", (-.02, hip_y + .80, 0), "Back")
    for side, s in ((1, "R"), (-1, "L")):
        eye = stirrup_eye(skin, side)
        anchor(arm, f"Stirrup{s}", (eye[0], eye[1] - .112, eye[2]), f"Stirrup{s}")
        bit, _ = head_ring(skin, .76, side * 1.90, .010)
        anchor(arm, f"Bit{s}", B2G(bit), "Head")
        anchor(arm, f"Hand{s}", (.33, hip_y + .26, .13 * side), "Back")
        anchor(arm, f"Mount{s}", (.04, 0, .85 * side), "Root")
    for code in LEGS:
        kind, side = code[0], (1 if code[1] == "R" else -1)
        x, z = SOLE[kind], (.140 if kind == "F" else .160) * side
        half = HOOF[kind][0] / 2
        anchor(arm, f"Sole{code}", (x, 0, z), f"Hoof{code}")
        anchor(arm, f"Toe{code}", (x + half, 0, z), f"Hoof{code}")
        anchor(arm, f"Heel{code}", (x - half * .9, 0, z), f"Hoof{code}")
    # legacy node names read by the prototype horse.gd (kept as inert empties)
    for i in range(4):
        for n in ("Upper", "Middle", "Cannon", "Hoof"):
            e = bpy.data.objects.new(f"{n}{i}", None)
            bpy.context.scene.collection.objects.link(e)
    rig, frames = animate(arm)
    print("MURG animated", frames, f"{time.time() - t0:.1f}s")
    bpy.data.objects.remove(high)
    stats = {o.name: triangles(o) for o in bpy.data.objects if o.type == "MESH"}
    print("MURG triangles", stats)
    return arm, stats, seat_y


def export(arm):
    OUT.mkdir(parents=True, exist_ok=True)
    for img in bpy.data.images:
        if img.name.startswith("bake_"):
            bpy.data.images.remove(img)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / "murg.glb"), export_format="GLB", export_yup=True, export_apply=False,
        export_skins=True, export_animations=True, export_animation_mode="NLA_TRACKS",
        export_force_sampling=True, export_frame_step=1, export_optimize_animation_size=True,
        export_def_bones=False, export_image_format="JPEG", export_jpeg_quality=86,
        export_texcoords=True, export_normals=True, export_tangents=False, export_materials="EXPORT",
        export_cameras=False, export_lights=False, export_extras=False, export_morph=False)


def quantize_glb(path):
    """Core glTF quantisation: normalised UNSIGNED_BYTE skin weights, UNSIGNED_SHORT
    UVs in [0, 1] and SHORT rotation keys. No extension is needed by the importer."""
    import json
    import struct
    raw = Path(path).read_bytes()
    jlen = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + jlen])
    bin_start = 20 + jlen + 8
    blob = raw[bin_start:bin_start + struct.unpack("<I", raw[20 + jlen:24 + jlen])[0]]
    views, accs = doc["bufferViews"], doc["accessors"]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    new_data = {}

    def read(i):
        a = accs[i]
        v = views[a["bufferView"]]
        n = a["count"] * width[a["type"]]
        return np.frombuffer(blob, np.float32, n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], -1)

    def replace(i, data, ctype):
        a = accs[i]
        new_data[i] = data.tobytes()
        a["componentType"] = ctype
        a["normalized"] = True
        a.pop("min", None)
        a.pop("max", None)
        a.pop("byteOffset", None)
    done = set()
    for m in doc["meshes"]:
        for p in m["primitives"]:
            for k, i in p["attributes"].items():
                if i in done or accs[i]["componentType"] != 5126:
                    continue
                if k.startswith("WEIGHTS"):
                    w = read(i)
                    w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
                    q8 = np.floor(w * 255 + .5).astype(np.int32)
                    q8[np.arange(len(q8)), q8.argmax(1)] += 255 - q8.sum(1)
                    replace(i, q8.clip(0, 255).astype(np.uint8), 5121)
                    done.add(i)
                elif k.startswith("TEXCOORD"):
                    uv = read(i)
                    if uv.min() >= 0 and uv.max() <= 1:
                        replace(i, np.floor(uv * 65535 + .5).astype(np.uint16), 5123)
                        done.add(i)
    for anim in doc.get("animations", []):
        for ch in anim["channels"]:
            if ch["target"]["path"] != "rotation":
                continue
            i = anim["samplers"][ch["sampler"]]["output"]
            if i in done:
                continue
            r = read(i)
            replace(i, np.floor(np.clip(r, -1, 1) * 32767 + .5).astype(np.int16), 5122)
            done.add(i)
    # rebuild the binary chunk with one view per accessor or image
    out = bytearray()
    new_views = []

    def put(data, target=None):
        while len(out) % 4:
            out.append(0)
        view = {"buffer": 0, "byteOffset": len(out), "byteLength": len(data)}
        if target:
            view["target"] = target
        out.extend(data)
        new_views.append(view)
        return len(new_views) - 1
    for i, a in enumerate(accs):
        v = views[a["bufferView"]]
        if i in new_data:
            data = new_data[i]
        else:
            size = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]]
            start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
            stride = v.get("byteStride")
            n = a["count"] * width[a["type"]] * size
            if stride:
                raise RuntimeError("interleaved views are not expected")
            data = blob[start:start + n]
            a.pop("byteOffset", None)
        a["bufferView"] = put(data, v.get("target"))
    for img in doc.get("images", []):
        v = views[img["bufferView"]]
        s0 = v.get("byteOffset", 0)
        img["bufferView"] = put(blob[s0:s0 + v["byteLength"]])
    while len(out) % 4:
        out.append(0)
    doc["bufferViews"] = new_views
    doc["buffers"] = [{"byteLength": len(out)}]
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(out)
    Path(path).write_bytes(struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<I", len(js)) + b"JSON" + js
                           + struct.pack("<I", len(out)) + b"BIN\x00" + bytes(out))


def pose_frame(arm, action, frame):
    arm.animation_data.action = bpy.data.actions[action] if action else None
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    bpy.context.scene.frame_set(frame)


def evidence(arm, directory):
    Path(directory).mkdir(parents=True, exist_ok=True)
    views = [("side", (0.0, -4.6, 1.0), (0.05, 0, .92), 50, "idle", 0),
             ("rear", (-4.2, -.55, 1.15), (0, 0, .95), 50, "idle", 0),
             ("front34", (2.9, -2.9, 1.45), (.25, 0, .95), 46, "idle", 0),
             ("head", (1.75, -1.05, 1.62), (1.03, 0, 1.47), 58, "idle", 0),
             ("hooves", (1.0, -1.5, .32), (.25, -.05, .16), 60, "idle", 0),
             ("rider_camera", G2B((-.06, 2.30, 0)), G2B((2.6, 1.30, 0)), 32, "walk", 0),
             ("idle_rest", (0.0, -4.6, 1.0), (0.05, 0, .92), 50, "idle", 380)]
    for g in ("walk", "trot", "canter_left"):
        n = round(GAITS[g]["period"] * 60)
        for k in range(4):
            views.append((f"{g}_{k}", (0.0, -4.6, .95), (0.05, 0, .88), 50, g, round(n * k / 4)))
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 20 if FAST else 48
    s.cycles.use_denoising = True
    s.render.resolution_x, s.render.resolution_y = (640, 400) if FAST else (960, 600)
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 84
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    sky = world.node_tree.nodes.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "NISHITA"

        sky.sun_elevation = math.radians(38)
        sky.sun_rotation = math.radians(210)
    except (AttributeError, TypeError):
        pass
    world.node_tree.links.new(sky.outputs["Color"], world.node_tree.nodes["Background"].inputs["Color"])
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .22
    try:
        sky.sun_disc = False
    except AttributeError:
        pass
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - Medium High Contrast"
    s.view_settings.exposure = -.35
    s.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.6
    sun.data.angle = math.radians(1.5)
    sun.rotation_euler = (math.radians(52), 0, math.radians(-150))
    s.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    s.collection.objects.link(cam)
    s.camera = cam
    bpy.ops.mesh.primitive_plane_add(size=30)
    ground = bpy.context.object
    gm = pbr("ground", color=(.20, .17, .12), rough=.95)
    ground.data.materials.append(gm)
    for name, loc, target, lens, act, frame in views:
        pose_frame(arm, act, frame)
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = lens
        s.render.filepath = str(Path(directory) / f"blender-{name}.jpg")
        bpy.ops.render.render(write_still=True)
    for o in (ground, cam, sun):
        bpy.data.objects.remove(o)
    arm.animation_data.action = None
    for t in arm.animation_data.nla_tracks:
        t.mute = False


def main():
    arm, stats, seat_y = build()
    export(arm)
    quantize_glb(OUT / "murg.glb")
    print("MURG exported", OUT / "murg.glb", (OUT / "murg.glb").stat().st_size)
    if PREVIEW:
        evidence(arm, PREVIEW)


if __name__ == "__main__":
    main()
