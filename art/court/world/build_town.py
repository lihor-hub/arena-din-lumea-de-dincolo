"""Bake the court's hand-laid plan, vertex-painted architecture and shared footprints."""

from math import cos, pi, sin
from pathlib import Path
from random import Random
import sys

import bpy

ROOT = Path(__file__).resolve().parents[3]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / 'art'))
from village import Building, courses, roof, window, chimney, diamond  # noqa: E402

OUT = ROOT / 'godot/regions/court/world'
STONE = ('837b6d', '948a79', 'a29581', 'a99d88', '756e64', '8c8173')
PAVERS = ('817a67', '8f8672', '9c9078', '776f60', 'aba08a', '948572')
TIMBER = ('67503d', '7b5940', '8f6c4a', '533b2d', '765d46')
SHAKE = ('485052', '505758', '535758', '605f56', '555451', '444c4c')
TILE = ('905c46', '9e6748', '8b543e', 'a77353', '996745')
CREAM = 'dbbe91'
INDIGO = '486477'
RED = '9c463e'
RUSSET = 'ae6747'
GOLD = 'dab16b'
IVORY = 'e7d6ad'
IRON = '373f42'
MOSS = '6b765d'

shell = Building(791)
ground = Building(963)
furnish = Building(1018)
outside = Building(153)
roofs = {}
rooms = {}
collisions = []


def footprint(x, z, w, d, h, bottom=0):
    collisions.append(((x, bottom + h / 2, z), (w, h, d)))


def obstacle(m, x, z, w, d, h, color, bottom=0):
    m.box(x, h / 2 + bottom, z, w, h, d, color)
    footprint(x, z, w, d, h, bottom)


def along_wall(m, width, height, style, tint):
    masonry = style == 'stone'
    log = style == 'log'
    m.box(0, height / 2, 0, width + .015, height, .29, TIMBER[3] if log else tint)
    if masonry:
        for face in (0, pi):
            m.place(0, .146 if face == 0 else -.146, face, courses, width,
                    .015, height - .04, 0, round(height / .31), max(1, round(width / .62)), STONE)
        m.box(0, height - .042, 0, width, .145, .394, STONE[3])
    elif log:
        count = round(height / .215)
        for i in range(count):
            h = height / count
            m.box(0, (i + .5) * h, 0, width + (.06 if i % 2 else .13), h - .019, .374,
                  m.random.choice(TIMBER))
        for x in (-width / 2, width / 2):
            m.box(x, height / 2, 0, .137, height, .388, TIMBER[3])
    else:
        m.box(0, .17, 0, width, .34, .378, STONE[2])
        m.box(0, height - .073, 0, width, .15, .382, TIMBER[3])
        for x in (-width / 2, 0, width / 2):
            m.box(x, height / 2 + .03, 0, .123, height - .09, .380, TIMBER[1])
        if width > 1.65:
            for i in (-1, 1):
                for face in (-1, 1):
                    m.beam((i * width / 2, .41, face * .176), (i * width / 4, 1.14, face * .176),
                           .091, .065, TIMBER[0])
    if width > 2.1 and style != 'stone':
        for face, direction in ((1, 0), (-1, pi)):
            m.place(0, face * .198, direction, window, 0, height * .64, .62, .68, shutters=True)


def frame(m, width, height, color, ornate=False):
    for x in (-width / 2, width / 2):
        m.box(x, height / 2, 0, .21, height, .55, color)
        m.box(x, .12, 0, .27, .23, .582, STONE[2])
        for y in (.78, 1.20, 1.63):
            m.panel(diamond(x, y, .125, .234), .276, .015, GOLD if ornate else TIMBER[2])
    m.box(0, height, 0, width + .36, .235, .62, color)
    if ornate:
        for i in range(-4, 5):
            m.panel(diamond(i * .22, height, .15, .13), .314, .02, GOLD if i % 2 == 0 else INDIGO)
    m.box(0, .026, 0, width, .052, .65, STONE[3])


def hall(name, x, z, w, d, h, doors, style, tint, ridge, tiles=SHAKE):
    """Door centers are offsets in world axes; each doorway is kept open in the footprint."""
    rooms[name] = (x, z, w, d, h)
    canopy = roofs[name] = Building(70 + len(rooms))
    roof(canopy, w + .84, d + .84, h + .028, ridge, min(d * .40, w * .36),
         tiles, 8, round(w * 2.6), x, z)
    # The roof underside has exposed tie beams; they disappear with its cutaway.
    for z_beam in (z-d*.31, z, z+d*.31):
        canopy.beam((x-w/2,h-.04,z_beam),(x+w/2,h-.04,z_beam),.17,.20,TIMBER[1])
        for side in (-1,1):
            canopy.beam((x+side*w*.44,h-.06,z_beam),(x+side*w*.25,h+.6,z_beam),.118,.128,TIMBER[0])
    for side, sign, width, cross, angle in [('S', 1, w, z+d/2, 0), ('N', -1, w, z-d/2, pi),
                                            ('E', 1, d, x+w/2, pi/2), ('W', -1, d, x-w/2, -pi/2)]:
        is_x = side in 'SN'
        along = x if is_x else z
        opening = doors.get(side)
        runs = [(-width/2, width/2)]
        if opening:
            gap, span = opening
            runs = [(-width/2, gap-span/2), (gap+span/2, width/2)]
            fx, fz = (along+gap, cross) if is_x else (cross, along+gap)
            head = min(h - .15, 2.65)
            shell.place(fx, fz, angle, frame, span, head, TIMBER[0], name in ('Church', 'Court'))
            if h > head + .125:
                obstacle(shell, fx, fz, span if is_x else .34, .34 if is_x else span,
                         h-head-.125, TIMBER[1], head+.125)
        for lo, hi in runs:
            u = along + (lo+hi)/2
            fx, fz = (u, cross) if is_x else (cross, u)
            shell.place(fx, fz, angle, along_wall, hi-lo, h, style, tint)
            footprint(fx, fz, hi-lo+.031 if is_x else .48, .48 if is_x else hi-lo+.031, h)
    if style == 'stone':
        flagstones(x, z, w, d, inside=True)
    else:
        for j in range(round(w/.23)):
            span = w/round(w/.23)
            u = x-w/2+(j+.5)*span
            middle = z + shell.random.uniform(-.35, .35)*d
            for a, b in ((z-d/2, middle), (middle, z+d/2)):
                ground.box(u, .018, (a+b)/2, span-.012, .036, b-a-.012, ground.random.choice(TIMBER))
        for u in (-w/2+.24, w/2-.24):
            ground.box(x+u, .024, z, .16, .038, d-.4, TIMBER[3])


def paver(m, x, z, w, d, color, y=.017):
    c = min(w, d) * .17
    outline = [(x-w/2+c, y, z-d/2), (x+w/2-c, y, z-d/2),
               (x+w/2, y, z-d/2+c), (x+w/2, y, z+d/2-c),
               (x+w/2-c, y, z+d/2), (x-w/2+c, y, z+d/2),
               (x-w/2, y, z+d/2-c), (x-w/2, y, z-d/2+c)]
    m.add(outline, [tuple(reversed(range(8)))], color)


def flagstones(x, z, w, d, inside=False):
    m = ground
    m.box(x, .007, z, w, .026, d, '655d50' if inside else '726e60')
    nr = max(1, round(d/(.50 if inside else .45)))
    nc = max(1, round(w/(.73 if inside else .59)))
    dz, dx = d/nr, w/nc
    for row in range(nr):
        cz = z-d/2+(row+.5)*dz
        l = x-w/2
        for i in range(nc):
            r = x-w/2+(i+1)*dx
            if i < nc-1:
                r += (.24 if row % 2 else -.17)*dx+m.random.uniform(-.10,.10)*dx
            paver(m, (r+l)/2, cz, r-l-.025, dz-.026, m.random.choice(PAVERS), .032)
            l = r


def table(x, z, w, d, h, cloth=None):
    m = furnish
    footprint(x, z, w, d, h)
    for v in (-1, 1):
        for u in (-1, 1):
            m.box(x+u*(w/2-.14), (h-.08)/2, z+v*(d/2-.13), .115, h-.08, .125, TIMBER[3])
    for i in range(5):
        m.box(x, h-.045, z+d*((i+.5)/5-.5), w, .094, d/5-.009, TIMBER[i])
    if cloth:
        for i in range(7):
            m.box(x+w*((i+.5)/7-.5), h+.005, z, w/7+.001, .024, d*.83, cloth if i%3 else IVORY)
        for i in (-1, 1):
            m.box(x+i*(w/2), h-.13, z, .035, .29, d*.83, cloth)


def bench(x, z, w, d=.40, back=False):
    m = furnish
    footprint(x, z, w, d, .86 if back else .46)
    for i in (-1, 1):
        m.box(x+i*(w/2-.18), .215, z, .14, .43, d*.92, TIMBER[3])
    m.box(x, .446, z, w, .085, d, TIMBER[2])
    if back:
        for y in (.71, .86):
            m.box(x, y, z-d/2, w, .115, .085, TIMBER[1])
        for u in (-1, 1):
            m.beam((x+u*(w/2-.18), .23, z), (x+u*(w/2-.18), .93, z-d/2), .09, .09, TIMBER[3])


def chest(x, z, w, d, h, color=TIMBER[1]):
    m = furnish
    obstacle(m, x, z, w, d, h, color)
    m.box(x, h, z, w+.05, .09, d+.05, TIMBER[2])
    for side in (-1, 1):
        m.box(x+side*w*.32, h/2, z+d/2, .055, h*.94, .036, IRON, 'metal')
        for y in (.08, h-.09):
            m.box(x+side*w*.32, y, z+d/2+.025, .04, .044, .026, GOLD, 'metal')
    m.box(x, h*.69, z+d/2, .119, .151, .048, IRON, 'metal')


def barrel(m, x, z, r, h, y=0, solid=False):
    if solid:
        footprint(x, z, 2*r, 2*r, h, y)
    m.tower([(x,y,z,r*.85,r*.85),(x,y+h*.18,z,r*.95,r*.95),
             (x,y+h*.5,z,r,r),(x,y+h*.83,z,r*.95,r*.95),
             (x,y+h,z,r*.85,r*.85)], 11, TIMBER[2])
    for k in (.19, .79):
        m.tower([(x,y+h*k-.036,z,r*.986,r*.986),(x,y+h*k+.036,z,r*.986,r*.986)],
                11, IRON, kind='metal')
    m.tower([(x,y+h+.006,z,r*.74,r*.74), (x,y+h+.017,z,r*.74,r*.74)], 11, TIMBER[3])


def jug(m, x, z, r, h, y, color):
    m.tower([(x,y,z,r*.61,r*.61), (x,y+h*.13,z,r*.85,r*.85),
             (x,y+h*.32,z,r,r), (x,y+h*.71,z,r*.65,r*.65),
             (x,y+h*.88,z,r*.43,r*.43), (x,y+h,z,r*.56,r*.56)], 10, color)
    m.tower([(x,y+h+.005,z,r*.34,r*.34),(x,y+h+.011,z,r*.34,r*.34)], 10, TIMBER[3])


def sconce(m, x, y, z):
    m.box(x, y-.16, z, .15, .22, .16, IRON, 'metal')
    m.box(x, y+.024, z, .142, .27, .14, GOLD, 'glass')
    for v in (-1, 1):
        for u in (-1, 1):
            m.box(x+u*.077,y+.023,z+v*.08,.027,.29,.027,IRON,'metal')
    m.tower([(x,y+.16,z,.133,.132),(x,y+.256,z,.052,.054)], 4, IRON, pi/4, 'metal')


def linen_bed(x, z, color):
    m = furnish
    obstacle(m, x, z, 1.23, 2.15, .47, TIMBER[0])
    m.box(x,.49,z,1.19,.13,2.1,IVORY)
    m.box(x,.59,z-.7,.91,.16,.37,CREAM)
    m.box(x,.583,z+.33,1.21,.069,1.41,color)
    for i in (-1, 1):
        m.box(x+i*.49,.583,z+.33,.046,.069,1.43,IVORY)
    m.box(x,.68,z-1.08,1.28,.45,.095,TIMBER[1])


def rug(x, z, w, d, color):
    m = ground
    m.box(x, .043, z, w, .022, d, color)
    for i in (-1, 1):
        m.box(x+i*(w/2-.11),.056,z,.057,.012,d-.17,GOLD)
        m.box(x,.056,z+i*(d/2-.11),w-.22,.012,.057,GOLD)
    for i in range(-2,3):
        for j in (-1,1):
            outline = diamond(x+j*w*.24,z+i*d*.16,w*.19,d*.102)
            m.prism([(u,.062,v) for u,v in outline],(0,-.013,0),IVORY if i%2 else GOLD)


def chapel():
    hall('Church',-13,-12,10.8,11.4,3.98,{'E':(-.1,3.16),'S':(1.05,2.30)},'log',TIMBER[1],8.17)
    m = roofs['Church']
    # The tall open belfry rides the vestibule, not the altar; the bell is visible through its louvers.
    bx,bz = -9.50,-12.1
    m.box(bx,6.69,bz,2.65,2.32,2.67,TIMBER[0])
    m.box(bx,7.83,bz,3.13,.22,3.17,TIMBER[2])
    m.box(bx,9.43,bz,2.88,.18,2.91,TIMBER[1])
    for i in (-1,1):
        for j in (-1,1):
            u,v = bx+1.24*i,bz+1.24*j
            m.box(u,8.65,v,.21,1.69,.21,TIMBER[2])
            m.beam((u,8.0,v),(bx+.58*i,8.65,v),.155,.155,TIMBER[0])
            m.beam((u,8.0,v),(u,8.65,bz+.58*j),.155,.155,TIMBER[0])
    m.tower([(bx,8.22,bz,.67,.67),(bx,8.37,bz,.61,.61),(bx,8.55,bz,.42,.42),
             (bx,8.97,bz,.29,.29),(bx,9.10,bz,.17,.17)],14,'9d865a',kind='metal')
    m.beam((bx,9.04,bz),(bx,9.42,bz),.14,.14,TIMBER[3])
    roof(m,3.36,3.36,9.51,13.55,1.67,SHAKE,13,12,bx,bz)
    m.box(bx,13.77,bz,.08,.75,.08,IRON,'metal')
    m.box(bx,13.86,bz,.60,.076,.076,IRON,'metal')
    rug(-13,-12.1,6.95,2.17,RED)
    for x in (-9.8,-11.2,-12.6):
        for z in (-15.55,-8.65):
            bench(x,z,1.03,.39,True)
    table(-16.75,-12.1,1.05,2.38,.93,RED)
    for z in (-12.85,-12.5,-11.7,-11.29):
        furnish.tower([(-16.80, .93, z, .055,.055),(-16.80,1.21,z,.052,.052)],7,IVORY)
        furnish.tower([(-16.80,1.21,z,.037,.037),(-16.80,1.29,z,.014,.014)],6,GOLD,kind='glass')
    table(-14.65,-13.85,1.51,.69,.88)
    furnish.box(-14.65,.92,-13.80,.68,.069,.47,IVORY)
    furnish.box(-14.65,.963,-13.80,.025,.018,.49,TIMBER[2])
    for i in range(-2,3):
        furnish.box(-14.48,.962,-13.78+i*.067,.21,.009,.009,TIMBER[2])
    # Polychrome standing icon screen. Its side paths lead around it to the sacristy chest.
    for z in (-14.3,-13.2,-11,-9.9):
        furnish.box(-17.94,1.81,z,.19,1.325,.82,TIMBER[1])
        furnish.box(-17.83,1.81,z,.039,1.125,.665,INDIGO if z < -12 else RED)
        furnish.tower([(-17.78,1.91,z,.029,.25),(-17.76,1.92,z,.03,.25)],12,GOLD)
        furnish.box(-17.74,1.80,z,.024,.52,.047,IVORY)
        furnish.box(-17.72,1.91,z,.024,.053,.33,IVORY)
    chest(-16.38,-8.4,1.48,.64,.59)
    # Bastion-shaped stone font, with an open register of baptisms to one side.
    bx,bz=-9.62,-14.02
    furnish.tower([(bx,0,bz,.53,.53),(bx,.16,bz,.43,.43),(bx,.55,bz,.24,.24),
                   (bx,.76,bz,.53,.53),(bx,.87,bz,.55,.55),(bx,.89,bz,.41,.41),
                   (bx,.68,bz,.30,.30)],10,STONE[3])
    furnish.tower([(bx,.687,bz,.30,.30),(bx,.691,bz,.37,.37)],11,'546662',kind='metal')
    footprint(bx,bz,1.10,1.10,.88)
    bench(-8.57,-13.93,.63,.40)
    furnish.box(-8.57,.51,-13.93,.43,.038,.29,IVORY)
    # A ladder and freely hanging rope identify the approach to the upper bell.
    for z in (-10.43,-9.87):
        shell.beam((-8.09,.075,z),(-7.82,4.96,z),.106,.108,TIMBER[1])
    for j in range(15):
        y=.25+j*.311
        x=-8.09+(y/4.96)*.27
        shell.beam((x,y,-10.44),(x,y,-9.85),.071,.080,TIMBER[2])
    footprint(-8.02,-10.16,.33,.64,4.96)
    shell.beam((-9.31,1.43,-10.24),(-9.45,5.63,-10.34),.043,.044,'a58b62')
    shell.tower([(-9.31,1.36,-10.24,.084,.085),(-9.31,1.47,-10.24,.074,.071)],8,GOLD)
    # A painted Judgement on the vestibule's outside timber, facing the market.
    shell.place(-7.37,-9.25,pi/2,judgement)
    sconce(furnish,-10.65,2.48,-17.35)
    sconce(furnish,-16.3,2.32,-6.67)


def judgement(m):
    m.box(0,2.11,0,1.70,1.19,.114,TIMBER[3])
    m.box(0,2.11,.066,1.54,1.04,.031,CREAM)
    m.box(0,2.12,.087,1.43,.93,.018,'666c78')
    m.panel([(-.70,1.66),(.70,1.66),(.70,1.86),(-.70,1.92)],.100,.010,'846048')
    for x,y,size,color in [(-.51,2.13,.37,RED),(-.26,2.05,.28,INDIGO),(0,2.42,.51,IVORY),
                           (.26,2.05,.28,GOLD),(.51,2.13,.37,MOSS)]:
        m.panel(diamond(x,y,.23,.27),.106,.018,GOLD)
        m.panel([(x-.043,y-.082),(x+.043,y-.082),(x+.12,y-size),(x-.12,y-size)],.125,.017,color)
        m.panel(diamond(x,y+.005,.095,.105),.130,.018,'b98c65')
    m.beam((-.22,2.22,.13),(.23,2.22,.13),.033,.026,TIMBER[3])


def court():
    hall('Court',13,7,10.5,9.8,4.35,{'W':(0,3.7),'N':(2.4,2.55)},'plaster','c0a184',7.23,TILE)
    roof(roofs['Court'],4.16,4.52,2.88,4.12,1.04,TILE,6,13,6.84,7)
    for zz in (4.96,9.04):
        obstacle(shell,5.06,zz,.28,.31,2.9,TIMBER[2])
        shell.beam((5.06,2.13,zz),(5.60,2.78,zz),.11,.12,TIMBER[1])
    rug(13.13,7.05,5.91,3.52,INDIGO)
    table(14.98,5.03,4.16,1.04,.91,RED)
    bench(14.98,3.86,3.24,.49,True)
    chest(16.95,10.85,1.53,.61,.68)
    for z in (4.1,10.1):
        sconce(furnish,17.90,2.58,z)
    for x in (10.3,14.4):
        bench(x,10.64,1.9,.46,True)
    # Court standard: a split hem and stitched diamond around a hammered three-armed cross.
    for x in (12.68,16.62):
        furnish.beam((x-.59,3.89,2.69),(x+.59,3.89,2.69),.065,.065,IRON,'metal')
        furnish.panel([(x-.50,3.84),(x+.50,3.84),(x+.50,2.37),(x,2.63),(x-.50,2.37)],2.69,.043,RED)
        furnish.panel(diamond(x,3.33,.69,.63),2.742,.028,GOLD)
        furnish.box(x,3.31,2.778,.075,.36,.021,RED)
        furnish.box(x,3.34,2.778,.29,.063,.021,RED)
    for x in (13.81,14.70,16.05):
        furnish.box(x,.932,5.08,.38,.034,.34,IVORY)
    jug(furnish,16.60,5.12,.13,.31,.917,INDIGO)


def jail():
    hall('Jail',-15,9,9,9.0,3.68,{'E':(0,3.32),'N':(-1.3,2.27)},'stone','635e56',5.81)
    # Two grilles, and an unbarred circulation strip between them and the visitor's side.
    for z in (7.2,11.88):
        for i in range(15):
            x=-19.30+.35*i
            furnish.box(x,1.224,z,.089,2.448,.097,IRON,'metal')
        for y in (.398,1.52,2.43):
            furnish.box(-16.88,y,z,5.08,.09,.13,IRON,'metal')
        footprint(-16.88,z,5.08,.16,2.45)
    for i in range(15):
        furnish.box(-14.43,1.22,7.23+i*.33,.095,2.44,.088,IRON,'metal')
    for y in (.40,1.52,2.43):
        furnish.box(-14.43,y,9.54,.12,.08,4.68,IRON,'metal')
    footprint(-14.43,9.54,.14,4.68,2.45)
    for z in (6.14,12.8):
        bench(-17.76,z,2.05,.51)
        jug(furnish,-18.48,z+.48,.19,.33,.041,RUSSET)
    table(-11.77,11.56,1.35,.67,.78)
    jug(furnish,-11.8,11.54,.12,.19,.78,IVORY)
    chest(-11.69,6.27,1.14,.63,.61)
    barrel(furnish,-15.58,12.55,.37,.79,solid=True)
    for z in (6.2,12.14):
        sconce(furnish,-10.77,2.23,z)
    # Lime-washed alcove at the service entrance, with a scratch tally on the jamb.
    shell.box(-17.675,1.41,4.266,.12,.62,.064,CREAM)
    for j in range(5):
        shell.beam((-17.72+j*.024,1.23,4.309),(-17.72+j*.024,1.56,4.309),.011,.013,TIMBER[3])


def infirmary():
    hall('Infirmary',13,-12,10,9,3.36,{'W':(0,3.1),'N':(0,2.52)},'plaster','d8c6a9',5.93,TILE)
    rug(12.54,-11.90,5.30,1.94,INDIGO)
    for i,x in enumerate((10.42,14.9,16.69)):
        linen_bed(x,-14.75,RED if i==0 else INDIGO)
    table(14.45,-9.09,2.36,.98,.85,INDIGO)
    # The fourth bed is still made; no one remembers whose pillow was folded this way.
    linen_bed(16.72,-9.27,CREAM)
    furnish.box(16.52,.645,-9.04,.69,.07,.45,IVORY)
    for x,z,r,h,c in [(13.76,-9.24,.13,.22,RED),(14.04,-9.34,.12,.28,CREAM),
                       (14.33,-9.14,.20,.18,INDIGO),(14.82,-9.36,.15,.35,MOSS)]:
        jug(furnish,x,z,r,h,.85,c)
    table(16.64,-11.79,1.34,.90,.86)
    furnish.box(16.51,.904,-11.86,.42,.058,.36,IVORY)
    chest(9.90,-8.91,1.47,.60,.68)
    # The wash-yard meets the back door and continues west underneath the rampart.
    for x in (10.72,15.52):
        table(x,-17.95,1.75,.74,.56)
        furnish.box(x,.57,-17.94,1.54,.038,.64,'4c645e','metal')
        for z in (-18.295,-17.595):
            furnish.box(x,.64,z,1.82,.20,.09,TIMBER[1])
        for q in (-.875,.875):
            furnish.box(x+q,.64,-17.945,.08,.20,.74,TIMBER[1])
    rack(16.92,-18.72)
    sconce(outside,14.22,2.25,-16.76)
    for x in (11.54,16.47):
        sconce(furnish,x,2.1,-7.77)
    # Bundled herbs and strung linen, clear of the circulation strip.
    furnish.beam((12.6,2.39,-9.17),(16.72,2.39,-9.17),.074,.095,TIMBER[2])
    for i in range(13):
        x=12.83+i*.28
        for j in (-1,0,1):
            furnish.beam((x,2.38,-9.18),(x+j*.087,2.08-(i%3)*.06,-9.19+j*.042),.028,.051,
                         MOSS if i%3 else GOLD)


def homes():
    hall('Dyer',-15.35,-.65,8.10,6.92,3.05,{'E':(-.60,3.06)},'plaster','bdaba1',5.84)
    hall('Baker',15.6,-1.36,8.8,5.88,3.07,{'W':(0,2.85),'E':(0,2.21)},'plaster',CREAM,5.66,TILE)
    for name,x,z in [('Dyer',-18.22,-2.61),('Baker',18.52,-2.89)]:
        chimney(roofs[name],x,z,3.02,6.06,False)
        obstacle(furnish,x,z,1.24,1.07,1.03,STONE[0])
        furnish.box(x,.61,z+.549,.50,.40,.031,IRON)
        furnish.box(x,.47,z+.574,.23,.095,.028,RUSSET)
    linen_bed(-17.93,1.17,INDIGO)
    table(-15.27,-2.62,2.34,.76,.83,INDIGO)
    for i in range(3):
        jug(furnish,-16.03+i*.38,-2.74,.146,.27,.823,(INDIGO,RED,MOSS)[i])
    for i in range(4):
        furnish.box(-15.99+i*.33,.847,-2.49,.25,.034,.115,(GOLD,CREAM,RED,INDIGO)[i])
    rug(-15.27,-.67,2.20,2.43,RED)
    cradle(-17.18,-.56)
    sconce(furnish,-17.86,2.05,-3.84)
    table(14.84,-2.99,2.50,.87,.85,RED)
    bench(14.47,.70,2.62,.49,True)
    chest(18.5,.71,1.06,.6,.54)
    for i in range(5):
        for j in range(2):
            x=14.09+i*.38
            z=-3.17+j*.34
            furnish.tower([(x,.852,z,.135,.109),(x,.91,z,.148,.113),(x,.98,z,.09,.066)],8,GOLD)
            furnish.beam((x-.072,.969,z),(x+.068,.963,z),.014,.016,IVORY)


def cradle(x,z):
    m=furnish
    footprint(x,z,.80,1.14,.66)
    for y in (.22,.42):
        m.box(x,y,z,.67,.092,1.11,TIMBER[2])
    for s in (-1,1):
        m.panel([(x-.49,.09),(x+.49,.09),(x+.29,.023),
                 (x-.29,.023)],z+s*.42,.10,TIMBER[1])
        m.box(x+s*.36,.45,z,.07,.29,1.09,TIMBER[0])
        m.box(x,.47,z+s*.54,.76,.35,.098,TIMBER[1])
    m.box(x,.506,z,.56,.11,.95,IVORY)
    m.box(x,.57,z-.09,.52,.034,.59,RED)
    m.box(x,.59,z+.11,.47,.031,.13,CREAM)
    for i in range(6):
        m.box(x+(i-2.5)*.064,.608,z+.14,.016,.009,.025,TIMBER[2])


def awning(x, z, w, d, cloth):
    m = outside
    for u in (-1,1):
        for v in (-1,1):
            h = 2.51+.16*v
            obstacle(m,x+u*(w/2),z+v*(d/2),.114,.114,h,TIMBER[1])
            m.beam((x+u*w/2,h-.4,z+v*d/2),(x+u*(w/2-.38),h-.05,z+v*d/2),.074,.074,TIMBER[0])
    for i in range(9):
        u=x+w*((i+.5)/9-.5)
        width=w/9+.027
        tint=cloth if i%3!=2 else IVORY
        m.prism([(u-width/2,2.34,z-d/2-.2),(u+width/2,2.34,z-d/2-.2),
                 (u+width/2,2.68,z+d/2+.19),(u-width/2,2.68,z+d/2+.19)],(0,-.024,0),tint)
        m.panel([(u-width/2,2.67),(u+width/2,2.67),(u+width/2,2.535),(u,2.495),
                 (u-width/2,2.535)],z+d/2+.18,.034,tint)


def market():
    for i,(x,z) in enumerate(((-4.65,9.1),(4.5,1.8),(-4.95,-.35),(4.82,-8.6),(-3.92,-11.8))):
        awning(x,z,3.23,2.63,(RED,INDIGO,INDIGO,RUSSET,RED)[i])
        table(x,z-.32,2.72,.87,.83,RED if i%2 else None)
        if i in (0,3):
            for j in range(6):
                for k in range(2):
                    furnish.box(x+(j-2.5)*.37,.857+k*.071,z-.36,.34,.065,.51,
                                [IVORY,RUSSET,INDIGO,MOSS,GOLD,RED][(i+j+k)%6])
        elif i==1:
            for j in range(5):
                u=x+(j-2)*.43
                furnish.tower([(u,.83,z-.32,.188,.18),(u,.856,z-.32,.19,.18)],10,IVORY)
                furnish.tower([(u,.856,z-.32,.15,.143),(u,.92,z-.32,.144,.139),
                               (u,.94,z-.32,.117,.127)],11,GOLD if j==3 else RUSSET)
                furnish.box(u,.946,z-.32,.087,.014,.028,CREAM)
        else:
            for j in range(5):
                jug(furnish,x+(j-2)*.43,z-.31,.135+(j%3)*.022,.31+(j%2)*.135,.83,
                    (RUSSET,INDIGO,CREAM)[(i+j)%3])
        barrel(furnish,x+1.33,z-.97,.255,.66,solid=True)
    # Market cistern: no suggestion that this is the valley well portal.
    x,z=-3.25,-5.22
    outside.tower([(x,0,z,1.03,1.03),(x,.16,z,1.03,1.03),(x,.18,z,.92,.92),(x,.82,z,.92,.92),
                   (x,.9,z,.99,.99),(x,.96,z,1.01,1.01),(x,.966,z,.73,.73),
                   (x,.44,z,.73,.73)], 16, STONE[1])
    outside.tower([(x,.461,z,.72,.72),(x,.469,z,.72,.72)],16,'425951',kind='metal')
    footprint(x,z,2.04,2.04,.96)
    for q in (-1,1):
        outside.box(x+.88*q,1.74,z,.16,1.61,.17,TIMBER[2])
    outside.beam((x-1.01,2.44,z),(x+1.01,2.44,z),.12,.12,TIMBER[1])
    outside.beam((x+.05,2.42,z),(x+.05,1.27,z),.032,.03,GOLD)
    barrel(furnish,x+.05,z,.23,.34,1.05)
    # Two wheel ruts in the mud under the cart and a table of unclaimed bread bowls.
    cart(-4.61,15.2)
    for i in range(3):
        chest(8.67+i*.82,16.78,.64,.58,.46)
    table(9.45,16.25,2.62,.73,.78)
    for i in range(4):
        x=8.53+i*.60
        furnish.tower([(x,.781,16.23,.155,.132),(x,.827,16.23,.177,.155)],9,CREAM)
        if i!=2:
            furnish.tower([(x,.831,16.23,.106,.094),(x,.881,16.23,.132,.099),
                           (x,.92,16.23,.075,.061)],8,GOLD)
    for x,z in [(-7.3,12.41),(7.7,1.28),(-6.07,-17.07),(7.45,-17.12)]:
        barrel(furnish,x,z,.31,.59,solid=True)
        jug(furnish,x-.42,z+.17,.16,.29,.02,RUSSET)
    rack(-19.96,-8.89)
    rack(19.51,-11.27)
    for z in (-9.8,-4.41,2.75):
        sconce(outside,-21.36,2.23,z)
    for x,z in [(-9.8,-17.9),(-7.5,-19.2),(-12.0,-20.4)]:
        # Ordinary graves: worn crosses in a small yard in the shadow of the belfry.
        obstacle(outside,x,z,.28,.24,.63,STONE[3])
        outside.box(x,.46,z,.56,.14,.204,STONE[3])
        paver(ground,x,z-.56,.61,1.15,STONE[1],.047)


def rack(x, z):
    m=outside
    for end in (-1,1):
        m.box(x,1.59,z+end*1.13,.098,2.2,.096,TIMBER[2])
    for j in range(7):
        u=z+(j-3)*.255
        tint=(IVORY,IVORY,CREAM,RUSSET,IVORY,MOSS,IVORY)[j]
        height=2.57+abs(j-3)*.024
        m.prism([(x,height,u-.126),(x,height,u+.123),
                 (x-.04,height-.39-(j%3)*.13,u+.133),(x-.08,height-.45-(j%3)*.11,u-.115)],
                (.018,0,0),tint)
    m.beam((x,2.64,z-1.11),(x,2.64,z+1.11),.029,.025,TIMBER[3])


def cart(x,z):
    m = outside
    footprint(x,z,2.06,2.52,.98)
    m.box(x,.59,z,1.67,.20,2.34,TIMBER[1])
    for i in (-1,1):
        for y in (.74,.925):
            m.box(x+.86*i,y,z,.086,.16,2.38,TIMBER[2])
        m.beam((x+.69*i,.53,z+1.1),(x+1.02*i,.45,z+2.10),.12,.13,TIMBER[3])
        for j in range(10):
            a=j*pi/5
            b=(j+1)*pi/5
            p=(x+i*.99,.47+.455*cos(a),z+.455*sin(a))
            q=(x+i*.99,.47+.455*cos(b),z+.455*sin(b))
            m.beam(p,q,.076,.115,IRON,'metal')
            m.beam((x+i*.99,.47,z),p,.061,.079,TIMBER[2])
        m.box(x+i*1.03,.47,z,.10,.197,.172,IRON,'metal')
    for i in range(4):
        barrel(m,x+(i%2-.5)*.67,z+(i//2-.5)*.84,.261,.47,.692)


def bastion(x,z):
    m=outside
    obstacle(m,x,z,4.35,3.56,4.66,'6e685e')
    for u,v,angle,width in ((0,1.78,0,4.35), (0,-1.78,pi,4.35),
                            (2.18,0,pi/2,3.55),(-2.18,0,-pi/2,3.55)):
        m.place(x+u,z+v,angle,courses,width,.05,4.60,0,12,7,STONE)
    m.box(x,4.65,z,4.67,.32,3.86,STONE[3])
    m.box(x,5.36,z,4.28,1.25,3.45,TIMBER[3])
    for i in range(14):
        for v in (-1,1):
            m.box(x+(i-6.5)*.30,5.28,z+v*1.781,.255,1.31 if i%4!=2 else .80,.156,
                  TIMBER[i%len(TIMBER)])
    roof(m,5.02,4.28,6.09,8.90,1.85,SHAKE,10,17,x,z)


def gate(z, main):
    m = outside
    for side in (-1,1):
        bastion(side*4.25,z)
    # Raised gallery across the gateway. The physical portal lands on the cobbled apron.
    m.box(0,4.69,z,4.27,1.37,2.52,TIMBER[2])
    m.box(0,4.015,z,4.31,.21,2.71,STONE[3])
    for i in range(14):
        for face in (-1,1):
            m.box((i-6.5)*.30,4.74,z+face*1.31,.274,.94 if i%4!=2 else .53,.085,TIMBER[i%5])
    roof(m,4.87,3.20,5.41,6.56,.63,SHAKE,7,15,0,z)
    for side in (-1,1):
        for face in (-1,1):
            at=z+face*1.51
            m.beam((side*2.08,2.18,at),(side*1.18,3.91,at),.287,.337,TIMBER[0])
            sconce(m,side*2.02,2.38,z+face*1.69)
    banner = INDIGO if main else RED
    for side in (-1,1):
        u=4.25*side
        front=z+(-1 if main else 1)*1.90
        m.panel([(u-.42,4.25),(u+.42,4.25),(u+.42,2.89),(u,3.02),(u-.42,2.89)],front,.067,banner)
        m.panel(diamond(u,3.68,.629,.643),front+.07,.018,GOLD)


def curtain():
    m=outside
    # The engine's boundary is behind the dressed inner faces of the rampart.
    for sign in (-1,1):
        x=sign*22
        m.box(x,2.08,0,.92,4.16,46.6,STONE[0])
        m.place(x-sign*.47,0,-sign*pi/2,courses,46.7,.02,4.10,0,9,38,STONE)
        m.box(x,4.14,0,1.01,.22,46.5,STONE[3])
        footprint(x,0,1.0,46.0,4.25)
        for i in range(-12,13):
            m.box(x,4.53,i*1.78,.93,.64,.95,STONE[(i+2)%6])
    for sign in (-1,1):
        z=sign*23
        for side in (-1,1):
            x=side*12.89
            m.box(x,2.1,z,18.3,4.20,.95,STONE[0])
            m.place(x,z-sign*.489,pi if sign>0 else 0,courses,18.3,.01,4.16,0,9,16,STONE)
            m.box(x,4.17,z,18.3,.24,1.05,STONE[3])
            footprint(x,z,18.3,1.04,4.3)
            for i in range(11):
                m.box(side*(4.42+i*1.68),4.54,z,.95,.64,.94,STONE[(i+4)%6])
        # The old engine boundary remains behind closed double leaves.
        for i in range(16):
            m.box((i-7.5)*.258,1.77,z,.246,3.54,.40,TIMBER[i%5])
        for y in (.55,2.71):
            m.box(0,y,z,4.18,.16,.52,IRON,'metal')
        footprint(0,z,4.25,.78,3.6)
        gate(z*.92,sign>0)


def ground_plan():
    m=ground
    # Packed earth is an irregular painted surface, not the floor's fallback box.
    dirt = ('82775f','80725e','867760','8c7c65','817661','877b66','847460')
    rng=Random(81)
    verts=[]
    count=20
    for j in range(count+1):
        for i in range(count+1):
            x=(i/count-.5)*43.9
            z=(j/count-.5)*45.9
            if 0<i<count: x+=rng.uniform(-.45,.45)
            if 0<j<count: z+=rng.uniform(-.45,.45)
            verts.append((x,.012,z))
    step=count+1
    for j in range(count):
        for i in range(count):
            l=j*step+i
            for indices in [(l,l+step,l+1),(l+1,l+step,l+step+1)]:
                m.add([verts[k] for k in indices],[(0,1,2)],rng.choice(dirt))
    # A rusted spine of wet cobbles bisects two lighter limestone aprons.
    flagstones(0,0,5.0,45)
    for x,z,w,d in [(-6.19,7.38,7.37,6.16),(5.05,7.05,5.10,4.10),(-5.10,-12.06,5.2,4.0),
                      (5.20,-11.98,5.4,3.87),(-15.65,3.45,8.6,1.2),(-19.65,-6.48,2.2,20.05),
                      (19.69,6.7,2.35,23.1),(10.61,16.6,10.2,2.44),(-16.2,17.4,6.1,2.22)]:
        flagstones(x,z,w,d)
    # Broken drainage channels, dark puddles, narrow tufts and loose stones break up the packed earth.
    rng=Random(127)
    for side in (-1,1):
        for j in range(92):
            z=-21.7+j*.483
            x=side*(2.68+.13*sin(z*.64))
            paver(m,x,z,.39,.39,rng.choice(('625f53','777665','686457')), .026)
        for x,z in [(side*2.75,12.72),(side*2.78,-17.95),(side*7.54,-5.21),(side*19.98,10.63)]:
            m.tower([(x,.035,z,.18,.42),(x,.041,z,.24,.63)],7,'4c5956',.22,'metal')
            m.prism([(x-.073,.047,z-.16),(x+.019,.047,z-.32),(x+.06,.047,z-.17),
                     (x+.014,.047,z+.20)],(0,-.006,0),'79837a')
    for _ in range(560):
        x=rng.uniform(-21.7,21.7)
        z=rng.uniform(-21.0,21.0)
        if abs(x)<3 or any(abs(x-u)<w/2+.12 and abs(z-v)<d/2+.12 for u,v,w,d,_ in rooms.values()):
            continue
        # Low stones are visual only and never snag feet.
        if rng.random()<.30 and abs(x)>17:
            for i in range(3):
                u=x+rng.uniform(-.14,.14)
                v=z+rng.uniform(-.15,.15)
                m.beam((u,.025,v),(u+rng.uniform(-.07,.08),rng.uniform(.09,.18),v+.03),.013,.028,MOSS)
        else:
            w=rng.uniform(.058,.21)
            paver(m,x,z,w,w*.64,rng.choice(PAVERS),.027)


def hillside():
    """Distant low silhouette: walled town sits on a shoulder, not on a literal platform."""
    m=outside
    rng=Random(901)

    def level(x,z):
        away=max(0,abs(x)-21.8,abs(z)-22.8)
        rise=min(1.,away/19.)
        return -.29+rise*(.83+2.4*sin(x*.085-z*.13)+3.79*cos(x*.066+z*.051))

    xs=[-66,-54,-45,-36,-29,-22,-13,0,13,22,29,36,45,54,66]
    zs=[-66,-54,-45,-37,-30,-23,-13,0,13,23,30,37,45,54,66]
    meadow=('777d66','858e75','7d886d','79856d','788567','899177')
    for a,b in zip(xs,xs[1:]):
        for c,d in zip(zs,zs[1:]):
            if abs((a+b)/2)<22 and abs((c+d)/2)<23: continue
            verts=[(x,level(x,z),z) for x,z in [(a,c),(a,d),(b,d),(b,c)]]
            for i,j,k in [(0,1,3),(1,2,3)]:
                m.add([verts[i],verts[j],verts[k]],[(0,1,2)],rng.choice(meadow))
    for _ in range(82):
        x=rng.uniform(-54,54)
        z=rng.uniform(-54,54)
        if abs(x)<25 and abs(z)<25: continue
        size=rng.uniform(.59,1.55)
        base=level(x,z)-.57
        m.tower([(x,base,z,.13,.12),(x,base+2.5*size,z,.08,.08)],6,TIMBER[0])
        if abs(z)>43 or abs(x)>42:
            for i in range(3):
                y=base+(i*.65+1.05)*size
                r=(1.03-i*.21)*size
                m.tower([(x,y,z,r,r*.79),(x+.17,y+1.67*size,z+.09,.02,.02)],7,
                        rng.choice(('667362','586f62','677c6a','7e8d70')))
        else:
            for i in range(3):
                u=x+(i-1)*.52*size
                y=base+(2.19+i*.29)*size
                r=(1.10-i*.12)*size
                m.tower([(u,y-.66,z,r*.42,r*.51),(u,y,z,r,r*.86),
                         (u+.16,y+.83*size,z,r*.67,r*.66),(u+.33,y+1.11*size,z,.25,.23)],7,
                        rng.choice(('717e5b','76866b','7b8866','83906a')))


def vec(value):
    return 'Vector3(' + ', '.join(f'{v:.4f}'.rstrip('0').rstrip('.') or '0' for v in value) + ')'


def save_layout():
    lines = ['extends RefCounted', '## Generated by art/court/world/build_town.py.', '', 'const COLLISION := [']
    lines += [f'\t[{vec(p)}, {vec(dim)}],' for p,dim in collisions]
    lines += [']', '', 'const ROOMS := {']
    for name,(x,z,w,d,h) in rooms.items():
        a=(x-w/2+.22,z-d/2+.22,w-.44,d-.44)
        area=', '.join(f'{v:.3f}'.rstrip('0').rstrip('.') for v in a)
        lines.append(f"\t'{name}': [Rect2({area}), {h}],")
    lines += ['}', '']
    (OUT/'layout.gd').write_text('\n'.join(lines), encoding='utf8')


def main():
    chapel()
    court()
    jail()
    infirmary()
    homes()
    market()
    curtain()
    ground_plan()
    hillside()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, builder in [('Paving',ground),('TimberAndStone',shell),('Furnishings',furnish),('Streets',outside)]:
        builder.mesh(name)
    for name,builder in roofs.items():
        builder.mesh(name+'Roof')
    bpy.ops.export_scene.gltf(filepath=str(OUT/'town.glb'), export_format='GLB',
                              export_yup=True, export_materials='EXPORT', export_cameras=False,
                              export_lights=False, export_normals=True, export_all_vertex_colors=True)
    save_layout()


if __name__ == '__main__':
    main()
