"""Original metre-scale stable and articulated mountain horse. Run with Blender bpy."""
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[2] / "godot" / "ride" / "assets"
OUT.mkdir(exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"


def material(name, rgb, roughness=.87):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def place(obj, name, mat):
    obj.name = name
    if mat:
        obj.data.materials.append(mat)
    return obj


def xyz(x, y, z):
    return Vector((x, -z, y))


def orb(name, center, size, mat, tilt=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=xyz(*center))
    obj = place(bpy.context.object, name, mat)
    obj.scale = xyz(size[0], size[1], -size[2])
    obj.rotation_euler.y = -tilt
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def box(name, center, size, mat, tilt=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz(*center))
    obj = place(bpy.context.object, name, mat)
    obj.scale = xyz(size[0], size[1], -size[2])
    obj.rotation_euler.x = tilt
    return obj


def join(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = name
    return obj


def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).with_name(name + ".blend")), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), export_format="GLB",
                              export_yup=True, export_animations=False)


def leg_part(name, start, end, mat):
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=start, radius2=end, depth=1,
                                    location=(0, 0, .5))
    obj = place(bpy.context.object, name, mat)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    for polygon in obj.data.polygons:
        polygon.use_smooth = len(polygon.vertices) == 4
