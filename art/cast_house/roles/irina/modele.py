"""Reface modelele originale în Blender 4.5 / Python cu bpy, lângă acest fișier."""
from math import cos, sin, tau
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parent


def mat(name, rgb, rough=.92):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    color = [int(rgb[i:i+2], 16)/255 for i in [0, 2, 4]]
    linear = [v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in color]
    p.inputs['Base Color'].default_value = (*linear, 1)
    p.inputs['Roughness'].default_value = rough
    return m


def point(x, y, z):
    return (x, -z, y)


def cloth(name, rows, material, thickness=.003):
    n = len(rows[0])
    vertices = [point(*p) for row in rows for p in row]
    faces = [(j, j+1, j+n+1, j+n) for j in range(len(vertices)-n) if (j+1) % n]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    mesh.materials.append(material)
    for p in mesh.polygons:
        p.use_smooth = True
    stitch = ob.modifiers.new('Îmbinarea creștetului', 'WELD')
    stitch.merge_threshold = .00008
    skin = ob.modifiers.new('Dosul țesăturii', 'SOLIDIFY')
    skin.thickness = thickness
    return ob


def cord(name, coords, radius, material):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.resolution_u = 6
    curve.bevel_resolution = 2
    curve.bevel_depth = radius
    curve.use_fill_caps = True
    s = curve.splines.new('BEZIER')
    s.bezier_points.add(len(coords)-1)
    for bp, co in zip(s.bezier_points, coords):
        bp.co = point(*co)
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    ob = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(ob)
    curve.materials.append(material)


def sample(profile, y):
    k = next((i for i in range(len(profile)-1) if y < profile[i+1][0]), len(profile)-2)
    a, b = profile[k:k+2]
    before, after = profile[max(k-1, 0)], profile[min(k+2, len(profile)-1)]
    h = b[0]-a[0]
    t = (y-a[0])/h
    return [((2*t-3)*t*t+1)*v+((-2*t+3)*t*t)*w
            + (t-1)**2*t*h*(w-pre)/(b[0]-before[0])
            + (t-1)*t*t*h*(post-v)/(after[0]-a[0])
            for v,w,pre,post in zip(a[1:], b[1:], before[1:], after[1:])]


def vals(a, b, n):
    return [a+(b-a)*i/n for i in range(n+1)]


def veil():
    # Deschiderea urmează arcada, tâmpla, apoi muchia mandibulei; nu ochiul.
    profile = [(-.126,.181,.190,-.025,.61), (-.065,.169,.188,-.019,.60),
               (.020,.162,.179,-.010,.57), (.071,.153,.171,-.009,.61),
               (.132,.156,.162,-.006,.68), (.162,.152,.158,-.003,.65),
               (.186,.146,.152,-.012,.56), (.204,.149,.153,-.014,.40),
               (.229,.145,.143,-.016,.005), (.250,.128,.130,-.016,0),
               (.277,.107,.116,-.021,0), (.296,.079,.086,-.028,0),
               (.308,.046,.048,-.033,0), (.311,.001,.001,-.034,0)]
    def p(y, u, lift=0):
        rx, rz, zc, opening = sample(profile, y)
        opening = max(0, opening)
        a = opening + (tau-2*opening)*u
        drop = min(1,max(0,(.245-y)*5))
        pleat = 1 + (.032*cos(7*a+1.1+y*6) + .015*sin(11*a+y*16))*drop
        clearance = .010*max(0,min(1,(.18-y)*14))*abs(sin(a))
        x = (rx*pleat+lift+clearance)*sin(a)
        z = (rz*pleat+lift)*cos(a)+zc
        # Muchia se retrage în dreptul maxilarului ca să lase profilul liber.
        z -= .067*max(0,cos(a))**2 * max(0,min(1,(.159-y)*18))
        fall = ((.32-y)/.446)**4
        return (x, y+fall*(.061*(.5+.5*cos(a))+.017*sin(a)), z)
    heights = sorted(set(vals(-.126,.311,55)+[row[0] for row in profile]))
    weave = mat('Postav subțire, cărbune', '332e3a')
    edge = mat('Tiv întors, antracit', '28262e')
    thread = mat('In nealbit', 'dbd0b4')
    shadow = mat('Firul cusăturii', '544953')
    mend = mat('Surfilare de in pe dos', '948678')
    silver = mat('Tâmplă căruntă', '807872')
    cloth('Văl de pridvor, croit pe creștet și lăsat la ceafă',
          [[p(y,u) for u in vals(0,1,80)] for y in heights], weave)
    for side in [0,1]:
        def from_edge(u): return u if side == 0 else 1-u
        hem_y = vals(-.120,.228,45)
        across = vals(.012,0,4) if side else vals(0,.012,4)
        cloth('Margine îndoită', [[p(y,from_edge(u),.002) for u in across]
                                 for y in hem_y], edge, .002)
        cord('Linia tivită', [p(y,from_edge(.010),.004) for y in hem_y], .00135, shadow)
        # Fire fine, pieptănate înapoi; se pierd sub marginea întoarsă.
        for i in range(3):
            a = (2*side-1)*(.063 + .004*i)
            b = .187 - .003*i
            cord('Fire cărunte la tâmplă', [(a*.92,b-.005,.106-i*.002), (a,b,.108-i*.002),
                 (a*1.12,b+.006,.110-i*.002), (a*1.25,b+.011,.108-i*.002)], .00135, silver)
    # Nodul de capăt al unei cârpeli scurte, pe marginea dreaptă din cadru.
    for y in vals(.067,.093,4):
        cord('Puncte de surfilare', [p(y,.004,.002),p(y+.001,.010,.003),
             p(y+.002,.014,.002)], .0008, mend)
    x,y,z = p(.078,.011,.004)
    for phase in [0, 3.14]:
        cord('Buclă strânsă de in', [(x+.006*cos(t+phase), y+.004*sin(t+phase),
             z+.0035*cos(2*t+phase)) for t in vals(0, tau, 12)], .00165, thread)
    cord('Capete tocite ale nodului', [(x-.008,y-.013,z), (x-.004,y-.006,z+.003),
         (x,y,z+.004), (x+.006,y+.002,z+.002), (x+.012,y+.004,z-.003)], .00135, thread)


def front():
    # Panou montat pe trunchi, nu pe umăr: brațele rămân libere.
    # Semipanourile se petrec chiar lângă muchia măsurată a crucii existente.
    profile = [(-.083,.177,.167),(-.012,.173,.168),(.059,.161,.155),(.13,.167,.162),
               (.262,.177,.181),(.318,.185,.182),(.422,.187,.178),(.504,.170,.156),
               (.55,.137,.121),(.584,.086,.093),(.604,.051,.081)]
    def p(y, u, lift=0):
        width, depth = sample(profile, y)
        z = depth-.038*u*u+.003*cos(u*18+y*4)+lift
        z += .009*max(0,1-abs(y-.24)/.05)*max(0,1-abs(u)*3)
        throat = max(0,(y-.53)/.074)**2
        return (u*width,y-.028*throat*(1-.80*u*u),z)
    rows = vals(-.083,.604,55)
    weave = mat('Stofă de lucru, prună fumurie', '3b3640')
    facing = mat('Fața cusăturii petrecute', '37313a')
    seam = mat('Cusătură din lână mată', '59505a')
    cross_tie = mat('Șnur de lână pentru crucea canonică', '635148')
    for side in (-1,1):
        cord('Șnurul crucii', [p(y, side*u, .0045) for y,u in
            [(.343,.047),(.383,.15),(.435,.26),(.495,.35),(.55,.41),(.584,.54)]], .0023, cross_tie)
    def lap(y): return -.39+.11*sin(y*5)
    for a,b,up,color in [(lambda y:-1.0,lambda y:lap(y)+.075,0,weave),(lap,lambda y:1.0,.003,facing)]:
        cloth('Foaie de rasă prinsă în răscroială',
              [[p(y,u,up) for u in vals(a(y),b(y),32)] for y in rows], color)
    cord('Muchia petrecută', [p(y,lap(y),.0045) for y in rows], .0016, seam)
    for y in vals(-.060,.563,32):
        cord('Punct întors', [p(y,lap(y)+.046,.005),p(y+.006,lap(y+.006)+.045,.005)], .0006, seam)
    cord('Tivul panoului', [p(-.072,u,.0045) for u in vals(-.97,.97,44)], .0014, facing)
    cord('Răscroiala tivită', [p(.600,u,.0045) for u in vals(-.98,.98,32)], .0014, facing)


for name, build in [('val', veil), ('panou', front)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.convert(target='MESH')
    assert all(o.type == 'MESH' and len(o.data.polygons) for o in bpy.context.selected_objects)
    out = ROOT/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(out), export_apply=True, export_materials='EXPORT',
                              export_yup=True, export_lights=False, export_cameras=False)
    assert out.stat().st_size < 2_000_000
