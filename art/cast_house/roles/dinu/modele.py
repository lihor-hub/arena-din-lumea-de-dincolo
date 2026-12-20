"""Construiește piesele statice ale lui Dinu în Blender 4.5 cu bpy."""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

OUT = Path(__file__).resolve().parent


def linear(channel):
    value = int(channel, 16) / 255
    return ((value + .055) / 1.055) ** 2.4 if value > .04045 else value / 12.92


def material(name, colors, roughness, metallic=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*[linear(colors[i:i+2]) for i in (0, 2, 4)], 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return mat


def mesh(name, points, faces, mats, indices=None, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x, -z, y) for x, y, z in points], [], faces)
    data.update()
    for mat in mats:
        data.materials.append(mat)
    if indices is not None:
        for poly, index in zip(data.polygons, indices):
            poly.material_index = index
    # Normalize winding for the closed pieces and flat trim shells.
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    for poly in data.polygons:
        poly.use_smooth = smooth
    node = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(node)
    return node


def tube(name, points, radius, mat):
    lines(name, [points], radius, [mat])


def lines(name, paths, radius, mats):
    sides = 6
    verts, faces, indices = [], [], []
    for path_index, points in enumerate(paths):
        path = [Vector(p) for p in points]
        offset = len(verts)
        for i, point in enumerate(path):
            tangent = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
            frame = Vector((0, 0, 1)) if abs(tangent.z) < .96 else Vector((1, 0, 0))
            across = tangent.cross(frame).normalized()
            normal = tangent.cross(across)
            for s in range(sides):
                a = tau*s/sides
                verts.append(point + radius*(cos(a)*across + sin(a)*normal))
        for i in range(len(path)-1):
            for s in range(sides):
                here = offset + i*sides
                following = here + sides
                j = (s+1) % sides
                faces.append((here+s, here+j, following+j, following+s))
                indices.append(path_index % len(mats))
        faces.extend([tuple(offset+s for s in range(sides-1,-1,-1)),
                      tuple(offset+(len(path)-1)*sides+s for s in range(sides))])
        indices.extend([path_index % len(mats)]*2)
    mesh(name, verts, faces, mats, indices, smooth=True)


def rings(name, rows, position, palette, strip_mats=None, segments=48):
    verts = [position(row, a*tau/segments) for row in rows for a in range(segments)]
    faces, indices = [], []
    for i in range(len(rows)-1):
        for a in range(segments):
            here = i*segments
            j = (a+1) % segments
            faces.append((here+a, here+j, here+j+segments, here+a+segments))
            indices.append(strip_mats[i] if strip_mats else 0)
    faces.append(tuple(range(segments)))
    faces.append(tuple(range(len(verts)-segments, len(verts))))
    indices.extend([0, 0])
    mesh(name, verts, faces, palette, indices, smooth=True)


def cap():
    felt = material("Postav cărbuniu", "464747", .94)
    band = material("Tiv de lână răsucită", "61544c", .93)
    seam = material("Cusătură la muchie", "766857", .96)
    hair = material("Păr brun tuns", "4d372d", .87)
    gray = material("Fire cărunte", "746557", .89)
    # Asymmetric crown, rolled leading edge and low rear, fitted over old cap.
    rows = [
        (.169, .154, .169, .001, -.003, .0),
        (.175, .174, .190, .000, -.004, .0),
        (.199, .181, .195, -.002, -.005, .04),
        (.228, .178, .189, -.003, -.006, .1),
        (.253, .166, .174, -.006, -.014, .21),
        (.291, .155, .152, -.009, -.022, .45),
        (.331, .152, .142, -.011, -.029, .73),
        (.379, .147, .129, -.011, -.036, .74),
        (.400, .106, .090, -.014, -.043, .84),
        (.406, .052, .043, -.017, -.048, .36),
        (.407, .008, .007, -.019, -.051, .02),
    ]

    def crown(row, a):
        y, rx, rz, x, z, fold = row
        swing = .004*cos(4*a+.24)*fold + .0013*cos(9*a + 16*y)
        slant = .014*sin(a) - .009*cos(a) - .003*sin(a)**2
        return (x+(rx+swing)*sin(a),
                y+fold*slant+.002*cos(a),
                z+(rz+swing)*cos(a))

    rings("Căciulă cu calotă aplecată", rows, crown, [felt, band],
          [0, 1, 1, 0, 0, 0, 0, 0, 0, 0])
    stitches = []
    for a in [tau*i/36 for i in range(36)]:
        path = []
        for delta, lift in [(-.030, -.002), (0, .003), (.032, .002)]:
            x, y, z = crown(rows[2], a+delta)
            path.append((x+.0012*sin(a), y+lift, z+.0012*cos(a)))
        stitches.append(path)
    lines("Puncte de tiv", stitches, .00085, [seam, band, band])
    for angle in [-1.17, 1.92]:
        tube("Cusătura calotei", [crown(row, angle+.012*i) for i, row in enumerate(rows[3:9])],
             .0013, band)

    # Brush-cut sideburns follow the temple toward the mandibular hinge.
    # Their ends are offset. Brow, zygomatic front, lids, lips and chin stay bare.
    for side in (-1, 1):
        fall = .007 if side == -1 else 0
        temple = [
            (.193, .129, .056, .018, .024), (.171, .131, .053, .0165, .022),
            (.148, .130, .050, .013, .018), (.125-fall*.55, .126, .052, .010, .014),
            (.111-fall, .121, .048, .005, .009), (.104-fall, .118, .042, .001, .002),
        ]

        def lock(row, a):
            y, x, z, width, depth = row
            detail = .0008*sin(5*a+67*y)
            return ((x+(width+detail)*sin(a))*side, y, z+(depth+detail)*cos(a))

        rings("Perciun stâng" if side < 0 else "Perciun drept", temple, lock, [hair], segments=18)
        fibers = []
        for a in (-.55, -.17, .24, .45, .71):
            fibers.append([(x, y, z+.00058) for x,y,z in
                           (lock(row, a+i*.060) for i,row in enumerate(temple[1:4]))])
        lines("Fire scurte la tâmplă", fibers, .00046, [hair, gray, hair])
    export("caciula.glb")


# Mantle edge coordinates follow the existing Folk coat at bulk 1.18.
COAT = [
    (-.444,.255,.183,-.014), (-.378,.253,.178,-.018), (-.198,.224,.172,-.014),
    (.060,.196,.151,0), (.162,.204,.160,.006), (.300,.226,.181,.012),
    (.432,.238,.177,.006), (.492,.239,.164,-.006), (.564,.184,.133,-.012),
    (.595,.114,.105,-.007),
]


def coat_point(y, a, rise=0):
    for low, high in zip(COAT, COAT[1:]):
        if low[0] <= y <= high[0]:
            f = (y-low[0])/(high[0]-low[0])
            width, depth, offset = [v+(w-v)*f for v,w in zip(low[1:], high[1:])]
            ripple = 1+.027*(cos(a*6+y*4.4)+.32*sin(a*11-y*9.1))
            return (sin(a)*(width*ripple+rise), y, cos(a)*(depth*ripple+rise)+offset)
    raise ValueError(f"Outside the coat: {y}")


def folded_edge(name, rows, paints):
    verts, faces, ids = [], [], []
    for y, center, width, fold in rows:
        for direction in (1, -1):
            for u in (-1, -.55, .1, .62, 1):
                a = center+u*width
                thick = (.004+.009*sin(pi*(u+1)*.5))*fold
                verts.append(coat_point(y, a, .004+direction*thick))
    for i in range(len(rows)-1):
        p = i*10
        for side in (0,5):
            for j in range(p+side, p+side+4):
                faces.append((j,j+1,j+11,j+10))
                ids.append(1 if side or j == p else 0)
        for edge in (0,4):
            j = p+edge
            faces.append((j,j+5,j+15,j+10))
            ids.append(1)
    for p in (0, (len(rows)-1)*10):
        faces.append(tuple([p+i for i in range(5)]+[p+i for i in range(9,4,-1)]))
        ids.append(1)
    mesh(name, verts, faces, paints, ids, smooth=True)


def grip():
    wood = material("Păr șlefuit de palmă", "8f633f", .75)
    grain = material("Fibră netezită", "ad8358", .86)
    cut = material("Lemn în adâncul crestăturii", "533925", .96)
    leather = material("Baretă de piele ceruită", "5a4034", .87)
    thread = material("Fir de in ceruit", "9a7e66", .94)
    # Section rows carve actual four V-shaped notches into the forward shoulder
    # of the old grip. A narrow web stays intact along the back of each cut.
    rows = [(.027, .012, 0), (.019, .025, 0)]
    for i, center in enumerate((.002, -.019, -.040, -.062)):
        span = .006 if i == 3 else .0045
        rows.extend([(center+span,.026,0), (center,.023,.019 if i == 3 else .013),
                     (center-span,.025,0)])
    rows.extend([(-.088,.024,0), (-.099,.015,0)])

    def section(row, a):
        y, radius, bite = row
        groove = bite * max(0, cos(a))**12 * (.76+.24*sin(a))
        return (.096-.36*y+radius*sin(a), y, .189+.29*y+.014*cos(a)-groove)

    bands = [2 if rows[i][2] or rows[i+1][2] else (1 if i % 4 == 2 else 0)
             for i in range(len(rows)-1)]
    rings("Mânerul de păr cu patru crestături", rows, section, [wood, grain, cut], bands, 28)
    tube("Baretă cusută de brâu",
         [(.075,.079,.161),(.078,.066,.188),(.082,.043,.211),
          (.086,.020,.209),(.098,.014,.196),(.098,.030,.187),(.096,.065,.172)],
         .0055, leather)
    lines("Întăritură la prindere",
          [[(.074+i*.004,.067,.191),(.076+i*.004,.061,.195)] for i in range(4)],
          .0010, [thread])


def coat(court):
    felt = material("Postav de serviciu", "51595a" if court else "465868", .96)
    lining = material("Dosul postavului", "6e6759" if court else "676b67", .96)
    thread = material("In răsucit", "a49a80" if court else "aaa18e", .95)
    bone = material("Bumb cioplit", "867454", .80)
    kersey = material("Petec la brâu", "626052" if court else "687378", .97)

    # Two separately cut front facings, rolled crownward, one held by a loop
    # at the Târg; the same waist repair stays under the stress of the belt.
    for side in (-1,1):
        rows = [(.093,.64,.055,.48), (.15,.65,.10,.55), (.205,.69,.14,.65),
                (.26,.72,.16,.9), (.34,.73,.18,1),
                (.42,.78,.22,1), (.48,.89,.26,1.3), (.519,1.00,.28,1.4),
                (.553,1.04,.26,1.45), (.572,1.09,.11,.80)]
        if side > 0 and not court:
            rows = [(y,a+.115*sin((y-.093)/.479*pi),w,f) for y,a,w,f in rows]
        folded_edge("Fața hainei", [(y,a*side,w,f) for y,a,w,f in rows], [felt, lining])
        stitches = []
        for y in [.126+i*.014 for i in range(31)]:
            angle = (.62+.12*sin((y-.093)/.479*pi)+max(0,y-.40)*2.1)*side
            stitches.append([coat_point(y,angle,.018), coat_point(y+.007,angle+.028*side,.019)])
        lines("Tighele pe față", stitches, .0011, [thread, lining, thread])
    if court:
        tube("Găitanul prins", [(-.113,.399,.156),(-.088,.393,.181),(-.032,.389,.193),
             (.047,.394,.182),(.118,.409,.150)], .0038, lining)
        rings("Bumb găurit", [(.392,.010),(.397,.015),(.408,.013),(.414,.005)],
              lambda row,a: (.122+row[1]*sin(a),row[0],.156+row[1]*cos(a)), [bone], segments=20)
    patch = [(-.193,-.91,.191,.6),(-.169,-.91,.205,.70),(-.093,-.88,.21,1),
             (-.040,-.86,.19,.68),(-.019,-.86,.16,.5)]
    folded_edge("Petec sub brâu", patch, [kersey, lining])
    paths = []
    for y in [-.181+i*.016 for i in range(10)]:
        for a in (-1.07,-.71):
            paths.append([coat_point(y,a,.015),coat_point(y+.006,a+.035,.017)])
    lines("Surfilarea petecului", paths, .0012, [thread])
    grip()
    export("haina-targ.glb" if court else "haina-vale.glb")


def export(filename):
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / filename), export_format="GLB",
        export_yup=True, export_animations=False, export_skins=False,
        export_morph=False, export_cameras=False, export_lights=False,
    )


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cap()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    coat(court=False)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    coat(court=True)
