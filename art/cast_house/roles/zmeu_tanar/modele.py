"""Trei piese originale; rulează cu modulul bpy din Blender 4.5."""
from math import cos, sin, tau, radians
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

AICI = Path(__file__).resolve().parent


def v(p):
    """Coordonate Godot în metri, convertite la Z sus pentru Blender."""
    return Vector((p[0], -p[2], p[1]))


def material(name, rgb, rough=.87, metal=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = (*rgb, 1)
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    return m


def mesh(name, points, faces, mats, tones=(), smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([v(p) for p in points], [], faces)
    assert not data.validate()
    for m in mats:
        data.materials.append(m)
    for i, face in enumerate(data.polygons):
        face.material_index = tones[i] if tones else 0
        face.use_smooth = smooth
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def rod(name, points, radii, mat, sides=8):
    points = list(map(Vector, points))
    verts = []
    for i, (p, r) in enumerate(zip(points, radii, strict=True)):
        t = (points[min(i+1, len(points)-1)] - points[max(i-1, 0)]).normalized()
        u = t.cross(Vector((0, 0, 1) if abs(t.z) < .91 else (0, 1, 0))).normalized()
        w = t.cross(u)
        verts.extend(p + r*(cos(j*tau/sides)*u + sin(j*tau/sides)*w) for j in range(sides))
    end = len(verts)-sides
    faces = [tuple(reversed(range(sides))), tuple(range(end, len(verts)))]
    faces.extend((k+j, k+(j+1)%sides, k+(j+1)%sides+sides, k+j+sides)
                 for k in range(0, end, sides) for j in range(sides))
    return mesh(name, verts, faces, [mat], smooth=True)


def plate(name, edge, ribs, inset, mats):
    # Două nervuri converg la vârf; dosul intră în suport, fără plăci plutitoare.
    count = len(edge)
    sink = [tuple(Vector(p)+Vector(inset)) for p in edge]
    faces = [(0,1,7,6), (1,2,7), (2,3,7), (3,4,6,7), (4,5,6), (5,0,6)]
    assert count == 6 and len(ribs) == 2
    faces.extend((i, (i+1)%6, 8+(i+1)%6, 8+i) for i in range(6))
    faces.append(tuple(range(8, 14)))
    return mesh(name, edge+ribs+sink, faces, mats, [1,1,0,0,2,2]+[2]*7)


def scale_mats():
    return [material('Corn verzui', (.071,.184,.128), .67),
            material('Muchie de solz tocită', (.173,.262,.158), .66),
            material('Rădăcină de solz', (.038,.094,.061), .76)]


def face():
    mats = scale_mats()
    # Marginea ramului mandibular, sub comisură: nu trece peste ochi sau colți.
    jaw = [(.027,-.116,.121), (.069,-.111,.131), (.071,-.149,.119),
           (.039,-.188,.084), (-.003,-.178,.096), (-.021,-.147,.109)]
    ribs = [(.008,-.145,.132), (.045,-.143,.140)]
    for s in (-1, 1):
        def side(points):
            return [(x,y,s*z) for x,y,z in points]
        plate('Solzul de sub falcă', side(jaw), side(ribs), (.0,.012,-s*.024), mats)
        plate('Solzul rădăcină', side([(-.072,-.07,.116), (-.035,-.061,.132),
                                     (-.012,-.100,.120), (-.055,-.157,.075),
                                     (-.093,-.126,.074), (-.108,-.089,.106)]),
              side([(-.071,-.103,.117), (-.040,-.103,.133)]), (.015,.006,-s*.036), mats)
        # Pieptănul scurt din spatele tâmplei, nu un al treilea corn.
        for i in (0, 1, 2):
            x, y, z = -.204+i*.024,.076+i*.034,.105+i*.024
            short = .016 if s == -1 and i == 1 else 0
            def nape(p):
                return [(x+dx,y+dy,s*(z+dz)) for dx,dy,dz in p]
            plate('Solz de ceafă', nape([(.036,-.024,.048), (.043,.010,.050),
                  (.012,.025,.040), (-.047+short,.011,.029), (-.044,-.010,.020), (-.020,-.022,.025)]),
                  nape([(-.020,.003,.050), (.013,.003,.064)]), (.025,-.008,-s*.039), mats)


# Raze maxime la stațiile de croi, măsurate pe Doublet la proba de atelier.
RAZE = [(.21,.23), (.25,.242), (.30,.247), (.34,.258), (.38,.263),
        (.41,.257), (.47,.247), (.53,.268), (.55,.253), (.57,.223)]


def croi(y, angle, extra=0):
    r = next(r0+(r1-r0)*(y-y0)/(y1-y0) for (y0,r0),(y1,r1) in zip(RAZE,RAZE[1:]) if y0 <= y <= y1)
    a = radians(angle)
    r += .001 + extra
    return r*cos(a), y, r*sin(a)


def pieptar():
    lana = material('Lână sumănită, muchie de lucru', (.078,.142,.159), .99)
    lana2 = material('Pliuri de lână', (.067,.117,.127), .99)
    tiv = material('Betelie din pânză răsucită', (.193,.156,.095), .95)
    captuseala = material('Dos de in', (.183,.158,.102))
    piele = material('Petec de piele unsă', (.139,.083,.045), .72)
    fir = material('Fir ceruit', (.339,.274,.151))
    corn = material('Nasture de corn șlefuit', (.218,.184,.128), .58)

    def panou(name, limite, mat, mat2, lift, n=20):
        points = []
        for j in range(13):
            u = j/12
            lo,hi,a,b = limite(u)
            for i in range(n+1):
                t = i/n
                y = lo+(hi-lo)*t
                angle = a+(b-a)*t
                fold = .003*sin(tau*(angle/33+y*2.7))
                points.append(croi(y,angle,lift+fold))
        w = n+1
        faces = [(j*w+i, (j+1)*w+i, (j+1)*w+i+1, j*w+i+1) for j in range(12) for i in range(n)]
        cloth = mesh(name, points, faces, [mat,mat2,captuseala],
                     [int((i//n)%7 in (2,5)) for i in range(len(faces))], smooth=True)
        # Fața liberă și dosul cusut sunt ambele vizibile pe petrecere.
        x, _, z = points[0]
        if cloth.data.polygons[0].normal.dot(v((x,0,z))) < 0:
            cloth.data.flip_normals()
        thick = cloth.modifiers.new('Dosul și tăietura', 'SOLIDIFY')
        thick.thickness = .008
        thick.material_offset = 2
        thick.material_offset_rim = 2
        border = (points[:w], points[-w:], points[::w], points[n::w])
        for row in border:
            rod('Margine îndoită', row, [.0032]*len(row), tiv, 6)

    panou('Clinul îngust, sub petrecere', lambda u:(.23+.065*u,.52+.02*u,-53+85*u,-44+90*u),
          lana2,lana,.010)
    panou('Pieptar petrecut spre mâna de armă', lambda u:(.228+.045*u,.525-.016*u,-4+85*u,47+32*u),
          lana,lana2,.023)
    # Buclă dublă și nasture de corn, fără metal pe traiectoria mâinii.
    for y, t in [(.386,26),(.437,32),(.486,38)]:
        p = [croi(y+dy,t+a,.033+h) for dy,a,h in
             [(-.011,-12,0),(-.012,-1,.008),(-.008,8,.014),(.003,10,.016),
              (.01,6,.012),(.011,-4,.006),(.008,-12,0)]]
        rod('Cheotoare', p, [.0037]*len(p), fir)
        rod('Nasture de corn', [croi(y-.012,t+3,.043),croi(y-.008,t+3,.048),
                                croi(y+.011,t+3,.048),croi(y+.014,t+3,.043)],
            [.007,.010,.010,.006], corn)
    # Petec de frecare la coaste, tăiat și cusut pe deasupra clinului.
    panou('Petecul de la marginea clinului', lambda u:(.286+.017*u,.338+.023*u,64+13*u,64+13*u),
          piele,piele,.032,5)
    for j in range(7):
        t = j/6
        for y,a in [(.292+.017*t,65+11*t),(.331+.023*t,65+11*t)]:
            rod('Puncte de petic', [croi(y-.004,a-.9,.040), croi(y,a,.044),
                                   croi(y+.004,a+.9,.040)], [.0018]*3, fir, 5)


def urma():
    mats = scale_mats()
    lemn = material('Stejar spălat de apă', (.197,.109,.055))
    fibra = material('Fibră înnegrită', (.074,.040,.021))
    aschie = material('Fibră lustruită de degete', (.316,.204,.106))
    fier = material('Fier bătut și coclit', (.083,.066,.049), .68, .21)
    # x=2,83 și y=.4165: coronamentul din landscape.gd. Originea rămâne punctul ofertei.
    def p(x,y,z):
        return 2.71+x,.417+y,.31+z
    edge = [(-.103,-.012,-.258), (.084,-.014,-.265), (.133,-.012,-.212),
            (.122,-.012,.224), (.061,-.012,.268), (-.099,-.005,.253), (-.152,-.007,.191), (-.149,-.01,-.205)]
    top = [(x,.056 + (.009 if i in (1,2,3) else 0),z) for i,(x,_,z) in enumerate(edge)]
    inner = [(x*.80,.073 + (.003 if i in (1,2,3) else 0),z*.87) for i,(x,_,z) in enumerate(edge)]
    faces = [(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)]
    faces += [(8+i,8+(i+1)%8,16+(i+1)%8,16+i) for i in range(8)]
    faces += [tuple(range(16,24)), tuple(reversed(range(8)))]
    mesh('Lemn de bătaie prins în piatră', [p(*q) for q in edge+top+inner], faces,
         [lemn,fibra,aschie], [0,0,1,0,0,1,1,0,2,0,0,2,0,0,2,1,0,1])
    for z in (-.162,.184):
        rod('Scoabă îndoită', [p(-.036,.071,z),p(-.036,.082,z),p(.003,.084,z+.004),
                              p(.039,.081,z+.005),p(.04,.070,z+.005)], [.006]*5,fier)
    for x,z in [(-.075,-.063),(-.064,.014)]:
        rod('Scobitură de bătaie, două urme', [p(x-.018,.073,z-.008),p(x-.009,.073,z+.006),
                                              p(x+.010,.073,z+.010),p(x+.018,.073,z)], [.0028,.0038,.0035,.0018],fibra,6)
    for x,z,l in [(.081,-.195,.132),(-.109,.035,.126),(.097,.024,.138),(-.089,-.197,.084)]:
        rod('Despicătură în lungul fibrei', [p(x,.074,z),p(x+.003,.075,z+l*.33),
                                          p(x-.002,.075,z+l*.77),p(x-.010,.074,z+l)], [.0013,.0021,.0018,.0006],fibra,5)
    # Două jumătăți cu o falie zimțată, talpa prinsă între lemn și piatră.
    a=[(-.090,.078,.093),(-.056,.080,.067),(-.027,.088,.044),(.014,.097,.043),
       (.004,.111,.094),(-.038,.103,.119)]
    b=[(-.037,.102,.127),(.008,.113,.101),(.022,.100,.048),(.057,.104,.051),
       (.070,.123,.082),(.027,.121,.144)]
    plate('Solz crăpat, talpă', [p(*q) for q in a],
          [p(-.049,.119,.096),p(-.023,.131,.079)], (0,-.039,0), mats)
    plate('Solz crăpat, vârf de corn', [p(*q) for q in b],
          [p(.019,.142,.115),p(.043,.144,.082)], (0,-.038,0), mats)


for name, build in [('falca',face),('pieptar',pieptar),('solz_la_pod',urma)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    out = AICI / f'{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True,
                             export_apply=True, export_animations=False)
    assert out.read_bytes()[:4] == b'glTF'
