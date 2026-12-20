"""Construiește piesele Costea cu Blender Python și le exportă lângă manifest."""
from math import cos, exp, pi, sin, sqrt
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def material(nume, hex_rgb, rugozitate=.88, metal=0.0, țesut=False):
    def canal(c):
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4

    srgb = tuple(int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
    rgb = tuple(canal(c) for c in srgb)
    m = bpy.data.materials.new(nume)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    pbr = m.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = (*rgb, 1)
    pbr.inputs["Roughness"].default_value = rugozitate
    pbr.inputs["Metallic"].default_value = metal
    if țesut:
        # Raport repetabil al urzelii și bătăturii. Pigmentul e încorporat în GLB.
        imagine = bpy.data.images.new(nume, width=32, height=32, alpha=False)
        rng = Random(31)
        pixeli = []
        for y in range(32):
            for x in range(32):
                urzeală = cos(x*pi/2)*cos(y*pi/4)
                bătătură = cos(y*pi/2)*sin(x*pi/4)
                gain = 1+.067*urzeală+.050*bătătură+rng.uniform(-.041,.041)
                pixeli.extend([min(1.0, c*gain) for c in srgb]+[1.0])
        imagine.pixels = pixeli
        imagine.pack()
        textură = m.node_tree.nodes.new("ShaderNodeTexImage")
        textură.image = imagine
        m.node_tree.links.new(textură.outputs["Color"],pbr.inputs["Base Color"])
    return m


class Plasă:
    def __init__(self):
        self.vârfuri = []
        self.fețe = []
        self.materiale = []
        self.indici = []

    def adaugă(self, puncte, fețe, finisaj):
        decalaj = len(self.vârfuri)
        self.vârfuri.extend(puncte)
        self.fețe.extend(tuple(i + decalaj for i in f) for f in fețe)
        if finisaj not in self.materiale:
            self.materiale.append(finisaj)
        self.indici.extend([self.materiale.index(finisaj)] * len(fețe))

    def suprafață(self, rânduri, finisaj, închis=False):
        n = len(rânduri[0])
        fețe = []
        for j in range(len(rânduri) - 1):
            for i in range(n if închis else n - 1):
                k = (i + 1) % n
                fețe.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i))
        self.adaugă([p for rând in rânduri for p in rând], fețe, finisaj)

    def șnur(self, puncte, rază, finisaj, grosime_z=1):
        inele = []
        for i, p in enumerate(puncte):
            p = Vector(p)
            t = (Vector(puncte[min(i+1, len(puncte)-1)]) -
                 Vector(puncte[max(0, i-1)])).normalized()
            a = t.cross(Vector((0, 0, 1)))
            if a.length < .02:
                a = t.cross(Vector((0, 1, 0)))
            a.normalize()
            b = t.cross(a)
            r = rază[i] if isinstance(rază, list) else rază
            inele.append([p + r*(cos(j*pi/4)*a + sin(j*pi/4)*b*grosime_z)
                          for j in range(8)])
        self.suprafață(inele, finisaj, True)

    def obiect(self, nume, neted=True):
        mesh = bpy.data.meshes.new(nume)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vârfuri], [], self.fețe)
        for m in self.materiale:
            mesh.materials.append(m)
        for pol, index in zip(mesh.polygons, self.indici):
            pol.material_index = index
            pol.use_smooth = neted
        uv = mesh.uv_layers.new(name="Urzeală")
        for buclă in mesh.loops:
            x,y,z = self.vârfuri[buclă.vertex_index]
            uv.data[buclă.index].uv = (39*(x+.72*z), 39*y)
        mesh.update()
        obj = bpy.data.objects.new(nume, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def curbă(puncte, pași=6):
    """Catmull-Rom pentru margini, cute și șuvițe."""
    p = [Vector(v) for v in puncte]
    ext = [p[0], *p, p[-1]]
    rezultat = []
    for i in range(len(p)-1):
        a, b, c, d = ext[i:i+4]
        for j in range(pași):
            t = j / pași
            rezultat.append(.5*((2*b) + (-a+c)*t +
                                 (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
    return [*rezultat, p[-1]]


def exportă(nume):
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / f"{nume}.glb"), export_format="GLB",
        export_yup=True, export_animations=False, export_extras=False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def cusătură(plasă, puncte, pas, fir, rază=.00125, lungime=.62, oblic=.003):
    puncte = [Vector(p) for p in puncte]
    dist = [0.0]
    for a, b in zip(puncte, puncte[1:]):
        dist.append(dist[-1] + (b-a).length)

    def loc(d):
        for i in range(1, len(dist)):
            if dist[i] >= d:
                return puncte[i-1].lerp(puncte[i], (d-dist[i-1])/(dist[i]-dist[i-1]))
        return puncte[-1]

    for i in range(int(dist[-1]/pas)):
        a, b = loc(i*pas), loc((i+lungime)*pas)
        tangentă = (b-a).normalized()
        lateral = Vector((-tangentă.y, tangentă.x, 0)) * oblic
        vârf = a.lerp(b, .5) + Vector((0, 0, .0007))
        plasă.șnur([a-lateral, vârf, b+lateral], [rază*.7, rază, rază*.64], fir)


def glugă():
    lână = material("Postav moale de drum", "4f4a50", .96, țesut=True)
    întăritură = material("Bandă de postav tocită", "665c5b", .95, țesut=True)
    tiv = material("Dos de lână brună", "322c30")
    fir = material("Ață răsucită de in", "8b7967")
    # Arcul lasă fruntea, ochii și maxilarul din față libere.
    față = curbă([
        (-.064, -.106, .090), (-.098, -.046, .094), (-.110, .037, .087),
        (-.109, .105, .094), (-.098, .171, .102), (-.102, .221, .117),
        (-.066, .253, .108), (.005, .273, .105), (.062, .247, .111),
        (.101, .216, .119), (.099, .173, .102), (.108, .105, .092),
        (.111, .032, .086), (.091, -.052, .094), (.064, -.109, .092),
    ], 4)
    mantou = Plasă()
    umbră = [(-.128,-.107,.097),(-.156,-.053,.091),(-.181,.037,.091),
        (-.187,.105,.091),(-.172,.180,.128),(-.147,.247,.135),
        (-.083,.315,.134),(.005,.332,.122),(.075,.308,.130),
        (.146,.248,.135),(.174,.181,.126),(.191,.103,.093),
        (.185,.032,.089),(.145,-.057,.093),(.120,-.114,.098)]
    marginea = curbă(umbră,4)
    profile = []
    for i, (p, q) in enumerate(zip(față, marginea)):
        s = 2*i/(len(față)-1)-1
        cută = .013*sin(i*.36)*abs(s)**2
        profile.append(curbă([
            (p.x, p.y, p.z-.017),
            (p.x, p.y, p.z+.010),
            (q.x, q.y, q.z+.016),
            (q.x*1.03+.009, .126+(q.y-.126)*1.10, -.027+cută),
            (q.x*.95+.010, .141+(q.y-.141)*.99, -.123+cută),
            (q.x*.64+.010, .147+(q.y-.147)*.71, -.189+cută*.53),
            (q.x*.29+.009, .155+(q.y-.155)*.35, -.220),
            (q.x*.013+.008, .157+(q.y-.157)*.013, -.231),
        ], 5))
    rânduri = list(zip(*profile))
    mantou.suprafață(rânduri[:7], tiv)
    mantou.suprafață(rânduri[6:], lână)
    mantou.șnur(rânduri[5], .0039, întăritură, .75)
    cusătură(mantou, [Vector(v)+Vector((0,0,.0013)) for v in rânduri[6]],
             .013, fir, .0008, oblic=.0018)
    creștet = [Vector(r[len(față)//2])+Vector((0,.0018,0)) for r in rânduri[12:-3]]
    mantou.șnur(creștet, .0019, întăritură)
    mantou.obiect("Glugă cu cusătură pe creștet")


def tâmple():
    păr = material("Păr castaniu închis", "2c2023", .89)
    reflex = material("Fibră de păr șatenă", "48363a", .93)
    sur = material("Fire cărunte la tâmple", "776966", .92)
    p = Plasă()
    for semn in (-1, 1):
        # Favoritul subțire se strânge peste marginea din fața urechii.
        contur = [
            (.193, .117, .067, .011), (.173, .117, .071, .010),
            (.148, .114, .074, .008), (.125, .111, .077, .006),
            (.109, .105, .080, .004), (.097, .099, .082, .001),
        ]
        p.suprafață([[(semn*(x+.0025*cos(t*pi)), y+.004*t, z+t*w)
                     for t in (j/6 for j in range(-6,7))]
                     for y,x,z,w in contur], păr)
        for i in range(4):
            q = (i-1.6)*.28
            puncte = curbă([(semn*(x+.003), y+.004*q, z+q*w)
                             for y,x,z,w in contur[:-1]], 3)
            r = [.00015 + .00075*sin(pi*j/(len(puncte)-1))**.62 for j in range(len(puncte))]
            p.șnur(puncte,r,sur if i in (0,2) else reflex,.64)
    p.obiect("Fire sure și linia favoriților")


def creștet():
    păr = material("Păr castaniu periat", "2b2024", .85)
    luciu = material("Șuvițe de păr pieptănate", "3e2e33", .89)
    reflex = material("Câteva fire cărunte", "615553", .92)
    p = Plasă()
    # Secțiunile au o rază frontală mai mare decât la ceafă. Volumele
    # suprapuse și cărarea sunt sculptate peste reperele existente.
    secțiuni = [
        (.039,.136,.132),(.08,.140,.136),(.13,.144,.140),
        (.18,.145,.151),(.23,.141,.161),(.255,.127,.155),
        (.28,.107,.138),(.30,.078,.115),(.313,.056,.073),
        (.328,.023,.032),(.334,.001,.001),
    ]
    def punct(a, t):
        față = cos(a)
        y0 = .101 + .122*max(0, față)**1.11 - .056*max(0, -față)
        y0 += .011*sin(2*a)*max(0, față) + .003*sin(5*a)
        y = y0 + (.334-y0)*t
        for (h,r,rf),(h1,r1,rf1) in zip(secțiuni,secțiuni[1:]):
            if y <= h1+.00001:
                f = (y-h)/(h1-h)
                lateral = r+(r1-r)*f
                frontal = rf+(rf1-rf)*f
                r = lateral + (frontal-lateral)*max(0,față)**1.7
                break
        relief = (.0038*sin(10*a+6*t)+.0023*sin(16*a+7*t))*sin(pi*t)**.77
        x = (r+relief)*sin(a)-.004*t
        z = -.013+(r+relief)*față
        return (x,y,z)

    p.suprafață([[punct(j*pi/36, i/16) for j in range(72)]
                 for i in range(17)], păr, True)
    for i in range(23):
        a = i*2*pi/23
        puncte = []
        for j in range(11):
            t = .14 + (.043+.006*sin(i*1.7))*j
            x,y,z = punct(a+.39*t, t)
            puncte.append((x+.0006*sin(a), y+.0009, z+.0006*cos(a)))
        p.șnur(puncte, [.00013 + .00087*sin(pi*j/10) for j in range(11)],
                reflex if i in (4, 17, 18) else luciu, .65)
    p.obiect("Păr dat pe-o parte")


def monedă(plasă, centru, finisaj, șters, solzi):
    # Dintele lipsă aparține banului fictiv al Zmeului.
    inele = []
    for factor, z in ((.97, -.0028), (1, -.0017), (1, .0014), (.94, .0027)):
        rând = []
        for i in range(48):
            a = 2*pi*i/48
            r = .024*factor*(.72 if i in (8, 9) else .91 if i in (7, 10) else 1)
            rând.append((centru[0]+r*cos(a)*.94, centru[1]+r*sin(a),
                         centru[2]+z+.12*r*sin(a)))
        inele.append(rând)
    plasă.suprafață(inele, șters, True)
    plasă.adaugă(inele[-1], [tuple(reversed(range(48)))], finisaj)
    plasă.adaugă(inele[0], [tuple(range(48))], finisaj)
    x, y, z = centru
    for i in range(2):
        for j in range(3 - i):
            q = x + (j-1)*.008 + i*.004
            h = y + .001+i*.007
            plasă.șnur([(q-.004,h+.004,z+.004), (q,h,z+.0044),
                         (q+.004,h+.004,z+.004)], .001, solzi)


def suman(cheie, culoare, margine, culoare_petec, culoare_fir, lățime, înălțime):
    stofă = material("Lână împâslită", culoare, .96, țesut=True)
    dos = material("Margine din lână tocită", margine)
    petec = material("Față de buzunar din pânză", culoare_petec, .96, țesut=True)
    fir = material("Fir de in neregulat", culoare_fir)
    lemn = material("Nasture de corn afumat", "4e4038", .68)
    bronz = material("Ban de aramă patinat", "796143", .71, .21)
    muchie = material("Muchie frecată de deget", "c1955c", .73, .24)
    gravură = material("Rânduri de solzi bătuți", "554637", .81, .10)
    p = Plasă()

    def adâncime(x,y):
        return .153 - .72*x*x - .23*(y-.32)**2

    # Foile stau pe pieptul sumanului, între mâneci și peste vechea închidere.
    stânga = curbă([(-.052,.551), (-.095,.473), (-.064,.365), (-.026,.255),
                    (-.040,.123)], 5)
    dreapta = curbă([(-.035,.565), (.045*lățime,.475), (.119*lățime,.357),
                     (.122*lățime,.249), (.067*lățime,.124)], 5)
    rânduri = []
    for i, (s,d) in enumerate(zip(stânga,dreapta)):
        rând = []
        for j in range(13):
            f = j/12
            x,y = s.lerp(d,f)
            z = adâncime(x,y) + .006 + .014*sin(pi*f)
            z += .002*sin(f*19+y*23) + .001*cos(y*81+3*f)
            rând.append((x,y,z))
        rânduri.append(rând)
    p.suprafață(rânduri, stofă)
    for col in (0,-1):
        tiv = [Vector(r[col]) for r in rânduri]
        fund = [(x,y,z-.022) for x,y,z in tiv]
        p.suprafață([fund,tiv], dos)
        p.șnur(tiv, .0026, dos)
        cusătură(p, [Vector(r[1 if col==0 else -2]) + Vector((0,0,.0013))
                     for r in rânduri], .0125, fir, .00085)
    for r in [rânduri[0], rânduri[-1]]:
        p.suprafață([[(x,y,z-.023) for x,y,z in r],r],dos)
        p.șnur(r, .0031, dos)

    # Buzunar aplicat, cu cută de volum, fund rotunjit și buză răsfrântă.
    cx = .041 if cheie != "priveghi" else .029
    cy = înălțime
    rânduri = []
    for i, (dy,w) in enumerate([(-.080,.024), (-.074,.039), (-.059,.046),
                                 (-.025,.046), (.000,.045), (.013,.041)]):
        rând = []
        for j in range(15):
            t = (j-7)/7
            x = cx+t*w
            y = cy+dy-.082*(x-cx)+.003*cos(t*pi*.8)
            z = .167+(1-t*t)*(.010+.007*sin(i*pi/7)) + .002*sin(t*9)
            rând.append((x,y,z))
        rânduri.append(rând)
    p.suprafață(rânduri, petec)
    for col in (0,-1):
        l = [Vector(r[col]) for r in rânduri]
        p.șnur(l,.0026,dos)
        cusătură(p, [Vector(r[1 if col==0 else -2])+Vector((0,0,.0016))
                     for r in rânduri], .009, fir, .00115, oblic=.0025)
    p.șnur(rânduri[0], .0024, dos)
    p.șnur(rânduri[-1], .0041, dos)
    cusătură(p, [Vector(v)+Vector((0,0,.002)) for v in rânduri[-2]], .009, fir, .00095)
    if cheie == "vale":
        monedă(p, (cx+.004, cy+.015, .179), bronz, muchie, gravură)
        # Întăritură fixată acolo unde intră degetul.
        for i in range(4):
            x = cx+.028 + i*.0039
            p.șnur([(x-.007,cy-.005,.181), (x-.003,cy+.001,.183),
                     (x,cy+.007,.180)], .0013, fir)
    else:
        capac = []
        for i in range(5):
            f = i/4
            capac.append([(cx+t*(.047-.004*f), cy+.021-.034*f-.008*t,
                           .169+.017*sin(f*pi*.76)+.004*(1-t*t))
                          for t in (j/9 for j in range(-9,10))])
        p.suprafață(capac,dos)
        p.șnur(capac[-1],.0021,stofă)
        cusătură(p,[Vector(v)+Vector((0,0,.0015)) for v in capac[-2]],
                 .011,fir,.00085)
    # Copcă orizontală cu un ochi de fir, sub guler.
    y = .479 if cheie in ("vale", "munte") else .453
    p.șnur([(-.075,y-.004,.160), (-.056,y-.001,.180), (-.032,y,.185),
             (-.002,y+.004,.176), (.017,y+.003,.171)], .0048, dos)
    p.șnur([(-.045,y-.007,.185), (-.038,y,.193), (-.016,y+.002,.192),
             (-.007,y+.006,.181)], [.004,.006,.006,.003], lemn, .71)
    p.obiect("Închidere, buzunar și întăritură de suman")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    glugă()
    tâmple()
    exportă("gluga")
    tâmple()
    exportă("tample")
    creștet()
    tâmple()
    exportă("par")
    for args in (
        ("vale", "55454c", "50383b", "6e594e", "927d6b", 1.0, .287),
        ("targ", "565057", "483f42", "625354", "786e65", .91, .282),
        ("lunca", "645b52", "514948", "736657", "7c6f5f", .92, .271),
        ("munte", "56565a", "45434b", "64564e", "817669", 1.09, .279),
        ("priveghi", "605157", "51444c", "6f5554", "826e63", .91, .280),
    ):
        suman(*args)
        exportă("suman_" + args[0])


if __name__ == "__main__":
    main()
