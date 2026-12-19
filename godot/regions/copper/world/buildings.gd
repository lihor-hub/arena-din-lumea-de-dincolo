extends RefCounted

const Batch = preload('res://regions/copper/world/mesh.gd')
const OAK := Color('#51392b')
const BEAM := Color('#785136')
const REED := Color('#a88859')
const PLASTER := Color('#d1bd94')
const LIME := Color('#a5957b')
const SLAG := Color('#443838')
const IRON := Color('#4e4b46')
const COPPER := Color('#bf8050')
const VERDIGRIS := Color('#557971')
const CLOT := Color('#985745')
var g: Batch
var flame: Batch
var rng := RandomNumberGenerator.new()

func build(solid: Batch, embers: Batch) -> void:
	g=solid
	flame=embers
	rng.seed=34109
	_namehouse()
	_odaia()
	_tollhouse()
	_foundry()
	_work_porch()
	_tow_shed()

func _tint(col: Color, amount := .07) -> Color:
	return col.lightened(rng.randf()*amount) if rng.randf()<.5 else col.darkened(rng.randf()*amount)

func _stone(p: Vector3, width: float, height: float, depth: float, along_x: bool, ink: Color, courses := 5) -> void:
	var step := height/courses
	for y in courses:
		var blocks := maxi(2,roundi(width/.91)+y%2)
		var w := width/blocks
		for i in blocks:
			var d := (i+.5)*w-width*.5
			var u := Vector3(d,0,0) if along_x else Vector3(0,0,d)
			var size := Vector3(w-.022,step-.020,depth+rng.randf_range(-.035,.035))
			if not along_x: size=Vector3(size.z,size.y,size.x)
			g.box(p+u+Vector3.UP*(y+.5)*step,size,_tint(ink,.18))

func _woven(p: Vector3, width: float, height: float, along_x: bool, washed: bool) -> void:
	var d := Vector3.RIGHT if along_x else Vector3.BACK
	var n := Vector3.BACK if along_x else Vector3.RIGHT
	g.box(p+Vector3.UP*.16,Vector3(width,.32,.28) if along_x else Vector3(.28,.32,width),LIME)
	g.box(p+Vector3.UP*((height+.32)*.5),Vector3(width-.04,height-.32,.18) if along_x else Vector3(.18,height-.32,width-.04),PLASTER if washed else REED.darkened(.13))
	for i in maxi(2,roundi(width/.21)):
		var k := -.5+(i+.5)/maxf(2,roundf(width/.21))
		for s: int in [-1,1]:
			var u := p+d*(width*k)+n*s*.096
			g.beam(u+Vector3.UP*.36,u+Vector3.UP*(height-.15),.026,_tint(PLASTER if washed else REED,.27))
	for h: float in [.40,.81,1.22,height-.27,height]:
		for s: int in [-1,1]:
			var u := p+Vector3.UP*h+n*.13*s
			g.beam(u-d*width*.5,u+d*width*.5,.085,BEAM if h>.6 else OAK)
	for side in [-1,1]: _post(p+d*(width*.5*side),height+.10,.20)

func _post(p: Vector3, h: float, w := .26, ink := OAK) -> void:
	g.box(p+Vector3.UP*.084,Vector3(w+.14,.168,w+.14),LIME.darkened(.18))
	g.box(p+Vector3.UP*(h*.5+.09),Vector3(w,h-.14,w),ink)
	g.box(p+Vector3.UP*(h-.17),Vector3(w+.10,.13,w+.10),BEAM)

func _roof(x: float, z: float, w: float, d: float, eave: float, rise: float, color: Color, thatch := false) -> void:
	# Tapered bands give shadows under each row of shingles, not a featureless slab.
	var top := eave+rise
	var ridge_a := Vector3(x-w*.5,top,z)
	var ridge_b := Vector3(x+w*.5,top,z)
	for side: int in [-1,1]:
		var a := Vector3(x-w*.5,eave,z+d*.5*side)
		var b := Vector3(x+w*.5,eave,z+d*.5*side)
		g.quad(a,b,ridge_b,ridge_a,color.darkened(.34),Vector3.UP)
		g.quad(a-Vector3.UP*.12,b-Vector3.UP*.12,ridge_b-Vector3.UP*.15,ridge_a-Vector3.UP*.15,OAK,Vector3.DOWN)
		g.beam(a,b,.12,BEAM)
		var rows := maxi(5,roundi(d*.5/.43))
		for row in rows:
			var t0 := float(row)/rows
			var t1 := minf(1.0,(row+1.17)/rows)
			var count := maxi(5,roundi(w/(.70 if thatch else .49))+row%2)
			for i in count:
				var k0 := float(i)/count
				var k1 := float(i+1)/count-.04/count
				var up := Vector3.UP*(.115 if thatch else .074)
				var lo := a.lerp(b,k0).lerp(ridge_a.lerp(ridge_b,k0),t0)
				var hi := a.lerp(b,k1).lerp(ridge_a.lerp(ridge_b,k1),t0)
				var q := a.lerp(b,k1).lerp(ridge_a.lerp(ridge_b,k1),t1)
				var p := a.lerp(b,k0).lerp(ridge_a.lerp(ridge_b,k0),t1)
				var c := _tint(color,.18)
				g.quad(lo+up,hi+up,q+up*.40,p+up*.40,c,Vector3.UP)
				g.quad(lo,hi,hi+up,lo+up,c.darkened(.27),Vector3.BACK*side)
				if thatch and i%3==0: g.beam(lo+up, p+up*.48,.023,c.lightened(.20))
		for edge in [0,1]:
			var start := a if edge==0 else b
			var end := ridge_a if edge==0 else ridge_b
			g.beam(start,end,.145,OAK)
			g.tri(start,end,Vector3(end.x,eave,z),color.darkened(.29),Vector3.RIGHT*(edge*2-1))
	g.taper(ridge_a+Vector3.UP*.063,ridge_b+Vector3.UP*.063,.122,.122,7,color.darkened(.19))
	for j in range(1,roundi(w)):
		var r := Vector3(x-w*.5+j,eave-.15,z)
		g.beam(r-Vector3.BACK*d*.46,r+Vector3.BACK*d*.46,.14,OAK)

func _floorboards(x: float, z: float, w: float, d: float, shade := BEAM) -> void:
	var steps := roundi(w/.29)
	for i in steps:
		var step := w/steps
		g.box(Vector3(x-w*.5+step*(i+.5),.004,z),Vector3(step-.018,.023,d),_tint(shade,.17))

func _table(p: Vector3, w: float, d: float, h: float, timber := OAK) -> void:
	for dx in [-1,1]:
		for dz in [-1,1]:
			var a := p+Vector3(dx*(w*.5-.16),0,dz*(d*.5-.10))
			g.box(a+Vector3.UP*(h*.5),Vector3(.14,h,.14),timber)
	for k in 5:
		g.box(p+Vector3(0,h,d*(k-2)/5.0),Vector3(w,.11,d/5.0-.005),_tint(timber,.18))
	g.beam(p+Vector3(-w*.45,h*.41,0),p+Vector3(w*.45,h*.41,0),.125,timber)

func _pot(p: Vector3, r: float, h: float, ink: Color) -> void:
	g.taper(p,p+Vector3.UP*h*.22,r*.68,r,10,ink)
	g.taper(p+Vector3.UP*h*.22,p+Vector3.UP*h*.72,r,r*.75,10,ink,false)
	g.taper(p+Vector3.UP*h*.72,p+Vector3.UP*h,r*.63,r*.66,10,ink.lightened(.10),false)
	g.taper(p+Vector3.UP*h*.88,p+Vector3.UP*h*.9,r*.55,r*.55,10,ink.darkened(.65))

func _namehouse() -> void:
	_floorboards(-17,11.3,7.6,8.05,Color('#75604c'))
	_woven(Vector3(-17,0,7.1),7.6,3.16,true,true)
	_woven(Vector3(-20.8,0,11.3),8.37,3.16,false,true)
	_woven(Vector3(-13.2,0,8),1.95,3.16,false,true)
	_woven(Vector3(-13.2,0,13.12),4.98,3.16,false,true)
	_woven(Vector3(-19.89,0,15.48),1.81,3.16,true,true)
	_woven(Vector3(-13.92,0,15.48),1.44,3.16,true,true)
	_roof(-17,11.3,8.85,9.3,3.37,1.43,REED,true)
	for side: int in [-1,1]:
		var x := -17+side*2.08
		_post(Vector3(x,0,15.43),3.29,.21,VERDIGRIS)
		g.beam(Vector3(x,2.24,15.49),Vector3(x+side*.8,3.15,15.49),.17,VERDIGRIS)
	g.box(Vector3(-17,3.08,15.53),Vector3(4.35,.20,.27),VERDIGRIS)
	g.box(Vector3(-16.3,1.58,7.31),Vector3(6.18,1.36,.18),OAK)
	for row in 3:
		for i in 12:
			if (row*17+i*3)%11==1: continue
			var p := Vector3(-19.1+i*.5,1.15+row*.43,7.48)
			g.box(p,Vector3(.42,.28,.036),_tint(COPPER if (i+row)%4 else VERDIGRIS,.25))
			for k in 4:
				var mark := p+Vector3(-.14+k*.074,-.028+(k%2)*.018,.021)
				g.box(mark,Vector3(.016,.095-k%3*.021,.009),OAK,(k-1.0)*.05)
	_table(Vector3(-18.61,0,10.6),2.0,1.5,.92)
	_table(Vector3(-16.25,0,11.1),1.76,1.05,1.03,BEAM)
	for i in 5:
		g.box(Vector3(-18.58+i*.12,.979+i*.021,10.6),Vector3(.71,.03,.43),_tint(COPPER,.24),i*.13)
	for row in 2:
		for i in 4:
			g.box(Vector3(-19.38+i*.26,.99,10.15+row*.26),Vector3(.21,.006,.20),Color('#525145'))
	g.box(Vector3(-16.12,1.10,11.02),Vector3(.42,.02,.57),VERDIGRIS,.16)
	g.beam(Vector3(-16.70,1.13,11.06),Vector3(-16.52,1.16,11.36),.065,IRON)
	_pot(Vector3(-20.08,.015,8.2),.34,.53,CLOT)
	_pot(Vector3(-19.55,.015,7.8),.24,.43,IRON)
	_lantern(Vector3(-15.53,2.17,7.54))

func _odaia() -> void:
	_floorboards(-8.1,10.8,5.04,5.35,Color('#765f45'))
	_woven(Vector3(-8.1,0,8.04),5.27,2.94,true,false)
	_woven(Vector3(-5.6,0,10.75),5.42,2.94,false,false)
	_woven(Vector3(-10.6,0,8.40),.72,2.94,false,false)
	_woven(Vector3(-10.6,0,12.65),1.64,2.94,false,false)
	_post(Vector3(-8.15,0,13.52),2.96,.21)
	_roof(-8.1,10.78,5.85,6.1,3.18,1.12,Color('#a8905b'),true)
	_table(Vector3(-6.48,0,11.62),1.31,2.02,.52)
	g.box(Vector3(-6.48,.65,11.62),Vector3(1.29,.26,1.99),Color('#caab77'))
	g.box(Vector3(-6.48,.82,11.03),Vector3(1.06,.12,.43),PLASTER)
	g.box(Vector3(-6.48,.80,12.04),Vector3(1.30,.07,1.07),CLOT)
	for i in 8:
		g.box(Vector3(-6.48,.839,11.6+i*.117),Vector3(1.28,.012,.033),REED.lightened(.18) if i%2 else OAK)
	for i in 8:
		g.box(Vector3(-9.24,.021,11.31+i*.155),Vector3(.98,.017,.155),_tint(CLOT if i%3 else OAK,.19))
	g.box(Vector3(-7.88,.94,8.24),Vector3(2.42,.09,.38),OAK)
	for i in [0,1,3,4,5]: _pot(Vector3(-8.85+i*.40,.99,8.25),.095+i*.008,.18+fmod(i*.06,.2),VERDIGRIS if i%2 else CLOT)
	var cup := Vector3(-8.10,.99,8.25)
	g.taper(cup,cup+Vector3.UP*.23,.115,.147,12,VERDIGRIS,false)
	g.taper(cup+Vector3.UP*.23,cup+Vector3.UP*.218,.129,.124,12,VERDIGRIS.darkened(.26),false)
	for i in 8:
		var a := i*PI/8
		var b := (i+1)*PI/8
		var handle := cup+Vector3(0,.122,.115)
		g.beam(handle+Vector3(0,cos(a)*.078,sin(a)*.092),handle+Vector3(0,cos(b)*.078,sin(b)*.092),.03,VERDIGRIS.lightened(.11))
	for i in 6:
		g.taper(Vector3(-9.6+i*.12,1.63,8.20),Vector3(-9.58+i*.12,2.09,8.27),.06,.036,5,REED)
	# Cloth drying above the bed, painted from the room palette rather than lit as a clue.
	g.beam(Vector3(-5.79,1.98,10.64),Vector3(-5.79,1.98,12.58),.059,OAK)
	for i in 11:
		var edge := 1.53+.04*sin(i*.58)
		var z := 10.77+i*.164
		g.box(Vector3(-5.82,(1.98+edge)*.5,z),Vector3(.048,1.98-edge,.165),CLOT if i%5!=0 else VERDIGRIS)
		for y in [1.77,1.68]:
			g.box(Vector3(-5.851,y,z),Vector3(.009,.029,.165),REED.lightened(.19))
	_lantern(Vector3(-8.14,2.10,13.35))

func _tollhouse() -> void:
	_stone(Vector3(-17.55,0,-17.35),7.2,3.23,.44,true,LIME,8)
	_stone(Vector3(-14.15,0,-13.75),7.4,3.23,.45,false,LIME,8)
	_stone(Vector3(-21,0,-16.2),2.35,3.23,.45,false,LIME,8)
	_stone(Vector3(-21,0,-10.65),1.22,3.23,.45,false,LIME,8)
	_post(Vector3(-14.15,0,-10.22),3.43,.34)
	_roof(-17.55,-13.75,8.15,8.05,3.42,1.65,Color('#766151'))
	for side in [-1,1]:
		g.beam(Vector3(-17.55+side*2.85,2.24,-10.32),Vector3(-17.55+side*1.72,3.21,-10.32),.22,OAK)
	_table(Vector3(-17.8,0,-15.5),2.72,1.64,.94)
	_table(Vector3(-15.27,0,-13.93),.87,2.15,1.0)
	g.box(Vector3(-17.5,1.009,-15.16),Vector3(.77,.025,.5),PLASTER,.12)
	for i in 8:
		g.box(Vector3(-17.52,1.023,-15.32+i*.047),Vector3(.60,.004,.014),Color('#86745d'),.12)
	for i in 5:
		g.beam(Vector3(-15.25,1.08,-14.72+i*.32),Vector3(-15.33,1.08,-14.51+i*.32),.055,REED)
	for j in 3:
		var y := .8+j*.56
		g.box(Vector3(-17.9,y,-17.02),Vector3(4.16,.11,.44),BEAM)
		for i in 8:
			if (j+i)%7==0: continue
			g.box(Vector3(-19.60+i*.53,y+.19,-17.02),Vector3(.30,.27+i*.019,.32),_tint(CLOT if (i+j)%3 else VERDIGRIS,.2),i*.074)
	_lantern(Vector3(-18.81,2.19,-17.0))

func _foundry() -> void:
	_stone(Vector3(15.55,0,-18.48),13.3,3.82,.60,true,SLAG.lightened(.14),9)
	_stone(Vector3(9.14,0,-14.92),7.0,3.82,.46,false,LIME.darkened(.16),8)
	_stone(Vector3(22.05,0,-15.24),6.34,3.82,.48,false,LIME.darkened(.15),8)
	for x: float in [9.25,21.9]:
		_post(Vector3(x,0,-8.7),4.06,.5)
		g.beam(Vector3(x,2.52,-8.7),Vector3(x+signf(15.5-x)*1.48,4.0,-8.7),.28,BEAM)
		g.beam(Vector3(x,2.6,-8.76),Vector3(x,4.0,-9.96),.25,BEAM)
	g.beam(Vector3(9.1,4.0,-8.7),Vector3(22.2,4.0,-8.7),.42,OAK)
	_roof(15.6,-13.5,14.1,10.81,4.08,1.83,Color('#674646'))
	for x in [16.4,19.3]:
		_stone(Vector3(x,2.05,-16.7),1.24,6.01,1.27,true,SLAG,18)
		g.box(Vector3(x,7.84,-16.7),Vector3(1.47,.26,1.48),COPPER.darkened(.22))
		g.box(Vector3(x,8.0,-16.7),Vector3(1.07,.10,1.06),SLAG.darkened(.59))
	_furnace(17.85,-15.6)
	_table(Vector3(13.45,0,-12.4),2.32,1.04,1.04,BEAM)
	g.box(Vector3(12.69,1.15,-12.40),Vector3(.46,.13,.33),IRON)
	g.taper(Vector3(13.92,1.16,-12.38),Vector3(14.36,1.16,-12.17),.036,.022,6,OAK)
	g.box(Vector3(14.36,1.18,-12.17),Vector3(.15,.14,.26),IRON,.3)
	_table(Vector3(10.43,0,-16),1.45,2.35,1.03)
	for i in 5:
		g.box(Vector3(10.43,1.09+.046*i,-16.14),Vector3(.9,.066,1.65),_tint(COPPER,.15),i*.024)
	_pot(Vector3(20.71,0,-17.18),.76,1.65,SLAG)
	_pot(Vector3(21.22,0,-15.83),.54,.79,CLOT)
	# Cast bell's open bronze skirt and worn bands. It occupies the anvil-side cradle.
	var bell := Vector3(10.54,1.02,-16.86)
	for j in 4:
		var r := [.50,.43,.32,.25,.23]
		g.taper(bell+Vector3.UP*j*.22,bell+Vector3.UP*(j+1)*.22,r[j],r[j+1],18,_tint(COPPER,.14),false)
		g.taper(bell+Vector3.UP*j*.22,bell+Vector3.UP*(j*.22+.043),r[j]+.025,r[j]+.016,18,VERDIGRIS,false)
	_pot(Vector3(20.65,0,-10.23),.49,.72,SLAG)
	_lantern(Vector3(9.58,2.58,-8.72))
	_lantern(Vector3(21.56,2.58,-8.72))

func _furnace(x: float, z: float) -> void:
	g.box(Vector3(x,.23,z),Vector3(4.18,.46,3.75),SLAG)
	g.box(Vector3(x,1.50,z-.25),Vector3(4.12,2.92,3.20),SLAG.darkened(.18))
	for side in [-1,1]:
		_stone(Vector3(x+side*1.58,.42,z+1.6),.98,2.48,.52,true,LIME.darkened(.31),7)
		g.box(Vector3(x+side*1.07,.91,z+1.81),Vector3(.34,1.0,.22),Color('#774332'))
	for i in 12:
		var left := i*PI/12
		var right := (i+1)*PI/12
		for j in 2:
			var a := Vector3(x+cos(left)*1.01,.92+sin(left)*.76,z+1.88+j*.03)
			var b := Vector3(x+cos(right)*1.01,.92+sin(right)*.76,a.z)
			g.beam(a,b,.26,_tint(LIME.darkened(.25),.23))
	for i in 10:
		var a := Vector3(x-.70+i*.151,.53,z+1.902)
		flame.box(a+Vector3.UP*rng.randf_range(.04,.18),Vector3(.142,rng.randf_range(.12,.34),.043),Color('#ff9b40').lerp(Color('#fa5529'),rng.randf()))
	g.box(Vector3(x,2.81,z+.90),Vector3(4.14,.33,1.94),LIME.darkened(.24))
	g.box(Vector3(x,.408,z+2.10),Vector3(2.6,.18,.47),SLAG)

func _work_porch() -> void:
	_woven(Vector3(21.38,0,-6.76),4.22,3.11,true,false)
	_woven(Vector3(23.37,0,-4.89),3.7,3.11,false,false)
	_post(Vector3(19.25,0,-6.67),3.25,.25)
	# The old toll seal is pinned to the porch post, above the splash line.
	var scale := Vector3(19.25,1.36,-6.53)
	g.taper(scale-Vector3.UP*.16,scale+Vector3.UP*.05,.039,.127,8,VERDIGRIS)
	g.taper(scale+Vector3.UP*.05,scale+Vector3.UP*.16,.127,.072,8,COPPER)
	g.beam(scale+Vector3(0,-.10,.082),scale+Vector3(.013,.12,.099),.025,COPPER.lightened(.25))
	g.box(scale+Vector3(0,.08,.105),Vector3(.032,.032,.04),IRON)
	_post(Vector3(23.37,0,-3.04),3.26,.24)
	_roof(21.34,-4.88,4.72,4.6,3.20,.91,REED.darkened(.09),true)
	_table(Vector3(21.95,0,-5.7),1.45,1.0,.89)
	for i in 3:
		_pot(Vector3(21.63+i*.28,.95,-5.6),.11,.22,CLOT if i%2 else VERDIGRIS)
	_lantern(Vector3(23.08,2.1,-3.2))

func _tow_shed() -> void:
	_floorboards(17.98,10.12,5.50,3.94,Color('#614e40'))
	_woven(Vector3(17.99,0,8),5.7,2.94,true,false)
	_woven(Vector3(20.75,0,10.04),4.05,2.94,false,true)
	_post(Vector3(15.24,0,11.93),2.98,.28)
	_post(Vector3(20.75,0,11.93),2.98,.29)
	_roof(17.98,10.12,6.14,4.8,3.01,1.11,REED.darkened(.10),true)
	_table(Vector3(18.9,0,9.04),1.62,1.07,.90)
	g.box(Vector3(18.33,1.005,9.30),Vector3(.38,.037,.53),VERDIGRIS,.22)
	g.box(Vector3(19.02,1.003,9.09),Vector3(.45,.034,.34),REED,-.14)
	for i in 5:
		g.beam(Vector3(15.70+i*.25,.06,8.23),Vector3(15.97+i*.25,1.74,8.24),.060,BEAM)
		g.box(Vector3(15.7+i*.25,.27,8.25),Vector3(.17,.5,.06),REED,.12)
	_pot(Vector3(20.16,.03,10.38),.39,.61,CLOT)

func _lantern(p: Vector3) -> void:
	g.taper(p-Vector3.UP*.15,p+Vector3.UP*.09,.125,.11,6,IRON,false)
	g.taper(p+Vector3.UP*.16,p+Vector3.UP*.30,.15,.035,6,IRON)
	flame.taper(p-Vector3.UP*.09,p+Vector3.UP*.15,.089,.065,6,Color('#ffdca3'))
	for side in [-1,1]:
		g.beam(p+Vector3(side*.091,-.15,.048),p+Vector3(side*.091,.22,.048),.023,OAK)
