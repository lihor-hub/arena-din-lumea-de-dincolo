"""Generate the rigid fighter heads with Blender 4.5's Python module.

Run python art/heads.py from the checkout with bpy 4.5 installed.
Dimensions and positions below are in Godot local metres, +X forward and
+Z toward the camera. The fighter rig supplies the beast's reflection.
"""

import argparse
from math import asin, atan2, copysign, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parents[1] / "godot" / "art"


def paint(name, rgb, roughness=.8, metal=0, glow=0):
    def linear(channel):
        return channel / 12.92 if channel < .04045 else ((channel + .055) / 1.055) ** 2.4

    color = tuple(linear(int(rgb[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1,)
    material = bpy.data.materials.new(name)
    material.diffuse_color = color
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Emission Color"].default_value = color
    shader.inputs["Emission Strength"].default_value = glow
    return material


class Head:
    def __init__(self, palette):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.palette = {key: paint(name, *spec) for key, name, *spec in palette}

    def add(self, vertices, faces, colors):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(offset + i for i in face) for face in faces)
        self.colors.extend(colors)

    def loft(self, rings, color, accents=None):
        """Close a stack of perimeter loops. A one-vertex loop forms a tip."""
        vertices, faces, colors = [], [], []
        accents = accents or {}
        previous = None
        for row, ring in enumerate(rings):
            current = list(range(len(vertices), len(vertices) + len(ring)))
            vertices.extend(ring)
            if previous is None:
                if len(current) > 1:
                    faces.append(tuple(reversed(current)))
                    colors.append(color)
            else:
                count = max(len(previous), len(current))
                for i in range(count):
                    j = (i + 1) % count
                    if len(previous) == 1:
                        face = (previous[0], current[j], current[i])
                    elif len(current) == 1:
                        face = (previous[i], previous[j], current[0])
                    else:
                        face = (previous[i], previous[j], current[j], current[i])
                    faces.append(face)
                    colors.append(accents.get((row - 1, i), color))
            previous = current
        if len(current) > 1:
            faces.append(tuple(current))
            colors.append(color)
        self.add(vertices, faces, colors)

    def revolve(self, levels, color, count=12, accents=None, phase=0):
        rings = [
            [(x + rx * cos(angle), y, rz * sin(angle))
             for angle in (phase + tau * i / count for i in range(count))]
            for x, y, rx, rz in levels
        ]
        self.loft(rings, color, accents)

    def sweep(self, sections, color, count=6, accents=None):
        """Sweep an oval along a curved spine. The two radii are across and along Z."""
        points = [Vector(center) for center, _, _ in sections]
        rings = []
        for i, (center, width, depth) in enumerate(sections):
            if width == depth == 0:
                rings.append([center])
                continue
            axis = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            across = axis.cross(Vector((0, 0, 1))).normalized()
            along = across.cross(axis).normalized()
            rings.append([
                points[i] + across * (width * cos(angle)) + along * (depth * sin(angle))
                for angle in (tau * j / count for j in range(count))
            ])
        self.loft(rings, color, accents)

    def relief(self, outline, ridge, color, side=1, highlights=None):
        """Make a raised, closed polygon on one side of the head."""
        count = len(outline)
        back = tuple(sum(p[axis] for p in outline) / count for axis in range(3))
        points = [*outline, ridge, (back[0], back[1], back[2] - .009)]
        vertices = [(x, y, side * z) for x, y, z in points]
        faces = [(i, (i + 1) % count, count) for i in range(count)]
        faces.extend(((i + 1) % count, i, count + 1) for i in range(count))
        colors = [(highlights or {}).get(i, color) for i in range(count)] + [color] * count
        self.add(vertices, faces, colors)

    def mesh(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        slots = {key: i for i, key in enumerate(self.palette)}
        for material in self.palette.values():
            mesh.materials.append(material)
        for polygon, color in zip(mesh.polygons, self.colors, strict=True):
            polygon.material_index = slots[color]
        editable = bmesh.new()
        editable.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(editable, faces=list(editable.faces))
        editable.to_mesh(mesh)
        editable.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def line(head, points, width, color):
    head.sweep([(point, width, width) for point in points], color, 4)


# Cross sections give the front and back depths and the cheek-to-cheek radius.
PROFILE = [
    (-.237, .068, -.111, .049), (-.215, .127, -.147, .084),
    (-.181, .155, -.159, .109), (-.147, .163, -.171, .127),
    (-.113, .174, -.177, .133), (-.084, .169, -.181, .143),
    (-.049, .156, -.180, .150), (-.018, .147, -.177, .156),
    (.016, .145, -.174, .150), (.047, .153, -.173, .148),
    (.078, .166, -.169, .146), (.122, .151, -.159, .139),
    (.166, .118, -.134, .116), (.214, .059, -.098, .066),
]
NOSE = [(-.073, 0), (-.063, .004), (-.052, .025), (-.041, .063),
        (-.028, .077), (-.012, .064), (.015, .048), (.043, .027),
        (.077, .012), (.109, 0)]


def interpolate(table, y):
    if y <= table[0][0]:
        return table[0][1:]
    if y >= table[-1][0]:
        return table[-1][1:]
    i = next(i for i in range(len(table) - 1) if table[i + 1][0] >= y)
    a, b = table[i:i + 2]
    p, q = table[max(0, i - 1)], table[min(i + 2, len(table) - 1)]
    h = b[0] - a[0]
    t = (y - a[0]) / h
    return tuple(
        (2*t**3 - 3*t*t + 1)*u + (t**3 - 2*t*t + t)*h*(v - w)/(b[0] - p[0])
        + (-2*t**3 + 3*t*t)*v + (t**3 - t*t)*h*(j - u)/(q[0] - a[0])
        for w, u, v, j in zip(p[1:], a[1:], b[1:], q[1:])
    )


def gaussian(value, center, width):
    return exp(-((value - center) / width)**2)


def ramp(a, b, x):
    t = max(0.0, min(1.0, (x-a)/(b-a)))
    return t*t*(3-2*t)


def mouth_height(z):
    return -.103 + .006 * (abs(z)/.061)**1.4 - .003 * gaussian(z, 0, .011)


def face_depth(y, z, depth):
    u = abs(z)
    mouth = mouth_height(z)
    nose, = interpolate(NOSE, y)
    return (depth
            + nose * gaussian(z, 0, .024 + .012*gaussian(y, -.038, .024))
            + .024*gaussian(u, .027, .015)*gaussian(y, -.048, .014)
            - .011*gaussian(u, .028, .010)*gaussian(y, -.059, .007)
            + .024*gaussian(u, .090, .044)*gaussian(y, -.036, .031)
            - .014*gaussian(u, .082, .049)*gaussian(y, .020, .025)
            + .012*gaussian(u, .077, .051)*gaussian(y, .057, .018)
            + .015*gaussian(z, 0, .074)*gaussian(y, -.086, .022)
            + .007*gaussian(z, 0, .044)*gaussian(y, mouth+.010, .007)
            + .010*gaussian(z, 0, .045)*gaussian(y, mouth-.010, .008)
            - .010*gaussian(z, 0, .063)*gaussian(y, mouth, .004)
            + .011*gaussian(z, 0, .058)*gaussian(y, -.161, .020))


def skin_at(y, angle):
    front, back, width = interpolate(PROFILE, y)
    c = cos(angle)
    z = width*sin(angle)
    mid = (front + back)/2
    x = mid + (front-mid)*copysign(abs(c)**(.65 if c > 0 else .87), c)
    if c > 0:
        x = face_depth(y, z, x)
    return (x, y, z)


def front_at(y, z):
    _, _, width = interpolate(PROFILE, y)
    return skin_at(y, asin(max(-.999, min(.999, z/width))))


def complexion(point):
    x, y, z = point
    noise = .018*sin(167*x + 93*y)*sin(163*z+35*y)
    if x < .015:
        return (.88+noise, .83+noise, .82+noise)
    warm = gaussian(abs(z), .105, .042)*gaussian(y, -.042, .036)
    eyes = gaussian(abs(z), .082, .049)*gaussian(y, .015, .024)
    lips = gaussian(z, 0, .057)*gaussian(y, mouth_height(z), .017)
    nose = gaussian(z, 0, .031)*gaussian(y, -.034, .032)
    return (.92+.074*nose+.05*warm-.07*eyes-.13*lips+noise,
            .94-.17*warm-.17*eyes-.29*lips+.06*nose+noise,
            .91-.14*warm-.08*eyes-.11*lips+.08*nose+noise)


class Portrait(Head):
    def __init__(self):
        super().__init__([
            ("skin", "Copper skin", "c58657"),
            ("warm", "Warm face planes", "e4ab73"),
            ("shadow", "Russet face planes", "a35f48"),
            ("hair", "Black walnut hair", "302129"),
            ("lock", "Chestnut hair planes", "613730"),
            ("fur", "Black sheepskin", "292530"),
            ("nap", "Sheepskin tufts", "413844"),
            ("red", "Crimson hat ribbon", "ae233c"),
            ("gold", "Golden embroidery", "e9ad52", .58, .16),
            ("plume", "Ochre feather", "b67c44"),
            ("ivory", "Feather highlights", "f7d88e"),
            ("white", "Ivory sclera", "d8bda9", .44),
            ("iris", "Hazel irises", "855331", .38),
            ("ink", "Pupils and creases", "1d1620", .48),
            ("spark", "Corneal glints", "fff0da", .35, 0, .20),
        ])
        self.tint = {}
        self.targets = {name: {} for name in ("Blink", "Glance", "SetBrow")}

    def vertex(self, point, tint=(1, 1, 1)):
        i = len(self.vertices)
        self.vertices.append(point)
        self.tint[i] = tint
        return i

    def surface(self, face, color):
        self.faces.append(tuple(face))
        self.colors.append(color)

    def mesh(self, name):
        obj = super().mesh(name)
        mesh = obj.data
        paint_layer = mesh.color_attributes.new(name="Scumble", type="FLOAT_COLOR", domain="POINT")
        for i, datum in enumerate(paint_layer.data):
            datum.color = (*self.tint.get(i, (1, 1, 1)), 1)
        uv = mesh.uv_layers.new(name="Surface")
        for polygon in mesh.polygons:
            polygon.use_smooth = self.colors[polygon.index] not in ("gold", "plume", "ivory")
            drop = max(range(3), key=lambda k: abs(polygon.normal[k]))
            u, v = [k for k in range(3) if k != drop]
            for i in polygon.loop_indices:
                co = mesh.vertices[mesh.loops[i].vertex_index].co
                uv.uv[i].vector = (co[u], co[v])
        obj.shape_key_add(name="Basis")
        for name, points in self.targets.items():
            shape = obj.shape_key_add(name=name)
            for i, (x, y, z) in points.items():
                shape.data[i].co = (x, -z, y)
        return obj


def brow_set(point):
    x, y, z = point
    move = gaussian(abs(z), .074, .063)*gaussian(y, .063, .018)
    return (x, y + move*(.003 - .012*gaussian(abs(z), .053, .036)), z)


def skull(m):
    count = 88
    # Eye cutouts use whole cells. Their perimeters are stitched to the eyelid loops.
    levels = sorted(set([-.237 + .451*i/58 for i in range(59)] + [-.033, .053]))
    lo, hi = levels.index(-.033), levels.index(.053)
    windows = [(4, 14), (count-14, count-4)]
    rings = {}
    for j, y in enumerate(levels):
        for i in range(count):
            if lo < j < hi and any(a < i < b for a,b in windows):
                continue
            point = skin_at(y, i*tau/count)
            index = m.vertex(point, complexion(point))
            rings[j,i] = index
            if point[0] > .07 and .046 < y < .105:
                m.targets["SetBrow"][index] = brow_set(point)
    for j in range(len(levels)-1):
        for i in range(count):
            if lo <= j < hi and any(a <= i < b for a,b in windows):
                continue
            k = (i+1) % count
            m.surface((rings[j,i], rings[j+1,i], rings[j+1,k], rings[j,k]), "skin")
    m.surface([rings[0,i] for i in reversed(range(count))], "skin")
    m.surface([rings[len(levels)-1,i] for i in range(count)], "skin")
    for a,b in windows:
        perimeter = ([(lo,i) for i in range(a,b)] + [(j,b) for j in range(lo,hi)]
                     + [(hi,i) for i in range(b,a,-1)] + [(j,a) for j in range(hi,lo,-1)])
        sculpt_eye(m, [rings[p] for p in perimeter])


def join(m, a, b, material):
    for i in range(len(a)):
        j = (i+1) % len(a)
        color = material(i) if callable(material) else material
        m.surface((a[i], a[j], b[j], b[i]), color)


def sculpt_eye(m, perimeter):
    points = [m.vertices[i] for i in perimeter]
    sign = 1 if points[0][2] > 0 else -1
    cy, cz = .017, .080*sign
    angles = [atan2((y-cy)/.045, (z-cz)/.040) for _, y, z in points]

    def lens(y, z):
        return .110 + .041*sqrt(max(.025, 1 - ((z-cz)/.041)**2 - ((y-cy)/.040)**2)) - .28*(abs(z)-.080)

    def rim(t):
        u, v = cos(t), sin(t)
        z = cz + .034*u
        floor = cy + .005*u*sign
        y = floor + (.0108 if v>0 else .0086)*v*(.85+.15*abs(v))
        return (lens(y,z), y, z)

    def make(point, compression, tint, gaze=0):
        index = m.vertex(point, tint)
        x,y,z = point
        seam = cy + .005*(abs(z)-abs(cz))/.034 - .0025
        blink_y = seam + (y-seam)*(1-compression)
        m.targets["Blink"][index] = (x-.004*gaze, blink_y, z)
        if gaze:
            gz = z + .0075*gaze
            gy = y + .002*gaze
            m.targets["Glance"][index] = (lens(gy,gz)+x-lens(y,z), gy, gz)
        return index

    previous = perimeter
    for amount, bulge, closing in [(.35,.002,.21), (.66,.0065,.47), (.89,.0035,.79), (1,0,.983)]:
        row = []
        for p,t in zip(points,angles,strict=True):
            target = rim(t)
            coords = tuple(a+(b-a)*amount for a,b in zip(p,target))
            x,y,z = coords
            surface = front_at(y,z)[0]
            x = surface*(1-amount) + coords[0]*amount + bulge
            tint = complexion((x,y,z))
            if amount >= .89:
                shade = .72 if sin(t) > 0 else .86
                tint = (tint[0]*shade, tint[1]*shade*.91, tint[2]*shade*.92)
            row.append(make((x,y,z),closing,tint))
        join(m, previous, row, "skin")
        previous = row

    def iris(t, radius):
        z = cz + radius*cos(t)
        y = cy + radius*.67*sin(t) + .0007
        return (lens(y,z)+.001, y, z)

    # The limbal ring, iris fibres and pupil move together inside the aperture.
    for fraction, color, radius in [
        (.48,"white",.0125), (1,"white",.0125), (1,"iris",.0105),
        (1,"iris",.0070), (1,"ink",.00465),
    ]:
        row = []
        for t in angles:
            x,y,z = iris(t,radius)
            if fraction < 1:
                a,b,c = rim(t)
                y,z = b+(y-b)*fraction,c+(z-c)*fraction
                x = lens(y,z)
            depth = .80 if color == "white" else .62+.34*(.5+.5*sin(13*t))*cos(t)**2
            tint = (depth,depth*.96,depth*.91)
            row.append(make((x,y,z),.987,tint,fraction))
        join(m, previous, row, color)
        previous = row
    center = make((lens(cy,cz)+.002, cy+.002, cz),.987,(1,1,1),1)
    for i in range(len(previous)):
        m.surface((previous[i],previous[(i+1)%len(previous)],center),"ink")
    glint = []
    for dy,dz in [(.004,-.003),(.0057,-.0017),(.0048,.0006),(.0032,.0002)]:
        y,z = cy+dy,cz+dz
        glint.append(make((lens(y,z)+.0027,y,z),.987,(1,1,1),1))
    m.surface(glint,"spark")


def inlay(m, outline, color, offset=.0012, brow=False, tint=(1,1,1)):
    indices = []
    for y,z in outline:
        x = front_at(y,z)[0]
        p = (x+offset,y,z)
        index = m.vertex(p,tint)
        if brow:
            m.targets["SetBrow"][index] = brow_set(p)
        indices.append(index)
    m.surface(indices,color)


def features(m):
    for sign in (-1,1):
        row = []
        for i in range(14):
            t = i/13
            z = sign*(.040+.083*t)
            y = .058+.010*sin(pi*t)-.002*t
            thickness = .002+.008*sin(pi*t)**.65
            row.append((y,z,thickness))
        for (y,z,w),(v,u,h) in zip(row,row[1:]):
            inlay(m, [(y-w/2,z),(v-h/2,u),(v+h/2,u),(y+w/2,z)], "hair", .0015, True)
        for i in range(1,13,2):
            y,z,w = row[i]
            inlay(m, [(y-.002,z-sign*.003),(y+.004,z+sign*.003),
                      (y+.005,z+sign*.006),(y-.001,z)],"lock",.0019,True)
        inlay(m, [(-.053,sign*.020),(-.048,sign*.029),(-.050,sign*.040),
                  (-.055,sign*.038),(-.057,sign*.030)], "shadow", .001)
        inlay(m, [(-.052,sign*.025),(-.051,sign*.033),(-.053,sign*.037),
                  (-.055,sign*.031)], "ink", .0015)
        # A continuous moustache sheath emerges from the upper lip and joins the beard.
        rings = []
        for i in range(16):
            t = i/15
            z = sign*(.005 + .083*t)
            center = -.080-.031*t+.011*sin(pi*t)
            width = .002+.007*sin(pi*t)**.65
            ring = []
            for j in range(10):
                a = tau*j/10
                y = center+width*cos(a)
                x = front_at(y,z)[0]+.001+(.005+.007*sin(pi*t))*sin(a)
                tint = .68+.29*gaussian(a,1.1,.62)
                ring.append(m.vertex((x,y,z),(tint,tint,tint*.94)))
            rings.append(ring)
        for a,b in zip(rings,rings[1:]):
            join(m,a,b,"hair")
        m.surface(rings[0],"hair")
        m.surface(rings[-1],"hair")
        # Pinna curls into the temporal scalp. The helix surrounds a recessed ear bowl.
        outlines = [(-.035,-.028),(-.070,-.009),(-.089,.024),(-.064,.053),
                    (-.034,.046),(-.018,.010),(-.024,-.024)]
        rings = []
        for size,z in [(.92,.132),(.95,.152),(.64,.167),(.36,.157)]:
            rings.append([(-.054+(x+.054)*size,y*size-.008,z*sign) for x,y in outlines])
        m.loft(rings,"skin",{(2,i):"shadow" for i in (0,1,2,4,5)})
    for i in range(26):
        a,b = ((j/26-.5)*.122 for j in (i,i+1))
        ya,yb = mouth_height(a),mouth_height(b)
        wa,wb = (max(.035,1-abs(z)/.061)**.65 for z in (a,b))
        inlay(m, [(ya-.0008,a),(yb-.0008,b),(yb-.009*wb,b),(ya-.009*wa,a)],
              "skin",.0026,tint=(.96,.68,.67))
        inlay(m, [(ya+.001,a),(yb+.001,b),(yb+.004*wb,b),(ya+.004*wa,a)],
              "skin",.0023,tint=(.77,.49,.48))
        inlay(m, [(ya-.0011*wa,a),(yb-.0011*wb,b),(yb+.0012*wb,b),(ya+.0012*wa,a)],
              "shadow",.0031,tint=(.66,.47,.48))


def groom(m):
    # Beard and scalp have broad ridges plus fine coloured strands on their surfaces.
    for region,count in [("beard",66),("scalp",71)]:
        rows = []
        for k in range(13):
            t = k/12
            row = []
            for i in range(count):
                u = i/(count-1)
                a = ((u-.5)*3.54 if region=="beard" else 1.30+u*(tau-2.60))
                a += (.07*sin(u*19)+.034*sin(u*39))*sin(pi*t)
                if region=="beard":
                    upper = -.129 + .086*ramp(.36,1.58,abs(a)) + .0021*sin(27*a)
                    low = -.239 + .096*ramp(.55,1.77,abs(a))
                    y = upper+(low-upper)*t
                    volume = (.008+.011*sin(pi*t))*(.65+.35*cos(u*151+t*3)**2)
                else:
                    y = .144-(.30+.021*cos(a*3)+.008*sin(19*a))*t
                    volume = (.009+.019*sin(pi*t))*(.70+.30*cos(u*127+t*6)**2)
                sx,y,sz = skin_at(y,a)
                p = (sx+cos(a)*volume,y,sz+sin(a)*volume)
                grain = .70+.30*cos(u*161+t*4)**2
                row.append(m.vertex(p,(grain,grain*.95,grain*.91)))
            rows.append(row)
        for k,(a,b) in enumerate(zip(rows,rows[1:])):
            for i in range(count-1):
                color = "lock" if k in range(2,10) and (i+3)%13 in (0,1) else "hair"
                m.surface((a[i],a[i+1],b[i+1],b[i]),color)


def cap(m):
    count = 36
    for rows,color in [
        ([(-.025,.092,.181,.164),(-.031,.137,.200,.185),(-.038,.198,.192,.177),
          (-.052,.247,.179,.163),(-.069,.287,.151,.146),(-.075,.311,.110,.109),
          (-.077,.317,.045,.045)],"fur"),
        ([(-.027,.089,.192,.173),(-.027,.099,.197,.180),(-.033,.132,.205,.192),
          (-.036,.151,.202,.190),(-.038,.159,.195,.184)],"red"),
    ]:
        rings = []
        for k,(x,y,rx,rz) in enumerate(rows):
            ring=[]
            for j in range(count):
                a=tau*j/count
                pleat=(.0015*sin(j*6+k)+.0016*cos(j*3-k)) if color=="fur" else .0008*sin(j*7+k)
                p=(x+(rx+pleat)*cos(a),y+.002*sin(3*a+k*.31),(rz+pleat)*sin(a))
                tint=.79+.14*sin(j*4+k*5)**2+.07*cos(j*2.7+k*1.6)**2
                ring.append(m.vertex(p,(tint,tint,tint)))
            rings.append(ring)
        for a,b in zip(rings,rings[1:]):
            join(m,a,b,color)
        m.surface(rings[0],color)
        m.surface(rings[-1],color)
    for y in (.100,.149):
        m.revolve([(-.031,y-.002,.20,.187),(-.031,y,.206,.193),
                   (-.031,y+.003,.20,.187)],"gold",count)
    for j in range(18):
        a=tau*j/18

        def stitch(delta,y):
            return (-.032+.207*cos(a+delta),y+.002*sin(3*a),.195*sin(a+delta))
        diamond = [stitch(0,.141),stitch(.077,.125),stitch(0,.109),stitch(-.077,.125)]
        for start,end in zip(diamond,diamond[1:]+diamond[:1]):
            line(m,[start,end],.0024,"gold")
        line(m,[stitch(.124,.116),stitch(.143,.126),stitch(.124,.135)],.0019,"ivory")
    m.relief([(-.126,.130,.166),(-.121,.163,.174),(-.098,.177,.176),
              (-.074,.159,.188),(-.072,.128,.187),(-.099,.113,.177)],
             (-.099,.145,.210),"gold",highlights={1:"ivory",4:"plume"})
    feather = [(-.108,.145,.184),(-.170,.202,.177),(-.245,.271,.155),(-.294,.329,.123),
               (-.340,.398,.100),(-.366,.441,.112),(-.330,.425,.139),(-.291,.391,.152),
               (-.296,.383,.146),(-.247,.348,.175),(-.214,.305,.184),(-.228,.302,.173),
               (-.174,.259,.196),(-.148,.218,.193)]
    m.relief(feather,(-.238,.305,.178),"plume",
             highlights={2:"ivory",3:"gold",5:"gold",7:"ivory",10:"gold",12:"gold"})
    for i, tone in {0:"gold", 2:"gold", 4:"ivory", 5:"gold", 7:"gold", 9:"ivory", 11:"gold"}.items():
        m.colors[-len(feather)+i] = tone
    line(m,[(-.105,.149,.206),(-.168,.222,.192),(-.238,.305,.180),
            (-.303,.378,.140),(-.366,.44,.113)],.0027,"ivory")


def voinic():
    head = Portrait()
    skull(head)
    features(head)
    groom(head)
    cap(head)
    return head


def zmeu():
    head = Head([
        ("skin", "Emerald scales", "368669"),
        ("light", "Jade scale planes", "64ab80"),
        ("shade", "Deep malachite", "22564f"),
        ("jaw", "Pale belly scales", "91ae77"),
        ("blue", "Blue-black patinated brass", "283e49", .66, .35),
        ("bronze", "Hammered antique brass", "8e6035", .63, .48),
        ("gold", "Worn brass edges", "dba354", .49, .43),
        ("dark", "Recesses and eye pupils", "201c29"),
        ("bone", "Aged horn and tusk", "cba16a"),
        ("ivory", "Polished ivory", "ffdfa4"),
        ("fire", "Burning orange iris", "ff5619", .44, 0, 1.15),
        ("glint", "Hot yellow eye glint", "ffdb69", .36, 0, 1.7),
    ])
    head.revolve([
        (.021, -.195, .087, .088), (.049, -.162, .140, .113),
        (.057, -.115, .151, .126), (.045, -.074, .161, .137),
        (-.014, -.024, .176, .164), (-.031, .022, .176, .155),
        (-.042, .102, .166, .145), (-.043, .168, .122, .124),
    ], "skin", accents={(row, i): "shade" for row in range(1, 6) for i in (4, 5, 6, 7, 8)})
    head.revolve([
        (.085, -.107, .118, .096), (.107, -.091, .124, .106),
        (.1024, -.053, .133, .107), (.080, -.019, .125, .106),
        (.071, .010, .090, .113),
    ], "skin", accents={(1, i): "light" for i in (0, 1, 2, 9, 10, 11)})

    head.revolve([
        (-.016, .055, .192, .173), (-.028, .094, .211, .194),
        (-.042, .144, .196, .178), (-.056, .190, .163, .151),
        (-.069, .227, .121, .106), (-.073, .246, .068, .069),
        (-.077, .251, .024, .026),
    ], "blue", 16, {(row, i): "bronze" for row in range(6) for i in (0, 1, 15)})
    head.revolve([
        (0, .057, .216, .213), (-.003, .064, .213, .216),
        (-.007, .084, .205, .209), (-.010, .092, .203, .203),
    ], "bronze", 16, {(0, i): "gold" for i in range(16)})
    head.revolve([(-.006, .081, .207, .211), (-.008, .089, .205, .208),
                  (-.011, .095, .200, .203)], "gold", 16)

    for side in (-1, 1):
        def patch(outline, ridge, color, highlights=None):
            head.relief(outline, ridge, color, side, highlights)

        def etch(points, width, color):
            line(head, [(x, y, side * z) for x, y, z in points], width, color)

        # A square reptilian muzzle, jaw hinge, overlapping cheek scales and nostril.
        patch([(.224, -.089, .054), (.180, -.100, .093), (.095, -.076, .136),
               (.009, -.084, .145), (.047, -.145, .109), (.135, -.159, .097),
               (.204, -.132, .068)], (.144, -.124, .117), "jaw", {1: "skin", 2: "skin"})
        patch([(.223, -.088, .067), (.183, -.091, .098), (.113, -.080, .125),
               (.071, -.070, .139), (.058, -.085, .140), (.114, -.097, .127),
               (.187, -.110, .098), (.221, -.103, .070)], (.151, -.097, .124), "dark")
        patch([(.215, -.039, .071), (.167, -.016, .111), (.145, -.040, .137),
               (.191, -.070, .107), (.227, -.067, .055)], (.206, -.052, .110),
              "skin", {0: "light", 2: "shade", 3: "shade"})
        patch([(.224, -.047, .082), (.208, -.042, .105), (.190, -.047, .115),
               (.209, -.060, .107)], (.210, -.049, .113), "dark")
        for x, y, z in [(.143, -.046, .142), (.110, -.051, .154), (.080, -.066, .157),
                        (.060, -.030, .163), (.104, -.111, .126), (.074, -.126, .123)]:
            patch([(x + .024, y + .002, z - .008), (x + .004, y + .016, z - .006),
                   (x - .018, y + .001, z - .009), (x - .007, y - .018, z - .009)],
                  (x, y - .001, z + .004), "skin", {0: "light", 1: "light", 2: "shade"})

        # Socket and luminous iris project out of the side plane for the duel camera.
        patch([(.184, .024, .095), (.135, .035, .123), (.076, .025, .154),
               (.083, -.003, .157), (.130, -.018, .139), (.160, -.009, .116)],
              (.132, .005, .153), "shade", {2: "light"})
        patch([(.175, .016, .112), (.126, .029, .148), (.087, .019, .162),
               (.108, -.004, .163), (.152, -.009, .142)], (.135, .009, .163), "dark")
        patch([(.169, .014, .124), (.128, .023, .158), (.101, .014, .167),
               (.124, -.003, .163), (.149, -.004, .149)], (.134, .011, .166),
              "fire", {0: "glint"})
        patch([(.149, .019, .159), (.144, .020, .165), (.129, -.002, .167),
               (.135, -.002, .163)], (.140, .010, .168), "dark")
        patch([(.136, .015, .167), (.130, .019, .168), (.122, .015, .171),
               (.130, .010, .171)], (.129, .014, .173), "glint")
        patch([(.185, .015, .099), (.151, .046, .123), (.082, .041, .156),
               (.065, .027, .159), (.122, .027, .153)], (.141, .034, .155),
              "skin", {0: "light", 1: "light", 3: "shade"})

        for x, y, z, width, height in [(.158, -.093, .103, .016, .051),
                                      (.112, -.091, .128, .012, .032)]:
            head.sweep([((x, y, side * z), width, width * .8),
                        ((x + .013, y - height, side * (z + .006)), 0, 0)], "ivory", 5)
        head.sweep([
            ((.176, -.139, side * .096), .027, .021),
            ((.205, -.099, side * .110), .019, .015),
            ((.226, -.043, side * .095), 0, 0),
        ], "ivory", 7, {(0, 3): "bone", (0, 4): "bone"})

        # Rear cheek plate with recessed scrollwork and rolled brass edges.
        outline = [(-.194, .092, .122), (-.109, .114, .176), (-.048, .073, .193),
                   (-.063, .004, .182), (-.104, -.092, .138), (-.175, -.040, .120)]
        patch(outline, (-.116, .032, .194), "bronze", {0: "gold", 2: "gold", 4: "blue"})
        patch([(-.168, .085, .147), (-.106, .094, .181), (-.065, .066, .196),
               (-.078, .014, .187), (-.113, -.064, .155), (-.154, -.026, .146)],
              (-.113, .034, .196), "blue")
        scroll = [(-.120, -.046, .167), (-.104, -.010, .187), (-.096, .022, .199),
                  (-.077, .047, .198), (-.093, .067, .195), (-.123, .053, .194),
                  (-.133, .031, .190), (-.113, .025, .197), (-.108, .042, .201)]
        etch(scroll, .005, "dark")
        etch([(x, y + .004, z + .004) for x, y, z in scroll], .0024, "gold")
        for x, y, z in [(-.075, .068, .196), (-.120, .079, .188), (-.108, -.064, .154),
                        (.027, .076, .215), (.079, .076, .205), (.127, .076, .178)]:
            patch([(x + .008, y, z), (x, y + .008, z), (x - .008, y, z),
                   (x, y - .008, z)], (x, y, z + .010), "gold", {1: "ivory"})

        # Horn collars and close-set flutes at the root, opening into pale tips.
        head.sweep([
            ((-.056, .152, side * .127), .090, .074),
            ((-.082, .182, side * .150), .093, .078),
            ((-.104, .208, side * .167), .085, .073),
        ], "bronze", 10, {(0, i): "gold" for i in range(10)})
        sections = [
            ((-.087, .185, side * .151), .083, .071),
            ((-.119, .216, side * .176), .083, .068),
            ((-.153, .250, side * .205), .075, .063),
            ((-.185, .290, side * .230), .064, .052),
            ((-.217, .331, side * .249), .050, .043),
            ((-.208, .373, side * .265), .036, .029),
            ((-.188, .424, side * .277), .022, .016),
            ((-.174, .465, side * .286), .012, .009),
            ((-.170, .515, side * .290), 0, 0),
        ]
        tones = {(row, i): ("bronze" if row == 0 else "bone")
                 for row in range(6) for i in range(10)
                 if row < 2 or (row < 4 and i not in (2, 3, 5)) or (row < 6 and i in (1, 6, 8))}
        head.sweep(sections, "ivory", 10, tones)
        for i in range(3):
            center, width, depth = sections[i + 1]
            point = Vector(center)
            direction = (Vector(sections[i + 2][0]) - Vector(sections[i][0])).normalized()
            head.sweep([
                (point - .004 * direction, width * 1.014, depth * 1.014),
                (point, width * 1.026, depth * 1.026),
                (point + .004 * direction, width * .996, depth * .996),
            ], "bone" if i else "gold", 10)

        # Raised stamped chevrons across the temple above the brim.
        for theta in (.36, .64, .92):
            points = []
            for offset, rise in [(-.083, 0), (0, .019), (.083, 0)]:
                angle = theta + offset
                points.append((-.033 + (.207 - .29 * rise) * cos(angle),
                               .113 + rise, (.192 - .30 * rise) * sin(angle)))
            etch(points, .004, "gold")

    head.sweep([
        ((.155, .170, 0), .024, .040), ((.179, .113, 0), .026, .045),
        ((.211, .064, 0), .016, .030), ((.197, .013, 0), 0, 0),
    ], "bronze", 8, {(row, i): "gold" for row in range(3) for i in (3, 4, 5)})
    return head


def export(name, build, output):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obj = build().mesh(name)
    if name.lower() == 'zmeu':
        for vertex in obj.data.vertices:
            vertex.co.x *= -1
        obj.data.flip_normals()
        obj.scale.x = -1
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(output / f"{name.lower()}.glb"),
        export_format="GLB",
        export_yup=True,
        export_vertex_color="ACTIVE" if name == "Voinic" else "MATERIAL",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
        use_selection=True,
    )


if __name__ == "__main__":
    if bpy.app.version[:2] != (4, 5):
        raise SystemExit("Run with Blender 4.5's Python module")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    parser.add_argument("--hero-only", action="store_true")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    export("Voinic", voinic, args.out)
    if not args.hero_only:
        export("Zmeu", zmeu, args.out)
