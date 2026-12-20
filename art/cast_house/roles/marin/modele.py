"""Sursă originală. Rulează cu Python + bpy 4.5; exportă lângă acest fișier."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent


def rgb(code):
    s = [int(code[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055)**2.4 for c in s)


def material(name, code, roughness=.88):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Base Color'].default_value = (*rgb(code), 1.)
    mat.diffuse_color = (*rgb(code), 1.)
    return mat


def grid(name, rows, ink, smooth=True, turn=False):
    width = len(rows[0])
    coords = [(x, -z, y) for row in rows for (x,y,z), _ in row]
    faces = []
    for i in range(len(rows)-1):
        for j in range(width-1):
            v = i*width+j
            quad = (v, v+1, v+width+1, v+width)
            faces.append(quad[::-1] if turn else quad)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(coords, [], faces)
    mesh.update()
    mesh.materials.append(ink)
    tones = mesh.color_attributes.new(name='Tonalitate', domain='POINT', type='FLOAT_COLOR')
    for entry, (_, tone) in zip(tones.data, (p for row in rows for p in row)):
        entry.color = (min(1.,tone),)*3 + (1.,)
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    for poly in mesh.polygons:
        poly.use_smooth = smooth
    return ob


def tube(name, points, radius, ink, hint=(0,0,1), sides=7):
    rows = []
    points = [Vector(p) for p in points]
    for i, p in enumerate(points):
        axis = (points[min(i+1,len(points)-1)] - points[max(i-1,0)]).normalized()
        u = axis.cross(Vector(hint)).normalized()
        v = axis.cross(u)
        r = radius if isinstance(radius,float) else radius[i]
        rows.append([(p+r*(u*cos(tau*j/sides)+v*sin(tau*j/sides)),1.) for j in range(sides+1)])
    return grid(name, rows, ink)


def export(name):
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')), export_format='GLB',
                              export_yup=True, export_materials='EXPORT', export_cameras=False,
                              export_lights=False, export_vertex_color='ACTIVE')
    for ob in list(bpy.context.scene.objects):
        bpy.data.objects.remove(ob, do_unlink=True)


def g(x, width):
    return exp(-(x/width)**2)


def interpolate(rows, y):
    for (a,*p),(b,*q) in zip(rows, rows[1:]):
        if y <= b:
            s = max(0.,(y-a)/(b-a))
            return [x+(z-x)*s for x,z in zip(p,q)]
    return rows[-1][1:]


def hair():
    ink = material('Păr castaniu mat', '795736', .88)
    # Dimensiuni de montaj ale craniului, nu o copie a plasei sau a morph-urilor.
    sections = [(.035,.117,.072,-.123),(.068,.130,.092,-.137),(.105,.141,.118,-.151),
                (.144,.143,.134,-.156),(.175,.145,.143,-.157),(.200,.144,.146,-.150),
                (.225,.137,.137,-.137),(.246,.114,.117,-.114),(.264,.082,.093,-.092),
                (.276,.054,.064,-.068),(.286,.026,.034,-.042),(.291,.001,-.010,-.011)]
    rows = []
    for i in range(35):
        b = i/34
        row = []
        for j in range(97):
            a = -pi + tau*j/96
            f = max(0., cos(a))
            start = .041 + .160*f**.72 - .019*g(a+.38,.58) + .008*g(a-.50,.36)
            start += .002*sin(11*a+.6)*f + .0013*sin(17*a-.4)
            y = start+(.291-start)*b
            w, front, back = interpolate(sections,y)
            t = a - .56*sin(pi*b)*f + .10*sin(pi*b)
            center = (front+back)/2
            wave = sin(29*a+5.4*b+1.4*sin(4*a-3*b))
            comb = .0019*wave + .0034*cos(11*a-4*b)
            comb *= .35+.65*sin(pi*b)
            lift = .012*g(a+.50,.54)*g(b-.42,.24)
            r = (comb+lift*.52)*(1-b**5)
            # Marginea se subțiază spre tâmple; un singur vârtej mută creștetul în profil.
            c = cos(t)
            tuck = .014*g(abs(a)-1.48,.29)*g(y-.092,.062)*(1-b)**2
            x = (w+r-tuck)*sin(t) - .006*b*b + .003*sin(5*t)*(1-b)
            z = center + ((front-back)/2+r)*abs(c)**(.68 if c>=0 else .86)*(1 if c>=0 else -1)
            y += lift + .0025*sin(5*a)*sin(pi*b)
            tone = .87+.05*wave+.07*cos(11*a-4*b)+.07*f*g(b-.40,.35)
            row.append(((x,y,z),tone))
        rows.append(row)
    grid('Vârtej pieptănat oblic',rows,ink)
    # Întoarcerea franjului intră în volumul de dedesubt, nu rămâne o muchie suspendată.
    edge = rows[0]
    grid('Întoarcerea șuvițelor', [[((x*.958,y+.006,z*.94),.65) for (x,y,z),_ in edge],edge],ink)
    export('par')


def vest():
    wool = material('Postav rips de lână', '67604c')
    selvage = material('Margine întoarsă și tivită', '797153')
    under = material('Dosul postavului', '4e493e')
    thread = material('Ață de in nedecolorată', '9c906f')
    fastening = material('Șiret împletit de lână', '97815f')
    # y, semilățime, semiadâncime, centru Z, deschidere frontală.
    profile = [(.103,.146,.119,.003,.34),(.125,.151,.124,.004,.29),(.173,.156,.132,.007,.28),
               (.238,.169,.138,.009,.29),(.303,.177,.146,.012,.33),(.375,.183,.148,.008,.38),
               (.437,.186,.149,.007,.47),(.478,.185,.146,-.003,.57),(.510,.166,.134,-.008,.70),
               (.548,.147,.122,-.012,.82),(.575,.105,.094,-.009,.94),(.593,.087,.081,-.007,1.02)]

    def surf(y,a,inset=0.):
        w,d,c,_ = interpolate(profile,y)
        front = cos(a)
        waist = g(y-.172,.115)
        wrinkle = .0032*sin(12*a+18*y)*waist + .0025*cos(17*a-28*y)*g(y-.39,.14)
        return ((w+wrinkle-inset)*sin(a), y-.007*sin(a)**4*g(y-.536,.035),
                c+(d+wrinkle-inset)*front-.005*sin(2*a)**2*(front<0))

    for side in (-1,1):
        rows = []
        for i in range(31):
            y = .103+.49*i/30
            opening = interpolate(profile,y)[3] + .029*side*g(y-.19,.092)
            row = []
            for j in range(38):
                u = j/37
                a = side*(opening+(pi-opening)*u)
                warp = .014*cos(193*a+3*y)+.027*sin(290*y+3*a)*sin(31*a)
                row.append((surf(y,a), .91+warp+.09*sin(11*a+11*y)-.10*g(y-.112,.044)))
            rows.append(row)
        grid('Foaie de postav '+str(side),rows,wool,turn=side<0)
        for side_edge in (0,-1):
            edge = [row[side_edge] for row in rows]
            wall = [[((x*.97,y,z*.96),.76),((x,y,z),.94)] for (x,y,z),_ in edge]
            grid('Rezervă de cusătură',wall,under,turn=(side<0)!=(side_edge==0))
        edge = [p for p,_ in [row[0] for row in rows]]
        tube('Cant întors',edge,.0052,selvage)
        tube('Tiv rulat', [p for p,_ in rows[0]], .0056, selvage, hint=(0,1,0))
        for i in range(15):
            y = .13+.029*i
            a = side*(interpolate(profile,y)[3]+.042)
            tube('Împunsătură la margine',[surf(y,a,-.002),surf(y+.012,a+side*.012,-.002)],.00125,thread)
    tube('Cusătura de mijloc pe spate',[surf(.114+i*.015,pi,-.002) for i in range(31)],.0030,under)
    # Buzunăraș plat peste peticul vechi din rig; foaia și tivul gurii sunt piese distincte.
    pocket = []
    for i in range(9):
        u=i/8
        row=[]
        for j in range(13):
            v=j/12
            x=-.098+(v-.5)*(.078+.018*sin(u*pi/2))-.025*(u-.5)
            y=.344+.156*u+.018*(v-.5)+.004*abs(2*v-1)**3
            z=.145+.016*sin(pi*v)+.002*sin(pi*u)
            row.append(((x,y,z), .86 + .06*sin(17*u+13*v)))
        pocket.append(row)
    grid('Buzunăraș aplicat pe peticul din piept',pocket,wool)
    tube('Gura buzunărașului', [p for p,_ in pocket[-1]], .0043, selvage, hint=(0,1,0))
    for j in (0,-1):
        tube('Cantul buzunărașului', [row[j][0] for row in pocket], .0025, under)
    # Un singur șiret utilitar, nu alamă sau însemn de slujbă.
    tube('Șiret răsucit', [(-.060,.346,.148),(-.035,.345,.160),(-.004,.331,.174),(.028,.337,.165),(.062,.352,.147)],.0052,fastening)
    tube('Capătul șiretului',[(.004,.334,.174),(.014,.323,.171),(.012,.305,.165),(.025,.297,.159)],
         [.005,.0046,.0039,.0019],fastening)
    tube('Nod la piept',[(-.012,.335,.167),(-.009,.345,.177),(.002,.345,.179),(.008,.336,.174),(.000,.331,.170)],.0054,fastening)
    export('vesta')


def cuff():
    canvas = material('Pânză spălată, fără broderie', 'c1ab84')
    lining = material('Căptușeală din pânză deasă', '92836d')
    mending = material('Două împunsături de întărire', '655344')
    rows = []
    for i in range(11):
        u=i/10
        row=[]
        for j in range(49):
            a=tau*j/48
            y=-.279+.050*u+.004*cos(a+.8)
            r=.055+.006*u+.0018*cos(7*a-4*u)
            x=r*sin(a)
            z=.003+r*cos(a)
            tone=.94+.09*sin(a*7+u*3)+.025*cos(j*2.7)
            row.append(((x,y,z),tone))
        rows.append(row)
    grid('Întoarcerea manșetei de lucru',rows,canvas)
    edge=rows[0]
    grid('Dosul pliat spre buză',[[((x*.89,y+.013,(z-.003)*.89+.003),.84) for (x,y,z),_ in edge],edge],lining)
    for x in (-.023,-.009):
        tube('Întărire lată de fir',[(x-.004,-.270,.058),(x,-.263,.062),
                                    (x+.008,-.251,.063),(x+.012,-.244,.059)],.00205,mending)
    export('manseta')


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hair()
    vest()
    cuff()
