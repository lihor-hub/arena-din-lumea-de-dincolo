"""Modelele originale ale Strigoiului. Necesită bpy 4.5."""
from math import cos, exp, pi, sin, sqrt
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = .86
    return mat


def mesh(name, points, faces, mats, indices=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    for mat in mats:
        data.materials.append(mat)
    if indices is not None:
        for polygon, index in zip(data.polygons, indices):
            polygon.material_index = index
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    for polygon in data.polygons:
        polygon.use_smooth = True
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def grid(rows, cols):
    return [(v, v+1, v+cols+1, v+cols)
            for i in range(rows-1) for j in range(cols-1) for v in [i*cols+j]]


def cord(name, path, sizes, mat, sides=6):
    points = []
    for i, p in enumerate(path):
        tangent = (Vector(path[min(i+1, len(path)-1)]) - Vector(path[max(0, i-1)])).normalized()
        across = tangent.cross(Vector((0, 0, 1)))
        if across.length < .1:
            across = tangent.cross(Vector((0, 1, 0)))
        across.normalize()
        normal = tangent.cross(across)
        for j in range(sides):
            angle = 2*pi*j/sides
            points.append(Vector(p) + sizes[i]*(across*cos(angle) + normal*sin(angle)))
    faces = [(q+j, q+(j+1)%sides, q+sides+(j+1)%sides, q+sides+j)
             for q in range(0, len(points)-sides, sides) for j in range(sides)]
    faces += [tuple(reversed(range(sides))), tuple(range(len(points)-sides, len(points)))]
    mesh(name, points, faces, [mat])


def save(name):
    bpy.ops.export_scene.gltf(
        filepath=str(DEST / name), export_format="GLB",
        export_animations=False, export_yup=True
    )


def orient(p):
    # Unghiul local al feței canonice.
    x, y, z = p
    c, s = cos(.78), sin(.78)
    return (c*x+s*z, y, -s*x+c*z)


def mound(x, y, xc, yc, width, height):
    return exp(-((x-xc)/width)**2 - ((y-yc)/height)**2)


def make_face():
    skin = material("Obraz de ceară rece", (.44, .45, .405))
    temple = material("Tâmplă stinsă", (.30, .30, .29))
    jaw = material("Sub pomeți", (.36, .34, .32))
    crest = material("Piele întinsă peste os", (.49, .49, .444))
    lip = material("Margine umbrită", (.25, .20, .216))
    nostril = material("Umbră sub nas", (.10, .075, .081))
    root = material("Păr lăsat de umezeală", (.065, .061, .080))
    grey = material("Fire cenușii lipite", (.18, .16, .174))
    frame = [
        (-.158, .040, .080), (-.143, .075, .098), (-.117, .096, .112),
        (-.092, .106, .124), (-.055, .115, .129), (-.015, .124, .132),
        (.024, .128, .133), (.059, .122, .131), (.091, .113, .132),
        (.116, .100, .123), (.139, .083, .108), (.154, .045, .088),
    ]

    def section(y):
        for (lo, left, a), (hi, right, b) in zip(frame, frame[1:]):
            if y <= hi:
                t = (y-lo)/(hi-lo)
                return left+(right-left)*t, a+(b-a)*t
        return frame[-1][1:]

    def depth(x, y):
        width, centre = section(y)
        side = min(1., abs(x / width))
        z = centre - .052*side**2.15 + .006*mound(x,y,0,-.035,.051,.035)
        z += .022*mound(x,y,-.002,.048,.025,.060)
        z += .061*mound(x,y,-.005,-.009,.030,.037)
        z += .020*mound(x,y,-.020,-.020,.021,.015)
        z += .017*mound(x,y,.014,-.023,.020,.013)
        z -= .011*mound(x,y,-.005,-.033,.015,.013)
        z += .019*mound(x,y,.001,-.125,.058,.022)
        for s in (-1, 1):
            z += .033*mound(x,y,s*.081,-.005+(s==1)*.008,.032,.029)
            z -= .014*mound(x,y,s*.079,-.055,.028,.021)
            z += .024*mound(x,y,s*.050,.079+(s==1)*.010,.041,.016)
            z -= .018*mound(x,y,s*.052,.042,.044,.023)
        return z

    def eye(x, y):
        center = .041 + .12*(abs(x)-.051)
        return ((abs(x)-.053)/.037)**2 + ((y-center)/.021)**2

    def mouth(x, y):
        return (x/.069)**2 + ((y+.067)/.029)**2

    rows, cols = 83, 73
    points = []
    for i in range(rows):
        y = frame[0][0]+(frame[-1][0]-frame[0][0])*i/(rows-1)
        w, _ = section(y)
        for j in range(cols):
            x = w*(2*j/(cols-1)-1)
            points.append((x, y, depth(x,y)))

    faces, indices = [], []
    for face in grid(rows, cols):
        x, y, _ = (sum(points[k][i] for k in face)/4 for i in range(3))
        e, m = eye(x, y), mouth(x, y)
        if e < 1.06 or m < 1.0:
            continue
        faces.append(face)
        pale = any(mound(x,y,s*.080,-.008,.031,.023) > .43 for s in (-1,1))
        hollow = any(mound(x,y,s*.079,-.051,.023,.023) > .35 for s in (-1,1))
        if m < 1.34 and y < -.067:
            index = 4
        elif e < 1.7 or abs(x) > section(y)[0]*.85:
            index = 1
        elif hollow:
            index = 2
        else:
            index = 3 if pale else 0
        indices.append(index)
    mesh("Pomeți, orbite, nas și bărbie", list(map(orient, points)),
         faces, [skin, temple, jaw, crest, lip], indices)

    for s in (-1, 1):
        nose = [(s*.011-.004,-.027), (s*.022-.004,-.027), (s*.027-.004,-.029)]
        cord("Nară", [orient((x,y,depth(x,y)+.001)) for x,y in nose],
             [.001,.0035,.0006], nostril)
        crease = [(s*.085,-.027),(s*.074,-.039),(s*.073,-.049)]
        cord("Cută sub pomet", [orient((x,y,depth(x,y)+.0008)) for x,y in crease],
             [.0007,.0018,.0006], jaw)
        rng = Random(109+s)
        for i in range(7 if s == -1 else 4):
            t = rng.uniform(-.011,.011)
            y = .126+i*.007
            path = [
                (s*(.084+t),y,-.025-i*.004),
                (s*(.102+t),y-.017,.018-i*.004),
                (s*(.132+t),y-.048,.033-i*.006),
                (s*(.147+t),y-.093,.037-i*.006),
                (s*(.150+t),y-.139,.046-i*.006),
            ]
            cord("Șuviță la tâmplă", list(map(orient,path)),
                 [.0018,.004,.0065,.005,.0007], grey if i%4==0 else root, sides=8)
    save("chip.glb")


def ribbon(name, lines, mats, indices):
    """Fâșie cusută cu grosime și muchii continue."""
    cols = len(lines[0])
    points = [p for row in lines for p in row]
    faces = grid(len(lines), cols)
    bottom = [(x*.985, y-.004, z*.977) for x,y,z in points]
    n = len(points)
    bounds = (list(range(cols)) + list(range(2*cols-1,n,cols))
              + list(range(n-2,n-cols-1,-1)) + list(range(n-2*cols,0,-cols)))
    edges = [(k, bounds[(i+1)%len(bounds)], bounds[(i+1)%len(bounds)]+n, k+n)
             for i,k in enumerate(bounds)]
    other = [tuple(k+n for k in reversed(face)) for face in faces]
    mesh(name, points+bottom, faces+other+edges, mats,
         indices+[1]*(len(other)+len(edges)))


def make_collar():
    cloth = material("Pânză cenușie îndoită", (.21,.186,.235))
    reverse = material("Dosul gulerului", (.105,.089,.129))
    fold = material("Muchie frecată", (.31,.281,.304))
    soil = material("Pământ uscat în tiv", (.125,.097,.100))
    thread = material("Ață aspră", (.56,.49,.41))
    outlines = [
        [( .100,.446,.173),(.103,.459,.203),(.077,.481,.228),(.052,.487,.221),(.036,.493,.214)],
        [( .111,.498,.165),(.108,.523,.204),(.074,.548,.238),(.050,.555,.244),(.015,.550,.240)],
        [( .071,.546,.156),(.060,.591,.194),(.035,.616,.220),(.006,.633,.212),(-.029,.611,.197)],
        [(-.022,.565,.144),(-.039,.607,.176),(-.069,.634,.204),(-.101,.656,.189),(-.115,.616,.175)],
        [(-.102,.542,.114),(-.142,.572,.141),(-.163,.606,.163),(-.190,.616,.144),(-.190,.570,.136)],
        [(-.147,.474,.086),(-.181,.486,.109),(-.210,.501,.124),(-.214,.520,.109),(-.238,.490,.094)],
        [(-.174,.387,.100),(-.202,.376,.122),(-.231,.391,.130),(-.248,.400,.104),(-.258,.373,.097)],
        [(-.190,.318,.118),(-.207,.294,.133),(-.243,.308,.133),(-.261,.324,.119),(-.277,.341,.094)],
    ]
    outlines = [[(x,y,z+.031) for x,y,z in row] for row in outlines]
    n = len(outlines)-1
    ribbon("Guler întors, rupt spre spate", outlines, [cloth,reverse,fold,soil],
           [0,2,2,0]*(n-2) + [0,0,2,3,3,0,2,3])
    for column in (0, 4):
        path = [outlines[i][column] for i in range(len(outlines))]
        cord("Marginea răsucită", path, [.0045]*len(path), reverse)
    front = [
        [( .112,.496,.110),(.139,.482,.149),(.143,.454,.186),(.129,.441,.197)],
        [( .140,.462,.113),(.160,.442,.152),(.153,.420,.185),(.137,.405,.198)],
        [( .143,.421,.106),(.160,.407,.144),(.149,.381,.185),(.130,.366,.202)],
        [( .127,.374,.108),(.143,.364,.141),(.128,.339,.173),(.107,.325,.189)],
        [( .110,.350,.109),(.111,.327,.137),(.095,.305,.170),(.079,.295,.171)],
    ]
    ribbon("Rever ținut cu trei împunsături", front, [reverse,reverse,fold,soil],
           [0,2,2,0,0,2,0,0,2,3,0,2])
    for i in range(3):
        cord("Ață de prindere", [(.133-i*.006,.405-i*.026,.175),
                                 (.150-i*.007,.401-i*.026,.181),
                                 (.143-i*.008,.390-i*.025,.192)],
             [.002,.003,.0019], thread)
    rng = Random(39)
    for i in range(9):
        x,y,z = outlines[-1][i%5]
        trail = rng.uniform(.009,.042)
        p = x+rng.uniform(-.014,.011), y, z
        cord("Urzeală desfăcută", [p,(p[0]-.008,p[1]-trail*.64,p[2]+.002),
                                  (p[0]-.005,p[1]-trail,p[2]-.006)],
             [.002,.0017,.00045], fold if i%2 else reverse)
    save("guler.glb")


def capsule(x, z, a, b, ra, rb):
    dx, dz = b[0]-a[0], b[1]-a[1]
    t = min(1, max(0, ((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)))
    return sqrt((x-a[0]-t*dx)**2+(z-a[1]-t*dz)**2) - (ra+(rb-ra)*t)


def make_trace():
    dirt = material("Pământ de la margine", (.118,.087,.078))
    gravel = material("Pământ înghețat", (.218,.213,.206))
    surface = material("Brumă pe bulgări", (.49,.54,.56))
    frost = material("Brumă pe muchie", (.70,.77,.78))
    imprint = material("Pământ apăsat de palmă", (.074,.065,.067))
    digits = [
        ((-.097,.072),(-.220,-.003),.038,.029),
        ((-.084,-.057),(-.121,-.233),.028,.023),
        ((-.018,-.083),(-.025,-.278),.029,.025),
        (( .046,-.074),( .072,-.238),.026,.022),
        (( .092,-.041),( .159,-.173),.023,.018),
    ]
    rng = Random(22)
    sectors, rings = 100, 54
    points, tints = [], []
    for i in range(rings):
        t = i/(rings-1)
        for j in range(sectors):
            angle = 2*pi*j/sectors
            edge = 1+.08*sin(4*angle+.72)+.041*sin(9*angle)+.023*sin(17*angle+.7)
            x, z = .45*t*edge*cos(angle), .39*t*edge*sin(angle)
            grain = rng.random()
            y = (.095*(1-t**3)-.030 + x*.02 + z*.035
                 + .010*sin(x*40+z*28)*cos(z*61-x*7)*min(1,t*3))
            palm = (sqrt((x/.120)**2+((z-.018)/.124)**2)-1)*.105
            d = min(palm, *(capsule(x,z,*digit) for digit in digits))
            indent = max(0, min(1, .5-d/.021))
            y += grain*.006 - .029*indent
            if d < -.008:
                tint = 4
            elif d < .012:
                tint = 3
            elif t < .77 + .06*sin(5*angle):
                tint = 2 if grain > .14 else 1
            else:
                tint = 1 if grain > t else 0
            points.append((x, y, z))
            tints.append(tint)
    welded = [points[0], *points[sectors:]]
    faces, indices = [], []
    for i in range(1,rings):
        for j in range(sectors):
            k = (j+1)%sectors
            a = 1+(i-1)*sectors
            prev = a-sectors
            faces.append((0,a+k,a+j) if i==1 else (prev+j,prev+k,a+k,a+j))
            indices.append(tints[i*sectors+j])
    mesh("Brumă ruptă în jurul palmei", welded, faces,
         [dirt,gravel,surface,frost,imprint], indices)
    save("palma.glb")


if __name__ == "__main__":
    for model in (make_face, make_collar, make_trace):
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        model()
