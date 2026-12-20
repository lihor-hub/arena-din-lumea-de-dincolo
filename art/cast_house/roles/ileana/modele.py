"""Sursă de modelare originală. Rulare cu Python care are modulul bpy (Blender 4.5)."""
from math import cos, sin, pi, tau
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent


def v(p):
    return Vector(p)


def mat(name, hx, rough=.78):
    def linear(c):
        n = int(c, 16) / 255
        return n / 12.92 if n <= .04045 else ((n + .055) / 1.055) ** 2.4

    m = bpy.data.materials.new(name)
    m.diffuse_color = (*[linear(hx[i:i+2]) for i in (0, 2, 4)], 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = m.diffuse_color
    bsdf.inputs['Roughness'].default_value = rough
    return m


def mesh(name, verts, faces, material, thick=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    data.update()
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    data.materials.append(material)
    for p in data.polygons:
        p.use_smooth = True
    if thick:
        solid = ob.modifiers.new('Dosul și tăietura pânzei', 'SOLIDIFY')
        solid.thickness = thick
        solid.offset = 0
    return ob


def grid(name, surface, material, rows, cols, thick=.002):
    p = [surface(i / rows, j / cols) for i in range(rows + 1) for j in range(cols + 1)]
    f = []
    for i in range(rows):
        for j in range(cols):
            k = i * (cols + 1) + j
            f.append((k, k+cols+1, k+cols+2, k+1))
    return mesh(name, p, f, material, thick)


def cord(name, path, radius, material, sides=8):
    pts = list(map(v, path))
    rot = v((0, 0, 1))
    rings = []
    for i, p in enumerate(pts):
        axis = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized()
        if abs(axis.dot(rot)) > .995:
            rot = v((1, 0, 0))
        normal = axis.cross(rot).normalized()
        cross = axis.cross(normal)
        size = radius[i] if isinstance(radius, list) else radius
        rings += [p + size * (cos(k*tau/sides)*normal + sin(k*tau/sides)*cross) for k in range(sides)]
    faces = [tuple(reversed(range(sides)))]
    for i in range(len(pts)-1):
        for j in range(sides):
            a = i * sides + j
            b = i * sides + (j + 1) % sides
            faces.append((a, b, b+sides, a+sides))
    faces.append(tuple(range(len(rings)-sides, len(rings))))
    return mesh(name, rings, faces, material)


def furl(name, start, end, width, material, curl, round_tip=False):
    start, end = v(start), v(end)
    across = (end - start).cross(v((0, 0, 1))).normalized()
    outward = v((0, 0, 1))

    def surface(t, u):
        w = (sin(pi*t)**(.55 if round_tip else .90)) * .96 + .04
        s = 2*u - 1
        return start.lerp(end, t) + across*(s*width*w) + outward*(curl*t*t + width*.55*(1-s*s)*w)

    grid(name, surface, material, 12, 6, .0014)


def export(filename):
    groups = {}
    for ob in list(bpy.context.collection.objects):
        groups.setdefault(ob.data.materials[0], []).append(ob)
        bpy.context.view_layer.objects.active = ob
        for mod in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for material, objects in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in objects:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        objects[0].name = material.name
    bpy.ops.export_scene.gltf(filepath=str(ROOT / filename), export_format='GLB',
                              export_yup=True, export_apply=True, export_extras=False,
                              export_cameras=False, export_lights=False)


def head():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stalk = mat('Mlajă cenușie îmbrăcată în fir', '527e77')
    binding = mat('Fașă albă tocită de purtare', 'bac7b5')
    yarn = mat('Surfilare de in', 'd4d9c5')
    petal = [mat('Albul lunii', 'd9e3ce'), mat('Dos rece de petală', '9dbbb4'), mat('Miez uscat', 'c5ad7f')]
    hair = [mat('Șuviță argintie în umbră', '8c8e8d'), mat('Șuviță argintie', 'aeafab')]

    # Peste suportul cununii vechi: cusătură continuă jos, deschidere numai între vârfuri.
    def wrap(t, u):
        a = (t-.5)*tau
        angle = u*tau
        fullness = 1 - .73*min(1, max(0, (abs(a)-1.96)/.57))
        c, s = cos(angle), sin(angle)
        r = .138 + .039*fullness*abs(c)**.63*(1 if c > 0 else -1)
        return (r*sin(a), .228 + .004*sin(a*5)*fullness + .041*fullness*abs(s)**.65*(1 if s > 0 else -1), r*cos(a))

    grid('Fașă căptușită a cununii', wrap, binding, 74, 20)
    for level in (.14, .87):
        cord('Margine răsucită', [wrap(k/74, level) for k in range(75)], .0028, stalk)
    for i in range(4, 70):
        t = i / 74
        cord('Pas de cusătură', [wrap(t+.0018*j, .86+.068*j) for j in range(5)], .00135, yarn, 5)

    for a, reach, phase in [(-1.38,.059,.3),(-1.05,.076,.1),(-.74,.092,.7),(-.47,.102,.4),
                            (.46,.074,.2),(.76,.088,.9),(1.05,.062,.5),(1.42,.044,.4)]:
        root = v((.145*sin(a), .250 + .008*sin(a*4), .147*cos(a)))
        center = root + v((.034*sin(a),reach,.010+.013*cos(a)))
        cord('Tijă curbată', [root, root.lerp(center,.45) + v((0,0,.008)), center],
             [.0048,.0036,.0032], stalk)
        leaf = root.lerp(center, .36)
        furl('Frunză de sprijin', leaf, leaf + v((.029*sin(a),.039,.016)), .009, stalk, -.003)
        for j in range(6):
            th = j*tau/6 + phase
            size = (.022 if j % 2 == 0 else .027) * (.8 + .2*reach/.09)
            across = v((cos(a), .0, -sin(a)))
            p = center + across*(cos(th)*size) + v((0,sin(th)*size,.0018*j))
            furl('Petală adâncită', center, p, .0105, petal[j%2], -.008 if j % 2 else .003, True)
        cord('Inimă răsucită', [center + v((0,-.006,.010)), center + v((.002,.007,.013))],
             [.0068,.0048], petal[2])

    for sign, length in [(-1,.036),(1,.075)]:
        # Bucla marchează literalmente capătul răsucit, fără a traversa golul.
        def loop(t):
            a = t*tau
            return (sign*(.063+.012*cos(a)), .267+.012*sin(a), .157+.007*sin(a))

        cord('Capătul întors al cununii', [loop(k/16) for k in range(17)], .0034, yarn)
        def forelock(t, u):
            s = (u-.5)*2
            x = sign*(.100+.026*sin(pi*t*.68)+.016*t + s*.018*(sin(pi*t)**.66+.05))
            y = .265 + (length-.265)*t
            z = .088-.032*t*t + s*.022*(1-t) + .012*sin(pi*t)*(1-s*s) + .002*cos(s*10)
            return x,y,z

        grid('Șuviță netezită după tâmplă', forelock, hair[0], 24, 16, .006)
        for u in (.19,.42,.68,.82):
            cord('Direcția firelor periate', [v(forelock(k/24,u))+v((0,0,.002)) for k in range(25)], .0013, hair[1], 6)
    export('cununa.glb')


def garment():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth = mat('Pânză deasă, acoperitoare', '6a9994')
    yarn = mat('Tiv întors, deschis', 'b9c9ad')
    dye = mat('Dosul și șnurul de prindere', '416e69')

    def scarf(t, u):
        x = -.069 + .165*t + (u-.5)*(.127-.065*t)
        y = .564-.468*t+.013*sin(u*pi)+.012*sin(t*4.4)-.046*(1-t)*(1-u)
        z = .183 - .040*((x/.15)**2) + .013*sin(u*pi) + .005*sin(t*10+u*18) - .069*(1-t)**13
        return x, y, z

    grid('Foaie pe bie, adunată sub brâu', scarf, cloth, 28, 12, .0036)
    for u in (0,1):
        cord('Tivul eșarfei', [scarf(i/28,u) for i in range(29)], .003, yarn)
    for j in (2,4,8):
        cord('Cusătură longitudinală', [scarf(i/25,j/10) for i in range(26)], .00135, dye, 6)

    def sash(t, u):
        a = (t-.5)*3.1
        return (.162*sin(a),.073+(u-.5)*.064+.017*sin(a+.45),.159*cos(a)+.03)

    grid('Brâu pliabil cu margini suprapuse', sash, dye, 30, 7, .0038)
    for u in (.15,.79):
        cord('Fir alb în brâu',[sash(k/28,u) for k in range(29)], .00225, yarn)
    for j in range(2):
        pos = v(sash(.69, .66))
        cord('Capăt de brâu trecut prin buclă', [pos+v((.012*cos(i*tau/18+j),.016*sin(i*tau/18),.018)) for i in range(19)], .005, cloth)
    export('esarfa.glb')


def skirt():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette = [mat('Foaie expusă, verde de lac stins', '638d89'), mat('Foaie de sub tiv', '9fb9a9'),
               mat('Tiv întunecat de rouă', '3b6660'), mat('Surfil pe muchie', 'c3d6c6')]
    for j in (0,1):
        def panel(t, u):
            edge = -1.02 if j else -.14
            a = edge + (u-.5)*(.48 if j else 1.23)*(1+.24*t) + .29*t
            y = .046 - t*(.617 if j else .704) + t*t*(.10*sin(u*pi+.55)+.034*sin(u*8.1))
            wave = .009*sin(u*24.3+t*4) + .005*cos(t*6-u*18.3)
            x = (.139+.132*t+wave)*sin(a)
            z = (.162+.127*t+wave)*cos(a) + .043 + .014*t - .016*j
            return x,y,z

        grid('Foaie tăiată pe clin', panel, palette[j], 28, 32, .003)
        grid('Tiv întors puțin mai închis', lambda t,u: v(panel(.938+t*.061,u))+v((0,0,.003)),
             palette[2], 4, 32, .0016)
        for u in (0,1):
            cord('Margine cusută', [panel(i/30,u) for i in range(31)], .0029, palette[3])
        cord('Cusătură transversală', [v(panel(.959,i/42))+v((0,0,.005)) for i in range(43)], .0017, palette[3])
    export('foi.glb')


if __name__ == '__main__':
    head()
    garment()
    skirt()
