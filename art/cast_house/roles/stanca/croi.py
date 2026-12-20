"""Geometrie originală pentru Stanca. Blender Python cu bpy, coordonate Godot."""
from math import asin, cos, exp, pi, sin
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().parent


def linear(channel):
    return ((channel + .055) / 1.055) ** 2.4 if channel > .04045 else channel / 12.92


def material(name, hex_color, roughness=.87, metal=0, vertex_color=False):
    color = tuple(linear(int(hex_color[i:i+2], 16) / 255) for i in [0, 2, 4]) + (1,)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    if vertex_color:
        tint = nodes.new("ShaderNodeVertexColor")
        tint.layer_name = "Ton"
        mat.node_tree.links.new(tint.outputs["Color"], shader.inputs["Base Color"])
        mat.node_tree.links.new(tint.outputs["Alpha"], shader.inputs["Alpha"])
        mat.surface_render_method = "BLENDED"
    return mat


def godot(position):
    x, y, z = position
    return (x, -z, y)


def mesh(name, vertices, faces, mat, tones=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([godot(v) for v in vertices], [], faces)
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    data.materials.append(mat)
    if tones is not None:
        channel = data.color_attributes.new(name="Ton", type="FLOAT_COLOR", domain="POINT")
        for vertex, color in zip(channel.data, tones, strict=True):
            vertex.color = color
    for face in data.polygons:
        face.use_smooth = True
    item = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(item)
    return item


def panel(name, surface, rows, columns, mat, thickness=.003):
    vertices = [surface(i / rows, j / columns)
                for i in range(rows + 1) for j in range(columns + 1)]
    stride = columns + 1
    faces = []
    for i in range(rows):
        for j in range(columns):
            a = i * stride + j
            faces.append((a, a + 1, a + 1 + stride, a + stride))
    item = mesh(name, vertices, faces, mat)
    if thickness:
        solid = item.modifiers.new("Față și dos", "SOLIDIFY")
        solid.thickness = thickness
        solid.offset = 0
    return item


def tube(name, points, radius, mat, sides=8):
    vertices = []
    for i, point in enumerate(points):
        axis = (Vector(points[min(i+1, len(points)-1)]) - Vector(points[max(0, i-1)])).normalized()
        reference = Vector((0, 0, 1)) if abs(axis.z) < .85 else Vector((1, 0, 0))
        up = axis.cross(reference).normalized()
        right = axis.cross(up)
        for j in range(sides):
            theta = 2*pi*j/sides
            scale = radius if isinstance(radius, float) else radius[i]
            vertices.append(Vector(point) + scale * (up*cos(theta) + right*sin(theta)))
    faces = [(i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j)
             for i in range(len(points)-1) for j in range(sides)]
    faces += [tuple(reversed(range(sides))), tuple(range(len(vertices)-sides, len(vertices)))]
    mesh(name, vertices, faces, mat)


def bead(name, center, size, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=godot(center))
    item = bpy.context.object
    item.name = name
    item.scale = (size[0], size[2], size[1])
    item.data.materials.append(mat)
    for face in item.data.polygons:
        face.use_smooth = True


def samples(fn, steps=32):
    return [fn(i / steps) for i in range(steps + 1)]


def save(name):
    # Consolidarea scade numărul de suprafețe desenate la o suprafață pe material.
    bpy.ops.object.select_all(action="DESELECT")
    groups = {}
    for item in list(bpy.context.collection.objects):
        groups.setdefault(item.data.materials[0], []).append(item)
        bpy.context.view_layer.objects.active = item
        for modifier in list(item.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    for mat, items in groups.items():
        for item in items:
            item.select_set(True)
        bpy.context.view_layer.objects.active = items[0]
        if len(items) > 1:
            bpy.ops.object.join()
        items[0].name = mat.name
        items[0].select_set(False)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")),
                              export_format="GLB", export_apply=True, export_animations=False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


bpy.ops.wm.read_factory_settings(use_empty=True)
stof = material("Postav de prună", "503541")
dublura = material("Dublură de lână", "633e48")
tiv = material("Găitan de lână", "825c60")
fir = material("Fir de in ceruit", "ba987a")
in_deschis = material("In lustruit la frunte", "d7bb8e")
in_gros = material("In des și opac", "c4a77d")
tesatura = material("Muchie de pânză", "8f7253")
par = material("Păr brun pieptănat", "49332d")
cana = material("Șuvițe cărunte", "806359")
alama = material("Alamă atinsă des", "b68c52", .38, .68)
patina = material("Alamă în adâncitură", "725538", .72, .46)
cositor = material("Lipitură de cositor", "b3aca0", .48, .58)


def frunte(t, u):
    """Învelitoare prinsă pe creștet, cu muchia îndoită oblic spre tâmplă."""
    a = (2*u-1)*pi
    b = .011 + 1.48*t
    r = sin(b)
    front = max(0., cos(a))
    y = .323 - (.110 + .004*front - .010*sin(a))*(1-cos(b))/(1-cos(1.491))
    ridges = (.007*cos(a*7 + 4*t) + .0025*cos(a*14 - 4*t))*r
    x = (.154*r + ridges)*sin(a)
    z = ((.157+.018*front)*r + ridges)*cos(a) - .009
    return x, y, z


def val(t, u):
    a = .77 + (2*pi - 1.54)*u
    edge = (abs(u*2-1))**12
    folds = .008*cos(36*u-.90*t) + .004*cos(71*u+2*t)
    width = .152+.029*t + folds*(.28+.65*t)
    depth = .165+.016*t + folds + .039*t*t*max(0.,-cos(a))
    y = .235 - (.377-.039*edge)*t + .017*sin(a)*(t+.37) + .009*sin(4*a)*t*t
    return width*sin(a)+.012*t*t, y, depth*cos(a)-.014-.028*edge*t


panel("Creștetul maramei", frunte, 22, 56, in_gros)
panel("Maramă cu falduri și poale oblice", val, 27, 60, in_gros)


def prindere(t, u):
    # Faldul din stânga revine sub ureche și se pierde în dosul gâtului.
    a = -.70-.94*u
    radius = .159 + .028*sin(pi*t*.68) + .008*cos(3*pi*u)
    return radius*sin(a), .137-.236*t-.025*u, .103*cos(a)-.018-.016*t


panel("Capăt întors spre ceafă", prindere, 14, 18, in_gros)


def innodatura(t, u, end):
    # Două capete strânse oblic. Cutele se adună către nod și se aplatizează la tiv.
    a = 2*pi*u
    turn = -.43-.35*end
    yy = .178*(.52-t)
    rx = .027+.017*t+.004*cos(3*a+4*t)
    rz = .018+.011*t+.003*cos(3*a+4*t)
    xx = rx*sin(a)
    out = rz*cos(a)
    x = -.163-.029*end + xx*cos(turn)-yy*sin(turn)
    y = -.086 + xx*sin(turn)+yy*cos(turn)
    return x, y*cos(.13)-out*sin(.13), -.060+out*cos(.13)+.13*(y+.086)


for end in (0,1):
    panel("Capăt îndoit al nodului de umăr",
          lambda t,u: innodatura(t,u,end), 16, 28, in_deschis)
# Bandă lată îndoită în jurul frunții, peste bentița veche.
def indoitura(t, u):
    a = (u*2-1)*1.34
    taper = 1 - .66*(abs(u*2-1))**3
    y = .222 + .035*(t-.5)*taper + .010*sin(a) - .005*cos(a)
    swell = .004*sin(pi*t)
    return (.157+swell)*sin(a), y, (.169+swell)*cos(a)+.005


panel("Îndoitură de in așezată pieziș", indoitura, 8, 48, in_deschis)
for edge in (.07, .88):
    tube("Muchia îndoiturii", samples(lambda u: indoitura(edge, u), 64), .0021, tesatura)
tube("Tivul maramei", samples(lambda u: val(.996, u), 60), .0033, tesatura)
for end in (0., 1.):
    tube("Liziera verticală", samples(lambda t: val(t, end), 44), .0023, in_deschis)
for j in range(44):
    u = (j+.5)/44
    x, y, z = val(.973, u)
    xx, yy, zz = val(.987, u+.002)
    tube("Pas de tiv", [(x,y,z+.0017),(xx,yy,zz+.0017)], .00085, fir, 5)

# Șuvițele pornesc sub lizieră, urmăresc tâmpla și dispar după ureche.
for side in (-1, 1):
    for strand in range(7):
        def lock(t):
            x = side*(.084 + .035*t + strand*.0015-.009*t*t)
            y = .197-.073*t+strand*.0019-.008*sin(pi*t)
            z = .105-.069*t+.007*sin(pi*t)+strand*.0015
            return x, y, z
        tube("Șuviță netezită spre ureche", samples(lock, 17),
             [.0014+(.0027 if strand != 5 else .0013)*sin(pi*i/17) for i in range(18)],
             cana if strand in (1, 5) else par)


def sculpt_obraz():
    # Calibrare numai la capul jocului, în afara ochilor, buzelor și zonei mobile
    # a mandibulei. Măsurăm distanța până la suprafață, apoi construim o plasă nouă.
    import sys
    source = (Path(sys.argv[1]) if len(sys.argv) > 1 else
              OUT.parents[3] / "godot/art/atelier/heads/steward.glb")
    existing = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(source), import_pack_images=False)
    kit = set(bpy.data.objects) - existing
    base = next(obj for obj in kit if obj.name == "SculptedHead")
    skin = base.data
    coords = [base.matrix_world @ v.co for v in skin.vertices]
    skin.calc_loop_triangles()
    triangles = list(skin.loop_triangles)
    tree = BVHTree.FromPolygons(coords, [t.vertices for t in triangles], all_triangles=True)
    colors = skin.color_attributes[0]
    tint = [linear(v / 255) for v in (183, 134, 102)]
    mat = material("Volum malar", "ffffff", .85, vertex_color=True)
    for side in (-1, 1):
        vertices, tones, faces = [], [], []
        count = 23
        for i in range(count + 1):
            t = i/count
            y = .066 + .062*t
            for j in range(count + 1):
                u = j/count
                # Limita interioară se îndepărtează de pleoapă odată cu înălțimea.
                x = side*(.061 + .025*t + (.043-.017*t)*u)
                loc, _, index, _ = tree.ray_cast(Vector((x,-.3,y)), Vector((0,1,0)))
                if index is None:
                    # Ultima celulă se duce spre tâmplă, sub marginea maramei.
                    loc, _, index, _ = tree.ray_cast(Vector((x*.97,-.3,y)), Vector((0,1,0)))
                tri = triangles[index]
                a, b, c = (coords[k] for k in tri.vertices)
                v0, v1, v2 = b-a, c-a, loc-a
                d00, d01, d11 = v0.dot(v0), v0.dot(v1), v1.dot(v1)
                determinant = d00*d11-d01*d01
                beta = (d11*v2.dot(v0)-d01*v2.dot(v1))/determinant
                gamma = (d00*v2.dot(v1)-d01*v2.dot(v0))/determinant
                indices = tri.vertices if colors.domain == "POINT" else tri.loops
                dyes = [colors.data[k].color for k in indices]
                amp = .0052 if side == -1 else .0043
                falloff = sin(pi*u)**1.7 * sin(pi*t)**1.7
                relief = amp*falloff - .0005
                crease = .071+.019*t
                warmth = .042*falloff*exp(-((y-.104)/.023)**2)
                if side == 1:
                    relief -= .0010*falloff*exp(-((abs(x)-crease)/.004)**2)
                vertices.append((x, y, -loc.y+relief))
                color = tuple(sum(w*d[channel] for w,d in zip((1-beta-gamma,beta,gamma),dyes))
                              * tint[channel] for channel in range(3))
                # La importul Godot culoarea vârfului este citită în sRGB.
                red, green, blue = (component**.49 for component in color)
                opacity = min(1., (falloff*.15 + relief)*9.5)
                opacity = max(0., opacity)
                tones.append((red*(1+warmth*.4), green*(1-warmth*.27),
                              blue*(1-warmth*.40), opacity))
        for i in range(count):
            for j in range(count):
                n = i*(count+1)+j
                q = (n,n+1,n+count+2,n+count+1)
                faces.append(q if side == 1 else q[::-1])
        mesh("Pomeți modelați spre tâmple", vertices, faces, mat, tones)
    for obj in kit:
        bpy.data.objects.remove(obj, do_unlink=True)


sculpt_obraz()
save("marama")


def coat(t,u):
    a = (2*u-1)*pi
    f = max(0., cos(a))
    waist = sin(pi*t)**2
    width = .222-.013*waist + .012*sin(pi*t*.8)
    depth = .166+.020*waist - .004*t
    x = width*sin(a)+.006*sin(pi*t)*f
    z = depth*cos(a)+.012+.011*f
    y = .032 + t*(.550-.057*f**5)
    y += .010*sin(a)*t**3 - .006*sin(2*a)*(1-t)**3
    y += .020*t**4*max(0.,-cos(a))
    return x,y,z


panel("Haină croită cu răscroieli", coat, 19, 64, stof)
# Reverul petrecut are cută groasă și se îngustează către talie.
def rever(t, u):
    wide = .033 + .044*t
    x = -.009 - .110*t + (u-.5)*wide
    y = .054 + .466*t + (u-.5)*(.010+.026*t**3)
    a = asin(x/.222)
    _, _, z = coat((y-.032)/.505, .5+a/(2*pi))
    z += .004 + .009*sin(pi*u)*sin(pi*t)
    return x,y,z

panel("Rever petrecut, cu dos de lână", rever, 22, 12, dublura)
tube("Găitanul la gât", samples(lambda u: coat(.997,u), 64), .0045, tiv)
tube("Găitanul reverului", samples(lambda t: rever(t,.10), 36), .0030, tiv)
for side in (-1,1):
    tube("Cusătură de îmbinare la clin", samples(
        lambda t: coat(.045+.90*t,.5+.19*side+.015*side*sin(pi*t)), 42), .0015, tiv)
for j in range(16):
    t = .072 + .050*j
    p = Vector(rever(t, .14))
    q = Vector(rever(t+.024, .20))
    p.z += .002
    q.z += .002
    tube("Împunsătură peste găitan", [p, q], .0009, fir, 5)

# Cele două prinderi canonice, citite împreună ca broșă principală și martor.
for i, (x, y) in enumerate([(-.127,.474),(-.102,.428)]):
    z = .206
    bead("Talpa broșei", (x,y,z-.007), (.029 if i == 0 else .021,.021 if i == 0 else .014,.008), patina)
    sx, sy = (.025,.017) if i == 0 else (.017,.010)
    def orbit(u):
        a = 2*pi*u
        return (x+sx*cos(a)-.003*sin(a), y+sy*sin(a), z+.003+.003*cos(a))
    if i == 0:
        tube("Cerc de alamă bătut și lustruit", samples(orbit, 60), .0032, alama)
        tube("Loc lipit la urechea broșei", samples(lambda u: orbit(.36+.13*u), 14), .0043, cositor)
        tube("Ac ușor îndoit", [(x-.026,y+.006,z+.008),(x-.008,y+.009,z+.011),
                               (x+.014,y-.004,z+.012),(x+.028,y-.008,z+.008)], .0024, alama, 12)
        for p in [(-.022,.010),(.019,-.010)]:
            bead("Nit pilit", (x+p[0],y+p[1],z+.007), (.0045,.0045,.0031), alama)
    else:
        tube("Bumb martor neted", samples(orbit, 35), .0020, alama)
        bead("Cap de bumb", (x,y,z+.001), (.013,.008,.005), alama)
save("haina")


def poale(t,u):
    a = (u*2-1)*pi
    # Fața rămâne petrecută. Clinii laterali se deschid către tiv.
    width = .218 + .127*t
    front = cos(a)
    depth = .181 + .072*t
    if front > 0.:
        depth += .060*sin(pi*t*.69)
    else:
        depth += .052*t*(-front)**.7
    fold = t*t*(.009*cos(9*a+.4) + .005*cos(16*a))
    x = (width+fold)*sin(a)
    z = (depth+fold)*abs(front)**.52*(1 if front >= 0 else -1)+.012
    y = .082-.836*t + .009*sin(3*a)*t**3
    return x,y,z

panel("Poale din șase clini cu falduri", poale, 23, 68, stof)
tube("Tiv îndoit", samples(lambda u: poale(.981,u), 68), .0045, tiv)
tube("Șnur lat sub talie", samples(lambda u: poale(.035,u), 68), .0065, dublura)
for cut in (.13,.30,.454,.66,.85):
    tube("Cusătură de clin", samples(lambda t: poale(.07+.911*t,cut+.014*t*t), 34), .00145, tiv)
# Pas egal și fir schimbat aproape de locul atins la bancă.
for j in range(76):
    u = (j+.22)/76
    a = Vector(poale(.963,u))
    b = Vector(poale(.968,u+.004))
    for point in (a,b):
        point.x *= 1.009
        point.z *= 1.009
    tube("Însăilare la lizieră", [a,b], .00087, fir, 5)
save("poale")
