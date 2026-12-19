extends RefCounted

const Layout = preload('res://regions/glass/world/layout.gd')
const ASH := Color('#a6a296')
const MORTAR := Color('#575c5a')
const PINE := Color('#705241')
const BEAM := Color('#392f32')
const PLANK := Color('#a87c55')
const RUST := Color('#9a483e')
const OXIDE := Color('#46716e')
const IRON := Color('#383c47')
const LINEN := Color('#d0bfa4')
const EMBER := Color('#e99b58')
const SNOW := Color('#c2cacc')

var g: RefCounted
var lamps: RefCounted
var mirror: RefCounted

func build(solid: RefCounted,light: RefCounted,glass: RefCounted) -> void:
	g=solid
	lamps=light
	mirror=glass
	_hospice()
	_works()
	_watches()

func _hospice() -> void:
	g.box(Vector3(-12.3,-.13,10.5),Vector3(11.45,.25,11.02),MORTAR)
	for ix in 22:
		for iz in 21:
			var p := Vector3(-17.55+ix*.5,.014,5.48+iz*.5)
			var jitter := .055*sin(ix*8.15+iz*3.1)
			g.box(p,Vector3(.485,.029,.481),ASH.lightened(jitter-.19))
	for i in 8:
		var row: Array = Layout.WALLS[i]
		g.box(row[0],row[1],MORTAR)
	for z in [5.2,15.8]:
		for side in [-1,1]:
			var x: float = -12.3+side*3.26
			_masonry(Vector3(x,0,z),4.45,3.0,Vector3.RIGHT)
			g.box(Vector3(-12.3+side*.96,1.3,z),Vector3(.19,2.61,.62),PINE)
			_lantern(Vector3(-12.3+side*1.25,2.11,z+(.41 if z>10 else -.41)),.70)
		g.box(Vector3(-12.3,2.58,z),Vector3(2.16,.22,.59),PINE)
		var a := Vector3(-18.05,3,z)
		var b := Vector3(-6.55,3,z)
		var c := Vector3(-12.3,5.42,z)
		g.tri(a,b,c,BEAM,Vector3.BACK if z>10 else Vector3.FORWARD)
		for i in range(-9,10):
			var dx := i*.61
			var height := (1.0-absf(dx)/5.78)*2.42
			g.box(Vector3(-12.3+dx,3.0+height*.49,z),Vector3(.55,height*.96,.14),PINE.lightened(.11*cos(i*2.83)))
		var face: float = z+(.16 if z>10 else -.16)
		# Painted sun over three drops: same mark as on the linen and route poles.
		g.spar(Vector3(-12.86,3.77,face),Vector3(-11.74,3.77,face),.16,RUST)
		for dx in [-.44,0.0,.44]:
			g.spar(Vector3(-12.3+dx,3.68,face),Vector3(-12.3+dx,3.33,face),.15,LINEN)
	for x in [-17.8,-6.8]:
		_masonry(Vector3(x,0,10.5),10.57,3.0,Vector3.BACK)
		for z in [7.6,12.1,14.4]:
			for face in [-1,1]:
				var fx: float = x+face*.26
				g.box(Vector3(fx,1.87,z),Vector3(.08,1.19,.92),BEAM)
				lamps.box(Vector3(fx+face*.05,1.84,z),Vector3(.031,.88,.62),Color('#768b91') if z!=7.6 else Color('#cf9c64'))
				g.box(Vector3(fx+face*.072,1.85,z),Vector3(.04,.90,.056),PINE)
				g.box(Vector3(fx+face*.072,1.84,z),Vector3(.04,.054,.64),PINE)
	for i in [8,9]:
		var row: Array = Layout.WALLS[i]
		g.box(row[0],row[1],ASH.darkened(.22))
		g.box(row[0]+Vector3.UP*1.26,Vector3(row[1].x,.07,.29),PINE)
	for i in 23:
		var x := -17.85+i*.505
		g.box(Vector3(x,3.015,10.5),Vector3(.483,.12,10.42),PINE.lightened(.08*sin(i*1.73)-.14))
	for z in [6.26,9.12,12.25,14.77]:
		g.box(Vector3(-12.3,2.94,z),Vector3(10.98,.20,.27),BEAM)
	for side in [-1,1]:
		var eave := Vector3(-12.3+side*6.05,2.92,16.18)
		var top := Vector3(-12.3,5.53,16.18)
		var slope := top-eave
		g.quad(eave,top,top+Vector3.FORWARD*11.37,eave+Vector3.FORWARD*11.37,BEAM,Vector3.UP)
		for k in 13:
			for tile in 25:
				var d := fposmod(tile*.46+(k%2)*.22,11.37)
				var p := eave+slope*((k+.47)/13)+Vector3.FORWARD*d+Vector3.UP*(.023+.005*(k%2))
				var tint := Color('#424c59').lightened(.105*sin(k*2.73+tile*2.7))
				var span := Vector3.FORWARD*minf(.42,11.56-d)
				g.quad(p-slope*.044,p+slope*.043,p+slope*.043+span,p-slope*.044+span,tint,Vector3.UP)
		g.spar(eave+Vector3.BACK*.13,top+Vector3.BACK*.13,.26,BEAM)
		g.spar(eave+Vector3.FORWARD*11.43,top+Vector3.FORWARD*11.43,.26,BEAM)
	g.spar(Vector3(-12.3,5.55,4.72),Vector3(-12.3,5.55,16.27),.21,OXIDE)
	for x in [-14.38,-10.22]:
		g.box(Vector3(x,.23,17.35),Vector3(.44,.46,.43),ASH.darkened(.25))
		g.box(Vector3(x,1.30,17.35),Vector3(.31,1.82,.33),PINE)
		g.box(Vector3(x,1.44,17.35),Vector3(.33,.145,.35),RUST.darkened(.24))
		g.spar(Vector3(x,1.75,17.35),Vector3(x+(.56 if x< -12 else -.56),2.31,17.35),.20,BEAM)
	g.box(Vector3(-12.3,2.30,17.38),Vector3(4.55,.19,.25),BEAM)
	var e1 := Vector3(-14.63,2.37,17.72)
	var e2 := Vector3(-9.97,2.37,17.72)
	g.quad(e1,e2,e2+Vector3(0,.64,-1.92),e1+Vector3(0,.64,-1.92),BEAM,Vector3.UP)
	for i in 12:
		var a := e1+Vector3(.397*i+.016,.029,0)
		var b := a+Vector3(.36,0,0)
		g.quad(a,b,b+Vector3(0,.64,-1.92),a+Vector3(0,.64,-1.92),Color('#57606a').lightened(.06*sin(i*2.8)),Vector3.UP)
	g.box(Vector3(-16.42,3.83,9.3),Vector3(.84,1.86,.87),MORTAR)
	g.box(Vector3(-16.42,4.80,9.3),Vector3(1.02,.16,1.04),ASH.darkened(.31))
	_furnish()

func _masonry(origin: Vector3,width: float,height: float,axis: Vector3) -> void:
	for row in ceili(height/.28):
		var spent := .0
		var index := 0
		while spent<width-.10:
			var d := minf(width-spent,.57+.31*sin(row*2.7+index*2.83))
			var size := Vector3(.51,.245,d-.029) if axis==Vector3.BACK else Vector3(d-.029,.245,.51)
			g.box(origin+axis*(spent+d*.5-width*.5)+Vector3.UP*(.129+row*.27),size,ASH.lightened(.118*sin(index*1.8+row*2.71)-.15))
			spent+=d
			index+=1

func _furnish() -> void:
	var stove := Vector3(-16.42,.97,9.32)
	g.box(stove,Vector3(1.86,1.94,1.24),MORTAR)
	g.box(stove+Vector3.UP*.87,Vector3(1.99,.18,1.38),ASH)
	g.box(Vector3(-16.35,.64,9.948),Vector3(.68,.56,.05),BEAM)
	g.box(Vector3(-16.35,.69,9.982),Vector3(.53,.36,.04),IRON)
	lamps.box(Vector3(-16.35,.55,10.008),Vector3(.42,.055,.025),EMBER.darkened(.29))
	_vessel(Vector3(-16.55,1.95,9.38),.33,IRON)
	for i in 6:
		var log_end := Vector3(-17.48+(i%3)*.116,.065+i/3*.115,10.22)
		g.spar(log_end,log_end+Vector3.FORWARD*.52,.112,PLANK.darkened(.23),5)
	for i in 23:
		var p := Vector3(-12.3,.037,8.0+i*.238)
		g.box(p,Vector3(1.37,.012,.228),RUST.darkened(.25+.12*sin(i)))
		for edge in [-.58,.58]:
			g.box(p+Vector3(edge,.010,0),Vector3(.073,.010,.23),LINEN.darkened(.15+.05*sin(i)))
		if i in [3,4,5,11,12,13,19,20,21]:
			g.box(p+Vector3.UP*.009,Vector3(.27+(i%4)*.13,.009,.235),OXIDE.darkened(.25))
	for i in 5:
		var a := Vector3(-15.0+i*.29,2.57,8.85)
		g.spar(a,a+Vector3.DOWN*(.18+i*.033),.025,LINEN)
		g.spar(a+Vector3.DOWN*.16,a+Vector3(-.065,-.44-.024*i,.021),.145,OXIDE.lightened(.09*sin(i)),5,.39)
	for p in [Vector3(-15.9,.45,12.67),Vector3(-9.4,.53,14.01)]:
		var s := Vector3(1.97,.115,.96) if p.x< -13 else Vector3(2.4,.10,1.1)
		g.box(p+Vector3.UP*.42,s,PLANK)
		for dx in [-.76,.76]:
			for dz in [-.34,.34]:
				g.box(p+Vector3(dx,-.023,dz),Vector3(.12,.84,.12),BEAM)
		g.box(p+Vector3(0,.485,0),Vector3(.49,.023,s.z+.032),LINEN)
		for j in 3:
			_vessel(p+Vector3(-.72+j*.25,.49,-.23+.085*j),.18+j*.055,OXIDE if j==2 else RUST)
	for p in [Vector3(-9.88,1.025,13.85),Vector3(-9.44,1.035,13.91)]:
		g.box(p,Vector3(.45,.04,.45),LINEN.lightened(.16),.14)
		for line in 4:
			g.box(p+Vector3(.034,.024,-.12+line*.066),Vector3(.28-line*.028,.006,.02),MORTAR)
	for i in 3:
		_bed(Vector3(-10.52+i,0,6.34),0.0,RUST.lerp(OXIDE,i*.49))
		_bed(Vector3(-10.29+i,0,9.81),PI,OXIDE.lerp(RUST,i*.49))
	_bed(Vector3(-7.33,0,8.05),PI,LINEN.darkened(.29))
	# Tin night-light and three reflecting frames above the unclaimed pillow.
	g.box(Vector3(-7.06,1.52,8.05),Vector3(.34,.075,.68),BEAM)
	for z in [7.6,8.04,8.48]:
		g.box(Vector3(-7.055,1.94,z),Vector3(.10,.39,.33),OXIDE.darkened(.16))
		mirror.box(Vector3(-7.12,1.94,z),Vector3(.035,.31,.25),Color(Color('#96acad'),.0))
		g.spar(Vector3(-7.115,2.1,z),Vector3(-7.092,2.35,z),.052,PINE)
	g.box(Vector3(-16.92,.52,6.72),Vector3(1.14,1.04,1.49),PINE)
	g.box(Vector3(-16.92,1.05,6.72),Vector3(1.21,.1,1.54),PLANK)
	for x in [-17.23,-16.61]:
		g.box(Vector3(x,.79,7.49),Vector3(.11,.38,.045),IRON)
	var fabric := Vector3(-7.07,1.81,10.05)
	g.box(fabric,Vector3(.028,1.10,1.12),RUST)
	g.spar(fabric+Vector3(0,.57,-.65),fabric+Vector3(0,.57,.65),.058,BEAM)
	for i in 7:
		g.box(fabric+Vector3(-.021,(i%3)*.10-.09,-.43+i*.14),Vector3(.018,.19,.085),LINEN)
	_lantern(Vector3(-12.3,2.75,9.26),1.02)

func _bed(p: Vector3,yaw: float,cover: Color) -> void:
	g.box(p+Vector3.UP*.36,Vector3(.76,.19,1.75),BEAM,yaw)
	g.box(p+Vector3.UP*.5,Vector3(.72,.16,1.66),LINEN,yaw)
	g.box(p+Vector3(0,.625,.25).rotated(Vector3.UP,yaw),Vector3(.80,.12,1.15),cover,yaw)
	g.box(p+Vector3(0,.64,-.55).rotated(Vector3.UP,yaw),Vector3(.59,.12,.34),LINEN.lightened(.12),yaw)
	for z in [.53,.62,.75]:
		g.box(p+Vector3(0,.69,z).rotated(Vector3.UP,yaw),Vector3(.78,.02,.027),LINEN.darkened(.12),yaw)
	for corner in [Vector3(-.33,.345,-.83),Vector3(.33,.345,-.83),Vector3(-.33,.30,.83),Vector3(.33,.30,.83)]:
		g.box(p+corner.rotated(Vector3.UP,yaw),Vector3(.09,.69,.09),PLANK,yaw)

func _works() -> void:
	# Wind-cut adit: drill notches, black iron rails embedded in a walkable floor, and hoist.
	for i in range(11,17):
		var row: Array = Layout.WALLS[i]
		g.box(row[0],row[1],Color('#4b515d'))
	for z in [-9.15,-7.1,-3.65,-1.04,1.43]:
		for x in [-14.04,-9.41]:
			g.box(Vector3(x,1.47,z),Vector3(.32,2.95,.36),BEAM)
			var turn := .77 if x< -11 else -.77
			g.spar(Vector3(x,1.91,z),Vector3(x+turn,2.79,z),.24,PINE)
		g.box(Vector3(-11.75,2.8,z),Vector3(5.15,.38,.38),PINE)
	for i in 22:
		var z := 2.45-i*.58
		g.box(Vector3(-12.83,.009,z),Vector3(1.2,.03,.19),BEAM)
	for x in [-13.21,-12.45]:
		g.box(Vector3(x,.023,-3.5),Vector3(.052,.026,12.0),IRON.lightened(.12))
	g.box(Vector3(-13.0,.22,-3.83),Vector3(1.48,.44,1.43),BEAM)
	for x in [-13.66,-12.34]:
		g.box(Vector3(x,.62,-3.83),Vector3(.17,1.25,.25),PINE)
	g.spar(Vector3(-13.63,.88,-3.83),Vector3(-12.29,.88,-3.83),.73,BEAM,10)
	for i in 13:
		var x := -13.46+i*.069
		g.spar(Vector3(x-.027,.88,-3.83),Vector3(x+.027,.88,-3.83),.55,PLANK.lightened(.095*cos(i)),10)
	g.spar(Vector3(-12.27,.88,-3.83),Vector3(-12.20,1.16,-3.66),.12,IRON)
	g.box(Vector3(-9.34,.34,-6.82),Vector3(.96,.68,1.04),PINE)
	g.box(Vector3(-9.34,.68,-6.82),Vector3(.99,.06,1.08),PLANK)
	# Tally board hung from the last timber: empty holes on one side, iron pegs on the other.
	g.box(Vector3(-13.10,1.52,-9.17),Vector3(1.40,.73,.11),PLANK)
	g.box(Vector3(-13.10,1.52,-9.103),Vector3(.045,.65,.025),BEAM)
	for k in 5:
		g.spar(Vector3(-13.57+k*.084,1.60,-9.102),Vector3(-13.57+k*.084,1.60,-9.066),.064,BEAM,6)
		g.spar(Vector3(-12.93+k*.084,1.60,-9.102),Vector3(-12.93+k*.084,1.55,-8.97),.079,IRON,6)
	for p in [Vector3(-13.86,1.96,1.47),Vector3(-9.6,2.17,-2.05),Vector3(-13.83,1.97,-7.18)]:
		_lantern(p,.86)

func _watches() -> void:
	for row in Layout.RAILS:
		var p: Vector3 = row[0]
		var s: Vector3 = row[1]
		var axis := Vector3.RIGHT if s.x>s.z else Vector3.BACK
		var length := maxf(s.x,s.z)
		var red := absf(p.x-7.28)<.1 or absf(p.x-10.9)<.1
		g.box(p+Vector3.UP*.25,Vector3(s.x,.12,s.z),RUST if red else PINE)
		g.box(p-Vector3.UP*.07,Vector3(s.x,.067,s.z),BEAM)
		for i in ceili(length/1.26)+1:
			var post := p+axis*(float(i)/ceili(length/1.26)-.5)*(length-.18)
			g.box(post,Vector3(.16,.76,.16),BEAM)
			g.box(post+Vector3.UP*.3,Vector3(.18,.15,.18),LINEN if not red else RUST.lightened(.18))
	for i in 26:
		var z := -5.34+i*.297
		g.box(Vector3(9.09,-.052,z),Vector3(3.47,.112,.27),PLANK.lightened(.14*sin(i*1.98)-.12))
		for x in [7.55,10.62]:
			g.box(Vector3(x,.008,z+.08),Vector3(.041,.012,.037),IRON)
	for x in [7.81,10.4]:
		g.box(Vector3(x,-.25,-1.5),Vector3(.21,.30,7.72),BEAM)
		g.spar(Vector3(x,-2.18,-5.5),Vector3(x,-.15,-.54),.31,PINE)
		g.spar(Vector3(x,-2.18,2.48),Vector3(x,-.15,-2.46),.31,PINE)
	_facet(Vector3(12.62,1.60,4.18),Vector3(3.14,3.28,.70),0)
	_facet(Vector3(9.25,1.20,-10.65),Vector3(1.64,2.4,.74),1)
	_facet(Vector3(-5.65,1.86,-15.4),Vector3(4.54,3.72,.88),2)
	var anchor := Vector3(19.34,.66,2.14)
	for i in 12:
		var a := anchor+Vector3(.0,.17*sin(i*TAU/12),.17*cos(i*TAU/12))
		var b := anchor+Vector3(.0,.17*sin((i+1)*TAU/12),.17*cos((i+1)*TAU/12))
		g.spar(a,b,.054,IRON,5)
	g.box(anchor+Vector3.RIGHT*.15,Vector3(.31,.24,.13),PINE)
	for p in [Vector3(17.5,0,-9),Vector3(5.5,0,-18.04)]:
		for i in 5:
			var wide := (1.18-i*.19)*(1.55 if p.x<10 else 1.0)
			g.stone(p+Vector3(.033*sin(i),.085+i*(.118 if p.x<10 else .23),.038*cos(i)),Vector3(wide,.27,wide*.69),ASH.darkened(.23),i)
	for x in [3.4,7.59]:
		g.stone(Vector3(x,.25,-18.48),Vector3(1.82,.58,.75),ASH.darkened(.34),21)
		g.box(Vector3(x,.50,-18.48),Vector3(1.56,.075,.58),ASH.darkened(.28),.035)
	for x in [-1.15,1.15]:
		g.spar(Vector3(x,0,20.2),Vector3(x+.03,1.92,20.2),.34,PINE,6,.83)
		g.stone(Vector3(x,.18,20.2),Vector3(.61,.49,.59),ASH.darkened(.35),7)
		g.spar(Vector3(x,1.6,20.2),Vector3(x,1.74,20.2),.41,RUST,6)
	for x in [2.72,5.28]:
		g.box(Vector3(x,1.59,-23.4),Vector3(.70,3.18,1.22),MORTAR)
		for i in 7:
			g.box(Vector3(x,.21+i*.44,-23.39),Vector3(.74,.414,1.24),ASH.lightened(.09*sin(i*1.84)-.16))
		g.box(Vector3(x,3.20,-23.38),Vector3(.96,.23,1.42),ASH)
		_lantern(Vector3(x,2.09,-22.68),.85)
	g.stone(Vector3(4.0,3.05,-23.4),Vector3(3.19,1.16,1.38),ASH.darkened(.23),25)
	g.box(Vector3(4.0,1.45,-24.60),Vector3(3.8,2.9,.32),Color('#242735'))
	g.box(Vector3(4.0,2.61,-23.97),Vector3(1.91,.37,1.18),Color('#353947'))
	for side in [-1,1]:
		g.stone(Vector3(4.0+side*.78,.40,-24.24),Vector3(.57,1.02,1.02),ASH.darkened(.39),side+2)
	g.spar(Vector3(3.14,.056,-24.30),Vector3(4.86,.056,-24.30),.22,OXIDE.darkened(.34))
	lamps.box(Vector3(4.0,.29,-24.43),Vector3(.42,.08,.037),EMBER.darkened(.34))
	for p in [Vector3(-.3,.0,23.2),Vector3(7.31,.0,8.52),Vector3(18.91,.0,4.86),Vector3(-13.57,.0,3.85),Vector3(-10.28,.0,-10.08)]:
		g.box(p+Vector3.UP*.85,Vector3(.135,1.70,.136),PINE)
		g.box(p+Vector3(.11,1.41,.03),Vector3(.39,.21,.057),RUST,.27)
		g.box(p+Vector3(.11,1.41,.07),Vector3(.22,.047,.045),LINEN,.27)

func _facet(p: Vector3,s: Vector3,variant: int) -> void:
	g.stone(p,s*Vector3(1.06,1.03,.96),IRON.lightened(.25),variant*8+9)
	g.stone(p-Vector3.UP*(s.y*.48-.20),Vector3(s.x,.5,s.z*1.15),OXIDE.darkened(.35),variant*5)
	var face := p+Vector3.BACK*s.z*.5
	var q := [Vector2(-.42,-.42),Vector2(.34,-.43),Vector2(.48,-.10),Vector2(.32,.33),Vector2(.09,.49),Vector2(-.32,.37),Vector2(-.49,-.06)]
	for i in q.size():
		var j := (i+1)%q.size()
		var a := face+Vector3(q[i].x*s.x,q[i].y*s.y,.013)
		var b := face+Vector3(q[j].x*s.x,q[j].y*s.y,.013)
		var center := face+Vector3(.048*s.x,.036*s.y,.125)
		var glass_ink := Color('#81aebb').lerp(Color('#466d9d'),.49+.43*sin(i*2.14+variant))
		glass_ink.a=1.0 if variant==2 else .0
		mirror.tri(a,b,center,glass_ink,Vector3.BACK)
		g.spar(a,b,.119 if variant==2 else .079,OXIDE.lightened(.08),5)
		if i in [0,2,4,6]:
			g.spar(a.lerp(center,.04),a.lerp(center,.62),.036,IRON.lightened(.07),4)
			g.box(a+Vector3.BACK*.035,Vector3.ONE*.098,EMBER.darkened(.24))
	if variant==2:
		# Loom's shuttle caught between the split mirrors, not a generic treasure chest.
		g.box(face+Vector3(1.03,-1.24,.15),Vector3(.94,.085,.29),PINE,.23)
		g.spar(face+Vector3(.69,-1.13,.205),face+Vector3(1.35,-1.13,.33),.116,PLANK,5,.25)
		for i in 5:
			g.spar(face+Vector3(.94+i*.038,-1.18,.24),face+Vector3(.94+i*.038,-1.07,.26),.023,LINEN)

func _vessel(p: Vector3,height: float,ink: Color) -> void:
	g.spar(p,p+Vector3.UP*height*.22,height*.47,ink,8,1.34)
	g.spar(p+Vector3.UP*height*.22,p+Vector3.UP*height*.72,height*.63,ink,8,.95)
	g.spar(p+Vector3.UP*height*.72,p+Vector3.UP*height,height*.61,ink,8,.67)

func _lantern(p: Vector3,scale: float) -> void:
	g.box(p+Vector3.DOWN*.20*scale,Vector3(.38,.09,.38)*scale,IRON)
	lamps.box(p,Vector3(.26,.36,.26)*scale,EMBER)
	g.box(p+Vector3.UP*.21*scale,Vector3(.39,.11,.39)*scale,BEAM)
	for x in [-1,1]:
		for z in [-1,1]:
			g.box(p+Vector3(x*.144,0,z*.144)*scale,Vector3(.04,.40,.04)*scale,IRON)
