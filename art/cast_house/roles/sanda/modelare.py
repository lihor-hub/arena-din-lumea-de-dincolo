"""Ghergheful Sandei. Sursă originală pentru Python cu bpy, fără fișiere externe."""

from math import cos, exp, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

DESTINAȚIE = Path(__file__).resolve().with_name("gherghef.glb")
rng = Random(31)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)


def material(nume, hex_rgb, rugozitate=.86, metal=0):
    def liniar(c):
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4

    rezultat = bpy.data.materials.new(nume)
    rezultat.use_nodes = True
    curbă = rezultat.node_tree.nodes.get("Principled BSDF")
    rgb = [liniar(int(hex_rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    curbă.inputs["Base Color"].default_value = (*rgb, 1)
    curbă.inputs["Roughness"].default_value = rugozitate
    curbă.inputs["Metallic"].default_value = metal
    return rezultat


lemn = material("Fag afumat și tocit", "79543b")
cant = material("Lemn lustruit de mână", "b48050")
umbră = material("Fibră închisă în lemn", "5a3d2e")
in_natural = material("Pânză de in", "d5bf98")
in_umbral = material("In la îndoitură", "b9a17c")
in_deschis = material("Fir de in deschis", "eee0b9")
petec = material("Clin tăiat din capăt de pânză", "a99c77")
fir_roșu = material("Ață cărămizie", "9e4936")
fir_închis = material("Ață cenușie răsucită", "6d6551")
aramă = material("Aramă mătuită", "ad6241", .38, .68)
aramă_uzată = material("Aramă frecată pe margine", "c77d52", .31, .66)
aramă_închisă = material("Patină în scobitură", "754631", .57, .41)
fier = material("Fier întunecat", "82786a", .38, .68)


def pune_material(obiect, mat):
    obiect.data.materials.append(mat)
    return obiect


def scândură(nume, centru, dim, mat, teșire=.008, rotație=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centru)
    placă = bpy.context.object
    placă.name = nume
    placă.dimensions = dim
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    placă.rotation_euler.x = rotație
    bevel = placă.modifiers.new("Muchii tocite", "BEVEL")
    bevel.width = teșire
    bevel.segments = 2
    normal = placă.modifiers.new("Normale de scândură", "WEIGHTED_NORMAL")
    normal.keep_sharp = True
    return pune_material(placă, mat)


def vergea(nume, de_la, până_la, rază, mat, vârf=None, fețe=8):
    a, b = Vector(de_la), Vector(până_la)
    bpy.ops.mesh.primitive_cone_add(
        vertices=fețe, radius1=rază, radius2=rază if vârf is None else vârf,
        depth=(b - a).length, location=(a + b) / 2,
    )
    obiect = bpy.context.object
    obiect.name = nume
    obiect.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return pune_material(obiect, mat)


def șnur(nume, puncte, grosime, mat):
    curba = bpy.data.curves.new(nume, "CURVE")
    curba.dimensions = "3D"
    curba.bevel_depth = grosime
    curba.bevel_resolution = 0
    curba.use_fill_caps = True
    spline = curba.splines.new("POLY")
    spline.points.add(len(puncte) - 1)
    for vertex, punct in zip(spline.points, puncte):
        vertex.co = (*punct, 1)
    obiect = bpy.data.objects.new(nume, curba)
    bpy.context.collection.objects.link(obiect)
    return pune_material(obiect, mat)


def plasă(nume, vârfuri, fețe, mat):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata(vârfuri, [], fețe)
    mesh.update()
    obiect = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(obiect)
    return pune_material(obiect, mat)


# Blender Z în sus. Privirea din uliță vine dinspre -Y.
# Lavița mică are picioare evazate, cepuri și o margine curată lângă degetar.
def laviță():
    for semn_x in (-1, 1):
        for semn_y in (-1, 1):
            picior = scândură("Picior cioplit", (0, 0, 0), (.064, .059, 1), lemn)
            a = Vector((semn_x * .318, semn_y * .151, .004))
            b = Vector((semn_x * .275, semn_y * .120, .398))
            picior.location = (a + b) / 2
            picior.scale.z = (b - a).length
            picior.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
            vergea("Cep de picior", (b.x, b.y, .410), (b.x, b.y, .420), .015, umbră)
        scândură("Traversă scurtă", (semn_x * .299, 0, .151), (.035, .289, .042), lemn)

    scândură("Legătura laviței", (0, 0, .159), (.62, .052, .037), lemn)
    for i, y in enumerate((-.112, .091)):
        scândură("Blatul din două scânduri", (.012, y, .395), (.786, .195, .048), lemn)
        for k in range(10):
            x = rng.uniform(-.35, .15)
            v = y + rng.uniform(-.079, .079)
            lung = rng.uniform(.033, .156)
            culoare = cant if (i + k) % 4 == 0 else umbră
            șnur("Fibră întreruptă", [(x, v, .419), (x + .42 * lung, v + .002, .419),
                 (x + lung, v + rng.uniform(-.003, .003), .419)], .00055, culoare)
    scândură("Buza tocită unde se lasă degetarul", (.21, -.206, .412),
             (.302, .018, .013), cant, .004)


UNGHI = .58


def plan(x, v, h=0):
    return (x - .046, .022 + v * cos(UNGHI) - h * sin(UNGHI),
            .558 + v * sin(UNGHI) + h * cos(UNGHI))


def ramă():
    # Rulouri detașabile, șipci laterale și pene; vergelele nu sunt război de țesut.
    for parte in (-1, 1):
        x = parte * .295
        scândură("Șipcă laterală cu capete ieșite", plan(x, 0), (.036, .445, .024),
                 lemn, .004, UNGHI)
        for v in (-.148, .138):
            px, py, sus = plan(x, v, -.015)
            jos = .418
            scândură("Proptea sub șipcă", (px, py, (sus + jos) / 2),
                     (.046, .049, sus - jos), lemn, .004)
        for v in (-.174, .174):
            șipcă = scândură("Pană în cap de rulou", plan(parte * .328, v, .003),
                             (.011, .036, .062), cant, .003, UNGHI)
            șipcă.rotation_euler.y = parte * .17
            vergea("Cep transversal din lemn", plan(x, v, -.015), plan(x, v, .018),
                   .009, umbră)
    for v in (-.174, .174):
        vergea("Rulou de întindere", plan(-.344, v), plan(.344, v), .019, cant, fețe=14)


def cotă(x, v):
    return .008 + .0022 * sin(x * 47 + v * 20) * exp(-((v + .150) / .04) ** 2)


def pânză():
    nx, ny = 31, 25
    vârfuri, fețe = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = -.214 + .428 * i / nx
            v = -.175 + .35 * j / ny
            x += .0031 * cos(v * 54) * abs(2 * i / nx - 1) ** 4
            vârfuri.append(plan(x, v, cotă(x, v)))
            if i and j:
                idx = j * (nx + 1) + i
                fețe.append((idx - nx - 2, idx - nx - 1, idx, idx - 1))
    stofă = plasă("Pânză întinsă, ușor încrețită lângă tiv", vârfuri, fețe, in_natural)
    grosime = stofă.modifiers.new("Grosimea pânzei", "SOLIDIFY")
    grosime.thickness = .0024
    for polygon in stofă.data.polygons:
        polygon.use_smooth = True

    for v in (-.171, .171):
        vergea("Pânză răsucită pe rulou", plan(-.216, v), plan(.216, v), .020,
               in_umbral, fețe=16)
    for parte in (-1, 1):
        for j in range(8):
            v = -.144 + j * .041
            x = parte * .212
            șnur("Șiret de întindere cusut de margine", [
                plan(x, v, .013), plan(parte * .245, v - .006, .021),
                plan(parte * .294, v - .012, .023), plan(parte * .315, v - .013, .001),
                plan(parte * .308, v - .004, -.013), plan(parte * .274, v + .007, -.014),
                plan(x, v + .010, .013)], .00135, fir_închis)

    șnur("Marginea întoarsă a tivului", [plan(-.216 + i * .012, -.125, .012)
         for i in range(37)], .0032, in_umbral)
    contur = [(-.174, -.117), (-.087, -.116), (-.083, -.046), (-.166, -.055)]
    plasă("Întăritură de in cusută din alt capăt de pânză",
          [plan(x, v, .0128) for x, v in contur], [(0, 1, 2, 3)], petec)
    for a, b in zip(contur, contur[1:] + contur[:1]):
        for i in range(7):
            x, v = [a[k] + i / 7 * (b[k] - a[k]) for k in (0, 1)]
            șnur("Surfilare de mână", [plan(x, v, .011),
                 plan(x + .005, v + .004, .0155), plan(x + .007, v + .008, .013)], .0011,
                 in_deschis)
    for i in range(19):
        x = .02 + i * .0092
        v = -.102 + rng.uniform(-.002, .002)
        șnur("Tighele de probă", [plan(x, v, .0105), plan(x + .0022, v, .0139),
             plan(x + .0053, v + .0013, .011)], .00115, fir_roșu)

    # Acul stă în pânză, cu firul desfăcut de la ultima împunsătură.
    vergea("Ac lăsat în tiv", plan(.164, -.088, .012), plan(.146, -.063, .019),
           .00083, fier, vârf=.00021)
    șnur("Firul rămas din ac", [plan(.163, -.087, .013), plan(.179, -.077, .016),
         plan(.197, -.066, .018), plan(.194, -.048, .014), plan(.173, -.040, .012),
         plan(.159, -.045, .0105)], .001, fir_roșu)


def degetar():
    # Șase rânduri de gropițe bătute în tablă. Gura rămâne deschisă dedesubt.
    x0, y0, z0 = .273, -.172, .421
    n = 120
    profil = [(0, .0105), (.001, .0119), (.003, .0118)]
    profil += [(.0038 + i * .00055, .01115 - .00165 * i / 27) for i in range(28)]
    profil += [(.0194, .0088), (.021, .0076), (.022, .0057), (.0226, .003),
               (.0227, .0005), (.0208, .0005), (.0203, .0055), (.0182, .0078),
               (.004, .0096), (0, .0096)]
    vârfuri, fețe, finisaje = [], [], []
    for z, r in profil:
        for i in range(n):
            dist = min(abs((z - .0052 - j * .00245)) for j in range(6))
            j = round((z - .0052) / .00245)
            urma = 0
            if 0 <= j < 6 and dist < .00087:
                arc = ((i + 3 * (j % 2) + 3) % 6) - 3
                urma = .00055 * exp(-((dist / .00061) ** 2 + (arc / 1.25) ** 2))
            a = tau * i / n
            vârfuri.append((x0 + (r - urma) * cos(a), y0 + (r - urma) * sin(a), z0 + z))
    capac = profil.index((.0227, .0005))
    vârfuri.extend([(x0, y0, z0 + .0227), (x0, y0, z0 + .0208)])
    exterior = len(vârfuri) - 2
    interior = exterior + 1
    for j in range(len(profil)):
        for i in range(n):
            k = (i + 1) % n
            nxt = ((j + 1) % len(profil)) * n
            if j == capac:
                fețe.extend([(j * n + i, j * n + k, exterior), (nxt + k, nxt + i, interior)])
                finisaje.extend([1, 2])
                continue
            fețe.append((j * n + i, j * n + k, nxt + k, nxt + i))
            z = profil[j][0]
            rând = round((z - .0052) / .00245)
            centru = abs(z - .0052 - rând * .00245) < .00057
            patină = j < 31 and 0 <= rând < 6 and centru and (i + 3 * (rând % 2)) % 6 in (0, 5)
            finisaje.append(2 if patină or j >= len(profil) - 5 else int(j < 2 or .021 <= z))
    metal = plasă("Degetarul Sandei", vârfuri, fețe, aramă)
    metal.data.materials.append(aramă_uzată)
    metal.data.materials.append(aramă_închisă)
    for polygon, finisaj in zip(metal.data.polygons, finisaje):
        polygon.use_smooth = True
        polygon.material_index = finisaj


def exportă():
    # Aplică modelarea și adună piesele de același material pentru mai puține draw calls.
    pe_material = {}
    for obiect in list(bpy.context.scene.objects):
        bpy.ops.object.select_all(action="DESELECT")
        obiect.select_set(True)
        bpy.context.view_layer.objects.active = obiect
        bpy.ops.object.convert(target="MESH")
        cheie = tuple(slot.material.name for slot in obiect.material_slots)
        pe_material.setdefault(cheie, []).append(obiect)
    for grup in pe_material.values():
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = grup[0]
        for obiect in grup:
            obiect.select_set(True)
        if len(grup) > 1:
            bpy.ops.object.join()
        # GLB are originea stației. Ofsetul lasă liber axul dintre erou și Dochia.
        grup[0].location.x -= .85
        grup[0].location.y -= .35
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE), export_format="GLB", export_yup=True,
        export_animations=False, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    laviță()
    ramă()
    pânză()
    degetar()
    exportă()
