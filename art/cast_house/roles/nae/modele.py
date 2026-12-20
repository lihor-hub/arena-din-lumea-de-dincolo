"""Modele Nae pentru Blender 4.5. Rulează cu Python care are modulul bpy.

python modele.py watch.glb [court_nae.glb]
Modelele canonice sunt rigle de montaj. Scenele exportate conțin doar piesele noi.
"""

from math import cos, exp, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent


def blender(point):
    x, y, z = point
    return Vector((x, -z, y))


def material(name, color, roughness=.87, metal=0):
    def linear(channel):
        return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4

    rgb = tuple(linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


def mesh(name, points, faces, mat, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([blender(point) for point in points], [], faces)
    data.update()
    data.materials.append(mat)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    return obj


def grid(name, columns, rows, point, mat, *, wrap=False, backwards=False):
    width = columns if wrap else columns + 1
    points = [point(i / columns, j / rows) for j in range(rows + 1) for i in range(width)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * width + i
            b = j * width + (i + 1) % width
            face = (a, b, b + width, a + width)
            faces.append(face[::-1] if backwards else face)
    return mesh(name, points, faces, mat)


def thickness(obj, depth):
    mod = obj.modifiers.new("Margini întoarse", "SOLIDIFY")
    mod.thickness = depth
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def cord(name, points, radius, mat, closed=False):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.bevel_depth = radius
    data.bevel_resolution = 1
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for control, point in zip(spline.points, points, strict=True):
        control.co = (*blender(point), 1)
    spline.use_cyclic_u = closed
    data.use_fill_caps = True
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj.select_set(False)


def bounds_for_head(path):
    bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
    trees = {}
    objects = list(bpy.context.scene.objects)
    for key in ("Hair", "SculptedHead"):
        obj = bpy.data.objects[key]
        vertices = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
        faces = [list(polygon.vertices) for polygon in obj.data.polygons]
        trees[key] = BVHTree.FromPolygons(vertices, faces)
    for obj in objects:
        bpy.data.objects.remove(obj, do_unlink=True)
    return trees


def groom(heads):
    base = material("Păr castaniu", "392d26")
    pale = material("Fire cenușii la tâmple", "635348")
    strand = material("Șuvițe brun cald", "3f3129")
    center = blender((0, .145, -.012))

    def place(u, v, lift=0):
        angle = tau * (u - .5)
        front = max(0, cos(angle))
        temples = exp(-((abs(angle) - 1.15) / .16) ** 2)
        hairline = -.83 + 1.24 * front ** .46 - .19 * temples
        hairline += .20 * exp(-((abs(angle) - 1.65) / .20) ** 2)
        hairline += .115 * exp(-((angle - .48) / .22) ** 2) - .105 * exp(-((angle + .34) / .40) ** 2)
        elevation = hairline + (pi / 2 - .006 - hairline) * v
        angle += .21 * sin(pi * v) * (.79 + .21 * front)
        radial = blender((sin(angle) * cos(elevation), sin(elevation), cos(angle) * cos(elevation)))
        distances = []
        for fit in heads:
            for surface in fit.values():
                _, _, _, distance = surface.ray_cast(center, radial)
                if distance is not None:
                    distances.append(distance)
        mass = .0015 + .010 * sin(pi * v) ** .68
        mass += .015 * exp(-((angle + .31) / .57) ** 2) * sin(pi * v) ** 2
        ridge = .0017 * cos(29 * angle + 12 * v + .7 * sin(7 * angle))
        point = center + radial * (max(distances, default=.124) + mass + ridge * sin(pi * v) + lift)
        return point.x, point.z, -point.y

    cap = grid("Cositură cu cărare oblică", 100, 34, place, base, wrap=True)
    thickness(cap, .003)
    for side in (-1, 1):
        for i in range(8):
            start = .5 + side * (.168 + i * .0035)
            first = .027 + .06 * sin(i * 5.12) ** 2
            span = .143 + .065 * cos(i * 3.11) ** 2
            points = [place(start - side * .058 * v, v, .00048) for v in
                      [first + j * span / 14 for j in range(15)]]
            cord("Fir scurt la tâmplă", points, .00049, pale if i % 3 == 0 else strand)


def waistcoat():
    wool = material("Stofă de lână, măsliniu stins", "504939")
    overlap = material("Foaia de deasupra", "635843")
    binding = material("Bie din pânză", "8a7658")
    interior = material("Pânza de la buzunar", "a79370")
    folded = material("Buza întoarsă", "bfab81")
    patch = material("Petec din pânză deasă", "756348")
    thread = material("Ață răsucită", "bda581")
    shadow = material("Umbra din buzunar", "392d22")
    horn = material("Bumb din corn", "3d342a", .57)

    # Înălțime, lățime, adâncime înainte, adâncime înapoi și axul răscroiturii.
    sections = [
        (-.033, .235, .204, .200, 1.57),
        (.040, .245, .201, .199, 1.57),
        (.121, .225, .185, .181, 1.57),
        (.217, .231, .194, .180, 1.41),
        (.300, .252, .220, .202, 1.15),
        (.400, .261, .222, .208, .99),
        (.483, .274, .203, .204, .88),
        (.537, .232, .173, .179, .94),
        (.575, .151, .126, .125, 1.08),
        (.592, .114, .089, .099, 1.18),
    ]

    def shell(u, v, side=1, back=False, depth=0):
        y = sections[0][0] + (sections[-1][0] - sections[0][0]) * v
        i = next(i for i, row in enumerate(sections[1:]) if y <= row[0] + .000001)
        a, b = sections[i:i + 2]
        t = (y - a[0]) / (b[0] - a[0])
        width, front, rear, edge = [x + t * (z - x) for x, z in zip(a[1:], b[1:], strict=True)]
        slit_base = .039 if side == 1 else -.078
        slit = slit_base + (.43 if side == 1 else .47) * max(0, (v - .64) / .36) ** 2
        start = 0 if back else slit
        angle = start + (edge - start) * u
        # Cute geometrice ale stofei, cu adâncime spre tiv, nu spre subsuoară.
        folds = (.0015 + .0035 * (1 - v)) * cos(11 * angle + v * 3) * sin(pi * u)
        tilt = 0 if back else .012 * (1 - v) * sin(pi * u)
        x = side * sin(angle) * (width + folds + depth)
        z = -rear * cos(angle) if back else front * max(0, cos(angle)) ** .80
        if not back and side == -1:
            z += .009 * sin(pi * v) ** 2 * (1 - u)
        z += depth * (-1 if back else 1)
        return x, y - tilt, z + folds

    for side in (-1, 1):
        for back in (False, True):
            side_name = "stângă" if side == -1 else "dreaptă"
            cloth = grid("Foaie " + side_name + (" din spate" if back else " din față"),
                         20, 40, lambda u, v: shell(u, v, side, back),
                         overlap if side == -1 and not back else wool,
                         backwards=(side == -1) != back)
            thickness(cloth, .006)
            cord("Tiv întors", [shell(i / 30, .013, side, back, .002) for i in range(31)],
                 .0037, binding)
            for u, name, size in [(1, "Răscroitură", .0035), (0, "Marginea foii", .0034)]:
                if back and u == 0:
                    continue
                cord(name, [shell(u, j / 50, side, back, .003) for j in range(51)], size, binding)
            if not back:
                for j in range(3, 35):
                    v = j / 39
                    cord("Tighele", [shell(.043, v, side, False, .004),
                                     shell(.047, v + .010, side, False, .004)], .00105, thread)

    # Umerii îmbină foile scurte de față și de spate, lăsând brațele libere.
    for side in (-1, 1):
        def shoulder(u, v):
            front = shell(.37 + .63 * u, 1, side)
            back = shell(.43 + .57 * u, 1, side, True)
            x, y, z = tuple(a + (b - a) * v for a, b in zip(front, back, strict=True))
            return x, y + .008 * sin(v * pi), z
        bridge = grid("Cusătura de umăr", 10, 7, shoulder, wool, backwards=side == 1)
        thickness(bridge, .006)

    for y, z in ((.152,.200), (.228,.218), (.310,.236), (.390,.234)):
        # Prindere cu bumb și bridă lucrată din șnur, fără însemn de rang.
        cord("Bridă pentru bumb", [(.068, y-.007, z-.006), (.039, y-.007, z),
                                  (.008, y, z+.005), (.038, y+.009, z),
                                  (.068, y+.009, z-.006)], .0032, binding)
        cord("Bumb mat", [(.008, y, z-.004), (.007, y+.001, z+.008)], .0071, horn)

    # Punga cămășii iese prin deschiderea tivită a vestei. Cusătura
    # de la colț închide zona ruptă de coada cheii.
    def pocket(u, v, depth=0):
        x = -.139 + .109 * u + .011 * v
        nominal_y = .311 + .119 * v + .014 * u
        height = (nominal_y - sections[0][0]) / (sections[-1][0] - sections[0][0])
        lo, hi = 0.0, 1.0
        for _ in range(13):
            mid = (lo + hi) / 2
            if shell(mid, height, -1)[0] > x:
                lo = mid
            else:
                hi = mid
        _, y, z = shell((lo + hi) / 2, height, -1)
        return x, y, z + depth

    def bag_point(u, v):
        bulge = .010 * sin(pi * u) ** .65 * v ** .8
        return pocket(u, v, .0028 + bulge)

    lining = grid("Punga interioară", 16, 16, lambda u, v: pocket(u, .974*v, .0014), shadow)
    thickness(lining, .002)
    bag = grid("Pânza buzunarului", 16, 16, lambda u, v: bag_point(u, .91*v), interior)
    thickness(bag, .003)
    cord("Gura îndoită a buzunarului",
         [bag_point(i / 30, .912) for i in range(31)], .0036, folded)
    for u in (0, 1):
        cord("Punga prinsă în cusătură", [bag_point(u, j/24) for j in range(23)], .0018, binding)

    def mending(u, v, lift=0):
        x = .022 + u * (.33 - .07 * v)
        y = .57 + .365 * v
        a, b, c = bag_point(x, y)
        return a, b, c + .0034 + lift

    repair = grid("Petec peste colțul ros", 7, 7, mending, patch)
    thickness(repair, .002)
    for j in range(6):
        v = (j + .5) / 6
        cord("Fir vizibil de cârpeală", [mending(.12, v, .0012), mending(.23, v + .03, .0012)],
             .0013, thread)
        cord("Fir vizibil de cârpeală", [mending(.82, v, .0012), mending(.94, v + .03, .0012)],
             .0013, thread)


def export(filename):
    by_material = {}
    for obj in bpy.context.scene.objects:
        by_material.setdefault(obj.data.materials[0], []).append(obj)
    for mat, objects in by_material.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        objects[0].name = mat.name
    bpy.ops.export_scene.gltf(filepath=str(HERE / filename), export_format="GLB",
                              export_yup=True, export_animations=False, export_skins=False,
                              export_cameras=False, export_lights=False)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    heads = [bounds_for_head(Path(path)) for path in sys.argv[1:]]
    if not heads:
        raise SystemExit(__doc__)
    groom(heads)
    export("carare.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    waistcoat()
    export("vesta.glb")


if __name__ == "__main__":
    main()
