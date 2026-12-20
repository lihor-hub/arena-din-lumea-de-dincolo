"""Geometrie originală Oprea. Rulare cu Python care are modulul bpy."""
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector


DESTINATION = Path(__file__).resolve().parent


def material(name, color, roughness=.87, metal=0):
    def linear(channel):
        return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4

    paint = bpy.data.materials.new(name)
    paint.use_backface_culling = False
    paint.use_nodes = True
    shader = paint.node_tree.nodes.get("Principled BSDF")
    rgb = [linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return paint


class Piece:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.paints = []
        self.face_paints = []
        self.smooth = []

    def grid(self, rows, paint, *, wrap=False, caps=False, smooth=True, reverse=False):
        first = len(self.vertices)
        width = len(rows[0])
        self.vertices.extend(vertex for row in rows for vertex in row)
        count = width if wrap else width - 1
        for row in range(len(rows) - 1):
            for i in range(count):
                bottom = first + row * width
                j = (i + 1) % width
                self.face((bottom + i, bottom + j, bottom + j + width, bottom + i + width),
                          paint, smooth, reverse)
        if caps:
            last = first + (len(rows) - 1) * width
            self.face(range(first + width - 1, first - 1, -1), paint, False, reverse)
            self.face(range(last, last + width), paint, False, reverse)

    def face(self, indices, paint, smooth, reverse):
        if paint not in self.paints:
            self.paints.append(paint)
        self.faces.append(tuple(reversed(indices)) if reverse else tuple(indices))
        self.face_paints.append(self.paints.index(paint))
        self.smooth.append(smooth)

    def cord(self, points, radii, paint, *, depth=1, sides=8):
        if isinstance(radii, (float, int)):
            radii = [radii] * len(points)
        rows = []
        for i, point in enumerate(map(Vector, points)):
            tangent = Vector(points[min(i + 1, len(points) - 1)]) - Vector(points[max(0, i - 1)])
            tangent.normalize()
            reference = Vector((0, 0, 1)) if abs(tangent.z) < .85 else Vector((0, 1, 0))
            cross = tangent.cross(reference).normalized()
            normal = tangent.cross(cross).normalized()
            rows.append([
                point + radii[i] * (cos(k * tau / sides) * cross + depth * sin(k * tau / sides) * normal)
                for k in range(sides)
            ])
        self.grid(rows, paint, wrap=True, caps=True)

    def save(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        mesh.update()
        for paint in self.paints:
            mesh.materials.append(paint)
        for polygon, index, smooth in zip(mesh.polygons, self.face_paints, self.smooth):
            polygon.material_index = index
            polygon.use_smooth = smooth
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(DESTINATION / f"{name}.glb"),
                                  export_format="GLB", use_selection=True,
                                  export_animations=False, export_cameras=False,
                                  export_lights=False)
        bpy.data.objects.remove(obj, do_unlink=True)


def ellipse(y, width, depth, offset=0, center=0, wave=0, count=48):
    return [(center + width * sin(a), y + wave * cos(a + .45), offset + depth * cos(a))
            for a in (i * tau / count for i in range(count))]


def head():
    iron = material("Fier afumat, ciocănit", "55504d", .58, .62)
    band = material("Margine de fier tocită", "79716a", .62, .52)
    seam = material("Îmbinare bătută", "414147", .73, .42)
    rivet = material("Capete de nit pilite", "928271", .66, .52)
    skin = material("Piele deasupra obrazului", "bf815e", .92)
    beard = material("Barbă castanie tunsă", "44291d")
    hair = material("Șuvițe la coif", "4b3023")
    grey = material("Fire la tâmple", "776053")
    part = Piece()

    # Calota acoperă marginea coifului de bază. Muchia înclinată rămâne peste sprâncene.
    crown = [
        ellipse(.191, .146, .146, wave=.002),
        ellipse(.208, .150, .150, wave=.003),
        ellipse(.225, .153, .149, -.004, wave=.005),
        ellipse(.263, .145, .140, -.007, wave=.005),
        ellipse(.303, .130, .126, -.009, -.002),
        ellipse(.347, .107, .106, -.015, -.004),
        ellipse(.383, .078, .080, -.011, -.004),
        ellipse(.405, .040, .040, -.010, -.004),
        ellipse(.415, .012, .012, -.012, -.004),
    ]
    part.grid(crown, iron, wrap=True, caps=True)
    part.grid([
        ellipse(.181, .144, .146, wave=.002),
        ellipse(.186, .151, .153, wave=.002),
        ellipse(.202, .156, .155, wave=.003),
        ellipse(.224, .155, .152, -.002, wave=.005),
        ellipse(.230, .152, .148, -.003, wave=.005),
    ], band, wrap=True)
    for direction in [-1, 1]:
        part.cord([(direction * .100, .223, .119), (direction * .087, .279, .110),
                   (direction * .066, .333, .091), (direction * .040, .379, .045),
                   (direction * .008, .410, .012)],
                  [.0032, .0030, .0029, .0023, .0011], seam)
    for i in range(10):
        a = (i + .5) * tau / 10
        x, z = .155 * sin(a), .155 * cos(a)
        part.cord([(x*.989, .207+.003*cos(a), z*.989),
                   (x*1.014, .207+.003*cos(a), z*1.014),
                   (x*1.028, .207+.003*cos(a), z*1.028)], [.0048, .0044, .0028], rivet)
    # Punte nazală continuă, îngustată între ochi.
    bridge = [
        (.055, .007, .143), (.060, .014, .147), (.077, .013, .155),
        (.097, .012, .166), (.11, .012, .159), (.138, .012, .153),
        (.163, .014, .153), (.184, .018, .155), (.211, .022, .158), (.225, .019, .155)
    ]
    part.grid([
        [(-w, y, .115), (-w, y, z-.004), (-w*.57, y, z), (0, y, z+.003),
         (w*.57, y, z), (w, y, z-.004), (w, y, .115), (0, y, .113)]
        for y, w, z in bridge
    ], band, wrap=True, caps=True)

    # Pavilionul cu margine rotunjită și scobitură la intrarea în conduct.
    ear_bowl = material("Umbră în pavilion", "a46a4f", .91)
    for side in (-1, 1):
        reach = .002 if side == -1 else 0
        ear = []
        for radius, position in [(1.0,.130),(.96,.143),(.83,.152),(.65,.151),
                                 (.49,.146),(.27,.143),(.022,.143)]:
            row = []
            for i in range(24):
                angle = tau*i/24
                height = .111 + .031*radius*sin(angle)
                depth = .028 + radius*(.016*cos(angle)-.007*sin(angle))
                row.append((side*(position + reach + .003*radius*cos(angle)), height, depth))
            ear.append(row)
        part.grid(ear[:5], skin, wrap=True, reverse=side == 1)
        part.grid(ear[4:], ear_bowl, wrap=True, reverse=side == 1)
        part.cord([(side*(x+reach),y,z) for x,y,z in [
            (.144,.104,.037),(.149,.111,.038),(.149,.118,.033),
            (.146,.122,.028)]], [.0014,.0021,.002,.0012], skin, depth=.78)

        # Perciunii au volum continuu, cu o margine ușor neregulată spre maxilar.
        rows = [(.052,.122,.045,.005,.008),(.066,.132,.047,.007,.013),
                (.090,.138,.051,.007,.014),(.119,.137,.057,.008,.017),
                (.149,.132,.062,.010,.019),(.178,.123,.064,.012,.022),
                (.191,.115,.065,.008,.014)]
        part.grid([
            ellipse(y, w, d, z, side*x, count=18) for y,x,z,w,d in rows
        ], hair, wrap=True, caps=True)
        for i in range(3 if side < 0 else 2):
            shift = i*.004
            part.cord([(side*.141,.166+shift,.071+shift),
                       (side*.146,.148+shift,.071+shift),
                       (side*.150,.127+shift,.070+shift),
                       (side*.150,.114+shift,.065+shift)],
                      [.00045,.0011,.0011,.00045], grey, depth=.55)

        # La colțul mandibulei, creșterea urmărește marginea bărbii de bază.
        part.cord([(side*.133,.045,.040),(side*.140,.020,.049),
                   (side*.128,.003,.065),(side*.108,-.011,.086),
                   (side*.086,-.024,.095)],
                  [.003,.009,.010,.009,.002], beard, depth=.72)
        for i in range(2):
            shift = i*.003
            part.cord([(side*(.142+shift), .018, .060-shift),
                       (side*(.130+shift), .005, .072-shift),
                       (side*(.109+shift), -.010, .092-shift)],
                      [.0005,.0013,.0005], grey if side < 0 and i == 0 else hair)
    part.save("coif-si-obraz")


def torso():
    wool = material("Postav închis de strajă", "42363e")
    fold = material("Dosul postavului", "392d37")
    edge = material("Tiv lustruit de purtare", "53444e")
    black = material("Ață închisă de soc", "30252d")
    pale = material("Fir de in cruțat de vopsea", "bcad89")
    bone = material("Bumb de os mat", "8e7c61", .76)
    leather = material("Curea de piele unsă", "604d43", .79)
    binding = material("Muchie de piele brună", "423631", .88)
    buckle = material("Cataramă de fier mat", "847762", .68, .47)
    part = Piece()

    # Foi încrucișate sub cureaua existentă, cu câte un clin la marginea de jos.
    profiles = [
        (.096,.168,.159,.107), (.112,.174,.159,.100), (.178,.193,.165,.105),
        (.230,.205,.178,.105), (.294,.223,.201,.082), (.355,.227,.202,.078),
        (.413,.222,.190,.075), (.476,.211,.167,.072), (.527,.185,.134,.068),
        (.559,.161,.119,.053), (.585,.121,.106,.056), (.602,.081,.090,.055)
    ]

    def panel(profile, u):
        y, width, front, edge_depth = profile
        x = width*u + .013*(y-.31)
        z = edge_depth + (front-edge_depth)*sqrt(max(0, 1-u*u))
        z += (.003*sin(19*u+7*y)+.0023*sin(33*u-5*y)) * (1-u*u)
        return x, y+.005*sin(4*u)*max(0, .36-y), z

    part.grid([[panel(p, i/16) for i in range(-16, 17)] for p in profiles], wool)
    for side in [-1, 1]:
        part.cord([panel(profile, side*.98) for profile in profiles], .004, fold, depth=.70)

    def fitted(u, height, lift):
        for lower, upper in zip(profiles, profiles[1:]):
            if height <= upper[0]:
                t = (height-lower[0])/(upper[0]-lower[0])
                x,y,z = panel(tuple(a*(1-t)+b*t for a,b in zip(lower,upper)),u)
                return x,y,z+lift
        return panel(profiles[-1],u)

    # Baldricul urmează cureaua veche peste foile suprapuse.
    strap = [
        [fitted(-.83 + 1.65*i/24 + k*.025, .180 + .282*i/24 - k*.0065, .012)
         for k in range(-4, 5)] for i in range(25)
    ]
    part.grid(strap, leather)
    for j in (0, -1):
        part.cord([row[j] for row in strap], .0028, binding, depth=.74)
    buckle_ring = [fitted(u,y,.020) for u,y in [
        (.36,.390),(.53,.357),(.71,.389),(.53,.427),(.36,.390)]]
    part.cord(buckle_ring, .0044, buckle, depth=.75)
    part.cord([fitted(.54,.372,.021),fitted(.48,.408,.022)],.0026,buckle)

    # Margine de suprapunere, devenită buză ridicată deasupra pieptului.
    overlap = [(*panel(p, .18 + .37*sin((p[0]-.10)*3.1))[:2],
                panel(p, .18 + .37*sin((p[0]-.10)*3.1))[2]+.006)
               for p in profiles]
    part.cord(overlap, [.0025]+[.005]*10+[.003], edge, depth=.74)
    for i in (2, 7):
        x,y,z = overlap[i]
        part.cord([(x-.039,y+.014,z+.001),(x-.024,y+.006,z+.010),
                   (x-.004,y-.002,z+.011),(x+.003,y+.000,z+.004)],
                  [.0015,.0031,.0032,.0012], black)
        part.cord([(x-.012,y-.003,z+.007),(x-.009,y-.003,z+.016),
                   (x-.005,y-.003,z+.018)], [.006,.007,.004], bone)

    # Guler oblic dublat, cu despărțitură laterală. Firul intră sub muchia moale.
    angles = [-.10 + i*5.94/36 for i in range(37)]
    collar = [
        [(sin(a)*w, y - .018*cos(a+.35), cos(a)*d + shift) for a in angles]
        for y,w,d,shift in [(.586,.092,.079,.003),(.607,.088,.075,.005),
                            (.638,.077,.068,.004),(.656,.070,.062,.003),
                            (.660,.065,.060,.002),(.644,.063,.056,.003)]
    ]
    part.grid(collar, fold)
    part.cord(collar[3], .0031, edge)
    facing = [(-.081,.604,.060),(-.088,.586,.082),(-.097,.557,.108),
              (-.103,.534,.123),(-.112,.517,.122)]
    part.cord(facing, [.004,.011,.014,.013,.003], fold, depth=.56)
    part.cord([(-.097,.564,.113),(-.105,.552,.117),(-.111,.544,.119),
               (-.114,.539,.118),(-.110,.537,.121),(-.106,.546,.122)],
              [.0007,.0020,.0020,.0020,.0014,.0007], pale)
    for i in range(12):
        a = -.03 + i*.12
        run = [(sin(a-.025)*.080,.630-.016*cos(a),cos(a-.025)*.072+.005),
               (sin(a)*.078,.634-.015*cos(a),cos(a)*.072+.006),
               (sin(a+.024)*.077,.636-.014*cos(a),cos(a+.024)*.070+.005)]
        part.cord(run, [.0006,.0016,.0006], black)
    part.save("piept-si-guler")


def cuff():
    wool = material("Manșeta de postav", "39323e")
    edge = material("Îndoitura tocită", "584b57")
    black = material("Ață închisă de soc", "2f262f")
    linen = material("Căptușeală de pânză", "c6b797", .93)
    part = Piece()
    # Inelul se montează pe cot, deasupra încheieturii. Pânza e vizibilă pe dosul buzei.
    lip = [
        (-.202,.074,.078,.008),(-.216,.079,.079,.011),
        (-.245,.074,.073,.009),(-.263,.069,.069,.007),
        (-.276,.065,.065,.005),(-.285,.060,.060,.004)
    ]
    part.grid([ellipse(y,w,d,z,wave=.003) for y,w,d,z in lip], wool, wrap=True, reverse=True)
    part.grid([
        ellipse(-.272,.068,.069,.006,wave=.003),
        ellipse(-.279,.065,.066,.005,wave=.003),
        ellipse(-.286,.061,.061,.004,wave=.003),
    ], edge, wrap=True, reverse=True)
    part.grid([
        ellipse(-.286,.061,.061,.004,wave=.003),
        ellipse(-.289,.057,.056,.004,wave=.003),
        ellipse(-.277,.052,.051,.003,wave=.003),
    ], linen, wrap=True)
    for i in range(27):
        a = i*tau/27

        def stitch(angle, y, w, d):
            return w*sin(angle), y+.003*cos(angle+.45), .007+d*cos(angle)

        part.cord([stitch(a-.055,-.256,.073,.075),
                   stitch(a,-.260,.074,.076),
                   stitch(a+.055,-.264,.072,.074)],
                  [.00085,.00165,.00085], black, depth=.71)
    # Întărirea are pas neregulat, unde mâneca se freacă de încheietură.
    for i in range(5):
        a = -.43 + i*.145
        part.cord([(sin(a)*.076,-.228-.002*(i%2),.010+cos(a)*.079),
                   (sin(a+.018)*.077,-.232,.010+cos(a+.018)*.080),
                   (sin(a+.039)*.076,-.236,.010+cos(a+.039)*.077)],
                  [.0006,.0018,.0006], edge)
    part.save("manseta-intoarsa")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    head()
    torso()
    cuff()
