"""Original model for Grigore. Run with the local Blender Python environment."""
from math import asin, cos, exp, pi, sin, sqrt, tau
from pathlib import Path
from random import Random

import bpy
import numpy as np
from mathutils import Vector

OUT = Path(__file__).parent / "assets"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = "METRIC"
bpy.context.preferences.filepaths.save_version = 0
rng = Random(23)


def xy_z(x, y, z):
    """Game space +Y up, +Z toward the visitor. Blender +Z up."""
    return x, -z, y


def material(name, roughness, specular):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Specular IOR Level"].default_value = specular
    rgb = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    rgb.layer_name = "Pigment"
    mat.node_tree.links.new(rgb.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


skin_mat = material("Piele · mată", .84, .19)
hair_mat = material("Păr şi sprâncene", .78, .23)
white_mat = material("Scleră", .47, .28)
iris_mat = material("Iris căprui", .39, .31)
cloth_mat = material("Pânză ceruită", .92, .17)
skin = (.65, .427, .313)


class Piece:
    def __init__(self):
        self.points, self.faces, self.colors = [], [], []

    def grid(self, rows, columns, point, pigment, wrap=False, reverse=False):
        start = len(self.points)
        for i in range(rows):
            for j in range(columns):
                u, v = i / (rows - 1), j / (columns if wrap else columns - 1)
                p = point(u, v)
                self.points.append(p)
                self.colors.append(pigment(p, u, v) if callable(pigment) else pigment)
        for i in range(rows - 1):
            for j in range(columns if wrap else columns - 1):
                a, b = start + i * columns + j, start + i * columns + (j + 1) % columns
                face = (a, b, b + columns, a + columns)
                self.faces.append(face[::-1] if reverse else face)

    def loft(self, center, section, color, sides=10, cap=True):
        """Tube around a centerline with a separately sized elliptical section."""
        frames = []
        for i, p in enumerate(center):
            axis = Vector(center[min(i + 1, len(center) - 1)]) - Vector(center[max(0, i - 1)])
            axis.normalize()
            right = axis.cross(Vector((0, 0, 1))).normalized()
            if right.length < .1:
                right = axis.cross(Vector((0, 1, 0))).normalized()
            frames.append((Vector(p), right, axis.cross(right)))

        def surface(u, v):
            i = round(u * (len(center) - 1))
            p, x, z = frames[i]
            return tuple(p + section[i][0] * cos(tau * v) * x + section[i][1] * sin(tau * v) * z)

        start = len(self.points)
        self.grid(len(center), sides, surface, color, wrap=True)
        if cap:
            self.faces.extend((tuple(range(start + sides - 1, start - 1, -1)),
                               tuple(range(len(self.points) - sides, len(self.points)))))

    def make(self, name, material, origin=(0, 0, 0)):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([xy_z(*(Vector(p) - Vector(origin))) for p in self.points], [], self.faces)
        mesh.update()
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        colors = mesh.color_attributes.new(name="Pigment", type="BYTE_COLOR", domain="POINT")
        for point, color in zip(colors.data, self.colors):
            point.color_srgb = (*[max(0, min(1, c)) for c in color], 1)
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = xy_z(*origin)
        return obj


def tint(rgb, gain=1, delta=(0, 0, 0)):
    return tuple(c * gain + d for c, d in zip(rgb, delta))


def gaussian(x, y, x0, y0, sx, sy):
    return exp(-((x - x0) / sx)**2 - ((y - y0) / sy)**2)


# Lower neck, mandibular angles, zygoma, temples, forehead and cranium.
# Height, half width, anterior depth, posterior depth, central depth.
PROFILE = np.array([
    (-.040, .043, .048, .052, -.020), (.006, .041, .041, .052, -.019),
    (.026, .048, .048, .062, -.011), (.043, .062, .069, .073, -.006),
    (.064, .069, .067, .079, -.002), (.083, .071, .068, .084, -.001),
    (.104, .076, .071, .087, .001), (.128, .075, .072, .091, .000),
    (.154, .076, .079, .091, -.002), (.178, .077, .081, .087, -.006),
    (.205, .070, .075, .080, -.008), (.226, .053, .058, .065, -.011),
    (.239, .030, .034, .039, -.012), (.245, .001, .002, .002, -.012),
])
SLOPES = np.gradient(PROFILE[:, 1:], PROFILE[:, 0], axis=0)


def section(y):
    i = max(0, min(len(PROFILE) - 2, np.searchsorted(PROFILE[:, 0], y, side="right") - 1))
    a, b = PROFILE[i], PROFILE[i + 1]
    d = b[0] - a[0]
    t = (y - a[0]) / d
    return ((2*t**3 - 3*t*t + 1)*a[1:] + (t**3 - 2*t*t + t)*d*SLOPES[i]
            + (-2*t**3 + 3*t*t)*b[1:] + (t**3 - t*t)*d*SLOPES[i + 1])


def relief(x, y):
    side = abs(x)
    return (
        .012 * gaussian(side, y, .047, .105, .021, .021)   # cheekbone
        - .010 * gaussian(side, y, .048, .073, .021, .022) # below cheekbone
        - .011 * gaussian(side, y, .035, .131, .024, .012) # orbit
        + .011 * gaussian(side, y, .033, .148, .023, .009) # supraorbital ridge
        + .013 * gaussian(x, y, -.001, .128, .013, .029)   # bridge
        + .022 * gaussian(x, y, -.003, .104, .011, .012)   # nose tip
        + .011 * gaussian(side, y, .012, .094, .007, .005) # alae
        - .004 * gaussian(side, y, .009, .089, .005, .0028)
        + .010 * gaussian(x, y, 0, .068, .032, .014)       # orbicularis
        + .010 * gaussian(x, y, 0, .043, .028, .009)       # chin
        - .003 * gaussian(x, y, .001, .081, .004, .008)    # philtrum
        - .0014 * gaussian(side, y, .015 + (.094 - y)*.45, .076, .0027, .017)
        + .0013 * sin(x * 43 + y * 31) * gaussian(x, y, 0, .11, .070, .10)
    )


def surface(y, angle, thickness=0):
    width, anterior, posterior, offset = section(y)
    s, c = sin(angle), cos(angle)
    x = s * (width + thickness)
    z = offset + c * ((anterior if c >= 0 else posterior) + thickness)
    if c > 0:
        z += relief(x, y) * c**.48
    return x, y + .0013*sin(angle)*exp(-((y-.128)/.054)**2), z


def front(x, y):
    width, *_ = section(y)
    return surface(y, asin(max(-1, min(1, x / width))))[2]


def skin_color(p, _u=0, _v=0):
    x, y, z = p
    cheeks = gaussian(abs(x), y, .048, .105, .026, .021)
    under = gaussian(abs(x), y, .037, .119, .025, .009)
    beard = gaussian(x, y, 0, .049, .073, .023)
    nose = gaussian(x, y, -.002, .10, .016, .011)
    variation = .012*sin(x*153.7+y*92.1+z*193)*sin(y*177.3-z*101) + rng.uniform(-.006, .006)
    wrinkles = .024*gaussian(x,y,0,.171+.002*sin(x*60),.049,.0018)
    wrinkles += .031*gaussian(abs(x),y,.055,.125-(abs(x)-.055)*.5,.013,.0016)
    return tint(skin, 1+variation-.12*under-.20*beard-wrinkles,
                (.056*cheeks+.034*nose, -.004*beard, .012*cheeks+.012*beard))


def face():
    patch = Piece()
    patch.grid(69, 68, lambda u, v: surface(-.040+.285*u, tau*v), skin_color, wrap=True)
    for side in (-1, 1):
        # Olive-sized concha, modeled continuous helix, antihelix and lobe.
        def ear(u, v):
            a = tau*v
            y = .117 + .030*u*cos(a)
            z = -.033 + .016*u*sin(a) + .006*u*cos(a)
            ridge = .016*exp(-((u-.74)/.18)**2) + .005*exp(-((u-.37)/.11)**2)
            x = side*(.075 + ridge*(.78+.22*cos(a))-.007*u*u)
            return x, y, z

        patch.grid(11, 24, ear, lambda p, u, v: tint(skin_color(p), .80+.22*u, (.055, -.012, -.012)),
                   wrap=True, reverse=side > 0)
    patch.make("Față", skin_mat)

    lip = Piece()
    for upper in [-1, 1]:
        def mouth(u, v):
            t = 2*v-1
            x = .027*t
            bow = (1-abs(t)**1.8)**.7
            center = .0655+.0024*t*t+.0010*t
            arch = .0054+.0011*sin(t*pi*2)**2
            y = center + upper*bow*u*arch
            z = front(x, y) + bow*(.001+.0018*sin(pi*u))
            return x, y, z

        lip.grid(6, 32, mouth, lambda p, u, v: tint((.44,.248,.199), .80+.30*sin(u*pi/2)),
                 reverse=upper < 0)
    for side in (-1, 1):
        def nostril(u, v):
            ang = tau*v
            x = side*(.009+.0044*u*cos(ang))
            y = .091+.0016*u*sin(ang)-.001*u*cos(ang)
            return x, y, front(x, y)+.0003

        lip.grid(4, 18, nostril, (.26,.125,.095), wrap=True, reverse=side > 0)
    lip.make("BuzeȘiNări", skin_mat)


def eyes(side):
    name = "D" if side == 1 else "S"
    cx, cy = side*.036, .132+side*.0006
    origin = (cx, cy, .066)
    width = .0138

    def eye_surface(dx, dy):
        return .0549 + sqrt(max(.00002, .0148**2 - dx*dx - dy*dy))

    def outline(t, v):
        x = width*t
        arch = max(0, 1-t*t)**.75
        y = .001*t*side + arch*v
        return x, y

    def sclera(u, v):
        x, y = outline(2*v-1, -.0036+.0092*u)
        return cx+x, cy+y, eye_surface(x, y)

    patch = Piece()
    patch.grid(8, 28, sclera, lambda p, u, v: tint((.64,.591,.534), .80+.12*sin(pi*u)+.07*sin(pi*v)),
               reverse=False)
    patch.make("Ochi"+name, white_mat, origin)

    iris = Piece()
    def disc(u, v):
        a = tau*v
        dx, dy = .0055*u*cos(a), .0055*u*sin(a)
        return cx+dx, cy+dy+.0003, eye_surface(dx, dy+.0003)+.00038

    def iris_color(_p, u, v):
        if u < .39:
            return .064,.046,.039
        wave = sin(tau*v*32+u*4) * .15 + sin(tau*v*17-u*6) * .16
        return tint((.39,.28,.16), (.47 if u>.87 else 1.0) + wave)

    iris.grid(10, 42, disc, iris_color, wrap=True, reverse=True)
    iris.make("Iris"+name, iris_mat, origin)

    lids = Piece()
    closed = []
    for s in [-1, 1]:
        def lid(u, v):
            dx, dy = outline(2*v-1, .0056*s if s>0 else -.0036)
            x = cx+dx*(1+.18*u)
            y = cy+dy + s*.0058*u
            z = (eye_surface(dx,dy)+.00045)*(1-u) + (front(x,y)-.0002)*u
            return x, y, z

        for i in range(9):
            u = i/8
            for j in range(33):
                v = j/32
                x,y,z = lid(u,v)
                t = 2*v-1
                dx, dy = outline(t, .0003*s)
                y += (cy+dy-lid(0,v)[1])*(1-u)
                z += (eye_surface(dx,dy)-eye_surface(dx,lid(0,v)[1]-cy))*(1-u)
                closed.append(xy_z(x,y,z))
        lids.grid(9, 33, lid, lambda p, u, v: tint(skin_color(p), .76+.24*u),
                  reverse=s<0)
    lid_mesh = lids.make("Pleoape"+name, skin_mat)
    lid_mesh.shape_key_add(name="Repaus")
    key = lid_mesh.shape_key_add(name="Clipire")
    for vert, p in zip(key.data, closed):
        vert.co = p
    # The closed crease is revealed only when the iris and sclera compress.
    blink = Piece()
    def blink_line(u, v):
        dx, dy = outline(2*v-1, .0006*u)
        x, y = cx+dx, cy+dy
        return x, y, eye_surface(dx, dy)+.0007
    blink.grid(3, 32, blink_line, (.35,.195,.141))
    blink.make("Clipit"+name, skin_mat)


def hair():
    cap = Piece()

    def cap_point(u, v):
        angle = tau*v
        c = max(0, cos(angle))
        hairline = .051 + .145*c**.46 + .006*sin(3*angle+.4) + .004*cos(angle*8)
        y = hairline+(.245-hairline)*u
        thickness = (.003+.004*sin(pi*u)**.7)*(1-.40*max(0, -cos(angle)))
        return surface(y, angle, thickness)

    def cap_color(p, u, v):
        sweep = sin((v+.042*sin(pi*u))*tau*112) * .11 + sin(tau*v*31+u)*.13
        temples = (.38+.36*abs(sin(tau*v)))*(1-u)
        return tint((.23,.174,.137), 1+sweep+.23*rng.random(), (.11*temples,.10*temples,.09*temples))

    cap.grid(22, 72, cap_point, cap_color, wrap=True)
    cap.make("Păr", hair_mat)
    strands = Piece()
    for i in range(188):
        v = (i/188 + .009*rng.random()) % 1
        start = .24*rng.random()
        silver = .22 if rng.random()<.30 else .04
        path = []
        for j in range(5):
            t = j/4
            x,y,z = cap_point(start+t*(.15+.19*(i%7)/6), (v+.055*t) % 1)
            path.append((x*1.012,y+.0017*sin(pi*t),z*1.018))
        strands.loft(path, [(.00040,.00032)]*4+[(.00012,.00012)],
                     (.21+silver,.156+silver,.121+silver), 4, cap=False)
    for side in (-1, 1):
        for i in range(40):
            f = rng.random()
            x = side*(.019+.041*f)
            y = .150+.006*sin(pi*f)-.004*f+rng.uniform(-.002,.002)
            path = [(x+side*j*.0016, y+.0009*j, front(x+side*j*.0016,y+.0009*j)+.00085)
                    for j in range(4)]
            strands.loft(path, [(.00044,.00038)]*3+[(.00008,.00008)], (.24,.178,.134), 4, cap=False)

    for _i in range(320):
        x = rng.uniform(-.060,.060)
        y = rng.uniform(.033,.092)
        # Irregular stubble beneath the jaw and above the lip, clear of the mouth.
        if ((.059 < y < .071 and abs(x)<.030)
                or gaussian(x,y,0,.052,.054,.028) < .22
                or (y > .076 and abs(x)<.006)):
            continue
        z = front(x,y)+.00013
        length = rng.uniform(.0005,.0018)
        strands.loft([(x,y,z),(x+.00034,y-length,z+.00015)], [(.00024,.00015),(.00007,.00006)],
                     rng.choice([(.32,.213,.16),(.44,.32,.25),(.48,.39,.33)]), 3, cap=False)
    strands.make("FireȘiSprâncene", hair_mat)


def hand(side):
    palm = Piece()
    name = "D" if side == 1 else "S"
    palm.loft([(0,y,0) for y in [.014,-.006,-.025,-.054,-.074,-.085]],
              [(.027,.022),(.028,.021),(.032,.023),(.041,.024),(.039,.020),(.031,.012)], skin_color, 18)
    nails = Piece()
    for i, length in enumerate([.067,.075,.069,.055]):
        x = side*(.029-i*.019)
        y = -.074 + .0018*i
        path = [(x+side*.003*t,y-length*t,-.002+.027*t*t) for t in [0,.16,.37,.59,.78,.92,1]]
        radii = [(.0105-.0007*i,.011-.0007*i),(.0095,.0094),(.0084,.0087),(.0086,.0083),
                 (.0076,.0072),(.0061,.0055),(.002,.003)]
        palm.loft(path, radii, skin_color, 11)
        tipx, tipy, tipz = path[-2]
        def nail(u, v):
            xx = (v-.5)*.010*sin(pi*(.19+.65*u))
            return tipx+xx, tipy+.010-.015*u, tipz-.005+.004*u+.001*abs(2*v-1)
        nails.grid(5, 8, nail, (.60,.432,.361))
    palm.loft([(side*x,y,z) for x,y,z in
               [( .021,-.021,.001),(.038,-.038,.003),(.052,-.055,.019),(.057,-.073,.029),(.054,-.087,.035)]],
              [(.014,.014),(.015,.014),(.012,.012),(.009,.009),(.004,.004)], skin_color, 14)
    palm.make("Mână"+name, skin_mat)
    nails.make("Unghii"+name, skin_mat)


def apron():
    cloth = Piece()
    def panel(u, v):
        t = 2*v-1
        x = t*(.119+.044*u)
        y = .12-.50*u+.017*t*t*u
        z = .155+.022*sin(pi*u)+.002*u+.007*cos(x*57+u*2)*sin(pi*u)-.029*t*t
        return x,y,z

    def dye(p, u, v):
        x,y,z = p
        wear = gaussian(x,y,.066,-.14,.073,.13)
        tinting = .06*sin(x*101+y*70)+.12*wear + .04*sin(v*100+u*25)
        return tint((.355,.278,.215), 1+tinting)
    cloth.grid(22, 31, panel, dye, reverse=True)
    for side in [-1, 1]:
        for i in range(28):
            u = .05+i*.033
            def thread(t, v):
                x,y,z = panel(u+t*.016, .027 if side<0 else .973)
                return x+(2*v-1)*.00072, y, z+.00085
            cloth.grid(3, 3, thread, (.57,.455,.325), reverse=True)
    for j in range(42):
        def seam(u, v):
            x,y,z=panel(.953+v*.003,.025+(j+u*.48)*.023)
            return x,y,z+.0008
        cloth.grid(2, 2, seam, (.57,.455,.325))
    cover = cloth.make("Șorț", cloth_mat)
    cover["Description"] = "Pânză de muncă cu tiv cusut, nu costum de sărbătoare"


face()
for side in [-1, 1]:
    eyes(side)
    hand(side)
hair()
apron()
bpy.ops.export_scene.gltf(filepath=str(OUT/"grigore.glb"), export_format="GLB",
                          export_materials="EXPORT", export_normals=True)

# Mounted gloves are an optional rider-owner overlay, exported separately.
bpy.ops.object.select_all(action="DESELECT")
glove_mat = material("Piele de lucru vopsită", .83, .20)
rng.seed(48)
for side, name in [(1,"D"),(-1,"S")]:
    glove = Piece()
    brown = (.24,.143,.098)

    def leather(p, u, v):
        return tint(brown,.87+.08*sin(p[0]*133+p[1]*123)+.12*sin(pi*u)+rng.random()*.05)

    glove.loft([(0,y,0) for y in [.012,-.003,-.032,-.054,-.070]],
               [(.028,.021),(.028,.023),(.034,.024),(.039,.024),(.034,.018)],leather,18)
    for i in range(4):
        x = side*(.026-i*.0173)
        curl = [1,.99,.96,.83][i]
        glove.loft([(x,y*curl,z) for y,z in
                    [(-.058,.001),(-.081,.004),(-.092,.014),(-.093,.028),(-.084,.040),(-.065,.042)]],
                   [(.0095,.010),(.0095,.009),(.0087,.0086),(.0082,.0083),(.0078,.0077),(.003,.004)],
                   leather,10)
    glove.loft([(side*x,y,z) for x,y,z in
                [(.023,-.019,.005),(.037,-.040,.006),(.042,-.059,.024),(.035,-.068,.041),(.020,-.065,.044)]],
               [(.011,.013),(.011,.012),(.011,.010),(.010,.009),(.004,.004)],leather,12)
    for j in range(13):
        y = -.008-j*.005
        x = side*(.012+.004*j/13)
        glove.loft([(x,y,-.0215),(x,y-.0021,-.0223)],[(.00086,.00061),(.00080,.00052)],
                   (.45,.34,.23),5)
    obj = glove.make("Mănușă"+name,glove_mat)
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUT.parent/"integration/ride/assets/manusi_calare.glb"),
                          export_format="GLB", use_selection=True, export_materials="EXPORT")

# Lay out the editing file separately from the GLB attachment transforms.
for name, labels, display_origin in [
    ("Cap și expresii", ["Față","Buze","Pleoape","Ochi","Iris","Clipit","Păr","Fire"], (0,0,0)),
    ("Mâini", ["Mână","Unghii"], (.27,0,.14)),
    ("Șorț de lucru", ["Șorț"], (-.34,0,.43)),
    ("Mănuși pentru hățuri", ["Mănușă"], (.27,0,-.045)),
]:
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    for obj in list(bpy.context.scene.objects):
        if not any(obj.name.startswith(label) for label in labels):
            continue
        for parent in list(obj.users_collection):
            parent.objects.unlink(obj)
        collection.objects.link(obj)
        obj.location += Vector(display_origin)
        if name in ["Mâini","Mănuși pentru hățuri"] and obj.name.endswith("S"):
            obj.location.x += .13
        obj.select_set(False)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "VERTEX"
            space.region_3d.view_distance = 1.20
            space.region_3d.view_location = (0,0,.08)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"grigore.blend"))
