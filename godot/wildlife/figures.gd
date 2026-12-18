extends RefCounted

const DEER := 0
const HARE := 1
const RAVEN := 2
const OVAL := [Vector3(0,.10,.10),Vector3(.20,.80,.83),Vector3(.49,1,1),Vector3(.76,.80,.83),Vector3(1,.08,.08)]
const TAPER := [Vector3(0,.65,.66),Vector3(.21,1,1),Vector3(.65,.67,.67),Vector3(1,.16,.15)]
static var _meshes: Dictionary = {}
static var _coat: StandardMaterial3D

static func make(kind: int, stag: bool = false) -> Dictionary:
	if _coat == null:
		_coat = StandardMaterial3D.new()
		_coat.vertex_color_use_as_albedo = true
		_coat.vertex_color_is_srgb = true
		_coat.roughness = .86
		_coat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var root := Node3D.new()
	var body := _joint(root,Vector3.ZERO)
	var model := {'root':root,'body':body,'limbs':[],'knees':[],'ears':[]}
	if kind == DEER:
		_part(body,'deer',Vector3.ZERO)
		var neck := _joint(body,Vector3(0,1.055,.33))
		_part(neck,'deer_head',Vector3.ZERO)
		if stag:
			_part(neck,'antlers',Vector3.ZERO)
		model.head = neck
		for s in [-1,1]:
			var ear := _joint(neck,Vector3(s*.10,.54,.24))
			_part(ear,'deer_ear_l' if s<0 else 'deer_ear_r',Vector3.ZERO)
			model.ears.append(ear)
		for z in [.37,-.43]:
			for x in [-.176,.176]:
				var hip := _joint(body,Vector3(x,.79,z))
				_part(hip,'deer_thigh' if z>0 else 'deer_haunch',Vector3.ZERO)
				var knee := _joint(hip,Vector3(0,-.389,.023 if z>0 else -.057))
				_part(knee,'deer_shin',Vector3.ZERO)
				model.limbs.append(hip)
				model.knees.append(knee)
	elif kind == HARE:
		_part(body,'hare',Vector3.ZERO)
		for s in [-1,1]:
			var ear := _joint(body,Vector3(s*.059,.45,.17))
			_part(ear,'hare_ear_l' if s<0 else 'hare_ear_r',Vector3.ZERO)
			model.ears.append(ear)
			var haunch := _joint(body,Vector3(s*.13,.19,-.135))
			_part(haunch,'hare_foot',Vector3.ZERO)
			model.limbs.append(haunch)
	else:
		_part(body,'raven',Vector3.ZERO)
		for s in [-1,1]:
			var wing := _joint(body,Vector3(s*.068,.25,.029))
			_part(wing,'wing_l' if s<0 else 'wing_r',Vector3.ZERO)
			model.limbs.append(wing)
	return model

static func _joint(root: Node3D, p: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = p
	root.add_child(node)
	return node

static func _part(root: Node3D, key: String, p: Vector3) -> void:
	if not _meshes.has(key):
		_meshes[key] = _shape(key)
	var piece := MeshInstance3D.new()
	piece.mesh = _meshes[key]
	piece.material_override = _coat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = p
	root.add_child(piece)

static func _shape(key: String) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match key:
		'deer':
			_flesh(st,Vector3(0,.91,-.69),Vector3(0,.98,.62),.276,.292,'925a39','cc9865',OVAL,11)
			_flesh(st,Vector3(0,.78,-.47),Vector3(0,.77,.31),.225,.112,'cfa775','c7a77e')
			_flesh(st,Vector3(0,.91,-.63),Vector3(0,1.095,-.51),.204,.119,'dec19b','ceb087')
			_flesh(st,Vector3(0,1.02,-.64),Vector3(0,.924,-.79),.081,.065,'774932','c0a181',TAPER)
			# Small cream guard-hair marks run across the flank, not a texture decal.
			for side in [-1,1]:
				for i in 7:
					var x: float = side*(.261-.013*absf(i-3))
					var z := -.34+.091*i
					var y := .973+.052*sin(i*1.72)
					_flesh(st,Vector3(x,y,z),Vector3(x,y+.008,z+.041),.010,.012,'b48459','ad7b54',OVAL,4)
		'deer_head':
			_flesh(st,Vector3.ZERO,Vector3(0,.49,.25),.172,.153,'875438','c69263',TAPER,10)
			_flesh(st,Vector3(0,.475,.217),Vector3(0,.459,.585),.132,.124,'a06440','cba481',OVAL,10)
			_flesh(st,Vector3(0,.442,.453),Vector3(0,.436,.654),.092,.071,'b59679','ddbf9e')
			_flesh(st,Vector3(0,.470,.588),Vector3(0,.453,.668),.078,.044,'544039','382d32')
			_eyes(st,.103,.515,.382,'322626')
		'antlers':
			for s in [-1,1]:
				var a := Vector3(s*.070,.544,.273)
				var b := Vector3(s*.133,.663,.228)
				var c := Vector3(s*.245,.797,.158)
				var d := Vector3(s*.334,.972,.068)
				_flesh(st,a,b,.031,.029,'99867b','73604e',TAPER,6)
				_flesh(st,b,c,.026,.027,'bfab93','877260',TAPER,6)
				_flesh(st,c,d,.019,.018,'d4c1a8','a58d77',TAPER,6)
				_flesh(st,b,Vector3(s*.129,.827,.322),.019,.018,'d7c6ae','a39180',TAPER,6)
				_flesh(st,c,Vector3(s*.211,.933,.259),.017,.014,'d7c6ae','a39180',TAPER,6)
				_flesh(st,c.lerp(d,.54),Vector3(s*.351,.927,.208),.013,.013,'decdb6','ae9b84',TAPER,6)
		'deer_ear_l','deer_ear_r','hare_ear_l','hare_ear_r':
			var s := -1.0 if key.ends_with('_l') else 1.0
			var long := key.begins_with('hare')
			var tip := Vector3(s*(.055 if long else .179),.315 if long else .109,.038)
			var w := .045 if long else .061
			_flesh(st,Vector3.ZERO,tip,w,.036,'916747','ba9070',OVAL,7)
			_flesh(st,tip*.19+Vector3.BACK*.024,tip*.88+Vector3.BACK*.024,w*.58,.011,'b98172','d0a087',OVAL,6)
			_flesh(st,tip*.82,tip*1.015,w*.43,.020,'62505a','886554',OVAL,6)
		'deer_thigh','deer_haunch':
			var z := .023 if key=='deer_thigh' else -.057
			_flesh(st,Vector3(0,.14,0),Vector3(0,-.407,z),.094 if z>0 else .13,.106,'915939','b68053',TAPER,8)
		'deer_shin':
			_flesh(st,Vector3(0,.018,0),Vector3(0,-.370,-.025),.040,.041,'78503d','ac7952',TAPER,7)
			_flesh(st,Vector3(0,-.326,-.025),Vector3(0,-.407,.026),.053,.043,'473638','372d30',TAPER,7)
		'hare':
			_flesh(st,Vector3(0,.204,-.354),Vector3(0,.285,.255),.187,.177,'917b64','b99a73',OVAL,10)
			_flesh(st,Vector3(0,.125,-.224),Vector3(0,.171,.221),.129,.097,'c0aa8c','ddccb0')
			_flesh(st,Vector3(0,.362,.078),Vector3(0,.338,.295),.111,.109,'a98d70','d8bf9c')
			_flesh(st,Vector3(0,.315,.249),Vector3(0,.308,.354),.070,.050,'c3ac93','e2c9ad')
			_flesh(st,Vector3(0,.324,.325),Vector3(0,.309,.367),.033,.026,'715253','4a3b43')
			_flesh(st,Vector3(0,.216,-.287),Vector3(0,.262,-.421),.080,.069,'cab89c','e0d0b4')
			for s in [-1,1]:
				_flesh(st,Vector3(s*.087,.225,.165),Vector3(s*.093,.049,.218),.041,.047,'a1815b','d0b795',TAPER,7)
			_eyes(st,.093,.376,.212,'3a2c31')
		'hare_foot':
			_flesh(st,Vector3(0,.110,-.065),Vector3(0,-.128,.128),.083,.076,'957450','ba9876')
			_flesh(st,Vector3(0,-.12,.025),Vector3(0,-.146,.23),.042,.040,'bd9f7d','c8ac92')
		'raven':
			_flesh(st,Vector3(0,.233,-.26),Vector3(0,.259,.22),.116,.118,'2c334a','3e4255',OVAL,10)
			_flesh(st,Vector3(0,.305,.078),Vector3(0,.339,.269),.094,.088,'26283e','4b4d60')
			_flesh(st,Vector3(0,.340,.216),Vector3(0,.308,.400),.061,.042,'414252','252635',TAPER,7)
			for j in 5:
				var x := (j-2)*.034
				_flesh(st,Vector3(x*.47,.258,-.138),Vector3(x,.225,-.401+absf(x)*.37),.026,.018,'30374d','26293e',TAPER,6)
			for s in [-1,1]:
				_flesh(st,Vector3(s*.047,.186,.035),Vector3(s*.064,.032,.066),.015,.014,'504553','3a3640',TAPER,6)
				for j in 3:
					_flesh(st,Vector3(s*.064,.033,.062),Vector3(s*.064+(j-1)*.025,.019,.13),.008,.007,'514451','3a343d',TAPER,5)
			_eyes(st,.075,.366,.221,'201a28')
		'wing_l','wing_r':
			var s := -1.0 if key=='wing_l' else 1.0
			_flesh(st,Vector3.ZERO,Vector3(s*.52,.017,-.09),.073,.164,'384154','272b42',TAPER,8)
			for j in 8:
				var u := float(j)/7.0
				var from := Vector3(s*(.079+u*.425),.014*sin(u*PI),.02-u*.067)
				var tip := Vector3(s*(.128+u*.628),-.018-u*.042,-.251+.115*u)
				_flesh(st,from,tip,.023,.049-u*.014,'405268' if j%3==0 else '303a50','21293d',TAPER,6)
				_flesh(st,from+Vector3.DOWN*.021,from.lerp(tip,.68)+Vector3.DOWN*.022,.015,.033,'52647a','2e334c',TAPER,5)
	st.generate_normals()
	st.index()
	return st.commit()

static func _eyes(st: SurfaceTool, x: float, y: float, z: float, ink: String) -> void:
	for s in [-1,1]:
		var p := Vector3(s*x,y,z)
		_flesh(st,p+Vector3.FORWARD*.029,p+Vector3.BACK*.036,.018,.021,ink,ink,OVAL,7)
		var glint := p+Vector3(s*.018,.008,.009)
		_flesh(st,glint,glint+Vector3.BACK*.012,.006,.007,'e5ccad','897b80',OVAL,5)

static func _flesh(st: SurfaceTool, a: Vector3, b: Vector3, width: float, tall: float, base: String, belly: String, profile: Array = OVAL, sides: int = 8) -> void:
	var length := a.distance_to(b)
	if length < .00004:
		return
	var basis := Basis(Quaternion(Vector3.BACK,(b-a)/length))
	var coat := Color(base)
	var underside := Color(belly)
	for j in range(profile.size()-1):
		for i in sides:
			for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var ring: Vector3 = profile[j+corner.y]
				var angle: float = TAU*float((i+corner.x)%sides)/sides
				var rgb := coat.lerp(underside,.64*maxf(0.0,-sin(angle))).lightened(.10*maxf(0.0,sin(angle)))
				st.set_color(rgb)
				st.add_vertex(a+basis*Vector3(cos(angle)*width*ring.y,sin(angle)*tall*ring.z,ring.x*length))
