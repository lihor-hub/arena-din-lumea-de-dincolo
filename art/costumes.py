"""Generate the articulated costumes and swords. Run with Blender 4.5's Python (bpy).
Dimensions are in the rig's coordinates: +X forward, +Y up, +Z near camera.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / 'godot' / 'art'
OUT.mkdir(exist_ok=True)


def linear(value):
    value /= 255
    return value / 12.92 if value < .04045 else ((value + .055) / 1.055) ** 2.4


class Part:
    def __init__(self, name):
        self.name = name
        self.points, self.faces, self.colors = [], [], []

    def face(self, ids, color):
        self.faces.append(ids)
        self.colors.append(color)

    def rings(self, rows, shades, n=12, pleats=0, hem=0):
        """Loft elliptical sections (height, radius X, radius Z, optional X offset)."""
        start = len(self.points)
        for k, row in enumerate(rows):
            y, w, d = row[:3]
            for i in range(n):
                a = tau*i/n
                fold = 1 - pleats*(i % 2)
                x = row[3] if len(row) == 4 else 0
                self.points.append((x+w*cos(a)*fold, y-(hem*(i % 2) if k == 0 else 0), d*sin(a)*fold))
        for k in range(len(rows)-1):
            for i in range(n):
                p = start + k*n
                a, b = p+i, p+(i+1)%n
                shade = shades[k] if isinstance(shades, list) else shades
                self.face([a, a+n, b+n, b], shade[i % len(shade)] if isinstance(shade, tuple) else shade)
        end = start+(len(rows)-1)*n
        self.face(list(range(start,start+n)), self.colors[-1])
        self.face(list(reversed(range(end,end+n))), self.colors[-1])

    def strip(self, a, b, width, color):
        v = Vector(b)-Vector(a)
        side = Vector((-v.y, v.x, 0)).normalized()*width*.5
        i = len(self.points)
        self.points.extend([Vector(a)-side,Vector(b)-side,Vector(b)+side,Vector(a)+side])
        self.face([i,i+1,i+2,i+3],color)

    def diamond(self,x,y,z,w,h,color):
        i = len(self.points)
        self.points.extend([(x-w,y,z),(x,y-h,z),(x+w,y,z),(x,y+h,z)])
        self.face([i,i+1,i+2,i+3],color)

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(x,-z,y) for x,y,z in self.points], [], self.faces)
        palette = list(dict.fromkeys(self.colors))
        for shade in palette:
            mat = bpy.data.materials.get(shade)
            if not mat:
                mat = bpy.data.materials.new(shade)
                mat.use_nodes = True
                node = mat.node_tree.nodes['Principled BSDF']
                node.inputs['Base Color'].default_value = (*map(linear,bytes.fromhex(shade)),1)
                node.inputs['Roughness'].default_value = .73
                if shade in (silver, gold, edge):
                    node.inputs['Metallic'].default_value = .24
                    node.inputs['Roughness'].default_value = .39
                if shade == edge:
                    node.inputs['Emission Color'].default_value = (.61,.88,1,1)
                    node.inputs['Emission Strength'].default_value = .70
            mesh.materials.append(mat)
        for face, color in zip(mesh.polygons, self.colors):
            face.material_index = palette.index(color)
        bpy.context.collection.objects.link(bpy.data.objects.new(self.name,mesh))


ink, hide, russet = '171525','3d1c24','743628'
gold, bronze = 'f7be60','97582c'
silver, edge, steel = 'a4c4d9','edffff','4d627d'
red, wine, scarlet = 'b91e32','67142a','e03832'
blue, green, jade = '142033','12414a','2e7b73'
linen, sand, ivory = 'cdb382','a67c54','f1d7a4'


def costume(beast):
    main, dark, hi = (green,blue,jade) if beast else (red,wine,scarlet)
    cloth = (blue,'2d394e','222b40',ink) if beast else (linen,ivory,'d7bc91',sand)
    metal = ('39495f',steel,blue,'29344a')
    leather = (hide,russet,'56272a','40202b')
    trim = gold if beast else ivory
    body = Part('Doublet')
    body.rings([(-.15,.269,.229),(-.132,.269,.231),(-.111,.26,.227),(-.092,.257,.225),(.061,.175,.164)],
               [dark,trim,dark,(main,hi,main,dark)],24,.045,.026)
    body.rings([(.049,.163,.16),(.27,.202,.195),(.44,.239,.236),(.52,.187,.222),(.58,.095,.123)],metal if beast else cloth)
    if beast:
        for i in range(4):
            y = .123+.083*i
            w = .204+.016*i
            body.rings([(y,w,w),(y+.011,w+.006,w+.006),(y+.03,w,w),(y+.108,w-.014,w-.014)], [ink,bronze,metal],12,0,.033)
    else:
        for x in [-1,1]:
            body.strip((x*.092,.092,.183),(x*.163,.48,.197),.11,hide)
            body.strip((x*.121,.092,.19),(x*.19,.48,.208),.022,gold)
            for i in range(5):
                body.diamond(x*(.087+i*.012),.155+i*.067,.216,.018,.024,red)
    body.rings([(-.005,.217,.202),(.016,.217,.21),(.075,.213,.206),(.098,.209,.204),(.133,.21,.198)], [dark,leather,bronze,main])
    body.diamond(.091,.049,.217,.065,.063,gold)
    body.diamond(.091,.049,.220,.041,.039,hide)
    body.diamond(.091,.049,.222,.022,.021,hi)
    body.rings([(.44,.218,.221),(.488,.247,.25),(.535,.267,.249),(.604,.165,.161)], [dark,(hi,main,dark,main),main],16,.045,.024)
    body.rings([(.55,.093,.092),(.735,.102,.107)],'558271' if beast else 'ae6242')
    body.finish()

    arm = Part('Sleeve')
    arm.rings([(-.55,.078,.078),(-.43,.107,.099),(-.39,.109,.106),(-.28,.116,.109),(-.23,.114,.11),(-.15,.117,.12),(.08,.14,.132),(.32,.132,.134),(.54,.107,.114)],
              [dark,trim,main,trim,dark,cloth,cloth,cloth],16,.045)
    for i in range(4):
        x = -.072+i*.048
        arm.diamond(x,-.33,.115-abs(x)*.32,.022,.047,trim)
    if beast:
        for i in range(3):
            y, w = -.08+i*.26, .154+.011*i
            arm.rings([(y,w,w),(y+.042,w+.003,w+.003),(y+.21,w-.006,w-.006),(y+.29,w-.033,w-.033)],[bronze,metal,blue],10,0,.057)
        arm.rings([(.65,.136,.14),(.76,.118,.121),(.927,.02,.025,-.103)], [gold,bronze])
    else:
        arm.rings([(.27,.143,.138),(.31,.147,.14),(.345,.144,.143),(.47,.135,.131),(.60,.105,.118),(.7,.058,.06)], [wine,red,cloth,cloth,cloth],16,.05)
    arm.finish()

    bracer = Part('Bracer')
    bracer.rings([(-.53,.057,.058),(-.456,.073,.073),(-.397,.076,.076),(.228,.105,.096),(.28,.11,.104),(.36,.097,.097),(.52,.084,.085)],
                 [ink,gold,metal if beast else leather,bronze,ink,hide])
    for i in range(3):
        bracer.diamond(0,-.268+.178*i,.088+.006*i,.033,.077,bronze if i!=1 else gold)
    bracer.finish()

    leg = Part('Breeches')
    leg.rings([(-.56,.092,.09),(-.414,.102,.096),(-.32,.129,.114),(-.237,.109,.108),(-.14,.122,.12),(.313,.142,.133),(.58,.116,.116)],cloth,16,.059)
    leg.finish()
    shin = Part('Greave')
    shin.rings([(-.57,.087,.089),(-.419,.087,.09),(-.37,.095,.091),(-.304,.083,.086),(.146,.111,.113),(.314,.11,.108),(.35,.124,.125),(.415,.123,.123),(.52,.115,.114),(.57,.118,.12)],
               [ink,bronze,hide,metal if beast else leather,metal if beast else leather,ink,gold if beast else russet,hide,bronze])
    shin.strip((.005,-.32,.091),(.016,.29,.12),.018,bronze if beast else ink)
    shin.diamond(.018,.19,.121,.046,.085,gold if beast else russet)
    shin.finish()
    foot = Part('Boot')
    foot.rings([(-.074,.159,.097,.017),(-.047,.17,.10,.018),(-.024,.171,.098,.021),(.013,.161,.1,.015),(.055,.108,.096,-.026),(.106,.09,.082,-.05)], [ink,hide,blue if beast else hide,leather,ink])
    foot.finish()

    blade = Part('Sword')
    blade.rings([(-.195,.017,.017),(-.167,.052,.044),(-.125,.037,.036),(-.112,.024,.021),(.071,.029,.026),(.098,.057,.04)],[bronze,gold,ink,leather,gold],8)
    width = .061 if beast else .041
    blade.rings([(.113,width,.024),(.213,width,.018),(.778,width*.79,.016),(.907,width*.68,.014),(1.03,.001,.001)],(silver,steel,steel,silver),4)
    for side in (-1,1):
        blade.strip((side*width*.965,.12,.005),(side*width*.65,.907,.005),.009,edge)
        blade.strip((side*width*.65,.907,.005),(0,1.028,.002),.007,edge)
        blade.strip((0,.10,.012),(side*.125,.105,.01),.048,bronze)
        blade.strip((side*.117,.106,.01),(side*.18,.162 if beast else .076,.01),.027,gold)
        blade.diamond(side*.135,.118 if beast else .096,.019,.035,.033,gold)
    blade.strip((0,.162,.026),(0,.683,.017),.009,steel)
    blade.diamond(0,.121,.048,.057,.069,gold)
    blade.diamond(0,.121,.05,.031,.044,main)
    blade.finish()


for monster in (False,True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    costume(monster)
    # Cancel the rig's X reflection so imported PBR normals stay front-facing.
    if monster:
        for obj in bpy.context.scene.objects:
            for vertex in obj.data.vertices:
                vertex.co.x *= -1
            obj.data.flip_normals()
            obj.scale.x = -1
    name = 'zmeu_kit' if monster else 'voinic_kit'
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name+'.glb')),export_format='GLB',export_animations=False)
