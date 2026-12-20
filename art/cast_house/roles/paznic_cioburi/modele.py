"""Modele originale ale Paznicului din cioburi. Rulează cu Python și bpy."""
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

DOSAR = Path(__file__).resolve().parent


def material(nume, culoare, rugozitate, metal=0.0):
    mat = bpy.data.materials.new(nume)
    mat.use_nodes = True
    nod = mat.node_tree.nodes["Principled BSDF"]
    nod.inputs["Base Color"].default_value = (*culoare, 1)
    nod.inputs["Roughness"].default_value = rugozitate
    nod.inputs["Metallic"].default_value = metal
    return mat


def materiale():
    return {
        "fum": material("Sticlă afumată, opacă", (.030, .073, .097), .52, .23),
        "luciu": material("Fațetă cenușie-verzuie", (.108, .223, .260), .29, .20),
        "brumă": material("Spărtură cu brumă", (.44, .64, .62), .39, .12),
        "lapte": material("Muchie mată de atingere", (.62, .72, .62), .61),
        "umbră": material("Cant de sticlă", (.025, .049, .066), .36, .32),
        "pânză": material("Lână decolorată pe îndoitură", (.26, .156, .080), .91),
        "dos": material("Dosul lânii", (.093, .057, .045), .94),
        "cută": material("Pliu cu praf", (.165, .090, .055), .95),
        "fir": material("Fir de in răsucit", (.58, .38, .188), .80),
        "lemn": material("Fibră închisă de lemn", (.123, .071, .039), .92),
        "așchie": material("Fibră expusă în spărtură", (.273, .158, .068), .90),
    }


def plasă(nume, puncte, fețe, materiale, indici):
    date = bpy.data.meshes.new(nume)
    date.from_pydata([(x, -z, y) for x, y, z in puncte], [], fețe)
    for mat in materiale:
        date.materials.append(mat)
    for față, indice in zip(date.polygons, indici, strict=True):
        față.material_index = indice
    topo = bmesh.new()
    topo.from_mesh(date)
    bmesh.ops.recalc_face_normals(topo, faces=list(topo.faces))
    topo.to_mesh(date)
    topo.free()
    obiect = bpy.data.objects.new(nume, date)
    bpy.context.collection.objects.link(obiect)
    return obiect


def volum(nume, contur, vârf, spate, aspecte, fețe_front=None):
    """Fațete triunghiulare pe față, cant și capac în spate."""
    n = len(contur)
    puncte = contur + [vârf] + [tuple(Vector(p) + Vector(spate)) for p in contur]
    dos = n + 1
    fețe = [(i, (i + 1) % n, n) for i in range(n)]
    fețe += [(i, dos + i, dos + (i + 1) % n, (i + 1) % n) for i in range(n)]
    fețe += [(dos + n - 1 - i, dos + n - 2 - i, dos) for i in range(n - 2)]
    culori = fețe_front or [0] * n
    return plasă(nume, puncte, fețe, aspecte, culori + [len(aspecte) - 1] * (2*n - 2))


def linie(nume, puncte, rază, mat):
    curbă = bpy.data.curves.new(nume, "CURVE")
    curbă.dimensions = "3D"
    curbă.bevel_depth = rază
    curbă.bevel_resolution = 1
    curbă.use_fill_caps = True
    traseu = curbă.splines.new("POLY")
    traseu.points.add(len(puncte) - 1)
    for punct, (x, y, z) in zip(traseu.points, puncte, strict=True):
        punct.co = (x, -z, y, 1)
    obiect = bpy.data.objects.new(nume, curbă)
    bpy.context.collection.objects.link(obiect)
    obiect.data.materials.append(mat)
    bpy.context.view_layer.objects.active = obiect
    obiect.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obiect.select_set(False)


# Coordonate locale de portret. a = dreapta privitorului, b = în sus, c = adâncime.
def cap(a, b, c):
    return c, b, -a


# Ciobul păstrează scobitura și cele două laturi inegale fără ajutorul culorii.
CONTUR_CIOB = [
    (-.092, -.018, -.012), (-.069, .037, -.006), (-.019, .042, .001),
    (.001, .030, .006), (.018, .046, .003), (.083, .032, -.012),
    (.098, -.015, -.020), (.052, -.038, -.008), (-.043, -.043, -.004),
]


def ciob(așezare, mat, grosime):
    a, b, c = așezare(0, 0, 0)
    față = [așezare(*p) for p in CONTUR_CIOB]
    dos = tuple(Vector(așezare(0, 0, -grosime)) - Vector((a, b, c)))
    volum("Ciobul afumat cu scobitură", față, așezare(.004, -.006, .012), dos,
          [mat["fum"], mat["luciu"], mat["brumă"], mat["umbră"]],
          [1, 0, 0, 2, 1, 2, 0, 0, 1])
    linie("Urma albă de la muchie",
          [așezare(-.069, .036, -.004), așezare(-.019, .041, .003),
           așezare(.001, .030, .008), așezare(.018, .045, .005)],
          .0029 if grosime < .02 else .0038, mat["lapte"])


def chip(mat):
    fațete = [mat["luciu"], mat["brumă"], mat["fum"], mat["umbră"]]
    for parte in [-1, 1]:
        obraz = [(.034, .125, .183), (.089, .123, .181), (.144, .143, .127),
                 (.161, .095, .071), (.126, .033, .126), (.055, .018, .172)]
        if parte > 0:
            obraz[2] = (.152, .157, .132)
            obraz[3] = (.175, .099, .077)
        volum("Obraz de sticlă", [cap(a*parte, b, c) for a,b,c in obraz],
              cap(.088*parte, .084, .204), (-.027, 0, 0), fațete, [0, 0, 1, 2, 0, 2])
        arcadă = [(.026, .175, .175), (.079, .170, .164), (.126, .173, .135),
                  (.135, .212, .109), (.079, .235, .143), (.029, .204, .169)]
        volum("Arcadă deasupra luminii", [cap(a*parte, b, c) for a,b,c in arcadă],
              cap(.069*parte, .190, .196), (-.036, 0, 0), fațete, [2, 2, 0, 1, 0, 0])
    nas = [(-.019, .175, .181), (-.029, .119, .178), (-.022, .095, .183),
           (.022, .093, .184), (.026, .125, .179), (.015, .175, .183)]
    volum("Puntea nasului", [cap(*p) for p in nas], cap(.001, .112, .241),
          (-.035, 0, 0), fațete, [0, 0, 2, 2, 1, 1])
    bărbie = [(-.073, .045, .163), (.078, .049, .151), (.091, -.005, .125),
              (.056, -.036, .107), (-.014, -.052, .117), (-.067, -.032, .126)]
    volum("Bărbie frântă", [cap(*p) for p in bărbie], cap(-.012, -.012, .175),
          (-.041, 0, 0), fațete, [2, 0, 2, 1, 0, 0])
    creștet = [(-.128, .208, .064), (-.098, .282, .074), (-.035, .330, .009),
               (.029, .312, .012), (.069, .292, .070), (.110, .251, .095),
               (.044, .218, .156), (-.036, .229, .159)]
    volum("Spărtura de la tâmplă în creștet", [cap(*p) for p in creștet],
          cap(-.039, .272, .129), (-.092, -.021, 0), fațete, [0, 1, 0, 2, 0, 1, 0, 2])
    ciob(lambda a,b,c: cap(a, b + .049, c + .201), mat, .027)


def cusătură(mat):
    # Peticul scurt rămâne între plăcile de pe piept și sub pivotul gâtului.
    margine = [(.219,.343,-.149), (.237,.390,-.127), (.224,.483,-.129),
               (.207,.515,-.111), (.225,.519,-.052), (.253,.475,-.052),
               (.262,.403,-.036), (.242,.333,-.060), (.225,.322,-.108)]
    volum("Dosul peticului prins sub placă", margine, (.261,.438,-.085),
          (-.023, 0, 0), [mat["pânză"], mat["cută"], mat["dos"]], [1,0,0,1,0,1,1,0,1])
    linie("Marginea întoarsă a peticului",
          [(.225,.335,-.116), (.244,.372,-.113), (.253,.414,-.104),
           (.250,.459,-.103), (.235,.498,-.103), (.214,.512,-.103)], .005, mat["cută"])
    for x,y,z in [(.239,.368,-.113), (.249,.396,-.110), (.255,.424,-.104),
                  (.252,.453,-.103), (.245,.482,-.103)]:
        linie("Împunsătură de mână", [(x-.008,y+.008,z-.017), (x+.004,y+.001,z),
                                       (x+.001,y-.006,z+.017)], .0032, mat["fir"])


def urmă(mat):
    # Rest tocit de lemn, în fața oglinzii. Baza stă pe cota potecii.
    bază = [(-.292,.038,.304), (-.184,.038,.181), (.173,.038,.160),
            (.274,.038,.199), (.197,.038,.394), (.010,.038,.410),
            (-.238,.038,.392)]
    centru = (-.030,.119,.306)
    volum("Așchie lată de toc", bază, centru, (0,-.059,0),
          [mat["lemn"], mat["așchie"], mat["cută"]], [1,0,1,0,0,1,0])
    # Fibra urmează fațeta, din cant spre miez, cu două capete tocite.
    început, capăt, miez = Vector(bază[-1]), Vector(bază[-2]), Vector(centru)
    for i in range(5):
        d = .13 + .15*i
        fir = []
        for t in [.10 + i*.027, .27, .47 + (i % 3)*.10]:
            loc = început.lerp(capăt, t).lerp(miez, d)
            loc.y += .001
            fir.append(tuple(loc))
        linie("Fibră turtită la margine", fir, .0011, mat["așchie"])
    pană = [(-.126,.091,.244), (-.149,.141,.231), (.156,.188,.207),
            (.194,.114,.216), (.111,.090,.277)]
    volum("Pană din același lemn", pană, (.013,.147,.243), (0,-.037,0),
          [mat["lemn"], mat["așchie"], mat["cută"]], [0,1,1,0,0])
    ciob(lambda a,b,c: (2.43*a-.046, .161+1.86*b+.68*c+.18*a, .303-1.10*b+1.72*c-.33*a),
         mat, .034)
    for piesă in bpy.context.collection.objects:
        piesă.location.x -= .36


def exportă(funcție, fișier):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    funcție(materiale())
    bpy.ops.export_scene.gltf(
        filepath=str(DOSAR / fișier), export_format="GLB",
        export_apply=True, export_animations=False, export_cameras=False,
        export_lights=False, export_yup=True
    )


if __name__ == "__main__":
    exportă(chip, "chip_spart.glb")
    exportă(cusătură, "cusatura_de_straja.glb")
    exportă(urmă, "ciob_la_prag.glb")
