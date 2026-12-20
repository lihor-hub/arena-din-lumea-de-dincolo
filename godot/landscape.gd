extends Node3D

const Horezu = preload('res://horezu/layout.gd')
const ParishLand = preload('res://horezu/terrain.gd')
const Parish = preload('res://horezu/architecture.gd')
const Uplands = preload('res://uplands.gd')
const Forest = preload('res://forest.gd')
const WoodArt = preload('res://woodland_art.gd')
var woods:=Node3D.new()
const HighlandArt = preload('res://highland_art.gd')
const Flock = preload('res://flock.gd')
var flock:=Flock.new()
const Journey = preload('res://journey.gd')
const GROUND = preload('res://landscape/ground.gdshader')
const BROOK = preload('res://landscape/brook.gdshader')
const SKY = preload('res://landscape/sky.gdshader')
const MIST = preload('res://landscape/mist.gdshader')
const FORD = preload('res://landscape/ford.gdshader')
const MILLRACE = preload('res://landscape/millrace.gdshader')
const MIN_X := -33.0
const MAX_X := 33.0
const MIN_Z := -62.0
const MAX_Z := 14.0
const CLEAR := 2.5
const DECK := 2.67
const PALETTES := ['455753', '57674a', '68744c', '707b57', '394b49', '7e8158']
const SLATE := ['4e5365', '595c69', '424856', '505769', '5c626d']
const TIMBER := '544333'
const DARK := '353447'
const RUTS := Vector2i(442,389)
const ROAD_ORIGIN := Vector2(-42,MIN_Z)

var _sites: Dictionary
var _doors: Dictionary = {}
var _occluders: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _pieces: Dictionary = {}
var _forms: Dictionary = {}
var _solids: Dictionary = {}
var _roads: PackedVector4Array = []
var _road_widths: PackedFloat32Array = []
var _root: Node3D
var _festival: Node3D
var _celebrating := false
var ground_paint: ShaderMaterial
var brook: ShaderMaterial
var sky_paint: ShaderMaterial
var lamps: Array[Node3D]=[]
var _mill_wheel: Node3D
var mill_running := true

func build(sites: Dictionary) -> void:
	if is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_festival = null
	_mill_wheel = null
	_sites = sites.duplicate()
	add_child(flock)
	flock.position=surface(Journey.SITES.sheep)
	flock.build()
	lamps.clear()
	_doors.clear()
	for id in ['toader','forge','manor']:
		if _sites.has(id):
			var offset := -.5 if id=='toader' else (.5 if id=='forge' else 0.0)
			_doors[id] = _site(id)+Vector3(offset,0,-2.5)
	_occluders.clear()
	_solids.clear()
	_roads.clear()
	_road_widths.clear()
	_pieces.clear()
	_rng.seed = 734121
	_root = Node3D.new()
	add_child(_root)
	_shapes()
	_atmosphere()
	_road_network()
	_terrain()
	_bridge()
	_village()
	Parish.build(self)
	ParishLand.dress(self)
	_settlements()
	_landmarks()
	_new_landmarks()
	_clues()
	_bell()
	_zone_dressing()
	_scatter()
	ParishLand.dress_meadow_edge(self)
	_flush(_root)
	_festival_lights()
	for node in _root.get_children():
		if node is OmniLight3D and node.position.z> -10: lamps.append(node)

func doors() -> Dictionary:
	return _doors.duplicate()

func _process(dt: float) -> void:
	if mill_running and is_instance_valid(_mill_wheel):
		_mill_wheel.rotate_object_local(Vector3.RIGHT, dt*.64)

func celebrate(on: bool) -> void:
	_celebrating = on
	if is_instance_valid(_festival):
		_festival.visible = on

func build_woods() -> void:
	woods.name='Codru'
	add_child(woods)
	Forest.build(woods)
	WoodArt.build(woods,_sites,height)

func height(p:Vector3) -> float:
	if p.z> -10 or p.z<MIN_Z: return 0.0
	if p.x>MAX_X and p.x<=145: return Forest.height(p)
	return Uplands.height(p) if p.x<MIN_X else 0.0

func surface(p:Vector3) -> Vector3:
	p.y=height(p)
	return p

func can_stand(p: Vector3) -> bool:
	if not Journey.inside(p.x,p.z): return false
	if p.x>MAX_X: return not (Forest.blocked(p) or WoodArt.blocked(p))
	if p.x<MIN_X:
		if flock.visible and absf(p.x-flock.position.x)<5 and Flock.blocked(p-flock.position): return false
		return not (Uplands.blocked(p) or HighlandArt.blocked(p))
	if absf(p.x) > DECK and absf(p.z - _waterline(p.x)) < _waterwidth(p.x) + 0.30:
		return false
	var q := Vector2(p.x, p.z)
	var cell := Vector2i((q * .25).floor())
	if _solids.has(cell):
		for obstacle: Rect2 in _solids[cell]:
			if obstacle.has_point(q):
				return false
	return true

func _site(id: String) -> Vector3:
	return _sites.get(id, Vector3.ZERO)

func _near_site(p: Vector3, radius: float = CLEAR) -> bool:
	for where: Vector3 in _sites.values():
		if Vector2(p.x - where.x, p.z - where.z).length_squared() < radius * radius:
			return true
	return false

func clear_view(p: Vector3) -> bool:
	if p.x>MAX_X and p.z<=-10: return not (Forest.obscures(p) or WoodArt.blocked(p))
	if p.x<MIN_X: return not (Uplands.blocked(p) or HighlandArt.obscures(p,height))
	if Parish.blocks_view(p): return false
	var point := Vector2(p.x,p.z)
	for obstacle in _occluders:
		if obstacle.has_point(point): return false
	return true

func _solid(p: Vector3, w: float, d: float) -> void:
	# Narrow fences must cover at least one node of the half-metre navigation grid.
	var size := (Vector2(w, d) + Vector2.ONE * 0.22).max(Vector2.ONE*.52)
	var rect := Rect2(Vector2(p.x, p.z) - size * .5, size)
	var lo := Vector2i((rect.position * .25).floor())
	var hi := Vector2i((rect.end * .25).floor())
	for z in range(lo.y, hi.y+1):
		for x in range(lo.x, hi.x+1):
			var cell := Vector2i(x,z)
			if not _solids.has(cell):
				_solids[cell] = []
			_solids[cell].append(rect)

func _shaded(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _show(mesh: Mesh, mat: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = p
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(item)
	return item

func _cylinder(bottom: float, top: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = 1.0
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh

func _shapes() -> void:
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 2
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5:
		var a := j * 2.39
		var foot := Vector3(cos(a), 0, sin(a)) * (.04 + .017 * j)
		var s := Vector3(cos(a + PI/2), 0, sin(a + PI/2)) * .056
		blades.set_normal(Vector3.UP)
		blades.add_vertex(foot - s)
		blades.add_vertex(foot + s)
		blades.add_vertex(foot * 3.2 + Vector3.UP * (.57 + .11 * j))
	_forms = {'box': BoxMesh.new(), 'beam': _cylinder(.5, .42, 6), 'spire': _cylinder(.5, .08, 7),
		'pine': _pine_bough(), 'rock': stone, 'grass': blades.commit(), 'fern': _fern_mesh(),
		'wheel': _cylinder(.5, .5, 12), 'amber': _cylinder(.5, .34, 6)}

func _facet(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.set_color(ink)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func _pine_bough() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hem := PackedVector3Array()
	var crown := PackedVector3Array()
	for i in 12:
		var a := TAU*i/12.0
		var radial := Vector3(cos(a),0,sin(a))
		var fringe := .48 + .082*sin(i*2.39) - .09*(i%2)
		hem.append(radial*fringe + Vector3.UP*(-.38 + .117*sin(i*2.2)))
		crown.append(radial*(.225 + .04*cos(i*1.72)) + Vector3.UP*(-.01 + .055*cos(i)))
	for i in 12:
		var j := (i+1)%12
		var light := Color.WHITE.darkened(.07 + .13 * (1.0-cos(i*2.1))*.5)
		_facet(surface,hem[i],hem[j],crown[j],light.darkened(.10))
		_facet(surface,hem[i],crown[j],crown[i],light)
		_facet(surface,crown[i],crown[j],Vector3(.054,.50,-.019),light.lightened(.14))
		_facet(surface,Vector3.DOWN*.43,hem[j],hem[i],light.darkened(.21))
	return surface.commit()

func _fern_mesh() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := 2.4*i
		var d := Vector3(cos(a),0,sin(a))
		var wing := Vector3(-d.z,0,d.x)
		var last := Vector3.ZERO
		for j in range(1,5):
			var frac := j/4.0
			var stalk := d*frac*.58 + Vector3.UP*(.40*sin(frac*1.96))
			var w := .17*(1.0-frac+.12)
			for s in [-1,1]:
				var tip: Vector3 = stalk+wing*s*w-d*w*.42+Vector3.UP*.021
				_facet(surface,last,stalk,tip,Color('c3d2c1') if s==1 else Color('a6bbaa'))
			last = stalk
	return surface.commit()

func _put(shape: String, p: Vector3, size: Vector3, tint: String, yaw := 0.0, pitch := 0.0, shadow := false) -> void:
	_piece(shape, Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)).scaled_local(size), p), tint, shadow)

func _piece(shape: String, transform: Transform3D, tint: String, shadow := false) -> void:
	var key := shape + ('+' if shadow else '')
	if not _pieces.has(key):
		_pieces[key] = []
	_pieces[key].append([transform, Color(tint)])

func _timber(a: Vector3, b: Vector3, width: float, tint: String = TIMBER, shadow := false, shape := 'beam') -> void:
	var basis := Basis(Quaternion(Vector3.UP, (b-a).normalized())).scaled_local(Vector3(width, a.distance_to(b), width))
	_piece(shape, Transform3D(basis, (a+b)*.5), tint, shadow)

func _flush(parent: Node3D) -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.94
	var glow := paint.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var grass := paint.duplicate() as StandardMaterial3D
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for key: String in _pieces:
		var shape := key.trim_suffix('+')
		var entries: Array = _pieces[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _forms[shape]
		batch.instance_count = entries.size()
		for i in entries.size():
			batch.set_instance_transform(i, entries[i][0])
			batch.set_instance_color(i, entries[i][1])
		var item := MultiMeshInstance3D.new()
		item.multimesh = batch
		if shape=='amber' and parent==_root: lamps.append(item)
		item.material_override = glow if shape == 'amber' else (grass if shape in ['grass','fern'] else paint)
		if not key.ends_with('+'):
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(item)
	_pieces.clear()

func _atmosphere() -> void:
	var sky := Sky.new()
	sky_paint = _shaded(SKY)
	sky.sky_material = sky_paint
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('a7acda')
	env.ambient_light_energy = 0.53
	env.fog_enabled = true
	env.fog_light_color = Color('666d8a')
	env.fog_density = 0.00355
	env.fog_sky_affect = .13
	var world := WorldEnvironment.new()
	world.environment = env
	_root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -152, 0)
	sun.light_color = Color('ffca96')
	sun.light_energy = 1.10
	sun.shadow_enabled = not OS.has_feature('web')
	sun.directional_shadow_max_distance = 39.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_root.add_child(sun)
	var cool := DirectionalLight3D.new()
	cool.rotation_degrees = Vector3(-26, 31, 0)
	cool.light_color = Color('bbcef9')
	cool.light_energy = 0.58
	_root.add_child(cool)
	_ridges(224.0, 40.0, '73748e', 'b18991', 1.1)
	_ridges(152.0, 43.0, '515775', '926f81', 3.8)
	_ridges(88.0, 25.0, '343f59', '626383', 0.3)
	_ridges(57.0, 9.0, '2b3c4a', '4b536b', 5.3)
	var mist := _shaded(MIST)
	for n in 3:
		var plane := PlaneMesh.new()
		plane.size = Vector2(63.0 - n*9.0, 5.5 + n*1.1)
		_show(plane, mist, Vector3(0, .48 + n*.28, [-7.1, -28.0, -48.7][n]))

func _ridges(radius: float, height: float, base: String, summit: String, phase: float) -> void:
	const STEPS := 116
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := PackedVector3Array()
	var feet := PackedVector3Array()
	var colors := PackedColorArray()
	for i in STEPS:
		var a := TAU * float(i) / STEPS
		var sides := cos(a * 3.0 + phase)
		var r := radius * (1.0 + 0.09 * sin(a * 6.0 + phase))
		var h := height * (0.50 + 0.18 * sides + 0.11 * sin(a * 11.0 - phase)
			+ 0.085 * sin(a * 19.0 + phase) + 0.045 * cos(a*29.0))
		var xz := Vector3(cos(a), 0, sin(a))
		# Keep the near panorama rings behind the western walking area.
		if radius<100 and xz.x<0: r+=65.0*smoothstep(.15,.83,-xz.x)
		if xz.x>0: r+=maxf(0,211-r)*smoothstep(.06,.68,xz.x)
		tops.append(xz*r + Vector3(0,h,-24))
		feet.append(xz*r*.83 + Vector3(0,-5,-24))
		colors.append(Color(summit).lerp(Color(base), .25 + .22 * cos(a*11.0-phase)))
	for i in STEPS:
		var j := (i+1) % STEPS
		var elbow := (tops[i]+tops[j]+feet[i]+feet[j])*.25 + Vector3.DOWN * (1.0 + .5*sin(i))
		var dark := Color(base).darkened(.14 + .14 * sin(i*1.71+phase))
		for pair in [[tops[i],colors[i]], [tops[j],colors[j]], [elbow,dark], [tops[j],colors[j]],
				[feet[j],Color(base)], [elbow,dark], [feet[j],Color(base)], [feet[i],Color(base)],
				[elbow,dark], [feet[i],Color(base)], [tops[i],colors[i]], [elbow,dark]]:
			surface.set_color(pair[1])
			surface.add_vertex(pair[0])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_show(surface.commit(), mat)

func _road_network() -> void:
	_road([Vector2(0,14), Vector2(0,9), Vector2(0,6), Vector2(.64,1.5), Vector2(.76,-2.8),
		Vector2(0,-5.7), Vector2(0,-9.6), Vector2(-.8,-14), Vector2(-.3,-18), Vector2(.9,-24),
		Vector2(0,-31), Vector2(.76,-38), Vector2(0,-45), Vector2(0,-49), Vector2(.5,-53), Vector2(0,-57), Vector2(0,-62)], 1.47)
	_road([Vector2(0,5), Vector2(-2.8,4.7), Vector2(-4.3,3.8), Vector2(-6,2)], 1.10)
	_road([Vector2(0,5), Vector2(3.9,5), Vector2(6.7,3.8), Vector2(7,2)], 1.15)
	_road([Vector2(-.4,-12), Vector2(-4.2,-11.2), Vector2(-8.8,-12.1), Vector2(-12,-14)], 1.07)
	_road([Vector2(.6,-12.4), Vector2(4.0,-11.7), Vector2(7.7,-12.6), Vector2(11,-15)], 1.14)
	_road([Vector2(.4,-21), Vector2(-2.7,-21.6), Vector2(-6,-24), Vector2(-5.5,-29), Vector2(-5,-33),
		Vector2(-9.1,-35), Vector2(-12.2,-36), Vector2(-15,-39)], 1.04)
	_road([Vector2(0,-31), Vector2(-2.6,-31.9), Vector2(-5,-33)], 1.03)
	_road([Vector2(.1,-29), Vector2(2.7,-29.6), Vector2(5,-32)], 1.06)
	_road([Vector2(.6,-37), Vector2(4.4,-38.7), Vector2(9,-41)], .94)
	for id: String in _doors:
		var p := _site(id)
		var step: Vector3 = _doors[id]
		_road([Vector2(p.x,p.z),Vector2(step.x,step.z)], .86)
	_road([Vector2(7.7,4.9),Vector2(10.6,3.2),Vector2(13.5,3.1),Vector2(16.7,4.8),Vector2(21.3,5.75)], 1.03)
	_road([Vector2(-19,1.3),Vector2(-21.7,2.1),Vector2(-24.4,1.78),Vector2(-27.6,1.28),Vector2(-29.2,2.68),Vector2(-27.6,5.22),Vector2(-24.7,5.68),Vector2(-22.2,5.22),Vector2(-21.7,2.1)], 1.04)
	_road([Vector2(3.0,-29.66),Vector2(7.65,-28.65),Vector2(10.1,-29.3),Vector2(13.6,-31.0),Vector2(17.3,-31.4),Vector2(19.8,-30.7),Vector2(23.6,-29.4),Vector2(24.4,-25.5),Vector2(23.1,-22.4),Vector2(20.3,-22.1)], .99)
	for branch in [
		['mill', [Vector2(-5.4,2.7),Vector2(-9.8,3.8),Vector2(-13.3,4.0),Vector2(-16.9,3.1)], 1.07],
		['spring', [Vector2(.2,-20.3),Vector2(4.6,-21.6),Vector2(8.7,-23.6),Vector2(13.6,-23.9),Vector2(17.5,-22.3)], .98],
		['shrine', [Vector2(-5.9,-24),Vector2(-10.2,-26),Vector2(-14.6,-29.4),Vector2(-17.1,-30.8)], .93],
		['watch', [Vector2(0,-47.7),Vector2(4,-48.9),Vector2(8.6,-49.4),Vector2(13.7,-50.5)], .96],
	]:
		if _sites.has(branch[0]):
			var points: Array[Vector2] = []
			points.assign(branch[1])
			var p := _site(branch[0])
			points.append(Vector2(p.x,p.z))
			var door_x := -1.32 if branch[0]=='mill' else (-2.20 if branch[0]=='shrine' else 0.0)
			points.append(Vector2(p.x+door_x,p.z-2.65))
			_road(points, branch[2])
	_road([Vector2(-19,-31),Vector2(-26,-32.6),Vector2(-33,-33)],.91)
	_road([Vector2(20,-22),Vector2(26,-22),Vector2(33,-24)],1.05)
	for row in [[Horezu.ROAD,1.08],[Horezu.COURT,.77],[Horezu.GRAVES,.55]]:
		var points: Array[Vector2] = []
		points.assign(row[0])
		_road(points,row[1])

func _road(points: Array[Vector2], width: float) -> void:
	var line := Curve2D.new()
	line.bake_interval = .66
	for i in points.size():
		var tangent := (points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]) * .18
		line.add_point(points[i], -tangent, tangent)
	var trail := line.get_baked_points()
	for i in range(1,trail.size()):
		var a := trail[i-1]
		var b := trail[i]
		if a.distance_squared_to(b) > .00001:
			_roads.append(Vector4(a.x,a.y,b.x,b.y))
			_road_widths.append(width)

func _routes() -> ImageTexture:
	var map := Image.create_empty(RUTS.x,RUTS.y,false,Image.FORMAT_RG8)
	var scale := (Vector2(MAX_X,MAX_Z)-ROAD_ORIGIN)/Vector2(RUTS)
	var segments := _roads.duplicate()
	var widths := _road_widths.duplicate()
	# Continue the paint along the first bends of the existing upland trail.
	# Keep these segments out of the valley scatter and navigation inputs.
	var pass_trail: Array = Uplands.TRAILS[0]
	for i in 2:
		var a: Vector2 = pass_trail[i]
		var b: Vector2 = pass_trail[i+1]
		segments.append(Vector4(a.x,a.y,b.x,b.y))
		widths.append(.91)
	for i in segments.size():
		var s := segments[i]
		var a := Vector2(s.x,s.y)
		var b := Vector2(s.z,s.w)
		var d := b-a
		var extent := Vector2.ONE*(widths[i]+.23)
		var start := Vector2i((a.min(b)-extent-ROAD_ORIGIN)/scale)
		var end := Vector2i((a.max(b)+extent-ROAD_ORIGIN)/scale)+Vector2i.ONE
		for y in range(maxi(start.y,0),mini(end.y,RUTS.y)):
			for x in range(maxi(start.x,0),mini(end.x,RUTS.x)):
				var p := ROAD_ORIGIN+(Vector2(x,y)+Vector2.ONE*.5)*scale
				var distance := p.distance_to(a+d*clampf((p-a).dot(d)/d.length_squared(),0,1))
				var width := extent.x-.16*(1.0-smoothstep(-41.0,MIN_X,p.x))
				var u := distance/width
				var coverage := clampf((1.0-u)*2.56,0,1)
				var former := map.get_pixel(x,y)
				if coverage > former.r or (coverage > .98 and u < former.g):
					map.set_pixel(x,y,Color(coverage,minf(u,1.0),0))
	return ImageTexture.create_from_image(map)

func _on_road(p: Vector3, margin: float) -> bool:
	var q := Vector2(p.x,p.z)
	for i in _roads.size():
		var s := _roads[i]
		var a := Vector2(s.x,s.y)
		var b := Vector2(s.z,s.w)
		var r := _road_widths[i]+margin
		if absf(q.x-a.x)>r+1.1 or absf(q.y-a.y)>r+1.1:
			continue
		var d := b-a
		if q.distance_squared_to(a+d*clampf((q-a).dot(d)/d.length_squared(),0,1)) < r*r:
			return true
	return false

func _waterline(x: float) -> float:
	return -7.0 + 1.28 * sin(x*.115)*smoothstep(2.8,12.0,absf(x)) + .44 * sin(x*.39)

func _waterwidth(x: float) -> float:
	return 1.65 + .24 * sin(x*.31)*sin(x*.145)

func _terrain() -> void:
	ground_paint = _shaded(GROUND)
	ground_paint.set_shader_parameter('routes',_routes())
	ground_paint.set_shader_parameter('road_origin',ROAD_ORIGIN)
	ground_paint.set_shader_parameter('road_span',Vector2(MAX_X,MAX_Z)-ROAD_ORIGIN)
	if _sites.has('ruts'):
		var p := _site('ruts')
		ground_paint.set_shader_parameter('clue_ruts',Vector2(p.x,p.z))
	for flank in [-1, 1]:
		var edge := -87.0 if flank < 0 else 41.0
		_show(_river_strip(edge,flank,false),ground_paint)
	brook = _shaded(BROOK)
	_show(_river_strip(0.0, 0, true), brook)

func _river_strip(edge: float, side: int, water: bool) -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 152:
		for v in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
			var x: float = -57.0+(i+v.x)*.75
			var mid := _waterline(x)
			var r := _waterwidth(x)
			var north := mid-r-.10
			var south := mid+r+.10
			var y := -.57 if water else 0.0
			var z := lerpf(north,south,v.y)
			if not water:
				z = lerpf(edge,north,v.y) if side < 0 else lerpf(south,edge,v.y)
			surface.set_uv(Vector2((i+v.x)/152.0,v.y))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(x,y,z))
		if not water:
			for v in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var x: float = -57.0+(i+v.x)*.75
				var low: bool = v.y == (1 if side < 0 else 0)
				var z := _waterline(x)+side*(_waterwidth(x)+(-.26 if low else .10))
				surface.set_normal(Vector3(0,.63,-side*.78))
				surface.add_vertex(Vector3(x,-.78 if low else 0.0,z))
	return surface.commit()

func _slate() -> String:
	return SLATE[_rng.randi_range(0,SLATE.size()-1)]

func _bridge() -> void:
	var z := -7.0
	_put('box', Vector3(0,-.20,z), Vector3(5.77,.30,4.76), '414557', 0, 0, true)
	for i in 8:
		for j in 7:
			_put('box',Vector3((i-3.5)*.696,-.048,z+(j-3)*.670), Vector3(.685,.096,.659),_slate())
	for side in [-1,1]:
		var x: float = side*2.83
		for i in 8:
			var dz := (i-3.5)*.63
			_put('box', Vector3(x,.162,z+dz), Vector3(.27,.325,.614), _slate(), 0, 0, true)
			_put('box', Vector3(x,.364,z+dz), Vector3(.37,.105,.625), '6c6872', 0, 0, true)
			_put('box', Vector3(x-side*.142,.189+(i%2)*.02,z+dz), Vector3(.016,.09,.09), '917960', 0, PI/4)
		for i in 11:
			var a := float(i)*PI/10
			_put('box', Vector3(x,-.75+.62*sin(a),z+1.80*cos(a)), Vector3(.36,.23,.47), _slate(), 0, a-PI/2)
		for end in [-1,1]:
			_put('box',Vector3(x,.235,z+end*2.49),Vector3(.44,.49,.43),'505265',0,0,true)
			_put('box',Vector3(x,.495,z+end*2.49),Vector3(.53,.095,.47),'756b6c',0,0,true)
		_lamp(Vector3(side*3.47,0,z+2.32), true)
	for i in 65:
		var x := _rng.randf_range(-32.8,32.8)
		if absf(x)<3.15:
			continue
		var s := -1 if i%2 else 1
		var bank := _waterline(x) + s*_waterwidth(x)
		_put('rock',Vector3(x,-.27,bank+_rng.randf_range(-.17,.23)),
			Vector3(_rng.randf_range(.33,.86),_rng.randf_range(.31,.61),_rng.randf_range(.27,.52)),_slate(),_rng.randf()*TAU)

func _lamp(p: Vector3, light_on: bool) -> void:
	_put('box',p+Vector3.UP*.13,Vector3(.41,.25,.41),'535264',0,0,true)
	_put('beam',p+Vector3.UP*.77,Vector3(.088,1.22,.088),'393342',0,0,true)
	_put('box',p+Vector3.UP*1.35,Vector3(.31,.075,.31),'403343')
	_put('amber',p+Vector3.UP*1.49,Vector3(.104,.24,.104),'ffb34e')
	for sx in [-1,1]:
		for sz in [-1,1]:
			_put('beam',p+Vector3(sx*.11,1.49,sz*.11),Vector3(.022,.24,.022),'312836')
	_put('spire',p+Vector3.UP*1.67,Vector3(.39,.21,.39),'553c44',PI/8)
	_put('rock',p+Vector3.UP*1.8,Vector3(.067,.10,.067),'9a7049')
	_solid(p,.41,.41)
	if light_on:
		var light := OmniLight3D.new()
		light.position = p + Vector3.UP*1.47
		light.light_color = Color('ff9851')
		light.light_energy = 1.45
		light.omni_range = 4.65
		light.omni_attenuation = 1.42
		_root.add_child(light)

func _village() -> void:
	for pair in [['toader','house'],['forge','forge'],['manor','manor'],['fort','fort']]:
		if not _sites.has(pair[0]):
			continue
		var p := _site(pair[0])+Vector3(0,0,-4.5)
		_building(pair[1],p)
		var s := -1.0 if p.x < 0 else 1.0
		_lamp(p+Vector3(s*3.34,0,2.1),pair[1]=='fort')
		if _doors.has(pair[0]):
			_door_marker(pair[0],p)
	for x in [-3.48,3.48]:
		_lamp(Vector3(x,0,6.1),true)
	_fence([Vector3(-19,0,5),Vector3(-14.6,0,7.4),Vector3(-10.2,0,7.7),Vector3(-5.3,0,8.5)])
	_fence([Vector3(5.2,0,8.5),Vector3(10,0,8.53),Vector3(14,0,7.23),Vector3(19,0,7.4)])
	_fence([Vector3(15,0,-18.2),Vector3(16,0,-14.5),Vector3(17.2,0,-12.1),Vector3(21,0,-11.7)])
	for p in [Vector3(-13,0,5.9), Vector3(-15,0,1.0), Vector3(14,0,6), Vector3(19,0,-2), Vector3(-12,0,-24.3)]:
		_haystack(p)

func _door_marker(id: String, p: Vector3) -> void:
	var x := -.66 if id=='toader' else (.52 if id=='forge' else 0.0)
	var face := p+Vector3(x,0,1.54)
	var lantern := face+Vector3(-.84 if id=='toader' else .87,1.74,.22)
	_timber(lantern+Vector3(0,.15,-.27),lantern+Vector3.UP*.15,.051,'4a3b3c',false,'box')
	_put('spire',lantern+Vector3.UP*.12,Vector3(.32,.132,.30),'494040',PI/8)
	_put('box',lantern+Vector3.DOWN*.101,Vector3(.207,.045,.185),'493a39')
	_put('amber',lantern,Vector3(.123,.193,.123),'ffc277')
	for side in [-1,1]:
		_put('beam',lantern+Vector3(side*.072,0,.052),Vector3(.023,.22,.023),'4a3a39')
	var light := OmniLight3D.new()
	light.position = lantern+Vector3.BACK*.20
	light.light_color = Color('ffab62')
	light.light_energy = 1.26
	light.omni_range = 4.25
	_root.add_child(light)
	var badge := face+Vector3(-.52 if id=='forge' else .12,2.25,.25)
	_put('box',badge,Vector3(.52,.38,.093),'62443e',0,0,true)
	_put('box',badge+Vector3.BACK*.056,Vector3(.444,.308,.038),'312d42')
	if id=='forge':
		_put('box',badge+Vector3(0,.047,.085),Vector3(.285,.061,.027),'e2b580')
		_put('box',badge+Vector3(0,-.013,.085),Vector3(.11,.105,.027),'e2b580')
		_put('box',badge+Vector3(0,-.078,.085),Vector3(.172,.033,.027),'e2b580')
	else:
		for i in (4 if id=='toader' else 1):
			var spin := Basis(Vector3.BACK,(i+.50)*PI/4).scaled_local(Vector3(.206,.034,.023) if id=='toader' else Vector3(.163,.163,.023))
			_piece('box',Transform3D(spin,badge+Vector3.BACK*.086),'c99c68')

func _settlements() -> void:
	# Mill green: doors face the shared drying yard, with the road looping around it.
	_croft(Vector3(-25.65,0,-2.62),0.0,4.72,3.38,0)
	_croft(Vector3(-30.15,0,3.92),PI/2,4.04,3.10,1)
	_croft(Vector3(-25.61,0,8.52),PI,4.54,3.19,0)
	_lamp(Vector3(-23.56,0,3.82),true)
	_rack(Vector3(-25.20,0,3.88),0.0)
	_market(Vector3(-28.03,0,6.03),PI*.5,'79656d')
	_fence([Vector3(-32.15,0,-.8),Vector3(-32.25,0,-3.3),Vector3(-30.0,0,-3.5),Vector3(-28.47,0,-3.5)])
	# The market street fills the space east of the smithy without closing its aisle.
	_croft(Vector3(12.81,0,-.42),0.0,4.44,3.47,1)
	_croft(Vector3(18.14,0,1.31),0.0,4.57,3.33,0)
	_market(Vector3(11.13,0,6.18),PI,'89594c')
	_market(Vector3(16.37,0,6.35),PI,'6c7d72')
	# The fort's bailey has an open west gate, and an east track out to the spring.
	_croft(Vector3(12.47,0,-34.42),0.0,4.04,2.95,2)
	_croft(Vector3(17.16,0,-35.13),0.0,4.37,3.05,2)
	_croft(Vector3(16.66,0,-27.58),PI,4.32,2.85,2)
	_stockade(Vector3(10.03,0,-36.95),Vector3(20.03,0,-37.32))
	_stockade(Vector3(10.03,0,-36.95),Vector3(10.03,0,-31.06))
	_stockade(Vector3(10.03,0,-27.81),Vector3(10.03,0,-25.34))
	_stockade(Vector3(10.03,0,-25.34),Vector3(20.03,0,-25.34))
	_stockade(Vector3(20.03,0,-37.32),Vector3(20.03,0,-32.33))
	_stockade(Vector3(20.03,0,-29.13),Vector3(20.03,0,-25.34))
	for z in [-31.08,-27.81]:
		_put('box',Vector3(10.03,.66,z),Vector3(.49,1.34,.49),'63534a',0,0,true)
		_put('box',Vector3(10.03,1.95,z),Vector3(.38,1.30,.38),'59483f',0,0,true)
		_put('spire',Vector3(10.03,2.77,z),Vector3(.53,.43,.53),'7b6858',PI/4,0,true)
		_timber(Vector3(10.03,1.89,z),Vector3(10.03,2.49,z+signf(-29.44-z)*.61),.138,'624b3f',true,'box')
	_put('box',Vector3(10.03,2.58,-29.44),Vector3(.31,.185,3.54),'74584b',0,0,true)
	_lamp(Vector3(11.25,0,-29.04),true)
	_rack(Vector3(18.36,0,-32.17),PI*.5)

func _fit(frame: Transform3D, p: Vector3, size: Vector3, ink: String, angles := Vector3.ZERO, shape := 'box', shadow := false) -> void:
	_piece(shape,frame*Transform3D(Basis.from_euler(angles).scaled_local(size),p),ink,shadow)

func _croft(p: Vector3, yaw: float, w: float, d: float, style: int) -> void:
	var frame := Transform3D(Basis(Vector3.UP,yaw),p)
	var eave := 2.22 if style==2 else 1.92
	var rise := .94 if style==2 else 1.26
	var depth := d+.47
	var slant := Vector2(depth*.5,rise).length()
	var tilt := atan2(rise,depth*.5)
	var wall: String = ['a09776','827d68','626173'][style]
	var roof: String = ['927551','624f55','4d505e'][style]
	var tiles: Array = [['a08859','977b51','9e8154','8c704d'],['775f5a','806963','6e5755','8b6960'],['656272','555564','6e6675','555260']][style]
	_fit(frame,Vector3(0,.14,0),Vector3(w+.09,.28,d+.12),'565464',Vector3.ZERO,'box',true)
	_fit(frame,Vector3(0,eave*.5,0),Vector3(w,eave,d),wall,Vector3.ZERO,'box',true)
	for sign in [-1,1]:
		_fit(frame,Vector3(0,eave+rise*.5,sign*depth*.25),Vector3(w+.46,.17,slant+.07),roof,Vector3(sign*tilt,0,0),'box',true)
		for row in 5:
			var f := (row+.53)/5.0
			for col in 10:
				var x := (col-4.5+.16*(row%2))*(w+.36)/10.0
				var z: float = sign*(depth*.5*f+sin(tilt)*.105)
				var y := eave+rise*(1.0-f)+cos(tilt)*.105
				_fit(frame,Vector3(x,y,z),Vector3((w+.36)*.097,.057,slant*.198),tiles[(row*7+col*13+style*3)%tiles.size()],Vector3(sign*tilt,0,0))
		for i in 4:
			var f := i*.224
			_fit(frame,Vector3(sign*(w*.5-.031),eave+.093+i*rise*.184,0),Vector3(.12,.22,d*(1.0-f)*.94),wall)
		var endwall: float = sign*(w*.5+.039)
		_fit(frame,Vector3(endwall,eave-.15,0),Vector3(.105,.103,d+.044),'675144')
		for edge in [-1,1]:
			_fit(frame,Vector3(endwall,eave*.55,edge*(d*.5-.12)),Vector3(.095,eave*.84,.102),'675144')
		if style==2:
			for row in 8:
				for col in 6:
					var z := (col-2.5+.22*(row%2))*d*.155
					_fit(frame,Vector3(endwall,.24+row*.226,z),Vector3(.061,.204,d*.145),SLATE[(row*7+col)%SLATE.size()])
		_fit(frame,Vector3(endwall+sign*.055,1.25,0),Vector3(.078,.55,.57),'58464a')
		_fit(frame,Vector3(endwall+sign*.100,1.25,0),Vector3(.040,.36,.33),'cda16b',Vector3.ZERO,'amber')
		_fit(frame,Vector3(endwall+sign*.125,1.25,0),Vector3(.026,.43,.045),'624d48')
		var face: float = sign*(d*.5+.027)
		for y in [.27,eave-.15]:
			_fit(frame,Vector3(0,y,face),Vector3(w+.12,.105,.093),'645044')
		for x in [-w*.5+.16,0.0,w*.5-.16]:
			_fit(frame,Vector3(x,eave*.56,face),Vector3(.11,eave*.86,.096),'675144')
		if style==2:
			for row in 8:
				for col in 8:
					var x := (col-3.5+(.21 if row%2 else -.10))*w*.119
					_fit(frame,Vector3(x,.24+row*.226,face),Vector3(w*.109,.205,.068),SLATE[(row*3+col)%SLATE.size()])
		else:
			for x in [-w*.5+.24,w*.5-.24]:
				var arm: float = .51 if x<0 else -.51
				var a := frame*Vector3(x,.43,face)
				var b := frame*Vector3(x+arm,1.06,face)
				_timber(a,b,.085,'675243',false,'box')
	var face := d*.5+.091
	_fit(frame,Vector3(-.57,.82,face),Vector3(.84,1.61,.111),'514244')
	for i in 5:
		_fit(frame,Vector3(-.90+i*.16,.79,face+.064),Vector3(.145,1.50,.041),['775748','825f4b','715245'][i%3])
	_fit(frame,Vector3(-.55,.97,face+.102),Vector3(.81,.106,.045),'473b3f')
	_fit(frame,Vector3(-.26,.83,face+.136),Vector3(.085,.089,.057),'b38659')
	_fit(frame,Vector3(-.56,.078,face+.26),Vector3(1.02,.16,.53),'6e625d')
	for x in ([w*.258,-w*.36] if style==2 else [w*.258]):
		_fit(frame,Vector3(x,1.21,face),Vector3(.66,.65,.105),'4f4143')
		_fit(frame,Vector3(x,1.21,face+.063),Vector3(.405,.473,.044),'d6a86a',Vector3.ZERO,'amber')
		_fit(frame,Vector3(x,1.21,face+.099),Vector3(.047,.55,.043),'654949')
		for side in [-1,1]:
			_fit(frame,Vector3(x+side*.36,1.21,face+.041),Vector3(.204,.53,.114),'655b5d' if style==2 else '4e6965')
	_fit(frame,Vector3(0,eave+rise,0),Vector3(w+.62,.14,.24),roof,Vector3.ZERO,'box',true)
	_fit(frame,Vector3(w*.28,eave+rise-.35,-.65),Vector3(.35,.91,.36),'615b5e',Vector3.ZERO,'box',true)
	_fit(frame,Vector3(w*.28,eave+rise+.09,-.65),Vector3(.46,.13,.43),'716569')
	var swapped := absf(sin(yaw))>.5
	var width := d if swapped else w
	var length := w if swapped else d
	_solid(p,width,length)
	_occluders.append(Rect2(Vector2(p.x-width*.5-.13,p.z-length*.5-.13),Vector2(width+.26,length+.26)))

func _stockade(a: Vector3, b: Vector3) -> void:
	var d := b-a
	var n := ceili(d.length()/.62)
	var yaw := -atan2(d.z,d.x)
	for i in n:
		var p := a.lerp(b,(i+.5)/n)
		_put('box',p+Vector3.UP*.258,Vector3(d.length()/n-.014,.514,.39),_slate(),yaw)
		for step in [-.17,.16]:
			var peg: Vector3 = p+d.normalized()*step
			var h := .70+.18*sin(i*2.39+step*8)
			_put('beam',peg+Vector3.UP*(.45+h*.5),Vector3(.23,h,.235),'61534c',yaw+.13*sin(i))
			_put('spire',peg+Vector3.UP*(.47+h),Vector3(.22,.19,.22),'7c6553',yaw)
		_solid(p,absf(d.x)/n+.32,absf(d.z)/n+.32)
	_timber(a+Vector3.UP*.83,b+Vector3.UP*.83,.111,'544644',false,'box')

func _rack(p: Vector3, yaw: float) -> void:
	var frame := Transform3D(Basis(Vector3.UP,yaw),p)
	for x in [-1.04,1.04]:
		_fit(frame,Vector3(x,.92,0),Vector3(.095,1.84,.095),'684d40')
	_fit(frame,Vector3(0,1.77,0),Vector3(2.22,.079,.084),'806048')
	for i in 5:
		var x := (i-2)*.34
		var tag: String = ['9f7951','b0a081','a16859','8e9590','a58c64'][i]
		_fit(frame,Vector3(x,1.50+.06*sin(i),.04),Vector3(.27,.40,.049),tag,Vector3(.10*sin(i),0,.12*sin(i)))
		_fit(frame,Vector3(x,1.69,.041),Vector3(.028,.12,.021),'d0b596')

func _market(p: Vector3, yaw: float, cloth: String) -> void:
	var frame := Transform3D(Basis(Vector3.UP,yaw),p)
	for x in [-.74,.74]:
		for z in [-.44,.44]:
			_fit(frame,Vector3(x,.91,z),Vector3(.093,1.82,.094),'6e5243')
	_fit(frame,Vector3(0,.78,0),Vector3(1.68,.10,.95),'85644b')
	_fit(frame,Vector3(0,.30,-.20),Vector3(1.57,.09,.43),'694e40')
	for i in 7:
		_fit(frame,Vector3((i-3)*.255,1.78,0),Vector3(.25,.055,1.27),cloth if i%2 else 'b4a07d',Vector3(-.12,0,0))
		_fit(frame,Vector3((i-3)*.255,1.66,.63),Vector3(.242,.13,.038),cloth if i%2 else 'a39176')
	for i in 6:
		_fit(frame,Vector3((i-2.5)*.24,.90,.17*sin(i*2.1)),Vector3(.205,.194,.233),['a97b54','947364','ba9a6c'][i%3],Vector3(0,i*.43,0),'rock')
	var swapped := absf(sin(yaw))>.5
	_solid(p,.91 if swapped else 1.61,1.61 if swapped else .91)

func _building(kind: String, p: Vector3) -> void:
	# Compress depth slightly so the nominal 6x5 footprint leaves the site clear.
	var path := 'res://art/village/%s.glb' % kind
	var asset: PackedScene
	if ResourceLoader.exists(path, 'PackedScene'):
		asset = load(path) as PackedScene
	if asset != null:
		var house := asset.instantiate() as Node3D
		house.position = p
		house.scale.z *= .74
		_root.add_child(house)
	else:
		# Building files are optional during development; keep the same footprint.
		var wall := '83705e' if kind in ['house','manor'] else '59566b'
		var tall := 1.0 if kind in ['manor','fort','church'] else 0.66
		_put('box',p+Vector3.UP*.19,Vector3(6,.38,3.7),'4b4959',0,0,true)
		_put('box',p+Vector3.UP*(.33+tall*1.16),Vector3(5.72,tall*2.33,3.57),wall,0,0,true)
		for side in [-1,1]:
			_put('box',p+Vector3(0,.35+tall*2.33+.52,side*.93),Vector3(6.23,.20,2.34),
				'603944' if kind=='house' else '3f465f',0,side*.47,true)
			for i in 3:
				var y := .89+i*.4
				_put('box',p+Vector3(side*1.62,y,1.80),Vector3(.60,.065,.09),'654d47')
			_put('amber',p+Vector3(side*1.62,1.27,1.798),Vector3(.41,.47,.047),'e8a651')
		_put('box',p+Vector3(0,.88,1.815),Vector3(.85,1.64,.08),'372c39')
		if kind in ['church','fort']:
			_put('box',p+Vector3(0,2.87,-.7),Vector3(1.71,2.55,1.42),'5d5868',0,0,true)
			_put('spire',p+Vector3(0,4.8,-.7),Vector3(2.23,1.55,2.23),'343c55',PI/4,0,true)
	_solid(p,6.0,3.70)
	var view_depth := 4.0 if kind in ['house','forge','manor'] else 4.28
	_occluders.append(Rect2(p.x-3.32,p.z-2.14,6.64,view_depth))

func _fence(line: Array[Vector3]) -> void:
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		var count := ceili(a.distance_to(b)/1.52)
		for j in count:
			var p := a.lerp(b,float(j)/count)
			var q := a.lerp(b,float(j+1)/count)
			_put('box',p+Vector3.UP*.42,Vector3(.113,.84,.115),'675041',.16*sin(j))
			for y in [.29,.63]:
				_timber(p+Vector3.UP*y,q+Vector3.UP*(y+.032*sin(j*2.8)),.088,'58483a',false,'box')
			_solid((p+q)*.5,absf(q.x-p.x)+.05,absf(q.z-p.z)+.05)
		if i == line.size()-1:
			_put('box',b+Vector3.UP*.42,Vector3(.113,.84,.115),'675041')

func _haystack(p: Vector3) -> void:
	_put('spire',p+Vector3.UP*.69,Vector3(1.73,1.38,1.62),'a38954',.24,0,true)
	_put('spire',p+Vector3.UP*1.06,Vector3(1.24,.79,1.23),'9b7846',.79)
	_put('beam',p+Vector3.UP*1.50,Vector3(.10,.71,.10),'584335')
	for i in 13:
		var a := i*2.4
		var d := Vector3(cos(a),0,sin(a))
		_timber(p+d*.86+Vector3.UP*.13,p+d*.43+Vector3.UP*.76,.018,'c1a06b',false,'box')
	_solid(p,1.4,1.4)

func _landmarks() -> void:
	var cart := _site('cart') + Vector3(-3.55,0,.2)
	_crate_cart(cart)
	var grave := _site('grave')
	for i in 5:
		var p := grave + Vector3(-3.35-(i%3)*1.17,0,-.4-floorf(i/3.0)*2.21)
		_put('box',p+Vector3(0,.08,.53),Vector3(.65,.16,1.27),'484555',.10)
		_put('box',p+Vector3.UP*.42,Vector3(.24,.84,.18),_slate(),.13,.09,true)
		_put('box',p+Vector3.UP*.655,Vector3(.52,.136,.18),_slate(),.13,.09,true)
		_solid(p+Vector3.FORWARD*.05,.48,.21)
	var nest := _site('nest')+Vector3(-3.68,0,-.25)
	_put('rock',nest+Vector3.UP*.23,Vector3(2.22,.55,2.05),'4e4c62',.17,0,true)
	for i in 42:
		var a := float(i)*2.399
		var radial := Vector3(cos(a),0,sin(a))
		var end := Vector3(cos(a+.82),0,sin(a+.82))
		var h := .50+(i%5)*.071
		_timber(nest+radial*(1.02+.1*sin(i))+Vector3.UP*h,nest+end*1.09+Vector3.UP*(h+.12*sin(i)),
			.076,'80644e' if i%2 else '4e3d40')
	for p in [Vector3(-.25,.78,.13),Vector3(.48,.78,.03),Vector3(.11,.82,-.37)]:
		_put('rock',nest+p,Vector3(.37,.58,.36),'9b9b8b',0,.23)
	_solid(nest,2.07,2.07)
	var ravine := _site('ravine')
	for i in 12:
		var p := ravine+Vector3(4.0+(i%3)*1.93,0,2.75-i*.57)
		var h := _rng.randf_range(1.4,4.35)
		_put('rock',p+Vector3.UP*h*.34,Vector3(2.05,h,1.93),_slate(),i*.41,.12*sin(i),true)
		_solid(p,1.46,1.49)
		_occluders.append(Rect2(p.x-1.26,p.z-1.26,2.52,2.52))
	_north_gate()
	_throne()

func _crate_cart(p: Vector3) -> void:
	_put('box',p+Vector3.UP*.65,Vector3(1.23,.16,1.65),'795c46',.13,0,true)
	for side in [-1,1]:
		_put('box',p+Vector3(side*.61,.84,0),Vector3(.085,.35,1.66),'886749')
		_put('box',p+Vector3(0,.80,side*.80),Vector3(1.23,.27,.11),'694d45')
		var wheel := p+Vector3(side*.73,.43,0)
		_timber(wheel+Vector3.LEFT*.06,wheel+Vector3.RIGHT*.06,.82,'3a3238',true,'wheel')
		_timber(wheel+Vector3.LEFT*.075,wheel+Vector3.RIGHT*.075,.68,'8a684e',false,'wheel')
		_timber(wheel+Vector3.LEFT*.11,wheel+Vector3.RIGHT*.11,.21,'44363a',false,'wheel')
		for k in 6:
			var a := k*TAU/6.0
			var end := wheel+Vector3(side*.08,cos(a)*.33,sin(a)*.33)
			_timber(wheel+Vector3(side*.08,0,0),end,.041,'554041',false,'box')
		_timber(p+Vector3(side*.51,.65,.62),p+Vector3(side*.74,.33,1.91),.104,'725448',false,'box')
	_put('rock',p+Vector3(.08,.84,-.16),Vector3(1.19,.67,1.33),'a8874e',.31)
	_solid(p,1.6,1.76)

func _north_gate() -> void:
	var p := _site('gate')
	for side in [-1,1]:
		for i in 8:
			_put('box',p+Vector3(side*3.12,.21+i*.42,0),Vector3(.72,.40,.73),_slate(),.017*sin(i),0,true)
		for i in 4:
			var x: float = side*(4.48+i*.69)
			for j in range(3+i%2):
				_put('box',p+Vector3(x,.25+j*.47,.11*sin(i)),Vector3(.66,.452,.79),_slate(),0,.04*sin(i),true)
			_solid(p+Vector3(x,0,0),.66,.79)
		_solid(p+Vector3(side*3.12,0,0),.72,.73)
		_occluders.append(Rect2(p.x+side*3.12-.56,p.z-.56,1.12,1.12))
		_lamp(p+Vector3(side*3.7,0,1.02),true)
		# Patinated repair straps are inset into the piers, clear of the arch's walking lane.
		for y in [.87,2.27]:
			_put('box',p+Vector3(side*3.12,y,.371),Vector3(.68,.119,.046),'5d7874')
			for pin in [-1,1]:
				_put('rock',p+Vector3(side*3.12+pin*.24,y,.403),Vector3(.071,.071,.047),'a58b6a')
	# Fragments of the old causeway sit flush with the ground; the path remains unchanged.
	for row in 8:
		for col in range(-4,5):
			if row>4 and (absi(col)+row)%3==0: continue
			var q := Vector3((col+.47*(row%2))*.51,.007,.28+row*.42)
			var tint: String = SLATE[(row*7+col+SLATE.size())%SLATE.size()]
			_put('rock',p+q,Vector3(.53,.025,.443),tint,.29*sin(row*1.8+col))
	for i in 15:
		var a := float(i)*PI/14
		var x := 3.12*cos(a)
		var y := 3.28+1.27*sin(a)
		var basis := Basis(Vector3.BACK,a-PI*.5).scaled_local(Vector3(.56,.60,.78))
		_piece('box',Transform3D(basis,p+Vector3(x,y,0)),_slate(),true)
	_put('box',p+Vector3(0,4.68,.49),Vector3(.36,.36,.19),'ac8768',0,PI/4,true)

func _throne() -> void:
	var p := _site('throne') + Vector3(3.55,0,-2.16)
	for i in 3:
		_put('box',p+Vector3(0,.092+i*.16,.16*i),Vector3(2.08-i*.31,.18,1.84-i*.31),_slate(),.11,0,true)
	_put('box',p+Vector3(0,1.43,-.36),Vector3(1.34,1.96,.28),'44445e',.11,-.11,true)
	_put('rock',p+Vector3(0,2.34,-.48),Vector3(1.39,.68,.32),'6d6579',.11,0,true)
	for x in [-.71,.71]:
		_put('box',p+Vector3(x,.97,.12),Vector3(.32,.68,.87),'54546b',.11,0,true)
		_put('rock',p+Vector3(x,1.31,.45),Vector3(.36,.35,.34),'86747c',.11)
	_put('box',p+Vector3(0,.72,.10),Vector3(1.07,.15,.65),'704959',.11)
	_put('box',p+Vector3(0,1.85,-.16),Vector3(.36,.36,.12),'9c795f',0,PI/4)
	_solid(p,2.08,1.84)
	for i in 7:
		var post := _site('throne')+Vector3(-3.68-(i%4)*1.45,0,2.3-i*.96)
		var h := .91+.39*(i%4)
		_put('spire',post+Vector3.UP*h*.5,Vector3(.64,h,.53),_slate(),.19*i,.11*sin(i),true)
		_solid(post,.6,.51)

func _new_landmarks() -> void:
	for kind in ['mill','spring','shrine','watch']:
		if not _sites.has(kind):
			continue
		var site := _site(kind)
		# The shrine sits a little west to leave the nest's approach unobstructed.
		var p := site + Vector3(-2.20 if kind == 'shrine' else 0.0,0,-4.8)
		var path := 'res://art/landmarks/%s.glb' % kind
		var landmark: Node3D
		if ResourceLoader.exists(path,'PackedScene'):
			var asset := load(path) as PackedScene
			landmark = asset.instantiate() as Node3D
			landmark.position = p
			landmark.scale.z *= .85
			_root.add_child(landmark)
		else:
			var h := 4.1 if kind == 'watch' else (2.6 if kind == 'mill' else 1.1)
			var body := p + Vector3.LEFT * (1.24 if kind == 'mill' else 0.0)
			var width := 2.88 if kind == 'mill' else 3.9
			_put('box',body+Vector3.UP*h*.5,Vector3(width,h,3.0),'515264' if kind in ['shrine','watch'] else '6b5b54',0,0,true)
			_put('spire',body+Vector3.UP*(h+.42),Vector3(width+1.04,.95,4.6),'494454',PI/4,0,true)
		# 6 x 5 m at 85% depth leaves the interaction radius in front clear.
		_solid(p,6.0,4.25)
		_occluders.append(Rect2(p.x-3.13,p.z-2.27,6.26,4.54))
		match kind:
			'mill': _mill(p,landmark)
			'spring': _spring(p,site)
			'shrine': _shrine(p,site)
			'watch': _watch(p,site)

func _mill(p: Vector3, landmark: Node3D) -> void:
	if is_instance_valid(landmark):
		_mill_wheel = landmark.find_child('MillWheel',true,false) as Node3D
	if not is_instance_valid(_mill_wheel):
		_mill_wheel = _fallback_wheel(p+Vector3(1.55,1.50,.425))
		_mill_wheel.rotation.y = deg_to_rad(-34.0)
	var hub := to_local(_mill_wheel.global_position)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := hub.z+1.18
	var finish := minf(hub.z-.90,_waterline(hub.x)+_waterwidth(hub.x)-.27)
	for i in 12:
		for step in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
			var t: float = (i+step.y)/12.0
			var z := lerpf(start,finish,t)
			var width := .75 + .57 * sin(PI*t)
			var x: float = hub.x + (step.x*2-1)*width+.22*sin(t*4.3)
			var y := .022 + .09*sin(PI*t) - .55*smoothstep(.82,1.0,t)
			water.set_uv(Vector2(step.x,t))
			water.set_normal(Vector3.UP)
			water.add_vertex(Vector3(x,y,z))
	_show(water.commit(),_shaded(MILLRACE))
	for i in 5:
		var t := (i+.5)/5.0
		var q := Vector3(hub.x+.22*sin(t*4.3),0,lerpf(start,finish,t))
		var w := .60+.42*sin(PI*t)
		if not _near_site(q,3.75):
			_solid(q,2.0*w,absf(start-finish)/5.0)
		for s in [-1,1]:
			var rim := q+Vector3(s*(w+.25),.07,0)
			_put('rock',rim,Vector3(.55,.23,.69),_slate(),i*.28)
			_put('grass',rim+Vector3(0,0,.28),Vector3(.58,.93,.58),'7a8050',i*.43)
	for i in 3:
		var bag := p+Vector3(-3.2-.34*(i%2),.21,1.46+i*.45)
		_put('rock',bag,Vector3(.61,.47,.51),'a58c64',i*.88)
		_put('rock',bag+Vector3.UP*.22,Vector3(.14,.08,.14),'765c42')
	_lamp(p+Vector3(-3.47,0,2.66),true)

func _fallback_wheel(p: Vector3) -> Node3D:
	var hub := Node3D.new()
	hub.name = 'MillWheel'
	hub.position = p
	_root.add_child(hub)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color('765d48')
	paint.roughness = .92
	var lip := TorusMesh.new()
	lip.inner_radius = 1.06
	lip.outer_radius = 1.28
	lip.rings = 24
	lip.ring_segments = 8
	var rims := MultiMesh.new()
	rims.transform_format = MultiMesh.TRANSFORM_3D
	rims.mesh = lip
	rims.instance_count = 2
	for i in 2:
		rims.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,PI/2),Vector3((i-.5)*.51,0,0)))
	var treads := MultiMesh.new()
	treads.transform_format = MultiMesh.TRANSFORM_3D
	treads.mesh = BoxMesh.new()
	treads.instance_count = 26
	for i in 26:
		var a := TAU * float(i%20)/20.0 if i<20 else TAU * float(i-20)/6.0
		var spin := Basis(Vector3.RIGHT,a)
		var size := Vector3(.66,.20,.27) if i<20 else Vector3(.21,1.20,.12)
		treads.set_instance_transform(i,Transform3D(spin.scaled_local(size),spin*Vector3(0,1.14 if i<20 else .60,0)))
	for batch in [rims,treads]:
		var item := MultiMeshInstance3D.new()
		item.multimesh = batch
		item.material_override = paint
		hub.add_child(item)
	return hub

func _spring(p: Vector3, site: Vector3) -> void:
	for side in [-1,1]:
		var planter := p+Vector3(side*3.4,0,1.72)
		_put('rock',planter+Vector3.UP*.20,Vector3(.70,.40,.73),'6c796d',side*.8)
		for i in 6:
			var leaf := planter+Vector3(.60*sin(i*2.31),0,.68*cos(i*2.31))
			_put('fern',leaf,Vector3(.86,.95,.86),'6f9a77',i*.61)
	for i in 7:
		var tile := site+Vector3(.34*sin(i*.80),.022,-.35-i*.35)
		_put('rock',tile,Vector3(.89,.083,.32),'838287',i*.22)
	for q in [p+Vector3(2.94,0,2.45),p+Vector3(3.48,0,2.82)]:
		_put('rock',q+Vector3.UP*.24,Vector3(.35,.52,.36),'9e694a')
		_put('beam',q+Vector3.UP*.476,Vector3(.20,.10,.20),'ac805d')
	_lamp(p+Vector3(-3.58,0,2.68),true)

func _shrine(p: Vector3, site: Vector3) -> void:
	for side in [-1,1]:
		var q := site+Vector3(side*2.95,0,-2.14)
		_put('rock',q+Vector3.UP*.22,Vector3(.88,.45,.69),'716671',side*.46)
		for i in 4:
			var base := q+Vector3((i-1.5)*.15,.42,.07*sin(i))
			_put('beam',base+Vector3.UP*.082,Vector3(.046,.16,.046),'e6c6a0')
			_put('amber',base+Vector3.UP*.182,Vector3(.036,.071,.036),'ffbb6e')
	var cloth := p+Vector3(-3.38,0,1.42)
	_timber(cloth,cloth+Vector3.UP*2.46,.096,'58433e')
	for i in 3:
		var tip := cloth+Vector3(.64,.07*sin(i)-.03,0)+Vector3.UP*(2.19-i*.26)
		_timber(tip-Vector3.RIGHT*.63,tip,.093,['ad5748','b79662','805678'][i],false,'box')

func _watch(p: Vector3, site: Vector3) -> void:
	for side in [-1,1]:
		var q := site+Vector3(side*3.25,0,-2.21)
		_put('box',q+Vector3.UP*.18,Vector3(.77,.37,.69),'504c62',.17,0,true)
		_put('spire',q+Vector3.UP*.61,Vector3(.48,.62,.47),'63586b',.37,0,true)
		_put('amber',q+Vector3.UP*.96,Vector3(.21,.045,.21),'9fb6da')
	for i in 4:
		var q := p+Vector3(3.52+(i%2)*.40,0,-.7+i*.59)
		_put('beam',q+Vector3.UP*.48,Vector3(.21,.96,.20),'51475a',i*.43,.24)
		_put('rock',q+Vector3.UP*.09,Vector3(.65,.23,.49),'525066',i*.52)

func _clues() -> void:
	if _sites.has('ruts'):
		_lost_wheat(_site('ruts'))
	if _sites.has('plume'):
		_waystone(_site('plume'))
	if _sites.has('ford'):
		_shallow_ford(_site('ford'))

func _lost_wheat(p: Vector3) -> void:
	# A dropped, untied sheaf, with a trail of grains toward the wheel tracks.
	for i in 12:
		var a := -.78 + .13 * i
		var stem := p + Vector3(.14 + .14 * sin(i*2.39), .025 + (i%3)*.008, -.24 + .043*i)
		var tip := stem + Vector3(cos(a)*.59,.04 + (i%4)*.019,sin(a)*.59)
		_timber(stem,tip,.018,'ba8c4f')
		_timber(tip.lerp(stem,.26),tip,.066,'e8b66c')
		for j in 3:
			var grain := tip.lerp(stem,.10+j*.072)
			for side in [-1,1]:
				var beard := grain + Vector3(.06,.018,side*.040)
				_timber(grain,beard,.024,'f0cd83')
	for i in 15:
		var q := p + Vector3(.32-.080*i,.020,-.43-i*.054+sin(i*2.2)*.09)
		_put('rock',q,Vector3(.048,.03,.029),'d4a36a',i*.43)
	_timber(p+Vector3(.13,.027,-.13),p+Vector3(.46,.064,-.074),.028,'974644')

func _waystone(p: Vector3) -> void:
	p += Vector3(.64,0,-.17)
	_put('rock',p+Vector3.UP*.13,Vector3(1.13,.34,.82),'454e67',.17,0,true)
	_put('box',p+Vector3.UP*.278,Vector3(.89,.15,.61),'636b7b',.17,.085)
	for n in 3:
		_put('box',p+Vector3(-.25+n*.23,.237,.308- n*.038),Vector3(.076,.076,.025),'a28a69',.17,PI/4)
	var vanes := SurfaceTool.new()
	vanes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var start := p + Vector3(-.23+i*.18,.365,.13-i*.052)
		var aim := Vector3(sin(-.74+i*.59),0,-cos(-.74+i*.59))
		var across := Vector3(aim.z,0,-aim.x)
		var length := .51 if i==1 else .41
		for j in 6:
			var u := float(j)/6.0
			var v := float(j+1)/6.0
			var center := start+aim*length*u+Vector3.UP*.14*u
			var next := start+aim*length*v+Vector3.UP*.14*v
			var width := .085*pow(sin(u*PI),.8)
			var span := .085*pow(maxf(0.0,sin(v*PI)),.8)
			for s in [-1,1]:
				var rim: Vector3 = center+across*width*s-Vector3.UP*width*.38
				var end: Vector3 = next+across*span*s-Vector3.UP*span*.38
				var ink := Color('f3c45f') if (j+i)%2==0 else Color('bd7a35')
				vanes.set_color(ink.lightened(.12) if s==1 else ink)
				vanes.set_normal(Vector3.UP)
				for vertex in [center,rim,next,next,rim,end]:
					vanes.add_vertex(vertex)
		_timber(start+Vector3.DOWN*.026,start+aim*length+Vector3.UP*.141,.019,'ffe0a2')
	var gold := StandardMaterial3D.new()
	gold.vertex_color_use_as_albedo = true
	gold.vertex_color_is_srgb = true
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	gold.roughness = .83
	_show(vanes.commit(),gold)

func _shallow_ford(p: Vector3) -> void:
	# Water overlays the level path; none of the ford dressing changes collision.
	var flow := PlaneMesh.new()
	flow.size = Vector2(17.2,2.60)
	_show(flow,_shaded(FORD),p+Vector3.UP*.014)
	var vapor := PlaneMesh.new()
	vapor.size = Vector2(12.8,2.82)
	_show(vapor,_shaded(MIST),p+Vector3.UP*.25)
	for i in 6:
		var q := p+Vector3(.27*sin(i*1.65),.027,(i-2.5)*.367)
		_put('rock',q,Vector3(.97,.093,.37),['62687b','73788e','5a667c'][i%3],.22*sin(i))
	for side in [-1,1]:
		for i in 12:
			var q := p+Vector3(side*(1.87+i*.48),.032,.90*sin(i*.80+side*.8))
			_put('rock',q,Vector3(.32+.20*absf(sin(i)),.15,.42),_slate(),i*.37)

func _bell() -> void:
	if not _sites.has('square'):
		return
	var p := _site('square')+Vector3(3.38,0,1.92)
	_put('box',p+Vector3.UP*.11,Vector3(1.61,.22,.85),'505165',0,0,true)
	_put('box',p+Vector3.UP*.265,Vector3(1.45,.115,.73),'696370',0,0,true)
	for side in [-1,1]:
		var x: float = side*.59
		_put('box',p+Vector3(x,1.03,0),Vector3(.15,1.52,.17),'67493a',0,0,true)
		_timber(p+Vector3(x,1.43,0),p+Vector3(x*.61,1.76,0),.087,'775542',true,'box')
		for h in [.66,.97,1.27]:
			var carving := Basis(Vector3.BACK, PI/4)
			_piece('box',Transform3D(carving.scaled_local(Vector3(.089,.089,.025)),p+Vector3(x,h,.087)),'bc925c')
			_piece('box',Transform3D(carving.scaled_local(Vector3(.048,.048,.009)),p+Vector3(x,h,.101)),'584249')
	_put('box',p+Vector3.UP*1.78,Vector3(1.56,.156,.23),'735144',0,0,true)
	_put('box',p+Vector3.UP*1.88,Vector3(1.66,.073,.28),'8c6b58',0,0,true)
	_put('beam',p+Vector3.UP*1.585,Vector3(.067,.23,.067),'3d2c37')
	# Cast lip, waist and crown, with the three gilded stars of the oath.
	var profile:=[Vector2(.33,.989),Vector2(.34,1.02),Vector2(.33,1.05),Vector2(.265,1.11),Vector2(.221,1.20),Vector2(.185,1.42),Vector2(.177,1.46),Vector2(.119,1.51),Vector2(.047,1.53)]
	var bronze:=SurfaceTool.new()
	bronze.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size()-1:
		var tint:=Color(['78502d','deb05b','b17939','86512e','a77037','d29a4c','b17939','81522c'][i])
		for j in 28:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				var v:Vector2=profile[i+corner.y]
				var a:float=TAU*(j+corner.x)/28
				bronze.set_color(tint)
				bronze.add_vertex(Vector3(v.x*cos(a),v.y,v.x*sin(a)))
	bronze.generate_normals()
	var alloy:=StandardMaterial3D.new()
	alloy.vertex_color_use_as_albedo=true
	alloy.metallic=.46
	alloy.roughness=.38
	alloy.cull_mode=BaseMaterial3D.CULL_DISABLED
	_show(bronze.commit(),alloy,p)
	for h in [1.13,1.16,1.374,1.4]:
		var width:float=.52-(h-1.13)*.46
		_put('wheel',p+Vector3.UP*h,Vector3(width,.015,width),'eebb61')
	for i in [-1,0,1]:
		var spin:=Basis(Vector3.UP,i*.53)
		var center:=p+spin*Vector3(0,1.268,.216)
		var star:=spin*Basis(Vector3.RIGHT,-.16)*Basis(Vector3.BACK,PI/4)
		_piece('box',Transform3D(star.scaled_local(Vector3(.066,.066,.015)),center),'f5c669')
		_piece('box',Transform3D(star.scaled_local(Vector3(.031,.031,.023)),center),'62352b')
	_put('rock',p+Vector3.UP*.95,Vector3(.094,.23,.094),'533849')
	_solid(p,1.51,.80)

func _festival_lights() -> void:
	if not _sites.has('square'):
		return
	_festival = Node3D.new()
	_festival.name = 'FestivalLights'
	_root.add_child(_festival)
	for side in [-1,1]:
		var p := _site('square')+Vector3(side*3.22,0,-1.15)
		_timber(p,p+Vector3.UP*2.22,.11,'77513e')
		_put('box',p+Vector3.UP*2.13,Vector3(1.23,.077,.082),'976c4d')
		for i in 3:
			var bulb := p+Vector3((i-1)*.464,1.93+.055*absf(i-1),0)
			_put('amber',bulb,Vector3(.236,.23,.193),'ffd285' if i==1 else 'ffaf62')
			_put('box',bulb+Vector3.UP*.129,Vector3(.233,.041,.201),'805746')
			_put('wheel',bulb+Vector3.DOWN*.120,Vector3(.237,.032,.199),'995747')
		var light := OmniLight3D.new()
		light.position = p+Vector3.UP*1.95
		light.omni_range = 4.15
		light.light_color = Color('ffab62')
		light.light_energy = 1.33
		_festival.add_child(light)
	_flush(_festival)
	celebrate(_celebrating)

func _zone_dressing() -> void:
	var well := Vector3(-4.81,0,9.43)
	for course in 2:
		for i in 12:
			var a := TAU*(i+.48*course)/12.0
			var q := well+Vector3(cos(a)*.62,.14+course*.22,sin(a)*.62)
			_put('box',q,Vector3(.32,.213,.25),_slate(),-a-PI/2,0,true)
	_put('wheel',well+Vector3.UP*.18,Vector3(.99,.06,.99),'365257')
	_timber(well+Vector3(-.69,.06,0),well+Vector3(-.69,1.52,0),.121,'674a39',true,'box')
	_timber(well+Vector3(.69,.06,0),well+Vector3(.69,1.52,0),.121,'674a39',true,'box')
	_timber(well+Vector3(-.79,1.50,0),well+Vector3(.79,1.50,0),.115,'77583d',true,'box')
	_timber(well+Vector3(0,1.46,0),well+Vector3(0,.63,0),.028,'bc9867')
	_put('beam',well+Vector3.UP*.60,Vector3(.28,.29,.28),'826450')
	_solid(well,1.59,1.59)
	# Burnished reed banks, clustered undergrowth, and silvered herbs past the gate.
	for i in 230:
		var x := _rng.randf_range(-32.8,32.8)
		var z := _rng.randf_range(-61.7,13.8)
		if i<64:
			z = _waterline(x) + (1.0 if i%2 else -1.0)*_rng.randf_range(1.95,2.60)
		var p := Vector3(x,0,z)
		if not can_stand(p) or _near_site(p,2.78) or _on_road(p,.31):
			continue
		for j in 3:
			var q := p+Vector3(.40*sin(i*.27+j*2.39),0,.41*cos(i*.27+j*2.39))
			var s := _rng.randf_range(.45,.94)
			var ink: String = ['687b5d','789268','697e67'][j] if z>-43 else ['78849a','6b7b8e','869093'][j]
			_put('fern',q,Vector3(s,s,s),ink,j*2.39+i*.32)
			if i<64 and j!=0:
				var stalk := q+Vector3(.034,.65*s,.042)
				_timber(q,stalk,.024,'7e8156')
				_timber(stalk-Vector3.UP*.11,stalk+Vector3.UP*.035,.052,'ac9269')
	var haze := _shaded(MIST)
	for i in 3:
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(18.5-i*2.2,3.8)
		_show(sheet,haze,Vector3((i-1)*7.0,.38+i*.09,-51.8-i*3.23))
	for side in [-1,1]:
		for i in 4:
			var q := Vector3(side*(4.25 + .54*sin(i*2.14)),0,-48.9-i*2.48)
			if _near_site(q,3.42) or _on_road(q,.55) or not can_stand(q):
				continue
			var h := .55+.21*i
			_put('spire',q+Vector3.UP*h*.5,Vector3(.53,h,.55),_slate(),.51*i,.21*sin(i+side),true)
			_put('amber',q+Vector3.UP*h*.82+Vector3.BACK*.13,Vector3(.083,.18,.061),'83b6c4')
			_solid(q,.48,.48)

func _scatter() -> void:
	for i in 428:
		var p := Vector3(_rng.randf_range(-42,42),0,_rng.randf_range(-73,22))
		if absf(p.x)>MAX_X and p.z<=-10: continue
		var q := Vector3(clampf(p.x,MIN_X,MAX_X),0,clampf(p.z,MIN_Z,MAX_Z))
		if not can_stand(q) or absf(p.x)<2.05 or _near_site(p,3.35) or _on_road(p,1.36):
			continue
		var s := _rng.randf_range(.51,1.29)
		if i%6==0:
			_put('rock',p+Vector3.UP*s*.16,Vector3(s*1.12,s*.53,s*.91),_slate(),_rng.randf()*TAU,0,true)
			_solid(p,s*.79,s*.69)
		elif i%3==0 or absf(p.x)>22 or p.z < -39:
			# Keep the approach to the judge and forge clear of foreground conifers.
			if absf(p.x)<9 and p.z>0:
				p.x=signf(p.x)*(13.5+absf(p.x))
				if not can_stand(p) or _near_site(p,3.35) or _on_road(p,1.36): continue
			_tree(p,s,i)
			_solid(p,s*.51,s*.51)
			_occluders.append(Rect2(p.x-s,p.z-s,2*s,2*s))
	for i in 3180:
		var p := Vector3(_rng.randf_range(-33,33),0,_rng.randf_range(-62,14))
		if not can_stand(p) or _near_site(p,2.62) or _on_road(p,.03) or sin(p.x*1.23+p.z*.51)*sin(p.z*.99)<-.46:
			continue
		var factor := _rng.randf_range(.19,.62)
		var c: String = PALETTES[_rng.randi_range(0,PALETTES.size()-1)] if p.z > -40 else ['454a56','444a59','5b5e5e'][i%3]
		var yaw := _rng.randf()*TAU
		if not ParishLand.keep_regional_tuft(p,i): continue
		_put('grass',p,Vector3(factor,factor*.80,factor),c,yaw)
		if i%9==0 and p.z>-37:
			for j in 3:
				var d := Vector3(sin(j*2.4),0,cos(j*2.4))*(.08+j*.05)
				var h := factor*.62+j*.049
				_put('beam',p+d+Vector3.UP*h*.5,Vector3(.012,h,.012),'67754c')
				_put('rock',p+d+Vector3.UP*h,Vector3(.09,.065,.09),['d7b16e','d5a5ab','a9a0ce'][i%3])
	# Grow thicker tussocks along the wagon tracks without populating the clearings.
	for i in _roads.size():
		var segment := _roads[i]
		var a := Vector2(segment.x,segment.y)
		var b := Vector2(segment.z,segment.w)
		var bank := (b-a).orthogonal().normalized()
		for side in [-1,1]:
			var q: Vector2 = a.lerp(b,_rng.randf())+bank*side*(_road_widths[i]+_rng.randf_range(.15,.80))
			var p := Vector3(q.x,0,q.y)
			if not can_stand(p) or _near_site(p,2.77) or _on_road(p,.03) or absf(p.z-_waterline(p.x))<2.1:
				continue
			for j in 3:
				var tuft := p+Vector3(_rng.randf_range(-.21,.21),0,_rng.randf_range(-.22,.22))
				var scale := _rng.randf_range(.29,.57)
				var tint: String = PALETTES[(i+j)%PALETTES.size()] if p.z>-40 else '5b6065'
				var yaw := _rng.randf()*TAU
				if not ParishLand.keep_regional_tuft(tuft,i*6+j+3*int(side>0)): continue
				_put('grass',tuft,Vector3(scale,scale,scale),tint,yaw)
				if p.z > -29 and i%7 == 0:
					var flower := tuft+Vector3.UP*scale*.72
					_timber(tuft,flower,.011,'6b7853')
					_put('rock',flower,Vector3(.11,.068,.11),['e0ca89','bc96b0','e0ac9a'][i%3])

func _tree(p: Vector3, scale: float, seed: int) -> void:
	var a := _rng.randf()*TAU
	var lean := Vector3(cos(a),0,sin(a))*.29*scale
	var h := _rng.randf_range(3.4,5.85)*scale
	_timber(p,p+Vector3.UP*h*.90+lean,.35*scale,'443c41',true)
	if p.z < -47 and seed%4==0:
		for i in 4:
			var d := a+i*2.39
			var base := p+Vector3.UP*h*(.38+i*.12)+lean*.6
			var tip := base+Vector3(cos(d),.48,sin(d))*.99*scale
			_timber(base,tip,.11*scale,'514756',true)
			_timber(tip,tip+Vector3(cos(d+.4),.84,sin(d+.4))*.45*scale,.051*scale,'514756')
	elif p.z>-25 and seed%5==0:
		for i in 6:
			var d := a+i*2.399
			var cp := p+Vector3(cos(d)*.87,h*.74+i*.14,sin(d)*.73)*Vector3(scale,1,scale)+lean*.6
			_timber(p+Vector3.UP*h*.43,cp,.145*scale,'4d4140',true)
			_put('rock',cp,Vector3(1.9,1.74,2.1)*scale,['8c8052','9a7455','696e50','897959','766e49','a18052'][i],d,0,true)
	else:
		for i in 4:
			var cp := p+Vector3.UP*h*(.43+i*.163)+lean*(i*.24)
			var w := (2.38-i*.46)*scale
			var c: String = ['333d49','3c4855','48545f','54606a'][i] if p.z < -34 else ['354a48','3d5650','486252','526b58'][i]
			_put('pine',cp,Vector3(w,h*.44,w*.94),c,a+i*.61,.075*sin(i+a),true)
