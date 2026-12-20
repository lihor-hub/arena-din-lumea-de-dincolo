"""Modelele lui Pavel, în metri, în coordonatele articulațiilor Folk."""
from math import cos, sin, tau
from pathlib import Path
import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def material(name, html, roughness=.86):
    def linear(channel):
        value = int(channel, 16) / 255
        return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4

    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*[linear(html[i:i+2]) for i in (0, 2, 4)], 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def reset():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)


def mesh(name, points, faces, mat):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for polygon in data.polygons:
        polygon.use_smooth = True
    return obj


def grid(name, rows, mat, closed=False, caps=False):
    width = len(rows[0])
    faces = []
    for row in range(len(rows)-1):
        for col in range(width if closed else width-1):
            a = row*width+col
            b = row*width+(col+1)%width
            faces.append((a, b, b+width, a+width))
    if caps:
        faces.extend([tuple(reversed(range(width))),
                      tuple(range((len(rows)-1)*width, len(rows)*width))])
    return mesh(name, [point for row in rows for point in row], faces, mat)


def cord(name, anchors, mat, radius, sides=6):
    rows = []
    for i, point in enumerate(anchors):
        here = Vector(point[:3])
        tangent = (Vector(anchors[min(i+1, len(anchors)-1)][:3]) -
                   Vector(anchors[max(i-1, 0)][:3])).normalized()
        guide = Vector((0, 0, 1)) if abs(tangent.z) < .85 else Vector((1, 0, 0))
        cross = tangent.cross(guide).normalized()
        other = tangent.cross(cross).normalized()
        r = radius if len(point) == 3 else radius*point[3]
        rows.append([here + r*(cross*cos(a*tau/sides)+other*sin(a*tau/sides))
                     for a in range(sides)])
    grid(name, rows, mat, closed=True, caps=True)


def sample(start, stop, count):
    return [start+(stop-start)*i/count for i in range(count+1)]


def export(filename):
    pieces = list(bpy.context.collection.objects)
    for piece in pieces:
        piece.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    pieces[0].name = Path(filename).stem
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / filename), export_format="GLB",
        export_animations=False, export_yup=True
    )


def cap():
    reset()
    felt = material("Pâslă brună presată", "4b3731")
    edge = material("Cant de pâslă lustruit de ploaie", "64483e")
    ribbon = material("Bandă din postav", "68534c")
    thread = material("Ață de cânepă", "a88b74")
    hair = material("Păr castaniu la tâmple", "584337")
    gray = material("Fire cărunte", "817165")
    angles = sample(0, tau, 64)[:-1]

    def felt_point(angle, y, rx, rz, effect):
        bow = .014*sin(angle-.24)+.007*cos(2*angle)+.014*cos(angle)
        warp = 1+.025*sin(3*angle+.9)+.016*cos(5*angle)
        return (.006+y*.030+rx*sin(angle)*warp,
                y+bow*effect, -.009+rz*cos(angle)*warp)

    # Borul de pâslă are dos, muchie rotunjită și ridicătură deasupra unei urechi.
    brim = [
        (.201,.105,.108,.27), (.194,.202,.196,.38), (.190,.235,.234,.71),
        (.197,.249,.252,1.0), (.207,.252,.255,1.05), (.235,.250,.254,.79),
        (.251,.224,.220,.47), (.248,.157,.147,.45), (.245,.105,.106,.25),
    ]
    grid("Bor lat răsfrânt", [[felt_point(a,*row) for a in angles] for row in brim], felt,
         closed=True)
    grid("Muchia rotunjită a borului",
         [[felt_point(a,*row) for a in angles] for row in
          [(.201,.2524,.2553,1.04),(.209,.2528,.256,1.035),(.216,.252,.255,.96)]],
         edge, closed=True)
    crown = [
        (.238,.130,.122,.40),(.253,.139,.128,.33),(.283,.142,.133,.28),
        (.314,.135,.127,.27),(.345,.128,.120,.41),(.361,.112,.110,.48),
        (.374,.080,.078,.50),(.378,.030,.030,.43),(.378,.003,.003,.35),
    ]
    grid("Calotă ovală presată", [[felt_point(a,*row) for a in angles] for row in crown],
         felt, closed=True,caps=True)
    band = [(.251,.141,.129,.33),(.257,.143,.133,.32),(.273,.145,.136,.29),
            (.278,.143,.134,.28)]
    grid("Bandă prinsă în cusătură", [[felt_point(a,*row) for a in angles] for row in band],
         ribbon, closed=True)
    for a in sample(-.57,.40,12):
        cord("Punct oblic pe bandă", [felt_point(a,.259,.144,.134,.32),
             felt_point(a+.032,.263,.145,.136,.31)], thread,.00085)

    # Șuvițele sunt înguste la capete și urmează planul tâmplei și al maseterului.
    for side in (-1, 1):
        spread = 1.0 if side == 1 else .78
        for i in range(7):
            shift = (i-3)*.0046
            cord("Perciune tuns pe obraz", [
                (side*(.107+shift*.33),.167,.076+shift,.55),
                (side*(.116+shift*.26),.125,.065+shift,1.0),
                (side*(.114+shift*.30),.093,.055+shift,.82),
                (side*(.111+shift*.68),.081-.017*spread+abs(shift)*.57,.050+shift,.15),
            ], gray if i in (1,5) else hair,.0057)
        for i in range(4):
            x = .101+i*.004
            cord("Fire cărunte îndreptate spre ceafă", [
                (side*x,.157+i*.004,-.074,.44),
                (side*(x-.008),.124+i*.004,-.097,.76),
                (side*(x-.026),.089+i*.004,-.109,.22),
            ], gray,.0019)
    # Punte nazală convexă. Reperele de adâncime sunt măsurate local pe
    # capul fort. Conturul intră sub piele înainte de orbite și de nări.
    skin = material("Piele caldă pe puntea nasului", "c48a63", .82)
    xs = [-.023,-.017,-.011,-.005,0,.005,.011,.017,.023]
    base = [
        (.082,[.13362,.13817,.14075,.14193,.14156,.14109,.14165,.13854,.13408]),
        (.090,[.13355,.14046,.14544,.14922,.15052,.14781,.14637,.14104,.13430]),
        (.100,[.12300,.13088,.13775,.14288,.14676,.14327,.13920,.13286,.12480]),
        (.110,[.11276,.11988,.12629,.13138,.13562,.13200,.12767,.12140,.11401]),
        (.121,[.10651,.11386,.12067,.12650,.13104,.12645,.12168,.11473,.10711]),
        (.133,[.10288,.11135,.11906,.12587,.13138,.12628,.12016,.11242,.10356]),
        (.145,[.10383,.11207,.11971,.12609,.13175,.12718,.12099,.11368,.10495]),
    ]
    relief = [0,.0012,.0027,.0049,.0055,.0031,0]
    weights = [0,.08,.42,.80,1,.91,.58,.18,0]
    grid("Profil convex al punții nasului",
         [[(x,y,z+weights[i]*lift-.0008) for i,(x,z) in enumerate(zip(xs,depths))]
          for (y,depths),lift in zip(base,relief)],skin)
    export("pasla-si-perciuni.glb")


def coat():
    reset()
    wool = material("Postav cafeniu", "70544e")
    raised = material("Paspoal de postav dublat", "644940")
    linen = material("Pânză spălată", "bbaa94")
    leather = material("Piele de curea frecată", "5a4033")
    turn = material("Cant de piele pe dos", "8b6550")
    patch = material("Întăritură de piele", "8a5e47")
    thread = material("Ață ceruită", "d3af84")
    sash = material("Brâu de lână petrecut peste postav", "65413e")
    sash_fold = material("Margine țesută a brâului", "805951")
    bone = material("Bumbi din os mat", "b7a283", .64)

    def cloth_point(angle, y, rx, rz, off, ease=0):
        hem_folds = max(0, .07-y)*.115
        ripple = (.020*cos(5*angle+5*y)+.013*sin(11*angle-8*y)
                  + hem_folds*cos(12*angle+4*y))
        return (sin(angle)*(rx*(1+ripple)+ease), y,
                cos(angle)*(rz*(1+ripple)+ease)+off)

    # Foile din piept se petrec, iar marginea de sus coboară sub gât.
    rows = [
        (-.434,.262,.194,-.010),(-.415,.264,.198,-.013),(-.359,.264,.197,-.012),
        (-.247,.250,.200,-.011),(-.145,.233,.200,-.007),(-.035,.220,.204,-.002),
        (.060,.231,.213,.000),(.147,.226,.208,.007),(.225,.227,.211,.008),
        (.310,.240,.220,.012),(.404,.249,.210,.007),(.475,.244,.193,.001),
        (.519,.218,.173,-.006),(.555,.182,.145,-.009),(.586,.133,.114,-.010),
    ]
    angles = sample(-2.01,2.01,60)
    grid("Foi de postav petrecute la piept",
         [[cloth_point(a,*row) for a in angles] for row in rows], wool)
    hem = [cloth_point(a,*rows[1],.001) for a in angles]
    cord("Postav întors la tiv", hem, raised,.0044)
    for side in (-1,1):
        profile = [.68,.60,.56,.45,.37,.31,.25,.24,.25,.30,.40,.48,.54,.56,.58]
        line = [cloth_point(side*a,*row,.003) for a,row in zip(profile,rows)]
        cord("Cusătură între foaie și clin", line, raised,.0033)
    flap = [cloth_point(-.09+max(0,y-.36)*1.81,y,rx,rz,off,.006)
            for y,rx,rz,off in rows]
    cord("Cantul foii care se petrece", flap,raised,.0051)

    # Guler scurt din pânză și postav dublat, în jurul gâtului existent.
    surround = sample(.65,tau-.54,42)
    collar = [(.564,.105,.107,-.003),(.582,.103,.101,-.004),
              (.607,.086,.084,-.006),(.622,.073,.072,-.006)]
    grid("Guler întors de postav", [[cloth_point(a,*row) for a in surround] for row in collar],
         raised)
    cord("Pânză la marginea gulerului", [cloth_point(a,*collar[-1],.001) for a in surround],
         linen,.0042)
    for row in rows[7:11]:
        x,y,z = cloth_point(.14,*row,.008)
        cord("Buclă de sfoară pentru bumb",
             [(x-.017,y+.003,z-.004),(x-.013,y+.006,z+.008),(x+.008,y+.008,z+.007),
              (x+.014,y,z+.004),(x+.008,y-.007,z+.007),(x-.015,y-.006,z+.005)], raised,.0024)
        cord("Bumb rotunjit din os", [(x+.007,y,z,.82),(x+.007,y,z+.008,1),
                                      (x+.007,y,z+.012,.62)], bone,.008,10)

    # Brâul prinde gaica și lasă clinul să cadă liber sub talie.
    belt = [(-.013,.231,.215,.0),(.002,.236,.222,.0),(.046,.237,.226,.003),
            (.087,.240,.224,.005),(.109,.240,.220,.005)]

    def belt_point(a, y, rx, rz, off, ease=0):
        x,y,z = cloth_point(a,y,rx,rz,off,ease)
        rear = max(0,-cos(a))
        return x, y+.005*sin(a-.55), z+.036*rear**2

    ring = sample(0,tau,52)
    grid("Straturi petrecute de brâu",
         [[belt_point(a,*row) for a in ring[:-1]] for row in belt], sash, closed=True)
    for row in [belt[0],belt[1],belt[-1]]:
        cord("Dunga țesută a brâului", [belt_point(a,*row,.001) for a in ring],
             sash_fold,.0028)

    # Punga stă pe partea opusă mâinii cu banul și se închide cu șnur.
    def pouch_point(angle, y, rx, rz):
        folds = 1+(.043+.046*max(0,(y-.075)/.055))*cos(7*angle+.52)
        return (-.096+rx*sin(angle)*folds+.18*(y-.039), y-.048,
                .230+rz*cos(angle)*folds)

    ring = sample(0,tau,40)[:-1]
    bag = [(-.059,.028,.012),(-.054,.045,.019),(-.040,.057,.032),(-.002,.066,.049),
           (.038,.061,.048),(.072,.050,.037),(.095,.038,.024),(.106,.030,.018),
           (.118,.036,.022),(.126,.036,.024),(.130,.028,.018)]
    grid("Pungă umflată cu gură încrețită",
         [[pouch_point(a,*row) for a in ring] for row in bag], leather, closed=True,caps=True)
    cord("Gură cusută pe dos", [pouch_point(a,.126,.035,.023) for a in (*ring,tau)], turn,.0026)
    cord("Șnur peste gura pungii", [pouch_point(a,.104,.033,.021) for a in (*ring,tau)],
         thread,.0029)
    knot = [(-.125,.107,.232),(-.139,.112,.239),(-.148,.104,.249),(-.140,.092,.252),
          (-.126,.101,.246),(-.116,.098,.253),(-.123,.067,.265),(-.136,.045,.261)]
    cord("Capătul înnodat al șnurului", [(x,y-.048,z+.010) for x,y,z in knot], thread,.0028)
    cord("Gaică întoarsă și prinsă sub brâu",
         [(-.098,.091,.215),(-.096,.097,.225),(-.092,.090,.238),(-.091,.055,.242),(-.091,.032,.246)],
         leather,.010,9)
    # O întăritură curbată urmărește partea unde punga freacă muchia tejghelei.
    repair = [(.000,.066,.050),(.018,.064,.050),(.043,.061,.050),(.063,.054,.044)]
    grid("Petec peste pielea subțiată",
         [[pouch_point(a,*row) for a in sample(-.61,.14+.039*i,8)]
          for i,row in enumerate(repair)],patch)
    for a in sample(-.55,.14,7):
        for y,rx,rz in (repair[0],repair[-1]):
            cord("Cusătura petecului", [pouch_point(a,y-.002,rx,rz+.001),
                 pouch_point(a+.036,y+.004,rx,rz+.002)],thread,.00125)
    export("postav-si-punga.glb")


def cuff():
    reset()
    wool = material("Manșetă de postav îndoit", "5c4038")
    binding = material("Margine des frecată", "846351")
    thread = material("Ață la întăritură", "b8936b")
    ring = sample(0,tau,36)[:-1]

    def point(a,y,r):
        return r*sin(a),y, r*cos(a)+.002

    rows = [(-.291,.044),(-.281,.053),(-.269,.060),(-.254,.067),(-.238,.075),
            (-.232,.076),(-.228,.071)]
    grid("Manșetă îndoită și întărită", [[point(a,*row) for a in ring] for row in rows],
         wool, closed=True)
    for y,r in [(-.276,.056),(-.239,.075)]:
        cord("Cant la întoarcere", [point(a,y,r) for a in (*ring,tau)], binding,.0020)
    for a in sample(-1.00,1.18,13):
        cord("Tighele vizibile pe brațul frânei",
             [point(a,-.264,.063),point(a+.023,-.259,.066)],thread,.0015)
    export("manseta.glb")


if __name__ == "__main__":
    cap()
    coat()
    cuff()
