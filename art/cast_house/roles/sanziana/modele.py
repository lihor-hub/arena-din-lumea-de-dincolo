"""Modele originale, în metri. Regenerare cu Python și bpy 4.5."""
from math import cos, exp, pi, sin
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent
TAU = 2 * pi


def culoare(canal):
    valoare = canal / 255
    return valoare / 12.92 if valoare < .04045 else ((valoare + .055) / 1.055) ** 2.4


def material(nume, hexrgb, asprime=.88):
    vopsea = bpy.data.materials.new(nume)
    vopsea.use_nodes = True
    shader = vopsea.node_tree.nodes.get("Principled BSDF")
    rgb = bytes.fromhex(hexrgb)
    shader.inputs["Base Color"].default_value = (*map(culoare, rgb), 1)
    shader.inputs["Roughness"].default_value = asprime
    return vopsea


def plasă(nume, puncte, fețe, finisaj, neted=True):
    data = bpy.data.meshes.new(nume)
    data.from_pydata([(x, -z, y) for x, y, z in puncte], [], fețe)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    data.materials.append(finisaj)
    for față in data.polygons:
        față.use_smooth = neted
    obiect = bpy.data.objects.new(nume, data)
    bpy.context.collection.objects.link(obiect)
    return obiect


def foi(nume, rânduri, finisaj, închis=False, capete=True):
    lățime = len(rânduri[0])
    fețe = []
    for i in range(len(rânduri) - 1):
        for j in range(lățime if închis else lățime - 1):
            k = (j + 1) % lățime
            fețe.append((i*lățime+j, i*lățime+k, (i+1)*lățime+k, (i+1)*lățime+j))
    if închis and capete:
        fețe += [tuple(reversed(range(lățime))), tuple(range(len(fețe), len(fețe)+lățime))]
    return plasă(nume, [p for rând in rânduri for p in rând], fețe, finisaj)


def traseu(nume, puncte, raze, finisaj, laturi=8, turtire=1):
    centre = [Vector(p) for p in puncte]
    rânduri = []
    for i, (centru, rază) in enumerate(zip(centre, raze)):
        tangentă = (centre[min(i+1, len(centre)-1)] - centre[max(i-1, 0)]).normalized()
        reper = Vector((0, 0, 1)) if abs(tangentă.z) < .93 else Vector((0, 1, 0))
        a = tangentă.cross(reper).normalized()
        b = a.cross(tangentă).normalized()
        rânduri.append([
            centru + rază*(cos(j*TAU/laturi)*a + turtire*sin(j*TAU/laturi)*b)
            for j in range(laturi)
        ])
    return foi(nume, rânduri, finisaj, True)


def închide(obiect, grosime):
    strat = obiect.modifiers.new("Dosul pânzei", "SOLIDIFY")
    strat.thickness = grosime


def exportă(nume):
    # Un obiect per material păstrează separarea editabilă a formelor în script.
    grupuri = {}
    for obiect in bpy.context.scene.objects:
        grupuri.setdefault(obiect.data.materials[0], []).append(obiect)
    for grup in grupuri.values():
        bpy.ops.object.select_all(action="DESELECT")
        for obiect in grup:
            obiect.select_set(True)
            bpy.context.view_layer.objects.active = obiect
            for mod in list(obiect.modifiers):
                bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.context.view_layer.objects.active = grup[0]
        if len(grup) > 1:
            bpy.ops.object.join()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume), export_format="GLB",
        export_animations=False, export_attributes=False, export_vertex_color="ACTIVE",
    )


# Distanțe radiale ale anvelopei, cu fața spre +Z. Profilul e mai plin
# deasupra tâmplei și se strânge sub osul occipital.
CALOTĂ = [
    (.035, .126, .124, .127),
    (.066, .137, .133, .143),
    (.100, .146, .143, .150),
    (.150, .150, .149, .152),
    (.190, .150, .148, .148),
    (.212, .141, .137, .138),
    (.237, .122, .117, .113),
    (.257, .090, .089, .084),
    (.276, .043, .048, .050),
    (.283, .002, .003, .002),
]


def raza(y):
    for (jos, *a), (sus, *b) in zip(CALOTĂ, CALOTĂ[1:]):
        if y <= sus:
            t = (y-jos)/(sus-jos)
            return tuple(p+(q-p)*t for p,q in zip(a,b))
    return tuple(CALOTĂ[-1][1:])


def linia_părului(a):
    # Șuvița lată cade sub cărarea din dreapta, peste tâmpla opusă.
    frunte = max(0, cos(a))
    return .039 + .154 * frunte**.60 + .011 * sin(a) * frunte         - .014 * exp(-((a+.58)/.28)**2)


def păr(a, t):
    y = linia_părului(a) + (.283-linia_părului(a))*t
    lățime, față, ceafă = raza(y)
    a += .23 * sin(pi*t) * cos(a*.7)
    volum = 1.046 + .011*sin(19*a + 4*t) + .007*sin(27*a - 4*t)
    z = cos(a)
    return (sin(a)*lățime*volum, y+.005*t,
            z*(față if z >= 0 else ceafă)*volum-.003)


def coafură(ținut):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bază = material("Șaten, masa părului", "453026", .78)
    șuvițe = [material("Șuvițe de păr "+str(i), ton, .78)
               for i, ton in enumerate(["51392c","4b3329","5b4030"])]
    ață = material("Ață cânepie, prindere", "b19a6c")
    chihlimbar = material("Chihlimbar mat, trei mărgele", "ad8049", .63)
    # O foaie continuă cu variație la vârfuri evită muchiile plutitoare
    # între șuvițe. Valurile urmăresc curbura vizibilă a cărării.
    coloane = 128
    calotă = foi("Calotă cu frunte liberă", [
        [păr(-pi + TAU*j/coloane, i/35) for j in range(coloane)]
        for i in range(36)
    ], bază, True, False)
    culori = calotă.data.color_attributes.new(name="COLOR_0", type="FLOAT_COLOR", domain="POINT")
    for i, vârf in enumerate(culori.data):
        a = -pi + TAU*(i % coloane)/coloane
        t = (i // coloane)/35
        undă = .52 + .24*sin(a*19 + 4*t) + .14*sin(a*27 - 4*t) + .10*cos(a*7)
        cărare = exp(-((a-.34+.62*t)/.055)**2)*sin(pi*t)**.54
        vârf.color = (.69 + .29*undă + .21*cărare, .54 + .25*undă + .17*cărare,
                      .46 + .23*undă + .14*cărare, 1)
    shader = bază.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (.085,.059,.044,1)

    # Coada se strânge peste ceafă. Capătul de lângă ureche lasă
    # libere pavilionul, mandibula și mișcarea capului.
    centre = [
        (.104,.102,-.087), (.095,.076,-.121), (.061,.065,-.151),
        (.016,.060,-.166), (-.032,.053,-.165), (-.075,.049,-.151),
        (-.108,.039,-.124), (-.139,.021,-.088), (-.144,-.015,-.069),
        (-.135,-.051,-.052), (-.118,-.064,-.048),
    ]
    cale = []
    for i in range(len(centre)-1):
        a,b,c,d = [Vector(centre[max(0,min(i+j,len(centre)-1))]) for j in [-1,0,1,2]]
        for k in range(7):
            t = k/7
            cale.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    cale.append(Vector(centre[-1]))
    for fir in range(3):
        puncte, raze = [], []
        for i, centru in enumerate(cale):
            t = i/(len(cale)-1)
            tang = (cale[min(i+1,len(cale)-1)] - cale[max(0,i-1)]).normalized()
            a = tang.cross(Vector((0,1,.21))).normalized()
            b = a.cross(tang)
            fază = TAU*(4.4*t+fir/3)
            volum = (.010+.006*sin(pi*t))*(1-.52*t**8)
            puncte.append(centru + volum*(a*cos(fază)+b*sin(fază)))
            raze.append(volum*.80)
        traseu("Viță din coadă", puncte, raze, șuvițe[fir], 9)
    for y in [-.027,-.033,-.039]:
        x = -.144 + (abs(y)-.027)*.19
        z = -.062
        cerc = [(x+.018*sin(j*TAU/20), y+.004*cos(j*TAU/20), z+.019*cos(j*TAU/20))
                for j in range(21)]
        traseu("Legătură strânsă la ceafă", cerc, [.0015]*len(cerc), ață, 6)
    for i in range(3):
        p = (-.153+i*.009, -.026-i*.005, -.047+i*.002)
        traseu("Mărgea prinsă de nod", [(p[0],p[1]-.005,p[2]), p, (p[0],p[1]+.005,p[2])],
               [.0025,.0055,.0018], chihlimbar, 8)

    # Pistrui pe pomeți, în afara anvelopei ochilor și a gurii.
    # Pozițiile sondajului diferă între cele două sculpturi canonice.
    pistrui = material("Pistrui pe pomeți", "ad7653")
    probe = {
        "vale": [(.065,.098,.11247),(.074,.10,.1102),(.082,.097,.10789),(.091,.091,.09853)],
        "taram": [(.065,.098,.11191),(.074,.10,.10856),(.082,.097,.1021),(.091,.091,.08825)],
    }
    for s in [-1,1]:
        for i,(x,y,z) in enumerate(probe[ținut]):
            r = [.0017,.0021,.0014,.0018][i]
            x *= s
            puncte = [(x,y,z+.0017)] + [
                (x+r*cos(a), y+r*.82*sin(a), z+.0016-r*.74*cos(a)*s)
                for a in [TAU*j/9 for j in range(9)]
            ]
            plasă("Pistrui mărunt", puncte, [(0,1+j,1+(j+1)%9) for j in range(9)], pistrui)
    exportă("carare-"+ținut+".glb")


def vestă():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    postav = material("Postav verde de uz", "57654c")
    margine = material("Bentită cu muchie roasă", "97845c")
    pânză = material("Buzunar din pânză deasă", "937a56")
    dos = material("Dublură în umbra gurii", "594934")
    petec = material("Petec pus oblic", "ad9163")
    fir = material("Ață de in", "d1b785")
    lemn = material("Prindere de lemn", "694b35", .77)
    # Panoul suprapus pleacă de la umăr și se îngustează spre gât.
    # Foi cu curbură diferită la cheotoare și la marginea tivului.
    secțiuni = [
        (.071,-.125,.081,.096,.150,.146),
        (.116,-.143,.100,.102,.160,.153),
        (.188,-.150,.098,.108,.166,.150),
        (.254,-.150,.088,.110,.167,.155),
        (.305,-.142,.065,.093,.158,.147),
        (.344,-.125,.028,.080,.142,.138),
        (.378,-.103,-.026,.061,.116,.111),
        (.394,-.084,-.057,.053,.101,.099),
    ]
    cale = [
        [(xa+(xb-xa)*t,y,za*(1-t)+zb*t+(zm-(za+zb)*.5)*4*t*(1-t))
         for t in [i/16 for i in range(17)]]
        for y,xa,xb,za,zm,zb in secțiuni
    ]
    închide(foi("Față petrecută cu răscroială", cale, postav), .0038)
    for muchie in (0,-1):
        traseu("Margine întoarsă la cusătură", [Vector(r[muchie])+Vector((0,0,.001)) for r in cale],
               [.0042]*len(cale), margine)
    traseu("Tiv de vestă", cale[0], [.004]*len(cale[0]), margine)
    traseu("Cui mic din lemn", [(.031,.297,.153),(.044,.308,.162),(.057,.318,.156)],
           [.004,.006,.003], lemn, 9)
    traseu("Cheotoare", [(.028,.314,.156),(.045,.320,.165),(.058,.310,.162),(.055,.301,.160)],
           [.0018]*4, fir, 7)

    # Pouch has a hollow indicated by a real hemmed lip, front billow,
    # narrow side gusset, and a hem that closes into the vest.
    rânduri = []
    for j in range(12):
        t = j/11
        y = .095+.138*t
        cx = -.051+.015*t
        w = .049 + .013*sin(pi*t*.92)
        z = .151 + .016*t
        swell = .029*sin(pi*(.17+.69*t))
        rânduri.append([
            (cx+w*q,y+.011*q*t+.005*q*q*(1-t),z+swell*(1-q*q))
            for q in [i/8-1 for i in range(17)]
        ])
    închide(foi("Buzunar cu burduf scurt", rânduri, pânză), .0045)
    traseu("Tivul gros al gurii", rânduri[-1], [.0047]*len(rânduri[-1]), pânză)
    buza_interioară = [(x,y-.005,z-.005) for x,y,z in rânduri[-1]]
    buza_din_spate = [(x,y+.002,.161) for x,y,z in rânduri[-1]]
    închide(foi("Gura buzunarului întoarsă spre dos", [buza_din_spate,buza_interioară], dos), .004)
    for marg in [0,-1]:
        traseu("Burduf pliat sub cusătura laterală", [r[marg] for r in rânduri], [.0035]*len(rânduri), pânză)
    traseu("Tivul de jos al buzunarului", rânduri[0], [.0033]*len(rânduri[0]), margine)
    puncte = [(-.095,.142,.177),(-.057,.132,.184),(-.022,.146,.190),
              (-.018,.182,.197),(-.049,.192,.197),(-.085,.180,.187)]
    închide(plasă("Petecul buzunarului", puncte, [(0,1,2,3,4,5)], petec, False), .003)
    for i,(x,y,z) in enumerate([(-.082,.159,.189),(-.058,.159,.199),(-.034,.163,.199)]):
        traseu("Împunsătura numărată "+str(i+1),
               [(x-.005,y-.004,z-.003),(x-.003,y-.004,z),(x+.003,y+.005,z),(x+.005,y+.006,z-.003)],
               [.0018]*4, fir, 7)
    for i in range(7):
        x = -.081+i*.0083
        y = .140 - (3-abs(i-3))*.0016
        z = .181 + i*.0015
        traseu("Surfilare la petec", [(x,y,z),(x+.004,y+.004,z+.003)], [.0011]*2, fir, 6)
    exportă("vesta.glb")


if __name__ == "__main__":
    coafură("vale")
    coafură("taram")
    vestă()
