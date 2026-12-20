"""Geometrie originală pentru Fârtatul. Rulare cu Python care are modulul bpy."""
import math
from pathlib import Path
import random

import bpy
import bmesh
from mathutils import Vector

DEST = Path(__file__).resolve().parent
RNG = random.Random(6811)


def pigment(name, rgb, roughness=.87, metal=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return mat


def xyz(v):
    x, y, z = v
    return (x, -z, y)


def mesh(name, vertices, faces, mat, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(v) for v in vertices], [], faces)
    data.update()
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for poly in data.polygons:
        poly.use_smooth = smooth
    return obj


def loft(name, rings, mat, smooth=True, close_base=True):
    count = len(rings[0])
    faces = [tuple(reversed(range(count)))] if close_base else []
    for row in range(len(rings) - 1):
        for j in range(count):
            a = row * count
            k = (j + 1) % count
            faces.append((a+j, a+k, a+k+count, a+j+count))
    faces.append(tuple(range((len(rings)-1)*count, len(rings)*count)))
    return mesh(name, [v for ring in rings for v in ring], faces, mat, smooth)


def panel(name, grid, mat, thickness):
    rows, cols = len(grid), len(grid[0])
    front = [v for row in grid for v in row]
    faces = []
    for i in range(rows - 1):
        for j in range(cols - 1):
            a = i * cols + j
            faces.append((a,a+1,a+cols+1,a+cols))
    obj = mesh(name, front, faces, mat)
    modifier = obj.modifiers.new("Margine întoarsă", "SOLIDIFY")
    modifier.thickness = thickness
    modifier.offset = -1
    return obj


def cord(name, path, radii, mat, sides=7):
    points = [Vector(v) for v in path]
    rings = []
    for i, center in enumerate(points):
        tangent = (points[min(i+1, len(points)-1)] - points[max(i-1, 0)]).normalized()
        radial = tangent.cross(Vector((1, 0, 0))).normalized()
        if radial.length < .01:
            radial = tangent.cross(Vector((0, 1, 0))).normalized()
        other = tangent.cross(radial)
        radius = radii[i]
        rings.append([center + radius*(math.cos(k*math.tau/sides)*radial
                                        + math.sin(k*math.tau/sides)*other)
                      for k in range(sides)])
    return loft(name, rings, mat)


def shade(obj, amount):
    data = obj.data
    tint = data.color_attributes.new("Fibră", "FLOAT_COLOR", "POINT")
    for v in data.vertices:
        x, y, z = v.co
        tone = 1 - amount * (.52+.27*math.sin(163*x+51*z+18*y) + RNG.random()*.21)
        tint.data[v.index].color = (tone, tone, tone, 1)


def export(name):
    for obj in bpy.context.scene.objects:
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = name.capitalize()
    bpy.ops.export_scene.gltf(filepath=str(DEST / f"{name}.glb"), export_format="GLB",
                              export_animations=False, export_skins=False,
                              export_use_gltfpack=False, export_apply=True,
                              export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True)
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)


def head():
    silver = pigment("Păr cărunt, umbră la rădăcină", (.36,.285,.202))
    beard = pigment("Barbă căruntă, vârfuri tocite", (.375,.298,.215))
    # Măsurători la cele două sculpturi canonice. Coama e mai înaltă spre
    # tâmpla stângă și lasă pavilionul urechii liber în spatele perciunelui.
    rings = []
    for i in range(34):
        ring = []
        t = i/33
        for j in range(104):
            a = j*math.tau/104
            front = (1 + math.cos(a)) / 2
            edge = .050 + .185*front**1.72 + .016*math.sin(a)*front
            ear = math.exp(-((abs(math.atan2(math.sin(a),math.cos(a)))-1.44)/.28)**2)
            edge += .009*ear
            y = edge + (.329-edge)*t
            rx = .158 * math.sqrt(max(.0002, 1 - ((y-.160)/.170)**2))
            rz = .169 * math.sqrt(max(.0002, 1 - ((y-.154)/.178)**2))
            sweep = a - .51*t + .05*math.sin(3*a)
            relief = (.0035*math.cos(19*sweep) + .0013*math.cos(31*sweep+.4))*(.8-.45*t)
            ring.append((-.015*t*t + (rx+relief)*math.sin(a),
                         y+.004*t*math.sin(-a),
                         -.004+(rz+relief)*math.cos(a)))
        rings.append(ring)
    # Aceeași plasă urmărește cărarea și șuvițele. Cutele scurte sunt
    # modelate în suprafață, cu valori mai închise la rădăcină.
    margin = [(x*.976, y+.003, (z+.004)*.968-.004) for x,y,z in rings[0]]
    fade = loft("Coamă pieptănată din cărare", [margin]+rings, silver, close_base=False)
    colors = fade.data.color_attributes.new("Șuvițe", "FLOAT_COLOR", "POINT")
    for v in fade.data.vertices:
        row,j = divmod(v.index, 104)
        t = max(0,row-1)/33
        a = j*math.tau/104
        sweep = a-.51*t+.05*math.sin(3*a)
        shade_value = .82 + .085*math.cos(19*sweep) + .040*math.cos(31*sweep+.4)
        shade_value -= .050*math.exp(-t*18)
        colors.data[v.index].color = (shade_value, shade_value, shade_value, 1)
    # Pană scurtată peste mandibulă. Conturul inferior cade oblic, iar
    # marginea de sus intră sub barba canonică, la distanță de buze.
    # Unghi, margine de sus, rază la margine, margine jos, rază jos.
    contour = [(0,-.018,.132,-.068,.088),(.20,-.018,.130,-.066,.087),
               (.39,-.017,.127,-.063,.083),(.56,-.014,.126,-.051,.082),
               (.76,-.010,.126,-.035,.082),(.95,-.003,.131,-.027,.073),
               (1.12,-.001,.118,-.023,.074),(1.24,.003,.111,-.017,.073)]
    jaw = []
    for i in range(17):
        t = i/16
        row = []
        for j in range(73):
            a = -1.24 + j*2.48/72
            angle = abs(a)
            k = next(k for k in range(1,len(contour)) if angle <= contour[k][0]+1e-8)
            lo,hi = contour[k-1], contour[k]
            f = (angle-lo[0])/(hi[0]-lo[0])
            top,r_top,bottom,r_bottom = [u+(v-u)*f for u,v in zip(lo[1:],hi[1:])]
            y = top + (bottom-top+.003*math.sin(a))*t
            radius = r_top + (r_bottom-r_top)*t*t + .006*math.sin(math.pi*t)
            radius += .0021*math.sin(43*a+2*t)*math.sin(math.pi*t)
            row.append((radius*math.sin(a),y,radius*math.cos(a)-.008))
        jaw.append(row)
    shade(panel("Vârf de barbă tuns oblic", jaw, beard, .005),.17)
    export("tample")


def coat():
    wool = pigment("Dimie brună, neuniformă", (.193,.115,.070))
    binding = pigment("Tiv întors, lână întețită", (.101,.060,.038))
    patch = pigment("Petec, dosul stofei", (.245,.166,.110))
    seam = pigment("Fir de cânepă ceruit", (.445,.316,.172))
    strap = pigment("Piele de legătură", (.093,.055,.034))
    horn = pigment("Închizătoare din corn lustruit", (.26,.193,.111), .56)
    # y, semilățime, semiadâncime, centru Z, deschidere pe față.
    # Un lat suprapus, din clinuri. Se oprește înainte de umărul mobil.
    profile = [(-.425,.255,.184,-.011,.54),(-.388,.254,.187,-.010,.42),
               (-.259,.238,.190,-.007,.38),(-.138,.231,.194,-.002,.35),
               (-.012,.219,.189,.003,.29),(.093,.220,.179,.006,.42),
               (.220,.227,.187,.007,.28),(.338,.239,.196,.006,.13),
               (.425,.234,.190,.005,.13),(.495,.205,.157,.003,.22),
               (.547,.174,.133,-.008,.41),(.584,.129,.100,-.008,.56)]
    def edge(y, a, offset=0):
        j = next((i for i in range(1,len(profile)) if y<=profile[i][0]), len(profile)-1)
        low, high = profile[j-1], profile[j]
        f = (y-low[0])/(high[0]-low[0])
        x, z, center, _ = [lo+(hi-lo)*f for lo,hi in zip(low[1:],high[1:])]
        fold = .003*math.sin(17*a+5*y) + .002*math.cos(7*a-13*y)
        fold += .048*math.exp(-((y-.493)/.079)**2)*math.exp(-((a-.63)/.54)**2)
        return ((x+offset)*math.sin(a), y, center+(z+fold+offset)*math.cos(a))

    def opening(y):
        j = next((i for i in range(1,len(profile)) if y<=profile[i][0]), len(profile)-1)
        low, high = profile[j-1], profile[j]
        f = (y-low[0])/(high[0]-low[0])
        return low[-1]+(high[-1]-low[-1])*f

    ys = [profile[0][0]+i*(profile[-1][0]-profile[0][0])/45 for i in range(46)]
    grid = [[edge(y, opening(y)+k*(1.46-opening(y))/29) for k in range(30)] for y in ys]
    shade(panel("Latul petrecut al hainei", grid, wool, .007),.21)
    for a_fn in (opening, lambda _y: 1.43):
        cord("Tivul latului", [edge(y,a_fn(y),.004) for y in ys],
             [.0058]*len(ys), binding)
    for y in (-.416,.583):
        cord("Muchie culcată", [edge(y,opening(y)+k*(1.45-opening(y))/25,.003) for k in range(26)],
             [.0046]*26, binding)
    for y in (.212,.299,.386):
        a = opening(y)
        strap_grid = [[edge(y+dy, a+k*.044, .014) for k in range(-4,5)] for dy in (-.011,0,.011)]
        panel("Bridă prinsă în dos", strap_grid, strap, .006)
        x, y, z = edge(y,a+.03,.021)
        cord("Nasture de corn", [(x-.016,y-.006,z),(x-.010,y-.003,z+.003),
                                (x+.011,y+.003,z+.004),(x+.017,y+.005,z)],
             [.003,.0056,.0054,.0032],horn,10)
    repair = []
    for i in range(12):
        y = -.379 + i*.107/11
        left = .65 + .06*math.cos(i*.5)
        right = 1.13 + .04*math.sin(i*.65)
        repair.append([edge(y,left+(right-left)*k/11,.006) for k in range(12)])
    shade(panel("Întăritură deasupra genunchiului", repair, patch, .005),.17)
    for i in range(1,11,2):
        for a in (.70,1.10):
            y = -.38 + i*.010
            cord("Punct de refacere", [edge(y,a-.035,.008), edge(y+.007,a,.013),
                                     edge(y+.009,a+.033,.007)], [.0014]*3, seam, 6)
    for i in range(6):
        a = .72+i*.065
        cord("Punct la marginea petecului", [edge(-.373,a-.021,.008), edge(-.370,a,.012),
                                           edge(-.363,a+.015,.008)], [.0014]*3,seam,6)
    export("haina")


def beam(name, rings, mat):
    """Prismă cu muchii teșite și capete tăiate."""
    obj = loft(name, rings, mat, False)
    bevel = obj.modifiers.new("Teșire", "BEVEL")
    bevel.width = .004
    bevel.segments = 2
    return obj


def trace():
    oak = pigment("Stejar despicat, patină de apă", (.175,.113,.063))
    exposed = pigment("Stejar, fibră răzuită", (.311,.212,.118))
    crack = pigment("Fibră deschisă", (.122,.080,.045))
    lead = pigment("Plumb mat oxidat", (.26,.272,.25), .72, .68)
    rubbed = pigment("Plumb frecat la vârf", (.39,.401,.366),.55,.65)
    iron = pigment("Fier făurit", (.115,.112,.098),.66,.58)
    flax = pigment("Fir de in răsucit", (.462,.330,.167))

    beam("Talpa din stejar", [
        [(-.32,-.035,-.13),(-.28,-.022,.127),(-.29,.072,.126),(-.32,.081,-.13)],
        [(.29,-.039,-.14),(.32,-.017,.12),(.32,.058,.13),(.29,.067,-.14)]
    ], oak)
    beam("Montant cu umăr", [
        [(-.265,.042,-.067),(-.167,.048,-.067),(-.162,.052,.041),(-.258,.047,.047)],
        [(-.263,.536,-.074),(-.176,.532,-.073),(-.169,.543,.038),(-.258,.550,.044)]
    ], oak)
    beam("Capăt ieșit din cep", [
        [(-.282,.491,-.059),(-.281,.494,.036),(-.279,.565,.041),(-.282,.571,-.060)],
        [(.135,.486,-.059),(.145,.486,.043),(.136,.547,.048),(.122,.554,-.062)]
    ], exposed)

    for i in range(11):
        y = .499+i*.0050
        cord("Fibră în jug",
             [(-.266,y,.044),(-.123,y+.0015,.046),(.018,y-.003,.048),(.122,y-.005,.049)],
             [.0008,.0010,.0010,.0007],oak, 5)
    for i in range(9):
        x = -.251+i*.008
        cord("Fibră pe montant",
             [(x,.097,.049),(x-.003,.241,.047),(x+.002,.352,.045),(x-.002,.482,.044)],
             [.0009,.0013,.0009,.0006],exposed if i%3 else crack,5)
    for y in (.446,.465):
        cord("Legătura sub cep",
             [(-.271,y,-.079),(-.166,y-.005,-.078),(-.158,y-.006,.048),
              (-.270,y+.003,.057),(-.273,y,-.079)],
             [.005]*5,flax,9)
    cord("Cui forjat de agățare", [(.047,.526,.023),(.046,.525,.068),(.046,.537,.098)],
         [.007,.006,.008],iron,8)
    cord("Fir în repaus", [(.044,.519,.084),(.051,.455,.085),(.051,.313,.087),
                          (.051,.202,.087)], [.0032,.0027,.0025,.0029],flax,8)
    knot = [(.046+.007*math.sin(k*math.tau/16), .522+.011*math.cos(k*math.tau/16), .081)
            for k in range(17)]
    cord("Nod la cui", knot, [.0032]*17, flax)
    # Plumbul are umăr rotunjit, patru fețe de turnare și vârf uzat.
    def bob_ring(y, radius):
        return [(.051+radius*math.sin(math.tau*k/8),y,.087+radius*math.cos(math.tau*k/8))
                for k in range(8)]
    loft("Corp de plumb", [bob_ring(y,r) for y,r in [
        (.118,.015),(.151,.042),(.180,.044),(.198,.028),(.207,.012)]],lead,False)
    loft("Vârf frecat de lemn", [bob_ring(y,r) for y,r in [
        (.092,.0038),(.096,.006),(.118,.015)]],rubbed,False)
    # Cui de lucru lăsat drept, lângă fir, cu capul ciocănit.
    cord("Cui drept de lucru",[(.155,.076,.064),(.225,.082,.043),(.287,.078,.025)],
         [.002,.007,.008],iron,6)
    cord("Cap de cui",[(.282,.078,.027),(.294,.078,.024)],[.016,.014],iron,6)
    export("cumpana")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    head()
    coat()
    trace()
