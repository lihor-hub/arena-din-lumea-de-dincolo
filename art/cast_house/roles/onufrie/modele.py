"""Glugă, șuvițe și săculeț. Rulează cu Python care are modulul bpy."""
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector


OUT = Path(__file__).resolve().parent


def xyz(x, y, z):
    return Vector((x, y, z))


def material(name, hex_color, roughness=.91):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    srgb = [int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    rgb = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in srgb]
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    return material


def mesh(name, points, faces, surf, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(p.x, -p.z, p.y) for p in points], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(surf)
    for face in data.polygons:
        face.use_smooth = smooth
    return obj


def sample(points, steps, closed=False):
    """Interpolare Catmull–Rom, folosită la tiparul deschiderii și la fire."""
    count = len(points)
    result = []
    for i in range(count if closed else count - 1):
        indexes = range(i - 1, i + 3)
        a, b, c, d = (points[k % count if closed else min(count - 1, max(0, k))] for k in indexes)
        for j in range(steps):
            t = j / steps
            result.append(.5 * (2*b + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
    if not closed:
        result.append(points[-1])
    return result


def surface(name, rows, surf, caps=False):
    width = len(rows[0])
    faces = []
    for i in range(len(rows) - 1):
        for j in range(width):
            a = i * width + j
            b = i * width + (j + 1) % width
            faces.append((a, b, b + width, a + width))
    if caps:
        faces.extend([tuple(reversed(range(width))),
                      tuple(range((len(rows)-1)*width, len(rows)*width))])
    return mesh(name, [p for row in rows for p in row], faces, surf)


def strand(name, controls, radii, surf, steps=4, sides=7, closed=False):
    path = sample([xyz(*p) for p in controls], steps, closed)
    sizes = sample([xyz(r, 0, 0) for r in radii], steps, closed)
    rows = []
    for i, point in enumerate(path):
        tangent = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
        across = tangent.cross(xyz(0, 0, 1)).normalized()
        front = tangent.cross(across)
        width = max(sizes[i].x, .00018)
        rows.append([
            point + width * (across * cos(tau*j/sides) + front * sin(tau*j/sides))
            for j in range(sides)
        ])
    if closed:
        rows.append(rows[0])
    return surface(name, rows, surf, caps=not closed)


def hood():
    wool = material("Postav melanj de nucă", "514c43")
    lining = material("Margine întoarsă și tocită", "645e51")
    yarn = material("Ață de lână răsucită", "8e8066")
    shaded = material("Ața cusăturii din creștet", "625a4c")
    border = [
        (0,.244,.145), (.072,.229,.141), (.110,.204,.128),
        (.125,.154,.109), (.131,.092,.102), (.130,.031,.111),
        (.118,-.037,.108), (.080,-.097,.088), (.003,-.108,.066),
        (-.080,-.096,.083), (-.121,-.040,.107), (-.134,.034,.110),
        (-.135,.098,.103), (-.126,.157,.109), (-.112,.207,.132),
        (-.071,.234,.140),
    ]
    rim = sample([xyz(*p) for p in border], 5, True)
    profiles = [
        (1,1,0,0), (1.09,1.10,.004,.006), (1.23,1.16,.009,.040),
        (1.36,1.21,.016,.085), (1.35,1.28,.022,.137), (1.25,1.29,.032,.196),
        (1.12,1.22,.038,.251), (.87,1.00,.043,.287),
        (.53,.73,.067,.312), (.21,.39,.081,.322), (.035,.090,.085,.328),
    ]
    rows = []
    for i, (sx, sy, dy, dz) in enumerate(profiles):
        row = []
        for j, p in enumerate(rim):
            a = tau*j/len(rim)
            fold = sin(i*pi/(len(profiles)-1)) * (.0037*cos(9*a + .28*i) + .0021*sin(17*a-.17*i))
            roof = .036*max(0, cos(a))**2*sin(pi*i/(len(profiles)-1))
            row.append(xyz(p.x*sx + fold*sin(a),
                           .087+(p.y-.087)*sy+dy+fold*cos(a)+roof,
                           (p.z-.105)*max(.08, 1-i*.11)+.105-dz+fold))
        rows.append(row)
    shell = surface("Glugă din două foi", rows, wool)
    row_num = len(rows[-1])
    center = sum(rows[-1], xyz(0, 0, 0)) / row_num
    mesh("Închidere la ceafă", [center, *rows[-1]],
         [(0, 1+j, 1+(j+1) % row_num) for j in range(row_num)], wool)
    tint = shell.data.color_attributes.new(name="Variație postav", type="FLOAT_COLOR", domain="POINT")
    random = Random(53)
    for j, color in enumerate(tint.data):
        a = tau*(j % row_num)/row_num
        shade = .82 + .13*cos(9*a+.21*(j//row_num))**2 + random.uniform(-.026,.028)
        color.color = (shade, shade*.985, shade*.96, 1)
    outer = rows[0]
    strand("Tiv rulat", [tuple(p) for p in outer[::2]], [.0054]*(row_num//2), lining,
           steps=2, closed=True)
    crown = [p[0] + xyz(0, .003, .002) for p in rows[:-1]]
    strand("Cusătură dorsală", [tuple(p) for p in crown], [.0024]*len(crown), shaded)
    # O ruptură mică lângă tâmplă, strânsă cu puncte care traversează tivul.
    for index in range(9, 15):
        p, q = rows[0][index], rows[1][index+1]
        start = p + xyz(-.001,0,.0056)
        end = q + xyz(.001,0,.0056)
        strand(f"Punct de reparare {index-8}",
               [tuple(start),tuple((start+end)*.5+xyz(0,.001,.001)),tuple(end)],
               [.0008,.00113,.0008], yarn, steps=2, sides=5)


def grooming():
    colours = [material("Cărunt deschis", "807568"), material("Cărunt cenușiu", "74695d"),
               material("Fire vechi de culoarea lemnului", "655a4e")]
    for side in (-1, 1):
        for i in range(4):
            offset = i*.004
            height = .008 if side < 0 else -.004
            strand(f"Perciune {side} {i+1}",
                   [(side*(.097+offset),.195,.092),
                    (side*(.104+offset),.163,.098),
                    (side*(.103+offset),.135+height,.101),
                    (side*(.094+offset),.104+height,.090),
                    (side*(.094+offset),.084+height,.075)],
                   [.001,.0041,.004,.0031,.0004], colours[i % 3])
    # Șuvițele pornesc sub bărbie, la distanță de buze și de mustața mobilă.
    for i, x in enumerate([-.042,-.030,-.016,-.001,.014,.026,.037]):
        long = 1 - abs(x+.012)*13
        end_y = -.118 - long*.044
        strand(f"Spic de barbă {i+1}",
               [(x*1.35,-.048,.108 + .014*long),
                (x*1.12,-.080,.111 + .013*long),
                (x*.85-.006,-.107,.112 + .017*long),
                (x*.58-.013,end_y+.010,.114 + .016*long),
                (x*.52-.017,end_y,.110 + .014*long)],
               [.0013,.0045,.0044,.0032,.00022], colours[i % 3])


def pouch():
    wool = material("Pânza deasă a săculețului", "6d5e49")
    inside = material("Pânză întoarsă la gură", "4b4132")
    binding = material("Șnur de cânepă", "a39271")
    scrap = material("Petec din pânză rămasă", "756c58")
    pebble = [material("Piatră albă", "c6c1af", .8), material("Piatră cenușie", "a5a799", .84)]
    # Gură deschisă, ușor înclinată spre privitor. Dosul rămâne lipit de piept.
    profiles = [
        (.168,.127,.148,.023,.014), (.165,.137,.157,.036,.023),
        (.158,.162,.167,.046,.032), (.151,.187,.170,.049,.034),
        (.144,.214,.167,.043,.028), (.141,.228,.169,.035,.021),
        (.141,.226,.169,.030,.016), (.142,.208,.168,.029,.017),
    ]
    count = 32
    rows = []
    for k, (x, y, z, w, d) in enumerate(profiles):
        row = []
        for j in range(count):
            a = tau*j/count
            pleat = .003*sin(5*a+.27*k) + .0013*cos(9*a)
            back = .047*max(0, -cos(a))**2
            row.append(xyz(x+(w+pleat)*sin(a), y-.09*w*sin(a)-.22*d*cos(a),
                           z+(d+pleat)*cos(a)-back))
        rows.append(row)
    surface("Săculeț cusut pe dos", rows[:6], wool)
    surface("Buza și interiorul săculețului", rows[5:], inside)
    edge = rows[5][::2]
    strand("Șnurul de la gura săculețului", [tuple(p) for p in edge], [.0028]*len(edge),
           binding, steps=2, closed=True)
    strand("Prindere cusută de haină",
           [(.155,.214,.153),(.171,.244,.145),(.175,.256,.127),(.162,.254,.103),(.153,.241,.077)],
           [.004,.006,.006,.005,.003], wool, steps=4)
    strand("Capătul înnodat",
           [(.111,.221,.187),(.104,.212,.193),(.110,.202,.195),(.103,.203,.185),
            (.105,.210,.190),(.119,.202,.200),(.121,.185,.205)],
           [.0027,.0025,.0029,.0031,.0027,.0021,.0009], binding)
    corner = [xyz(.129,.163,.194), xyz(.170,.149,.190), xyz(.186,.167,.196),
              xyz(.177,.189,.201), xyz(.138,.187,.201)]
    mesh("Petec oblic cu marginea îndoită", [*corner, xyz(.158,.171,.207)],
         [(i,(i+1)%5,5) for i in range(5)], scrap)
    for i, p in enumerate(corner):
        q = corner[(i+1)%5]
        for j in range(4):
            a = p.lerp(q, (j+.18)/4)+xyz(0,0,.0016)
            b = p.lerp(q, (j+.67)/4).lerp(xyz(.158,.171,.207), .09)+xyz(0,0,.001)
            strand(f"Punct petec {i+1}.{j+1}", [tuple(a),tuple(b)],
                   [.00086,.00086], binding, steps=2, sides=5)
    random = Random(14)
    for i, (center, sizes) in enumerate([
        ((.121,.224,.165),(.013,.014,.010)),
        ((.149,.233,.161),(.017,.018,.012)),
        ((.156,.219,.179),(.013,.012,.010)),
    ]):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2)
        stone = bpy.context.object
        stone.name = f"Pietricică de prag {i+1}"
        stone.data.materials.append(pebble[i % 2])
        for v in stone.data.vertices:
            p = v.co.copy()
            irregularity = random.uniform(.85,1.13)
            x = center[0]+p.x*sizes[0]*irregularity
            y = center[1]+(p.z*sizes[1]-.28*p.x*sizes[0])*irregularity
            z = center[2]-p.y*sizes[2]*irregularity
            v.co = xyz(x,-z,y)
        for face in stone.data.polygons:
            face.use_smooth = True
    for obj in bpy.context.collection.objects:
        # Pe piept, lângă cruce, suficient de sus pentru a citi pietrele în portret.
        obj.location = xyz(-.016, 0, .118)


def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / name), export_format="GLB", export_animations=False,
        export_cameras=False, export_lights=False, export_vertex_color="ACTIVE",
    )


def head():
    hood()
    grooming()


if __name__ == "__main__":
    export("gluga-si-barba.glb", head)
    export("saculet-cu-pietre.glb", pouch)
