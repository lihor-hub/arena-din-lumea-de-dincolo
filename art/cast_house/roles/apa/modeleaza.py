"""Reconstruiește urma de la vad cu Python și modulul bpy."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector


def material(name, color, roughness, metallic=0.0, vertex_colors=False):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    result.use_nodes = True
    nodes = result.node_tree.nodes
    surface = nodes.get("Principled BSDF")
    surface.inputs["Base Color"].default_value = (*color, 1)
    surface.inputs["Roughness"].default_value = roughness
    surface.inputs["Metallic"].default_value = metallic
    if vertex_colors:
        pigment = nodes.new("ShaderNodeVertexColor")
        pigment.layer_name = "Nuanță"
        result.node_tree.links.new(pigment.outputs["Color"], surface.inputs["Base Color"])
    return result


def mesh(name, vertices, faces, materials):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in vertices], [], faces)
    data.update()
    piece = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(piece)
    for surface in materials:
        data.materials.append(surface)
    return data


def stone():
    rng = Random(21)
    divisions = 24
    center_x, center_z = 1.06, .16
    # Tălpița stă sub patul vadului. Brâul jos e ud, creasta rămâne mată.
    rings = [
        (-.032, .77, 0), (.014, .96, 0), (.040, 1.0, -.006),
        (.065, .98, -.009), (.105, .82, -.017), (.160, .60, -.038),
        (.185, .35, -.061), (.194, .10, -.071),
    ]
    palette = [
        (.110, .107, .083), (.185, .179, .140), (.296, .283, .229),
        (.474, .455, .382), (.663, .632, .552), (.815, .787, .693),
        (.876, .852, .774), (.865, .839, .753),
    ]
    shape = [1 + .083 * sin(3 * tau * i / divisions + .4)
             + .051 * sin(5 * tau * i / divisions - .3)
             + rng.uniform(-.034, .034) for i in range(divisions)]
    vertices, hues, faces = [], [], []
    for layer, (height, radius, shift) in enumerate(rings):
        for i in range(divisions):
            a = tau * i / divisions
            dx = .296 * cos(a) * radius * shape[i] + shift
            dz = .191 * sin(a) * radius * shape[i] + .23 * dx
            chipped = max(0, cos(a - .8)) ** 16
            y = height + radius * (.014 * sin(2 * a) + .008 * cos(3 * a))
            y -= .018 * chipped if layer in (4, 5) else 0
            y += rng.uniform(-.005, .005) * radius
            vertices.append((center_x + dx, y, center_z + dz))
            # Peliculă brună la nivelul apei, cu granule mai reci în creastă.
            grains = rng.uniform(-.049, .049)
            tide = .025 * sin(a * 3.0 - .2) if layer <= 4 else 0
            hues.append(tuple(max(0, min(1, channel + grains + tide))
                              for channel in palette[layer]) + (1,))
    faces.append(tuple(range(divisions)))
    for layer in range(len(rings) - 1):
        for i in range(divisions):
            a = layer * divisions + i
            b = layer * divisions + (i + 1) % divisions
            c, d = b + divisions, a + divisions
            faces += [(a, d, b), (b, d, c)] if (i + layer) % 2 else [(a, d, c), (a, c, b)]
    faces.append(tuple(reversed(range(len(vertices) - divisions, len(vertices)))))
    wet = material("Brâu umezit", (.32, .30, .24), .34, vertex_colors=True)
    dry = material("Creastă de cuarțit", (.82, .78, .68), .83, vertex_colors=True)
    data = mesh("Piatra albă, tocită de vad", vertices, faces, [wet, dry])
    colors = data.color_attributes.new(name="Nuanță", type="FLOAT_COLOR", domain="POINT")
    for slot, hue in zip(colors.data, hues):
        slot.color = hue
    for polygon in data.polygons:
        polygon.material_index = int(polygon.index >= 1 + 6 * divisions)
        polygon.use_smooth = polygon.index not in (0, len(faces) - 1)


def wake(points, width, slot, vertices, faces, slots):
    """Fâșie subțiată la ambele capete, la nivelul luciului."""
    start = len(vertices)
    last = len(points) - 1
    for i, point in enumerate(points):
        direction = Vector(points[min(i + 1, last)]) - Vector(points[max(0, i - 1)])
        transverse = Vector((-direction.y, direction.x)).normalized()
        taper = max(.08, sin(tau * i / (2 * last)) ** .65)
        for side in (-1, 1):
            x, z = Vector(point) + transverse * (side * width * taper * .5)
            vertices.append((x, .021 + .001 * slot, z))
        if i:
            a = start + 2 * (i - 1)
            faces.append((a, a + 1, a + 3, a + 2))
            slots.append(slot)


def currents():
    sheen = material("Luciu de apă", (.13, .32, .38), .23, .15)
    foam = material("Spumă stinsă", (.37, .54, .56), .49)
    segments = [
        ([(.59, .13), (.65, .05), (.75, -.020), (.88, -.070), (1.01, -.077),
          (1.16, -.063), (1.30, -.031), (1.44, .016), (1.68, .055)], .025, 0),
        ([(.65, .04), (.74, -.030), (.83, -.067), (.92, -.080), (1.04, -.082)], .016, 1),
        ([(1.13, -.071), (1.25, -.054), (1.33, -.028), (1.43, .012)], .013, 1),
        ([(.64, .22), (.75, .322), (.88, .365), (1.02, .389), (1.17, .397),
          (1.36, .362), (1.56, .322), (1.79, .310)], .022, 0),
        ([(1.30, .384), (1.42, .345), (1.56, .322), (1.67, .317)], .014, 1),
    ]
    vertices, faces, slots = [], [], []
    for points, width, slot in segments:
        wake(points, width, slot, vertices, faces, slots)
    data = mesh("Două dâre despărțite de piatră", vertices, faces, [sheen, foam])
    for polygon, slot in zip(data.polygons, slots):
        polygon.material_index = slot


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone()
    currents()
    target = Path(__file__).with_name("piatra_dintre_curenti.glb").resolve()
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB",
                              export_yup=True, export_animations=False)


if __name__ == "__main__":
    main()
