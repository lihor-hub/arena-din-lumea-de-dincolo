"""Rebuild Copper residents' props with Blender 4.5 / bpy.

Use the Blender Python executable to run this file. Dimensions are Godot
metres, +Y up, +Z forward. Each prop's origin sits at the primary hand grip.
"""
from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector


DEST = Path(__file__).resolve().parents[3] / "godot/regions/copper/people/models"
COLORS = {
    "Ash": ("987444", 0.0, 0.84),
    "Waterlogged oak": ("634e41", 0.0, 0.83),
    "Forged iron": ("4e5559", 0.51, 0.62),
    "Old copper": ("a46845", 0.59, 0.54),
    "Worn copper": ("d69760", 0.56, 0.47),
    "Verdigris": ("52786a", 0.32, 0.72),
    "Hemp": ("baa27a", 0.0, 0.92),
    "Ink": ("473935", 0.0, 0.83),
    "Glaze": ("699688", 0.13, 0.46),
    "Unglazed clay": ("ae775c", 0.0, 0.84),
    "Leather": ("885b4f", 0.0, 0.90),
    "Paper": ("dfcfac", 0.0, 0.92),
}


def xyz(point):
    x, y, z = point
    return Vector((x, -z, y))


def paint(obj, name):
    mat = bpy.data.materials.get(name)
    if mat is None:
        rgb, metal, roughness = COLORS[name]
        channels = (int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
        linear = tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
                       for c in channels)
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.diffuse_color = (*linear, 1)
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Metallic"].default_value = metal
        shader.inputs["Roughness"].default_value = roughness
    obj.data.materials.append(mat)


def block(at, dimensions, color, bevel=.002):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz(at))
    obj = bpy.context.object
    obj.scale = xyz(dimensions)
    obj.scale.y *= -1
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    rim = obj.modifiers.new("Soft edges", "BEVEL")
    rim.width = bevel
    rim.segments = 2
    bpy.ops.object.modifier_apply(modifier=rim.name)
    normals = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)
    paint(obj, color)


def rod(start, finish, radius, color, tip=None, sides=10):
    a, b = xyz(start), xyz(finish)
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius, radius2=radius if tip is None else tip,
        depth=(b - a).length, location=(a + b) / 2,
    )
    obj = bpy.context.object
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    paint(obj, color)


def tally():
    block((-.099, -.012, 0), (.284, .067, .024), "Waterlogged oak", .006)
    block((-.095, -.012, .012), (.241, .045, .009), "Old copper")
    for i, count in enumerate((3, 4, 2)):
        for mark in range(count):
            x = -.207 + i * .065 + mark * .011
            rod((x, -.020, .018), (x + .007, .001, .018), .0018, "Ink", sides=5)
    for x in (-.20, .008):
        rod((x, -.012, .015), (x, -.012, .020), .0045, "Worn copper")
    block((-.157, -.012, -.012), (.079, .062, .008), "Verdigris")


def tongs():
    for side in (-1, 1):
        start = (side * .020, 0, -.106)
        joint = (side * .010, 0, .142)
        jaw = (side * .041, 0, .249)
        rod(start, joint, .009, "Forged iron")
        rod(joint, jaw, .010, "Forged iron")
        rod(jaw, (side * .019, -.004, .299), .010, "Forged iron", tip=.005)
        rod((side * .014, 0, -.041), (side * .019, 0, .044), .011, "Leather")
    rod((0, -.016, .142), (0, .015, .142), .015, "Worn copper")


def gauge():
    block((-.074, -.010, .004), (.203, .071, .024), "Forged iron", .004)
    block((-.081, .016, .018), (.185, .025, .014), "Verdigris")
    block((-.150, -.035, .030), (.025, .105, .043), "Worn copper")
    block((-.045, -.035, .025), (.021, .100, .033), "Old copper")
    for i in range(7):
        x = -.132 + .016 * i
        rod((x, -.010, .018), (x, -.026 if i % 2 == 0 else -.019, .018),
            .0016, "Worn copper", sides=5)
    rod((-.100, .018, .014), (-.100, .048, .014), .011, "Old copper")


def shuttle():
    for side in (-1, 1):
        corner = (.015, 0, side * .025)
        rod(corner, (-.196, 0, side * .023), .010, "Ash")
        rod(corner, (.059, 0, 0), .010, "Ash", tip=.003)
        rod((-.196, 0, side * .023), (-.242, 0, 0), .010, "Ash", tip=.003)
    rod((-.184, 0, 0), (-.012, 0, 0), .005, "Waterlogged oak")
    for i in range(10):
        x = -.169 + .013 * i
        rod((x, 0, 0), (x + .012, 0, 0), .017 + .003 * (i % 2), "Hemp", sides=12)


def hook():
    rod((0, 0, -.078), (0, 0, .081), .021, "Ash", tip=.016)
    for z in (-.049, -.021, .007, .035, .064):
        rod((0, 0, z), (0, 0, z + .008), .021, "Leather")
    rod((0, 0, .073), (0, 0, .181), .011, "Forged iron")
    rod((0, 0, .181), (.018, -.003, .216), .010, "Forged iron")
    rod((.018, -.003, .216), (.050, -.008, .222), .010, "Forged iron")
    rod((.050, -.008, .222), (.065, -.011, .190), .010, "Forged iron", tip=.002)


def cup():
    radius = [(.0, .027), (.010, .035), (.053, .051), (.090, .055)]
    profile = radius + [(y, r - .004) for y, r in reversed(radius[1:])]
    # Vessel wall and return lip share vertices. Leave the mouth open.
    sides = 18
    vertices = [xyz((r * cos(tau * i / sides) - .069, y - .070,
                     r * sin(tau * i / sides) + .014))
                for y, r in profile for i in range(sides)]
    faces = [(ring * sides + i, (ring + 1) * sides + i,
              (ring + 1) * sides + (i + 1) % sides, ring * sides + (i + 1) % sides)
             for ring in range(len(profile) - 1) for i in range(sides)]
    faces.extend([tuple(range(sides)),
                  tuple(reversed(range((len(profile) - 1) * sides, len(profile) * sides)))])
    mesh = bpy.data.meshes.new("Wheel-thrown cup")
    mesh.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    paint(obj, "Unglazed clay")
    paint(obj, "Glaze")
    for face in mesh.polygons:
        face.material_index = int(face.index >= sides)
    rod((-.032, -.047, .015), (0, -.041, .004), .009, "Glaze")
    rod((0, -.041, .004), (0, -.007, 0), .009, "Glaze")
    rod((0, -.007, 0), (-.023, .004, .010), .009, "Glaze")


def papers():
    block((-.086, -.017, .011), (.195, .226, .021), "Paper")
    block((-.093, -.018, .017), (.192, .211, .011), "Paper")
    block((-.084, -.015, -.004), (.203, .231, .014), "Leather", .006)
    for x in (-.149, -.041):
        block((x, -.013, .010), (.011, .240, .037), "Hemp")
    block((-.109, .022, .026), (.083, .006, .004), "Ink", .001)
    block((-.104, .003, .026), (.064, .004, .004), "Ink", .001)


def coin():
    rod((0, 0, -.009), (0, 0, .011), .034, "Old copper", sides=18)
    rod((0, 0, .011), (0, 0, .013), .029, "Verdigris", sides=18)
    for x, y in ((0, -.011), (.011, .002), (-.011, .002), (0, .014)):
        rod((x, y - .005, .012), (x, y + .003, .015), .006, "Worn copper", sides=6)


def export(build):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    build()
    meshes = list(bpy.context.scene.objects)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.context.object.name = build.__name__.title()
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / f"{build.__name__}.glb"), export_format="GLB",
        export_animations=False, export_lights=False, export_cameras=False,
    )


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for prop in (tally, tongs, gauge, shuttle, hook, cup, papers, coin):
        export(prop)
