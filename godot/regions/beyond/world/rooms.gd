extends RefCounted

const Layout = preload('res://regions/beyond/world/layout.gd')
const Geo = preload('res://regions/beyond/world/mesh.gd')
const OAK := Color('#49372e')
const WOOD := Color('#765941')
const ASH := Color('#a8926e')
const STONE := Color('#484851')
const HANDBLUE := Color('#345f6a')
const RUST := Color('#873f3d')
const CREAM := Color('#c7ad7b')
const METAL := Color('#585c64')
const BRASS := Color('#91704f')
const LIGHT := Color('#efad63')

var g: Geo
var e: Geo

func build(solid: Geo,glow: Geo) -> void:
	g=solid
	e=glow
	for id in Layout.HOUSES:
		_house(Layout.HOUSES[id],id)
	for id in Layout.PORCHES: _porch(id)
	for id in ['chest','bride_chest']:
		_chest(id)
	_bed('bed',RUST)
	_bed('child_bed',HANDBLUE)
	_bench('drip_bench')
	_bench('wake_bench')
	_bench('winding_bench')
	_hearth()
	_pottery()
	_wake()
	_loom()
	_foundry()
	_market()
	_council()
	_yards()

func _house(h: Array,id: String) -> void:
	var p: Vector2=h[0]
	var s: Vector2=h[1]
	var y: float=h[2]
	var rise: float=h[3]
	var clay:=Color(h[4])
	var shingle:=Color(h[5])
	var w: float=s.x*.5
	var z0:=p.y-s.y*.5
	var z1:=p.y+s.y*.5
	var x0:=p.x-w
	var x1:=p.x+w
	for wall in Layout.walls(h):
		g.box(wall[0],wall[1],clay)
		var q: Vector3=wall[0]
		var span: Vector3=wall[1]
		if q.y<y*.75:
			g.box(Vector3(q.x,.20,q.z),Vector3(span.x+.035,.40,span.z+.04),STONE)
			g.box(Vector3(q.x,.44,q.z),Vector3(span.x+.047,.10,span.z+.058),OAK)
			# The wall footing is rubble rather than a single concrete ribbon.
			var run:=maxf(span.x,span.z)
			var n:=maxi(2,roundi(run/.53))
			for i in n:
				var t := run*((i+.5)/n-.5)
				var skew := .07*sin(i*7.8+q.x)
				g.box(Vector3(q.x+(t if span.x>span.z else 0.),.23+skew,q.z+(t if span.z>span.x else 0.)),
					Vector3(span.x/n-.02,.13+absf(skew),span.z+.053) if span.x>span.z else Vector3(span.x+.053,.13+absf(skew),span.z/n-.02),
					STONE.lightened(.13*sin(i*2.7+q.z)))
	for side in [-1,1]:
		var z:=z1 if side==1 else z0
		var dx: float=p.x+h[6 if side==1 else 7]
		var out:=Vector3(0,0,side)
		g.tri(Vector3(x0,y,z),Vector3(x1,y,z),Vector3(p.x,y+rise,z),OAK,out)
		g.box(Vector3(p.x,y-.06,z),Vector3(s.x+.23,.16,.40),OAK)
		for d in range(-4,5):
			var x:=d*w*.20
			var tall:=rise*(1.0-absf(x)/w)
			g.box(Vector3(p.x+x,y+tall*.5,z+side*.009),Vector3(.048,tall,.061),WOOD)
		for x in [x0+.055,x1-.055,dx-Layout.DOOR*.5-.026,dx+Layout.DOOR*.5+.026]:
			g.box(Vector3(x,y*.5,z),Vector3(.13,y,.40),OAK)
		g.box(Vector3(dx,Layout.DOOR_HEIGHT+.08,z),Vector3(Layout.DOOR+.11,.16,.41),WOOD)
		g.box(Vector3(dx,.022,z),Vector3(Layout.DOOR,.044,.74),ASH)
		for x in [x0+.89,x1-.89]:
			_window(Vector3(x,1.58,z),side,clay,id in ['bell','potter','weaver','forge'])
		var medallion:=Vector3(p.x,y+rise*.47,z+side*.057)
		_diamond(medallion,Vector2(.23,.31),BRASS,out)
		_diamond(medallion+out*.008,Vector2(.12,.17),HANDBLUE if side==1 else RUST,out)
		for k in [-1,1]:
			g.span(Vector3(p.x,y+rise+.03,z),Vector3(p.x+k*(w+.52),y-.27,z),.14,ASH)
		if id=='bell' and side==1:
			g.box(Vector3(x1-.12,2.30,z+.26),Vector3(.30,.11,.44),WOOD)
			g.span(Vector3(x1-.12,2.29,z+.38),Vector3(x1-.12,1.91,z+.38),.052,METAL,6)
			_lamp(Vector3(x1-.12,1.84,z+.39),.16)
	for side in [-1,1]:
		var x: float=p.x+side*w
		g.box(Vector3(x,y-.07,p.y),Vector3(.37,.16,s.y+.08),OAK)
		for z in [z0+.16,p.y,z1-.16]:
			g.box(Vector3(x,y*.5,z),Vector3(.36,y,.17),WOOD)
		# Inside, the low panelling, pegged beam ends and blanket break the bare clay.
		if id!='forge':
			for i in range(1,ceili(s.y/.27)):
				var z:=z0+i*.26
				g.box(Vector3(x-side*.151,.70,z),Vector3(.045,.65,.25),WOOD.lerp(clay,.14+.14*sin(i*1.35)))
			g.box(Vector3(x-side*.161,1.04,p.y),Vector3(.077,.078,s.y-.21),OAK)
	var pattern := HANDBLUE if id in ['weaver','bell','forge'] else RUST
	for side in [-1,1]:
		var z: float=p.y+side*(s.y*.5+.147)
		var n:=roundi(s.x/.34)
		for i in n:
			var x:=x0+(i+.50)*s.x/n
			_diamond(Vector3(x,y-.29,z),Vector2(.092,.06),pattern,Vector3(0,0,side))
	_ceiling(p,s,y)
	if id in ['vigil','sanziana','weaver','potter']:
		_hanging(Vector3(x0+.169,1.58,p.y),pattern,1.43 if id=='weaver' else 1.10)
	var boards:=roundi(s.x/.265)
	for i in boards:
		var t:=s.x/boards
		g.box(Vector3(x0+(i+.5)*t,-.034,p.y),Vector3(t-.014,.086,s.y),WOOD.lightened(.16*sin(i*2.2+p.x)))
	_shingles(p,s,y,rise,shingle)
	if id in ['bell','potter','forge']:
		var x:=x0+1.6 if id!='forge' else x1-1.42
		var q:=Vector3(x,y+rise*.63,p.y+.8)
		g.box(q,Vector3(.78,1.56,.81),STONE)
		for i in 4:
			g.box(q+Vector3.UP*(-.52+i*.31),Vector3(.81,.057,.84),clay.darkened(.24))
		g.box(q+Vector3.UP*.82,Vector3(.99,.16,.98),OAK)

func _ceiling(p: Vector2,s: Vector2,y: float) -> void:
	var boards:=roundi(s.x/.32)
	for i in boards:
		var w:=s.x/boards
		var x:=p.x-s.x*.5+(i+.5)*w
		g.box(Vector3(x,y-.046,p.y),Vector3(w-.004,.126,s.y),OAK.lerp(WOOD,.34+.14*sin(i*2.7)))
	for k in [-.32,-.10,.10,.32]:
		var z: float=p.y+k*s.y
		g.box(Vector3(p.x,y-.154,z),Vector3(s.x,.183,.194),OAK)
		for side in [-1,1]:
			var x: float=p.x+(s.x*.5-.259)*side
			g.span(Vector3(x,y-.53,z),Vector3(x-side*.77,y-.154,z),.164,WOOD)

func _hanging(p: Vector3,tone: Color,width: float) -> void:
	g.span(p+Vector3(0,.60,-width*.54),p+Vector3(0,.60,width*.54),.077,ASH,8)
	g.box(p,Vector3(.041,1.18,width),tone)
	for i in 7:
		var z:=p.z+width*((i+.5)/7.-.5)
		for y in [-.42,-.33,0,.33,.42]:
			var q:=Vector3(p.x+.026,p.y+y,z)
			g.quad(q+Vector3.UP*.075,q+Vector3.BACK*.077,q-Vector3.UP*.075,q-Vector3.BACK*.077,CREAM,Vector3.RIGHT)
		g.span(Vector3(p.x,p.y-.58,z),Vector3(p.x+.02,p.y-.68,z+.024),.034,CREAM,4,.58)

func _porch(id: String) -> void:
	var row: Array=Layout.PORCHES[id]
	var p: Vector2=row[0]
	var s: Vector2=row[1]
	var y: float=row[2]
	var edge:=p.y+s.y*.43
	var tone:=HANDBLUE if id=='weaver' or id=='bell' else WOOD
	for side in [-1,1]:
		var x: float=p.x+s.x*.46*side
		g.box(Vector3(x,.16,edge),Vector3(.37,.32,.38),STONE)
		g.box(Vector3(x,y*.50,edge),Vector3(.23,y,.23),OAK)
		for h in [.49,.57,1.31,1.40,2.1]:
			g.box(Vector3(x,h,edge),Vector3(.25,.047,.259),ASH)
		g.span(Vector3(x,y-.64,edge),Vector3(x-side*.66,y-.04,edge),.126,WOOD)
		g.span(Vector3(x,y-.62,edge),Vector3(x,y+.08,p.y-s.y*.45),.143,WOOD)
	g.box(Vector3(p.x,y-.04,edge),Vector3(s.x,.15,.23),OAK)
	var n:=ceili(s.x/.26)
	for i in n:
		var w:=s.x/n
		var x:=p.x-s.x*.5+(i+.5)*w
		var a:=Vector3(x,y+.34,p.y-s.y*.5)
		var b:=Vector3(x,y+.05,p.y+s.y*.5)
		var v:=Vector3.RIGHT*w*.50
		g.quad(a-v,b-v,b+v,a+v,tone.darkened(.19).lightened(.15*sin(i*2.57)),Vector3.UP)
		g.quad(a+v,a-v,b-v,b+v,tone,Vector3.DOWN)
		g.box(b,Vector3(w*.93,.112,.128),ASH.lightened(.10*sin(i*1.21)))
		g.box(Vector3(x,-.022,p.y),Vector3(w-.014,.070,s.y),WOOD.lightened(.10*sin(i*1.61)))

func _window(p: Vector3,side: int,clay: Color,lit: bool) -> void:
	for k in [-1,1]:
		var q:=p+Vector3(0,0,k*(Layout.WALL*.5+.026))
		g.box(q,Vector3(.84,.92,.063),OAK)
		g.box(q+Vector3(0,-.42,k*.023),Vector3(1.05,.10,.18),ASH)
		var pane:=q+Vector3(0,0,k*.041)
		if lit:
			e.box(pane,Vector3(.60,.66,.021),LIGHT.darkened(.22 if side==k else .33))
		else:
			g.box(pane,Vector3(.60,.66,.021),HANDBLUE.lightened(.16))
		for offset in [-1,0,1]:
			g.box(q+Vector3(offset*.23,0,k*.07),Vector3(.044,.69,.038),ASH)
		g.box(q+Vector3(0,.034,k*.07),Vector3(.65,.044,.038),ASH)
		if side==k:
			for shutter in [-1,1]:
				g.box(q+Vector3(shutter*.57,0,k*.013),Vector3(.25,.78,.08),HANDBLUE.lerp(clay,.14),.12*shutter)
				g.box(q+Vector3(shutter*.57,.21,k*.065),Vector3(.25,.041,.04),ASH)

func _shingles(p: Vector2,s: Vector2,y: float,rise: float,tone: Color) -> void:
	var w:=s.x*.5+.56
	var len:=s.y+1.12
	for side in [-1,1]:
		var a := Vector3(p.x,y+rise,p.y-len*.5)
		var b := Vector3(p.x+w*side,y-.26,p.y-len*.5)
		var rows:=ceili(w/.49)
		var columns:=ceili(len/.44)
		var dz:=len/columns
		g.quad(a,b,b+Vector3.BACK*len,a+Vector3.BACK*len,tone,Vector3.UP)
		for i in rows:
			var v:=a.lerp(b,float(i)/rows)+Vector3.UP*.045
			var u:=a.lerp(b,float(i+1)/rows)+Vector3.UP*.069
			for j in range(-1,columns):
				var slot:=j+(i%2)*.5
				var l:=clampf(slot*dz,0.,len)
				var r:=clampf((slot+.96)*dz,0.,len)
				if r<=l: continue
				var shade:=.12*sin(i*3.1+j*6.86+p.x)+.05*cos(j*.69)
				g.quad(v+Vector3.BACK*l,u+Vector3.BACK*l,u+Vector3.BACK*r,v+Vector3.BACK*r,tone.lightened(shade),Vector3.UP)
				g.quad(u+Vector3.BACK*l,u+Vector3.BACK*r,u+Vector3.BACK*r-Vector3.UP*.055,u+Vector3.BACK*l-Vector3.UP*.055,tone.darkened(.24),Vector3(side,0,0))
	g.span(Vector3(p.x,y+rise+.11,p.y-len*.52),Vector3(p.x,y+rise+.11,p.y+len*.52),.16,OAK,6)

func _diamond(p: Vector3,s: Vector2,tone: Color,out := Vector3.BACK) -> void:
	var up:=Vector3.UP if out==Vector3.BACK or out==Vector3.FORWARD else Vector3.BACK
	g.quad(p+up*s.y,p+Vector3.RIGHT*s.x,p-up*s.y,p-Vector3.RIGHT*s.x,tone,out)

func _runner(p: Vector3,s: Vector2,tone: Color) -> void:
	g.box(p,Vector3(s.x,.018,s.y),tone)
	for k in [-1,1]:
		g.box(p+Vector3(s.x*.42*k,.012,0),Vector3(.037,.013,s.y),CREAM)
	for i in range(-3,4):
		var q:=p+Vector3(0,.026,i*s.y*.127)
		_diamond(q,Vector2(s.x*.30,s.y*.061),CREAM,Vector3.UP)
		_diamond(q+Vector3.UP*.001,Vector2(s.x*.22,s.y*.038),tone.darkened(.34),Vector3.UP)

func _lamp(p: Vector3,r: float) -> void:
	g.lathe(p,[Vector2.ZERO,Vector2(r*.78,.01),Vector2(r,.055),Vector2(r*.71,.11),Vector2(r*.19,.095)],BRASS,9)
	e.stone(p+Vector3.UP*.143,Vector3(r*.54,.17,r*.48),Color('#ffc379'),1.4)

func _bench(id: String) -> void:
	var p: Vector3=Layout.FIT[id][0]
	var s: Vector3=Layout.FIT[id][1]
	g.box(Vector3(p.x,s.y-.081,p.z),Vector3(s.x,.159,s.z),WOOD)
	for k in [-1,1]:
		var off:=Vector3(k*s.x*.39,0,0) if s.x>s.z else Vector3(0,0,k*s.z*.39)
		g.box(p+off,Vector3(.27,s.y,s.z*.85) if s.x>s.z else Vector3(s.x*.85,s.y,.25),OAK)

func _worktable(id: String,tone := WOOD) -> void:
	var p: Vector3=Layout.FIT[id][0]
	var s: Vector3=Layout.FIT[id][1]
	for x in [-1,1]:
		for z in [-1,1]:
			g.box(p+Vector3(x*s.x*.39,-.06,z*s.z*.35),Vector3(.135,s.y-.13,.136),OAK)
	for i in 5:
		g.box(p+Vector3(0,s.y*.5-.065,(i-2)*s.z*.2),Vector3(s.x,.13,s.z*.198),tone.lightened(.08*sin(i*3.71)))
	g.box(p+Vector3(0,-.039,0),Vector3(s.x*.72,.14,.115),WOOD)

func _chest(id: String) -> void:
	var p: Vector3=Layout.FIT[id][0]
	var s: Vector3=Layout.FIT[id][1]
	g.box(p+Vector3.DOWN*.026,s-Vector3.UP*.054,OAK)
	g.box(p+Vector3.UP*(s.y*.5-.07),Vector3(s.x+.045,.13,s.z+.041),HANDBLUE)
	for k in [-1,1]:
		g.box(p+Vector3(k*s.x*.36,0,0),Vector3(.057,s.y,s.z+.050),BRASS)
		_diamond(p+Vector3(k*s.x*.17,.025,s.z*.5+.002),Vector2(.115,.12),CREAM)
	g.box(p+Vector3(0,.13,s.z*.5+.011),Vector3(.18,.16,.04),BRASS)

func _bed(id: String,tone: Color) -> void:
	var p: Vector3=Layout.FIT[id][0]
	var s: Vector3=Layout.FIT[id][1]
	g.box(p+Vector3.DOWN*.02,Vector3(s.x,.19,s.z),OAK)
	g.box(p+Vector3.UP*.13,Vector3(s.x-.07,.165,s.z-.08),CREAM)
	for a in [-1,1]:
		for b in [-1,1]:
			g.box(Vector3(p.x+a*s.x*.43,s.y*.5,p.z+b*s.z*.44),Vector3(.119,s.y,.109),ASH)
	g.box(p+Vector3(0,.25,-s.z*.31),Vector3(s.x*.73,.14,s.z*.20),Color('#c7c1ae'))
	_runner(p+Vector3(0,.23,s.z*.12),Vector2(s.x*.94,s.z*.67),tone)

func _hearth() -> void:
	var p: Vector3=Layout.FIT.hearth[0]
	var s: Vector3=Layout.FIT.hearth[1]
	g.box(Vector3(p.x,.29,p.z),Vector3(s.x,.58,s.z),STONE)
	for z in [-1,1]:
		g.box(Vector3(p.x,.96,p.z+z*.66),Vector3(s.x,.79,.43),STONE.lightened(.06))
	g.box(Vector3(p.x-.18,1.36,p.z),Vector3(s.x+.17,.20,s.z+.02),STONE)
	g.box(Vector3(p.x-.44,1.82,p.z),Vector3(.50,.90,.94),STONE)
	g.box(Vector3(p.x+.05,.82,p.z),Vector3(.56,.49,1.01),Color('#272937'))
	for i in 5:
		var a:=Vector3(p.x+.41+i*.040,.61,p.z+.59*sin(i*5.12))
		g.span(a,a+Vector3(-.25,.04,.45*cos(i)),.132,OAK,6)
		e.stone(a+Vector3.UP*.05,Vector3(.13,.11,.28),Color('#b5593c').lightened(.1*cos(i)),i)
	g.lathe(Vector3(p.x+.19,1.48,p.z+.46),[Vector2(.15,0),Vector2(.25,.08),Vector2(.20,.29),Vector2(.14,.31),Vector2(.10,.29),Vector2(.15,.16)],STONE)
	_runner(Vector3(-16.76,.018,10.48),Vector2(1.51,2.46),HANDBLUE)

func _jar(p: Vector3,r: float,tone: Color,shape := 1.0) -> void:
	var profile := [Vector2(.63,0),Vector2(.79,.12),Vector2(1,.51),Vector2(.91,.76),Vector2(.52,1.0),Vector2(.68,1.05),Vector2(.49,1.08),Vector2(.45,.94),Vector2(0,.60)]
	for i in profile.size(): profile[i]*=Vector2(r,r*shape)
	g.lathe(p,profile,tone)

func _pottery() -> void:
	_worktable('potter_bench',ASH)
	var p: Vector3=Layout.FIT.wheel[0]
	g.lathe(Vector3(p.x,.1,p.z),[Vector2(.54,0),Vector2(.54,.075),Vector2(.14,.12),Vector2(.14,.49),Vector2(.51,.52),Vector2(.51,.588),Vector2(0,.59)],WOOD)
	_jar(Vector3(p.x,.69,p.z),.27,RUST)
	for i in 7:
		_jar(Vector3(-14.18+.31*sin(i*5.3),.884,-11.89+i*.31),.11+.073*(i%3),RUST.lightened(.12*(i%4)),.36+(i%3)*.84)
	for y in [.82,1.22]:
		g.box(Vector3(-20.67,y,-8.32),Vector3(.41,.069,2.1),WOOD)
		for i in 6:
			var p0:=Vector3(-20.64,y+.039,-9.20+i*.35)
			_jar(p0,.117+.024*(i%4),clay_tone(i),.47+.44*(i%3))
	var q: Vector3=Layout.FIT.kiln[0]
	g.lathe(Vector3(q.x,0,q.z),[Vector2(.89,0),Vector2(.88,.52),Vector2(.83,1.15),Vector2(.64,1.5),Vector2(.46,1.68),Vector2(.40,1.95),Vector2(.28,1.95),Vector2(.26,1.63)],Color('#77605a'),16)
	g.box(Vector3(q.x,.48,q.z+.87),Vector3(.65,.45,.13),STONE)
	for i in 3:
		g.box(Vector3(q.x-.4+.4*i,.72,q.z+.83),Vector3(.28,.11,.23),RUST)

func clay_tone(i: int) -> Color:
	return RUST.lerp(CREAM,.23*(i%4)) if i%2==0 else HANDBLUE.lightened(.12*(i%3))

func _wake() -> void:
	_worktable('wake_table',ASH)
	_runner(Vector3(-10.99,.757,-17.29),Vector2(.66,2.19),RUST)
	for i in 4:
		var p:=Vector3(-10.97,.776,-18.04+i*.46)
		g.lathe(p,[Vector2(.095,0),Vector2(.14,.069),Vector2(.12,.084),Vector2(.10,.052),Vector2(0,.043)],CREAM,9)
		if i in [0,2]:
			g.box(p+Vector3.UP*.16,Vector3(.072,.18,.074),CREAM)
			e.stone(p+Vector3.UP*.275,Vector3(.061,.098,.061),LIGHT,i)
	_runner(Vector3(-8.66,.018,-16.26),Vector2(1.65,2.71),HANDBLUE)

func _loom() -> void:
	# The blue thread seen in the well hangs on the bridge-facing doorpost.
	g.span(Vector3(7.43,1.93,-7.03),Vector3(7.36,1.15,-7.03),.055,HANDBLUE,5)
	g.span(Vector3(7.43,1.93,-7.03),Vector3(7.63,1.33,-7.03),.045,HANDBLUE,5)
	_worktable('table')
	_runner(Vector3(5.71,.931,-9.22),Vector2(.61,1.46),HANDBLUE)
	g.span(Vector3(6.11,.961,-9.14),Vector3(6.69,.955,-8.92),.107,ASH,5,.47)
	_lamp(Vector3(5.6,.933,-9.74),.13)
	for i in 3:
		var spool := Vector3(6.42+.04*i,.94,-9.83+i*.17)
		var wool: Color = [HANDBLUE, RUST, CREAM][i]
		g.lathe(spool,[Vector2(.062,0),Vector2(.058,.024),Vector2(.058,.095),Vector2(.066,.113)],ASH,8)
		for turn in 5:
			g.lathe(spool+Vector3.UP*(.023+turn*.015),[Vector2(.061,0),Vector2(.069,.007),Vector2(.061,.015)],wool,8)
	var p: Vector3=Layout.FIT.loom[0]
	for x in [-1,1]:
		g.box(Vector3(p.x+1.18*x,1.09,p.z),Vector3(.15,2.16,.16),OAK)
		g.box(Vector3(p.x+1.18*x,.125,p.z),Vector3(.23,.21,1.15),WOOD)
		g.span(Vector3(p.x+1.18*x,1.33,p.z),Vector3(p.x+1.18*x,.2,p.z+.54),.107,ASH)
	for y in [.47,.93,1.97]:
		g.box(Vector3(p.x,y,p.z),Vector3(2.6,.13,.14),WOOD)
	for i in 65:
		var x:=p.x-.94+i*.029
		g.span(Vector3(x,.69,p.z+.12),Vector3(x,1.94,p.z+.12),.012,CREAM.lerp(RUST,float(i%7)/14.),3)
	var t:=p+Vector3(0,-.2,.142)
	g.box(t,Vector3(1.87,.52,.021),RUST)
	for i in range(-4,5):
		_diamond(t+Vector3(i*.202,0,.017),Vector2(.103,.13),CREAM)
		_diamond(t+Vector3(i*.202,0,.019),Vector2(.066,.081),HANDBLUE)
	for i in 4:
		var a:=Vector3(13.45,.75,-10.45+i*.58)
		g.lathe(a,[Vector2(.11,0),Vector2(.11,.047),Vector2(.067,.10),Vector2(.067,.216),Vector2(.11,.26),Vector2(.04,.275)],CREAM.lerp(RUST,float(i)*.27),8)

func _foundry() -> void:
	var p: Vector3=Layout.FIT.anvil[0]
	g.lathe(Vector3(p.x,0,p.z),[Vector2(.42,.0),Vector2(.36,.57),Vector2(0,.57)],WOOD,9)
	g.box(Vector3(p.x,.74,p.z),Vector3(1.07,.33,.36),METAL)
	g.span(Vector3(p.x+.32,.83,p.z),Vector3(p.x+.70,.83,p.z),.37,METAL,5,.09)
	g.box(Vector3(p.x-.21,.921,p.z-.14),Vector3(.50,.036,.055),BRASS)
	var q: Vector3=Layout.FIT.furnace[0]
	g.lathe(Vector3(q.x,.16,q.z),[Vector2(.73,0),Vector2(.72,.72),Vector2(.64,1.05),Vector2(.41,1.42),Vector2(.33,2.15),Vector2(0,2.16)],STONE,12)
	g.box(q+Vector3(0,-.45,.646),Vector3(.52,.39,.118),OAK)
	e.box(q+Vector3(0,-.46,.709),Vector3(.36,.21,.02),Color('#d86f46'))
	bell(g,Vector3(17.91,.39,-13.92),.62,BRASS)
	g.box(Vector3(17.91,.14,-13.92),Vector3(1.48,.28,1.48),WOOD)

static func bell(geo: Geo,p: Vector3,r: float,tone: Color,inverted := false) -> void:
	var sign_y := -1. if inverted else 1.
	var profile := [Vector2(.94,0),Vector2(1,.08),Vector2(.84,.15),Vector2(.67,.34),Vector2(.59,.83),Vector2(.51,1.08),Vector2(.31,1.18),Vector2(.26,1.28),Vector2(0,1.29)]
	for i in profile.size(): profile[i]*=Vector2(r,r*sign_y)
	geo.lathe(p,profile,tone,24)
	geo.lathe(p,[Vector2(.94*r,0),Vector2(.84*r,.045*r*sign_y),Vector2(.63*r,.53*r*sign_y),Vector2(.39*r,.98*r*sign_y),Vector2(0,1.01*r*sign_y)],tone.darkened(.5),24)

func _market() -> void:
	_worktable('pears')
	for p: Vector3 in Layout.STALL_POSTS:
		g.box(p+Vector3.UP*1.25,Vector3(.13,2.5,.13),OAK)
		g.span(p+Vector3(0,1.84,0),p+Vector3(-signf(p.x-11.36)*.52,2.41,0),.084,WOOD)
	for i in 13:
		var x:=9.34+i*.31
		var l:=Vector3(x,2.37,10.88)
		var m:=l+Vector3(0,.32,.88)
		var r:=l+Vector3(0,-.015,1.76)
		var tone:=RUST if i%2==0 else CREAM.darkened(.06)
		for side in [-1,1]:
			var a:=l if side==-1 else r
			var d:=Vector3.RIGHT*.309
			g.quad(a,a+d,m+d,m,tone,Vector3.UP)
			g.quad(a,a+d,m+d,m,tone.darkened(.25),Vector3.DOWN)
		g.tri(r,r+Vector3.RIGHT*.31,r+Vector3(.15,-.127,.014),tone,Vector3.BACK)
	for i in 13:
		var x:=10.37+i*.16
		var z:=11.72+.24*sin(i*4.18)
		var p:=Vector3(x,1.34+.012*(i%3),z)
		g.stone(p,Vector3(.145,.195,.144),Color('#bdad62').lerp(Color('#8b984d'),float(i%5)/5.),i)
		g.span(p+Vector3.UP*.08,p+Vector3(.025,.146,0),.026,OAK,4)
	var p: Vector3=Layout.FIT.cart[0]
	var s: Vector3=Layout.FIT.cart[1]
	for i in 7:
		g.box(Vector3(p.x,p.y-.09,p.z+(i-3)*s.z/8.),Vector3(s.x,.131,s.z/8.-.012),WOOD.lightened(.11*sin(i*3.7)))
	for side in [-1,1]:
		var center:=p+Vector3(0,.08,side*.84)
		g.box(p+Vector3(0,.21,side*.74),Vector3(s.x,.36,.078),OAK)
		for i in 16:
			var a:=Vector3(cos(i*TAU/16)*.59,sin(i*TAU/16)*.59,0)
			var b:=Vector3(cos((i+1)*TAU/16)*.59,sin((i+1)*TAU/16)*.59,0)
			g.span(center+a,center+b,.117,OAK,5)
			if i%2==0: g.span(center+a,center,.068,ASH)

func _council() -> void:
	for id in ['oak_seat','alder_seat']:
		var p: Vector3=Layout.FIT[id][0]
		var tone:=WOOD if id=='oak_seat' else HANDBLUE.darkened(.27)
		g.box(p+Vector3.DOWN*.14,Vector3(.77,.12,.79),tone)
		g.box(p+Vector3(0,.097,-.31),Vector3(.71,.71,.112),tone)
		for side in [-1,1]:
			for z in [-1,1]:
				g.box(Vector3(p.x+side*.30,.23,p.z+z*.30),Vector3(.13,.44,.13),OAK)
			g.box(p+Vector3(side*.31,.07,-.04),Vector3(.12,.113,.65),ASH)
		_diamond(p+Vector3(0,.22,-.244),Vector2(.185,.199),BRASS)
	_worktable('parley',ASH)
	_bench('parley_seat')
	_runner(Vector3(0,.875,-17.69),Vector2(.59,1.20),HANDBLUE)
	for x in [-1.47,1.47]:
		_lamp(Vector3(x,.875,-17.55),.16)
		_jar(Vector3(x*.78,.86,-17.88),.12,RUST,.43)

func _yards() -> void:
	var pile: Vector3=Layout.FIT.woodpile[0]
	for j in 3:
		for i in 5-j:
			var p:=Vector3(pile.x,.13+j*.20,pile.z+(i-2+j*.5)*.24)
			g.span(p-Vector3.RIGHT*.39,p+Vector3.RIGHT*.33,.235,OAK.lightened(.13*sin(i*5.+j)),7)
			g.span(p-Vector3.RIGHT*.404,p-Vector3.RIGHT*.39,.212,ASH,7)
	_worktable('cart_bench',ASH)
	var cart: Vector3=Layout.FIT.cart_bench[0]
	g.span(cart+Vector3(-.26,.45,-.66),cart+Vector3(-.29,.49,.59),.095,OAK)
	g.span(cart+Vector3(.07,.46,-.58),cart+Vector3(.14,.46,-.11),.063,METAL)
	g.box(cart+Vector3(.15,.505,-.61),Vector3(.19,.132,.13),METAL)
	for i in 4:
		g.span(cart+Vector3(-.18+i*.105,.478,.13),cart+Vector3(-.18+i*.105,.46,.58),.075,WOOD)
	var wheel: Vector3=Layout.FIT.rogue_wheel[0]
	for i in 18:
		var a:=Vector3(cos(i*TAU/18),sin(i*TAU/18),0)*.503
		var b:=Vector3(cos((i+1)*TAU/18),sin((i+1)*TAU/18),0)*.503
		g.span(wheel+a,wheel+b,.12,OAK,5)
		if i%3==0: g.span(wheel+a,wheel,.071,ASH)
	g.span(wheel+Vector3.FORWARD*.17,wheel+Vector3.BACK*.18,.161,WOOD,9)
	var clay_shelf: Vector3=Layout.FIT.clay_shelf[0]
	for y in [.36,.73,1.07]:
		g.box(Vector3(clay_shelf.x,y,clay_shelf.z),Vector3(1.40,.061,.46),WOOD)
		for i in 4:
			_jar(Vector3(clay_shelf.x-.52+i*.34,y+.033,clay_shelf.z),.14,clay_tone(i),.41+(i%3)*.56)
	for i in [-1,1]:
		g.box(clay_shelf+Vector3(i*.66,-.05,0),Vector3(.101,1.14,.42),OAK)
