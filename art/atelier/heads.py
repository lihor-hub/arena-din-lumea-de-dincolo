"""Sculpt the Folk heads in Blender 4.5.3, authored in Godot (+Z front).

Raised orbital and cheek planes follow the skull, canthi join the two lids,
and the lower face flexes around a condyle behind each cheek. A shared
section topology takes the individual cast proportions, grooming, and age.
See OpenStax 7.2 (The Skull), Amsterdam UMC (Anatomy of the Orbit), and
PMC8438644 (The Facial Aging Process From the "Inside Out").
"""

import argparse
from math import asin, atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
import bmesh

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).with_suffix('')))
from presets import PROFILES
from child_source import DEFAULT_CACHE, Source
from children import ROLES as CHILD_ROLES, SURFACES as CHILD_SURFACES, export_child

OUTPUT = Path(__file__).resolve().parents[2] / 'godot/art/atelier/heads'
TARGETS = ('Jaw','Blink','Gaze','LookUp','Brow','Round')
COLORS = {'Skin':(.82,0.24), 'Lips':(.72,.26), 'Interior':(.77,.21),
          'Iris':(.52,.28), 'Hair':(.89,.18), 'Cloth':(.93,.15)}


def mix(a, b, t):
    return a+(b-a)*t


def clamp(t, a=0, b=1):
    return min(b,max(a,t))


def smooth(a,b,t):
    t=clamp((t-a)/(b-a))
    return t*t*(3-2*t)


def g(x, width):
    return exp(-(x/width)**2)


def smooth_profile(table, y):
    if y <= table[0][0]: return table[0][1:]
    if y >= table[-1][0]: return table[-1][1:]
    i=next(i for i in range(len(table)-1) if table[i+1][0]>=y)
    a,b=table[i:i+2]
    p,q=table[max(i-1,0)],table[min(i+2,len(table)-1)]
    h=b[0]-a[0]
    t=(y-a[0])/h
    return tuple(mix(u,v,t*t*(3-2*t)) + t*(1-t)*h*((1-t)*(v-w)/(b[0]-p[0])
                 -t*(j-u)/(q[0]-a[0])) for w,u,v,j in zip(p[1:],a[1:],b[1:],q[1:]))


class Mesh:
    def __init__(self):
        self.vertices=[]
        self.tint=[]
        self.faces=[]
        self.slots=[]
        self.targets={}

    def vertex(self, p, color=(1,1,1), changes=None):
        k=len(self.vertices)
        self.vertices.append(p)
        self.tint.append(tuple(clamp(v) for v in color)+(1,))
        for key,value in (changes or {}).items():
            self.targets.setdefault(key,{})[k]=value
        return k

    def face(self, ids, material):
        self.faces.append(tuple(ids))
        self.slots.append(material)

    def join(self,a,b,material,closed=True):
        for i in range(len(a) if closed else len(a)-1):
            j=(i+1)%len(a)
            self.face((a[i],a[j],b[j],b[i]),material)

    def strip(self,count,rows,point,slot,closed=False):
        loops=[]
        for j in range(rows+1):
            v=j/rows
            loops.append([self.vertex(*point(i/count,v))
                          for i in range(count if closed else count+1)])
        for a,b in zip(loops,loops[1:]):
            self.join(a,b,slot,closed)

    def make(self,name,materials):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([(x,-z,y) for x,y,z in self.vertices],[],self.faces)
        editable=bmesh.new()
        editable.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(editable,faces=list(editable.faces))
        editable.to_mesh(mesh)
        editable.free()
        slots=list(dict.fromkeys(self.slots))
        for key in slots: mesh.materials.append(materials[key])
        tint=mesh.color_attributes.new(name='Glaze',type='BYTE_COLOR',domain='POINT')
        for d,c in zip(tint.data,self.tint,strict=True): d.color=c
        # Importers may calculate tangents for morphs. Dominant-plane UVs carry no texture.
        uv=mesh.uv_layers.new(name='Surface') if self.targets else None
        for p,key in zip(mesh.polygons,self.slots,strict=True):
            p.material_index=slots.index(key)
            p.use_smooth=True
            if uv:
                drop=max(range(3),key=lambda j: abs(p.normal[j]))
                u,v=[k for k in range(3) if k!=drop]
                for i in p.loop_indices:
                    co=mesh.vertices[mesh.loops[i].vertex_index].co
                    uv.uv[i].vector=(co[u],co[v])
        obj=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        if self.targets:
            obj.shape_key_add(name='Basis')
            for target in TARGETS:
                if target not in self.targets: continue
                key=obj.shape_key_add(name=target)
                if target in ('Gaze','LookUp','Brow','Round'): key.slider_min=-1
                for i,(x,y,z) in self.targets[target].items():
                    key.data[i].co=(x,-z,y)
        return obj


def material(name):
    roughness,specular=(COLORS | CHILD_SURFACES)[name]
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(1,1,1,1)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(1,1,1,1)
    shader.inputs['Roughness'].default_value=roughness
    shader.inputs['Specular IOR Level'].default_value=specular
    return mat


# Chin, mandibular angle, cheek, frontalis, temple and domed calvarium.
PROFILE=[
    (-.048,.025,.057,-.035),(-.038,.052,.084,-.046),(-.017,.074,.100,-.062),
    (.008,.095,.102,-.080),(.040,.101,.099,-.101),(.070,.108,.101,-.115),
    (.104,.113,.108,-.122),(.135,.112,.103,-.126),(.166,.111,.111,-.125),
    (.196,.112,.115,-.120),(.221,.103,.105,-.112),(.246,.078,.081,-.089),
    (.270,.037,.039,-.055),(.278,.010,.011,-.030),
]


class Sculpt:
    def __init__(self,role):
        self.role=role
        self.width,self.length,self.jaw,self.cheek,self.nose,self.age,self.tilt,self.sweep,self.lip,self.eye=PROFILES[role]
        self.cx=.043*self.width
        self.cy=.130*self.length
        self.female=role in {'marioara','ilinca','shrine','dance','hamlet','mill','sheep','abbey'}
        self.young=role in {'child','marioara','mihai','bells_sanziana','ionut'}
        self.jaw_rise=.059 if self.young else .151*max(0,self.age-.40)
        self.mouth=self.level(.035)

    def level(self,y):
        return (y+self.jaw_rise*max(0,.060-y))*self.length

    def point(self,y,theta):
        width,front,back=smooth_profile(PROFILE,y)
        width*=self.width*mix(self.jaw,1,smooth(.025,.107,y))
        # Juveniles retain a fuller frontal vault and a softer angle behind the chin.
        if self.young: width*=1+.035*g(y-.211,.059)
        x=width*sin(theta)
        c=cos(theta)
        y=self.level(y)
        mid=(front+back)*.5
        z=mid+(front-mid)*(abs(c)**(.68 if c>=0 else .87))*(1 if c>=0 else -1)
        if c>=0:
            z=self.depth(x,y,z)
        return x,y,z

    def front(self,x,y):
        raw=y/self.length
        if raw<.060:
            raw=(raw-.060*self.jaw_rise)/(1-self.jaw_rise)
        width=smooth_profile(PROFILE,raw)[0]*self.width*mix(self.jaw,1,smooth(.025,.107,raw))
        if self.young: width*=1+.035*g(raw-.211,.059)
        return self.point(raw,asin(clamp(x/width,-.999,.999)))[2]

    def depth(self,x,y,z):
        u=abs(x)
        l=self.length
        a=self.age
        # Zygomatic plane, recessed orbital shelf, tear trough and temporal hollow.
        z+= .020*self.cheek*g(u-.071*self.width,.035)*g(y-.099*l,.027)
        z+= .014*(1-.28*self.female)*g(u-.049*self.width,.053)*g(y-.160*l,.018)
        z-= .012*g(u-self.cx,.027)*g(y-self.cy,.027)
        z-= .012*a*g(u-.053*self.width,.036)*g(y-.108*l,.015)
        z-= .012*a*g(u-.087*self.width,.031)*g(y-.061*l,.028)
        # One skin surface structures the bridge, tip, lower alae and philtrum.
        nose_axis=.003*self.sweep*g(y-.089*l,.065)
        bridge=.025*g(y-.132*l,.037)+.035*g(y-(.091-.009*a)*l,.0185)
        z+= self.nose*bridge*g(x-nose_axis,.018+.007*g(y-.087*l,.022))
        z+= .019*self.nose*g(u-.019*self.nose,.010)*g(y-.076*l,.012)
        z-= .009*g(u-.018*self.nose,.007)*g(y-.066*l,.005)
        z+= .010*g(x,.050)*g(y-.054*l,.028)-.0026*g(x,.007)*g(y-.061*l,.015)
        z+= .011*g(x,.044)*g(y-.002*l,.018)
        nasolabial=.025+.49*(.074*l-y)
        z-= .0046*(.31+a)*g(u-nasolabial,.0058)*g(y-.050*l,.020)
        return z

    def skin(self,p):
        x,y,z=p
        u=abs(x)
        l=self.length
        mm=.009*sin(391*x+128*y)*sin(337*y-71*z)
        cheek=g(u-.077*self.width,.033)*g(y-.103*l,.026)
        shade=(.075+.05*self.age)*g(u-self.cx,.034)*g(y-.113*l,.016)
        alar=g(u-.017*self.nose,.006)*g(y-.066*l,.0042)
        line=self.age*g(u-(.034+.55*(.058*l-y)),.0045)*g(y-.047*l,.022)
        fold=(max(0,cos((y-.109*l+.0018*cos(u*63))*780))**3
              *g(y-.108*l,.011)*g(u-.066*self.width,.035))*self.age
        freckles=0.0
        if self.role in {'luca','marioara','mihai','shrine','sheep','child'}:
            freckles=.13*max(0,sin(x*560+y*198)*cos(y*407-x*246))**7*cheek
        side=.10*(1-smooth(-.04,.080,z))
        return (.96+.025*cheek-shade-.25*alar-.10*line-.03*fold-freckles-side+mm,
                .98-.079*cheek-shade-.35*alar-.14*line-.05*fold-freckles-side+mm,
                .97-.074*cheek-shade-.32*alar-.13*line-.04*fold-freckles-side+mm)

    def jaw_point(self,p,weight=None):
        x,y,z=p
        if weight is None:
            weight=1-smooth(.002*self.length,.057*self.length,y)
        py,pz=.111*self.length,-.032
        angle=.151*weight
        yy,zz=y-py,z-pz
        return x,py+yy*cos(angle)-zz*sin(angle),pz+yy*sin(angle)+zz*cos(angle)

    def build(self):
        mesh=Mesh()
        count=56
        cuts=[.016,.063,.106,.166]
        levels=sorted({-.048+.326*i/43 for i in range(44)}|set(cuts))
        m0,m1,e0,e1=[levels.index(y) for y in cuts]
        gaps=[(m0,m1,-7,7),(e0,e1,2,8),(e0,e1,-8,-2)]
        rings={}
        for j,y in enumerate(levels):
            for i in range(-count//2,count//2):
                if any(a<j<b and c<i<d for a,b,c,d in gaps): continue
                p=self.point(y,tau*i/count)
                changes={}
                if y<.057: changes['Jaw']=self.jaw_point(p)
                rings[j,i]=mesh.vertex(p,self.skin(p),changes)
        for j in range(len(levels)-1):
            for i in range(-count//2,count//2):
                if any(a<=j<b and c<=i<d for a,b,c,d in gaps): continue
                k=(i+1+count//2)%count-count//2
                mesh.face((rings[j,i],rings[j,k],rings[j+1,k],rings[j+1,i]),'Skin')
        mesh.face([rings[0,i] for i in range(-count//2,count//2)],'Skin')
        mesh.face([rings[len(levels)-1,i] for i in range(count//2-1,-count//2-1,-1)],'Skin')
        for a,b,c,d in gaps:
            perimeter=([(a,i) for i in range(c,d)]+[(j,d) for j in range(a,b)]
                       +[(b,i) for i in range(d,c,-1)]+[(j,c) for j in range(b,a,-1)])
            indices=[rings[p] for p in perimeter]
            if a==m0: self.sculpt_lips(mesh,indices)
            else: self.sculpt_eye(mesh,indices,1 if c>0 else -1)
        for side in (-1,1):
            self.ear(mesh,side)
            self.brow(mesh,side)
        return mesh

    def sculpt_eye(self,m,perimeter,side):
        cx,cy=side*self.cx,self.cy
        half=.0220*self.width
        outer_depth=self.front(cx,cy)+.005
        frame=[m.vertices[i] for i in perimeter]
        angles=[atan2((y-cy)/.035,(x-cx)/.032) for x,y,z in frame]

        def line(x):
            return cy+(x-cx)*side*(.10+self.tilt*.27)

        def cornea(x,y):
            u,v=(x-cx)/.028,(y-cy)/.022
            return outer_depth-.014 + .010*sqrt(max(.08,1-u*u-v*v))-.22*(abs(x)-self.cx)

        def edge(t):
            c,s=cos(t),sin(t)
            x=cx+half*c
            y=line(x)+self.eye*(.0079 if s>0 else .0063)*s*(.87+.13*abs(s))
            return x,y,cornea(x,y)

        def corner(p, amount, pupil=0, look=0, paint=(1,1,1)):
            x,y,z=p
            close=line(x)-.0018
            target={'Blink':(x,mix(y,close,amount),z-.0036*pupil)}
            if pupil:
                for name,xx,yy in [('Gaze',x+.0029*pupil,y),('LookUp',x,y+.0028*look)]:
                    target[name]=(xx,yy,z+cornea(xx,yy)-cornea(x,y))
            return m.vertex(p,paint,target)

        previous=perimeter
        for t,bulge,closing in [(.36,.0006,.18),(.66,.0035,.43),(.87,.0022,.74),(1,0,.993)]:
            row=[]
            for p,k in zip(frame,angles):
                endpoint=edge(k)
                x,y,z=(mix(a,b,t) for a,b in zip(p,endpoint))
                z=mix(self.front(x,y),z,t)+bulge
                shade=(.84 if sin(k)>0 else .94) if t>=.87 else 1.0
                paint=tuple(v*shade for v in self.skin((x,y,z)))
                row.append(corner((x,y,z),closing,paint=paint))
            m.join(previous,row,'Skin')
            previous=row

        iris_y=cy+.0006
        for fraction,radius,slot in [(.47,.0093,'Interior'),(1,.0093,'Interior'),
                                    (1,.0081,'Iris'),(1,.0060,'Iris'),(1,.00365,'Iris')]:
            row=[]
            for t in angles:
                x=cx+radius*cos(t)
                y=iris_y+radius*.57*sin(t)
                if fraction<1:
                    a,b,_=edge(t)
                    x,y=mix(a,x,fraction),mix(b,y,fraction)
                color=(.52,.46,.40) if slot=='Interior' else tuple(
                    c*(.70+.22*cos(t*13)**2 + (0.04 if radius<.007 else 0))
                    for c in (1,.88,.77))
                row.append(corner((x,y,cornea(x,y)+.0005),.998,fraction,fraction,color))
            m.join(previous,row,slot)
            previous=row
        pupil=[]
        for t in angles:
            x,y=cx+.00362*cos(t),iris_y+.00207*sin(t)
            pupil.append(corner((x,y,cornea(x,y)+.00062),.999,1,1,(.015,.009,.012)))
        m.join(previous,pupil,'Interior')
        k=corner((cx,iris_y,cornea(cx,iris_y)+.00064),.999,1,1,(.011,.008,.01))
        for i in range(len(pupil)): m.face((pupil[i],pupil[(i+1)%len(pupil)],k),'Interior')
        # A tiny diffuse catchlight on the corneal surface.
        fleck=[]
        for dx,dy in [(-.0027,.0024),(-.0014,.0036),(-.0001,.0026),(-.0013,.0015)]:
            x,y=cx+dx,iris_y+dy
            fleck.append(corner((x,y,cornea(x,y)+.00100),.999,1,1,(.96,.89,.76)))
        m.face(fleck,'Interior')

    def sculpt_lips(self,m,perimeter):
        cy=self.mouth
        half=.031*self.lip
        frame=[m.vertices[i] for i in perimeter]
        angles=[atan2((y-cy)/.025,x/.059) for x,y,_ in frame]
        smile=.0029 if self.role in {'marioara','ilinca','luca','shrine','mill'} else -.0021*self.age
        asymmetry=.0022 if self.role=='mihai' else 0

        def edge(t):
            x=half*cos(t)
            y=cy+smile*(x/half)**2 + asymmetry*x/half + .0013*sin(t)
            y+=.0010*g(x,.009)-.0012*g(abs(x)-.009,.006)
            return x,y,self.front(x,y)+.001

        previous=perimeter
        for step,bulge in [(.48,.0011),(.72,.0030),(.87,.0041),(1,.0013)]:
            row=[]
            for p,t in zip(frame,angles):
                e=edge(t)
                x,y,z=(mix(a,b,step) for a,b in zip(p,e))
                z=mix(self.front(x,y),z,step)+bulge*abs(sin(t))**.61
                flex=1-smooth(cy-.021,cy+.013,y)
                if sin(t)<0: flex=mix(flex,.93*abs(sin(t))**.56+.04,step)
                else: flex*=1-step*.90
                changes={'Jaw':self.jaw_point((x,y,z),flex),
                         'Round':(x*(1-.18*step),y+(cy-y)*.09*step,z+.0028*step*abs(sin(t)))}
                shade=(.82+.13*abs(sin(t)),.68+.17*abs(sin(t)),.66+.15*abs(sin(t)))
                row.append(m.vertex((x,y,z),self.skin((x,y,z)) if step<.72 else shade,changes))
            m.join(previous,row,'Skin' if step<.87 else 'Lips')
            previous=row
        wall=[]
        for t in angles:
            x,y,z=edge(t)
            p=(x*.89,y-.001,z-.014)
            wall.append(m.vertex(p,(.052,.014,.017),
                                 {'Jaw':self.jaw_point(p,.10+.64*max(0,-sin(t))),
                                  'Round':(p[0]*.86,p[1],p[2])}))
        m.join(previous,wall,'Interior')
        m.face(wall[::-1],'Interior')
        # Enamel is seated behind the closed lips and revealed by the lower jaw.
        height=.0082
        for i in range(12):
            u=-1+i/6
            v=-1+(i+1)/6
            face=[]
            for s,k in [(u,0),(v,0),(v,1),(u,1)]:
                x=s*half*.72
                y=cy+.009-height*k
                z=self.front(x,cy)-.008-.003*s*s
                color=.60-.10*k-.05*abs(s)
                face.append(m.vertex((x,y,z),(color,color*.87,color*.72),
                                     {'Round':(x*.94,y,z+.0017)}))
            m.face(face,'Interior')

    def ear(self,m,side):
        width=.109*self.width
        center=.103*self.length
        rings=[]
        # Base attachment, helix, antihelix and lobe; the bowl turns into the ear canal.
        for r,depth,level in [(1,.003,.00),(1,.011,.006),(.77,.024,.009),
                              (.54,.020,.006),(.30,.007,.002)]:
            row=[]
            for i in range(22):
                t=i*tau/22
                outer=sin(t)
                v=(width+.011+.014*cos(t)*r+.005*outer*r)*side
                y=center+.035*outer*r+level
                z=.011+depth+.014*cos(t)*r+.009*outer*r
                shade=.49+.46*r
                pitch=.87 if outer<-.30 else 1.0
                row.append(m.vertex((v,y,z),(shade,shade*.82*pitch,shade*.77*pitch)))
            rings.append(row)
        for a,b in zip(rings,rings[1:]): m.join(a,b,'Skin')
        m.face(rings[0],'Skin')
        m.face(rings[-1][::-1],'Skin')

    def brow(self,m,side):
        def sculpt(u,v):
            x=side*(.022+self.width*.059*u)
            arch=(.0048+.0031*self.female)*sin(pi*u)
            center=self.cy+.025+arch-.007*u+self.tilt*.018*u+side*self.sweep*.002
            half=.0004+(.0027+.0020*self.age)*sin(pi*u)**.7
            y=center+(2*v-1)*half
            z=self.front(x,y)+.0011+.0017*sin(pi*v)*sin(pi*u)
            tone=.62+.18*cos(u*96+v*3)**2
            yy=y+(.004+.003*(1-u))
            return (x,y,z),(tone,tone*.94,tone*.90),{'Brow':(x,yy,self.front(x,yy)+z-self.front(x,y))}
        m.strip(18,4,sculpt,'Hair')

    def hair(self,tucked=False):
        m=Mesh()
        cropped=self.role=='mihai'
        def point(u,v):
            t=(u-.5)*tau
            f=max(0,cos(t))
            bangs=.013*g(t-self.sweep,.47) if self.young else .009*g(t-self.sweep,.38)
            roof=.207-.008*self.female+.009*self.age
            if self.role=='forge': roof+=.017*g(t,.92)
            if self.role=='ilinca': roof-=.009*g(t,.98)
            part=.008*g(t-self.sweep-.43,.31) if self.role in {'marioara','ilinca','luca'} else 0
            start=mix(.040-.026*self.female,roof,f**.60)-bangs+part+.007*sin(3*t+self.sweep*7)*f
            if cropped:
                # Cropped temples and three uneven locks combed across the forehead.
                fringe=.029*g(t+.23,.30)+.021*g(t+.60,.24)+.013*g(t+.97,.23)
                start=mix(.075, .224, f**.51)-fringe+.008*cos(t*13)*f*f
            y=mix(start,.280,v)
            a=t+(.11+self.sweep*.15)*sin(v*pi)
            if cropped: a-=.30*sin(pi*v)*f
            x,y,z=self.point(y,a)
            groove=(.5+.5*cos(t*28+6*v+sin(t*3)))**2
            curl=.004*cos(t*15-8*v)+.002*groove
            bulk=mix(.014,.007,smooth(.74,1,v))+curl
            if self.role=='forge': bulk+=.009*cos(t*3)**2*sin(v*pi)
            if self.role=='luca': y+=.016*g(t-.23,.88)*sin(v*pi)
            if cropped:
                bulk+=.006*g(t+.31,.52)*sin(pi*v)-.006*g(abs(t)-1.4,.51)*(1-v)
                y+=.018*g(t+.34,.52)*g(v-.59,.29)
            thickness=.69+.19*groove+.08*cos(t*7-4*v)
            x+=sin(a)*bulk
            y+=.009*sin(pi*v)
            z+=cos(a)*bulk
            if tucked:
                fit=smooth(.188,.236,y)
                x*=1-.14*fit
                z*=1-.18*fit
                y=mix(y,.211+(y-.211)*.09,fit)
            return (x,y,z),(thickness,thickness*.91,thickness*.83)
        m.strip(52,16,point,'Hair',True)
        return m

    def braid(self):
        m=Mesh()
        for side in (-1,1):
            def point(u,v):
                a=tau*u
                rad=.018*(1-.67*v)*(1+.18*sin(3*a+17*v))
                x=side*(.108*self.width+.016*v+.024*v*v)+rad*sin(a)
                y=.138-.277*v+.010*cos(v*5)
                z=-.021+.113*v+rad*cos(a)
                tone=.67+.26*cos(a*3+17*v)**2
                return (x,y,z),(tone,tone*.91,tone*.83)
            m.strip(12,21,point,'Hair',True)
        return m

    def cloth(self,long):
        m=Mesh()
        def point(u,v):
            theta=mix(.81,tau-.81,u)
            edge=abs(2*u-1)**8
            low=(-.249 if long else -.101)+.07*edge
            high=.194+.036*sin(pi*u)
            y=mix(low,high,v)
            radius=mix(.159+(.030 if long else 0),.130,v)+.005*sin(u*49)*(1-v)
            fold=.72+.18*cos(u*49)**2+.08*g(v-.06,.045)
            return (radius*sin(theta),y,radius*cos(theta)-.014),(fold,fold*.95,fold*.91)
        m.strip(36,12,point,'Cloth')

        def crown(u,v):
            theta=(u-.5)*tau
            start=.183+.027*max(0,cos(theta))-.013*abs(sin(theta))
            y=mix(start,.280,v)
            x,y,z=self.point(y,theta)
            lift=.008+.0024*cos(theta*12-3*v)
            fold=.85+.08*cos(theta*12-3*v)+.06*g(v-.04,.035)
            return (x+lift*sin(theta),y+.008*sin(pi*v),
                    z+lift*cos(theta)),(fold,fold*.94,fold*.86)
        m.strip(40,12,crown,'Cloth',True)
        return m

    def beard(self,mode):
        m=Mesh()
        lower=mode not in {'mustache'}
        long=mode=='long'
        full=mode in {'full','long'}
        if lower:
            def point(u,v):
                t=(u-.5)*(3.53 if full else 1.47)
                t+=.047*sin(pi*v)*cos(u*20)
                brow=self.mouth-.020+.060*smooth(.28,1.58,abs(t)) if full else self.mouth-.016
                bottom=(-.128 if long else -.064 if full else -.061)+.034*smooth(.28,1.73,abs(t))
                y=mix(brow,bottom,v)+.0010*sin(24*t+6*v)
                x,_,z=self.point(max(-.034,y/self.length),t)
                taper=mix(1,.45 if long else .65,smooth(.64,1,v))
                volume=(.005+.016*sin(pi*v))*(.77+.23*sin(t*24+5*v)**2)
                if y<-.036: z+=.032*(-.036-y)/.10
                p=(x*taper+sin(t)*volume,y,z+cos(t)*volume)
                shade=.59+.29*cos(t*21+v*7)**2
                return p,(shade,shade*.91,shade*.82),{'Jaw':self.jaw_point(p,.89)}
            m.strip(40 if full else 28,13,point,'Hair')
        if mode!='goatee' or self.role in {'costea','market','spring','bells_nefartat'}:
            for side in (-1,1):
                def point(u,v):
                    x=side*(.002+u*(.038 if full else .035))
                    center=self.mouth+.018-.011*u+.0035*sin(pi*u)
                    y=center+(2*v-1)*(.0015+.0055*sin(pi*u)**.65)
                    z=self.front(x,y)+.0036+.0047*sin(pi*u)*sin(pi*v)
                    shade=.61+.23*cos(u*20+v*9)**2
                    p=(x,y,z)
                    return p,(shade,shade*.93,shade*.86),{'Jaw':self.jaw_point(p,.06*u)}
                m.strip(17,4,point,'Hair')
        return m


def export(role,folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    colors={n:material(n) for n in COLORS}
    sculpt=Sculpt(role)
    sculpt.build().make('SculptedHead',colors)
    sculpt.hair().make('Hair',colors)
    sculpt.hair(True).make('HairTucked',colors)
    sculpt.braid().make('Braids',colors)
    sculpt.cloth(False).make('Scarf',colors)
    sculpt.cloth(True).make('Veil',colors)
    for mode in ('full','long','goatee','mustache'):
        sculpt.beard(mode).make('Beard_'+mode,colors)
    bpy.ops.export_scene.gltf(
        filepath=str(folder/(role+'.glb')),export_format='GLB',export_vertex_color='ACTIVE',
        export_animations=False,export_morph_normal=False,export_morph_tangent=False,
        export_lights=False,export_cameras=False,
    )


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,default=OUTPUT)
    parser.add_argument('--child-source',type=Path,default=DEFAULT_CACHE)
    parser.add_argument('--fetch-child-source',action='store_true')
    parser.add_argument('roles',nargs='*',metavar='ROLE',help=', '.join(PROFILES))
    args=parser.parse_args()
    for role in args.roles:
        if role not in PROFILES:
            parser.error(f'unknown role {role!r}')
    args.out.mkdir(parents=True,exist_ok=True)
    roles=args.roles or PROFILES
    source=Source(args.child_source,args.fetch_child_source) if set(roles).intersection(CHILD_ROLES) else None
    for role in roles:
        if role in CHILD_ROLES:
            export_child(role,args.out,source,Mesh,material)
        else:
            export(role,args.out)
