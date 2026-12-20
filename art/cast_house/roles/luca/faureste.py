"""Sursă de modelare. Rulează cu Python + bpy 4.5 din orice director."""
from collections import defaultdict
from math import cos, sin, tau
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def pigment(name, rgb, roughness, metal=0.0):
    rgb = [int(rgb[i:i+2], 16)/255 for i in (0, 2, 4)]
    color = [q/12.92 if q < .04045 else ((q+.055)/1.055)**2.4 for q in rgb] + [1]
    m = bpy.data.materials.new(name)
    m.diffuse_color = color
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = color
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metal
    return m


piese = defaultdict(list)


def forma(nume, puncte, fete, material):
    piese[nume].append((puncte, fete, material))


def inele(nume, sectiuni, material):
    n = len(sectiuni[0])
    fete = [tuple(reversed(range(n)))]
    for i in range(len(sectiuni)-1):
        a, b = i*n, (i+1)*n
        fete += [(a+j, a+(j+1)%n, b+(j+1)%n, b+j) for j in range(n)]
    fete += [tuple(range((len(sectiuni)-1)*n, len(sectiuni)*n))]
    forma(nume, [p for sect in sectiuni for p in sect], fete, material)


def fir(nume, path, raze, material, n=8, adancime=1.0, directie=(0, 0, 1)):
    assert len(path) == len(raze) >= 2 and min(raze) > 0
    path = list(map(Vector, path))
    profil = []
    for i, (p, r) in enumerate(zip(path, raze)):
        t = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
        u = t.cross(Vector(directie)).normalized()
        v = t.cross(u).normalized()
        profil.append([p+r*(cos(a*tau/n)*u + adancime*sin(a*tau/n)*v) for a in range(n)])
    inele(nume, profil, material)


def fasie(nume, rows, material, spate):
    # Fâșie închisă, nu o față fără grosime. Decalajul lasă muchii de tăiere reale.
    nr, nc = len(rows), len(rows[0])
    p = [Vector(q) for row in rows for q in row]
    m = len(p)
    f = [(i*nc+j, i*nc+j+1, (i+1)*nc+j+1, (i+1)*nc+j)
         for i in range(nr-1) for j in range(nc-1)]
    back = [tuple(m+k for k in reversed(q)) for q in f]
    bord = (list(range(nc)) + [i*nc+nc-1 for i in range(1,nr)] +
            list(range(m-2,m-nc-1,-1)) + [i*nc for i in range(nr-2,0,-1)])
    margine = [(a,b,b+m,a+m) for a,b in zip(bord,bord[1:]+bord[:1])]
    forma(nume, p+[q+Vector(spate) for q in p], f+back+margine, material)


def tiv(nume, path, r, material):
    fir(nume, path, [r]*len(path), material)


def cusatura(nume, path, pas, r, material):
    for start, end in zip(path, path[1:]):
        a, b = Vector(start), Vector(end)
        n = max(1, round((b-a).length/pas))
        for i in range(n):
            p, q = (a.lerp(b, (i+w)/n) for w in (.16,.71))
            mid = (p+q)*.5 + Vector((0,0,r*.58))
            fir(nume, [p, mid, q], [r*.75,r,r*.75], material, 6)


castaniu = pigment('Castaniu pieptănat', '90522a', .82)
umbra = pigment('Castaniu la rădăcină', '754222', .88)
spic = pigment('Șuviță luminată', '9c5e33', .82)
fetru = pigment('Pâslă brună presată', '3d2c24', .91)
fetru_tiv = pigment('Margine tasată de pâslă', '49342b', .94)
piele = pigment('Piele frecată la buzunar', '66432f', .83)
cant = pigment('Muchie ceruită', '4d3225', .80)
piele_moale = pigment('Petec din piele întoarsă', '826048', .91)
cus = pigment('Fir ceruit de in', 'b29a71', .87)
siret = pigment('Șiret de meșină', 'b78658', .86)


def tample():
    # Asimetria urmează cărarea capului existent. Vârfurile rămân lateral de arcade.
    for side, nudge in [(-1, .0),(1, -.014)]:
        for j in range(4):
            d = j*.0044
            p = [(side*(.096+d),.211+nudge+d,.085-d),
                 (side*(.102+d),.184+nudge,.079-d*.93),
                 (side*(.108+d),.147+nudge+d*.32,.066-d*.71),
                 (side*(.112+d*.83),.105+nudge*.45+d*1.18,.047-d*1.02),
                 (side*(.107+d*.64),.084+nudge*.42+d*1.23,.046-d*.88)]
            fir('Tâmplă pieptănată',p,[.0026,.0063,.0069,.0047,.00045],
                [castaniu,spic,castaniu,umbra][j],10,.48,(1,0,1))
    for j in range(3):
        d = j*.006
        p = [(-.041+d,.209+d*.65,.124),(-.066+d,.201+d*.42,.116),
             (-.084+d,.189+d*.54,.106),(-.097+d*.64,.170+d*.60,.091),
             (-.101+d*.61,.148+d*.73,.077)]
        fir('Șuviță de la cărare',p,[.001,.0056,.008,.006,.00055],
            (umbra,castaniu,spic)[j],10,.47)
    for j in range(6):
        x = -.054+j*.020
        k = abs(x)
        p = [(x-.012,.096,-.137+k*.39),(x-.008,.070,-.138+k*.45),
             (x-.002,.054,-.129+k*.39),(x+.004,.042+k*.19,-.115+k*.33)]
        fir('Ceafă tunsă',p,[.0023,.0065,.0078,.0006], [castaniu,castaniu,umbra][j%3],10,.39)


def bor():
    n = 96
    rows = ( (.103,.099,.240),(.127,.131,.239),(.169,.173,.238),(.206,.207,.240),
             (.222,.222,.239),(.228,.232,.235),(.233,.238,.224),(.231,.236,.213),
             (.222,.229,.201),(.211,.216,.200),(.155,.155,.203),(.098,.097,.205) )
    r = []
    for rx, rz, y in rows:
        sect = []
        for i in range(n):
            a = tau*i/n
            w = ((rz-.098)/.140)**2
            ridica = .008*cos(a*3+.4)+.007*sin(a+.88)-.008*max(0,cos(a-.25))**6
            # Suprafața trece peste borul canonic; marginea e întoarsă, nu doar lărgită.
            sect.append((rx*sin(a)-w*.004, y+w*ridica, rz*cos(a)+w*.002))
        r.append(sect)
    for i in range(len(r)):
        k = (i+1)%len(r)
        forma('Bor întors din fetru',r[i]+r[k],[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)],
              fetru_tiv if 5<=i<=8 else fetru)


def buzunar(regional=False):
    fata = pigment('Piele de drum, estompată', '60534f', .88) if regional else piele
    petec = pigment('Petec estompat', '766861', .93) if regional else piele_moale
    rows = [ [(-.101,-.237,.194),(-.069,-.242,.209),(-.034,-.243,.221),(.004,-.234,.216)],
             [(-.111,-.221,.184),(-.071,-.220,.207),(-.032,-.221,.225),(.013,-.220,.217)],
             [(-.112,-.167,.180),(-.073,-.170,.207),(-.030,-.169,.230),(.017,-.167,.220)],
             [(-.113,-.119,.174),(-.075,-.127,.211),(-.030,-.124,.235),(.016,-.113,.223)],
             [(-.111,-.109,.173),(-.075,-.117,.210),(-.031,-.114,.234),(.014,-.104,.222)] ]
    # Marginile coboară pe șorț, dar mijlocul gurii rămâne desprins de pielea de dedesubt.
    fasie('Burduful buzunarului', rows, fata, (0,0,-.0048))
    tiv('Gură legată',rows[-1],.0035,cant)
    contur = [row[0] for row in reversed(rows)] + rows[0][1:] + [row[-1] for row in rows[1:]]
    tiv('Cant la buzunar',contur,.0027,cant)
    cusatura('Puncte de șa',[(x,y,z+.004) for x,y,z in contur],.010,.00135,cus)
    patch = [[(-.108,-.231,.194),(-.081,-.231,.205),(-.065,-.223,.213)],
             [(-.113,-.212,.189),(-.085,-.209,.207),(-.061,-.205,.219)],
             [(-.108,-.193,.197),(-.080,-.188,.211),(-.066,-.186,.218)]]
    fasie('Petec întors la colțul tras',patch,petec,(0,0,-.013))
    p = patch[0]+[patch[1][-1]]+patch[2][::-1]+[patch[1][0],patch[0][0]]
    cusatura('Puncte piezișe la petec',[(x,y,z+.0017) for x,y,z in p],.008,.0012,cus)
    # Dosul buzunarului continuă în tivul canonic. Piciorușe mici, plate, la capete.
    for a,b in [(rows[-1][0], rows[-2][0]),(rows[-1][-1], rows[-2][-1])]:
        tiv('Capăt întărit',[(a[0],a[1]+.002,a[2]),b, (b[0]+.006,b[1]-.010,b[2]+.004)],.0030,siret)
    # Fâșia etalon e piele brută îndoită, nu plăcuța cu desenul din Câmpie.
    etalon = pigment('Fâșie etalon din piele crudă', 'ad8160', .88)
    fasie('Măsura de palmă prinsă în buzunar', [
        [(-.075,-.135,.190),(-.056,-.135,.203),(-.038,-.131,.209)],
        [(-.080,-.119,.195),(-.063,-.118,.209),(-.039,-.111,.222)],
        [(-.085,-.103,.206),(-.065,-.100,.221),(-.044,-.094,.233)],
        [(-.087,-.085,.211),(-.070,-.081,.218),(-.049,-.077,.227)],
        [(-.084,-.077,.207),(-.072,-.072,.215),(-.055,-.072,.224)]
    ],etalon,(0,0,-.0048))
    fir('Cuta măsurii vechi', [(-.086,-.094,.216),(-.068,-.090,.224),(-.046,-.085,.233)],
        [.0009,.0019,.0007],cant,7,.6)
    if regional: return
    # Suprapunerea de lângă subraț: nicio închidere nouă pe mijlocul pieptului.
    linie = [(-.122,.346,.107),(-.119,.311,.109),(-.115,.273,.107),
             (-.115,.232,.101),(-.121,.193,.090),(-.133,.153,.067)]
    fir('Cantul petrecut al pieptarului',linie,[.002,.007,.009,.009,.008,.002], cant,10,.48)
    for i,(x,y,z) in enumerate(linie[1:-1]):
        p = [(x-.011, y-.007, z-.004), (x-.004,y-.003,z+.007),
             (x+.005,y+.003,z+.009), (x+.013,y+.006,z+.008)]
        fir('Legături joase sub braț',p,[.0018,.0028,.0026,.0014],siret,8,.8)


def guler():
    lana = pigment('Lână cenușie nedecolorată', '55535a', .98)
    dos = pigment('Dos de lână îndoit', '46444b', .98)
    fir_lana = pigment('Fir gros de lână', '817b75', .98)
    os = pigment('Bumb din os închis', '8a7662', .67)
    # Guler de drum scund, întins sub bărbie; capetele se pierd lângă bretele.
    rows = [[(-.109,.554,.061),(-.079,.563,.078),(-.042,.565,.095),
             (0,.560,.104),(.039,.562,.099),(.075,.565,.079),(.105,.554,.064)],
            [(-.127,.536,.053),(-.088,.537,.090),(-.047,.541,.108),
             (0,.535,.118),(.042,.539,.111),(.081,.540,.091),(.122,.535,.059)],
            [(-.122,.527,.064),(-.087,.519,.096),(-.048,.512,.119),
             (0,.509,.129),(.041,.514,.120),(.079,.520,.100),(.120,.527,.067)]]
    fasie('Guler de drum',rows,lana,(0,0,-.013))
    tiv('Îndoitură de lână',rows[0],.0032,dos)
    # Petrecere asimetrică; poala mică intră peste pieptar fără a atinge umărul.
    petrecere = [[(-.015,.554,.115),(.015,.558,.113),(.047,.551,.108)],
                 [(-.018,.531,.126),(.016,.527,.129),(.051,.536,.117)],
                 [(-.007,.507,.132),(.026,.504,.131),(.050,.518,.126)]]
    fasie('Capăt petrecut de lână',petrecere,lana,(0,0,-.012))
    tiv('Tiv întors',petrecere[-1],.0023,dos)
    # Bumb orizontal și bridă scurtă: nu sunt podoabă de rang.
    fir('Bumb de os', [(-.044,.530,.117),(-.041,.530,.124),(-.027,.531,.132),
        (-.014,.531,.134),(-.012,.531,.131)], [.0008,.0030,.0039,.0028,.0008],os,10)
    loop=[(.023,.531,.128),(.006,.536,.135),(-.020,.536,.137),(-.027,.531,.137),
          (-.021,.527,.138),(.003,.526,.140),(.023,.530,.130)]
    tiv('Bridă de lână',loop,.0018,fir_lana)


def exporta(nume):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for name, parts in piese.items():
        v = []
        f = []
        mi = []
        materials = list(dict.fromkeys(m for _,_,m in parts))
        for points,faces,m in parts:
            idx=materials.index(m)
            f.extend(tuple(len(v)+k for k in face) for face in faces)
            mi.extend([idx]*len(faces))
            v.extend((x,-z,y) for x,y,z in points)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(v,[],f)
        for m in materials: mesh.materials.append(m)
        for poly,i in zip(mesh.polygons,mi):
            poly.material_index = i
            poly.use_smooth = name != 'Burduful buzunarului'
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.000035)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        assert len(mesh.polygons)>0 and mesh.validate() is False, name
        obj = bpy.data.objects.new(name,mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(HERE/(nume+'.glb')),export_format='GLB', export_yup=True,
                              use_selection=True, export_animations=False)
    piese.clear()


if __name__ == '__main__':
    tample(); exporta('tample')
    tample(); bor(); exporta('palarie')
    buzunar(); exporta('sort')
    buzunar(regional=True); guler(); exporta('guler')
