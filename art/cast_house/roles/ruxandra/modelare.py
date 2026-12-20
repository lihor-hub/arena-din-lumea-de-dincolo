"""Modele originale pentru Ruxandra. Toate coordonatele sunt în metri, Y în sus."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def culoare(rgb):
    srgb = [int(rgb[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in srgb]


def material(nume, rgb, rugozitate=.88, metal=0, fibră=False):
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = (*culoare(rgb), 1)
    mat.use_nodes = True
    principal = mat.node_tree.nodes.get('Principled BSDF')
    principal.inputs['Base Color'].default_value = mat.diffuse_color
    principal.inputs['Roughness'].default_value = rugozitate
    principal.inputs['Metallic'].default_value = metal
    if fibră:
        nuanță = mat.node_tree.nodes.new('ShaderNodeVertexColor')
        nuanță.layer_name = 'Fibră'
        mat.node_tree.links.new(nuanță.outputs['Color'], principal.inputs['Base Color'])
    return mat


def xyz(p):
    x, y, z = p
    return Vector((x, -z, y))


def plasă(nume, points, faces, mat, tones=None):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([xyz(p) for p in points], [], faces)
    mesh.update()
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(mat)
    if tones is not None:
        attr = mesh.color_attributes.new(name='Fibră', type='FLOAT_COLOR', domain='POINT')
        rgb = mat.diffuse_color[:3]
        for el, shade in zip(attr.data, tones):
            el.color = (*[min(1.0, c * shade) for c in rgb], 1)
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def grosime(obj, thickness):
    bpy.context.view_layer.objects.active = obj
    shell = obj.modifiers.new('Dosul și tăietura pânzei', 'SOLIDIFY')
    shell.thickness = thickness
    shell.offset = -1
    bpy.ops.object.modifier_apply(modifier=shell.name)
    normals = bmesh.new()
    normals.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(normals, faces=list(normals.faces))
    normals.to_mesh(obj.data)
    normals.free()


def foaie(nume, formă, mat, nu, nv, thickness=.0035):
    grid, tones, faces = [], [], []
    for j in range(nv + 1):
        for i in range(nu + 1):
            u, v = i / nu, j / nv
            grid.append(formă(u, v))
            weft = .05 * sin(61*u+3*sin(v*13)) * cos(v*69)
            wear = .07 * cos(v*12+sin(u*14)) + .05 * sin(u*33-v*9)
            tones.append(1+weft+wear)
            if i < nu and j < nv:
                a = j*(nu+1)+i
                faces.append((a, a+1, a+nu+2, a+nu+1))
    obj = plasă(nume, grid, faces, mat, tones)
    grosime(obj, thickness)


def șnur(nume, points, radius, mat, sides=8):
    points = [Vector(p) for p in points]
    rings, faces = [], []
    for i, p in enumerate(points):
        tangent = (points[min(len(points)-1, i+1)]-points[max(0, i-1)]).normalized()
        axis = Vector((0,0,1)) if abs(tangent.z) < .92 else Vector((1,0,0))
        side = tangent.cross(axis).normalized()
        normal = tangent.cross(side)
        size = radius if isinstance(radius, (int,float)) else radius[i]
        rings.extend(p + size * (side*cos(k*tau/sides)+normal*sin(k*tau/sides))
                     for k in range(sides))
        if i:
            a = (i-1)*sides
            for k in range(sides):
                nxt = (k+1)%sides
                faces.append((a+k,a+nxt,a+sides+nxt,a+sides+k))
    faces.extend((tuple(reversed(range(sides))), tuple(range(len(rings)-sides, len(rings)))))
    plasă(nume, rings, faces, mat)


def cusături(points, mat, radius=.00095):
    for i in range(0, len(points)-1, 2):
        șnur('Pas de cusătură', points[i:i+2], radius, mat, 5)


def exportă(filename):
    # Unește cusăturile cu același material pentru puține apeluri de desen.
    grupuri = {}
    for obj in bpy.context.collection.objects:
        grupuri.setdefault(obj.data.materials[0], []).append(obj)
    for mat, grup in grupuri.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in grup:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = grup[0]
        if len(grup) > 1:
            bpy.ops.object.join()
        grup[0].name = mat.name
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / filename), export_format='GLB', use_selection=True,
        export_yup=True, export_animations=False, export_vertex_color='ACTIVE',
    )
    bpy.ops.object.delete(use_global=False)


def pieptănătură():
    lână = material('Lână afumată, bandă de creastă', '596461', fibră=True)
    margine = material('Lizieră brună', '302f2a')
    ață = material('Fir de in ceruit', 'ac9674')

    # Raze măsurate la montaj pe calota canonică, 49 de unghiuri × 7 înălțimi, mm.
    raze = (
        (123, 123, 123, 123, 123, 123, 123),
        (126, 127, 128, 128, 128, 127, 126),
        (119, 121, 122, 124, 125, 127, 127),
        (122, 122, 122, 121, 121, 121, 121),
        (123, 124, 125, 126, 127, 127, 127),
        (118, 118, 120, 121, 122, 123, 123),
        (120, 120, 120, 120, 120, 120, 119),
        (121, 122, 123, 123, 124, 124, 123),
        (115, 116, 117, 118, 118, 119, 120),
        (117, 116, 116, 116, 115, 115, 115),
        (119, 120, 120, 119, 119, 119, 118),
        (116, 117, 117, 118, 118, 118, 119),
        (113, 114, 115, 115, 115, 116, 116),
        (115, 115, 115, 115, 116, 116, 117),
        (117, 117, 117, 117, 118, 118, 119),
        (120, 120, 119, 120, 120, 120, 120),
        (132, 132, 132, 131, 131, 129, 129),
        (129, 130, 131, 132, 133, 134, 135),
        (141, 141, 140, 139, 138, 136, 135),
        (140, 138, 138, 140, 141, 142, 142),
        (129, 141, 144, 145, 144, 141, 137),
        (130, 129, 129, 141, 138, 137, 138),
        (130, 130, 129, 143, 144, 142, 138),
        (131, 130, 129, 139, 138, 138, 139),
        (131, 130, 129, 146, 142, 138, 134),
        (131, 130, 142, 143, 144, 143, 140),
        (146, 144, 141, 140, 139, 139, 139),
        (148, 147, 146, 144, 142, 139, 137),
        (142, 144, 145, 145, 145, 143, 140),
        (142, 140, 138, 137, 137, 138, 138),
        (140, 141, 141, 140, 138, 136, 133),
        (132, 134, 135, 136, 137, 136, 134),
        (124, 124, 125, 127, 129, 130, 130),
        (123, 122, 121, 120, 120, 120, 121),
        (122, 121, 120, 119, 118, 117, 116),
        (119, 119, 118, 118, 117, 116, 116),
        (117, 118, 118, 118, 118, 118, 118),
        (116, 117, 117, 117, 117, 117, 118),
        (115, 115, 116, 116, 116, 116, 116),
        (115, 115, 114, 114, 114, 114, 114),
        (122, 121, 120, 119, 118, 118, 118),
        (121, 122, 123, 122, 122, 122, 121),
        (120, 119, 119, 118, 118, 117, 117),
        (126, 125, 124, 123, 122, 121, 121),
        (123, 124, 125, 125, 126, 125, 125),
        (122, 122, 122, 122, 122, 122, 122),
        (127, 127, 127, 126, 125, 124, 123),
        (122, 124, 126, 127, 128, 128, 128),
        (123, 123, 123, 123, 123, 123, 123),
    )

    def bandă(u,v):
        a = (u-.5)*tau
        front = max(0,cos(a))
        low = .133+.073*front**.68+.013*sin(a)-.009*sin(2*a)
        high = low+.041-.011*front+.004*sin(a)
        i,j = min(47,int(u*48)), min(5,int(v*6))
        fu,fv = u*48-i,v*6-j
        row1,row2 = raze[i],raze[i+1]
        r = (1-fu)*(row1[j]*(1-fv)+row1[j+1]*fv)+fu*(row2[j]*(1-fv)+row2[j+1]*fv)
        radius = .001*r+.010+.010*front**3+.0015*sin(pi*v)+.001*cos(a*7)
        return sin(a)*radius, low+(high-low)*v, -.015+cos(a)*radius

    foaie('Bandă de lână petrecută în spate', bandă, lână, 96, 12, .005)
    for v in (.04,.92):
        șnur('Margine rulată', [bandă(i/120,v) for i in range(121)], .0023, margine)
        cusături([Vector(bandă(i/180,v*.91+.028)) + Vector((.001*sin(i*tau/180-pi),0,
                         .001*cos(i*tau/180-pi))) for i in range(181)], ață, .00065)

    # Capătul petrecut formează un pliu scurt la ceafă, sub muchia celei de-a doua foi.
    def pliu(u,v):
        base = Vector(bandă(.09+.115*u,.09+.79*v))
        outward = Vector((base.x,0,base.z+.015)).normalized()
        base += outward*(.003+.010*sin(pi*u)*sin(pi*v))
        base.y += .011*sin(pi*u)*v
        return base

    foaie('Capăt de bandă băgat sub lizieră', pliu, lână, 20, 12, .004)
    șnur('Muchia pliului', [pliu(i/32,.9) for i in range(33)], .0018, margine)
    # Trei împunsături mai grele prind locul ros deasupra urechii.
    for i in range(3):
        at = .705+i*.012
        ends = [Vector(bandă(at,.25))+Vector((.003,0,0)),
                Vector(bandă(at+.012,.72))+Vector((.003,0,0))]
        șnur('Cusătură de întărire la tâmplă', ends, .0014, ață)
    # Împletitura își păstrează căderea; câte o înfășurare prinde vârful fiecărei cozi.
    for side in (-1,1):
        for i in range(3):
            y = -.103-i*.004
            mid = Vector((side*.127,y,.078+.0016*i))
            pts = [mid+Vector((.010*cos(a*tau/20), .0015*cos(a*tau/20), .010*sin(a*tau/20)))
                   for a in range(21)]
            șnur('Ață la capătul cozii', pts, .0014, margine)
    exportă('pieptanatura.glb')


def haină():
    postav = material('Postav albastru pentru vânt', '526f79', fibră=True)
    tiv = material('Tiv întors, postav închis', '293e46')
    pânză = material('Peticul de lână pentru oglindă', 'ba9e72', fibră=True)
    dos = material('Dosul peticului', '94775a')
    fir = material('Ață de in răsucită', 'c5b398')
    corn = material('Nasture cioplit din corn', '49382d', .51)
    piele = material('Piele îndoită și întărită la margine', '5e493b', .73, fibră=True)

    def piept(u,v):
        # Foi petrecute de la partea adăpostită a gâtului către muchia hainei.
        min_x = -.111-.046*sin(pi*v)
        max_x = .133+.040*sin(pi*v)-.062*v**4
        x = min_x+(max_x-min_x)*u
        y = .076+.503*v+.019*sin(pi*u)*v-.044*u**3*v**8
        center = .143+.045*sin(pi*v)-.055*v**8
        z = center - (.062+.021*v)*((x-.013)/.16)**2
        z += .004*sin(u*20-v*4)*sin(pi*v)+.002*cos(u*34+v*8)
        return x,y,z

    foaie('Apărătoare din postav petrecut pe piept', piept, postav, 42, 38, .006)
    șnur('Tiv sub brâu', [piept(i/60,0) for i in range(61)], .003, tiv)
    for bound in (0,1):
        points = [piept(bound,i/60) for i in range(61)]
        șnur('Tiv întors pe dos', points, .0045, tiv)
        cusături([Vector(piept(.026 if bound == 0 else .976,i/74)) + Vector((0,0,.002))
                   for i in range(75)], fir, .0010)

    # Cute scurte pleacă din tighele și urmăresc căderea postavului.
    for u in (.115,.87):
        points = [Vector(piept(u+.018*sin(i/20*pi),.11+i*.020))+Vector((0,0,.002))
                  for i in range(21)]
        șnur('Muchie de cută întărită', points, [.001+.0015*sin(i*pi/20) for i in range(21)], tiv)

    def chingă(u,v):
        # Continuarea chingii de la funie, trecută peste apărătoare și pe sub petic.
        spread = .081
        center = .115+.764*v
        x,y,z = piept(center+(u-.5)*spread,.947-.832*v)
        z += .009-.018*v**9+.003*sin(pi*u)-.015*exp(-((y-.305)/.048)**4)
        return x,y,z

    foaie('Chinga funiei peste foaia de postav', chingă, piele, 12, 48, .004)
    cusături([Vector(chingă(.1,i/70))+Vector((0,0,.001)) for i in range(71)], fir, .00065)
    cusături([Vector(chingă(.9,i/70))+Vector((0,0,.001)) for i in range(71)], fir, .00065)

    def guler(u,v):
        a = -.70+3.3*u
        y = .542+.080*v-.028*sin(a)**2-.013*v*sin(a)
        return sin(a)*(.091-.019*v), y, cos(a)*(.109-.041*v)-.005

    foaie('Guler ridicat pe partea vântului', guler, postav, 40, 16, .005)
    șnur('Tivul gulerului', [guler(i/50,1) for i in range(51)], .004, tiv)

    def petic(u,v):
        # Pânza dublată iese de sub punte. Un capăt s-a subțiat prin ștergere.
        x = -.040+.118*u+.014*v
        y = .251+.121*v-.027*u+.006*sin(2*pi*u)*sin(pi*v)
        z = .175+.025*sin(pi*u)**.6+.012*sin(pi*v)+.004*sin(14*u+9*v)
        return x,y,z

    foaie('Petic împăturit, cu un colț tocit', petic, pânză, 32, 24, .005)
    șnur('Îndoitură de lână moale', [petic(i/40,.965) for i in range(41)], .003, dos)
    cusături([Vector(petic(.08,.10+i*.019)) + Vector((0,0,.003)) for i in range(35)], fir)
    cusături([Vector(petic(.08+i*.022,.091)) + Vector((0,0,.003)) for i in range(36)], fir)
    for center, y, length in ((.040,.299,.165), (.035,.437,.089)):
        def punte(u,v):
            x = center+length*(u-.5)
            yy = y-.016*(u-.5)+.018*(v-.5)
            z = .161 + .059*sin(pi*u)**.77 - .007*cos(pi*(v-.5))
            return x, yy, z
        foaie('Punte de prindere din postav întărit', punte, postav, 28, 8, .007)
        for v in (.11,.89):
            cusături([Vector(punte(i/32,v)) + Vector((0,0,.002))
                       for i in range(33)], fir, .00075)
        pts = [(center-.057 + i*.006,y+.0025*sin(i*pi/4), .211+.006*sin(i*pi/8))
               for i in range(9)]
        șnur('Nasture alungit din corn', pts, [.002,.004,.006,.007,.007,.007,.006,.004,.002], corn)
        șnur('Cheotoare', [(center-.029+.010*cos(i*tau/24),y+.015*sin(i*tau/24),.217)
                           for i in range(25)], .0023, tiv)
    exportă('haina.glb')


bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
pieptănătură()
haină()
