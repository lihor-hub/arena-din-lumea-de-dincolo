extends Node3D
## Floodplain at ground datum; the walkable deck and door sills never change height.

const Batch = preload('res://regions/copper/world/mesh.gd')
const Buildings = preload('res://regions/copper/world/buildings.gd')
const Layout = preload('res://regions/copper/world/layout.gd')
const Current = preload('res://regions/copper/world/current.gdshader')
const Weather = preload('res://regions/copper/world/weather.gdshader')
const Pigment = preload('res://landscape/pigment.gdshader')
const EARTH := Color('#756851')
const TOWPATH := Color('#a48462')
const MARL := Color('#8e806f')
const SEDGE := Color('#747b4b')
const DARK := Color('#514739')
const OAK := Color('#544034')
const LARCH := Color('#86674a')
const COPPER := Color('#c18656')
const VERDIGRIS := Color('#5e8078')
const BOUNDARY := Color('#7b776c')
const SHORTCUT := Vector3(1.0,.48,1.66)
const PLANK_W := 3.85
const TERRACE := Vector3(9.75,.31,9.3)
const TERRACE_SIZE := Vector3(6.7,.78,5.75)

# Static geometry survives RegionSpace's scenery rebuilds on quest updates.
static var dry_mesh: ArrayMesh
static var channel_mesh: ArrayMesh
static var glow_mesh: ArrayMesh
var rng := RandomNumberGenerator.new()
var g := Batch.new()
var field_water := Batch.new()
var floor_space: Node3D
var sluice := -1
var convoy := -1

func _ready() -> void:
	# RegionSpace publishes filtered prop rows before adding this scene, then appends
	# its static collisions and rebuilds A*. Read the same event values on re-entry.
	floor_space=get_parent().get_parent()
	for row in floor_space.layout_state[0]:
		if row.size()==5 and row[3]=='copper.sluice': sluice=row[4]
		if row.size()==5 and row[3]=='copper.convoy': convoy=row[4]
	if not dry_mesh:
		rng.seed=50217
		var water := Batch.new()
		var live := Batch.new()
		_terrain()
		_canal(water)
		_trestle(-15.93,4.53,7.94,.76,false)
		_trestle(13.20,2.92,7.62,.82,true)
		_trestle(1.00,4.72,7.82,.94,false)
		_landmarks()
		Buildings.new().build(g,live)
		dry_mesh=g.bake()
		channel_mesh=water.bake()
		glow_mesh=live.bake()
		g=Batch.new()
	var paint := ShaderMaterial.new()
	paint.shader=Pigment
	Batch.mount_mesh(self,'Floodplain, houses and tools',dry_mesh,paint)
	rng.seed=15296
	_sluice_hardware()
	_fields()
	_convoy()
	_portal_fittings()
	g.mount(self,'Gate, reed plots and cargo')
	_hide_sketch_patches.call_deferred()
	var current := ShaderMaterial.new()
	current.shader=Current
	Batch.mount_mesh(self,'Main channel',channel_mesh,current).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if sluice!=0:
		var reeds := current.duplicate() as ShaderMaterial
		reeds.set_shader_parameter('flow',.67 if sluice==1 else .27)
		reeds.set_shader_parameter('deep',Color('#4f6559'))
		field_water.mount(self,'Water among the reeds',reeds).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo=true
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	Batch.mount_mesh(self,'Lanterns and furnace embers',glow_mesh,glow).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(Vector3(17.85,1.37,-13.21),6.1,2.4,Color('#fdb075'))
	_light(Vector3(-16.5,2.10,8.48),5.0,.57,Color('#ffd0a1'))
	_ambience()

func _portal_fittings() -> void:
	for id: String in floor_space.layout_state[1]:
		var here: Vector3 = floor_space.point(id)
		for side in [-1,1]:
			var post := here+Vector3(side*1.15,0,0)
			g.box(post+Vector3.UP*1.86,Vector3(.25,.12,.29),LARCH)
			g.box(post+Vector3.UP*1.40,Vector3(.24,.091,.28),VERDIGRIS)
			g.box(post+Vector3(0,1.40,.147),Vector3(.053,.046,.013),COPPER)

func _hide_sketch_patches() -> void:
	# RegionSpace adds flat placeholders after mounting the scene. The authored soil,
	# fittings and hanging marker already show the sites; leave passage posts and A* alone.
	for child in get_parent().get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.is_equal_approx(Vector3(1.38,.018,1.07)):
			child.hide()

func _source_block(p: Vector3, size: Vector3) -> void:
	floor_space.solids.append(AABB(p-size*.5,size))

func _tint(col: Color, amount := .08) -> Color:
	return col.lightened(rng.randf()*amount) if rng.randf()<.5 else col.darkened(rng.randf()*amount)

func _trail_quality(p: Vector2) -> float:
	var quality := 0.0
	for route in Layout.PATHS:
		var way: Array = route[1]
		for i in way.size()-1:
			var d := Geometry2D.get_closest_point_to_segment(p,way[i],way[i+1]).distance_to(p)
			quality=maxf(quality,1.0-smoothstep(route[0]*.63,route[0]+.37,d))
	return quality

func _terrain() -> void:
	# Alternating fields, sandy levee roads and fan-shaped deposits around the meander.
	var dye := FastNoiseLite.new()
	dye.seed=15173
	dye.frequency=.17
	for zi in 69:
		for xi in 81:
			var p := Vector2(-27+xi*2.0/3,-23+zi*2.0/3)
			var sample := p+Vector2.ONE/3.0
			var vein := dye.get_noise_2dv(sample)
			var dry := EARTH.lerp(SEDGE,.22+.38*sin(sample.x*.20+sample.y*.20)+vein*.20)
			if absf(sample.y-.55)<4.5: dry=dry.lerp(DARK,.36)
			if sample.y<-11 and sample.x<8: dry=dry.lerp(MARL,.41)
			var ink := _tint(dry.lerp(TOWPATH,_trail_quality(sample)*.91),.046)
			var a := Vector3(p.x,.011,p.y)
			var b := a+Vector3.RIGHT*2.0/3
			var c := b+Vector3.BACK*2.0/3
			var d := a+Vector3.BACK*2.0/3
			g.tri(a,b,c,ink,Vector3.UP)
			g.tri(a,c,d,ink.lerp(_tint(ink,.072),.43),Vector3.UP)
	# Dry grasses and scattered tufts, placed out of doors and off the towpath.
	for i in 560:
		var p := Vector2(rng.randf_range(-26.5,26.5),rng.randf_range(-22.5,22.5))
		if _trail_quality(p)>.2 or absf(p.y-.52)<4.05 or _yard(p): continue
		_grass(Vector3(p.x,.03,p.y),rng.randf_range(.13,.41),_tint(SEDGE,.20),rng.randf_range(.04,.20))
	# Rutted paths without raised geometry. Wheel marks converge at the dry bridge.
	for z in range(7,25):
		var k := float(z)*.70
		for off: float in [-.79,.79]:
			var x := -16.12+off+sin(k*.56)*.095
			g.plate(x,k,.105,.71,.014,EARTH.lightened(.025))
	for i in 135:
		var x := rng.randf_range(-26,26)
		var z := rng.randf_range(-22,22)
		if _yard(Vector2(x,z)) or absf(z-.5)<4.0: continue
		var s := rng.randf_range(.10,.36)
		g.taper(Vector3(x,.016,z),Vector3(x+.028,.016+s*.18,z),s*.67,s*.43,5,_tint(MARL,.24))

func _yard(p: Vector2) -> bool:
	for rect in [Rect2(-21,7,16,8.8),Rect2(14.9,7.9,6.1,4.4),Rect2(-21.05,-17.5,7.27,7.27),Rect2(8.9,-18.68,13.43,10.36),Rect2(19.2,-6.8,4.3,4.0),Rect2(6.5,6.35,6.5,5.9)]:
		if rect.has_point(p): return true
	return false

func _canal(water: Batch) -> void:
	for i in 54:
		var x := float(i-27)
		var left := Vector3(x,.046,_shore(x,-1))
		var right := Vector3(x,.046,_shore(x,1))
		var a := Vector3(x+1,.046,_shore(x+1,-1))
		var b := Vector3(x+1,.046,_shore(x+1,1))
		water.quad(left,a,b,right,Color.WHITE,Vector3.UP)
		for side in [-1,1]:
			var lo := left if side==-1 else right
			var hi := a if side==-1 else b
			g.quad(lo+Vector3(.0,-.013,side*.11),hi+Vector3(.0,-.013,side*.11),hi+Vector3(.0,-.028,side*.82),lo+Vector3(.0,-.028,side*.82),_tint(DARK,.13),Vector3.UP)
		if absf(x+16)<2.9 or absf(x-1)<3.05 or absf(x-13.25)<1.9: continue
		for side in [-1,1]:
			for j in rng.randi_range(0,4):
				var dx := x+rng.randf()
				var p := Vector3(dx,.055,_shore(dx,side)+rng.randf_range(-.40,.26)*side)
				_reeds(p,rng.randf_range(.41,1.14))
			if i%3==0:
				_rock(Vector3(x+.5,.03,_shore(x,side)+.17*side),Vector3(.65,.27,.39),MARL)

func _shore(x: float, side: int) -> float:
	return .55+side*2.91+sin(.51*x)*.21+sin(x*1.58)*.135

func _grass(p: Vector3, h: float, col: Color, lean: float) -> void:
	var mid := p+Vector3(lean*.22,h*.62,lean*.43)
	var top := p+Vector3(lean*.58,h,lean)
	g.tri(p+Vector3.LEFT*.026,mid+Vector3.LEFT*.033,top,col,Vector3.BACK)
	g.tri(p+Vector3.RIGHT*.026,mid+Vector3.RIGHT*.026,top,col.darkened(.11),Vector3.FORWARD)
	g.tri(p+Vector3(0,0,.026),mid+Vector3(0,0,.030),top,col,Vector3.RIGHT)
	g.tri(p+Vector3(0,0,-.026),mid+Vector3(0,0,-.030),top,col,Vector3.LEFT)

func _reeds(p: Vector3, h: float) -> void:
	var leaf := _tint(SEDGE,.22)
	for i in 4:
		var off := Vector3(rng.randf_range(-.24,.24),0,rng.randf_range(-.16,.16))
		_grass(p+off,h*rng.randf_range(.60,1.13),leaf,rng.randf_range(.05,.33))
	if rng.randf()>.35:
		var top := p+Vector3(.091,h,.10)
		g.taper(p,top,.018,.012,3,SEDGE.darkened(.19),false)
		g.taper(top-Vector3.UP*.11,top+Vector3.UP*.10,.044,.032,5,LARCH.darkened(.34))

func _rock(p: Vector3, scale: Vector3, ink: Color) -> void:
	var crown := p+Vector3(-scale.x*.13,scale.y,scale.z*.07)
	var a: Array[Vector3] = []
	var b: Array[Vector3] = []
	for i in 6:
		var an := (i+.14)*TAU/6
		var ray := Vector3(sin(an)*scale.x,0,cos(an)*scale.z)
		a.append(p+ray*.5)
		b.append(p+ray*rng.randf_range(.36,.51)+Vector3.UP*scale.y*rng.randf_range(.36,.71))
	for i in 6:
		var j := (i+1)%6
		var n := a[i]+a[j]-2*p
		g.quad(a[i],a[j],b[j],b[i],_tint(ink,.15),n)
		g.tri(b[i],b[j],crown,_tint(ink,.17),n+Vector3.UP)

func _sluice_hardware() -> void:
	for s: int in [-1,1]:
		var x := 1.0+2.10*s
		for z in [-2.7,.6,3.8]:
			g.box(Vector3(x,.31,z),Vector3(.88,.63,.94),MARL)
			g.box(Vector3(x,1.23,z),Vector3(.55,.28,.67),COPPER.lightened(.08) if sluice==0 else LARCH)
			g.taper(Vector3(x,1.37,z),Vector3(x,1.45,z),.086,.072,6,OAK)
	var gate_y := .51 if sluice==-1 else 2.92
	for i in 6:
		g.box(Vector3(SHORTCUT.x,gate_y-.36+i*.14,SHORTCUT.z),Vector3(PLANK_W,.145,.16),_tint(OAK,.25))
	for s in [-1,1]:
		g.beam(Vector3(1+s*1.84,.089,SHORTCUT.z),Vector3(1+s*1.84,3.61,SHORTCUT.z),.172,LARCH)
		g.beam(Vector3(1+s*1.84,3.49,SHORTCUT.z),Vector3(1.0,3.49,SHORTCUT.z),.23,LARCH)
	if sluice==-1:
		_source_block(SHORTCUT,Vector3(PLANK_W,.96,.20))
		g.beam(Vector3(-.72,.21,1.79),Vector3(2.74,.81,1.79),.13,COPPER.darkened(.22))
		g.beam(Vector3(-.72,.81,1.79),Vector3(2.74,.21,1.79),.13,COPPER.darkened(.22))
	else:
		_source_block(Vector3(1.0,2.93,1.66),Vector3(PLANK_W,.87,.20))
	g.box(Vector3(4.28,.61,2.65),Vector3(1.37,1.24,1.58),LARCH.darkened(.19))
	_wheel(Vector3(4.24,1.23,2.68),.85,.22,true)
	_wheel(Vector3(3.35,.76,-1.62),.65,.21,false)
	g.beam(Vector3(3.18,1.27,2.68),Vector3(5.18,1.27,2.68),.15,IRON_COLOR)

const IRON_COLOR := Color('#52544e')

func _trestle(x: float, w: float, d: float, rail: float, light: bool) -> void:
	var count := roundi(d/.30)
	var mid := .55
	for i in count:
		var h := d/count
		var z := mid-d*.5+(i+.5)*h
		g.box(Vector3(x+(rng.randf()-.5)*.084,.055,z),Vector3(w,h*.32,h-.017),_tint(LARCH,.28))
		for s in [-1,1]:
			if i%2==0: g.box(Vector3(x+s*(w*.5-.25),.112,z),Vector3(.060,.028,.060),OAK)
	for s: int in [-1,1]:
		var u := x+s*(w*.5-.16)
		for i in 5:
			var z := mid+d*(i/4.0-.5)*.93
			g.box(Vector3(u,rail*.54,z),Vector3(.24,rail+.09,.26),_tint(OAK,.18))
			g.box(Vector3(u,rail+.058,z),Vector3(.32,.13,.32),_tint(LARCH,.16))
			if i<4 and not light:
				g.beam(Vector3(u,.26,z),Vector3(u,.71,z+d*.229),.095,LARCH)
		g.beam(Vector3(u,rail-.091,mid-d*.48),Vector3(u,rail-.091,mid+d*.48),.17,LARCH)

func _wheel(p: Vector3, r: float, depth: float, brass: bool, side := true) -> void:
	var axis := Vector3.RIGHT if side else Vector3.BACK
	var radial := Vector3.BACK if side else Vector3.RIGHT
	var around := OAK if not brass else VERDIGRIS.darkened(.20)
	g.taper(p-axis*.24,p+axis*.24,r*.23,r*.23,10,IRON_COLOR)
	for i in 14:
		var a := (i+.05)*TAU/14
		var b := (i+1.05)*TAU/14
		var lo := p+r*(radial*cos(a)+Vector3.UP*sin(a))
		var hi := p+r*(radial*cos(b)+Vector3.UP*sin(b))
		g.beam(lo,hi,depth,_tint(around,.17))
		if i%2==0:
			g.beam(p,lo,.10,LARCH)
		if brass:
			var peg := p+(lo-p)*1.12
			g.beam(lo,peg,.11,COPPER)

func _fields() -> void:
	# From the towpath players can see a drained garden or a diverted sheet of water.
	var center := TERRACE
	if sluice!=0:
		var w := TERRACE_SIZE.x
		var d := TERRACE_SIZE.z
		field_water.quad(Vector3(center.x-w*.46,.058,center.z-d*.50),Vector3(center.x+w*.50,.058,center.z-d*.40),Vector3(center.x+w*.46,.058,center.z+d*.48),Vector3(center.x-w*.50,.058,center.z+d*.42),Color.WHITE,Vector3.UP)
		_source_block(center,TERRACE_SIZE)
		if sluice==1:
			field_water.quad(Vector3(5.4,.064,3.45),Vector3(7.60,.064,3.40),Vector3(11.04,.064,7.45),Vector3(7.41,.064,7.80),Color.WHITE,Vector3.UP)
			_source_block(Vector3(6.35,.26,4.84),Vector3(1.32,.68,2.52))
			_source_block(Vector3(7.57,.26,6.03),Vector3(1.73,.68,1.62))
			_source_block(Vector3(8.88,.26,7.22),Vector3(2.46,.68,1.92))
	for i in 11:
		var x := 6.95+i*.55
		if sluice==0:
			g.plate(x,9.4,.41,5.0,.018,_tint(DARK,.18))
			for j in 11:
				_grass(Vector3(x,.04,7.2+j*.44),.17+rng.randf()*.14,SEDGE.lightened(.12),.10)
		else:
			for j in 3:
				var p := Vector3(x,.09,7.4+j*1.96)+Vector3(rng.randf_range(-.12,.12),0,rng.randf_range(-.25,.25))
				_reeds(p,rng.randf_range(.35,.91))
	for i in 14:
		var p := Vector3(6.46+i*.515,.045,12.25+sin(i*.28)*.14)
		g.beam(p,p+Vector3(.028,.22+rng.randf()*.23,.013),.075,LARCH)
	g.box(Vector3(11.25,.75,12.62),Vector3(.108,1.5,.108),OAK)
	for j in 6:
		g.box(Vector3(11.25,.40+j*.148,12.56),Vector3(.158,.035,.034),COPPER)

func _landmarks() -> void:
	# A working wellhead, freight winch and the hand-cut rock of the glass road.
	var p := Vector3(23.29,.02,17.01)
	for row in 4:
		for i in 13:
			var a := (i+row*.45)*TAU/13
			g.box(p+Vector3(sin(a)*.75,row*.182+.11,cos(a)*.75),Vector3(.40,.194,.28),_tint(MARL,.21),a)
	g.taper(p+Vector3.UP*.63,p+Vector3.UP*.637,.68,.68,18,DARK.darkened(.49))
	for side: int in [-1,1]:
		var foot := p+Vector3.RIGHT*.78*side
		g.beam(foot,foot+Vector3.UP*2.46,.23,OAK)
	g.beam(p+Vector3(-.95,2.39,0),p+Vector3(.95,2.39,0),.24,OAK)
	g.taper(p+Vector3(.18,2.39,0),p+Vector3(.18,.93,0),.032,.026,5,LARCH)
	g.taper(p+Vector3(.18,.86,0),p+Vector3(.18,1.17,0),.18,.225,8,LARCH)
	_rock(Vector3(-24,.035,18.79),Vector3(1.40,3.02,1.55),MARL.darkened(.13))
	_rock(Vector3(-.2,.03,-21.5),Vector3(1.6,3.32,1.64),BOUNDARY)
	_rock(Vector3(5.33,.03,-20.3),Vector3(1.27,2.84,1.67),BOUNDARY)
	g.taper(Vector3(4.76,.04,-20.06),Vector3(5.10,2.31,-20.21),.106,.037,5,Color('#889c99'))
	g.taper(Vector3(.30,.04,-21.03),Vector3(.18,2.62,-21.27),.093,.040,5,Color('#adb2a1'))
	for i in 7:
		var pos := Vector3(-24.68+i*.185,.03,-2.76+sin(i*.94)*.47)
		_rock(pos,Vector3(.58,.5+rng.randf()*.8,.60),MARL)
	for i in 12:
		var pos := Vector3(-23.3+rng.randf_range(-.58,.65),.034,-7.75+rng.randf_range(-1.0,1.0))
		_rock(pos,Vector3(.42,.36+rng.randf()*.61,.62),MARL)
	for x: float in [-24.57,-20.56]:
		g.box(Vector3(x,.26,-2.61),Vector3(.84,.5,.75),OAK)
		_wheel(Vector3(x,.69,-2.63),.64,.13,false,false)
	# The brothers' boundary stone and the chisel left beside the ascent.
	_rock(Vector3(8.10,.031,13.07),Vector3(.71,.70,.55),MARL.darkened(.24))
	for s: int in [-1,1]:
		var mark := Vector3(8.10+s*.122,.28,13.315)
		g.beam(mark-Vector3.UP*.15,mark+Vector3.UP*.13,.038,COPPER if s>0 else VERDIGRIS)
		g.beam(mark+Vector3.LEFT*.06,mark+Vector3.RIGHT*.06,.030,COPPER if s>0 else VERDIGRIS)
	g.box(Vector3(4.44,.093,-15.08),Vector3(.83,.16,.58),MARL,.26)
	g.beam(Vector3(4.12,.21,-14.97),Vector3(4.59,.204,-15.27),.075,LARCH)
	g.beam(Vector3(4.55,.204,-15.24),Vector3(4.75,.189,-15.37),.057,IRON_COLOR)
	_rim()

func _convoy() -> void:
	if convoy==-1:
		_source_block(Vector3(-19.93,.62,-7.03),Vector3(2.73,1.24,1.90))
		g.box(Vector3(-19.93,.70,-7.03),Vector3(2.63,.18,1.43),OAK,.16)
		for s in [-1,1]:
			g.box(Vector3(-19.93,.93,-7.03+s*.72),Vector3(2.72,.48,.12),LARCH,.16)
			_wheel(Vector3(-19.92,.78,-7.03+s*.92),.69,.13,false,false)
		g.box(Vector3(-20.2,.91,-7.03),Vector3(1.21,.38,.83),VERDIGRIS,.10)
		g.beam(Vector3(-20.8,.46,-7.66),Vector3(-22.18,.14,-7.96),.11,OAK)
	elif convoy==0:
		_source_block(Vector3(-23.0,.39,-6.95),Vector3(1.13,.77,1.16))
		g.box(Vector3(-23.0,.38,-6.95),Vector3(1.07,.69,1.13),OAK,.22)
		g.box(Vector3(-23.0,.78,-6.95),Vector3(1.22,.16,1.16),VERDIGRIS,.22)
	else:
		g.taper(Vector3(-24.02,.08,-2.39),Vector3(-24.02,.85,-2.39),.11,.09,7,OAK)
		g.beam(Vector3(-24.02,.65,-2.39),Vector3(-25.22,.12,-.69),.065,LARCH)
		g.box(Vector3(-25.22,.14,-.69),Vector3(1.02,.33,.68),VERDIGRIS,.35)

func _rim() -> void:
	# Ruptured levee blocks mask the square walls; low hills break their silhouette.
	for i in 28:
		var x := -31.0+i*2.32
		_rock(Vector3(x,.10,-23.9+rng.randf_range(-.6,.5)),Vector3(3.6,rng.randf_range(1.44,4.26),3.7),_tint(BOUNDARY,.19))
		_rock(Vector3(x,.07,24.7+rng.randf_range(-.68,.64)),Vector3(4.6,rng.randf_range(1.20,2.86),3.6),_tint(BOUNDARY,.17))
	for i in 23:
		var z := -25.0+i*2.21
		for s in [-1,1]:
			_rock(Vector3(s*27.86,.06,z),Vector3(2.54,rng.randf_range(1.20,3.46),3.63),_tint(BOUNDARY,.18))
	for i in 14:
		var x := -57.0+i*9.54
		_rock(Vector3(x,-.35,-33.5-rng.randf()*16),Vector3(17,rng.randf_range(6.5,13.8),16),BOUNDARY.lerp(Color('#b4b1a3'),.38))
	_revetments()
	_vegetation_and_boats()
	# Sparse poplars in the distance; near hemispheres remain unobstructed for the player.
	for i in 18:
		var x := -32.0+i*4.05
		var z := (25.6+rng.randf()*2.2)*(-1 if i%4!=3 else 1)
		var h := rng.randf_range(3.8,6.4)
		g.taper(Vector3(x,0,z),Vector3(x+.27,h,z+.17),.16,.07,6,OAK)
		for j in 4:
			_rock(Vector3(x+.26*j,h-2.9+j*.60,z+.17*j),Vector3(2.5-j*.34,2.33,1.77-j*.12),SEDGE.darkened(.21))

func _revetments() -> void:
	# A flood embankment at the existing boundary, not a featureless box wall.
	# The cut face does not extend into RegionSpace's usable ground.
	for side: int in [-1,1]:
		for edge: Vector2 in [Vector2(27,23),Vector2(23,27)]:
			var crosswise: bool = edge.x==23
			var n := Vector3.BACK*side if crosswise else Vector3.RIGHT*side
			var tangent := Vector3.RIGHT if crosswise else Vector3.BACK
			var length: float = edge.y*2.0
			for i in int(length):
				var p := n*(edge.x-.257)+tangent*(i-length*.5)
				var q := p+tangent
				var crest := 2.45+sin(i*.18+side)*.19+sin(i*.85)*.09
				var next := 2.45+sin((i+1)*.18+side)*.19+sin((i+1)*.85)*.09
				var a := p+Vector3.UP*crest
				var b := q+Vector3.UP*next
				g.quad(p,q,b,a,_tint(MARL.darkened(.11),.17),-n)
				g.quad(a,b,b+n*2.3-Vector3.UP*.94,a+n*2.3-Vector3.UP*.94,_tint(SEDGE.darkened(.12),.20),Vector3.UP)
				_rock(p-n*.03+Vector3.UP*(.20 + .37*((i*3)%5)),Vector3(.34 if not crosswise else .95,.45,.95 if not crosswise else .34),MARL)
				if i%3==0: _reeds(a+n*.13,.68)

func _vegetation_and_boats() -> void:
	# Clipped lengths of reed, hornbeam saplings and two grounded flat-bottom boats.
	for bed in [Vector2(-24.4,11.6),Vector2(-2.87,10.5),Vector2(24.6,8.6),Vector2(7.5,-8.4),Vector2(-8.6,-18.3)]:
		for i in 23:
			var o := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.03,1.30)
			var p: Vector2 = bed+o
			_grass(Vector3(p.x,.02,p.y),rng.randf_range(.28,.65),_tint(SEDGE,.20),rng.randf_range(.2,.48))
	for bed in [Vector3(-24.9,0,11.6),Vector3(-8.6,0,-18.3),Vector3(24.9,0,7.3),Vector3(7.5,0,-8.4)]:
		var p: Vector3 = bed
		var top := p+Vector3(.22,2.50,.12)
		g.taper(p,top,.16,.048,7,OAK)
		for i in 8:
			var o := Vector2.from_angle(i*2.39)*rng.randf_range(.45,.94)
			var b := Vector3(o.x,1.9+rng.randf()*.84,o.y)
			g.taper(p.lerp(top,.51),p+b,.07,.031,5,LARCH)
			_rock(p+b-Vector3.UP*.14,Vector3(.97,.90,1.05),_tint(SEDGE,.21))
	for p in [Vector3(-10.2,.027,2.10),Vector3(19.2,.05,-1.96)]:
		var center: Vector3 = p
		g.plate(center.x,center.z,2.18,.74,center.y+.068,LARCH)
		for s: int in [-1,1]:
			for t: int in [-1,1]:
				var mid := center+Vector3(s*1.04,.02,t*.43)
				var bow := center+Vector3(s*1.92,.17,0)
				var rail := mid+Vector3.UP*.27
				g.quad(center+Vector3(0,.01,t*.45),mid,bow,center+Vector3(0,.28,t*.54),_tint(OAK,.12),Vector3.UP+Vector3.BACK*t)
				g.beam(rail,bow+Vector3.UP*.12,.088,LARCH)
				g.beam(rail,center+Vector3(0,.30,t*.54),.088,LARCH)
			g.box(center+Vector3(s*.47,.207,0),Vector3(.27,.063,.95),OAK)

func _light(p: Vector3, reach: float, power: float, tint: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.position=p
	lamp.omni_range=reach
	lamp.omni_attenuation=1.30
	lamp.light_energy=power
	lamp.light_color=tint
	add_child(lamp)

func _ambience() -> void:
	var env: Environment = floor_space.environment
	var dome := ProceduralSkyMaterial.new()
	dome.sky_horizon_color=Color('#d2bda5')
	dome.sky_top_color=Color('#87999b')
	dome.ground_horizon_color=dome.sky_horizon_color
	dome.ground_bottom_color=Color('#b7a08a')
	dome.sun_angle_max=3.0
	var sky := Sky.new()
	sky.sky_material=dome
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_color=Color('#afa8a8')
	env.ambient_light_energy=.69
	env.fog_density=.015
	env.fog_light_color=Color('#b2a7a3')
	for sibling in floor_space.get_children():
		if sibling is DirectionalLight3D:
			sibling.light_color=Color('#ffe0b6')
			sibling.light_energy=.72
			sibling.directional_shadow_max_distance=36
	for i in 7:
		var p := Vector3(-22+i*7.40,.42,.55+sin(i*1.85)*1.12)
		_vapor(p,Vector2(12.4,1.62),Color(.74,.79,.70,.13),-.18+i*.06)
	for x in [16.4,19.3]:
		for i in 3:
			_vapor(Vector3(x-.24+i*.82,8.30+i*.61,-16.67+i*.13),Vector2(1.9+i*.81,1.80+i*.52),Color(.54,.51,.48,.27-i*.075),i*.19)

func _vapor(p: Vector3, dimensions: Vector2, tint: Color, tilt: float) -> void:
	var vapor := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=dimensions
	vapor.mesh=quad
	var mat := ShaderMaterial.new()
	mat.shader=Weather
	mat.set_shader_parameter('vapor',tint)
	vapor.material_override=mat
	vapor.position=p
	vapor.rotation=Vector3(-.25,tilt,.11)
	vapor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vapor)
