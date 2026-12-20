"""Geometrie originală pentru Petru. Rulare cu Python din Blender și bpy."""
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def material(nume, hex_rgb, asprime=0.92, dublu=False):
    mat = bpy.data.materials.new(nume)
    culori = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    rgb = [(v + 0.055) ** 2.4 / 1.055 ** 2.4 if v > 0.04045 else v / 12.92
           for v in culori]
    mat.use_backface_culling = not dublu
    mat.use_nodes = True
    pbr = mat.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = (*rgb, 1)
    pbr.inputs["Roughness"].default_value = asprime
    return mat


class Plasă:
    def __init__(self):
        self.puncte = []
        self.fețe = []
        self.materiale = []

    def adaugă(self, puncte, fețe, mat):
        start = len(self.puncte)
        self.puncte.extend(puncte)
        for față in fețe:
            self.fețe.append(tuple(start + i for i in față))
            self.materiale.append(mat)

    def fâșie(self, rânduri, mat, închis=False):
        nr = len(rânduri[0])
        fețe = [(j * nr + i, j * nr + (i + 1) % nr,
                 (j + 1) * nr + (i + 1) % nr, (j + 1) * nr + i)
                for j in range(len(rânduri) - 1) for i in range(nr if închis else nr - 1)]
        self.adaugă([p for rând in rânduri for p in rând], fețe, mat)

    def tub(self, traseu, raze, mat, laturi=7, turtire=1.0):
        axe = [Vector(p) for p in traseu]
        rânduri = []
        for i, (p, r) in enumerate(zip(axe, raze)):
            tangentă = (axe[min(i + 1, len(axe) - 1)] - axe[max(0, i - 1)]).normalized()
            reper = Vector((0, 0, 1)) if abs(tangentă.z) < .94 else Vector((1, 0, 0))
            lateral = tangentă.cross(reper).normalized()
            normală = tangentă.cross(lateral).normalized()
            rânduri.append([p + r * (lateral * cos(tau * a / laturi)
                                     + turtire * normală * sin(tau * a / laturi))
                            for a in range(laturi)])
        self.fâșie(rânduri, mat, True)

    def obiect(self, nume, neted=True):
        mesh = bpy.data.meshes.new(nume)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.puncte], [], self.fețe)
        mesh.update()
        obj = bpy.data.objects.new(nume, mesh)
        bpy.context.collection.objects.link(obj)
        sloturi = list(dict.fromkeys(self.materiale))
        for mat in sloturi:
            mesh.materials.append(mat)
        for poligon, mat in zip(mesh.polygons, self.materiale):
            poligon.material_index = sloturi.index(mat)
            poligon.use_smooth = neted
        return obj


def exportă(nume, obiecte):
    bpy.ops.object.select_all(action="DESELECT")
    for obiect in obiecte:
        obiect.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / f"{nume}.glb"), use_selection=True,
        export_format="GLB", export_yup=True, export_animations=False,
        export_skins=False, export_morph=False, export_texcoords=False,
    )
    for obiect in obiecte:
        bpy.data.objects.remove(obiect, do_unlink=True)


def pălărie():
    pâslă = material("Pâslă verde-fum", "39483b")
    dos = material("Dosul borului", "353b31")
    muchie = material("Margine frecată", "646453")
    bandă = material("Panglică din pânză brună", "514035")
    fir = material("Cânepă pe dosul borului", "a68e63")
    păr = material("Păr brun", "513626")
    umbră = material("Rădăcină brună", "3e2a20")
    tâmplă = material("Șuvițe cenușii la tâmple", "665649")
    cenușiu = material("Fire cărunte răzlețe", "877567")

    def punct(r_x, r_z, y, flex, a):
        # Bor coborât spre ceafă și ridicat pe o latură.
        ondulație = .54 * cos(a) + .32 * sin(a + .6) - .34 * cos(2 * a + .2)
        return (r_x * sin(a), y + flex * ondulație, r_z * cos(a))

    meridian = [i * tau / 84 for i in range(84)]
    profil = [
        (.140, .139, .204, .004), (.192, .190, .200, .006),
        (.208, .207, .199, .007), (.220, .213, .216, .019),
        (.217, .210, .231, .022), (.198, .191, .237, .017),
        (.158, .146, .239, .010), (.119, .117, .235, .006),
        (.118, .115, .250, .003), (.117, .116, .273, .006),
        (.108, .108, .315, .016), (.104, .100, .350, .014),
        (.094, .090, .362, .012), (.069, .067, .363, .012),
        (.030, .034, .354, .011), (.001, .001, .353, .011),
    ]
    rânduri = [[punct(*rând, a) for a in meridian] for rând in profil]
    bor = Plasă()
    for i, culoare in enumerate([dos, dos, muchie, muchie, pâslă, pâslă, pâslă,
                                 bandă, bandă, pâslă, pâslă, pâslă, pâslă, pâslă, pâslă]):
        bor.fâșie(rânduri[i:i + 2], culoare, True)

    detalii = Plasă()
    for i in range(13):
        a = -.19 + i * .052
        traseu = [punct(.206 - j * .004, .204 - j * .004, .237 + sin(j * pi / 4) * .001,
                        .018, a + .009 * j) for j in range(4)]
        detalii.tub(traseu, [.0006, .0009, .0008, .0006], fir, 5)

    # Perciunii leagă tâmplele de barba mobilă pe exteriorul obrazului.
    șuvițe = Plasă()
    rng = Random(31)
    for semn in (-1, 1):
        for i in range(11):
            a = i / 10
            x = .107 + .023 * a
            z = .086 - .062 * a
            jos = .093 + .039 * a + (.006 if semn > 0 else 0) + rng.uniform(-.005, .006)
            traseu = [
                (semn * (x - .010), .205, z - .008),
                (semn * (x + .004), .175 - a * .004, z),
                (semn * (x + .006), .145 - .020 * (1 - a), z + .004),
                (semn * (x + .002), jos + .016, z - .005),
                (semn * (x - .003), jos, z - .013),
            ]
            culoare = tâmplă if i in (1, 3, 5, 6, 8) else (păr if i % 2 else umbră)
            r = rng.uniform(.0045, .0068)
            șuvițe.tub(traseu, [r * .34, r, r * .8, r * .63, .0006], culoare, turtire=.62)
            if i in (3, 6):
                șuvițe.tub([(x, y + .002, z + .003) for x, y, z in traseu[1:4]],
                           [.0006, .001, .0004], cenușiu, 5)

    return [bor.obiect("Pălărie din pâslă lucrată"), detalii.obiect("Bor întărit cu fir"),
            șuvițe.obiect("Păr pieptănat la tâmple")]


def pană(plasă, a, b, lățime, închis, deschis, rahis):
    start, capăt = Vector(a), Vector(b)
    axă = capăt - start
    lateral = Vector((axă.y, -axă.x, 0)).normalized()
    for semn, culoare in [(-1, deschis), (1, închis)]:
        rânduri = []
        for i in range(16):
            t = i / 15
            mijloc = start + t * axă + Vector((0, 0, .003 * sin(pi * t)))
            margine = mijloc + semn * lateral * lățime * max(.015, sin(pi * t) ** .68)
            margine += axă * (.14 * sin(pi * t))
            if i in (5, 10):
                margine = mijloc.lerp(margine, .68)
            margine.z -= .002 * sin(pi * t)
            rânduri.append([mijloc, margine])
        plasă.fâșie(rânduri, culoare)
    plasă.tub([start, start + axă * .4 + Vector((0, 0, .004)), capăt],
              [.0019, .0015, .00025], rahis, 6)


def haină(creastă=False):
    lână = material("Postav verde din foi", "3c5143")
    margine = material("Întoarcerea foii", "344538")
    tiv = material("Tiv ros", "69705a")
    fir = material("Fir de cânepă", "b6a37b")
    inserție = material("Clin lateral fumuriu", "405144")
    petic = material("Petec prins peste fâșia de pană", "665741")
    piele = material("Piele de la închidere", "49372a")
    pană_verde = material("Fibră verde închis", "416640", dublu=True)
    pană_deschisă = material("Fibră verde de pe dos", "86975c", dublu=True)
    lemn = material("Axul penei", "aa9b6b")
    nasture = material("Lemn de corn frecat", "81634b", .80)

    # Foile se petrec în diagonală. Rândurile urmează bombarea pieptului,
    # apoi se strâng către brâu. Deschiderea rămâne sub gât.
    profil = [
        (.094, -.181, .181, .168, .083),
        (.126, -.187, .187, .176, .093),
        (.208, -.189, .189, .187, .089),
        (.307, -.202, .200, .197, .092),
        (.397, -.210, .208, .195, .087),
        (.469, -.205, .203, .181, .070),
        (.510, -.175, .174, .161, .063),
        (.548, -.147, .142, .136, .068),
    ]
    if creastă:
        profil.append((.577, -.104, .100, .110, .050))

    def suprafață(rând, fracție, plus=0.0):
        y, stânga, dreapta, vârf, curbă = rând
        x = stânga + fracție * (dreapta - stânga)
        raport = abs(2.0 * fracție - 1.0)
        z = vârf - curbă * raport ** 2.45
        z += .0032 * sin(fracție * 4 * pi) * sin(y * 14)
        y -= max(0.0, y - .500) * .42 * (1.0 - raport) ** 2
        y += .002 * sin(3 * pi * fracție)
        return (x, y, z + plus)

    despărțire = [.39, .41, .47, .55, .63, .68, .71, .72, .67]
    stofă = Plasă()
    cant = Plasă()
    rânduri = []
    for i, rând in enumerate(profil):
        muchie = despărțire[i]
        rânduri.append((
            [suprafață(rând, j * muchie / 24) for j in range(25)],
            [suprafață(rând, muchie + j * (1 - muchie) / 17) for j in range(18)],
        ))
    stofă.fâșie([r[0] for r in rânduri], lână)
    stofă.fâșie([r[1] for r in rânduri], inserție)
    for i, (rând, următor) in enumerate(zip(profil, profil[1:])):
        seg = [(rând, despărțire[i]), (următor, despărțire[i + 1])]
        cant.fâșie([[suprafață(r, a - .019, .002), suprafață(r, a + .023, .005)]
                    for r, a in seg], margine)
        for j in range(2, 10, 2):
            a = j / 11
            b = (j + .63) / 11
            p = Vector(suprafață(rând, despărțire[i] + .010, .006))
            q = Vector(suprafață(următor, despărțire[i + 1] + .010, .006))
            cant.tub([p.lerp(q, a), p.lerp(q, b)], [.0010, .0008], fir, 5)
    for rând in (profil[0], profil[-1]):
        cant.tub([suprafață(rând, j / 26, .001) for j in range(27)], [.003] * 27, tiv)

    def pe_haină(x, y, relief=.002):
        for jos, sus in zip(profil, profil[1:]):
            if jos[0] <= y <= sus[0]:
                fracție = (y - jos[0]) / (sus[0] - jos[0])
                rând = [a + fracție * (b - a) for a, b in zip(jos, sus)]
                return suprafață(rând, (x - rând[1]) / (rând[2] - rând[1]), relief)
        raise ValueError(f"Detaliu în afara foii: {x}, {y}")

    retuș = Plasă()
    # Mic petic din piele moale, cusut pe clin ca să nu se desfacă ruptura.
    # Sub el rămâne o așchie de pană verde din lucrul la săgeata lui Mihai.
    colțuri = [pe_haină(x, y) for x, y in [(.052,.296),(.129,.317),(.137,.365),
               (.113,.405),(.061,.388),(.043,.342)]]
    centru = pe_haină(.088, .352, .005)
    retuș.adaugă(colțuri + [centru], [(i, (i + 1) % 6, 6) for i in range(6)], petic)
    for i, coord in enumerate(colțuri):
        a = Vector(coord)
        b = Vector(colțuri[(i + 1) % 6])
        interior = Vector(centru)
        for fracție in (.22, .45, .68, .88):
            p = a.lerp(b, fracție)
            q = p.lerp(interior, .18)
            p.z += .0017
            q.z += .0021
            retuș.tub([p, q], [.0010, .0010], fir, 5)
    pană(retuș, pe_haină(.073,.330,.009), pe_haină(.117,.420,.008),
         .012, pană_verde, pană_deschisă, lemn)
    for i in range(2):
        y = .333 + i * .006
        retuș.tub([pe_haină(.058,y,.004),pe_haină(.075,y+.006,.011),pe_haină(.095,y+.01,.006)],
                  [.0021,.0024,.0020], piele)

    # Două bride trec de nasturii din lemn. Cea de sus închide haina de creastă.
    prinderi = [(-.008,.215),(.060,.457)]
    if creastă:
        prinderi.append((.063,.544))
    for x, nivel in prinderi:
        x, y, z = pe_haină(x, nivel, .005)
        u = [(x-.026,y+.014,z), (x+.008,y+.015,z+.005),
             (x+.018,y+.004,z+.008), (x+.009,y-.006,z+.008), (x-.026,y-.005,z)]
        retuș.tub(u, [.0032] * 5, piele)
        retuș.tub([(x+.008,y-.010,z+.007), (x+.014,y-.004,z+.008),
                   (x+.020,y+.013,z+.008), (x+.018,y+.020,z+.007)],
                  [.0032,.0052,.0050,.0031], nasture, 8)

    return [stofă.obiect("Foi suprapuse pe piept"), cant.obiect("Tivuri și cusătura în diagonală"),
            retuș.obiect("Petic cu pană și încheietori")]


def manșetă():
    piele = material("Piele moale pe mâna arcului", "6f5542")
    dos = material("Cant de piele", "483a30")
    fir = material("Ață răsucită", "ad946e")
    muchie = Plasă()
    mânecă = Plasă()

    def punct(y, r, a):
        return (sin(a) * r, y, .006 + cos(a) * (r + .002))

    profil = [(-.262,.068),(-.248,.070),(-.216,.073),(-.195,.078),(-.184,.084)]
    rânduri = [[punct(y,r, i * tau / 40) for i in range(40)] for y,r in profil]
    mânecă.fâșie(rânduri, piele, True)
    for y,r in (profil[0], profil[-1]):
        muchie.tub([punct(y,r,i * tau / 48) for i in range(49)], [.0028] * 49, dos)
    for i in range(6):
        y = -.192 - i * .012
        r = .084 - i * .0024
        a = -.42 if i % 2 else .04
        muchie.tub([punct(y,r,a), punct(y-.009,r-.001,-a-.38)],
                   [.0014,.0016], fir, 5)
    return [mânecă.obiect("Manșetă din piele"), muchie.obiect("Șiret cusut")]


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    exportă("palaria_si_tamplele", pălărie())
    exportă("haina_de_codru", haină())
    exportă("haina_de_creasta", haină(creastă=True))
    exportă("manseta_stransa", manșetă())
