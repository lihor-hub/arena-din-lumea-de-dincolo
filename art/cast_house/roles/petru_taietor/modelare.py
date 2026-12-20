"""Cobelița lui Petru, tăietorul. Sursă originală pentru Python cu bpy, fără fișiere externe.

Urma de la bolnița Târgului: cobelița lăsată jos, întoarsă cu scobitura tocită de umăr
în sus, pânza de cânepă împăturită și legată cu un nod peste scobitură,
un cârlig gol și o singură găleată rămasă în cârligul celălalt.
Rulează: blender --background --python modelare.py (sau Python-ul cu modulul bpy).
"""

from math import cos, exp, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Matrix, Vector

DESTINAȚIE = Path(__file__).resolve().with_name("cobelita.glb")
rng = Random(1696)

# Blender Z în sus; privirea din bolniță vine dinspre -Y (Godot +Z).
# Ofsetul față de ancora court.iana, în coordonate Blender (x, -z_godot, y_godot).
# Locul ales: pe dușumea, de-a lungul tăbliei de la picioarele patului dinspre apus,
# în afara potecii spre ușa din spate, a locului „court.beds” și a locului Vochiței.
# Dușumeaua bolniței din town.glb („Paving”) e la 0,036 m peste cota ancorei.
OFSET = Vector((-2.37, .35, .036))
ROTIRE = .03

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)


def material(nume, hex_rgb, rugozitate=.86, metal=0):
    def liniar(c):
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4

    rezultat = bpy.data.materials.new(nume)
    rezultat.use_nodes = True
    bsdf = rezultat.node_tree.nodes.get("Principled BSDF")
    rgb = [liniar(int(hex_rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rugozitate
    bsdf.inputs["Metallic"].default_value = metal
    return rezultat


tei = material("Tei uscat la aer", "a98a62", .82)
tei_umbră = material("Fibră de tei în crăpătură", "6f5639", .9)
umăr = material("Scobitură lustruită de umăr", "93693f", .38)
muchie = material("Muchie roasă de funie", "c4a57a", .6)
doagă = material("Doage de brad", "8c6a45", .84)
doagă_udă = material("Doage umezite la fund", "5d4630", .55)
cerc = material("Cerc de alun cojit", "6b5233", .8)
apă = material("Apă din fântâna bolniței", "2d3a3c", .12)
cânepă = material("Pânză de cânepă nealbită", "a4977a", .95)
cânepă_dos = material("Dosul pânzei, mai închis", "84795f", .95)
sudoare = material("Dungă de sudoare pe pânză", "6f6449", .9)
ață = material("Ață de cânepă răsucită", "b9a982", .88)
funie = material("Funie de cânepă", "9b8458", .9)
lemn_cârlig = material("Cârlig de corn afumat", "5b4128", .7)


def plasă(nume, vârfuri, fețe, materiale, indici=None, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata(vârfuri, [], fețe)
    mesh.update()
    obiect = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obiect)
    for mat in materiale:
        obiect.data.materials.append(mat)
    for i, polygon in enumerate(obiect.data.polygons):
        polygon.use_smooth = neted
        if indici:
            polygon.material_index = indici[i]
    return obiect


def vergea(nume, de_la, până_la, rază, mat, vârf=None, fețe=8):
    a, b = Vector(de_la), Vector(până_la)
    bpy.ops.mesh.primitive_cone_add(
        vertices=fețe, radius1=rază, radius2=rază if vârf is None else vârf,
        depth=(b - a).length, location=(a + b) / 2,
    )
    obiect = bpy.context.object
    obiect.name = nume
    obiect.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    obiect.data.materials.append(mat)
    for polygon in obiect.data.polygons:
        polygon.use_smooth = True
    return obiect


def șnur(nume, puncte, grosime, mat, rezoluție=2):
    curba = bpy.data.curves.new(nume, "CURVE")
    curba.dimensions = "3D"
    curba.bevel_depth = grosime
    curba.bevel_resolution = rezoluție
    curba.use_fill_caps = True
    spline = curba.splines.new("POLY")
    spline.points.add(len(puncte) - 1)
    for vertex, punct in zip(spline.points, puncte):
        vertex.co = (*punct, 1)
    obiect = bpy.data.objects.new(nume, curba)
    bpy.context.collection.objects.link(obiect)
    obiect.data.materials.append(mat)
    return obiect


def răsucit(nume, puncte, grosime, mat, pas=.011):
    """Funie din două vițe răsucite, ca să se citească fibra la prim-plan."""
    rezultat = []
    lungime = sum((Vector(puncte[i + 1]) - Vector(puncte[i])).length for i in range(len(puncte) - 1))
    dens = []
    for i in range(len(puncte) - 1):
        a, b = Vector(puncte[i]), Vector(puncte[i + 1])
        pași = max(2, int((b - a).length / pas))
        for k in range(pași):
            dens.append(a.lerp(b, k / pași))
    dens.append(Vector(puncte[-1]))
    for viță in range(2):
        cale = []
        for i, p in enumerate(dens):
            înainte = dens[min(i + 1, len(dens) - 1)] - dens[max(i - 1, 0)]
            înainte.normalize()
            lateral = înainte.cross(Vector((0, 0, 1)))
            if lateral.length < .1:
                lateral = înainte.cross(Vector((0, 1, 0)))
            lateral.normalize()
            sus = lateral.cross(înainte)
            u = i * pas / (grosime * 5.5) * tau + viță * pi
            cale.append(p + (lateral * cos(u) + sus * sin(u)) * grosime * .55)
        rezultat.append(șnur(f"{nume} {viță + 1}", cale, grosime * .62, mat, 1))
    return rezultat


# ---------------------------------------------------------------- cobelița
# În spațiul ei: lungimea pe X, „sus” la purtare pe Z, grosimea pe Y.
LUNG = 1.34
SCOBITURĂ = -.12  # Petru o poartă mai mult pe umărul drept, deci tocitura e în afara mijlocului.


def secțiune(t):
    """Lățime, înălțime și arcuire pentru t în [-1, 1]."""
    plin = max(0., 1 - t * t)
    lățime = .042 + .044 * plin ** 1.4
    înălțime = .034 + .022 * plin ** 1.1
    # Gâtul crestăturii pentru funie, apoi butonul capătului.
    for capăt in (-.915, .915):
        lățime *= 1 - .34 * exp(-((t - capăt) / .022) ** 2)
        înălțime *= 1 - .30 * exp(-((t - capăt) / .022) ** 2)
    if abs(t) > .97:
        rotunjire = max(0., 1 - ((abs(t) - .97) / .03) ** 2) ** .5
        lățime *= .35 + .65 * rotunjire
        înălțime *= .35 + .65 * rotunjire
    arc = -.085 * t * t
    return lățime, înălțime, arc


def cobeliță():
    inele, pe_inel = 150, 18
    vârfuri, fețe, indici = [], [], []
    for i in range(inele + 1):
        t = -1 + 2 * i / inele
        lățime, înălțime, arc = secțiune(t)
        x = t * LUNG / 2
        tocit = exp(-((t - SCOBITURĂ) / .20) ** 2)
        for j in range(pe_inel):
            a = tau * j / pe_inel
            y = cos(a) * lățime / 2
            z = sin(a) * înălțime / 2
            jos = max(0., -sin(a))
            # Scobitura umărului: fundul se ridică și se lățește ușor; marginile rămân rotunde.
            z += jos ** 2.2 * tocit * .0085
            y *= 1 + .10 * tocit * jos
            # Fibra de tei: valuri mici în lungul lemnului, mai puțin pe locul lustruit.
            z += (1 - tocit) * .0009 * sin(41 * t + 3 * j) * (1 - jos)
            vârfuri.append((x, y, z + arc))
    for i in range(inele):
        t = -1 + 2 * (i + .5) / inele
        tocit = exp(-((t - SCOBITURĂ) / .20) ** 2)
        for j in range(pe_inel):
            k = (j + 1) % pe_inel
            fețe.append((i * pe_inel + j, i * pe_inel + k, (i + 1) * pe_inel + k, (i + 1) * pe_inel + j))
            a = tau * (j + .5) / pe_inel
            jos = -sin(a)
            if jos > .5 and tocit > .45:
                indici.append(2)
            elif abs(abs(t) - .915) < .03 or abs(t) > .97:
                indici.append(3)
            elif j in (2, 7, 12, 15) and sin(t * (11 + j) + j * 1.7) > .55 and abs(t) < .86:
                # Fibra deschisă a teiului, în dungi lungi, nu în pete.
                indici.append(1)
            else:
                indici.append(0)
    capete = []
    for inel in (0, inele):
        centru = len(vârfuri)
        _, _, arc = secțiune(-1 if inel == 0 else 1)
        vârfuri.append(((-1 if inel == 0 else 1) * LUNG / 2, 0, arc))
        for j in range(pe_inel):
            k = (j + 1) % pe_inel
            a, b = inel * pe_inel + j, inel * pe_inel + k
            capete.append((centru, b, a) if inel == 0 else (centru, a, b))
    fețe += capete
    indici += [3] * len(capete)
    lemn = plasă("Cobelița lui Petru", vârfuri, fețe, [tei, tei_umbră, umăr, muchie], indici)
    # Două crestături de cuțit, făcute de Petru ca semn pentru mijlocul de echilibru.
    semne = []
    for dx in (-.004, .004):
        x = (SCOBITURĂ + .30) * LUNG / 2 + dx
        lățime, înălțime, arc = secțiune((SCOBITURĂ + .30))
        semne.append(vergea("Crestătură de echilibru", (x, lățime * .49, arc - înălțime * .3),
                            (x, lățime * .49, arc + înălțime * .3), .0017, tei_umbră, fețe=5))
    return [lemn, *semne]


def cârlig(nume, baza, direcție, lungime=.13):
    """Cârlig cioplit dintr-o ramură cu nod, cu ochiul legat de funie."""
    d = Vector(direcție).normalized()
    b = Vector(baza)
    vârf = b + d * lungime
    piese = [vergea(nume, b, vârf, .0085, lemn_cârlig, .0065)]
    lateral = d.cross(Vector((0, 0, 1)))
    if lateral.length < .1:
        lateral = Vector((1, 0, 0))
    lateral.normalize()
    întors = vârf - d * .055 + lateral * .03
    piese.append(vergea(nume + " (ciocul)", vârf, vârf + (întors - vârf) * 1.0, .0065, lemn_cârlig, .004))
    piese.append(vergea(nume + " (nod)", b - d * .006, b + d * .012, .0115, lemn_cârlig, .0095))
    return piese


# ---------------------------------------------------------------- găleata
def găleată(centru):
    cx, cy = centru
    doage, pe_doagă, rânduri = 15, 4, 16
    înalt, r_fund, r_gură = .315, .142, .128
    vârfuri, fețe, indici = [], [], []
    n = doage * pe_doagă
    for r in range(rânduri + 1):
        h = înalt * r / rânduri
        raza = r_fund + (r_gură - r_fund) * h / înalt
        for j in range(n):
            a = tau * j / n
            rost = j % pe_doagă == 0
            rr = raza - (.0032 if rost else 0) + .0011 * sin(7 * a + h * 30) * (r % 3 == 0)
            vârfuri.append((cx + rr * cos(a), cy + rr * sin(a), h))
    interior = len(vârfuri)
    for r in range(rânduri + 1):
        h = înalt * r / rânduri
        raza = r_fund + (r_gură - r_fund) * h / înalt - .013
        for j in range(n):
            a = tau * j / n
            vârfuri.append((cx + raza * cos(a), cy + raza * sin(a), max(.022, h)))
    for r in range(rânduri):
        h = (r + .5) / rânduri
        for j in range(n):
            k = (j + 1) % n
            fețe.append((r * n + j, r * n + k, (r + 1) * n + k, (r + 1) * n + j))
            indici.append(1 if h < .2 or (h < .3 and (j // pe_doagă) % 3 == 1) else 0)
            fețe.append((interior + r * n + k, interior + r * n + j,
                         interior + (r + 1) * n + j, interior + (r + 1) * n + k))
            indici.append(0)
    for j in range(n):
        k = (j + 1) % n
        fețe.append((rânduri * n + j, rânduri * n + k, interior + rânduri * n + k, interior + rânduri * n + j))
        indici.append(0)
    # Fundul exterior, la dușumea.
    jos = len(vârfuri)
    vârfuri.append((cx, cy, 0))
    for j in range(n):
        fețe.append((jos, (j + 1) % n, j))
        indici.append(1)
    corp = plasă("Găleata de la bolniță", vârfuri, fețe, [doagă, doagă_udă], indici)
    # Apa, un deget sub gură, fiindcă a mers cu ea de la fântână.
    apă_v, apă_f = [(cx, cy, .262)], []
    raza_apă = r_fund + (r_gură - r_fund) * .262 / înalt - .0135
    for j in range(n):
        a = tau * j / n
        apă_v.append((cx + raza_apă * cos(a), cy + raza_apă * sin(a), .262))
        apă_f.append((0, 1 + j, 1 + (j + 1) % n))
    oglindă = plasă("Apa din găleată", apă_v, apă_f, [apă], neted=False)
    # Două cercuri de alun, petrecute și legate cu un nod de coajă.
    cercuri = []
    for h in (.055, .262):
        raza = r_fund + (r_gură - r_fund) * h / înalt + .0045
        puncte = [(cx + raza * cos(tau * i / 48), cy + raza * sin(tau * i / 48), h + .002 * sin(i)) for i in range(49)]
        cercuri.append(șnur("Cerc de alun", puncte, .0062, cerc, 1))
    # Urechile mai înalte ale celor două doage și toarta de nuia.
    urechi = []
    for semn in (-1, 1):
        a = pi / 2 * (1 - semn)
        x = cx + (r_gură + .002) * cos(a)
        y = cy + (r_gură + .002) * sin(a)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, înalt + .028))
        ureche = bpy.context.object
        ureche.name = "Urechea doagei"
        ureche.dimensions = (.016, .05, .07)
        ureche.rotation_euler.z = a
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        ureche.data.materials.append(doagă)
        bev = ureche.modifiers.new("Muchii tocite", "BEVEL")
        bev.width = .004
        bev.segments = 2
        urechi.append(ureche)
    toartă = []
    for i in range(25):
        u = i / 24
        a = pi * u
        toartă.append((cx + (r_gură + .012) * cos(a), cy - .012 * sin(a), înalt + .04 + .13 * sin(a) ** .8))
    nuia = șnur("Toarta de nuia", toartă, .0075, cerc, 1)
    return [corp, oglindă, *cercuri, *urechi, nuia], Vector((cx, cy - .012, înalt + .17))


# ---------------------------------------------------------------- pânza
PÂNZĂ_T = SCOBITURĂ + .37   # pânza a alunecat lângă scobitură când a fost lăsată jos
PÂNZĂ_LAT = .30


def punct_pânză(u, v, grosime):
    """Punct pe pânză, în spațiul cobeliței. Cobelița stă întoarsă, cu scobitura în sus,
    deci „sus” pe dușumea e -z local. Pânza trece peste lemn, iar poalele cad pe dușumea."""
    x = PÂNZĂ_T * LUNG / 2 + (u - .5) * PÂNZĂ_LAT
    t = x / (LUNG / 2)
    lățime, înălțime, arc = secțiune(t)
    podea = secțiune(0)[1] / 2 + .0005  # z local al dușumelei
    ry, rz = lățime / 2 + .004 + grosime, înălțime / 2 + .004 + grosime
    margine = .60 * pi
    w = min(max((v - .16) / .68, 0), 1)
    a = -margine + 2 * margine * w
    y, z = sin(a) * ry, -cos(a) * rz + arc
    if v < .16 or v > .84:
        semn = -1 if v < .16 else 1
        rest = (.16 - v) if v < .16 else (v - .84)
        y_margine, z_margine = semn * sin(margine) * ry, -cos(margine) * rz + arc
        coborâre = min(rest / .06, 1) ** .7
        z = z_margine + (podea - grosime - .0015 - z_margine) * coborâre
        # Poalele se lățesc pe dușumea, cu colțurile căzute neregulat.
        # Poala dinspre pat e mai scurtă: a căzut pe lemn, nu sub tăblie.
        y = y_margine + semn * rest * ((1.35 if semn > 0 else .85) + .25 * sin(u * pi * 1.7 + semn))
    # Încrețituri mici în urzeală și margine tivită ușor ondulată.
    y += .0022 * sin(u * 19 + v * 5) + .001 * sin(u * 47)
    z -= .0016 * max(0., sin(u * 13 + v * 21)) * (.16 < v < .84)
    return Vector((x + .008 * sin(v * 9 + u * 3), y, z))


def pânză(transformare):
    """Pânza de protecție: fâșie de cânepă îndoită în două, petrecută peste cobeliță."""
    coloane, pe_profil = 20, 34
    vârfuri, fețe, indici = [], [], []
    for strat, grosime in enumerate((0., .0045)):
        bază = len(vârfuri)
        for c in range(coloane + 1):
            for p in range(pe_profil + 1):
                vârfuri.append(punct_pânză(c / coloane, p / pe_profil, grosime))
        for c in range(coloane):
            for p in range(pe_profil):
                a = bază + c * (pe_profil + 1) + p
                b = a + pe_profil + 1
                fețe.append((a, b, b + 1, a + 1) if strat else (a, a + 1, b + 1, b))
                v = (p + .5) / pe_profil
                dungă = strat == 1 and .40 < v < .60 and 3 < c < coloane - 3
                indici.append(2 if dungă else (0 if strat else 1))
    # Muchia îndoiturii unește straturile pe latura dinspre găleată; cealaltă rămâne tiv.
    pas = (coloane + 1) * (pe_profil + 1)
    for c in (coloane,):
        for p in range(pe_profil):
            a = c * (pe_profil + 1) + p
            fețe.append((a, a + 1, a + 1 + pas, a + pas))
            indici.append(1)
    obiect = plasă("Pânza de protecție", vârfuri, fețe, [cânepă, cânepă_dos, sudoare], indici)
    obiect.matrix_world = transformare
    piese = [obiect]
    # Cusătura tivului de pe latura liberă: împunsături scurte, de-a lungul profilului.
    for i in range(18):
        v = .03 + .94 * i / 17
        a = punct_pânză(.02, v, .0062)
        b = punct_pânză(.02, min(v + .022, 1), .0062)
        piese.append(vergea("Împunsătură", transformare @ a, transformare @ b, .0012, ață, fețe=4))
    # Legătura: o fâșie răsucită în jurul pânzei și al cobeliței, cu un singur nod deasupra.
    nod_x = PÂNZĂ_T * LUNG / 2 - .055
    lățime, înălțime, arc = secțiune(nod_x / (LUNG / 2))
    inel = []
    for i in range(29):
        a = tau * i / 28
        p = transformare @ Vector((nod_x + .003 * sin(a * 2), sin(a) * (lățime / 2 + .012),
                                   -cos(a) * (înălțime / 2 + .012) + arc))
        # Sub cobelița sprijinită pe dușumea, fâșia trece turtită, nu prin scânduri.
        p.z = max(p.z, .0055)
        inel.append(p)
    piese += răsucit("Fâșia legăturii", inel, .0048, ață, .006)
    nod_loc = transformare @ Vector((nod_x, 0, arc - (înălțime / 2 + .017)))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=.011, location=nod_loc)
    nod = bpy.context.object
    nod.name = "Nodul pânzei"
    nod.scale = (1.3, .85, .8)
    nod.data.materials.append(ață)
    piese.append(nod)
    piese += răsucit("Capăt de fâșie", [nod_loc, nod_loc + Vector((.03, -.035, -.008)),
                                        nod_loc + Vector((.05, -.06, -.03))], .0042, ață, .006)
    piese += răsucit("Capăt de fâșie", [nod_loc, nod_loc + Vector((-.012, -.04, -.012)),
                                        nod_loc + Vector((-.002, -.07, -.031))], .0042, ață, .006)
    return piese


def ansamblu():
    # Întoarsă cu scobitura în sus: se sprijină pe mijloc, capetele arcuite se ridică.
    culcare = Matrix.Rotation(pi, 4, "X")
    lățime_max, înălțime_max, _ = secțiune(0)
    ridicare = Matrix.Translation((0, 0, înălțime_max / 2 + .0005))
    poză = ridicare @ culcare
    piese = cobeliță()
    for piesă in piese:
        piesă.matrix_world = poză @ piesă.matrix_world
    piese += pânză(poză)

    capăt_drept = poză @ Vector((.915 * LUNG / 2, 0, secțiune(.915)[2]))
    capăt_stâng = poză @ Vector((-.915 * LUNG / 2, 0, secțiune(-.915)[2]))

    # Găleata stă dreaptă lângă capătul dinspre perete; funia urcă din crestătură la toartă.
    vas, toartă_sus = găleată((capăt_stâng.x - .18, capăt_stâng.y + .13))
    piese += vas
    ochi = toartă_sus + Vector((.02, -.012, -.11))
    funie_găleată = [capăt_stâng + Vector((0, .018, .004)), capăt_stâng + Vector((-.03, .045, .04)),
                     capăt_stâng + Vector((-.07, .075, .15)), ochi]
    piese += răsucit("Funia găleții", funie_găleată, .0062, funie)
    piese += cârlig("Cârligul din toartă", ochi, (-.18, 0, 1), .112)
    # Bucla petrecută prin crestătură, în jurul lemnului.
    for capăt, t in ((capăt_drept, .915), (capăt_stâng, -.915)):
        lățime, înălțime, _ = secțiune(t)
        buclă = [capăt + Vector((.003 * sin(tau * i / 10), cos(tau * i / 20) * (lățime / 2 + .006),
                                 sin(tau * i / 20) * (înălțime / 2 + .006))) for i in range(21)]
        piese += răsucit("Bucla funiei", buclă, .0056, funie, .006)
    # Capătul dinspre Iana: funia lăsată pe dușumea și cârligul gol; găleata e în mâna altuia.
    jos = Vector((capăt_drept.x + .03, capăt_drept.y - .03, .007))
    funie_goală = [capăt_drept + Vector((0, -.02, -.012)), jos + Vector((.04, -.07, 0)),
                   jos + Vector((.03, -.16, 0)), jos + Vector((-.04, -.23, 0)), jos + Vector((-.12, -.25, 0))]
    piese += răsucit("Funia fără găleată", funie_goală, .0062, funie)
    piese += cârlig("Cârligul gol", jos + Vector((-.12, -.25, .008)), (-1, .25, 0), .12)
    return piese


def exportă():
    pe_material = {}
    for obiect in list(bpy.context.scene.objects):
        bpy.ops.object.select_all(action="DESELECT")
        obiect.select_set(True)
        bpy.context.view_layer.objects.active = obiect
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        cheie = tuple(slot.material.name for slot in obiect.material_slots)
        pe_material.setdefault(cheie, []).append(obiect)
    rădăcini = []
    for grup in pe_material.values():
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = grup[0]
        for obiect in grup:
            obiect.select_set(True)
        if len(grup) > 1:
            bpy.ops.object.join()
        rădăcini.append(grup[0])
    rotire = Matrix.Translation(OFSET) @ Matrix.Rotation(ROTIRE, 4, "Z")
    for obiect in rădăcini:
        obiect.data.transform(rotire)
        obiect.matrix_world = Matrix.Identity(4)
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE), export_format="GLB", export_yup=True,
        export_animations=False, export_cameras=False, export_lights=False,
        export_skins=False, export_morph=False,
    )


if __name__ == "__main__":
    ansamblu()
    exportă()
