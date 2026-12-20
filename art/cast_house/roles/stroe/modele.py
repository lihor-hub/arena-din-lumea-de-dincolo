"""Croiala și recuzita originală, în metri în spațiul articulațiilor Folk."""

from math import cos, exp, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector


OUT = Path(__file__).resolve().parent


def culoare(nume, hex_rgb, rugozitate=0.86, metal=0.0):
    rgb = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    linear = tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb)
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = (*linear, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = rugozitate
    shader.inputs["Metallic"].default_value = metal
    return mat


postav = culoare("Postav de lână vopsit", "354247")
umbra = culoare("Postav la îmbinare", "2e393d")
indoitura = culoare("Postav lustruit la muchie", "4b5553")
cheotoare = culoare("Șnur de lână răsucită", "8e7c5c")
captuseala = culoare("Căptușeală din pânză ceruită", "51443e")
fir = culoare("Fir de in brun", "a58e6c")
blana = culoare("Blană deasă de oaie", "403333")
blana_muchie = culoare("Vârfuri tocite de blană", "5a4944")
caciula = culoare("Postavul căciulii", "54444a")
pieptanat = culoare("Păr brun pieptănat", "493631")
carunt = culoare("Păr cărunt la tâmple", "77675c")
alama = culoare("Alamă frecată pe margini", "aa8550", .48, .53)
alama_umbra = culoare("Alamă în adâncitură", "735634", .58, .34)
hartie = culoare("Hârtia împăturită a poruncii", "c6ad85")
hartie_rupere = culoare("Fibră la îndoitura udă", "dcc096")
ceara = culoare("Ceară roșie crăpată", "8e3734", .59)
ceara_muchie = culoare("Ciob de ceară", "a84b42", .64)


def vector(p):
    x, y, z = p
    return Vector((x, -z, y))


def plasa(nume, puncte, fete, material, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([vector(p) for p in puncte], [], fete)
    mesh.update()
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    for face in mesh.polygons:
        face.use_smooth = neted
    return obj


def inele(nume, profile, material, seg=48, forma=None, capete=True):
    """Profil de jos în sus, cu un punct pentru fiecare direcție în jurul piesei."""
    puncte = []
    for row, (y, rx, rz, zc) in enumerate(profile):
        for i in range(seg):
            a = tau * i / seg
            p = (sin(a) * rx, y, cos(a) * rz + zc)
            puncte.append(forma(p, a, row) if forma else p)
    fete = []
    if capete:
        fete.append(tuple(reversed(range(seg))))
    for row in range(len(profile) - 1):
        for i in range(seg):
            n = (i + 1) % seg
            a = row * seg
            b = a + seg
            fete.append((a+i, a+n, b+n, b+i))
    if capete:
        fete.append(tuple(range(len(puncte)-seg, len(puncte))))
    obj = plasa(nume, puncte, fete, material)
    if capete:
        obj.data.polygons[0].use_smooth = False
        obj.data.polygons[-1].use_smooth = False
    return obj


def snur(nume, puncte, raze, material, seg=7):
    axe = [vector(p) for p in puncte]
    plasa_puncte = []
    for i, (p, raza) in enumerate(zip(axe, raze)):
        tangent = (axe[min(i+1, len(axe)-1)] - axe[max(0, i-1)]).normalized()
        u = tangent.cross(Vector((0, -1, 0))).normalized()
        if u.length < .01:
            u = tangent.cross(Vector((0, 0, 1))).normalized()
        v = tangent.cross(u)
        for a in range(seg):
            q = p + raza*(cos(a*tau/seg)*u + sin(a*tau/seg)*v)
            plasa_puncte.append((q.x, q.z, -q.y))
    fete = [tuple(reversed(range(seg)))]
    for base in range(0, len(plasa_puncte)-seg, seg):
        for j in range(seg):
            n = (j+1) % seg
            fete.append((base+j, base+n, base+seg+n, base+seg+j))
    fete.append(tuple(range(len(plasa_puncte)-seg, len(plasa_puncte))))
    return plasa(nume, plasa_puncte, fete, material)


def exporta(nume, construieste):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    construieste()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = Path(nume).stem
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / nume), export_format="GLB", export_yup=True,
        export_animations=False, export_skins=False, use_selection=True,
    )


def contur_caciula(p, a, _row):
    x, y, z = p
    # Tăietura este ridicată deasupra sprâncenelor și coboară abia la urechi.
    lateral = exp(-((cos(a)+.11)/.34)**2)
    spate = max(0, -cos(a))**2
    cadere = max(0, .254-y)
    return (x*(1+.067*lateral), y - 1.36*cadere*lateral - .39*cadere*spate, z)


def cap():
    banda = [
        (.173,.152,.151,-.006), (.180,.170,.156,-.006), (.199,.190,.162,-.006),
        (.217,.187,.163,-.006), (.234,.173,.162,-.006), (.252,.157,.157,-.006),
        (.260,.149,.153,-.008),
    ]
    inele("Margine întoarsă de blană", banda, blana, seg=64, forma=contur_caciula, capete=False)
    for side in (-1, 1):
        def latura(p, _a, _row):
            x,y,z = p
            return (x + side*(.147 - .18*(y-.144)), y, z)
        inele("Apărătoare de ureche îmblănită", [
            (.056,.007,.015,-.024),(.065,.022,.034,-.025),(.090,.039,.061,-.026),
            (.124,.047,.079,-.027),(.153,.047,.078,-.027),(.183,.041,.070,-.028),
            (.204,.029,.051,-.028),(.222,.008,.019,-.028),
        ],blana,seg=36,forma=latura)
        puncte = [(side*x,y,z) for x,y,z in [
            (.184,.082,-.007),(.195,.109,.010),(.195,.145,.024),(.190,.177,.024)]]
        snur("Îmbinarea cusută a apărătorii", puncte, [.0006,.0015,.0015,.0006], blana_muchie)

    def coama(p, a, row):
        x, y, z = p
        lat = [.001, .002, .004, .008, .011, .012][row]
        return (x+lat, y + max(0, row-1)*(-.0014*cos(a)-.0007*sin(a)), z)

    inele("Calotă croită în patru foi", [
        (.236,.158,.150,-.018), (.266,.155,.147,-.023),
        (.326,.146,.140,-.027), (.373,.137,.128,-.029),
        (.397,.106,.102,-.031), (.405,.023,.023,-.031),
    ], caciula, seg=56, forma=coama)

    for turn in [-.27, 1.30, 2.87, 4.44]:
        points = [coama((sin(turn)*rx, y, cos(turn)*rz+zc), turn, row)
                  for row, (y, rx, rz, zc) in enumerate([
                      (.250,.159,.151,-.020), (.267,.157,.149,-.023),
                      (.326,.148,.142,-.027), (.374,.139,.130,-.029),
                      (.398,.108,.104,-.031), (.406,.024,.024,-.031),
                  ])]
        snur("Cusătură în calotă", points, [.0010,.00115,.0012,.0012,.0011,.0006], umbra)

    rng = Random(231)
    for i in range(75):
        a = i*tau/75 + rng.uniform(-.021, .021)
        start = contur_caciula((.167*sin(a),.180,.157*cos(a)-.006), a, 0)
        end = contur_caciula((.152*sin(a+.011),.171,.153*cos(a+.011)-.006), a+.011, 0)
        x, y, z = start
        snur("Vârf cârlionțat", [start,(x+.001,y-.003,z+.001),end],
             [.0014,.0015,.0006], blana_muchie if i % 5 == 0 else blana, 5)

    for side in (-1, 1):
        # Tâmpla se îngustează către arcada zigomatică.
        profil = [
            (.157,.109,.131,.071,.044),(.137,.112,.129,.063,.043),
            (.111,.114,.125,.061,.049),(.090,.117,.121,.055,.049),
        ]
        points = [(side*x,y,z) for y, inner, outer, front, back in profil
                  for x,z in [(inner,front),((inner+outer)/2,(front+back)/2+.004),(outer,back)]]
        faces = [(a,a+3,a+4,a+1) for row in range(3) for a in range(row*3,row*3+2)]
        if side > 0:
            faces = [f[::-1] for f in faces]
        plasa("Favoriți tunși la linia urechii", points, faces, pieptanat)
        for t in [.24,.49,.73]:
            puncte = [(side*(inner+(outer-inner)*t),y,front+(back-front)*t+.004)
                      for y,inner,outer,front,back in profil]
            snur("Fir cărunt la tâmplă", puncte, [.0006,.00085,.0007,.00025], carunt)



PROFIL = [
    (-.244,.236,.174,.008), (-.234,.241,.180,.008), (-.181,.239,.181,.009),
    (-.112,.229,.178,.009), (-.035,.224,.183,.007), (.055,.226,.199,.007),
    (.148,.223,.181,.012), (.255,.238,.190,.015), (.376,.249,.195,.012),
    (.461,.252,.183,.002), (.515,.239,.166,-.007), (.552,.207,.151,-.009),
    (.579,.159,.133,-.007), (.594,.122,.113,-.004), (.608,.085,.081,-.002),
]


def fald(p, a, _row):
    x, y, z = p
    f = (.0026*cos(9*a+.42) + .0021*cos(15*a-.7)) * max(.28, abs(y-.1)*2.25)
    return (x + f*sin(a), y, z + f*cos(a))


def suprafata(a, y, distanta=0.0):
    for lo, hi in zip(PROFIL, PROFIL[1:]):
        if lo[0] <= y <= hi[0]:
            t = (y-lo[0])/(hi[0]-lo[0])
            rx, rz, zc = [p+(q-p)*t for p, q in zip(lo[1:],hi[1:])]
            return fald(((rx+distanta)*sin(a), y, (rz+distanta)*cos(a)+zc), a, 0)
    raise ValueError(f"Înălțime în afara tiparului: {y}")


def margine(nume, curs, raza, material, lift=.003):
    points = [suprafata(a,y,lift) for a,y in curs]
    snur(nume, points, [raza]*len(points), material)


def disc(nume, cx, cy, z, r, material):
    a = [.0,.41,.83,1.22,1.67,2.13,2.57,3.04,3.51,4.0,4.49,4.99,5.48,5.88]
    puncte = [(cx+sin(t)*r,cy+cos(t)*r,z) for t in a]
    puncte.extend((cx+sin(t)*r*.91,cy+cos(t)*r*.91,z+.005) for t in a)
    n = len(a)
    fete = [tuple(range(n))]
    fete.extend((i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n))
    fete.append(tuple(reversed(range(n,n*2))))
    plasa(nume,puncte,fete,material,False)


def porunca():
    # Peticul este îndoit sub chingă. Ceara de pe el a rămas în două bucăți.
    corners = [(-.141,.312,.176),(-.097,.299,.201),(-.075,.371,.211),(-.124,.385,.190)]
    points = corners + [(x,y,z+.004) for x,y,z in corners]
    plasa("Hârtie împăturită sub chinga de piept",points,
          [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],hartie,False)
    snur("Fibră desfăcută la o îndoitură",
         [(-.136,.321,.185),(-.111,.313,.196),(-.099,.309,.204)], [.0014]*3, hartie_rupere)
    x, y, z = -.109,.347,.208
    stanga = [(-.002,.021),(-.014,.016),(-.021,.006),(-.021,-.007),(-.015,-.016),
              (-.006,-.020),(-.003,-.012),(-.007,-.005),(-.003,.003),(-.007,.010)]
    dreapta = [(.002,.021),(-.004,.010),(.000,.003),(-.003,-.005),(.002,-.012),
               (-.002,-.020),(.009,-.019),(.017,-.013),(.020,.000),(.017,.010),(.011,.018)]
    for j, muchie in enumerate([stanga,dreapta]):
        n = len(muchie)
        puncte = [(x+dx,y+dy,z-.002+dx*.44) for dx,dy in muchie]
        puncte.extend((x+dx*.95,y+dy*.96,z+.004+dx*.44) for dx,dy in muchie)
        fete = [tuple(reversed(range(n)))]
        fete.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
        fete.append(tuple(range(n,n*2)))
        plasa("Așchie de pecete",puncte,fete,ceara if j == 0 else ceara_muchie,False)
    for dx in [-.011,.010]:
        snur("Urma matriței în ceară",
             [(x+dx,y-.009,z+.004+dx*.44),(x+dx,y+.006,z+.004+dx*.44),
              (x+dx*.77,y+.011,z+.004+dx*.44)], [.0014]*3, ceara_muchie)


def haina():
    inele("Haină de postav, cu clin și poală scurtă", PROFIL, postav, seg=64, forma=fald)
    # O a doua foaie se petrece de la gât peste piept și se încheie spre dreapta.
    taietura = [(0.01,.604),(.24,.568),(.49,.519),(.51,.450),(.43,.357),(.42,.212),
                (.45,.078),(.54,-.068),(.62,-.226)]
    points = []
    for a,y in taietura:
        points.extend([suprafata(a-.078,y,.006),suprafata(a,y,.009)])
    plasa("Foaia petrecută a pieptului",points,
          [(i,i+2,i+3,i+1) for i in range(0,len(points)-2,2)],indoitura)
    margine("Tivul foii petrecute",taietura,.0035,umbra,.009)
    margine("Tivul de jos",[(i*tau/64,-.232) for i in range(65)],.0045,indoitura,.004)
    for side in (-1,1):
        margine("Cusătura clinului",[(side*a,y) for a,y in
               [(1.48,-.226),(1.60,-.076),(1.76,.083),(1.80,.236),(1.89,.397),(2.18,.501)]],
               .0020,umbra)
    puncte = []
    for y, distanta in [(.577,.002),(.581,.008),(.588,.009),(.592,.002)]:
        for i in range(64):
            a = i*tau/64
            puncte.append(suprafata(a,y-.008*max(0,cos(a)),distanta))
    fete = [(64*row+i,64*row+(i+1)%64,64*(row+1)+(i+1)%64,64*(row+1)+i)
            for row in range(3) for i in range(64)]
    plasa("Răscroială bordată cu blană scurtă",puncte,fete,blana)
    porunca()
    # Chingă îngustă peste hârtie, cusută de haină la capete.
    points = []
    for a in [-.730,-.630,-.527,-.415,-.306]:
        for y in [.359,.371]:
            points.append(suprafata(a,y,.033))
    plasa("Chingă de in pentru poruncă",points,
         [(i,i+2,i+3,i+1) for i in range(0,len(points)-2,2)],captuseala)
    for a in [-.71,-.33]:
        for dy in [0,.003,.006]:
            margine("Prinderea chingii",[(a,.360+dy),(a+.025,.361+dy)],.0010,fir,.034)
    for a,y in [(.51,.452),(.46,.395),(.43,.338),(.43,.281),(.42,.224),(.44,.167)]:
        x, _, z = suprafata(a,y,.011)
        snur("Cheotoare dublă", [
            suprafata(a-.12,y-.007,.007),suprafata(a-.14,y,.008),
            suprafata(a-.10,y+.006,.009),(x,y+.006,z+.004),(x,y-.006,z+.004),
            suprafata(a-.12,y-.007,.007),
        ], [.0026]*6,cheotoare)
        disc("Bumb metalic", x,y,z,.010,alama)
        disc("Centrul bumbului", x,y,z+.004,.0045,alama_umbra)


def maneca(side):
    def forma(p,a,row):
        x,y,z = p
        return (x-.004*side, y + .013*sin(a)*side*(1-row/7), z)
    inele("Mânecă scurtă de postav peste pânză", [
        (-.172,.094,.095,0),(-.161,.100,.102,.001),(-.116,.104,.108,.000),
        (-.060,.106,.112,-.001),(-.007,.107,.116,-.002),(.030,.104,.105,-.002),
        (.055,.082,.080,-.003),(.067,.041,.046,-.003),
    ],postav,seg=40,forma=forma)
    inele("Tiv întors la tivul mânecii",[
        (-.168,.097,.100,.001),(-.159,.103,.105,.001),(-.149,.104,.106,.001),
    ],indoitura,seg=40,forma=forma,capete=False)
    for i in range(22):
        a=i*tau/22
        b=a+.065
        snur("Cusătură la tiv",[
            forma((.104*sin(a),-.155,.107*cos(a)),a,0),
            forma((.104*sin(b),-.153,.107*cos(b)),b,0)
        ],[.0012,.0012],fir,5)


def manseta():
    inele("Manșeta din postav căptușit",[
        (-.284,.063,.071,.003),(-.275,.066,.079,.003),(-.252,.077,.089,.003),
        (-.228,.087,.095,.006),(-.220,.086,.093,.006),
    ],postav,seg=36)
    inele("Margine întărită",[
        (-.275,.0665,.080,.003),(-.267,.073,.085,.003),(-.264,.074,.086,.003),
    ],indoitura,seg=36,capete=False)
    for i in range(26):
        a = i*tau/26
        b = a+.06
        snur("Cusătura manșetei", [
            (.073*sin(a),-.269,.086*cos(a)+.003),
            (.074*sin(b),-.266,.087*cos(b)+.003)
        ], [.0013,.0013], fir, 5)


if __name__ == "__main__":
    exporta("caciula-si-favoriti.glb", cap)
    exporta("haina-si-porunca.glb", haina)
    exporta("maneca-stanga.glb", lambda: maneca(-1))
    exporta("maneca-dreapta.glb", lambda: maneca(1))
    exporta("mansete.glb", manseta)
