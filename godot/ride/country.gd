extends Node3D

const L = preload('res://ride/layout.gd')
const Farm = preload('res://ride/farm.gd')
const Ground = preload('res://ride/ground.gdshader')
const TILE := 24
const STREAM_CELL := 4
const LOD_MARGIN := 8.0

var farm := Farm.new()
var blockers := {}
var foliage: Array[Vector3] = []
var trees := 0
var terrain_triangles := 0
var _groves: Array[Array] = []
var _focus_tile := Vector2i(999, 999)
var _rng := RandomNumberGenerator.new()

func build() -> void:
	name = 'DrumulCălare'
	_rng.seed = 7832
	var paint := ShaderMaterial.new()
	paint.shader = Ground
	for z in range(int(L.LAND.position.y), int(L.LAND.end.y), TILE):
		for x in range(int(L.LAND.position.x), int(L.LAND.end.x), TILE):
			var start := Vector2i(x, z)
			var end := Vector2i(L.LAND.end).min(start + Vector2i.ONE * TILE)
			var tile := Node3D.new()
			tile.position = L.point(Vector2(start))
			add_child(tile)
			_build_ground(tile, start, end, paint)
			_build_grove(tile, start, end)
	_build_boundary()
	add_child(farm)
	farm.build(self)
	update_stream(Vector3.ZERO)

func update_stream(p: Vector3) -> void:
	# Keep ground and trunks continuous. Only exchange crown batches.
	var cell := Vector2i((L.flat(p) / STREAM_CELL).floor())
	if cell == _focus_tile: return
	_focus_tile = cell
	var radius := 44.0 if OS.has_feature('web') else 68.0
	for grove in _groves:
		var near: MultiMeshInstance3D = grove[1]
		var far: MultiMeshInstance3D = grove[2]
		var distance := L.flat(p).distance_to(grove[0])
		var detailed := distance < radius + float(grove[3]) + (LOD_MARGIN if near.visible else -LOD_MARGIN)
		near.visible = detailed
		far.visible = not detailed
	farm.set_near(L.flat(p).distance_to(L.STABLE) < 40.0)

func height(q: Vector2) -> float:
	return L.blend_height(q)

func surface(q: Vector2) -> Vector3:
	return L.point(q, height(q))

func add_block(center: Vector2, dimensions: Vector2, low := 0.0, high := 2.0) -> void:
	var rect := Rect2(center - dimensions * .5, dimensions)
	var start := Vector2i((rect.position / 4).floor())
	var end := Vector2i((rect.end / 4).floor())
	var obstacle := [rect, height(center) + low, height(center) + high]
	for z in range(start.y, end.y + 1):
		for x in range(start.x, end.x + 1):
			var key := Vector2i(x, z)
			if not blockers.has(key): blockers[key] = []
			blockers[key].append(obstacle)

func can_stand(q: Vector2, radius := .24, clearance := 1.94) -> bool:
	if not L.LAND.grow(-radius).has_point(q):
		if q.y < 14.0 - radius or q.y > 14.0 + radius or not at_gate(q, radius):
			return false
	var y := height(q)
	return not _blocked(q, radius, y + .13, y + clearance)

func at_gate(q: Vector2, margin: float) -> bool:
	for gate in L.GATES:
		if absf(q.x - gate.x) <= .70 - margin: return true
	return false

func clear_view(p: Vector3) -> bool:
	var q := L.flat(p)
	return p.y >= height(q) + .13 and not _blocked(q, .09, p.y - .03, p.y + .03)

func _blocked(q: Vector2, radius: float, lower: float, upper: float) -> bool:
	var low := Vector2i(((q - Vector2.ONE * radius) / 4).floor())
	var high := Vector2i(((q + Vector2.ONE * radius) / 4).floor())
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			for obstacle in blockers.get(Vector2i(x, z), []):
				var rect: Rect2 = obstacle[0]
				if upper > obstacle[1] and lower < obstacle[2] and rect.grow(radius).has_point(q):
					return true
	return false

func _build_ground(tile: Node3D, start: Vector2i, end: Vector2i, paint: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paint)
	var points := {}
	for z in range(start.y, end.y + 1):
		for x in range(start.x, end.x + 1):
			var q := Vector2(x, z)
			var grass := Color('687648').lerp(Color('849250'), .5 + .5 * sin(x*.127 + z*.073) * cos(z*.153))
			if x < -17 and x > -60 and z > 36 and z < 94:
				grass = grass.lerp(Color('a19b5b'), .67 + sin(x*1.1 + z*.42)*.16)
			if z > 103 and x > -31 and x < 42:
				grass = grass.lerp(Color('4e553c'), .6)
			var d := L.trail_distance(q)
			var trail := Color('978461').lerp(Color('b29a6e'), smoothstep(.3, 1.08, d))
			var color := trail.lerp(grass, smoothstep(1.05, 2.54, d))
			var y := height(q)
			var normal := Vector3(height(q - Vector2(.5,0)) - height(q + Vector2(.5,0)), 1.0,
				height(q - Vector2(0,.5)) - height(q + Vector2(0,.5))).normalized()
			points[Vector2i(x,z)] = [Vector3(x-start.x, y + .009, z-start.y), color, normal]
	for z in range(start.y, end.y):
		for x in range(start.x, end.x):
			for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]:
				var vertex: Array = points[Vector2i(x,z)+offset]
				st.set_color(vertex[1])
				st.set_normal(vertex[2])
				st.add_vertex(vertex[0])
			terrain_triangles += 2
	st.index()
	_mesh(tile, st.commit(), Vector3.ZERO)

func _build_grove(tile: Node3D, start: Vector2i, end: Vector2i) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = .38
	trunk.bottom_radius = .63
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.rings = 0
	var web := OS.has_feature('web')
	var crown := _crown_mesh(6 if web else 8, 3 if web else 5)
	var far_crown := _crown_mesh(5, 2)
	var trunk_rows: Array = []
	var crown_rows: Array = []
	for i in 24:
		var q := Vector2(_rng.randf_range(start.x+.5,end.x-.5), _rng.randf_range(start.y+.5,end.y-.5))
		if q.y < 19 or L.trail_distance(q) < 4.65 or q.distance_to(L.STABLE) < 16: continue
		if q.x < -18 and q.x > -62 and q.y < 97: continue
		var woods := q.y > 109 and q.x > -31 and q.x < 51
		if not woods and q.y < L.LAND.end.y-10 and q.x > -66 and q.x < 100 and i%7 != 0: continue
		var h := _rng.randf_range(11, 22) if woods else _rng.randf_range(5.5, 11)
		var p := surface(q) - tile.position
		var thick := h*.043
		trunk_rows.append([Transform3D(Basis.from_scale(Vector3(thick,h*.89,thick)),p+Vector3.UP*h*.432),Color('5a5042')])
		var col := Color('4c6639').lerp(Color('79894b'), _rng.randf())
		for j in (2 if web else 3):
			var shift := Vector3(sin(j*2.39+i)*h*.11,h*(.78+.07*j),cos(j*2.39+i)*h*.11)
			var scale3 := Vector3(h*.42,h*.46,h*.36)
			crown_rows.append([Transform3D(Basis.from_scale(scale3),p+shift),col.lightened(.025*j)])
		foliage.append(L.point(q, h))
		trees += 1
		add_block(q, Vector2.ONE*thick*1.2, -.15, h*.88)
	_batch(tile, trunk, trunk_rows)
	if not crown_rows.is_empty():
		var near := _batch(tile, crown, crown_rows)
		var far := _batch(tile, far_crown, crown_rows)
		near.hide()
		var bias := posmod(start.x * 17 + start.y * 59,13) - 6
		_groves.append([(Vector2(start) + Vector2(end)) * .5, near, far, bias])

func _crown_mesh(segments: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh

func _build_boundary() -> void:
	# Continuous low dry-stone wall at the village edge, with two human-width gaps.
	var wall := BoxMesh.new()
	wall.size = Vector3.ONE
	var rows: Array = []
	var sections := [Vector2(-78,-.70), Vector2(.70,25.30), Vector2(26.70,110)]
	for section in sections:
		var length: float = section.y-section.x
		var count := ceili(length / 1.18)
		for i in count:
			var width := length / count
			var x: float = section.x + (i+.5)*width
			var q := Vector2(x,14)
			rows.append([Transform3D(Basis.from_scale(Vector3(width-.026,.78+sin(i*1.9)*.13,.37)),
				L.point(q,.38)),Color('797566').lerp(Color('a0957a'), _rng.randf()*.5)])
		add_block(Vector2((section.x+section.y)*.5,14),Vector2(length,.36),-.1,.95)
	_batch(self, wall, rows)

func _batch(parent: Node3D, mesh: PrimitiveMesh, rows: Array) -> MultiMeshInstance3D:
	if rows.is_empty(): return null
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1
	mesh.material = paint
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = rows.size()
	for i in rows.size():
		multimesh.set_instance_transform(i,rows[i][0])
		multimesh.set_instance_color(i,rows[i][1])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

func _mesh(parent: Node3D, mesh: Mesh, p: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	node.position = p
	return node
