"""Geometrie originală pentru Anica. Rulează cu Python din mediul Blender."""
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

FOLDER = Path(__file__).resolve().parent


def liniar(value):
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


def material(name, color, roughness=.91):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = [liniar(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def mesh(name, vertices, faces, mat, thickness=0, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in vertices], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    if thickness:
        solid = obj.modifiers.new("Dos și muchii", "SOLIDIFY")
        solid.thickness = thickness
        solid.offset = -.6
    return obj


def grid(name, point, mat, columns, rows, thickness=.002, reverse=False):
    vertices = [point(i / columns, j / rows)
                for j in range(rows + 1) for i in range(columns + 1)]
    faces = []
    for j in range(rows):
        for i in range(columns):
            a = j * (columns + 1) + i
            face = (a, a + 1, a + columns + 2, a + columns + 1)
            faces.append(face[::-1] if reverse else face)
    return mesh(name, vertices, faces, mat, thickness)


def fibră(obj, columns, rows):
    """Variație discretă de fir, stocată în geometrie pentru export."""
    paint = obj.data.color_attributes.new(name="Băteală", type="FLOAT_COLOR", domain="POINT")
    for j in range(rows + 1):
        for i in range(columns + 1):
            tone = .96 + .025*sin(i*.88+j*.16) + .014*cos(j*1.57+i*.11)
            paint.data[j*(columns+1)+i].color = (tone, tone, tone, 1)
    obj.data.color_attributes.active_color = paint


def cord(name, points, radius, mat, taper=0):
    vertices, faces = [], []
    path = [Vector(point) for point in points]
    for i, p in enumerate(path):
        direction = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        axis = Vector((0, 0, 1))
        if abs(direction.dot(axis)) > .88:
            axis = Vector((1, 0, 0))
        side = direction.cross(axis).normalized()
        normal = direction.cross(side)
        r = radius * (1 - taper * i / (len(path) - 1))
        for j in range(8):
            a = j * tau / 8
            vertices.append(p + r * (side * cos(a) + normal * sin(a)))
    for i in range(len(path) - 1):
        for j in range(8):
            k = (j + 1) % 8
            faces.append((8*i + j, 8*i + k, 8*(i+1) + k, 8*(i+1) + j))
    faces.extend((tuple(reversed(range(8))), tuple(range(len(vertices) - 8, len(vertices)))))
    mesh(name, vertices, faces, mat)


def add(point, x=0, y=0, z=0):
    return point[0] + x, point[1] + y, point[2] + z


def mix(a, b, t):
    return a + (b - a) * t


def bump(value, center, width):
    return exp(-((value - center) / width) ** 2)


def basma():
    pânză = material("Basma de in spălată", "938674")
    tiv = material("Tiv întors", "7c6d5f")
    ață = material("Ață de in", "b6a58d")
    păr = material("Păr brun pieptănat", "3e2a24", .82)
    șuvițe = material("Reflex brun pe tâmplă", "534037", .82)

    def wrap(u, v):
        a = (u - .5) * tau
        # Muchia își schimbă direcția înaintea urechii. Spatele cade peste ceafă.
        fall = 1 / (1 + exp(-12 * (abs(a) - .75)))
        low = .205 - .316 * fall + .005 * sin(2*a)
        high = .302
        h = mix(low, high, v) + .008 * sin(2 * a - v * 3) * sin(v * pi)
        vault = max(0, (h - .213) / .089)
        close = sqrt(max(.000025, 1 - vault**2))
        fullness = bump(h, .17, .082)
        ridge = (sin(a * 12 - v * 4) + .4 * cos(a * 19 + v * 6)) * sin(pi*v)
        rx = (.164 + .009*fullness + .0045*ridge) * close
        rz = (.179 + .008*fullness - .004*cos(a) + .0039*ridge) * close
        return (rx * sin(a) + .006 * v**2, h, rz * cos(a) - .012)

    fibră(grid("Basma strânsă la ceafă", wrap, pânză, 84, 36), 84, 36)
    cord("Marginea întoarsă a basmalei",
         [wrap(i / 100, .014) for i in range(101)], .0028, tiv)
    for i in range(62):
        u = (i + .4) / 62
        p = wrap(u, .027)
        q = wrap(u + .007, .028)
        lift = cos((u - .5) * tau) * .0014
        cord("Punct de tiv", [add(p, z=lift), add(q, z=lift)], .00058, ață)

    for side in (-1, 1):
        def lock(u, v):
            w = sin(pi * u)
            x = side * mix(.052 + .036*u, .119 + .011*u, v)
            y = mix(.212 + .010*w, .099 + .023*u + (.007 if side < 0 else 0), v)
            z = mix(.109 + .034*w, .042 + .014*w, v) + .009 * sin(pi*v) * w
            return x, y, z
        grid("Păr prins pe lângă tâmplă", lock, păr, 14, 14, .005, reverse=side > 0)
        for strand in (.25, .48, .70):
            cord("Urma pieptenelui",
                 [add(lock(strand + .026*sin(i*.36), .12 + i*.047), z=.001)
                  for i in range(16)], .00094, șuvițe, .75)

    def tail(u, v, side):
        a = tau*u
        turn = -.43 - .35*side
        y = mix(-.090, .090, v)
        x = mix(.044, .026, v)*sin(a) * (1 + .11*cos(3*a + v*3))
        z = mix(.032, .019, v)*cos(a) + .004*sin(v*4+a)
        xx = cos(turn)*x - sin(turn)*y
        yy = sin(turn)*x + cos(turn)*y
        return (-.163 - side*.029 + xx, -.086 + .992*yy - .130*z,
                -.060 + .130*yy + .992*z)
    for end in (0, 1):
        grid("Capăt îndoit sub nod", lambda u, v: tail(u, v, end), pânză, 24, 20, .004)
        cord("Tiv pe capătul basmalei",
             [tail(i / 30, .024, end) for i in range(31)], .0022, tiv)

    loop = [(-.140, -.018, -.067), (-.161, .027, -.062), (-.179, .018, -.049),
            (-.180, -.012, -.028), (-.151, -.033, -.019), (-.130, -.013, -.041),
            (-.148, .015, -.061)]
    cord("Nodul răsucit la ceafă", loop, .023, pânză)
    cord("Muchie de nod", [add(p, x=-.005, z=.012) for p in loop], .004, tiv, .65)

    flour = [material("Făină în urzeală " + color, color)
             for color in ("a99a85", "b4a58c", "bead91", "cdba9a")]
    rng = Random(809)
    for i in range(98):
        t = rng.random()
        u = .437 + .104*t + rng.uniform(-.022, .022) * sin(pi*t)**.4
        v = .235 - .106*t + rng.uniform(-.050, .050)
        width = rng.uniform(.002, .008) * (.7 + .25*sin(pi*t))
        height = rng.uniform(.005, .020)
        outline = [add(wrap(u + width*cos(j*tau/6), v + height*sin(j*tau/6)), z=.0018)
                   for j in range(6)]
        mesh("Praf localizat pe fald", outline, [(0, 1, 2, 3, 4, 5)],
             flour[rng.randrange(len(flour))], .0003)
    profil_nazal()


def profil_nazal():
    # Cote în metri citite pe rigul Folk la proba de montaj. Marginile intră
    # sub piele. Volumul original adăugat este deasupra aripilor nasului.
    rows = [
        (.066, .018, [.1130,.1152,.1159,.1163,.1167,.1161,.1156,.1149,.1126]),
        (.073, .029, [.1169,.1241,.1319,.1299,.1277,.1308,.1305,.1223,.1150]),
        (.081, .033, [.1163,.1279,.1398,.1431,.1410,.1421,.1385,.1267,.1156]),
        (.090, .033, [.1164,.1255,.1374,.1442,.1475,.1434,.1365,.1247,.1160]),
        (.100, .030, [.1124,.1195,.1292,.1355,.1406,.1348,.1286,.1194,.1124]),
        (.112, .025, [.1072,.1142,.1210,.1258,.1305,.1254,.1203,.1137,.1068]),
        (.125, .021, [.1066,.1130,.1185,.1234,.1278,.1227,.1178,.1123,.1057]),
        (.140, .018, [.1100,.1158,.1196,.1235,.1276,.1238,.1197,.1153,.1103]),
        (.153, .012, [.1207,.1222,.1241,.1260,.1280,.1266,.1247,.1227,.1207]),
    ]
    skin = material("Pielea de pe puntea nasului", "a76b4c", .86)

    def smooth(values, u):
        position = (len(values)-1)*u
        i = min(len(values)-2, int(position))
        t = position-i
        a, b = values[i:i+2]
        tangent_a = (b-values[max(0,i-1)])*.5
        tangent_b = (values[min(len(values)-1,i+2)]-a)*.5
        return ((1+2*t)*(1-t)**2*a + t*(1-t)**2*tangent_a
                + t*t*(3-2*t)*b - t*t*(1-t)*tangent_b)

    def plane(u, v):
        y = smooth([row[0] for row in rows], v)
        width = smooth([row[1] for row in rows], v)
        x = width*(2*u-1)
        z = smooth([smooth(row[2], u) for row in rows], v)
        envelope = sin(pi*u)**2 * sin(pi*v)
        bridge = .013*bump(y, .103, .023)*bump(x, .002, .013)
        tip = .012*bump(y, .082, .013)*bump(x, .002, .012)
        return x, y, z-.0026+envelope*(tip+bridge)
    grid("Punte asimetrică și vârf cărnos", plane, skin, 44, 44, 0)


def șorț():
    țesătură = material("Pânză spălată de șorț", "7c8270")
    dos = material("Întăritură de cânepă", "626755")
    ață = material("Cusătura de pe margine", "a7a48a")
    ștergar = material("Inul ștergarului", "c6b79c")
    dungă = material("Băteală roșcată", "895748")
    petec = material("Cârpeli de in des", "ae9c80")
    punct = material("Ață de cârpit", "e2ceb0")

    def cover(u, v):
        a = (u - .5) * 2 * mix(.94, .97, v)
        rx, rz = mix(.390, .225, v), mix(.309, .182, v)
        folds = (.006*sin(u*37+v*3) + .004*cos(u*63-v*6)) * (.67 + .33*v)
        y = mix(-.704 + .013*sin(u*4.4), .008, v) + .008*cos(u*9) * (1 - v)
        return sin(a)*(rx + folds), y, cos(a)*(rz + folds) + .013 + .019*sin(pi*v)

    fibră(grid("Foaia dreptunghiulară încrețită la talie", cover, țesătură, 48, 34, .004), 48, 34)
    for u in (.016, .984):
        cord("Tiv lateral întors", [add(cover(u, i / 32), z=.0035) for i in range(33)],
             .003, dos)
    grid("Tiv dublat jos", lambda u, v: add(cover(u, .018 + .042*v), z=.0032),
         dos, 48, 4)
    for i in range(41):
        u = .022 + .0235*i
        cord("Punct de tiv la poale", [add(cover(u, .047), z=.006),
             add(cover(u+.013, .047), z=.006)], .001, ață)

    def band(u, v):
        a = tau*u
        ridge = .0025*sin(a*22)
        return ((.220+ridge)*sin(a), -.027+.051*v+.006*sin(a-.8),
                (.172+ridge)*cos(a) + .005)
    grid("Brida șorțului în jurul taliei", band, dos, 68, 5)
    cord("Șnur legat la spate", [(.08, .008, -.163), (.034, .012, -.185),
         (-.015, .034, -.193), (-.040, .012, -.187), (-.021, -.003, -.195),
         (.018, .013, -.196), (.044, -.008, -.191), (.029, -.023, -.195),
         (-.008, -.013, -.192), (-.049, -.074, -.198)], .007, dos)
    cord("Capătul șnurului", [(.014, .009, -.195), (.038, -.035, -.206),
         (.032, -.070, -.210)], .007, dos, .25)

    def towel(u, v):
        x = mix(-.164+.017*v, -.012-.010*v, u)
        y = mix(-.298+.017*u+.006*cos(u*8), -.036+.013*u, v)
        z = mix(.287, .204, v) + .033*sin(pi*v) + .008*sin(u*16+v*.9)
        return x, y, z
    grid("Ștergarul împăturit la brâul șorțului", towel, ștergar, 28, 24, .008)
    grid("Colț întors al ștergarului",
         lambda u, v: add(towel(.83 + u*.17, .11 + v*.79), z=.008 + u*.010),
         ștergar, 7, 18)
    for v in (.045, .084):
        grid("Fir colorat în bătătură", lambda u, h: add(towel(u, v + .016*h), z=.004),
             dungă, 28, 2, .0008)
    def repair(u, v):
        return add(towel(.22 + .49*u + .061*v, .24 + .18*v + .025*u),
                   z=.0045 + .003*sin(pi*u)*sin(pi*v))
    grid("Petec lat luat din alt ștergar", repair, petec, 13, 8, .0018)
    for row in (.18, .79):
        for i in range(6):
            u = .058 + .15*i
            cord("Cârpitură înnodată", [add(repair(u,row-.055),z=.0028),
                 add(repair(u+.065,row+.06),z=.0040), add(repair(u+.106,row+.02),z=.0028)],
                 .0015, punct)
    for i in range(13):
        u = .03 + i*.077
        p = towel(u, .014)
        cord("Fire scurte din marginea tocită", [add(p, z=.002),
             add(p, x=.002*sin(i), y=-.005-.003*sin(i*1.6), z=.0029)],
             .00075, ștergar, .7)


def manșetă(side):
    in_ = material("Pânză îndoită la lucru", "bfa783")
    pliu = material("Muchie spălată a manșetei", "d3ba94")
    legătură = material("Șnur de in răsucit", "947951")
    def wrap(u, v):
        a = u*tau
        rx = mix(.056, .098, v) + .0023*sin(a*11+v)
        rz = mix(.054, .096, v) + .0023*cos(a*11+v)
        return rx*sin(a), mix(-.298, -.226, v)+.0018*sin(a*3+side), rz*cos(a)+.002
    grid("Manșeta prinsă deasupra mâinii", wrap, in_, 44, 8)
    cord("Marginea pliată", [wrap(i / 54, .12) for i in range(55)], .0028, pliu)
    cord("Șnurul care strânge manșeta", [wrap(i / 54, .27) for i in range(55)], .0032, legătură)
    u = .175*side
    p = wrap(u, .27)
    cord("Capete scurte ale șnurului", [add(p,y=.023,z=.003), p,
         add(p,x=side*.013,y=-.021,z=.011)], .0032, legătură, .36)


def save(filename, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    bpy.ops.object.select_all(action="SELECT")
    objects = list(bpy.context.selected_objects)
    for obj in objects:
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = filename
    bpy.ops.export_scene.gltf(filepath=str(FOLDER / f"{filename}.glb"), export_format="GLB",
                              export_yup=True, export_animations=False)


if __name__ == "__main__":
    save("basma", basma)
    save("sort", șorț)
    save("manseta_stanga", lambda: manșetă(-1))
    save("manseta_dreapta", lambda: manșetă(1))
