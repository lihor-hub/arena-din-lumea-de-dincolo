"""Straturile Oanei din stuf, construite în Blender 4.5. Unități: metri, axe Godot.

Rulează cu modulul Python al Blender:  python modele.py
Măsurile vin din masuri.json (riglele rigului canonic, vezi rigla.gd și masura.py).
"""
import json
from math import asin, atan2, cos, degrees, pi, radians, sin, sqrt, tau
from pathlib import Path

import bpy
import bmesh  # după bpy, cum cere modulul Blender
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().parent
M = json.loads((DESTINAȚIE / "masuri.json").read_text(encoding="utf-8"))


def xyz(p):
    x, y, z = p
    return x, -z, y


def liniar(v):
    return v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4


def material(nume, rgb, roughness=.9):
    mat = bpy.data.materials.new(nume)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*(liniar(int(rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)), 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def obiect(nume, mesh):
    obj = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def grilă(nume, rows, mat, reverse=False, solid=0.0, lipește=False):
    width = len(rows[0])
    faces = []
    for r in range(len(rows) - 1):
        for i in range(width - 1):
            a = r * width + i
            quad = (a, a + 1, a + width + 1, a + width)
            faces.append(quad[::-1] if reverse else quad)
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([xyz(p) for row in rows for p in row], [], faces)
    if lipește:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.to_mesh(mesh)
        bm.free()
    mesh.update()
    mesh.materials.append(mat)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    obj = obiect(nume, mesh)
    if solid:
        grosime = obj.modifiers.new("Grosimea pânzei", "SOLIDIFY")
        grosime.thickness = solid
        grosime.offset = -1
    return obj


def fir(nume, puncte, rază, mat, laturi=7):
    points = [Vector(p) for p in puncte]
    rings = []
    for i, p in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        axis = Vector((0, 1, 0))
        if abs(axis.dot(tangent)) > .92:
            axis = Vector((1, 0, 0))
        side = axis.cross(tangent).normalized()
        depth = tangent.cross(side).normalized()
        r = rază[i] if isinstance(rază, list) else rază
        rings.append([tuple(p + r * (side * cos(tau * j / laturi) + depth * sin(tau * j / laturi)))
                      for j in range(laturi + 1)])
    # Capetele se închid într-un punct, ca firul să nu rămână deschis.
    rings.insert(0, [tuple(points[0])] * (laturi + 1))
    rings.append([tuple(points[-1])] * (laturi + 1))
    return grilă(nume, rings, mat, lipește=True)


def înveliș(nume, puncte, adaos, mat, culori=None, netezit=False):
    """Coajă convexă peste o piesă canonică, umflată cu `adaos` față de centrul ei."""
    centru = sum((Vector(p) for p in puncte), Vector()) / len(puncte)
    bm = bmesh.new()
    for p in puncte:
        v = Vector(p)
        d = v - centru
        bm.verts.new(xyz(tuple(v + d.normalized() * adaos)))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(nume)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    for extra in (culori or []):
        mesh.materials.append(extra[0])
    for polygon in mesh.polygons:
        polygon.use_smooth = True
        if culori:
            c = Vector(polygon.center)
            godot = Vector((c.x, c.z, -c.y))
            for index, (_, test) in enumerate(culori, start=1):
                if test(godot):
                    polygon.material_index = index
    obj = obiect(nume, mesh)
    if netezit:
        # O subdiviziune rotunjește muchiile cojii; adaosul mai mare păstrează piesa canonică dedesubt.
        obj.modifiers.new("Pânză rotunjită", "SUBSURF").levels = 1
    return obj


def amestec(a, b, t):
    return a + (b - a) * t


def treaptă(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- năframa

CAP = M["cap"]
C = Vector(CAP["C"])
AZ0, PAS_AZ = CAP["az"][0], CAP["az"][1] - CAP["az"][0]
EL0, PAS_EL = CAP["el"][0], CAP["el"][1] - CAP["el"][0]
_r = CAP["r"]
# Netezire 3x3 peste anvelopa dilatată: fiecare nod rămâne peste măsura inițială.
NA, NE = len(_r), len(_r[0])
RAZE = [[sum(_r[(i + di) % NA][min(max(j + dj, 0), NE - 1)] for di in (-1, 0, 1) for dj in (-1, 0, 1)) / 9
         for j in range(NE)] for i in range(NA)]


def rază_cap(a, e, tabel=None):
    tabel = tabel or RAZE
    u = ((a - AZ0) % 360) / PAS_AZ
    v = min(max((e - EL0) / PAS_EL, 0), NE - 1.001)
    i, j = int(u), int(v)
    fu, fv = u - i, v - j
    i2 = (i + 1) % NA
    return (tabel[i][j] * (1 - fu) * (1 - fv) + tabel[i2][j] * fu * (1 - fv)
            + tabel[i][j + 1] * (1 - fu) * fv + tabel[i2][j + 1] * fu * fv)


_PROFIL = {}


def _profil_întins(a):
    """Profilul sagital la azimutul a, ca înveliș convex văzut din centrul capului."""
    cheie = round(a * 2) / 2
    if cheie in _PROFIL:
        return _PROFIL[cheie]
    puncte = [(0.0, 0.0)]
    for k in range(int(FRUNTE) - 2, 91):
        r = rază_cap(cheie, k, _r)
        puncte.append((r * cos(radians(k)), r * sin(radians(k))))
    puncte.sort()
    def cruce(o, p, q):
        return (p[0] - o[0]) * (q[1] - o[1]) - (p[1] - o[1]) * (q[0] - o[0])
    coajă = []
    for p in puncte + puncte[::-1]:
        while len(coajă) >= 2 and cruce(coajă[-2], coajă[-1], p) <= 0:
            coajă.pop()
        coajă.append(p)
    _PROFIL[cheie] = coajă
    return coajă


def rază_năframă(a, e):
    """Pe frunte, pânza se întinde peste banda canonică, fără streașină."""
    r = rază_cap(a, e)
    față = 1 - treaptă(40, 58, abs(a))
    if față <= 0:
        return r
    # Lângă frunte contează măsura nenetezită, ca marginea să stea pe piele.
    r = amestec(r, rază_cap(a, e, _r), față * (1 - treaptă(34, 44, e)))
    if e < FRUNTE - 2:
        return r
    d = (cos(radians(e)), sin(radians(e)))
    coajă = _profil_întins(a)
    întins = r
    for p, q in zip(coajă, coajă[1:]):
        # Raza din centru intersectată cu latura p-q a cojii.
        ex, ey = q[0] - p[0], q[1] - p[1]
        det = d[0] * (-ey) - d[1] * (-ex)
        if abs(det) < 1e-9:
            continue
        t = (p[0] * (-ey) - p[1] * (-ex)) / det
        u = (d[0] * p[1] - d[1] * p[0]) / det
        if t > 0 and -1e-6 <= u <= 1 + 1e-6:
            întins = max(întins, t)
    return max(r, amestec(r, întins, față))


def pe_cap(a, e, adaos):
    r = rază_năframă(a, e) + adaos
    ar, er = radians(a), radians(e)
    return tuple(C + Vector((cos(er) * sin(ar), sin(er), cos(er) * cos(ar))) * r)


FRUNTE = 29.0      # marginea împăturită stă deasupra sprâncenelor
TIV = -50.0        # tivul de la spate acoperă vălul canonic
DESCHIS = (48.0, 70.0)


def margine(a):
    s = treaptă(*DESCHIS, abs(a))
    return amestec(FRUNTE - 2.5 * (a / 48) ** 2, TIV + 4 * (1 - treaptă(68, 100, abs(a))), s)


def adaos_năframă(a, t):
    ar = radians(a)
    spate = treaptă(58, 95, abs(a))
    # Cute verticale care se strâng spre nodul din stânga (a ~ -110°).
    cută = .0032 * sin(ar * 15 + 1.7 * sin(ar * 2)) * treaptă(.35, 1, t) * spate
    strâns = .004 * treaptă(.5, 1, t) * max(0.0, cos(radians(a + 110))) ** 6
    poală = .006 * treaptă(.72, 1, t) * spate
    return .0062 + .0018 * treaptă(36, 60, abs(a)) + cută + strâns + poală


def năframă():
    pânză = material("Pânză de in nealbită, spălată des", "c9c1ab", .93)
    tiv = material("Tiv răsucit, mai închis la frecare", "a89f88", .95)
    ață = material("Ață de in vopsită cu coajă", "5a7470", .8)
    cârpă = material("Petic de pânză mai nouă", "d8d1bd", .92)
    sur = material("Fire sure scăpate de sub năframă", "b9ada4", .88)
    coloane = [-180 + 2 * i for i in range(181)]
    rânduri = 44
    rows = []
    for k in range(rânduri + 1):
        t = k / rânduri
        rows.append([pe_cap(a, 90 - t * (90 - margine(a)), adaos_năframă(a, t)) for a in coloane])
    grilă("Năframă de pânză", rows, pânză, reverse=True, solid=.0025, lipește=True)
    # Marginea răsucită stă pe frunte; spre obraji se subțiază în tivul cusut.
    față = [a for a in coloane if abs(a) <= 72]
    fir("Margine răsucită peste frunte", [pe_cap(a, margine(a) + .4, .0068 - .0028 * treaptă(40, 60, abs(a)))
                                          for a in față],
        [.0062 - .0032 * treaptă(38, 58, abs(a)) for a in față], tiv, 8)
    for semn in (-1, 1):
        spate = [a for a in coloane if (a * semn) >= 70]
        fir("Tiv cusut la spate", [pe_cap(a, margine(a) + .6, adaos_năframă(a, 1) + .0015)
                                   for a in (spate if semn > 0 else spate[::-1])], .0030, tiv, 6)
    # Semnul mic: nouă împunsături de ață albăstruie deasupra marginii, ca la cârpitul vechi.
    for i in range(9):
        a = -32 + 8 * i
        e = margine(a) + 4.2
        fir("Împunsătură", [pe_cap(a - 2, e, .0104), pe_cap(a, e + .3, .0112), pe_cap(a + 2, e, .0104)],
            .0011, ață, 5)
    # Peticul pus pe tâmpla dreaptă, unde ține mâna când ridică oamenii din apă.
    petic = [[pe_cap(96 + 13 * u, 34 + 13 * v, .0104 + .0006 * sin(pi * u) * sin(pi * v))
              for u in (0, .25, .5, .75, 1)] for v in (0, .25, .5, .75, 1)]
    grilă("Petic pe tâmplă", petic, cârpă, reverse=True, solid=.0012)
    for i in range(5):
        u = i / 4
        fir("Cusătura peticului", [pe_cap(96 + 13 * u, 33.4, .0118), pe_cap(96 + 13 * u, 47.6, .0118)],
            .0009, ață, 5)
    for i in range(4):
        e = 36.5 + 3 * i
        fir("Cusătura peticului", [pe_cap(95.6, e, .0118), pe_cap(109.4, e, .0118)], .0009, ață, 5)
    # Câteva fire sure scăpate la tâmple, lângă ochi dar în afara lor.
    for semn in (-1, 1):
        for k, (a0, lungime) in enumerate(((47.5, 15), (50.5, 19), (53.0, 12))):
            puncte, raze = [], []
            for s in range(7):
                w = s / 6
                a = semn * (a0 - 3.5 * w * w)
                e = margine(a0 * semn) - 1 - lungime * w
                puncte.append(pe_cap(a, e, .0025 + .0015 * sin(pi * w)))
                raze.append(.0019 * (1 - .65 * w))
            fir("Șuviță sură", puncte, raze, sur, 6)
    # Nodul din stânga învelește nodul și cozile canonice, cu dunga ruptă la capăt.
    nod, coada1, coada2 = M["nod"]
    înveliș("Nod strâns la ceafă", nod, .013, pânză, netezit=True)
    for nume, coada in (("Coadă de năframă", coada1), ("Coadă de năframă", coada2)):
        vârf = min(coada, key=lambda p: p[1])
        def capăt(p, vârf=vârf):
            return (Vector(p) - Vector(vârf)).length < .032
        def dungă(p, vârf=vârf):
            return .036 < (Vector(p) - Vector(vârf)).length < .046
        înveliș(nume, coada, .0062, pânză, [(tiv, capăt), (ață, dungă)])


# ---------------------------------------------------------------- pieptarul de pânză

def tabel(puncte, x0, x1, y0, y1):
    """Fața îmbrăcămintei pe celule de 2 cm, dilatată și netezită, ca înălțime z(x, y)."""
    măsură = {(p[0], p[1]): p[2] for p in puncte}
    nx, ny = x1 - x0 + 1, y1 - y0 + 1
    brut = [[măsură.get((x0 + i, y0 + j), -1.0) for j in range(ny)] for i in range(nx)]
    for _ in range(8):
        for i in range(nx):
            for j in range(ny):
                if brut[i][j] < 0:
                    vecini = [brut[i + di][j + dj] for di in (-1, 0, 1) for dj in (-1, 0, 1)
                              if 0 <= i + di < nx and 0 <= j + dj < ny and brut[i + di][j + dj] >= 0]
                    if vecini:
                        brut[i][j] = max(vecini)
    dil = [[max(brut[min(max(i + di, 0), nx - 1)][min(max(j + dj, 0), ny - 1)]
                for di in (-1, 0, 1) for dj in (-1, 0, 1)) for j in range(ny)] for i in range(nx)]
    net = [[sum(dil[min(max(i + di, 0), nx - 1)][min(max(j + dj, 0), ny - 1)]
                for di in (-1, 0, 1) for dj in (-1, 0, 1)) / 9 for j in range(ny)] for i in range(nx)]

    def z(x, y):
        u = min(max(x / .02 - x0, 0), nx - 1.001)
        v = min(max(y / .02 - y0, 0), ny - 1.001)
        i, j = int(u), int(v)
        fu, fv = u - i, v - j
        return (net[i][j] * (1 - fu) * (1 - fv) + net[i + 1][j] * fu * (1 - fv)
                + net[i][j + 1] * (1 - fu) * fv + net[i + 1][j + 1] * fu * fv)
    return z


PIEPT = tabel(M["fata"], -8, 8, -2, 33)
FUSTĂ = tabel(M["fusta"], -9, -1, -12, 8)
SUS, JOS, LAT = .394, .116, .114
LAT_SUS = .099


def pe_piept(x, y, adaos=0.0):
    cută = .0014 * sin(x * 83 + 1.3) * treaptă(SUS, JOS, y)
    creț = .0017 * sin(x * 210) * (1 - treaptă(SUS, SUS - .07, y))
    return x, y, PIEPT(x, y) + .012 + cută + creț + adaos


def bretea(semn):
    return [
        (semn * .078, SUS - .004, PIEPT(.078, SUS) + .0145),
        (semn * .078, .45, PIEPT(.078, .45) + .0115),
        (semn * .076, .50, PIEPT(.076, .50) + .0105),
        (semn * .070, .555, .072),
        (semn * .068, .595, .052),
        (semn * .068, .618, .018),
        (semn * .069, .622, -.024),
        (semn * .072, .604, -.064),
        (semn * .076, .565, -.112),
        (semn * .079, .52, -.152),
    ]


def panglică(nume, puncte, lățime, mat, solid=.0035):
    pts = [Vector(p) for p in puncte]
    rows = []
    for i, p in enumerate(pts):
        tangent = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        afară = Vector((p.x * .1, p.y - .5, p.z)).normalized()
        lat = tangent.cross(afară).normalized() * (lățime / 2)
        rows.append([tuple(p - lat), tuple(p), tuple(p + lat)])
    return grilă(nume, rows, mat, solid=solid)


def pieptar():
    cânepă = material("Pânză de cânepă pentru spălat des", "9a947f", .95)
    udă = material("Tiv întunecat de apă", "6e6a5a", .97)
    margine_mat = material("Tiv de cânepă îndoit", "7f7967", .95)
    bretea_mat = material("Bretea de lână țesută", "5c5b6b", .9)
    ață = material("Ață de in vopsită cu coajă", "5a7470", .8)
    buzunar_mat = material("Buzunar din pânză mai veche", "8b8571", .96)
    ștergar_mat = material("Ștergar de in pentru cei scoși din apă", "ddd5c0", .9)
    roșu = material("Dungă țesută cu roibă", "8e4a3e", .9)

    def lat(y):
        return amestec(LAT_SUS, LAT, treaptă(SUS, JOS + .05, y))
    def rând(y, adaos=0.0):
        return [pe_piept(lat(y) * (-1 + 2 * i / 24), y, adaos) for i in range(25)]
    sus = [rând(amestec(SUS, .140, k / 13)) for k in range(14)]
    jos = [rând(amestec(.140, JOS, k / 3)) for k in range(4)]
    grilă("Pieptar de cânepă", sus, cânepă, solid=.003)
    grilă("Tivul ud al pieptarului", jos, udă, solid=.003)
    fir("Tiv îndoit sus", rând(SUS, .0018), .0042, margine_mat, 6)
    for semn in (-1, 1):
        fir("Tiv pe margine", [pe_piept(semn * lat(y), y, .0012) for y in
                               (amestec(SUS, JOS, k / 14) for k in range(15))], .003, margine_mat, 6)
    fir("Tiv prins în brâu", rând(JOS, .0015), .0036, udă, 6)
    for semn in (-1, 1):
        cale = bretea(semn)
        panglică("Bretea peste umăr", cale, .021, bretea_mat)
        capăt = cale[0]
        fir("Nasture de os la bretea", [(capăt[0], capăt[1] - .008, capăt[2] + .002),
                                         (capăt[0], capăt[1] - .008, capăt[2] + .007)], .0062, margine_mat, 8)

    # Buzunarul cănii: cana stă aici când Oana nu știe cui s-o dea.
    bx0, bx1, by0, by1 = .018, .100, .168, .276
    def pe_buzunar(u, v, adaos=0.0):
        x, y = amestec(bx0, bx1, u), amestec(by0, by1, v)
        bombat = .0075 * sin(pi * u) * sin(pi * min(v * 1.25, 1)) ** .8
        return pe_piept(x, y, .0042 + bombat + adaos)
    buz = [[pe_buzunar(u / 10, v / 10) for u in range(11)] for v in range(11)]
    grilă("Buzunarul cănii", buz, buzunar_mat, solid=.0022)
    fir("Gura buzunarului", [pe_buzunar(u / 10, 1, .0016) for u in range(11)], .0034, margine_mat, 6)
    for semn in (0, 1):
        fir("Cusătura buzunarului", [pe_buzunar(semn, v / 8, .0014) for v in range(9)], .0013, ață, 5)
    # Urma rotundă a fundului de cană, cusută cu împunsături rare.
    for i in range(12):
        a0, a1 = tau * i / 12, tau * (i + .55) / 12
        fir("Urma cănii", [pe_buzunar(.5 + .27 * cos(a) , .47 + .25 * sin(a), .0016)
                            for a in (a0, (a0 + a1) / 2, a1)], .0011, ață, 5)
    # Ștergarul vârât în brâu, pe stânga, departe de mâna cu cana.
    x0, x1 = -.132, -.062
    def z_ștergar(y):
        if y > .06:
            return PIEPT(-.097, y) + .021
        return max(FUSTĂ(x, y) for x in (x0, (x0 + x1) / 2, x1)) + .016
    trepte = [.128 - .008 * k for k in range(38)]
    adâncime = []
    curent = -1.0
    for y in trepte:
        curent = max(curent, z_ștergar(y))
        adâncime.append(curent)
    lățimi = [x0 + (x1 - x0) * i / 8 for i in range(9)]
    def rând(y, z, ondulă):
        return [(x, y, z + .0018 * sin((x - x0) * 110 + ondulă)) for x in lățimi]
    părți = []
    for y, z in zip(trepte, adâncime):
        părți.append(rând(y, z, y * 30))
    benzi = [(-.150, -.160), (-.170, -.176)]
    def culoare(y):
        return roșu if any(a >= y >= b for a, b in benzi) else ștergar_mat
    început = 0
    for k in range(1, len(părți)):
        if culoare(trepte[k]) is not culoare(trepte[k - 1]) or k == len(părți) - 1:
            grilă("Ștergar de in", părți[început:k + 1], culoare(trepte[k - 1]), solid=.0025)
            început = k
    fir("Ștergarul îndoit peste brâu", [(x, trepte[0] + .002, adâncime[0] + .003) for x in lățimi], .0058,
        ștergar_mat, 7)
    capăt = părți[-1]
    for x, y, z in capăt[::1]:
        fir("Ciucure de urzeală", [(x, y, z), (x + .001, y - .009, z + .0015), (x + .002, y - .016, z + .001)],
            .0013, ștergar_mat, 5)
    # Colțul cârpit al ștergarului, cu ață albăstruie.
    for i in range(3):
        y = -.098 - .007 * i
        fir("Cârpitură", [(x0 + .006, y, z_ștergar(y) + .004), (x0 + .024, y - .002, z_ștergar(y) + .005)],
            .0011, ață, 5)


def exportă(nume, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume), export_format="GLB", export_yup=True,
        export_materials="EXPORT", export_apply=True, export_texcoords=False, export_normals=True,
        export_animations=False, export_cameras=False, export_lights=False, export_extras=False,
    )


if __name__ == "__main__":
    exportă("naframa.glb", năframă)
    exportă("pieptar.glb", pieptar)
