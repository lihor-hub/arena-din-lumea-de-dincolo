"""Generează în metri straturile statice ale clopotarului."""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

import sys
DESTINAȚIE = Path(__file__).resolve().parent
REPER = Path(sys.argv[1]) if len(sys.argv) > 1 else DESTINAȚIE.parents[3] / "godot/art/atelier/heads/villager.glb"


def liniar(i):
    i /= 255
    return i / 12.92 if i <= .04045 else ((i+.055)/1.055)**2.4


def material(name, color, roughness=.91):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (
        *(liniar(int(color[i:i+2],16)) for i in (0,2,4)), 1
    )
    shader.inputs["Roughness"].default_value = roughness
    return mat


def grid(name, rows, mat, wrap=False, close=False):
    n = len(rows[0])
    faces = []
    for row in range(len(rows)-1):
        a, b = row*n, (row+1)*n
        for i in range(n if wrap else n-1):
            j = (i+1)%n
            faces.append((a+i,a+j,b+j,b+i))
    if close:
        last = (len(rows)-1)*n
        faces.extend([tuple(reversed(range(n))),tuple(range(last,last+n))])
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x,-z,y) for row in rows for x,y,z in row],[],faces)
    if close:
        hull = bmesh.new()
        hull.from_mesh(data)
        bmesh.ops.recalc_face_normals(hull,faces=list(hull.faces))
        hull.to_mesh(data)
        hull.free()
    data.update()
    data.materials.append(mat)
    for poly in data.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return obj


def tube(name, path, radii, mat, sides=6, squash=1, guide=(0,0,1)):
    points = [Vector(point) for point in path]
    rings = []
    for i, (point,radius) in enumerate(zip(points,radii)):
        tangent = (points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        across = tangent.cross(Vector(guide)).normalized()
        normal = across.cross(tangent)
        rings.append([point+radius*(cos(k*tau/sides)*across+sin(k*tau/sides)*normal*squash)
                      for k in range(sides)])
    grid(name,rings,mat,wrap=True,close=True)


def save(filename):
    # Reunește punctele de cusătură după material pentru randarea în joc.
    for mat in list(bpy.data.materials):
        objects = [obj for obj in bpy.context.scene.objects if obj.data.materials[0] == mat]
        if len(objects) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        objects[0].name = mat.name
    bpy.ops.export_scene.gltf(filepath=str(DESTINAȚIE/filename),export_format="GLB",
                              export_animations=False,export_yup=True,export_vertex_color="ACTIVE")

def nose(skin):
    # Proiectează o topologie nouă pe reperele de montaj ale rigului. Păstrează
    # gradația pielii de la contact și retrage marginea sub suprafața de bază.
    bpy.ops.import_scene.gltf(filepath=str(REPER))
    references = list(bpy.context.selected_objects)
    face = bpy.data.objects["SculptedHead"]
    source = face.data
    source.calc_loop_triangles()
    triangles = list(source.loop_triangles)
    vertices = [face.matrix_world @ vertex.co for vertex in source.vertices]
    tree = BVHTree.FromPolygons(vertices, [t.vertices for t in triangles], all_triangles=True)
    colors = source.color_attributes["Color"]
    rows, baked_colors = [], []
    for j in range(29):
        v = j/28
        y = .098 + .064*v
        row = []
        for i in range(23):
            u = i/11-1
            shape = cos(u*pi/2)**2*sin(v*pi)**1.4
            x = (.021-.003*v)*u + .0018*sin(v*pi)
            hit, _normal, index, _dist = tree.ray_cast(Vector((x,-1,y)),Vector((0,1,0)))
            tri = triangles[index]
            a,b,c = (vertices[k] for k in tri.vertices)
            bary = barycentric_transform(hit,a,b,c,Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)))
            ids = tri.vertices if colors.domain == "POINT" else tri.loops
            rgb = [sum(colors.data[k].color[ch]*weight for k,weight in zip(ids,bary)) for ch in range(3)]
            baked_colors.append((*rgb,1))
            row.append((x,y,-hit.y+.0075*shape-.00065))
        rows.append(row)
    for obj in references:
        bpy.data.objects.remove(obj,do_unlink=True)
    bridge = grid("Podul nasului",rows,skin)
    paint = bridge.data.color_attributes.new(name="Nuanța pielii",type="FLOAT_COLOR",domain="POINT")
    for item,color in zip(paint.data,baked_colors):
        item.color = color
    bridge.data.color_attributes.active_color = paint


def cap():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wool = material("Pâslă brună presată","41332c")
    lining = material("Tiv întors de lână","594338")
    repair = material("Pâslă roșcată de schimb","865739")
    thread = material("Fir răsucit de in","c6a575")
    seam = material("Ață brună de îmbinare","624c3d")
    lead = material("Păr cărunt, la rădăcină","574a40")
    gray = material("Șuvițe de la tâmplă","68594d")
    silver = material("Fire albe","8a7b6e")
    skin = material("Pielea de pe podul nasului","d49c76",.82)
    nose(skin)
    profile = [
        (.200,.158,.155,0,.006,.003),
        (.220,.166,.162,0,.006,.004),
        (.242,.159,.153,0,.005,.006),
        (.302,.150,.146,-.002,.005,.010),
        (.376,.139,.136,-.009,.013,.010),
        (.422,.131,.132,-.013,.015,.009),
        (.446,.110,.106,-.023,.001,.010),
        (.451,.064,.061,-.033,-.018,.007),
        (.444,.012,.012,-.037,-.036,.002),
    ]

    def ring(row,a,lift=0):
        y,rx,rz,cx,cz,warp = row
        uneven = .002*sin(3*a+y*12)+.002*cos(5*a+y*20)
        return cx+(rx+uneven+lift)*sin(a), y-warp*sin(a+.4)+.002*cos(4*a), cz+(rz+uneven+lift)*cos(a)

    def at(height,a,lift=0):
        for low,high in zip(profile,profile[1:]):
            if height <= high[0]:
                f = (height-low[0])/(high[0]-low[0])
                return ring([p+(q-p)*f for p,q in zip(low,high)],a,lift)
        return ring(profile[-1],a,lift)

    angles = [i*tau/56 for i in range(56)]
    grid("Calotă lăsată într-o parte",[[ring(row,a) for a in angles] for row in profile],
         wool,wrap=True,close=True)
    grid("Tiv rulat",[[at(h,a,lift) for a in angles] for h,lift in
                       [(.195,.002),(.202,.008),(.219,.008),(.237,.002)]],
         lining,wrap=True)
    for angle in (-1.25,2.12):
        edge = [ring(row,angle,.002) for row in profile[2:-1]]
        tube("Cusătură de calotă",edge,[.002]*len(edge),seam,squash=.69)

    patch = [(.201,.52,1.10),(.222,.45,1.32),(.259,.42,1.37),
             (.292,.48,1.30),(.323,.57,1.19),(.334,.64,1.07)]

    def petec(row,u,extra=0):
        h,a,b = row
        corner = .014*max(0,1-(h-.201)/.042)*max(0,(u-.60)/.40)
        return at(h,a+(b-a)*u,.004+.005*sin(u*pi)+corner+max(0,.009-abs(h-.216)*.40)+extra)

    rows = [[petec(row,i/12) for i in range(13)] for row in patch]
    grid("Petec mulat", rows,repair)
    outline = [row[0] for row in rows]+rows[-1][1:]+[
        row[-1] for row in reversed(rows[:-1])
    ]+list(reversed(rows[0][1:]))
    rolled = outline+[outline[0]]
    tube("Muchia pâslei",rolled,[.0024]*len(rolled),repair,guide=(1,0,-1))
    for low,high in zip(patch,patch[1:]):
        for step in (.32,.74):
            p = [a+(b-a)*step for a,b in zip(low,high)]
            q = [a+(b-a)*(step-.16) for a,b in zip(low,high)]
            for u,v in ((.05,.14),(.95,.86)):
                tube("Punct pieziș",[petec(p,u,.0025),petec(q,v,.0025)],
                     [.0014,.0012],thread)
    for row, direction in ((patch[0],1),(patch[-1],-1)):
        for i in range(6):
            u = .16+.133*i
            inside = (row[0]+direction*.010,row[1],row[2])
            tube("Punct la capăt",[petec(row,u,.003),petec(inside,u+.04,.003)],
                 [.0013,.0013],thread)

    rng = Random(26061)
    for s in (-1,1):
        for i in range(10):
            offset = i*.008
            tip = rng.uniform(.099,.126)-(.009 if s==1 else 0)
            tube("Tâmplă căruntă",
                 [(s*(.109+offset*.22),.208,.095-offset),
                  (s*(.127+offset*.14),.182,.077-offset),
                  (s*(.132+offset*.07),.155,.054-offset),
                  (s*(.134+offset*.06),tip,.037-offset)],
                 [.011,.010,.009,.0013],(lead,gray,gray,silver)[i%4],squash=.68,guide=(s,0,0))
    for i in range(19):
        x = (i-9)*.0046
        f = abs(x)/.045
        y = .015-.017*f+rng.uniform(-.002,.002)
        z = .110-.015*f**1.5
        length = .029-.010*f+rng.uniform(-.003,.003)
        tube("Barbă tunsă pe bărbie",
             [(x,y,z),(x+.001,y-.012,z+.008),(x-.002,y-length*.72,z+.009),
              (x-.003,y-length,z+.004)],
             [.0044,.0046,.0039,.0008],(gray,lead,silver,gray,lead)[i%5],squash=.68)
    save("cap.glb")


def vest():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wool = material("Stofă brună de vestă","745637")
    inset = material("Întăritură croită pe bie","876342")
    edge = material("Tiv rulat","553b26")
    linen = material("Surfilare de in","b8936b")
    wood = material("Nasture alungit din lemn","9f7446",.69)
    cord = material("Cheotoare de cânepă","685742")
    # O foaie de întărire îngustă, curbată după fața vestei.
    profile = [
        (.292,.190,.173,.013,.68,1.02),(.337,.201,.174,.011,.64,1.20),
        (.422,.212,.170,.005,.68,1.23),(.484,.213,.162,-.006,.72,1.21),
        (.525,.186,.149,-.010,.78,1.19),(.550,.164,.135,-.010,.85,1.16),
        (.562,.151,.133,-.006,.95,1.15),
    ]

    def panel(row,u,side):
        h,rx,rz,z,a,b = row
        angle = side*(a+(b-a)*u)
        sway = .003*sin(u*tau+h*18)
        return (rx+sway)*sin(angle),h-.015*u,z+(rz+sway)*cos(angle)

    for side in (-1,1):
        rows = [[panel(row,i/10,side) for i in range(11)] for row in profile]
        grid("Foaia cusută peste vestă",rows if side==1 else list(reversed(rows)),
             inset if side==-1 else wool)
        outline = [r[0] for r in rows] + rows[-1][1:] + [
            r[-1] for r in reversed(rows[:-1])
        ] + list(reversed(rows[0][1:]))
        rolled = outline+[outline[0]]
        tube("Tivul foii",rolled,[.0029]*len(rolled),edge,guide=(0,0,1))
        if side==1:
            continue
        for i,(low,high) in enumerate(zip(rows,rows[1:])):
            for j in (1,8):
                for fraction in (.25,.60,.84):
                    p = Vector(low[j]).lerp(Vector(high[j]),fraction)
                    q = p+Vector((.004,.006,.0005))
                    p.z += .0035
                    q.z += .0035
                    tube("Punct pieziș",[p,q],[.0014,.0013],linen)
        for k in (3,5,7):
            p = Vector(rows[0][k])+Vector((0,0,.0036))
            tube("Punct la capăt",[p,p+Vector((-.003,.009,.001))],[.0014,.0013],linen)
    for s in (-1,1):
        tube("Cheotoare de cânepă",
             [(s*.110,.385,.137),(s*.076,.395,.158),(s*.044,.391,.174),
              (s*.034,.380,.173),(s*.053,.368,.165),(s*.101,.373,.140)],
             [.0038,.004,.004,.004,.004,.003],cord)
    tube("Nasture cioplit",
         [(-.060,.369,.171),(-.052,.373,.174),(.001,.379,.177),
          (.041,.390,.177),(.048,.393,.174)],
         [.0016,.0077,.0088,.0068,.0018],wood,sides=10)
    save("vesta.glb")


if __name__ == "__main__":
    cap()
    vest()
