"""Generate the original NPC garment meshes with Blender 4.5 / bpy.

From the repository root, run python art/atelier/costume.py with Blender 4.5 / bpy.
Dimensions below use the Godot rigs' local coordinates (Y up, Z forward).
"""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy

DEST = Path(__file__).resolve().parents[2] / "godot/art/atelier/costume/wardrobe.glb"
MATERIALS = {}


def material(slot):
    # Slot names carry dye and fabric bindings into Godot. Neutral authored
    # materials also make the wardrobe viewable by itself in Blender.
    if slot not in MATERIALS:
        mat = bpy.data.materials.new(slot)
        value = .32 if slot.endswith("_dark") else .82
        mat.diffuse_color = (value, value * .92, value * .79, 1)
        MATERIALS[slot] = mat
    return MATERIALS[slot]


class Piece:
    def __init__(self, name):
        self.name = name
        self.vertices = []
        self.faces = []
        self.uvs = []
        self.slots = []

    def grid(self, point, horizontal, vertical, slot, uv):
        start = len(self.vertices)
        width = len(horizontal)
        for v in vertical:
            for u in horizontal:
                x, y, z = point(u, v)
                self.vertices.append((x, -z, y))
                self.uvs.append(uv(u, v))
        for row in range(len(vertical) - 1):
            for col in range(width - 1):
                a = start + row * width + col
                self.faces.append((a, a + 1, a + width + 1, a + width))
                self.slots.append(slot)

    def shell(self, profile, slot, span=(-pi, pi), columns=40, offset=0):
        angles = samples(*span, columns)
        self.grid(lambda a, y: profile(a, y, offset), angles, profile.ys, slot,
                  lambda a, y: (a * .16, y * 1.15))

    def band(self, profile, slot, low, high, span=(-pi, pi), offset=.0035):
        # Include the parent profile breaks so the braid lies against the cloth.
        rows = [low, *(y for y in profile.ys if low < y < high), high]
        self.grid(lambda a, y: profile(a, y, offset), samples(*span, 40), rows, slot,
                  lambda a, y: (a * .16, y * 1.15))

    def line(self, profile, slot, a, b, width, offset=.0045):
        # Twin seams, couching and cross stitches follow the shaped surface.
        da, dy = b[0] - a[0], b[1] - a[1]
        radius = .14
        length = max(.001, ((da * radius) ** 2 + dy ** 2) ** .5)
        wa, wy = dy / length * width / radius, -da * radius / length * width
        self.grid(lambda side, t: profile(a[0] + da*t + wa*side,
                                          a[1] + dy*t + wy*side, offset),
                  [-.5, .5], samples(0, 1, max(2, int(length / .013))), slot,
                  lambda side, t: (side * width, t * length))

    def diamond(self, profile, slot, angle, y, wide, tall, width=.004, offset=.006):
        points = [(angle-wide, y), (angle, y-tall), (angle+wide, y),
                  (angle, y+tall), (angle-wide, y)]
        for a, b in zip(points, points[1:]):
            self.line(profile, slot, a, b, width, offset)

    def bead(self, center, radii, slot):
        x, y, z = center
        rx, ry, rz = radii
        self.grid(lambda a, v: (x+rx*sin(a)*cos(v), y+ry*sin(v), z+rz*cos(a)*cos(v)),
                  samples(-pi, pi, 10), samples(-pi/2, pi/2, 6), slot,
                  lambda a, v: (a / tau, v / pi))

    def bake(self, mirror=False):
        mesh = bpy.data.meshes.new(self.name)
        vertices = [(-x,y,z) for x,y,z in self.vertices] if mirror else self.vertices
        faces = [face[::-1] for face in self.faces] if mirror else self.faces
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        uv_layer = mesh.uv_layers.new(name="Cloth")
        slots = list(dict.fromkeys(self.slots))
        for slot in slots:
            mesh.materials.append(material(slot))
        for poly, slot in zip(mesh.polygons, self.slots):
            poly.material_index = slots.index(slot)
            poly.use_smooth = True
            for index in poly.loop_indices:
                uv_layer.data[index].uv = self.uvs[mesh.loops[index].vertex_index]
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def samples(a, b, count):
    return [a + (b-a)*i/count for i in range(count+1)]


class Profile:
    """A tailoring form. Rows give local height, width, depth and forward bias."""

    def __init__(self, rows, fold=0, phase=0, style="cloth"):
        self.rows = rows
        self.ys = [row[0] for row in rows]
        self.fold = fold
        self.phase = phase
        self.style = style

    def __call__(self, a, y, lift=0):
        for low, high in zip(self.rows, self.rows[1:]):
            if y <= high[0]:
                break
        t = min(1., max(0., (y-low[0])/(high[0]-low[0])))
        width, depth, center = [p+(q-p)*t for p, q in zip(low[1:], high[1:])]
        ripple = 1 + self.fold*(.70*cos(9*a + 4*y + self.phase)
                                 + .30*cos(15*a - 13*y))
        if self.style == "wrap":
            lift += .014 * min(1., max(0., (a - (tau-.72))/.32))
        x = (width*ripple + lift)*sin(a)
        z = (depth*ripple + lift)*cos(a) + center
        if self.style == "shoe":
            x *= 1 + .21*cos(a) - .10*cos(2*a)
            x += .007 * (1+cos(a))*.5
        return x, y, z


def torso(name):
    cloth = Piece(name)
    feminine = name == "Ilinca"
    work = name in ("Luca", "Manea")
    coat = name == "Costea"
    shirt = Profile([
        (-.197,.185,.116,.005),(-.176,.192,.124,.006),(-.113,.178,.114,.002),
        (.008,.154,.107,0),(.105,.156,.115,.003),(.216,.167,.125,.006),
        (.349,.184,.138,.007),(.452,.198,.130,-.002),(.509,.199,.110,-.010),
        (.548,.152,.092,-.005),(.578,.104,.074,0),(.597,.065,.060,-.002),
    ], .046 if feminine else .035)
    if work:
        # Give the untucked tail ease where it crosses the moving thighs.
        shirt = Profile([(y,w+.027 if y<0 else w,d+.012 if y<0 else d,z)
                         for y,w,d,z in shirt.rows],shirt.fold)
    cloth.shell(shirt, "linen_shirt")
    collar = Profile([(.584,.079,.065,0),(.595,.069,.061,0),(.610,.068,.060,0)])
    cloth.shell(collar, "linen_trim" if feminine else "linen_shirt")
    cloth.band(collar, "thread_stitch", .595,.601)
    neck = Profile([(.600,.058,.050,0),(.650,.050,.045,0),(.685,.054,.047,0)])
    cloth.shell(neck, "skin_skin", columns=24)
    if name not in ("Manea", "Costea"):
        # Two embroidered râuri leave the center slit and linen visible.
        for side in (-1, 1):
            at = side*(.28 if feminine else .21)
            for i in range(6 if feminine else 4):
                y = .333+i*.038
                cloth.diamond(shirt, "thread_stitch", at, y, .115,.017, .006)
                cloth.diamond(shirt, "thread_stitch2", at,y,.041,.009,.0032,.007)
            cloth.line(shirt, "thread_stitch2", (at-side*.13,.305), (at-side*.13,.543), .0027)
    cloth.line(shirt, "thread_shirt_dark", (0,.511), (0,.590), .005)
    vest_low = -.44 if coat else (.11 if feminine else .065)
    vest = Profile([
        (vest_low-.017,.202 if coat else .165,.119,-.012),
        (vest_low,.206 if coat else .166,.125,-.009),
        (.041 if coat else .150,.170,.123,0),(.258,.185,.133,.006),
        (.399,.202,.149,.006),(.480,.200,.147,-.008),
        (.527,.169,.125,-.007),(.562,.128,.101,-.005),(.590,.077,.075,-.003),
    ], .019)
    opening = .83 if feminine else .49
    if name == "Luca":
        # Poiana Sibiului-style closed front and underarm fastening.
        vest = Profile([(y,w+.005,d+(.013 if y<.45 else .005),z)
                        for y,w,d,z in vest.rows],vest.fold)
        cloth.shell(vest,"leather_vest")
        cloth.band(vest,"thread_trim",.565,.580)
        cloth.band(vest,"leather_vest_dark",vest_low-.012,vest_low+.022)
        cloth.line(vest,"thread_trim",(-1.39,.159),(-1.52,.484),.009)
        for y in (.212,.283,.354):
            cloth.bead(vest(-1.40,y,.008),(.008,.009,.009),"leather_vest_dark")
            cloth.line(vest,"thread_trim",(-1.61,y),(-1.39,y),.004,.008)
        for side in (-1,1):
            for i in range(3):
                cloth.diamond(vest,"thread_trim",side*(.29+i*.20),.380+i*.023,
                              .081,.017,.004)
        cloth.band(vest,"thread_stitch2",.166,.177,(-.91,.91))
    elif name != "Manea":
        fabric = "wool"
        span = (opening,tau-opening)
        cloth.shell(vest, fabric+"_vest", span)
        cloth.band(vest, fabric+"_vest_dark", vest_low-.015,vest_low+.02,span)
        for side in (-1,1):
            edge = side*(opening+.045)
            cloth.line(vest, "wool_fur" if coat else "thread_trim",
                       (edge,vest_low), (edge,.588), .032 if coat else .011, .005)
            if coat:
                for i in range(5):
                    y = .242 + i*.059
                    cloth.bead(vest(side*(opening+.14),y,.011),(.009,.010,.008),"iron_trim")
            else:
                for i in range(6):
                    y = .197+i*.058
                    at = side*(opening+.21)
                    cloth.diamond(vest, "thread_stitch2", at,y,.13,.025,.0045)
                    cloth.diamond(vest, "thread_trim", at,y,.07,.012,.003,.008)
        cloth.band(vest, "wool_fur" if coat else "thread_trim", .566,.582,span, .005)
        if coat:
            for side in (-1,1):
                cloth.line(vest,"thread_vest_dark",(side*.77,-.289),(side*1.15,-.266),.017)
                cloth.line(vest,"thread_fur",(side*.77,-.285),(side*1.15,-.262),.0035,.006)

    wide = name in ("Manea","Costea")
    sash_span = (-pi,pi)
    bottom = .021
    top = .139 if wide else .100
    sash = Profile([(bottom,.165,.124,0),(bottom+.013,.175,.137,.004),
                    (top-.010,.172,.137,.003),(top,.163,.126,.001)], .012)
    fabric = "leather" if wide else "wool"
    cloth.shell(sash, fabric+"_belt", sash_span)
    for y in (bottom+.017,top-.026):
        cloth.band(sash, "thread_trim", y,y+.009,offset=.0038)
    if wide:
        for y in (bottom+.040,top-.038):
            cloth.bead(sash(-.25,y,.020),(.020,.013,.008),"iron_trim")
            cloth.line(sash, "leather_belt_dark",(-.30,y),(.40,y),.018,.011)
    else:
        for j in range(-9,10):
            cloth.diamond(sash, "thread_stitch2",j*.32,(bottom+top)/2,.12,.016,.004)

    if work:
        smith = name == "Manea"
        # The smith's bib leaves soft linen at the shoulder and rolls back
        # at the waist. The apprentice's shorter apron has one hip pocket.
        hem = -.541 if smith else -.358
        rows = [(hem,.208 if smith else .161,.112,.119),
                (hem+.016,.213 if smith else .166,.114,.120),
                (-.240,.182 if smith else .158,.108,.118),
                (-.107,.162 if smith else .154,.104,.113),(.028,.151,.093,.106)]
        if smith:
            rows += [(.168,.146,.094,.111),(.308,.127,.080,.111),(.442,.093,.073,.112)]
        apron = Profile(rows, .036 if smith else .052, 2)
        cloth.shell(apron, "leather_apron", (-1.28,1.28))
        cloth.band(apron,"leather_apron_dark",hem+.008,hem+.028,(-1.28,1.28))
        for side in (-1,1):
            cloth.line(apron,"thread_trim",(side*1.21,hem+.016),(side*1.21,rows[-1][0]),.004)
            if smith:
                strap = Profile([(.395,.181,.164,.015),(.451,.183,.165,.010),
                                 (.506,.176,.151,-.002),(.540,.157,.125,-.014),
                                 (.566,.122,.102,-.012),(.574,.108,.092,-.008)])
                cloth.line(strap,"leather_apron_dark",(side*.47,.406),(side*1.09,.563),.027,.007)
                cloth.line(strap,"thread_trim",(side*.49,.413),(side*1.10,.562),.004,.009)
                cloth.bead(apron(side*1.14,.422,.011),(.009,.009,.006),"iron_trim")
                cloth.bead(apron(side*.98,.045,.009),(.008,.008,.006),"iron_trim")
        left, right = (-.79,.79) if smith else (-.90,.07)
        low, high = (-.346,-.190) if smith else (-.245,-.105)
        cloth.band(apron,"leather_apron_dark",low,high,(left,right),.008)
        cloth.band(apron,"thread_trim",high-.012,high-.007,(left+.04,right-.04),.012)
        for a,b in [((left,high),(left,low)),((left,low),(right,low)),((right,low),(right,high))]:
            cloth.line(apron,"thread_trim",a,b,.003,.012)
        if not smith:
            rag = Profile([(-.163,.041,.018,.200),(-.143,.047,.021,.200),
                           (-.044,.045,.025,.198),(.024,.043,.027,.169)],.145)
            def handcloth(a, y):
                x, _, z = rag(a,y)
                return x+.111,y+.19*x,z
            cloth.grid(handcloth,samples(-1.14,1.14,22),rag.ys,"linen_shirt",
                       lambda a,y: (a*.16,y))
    cloth.bake()


def sleeve_pair(style):
    upper = Piece(style+"Upper")
    lower = Piece(style+"Lower")
    full = style in ("Festive","Sunday")
    gathered = style in ("Festive","Sunday","Plain","Child")
    width, depth = {
        "Festive": (1.21,1.17), "Sunday": (1.12,1.13),
        "Apprentice": (.95,.93), "Forge": (1.,1.05), "Plain": (1.,1.),
        "Child": (.96,.96), "Coat": (1.03,1.), "Guard": (1.06,1.08),
        "Habit": (1.17,1.11),
    }[style]
    upper_profile = Profile([
        (-.334,.054,.054,.003),(-.306,.061,.063,.001),(-.252,.068,.071,.001),
        (-.193,.076,.078,-.004),(-.131,.080,.084,-.009),(-.075,.079,.083,-.008),
        (-.021,.070,.075,-.002),(.023,.055,.064,0),(.047,.031,.041,0),(.057,.009,.010,0),
    ], .069 if full else .030)
    lower_profile = Profile([
        (-.293,.034,.033,0),(-.276,.041,.041,0),(-.249,.055,.053,.001),
        (-.214,.063,.060,.005),(-.179,.073,.070,.008),(-.126,.074,.071,.008),
        (-.073,.068,.067,.002),(-.023,.060,.061,0),(.009,.062,.060,0),(.037,.045,.047,0),(.051,.019,.023,0),
    ],.082 if gathered else .035, 2)
    heavy = style in ("Coat", "Guard", "Habit")
    body = "wool_vest" if heavy else "linen_shirt"
    upper.shell(upper_profile,body)
    if style in ("Forge","Apprentice"):
        height = -.162 if style == "Forge" else -.196
        rolled = Profile([row for row in lower_profile.rows if row[0]>height],
                         lower_profile.fold, lower_profile.phase)
        lower.shell(rolled,body)
        # Rolled fold around the widest part of the forearm, then a soft taper
        # from flexor mass toward the existing hand.
        cuff = Profile([(height-.019,.067,.066,.006),(height-.011,.077,.075,.007),
                        (height+.008,.079,.077,.007),(height+.023,.074,.071,.006),
                        (height+.038,.073,.071,.006)], .040,2)
        lower.shell(cuff, "linen_shirt")
        lower.band(cuff, "linen_shirt_dark",height-.010,height-.003)
        forearm = Profile([(-.289,.028,.023,.001),(-.265,.032,.028,.001),
                           (-.239,.037,.034,.003),(height-.025,.044,.039,.006),
                           (height+.013,.050,.046,.006)])
        lower.shell(forearm,"skin_skin",columns=28)
    else:
        lower.shell(lower_profile,body)
        lower.band(lower_profile,"thread_stitch" if not heavy else "wool_vest_dark",-.278,-.246)
        lower.band(lower_profile,"thread_trim",-.268,-.264,offset=.005)
        if full:
            for lane in (-.87,0,.87):
                for i in range(4):
                    y=-.225+i*.049
                    lower.diamond(lower_profile,"thread_stitch",lane,y,.193,.018,.0055)
                    lower.diamond(lower_profile,"thread_stitch2",lane,y,.081,.009,.0037,.008)
                    lower.line(lower_profile,"thread_stitch",(lane,y+.015),(lane+.09,y+.034),.0035)
    if full:
        for i in range(3):
            y = -.133+i*.036
            upper.band(upper_profile, "thread_stitch2", y-.018,y+.018,(-1.20,1.2),.0025)
            for j in range(-3,4):
                upper.diamond(upper_profile,"thread_stitch" if i%2 else "thread_trim",j*.32,y,.155,.014,.004,.006)
        for y in (-.171,-.163,-.156):
            upper.band(upper_profile,"thread_trim",y,y+.003,(-1.22,1.22),.004)
    elif style in ("Child","Plain","Guard"):
        upper.band(upper_profile,"thread_stitch",-.098,-.075)
        for i in range(-3,4):
            upper.diamond(upper_profile,"thread_trim",i*.44,-.086,.16,.012,.0034)
    elif heavy:
        upper.line(upper_profile,"thread_vest_dark",(1.04,-.307),(1.04,.029),.008)
    for part in (upper,lower):
        obj = part.bake()
        for v in obj.data.vertices:
            v.co.x *= width
            v.co.y *= depth


def skirt(name):
    cloth = Piece(name+"Skirt")
    festive = name == "Ilinca"
    length = .755 if festive else .710
    under = Profile([(-length,.260,.202,.012),(-length+.017,.261,.200,.012),
                     (-.576,.249,.188,.014),(-.391,.221,.178,.009),
                     (-.218,.195,.162,.003),(-.092,.179,.146,0),
                     (.019,.162,.124,0),(.039,.157,.121,0)],
                    .117 if festive else .085, 2)
    cloth.shell(under,"linen_skirt_color",columns=54)
    cloth.band(under,"thread_shirt_dark",-length+.012,-length+.019,offset=.004)
    hem = -.675 if festive else -.611
    panel = Profile([(hem,.266,.212,.013),(hem+.012,.269,.213,.015),
                     (-.524,.259,.211,.015),(-.375,.234,.193,.011),
                     (-.216,.209,.179,.006),(-.075,.184,.159,.003),
                     (.033,.170,.136,.001)],.035,3)
    if not festive:
        # Sanda's off-center facing rises over the wrapped edge.
        wrap = Profile([(y,w+.012,d+.016,z) for y,w,d,z in panel.rows],.038,1,"wrap")
        low, high = -.49, tau-.36
        cloth.shell(wrap,"wool_apron",(low,high))
        for edge in (low+.025,high-.026):
            cloth.line(wrap,"thread_stitch",(edge,hem+.012),(edge,.028),.012,.005)
        for i,y in enumerate((hem+.015,hem+.044,hem+.081,hem+.24,hem+.41)):
            cloth.band(wrap,"thread_trim" if i%2 else "thread_stitch",
                       y,y+(.014 if i<3 else .008),(low,high))
        for i in range(14):
            angle=low+.23+i*(high-low-.46)/13
            cloth.diamond(wrap,"thread_stitch2",angle,hem+.105,.115,.016,.005)
        cloth.bake()
        return
    for low, high in ((-.90,.90),(pi-.87,pi+.87)):
        cloth.shell(panel,"wool_apron",(low,high))
        for edge in (low+.035,high-.035):
            cloth.line(panel,"thread_trim",(edge,hem+.010),(edge,.024),.006)
        for i, y in enumerate((hem+.027,hem+.058,hem+.116,hem+.168,hem+.254,hem+.385)):
            color = "thread_stitch" if i%2==0 else "thread_trim"
            cloth.band(panel,color,y,y+.016,(low,high))
        for i in range(7):
            angle=low+.17+i*(high-low-.34)/6
            cloth.diamond(panel,"thread_stitch",angle,hem+.108,.112,.028,.0056)
            cloth.diamond(panel,"thread_trim",angle,hem+.108,.057,.015,.0038,.008)
            if i < 6:
                # Small wool ends below the lower woven border.
                for k in range(3):
                    x,y,z = panel(angle+k*.060,hem,.003)
                    cloth.bead((x,y-.011,z),(.004,.015,.004),"wool_apron")
    cloth.bake()


def child_torso(name):
    girl = name == "Marioara"
    cloth = Piece(name+"Blouse")
    shirt = Profile([
        (-.131,.144,.097,.004),(-.113,.143,.098,.004),(-.060,.127,.089,.002),
        (.024,.125,.089,.004),(.091,.123,.093,.003),(.158,.129,.100,.005),
        (.232,.135,.105,.006),(.301,.139,.102,0),(.338,.135,.091,-.003),
        (.365,.119,.078,-.004),(.385,.088,.064,0),(.402,.059,.055,.003),
    ],.057 if girl else .030,1)
    if not girl:
        # A short tucked shirt leaves the hip line clear at full stride.
        hem = [(-.018,.164,.108,.004),(-.008,.161,.109,.005),(.012,.148,.104,.003)]
        shirt = Profile(hem+shirt.rows[3:],shirt.fold,shirt.phase)
    cloth.shell(shirt,"linen_shirt")
    neck = Profile([(.395,.051,.046,0),(.421,.047,.041,.002),(.455,.050,.042,.001)])
    cloth.shell(neck,"skin_skin",columns=25)
    collar = Profile([(.391,.071,.061,.001),(.402,.064,.056,.003),(.410,.060,.053,.003)])
    cloth.shell(collar,"linen_shirt")
    cloth.band(collar,"thread_stitch",.401,.404)
    cloth.line(shirt,"thread_shirt_dark",(0,.348),(0,.400),.004)
    for side in (-1,1):
        for i in range(3):
            at = side*(.19+i*.10)
            cloth.line(shirt,"thread_trim",(at,.365-i*.008),(at*.78,.397),.0025)
        if girl:
            for i in range(4):
                y = .211+i*.035
                a = side*.34
                cloth.line(shirt,"thread_stitch",(a,y-.014),(a,y+.013),.0035)
                for leaf in (-1,1):
                    cloth.line(shirt,"thread_stitch2",(a,y-.006),(a+leaf*.105,y+.009),.0045)
                cloth.bead(shirt(a,y+.013,.006),(.005,.0045,.003),"thread_trim")

    if not girl:
        vest = Profile([
            (.068,.128,.097,.004),(.077,.132,.102,.005),(.148,.134,.108,.004),
            (.233,.144,.114,.004),(.296,.144,.111,-.002),(.333,.129,.102,-.006),
            (.360,.113,.087,-.004),(.384,.075,.069,.002)
        ],.025)
        span = (.30,tau-.30)
        cloth.shell(vest,"wool_vest",span)
        cloth.band(vest,"thread_vest_dark",.075,.086,span)
        for side in (-1,1):
            cloth.line(vest,"thread_trim",(side*.33,.079),(side*.33,.381),.008)
            cloth.line(vest,"thread_vest_dark",(side*1.52,.092),(side*1.52,.318),.005)
            pocket = (side*.78,side*1.18)
            cloth.band(vest,"wool_vest_dark",.112,.166,tuple(sorted(pocket)),.006)
            cloth.line(vest,"thread_trim",(pocket[0],.166),(pocket[1],.166),.004,.008)
        for y in (.173,.225):
            cloth.bead(vest(.42,y,.009),(.007,.006,.005),"thread_trim")
            cloth.line(shirt,"thread_belt",(-.34,y),(.37,y),.006,.013)

    low, high = (.038,.075) if girl else (.043,.093)
    sash = Profile([(low,.130,.096,.003),(low+.008,.139,.105,.004),
                    (high-.008,.138,.105,.003),(high,.130,.096,.003)],.019)
    cloth.shell(sash,"wool_belt" if girl else "leather_belt")
    for y in (low+.008,high-.014):
        cloth.band(sash,"thread_trim",y,y+.004)
    if girl:
        for i in range(-5,6):
            cloth.diamond(sash,"thread_stitch2",i*.33,(low+high)*.5,.105,.008,.003)
    else:
        cloth.bead(sash(-.14,.067,.012),(.016,.012,.007),"iron_trim")
        cloth.bead(sash(-.14,.067,.017),(.009,.007,.004),"leather_belt")
    cloth.bake()


def mihai_shirt_tail():
    cloth = Piece("MihaiShirtTail")
    # The long shirt is belted over cioareci. Front and back gores can
    # swing apart at the side slits without tangling in the moving thighs.
    tail = Profile([
        (-.192,.196,.165,.007),(-.182,.200,.168,.007),(-.151,.198,.162,.006),
        (-.110,.190,.155,.005),(-.069,.184,.146,.004),
        (-.029,.178,.128,.004),(.015,.149,.107,.004),(.060,.133,.097,.003)
    ],.034,1)
    for span in ((-1.43,1.43),(pi-1.42,pi+1.42)):
        cloth.shell(tail,"linen_shirt",span)
        cloth.band(tail,"thread_stitch",-.184,-.178,span)
        cloth.band(tail,"thread_shirt_dark",-.173,-.170,span)
        for side in span:
            cloth.line(tail,"thread_shirt_dark",(side,-.182),(side,.011),.004)
    cloth.band(tail,"linen_shirt",-.035,.060,offset=.003)
    cloth.bake()


def child_sleeves(name):
    girl = name == "Marioara"
    upper = Piece(name+"Upper")
    lower = Piece(name+"Lower")
    top = Profile([
        (-.245,.040,.043,0),(-.225,.043,.046,.001),(-.191,.047,.052,0),
        (-.144,.051,.055,-.002),(-.105,.056,.058,-.004),(-.060,.058,.060,-.004),
        (-.028,.051,.054,-.003),(.004,.043,.046,-.001),
        (.023,.033,.036,-.002),(.039,.015,.017,-.001),
    ],.064 if girl else .036,1)
    fore = Profile([
        (-.215,.024,.024,0),(-.201,.029,.028,0),(-.189,.031,.030,.001),
        (-.174,.038,.036,.001),(-.152,.045,.042,.001),(-.116,.046,.047,.005),
        (-.078,.047,.050,.003),(-.037,.044,.048,.001),(.006,.041,.044,0),
        (.027,.030,.032,0),
    ],.100 if girl else .043, 2)
    upper.shell(top,"linen_shirt",columns=36)
    lower.shell(fore,"linen_shirt",columns=36)
    lower.band(fore,"thread_stitch",-.205,-.189,offset=.003)
    lower.band(fore,"thread_trim",-.201,-.196,offset=.005)
    if girl:
        for y in (-.116,-.094,-.073):
            upper.band(top,"thread_stitch",y-.008,y+.008,(-.98,.98))
            for a in (-.68,-.34,0,.34,.68):
                upper.diamond(top,"thread_trim",a,y,.121,.010,.0035)
        for y in (-.136,-.144):
            upper.band(top,"thread_stitch2",y,y+.004,(-.98,.98))
        for a in (-.47,.10,.65):
            for y in (-.153,-.120,-.087):
                lower.line(fore,"thread_stitch2",(a-.042,y-.008),(a+.080,y+.010),.004)
                lower.line(fore,"thread_trim",(a+.080,y+.010),(a+.143,y+.017),.004)
    else:
        upper.line(top,"thread_shirt_dark",(-1.32,-.206),(-1.40,-.023),.0035)
        lower.line(fore,"thread_shirt_dark",(-1.22,-.185),(-1.28,-.022),.0035)
        for i in range(-3,4):
            lower.diamond(fore,"thread_trim",i*.30,-.192,.090,.006,.0025)
        # Keep the shirt less full than the gathered girl’s sleeve.
        for part in (upper, lower):
            part.vertices = [(x*.90,y*.94,z) for x,y,z in part.vertices]
    upper.bake()
    lower.bake()


def marioara_skirt():
    cloth = Piece("MarioaraSkirt")
    # Circumferential gores fall from the waist. The apron has its own cloth
    # edge, floats just above the linen and follows the same hem weights.
    skirt = Profile([
        (-.375,.205,.152,.013),(-.362,.208,.153,.013),(-.330,.201,.151,.012),
        (-.289,.196,.145,.009),(-.237,.192,.144,.007),(-.183,.187,.142,.005),
        (-.123,.182,.137,.004),(-.070,.176,.129,.004),(-.020,.165,.121,.003),
        (.029,.129,.092,.002),(.052,.126,.091,.002)
    ],.104,2)
    cloth.shell(skirt,"linen_skirt_color",columns=64)
    cloth.band(skirt,"thread_trim",-.360,-.352,offset=.004)
    cloth.band(skirt,"thread_stitch",-.347,-.343,offset=.004)

    apron = Profile([(y,w+.013,d+.013,z) for y,w,d,z in skirt.rows[2:]],
                    skirt.fold,skirt.phase)
    for span in ((-.95,.93),(pi-.84,pi+.80)):
        cloth.shell(apron,"wool_apron",span,columns=40)
        for edge in (span[0]+.021,span[1]-.021):
            cloth.line(apron,"thread_trim",(edge,-.314),(edge,.033),.005)
        for y, slot, width in [
                (-.315,"thread_belt",.009),(-.298,"thread_trim",.010),
                (-.251,"thread_trim",.006),(-.238,"thread_belt",.013),
                (-.205,"thread_trim",.005),(-.166,"thread_stitch2",.007)]:
            cloth.band(apron,slot,y,y+width,span,offset=.004)
        for angle in samples(span[0]+.155,span[1]-.155,6):
            cloth.diamond(apron,"thread_trim",angle,-.269,.093,.018,.0043)
            cloth.diamond(apron,"thread_belt",angle,-.269,.045,.010,.003,.008)
    # Original Sânziene sprig in a clear field above the front border.
    for a,y in [(-.095,-.083),(.046,-.060),(.155,-.088)]:
        cloth.line(apron,"thread_stitch2",(0,-.153),(a,y),.0048)
        for petal in range(5):
            phi = tau*petal/5
            at = a+sin(phi)*.046
            height = y+cos(phi)*.007
            cloth.bead(apron(at,height,.007),(.006,.005,.0035),"thread_trim")
    cloth.bead(apron(.06,-.134,.006),(.006,.004,.003),"thread_belt")
    # The character's uneven initial stays on the hem in her own outfit.
    initial = [(-.61,-.335),(-.61,-.303),(-.50,-.320),(-.39,-.301),(-.36,-.333)]
    for a,b in zip(initial,initial[1:]):
        cloth.line(skirt,"thread_stitch",a,b,.004,.007)
    cloth.bake()


def footwear(name, mirror=False):
    cloth = Piece(name+"Left" if mirror else name)
    boot = name in ("Boot","MihaiBoot")
    shoe = Profile([
        (-.082,.066,.130,0),(-.076,.071,.130,0),(-.061,.074,.129,0),
        (-.041,.072,.126,.001),(-.023,.064,.109,-.005),
        (-.005,.051,.080,-.023),(.027,.047,.066,-.037),(.045,.044,.060,-.040),
    ],.011 if boot else .042, 1, "shoe")
    if boot:
        cloth.shell(shoe,"leather_shoe")
        if name == "MihaiBoot":
            shaft = Profile([(-.021,.052,.065,-.029),(.009,.049,.063,-.035),
                             (.037,.048,.061,-.040),(.070,.046,.058,-.041),
                             (.078,.046,.061,-.041)],.018)
            cloth.shell(shaft,"leather_shoe")
            cloth.band(shaft,"thread_shoe",.062,.070)
    else:
        # The gathered leather sits below the visible wool sock.
        cloth.band(shoe,"leather_shoe",-.082,-.022,offset=0)
        cloth.band(shoe,"wool_legs",-.022,.045,offset=0)
        cloth.band(shoe,"thread_shoe",-.026,-.020,offset=.003)
    cloth.band(shoe,"leather_shoe_dark",-.081,-.063,offset=.0012)
    cloth.band(shoe,"thread_shoe",-.061,-.057, offset=.0015)
    for side in (-1,1):
        for i in range(4):
            a = side*(.32+i*.26)
            cloth.line(shoe,"thread_shoe",(a,-.056),(a+side*.11,-.028),.004)
            if not boot:
                cloth.line(shoe,"leather_shoe_dark",(a,-.030),(-a*.31,.018),.007)
    # A flat outsole footprint at the existing sole-marker plane.
    cloth.grid(lambda a,r: (shoe(a,-.082)[0]*r,-.082,shoe(a,-.082)[2]*r),
               samples(pi,-pi,40),[0.0,1.0],"leather_shoe_dark",
               lambda a,r: (a/tau,r))
    cloth.bake(mirror)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in ("Luca","Manea","Ilinca","Costea"):
        torso(name)
    for style in ("Festive","Sunday","Apprentice","Forge","Plain","Child","Coat","Guard","Habit"):
        sleeve_pair(style)
    for name in ("Ilinca","Village"):
        skirt(name)
    for name in ("Marioara","Mihai"):
        child_torso(name)
        child_sleeves(name)
    marioara_skirt()
    mihai_shirt_tail()
    for name in ("Opinca","Boot","MihaiBoot"):
        footwear(name)
    for name in ("Opinca","MihaiBoot"):
        footwear(name,mirror=True)
    DEST.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(DEST), export_format="GLB",
                              export_yup=True, export_materials="EXPORT")


if __name__ == "__main__":
    main()
