#!/usr/bin/env python3
"""Sculpturi originale pe coordonatele articulațiilor Folk; export GLB din Blender Python."""
from math import cos, exp, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def material(name, rgb, roughness):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Roughness'].default_value = roughness
    return m


def loft(name, rows, mat, caps=True, closed=True, smooth=True):
    n = len(rows[0])
    faces = [(r*n + j, r*n + (j+1) % n, (r+1)*n + (j+1) % n, (r+1)*n + j)
             for r in range(len(rows)-1) for j in range(n if closed else n-1)]
    if caps:
        faces.extend([tuple(reversed(range(n))), tuple(range((len(rows)-1)*n, len(rows)*n))])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -z, y) for row in rows for x,y,z in row], [], faces)
    mesh.update()
    mesh.materials.append(mat)
    for face in mesh.polygons:
        face.use_smooth = smooth and len(face.vertices) == 4
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)


def cord(name, path, radii, mat, flat=1., hint=(0,0,1), spline=True):
    points = list(map(Vector, path))
    sizes = [radii]*len(points) if isinstance(radii, float) else radii
    if spline:
        # Catmull–Rom, inclusiv ultimul punct; nu muta ancorele cusăturilor.
        ps, rs = [], []
        for i in range(len(points)-1):
            a,b,c,d = points[max(0,i-1)], points[i], points[i+1], points[min(i+2,len(points)-1)]
            for k in range(5):
                t = k/5
                ps.append(b + .5*((c-a)*t + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
                rs.append(sizes[i]*(1-t)+sizes[i+1]*t)
        points, sizes = ps+[points[-1]], rs+[sizes[-1]]
    rows = []
    for i, (p, r) in enumerate(zip(points, sizes, strict=True)):
        t = (points[min(i+1,len(points)-1)] - points[max(i-1,0)]).normalized()
        u = Vector(hint).cross(t).normalized()
        v = t.cross(u)
        rows.append([p+r*(cos(a*tau/10)*u + flat*sin(a*tau/10)*v) for a in range(10)])
    loft(name, rows, mat)


def save(name):
    bpy.ops.export_scene.gltf(filepath=str(HERE/(name+'.glb')), export_format='GLB',
                              export_yup=True, export_materials='EXPORT')


def hair():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    honey = material('Castaniu arămiu', (.235,.083,.023), .86)
    dark = material('Șuviță umbrită', (.198,.062,.017), .90)
    # Rădăcini în părul scurt existent, o creastă joasă, fără mască peste față.
    cord('Creștet — șuvița ridicată', [(.030,.217,.055),(.009,.225,.061),(-.012,.230,.067),
         (-.033,.227,.075),(-.050,.216,.079),(-.058,.203,.080)],
         [.003,.009,.009,.008,.006,.00055], honey,.61)
    cord('Creștet — șuvița din spate', [(.021,.213,.035),(.008,.220,.042),(-.015,.225,.047),
         (-.036,.222,.050),(-.050,.212,.049)], [.004,.008,.007,.006,.00055], dark,.67)
    cord('Tâmplă — capăt pieptănat', [(-.019,.221,.071),(-.039,.215,.082),(-.054,.202,.089),
         (-.064,.188,.085),(-.063,.178,.085)], [.003,.006,.007,.005,.00045], honey,.61)
    save('suvite')


def shoes(left):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wool = material('Obială, lână spălată', (.22,.177,.124), .96)
    warp = material('Margine îndoită', (.174,.135,.091), .97)
    leather = material('Piele strânsă la gurgui', (.111,.055,.029), .91)
    worn = material('Pliu tocit și fir de cusătură', (.186,.097,.050), .95)
    green = material('Nojiță din fir răsucit', (.17,.218,.10), .95)
    sage = material('Firul ridicat al nojiței', (.229,.276,.145), .97)
    # Secțiuni radiale în milimetri, măsurate pe croiul existent la pivotul Folk.
    # Talpa, markerii și pielea de jos rămân ale lui; nu refacem cizma.
    profile = [
        (-.064,[101,92,79,68,57,52,52,57,63,58,53,55,61,74,87,98]),
        (-.050,[100,93,78,67,56,51,51,56,61,57,52,54,60,73,86,98]),
        (-.035,[94,85,73,63,53,48,48,52,57,53,48,51,57,69,81,92]),
        (-.021,[81,74,65,56,48,44,43,47,52,48,44,47,52,63,72,80]),
        (-.015,[71,65,58,52,45,42,42,45,50,46,43,45,50,59,66,71]),
        (-.006,[56,52,49,45,41,40,41,42,46,43,41,42,46,53,56,57]),
        (.002,[51,47,45,43,40,40,41,42,46,43,41,42,45,50,52,52]),
        (.010,[46,43,42,41,40,40,41,43,46,43,41,42,45,48,49,48]),
        (.020,[41,39,39,39,39,40,42,43,46,43,42,42,45,46,45,42]),
        (.033,[35,33,34,35,38,39,42,44,45,44,42,41,43,43,40,37]),
        (.047,[32,31,33,34,37,39,42,44,44,44,42,39,37,34,33,31]),
        (.075,[31,31,32,33,36,38,42,44,44,44,42,39,36,33,32,31]),
        (.082,[29,29,30,31,34,36,40,42,42,42,40,37,34,31,30,29]),
    ]

    def wrap(a,y,off=0):
        u = (a if left else -a) % tau * 16/tau
        i, f = int(u)%16, u%1
        def radius(r):
            return (r[i]*(1-f)+r[(i+1)%16]*f)*.001
        for (h,p),(k,q) in zip(profile,profile[1:]):
            if y <= k: break
        t = max(0.,min(1.,(y-h)/(k-h)))
        r = radius(p)*(1-t)+radius(q)*t+.0061
        # Pânza trece pe deasupra legăturii preexistente, fără s-o scoată din rig.
        if left and cos(a) > .27:
            tie = min(.053/(abs(sin(a))+.0001),.0335/cos(a))+.0043
            w = max(0.,min(1.,(y+.009)/.014,(.049-y)/.018))
            r += max(0.,tie-r)*w
        peak = exp(-((y+.039)/.023)**2) * exp(-((abs((a+pi)%tau-pi))/.32)**2)
        gather = .00125*cos(22*a)*exp(-((y+.031)/.023)**2)
        r += off + .009*peak + gather
        return r*sin(a), y, .034+r*cos(a)

    turns = [a*tau/64 for a in range(64)]
    loft('Bombeu adunat, gurgui și călcâi', [[wrap(a,y) for a in turns]
         for y,_ in profile if y <= -.015], leather,caps=False)
    loft('Obială înfășurată peste carâmbul păstrat', [[wrap(a,y) for a in turns]
         for y,_ in profile if y >= -.015], wool,caps=False)
    for y in [-.014,.055,.080]:
        path = [wrap(a,y+.0015*sin(a+.8),.0014) for a in turns+[tau]]
        cord('Muchie de suprapunere',path,.00165,warp,flat=.78,hint=(0,1,0),spline=False)
    for a in [i*.24-.84 for i in range(8)]:
        cord('Pliu prins cu fir gros', [wrap(a,-.045,.0010),wrap(a+.025,-.040,.0017),
             wrap(a+.048,-.035,.0010)],.00115,worn)

    for direction in [-1,1]:
        path = [wrap(a*direction,y,.0028) for a,y in [(1.13,-.028), (1.11,-.012),
                (.98,.007),(.78,.024),(.46,.036),(.12,.043)]]
        cord('Nojiță — ramură de prindere',path,.0038,green,.88)
        for y in [-.035,-.028]:
            cord('Întăritură cusută', [wrap(a*direction,y+.004*(a-1.10),.0016)
                  for a in [1.035,1.10,1.166,1.23]], .00125,worn)
    # Nodul asimetric: un capăt scurt tras în afară și bucla îndoită înapoi.
    def knot(name, rows, radius, mat):
        cord(name,[wrap(a,y,lift) for a,y,lift in rows],radius,mat)

    knot('Nod la căpute', [(-.31,.044,.003),(-.15,.050,.009),(.12,.047,.011),
         (.27,.042,.006),(.12,.037,.006),(-.16,.041,.009)],.0047,green)
    if left:
        knot('Capătul scurt', [(-.08,.044,.010),(-.47,.049,.015),(-.79,.047,.017),
             (-1.10,.049,.015)],[.0039,.0038,.0032,.0026],sage)
        knot('Bucla inegală',[(.06,.046,.011),(.45,.057,.017),(.75,.064,.017),
             (.82,.059,.011),(.57,.050,.007),(.20,.045,.009)],.0032,green)
        knot('Capătul lung, întors sub legătură',[(.16,.044,.010),(.39,.036,.010),
             (.50,.020,.008),(.42,.015,.003)],.0034,green)
    else:
        for side in [-1,1]:
            knot('Capăt petrecut',[(0,.046,.010),(side*.34,.043,.010),
                 (side*.48,.035,.005)],.0034,sage)
    save('opinca_stanga' if left else 'opinca_dreapta')


if __name__ == '__main__':
    hair()
    shoes(True)
    shoes(False)
