"""Generează cele trei piese statice ale Tudorei prin Blender (bpy)."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent


def culoare(cod):
    srgb = [int(cod[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in srgb)


def material(nume, cod, asprime):
    mat = bpy.data.materials.new(nume)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*culoare(cod), 1)
    shader.inputs["Roughness"].default_value = asprime
    return mat


def plasa(nume, puncte, fețe, mat, tonuri=None):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([(x, -z, y) for x, y, z in puncte], [], fețe)
    mesh.update()
    mesh.materials.append(mat)
    if tonuri:
        culori = mesh.color_attributes.new(name="Nuanțe", type="FLOAT_COLOR", domain="POINT")
        for date, rgb in zip(culori.data, tonuri):
            date.color = (*rgb, 1)
    obiect = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obiect)
    for față in mesh.polygons:
        față.use_smooth = True
    return obiect


def petic(nume, punct, coloane, rânduri, mat, ton=None, invers=False):
    puncte, fețe, tonuri = [], [], []
    for r in range(rânduri + 1):
        for c in range(coloane + 1):
            u, v = c / coloane, r / rânduri
            puncte.append(punct(u, v))
            if ton:
                tonuri.append(ton(u, v))
    for r in range(rânduri):
        for c in range(coloane):
            a = r * (coloane + 1) + c
            față = (a, a + 1, a + coloane + 2, a + coloane + 1)
            fețe.append(față[::-1] if invers else față)
    return plasa(nume, puncte, fețe, mat, tonuri)


def tub(nume, axă, rază, mat, inele=8):
    puncte, fețe = [], []
    poziții = [Vector(p) for p in axă]
    for i, p in enumerate(poziții):
        tangentă = (poziții[min(i + 1, len(axă) - 1)] - poziții[max(0, i - 1)]).normalized()
        normală = tangentă.cross(Vector((0, 0, 1)))
        if normală.length < .02:
            normală = tangentă.cross(Vector((0, 1, 0)))
        normală.normalize()
        binormală = tangentă.cross(normală)
        grosime = rază(i / (len(axă) - 1)) if callable(rază) else rază
        for j in range(inele):
            unghi = j * tau / inele
            puncte.append(p + grosime * (normală * cos(unghi) + binormală * sin(unghi)))
            if i:
                a = (i - 1) * inele + j
                b = (i - 1) * inele + (j + 1) % inele
                fețe.append((a, b, b + inele, a + inele))
    fețe.extend([tuple(reversed(range(inele))), tuple(range(len(puncte)-inele, len(puncte)))])
    return plasa(nume, puncte, fețe, mat)


def cocoașă(x, lățime):
    return exp(-(x / lățime) ** 2)


def material_nuanțat(nume):
    mat = material(nume, "ffffff", .94)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    vertex = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    vertex.layer_name = "Nuanțe"
    mat.node_tree.links.new(vertex.outputs["Color"], shader.inputs["Base Color"])
    return mat


def secțiune(rânduri, y):
    for jos, sus in zip(rânduri, rânduri[1:]):
        if y <= sus[0]:
            f = max(0, (y - jos[0]) / (sus[0] - jos[0]))
            return tuple(a + (b - a) * f for a, b in zip(jos[1:], sus[1:]))
    return rânduri[-1][1:]


def cap():
    păr = material_nuanțat("Șaten pieptănat")
    bază = culoare("87654f")
    # Secțiuni măsurate la calota hamlet. X este lățimea, Z sunt razele
    # dinspre față și ceafă. Șuvițele pline coboară numai la tâmple.
    calotă = [
        (.002, .114, .118, .096), (.055, .129, .129, .127),
        (.110, .132, .134, .141), (.165, .132, .135, .145),
        (.195, .131, .146, .143), (.213, .128, .139, .136),
        (.237, .113, .125, .120), (.257, .090, .098, .103),
        (.272, .067, .076, .081), (.283, .050, .060, .068),
        (.289, .036, .044, .049), (.293, .021, .026, .030), (.295, .001, .001, .002),
    ]

    def șuvițe(u, v):
        a = (u - .5) * tau
        față = max(0, cos(a))
        margine = .010 + .171 * față ** .54 + .014 * cocoașă(a + .45, .22)
        margine -= .009 * cocoașă(a - .61, .27)
        margine += .039 * cocoașă(abs(a) - 1.28, .34)
        margine += .006 * cocoașă(abs(a) - 1.69, .18)
        y = margine + (.295 - margine) * sin(v * pi / 2)
        lățime, profil, ceafă = secțiune(calotă, y)
        urmă = a * 18 + 5.2 * sin(pi * v) - .8 * cos(a * 2)
        braț = max(0, 1 - v ** 5)
        cărare = cocoașă(a + .42 - .30 * v, .082) * sin(pi * v) ** .65
        volum = braț * (.0028 * cos(urmă) + .0013 * cos(2 * urmă) - .0025 * cărare)
        c, s = cos(a), sin(a)
        plenitudine = .011 * cocoașă(y - .188, .082) * (1 - v**6)
        x = (lățime + volum + plenitudine) * abs(s)**.96 * (1 if s >= 0 else -1)
        adâncime = (profil if c > 0 else ceafă) + volum + plenitudine
        z = -.012 * sin(v * pi / 2)**6 + adâncime * abs(c)**.63 * (1 if c > 0 else -1)
        # Muchia frunții intră în piele numai pe ultimul milimetru al șuviței.
        margine_subțire = max(0, 1 - 14 * v) ** 2 * față ** 2 * .013
        return x, y, z - margine_subțire

    def nuanță(u, v):
        a = (u - .5) * tau
        urmă = a * 18 + 5.2 * sin(pi * v) - .8 * cos(a * 2)
        fir = .87 + .096 * cos(urmă) + .051 * sin(3 * urmă) + .036 * cos(a * 53 + v * 3)
        return tuple(c * fir for c in bază)

    petic("Șuvițe adunate deasupra tâmplelor", șuvițe, 120, 35, păr, nuanță)
    # O împletitură plată traversează cărarea și intră în cosița dreaptă.
    împletitură = [material("Șuviță prinsă", cod, .91) for cod in ("654631", "694932", "72523a")]
    for i, fibră in enumerate(împletitură):
        axă = []
        for j in range(110):
            t = j / 109
            fază = t * tau * 11 + i * tau / 3
            a = -.96 + 2.45 * t + .025 * sin(fază)
            v = .15 + .23 * sin(pi * t) + .022 * cos(fază)
            x, y, z = șuvițe(.5 + a / tau, v)
            ridicare = .004 * sin(pi * t) ** .42
            axă.append((x + ridicare * sin(a), y + ridicare * .6, z + ridicare * cos(a)))
        tub("Șuviță de tâmplă împletită", axă, lambda t: .0018 + .0013 * sin(pi * t), fibră)
    cânepă = material("Fir ceruit", "a88761", .95)
    for parte in (-1, 1):
        for i in range(2):
            axă = [(parte * .143 + .009 * sin(t * tau), -.115 + i * .004,
                    .086 + .009 * cos(t * tau)) for t in (j / 20 for j in range(21))]
            tub("Cosiță legată", axă, .0016, cânepă, 6)


def inel():
    stuf = [material("Stuf despicat", cod, .91) for cod in ("af8f48", "ccab61", "82773e")]
    fir = material("Legătură răsucită", "795a41", .92)
    centru = Vector((-.119, .467, .171))
    for i, mat in enumerate(stuf):
        axă = []
        for j in range(85):
            t = -.16 + (tau + .33) * j / 84
            fază = 6 * t + i * tau / 3
            x = (.033 + .0034 * cos(fază)) * cos(t)
            y = (.040 + .0034 * cos(fază)) * sin(t)
            axă.append(centru + Vector((x + .16 * y, y, .014 + .0035 * sin(fază) - .25 * x)))
        tub("Pai îndoit în împletitură", axă, .0028, mat)
    for i in range(3):
        axă = [(-.090 + i * .004 + .0021 * sin(j * tau / 20), .462 + .0040 * cos(j * tau / 20),
                .179 + .005 * sin(j * tau / 20)) for j in range(21)]
        tub("Spira legăturii", axă, .00175, fir, 6)
    for i, mat in enumerate(stuf[:2]):
        tub("Capăt retezat", [(-.085, .465 + i * .004, .182), (-.078, .461 + i * .007, .179),
                               (-.071, .454 + i * .008, .173)], .002, mat, 6)


def șorț():
    lână = material_nuanțat("Urzeală sură de lână")
    tiv = material("Tiv întors", "414636", .98)
    fir = material("Tighele de in", "b19a70", .96)
    apă = culoare("515e50")
    uscat = culoare("798875")

    poale = [(-.737,.354,.244,.004), (-.711,.357,.247,.004), (-.59,.335,.228,.005),
             (-.38,.307,.206,.001), (-.20,.259,.177,0), (-.052,.208,.145,0), (.039,.196,.135,0)]
    șorțul_vechi = [(-.68,.349,.255,.014), (-.651,.351,.260,.016), (-.49,.335,.244,.018),
                   (-.28,.295,.205,.013), (-.095,.242,.172,.010), (.034,.198,.158,.008)]

    def panou(u, v, adaos=0):
        a = -.86 + u * (tau + 1.26)
        # Foaia de deasupra se strânge spre baieră, peste foaia interioară.
        ridicare = .282 * cocoașă(u, .113)
        jos = -.706 + ridicare + .009 * sin(7 * a)
        y = (1 - v) * jos + v * .008
        rx, rz, spate = secțiune(poale, y)
        ripple = cos(6 * a + y * 4.4) + .32 * sin(11 * a - y * 9.1)
        rx, rz = rx * (1 + .056 * ripple), rz * (1 + .056 * ripple)
        unghi = abs((a + pi) % tau - pi)
        if unghi < .98 and y >= -.699:
            vechi_x, vechi_z, centru = secțiune(șorțul_vechi, y)
            f = min(1, (.98 - unghi) / .10)
            rx = max(rx, (vechi_x * (1 + .034 * ripple) + .008) * f + rx * (1 - f))
            rz = max(rz, (vechi_z * (1 + .034 * ripple) + centru + .014) * f + rz * (1 - f))
        fald = (.0044 + .004 * (1 - v)) * cos(11 * a + .68 * v)
        petrecere = .019 * cocoașă(u, .093)
        grosime = .021 + fald + petrecere + adaos
        return (rx + grosime) * sin(a), y, (rz + grosime) * cos(a) + spate


    def țesătură(u, v):
        a = -.86 + u * (tau + 1.26)
        prag = .17 + .026 * sin(7 * a) + .018 * sin(15 * a)
        ud = min(1, max(0, (prag - v) * 7))
        fir = .91 + .052 * sin(u * 357) + .046 * cos(v * 260) + .04 * sin(a * 19 + v * 15)
        return tuple(fir * (l * (1 - ud) + m * ud) for l, m in zip(uscat, apă))

    petic("Înfășurătoare de lucru, cu poala prinsă", panou, 110, 30, lână, țesătură)
    for v in (.009, .026):
        tub("Tivul dublu al poalei", [panou(j / 108, v, .002) for j in range(109)], .0036, tiv, 6)
    tub("Muchie petrecută", [panou(.003, j / 30, .003) for j in range(31)], .0048, tiv, 8)
    for i in range(32):
        v = .05 + i * .026
        tub("Pas de cusătură pe muchie", [panou(.013, v, .0038), panou(.012, v + .011, .0045)],
            .00115, fir, 5)
    for i in range(2):
        tub("Baieră trecută sub brâu",
            [(-.150 + i * .009, .032, .139), panou(.012 + i * .008, .99, .010),
             panou(.023 + .006 * i, .89, .009), panou(.009 + .018 * i, .82, .006)],
            .006, tiv, 8)


def exportă(nume, construiește):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    construiește()
    grupuri = {}
    for obiect in bpy.context.scene.objects:
        grupuri.setdefault(obiect.data.materials[0], []).append(obiect)
    for mat, obiecte in grupuri.items():
        if len(obiecte) > 1:
            bpy.ops.object.select_all(action="DESELECT")
            for obiect in obiecte:
                obiect.select_set(True)
            bpy.context.view_layer.objects.active = obiecte[0]
            bpy.ops.object.join()
            obiecte[0].name = mat.name
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / f"{nume}.glb"), export_format="GLB",
        export_yup=True, export_animations=False, export_skins=False,
        export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    exportă("tample", cap)
    exportă("inel", inel)
    exportă("infasuratoare", șorț)
