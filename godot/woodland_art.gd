extends RefCounted

# XZ anchors are usable while the route grid is baking, before the art exists.
const ANCHORS := {
	'glade':Vector2(40,-24), 'lodge':Vector2(53,-39), 'ruin':Vector2(69,-24),
	'well':Vector2(83,-45), 'dance':Vector2(98,-28), 'lake':Vector2(113,-48),
	'roots':Vector2(131,-32), 'altar':Vector2(138,-54),
}
const SOLIDS := {
	'glade':[Rect2(-2.56,-6.88,1.10,1.13),Rect2(1.46,-6.88,1.10,1.13),
		Rect2(-4.52,-6.51,2.0,.24),Rect2(2.52,-6.51,2.0,.24)],
	'lodge':[Rect2(-2.54,-8.13,5.08,.40),Rect2(-2.53,-8.12,.32,4.76),
		Rect2(2.21,-8.12,.32,4.76),Rect2(-2.15,-7.56,1.66,1.03),
		Rect2(.60,-6.00,1.48,1.18),Rect2(1.48,-7.48,.67,.91),Rect2(.64,-4.54,.59,.56)],
	'ruin':[Rect2(-3.71,-7.19,2.68,3.21),Rect2(3.05,-3.90,1.77,1.83),Rect2(-1.09,-8.78,2.20,1.68)],
	'well':[Rect2(-2.21,-5.61,.80,.62),Rect2(1.71,-4.86,.51,.51)],
	'lake':[Rect2(1.48,-8.53,1.46,3.38),Rect2(-1.34,-8.66,.22,4.42),Rect2(1.12,-8.66,.22,4.42)],
	'altar':[Rect2(-2.37,-7.55,4.74,2.80),Rect2(-3.78,-7.24,.80,.85),Rect2(2.98,-7.24,.80,.85)],
}
const CIRCLES := {
	'well':[Vector3(0,-5.51,1.22)],
	'dance':[Vector3(-2.96,-6.31,.27),Vector3(2.96,-6.31,.27)],
	'roots':[Vector3(0,-6.42,1.37),Vector3(-.72,-5.44,.40),Vector3(-1.52,-6.69,.41)],
}
const RADIUS := .35
static var _anchors: Dictionary = ANCHORS

static func build(parent: Node3D, sites: Dictionary, height: Callable) -> void:
	if parent.has_node('WoodlandArt'): return
	var group := Node3D.new()
	group.name = 'WoodlandArt'
	parent.add_child(group)
	var anchors := {}
	for id in ANCHORS:
		if not sites.has(id): continue
		var p: Vector3 = sites[id]
		anchors[id] = Vector2(p.x,p.z)
		var landmark := Node3D.new()
		landmark.name = id.capitalize()
		group.add_child(landmark)
		landmark.position = Vector3(p.x,float(height.call(p)),p.z)
		var b := Batch.new()
		b.rng.seed = hash(id)
		match id:
			'glade':
				b.layout = Transform3D(Basis.IDENTITY,Vector3(0,0,-2.55))
				_gate(b)
			'lodge': _lodge(b)
			'ruin': _ruin(b)
			'well': _well(b)
			'dance': _ring(b)
			'lake': _jetty(b)
			'roots':
				b.layout = Transform3D(Basis.from_scale(Vector3(1,1,.67)),Vector3(0,0,-2.5273))
				_oak(b)
			'altar': _altar(b)
		b.mount(landmark)
	_anchors = anchors

static func blocked(p: Vector3) -> bool:
	for id in _anchors:
		var local: Vector2 = Vector2(p.x,p.z)-_anchors[id]
		if absf(local.x)>5.35 or local.y < -9.35 or local.y > -1.60: continue
		for wall: Rect2 in SOLIDS.get(id,[]):
			if local.distance_squared_to(local.clamp(wall.position,wall.end))<=RADIUS*RADIUS: return true
		for object: Vector3 in CIRCLES.get(id,[]):
			if local.distance_squared_to(Vector2(object.x,object.y))<=pow(object.z+RADIUS,2.0): return true
	return false

# Hand-cut materials shared across the landmarks. Colors vary per board and shingle.
const OAK := '674732'
const DARK := '43302b'
const END := '91623d'
const HONEY := 'ba8956'
const TAR := '54454a'
const STONE := '77706b'
const PALE := '9a8b77'
const IRON := '48424a'
const RED := '9c5145'
const GOLD := 'd1a569'

static func _gate(b: Batch) -> void:
	var z := -3.76
	for s: int in [-1,1]:
		var x := s*1.98
		b.box(Vector3(x,.24,z),Vector3(1.01,.48,1.00),STONE)
		b.box(Vector3(x,.48,z),Vector3(1.10,.12,1.09),PALE)
		b.box(Vector3(x,1.85,z),Vector3(.58,2.90,.57),OAK)
		for dx: float in [-.213,.213]:
			b.box(Vector3(x+dx,1.79,z+.292),Vector3(.045,2.44,.029),END)
		for j in 6:
			var q := Vector3(x,.78+j*.365,z+.309)
			_diamond(b,q,.147,HONEY)
			_diamond(b,q,.081,DARK)
			b.box(q,Vector3(.055,.055,.021),RED,Vector3(0,0,PI*.25))
		b.rod(Vector3(x,2.63,z),Vector3(x-s*.72,3.29,z),.22,END)
		b.box(Vector3(x,3.38,z),Vector3(.81,.23,.78),END)
		for j in 4:
			var k := Vector3(x+s*(j*.62+.58),.43,z-.08)
			b.box(k,Vector3(.17,.86,.19),OAK)
			b.put('cone',k+Vector3.UP*.50,Vector3(.23,.18,.23),HONEY)
			if j<3:
				for y in [.27,.63]: b.rod(Vector3(k.x,y,k.z),Vector3(k.x+s*.65,y,k.z),.105,DARK)
	b.box(Vector3(0,3.37,z),Vector3(4.81,.42,.55),OAK)
	for i in range(-9,10):
		_diamond(b,Vector3(i*.22,3.37,z+.29),.076,HONEY if i%2 else RED)
	_roof(b,0,z,2.69,.99,3.59,.78,TAR)
	b.box(Vector3(0,3.45,z+.335),Vector3(.54,.53,.07),DARK,Vector3(0,0,PI*.25))
	_sun(b,Vector3(0,3.45,z+.38),.226,HONEY)

static func _lodge(b: Batch) -> void:
	for row in 9:
		for col in 13:
			b.box(Vector3((col-6)*.371,.034,-7.98+row*.525),Vector3(.357,.068,.51),END,Vector3.ZERO,.21)
	for side: int in [-1,1]:
		var x := side*2.35
		for z in [-7.87,-3.62]:
			b.box(Vector3(x,.157,z),Vector3(.43,.30,.42),STONE)
			b.box(Vector3(x,1.31,z),Vector3(.25,2.60,.26),DARK)
		for i in 12:
			var y := (i+.5)*.198
			if i in [5,6,7,8]:
				for z in [-7.15,-4.63]: b.box(Vector3(x,y,z),Vector3(.22,.188,1.51),OAK,Vector3.ZERO,.24)
			else: b.box(Vector3(x,y,-5.93),Vector3(.21,.188,4.12),OAK,Vector3.ZERO,.20)
		b.box(Vector3(x,1.39,-5.90),Vector3(.28,.11,1.16),HONEY)
		b.rod(Vector3(x,1.94,-3.62),Vector3(x-side*.56,2.40,-3.62),.13,END)
		b.box(Vector3(x,2.35,-5.89),Vector3(.32,.23,4.91),DARK)
	for i in 12:
		b.box(Vector3(0,(i+.5)*.198,-7.91),Vector3(4.66,.186,.23),OAK,Vector3.ZERO,.24)
	# The front is deliberately open and the furnished porch extends beyond the eave.
	_roof(b,0,-6.12,2.71,2.71,2.38,1.03,TAR)
	for size in [2.26,1.92,1.54,1.16,.76,.35]:
		b.box(Vector3(0,3.33-size*.35,-8.54),Vector3(size*2,.13,.11),END)
	b.box(Vector3(0,2.43,-3.61),Vector3(4.79,.24,.21),DARK)
	for i in range(-9,10): _diamond(b,Vector3(i*.22,2.42,-3.49),.066,END)
	# Table, split stools, framed rope bed, shelf, crockery and antlers.
	_furniture(b,Vector3(1.29,.80,-5.44),Vector2(1.41,.84),END)
	_furniture(b,Vector3(.93,.43,-4.26),Vector2(.51,.43),OAK)
	_furniture(b,Vector3(-1.34,.38,-7.02),Vector2(1.57,.96),END)
	b.box(Vector3(-1.35,.515,-7.04),Vector3(1.44,.18,.86),'89826d')
	b.box(Vector3(-1.85,.63,-7.03),Vector3(.44,.12,.62),'c3ac8e')
	for i in 4: b.box(Vector3(-.97+i*.11,.61,-7.03),Vector3(.034,.013,.88),RED)
	for y in [1.01,1.57]:
		b.box(Vector3(.94,y,-7.65),Vector3(1.64,.10,.39),END)
		for i in 4:
			b.put('pot',Vector3(.37+i*.34,y+.18,-7.64),Vector3(.22,.28,.22),[RED,'ac7e54','65786a','b9a489'][i])
	b.put('pot',Vector3(1.68,.98,-5.56),Vector3(.25,.32,.25),RED)
	b.put('tube',Vector3(.99,.88,-5.38),Vector3(.27,.036,.22),'bfa17e')
	b.put('pot',Vector3(1.85,.29,-7.04),Vector3(.61,.55,.61),DARK)
	b.box(Vector3(-1.08,1.97,-7.74),Vector3(.44,.36,.15),END)
	for s: int in [-1,1]:
		var a := Vector3(-1.08+s*.13,2.01,-7.63)
		var q := a+Vector3(s*.29,.17,.08)
		b.rod(a,q,.071,PALE)
		b.rod(q,q+Vector3(s*.30,.23,.06),.056,PALE)
		b.rod(q,q+Vector3(s*.11,.31,.05),.039,PALE)
	_lantern(b,Vector3(-1.82,1.83,-3.52))

static func _ruin(b: Batch) -> void:
	for h in 3:
		var root: Vector3 = [Vector3(-2.37,0,-5.63),Vector3(3.94,0,-3.05),Vector3(0,0,-7.87)][h]
		var wz: float = [1.50,.79,1.33][h]
		var d: float = [1.54,.68,.82][h]
		for wall in 4:
			for row in 3:
				for j in 7:
					if (j*7+row*11+h*13+wall*7)%19<row*3+1: continue
					var side := float(wall%2*2-1)
					var at := Vector3((j-3)*wz*.266+row*.055,row*.19+.10,side*d)
					if wall>=2: at = Vector3(side*wz*.89,at.y,(j-3)*d*.28+row*.033)
					b.box(root+at,Vector3(.37,.17,.31) if wall<2 else Vector3(.29,.17,.39),STONE,Vector3(0,b.rng.randf_range(-.12,.12),0),.32)
		for side: int in [-1,1]:
			for j in 7:
				var q := root+Vector3(side*wz*.88,.45,-d+j*d*.205)
				b.rod(q,q+Vector3(.11*sin(j*4),.34+b.rng.randf()*.93,.12*cos(j*3)),.092,DARK)
			for j in 6:
				var q := root+Vector3(side*(wz*.86-j*.13),.44+j*.17,-d+.036*j)
				b.box(q,Vector3(.22,.16,.13),END,Vector3(0,0,sin(j)*.25))
		for j in 13:
			var a := root+Vector3(b.rng.randf_range(-.60,.31)*wz,.13,b.rng.randf_range(-.48,.47)*d)
			b.box(a,Vector3(b.rng.randf_range(.33,.86),.066,.16),DARK,Vector3(0,b.rng.randf_range(-PI,PI),.16),.32)
	# Collapsed shingled gable and blackened chimney identify the abandoned village.
	for j in 8:
		b.box(Vector3(-2.38+(j-3.5)*.21,.61+j*.10,-6.53),Vector3(.206,.10,1.15),TAR,Vector3(.18,.06,.37),.29)
	for i in 10:
		for side: int in [-1,1]:
			b.box(Vector3(4.21+side*.13,.47+i*.165,-3.58),Vector3(.264,.150,.42),STONE,Vector3(0,cos(i)*.07,0),.25)
	b.box(Vector3(4.21,2.14,-3.58),Vector3(.60,.17,.55),DARK)
	for q in [Vector3(-2.87,.17,-3.03),Vector3(3.0,.13,-3.22),Vector3(1.26,.11,-7.11)]:
		b.put('pot',q,Vector3(.39,.30,.34),RED,Vector3(.46,0,.25))

static func _well(b: Batch) -> void:
	var z := -5.51
	b.put('tube',Vector3(0,.086,z),Vector3(2.93,.17,2.93),PALE)
	b.put('tube',Vector3(0,.168,z),Vector3(1.68,.08,1.68),'2d292b')
	for j in 18:
		var a := j*TAU/18.0
		var radial := Vector3(cos(a),0,sin(a))
		for i in 5:
			var band := radial.rotated(Vector3.UP,float(i%2)*.145)
			b.box(Vector3(0,.22+i*.177,z)+band*(1.015+i*.009),Vector3(.412,.173,.30),[RED,'af7450','986048','b97c56','a56a4c'][(j+i)%5],Vector3(0,-a+PI*.5+float(i%2)*.145,0),.24)
		b.box(Vector3(0,1.13,z)+radial*1.052,Vector3(.442,.15,.41),HONEY,Vector3(0,-a+PI*.5,0))
		if j%2==0:
			var v := Vector3(0,.74,z)+radial*1.195
			b.put('round',v,Vector3(.103,.13,.103),'604039')
	for s: int in [-1,1]:
		b.box(Vector3(s*1.16,1.61,z),Vector3(.19,1.96,.21),OAK)
		b.rod(Vector3(s*1.17,2.14,z),Vector3(s*.64,2.60,z),.12,HONEY)
		for i in 4: _diamond(b,Vector3(s*1.16,1.47+i*.207,z+.116),.055,HONEY)
	b.box(Vector3(0,2.62,z),Vector3(2.73,.21,.23),DARK)
	b.rod(Vector3(-1.25,2.04,z),Vector3(1.40,2.04,z),.16,END)
	for i in 8:
		b.rod(Vector3(-.28+i*.069,2.04,z),Vector3(-.24+i*.069,2.04,z),.25,'97826a')
	b.rod(Vector3(.02,2.08,z+.13),Vector3(.02,.58,z+.13),.026,'bd9f75')
	b.rod(Vector3(1.39,2.04,z),Vector3(1.39,2.35,z+.20),.068,IRON)
	b.rod(Vector3(1.39,2.35,z+.20),Vector3(1.63,2.35,z+.20),.09,END)
	for q in [Vector3(-1.94,.26,z+.16),Vector3(1.97,.23,z+.89),Vector3(.02,.47,z+.12)]:
		b.put('pot',q,Vector3(.42,.43,.42),RED)
		b.put('tube',q+Vector3.UP*.14,Vector3(.41,.058,.41),IRON)

static func _ring(b: Batch) -> void:
	var center := Vector3(0,0,-5.69)
	for i in 27:
		var a := i*TAU/27.0
		var v := center+Vector3(cos(a)*2.65,0,sin(a)*1.99)
		for j in (3 if i%4==0 else 2):
			var p := v+Vector3(b.rng.randf_range(-.29,.29),0,b.rng.randf_range(-.24,.24))
			var h := b.rng.randf_range(.14,.55)
			b.rod(p+Vector3.UP*.018,p+Vector3(.08,h,0),h*.29,'b8a689')
			b.put('round',p+Vector3(.085,h,0),Vector3(h*.93,h*.35,h*.88),['bb6863','cd9372','ad5771','916c89'][i%4])
			b.put('glow',p+Vector3(.08,h-.039,0),Vector3(h*.75,h*.095,h*.70),['b2b1ad','bd9b86','a5a9ae'][i%3])
			for k in 3:
				b.put('round',p+Vector3(.035+k*h*.071,h*1.155,.035*cos(k*TAU*.38)),Vector3.ONE*h*.114,'e7c4a4')
		if i%3==0:
			b.put('round',v+Vector3(.06,.080,.13),Vector3(.47,.26,.40),PALE,Vector3(.2,a,.24),.32)
	for s: int in [-1,1]:
		var q := Vector3(s*2.96,.46,-6.31)
		b.put('pot',q,Vector3(.55,.95,.53),'726777',Vector3(.04,0,-s*.10))
		_sun(b,q+Vector3(0,.12,.25),.15,'c49e91')
	for i in 18:
		var a := i*TAU/18.0
		b.box(center+Vector3(cos(a)*.95,.016,sin(a)*.76),Vector3(.22,.027,.12),'786678',Vector3(0,-a,0),.24)

static func _jetty(b: Batch) -> void:
	for i in 6:
		var t:=(i+.5)/6.0
		b.box(Vector3(0,.279*smoothstep(0,1,t)-.053,-.60-1.42*t),Vector3(2.15,.106,.23),END)
	for x in [-.64,.64]:
		b.box(Vector3(x,.129,-5.32),Vector3(.17,.19,6.38),DARK)
	for i in 26:
		var z := -2.13-i*.251
		b.box(Vector3(b.rng.randf_range(-.063,.063),.226,z),Vector3(2.30,.106,.236),END,Vector3(0,b.rng.randf_range(-.021,.021),0),.30)
		for s: int in [-1,1]:
			b.put('tube',Vector3(s*.79,.28,z),Vector3(.047,.012,.044),IRON)
	for s: int in [-1,1]:
		for z in [-8.53,-6.52,-4.38]:
			b.put('tube',Vector3(s*1.22,.373,z),Vector3(.235,.94,.235),DARK)
			for i in 3: b.put('tube',Vector3(s*1.22,.64+i*.053,z),Vector3(.256,.025,.256),'a38b65')
		for z in [-4.38,-6.52]:
			b.rod(Vector3(s*1.22,.72,z),Vector3(s*1.22,.59,z-1.08),.035,'a38b65')
			b.rod(Vector3(s*1.22,.59,z-1.08),Vector3(s*1.22,.72,z-2.02),.035,'a38b65')
	# Shallow dugout moored outside the walkway; five ribs rise into each end.
	for j in 15:
		var t := float(j)/14.0
		var width := .10+.55*sin(t*PI)
		var z := -8.51+3.33*t
		var y := .12+.20*pow(absf(t*2.0-1.0),2.0)
		b.box(Vector3(2.22,y,z),Vector3(width*1.62,.12,.253),OAK,Vector3.ZERO,.24)
		for s: int in [-1,1]:
			b.box(Vector3(2.22+s*width,y+.17,z),Vector3(.14,.24,.26),END,Vector3(0,s*cos(t*PI)*.40,-s*.30))
		if j%5==2: b.box(Vector3(2.22,y+.18,z),Vector3(width*1.6,.062,.243),DARK)
	b.rod(Vector3(1.22,.73,-6.52),Vector3(1.66,.29,-7.4),.029,'b09a78')
	_lantern(b,Vector3(-1.23,.86,-8.58))

static func _oak(b: Batch) -> void:
	var trunk := [Vector3(0,.04,-5.81),Vector3(-.11,1.53,-5.92),Vector3(.23,3.35,-5.72),Vector3(-.23,4.99,-5.82),Vector3(.05,6.44,-6.02)]
	for i in 4:
		b.rod(trunk[i],trunk[i+1],[2.12,1.78,1.31,.84][i],OAK,'pot')
		if i: b.put('round',trunk[i],Vector3.ONE*[1.76,1.30,.87][i-1],OAK,Vector3.ZERO,.19)
	for i in 15:
		var a := i*TAU/15.0
		var dir := Vector3(sin(a),0,cos(a))
		var start: Vector3 = trunk[0]+dir*.83+Vector3.UP*.24
		b.rod(start,trunk[1]+dir*.69,.28+float(i%3)*.10,[DARK,END,'79543c'][i%3],'pot')
		b.rod(trunk[1]+dir*.70,trunk[2]+dir*.52,.24+float(i%3)*.061,[DARK,END,'79543c'][i%3],'pot')
		if i%2==0:
			var end: Vector3 = trunk[0]+dir*(1.62+.23*cos(i*3))
			b.rod(start,end,.44,OAK,'cone')
	for i in 11:
		var a := i*TAU/11.0
		var spread := 2.92+.40*sin(i*8)
		var source: Vector3 = trunk[2 if i%3 else 3]
		var fork := Vector3(cos(a)*spread*.52,source.y+.86,-5.8+sin(a)*.97)
		var tip := Vector3(cos(a)*spread,source.y+1.66+.39*sin(i*8),-5.8+sin(a)*2.23)
		b.rod(source,fork,.69,OAK,'pot')
		b.rod(fork,tip,.45,END,'cone')
		for j in 6:
			var d := Vector3(b.rng.randf_range(-.84,.84),b.rng.randf_range(.1,1.16),b.rng.randf_range(-.4,.4))
			b.put('round',tip+d,Vector3(1.67,1.32,1.27)*b.rng.randf_range(.71,1.21),['53613c','617546','77834b','4a6747','859050','687644'][j],Vector3(.06,a,.18),.18)
		if i%2==0:
			for j in 4:
				var q := fork.lerp(tip,.19+j*.16)
				b.box(q+Vector3.DOWN*(.31+.075*(j%3)),Vector3(.067,.63+j*.05,.025),[RED,'aa8b50','527b78','b7a481'][j],Vector3(.09,.15,.11*sin(j*8)))
	for i in 6:
		b.put('round',Vector3(cos(i*1.3)*1.52,.087,-5.81+sin(i*1.3)*1.54),Vector3(.50,.28,.41),STONE,Vector3(.2,i,.1),.29)
	b.box(Vector3(0,1.23,-4.83),Vector3(.63,.82,.087),DARK)
	for i in 4: _diamond(b,Vector3(0,1.01+i*.155,-4.775),.063,GOLD)

static func _altar(b: Batch) -> void:
	for i in 4:
		b.box(Vector3(0,.10+i*.18,-6.19-i*.08),Vector3(4.73-i*.37,.20,2.83-i*.35),[STONE,PALE,'79666e','8a756b'][i])
	for s: int in [-1,1]:
		var x := float(s)*1.35
		var color := '986852' if s<0 else '526d72'
		var inlay := 'cd9164' if s<0 else 'a2c2bd'
		b.box(Vector3(x,1.39,-7.34),Vector3(1.20,2.20,.41),color)
		for out: int in [-1,1]:
			b.box(Vector3(x+out*.59,1.46,-7.13),Vector3(.12,1.99,.23),PALE)
		b.put('round',Vector3(x,2.57,-7.31),Vector3(1.20,.83,.44),color)
		b.rod(Vector3(x,2.64,-7.32),Vector3(x-s*.45,3.17,-7.32),.58,PALE,'cone')
		_sun(b,Vector3(x,1.99,-7.045),.365,inlay)
		for i in 4:
			for j in 5:
				var q := Vector3(x+(j-2)*.163,1.18+i*.102,-7.042)
				if s<0: _diamond(b,q,.048,inlay)
				else: b.box(q+Vector3(0,.025*cos(j*1.3+i*.8),0),Vector3(.165,.033,.032),inlay,Vector3(0,0,.26*sin(j*1.7)))
		var pillar := Vector3(s*3.39,.66,-6.82)
		b.put('pot',pillar,Vector3(.78,1.36,.74),color)
		b.put('tube',pillar+Vector3.UP*.57,Vector3(.69,.14,.67),PALE)
		b.put('glow',pillar+Vector3.UP*.77,Vector3(.23,.38,.22),inlay)
		var offering := Vector3(s*.94,.81,-5.90)
		b.put('pot',offering,Vector3(1.57,.40,1.29),color)
		b.put('tube',offering+Vector3.UP*.189,Vector3(1.66,.10,1.37),inlay)
		if s<0:
			for j in 8:
				b.box(offering+Vector3(.35*cos(j*2.1),.28+j*.019,.24*sin(j*2.1)),Vector3(.35,.15,.26),RED,Vector3(.15,j*.63,.19*sin(j)),.18)
		else:
			b.put('tube',offering+Vector3.UP*.244,Vector3(1.50,.022,1.22),'5f9294')
			for j in 7:
				b.box(offering+Vector3(.25*cos(j*3),.258,(j-3)*.10),Vector3(.36+.13*cos(j*2.2),.006,.025),'a2c2bd')
	b.put('round',Vector3(0,1.61,-6.98),Vector3(.45,.65,.25),'b4957c')
	for i in 24:
		var a := i*TAU/24.0
		b.box(Vector3(2.72*cos(a),.019,-5.92+2.10*sin(a)),Vector3(.43,.031,.18),RED if cos(a)<0 else '5d7e83',Vector3(0,-a-PI*.5,0),.12)

static func _roof(b: Batch, x: float, z: float, half: float, run: float, eave: float, rise: float, color: String) -> void:
	var slope := atan2(rise,run)
	var rows := maxi(3,roundi(run/.32))
	var depth := Vector2(run,rise).length()/rows
	var columns := ceili(half*2.0/.30)
	var width := half*2.0/columns
	for s: int in [-1,1]:
		b.box(Vector3(x,eave+rise*.50,z+s*run*.5),Vector3(half*2.0,.096,depth*rows),DARK,Vector3(s*slope,0,0))
		for j in rows:
			var f := (j+.5)/rows
			for i in columns:
				var u := (float(i)+.5+.22*(j%2))/columns
				b.box(Vector3(x-half+u*half*2.0,eave+rise*(1.0-f)+.077,z+s*run*f),
					Vector3(width*.98,.083,depth*1.15),color,Vector3(s*slope,0,0),.27)
		for end: int in [-1,1]:
			b.rod(Vector3(x+end*half,eave+.09,z+s*run),Vector3(x+end*half,eave+rise+.09,z),.124,END)
	b.box(Vector3(x,eave+rise+.14,z),Vector3(half*2.0+.12,.14,.19),END)

static func _furniture(b: Batch, top: Vector3, size: Vector2, color: String) -> void:
	for i in 4:
		b.box(top+Vector3(0,0,(i-1.5)*size.y*.248),Vector3(size.x,.095,size.y*.24),color,Vector3.ZERO,.18)
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			b.box(Vector3(top.x+x*size.x*.41,top.y*.5,top.z+z*size.y*.35),Vector3(.108,top.y,.113),DARK)

static func _diamond(b: Batch, p: Vector3, r: float, color: String) -> void:
	b.box(p,Vector3(r,r,.023),color,Vector3(0,0,PI*.25))

static func _sun(b: Batch, p: Vector3, r: float, color: String) -> void:
	for j in 12:
		var a := TAU*j/12.0
		var d := Vector3(cos(a),sin(a),0)
		b.rod(p+d*r*.53,p+d*r,r*.12,color)
	_diamond(b,p,r*.61,color)

static func _lantern(b: Batch, p: Vector3) -> void:
	b.put('glow',p+Vector3.DOWN*.108,Vector3(.115,.227,.115),'ffc784')
	for y in [0.038,-.247]: b.box(p+Vector3.UP*y,Vector3(.23,.058,.23),IRON)
	for x: int in [-1,1]:
		for z: int in [-1,1]: b.box(p+Vector3(x*.089,-.105,z*.089),Vector3(.028,.25,.028),DARK)
	b.put('cone',p+Vector3.UP*.097,Vector3(.26,.115,.26),OAK)

class Batch:
	static var _meshes := {}
	static var _lit: StandardMaterial3D
	static var _glow: StandardMaterial3D
	var rng := RandomNumberGenerator.new()
	var layout := Transform3D.IDENTITY
	var transforms := {}
	var colors := {}

	func box(at: Vector3, size: Vector3, color: String, rot := Vector3.ZERO, wear := .0) -> void:
		put('box',at,size,color,rot,wear)

	func put(kind: String, at: Vector3, size: Vector3, color: String, rot := Vector3.ZERO, wear := .0) -> void:
		_add(kind,Transform3D(Basis.from_euler(rot).scaled_local(size),at),color,wear)

	func rod(a: Vector3, b: Vector3, width: float, color: String, kind := 'tube') -> void:
		var basis := Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(width,a.distance_to(b),width))
		_add(kind,Transform3D(basis,(a+b)*.5),color,.08)

	func _add(kind: String, t: Transform3D, color: String, wear: float) -> void:
		if not transforms.has(kind):
			transforms[kind] = []
			colors[kind] = []
		transforms[kind].append(layout*t)
		var tint := Color(color)
		if wear > 0.0: tint = tint.lerp(Color('302936'),rng.randf()*wear)
		colors[kind].append(tint)

	func mount(parent: Node3D) -> void:
		if not _lit:
			_lit = StandardMaterial3D.new()
			_lit.vertex_color_use_as_albedo = true
			_lit.vertex_color_is_srgb = true
			_lit.roughness = .91
			_glow = _lit.duplicate() as StandardMaterial3D
			_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for kind: String in transforms:
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.use_colors = true
			instances.mesh = _mesh(kind)
			instances.instance_count = transforms[kind].size()
			for i in instances.instance_count:
				instances.set_instance_transform(i,transforms[kind][i])
				instances.set_instance_color(i,colors[kind][i])
			var node := MultiMeshInstance3D.new()
			node.name = kind.capitalize()
			node.multimesh = instances
			node.material_override = _glow if kind=='glow' else _lit
			if kind=='glow': node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)

	static func _mesh(kind: String) -> Mesh:
		if _meshes.has(kind): return _meshes[kind]
		var result: Mesh
		match kind:
			'box': result = BoxMesh.new()
			'round','glow':
				var oval := SphereMesh.new()
				oval.radial_segments = 8
				oval.rings = 4
				result = oval
			_:
				var drum := CylinderMesh.new()
				drum.radial_segments = 8
				drum.rings = 0
				drum.height = 1.0
				drum.top_radius = .04 if kind=='cone' else (.365 if kind=='pot' else .5)
				result = drum
		_meshes[kind] = result
		return result
