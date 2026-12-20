"""Modelele originale ale lui Manea; se execută cu Python și modulul bpy."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def rang(a, b, steps):
    return [a + (b - a) * i / steps for i in range(steps + 1)]


def profil(rows, y):
    for left, right in zip(rows, rows[1:]):
        if y <= right[0]:
            break
    t = min(1.0, max(0.0, (y - left[0]) / (right[0] - left[0])))
    return tuple(a + (b - a) * t for a, b in zip(left[1:], right[1:]))


def pata(x, width):
    return exp(-(x / width) ** 2)


def color(name, roughness, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return mat


class Plasa:
    def __init__(self, name):
        self.name = name
        self.points = []
        self.colors = []
        self.faces = []
        self.surfaces = []
        self.slots = []

    def grid(self, us, vs, point, mat, flip=False):
        if mat not in self.slots:
            self.slots.append(mat)
        slot = self.slots.index(mat)
        start = len(self.points)
        for v in vs:
            for u in us:
                p, rgb = point(u, v)
                self.points.append((p[0], -p[2], p[1]))
                self.colors.append((*rgb, 1))
        width = len(us)
        for j in range(len(vs) - 1):
            for i in range(width - 1):
                a = start + j * width + i
                quad = (a, a + 1, a + width + 1, a + width)
                self.faces.append(quad[::-1] if flip else quad)
                self.surfaces.append(slot)

    def tube(self, path, radii, mat, rgb, sides=8):
        def vertex(angle, n):
            center = Vector(path[n])
            tangent = Vector(path[min(n + 1, len(path) - 1)]) - Vector(path[max(n - 1, 0)])
            tangent.normalize()
            axis = Vector((0, 0, 1))
            if abs(axis.dot(tangent)) > .90:
                axis = Vector((1, 0, 0))
            normal = tangent.cross(axis).normalized()
            binormal = tangent.cross(normal)
            return center + radii[n] * (cos(angle) * normal + sin(angle) * binormal), rgb

        self.grid(rang(0, tau, sides), range(len(path)), vertex, mat)

    def sew(self, surface, start, end, steps, mat, rgb, radius=.0009):
        x1, y1 = start
        x2, y2 = end
        for i in range(steps):
            sample = rang((i + .13) / steps, (i + .77) / steps, 3)
            path = []
            for j, t in enumerate(sample):
                x = x1 + (x2 - x1) * t
                y = y1 + (y2 - y1) * t
                path.append(surface(x, y, .0003 + .0013 * sin(pi * j / 3)))
            self.tube(path, [radius * .65, radius, radius, radius * .65], mat, rgb, 6)

    def bake(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points, [], self.faces)
        mesh.update()
        for mat in self.slots:
            mesh.materials.append(mat)
        tint = mesh.color_attributes.new(name="Patina", type="FLOAT_COLOR", domain="POINT")
        tint.data.foreach_set("color", [v for rgb in self.colors for v in rgb])
        for poly, index in zip(mesh.polygons, self.surfaces):
            poly.material_index = index
            poly.use_smooth = True
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)


def hair():
    # Calibrul acoperă părul rigid existent și lasă libere arcadele și urechile.
    # Șuvițele pleacă dintr-un vârtej deplasat spre stânga și se culcă spre ceafă.
    rows = [
        (.022,.130,.117,-.106), (.070,.142,.118,-.135), (.111,.152,.128,-.144),
        (.146,.149,.124,-.146), (.176,.148,.137,-.143), (.201,.151,.142,-.140),
        (.222,.138,.130,-.129), (.246,.115,.104,-.112), (.265,.078,.073,-.089),
        (.281,.041,.039,-.062), (.286,.014,.016,-.041), (.287,.001,.001,-.034),
    ]
    locks = Plasa("Păr pieptănat și fire cărunte la tâmple")
    keratin = color("Păr mat", .88)

    def crown(a, t):
        facing = max(0.0, cos(a))
        recede = .008 * pata(a + .57, .22)
        curl = .027 * pata(a - .31, .49) + .011 * pata(a + .26, .34)
        edge = .033 + .187 * facing ** .55 + recede - curl
        if cos(a) < 0:
            edge -= .010 * sin(a) ** 2
        y = edge + (.287 - edge) * t
        flow = a + .46 * sin(t * pi) * (.8 + .2 * cos(a)) - .08 * t
        width, front, back = profil(rows, y)
        mid = (front + back) * .5
        c = cos(flow)
        ridge = (max(0.0, cos(13 * a - 9 * t + .7 * sin(4 * a)))) ** 2.5
        fiber = .5 + .5 * cos(61 * a - 8 * t + sin(7 * a))
        side_lock = 1 - max(0.0, c) ** 2
        clearance = (.004 + .013 * side_lock) * max(0, sin(pi * (t + .13))) ** .6
        relief = (.005 * ridge + .0013 * fiber) * sin(pi * t) + .002 * (1 - t) + clearance + .0017 * sin(36 * a - 13 * t) * sin(pi * t)
        crest = .014 * pata(a - .24, .64) * sin(pi * t) ** 2
        x = (width + relief) * sin(flow) - .015 * t ** 3
        z = mid + (front - mid) * abs(c) ** (.72 if c >= 0 else .87) * (1 if c >= 0 else -1)
        z += c * (relief + crest * .7)
        y += crest
        grey = .34 * (pata(a - 1.33, .38) + .76 * pata(a + 1.24, .33)) * (1 - .63 * t)
        grey += .065 * fiber * ridge * (.2 + .8 * facing)
        shade = .012 + .011 * ridge + grey * (.25 + .77 * fiber ** 2)
        return (x, y, z), (shade * 1.20, shade * .98, shade * .82)

    locks.grid(rang(-pi, pi, 128), rang(0, 1, 35), crown, keratin)
    # Interiorul tăieturii închide conturul, inclusiv în lumină de fundal.
    def edge(a, t):
        p, rgb = crown(a, 0)
        return (p[0] * (1 - .075 * t), p[1] + .003 * t, p[2] * (1 - .075 * t)), rgb

    locks.grid(rang(-pi, pi, 128), [0, 1], edge, keratin, flip=True)
    locks.bake()

    # Helix ridicat și lob liber în profil. Relieful discret rămâne fix pe craniu.
    cartilage = Plasa("Relieful urechilor")
    skin = color("Piele mată", .82)
    for side in (-1, 1):
        def helix(a, t):
            radius = .72 + .28 * t
            angle = a + .055 * side
            lobe = pata(angle + 1.30, .32)
            x = side * (.137 + radius * (.013 * cos(angle) + .005 * sin(angle)))
            y = .107 + .034 * radius * sin(angle) - .0025 * lobe * (side == 1)
            z = .030 + .014 * radius * cos(angle) + .010 * radius * sin(angle)
            z += .006 * sin(pi * t)
            dark = .92 - .15 * lobe + .05 * sin(pi * t)
            return (x, y, z), (.48 * dark, .205 * dark, .105 * dark)

        cartilage.grid(rang(-1.78, 1.65, 24), rang(0, 1, 5), helix, skin,
                       flip=side == -1)
    cartilage.bake()


def bib():
    dark = color("Piele afumată, piept și poală", .91)
    grain = color("Piele îndoită și petec", .86)
    hemp = color("Ață ceruită", .96)
    steel = color("Fier oxidat", .61, .57)
    piece = Plasa("Bavetă de fierărie cu tiv îndoit")
    rows = [
        (-.554,.261,.143,.148), (-.524,.272,.146,.148), (-.432,.263,.146,.148),
        (-.350,.251,.153,.149), (-.240,.230,.149,.146), (-.107,.207,.140,.142),
        (.028,.194,.126,.133), (.168,.186,.126,.140), (.308,.165,.108,.142),
        (.413,.128,.102,.142), (.453,.123,.093,.141),
    ]

    def hide(a, y, lift=0):
        lift += .007
        width, depth, center = profil(rows, y)
        folds = (.0046 * cos(8 * a + y * 4) + .0024 * sin(14 * a - y * 8))
        shape = y + .013 * sin(a) * pata(y + .55, .08) + .010 * sin(a) * pata(y - .45, .05)
        return (sin(a) * (width + folds + lift), shape, center + cos(a) * (depth + folds + lift))

    angles = rang(-1.28, 1.28, 44)
    heights = sorted(set([v[0] for v in rows] + rang(rows[0][0], rows[-1][0], 38)))

    def leather(a, y):
        scuff = .036 * pata(a + .48, .73) * pata(y + .29, .20)
        soot = .064 * pata(y - .34, .18) * (.68 + .32 * sin(2 * a))
        mottled = .012 * sin(8 * a + 47 * y) * cos(9 * a - 19 * y)
        val = .239 + scuff - soot + mottled
        return hide(a, y), (val, val * .57, val * .34)

    piece.grid(angles, heights, leather, dark)
    edging = (.083, .042, .024)

    def bound(a, y):
        return hide(a, y, .0028), edging

    for limits in [(-1.28, -1.215), (1.215, 1.28)]:
        piece.grid(list(limits), heights, bound, grain)
        a = sum(limits) / 2
        piece.sew(hide, (a, -.525), (a, .406), 45, hemp, (.34, .21, .11), radius=.0011)
    for lower, upper in [(-.552, -.522), (.431, .453)]:
        piece.grid(angles, [lower, upper], bound, grain)
    piece.sew(hide, (-1.20, -.533), (1.20, -.533), 29, hemp, (.40, .25, .14), radius=.001)
    for y, inward in [(-.554, .009), (.453, -.008)]:
        piece.grid(angles, [0, 1], lambda a, t: (hide(a, y + inward*t, -.005*t), edging),
                   grain, flip=inward > 0)

    # Buzunar din foaie separată, cu gură răsfrântă, două întărituri și fundul cusut.
    left, right = -.50, .72
    bottom, top = -.291, -.134

    def pocket(a, y, lift=0):
        w = min(1, max(0, sin(pi * (a - left) / (right - left))))
        span = (y - bottom) / (top - bottom)
        return hide(a, y + .011 * a, .004 + .014 * w * span + lift)

    piece.grid(rang(left, right, 30), rang(bottom, top, 12),
               lambda a, y: (pocket(a, y), (.207 + .042 * pata(a + .24, .35), .107, .057)), grain)
    piece.grid(rang(left, right, 30), [top - .015, top],
               lambda a, y: (pocket(a, y, .0034), (.289, .160, .087)), grain)
    piece.grid(rang(left, right, 30), [0, 1],
               lambda a, t: (pocket(a, top - .003*t, -.014*t), (.044, .025, .017)), grain, flip=True)
    for a in (left + .03, right - .03):
        piece.sew(pocket, (a, bottom + .009), (a, top - .010), 10, hemp, (.41,.28,.16))
    piece.sew(pocket, (left + .03, bottom + .008), (right - .03, bottom + .008), 15,
              hemp, (.41,.28,.16))

    # Bridă cârpită pe piept. Pielea nouă se suprapune neregulat peste baveta veche.
    def patch(a, y, lift=0):
        return hide(a + .17 * (y - .29), y + .028 * a, .004 + lift)

    piece.grid(rang(-.98, -.47, 12), rang(.276, .449, 14),
               lambda a, y: (patch(a, y), (.313, .160 + .026 * cos(12 * a), .077)), grain)
    for a in (-.93, -.52):
        piece.sew(patch, (a, .283), (a, .441), 9, hemp, (.52, .35, .19), radius=.00125)
    for a in (-.73, .94):
        x, y, z = hide(a, .412, .006)
        piece.grid(rang(-pi, pi, 12), [0, .5, 1],
                   lambda u, t: ((x + .007 * t * sin(u), y + .007 * t * cos(u), z + .004 * (1-t)),
                                 (.26, .22, .18)), steel, flip=True)
    piece.bake()


def handle():
    # Coordonate locale ale încheieturii drepte. Nici o modificare a axei sau lungimii.
    woods = color("Frasin tocit în palmă", .56)
    piece = Plasa("Coada ciocanului, fibră lustruită")
    rows = [(-.050,.0162),(-.046,.0184),(-.023,.0188),(.007,.0174),(.042,.0170),
            (.080,.0180),(.116,.0182),(.151,.0175),(.177,.0165),(.252,.0165),
            (.313,.0173),(.350,.0177),(.367,.0170)]

    def wood(a, z):
        radius, = profil(rows, z)
        fiber = max(0, cos(9 * a + 5.2 * z + .6 * sin(4 * a + z * 53))) ** 5
        polish = pata(z - .012, .050)
        val = .269 + .155 * polish - .043 * fiber
        return (radius * sin(a), -.03 + radius * cos(a), z), (val, .58 * val, .29 * val)

    piece.grid(rang(-pi, pi, 48), sorted(set([r[0] for r in rows] + rang(-.05,.367,52))),
               wood, woods, flip=True)
    piece.grid(rang(-pi, pi, 48), rang(.01, 1, 12),
               lambda a, r: ((.0162*r*sin(a), -.03 + .0162*r*cos(a), -.0501),
                             (.36 - .10 * cos(21*r + .3*sin(a))**2, .192, .086)), woods, flip=True)
    piece.bake()


for filename, sculpt in [("par", hair), ("baveta", bib), ("coada", handle)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sculpt()
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / (filename + ".glb")),
        export_format="GLB",
        export_vertex_color="ACTIVE",
        export_animations=False,
        export_lights=False,
        export_cameras=False,
    )
