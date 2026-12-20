"""Modele originale pentru Voievodul Mircea. Rulează cu Python și bpy 4.5."""

from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector


DESTINATION = Path(__file__).resolve().parent
RANDOM = Random(31)


def orient(point):
    """Coordonate Folk în metri, din Y în sus în Z în sus."""
    x, y, z = point
    return (x, -z, y)


def linear(channel):
    channel /= 255
    return channel / 12.92 if channel < .04045 else ((channel + .055) / 1.055) ** 2.4


def material(name, color, roughness=.86, metal=0):
    rgba = tuple(linear(int(color[i:i + 2], 16)) for i in (0, 2, 4)) + (1,)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = rgba
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


HAIR = material("Barbă castanie tunsă", "392b26")
SILVER = material("Fire cărunte", "92877b")
ASH = material("Fire cenușii", "61544b")
FUR = material("Tiv de miel negru", "35282d")
FUR_LIGHT = material("Bucle de miel", "4d3b3e")
FUR_DARK = material("Bucle în umbră", "2c2327")
CAP = material("Bonetă de stofă, prune coapte", "503446")
CAP_SEAM = material("Tivul bonetei", "775461")
IRON = material("Fier brunisat", "636971", .49, .62)
STEEL = material("Muchie de fier lustruită", "a5a8aa", .38, .68)
IRON_SHADE = material("Brâu lat de fier", "434a51", .48, .55)
RIVET = material("Nituri de alamă mată", "9c7851", .52, .45)
INK = material("Cerneală uscată", "57433d")
PAPER = material("Hârtie de cârpe", "e0cba3")
PAPER_EDGE = material("Hârtie în pliul desfăcut", "f1dfba")
BINDING = material("Ață de mătase afumată", "93765f", .66)
CORD = material("Șnur răsucit de in mătăsos", "aa8b6a", .71)
PEWTER = material("Bumbi din metal alb", "b6a397", .44, .45)
COURT = material("Postav de curte, albastru adânc", "394351")
COURT_EDGE = material("Întăritură de catifea", "323644", .92)
LINING = material("Dos gălbui de mătase", "ad8a6c", .73)
FORT_WRAP = material("Răscroiala mantiei", "722f39")
FORT_BINDING = material("Ață ceruită, vișinie", "9a5453")
LEATHER = material("Piele de vițel unsă", "50372d", .79)
LEATHER_EDGE = material("Muchie tocită de piele", "8f6650")


def surface(name, vertices, faces, mat, smooth=True):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([orient(p) for p in vertices], [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for polygon in mesh.polygons:
        polygon.use_smooth = smooth
    return obj


def loft(name, rows, mat, *, span=(0, tau), steps=48, ripple=0, caps=False):
    """Foi definite prin (y, semilățime, semiadâncime, centru z, centru x)."""
    closed = span == (0, tau)
    columns = steps if closed else steps + 1
    vertices = []
    for row_index, (height, width, depth, offset, x0) in enumerate(rows):
        for j in range(columns):
            angle = span[0] + (span[1] - span[0]) * j / steps
            fold = 1 + ripple * (sin(7 * angle + .48 * row_index) + .32 * sin(13 * angle))
            vertices.append((x0 + width * sin(angle) * fold, height, offset + depth * cos(angle) * fold))
    faces = []
    for i in range(len(rows) - 1):
        for j in range(steps):
            a, b = i * columns + j, i * columns + (j + 1) % columns
            faces.append((a, b, b + columns, a + columns))
    if caps:
        faces.extend([tuple(reversed(range(columns))), tuple(range(len(vertices) - columns, len(vertices)))])
    return surface(name, vertices, faces, mat)


def cord(name, points, radii, mat, sides=7):
    points = [Vector(point) for point in points]
    if isinstance(radii, (int, float)):
        radii = [radii] * len(points)
    vertices = []
    faces = []
    for i, point in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        axis = Vector((0, 0, 1)) if abs(tangent.z) < .85 else Vector((0, 1, 0))
        transverse = tangent.cross(axis).normalized()
        normal = tangent.cross(transverse)
        for j in range(sides):
            angle = tau * j / sides
            vertices.append(point + (transverse * cos(angle) + normal * sin(angle)) * radii[i])
    for i in range(len(points) - 1):
        for j in range(sides):
            a, b = i * sides + j, i * sides + (j + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.extend([tuple(reversed(range(sides))), tuple(range(len(vertices) - sides, len(vertices)))])
    return surface(name, vertices, faces, mat)


def bead(name, location, scale, mat):
    x, y, z = location
    width, height, depth = scale
    rows = []
    for i in range(9):
        angle = -pi / 2 + .001 + i * (pi - .002) / 8
        rows.append((y + height * sin(angle), width * cos(angle), depth * cos(angle), z, x))
    return loft(name, rows, mat, steps=12, caps=True)


def ring(name, row, wire, mat, *, ripple=0):
    y, width, depth, z, x = row
    points = [(x + width * sin(tau * i / 80), y + ripple * sin(11 * tau * i / 80),
               z + depth * cos(tau * i / 80)) for i in range(81)]
    cord(name, points, wire, mat)


def grooming():
    # The tapered jawline rides below the native lips and ends above the neck.
    rows = [
        (-.049,.032,.034,.044,.002),(-.040,.054,.047,.045,.002),
        (-.030,.068,.058,.044,.002),(-.020,.078,.073,.035,.001),
        (-.010,.084,.085,.028,0),(.000,.080,.086,.027,0),
        (.008,.064,.083,.027,-.001),
    ]
    loft("Conturul bărbii de la bărbie", rows, HAIR, span=(-1.68,1.68), steps=42, ripple=.015)
    for j in range(34):
        a = -.97 + j * 1.94 / 33 + RANDOM.uniform(-.019,.019)
        cord("Striație pieptănată", [
            (.061*sin(a),.007-.005*abs(a),.027+.084*cos(a)),
            (.078*sin(a+.023),-.013,.031+.084*cos(a)),
            (.057*sin(a+.046),-.038+RANDOM.uniform(-.004,.003),.045+.049*cos(a+.02))
        ], [.00035,.00085,.00025], SILVER if j % 5 == 0 else ASH, sides=5)

    for side in (-1, 1):
        for j in range(9):
            step = j * .0031
            cord("Tâmpla scurtă cu fire cărunte", [
                (side * (.102 + step * .69), .200 + .006 * sin(j), .089 - step * .40),
                (side * (.112 + step * .63), .171, .076 - step * .68),
                (side * (.111 + step * .64), .149, .062 - step * .77),
                (side * (.114 + step * .42), .121 + j * .0034 + side * .004, .054 - step * .63)
            ], [.0022, .0027, .0019, .0005], [HAIR, ASH, SILVER][j % 3], 6)

        for j in range(7):
            step = j * .004
            cord("Șuvițe scurte întoarse spre ceafă", [
                (side*(.114+step*.45),.153,.076-step),
                (side*(.125+step*.20),.105,.050-step),
                (side*(.121+step*.23),.065+.40*step,.026-step),
                (side*(.108+step*.33),.047+.47*step,-.001-step)
            ], [.003,.004,.003,.0004], [HAIR,ASH,HAIR,HAIR][j%4], 6)


def cap():
    band = [
        (.198,.151,.149,-.006,-.003), (.207,.162,.159,-.004,-.003),
        (.234,.167,.165,-.002,-.003), (.270,.167,.167,-.002,-.004),
        (.301,.161,.163,-.001,-.004), (.309,.153,.154,-.005,-.006)
    ]
    loft("Bandă răsfrântă de miel", band, FUR, ripple=.019)
    crown = [
        (.270,.154,.157,-.006,-.005), (.319,.157,.157,-.010,-.007),
        (.362,.146,.137,-.017,-.010), (.398,.108,.107,-.020,-.017),
        (.424,.064,.063,-.025,-.023), (.437,.006,.006,-.028,-.026)
    ]
    loft("Calotă moale din șase foi", crown, CAP, ripple=.029, caps=True)
    for a in range(6):
        angle = tau * a / 6 + .13
        path = [(x + w * sin(angle) * 1.026, y, z + d * cos(angle) * 1.026)
                for y, w, d, z, x in crown[1:]]
        cord("Cusătură de calotă", path, [.0015,.0013,.0011,.00085,.0004], CAP_SEAM)
    for y, width, depth, z, x in band[1:-1]:
        count = 32
        for j in range(count):
            angle = tau * (j + RANDOM.uniform(-.34, .34)) / count
            at = (x + (width - .002) * sin(angle), y + RANDOM.uniform(-.010, .010),
                  z + (depth - .002) * cos(angle))
            bead("Buclă scurtă de blană", at, (.0058,.0076,.0050), FUR_LIGHT if j % 5 == 0 else FUR_DARK)
    ring("Cusătura de la baza căciulii", band[1], .003, FUR_LIGHT, ripple=.0016)
    # Director fix (court.head only): 47 -> 32 curls per band row. Burn the draws the
    # 15 dropped curls made in the artist's run (2 per curl, 4 rows) so the later exports
    # (coif, pridvor, zid) keep the artist's original random sequence byte for byte.
    for _ in range(2 * (47 - count) * len(band[1:-1])):
        RANDOM.random()


def helmet():
    rows = [
        (.184,.150,.146,.000,.000), (.203,.151,.149,.000,.000),
        (.235,.146,.141,-.003,.000), (.278,.123,.119,-.003,.000),
        (.328,.091,.086,-.005,.000), (.376,.056,.055,-.007,.000),
        (.407,.023,.024,-.009,.000), (.416,.009,.009,-.010,.000)
    ]
    loft("Coif de zid cu patru foi", rows, IRON, ripple=.016, caps=True)
    loft("Brâu nituit peste căptușeală", [
        (.176,.151,.147,.002,0), (.185,.156,.151,.001,0),
        (.208,.154,.151,.001,0), (.216,.149,.145,.000,0)
    ], IRON_SHADE)
    ring("Muchia rotunjită a brâului", (.183,.154,.151,.001,0), .0033, STEEL)
    for j in range(16):
        a = tau * (j + .5) / 16
        bead("Nit de margine", (.154*sin(a),.197,.153*cos(a)), (.0043,.0043,.0043), RIVET)
    for angle in (.18, .18 + pi/2, .18 + pi, .18 + 3*pi/2):
        course = [(w*sin(angle)*1.017,y,z+d*cos(angle)*1.017) for y,w,d,z,_ in rows[2:]]
        cord("Cusătura forjată a foilor", course, [.0033,.0033,.003,.0026,.0021,.0013], IRON_SHADE)
    bead("Vârf tocit", (0,.413,-.010), (.016,.012,.016), STEEL)
    # The native nasal already covers the central brow line. Refine its edges in place.
    for side in (-1, 1):
        cord("Muchie apărătoare nazală", [(side*.011,.188,.150),(side*.012,.155,.145),
             (side*.013,.120,.142),(side*.011,.088,.141)], [.003,.0024,.0018,.0012], IRON_SHADE)


def letter(court):
    # The lower part sits behind the lip of the pocket; it is an unsealed folded sheet.
    x = -.116 if court else -.105
    y = .218 if court else .188
    z = .212 if court else .176
    coordinates = [
        (-.034,-.039,.000), (.032,-.039,-.007), (.050,.021,-.012),
        (.022,.042,-.010), (-.046,.048,.001), (-.017,.006,.003),
    ]
    points = [(x+dx,y+dy,z+dz) for dx,dy,dz in coordinates]
    back = [(px,py,pz-.0043) for px,py,pz in points]
    paper_faces = [(0,1,5),(1,2,5),(2,3,5),(3,4,5),(4,0,5)]
    surface("Hârtie îndoită în trei", points+back, paper_faces+[
        tuple(i+6 for i in reversed(face)) for face in paper_faces
    ]+[(j,(j+1)%5,(j+1)%5+6,j+6) for j in range(5)], PAPER, False)
    surface("Colț întors către lumină", [
        points[2], points[3], (x+.019,y+.025,z+.0015), (x+.040,y+.016,z+.003)
    ], [(0,1,2,3)], PAPER_EDGE, False)
    cord("Muchia pliului", [points[4], (x-.002,y+.034,z+.0008), points[3]], .0012, PAPER_EDGE)
    for i in range(3):
        cord("Urme de cerneală la muchie", [
            (x-.037 + .006*i,y+.035-.009*i,z+.0028),
            (x-.020 + .007*i,y+.034-.009*i,z+.0025),
            (x-.011 + .006*i,y+.032-.009*i,z+.0023)
        ], [.0005,.00075,.0003], INK, sides=5)
    pocket = COURT_EDGE if court else LEATHER
    surface("Buzunar suprapus cu gură căptușită", [
        (x-.063,y+.006,z-.006), (x-.031,y+.000,z+.010),
        (x+.019,y-.001,z+.010), (x+.054,y+.003,z-.010),
        (x+.052,y-.057,z-.015), (x+.019,y-.069,z+.001),
        (x-.030,y-.068,z+.003), (x-.057,y-.048,z-.010),
        (x-.001,y-.033,z+.015)
    ], [(j,(j+1)%8,8) for j in range(8)], pocket)
    cord("Gura buzunarului", [(x-.063,y+.006,z-.005),(x-.031,y,z+.012),
         (x+.019,y-.001,z+.012),(x+.054,y+.003,z-.009)], .003, BINDING if court else LEATHER_EDGE)
    for i in range(7):
        dx = -.046 + i * .013
        cord("Tighele de întărire", [(x+dx,y-.058,z+.003),(x+dx+.006,y-.057,z+.003)], .00085,
             BINDING if court else LEATHER_EDGE, sides=5)
    # Return edges bury inside the coat or the canonical tunic.
    surface("Întoarcerea buzunarului spre haină", [
        (x-.063,y+.006,z-.006), (x-.057,y-.048,z-.010),
        (x-.030,y-.068,z+.003),(x+.019,y-.069,z+.001),
        (x+.052,y-.057,z-.015),(x+.054,y+.003,z-.010),
        (x-.056,y+.002,z-.065),(x-.043,y-.059,z-.064),
        (x+.039,y-.064,z-.058),(x+.044,y+.002,z-.058)
    ], [(0,1,7,6),(1,2,3,4,8,7),(4,5,9,8)], pocket, False)


def court_coat():
    rows = [
        (-.465,.249,.191,-.009,-.005), (-.439,.254,.192,-.008,-.002),
        (-.320,.246,.185,-.011,0),(-.191,.227,.177,-.003,0),
        (-.078,.202,.167,.006,0), (.054,.219,.190,.007,0),
        (.153,.218,.193,.015,0),(.261,.231,.204,.014,0),
        (.377,.244,.223,.009,0),(.428,.243,.218,.005,0),(.466,.233,.190,.003,0),
        (.528,.212,.170,-.007,0),(.572,.159,.133,-.006,0),
        (.599,.118,.115,-.004,0),(.618,.079,.070,-.005,0)
    ]
    # Poalele au șliț în față. Forma păstrează loc în jurul coapselor.
    loft("Stofă de audiență cu poale în clini", rows[:6], COURT, span=(.23,tau-.18), ripple=.017)
    loft("Fața hainei trecute peste piept", rows[5:], COURT, ripple=.017)
    loft("Căptușeală întoarsă sub tiv", [
        (y-.003,w-.004,d-.005,z,x) for y,w,d,z,x in rows[:2]
    ], LINING, span=(.23,tau-.18), ripple=.017)
    for angle in (.23,-.18):
        path = [(w*sin(angle),y,z+d*cos(angle)) for y,w,d,z,_ in rows[:6]]
        cord("Cant de catifea pe despicătură", path, .006, COURT_EDGE)
        cord("Fir subțire pe cant", [(x,y,z+.004) for x,y,z in path], .00165, BINDING)
    placket = [(x+.034+.006*sin(y*5),y,z+d+.002) for y,_,d,z,x in rows[5:]]
    cord("Cantul asimetric al închiderii", placket, .0075, COURT_EDGE)
    cord("Paspoal cusut", [(x+.007,y,z+.006) for x,y,z in placket], .0024, BINDING)

    collar = [
        (.565,.116,.107,-.003,0),(.595,.097,.083,-.003,0),
        (.621,.079,.068,-.002,0),(.637,.073,.064,-.002,0)
    ]
    loft("Guler scund dublat", collar, COURT_EDGE, span=(.56,tau-.69), steps=36)
    y,w,d,z,x = collar[-1]
    cord("Tiv de mătase de jur împrejurul gulerului", [
        (x+w*sin(a),y,z+d*cos(a)) for a in [.56+i*(tau-.69-.56)/54 for i in range(55)]
    ], .0032, BINDING)
    for k,(y,z) in enumerate([(.340,.231),(.392,.236),(.446,.211),(.498,.185)]):
        for offset in (-.003,.003):
            left = -.027+.005*k
            right = .073-.003*k
            cord("Găitan dublu prins de stofă", [
                 (left,y+offset,z-.003),(left+.016,y+offset+.006,z+.004),
                 (.025,y+offset+.009,z+.007),(.057,y+offset+.004,z+.004),
                 (right,y+offset,z-.001)
            ], [.0022,.0027,.0027,.0026,.0022], CORD)
        bead("Bumb rotunjit din metal alb", (.055,y+.004,z+.009), (.008,.008,.006), PEWTER)

    # Medalion peste locul insignei originale, cu aceeași siluetă romboidală.
    # The reinforcement follows the chest and covers the rim of the original badge
    # at grazing angles. Its perimeter crosses back through the wool shell.
    surface("Întăritură sub insignă", [
        (-.175,.423,.157),(-.160,.392,.173),(-.111,.376,.194),(-.050,.405,.212),
        (-.045,.466,.199),(-.102,.503,.163),(-.152,.490,.155),(-.18,.453,.150),
        (-.153,.437,.181),(-.092,.437,.217)
    ], [(0,1,8),(1,2,8),(2,9,8),(2,3,9),(3,4,9),(4,5,9),(5,6,9),
        (6,8,9),(6,7,8),(7,0,8)], COURT)
    badge_x, badge_y, badge_z = -.105,.439,.208
    corners = [(badge_x-.058,badge_y,badge_z-.015),
               (badge_x,badge_y-.056,badge_z+.002),
               (badge_x+.056,badge_y,badge_z+.022),
               (badge_x,badge_y+.059,badge_z-.018)]
    center = (badge_x,badge_y,badge_z+.012)
    surface("Insignă domnească prinsă de postav",corners+[center],
            [(i,(i+1)%4,4) for i in range(4)], RIVET, False)
    backing = [(x,y,z-.012) for x,y,z in corners]
    surface("Montura joasă a insignei",corners+backing,
            [(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)], RIVET, False)
    cord("Muchie de medalion",corners+[corners[0]],.0019,PEWTER)
    for x,height in [(-.013,.018),(0,.026),(.013,.018)]:
        cord("Semnul cu trei crestături",[(badge_x+x,badge_y-height/2,badge_z+.015),
             (badge_x+x,badge_y+height/2,badge_z+.016)],.0026,PEWTER)
    letter(True)


def fort_coat():
    neck = [
        (.530,.177,.153,-.011,.003),(.549,.164,.149,-.008,.003),
        (.576,.141,.129,-.006,.002),(.601,.113,.111,-.004,.002),
        (.624,.083,.077,-.004,.001),(.635,.072,.062,-.002,0)
    ]
    loft("Dublură de postav sub mantia de drum", neck, FORT_WRAP, span=(-1.53,1.42), steps=38, ripple=.013)
    for angle in (-1.53,1.42):
        cord("Răscroială cusută de mână", [(w*sin(angle),y,z+d*cos(angle))
             for y,w,d,z,_ in neck], .0037, FORT_BINDING)
    cord("Tivul curbat de sub guler",[
        (.178*sin(a),.530+.021*(1-cos(a)),-.009+.153*cos(a))
        for a in [-1.51+i*.087 for i in range(34)]
    ], .0024, FORT_BINDING)
    for j in range(11):
        a = -.91 + .171*j
        cord("Împunsături pe marginea mantiei", [
             (.121*sin(a),.594,-.004+.118*cos(a)),(.121*sin(a+.042),.597,-.004+.118*cos(a+.042))
         ], .0013, BINDING, sides=5)
    letter(False)


def export(name, build):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    build()
    for obj in bpy.context.collection.objects:
        mesh = bmesh.new()
        mesh.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
        mesh.to_mesh(obj.data)
        mesh.free()
        obj.select_set(False)
    # Join by material after applying the local construction to one origin.
    # This keeps the strand and stitch details from creating separate scene nodes.
    for mat in bpy.data.materials:
        group = [obj for obj in bpy.context.collection.objects if obj.data.materials[0] == mat]
        if len(group) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for obj in group:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
        group[0].name = mat.name
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINATION / name), export_format="GLB",
        export_yup=True, export_animations=False, export_cameras=False, export_lights=False
    )


def head_court():
    grooming()
    cap()


def head_fort():
    grooming()
    helmet()


if __name__ == "__main__":
    export("caciula.glb", head_court)
    export("coif.glb", head_fort)
    export("pridvor.glb", court_coat)
    export("zid.glb", fort_coat)
