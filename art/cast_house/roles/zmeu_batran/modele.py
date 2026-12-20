"""Sursă Blender originală. Rulare: python modele.py, cu bpy 4.5+."""
from math import cos, sin, tau, pi
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

DEST = Path(__file__).resolve().parent
FWD = (1, 0, 0)


def mat(name, rgb, rough=.88, metal=0.):
    rgb = [int(rgb[i:i+2],16)/255 for i in (0,2,4)]
    rgba = (*(v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in rgb), 1.)
    m = bpy.data.materials.new(name)
    m.diffuse_color = rgba
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = rgba
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    return m


class Model:
    def __init__(self):
        self.parts = []

    def obj(self, name, verts, faces, material, smooth=False):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x,-z,y) for x,y,z in verts], [], faces)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        assert not mesh.validate(), name
        mesh.materials.append(material)
        for p in mesh.polygons:
            p.use_smooth = smooth and len(p.vertices) == 4
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        self.parts.append(obj)

    def loft(self, name, rows, material, smooth=True):
        n = len(rows[0]); end = n*(len(rows)-1)
        faces = [(o+j,o+(j+1)%n,o+(j+1)%n+n,o+j+n) for o in range(0,end,n) for j in range(n)]
        faces += [tuple(reversed(range(n))),tuple(range(end,end+n))]
        self.obj(name, [v for row in rows for v in row], faces, material, smooth)

    def tube(self, name, pts, radii, material, sides=7, flat=1., ref=(0,0,1)):
        pts = list(map(Vector,pts)); ref = Vector(ref)
        rows = []
        for i,(p,r) in enumerate(zip(pts,radii,strict=True)):
            d = (pts[min(len(pts)-1,i+1)]-pts[max(i-1,0)]).normalized()
            u = d.cross(ref).normalized()
            if u.length < .01: u = d.cross(Vector((0,1,0)) if abs(d.y)<.8 else Vector((1,0,0))).normalized()
            v = u.cross(d)
            rows.append([p+r*(u*cos(j*tau/sides)+v*(flat*sin(j*tau/sides))) for j in range(sides)])
        self.loft(name,rows,material)

    def plate(self, name, rim, peak, offset, material):
        n = len(rim)
        verts = rim+[tuple(Vector(p)+Vector(offset)) for p in rim]+[peak]
        faces = [(i,(i+1)%n,2*n) for i in range(n)]
        faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)] + [tuple(range(n,2*n))]
        self.obj(name,verts,faces,material)

    def export(self, filename, name):
        assert self.parts and sum(len(m.data.polygons) for m in self.parts) < 28000
        bpy.ops.object.select_all(action='DESELECT')
        for part in self.parts: part.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        asset = bpy.context.object
        asset.name = name
        bpy.ops.export_scene.gltf(filepath=str(DEST/filename),export_format='GLB',use_selection=True)
        bpy.data.objects.remove(asset,do_unlink=True)


def curve(points, density):
    p = list(map(Vector,points))
    return [(-a*t*(1-t)**2+b*(2-5*t*t+3*t**3)+c*(t+4*t*t-3*t**3)+d*(t**3-t*t))*.5
            for i,(b,c) in enumerate(zip(p,p[1:]))
            for a,d in [(p[max(0,i-1)],p[min(i+2,len(p)-1)])]
            for j in range(density) for t in (j/density,)]+[p[-1]]


def stroke(m,name,coords,width,material,flat=1.,ref=(0,0,1),taper=False,density=4):
    pts = curve(coords,density)
    m.tube(name,pts,[width*(.13+.87*sin(pi*i/(len(pts)-1))**.61) if taper else width
                     for i in range(len(pts))],material,flat=flat,ref=ref)


def rope(m, controls, radius, reference=(0,0,1)):
    pts = curve(controls,8)
    length = 0.
    phases = []
    for i,p in enumerate(pts):
        length += (p-pts[max(0,i-1)]).length
        phases.append(length/radius*1.43)
    ref = Vector(reference)
    for ply,material in enumerate(HEMP):
        path = []
        for i,p in enumerate(pts):
            d = (pts[min(len(pts)-1,i+1)]-pts[max(i-1,0)]).normalized()
            u = d.cross(ref).normalized(); v = d.cross(u)
            theta = phases[i]+ply*tau/3
            path.append(p+radius*.44*(u*cos(theta)+v*sin(theta)))
        m.tube('Fir răsucit',path,[radius*.57]*len(path),material,sides=6,ref=reference)
        tip = path[-1]
        for k in range(2):
            d = (path[-1]-path[-3]).normalized()
            w = (tip-pts[-1]).normalized()
            stroke(m,'Capăt scămoșat',[tip,tip+d*radius+w*radius*(.21+k*.15),
                    tip+d*radius*(2.+.17*ply)+w*radius*(.72+k*.34)],radius*.19,material,ref=reference,taper=True)


def loop(m,f,size,ref):
    # Bucla trece peste sine lângă urechea de prindere.
    path=[(0,.032,0),(-.012,.003,.018),(-.039,-.030,.024),(-.054,-.082,.031),
        (-.039,-.112,.033),(.001,-.125,.022),(.028,-.096,.020),(.027,-.058,.034),
        (.008,-.025,.037),(-.009,-.005,.047),(.012,.009,.038),(.035,-.010,.041),
        (.042,-.030,.036),(.028,-.046,.048),(.004,-.043,.056),(.008,-.053,.066),
        (.025,-.065,.047),(.054,-.054,.043)]
    rope(m,[f(x*size,y*size,z*size) for x,y,z in path],.0098*size,ref)
    stroke(m,'Urechea de piele',[f(-.009*size,i*size,.010*size) for i in (.009,.028,.042)],
           .012*size,LEATHER,ref=ref)


def folk_head():
    m=Model()
    for side in (-1,1):
        def q(x,y,z): return (side*x,y,z)
        for k in range(5):
            t=k*.005
            stroke(m,'Șuviță spre tâmplă',[q(.043+t,.291+t*.32,.076-t),q(.084+t,.270-t*.68,.096-t),
                q(.115+t*.42,.230-t*.56,.073-t),q(.126+t*.25,.180-t*.77,.045-t),
                q(.129+t*.30,.139+(.015 if side==1 else 0)-t*1.35,.024-t)],
                .0071-k*.00043,SILVER[k%3],flat=.58,taper=True)
        for k in range(3):
            x=.090+k*.010; y=.085+k*.009
            m.plate('Solz turtit de pomet',[q(x-.008,y,.087-k*.013),q(x+.001,y+.007,.090-k*.013),
                q(x+.008,y+.004,.082-k*.013),q(x+.006,y-.005,.083-k*.013),q(x,y-.007,.087-k*.013)],
                q(x,y,.094-k*.011),(0,0,-.013),SKIN[k%2])
            stroke(m,'Favorit cărunt',[q(.119-k*.004,.123-k*.008,.032+k*.011),q(.113-k*.005,.083,.045+k*.012),
                q(.103-k*.007,.052,.059+k*.014),q(.083-k*.008,.020-k*.006,.077+k*.013)],
                .0078,SILVER[(k+1)%3],taper=True)
    for k in range(5):
        x=-.056+k*.021
        stroke(m,'Șuviță de ceafă',[(x,.249,-.107),(x*.89,.204,-.143),(x*.85,.141,-.147),
                (x*.65-.015,.084,-.141),(x*.54-.023,.051,-.110)],.019,SILVER[(k+1)%3],flat=.73,taper=True)
    m.export('tample.glb','Tâmple cărunte și solzi sub pomeți')


def folk_coat():
    m=Model()
    for side in (-1,1):
        def q(x,y,z): return (side*x,y,z)
        m.plate('Rever îndoit în trepte',[q(.063,.572,.085),q(.112,.597,.049),q(.190,.561,.099),
            q(.207,.506,.160),q(.194,.486,.178),q(.169,.496,.193),q(.139,.471,.207),
            q(.104,.487,.199),q(.088,.524,.179)],q(.144,.542,.173),(0,0,-.025),WOOL)
        stroke(m,'Tiv de guler întors',[q(.104,.487,.201),q(.139,.471,.209),
            q(.168,.496,.196),q(.194,.486,.181),q(.207,.506,.162)],.0030,WOOL_EDGE,density=1)
    edge=[(-.163,.405,.198),(-.087,.459,.221),(-.026,.470,.224),(.063,.441,.229),
          (.160,.386,.209),(.175,.318,.188)]
    m.plate('Fald suprapus din lână',edge+[(.089,.257,.185),(-.101,.258,.190),(-.175,.305,.178)],
            (.008,.362,.240),(0,0,-.035),WOOL)
    stroke(m,'Marginea întărită',edge,.0040,WOOL_EDGE,density=1)
    for a,b in zip(edge,edge[1:]):
        for i in range(1,7):
            x,y,z=Vector(a).lerp(Vector(b),i/7)
            stroke(m,'Înțepătură de ac',[(x-.001,y-.005,z+.004),(x+.002,y-.002,z+.005)],.0013,THREAD,density=1)
    m.plate('Dublură de piele frecată',[(.012,.438,.248),(.081,.433,.246),(.103,.383,.238),
            (.083,.330,.236),(-.015,.331,.241),(-.024,.382,.244)],(.039,.384,.252),(0,0,-.022),LEATHER)
    loop(m,lambda x,y,z:(.042+x,.407+y,.250+z),.88,(0,0,1))
    m.export('guler-de-ocna.glb','Lână întoarsă și buclă păstrată')


def elder_dragon():
    m=Model()
    # Sculptura BestiaryOutfit are propria rotire față de articulația Fighter.
    a=.78
    def q(x,y,z): return (x*cos(a)+z*sin(a),y,z*cos(a)-x*sin(a))
    for h in (-1,1):
        def p(x,y,z): return q(x*h,y,z)
        for i in range(3):
            x=.105+i*.014; y=.005-i*.030; z=.097-i*.016
            m.plate('Solz de falcă teșit',[p(x-.021,y+.011,z+.018),p(x+.005,y+.024,z),
                p(x+.023,y+.006,z-.030),p(x+.019,y-.014,z-.022),p(x-.006,y-.023,z+.014)],
                p(x+.014,y-.002,z+.001),q(0,0,-.018),JADE[i%2])
            stroke(m,'Muchie de solz tocit',[p(x+.005,y+.023,z),p(x+.014,y+.016,z-.011),
                p(x+.023,y+.006,z-.029)],.0037,OLD_JADE)
            k=i*.018
            stroke(m,'Filament sub unghiul fălcii',[p(.128+k,.012-k,.068-k),p(.143+k,.001-k,.044-k),
                p(.155+k,-.045-k,.012-k),p(.143+k,-.086-k,-.014-k)],.011,SILVER[i],ref=q(0,0,1),taper=True)
    m.export('obraz-de-carapace.glb','Carapace bătrână și filamente de falcă')


def bout_head():
    m=Model()
    for h in (-1,1):
        def p(z,y,x): return (x,y,z*h)
        for i in range(3):
            z=.157; y=-.037-.028*i
            m.plate('Solz de falcă tocit',[p(z,y+.012,.145),p(z+.008,y+.017,.102),p(z+.018,y+.009,.066),
                p(z+.015,y-.013,.062),p(z+.002,y-.019,.11)],p(z+.022,y-.003,.11),(0,0,-h*.019),JADE[i%2])
            k=i*.014
            stroke(m,'Filament sub unghiul fălcii',[p(.151+k,-.064-k,.093-k),p(.159+k,-.084-k,.069-k),
                p(.158+k,-.117-k,.047-k),p(.132+k,-.154-k,.020-k)],.009,SILVER[i],taper=True)
    m.export('obraz-de-scaun.glb','Falcă îmbătrânită sub coiful de luptă')


def armor(bout):
    m=Model()
    def f(x,y,z): return ((.228 if bout else .220)+z,(.423 if bout else .439)+y,-.039+x)
    for side in (-1,1):
        for i in range(2):
            def q(x,y,z): return f(side*(x+.013*i),y+.036-i*.048,z)
            m.plate('Lamelă cu treaptă',[q(.025,.073,-.032),q(.091,.077,-.047),q(.133,.042,-.061),
                q(.148,.003,-.057),q(.102,.021,-.039),q(.066,-.004,-.012),q(.025,.019,-.020)],
                q(.077,.037,-.009),(-.027,0,0),IRON if bout else BONE)
            stroke(m,'Bordură ciocănită',[q(.025,.019,-.015),q(.066,-.004,-.009),q(.102,.021,-.036),
                q(.148,.003,-.054)],.0032,IRON_EDGE if bout else BONE_EDGE,ref=FWD)
    m.plate('Pod de piele pentru funie',[f(-.068,.020,-.01),f(.044,.020,-.015),f(.064,-.048,-.015),
        f(.041,-.131,-.014),f(-.047,-.129,-.010),f(-.073,-.070,-.009)],f(.002,-.059,.024),(-.038,0,0),LEATHER)
    loop(m,f,.87,FWD)
    m.export('prindere-de-fier.glb' if bout else 'platosa-cu-funie.glb','Lamele în trepte și păzitorul funiei')


def trace():
    m=Model()
    def wood(x,y,z): return (x*.92+z*.36,y,z*.92-x*.36)
    # Talpa intră puțin sub ancoră pentru a nu pluti deasupra pământului denivelat.
    rows=[[wood(x,y-dip*(j in (2,3,4,5)),z) for j,(z,y) in enumerate([(-.108,-.019),(-.122,.048),
        (-.110,.106),(-.078,.124),(.090,.111),(.106,.092),(.110,-.015),(.082,-.022)])]
        for x,dip in [(-.332,0),(-.298,0),(-.049,0),(-.040,.008),(-.029,0),
                      (.028,0),(.040,.009),(.049,0),(.241,0),(.287,0)]]
    for i,dz in ((0,.009),(-1,-.011)):
        rows[i]=[(x,y*(.86+(j%3)*.075),z+dz*(j%3)) for j,(x,y,z) in enumerate(rows[i])]
    m.loft('Reazem cioplit, adâncit de frecare',rows,WOOD,smooth=False)
    for i in range(8):
        z=-.077+i*.020
        for l,r in [(-.265,-.050),(-.028,.027),(.050,.251-(i%3)*.025)]:
            stroke(m,'Fibră înnegrită',[wood(x,.125-(z1+.078)*.077,z1) for x,z1 in
                [(l,z),((l+r)*.5,z+.003),(r,z+.006)]],.0017,WOOD_DARK,flat=.38,ref=(0,1,0),taper=True)
    path=[(-.179,.136,.026),(-.234,.137,.009),(-.253,.138,-.041),(-.188,.141,-.071),
        (-.098,.138,-.048),(.017,.136,-.012),(.136,.134,.033),(.219,.134,.017),(.216,.131,-.034),
        (.124,.135,-.047),(.053,.148,-.023),(.012,.152,.036),(.045,.157,.068),(.096,.152,.061),
        (.112,.168,.029),(.076,.175,.017),(.041,.177,.033),(.025,.184,.070),(.049,.158,.092),
        (.131,.132,.093),(.164,.113,.113)]
    rope(m,[wood(*p) for p in path],.0145,(0,1,0))
    m.export('funie-pe-lemn.glb','Urma de la Scaun: reazem și funie')


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    WOOL=mat('Lână îndesată, cenușă-vânătă','4e4149')
    WOOL_EDGE=mat('Dublură de lână petrecută','735f64')
    THREAD=mat('In ceruit','ad9988')
    SILVER=[mat('Păr cărunt '+str(i),c) for i,c in enumerate(('b2a08a','9f8b75','c0ad98'))]
    SKIN=[mat('Tâmplă și obraz '+str(i),c) for i,c in enumerate(('a47963','916d56'))]
    LEATHER=mat('Piele tocită de funie','61483c')
    HEMP=[mat('Cânepă '+str(i),c) for i,c in enumerate(('af9164','c5a775','9b7c56'))]
    JADE=[mat('Solz umbrit '+str(i),c) for i,c in enumerate(('59776b','4a685d'))]
    OLD_JADE=mat('Solz ros pe muchie','87a38b')
    IRON=mat('Fier brunat','4a4850',.67,.31)
    IRON_EDGE=mat('Fier lustruit de frecare','8d7868',.59,.23)
    BONE=mat('Carapace arsă','9b6051',.79)
    BONE_EDGE=mat('Carapace tocită','b9815d',.73)
    WOOD=mat('Lemn de reazem','6d5141')
    WOOD_DARK=mat('Lemn netezit de funie','4e382d',.76)
    for build in (folk_head,folk_coat,elder_dragon,bout_head,lambda:armor(False),lambda:armor(True),trace):
        build()
