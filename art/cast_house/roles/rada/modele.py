"""Geometrie originală pentru Rada. Rulare cu Python care are modulul bpy."""
from math import cos, pi, sin, tau
from pathlib import Path
import random

import bpy
import bmesh

DESTINAȚIE = Path(__file__).resolve().parent


def linear(valoare):
    return valoare / 12.92 if valoare < .04045 else ((valoare + .055) / 1.055) ** 2.4


def material(nume, culoare, rugozitate=.88, textura=None):
    valori = tuple(linear(int(culoare[i:i+2], 16)/255) for i in (0, 2, 4))
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = (*valori, 1)
    mat.use_nodes = True
    pbr = mat.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = mat.diffuse_color
    pbr.inputs["Roughness"].default_value = rugozitate
    if textura:
        imagine = țesătură(nume, valori, textura)
        nod = mat.node_tree.nodes.new("ShaderNodeTexImage")
        nod.image = imagine
        mat.node_tree.links.new(nod.outputs["Color"], pbr.inputs["Base Color"])
    return mat


def țesătură(nume, culoare, relief):
    """Urzire procedurală originală, exportată în imaginea încorporată."""
    l = 96
    imagine = bpy.data.images.new(nume, width=l, height=l, alpha=False)
    imagine.colorspace_settings.name = "sRGB"
    aleator = random.Random(1603)
    pixeli = []
    for y in range(l):
        for x in range(l):
            urzeală = cos(tau*x/6) if (x//6 + y//8) % 2 else cos(tau*y/8)
            fibră = relief*urzeală + .028*sin(tau*x/l*5) + aleator.uniform(-.031, .031)
            rgb = [1.055 * (c*(1+fibră))**(1/2.4)-.055 for c in culoare]
            pixeli.extend((*rgb, 1))
    imagine.pixels.foreach_set(pixeli)
    imagine.pack()
    return imagine


def coord(p):
    x, y, z = p
    return (x, -z, y)


def suprafață(nume, puncte, fețe, mat, uv=None, grosime=0, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([coord(p) for p in puncte], [], fețe)
    mesh.update()
    if uv:
        hartă = mesh.uv_layers.new().data
        for buclă in mesh.loops:
            hartă[buclă.index].uv = uv[buclă.vertex_index]
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(mat)
    for față in mesh.polygons:
        față.use_smooth = neted
    if grosime:
        mod = obj.modifiers.new("Dosul croiului", "SOLIDIFY")
        mod.thickness = grosime
    return obj


def panou(nume, func, mat, linii=12, coloane=24, grosime=.003, urzeală=(4,4)):
    puncte = []
    uv = []
    for i in range(linii+1):
        for j in range(coloane+1):
            u, v = j/coloane, i/linii
            puncte.append(func(u,v))
            uv.append((u*urzeală[0], v*urzeală[1]))
    fețe = []
    for i in range(linii):
        for j in range(coloane):
            a = i*(coloane+1)+j
            fețe.append((a,a+1,a+coloane+2,a+coloane+1))
    return suprafață(nume, puncte, fețe, mat, uv, grosime)


def fir(nume, puncte, rază, mat):
    curbă = bpy.data.curves.new(nume, "CURVE")
    curbă.dimensions = "3D"
    curbă.bevel_depth = rază
    curbă.bevel_resolution = 1
    curbă.use_fill_caps = True
    traseu = curbă.splines.new("POLY")
    traseu.points.add(len(puncte)-1)
    for dest, p in zip(traseu.points, puncte):
        dest.co = (*coord(p), 1)
    obj = bpy.data.objects.new(nume, curbă)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def volum(nume, centru, raze, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=coord(centru))
    obj = bpy.context.object
    obj.name = nume
    obj.scale = (raze[0], raze[2], raze[1])
    obj.data.materials.append(mat)
    for față in obj.data.polygons:
        față.use_smooth = True
    return obj


def basma():
    pânză = material("In fumuriu", "4e5658", textura=.16)
    dublură = material("Margine întoarsă", "646b69", textura=.14)
    bătătură = material("Ață căruntă pe basma", "9b9b86")
    șuvițe = [material("Păr cărunt", "aa9c84", .75),
               material("Fire deschise", "c0ae94", .79),
               material("Păr în umbră", "8f806b", .80)]

    def calotă(u,v):
        a = tau*u
        față = max(0,cos(a))
        spate = max(0,-cos(a))
        tiv = .143 + .056*față**2 - .029*spate + .016*sin(a)*față
        r = cos(v*pi/2)*(.99+.016*cos(a*9+v*5)*sin(pi*v+.3)) + .075*sin(pi*v)**2
        x = .170*sin(a)*r + .012*v
        y = tiv + (.326-tiv)*sin(v*pi/2) + .008*sin(a)*sin(pi*v)
        z = (.181 if cos(a) > 0 else .183)*cos(a)*r - .010*v + .013*față*sin(pi*v)**2
        return x, y, z

    panou("Basma trasă pieziș peste creștet", calotă, pânză, 16, 52)
    panou("Tivul dublat din dreptul tâmplelor",
          lambda u,v: calotă(u,.003+.070*v), dublură, 4, 72)
    fir("Muchie de pânză întoarsă", [calotă(i/72, .002) for i in range(73)], .0025, dublură)
    fir("Pensă prinsă în dosul basmalei",
        [calotă(.106-.050*(i/26),.080+.660*(i/26)) for i in range(27)], .0022, pânză)
    for i in range(29):
        a, b = calotă((i-14)/52, .035), calotă((i-13.6)/52, .038)
        fir("Împunsătură la tiv", [a,b], .0009, bătătură)

    def cădere(u,v):
        deschidere = 1.17 - .215*sin(v*pi/2)
        a = deschidere + (tau-2*deschidere)*u
        r = 1 + .038*sin(a*13 + v*2.7) + .028*v
        x = .174*sin(a)*r + .011*v*(.1+sin(a))
        y = .167 - .267*v + .020*sin(a)*v + .008*sin(a*5)*v
        z = .188*cos(a)*r - .002*v
        return x,y,z

    panou("Foi prinse jos la ceafă", cădere, pânză, 13, 40)
    for capăt in (0,1):
        fir("Lizieră de lângă ureche", [cădere(capăt,i/21) for i in range(22)], .003, dublură)
    fir("Tiv de poală al basmalei", [cădere(i/56,1) for i in range(57)], .0025, dublură)
    volum("Nod presat sub ureche", (-.148,-.010,-.041), (.062,.046,.069), pânză)

    for i in range(2):
        def capăt(u,v):
            x = -.123 - (.052 + .026*i)*v + (u-.5)*(.069 - .022*v)
            y = .025 - (.202 - .028*i)*v - .017*(u-.5)*v
            z = -.044 - .041*i - .028*v + .022*sin(u*pi)
            return x,y,z
        panou("Capăt de basma îndoit",capăt,dublură if i else pânză, 16, 8)
        fir("Marginea capătului", [capăt(1.0,j/18) for j in range(19)], .0022, pânză)

    # Părul urmează tâmpla și se pierde spre ureche, cu cărare oblică.
    for semn in (-1, 1):
        for i in range(10):
            t = i/9
            p = [(semn*(.077+.035*t), .212 + .010*t, .131-.024*t),
                 (semn*(.105+.022*t), .196-.009*t, .120-.028*t),
                 (semn*(.117+.011*t), .170-.014*t, .094-.028*t),
                 (semn*(.117+.016*t), .140-.006*t, .067-.029*t)]
            fir("Șuviță pe tâmplă", p, .0030+ .0016*sin(pi*t), șuvițe[(i+(semn>0))%3])


def pomeți():
    # Adaosuri sub orbite, pe osul zigomatic. Se pierd în conturul tâmplei,
    # în afara pleoapei, a colțului gurii și a cursei sprâncenelor.
    piele = material("Obraz în lumină", "b68b72", .87)
    bază = [
        [.072,.066,.059,.050,.036],
        [.081,.075,.067,.057,.043],
        [.093,.085,.076,.065,.051],
        [.097,.090,.081,.070,.055],
        [.094,.088,.080,.070,.056],
    ]
    for semn in (-1, 1):
        def plan(u,v):
            u = u if semn > 0 else 1-u
            i,j = min(int(v*4),3),min(int(u*4),3)
            f,g = v*4-i,u*4-j
            jos = bază[i][j]*(1-g)+bază[i][j+1]*g
            sus = bază[i+1][j]*(1-g)+bază[i+1][j+1]*g
            volum = (.0046 if semn > 0 else .0060) * sin(pi*u)**1.4 * sin(pi*v)
            return semn*(.080+.024*u), .077+.040*v, jos*(1-f)+sus*f+volum-.0020
        panou("Planul oblic al pometelui",plan,piele,12,12,0)
    pată = material("Pistruie", "9f725c", .90)
    volum("Pistruie pe obraz", (-.079,.070,.071), (.0025,.0018,.0018), pată)


def vestă():
    lână = material("Lână deasă vopsită în prună", "4e3947", textura=.19)
    buzunar = material("Petec de lână croit pe fir", "59464b", textura=.20)
    tiv = material("Tiv îndoit și presat", "695359", textura=.18)
    pânză = material("Pânza de sub degete", "b6aa90", textura=.17)
    întăritură = material("Bride de cânepă", "938068")
    os = material("Nasture de os mat", "b4a07f", .68)
    umbră = material("Dosul buzunarului", "332d30")

    # Înălțime, lățime, adâncime și decalajul foii la fiecare linie a tiparului.
    tipar = [( .092,.172,.143,.002),(.147,.163,.147,.008),(.230,.174,.160,.012),
             (.340,.188,.166,.012),(.435,.196,.165,.009),(.491,.187,.153,-.001),
             (.561,.151,.117,-.008),(.599,.081,.090,-.004)]

    def croi(u,v):
        k = min(int(v*(len(tipar)-1)),len(tipar)-2)
        f = v*(len(tipar)-1)-k
        y,w,d,z0 = [a*(1-f)+b*f for a,b in zip(tipar[k],tipar[k+1])]
        mijloc = -.34+.51*v
        gură = .025 + .77*v**4
        a = mijloc + gură + u*(tau-2*gură)
        cută = (.0048*cos(a*7+.7*v) + .0023*sin(a*16+3*v))*(.4 + (1-v)*.6)
        gât = v**6*.030*max(0,cos(a))
        subraț = .072*max(0,abs(sin(a))-.55)*v**3
        return ((w+cută)*sin(a), y-gât-subraț + .007*sin(a)*(1-v),
                z0+(d+cută)*cos(a))

    panou("Foi față și spate, fără mâneci", croi,lână,35,52, .004, (11,7))
    def față(u,v):
        x,y,z = croi(u,v)
        return x,y,z+.004

    for parte in [0,1]:
        panou("Față întoarsă la deschidere",
              lambda u,v: față(.023*u if parte == 0 else 1-.023*u,v),
              tiv, 28, 4, .003, (1,7))
        fir("Cusătură lungă la margine", [față(parte,i/49) for i in range(50)], .0035, tiv)
    fir("Tivul ridicat deasupra brâului", [croi(i/84,0.0) for i in range(85)], .0045, tiv)
    fir("Tivul la răscroială", [croi(i/64,1.0) for i in range(65)], .0035, tiv)
    for side in (.21,.79):
        fir("Cusătură laterală cu clin", [croi(side,i/49) for i in range(50)], .0021,tiv)

    for y, x, z in [(.225,-.033,.183),(.310,-.021,.185),(.395,-.009,.182)]:
        volum("Nasture mic lustruit prin apăsare", (x+.014,y,z),(.0095,.0095,.0044),os)
        fir("Bridă peste deschiderea oblică", [(x-.026,y+.005,z-.005), (x-.012,y+.004,z),
            (x+.012,y+.003,z+.004),(x+.023,y,z+.004),(x+.013,y-.006,z+.003)],.0018,întăritură)

    def pungă(u,v):
        # Fund prins cu două rezerve, gură ridicată către exterior.
        x = .084+(u-.5)*(.131+.007*v)+.023*v
        y = .093+.133*v + .017*(u-.5)
        z = .167+.037*sin(pi*u)*sin(v*pi*.56)-.020*u**2
        return x,y,z

    panou("Buzunar pentru răboj, cu pliu de volum", pungă,buzunar,18,24,.004)
    for margine in (0,1):
        fir("Cusătură de prindere a buzunarului",
            [pungă(margine,i/25) for i in range(26)], .0025, tiv)
    fir("Gura întoarsă a buzunarului", [pungă(i/30,1) for i in range(31)], .0046, tiv)

    def dos(u,v):
        x,y,z = pungă(u,1)
        return x,y-.020*v,z-.024*sin(pi*u)*v

    panou("Dos întunecat la gura buzunarului", dos,umbră,6,24)
    def apărătoare(u,v):
        x,y,z = pungă(.15+.65*u,1)
        return x-.006*v,y+.029*v-.004*sin(u*pi),z-.009*cos(u*pi)*v-.005
    panou("Pânză îndoită în buzunar pentru răboj", apărătoare,pânză,12,20)
    for i in range(8):
        u = .16+.079*i
        x,y,z = pungă(u,.78)
        fir("Întăritură la locul tocit", [(x,y-.004,z+.003),(x+.002,y+.005,z+.004)], .00135,întăritură)


def exportă(nume):
    obiecte = list(bpy.context.scene.objects)
    for obj in obiecte:
        if obj.type == "MESH":
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            bm.to_mesh(obj.data)
            bm.free()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = obiecte[0]
    bpy.ops.object.convert(target="MESH")
    grupuri = {}
    for obj in bpy.context.scene.objects:
        grupuri.setdefault(obj.data.materials[0].name, []).append(obj)
    # Cusăturile mici împart un singur lot de desenare pe material.
    for nume_material, obiecte in grupuri.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in obiecte:
            obj.select_set(True)
        principal = obiecte[0]
        bpy.context.view_layer.objects.active = principal
        if len(obiecte) > 1:
            bpy.ops.object.join()
        principal.name = nume_material
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE/nume), export_format="GLB",
        export_apply=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    for model, nume in [(basma, "basma_si_tample.glb"), (vestă, "vesta_cu_buzunar.glb")]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        model()
        if model is basma:
            pomeți()
        exportă(nume)
