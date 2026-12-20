"""Modele originale pentru Ilie. Blender 4.5: python cu bpy sau blender -b -P modele.py."""
from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent


def culoare(hex_rgb):
    srgb = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in srgb)


def material(nume, hex_rgb, rugozitate):
    mat = bpy.data.materials.new(nume)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = rugozitate
    shader.inputs["Specular IOR Level"].default_value = .5
    shader.inputs["Base Color"].default_value = (*culoare(hex_rgb), 1)
    mat.diffuse_color = (*culoare(hex_rgb), 1)
    return mat


def plasa(nume, puncte, fete, mat, nuanta=None):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([(x, -z, y) for x, y, z in puncte], [], fete)
    mesh.update()
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    mat_actual = mat
    if nuanta:
        nume_mat = mat.name + " · patină"
        mat_actual = bpy.data.materials.get(nume_mat)
        if not mat_actual:
            mat_actual = mat.copy()
            mat_actual.name = nume_mat
            nodes = mat_actual.node_tree.nodes
            attr = nodes.new("ShaderNodeVertexColor")
            attr.layer_name = "Patină"
            nod = nodes.get("Principled BSDF")
            nod.inputs["Base Color"].default_value = (1, 1, 1, 1)
            mat_actual.node_tree.links.new(attr.outputs["Color"], nod.inputs["Base Color"])
        culori = mesh.color_attributes.new(name="Patină", type="FLOAT_COLOR", domain="POINT")
        for i, p in enumerate(puncte):
            baza = tuple(c ** .77 for c in mat.diffuse_color[:3])
            culori.data[i].color = (*nuanta(p, baza), 1)
    mesh.materials.append(mat_actual)
    for poligon in mesh.polygons:
        poligon.use_smooth = True
    return obj


def suprafata(nume, randuri, mat, circular=False, capete=False, invers=False, nuanta=None):
    latime = len(randuri[0])
    fete = []
    for i in range(len(randuri) - 1):
        for j in range(latime if circular else latime - 1):
            k = (j + 1) % latime
            a, b = i * latime, (i + 1) * latime
            fete.append((a + j, a + k, b + k, b + j))
    if capete:
        fete.insert(0, tuple(reversed(range(latime))))
        fete.append(tuple(range((len(randuri) - 1) * latime, len(randuri) * latime)))
    if invers:
        fete = [f[::-1] for f in fete]
    return plasa(nume, [punct for rand in randuri for punct in rand], fete, mat, nuanta)


def tub(nume, cale, raza, mat, laturi=7):
    puncte = [Vector(p) for p in cale]
    randuri = []
    for i, p in enumerate(puncte):
        directie = (puncte[min(i + 1, len(cale)-1)] - puncte[max(i - 1, 0)]).normalized()
        reper = Vector((0, 0, 1)) if abs(directie.z) < .92 else Vector((0, 1, 0))
        u = directie.cross(reper).normalized()
        v = directie.cross(u)
        r = raza[i] if isinstance(raza, (list, tuple)) else raza
        randuri.append([tuple(p + r * (u*cos(tau*j/laturi) + v*sin(tau*j/laturi)))
                        for j in range(laturi)])
    return suprafata(nume, randuri, mat, circular=True, capete=True)


def multiplica(baza, intensitate):
    return tuple(c * intensitate for c in baza)


def patina(p, baza):
    x, y, z = p
    return multiplica(baza, 1 + .055*sin(92*x+34*z) + .035*sin(151*y-32*x))


def palarie():
    fetru = material("Fetru brun presat", "3e3730", .94)
    muchie = material("Fetru lustruit la buză", "51463b", .88)
    bentita = material("Panglică de lână", "655347", .91)
    ata = material("In cenușiu", "a69175", .89)
    par = material("Păr cărunt, șuvițe compacte", "8c8066", .78)
    fire = material("Fire albe răzlețe", "a19277", .78)
    piele = material("Pielea de pe șaua nasului", "b38a69", .82)
    unghiuri = [tau*i/64 for i in range(64)]

    def bor(a, r, h):
        val = ((.009*sin(a-.55) + .004*sin(2*a+.4) + .015*sin(a)**4)
               * max(0,(r-.183)/.071)**2)
        return (r*sin(a)*(1+.035*sin(a)), .220+h+val, .006+r*.965*cos(a))

    # Secțiune continuă de la rădăcina borului până la cantul rotunjit.
    bord = [(.116,-.019),(.187,-.022),(.218,-.024),(.236,-.019),(.248,-.015),
            (.254,-.011),(.254,-.005),(.250,.000),(.240,.005),(.222,.019),
            (.186,.023),(.116,.024)]
    suprafata("Bor presat, ridicat spre tâmpla dreaptă",
              [[bor(a, r, h) for a in unghiuri] for r, h in bord + bord[:1]],
              fetru, circular=True, nuanta=patina)
    tub("Cantul lustruit de degete",
        [bor(a, .254, -.008) for a in unghiuri + unghiuri[:1]], .0018, muchie)

    def coroana(a, y, rx, rz, cx=0):
        return (cx + rx*sin(a), y + .009*sin(a)*(y-.230)/.143, -.008 + rz*cos(a))

    profil = [(.219,.123,.123,0),(.239,.127,.123,0),(.266,.131,.122,.003),
              (.301,.135,.119,.004),(.333,.134,.116,.005),(.353,.119,.111,.008),
              (.363,.105,.099,.009),(.366,.081,.082,.011),(.361,.041,.045,.009),
              (.358,.005,.009,.006)]
    suprafata("Calotă oblică cu adâncitura calapodului de pălărier",
              [[coroana(a, *sectiune) for a in unghiuri] for sectiune in profil],
              fetru, circular=True, capete=True, nuanta=patina)
    banda = [(.239,.128,.124,0),(.243,.131,.126,0),(.266,.135,.125,.003),(.270,.132,.123,.003)]
    suprafata("Panglică petrecută", [[coroana(a,*r) for a in unghiuri] for r in banda],
              bentita, circular=True, nuanta=patina)
    for i in range(6):
        a = -.69+i*.045
        tub("Cusătură de prindere a panglicii",
            [coroana(a,.251,.133,.127), coroana(a+.022,.258,.134,.127)], .00085, ata)

    # Perciunii pornesc de sub părul canonic. Capetele sunt tăiate oblic
    # imediat înainte de ureche, cu o bordură sfărâmată în șuvițe.
    for latura in [-1,1]:
        for i in range(6):
            z = .008+i*.008
            y = .092 + .0035*i + (.008 if latura == 1 else 0)
            tub("Perciune cărunt",
                [(latura*.097,.192,z-.009), (latura*(.115-.001*i),.151,z-.003),
                 (latura*(.114-.0019*i),.120,z+.005),
                 (latura*(.099-.0015*i),y,z+.005)],
                [.003,.0056,.0048,.0006], par if i%4 else fire)
        for i in range(5):
            x = latura*(.076+i*.008)
            tub("Șuviță scurtă la ceafă",
                [(x,.137,-.111+i*.006),(x*1.03,.099,-.104+i*.007),
                 (x*.97,.055+i*.005,-.079+i*.007)],
                [.003,.0036,.0007], par if i%4 else fire)

    # O șa mai frântă, decalată ușor de la axă. Bucata se retrage sub plasa
    # canonică la margini, între rădăcina nasului și vârf, departe de pleoape.
    nas = [
        (.084,.011,.014,.143,.147,.141),
        (.092,.004,.020,.147,.158,.147),
        (.103,.004,.022,.132,.153,.127),
        (.114,.003,.022,.114,.144,.111),
        (.128,.002,.019,.105,.134,.104),
        (.141,.001,.014,.111,.134,.111),
        (.151,0,.011,.115,.127,.115),
    ]
    suprafata("Șaua nasului, ax ușor deviat", [
        [(cx+t*w,y, z+(flanc-z)*abs(t)**1.85)
         for t in (i/8 for i in range(-8,9))
         for flanc in [stanga if t < 0 else dreapta]]
        for y,cx,w,stanga,z,dreapta in nas
    ], piele)


def sort_si_calapod():
    piele = material("Piele de lucru, mată", "704c39", .83)
    piele_tare = material("Piele întoarsă la margine", "845b43", .88)
    pata = material("Petec din piele aproape netedă", "92684e", .82)
    curea = material("Piele îndoită și unsă", "4d362b", .81)
    ata = material("Ață de in ceruită", "be9e72", .84)
    lana = material("Postav de lână, piept deschis", "545747", .94)
    lana_dos = material("Dosul postavului", "6b6b52", .97)
    lemn = material("Lemn de păr frecat", "bb8f5e", .72)
    fibra = material("Fibră în lemn", "936742", .78)

    # Panou de lucru cu tiv căzut oblic, două cute în talie și buza mai groasă.
    contur = [(-.404,.143,.227),(-.384,.145,.235),(-.30,.133,.252),
              (-.21,.121,.258),(-.12,.112,.247),(-.035,.112,.247),
              (.071,.107,.249),(.146,.100,.244),(.21,.088,.239),(.24,.082,.226)]

    def panou(rand, u, plus=0):
        y, lat, z = rand
        return (lat*u+.012*(1-(y+.4)/.64),
                y+u*.020*(1-(y+.4)/.64)+.005*u*u,
                z-.035*u*u+.004*sin(11*u+16*y)+.004*sin(19*u-11*y)+plus)

    def uzura(p, baza):
        x,y,z = p
        lumina = .19 * max(0,1-abs(x+.025)*10) * max(0,1-abs(y+.20)*4)
        return multiplica(baza,1+lumina+.06*sin(60*x+16*y)+.03*sin(139*y+22*x))

    suprafata("Foia moale de piele, îndoită la talie",
              [[panou(r,i/10) for i in range(-10,11)] for r in contur],
              piele, nuanta=uzura)
    for u in [-1,1]:
        tub("Pliu cusut al șorțului", [panou(r,u) for r in contur], .004, piele_tare)
        for i in range(17):
            p = (len(contur)-1)*(i+.25)/17
            a = int(p)
            p -= a
            r = tuple(v*(1-p)+w*p for v,w in zip(contur[a],contur[a+1]))
            x,y,z = panou(r,u*.94,.002)
            tub("Punct oblic de cusătură", [(x-.002,y-.002,z),(x+.002,y+.003,z)], .0013, ata)
    tub("Tiv de piele la poală", [panou(contur[0],i/12,.003) for i in range(-12,13)],
        .0043,piele_tare)

    # Petec neregulat peste locul de sprijin al lucrului pe genunchi.
    suprafata("Petec pe poala șorțului", [
        [(-.077,-.311,.245),(-.040,-.322,.253),(.018,-.313,.260),(.051,-.302,.259)],
        [(-.084,-.254,.246),(-.037,-.268,.261),(.020,-.255,.269),(.063,-.248,.257)],
        [(-.066,-.216,.253),(-.030,-.224,.264),(.021,-.211,.266),(.052,-.208,.257)],
    ], pata, nuanta=patina)
    for i in range(8):
        x = -.063 + i*.015
        z = .259 + .008*sin(i*.4)
        tub("Împunsături în petec", [(x,-.223,z),(x+.006,-.217,z)], .0014, ata)

    # Marginea răsfrântă îmbracă deschiderea hainei de bază.
    for side in [-1,1]:
        rows = [(.223,.092,.146,.039),(.325,.105,.151,.049),(.419,.112,.148,.053),
                (.477,.117,.127,.058),(.533,.103,.102,.049),(.567,.077,.081,.030)]
        sectiuni = [[(side*(x-.018),y,z+.012),(side*x,y+.003,z+.022),
                     (side*(x+w*.59),y+.005,z-.001),(side*(x+w),y+.006,z-.023)]
                    for y,x,z,w in rows]
        suprafata("Rever întors din postav",sectiuni,lana,invers=side<0,nuanta=patina)
        tub("Muchie de rever", [r[0] for r in sectiuni], .0031, lana_dos)

    # Calapodul e ținut oblic în bucla cusută deasupra șorțului.
    def pozitie(s, h, d):
        transversal = .65*h + .76*d
        adancime = .76*h - .65*d
        return (.007+s*.834+transversal*.552,.062+s*.552-transversal*.834,.271+adancime)

    # [de la călcâi la vârf, înălțime față de talpă, semilățime, centru transversal]
    sectiuni = [(-.093,.028,.010,-.002),(-.087,.052,.025,0),(-.072,.066,.029,0),
                (-.044,.076,.028,-.002),(-.016,.057,.032,-.005),(.014,.047,.040,-.003),
                (.047,.038,.043,.001),(.073,.031,.040,.004),(.089,.023,.029,.004),
                (.096,.015,.017,.004),(.097,.009,.004,.004)]
    unghiuri = [tau*i/24 for i in range(24)]
    randuri = []
    for s,h,w,c in sectiuni:
        randuri.append([pozitie(s, h*(.50+.50*sin(a)), c+w*cos(a)) for a in unghiuri])

    def fibra_lemn(p, baza):
        x,y,z = p
        s = (x-.007)*.834+(y-.062)*.552
        fibra = sin(704*z+5*sin(x*18)+4*sin(y*31))
        tocit = max(0,(s-.056))*6.0
        return multiplica(baza,1+.065*fibra+tocit)

    suprafata("Calapod cioplit, vârf tocit deschis la fibră",randuri,lemn,
              circular=True,capete=True,nuanta=fibra_lemn)
    for d in [-.018,.001,.017]:
        tub("Fibră deschisă la vârful ros",[pozitie(.073,.030,d),
            pozitie(.087,.021,d*.85),pozitie(.094,.013,d*.55)],.0011,fibra)
    bucla = [(-.043,.005,.241),(-.039,.006,.295),(-.033,.002,.327),(-.014,.016,.340),
             (.006,.033,.325),(.024,.043,.294),(.021,.055,.242)]
    suprafata("Buclă din piele pentru calapod", [
        [(x-.008,y+.015,z),(x,y,z+.003),(x+.008,y-.015,z)] for x,y,z in bucla
    ], curea)
    tub("Șnur scurt în bucla calapodului",
        [(-.089,.144,.188),(-.079,.136,.217),(-.057,.115,.244),(-.049,.102,.242),(-.044,.097,.224)],
        [.003,.003,.003,.0033,.0021],ata)


def exporta(nume, constructor):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    constructor()
    grupuri = {}
    for obj in bpy.context.scene.objects:
        grupuri.setdefault(obj.data.materials[0], []).append(obj)
    for mat, grup in grupuri.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in grup:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = grup[0]
        if len(grup) > 1:
            bpy.ops.object.join()
        grup[0].name = mat.name
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / nume), export_format="GLB",
        export_cameras=False, export_lights=False, export_skins=False,
        export_animations=False, export_yup=True, export_vertex_color="ACTIVE",
    )


if __name__ == "__main__":
    exporta("palarie-si-tample.glb", palarie)
    exporta("sort-si-calapod.glb", sort_si_calapod)
