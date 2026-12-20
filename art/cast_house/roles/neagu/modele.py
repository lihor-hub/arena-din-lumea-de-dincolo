"""Geometrie originală pentru Vraciul Neagu. Rulează cu Python și bpy 4.5."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def begin():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def fabric(name, rgb, roughness=.87):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    return material


def mesh(name, coordinates, faces, material, smooth=True, thickness=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in coordinates], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(material)
    if thickness:
        solid = obj.modifiers.new("Margini întoarse", "SOLIDIFY")
        solid.thickness = thickness
        solid.offset = 0
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    return obj


def grid(name, rings, material, closed=False, thickness=0, caps=False):
    width = len(rings[0])
    faces = []
    for row in range(len(rings) - 1):
        for i in range(width if closed else width - 1):
            a = row * width + i
            b = row * width + (i + 1) % width
            faces.append((a, b, b + width, a + width))
    if caps:
        faces.extend((tuple(reversed(range(width))),
                      tuple(range((len(rings)-1)*width, len(rings)*width))))
    return mesh(name, [point for ring in rings for point in ring], faces, material,
                thickness=thickness)


def cord(name, path, radii, material, squash=1, edges=8):
    rings = []
    for i, point in enumerate(path):
        axis = Vector(path[min(len(path)-1, i+1)]) - Vector(path[max(0, i-1)])
        axis.normalize()
        cross = axis.cross(Vector((0, 0, 1))).normalized()
        if cross.length < .1:
            cross = axis.cross(Vector((0, 1, 0))).normalized()
        along = axis.cross(cross).normalized()
        rings.append([Vector(point) + radius * (cos(a)*cross + squash*sin(a)*along)
                      for j in range(edges) for a, radius in [(tau*j/edges, radii[i])]])
    grid(name, rings, material, closed=True, caps=True)


def export(filename):
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / filename), export_format="GLB",
        export_apply=True, export_animations=False,
    )


begin()
wool = fabric("Lână deasă, cafeniu cenușiu", (.105, .078, .074))
turn = fabric("Bordura roasă a scufiei", (.171, .119, .091))
thread = fabric("Ață cânepie", (.37, .27, .163))
hair = fabric("Șuvițe cărunte", (.37, .321, .251))
hair_light = fabric("Fire albe", (.49, .425, .338))

# Conturul de la deschidere merge de la ceafă pe lângă tâmple și peste creștet.
# Ultima foaie se închide spre ceafă, cu o cusătură deplasată față de mijloc.
profile = [
    (-.109,-.096,.092), (-.143,-.045,.090), (-.171,.043,.088),
    (-.170,.107,.086), (-.150,.176,.107), (-.122,.236,.119),
    (-.083,.277,.128), (-.034,.302,.129), (.027,.296,.138),
    (.082,.278,.130), (.126,.237,.115), (.151,.173,.105),
    (.172,.101,.084), (.174,.039,.090), (.143,-.046,.093),
    (.115,-.103,.091),
]
hood = []
for step in range(13):
    sweep = pi*step/24.3
    row = []
    for i, (x, y, z) in enumerate(profile):
        crown = exp(-((i-7)/3.3)**2)
        belly = .018*sin(pi*step/12)
        row.append((x*cos(sweep)*(1 + .26*sin(2*sweep)) - .009*(1-cos(sweep)) + .44*belly*sin(i*.75),
                    .114+(y-.114)*cos(sweep)+.088*sin(2*sweep)*crown,
                    .140+(z-.140)*cos(sweep)-.366*sin(sweep)))
    hood.append(row)
# Muchiile frontale sunt lăsate întoarse și cusute.
grid("Două foi de scufie", hood, wool, thickness=.010)
rim = [(x*(.73 if i in [0,1,2,3,4,11,12,13,14,15] else .93),
        y-.003, z+.013) for i,(x,y,z) in enumerate(profile)]
grid("Bordura întoarsă spre obraz", [profile, rim], wool, thickness=.009)
cord("Tiv dublu în jurul feței", rim,
     [.008 + .002*abs(sin(i*.5)) for i in range(len(profile))], turn)
cord("Cusătură peste creștet", [tuple(Vector(row[7])+Vector((0,.004,-.002))) for row in hood],
     [.003]*len(hood), turn)
for i in [2,3,4,10,11,12,13,14]:
    x,y,z = rim[i]
    cord("Punct de însăilare", [(x-.008,y+.004,z+.008), (x+.006,y-.004,z+.009)],
         [.0016,.0014], thread, edges=6)

# Dublura îmbracă întăriturile de la urechi când se vede dosul glugii.
facing = fabric("Dublură de lână netedă", (.084, .060, .057))
for side in [-1, 1]:
    stays = [(side*.105,.218,.061), (side*.132,.144,.059),
             (side*.147,.062,.054), (side*.121,-.015,.064),
             (side*.090,-.091,.074)]
    cord("Dublură croită pe lângă ureche", stays, [.0285,.033,.035,.032,.029],
         facing, squash=1.04, edges=12)

# Șuvițele pornesc din masa părului canonic și se îngustează spre tâmplă.
for i in range(7):
    x = -.086 + .022*i
    y = .248 + .014*sin(i*.52)
    path = [(x-.017,y+.028,.098),
            (x-.004,y+.016,.118+.011*sin(i*.53)),
            (x+.016,y-.001,.127),
            (x+.027,y-.017-.005*cos(i*1.6),.123-.002*i)]
    cord("Șuviță scurtă pieptănată spre tâmplă", path, [.007,.008,.006,.0016],
         hair if i % 3 else hair_light, squash=.61)
for side in [-1,1]:
    for i in range(2):
        x = side*(.106+i*.006)
        y = .179 + i*.008
        path = [(x,y,.109), (x+side*.004,y-.025,.119-i*.003),
                (x-side*.012,y-.060-i*.003,.101-i*.002)]
        cord("Păr cărunt la tâmplă", path, [.0045,.005,.0015],
             hair_light if i == 1 else hair, squash=.65)
export("scufie.glb")

begin()
wool = fabric("Postav cafeniu", (.118, .080, .066))
overlap = fabric("Fața întoarsă a închiderii", (.150, .102, .080))
wet = fabric("Tiv umed", (.085, .057, .044))
linen = fabric("In spălat", (.68, .557, .367))
linen_edge = fabric("Dosul pânzei de in", (.47, .358, .207))
stitch = fabric("Ață de cânepă", (.39, .270, .162))
strap = fabric("Chingă de cânepă răsucită", (.225, .177, .108))
clay = fabric("Oală rotită, lut ars", (.255, .112, .065), .66)
slip = fabric("Inel netezit de degete", (.345, .171, .093), .54)

# Panourile urcă spre umăr; cusătura de închidere se abate de la centru.
# Dosul mantiei vechi rămâne liber și își păstrează mișcarea.
rows = [
    (-.458,.208,.168,-.004,2.10), (-.427,.218,.173,-.002,2.13),
    (-.369,.210,.174,.003,2.17), (-.206,.205,.174,.002,2.18),
    (-.042,.190,.155,.005,2.15), (.090,.180,.155,.005,2.10),
    (.207,.185,.146,.019,1.9), (.317,.188,.150,.016,1.85),
    (.425,.198,.146,.015,1.80), (.514,.193,.112,.009,1.63),
    (.560,.149,.100,.001,1.68), (.591,.082,.080,-.002,2.52),
    (.610,.064,.062,-.002,2.92),
]


def coat_point(row, fraction, bias=0):
    y, width, depth, offset, span = row
    a = span * fraction
    ripple = .0032*sin(8*a + 4*y) + .0024*sin(11*a - 13*y)
    x = (width+ripple+bias)*sin(a)
    z = offset + (depth+ripple+bias)*cos(a)
    return x, y + .009*sin(2*a)*max(0,1.0-2.1*y), z


for start, stop, label in [(-1,.16,"Foaia dreaptă suprapusă"), (.11,1,"Foaia de dedesubt")]:
    fractions = [start + (stop-start)*i/16 for i in range(17)]
    panel = [[coat_point(row, f, .004 if start < 0 and f > .05 else 0)
              for f in fractions] for row in rows]
    grid(label, panel, wool, thickness=.006)
    cuff = [[coat_point(row, f, .004) for f in fractions] for row in rows[:2]]
    grid("Margine umedă la poale", cuff, wet, thickness=.004)
    for f in [start+.02, stop-.02] if start < 0 else [stop-.02]:
        cord("Cusătură de îmbinare", [coat_point(row, f, .007) for row in rows],
             [.0025]*len(rows), overlap, edges=6)

for y, z in [(.475,.155), (.363,.181), (.263,.183)]:
    path = [(-.041,y-.008,z), (-.025,y-.003,z+.007), (.006,y+.002,z+.011),
            (.041,y-.004,z+.004), (.065,y-.007,z-.008)]
    cord("Baiere scurte de încheiere",path,[.0045,.005,.006,.005,.0045],strap)
    cord("Capete întoarse",[(.012,y+.004,z+.012), (.021,y-.010,z+.012),
                           (.012,y-.029,z+.009)],[.005,.004,.0025],stitch)
    cord("Capete întoarse",[(.010,y+.006,z+.013), (.029,y-.008,z+.015),
                           (.037,y-.021,z+.009)],[.0045,.004,.0025],strap)

# Ulciorul de popas are picior strâns, pântec rotunjit și buză răsfrântă.
# Flaconul mic din mâna canonică rămâne pe priza și animația lui.
CX, CZ = -.119, .190


def jug_ring(y, radius, ripples=.03, n=36):
    ring = []
    for i in range(n):
        a = tau*i/n
        r = radius*(1 + ripples*sin(5*a+2*y) + .01*sin(9*a))
        ring.append((CX+r*sin(a), y + .0013*sin(3*a), CZ+.83*r*cos(a)))
    return ring


pot = [(.021,.031), (.029,.045), (.054,.059), (.089,.067), (.120,.065),
       (.144,.054), (.158,.036), (.171,.030), (.189,.029), (.198,.037), (.204,.035),
       (.205,.026), (.191,.024), (.175,.023), (.159,.025)]
grid("Ulcior de lut în chingă", [jug_ring(y, r) for y,r in pot], clay,
     closed=True, caps=True)
grid("Brâu sub buza ulciorului", [jug_ring(.181,.0302), jug_ring(.185,.0307),
                                  jug_ring(.187,.0305)], slip, closed=True, thickness=.002)
cord("Toarta lipită sub buză",
     [(CX-.029,.181,CZ+.005),(CX-.058,.175,CZ+.008),(CX-.072,.148,CZ+.011),
      (CX-.071,.119,CZ+.016),(CX-.056,.101,CZ+.018)], [.011,.011,.011,.010,.009], clay, squash=.80)
for side in [-1,1]:
    cord("Chingă care ține fundul",
         [(CX+.034*side,.289,.120),(CX+.056*side,.167,.134),
          (CX+.066*side,.091,.156),(CX+.044*side,.038,.159),
          (CX,.018,.154)], [.007,.008,.008,.009,.009], strap, squash=.58)

# Inul înconjoară dopul; patru falduri coboară la gât și tivul e vizibil.
wrap = []
for row, (base, radius) in enumerate([(.174,.033), (.203,.040), (.222,.040),
                                       (.233,.030), (.235,.005)]):
    ring = []
    for i in range(36):
        a = tau*i/36
        r = radius + (.0027*cos(a*7)+.0023*sin(a*4))*(1-row*.16)
        drape = .014*cos(a+.5)+.011*cos(3*a-.7)
        ring.append((CX+r*sin(a),base+drape*(1-row/4)**2,CZ+r*cos(a)))
    wrap.append(ring)
grid("Dop învelit cu in, cu falduri", wrap, linen, closed=True, thickness=.0035)
cord("Tivul inului", wrap[0]+wrap[0][:1], [.0015]*37, linen_edge, edges=6)
cord("Legătură de gât", wrap[1]+wrap[1][:1], [.003]*37, strap, edges=7)
cord("Coadă de șnur", [(CX,.207,.197),(CX+.012,.213,.207),(CX+.027,.190,.201)],
     [.0045,.004,.003], stitch)
cord("Coadă de șnur", [(CX,.208,.196),(CX-.017,.198,.205),(CX-.026,.180,.202)],
     [.0045,.004,.002], stitch)
export("haina-si-ulcior.glb")
