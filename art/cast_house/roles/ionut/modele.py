"""Sculptura originală și tiparele în metri, în reperele articulațiilor Godot.
Rulare: Python cu bpy 4.5, din orice director. Scrie GLB-urile lângă acest fișier.
"""
from math import cos, exp, pi, sin, tau
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent
rng = Random(21)


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def mat(name, color, rough=.83):
    material = bpy.data.materials.new(name)
    rgb = tuple(linear(int(color[i:i+2],16)/255) for i in (0,2,4))
    material.diffuse_color = (*rgb, 1)
    material.use_nodes = True
    p = material.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = material.diffuse_color
    p.inputs['Roughness'].default_value = rough
    return material


def grid(cols, rows, at):
    return [[at(i/cols, j/rows) for i in range(cols+1)] for j in range(rows+1)]


def mesh(name, v, faces, material, smooth=True, closed=False):
    assert v and faces and all(all(0 <= i < len(v) for i in face) for face in faces)
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x,y,z in v], [], faces)
    assert not data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(material)
    for p in data.polygons: p.use_smooth = smooth
    if closed:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
    return obj


def sheet(name, g, material, thickness=.002, folded=(0,0,-1)):
    m, n = len(g), len(g[0])
    front = [v for row in g for v in row]
    back = [tuple(a+d*thickness for a,d in zip(pt,folded)) for pt in front]
    size = len(front)
    faces = []
    for j in range(m-1):
        for i in range(n-1):
            a = j*n+i
            quad = (a,a+1,a+n+1,a+n)
            faces.extend((quad, tuple(k+size for k in reversed(quad))))
    border = list(range(n)) + [j*n+n-1 for j in range(1,m)]
    border += list(range(size-2,size-n-1,-1)) + [j*n for j in range(m-2,0,-1)]
    faces += [(a,b,b+size,a+size) for a,b in zip(border, border[1:]+border[:1])]
    return mesh(name, front+back, faces, material, closed=True)


def tube(name, points, radii, material, sides=8):
    v = []
    for i, (p, width) in enumerate(zip(map(Vector, points), radii)):
        tang = (Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])).normalized()
        axis = Vector((0,0,1)) if abs(tang.z) < .94 else Vector((1,0,0))
        a = tang.cross(axis).normalized()
        b = tang.cross(a)
        v.extend(p+width*(a*cos(k*tau/sides)+b*sin(k*tau/sides)) for k in range(sides))
    faces = [(i*sides+k,i*sides+(k+1)%sides,(i+1)*sides+(k+1)%sides,(i+1)*sides+k)
             for i in range(len(points)-1) for k in range(sides)]
    faces += [tuple(range(sides-1,-1,-1)),tuple(range(len(v)-sides,len(v)))]
    return mesh(name, v, faces, material, closed=True)


def bead(name, p, r, material):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=(p[0],-p[2],p[1]))
    o = bpy.context.object
    o.name = name
    for v in o.data.vertices:
        v.co.x *= r[0]
        v.co.y *= r[2]
        v.co.z *= r[1]
    o.data.materials.append(material)
    for f in o.data.polygons: f.use_smooth = True
    return o


def join_materials():
    for material in {o.data.materials[0] for o in bpy.context.scene.objects if o.type == 'MESH'}:
        bpy.ops.object.select_all(action='DESELECT')
        same = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.data.materials[0] == material]
        if len(same) == 1: continue
        for o in same: o.select_set(True)
        bpy.context.view_layer.objects.active = same[0]
        bpy.ops.object.join()
        bpy.context.object.name = material.name


def export(name):
    join_materials()
    assert all(o.type == 'MESH' for o in bpy.context.scene.objects)
    bpy.ops.export_scene.gltf(filepath=str(DEST / (name+'.glb')), export_format='GLB',
                              export_yup=True, export_animations=False, export_skins=False,
                              export_cameras=False, export_lights=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


# Profil de calotă întins peste creștet, mai ridicat la șuvița din stânga.
# Părul canonic rămâne dedesubt, la tâmple și spre ceafă.
# Înălțime, rază la tâmplă, la frunte și la ceafă.
profile = [(.041,.107,.119,.108),(.055,.118,.128,.120),(.075,.130,.139,.132),
           (.110,.142,.153,.143),(.140,.145,.155,.143),(.169,.147,.156,.143),
           (.191,.146,.159,.140),(.211,.142,.152,.135),(.230,.129,.135,.119),
           (.250,.100,.115,.091),(.269,.071,.086,.061),(.282,.052,.061,.045),
           (.291,.034,.043,.032),(.297,.017,.024,.016),(.300,.001,.002,.001)]


def section(y):
    for (lo,*a),(hi,*b) in zip(profile,profile[1:]):
        if y <= hi:
            t = (y-lo)/(hi-lo)
            return [x+t*(z-x) for x,z in zip(a,b)]
    return profile[-1][1:]


def hair_point(a, t):
    front = (1+cos(a))*.5
    rim = .042 + .154*front**2.15 + .006*sin(a)*front**3
    rim -= .010*exp(-((a+.26)/.25)**2)
    y = rim + (.300-rim)*t
    side, brow, nape = section(y)
    c = cos(a)
    radius = side*(1-c*c)+(brow if c>0 else nape)*c*c
    radius += .0055*max(0,c)*sin(a)**2*exp(-((y-.215)/.040)**2)
    sweep = a + .44*t + .37*t*sin(a+.7)
    waves = (.0019*sin(sweep*26+.6*sin(a*3))+.00075*sin(sweep*43))*sin(pi*(.08+.91*t))
    tuft = exp(-((a+.56)/.52)**2)*sin(pi*t)**1.6
    x = (radius+waves)*sin(a) - .011*t*t - .012*tuft
    return x, y+.014*tuft, -.010+(radius+waves)*c+.013*tuft


def head():
    hair = mat('Castaniu pieptănat', '6d3b2b', .77)
    v = [hair_point(i*tau/112-pi,j/36) for j in range(37) for i in range(112)]
    v += [(x*.98,y+.002,(z+.01)*.98-.01) for x,y,z in v[:112]]
    faces = [(j*112+i,j*112+(i+1)%112,(j+1)*112+(i+1)%112,(j+1)*112+i)
             for j in range(36) for i in range(112)]
    faces += [tuple(range(36*112,37*112))]
    faces += [(37*112+i,37*112+(i+1)%112,(i+1)%112,i) for i in range(112)]
    cap = mesh('Vârtej și cărare frântă', v, faces, hair)
    # Tonul firelor e copt în plasă; nu depinde de shaderul feței.
    layer = cap.data.color_attributes.new(name='Luciu pârlit de soare', type='FLOAT_COLOR', domain='POINT')
    for idx, item in enumerate(layer.data):
        a=(idx%112)*tau/112-pi
        t=min(idx//112,36)/36
        shade=.79+.11*sin(a*23+12*t)+.085*sin(a*7+3*t)
        item.color=(shade,shade*.985,shade*.972,1)
    skin = mat('Cartilaj, culoarea profilului Ionuț', 'dfac83')
    for side in (-1,1):
        drift = .0018 if side < 0 else -.0006
        ear = [(side*(x+drift),y,z) for x,y,z in [(.126,.082,.021),(.132,.088,.028),
               (.136,.099,.034),(.137,.111,.038),(.137,.120,.038),(.133,.129,.033),(.125,.133,.026)]]
        tube('Marginea urechii', ear, [.001,.0035,.0044,.004,.004,.0034,.001],skin,10)
        fork = [(side*(x+drift),y,z) for x,y,z in [(.128,.099,.022),(.129,.108,.023),
                 (.130,.115,.024),(.132,.121,.030)]]
        tube('Relieful din interiorul urechii', fork, [.001,.0025,.0029,.001],skin)
    dust = mat('Făină pe obraz', 'e4c6a3')
    dust_pale = mat('Grăunțe palide', 'e9d3b2')
    # Obrazul fix de lângă aripa nasului, în afara deschiderii gurii.
    for i in range(30):
        t=rng.random()
        x=.043+.035*t
        y=.086 + .006*sin(t*pi) + rng.uniform(-.005,.005)
        z=.112-.007*t*t + (y-.087)*(.45-.25*t)
        w=rng.uniform(.0008,.0029)*(1-.32*t)
        bead('Praf prins pe obraz', (x,y,z), (w,w*.58,.00066),dust if i%5 else dust_pale)


cream = mat('In aspru spălat', 'b2a183')
edge = mat('Tiv întors', '918065')
work = mat('Pânza scurtă de lucru', '968066')
work2 = mat('Partea ferită de făină', '685441')
thread = mat('Ață de in', 'c5b498')
blue = mat('Trei împunsături de ață albastră', '535d69')
repair = mat('Întăritură din dosul cârpei', '968469')


def cloth_corner(map_point, flatten):
    def face(u,v):
        x=(u-.5)*(.094-.014*v)+.010*v*v
        y= -.110*v + .008*(u-.5)*v*v
        z=.005*sin(u*pi)+.003*sin(u*3*pi+.5)*v+.004*v*v
        return x,y,z
    normal = (0,-1,0) if flatten else (0,0,-1)
    def at(u,v,d=0):
        x,y,z=face(u,v)
        return map_point((x,y,z+d))
    sheet('Cârpă de făină, față',grid(18,18,at),cream,.002,normal)
    sheet('Cârpă întoarsă din două',grid(13,12,lambda u,v:at(.08+.89*u,.02+.83*v,-.0045)),repair,.002,normal)
    sheet('Colț peticit peste gaură',grid(7,7,lambda u,v:at(.09+u*.44+.046*v,.65+v*.28-.07*u,.0018)),repair,.001,normal)
    for seam in ([at(.052,v/24,.0016) for v in range(25)], [at(1-u/20,.950,.0014) for u in range(21)]):
        tube('Cusătura de la tivul cârpei',seam,[.00127]*len(seam),edge,6)
    for u in (.16,.285,.41):
        points=[at(u,.77,.0024),at(u+.028,.815,.0039),at(u+.058,.86,.0025)]
        tube('Împunsătură',points,[.0007,.00165,.0007],blue,8)
    # Pulberea rămasă în țesătură, lăsată mai rară spre margini.
    for i in range(38):
        u=rng.uniform(.09,.92); v=rng.uniform(.13,.72)
        p=at(u,v,.001)
        w=rng.uniform(.0006,.0023)
        bead('Făină uscată în fire',p,(w,.0006,w*.6) if flatten else (w,w*.6,.00055),thread)


def apron():
    def face(u,v):
        y = .388-.605*v+.016*(u-.5)*v*v
        w=.083 + .051*sin(v*pi*.53)+.002*cos(v*tau)
        x=(2*u-1)*w-.008*v
        z=.161-.016*(abs(2*u-1)**2)-.009*v+.008*sin(u*tau*2.7+.3)*sin(pi*v*.91)
        z+=.018*exp(-((v-.59)/.12)**2)+.012*v**4
        return x,y,z
    panel = sheet('Șorț scurt croit dintr-o foaie',grid(30,27,face),work,.003)
    palette = panel.data.color_attributes.new(name='Urzeală și făină', type='FLOAT_COLOR', domain='POINT')
    for i, item in enumerate(palette.data):
        u=(i%31)/30
        v=((i//31)%28)/27
        dust=exp(-(((u-.31)/.36)**2+((v-.42)/.24)**2))*(.72+.28*sin(23*u*max(.3,v)))
        shade=.53+.24*dust+.055*sin(u*15+.8*v)+.048*sin(u*253)*sin(v*165)+.06*(1-v)
        item.color=(shade,shade+.013*dust,shade+.04*dust,1)
    def band(u,v,d=.003):
        x,y,z=face(u,v)
        return x,y,z+d
    sheet('Dosul îndoit al tivului',grid(25,4,lambda u,v:band(.015+.97*u,.946+.05*v)),work2,.002)
    for side in (0,1):
        line=[band(.025+.95*side,(i/20)*.985) for i in range(21)]
        tube('Cantul cusut al șorțului',line,[.0017]*len(line),edge,8)
        sign=side*2-1
        center=[(.078*sign,.357,.151),(.073*sign,.402,.132),(.071*sign,.437,.116),(.063*sign,.495,.103),
                (.053*sign,.554,.080),(.055*sign,.589,.044),(.060*sign,.593,-.009),
                (.045*sign,.587,-.055),(.018*sign,.585,-.066),(.0,.583,-.067)]
        strap=[[(x+(u-.5)*.021,y,z) for u in (0,.5,1)] for x,y,z in center]
        sheet('Bentiță îndoită și tighelită',strap,work2,.003)
        for x,y,z in [band(.067+.866*side,.052),band(.067+.866*side,.063)]:
            tube('Întăritură la prindere',[(x-.007,y,z),(x+.007,y,z)],[.0013,.0013],thread,8)
    for i in range(23):
        u=.023+i*.043
        line=[band(u,.964),band(u+.020,.966,.0047)]
        tube('Tighelul tivului',line,[.0008,.00102],thread,6)
    for i in range(34):
        u=rng.uniform(.12,.87); v=rng.uniform(.08,.98)
        w=rng.uniform(.00055,.0017)
        bead('Făină pe șorț',band(u,v,.001),(w,w*.72,.00058),edge)
    # Cârpa iese de sub gaica strânsă la brâu. Nu atârnă în dreptul mâinilor.
    cloth_corner(lambda p:(p[0]+.061,.071+p[1],.177+p[2]),False)
    keeper=[[(x,y,z+rise) for x,rise in [(.014,-.008),(.032,.009),(.059,.013),(.085,.012),(.111,-.007)]]
            for y,z in [(.078,.173),(.058,.174)]]
    sheet('Gaică plată pentru cârpă',keeper,work2,.003)


def trace():
    wood = mat('Scândură înnegrită de umezeală','5d493b')
    worn = mat('Lemn ros la muchie','8a7057')
    grain = mat('Fibră închisă de stejar','493729')
    def aim(x,y,z):
        a = .29
        return x*cos(a)+z*sin(a)-.58,y,z*cos(a)-x*sin(a)-.17
    top = [(-.189,.028,-.105),(.171,.034,-.109),(.198,.036,-.069),(.190,.036,.097),
           (.132,.032,.109),(-.183,.025,.104),(-.211,.022,.081),(-.197,.025,-.054)]
    v=[aim(x,y,z) for x,y,z in top]+[aim(x*.96,-.025,z*.89) for x,_,z in top]
    obj=mesh('Capăt de scândură lăsat lângă moară',v,[(7,6,5,4,3,2,1,0),tuple(range(8,16))]+
             [(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],wood,False,True)
    obj.data.materials.append(worn)
    obj.data.polygons[0].material_index=1
    for i in range(16):
        z = -.085 + .011*i + rng.uniform(-.002,.002)
        x0 = rng.uniform(-.181,-.060); x1 = rng.uniform(.040,.169)
        pts=[aim(x0+(x1-x0)*t,.030+.012*t,z+.002*sin(i+6*t)) for t in (0,.25,.5,.75,1)]
        r=rng.uniform(.00055,.0012)
        tube('Fibră întreruptă în scândură',pts,[.0006,r,r,r,.0005],grain,5)
    # Același colț mic, același petic și aceleași trei împunsături ca la brâu.
    cloth_corner(lambda p:aim(.004+p[0]*1.18,.039+p[2]+.003*cos(p[1]*25),.066+p[1]*1.21),True)


if __name__ == '__main__':
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for name, sculpt in [('crestet',head),('sort',apron),('carpa',trace)]:
        sculpt()
        export(name)
