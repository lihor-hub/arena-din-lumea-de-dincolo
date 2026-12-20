"""Sursa originală a straturilor Ilincăi. Rulează cu Python + bpy 4.5.
Coordonatele de autorat sunt în metri, în reperele articulațiilor Godot.
"""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent


def material(name, hex_rgb, roughness):
    rgb = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    color = tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055)**2.4 for v in rgb) + (1,)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = mat.diffuse_color = color
    bsdf.inputs['Roughness'].default_value = roughness
    return mat


def mesh(name, verts, faces, mat, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    # Suprafețe închise; recalculează normalele după construcția fiecărei piese.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    for face in data.polygons:
        face.use_smooth = smooth
    return obj


def spline(rows, samples=5):
    rows = [Vector(row) for row in rows]
    result = []
    for i, (b, c) in enumerate(zip(rows, rows[1:])):
        a, d = rows[max(i - 1, 0)], rows[min(i + 2, len(rows) - 1)]
        for k in range(samples):
            t = k / samples
            result.append(.5 * ((2*b) + (-a+c)*t + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
    return result + [rows[-1]]


def sweep(name, points, radii, mat, axis=(0, 0, 1), sides=9):
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    for i, (p, (w, h)) in enumerate(zip(pts, radii)):
        tangent = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = Vector(axis).cross(tangent).normalized()
        v = tangent.cross(u)
        for j in range(sides):
            a = tau*j/sides
            verts.append(p + u*(w*cos(a)) + v*(h*sin(a)))
    for i in range(len(pts) - 1):
        for j in range(sides):
            a, b = i*sides+j, i*sides+(j+1)%sides
            faces.append((a, b, b+sides, a+sides))
    faces.extend((tuple(reversed(range(sides))), tuple(range(len(verts)-sides, len(verts)))))
    return mesh(name, verts, faces, mat, True)


def lock(name, rows, mat, axis=(0, 0, 1)):
    path = spline(rows)
    return sweep(name, [v[:3] for v in path], [(max(.0003, v[3]), max(.0003, v[4])) for v in path], mat, axis)


def cord(name, rows, radius, mat, axis=(0, 0, 1)):
    path = spline(rows, 4)
    return sweep(name, path, [(radius, radius)]*len(path), mat, axis, 7)


def coiffure():
    dark = material('Castaniu umbrit', '382116', .83)
    mid = material('Castaniu cald', '42271c', .78)
    lit = material('Castaniu în lumină', '4c2e20', .74)
    tie = material('Legătură din lână', '51434b', .95)
    hem = material('Fir de urzeală', '826c65', .9)
    # Completăm golul circular din creștet fără să ridicăm linia calotei.
    verts, faces = [(0,.292,-.009)], []
    n = 30
    for k in range(1,7):
        r = k/6
        for i in range(n):
            a = tau*i/n
            verts.append((.035*r*cos(a)+.002*r*sin(a), .292-.011*r*r, -.009+.052*r*sin(a)))
            j = 1+n*(k-1)+i
            m = 1+n*(k-1)+(i+1)%n
            faces.append((0,m,j) if k == 1 else (j-n,m-n,m,j))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    mesh('Creștet pieptănat', verts, faces, dark, True)
    lock('Șuvița adunată dinspre creștet', [(.029,.265,-.071,.009,.003),
         (.041,.224,-.115,.017,.007), (.049,.175,-.137,.020,.009),
         (.055,.128,-.136,.017,.009), (.052,.102,-.133,.008,.005)], dark)
    lock('Șuviță pe tâmpla dreaptă', [(.042,.222,.114,.011,.005), (.079,.205,.107,.016,.009),
         (.102,.184,.083,.013,.009), (.116,.151,.050,.011,.008),
         (.122,.122,.021,.009,.007), (.115,.085,-.024,.010,.006),
         (.090,.079,-.067,.013,.009), (.073,.109,-.111,.010,.006)], mid, (1,0,1))
    lock('Șuviță strânsă după ureche', [(-.073,.219,.095,.006,.003), (-.102,.190,.074,.012,.007),
         (-.119,.158,.041,.013,.009), (-.122,.123,.007,.011,.007),
         (-.113,.092,-.041,.010,.008), (-.096,.083,-.085,.012,.008),
         (-.071,.105,-.121,.009,.008)], dark, (1,0,-1))
    # Trei șuvițe intercalate, urmărind o buclă pliată, nu trei mărgele înșirate.
    path = [v for v in spline([(-.066,.173,-.121), (-.079,.130,-.140),
            (-.079,.078,-.149), (-.053,.038,-.163), (-.012,.025,-.174),
            (.032,.040,-.181), (.065,.070,-.173), (.073,.100,-.159),
            (.053,.122,-.146), (.020,.111,-.145), (-.006,.083,-.147)], 12)]
    for strand, mat in enumerate((dark, mid, lit)):
        pts, size = [], []
        for i, p in enumerate(path):
            t = i/(len(path)-1)
            n = (path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
            u = n.cross(Vector((0,0,1))).normalized()
            v = u.cross(n)
            phase = strand*tau/3 + 10*pi*t
            breadth = min(1.0, .56 + 8*t, .46 + 6*(1-t))
            pts.append(p + breadth*(u*.016*cos(phase) + v*.011*sin(phase)))
            size.append((.014*breadth,.013*breadth))
        sweep(f'Împletitură, șuvița {strand+1}', pts, size, mat)
    lock('Capătul înfășurării de lână', [(-.046,.065,-.178,.002,.004),
         (-.027,.058,-.196,.012,.004), (-.009,.070,-.198,.011,.004),
         (.007,.089,-.179,.009,.004), (.006,.095,-.154,.003,.004)], tie, (0,0,1))
    cord('Marginea panglicii', [(-.037,.066,-.186), (-.024,.066,-.200),
         (-.006,.077,-.200), (.004,.091,-.180)], .0013, hem)
    for shift in (-.007,.003,.012):
        cord('Ondulație pieptănată', [(.042+shift,.238,-.107),(.051+shift,.201,-.129),
             (.058+shift,.160,-.138),(.060+shift,.131,-.139)], .0012, mid)


def slipcase():
    wool = material('Lână deasă, culoare de porumbă', '414356', .94)
    turn = material('Dosul lânii', '2b2e3b', .98)
    leather = material('Piele moale, îndoită', '655043', .90)
    edge = material('Muchie lustruită cu mâna', '87705a', .86)
    thread = material('Ață de in ceruită', 'b5a28a', .97)
    leaf = material('Filă de hârtie din cârpe', 'decda5', .99)
    fold = material('Dosul filei', 'bcaa83', .99)
    red = material('Firul roșu', 'a82c3d', .88)
    coral = material('Răsucirea firului', 'd05052', .84)

    # Grosime și fumurare diferite pentru pânza tăiată, piele și hârtie.
    # Fața se așază pe faldul vestei, nu în plan vertical față de trunchi.
    def panel(name, outline, depth, mat):
        n = len(outline)
        verts = outline + [(x,y,z-depth) for x,y,z in outline]
        faces = [tuple(range(n)), tuple(reversed(range(n,n*2)))]
        faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
        return mesh(name, verts, faces, mat)

    coat = [(-.141,.267,.080),(-.153,.326,.079),(-.151,.372,.088),(-.138,.427,.094),
            (-.117,.453,.082),(-.102,.438,.100),(-.100,.402,.101),(-.105,.368,.111),
            (-.115,.318,.100),(-.121,.264,.098),(-.128,.247,.090)]
    panel('Clin scurt de lână, întărit sub buzunar', coat, .014, wool)
    cord('Lână întoarsă la muchie', coat+[coat[0]], .0025, turn)
    pocket = [(-.121,.282,.112),(-.130,.298,.110),(-.125,.355,.120),(-.120,.385,.121),
              (-.098,.389,.132),(-.075,.381,.139),(-.047,.376,.147),(-.049,.343,.147),
              (-.061,.286,.142),(-.070,.273,.137)]
    panel('Spatele cămășii pentru file', [(x,y,z-.016) for x,y,z in pocket], .023, leather)
    panel('Fila împăturită', [(-.114,.355,.115),(-.116,.405,.114),(-.087,.411,.127),
          (-.058,.399,.139),(-.055,.359,.135)], .004, fold)
    panel('Colț neregulat al filei din față', [(-.109,.356,.121),(-.108,.407,.123),(-.097,.408,.128),
          (-.080,.403,.136),(-.061,.407,.144),(-.057,.392,.145),(-.061,.351,.145)], .004, leaf)
    panel('Buzunarul de piele', pocket, .008, leather)
    flap = [(-.121,.385,.121),(-.099,.389,.134),(-.074,.382,.142),(-.047,.376,.149),
            (-.052,.358,.152),(-.074,.347,.147),(-.089,.342,.143),(-.106,.355,.137)]
    panel('Clapă tăiată pe diagonală', flap, .007, edge)
    cord('Tivul presat al clapei', flap[3:]+[flap[0]], .0020, turn)
    for k in range(7):
        u = (k+.8)/9
        for x,y,z,dx,dz in [(-.126,.297,.114,.006,.006),(-.061,.285,.145,.012,.002)]:
            mid_y = y+.068*u
            cord('Cusătură de șelărie', [(x+dx*u,mid_y,z+dz*u), (x+dx*u+.003,mid_y+.004,z+dz*u+.001)], .00115, thread)
    # Firul trece pe sub clapă; două capete scurte stau aproape de corp.
    cord('Fir roșu ieșit de la dosul filelor', [(-.092,.408,.135),(-.084,.398,.147),
          (-.079,.380,.157),(-.071,.358,.163),(-.079,.348,.159),(-.094,.355,.147),
          (-.103,.370,.143),(-.108,.379,.135)], .0032, red)
    cord('Bucla firului', [(-.083,.356,.153),(-.066,.354,.164),(-.063,.345,.167),
          (-.071,.341,.169),(-.080,.349,.165),(-.078,.355,.159)], .0028, red)
    cord('Capăt scurt', [(-.077,.353,.160),(-.088,.338,.160),(-.086,.309,.157),(-.097,.301,.149)], .0027, red)
    cord('Capăt despletit', [(-.077,.351,.162),(-.071,.330,.163),(-.073,.319,.157)], .0022, coral)
    for dx in (-.0015,.0005,.0018):
        cord('Fibră la capăt', [(-.096+dx,.302,.149),(-.099+dx*2,.297,.148),
              (-.100+dx*3,.294+dx,.148)], .00054, coral)


def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    assert all(o.type == 'MESH' and o.data.polygons for o in bpy.context.scene.objects)
    bpy.ops.export_scene.gltf(filepath=str(OUT / name), export_format='GLB', export_yup=True,
                             export_animations=False, export_skins=False, export_morph=False)


if __name__ == '__main__':
    export('impletitura.glb', coiffure)
    export('clin-cu-fir.glb', slipcase)
