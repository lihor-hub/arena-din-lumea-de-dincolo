"""Sursă originală Blender 4.5: bpy, fără resurse sau extensii externe."""
from collections import defaultdict
from math import atan2, cos, exp, pi, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent
geo = defaultdict(lambda: ([], []))
projection = {}


def linear(byte):
    n = byte / 255
    return n / 12.92 if n <= .04045 else ((n + .055) / 1.055) ** 2.4


def mat(name, rgb, rough=.92, factor=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*[factor * linear(c) for c in bytes.fromhex(rgb)], 1)
    p.inputs['Roughness'].default_value = rough
    return m


def textile(material, rgb, mode):
    n = 96
    img = bpy.data.images.new(material.name, width=n, height=n)
    rgb = bytes.fromhex(rgb)
    noise = Random(71 if mode == 'pâslă' else 54)
    pixels = []
    for y in range(n):
        for x in range(n):
            if mode == 'pâslă':
                delta = noise.gauss(0, 3.4) + 1.6*sin(x*tau/16 + sin(y*tau/16))
            else:
                delta = 2.8*sin(x*tau/8) + 2.2*sin(y*tau/8) + noise.gauss(0, 1.5)
            pixels.extend([min(255,max(0,c+delta))/255 for c in rgb] + [1])
    img.pixels.foreach_set(pixels)
    img.pack()
    nodes = material.node_tree.nodes
    tex = nodes.new('ShaderNodeTexImage')
    tex.image = img
    material.node_tree.links.new(tex.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
    projection[material] = mode


def surface(material, rows, close=False, caps=False, flip=False):
    vs, fs = geo[material]
    offset = len(vs)
    n = len(rows[0])
    assert len(rows) > 1 and n >= 2 and all(len(row) == n for row in rows)
    vs.extend((x, -z, y) for row in rows for x, y, z in row)
    for i in range(len(rows) - 1):
        for j in range(n if close else n - 1):
            a = offset + i*n + j
            b = offset + i*n + (j+1) % n
            f = (a,b,b+n,a+n)
            fs.append(f[::-1] if flip else f)
    if caps:
        start = tuple(range(offset,offset+n))[::-1]
        end = tuple(range(len(vs)-n,len(vs)))
        fs.extend((start[::-1], end[::-1]) if flip else (start,end))


def thread(material, pts, radii, sides=7, flatten=1.0):
    pts = [Vector(v) for v in pts]
    if isinstance(radii, (int,float)):
        radii = [radii] * len(pts)
    rows = []
    for i, p in enumerate(pts):
        t = (pts[min(i+1,len(pts)-1)] - pts[max(i-1,0)]).normalized()
        u = t.cross(Vector((0,0,1))).normalized()
        if u.length < .1:
            u = t.cross(Vector((1,0,0))).normalized()
        v = t.cross(u)
        rows.append([p + radii[i]*(cos(j*tau/sides)*u + flatten*sin(j*tau/sides)*v) for j in range(sides)])
    surface(material, rows, True, True)


def export(name):
    assert geo
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for material, (vs, fs) in geo.items():
        mesh = bpy.data.meshes.new(material.name)
        mesh.from_pydata(vs, [], fs)
        assert not mesh.validate(), material.name
        mesh.update()
        obj = bpy.data.objects.new(material.name, mesh)
        bpy.context.collection.objects.link(obj)
        mesh.materials.append(material)
        if material in projection:
            uv = mesh.uv_layers.new()
            for poly in mesh.polygons:
                angles = [atan2(vs[i][0]+.008,-vs[i][1]+.014)/tau for i in poly.vertices]
                wrap = max(angles)-min(angles) > .5
                for idx,i,a in zip(poly.loop_indices,poly.vertices,angles):
                    x,_,y = vs[i]
                    u = (a + int(wrap and a < 0))*16 if projection[material] == 'pâslă' else x*22
                    uv.data[idx].uv = (u,y*22)
        mesh.polygons.foreach_set('use_smooth', [True] * len(mesh.polygons))
    bpy.ops.export_scene.gltf(filepath=str(DEST / (name + '.glb')), export_format='GLB', export_yup=True)
    geo.clear()


felt = mat('Pâslă bătută', '53524c')
fold = mat('Margine îndoită', '5c5850')
textile(felt,'53524c','pâslă')
textile(fold,'5c5850','pâslă')
seam = mat('Cusătură de lână', '766d5d')
hair = mat('Păr cărunt la tâmplă', 'a49a80')
hair_light = mat('Fire albe la tâmplă', 'b5aa90')
skin = mat('Podul nasului', 'a68567', .82, .952)

# Pâslă înfundată în stânga, cu marginea ridicată deasupra sprâncenelor.
profile = [(.222,.167,.155,-.009),(.242,.170,.159,-.012),(.273,.158,.147,-.018),
           (.319,.144,.139,-.017),(.351,.134,.125,-.018),(.375,.114,.117,-.019),
           (.388,.082,.091,-.024),(.399,.045,.060,-.023),(.403,.008,.013,-.024)]


def cap(row, a):
    y, rx, rz, zc = row
    h = (y-.173)/.23
    ripple = .004*sin(3*a+.3) + .0025*sin(7*a+.7)
    return ((rx+ripple*(1-h))*sin(a) - .011*h,
            y + .006*cos(a)*(1-h) - .013*sin(a)*(1-.8*h) - .009*h*max(sin(a),0),
            zc + (rz+ripple*(1-h))*cos(a))


angles = [j*tau/56 for j in range(56)]
surface(felt, [[cap(row,a) for a in angles] for row in profile], True, True)
turn = [(.173,.147,.141,-.009),(.182,.162,.153,-.009),(.192,.168,.157,-.009),
        (.211,.171,.159,-.010),profile[0]]
surface(fold, [[cap(row,a) for a in angles] for row in turn], True, False)
for i in range(28):
    a = (i+.27)*tau/28
    pts = [cap((.196,.170,.159,-.009),a-.036), cap((.198,.171,.160,-.009),a),
           cap((.199,.171,.160,-.009),a+.032)]
    thread(seam,pts,[.00045,.00105,.00045])
# Îmbinarea din creștet urmează panoul șifonat, nu emblema unui rang.
thread(fold,[cap((y,rx+.0015,rz+.0015,zc),1.03+.09*i) for i,(y,rx,rz,zc) in enumerate(profile[3:])],
       [.0010,.0020,.0021,.0017,.0010,.0004])

# Șuvițe ținute după ureche. Fiecare are rădăcina sub pâslă și un vârf îngust.
for side in [-1,1]:
    for i in range(5):
        d = i - 2
        thread(hair_light if i in (0,3) else hair,
               [(side*(.107+.003*d),.202-.003*d,.059-.013*d),
                (side*(.118+.002*d),.163-.006*d,.040-.011*d),
                (side*(.121+.002*d),.112-.004*d,.016-.013*d),
                (side*(.114+.003*d),.075-.008*d,-.015-.013*d),
                (side*(.102+.003*d),.063-.007*d,-.041-.011*d)],
               [.003,.0056,.0057,.0045,.0007],8,.73)

# Secțiuni măsurate în portretul canonic; marginea intră sub piele.
# Volumul nou e podul osos, nu nările sau mușchii animați ai buzei.
ridge = [(.160,[.1068,.1149,.1256,.1333,.1262,.1154,.1068],0),
         (.150,[.0971,.1082,.1224,.1330,.1231,.1092,.0970],.004),
         (.145,[.0900,.1063,.1213,.1328,.1219,.1068,.0901],.008),
         (.140,[.0906,.1060,.1211,.1326,.1216,.1064,.0906],.011),
         (.130,[.0966,.1068,.1207,.1313,.1211,.1069,.0971],.013),
         (.120,[.0999,.1087,.1207,.1296,.1212,.1091,.1003],.012),
         (.110,[.1068,.1156,.1264,.1337,.1268,.1162,.1075],.008),
         (.100,[.1156,.1282,.1386,.1453,.1391,.1287,.1195],.004),
         (.090,[.1236,.1423,.1474,.1520,.1478,.1410,.1279],0)]
xs = [-.03,-.02,-.01,0,.01,.02,.03]
surface(skin,[[(x,y,z-.0042+b*exp(-((x+.002)/.009)**2)) for x,z in zip(xs,zs)] for y,zs,b in ridge],flip=True)
export('cap')

wool = mat('Lână deasă, faldul petrecut', '6e6a58')
textile(wool,'6e6a58','lână')
binding = mat('Dos tivit', '514e40')
linen = mat('Pânza întăriturii', '97856a')
leather = mat('Chingă frecată', '675643')
wear = mat('Muchia chingii', '8d7558')
hemp = mat('Cusătură de cânepă', 'bd9e72')
wood = mat('Cepuri de corn', '524439')

# Foaia din față, petrecută peste deschiderea hainei. Ruptura de ritm de la
# subraț și repliul de lângă piept redau o haină lucrată din foi, nu armură.
rows = [(.150,.160,.145,-1.34,.73),(.173,.163,.148,-1.37,.78),
        (.243,.170,.156,-1.40,.82),(.335,.179,.157,-1.45,.85),
        (.427,.181,.151,-1.46,.75),(.484,.181,.142,-1.27,.62),
        (.529,.159,.132,-1.13,.37),(.556,.110,.111,-.96,.14)]


def front(row, t):
    y,w,d,lo,hi = row
    a = lo + (hi-lo)*t
    z = (d+.009)*cos(a) + .004*sin(t*4*pi+.3)*sin(t*pi) + .009*exp(-((t-.86)/.11)**2)
    return (w*sin(a), y + .012*cos(t*2*pi)*sin((y-.15)*8),z)


sheet = [[front(row,j/18) for j in range(19)] for row in rows]
surface(wool,sheet)
edge = [row[-1] for row in sheet]
thread(binding,edge,[.004,.005,.006,.006,.006,.006,.005,.003],8,.72)
thread(binding,sheet[0],[.003+.001*sin(i*pi/18) for i in range(19)],8,.70)

# Chinga veche rămâne dedesubt: o prelungire lată, îmbrăcată la umăr,
# e prinsă jos prin bridă. Două despărțituri ale cusăturii au fost reluate.
sling = [(-.138,.524,.119,.017),(-.127,.504,.148,.029),(-.106,.470,.161,.028),
         (-.079,.430,.171,.037),(-.066,.416,.177,.025),(-.027,.357,.185,.023),
         (.014,.300,.187,.022),(.055,.241,.183,.022),(.097,.181,.170,.022),(.109,.161,.156,.017)]


def strap(row, t):
    x,y,z,w = row
    return (x+w*t*.81,y+w*t*.57,z+.006*(1-t*t))


surface(leather,[[strap(row,(i-5)/5) for i in range(11)] for row in sling],flip=True)
for side in (-1,1):
    edge = [strap(r,side) for r in sling]
    # Cantul se răsfrânge până în haină, ca banda să nu pară suspendată din profil.
    surface(leather,[[(x,y,z),(x,y,z-.013)] for x,y,z in edge],flip=side < 0)
    thread(wear,edge,[.0024] * len(sling),7)
patch = [(-.134,.514,.151,.023),(-.123,.495,.161,.028),(-.108,.473,.167,.027),
         (-.093,.451,.174,.030),(-.083,.432,.179,.033),(-.075,.421,.181,.026)]
surface(linen,[[strap(row,(i-3)/3) for i in range(7)] for row in patch],flip=True)
for i, row in enumerate(patch[1:]):
    x,y,z,w = row
    for s in (-1,1):
        thread(hemp,[(x+.016*s-.005,y+.008,z+.005),(x+.017*s,y+.002,z+.010),
                     (x+.016*s+.005,y-.004,z+.008)],.00135)
for x,y,z in [( .103,.174,.170),(.109,.164,.161)]:
    thread(wool,[(x-.024,y-.014,z-.007),(x-.012,y-.010,z+.009),
                 (x+.014,y+.008,z+.010),(x+.023,y+.013,z-.009)],.0054,8,.50)
for x,y,z in [(.082,.374,.153),(.086,.311,.157)]:
    thread(binding,[(x-.010,y-.008,z),(x+.015,y-.007,z+.008),(x+.028,y,z+.004),
                    (x+.018,y+.008,z+.007),(x-.014,y+.008,z)],.0024)
    thread(wood,[(x-.020,y,z+.007),(x-.012,y+.001,z+.010),(x+.012,y+.002,z+.010),
                 (x+.019,y+.003,z+.007)],[.003,.0052,.0048,.0027],9)
export('haina')

# Două fire subțiri răsucite în jurul arătătorului mâinii libere.
# Axele sunt ale încheieturii, nu ale funiei din mâna care lucrează.
fibre = mat('Cânepă răsucită', 'c5a775')
fibre_dark = mat('Cânepă în umbră', '866341')
for strand in (0,1):
    pts = []
    for i in range(65):
        a = i*tau/32
        vy = -.111 - i*.00015
        twist = sin(a*8+strand*pi)*.0008
        pts.append((.0352+(.0115+twist)*sin(a),vy+cos(a*8+strand*pi)*.0011,
                    .006+(.0119+twist)*cos(a)))
    thread(fibre if strand == 0 else fibre_dark,pts,.00115,6)
thread(fibre,[(.035,-.120,.019),(.044,-.117,.023),(.044,-.113,.023),
              (.039,-.111,.020),(.033,-.114,.024),(.036,-.119,.022),
              (.041,-.126,.023),(.042,-.140,.020)],
       [.0018,.0023,.0021,.0018,.0020,.0022,.0016,.00095],7)
thread(fibre_dark,[(.035,-.114,.022),(.031,-.119,.025),(.027,-.125,.024),(.027,-.131,.022)],
       [.0021,.0016,.0014,.0008],7)
for i in range(3):
    thread(fibre,[(.042,-.136,.020),(.042-.001*i,-.143,.019+.001*i),
                  (.040+.001*i,-.147-.001*i,.018+.003*i)],[.00062,.00052,.00028],5)
export('fir')
