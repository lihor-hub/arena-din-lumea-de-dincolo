extends RefCounted

const WEST := Rect2(-85,-62,52,52)
const PADS := [Vector3(-38,.14,-33),Vector3(-49,1.35,-21),Vector3(-62,3.20,-32),
	Vector3(-75,5.05,-22),Vector3(-76,6.65,-48),Vector3(-56,4.72,-54)]
const TRAILS := [
	[Vector2(-33,-33),Vector2(-38,-33),Vector2(-43,-35.9),Vector2(-48,-37.4),Vector2(-53,-35.6),Vector2(-58,-33),Vector2(-62,-32)],
	[Vector2(-43,-35.9),Vector2(-43.8,-31.4),Vector2(-45.6,-27.8),Vector2(-49.3,-25.5),Vector2(-50.7,-23),Vector2(-49,-21)],
	[Vector2(-62,-32),Vector2(-65,-30.8),Vector2(-69.8,-29.6),Vector2(-72.3,-26.5),Vector2(-73,-23.9),Vector2(-75,-22)],
	[Vector2(-62,-32),Vector2(-65,-34.9),Vector2(-66.6,-38.5),Vector2(-71.6,-39.4),Vector2(-74.2,-41.8),Vector2(-71.5,-44.3),Vector2(-74.2,-46.0),Vector2(-76,-48)],
	[Vector2(-53,-35.6),Vector2(-51.5,-40.5),Vector2(-54,-43.1),Vector2(-58,-44.4),Vector2(-58.9,-46.9),Vector2(-54.5,-48.3),Vector2(-53.5,-50.5),Vector2(-56,-54)],
	[Vector2(-56,-53.2),Vector2(-60.5,-51.8),Vector2(-65.5,-50.7),Vector2(-69.5,-51.2),Vector2(-73,-48.3),Vector2(-76,-48)],
]

static var _segments: PackedVector4Array
static var _grown := false
static var path_cells:Dictionary={}
static var _collisions: Dictionary = {}
static var _crowns:Dictionary={}
static var _props: Dictionary = {}

static func height(p: Vector3) -> float:
	# The abbey foundation extends one metre beyond the walkable southern edge.
	if p.x >= -33.0 or p.x < -85.0 or p.z < -63.0 or p.z > -10.0:
		return 0.0
	return _west_height(Vector2(p.x,p.z))

static func blocked(p: Vector3) -> bool:
	if not WEST.has_point(Vector2(p.x,p.z)):
		return false
	_prepare()
	var q := Vector2(p.x,p.z)
	var key := Vector2i((q*.5).floor())
	if _collisions.has(key):
		for obstacle: Vector3 in _collisions[key]:
			if q.distance_squared_to(Vector2(obstacle.x,obstacle.z)) < obstacle.y*obstacle.y:
				return true
	return false

static func build(ground: Node3D) -> void:
	if ground.has_node('Uplands'):
		return
	_prepare()
	var root := Node3D.new()
	root.name = 'Uplands'
	ground.add_child(root)
	var meadow := StandardMaterial3D.new()
	meadow.vertex_color_use_as_albedo = true
	meadow.vertex_color_is_srgb = true
	meadow.roughness = 1.0
	meadow.albedo_color = Color('e5dbe2')
	_patch(root,Rect2(-85,-63,52,53),Vector2i(104,106),0,meadow)
	_patch(root,Rect2(-106,-79,21,82),Vector2i(24,82),4,meadow)
	_patch(root,Rect2(-85,-79,52,16),Vector2i(104,18),4,meadow)
	_patch(root,Rect2(-85,-10,52,13),Vector2i(104,16),4,meadow)
	_patch(root,Rect2(33,-61,30,51),Vector2i(51,77),1,meadow)
	_patch(root,Rect2(33,-3,26,23),Vector2i(43,41),2,meadow)
	_patch(root,Rect2(-33,-84,66,22),Vector2i(80,34),3,meadow)
	_draw(root,meadow)

static func _pad_distance(q: Vector2, site: Vector2) -> float:
	var d := q-site
	var edge := Vector2(maxf(0.0,absf(d.x)-4.5),maxf(0.0,maxf(-9.0-d.y,d.y-1.0)))
	return minf(edge.length(),maxf(0.0,d.length()-2.0))

static func _west_height(q: Vector2) -> float:
	var u := maxf(0.0,-33.0-q.x)
	var fade := smoothstep(0.0,8.0,u)
	var wave := .41*sin(q.y*.22+u*.14)+.32*sin(u*.29-q.y*.109)+.14*sin(q.y*.45+u*.34)
	var crown := 2.23*exp(-pow((u-43.0)/13.1,2.0)-pow((q.y+48.0)/12.1,2.0))
	var shoulder := 1.22*exp(-pow((u-25.0)/15.0,2.0)-pow((q.y+55.0)/11.5,2.0))
	var roll := .67*exp(-pow((u-10.0)/9.9,2.0)-pow((q.y+23.0)/8.7,2.0))
	var value := (.137*u +wave+crown+shoulder+roll)*fade
	# Grade envelopes meet the flat foundations without pinching into an abrupt bank.
	var lower := 0.0
	var upper := .48*u
	for pad: Vector3 in PADS:
		var spread := _pad_distance(q,Vector2(pad.x,pad.z))*.48
		lower = maxf(lower,pad.y-spread)
		upper = minf(upper,pad.y+spread)
	return clampf(value,lower,upper)

static func _skirt_height(p: Vector2) -> float:
	var edge := p.clamp(Vector2(-85,-63),Vector2(-33,-10))
	var d := p.distance_to(edge)
	var outer := 4.4 + 2.3*sin(p.y*.138+p.x*.15) + 1.65*sin(p.x*.229-p.y*.044)
	var flank := smoothstep(0.0,12.0,-p.x-33.0)
	var h := lerpf(_west_height(edge),outer*flank,smoothstep(0.0,14.0,d))
	# Taper away from the original brook where the north skirt meets the old vale.
	if p.y>-10.0:
		var clear_brook := smoothstep(-59.0,-43.0,p.x)*smoothstep(-10.0,-8.7,p.y)
		h = lerpf(h,-.038,clear_brook)
	return h+.018

static func _east_height(p: Vector2, zone: int) -> float:
	var x := p.x
	var z := p.y
	if zone in [1,2]:
		var inward := x-33.0
		var contour := inward+sin(z*.149)*1.44+sin(z*.33)*.49
		var steps := floorf(contour/3.65)+smoothstep(.64,.97,fposmod(contour,3.65)/3.65)
		var fold := .53+.47*exp(-pow((z+26.0)/25.0,2.0)) if zone==1 else .51
		var edge := sin(PI*smoothstep(-61.0,-9.3,z))*.67+.33 if zone==1 else smoothstep(-3.0,4.0,z)
		return .018+smoothstep(0.0,4.0,inward)*maxf(0.0,steps*.80+sin(z*.27)*.64+sin(x*.48+z*.31)*.23)*fold*edge
	return .018+smoothstep(0.0,10.5,-z-62.0)*(1.7+.66*sin(x*.13)+3.6*pow(absf(sin(x*.076)),2.0))

static func _path_distance(q: Vector2) -> float:
	var best := 25.0
	for s in _segments:
		if absf(q.x-s.x)>6.0 or absf(q.y-s.y)>6.0:
			continue
		var a := Vector2(s.x,s.y)
		var d := Vector2(s.z,s.w)-a
		best = minf(best,q.distance_squared_to(a+d*clampf((q-a).dot(d)/d.length_squared(),0.0,1.0)))
	return sqrt(best)

static func _clear(p: Vector2, margin: float) -> bool:
	if _path_distance(p)<1.02+margin:
		return false
	for pad: Vector3 in PADS:
		if _pad_distance(p,Vector2(pad.x,pad.z))<margin:
			return false
	return true

static func obscures(p:Vector3) -> bool:
	var cell:=Vector2i(floori(p.x*.5),floori(p.z*.5))
	if not _crowns.has(cell): return false
	for ball:Vector4 in _crowns[cell]:
		if p.distance_squared_to(Vector3(ball.x,ball.y,ball.z))<ball.w: return true
	return false

static func _crown(p:Vector3,r:float) -> void:
	for x in range(floori((p.x-r)*.5),floori((p.x+r)*.5)+1):
		for z in range(floori((p.z-r)*.5),floori((p.z+r)*.5)+1):
			var key:=Vector2i(x,z)
			if not _crowns.has(key): _crowns[key]=[]
			_crowns[key].append(Vector4(p.x,p.y,p.z,r*r))

static func _hit(p: Vector2, radius: float) -> void:
	var a := Vector2i(((p-Vector2.ONE*radius)*.5).floor())
	var b := Vector2i(((p+Vector2.ONE*radius)*.5).floor())
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var key := Vector2i(x,z)
			if not _collisions.has(key):
				_collisions[key] = []
			_collisions[key].append(Vector3(p.x,radius,p.y))

static func _prepare() -> void:
	if _grown:
		return
	_grown = true
	for path: Array in TRAILS:
		var curve := Curve2D.new()
		curve.bake_interval = 1.04
		for i in path.size():
			var bend: Vector2 = (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)])*.13
			curve.add_point(path[i],-bend,bend)
		var line := curve.get_baked_points()
		for i in range(1,line.size()):
			var a := line[i-1]
			var b := line[i]
			if a.distance_squared_to(b)>.00001:
				_segments.append(Vector4(a.x,a.y,b.x,b.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 69262
	for i in 550:
		var q := Vector2(rng.randf_range(-84.3,-34.1),rng.randf_range(-61.4,-10.65))
		var glade := sin(q.x*.27+q.y*.20)*cos(q.y*.24-q.x*.11)
		if glade < -.37 or not _clear(q,1.18):
			continue
		var p := Vector3(q.x,_west_height(q),q.y)
		var yaw := rng.randf()*TAU
		if i%5==0:
			var size := rng.randf_range(.41,1.35)
			_put('rock',p+Vector3.UP*size*.14,Vector3(size,size*.53,size*.83),['606578','727580','77786e'][i%3],yaw)
			_hit(q,size*.51+.10)
		elif i%3!=0 and glade>-.05:
			var h:=rng.randf_range(2.4,4.65)
			if i%4==0 or q.x> -45: _beech(p,h,yaw,i)
			else: _fir(p,h,yaw,i)
			_hit(q,.35)
		else:
			_put('rock',p+Vector3.UP*.15,Vector3(.74,.37,.67),'5f7357',yaw)
	for i in 3600:
		var q := Vector2(rng.randf_range(-84.7,-33.3),rng.randf_range(-61.8,-10.2))
		if not _clear(q,.27) or sin(q.x*.64+q.y*.24)*cos(q.y*.71)<-.38:
			continue
		var p := Vector3(q.x,_west_height(q),q.y)
		var size := rng.randf_range(.26,.64)
		var yaw := rng.randf()*TAU
		_put('grass',p,Vector3(size,size*.82,size),['6a8056','778856','64785d','949464'][i%4],yaw)
		if i%5==0:
			for j in 3:
				var flower := p+Vector3(cos(j*2.39)*.15,size*.48+.035+j*.023,sin(j*2.39)*.15)
				_put('rock',flower,Vector3(.105,.068,.107),['dcc280','c4adc7','e3bab4'][i%3],yaw)
	# Treeline on the far slopes keeps the edge of the playable meadow out of view.
	for i in 210:
		var q:=Vector2(rng.randf_range(-98,-35),rng.randf_range(-73,-1))
		if WEST.grow(1.8).has_point(q): continue
		_fir(Vector3(q.x,_skirt_height(q),q.y),rng.randf_range(2.1,5.6),i*1.83,i)
	for i in 30:
		var q := Vector2(35.9+(i%6)*3.11+1.26*sin(i*1.32),-19.0-floorf(i/6.0)*5.77+1.04*cos(i*2.16))
		var y := _east_height(q,1)
		_put('hay',Vector3(q.x,y+.43,q.y),Vector3(1.06,.88,1.01),'ad8f55',i*.81)
		_put('hay',Vector3(q.x,y+.79,q.y),Vector3(.74,.49,.79),'bd9b5b',i*.81)
	for i in 47:
		var q := Vector2(rng.randf_range(37.8,53),rng.randf_range(-57.4,-14.5))
		if i%3!=0 or q.y<-38.0:
			_fir(Vector3(q.x,_east_height(q,1),q.y),rng.randf_range(1.55,3.14),rng.randf()*TAU,i)

static func _patch(root: Node3D, area: Rect2, cells: Vector2i, zone: int, paint: Material) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var stride := cells.x+1
	var step := area.size/Vector2(cells)
	for j in range(cells.y+1):
		for i in range(cells.x+1):
			var p := area.position+Vector2(i,j)*step
			var h := _west_height(p)+.018 if zone==0 else (_skirt_height(p) if zone==4 else _east_height(p,zone))
			vertices.append(Vector3(p.x,h,p.y))
	for j in range(cells.y+1):
		for i in range(cells.x+1):
			var a := j*stride+i
			var p := Vector2(vertices[a].x,vertices[a].z)
			var dx := vertices[j*stride+mini(i+1,cells.x)].y-vertices[j*stride+maxi(i-1,0)].y
			var dz := vertices[mini(j+1,cells.y)*stride+i].y-vertices[maxi(j-1,0)*stride+i].y
			var normal := Vector3(-dx/(step.x*2.0),1.0,-dz/(step.y*2.0)).normalized()
			normals.append(normal)
			var grain := .52+.19*sin(p.x*1.4+p.y*.63)+.14*sin(p.y*2.7-p.x*.75)+.11*sin(p.x*4.5+p.y*5.7)
			var tint := Color('586f54').lerp(Color('84935d'),clampf(grain,0.0,1.0))
			if zone==0 or zone==4:
				var belt := sin(p.x*.22+p.y*.13)*cos(p.y*.287-p.x*.09)
				tint = tint.lerp(Color('556d69'),.35+.32*belt).lerp(Color('8b8370'),smoothstep(.028,.16,1.0-normal.y)*.71)
				var distance := _path_distance(p)
				if zone==0 and distance<.67: path_cells[Vector2i(p*2)]=true
				tint = tint.lerp(Color('6b6549'),.54*(1.0-smoothstep(.72,1.17,distance)))
				tint = tint.lerp(Color('a58d64').lerp(Color('c5ac83'),grain),1.0-smoothstep(.60,.96,distance+.15*(grain-.5)))
			elif zone in [1,2]:
				var furl := .5+.5*sin((p.x-33.0+1.44*sin(p.y*.149))*TAU/3.65)
				tint = tint.lerp(Color('a19462'),.42*furl*smoothstep(33.0,39.0,p.x))
			colors.append(tint)
	for j in cells.y:
		for i in cells.x:
			var a := j*stride+i
			indices.append_array(PackedInt32Array([a,a+1,a+stride,a+1,a+stride+1,a+stride]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = paint
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)

static func _put(kind: String, p: Vector3, size: Vector3, tint: String, yaw := 0.0, pitch := 0.0) -> void:
	if not _props.has(kind):
		_props[kind] = []
	_props[kind].append([Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)).scaled_local(size),p),Color(tint)])

static func _beech(p:Vector3,h:float,yaw:float,seed:int) -> void:
	_crown(p+Vector3.UP*h*.73,h*.46)
	_put('box',p+Vector3.UP*h*.33,Vector3(.24,h*.78,.22),'75635b',yaw,.06)
	for j in 5:
		var a:=yaw+j*2.39
		var reach:=Vector3(sin(a),0,cos(a))*h*.18
		var tip:=p+Vector3.UP*h*(.58+j*.074)+reach
		_put('box',tip-reach*.55-Vector3.UP*h*.12,Vector3(.095,h*.36,.11),'63524d',a,.64)
		var tone:=Color(['a95534','788644','c18332','7a884c'][seed%4]).lightened(j*.062)
		_put('rock',tip,Vector3(.53,.43,.50)*h,tone.to_html(false),a,.23)

static func _fir(p: Vector3, h: float, yaw: float, seed: int) -> void:
	_crown(p+Vector3.UP*h*.47,h*.34)
	_put('box',p+Vector3.UP*h*.36,Vector3(.15,h*.83,.15),'554a48',yaw)
	for j in 4:
		var w := h*(.51-.102*j)
		var tint: String = ['3f5853','496651','577153','637950'][j]
		var center:=p+Vector3(.034*j,h*(.38+.175*j),.045*sin(j))
		_put('fir',center,Vector3(w,h*.47,w*.94),tint,yaw+.62*j,.065*sin(seed+j))
		if j<3:
			for k in 4:
				var a:=yaw+k*PI*.5+j*.67
				_put('fir',center+Vector3(sin(a)*w*.32,-h*.088,cos(a)*w*.32),Vector3(w*.42,h*.32,w*.55),tint,a,-.68)

static func _taper(radius: float, top: float, sides: int) -> CylinderMesh:
	var shape := CylinderMesh.new()
	shape.height = 1.0
	shape.bottom_radius = radius
	shape.top_radius = top
	shape.radial_segments = sides
	shape.rings = 0
	return shape

static func _grass() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i*2.39
		var foot := Vector3(cos(a),0,sin(a))*.10
		var wing := Vector3(-sin(a),0,cos(a))*.042
		surface.set_normal(Vector3.UP)
		surface.add_vertex(foot-wing)
		surface.add_vertex(foot+wing)
		surface.add_vertex(foot*2.1+Vector3.UP*(.40+i*.15))
	return surface.commit()

static func _draw(root: Node3D, paint: StandardMaterial3D) -> void:
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 2
	var grass := paint.duplicate() as StandardMaterial3D
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var forms := {'box':BoxMesh.new(),'fir':_taper(.5,.015,7),'hay':_taper(.5,.18,8),'rock':rock,'grass':_grass()}
	for kind: String in _props:
		var entries: Array = _props[kind]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = forms[kind]
		batch.instance_count = entries.size()
		for i in entries.size():
			batch.set_instance_transform(i,entries[i][0])
			batch.set_instance_color(i,entries[i][1])
		var item := MultiMeshInstance3D.new()
		item.multimesh = batch
		item.material_override = grass if kind=='grass' else paint
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(item)
