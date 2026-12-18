"""Generate Voinic's Blender 4.5 skin in Godot metres (+X forward, +Z near).

The twelve limb bones match the animated pieces. Four hinge bones preserve
the volume of the tailored knees and elbows as they flex.
"""

import argparse
from math import ceil, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parents[1] / "godot/art/rig"
PALETTE = {
    "Coat": "bb1934", "Coat shade": "7c182d", "Coat highlight": "d53946",
    "Linen": "d9bc8d", "Linen highlight": "f2dbad", "Linen fold": "b69770",
    "Leather": "50262a", "Oiled leather": "743e32", "Leather shadow": "32202a",
    "Woven gold": "e9ad57", "Brasswork": "a36b3d", "Iron": "252533",
    "Copper skin": "c58657",
}
CLOTH = ("Linen", "Linen highlight", "Linen", "Linen fold")
COAT = ("Coat", "Coat highlight", "Coat", "Coat shade")
HIDE = ("Leather", "Oiled leather", "Leather", "Leather shadow")


def blender(p):
    x, y, z = p
    return (x, -z, y)


def linear(c):
    c /= 255
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


class Body:
    def __init__(self):
        self.vertices, self.faces, self.shades, self.weights = [], [], [], []
        self.pigment, self.smooth = [], []
        self.bones = {"Torso": (0,.96,0), "Pelvis": (0,.96,0),
                      "Ribcage": (0,1.30,0), "NeckTop": (.04,1.716,0)}

    def vertex(self, point, weights, tone=1):
        index = len(self.vertices)
        self.vertices.append(blender(point))
        self.weights.append(weights)
        self.pigment.append((tone, tone, tone*.986, 1))
        return index

    def face(self, indices, shade, smooth=True):
        self.faces.append(indices)
        self.shades.append(shade)
        self.smooth.append(smooth)

    def loft(self, center, rows, shades, count=32, pleat=0, spacing=.034, cut=None):
        """Shape a sectioned garment. The extra rows follow its folds and weight transitions."""
        cx, cz = center
        rings = []
        bands = []
        for i, (first, last) in enumerate(zip(rows, rows[1:])):
            steps = max(1, ceil((last[0]-first[0])/spacing))
            for step in range(steps):
                amount = step/steps
                dimensions = [a+(b-a)*amount for a,b in zip(first[:4],last[:4])]
                bands.append((dimensions,first[4],last[4],amount,shades[i]))
        bands.append((rows[-1][:4],rows[-1][4],rows[-1][4],0,shades[-1]))
        for (y, rx, rz, dx), first, last, amount, shade in bands:
            ring = []
            for j in range(count):
                angle = tau * j / count
                u, v = cos(angle), sin(angle)
                furrow = .5+.5*cos(angle*8 + y*16 + .40*sin(angle*3))
                fold = 1 - pleat*furrow**1.8
                shape_x, shape_z, lift = cut(y,angle) if cut else (0,0,0)
                point = (cx + dx + rx * u * fold + shape_x,y+lift,cz + rz * v * fold + shape_z)
                p = first(u,v) if callable(first) else first
                q = last(u,v) if callable(last) else last
                weights = mix_weights(p,q,amount)
                tone = 1-.135*furrow*min(1,pleat*12) - .035*cos(angle*3+y*17)
                ring.append(self.vertex(point, weights, tone))
            rings.append(ring)
        self.face(rings[0], shades[0] if isinstance(shades[0], str) else shades[0][0],False)
        for i, (a, b) in enumerate(zip(rings, rings[1:])):
            shade = bands[i][-1]
            for j in range(count):
                k = (j + 1) % count
                color = shade if isinstance(shade,str) else shade[min(2,(j*4)//count)]
                self.face([a[j], b[j], b[k], a[k]],color)
        shade = shades[-1]
        self.face(list(reversed(rings[-1])), shade if isinstance(shade,str) else shade[0],False)

    def patch(self, points, shade, bone, side=1):
        ids = [self.vertex(p, {bone: 1.0}) for p in points]
        self.face(list(reversed(ids)) if side < 0 else ids, shade, False)

    def cord(self, sections, shade, weights, sides=8):
        rings=[]
        points=[Vector(center) for center,_,_ in sections]
        for i,(center,width,depth) in enumerate(sections):
            axis=(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
            ref=Vector((0,0,1)) if abs(axis.z)<.88 else Vector((1,0,0))
            u=axis.cross(ref).normalized()
            v=u.cross(axis).normalized()
            rings.append([self.vertex(points[i]+u*(width*cos(a*tau/sides))
                          +v*(depth*sin(a*tau/sides)),weights,.86+.13*sin(a*tau/sides))
                          for a in range(sides)])
        self.face(rings[0],shade,False)
        for a,b in zip(rings,rings[1:]):
            for i in range(sides):
                j=(i+1)%sides
                self.face((a[i],b[i],b[j],a[j]),shade)
        self.face(rings[-1][::-1],shade,False)

    def diamond(self, x, y, z, w, h, shade, bone="Torso"):
        self.patch([(x - w, y, z), (x, y - h, z), (x + w, y, z), (x, y + h, z)],
                   shade, bone, 1 if z > 0 else -1)

    def finish(self):
        bpy.ops.object.armature_add()
        rig = bpy.context.object
        rig.name = "VoinicRig"
        bpy.ops.object.mode_set(mode="EDIT")
        rig.data.edit_bones.remove(rig.data.edit_bones[0])
        for name, point in self.bones.items():
            bone = rig.data.edit_bones.new(name)
            bone.head = blender(point)
            bone.tail = blender((point[0], point[1] + .20, point[2]))
        bpy.ops.object.mode_set(mode="OBJECT")

        mesh = bpy.data.meshes.new("TailoredVoinic")
        mesh.from_pydata(self.vertices, [], self.faces)
        slots = {}
        for name in dict.fromkeys(self.shades):
            material = bpy.data.materials.new(name)
            material.use_nodes = True
            color = (*map(linear, bytes.fromhex(PALETTE[name])), 1)
            material.diffuse_color = color
            shader = material.node_tree.nodes["Principled BSDF"]
            shader.inputs["Base Color"].default_value = color
            shader.inputs["Roughness"].default_value = .83
            if name in ("Woven gold", "Brasswork"):
                shader.inputs["Metallic"].default_value = .20
                shader.inputs["Roughness"].default_value = .52
            mesh.materials.append(material)
            slots[name] = len(mesh.materials) - 1
        for face, shade in zip(mesh.polygons, self.shades, strict=True):
            face.material_index = slots[shade]
            face.use_smooth = self.smooth[face.index]
        tint = mesh.color_attributes.new(name="Scumble",type="FLOAT_COLOR",domain="POINT")
        for color, datum in zip(self.pigment,tint.data,strict=True):
            datum.color = color

        obj = bpy.data.objects.new("HeroBody", mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = rig
        groups = {name: obj.vertex_groups.new(name=name) for name in self.bones}
        for i, weights in enumerate(self.weights):
            for name, value in weights.items():
                if value:
                    groups[name].add([i], value, "REPLACE")
        modifier = obj.modifiers.new("Tailored skin", "ARMATURE")
        modifier.object = rig


def blend(top, bottom, amount):
    return {top: 1 - amount, bottom: amount}


def mix_weights(a,b,t):
    return {bone: (1-t)*a.get(bone,0)+t*b.get(bone,0) for bone in dict.fromkeys((*a,*b))}


def bell(x, center, width):
    return exp(-((x-center)/width)**2)


def torso(m):
    hold = {"Torso": 1.0}
    hips = {"Pelvis": 1.0}
    ribs = {"Ribcage": 1.0}

    def chest_cut(y,a):
        clavicle = .014*bell(y,1.432,.043)*max(0,cos(a))*sin(2*a)**2
        waist = -.013*bell(y,1.055,.082)*cos(a)*(.65+.35*sin(a)**2)
        scapula = -.013*bell(y,1.372,.095)*max(0,-cos(a))*sin(2*a)**2
        lift = -.012*sin(a)**2*bell(y,1.457,.083)
        return clavicle+waist+scapula, .006*sin(a)*bell(y,1.37,.092),lift

    m.loft((0, 0), [
        (.824,.209,.200,-.011,hips), (.885,.213,.198,-.013,hips),
        (.948,.185,.175,-.006,hips), (1.042,.174,.169,.012,blend("Pelvis","Torso",.65)),
        (1.153,.183,.182,.021,blend("Torso","Ribcage",.77)), (1.273,.202,.198,.019,ribs),
        (1.382,.216,.213,.007,ribs), (1.456,.190,.205,.008,ribs),
        (1.501,.156,.164,.017,blend("Ribcage","Torso",.35)),
        (1.552,.100,.102,.033,hold),
    ], [COAT,COAT,COAT,CLOTH,CLOTH,CLOTH,CLOTH,COAT,"Coat shade"],36,.029,.032,chest_cut)

    def skirt(total):
        def at_side(_, z):
            bone = "ThighNear" if z >= 0 else "ThighFar"
            return blend("Pelvis", bone, total * min(1.0, abs(z) * 1.63))
        return at_side

    def hem(y,a):
        fall=bell(y,.759,.093)
        return -.018*cos(a)*sin(a)**2*fall,.007*sin(a*5)*fall,fall*(.013*cos(a*3)+.008*sin(a*11))

    m.loft((0, 0), [
        (.729,.251,.227,-.007,skirt(.66)), (.743,.262,.233,-.005,skirt(.62)),
        (.756,.268,.238,.003,skirt(.55)), (.769,.269,.239,.002,skirt(.48)),
        (.797,.259,.233,.003,skirt(.37)), (.849,.239,.217,-.003,skirt(.22)),
        (.922,.208,.200,-.004,hips), (1.015,.204,.189,.003,hips),
    ], ["Coat shade","Coat highlight","Woven gold","Coat shade",COAT,COAT,COAT],
        44,.092,.028,hem)
    m.loft((.009, 0), [
        (.949,.206,.191,0,hips), (.959,.216,.201,0,hips),
        (1.016,.214,.198,0,hips), (1.039,.195,.189,0,hips),
    ], ["Brasswork", HIDE, "Leather shadow"], 36,.012,.019)

    def neck_shape(y,a):
        tendon = .010*bell(y,1.589,.069)*bell(abs(cos(a)),.63,.19)*max(0,cos(a))
        return tendon-.010*bell(y,1.562,.066)*max(0,-cos(a)),0,0

    m.loft((.030,0),[
        (1.485,.121,.133,-.012,ribs), (1.525,.101,.108,-.004,hold),
        (1.561,.083,.090,.002,blend("Torso","NeckTop",.21)),
        (1.604,.075,.080,.003,blend("Torso","NeckTop",.60)),
        (1.654,.079,.084,.006,blend("Torso","NeckTop",.88)),
        (1.702,.094,.084,.015,{"NeckTop":1.0}),
    ],["Copper skin"]*5,32,0,.020,neck_shape)

    # Folded wool collar, leather vest edges, and stitched diamond rows.
    m.loft((.006, 0), [
        (1.419,.219,.225,0,ribs), (1.442,.225,.232,0,ribs),
        (1.471,.198,.210,-.011,blend("Ribcage","Torso",.23)),
        (1.521,.129,.143,.007,hold),
    ], ["Coat shade",COAT,COAT],36,.062,.025,chest_cut)
    for side in (-1, 1):
        for x in (-.122, .122):
            points = [(x - .034, 1.032, side * .161), (x + .035, 1.032, side * .163),
                      (x + .058, 1.372, side * .195), (x - .015, 1.420, side * .200)]
            m.patch(points, "Leather", "Ribcage", side)
            m.patch([(u + .017, y, z * 1.011) for u, y, z in
                     [points[0], (x - .020, 1.032, side * .166),
                      (x + .004, 1.418, side * .203), points[3]]],
                    "Woven gold", "Ribcage", side)
        for i in range(5):
            y = 1.110 + .060 * i
            z = side * (.187 + .011 * i)
            m.diamond(.030,y,z,.028,.023,"Coat","Ribcage")
            m.diamond(.030,y,z*1.014,.012,.011,"Woven gold","Ribcage")
        m.diamond(.084,.991,side*.202,.061,.055,"Brasswork","Pelvis")
        m.diamond(.084,.991,side*.205,.044,.040,"Woven gold","Pelvis")
        m.diamond(.084,.991,side*.208,.026,.025,"Leather shadow","Pelvis")

    # Cross-stitch on the breast that also reads when the portrait turns front-on.
    for row in range(5):
        y = 1.114 + row * .061
        rx = .182 + .009 * row
        for side in (-1, 1):
            z = .058 * side
            border = [(y, z - .023), (y - .026, z), (y, z + .023), (y + .027, z)]
            for shade, size, offset in [("Coat shade", 1, .003), ("Woven gold", .54, .006)]:
                outline = []
                for v, u in border:
                    u = z + (u - z) * size
                    v = y + (v - y) * size
                    x = .021 + (rx + (v - y) * .19) * sqrt(1 - (u / .202) ** 2) + offset
                    outline.append((x, v, u))
                m.patch(outline, shade, "Ribcage")

    # Worked leather waist, chest braid and a stitched lozenge on the front placket.
    for angle in [tau*i/20 for i in range(20)]:
        x=.009+.218*cos(angle)
        z=.202*sin(angle)
        m.cord([((x,.978,z),.003,.003),((x,.994,z),.008,.007),
                ((x,1.009,z),.003,.003)],"Brasswork",hips,6)
    for side in (-1,1):
        back=[]
        for i in range(11):
            t=i/10
            y=1.054+t*.382
            z=side*(.057+.057*t)
            x=.195+.043*t-.027*t*t
            back.append(((x,y,z),.004,.003))
        m.cord(back,"Woven gold",ribs,6)
        for i in range(14):
            t=(i+1)/15
            z=side*(.063+.060*t+.004*sin(i*2.7))
            y=1.061+.367*t
            x=.196+.041*t-.028*t*t
            m.cord([((x,y-.006,z-.004),.003,.003),((x+.001,y+.005,z+.004),.003,.003)],
                   "Coat shade",ribs,5)
        for i in range(9):
            t=i/8
            a=side*(.15+.90*t)
            y=.806+.015*cos(i*pi)
            p=(.003+.261*cos(a),y,.232*sin(a))
            w=skirt(.30)(cos(a),sin(a))
            m.cord([((p[0],y-.008,p[2]),.003,.004),((p[0],y+.008,p[2]),.004,.003)],
                   "Woven gold",w,5)


def leg(m, label, side):
    thigh, shin, foot = (joint + label for joint in ("Thigh", "Shin", "Foot"))
    knee = "Knee" + label
    x, z = -.013, .106 * side
    m.bones.update({thigh: (x, .745, z), shin: (x, .315, z), foot: (x + .054, .066, z),
                    knee: (x,.53,z)})
    t, s, f = ({name: 1.0} for name in (thigh, shin, foot))

    def contour(y,a):
        boot = bell(y,.035,.086)
        toe = max(0,cos(a))
        instep = bell(y,.107,.041)
        calf = bell(y,.355,.090)
        crease = bell(y,.547,.060)*(.6+.4*cos(2*a))
        x_cut = -.014*boot*toe**3 - .014*calf*max(0,-cos(a)) + .010*crease*cos(a)
        z_cut = .011*boot*sin(a)*toe + .007*instep*sin(a) + .008*calf*sin(a)
        return x_cut,z_cut,.007*crease*sin(7*a+51*y)

    m.loft((x, z), [
        (-.008, .156, .088, .071, f), (.006,.163,.093,.074,f), (.019, .168, .098, .072, f),
        (.042, .165, .098, .069, f), (.071, .146, .091, .059, f),
        (.103, .108, .092, .020, blend(foot, shin, .16)),
        (.144, .086, .088, .003, blend(foot, shin, .73)),
        (.184, .078, .080, -.001, s), (.227, .084, .088, -.002, s),
        (.314,.096,.095,-.010,s), (.374, .102, .101,-.010,s), (.412, .097, .099, .001, s),
        (.433, .106, .103, .002, blend(shin, knee, .08)),
        (.451, .110, .106, .004, blend(shin, knee, .19)),
        (.475, .101, .102, .009, blend(shin, knee, .44)),
        (.504, .099, .097, .010, blend(shin, knee, .76)),
        (.530, .108, .101, .007, {knee:.90,thigh:.10}),
        (.554, .103, .103, .005, blend(knee,thigh,.49)),
        (.585, .113, .107, -.001, blend(knee,thigh,.88)),
        (.628, .122, .110, -.007, t), (.704,.140,.118,-.006,t),
        (.772,.137,.118,-.012,t), (.856,.134,.114,-.013,blend(thigh,"Pelvis",.22)),
        (.933,.124,.108,-.010,blend(thigh,"Pelvis",.74)),
        (.972,.112,.101,-.004,blend(thigh,"Pelvis",.96)),
    ], ["Iron","Leather shadow","Oiled leather",HIDE,HIDE,"Leather shadow","Leather",
        "Oiled leather",HIDE,HIDE,HIDE,"Leather shadow","Brasswork","Leather shadow",
        "Oiled leather",CLOTH,"Linen fold",CLOTH,CLOTH,CLOTH,CLOTH,CLOTH,CLOTH,CLOTH],
        34,.070,.026,contour)
    for face in (-1, 1):
        panel_z=z+face*.103
        m.diamond(x+.005,.338,panel_z,.054,.084,"Leather shadow",shin)
        for i in range(6):
            y=.250+i*.031
            plane=z+face*(.091+.017*bell(y,.364,.08))
            m.diamond(x+.008,y,plane,.024,.016,"Brasswork" if i%2 else "Oiled leather",shin)
        for i in range(13):
            u=x-.060+i*.014
            a=(u,.014,z+face*.087)
            b=(u+.009,.024,z+face*.092)
            m.cord([(a,.0029,.003),(b,.0028,.003)],"Brasswork",f,5)


def arm(m, label, side):
    upper, lower, glove = ("Sleeve" + label, "Bracer" + label, "Glove" + label)
    elbow = "Elbow" + label
    clavicle = "Clavicle" + label
    x,z = .004,.176*side
    wrist = .770
    m.bones.update({upper: (x,1.255,z),lower: (x,.930,z),glove: (x,wrist,z),elbow: (x,1.09,z)})
    m.bones[clavicle] = (x,1.42,z)
    u, l, g = ({name: 1.0} for name in (upper, lower, glove))

    def shoulder(y,a):
        dome=bell(y,1.390,.093)
        sleeve=bell(y,1.234,.132)
        anterior=.008*dome*max(0,cos(a))
        return anterior-.008*sleeve*cos(a*3), .006*side*dome, .006*sleeve*sin(6*a+41*y)

    def root(amount):
        return lambda _,v: mix_weights({upper:1.0},blend(clavicle,"Ribcage",.30-.26*v*side),amount)

    m.loft((x,z),[
        (.699,.046,.048,.009,g),(.719,.062,.060,.005,g),
        (.751,.068,.064,.002,g),(.782,.066,.059,.002,blend(glove,lower,.12)),
        (.809,.051,.056,0,blend(glove,lower,.49)),(.831,.057,.061,0,blend(glove,lower,.86)),
        (.848,.065,.064,0,l),(.871,.066,.065,-.001,l),(.907,.079,.077,-.003,l),
        (.957,.088,.085,-.004,l),(.993,.095,.086,-.005,blend(lower,elbow,.05)),
        (1.011,.099,.091,-.003,blend(lower,elbow,.16)),
        (1.032,.094,.093,-.002,blend(lower,elbow,.30)),
        (1.062,.098,.099,0,blend(lower,elbow,.69)),
        (1.090,.103,.106,.003,{elbow:.92,upper:.08}),
        (1.113,.104,.102,.006,blend(elbow,upper,.42)),
        (1.137,.109,.106,.010,blend(elbow,upper,.71)),
        (1.172,.108,.107,.009,u),(1.205,.122,.115,.008,u),
        (1.263,.125,.113,.002,u),(1.312,.118,.112,-.007,root(.10)),
        (1.345,.122,.115,-.011,root(.22)),(1.361,.124,.120,-.014,root(.34)),
        (1.373,.120,.117,-.012,root(.42)),(1.396,.113,.113,-.009,root(.56)),
        (1.425,.104,.101,-.008,root(.68)),(1.462,.081,.090,-.007,root(.88)),
        (1.488,.058,.068,-.006,root(.96)),
    ],["Leather shadow",HIDE,HIDE,"Leather shadow","Oiled leather","Leather shadow","Brasswork",
        "Oiled leather",HIDE,HIDE,"Brasswork","Leather shadow","Linen fold",CLOTH,
        "Linen fold",CLOTH,CLOTH,CLOTH,CLOTH,CLOTH,"Coat shade","Coat highlight","Woven gold",
        "Coat shade",COAT,COAT,"Coat shade"],34,.073,.024,shoulder)
    # Four curved finger pads sit in the grip around its Y-axis. The thumb overlaps
    # the index pad, and the rounded palm underneath keeps the wrist continuous.
    for k in range(4):
        y=wrist+.037-k*.026
        width=.0148 if k<3 else .0128
        m.cord([
            ((x-.040,y+.006,z+side*.040),width,.014),
            ((x-.010,y+.004,z+side*.059),width,.016),
            ((x+.024,y+.001,z+side*.056),width*.96,.015),
            ((x+.049,y-.006,z+side*.028),width*.84,.013),
            ((x+.051,y-.007,z-side*.008),width*.60,.010),
        ],"Oiled leather" if k<2 else "Leather",g,10)
    m.cord([((x-.043,wrist+.019,z-side*.033),.025,.020),
            ((x-.029,wrist+.049,z-side*.043),.024,.022),
            ((x+.009,wrist+.057,z-side*.044),.022,.020),
            ((x+.035,wrist+.045,z-side*.034),.017,.014),
            ((x+.044,wrist+.028,z-side*.022),.010,.011)],"Leather",g,12)
    for face in (-1, 1):
        for i in range(4):
            y=.883+i*.028
            plane=z+face*(.078+.016*i/3)
            m.diamond(x,y,plane,.031,.018,"Woven gold" if i in (0,3) else "Brasswork",lower)
        for i in range(9):
            t=i/8
            plane=z+face*(.070+.018*t)
            at=(x-.050-.026*t,.872+.114*t,plane)
            end=(at[0]+.009,at[1]+.007,plane)
            m.cord([(at,.0027,.0023),(end,.0026,.0023)],"Brasswork",l,5)
        for i in range(6):
            a=tau*(i+.35)/6
            if sin(a)*face < 0:
                continue
            y=1.374+.008*cos(a)
            p=(x-.012+.121*cos(a),y,z+side*.006+.118*sin(a))
            m.cord([(p,.0034,.0034),((p[0],y+.012,p[2]),.003,.003)],
                   "Brasswork",root(.29)(cos(a),sin(a)),6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = Body()
    torso(body)
    for label, side in (("Near", 1), ("Far", -1)):
        leg(body, label, side)
        arm(body, label, side)
    body.finish()
    bpy.ops.export_scene.gltf(
        filepath=str(options.out / "voinic.glb"), export_format="GLB",
        export_animations=False, export_yup=True, export_cameras=False, export_lights=False,
        export_vertex_color="ACTIVE",
    )


if __name__ == "__main__":
    main()
