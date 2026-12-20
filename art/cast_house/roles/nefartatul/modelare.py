"""Sursă originală Blender/bpy. Rulare: python modelare.py (într-un mediu cu bpy).
Coordonate de lucru Godot; numai piesele noi, fără corp, materiale externe sau rig.
"""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def blender(p):
    return (p[0], -p[2], p[1])


def material(name, hex_rgb, rough=.87, fabric=False):
    def linear(c):
        c /= 255
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055)**2.4
    m = bpy.data.materials.new(name)
    srgb8 = tuple(int(hex_rgb[i:i+2], 16) for i in (0, 2, 4))
    rgb = tuple(map(linear, srgb8))
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Roughness'].default_value = rough
    if fabric:
        image = bpy.data.images.new('Țesătură ' + name, 96, 96)
        rng = Random(19)
        pixels = []
        for y in range(96):
            for x in range(96):
                k = (.93 + .07*cos((x+.4)*tau/4)*sin((y+.8)*tau/4)
                     + .046*cos((x+y)*tau/8) + rng.uniform(-.021,.021))
                pixels.extend((*[min(1, v*k/255) for v in srgb8], 1))
        image.pixels[:] = pixels
        image.pack()
        tex = m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image = image
        m.node_tree.links.new(tex.outputs['Color'], p.inputs['Base Color'])
    return m


def mesh(name, verts, faces, mat, *, smooth=False, uv=None, thickness=0, bevel=0):
    me = bpy.data.meshes.new(name)
    me.from_pydata([blender(v) for v in verts], [], faces)
    assert not me.validate(verbose=True), name
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = smooth
    if uv:
        layer = me.uv_layers.new()
        for loop in me.loops:
            layer.data[loop.index].uv = uv[loop.vertex_index]
    if thickness:
        mod = ob.modifiers.new('Dosul și grosimea', 'SOLIDIFY')
        mod.thickness = thickness
        mod.offset = 0
    if bevel:
        mod = ob.modifiers.new('Muchie tocită', 'BEVEL')
        mod.width = bevel
        mod.segments = 2
        mod.angle_limit = .44
    return ob


def grid(name, rows, mat, thick=0):
    n, m = len(rows), len(rows[0])
    f = [(i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j)
         for i in range(n-1) for j in range(m-1)]
    return mesh(name, sum(rows, []), f, mat, smooth=True, thickness=thick,
                uv=[(3*j/(m-1), 2*i/(n-1)) for i in range(n) for j in range(m)])


def tube(name, points, radii, mat, flat=1):
    points = list(map(Vector, points))
    verts, n = [], 7
    for i, p in enumerate(points):
        d = (points[min(i+1, len(points)-1)]-points[max(i-1, 0)]).normalized()
        ref = Vector((0,0,1)) if abs(d.z)<.94 else Vector((1,0,0))
        u, v = d.cross(ref).normalized(), d.cross(d.cross(ref).normalized())
        verts.extend(tuple(p + radii[i]*(cos(k*tau/n)*u + flat*sin(k*tau/n)*v)) for k in range(n))
    faces = [tuple(range(n-1,-1,-1))]
    for i in range(len(points)-1):
        for j in range(n):
            a, b = i*n+j, i*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    return mesh(name, verts, faces, mat, smooth=True)


def prism(name, outline, front, back, mat, trans=lambda x,y,z:(x,y,z), edge=.001):
    n = len(outline)
    pts = [trans(x,y,z) for z in (front, back) for x,y in outline]
    faces = [tuple(range(n)), tuple(range(2*n-1,n-1,-1))]
    faces += [((i+1)%n,i,i+n,n+(i+1)%n) for i in range(n)]
    return mesh(name, pts, faces, mat, bevel=edge)


def export(name):
    objs = list(bpy.context.scene.objects)
    assert objs and all(o.type == 'MESH' and o.data.polygons for o in objs), name
    bpy.ops.export_scene.gltf(filepath=str(HERE/(name+'.glb')), export_format='GLB',
                              export_yup=True, export_apply=True, export_animations=False,
                              export_skins=False, export_cameras=False, export_lights=False)
    for ob in objs:
        bpy.data.objects.remove(ob, do_unlink=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
body = material('Lână bătută, sură-albăstrie','46565d',fabric=True)
facing = material('Tiv întors, bleumarin','303d47',fabric=True)
patch = material('Petec din foaie recuperată','657575',fabric=True)
crease = material('Cusătură în umbră','344246')
flax = material('In ceruit','ab9780')
flax_dark = material('In pătat de lut','786853')

# Pântecele glugii: foaie în jurul cefei, mic clin coborât spre umărul stâng.
# Muchia din față lasă liber ovalul feței; îndoitura înaltă taie linia calotei vechi.
hood_rows = [  # y, rază x, centru z, rază z, unghiul deschiderii, căderea capetelor
    (-.101,.170,-.032,.147,1.04,-.005),
    (-.078,.173,-.032,.153,1.00,-.012),
    (-.036,.169,-.027,.158,.90,-.021),
    (.018,.160,-.024,.151,.83,-.008),
    (.081,.151,-.020,.148,.82,.001),
    (.136,.149,-.018,.148,.84,.005),
    (.188,.146,-.015,.145,.80,.004),
    (.231,.134,-.014,.153,.65,-.013),
    (.267,.118,-.022,.153,.36,-.024),
    (.290,.098,-.035,.140,.085,-.034),
    (.309,.075,-.042,.118,0,0),
    (.325,.046,-.057,.069,0,0),
    (.330,.0008,-.064,.001,0,0),
]


def hood(row, t):
    y, wx, z0, wz, opening, drop = hood_rows[row]
    a = opening+(tau-2*opening)*t
    rim = abs(2*t-1)**5
    flap = 1.18 if t > .5 else .77
    x = wx*sin(a) - .020*(y/.35)**4 + .006*sin(t*tau)*sin((y+.08)*9)
    y += drop*rim*flap + (.009*sin(a+.7)*rim if row<10 else 0)
    z = z0 + wz*cos(a) + rim*(.018 if row<3 else .011)
    z += .005*cos(6*a+.6*row)*sin(pi*t)**2 if row<11 else 0
    return (x,y,z)


hood_grid = [[hood(i,j/48) for j in range(49)] for i in range(len(hood_rows))]
grid('Glugă, foaie încrețită și clin la ceafă',hood_grid,body,.0045)
for side in (0,1):
    t = float(side)
    strip = [[hood(i,t),hood(i,t+(.026 if side==0 else -.026))] for i in range(10)]
    strip = [[(x,y,z+.004) for x,y,z in row] for row in strip]
    grid('Dublură de protecție la muchie',strip,facing,.005)
    rim = [row[0] for row in strip]
    tube('Tiv rulat',rim,[.0040]*len(rim),facing)
    for i,(a,b) in enumerate(zip(rim,rim[1:])):
        a,b = Vector(a),Vector(b)
        m = max(1,round((b-a).length/.015))
        for j in range(m):
            p = a.lerp(b,(j+.18)/m)
            q = a.lerp(b,(j+.64)/m)
            q.x += .005*(1 if side==0 else -1)
            lift = Vector((0,0,.0020))
            tube('Împunsătură din tiv', [p+lift, (p+q)/2+lift*1.6, q+lift], [.0008,.0012,.00065],flax_dark)
spine = [(p[0],p[1]+.003,p[2]-.003) for p in (row[24] for row in hood_grid)]
tube('Cusătura clinului pe ceafă',spine,[.0021]*len(spine),crease)

# Șuvițele originale urmează tâmpla și unghiul mandibulei, nu pleoape sau buze.
hair = material('Brun stins la tâmple','463932')
hair_light = material('Brun în lumina rece','66574a')
gray = material('Fire cărunte','7e7163')
for s in (-1,1):
    for i in range(5):
        w = (i-2)*.0042
        root = [(s*(.101+w),.202-i*.002,.088+i*.002), (s*(.113+w),.160,.087+i*.001),
                (s*(.112+w),.117,.096+i*.001), (s*(.103+w),.082,.091+i*.002),
                (s*(.089+w),.057-i*.0015,.075+i*.0011)]
        tube('Favorit pieptănat la tâmplă',root,[.0032,.0042,.0040,.0036,.00045],
             hair_light if i in (0,3) else hair,.65)
    for i in range(6):
        r = (i+.65)/6
        top = (s*(.019+r*.040),.007+.009*r,.118+.011*(1-r))
        ridge = (s*(.016+r*.027),-.022,.122+.010*(1-r))
        tip = (s*(.012+r*.017),-.071+.024*r+(s==1)*.007,.102+.009*(1-r))
        tube('Barbă strânsă, vârf despicat', [top,ridge,tip], [.0014,.0032,.00045],
             gray if (i,s) in ((2,-1),(4,1)) else (hair_light if i in (0,3) else hair),.72)
export('gluga')

# Umerezul este o foaie îndoită, petrecută pieziș, nu zale sau pieptar rigid.
# Sub brațe nu există extensii; inelul de deasupra rămâne sub pivoul capului.
# Valorile rândului: lățimea stânga/dreapta, înălțimea la stânga/mijloc/dreapta, adâncimea frontală.
sections = [
    (-.154,.077,.397,.332,.476,.150),
    (-.160,.104,.436,.379,.507,.153),
    (-.163,.121,.478,.428,.534,.153),
    (-.146,.121,.519,.481,.554,.143),
    (-.112,.107,.550,.528,.566,.119),
    (-.086,.084,.570,.558,.577,.099),
    (-.067,.064,.589,.582,.591,.074),
]


def wrap(row, t):
    l,r, yl,yc,yr, zc = sections[row]
    x = l+(r-l)*t
    a = (x-l)/(-l) if x<=0 else (r-x)/r
    hem = yc + ((yl if x<0 else yr)-yc)*(1-a)**1.20
    depth = zc - (.047 if row<4 else .030)*(abs(x)/(abs(l) if x<=0 else r))**1.8
    fold = cos(t*tau*2.50+.31*row)*sin(pi*t)**2
    lap = max(0,1-row/4)*max(0,1-abs(t-.27)/.26)**1.5
    return x,hem+.006*fold,depth+.008*fold+.016*lap


wrap_grid = [[wrap(i,j/28) for j in range(29)] for i in range(len(sections))]
grid('Umerez petrecut peste cămașă',wrap_grid,body,.005)
hem = [(x,y,z+.003) for x,y,z in wrap_grid[0]]
tube('Foaie dublată la marginea udă',hem,[.004]*len(hem),facing)
# Întoarcerea tivului se pierde în cămașă, nu lasă foaia să plutească.
grid('Dosul tivului întors', [hem,[(x,y+.011,z-.020) for x,y,z in hem]],facing,.002)
def patch_point(v, u, lift):
    t = .16+.22*u+.04*v
    y = .20+1.30*v+.20*u
    p = Vector(wrap(int(y),t)).lerp(Vector(wrap(int(y)+1,t)), y%1)
    return p+Vector((0,0,lift))


grid('Petec tăiat de-a lungul firului',
     [[patch_point(i/5,j/10,.004) for j in range(11)] for i in range(6)],patch,.002)
for i in range(6):
    u = (i+.5)/6
    tube('Cusătură oblică din in', [patch_point(v,u+shift,lift)
         for v,shift,lift in ((-.09,-.03,.004),(.015,0,.009),(.14,.02,.006))],
         [.0012,.0016,.0010], flax if i%3!=1 else flax_dark)
# Cheotoare oblică, o buclă între capetele textile. Nu adaugă rang.
pin = Vector((.064,.526,.125))
loop = [pin+Vector((.015*cos(a*tau/16), .010*sin(a*tau/16), .005+.005*sin(a*tau/16)**2)) for a in range(17)]
tube('Cheotoare din in răsucit',loop,[.0024]*len(loop),flax_dark)
tube('Opritor de corn mat',[pin+Vector(p) for p in ((-.017,-.004,.012),(0,0,.016),(.017,.004,.013))],
     [.0038,.0048,.0031],material('Corn fără lustru','5c4c3a',.78))
export('umerez')

# Urma de la Fântâna de lut: o tăbliță de buzunar și două bucăți turtite de argilă.
# Fața scrisă e întoarsă dinspre potecă. Dosul nu are slove.
wood = material('Arin, dos nescris','675144')
rim_wood = material('Arin tocit cu palma','8b7054')
graft = material('Așchie de arin pusă la colț','ab8c68')
pore = material('Vână de lemn','514136')
slate = material('Ardezie mată','3b4649')
chalk = material('Praf de cretă','c7beb0')
clay = material('Lut tasat, brun stins','866e5c')
clay_dark = material('Lut în spărtură','6b564d')


def mark(x,y,z):
    # gura rostului este lateral față de traseu, la nivelul ancorei, nu în fântână
    yaw, tilt = -.39, -.22
    py,pz = y*cos(tilt)-z*sin(tilt), y*sin(tilt)+z*cos(tilt)
    return (-.63+x*cos(yaw)+pz*sin(yaw), .085+py, -.86-x*sin(yaw)+pz*cos(yaw))


board = [(-.139,-.043),(.128,-.044),(.153,-.016),(.146,.150),(.128,.165),(-.123,.173),(-.145,.152),(-.151,-.022)]
prism('Tăbliță din arin cu muchie teșită',board,.015,-.015,wood,mark,.004)
inset = [(-.124,-.026),(.117,-.028),(.135,-.009),(.129,.140),(-.120,.154),(-.129,.143)]
prism('Fața de scris încastrată',list(reversed(inset)),-.018,-.012,slate,mark,.0018)
for i in range(len(board)):
    a,b = Vector(board[i]),Vector(board[(i+1)%len(board)])
    a,b = a.lerp(b,.055),b.lerp(a,.055)
    tube('Muchie tocită longitudinal', [mark(*p,.009) for p in (a,a.lerp(b,.5),b)],
         [.0018,.0028,.0015],rim_wood,.65)
# Petecul se vede pe ambele fețe; trei prinderi trec dintr-una într-alta.
corner = [(.092,.161),(.103,.133),(.146,.118),(.146,.150),(.128,.165)]
prism('Colț despicat, petec de lemn',corner,.017,-.020,graft,mark,.0019)
for i in range(3):
    x,y = .106+i*.013,.151-i*.006
    for face in (-1,1):
        z = face*(.0205 if face==-1 else .0185)
        for p,q in ((-.008,.005),(.008,-.006)):
            tube('Gaură de ac', [mark(x+p,y+q,z),mark(x+p+.001,y+q+.001,z+face*.001)],
                 [.0028,.0023],pore)
        tube('Fir de in trecut prin muchia crăpată',
             [mark(x-.008,y+.005,z),mark(x,y,z+face*.0039),mark(x+.008,y-.006,z)],
             [.0014,.0020,.0013],flax if i!=2 else flax_dark)
rng=Random(87)
for i in range(12):
    y=-.024+i*.014+rng.uniform(-.002,.002)
    a=rng.uniform(-.128,-.087)
    b=rng.uniform(.028,.116)
    tube('Fibră în dosul nescris', [mark(a,y,.0154),mark(a*.28,y+.002,.0158),mark(b,y-.001,.0153)],
         [.0002,.00075,.0002],rim_wood if i%4==0 else pore,.56)
# Urme de cretă, nu nume noi. Jos se vede numai rândul curat îngrijit.
for row,num in ((.106,9),(.075,8),(.041,5)):
    for i in range(num):
        x = -.104+.022*i+rng.uniform(-.005,.003)
        y = row + rng.uniform(-.004,.003)
        tail = rng.uniform(-.005,.009)
        tube('Urmă de cretă întreruptă', [mark(x-.002,y-rng.uniform(.003,.010),-.0193),
              mark(x,y+.005,-.0197),mark(x+tail,y+.005+rng.uniform(-.004,.004),-.0193)],
             [.00055,.00105,.00035],chalk,.62)
tube('Marginea rândului lăsat liber', [mark(x,.008+.001*cos(54*x),-.0184) for x in (-.105,-.077,-.046,0,.046,.078,.105)],
     [.0009]*7,chalk,.58)


def lump(name, cx, cz, rx, rz, h, phase, mat):
    pts=[]
    for y,k in ((-.012,.89),(.017,1), (h*.76,.91),(h,.59)):
        for i in range(7):
            a=i*tau/7
            rr=k*(1+.14*sin(i*2.73+phase))
            pts.append((cx+rx*rr*cos(a),y+.008*sin(a*2+phase),cz+rz*rr*sin(a)))
    faces=[tuple(range(7)),tuple(range(27,20,-1))]
    for j in range(3):
        for i in range(7):
            a=j*7+i
            b=j*7+(i+1)%7
            faces.append((b,a,a+7,b+7))
    mesh(name,pts,faces,mat,bevel=.004)


lump('Muchia spartă din lut',-.63,-.920,.191,.047,.075,.4,clay_dark)
lump('Ciobul dinspre potecă',-.64,-.810,.175,.038,.057,1.3,clay)
lump('Grăunte de lut desprins',-.405,-.810,.032,.029,.024,2,clay)
export('tablia')
