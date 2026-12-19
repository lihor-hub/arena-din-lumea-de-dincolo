"""Generate the court residents' handheld meshes with Blender 4.5 / bpy.

Run from any directory with the project's Blender Python. Geometry is authored
in Godot metres (+Y up, +Z forward), around a shared hand grip at the origin.
"""
from pathlib import Path
import math

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parents[3] / "godot/regions/court/people/models"

COLORS = {
    "walnut": ("63432d", 0.0, 0.86),
    "cut_wood": ("a47445", 0.0, 0.80),
    "iron": ("414347", 0.55, 0.63),
    "brass": ("b78c48", 0.53, 0.47),
    "copper": ("92553a", 0.58, 0.55),
    "verdigris": ("477466", 0.27, 0.71),
    "linen": ("d8c3a0", 0.0, 0.94),
    "paper": ("e5d1a4", 0.0, 0.91),
    "ink": ("4d392f", 0.0, 0.87),
    "suede": ("76483d", 0.0, 0.92),
    "red_wax": ("843433", 0.0, 0.68),
    "dark_wax": ("413638", 0.0, 0.67),
    "bread": ("aa6d39", 0.0, 0.87),
}


def position(point):
    x, y, z = point
    return Vector((x, -z, y))


def material(name):
    existing = bpy.data.materials.get(name)
    if existing is not None:
        return existing
    rgb, metal, roughness = COLORS[name]
    values = [int(rgb[i:i+2], 16) / 255 for i in (0, 2, 4)]
    linear = tuple(value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055)**2.4
                   for value in values)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (*linear, 1)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = roughness
    return mat


def finish(name, color, bevel=0):
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material(color))
    if bevel:
        rim = ob.modifiers.new("Worn edges", "BEVEL")
        rim.width = bevel
        rim.segments = 2
        bpy.ops.object.modifier_apply(modifier=rim.name)
        normals = ob.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=normals.name)
    return ob


def box(name, at, size, color, bevel=0.003):
    bpy.ops.mesh.primitive_cube_add(size=1, location=position(at))
    ob = bpy.context.object
    ob.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(name, color, bevel)


def shaft(name, a, b, radius, color, sides=10, tip=None):
    a, b = position(a), position(b)
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius, radius2=radius if tip is None else tip,
        depth=(b-a).length, location=(a+b)*0.5,
    )
    ob = bpy.context.object
    ob.rotation_euler = (b-a).to_track_quat("Z", "Y").to_euler()
    return finish(name, color)


def oval(name, at, size, color):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.5,
                                         location=position(at))
    bpy.context.object.scale = (size[0], size[2], size[1])
    return finish(name, color)


def seal():
    shaft("Carved grip", (0, -.048, 0), (0, .051, 0), .017, "walnut", tip=.024)
    shaft("Bronze seal die", (0, -.064, 0), (0, -.043, 0), .034, "brass", sides=12)
    box("Guarded gate cut into die", (0, -.065, 0), (.024, .003, .022), "ink", .0003)
    for x in (-.011, .011):
        box("Engraved gate tower", (x, -.067, .002), (.005, .002, .022), "copper", .0004)


def coin():
    shaft("Pierced dragon coin", (0, -.041, .005), (0, -.041, .018), .031, "copper", sides=14)
    shaft("Worn rim", (0, -.041, .018), (0, -.041, .022), .028, "brass", sides=14)
    for i, (x, y) in enumerate([(0, -.047), (-.009, -.036), (.009, -.036), (0, -.025)]):
        oval("Overlapping scale", (x, y, .025), (.016, .009, .006),
             "verdigris" if i % 2 else "copper")
    oval("Blackened cord", (.016, -.019, .012), (.012, .032, .01), "ink")


def folio():
    box("Stitched leather spine", (.027, -.015, .034), (.028, .21, .044), "suede")
    box("Cropped sheets", (.103, -.014, .036), (.136, .191, .030), "paper")
    for z in (.016, .055):
        box("Folio cover", (.10, -.014, z), (.167, .211, .011), "suede")
    box("Wrapped linen tie", (.10, -.012, .039), (.17, .013, .050), "linen", .002)
    oval("Loose tie knot", (.09, -.013, .066), (.025, .02, .014), "linen")
    for y in (-.082, -.059, .019, .042, .064):
        box("Spine stitch", (.021, y, .056), (.024, .004, .006), "brass", .001)


def keys():
    shaft("Leather loop", (-.028, .025, 0), (.028, .025, 0), .010, "suede")
    for x, length, color in [(-.036, .107, "iron"), (.004, .138, "brass"), (.035, .093, "iron")]:
        oval("Forged bow", (x, -.008, .015), (.032, .04, .017), color)
        shaft("Key shank", (x, -.013, .015), (x, -length, .015), .006, color)
        box("Ward tooth", (x+.011, -length+.013, .015), (.025, .015, .013), color, .001)


def tablet():
    box("Beech wax tablet", (.067, -.028, .028), (.167, .213, .026), "cut_wood")
    box("Smooth dark wax", (.076, -.029, .042), (.131, .175, .007), "dark_wax", .002)
    for x, count in ((.034, 3), (.063, 4), (.089, 2), (.113, 3)):
        for i in range(count):
            shaft("Tally on wax", (x+.003*i, .016-i*.025, .047),
                  (x+.006+.003*i, .024-i*.025, .047), .0015, "linen", sides=4)
    shaft("Bone stylus", (-.012, -.115, .052), (.003, .070, .052), .007, "linen", tip=.002)


def dressings():
    for x, y, z, radius in ((0, -.033, .055, .029), (.060, -.058, .042, .029), (.024, -.088, .076, .028)):
        shaft("Rolled bandage", (x-.046, y, z), (x+.046, y, z), radius, "linen", sides=14)
        shaft("Unbleached bandage roll core", (x+.043, y, z), (x+.047, y, z), .008, "cut_wood")
    box("Bundle cord", (.027, -.054, .081), (.013, .119, .017), "suede", .002)
    oval("Knot", (.027, -.029, .097), (.023, .017, .016), "suede")


def loaves():
    shaft("Willow handle", (-.047, .01, 0), (.047, .01, 0), .01, "cut_wood")
    for x in (-.050, .050):
        shaft("Basket shoulder", (x, .010, 0), (x*1.6, -.074, .063), .01, "cut_wood")
    shaft("Wicker bowl", (0, -.156, .063), (0, -.081, .063), .064, "cut_wood", sides=12, tip=.098)
    for i in range(3):
        y = -.145 + i*.027
        r = .073 + i*.012
        shaft("Willow weave", (0, y, .063), (0, y+.008, .063), r, "walnut", sides=12)
    for x, z in ((-.041, .049), (.032, .088), (.005, .030)):
        oval("Small rye loaf", (x, -.071, z), (.078, .058, .073), "bread")
        for i in range(2):
            box("Knife slash in dough", (x-.012+i*.024, -.044, z), (.004, .003, .026), "linen", .001)


def awl():
    shaft("Ash handle", (0, -.072, 0), (0, .021, 0), .023, "walnut", sides=12, tip=.016)
    shaft("Ferrule", (0, .018, 0), (0, .032, 0), .017, "brass")
    shaft("Awl", (0, .031, 0), (0, .092, 0), .008, "iron", tip=.001)
    for y in (-.062, -.055, -.048):
        shaft("Carved handle ring", (0, y, 0), (0, y+.002, 0), .024, "cut_wood")


def tally():
    box("Split tally stick", (0, -.042, .009), (.044, .246, .025), "cut_wood")
    for start in [-.127, -.044, .038]:
        for i in range(3):
            y = start+i*.017
            shaft("Charcoal in notch", (-.024, y, .022), (.005, y+.006, .022),
                  .0025, "ink", sides=5)
    box("Split edge", (.020, -.038, .018), (.006, .240, .012), "walnut", .001)


def spindle():
    shaft("Spindle shaft", (0, -.116, 0), (0, .059, 0), .006, "cut_wood", tip=.002)
    shaft("Clay whorl", (0, -.09, 0), (0, -.077, 0), .036, "red_wax", sides=14, tip=.031)
    for i in range(5):
        y = -.067 + i*.007
        shaft("Coil of spun yarn", (0, y, 0), (0, y+.008, 0), .023-i*.002, "linen", sides=12)
    shaft("Yarn end", (.019, -.051, 0), (.038, -.072, .023), .002, "linen", sides=5)


def export(build):
    # The script runs in a fresh Blender process and removes only its own scene objects.
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    build()
    meshes = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
    assert meshes and all(ob.data.materials for ob in meshes)
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / f"{build.__name__}.glb"), export_format="GLB",
        export_animations=False, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for tool in (seal, coin, folio, keys, tablet, dressings, loaves, awl, tally, spindle):
        export(tool)
