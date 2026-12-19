"""Generate the rigid fighter heads with Blender 4.5's Python module.

Run python art/heads.py from the checkout with bpy 4.5 installed.
Dimensions and positions below are in Godot local metres, +X forward and
+Z toward the camera. The fighter rig supplies the beast's reflection.
"""

import argparse
from math import cos, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parents[1] / "godot" / "art"


def paint(name, rgb, roughness=.8, metal=0, glow=0):
    def linear(channel):
        return channel / 12.92 if channel < .04045 else ((channel + .055) / 1.055) ** 2.4

    color = tuple(linear(int(rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1,)
    material = bpy.data.materials.new(name)
    material.diffuse_color = color
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Emission Color"].default_value = color
    shader.inputs["Emission Strength"].default_value = glow
    return material


class Head:
    def __init__(self, palette):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.palette = {key: paint(name, *spec) for key, name, *spec in palette}

    def add(self, vertices, faces, colors):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(offset + i for i in face) for face in faces)
        self.colors.extend(colors)

    def loft(self, rings, color, accents=None):
        """Close a stack of perimeter loops. A one-vertex loop forms a tip."""
        vertices, faces, colors = [], [], []
        accents = accents or {}
        previous = None
        for row, ring in enumerate(rings):
            current = list(range(len(vertices), len(vertices) + len(ring)))
            vertices.extend(ring)
            if previous is None:
                if len(current) > 1:
                    faces.append(tuple(reversed(current)))
                    colors.append(color)
            else:
                count = max(len(previous), len(current))
                for i in range(count):
                    j = (i + 1) % count
                    if len(previous) == 1:
                        face = (previous[0], current[j], current[i])
                    elif len(current) == 1:
                        face = (previous[i], previous[j], current[0])
                    else:
                        face = (previous[i], previous[j], current[j], current[i])
                    faces.append(face)
                    colors.append(accents.get((row - 1, i), color))
            previous = current
        if len(current) > 1:
            faces.append(tuple(current))
            colors.append(color)
        self.add(vertices, faces, colors)

    def revolve(self, levels, color, count=12, accents=None, phase=0):
        rings = [
            [(x + rx * cos(angle), y, rz * sin(angle))
             for angle in (phase + tau * i / count for i in range(count))]
            for x, y, rx, rz in levels
        ]
        self.loft(rings, color, accents)

    def sweep(self, sections, color, count=6, accents=None):
        """Sweep an oval along a curved spine. The two radii are across and along Z."""
        points = [Vector(center) for center, _, _ in sections]
        rings = []
        for i, (center, width, depth) in enumerate(sections):
            if width == depth == 0:
                rings.append([center])
                continue
            axis = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            across = axis.cross(Vector((0, 0, 1))).normalized()
            along = across.cross(axis).normalized()
            rings.append([
                points[i] + across * (width * cos(angle)) + along * (depth * sin(angle))
                for angle in (tau * j / count for j in range(count))
            ])
        self.loft(rings, color, accents)

    def relief(self, outline, ridge, color, side=1, highlights=None):
        """Make a raised, closed polygon on one side of the head."""
        count = len(outline)
        back = tuple(sum(p[axis] for p in outline) / count for axis in range(3))
        points = [*outline, ridge, (back[0], back[1], back[2] - .009)]
        vertices = [(x, y, side * z) for x, y, z in points]
        faces = [(i, (i + 1) % count, count) for i in range(count)]
        faces.extend(((i + 1) % count, i, count + 1) for i in range(count))
        colors = [(highlights or {}).get(i, color) for i in range(count)] + [color] * count
        self.add(vertices, faces, colors)

    def mesh(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        slots = {key: i for i, key in enumerate(self.palette)}
        for material in self.palette.values():
            mesh.materials.append(material)
        for polygon, color in zip(mesh.polygons, self.colors, strict=True):
            polygon.material_index = slots[color]
        editable = bmesh.new()
        editable.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(editable, faces=list(editable.faces))
        editable.to_mesh(mesh)
        editable.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def line(head, points, width, color):
    head.sweep([(point, width, width) for point in points], color, 4)


class Portrait(Head):
    def __init__(self):
        super().__init__([
            ("skin", "Copper skin", "c58657", .96),
            ("shadow", "Russet face planes", "a35f48", .98),
            ("hair", "Black walnut hair", "302129", .96),
            ("lock", "Chestnut hair planes", "613730", .94),
            ("fur", "Black sheepskin", "292530", 1),
            ("red", "Crimson hat ribbon", "ae233c", .94),
            ("gold", "Golden embroidery", "e9ad52", .92),
            ("plume", "Ochre feather", "b67c44", .96),
            ("ivory", "Feather highlights", "f7d88e", .95),
            ("white", "Ivory sclera", "d8bda9", .44),
            ("iris", "Hazel irises", "8b6038", .38),
            ("ink", "Pupils and creases", "1d1620", .48),
            ("spark", "Corneal glints", "fff0da", .35, 0, .12),
        ])
        self.tint = {}
        self.targets = {}

    def vertex(self, point, tint=(1, 1, 1)):
        i = len(self.vertices)
        self.vertices.append(point)
        self.tint[i] = tint
        return i

    def surface(self, face, color):
        self.faces.append(tuple(face))
        self.colors.append(color)

    def mesh(self, name):
        obj = super().mesh(name)
        mesh = obj.data
        paint_layer = mesh.color_attributes.new(name="Scumble", type="FLOAT_COLOR", domain="POINT")
        for i, datum in enumerate(paint_layer.data):
            datum.color = (*self.tint.get(i, (1, 1, 1)), 1)
        uv = mesh.uv_layers.new(name="Surface")
        for polygon in mesh.polygons:
            polygon.use_smooth = self.colors[polygon.index] not in ("gold", "plume", "ivory")
            for i in polygon.loop_indices:
                co = mesh.vertices[mesh.loops[i].vertex_index].co
                uv.uv[i].vector = (co.x + co.y, co.z)
        if self.targets:
            obj.shape_key_add(name="Basis")
        for name, points in self.targets.items():
            shape = obj.shape_key_add(name=name)
            for i, (x, y, z) in points.items():
                shape.data[i].co = (x, -z, y)
        return obj


def zmeu():
    head = Head([
        ("skin", "Emerald scales", "368669"),
        ("light", "Jade scale planes", "64ab80"),
        ("shade", "Deep malachite", "22564f"),
        ("jaw", "Pale belly scales", "91ae77"),
        ("blue", "Blue-black patinated brass", "283e49", .66, .35),
        ("bronze", "Hammered antique brass", "8e6035", .63, .48),
        ("gold", "Worn brass edges", "dba354", .49, .43),
        ("dark", "Recesses and eye pupils", "201c29"),
        ("bone", "Aged horn and tusk", "cba16a"),
        ("ivory", "Polished ivory", "ffdfa4"),
        ("fire", "Burning orange iris", "ff5619", .44, 0, 1.15),
        ("glint", "Hot yellow eye glint", "ffdb69", .36, 0, 1.7),
    ])
    head.revolve([
        (.021, -.195, .087, .088), (.049, -.162, .140, .113),
        (.057, -.115, .151, .126), (.045, -.074, .161, .137),
        (-.014, -.024, .176, .164), (-.031, .022, .176, .155),
        (-.042, .102, .166, .145), (-.043, .168, .122, .124),
    ], "skin", accents={(row, i): "shade" for row in range(1, 6) for i in (4, 5, 6, 7, 8)})
    head.revolve([
        (.085, -.107, .118, .096), (.107, -.091, .124, .106),
        (.1024, -.053, .133, .107), (.080, -.019, .125, .106),
        (.071, .010, .090, .113),
    ], "skin", accents={(1, i): "light" for i in (0, 1, 2, 9, 10, 11)})

    head.revolve([
        (-.016, .055, .192, .173), (-.028, .094, .211, .194),
        (-.042, .144, .196, .178), (-.056, .190, .163, .151),
        (-.069, .227, .121, .106), (-.073, .246, .068, .069),
        (-.077, .251, .024, .026),
    ], "blue", 16, {(row, i): "bronze" for row in range(6) for i in (0, 1, 15)})
    head.revolve([
        (0, .057, .216, .213), (-.003, .064, .213, .216),
        (-.007, .084, .205, .209), (-.010, .092, .203, .203),
    ], "bronze", 16, {(0, i): "gold" for i in range(16)})
    head.revolve([(-.006, .081, .207, .211), (-.008, .089, .205, .208),
                  (-.011, .095, .200, .203)], "gold", 16)

    for side in (-1, 1):
        def patch(outline, ridge, color, highlights=None):
            head.relief(outline, ridge, color, side, highlights)

        def etch(points, width, color):
            line(head, [(x, y, side * z) for x, y, z in points], width, color)

        # A square reptilian muzzle, jaw hinge, overlapping cheek scales and nostril.
        patch([(.224, -.089, .054), (.180, -.100, .093), (.095, -.076, .136),
               (.009, -.084, .145), (.047, -.145, .109), (.135, -.159, .097),
               (.204, -.132, .068)], (.144, -.124, .117), "jaw", {1: "skin", 2: "skin"})
        patch([(.223, -.088, .067), (.183, -.091, .098), (.113, -.080, .125),
               (.071, -.070, .139), (.058, -.085, .140), (.114, -.097, .127),
               (.187, -.110, .098), (.221, -.103, .070)], (.151, -.097, .124), "dark")
        patch([(.215, -.039, .071), (.167, -.016, .111), (.145, -.040, .137),
               (.191, -.070, .107), (.227, -.067, .055)], (.206, -.052, .110),
              "skin", {0: "light", 2: "shade", 3: "shade"})
        patch([(.224, -.047, .082), (.208, -.042, .105), (.190, -.047, .115),
               (.209, -.060, .107)], (.210, -.049, .113), "dark")
        for x, y, z in [(.143, -.046, .142), (.110, -.051, .154), (.080, -.066, .157),
                        (.060, -.030, .163), (.104, -.111, .126), (.074, -.126, .123)]:
            patch([(x + .024, y + .002, z - .008), (x + .004, y + .016, z - .006),
                   (x - .018, y + .001, z - .009), (x - .007, y - .018, z - .009)],
                  (x, y - .001, z + .004), "skin", {0: "light", 1: "light", 2: "shade"})

        # Socket and luminous iris project out of the side plane for the duel camera.
        patch([(.184, .024, .095), (.135, .035, .123), (.076, .025, .154),
               (.083, -.003, .157), (.130, -.018, .139), (.160, -.009, .116)],
              (.132, .005, .153), "shade", {2: "light"})
        patch([(.175, .016, .112), (.126, .029, .148), (.087, .019, .162),
               (.108, -.004, .163), (.152, -.009, .142)], (.135, .009, .163), "dark")
        patch([(.169, .014, .124), (.128, .023, .158), (.101, .014, .167),
               (.124, -.003, .163), (.149, -.004, .149)], (.134, .011, .166),
              "fire", {0: "glint"})
        patch([(.149, .019, .159), (.144, .020, .165), (.129, -.002, .167),
               (.135, -.002, .163)], (.140, .010, .168), "dark")
        patch([(.136, .015, .167), (.130, .019, .168), (.122, .015, .171),
               (.130, .010, .171)], (.129, .014, .173), "glint")
        patch([(.185, .015, .099), (.151, .046, .123), (.082, .041, .156),
               (.065, .027, .159), (.122, .027, .153)], (.141, .034, .155),
              "skin", {0: "light", 1: "light", 3: "shade"})

        for x, y, z, width, height in [(.158, -.093, .103, .016, .051),
                                      (.112, -.091, .128, .012, .032)]:
            head.sweep([((x, y, side * z), width, width * .8),
                        ((x + .013, y - height, side * (z + .006)), 0, 0)], "ivory", 5)
        head.sweep([
            ((.176, -.139, side * .096), .027, .021),
            ((.205, -.099, side * .110), .019, .015),
            ((.226, -.043, side * .095), 0, 0),
        ], "ivory", 7, {(0, 3): "bone", (0, 4): "bone"})

        # Rear cheek plate with recessed scrollwork and rolled brass edges.
        outline = [(-.194, .092, .122), (-.109, .114, .176), (-.048, .073, .193),
                   (-.063, .004, .182), (-.104, -.092, .138), (-.175, -.040, .120)]
        patch(outline, (-.116, .032, .194), "bronze", {0: "gold", 2: "gold", 4: "blue"})
        patch([(-.168, .085, .147), (-.106, .094, .181), (-.065, .066, .196),
               (-.078, .014, .187), (-.113, -.064, .155), (-.154, -.026, .146)],
              (-.113, .034, .196), "blue")
        scroll = [(-.120, -.046, .167), (-.104, -.010, .187), (-.096, .022, .199),
                  (-.077, .047, .198), (-.093, .067, .195), (-.123, .053, .194),
                  (-.133, .031, .190), (-.113, .025, .197), (-.108, .042, .201)]
        etch(scroll, .005, "dark")
        etch([(x, y + .004, z + .004) for x, y, z in scroll], .0024, "gold")
        for x, y, z in [(-.075, .068, .196), (-.120, .079, .188), (-.108, -.064, .154),
                        (.027, .076, .215), (.079, .076, .205), (.127, .076, .178)]:
            patch([(x + .008, y, z), (x, y + .008, z), (x - .008, y, z),
                   (x, y - .008, z)], (x, y, z + .010), "gold", {1: "ivory"})

        # Horn collars and close-set flutes at the root, opening into pale tips.
        head.sweep([
            ((-.056, .152, side * .127), .090, .074),
            ((-.082, .182, side * .150), .093, .078),
            ((-.104, .208, side * .167), .085, .073),
        ], "bronze", 10, {(0, i): "gold" for i in range(10)})
        sections = [
            ((-.087, .185, side * .151), .083, .071),
            ((-.119, .216, side * .176), .083, .068),
            ((-.153, .250, side * .205), .075, .063),
            ((-.185, .290, side * .230), .064, .052),
            ((-.217, .331, side * .249), .050, .043),
            ((-.208, .373, side * .265), .036, .029),
            ((-.188, .424, side * .277), .022, .016),
            ((-.174, .465, side * .286), .012, .009),
            ((-.170, .515, side * .290), 0, 0),
        ]
        tones = {(row, i): ("bronze" if row == 0 else "bone")
                 for row in range(6) for i in range(10)
                 if row < 2 or (row < 4 and i not in (2, 3, 5)) or (row < 6 and i in (1, 6, 8))}
        head.sweep(sections, "ivory", 10, tones)
        for i in range(3):
            center, width, depth = sections[i + 1]
            point = Vector(center)
            direction = (Vector(sections[i + 2][0]) - Vector(sections[i][0])).normalized()
            head.sweep([
                (point - .004 * direction, width * 1.014, depth * 1.014),
                (point, width * 1.026, depth * 1.026),
                (point + .004 * direction, width * .996, depth * .996),
            ], "bone" if i else "gold", 10)

        # Raised stamped chevrons across the temple above the brim.
        for theta in (.36, .64, .92):
            points = []
            for offset, rise in [(-.083, 0), (0, .019), (.083, 0)]:
                angle = theta + offset
                points.append((-.033 + (.207 - .29 * rise) * cos(angle),
                               .113 + rise, (.192 - .30 * rise) * sin(angle)))
            etch(points, .004, "gold")

    head.sweep([
        ((.155, .170, 0), .024, .040), ((.179, .113, 0), .026, .045),
        ((.211, .064, 0), .016, .030), ((.197, .013, 0), 0, 0),
    ], "bronze", 8, {(row, i): "gold" for row in range(3) for i in (3, 4, 5)})
    return head


def export(name, build, output, modules=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = [part.mesh(label) for label, part in build().items()] if modules else [build().mesh(name)]
    obj = objects[0]
    if name.lower() == 'zmeu':
        for vertex in obj.data.vertices:
            vertex.co.x *= -1
        obj.data.flip_normals()
        obj.scale.x = -1
    bpy.context.view_layer.objects.active = obj
    for item in objects:
        item.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(output / f"{name.lower()}.glb"),
        export_format="GLB",
        export_yup=True,
        export_vertex_color="MATERIAL" if name == "Zmeu" else "ACTIVE",
        export_try_sparse_sk=name != "Zmeu",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
        use_selection=True,
    )


if __name__ == "__main__":
    if bpy.app.version[:2] != (4, 5):
        raise SystemExit("Run with Blender 4.5's Python module")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    parser.add_argument("--hero-only", action="store_true")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    from atelier.hero import sculpt

    export("Voinic", lambda: sculpt.voinic(Portrait), args.out)
    modules = args.out / "atelier" / "hero"
    modules.mkdir(parents=True, exist_ok=True)
    export("TomaGroom", lambda: sculpt.alternatives(Portrait), modules, modules=True)
    if not args.hero_only:
        export("Zmeu", zmeu, args.out)
