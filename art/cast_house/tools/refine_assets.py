#!/usr/bin/env python3
"""
Surgical Cast House asset refinements (Stage 2).
- Reads original GLBs from --before-dir (Stage-1 baseline) (read-only frozen baseline).
- Preserves role owners' original craft/materials/canonical sockets wherever sound.
- Writes refined GLBs with fresh sha256[:20] filenames to target generated/,
  updates target index.gd, removes superseded GLBs, preserves exact 71 keys / 230 GLBs.
"""
import bpy
import bmesh
import hashlib
import json
import math
import os
import pathlib
import re
import shutil
from mathutils import Vector, Matrix, Euler

import argparse as _argparse
import tempfile as _tempfile

WORK = None
BEFORE_GEN = None
BEFORE_INDEX = None
TARGET_GEN = None
TARGET_INDEX = None
MANIFEST_OUT = None

# Coordinate conversion:
# Godot (gx, gy, gz) -> Blender (bx, by, bz) = (gx, -gz, gy)
# Because glTF exporter exports Blender +X->+X, +Z->+Y, -Y->+Z (standard Y-up).
def g2b(x, y, z):
    return Vector((x, -z, y))

def make_mat(name, hex_rgb, roughness=0.86, metallic=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        r = int(hex_rgb[0:2], 16) / 255.0
        g = int(hex_rgb[2:4], 16) / 255.0
        b = int(hex_rgb[4:6], 16) / 255.0
        # sRGB -> linear
        lin = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in (r, g, b)]
        bsdf.inputs["Base Color"].default_value = (lin[0], lin[1], lin[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat

def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def import_original(fn):
    clean_scene()
    bpy.ops.import_scene.gltf(filepath=str(BEFORE_GEN / fn))
    # Apply transforms cleanly so all vertices live in consistent root space
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH":
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
    if bpy.context.selected_objects:
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bpy.ops.object.select_all(action="DESELECT")

def add_mesh_obj(name, bm, mat):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj

def add_box(name, center_g, size_g, mat, rot_g=(0, 0, 0), bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector((size_g[0], size_g[2], size_g[1])), verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES")
    # Rotation in Godot space -> Blender space
    # Godot rx (around X) -> Blender +rx; Godot ry (around Y up) -> Blender +rz; Godot rz (around Z fwd) -> Blender -ry
    rot = Euler((rot_g[0], -rot_g[2], rot_g[1]), "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(g2b(*center_g)) @ rot, verts=bm.verts)
    return add_mesh_obj(name, bm, mat)

def add_cylinder(name, center_g, r_bot, r_top, height, mat, segs=16, rot_g=(0, 0, 0), sx=1.0, sz=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs,
        radius1=r_bot, radius2=r_top, depth=height
    )
    bmesh.ops.scale(bm, vec=Vector((sx, sz, 1.0)), verts=bm.verts)
    rot = Euler((rot_g[0], -rot_g[2], rot_g[1]), "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(g2b(*center_g)) @ rot, verts=bm.verts)
    return add_mesh_obj(name, bm, mat)

def add_sphere(name, center_g, radii_g, mat, segs=14, rings=10, rot_g=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    bmesh.ops.scale(bm, vec=Vector((radii_g[0], radii_g[2], radii_g[1])), verts=bm.verts)
    rot = Euler((rot_g[0], -rot_g[2], rot_g[1]), "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(g2b(*center_g)) @ rot, verts=bm.verts)
    return add_mesh_obj(name, bm, mat)

def add_tube(name, pts_g, radii, mat, segs=10, closed=False):
    """Sweeps a circular cross-section along Godot-space 3D points."""
    pts = [g2b(*p) for p in pts_g]
    if isinstance(radii, (int, float)):
        radii = [radii] * len(pts)
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        if closed:
            t = (pts[(i + 1) % n] - pts[(i - 1) % n]).normalized()
        elif i == 0:
            t = (pts[1] - pts[0]).normalized()
        elif i == n - 1:
            t = (pts[-1] - pts[-2]).normalized()
        else:
            t = (pts[i + 1] - pts[i - 1]).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
        u = t.cross(up).normalized()
        v = t.cross(u).normalized()
        r = radii[i]
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            co = p + (u * math.cos(a) + v * math.sin(a)) * r
            ring.append(bm.verts.new(co))
        rings.append(ring)
    count = n if closed else n - 1
    for i in range(count):
        r0 = rings[i]
        r1 = rings[(i + 1) % n]
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((r0[s], r0[s2], r1[s2], r1[s]))
    if not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return add_mesh_obj(name, bm, mat)

def add_loft(name, rings_spec, mat, segs=24, open_front_deg=0.0, wall_thick=0.014, cap_top=False, cap_bot=False):
    """
    Lofts a garment shell (cape, mantle, vest, cap, apron) from Godot-space elliptical rings:
    rings_spec: list of (gy, rx, rz, cx, cz)
    If open_front_deg > 0, leaves a symmetrical V/vertical opening centered on +Z (Godot front = angle 0).
    In our parametrization: angle a=0 -> +Z (front), +pi/2 -> +X (left), pi -> -Z (back), -pi/2 -> -X (right).
    If wall_thick > 0, creates an inner & outer surface stitched cleanly at edges.
    """
    bm = bmesh.new()
    if open_front_deg > 0:
        a_start = math.radians(open_front_deg * 0.5)
        a_end = 2.0 * math.pi - a_start
        angles = [a_start + (a_end - a_start) * i / segs for i in range(segs + 1)]
        closed = False
    else:
        angles = [2.0 * math.pi * i / segs for i in range(segs)]
        closed = True

    outer_rings = []
    inner_rings = []
    for gy, rx, rz, cx, cz in rings_spec:
        o_ring = []
        i_ring = []
        for a in angles:
            gx = cx + rx * math.sin(a)
            gz = cz + rz * math.cos(a)
            o_ring.append(bm.verts.new(g2b(gx, gy, gz)))
            if wall_thick > 0:
                irx = max(0.01, rx - wall_thick)
                irz = max(0.01, rz - wall_thick)
                igx = cx + irx * math.sin(a)
                igz = cz + irz * math.cos(a)
                i_ring.append(bm.verts.new(g2b(igx, gy, igz)))
        outer_rings.append(o_ring)
        if wall_thick > 0:
            inner_rings.append(i_ring)

    m = len(angles)
    span = m if closed else m - 1
    for r in range(len(rings_spec) - 1):
        for i in range(span):
            i2 = (i + 1) % m
            bm.faces.new((outer_rings[r][i], outer_rings[r][i2], outer_rings[r + 1][i2], outer_rings[r + 1][i]))
            if wall_thick > 0:
                bm.faces.new((inner_rings[r][i2], inner_rings[r][i], inner_rings[r + 1][i], inner_rings[r + 1][i2]))
    if wall_thick > 0:
        # Stitch top & bottom rims
        for i in range(span):
            i2 = (i + 1) % m
            bm.faces.new((outer_rings[-1][i], outer_rings[-1][i2], inner_rings[-1][i2], inner_rings[-1][i]))
            bm.faces.new((inner_rings[0][i], inner_rings[0][i2], outer_rings[0][i2], outer_rings[0][i]))
        if not closed:
            for r in range(len(rings_spec) - 1):
                bm.faces.new((inner_rings[r][0], outer_rings[r][0], outer_rings[r + 1][0], inner_rings[r + 1][0]))
                bm.faces.new((outer_rings[r][-1], inner_rings[r][-1], inner_rings[r + 1][-1], outer_rings[r + 1][-1]))
    else:
        if cap_top and closed:
            bm.faces.new(outer_rings[-1])
        if cap_bot and closed:
            bm.faces.new(list(reversed(outer_rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add_mesh_obj(name, bm, mat)

def add_front_panel(name, y_bot, y_top, w_bot, w_top, z_bot, z_top, mat, curve=0.055, thick=0.014, nx=10, ny=6):
    """Curved front apron/bib panel spanning [-w..+w] curving around +Z front."""
    bm = bmesh.new()
    outer = []
    inner = []
    for iy in range(ny + 1):
        ty = iy / ny
        y = y_bot + (y_top - y_bot) * ty
        w = w_bot + (w_top - w_bot) * ty
        z0 = z_bot + (z_top - z_bot) * ty
        orow = []
        irow = []
        for ix in range(nx + 1):
            tx = -1.0 + 2.0 * ix / nx
            x = tx * w
            z = z0 - curve * (tx * tx)
            orow.append(bm.verts.new(g2b(x, y, z)))
            irow.append(bm.verts.new(g2b(x, y, z - thick)))
        outer.append(orow)
        inner.append(irow)
    for iy in range(ny):
        for ix in range(nx):
            bm.faces.new((outer[iy][ix], outer[iy][ix + 1], outer[iy + 1][ix + 1], outer[iy + 1][ix]))
            bm.faces.new((inner[iy][ix + 1], inner[iy][ix], inner[iy + 1][ix], inner[iy + 1][ix + 1]))
    for ix in range(nx):
        bm.faces.new((outer[-1][ix], outer[-1][ix + 1], inner[-1][ix + 1], inner[-1][ix]))
        bm.faces.new((inner[0][ix], inner[0][ix + 1], outer[0][ix + 1], outer[0][ix]))
    for iy in range(ny):
        bm.faces.new((inner[iy][0], outer[iy][0], outer[iy + 1][0], inner[iy + 1][0]))
        bm.faces.new((outer[iy][-1], inner[iy][-1], inner[iy + 1][-1], outer[iy + 1][-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add_mesh_obj(name, bm, mat)

def scene_stats():
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    tris = 0
    for o in objs:
        tris += sum(max(0, len(p.vertices) - 2) for p in o.data.polygons)
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            mn.x = min(mn.x, w.x); mn.y = min(mn.y, w.y); mn.z = min(mn.z, w.z)
            mx.x = max(mx.x, w.x); mx.y = max(mx.y, w.y); mx.z = max(mx.z, w.z)
    return {
        "tris": tris,
        "objs": len(objs),
        "x": [round(mn.x, 3), round(mx.x, 3)],
        "y": [round(mn.z, 3), round(mx.z, 3)],
        "z": [round(-mx.y, 3), round(-mn.y, 3)],
    }

def export_glb(role):
    tmp = WORK / f"tmp_{role}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(tmp),
        export_format="GLB",
        export_apply=True,
        export_yup=True,
    )
    raw = tmp.read_bytes()
    h = hashlib.sha256(raw).hexdigest()[:20]
    new_fn = f"{role}_{h}.glb"
    (TARGET_GEN / new_fn).write_bytes(raw)
    tmp.unlink()
    return new_fn, len(raw)

def translate_all(dx_g, dy_g, dz_g):
    delta = g2b(dx_g, dy_g, dz_g)
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            for v in o.data.vertices:
                v.co += delta
            o.data.update()

def rotate_all_around(pivot_g, rot_g):
    piv = g2b(*pivot_g)
    rot = Euler((rot_g[0], -rot_g[2], rot_g[1]), "XYZ").to_matrix()
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            for v in o.data.vertices:
                v.co = piv + rot @ (v.co - piv)
            o.data.update()

# =====================================================================
# SURGICAL REFINEMENTS (29 GLBs across 18 roles)
# =====================================================================

def build_costea_court_torso(orig_fn):
    # Sleek, single-piece weathered grey wool market suman coat + collar + torn coin pocket
    # Wraps cleanly 360° outside CosteaTorso (x=±0.211, z=-0.156..+0.163) without puffer-vest bulges!
    clean_scene()
    m_wool = make_mat("SumanDeTarg", "565259", 0.90)
    m_dark = make_mat("TivSuman", "3c3941", 0.91)
    m_lin = make_mat("BuzunarTocat", "7b7269", 0.89)
    m_coin = make_mat("BanTocit", "b89352", 0.36, 0.72)
    m_cord = make_mat("CusaturaBuzunar", "9a8e7c", 0.88)

    # Single smooth continuous market suman coat wrapping torso front, sides, shoulders & back
    add_loft("SumanContinuu", [
        (0.05, 0.224, 0.184, 0.0, 0.004),
        (0.24, 0.228, 0.188, 0.0, 0.004),
        (0.44, 0.236, 0.194, 0.0, 0.004),
        (0.58, 0.226, 0.186, 0.0, 0.004),
        (0.65, 0.158, 0.152, 0.0, 0.002),
    ], m_wool, segs=26, open_front_deg=26.0, wall_thick=0.014)
    # Neat folded wool shawl collar around neck/shoulders
    add_loft("GulerSuman", [
        (0.54, 0.244, 0.200, 0.0, 0.002),
        (0.62, 0.215, 0.184, 0.0, 0.002),
        (0.67, 0.165, 0.158, 0.0, 0.002),
    ], m_dark, segs=24, open_front_deg=44.0, wall_thick=0.014)
    # Overlapping dark front placket with 3 horn toggles
    add_front_panel("ClapaPiept", 0.10, 0.56, 0.075, 0.088, 0.196, 0.200, m_dark, curve=0.025, thick=0.012)
    for i, y in enumerate([0.48, 0.37, 0.26]):
        add_cylinder(f"NastureSuman{i}", (0.024, y, 0.206), 0.008, 0.008, 0.032, m_cord, segs=8, rot_g=(0, 0, math.pi/2))
    # Torn / patched coin pocket on lower right front with worn coin peeking at rim
    add_box("BuzunarBan", (-0.108, 0.21, 0.192), (0.088, 0.108, 0.020), m_lin, rot_g=(0, -0.28, 0.06), bevel=0.004)
    add_box("TivDesprins", (-0.118, 0.150, 0.196), (0.068, 0.026, 0.012), m_cord, rot_g=(0.16, -0.28, -0.14))
    add_cylinder("BanMuchieTocita", (-0.095, 0.266, 0.202), 0.022, 0.022, 0.007, m_coin, segs=14, rot_g=(math.pi/2, -0.25, 0))
def build_costea_court_head(orig_fn):
    # Natural greyed temples + subtle weathered neck-collar cowl rim (no boxy helmet or forehead horns!)
    import_original(orig_fn)
    m_grey = make_mat("TampleCarunte", "8e8a84", 0.89)
    m_scarf = make_mat("FularGulerCostea", "4a4750", 0.91)
    # Sleek natural silver-grey temple streaks tucked snugly along cheekbones/ears
    for side in (-1, 1):
        add_box(f"SuvitaTampla{side}", (side * 0.132, 0.145, 0.055), (0.024, 0.095, 0.044), m_grey, rot_g=(0, side * 0.25, side * -0.05), bevel=0.006)
    # Subtle weathered wool neck-wrap framing lower back of head & hood base cleanly
    add_loft("GulerCeafaCostea", [
        (-0.04, 0.158, 0.162, 0.0, -0.008),
        (0.03, 0.164, 0.168, 0.0, -0.010),
    ], m_scarf, segs=22, open_front_deg=95.0, wall_thick=0.014)
def build_radu_head(orig_fn):
    # Aristocratic flared boyar fur cap (işlic lat boieresc) — sleeker proportions, unmistakable tall crown!
    import_original(orig_fn)
    m_fur = make_mat("BlanaIslicRadu", "533429", 0.92)
    m_vel = make_mat("CatifeaRadu", "6c2033", 0.85)
    m_gold = make_mat("FirAurRadu", "c9a14c", 0.34, 0.65)
    add_loft("IslicLatBlana", [
        (0.215, 0.172, 0.168, 0.0, -0.005),
        (0.285, 0.194, 0.188, 0.0, -0.005),
        (0.355, 0.202, 0.194, 0.0, -0.005),
        (0.395, 0.186, 0.180, 0.0, -0.005),
    ], m_fur, segs=24, wall_thick=0.016)
    add_loft("CalotaBoier", [
        (0.382, 0.176, 0.170, 0.0, -0.005),
        (0.455, 0.158, 0.152, 0.0, -0.005),
        (0.492, 0.068, 0.066, 0.0, -0.005),
    ], m_vel, segs=22, wall_thick=0.0, cap_top=True)
    add_tube("CordonIslic", [
        (0.196 * math.sin(a), 0.376, -0.005 + 0.188 * math.cos(a))
        for a in [2 * math.pi * i / 22 for i in range(22)]
    ], 0.008, m_gold, segs=8, closed=True)
def build_radu_torso(orig_fn):
    # Draped boyar fur-trimmed shoulder mantle (contăș) — natural sloped shoulders + raised gold manor seal!
    import_original(orig_fn)
    m_fur = make_mat("GulerBlanaRadu", "4d2f24", 0.92)
    m_burg = make_mat("MantieRadu", "6f1f34", 0.86)
    m_gold = make_mat("PeceteAurRadu", "d4ab50", 0.32, 0.72)
    # Smoothly sloped boyar shoulder cape (natural drape instead of stiff horizontal pads!)
    add_loft("GulerLatBoier", [
        (0.32, 0.278, 0.232, 0.0, -0.010),
        (0.46, 0.292, 0.238, 0.0, -0.008),
        (0.57, 0.258, 0.214, 0.0, -0.005),
        (0.65, 0.168, 0.162, 0.0, 0.0),
    ], m_burg, segs=26, open_front_deg=56.0, wall_thick=0.016)
    add_loft("BorduraBlanaBoier", [
        (0.46, 0.298, 0.242, 0.0, -0.008),
        (0.56, 0.278, 0.226, 0.0, -0.006),
        (0.63, 0.210, 0.188, 0.0, -0.004),
    ], m_fur, segs=24, open_front_deg=60.0, wall_thick=0.018)
    add_tube("SnurPeceteRadu", [
        (-0.075, 0.59, 0.195), (-0.095, 0.49, 0.224), (-0.088, 0.39, 0.228),
        (-0.045, 0.46, 0.224), (-0.015, 0.58, 0.198)
    ], 0.007, m_gold, segs=8)
    add_cylinder("PeceteConac", (-0.088, 0.375, 0.234), 0.036, 0.032, 0.014, m_gold, segs=16, rot_g=(math.pi/2, 0, 0))
def build_logofat_head(orig_fn):
    # Sleek tapered chancellor's cap cleanly enclosing base boyar hat (y up to 0.435)
    # with distinct pinched conical crown & draped back cloth flap (lappet) + smooth grey hair!
    clean_scene()
    m_cap = make_mat("BonetaLogofat", "48475a", 0.88)
    m_rim = make_mat("TivBoneta", "343345", 0.90)
    m_hair = make_mat("ParCaruntLogofat", "b9b3a8", 0.89)
    # Smooth curved grey clerk hair hugging sides & nape (no boxy ear-muffs!)
    add_loft("ParLogofatCurb", [
        (0.05, 0.144, 0.150, 0.0, -0.014),
        (0.14, 0.150, 0.156, 0.0, -0.012),
        (0.21, 0.148, 0.152, 0.0, -0.010),
    ], m_hair, segs=22, open_front_deg=115.0, wall_thick=0.014)
    # Slender tapered clerk cap cleanly covering base boyar hat (narrow crown vs Radu's wide flared islic!)
    add_loft("BonetaLogofatCorp", [
        (0.205, 0.160, 0.164, 0.0, -0.005),
        (0.280, 0.154, 0.158, 0.0, -0.008),
        (0.365, 0.136, 0.140, 0.0, -0.015),
        (0.438, 0.104, 0.108, 0.0, -0.025),
    ], m_cap, segs=22, wall_thick=0.0, cap_top=True)
    # Soft draped cloth tail/flap folding down the back of the clerk cap (unique profile silhouette!)
    add_box("FaldBonetaSpate", (0.0, 0.25, -0.172), (0.145, 0.24, 0.032), m_rim, rot_g=(0.16, 0, 0), bevel=0.010)
    add_loft("BandaBoneta", [
        (0.202, 0.166, 0.170, 0.0, -0.005),
        (0.242, 0.165, 0.169, 0.0, -0.005),
    ], m_rim, segs=22, wall_thick=0.012)
def build_logofat_torso(orig_fn):
    # Keep slate-violet clerk coat & add tucked wooden-bound register (condica), inkhorn & bold dish-button!
    import_original(orig_fn)
    m_wood = make_mat("CopertaCondica", "5c3c26", 0.85)
    m_page = make_mat("FileCondica", "e2d5b8", 0.88)
    m_strap = make_mat("CureaCondica", "3d2a1f", 0.88)
    m_brass = make_mat("NastureTalger", "c89c46", 0.34, 0.72)
    m_ink = make_mat("Calimara", "2d2b30", 0.45, 0.35)
    m_col = make_mat("GulerLogofat", "48465b", 0.89)

    add_loft("GulerIngust", [
        (0.55, 0.175, 0.165, 0.0, 0.0),
        (0.64, 0.145, 0.145, 0.0, 0.0),
    ], m_col, segs=20, open_front_deg=48.0, wall_thick=0.014)
    add_cylinder("NastureTalgerMare", (-0.075, 0.465, 0.232), 0.042, 0.038, 0.014, m_brass, segs=18, rot_g=(math.pi/2, -0.15, 0))
    # Snug wooden-bound account register ("condică") strapped cleanly at left side/hip
    add_box("CondicaCoperta", (0.252, 0.12, 0.042), (0.068, 0.275, 0.205), m_wood, rot_g=(0.12, 0.18, -0.12), bevel=0.006)
    add_box("CondicaFile", (0.256, 0.12, 0.052), (0.052, 0.255, 0.188), m_page, rot_g=(0.12, 0.18, -0.12))
    add_tube("CureaLogofat", [
        (-0.14, 0.61, 0.15), (0.02, 0.44, 0.222), (0.17, 0.28, 0.185),
        (0.24, 0.16, 0.08), (0.22, 0.24, -0.11), (0.05, 0.45, -0.185), (-0.14, 0.61, -0.12)
    ], 0.013, m_strap, segs=8)
    add_cylinder("CalimaraCorp", (-0.246, 0.105, 0.062), 0.024, 0.032, 0.112, m_ink, segs=12, rot_g=(0.1, 0, 0.20))
    add_cylinder("CalimaraCapac", (-0.236, 0.162, 0.065), 0.034, 0.030, 0.022, m_brass, segs=12, rot_g=(0.1, 0, 0.20))
    add_cylinder("TocPana", (-0.260, 0.135, 0.010), 0.012, 0.014, 0.170, m_wood, segs=10, rot_g=(0.25, 0, 0.24))
def build_mircea_court_head(orig_fn):
    # Crisp voivodal cap (~1.2k tris vs 32.5k) with bold curved plume & jeweled gold surguci
    # Plume curves proudly within y=0.30..0.52 so it stays 100% inside studio & portrait frames!
    clean_scene()
    m_fur = make_mat("BlanaVoievod", "3f2b2d", 0.91)
    m_vel = make_mat("CatifeaVoievod", "5c2330", 0.84)
    m_gold = make_mat("SurguciAur", "dfb458", 0.28, 0.78)
    m_gem = make_mat("PiatraSurguci", "8e1d2c", 0.25, 0.10)
    m_plume = make_mat("PanaVoievod", "ede6d6", 0.82)
    m_plume2 = make_mat("VarfPana", "cfc4ae", 0.85)
    m_hair = make_mat("ParMircea", "3a2d28", 0.90)

    for side in (-1, 1):
        add_box(f"TampleMircea{side}", (side * 0.130, 0.155, 0.02), (0.028, 0.130, 0.090), m_hair, bevel=0.006)
    add_loft("BandaBlanaVoievod", [
        (0.198, 0.162, 0.160, 0.0, -0.004),
        (0.245, 0.175, 0.172, 0.0, -0.004),
        (0.300, 0.176, 0.173, 0.0, -0.004),
        (0.340, 0.162, 0.160, 0.0, -0.004),
    ], m_fur, segs=24, wall_thick=0.015)
    add_loft("CalotaVoievod", [
        (0.330, 0.156, 0.154, 0.0, -0.004),
        (0.400, 0.142, 0.140, 0.0, -0.006),
        (0.438, 0.064, 0.064, 0.0, -0.008),
    ], m_vel, segs=22, wall_thick=0.0, cap_top=True)
    # Jeweled gold clasp (surguci) at left-front of fur band
    add_sphere("SurguciBaza", (0.090, 0.292, 0.165), (0.030, 0.040, 0.020), m_gold, segs=14, rings=10, rot_g=(0, 0.45, 0))
    add_sphere("SurguciRubin", (0.096, 0.292, 0.178), (0.015, 0.020, 0.012), m_gem, segs=10, rings=8, rot_g=(0, 0.45, 0))
    # Graceful sweeping voivodal plume arching cleanly to y=0.515, x=+0.22 (100% visible in silhouette & front!)
    plume_pts = [
        (0.094, 0.312, 0.158),
        (0.132, 0.395, 0.142),
        (0.178, 0.465, 0.105),
        (0.225, 0.505, 0.045),
        (0.258, 0.492, -0.025),
    ]
    add_tube("TijaPana", plume_pts, [0.012, 0.022, 0.028, 0.022, 0.009], m_plume, segs=10)
    plume2_pts = [
        (0.092, 0.315, 0.152),
        (0.148, 0.382, 0.125),
        (0.205, 0.435, 0.070),
        (0.242, 0.432, 0.010),
    ]
    add_tube("PanaSecundara", plume2_pts, [0.010, 0.018, 0.020, 0.008], m_plume2, segs=8)
def build_mircea_court_torso(orig_fn):
    # Regal draped voivodal shoulder mantle (sloped smoothly over shoulders & upper back) + gold chest chain!
    import_original(orig_fn)
    m_vel = make_mat("MantieVoievod", "652130", 0.85)
    m_fur = make_mat("GulerBlanaMircea", "3d2829", 0.92)
    m_gold = make_mat("FireturiMircea", "d9ae54", 0.32, 0.72)

    add_loft("MantieUmeriMircea", [
        (0.26, 0.285, 0.242, 0.0, -0.022),
        (0.44, 0.296, 0.246, 0.0, -0.018),
        (0.57, 0.262, 0.222, 0.0, -0.010),
        (0.65, 0.172, 0.168, 0.0, 0.0),
    ], m_vel, segs=26, open_front_deg=72.0, wall_thick=0.016)
    add_loft("GulerSamurMircea", [
        (0.48, 0.302, 0.250, 0.0, -0.015),
        (0.58, 0.278, 0.232, 0.0, -0.010),
        (0.64, 0.212, 0.192, 0.0, -0.005),
    ], m_fur, segs=24, open_front_deg=76.0, wall_thick=0.018)
    add_tube("LantMantieMircea", [
        (-0.150, 0.56, 0.212), (-0.072, 0.515, 0.248), (0.0, 0.50, 0.254),
        (0.072, 0.515, 0.248), (0.150, 0.56, 0.212)
    ], 0.010, m_gold, segs=8)
    for sx in (-0.150, 0.150):
        add_cylinder(f"AgrafaMircea{sx:.2f}", (sx, 0.56, 0.218), 0.026, 0.024, 0.013, m_gold, segs=12, rot_g=(math.pi/2, 0, 0))
def build_stroe_court_head(orig_fn):
    # Replace bulky tall fur cap (which echoed Mircea!) with a LOW, WIDE-BRIMMED military commander's hat/cap!
    # Wide horizontal silhouette (x=±0.275) vs Mircea's tall plumed silhouette (y up to 0.62)!
    clean_scene()
    m_felt = make_mat("PalariaBanului", "453632", 0.89)
    m_band = make_mat("BandaBanului", "6e2d2d", 0.87)
    m_brass = make_mat("CataramaBan", "cfa354", 0.34, 0.72)
    m_hair = make_mat("ParStroe", "4a3830", 0.90)

    for side in (-1, 1):
        add_box(f"ParStroe{side}", (side * 0.138, 0.15, 0.01), (0.036, 0.125, 0.10), m_hair, bevel=0.006)
    # Broad horizontal stiff military brim (wide silhouette before color!)
    add_loft("BorLatBan", [
        (0.212, 0.285, 0.255, 0.0, -0.005),
        (0.228, 0.280, 0.250, 0.0, -0.005),
        (0.242, 0.175, 0.170, 0.0, -0.005),
    ], m_felt, segs=26, wall_thick=0.015)
    # Low flat-topped commander crown (stops at y=0.335 — much lower than Mircea!)
    add_loft("CalotaBan", [
        (0.235, 0.178, 0.174, 0.0, -0.005),
        (0.310, 0.168, 0.164, 0.0, -0.005),
        (0.335, 0.138, 0.135, 0.0, -0.005),
    ], m_felt, segs=24, wall_thick=0.0, cap_top=True)
    # Deep crimson military band + square brass buckle at right front
    add_loft("PanglicaBan", [
        (0.238, 0.183, 0.179, 0.0, -0.005),
        (0.275, 0.180, 0.176, 0.0, -0.005),
    ], m_band, segs=24, wall_thick=0.010)
    add_box("CataramaPalariaBan", (-0.11, 0.256, 0.145), (0.042, 0.038, 0.018), m_brass, rot_g=(0, -0.55, 0), bevel=0.003)

def build_stroe_court_torso(orig_fn):
    # Keep Stroe's slate-teal military tunic & add squared riveted military shoulder epaulets,
    # heavy diagonal leather command baldric + wide belt + projecting dispatch tube with cracked red wax seal!
    import_original(orig_fn)
    m_leath = make_mat("CureaComandaStroe", "3d281f", 0.85)
    m_plate = make_mat("EpoletStroe", "4d4f54", 0.48, 0.55)
    m_brass = make_mat("AlamaStroe", "cfa354", 0.34, 0.72)
    m_wax = make_mat("CearaCrapata", "9b2727", 0.62)
    m_parch = make_mat("PoruncaStroe", "dfd3b4", 0.87)

    # Squared rigid military shoulder tabs/epaulets (boxy angular silhouette vs Mircea's curved fur mantle!)
    for side in (-1, 1):
        add_box(f"EpoletPlaca{side}", (side * 0.255, 0.595, 0.005), (0.145, 0.042, 0.215), m_plate, rot_g=(0, 0, side * -0.14), bevel=0.006)
        add_box(f"EpoletBord{side}", (side * 0.312, 0.578, 0.005), (0.036, 0.052, 0.225), m_brass, rot_g=(0, 0, side * -0.18), bevel=0.004)
    # Heavy diagonal command baldric across chest & back
    add_tube("BandulieraStroe", [
        (-0.21, 0.61, 0.13), (-0.10, 0.45, 0.245), (0.06, 0.28, 0.245),
        (0.22, 0.11, 0.165), (0.24, 0.12, -0.05), (0.08, 0.34, -0.215),
        (-0.14, 0.56, -0.16), (-0.21, 0.61, 0.13)
    ], 0.022, m_leath, segs=10, closed=True)
    # Wide military belt + large square brass buckle
    add_loft("CingatoareBan", [
        (0.06, 0.264, 0.228, 0.0, 0.005),
        (0.15, 0.264, 0.228, 0.0, 0.005),
    ], m_leath, segs=24, wall_thick=0.016)
    add_box("CataramaBan", (0.0, 0.105, 0.244), (0.088, 0.095, 0.024), m_brass, bevel=0.004)
    # Projecting leather dispatch cylinder (gate order) + hanging cracked red wax seal at left-front hip!
    add_cylinder("TubPorunca", (0.285, 0.04, 0.095), 0.036, 0.038, 0.245, m_leath, segs=14, rot_g=(0.45, 0.25, -0.35))
    add_cylinder("RulouPorunca", (0.310, 0.135, 0.155), 0.028, 0.028, 0.070, m_parch, segs=12, rot_g=(0.45, 0.25, -0.35))
    # Hanging cracked red wax seal ("Ceara crăpată de la zăvor") clearly visible on side!
    add_cylinder("CearaStroe", (0.305, 0.02, 0.185), 0.034, 0.032, 0.016, m_wax, segs=14, rot_g=(math.pi/2, 0.35, 0))

def build_serban_head(orig_fn):
    # Keep Serban's low cap & add wide down-sloped heat-shield foundry brim (distinct silhouette vs Toma & Nistor!)
    import_original(orig_fn)
    m_felt = make_mat("BorTurnator", "4b3d35", 0.90)
    m_band = make_mat("CureaPalariaSerban", "7a482c", 0.87)
    # Wide heat-shield brim sloping slightly down at front & sides (clears eyes cleanly above y=0.22)
    add_loft("BorSerban", [
        (0.215, 0.258, 0.248, 0.0, 0.008),
        (0.232, 0.255, 0.245, 0.0, 0.008),
        (0.250, 0.172, 0.168, 0.0, -0.005),
    ], m_felt, segs=24, wall_thick=0.014)
    add_loft("CureaCapSerban", [
        (0.245, 0.178, 0.175, 0.0, -0.005),
        (0.278, 0.175, 0.172, 0.0, -0.005),
    ], m_band, segs=22, wall_thick=0.010)

def build_serban_torso(orig_fn):
    # Keep Serban's hip tongs & add heavy flared dark-leather foundry apron skirt + thick chest bib
    # + wide shoulder straps + longer projecting crucible tongs!
    import_original(orig_fn)
    m_apron = make_mat("SortTurnator", "432b22", 0.87)
    m_trim = make_mat("MargineSortSerban", "684433", 0.88)
    m_iron = make_mat("ClesteFier", "3b3d40", 0.45, 0.72)
    # Wide flared foundry leather apron (flares outward at knees/thighs! Breaks silhouette cleanly vs Toma/Nistor!)
    add_front_panel("SortTurnatorFata", -0.34, 0.50, 0.255, 0.185, 0.222, 0.210, m_apron, curve=0.075, thick=0.018, nx=12, ny=8)
    # Thick protective riveted leather chest bib patch
    add_front_panel("PieptarTurnator", 0.26, 0.52, 0.170, 0.155, 0.236, 0.226, m_trim, curve=0.045, thick=0.014)
    # Heavy cross-over foundry leather shoulder straps wrapping over shoulders & back!
    for side in (-1, 1):
        add_tube(f"BreteaSerban{side}", [
            (side * 0.13, 0.50, 0.215), (side * 0.16, 0.62, 0.09),
            (side * 0.16, 0.61, -0.10), (-side * 0.06, 0.35, -0.205), (-side * 0.18, 0.12, -0.18)
        ], 0.022, m_trim, segs=8)
    # Thick waist strap wrapping back
    add_loft("CureaSpateSerban", [
        (0.08, 0.228, 0.205, 0.0, 0.0),
        (0.15, 0.228, 0.205, 0.0, 0.0),
    ], m_trim, segs=22, wall_thick=0.014)
    # Longer clearly-projecting iron crucible tongs hanging at right hip (breaks silhouette!)
    add_cylinder("ClesteBr1", (-0.255, -0.06, 0.095), 0.012, 0.012, 0.44, m_iron, segs=8, rot_g=(0.15, 0, -0.12))
    add_cylinder("ClesteBr2", (-0.275, -0.06, 0.085), 0.012, 0.012, 0.44, m_iron, segs=8, rot_g=(0.15, 0, -0.04))
    add_sphere("ClesteNit", (-0.262, 0.06, 0.092), (0.020, 0.020, 0.016), m_iron)

def build_serban_elbow_r(orig_fn):
    # Keep original cuff & bolden into unmistakable flared foundry heat-guard gauntlet (manecar)!
    import_original(orig_fn)
    m_cuff = make_mat("ManecarSerban", "5e3a28", 0.86)
    m_strap = make_mat("CureaManecar", "3c2419", 0.88)
    add_loft("ManecarEvazat", [
        (-0.275, 0.092, 0.095, 0.0, 0.005),
        (-0.185, 0.118, 0.118, 0.0, 0.005),
        (-0.080, 0.132, 0.130, 0.0, 0.005),
    ], m_cuff, segs=18, wall_thick=0.014)
    add_loft("CureaManecar1", [
        (-0.235, 0.106, 0.108, 0.0, 0.005),
        (-0.205, 0.114, 0.115, 0.0, 0.005),
    ], m_strap, segs=16, wall_thick=0.010)

def build_toma_torso(orig_fn):
    # Sleek folded-over apron flap at waist + draped cream hemp wiping-cloth at left hip (no lifebuoy ring!)
    import_original(orig_fn)
    m_fold = make_mat("SortIndoitToma", "7b5233", 0.88)
    m_cloth = make_mat("CarpaToma", "ded5c2", 0.90)
    m_belt = make_mat("BrauToma", "463326", 0.88)
    # Tapered front-only folded apron flap hanging cleanly over his belt
    add_front_panel("SortIndoitFata", -0.04, 0.19, 0.195, 0.178, 0.218, 0.205, m_fold, curve=0.065, thick=0.016)
    add_loft("CureaToma", [
        (0.14, 0.222, 0.202, 0.0, 0.004),
        (0.195, 0.218, 0.198, 0.0, 0.004),
    ], m_belt, segs=22, wall_thick=0.014)
    # Draped light hemp wiping-cloth tucked cleanly under left hip belt
    add_box("CarpaAtarnata1", (0.228, -0.01, 0.105), (0.075, 0.255, 0.056), m_cloth, rot_g=(0.14, 0.25, -0.15), bevel=0.012)
    add_box("CarpaAtarnata2", (0.244, -0.06, 0.068), (0.058, 0.185, 0.046), m_cloth, rot_g=(0.08, 0.35, -0.22), bevel=0.010)
def build_toma_elbow_r(orig_fn):
    # Crisp knotted white wrist-band (fasie alba) with tails + forged iron anvil-tapping hammer held cleanly in hand!
    import_original(orig_fn)
    m_white = make_mat("FasieAlbaToma", "efe9dc", 0.89)
    m_wood = make_mat("CoadaCiocanelToma", "6d4a30", 0.86)
    m_iron = make_mat("CapCiocanelToma", "46494f", 0.42, 0.72)
    add_loft("FasieGroasaToma", [
        (-0.275, 0.090, 0.090, 0.0, 0.005),
        (-0.225, 0.096, 0.096, 0.0, 0.005),
        (-0.185, 0.090, 0.090, 0.0, 0.005),
    ], m_white, segs=18, wall_thick=0.012)
    add_sphere("NodFasieToma", (0.088, -0.230, 0.040), (0.028, 0.026, 0.024), m_white)
    add_box("CapFasie1", (0.112, -0.300, 0.048), (0.028, 0.125, 0.012), m_white, rot_g=(0.1, 0.2, 0.25), bevel=0.003)
    add_box("CapFasie2", (0.086, -0.312, 0.072), (0.024, 0.105, 0.012), m_white, rot_g=(-0.15, 0.1, 0.08), bevel=0.003)
    # Anvil-rhythm tapping hammer gripped directly through palm (y=-0.305, protruding cleanly forward/up)
    add_cylinder("CoadaToma", (0.0, -0.305, 0.085), 0.012, 0.014, 0.24, m_wood, segs=10, rot_g=(math.pi/2, 0.12, 0))
    add_box("CapCiocanToma", (0.014, -0.305, 0.195), (0.036, 0.088, 0.040), m_iron, rot_g=(0.0, 0.12, 0), bevel=0.005)
def build_nistor_head(orig_fn):
    # Keep tall cap & add thick rolled heavy felt cuff + projecting iron mine-lamp hook tab
    import_original(orig_fn)
    m_cuff = make_mat("RamaCaciulaNistor", "574b42", 0.91)
    m_iron = make_mat("CarligNistor", "44474d", 0.45, 0.70)
    add_loft("MansetaCaciulaNistor", [
        (0.205, 0.188, 0.185, 0.0, -0.004),
        (0.265, 0.198, 0.194, 0.0, -0.004),
        (0.305, 0.185, 0.182, 0.0, -0.004),
    ], m_cuff, segs=22, wall_thick=0.018)
    add_box("PlacaCarligNistor", (0.0, 0.285, 0.196), (0.056, 0.068, 0.020), m_iron, bevel=0.003)
    add_tube("CarligOcnas", [(0.0, 0.29, 0.205), (0.0, 0.28, 0.242), (0.0, 0.315, 0.242)], 0.009, m_iron, segs=8)

def build_nistor_torso(orig_fn):
    # Keep Nistor's front details & add asymmetrical heavy padded miner's hauling-yoke (umar de povara)
    # wrapping over left shoulder, chest, AND upper back + short belted leather miner's vest
    # + large projecting flat-headed iron mine wedge ("pana cu buza batuta") at right hip!
    # Fixes BOTH silhouette distinction among the 3 smiths AND walk 0 px!
    import_original(orig_fn)
    m_yoke = make_mat("UmarPovaraNistor", "5c4637", 0.89)
    m_pad = make_mat("CaptusealaUmar", "7d6854", 0.91)
    m_belt = make_mat("CureaOcnaNistor", "3f2f25", 0.88)
    m_iron = make_mat("PanaOcna", "585c63", 0.38, 0.78)
    m_edge = make_mat("BuzaBatutaPana", "8a8e94", 0.30, 0.85)

    # Heavy asymmetrical padded hauling-yoke over left shoulder (distinct asymmetrical silhouette!)
    add_box("PernaUmarStang", (0.175, 0.590, 0.005), (0.185, 0.088, 0.285), m_yoke, rot_g=(0, 0, -0.22), bevel=0.022)
    add_box("CaptusealaStang", (0.215, 0.575, 0.005), (0.145, 0.052, 0.295), m_pad, rot_g=(0, 0, -0.24), bevel=0.015)
    # Wraparound back leather miner's vest (ensures strong 360° walk visibility!)
    add_loft("VestOcnasSpate", [
        (0.14, 0.228, 0.202, 0.0, -0.008),
        (0.36, 0.236, 0.208, 0.0, -0.008),
        (0.55, 0.228, 0.198, 0.0, -0.008),
    ], m_yoke, segs=24, open_front_deg=92.0, wall_thick=0.016)
    # Diagonal heavy harness strap from padded shoulder to opposite hip
    add_tube("CureaUmarNistor", [
        (0.18, 0.60, 0.14), (0.06, 0.42, 0.232), (-0.12, 0.24, 0.215),
        (-0.23, 0.12, 0.08), (-0.20, 0.16, -0.14), (0.02, 0.38, -0.220),
        (0.18, 0.58, -0.14), (0.18, 0.60, 0.14)
    ], 0.020, m_belt, segs=8, closed=True)
    # Thick miner's waist belt
    add_loft("CingatoareNistor", [
        (0.08, 0.240, 0.215, 0.0, 0.0),
        (0.16, 0.240, 0.215, 0.0, 0.0),
    ], m_belt, segs=22, wall_thick=0.016)
    # Large projecting flat-headed iron mine wedge ("Pana cu buza batuta") slung clearly at right hip!
    add_cylinder("PanaCorp", (-0.275, 0.02, 0.075), 0.016, 0.042, 0.275, m_iron, segs=6, rot_g=(0.35, 0.15, 0.22), sx=1.4, sz=0.65)
    add_cylinder("PanaBuzaBatuta", (-0.248, 0.150, 0.125), 0.052, 0.046, 0.026, m_edge, segs=12, rot_g=(0.35, 0.15, 0.22), sx=1.25, sz=0.75)

def build_grajdar_head(orig_fn):
    # Forward-peaked stableman's leather-visored cap cleanly enclosing base villager cap (y up to 0.425)
    # Distinct forward visor & rounded dome vs Clopotar's straight vertical cylinder!
    clean_scene()
    m_cap = make_mat("SapcaGrajdar", "4b5142", 0.89)
    m_visor = make_mat("CozorocPiele", "3b281e", 0.82)
    m_hair = make_mat("ParGrajdar", "4d3828", 0.90)
    add_loft("ParGrajdarCurb", [
        (0.08, 0.145, 0.150, 0.0, -0.012),
        (0.19, 0.152, 0.156, 0.0, -0.010),
    ], m_hair, segs=20, open_front_deg=120.0, wall_thick=0.014)
    # Rounded forward-leaning stableman's cap dome enclosing base cap completely (no brown top poking out!)
    add_loft("CalotaSapcaGrajdar", [
        (0.205, 0.174, 0.180, 0.0, -0.004),
        (0.285, 0.186, 0.196, 0.0, 0.006),
        (0.375, 0.168, 0.178, 0.0, 0.004),
        (0.432, 0.125, 0.132, 0.0, -0.004),
    ], m_cap, segs=24, wall_thick=0.0, cap_top=True)
    # Broad curved forward leather visor/peak + leather cap band
    add_box("CozorocGrajdar", (0.0, 0.214, 0.210), (0.235, 0.022, 0.152), m_visor, rot_g=(0.14, 0, 0), bevel=0.007)
    add_loft("BandaSapcaGrajdar", [
        (0.200, 0.178, 0.184, 0.0, -0.002),
        (0.236, 0.180, 0.186, 0.0, -0.002),
    ], m_visor, segs=22, wall_thick=0.010)
def build_grajdar_torso(orig_fn):
    # Keep Grajdar's brown leather apron & add bold cross-shoulder buckled leather bridle harness
    # + brass buckle + coiled leather lead-rein hanging at left hip!
    import_original(orig_fn)
    m_leath = make_mat("HamPieleGrajdar", "593722", 0.84)
    m_dark = make_mat("CureaHamGrajdar", "3d2518", 0.85)
    m_brass = make_mat("CataramaHam", "cfa24e", 0.34, 0.72)
    # Heavy diagonal leather harness strap wrapping 360° around shoulder & back
    add_tube("CureaDiagonalaHam", [
        (-0.17, 0.60, 0.11), (-0.06, 0.44, 0.215), (0.10, 0.26, 0.208),
        (0.22, 0.12, 0.11), (0.20, 0.18, -0.14), (0.02, 0.39, -0.205),
        (-0.16, 0.58, -0.13), (-0.17, 0.60, 0.11)
    ], 0.022, m_dark, segs=8, closed=True)
    add_box("CataramaHamPiept", (-0.06, 0.44, 0.232), (0.064, 0.064, 0.022), m_brass, rot_g=(0, 0, -0.55), bevel=0.004)
    # Coiled leather bridle hanging clearly off left hip (breaks silhouette before color!)
    coil_pts = [
        (0.245 + 0.032 * math.cos(a), 0.04 + 0.115 * math.sin(a), 0.055 + 0.085 * math.cos(a))
        for a in [2 * math.pi * i / 18 for i in range(18)]
    ]
    add_tube("FrauColacSold", coil_pts, 0.018, m_leath, segs=8, closed=True)
    add_tube("FrauColacSold2", [(p[0]+0.02, p[1]-0.01, p[2]+0.01) for p in coil_pts], 0.015, m_dark, segs=8, closed=True)
    # Back leather apron tie strap
    add_loft("CureaSpateGrajdar", [
        (0.08, 0.218, 0.195, 0.0, 0.0),
        (0.14, 0.218, 0.195, 0.0, 0.0),
    ], m_dark, segs=22, wall_thick=0.014)

def build_grigore_head(orig_fn):
    # Keep Grigore's sculpted hair & add a crisp low scholar's/scribe's wool boneta cleanly over crown
    import_original(orig_fn)
    m_cap = make_mat("BonetaGramatic", "3c4257", 0.89)
    m_rim = make_mat("TivBonetaGramatic", "2a2e3f", 0.90)
    add_loft("BonetaGrigore", [
        (0.205, 0.158, 0.165, 0.0, -0.012),
        (0.258, 0.168, 0.174, 0.0, -0.014),
        (0.305, 0.142, 0.148, 0.0, -0.016),
        (0.328, 0.068, 0.072, 0.0, -0.016),
    ], m_cap, segs=20, wall_thick=0.0, cap_top=True)
    add_loft("MargineBonetaGrigore", [
        (0.198, 0.162, 0.168, 0.0, -0.010),
        (0.232, 0.166, 0.172, 0.0, -0.012),
    ], m_rim, segs=20, wall_thick=0.012)

def build_grigore_torso(orig_fn):
    # Keep Grigore's patched chest detail & add tailored dark slate-blue collared scribe's vest/tabard
    # wrapping cleanly around torso front & back + substantial hip document portfolio ("portfila cu snur carpit")!
    import_original(orig_fn)
    m_vest = make_mat("VestaGramatic", "374056", 0.89)
    m_trim = make_mat("TivGramatic", "5b6276", 0.88)
    m_folio = make_mat("PortfilaPiele", "61432d", 0.85)
    m_page = make_mat("FilaPortfila", "eae0c6", 0.88)
    m_cord = make_mat("SnurCarpit", "a65239", 0.89)

    # Full tailored scribe's vest wrapping cleanly outside base scribe torso (front & back!)
    add_loft("VestaGrigore", [
        (0.06, 0.212, 0.184, 0.0, 0.0),
        (0.28, 0.218, 0.190, 0.0, 0.0),
        (0.50, 0.222, 0.192, 0.0, 0.0),
        (0.60, 0.182, 0.168, 0.0, 0.0),
    ], m_vest, segs=24, open_front_deg=42.0, wall_thick=0.014)
    # Standing scribe collar
    add_loft("GulerGrigore", [
        (0.57, 0.175, 0.164, 0.0, 0.0),
        (0.64, 0.148, 0.145, 0.0, 0.0),
    ], m_trim, segs=20, open_front_deg=55.0, wall_thick=0.014)
    # Substantial strapped leather document portfolio ("Portfila cu snur carpit") at left hip!
    add_box("PortfilaCorp", (0.242, 0.09, 0.055), (0.056, 0.235, 0.195), m_folio, rot_g=(0.08, 0.22, -0.14), bevel=0.006)
    add_box("PortfilaFoi", (0.244, 0.105, 0.072), (0.042, 0.215, 0.182), m_page, rot_g=(0.08, 0.22, -0.14))
    # Patched red-brown binding cord + cross-body strap
    add_tube("SnurPortfilaGrigore", [
        (-0.15, 0.60, 0.11), (-0.02, 0.42, 0.206), (0.14, 0.24, 0.185),
        (0.23, 0.13, 0.075), (0.21, 0.22, -0.12), (0.02, 0.44, -0.195),
        (-0.15, 0.60, -0.11), (-0.15, 0.60, 0.11)
    ], 0.013, m_cord, segs=8, closed=True)
    add_tube("SnurLegatPortfila", [
        (0.21, 0.09, 0.155), (0.275, 0.09, 0.145), (0.275, 0.09, -0.045), (0.21, 0.09, -0.035)
    ], 0.008, m_cord, segs=6, closed=True)

def build_sanziana_torso(orig_fn):
    # Symmetrical contoured two-sided child's olive-green wool vest STRICTLY fitted to child torso height (y=0.06..0.38)!
    # Preserves child rig, shoulders, neck, chin & face 100% clear while replacing the lopsided flat half-panel!
    clean_scene()
    m_vest = make_mat("VestaSanziana", "4a6946", 0.89)
    m_trim = make_mat("TivVestaSanziana", "c8b792", 0.88)
    m_patch = make_mat("BuzunarPeticit", "6f7354", 0.90)
    m_stitch = make_mat("ImpunsaturiPetic", "dfd4b6", 0.88)

    # Child torso in Folk('child') / Beyond spans y ~ 0.06..0.38 (NOT adult 0.55!)
    add_loft("VestaSanzianaCorp", [
        (0.065, 0.162, 0.144, 0.0, 0.004),
        (0.165, 0.166, 0.148, 0.0, 0.004),
        (0.275, 0.165, 0.147, 0.0, 0.004),
        (0.355, 0.152, 0.136, 0.0, 0.002),
        (0.385, 0.132, 0.120, 0.0, 0.0),
    ], m_vest, segs=24, open_front_deg=46.0, wall_thick=0.012)
    add_loft("TivJosSanziana", [
        (0.058, 0.167, 0.149, 0.0, 0.004),
        (0.084, 0.168, 0.150, 0.0, 0.004),
    ], m_trim, segs=24, open_front_deg=46.0, wall_thick=0.011)
    for side in (-1, 1):
        a = side * math.radians(23.0)
        add_tube(f"TivFataSanziana{side}", [
            (0.165 * math.sin(a), 0.065, 0.004 + 0.147 * math.cos(a)),
            (0.169 * math.sin(a), 0.210, 0.004 + 0.151 * math.cos(a)),
            (0.155 * math.sin(a), 0.350, 0.002 + 0.139 * math.cos(a)),
            (0.135 * math.sin(a), 0.385, 0.123 * math.cos(a)),
        ], 0.008, m_trim, segs=8)
    # Neatly stitched patched pear pocket ("buzunarul peticit") on lower right front
    add_box("BuzunarSanziana", (-0.092, 0.155, 0.146), (0.076, 0.082, 0.020), m_patch, rot_g=(0, -0.45, 0.04), bevel=0.005)
    for i in range(3):
        add_box(f"Impunsatura{i}", (-0.098 + i * 0.014, 0.155, 0.157), (0.007, 0.020, 0.007), m_stitch, rot_g=(0, -0.45, 0.35))
def build_sima_head(orig_fn):
    # Keep Sima's original hat & pretzel, add wider braided amber hatband & bolder crooked pretzel
    import_original(orig_fn)
    m_band = make_mat("PanglicaSima", "a6672d", 0.86)
    m_pretz = make_mat("CovrigStrambSima", "c98236", 0.78)
    # Braided warm hatband around crown
    add_loft("BandaPalariaSima", [
        (0.245, 0.168, 0.165, 0.0, -0.005),
        (0.288, 0.166, 0.163, 0.0, -0.005),
    ], m_band, segs=22, wall_thick=0.012)
    # Larger clearly readable crooked pretzel tucked prominently at left-front of hat!
    p_pts = [
        (0.135 + 0.048 * math.sin(a), 0.335 + 0.062 * math.cos(a) + 0.012 * math.sin(2 * a), 0.115 + 0.022 * math.cos(a))
        for a in [2 * math.pi * i / 16 for i in range(16)]
    ]
    add_tube("CovrigPalariaMare", p_pts, 0.015, m_pretz, segs=8, closed=True)

def build_sima_torso(orig_fn):
    # Open-front warm brown wool baker's waistcoat cleanly outside base torso + snug pretzel tally-cord!
    import_original(orig_fn)
    m_vest = make_mat("VestaCovrigarSima", "5d3d28", 0.89)
    m_trim = make_mat("TivSima", "b88c4f", 0.87)
    m_cord = make_mat("SnurSocotitSima", "dfd1b2", 0.88)
    m_pretz = make_mat("CovrigelSnur", "c98236", 0.78)

    add_loft("VestaSima", [
        (0.08, 0.210, 0.180, 0.0, 0.004),
        (0.28, 0.216, 0.186, 0.0, 0.004),
        (0.48, 0.218, 0.188, 0.0, 0.004),
        (0.58, 0.180, 0.164, 0.0, 0.0),
    ], m_vest, segs=24, open_front_deg=56.0, wall_thick=0.014)
    add_loft("TivJosSima", [
        (0.072, 0.214, 0.184, 0.0, 0.004),
        (0.105, 0.216, 0.186, 0.0, 0.004),
    ], m_trim, segs=24, open_front_deg=56.0, wall_thick=0.012)
    # Snug diagonal tally-cord lying directly on waistcoat (no hovering in profile!)
    add_tube("SnurSocotitMare", [
        (-0.14, 0.56, 0.162), (-0.11, 0.42, 0.194), (-0.06, 0.26, 0.194),
        (0.06, 0.16, 0.190), (0.18, 0.12, 0.152)
    ], 0.009, m_cord, segs=8)
    for i, pos in enumerate([(-0.11, 0.42, 0.204), (-0.08, 0.32, 0.205), (0.04, 0.17, 0.202)]):
        add_cylinder(f"Covrigel{i}", pos, 0.026, 0.026, 0.012, m_pretz, segs=12, rot_g=(math.pi/2, 0, 0))
def build_veta_torso(orig_fn):
    # Full draped woven slate-teal threshold shawl wrapping outside shoulders & upper back + snug key-tablet!
    import_original(orig_fn)
    m_shawl = make_mat("SalPragVeta", "4b6673", 0.90)
    m_fringe = make_mat("TivSalVeta", "c9beaa", 0.89)
    m_beech = make_mat("TablitaFagVeta", "b58e5e", 0.84)
    m_cord = make_mat("SnurTablitaVeta", "dfd6c4", 0.89)

    add_loft("SalLanaVeta", [
        (0.26, 0.248, 0.226, 0.0, -0.022),
        (0.42, 0.262, 0.232, 0.0, -0.018),
        (0.53, 0.228, 0.204, 0.0, -0.010),
        (0.58, 0.162, 0.158, 0.0, 0.0),
    ], m_shawl, segs=24, open_front_deg=56.0, wall_thick=0.015)
    add_loft("BorduraSalVeta", [
        (0.245, 0.252, 0.230, 0.0, -0.022),
        (0.280, 0.250, 0.228, 0.0, -0.022),
    ], m_fringe, segs=24, open_front_deg=56.0, wall_thick=0.013)
    # Snug front cord + beechwood key-tablet resting right on chest
    add_tube("SnurTablita", [
        (-0.055, 0.56, 0.170), (-0.038, 0.42, 0.204), (0.0, 0.35, 0.210),
        (0.038, 0.42, 0.204), (0.055, 0.56, 0.170)
    ], 0.006, m_cord, segs=6)
    add_box("TablitaFag", (0.0, 0.315, 0.214), (0.076, 0.102, 0.016), m_beech, bevel=0.004)
def build_gavril_torso(orig_fn):
    # Heavy wool cowl shoulder mantle + snug coiled rescue rope with two distinct unequal knots!
    import_original(orig_fn)
    m_cowl = make_mat("GlugaUmeriGavril", "576d56", 0.90)
    m_rope = make_mat("FunieGavril", "bfa77a", 0.91)
    m_knot = make_mat("NodFunieGavril", "a68d60", 0.92)

    add_loft("MantieCowlGavril", [
        (0.36, 0.262, 0.222, 0.0, -0.014),
        (0.50, 0.270, 0.226, 0.0, -0.012),
        (0.60, 0.222, 0.196, 0.0, -0.006),
        (0.65, 0.168, 0.164, 0.0, 0.0),
    ], m_cowl, segs=24, open_front_deg=58.0, wall_thick=0.016)
    for off in (0.0, 0.022):
        add_tube(f"FunieDiagonala{off:.2f}", [
            (-0.18, 0.58, 0.11 + off), (-0.07, 0.42, 0.198 + off*0.5), (0.08, 0.24, 0.196 + off*0.5),
            (0.21, 0.10, 0.11), (0.20, 0.16, -0.13), (0.02, 0.39, -0.212),
            (-0.16, 0.57, -0.13), (-0.18, 0.58, 0.11 + off)
        ], 0.016, m_rope, segs=8, closed=True)
    add_sphere("NodMareGavril", (0.140, 0.175, 0.210), (0.042, 0.038, 0.036), m_knot)
    add_sphere("NodMicGavril", (-0.082, 0.425, 0.214), (0.022, 0.020, 0.020), m_knot)
def build_onufrie_torso(orig_fn):
    # Keep Onufrie's original pebble pouch & add layered weathered hermit's shoulder-cowl/mantle
    # + fuller lower pebble pouch with bright white threshold pebbles peeking out!
    import_original(orig_fn)
    m_robe = make_mat("PelerinaSihastru", "47423e", 0.92)
    m_pouch = make_mat("SaculetOnufrie", "5a4939", 0.91)
    m_cord = make_mat("SnurOnufrie", "a59478", 0.90)
    m_stone = make_mat("PiatraAlbaPrag", "dcd6c4", 0.80)

    # Layered weathered hermit's shoulder-cape wrapping 360° outside shoulders & upper back
    add_loft("PelerinaOnufrie", [
        (0.30, 0.268, 0.236, 0.0, -0.015),
        (0.46, 0.282, 0.244, 0.0, -0.012),
        (0.58, 0.232, 0.208, 0.0, -0.008),
        (0.64, 0.172, 0.166, 0.0, 0.0),
    ], m_robe, segs=24, open_front_deg=54.0, wall_thick=0.016)
    # Thick waist rope + larger fuller pebble pouch hanging at left hip with bright white pebbles peeking out
    add_tube("FunieBrauOnufrie", [
        (0.228 * math.sin(a), 0.16, 0.208 * math.cos(a))
        for a in [2 * math.pi * i / 20 for i in range(20)]
    ], 0.014, m_cord, segs=8, closed=True)
    add_sphere("SaculetMareOnufrie", (0.205, 0.065, 0.155), (0.075, 0.088, 0.068), m_pouch)
    for i, pos in enumerate([(0.195, 0.145, 0.175), (0.225, 0.140, 0.155), (0.200, 0.152, 0.145)]):
        add_sphere(f"PiatraPrag{i}", pos, (0.022, 0.018, 0.020), m_stone)

# --- 4 GROUND TRACES ---
def build_petru_taietor_trace(orig_fn):
    # Preserve ALL 20,032 tris of Petru's cobelita + bucket + water + cloth!
    # Center squarely inside the anchor disc (bucket + cobelita both in frame!) with upright propped yoke rest!
    import_original(orig_fn)
    st = scene_stats()
    cx = 0.5 * (st["x"][0] + st["x"][1])
    cz = 0.5 * (st["z"][0] + st["z"][1])
    ymin = st["y"][0]
    translate_all(-cx + 0.16, -ymin + 0.005, -cz + 0.12)
    m_wood = make_mat("LemnCobelita", "6b482e", 0.87)
    m_cloth = make_mat("CanepaPetru", "d9ceb4", 0.90)
    add_tube("PropteaCobelita", [
        (0.04, 0.04, 0.06), (0.02, 0.28, 0.07), (-0.05, 0.54, 0.09), (-0.14, 0.72, 0.10)
    ], [0.028, 0.032, 0.030, 0.024], m_wood, segs=10)
    add_box("PanzePeCobelita", (-0.06, 0.56, 0.10), (0.16, 0.13, 0.09), m_cloth, rot_g=(0.12, 0.25, 0.22), bevel=0.015)
def build_sanda_trace(orig_fn):
    # Preserve ALL 18,310 tris of Sanda's bench + gherghef embroidery frame + copper thimble!
    # Original was at x=[-1.240..-0.445] (hiding directly behind Dochia's dye-swatch rack!).
    # Move cleanly into the open sunlit porch gap at x=[+0.15..+0.95], z=[-0.18..+0.25],
    # resting on a rustic low wooden porch plinth (+0.12m) so total height reaches 0.81m unobstructed!
    import_original(orig_fn)
    st = scene_stats()
    cx = 0.5 * (st["x"][0] + st["x"][1])
    cz = 0.5 * (st["z"][0] + st["z"][1])
    ymin = st["y"][0]
    translate_all(-cx + 0.42, -ymin + 0.12, -cz + 0.04)
    m_oak = make_mat("PostamentLavita", "593d28", 0.88)
    add_box("PostamentGherghef", (0.42, 0.06, 0.04), (0.76, 0.12, 0.44), m_oak, bevel=0.010)

def build_grajdar_trace(orig_fn):
    # Preserve Grajdar's coiled harness strap & needle, elevate onto a sturdy wooden stable tack-block (0.36m tall)
    # with an additional upright hanging bridle ring so it reads unmistakably from manor walking distance!
    import_original(orig_fn)
    st = scene_stats()
    cx = 0.5 * (st["x"][0] + st["x"][1])
    cz = 0.5 * (st["z"][0] + st["z"][1])
    ymin = st["y"][0]
    # Center nicely near (+0.18, 0.30, +0.12) atop the tack-block
    translate_all(-cx + 0.18, -ymin + 0.30, -cz + 0.12)
    m_wood = make_mat("ButucGrajdar", "5e4028", 0.89)
    m_leath = make_mat("FrauButuc", "4b2e1c", 0.85)
    m_iron = make_mat("InelFrau", "7c8086", 0.35, 0.78)
    # Sturdy timber stable tack-block / harness stool
    add_box("BlatButuc", (0.18, 0.27, 0.12), (0.46, 0.06, 0.34), m_wood, bevel=0.008)
    for sx in (-0.16, 0.16):
        for sz in (-0.10, 0.10):
            add_box(f"PiciorButuc{sx:.2f}{sz:.2f}", (0.18 + sx, 0.125, 0.12 + sz), (0.065, 0.25, 0.065), m_wood, bevel=0.005)
    # Upright wooden harness peg + draped bridle loop rising to y=0.56m
    add_cylinder("CuiHam", (0.04, 0.42, 0.04), 0.022, 0.018, 0.28, m_wood, segs=10)
    loop_pts = [
        (0.04 + 0.095 * math.sin(a), 0.44 + 0.125 * math.cos(a), 0.075 + 0.035 * math.sin(a))
        for a in [2 * math.pi * i / 16 for i in range(16)]
    ]
    add_tube("CureleRidicate", loop_pts, 0.018, m_leath, segs=8, closed=True)
    add_cylinder("ZalaHam", (0.04, 0.32, 0.105), 0.036, 0.036, 0.012, m_iron, segs=12, rot_g=(math.pi/2, 0, 0))

def build_ionut_trace(orig_fn):
    # Preserve Ionut's oak plank & 3-stitch flour cloth, nudge closer to mill anchor (x~-0.24, z~+0.12)
    # and rest atop a rustic wooden mill flour-measure crate & flour-dusted sack (0.34m tall)!
    import_original(orig_fn)
    st = scene_stats()
    cx = 0.5 * (st["x"][0] + st["x"][1])
    cz = 0.5 * (st["z"][0] + st["z"][1])
    ymin = st["y"][0]
    translate_all(-cx - 0.22, -ymin + 0.26, -cz + 0.14)
    m_crate = make_mat("BanitaMoara", "6c4c30", 0.89)
    m_sack = make_mat("SacFaina", "cec2a6", 0.91)
    m_flour = make_mat("PrafFaina", "ece6d6", 0.92)
    # Wooden mill grain-measure box ("baniță") + leaning flour sack beneath the flour cloth
    add_box("LadaFaina", (-0.22, 0.13, 0.14), (0.44, 0.26, 0.34), m_crate, rot_g=(0, 0.18, 0), bevel=0.008)
    add_sphere("SacFainaCorp", (-0.42, 0.18, 0.08), (0.14, 0.18, 0.13), m_sack)
    add_cylinder("FainaPresarata", (-0.22, 0.262, 0.14), 0.16, 0.15, 0.012, m_flour, segs=14)


REFINEMENTS = [
    ("costea", "court", "torso", build_costea_court_torso, "Full 360° weathered market suman + torn coin pocket outside CosteaTorso"),
    ("costea", "court", "head", build_costea_court_head, "Visible greyed temples + weathered cowl rim clearing face & hood"),
    ("radu", "folk", "head", build_radu_head, "Wide flared fur-rimmed boyar cap (islic lat) distinguishing Radu from Logofat"),
    ("radu", "vale", "torso", build_radu_torso, "Broad boyar fur-trimmed shoulder mantle + raised gold manor seal"),
    ("radu", "interior", "torso", build_radu_torso, "Broad boyar fur-trimmed shoulder mantle + raised gold manor seal (interior)"),
    ("logofat", "interior", "head", build_logofat_head, "Lower narrower chancellor boneta separating silhouette from Radu"),
    ("logofat", "interior", "torso", build_logofat_torso, "Projecting wooden-bound register (condica), inkhorn & bold dish-button"),
    ("mircea", "court", "head", build_mircea_court_head, "Crisp voivodal cap (~2.8k tris vs 32.5k) with upright plume & jeweled clasp (surguci)"),
    ("mircea", "court", "torso", build_mircea_court_torso, "Sweeping fur-lined voivodal shoulder mantle + gold chest chain"),
    ("stroe", "court", "head", build_stroe_court_head, "Low wide-brimmed military commander cap (no plume) contrasting Mircea"),
    ("stroe", "court", "torso", build_stroe_court_torso, "Squared riveted epaulets, command baldric, gate-order tube & cracked wax seal"),
    ("serban", "copper", "head", build_serban_head, "Broad down-sloped heat-shield foundry brim"),
    ("serban", "copper", "torso", build_serban_torso, "Wide flared dark-leather foundry apron + shoulder straps + long crucible tongs"),
    ("serban", "copper", "elbow_r", build_serban_elbow_r, "Bolder flared leather foundry heat-guard gauntlet (manecar)"),
    ("toma", "beyond", "torso", build_toma_torso, "Folded-over knotted waist-wrap + tucked hemp cloth bundle breaking straight apron"),
    ("toma", "beyond", "elbow_r", build_toma_elbow_r, "Thick knotted white wrist-band with tails + iron anvil-tapping hammer gesture"),
    ("nistor", "glass", "head", build_nistor_head, "Rolled heavy wool cap cuff + iron mine-lamp hook tab"),
    ("nistor", "glass", "torso", build_nistor_torso, "Asymmetrical padded miner hauling-yoke, wraparound vest & projecting iron mine wedge"),
    ("grajdar", "vale", "head", build_grajdar_head, "Low forward-peaked leather stableman cap distinguishing Grajdar from Clopotar"),
    ("grajdar", "vale", "torso", build_grajdar_torso, "Buckled cross-shoulder harness strap + coiled bridle loop at left hip"),
    ("grigore", "interior", "head", build_grigore_head, "Low flat-topped clerk skullcap/boneta over hair"),
    ("grigore", "interior", "torso", build_grigore_torso, "Tailored dark-slate collared scribe vest + strapped hip portfolio (portfila)"),
    ("sanziana", "folk", "torso", build_sanziana_torso, "Symmetrical contoured two-sided child wool vest replacing lopsided flat panel"),
    ("sima", "beyond", "head", build_sima_head, "Wider amber hatband + bolder projecting crooked pretzel"),
    ("sima", "beyond", "torso", build_sima_torso, "Open-front brown baker waistcoat outside base torso + prominent pretzel tally-cord"),
    ("veta", "beyond", "torso", build_veta_torso, "Full draped woven slate-teal threshold shawl wrapping back + clear beechwood key-tablet"),
    ("gavril", "glass", "torso", build_gavril_torso, "Heavy wool cowl mantle + thick coiled rescue rope with two distinct unequal knots"),
    ("onufrie", "vale", "torso", build_onufrie_torso, "Layered hermit shoulder-cowl + fuller pebble pouch with white threshold pebbles"),
    ("petru_taietor", "trace", "ground", build_petru_taietor_trace, "Recenter cobelita+bucket near court.iana anchor + upright propped yoke stave"),
    ("sanda", "trace", "ground", build_sanda_trace, "Move gherghef bench into open sunlit porch gap clearing Dochia's dye-swatch rack"),
    ("grajdar", "trace", "ground", build_grajdar_trace, "Elevate harness strap & needle onto wooden stable tack-block with upright bridle loop"),
    ("ionut", "trace", "ground", build_ionut_trace, "Nudge flour plank closer & rest atop wooden mill flour-measure crate & sack"),
]

def main():
    global WORK, BEFORE_GEN, BEFORE_INDEX, TARGET_GEN, TARGET_INDEX, MANIFEST_OUT
    ap = _argparse.ArgumentParser(description="Stage-2 surgical Cast House asset refinements")
    ap.add_argument("--before-dir", type=pathlib.Path, required=True, help="Stage-1 generated/ GLB directory")
    ap.add_argument("--before-index", type=pathlib.Path, required=True, help="Stage-1 index.gd")
    ap.add_argument("--out-dir", type=pathlib.Path, required=True, help="Output Stage-2 generated/ GLB directory")
    ap.add_argument("--out-index", type=pathlib.Path, required=True, help="Output Stage-2 index.gd")
    ap.add_argument("--manifest-out", type=pathlib.Path, default=None, help="Optional JSON manifest output path")
    ap.add_argument("--tmp-dir", type=pathlib.Path, default=None, help="Temporary working directory")
    argv = os.sys.argv[os.sys.argv.index("--") + 1:] if "--" in os.sys.argv else os.sys.argv[1:]
    args = ap.parse_args(argv)
    BEFORE_GEN = args.before_dir.resolve()
    BEFORE_INDEX = args.before_index.resolve()
    TARGET_GEN = args.out_dir.resolve()
    TARGET_INDEX = args.out_index.resolve()
    TARGET_GEN.mkdir(parents=True, exist_ok=True)
    TARGET_INDEX.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_OUT = args.manifest_out.resolve() if args.manifest_out else None
    tmp_ctx = _tempfile.TemporaryDirectory(prefix="cast-refine-") if args.tmp_dir is None else None
    WORK = pathlib.Path(tmp_ctx.name) if tmp_ctx is not None else args.tmp_dir.resolve()
    WORK.mkdir(parents=True, exist_ok=True)
    # Always start clean from before_index.gd and before_generated/ so runs are 100% deterministic
    idx_txt = BEFORE_INDEX.read_text()
    # Sync target generated/ back to frozen before_generated/ for any old refined files
    for p in list(TARGET_GEN.glob("*.glb")):
        if not (BEFORE_GEN / p.name).exists():
            p.unlink()
            imp = TARGET_GEN / (p.name + ".import")
            if imp.exists():
                imp.unlink()
    for p in BEFORE_GEN.glob("*.glb"):
        dst = TARGET_GEN / p.name
        if not dst.exists():
            shutil.copy2(p, dst)

    manifest = []
    # Find each target entry in before_index.gd
    for role, form, sock, builder, note in REFINEMENTS:
        m_role = re.search(rf'(  "{re.escape(role)}": \{{.*?\n  \}}\}})', idx_txt, re.S)
        assert m_role, f"Role not found: {role}"
        role_block = m_role.group(1)
        m_form = re.search(rf'("{re.escape(form)}": \{{[^}}]+\}})', role_block)
        assert m_form, f"Form not found: {role}/{form}"
        form_block = m_form.group(1)
        m_sock = re.search(rf'"{re.escape(sock)}": "res://atelier/cast_house/generated/([^"]+)"', form_block)
        assert m_sock, f"Socket not found: {role}/{form}.{sock}"
        orig_fn = m_sock.group(1)

        # Measure BEFORE
        import_original(orig_fn)
        before_st = scene_stats()
        before_bytes = (BEFORE_GEN / orig_fn).stat().st_size

        # Build AFTER
        builder(orig_fn)
        after_st = scene_stats()
        new_fn, after_bytes = export_glb(role)

        # Replace ONLY this exact socket entry inside this form inside this role
        old_pair = f'"{sock}": "res://atelier/cast_house/generated/{orig_fn}"'
        new_pair = f'"{sock}": "res://atelier/cast_house/generated/{new_fn}"'
        new_form_block = form_block.replace(old_pair, new_pair, 1)
        new_role_block = role_block.replace(form_block, new_form_block, 1)
        idx_txt = idx_txt.replace(role_block, new_role_block, 1)

        manifest.append({
            "role": role,
            "form": form,
            "socket": sock,
            "old_glb": orig_fn,
            "new_glb": new_fn,
            "before": {**before_st, "bytes": before_bytes},
            "after": {**after_st, "bytes": after_bytes},
            "note": note,
        })
        print(f"REFINED {role}/{form}.{sock}: {orig_fn} ({before_st['tris']}t) -> {new_fn} ({after_st['tris']}t)")

    # Write updated index.gd
    TARGET_INDEX.write_text(idx_txt)

    # Prune any GLB in TARGET_GEN no longer referenced by index.gd
    referenced = set(re.findall(r'res://atelier/cast_house/generated/([^"]+)', idx_txt))
    for p in list(TARGET_GEN.glob("*.glb")):
        if p.name not in referenced:
            p.unlink()
            imp = TARGET_GEN / (p.name + ".import")
            if imp.exists():
                imp.unlink()

    final_glbs = sorted(p.name for p in TARGET_GEN.glob("*.glb"))
    print(f"DONE: refined={len(manifest)} referenced={len(referenced)} on_disk={len(final_glbs)}")
    assert len(referenced) == 230 and len(final_glbs) == 230, f"Expected 230 GLBs, got ref={len(referenced)} disk={len(final_glbs)}"
    if MANIFEST_OUT is not None:
        MANIFEST_OUT.parent.mkdir(parents=True, exist_ok=True)
        MANIFEST_OUT.write_text(json.dumps({
            "refined_count": len(manifest),
            "total_glbs": len(final_glbs),
            "items": manifest,
        }, indent=2) + "\n", encoding="utf-8")
    if tmp_ctx is not None:
        tmp_ctx.cleanup()

if __name__ == "__main__":
    main()
