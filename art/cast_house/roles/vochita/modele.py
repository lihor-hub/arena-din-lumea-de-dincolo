"""Modele originale, în coordonate Godot; se rulează cu Python + bpy 4.5."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def material(name, hex_rgb, roughness=.86, weave=0):
    m = bpy.data.materials.new(name)
    rgb = [linear(int(hex_rgb[i:i+2], 16) / 255) for i in (0, 2, 4)]
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Roughness'].default_value = roughness
    if weave:
        side = 256
        image = bpy.data.images.new(name + ' · țesătură', side, side, alpha=False)
        ink = [int(hex_rgb[i:i+2], 16) / 255 for i in (0, 2, 4)]
        pix = []
        for y in range(side):
            for x in range(side):
                f = 1 + .038 * sin(x * tau / 8) * sin(y * tau / 8) + .038 * sin((2*x-y) * tau / 32)
                f += .023 * sin(x * tau / 32) * sin(y * tau / 64)
                pix.extend((*[c * f for c in ink], 1))
        image.pixels.foreach_set(pix)
        image.update()
        image.pack()
        image.colorspace_settings.name = 'sRGB'
        tex = m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image = image
        m.node_tree.links.new(tex.outputs['Color'], p.inputs['Base Color'])
    return m


def xyz(p):
    x, y, z = p
    return x, -z, y


def sheet(name, mat, fn, nu, nv, thickness=0, reverse=False, repeats=(1, 1), looped=False):
    """Pânză parametrizată: UV pentru urzeală și bătătură; dos cu grosime."""
    coords = [(u / nu, v / nv) for v in range(nv + 1) for u in range(nu + 1)]
    faces = []
    for v in range(nv):
        for u in range(nu):
            a = v * (nu + 1) + u
            quad = (a, a + 1, a + 2 + nu, a + 1 + nu)
            faces.append(quad[::-1] if reverse else quad)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([xyz(fn(u, v)) for u, v in coords], [], faces)
    mesh.update()
    uv = mesh.uv_layers.new()
    for loop in mesh.loops:
        u, v = coords[loop.vertex_index]
        uv.data[loop.index].uv = (u * repeats[0], v * repeats[1])
    if looped:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=.00003)
        bm.to_mesh(mesh)
        bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = True
    if thickness:
        mod = obj.modifiers.new('Dosul pânzei', 'SOLIDIFY')
        mod.offset = -1
        mod.thickness = thickness
    return obj


def thread(name, mat, paths, radius, sides=5):
    """Fire și muchii rulate ca plasă unică pe material."""
    verts, faces = [], []
    for path in paths:
        path = [Vector(xyz(p)) for p in path]
        start = len(verts)
        for i, p in enumerate(path):
            axis = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
            ref = Vector((0, 1, 0)) if abs(axis.y) < .96 else Vector((0, 0, 1))
            x = axis.cross(ref).normalized()
            y = axis.cross(x)
            for j in range(sides):
                a = j * tau / sides
                verts.append(p + radius * (cos(a)*x + sin(a)*y))
        for i in range(len(path) - 1):
            for j in range(sides):
                a = start + sides * i
                k = (j + 1) % sides
                faces.append((a+j, a+k, a+k+sides, a+j+sides))
        faces.extend((tuple(start+j for j in reversed(range(sides))),
                      tuple(len(verts)-sides+j for j in range(sides))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = len(poly.vertices) == 4


def add(p, d):
    return tuple(a + b for a, b in zip(p, d))


def interval(a, b, t):
    return a * (1 - t) + b * t


def export(name):
    assert bpy.context.collection.objects and all(o.type == 'MESH' for o in bpy.context.collection.objects)
    result = bpy.ops.export_scene.gltf(filepath=str(DEST / name), export_format='GLB', export_apply=True)
    assert result == {'FINISHED'} and (DEST / name).stat().st_size < 6 * 1024**2
    for obj in list(bpy.context.collection.objects):
        bpy.data.objects.remove(obj, do_unlink=True)


def basma():
    inul = material('In cenușiu · basma', '756964', weave=1)
    margine = material('In dublat · margine', '65544e')
    ata = material('Fir de in nălbit domol', 'a79181')
    par = material('Păr castaniu · tâmple', '573b32', .72)
    suvita = material('Păr castaniu · cărarea netezită', '67473a', .72)

    def cap(u, v):
        a = (u-.5)*tau
        s, c = sin(a), cos(a)
        lift = sin(v*pi/2)
        # Marginea cade peste tâmpla stângă; pliseul începe mai sus, după tiv.
        rim = .163 + .045*c + .010*s - .005*cos(2*a)
        y = interval(rim, .295, lift)
        lat = cos(max(0, (y-.211)/.084)*pi/2)**.78
        fold = (.0028*cos(9*a+.62*sin(a*3))+.0015*sin(14*a)) * lat
        pleat = .011 * max(0,c)**2 * exp(-((y-.242)/.026)**2)
        radius = (.160 + .017*max(0,c) + .008*max(0,-c))*lat + fold + pleat
        return (radius*s - .008*lift**3, y + .002*sin(4*a)*lat*lift, -.009 + radius*c)

    sheet('Basma adunată', inul, cap, 128, 28, .003, repeats=(5, 2.5), looped=True)
    thread('Margine răsucită', margine, [[cap(i/144, .003) for i in range(145)]], .0036, 7)
    thread('Tighele de jur împrejur', ata, [[add(cap((i+k*.28)/64, .037),
                (.0014*sin((i/64-.5)*tau),.001,.0014*cos((i/64-.5)*tau)))
                                             for k in range(3)] for i in range(64)], .00080)
    # Părul încadrând fruntea, nu fața animată: capetele intră sub basma la tâmplă.
    for side in (-1, 1):
        def lock(u, v):
            x = -.019 + side*(.135 if side > 0 else .108)*u
            y = .217 - (.036 if side > 0 else .047)*u**1.25 + .010*sin(pi*u)
            height = .021*sin(pi*u)**.45 + .001
            z = .149 - .069*u**2.5 + .003*sin(pi*u)
            return (x + .005*v*side*sin(pi*u), y + v*height,
                    z + .007*sin(pi*v)*sin(pi*u))

        sheet(f'Tâmplă pieptănată {side}', par, lock, 28, 8, .003, reverse=(side < 0))
        thread(f'Fire strânse {side}', suvita,
               [[add(lock(i/24, v), (0,0,.0018)) for i in range(2, 24)] for v in (.23,.49,.75)], .00073)
    export('basma.glb')


def sal():
    lana = material('Lână cenușie de prună', '71626d', weave=1)
    dublura = material('Dosul și întoarcerea șalului', '594b57', weave=1)
    fir = material('Surfilare de lână', '93828c')
    inul = material('In spălat · scutec', 'dbc7a6', weave=1)
    tiv = material('Tiv întors · in spălat', 'b5a084')
    galben = material('Puf de floare · ocru', 'a97339')
    vegetal = material('Tulpină stinsă', '737449')
    ros = material('Firul rămas slobod', '925044')

    def wrap(u, v):
        a = (u-.5)*tau
        c, s = cos(a), sin(a)
        front = max(0, c)
        base = .313 if c > 0 else .326
        end_y = interval(base, .597, abs(s)**1.10) - .024*s*front
        rim = .169 + .017*abs(s)**1.47 if c > 0 else .143 + .043*abs(s)**1.47
        f = sin(v*pi/2)**.77
        ripples = .0031*sin(12*a+2*v) + .0018*cos(19*a-6*v)
        radius = interval(.093 + .010*front, rim, f) + ripples*f
        y = interval(.601 - .031*front, end_y, v) + .46*ripples*f
        return (s*radius, y, -.009 + c*radius)

    sheet('Șal scurt așezat pe umeri', lana, wrap, 104, 36, .004, True, (6, 2.8), looped=True)
    thread('Tivul gros al șalului', dublura, [[wrap(i/144,1) for i in range(145)]], .005, 8)
    thread('Margine surfilată', fir, [[add(wrap((i+k*.27)/86,.967), (0,.0005,.002*cos((i/86-.5)*tau)))
                                      for k in range(3)] for i in range(86)], .0009)

    def overlap(u, v):
        a = .5 + (-.040 + u*.089) * (v*.80+.20) - .079*v
        return add(wrap(a, .12 + v*.79 + .02*v*u), (0,0,.0055+.012*sin(pi*u)*sin(pi*v)))

    sheet('Petrecerea oblică peste piept', lana, overlap, 18, 30, .004, True, (1.3, 2.4))
    thread('Muchia petrecută', dublura, [[overlap(1,i/32) for i in range(33)]], .0031, 7)

    def scutec(u, v):
        x = -.075 + u*.108 + v*.034
        y = .358 + (.069+ .030*u)*v + .016*u + .007*cos(u*pi)*v*v
        z = .170 + .011*v + .010*sin(pi*u) - .013*max(0,1-2*v)**2 + .004*cos(3*u*pi+.8*v)
        return (x, y, z)

    sheet('Colț de scutec împăturit sub șal', inul, scutec, 22, 24, .004, repeats=(1.9,1.9))
    thread('Buză dublă de pânză', tiv, [[scutec(i/40,1) for i in range(41)],
                                       [scutec(1,i/30) for i in range(3,31)]], .0024, 7)

    def pliu(u,v):
        x,y,z = scutec(u,.025)
        return (x + .012*(u-.5), y+.012*v-.022*(1-v), z + .005*sin(pi*v)+.002)

    sheet('Îndoitură de lână peste scutec', lana, pliu, 32, 10, .005, repeats=(1.75,.6))
    thread('Îndoitură presată', dublura, [[pliu(i/32,.97) for i in range(33)]], .0024, 7)

    def on(u, v):
        return add(scutec(u,v), (0,0,.0029))

    thread('Împunsături la tivul scutecului', tiv,
           [[on(.069+i*.065,.909), on(.102+i*.065,.915)] for i in range(13)], .00135, 6)
    thread('Fir desfăcut de la ultima împunsătură', ros,
           [[on(.872,.908),on(.933,.910),on(.984,.929),(.065,.461,.181),(.076,.455,.178),
             (.078,.443,.176),(.072,.435,.174)]], .00165, 7)
    stems, blooms = [], []
    for u,v,scale in [(.29,.64,1),(.48,.70,.85),(.66,.65,.95)]:
        stems.append([on(u-.13*scale,v-.31*scale), on(u-.033*scale,v-.21*scale), on(u,v)])
        stems.append([on(u-.04,v-.225), on(u+.078,v-.139)])
        for i in range(5):
            a = i*tau/5
            blooms.append([on(u,v),on(u+.082*scale*cos(a),v+.082*scale*sin(a))])
    thread('Tulpini cusute', vegetal, stems, .0015, 6)
    thread('Trei flori galbene cusute', galben, blooms, .00215, 6)
    export('sal-cu-scutec.glb')


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    basma()
    sal()
