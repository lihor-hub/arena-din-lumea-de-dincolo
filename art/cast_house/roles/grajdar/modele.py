"""Geometria originală a grăjdarului. Rulează cu Python din mediul Blender.
Unicul reper geometric de intrare este capul canonic (adâncime, normale și ton
la baza punții nazale). Nu se include nicio față sau textură din acel fișier.
"""
from math import cos, sin, pi, tau
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector
from mathutils.geometry import barycentric_transform

AICI = Path(__file__).resolve().parent


def linear(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


class Piesa:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.v, self.f, self.slots, self.netede = [], [], [], []
        self.mat = {}

    def adaos(self, p, f, material, neted=True):
        start = len(self.v)
        self.v += p
        self.f.extend(tuple(start + i for i in v) for v in f)
        if material not in self.mat:
            nume, hex_ = material[:2]
            m = bpy.data.materials.new(nume)
            m.use_nodes = True
            bsdf = m.node_tree.nodes.get('Principled BSDF')
            bsdf.inputs['Base Color'].default_value = (*[linear(int(hex_[i:i+2],16)/255) for i in (0,2,4)], 1)
            bsdf.inputs['Roughness'].default_value = material[2] if len(material)>2 else .92
            bsdf.inputs['Metallic'].default_value = material[3] if len(material)>3 else 0
            self.mat[material] = m
        self.slots.extend([list(self.mat).index(material)] * len(f))
        self.netede.extend([neted] * len(f))

    def inele(self, inele, material):
        n = len(inele[0]); k = len(inele)
        f = [(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(k-1) for i in range(n)]
        self.adaos([tuple(p) for ring in inele for p in ring], [tuple(reversed(range(n))), *f, tuple(range((k-1)*n,k*n))], material)

    def tub(self, cale, raze, material, laturi=7):
        cale = [Vector(p) for p in cale]
        if isinstance(raze, float): raze = [raze]*len(cale)
        rings = []
        for i, (p, r) in enumerate(zip(cale,raze,strict=True)):
            t = (cale[min(i+1,len(cale)-1)] - cale[max(i-1,0)]).normalized()
            u = t.cross(Vector((0,0,1) if abs(t.z) < .94 else (0,1,0))).normalized()
            v = t.cross(u)
            rings.append([p+r*(u*cos(a*tau/laturi)+v*sin(a*tau/laturi)) for a in range(laturi)])
        self.inele(rings, material)

    def placa(self, contur, d, material):
        n = len(contur)
        v = contur + [tuple(a+b for a,b in zip(p,d)) for p in contur]
        self.adaos(v, [tuple(range(n)), tuple(range(n,2*n)), *((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))], material, False)

    def sector(self, rows, unghiuri, material, grosime=.006):
        n, k = len(unghiuri), len(rows)
        grid = [row(u,0) for row in rows for u in unghiuri]
        inside = [row(u,grosime) for row in rows for u in unghiuri]
        quads = [(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(k-1) for i in range(n-1)]
        shift = n*k
        rim = list(range(n)) + [j*n+n-1 for j in range(1,k)] + list(range(shift-2,shift-n-1,-1)) + [j*n for j in range(k-2,0,-1)]
        self.adaos(grid+inside, quads+[tuple(v+shift for v in reversed(f)) for f in quads]
                   +[(a,b,b+shift,a+shift) for a,b in zip(rim,rim[1:]+rim[:1])], material)

    def salveaza(self, nume, potrivire=None):
        reper = potrivire is not None
        if reper:
            for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
        d = bpy.data.meshes.new(nume)
        d.from_pydata([(x,-z,y) for x,y,z in self.v],[],self.f)
        for m in self.mat.values(): d.materials.append(m)
        for f,i,s in zip(d.polygons,self.slots,self.netede,strict=True):
            f.material_index, f.use_smooth = i, s
        bm = bmesh.new(); bm.from_mesh(d)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); bm.to_mesh(d); bm.free()
        d.update()
        if reper:
            ton = d.color_attributes.new(name='Ton local', type='FLOAT_COLOR', domain='POINT')
            normals = [v.normal.copy() for v in d.vertices]
            for i, (color, normal, blend) in enumerate(potrivire):
                ton.data[i].color = color
                normals[i] = normal.lerp(normals[i],blend).normalized()
            for i in range(len(potrivire),len(d.vertices)): ton.data[i].color = (1,1,1,1)
            d.normals_split_custom_set_from_vertices(normals)
        o = bpy.data.objects.new(nume,d); bpy.context.collection.objects.link(o)
        bpy.ops.export_scene.gltf(filepath=str(AICI/f'{nume}.glb'),export_format='GLB',
                                  export_animations=False,export_vertex_color='ACTIVE')


def arc(n, a=-pi, b=pi, capat=True):
    return [a + (b-a)*i/(n-1 if capat else n) for i in range(n)]


lana = ('Lână de lucru', '504c3d')
rasucit = ('Fir cenușiu', '766d55')
bor = ('Tiv împăturit', '373832')
par = ('Păr brun pieptănat', '473121')
par_lumina = ('Șuviță tocită de căciulă', '553b27')
piele = ('Piele unsă', '70503b')
muchie = ('Cant îndoit', '493725')
ață = ('Ață răsucită', 'c5a475')
panza = ('Pânză deasă', '938467')
pinza_dubla = ('Pânză îndoită', '766950')
fier = ('Fier patinat', '777b75', .59, .42)
fier_lustruit = ('Fier lustruit la folosire', 'b2ae98', .47, .34)

# Puntea are o cocoașă mică deplasată spre stânga, cu o secțiune triunghiulară
# rotunjită și baza încastrată. Niciun punct în dreptul gurii ori al pleoapelor.
p = Piesa()
import sys
reper = Path(sys.argv[1]) if len(sys.argv) > 1 else AICI.parents[3] / 'godot/art/atelier/heads/villager.glb'
bpy.ops.import_scene.gltf(filepath=str(reper))
cap = bpy.data.objects['SculptedHead']
rows = [(.077,.013,.000),(.081,.020,.003),(.087,.027,.008),(.093,.031,.012),
        (.101,.032,.015),(.111,.030,.013),(.121,.027,.007),(.131,.020,.003),
        (.141,.015,.0014),(.150,.010,.000)]
n = 19
contur, potrivire = [], []
for j,(y,w,crest) in enumerate(rows):
    for i in range(n):
        u = 2*i/(n-1)-1
        x = w*u-.004*sin(pi*j/(len(rows)-1))
        hit,q,_,idx = cap.ray_cast(Vector((x,-1,y)),Vector((0,1,0)))
        assert hit
        poly = cap.data.polygons[idx]
        a,b,c = [cap.data.vertices[v].co for v in poly.vertices]
        weights = barycentric_transform(q,a,b,c,Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)))
        lift = crest*cos(u*pi/2)**2.1
        contur.append((x,y,-q.y-.0009-.0016*u**6+lift))
        color = sum((Vector(cap.data.color_attributes[0].data[l].color)*t for l,t in zip(poly.loop_indices,weights)), Vector((0,0,0,0)))
        normal = sum((cap.data.corner_normals[l].vector*t for l,t in zip(poly.loop_indices,weights)), Vector())
        potrivire.append((color,normal.normalized(),min(1.0,lift*105)))
f = [(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(len(rows)-1) for i in range(n-1)]
p.adaos(contur, f, ('Puntea nasului', 'd49c76', .88))

# Căciula din pânză presată peste baza rigului: calotă tăiată în clini, bor dublu.
# Cusătura urcă dinspre tâmpla dreaptă, fără să obtureze sprânceana.
def caciula(a,y,rx,rz,deriva,z0):
    h = max(0,(y-.204)/.23)
    t = sin(a)
    pliu = 1 + .023*cos(3*a+.40) + .014*sin(7*a-.50)
    return (deriva+rx*t*pliu, y + .008*cos(a+.40)*(1-h) + .013*t*h, z0+rz*cos(a)*pliu)

angles = arc(56,capat=False)
calota = [(.213,.160,.154,0,.005),(.236,.161,.156,.003,.008),(.268,.154,.147,.008,.004),
          (.329,.150,.145,.009,.004),(.383,.147,.142,.011,.007),(.422,.138,.134,.013,.008),
          (.435,.111,.106,.017,.006),(.441,.055,.047,.016,.007),(.444,.006,.007,.015,.008)]
p.inele([[caciula(a,*r) for a in angles] for r in calota],lana)
tiv = [(.191,.161,.157,.001,.005),(.198,.168,.161,.001,.006),(.220,.167,.161,.001,.005),(.229,.161,.158,.002,.005)]
p.inele([[caciula(a,*r) for a in angles] for r in tiv],bor)
for i in range(38):
    a = tau*i/38
    p.tub([caciula(a,.213,.169,.162,.003,.006),caciula(a+.055,.215,.169,.162,.003,.006)], .0011, rasucit, 5)
for meridian in [-1.76,-.22,1.52,2.95]:
    p.tub([caciula(meridian+.17*i/len(calota),y,rx+.0018,rz+.0018,dr,z) for i,(y,rx,rz,dr,z) in enumerate(calota[1:])],
          [.0012,.0014,.0016,.0015,.0013,.0009,.0004,.0002],rasucit,7)

# Tâmpla stângă e tunsă mai scurt; la ceafă părul se desparte în șuvițe late.
for side in [-1,1]:
    for i in range(4):
        p.tub([(side*(.120+i*.003),.210,.067-i*.019),
               (side*(.124+i*.002),.163,.075-i*.025),
               (side*(.115+i*.003),.120-.010*i,.072-i*.023),
               (side*(.105+i*.004),.101-.009*i-(.008 if side==1 else 0),.060-i*.022)],
              [.009,.008,.004,.0009],par_lumina if i==1 else par,9)
for i in range(13):
    a=-1.24 + i*.195
    p.tub([(.134*sin(a),.177,-.138*cos(a)),(.132*sin(a+.11),.130,-.149*cos(a+.11)),
           (.106*sin(a+.21),.056+.028*abs(a)+.008*sin(i*2),-.129*cos(a+.21)),
           (.102*sin(a+.29),.034+.034*abs(a)+.008*sin(i*2),-.117*cos(a+.29))],
          [.010,.010,.005,.0009],par_lumina if i%5==1 else par,8)
p.salveaza('chip-si-caciula',potrivire)

# Plastron din piele: foaia dreaptă ia frecarea curelelor; jos are un buzunar
# de pânză cu puțin joc spre exterior și sus o bretea pe diagonală.
p = Piesa()
profile = [(-.139,.200,.156,.008,.82),(-.116,.201,.154,.009,.85),(.012,.194,.161,.007,.89),
           (.123,.182,.153,.008,.89),(.255,.196,.158,.014,.85),(.387,.211,.169,.015,.79),
           (.485,.205,.157,.007,.67),(.532,.172,.143,-.002,.53)]
def foaie(row,u,d=0):
    y,w,r,c,b = row
    a = b*u+.07
    return ((w-d)*sin(a), y + (u*.025 if y>.28 else .006*cos(4*u+1)), (r-d)*cos(a)+c+.004*cos(5*u+y*6))
p.sector([lambda u,d,r=r: foaie(r,u,d) for r in profile],arc(28,-1,1),piele,.010)
for side in [-1,1]:
    p.tub([foaie(r,side,-.003) for r in profile], .0033,muchie)
p.tub([foaie(profile[0],u,-.0025) for u in arc(18,-1,1)], .0028, muchie)
def pe_foaie(y,u,d):
    idx = next(i for i in range(len(profile)-1) if profile[i][0]<=y<=profile[i+1][0])
    r,s = profile[idx:idx+2]; t = (y-r[0])/(s[0]-r[0])
    return foaie(tuple(a+(b-a)*t for a,b in zip(r,s)),u,d)

for j in range(18):
    y = -.107+j*.0335
    for side in [-1,1]:
        p.tub([pe_foaie(y,.94*side,-.004),pe_foaie(y,.89*side,-.004)], .00135,ață,5)

jos = [(.125,-.75,-.10,.005),(.145,-.81,-.04,.011),(.203,-.82,-.06,.013),(.256,-.75,-.06,.010)]
petec = [(.347,-.015,.30,.004),(.356,-.065,.36,.006),(.397,-.03,.39,.006),(.408,.035,.28,.004)]
for model,mat in [(jos,panza),(petec,pinza_dubla)]:
    p.sector([lambda t,d,y=y,a=a,b=b,lift=lift: pe_foaie(y,a+t*(b-a),d-lift) for y,a,b,lift in model],
             arc(12,0,1),mat,.008)
p.tub([pe_foaie(.256,u,-.013) for u in arc(14,-.75,-.06)], .0038,pinza_dubla)
for u in arc(5,-.009,.28):
    p.tub([pe_foaie(.353,u,-.008),pe_foaie(.365,u+.022,-.009)], .00145,ață,5)

suspensie=[(.074,.332,.167),(.095,.417,.171),(.119,.515,.144),(.132,.566,.087),
           (.132,.586,.003),(.134,.550,-.076),(.128,.473,-.128),(.094,.284,-.139),(.075,.106,-.151)]
p.inele([[(x-w,y,z+d) for w,d in [(.022,-.010),(-.022,-.010),(-.022,.010),(.022,.010)]] for x,y,z in suspensie],piele)
for side in [-1,1]:
    p.tub([(x+.019*side,y,z+(.012 if z>=-.004 else -.012)) for x,y,z in suspensie],.0017,muchie)
p.salveaza('pieptar-de-lucru')

# Manșeta urmează numai cotul. Vârful acului intră sub bridă, ferit de palmă.
for cu_ac in [True,False]:
    p = Piesa()
    r1 = [(-.259,.067,.067,0),(-.249,.070,.070,.004),(-.226,.074,.075,.005),(-.191,.080,.079,.011)]
    if cu_ac: r1 += [(-.155,.082,.080,.011),(-.136,.080,.081,.011)]
    p.inele([[(rx*sin(a),y+.007*sin(a-.4),z0+rz*cos(a)) for a in angles] for y,rx,rz,z0 in r1],panza)
    for y,rx,rz,z0 in [r1[0],r1[-1]]:
        p.inele([[( (rx+.002)*sin(a), y+j+.007*sin(a-.4), z0+(rz+.002)*cos(a)) for a in angles] for j in [-.003,.004]],pinza_dubla)
    if cu_ac:
        p.placa([(-.050,-.204,.079),(-.037,-.170,.090),(.003,-.149,.093),(.039,-.165,.086),(.055,-.198,.078),(.032,-.213,.087),(-.018,-.226,.087)],(0,0,-.013),piele)
        p.tub([(-.044,-.207,.083),(-.025,-.199,.099),(.002,-.187,.101),(.029,-.174,.097),(.044,-.167,.081)],
              [.0009,.003,.004,.004,.003],fier_lustruit,9)
        p.tub([(.043+.009*cos(a),-.167+.005*sin(a),.090+.002*cos(a)) for a in arc(16)],.0024,fier,7)
        p.tub([(.048,-.166,.094),(.058,-.159,.088),(.063,-.177,.075),(.057,-.205,.078),(.045,-.218,.078),(.028,-.227,.082)],.0016,ață,7)
        p.tub([(-.042,-.205,.086),(-.028,-.217,.088),(-.018,-.202,.098),(-.032,-.188,.093),(-.042,-.205,.086)],.0028,pinza_dubla,7)
    else:
        p.tub([(-.052,-.212,.062),(-.039,-.220,.075),(-.032,-.236,.074),(-.043,-.232,.068)],.0028,pinza_dubla)
    p.salveaza('manseta-cu-ac' if cu_ac else 'manseta-simpla')

# Urma: o curea încolăcită pe o scândură joasă lângă pragul conacului.
# Catarama e neutră în cele două ramuri; nu expune dosul care poate fi semnat.
p = Piesa()
lemn = ('Stejar zgâriat','6e5140')
lat = ('Dosul curelei', '8c6347')
x0,z0=.265,.135
p.placa([(x0+x,.031,z0+z) for x,z in [(-.17,-.090),(-.146,-.113),(.154,-.103),(.177,-.077),(.159,.102),(-.160,.103)]],(0,-.033,0),lemn)
for i in range(5):
    p.tub([(x0+x,.0315+i*.0001,z0-.079+i*.036+.003*sin(x*42+i)) for x in [-.146,-.083,0,.077,.148]], .0012,muchie,5)
coil=[]
for i in range(68):
    a = -.63+i*.138
    r = .100 - .00081*i
    coil.append((x0+r*cos(a),.064+.002*sin(a+.2),z0+.73*r*sin(a)))
p.inele([[(x+w*cos(-.63+i*.138),y+h,z+w*sin(-.63+i*.138)) for w,h in
          [(-.004,-.027),(.004,-.027),(.004,.020),(-.004,.020)]] for i,(x,y,z) in enumerate(coil)],piele)
for h in [-.024,.019]:
    p.tub([(x,y+h,z) for x,y,z in coil],.0019,lat,6)
X,Y,Z = coil[0]; X+=.010; Z-=.017
p.tub([(X+x,Y+y,Z+z) for x,y,z in [(-.025,-.024,.009),(-.020,-.030,.017),(.016,-.025,.028),(.023,-.017,.026),(.017,.017,.018),(.010,.026,.015),(-.019,.021,.002),(-.026,.015,.001),(-.025,-.024,.009)]],.0042,fier,9)
p.tub([(X-.024,Y-.005,Z+.004),(X-.002,Y,Z+.018),(X+.018,Y-.005,Z+.022)],[.0035,.0031,.0014],fier_lustruit,7)
p.salveaza('cureaua-de-la-conac')
