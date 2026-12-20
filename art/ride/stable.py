"""Generate Grigore's stable in metres with original vertex-painted materials."""

from math import atan, cos, sin, tau
from random import Random

import bpy
from mathutils import Quaternion, Vector

from mesh import export, material, reset, xyz


class Carpentry:
    def __init__(self, seed=605):
        self.random = Random(seed)
        self.vertices = []
        self.faces = []
        self.colors = []
        self.slots = []

    def piece(self, vertices, faces, rgb, slot=0):
        offset = len(self.vertices)
        self.vertices += [xyz(*p) for p in vertices]
        self.faces += [tuple(offset + i for i in face) for face in faces]
        self.colors += [(*color, 1) for color in rgb]
        self.slots += [slot] * len(faces)

    def board(self, center, size, rgb, *, turn=None, grain_axis=1, weather=.12, slot=0, detail=True):
        # Sample weather across approximately 5–7 cm strips and every 30 cm along the grain.
        grain = size[grain_axis]
        across, _ = sorted((i for i in range(3) if i != grain_axis),
                                   key=lambda i: -size[i])
        strips = max(1, min(3, round(size[across] / .055))) if detail else 1
        courses = max(1, min(7, round(grain / .30))) if detail else 1
        streaks = [self.random.uniform(-weather, weather) for _ in range(strips + 1)]
        shade = self.random.uniform(.87, 1.14)
        # Each face has its own outward normal. Both long faces share the grain.
        axes = [(0, 1, 2), (1, 2, 0), (2, 0, 1)]
        counts = [1, 1, 1]
        counts[grain_axis], counts[across] = courses, strips
        for u, v, w in axes:
            for side in (-1, 1):
                verts, colors, faces = [], [], []
                for j in range(counts[v] + 1):
                    for i in range(counts[u] + 1):
                        factors = [0.0, 0.0, 0.0]
                        factors[u] = i / counts[u] - .5
                        factors[v] = j / counts[v] - .5
                        factors[w] = side * .5
                        p = Vector([size[k] * factors[k] for k in range(3)])
                        if turn is not None:
                            p = turn @ p
                        p += Vector(center)
                        verts.append(p)
                        strip = round((factors[across] + .5) * strips)
                        rain = .23 if .0 < p.y < .28 else 0
                        edge = .09 if abs(factors[grain_axis]) > .49 else 0
                        shade_here = shade + streaks[strip] - rain - edge
                        shade_here += self.random.uniform(-.041, .041)
                        colors.append(tuple(max(0, c * shade_here) for c in rgb))
                for j in range(counts[v]):
                    for i in range(counts[u]):
                        a = j * (counts[u] + 1) + i
                        b = a + counts[u] + 1
                        face = (a, a + 1, b + 1, b)
                        faces.append(face if side > 0 else face[::-1])
                self.piece(verts, faces, colors, slot)

    def beam(self, a, b, width, depth, rgb, slot=0):
        a, b = Vector(a), Vector(b)
        axis = b - a
        turn = Vector((0, 1, 0)).rotation_difference(axis.normalized())
        self.board((a + b) / 2, (width, axis.length, depth), rgb, turn=turn, slot=slot)

    def stone(self, center, size):
        x, y, z = center
        w, h, d = size
        angles = [tau * i / 7 for i in range(7)]
        radii = [self.random.uniform(.85, 1.05) for _ in angles]
        verts = []
        for offset, fac in [(-.5, .76), (-.18, 1), (.31, .90), (.5, .68)]:
            for a, radial in zip(angles, radii):
                verts.append((x + cos(a) * radial * w * fac / 2,
                              y + h * (offset + self.random.uniform(-.09, .09)),
                              z - sin(a) * radial * d * fac / 2))
        faces = [tuple(reversed(range(7))), tuple(range(21, 28))]
        for row in range(3):
            for i in range(7):
                j = (i + 1) % 7
                faces.append((7 * row + i, 7 * row + j, 7 * (row + 1) + j, 7 * (row + 1) + i))
        hue = self.random.uniform(.78, 1.21)
        colors = [(hue * .182, hue * .174, hue * (.135 + .011 * (i // 7))) for i in range(28)]
        self.piece(verts, faces, colors)

    def build(self, name, materials):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        for mat in materials:
            mesh.materials.append(mat)
        for polygon, slot in zip(mesh.polygons, self.slots):
            polygon.material_index = slot
        colors = mesh.color_attributes.new(name="Patină", type="FLOAT_COLOR", domain="POINT")
        colors.data.foreach_set("color", [channel for color in self.colors for channel in color])
        mesh.color_attributes.active_color = colors
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)


def stable():
    reset()
    neutral = (1, 1, 1)
    oak = (0.26, 0.174, 0.097)
    plank = (0.315, 0.234, 0.153)
    shingle = (0.139, 0.119, 0.100)
    iron = (0.046, 0.038, 0.031)
    straw = (0.46, 0.335, 0.133)
    board = Carpentry()
    for side in (-1, 1):
        for i in range(28):
            z = -2.511 + i * .186
            board.board((side * 3.5, 1.045, z), (.10, 2.45, .184), plank)
        for z in (-2.60, 0, 2.60):
            board.board((side * 3.49, .99, z), (.19, 2.82, .18), oak)
        # Boards close the two gables beneath the eaves.
        for i in range(26):
            z = (i - 12.5) * .20
            top = 3.695 - .45 * abs(z)
            board.board((side * 3.50, (2.24 + top) / 2, z), (.094, top - 2.24, .198), plank)
        for i in range(16):
            z = (i - 7.5) * .33
            board.stone((side * 3.50, -.16, z), (.35, .50, .40))
        for z in (-2.62, 2.62):
            board.board((0, 2.33, z), (7.19, .20, .17), oak, grain_axis=0)

    for i in range(38):
        x = (i - 18.5) * .184
        if abs(x) > .84:
            board.board((x, .978, -2.60), (.182, 2.56, .104), plank)
        # Three ventilation gaps over the feeding end.
        height = 1.68 if abs(x - 2.0) < .44 else 2.40
        board.board((x, -.22 + height / 2, 2.60), (.179, height, .104), plank)
        if height < 2:
            board.board((x, 2.12, 2.60), (.179, .50, .104), plank)
    for i in range(21):
        x = (i - 10) * .332
        board.stone((x, -.16, 2.60), (.39, .50, .35))
        if abs(x) > .89:
            board.stone((x, -.23, -2.60), (.39, .51, .35))

    for side in (-1, 1):
        board.board((side * .80, .855, -2.62), (.18, 2.45, .22), oak)
        # The two door leaves sit back against the front wall on strap hinges.
        for i in range(5):
            x = side * (.93 + .136 * i)
            board.board((x, .83, -2.735), (.134, 1.98, .064), oak)
        board.beam((side * .88, .04, -2.786), (side * 1.56, 1.59, -2.786), .085, .045, plank)
        for y in (.22, 1.48):
            board.board((side * 1.12, y, -2.81), (.50, .062, .021), iron, grain_axis=0, slot=1)
            for x in (.90, 1.11, 1.31):
                board.board((side * x, y, -2.824), (.023, .021, .016), iron, slot=1)
    board.board((0, 1.955, -2.62), (1.80, .15, .22), oak, grain_axis=0)
    board.board((1.48, .97, -2.83), (.15, .042, .025), iron, grain_axis=0, slot=1)
    board.board((1.42, .93, -2.848), (.028, .094, .029), iron, slot=1)

    for x in (-3.47, -1.72, 0, 1.72, 3.47):
        board.beam((x, 2.35, -2.71), (x, 2.35, 2.71), .16, .15, oak)
        for side in (-1, 1):
            z = side * 3.05
            board.beam((x, 3.611, 0), (x, 3.611 - abs(z) * .45, z), .113, .132, oak)
    for side in (-1, 1):
        roof_turn = Quaternion((1, 0, 0), side * atan(.45))
        board.board((0, 3.697 - 1.53 * .45, side * 1.53),
                    (7.61, .043, 3.36), shingle, turn=roof_turn, grain_axis=0, detail=False)
        for row in range(14):
            z = 2.99 - row * .222
            for i in range(23):
                x = (i - 11) * .330 + (.064 if row % 2 else -.038)
                x += board.random.uniform(-.010, .010)
                tile_z = z + board.random.uniform(-.014, .014)
                y = 3.745 - tile_z * .45 + board.random.uniform(-.005, .006)
                board.board((x, y, side * tile_z), (.318, .033, .325), shingle,
                            turn=roof_turn, grain_axis=2, weather=.19, detail=False)
    board.board((0, 3.786, 0), (7.71, .10, .145), shingle, grain_axis=0)

    # Recessed manger with an open top and four supporting feet.
    for x in (1.83, 3.23):
        for z in (1.76, 2.09):
            board.board((x, .30, z), (.09, .62, .09), oak)
        board.board((x, .65, 1.92), (.087, .37, .54), plank)
    for z in (1.69, 2.15):
        board.board((2.53, .68, z), (1.60, .27, .066), plank, grain_axis=0)
    board.board((2.53, .527, 1.92), (1.60, .069, .49), oak, grain_axis=0)
    for i in range(76):
        x = board.random.uniform(1.86, 3.19)
        z = board.random.uniform(1.77, 2.07)
        dx = board.random.uniform(-.10, .10)
        board.beam((x, .585, z), (x + dx, .65, z + .085), .012, .012, straw)
    board.board((-2.37, .43, 1.92), (1.33, .10, .43), plank, grain_axis=0)
    for x in (-2.92, -1.82):
        board.board((x, .19, 1.92), (.105, .41, .32), oak)
    # A pitchfork hangs on two pegs by the bench, outside the walking envelope.
    board.beam((-2.85, .62, 2.40), (-2.52, 1.85, 2.40), .045, .045, plank)
    for x in (-2.66, -2.52, -2.38):
        board.beam((x, 1.84, 2.40), (x + .035, 2.06, 2.39), .026, .026, iron, slot=1)
    board.board((-2.52, 1.845, 2.40), (.31, .038, .034), iron, grain_axis=0, slot=1)
    for x in (-2.84, -2.44, -2.05):
        board.beam((x, 1.37, 2.56), (x, 1.42, 2.32), .035, .035, oak)

    board.build("Grajdul lui Grigore",
                [material("Lemn, paie și piatră patinate", neutral, .94),
                 material("Fier făurit", neutral, .78)])
    # Export vertex paint as glTF COLOR_0; also connect it for Blender preview.
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nodes = mat.node_tree.nodes
        paint = nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Patină"
        mat.node_tree.links.new(paint.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    bpy.context.preferences.filepaths.save_version = 0
    export("grajd")


if __name__ == "__main__":
    stable()
