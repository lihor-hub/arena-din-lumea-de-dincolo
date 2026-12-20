"""Sursă originală Blender 4.5 / bpy: basma și învelitoarea Stanei.

Rulare: python modele.py, cu bpy instalat. Scrie GLB-urile lângă sursă.
Toate punctele sunt în metri, în reperele articulațiilor Folk (+Z înainte).
"""

from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def material(name, color, roughness=.92):
    mat = bpy.data.materials.new(name)
    rgb = tuple(linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4))
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    p = mat.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = mat.diffuse_color
    p.inputs['Roughness'].default_value = roughness
    return mat


def blend(a, b, t):
    return a * (1 - t) + b * t


def mesh(name, verts, faces, mat, thick=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    assert not data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for face in data.polygons:
        face.use_smooth = True
    if thick:
        shell = obj.modifiers.new('Dosul țesăturii', 'SOLIDIFY')
        shell.thickness = thick
        shell.offset = 0
    return obj


def grid(name, point, mat, cols, rows, thick=0, reverse=False):
    verts = [point(i / cols, j / rows) for j in range(rows + 1) for i in range(cols + 1)]
    faces = []
    for j in range(rows):
        for i in range(cols):
            k = j * (cols + 1) + i
            q = (k, k + 1, k + cols + 2, k + cols + 1)
            faces.append(q[::-1] if reverse else q)
    return mesh(name, verts, faces, mat, thick)


def seam(name, points, radius, mat, radii=None):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.resolution_u = 4
    curve.use_fill_caps = True
    spline = curve.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for i, (p, (x, y, z)) in enumerate(zip(spline.points, points, strict=True)):
        p.co = (x, -z, y, 1)
        if radii:
            p.radius = radii[i]
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    curve.materials.append(mat)


def samples(lo, hi, n):
    return (blend(lo, hi, i / n) for i in range(n + 1))


def loft(table, t):
    j = min(int(t * (len(table) - 1)), len(table) - 2)
    u = t * (len(table) - 1) - j
    return [blend(a, b, u) for a, b in zip(table[j], table[j + 1], strict=True)]


def cap():
    red = material('Lână vopsită, roșu stins', '944851')
    faded = material('Îndoitură decolorată', 'a85056')
    shade = material('Dosul roșu brun', '66313c')
    patch_mat = material('Petic dintr-o basma mai veche', '733746')
    linen = material('Fir de in ceruit', 'b79b80')
    hair = material('Păr prins, șaten cenușiu', '554946', .79)
    gray = material('Șuvițe argintate', '837572', .78)

    profiles = [(.208, .150, .172, .153), (.227, .143, .160, .143),
                (.245, .127, .149, .120), (.264, .107, .125, .099),
                (.281, .074, .099, .069), (.290, .048, .067, .053),
                (.301, .003, .003, .003)]

    def dome(u, v):
        a = tau*u
        y, rx, front, back = loft(profiles, v)
        k = (.0026*sin(8*a + 3*v) + .0013*cos(15*a-8*v)) * sin(pi*v)
        rz = front if cos(a) > 0 else back
        return (-.008*v + (rx+k)*sin(a), y + .004*sin(a-.8)*(1-v), -.018 + (rz+k)*cos(a))

    grid('Foița curbată peste creștet', dome, red, 56, 20, .003)

    def fall(u, v):
        a = blend(.76, tau-.76, u)
        fold = (.005*sin(21*a+2.6*v)+.0027*sin(39*a-v))*(1-v)
        # Colțul cu petic se strânge sub nod; cealaltă muchie rămâne după maxilar.
        edge = abs(2*u - 1)**6
        lower = -.104 + .042*edge + .012*cos(2*a) + .013*sin(a)
        r = blend(.175, .151, v) + fold
        return (r*sin(a)-.009*(1-v), blend(lower, .211+.004*sin(a-.8), v),
                -.018 + (r+max(0,cos(a))*.017*v)*cos(a))

    grid('Colțurile basmalei', fall, red, 52, 18, .004)
    seam('Tivul pe muchia dinspre obraz',
         [Vector(fall(.999,t))+Vector((-.0010,0,.0014)) for t in samples(.025,.85,42)],
         .00155, shade)

    def band(u, v):
        a = blend(-1.13, 1.25, u)
        press = sin(pi*u)**.40
        line = .197+.010*sin(a+.42)+.0032*cos(5*a)
        y = line + (.032+.015*press)*v
        r = .151+.006*press*sin(pi*v)+.0014*cos(11*a+2*v)-.006*v
        roll = .009*exp(-((a-.59)/.35)**2)*sin(pi*v)**.8
        return (r*sin(a), y, r*cos(a)+.001-.007*abs(a)**2-.013*v**4+roll)

    grid('Marginea întoarsă a basmalei', band, faded, 44, 8, .0028)
    seam('Rulou de tiv', [band(t, .088) for t in samples(.018, .982, 56)], .0017, shade)

    def corner(u, v, lift=0):
        t = blend(.960-.010*v, .999, u)
        h = blend(.060+.030*u, .380-.065*u+.016*sin(u*6), v)
        return Vector(fall(t,h)) + Vector((-lift, -.12*lift, .70*lift))

    grid('Petic oblic la colț', lambda u,v: corner(u,v,.0034), patch_mat, 14, 14, .0012)
    for i in range(8):
        v = .08+i*.118
        seam('Împunsături la petic', [corner(.14,v,.0046),corner(.40,v+.038,.0053)], .00135, linen)
    for i in range(6):
        u = .08+.155*i
        seam('Rândul îndoit sub petic', [corner(u,.91,.0047),corner(u+.08,.83,.0052)], .00095, linen)

    def knot(u,v):
        a = tau*u
        t = pi*v
        r = (.022+.0041*cos(4*a+2*t))*sin(t)
        return (-.151+r*cos(a), -.004+.029*cos(t)-.011*sin(a)*sin(t), .069+r*sin(a))

    grid('Nodul răsucit pe latură', knot, faded, 32, 18, .002, reverse=True)
    seam('Cuta nodului', [(-.170,.015,.075),(-.170,.007,.084),(-.165,.001,.089),
                         (-.156,-.008,.090),(-.148,-.016,.087)], .0016, shade)

    # Șuvițele pornesc de la cărarea oblică și se întorc spre tâmple.
    for s in (-1, 1):
        for i in range(4):
            start = (s*(.047+.017*i), .197 + .002*i, .112-.015*i)
            end = (s*(.110+.006*i), .122+.008*i+(.013 if s==1 else 0), .071-.015*i)
            p, q = Vector(start), Vector(end)

            def lock(u,v):
                bulge = sin(pi*v)**.80
                a = p.lerp(q,v)
                a.x += s*(.012*bulge + (u-.5)*.021*bulge)
                a.y += .011*bulge + (u-.5)*.019*bulge
                a.z += .011*bulge - (u-.5)*.009*bulge + .0025*sin(pi*u)*bulge
                return a

            grid('Șuviță netezită după ureche', lock, hair, 6, 18, .002, s==1)
            if i != 3:
                for u in (.34,.58):
                    pts = [lock(u,t) + Vector((s*.0006,0,.0018)) for t in samples(.08,.94,20)]
                    seam('Fir alb în tâmplă', pts, .00060 if i==0 else .00093, gray,
                         [sin(pi*t)**.54 for t in samples(.08,.94,20)])


def outer():
    wool = material('Lână îndesată, brun de nucă', '574741')
    binding = material('Muchie din lână presată', '716153')
    underside = material('Postav întors din dos', '65544a')
    braid = material('Șnur de lână răsucită', 'a28c73')
    toggle = material('Prun lustruit de degete', '70523e', .63)

    # Marginile gulerului păstrează la vedere pielea gâtului și lâna vestei.
    rows = [(.061,.208,.172,-.004), (.118,.227,.189,-.009), (.201,.225,.173,.005),
            (.294,.228,.186,.011), (.386,.233,.197,.007), (.464,.231,.190,-.007),
            (.518,.194,.164,-.010), (.556,.149,.143,-.006), (.567,.095,.102,-.007)]

    def body(a,v,lift=0):
        y, rx, rz, zc = loft(rows,v)
        s, c = sin(a), cos(a)
        drop = (1-v)**6*(.031*c - .035*sin(a*2)**2)
        # Răscroitură adâncă, pentru ca mâneca să-și păstreze mișcarea.
        cut = abs(s)**10*(.15 if v>.30 else .04) * sin(pi*min(v,.99))**1.5
        f = (.005*cos(a*7 - v*5) + .0025*cos(a*15+v*6)) * (.37+.63*sin(pi*v))
        room = .025*exp(-((abs(a)-.70)/.37)**2-((v-.57)/.27)**2)
        room += .021*exp(-((a-.50)/.35)**2-((v-.52)/.31)**2)
        return Vector(((rx-cut+f+lift)*s, y+drop-.040*abs(s)**8*v**3,
                       zc+(rz+f+lift+room)*c))

    def cloth(u,v):
        return body(tau*(u-.5),v)

    grid('Dos și două fețe din lână plină', cloth, wool, 64, 32, .007)
    for v in (.015,.985):
        seam('Tiv întors', [body(a,v,.004) for a in samples(-pi,pi,100)], .0050, binding)

    def edge(v):
        return -.27 + .42*v + .32*v*v

    def fold(u,v):
        k = blend(-.11,.19,u)
        return body(edge(v)+k,.083+.82*v,.004+.011*sin(pi*u)**1.5)

    grid('Petrecerea feței drepte', fold, underside, 10, 32, .004)
    seam('Buza petrecerii', [fold(.90,v) for v in samples(0,1,50)], .0038, binding)
    for s in (-1,1):
        for i in range(14):
            v = .112+i*.049
            a = s*(.74+.12*v)+.035*sin(v*9)
            seam('Cusătura foii laterale', [body(a-.024,v,.0044),body(a+.018,v+.014,.0049)], .0011, binding)
    for v in (.58,.76):
        l, r = fold(.52,v), body(edge(v)+.37,.083+.82*v,.0045)
        a = l + Vector((-.016,.008,.004))
        b = a + Vector((.004,-.027,0))
        seam('Căluș cioplit', [a,b], .0061, toggle)
        seam('Găitanul prins în tiv', [r,r+Vector((-.006,.007,.008)),a+Vector((.003,-.008,.009)),
                                      b+Vector((.005,.006,.008)),r+Vector((-.004,-.006,.007)),r], .0024, braid)


def export(build, name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    objects = list(bpy.context.scene.objects)
    assert objects and all(o.type in {'MESH','CURVE'} for o in objects)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    bpy.context.object.name = name.split('.')[0]
    result = bpy.ops.export_scene.gltf(filepath=str(DEST / name), export_format='GLB',
                                       export_yup=True, export_animations=False,
                                       export_apply=True)
    assert result == {'FINISHED'}


if __name__ == '__main__':
    export(cap, 'basma.glb')
    export(outer, 'haina.glb')
