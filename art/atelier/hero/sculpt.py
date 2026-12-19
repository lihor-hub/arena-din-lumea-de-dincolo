"""Original sculpt in Godot-local metres; +X is forward, +Y up."""

from math import asin, atan2, copysign, cos, exp, pi, sin, sqrt, tau

from mathutils import Vector


# Cross sections give the front and back depths and the cheek-to-cheek radius.
PROFILE = [
    (-.237, .047, -.120, .066), (-.215, .102, -.146, .085),
    (-.181, .148, -.162, .111), (-.147, .157, -.169, .131),
    (-.113, .161, -.175, .137), (-.084, .154, -.180, .142),
    (-.049, .156, -.180, .150), (-.018, .147, -.177, .156),
    (.016, .145, -.174, .150), (.047, .153, -.173, .148),
    (.078, .166, -.169, .146), (.122, .151, -.159, .139),
    (.166, .118, -.134, .116), (.214, .059, -.098, .066),
]
NOSE = [(-.073, 0), (-.060, .003), (-.048, .027), (-.035, .063),
        (-.022, .072), (-.003, .064), (.019, .042), (.042, .019),
        (.062, .008), (.089, 0)]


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
    return -.105 + .008*(abs(z)/.073)**1.6 - .0027*gaussian(z, 0, .011) + .002*z/.073


def face_depth(y, z, depth):
    u = abs(z)
    nose, = interpolate(NOSE, y)
    return (depth
            + nose * gaussian(z, -.002 + .002*gaussian(y,.04,.03), .023 + .006*gaussian(y,-.029,.025))
            + .025*gaussian(u,.026,.014)*gaussian(y,-.044,.013)  # Ala around the naris.
            - .011*gaussian(u,.028,.010)*gaussian(y,-.054,.007)
            + .030*gaussian(u,.103,.041)*gaussian(y,-.033,.035)  # Zygomatic plane.
            - .022*gaussian(u,.085,.050)*gaussian(y,.021,.029)
            + .020*gaussian(u,.073,.051)*gaussian(y,.059,.022)
            - .015*gaussian(u,.126,.024)*gaussian(y,-.091,.028)
            + .012*gaussian(u,.108,.031)*gaussian(y,-.144,.032)  # Masseter into the jaw angle.
            + .018*gaussian(z,0,.081)*gaussian(y,-.098,.041)
            + .006*gaussian(u,.009,.006)*gaussian(y,-.072,.013)
            - .006*gaussian(z,0,.042)*gaussian(y,-.140,.009)
            + .015*gaussian(z,0,.053)*gaussian(y,-.166,.021))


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
    nose = gaussian(z, 0, .034)*gaussian(y, -.031, .032)
    return (.94+.04*nose+.04*warm-.06*eyes+noise,
            .95-.12*warm-.13*eyes-.02*nose+noise,
            .93-.07*warm-.08*eyes+.045*nose+noise)


def mix(a, b, t):
    return tuple(x+(y-x)*t for x,y in zip(a,b,strict=True))


def put(m, channel, i, p):
    m.targets.setdefault(channel, {})[i] = p


def join(m, a, b, color):
    for i in range(len(a)):
        j = (i+1) % len(a)
        m.surface((a[i], a[j], b[j], b[i]), color)


def brow(p):
    x,y,z = p
    strength = gaussian(abs(z),.073,.056)*gaussian(y,.068,.025)
    return (x+.002*strength, y+strength*(.003-.013*gaussian(abs(z),.048,.035)), z)


def skull(m):
    n = 72
    levels = sorted({-.237+.451*i/44 for i in range(45)} | {-.029,.068,-.151,-.070})
    eye = levels.index(-.029), levels.index(.068)
    lip = levels.index(-.151), levels.index(-.070)
    # Use signed column coordinates so the mouth opening spans the sagittal seam.
    windows = [(eye[0], eye[1], a, b, eye_socket) for a,b in [(3,12),(-12,-3)]]
    windows.append((*lip,-8,8,mouth))
    grid = {}
    for j,y in enumerate(levels):
        for i in range(-n//2,n//2):
            if any(lo < j < hi and a < i < b for lo,hi,a,b,_ in windows):
                continue
            p = skin_at(y,tau*i/n)
            idx = grid[j,i] = m.vertex(p,complexion(p))
            if p[0] > .070 and .035 < y < .115:
                put(m,'SetBrow',idx,brow(p))
    for j in range(len(levels)-1):
        for i in range(-n//2,n//2):
            if any(lo <= j < hi and a <= i < b for lo,hi,a,b,_ in windows):
                continue
            k = i+1 if i+1 < n//2 else -n//2
            m.surface((grid[j,i],grid[j+1,i],grid[j+1,k],grid[j,k]),'skin')
    m.surface([grid[0,i] for i in reversed(range(-n//2,n//2))],'skin')
    m.surface([grid[len(levels)-1,i] for i in range(-n//2,n//2)],'skin')
    for lo,hi,a,b,patch in windows:
        loop = ([(lo,i) for i in range(a,b)] + [(j,b) for j in range(lo,hi)]
                + [(hi,i) for i in range(b,a,-1)] + [(j,a) for j in range(hi,lo,-1)])
        patch(m,[grid[key] for key in loop])


def eye_socket(m, outer):
    points = [m.vertices[i] for i in outer]
    side = 1 if points[0][2] > 0 else -1
    cx,cy,cz,r = .106,.019,.081*side,.043
    angles = [atan2((y-cy)/.045,(z-cz)/.040) for _,y,z in points]

    def dome(y,z):
        return cx+sqrt(max(.000025,r*r-(y-cy)**2-(z-cz)**2))

    prev = outer
    for t, rise, close in [(.29,.0006,.17),(.57,.0028,.39),(.79,.0025,.65),(.92,.0018,.89),(1,.0000,1)]:
        loop = []
        for p,angle in zip(points,angles,strict=True):
            u,v = cos(angle),sin(angle)
            z = cz+.037*u
            tilt = .005*u*side
            aperture = (.0128 if v > 0 else .0089)*v*(.84+.16*abs(v))
            y = cy+tilt+aperture+.0008*side*max(0,v)
            rx,ry,rz = mix(p,(dome(y,z)+.0016,y,z),t)
            x = max(rx+rise,dome(ry,rz)+.0015+rise)
            point = (x,ry,rz)
            color = complexion(point)
            if t >= .92:
                shade = .67 if v > 0 else .86
                color = mix(color,(color[0]*shade,color[1]*shade*.84,color[2]*shade*.85), abs(v)*.75+.19)
            i = m.vertex(point,color)
            loop.append(i)
            # Upper lid crosses the iris; the lower travels only a few millimetres.
            seam = cy+tilt-.006*abs(v)
            y1 = ry+(seam-ry)*close
            overlap = (.00045 if v<0 else -.00045)*abs(v) if t == 1 else 0
            y1 += overlap
            x1 = max(x if t<.58 else x-.005,dome(y1,rz)+(.0027 if v>0 else .0016)+rise)
            put(m,'Blink',i,(x1,y1,rz))
            if v > 0 and t <= .79:
                put(m,'SetBrow',i,brow(point))
        join(m,prev,loop,'skin')
        prev = loop

    def globe(x,y,z, spin):
        angle = .10*side+spin
        return (cx+x*cos(angle)-z*sin(angle),cy+y,cz+x*sin(angle)+z*cos(angle))

    def eye_vertex(x,y,z,tint):
        i = m.vertex(globe(x,y,z,0),tint)
        for name,spin in [('Glance',.205),('GlanceLeft',-.205)]:
            put(m,name,i,globe(x,y,z,spin))
        return i

    eye = None
    cuts = [(0,'ink'),(.103,'ink'),(.215,'iris'),(.293,'iris'),(.325,'ink'),
            (.49,'white'),(.79,'white'),(1.23,'white'),(1.69,'white'),(2.35,'white'),(pi,'white')]
    for k,(az,color) in enumerate(cuts):
        row = []
        for j in range(24):
            a = tau*j/24
            tint = (.83+.09*cos(a)**2,.78+.07*cos(a)**2,.74+.06*cos(a)**2) if color == 'white' else (1,1,1)
            if color == 'iris':
                gold = .68+.26*sin(9*a+.4*k)**2+.08*cos(a-1.6)
                tint = (gold+.08,gold,gold*.85)
            row.append(eye_vertex(r*cos(az),r*sin(az)*sin(a),r*sin(az)*cos(a),tint))
        if eye:
            if az == pi:
                for j in range(len(row)):
                    m.surface((eye[j],eye[(j+1)%len(row)],row[0]),color)
            elif k == 1:
                for j in range(len(row)):
                    m.surface((row[j],row[(j+1)%len(row)],eye[0]),color)
            else:
                join(m,eye,row,color)
        eye = row
    glint = []
    for j in range(8):
        a = tau*j/8
        y,z = .005+.0018*sin(a),-.004+.0014*cos(a)
        x = sqrt(r*r-y*y-z*z)+.00085
        glint.append(eye_vertex(x,y,z,(.95,.91,.86)))
    m.surface(glint,'spark')


def mouth(m, outer):
    points = [m.vertices[i] for i in outer]
    angles = [atan2((y+.105)/.037,z/.080) for _,y,z in points]
    previous = outer
    # The vermilion and inner rim are rows of the facial mesh, not floating stickers.
    for t, bulge, part in [(.43,.000,'skin'),(.70,.003,'skin'),(.92,.008,'skin'),
                            (1,.005,'skin'),(.90,-.009,'shadow'),(.71,-.042,'ink')]:
        row = []
        inner = bulge < 0
        for point,a in zip(points,angles,strict=True):
            u,v = cos(a),sin(a)
            z = .065*u
            seam = mouth_height(z)
            gap = (.0015 if v>0 else .0020)*v
            anchor = (front_at(seam,z)[0],seam+gap,z)
            x,y,z = mix(point,anchor,t) if not inner else (anchor[0],seam+gap*(2 if part=='ink' else 1.5),z*t)
            strength = abs(v)**.70
            if t >= .70 and not inner:
                y += (.0044*gaussian(abs(z),.018,.021)*ramp(.69,.90,t)*(1-ramp(.92,1,t)) if v>0 else 0)
            x += bulge*(.42+.58*strength)
            p = (x,y,z)
            shade = (.79,.53,.52) if v>0 else (.94,.65,.66)
            amount = (.26 if t == .70 else .83 if t >= .92 else 0)*(.59+.41*strength)
            i = m.vertex(p,mix(complexion(p),shade,amount))
            row.append(i)
            if t >= .70 or inner:
                jaw = (.029 if v<0 else -.0025)*max(.09,strength)**.68
                if inner and part == 'ink':
                    jaw = .038 if v<0 else -.008
                put(m,'JawOpen',i,(x-.24*max(0,jaw),y-jaw,z))
                put(m,'LipRound',i,(x+.011*(.40+.6*strength),y+(.0045 if v>0 else -.005)*strength,z*.67))
                if t >= .92 or inner:
                    put(m,'LipSeal',i,(x+.003*strength,y-gap*(.97 if not inner else 1.3),z))
            else:
                put(m,'JawOpen',i,(x-.004*max(0,-v),y-.012*max(0,-v),z))
        join(m,previous,row,part)
        previous = row
    m.surface(previous,'ink')
    # Upper dental arc is inset inside the cavity and follows the skull, not the jaw.
    rows = []
    for i in range(16):
        z = (i/15-.5)*.084
        y = mouth_height(z)
        x = front_at(y,z)[0]-.009
        join_depth = .0013 if i%3 == 0 else 0
        tint = (.52,.46,.39) if i%3 == 0 else (.73,.66,.55)
        rows.append([m.vertex((x-.001,y+.004,z),tint),
                     m.vertex((x-join_depth,y-.007+.004*(z/.042)**2+join_depth,z),tint)])
    for a,b in zip(rows,rows[1:]):
        m.surface((a[0],a[1],b[1],b[0]),'white')


def details(m):
    for side in (-1,1):
        last = None
        for i in range(25):
            t = i/24
            z = side*(.035+.098*t)
            y = .066+.008*sin(pi*t)-.010*t+side*.0025*(1-t)
            width = .00055+.0058*sin(pi*t)**.70*(.94+.06*sin(i*1.6))
            row = []
            for k in (-1,0,1):
                x,yy,zz = front_at(y+k*width,z)
                p = (x+(.0027 if k==0 else .0008),yy,zz)
                shade = .78+.22*cos(i*.7+k*1.8)**2
                j = m.vertex(p,(shade,shade,shade*.94))
                put(m,'SetBrow',j,brow(p))
                row.append(j)
            if last:
                for k in range(2):
                    m.surface((last[k],last[k+1],row[k+1],row[k]),'hair')
            last = row
        # Naris is inset beneath the alar bulge; sample the surface along its fold.
        for k,r,mat in [(0,1.24,'shadow'),(1,1,'ink')]:
            row = []
            for j in range(12):
                a = tau*j/12
                y,z = -.054+r*(.0032*sin(a)+.0015*cos(a)),side*(.027+.0067*r*cos(a))
                x = front_at(y,z)[0]+.0014+.0006*k
                row.append(m.vertex((x,y,z),(.68,.56,.52)))
            center = m.vertex((front_at(-.054,side*.028)[0]+.0024+.0007*k,-.054,side*.028))
            for j in range(len(row)):
                m.surface((row[j],row[(j+1)%len(row)],center),mat)

        loops = []
        for s,z in [(1,.137),(1,.158),(.83,.170),(.69,.171),(.62,.158),(.36,.153),(.11,.155)]:
            row = []
            for j in range(24):
                a = tau*j/24
                y = .002+.055*s*sin(a)
                x = -.051+.028*s*cos(a)-.17*y
                zz = side*(z+.004*sin(a))
                tide = 1-.22*gaussian(s,.61,.20)
                row.append(m.vertex((x,y,zz),(tide,tide*.88,tide*.87)))
            loops.append(row)
        for a,b in zip(loops,loops[1:]):
            join(m,a,b,'skin')
        m.surface(loops[-1],'shadow')


def scalp(m, style):
    n = 66
    rows = []
    for k in range(15):
        t = k/14
        row = []
        for i in range(n):
            a = tau*(i/n-.50)
            hairline = (.146-.145*ramp(.69,1.32,abs(a))+.027*gaussian(abs(a),1.68,.37)
                        -.133*ramp(1.62,2.50,abs(a)))
            if style == 'cropped':
                hairline += .037*ramp(.6,2.3,abs(a))
            if style == 'tied':
                hairline += .024*ramp(.6,2.5,abs(a))+.011*sin(2*a)
            y = .214+(hairline-.214)*t
            phi = a+(.24 if style=='cropped' else .50)*sin(pi*t)**1.11
            x,_,z = skin_at(y,phi)
            ridge = .5+.5*cos(a*15+t*4+1.1*sin(3*a))
            grain = .5+.5*sin(a*79+t*7+.63*cos(a*9))
            vol = (.010 if style=='cropped' else .019)*sin(pi*t)**.75*(.57+.43*ridge**2)
            vol += (.006 if style=='cropped' else .012)*(1-t)**.4-.002*t
            tint = .60+.25*ridge+.12*grain
            row.append(m.vertex((x+vol*cos(phi),y+.017*(1-t),z+vol*sin(phi)),(tint,tint,tint*.94)))
        rows.append(row)
    m.surface(rows[0],'hair')
    for a,b in zip(rows,rows[1:]):
        for i in range(n):
            j = (i+1)%n
            m.surface((a[i],a[j],b[j],b[i]),'hair')

    if style=='cropped':
        return
    if style=='tied':
        m.revolve([(-.226,-.093,.027,.027),(-.230,-.063,.050,.044),
                   (-.225,-.033,.056,.052),(-.212,-.002,.048,.045),
                   (-.200,.023,.023,.033)],'hair',16)
        for j in range(5):
            z = (j-2)*.014
            lock(m,[(-.211,.018,z),(-.265,-.025,z*1.25),(-.262,-.082,z),(-.233,-.102,z*.75)],
                 .012,.012,j,Vector((-1,0,0)))
        return
    # Free locks overlap at the nape, but share the same root flow as the scalp cap.
    for j in range(18):
        a = 1.25+(tau-2.50)*(j+.5)/18
        nape = ramp(1.65,2.85,min(a,tau-a))
        y = -.010-.123*nape
        points = []
        for k,(angle,yy,out) in enumerate([(a-.13,y+.104,.012),(a-.052,y+.068,.024),
                                           (a+.030,y+.030,.029),(a+.072,y-.012,.020),
                                           (a+.095,y-.035-.012*cos(j*2.7),.010)]):
            x,_,z = skin_at(yy,angle)
            points.append((x+cos(angle)*out,yy,z+sin(angle)*out))
        lock(m,points,.024-.007*(abs(cos(a))),.012,j,Vector((cos(a),0,sin(a))))
    for j in range(5):
        z = -.047+.023*j
        lock(m,[(.083,.197,z-.035),(.125,.169,z-.010),(.148,.147,z+.017),(.151,.123+.004*j,z+.039)],
             .018,.006,j,Vector((1,0,0)))


def lock(m, points, width, tall, seed, normal):
    points = list(map(Vector,points))
    rows = []
    for k,p in enumerate(points):
        t = k/(len(points)-1)
        axis = (points[min(k+1,len(points)-1)]-points[max(0,k-1)]).normalized()
        across = axis.cross(normal).normalized()
        depth = across.cross(axis).normalized()
        size = .05+.95*sin(pi*(.17+.83*t))**.81
        row = []
        for j in range(8):
            a = tau*j/8
            q = p+across*(width*size*cos(a))+depth*(tall*size*sin(a))
            tint = .71+.24*sin(a+.7)**2+.05*cos(seed*2.6+t*3)
            row.append(m.vertex(tuple(q),(tint,tint,tint*.95)))
        rows.append(row)
    for a,b in zip(rows,rows[1:]):
        join(m,a,b,'lock' if seed%7==3 else 'hair')
    m.surface(rows[0],'hair')
    m.surface(rows[-1],'hair')


def beard(m, style):
    n = 57 if style!='goatee' else 27
    rows = []
    full = style == 'full'
    span = 1.72 if style!='goatee' else .69
    for k in range(11):
        t = k/10
        row = []
        for i in range(n):
            a = span*(2*i/(n-1)-1)
            u = abs(a)
            high = -.139+.121*ramp(.55,1.69,u)+.0021*sin(a*36)
            low = -.221+.085*ramp(.58,1.72,u)
            y = high+(low-high)*t
            shift = (.030 if full else .006)*ramp(.3,1,t)*gaussian(a,0,.79)
            x,_,z = skin_at(y,a)
            ridge = .55+.45*cos(a*28+t*3+.6*cos(a*6))**2
            edge = sin(pi*t)**.62*(.60+.40*ramp(0,.15,1-u/span))
            volume = -.0016+(.027 if full else .013)*edge*ridge
            grain = .54+.39*ridge+.07*sin(a*140+t*6)
            row.append(m.vertex((x+cos(a)*volume,y-shift,z+sin(a)*volume),(grain,grain*.95,grain*.89)))
        rows.append(row)
    for k,(a,b) in enumerate(zip(rows,rows[1:])):
        for i in range(n-1):
            m.surface((a[i],a[i+1],b[i+1],b[i]),'lock' if 1<k<8 and (i+5)%13==0 else 'hair')

    for side in (-1,1):
        # Fan the moustache down around each lip corner. Roots and pointed ends
        # sink into the philtrum/cheek rather than ending on an exposed plane.
        rows = []
        for j in range(17):
            t = j/16
            center = -.077+.007*t-.037*t**2+.0013*side
            z = side*(.003+(.094 if full else .087)*t)
            width = .001+.008*(.52+.48*sin(pi*t))*sin(pi*t)**.44
            row = []
            for i in range(9):
                s = 2*i/8-1
                y = center+width*s
                envelope = sin(pi*t)**.62
                depth = envelope*((.012 if full else .010)*(1-s*s)+.0025)-.001
                grain = .73+.24*cos(i*2.7+t*4)**2
                p = (front_at(y,z)[0]+depth,y,z)
                index = m.vertex(p,(grain,grain,grain*.95))
                put(m,'LipRound',index,(p[0]+.006*envelope,y+.002*envelope,z*(1-.14*envelope)))
                row.append(index)
            rows.append(row)
        for a,b in zip(rows,rows[1:]):
            for i in range(len(a)-1):
                m.surface((a[i],a[i+1],b[i+1],b[i]),'hair' if i!=5 else 'lock')


def cap(m):
    n = 42
    for profile, color in [
        ([(-.020,.117,.180,.165),(-.029,.146,.200,.188),(-.038,.174,.198,.185),
          (-.052,.216,.188,.169),(-.063,.247,.165,.135),(-.080,.258,.107,.101),(-.088,.258,.042,.044)],'fur'),
        ([(-.022,.114,.188,.178),(-.025,.124,.198,.188),(-.028,.138,.202,.191),
          (-.032,.148,.202,.189)],'red')]:
        rows = []
        for k,(x,y,rx,rz) in enumerate(profile):
            row = []
            for i in range(n):
                a = tau*i/n
                grain = .87+.10*sin(a*13+k*1.3)**2
                pleat = (.002+.0009*sin(a*6+k))*sin(a*14+k) if color=='fur' else .0007*cos(a*8+k)
                p = (x+(rx+pleat)*cos(a),y-.016*sin(a)+.004*cos(a*2),(rz+pleat)*sin(a))
                row.append(m.vertex(p,(grain,grain,grain)))
            rows.append(row)
        for a,b in zip(rows,rows[1:]):
            join(m,a,b,color)
        m.surface(rows[0],color)
        m.surface(rows[-1],color)
    for j in range(n):
        a = tau*j/n
        pts = []
        for da,dy in [(-.042,0),(0,.006),(.042,0),(0,-.006)]:
            p = a+da
            pts.append(m.vertex((-.028+.203*cos(p),.135-.016*sin(p)+.004*cos(p*2)+dy,.192*sin(p))))
        m.surface(pts,'gold')
    feather = [(-.057,.124,.188),(-.103,.164,.189),(-.155,.205,.180),
               (-.232,.244,.157),(-.303,.282,.137),(-.269,.248,.168),(-.223,.207,.185),
               (-.234,.197,.173),(-.172,.169,.190),(-.115,.142,.199)]
    m.relief(feather,(-.185,.201,.195),'plume',highlights={2:'ivory',3:'gold',5:'ivory',8:'gold'})
    m.sweep([(p,.0023,.0015) for p in [(-.065,.128,.194),(-.140,.166,.201),
             (-.186,.202,.199),(-.248,.242,.171),(-.303,.282,.137)]],'ivory',5)


def deforms(m, start, end):
    for i in range(start,end):
        x,y,z = m.vertices[i]
        lower = ramp(-.078,-.162,y)*ramp(-.102,.089,x)
        weight = lower*(1-.46*ramp(.067,.141,abs(z)))
        if weight and i not in m.targets.get('JawOpen',{}):
            put(m,'JawOpen',i,(x-.008*weight,y-.027*weight,z))
        # Both face presets converge on the same orbit and neck attachment.
        neck = ramp(-.239,-.198,y)
        jaw = gaussian(y,-.154,.066)*ramp(-.132,.127,x)*neck
        cheeks = gaussian(y,-.065,.026)*gaussian(abs(z),.120,.031)*ramp(.005,.135,x)
        chin = gaussian(z,0,.052)*gaussian(y,-.172,.037)*ramp(.062,.134,x)
        put(m,'ChipLat',i,(x+.010*chin+.004*cheeks,y+.014*jaw,z*(1+.25*jaw+.090*cheeks)))
        put(m,'ChipAscutit',i,(x+.013*chin-.005*cheeks,y-.018*jaw-.005*chin,z*(1-.21*jaw-.055*cheeks)))


def hide(m, channel, start):
    # Pull default pieces behind the closed cranium, preserving the original
    # single-mesh/material-slot contract of the head export.
    for i in range(start,len(m.vertices)):
        x,y,z = m.vertices[i]
        put(m,channel,i,(x*.085,.121+(y-.121)*.095,z*.085))


def voinic(mesh):
    m = mesh()
    for channel in ['Blink','Glance','SetBrow','GlanceLeft','JawOpen','LipRound','LipSeal',
                    'ChipLat','ChipAscutit','CapOff','HairOff','BeardOff']:
        m.targets[channel] = {}
    skull(m)
    details(m)
    deforms(m,0,len(m.vertices))
    start = len(m.vertices)
    scalp(m,'locks')
    hide(m,'HairOff',start)
    start = len(m.vertices)
    beard(m,'short')
    deforms(m,start,len(m.vertices))
    hide(m,'BeardOff',start)
    start = len(m.vertices)
    cap(m)
    hide(m,'CapOff',start)
    assert all(m.targets.values())
    return m


def alternatives(mesh):
    parts = {}
    for name,style,make in [('HairCropped','cropped',scalp),('HairTied','tied',scalp),
                           ('BeardFull','full',beard),('BeardGoatee','goatee',beard)]:
        m = parts[name] = mesh()
        make(m,style)
        if make is beard:
            deforms(m,0,len(m.vertices))
    return parts
