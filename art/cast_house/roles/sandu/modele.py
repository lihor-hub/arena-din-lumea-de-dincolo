"""Modelele lui Sandu, păzitorul convoiului. Python din Blender 4.5 cu bpy.

Rulare: python modele.py RIGLE.json
RIGLE.json vine din rigla.gd, rulat într-o copie asamblată fără pachet. Conține
triunghiurile actorului canonic în spațiul fiecărei articulații și servește
numai la potrivirea pe suprafață. Coordonatele de mai jos sunt în metri, în
spațiul Godot al articulației (Y în sus, fața spre +Z); la creare se trec în
Blender ca (x, -z, y) și se exportă glTF cu +Y Up.
"""
import json
import sys
from math import atan2, cos, pi, radians, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DEST = Path(__file__).resolve().parent


def lin(cod):
    def canal(c):
        c = int(c, 16) / 255
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return tuple(canal(cod[i:i + 2]) for i in (0, 2, 4)) + (1.0,)


def amestec(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def material(nume, cod, rugozitate=.88, metal=0.0, tonuri=False):
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = lin(cod)
    mat.use_nodes = True
    noduri = mat.node_tree.nodes
    pbr = noduri.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = lin(cod)
    pbr.inputs["Roughness"].default_value = rugozitate
    pbr.inputs["Metallic"].default_value = metal
    if tonuri:
        nod = noduri.new("ShaderNodeVertexColor")
        nod.layer_name = "Ton"
        mat.node_tree.links.new(nod.outputs["Color"], pbr.inputs["Base Color"])
    return mat


def plasă(nume, puncte, fețe, mat, tonuri=None, neted=True):
    date = bpy.data.meshes.new(nume)
    date.from_pydata([(p[0], -p[2], p[1]) for p in puncte], [], fețe)
    date.update()
    obiect = bpy.data.objects.new(nume, date)
    bpy.context.collection.objects.link(obiect)
    date.materials.append(mat)
    if tonuri:
        atribut = date.color_attributes.new(name="Ton", type="FLOAT_COLOR", domain="POINT")
        date.color_attributes.active_color = atribut
        date.color_attributes.render_color_index = 0
        for element, ton in zip(atribut.data, tonuri):
            element.color = ton
    for poligon in date.polygons:
        poligon.use_smooth = neted
    return obiect


def grilă(nume, rânduri, mat, tonuri=None, închis=False, afară=None, gros=0.0, neted=True):
    """Rânduri de puncte. `afară(p)` dă direcția spre exterior pentru orientarea fețelor.
    `gros` adaugă un spate întors, pentru pânză văzută din ambele părți."""
    lat = len(rânduri[0])
    puncte = [Vector(p) for rând in rânduri for p in rând]
    fețe = []
    for r in range(len(rânduri) - 1):
        for c in range(lat if închis else lat - 1):
            a = r * lat + c
            b = r * lat + (c + 1) % lat
            fețe.append([a, b, b + lat, a + lat])
    if afară:
        a, b, c, _ = fețe[len(fețe) // 2]
        normală = (puncte[b] - puncte[a]).cross(puncte[c] - puncte[a])
        if normală.dot(Vector(afară(puncte[a]))) < 0:
            fețe = [f[::-1] for f in fețe]
    tonuri = list(tonuri) if tonuri else None
    if gros:
        n = len(puncte)
        spate = []
        for i, p in enumerate(puncte):
            spate.append(p - Vector(afară(p)).normalized() * gros)
        puncte += spate
        fețe += [[i + n for i in f[::-1]] for f in fețe]
        if tonuri:
            tonuri += [amestec(t, (0, 0, 0, 1), .25) for t in tonuri]
    return plasă(nume, puncte, fețe, mat, tonuri, neted)


def traseu_neted(puncte, densitate=4):
    p = [Vector(v) for v in puncte]
    for i, (b, c) in enumerate(zip(p, p[1:])):
        a = p[max(0, i - 1)]
        d = p[min(i + 2, len(p) - 1)]
        for pas in range(densitate):
            t = pas / densitate
            yield .5 * (2*b + (c-a)*t + (2*a - 5*b + 4*c - d)*t*t + (d - a + 3*(b - c))*t*t*t)
    yield p[-1]


def tub(nume, traseu, rază, mat, laturi=7, plat=1.0, densitate=4, ghid=(0, 1, 0), capete=True):
    centre = list(traseu_neted(traseu, densitate)) if densitate > 1 else [Vector(v) for v in traseu]
    puncte = []
    for i, centru in enumerate(centre):
        tangentă = (centre[min(i + 1, len(centre) - 1)] - centre[max(0, i - 1)]).normalized()
        g = Vector(ghid)
        if abs(g.normalized().dot(tangentă)) > .92:
            g = Vector((1, 0, 0)) if abs(tangentă.x) < .9 else Vector((0, 0, 1))
        n = g.cross(tangentă).normalized()
        l = tangentă.cross(n)
        r = rază(i / max(1, len(centre) - 1)) if callable(rază) else rază
        for j in range(laturi):
            t = tau * j / laturi
            puncte.append(centru + r * (cos(t) * n + plat * sin(t) * l))
    fețe = []
    for i in range(len(centre) - 1):
        for j in range(laturi):
            a, b = i * laturi + j, i * laturi + (j + 1) % laturi
            fețe.append((a, b, b + laturi, a + laturi))
    if capete:
        fețe += [tuple(reversed(range(laturi))), tuple(range(len(puncte) - laturi, len(puncte)))]
    return plasă(nume, puncte, fețe, mat)


def inel(nume, centru, axă, rază, grosime, mat, laturi=6, segmente=20):
    axă = Vector(axă).normalized()
    a = axă.orthogonal().normalized()
    b = axă.cross(a)
    c = Vector(centru)
    traseu = [c + rază * (cos(tau * i / segmente) * a + sin(tau * i / segmente) * b)
              for i in range(segmente)]
    puncte, fețe = [], []
    for i, p in enumerate(traseu):
        radial = (p - c).normalized()
        for j in range(laturi):
            t = tau * j / laturi
            puncte.append(p + grosime * (cos(t) * radial + sin(t) * axă))
    for i in range(segmente):
        for j in range(laturi):
            k, m = i * laturi + j, i * laturi + (j + 1) % laturi
            n = ((i + 1) % segmente) * laturi
            fețe.append((k, m, n + (j + 1) % laturi, n + j))
    return plasă(nume, puncte, fețe, mat)


def exportă(nume):
    obiecte = list(bpy.context.collection.objects)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obiecte:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obiecte[0]
    bpy.ops.object.join()
    obiecte[0].name = Path(nume).stem
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / nume), export_format="GLB",
        export_animations=False, export_skins=False, export_yup=True,
        export_attributes=False, export_cameras=False, export_lights=False,
        export_vertex_color="MATERIAL", export_morph=False,
    )
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.data.orphans_purge(do_recursive=True)


class Rigle:
    def __init__(self, cale):
        self.date = json.loads(Path(cale).read_text(encoding="utf-8"))

    def puncte(self, priză, nume):
        for cheie, t in self.date[priză].items():
            if cheie.split("#")[0] in nume:
                for i in range(0, len(t), 3):
                    yield Vector(t[i:i + 3])

    def arbore(self, priză, nume):
        p = list(self.puncte(priză, nume))
        return BVHTree.FromPolygons(p, [(i, i + 1, i + 2) for i in range(0, len(p), 3)],
                                    all_triangles=True)


def pe_orizontală(arbore, y, az, adaos, rază=.7):
    """Punctul exterior al suprafeței la înălțimea y și azimutul az (de la +Z spre +X)."""
    radial = Vector((sin(az), 0, cos(az)))
    loc, normală, _, dist = arbore.ray_cast(Vector((0, y, 0)) + radial * rază, -radial, rază)
    if loc is None:
        return None
    return loc + radial * adaos


def netezit(traseu, arbore, treceri, distanță):
    """Netezește un traseu și îl ține la distanță de suprafață."""
    p = [Vector(v) for v in traseu]
    for _ in range(treceri):
        p = [p[0]] + [.25 * p[i - 1] + .5 * p[i] + .25 * p[i + 1] for i in range(1, len(p) - 1)] + [p[-1]]
        for i, v in enumerate(p):
            loc, normală, _, d = arbore.find_nearest(v)
            if loc is not None and d < distanță:
                dir = (v - loc).normalized() if d > 1e-6 else normală
                p[i] = loc + dir * distanță
    return p


# ---------------------------------------------------------------- cap

def cap(rigle):
    față = rigle.arbore("head", {"SculptedHead"})
    tot = rigle.arbore("head", {"SculptedHead", "Beard", "@MeshInstance3D@467"})
    cârpă = material("Cârpă de semnal, roșu spălat", "9a4f37", .93, tonuri=True)
    tiv = material("Tiv destrămat", "7d3c2b", .95)
    sfoară = material("Șnur de cânepă", "b9a47c", .9)
    semn = material("Cicatrice veche pe pomete", "b27c64", .7)

    roșu = lin("a85a3e")
    spălat = lin("bd7a58")
    umbrit = lin("74392a")

    # Fâșia înnodată în jurul calotei acoperă banda de negustor.
    rânduri, tonuri = [], []
    for r in range(5):
        v = r / 4
        rând = []
        for c in range(72):
            a = tau * c / 72
            cută = .0016 * sin(7 * a + 1.3) + .0011 * sin(13 * a)
            y = .2285 + .0365 * v + .0022 * sin(5 * a + 2 * v)
            rază = .1045 + cută + .0012 * sin(pi * v)
            rând.append((sin(a) * rază * 1.0, y, cos(a) * rază))
            tonuri.append(amestec(umbrit, spălat, .45 + .35 * sin(5 * a) * sin(pi * v) + .2 * cos(11 * a)))
        rânduri.append(rând)
    grilă("Fâșie în jurul calotei", rânduri, cârpă, tonuri, închis=True,
          afară=lambda p: (p.x, 0, p.z))
    for y in (.2285, .2655):
        tub("Margine răsucită", [(sin(tau * i / 48) * .1055, y + .0015 * sin(5 * tau * i / 48),
                                  cos(tau * i / 48) * .1055) for i in range(49)], .0018, tiv, 5, densitate=1)

    # Nodul și colțul vârât sub fâșie, ridicat în fața penei din rig.
    az0 = radians(72)
    nod = Vector((sin(az0) * .114, .247, cos(az0) * .114))
    rânduri = []
    for r in range(9):
        v = r / 8
        rând = []
        for c in range(13):
            u = c / 12
            a = tau * u
            rând.append(nod + Vector((sin(a) * cos(pi * (v - .5)) * .019,
                                      sin(pi * (v - .5)) * .016 + .002 * sin(3 * a),
                                      cos(a) * cos(pi * (v - .5)) * .015)))
        rânduri.append(rând)
    grilă("Nodul cârpei", rânduri, cârpă, [amestec(umbrit, roșu, .55 + .3 * sin(i)) for i in range(9 * 13)],
          închis=True, afară=lambda p: p - nod)
    rânduri, tonuri = [], []
    for r in range(10):
        v = r / 9
        rând = []
        for c in range(19):
            u = c / 18
            az = radians(27 + 106 * u + 4 * v * v)
            sus = .349 + .012 * sin(pi * u) + .004 * sin(17 * u)
            y = .244 + (sus - .244) * v
            rază = .1215 + .005 * v + .010 * v * v + .0024 * sin(15 * u + 3 * v) - (.0185 + .012 * v * v) * (u ** 5 + (1 - u) ** 4)
            rând.append((sin(az) * rază, y, cos(az) * rază))
            tonuri.append(amestec(umbrit, spălat, .35 + .5 * v * (1 - u * .4) + .12 * sin(7 * u)))
        rânduri.append(rând)
    grilă("Colțul cârpei, vârât sub nod", rânduri, cârpă, tonuri,
          afară=lambda p: (p.x, 0, p.z), gros=.0016)
    # Coada liberă cade peste bor și trece de marginea lui.
    traseu = [nod + Vector((.01, -.008, .004)), (sin(az0 + .25) * .15, .2365, cos(az0 + .25) * .15),
              (sin(az0 + .35) * .2, .2355, cos(az0 + .35) * .2), (sin(az0 + .4) * .226, .222, cos(az0 + .4) * .226),
              (sin(az0 + .43) * .231, .186, cos(az0 + .43) * .231)]
    centre = list(traseu_neted(traseu, 5))
    rânduri, tonuri = [], []
    for i, p in enumerate(centre):
        t = i / (len(centre) - 1)
        lățime = .016 - .006 * t
        tangentă = (centre[min(i + 1, len(centre) - 1)] - centre[max(0, i - 1)]).normalized()
        lat = tangentă.cross(Vector((0, 1, 0)) if t < .6 else Vector((sin(az0 + .4), 0, cos(az0 + .4)))).normalized()
        rânduri.append([p + lat * lățime * s for s in (-1, -.3, .3, 1)])
        tonuri += [amestec(umbrit, roșu, .5 + .4 * sin(9 * t + s)) for s in range(4)]
    grilă("Coada cârpei peste bor", rânduri, cârpă, tonuri,
          afară=lambda p: (0, 1, 0) if p.y > .228 else (p.x, 0, p.z), gros=.0014)
    for i in range(4):
        u = -.75 + i * .5
        capăt = Vector(centre[-1]) + Vector((cos(az0 + .43) * .01 * u, -.004 * (i % 2), -sin(az0 + .43) * .01 * u))
        tub("Fir destrămat", [capăt + Vector((0, .003, 0)), capăt + Vector((.002 * u, -.009 - .003 * (i % 2), 0))],
            .0009, tiv, 4, densitate=1)

    # Șnurul de sub bărbie ține pălăria când urcă pe car.
    for semnul in (-1, 1):
        traseu = [Vector((semnul * .128, .2125, -.004))]
        for i in range(12):
            t = i / 11
            y = .195 - .185 * t
            az = semnul * radians(86 - 22 * t)
            p = pe_orizontală(tot, y, az, .0035)
            if p:
                traseu.append(p)
        for i in range(1, 8):
            t = i / 7
            x = semnul * .098 * (1 - t) ** .85
            z = .012 + .034 * t
            loc, _, _, _ = față.ray_cast(Vector((x, -.25, z)), Vector((0, 1, 0)), .3)
            if loc:
                traseu.append(loc - Vector((0, .0035, 0)))
        traseu.append(Vector((0, traseu[-1].y - .001, .047)))
        traseu = netezit(traseu, tot, 3, .0032)
        tub("Șnur sub bărbie", traseu, .0021, sfoară, 6, densitate=3)
    nod_bărbie = Vector((0, -.052, .047))
    loc, _, _, _ = față.ray_cast(Vector((0, -.25, .047)), Vector((0, 1, 0)), .3)
    if loc:
        nod_bărbie = loc - Vector((0, .006, 0))
    inel("Nodul șnurului", nod_bărbie, (0, 0, 1), .0035, .0024, sfoară, 6, 12)
    for semnul in (-1, 1):
        tub("Capăt de șnur", [nod_bărbie, nod_bărbie + Vector((semnul * .006, -.016, .004)),
                              nod_bărbie + Vector((semnul * .008, -.026, .002))], .0015, sfoară, 5, densitate=2)

    # Cicatricea de la o curea ruptă: dungă palidă pe pometele stâng, departe de pleoapă.
    traseu = []
    for i in range(10):
        t = i / 9
        x, y = .067 + .027 * t, .089 - .036 * t
        loc, normală, _, _ = față.ray_cast(Vector((x, y, .35)), Vector((0, 0, -1)), .4)
        if loc:
            traseu.append(loc + normală * .0007)
    tub("Cicatrice pe pomete", traseu, lambda t: .0009 + .0009 * sin(pi * t), semn, 5, plat=.45,
        densitate=2, ghid=(0, 0, 1))
    exportă("palarie-si-snur.glb")


# ---------------------------------------------------------------- haină

def haină(rigle):
    haina = rigle.arbore("torso", {"FittedTunic"})
    mantie = rigle.arbore("torso", {"DrapedMantle"})
    mâl = material("Mâl uscat pe tiv", "4a4333", .97, tonuri=True)
    fantă = material("Umbra fantei", "333b34", .95)
    margine = material("Margine de postav", "4b5849", .9)
    piele = material("Piele unsă de frână", "6b4a33", .7, tonuri=True)
    ață = material("Ață de cânepă", "b39d74", .9)
    curea = material("Curea de piele", "5e412d", .72)
    buzunar = material("Petic de buzunar", "48543f", .92, tonuri=True)
    lemn = material("Pană de fag", "9c7a52", .8, tonuri=True)
    funie = material("Funie de tei", "9c8862", .95)
    funie2 = material("Funie de tei, umbrită", "857350", .95)

    def tiv(az):
        jos = None
        y = -.30
        while y > -.6 and pe_orizontală(haina, y, az, 0):
            jos = y
            y -= .004
        return jos

    # Mâl la tiv, pe laturi, unde nu-l acoperă mantia.
    for a0, a1 in ((radians(56), radians(128)), (radians(-128), radians(-56))):
        coloane = 30
        hem = [tiv(a0 + (a1 - a0) * c / (coloane - 1)) for c in range(coloane)]
        rânduri, tonuri = [], []
        for r in range(7):
            v = r / 6
            rând = []
            for c in range(coloane):
                az = a0 + (a1 - a0) * c / (coloane - 1)
                sus = .026 + .011 * sin(5.1 * az) + .007 * sin(13 * az + 1)
                y = hem[c] + .003 + sus * v
                p = pe_orizontală(haina, y, az, .0022) or pe_orizontală(haina, hem[c] + .004, az, .0022)
                rând.append(p)
                tonuri.append(amestec(lin("6b604a"), lin("958767"), .2 + .6 * v + .15 * sin(17 * az + 4 * v)))
            rânduri.append(rând)
        grilă("Mâl de luncă la tiv", rânduri, mâl, tonuri, afară=lambda p: (p.x, 0, p.z))

    # Fante laterale pentru urcatul pe car, cu clin de piele la capăt.
    for semnul in (-1, 1):
        az = semnul * pi / 2
        tangentă = Vector((cos(az), 0, -sin(az)))
        jos = tiv(az) + .004
        sus = -.215
        rânduri = []
        for i in range(10):
            y = jos + (sus - jos) * i / 9
            c = pe_orizontală(haina, y, az, .0034)
            rânduri.append([c - tangentă * .0028, c + tangentă * .0028])
        grilă("Fanta din clin", rânduri, fantă, afară=lambda p: (p.x, 0, p.z))
        tub("Foaia petrecută peste fantă", [pe_orizontală(haina, jos + (sus - jos) * i / 6, az, .0042)
                                           + tangentă * .0068 for i in range(7)], .0034, margine, 6, densitate=2)
        # Opritoare rotundă de piele la capătul fantei, cusută în cerc.
        def pt(x, y, adaos):
            return pe_orizontală(haina, sus + .004 + .017 * y, az + x * .015 / .21, adaos)
        rânduri, tonuri = [], []
        for r in range(9):
            v = r / 8 * 2 - 1
            rând = []
            for c in range(9):
                u = c / 8 * 2 - 1
                x = u * sqrt(max(0, 1 - v * v / 2))
                y = v * sqrt(max(0, 1 - u * u / 2))
                rând.append(pt(x, y, .0045 + .0012 * (1 - x * x) * (1 - y * y)))
                tonuri.append(amestec(lin("5a3c28"), lin("8b6544"), .3 + .5 * (1 - x * x) * (1 - y * y)))
            rânduri.append(rând)
        grilă("Opritoare de piele la capătul fantei", rânduri, piele, tonuri, afară=lambda p: (p.x, 0, p.z))
        for k in range(10):
            a = tau * (k + .5) / 10
            tub("Împunsătură", [pt(cos(a) * .78, sin(a) * .78, .0062), pt(cos(a + .25) * .78, sin(a + .25) * .78, .0062)],
                .0008, ață, 4, densitate=1)

    # Buzunar la îndemâna mâinii libere, cu pana de sub roată.
    azb = radians(-70)
    def pb(u, v, adaos=0.0):
        y = -.128 - .145 * v
        az = azb + (u - .5) * .095 / .19
        umflat = .0035 + .006 * sin(pi * u) * (1 - v) ** .6 + adaos
        return pe_orizontală(haina, y, az, umflat)
    rânduri, tonuri = [], []
    for r in range(13):
        v = r / 12
        rând = []
        for c in range(11):
            u = c / 10
            rând.append(pb(u, v))
            tonuri.append(amestec(lin("5b6753"), lin("78846b"), .45 + .25 * sin(3 * r) * cos(2 * c) + .2 * (1 - v)))
        rânduri.append(rând)
    grilă("Buzunar petic", rânduri, buzunar, tonuri, afară=lambda p: (p.x, 0, p.z))
    tub("Gura buzunarului, tivită cu piele", [pb(c / 10, 0, .0012) for c in range(11)], .0033, curea, 6, densitate=2)
    for u in (0, 1):
        tub("Latura buzunarului", [pb(u, r / 8, .0006) for r in range(9)], .0021, margine, 5, densitate=2)
    tub("Fundul buzunarului", [pb(c / 10, 1, .0006) for c in range(11)], .0021, margine, 5, densitate=2)
    for k in range(9):
        for u in (.07, .93):
            tub("Împunsătură la buzunar", [pb(u, .06 + k * .105, .0018), pb(u + (.03 if u < .5 else -.03), .1 + k * .105, .0018)],
                .0008, ață, 4, densitate=1)
    # Pana: capătul gros, bătut, iese deasupra gurii.
    radial = Vector((sin(azb + .08), 0, cos(azb + .08)))
    tang = Vector((cos(azb + .08), 0, -sin(azb + .08)))
    baza = pb(.56, .0, .0)
    colțuri, tonuri = [], []
    for nivel, y, gros, lat in ((0, -.150, .007, .015), (1, -.128, .011, .016), (2, -.079, .019, .017), (3, -.073, .017, .0155)):
        centru = Vector((baza.x, y, baza.z)) + radial * (.0005 + gros * .5) + tang * (.004 * nivel)
        for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            colțuri.append(centru + tang * lat * s + radial * gros * .5 * t)
            tonuri.append(lin("5d4630") if nivel == 3 else amestec(lin("8a6a45"), lin("b18d5e"), .3 + .2 * s + .15 * t))
    fețe = []
    for n in range(3):
        for k in range(4):
            a, b = n * 4 + k, n * 4 + (k + 1) % 4
            fețe.append((a, b, b + 4, a + 4))
    fețe += [(3, 2, 1, 0), (12, 13, 14, 15)]
    plasă("Pană de fag pentru roată", colțuri, fețe, lemn, tonuri, neted=False)

    # Colac de funie atârnat de brâu pe șoldul dinspre cârlig.
    azc = radians(103)
    radialc = Vector((sin(azc), 0, cos(azc)))
    tangc = Vector((cos(azc), 0, -sin(azc)))
    sus = Vector((0, 1, 0))
    rc = .064
    yc = -.115
    def în_afară(centru, raza_funiei):
        departe = 0.0
        for i in range(24):
            a = tau * i / 24
            p = centru + rc * (cos(a) * tangc + sin(a) * sus)
            plan = Vector((p.x, 0, p.z))
            azp = atan2(p.x, p.z)
            s = pe_orizontală(haina, p.y, azp, 0)
            if s:
                lipsă = Vector((s.x, 0, s.z)).length + raza_funiei + .003 - plan.length
                departe = max(departe, lipsă)
        return departe
    centru = pe_orizontală(haina, yc, azc, 0) + radialc * .012
    centru += radialc * în_afară(centru, .009)
    for k in range(4):
        c = centru + radialc * (.0075 * k) + sus * (.002 * k)
        traseu = [c + (rc + .003 * sin(k * 1.7)) * (cos(a) * tangc + sin(a) * sus)
                  for a in [tau * i / 28 for i in range(29)]]
        tub("Tură de funie", traseu, .0085, funie if k % 2 == 0 else funie2, 7, densitate=1)
    # Legătura de sus, prin care trece cureaua de la brâu.
    vârf = centru + sus * rc + radialc * .011
    for k in range(3):
        inel("Legătură peste colac", vârf + tangc * (.010 * (k - 1)), tangc, .021, .0028, funie2, 5, 16)
    brâu = pe_orizontală(haina, .055, azc, .006)
    tub("Gaica de piele de la brâu", [brâu + sus * .02, brâu, vârf + sus * .006, vârf - sus * .012],
        .0045, curea, 6, plat=.45, densitate=3, ghid=tuple(radialc))
    # Capătul liber al funiei, cu nod la vârf.
    jos = centru - sus * rc + radialc * .02
    capăt = [jos, jos + Vector((0, -.03, 0)) + tangc * .012, jos + Vector((0, -.075, 0)) + tangc * .008 + radialc * .004,
             jos + Vector((0, -.11, 0)) + tangc * .016 + radialc * .006]
    tub("Capătul funiei", capăt, .0078, funie, 7, densitate=3)
    inel("Nodul capătului", Vector(capăt[-1]) + Vector((0, .006, 0)), (0, 1, 0), .009, .0042, funie2, 6, 12)

    # Verificare: colacul nu atinge mantia.
    cel_mai_aproape = 9.0
    for i in range(36):
        a = tau * i / 36
        p = centru + rc * (cos(a) * tangc + sin(a) * sus)
        loc, _, _, d = mantie.find_nearest(p)
        if loc:
            cel_mai_aproape = min(cel_mai_aproape, d)
    print("Colac: %.1f mm până la mantie" % (cel_mai_aproape * 1000))
    exportă("haina-de-convoi.glb")


# ---------------------------------------------------------------- cot

def cot(rigle):
    mânecă = rigle.arbore("elbow_l", {"CoatLower", "ElbowCap"})
    piele = material("Piele de cot, roasă de frână", "6a4b36", .66, tonuri=True)
    tiv = material("Margine de piele închisă", "47311f", .75)
    ață = material("Ață de cânepă", "b39d74", .9)
    def pc(x, y, adaos):
        return pe_orizontală(mânecă, -.082 + .046 * y, pi + radians(54) * x, adaos, .3)
    rânduri, tonuri = [], []
    n = 13
    for r in range(n):
        v = r / (n - 1) * 2 - 1
        rând = []
        for c in range(n):
            u = c / (n - 1) * 2 - 1
            x = u * sqrt(max(0, 1 - v * v / 2))
            y = v * sqrt(max(0, 1 - u * u / 2))
            rând.append(pc(x, y, .0022 + .0016 * (1 - x * x) * (1 - y * y)))
            purtat = (1 - min(1, sqrt(x * x + (y + .15) ** 2)))
            tonuri.append(amestec(lin("4e3626"), lin("a37b57"), .25 + .6 * purtat + .08 * sin(9 * x + 5 * y)))
        rânduri.append(rând)
    grilă("Întăritură de piele la cot", rânduri, piele, tonuri, afară=lambda p: (p.x, 0, p.z))
    contur = []
    for i in range(41):
        a = tau * i / 40
        u, v = cos(a), sin(a)
        contur.append(pc(u * .97, v * .97, .0026))
    tub("Margine tivită", contur, .0017, tiv, 5, densitate=1)
    for i in range(22):
        a = tau * (i + .5) / 22
        tub("Împunsătură la cot", [pc(cos(a) * .86, sin(a) * .86, .0036), pc(cos(a + .1) * .8, sin(a + .1) * .8, .0036)],
            .0008, ață, 4, densitate=1)
    exportă("cot-de-frana.glb")


# ---------------------------------------------------------------- cârlig

def cârlig(rigle):
    puncte = list(rigle.puncte("wrist_r", {"Hook"}))
    piele = material("Curea de încheietură", "4a3324", .72)
    sfoară = material("Sfoară cerată", "c1ab7f", .8)
    a = Vector((0, -.061, -.035))
    b = Vector((0, -.094, .106))
    axă = (b - a).normalized()
    def rază_la(t):
        centru = a + axă * t
        r = 0.0
        for p in puncte:
            d = (p - a).dot(axă)
            if abs(d - t) < .005:
                r = max(r, ((p - a) - axă * d).length)
        return r
    lungime = (b - a).length
    for k in range(5):
        t = lungime - .028 + k * .0042
        r = rază_la(t)
        inel("Tură de sfoară pe coadă", a + axă * t, axă, r + .0016, .0017, sfoară, 5, 18)
    # Cureaua trece prin coada cârligului și urcă sub manșetă, de o parte și de alta a mâinii.
    capăt = a - axă * .006 + Vector((0, -.002, 0))
    inel("Nod prin coada cârligului", capăt + Vector((0, 0, -.004)), axă, .006, .0028, piele, 6, 14)
    for semnul in (-1, 1):
        tub("Curea spre încheietură", [capăt + Vector((semnul * .004, 0, -.008)),
                                       Vector((semnul * .008, -.072, -.058)),
                                       Vector((semnul * .013, -.045, -.054)),
                                       Vector((semnul * .016, -.018, -.046)),
                                       Vector((semnul * .016, .006, -.04))],
            .0029, piele, 6, plat=.55, densitate=4, ghid=(0, 0, 1))
    exportă("curea-de-carlig.glb")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rigle = Rigle(sys.argv[-1])
    cap(rigle)
    haină(rigle)
    cot(rigle)
    cârlig(rigle)
