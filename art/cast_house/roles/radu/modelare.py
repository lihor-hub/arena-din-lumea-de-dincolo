"""Geometrie originală pentru Boierul Radu. Necesită Python cu bpy 4.5.
Coordonatele de lucru sunt în metri, în spațiul articulației Godot.
"""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def xyz(v):
    x, y, z = v
    return (x, -z, y)


def culoare(hexazecimal):
    canale = [int(hexazecimal[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
                 for c in canale) + (1,)


def material(nume, cod, rugozitate=.83, metal=0):
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = culoare(cod)
    mat.use_nodes = True
    principal = mat.node_tree.nodes.get("Principled BSDF")
    principal.inputs["Base Color"].default_value = mat.diffuse_color
    principal.inputs["Roughness"].default_value = rugozitate
    principal.inputs["Metallic"].default_value = metal
    return mat


def plasă(nume, puncte, fețe, materiale, indici=None, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([xyz(v) for v in puncte], [], fețe)
    mesh.update()
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    for mat in materiale:
        mesh.materials.append(mat)
    for i, poligon in enumerate(mesh.polygons):
        poligon.use_smooth = neted
        if indici is not None:
            poligon.material_index = indici[i]
    return obj


def foi(rânduri, închis=False):
    nr = len(rânduri[0])
    fețe = []
    for rând in range(len(rânduri) - 1):
        for i in range(nr if închis else nr - 1):
            a = rând * nr + i
            b = rând * nr + (i + 1) % nr
            fețe.append((a, b, b + nr, a + nr))
    return fețe


def inele(nume, profil, mat, n=48, tălpi=True):
    rânduri = [[p(tau * i / n) for i in range(n)] for p in profil]
    fețe = foi(rânduri, True)
    if tălpi:
        fețe += [tuple(reversed(range(n))),
                 tuple(range((len(profil) - 1) * n, len(profil) * n))]
    return plasă(nume, sum(rânduri, []), fețe, [mat])


def șnururi(nume, trasee, mat, laturi=7):
    puncte, fețe = [], []
    for traseu in trasee:
        puncte_locale = []
        for i, (poziție, rază) in enumerate(traseu):
            p = Vector(poziție)
            tangentă = Vector(traseu[min(i + 1, len(traseu) - 1)][0]) - Vector(traseu[max(i - 1, 0)][0])
            tangentă.normalize()
            ax = Vector((0, 0, 1))
            if abs(tangentă.dot(ax)) > .95:
                ax = Vector((1, 0, 0))
            b = tangentă.cross(ax).normalized()
            a = b.cross(tangentă).normalized()
            puncte_locale.append([tuple(p + rază * (a*cos(j*tau/laturi) + b*sin(j*tau/laturi)))
                                   for j in range(laturi)])
        offset = len(puncte)
        puncte.extend(sum(puncte_locale, []))
        fețe.extend(tuple(offset + i for i in reversed(f)) for f in foi(puncte_locale, True))
        fețe += [tuple(offset+i for i in range(laturi)),
                 tuple(len(puncte)-1-i for i in range(laturi))]
    return plasă(nume, puncte, fețe, [mat])


def deschide_scena():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for mesh in list(bpy.data.meshes):
        if not mesh.users:
            bpy.data.meshes.remove(mesh)


def cap():
    postav = material("Postavul cusut al căciulii", "542639")
    margine = material("Blană tunsă", "48312a")
    uzură = material("Blană pieptănată pe muchie", "64463a")
    fir = material("Fir de tiv", "8f6957")
    barbă = material("Barbă castanie tunsă", "30201c")
    barbă_lumină = material("Șuvițe argintii", "6e594e")
    păr = material("Păr cărunt pe la tâmple", "49362e")

    def bonetă(y, x, z, offset, pantă, cută=0):
        return lambda t: (x*sin(t)+offset, y + pantă*sin(t) + cută*cos(2*t),
                          z*cos(t)-.012)

    clini = [
        bonetă(.265,.130,.129,0,-.003),
        bonetă(.300,.132,.148,0,-.003),
        bonetă(.345,.135,.146,-.004,-.010,.003),
        bonetă(.384,.116,.122,-.012,-.015,.004),
        bonetă(.413,.087,.078,-.021,-.012,.005),
        bonetă(.425,.058,.048,-.022,-.007,.003),
        bonetă(.426,.009,.009,-.022,0),
    ]
    inele("Bonetă asimetrică în șase clini", clini, postav)
    cusut = material("Cusătura de postav", "643449")
    șnururi("Cusătura dintre clini", [
        [(tuple(v + d for v,d in zip(r(t), (.0008*sin(t),.0009,.0008*cos(t)))), .0011)
         for r,t in zip(clini[2:], [t-.03,t-.016,t,t+.012,t+.024])]
        for t in [.42,1.56,2.52,3.54,4.59,5.55]
    ], cusut, 5)

    def blană(y, rx, rz, r):
        def punct(t):
            ondă = sin(17*t) + .43*cos(25*t+.4)
            return ((rx+r*ondă)*sin(t), y+.008*cos(t)-.005*sin(t)+.0015*ondă,
                    (rz+r*ondă)*cos(t)-.004)
        return punct

    inele("Margine rotunjită și petrecută", [
        blană(.190,.135,.137,.0008),
        blană(.193,.144,.146,.0017),
        blană(.224,.148,.150,.0019),
        blană(.283,.148,.164,.0016),
        blană(.313,.147,.162,.0014),
        blană(.327,.139,.155,.0013),
    ], margine, 96, False)
    cusătură = blană(.317,.148,.165,.001)
    șnururi("Tivul căciulii", [[(cusătură(tau*i/96), .00145) for i in range(97)]], uzură)
    punct = blană(.254,.149,.158,.0013)
    șnururi("Puncte de întărire la prindere", [
        [(tuple(v + d for v, d in zip(punct(.51 + i*.027), offset)), .0012)
         for offset in [(0, -.013, .001), (.002, -.005, .006), (.004, .003, .005)]]
        for i in range(5)], fir)

    # Trepte de sub bărbie, cu intrare în suprafața pielii pe margini.
    # Șanțul central și asimetria se estompează spre lobii maxilarului.
    profil = [
        (-.067,.026,.067,.083,.003),
        (-.061,.043,.063,.099,.004),
        (-.049,.057,.058,.108,.003),
        (-.031,.066,.049,.119,.001),
        (-.018,.072,.044,.123,0),
        (-.005,.074,.046,.118,0),
        (.002,.070,.057,.111,0),
        (.006,.062,.060,.109,0),
    ]

    def bărbie(rând, u):
        y, l, spate, față, despicătură = rând
        centru = .003 + y*.045
        x = centru + l*u
        ab = abs(u)
        arcuire = max(0, 1-u*u)**.52
        despărțire = max(0, 1-ab*7)*despicătură
        margine = .003*sin(33*u+18*y) + .002*cos(54*u)
        if y < -.044:
            y += .020*ab**1.8 + .004*max(0,1-ab*6)
        elif y > -.010:
            y += .004*ab**1.8
        return (x, y + margine*.31 + .001*u,
                spate + (față-spate)*arcuire - despărțire + .0015*cos(30*u))

    rânduri = [[bărbie(r, i/16-1) for i in range(33)] for r in profil]
    lățime = len(rânduri[0])
    capăt = len(rânduri) - 1
    margini = [*range(lățime),
               *[lățime*i + lățime - 1 for i in range(1, capăt)],
               *range(lățime*(capăt+1)-1, lățime*capăt-1, -1),
               *[lățime*i for i in range(capăt-1, 0, -1)]]
    puncte = sum(rânduri, [])
    spate = len(puncte)
    puncte.extend((x,y,z-.020) for x,y,z in [puncte[i] for i in margini])
    fețe = foi(rânduri)
    for i, u in enumerate(margini):
        j = (i+1) % len(margini)
        fețe.append((u,spate+i,spate+j,margini[j]))
    plasă("Contur maxilar și barbă cu două vârfuri", puncte, fețe, [barbă])
    fire = []
    for j, a in enumerate([-.78,-.59,-.41,-.22,.19,.33,.62,.75]):
        traseu = []
        început = 1 + j%2
        for i in range(început, început+3):
            p = bărbie(profil[i], a * (1-(i-1)*.025))
            traseu.append(((p[0],p[1],p[2]+.0007), [.00023,.00049,.00028][i-început]))
        fire.append(traseu)
    șnururi("Fire rupte de lumină sub bărbie", fire, barbă_lumină, 5)

    for s in [-1, 1]:
        tâmplă = [
            ((s*.101,.180,.062), .0038),
            ((s*.102,.159,.061), .009),
            ((s*.103,.134,.056), .010),
            ((s*.100,.114,.056), .008),
            ((s*.096,.098,.048), .005),
            ((s*.090,.084,.046), .001),
        ]
        șnururi(f"Perciune {s}", [tâmplă], păr, 10)
        șnururi(f"Fire la tâmplă {s}", [
            [((x - s*(.004+i*.0022), y+.003*i, z+r*.80-i*.0018), r*.12)
             for (x,y,z), r in tâmplă[1:]]
            for i in range(3)], barbă_lumină, 5)


def haină(sală):
    postav = material("Postav de audiență" if sală else "Postav lânos de moșie",
                       "70243d" if sală else "65213a", .77 if sală else .94)
    panou = material("Clin petrecut", "772d45" if sală else "652c42", .82)
    căptușeală = material("Dosul de mătase" if sală else "Dosul de postav",
                           "a57d60" if sală else "49363b", .58 if sală else .9)
    paspoal = material("Șnur de margine", "a0764f" if sală else "8b5f50")
    tiv = material("Ață ceruită", "c39a70" if sală else "9d795e")
    blană = material("Guler de blană tunsă", "634535")
    metal = material("Alamă lustruită la atingere", "be8b48", .32, .64)
    patină = material("Alamă în adâncitură", "775333", .61, .47)
    aur = material("Șnur răsucit de mătase gălbuie", "c28e49", .66)
    aur_deschis = material("Firul răsucit al șnurului", "dbac68", .61)

    # În jurul volumului de bază al lui Radu, cu loc pentru mâneci la umeri.
    # De jos în sus, fiecare rând are pantă și adâncime proprii, ca un tipar.
    profil = [
        (-.499,.227,.183,-.016),(-.475,.229,.184,-.016),(-.402,.230,.181,-.017),
        (-.295,.222,.176,-.013),(-.183,.209,.168,-.010),(-.073,.203,.170,-.002),
        (.015,.198,.177,.003),(.081,.194,.176,.004),(.171,.192,.172,.004),
        (.274,.206,.177,.005),(.370,.215,.178,.003),(.444,.223,.171,-.002),
        (.500,.222,.176,-.006),(.535,.200,.171,-.007),(.567,.153,.151,-.003),
        (.601,.092,.120,.001),(.618,.074,.073,.003),(.627,.069,.065,.003),
    ]

    def punct(rând, t, adaos=0):
        y, l, a, z = rând
        clin = max(0, min(1, (0.12-y)*2.1))
        văl = .006*clin*cos(6*t) + .003*cos(3*t-.2)
        return ((l+văl+adaos)*sin(t), y + clin*(.013*cos(t-.26)+.005*sin(3*t)),
                z + (a+văl+adaos)*cos(t))

    def rând_la(y):
        for jos, sus in zip(profil, profil[1:]):
            if jos[0] <= y <= sus[0]:
                raport = (y-jos[0])/(sus[0]-jos[0])
                return tuple(a + (b-a)*raport for a,b in zip(jos,sus))
        return profil[0] if y < profil[0][0] else profil[-1]

    def la(y, t, adaos=0):
        return punct(rând_la(y), t, adaos)

    def deschidere(y):
        return -.18 + .48*max(0, min(1, (y-.03)/.60))

    # Corpul e deschis în V numai sus. Gura poalelor se mută ușor într-o parte.
    # Marginea se leagă la loc prin suprapunerea clinului din față.
    rânduri = []
    for rând in profil:
        y = rând[0]
        jumătate = max(0, (y-.50)/.127)*.75 + max(0, (-y-.29)/.22)*.16 + .025
        st = deschidere(y) + jumătate
        dr = deschidere(y) + tau - jumătate
        rânduri.append([punct(rând, st+(dr-st)*i/72) for i in range(73)])
    plasă("Trup croit al hainei", sum(rânduri, []), foi(rânduri), [postav])
    # Buza pliată a deschiderii, cu dos de stofă sau mătase.
    for capăt in [0,-1]:
        bordură = []
        for z, rând in zip(profil, rânduri):
            x,y,d = rând[capăt]
            bordură.append([(x*.92,y,d*.92), (x,y,d), (x*1.012,y,d*1.012)])
        fețe = foi(bordură)
        plasă(f"Dos îndoit {capăt}", sum(bordură, []),
              fețe if capăt == 0 else [tuple(reversed(f)) for f in fețe], [căptușeală])

    suprapunere = []
    for y in [-.434,-.360,-.284,-.191,-.102,.006,.094,.174,.259,.346,.423,.483,.512,.532]:
        t = deschidere(y)
        lățime = .25 if y < .43 else max(.07, (.57-y)*1.75)
        suprapunere.append([la(y,t+lățime*(i/4-1),.006 + .004*sin(pi*i/8)) for i in range(9)])
    plasă("Clin suprapus al închiderii", sum(suprapunere, []), foi(suprapunere), [panou])
    șnururi("Paspoal petrecut",
            [[(rând[0], .0024) for rând in suprapunere],
             [(rând[-1], .0030) for rând in suprapunere]], paspoal)
    șnururi("Tiv cu întoarcere", [[(la(-.478, t*tau/100,.0015),.0025)
                                      for t in range(102)]], căptușeală)

    # Bordură de guler din două semigulere cu revere joase. Striația
    # neregulată seamănă cu blana tunsă, fără să adauge un fald în fața ochilor.
    if not sală:
        rânduri = []
        for y, start, adaos in [(.477,1.08,.005),(.502,.99,.011),(.545,.83,.013),
                                 (.573,.70,.012),(.610,.64,.009),(.626,.63,.003)]:
            rânduri.append([la(y+.003*sin(i*1.8),start+(tau-2*start)*i/58,
                               adaos+.0025*sin(i*2.7)) for i in range(59)])
        plasă("Semigulere din blană tunsă", sum(rânduri, []), foi(rânduri), [blană])
    else:
        șnururi("Muchia gulerului răsfrânt", [
            [(la(.597-.075*(i/22)**2, s*(.59+i*.029),.008),.0033) for i in range(23)]
            for s in [-1,1]], tiv)

    bumbi, bride, cusături = [], [], []
    for y in [.115,.185,.255,.325,.395,.465]:
        t = deschidere(y)-.15
        x, y, z = la(y,t,.013)
        bumbi.append((x,y,z))
        bride.append([((x+.050-i*.0046,y+.009*sin(pi*i/11),z+.003+.005*sin(pi*i/11)),
                       .0019 if sală else .00265) for i in range(12)])
    șnururi("Bride în trepte", bride, tiv if sală else paspoal)
    for x,y,z in bumbi:
        inele("Bumb bombat", [
            lambda t: (x+.004*sin(t), y-.004, z+.003*cos(t)),
            lambda t: (x+.007*sin(t), y, z+.006*cos(t)),
            lambda t: (x+.003*sin(t), y+.005, z+.004*cos(t)),
        ], metal, 12)
    for i in range(15):
        y = -.400 + .012*i
        t = deschidere(y) + .218
        cusături.append([(la(y,t-.022,.010),.0008),
                         (la(y+.004,t,.013),.0011),
                         (la(y+.006,t+.028,.010),.0008)])
    șnururi("Întăritura discretă de pe clin", cusături, tiv, 5)

    # Cusătura de pană lungă, urmărită până la deschiderea poalelor.
    șnururi("Cusăturile clinișorilor", [
        [(la(-.464+i*.023, t+s*.12*(1-i/25), .0018), .0015)
         for i in range(26)]
        for t,s in [(-1.04,-1),(1.04,1),(-2.51,-1),(2.51,1)]
    ], panou)

    # Șnurul intră sub rever și se întoarce prin inelul mânerului.
    # Matrița are o poartă incizată; emblema aparține conacului fictiv.
    x,z = -.083,.178
    y = .414
    drum = [(-.048,.599,.113),(-.058,.570,.153),(-.079,.535,.176),
            (-.101,.512,.173),(-.103,.484,.178),(-.096,.464,.185),
            (-.083,.457,.191),(-.066,.472,.193),(-.065,.488,.195),
            (-.068,.514,.189),(-.072,.540,.174),(-.064,.574,.142),(-.048,.599,.113)]
    șnururi("Șnurul pecetei", [[(p,.0034) for p in drum]], aur, 9)
    răsucire = []
    k = 0
    for a,b in zip(drum,drum[1:]):
        n = max(2,round((Vector(b)-Vector(a)).length/.003))
        for i in range(n):
            poz = Vector(a).lerp(Vector(b), i/n)
            răsucire.append(((poz.x+.0029*sin(k*1.8),poz.y,poz.z+.0029*cos(k*1.8)),.00068))
            k += 1
    șnururi("Firul de mătase al șnurului", [răsucire], aur_deschis, 5)
    șnururi("Inelul turnat al mânerului",
            [[((x+.011*sin(i*tau/36),.451+.013*cos(i*tau/36),z+.013),.0035)
              for i in range(37)]], metal, 9)

    def medalion(r, d):
        return [(x+sin(tau*i/48)*r, y+cos(tau*i/48)*r*1.12, z+d)
                for i in range(48)]

    # Suprafața gravată stă în rama ridicată a matriței.
    rânduri = [medalion(.022,.002),medalion(.027,.008),
               medalion(.026,.019),medalion(.023,.023),medalion(.021,.021)]
    fețe = foi(rânduri, True)
    fețe = [tuple(reversed(f)) for f in fețe]
    fețe += [tuple(range(48)),tuple(reversed(range(192,240)))]
    plasă("Pecete ovală de mână", sum(rânduri, []), fețe, [metal,patină], [0]*193+[1])
    semn = [
        [(-.014,-.010),(-.014,.003),(0,.014),(.014,.003),(.014,-.010)],
        [(-.007,-.010),(-.007,.001),(0,.006),(.007,.001),(.007,-.010)],
        [(-.017,-.010),(.017,-.010)],
    ]
    șnururi("Semnul porții în matriță", [
        [((x+u,y+v,z+.022),.0013) for u,v in linie] for linie in semn
    ], metal, 5)


def exportă(nume):
    bpy.ops.export_scene.gltf(filepath=str(DESTINAȚIE/nume), export_format="GLB",
                              export_yup=True, export_animations=False)


if __name__ == "__main__":
    deschide_scena()
    cap()
    exportă("chip.glb")
    for sală, nume in [(False, "postav.glb"), (True, "audienta.glb")]:
        deschide_scena()
        haină(sală)
        exportă(nume)
