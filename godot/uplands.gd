extends RefCounted

const ABBEY := Vector2(-40.8, -54.1)
const CLIMB := [Vector2(-33.15,-35.3),Vector2(-35.25,-36.8),Vector2(-39.25,-38.5),
	Vector2(-41.1,-40.2),Vector2(-39.4,-41.0),Vector2(-35.6,-42.25),Vector2(-34.8,-44.0),
	Vector2(-36.5,-45.0),Vector2(-41.65,-46.8),Vector2(-43.8,-48.4),Vector2(-41.7,-49.3),
	Vector2(-37.55,-50.5),Vector2(-36.35,-51.8),Vector2(-38.3,-52.7),Vector2(-40.75,-53.1)]

static func build(ground: Node3D) -> void:
	if ground.has_node('Uplands'):
		return
	var root := Node3D.new()
	root.name = 'Uplands'
	ground.add_child(root)
	var meadow := StandardMaterial3D.new()
	meadow.vertex_color_use_as_albedo = true
	meadow.vertex_color_is_srgb = true
	meadow.roughness = 1.0
	meadow.albedo_color = Color('b1aebb')
	_patch(root, Rect2(-65,-69,32,49), Vector2i(68,99), 0, meadow)
	_patch(root, Rect2(33,-61,30,51), Vector2i(51,77), 1, meadow)
	_patch(root, Rect2(33,-3,26,23), Vector2i(43,41), 2, meadow)
	_patch(root, Rect2(-33,-84,66,22), Vector2i(80,34), 3, meadow)
	var batches := {}
	_abbey(batches)
	_dress(batches)
	_draw(root,batches,meadow)

static func _height(p: Vector2, zone: int) -> float:
	var x := p.x
	var z := p.y
	if zone == 0:
		var inward := -x-33.0
		var rise := smoothstep(0.0,19.5,inward+sin(z*.25)*smoothstep(0.0,4.0,inward)*1.48)
		var peaks := 7.8 * exp(-pow((z+47.0)/12.1,2.0)) + 7.6 * exp(-pow((z+31.0)/7.6,2.0))
		var ripple := sin((z+0.31*x)*.48)*.96 + sin(x*.77-z*.18)*.53
		var crease := inward+1.23*sin(z*.28)
		var shelves := (.23*sin(crease*2.7)+.21*cos(crease*1.35))*smoothstep(1.0,5.0,inward)
		var h := .022 + (rise*(1.9+peaks+ripple)+shelves)*smoothstep(-20.0,-29.0,z)
		var court := (p-ABBEY)*Vector2(.74,1.02)
		return lerpf(h, 5.85, 1.0-smoothstep(2.65,5.1,court.length()))
	if zone in [1,2]:
		var inward := x-33.0
		var drape := smoothstep(0.0,4.0,inward)
		var contour := inward + sin(z*.149)*1.44+ sin(z*.33)*.49
		var steps := floorf(contour/3.65)+smoothstep(.64,.97,fposmod(contour,3.65)/3.65)
		var fold := .53+.47 * exp(-pow((z+26.0)/25.0,2.0)) if zone==1 else .51
		var edge := sin(PI*smoothstep(-61.0,-9.3,z))*.67+.33 if zone==1 else smoothstep(-3.0,4.0,z)
		return .022 + drape*maxf(0.0,steps*.80+sin(z*.27)*.64+sin(x*.48+z*.31)*.23)*fold*edge
	var inward := -z-62.0
	return .022 + smoothstep(.0,10.5,inward)*(1.7+.66*sin(x*.13)+3.6*pow(absf(sin(x*.076)),2.0))

static func _trail_distance(p: Vector2) -> float:
	var value := 18.0
	for i in range(1,CLIMB.size()):
		var a: Vector2 = CLIMB[i-1]
		var d: Vector2 = CLIMB[i]-a
		if absf(p.x-a.x)>7.1 or absf(p.y-a.y)>5.5:
			continue
		var h := a+d*clampf((p-a).dot(d)/d.length_squared(),0.0,1.0)
		value = minf(value,p.distance_squared_to(h))
	return sqrt(value)

static func _patch(root: Node3D, area: Rect2, cells: Vector2i, zone: int, paint: Material) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j in range(cells.y+1):
		for i in range(cells.x+1):
			var p := area.position+area.size*Vector2(float(i)/cells.x,float(j)/cells.y)
			var h := _height(p,zone)
			var dx := _height(p+Vector2(.21,0),zone)-_height(p-Vector2(.21,0),zone)
			var dz := _height(p+Vector2(0,.21),zone)-_height(p-Vector2(0,.21),zone)
			var normal := Vector3(-dx,.42,-dz).normalized()
			vertices.append(Vector3(p.x,h,p.y))
			normals.append(normal)
			var weave := .51+.23*sin(p.x*1.41+p.y*.62)+.15*sin(p.y*2.7-p.x*.75)+.10*sin(p.x*4.51+p.y*5.72)
			var valley := Color('505d49') if zone==0 else Color('60684b')
			var slope := Color('777f59') if zone==0 else Color('918351')
			var tint := valley.lerp(slope,clampf(weave,0.0,1.0))
			tint = tint.lerp(Color('636775').lerp(Color('85818a'),weave),smoothstep(.09,.59,1.0-normal.y)*.86)
			if zone==0 and p.x>-46.0 and p.y>-56.0 and p.y<-34.4:
				var distance := _trail_distance(p)
				var path := Color('b29a76').lerp(Color('8b765d'), weave*.54)
				tint = tint.lerp(Color('514f49'),.68*(1.0-smoothstep(.82,1.22,distance)))
				tint = tint.lerp(path.lightened(.13),1.0-smoothstep(.58,.94,distance+.15*(weave-.5)))
			elif zone in [1,2]:
				var furl := .5+.5*sin((p.x-33.0 + 1.44*sin(p.y*.149))*TAU/3.65)
				tint = tint.lerp(Color('a19462'),.21*furl*smoothstep(33.0,39.0,p.x))
			colors.append(tint)
	var stride := cells.x+1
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

static func _put(batches: Dictionary, kind: String, p: Vector3, size: Vector3, tint: String, yaw := 0.0, pitch := 0.0) -> void:
	if not batches.has(kind):
		batches[kind] = []
	batches[kind].append([Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)).scaled_local(size),p),Color(tint)])

static func _abbey(batches: Dictionary) -> void:
	var p := Vector3(ABBEY.x,5.85,ABBEY.y)
	# A limestone church with a separate belfry and a low south-facing guest wing.
	_put(batches,'box',p+Vector3(0,.09,0),Vector3(6.6,1.11,4.26),'696879')
	_put(batches,'box',p+Vector3(-.57,1.79,-.28),Vector3(3.21,2.99,2.76),'9e8d7a')
	_put(batches,'box',p+Vector3(1.86,1.22,-.27),Vector3(1.74,1.90,2.52),'95837a')
	for side in [-1,1]:
		_put(batches,'box',p+Vector3(-.56,3.66,side*.77-.28),Vector3(3.59,.18,1.94),'41465d',0,side*.49)
		_put(batches,'box',p+Vector3(1.89,2.50,side*.69-.27),Vector3(1.99,.16,1.61),'565268',0,side*.38)
	for x in [-1.57,-.61,.36,1.59,2.16]:
		var height := 1.85 if x<.5 else 1.39
		_put(batches,'box',p+Vector3(x,height,1.13),Vector3(.34,.80,.15),'62596b')
		_put(batches,'box',p+Vector3(x,height-.022,1.218),Vector3(.18,.58,.035),'d5a477')
	for entry in [Vector3(-2.39,4.71,.12),Vector3(.08,4.17,-.12)]:
		var tower: Vector3 = p+entry
		var h: float = entry.y
		_put(batches,'box',p+Vector3(entry.x,h*.5+.27,entry.z),Vector3(1.02,h+.06,1.05),'8b7976')
		_put(batches,'box',tower+Vector3(0,-.54,.56),Vector3(.29,.64,.06),'423f53')
		_put(batches,'box',tower+Vector3(0,-.13,0),Vector3(1.15,.16,1.14),'a19586')
		_put(batches,'roof',tower+Vector3.UP*.94,Vector3(1.50,2.04,1.50),'424759',PI/4)
		_put(batches,'box',tower+Vector3.UP*2.12,Vector3(.095,.46,.095),'a38d72')
		_put(batches,'box',tower+Vector3.UP*2.18,Vector3(.33,.070,.072),'a38d72')
	for i in 12:
		var x := (i-5.5)*.49
		_put(batches,'box',p+Vector3(x,.51,1.99),Vector3(.469,.48,.28),'8c817b' if i%2 else '766f78')
		if i in [0,5,11]:
			_put(batches,'box',p+Vector3(x,.84,1.99),Vector3(.40,.20,.35),'a39787')
	for i in 9:
		var q := Vector2(-39.75-i*.41,-51.20+i*.18)
		var h := _height(q,0)
		_put(batches,'rock',Vector3(q.x,h+.10,q.y),Vector3(.68,.35,.42),'8a8175',i*.43)

static func _dress(batches: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19231
	for patch in [Vector3(-46.2,-26.8,0),Vector3(-38.1,-32.8,0),Vector3(-46.4,-41.0,0),
			Vector3(-49.3,-56.0,0),Vector3(-36.0,-57.4,0),Vector3(42.4,-40.0,1),
			Vector3(49.8,-53.6,1),Vector3(47.3,-14.8,1),Vector3(45.8,8.6,2),Vector3(-19.5,-69.4,3),Vector3(16.1,-69.3,3)]:
		var zone := int(patch.z)
		for i in 13:
			var q := Vector2(patch.x+rng.randf_range(-4.3,4.3),patch.y+rng.randf_range(-4.1,4.1))
			if (absf(q.x)<33.9 and zone!=3) or (zone==3 and q.y>-62.7):
				continue
			if zone==0 and (q.distance_to(ABBEY)<5.4 or _trail_distance(q)<1.17):
				continue
			var y := _height(q,zone)
			var p := Vector3(q.x,y,q.y)
			var h := rng.randf_range(1.45,3.66)
			var yaw := rng.randf()*TAU
			if i%4==0:
				_put(batches,'rock',p+Vector3.UP*.14,Vector3(h*.53,.43,h*.39),'777783',yaw)
				continue
			_put(batches,'box',p+Vector3.UP*h*.41,Vector3(.14,h*.82,.14),'514b52',yaw,.035*sin(i))
			for j in 3:
				var w := h*(.51-.119*j)
				var tint: String = ['3e5050','495b53','566657'][j] if zone==0 else ['465749','55634f','606e54'][j]
				_put(batches,'fir',p+Vector3(.08*j,h*(.42+.222*j),0),Vector3(w,h*.55,w),tint,yaw+.4*j,.035*sin(i+j))
	for i in 27:
		var q := Vector2(35.9 + (i%6)*3.11 + 1.26*sin(i*1.32),-19.0 - floorf(i/6.0)*5.77 + 1.04*cos(i*2.16))
		var y := _height(q,1)
		_put(batches,'hay',Vector3(q.x,y+.43,q.y),Vector3(1.06,.88,1.01),'ad8f55',i*.81)
		_put(batches,'hay',Vector3(q.x,y+.79,q.y),Vector3(.74,.49,.79),'bd9b5b',i*.81)

static func _taper(radius: float, top: float, sides: int) -> CylinderMesh:
	var shape := CylinderMesh.new()
	shape.height = 1.0
	shape.bottom_radius = radius
	shape.top_radius = top
	shape.radial_segments = sides
	shape.rings = 0
	return shape

static func _draw(root: Node3D, batches: Dictionary, paint: Material) -> void:
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	var forms := {'box':BoxMesh.new(),'fir':_taper(.5,.015,7),'hay':_taper(.5,.18,8),
		'roof':_taper(.5,.017,4),'rock':stone}
	for kind: String in batches:
		var bits: Array = batches[kind]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = forms[kind]
		batch.instance_count = bits.size()
		for i in bits.size():
			batch.set_instance_transform(i,bits[i][0])
			batch.set_instance_color(i,bits[i][1])
		var item := MultiMeshInstance3D.new()
		item.multimesh = batch
		item.material_override = paint
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(item)
