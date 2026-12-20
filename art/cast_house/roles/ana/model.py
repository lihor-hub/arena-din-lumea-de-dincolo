"""Modele originale Păstorița Ana. Export din Python cu bpy 4.5: python model.py."""
from math import cos, sin, pi, tau
from pathlib import Path

import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
OUT = Path(__file__).resolve().parent


def linear(v):
    n = v / 255
    return n / 12.92 if n <= .04045 else ((n + .055) / 1.055) ** 2.4


def mat(name, rgb, rough=.88):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    color = (*map(linear, bytes.fromhex(rgb)), 1.)
    shader = m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = color
    shader.inputs['Roughness'].default_value = rough
    m.diffuse_color = color
    return m


def weave(material, rgb):
    # Patru fire într-o dală mică. Textura e originală și intră în bufferul GLB.
    tex = bpy.data.images.new(material.name, width=48, height=48, alpha=False)
    rgb = tuple(value/255 for value in bytes.fromhex(rgb))
    pixels = []
    for y in range(48):
        for x in range(48):
            ax, ay = tau*x/12, tau*y/12
            over = cos(pi*x/12)*cos(pi*y/12)
            weight = 1+.042*(sin(ax)*(.68+.32*over) + cos(ay)*(.68-.32*over))
            pixels.extend((*[c*weight for c in rgb],1.))
    tex.pixels[:] = pixels
    tex.pack()
    nodes = material.node_tree.nodes
    image = nodes.new('ShaderNodeTexImage')
    image.image = tex
    material.node_tree.links.new(image.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])


def xyz(p):
    return (p[0], -p[2], p[1])


def mesh(name, verts, faces, mats, colors=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(v) for v in verts], [], faces)
    data.update()
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    for m in mats:
        data.materials.append(m)
    for i, face in enumerate(data.polygons):
        face.use_smooth = True
        if colors is not None:
            face.material_index = colors[i]
    return ob


def cloth(name, rings, m, thickness=.0035):
    n = len(rings[0])
    faces = [(j*n+i, j*n+i+1, (j+1)*n+i+1, (j+1)*n+i)
             for j in range(len(rings)-1) for i in range(n-1)]
    ob = mesh(name, sum(rings, []), faces, [m])
    uv = ob.data.uv_layers.new(name='Firele țesăturii')
    texcoords = []
    for row in rings:
        u = 0.
        for i,p in enumerate(row):
            if i:
                u += (Vector(p)-Vector(row[i-1])).length
            texcoords.append((u/.031,p[1]/.031))
    for loop in ob.data.loops:
        uv.data[loop.index].uv = texcoords[loop.vertex_index]
    bpy.context.view_layer.objects.active = ob
    mod = ob.modifiers.new('Grosimea țesăturii', 'SOLIDIFY')
    mod.thickness = thickness
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return ob


def path(name, points, radii, m, n=8):
    points = list(map(Vector, points))
    if isinstance(radii, (int, float)):
        radii = [radii] * len(points)
    verts = []
    for i, (p, r) in enumerate(zip(points, radii)):
        axis = (points[min(i+1, len(points)-1)] - points[max(i-1, 0)]).normalized()
        u = axis.cross(Vector((0, 0, 1))).normalized()
        v = axis.cross(u)
        ru, rv = r if isinstance(r, tuple) else (r, r)
        verts.extend(p + ru*cos(tau*j/n)*u + rv*sin(tau*j/n)*v for j in range(n))
    faces = [tuple(reversed(range(n)))]
    for j in range(len(points)-1):
        for i in range(n):
            k = (i+1) % n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    mesh(name, verts, faces, [m])


def oval(name, p, scale, m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=xyz(p))
    ob = bpy.context.object
    ob.name = name
    ob.scale = (scale[0], scale[2], scale[1])
    ob.data.materials.append(m)
    for face in ob.data.polygons:
        face.use_smooth = True


def ring(rx, rz, y, z=0., low=-pi, high=pi, n=40, fold=0.):
    def at(a):
        fold_factor = 1 + fold*(.6*cos(a*7)+.4*sin(a*13+.2))
        return (rx*sin(a)*fold_factor, y, z+rz*cos(a)*fold_factor)
    return [at(low+(high-low)*j/n) for j in range(n+1)]


def export(filename):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = next(o for o in bpy.context.selected_objects if o.type == 'MESH')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    bpy.context.object.name = filename.capitalize()
    bpy.ops.export_scene.gltf(filepath=str(OUT / (filename+'.glb')), export_format='GLB',
                              export_yup=True, export_animations=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


indigo = mat('Pânză indigo spălăcită', '37454f')
indigo_fold = mat('Fața îndoită a pânzei', '515e66')
selvedge = mat('Lizieră de in', '9c9585')
hair = mat('Păr castaniu la tâmplă', '602f20', .62)
glint = mat('Șuviță luminată', '7b4028', .63)
freckle = mat('Pistrui pe obraz', 'ae7559')
wool = mat('Lână cenușie brună', '5c4d43')
edge = mat('Tiv întors', '7e6c55')
patch = mat('Clin de întăritură', '685d51')
thread = mat('Cusătură de in', 'b39b74')
pine = mat('Fluier din lemn', 'af7b49', .58)
grain = mat('Fibra lemnului', '8a5e3d', .67)
bore = mat('Golul fluierului', '33261e')
cord = mat('Firul verde', '567d42')
cord_glint = mat('Răsucirea firului', '8eaa65')
leather = mat('Prindere de piele', '705545')
apron = mat('Foile șorțului', '474c43')
apron_panel = mat('Marginea țesută a șorțului', '5d5c4e')
linen = mat('Pânză de lucru', 'e0d1b3')
linen_inner = mat('Pânza întoarsă la manșetă', 'c5b69a')
for m, color in [(indigo,'37454f'), (indigo_fold,'515e66'), (wool,'5c4d43'), (patch,'685d51'),
                 (apron,'474c43'), (apron_panel,'5d5c4e'), (linen,'e0d1b3'), (linen_inner,'c5b69a')]:
    weave(m,color)

# Pânza urmărește linia părului; nu trece peste sprâncene ori urechi.
def cap_row(y, rx, rz, z, sag, skew=0.):
    return [(x+skew, y+sag*(cos(a)-1)+.003*sin(5*a), depth)
            for i, (x, _, depth) in enumerate(ring(rx, rz, y, z, fold=.017))
            for a in [-pi+tau*i/40]]


cap = [cap_row(.178,.151,.142,.004,.040), cap_row(.187,.161,.152,.004,.024),
       cap_row(.224,.171,.159,.003,.008), cap_row(.249,.165,.158,-.001,.006),
       cap_row(.274,.128,.120,-.012,.003,.003), cap_row(.291,.078,.079,-.015,.001,.005),
       cap_row(.303,.019,.032,-.023,0,.009), cap_row(.304,.001,.001,-.024,0,.007)]
cloth('Bascul de lucru, prins spre ceafă', cap, indigo)
cloth('Marginea răsucită', [cap[0], cap_row(.186,.155,.145,.004,.035),
      cap_row(.194,.164,.155,.004,.023)], indigo_fold)
for i in range(0, 40, 2):
    a = Vector(cap[1][i])
    b = Vector(cap[1][i+1])
    out = Vector((a.x, 0, a.z)).normalized()*.0023
    path('Puncte de tiv', [a.lerp(b,.1)+out, a.lerp(b,.6)+out], .0013, selvedge, 5)
for x in (-1, 1):
    p = [(x*.115,.171,.079),(x*.122,.157,.066),(x*.121,.136,.045),(x*.116,.113,.030)]
    path('Șuvițe la tâmplă', p, [( .010,.005),(.013,.009),(.010,.006),(.0018,.0018)], hair, 12)
    path('Șuvița subțire', [(a+x*.004,b-.007,c+.006) for a,b,c in p[:-1]]+[p[-1]],
         [.0021,.0026,.0019,.0006], glint, 6)
oval('Înnodare plată la ceafă', (-.038,.106,-.138), (.045,.023,.023), indigo_fold)
for i in (-1, 1):
    a = -.042+i*.022
    cloth('Colț de basma îndoit', [[(a-.025,.108,-.144),(a,.113,-.160),(a+.024,.106,-.146)],
          [(a-.033,.075,-.150),(a+i*.014,.075,-.178),(a+.028,.066,-.151)],
          [(a+i*.019,.043+.016*i,-.165),(a+i*.030,.042+.016*i,-.163),(a+i*.032,.045+.016*i,-.159)]],
          indigo if i < 0 else indigo_fold)
# Pistrui pe suprafața pomeților, nu pe ochi sau pleoape; raza e în planul feței.
for x,y,z,r in [(-.079,.101,.101,.0028),(-.068,.094,.1085,.0019),(-.082,.090,.0918,.0015),
                (-.070,.108,.1086,.0016),(.070,.093,.1064,.0016),(.082,.098,.0971,.0020)]:
    oval('Pistrui', (x,y,z), (r,r*.75,.0009), freckle)
export('cap')

# Pieptar fără mâneci: două foi petrecute, tiv și cârlige ascunse de suprapunere.
body = [(.052,.173,.158,.005),(.068,.175,.164,.004),(.137,.177,.142,.003),
        (.251,.188,.150,.006),(.384,.197,.155,.010),(.467,.195,.145,.003),
        (.515,.181,.129,-.006),(.561,.147,.105,-.011),(.580,.114,.095,-.007),(.594,.091,.080,-.006)]

def torso_r(j, low, high, n=32, offset=0.):
    y,x,z,back = body[j]
    return ring(x+offset,z+offset,y,back,low,high,n,.033)


cloth('Spatele și foaia dreaptă', [torso_r(j,-.37+j*.060,4.20-j*.015) for j in range(len(body))], wool)
front = [torso_r(j,-1.89,-.23+j*.061,18,.007) for j in range(len(body))]
cloth('Foaia stângă petrecută', front, patch)
line = [Vector(row[-1]) + Vector((0,0,.002)) for row in front]
path('Bentiță de margine', line, [(.0065,.0031)]*len(line), edge)
path('Tiv inferior', torso_r(0,-pi,pi,48,.003), (.007,.003), edge)
path('Răscroiala gâtului', torso_r(9,-1.88,4.065,38,.002), (.005,.0032), edge)
for a,b in zip(line,line[1:]):
    for j in range(max(1, round((b-a).length/.015))):
        n=max(1, round((b-a).length/.015))
        p=a.lerp(b,(j+.18)/n)+Vector((-.006,0,.003))
        q=a.lerp(b,(j+.58)/n)+Vector((-.008,0,.003))
        path('Pas de cusătură', [p,q], .0014, thread, 6)
for y,x,z in [(.15,.021,.148),(.29,.037,.164),(.41,.058,.164)]:
    oval('Nasture de corn', (x,y,z), (.009,.008,.004), leather)
    path('Ață peste nasture', [(x-.003,y-.001,z+.004),(x+.003,y+.001,z+.004)], .0013, thread, 5)

# Fluier tubular: găurile de deget și fereastra au goluri reale, cu pereți modelați.
base = Vector((-.071,.233,.173))
axis = Vector((-.28,.96,.08)).normalized()
frontward = (Vector((0,0,1))-axis*axis.z).normalized()
across = axis.cross(frontward)

def reed(t, a, r=.015):
    return base+t*axis+r*(cos(a)*frontward+sin(a)*across)


levels = [0,.003,.020,.041,.046,.054,.064,.071,.080,.091,.100,.111,.122,.136,.146,.159,.178,.188,.197,.203]
count = 40
holes = {4,6,8,10,12,14,16}
yarn_radius = [.0127,.0156,*[.0148]*15,.014,.0131,.0115]
points = [reed(t,tau*i/count,r) for t,r in zip(levels,yarn_radius) for i in range(count)]
faces = []
colors = []
for j in range(len(levels)-1):
    for i in range(count):
        k=(i+1)%count
        a,b,c,d=j*count+i,j*count+k,(j+1)*count+k,(j+1)*count+i
        if j in holes and (i < (3 if j==16 else 2) or i >= count-(3 if j==16 else 2)):
            ts = (levels[j],levels[j],levels[j+1],levels[j+1])
            deep = len(points)
            points.extend(reed(t,tau*h/count,.009) for t,h in zip(ts,(i,k,k,i)))
            faces.extend([(a,b,deep+1,deep),(b,c,deep+2,deep+1),(c,d,deep+3,deep+2),
                          (d,a,deep,deep+3),(deep,deep+1,deep+2,deep+3)])
            colors.extend([2]*5)
        else:
            faces.append((a,b,c,d))
            colors.append(1 if i in (4,11,26,34) or j in (0,18) else 0)
# Capetele au o buză și o cameră întunecată; nimic nu obturează gura țevii.
for row,t,offset in [(0,0,.016),(len(levels)-1,levels[-1],-.015)]:
    inner = len(points)
    points.extend(reed(t+offset,tau*i/count,.008) for i in range(count))
    for i in range(count):
        j=(i+1)%count
        face = (row*count+j,row*count+i,inner+i,inner+j)
        faces.append(face if row==0 else face[::-1]); colors.append(2)
    faces.append(tuple(inner+i for i in (range(count) if row==0 else reversed(range(count)))))
    colors.append(2)
mesh('Fluier cu fereastră, găuri și alezaj', points, faces, [pine, grain, bore], colors)

# Legătura verde: câteva spire, ochi în toarta de piele, nod și două capete inegale.
wrap = [reed(.142+k*.00064,-1.0+k*tau/16,.017) for k in range(35)]
path('Spire verzi', wrap, .0031, cord, 8)
for k in range(0, 32, 3):
    path('Torsiunea firului', [v+Vector((0,.0013,.0017)) for v in wrap[k:k+2]], .0011, cord_glint, 5)
knot = reed(.160,.28,.018)
loop = [knot, knot+Vector((.008,.012,.011)), knot+Vector((.021,.025,.004)),
        knot+Vector((.030,.049,-.027)), knot+Vector((.025,.062,-.037)),
        knot+Vector((.013,.051,-.041)), knot+Vector((.008,.026,-.004)), knot+Vector((.002,.007,.002)), knot]
path('Ochiul de legătură', loop, .0034, cord, 9)
oval('Nod la fluier', knot, (.0067,.0076,.0051), cord)
for i in (-1,1):
    p = knot+Vector((i*.005,-.004,.003))
    path('Capete libere', [p,p+Vector((i*.008,-.020,.006)),p+Vector((i*.014,-.044,.004)),
         p+Vector((i*.007,-.072 if i==1 else -.053,.001))], [.0034,.0032,.0027,.001], cord, 8)
p = loop[4]+Vector((0,-.013,-.012))
path('Toartă de piele în cusătură', [p+Vector((0,.023,-.010)),p+Vector((0,.013,.012)),
     p+Vector((0,-.006,.010)),p+Vector((0,-.016,-.010))], [(.008,.003)]*4, leather, 8)
# Brida de piele ține capătul jos la mers.
p = reed(.022,0,.014)
path('Brida de jos', [p+Vector((-.026,.006,-.025)),p+Vector((-.012,.001,.003)),
     p+Vector((.011,-.006,.004)),p+Vector((.026,-.010,-.027))], [(.009,.0023)]*4, leather, 8)
export('pieptar')

# Șorț din două foi, cu folduiri mai adânci spre poale și o dublură la muchie.
hem = [(-.688,.271,.272,.020),(-.671,.272,.279,.017),(-.59,.264,.272,.022),
       (-.46,.249,.261,.027),(-.28,.222,.230,.028),(-.12,.190,.195,.024),
       (-.045,.171,.170,.016),(.023,.155,.160,.017)]

def hem_row(row, lo, hi, n=24, offset=0.):
    y,x,z,shift = row
    return [(x, y+.010*sin(a*3.4+.3)*(1.-max(0,(y+.682))/.72), depth)
            for i,(x,_,depth) in enumerate(ring(x+offset,z+offset,y,shift,lo,hi,n,.042))
            for a in [lo+(hi-lo)*i/n]]


cloth('Foaia de lână', [hem_row(r,-.93,.84) for r in hem], apron)
cloth('Dublură în muchia din dreapta', [hem_row(r,.59,.87,10,.003) for r in hem], apron_panel)
cloth('Tiv de lână întors', [hem_row(r,-.935,.873,32,.004) for r in hem[:2]], apron_panel)
# Dublură pe locul frecat când se lasă în genunchi; tăietura urmează urzeala.
repair = [hem_row(r,-.45,-.03,8,.004) for r in [(-.59,.264,.272,.022),(-.555,.261,.271,.022),
          (-.51,.255,.267,.026),(-.478,.251,.264,.026)]]
cloth('Întăritură de genunchi',repair,apron_panel)
for row in (repair[0],repair[-1]):
    for i in range(len(row)-1):
        a,b = map(Vector,row[i:i+2]); a.z+=.002; b.z+=.002
        path('Tighele scurte pe întăritură',[a.lerp(b,.12),a.lerp(b,.57)],.0012,thread,5)
for a in (-.925,.66):
    pts = [Vector(hem_row(r,a,a,1,.005)[0]) for r in hem]
    for p,q in zip(pts,pts[1:]):
        n = max(1,round((q-p).length/.02))
        for k in range(n):
            path('Cusătura șorțului',[p.lerp(q,(k+.08)/n),p.lerp(q,(k+.44)/n)],.0014,thread,5)
export('sort')

# Adaosuri mobile. Razele front/lateral/spate urmăresc volumele mânecii în repaus;
# nervurile păstrează o mică rezervă pe dosul cotului.
def sleeve_row(y, front, side, back, reserve):
    return [(x*(1+.024*cos(i*tau*5/40)),y,z) for i,(x,_,z) in enumerate(
        ring(side+reserve,(front+back)*.5+reserve,y,(front-back)*.5,fold=.017))]


upper = [(-.285,.075,.076,.075,.001),(-.254,.079,.082,.080,.003),
         (-.225,.083,.086,.084,.003),(-.196,.086,.092,.093,.005),
         (-.165,.092,.093,.098,.006),(-.136,.092,.098,.100,.006),
         (-.108,.091,.098,.100,.006),(-.081,.092,.096,.097,.005),
         (-.052,.092,.090,.093,.005),(-.023,.085,.084,.083,.004),
         (.006,.075,.076,.074,.003),(.019,.065,.067,.067,0.)]
cloth('Mâneca de pânză, partea de sus', [sleeve_row(*r) for r in upper], linen)
export('maneca')

lower = [(-.272,.059,.060,.060,.004),(-.255,.064,.069,.061,.004),
         (-.230,.074,.070,.072,.005),(-.201,.082,.081,.079,.006),
         (-.173,.090,.086,.087,.007),(-.144,.092,.090,.087,.007),
         (-.113,.089,.091,.085,.006),(-.082,.084,.084,.082,.005),
         (-.054,.080,.079,.078,.004),(-.023,.075,.076,.073,.003),
         (.005,.067,.075,.068,.002)]
cloth('Mâneca de pânză, antebraț', [sleeve_row(*r) for r in lower], linen)
cloth('Manșetă îndoită', [sleeve_row(-.289,.049,.051,.056,.001),
      sleeve_row(-.280,.057,.058,.060,.001),sleeve_row(-.270,.063,.065,.063,.002),
      sleeve_row(-.257,.067,.071,.065,.003)], linen_inner)
path('Nervura la manșetă', sleeve_row(-.277,.059,.061,.062,.002), (.0015,.0011), thread)
export('manseta')
