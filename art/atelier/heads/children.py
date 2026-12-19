"""Child face sculpts on the CC0 MPFB hm08 surface and expression loops."""

from collections import Counter
from math import cos, exp, pi, sin, tau

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


ROLES = ('child', 'mihai', 'marioara')
SURFACES = {'EyeWhite': (.41, .31), 'ChildIris': (.48, .29), 'MouthInterior': (.86, .16),
            'ChildLips': (.76, .23), 'PlaitTie': (.88, .18)}
UPPER_LID_CENTRE = 6785
ZERO = (0, 0, 0)


def clamp(x):
    return min(1.0, max(0.0, x))


def smooth(a, b, x):
    t = clamp((x-a)/(b-a))
    return t*t*(3-2*t)


def gauss(x, width):
    return exp(-(x/width)**2)


def ramp(a, b, t):
    return a+(b-a)*t


def norm(t):
    return t.normalized()


class Child:
    def __init__(self, source, role, mesh_type):
        self.src = source
        self.role = role
        self.girl = role != 'mihai'
        self.Mesh = mesh_type
        sex = 'female' if self.girl else 'male'
        # Exact age component weights from the fitted workshop reference cages.
        baby, child = (.2089322,.7812678) if self.girl else (.1044661,.8857339)
        components = ('african','asian','caucasian')
        self.rest = [(f'{tag}-{sex}-{age}',weight/3)
                     for tag in components for age,weight in [('baby',baby),('child',child)]]
        self.rest += [('eye-left-opened-up',.18), ('eye-right-opened-up',.18),
                      ('mouth-compression',.12), ('mouth-corner-puller',.17 if self.girl else .092)]
        self.keys = {
            'Jaw': [('mouth-open',.64)],
            'Blink': [('eye-left-closure',1.0), ('eye-right-closure',1.0),
                      ('eye-left-opened-up',-.18), ('eye-right-opened-up',-.18)],
            'Brow': [('eyebrows-left-up',.64), ('eyebrows-right-up',.64)],
            'Round': [('mouth-pursing',.51)],
        }
        self.face_ids = sorted({i for face in source.groups['body']
                                if min(source.vertices[i][1] for i in face) > 5.94 for i in face})
        self.base = {i:self.point(i) for i in self.face_ids}
        chin = self.base[733].y
        peak = max(p.y for p in self.base.values())
        self.ys = (.248 if self.girl else .255)/(peak-chin)
        self.xs = .135 if self.girl else .128
        self.zs = .132 if self.girl else .129
        self.y0 = chin+.018/self.ys
        self.z0 = self.base[UPPER_LID_CENTRE].z-.102/self.zs
        self.points = {i:self.fit(p) for i,p in self.base.items()}
        rows = {i:n for n,i in enumerate(self.face_ids)}
        self.faces = [tuple(rows[i] for i in face) for face in source.groups['body']
                      if all(i in rows for i in face)]
        surface=[self.authored(p.copy(),source.vertices[i]) for i,p in self.points.items()]
        self.scalp = BVHTree.FromPolygons(surface, self.faces)
        self.centre = Vector((0,.121,-.011))

    def point(self, index, motion=()):
        p = Vector(self.src.vertices[index])
        for name, strength in (*self.rest, *motion):
            p += Vector(self.src.target(name).get(index,ZERO))*strength
        return p

    def fit(self, p):
        return Vector((p.x*self.xs, (p.y-self.y0)*self.ys, (p.z-self.z0)*self.zs))

    def authored(self, p, reference):
        """Shape changes at the level of planes, preserving the original edge loops."""
        x,y,z = reference
        u=abs(x)
        lower=gauss(y-6.49,.28)
        brow=gauss(y-7.49,.18)
        nose=gauss(y-6.98,.16)*gauss(x,.18)*smooth(1.46,1.66,z)
        cheek=gauss(y-7.04,.21)*gauss(u-.46,.14)*smooth(.95,1.39,z)
        p.x*=1-(.072 if self.girl else .037)*lower
        p.x*=1+(.029 if self.girl else .047)*gauss(y-7.76,.49)*smooth(.4,.7,u)
        p.z-= (.0068 if self.girl else .0045)*nose
        p.z-= .00145*brow*gauss(u-.36,.30)
        p.z+= (.0044 if self.girl else .00265)*cheek
        p.x*=1+(.064 if self.girl else .048)*gauss(y-7.11,.40)*gauss(u-.53,.28)
        p.y-=.13*max(0,p.y-.101)
        p.y+=(.0075 if self.girl else .0125)*(1-smooth(-.011,.073,p.y))*smooth(.051,.102,p.z)
        p.y+= .0028*lower*gauss(x,.24)*smooth(1.14,1.45,z)
        p.y+= (.0012 if self.girl else -.00185)*gauss(y-6.67,.128)*gauss(u-.23,.095)*(1 if x>0 else -.30)
        # Tuck the retained neckline inside the existing Folk collar.
        collar=(1-smooth(-.070,-.027,p.y))*(1-smooth(.035,.075,p.z))
        p.x*=1-.29*collar
        p.z=ramp(p.z,-.016+(p.z+.016)*.46,collar)
        return p

    def facial_color(self, q):
        x,y,z=q
        ax=abs(x)
        cheek=gauss(ax-.47,.21)*gauss(y-7.00,.24)*smooth(.89,1.41,z)
        nose=gauss(ax-.08,.16)*gauss(y-6.94,.18)*smooth(1.38,1.65,z)
        eyelid=gauss(ax-.31,.19)*gauss(y-(7.34-.18*(ax-.31)**2),.042)*smooth(1.30,1.40,z)
        cavity=smooth(.99,1.30,z)*(1-smooth(1.415,1.53,z))*gauss(x,.20)*gauss(y-6.66,.102)
        abyss=smooth(.12,.77,cavity)
        red=(.089*cheek+.078*nose+.043*eyelid)
        grain=.013*sin(517*x+144*y)*sin(368*y-110*z)
        speckle=(max(0,sin(x*219+y*279)*sin(y*177-x*132))**9)*(.10 if self.girl else .18)
        speckle*=.50*cheek+.50*nose
        base=(.98+grain-.26*abyss-.060*eyelid-speckle,
              .98-red+grain-.55*abyss-.100*eyelid-speckle,
              .97-red*.73+grain-.55*abyss-.106*eyelid-speckle)
        mouth_y=6.666+.022*clamp(ax/.24)**2
        lip=gauss(y-mouth_y,.043)*(1-smooth(.175,.274,ax))*smooth(1.46,1.563,z)
        return tuple(ramp(base[i], color, lip*.87) for i,color in enumerate((.95,.68,.67)))

    def face(self):
        m=self.Mesh()
        for i in self.face_ids:
            native=self.src.vertices[i]
            p=self.authored(self.points[i].copy(),native)
            changes={}
            for name,motion in self.keys.items():
                target=self.authored(self.fit(self.point(i,motion)),native)
                # Keep the lip opening and let the chin travel less on Mărioara's sculpt.
                if name == 'Jaw' and self.role == 'marioara':
                    chin = 1-smooth(6.34,6.59,native[1])
                    target.y = ramp(target.y,p.y,.40*chin)
                if (target-p).length_squared>1e-12:
                    changes[name]=target
            m.vertex(p,self.facial_color(native),changes)
        for row in self.faces:
            samples=[self.src.vertices[self.face_ids[i]] for i in row]
            lip=all(abs(x)<.239 and 6.615<y<6.719 and z>1.514 for x,y,z in samples)
            m.face(row,'ChildLips' if lip else 'Skin')
        self.neck_base(m)
        self.eyes(m)
        self.brows(m)
        self.mouth_cavity(m)
        self.teeth(m)
        return m

    def neck_base(self,m):
        edges=Counter(tuple(sorted((a,b))) for face in self.faces
                      for a,b in zip(face,face[1:]+face[:1]))
        rim=[(a,b) for face in self.faces for a,b in zip(face,face[1:]+face[:1])
             if edges[tuple(sorted((a,b)))]==1]
        next_edge=dict(rim)
        floor=min(m.vertices[i].y for i in next_edge)-.013
        collar={}
        for i in next_edge:
            p=m.vertices[i]
            collar[i]=m.vertex(Vector((p.x*.78,floor,ramp(p.z,-.012,.30))),m.tint[i][:3])
        for a,b in rim:
            m.face((b,a,collar[a],collar[b]),'Skin')
        ring=[]
        cursor=next(iter(next_edge))
        while cursor not in ring:
            ring.append(cursor)
            cursor=next_edge[cursor]
        assert len(ring)==len(rim)
        m.face(tuple(collar[i] for i in reversed(ring)),'Skin')

    def eyes(self,m):
        for side in (-1,1):
            guide=self.authored(self.points[UPPER_LID_CENTRE].copy(),self.src.vertices[UPPER_LID_CENTRE])
            # Anatomical centre comes from the source eye marker and eyelid loops.
            eye_ids=self.src.ids('joint-l-eye')
            marker=sum((self.fit(self.point(i)) for i in eye_ids),Vector(ZERO))/len(eye_ids)
            target_x=abs(marker.x)*side
            y=marker.y+(.0004 if self.girl else -.0018)
            # The source rig marker and renderable lid depth differ between age targets.
            # Seat each corneal pole under the mapped upper lid.
            z=guide.z-.0005
            centre=Vector((target_x,y,z-.0202))
            r=Vector((.0203,.0191,.0202))
            radii=[(.068,'EyeWhite'),(.181,'EyeWhite'),(.203,'ChildIris'),
                   (.296,'ChildIris'),(.380,'ChildIris'),(.430,'ChildIris'),
                   (.454,'EyeWhite'),(.62,'EyeWhite'),(.91,'EyeWhite'),(1.22,'EyeWhite'),
                   (1.57,'EyeWhite'),(2.07,'EyeWhite'),(2.63,'EyeWhite'),(3.12,'EyeWhite')]
            def eye_vertex(a,t,paint):
                def locate(dx=0,dy=0):
                    sphere=Vector((sin(a)*cos(t),sin(a)*sin(t),cos(a)))
                    x1=sphere.x*cos(dx)+sphere.z*sin(dx)
                    z1=sphere.z*cos(dx)-sphere.x*sin(dx)
                    y1=sphere.y*cos(dy)+z1*sin(dy)
                    z2=z1*cos(dy)-sphere.y*sin(dy)
                    return centre+Vector((r.x*x1,r.y*y1,r.z*z2))
                p=locate()
                return m.vertex(p,paint,{
                    'Gaze':locate(.20), 'LookUp':locate(0,.15),
                    'Blink':p+Vector((0,0,-.0048)),
                })
            previous=None
            for radius,slot in radii:
                row=[]
                for i in range(32):
                    t=i*tau/32
                    streak=.68+.25*cos(t*17+radius*8)**2+.07*cos(t*9)**2
                    if radius<.20:
                        # Two small corneal reflections are vertex-painted into the pupil.
                        glint=gauss(radius-.10,.075)*gauss((t-2.25+pi)%tau-pi,.40)
                        paint=tuple(ramp(v,h,glint*.92) for v,h in zip((.015,.010,.008),(.96,.92,.78)))
                    elif radius<=.430:
                        edge=.52 if radius>.415 or radius<.21 else 1.0
                        palette=(.74,.90,.70) if self.girl else (.96,.66,.42)
                        paint=tuple(v*streak*edge for v in palette)
                    else:
                        shadow=(.69+.26*cos(radius))*ramp(.83,1,.5+.5*sin(t))
                        paint=(shadow*.72,shadow*.66,shadow*.59)
                    row.append(eye_vertex(radius,t,paint))
                if previous:
                    m.join(previous,row,slot)
                else:
                    m.face(row[::-1],slot)
                previous=row
            m.face(previous,'EyeWhite')

    def brows(self,m):
        for side in (-1,1):
            eye=self.fit(self.point(self.src.ids('joint-l-eye')[0]))
            def groom(t,v):
                x=side*ramp(.016,.061,t)
                y=eye.y+.022+.006*sin(pi*t)-.005*t
                width=.0005+.00215*sin(pi*t)**.66
                y+=(v-.5)*width
                p,n,_,_=self.scalp.ray_cast(Vector((x,y,.24)),Vector((0,0,-1)))
                if p is None:
                    p,n=Vector((x,y,.103)),Vector((0,0,1))
                p+=n*(.00068+.00018*sin(pi*v))
                tone=.53+.13*cos(t*84+v*1.3)**2
                return p,(tone,tone*.94,tone*.85),{'Brow':p+Vector((0,.0048,-.00015))}
            m.strip(24,5,groom,'Hair')

    def mouth_cavity(self,m):
        lip=self.authored(self.points[466].copy(),self.src.vertices[466])
        centre=Vector((0,lip.y-.017,lip.z-.039))
        def wall(t,v):
            theta=t*tau
            radial=.006+.994*v
            p=centre+Vector((.025*cos(theta)*radial,.023*sin(theta)*radial,.005*radial))
            return p,(.078,.024,.030),{'Jaw':p+Vector((0,-.005,-.006))}
        m.strip(24,7,wall,'MouthInterior',True)

    def teeth(self,m):
        group='helper-upper-teeth'
        indices={}
        for i in self.src.ids(group):
            p=self.authored(self.fit(self.point(i)),self.src.vertices[i])
            p.x*=.82
            p.z+=.005
            p.y-=.003
            indices[i]=m.vertex(p,(.54,.48,.41))
        for face in self.src.groups[group]:
            m.face([indices[i] for i in face],'MouthInterior')

    def scalp_at(self,azimuth,polar,offset):
        direction=Vector((sin(azimuth)*sin(polar),cos(polar),cos(azimuth)*sin(polar)))
        point,normal,_,_=self.scalp.ray_cast(self.centre+direction*.375,-direction)
        if point is None:
            return self.centre+direction*.093
        return point+normal*offset

    def hem(self,theta):
        front=max(0,cos(theta))
        rear=max(0,-cos(theta))
        if self.girl:
            return (1.79-.50*front+.33*rear+.14*gauss(theta+.53,.31)
                    +.21*gauss(theta-.56,.38)-.105*gauss(theta-.14,.13))
        return 1.56-.42*front+.35*rear+.19*gauss(theta+.57,.37)+.067*sin(4*theta)

    def hair_tint(self, angle, v, mark=0):
        glint=.58+.24*cos(angle*2.7+v*5)**2+.14*gauss(v-.39,.18)
        palette={'child':(.43,.34,.29),'mihai':(.81,.71,.65),'marioara':(.79,.68,.59)}[self.role]
        return tuple(c*glint*(1-.23*mark) for c in palette)

    def hair(self):
        m=self.Mesh()
        def cap(u,v):
            t=(u-.5)*tau
            edge_wave=(.012*sin(t*21)+.010*cos(t*31)+.009*sin(t*9))
            polar=ramp(.015,self.hem(t)+edge_wave,v)
            part=gauss(t-.13,.055)*smooth(.30,.57,v) if self.girl else 0
            taper=.0021*smooth(.90,1,v)
            point=self.scalp_at(t,polar,.0017+.0018*sin(pi*v)-.006*part-taper)
            return point,self.hair_tint(t,v,.26)
        m.strip(84,23,cap,'Hair',True)
        count=31 if self.girl else 36
        for i in range(count):
            theta=(i/count-.50)*tau
            start=.20+.22*sin(i*2.39)**2
            end=self.hem(theta)+.022+.048*sin(i*2.56)
            left=-1 if theta<.10 else 1
            arc=-left*.59 if self.girl else -.39-.23*cos(i*.57)
            if not self.girl:
                end+=.16*gauss(theta+.51,.40)-.105*gauss(theta-.48,.45)
            path=[]
            size=[]
            for j in range(17):
                v=j/16
                t=theta+arc*(1-v)+.065*sin(pi*v+i*.77)*sin(pi*v)
                polar=ramp(start,end,v)
                thick=(.0024 if self.girl else .0035)+sin(pi*v)*(.0055 if self.girl else .0074)
                if self.girl and abs(t-.13)<.10 and polar>.53:
                    thick*=.55
                p=self.scalp_at(t,polar,thick)
                path.append(p)
                radius=(.0104 if self.girl else .0092)*(.51+.49*sin(pi*v)**.40)*(1-.97*smooth(.73,1,v))
                size.append(radius)
            strand(m,path,size,8,'Hair',
                   lambda a,v,theta=theta:self.hair_tint(a+theta,v), flatten=.42)
        if not self.girl:
            for i,theta in enumerate((-.86,-.63,-.44,-.23,.08,.23,.46)):
                path=[]
                size=[]
                for j in range(13):
                    v=j/12
                    t=theta+.37*sin(v*1.65)
                    polar=.30+ramp(.05,.81+.08*sin(i*1.75),v)
                    lift=.002+.012*sin(pi*v*.79)*smooth(0,.29,v)
                    path.append(self.scalp_at(t,polar,lift))
                    size.append(.008*sin(pi*v)**.64+.00045)
                strand(m,path,size,7,'Hair',
                       lambda a,v:self.hair_tint(a+.34,v),flatten=.51)
        return m

    def braids(self):
        m=self.Mesh()
        if not self.girl: return m
        for side in (-1,1):
            def centre(v):
                x=side*ramp(.076,.127,v)+side*.010*sin(pi*v)
                y=ramp(.099,-.212,v)+.004*side*v
                z=ramp(-.055,.128,smooth(0,.68,v))+.011*sin(pi*v)
                return Vector((x,y,z))
            for lock in range(3):
                path=[]
                radii=[]
                for j in range(61):
                    v=j/60
                    circ=.0081*(1-.66*v)*(.88+.12*sin(v*pi))
                    a=v*7.3*tau+lock*tau/3+side*.27
                    c=centre(v)
                    path.append(c+Vector((circ*cos(a),0,circ*sin(a))))
                    radii.append(.0102*(1-.65*v)*(1-.82*smooth(.89,1.01,v)))
                strand(m,path,radii,9,'Hair',
                       lambda a,v,lock=lock:self.hair_tint(a+lock*.6,v))
            for turn in range(2):
                v=.863+.017*turn
                root=centre(v)
                radius=.0107-.0003*turn
                def tie(u,k):
                    a=tau*u
                    barb=cos(tau*8*u+k*3)
                    p=root+Vector(((radius+.0008*sin(pi*k))*cos(a),.004*(k-.5), (radius+.0008*sin(pi*k))*sin(a)))
                    dye=(.54,.095,.075) if barb>.05 else (.78,.46,.18)
                    return p,dye
                m.strip(26,3,tie,'PlaitTie',True)
        return m


def strand(m, path, radii, sides, material, paint, flatten=1):
    previous=None
    for i,(p,r) in enumerate(zip(path,radii,strict=True)):
        tangent=norm(path[min(i+1,len(path)-1)]-path[max(0,i-1)])
        guide=Vector((0,0,1))
        if abs(tangent.dot(guide))>.95: guide=Vector((0,1,0))
        across=norm(tangent.cross(guide))
        outward=norm(across.cross(tangent))
        v=i/(len(path)-1)
        row=[]
        for j in range(sides):
            a=j*tau/sides
            offset=(across*cos(a)+outward*sin(a)*flatten)*r
            position=p+offset
            row.append(m.vertex(position,paint(a,v)))
        if previous: m.join(previous,row,material)
        else: m.face(row[::-1],material)
        previous=row
    m.face(previous,material)


def build_child_scene(role, source, Mesh, make_material):
    kit=Child(source,role,Mesh)
    mats={n:make_material(n) for n in ('Skin','Hair',*SURFACES)}
    kit.face().make('SculptedHead',mats)
    kit.hair().make('Hair',mats)
    if kit.girl: kit.braids().make('Braids',mats)


def export_child(role, folder, source, Mesh, make_material):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_child_scene(role,source,Mesh,make_material)
    bpy.ops.export_scene.gltf(
        filepath=str(folder/(role+'.glb')),export_format='GLB',export_vertex_color='ACTIVE',
        export_animations=False,export_morph_normal=False,export_morph_tangent=False,
        export_lights=False,export_cameras=False,
    )
