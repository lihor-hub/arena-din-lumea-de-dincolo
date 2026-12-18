extends RefCounted

const AREA := Rect2(33,-62,112,52)
const LAKE := Vector2(113,-54)
const RADII := Vector2(8,5)
const WATER := .93
const PADS := [Vector3(40,.26,-24),Vector3(53,1.34,-39),Vector3(69,.95,-24),Vector3(83,1.78,-45),
	Vector3(98,1.18,-28),Vector3(113,1.12,-48),Vector3(131,1.82,-32),Vector3(138,2.52,-54)]
const TRAILS := [
	[Vector2(20,-22),Vector2(29,-22.3),Vector2(33,-24),Vector2(36.8,-22.9),Vector2(40,-24)],
	[Vector2(40,-24),Vector2(44.2,-25.5),Vector2(47.7,-28.3),Vector2(49.8,-33.5),Vector2(53,-39)],
	[Vector2(53,-39),Vector2(55.2,-36.8),Vector2(58.6,-34.2),Vector2(61.6,-29.3),Vector2(64.9,-25.5),Vector2(67.3,-22.5),Vector2(69,-24)],
	[Vector2(69,-24),Vector2(73,-22.8),Vector2(76,-26),Vector2(79.3,-32.8),Vector2(81.3,-39.8),Vector2(83,-45)],
	[Vector2(83,-45),Vector2(87.2,-42.9),Vector2(91.4,-38.9),Vector2(94.8,-31.6),Vector2(97,-25.2),Vector2(98,-28)],
	[Vector2(98,-28),Vector2(102.6,-26.3),Vector2(106.5,-30.3),Vector2(108.5,-37.4),Vector2(110.3,-43.1),Vector2(113,-48)],
	[Vector2(113,-48),Vector2(117.5,-46.8),Vector2(121.4,-42.5),Vector2(124.7,-36.5),Vector2(127.5,-31),Vector2(130,-29.4),Vector2(131,-32)],
	[Vector2(131,-32),Vector2(135.3,-31.2),Vector2(138.7,-37.1),Vector2(136.1,-43.8),Vector2(138.5,-49.8),Vector2(138,-54)],
]
const GROUND = preload('res://forest/ground.gdshader')
const LEAF = preload('res://forest/leaf.gdshader')
const BARK = preload('res://forest/bark.gdshader')
const WATER_PAINT = preload('res://forest/lake.gdshader')
const MIST = preload('res://forest/mist.gdshader')
const FIREFLY = preload('res://forest/firefly.gdshader')

static var _ready := false
static var _paths: Dictionary = {}
static var _solids: Dictionary = {}
static var _screens: Dictionary = {}
static var _parts: Dictionary = {}

static func height(p: Vector3) -> float:
	# The altar foundation can extend one metre beyond the walkable north edge.
	if p.x <= 33.0 or p.x > 145.0 or p.z < -63.0 or p.z > -10.0:
		return 0.0
	if absf(p.x-LAKE.x)<=.86 and p.z>=-56.48 and p.z< -48.6:
		return 1.12+.279*smoothstep(-48.6,-50.13,p.z)
	return _height(Vector2(p.x,p.z))

static func blocked(p: Vector3) -> bool:
	var q := Vector2(p.x,p.z)
	if not AREA.has_point(q):
		return false
	if absf(p.x-LAKE.x)<=.86 and p.z>=-56.48 and p.z< -48.6: return false
	if _lake(q) <= 1.032:
		return true
	_prepare()
	var cell := Vector2i((q*.5).floor())
	if _solids.has(cell):
		for hit: Vector3 in _solids[cell]:
			if q.distance_squared_to(Vector2(hit.x,hit.z)) < hit.y*hit.y:
				return true
	return false

static func obscures(p: Vector3) -> bool:
	if p.x < 33.0 or p.x > 145.0 or p.z < -62.0 or p.z > -10.0:
		return false
	_prepare()
	var q := Vector2(p.x,p.z)
	var cell := Vector2i((q*.5).floor())
	if _screens.has(cell):
		for entry: Array in _screens[cell]:
			var inverse: Transform3D = entry[0]
			var bounds: AABB = entry[1]
			if bounds.has_point(inverse*p):
				return true
	return false

static func build(parent: Node3D) -> void:
	if parent.has_node('WhisperingForest'):
		return
	_prepare()
	var root := Node3D.new()
	root.name = 'WhisperingForest'
	parent.add_child(root)
	var paint := _shader(GROUND)
	_patch(root,Rect2(33,-63,112,53),Vector2i(168,82),paint,false)
	_patch(root,Rect2(145,-74,15,74),Vector2i(17,70),paint,true)
	_patch(root,Rect2(33,-74,112,11),Vector2i(132,13),paint,true)
	_patch(root,Rect2(33,-10,112,10),Vector2i(132,12),paint,true)
	_pool(root)
	_draw(root)

static func _pad_distance(q: Vector2, pad: Vector3) -> float:
	var delta := q-Vector2(pad.x,pad.z)
	return Vector2(maxf(0.0,absf(delta.x)-5.0),maxf(0.0,maxf(-9.0-delta.y,delta.y-2.0))).length()

static func _lake(p: Vector2) -> float:
	return ((p-LAKE)/RADII).length()

static func _height(q: Vector2) -> float:
	var x := maxf(0.0,q.x-33.0)
	var ground := .59+.012*x+.63*sin(q.x*.107+q.y*.142)+.47*sin(q.x*.286-q.y*.075)+.23*sin(q.y*.53+q.x*.255)
	ground += 1.15*exp(-pow((q.x-126.0)/18.0,2.0)-pow((q.y+17.0)/8.5,2.0))
	ground *= smoothstep(0.0,8.0,x)
	var lower := 0.0
	var upper := .43*x
	for pad: Vector3 in PADS:
		var d := _pad_distance(q,pad)
		if pad.x == LAKE.x:
			d = q.distance_to(Vector2(pad.x,pad.z+.45))
			d = maxf(0.0,d-1.10)
		var grade := .43*d
		lower = maxf(lower,pad.y-grade)
		upper = minf(upper,pad.y+grade)
	var h := clampf(ground,lower,upper)
	var bank := _lake(q)
	if bank<1.17:
		var bed := WATER + (bank-1.0)*1.47
		return lerpf(bed,h,smoothstep(1.0,1.17,bank))
	return h

static func _skirt(q: Vector2) -> float:
	var edge := q.clamp(Vector2(33,-63),Vector2(145,-10))
	var fade := smoothstep(0.0,12.0,edge.distance_to(q))*smoothstep(33.0,52.0,q.x)
	var roll := 1.35+.68*sin(q.x*.23+q.y*.144)+.73*sin(q.y*.25)
	return lerpf(_height(edge),roll,fade)

static func _query(p: Vector2) -> float:
	var cell := Vector2i((p*.25).floor())
	var best := 12.25
	if _paths.has(cell):
		for s: Vector4 in _paths[cell]:
			var a := Vector2(s.x,s.y)
			var d := Vector2(s.z,s.w)-a
			best = minf(best,p.distance_squared_to(a+d*clampf((p-a).dot(d)/d.length_squared(),0.0,1.0)))
	return sqrt(best)

static func _paths_init() -> void:
	for route: Array in TRAILS:
		var curve := Curve2D.new()
		curve.bake_interval = 1.04
		for i in route.size():
			var tangent: Vector2 = (route[mini(i+1,route.size()-1)]-route[maxi(i-1,0)])*.136
			curve.add_point(route[i],-tangent,tangent)
		var path := curve.get_baked_points()
		for i in range(1,path.size()):
			var a := path[i-1]
			var b := path[i]
			if a.distance_squared_to(b)<.00001:
				continue
			var lo := Vector2i(((a.min(b)-Vector2.ONE*3.5)*.25).floor())
			var hi := Vector2i(((a.max(b)+Vector2.ONE*3.5)*.25).floor())
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var cell := Vector2i(x,z)
					if not _paths.has(cell):
						_paths[cell] = []
					_paths[cell].append(Vector4(a.x,a.y,b.x,b.y))

static func _clear(p: Vector2, width: float) -> bool:
	if _query(p) < 1.10+width or _lake(p) < 1.065+width*.11:
		return false
	for pad: Vector3 in PADS:
		if _pad_distance(p,pad)<width:
			return false
	return true

static func _register(table: Dictionary, p: Vector2, r: float, hit: Variant) -> void:
	var a := Vector2i(((p-Vector2.ONE*r)*.5).floor())
	var b := Vector2i(((p+Vector2.ONE*r)*.5).floor())
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var key := Vector2i(x,z)
			if not table.has(key):
				table[key] = []
			table[key].append(hit)

static func _screen(t: Transform3D, local: AABB) -> void:
	var box := t*local
	var lo := Vector2i((Vector2(box.position.x,box.position.z)*.5).floor())
	var hi := Vector2i((Vector2(box.end.x,box.end.z)*.5).floor())
	var hit := [t.affine_inverse(),local]
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var cell := Vector2i(x,z)
			if not _screens.has(cell):
				_screens[cell] = []
			_screens[cell].append(hit)

static func _crown(kind: String, p: Vector3, size: Vector3, tint: String, yaw: float, pitch: float, solid: bool) -> void:
	var t := Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)).scaled_local(size),p)
	_record(kind,t,tint)
	if solid:
		# One animated, padded volume per rendered lobe, not one sphere per tree.
		_screen(t,AABB(Vector3(-.72,-.56,-.68),Vector3(1.44,1.14,1.36)))

static func _tree(p: Vector3, h: float, tilt: float, i: int, solid: bool) -> void:
	var lean := Vector3(sin(tilt),0,cos(tilt))*(.21+.17*sin(i))
	var trunk: String = ['4d4848','51443a','635144'][i%3]
	_rod(p-Vector3.UP*.13,p+Vector3.UP*h*.96+lean,.36+h*.021,trunk,solid)
	if solid:
		var q := Vector2(p.x,p.z)
		_register(_solids,q,.41,Vector3(p.x,.41,p.z))
	if i%3==0:
		_crown('needle',p+Vector3.UP*h*.61+lean*.67,Vector3(h*.59,h*.87,h*.56),['3a6055','476756','425c50'][(i%9)/3],tilt,.077*sin(i),solid)
		return
	for j in 3:
		var a := j*2.39+tilt
		var d := Vector3(cos(a),0,sin(a))
		var reach := (.65+.16*j)*h*.37
		var crown := p+Vector3.UP*(h*.57+j*.27+.16*sin(i+j))+d*reach+lean
		_rod(p+Vector3.UP*(h*.32+j*.20),crown,.10+h*.021,trunk,solid)
		var tint: String = ['395d51','4a694c','536e50','426461','617a51','687849'][(i+j*2)%6]
		_crown('leaf',crown,Vector3(h*.57,h*.36,h*.51),tint,a,.19*sin(j+i),solid)
	_crown('leaf',p+Vector3.UP*h*.88+lean,Vector3(h*.58,h*.40,h*.53),'557452',tilt,.087,solid)

static func _prepare() -> void:
	if _ready:
		return
	_ready = true
	_paths_init()
	var rng := RandomNumberGenerator.new()
	rng.seed = 726325
	for i in 1560:
		var q := Vector2(rng.randf_range(34.15,144.1),rng.randf_range(-61.35,-10.65))
		var thick := sin(q.x*.213+q.y*.277)*cos(q.y*.254-q.x*.118)
		if thick<-.52 or not _clear(q,1.38):
			continue
		var p := Vector3(q.x,_height(q),q.y)
		if i%6==0:
			var size := rng.randf_range(.66,1.60)
			_put('rock',p+Vector3.UP*size*.14,Vector3(size,size*.58,size*.81),['66687d','5a6672','777970'][i%3],i*.31)
			_register(_solids,q,size*.49+.09,Vector3(q.x,size*.49+.09,q.y))
		elif (i%2==0 and thick>-.32) or thick>.24:
			_tree(p,rng.randf_range(2.35,5.63),rng.randf()*TAU,i,true)
		else:
			_put('leaf',p+Vector3.UP*.36,Vector3(1.33,.68,1.20),['527054','647957','63765b'][i%3],i*.66)
			_put('leaf',p+Vector3(.34,.24,.31),Vector3(.86,.59,.79),'667957',i*.66+.5)
	for i in 4200:
		var q := Vector2(rng.randf_range(33.35,144.65),rng.randf_range(-61.77,-10.23))
		if not _clear(q,.34) or sin(q.x*.61+q.y*.31)*cos(q.y*.73)<-.41:
			continue
		var p := Vector3(q.x,_height(q),q.y)
		var size := rng.randf_range(.31,.77)
		_put('grass',p,Vector3(size,size*.85,size),['758258','84935e','687c5b','8e8661'][i%4],i*2.39)
		if i%7==0:
			for j in 3:
				var bloom := p+Vector3(cos(j*2.39)*.15,size*.48+.033+j*.035,sin(j*2.39)*.15)
				_put('rock',bloom,Vector3(.108,.070,.108),['d7b8d5','dac392','bdafd3','deb89e'][i%4],i*.72)
	for xz in [Vector2(42,-30),Vector2(63,-30),Vector2(87,-47),Vector2(98,-28),Vector2(112,-53),Vector2(132,-35)]:
		var q: Vector2 = xz
		var tint := 'aa79b3' if q.x==98.0 else ('8cbdbb' if q.x>105.0 else '677e91')
		var base := WATER if q.x==112.0 else _height(q)
		_put('mist',Vector3(q.x,base+.49,q.y),Vector3(15.8,1,7.3),tint,q.x*.11)
		_put('mist',Vector3(q.x-1.9,base+.87,q.y+1.15),Vector3(10.3,1,4.4),tint,q.x*.17)
		if q.x in [98.0,112.0]:
			_put('mist',Vector3(q.x+.52,base+.82,q.y-1.75),Vector3(11.4,1,1.73),tint,.29,1.04)
		for j in 23:
			var f := q+Vector2(rng.randf_range(-6.3,6.3),rng.randf_range(-4.3,4.3))
			var p := Vector3(f.x,maxf(_height(f),base)+rng.randf_range(.30,2.24),f.y)
			var size := rng.randf_range(.021,.055)
			_put('fly',p,Vector3.ONE*size,'eadb87' if q.x<110 else 'a7ded1')
	for j in 42:
		var a := TAU*j/42.0
		var q := LAKE+Vector2(cos(a),sin(a))*RADII*(1.042+.027*sin(j*2.31))
		if absf(q.x-LAKE.x)<1.02 and q.y>LAKE.y:
			continue
		var p := Vector3(q.x,_height(q),q.y)
		if j%4==0:
			_put('rock',p+Vector3.UP*.11,Vector3(.81,.34,.61),'697586',a)
		elif j%2==0 or sin(a*5.0)>.27:
			_put('grass',p,Vector3(.63,1.26,.64),'859077',a)
			_put('grass',p+Vector3(.17,0,.12),Vector3(.40,.81,.39),'778c75',a+.7)
		if sin(a*3.0+.69)>.62:
			var leaf := LAKE+Vector2(cos(a),sin(a))*RADII*(.82+.09*sin(j*2.39))
			var pad := Vector3(leaf.x,WATER+.03,leaf.y)
			_put('rock',pad,Vector3(.37,.018,.30),'567f68',a)
			if j%3==0:
				_put('rock',pad+Vector3.UP*.049,Vector3(.145,.094,.133),'cdb1ce',a)
	for j in 77:
		var q := Vector2(rng.randf_range(37,156),float([-66.0,-6.9][j%2])+rng.randf_range(-2.2,2.2))
		_tree(Vector3(q.x,_skirt(q),q.y),rng.randf_range(2.3,4.75),rng.randf()*TAU,j,false)

static func _put(kind: String, p: Vector3, size: Vector3, tint: String, yaw := 0.0, pitch := 0.0) -> void:
	_record(kind,Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)).scaled_local(size),p),tint)

static func _record(kind: String, placement: Transform3D, tint: String) -> void:
	if not _parts.has(kind):
		_parts[kind] = []
	_parts[kind].append([placement,Color(tint)])

static func _rod(a: Vector3, b: Vector3, radius: float, tint: String, solid: bool) -> void:
	var frame := Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(radius,a.distance_to(b),radius))
	var t := Transform3D(frame,(a+b)*.5)
	_record('wood',t,tint)
	if solid:
		_screen(t,AABB(Vector3(-.68,-.52,-.68),Vector3(1.36,1.04,1.36)))

static func _shader(code: Shader) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = code
	return paint

static func _show(root: Node3D, mesh: Mesh, paint: Material, label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

static func _patch(root: Node3D, area: Rect2, cells: Vector2i, paint: Material, skirt: bool) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var stride := cells.x+1
	var step := area.size/Vector2(cells)
	for j in range(cells.y+1):
		for i in range(cells.x+1):
			var p := area.position+Vector2(i,j)*step
			var h := _skirt(p) if skirt else _height(p)
			vertices.append(Vector3(p.x,h+.019,p.y))
	for j in range(cells.y+1):
		for i in range(cells.x+1):
			var a := j*stride+i
			var p := Vector2(vertices[a].x,vertices[a].z)
			var dx := vertices[j*stride+mini(i+1,cells.x)].y-vertices[j*stride+maxi(i-1,0)].y
			var dz := vertices[mini(j+1,cells.y)*stride+i].y-vertices[maxi(j-1,0)*stride+i].y
			normals.append(Vector3(-dx/(step.x*2.0),1.0,-dz/(step.y*2.0)).normalized())
			var wash := .5+.27*sin(p.x*1.12+p.y*.47)+.18*sin(p.y*1.83-p.x*.74)
			var grove := .5+.44*sin(p.x*.213+p.y*.277)*cos(p.y*.254-p.x*.118)
			var color := Color('394d49').lerp(Color('6c8053'),grove).lerp(Color('576a50'),wash*.26)
			var shore := _lake(p)
			color = color.lerp(Color('756f64'),1.0-smoothstep(1.0,1.24,shore))
			var lane := _query(p)
			color = color.lerp(Color('534d40'),.53*(1.0-smoothstep(1.10,1.61,lane)))
			color = color.lerp(Color('9b7c58').lerp(Color('c2a277'),wash*.68),1.0-smoothstep(.72,1.32,lane))
			colors.append(color)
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
	_show(root,mesh,paint,'Banks' if skirt else 'ForestFloor')

static func _pool(root: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 80:
		var a := TAU*i/80.0
		var b := TAU*(i+1)/80.0
		for p in [Vector2.ZERO,Vector2.from_angle(a),Vector2.from_angle(b)]:
			var q: Vector2 = LAKE+p*RADII
			surface.set_normal(Vector3.UP)
			surface.set_uv(p*.5+Vector2.ONE*.5)
			surface.add_vertex(Vector3(q.x,WATER+.017,q.y))
	_show(root,surface.commit(),_shader(WATER_PAINT),'LakeOfTheIele')

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.set_color(ink)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

static func _canopy() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loops: Array[PackedVector3Array] = []
	for ring in 3:
		var points := PackedVector3Array()
		for i in 10:
			var a := TAU*i/10.0+ring*.18
			var v := Vector3(cos(a),0,sin(a))
			var r: float = [.34,.52,.33][ring]
			var y := (ring-1)*.31+.092*sin(i*2.39+ring*1.49)
			points.append(v*(r+.09*sin(i*2.41+ring*.81))+Vector3.UP*y)
		loops.append(points)
	for i in 10:
		var next := (i+1)%10
		var dark := Color.WHITE.darkened(.17+.14*sin(i*2.19))
		_face(surface,Vector3.DOWN*.49,loops[0][next],loops[0][i],dark.darkened(.22))
		for row in 2:
			_face(surface,loops[row][i],loops[row][next],loops[row+1][i],dark)
			_face(surface,loops[row][next],loops[row+1][next],loops[row+1][i],dark.lightened(.11))
		_face(surface,loops[2][i],loops[2][next],Vector3(.069,.51,-.033),dark.lightened(.26))
	return surface.commit()

static func _needles() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in 4:
		var y := -.36+tier*.176
		var width := .56-tier*.112
		var rim := PackedVector3Array()
		for i in 12:
			var a := TAU*i/12.0+tier*.42
			var r := width*(.74+.26*(i%2)+.09*sin(i*2.4+tier))
			rim.append(Vector3(cos(a)*r,y-.083*(i%2),sin(a)*r))
		for i in 12:
			var j := (i+1)%12
			var shade := Color.WHITE.darkened(.16+.12*cos(i*2.17+tier))
			var hub := Vector3(.055*sin(tier),y+.30,.04*cos(tier))
			_face(surface,rim[i],rim[j],hub,shade)
			_face(surface,Vector3.UP*(y-.055),rim[j],rim[i],shade.darkened(.24))
	return surface.commit()

static func _grass() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := i*2.399
		var d := Vector3(cos(a),0,sin(a))
		var foot := d*.095
		var wing := Vector3(-d.z,0,d.x)*.049
		_face(surface,foot-wing,foot+wing,foot*3.47+Vector3.UP*(.40+i*.113),Color.WHITE)
	return surface.commit()

static func _draw(root: Node3D) -> void:
	var wood := CylinderMesh.new()
	wood.height = 1.0
	wood.bottom_radius = .50
	wood.top_radius = .27
	wood.radial_segments = 7
	wood.rings = 0
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 2
	var mote := SphereMesh.new()
	mote.radial_segments = 5
	mote.rings = 2
	var haze := PlaneMesh.new()
	haze.size = Vector2.ONE
	var forms := {'wood':wood,'rock':rock,'leaf':_canopy(),'needle':_needles(),'grass':_grass(),'mist':haze,'fly':mote}
	var dirt := StandardMaterial3D.new()
	dirt.vertex_color_use_as_albedo = true
	dirt.vertex_color_is_srgb = true
	dirt.roughness = 1.0
	var blade := dirt.duplicate() as StandardMaterial3D
	blade.cull_mode = BaseMaterial3D.CULL_DISABLED
	var leaf := _shader(LEAF)
	var materials := {'wood':_shader(BARK),'rock':dirt,'leaf':leaf,'needle':leaf,'grass':blade,'mist':_shader(MIST),'fly':_shader(FIREFLY)}
	for kind: String in _parts:
		var entries: Array = _parts[kind]
		var group: Mesh = forms[kind]
		# Group geometry in small cells, so the web renderer can drop unseen woodland.
		var chunks := {}
		for entry: Array in entries:
			var t: Transform3D = entry[0]
			var key := Vector2i((Vector2(t.origin.x,t.origin.z)/24.0).floor()) if kind in ['wood','rock','leaf','needle','grass'] else Vector2i.ZERO
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append(entry)
		for chunk: Array in chunks.values():
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = group
			batch.instance_count = chunk.size()
			for i in chunk.size():
				batch.set_instance_transform(i,chunk[i][0])
				batch.set_instance_color(i,chunk[i][1])
			var item := MultiMeshInstance3D.new()
			item.multimesh = batch
			item.material_override = materials[kind]
			item.extra_cull_margin = .6 if kind=='fly' else .23
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(item)
