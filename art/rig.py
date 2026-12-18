"""Generate Voinic's Blender 4.5 skin in Godot metres (+X forward, +Z near).

The twelve limb bones are centred on the corresponding animated pieces.
Their bind lengths are .43 m for legs, .33 m for arms and .32 m for
forearms. Bone weights soften a band around each joint.
"""

import argparse
from math import cos, sin, sqrt, tau
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[1] / "godot/art/rig"
PALETTE = {
    "Coat": "bb1934", "Coat shade": "7c182d", "Coat highlight": "d53946",
    "Linen": "d9bc8d", "Linen highlight": "f2dbad", "Linen fold": "b69770",
    "Leather": "50262a", "Oiled leather": "743e32", "Leather shadow": "32202a",
    "Woven gold": "e9ad57", "Brasswork": "a36b3d", "Iron": "252533",
    "Copper skin": "c58657",
}
CLOTH = ("Linen", "Linen highlight", "Linen", "Linen fold")
COAT = ("Coat", "Coat highlight", "Coat", "Coat shade")
HIDE = ("Leather", "Oiled leather", "Leather", "Leather shadow")


def blender(p):
    x, y, z = p
    return (x, -z, y)


def linear(c):
    c /= 255
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


class Body:
    def __init__(self):
        self.vertices, self.faces, self.shades, self.weights = [], [], [], []
        self.bones = {"Torso": (0, .96, 0)}

    def vertex(self, point, weights):
        index = len(self.vertices)
        self.vertices.append(blender(point))
        self.weights.append(weights)
        return index

    def face(self, indices, shade):
        self.faces.append(indices)
        self.shades.append(shade)

    def loft(self, center, rows, shades, count=16, pleat=0):
        """Rows give Y, X/Z radii, X offset and either shared or per-vertex weights."""
        cx, cz = center
        rings = []
        for i, (y, rx, rz, dx, weights) in enumerate(rows):
            ring = []
            for j in range(count):
                angle = tau * j / count
                u, v = cos(angle), sin(angle)
                fold = 1 - pleat * ((j + (i // 3)) % 4 == 2)
                point = (cx + dx + rx * u * fold, y, cz + rz * v * fold)
                ring.append(self.vertex(point, weights(u, v) if callable(weights) else weights))
            rings.append(ring)
        self.face(rings[0], shades[0] if isinstance(shades[0], str) else shades[0][0])
        for i, (a, b) in enumerate(zip(rings, rings[1:])):
            shade = shades[i]
            for j in range(count):
                k = (j + 1) % count
                self.face([a[j], b[j], b[k], a[k]], shade if isinstance(shade, str) else shade[j % len(shade)])
        shade = shades[-1]
        self.face(list(reversed(rings[-1])), shade if isinstance(shade, str) else shade[0])

    def patch(self, points, shade, bone, side=1):
        ids = [self.vertex(p, {bone: 1.0}) for p in points]
        self.face(list(reversed(ids)) if side < 0 else ids, shade)

    def diamond(self, x, y, z, w, h, shade, bone="Torso"):
        self.patch([(x - w, y, z), (x, y - h, z), (x + w, y, z), (x, y + h, z)],
                   shade, bone, 1 if z > 0 else -1)

    def finish(self):
        bpy.ops.object.armature_add()
        rig = bpy.context.object
        rig.name = "VoinicRig"
        bpy.ops.object.mode_set(mode="EDIT")
        rig.data.edit_bones.remove(rig.data.edit_bones[0])
        for name, point in self.bones.items():
            bone = rig.data.edit_bones.new(name)
            bone.head = blender(point)
            bone.tail = blender((point[0], point[1] + .20, point[2]))
        bpy.ops.object.mode_set(mode="OBJECT")

        mesh = bpy.data.meshes.new("TailoredVoinic")
        mesh.from_pydata(self.vertices, [], self.faces)
        slots = {}
        for name in dict.fromkeys(self.shades):
            material = bpy.data.materials.new(name)
            material.use_nodes = True
            color = (*map(linear, bytes.fromhex(PALETTE[name])), 1)
            material.diffuse_color = color
            shader = material.node_tree.nodes["Principled BSDF"]
            shader.inputs["Base Color"].default_value = color
            shader.inputs["Roughness"].default_value = .83
            if name in ("Woven gold", "Brasswork"):
                shader.inputs["Metallic"].default_value = .20
                shader.inputs["Roughness"].default_value = .52
            mesh.materials.append(material)
            slots[name] = len(mesh.materials) - 1
        for face, shade in zip(mesh.polygons, self.shades, strict=True):
            face.material_index = slots[shade]

        obj = bpy.data.objects.new("HeroBody", mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = rig
        groups = {name: obj.vertex_groups.new(name=name) for name in self.bones}
        for i, weights in enumerate(self.weights):
            for name, value in weights.items():
                if value:
                    groups[name].add([i], value, "REPLACE")
        modifier = obj.modifiers.new("Tailored skin", "ARMATURE")
        modifier.object = rig


def blend(top, bottom, amount):
    return {top: 1 - amount, bottom: amount}


def torso(m):
    hold = {"Torso": 1.0}
    m.loft((0, 0), [
        (.839, .238, .214, 0, hold), (.895, .216, .198, 0, hold),
        (.965, .183, .175, .007, hold), (1.052, .179, .172, .016, hold),
        (1.153, .196, .190, .021, hold), (1.279, .217, .211, .017, hold),
        (1.397, .241, .236, .004, hold), (1.478, .193, .225, .018, hold),
        (1.543, .122, .138, .033, hold), (1.571, .094, .104, .039, hold),
    ], [COAT, COAT, COAT, CLOTH, CLOTH, CLOTH, CLOTH, COAT, "Coat shade"], 20, .04)

    def skirt(total):
        def at_side(_, z):
            bone = "ThighNear" if z >= 0 else "ThighFar"
            return blend("Torso", bone, total * min(1.0, abs(z) * 1.55))
        return at_side

    m.loft((0, 0), [
        (.747, .273, .238, .004, skirt(.38)), (.774, .277, .241, .003, skirt(.34)),
        (.800, .270, .235, .006, skirt(.29)), (.850, .246, .222, .006, skirt(.17)),
        (.922, .218, .205, .005, hold), (1.015, .204, .193, .012, hold),
    ], ["Coat shade", "Woven gold", "Coat shade", COAT, COAT], 20, .065)
    m.loft((.012, 0), [
        (.947, .208, .196, 0, hold), (.96, .218, .207, 0, hold),
        (1.019, .218, .206, 0, hold), (1.049, .197, .193, 0, hold),
    ], ["Brasswork", HIDE, "Leather shadow"], 20)
    m.loft((.038, 0), [
        (1.529, .097, .099, 0, hold), (1.614, .083, .087, .003, hold),
        (1.686, .092, .089, .007, hold),
    ], ["Copper skin"] * 2, 12)

    # Folded wool collar, leather vest edges, and stitched diamond rows.
    m.loft((.006, 0), [
        (1.422, .247, .245, 0, hold), (1.449, .248, .246, 0, hold),
        (1.486, .231, .241, -.011, hold), (1.536, .143, .160, .007, hold),
    ], ["Coat shade", COAT, COAT], 20, .063)
    for side in (-1, 1):
        for x in (-.122, .122):
            points = [(x - .034, 1.032, side * .161), (x + .035, 1.032, side * .163),
                      (x + .058, 1.372, side * .195), (x - .015, 1.420, side * .200)]
            m.patch(points, "Leather", "Torso", side)
            m.patch([(u + .017, y, z * 1.011) for u, y, z in
                     [points[0], (x - .020, 1.032, side * .166),
                      (x + .004, 1.418, side * .203), points[3]]],
                    "Woven gold", "Torso", side)
        for i in range(5):
            y = 1.110 + .060 * i
            z = side * (.187 + .011 * i)
            m.diamond(.030, y, z, .028, .023, "Coat")
            m.diamond(.030, y, z * 1.014, .012, .011, "Woven gold")
        m.diamond(.089, .994, side * .206, .070, .061, "Brasswork")
        m.diamond(.089, .994, side * .209, .047, .041, "Woven gold")
        m.diamond(.089, .994, side * .212, .026, .025, "Leather shadow")

    # Cross-stitch on the breast that also reads when the portrait turns front-on.
    for row in range(5):
        y = 1.114 + row * .061
        rx = .196 + .009 * row
        for side in (-1, 1):
            z = .058 * side
            border = [(y, z - .023), (y - .026, z), (y, z + .023), (y + .027, z)]
            for shade, size, offset in [("Coat shade", 1, .003), ("Woven gold", .54, .006)]:
                outline = []
                for v, u in border:
                    u = z + (u - z) * size
                    v = y + (v - y) * size
                    x = .021 + (rx + (v - y) * .19) * sqrt(1 - (u / .202) ** 2) + offset
                    outline.append((x, v, u))
                m.patch(outline, shade, "Torso")


def leg(m, label, side):
    thigh, shin, foot = (joint + label for joint in ("Thigh", "Shin", "Foot"))
    x, z = -.013, .106 * side
    m.bones.update({thigh: (x, .745, z), shin: (x, .315, z), foot: (x + .054, .066, z)})
    t, s, f = ({name: 1.0} for name in (thigh, shin, foot))
    m.loft((x, z), [
        (-.006, .157, .092, .073, f), (.017, .170, .098, .071, f),
        (.043, .169, .099, .071, f), (.071, .150, .095, .059, f),
        (.103, .108, .092, .020, blend(foot, shin, .16)),
        (.144, .086, .088, .003, blend(foot, shin, .73)),
        (.184, .084, .088, -.002, s), (.227, .093, .093, 0, s),
        (.333, .106, .103, -.005, s), (.399, .106, .110, .001, s),
        (.432, .111, .108, .002, blend(shin, thigh, .12)),
        (.453, .115, .112, .004, blend(shin, thigh, .22)),
        (.475, .104, .106, .008, blend(shin, thigh, .36)),
        (.498, .102, .103, .008, blend(shin, thigh, .57)),
        (.535, .113, .106, .004, blend(shin, thigh, .83)),
        (.567, .118, .110, 0, t), (.63, .120, .109, -.009, t),
        (.752, .131, .118, -.012, t), (.862, .137, .118, -.010, blend(thigh, "Torso", .18)),
        (.933, .126, .111, -.006, blend(thigh, "Torso", .74)),
        (.972, .116, .103, 0, blend(thigh, "Torso", .96)),
    ], ["Iron", "Leather shadow", HIDE, HIDE, "Leather", "Leather shadow", "Brasswork",
        HIDE, HIDE, "Leather", "Oiled leather", "Brasswork", "Leather shadow", CLOTH,
        CLOTH, CLOTH, CLOTH, CLOTH, CLOTH, CLOTH], 16, .046)
    for face in (-1, 1):
        for k in range(3):
            y = .262 + .057 * k
            m.diamond(x + .005, y, z + face * (.093 + .0034 * k), .031, .026,
                      "Oiled leather" if k != 1 else "Brasswork", shin)


def arm(m, label, side):
    upper, lower, glove = ("Sleeve" + label, "Bracer" + label, "Glove" + label)
    x, z = .004, .187 * side
    wrist = .770
    m.bones.update({upper: (x, 1.255, z), lower: (x, .930, z), glove: (x, wrist, z)})
    u, l, g = ({name: 1.0} for name in (upper, lower, glove))
    m.loft((x, z), [
        (.695, .053, .057, .013, g), (.719, .078, .077, .012, g),
        (.759, .086, .083, .010, g), (.786, .078, .074, .008, blend(glove, lower, .21)),
        (.818, .066, .068, .003, blend(glove, lower, .76)), (.843, .073, .071, 0, l),
        (.869, .079, .079, 0, l), (.906, .084, .082, 0, l), (.977, .097, .093, -.003, l),
        (1.015, .108, .101, -.001, blend(lower, upper, .09)),
        (1.038, .105, .099, 0, blend(lower, upper, .20)),
        (1.063, .105, .104, 0, blend(lower, upper, .34)),
        (1.089, .107, .107, 0, blend(lower, upper, .54)),
        (1.118, .112, .109, .001, blend(lower, upper, .75)),
        (1.151, .119, .112, .001, blend(lower, upper, .95)),
        (1.226, .122, .120, -.006, u), (1.303, .130, .127, -.009, u),
        (1.346, .133, .127, -.011, blend(upper, "Torso", .08)),
        (1.374, .130, .120, -.009, blend(upper, "Torso", .19)),
        (1.405, .119, .113, -.006, blend(upper, "Torso", .26)),
        (1.442, .102, .101, -.006, blend(upper, "Torso", .38)),
        (1.476, .073, .080, -.008, blend(upper, "Torso", .58)),
    ], ["Leather shadow", HIDE, HIDE, "Leather shadow", "Brasswork", "Leather shadow",
        HIDE, HIDE, HIDE, "Brasswork", "Leather", CLOTH, CLOTH, CLOTH, CLOTH, CLOTH,
        "Coat shade", COAT, "Woven gold", COAT, "Coat shade"], 16, .05)
    for face in (-1, 1):
        for i in range(3):
            m.diamond(x, .897 + .041 * i, z + face * (.084 + .006 * i),
                      .030, .021, "Woven gold" if i == 1 else "Oiled leather", lower)
        for i in range(3):
            dx = .028 * (i - 1)
            m.diamond(x + dx, .747, z + face * (.085 - .32 * abs(dx)), .013, .031,
                      "Oiled leather", glove)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = Body()
    torso(body)
    for label, side in (("Near", 1), ("Far", -1)):
        leg(body, label, side)
        arm(body, label, side)
    body.finish()
    bpy.ops.export_scene.gltf(
        filepath=str(options.out / "voinic.glb"), export_format="GLB",
        export_animations=False, export_yup=True, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    main()
