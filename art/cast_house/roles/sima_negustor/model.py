"""Sursa pieselor statice. Rulează cu Python + bpy, fără fișiere externe."""
from math import cos, sin, tau, pi, exp
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Vector

OUT = Path(sys.argv[-1]) if '--' in sys.argv else Path(__file__).parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def linear(rgb):
    s = [int(rgb[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(c/12.92 if c <= .04045 else ((c+.055)/1.055)**2.4 for c in s)


def mat(name, rgb, rough=.87, metal=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*linear(rgb),1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    return m


def mesh(name, vs, fs, m, smooth=True, closed=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x,-z,y) for x,y,z in vs], [], fs)
    data.update()
    if closed:
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(m)
    for p in data.polygons:
        p.use_smooth = smooth
    return obj


def ring_mesh(name, rows, m, cycle=False):
    n = len(rows[0]); k = len(rows)
    fs = [(i*n+j, i*n+(j+1)%n, ((i+1)%k)*n+(j+1)%n, ((i+1)%k)*n+j)
          for i in range(k if cycle else k-1) for j in range(n)]
    if not cycle:
        fs += [tuple(reversed(range(n))),tuple(range((k-1)*n,k*n))]
    return mesh(name, [p for row in rows for p in row], fs, m, closed=True)


def cord(name, path, r, m, n=7, loop=False):
    centers = [Vector(p) for p in path]
    rows = []
    for i, p in enumerate(centers):
        a = centers[(i-1)%len(path)] if loop or i else p
        b = centers[(i+1)%len(path)] if loop or i < len(path)-1 else p
        t = (b-a).normalized()
        up = Vector((0,0,1)) if abs(t.z) < .91 else Vector((1,0,0))
        u = t.cross(up).normalized()
        v = t.cross(u)
        w = r if isinstance(r,(int,float)) else r[i]
        rows.append([p+w*(u*cos(j*tau/n)+v*sin(j*tau/n)) for j in range(n)])
    return ring_mesh(name, rows, m, loop)


def sheet(name, fn, m, nx, ny, thickness=.002):
    vs = [fn(i/nx,j/ny) for j in range(ny+1) for i in range(nx+1)]
    fs = [(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i)
          for j in range(ny) for i in range(nx)]
    obj = mesh(name,vs,fs,m)
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new('Dosul pânzei', 'SOLIDIFY')
    mod.thickness = thickness
    return obj


def export(name):
    assert len(bpy.context.scene.objects) > 2
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name+'.glb')), export_format='GLB',
                              export_yup=True, export_materials='EXPORT', export_apply=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


felt = mat('Postav de pălărie', '4b372a')
binding = mat('Cant întors', '6f5440')
ribbon = mat('Bandă de lână', '3b4b42')
thread = mat('Ață de cânepă', 'ab916b')
hair = mat('Păr castaniu', '573522', .76)
strand = mat('Șuvițe la tâmplă', '7b6050', .75)
N = 72
angles = [i*tau/N for i in range(N)]


def brim(a, u, top):
    # Marginea se ridică spre mâna stângă și cade peste ceafă.
    rx = .25 + .021*sin(a) + .008*cos(2*a+.5)
    rz = .250 - .009*cos(a) + .008*sin(2*a-.4)
    r = .11 + u*(rx-.11)
    z = (.106+u*(rz-.106))*cos(a)
    y = (.238 if top else .202) + u**3*(.029*sin(a) - .011*cos(2*a))
    return (r*sin(a), y, z)


levels = [(0,True),(.50,True),(.80,True),(1,True), (1,False),(.80,False),(.50,False),(0,False)]
ring_mesh('Bor flancat, dublat cu postav',[[brim(a,u,side) for a in angles] for u,side in levels],felt,True)
cord('Tivul borului', [(x,y-.017,z) for x,y,z in [brim(a,1,True) for a in angles]], .005, binding, loop=True)
rows = []
for y,rx,rz,xc,zc in [(.219,.127,.123,0,0),(.258,.132,.124,0,0),(.315,.134,.121,.002,-.006),
                       (.347,.126,.112,.006,-.007),(.366,.097,.097,.009,-.008),(.364,.059,.069,.015,-.01),
                       (.355,.020,.023,.023,-.01)]:
    rows.append([(xc+sin(a)*(rx-.004*cos(2*a)), y+.006*sin(a)+.0023*cos(3*a), zc+rz*cos(a)) for a in angles])
ring_mesh('Calotă formată pe calapod, adâncită în creștet',rows,felt)
ring_mesh('Bandă de pălărie întoarsă și încheiată', [[(.139*sin(a), y+.005*sin(a), .130*cos(a)-.003)
          for a in angles] for y in (.244,.248,.268,.272)],ribbon)
for i in range(39):
    a = -.9+i*(tau/39)
    pts = [brim(b,.965,True) for b in (a-.012,a,a+.012)]
    cord('Punct rar pe bor', [(x,y+.0011,z) for x,y,z in pts], .00115, thread, n=5)
for i in range(6):
    a = -1.32+i*.022
    cord('Prinderea benzii',[(.140*sin(a),.253+dy,.131*cos(a+da)-.003) for dy,da in [(-.010,0),(0,.006),(.010,.012)]],.00135,thread, n=5)

# Tâmpla coboară în fața helixului, în afara măștii de pleoape și a gurii.
for side in [-1,1]:
    delta = .007 if side < 0 else -.006
    rows = []
    for y,cx,z,rx,rz in [(.227,.107,.041,.016,.027),(.187,.121,.049,.021,.033),
                         (.143,.126,.046,.023,.026),(.105,.118,.043,.018,.021),
                         (.083,.113,.046,.012,.012),(.073,.108,.051,.006,.006),
                         (.070,.106,.056,.003,.003)]:
        rows.append([(side*(cx+rx*cos(a)), y+delta, z+rz*sin(a)) for a in angles[::6]])
    ring_mesh('Favorit pieptănat spre maxilar', rows, hair)
    for i, dx in enumerate([0,.007,.013]):
        cord('Fir cărunt, la lumină',[(side*(.138+dx*.5),.190+delta,.059+dx),
             (side*(.144-dx*.4), .153+delta,.058+dx),
             (side*(.133-dx*.5), .119+delta,.059+dx*.5),
             (side*(.120-dx*.1), .087+delta,.055)], [.0008,.0010,.0007,.00025],strand)
export('cap')

wool = mat('Lână deasă, albastru stins', '265b58')
edge = mat('Margine pe dos', '3f746c')
cord_mat = mat('Șnur de cânepă ceruit', 'b49868')
wood = mat('Bumb din lemn lustruit de mână', '875943', .62)


# Răscroiala evită deltoidul; profilul învelește vesta rigului, nu plutește în fața ei.
PROFILE = [(-.089,.225,.171,.010),(.050,.221,.189,.003),(.14,.211,.174,.003),
           (.23,.226,.189,.012),(.34,.245,.199,.011),(.435,.247,.188,.005),
           (.494,.246,.172,-.006),(.564,.193,.141,-.010),(.594,.121,.113,-.006)]


def vest(u,v):
    hinge = .40+.10*v+.34*v**8
    a = hinge+(tau-2*hinge)*u
    # Tivul din dreptul brațului e ridicat, iar spatele păstrează răscroiala joasă.
    ceiling = .576-.165*abs(sin(a))**5-.038*(1-cos(a))/2
    hem = -.072 + .025*abs(sin(a)) + .017*cos(2*a)
    y = hem + (ceiling-hem)*v
    for p,q in zip(PROFILE,PROFILE[1:]):
        if y <= q[0]:
            t = (y-p[0])/(q[0]-p[0])
            w,d,c = [l+(r-l)*t for l,r in zip(p[1:],q[1:])]
            break
    folds = 1+.020*cos(7*a+4*y)+.010*cos(11*a-5*y)
    return (w*folds*sin(a), y, d*folds*cos(a)+c)


sheet('Vestă cu panouri întoarse și răscroială', vest, wool, 72,40,.006)
cord('Tivul deschiderii', [vest(0,i/42) for i in range(42,-1,-1)] +
     [vest(i/82,0) for i in range(1,83)] + [vest(1,i/42) for i in range(1,43)], .0045, edge)
cord('Cantul răscroit', [vest(i/96,1) for i in range(97)],.004,edge)
for u in (.19,.81):
    cord('Cusătura clinului', [vest(u,i/21) for i in range(22)],.0027,edge)
    for i in range(7):
        a = .054+i*.032
        cord('Punct de oprire', [(x,y,z+.0028) for x,y,z in [vest(u,a),vest(u,a+.013)]],.0014,cord_mat,n=5)

# Două bride funcționale, nu nasturi de rang. Bumbii sunt prinși prin cioc.
for v in (.54,.69):
    x,y,z = vest(.018,v)
    cord('Bumb oval de lemn',[(x-.009,y,z+.006),(x,y,z+.007),(x+.009,y,z+.006)], [.003,.009,.003],wood)
    u,y,z = vest(.986,v)
    cord('Bridă prinsă în întăritură',[(u-.005,y-.012,z),(u+.010,y-.003,z+.009), (u+.015,y,z+.013),
                                     (u+.010,y+.004,z+.009),(u-.005,y+.012,z)],.0024,cord_mat)

sample = mat('Pânză spălată, cu un colț albăstrit', 'ffffff')
colors = sample.node_tree.nodes.new('ShaderNodeVertexColor')
colors.layer_name = 'COLOR_0'
sample.node_tree.links.new(colors.outputs['Color'],sample.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])


def rag(u,v):
    # Din brâu ies două cute; colțul vopsit e mai greu și atârnă mai jos.
    x = -.102 + (u-.5)*(.053+.100*v) - .021*v
    y = .102 - .19*v - .027*u*v*v + .018*sin(2*pi*u)*v**1.8
    z = .165 + .038*sin(pi*v*.67) + (.006+.008*v)*sin(tau*(u*1.5+v*.27)) - .014*(1-u)*v
    return (x,y,z)


nx,ny = 24,32
cloth = sheet('Năframă, petrecută sub cingătoare',rag,sample,nx,ny,.0024)
col = cloth.data.color_attributes.new(name='COLOR_0', type='FLOAT_COLOR', domain='POINT')
cloth.data.color_attributes.active_color = col
cream = linear('d9cbb0'); blue = linear('4062a3'); dark = linear('2f4676')
for i,c in enumerate(col.data):
    u = (i%(nx+1))/nx; v = (i//(nx+1))/ny
    stain = 1/(1+exp(-19*(.72*v+.40*u-.73+.025*sin(16*u+9*v))))
    tip = max(0, (v+u-1.42)*.68)
    weave = 1+.028*sin(16*u+32*v)+.030*cos(40*u)
    c.color = (*[weave*((1-stain)*a+stain*((1-tip)*b+tip*d)) for a,b,d in zip(cream,blue,dark)],1)
seam = mat('Tiv nevopsit', 'b4a182')
seam_blue = mat('Ață prinsă de albastru', '718bb3')
for col_start,end,mm in [(0,.33,seam),(.33,1,seam_blue)]:
    cord('Îndoitura de pe muchie', [rag(col_start+(end-col_start)*i/16,1) for i in range(17)],.00225,mm)
for i in range(11):
    u = .035+i*.089
    cord('Puncte de tiv', [(x,y,z+.0017) for x,y,z in [rag(u-.011,.955),rag(u+.011,.955)]],.0015,seam if u < .33 else seam_blue)
for i in range(6):
    u = .767+i*.025
    cord('Stopare măruntă la colț',[(x,y,z+.0022) for x,y,z in [rag(u,.86),rag(u+.009,.889),rag(u+.012,.920)]],.0012,seam_blue)
export('vesta-si-naframa')
