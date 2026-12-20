"""Geometrie originală pentru soclurile cap și tors; se rulează cu Python + bpy."""
from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def material(nume, culoare, asprime=.88):
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = (*culoare, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Roughness"].default_value = asprime
    return mat


def plasă(nume, puncte, fețe, mat, neted=True):
    geometrie = bpy.data.meshes.new(nume)
    geometrie.from_pydata([(x, -z, y) for x, y, z in puncte], [], fețe)
    geometrie.update()
    obiect = bpy.data.objects.new(nume, geometrie)
    bpy.context.collection.objects.link(obiect)
    geometrie.materials.append(mat)
    for față in geometrie.polygons:
        față.use_smooth = neted
    return obiect


def tub(nume, cale, lățimi, adâncimi, mat, laturi=10, ghid=(0, 0, 1)):
    """Secțiuni eliptice în planul normal pe direcția firului."""
    cale = list(map(Vector, cale))
    puncte, fețe = [], []
    for i, (p, lățime, adâncime) in enumerate(zip(cale, lățimi, adâncimi, strict=True)):
        tangentă = (cale[min(i+1, len(cale)-1)] - cale[max(0, i-1)]).normalized()
        lat = tangentă.cross(Vector(ghid)).normalized()
        față = tangentă.cross(lat).normalized()
        for j in range(laturi):
            a = tau*j/laturi
            puncte.append(p + lățime*cos(a)*lat + adâncime*sin(a)*față)
        if i:
            for j in range(laturi):
                k = (j+1) % laturi
                fețe.append(((i-1)*laturi+j, (i-1)*laturi+k, i*laturi+k, i*laturi+j))
    fețe.extend([tuple(reversed(range(laturi))), tuple(range(len(puncte)-laturi, len(puncte)))])
    return plasă(nume, puncte, fețe, mat)


def fir(nume, cale, rază, mat, ghid=(0, 0, 1)):
    return tub(nume, cale, [rază]*len(cale), [rază]*len(cale), mat, 7, ghid)


def exportă(nume):
    # Soclul are o singură plasă, cu câte o suprafață pentru fiecare material.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = Path(nume).stem
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume), export_format="GLB",
        export_animations=False, export_lights=False, export_cameras=False,
    )


def pieptănă(nume, vopsea, păr):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    in_țesut = material("Șiret de in, fir vopsit", vopsea)
    margine = material("Lizieră netedă", (.31, .155, .070))
    șuviță = material("Păr, șuviță prinsă", păr, .72)
    # O panglică joasă trece peste tâmple, deasupra sprâncenelor.
    # Lățimea se citește în plan frontal, iar muchia este ridicată în profil.
    # Distanțele radiale măsurate pe calota canonică la înălțimea șiretului.
    raze = (
        .109, .108, .108, .106, .098, .094, .092, .086,
        .089, .087, .092, .092, .092, .091, .086, .083,
        .083, .088, .091, .092, .093, .092, .089, .087,
        .091, .094, .096, .097, .107, .109, .112, .112,
    )
    cerc = []
    for i in range(129):
        a = tau*i/128
        y = .173 + .020*cos(a) + .0025*sin(a)
        j, k = divmod(i, 4)
        t = k/4
        # Interpolare cubică periodică, fără colțuri în material.
        r0, r1, r2, r3 = [raze[(j+n) % 32] for n in (-1, 0, 1, 2)]
        r = (r1 + .5*t*((r2-r0) + t*((2*r0-5*r1+4*r2-r3)
                                     + t*(-r0+3*r1-3*r2+r3)))) + .0024
        cerc.append((r*sin(a), y, -.011 + r*cos(a)))
    tub("Șiret plat", cerc, [.0031]*129, [.006]*129, in_țesut, ghid=(0, 1, 0))
    for semn in (-1, 1):
        muchie = [(x*1.026, y+semn*.0043, -.011+(z+.011)*1.026) for x,y,z in cerc]
        fir("Fir de lizieră", muchie, .0007, margine, (0, 1, 0))

    # Un singur nod plat, pe partea stângă, cu două capete de lungimi diferite.
    nod = [(-.089,.174,.008),(-.097,.178,.009),(-.105,.181,.009),
           (-.107,.176,.007),(-.102,.171,.007),(-.095,.172,.008)]
    fir("Nodul șiretului", nod, .0035, in_țesut)
    for capăt in [
        [(-.100,.174,.009),(-.105,.163,.012),(-.105,.151,.019),(-.101,.145,.024)],
        [(-.100,.175,.006),(-.109,.168,.002),(-.112,.156,.003)],
    ]:
        tub("Capăt îndoit", capăt, [.004]*len(capăt), [.0014]*len(capăt), in_țesut)

    # Margine asimetrică a părului; se termină lateral de ochi.
    tub("Șuviță pe tâmplă",
        [(.018,.205,.083),(.034,.197,.095),(.052,.185,.095),
         (.065,.173,.087),(.073,.164,.081),(.080,.156,.070)],
        [.003,.008,.010,.009,.006,.0008], [.002,.004,.004,.005,.004,.001], șuviță)
    tub("Vârf de șuviță",
        [(.054,.185,.091),(.062,.176,.093),(.063,.167,.093),(.066,.160,.090)],
        [.0025,.005,.004,.0005], [.001,.003,.003,.0005], șuviță)
    exportă(nume)


def tăbliță():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    lemn = material("Paltin tocit", (.37,.219,.098))
    fibră = material("Fibră în lemn", (.24,.117,.045))
    roșu = material("Lână roșie", (.39,.035,.025))
    deschis = material("Lână lustruită de mână", (.46,.066,.037))
    pânză = material("In, întăritură de brâu", (.305,.154,.086))
    tighele = material("Ață de in răsucită", (.61,.392,.202))

    def local(x, y, z):
        return (-.060+x+.19*y, .094+y-.19*x, .115+z+.22*x)

    contur = [(-.034,-.030),(-.035,-.021),(-.024,-.016),(-.024,.018),
              (-.035,.023),(-.033,.035),(-.025,.040),(.026,.039),
              (.034,.031),(.031,.023),(.023,.018),(.023,-.016),
              (.033,-.023),(.030,-.031),(.021,-.036),(-.026,-.036)]
    n = len(contur)
    puncte = [local(x,y,z) for z in (-.0035,.0035) for x,y in contur]
    fețe = [tuple(reversed(range(n))), tuple(range(n,n*2))]
    fețe += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    obiect = plasă("Tăbliță crestată pentru fir", puncte, [f[::-1] for f in fețe], lemn, False)
    bpy.context.view_layer.objects.active = obiect
    teșire = obiect.modifiers.new("Muchii tocite", "BEVEL")
    teșire.width, teșire.segments = .0017, 3
    bpy.ops.object.modifier_apply(modifier=teșire.name)
    for i in range(5):
        y = .027 + .002*i
        fir("Urme de fibră", [local(-.025,y,.00355),local(-.006,y+.0006,.00355),
                              local(.025,y+.0012,.00355)], .00037, fibră)
    for i in range(12):
        y = -.014 + .0027*i
        cale = []
        for j in range(33):
            a = tau*j/32
            # Secțiune rotunjită și lată: firul se așază pe ambele fețe.
            x = .025*abs(sin(a))**.45*(1 if sin(a)>=0 else -1)
            z = .0046*abs(cos(a))**.45*(1 if cos(a)>=0 else -1)
            cale.append(local(x, y+.00065*sin(a*2+i), z))
        fir("Spiră de lână", cale, .0013, deschis if i%4==0 else roșu, (0, 1, 0))
    fir("Capăt trecut sub spire",
        [local(x,y,z) for x,y,z in [(-.024,-.004,.003),(-.016,.005,.007),
            (.005,.016,.006),(.016,.011,.006),(.019,.004,.006),(.026,.009,.005)]],
        .00165, roșu)

    # Punți de întărire prinse deasupra și dedesubtul marginii brâului.
    for i in range(3):
        x = -.109 + .034*i
        cale = [(x,.054,.099),(x+.003,.061,.116),(x+.004,.070,.126),
                (x+.004,.078,.121),(x+.003,.084,.103)]
        tub("Punte de in", cale, [.007,.009,.010,.009,.007], [.002]*5, pânză)
        for k in (-1, 1):
            fir("Cusătură de prindere", [(a+k*.006,b,c+.0017) for a,b,c in cale],
                .0007, tighele)
    exportă("fir_la_brau.glb")


if __name__ == "__main__":
    pieptănă("pieptanatura.glb", (.295,.107,.045), (.193,.078,.021))
    pieptănă("pieptanatura_taram.glb", (.214,.086,.055), (.038,.021,.017))
    tăbliță()
