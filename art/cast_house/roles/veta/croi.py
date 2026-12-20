"""Sculptează straturile Vetei în coordonate de articulație (metri)."""
import argparse
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def blender(point):
    x, y, z = point
    return Vector((x, -z, y))


def srgb(color):
    return [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def rgb(color):
    def linear(channel):
        channel = int(channel, 16) / 255
        return channel / 12.92 if channel < .04045 else ((channel + .055) / 1.055) ** 2.4

    return [linear(color[i:i + 2]) for i in (0, 2, 4)]


def material(name, color, roughness=.87, vertex_color=False):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb(color), 1)
    shader.inputs["Roughness"].default_value = roughness
    if vertex_color:
        attribute = result.node_tree.nodes.new("ShaderNodeVertexColor")
        attribute.layer_name = "Patina"
        result.node_tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    return result


def mesh(name, verts, faces, mat, colors=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([blender(v) for v in verts], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for polygon in data.polygons:
        polygon.use_smooth = True
    if colors is not None:
        layer = data.color_attributes.new(name="Patina", type="FLOAT_COLOR", domain="POINT")
        for entry, color in zip(layer.data, colors):
            entry.color = (*color, 1)
    return obj


def grid(name, rows, columns, point, mat, reverse=False, color=None):
    verts = [point(i / rows, j / columns) for i in range(rows + 1) for j in range(columns + 1)]
    stride = columns + 1
    faces = []
    for i in range(rows):
        for j in range(columns):
            k = i * stride + j
            face = (k, k + 1, k + stride + 1, k + stride)
            faces.append(face[::-1] if reverse else face)
    paints = [color(i / rows, j / columns) for i in range(rows + 1) for j in range(columns + 1)] if color else None
    return mesh(name, verts, faces, mat, paints)


def thread(name, points, radius, mat, sides=6):
    points = [Vector(p) for p in points]
    rings = []
    for i, point in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        direction = Vector((0, 0, 1)) if abs(tangent.z) < .9 else Vector((0, 1, 0))
        normal = tangent.cross(direction).normalized()
        binormal = tangent.cross(normal)
        rings.extend(point + radius * (cos(tau * j / sides) * normal + sin(tau * j / sides) * binormal)
                     for j in range(sides))
    faces = []
    for i in range(len(points) - 1):
        for j in range(sides):
            a = i * sides + j
            b = i * sides + (j + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.extend((tuple(reversed(range(sides))), tuple(range(len(rings) - sides, len(rings)))))
    return mesh(name, rings, faces, mat)


def weld(obj):
    seam = obj.modifiers.new("Închidere pe cusătură", "WELD")
    seam.merge_threshold = .00001
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=seam.name)


def thickness(obj, amount):
    solid = obj.modifiers.new("Margine întoarsă", "SOLIDIFY")
    solid.thickness = amount
    solid.offset = -1
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=solid.name)


class Fit:
    """Măsoară numai conturul și culoarea sculpturii canonice, pentru îmbinare."""
    def __init__(self, obj, skin_only=False):
        self.obj = obj
        points = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
        self.faces = [poly for poly in obj.data.polygons if not skin_only or poly.material_index == 0]
        self.bvh = BVHTree.FromPolygons(points, [list(poly.vertices) for poly in self.faces])
        self.points = points

    def sample(self, angle, y):
        ray = blender((sin(angle), 0, cos(angle)))
        start = ray + blender((0, y, 0))
        location, _, index, distance = self.bvh.ray_cast(start, -ray, 1.0)
        return location, index, 1 - distance if location is not None else .101

    def attributes(self, location, index):
        # Culoare interpolată pe triunghi, ca trecerea să urmeze pielea de dedesubt.
        poly = self.faces[index]
        a, b, c = [self.points[i] for i in poly.vertices[:3]]
        ab, ac, ap = b - a, c - a, location - a
        area = ab.cross(ac)
        denom = area.length_squared
        v = ap.cross(ac).dot(area) / denom
        w = ab.cross(ap).dot(area) / denom
        attr = self.obj.data.color_attributes["Color"]
        indices = list(poly.loop_indices if attr.domain == "CORNER" else poly.vertices)[:3]
        weights = (1 - v - w, v, w)
        color = [sum(weight * attr.data[i].color[channel] for weight, i in zip(weights, indices))
                 for channel in range(3)]
        normal = sum((weight * self.obj.data.corner_normals[i].vector
                      for weight, i in zip(weights, poly.loop_indices)), Vector()).normalized()
        return color, self.obj.matrix_world.to_3x3() @ normal


def polar(angle, y, radius):
    return radius * sin(angle), y, radius * cos(angle)


def head_models(reference):
    # Tâmpla stângă e mai plină. Volumul se pierde în obraz, înaintea zonei gurii.
    skin = Fit(bpy.data.objects["SculptedHead"], skin_only=True)
    hair = Fit(bpy.data.objects["Hair"])
    cheek_mat = material("Piele · pomeți", "ffffff", .82, True)
    cheek_color = srgb("a98774")
    rows, columns = 30, 52
    for side in (-1, 1):
        normals = []
        colors = []

        def cheek(v, u):
            angle = side * (.51 + .83 * u)
            y = .068 + .049 * v
            hit, index, radius = skin.sample(angle, y)
            tone, normal = skin.attributes(hit, index)
            colors.append([a * b for a, b in zip(tone, cheek_color)])
            bump = sin(pi * v) ** 2 * sin(pi * u) ** 2
            normals.append(normal)
            return polar(angle, y, radius - .00055 + (.0048 if side == -1 else .0033) * bump)

        surface = grid(f"Pomet {side}", rows, columns, cheek, cheek_mat,
                       reverse=side == -1, color=lambda v, u: colors[round(v * rows) * (columns + 1) + round(u * columns)])
        smooth = [normal.lerp(vertex.normal, .14).normalized() for normal, vertex in zip(normals, surface.data.vertices)]
        surface.data.normals_split_custom_set_from_vertices(smooth)

    band_mat = material("Cânepă spălată · legătoare", "ffffff", .95, True)
    binding = material("Tivul legătorii", "3e5554")
    repair = material("Ață petrecută", "958c77")

    def band(v, u):
        angle = u * tau
        front = (1 + cos(angle)) / 2
        y = .142 + .080 * front + .009 * sin(angle) + v * (.053 - .026 * front)
        _, _, radius = hair.sample(angle, y)
        _, _, skull = skin.sample(angle, y)
        fold = .0025 * cos(v * tau * 2 + sin(angle) * 2)
        return polar(angle, y, max(radius, skull) + .0045 + fold + .005 * sin(pi * v))

    def band_paint(v, u):
        fade = .90 + .06 * cos(13 * u * tau + 1.5 * v) + .07 * sin(4 * v * tau)
        return [channel * fade for channel in srgb("5f7167")]

    cloth = grid("Legătoare îndoită în trei", 16, 144, band, band_mat, color=band_paint)
    weld(cloth)
    thickness(cloth, .003)
    for v in (.04, .94):
        thread("Tiv dublu", [band(v, j / 144) for j in range(145)], .00135, binding)
    for i in range(4):
        u = .173 + i * .006
        thread("Tighele de întărire", [band(.69, u), band(.81, u + .003)], .00085, repair)

    # Nodul lateral continuă legătoarea fără să intre în guler la înclinare.
    at = Vector(band(.4, .44))
    knot_x, knot_y, knot_z = at
    for side in (-1, 1):
        path = [at + Vector((side * .020 * sin(pi * t), .016 * sin(tau * t), -.010 * sin(pi * t)))
                for t in (0, .13, .25, .38, .5, .62, .75, .88, 1)]
        thread("Nod lateral", path, .006, binding, 9)
    for side in (-1, 1):
        def end(v, u, side=side):
            half = .012 * (1 - .39 * v)
            return (knot_x + side * (.004 + .027 * v) + (2 * u - 1) * half,
                    knot_y - .007 - (.044 if side == 1 else .027) * v + .005 * u * v,
                    knot_z - .003 - .020 * v - .006 * sin(pi * u))

        tail = grid("Capăt tivit", 12, 12, end, binding)
        thickness(tail, .003)

    # Kitul canonic rămâne doar ca referință de măsură; toate obiectele lui ies din export.
    for obj in reference:
        bpy.data.objects.remove(obj, do_unlink=True)


def garment():
    wool = material("Lână cu falduri și urme de uzură", "ffffff", .97, True)
    hem = material("Margine de lână răsucită", "435958")
    running = material("Împunsături de tiv", "a99b84")
    pocket_mat = material("Pânză cenușie · buzunar", "847c6a")
    patch_mat = material("Întăritură țesută", "9a8b72")
    string = material("Șnur de cânepă", "887359")
    wood = material("Fag · semn scobit", "ffffff", .82, True)

    def wrap(v, u):
        angle = tau * u
        front = max(0, cos(angle))
        back = max(0, -cos(angle))
        plunge = exp(-((angle - .56) / .64) ** 2) + .32 * exp(-((angle - 5.85) / .43) ** 2)
        end = .505 - .101 * plunge - .032 * back
        y = (.61 + .009 * sin(angle)) * (1 - v) + end * v
        ripple = (.003 * sin(7 * angle + 2.4 * v) + .0021 * cos(13 * angle - v)) * sin(pi * v / 2)
        radius = .074 + .120 * sin(pi * v / 2) + ripple
        z = (.061 + (.126 + front * .009) * sin(pi * v / 2) + ripple) * cos(angle) - .007
        return radius * sin(angle), y, z

    def wool_paint(v, u):
        color = srgb("4d6362")
        warp = 1 + .058 * cos(13 * tau * u + 2 * v) + .035 * cos(38 * tau * u)
        face = 1 + .105 * sin(pi * v) + (.17 if v > .92 else 0)
        return [c * warp * face for c in color]

    shawl = grid("Șal de prag, petrecut peste vestă", 25, 104, wrap, wool, reverse=True, color=wool_paint)
    weld(shawl)
    thickness(shawl, .006)
    for v in (.06, .98):
        thread("Bord întors", [wrap(v, j / 104) for j in range(105)], .00215, hem)
    for i in range(42):
        u = (i / 71 - .30) % 1
        points = []
        for v, offset in [(.91, 0), (.937, .002), (.956, .004)]:
            x, y, z = wrap(v, (u + offset) % 1)
            points.append((x * 1.012, y, z * 1.014))
        thread("Pas de tiv", points, .0007, running)

    # Punga-toc stă pe partea liberă a vestei. Tăblița se vede pe jumătate.
    def pocket(v, u):
        x = .077 + (2 * u - 1) * (.034 + .005 * v)
        y = .245 + .109 * v + .009 * (2 * u - 1)
        z = .151 + .021 * sin(pi * u) * sin(.46 * pi * v) + .009 * v
        return x, y, z

    sleeve = grid("Toc din pânză, gură întoarsă", 12, 19, pocket, pocket_mat)
    thickness(sleeve, .004)
    thread("Cusătură de buzunar", [pocket(1, j / 20) for j in range(21)], .002, hem)
    for side in (0, 1):
        for i in range(11):
            a = pocket(.08 + i * .075, .04 if side == 0 else .96)
            b = pocket(.112 + i * .075, .10 if side == 0 else .90)
            thread("Toc cusut de vestă", [a, b], .0011, running)

    def patch(v, u):
        x, y, z = pocket(.17 + v * .55, .50 + u * .43)
        return x + .003 * v, y - .013 * u, z + .0028

    insert = grid("Petec la colțul de care se trage", 7, 9, patch, patch_mat)
    thickness(insert, .002)
    for i in range(7):
        a = patch(i / 7, .07)
        b = patch(i / 7 + .05, .18)
        thread("Petec cusut peste ruptură", [a,b], .0009, hem)

    def groove(x, y):
        ring = abs(sqrt((x + .0007) ** 2 + (y - .023) ** 2) - .0073)
        shank = sqrt(x*x + (y - max(-.014, min(.0155, y))) ** 2)
        bit = sqrt((x - max(0, min(.0092, x))) ** 2 + (y + .012) ** 2)
        tooth = sqrt((x - .0084) ** 2 + (y - max(-.012, min(-.0055, y))) ** 2)
        return exp(-((min(ring, shank, bit, tooth) / .00145) ** 2))

    def blank(v, u):
        x = .025 * (2 * u - 1) * (1 - .13 * (2 * v - 1) ** 6)
        y = .045 * (2 * v - 1) - .003 * (2 * u - 1) ** 8
        engraved = groove(x, y)
        return .092 + x - y * .21, .356 + y + x * .21, .166 + .026 * v - .0035 * engraved

    def patina(v, u):
        x = .025 * (2 * u - 1) * (1 - .13 * (2 * v - 1) ** 6)
        y = .045 * (2 * v - 1) - .003 * (2 * u - 1) ** 8
        grain = 1 + .085 * sin(u * 155 + 3 * v + sin(v * 6)) + .07 * cos(u * 64 - v)
        edge = .84 + .16 * sin(pi * u) ** .25 * sin(pi * v) ** .25
        return [channel * grain * edge * (1 - .58 * groove(x, y)) for channel in srgb("bd996a")]

    board = grid("Tăbliță de fag cu semn incizat", 73, 52, blank, wood, color=patina)
    thickness(board, .008)
    # Șnurul urmează haina, cu capătul prins de gura tocului.
    thread("Șnur trecut după tăbliță", [(.075, .400, .193), (.068, .409, .193), (.058, .405, .183),
           (.048, .389, .168), (.046, .362, .163), (.051, .349, .166)], .0025, string, 8)


def export(path):
    # Grupează tighelele aceleiași țesături într-o singură plasă.
    groups = {}
    for obj in bpy.context.scene.objects:
        groups.setdefault(obj.data.materials[0], []).append(obj)
    for mat, objects in groups.items():
        if len(objects) == 1:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        objects[0].name = mat.name
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                              export_yup=True, export_animations=False,
                              export_skins=False, export_cameras=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sculptura_abbey", type=Path, help="Referința canonică locală abbey.glb")
    parser.add_argument("--ieșire", type=Path, default=Path(__file__).resolve().parent)
    args = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(args.sculptura_abbey.resolve()))
    head_models(list(bpy.context.scene.objects))
    export(args.ieșire / "tample.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    garment()
    export(args.ieșire / "sal_si_semn.glb")


if __name__ == "__main__":
    main()
