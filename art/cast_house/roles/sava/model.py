"""Plasele originale ale Dascălului Sava. Rulare cu Python care are modulul bpy."""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent


def material(name, color):
    mat = bpy.data.materials.new(name)
    rgb = [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    linear = tuple(c / 12.92 if c < .04045 else ((c + .055) / 1.055)**2.4 for c in rgb)
    mat.diffuse_color = (*linear, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .88
    attr = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    attr.layer_name = 'Fibră'
    mat.node_tree.links.new(attr.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


def blender(point):
    x, y, z = point
    return x, -z, y


def mesh(name, points, faces, mat, tones=None):
    geo = bpy.data.meshes.new(name)
    geo.from_pydata([blender(v) for v in points], [], faces)
    geo.update()
    ob = bpy.data.objects.new(name, geo)
    bpy.context.collection.objects.link(ob)
    geo.materials.append(mat)
    paint = geo.color_attributes.new(name='Fibră', type='FLOAT_COLOR', domain='POINT')
    for i, pixel in enumerate(paint.data):
        tone = tones[i] if tones is not None else 1
        pixel.color = (*(min(1, c * tone) for c in mat.diffuse_color[:3]), 1)
    for polygon in geo.polygons:
        polygon.use_smooth = True
    return ob


def row_at(profile, y):
    for a, b in zip(profile, profile[1:]):
        if a[0] <= y <= b[0]:
            t = (y-a[0])/(b[0]-a[0])
            return [x+(w-x)*t for x, w in zip(a[1:], b[1:])]
    raise ValueError(f'Înălțime în afara tiparului: {y}')


def surface(profile, a, y, wave, lifted=0):
    rx, rz, cz = row_at(profile, y)
    folds = 1 + wave * (.60 * cos(5*a+.7) + .25 * sin(9*a-2*y) + .15*cos(13*a))
    return (sin(a)*(rx*folds+lifted), y, cz+cos(a)*(rz*folds+lifted))


def cloth(name, profile, mat, wave=.02, ranges=(0, tau), steps=72, lift=0, cap=False):
    start, end = ranges
    wrapped = end-start == tau
    n = steps if wrapped else steps+1
    points, tones, faces = [], [], []
    for i, row in enumerate(profile):
        y = row[0]
        for j in range(n):
            a = start+(end-start)*j/steps
            points.append(surface(profile,a,y,wave,lift))
            tones.append(1+.024*sin(j*9.01+i*6.79)+.035*cos(5*a+.7)-.05*sin(11*y-3*a)**4)
    for i in range(len(profile)-1):
        for j in range(steps):
            a, b = i*n+j, i*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
    if cap and wrapped:
        faces.extend([tuple(reversed(range(n))),tuple((len(profile)-1)*n+j for j in range(n))])
    return mesh(name, points, faces, mat, tones)


def tube(name, centers, radii, mat, sides=8, flatten=1.0, out=(0,0,1)):
    centers = [Vector(v) for v in centers]
    points, tones, faces = [], [], []
    for i, (p, r) in enumerate(zip(centers,radii)):
        t = (centers[min(len(centers)-1,i+1)]-centers[max(0,i-1)]).normalized()
        v = (Vector(out)-t*t.dot(Vector(out))).normalized()
        if v.length < .1: v = t.orthogonal().normalized()
        u = v.cross(t)
        for j in range(sides):
            a = tau*j/sides
            points.append(p+r*(u*cos(a)+v*sin(a)*flatten))
            tones.append(.91+.14*cos(a-i*.45)+.035*cos(3*a+i*.5))
    for i in range(len(centers)-1):
        for j in range(sides):
            a,b = i*sides+j,i*sides+(j+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.extend([tuple(reversed(range(sides))), tuple((len(centers)-1)*sides+j for j in range(sides))])
    return mesh(name,points,faces,mat,tones)


def piping(name, profile, path, mat, r, wave, lift):
    tube(name,[surface(profile,a,y,wave,lift) for a,y in path],[r]*len(path),mat)


def export(filename):
    parts = list(bpy.context.scene.objects)
    assert parts and all(o.type == 'MESH' and len(o.data.polygons) for o in parts)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.context.object.name = filename
    bpy.ops.export_scene.gltf(filepath=str(OUT / (filename+'.glb')), export_format='GLB',
                              export_yup=True, export_animations=False, export_vertex_color='ACTIVE')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


def head():
    pile = material('Lână bătută', '795f53')
    turned = material('Margine îndoită', '685044')
    thread = material('Îmbinarea calotei', '967965')
    hair = material('Păr argintiu la tâmple', 'd9cdb6')
    shadow = material('Rădăcină căruntă', 'd1c5ac')
    # Învelește căciula canonică, fără a traversa pleoapele sau sprâncenele.
    cap = [(.191,.153,.151,.006),(.203,.160,.157,.007),(.226,.160,.157,.009),
           (.258,.155,.152,.012),(.320,.145,.144,.012),(.368,.138,.139,.014),
           (.404,.130,.128,.018),(.417,.120,.118,.020),(.435,.082,.084,.022),
           (.444,.030,.037,.023),(.446,.003,.003,.024)]
    cloth('Calotă oblică cu patru foi',cap,pile,.017,cap=True)
    cloth('Margine răsfrântă',cap[:3],turned,.017,lift=.004)
    for i in range(4):
        b = (i+.4)*pi/2
        piping('Cusătură de calotă',cap,[(b+.10*sin(j/13*pi),.226+j*.0155) for j in range(14)],thread,.0017,.017,.0018)
    piping('Tiv îndoit',cap,[(j*tau/84,.221+.0018*cos(j*tau/21)) for j in range(85)],thread,.00175,.017,.0048)
    # Șuvițele strânse înapoi descoperă profilul urechii și rotunjesc muchia tunsorii.
    for side in (-1,1):
        for i in range(10):
            z = .038-i*.012
            y = .201+.002*cos(i)
            nape = .061 + (.008 if side>0 else 0)+.0023*i+.005*sin(i*1.6)
            path = [(side*(.118-.0017*i),y,z),(side*(.119-.0014*i),.170,z-.009),
                    (side*(.114-.0013*i),.133,z-.024),(side*(.106-.0015*i),.098,z-.035),
                    (side*(.097-.0017*i),nape,z-.044)]
            tube('Șuviță netezită spre ceafă',path,[.003,.0056,.0062,.005,.0008],hair if i%3 else shadow,9,.59,(side,0,0))
        for i in range(3):
            z = .047+.006*i
            tube('Favorit tuns la tâmplă',[(side*(.112-.003*i),.202,z+.006),(side*(.113-.003*i),.186,z+.002),
                  (side*(.114-.003*i),.173,z),(side*(.111-.002*i),.159,z-.003)],
                 [.003,.004,.003,.00065],hair if i != 1 else shadow,7,.54,(side,0,0))
    export('cap')


def coat():
    wool = material('Postav de lână, cărbune albăstrui', '6d737a')
    binding = material('Dosul postavului la cant', '596169')
    stitch = material('Ață de in ceruită', '8c8172')
    patch_mat = material('Întăritură din alt capăt de postav', '948171')
    pale = material('Ață de cârpit', 'd4c2a4')
    toggle = material('Nasturi din corn brun', '8b6a51')
    under = material('Pânza gulerului', 'a6957b')
    # Clinii de jos sunt montați pe bazin. Torsul vine peste ei doar la brâu.
    body = [(-.095,.176,.163,.003),(-.066,.174,.160,.002),(.012,.175,.157,.004),
            (.075,.170,.154,.007),(.16,.169,.151,.009),(.25,.178,.150,.009),
            (.35,.190,.151,.010),(.443,.202,.149,.006),(.486,.204,.140,.000),
            (.52,.206,.138,-.002),(.548,.181,.122,-.009),(.57,.140,.106,-.009),
            (.590,.099,.085,-.004),(.607,.075,.075,-.001)]
    wave = .025
    # Spatele lasă loc mantiei pe articulația ei, iar răscroiala se pierde sub mânecă.
    cloth('Foi de postav ale hainei',body,wool,wave,(-1.82,1.82),80)
    cloth('Margine dublată la brâu',body[:3],binding,wave,(-1.80,1.80),64,.003)
    collar = [(.581,.092,.080,-.002),(.606,.076,.073,0),(.629,.073,.069,0),(.637,.069,.065,.001)]
    cloth('Guler drept cu despicătură',collar,binding,.018,(.125,tau-.125),60)
    facing = [(.608,.075,.069,.003),(.629,.068,.064,.003),(.642,.065,.061,.003)]
    cloth('Umbră de pânză sub guler',facing,under,.007,(-.63,.69),24)
    for side in (-1,1):
        seam = [(side*(1.20-.38*(y+.075)/.676),y) for y,*_ in body]
        piping('Cusătura foii laterale',body,seam,binding,.0021,wave,.002)
    for rows in [(-.095,-.066,.012,.075,.16,.25,.318),(.387,.443,.486,.52,.548,.57,.590,.607)]:
        path = [(.25-.19*(y+.095)/.702,y) for y in rows]
        piping('Muchia petrecută a închiderii',body,path,binding,.0056,wave,.0035)
        piping('Pasul închiderii',body,[(a-.054,y) for a,y in path],stitch,.00135,wave,.005)
    for y in (.525,.447,.287,.201,.115):
        a = .25-.19*(y+.095)/.702
        x, yy, z = surface(body,a,y,wave,.010)
        tube('Nasture mic, oval',[(x,yy-.007,z),(x,yy,z+.002),(x,yy+.007,z)],
             [.0048,.0085,.0048],toggle,12,.46)
        piping('Cheotoare',body,[(a-.13,y-.006),(a-.088,y-.009),(a-.017,y-.006),
                                (a-.007,y+.005),(a-.08,y+.008),(a-.14,y+.006)],stitch,.0024,wave,.011)
    # Peticul este pe închiderea de la piept, unde o poate pipăi fără să ridice mâna mult.
    patch = [(-.05,.315),(.29,.310),(.38,.340),(.32,.391),(-.024,.396),(-.086,.375)]
    points = [surface(body,a,y,wave,.014) for a,y in [(.138,.354),*patch]]
    mesh('Peticul găsit cu degetul',points,[(0,i+1,(i+1)%6+1) for i in range(6)],patch_mat,[1.09,.93,.95,.97,1.03,1,.97])
    for y in (.321,.383):
        for i in range(5):
            a = -.039+i*.065
            piping('Puncte de cârpit',body,[(a,y-.003),(a+.041,y+.005)],pale,.0015,wave,.016)
    for y in (.333,.345,.357,.369):
        piping('Întărire la margine',body,[(.29,y),(.331,y+.004)],pale,.0015,wave,.016)
    export('haina')

    hem = [(-.757,.311,.276,.014),(-.741,.318,.288,.013),(-.708,.320,.303,.014),
           (-.670,.317,.307,.018),(-.577,.306,.292,.018),(-.480,.293,.277,.015),
           (-.372,.274,.251,.015),(-.266,.249,.230,.014),(-.151,.228,.209,.012),
           (-.070,.203,.197,.010),(.019,.190,.182,.008),(.086,.181,.164,.004)]
    wave = .029
    cloth('Poale croite cu clini',hem,wool,wave,steps=96)
    cloth('Dublură de tiv',hem[:3],binding,wave,steps=96,lift=.003)
    for a in [-1.72,-.99,.29,1.00,1.72]:
        piping('Cusătura clinului',hem,[(a*(1-max(0,y+.61)*.52),y) for y,*_ in hem],binding,.0026,wave,.005 if abs(a)<.33 else .002)
    # Două capete de ață grosieră deasupra tivului, unde postavul a prins umezeală din prag.
    for i in range(8):
        a = -.77+i*.025
        piping('Tiv prins din nou',hem,[(a,-.719),(a+.015,-.706)],stitch,.0017,wave,.007)
    export('poale')

    sleeve = [(-.299,.065,.069,.004),(-.278,.071,.075,.004),(-.25,.078,.079,.003),(-.213,.085,.089,.002),
              (-.175,.089,.095,-.001),(-.124,.092,.101,-.004),(-.079,.091,.100,-.004),
              (-.037,.085,.095,-.001),(.001,.076,.085,.003),(.031,.065,.076,.003),
              (.056,.046,.054,.001),(.064,.021,.027,0),(.066,.002,.002,0)]
    cloth('Mâneca de sus cu pava acoperită',sleeve,wool,.022)
    piping('Cusătura de montaj a mânecii',sleeve,[(j*tau/56,.002+.011*cos(2*pi*j/56)) for j in range(57)],binding,.002,.022,.003)
    for a in (pi/2,-pi/2):
        piping('Cusătură longitudinală',sleeve,[(a,y) for y,*_ in sleeve[:8]],binding,.0016,.022,.002)
    export('maneca')

    # Subrațul rămâne elastic la îndoire, iar manșeta nu trece de pivotul pumnului.
    cuff = [(-.273,.064,.066,.007),(-.257,.068,.071,.007),(-.232,.069,.074,.011),
            (-.194,.076,.081,.013),(-.159,.083,.086,.016),(-.123,.082,.086,.013),
            (-.077,.077,.081,.011),(-.040,.073,.075,.006),(-.018,.069,.071,.004),(.012,.065,.065,.003)]
    cloth('Mâneca de jos cu manșetă întoarsă',cuff,wool,.022)
    cloth('Dos întors',cuff[:2],binding,.022,lift=.003)
    for a in [i*tau/32 for i in range(32)]:
        piping('Tighel',cuff,[(a,-.250),(a+.066,-.249)],stitch,.0011,.022,.002)
    export('manseta')


def main():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    head()
    coat()


if __name__ == '__main__':
    main()
