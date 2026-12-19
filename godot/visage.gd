extends RefCounted

# Width, length, jaw, cheekbones, nose, age, brow angle, hair sweep.
const SHAPES := {
	'hamlet':[.99,.96,.93,.91,.93,.13,.06,.12], 'market':[1.07,.97,1.02,1.06,1.04,.22,-.06,-.12],
	'bailey':[1.09,1.03,1.10,1.06,1.13,.34,-.16,.22], 'toader':[.98,1.09,.92,1.30,1.25,1.0,-.12,.1],
	'forge':[1.15,1.01,1.20,1.14,1.16,.66,-.20,-.26], 'luca':[.95,.99,.92,1.00,.91,.12,.02,.34],
	'manor':[.95,1.09,.94,1.11,1.20,.50,-.22,.04], 'fort':[1.08,1.04,1.12,1.13,1.11,.64,-.21,.17],
	'ilinca':[.97,1.02,.86,1.18,.82,.02,.035,-.37], 'villager':[1.01,1.02,1.01,.92,1.06,.42,-.09,.18],
	'ionut':[1.00,.96,.90,.81,.81,.02,.08,.19], 'costea':[.93,1.11,.94,1.26,1.23,.57,-.25,-.16],
	'scribe':[.91,1.05,.89,1.05,.99,.06,-.04,.57], 'steward':[.99,1.10,1.03,1.10,1.26,.78,-.13,.21],
	'child':[1.11,.96,.88,.73,.68,0.0,.07,-.25], 'mill':[1.06,1.00,.99,1.06,1.00,.51,.10,-.14],
	'spring':[.94,1.10,.90,1.18,1.29,.87,-.14,.11], 'shrine':[.95,1.02,.93,1.08,.87,.10,.08,.27],
	'watch':[1.08,1.04,1.14,1.13,1.05,.46,-.20,-.20],
	'sheep':[1.04,1.00,1.03,1.32,1.08,.67,.07,.07],
	'hermit':[.93,1.12,.91,1.28,1.35,1.0,-.10,.09],
	'abbey':[.97,1.06,.94,1.01,1.04,.92,.035,.01],
	'bells_sanziana':[1.06,.97,.88,.84,.76,.02,.15,.24],
	'bells_fartat':[1.08,1.02,1.10,1.02,1.17,.82,.08,.20],
	'bells_nefartat':[.93,1.09,.92,1.23,1.22,.55,-.24,-.26],
	'bells_zmeu':[1.13,1.12,1.21,1.22,1.27,1.0,-.28,.17],
}
# Local cheek pigment and mottling; the shared skin palette still supplies the ground color.
const COMPLEXION := {
	'toader':['a9704f',.28,.13], 'forge':['9d4639',.42,.09], 'mill':['b75c50',.37,.11],
	'ilinca':['cb8370',.26,.025], 'scribe':['b8785d',.19,.21],
	'steward':['995b57',.27,.065], 'spring':['9a6955',.29,.12], 'child':['d98d73',.25,.04],
	'sheep':['a44d43',.49,.23], 'hermit':['8f6550',.32,.15], 'abbey':['a8696d',.29,.09],
}
# Follow the skull from a chin point through the jaw, temples and dome.
const PROFILE := [
	[-.050,.002,.023],[-.038,.052,.082],[-.019,.077,.101],[.012,.094,.108],
	[.054,.105,.106],[.100,.118,.106],[.144,.119,.110],[.190,.112,.115],
	[.221,.104,.111],[.249,.080,.083],[.267,.046,.048],[.275,.001,.006],
]
static var _material: StandardMaterial3D
static var _kits: Dictionary = {}

var width: float
var length: float
var jaw: float
var cheek: float
var nose: float
var age: float
var tilt: float
var sweep: float
var eye_x: float
var eye_y: float
var skin: Color
var cheek_tint: Color
var cheek_strength: float
var freckles: float
var hair: Color
var iris: Color
var lip: Color
var id: String
var costume: Dictionary
var parts := {}

static func build(head: Node3D, role: String, look: Dictionary) -> Dictionary:
	# Skin, iris, and hair are vertex colors. Two appearances of the same
	# returning character can share proportions and still need different meshes.
	var woven: bool = look.hat in ['marama','kerchief','veil','woolhood']
	var key := str([role,look.skin,look.hair,look.beard,look.get('iris'),look.get('lip'),
		look.hat,look.hat_color if woven else '',look.get('braid',false)])
	if not _kits.has(key):
		var sculpt := new()
		sculpt._create(role,look)
		_kits[key] = sculpt.parts
	var kit: Dictionary = _kits[key]
	var face := _mesh(head,kit['head'])
	face.name = 'SculptedHead'
	_mesh(head,kit['hair'])
	_mesh(head,kit['ears'])
	_mesh(head,kit['details'])
	var lids_mesh := _mesh(head,kit['lids'])
	lids_mesh.name = 'Eyelids'
	var lids: Array[Node3D] = []
	var pupils: Array[Node3D] = []
	var brows: Array[MeshInstance3D] = []
	for i in 2:
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = kit['eye_%d' % i]
		_mesh(eye,kit['white_%d' % i])
		var pupil := Node3D.new()
		eye.add_child(pupil)
		_mesh(pupil,kit['iris_%d' % i])
		lids.append(eye)
		pupils.append(pupil)
		var brow := _mesh(head,kit['brow_%d' % i])
		brow.position = kit['brow_at_%d' % i]
		brows.append(brow)
	var mouth := Node3D.new()
	head.add_child(mouth)
	mouth.position = kit['mouth_at']
	var opening := _mesh(mouth,kit['opening'])
	opening.scale = Vector3(.049,.008,1)
	_mesh(mouth,kit['top_lip'])
	var lower := _mesh(mouth,kit['lower_lip'])
	lower.scale = Vector3(.043,.008,1)
	var teeth := _mesh(mouth,kit['teeth'])
	teeth.hide()
	var beard: MeshInstance3D = null
	if kit.has('beard'): beard = _mesh(head,kit.beard)
	return {'face':face,'lids':lids_mesh,'eyes':lids,'pupils':pupils,'brows':brows,'mouth':mouth,'opening':opening,
		'lower_lip':lower,'teeth':teeth,'beard':beard,'brow_y':(kit['brow_at_0'] as Vector3).y}

func _create(role: String, look: Dictionary) -> void:
	id = role
	costume = look
	var spec: Array = SHAPES.get(role,SHAPES.villager)
	width = spec[0]
	length = spec[1]
	jaw = spec[2]
	cheek = spec[3]
	nose = spec[4]
	age = spec[5]
	tilt = spec[6]
	sweep = spec[7]
	eye_x = .042*width
	eye_y = .133*length
	skin = Color(look.skin)
	var complexion: Array = COMPLEXION.get(role,['ad6954',.21,.04])
	cheek_tint = Color(complexion[0])
	cheek_strength = complexion[1]
	freckles = complexion[2]
	hair = Color(look.hair)
	iris = Color(look.get('iris','67513b'))
	lip = skin.lerp(Color(look.get('lip','8f4d45')),.45)
	var s := _surface()
	_grid(s,64,42,func(u: float,v: float) -> Vector3:
		return _wrap((u-.5)*TAU,lerpf(-.050,.275,v)), _skin_color)
	parts.head = _finish(s,'Jaw',_jaw_delta)
	parts.hair = _hair_mesh()
	parts.ears = _ears()
	parts.details = _details()
	var lids := _surface()
	for i in 2: _eye(i,lids)
	parts.lids = _finish(lids,'Blink',_lid_delta)
	_mouth()
	var beard: String = look.beard
	if beard != 'none': parts.beard = _beard(beard)

func _profile(y: float) -> Vector2:
	for i in range(1,PROFILE.size()):
		if y > PROFILE[i][0]: continue
		var a: Array = PROFILE[i-1]
		var b: Array = PROFILE[i]
		var previous: Array = PROFILE[maxi(i-2,0)]
		var next: Array = PROFILE[mini(i+1,PROFILE.size()-1)]
		var t := clampf(inverse_lerp(a[0],b[0],y),0.0,1.0)
		return Vector2(cubic_interpolate(a[1],b[1],previous[1],next[1],t),
			cubic_interpolate(a[2],b[2],previous[2],next[2],t))
	return Vector2(.001,.006)

func _radius(y: float, p: Vector2) -> float:
	return p.x*width*lerpf(1.0,jaw,1.0-smoothstep(.03,.13,y))

func _wrap(a: float,y: float) -> Vector3:
	var p := _profile(y)
	var x := sin(a)*_radius(y,p)
	var out := cos(a)
	if out > 0.0: return Vector3(x,y*length,_depth(x,y,p,out))
	return Vector3(x,y*length,out*p.y*1.03)

func _front(x: float, y: float) -> float:
	var raw := y/length
	var p := _profile(raw)
	var across := clampf(x/maxf(_radius(raw,p),.001),-.999,.999)
	return _depth(x,raw,p,sqrt(1.0-across*across))

func _depth(x: float, y: float, p: Vector2, c: float) -> float:
	var xx := absf(x)
	var v := y*length
	var z := p.y*pow(c,.70)
	var orbit := _g(xx-eye_x,v-eye_y,.027,.016)
	z -= .012*orbit
	z += .010*_g(xx-eye_x,v-eye_y-.025,.039,.014)
	z += .020*cheek*_g(xx-.065*width,v-eye_y+.045,.035,.026)
	z -= .009*age*_g(xx-.083*width,v-.050*length,.027,.025)
	# Brow, bridge and alae are the same continuous surface as cheeks and skull.
	z += nose*(.030*_g(x,v-.120*length,.018,.037)+.043*_g(x,v-.091*length,.020,.013))
	z += nose*.018*_g(xx-.018*nose,v-.080*length,.011,.010)
	z -= .007*_g(x,v-.073*length,.012,.008)
	z += .011*_g(x,v-.049*length,.044,.023)+.015*_g(x,v-.005*length,.050,.020)
	return z

func _skin_color(p: Vector3,u: float,v: float) -> Color:
	var a := absf(p.x)
	var y := p.y/length
	var pigment := skin.lerp(cheek_tint,cheek_strength*_g(a-.066,y-.091,.035,.034))
	pigment = pigment.lerp(cheek_tint,cheek_strength*.62*_g(p.x,y-.087,.026,.024))
	var speckle := pow(.5+.5*sin(u*234.1+v*307.1)*cos(u*331.7-v*762.0),5.0)
	pigment = pigment.lerp(Color('86543d'),freckles*speckle*_g(a-.041,y-.094,.041,.018))
	pigment = pigment.darkened(.17*_g(a-eye_x,y-.132,.034,.018)+.09*(1.0-smoothstep(-.045,.017,y)))
	pigment = pigment.lightened(.10*_g(a-.055,y-.113,.038,.019)+.04*_g(a,y-.203,.085,.029))
	var grain := sin(u*127.0+v*87.0)*cos(v*96.0-u*38.0)
	return pigment.lerp(Color('a9654d'),.035*age*(grain+.84))*Color(1+.025*grain,1+.019*grain,1+.015*grain)

func _eye(i: int, lids: SurfaceTool) -> void:
	var side := float(i*2-1)
	var cx := side*eye_x
	var cy := eye_y
	var at := Vector3(cx,cy,_front(cx,cy)+.005)
	parts['eye_%d' % i] = at
	var sclera := _surface()
	var half := .0247*width
	var eye_tint := skin.lerp(Color('604033'),.72)
	for side_lid: int in [-1,1]:
		var radius := .0094 if side_lid>0 else .0067
		_grid(lids,24,7,func(u: float,v: float) -> Vector3:
			var k := u*2.0-1.0
			var envelope := sin(u*PI)
			var x := cx+k*half
			var y := cy+_eye_line(k,side)+side_lid*envelope*(radius+v*.011)
			return Vector3(x,y,_front(x,y)+.0006+envelope*(.0038*pow(1.0-v,2.0)+.0023*sin(v*PI))),
			func(p: Vector3,u: float,v: float) -> Color:
				var skin_tint := _skin_color(p,.5+u*.06,.51)
				var crease := .23 if side_lid>0 else .11
				return skin_tint.lerp(Color('704336'),crease*sin(u*PI)*(1.0-smoothstep(.04,.53,v))),side_lid<0)
	_grid(sclera,20,7,func(u: float,v: float) -> Vector3:
		var k := u*2.0-1.0
		var y := _eye_line(k,side)+sin(u*PI)*lerpf(-.0068,.0095,v)
		return Vector3(k*half,y,_front(cx+k*half,cy+y)-at.z+.003+.010*sin(u*PI)*sin(v*PI)),
		func(_p: Vector3,u: float,v: float) -> Color:
			var rim := smoothstep(.10,.29,minf(v,1.0-v))*smoothstep(.0,.11,minf(u,1.0-u))
			return eye_tint.lerp(Color('d6c6b3'),rim*.84))
	parts['white_%d' % i] = _finish(sclera)
	var ink := _surface()
	# Two concentric bands paint the iris and pupil onto a curved corneal cap.
	_grid(ink,22,7,func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var x := cos(a)*v*.0080
		var y := .0006+sin(a)*v*.0071
		return Vector3(x,y,_front(cx+x,cy+y)-at.z+.014-.003*v*v),
		func(_p: Vector3,u: float,v: float) -> Color:
			if v<.43: return Color('211925')
			return iris.lightened(.09*sin(u*154.0)+.08).darkened(.48*pow(v,4.0)),true)
	_grid(ink,7,3,func(u: float,v: float) -> Vector3:
		return Vector3(-.0038+cos(u*TAU)*v*.0018,.0038+sin(u*TAU)*v*.0017,.0156),
		func(_p: Vector3,_u: float,_v: float) -> Color: return Color('ffe2c4'),true)
	parts['iris_%d' % i] = _finish(ink)
	var brow := _surface()
	var by := cy+.025
	var origin := Vector3(cx,by,_front(cx,by))
	parts['brow_at_%d' % i] = origin
	_grid(brow,20,5,func(u: float,v: float) -> Vector3:
		var k := u*2.0-1.0
		var x := cx+k*.031*width
		var y := by+.006*sin(u*PI)-k*side*.003+(v-.5)*(.008+.003*age)*pow(sin(u*PI),.64)
		return Vector3(x,y,_front(x,y)+.0012+.003*sin(v*PI)*sin(u*PI))-origin,
		func(_p: Vector3,u: float,v: float) -> Color: return hair.darkened(.32).lightened(.15+.08*sin(u*109.0+v*3.0)))
	parts['brow_%d' % i] = _finish(brow)

func _eye_line(k: float, side: float) -> float:
	return k*side*(.003+tilt*.020)

func _lid_delta(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var k := clampf((p.x-side*eye_x)/(.0247*width),-1.0,1.0)
	var envelope := cos(k*PI*.5)
	if envelope < .001: return Vector3.ZERO
	# Both lid edges meet slightly below the pupil. The outer skin stays
	# anchored and the closing edge follows the front of the cornea.
	var center := eye_y+_eye_line(k,side)
	var relative := (p.y-center)/envelope
	var upper := relative > 0.0
	var edge := .0094 if upper else -.0067
	var weight := 1.0-smoothstep(0.0,.011,absf(relative-edge))
	var y := p.y+(-.0038-edge)*envelope*weight
	var z := _front(p.x,y)+.0065*envelope
	return Vector3(0,y-p.y,(z-p.z)*weight)

func _jaw_delta(p: Vector3) -> Vector3:
	# Condyle line runs through the two joints in front of the ears.
	var pivot := Vector3(0,.122*length,-.024)
	var weight := 1.0-smoothstep(-.018,.046*length,p.y)
	return (pivot+(p-pivot).rotated(Vector3.RIGHT,.16)-p)*weight

func _details() -> ArrayMesh:
	var s := _surface()
	for side: int in [-1,1]:
		var cx := .019*nose*side
		var cy := .079*length
		# Nostrils sit under the wings, with a warm alar rim instead of dots on the tip.
		_grid(s,12,5,func(u: float,v: float) -> Vector3:
			var k := u*2.0-1.0
			var x := cx+k*.008*nose
			var y := cy+k*.13*side*.008+(v-.5)*.006*sin(u*PI)
			return Vector3(x,y,_front(x,y)+.0013),
			func(_p: Vector3,u: float,v: float) -> Color:
				return skin.lerp(Color('572e2a'),.82*sin(u*PI)*sin(v*PI)))
		if age>.31:
			for j in 2:
				_grid(s,12,3,func(u: float,v: float) -> Vector3:
					var x := side*(.057+u*.039)
					var y := eye_y-.014-j*.008-u*.006+(v-.5)*.0024
					return Vector3(x,y,_front(x,y)+.0007),
					func(_p: Vector3,u: float,v: float) -> Color:
						return skin.darkened(.06+.16*age*sin(u*PI)*sin(v*PI)))
	return _finish(s)

func _mouth() -> void:
	var y := .040*length
	var z := _front(0,y)
	var has_beard: bool = costume.beard in ['full','long']
	var lift := .010 if has_beard else .0020
	var smile := .0025 if id in ['mill','ilinca','shrine'] else .0007
	parts.mouth_at = Vector3(0,y,z+lift)
	var cavity := _surface()
	_grid(cavity,24,7,func(u: float,v: float) -> Vector3:
		var x := u-.5
		var roundness := sqrt(maxf(0.0,1.0-pow(2.0*x,2.0)))
		return Vector3(x,.72*(v-.5)*roundness+smile*51.0*pow(x*2.0,2.0),_front(x*.049,y)-z+.001),
		func(_p: Vector3,u: float,v: float) -> Color:
			return Color('48262a').darkened(.27*sin(u*PI)*sin(v*PI)))
	parts.opening = _finish(cavity)
	var lower := _surface()
	_grid(lower,24,5,func(u: float,v: float) -> Vector3:
		var x := u-.5
		return Vector3(x,(v-.5)*sin(u*PI)-.12*sin(u*PI)+smile*92.0*pow(x*2.0,2.0),
			_front(x*.043,y-.007)-z+.0034*sin(u*PI)*sin(v*PI)),
		func(_p: Vector3,_u: float,v: float) -> Color: return lip.lightened(.085*sin(v*PI)))
	parts.lower_lip = _finish(lower)
	var upper := _surface()
	_grid(upper,24,6,func(u: float,v: float) -> Vector3:
		var x := (u-.5)*.048
		var bow := .0018*cos((u-.30)*TAU*2.0)
		return Vector3(x,.0025+sin(u*PI)*(v*.0055+bow)+smile*pow(x/.024,2.0),
			_front(x,y+.005)-z+.0035*sin(u*PI)*sin(v*PI)),
		func(_p: Vector3,_u: float,v: float) -> Color: return lip.darkened(.13*sin(v*PI)))
	parts.top_lip = _finish(upper)
	var enamel := _surface()
	_grid(enamel,12,3,func(u: float,v: float) -> Vector3:
		return Vector3((u-.5)*.029,lerpf(-.0015,.003,v),.003-.004*pow(u*2.0-1.0,2.0)),
		func(_p: Vector3,u: float,v: float) -> Color: return Color('ddc4a4').darkened(.12+.05*cos(u*TAU*5.0)+.07*v))
	parts.teeth = _finish(enamel)

func _ears() -> ArrayMesh:
	var s := _surface()
	for side in [-1,1]:
		# Folded pinna: colored helix, recessed concha and a narrow lobe, tucked into the skull.
		_grid(s,22,9,func(u: float,v: float) -> Vector3:
			var a := u*TAU
			var z := .007+.012*v+.013*exp(-pow((v-.74)*6.8,2.0))
			return Vector3(side*(.112*width+(.017*cos(a)+.004*sin(a))*v),(.101+.035*sin(a)*v)*length,.025+z*(1.0-.45*cos(a)*side)),
			func(_p: Vector3,_u: float,v: float) -> Color:
				return skin.lerp(Color('a05448'),.52*(1.0-smoothstep(.24,.83,v))), side>0)
	return _finish(s)

func _hair_mesh() -> ArrayMesh:
	var s := _surface()
	var braid: bool = costume.get('braid',false) or id == 'shrine'
	var scarf: bool = costume.hat in ['marama','kerchief']
	var veiled: bool = costume.hat in ['veil','woolhood']
	var capped: bool = costume.hat == 'caciula'
	var above_brow := .216 if capped else .194
	if scarf: above_brow = .187
	if veiled: above_brow = .194 if id == 'abbey' else .183
	_grid(s,64,24,func(u: float,v: float) -> Vector3:
		var a := (u-.5)*TAU
		var face := pow(maxf(0.0,cos(a)),.63)
		var part := .014*sin(a*2.6+sweep*4.0)*face+.012*sweep*sin(a*7.0)
		var start := lerpf(-.021 if braid or scarf else .060,above_brow,face)+part
		var p := _wrap(a,lerpf(start,.275,v))
		var strand := .0018*sin(a*19.0+v*4.8)+.0012*sin(a*33.0-v*4.7)
		p += Vector3(sin(a),.38,cos(a))*(.008+strand+(.028 if veiled else .012)*(1.0-v)*absf(sweep)+(.009 if veiled else .0))
		if id=='hermit':
			p.y += .041*pow(v,2.1)
			p.z -= .028*pow(v,2.0)
		if capped:
			var tuck := smoothstep(.177,.214,p.y)
			p.x *= 1.0-.17*tuck
			p.z *= 1.0-.19*tuck
		return p,
		func(p: Vector3,u: float,v: float) -> Color:
			var strand := .5+.5*sin(u*TAU*27.0+v*6.8+2.6*sin(u*8.0))
			if scarf or veiled:
				return Color(costume.hat_color).darkened(.21-.12*strand+.13*(1.0-smoothstep(0.0,.07,v)))
			return hair.darkened(.20).lightened(.07*strand+.06*absf(sweep)+.06*smoothstep(.10,.23,p.y)))
	if veiled:
		# Drape around the back of the head, keeping the face and beard exposed.
		var veil := id == 'abbey'
		var wool := Color(costume.hat_color)
		_grid(s,44,18,func(u: float,v: float) -> Vector3:
			var a := lerpf(.88,TAU-.88,u)
			var edge := pow(absf(u*2.0-1.0),7.0)
			var top := .133+.037*edge
			var bottom := (-.286 if veil else -.155)+.048*edge
			var y := lerpf(bottom,top,v)
			var radius := lerpf(.208 if veil else .150,.125,v)+.007*sin(u*TAU*(7.0 if veil else 5.0))*(1.0-v)
			return Vector3(sin(a)*radius,y,cos(a)*(radius+.005)-.018*(1.0-v)),
			func(_p: Vector3,u: float,v: float) -> Color:
				var binding := (1.0-smoothstep(.013,.031,minf(u,1.0-u)))+.43*(1.0-smoothstep(.03,.07,v))
				return wool.lightened(.20*binding+.054*sin(u*TAU*7.0)*sin(v*PI)).darkened(.12*(1.0-v)))
	if braid:
		for side in [-1,1]:
			_grid(s,18,24,func(u: float,v: float) -> Vector3:
				var a := u*TAU
				var r := (.022-.013*v)*(1.0+.12*sin(2.0*a+v*27.0))
				return Vector3(side*(.102+.032*v)+sin(a)*r,.150-.32*v, .008+.103*v+cos(a)*r),
				func(_p: Vector3,u: float,v: float) -> Color:
					return hair.lightened(.08+.06*sin(u*TAU*5.0+v*27.0)),true)
	return _finish(s)

func _beard(style: String) -> ArrayMesh:
	var s := _surface()
	var long := style == 'long'
	if style != 'mustache':
		var full := style == 'full'
		_grid(s,40,25,func(u: float,v: float) -> Vector3:
			var k := u*2.0-1.0
			var edge := absf(k)
			var span := (.096 if full else .081) if long or full else .047
			var x := k*span*lerpf(.61 if full else .48,1.0,pow(v,.52))
			var high := (.027+(.038 if full else .048)*smoothstep(.31,.91,edge))*length
			var low := (-.108 if id == 'hermit' else -.069) if long else (-.049 if full else -.057)
			var locks := (.0023*sin(k*44.0)+.0026*sin(k*24.0+.42))*(1.0-v)
			var y := lerpf(low+(.032 if full else .036)*pow(edge,2.1)+locks,high,v)
			var fade := (1.0-smoothstep(.84,1.0,v))*(1.0-smoothstep(.87,1.0,edge))
			var bulk := fade*(.006+.021*sin(u*PI)*sin(v*PI))
			var grain := .0027*sin(k*54.0+v*v*8.0+3.0*sin(k*9.0))*sin(v*PI)*fade
			var base := lerpf(.048+.011*sin(u*PI),_front(x,y),smoothstep(-.081,-.005,y))
			return Vector3(x,y,base+bulk+grain+.0011),
			func(p: Vector3,u: float,v: float) -> Color:
				var tuft := .5+.5*sin(u*127.0+v*v*8.0+2.7*sin(u*14.0))
				return hair.lerp(Color('947962'),.064+.15*tuft+.04*v).darkened(.25*(1.0-smoothstep(-.068,-.018,p.y))))
		if full or long:
			# Sideburns follow the cheek plane and join the jaw instead of ending in two spikes.
			for side: int in [-1,1]:
				_grid(s,16,19,func(u: float,v: float) -> Vector3:
					var q := u-.5
					var y := lerpf(.026+.024*absf(q)*2.0,.138,v)*length
					var center := lerpf(.075,.106,smoothstep(0.0,1.0,v))*width
					var x := side*(center+q*lerpf(.037,.013,v)*sin(PI*(.18+v*.78)))
					return Vector3(x,y,_front(x,y)+.0009+.0045*sin(u*PI)*sin(v*PI)),
					func(_p: Vector3,u: float,v: float) -> Color:
						return hair.lerp(Color('947962'),.12+.05*sin(u*64.0+v*5.0)).darkened(.12*u),side<0)
	for side: int in [-1,1]:
		_grid(s,17,6,func(u: float,v: float) -> Vector3:
			var x := side*(.005+u*(.053 if long else .045))
			var cy := (.063-.020*pow(u,1.7))*length
			var y := cy+(v-.5)*(.013+.004*age)*sin(PI*(.16+.84*u))
			return Vector3(x,y,_front(x,y)+.0013+.0048*sin(v*PI)*sin(u*PI)),
			func(_p: Vector3,u: float,v: float) -> Color:
				return hair.darkened(.15).lightened(.06*sin(u*77.0+v*8.0)),side<0)
	return _finish(s,'Jaw',_jaw_delta)

static func _g(x: float,y: float,ax: float,ay: float) -> float:
	return exp(-pow(x/ax,2.0)-pow(y/ay,2.0))

static func _mesh(parent: Node3D, shape: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	if not _material:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = .89
		_material.metallic_specular = .20
	m.material_override = _material
	parent.add_child(m)
	return m

static func _surface() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func _grid(s: SurfaceTool,n: int,m: int,position: Callable,paint: Callable,reverse := false) -> void:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	for y in range(m+1):
		for x in range(n+1):
			var u := float(x)/n
			var v := float(y)/m
			var p: Vector3 = position.call(u,v)
			vertices.append(p)
			colors.append(paint.call(p,u,v))
	for y in m:
		for x in n:
			var a := y*(n+1)+x
			var c := a+n+1
			for j in ([a,a+1,c,a+1,c+1,c] if reverse else [a,c,a+1,a+1,c,c+1]):
				s.set_color(colors[j])
				s.add_vertex(vertices[j])

static func _finish(s: SurfaceTool, target := '', delta := Callable()) -> ArrayMesh:
	s.generate_normals()
	s.index()
	if target.is_empty(): return s.commit()
	var base := s.commit_to_arrays()
	var vertices: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var displacement := PackedVector3Array()
	displacement.resize(vertices.size())
	for i in vertices.size(): displacement[i] = delta.call(vertices[i])
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = displacement
	shape[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape(target)
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[shape])
	return mesh
