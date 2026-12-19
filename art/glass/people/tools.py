"""Build the articulated Glass cast props. Run with Blender 4.5 / bpy.

Coordinates are Godot metres, +Y up, +Z forward. Scene origins are the
right-hand grips. The actor owns the palm markers and pose.
"""
from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parents[3] / "godot/regions/glass/people/models"
COLORS = {
    "ash": ("8b6a51", .0, .86),
    "blackwood": ("433530", .0, .84),
    "iron": ("5f635f", .58, .63),
    "brass": ("b78a54", .57, .51),
    "silver": ("a4c4ca", .49, .24),
    "cloth": ("d6cdad", .0, .91),
    "red wool": ("8d4845", .0, .88),
    "wax": ("514244", .0, .78),
    "paper": ("d9c39b", .0, .93),
    "ink": ("6b533e", .0, .9),
    "hemp": ("b19972", .0, .92),
    "indigo": ("526d75", .0, .88),
}


def xyz(point):
    x, y, z = point
    return Vector((x, -z, y))


def paint(obj, finish):
    material = bpy.data.materials.get(finish)
    if material is None:
        rgb, metallic, roughness = COLORS[finish]
        channels = [int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        rgb_linear = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
                      for c in channels]
        material = bpy.data.materials.new(finish)
        material.use_nodes = True
        material.diffuse_color = (*rgb_linear, 1)
        shader = material.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = material.diffuse_color
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Roughness"].default_value = roughness
    obj.data.materials.append(material)


def block(at, dimensions, finish, bevel=.002):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz(at))
    obj = bpy.context.object
    x, y, z = dimensions
    obj.scale = (x, z, y)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    rim = obj.modifiers.new("Rounded edges", "BEVEL")
    rim.width = bevel
    rim.segments = 2
    bpy.ops.object.modifier_apply(modifier=rim.name)
    normals = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)
    paint(obj, finish)


def rod(start, finish, radius, material, tip=None, sides=12):
    a, b = xyz(start), xyz(finish)
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius, radius2=radius if tip is None else tip,
        depth=(b - a).length, location=(a + b) / 2,
    )
    obj = bpy.context.object
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    paint(obj, material)


def loop(center, axes, radii, width, finish, steps=20):
    mid = Vector(center)
    a, b = map(Vector, axes)
    points = [mid + a * radii[0] * cos(i * tau / steps)
              + b * radii[1] * sin(i * tau / steps) for i in range(steps)]
    for i, point in enumerate(points):
        rod(point, points[(i + 1) % steps], width, finish, sides=6)


def sighting_mirror():
    rod((0, -.043, 0), (0, .115, 0), .017, "ash", tip=.011)
    rod((0, -.015, 0), (0, .006, 0), .019, "red wool")
    rod((0, .187, -.014), (0, .187, .010), .094, "blackwood", sides=24)
    rod((0, .187, .009), (0, .187, .014), .091, "brass", sides=24)
    rod((0, .187, .013), (0, .187, .018), .082, "silver", sides=24)
    for x, y in ((-.074, .146), (.074, .146), (0, .272)):
        rod((x, y, .017), (x, y, .021), .005, "iron", sides=8)


def bandage():
    for index in range(4):
        block((-.090, -.014, index * .009 - .012),
              (.240 - index * .008, .076, .012), "cloth", .004)
    for x in (-.116, -.034):
        block((x, -.014, .004), (.013, .081, .045), "indigo", .003)
    for i in range(5):
        rod((-.18 + i * .016, -.048, .025), (-.174 + i * .016, -.043, .025),
            .0013, "red wool", sides=5)


def wedge():
    rod((0, -.065, 0), (0, .153, 0), .019, "ash", tip=.015)
    rod((0, -.008, 0), (0, .018, 0), .021, "hemp")
    block((0, .12, 0), (.052, .092, .042), "iron", .004)
    rod((0, .153, 0), (0, .263, 0), .030, "iron", tip=.004, sides=4)
    for y in (.077, .096, .115):
        block((0, y, .021), (.036, .004, .003), "blackwood", .001)


def plumb():
    rod((0, -.048, 0), (0, .104, 0), .018, "ash", tip=.017)
    for y in (-.03, .04, .09):
        rod((0, y, 0), (0, y + .009, 0), .021, "brass")
    for x in (-.021, .021):
        rod((x, -.042, 0), (x, -.175, 0), .003, "hemp", sides=6)
    rod((0, -.18, 0), (0, -.153, 0), .031, "brass", tip=.009)
    rod((0, -.234, 0), (0, -.18, 0), .003, "iron", tip=.031, sides=8)


def tablet():
    block((-.097, .019, 0), (.245, .148, .023), "blackwood", .007)
    block((-.097, .019, .011), (.214, .116, .008), "wax", .004)
    for x, width in ((-.176, .092), (-.147, .117), (-.164, .075)):
        y = .04 - (x + .176)
        rod((x, y, .016), (x + width, y + .004, .016), .002, "paper", sides=5)
    rod((-.203, -.050, .010), (-.045, -.053, .010), .007, "brass", tip=.003)


def folio():
    block((-.097, .020, 0), (.247, .175, .025), "indigo", .005)
    for i in range(3):
        block((-.098 + i * .007, .019, .014 + i * .006),
              (.226 - i * .009, .155, .006), "paper", .002)
    for y in (.048, .028, .009):
        rod((-.184, y, .033), (-.070, y + .002, .033), .0015, "ink", sides=5)
    block((-.042, .020, .031), (.015, .179, .009), "red wool")


def hinge():
    for x in (-.042, .042):
        block((x, .055, 0), (.072, .164, .013), "iron", .006)
        for y in (.013, .106):
            rod((x, y, .007), (x, y, .013), .007, "brass", sides=8)
    for y in (-.004, .052, .108):
        rod((0, y, 0), (0, y + .043, 0), .014, "blackwood")
    rod((0, -.035, 0), (0, .158, 0), .008, "iron")
    loop((0, .177, 0), ((1, 0, 0), (0, 1, 0)), (.018, .020), .004, "brass", 14)


def toll_coin():
    rod((0, .012, -.006), (0, .012, .008), .037, "brass", sides=20)
    loop((0, .012, .008), ((1, 0, 0), (0, 1, 0)), (.028, .028), .002, "iron", 16)
    for x in (-.014, 0, .014):
        rod((x - .005, .006, .010), (x, .020, .010), .0026, "blackwood", sides=5)


def rescue_rope():
    for z in (-.023, 0, .023):
        loop((0, -.100, z), ((1, 0, 0), (0, 1, 0)), (.084, .118), .012, "hemp", 18)
    for y in (.017, .011, .005):
        rod((0, y, -.033), (0, y - .007, .035), .014, "red wool", sides=8)
    rod((.072, -.043, .020), (.076, -.119, .038), .012, "hemp")
    rod((.076, -.119, .038), (.051, -.185, .052), .012, "hemp")


def export(shape):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    shape()
    # Export a single mesh with a few opaque material surfaces for WebGL.
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.object.name = shape.__name__
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / f"{shape.__name__}.glb"), export_format="GLB",
        export_animations=False, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for tool in (sighting_mirror, bandage, wedge, plumb, tablet, folio, hinge, toll_coin, rescue_rope):
        export(tool)
