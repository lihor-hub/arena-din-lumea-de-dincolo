"""Generate the highland landmarks with Blender 4.5's Python module.

The site origin is the player approach at ground height. South is +Z.
"""

import argparse
from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
from village import (
    Building, GOLD, GREEN, METALS, OAK, PLASTER, RED, SHAKE, STONE, TERRA, WOOD,
    carved_post, chimney, courses, door, eave_brace, logs, roof, spire, steps, window, woven,
)
from landmarks import arc, cask, disc, rosette, votive

OUTPUT = Path(__file__).resolve().parents[1] / "godot/art/highland"
COPPER = ("486968", "57766f", "35565a", "62847d", "496b62", "3e5a56")
BARK = ("766b60", "9a8974", "70645a", "a59681", "5a554c")
LEAVES = ("766f3d", "8d8549", "536a46", "587958", "3f624e", "b19a4e")
RUBBLE = ("706f72", "928885", "85817e", "a49687", "626762")


def cross(m, x, y, z, size, tint=GOLD):
    m.box(x, y + size*.50, z, size*.105, size, size*.095, tint, "metal")
    m.box(x, y + size*.64, z, size*.68, size*.10, size*.093, tint, "metal")
    m.beam((x-size*.19,y+size*.23,z),(x+size*.19,y+size*.34,z),
           size*.065,size*.076,tint,"metal")


def masonry_arch(m, x, center, z, inside, outside, color, depth=.22):
    for i in range(11):
        a,b = pi*i/11+.012,pi*(i+1)/11-.012
        arc(m,x,center,z,inside,outside,a,b,depth,color[i%len(color)])


def icon(m, x, y, z, scale, robe):
    m.panel([(x-.265*scale,y),(x+.265*scale,y),(x+.265*scale,y+.59*scale),
             (x,y+.77*scale),(x-.265*scale,y+.59*scale)],z,.026,"354b63")
    disc(m,x,y+.51*scale,z+.027,.143*scale,.011,GOLD,14)
    disc(m,x,y+.50*scale,z+.039,.079*scale,.012,"ceab81",10)
    m.panel([(x-.089*scale,y+.436*scale),(x+.089*scale,y+.436*scale),
             (x+.191*scale,y+.06*scale),(x-.192*scale,y+.06*scale)],z+.039,.021,robe)
    m.beam((x+.036*scale,y+.133*scale,z+.065),(x-.088*scale,y+.337*scale,z+.065),
           .036*scale,.014,PLASTER[1])


def abbey():
    m = Building(241)
    m.box(0,.15,-6.02,4.52,.62,4.25,STONE[4])
    m.box(0,1.985,-6.04,4.25,3.54,4.05,PLASTER[1])
    for angle,x,z,span in [(0,0,-3.997,4.30),(pi,0,-8.085,4.30),
                           (pi/2,2.127,-6.04,4.04),(-pi/2,-2.127,-6.04,4.04)]:
        m.place(x,z,angle,courses,span,.14,.53,0,2,8,colors=STONE)
        m.place(x,z,angle,woven,0,3.57,.026,span-.13,12,base=RED)
        for u in (-1.41,1.41):
            m.place(x,z,angle,window,u,2.39,.53,.98,arch=True,trim=OAK[1])
    m.place(0,-6.04,pi/2,roof,5.25,4.88,3.81,5.52,.53,SHAKE,9,16)
    m.place(0,-3.984,0,door,0,.446,1.30,2.43,trim=WOOD[4],arch=True)
    for x,robe in [(-1.37,"9c494c"),(1.37,"548383")]:
        icon(m,x,1.09,-3.941,1.6,robe)
    # Open, three-bay porch, with real voussoirs and painted soffits.
    m.box(0,.188,-3.10,4.53,.506,1.58,STONE[2])
    steps(m,0,-2.328,2.08,.391)
    for x in (-1.96,-.66,.66,1.96):
        m.box(x,.535,-2.565,.365,.249,.347,STONE[1])
        m.tower([(x,.62,-2.565,.138,.136),(x,.77,-2.565,.120,.117),
                 (x,2.32,-2.565,.113,.109),(x,2.46,-2.565,.171,.171)],10,STONE[3])
        for y in (.774,2.376):
            m.box(x,y,-2.565,.28,.078,.28,OAK[1])
    for x in (-1.312,0,1.312):
        masonry_arch(m,x,2.36,-2.70,.52,.656,("9b5142",PLASTER[1],PLASTER[2]),.277)
    m.box(0,3.106,-2.61,4.34,.171,.32,PLASTER[0])
    woven(m,0,3.093,-2.428,4.19,16,base="754e50")
    roof(m,4.72,2.04,3.21,4.19,.67,TERRA,7,16,z=-3.202)
    rosette(m,0,3.20,-2.394,.166,field=GREEN)

    # Central octagonal lantern, curved shingled needle, rear belfry and chapel.
    z=-6.02
    m.tower([(0,4.82,z,1.128,1.128),(0,5.40,z,1.139,1.139),
             (0,5.52,z,1.066,1.066),(0,6.42,z,.982,.982)],8,PLASTER[1],pi/8)
    for i in range(8):
        a=i*tau/8
        m.place(.962*sin(a),z+.962*cos(a),a,window,0,5.994,.368,.63,arch=True,trim=RED)
    for y,r,tint in [(5.49,1.151,RED),(6.43,1.026,RED),(6.51,1.078,STONE[2])]:
        m.tower([(0,y,z,r,r),(0,y+.105,z,r,r)],8,tint,pi/8)
    spire(m,z,[(6.58,1.25),(6.78,1.182),(7.02,.91),(7.25,.693),(7.55,.52),
                (7.94,.39),(8.30,.257),(8.72,.143),(9.0,.047)],COPPER)
    cross(m,0,8.98,z,.69)
    for x,z,w,top in [(-2.999,-6.715,1.60,5.06),(3.085,-6.87,1.66,3.16)]:
        m.box(x,.157,z,w+.165,.58,2.25,STONE[4])
        m.box(x,top/2+.103,z,w,top-.24,2.04,PLASTER[0])
        m.place(x,z+1.026,0,window,0,top-.61,.61,.90,arch=True,trim=OAK[0])
        woven(m,x,top+.035,z+1.046,w,6)
        roof(m,w+.34,2.43,top+.16,top+1.49,(w+.34)*.42,SHAKE,7,10,x,z)
        cross(m,x,top+1.55,z,.46)
    for x in (-2.67,2.67):
        m.box(x,.13,-4.25,.33,.32,.32,STONE[1])
        m.box(x,.31,-4.25,.38,.09,.38,STONE[3])
        votive(m,x,.355,-4.25,.10)
    return m


def wattle(m, a, b, color=WOOD):
    av,bv=Vector(a),Vector(b)
    length=(bv-av).length
    direction=(bv-av).normalized()
    normal=Vector((-direction.z,0,direction.x))
    count=round(length/.32)
    for i in range(count+1):
        p=av.lerp(bv,i/count)
        m.beam(p,p+Vector((.037 if i%2 else -.029,1.10+.15*sin(i*3),0)),.101,.106,WOOD[i%5])
    for row in range(6):
        prev=None
        for i in range(count*2+1):
            p=av.lerp(bv,i/(2*count))+Vector((0,.24+row*.143+.019*sin(i),0))
            p+=normal*.058*cos(i*pi*.5+row*pi)
            if prev is not None:
                m.beam(prev,p,.043,.052,color[(row+i//5)%len(color)])
            prev=p


def sheep():
    m=Building(42)
    x,z=-1.67,-5.75
    m.box(x,.09,z,3.54,.48,3.16,STONE[4])
    m.box(x,1.29,z-.28,3.21,2.11,2.55,WOOD[4])
    m.place(x,z-1.563,pi,logs,3.31,.27,2.37,0,12)
    for s in (-1,1):
        m.place(x+s*1.63,z-.25,s*pi/2,logs,2.52,.27,2.37,0,12)
        carved_post(m,x+s*1.49,z+1.37,.315,2.492,.176)
        eave_brace(m,x+s*1.49,2.425,z+1.37,-s,.52)
    m.place(x,z+1.015,0,door,-.53,.305,.95,1.83)
    m.place(x,z+1.015,0,window,.615,1.52,.61,.636,shutters=True)
    woven(m,x,2.339,z+1.483,2.93,11,base=GREEN)
    roof(m,3.98,3.88,2.48,3.91,.73,SHAKE,8,14,x,z)
    chimney(m,x-.89,z-.64,3.13,3.90,slate=True)
    wattle(m,(.27,0,-7.60),(3.86,0,-7.60))
    wattle(m,(3.86,0,-7.60),(3.86,0,-2.71))
    wattle(m,(2.09,0,-2.71),(3.86,0,-2.71))
    for pos in [(2.05,-2.71),(.40,-2.71),(.27,-7.6),(3.86,-7.6)]:
        carved_post(m,*pos,0,1.62,.175)
    m.box(2.71,.439,-5.45,1.64,.132,.53,WOOD[2])
    for s in (-1,1):
        m.box(2.72,.557,-5.45+s*.29,1.67,.329,.135,WOOD[3])
        m.box(2.71+s*.71,.217,-5.45,.14,.45,.44,WOOD[1])
    cask(m,-2.73,.11,-3.825,.21)
    for i in range(13):
        px=1.1 + (i%5)*.24
        pz=-6.82+(i//5)*.23
        rock(m,px,.015,pz,.23,.13,.19,("b99652","ad8547","d1ad61"))
    return m


def hermit():
    m=Building(74)
    z=-5.15
    m.box(0,.129,z,3.55,.5,3.12,STONE[4])
    m.box(0,1.19,z,3.3,1.83,2.96,WOOD[4])
    for a,x,p,span in [(0,0,z+1.486,3.36),(pi,0,z-1.486,3.36),
                         (pi/2,1.65,z,2.99),(-pi/2,-1.65,z,2.99)]:
        m.place(x,p,a,logs,span,.26,2.22,0,13)
        m.place(x,p,a,courses,span,.02,.375,0,2,7)
    roof(m,3.94,3.9,2.28,4.01,.575,SHAKE,9,15,z=z)
    chimney(m,-1.12,-6.07,3.12,4.04,slate=True)
    steps(m,-.34,-3.33,1.00,.246)
    m.place(0,z+1.59,0,door,-.34,.25,.92,1.88,arch=True)
    m.place(0,z+1.59,0,window,.805,1.37,.586,.708,arch=True,shutters=True)
    woven(m,0,2.11,z+1.64,3.11,12,base=GREEN)
    for x in (-1.39,1.40):
        carved_post(m,x,-3.01,.22,2.143,.174)
        eave_brace(m,x,2.08,-3.01,1 if x<0 else -1,.37)
    roof(m,3.22,1.17,2.12,2.682,.56,SHAKE,5,12,z=-3.465)
    cross(m,0,3.99,z,.52)
    icon(m,-1.26,1.166,z+1.622,.56,RED)
    votive(m,-1.26,1.075,z+1.782,.074)
    for j in range(3):
        for i in range(4-j):
            x=2.233+i*.17+j*.085
            m.beam((x,.13+j*.16,-5.24),(x,.13+j*.16,-4.45),.151,.155,WOOD[(i+j)%5])
    return m


def rock(m,x,y,z,rx,h,rz,colors=RUBBLE):
    rings=[]
    for j,(level,scale) in enumerate([(0,.72),(.32,1),(.78,.80),(1,.49)]):
        rings.append([(x + rx*scale*cos(i*tau/7+j*.07)*m.random.uniform(.84,1.08),
                       y+h*level + (0 if j==0 else .024*sin(i*6+j)),
                       z + rz*scale*sin(i*tau/7+j*.07)*m.random.uniform(.88,1.1))
                      for i in range(7)])
    faces=[]
    tint=[]
    vertices=sum(rings,[])
    for j in range(3):
        for i in range(7):
            a,b=j*7+i,j*7+(i+1)%7
            faces.append((a,b,b+7,a+7))
            tint.append(m.random.choice(colors[j%len(colors):]+colors[:j%len(colors)]))
    faces.extend((tuple(range(6,-1,-1)),tuple(range(21,28))))
    tint.extend((colors[0],colors[-1]))
    m.add(vertices,faces,colors[0])
    m.paint[-len(faces):] = [(color,"solid") for color in tint]


def gate():
    m=Building(601)
    for x in (-1.68,1.68):
        rock(m,x,0,-3.21,.49,.28,.48)
        carved_post(m,x,-3.21,.20,3.22,.20)
        eave_brace(m,x,2.95,-3.22,1 if x<0 else -1,.64)
    m.beam((-1.87,3.12,-3.21),(1.87,3.12,-3.21),.205,.287,WOOD[1])
    roof(m,3.81,1.22,3.28,4.05,.47,SHAKE,6,13,z=-3.22)
    woven(m,0,3.125,-3.028,3.45,14,base=GREEN)
    rosette(m,0,3.17,-2.989,.164)
    for x,z in [(-2.30,-3.57),(2.28,-3.52)]:
        rock(m,x,0,z,.46,.54,.39)
        rock(m,x+.19,0,z-.17,.25,.23,.24)
    m.panel([(1.35,1.83),(1.60,1.97),(2.36,1.97),(2.36,1.70),(1.60,1.70)],
            -3.124,.077,OAK[1])
    m.panel([(1.51,1.83),(1.66,1.895),(2.19,1.895),(2.19,1.766),(1.66,1.766)],
            -3.047,.012,GREEN)
    rosette(m,1.95,1.833,-3.033,.080,field=RED)
    return m


def branch(m, points, count=11):
    centers=[Vector(p[:3]) for p in points]
    rings=[]
    for j,(x,y,z,rx,rz) in enumerate(points):
        direction=(centers[min(j+1,len(points)-1)]-centers[max(0,j-1)]).normalized()
        across=direction.cross(Vector((0,0,1))).normalized()
        depth=across.cross(direction).normalized()
        rings.append([centers[j]+across*(rx*cos(i*tau/count))+depth*(rz*sin(i*tau/count))
                      for i in range(count)])
    for a,b in zip(rings,rings[1:]):
        for i in range(count):
            k=(i+1)%count
            m.add([a[i],a[k],b[k],b[i]],[(0,1,2,3)],BARK[i%len(BARK)])
    m.add(rings[-1],[tuple(range(count))],OAK[3])


def hollow():
    m=Building(199)
    branch(m,[(0,-.18,-4.13,1.02,.76),(-.06,.53,-4.09,.73,.60),
              (-.105,1.29,-4.17,.65,.56),(-.14,2.04,-4.21,.46,.46),
              (-.19,2.38,-4.26,.34,.36)])
    branch(m,[(-.20,1.18,-4.21,.57,.53),(-.43,2.17,-4.26,.52,.49),
              (-.74,3.11,-4.19,.44,.40),(-.92,4.31,-4.36,.33,.32),
              (-.74,5.54,-4.56,.225,.224),(-.81,6.52,-4.66,.085,.081)])
    branch(m,[(.17,1.23,-4.34,.53,.45),(.32,2.26,-4.37,.46,.41),
              (.67,3.13,-4.52,.38,.32),(1.02,4.25,-4.55,.27,.25),
              (1.62,5.04,-4.47,.19,.16),(2.29,5.93,-4.48,.05,.058)])
    branch(m,[(-.64,3.03,-4.28,.31,.29),(-1.42,3.87,-4.46,.22,.21),
              (-2.06,4.74,-4.31,.14,.15),(-2.53,5.44,-4.18,.06,.05)])
    branch(m,[(.59,3.04,-4.49,.31,.29),(.96,4.19,-5.39,.22,.21),
              (1.37,5.37,-5.92,.109,.119),(1.65,5.92,-6.17,.049,.05)])
    for i in range(6):
        a=i*tau/6+.19
        branch(m,[(.21*cos(a),.69,-4.14+.15*sin(a),.26,.20),
                  (.75*cos(a),.21,-4.14+.62*sin(a),.229,.132),
                  (1.34*cos(a),.03,-4.14+1.11*sin(a),.067,.055)],8)
    for x,y,z,rx,h,rz in [
        (-2.12,4.77,-4.31,1.09,1.47,.94),(-1.30,5.42,-4.80,1.47,1.55,1.21),
        (-.34,5.80,-4.12,1.10,1.50,1.05),(.71,5.43,-5.28,1.35,1.45,1.09),
        (1.89,4.97,-4.63,1.18,1.68,.99),(1.54,5.13,-6.09,1.06,1.29,.94),
        (-.42,5.91,-5.63,1.29,1.49,1.18)]:
        rock(m,x,y,z,rx,h,rz,LEAVES)
    # The fractured core remains visible behind the bronze clapper.
    m.panel([(-.24,1.32),(.25,1.55),(.39,2.35),(.21,2.89),(.07,2.41),
             (-.094,2.91),(-.38,2.34)],-3.64,.12,"493b34")
    m.beam((-.47,2.76,-3.72),(.58,2.73,-3.73),.107,.15,WOOD[3])
    m.beam((-.43,2.76,-4.08),(-.43,2.76,-3.75),.11,.12,WOOD[3])
    m.beam((.43,2.74,-4.15),(.43,2.74,-3.75),.11,.12,WOOD[3])
    for i in range(4):
        arc(m,.026,2.63-.114*i,-3.675,.036,.058,0,tau,.056,METALS[2],"metal",9)
    bronze=Building(194)
    bronze.tower([(.025,1.84,-3.647,.113,.113),(.026,1.94,-3.647,.191,.174),
                  (.026,2.12,-3.647,.152,.151),(.026,2.26,-3.647,.067,.071),
                  (.03,2.37,-3.647,.058,.068)],10,"b88951",kind="metal")
    bronze.tower([(.026,1.946,-3.647,.193,.177),(.026,1.981,-3.647,.186,.173)],
                 10,"755741",kind="metal")
    rosette(bronze,.027,2.070,-3.495,.079,field=GREEN)
    return m,bronze


def crest():
    m=Building(901)
    for i in range(17):
        a=pi*.95+i*pi*1.10/16
        x=2.55*cos(a)
        z=-5.23+1.45*sin(a)
        rock(m,x,-.17,z,.49,.94+.15*sin(i*2),.49)
        rock(m,x,.60,z,.39,.33,.45)
    for x,z in [(-1.28,-5.72),(-.25,-5.44),(.78,-5.84),(1.70,-5.35),(-1.24,-4.72)]:
        rock(m,x,-.052,z,.62,.094,.46)
    x,z=.92,-5.89
    for i,(r,h) in enumerate([(.69,.31),(.53,.30),(.42,.28),(.31,.30),(.25,.23),(.15,.26)]):
        rock(m,x+.078*sin(i*3),sum([.26,.26,.23,.25,.22,.18][:i]),z+.13*cos(i*2),
             r,h,r*.83)
    m.beam((x,1.34,z),(x,2.53,z),.075,.095,WOOD[1])
    flag=[(x,2.49),(x+.63,2.39),(x+.45,2.23),(x+.59,2.02),(x,2.17)]
    m.panel(flag,z-.012,.031,RED)
    return m


MODELS={"abbey":abbey,"sheep":sheep,"hermit":hermit,"pass":gate,"hollow":hollow,"crest":crest}

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=OUTPUT)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    for name,builder in MODELS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        design=builder()
        if name=="hollow":
            trunk,fragment=design
            obj=trunk.mesh("SplitBeech")
            bronze=fragment.mesh("Bronze")
            bronze.parent=obj
            bronze.select_set(True)
        else:
            obj=design.mesh(name.title())
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.export_scene.gltf(
            filepath=str(args.out/f"{name}.glb"),export_format="GLB",
            export_animations=False,export_cameras=False,export_lights=False,
            export_vertex_color="MATERIAL",use_selection=True,
        )
