extends Node3D

const L = preload('res://ride/layout.gd')
const F = preload('res://form.gd')
const Stablehand = preload('res://ride/stablehand.gd')
const Flock = preload('res://flock.gd')
const Chores = preload('res://living/stable_chores.gd')
const Stable = preload('res://ride/assets/grajd.glb')
const SPRING := Vector2(87.2, 96)
# Offsets and size factors for three ewes and one lamb. Feet follow local grade.
const STOCK := [
	[Vector2(15.7, 31.7), .60, .69],
	[Vector2(19.2, 32.5), 2.45, .66],
	[Vector2(20.3, 35.6), -1.02, .71],
	[Vector2(16.0, 34.2), .42, .48],
]

var villager := Stablehand.new()
var chores := Chores.new()
var flock := Node3D.new()
var _country: Node3D
var _heads: MultiMesh
var _body_frames: Array[Transform3D] = []
var _fence_pieces: Array[Transform3D] = []
var _fence_colors: Array[Color] = []
var _pasture_visible := false
var _near := false
var _time := 0.0

func build(country: Node3D) -> void:
	_country = country
	var stable := Stable.instantiate() as Node3D
	add_child(stable)
	stable.position = country.surface(L.STABLE)
	for side in [-1, 1]:
		_stable_block(Vector2(side*3.50, 0), Vector2(.27, 5.38), -.36, 2.42)
		_stable_block(Vector2(side*2.15, -2.63), Vector2(2.88, .37), -.36, 2.42)
	_stable_block(Vector2(0, 2.60), Vector2(7.23, .36), -.36, 2.42)
	_stable_block(Vector2(0, -2.62), Vector2(1.43, .23), 1.88, 2.08)
	# A low overhead clearance at the eaves excludes a rider but admits a walker.
	_stable_block(Vector2.ZERO, Vector2(7.62, 6.24), 2.38, 3.84)
	_stable_block(Vector2(2.53, 1.92), Vector2(1.60, .54), 0, .84)
	_stable_block(Vector2(-2.37, 1.92), Vector2(1.33, .43), 0, .48)
	_stable_floor()
	add_child(villager)
	villager.name = 'GrigoreGrăjdarul'
	villager.build_local()
	villager.position = country.surface(L.STOPS.calare_grajd[0])
	villager.rotation.y = PI
	_block(L.flat(villager.position), Vector2(.46,.40), 0, 1.78)
	# His sweeping and feed corner; the presence test is set by the ride world.
	add_child(chores)
	chores.floor_height = func(q: Vector2) -> float: return country.height(q) + .026
	chores.build(villager, Callable())
	for footprint in chores.footprints():
		_block(footprint[0], Vector2.ONE*footprint[1]*2.0, 0, 1.4)
	_build_pen()
	_build_stops()
	for q in [Vector2(1.4,16),Vector2(27.5,16)]:
		_sign(q, 'Drumul de fân\nGrajdul lui Grigore', PI)
		_sign(q + Vector2(0,2.2), 'Satul\nTrecere pe jos')
	_sign(Vector2(3.2,27.4), 'La Grigore\nUrcă din lateral', PI)
	_sign(Vector2(81.0,94.6), 'Izvorul de sub fag\nLasă calul la jgheab', -PI*.5)

func set_near(near: bool) -> void:
	_near = near
	villager.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	chores.process_mode = villager.process_mode
	set_process(_near and _pasture_visible)

func _stable_block(offset: Vector2, dimensions: Vector2, low: float, high: float) -> void:
	var q := L.STABLE + offset
	var delta: float = _country.height(L.STABLE) - _country.height(q)
	_block(q, dimensions, low + delta, high + delta)

func _stable_floor() -> void:
	# A packed-earth floor follows the walking surface through the threshold.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	s.set_material(paint)
	var origin := L.STABLE - Vector2(3.43, 2.64)
	for x in 14:
		for z in 11:
			for corner in [Vector2(0,0), Vector2(1,0), Vector2(0,1),
					Vector2(1,0), Vector2(1,1), Vector2(0,1)]:
				var p: Vector2 = Vector2(x, z) + corner
				var q := origin + p * Vector2(6.86/14.0, 5.19/11.0)
				var tint := .5 + .21 * sin(p.x*3.7+p.y*1.9) + .21 * sin(p.x*6.2-p.y*1.3)
				s.set_color(Color('776343').lerp(Color('9b825a'), tint))
				s.set_normal(Vector3.UP)
				s.add_vertex(_country.surface(q) + Vector3.UP*.026)
	s.index()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = s.commit()
	add_child(floor_mesh)

func _build_pen() -> void:
	var nw := Vector2(13.45, 28.9)
	var ne := Vector2(22.40, 28.9)
	var sw := Vector2(13.45, 38.1)
	var se := Vector2(22.40, 38.1)
	var gate_left := Vector2(17.10, 38.1)
	var gate_right := Vector2(18.65, 38.1)
	for end in [[nw, ne], [nw, sw], [ne, se], [sw, gate_left], [gate_right, se]]:
		_fence_line(end[0], end[1])
	for corner in [nw, ne, sw, se, gate_left, gate_right]:
		_fence_post(corner)
	# The gate stands tied back against the rails. The opening is walkable.
	for h in [.36, .72]:
		_box(gate_right + Vector2(.75, .12), Vector2(1.53, .10), .095, h, '725434')
	_box(gate_right + Vector2(1.46, .12), Vector2(.095, .11), .76, .12, '655038')
	_block(gate_right + Vector2(.78, .12), Vector2(1.50, .14), 0, .84)
	_batch_fence()
	_trough(Vector2(20.76, 30.15), 1.45, false)
	_build_stock()

func _fence_line(a: Vector2, b: Vector2) -> void:
	var sections := ceili(a.distance_to(b) / 2.25)
	for i in sections:
		var start := a.lerp(b, float(i)/sections)
		var end := a.lerp(b, float(i+1)/sections)
		if i > 0: _fence_post(start)
		for height in [.34, .68]:
			var p: Vector3 = _country.surface(start) + Vector3.UP*height
			var q: Vector3 = _country.surface(end) + Vector3.UP*(height + .022 * sin(i+start.x))
			var turn := Basis(Quaternion(Vector3.UP, (q-p).normalized()))
			_fence_piece((p+q)*.5, Vector3(.105, p.distance_to(q), .10), Color('8a6c45'), turn)
		var size := (end-start).abs() + Vector2.ONE*.11
		_block((start+end)*.5, size, -.10, .81)

func _fence_post(q: Vector2) -> void:
	var p: Vector3 = _country.surface(q)
	_fence_piece(p + Vector3.UP*.445, Vector3(.15, 1, .16), Color('604a34'))
	_fence_piece(p + Vector3.UP*.978, Vector3(.115, .065, .12), Color('8e7152'))
	_block(q, Vector2(.15, .16), 0, 1.01)

func _fence_piece(p: Vector3, size: Vector3, tint: Color, turn := Basis.IDENTITY) -> void:
	_fence_pieces.append(Transform3D(turn * Basis.from_scale(size), p))
	_fence_colors.append(tint.lerp(Color('a58d64'), .18 * absf(sin(p.x*3.1+p.z*1.7))))

func _batch_fence() -> void:
	var shape := BoxMesh.new()
	shape.size = Vector3.ONE
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .95
	shape.material = paint
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = _fence_pieces.size()
	for i in _fence_pieces.size():
		batch.set_instance_transform(i, _fence_pieces[i])
		batch.set_instance_color(i, _fence_colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = 'GardulPășunii'
	node.multimesh = batch
	add_child(node)
	_fence_pieces.clear()
	_fence_colors.clear()

func _build_stock() -> void:
	add_child(flock)
	flock.name = 'OiLaPășune'
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .92
	var bodies := _stock_batch('Trunchiuri', Flock._body(paint))
	_heads = _stock_batch('Capete', Flock._head(paint))
	for i in STOCK.size():
		var entry: Array = STOCK[i]
		var q: Vector2 = entry[0]
		var size: float = entry[2]
		var heading := Basis(Vector3.UP, entry[1])
		var pitch := Quaternion(Vector3.UP, _grade_normal(q))
		var ground_basis := Basis(pitch) * heading
		var origin: Vector3 = _country.surface(q) + Vector3.UP*.008
		_body_frames.append(Transform3D(ground_basis.scaled(Vector3.ONE*size), origin))
		bodies.set_instance_transform(i, _body_frames[i])
		bodies.set_instance_color(i, Flock.COATS[i])
		_heads.set_instance_color(i, Flock.COATS[i])
		# Two short boxes follow the body axis, plus a lower head envelope.
		for offset in [-.30, .12, .43]:
			var center := L.flat(origin + heading.z*size*offset)
			_block(center, Vector2.ONE*size*.53, 0, size*(.88 if offset > .4 else 1.05))
	_update_heads()
	var screen := VisibleOnScreenNotifier3D.new()
	screen.aabb = AABB(Vector3(14, 0, 30.5), Vector3(8, 3.5, 6.2))
	flock.add_child(screen)
	screen.screen_entered.connect(_show_stock.bind(true))
	screen.screen_exited.connect(_show_stock.bind(false))
	set_process(false)

func _stock_batch(label: String, mesh: Mesh) -> MultiMesh:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.custom_aabb = AABB(Vector3(14, 0, 30.5), Vector3(8, 3.5, 6.2))
	instances.instance_count = STOCK.size()
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = instances
	flock.add_child(node)
	return instances

func _show_stock(seen: bool) -> void:
	_pasture_visible = seen
	set_process(_near and _pasture_visible)

func _process(dt: float) -> void:
	_time += dt
	_update_heads()

func _update_heads() -> void:
	for i in STOCK.size():
		var size: float = STOCK[i][2]
		var body := _body_frames[i]
		var beat := _time * (.57 + .08*i) + i*2.37
		var graze := smoothstep(-.30, .61, sin(beat))
		var pitch := lerpf(-.17, 1.31, graze) + sin(_time*5.2+i)*.032
		var turn := Basis(Vector3.UP, .18*cos(beat*.85)*(1-graze))
		var at := body * (Flock.NECK - Vector3.UP*.077*graze)
		var heading := body.basis.orthonormalized() * turn * Basis(Vector3.RIGHT, pitch)
		_heads.set_instance_transform(i, Transform3D(heading.scaled(Vector3.ONE*size), at))

func _grade_normal(q: Vector2) -> Vector3:
	return Vector3(_country.height(q-Vector2(.5,0)) - _country.height(q+Vector2(.5,0)), 1.0,
		_country.height(q-Vector2(0,.5)) - _country.height(q+Vector2(0,.5))).normalized()

func _build_stops() -> void:
	for q in [Vector2(-35,58),Vector2(-36,66),Vector2(-42,73),Vector2(-47,82),Vector2(-39,75)]:
		var y: float = _country.height(q)
		F.taper(self,L.point(q,y),L.point(q,y+2.35),1.13,.14,'b5a36d')
		F.taper(self,L.point(q,y),L.point(q,y+2.61),.065,.044,'675235')
		_block(q,Vector2(1.82,1.82),0,1.89)
	_sign(Vector2(-40.4,54), 'Fâneața cu căpițe', PI*.76)
	for i in 7:
		var q := Vector2(-44.1+cos(i*.49)*4.3,136.4+sin(i*.49)*2.1)
		_stone(q,Vector3(1.25,1.1 + (i%2)*.38,.79))
	_sign(Vector2(-46,134.4), 'Coasta Făgarului')
	var kiln := Vector2(14,134)
	var kiln_y: float = _country.height(kiln)
	F.taper(self,L.point(kiln,kiln_y),L.point(kiln,kiln_y+1.57),1.53, .57,'443b32')
	F.round_part(self,L.point(kiln,kiln_y+.30),Vector3(1.01,.57,1.66),'231f1c')
	_block(kiln,Vector2(2.65,2.65),0,1.57)
	for i in 5:
		var q := Vector2(17.2+i*.34,133.7)
		_box(q,Vector2(.22,1.45),.23,0,'6e523b')
	_sign(Vector2(11.9,132.5), 'Cuptorul cărbunarilor')
	for z in [92.60,94.48,97.11,99.15]:
		_stone(Vector2(84.8,z),Vector3(.63,1.08,1.69))
	for z in [92.0,100.0]:
		_stone(Vector2(86.7,z),Vector3(4.65,1.12,.86))
	_stone(Vector2(89.25,96),Vector3(1.65,1.53,8.0))
	# The wet side of the spring stands flush with the basin and joins the slab.
	var basin := SPRING + Vector2(.62, 0)
	_box(basin, Vector2(.65, 1.36), .16, 0, '716b60')
	for side in [-1, 1]:
		_box(basin + Vector2(side*.29, 0), Vector2(.09, 1.36), .23, .16, '8b8374')
		_box(basin + Vector2(0, side*.64), Vector2(.58, .08), .23, .16, '887e70')
	_box(basin, Vector2(.49, 1.18), .016, .292, '64878b')
	_box(basin + Vector2(.43, 0), Vector2(.33, .19), .065, .44, '6f7a72')
	_box(basin + Vector2(.31, 0), Vector2(.030, .082), .14, .309, '91b3ad')
	_block(basin, Vector2(.67, 1.36), 0, .39)
	_trough(Vector2(81.2, 98.4), 1.90, true)
	_incise_arrow(basin + Vector2(.285, -.31), .39, -1.0)
	_incise_arrow(basin + Vector2(.285, .31), .39, 1.0)

func _trough(q: Vector2, length: float, water: bool) -> void:
	for side in [-1, 1]:
		_box(q + Vector2(side*(length*.5-.19), 0), Vector2(.14, .48), .245, -.035, '594331')
		_box(q + Vector2(0, side*.218), Vector2(length, .079), .224, .198, '836240')
		_box(q + Vector2(side*(length*.5-.04), 0), Vector2(.08, .42), .224, .198, '6e523b')
	_box(q, Vector2(length, .45), .087, .188, '70553c')
	_box(q, Vector2(length-.16, .34), .014, .34 if water else .27, '709297' if water else 'a18b4c')
	_block(q, Vector2(length, .515), 0, .423)

func _incise_arrow(q: Vector2, height: float, direction: float) -> void:
	var a: Vector3 = _country.surface(q) + Vector3.UP * (height+.005)
	var b := a + Vector3.BACK*.13*direction
	_groove(a - Vector3.BACK*.10*direction, b)
	for side in [-1, 1]:
		_groove(b, b - Vector3.BACK*.065*direction + Vector3.RIGHT*.026*side)

func _groove(a: Vector3, b: Vector3) -> void:
	var mark := F.box(self, (a+b)*.5, Vector3(.01, a.distance_to(b), .006), '48433b')
	mark.quaternion = Quaternion(Vector3.UP, a.direction_to(b))

func _stone(q: Vector2, size: Vector3) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	mesh.set_material(paint)
	var rings: Array[PackedVector3Array] = []
	for row in 3:
		var rim := PackedVector3Array()
		for i in 8:
			var a := TAU*float(i)/8 + .26
			var rough := .94 + .06*sin(i*8.4+q.x*.64)
			var spread := [.87, 1.0, .64][row] as float
			var at := q + Vector2(cos(a)*size.x, sin(a)*size.z)*.5*rough*spread
			var level := [-.19, .45, .90][row] as float
			var ground: Vector3 = _country.surface(at)
			ground.y += (level + .066*sin(i*5.2 + row + q.y))*size.y
			rim.append(ground)
		rings.append(rim)
	for i in 8:
		var j := (i+1)%8
		var tone := Color('7d776a').lerp(Color('a9a092'), .5+.39*sin(i*3.1+q.x))
		for row in 2:
			_rock_tri(mesh, rings[row][i], rings[row][j], rings[row+1][i], tone.darkened(.13 if row == 0 else .03))
			_rock_tri(mesh, rings[row][j], rings[row+1][j], rings[row+1][i], tone)
		var crown: Vector3 = _country.surface(q) + Vector3.UP*size.y*.93
		_rock_tri(mesh, rings[2][i], rings[2][j], crown, tone.lightened(.10))
	mesh.generate_normals()
	var rock := MeshInstance3D.new()
	rock.mesh = mesh.commit()
	add_child(rock)
	_block(q, Vector2(size.x,size.z)*.84, 0, size.y*.86)

func _rock_tri(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
	mesh.set_smooth_group(-1)
	mesh.set_color(tone)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)

func _block(q: Vector2, size: Vector2, low: float, high: float) -> void:
	_country.add_block(q,size,low,high)

func _box(q: Vector2, size: Vector2, h: float, base: float, color: String) -> void:
	F.box(self,_country.surface(q)+Vector3.UP*(base+h*.5),Vector3(size.x,h,size.y),color)

func _sign(q: Vector2, words: String, yaw := 0.0) -> void:
	var signpost := Node3D.new()
	add_child(signpost)
	signpost.position = _country.surface(q)
	signpost.rotation.y = yaw
	F.box(signpost,Vector3(0,.62,-.075),Vector3(.10,1.24,.11),'5d4734')
	F.box(signpost,Vector3(0,1.27,0),Vector3(1.75,.41,.08),'704f35')
	var label := Label3D.new()
	label.text = words
	label.font_size = 32
	label.pixel_size = .0042
	label.modulate = Color('ffedc5')
	label.outline_size = 4
	label.double_sided = false
	label.position = Vector3(0,1.28,.047)
	signpost.add_child(label)
	_block(q,Vector2(.16,.16),0,1.43)
