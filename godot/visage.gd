extends RefCounted

# Blender assets are cached by sculpt. Different palettes and roles share the
# imported meshes while the visible instances keep their own expression weights.
const HEADS := 'res://art/atelier/heads/'
const BROW_Y := .160
const TUCKED_HAIR := ['palarie','caciula','boyar','helm','hunter','strajer',
	'marama','kerchief','woolhood','veil']
static var _kits := {}
static var _paints := {}
static var _blink_control: ArrayMesh


static func build(head: Node3D, role: String, look: Dictionary) -> Dictionary:
	if role == 'child' and look.get('braid',false):
		role = 'marioara'
	var kit := _kit(role,look.get('kid',false))
	var face := _mesh(head,kit['SculptedHead'],look)
	face.name = 'SculptedHead'
	var hat := str(look.get('hat','none'))
	var hair := 'HairTucked' if hat in TUCKED_HAIR and kit.has('HairTucked') else 'Hair'
	_mesh(head,kit[hair],look)
	if kit.has('Braids') and (role in ['child','shrine'] or look.get('braid',false)):
		_mesh(head,kit['Braids'],look)
	match hat:
		'marama','kerchief','woolhood':
			if kit.has('Scarf'): _mesh(head,kit['Scarf'],look)
		'veil':
			if kit.has('Veil'): _mesh(head,kit['Veil'],look)

	var beard: MeshInstance3D
	var style := str(look.get('beard','none'))
	if style in ['full','long','goatee','mustache']:
		beard = _mesh(head,kit['Beard_'+style],look)
		beard.name = 'Beard'

	# Folk and regional actors keep their existing controls. The adapter sends
	# gaze, brow and lip motion to the connected face mesh.
	var lids := _control(head,'Eyelids')
	if not _blink_control:
		_blink_control = _make_blink_control()
	lids.mesh = _blink_control
	var eyes: Array[Node3D] = []
	var pupils: Array[Node3D] = []
	var brows: Array[MeshInstance3D] = []
	for i in 2:
		var eye := Node3D.new()
		eye.name = 'EyeControl'+str(i)
		head.add_child(eye)
		eye.position = Vector3((i*2-1)*.046,.130,.112)
		var pupil := Node3D.new()
		pupil.name = 'PupilControl'
		eye.add_child(pupil)
		eyes.append(eye)
		pupils.append(pupil)
		var brow := _control(head,'BrowControl'+str(i))
		brow.position = Vector3(eye.position.x,BROW_Y,.115)
		brows.append(brow)
	var mouth := Node3D.new()
	mouth.name = 'MouthControl'
	mouth.position = Vector3(0,.035,.111)
	head.add_child(mouth)
	var opening := _control(mouth,'Opening')
	opening.scale = Vector3(.049,.008,1)
	var lower := _control(mouth,'LowerLip')
	lower.scale = Vector3(.043,.008,1)
	var teeth := _control(mouth,'Teeth')

	var driver := MorphDriver.new()
	driver.name = 'AtelierExpressions'
	driver.face = face
	driver.lids = lids
	driver.pupils = pupils
	driver.brows = brows
	driver.opening = opening
	head.add_child(driver)
	return {'face':face,'lids':lids,'eyes':eyes,'pupils':pupils,'brows':brows,'mouth':mouth,
		'opening':opening,'lower_lip':lower,'teeth':teeth,'beard':beard,'brow_y':BROW_Y}


static func _kit(role: String, child: bool) -> Dictionary:
	if _kits.has(role): return _kits[role]
	var path := HEADS+role+'.glb'
	if not ResourceLoader.exists(path):
		role = 'child' if child else 'villager'
		if _kits.has(role): return _kits[role]
		path = HEADS+role+'.glb'
	var packed := load(path) as PackedScene
	var model := packed.instantiate()
	var kit := {}
	for node: MeshInstance3D in model.find_children('*','MeshInstance3D',true,false):
		kit[node.name] = node.mesh
	model.free()
	_kits[role] = kit
	return kit


static func _mesh(parent: Node3D, shape: ArrayMesh, look: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	for i in shape.get_surface_count():
		var imported := shape.surface_get_material(i) as StandardMaterial3D
		if imported == null: continue
		var tint := Color.WHITE
		var specular := .23
		match imported.resource_name:
			'Skin': tint=Color(look.get('skin','d49c76'))
			'Lips':
				tint=Color(look.get('skin','d49c76')).lerp(Color(look.get('lip','955c52')),.46)
			'ChildLips':
				tint=Color(look.get('skin','d49c76')).lerp(Color(look.get('lip','a66e60')),.08)
			'Hair': tint=Color(look.get('hair','4a3220'))
			'Iris': tint=Color(look.get('iris','67513b'))
			'ChildIris': tint=Color(look.get('iris','84825a'))
			'Cloth': tint=Color(look.get('hat_color','504438'))
		if imported.resource_name == 'Iris': specular = .32
		var key := imported.resource_name+':'+tint.to_html()
		if not _paints.has(key):
			var paint := imported.duplicate() as StandardMaterial3D
			paint.albedo_color = tint
			paint.metallic_specular = specular
			_paints[key] = paint
		node.set_surface_override_material(i,_paints[key])
	parent.add_child(node)
	return node


static func _control(parent: Node3D, label: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.hide()
	parent.add_child(node)
	return node


static func _make_blink_control() -> ArrayMesh:
	# Keeps the native MeshInstance3D blend-weight interface Folk already uses.
	# Its invisible triangle never becomes a draw call.
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape('Blink')
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT])
	var shape := arrays.duplicate()
	shape[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[shape])
	return mesh


class MorphDriver extends Node3D:
	var face: MeshInstance3D
	var lids: MeshInstance3D
	var opening: MeshInstance3D
	var pupils: Array[Node3D]
	var brows: Array[MeshInstance3D]
	var channels := PackedInt32Array()
	var previous := PackedFloat32Array([0,0,0,0,0])

	func _ready() -> void:
		process_priority = 80
		for label in ['Blink','Gaze','LookUp','Brow','Round']:
			channels.append(face.find_blend_shape_by_name(label))
		visibility_changed.connect(_refresh)
		_refresh()

	func _refresh() -> void:
		set_process(is_visible_in_tree())

	func _process(_dt: float) -> void:
		var blink := lids.get_blend_shape_value(0)
		var gaze := (pupils[0].position+pupils[1].position)*.5
		var raised := ((brows[0].position.y+brows[1].position.y)*.5-BROW_Y)/.007
		var stress := (brows[1].rotation.z-brows[0].rotation.z)*.18
		var roundness := (.049-opening.scale.x)/.016
		_morph(0,blink)
		_morph(1,clampf(gaze.x/.0028,-1,1)*(1-blink))
		_morph(2,clampf(gaze.y/.0028,-1,1)*(1-blink))
		_morph(3,clampf(raised+stress,-.6,1))
		_morph(4,clampf(roundness,-.40,1))

	func _morph(index: int, value: float) -> void:
		if channels[index]<0 or absf(previous[index]-value)<.002: return
		previous[index] = value
		face.set_blend_shape_value(channels[index],value)
