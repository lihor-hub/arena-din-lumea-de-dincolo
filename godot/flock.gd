extends Node3D

# Position on the site, yaw, and size. The middle of the south gate stays open.
const ANIMALS := [
	[Vector3(1.05,0,-6.93), .60, .98],
	[Vector3(2.70,0,-6.88), 2.45, .90],
	[Vector3(3.00,0,-3.69), -1.02, .94],
	[Vector3(1.87,0,-3.96), .42, .62],
]
const COATS := [Color('f5eadd'), Color('e8dfd3'), Color('e7d4be'), Color('fff1e0')]
const WOOL := Color('e9ddc9')
const DARK := Color('302a2c')
const MUZZLE := Color('514542')
const HOOF := Color('231f24')
const EYE := Color('20151a')
const NECK := Vector3(0,.745,.335)
const RADIUS := .35

var _heads: MultiMesh
var _screen: VisibleOnScreenNotifier3D
var _time := 0.0


func build() -> void:
	if _heads != null: return
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .92
	var bodies := _batch('Bodies',_body(paint),AABB(Vector3(-.2,-.06,-7.8),Vector3(4,1.3,5)))
	_heads = _batch('Heads',_head(paint),AABB(Vector3(-.2,-.10,-7.8),Vector3(4,1.7,5)))
	for i in ANIMALS.size():
		var entry: Array = ANIMALS[i]
		var scale_factor: float = entry[2]
		var orientation := Basis(Vector3.UP,entry[1]).scaled(Vector3.ONE*scale_factor)
		bodies.set_instance_transform(i,Transform3D(orientation,entry[0]))
		bodies.set_instance_color(i,COATS[i])
		_heads.set_instance_color(i,COATS[i])

	_screen = VisibleOnScreenNotifier3D.new()
	_screen.aabb = AABB(Vector3(0,-.2,-7.66),Vector3(3.9,1.95,4.91))
	add_child(_screen)
	_screen.screen_entered.connect(_update_processing)
	_screen.screen_exited.connect(_update_processing)
	visibility_changed.connect(_update_processing)
	_update_heads()
	_update_processing()


static func blocked(local: Vector3) -> bool:
	for entry in ANIMALS:
		var center: Vector3 = entry[0]
		var size: float = entry[2]
		var offset := Vector2(local.x-center.x,local.z-center.z).rotated(entry[1])
		var z := clampf(offset.y,-.32*size,.32*size)
		var padding := .23*size+RADIUS
		if Vector2(offset.x,offset.y-z).length_squared() <= padding*padding:
			return true
	return false


func _update_processing() -> void:
	set_process(is_visible_in_tree() and _screen.is_on_screen())


func _process(dt: float) -> void:
	_time += dt
	_update_heads()


func _update_heads() -> void:
	for i in ANIMALS.size():
		var entry: Array = ANIMALS[i]
		var origin: Vector3 = entry[0]
		var size: float = entry[2]
		var outward := Basis(Vector3.UP,entry[1])
		var beat := _time*(.54+.068*i) + i*2.37
		var graze := smoothstep(-.30,.58,sin(beat))
		var pitch := lerpf(-.22,1.16,graze) + sin(_time*5.2+i)*(.026+.038*graze)
		var turn := Basis(Vector3.UP,.23*cos(beat*.85)*(1-graze))
		var orientation := outward*turn*Basis(Vector3.RIGHT,pitch)
		var pivot := origin + outward*(NECK-Vector3.UP*.052*graze)*size
		var head_size := size if i < 3 else size*1.10
		_heads.set_instance_transform(i,Transform3D(orientation.scaled(Vector3.ONE*head_size),pivot))


func _batch(label: String, mesh: ArrayMesh, bounds: AABB) -> MultiMesh:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = ANIMALS.size()
	instances.custom_aabb = bounds
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = instances
	add_child(node)
	return instances


static func _body(paint: Material) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(paint)
	_oval(s,Vector3(0,.72,-.06),Vector3(.279,.332,.54),WOOL,10,5)
	_oval(s,Vector3(0,.713,-.58),Vector3(.092,.149,.106),WOOL.darkened(.11),7,4,
		Basis(Vector3.RIGHT,-.39))
	# Long uneven locks run down from the shoulders and hang over each leg.
	for side in [-1,1]:
		for i in 6:
			var z := -.46+i*.156
			var x: float = side*(.216+.037*sin(i*.62))
			_oval(s,Vector3(x,.66+.037*cos(i*1.8),z),Vector3(.090,.20,.119),
				WOOL.darkened(.02+.042*float(i%3)),6,4)
			_oval(s,Vector3(x*.61,.884+.041*sin(i),z),Vector3(.119,.139,.129),
				WOOL.lightened(.07),6,4)
		for z in [-.336,.255]:
			_leg(s,Vector3(side*.164,0,z))
	return s.commit()


static func _leg(s: SurfaceTool, base: Vector3) -> void:
	_oval(s,base+Vector3(0,.364,.02),Vector3(.084,.210,.083),WOOL.darkened(.20),7,4)
	_oval(s,base+Vector3(0,.189,0),Vector3(.045,.157,.046),DARK,7,4)
	for side in [-1,1]:
		_oval(s,base+Vector3(side*.025,.055,.017),Vector3(.025,.055,.063),HOOF,6,3)


static func _head(paint: Material) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(paint)
	_oval(s,Vector3(0,.042,.101),Vector3(.174,.170,.239),WOOL,9,5,
		Basis(Vector3.RIGHT,-.24))
	_oval(s,Vector3(0,.065,.285),Vector3(.135,.142,.197),DARK,10,5,
		Basis(Vector3.RIGHT,.16))
	_oval(s,Vector3(0,.025,.411),Vector3(.101,.091,.109),MUZZLE,9,4)
	_oval(s,Vector3(0,-.020,.419),Vector3(.075,.052,.082),DARK,8,4)
	_oval(s,Vector3(0,.181,.227),Vector3(.154,.101,.153),WOOL.lightened(.1),9,4)
	for side in [-1,1]:
		var tilt := Basis(Vector3.BACK,-side*.29)
		_oval(s,Vector3(side*.168,.092,.259),Vector3(.128,.047,.065),DARK,8,4,tilt)
		_oval(s,Vector3(side*.180,.093,.300),Vector3(.092,.027,.029),MUZZLE.lightened(.12),7,3,tilt)
		_oval(s,Vector3(side*.109,.108,.334),Vector3(.032,.030,.037),EYE,7,4)
		_oval(s,Vector3(side*.127,.119,.352),Vector3(.012,.009,.011),Color('bd9d68'),6,3)
		_oval(s,Vector3(side*.041,.026,.502),Vector3(.024,.014,.017),HOOF,7,3)
		_oval(s,Vector3(side*.077,.147,.326),Vector3(.045,.039,.065),WOOL.darkened(.13),6,4)
	return s.commit()


static func _oval(s: SurfaceTool, center: Vector3, radii: Vector3, color: Color,
		sides: int, stacks: int, turn := Basis.IDENTITY) -> void:
	var rings: Array[PackedVector3Array] = []
	for row in range(1,stacks):
		var angle := PI*row/stacks
		var ring := PackedVector3Array()
		for i in sides:
			var spin := TAU*i/sides
			var p := Vector3(cos(spin)*sin(angle),cos(angle),sin(spin)*sin(angle))
			ring.append(center + turn*(p*radii))
		rings.append(ring)
	for j in sides:
		var k := (j+1)%sides
		var shade := color.darkened(.093*float((j*7)%4)/3)
		_triangle(s,center,center+turn*Vector3(0,radii.y,0),rings[0][j],rings[0][k],shade)
		for i in rings.size()-1:
			var a := rings[i]
			var b := rings[i+1]
			_triangle(s,center,a[j],b[j],b[k],shade)
			_triangle(s,center,a[j],b[k],a[k],shade)
		_triangle(s,center,rings.back()[k],rings.back()[j],
			center-turn*Vector3(0,radii.y,0),shade.darkened(.08))


static func _triangle(s: SurfaceTool, center: Vector3, a: Vector3, b: Vector3, c: Vector3,
		color: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	var outward := normal.dot((a+b+c)/3-center) > 0
	s.set_normal(normal if outward else -normal)
	s.set_color(color)
	s.add_vertex(a)
	s.add_vertex(c if outward else b)
	s.add_vertex(b if outward else c)
