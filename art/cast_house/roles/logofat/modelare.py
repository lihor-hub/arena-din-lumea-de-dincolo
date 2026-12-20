"""Modele originale pentru Logofătul conacului, în metri (Folk, +Z înainte).

Se regenerează cu Python din mediul Blender 4.5 cu bpy.
"""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def material(nume, cod, rugozitate=.88, metal=0.0):
    def liniar(canal):
        return canal / 12.92 if canal < .04045 else ((canal + .055) / 1.055) ** 2.4

    ton = tuple(liniar(int(cod[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = ton
    mat.use_nodes = True
    principal = mat.node_tree.nodes["Principled BSDF"]
    principal.inputs["Base Color"].default_value = ton
    principal.inputs["Roughness"].default_value = rugozitate
    principal.inputs["Metallic"].default_value = metal
    return mat


def plasă(nume, puncte, fețe, materiale, indici=None, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([(x, -z, y) for x, y, z in puncte], [], fețe)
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


def benzi(rânduri, închise=False):
    nr = len(rânduri[0])
    fețe = []
    for rând in range(len(rânduri) - 1):
        for i in range(nr if închise else nr - 1):
            a = rând * nr + i
            b = rând * nr + (i + 1) % nr
            fețe.append((a, b, b + nr, a + nr))
    return fețe


def suprafață(nume, rânduri, mat, închise=False, capete=False, invers=False):
    fețe = benzi(rânduri, închise)
    if capete:
        n = len(rânduri[0])
        sfârșit = (len(rânduri) - 1) * n
        fețe += [tuple(reversed(range(n))), tuple(range(sfârșit, sfârșit + n))]
    if invers:
        fețe = [tuple(reversed(față)) for față in fețe]
    return plasă(nume, sum(rânduri, []), fețe, [mat])


def tuburi(nume, trasee, mat, laturi=7):
    puncte, fețe = [], []
    for traseu in trasee:
        inele = []
        for i, (poziție, rază) in enumerate(traseu):
            p = Vector(poziție)
            axă = (Vector(traseu[min(i + 1, len(traseu) - 1)][0])
                   - Vector(traseu[max(i - 1, 0)][0])).normalized()
            reper = Vector((0, 0, 1)) if abs(axă.z) < .95 else Vector((1, 0, 0))
            a = reper.cross(axă).normalized()
            b = axă.cross(a)
            inele.append([tuple(p + rază * (a*cos(j*tau/laturi) + b*sin(j*tau/laturi)))
                          for j in range(laturi)])
        bază = len(puncte)
        puncte.extend(sum(inele, []))
        fețe.extend(tuple(bază + i for i in f) for f in benzi(inele, True))
        fețe.extend([tuple(bază + i for i in reversed(range(laturi))),
                     tuple(range(len(puncte) - laturi, len(puncte)))])
    plasă(nume, puncte, fețe, [mat])


def gătire():
    postav = material("Postav de bonetă", "41434b")
    bandă = material("Bentița din lână presată", "353237")
    tiv = material("Fir cenușiu de lână", "65606a")
    păr = material("Tâmplă căruntă", "a29a8c")
    șuvițe = material("Fire cărunte în lumină", "b0a594")
    piele = material("Piele la pomeți", "c69172", .86)

    def clin(t, y, rx, rz, deplasare, pantă, adâncime):
        cută = .0025*cos(6*t + .3)
        return (deplasare + (rx + cută)*sin(t), y + pantă*sin(t) + .004*cos(t),
                adâncime + (rz + cută)*cos(t))

    # Căptușeala încape peste căciula de bază. Clinii culcați au creștetul asimetric.
    croi = [
        (.187,.141,.161,0,-.006,-.007), (.194,.149,.166,0,-.006,-.006),
        (.240,.148,.165,0,-.005,-.005), (.282,.154,.165,-.002,-.006,-.004),
        (.318,.155,.160,-.009,-.007,-.009), (.352,.153,.144,-.015,-.010,-.012),
        (.384,.134,.133,-.025,-.009,-.017), (.411,.087,.092,-.037,-.006,-.026),
        (.424,.022,.037,-.046,-.002,-.028), (.426,.001,.001,-.049,0,-.032),
    ]
    n = 72
    inele = [[clin(i*tau/n, *rând) for i in range(n)] for rând in croi]
    suprafață("Bonetă de conac în clini culcați", inele, postav, True, True)

    bord = [
        (.186,.141,.161,0,-.006,-.007), (.192,.152,.168,0,-.006,-.006),
        (.207,.153,.170,0,-.006,-.006), (.244,.152,.169,0,-.005,-.005),
        (.263,.153,.168,-.001,-.005,-.005), (.269,.148,.163,-.001,-.005,-.005),
    ]
    suprafață("Bentiță îndoită, netivită cu metal",
             [[clin(i*tau/n, *rând) for i in range(n)] for rând in bord], bandă, True)
    trasee = []
    for t in [.36,1.42,2.44,3.54,4.52,5.55]:
        trasee.append([(clin(t + .012*i, y + .0013, rx + .0007, rz + .0007, d, p, a), .0009)
                        for i, (y, rx, rz, d, p, a) in enumerate(croi[4:-1])])
    cusătură = (.205,.154,.171,0,-.006,-.006)
    for i in range(75):
        t = i*tau/75
        trasee.append([(clin(t, *cusătură), .0008), (clin(t + .046, *cusătură), .0008)])
    tuburi("Cusături de clin și tighele", trasee, tiv, 5)

    # Perciunii se deschid către tâmplă și se subțiază înaintea tragusului.
    profil = [
        (.108,.207,.063,.029,.015), (.113,.182,.056,.031,.015),
        (.114,.157,.052,.025,.014), (.113,.135,.052,.020,.013),
        (.111,.116,.052,.012,.010), (.107,.097,.051,.003,.004),
    ]
    for semn in [-1, 1]:
        rânduri = []
        for x, y, z, lățime, grosime in reversed(profil):
            rânduri.append([(semn * (x + grosime*cos(i*tau/24)), y + semn*.003,
                             z + lățime*sin(i*tau/24)) for i in range(24)])
        suprafață("Perciune scurt deasupra obrazului", rânduri, păr, True, True, semn > 0)

    fire = []
    for semn in [-1, 1]:
        for j in range(8):
            k = (j - 3.5) / 5
            fire.append([((semn * (x + grosime*(1-k*k)**.5 + .0004),
                           y + semn*.003 + .0007*sin(j+i), z+l*k),
                          .0008 if i < 3 else .0004)
                         for i, (x, y, z, l, grosime) in enumerate(profil[1:-1])])
    tuburi("Fire pieptănate de la tâmplă spre ureche", fire, șuvițe, 5)

    # Adâncimi de montaj măsurate pe neutralul steward. Modelăm planul osului
    # zigomatic între orbita de jos și perciune, cu marginile retrase în rig.
    repere = [
        [.08996,.08720,.08435,.08133,.07801,.07469,.07101,.06735,.06329,.05916,.05431,.04916,.04204],
        [.09193,.08944,.08679,.08379,.08060,.07731,.07362,.06988,.06583,.06146,.05663,.05123,.04404],
        [.09414,.09166,.08917,.08645,.08327,.08008,.07641,.07264,.06852,.06408,.05911,.05354,.04638],
        [.09710,.09509,.09272,.09005,.08702,.08383,.08010,.07623,.07205,.06730,.06228,.05640,.04903],
        [.10005,.09803,.09601,.09362,.09059,.08756,.08390,.07993,.07571,.07081,.06564,.05945,.05211],
        [.10282,.10130,.09928,.09708,.09419,.09116,.08747,.08346,.07917,.07404,.06878,.06235,.05479],
        [.10549,.10399,.10249,.10045,.09761,.09476,.09114,.08700,.08273,.07739,.07206,.06530,.05780],
        [.10704,.10591,.10442,.10280,.10013,.09729,.09388,.08975,.08546,.08008,.07464,.06780,.06016],
        [.10753,.10662,.10567,.10410,.10163,.09904,.09569,.09166,.08746,.08201,.07664,.06964,.06212],
        [.10745,.10673,.10582,.10487,.10252,.10005,.09709,.09306,.08902,.08363,.07818,.07130,.06379],
        [.10537,.10503,.10444,.10353,.10161,.09936,.09651,.09288,.08885,.08374,.07833,.07165,.06427],
        [.10328,.10295,.10258,.10215,.10026,.09835,.09585,.09227,.08866,.08361,.07846,.07186,.06474],
        [.10055,.10040,.10014,.09987,.09818,.09641,.09410,.09066,.08728,.08261,.07759,.07123,.06431],
    ]
    n = len(repere) - 1
    for semn in [-1, 1]:
        rânduri = []
        for j, rând_adâncimi in enumerate(repere):
            y = .074 + j*.0036
            rând = []
            for i, z in enumerate(rând_adâncimi):
                x = .059 + i*.0035
                distanță = ((i-6)/6)**2 + ((j-6)/6)**2
                boltă = max(0, 1-distanță)**2
                cotă = -.0009 + (.0042 + semn*.0011)*boltă
                rând.append((semn*x, y, z+cotă))
            rânduri.append(rând)
        suprafață("Planul osului zigomatic", rânduri, piele, invers=semn < 0)


def haină():
    postav = material("Postav cernit de lucru", "41394a")
    margine = material("Întăritură țesută la deschidere", "332c39")
    fir = material("Fir mat de întărire", "736478")
    in_uzat = material("Ață deschisă la cheotoare", "a49a7e")
    patină = material("Alamă înnegrită în adâncituri", "725a34", .67, .33)
    alamă = material("Alamă frecată pe margine", "c19950", .42, .46)
    luciu = material("Locul lustruit de deget", "dbb77a", .35, .38)

    # Foaie de postav petrecută spre stânga, cu colțuri tăiate și cinci cute joase.
    croi = [
        (-.421,.230,.187,-.010,-.995,1.030), (-.398,.232,.191,-.010,-1.050,1.050),
        (-.319,.219,.190,-.007,-1.090,1.080), (-.207,.216,.188,-.005,-1.080,1.085),
        (-.103,.208,.190,0,-1.050,1.100), (.019,.209,.198,.002,-1.004,1.170),
        (.091,.214,.201,.004,-.982,1.150), (.159,.199,.181,.009,-.991,1.160),
        (.248,.201,.187,.013,-.979,1.155), (.324,.219,.193,.015,-.980,1.120),
        (.399,.231,.190,.015,-.988,1.105), (.449,.234,.188,.012,-.969,1.032),
        (.480,.221,.180,.009,-.932,.928), (.515,.210,.167,.006,-.872,.765),
        (.548,.177,.142,.004,-.809,.697), (.575,.138,.119,.003,-.773,.708),
    ]

    def punct(rând, t, ridicare=0):
        y, rx, rz, z, stânga, dreapta = rând
        unghi = stânga + t*(dreapta-stânga)
        cută = .004*cos(6*unghi+5*y) + .006*cos(11*unghi-6*y)*max(0, .35-y)
        cadere = .008*cos(unghi*2) if y < -.38 else 0
        # Crestătura de sub gât lasă cămașa și gulerul de lână la vedere.
        deschidere = max(0, (y-.435)/.14)
        coborâre = .069*deschidere*sin(pi*t)**2
        return (rx*sin(unghi), y-coborâre+cadere, z+(rz+cută+ridicare)*cos(unghi))

    n = 36
    rânduri = [[punct(rând, i/n) for i in range(n+1)] for rând in croi]
    suprafață("Foaie de postav cu răscroială și clin inferior", rânduri, postav)
    verso = [[(x*.975,y,z-.007) for x,y,z in rând] for rând in rânduri]
    suprafață("Dosul postavului", verso, margine, invers=True)
    for col in [0, n]:
        suprafață("Muchia întoarsă a postavului",
                 [[rând[col], dos[col]] for rând, dos in zip(rânduri, verso)], margine, invers=col == 0)
    for capăt in [0, -1]:
        suprafață("Tiv întors", [rânduri[capăt], verso[capăt]], margine, invers=capăt == 0)

    # Guler rabătut, cu capete separate și cantul prins pe partea de dedesubt.
    guler = [
        (.465,.237,.184,-.006,.87), (.471,.240,.186,-.008,.86),
        (.489,.239,.181,-.008,.84), (.516,.226,.173,-.010,.82),
        (.546,.195,.155,-.011,.80), (.575,.159,.134,-.008,.76),
        (.598,.117,.102,-.007,.70), (.596,.112,.098,-.007,.70),
    ]

    def gât(rând, t):
        y, rx, rz, z, gol = rând
        unghi = gol + t*(tau-2*gol)
        return (rx*sin(unghi), y-.013*cos(unghi)**3, z+rz*cos(unghi))

    suprafață("Guler de postav peste răscroială",
             [[gât(rând,i/64) for i in range(65)] for rând in guler], postav)
    margini = [[(gât(rând, t), .0017) for rând in guler] for t in (0, 1)]
    margini.append([(gât(guler[1], i/64),.0014) for i in range(65)])
    tuburi("Cant mat la guler", margini, margine, 6)

    # Banda de petrecere are lățime proprie și se depărtează de talie către piept.
    linie = []
    for rând in croi[:13]:
        y = rând[0]
        t = .49 - .17*(y+.42)/.90
        linie.append((rând, t))
    suprafață("Întăritura foii petrecute",
             [[punct(rând, t+.093*i/5, .0043+.0017*sin(i*pi/5)) for i in range(6)]
              for rând,t in linie], margine)

    trasee = []
    for col in [.018,.975]:
        trasee.append([(punct(rând, col, .0016), .00165) for rând in croi])
    trasee.append([(punct(croi[1], i/n, .0017), .00165) for i in range(n+1)])
    for (a, t), (b, u) in zip(linie, linie[1:]):
        p = Vector(punct(a,t+.012,.0061))
        q = Vector(punct(b,u+.012,.0061))
        pași = max(1, round((q-p).length/.009))
        for i in range(pași):
            trasee.append([(tuple(p.lerp(q,i/pași)),.0009),
                            (tuple(p.lerp(q,(i+.62)/pași)),.0009)])
    tuburi("Cusătura de pe muchie și de pe petrecere", trasee, fir, 5)

    x, y, z = -.051, .401, .218
    cheotoare = [((x+dx,y+dy,z+dz), .0021) for dx,dy,dz in [
        (.043,-.004,-.017), (.032,-.004,-.010), (.016,-.009,-.003),
        (-.015,-.007,-.002), (-.024,0,0), (-.015,.009,-.002),
        (.016,.009,-.003), (.032,.007,-.010), (.043,.007,-.017),
    ]]
    tuburi("Cheotoare întărită cu fir dublu", [cheotoare], in_uzat)
    # Piesă ștanțată cu miez concav. Buza are o zonă lustruită unde e atinsă.
    n = 56
    profil = [(.001,-.016),(.011,-.014),(.021,-.007),(.029,-.001),
              (.031,.003),(.030,.007),(.027,.009),(.024,.005),(.020,.000),(.001,-.001)]
    inele = [[(x+(r+.0004*cos(11*t))*cos(t),
               y+(r+.0004*cos(11*t))*sin(t),z+adâncime+.0012*cos(t)*r/.031)
              for t in (tau*i/n for i in range(n))]
             for r, adâncime in profil]
    fețe = benzi(inele, True)
    fețe += [tuple(reversed(range(n))), tuple(range((len(profil)-1)*n,len(profil)*n))]
    indici = [2 if 3 <= i//n <= 5 and 10 <= i % n <= 22 else
              1 if 2 <= i//n <= 6 else 0 for i in range(len(fețe))]
    plasă("Nasture de alamă bătut ca un talger", sum(inele, []), fețe, [patină, alamă, luciu], indici)
    desen = [
        [(-.016,.005),(-.009,.008),(0,.008),(.008,.010),(.016,.008)],
        [(0,.011),(0,-.012),(-.007,-.013),(.007,-.013)],
        [(-.012,.006),(-.017,-.004),(-.013,-.008),(-.009,-.008),(-.006,-.004),(-.012,.006)],
        [(.012,.009),(.007,-.002),(.010,-.006),(.014,-.006),(.018,-.003),(.012,.009)],
    ]
    tuburi("Cumpănă și două tipsii în relief jos",
           [[((x+dx,y+dy,z+.0015),.0011) for dx,dy in rând] for rând in desen], alamă, 6)


def exportă(nume, construiește):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    construiește()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume),
        export_format="GLB",
        export_yup=True,
        export_animations=False,
        export_skins=False,
        export_morph=False,
    )


if __name__ == "__main__":
    exportă("chip_si_boneta.glb", gătire)
    exportă("postav_si_talger.glb", haină)
