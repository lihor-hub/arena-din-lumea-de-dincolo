"""Modele originale pentru Tecla. Argumentul este capul sheep.glb din joc.

Datele de croi sunt în metri, în axele Godot. Blender convertește la glTF.
"""
import json
import struct
from math import cos, exp, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

DEST = Path(__file__).resolve().parent


def xyz(point):
    x, y, z = point
    return Vector((x, -z, y))


def linear(srgb):
    return srgb / 12.92 if srgb < .04045 else ((srgb + .055) / 1.055) ** 2.4


def material(name, rgb, roughness=.91):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(linear(int(rgb[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    return mat


def mesh(name, points, faces, mat, colors=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(p) for p in points], [], faces)
    data.update()
    data.materials.append(mat)
    if colors:
        color = data.color_attributes.new(name="Nuanță", type="FLOAT_COLOR", domain="POINT")
        for sample, value in zip(color.data, colors):
            sample.color = value
        attribute = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        attribute.layer_name = color.name
        shader = mat.node_tree.nodes.get("Principled BSDF")
        mat.node_tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    for polygon in data.polygons:
        polygon.use_smooth = True
    shape = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(shape)
    shape.select_set(True)
    return shape


def steps(start, end, count):
    return [start + (end-start)*i/count for i in range(count)] + [end]


def grid(name, rows, columns, surface, mat, flip=False):
    points = [surface(row, col) for row in rows for col in columns]
    stride = len(columns)
    quads = [(a, a+1, a+1+stride, a+stride) for i in range(len(rows)-1)
             for j in range(stride-1) for a in [i*stride+j]]
    return mesh(name, points, [q[::-1] for q in quads] if flip else quads, mat)


def cord(name, path, radius, mat, sides=7, flatten=1.0, taper=1.0):
    path = [Vector(p) for p in path]
    points = []
    for i, point in enumerate(path):
        direction = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
        normal = direction.cross(Vector((0, 0, 1))).normalized()
        binormal = direction.cross(normal).normalized()
        r = radius * (1-(1-taper)*i/(len(path)-1))
        for j in range(sides):
            angle = tau*j/sides
            points.append(point+r*(cos(angle)*normal+flatten*sin(angle)*binormal))
    quads = [(i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j)
             for i in range(len(path)-1) for j in range(sides)]
    quads.extend([tuple(reversed(range(sides))), tuple(range(len(points)-sides, len(points)))])
    mesh(name, points, quads, mat)


class Fit:
    """Probează numai suprafețele canonice, pentru contact și nuanță la margini."""
    def __init__(self, obj):
        obj.data.calc_loop_triangles()
        self.points = [obj.matrix_world @ p.co for p in obj.data.vertices]
        self.triangles = list(obj.data.loop_triangles)
        self.colors = obj.data.color_attributes.get("Color")
        basis = obj.matrix_world.to_3x3().inverted().transposed()
        self.normals = [basis @ n.vector for n in obj.data.corner_normals]
        self.tree = BVHTree.FromPolygons(self.points, [t.vertices for t in self.triangles],
                                        all_triangles=True)

    def hit(self, center, outward):
        direction = xyz(outward).normalized()
        return self.tree.ray_cast(xyz(center)+.5*direction, -direction)

    def skin(self, point, index):
        tri = self.triangles[index]
        weights = barycentric_transform(point, *(self.points[v] for v in tri.vertices),
                                        Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
        entries = tri.loops if self.colors.domain == "CORNER" else tri.vertices
        color = [sum(weight*self.colors.data[i].color[channel] for weight, i in zip(weights, entries))
                 for channel in range(3)]
        normal = sum((weight*self.normals[i] for weight, i in zip(weights, tri.loops)), Vector())
        return color, normal.normalized()


def godot(v):
    return v.x, v.z, -v.y


def face(base):
    for side in (-1, 1):
        vertices, shades, quads, normals, blends = [], [], [], [], []
        rows = steps(.018, .130, 36)
        angles = steps(.62, 1.72, 40)
        for y in rows:
            for angle in angles:
                outward = (side*sin(angle), 0, cos(angle))
                pos, normal, index, _ = base.hit((0, y, -.015), outward)
                assert pos is not None, (y, angle)
                feather = sin(pi*(y-rows[0])/(rows[-1]-rows[0]))**2
                feather *= sin(pi*(angle-angles[0])/(angles[-1]-angles[0]))**2
                cheek = exp(-((y-.107)/.036)**2) * (.009 if side == -1 else .005)
                jaw = exp(-((y-.054)/.036)**2) * (.006 if side == -1 else .012)
                relief = -.0016 + feather * (.003 + cheek + jaw)
                vertices.append(godot(pos+normal*relief))
                color, surface_normal = base.skin(pos, index)
                normals.append(surface_normal)
                blends.append(.45*feather)
                warmth = feather * exp(-((y-.103)/.023)**2)
                shades.append((color[0]*(1+.055*warmth), color[1]*(1-.05*warmth), color[2], 1))
        for i in range(len(rows)-1):
            for j in range(len(angles)-1):
                a = i*len(angles)+j
                q = (a, a+1, a+1+len(angles), a+len(angles))
                quads.append(q if side == 1 else q[::-1])
        shape = mesh("Pomet și unghi mandibular", vertices, quads,
                     material("Piele", "ffffff", .82), shades)
        shape.data.normals_split_custom_set_from_vertices([
            normal.lerp(vertex.normal, blend).normalized()
            for normal, vertex, blend in zip(normals, shape.data.vertices, blends)
        ])


def kerchief(base, hair):
    cloth = material("In vopsit cu coajă", "69574d")
    selvedge = material("Tiv întors", "4f4038")
    topstitch = material("Ață de in", "a18b72")
    fold = material("Dosul pânzei", "796153")

    def crown(u, angle):
        # Linia frunții urcă la cărare și coboară peste ceafă.
        rim = 1.06 + .96*(1-cos(angle))/2 - .09*sin(angle+.4)
        tilt = .015 + (rim-.015)*u
        vec = (sin(tilt)*sin(angle), cos(tilt), sin(tilt)*cos(angle))
        center = (0, .145, -.008)
        hits = [entry.hit(center, vec) for entry in (base, hair)]
        point, normal, _, _ = min((h for h in hits if h[0] is not None), key=lambda h: h[3])
        # Tensiune dinspre nod, cu pliuri care se sting spre cărare.
        drape = .010 + .004*u*sin(8*angle+3*u) + .002*cos(14*angle-5*u)*u
        return godot(point+xyz(vec)*drape)

    grid("Broboadă de lucru, croit pe creștet", steps(0, 1, 34), steps(-pi, pi, 72),
         crown, cloth, flip=True)
    for start, end in [(-pi, -.08), (-.08, pi)]:
        path = [crown(1, a) for a in steps(start, end, 50)]
        cord("Margine rulată", path, .004, selvedge, flatten=.85)
    for angle in steps(-2.95, 2.95, 38):
        path = [tuple(Vector(crown(.958, a)) + xyz_to_godot_normal(a)*.0015)
                for a in (angle-.038, angle, angle+.033)]
        cord("Pas de tiv", path, .00085, topstitch, sides=5)

    # Capetele nodului sunt scurte ca să nu atârne deasupra lucrului.
    def lappet(u, v):
        return (-.065 + .085*u + v*(.026-.008*u),
                .118 - .095*u + .014*v + .006*sin(pi*u),
                -.150 - .030*sin(pi*u*.55) + .011*v*v + .005*sin(4*v+3*u))
    grid("Capăt întors la ceafă", steps(0, 1, 13), steps(-1, 1, 8), lappet, fold)
    for v in (-1, 1):
        cord("Cusătura capătului", [lappet(u, v) for u in steps(0, 1, 16)], .002, selvedge)
    cord("Nod petrecut", [(-.077,.105,-.145),(-.065,.128,-.161),(-.043,.121,-.170),
                         (-.033,.099,-.161),(-.045,.090,-.147)], .013, cloth, sides=10)


def xyz_to_godot_normal(angle):
    return Vector((sin(angle), .15, cos(angle)))


def apron():
    wool = material("Lână de lucru", "554947")
    edge = material("Bie întoarsă", "796556")
    yarn = material("Ață de cânepă", "b19a7b")
    patch = material("Întăritură din dosul poalei", "746056")

    rows = [
        (-.696,.302,.276,.014), (-.660,.306,.282,.017), (-.49,.288,.269,.018),
        (-.28,.267,.233,.018), (-.095,.217,.204,.014), (.014,.192,.187,.011),
    ]

    def panel(y, a, rise=0):
        bottom, top = next((p, q) for p, q in zip(rows, rows[1:]) if p[0] <= y <= q[0])
        t = (y-bottom[0])/(top[0]-bottom[0])
        x, z, offset = [v+(w-v)*t for v,w in zip(bottom[1:], top[1:])]
        fold = 1+.030*cos(11*a+.5)+.009*sin(23*a+2*y)
        return (sin(a)*x*fold, y+.028*(a+.42)**2*max(0, -y/.696), cos(a)*(z+rise+.014+.009*exp(-((a+.68)/.20)**2-((y+.55)/.14)**2))*fold+offset)

    grid("Șorț de lână cu poală petrecută",
         steps(rows[0][0], rows[-1][0], 38), steps(-.98, 1.06, 40), panel, wool)
    for a in (-.98, 1.06):
        cord("Lizieră prinsă", [panel(y,a,.002) for y in steps(-.696,.014,30)], .005, edge)
    cord("Tiv de poală", [panel(-.690,a,.005) for a in steps(-.98,1.06,36)], .006, edge)
    cord("Baieră de șorț", [panel(.010,a,.004) for a in steps(-.98,1.06,36)], .008, edge)
    grid("Întăritură de genunchi", steps(-.568,-.404,14), steps(-.64,-.18,13),
         lambda y, a: panel(y+.022*(a+.42),a,.006), patch)
    for a in (-.63, -.19):
        for y in steps(-.56,-.415,9):
            cord("Tighelul întăriturii", [panel(y,a,.008),panel(y+.008,a+.012,.009)], .0018, yarn, 5)
    for a in steps(-.90,1.00,32):
        cord("Punct de tiv", [panel(-.669,a,.005),panel(-.673,a+.034,.006)], .00155, yarn, 5)


def cuff(side):
    linen = material("In îndoit", "a59880")
    dark = material("Brâu de manșetă", "615a4b")
    thread = material("Ață ceruită", "c0ae8b")
    rows = [(-.287,.044,.043),(-.279,.053,.052),(-.262,.061,.059),(-.248,.069,.065),
            (-.232,.072,.069),(-.219,.074,.071)]

    def shape(y, a, rise=0):
        p, q = next((p, q) for p, q in zip(rows, rows[1:]) if p[0] <= y <= q[0])
        t = (y-p[0])/(q[0]-p[0])
        x, z = [v+(w-v)*t for v,w in zip(p[1:], q[1:])]
        fold = 1+.038*cos(7*a+.5)
        return (sin(a)*(x+rise)*fold,y,cos(a)*(z+rise)*fold+.002)

    grid("Manșetă strânsă", steps(-.287,-.219,12), steps(-pi,pi,48), shape, linen)
    cord("Legătura manșetei", [shape(-.249,a,.002) for a in steps(-pi,pi,40)], .0042, dark)
    for a in steps(-3.10,3.10,31):
        cord("Tighel la manșetă", [shape(-.271,a,.002),shape(-.274,a+.112,.002)], .0012, thread, 5)
    a = side * 1.1
    cord("Capăt scurt de legătură", [shape(-.249,a,.006),shape(-.254,a+.04,.009),
                                    shape(-.270,a+.09,.007)], .003, dark)


def reed_edge():
    straw = [material("Pai despicat", color) for color in ("aa8a54", "947345", "bc9a65", "92784c")]
    new = material("Capăt de pai mai deschis", "c3ad79")
    bind = material("Fir răsucit de margine", "63503b")

    def grip(p):
        return (p[0], p[1]-.077, p[2]+.040)

    def curl(y, angle):
        roll = .019 + .006*cos(4.6*y+1)
        return ( -.223 + .052*y - roll*sin(angle),
                 y+.004*sin(angle),
                 .007 + roll*(1-cos(angle)) )

    # Ruloul pornește din muchia originală; cealaltă mână lucrează mai înăuntru.
    for i, y in enumerate(steps(-.081,.104,25)):
        path = [grip(curl(y, a)) for a in steps(0,1.72+.22*sin(i*.58),10)]
        cord("Fâșie întoarsă",path,.0038,straw[i%4],sides=6,flatten=.66,taper=.70)
    for i in range(2):
        path = [grip(curl(y, 1.44+i*.20+.055*sin(k*1.6+i*pi)))
                for k, y in enumerate(steps(-.081,.104,42))]
        cord("Urzeală din muchie",path,.0021,bind,sides=6)
    for y in (-.011,.036,.082):
        path = [grip(curl(y, a)) for a in steps(.52,1.92,12)]
        cord("Vârf de pai întors sub legătură",path,.00215,new,sides=6,taper=.42)


def export(filename, generator):
    bpy.ops.object.select_all(action="DESELECT")
    generator()
    selected = list(bpy.context.selected_objects)
    bpy.context.view_layer.objects.active = selected[0]
    bpy.ops.object.join()
    bpy.context.object.name = filename
    path = DEST / (filename+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                             use_selection=True, export_animations=False, export_yup=True,
                             export_vertex_color="MATERIAL")
    bpy.data.objects.remove(bpy.context.object, do_unlink=True)
    if filename == "cap":
        # Godot modulează nuanța pielii prin albedo. Păstrăm factorul
        # materialului separat de culorile de la vârfuri și în glTF.
        data = path.read_bytes()
        length = struct.unpack_from("<I", data, 12)[0]
        manifest = json.loads(data[20:20+length])
        skin = [linear(v/255) for v in (0xbd, 0x8d, 0x65)] + [1]
        for mat in manifest["materials"]:
            if mat["name"].startswith("Piele"):
                mat["pbrMetallicRoughness"]["baseColorFactor"] = skin
        payload = json.dumps(manifest, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
        payload += b" " * (-len(payload) % 4)
        blob = data[20+length:]
        path.write_bytes(data[:8]+struct.pack("<II", 20+len(payload)+len(blob), len(payload))+
                         data[16:20]+payload+blob)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(Path(sys.argv[-1]).resolve()))
    base = Fit(bpy.data.objects["SculptedHead"])
    hair = Fit(bpy.data.objects["Hair"])
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    def head():
        face(base)
        kerchief(base, hair)
    export("cap",head)
    export("sort",apron)
    export("manseta_stanga",lambda: cuff(-1))
    export("manseta_dreapta",lambda: cuff(1))
    export("muchie",reed_edge)


if __name__ == "__main__":
    main()
