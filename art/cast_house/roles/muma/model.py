"""Modele originale, coordonate de montaj Godot. Reexport: python model.py (bpy 4.5)."""
from math import cos, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def culoare(name, hex_rgb, roughness=.86):
    rgb = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    linear = tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055)**2.4 for x in rgb)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*linear, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = mat.diffuse_color
    bsdf.inputs['Roughness'].default_value = roughness
    return mat


scoarta = culoare('Scoarță adâncă', '594333')
muchie = culoare('Muchie veche', '84634a')
miez = culoare('Fibră aburită', 'c5a374')
obraz = culoare('Lemn neted la obraz', 'ae875e')
par = culoare('Rădăcină spălăcită', '9c9587')
par_umbra = culoare('Rădăcină udă', '71685e')
rasina = culoare('Rășină mată', 'ad7845', .62)
piatra = culoare('Piatră udă de făgaș', '5c635f')
despic = culoare('Față proaspăt despicată', '8b8b7c')
ace = culoare('Ace de brad, față', '3b583d')
ace_lumina = culoare('Vârfuri tinere', '7b935a')
pamant = culoare('Humă sub mușchi', '454439')


def mesh(name, verts, faces, mats, slots=None, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    for mat in mats:
        data.materials.append(mat)
    for i, face in enumerate(data.polygons):
        face.use_smooth = smooth and len(face.vertices) <= 4
        if slots is not None:
            face.material_index = slots[i]
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def volum(name, rings, mats, pattern=lambda r, i: 0, smooth=False):
    n = len(rings[0])
    faces = [tuple(reversed(range(n)))]
    slots = [0]
    for r in range(len(rings) - 1):
        for i in range(n):
            a, b = r*n+i, r*n+(i+1) % n
            faces.append((a, b, b+n, a+n))
            slots.append(pattern(r, i))
    faces.append(tuple(range((len(rings)-1)*n, len(rings)*n)))
    return mesh(name, [v for ring in rings for v in ring], faces, mats, slots + [0], smooth)


def nervura(name, points, radii, mats, n=7, ridge=0.0, smooth=False, axis=(0, 0, 1)):
    points = [Vector(p) for p in points]
    rings = []
    for i, (p, width) in enumerate(zip(points, radii, strict=True)):
        w, d = (width, width) if isinstance(width, (int, float)) else width
        tangent = (points[min(i+1, len(points)-1)] - points[max(i-1, 0)]).normalized()
        across = tangent.cross(Vector(axis)).normalized()
        if across.length < .01:
            across = tangent.cross(Vector((1, 0, 0))).normalized()
        out = across.cross(tangent)
        rings.append([p + across * (w*cos(k*tau/n)*(1+ridge*sin(k*7.8+i*.8)))
                      + out * (d*sin(k*tau/n)) for k in range(n)])
    return volum(name, rings, mats, lambda r, k: int(len(mats)>1 and k in (0, 3)), smooth)


def chip():
    # Rotim după orientarea fizionomiei din Looks.face, nu după cameră.
    a = .78
    def to_socket(p):
        x,y,z = p
        return (x*cos(a)+z*sin(a), y, z*cos(a)-x*sin(a))
    def traseu(name, points, radii, mats, n=8, ridge=.10):
        return nervura(name, list(map(to_socket, points)), radii, mats, n, ridge, True,
                       (sin(a), 0, cos(a)))

    # Pomeții continuă masca existentă; nu trec prin ochi sau fanta gurii.
    for s in (-1, 1):
        traseu('Arc de pomet și mandibulă', [(s*x,y,z) for x,y,z in
               [(.105,.114,.072),(.113,.066,.094),(.107,.003,.109),(.096,-.045,.111),
                (.083,-.085,.110),(.059,-.119,.104),(.038,-.135,.098)]],
               [(.007,.005),(.012,.009),(.020,.015),(.023,.017),(.016,.012),(.011,.010),(.002,.003)],
               [obraz, muchie], 10)
        traseu('Rid de la pomet', [(s*x,y,z) for x,y,z in
               [(.115,-.032,.121),(.104,-.055,.128),(.094,-.074,.119),(.080,-.099,.116)]],
               [.0025,.0031,.0026,.001], [scoarta])
        traseu('Sprânceană din fibră', [(s*x,y,z) for x,y,z in
               [(.025,.073,.118),(.051,.086,.129),(.076,.092,.121),(.110,.086,.103)]],
               [(.002,.004),(.007,.007),(.007,.005),(.002,.002)], [obraz, miez], 8)
    traseu('Bărbie despicată', [(-.064,-.127,.106),(-.030,-.154,.108),(.007,-.161,.107),
           (.039,-.151,.101),(.063,-.133,.096)],
           [(.007,.006),(.012,.013),(.014,.017),(.011,.010),(.004,.003)], [obraz, muchie], 9)

    # Șuvițele de rădăcină se strâng după ceafă; nu sunt încă o pereche de coarne.
    for i in range(7):
        x = -.123 + i*.043
        y = .152 - abs(x)*.32
        traseu('Rădăcină pieptănată', [(x*.50,y,.041), (x*.83,y+.025,-.019),
               (x*1.14,y+.006,-.084), (x*.99,.074,-.134-i*.003),
               (x*.73+.021,-.025,-.159),(x*.51+.050,-.121-i*.004,-.128),
               (x*.39+.063,-.191-i*.005,-.098)],
               [(.009,.007),(.018,.014),(.022,.016),(.021,.017),(.016,.014),(.012,.009),(.0015,.002)],
               [par if i in (0,2,4,5) else par_umbra, par_umbra], 9)
    for s, length in [(-1,.227),(1,.194)]:
        traseu('Șuviță pe lângă ureche', [(s*.107,.119,.047),(s*.147,.062,.047),
               (s*.152,-.013,.064),(s*.139,-.086,.092),(s*.121,-.145,.093),
               (s*.093,-length,.039)],
               [(.007,.009),(.017,.015),(.019,.012),(.017,.016),(.012,.014),(.001,.002)],
               [par, par_umbra])


def piept():
    # Foi răsucite în jurul coastelor, suprapuse dedesubtul umerilor.
    for side in (-1, 1):
        for i in range(3):
            z = .122 - i*.048
            x = .076 + i*.030
            nervura('Foaie flexibilă de scoarță', [(-.123,.337,side*(z+.028)),
                    (-.025,.412+i*.008, side*(z+.040)),(x,.375,side*(z+.048)),
                    (x+.075,.294,side*(z+.022)),(x+.058,.219-i*.026,side*(z+.014)),
                    (x+.005,.147-i*.020,side*(z+.020))],
                    [(.009,.004),(.029,.011),(.038,.019),(.035,.021),(.029,.014),(.004,.003)],
                    [scoarta if i==1 else muchie, scoarta], 9, .20)
    nervura('Așchie-petec', [(-.085,.412,.169),(-.041,.381,.192),(.003,.352,.211),
            (.054,.305,.216),(.093,.250,.193),(.111,.221,.173)],
            [(.012,.005),(.034,.012),(.041,.019),(.040,.012),(.027,.015),(.006,.004)],
            [muchie, miez], 10, .22)
    for i in range(3):
        dy = (i-1)*.025
        nervura('Legătură din rădăcină răsucită', [(-.034+dy,.337+dy,.211),
                (-.012+dy,.344+dy,.231),(.012+dy,.356+dy,.235),(.032+dy,.359+dy,.217)],
                [.004,.005,.005,.0035], [par_umbra, miez], 7, .07, True)
    nervura('Muchie prinsă cu rășină', [( .019,.309,.228),(.040,.287,.229),
            (.064,.264,.216),(.086,.237,.202)], [.0014,.0025,.0029,.001], [rasina])


def urma():
    # Fața pietrei e culcată și nescrisă: nu este piatra de hotar din obiectiv.
    n = 11
    rings = [[(cx+w*cos(k*tau/n)*(1+.12*sin(k*8.13)),
               y+yr*sin(k*3.1+phase), cz+d*sin(k*tau/n)*(1+.12*cos(k*8.13))) for k in range(n)]
             for cx,y,cz,w,d,yr,phase in [(-.18,-.075,.07,.29,.238,.015,0),
               (-.19,.020,.068,.302,.245,.023,.8),(-.18,.106,.080,.267,.191,.021,1.3),
               (-.194,.153,.075,.165,.118,.008,2)]]
    volum('Piatră culcată', rings, [piatra, despic], lambda r,k: int(r==2 and k not in (2,4,7)))
    nervura('Coajă de brad culeasă', [(-.367,.126,.148),(-.317,.162,.117),(-.233,.176,.084),
            (-.150,.198,.043),(-.060,.230,.041),(-.012,.264,.019)],
            [(.024,.007),(.086,.019),(.092,.024),(.084,.024),(.056,.013),(.009,.005)],
            [miez, scoarta], 11, .26, axis=(0,1,0))
    for k in range(7):
        t = (k-3)*.016
        nervura('Așchii în lungul fibrei', [(-.346,.159,.161+t*.48),(-.287,.182,.120+t),
                (-.213,.200,.082+t*1.22),(-.127,.221,.056+t*.92),(-.054,.244,.042+t*.38)],
                [.0018,.0035,.0045,.0031,.0013], [muchie if k%3 else rasina], 6)

    # Două creșteri de mărimi diferite, cu vârf apical și ace în pieptene, fără conuri.
    for idx, (x,z,h) in enumerate([(.174,.167,.383),(.345,-.062,.288)]):
        def p(a,b,c):
            return (x+a*h,b*h,z+c*h)
        nervura('Tulpină de puiet', [p(0,-.17,0),p(.022,.21,-.019),p(.046,.56,-.010),p(.008,1.01,0)],
                [.012,.010,.007,.0022], [muchie], 7)
        for level in range(3):
            height = .30+level*.24
            for b in range(3):
                t = b*tau/3 + level*.68 + idx*.92
                u,v = cos(t),sin(t)
                span = .34-level*.087
                a = p(.025,height,-.01)
                end = p(span*u,height+.10,span*v)
                nervura('Lujer aplecat', [a,p(span*.60*u,height+.014,span*.60*v),end],
                        [.0058,.0042,.0023], [ace], 6)
                for j in range(1,8):
                    f = j/8
                    w = (.22-.09*level)*sin((.94*f+.05)*3.14159)
                    r = span*f
                    for side in (-1,1):
                        base = p(r*u+.015,height+.1*f*f,r*v-.008)
                        tip = p((r+.050)*u-side*v*w,height+.04+.085*f,(r+.050)*v+side*u*w)
                        nervura('Ac turtit de brad', [base,Vector(base).lerp(Vector(tip),.55),tip],
                                [(.004,.002),(.005,.002),(.0009,.0006)],
                                [ace_lumina if (j+b+level)%4==0 else ace], 4, axis=(0,1,0))
        nervura('Mugure din vârf', [p(.015,.84,0),p(.010,1.02,0),p(.003,1.10,0)],
                [.005,.008,.0018], [ace_lumina], 6)
        for j in range(3):
            t = j*tau/3+idx*.9
            nervura('Rădăcină la pământ', [p(0,.01,0),p(.17*cos(t),-.016,.17*sin(t)),
                    p(.28*cos(t),-.035,.28*sin(t))], [.017,.013,.002], [pamant], 7)


def export(name, build):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    build()
    objs = list(bpy.context.scene.objects)
    assert objs and all(obj.type == 'MESH' and len(obj.data.polygons) > 0 for obj in objs)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name.capitalize()
    assert 20 < len(obj.data.polygons) < 12000
    assert bpy.ops.export_scene.gltf(filepath=str(HERE / f'{name}.glb'), export_format='GLB',
                                    export_yup=True, export_animations=False,
                                    export_cameras=False, export_lights=False) == {'FINISHED'}


if __name__ == '__main__':
    export('chip', chip)
    export('scoarta', piept)
    export('urma', urma)
