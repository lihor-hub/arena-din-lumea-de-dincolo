extends Node3D
## The walk datum stays at zero. Passes stand above a recessed cleft, below real rock relief.

const Layout = preload('res://regions/glass/world/layout.gd')
const Geo = preload('res://regions/glass/world/geometry.gd')
const Architecture = preload('res://regions/glass/world/structures.gd')
const Glass = preload('res://regions/glass/world/glass.gdshader')
const Spindrift = preload('res://regions/glass/world/spindrift.gdshader')
const Pennants = preload('res://regions/glass/world/pennants.gdshader')
const GNEISS := Color('#536170')
const SLATE := Color('#495665')
const LIME := Color('#aeb6b4')
const TREAD := Color('#887562')
const MOSS := Color('#788874')
const ICE := Color('#90bac2')
const SNOW := Color('#c4ced0')

static var land_mesh: ArrayMesh
static var lamp_mesh: ArrayMesh
static var mirror_mesh: ArrayMesh
static var wind_mesh: ArrayMesh
static var cloth_mesh: ArrayMesh
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	var host := get_parent().get_parent()
	if host and host.get('environment') is Environment:
		# Replace only the host's fallback pad; keep its A* and perimeter geometry/collision.
		var pad := get_parent().get_child(0) as MeshInstance3D
		if pad and pad.mesh is BoxMesh and pad.mesh.size.is_equal_approx(Vector3(Layout.BOUNDS.size.x,.3,Layout.BOUNDS.size.y)):
			pad.hide()
		_atmosphere(host)
		_hide_fallback_blocks.call_deferred()
		_route_fittings(host.layout_state[0])
	if not land_mesh:
		rng.seed=77129
		var dry := Geo.new()
		var glow := Geo.new()
		var mirror := Geo.new()
		_land(dry)
		for i in Layout.CRAGS.size():
			_crag(dry,Layout.CRAGS[i],i)
		_cliff_rims(dry)
		_peaks(dry)
		Architecture.new().build(dry,glow,mirror)
		cloth_mesh=_bake_pennants(dry)
		land_mesh=dry.bake()
		lamp_mesh=glow.bake()
		mirror_mesh=mirror.bake()
		wind_mesh=_bake_wind()
	var rock := ShaderMaterial.new()
	rock.shader=preload('res://landscape/pigment.gdshader')
	rock.set_shader_parameter('grain_amount',.19)
	Geo.mount(self,'Gneiss, bolniță and mine',land_mesh,rock)
	var warm := StandardMaterial3D.new()
	warm.vertex_color_use_as_albedo=true
	warm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	Geo.mount(self,'Lamp panes',lamp_mesh,warm,false)
	var silver := ShaderMaterial.new()
	silver.shader=Glass
	Geo.mount(self,'Cut mirrors',mirror_mesh,silver,false)
	var wind := ShaderMaterial.new()
	wind.shader=Spindrift
	Geo.mount(self,'Wind in the cleft',wind_mesh,wind,false)
	var cloth := ShaderMaterial.new()
	cloth.shader=Pennants
	Geo.mount(self,'Brave cloth, quiet cloth',cloth_mesh,cloth,false)
	_light(Vector3(-12.4,2.60,9.94),7.2,1.28,Color('#ffc58d'))
	_light(Vector3(-16.30,1.37,10.22),3.7,1.28,Color('#fca66c'))
	_light(Vector3(-11.8,2.3,-1.7),6.2,1.25,Color('#fca66c'))
	_light(Vector3(-11.7,2.16,-7.65),4.6,.89,Color('#ffc78a'))
	_light(Vector3(4.0,2.46,-22.92),5.0,.76,Color('#bbafec'))

func _hide_fallback_blocks() -> void:
	# These host sketches are added after _ready. Their collision, map and objective marker remain;
	# geo for the exact same locations is batched together with the rest of the ridge.
	for node in get_parent().get_children():
		if not (node is MeshInstance3D and node.mesh is BoxMesh): continue
		var size: Vector3 = node.mesh.size
		var rim := is_equal_approx(size.y,2.2) and (is_equal_approx(size.z,.45) or is_equal_approx(size.x,.45))
		if rim or size.is_equal_approx(Vector3(1.38,.018,1.07)) or size.is_equal_approx(Vector3(.22,1.9,.26)):
			node.hide()

func _route_fittings(rows: Array) -> void:
	var g := Geo.new()
	var any := false
	for row in rows:
		if row.size()<4: continue
		match row[3]:
			'glass.hospice':
				_light(Vector3(-7.35,1.61,8.05),4.4,1.04,Color('#ffc388'))
			'glass.ascent':
				any=true
				if row[4]==0:
					# Four slack turns of rope at the cairn, leaving the full lane clear.
					for k in 4:
						var home := Vector3(17.65,.18+k*.063,-9.0)
						for i in 12:
							var a := home+Vector3(.58,0,0).rotated(Vector3.UP,i*TAU/12)
							var b := home+Vector3(.58,0,0).rotated(Vector3.UP,(i+1)*TAU/12)
							g.spar(a,b,.061,TREAD.lightened(.36),5)
				else:
					for z in [-9.77,-7.76,-4.41]:
						g.spar(Vector3(-13.94,.04,z+.36),Vector3(-13.94,.04,z),.42,LIME,4,.78)
						g.spar(Vector3(-14.15,.04,z+.19),Vector3(-13.94,.04,z),.07,SNOW)
						g.spar(Vector3(-13.73,.04,z+.19),Vector3(-13.94,.04,z),.07,SNOW)
			'glass.luca':
				_light(Vector3(-5.65,1.67,-14.92),3.2,.83,Color('#ffbf90'))
	if any:
		var ink := StandardMaterial3D.new()
		ink.vertex_color_use_as_albedo=true
		Geo.mount(self,'Foothold left by the player',g.bake(),ink,false)

func _atmosphere(host: Node3D) -> void:
	var env: Environment = host.environment
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color=Color('#465a77')
	paint.sky_horizon_color=Color('#a7b3be')
	paint.ground_bottom_color=Color('#6f7f8e')
	paint.ground_horizon_color=paint.sky_horizon_color
	paint.sun_angle_max=8.5
	paint.sun_curve=.20
	var sky := Sky.new()
	sky.sky_material=paint
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('#a4b9d1')
	env.ambient_light_energy=.70
	env.fog_light_color=Color('#a1b1c2')
	env.fog_density=.0165
	for light in host.get_children():
		if light is DirectionalLight3D:
			light.rotation_degrees=Vector3(-35,-31,0)
			light.light_color=Color('#fff2d6')
			light.light_energy=.96
			light.directional_shadow_max_distance=30.0

func _light(p: Vector3,r: float,energy: float,ink: Color) -> void:
	var light := OmniLight3D.new()
	light.omni_range=r
	light.light_energy=energy
	light.omni_attenuation=1.4
	light.light_color=ink
	add_child(light)
	light.position=p

func _land(g: RefCounted) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency=.125
	noise.seed=41927
	var xs: Array[float] = []
	var zs: Array[float] = []
	for n in range(-24,25): xs.append(float(n))
	for n in range(-25,26): zs.append(float(n))
	for row in Layout.DROPS:
		var cut := Layout.footprint(row)
		for value in [cut.position.x,cut.end.x]:
			if not xs.has(value): xs.append(value)
	xs.sort()
	var stains: Array[Color] = []
	for x in xs:
		for z in zs:
			var sample := Vector2(x,z)
			var n := noise.get_noise_2dv(sample)
			var frost := smoothstep(.16,.81,n+.35*absf(sin(sample.x*.14+sample.y*.23)))
			var ink := GNEISS.lerp(MOSS,.17+.18*cos(z*.28))
			# Snow lies in angled drifts; keep both the worn lane and the dark drop distinct.
			var windrow := .5+.5*sin(sample.x*.99+sample.y*.31+n*3.1)
			stains.append(ink.lerp(SNOW,frost*(.48+windrow*.25)).lerp(TREAD,Layout.tread(sample)*.80))
	var span := zs.size()
	for i in xs.size()-1:
		for j in zs.size()-1:
			var a := Vector2(xs[i],zs[j])
			var b := Vector2(xs[i+1],zs[j+1])
			var sample := (a+b)*.5
			if _chasm(sample) or _under_bridge(sample): continue
			var k := i*span+j
			g.tread(a,b,[stains[k],stains[k+span],stains[k+span+1],stains[k+1]])
	for i in 860:
		var p := Vector2(rng.randf_range(-23.6,23.6),rng.randf_range(-24.6,24.6))
		if _chasm(p) or _under_bridge(p) or Rect2(-18.1,4.7,11.63,11.75).has_point(p): continue
		var worn := Layout.tread(p)
		if worn>.5 and i%3!=0: continue
		var r := rng.randf_range(.047,.37)*(1.0-worn*.56)
		g.stone(Vector3(p.x,-.012,p.y),Vector3(r*1.8,r*.45,r),LIME.lerp(SLATE,rng.randf()),i)
		if i%3==0 and worn<.41:
			for j in 3:
				var blade := Vector3(p.x+.056*j,.01,p.y-.076)
				g.tri(blade-Vector3.RIGHT*.026,blade+Vector3.RIGHT*.034,blade+Vector3(r*.57,.09+r*.52,.06),MOSS.lightened(.22),Vector3.BACK)
	# Bed layers; every drop starts exactly at its collision footprint.
	for i in Layout.DROPS.size():
		var cut := Layout.footprint(Layout.DROPS[i])
		_rift(g,cut,i)
	_rift(g,Rect2(7.25,-5,3.65,7),7,true)

func _chasm(p: Vector2) -> bool:
	for row in Layout.DROPS:
		if Layout.footprint(row).has_point(p): return true
	return false

func _under_bridge(p: Vector2) -> bool:
	return Rect2(7.25,-5,3.65,7).has_point(p)

func _rift(g: RefCounted,r: Rect2,seed_value: int,under_bridge := false) -> void:
	var corners := [Vector2(r.position.x,r.position.y),Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	var center := r.get_center()
	for edge in 4:
		if under_bridge and edge%2==1: continue # The deep slots are continuous under the bridge.
		var a: Vector2 = corners[edge]
		var b: Vector2 = corners[(edge+1)%4]
		var into := (center-(a+b)*.5).normalized()
		var segments := ceili(a.distance_to(b)/1.47)
		for i in segments:
			var left := a.lerp(b,float(i)/segments)
			var right := a.lerp(b,float(i+1)/segments)
			var band := SLATE.lightened(.11*cos(i*1.18+edge*2+seed_value))
			var la := Vector3(left.x,0,left.y)
			var ra := Vector3(right.x,0,right.y)
			var facing := Vector3(into.x,0,into.y)
			var h := -.46-.17*cos(i*2.7+edge*3)
			var k := Vector3(0,h,0)
			g.quad(la,ra,ra+k,la+k,band.lightened(.15),facing)
			g.quad(la+k,ra+k,ra+Vector3.DOWN*2.18+facing*.36,la+Vector3.DOWN*2.48+facing*.32,band.darkened(.07),facing)
			g.quad(la+Vector3.DOWN*2.48+facing*.32,ra+Vector3.DOWN*2.18+facing*.36,ra+Vector3.DOWN*6.92+facing*.48,la+Vector3.DOWN*6.92+facing*.52,band.darkened(.36),facing)
			if i%2==0:
				var start := la.lerp(ra,.38)+Vector3.DOWN*.24+facing*.026
				g.spar(start,start+Vector3.DOWN*(2.5+.64*sin(i))+facing*.43,.14,ICE.darkened(.09),5,.18)
	g.box(Vector3(center.x,-6.98,center.y),Vector3(r.size.x,.10,r.size.y),Color('#55909b'))

func _crag(g: RefCounted,row: Array,seed_value: int) -> void:
	var r := Layout.footprint(row)
	var p: Vector3 = row[0]
	var size: Vector3 = row[1]
	var c := r.get_center()
	var top := p.y+size.y*.5
	var rim: Array[Vector3] = []
	var middle: Array[Vector3] = []
	var ridge: Array[Vector3] = []
	var corners := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	for edge in 4:
		var a: Vector2 = corners[edge]
		var b: Vector2 = corners[(edge+1)%4]
		for j in 4:
			var q := a.lerp(b,j*.25).lerp(c,.014)
			var i := edge*4+j
			var inward := q.lerp(c,.07+.08*absf(cos(i*2.8+seed_value)))
			var upper := q.lerp(c,.27+.12*absf(sin(i*1.73+seed_value)))
			rim.append(Vector3(q.x,-.03,q.y))
			middle.append(Vector3(inward.x,top*(.31+.096*sin(i*2.33)),inward.y))
			ridge.append(Vector3(upper.x,top*(.65+.14*sin(i*1.2+seed_value)),upper.y))
	var peak := Vector3(c.x+size.x*.14,top*.985,c.y-size.z*.10)
	for i in rim.size():
		var j := (i+1)%rim.size()
		var out := (rim[i]+rim[j])*.5-Vector3(c.x,0,c.y)
		var ink := GNEISS.lightened(.13*sin(i*1.7+seed_value))
		g.quad(rim[i],rim[j],middle[j],middle[i],ink,out)
		g.quad(middle[i],middle[j],ridge[j],ridge[i],ink.lerp(LIME,.37),out)
		g.tri(ridge[i],ridge[j],peak,ink.lerp(SNOW,.34+.21*sin(seed_value+i*1.45)),Vector3.UP)
		var a := middle[i].lerp(ridge[i],.35)+out.normalized()*.07
		var b := middle[j].lerp(ridge[j],.25)+out.normalized()*.07
		g.spar(a,b,.074,ICE.darkened(.13),4,.89)
		var mid := rim[i].lerp(middle[i],.39)
		var heel := rim[j].lerp(middle[j],.16)
		g.tri(mid,heel,mid.lerp(heel,.46)+Vector3.UP*(.40+.21*cos(i)),ink.lightened(.21),out)
		if i%3==seed_value%3:
			var chip := (rim[i]+rim[j])*.5-out.normalized()*.31
			g.stone(chip+Vector3.UP*.28,Vector3(.58,.69+.26*cos(i),.71),ink.lerp(ICE,.36),seed_value*3+i)

func _cliff_rims(g: RefCounted) -> void:
	for side in [-1,1]:
		for index in 24:
			var pos := index*2.0-23.0
			for xwall in [false,true]:
				var gap: bool = xwall and pos> -5.8 and pos<2.8
				var lift := .83+.38*cos(index*.65+side)+.18*sin(index*1.94)
				var p := Vector3(side*24.155,lift-.24,pos) if xwall else Vector3(pos,lift-.25,side*25.155)
				var s := Vector3(1.58,2.36,2.86) if xwall else Vector3(2.86,2.36,1.58)
				if gap: p.y=-1.38
				g.stone(p,s,SLATE,index+side)
				g.stone(p+Vector3.UP*1.06,s*Vector3(.81,.8,.82),LIME.lerp(GNEISS,.70),index+42)
	# Belay and foothold details set off the paths, without adding narrow collision snags.
	for i in 16:
		var p := Vector3(19.2,.025,-4.73+i*.42)
		g.box(p,Vector3(.86,.06,.29),SLATE.lightened(.05*sin(i)),.10*sin(i*.36))
	for i in 6:
		var p := Vector3(-2.9+i*.52,.016,23.58+.28*sin(i))
		g.box(p,Vector3(.45,.065,1.87),LIME.lerp(GNEISS,.71),.096*sin(i*1.8))

func _peaks(g: RefCounted) -> void:
	# Continuous circumferential ridgelines: alternating folds, saddles and snow fields.
	for layer in 2:
		var collar: Array[Vector3] = []
		var ribs: Array[Vector3] = []
		var count := 47
		for i in count:
			var angle := i*TAU/count+.103+layer*.091
			var base := 50.0+layer*26.0
			var radius := base-4.9*cos(i*1.72+layer)+3.62*sin(i*.88)
			var peak := 3.2+layer*9+10.7*pow(.5+.5*cos(angle*4+layer),2.0)+5.7*sin(i*1.94+layer)+2.6*cos(i*.83)
			var direction := Vector3(cos(angle),0,sin(angle))
			collar.append(direction*radius+Vector3.UP*peak)
			ribs.append(direction*(radius-8.2-6.2*absf(cos(i*1.79)))+Vector3.UP*(peak*.28-5.9))
		for i in count:
			var j := (i+1)%count
			var left := collar[i]
			var right := collar[j]
			var shade := SLATE.lightened(.17+layer*.12+.10*sin(i*.95))
			var out := -(left+right)*Vector3(.5,0,.5)
			var fold := ribs[i]+Vector3.DOWN*10.0
			var next := ribs[j]+Vector3.DOWN*10.0
			g.quad(fold,ribs[i],ribs[j],next,shade,out)
			g.tri(ribs[i],left,ribs[j],shade.lightened(.075),out)
			g.tri(ribs[j],left,right,shade.lightened(.105),out)
			if maxf(left.y,right.y)>11.8:
				var shift := out.normalized()*.075
				g.tri(left+shift,right+shift,right.lerp(ribs[j],.24+.17*absf(sin(i)))+shift,SNOW.darkened(.125),out)
	for i in 27:
		var t := i*TAU/27+.17
		var p := Vector3(cos(t)*31.5,-7.8,sin(t)*32.5)
		var ink := Color('#3c555a')
		g.spar(p,p+Vector3.UP*7.7,.19,Color('#655c5f'),5,.55)
		for tier in 5:
			g.spar(p+Vector3.UP*(.88+tier*1.18),p+Vector3(.31,3.67+tier*1.06,.16),3.7-tier*.61,ink.lightened(tier*.038),7,.055)

func _bake_pennants(g: RefCounted) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The same cut of cloth hangs almost still in lee of the hospice and flies beside the cairn.
	for flags in [Vector3(-13.84,.12,3.54),Vector3(10.49,.62,3.88),Vector3(18.86,.94,-8.19)]:
		var p := Vector3(flags.x,2.45,flags.z)
		g.spar(p-Vector3.UP*2.50,p+Vector3.UP*.11,.15,Color('#745744'),5,.72)
		g.stone(p-Vector3.UP*2.32,Vector3(.57,.44,.64),GNEISS,27)
		for i in 12:
			for j in 3:
				for k in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var uv := Vector2((i+k.x)/12.0,(j+k.y)/3.0)
					var size := .38*(1-.5*uv.x)
					st.set_uv(uv)
					st.set_color(Color(uv.x,flags.y,0))
					st.add_vertex(p+Vector3(uv.x*(.97+.60*flags.y),-size*uv.y-uv.x*(.72-.59*flags.y),uv.x*.27))
	return st.commit()

func _bake_wind() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var band := i%4
		var x := rng.randf_range(-23.0,23.0)
		var z := rng.randf_range(-3.9,1.8) if band<3 else rng.randf_range(-22.8,-19.8)
		var y := rng.randf_range(-1.45,.31) if band<2 else rng.randf_range(.68,1.82)
		var p := Vector3(x,y,z)
		var along := Vector3(rng.randf_range(1.24,4.52),.067,-.30)
		var across := Vector3(-.06,.027+rng.randf()*.12,.07)
		var points := [p,p+along,p+along+across,p+across]
		var uv := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
		var phase := rng.randf()
		for j in [0,1,2,0,2,3]:
			st.set_uv(uv[j])
			st.set_color(Color(phase,0,0))
			st.add_vertex(points[j])
	return st.commit()
