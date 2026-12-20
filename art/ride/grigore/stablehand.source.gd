extends 'res://folk.gd'

const Wardrobe = preload('res://tailor.gd')
const LOCAL_LOOK := {
	'skin':'a66d50', 'shirt':'aea089', 'vest':'524c37', 'trim':'76634b',
	'stitch':'967e67', 'stitch2':'897662', 'belt':'534031', 'legs':'5b5143',
	'hat':'none', 'beard':'none', 'stoop':.025,
}
const ADULT_SCALE := .978

static var _sculpt: PackedScene
var _face: Node3D
var _lids: Array[MeshInstance3D] = []
var _irises: Array[Node3D] = []
var _iris_rest: Array[Vector3] = []
var _eye_whites: Array[Node3D] = []
var _blinks: Array[Node3D] = []

# Folk owns the stance, contact markers and conversation contract. Use an individual
# palette before it builds the garments, leaving the shared LOOKS dictionaries alone.
func _legs(bulk: float, kid: bool) -> void:
	look = look.duplicate()
	look.merge(LOCAL_LOOK,true)
	super._legs(bulk,kid)

func build_local() -> void:
	build('villager')
	Wardrobe.fit(self)
	body.scale = Vector3.ONE*ADULT_SCALE
	if _sculpt == null:
		_sculpt = _load_model()
	if _sculpt == null:
		return
	_install_sculpt()

static func _load_model() -> PackedScene:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var bytes := Marshalls.base64_to_raw(''.join(_MODEL_PARTS))
	bytes = bytes.decompress(_MODEL_SIZE,FileAccess.COMPRESSION_DEFLATE)
	if bytes.size() != _MODEL_SIZE or doc.append_from_buffer(bytes,'',state) != OK:
		push_warning('Modelul lui Grigore nu s-a putut încărca.')
		return null
	var generated := doc.generate_scene(state)
	# The headless dummy renderer cannot return the morph target arrays.
	if DisplayServer.get_name() != 'headless' and RenderingServer.get_current_rendering_method() == 'gl_compatibility':
		for node in generated.find_children('*','MeshInstance3D',true,false):
			node.mesh = _compatibility_pigment(node.mesh)
	var scene := PackedScene.new()
	var result := scene.pack(generated)
	generated.free()
	return scene if result == OK else null

# glTF stores linear COLOR_0; Godot Compatibility shades vertex colors in sRGB.
# Keep the blend-shape arrays when rebuilding the color stream.
static func _compatibility_pigment(source: ArrayMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = source.blend_shape_mode
	for i in source.get_blend_shape_count():
		mesh.add_blend_shape(source.get_blend_shape_name(i))
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for j in colors.size():
			colors[j] = colors[j].linear_to_srgb()
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,source.surface_get_blend_shape_arrays(i))
		mesh.surface_set_material(i,source.surface_get_material(i))
	return mesh

func _install_sculpt() -> void:
	_face = _sculpt.instantiate() as Node3D
	for child in head.get_children():
		if child is Node3D:
			child.hide()
	head.add_child(_face)
	for key in ['FireȘiSprâncene','BuzeȘiNări']:
		var nearby := _face.get_node(key) as MeshInstance3D
		nearby.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nearby.visibility_range_end = 17.0
	for i in 2:
		var side := 'S' if i == 0 else 'D'
		var wrist := wrists[i]
		wrist.get_node('Hand').hide()
		for prefix in ['Mână','Unghii']:
			var detail := _face.get_node(prefix+side)
			detail.owner = null
			detail.reparent(wrist,false)
			if prefix == 'Unghii':
				detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				detail.visibility_range_end = 12.0
		_lids.append(_face.get_node('Pleoape'+side))
		_eye_whites.append(_face.get_node('Ochi'+side))
		_irises.append(_face.get_node('Iris'+side))
		_iris_rest.append(_irises[i].position)
		var blink := _face.get_node('Clipit'+side) as Node3D
		blink.hide()
		_blinks.append(blink)
	var apron := _face.get_node('Șorț') as MeshInstance3D
	apron.owner = null
	apron.reparent(torso,false)
	_apply_microdetail(apron,true)
	for mesh in [ _face.get_node('Față'), wrists[0].get_node('MânăS'), wrists[1].get_node('MânăD') ]:
		_apply_microdetail(mesh,false)

# A small original normal map in local meter coordinates. Roughness stays on
# the glTF material so the skin and cloth remain matte in either renderer.
static func _apply_microdetail(mesh: MeshInstance3D, woven: bool) -> void:
	var mat := mesh.get_active_material(0).duplicate() as StandardMaterial3D
	var tex := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var u := TAU*x/32.0
			var v := TAU*y/32.0
			var a := cos(u*4.0)*cos(v*4.0) if woven else sin(5.0*u+3.0*v)*cos(3.0*u-v)
			var b := cos(v*4.0)*sin(u*4.0) if woven else cos(3.0*v-4.0*u)*sin(2.0*v+u)
			tex.set_pixel(x,y,Color(.5+.13*a,.5+.13*b,1.0,1.0))
	tex.generate_mipmaps(true)
	mat.normal_enabled = true
	mat.normal_scale = .48 if woven else .19
	mat.normal_texture = ImageTexture.create_from_image(tex)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*(38.0 if woven else 23.0)
	mesh.material_override = mat

func eye_position() -> Vector3:
	return head.to_global(Vector3(0,.132,.066))

func _process(dt: float) -> void:
	super._process(dt)
	if _face == null or not is_visible_in_tree() or get_tree().paused:
		return
	var blink := eyelids.get_blend_shape_value(0)
	for i in 2:
		_lids[i].set_blend_shape_value(0,blink)
		_eye_whites[i].visible = blink<.94
		_irises[i].visible = blink<.40
		_irises[i].position = _iris_rest[i]+Vector3(gaze.x*.0018,gaze.y*.0011,0)
		_blinks[i].visible = blink>=.94
	# Lower the familiar welcome into a nod. Breathing and attention come from Folk.
	if near and not listening:
		head.rotation.x += .095*sin(greet*PI)
		arms[1].rotation.x *= .48
		elbows[1].rotation.x = clampf(elbows[1].rotation.x,-.82,-.10)
