"""Geometrie originală pentru Șerban, turnătorul.

Rulare: python cu modulul bpy (Blender 4.5), `python modele.py`.
Scrie lângă script: scufie.glb (head), manecar.glb (elbow_r), carpa.glb (torso).
Coordonatele din cod sunt în spațiul Godot al articulației (x, y, z), Y în sus;
`coord` le trece în Blender ca (x, -z, y) pentru exportul glTF cu +Y Up.
"""
from math import cos, pi, sin, tau, sqrt
from pathlib import Path
import random

import bpy

DESTINAȚIE = Path(__file__).resolve().parent


def linear(valoare):
    return valoare / 12.92 if valoare < .04045 else ((valoare + .055) / 1.055) ** 2.4


def rgb(culoare):
    return tuple(linear(int(culoare[i:i+2], 16) / 255) for i in (0, 2, 4))


def material(nume, culoare, rugozitate=.9, textura=None, sămânță=1):
    valori = rgb(culoare)
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = (*valori, 1)
    mat.use_nodes = True
    pbr = mat.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = mat.diffuse_color
    pbr.inputs["Roughness"].default_value = rugozitate
    if textura:
        nod = mat.node_tree.nodes.new("ShaderNodeTexImage")
        nod.image = imagine(nume, valori, textura, sămânță)
        mat.node_tree.links.new(nod.outputs["Color"], pbr.inputs["Base Color"])
    return mat


def imagine(nume, culoare, fel, sămânță):
    """Textură procedurală originală: pâslă, piele sau pânză, încorporată în GLB."""
    l = 64
    img = bpy.data.images.new(nume, width=l, height=l, alpha=False)
    img.colorspace_settings.name = "sRGB"
    aleator = random.Random(sămânță)
    pete = [(aleator.uniform(0, l), aleator.uniform(0, l), aleator.uniform(3, 9)) for _ in range(7)]
    pixeli = []
    for y in range(l):
        for x in range(l):
            if fel == "pâslă":
                relief = aleator.uniform(-.09, .09) + .04 * sin(tau * (x + 2 * y) / 21)
            elif fel == "piele":
                relief = .05 * sin(tau * x / 32 + 1.7 * sin(tau * y / 64)) + aleator.uniform(-.035, .035)
                for px, py, r in pete:
                    d = sqrt((x - px) ** 2 + (y - py) ** 2)
                    if d < r:
                        relief -= .13 * (1 - d / r)
            else:
                urzeală = cos(tau * x / 4) if (x // 4 + y // 4) % 2 else cos(tau * y / 4)
                relief = .10 * urzeală + aleator.uniform(-.03, .03) - .10 * (y / l)
            pixeli.extend((*[max(0, min(1, c * (1 + relief))) for c in culoare], 1))
    img.pixels.foreach_set([v if i % 4 == 3 else (1.055 * v ** (1 / 2.4) - .055) for i, v in enumerate(pixeli)])
    img.pack()
    return img


def coord(p):
    x, y, z = p
    return (x, -z, y)


def suprafață(nume, puncte, fețe, mat, uv=None, grosime=0.0):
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
        față.use_smooth = True
    if grosime:
        mod = obj.modifiers.new("Grosime", "SOLIDIFY")
        mod.thickness = grosime
        mod.offset = 1
    return obj


def grilă(nume, func, mat, linii, coloane, grosime=0.0, închis=False, urzeală=(3, 3)):
    puncte, uv = [], []
    for i in range(linii + 1):
        for j in range(coloane + (0 if închis else 1)):
            u, v = j / coloane, i / linii
            puncte.append(func(u, v))
            uv.append((u * urzeală[0], v * urzeală[1]))
    lățime = coloane + (0 if închis else 1)
    fețe = []
    for i in range(linii):
        for j in range(coloane if închis else coloane):
            a = i * lățime + j
            b = i * lățime + (j + 1) % lățime
            fețe.append((a, b, b + lățime, a + lățime))
    return suprafață(nume, puncte, fețe, mat, uv, grosime)


def fir(nume, puncte, rază, mat, închis=False):
    curbă = bpy.data.curves.new(nume, "CURVE")
    curbă.dimensions = "3D"
    curbă.bevel_depth = rază
    curbă.bevel_resolution = 1
    curbă.use_fill_caps = not închis
    traseu = curbă.splines.new("POLY")
    traseu.points.add(len(puncte) - 1)
    traseu.use_cyclic_u = închis
    for dest, p in zip(traseu.points, puncte):
        dest.co = (*coord(p), 1)
    obj = bpy.data.objects.new(nume, curbă)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def volum(nume, centru, raze, mat, segmente=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segmente, ring_count=8, location=coord(centru))
    obj = bpy.context.object
    obj.name = nume
    obj.scale = (raze[0], raze[2], raze[1])
    obj.data.materials.append(mat)
    for față in obj.data.polygons:
        față.use_smooth = True
    return obj


# ---------------------------------------------------------------- scufia
# Scufie de pâslă trasă jos pe ceafă, cu marginea răsucită și o apărătoare
# de piele pentru ceafă. Partea dinspre vatră (dreapta, +X) e pârlită.

def margine_scufie(θ):
    """Linia de jos a scufiei: sus pe frunte, coborâtă pe ceafă."""
    y = .184 + .034 * cos(θ)
    rx, rz = .159, .1535 - .0125 * cos(θ)
    return y, rx, rz


def scufie():
    pâslă = material("Pasla scufiei", "3f3833", .97, "pâslă", 31)
    răsucită = material("Margine rasucita", "4d433b", .95, "pâslă", 32)
    pârlit = material("Pasla parlita", "1f1a17", .99, "pâslă", 33)
    piele = material("Piele de ceafa", "5b4030", .82, "piele", 34)
    păr = material("Par castaniu", "513b32", .8)
    cărunt = material("Fire carunte", "6f665d", .85)
    obiecte = []
    vârf = .302

    def dom(u, v):
        # Pâsla moale se lasă pe ceafă: creștetul alunecă înapoi.
        θ = tau * u
        y0, rx, rz = margine_scufie(θ)
        ridicare = sin(v * pi / 2)
        s = cos(v * pi / 2) ** .55
        lăsare = .014 * (1 - cos(θ)) * ridicare ** 2
        y = y0 + (vârf - y0) * ridicare - lăsare
        umflare = 1 + .022 * sin(3 * θ + 1.1) * s * ridicare + .008 * sin(7 * θ) * s
        return (rx * sin(θ) * s * umflare, y,
                -.012 + rz * cos(θ) * s * umflare - .024 * ridicare ** 2)

    obiecte.append(grilă("Scufie", dom, pâslă, 9, 36, .004, True, (4, 2)))
    margine = []
    for k in range(48):
        θ = tau * k / 48
        y0, rx, rz = margine_scufie(θ)
        margine.append((1.03 * rx * sin(θ), y0 + .005, -.012 + 1.03 * rz * cos(θ)))
    obiecte.append(fir("Margine", margine, .0078, răsucită, True))
    # Petele pârlite de pe marginea dinspre vatră.
    for i, (θ, r) in enumerate(((.95, .010), (1.15, .013), (1.38, .008))):
        y0, rx, rz = margine_scufie(θ)
        obiecte.append(volum(f"Parlitura{i}", (1.05 * rx * sin(θ), y0 + .012, -.012 + 1.05 * rz * cos(θ)),
                             (r * .8, r * .55, r * .5), pârlit, 8))
    # Apărătoarea de ceafă: piele tăiată în două limbi, prinsă sub margine.
    def ceafă(u, v):
        θ = pi * (.62 + .76 * u)
        y0, rx, rz = margine_scufie(θ)
        jos = .070 + .014 * cos(tau * u) ** 2
        y = y0 + .004 - (y0 - jos) * v
        evazare = 1.015 + .05 * v
        return (rx * sin(θ) * evazare, y, -.012 + rz * cos(θ) * evazare)
    obiecte.append(grilă("Aparatoare", ceafă, piele, 5, 16, .003, False, (2, 2)))
    cusătură = [ceafă(u / 16, .12) for u in range(17)]
    obiecte.append(fir("Cusatura ceafa", [(x * 1.02, y, z * 1.02) for x, y, z in cusătură], .0018, cărunt))
    # Tâmple: fire cărunte în părul scurt ieșit de sub margine.
    for semn in (-1, 1):
        for k in range(2):
            obiecte.append(fir(f"Fir carunt{semn}{k}", [(semn * .1515, .180, .044 - .015 * k),
                                                        (semn * .1525, .160, .049 - .015 * k),
                                                        (semn * .1505, .142, .046 - .015 * k)], .0010, cărunt))
    return obiecte


# ---------------------------------------------------------------- mânecarul
# Mânecar de piele pe antebrațul cleștelui, deschis pe interior și legat cu
# curea. Dunga arsă e locul unde a sărit falca strânsă prea tare.

def manecar():
    piele = material("Piele de manecar", "5e4130", .8, "piele", 41)
    tocit = material("Piele tocita", "7d5c43", .78, "piele", 42)
    ars = material("Dunga arsa", "1a1411", .97)
    curea = material("Curea de legat", "3a2a20", .85)
    ață = material("Ata cerata", "a89474", .7)
    obiecte = []
    sus, jos = -.090, -.262
    deschidere = .13  # fracție din cerc lăsată pe interior (-X)

    def tub(u, v, extra=0.0):
        θ = -pi / 2 + tau * (deschidere / 2 + (1 - deschidere) * u)
        y = sus + (jos - sus) * v
        rx = .1015 - .002 * v + extra
        rz = .1015 - .002 * v + extra
        bombat = 1 + .008 * sin(pi * v)
        return (rx * cos(θ) * bombat, y, .004 + rz * sin(θ) * bombat)

    obiecte.append(grilă("Manecar", tub, piele, 8, 30, .0035, False, (3, 2)))
    for nume, v in (("Tiv sus", 0.0), ("Tiv jos", 1.0)):
        obiecte.append(fir(nume, [tub(u / 30, v, .002) for u in range(31)], .0042, tocit))
    # Legătura pe interior, în zigzag.
    găuri = []
    for k in range(5):
        v = .1 + .2 * k
        găuri.append((tub(0, v, .003), tub(1, v, .003)))
    zigzag = []
    for k, (a, b) in enumerate(găuri):
        zigzag.extend((a, b) if k % 2 == 0 else (b, a))
    obiecte.append(fir("Curea", zigzag, .0023, curea))
    # Dunga arsă: pe dosul antebrațului (+Z), pieziș, cu margine tocită.
    dungă = [tub(.50 + .17 * t, .28 + .42 * t, .0045) for t in [i / 10 for i in range(11)]]
    obiecte.append(fir("Dunga arsa", dungă, .0050, ars))
    obiecte.append(fir("Margine tocita", [(x * 1.01, y + .006, z * 1.01) for x, y, z in dungă], .0018, tocit))
    # Trei găuri de stropi, mai jos spre încheietură.
    for i, (u, v, r) in enumerate(((.38, .72, .0065), (.43, .84, .0045), (.31, .80, .0040))):
        obiecte.append(volum(f"Strop{i}", tub(u, v, .0032), (r, r, r * .45), ars, 8))
    # Petec pătrat cusut pe exterior, peste o arsură veche.
    def petec(u, v):
        return tub(.66 + .11 * u, .12 + .26 * v, .0048)
    obiecte.append(grilă("Petec", petec, tocit, 3, 4, .002, False, (1, 1)))
    margine = [petec(u, 0) for u in (0, .5, 1)] + [petec(1, v) for v in (.5, 1)] + \
              [petec(u, 1) for u in (.5, 0)] + [petec(0, .5)]
    for k in range(len(margine) - 1):
        a, b = margine[k], margine[k + 1]
        for t in (.25, .75):
            m = tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
            obiecte.append(fir(f"Impunsatura{k}{t}", [tuple(c * 1.03 for c in m), tuple(c * .995 for c in m)], .0016, ață))
    return obiecte


# ---------------------------------------------------------------- cârpa
# Cârpă de cânepă udată, vârâtă sub brâu în stânga: cu ea apucă mânerele.

def carpa():
    ud = material("Canepa uda", "6f685b", .93, "pânză", 51)
    uscat = material("Canepa zvantata", "a29884", .95, "pânză", 52)
    obiecte = []
    φ = -.92  # unghi pe brâu, dinspre față spre stânga (-X)
    nx, nz = sin(φ), cos(φ)
    tx, tz = cos(φ), -sin(φ)

    def punct(lat, y, ieșire):
        rx, rz = .244, .174
        return (rx * nx + ieșire * nx + lat * tx, y, rz * nz + ieșire * nz + lat * tz)

    def atârnat(u, v):
        lat = (u - .5) * (.112 + .030 * v)
        y = .118 - .27 * v
        cută = .008 * sin(tau * (u * 2.5 + v * .8)) + .012 * v * sin(pi * u)
        ieșire = .010 + .040 * v ** 1.3 + cută
        return punct(lat, y, ieșire)

    obiecte.append(grilă("Carpa atarnata", atârnat, ud, 10, 8, .0025, False, (2, 3)))

    def îndoit(u, v):
        lat = (u - .5) * .116
        y = .142 - .050 * v
        return punct(lat, y, .016 + .004 * v + .003 * sin(tau * u))
    obiecte.append(grilă("Faldul peste brau", îndoit, uscat, 3, 8, .0025, False, (2, 1)))
    # Ciucuri scămoșați la colțul de jos.
    aleator = random.Random(53)
    for k in range(7):
        u = .08 + .84 * k / 6
        a = atârnat(u, 1)
        lung = aleator.uniform(.012, .026)
        b = punct((u - .5) * .142 + aleator.uniform(-.004, .004), a[1] - lung, .052 + aleator.uniform(0, .006))
        obiecte.append(fir(f"Ciucur{k}", [a, b], .0017, uscat))
    return obiecte


def exportă(nume, obiecte):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in obiecte:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = obiecte[0]
    bpy.ops.export_scene.gltf(filepath=str(DESTINAȚIE / nume), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_materials="EXPORT",
                              export_animations=False, export_skins=False, export_cameras=False,
                              export_lights=False)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    exportă("scufie.glb", scufie())
    exportă("manecar.glb", manecar())
    exportă("carpa.glb", carpa())


main()
