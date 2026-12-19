extends RefCounted

const Form = preload('res://form.gd')
const HALF := Vector2(5.8, 4.1)
const BRASS := 'd39954'
const WOOD := '553a32'
const STONE := '66616a'
const POSTS := [Vector3(-3.48, 0, -2.35), Vector3(3.48, 0, -2.35)]

static func build(root: Node3D, key: String) -> void:
	var world := WorldEnvironment.new()
	var ambience := Environment.new()
	ambience.background_mode = Environment.BG_COLOR
	ambience.background_color = Color('2e2731')
	ambience.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambience.ambient_light_color = Color('d2c8e1')
	ambience.ambient_light_energy = .66
	world.environment = ambience
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53, -37, 0)
	sun.light_color = Color('ffdeba')
	sun.light_energy = 1.07
	sun.shadow_enabled = true
	root.add_child(sun)
	var sacred := key == 'bell'
	Form.box(root, Vector3(0, -.13, 0), Vector3(15, .26, 12), '48434b')
	for row in 11:
		for col in 13:
			var x := col - 6.0 + .20*(row%2)
			var z := row - 5.0
			var palette := ['6b6063', '716568', '766971', '615861']
			Form.box(root, Vector3(x, -.028, z), Vector3(.982, .06, .975), palette[(col * 13 + row * 7) % palette.size()])
	for side in [-1, 1]:
		Form.box(root, Vector3(side*6.16, .15, 0), Vector3(.30, .30, 8.7), STONE)
		Form.box(root, Vector3(0, .13, side*4.44), Vector3(12.58, .26, .32), STONE)
		var weave := '72413c' if sacred else '82654c'
		Form.box(root, Vector3(side*5.84, .017, 0), Vector3(.13, .021, 8.35), weave)
		Form.box(root, Vector3(0, .017, side*4.14), Vector3(11.57, .021, .13), weave)
		accent(root, Vector3(side*5.28, 0, -4.5), not sacred)
	for section in 13:
		var x := section - 6.0
		Form.box(root, Vector3(x, 1.27, -4.72), Vector3(.98, 2.54, .38), '58535e')
		Form.box(root, Vector3(x, 2.63, -4.72), Vector3(.98, .21, .53), '817477')
		if section%2 == 0:
			Form.box(root, Vector3(x, 2.92, -4.72), Vector3(.52, .48, .43), STONE)
	if sacred:
		# A timber bell frame and shuttered wall keep the silhouette above the strike lane.
		for x in [-4.7,-2.36,2.36,4.7]:
			Form.box(root,Vector3(x,1.56,-4.40),Vector3(.32,3.12,.36),'3c2c2d')
			Form.taper(root,Vector3(x,2.2,-4.38),Vector3(x+signf(x)*.94,3.14,-4.38),.095,.095,'543b32')
		Form.box(root,Vector3(0,3.15,-4.42),Vector3(12.1,.23,.48),'483035')
		for side in [-1,1]:
			brazier(root,Vector3(side*3.65,0,-4.32))
		bell(root, Vector3(0, 0, -4.67))
		for at in POSTS:
			Form.taper(root, at+Vector3.UP*.021, Vector3(0,.021,-3.3), .034, .034, 'a77849')
	else:
		gate(root, Vector3(0, 0, -4.5), key)
		if key == 'ledger': brazier(root, Vector3(3.35,0,-4.42))

static func brazier(root: Node3D, at: Vector3) -> void:
	Form.taper(root, at+Vector3.UP*.09, at+Vector3.UP*.47, .24, .19, '352b32')
	Form.taper(root, at+Vector3.UP*.47, at+Vector3.UP*.66, .18, .38, '625057')
	Form.taper(root, at+Vector3.UP*.64, at+Vector3.UP*.69, .39, .38, 'b99068')
	for i in 5:
		var ember := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/5.0)*.20
		Form.round_part(root, at+ember+Vector3.UP*.71, Vector3(.23,.095,.15), 'e99560', true)
	Form.taper(root, at+Vector3(.04,.67,0), at+Vector3(-.055,.94,.045), .12, .016, 'ffc891', true)

static func accent(root: Node3D, at: Vector3, banner: bool) -> void:
	Form.box(root, at+Vector3.UP*1.35, Vector3(.32, 2.70, .44), WOOD)
	Form.box(root, at+Vector3.UP*1.87, Vector3(.46, .10, .51), BRASS)
	var lamp := Form.round_part(root, at+Vector3(.0, 2.16, .28), Vector3(.22, .40, .20), 'ffbd76', true)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if banner:
		Form.box(root, at+Vector3(.38, 1.71, .18), Vector3(.62, .83, .06), '7b3337')
		var emblem := Form.box(root, at+Vector3(.38, 1.76, .23), Vector3(.19, .19, .024), BRASS)
		emblem.rotation.z = PI/4

static func gate(root: Node3D, at: Vector3, key: String) -> void:
	for col in 11:
		var x := (col-5.0)*.20
		Form.box(root, at+Vector3(x, 1.05, 0), Vector3(.19, 2.07, .19), '4f3935' if col%2 else WOOD)
	for y in [.45, 1.54]:
		Form.box(root, at+Vector3(0, y, .13), Vector3(2.24, .12, .09), '85716a')
	for x in [-1.22, 1.22]:
		Form.box(root, at+Vector3(x, 1.21, .05), Vector3(.19, 2.42, .34), 'a18b83')
	Form.box(root, at+Vector3(0, 2.22, .06), Vector3(2.54, .24, .31), 'a18b83')
	signpost(root, at+Vector3(0, 2.50, .20), 'POARTA DE SUB ZID' if key == 'postern' else 'ODAIA COPIȘTILOR', 'e1c9a8', 24)

static func bell(root: Node3D, at: Vector3) -> void:
	Form.box(root, at+Vector3(0, 2.54, .25), Vector3(2.58, .27, .61), WOOD)
	for x in [-1.22, 1.22]:
		Form.box(root, at+Vector3(x, 1.3, .24), Vector3(.28, 2.60, .51), WOOD)
	Form.taper(root, at+Vector3(0, .98, .36), at+Vector3(0, 1.31, .36), .76, .53, BRASS)
	Form.taper(root, at+Vector3(0, 1.31, .36), at+Vector3(0, 2.12, .36), .53, .32, '9c7348')
	Form.taper(root, at+Vector3(0, .92, .36), at+Vector3(0, 1.02, .36), .76, .76, 'bd995f')
	signpost(root, at+Vector3(0, 2.90, .15), 'CLOPOTUL MORȚII', 'f3d09a', 26)

static func signpost(root: Node3D, at: Vector3, words: String, ink: String, font_size: int, tell := false) -> Label3D:
	var label := preload('res://regions/court/encounters/caption.gd').new()
	label.position = at
	label.world_em = font_size*.006
	label.tell = tell
	label.font_size = 32
	label.pixel_size = label.world_em/label.font_size
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(ink)
	label.text = words
	root.add_child(label)
	return label

static func ring(root: Node3D, at: Vector3, radius: float, ink: String) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = radius-.046
	mesh.rings = 20
	mesh.ring_segments = 5
	return Form.mesh(root, mesh, at, ink, true)

static func marker(root: Node3D, at: Vector3, name_text: String, key: String) -> Node3D:
	var base := Node3D.new()
	root.add_child(base)
	base.position = at
	ring(base, Vector3.UP*.036, .58, 'e2b875' if key == 'bell' else '8ee3cf')
	if key == 'bell':
		Form.box(base, Vector3.UP*.44, Vector3(.18, .88, .18), BRASS)
		Form.box(base, Vector3.UP*.85, Vector3(.43, .23, .24), 'cca977')
	elif key == 'ledger':
		Form.box(base, Vector3.UP*.26, Vector3(.59, .52, .43), WOOD)
		Form.box(base, Vector3.UP*.55, Vector3(.49, .08, .35), 'eccb9c')
	else:
		Form.taper(base, Vector3.UP*.03, Vector3.UP*.60, .23, .11, WOOD)
		Form.round_part(base, Vector3.UP*.58, Vector3(.25, .16, .18), BRASS)
	signpost(base, Vector3.UP*1.10, name_text, 'fff3d4', 21)
	return base

static func dress_watch(rig: Node3D, role: String) -> void:
	var mask := '654532' if role == 'bell' else '717376'
	rig.scarf.material_override.set_shader_parameter('cloth', Color('342532' if role == 'bell' else ('542c38' if role == 'warden' else '355b67')))
	for child in rig.head.get_children(): child.hide()
	Form.round_part(rig.head, Vector3(.03, .088, 0), Vector3(.32, .36, .34), mask)
	Form.taper(rig.head, Vector3.UP*.13, Vector3.UP*.31, .192, .10, 'a1744f' if role == 'bell' else 'a7a5a1')
	Form.box(rig.head, Vector3(.159, .104, 0), Vector3(.076, .052, .225), 'efad69' if role == 'bell' else '2b252b', role == 'bell')
	Form.box(rig.head, Vector3(.195, .059, 0), Vector3(.078, .166, .046), mask)
	for side in [-1, 1]:
		Form.round_part(rig.chest, Vector3(-.06, .41, .306*side), Vector3(.39, .20, .28), mask)
		Form.box(rig.chest, Vector3(.188, .285, .108*side), Vector3(.08, .26, .068), 'c79668' if role == 'bell' else 'afb5ad')
