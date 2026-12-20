"""Modelare originală. Rulare cu Python care include bpy."""
from math import cos, sin, tau, pi
from pathlib import Path
import bpy
import bmesh
from mathutils import Matrix, Vector

DESTINATIE = Path(__file__).resolve().parent
SPRE_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
PALETE = {
    "coama": ("3c2d42","584555","77616a","a48886"),
    "tample": ("58404b","7f6065","a08078","c4a895"),
    "obraz": ("514051","776063","aa8b7b","baa08c"),
    "piept": ("644957","9a7a75","c3a78e","ddc7a6"),
    "remige": ("322b3c","4b3b50","684f5e","876970"),
    "acoperitoare": ("443447","685164","876977","aa8a87"),
    "aurie": ("94613b","c18a4d","e6b964","edcd87"),
}
CENUSA = ("4a3435","36282c","251e25")


def material(cod):
    if cod in bpy.data.materials:
        return bpy.data.materials[cod]
    srgb = [int(cod[i:i+2],16)/255 for i in (0,2,4)]
    rgb = tuple(c/12.92 if c <= .04045 else ((c+.055)/1.055)**2.4 for c in srgb)
    mat = bpy.data.materials.new(cod)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb,1)
    bsdf.inputs["Roughness"].default_value = .83
    mat.diffuse_color = (*rgb,1)
    return mat


class Piesa:
    def __init__(self, rotire=0):
        self.baza = SPRE_BLENDER @ Matrix.Rotation(rotire,3,"Y")
        self.v = []
        self.f = []
        self.m = []

    def adauga(self, varfuri, fete, culori, neted=True):
        offset = len(self.v)
        self.v.extend(self.baza @ Vector(v) for v in varfuri)
        self.f.extend(tuple(i+offset for i in f) for f in fete)
        self.m.extend((c,neted) for c in culori)

    def mesh(self, nume):
        mesh = bpy.data.meshes.new(nume)
        mesh.from_pydata(self.v,[],self.f)
        culori = list(dict.fromkeys(c for c,_ in self.m))
        for c in culori:
            mesh.materials.append(material(c))
        for f,(c,neted) in zip(mesh.polygons,self.m):
            f.material_index = culori.index(c)
            f.use_smooth = neted
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        obiect = bpy.data.objects.new(nume,mesh)
        bpy.context.collection.objects.link(obiect)


def inele(piesa, inele_v, culori, neted=True):
    n = len(inele_v[0])
    fete, materiale = [], []
    for i, tonuri in enumerate(culori):
        for j in range(n):
            k = (j+1)%n
            fete.append((i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j))
            materiale.append(tonuri[j % len(tonuri)])
    fete += [tuple(range(n-1,-1,-1)),tuple(range((len(inele_v)-1)*n,len(inele_v)*n))]
    materiale += [culori[0][0],culori[-1][0]]
    piesa.adauga([v for inel in inele_v for v in inel],fete,materiale,neted)


def nerv(piesa, puncte, fata, raza, culori):
    inele_v = []
    for i,p in enumerate(puncte):
        directie = puncte[min(i+1,len(puncte)-1)]-puncte[max(i-1,0)]
        a = directie.cross(fata).normalized()
        b = a.cross(directie).normalized()
        r = raza*(1-.83*i/(len(puncte)-1))
        inele_v.append([p+r*(a*cos(k*tau/5)+b*sin(k*tau/5)) for k in range(5)])
    inele(piesa,inele_v,[(c,) for c in culori])


def pana(piesa, cotor, varf, normala, latime, paleta, *,
         asimetrie=.43, arc=.016, curbura=.0, grosime=.006, arsa=False):
    """Două steaguri asimetrice, cu nervură convexă și margini despicate."""
    cotor,varf = Vector(cotor),Vector(varf)
    axa = (varf-cotor).normalized()
    lat = axa.cross(Vector(normala)).normalized()
    fata = lat.cross(axa)
    culori = PALETE[paleta]
    sectiuni = [
        (0,.02,.02),(.10,.09,.12),(.21,.53,.69),(.33,.85,.91),
        (.47,.91,1),(.59,.93,.93),(.63,.85,.64),(.66,.92,.88),
        (.75,.86,.80),(.81,.73,.67),(.86,.67,.57),(.90,.43,.38),
        (.93,.48,.37),(.97,.29,.17),(1,.017,.015),
    ]
    if arsa:
        sectiuni[10:] = [(.86,.64,.40),(.90,.20,.31),(.93,.39,.19),(.95,.11,.14),(.97,.025,.02)]

    camere = []
    for t,stanga,dreapta in sectiuni:
        unda = sin(pi*t)
        p = cotor.lerp(varf,t)+fata*(arc*unda)+lat*(curbura*unda)
        a = lat*latime*asimetrie*stanga
        b = lat*latime*(1-asimetrie)*dreapta
        r = fata*grosime*(.3+.7*unda)
        camere.append([
            p-a-r*.56,p-a*.50+r*.44,p+r,p+b*.52+r*.29,p+b-r*.49,
            p+b*.48-r*.75,p-r*.62,p-a*.48-r*.75,
        ])

    tonuri = []
    for t,_,_ in sectiuni[:-1]:
        if arsa and t >= .86:
            a,b,c = CENUSA
            tonuri.append((c,c,c,c,c,c,c,c) if t >= .93 else (c,b,b,c,c,b,b,c))
        elif arsa and t >= .75:
            a,b,c = CENUSA
            tonuri.append((b,b,b,b,c,b,b,c) if t >= .81 else
                          (a,culori[2],culori[2],a,b,b,b,b))
        else:
            tonuri.append(tuple(culori[j] for j in (1,2,2,1,0,0,1,0)))
    inele(piesa,camere,tonuri)
    if arsa:
        ax = [r[2]+fata*.001 for r in camere]
        raza = latime*.022
        nerv(piesa,ax,fata,raza,[culori[3] if t < .81 else CENUSA[1] for t,_,_ in sectiuni[:-1]])
        for i in range(3,10):
            for j in (0,4):
                capat = camere[i+2][j].lerp(camere[i+2][2],.16)+fata*.001
                mijloc = ax[i].lerp(capat,.58)+fata*grosime*.21
                nerv(piesa,[ax[i],mijloc,capat],fata,raza*.36,
                     [culori[3],culori[2] if i < 8 else CENUSA[0]])


def cap():
    piesa = Piesa(.78)
    # Pene așezate înapoi pe creștet. Conturul de jos rămâne deschis la ochi și cioc.
    for i in range(-3,4):
        s = abs(i)
        pana(piesa,(i*.035,.131-s*.011,.085-s*.006),
             (i*.044-.019,.308-s*.031,-.209+s*.016),
             (i*.13,.9,.45),.070-s*.005,"coama",arc=.035,curbura=.019,grosime=.011)
    for i in range(-2,3):
        pana(piesa,(i*.042,.155-abs(i)*.011,.033),(i*.049-.014,.239-abs(i)*.026,-.175),
             (0,1,.50),.060,"tample",arc=.024,grosime=.008)
    for s in (-1,1):
        pana(piesa,(s*.044,.085,.118),(s*.150,.109,-.035),
             (s*.81,.70,.41),.059,"tample",arc=.021,grosime=.009)
        for i in range(4):
            pana(piesa,(s*(.102+i*.009),.004-i*.027,.109-i*.021),
                 (s*(.139+i*.014),-.106-i*.025,-.051-i*.029),
                 (s,.13,.43),.066-i*.005,"obraz",arc=.017,curbura=s*.011,grosime=.008)
        for i in range(3):
            pana(piesa,(s*(.093+i*.023),-.097+i*.011,.079-i*.020),
                 (s*(.106+i*.027),-.263+i*.019,.035-i*.042),
                 (s*.64,.21,.76),.071-i*.010,"piept",arc=.018,grosime=.010)
    piesa.mesh("Creștet și obraji de răpitoare")


def aripi():
    piesa = Piesa()
    for s in (-1,1):
        for i in range(7):
            a = (.081-i*.057,.546+i*.014,s*(.128+i*.035))
            b = (-.368-i*.079,.044+i*.038,s*(.210+i*.047))
            pana(piesa,a,b,(-.24,.42,s),.151-i*.004,"remige",
                 arc=.024,curbura=.017,grosime=.009,asimetrie=.41 if s > 0 else .59)
        for i in range(6):
            a = (.090-i*.061,.557+i*.024,s*(.156+i*.026))
            b = (-.216-i*.075,.333+i*.047,s*(.218+i*.037))
            pana(piesa,a,b,(.05,.43,s),.139-i*.006,"acoperitoare",
                 arc=.028,grosime=.012,asimetrie=.42 if s > 0 else .58)
    pana(piesa,(-.150,.548,.272),(-.690,.193,.448),(-.14,.42,1),.169,"aurie",
         arc=.032,curbura=.026,grosime=.011,arsa=True)
    piesa.mesh("Aripi pliate și remiga arsă")


def lespede(piesa,x,z,ax,az,h,unghi,tonuri,faza):
    varfuri = []
    for y,scara in ((.04,.77),(.53,.99),(1,.73)):
        inel = []
        for i in range(8):
            t = i*tau/8
            r = scara*(1+.14*sin(i*9.41+faza))
            px,pz = cos(t)*ax*r,sin(t)*az*r
            co,si = cos(unghi),sin(unghi)
            inel.append((x+px*co-pz*si,h*y*(1+.16*cos(i*2.7+faza)),z+px*si+pz*co))
        varfuri.append(inel)
    inele(piesa,varfuri,[(tonuri[0],tonuri[1],tonuri[0]),(tonuri[1],tonuri[2])],neted=False)


def urma():
    piesa = Piesa()
    piatra = ("4e424f","5a4d5b","726271")
    lespede(piesa,.016,.004,.232,.150,.120,-.32,piatra,1)
    lespede(piesa,-.189,.060,.094,.108,.073,.82,piatra,2)
    lespede(piesa,.068,.023,.077,.064,.148,.52,("555062","625468","7d6a71"),3)
    pana(piesa,(.021,.101,.025),(-.405,.632,-.065),(.10,.30,1),.229,"aurie",
         arc=.083,curbura=.040,grosime=.011,arsa=True)
    piesa.mesh("Pană arsă prinsă în crăpătura lespezii")


if __name__ == "__main__":
    for fisier,functie in (("cap.glb",cap),("aripi.glb",aripi),("pana.glb",urma)):
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        functie()
        bpy.ops.export_scene.gltf(filepath=str(DESTINATIE/fisier),export_format="GLB",
                                  export_yup=True,export_animations=False,export_skins=False)
