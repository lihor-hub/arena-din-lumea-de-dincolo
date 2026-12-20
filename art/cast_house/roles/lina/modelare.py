"""Modele locale pentru Lina. Rulare cu Python din Blender 4.5 și bpy."""
import json
import struct
import sys
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

DESTINAȚIE = Path(__file__).resolve().parent


def culoare(cod):
    def linear(channel):
        return channel / 12.92 if channel <= .04045 else ((channel + .055) / 1.055) ** 2.4
    return tuple(linear(int(cod[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)


def material(nume, cod, rugozitate=.88, metal=0, tonuri=False):
    mat = bpy.data.materials.new(nume)
    mat.diffuse_color = culoare(cod)
    mat.use_nodes = True
    noduri = mat.node_tree.nodes
    pbr = noduri.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = mat.diffuse_color
    pbr.inputs["Roughness"].default_value = rugozitate
    pbr.inputs["Metallic"].default_value = metal
    if tonuri:
        c = noduri.new("ShaderNodeVertexColor")
        c.layer_name = "Ton"
        mat.node_tree.links.new(c.outputs["Color"], pbr.inputs["Base Color"])
    return mat


def vector(p):
    x, y, z = p
    return x, -z, y


def plasă(nume, puncte, fețe, mat, tonuri=None, neted=True):
    mesh = bpy.data.meshes.new(nume)
    mesh.from_pydata([vector(p) for p in puncte], [], fețe)
    mesh.update()
    model = bpy.data.objects.new(nume, mesh)
    bpy.context.collection.objects.link(model)
    mesh.materials.append(mat)
    if tonuri:
        atribut = mesh.color_attributes.new(name="Ton", type="FLOAT_COLOR", domain="POINT")
        mesh.color_attributes.active_color = atribut
        mesh.color_attributes.render_color_index = 0
        for element, ton in zip(atribut.data, tonuri):
            element.color = ton
    for polygon in mesh.polygons:
        polygon.use_smooth = neted
    return model


def grilă(nume, puncte, coloane, mat, tonuri=None, închis=False, invers=False):
    fețe = []
    for r in range(len(puncte) // coloane - 1):
        for c in range(coloane if închis else coloane - 1):
            a = r * coloane + c
            b = r * coloane + (c + 1) % coloane
            față = (a, b, b + coloane, a + coloane)
            fețe.append(față[::-1] if invers else față)
    return plasă(nume, puncte, fețe, mat, tonuri)


def interpolare(puncte, densitate=5):
    """Traseu Catmull–Rom cu capete fixate."""
    p = [Vector(v) for v in puncte]
    for i, (b, c) in enumerate(zip(p, p[1:])):
        a = p[max(0, i - 1)]
        d = p[min(i + 2, len(p) - 1)]
        for pas in range(densitate):
            t = pas / densitate
            yield .5 * (2*b + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (d-a+3*(b-c))*t*t*t)
    yield p[-1]


def tub(nume, traseu, rază, mat, laturi=7, plat=1.0, densitate=4, bază=(0, 0, 1)):
    centre = list(interpolare(traseu, densitate))
    puncte = []
    axă = Vector(bază)
    for i, centru in enumerate(centre):
        tangentă = (centre[min(i + 1, len(centre)-1)] - centre[max(0, i-1)]).normalized()
        normală = axă.cross(tangentă).normalized()
        if normală.length_squared < .01:
            normală = Vector((0, 1, 0)).cross(tangentă).normalized()
        laterală = tangentă.cross(normală)
        r = rază(i / (len(centre)-1)) if callable(rază) else rază
        for j in range(laturi):
            t = tau*j/laturi
            puncte.append(centru + r*(cos(t)*normală + plat*sin(t)*laterală))
    fețe = []
    for i in range(len(centre)-1):
        for j in range(laturi):
            a, b = i*laturi+j, i*laturi+(j+1) % laturi
            fețe.append((a, b, b+laturi, a+laturi))
    fețe.extend([tuple(reversed(range(laturi))), tuple(range(len(puncte)-laturi, len(puncte)))])
    return plasă(nume, puncte, fețe, mat)


def amestec(a, b, t):
    return tuple(x + (y-x)*t for x, y in zip(a, b))


def culoare_de_bază(cale, nume, ton):
    """În glTF culoarea pielii multiplică tonurile, la fel ca în Visage."""
    data = cale.read_bytes()
    lungime = struct.unpack_from("<I",data,12)[0]
    meta = json.loads(data[20:20+lungime])
    for mat in meta["materials"]:
        if mat["name"] == nume:
            mat["pbrMetallicRoughness"]["baseColorFactor"] = ton
    bloc = json.dumps(meta,ensure_ascii=False,separators=(",",":")).encode()
    bloc += b" " * (-len(bloc) % 4)
    binar = data[20+lungime:]
    antet = struct.pack("<4sIIII",b"glTF",2,20+len(bloc)+len(binar),len(bloc),0x4E4F534A)
    cale.write_bytes(antet+bloc+binar)


def exportă(nume):
    grupuri = {}
    for model in bpy.context.scene.objects:
        cheie = tuple(slot.material.name for slot in model.material_slots)
        grupuri.setdefault(cheie, []).append(model)
    for modele in grupuri.values():
        if len(modele) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for model in modele:
            model.select_set(True)
        bpy.context.view_layer.objects.active = modele[0]
        bpy.ops.object.join()
    bpy.ops.export_scene.gltf(
        filepath=str(DESTINAȚIE / nume), export_format="GLB",
        export_animations=False, export_skins=False, export_yup=True,
        export_attributes=False, export_cameras=False, export_lights=False,
        export_vertex_color="MATERIAL",
    )
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.data.orphans_purge(do_recursive=True)


class Repere:
    """Cote de ajustare din sculptura scribe, folosite numai la modelare."""

    def __init__(self, cale, nume):
        date = cale.read_bytes()
        lungime = struct.unpack_from("<I", date, 12)[0]
        meta = json.loads(date[20:20+lungime])
        start = 28+lungime

        def acces(indice):
            a = meta["accessors"][indice]
            vedere = meta["bufferViews"][a["bufferView"]]
            tip = {5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]]
            lățime = {"VEC3":3,"VEC4":4,"SCALAR":1}[a["type"]]
            offset = start + vedere.get("byteOffset",0) + a.get("byteOffset",0)
            return np.frombuffer(date, dtype=tip, count=a["count"]*lățime, offset=offset).reshape(-1,lățime)

        nod = next(n for n in meta["nodes"] if n["name"] == nume)
        plasă = meta["meshes"][nod["mesh"]]["primitives"][0]
        self.puncte = [Vector(v) for v in acces(plasă["attributes"]["POSITION"])]
        self.fețe = acces(plasă["indices"]).reshape(-1,3)
        self.tonuri = acces(plasă["attributes"]["COLOR_0"])[:,:3] / 65535
        self.normale = acces(plasă["attributes"]["NORMAL"])
        self.sup = BVHTree.FromPolygons(self.puncte,self.fețe.tolist(),all_triangles=True)

    def pe_față(self,punct,indice,valori):
        a,b,c = self.fețe[indice]
        return barycentric_transform(punct,self.puncte[a],self.puncte[b],self.puncte[c],
            Vector(valori[a]),Vector(valori[b]),Vector(valori[c]))


def cap(cale):
    față_ref = Repere(cale, "SculptedHead")
    păr_ref = Repere(cale, "Hair")
    păr = material("Șuvițe de castan", "533126", .85, tonuri=True)
    păr_închis = material("Castan umbrit", "4f3026")
    păr_mediu = material("Castan la lumină", "684333")
    păr_deschis = material("Castan ars de soare", "79513b")
    fir = material("Legătură din lână", "78684b")
    altoi = material("Tâmplă și pomeți","ca9669",.82,tonuri=True)
    brun = culoare("5d4031")
    castan = culoare("81563b")
    puncte, tonuri = [], []
    for r in range(34):
        t = r / 33
        for i in range(112):
            a = tau*i/112
            # Rădăcină decalată și o coamă strânsă, mai ridicată deasupra cărării.
            față = max(0,cos(a))
            ceafă = max(0,-cos(a))
            unghi = (a+pi) % tau - pi
            frunte = -.021*exp(-((unghi+.52)/.40)**2) + .004*exp(-((unghi-.49)/.27)**2)
            margine = .143 + .066*față**1.05 - .040*ceafă + .012*sin(a)*față + frunte
            v = .024+t*.976
            y = .179 + (.132-.002*sin(a))*cos(v*pi/2)
            y = y*(1-t**4) + margine*t**4
            ampl = sqrt(max(.0004,1-((y-.179)/.134)**2))
            radial = Vector((sin(a),0,cos(a)))
            nivel = Vector((0,y,-.001))
            distanță = ampl/( (sin(a)/.123)**2 + (cos(a)/.146)**2 )**.5
            for reper in (păr_ref, față_ref):
                loc, _, _, _ = reper.sup.ray_cast(nivel+.36*radial,-radial,.357)
                if loc:
                    distanță = max(distanță,(loc-nivel).dot(radial)+.0045)
            deasupra = exp(-((a-.34-.23*(1-t))/.063)**2)*față*t
            striu = cos(33*a + 4*sin(a)*t)
            volum = .002*striu*t + .007*față*max(0,-sin(a))*sin(pi*t) - .0015*deasupra
            puncte.append(nivel+radial*(distanță+volum))
            ton = .42 + .17*sin(6*a + 1.9*t) + .16*striu - .21*deasupra
            tonuri.append(amestec(brun,castan,ton))
    # Acoperă centrul creștetului.
    grilă("Calotă cu cărare oblică", puncte, 112, păr, tonuri, închis=True, invers=True)
    plasă("Închiderea creștetului", puncte[:112]+[(0,.312,-.001)],
        [(112,i,(i+1)%112) for i in range(112)],păr,tonuri[:112]+[amestec(brun,castan,.40)])
    traseu = list(interpolare([(-.095,.128,-.080),(-.079,.104,-.125),
        (-.034,.092,-.148),(.013,.083,-.155),(.053,.081,-.143),
        (.082,.092,-.118),(.100,.113,-.077)],7))
    tub("Miezul împletiturii la ceafă",traseu,.010,păr_închis,9,densitate=1)
    for j in range(3):
        puncte = []
        for i, centru in enumerate(traseu):
            t = i/(len(traseu)-1)
            tangentă = (traseu[min(i+1,len(traseu)-1)]-traseu[max(0,i-1)]).normalized()
            a = (16*pi*t+j*tau/3)
            verticală = Vector((0,1,0))
            spate = tangentă.cross(verticală).normalized()
            puncte.append(centru+.0086*(cos(a)*verticală+.95*sin(a)*spate))
        tub("Șuviță prinsă %d" % (j+1),puncte,lambda t: .0065-.0015*abs(2*t-1),
            (păr_închis,păr_mediu,păr_deschis)[j],7,densitate=2,bază=(0,1,0))
    for j in range(3):
        x,y,z = .083+j*.002, .092+j*.0015, -.118+j*.003
        buclă = [(x-.008*sin(tau*i/12),y+.012*cos(tau*i/12),z+.009*sin(tau*i/12))
            for i in range(13)]
        tub("Tură de lână %d" % (j+1),buclă,.0015,fir,densitate=2,bază=(.7,.1,.7))

    # Relief zygomatic de câțiva milimetri. Suprafețele se sting sub piele
    # la margine și se opresc lateral de pleoapă, deasupra comisurii.
    for semn in (-1, 1):
        puncte, tonuri, normale = [], [], []
        for r in range(23):
            v = r/22
            for i in range(25):
                u = i/24
                y = .072 + .054*v
                x = semn*(.063+.031*u+.008*v)
                loc, _, indice, _ = față_ref.sup.ray_cast((x,y,.3),(0,0,-1),.291)
                relief = ((.0042 if semn > 0 else .0028) * sin(pi*u)**1.5
                    * sin(pi*v)**1.7)
                if loc and loc.z > .029:
                    puncte.append((x,y,loc.z + relief - .0017))
                    tonuri.append((*față_ref.pe_față(loc,indice,față_ref.tonuri),1.0))
                    normale.append(vector(față_ref.pe_față(loc,indice,față_ref.normale).normalized()))
                else:
                    puncte.append((x,y,.009))
                    tonuri.append((.90,.90,.89,1.0))
                    normale.append((0,-1,0))
        suprafață = grilă("Planul pometelui %d" % semn,puncte,25,altoi,tonuri,invers=semn < 0)
        suprafață.data.normals_split_custom_set_from_vertices(normale)
    exportă("tample-si-impletitura.glb")
    culoare_de_bază(DESTINAȚIE / "tample-si-impletitura.glb","Tâmplă și pomeți",culoare("ca9669"))


def pelerină():
    lână = material("Postav cu urzeală deasă", "435448", tonuri=True)
    pânză = material("Clin peticit de doc", "73806c", tonuri=True)
    lizieră = material("Lizieră întoarsă", "354338")
    cusătură = material("Ață de cânepă", "b19b73")
    piele = material("Piele mată", "46362a")
    corn = material("Nasture de corn", "4b3929", .63)
    lemn = material("Fag ros în palmă", "a8794b", .82, tonuri=True)
    var = material("Var prins în fibră", "eae1c2", .96, tonuri=True)
    umed = culoare("526456")
    uscat = culoare("859585")
    petec = culoare("9ba38a")
    petec_umbră = culoare("69775e")

    def umăr(a, t, adaos=0):
        față = max(0, cos(a))
        spate = max(0, -cos(a))
        lateral = abs(sin(a))
        # Răscroitură adâncă pentru brațe, poale scurte în față și în spate.
        gât = .625 - .061*față + .008*spate
        tiv = .295 + .178*lateral**9 - .036*spate + .024*față
        y = gât+(tiv-gât)*t + .006*sin(4*a)*t*t
        lățime = .063 + min(1.0,t*2.60)*.131 + .006*t*sin(3*a)
        prof = .061 + min(1.0,t*3.5)*(.112+.010*față+.001*spate)
        cută = t*(.0032*cos(9*a + 1.4*t)+.002*cos(15*a-2*t))
        return (sin(a)*(lățime + cută + adaos), y, -.009 + cos(a)*(prof + cută + adaos))

    # Pelerina are foi de stânga/dreapta, cu despicătură la piept.
    stânga, dreapta = .37, tau-.19
    puncte, nuanțe = [], []
    coloane = 111
    for i in range(37):
        t = i/36
        for j in range(coloane):
            a = stânga + (dreapta-stânga)*j/(coloane-1)
            puncte.append(umăr(a,t))
            țesătură = .50 + .1*sin(j*2.77)*sin(i*2.6) + .1*cos(9*a + t*8) - .18*t**3
            țesătură -= .15*max(0,sin(3*a-.7))*t**2
            nuanțe.append(amestec(umed, uscat, țesătură))
    grilă("Foi de postav, cu răscroitură", puncte, coloane, lână, nuanțe, invers=True)
    for t, nume in [(0,"Marginea răscroielii"),(1,"Tiv întors")]:
        traseu = [umăr(stânga+(dreapta-stânga)*j/64,t,.0005) for j in range(65)]
        tub(nume, traseu, .004 if t else .0035, lizieră, densitate=2)
    for a in [stânga,dreapta,pi-.11]:
        tub("Margine sau cusătură de îmbinare",[umăr(a,i/18,.0005) for i in range(19)],
            .003 if a != pi-.11 else .002, lizieră, densitate=2)
    for j in range(40):
        a = stânga+(dreapta-stânga)*(j+.5)/40
        tub("Pas de tiv %02d" % j,[umăr(a,.968,.0011),umăr(a+.014,.951,.0013)],
            .00085,cusătură,5,densitate=1)
    tub("Cheotoare scurtă", [(-.028,.511,.155),(-.008,.505,.158),(.026,.504,.161),
         (.046,.510,.156),(.019,.507,.160),(-.028,.519,.145)], .0032, piele, 8)
    tub("Nasture de corn",[(.046,.511,.160),(.046,.511,.168)], .011, corn, 12,
         bază=(0,1,0))
    for x in [.043,.049]:
        tub("Fir prin nasture",[(x,.508,.168),(x,.511,.170),(x,.515,.168)],
            .0009,cusătură)

    def buzunar(u, v, adaos=0):
        x = -.107 + .098*(u-.5) + .014*(v-.5)
        y = .247 + .175*v + .015*(u-.5)
        z = .163 + .016*u + .021*sin(pi*u)*sin(v*pi*.56) + adaos
        return x, y, z

    puncte, tonuri = [], []
    for r in range(21):
        v = r / 20
        for c in range(23):
            u = c / 22
            puncte.append(buzunar(u,v))
            tonuri.append(amestec(petec_umbră,petec,.38+.08*cos(r*2.7)*cos(c*2.9)+.25*v))
    grilă("Buzunar suprapus peste petecul de la scoabe", puncte, 23, pânză, tonuri)
    for u in (0,1):
        tub("Cusătură laterală de buzunar",[buzunar(u,i/10) for i in range(11)],
            .003,lizieră)
        for i in range(8):
            v = (i+.30)/8
            tub("Punct în urma acului", [buzunar(u*.89+.055,v,.0027),
                buzunar(u*.93+.035,v+.04,.0034)], .00135, cusătură, 6, densitate=1)
    tub("Gura buzunarului, întărită",[buzunar(i/16,1,.002) for i in range(17)],.0046,lizieră)
    tub("Pliul de la fund",[buzunar(i/10,0) for i in range(11)],.0025,lizieră)
    for i in range(10):
        u=(i+.30)/10
        tub("Punct al gurii întărite",[buzunar(u,.947,.005),buzunar(u+.025,.976,.0052)],
            .00145,cusătură,6,densitate=1)

    # Bagheta are muchii de lemn fațetat, strat neregulat de var și două cote.
    fețe, puncte, tonuri = [], [], []
    for r in range(16):
        t = r/15
        rază = .0076+.0016*sin(pi*t)-.0037*t**8
        centru = Vector((-.109+.031*t,.407+.092*t,.173-.005*t))
        for i in range(7):
            a = tau*i/7
            puncte.append(centru+Vector((rază*cos(a),-.25*rază*cos(a),.78*rază*sin(a))))
            tonuri.append(amestec(culoare("705138"),culoare("c19a66"),.48+.36*cos(a+r*.18)))
            if r < 15:
                j = r*7+i
                k = r*7+(i+1)%7
                fețe.append((k,j,j+7,k+7))
    for j in (0,105):
        fețe.append(tuple(range(j,j+7) if j==0 else reversed(range(j,j+7))))
    baghetă = plasă("Baghetă de fag și var", puncte, fețe, lemn, tonuri, neted=False)
    baghetă.data.materials.append(var)
    c = baghetă.data.color_attributes["Ton"]
    for face in baghetă.data.polygons:
        ii = min(v//7 for v in face.vertices)
        if ii >= 11 or ii in (4,7):
            face.material_index = 1
            for v in face.vertices:
                c.data[v].color = culoare("ede3cd" if v%3 else "cdc2a7")
    exportă("pelerina-si-bagheta.glb")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    implicit = DESTINAȚIE.parents[3] / "godot/art/atelier/heads/scribe.glb"
    cap(Path(sys.argv[1]) if len(sys.argv) > 1 else implicit)
    pelerină()
