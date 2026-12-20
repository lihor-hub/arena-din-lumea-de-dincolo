"""Sursa Blender/bpy 4.5 a pieselor pentru Toader. Coordonate locale Godot."""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent


def material(name, color, roughness=.87):
    rgb = [int(color[i:i+2],16)/255 for i in (0,2,4)]
    rgb = [c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4 for c in rgb]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*rgb,1)
    bsdf.inputs['Roughness'].default_value = roughness
    mat.diffuse_color = (*rgb,1)
    return mat


def rings(name, rows, mats, color=lambda _j,_i: 0):
    n = len(rows[0])
    faces = [tuple(reversed(range(n)))]
    ids = [0]
    for j in range(len(rows)-1):
        for i in range(n):
            a,b = j*n+i,j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
            ids.append(color(j,i))
    faces.append(tuple(range((len(rows)-1)*n,len(rows)*n)))
    ids.append(0)
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x,-z,y) for row in rows for x,y,z in row],[],faces)
    assert not data.validate()
    data.update()
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    for mat in mats:
        data.materials.append(mat)
    for p,i in zip(data.polygons,ids,strict=True):
        p.use_smooth = 0 < p.index < len(ids)-1
        p.material_index = i
    return obj


def cord(name, coords, radii, mat, sides=8, flatten=1.0, soft=False):
    points = list(map(Vector,coords))
    if soft:
        cage = [Vector((*p,r)) for p,r in zip(points,radii,strict=True)]
        samples = []
        for i in range(len(cage)-1):
            a,b,c,d = cage[max(0,i-1)],cage[i],cage[i+1],cage[min(len(cage)-1,i+2)]
            for t in (0,.25,.5,.75):
                samples.append(.5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
        samples.append(cage[-1])
        points,radii = [v.to_3d() for v in samples],[max(.0003,v.w) for v in samples]
    rows = []
    for i,(p,r) in enumerate(zip(points,radii,strict=True)):
        axis = (points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
        normal = axis.cross(Vector((0,0,1))).normalized()
        if normal.length < .1:
            normal = axis.cross(Vector((0,1,0))).normalized()
        tangent = axis.cross(normal)
        rows.append([p+r*(normal*cos(tau*j/sides)+tangent*flatten*sin(tau*j/sides)) for j in range(sides)])
    rings(name,rows,[mat])


def head():
    felt = material('Lână îndesată, fum','322b2a')
    edge = material('Tiv întors, cărbune','483839')
    seam = material('Îmbinare presată','514042')
    twine = material('Ață ceruită, cărămizie','795754')
    silver = material('Argint stins la tâmple','bdb4a5')
    ash = material('Păr cenușiu în umbră','9b8e81')
    pale = material('Fire albe','ddd5c5')
    ps = [(.196,.151,.146,.004),(.202,.164,.157,.006),(.218,.164,.155,.006),
          (.231,.158,.150,.005),(.250,.157,.150,.005),(.292,.151,.146,.008),
          (.346,.145,.143,.009),(.399,.144,.139,.009),(.418,.130,.129,.011),
          (.429,.094,.095,.014),(.438,.048,.052,.017),(.441,.009,.009,.019)]

    def crown(a,j):
        y,rx,rz,cz = ps[j]
        at = j/(len(ps)-1)
        flare = 1+.022*cos(4*a+.2)+.014*sin(7*a+1.3+.8*at)
        bump = (.002+.002*at)*sin(6*a+at*4)+.007*at*sin(a+1.2)
        return rx*sin(a)*flare+.018*at**1.5,y+bump,rz*cos(a)*flare+cz

    rings('Căciulă civilă din patru clini',[[crown(i*tau/64,j) for i in range(64)] for j in range(len(ps))],
          [felt,edge],lambda j,_i: int(j<3))
    for a in [-1.12,.43,2.02,3.60]:
        coords = [crown(a+.035*sin(j*.66),j) for j in range(3,len(ps)-1)]
        cord('Muchie de clin',[(x+.0015*sin(a),y+.0012,z+.0015*cos(a)) for x,y,z in coords],
             [.0014,.0017,.0017,.00165,.0014,.001,.0005,.00025],seam)
    for i in range(11):
        x,y,z = crown(-.70+i*.109,2)
        cord('Tighel în tivul întors',[(x-.0032,y+.001,z+.002),(x,y+.0025,z+.003),(x+.0033,y+.002,z+.002)],
             [.0008]*3,twine,6)

    # Perciunii se opresc la ureche, departe de mandibula animată.
    for s in (-1,1):
        for i in range(7):
            q = i/6
            end = .074+.030*q+(.009 if s == -1 else 0)
            coords = [(s*(.101+.024*q),.204,.110-.115*q),(s*(.108+.014*q),.174,.092-.103*q),
                      (s*(.118+.002*q),.147,.063-.101*q),(s*(.118-.007*q),end+.026,.033-.101*q),
                      (s*(.106+.005*q),end,.023-.104*q)]
            cord('Tâmplă pieptănată după ureche',coords,[.004,.008,.009,.006,.001],
                 [silver,ash,silver,pale,silver,ash,silver][i],10,.71,True)
        for i in range(6):
            q = i/5
            coords = [(s*(.086+.025*q),.198,-.085-.038*q),(s*(.118-.023*q),.152,-.061-.075*q),
                      (s*(.114-.023*q),.095,-.065-.068*q),(s*(.092-.022*q),.052-.008*sin(i*.67),-.077-.050*q)]
            cord('Șuviță scurtă la ceafă',coords,[.004,.009,.009,.001],
                 [silver,silver,ash,silver,pale,silver][i],10,.74,True)


def coat():
    wool = material('Postav tuns, nucă afumată','5c4236')
    wool_lit = material('Rever întors, nucă','705044')
    fold = material('Margine împăturită','46332c')
    hemp = material('Fir de cânepă, ceruit','b69b76')
    loop_mat = material('Cheotoare răsucită','b49267')
    wood = material('Bumb din lemn lustruit','684831',.56)
    for s in (-1,1):
        # y, lățime înspre deschidere și în afară, adâncimile ambelor margini.
        spec = [(.085,.042,.118,.177,.133),(.110,.047,.126,.177,.135),(.174,.051,.133,.173,.132),
                (.253,.055,.143,.191,.143),(.348,.056,.155,.190,.148),(.427,.065,.170,.177,.125),
                (.488,.077,.173,.163,.100),(.530,.079,.148,.137,.074),(.588,.049,.095,.102,.042)]
        rows = [[(s*(a+(b-a)*u),y,z+(w-z)*u+.017*sin(pi*u)+t)
                 for u,t in ((0,-.013),(0,.002),(.08,.008),(.41,.013),(.78,.007),(1,0),(1,-.015),(.54,-.011))]
                for y,a,b,z,w in spec]
        rings('Foi întoarse la piept',[row[::s] for row in rows],[wool,wool_lit,fold],
              lambda _j,i: ([2,1,1,0,0,2,2,2] if s>0 else [2,2,0,0,1,1,2,2])[i])
        path = [Vector((s*(a+.010),y,z+.015)) for y,a,_b,z,_w in spec]
        cord('Reazemul tighelei',path,[.0016]*len(spec),fold,6)
        for a,b in zip(path[:-1],path[1:]):
            count = max(1,round((b-a).length/.015))
            for i in range(count):
                cord('Tighel rar de cânepă',[a.lerp(b,(i+.16)/count),a.lerp(b,(i+.67)/count)],
                     [.0013,.0013],hemp,5)

    spec = [(.476,.185,.157,-.016),(.485,.211,.162,-.016),(.508,.213,.171,-.014),(.527,.204,.172,-.013),
            (.563,.177,.149,-.014),(.587,.133,.111,-.017),(.603,.110,.093,-.012),
            (.605,.080,.073,-.010),(.586,.074,.068,-.010)]
    rows = [[(sin(a)*rx,y+.007*cos(a),cz+cos(a)*rz) for y,rx,rz,cz in spec]
            for a in ( .62+(tau-1.24)*i/48 for i in range(48,-1,-1) )]
    rings('Guler de lână petrecut la ceafă', rows,[wool,wool_lit,fold],lambda _j,i: [2,2,0,0,0,0,1,1,2][i])
    cord('Cusătura de montare a gulerului',[(x*1.011,y+.0005,z*1.011) for x,y,z in (r[2] for r in rows)],
         [.0017]*len(rows),fold,6)
    for y,z in [(.328,.213),(.206,.195)]:
        loop = [(-.081,y-.018,z-.005),(-.057,y-.004,z),(-.022,y+.010,z+.009),(.029,y+.009,z+.011),
                (.060,y,z+.006),(.031,y-.012,z+.013),(-.020,y-.009,z+.009),(-.055,y+.010,z),(-.081,y+.021,z-.005)]
        cord('Cheotoare de cânepă',loop,[.003,.004,.004,.004,.004,.004,.004,.004,.003],loop_mat,soft=True)
        cord('Bumb lucrat din lemn',[(.042,y-.020,z+.010),(.050,y-.015,z+.013),(.058,y,z+.013),
                                     (.067,y+.016,z+.016),(.070,y+.021,z+.017)],
             [.004,.008,.009,.008,.004],wood,12)


def staff():
    wood = material('Lemn de corn, suprafață lustruită','816046',.64)
    raw = material('Fibra deschisă în crestătură','9b7756',.82)
    shade = material('Fundul crestăturii','493425',.92)
    grain = material('Fibră închisă','694a36',.73)
    # Articulația wrist_r și corecția prop sunt fixe față una de alta în toate pozițiile lui Toader.
    basis = Matrix.Rotation(1.2,3,'X') @ Matrix.Rotation(-.10,3,'Z')

    def point(a,y,r):
        face = max(0,cos(a-.31))**4
        cut = max(0,1-abs(y-.551)/.035)*face
        r += .0009*sin(3*a+y*12)-.013*cut
        return basis @ Vector((r*sin(a),y+.010*sin(a-.31)*face,r*cos(a))) + Vector((0,-.03,0))

    spec = [(.207,.018),(.222,.021),(.245,.023),(.262,.024),(.275,.024),(.319,.025),(.343,.024),(.359,.025),
            (.409,.024),(.438,.025),(.486,.025),(.505,.026),(.521,.029),(.535,.030),(.549,.033),(.553,.033),
            (.570,.029),(.587,.025),(.600,.021),(.618,.018)]

    def color(j,i):
        if cos((i+.5)*tau/32-.31)>.73 and j in (13,14,15):
            return 2 if j==14 else 1
        return 3 if (i-12)%13==0 else 0

    rings('Toiag de corn, îngroșat sub mâner și crestat',[[point(i*tau/32,y,r) for i in range(32)] for y,r in spec],
          [wood,raw,shade,grain],color)


def export(build,name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    assert bpy.context.scene.objects and all(o.type=='MESH' and len(o.data.polygons) for o in bpy.context.scene.objects)
    bpy.ops.export_scene.gltf(filepath=str(HERE/(name+'.glb')),export_format='GLB',export_yup=True,export_animations=False)


if __name__ == '__main__':
    export(head,'caciula-si-tample')
    export(coat,'fete-de-suman')
    export(staff,'toiag-crestatura')
