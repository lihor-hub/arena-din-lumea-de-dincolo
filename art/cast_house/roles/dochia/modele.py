"""Generează piesele originale pentru Dochia, cu Python-ul Blender și bpy."""
from math import cos, sin, tau, pi, sqrt
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def rgb(code):
    return tuple(linear(int(code[i:i+2], 16) / 255) for i in (0, 2, 4))


def cloth(name, code, roughness=.91):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb(code), 1.)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = m.diffuse_color
    p.inputs['Roughness'].default_value = roughness
    return m


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


class Piece:
    def __init__(self):
        self.parts = {}

    def grid(self, material, rows, nu, fn, *, cyclic=False, flip=False):
        vs, fs = self.parts.setdefault(material, ([], []))
        off = len(vs)
        n = nu if cyclic else nu + 1
        for row in rows:
            for i in range(n):
                x, y, z = fn(i / nu, row)
                vs.append((x, -z, y))
        for j in range(len(rows)-1):
            for i in range(nu):
                a = off+j*n+i
                b = off+j*n+(i+1)%n
                face = (a,b,b+n,a+n)
                fs.append(face[::-1] if flip else face)

    def cord(self, material, path, width, n=7, squash=1.):
        points = list(map(Vector, path))
        frames = []
        old = None
        for i, p in enumerate(points):
            t = (points[min(i+1, len(points)-1)] - points[max(i-1, 0)]).normalized()
            ref = old if old is not None else (Vector((0,0,1)) if abs(t.z) < .85 else Vector((1,0,0)))
            e = (ref - ref.dot(t)*t).normalized()
            old = e
            frames.append((p, e, t.cross(e)))
        self.grid(material, range(len(frames)), n,
                  lambda u, i: frames[i][0]+width*(cos(tau*u)*frames[i][1]+sin(tau*u)*frames[i][2]*squash),
                  cyclic=True)

    def ovoid(self, material, o, r, scale=lambda a, t: 1., rotation=0.):
        def locate(u, k):
            t, a = pi*k/14, tau*u
            w = scale(a,t)
            x, y, z = r[0]*sin(t)*cos(a)*w, r[1]*cos(t), r[2]*sin(t)*sin(a)*w
            return (o[0]+x*cos(rotation)-y*sin(rotation), o[1]+x*sin(rotation)+y*cos(rotation), o[2]+z)
        self.grid(material, range(15), 24, locate, cyclic=True)

    def export(self, filename):
        for m, (vs, fs) in self.parts.items():
            mesh = bpy.data.meshes.new(m.name)
            mesh.from_pydata(vs, [], fs)
            assert not mesh.validate(), m.name
            mesh.update()
            ob = bpy.data.objects.new(m.name, mesh)
            bpy.context.collection.objects.link(ob)
            mesh.materials.append(m)
            for poly in mesh.polygons:
                poly.use_smooth = True
        bpy.ops.export_scene.gltf(filepath=str(HERE/filename), export_format='GLB', export_yup=True)


def interp(xs, values, t):
    for i, b in enumerate(xs[1:]):
        if t <= b:
            q = (t-xs[i])/(b-xs[i]); return values[i]*(1-q)+values[i+1]*q
    return values[-1]


def head():
    reset()
    p = Piece()
    in_ = cloth('In stins · năframă', '85756e')
    fold = cloth('In răsucit · îndoitură', '9c8276')
    hem = cloth('Tiv întors', '74615a')
    thread = cloth('Cânepă · fir de tiv', 'b39a8b')
    hair = cloth('Șuviță prinsă la tâmplă', '624931', .88)
    locks = cloth('Fire pieptănate', '76583f', .88)
    freckles = cloth('Pistrui pe pometul stâng', 'bc885f', .82)
    angles = list(range(0,181,15))
    low = [.193,.192,.184,.153,.102,.018,-.068,-.106,-.113,-.115,-.114,-.115,-.113]
    rim = [.151,.151,.149,.153,.157,.157,.169,.175,.178,.183,.182,.187,.184]
    def surface(u, v):
        a = tau*u
        deg = min(u,1-u)*360
        drape = interp(angles,low,deg)
        r0 = interp(angles,rim,deg)
        y = drape + (.288-drape)*v
        # Grown from a turned front rim into a small crown, with folds down the nape.
        cap = interp([0,.075,.16,.203,.223,.235,.243,.249,.257,.266,.275,.282,.288],
                     [.173,.165,.158,.157,.155,.154,.152,.147,.128,.100,.071,.048,.001], y)
        front = interp([0,.08,.19,.245,.288], [0,0,1,1,0],y)
        cap += .010*max(0.,-cos(a))*(1-v)
        r = (r0*(1-min(1.,v*4))+cap*min(1.,v*4))
        r += (1-v)*(.004*sin(11*a+.6*v)+.0025*cos(17*a))*(.2+.8*(1-max(0.,cos(a))))
        r += front*.002*sin(6*a+v*5)
        return Vector((r*sin(a), y, r*cos(a)))
    p.grid(in_, [i/48 for i in range(49)], 96, surface, cyclic=True)
    rim_path = [surface(i/96, .001) for i in range(97)]
    p.cord(fold, rim_path, .006, squash=.84)
    p.cord(hem, [surface(i/96,.045) for i in range(97)], .0028)
    for i in range(76):
        u = (i+.2)/76
        a, b = surface(u,.031), surface(u+.005,.035)
        out = Vector((sin(tau*u),0,cos(tau*u)))*.0019
        p.cord(thread, [a+out,b+out], .00065, n=5)
    # Nodul asimetric și cele două capete scurte, petrecute la ceafă.
    knot=(-.082,-.008,-.166)
    p.ovoid(hem, knot, (.041,.022,.025), lambda a,t: 1+.08*sin(4*a), .40)
    for i in range(2):
        def tail(u, t):
            x=knot[0]+(-.060 if i==0 else .015)*t + (u-.5)*(.022+.021*sin(pi*t/2))
            y=knot[1]-.085*t+.013*cos(pi*u)*t - .014*i
            z=knot[2]-.027*sin(pi*t)-.003*t+.004*sin(2*pi*u)*t
            return (x,y,z)
        p.grid(fold, [j/12 for j in range(13)], 12, tail)
        p.grid(in_, [j/12 for j in range(13)], 12, lambda u,t: (tail(u,t)[0],tail(u,t)[1],tail(u,t)[2]+.0012), flip=True)
        p.cord(hem, [tail(j/12,1.) for j in range(13)], .0025)
    # Firul ieșit de sub tiv urmărește tâmpla, nu linia sprâncenei.
    path=[(.022,.194,.126),(.056,.188,.128),(.077,.179,.119),(.094,.166,.103),
          (.103,.148,.092),(.109,.133,.079),(.116,.127,.068),(.123,.130,.062)]
    p.cord(hair,path,.007,squash=.74)
    for i in range(3):
        p.cord(locks, [(x+(i-1)*.003,y,z+.004) for x,y,z in path],.00075)
    # Micile volume rămân pe pomet, departe de globii ochilor și colțul gurii.
    for x,y,z,r in [(.065,.092,.110,.0020),(.073,.092,.107,.0014),(.070,.099,.109,.0013),
                    (.077,.101,.104,.0016),(.061,.098,.111,.0012),(.081,.096,.102,.0011)]:
        p.ovoid(freckles,(x,y,z),(r,.73*r,.0006),rotation=-.37)
    p.export('naframa.glb')


def bib():
    reset()
    p = Piece()
    canvas = cloth('Pânză de lucru · pieptar de șorț', '667474')
    hem = cloth('Margine îndoită și întărită', '536465')
    band = cloth('Baieră de pânză răsucită', 'a2957a')
    facing = cloth('Buzunar ticluit în două cute', '576561')
    thread = cloth('Urzeală vizibilă', 'ac9a7f')
    rows = [(0.026,.108,.166),(.115,.107,.165),(.205,.106,.172),(.304,.110,.194),(.390,.112,.187),(.419,.112,.180)]
    def panel(u, row):
        y, hw, z = row
        x = hw*(2*u-1)+.007
        return Vector((x,y+.011*(u-.5),z-.015*(2*u-1)**2+.004*cos(6*pi*u)))
    p.grid(canvas,rows,24,panel)
    p.cord(hem, [panel(i/30,rows[-1]) for i in range(31)],.005)
    for u in [0,1]:
        p.cord(hem, [panel(u,row) for row in rows], .005)
    # O singură baieră: de la bavetă, în jurul gâtului, înapoi la bavetă.
    left=[(-.100,.412,.168),(-.096,.463,.144),(-.081,.523,.110),(-.071,.565,.071),
          (-.070,.586,.028),(-.068,.589,-.020),(-.053,.584,-.064),(-.029,.581,-.086)]
    p.cord(band,left+[(0,.581,-.092)]+[(-x,y+.003,z) for x,y,z in reversed(left)],.0038,squash=2.7)
    C = Vector((-.014,.337,.207))
    ball = (cloth('Lână · foi de ceapă · arămiu', 'ad673c', .86),
            cloth('Lână · șuviță aurie', 'c48650', .87),
            cloth('Lână · șuviță brună', '8c4f38', .88))
    radii = Vector((.051,.045,.033))
    p.ovoid(ball[0], C, radii)
    for bundle in range(4):
        yaw = .60 + bundle*1.1
        for k in range(9):
            off = (k-4)*.078
            rr = sqrt(1-off**2)
            locs = []
            for q in range(65):
                a = tau*q/64
                x = rr*cos(a)*cos(yaw)+off*sin(yaw)
                y = rr*cos(a)*sin(yaw)-off*cos(yaw)
                z = rr*sin(a)
                lift = 1.034 + .009*bundle
                locs.append(C + Vector((x*radii.x,y*radii.y,z*radii.z))*lift)
            p.cord(ball[1 if k%4==0 else 2 if k%5==0 else 0],locs,.00106,n=6)
    p.cord(ball[1], [(-.040,.350,.241),(-.066,.324,.240),(-.075,.300,.222),
                     (-.070,.285,.215),(-.061,.274,.217),(-.055,.281,.223),(-.069,.289,.218)], .0017)
    def pocket(u,t):
        x = C.x+(.057+.009*t)*(2*u-1)
        return Vector((x,.252+.068*t-.009*sin(pi*u)*t,.187+(.018+.040*t)*sin(pi*u)))
    p.grid(facing,[i/10 for i in range(11)],20,pocket)
    p.cord(hem,[pocket(i/28,1) for i in range(29)],.0046)
    for k in range(17):
        u=(k+.2)/17
        p.cord(thread,[pocket(u,.89)+Vector((0,0,.0018)),pocket(u+.031,.91)+Vector((0,0,.0018))],.0009,n=5)
    p.export('buzunar.glb')


def skirt():
    reset()
    p = Piece()
    wool = cloth('Lână de lucru, țesută des', '667474')
    hem = cloth('Bentiță · cant întors', '515e60')
    band = cloth('Baiere late, bătute des', 'a2957a')
    thread = cloth('Puncte de cânepă', 'ab9c80')
    mended = cloth('Petec din același sul', '78807a')
    def panel(u, t):
        a = (2*u-1)*(.99+.15*t)+.06*t
        y = .019 - (.493+.014*cos(3*pi*u)-.015*u)*t
        r = .201+.084*t+.020*sin(a)**2+.007*(.6+t)*cos(8*pi*u+.83*t)+.0035*sin(15*pi*u+2*t)
        return Vector((r*sin(a),y,r*cos(a)))
    p.grid(wool,[i/26 for i in range(27)],64,panel,flip=True)
    for u in [0,1]:
        p.cord(hem,[panel(u,j/40) for j in range(41)],.005,squash=.74)
    p.cord(hem,[panel(j/60,1.) for j in range(61)],.005,squash=.80)
    def belt(u,t):
        a = tau*u
        r = .184 + .025*sin(a)**2+.003*sin(5*a+3*t)
        return Vector((r*sin(a),.017+.027*t-.003*cos(a),r*cos(a)))
    p.grid(band,[i/4 for i in range(5)],64,belt,cyclic=True)
    p.cord(hem,[belt(i/64,.05) for i in range(65)],.0024)
    p.cord(hem,[belt(i/64,.95) for i in range(65)],.0024)
    p.ovoid(band, (-.111,.031,.154), (.025,.016,.014), rotation=.56)
    for i in range(2):
        p.cord(band,[(-.106,.037,.158),(-.124,.016,.174),(-.119-.014*i,-.041,.179),
                     (-.118-.022*i,-.071-.027*i,.186)],.0055,squash=.80)
    def patch(u,t):
        return panel(.19+.142*u+.012*t,.70+.17*t+.028*(u-.5)) + Vector((-.002,0,.0036))
    p.grid(mended,[i/6 for i in range(7)],12,patch,flip=True)
    for t in (0.03,.96):
        for i in range(9):
            u=(i+.13)/9
            p.cord(thread,[patch(u,t)+Vector((0,0,.0015)),patch(u+.073,t+.027)+Vector((0,0,.0017))],.0012,n=5)
    p.export('sort.glb')


def cuff(sample):
    reset()
    p = Piece()
    linen = cloth('Manșetă · pânză întoarsă', 'cfbf9f')
    seam = cloth('Punct la manșetă', '97816a')
    gold = cloth('Fir arămiu de probă', 'b3784d')
    def welt(u,t):
        a = tau*u
        r = (.077+.008*max(0.,cos(a))) * (1+.025*sin(9*a+3*t))
        return Vector((r*sin(a),-.206-.050*t+.006*sin(a-.8),r*cos(a)+.007))
    p.grid(linen,[i/10 for i in range(11)],48,welt,cyclic=True,flip=True)
    for t in [.0,.98]:
        p.cord(seam,[welt(i/48,t) for i in range(49)],.003,squash=.8)
    for i in range(39):
        u = (i+.1)/39
        out = Vector((sin(tau*u),0,cos(tau*u)))*.0018
        p.cord(seam,[welt(u,.73)+out,welt(u+.013,.80)+out],.00095,n=5)
    if sample:
        p.cord(gold,[welt(.22 + i*.004,.98) + Vector((.004,0,.004)) for i in range(17)],.0027)
    p.export('manseta-proba.glb' if sample else 'manseta.glb')


if __name__ == '__main__':
    head()
    bib()
    skirt()
    cuff(False)
    cuff(True)
