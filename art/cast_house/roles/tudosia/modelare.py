"""Sursă de modelare originală. Rulează cu Python + bpy (Blender 4.5)."""
from math import cos, sin, pi, acos
from pathlib import Path
import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parent


def coord(p):
    x, y, z = p
    return x, -z, y


def mat(name, hex_, rough=.86):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    srgb = [int(hex_[i:i+2],16)/255 for i in (0,2,4)]
    rgba = [v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in srgb]+[1]
    m.diffuse_color = rgba
    node = m.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value = rgba
    node.inputs['Roughness'].default_value = rough
    return m


def mesh(name, pts, faces, material):
    data = bpy.data.meshes.new(name)
    data.from_pydata([coord(p) for p in pts], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    for face in data.polygons:
        face.use_smooth = True
    return obj


def cloth(name, f, cols, rows, material, thickness=.002):
    pts = [f(c/cols, r/rows) for r in range(rows+1) for c in range(cols+1)]
    faces = []
    for r in range(rows):
        for c in range(cols):
            i = r*(cols+1)+c
            faces.append((i,i+cols+1,i+cols+2,i+1))
    obj = mesh(name, pts, faces, material)
    edge = obj.modifiers.new('Dosul pânzei', 'SOLIDIFY')
    edge.thickness = thickness
    return obj


def tube(name, pts, radius, material, sides=6):
    pts = [Vector(p) for p in pts]
    verts=[]
    faces=[]
    for i, p in enumerate(pts):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        ref=Vector((0,0,1)) if abs(t.z)<.94 else Vector((0,1,0))
        n=t.cross(ref).normalized()
        b=t.cross(n)
        size=radius(i/(len(pts)-1)) if callable(radius) else radius
        for k in range(sides):
            angle=k*2*pi/sides
            verts.append(p+size*(cos(angle)*n+sin(angle)*b))
        if i:
            j=(i-1)*sides
            faces.extend((j+k,j+(k+1)%sides,j+sides+(k+1)%sides,j+sides+k) for k in range(sides))
    faces.extend((tuple(reversed(range(sides))),tuple(range(len(verts)-sides,len(verts)))))
    return mesh(name,verts,faces,material)


def lerp_rows(rows, at):
    for (x,a),(y,b) in zip(rows,rows[1:]):
        if at <= y:
            return a+(b-a)*max(0,(at-x)/(y-x))
    return rows[-1][1]


def basma():
    wool = mat('Pânză de basma, prună stinsă', '705462')
    border = mat('Margine întoarsă, prună', '604751')
    hem = mat('Băteală în margine', '987682')
    hair = mat('Șuvițe umbrite', '47362c', .78)
    grey = mat('Șuvițe cărunte', '776052', .79)
    edge_y = [(0,.195),(.46,.192),(.77,.190),(1.14,.181),(1.56,.150),(1.93,.085),(2.18,.042),(pi,.055)]

    def cap(s, v):
        t = 2*pi*(s-.5)
        end = lerp_rows(edge_y, abs(t)) + .008*sin(t)
        a = .006+(acos((end-.127)/.183)-.006)*v
        r = sin(a)
        fold = (.007*cos(9*t+3.4*v)+.003*cos(5*t-4*v))*r*r*(.35+.65*abs(sin(t*.76)))
        # Buză rulată la frunte, peste bordura veche; volumul se strânge spre ceafă.
        turn = max(0,cos(t))**3 * (.033*r**2.5-.011*v**13)
        return (.010*sin(a*.8)+(.174+fold)*r*sin(t),
                .127+.183*cos(a)+.005*sin(t*3)*r*r,
                -.012+(.183+fold)*r*cos(t)+turn)

    cloth('Corp de basma cu cute trase la ceafă',cap,72,32,wool)
    cloth('Tiv dublat al basmalei', lambda u,v: (lambda x,y,z: (x*1.016,y,z*1.016))(*cap(u,.935+.066*v)),72,4,border)
    tube('Margine rulat-cusută',[(x*1.020,y,z*1.020) for x,y,z in (cap(u/96,.995) for u in range(97))],.0018,hem)
    for i in range(5):
        s=.23+.019*i
        pts=[cap(s+.019*sin(v*pi),v) for v in (.73,.79,.87,.94)]
        tube('Fir tras spre nod',[(x*1.020,y,z*1.020) for x,y,z in pts],.00105,border)
    for sign in (-1, 1):
        for j in range(6):
            # Șuvițele pornesc de sub margine; nu traversează sprânceana.
            xs=(.072+j*.006,.096+j*.004,.116+j*.002)
            pts=[(sign*xs[0],.191+j*.001,.117-j*.003),
                 (sign*xs[1],.172+j*.002,.113-j*.005),
                 (sign*xs[2],.142+j*.004,.076-j*.004)]
            tube('Tâmplă pieptănată',pts, lambda u: .0008+.0037*sin(pi*(.19+.78*u)),grey if j in (1,4) else hair)


def petec():
    cloth_mat=mat('Petec din pânză deasă', '9c9585')
    edge=mat('Margine întoarsă a petecului', '827868')
    dart=mat('Fir întors peste ruptură', 'd7c7a6')
    dark=mat('Umbra rupturii', '635b51')

    def patch(u,v):
        t = (u-.5)*(1.19+.44*sin(pi*v))-.083
        y = -.096-.133*v+.008*(u-.5)+.004*sin(3*pi*u+v)
        r = lerp_rows([(0,.112),(.29,.118),(.65,.108),(1,.093)],v)
        return (.099*sin(t)+.010*v,y,r*cos(t)+.0018*cos(4*pi*u+2*v))

    def lifted(u,v,d):
        x,y,z=patch(u,v)
        return x,y,z+d

    cloth('Petec de antebraț tivit, croit pe diagonală',patch,17,14,cloth_mat)
    for key in (0,1):
        tube('Întoarcerea tivului', [lifted(key,i/24,.0008) for i in range(25)],.0025,edge)
        tube('Întoarcerea tivului', [lifted(i/24,key,.0008) for i in range(25)],.0025,edge)
    tube('Ruptură sub fir', [lifted(.52+.06*sin(i/20*10), .14+.72*i/20,.0014) for i in range(21)], .00165, dark)
    for i in range(6):
        v=.196+i*.119
        x=.50+.05*sin(10*v)
        tube('Punct oblic de cârpire', [lifted(x-.16,v-.026,.001),lifted(x,v,.0045),lifted(x+.16,v+.018,.001)],.0018,dart)
    for i in range(1,10):
        for u in (.08,.92):
            tube('Cusătură mică de margine',[lifted(u,i*.097,.0017),lifted(u,i*.097+.027,.0017)],.0009,dart)


def sort():
    wool=mat('Șorț de lucru din lână, fumuriu', '55545f')
    binding=mat('Tiv îndoit', '464750')
    stripe=mat('Dungă țesută cu fir liliachiu', '827483')
    stripe2=mat('Urzeală sură', 'b0a397')

    def drape(u,v):
        # Panou drept adunat în baiere; cutele sub brâu se deschid către poale.
        t=(u-.5)*(1.09+.63*v)+.018*sin(v*pi)
        rx=lerp_rows([(0,.161),(.26,.205),(.57,.249),(.8,.275),(1,.290)],v)
        rz=lerp_rows([(0,.165),(.26,.198),(.57,.244),(.8,.270),(1,.280)],v)
        f=.0045*cos(8*pi*u+2*v)+.0032*cos(5*pi*u-2.7*v)
        y=.027-.685*v+.014*v*(u-.44)+.008*v**4*cos(4*pi*u)
        return (rx*sin(t)+.010*v, y, (rz+f)*cos(t)+.008+.012*v)

    def offset(u,v,z):
        x,y,d = drape(u,v)
        return x,y,d+z

    cloth('Panou cu falduri și poală ușor neregulată',drape,32,28,wool)
    for a,b,material in ((.965,1,binding),(.911,.929,stripe),(.899,.903,stripe2),(.937,.94,stripe2)):
        cloth('Bandă orizontală la poală',lambda u,v: offset(u,a+(b-a)*v,.003),32,2,material,.001)
    for side in (0,1):
        for a,b,material in ((.0,.029,binding),(.041,.045,stripe)):
            cloth('Lizieră verticală',lambda u,v: offset(side+(1-2*side)*(a+(b-a)*u),v,.0034),2,28,material,.001)


def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    # Un singur nod de randare pentru fiecare articulație.
    objects = list(bpy.context.scene.objects)
    for obj in objects:
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    assert len(obj.data.polygons) > 40 and all(v.co.length < 1 for v in obj.data.vertices)
    bpy.ops.export_scene.gltf(filepath=str(DEST / (name+'.glb')), export_format='GLB', export_yup=True)


if __name__ == '__main__':
    for name in ('basma','petec','sort'):
        export(name, globals()[name])
