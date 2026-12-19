extends Node3D

const Layout = preload('res://regions/beyond/world/layout.gd')
const Geo = preload('res://regions/beyond/world/mesh.gd')
const Rooms = preload('res://regions/beyond/world/rooms.gd')
const River = preload('res://regions/beyond/world/river.gdshader')
const Rain = preload('res://regions/beyond/world/suspended_rain.gdshader')
const SkyPaint = preload('res://regions/beyond/world/overcast.gdshader')
const WellPaint = preload('res://regions/beyond/world/well.gdshader')
const LOAM := Color('#48605b')
const TREAD := Color('#917e68')
const ROCK := Color('#536170')
const BARK := Color('#60554b')
const PEAR := Color('#aebdaa')
const IRON := Color('#474649')
const GLASS := Color('#61969b')

static var models: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	var host:=get_parent().get_parent()
	if host and host.get('environment') is Environment:
		_atmosphere(host)
		_hide_fallback.call_deferred()
	if models.is_empty():
		rng.seed=451193
		_bake()
	var matte:=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.roughness=.91
	var luminous:=StandardMaterial3D.new()
	luminous.vertex_color_use_as_albedo=true
	luminous.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var stream:=ShaderMaterial.new()
	stream.shader=River
	var atmosphere:=ShaderMaterial.new()
	atmosphere.shader=Rain
	var reflection:=ShaderMaterial.new()
	reflection.shader=WellPaint
	Geo.mount(self,'Paths, banks and skyline',models.land,matte,false)
	var plaster := ShaderMaterial.new()
	plaster.shader=preload('res://landscape/pigment.gdshader')
	Geo.mount(self,'Six yards and working rooms',models.rooms,plaster)
	Geo.mount(self,'The bridges, the pear trees and the bell frame',models.orchard,matte)
	Geo.mount(self,'Reflected brass and oil flames',models.glow,luminous,false)
	Geo.mount(self,'Pârâul pe dos',models.water,stream,false)
	Geo.mount(self,'Satul din apă',models.well,reflection,false)
	Geo.mount(self,'Rain hanging over the river',models.rain,atmosphere,false)
	var state: Array=host.layout_state if host and host.get('layout_state') is Array else [[],[],{}]
	var completed := {}
	for row in state[0]:
		if row.size()==5: completed[row[3]]=row[4]
		elif row.size()==4 and not completed.has(row[3]): completed[row[3]]=0
	var gate:=Geo.mount(self,'Dry weir gate',models.gate,matte)
	if completed.has('beyond.sluice'):
		gate.position.y=.99
		Geo.mount(self,'Water restored beneath the gate',models.weir_flow,stream,false)
	else:
		Geo.mount(self,'Mud and fish at the dry gate',models.weir_bed,matte,false)
	if not completed.has('beyond.bell'): Geo.mount(self,'Weighted rope',models.rope,matte)
	if not completed.has('beyond.pages'): Geo.mount(self,'The pages at the chest',models.pages,matte)
	if completed.has('beyond.vigil'):
		Geo.mount(self,'Lit lanterns on the way home',models.home_light,luminous,false)
		_light([Vector3(0,1.7,-22.65),4.8,1.0,Color('#ffca8d')])
	_dress_oath(completed,state[2],matte,luminous)
	_dress_bells(completed,matte,luminous)
	for row in [
		[Vector3(-17.85,1.29,10.26),3.75,2.0,Color('#ffac75')],
		[Vector3(-16.9,2.4,11.52),4.8,.66,Color('#e7c39e')],
		[Vector3(-10.31,2.23,3.98),3.7,.88,Color('#ffeeae')],
		[Vector3(-17.36,2.0,-9.6),4.2,1.52,Color('#ffbf8f')],
		[Vector3(-10.37,1.18,-17.10),4.27,1.97,Color('#ffaf69')],
		[Vector3(6.76,1.74,-9.84),5.12,1.66,Color('#ffcf95')],
		[Vector3(11.04,1.93,-12.63),4.1,1.17,Color('#ffcc98')],
		[Vector3(22.84,1.31,-12.91),4.7,1.83,Color('#ff8c63')],
		[Vector3(0,1.35,-17.52),4.8,.74,Color('#ffd9a1')],
		[Vector3(0,1.35,20.56),4.2,.72,Color('#80cfdb')],
	]: _light(row)

func _hide_fallback() -> void:
	# RegionSpace still owns the navigation and camera boundaries, exits, and markers.
	# Only the fallback meshes are hidden; the actual doors, banks and paths are authored here.
	for node in get_parent().get_children():
		if not (node is MeshInstance3D and node.mesh is BoxMesh): continue
		var s: Vector3=node.mesh.size
		var pad := s.is_equal_approx(Vector3(Layout.BOUNDS.size.x,.3,Layout.BOUNDS.size.y))
		var rim := is_equal_approx(s.y,2.2) and (is_equal_approx(s.x,.45) or is_equal_approx(s.z,.45))
		if pad or rim or s.is_equal_approx(Vector3(1.38,.018,1.07)) or s.is_equal_approx(Vector3(.22,1.9,.26)):
			node.hide()

func _atmosphere(host: Node3D) -> void:
	var env: Environment=host.environment
	if env.sky: return
	var paint:=ShaderMaterial.new()
	paint.shader=SkyPaint
	var sky:=Sky.new()
	sky.sky_material=paint
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('#9cb8d1')
	env.ambient_light_energy=.66
	env.fog_light_color=Color('#607f91')
	env.fog_density=.020
	env.fog_sky_affect=.26
	for node in host.get_children():
		if node is DirectionalLight3D:
			node.rotation_degrees=Vector3(-32,85,0)
			node.light_color=Color('#eac9aa')
			node.light_energy=.72
			node.directional_shadow_max_distance=27.0

func _light(row: Array) -> void:
	var light:=OmniLight3D.new()
	light.position=row[0]
	light.omni_range=row[1]
	light.light_energy=row[2]
	light.light_color=row[3]
	add_child(light)

func _bake() -> void:
	var land:=Geo.new()
	var rooms:=Geo.new()
	var orchard:=Geo.new()
	var glow:=Geo.new()
	var water:=Geo.new()
	var rain:=Geo.new()
	var well:=Geo.new()
	var gate:=Geo.new()
	var rope:=Geo.new()
	var pages:=Geo.new()
	var home_light:=Geo.new()
	var weir_bed:=Geo.new()
	var weir_flow:=Geo.new()
	_ground(land)
	_stream(land,orchard,water,rain)
	_dry_reach(weir_bed,weir_flow)
	_rim(land,orchard)
	_worked_lanes(land)
	for i in Layout.PEARS.size():
		_pear(orchard,Layout.PEARS[i],.78+rng.randf()*.46,i)
	_gate(orchard,glow)
	_bell_frame(orchard,rope)
	_mirror_well(orchard,well)
	_dry_weir(orchard,gate)
	_chalk_board(orchard,glow,pages)
	_spindle_porch(orchard)
	_home(orchard,glow,home_light)
	Rooms.new().build(rooms,glow)
	models={ 'land':land.surface.commit(), 'rooms':rooms.surface.commit(),
		'orchard':orchard.surface.commit(), 'glow':glow.surface.commit(),
		'water':water.surface.commit(), 'rain':rain.surface.commit(), 'well':well.surface.commit(),
		'gate':gate.surface.commit(), 'rope':rope.surface.commit(), 'pages':pages.surface.commit(),
		'home_light':home_light.surface.commit(), 'weir_bed':weir_bed.surface.commit(), 'weir_flow':weir_flow.surface.commit() }

func _ground(g: Geo) -> void:
	for zr in [Vector2(-23,Layout.BANK.x),Vector2(Layout.BANK.y,23)]:
		var cols:=90
		var rows:=ceili((zr.y-zr.x)/.6)
		var w:=Layout.BOUNDS.size.x/cols
		var d: float=(zr.y-zr.x)/rows
		var points: Array[Vector3]=[]
		var paint: Array[Color]=[]
		for j in rows+1:
			for i in cols+1:
				var x:=Layout.BOUNDS.position.x+i*w
				var z: float=zr.x+j*d
				var scale:=.06*sin(x*1.7+z*.44)+.07*sin(x*.59-z*.704)+.05*cos(z*2.35+x*.38)
				var fade:=Layout.wear(Vector2(x,z))
				var edge:=smoothstep(20.8,27.,absf(x))*.16
				var shore:=.13*(1.-smoothstep(.0,1.7,absf(z-clampf(z,Layout.BANK.x,Layout.BANK.y))))
				points.append(Vector3(x,-.012+.023*scale,z))
				paint.append(LOAM.lerp(TREAD,fade*.91).lightened(scale-edge-shore))
		for j in rows:
			for i in cols:
				var a:=j*(cols+1)+i
				var b:=a+cols+1
				g.tile(points[a],points[a+1],points[b+1],points[b],[paint[a],paint[a+1],paint[b+1],paint[b]])
	for i in 1150:
		var x:=rng.randf_range(-26.8,26.8)
		var z:=rng.randf_range(-22.8,22.8)
		if z>Layout.BANK.x and z<Layout.BANK.y: continue
		if Layout.wear(Vector2(x,z))>.43 or _inside_house(Vector2(x,z)): continue
		var p:=Vector3(x,-.01,z)
		var tone:=LOAM.lerp(Color('#858b69'),rng.randf_range(.15,.80))
		for j in 3:
			var t:=rng.randf_range(0,TAU)
			var d:=Vector3(cos(t),0,sin(t))
			var r:=p+d*rng.randf_range(.035,.075)
			g.tri(r,r+d*.048,r+Vector3.UP*rng.randf_range(.055,.185)+d*.088,tone,d.cross(Vector3.UP))
			g.tri(r+d*.048,r,r+Vector3.UP*rng.randf_range(.055,.185)+d*.088,tone.darkened(.13),-d.cross(Vector3.UP))

func _inside_house(p: Vector2) -> bool:
	for h in Layout.HOUSES.values():
		var b:=Rect2(h[0]-h[1]*.5,h[1])
		if b.grow(.20).has_point(p): return true
	return false

func _stream(land: Geo,g: Geo,w: Geo,rain: Geo) -> void:
	var z0:=Layout.BANK.x
	var z1:=Layout.BANK.y
	var depth:=-.385
	w.quad(Vector3(-19.1,depth,z0-.24),Vector3(32,depth,z0-.24),Vector3(32,depth,z1+.24),Vector3(-19.1,depth,z1+.24),Color.WHITE,Vector3.UP)
	for z in [z0,z1]:
		var toward:=Vector3(0,0,1 if z==z0 else -1)
		for i in range(-48,49):
			var x:=i*.59
			var p:=Vector3(x,-.26,z)+toward*.074
			land.quad(Vector3(x-.3,-.012,z),Vector3(x+.3,-.012,z),p+Vector3(.3,-.29,0),p+Vector3(-.3,-.29,0),ROCK.darkened(.12+.1*sin(i*2.4)),toward)
			var under:=false
			for b in Layout.SPANS:
				if x>b.x-.28 and x<b.y+.28: under=true
			if under: continue
			if i%3!=0:
				g.stone(p+Vector3.UP*.17,Vector3(.65+rng.randf()*.43,.33+rng.randf()*.16,.47+rng.randf()*.18),ROCK,rng.randf()*6.)
			else:
				for j in 3:
					var foot:=p+Vector3(rng.randf_range(-.21,.21),.05,0)+toward*rng.randf_range(.0,.48)
					var top:=foot+Vector3(-.12,rng.randf_range(.49,.95),.11)
					g.span(foot,top,.046,Color('#79836d'),4,.5)
					g.span(top,top+Vector3(-.015,.15,.018),.071,BARK,5,.75)
	for i in Layout.SPANS.size():
		var span: Vector2=Layout.SPANS[i]
		var x:=(span.x+span.y)*.5
		var width:=span.y-span.x
		var blocks:=i!=0
		for j in 10:
			var z:=z0-.40+j*.44
			if not blocks:
				g.box(Vector3(x,-.042,z),Vector3(width+.13,.116,.425),BARK.lightened(.16*sin(j*6.8)))
			else:
				for k in range(-2,3):
					g.box(Vector3(x+k*width*.198,-.044,z),Vector3(width*.195,.132,.426),ROCK.lerp(TREAD,.61+.13*sin(j*2.2+k*3.1)))
				if i==2:
					for k in [-1,1]: g.box(Vector3(x+k*.88,.026,z),Vector3(.17,.016,.41),ROCK.darkened(.24))
		for sx in [span.x,span.y]:
			g.box(Vector3(sx,-.185,-3.2),Vector3(.31,.28,4.35),BARK if not blocks else ROCK.darkened(.24))
			if i==1:
				for j in 9:
					g.box(Vector3(sx,.335,z0-.12+j*.425),Vector3(.235,.72,.413),ROCK.lightened(.10*sin(j*3.42)))
				g.box(Vector3(sx,.74,-3.2),Vector3(.29,.105,4.08),ROCK.lightened(.22))
			else:
				for k in range(-2,3):
					g.box(Vector3(sx,.42,-3.2+k*.96),Vector3(.246,.93,.21),BARK.darkened(.16))
				for y in [.34,.75]:
					g.box(Vector3(sx,y,-3.2),Vector3(.157,.088,4.07),BARK.lightened(.14))
	for i in 225:
		var x:=rng.randf_range(-26.6,26.6)
		var z:=rng.randf_range(z0+.10,z1-.10)
		var p:=Vector3(x,rng.randf_range(.03,2.65),z)
		var d:=Vector3(.017+.018*rng.randf(),-.095-rng.randf()*.105,0)
		var tint:=Color(rng.randf(),0,0,rng.randf_range(.16,.60))
		rain.tri(p,p+d,p+d+Vector3.RIGHT*.016,tint,Vector3.BACK)
		rain.tri(p,p+d,p+d+Vector3.BACK*.015,tint,Vector3.RIGHT)

func _dry_reach(bed: Geo,flow: Geo) -> void:
	var y:=-.385
	var z0:=Layout.BANK.x-.24
	var z1:=Layout.BANK.y+.24
	var start:=-32.0
	var end:=-19.1
	flow.quad(Vector3(start,y,z0),Vector3(end,y,z0),Vector3(end,y,z1),Vector3(start,y,z1),Color.WHITE,Vector3.UP)
	var tone:=Color('#5c574f')
	for i in 48:
		var a:=lerpf(start,end,i/48.)
		var b:=lerpf(start,end,(i+1)/48.)
		for j in 9:
			var c:=lerpf(z0,z1,j/9.)
			var d:=lerpf(z0,z1,(j+1)/9.)
			bed.quad(Vector3(a,y-.17,c),Vector3(b,y-.17,c),Vector3(b,y-.17,d),Vector3(a,y-.17,d),tone.lightened(.11*sin(i*3.1+j*2.7)),Vector3.UP)
	for i in 27:
		var p:=Vector3(lerpf(-26.8,-19.35,i/27.), y-.10, -3.2+sin(i*4.77)*1.13)
		bed.stone(p,Vector3(.32,.23,.27),ROCK.lightened(.08*sin(i)),i)
		if i%3==0:
			var dir:=Vector3(cos(i),0,sin(i))
			var cross:=dir.cross(Vector3.UP)
			var q:=p+Vector3(.2,.039,.18)
			bed.span(q-dir*.13,q+dir*.23,.151,GLASS.lightened(.23),5,.27)
			bed.tri(q+dir*.21,q+dir*.33+cross*.089,q+dir*.33-cross*.089,GLASS,Vector3.UP)
			bed.stone(q-dir*.127,Vector3(.039,.035,.038),IRON,4.)

func _rim(land: Geo,g: Geo) -> void:
	for side in [-1,1]:
		for i in range(-12,13):
			var z:=i*1.94
			if z<Layout.BANK.y+.60 and z>Layout.BANK.x-.74: continue
			var p:=Vector3(side*27.30,.39,z)
			land.stone(p,Vector3(2.46,1.3+rng.randf()*.8,2.53),ROCK.darkened(.16),rng.randf()*7.2)
			land.stone(p+Vector3(side*2.7,.3,.25),Vector3(5.,2.8+rng.randf()*2.0,4.6),LOAM.darkened(.30),rng.randf()*7.2)
		for i in range(-15,16):
			if abs(i)<2: continue
			var x:=i*1.82
			var p:=Vector3(x,.26,side*23.48)
			land.stone(p,Vector3(2.50,1.61+rng.randf()*.88,2.64),ROCK.darkened(.19),rng.randf()*6.)
	for i in 36:
		var yaw:=TAU*i/36.
		if i in [17,18,19]: continue
		var radius:=rng.randf_range(36.0,67.0)
		var p:=Vector3(sin(yaw)*radius,-2.38,cos(yaw)*radius)
		var height:=2.5+rng.randf_range(2.,11.0)*(.5+.5*absf(sin(yaw*1.46)))
		land.stone(p,Vector3(rng.randf_range(10.,28.),height*1.6,rng.randf_range(11.,17.)),ROCK.darkened(rng.randf_range(.16,.38)),rng.randf()*6.)
	for i in range(-5,6):
		if abs(i)<2: continue
		for side in [-1,1]:
			var x:=i*2.31
			var p:=Vector3(x,0,side*(22.5+.18*sin(i)))
			g.box(p+Vector3.UP*.76,Vector3(.21,1.52,.23),Rooms.OAK,.14*sin(i))
			for offset in [.43,.76,1.03]:
				g.span(p+Vector3(-.93,offset-.044,0),p+Vector3(.93,offset,.10),.12,BARK,5)
	# Only the path back carries ochre soil beyond the last gate.
	for i in 16:
		var z:=-23.0-i*1.17
		var x:=sin(i*.18)*3.1
		var next:=sin((i+1)*.18)*3.1
		var y:=-.10-i*.087
		land.quad(Vector3(x-1.6,y,z),Vector3(x+1.6,y,z),Vector3(next+1.6,y-.087,z-1.17),Vector3(next-1.6,y-.087,z-1.17),TREAD.lightened(.10),Vector3.UP)
		for k in [-1,1]:
			var p:=Vector3(x+k*4.9,y-.24,z)
			land.stone(p,Vector3(7.86,.94,2.1),LOAM.lightened(.08*sin(i*3.23)),i)

func _worked_lanes(g: Geo) -> void:
	for i in 141:
		var u:=rng.randf_range(-2.1,2.1)
		var z:=rng.randf_range(5.2,22.85)
		var x:=u+.58*sin(.198*(z-5.0))
		var r:=rng.randf_range(.12,.49)
		g.stone(Vector3(x,.001,z),Vector3(r,.049,r*.61),TREAD.lerp(ROCK,.24+.26*cos(i*4.4)),rng.randf()*6.0)
	for i in 70:
		var phase:=i*TAU/70.
		var d:=Vector3(sin(phase),0,cos(phase))
		var r:=rng.randf_range(3.46,4.34)
		var p:=Vector3(0,.01,-16.43)+d*r
		g.stone(p,Vector3(.49,.08,.45),ROCK.lerp(TREAD,rng.randf()*.6),phase)

func _pear(g: Geo,p: Vector3,s: float,index: int) -> void:
	var crown:=p+Vector3(.23*cos(index*2.0),2.15*s,.22*sin(index))
	g.span(p,crown,.54*s,BARK,7,.54)
	for i in 5:
		var phase:=i*TAU/5.+index*1.85
		var dir:=Vector3(cos(phase),0,sin(phase))*s
		var root_tip:=p+dir*.72-Vector3.UP*.06
		g.span(p+Vector3.UP*.19,root_tip,.195*s,BARK,5,.22)
		var joint:=crown+dir*(.59+.24*sin(index+i*.62))+Vector3.UP*s*.37
		var tip:=joint+dir*.81+Vector3.UP*s*(.37+.22*cos(i*3.+index))
		g.span(crown-Vector3.UP*(.33+.13*sin(i*2.0)),joint,.254*s,BARK.lightened(.07),6,.55)
		g.span(joint,tip,.151*s,BARK,5,.31)
		for j in [-1,0,1]:
			var next: Vector3=tip+dir.rotated(Vector3.UP,j*.69)*(.42-.15*absf(j))+Vector3.UP*(.63+.11*j)
			g.span(joint.lerp(tip,.61),next,.065*s,BARK.lightened(.14),5,.18)
			var leaves:=PEAR.lerp(Color('#708a81'),rng.randf()*.75)
			g.stone(next,Vector3(.94,.69,.76)*s,leaves,rng.randf()*7.)
			for k in 3:
				var a:=rng.randf_range(0,TAU)
				var q:=next+Vector3(cos(a)*.38,-.16+rng.randf()*.44,sin(a)*.38)*s
				g.stone(q,Vector3(.22,.153,.177)*s,Color('#cbc3a5').lerp(PEAR,rng.randf()),a)
		if index in [1,5,10]:
			var q:=tip-Vector3.UP*.18
			g.span(tip,q,.024,BARK,4)
			g.stone(q,Vector3(.118,.177,.118),Color('#aa9c61'),phase)

func _gate(g: Geo,e: Geo) -> void:
	for p: Vector3 in Layout.GATE:
		var sign_x:=signf(p.x)
		g.stone(p+Vector3.UP*1.23,Vector3(1.02,2.69,.99),ROCK,sign_x*1.54)
		for j in 4:
			var a:=p+Vector3(0,.34+j*.54,-.205)
			var b:=a+Vector3(-sign_x*(.49+.15*j),.28+j*.2,.125*sin(j))
			g.span(a,b,.44-.069*j,GLASS.darkened(j*.06),5,.08)
			e.span(a+Vector3(0,.01,.16),b+Vector3(0,.01,.025),.040,GLASS.lightened(.27),3,.25)
		g.stone(p+Vector3.UP*2.73,Vector3(.74,1.74,.64),GLASS.darkened(.36),1.+sign_x)
		for j in 4:
			var q:=p+Vector3(sign_x*(.68+j*.33),.16,.41*cos(j*2.))
			g.stone(q,Vector3(.49,.42+.14*j,.43),ROCK.lerp(GLASS,.61),j*3.3)

func _bell_frame(g: Geo,rope: Geo) -> void:
	for p: Vector3 in Layout.BELL_FRAME:
		g.box(p+Vector3.UP*1.68,Vector3(.49,3.22,.47),BARK.darkened(.34))
		g.box(p+Vector3.UP*.14,Vector3(.64,.29,.64),ROCK)
		g.span(p+Vector3.UP*2.3,p+Vector3(-signf(p.x)*1.0,3.20,0),.21,Rooms.WOOD)
		for j in 4:
			g.box(p+Vector3(0,1.04+.21*j,.243),Vector3(.19,.084,.031),Rooms.BRASS,.12*sin(j))
	var p:=Vector3(0,3.25,5.6)
	g.box(p,Vector3(4.95,.28,.48),Rooms.WOOD)
	for i in 15:
		var q:=Vector3((i-7)*.268,.021,5.6)
		g.box(q,Vector3(.261,.073,1.63),Rooms.WOOD.lightened(.116*sin(i*2.76)))
		for z in [-.67,.67]: g.box(q+Vector3(0,.041,z),Vector3(.04,.018,.052),IRON)
	g.span(p+Vector3.DOWN*.14,p+Vector3.DOWN*.38,.092,IRON,5)
	Rooms.bell(g,p+Vector3.DOWN*.35,.67,Color('#61605d'),true)
	for side in [-1,1]:
		g.span(p+Vector3(side*2.56,.20,.0),p+Vector3(side*3.05,.26,.0),.108,Rooms.BRASS,5,.76)
		for i in 19:
			var x:=-2.77+i*.292
			var a:=p+Vector3(x,.91,-.037)
			var b:=p+Vector3(x,.20,side*.88)
			var w:=Vector3.RIGHT*.284
			var shingle:=ROCK.darkened(.21+.11*sin(i*2.71))
			g.quad(a,a+w,b+w,b,shingle,Vector3.UP)
			g.quad(a,b,b+w,a+w,shingle.darkened(.32),Vector3.DOWN)
		g.span(p+Vector3(-2.77,.91,0),p+Vector3(2.77,.91,0),.16,Rooms.ASH)
	rope.span(p+Vector3(1.2,-.12,.10),p+Vector3(.88,-1.34,.08),.053,Rooms.CREAM,7)
	rope.span(p+Vector3(.88,-1.34,.08),p+Vector3(.91,-1.55,.14),.054,Rooms.CREAM,7)
	rope.stone(p+Vector3(.91,-1.58,.14),Vector3(.189,.189,.189),Rooms.OAK,3.)

func _mirror_well(g: Geo,water: Geo) -> void:
	var p: Vector3=Layout.FIT.well[0]*Vector3(1,0,1)
	g.lathe(p,[Vector2(.86,0),Vector2(.87,.75),Vector2(.90,.82),Vector2(.90,.91),
		Vector2(.61,.91),Vector2(.57,.84),Vector2(.57,.53)],ROCK,22)
	for i in 22:
		var a:=Vector3(cos(i*TAU/22.),0,sin(i*TAU/22.))
		var b:=Vector3(cos((i+1)*TAU/22.),0,sin((i+1)*TAU/22.))
		water.tri(p+Vector3.UP*.778,p+a*.572+Vector3.UP*.778,p+b*.572+Vector3.UP*.778,Color.WHITE,Vector3.UP)
		for y in [.21,.48,.754]:
			g.span(p+a*.871+Vector3.UP*y,p+b*.871+Vector3.UP*y,.041,TREAD,4)
	for x in [-1,1]:
		g.box(p+Vector3(x*.79,.58,0),Vector3(.18,1.20,.19),Rooms.OAK)
		g.box(p+Vector3(x*.79,1.29,0),Vector3(.18,.19,.19),GLASS.darkened(.3))
	g.span(p+Vector3(-.84,1.35,0),p+Vector3(.84,1.35,0),.14,Rooms.ASH,5)
	g.span(p+Vector3(-.32,1.35,0),p+Vector3(-.32,.964,.108),.052,Rooms.CREAM,5)
	g.lathe(p+Vector3(-.32,.91,.108),[Vector2(.11,0),Vector2(.14,.226),Vector2(.104,.234),Vector2(.096,.074),Vector2(0,.067)],BARK,9)

func _dry_weir(g: Geo,gate: Geo) -> void:
	var p: Vector3=Layout.FIT.sluice[0]*Vector3(1,0,1)
	for x in [-1.60,1.60]:
		g.box(p+Vector3(x,1.24,0),Vector3(.33,2.52,.42),Rooms.OAK)
		for y in [.18,.80,1.92]:
			g.box(p+Vector3(x,y,0),Vector3(.385,.139,.455),IRON)
	for i in range(-4,5):
		var x:=i*.30
		gate.box(p+Vector3(x,.68,0),Vector3(.282,1.37,.163),BARK.lightened(.13*sin(i*3.1)))
	g.box(p+Vector3(0,2.16,0),Vector3(3.63,.18,.43),Rooms.WOOD)
	for side in [-1,1]:
		gate.span(p+Vector3(side*1.38,.22,.11),p+Vector3(side*.27,1.18,.11),.148,Rooms.WOOD,4)
		gate.box(p+Vector3(side*.59,1.03,.109),Vector3(.17,.18,.095),IRON,.20*side)
		gate.span(p+Vector3(side*.58,1.03,.16),p+Vector3(side*.65,.89,.253),.12,Rooms.BRASS,6,.47)
	g.span(p+Vector3(.25,2.15,0),p+Vector3(.25,1.42,.09),.058,Rooms.ASH,6)
	g.lathe(p+Vector3(.25,2.28,0),[Vector2(.15,0),Vector2(.16,.27),Vector2(.075,.35),Vector2(0,.35)],IRON,8)

func _chalk_board(g: Geo,e: Geo,pages: Geo) -> void:
	var p: Vector3=Layout.FIT.wall[0]
	g.box(p,Vector3(.20,2.65,2.24),Rooms.OAK)
	for i in range(-3,4):
		var at:=p+Vector3(.10,.19,.3*i)
		g.box(at,Vector3(.10,1.99,.29),IRON.lightened(.10*sin(i*2.16)))
		for j in range(-2,3):
			var z:=.098*sin(j*2.1+i)+at.z
			var y:=1.52+j*.21
			var tall:=.06+.05*sin(j*7.1+i)
			g.span(Vector3(at.x+.067,y,z-.086),Vector3(at.x+.067,y+.035,z+.074),.028,Rooms.CREAM,4)
			g.span(Vector3(at.x+.070,y,z-.024),Vector3(at.x+.070,y+tall,z+.024),.023,Rooms.CREAM,4)
	g.box(Vector3(p.x+.04,.998,p.z+.22),Vector3(.36,.091,1.62),BARK)
	var chest: Vector3=Layout.FIT.pages[0]
	g.box(chest,Vector3(.91,.76,1.44),BARK.darkened(.13))
	g.box(chest+Vector3.UP*.372,Vector3(.94,.081,1.47),Rooms.HANDBLUE)
	for k in [-1,1]:
		g.box(chest+Vector3(.467,.0,k*.49),Vector3(.03,.89,.103),Rooms.BRASS)
		pages.box(chest+Vector3(.06,.437,k*.452),Vector3(.65,.02,.28),Rooms.CREAM.lerp(Rooms.ASH,.19*k),k*.088)
	g.lathe(chest+Vector3(-.25,.41,-.25),[Vector2(.095,0),Vector2(.095,.12),Vector2(.052,.15),Vector2(0,.13)],Rooms.BRASS,9)
	e.stone(chest+Vector3(-.25,.585,-.25),Vector3(.05,.101,.05),Rooms.LIGHT,0)

func _spindle_porch(g: Geo) -> void:
	var p:=Vector3(-4.82,0,5.0)
	for x in [-.65,.65]:
		for z in [-.62,.55]:
			g.box(p+Vector3(x,1.07,z),Vector3(.156,2.14,.161),Rooms.OAK)
	for i in range(-4,5):
		var a:=p+Vector3(i*.20,2.31,-.85)
		var b:=p+Vector3(i*.20,2.04,.85)
		g.span(a,b,.269,Rooms.HANDBLUE.lightened(.10*sin(i*2.2)),4)
	g.box(Vector3(-4.82,.85,4.76),Vector3(1.45,.105,.63),BARK)
	for x in [-.59,.59]:
		g.box(Vector3(-4.82+x,.42,4.76),Vector3(.16,.84,.42),Rooms.OAK)
		g.stone(Vector3(-4.82+x,1.,4.76),Vector3(.25,.22,.21),Rooms.CREAM.lerp(Rooms.RUST,.45+x*.66),1.2+x)
	g.span(Vector3(-5.12,.96,4.57),Vector3(-4.44,.95,4.94),.044,Rooms.ASH,5)

func _home(g: Geo,e: Geo,home_light: Geo) -> void:
	for sign_x in [-1,1]:
		var p:=Vector3(sign_x*2.33,0,-22.55)
		g.box(p+Vector3.UP*1.28,Vector3(.32,2.56,.34),Rooms.OAK)
		g.box(p+Vector3.UP*2.56,Vector3(.44,.16,.42),Rooms.ASH)
		g.span(p+Vector3.UP*2.61,p+Vector3(-sign_x*.62,3.04,0),.24,Rooms.WOOD)
		var light:=p+Vector3(-sign_x*.44,1.75,-.10)
		g.box(light,Vector3(.34,.10,.35),Rooms.OAK)
		home_light.box(light+Vector3.UP*.21,Vector3(.17,.23,.17),Rooms.LIGHT)
		for x in [-1,1]:
			for z in [-1,1]:
				g.box(light+Vector3(x*.145,.22,z*.13),Vector3(.047,.44,.047),IRON)
		g.box(light+Vector3.UP*.47,Vector3(.36,.095,.35),Rooms.OAK)
	g.span(Vector3(-1.75,3.04,-22.55),Vector3(1.75,3.04,-22.55),.22,Rooms.WOOD)
	for i in 3:
		var p:=Vector3(-3.8+i*4.3,-1.34,-41.7-i*.76)
		g.box(p+Vector3.UP*1.32,Vector3(3.88,2.67,2.84),ROCK.darkened(.44))
		var a:=p+Vector3(-2.01,2.59,1.68)
		var b:=p+Vector3(2.01,2.59,1.68)
		var c:=p+Vector3(0,4.33,1.68)
		g.tri(a,b,c,ROCK.darkened(.50),Vector3.BACK)
		g.quad(a,c,c-Vector3.BACK*3.51,a-Vector3.BACK*3.51,ROCK.darkened(.43),Vector3.UP)
		g.quad(b,c,c-Vector3.BACK*3.51,b-Vector3.BACK*3.51,ROCK.darkened(.43),Vector3.UP)
		e.box(p+Vector3(.64,1.78,1.428),Vector3(.465,.541,.067),Rooms.LIGHT)

func _dress_bells(record: Dictionary,matte: Material,luminous: Material) -> void:
	if record.get('beyond.life')==1:
		var p:=Vector3(1.63,.081,-21.95)
		var g:=Geo.new()
		var e:=Geo.new()
		g.lathe(p,[Vector2(.095,0),Vector2(.093,.037),Vector2(.045,.044),Vector2(.046,.22),Vector2(0,.224)],Rooms.CREAM,10)
		e.stone(p+Vector3.UP*.262,Vector3(.059,.09,.055),Rooms.LIGHT,1.4)
		Geo.mount(self,'Sânziene candle at the threshold',g.surface.commit(),matte,false)
		Geo.mount(self,'Candle flame',e.surface.commit(),luminous,false)
	elif record.get('beyond.life')==2:
		var p:=Vector3(-7.12,.28,5.47)
		var g:=Geo.new()
		g.stone(p,Vector3(.38,.275,.48),Rooms.CREAM,2.4)
		g.span(p+Vector3(-.09,.098,-.14),p+Vector3(.09,.134,.18),.066,Rooms.HANDBLUE,5)
		Geo.mount(self,'Sânziana’s bedding bundle',g.surface.commit(),matte,false)
	if record.get('beyond.death')==2:
		var p:=Vector3(0,2.847,5.6)
		var g:=Geo.new()
		for i in 48:
			var phase:=i*TAU/48.
			var radial:=Vector3(cos(phase),0,sin(phase))
			var cross:=radial.cross(Vector3.UP)
			var a:=p+radial*.674+Vector3.UP*(.002 if i%2==0 else .024)
			g.span(a-cross*.022,a+cross*.023+Vector3.DOWN*.039,.013,Rooms.BRASS,3)
		Geo.mount(self,'Names struck on the bell lip',g.surface.commit(),matte,false)

func _dress_oath(record: Dictionary,cast: Dictionary,matte: Material,luminous: Material) -> void:
	var choice: int=record.get('valley.oath',-1)
	if choice<0: return
	var pact: int=record.get('beyond.parley',-1)
	var solid:=Geo.new()
	var glow:=Geo.new()
	var lug:=Vector3(-1.08,.88,-17.15)
	var label: String
	match choice:
		0:
			label='Life · oil and blankets for the new watch'
			for x in [-1.04,.94]: _watch_lantern(solid,glow,Vector3(x,.88,-17.36))
			for i in 3:
				solid.box(Vector3(.5,.91+i*.096,-17.88),Vector3(.70-i*.08,.084,.42),Rooms.RUST.lightened(.095*i))
		1:
			var luca := cast.has('Luca')
			label='Death · Luca’s place' if luca else 'Death · the carter’s place'
			var mark:=Vector3(6.25,.94,-9.62) if luca else Vector3(1.02,.88,-17.37)
			_watch_lantern(solid,glow,mark)
			if luca:
				solid.span(mark+Vector3(-.22,.04,.33),mark+Vector3(.24,.04,.53),.063,Rooms.ASH,5)
				solid.box(mark+Vector3(.26,.061,.55),Vector3(.14,.11,.14),IRON,.40)
			else:
				for i in 12:
					var a:=Vector3(cos(i*TAU/12),0,sin(i*TAU/12))*.24
					var b:=Vector3(cos((i+1)*TAU/12),0,sin((i+1)*TAU/12))*.24
					var p:=mark+Vector3(-.35,.043,-.27)
					solid.span(p+a,p+b,.047,Rooms.ASH,6)
					if i%2==0: solid.span(p,p+a,.031,Rooms.OAK,5)
		_:
			label='Covenant · a common ledger' if pact!=1 else 'Covenant · two sides of the watch'
			_watch_lantern(solid,glow,lug)
			_watch_lantern(solid,glow,Vector3(1.06,.88,-17.15))
			for k in [-1,1]:
				var p:=Vector3(k*.34,.937,-17.79)
				solid.box(p,Vector3(.43,.079,.43),Rooms.HANDBLUE,.15*k)
				solid.box(p+Vector3.UP*.045,Vector3(.38,.022,.38),Rooms.CREAM,.15*k)
				for i in 4:
					solid.box(p+Vector3(0,.058,-.115+i*.069),Vector3(.205,.012,.017),Rooms.WOOD)
	Geo.mount(self,label,solid.surface.commit(),matte)
	Geo.mount(self,'New watch light',glow.surface.commit(),luminous,false)

func _watch_lantern(g: Geo,e: Geo,p: Vector3) -> void:
	g.box(p+Vector3.UP*.032,Vector3(.25,.099,.23),IRON)
	g.box(p+Vector3.UP*.352,Vector3(.25,.063,.23),IRON)
	for x in [-1,1]:
		for z in [-1,1]:
			g.box(p+Vector3(x*.100,.198,z*.092),Vector3(.035,.304,.036),IRON)
	e.stone(p+Vector3.UP*.181,Vector3(.102,.183,.095),Rooms.LIGHT,1.24)
