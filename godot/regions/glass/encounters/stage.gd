extends RefCounted

const Form = preload('res://form.gd')
const Trim = preload('res://regions/court/encounters/stage.gd')
const Batch = preload('res://regions/copper/world/mesh.gd')
const CopperStage = preload('res://regions/copper/encounters/stage.gd')
const HALF := CopperStage.HALF
const BRONZE := 'b89457'
const PIN_HEIGHT := 1.80
const PIN_PANEL := .50
const PIN_HALF := .39

static func build(root: Node3D, key: String) -> void:
	var underground := key == 'mine'
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color('1b222d' if underground else '8ba2b1')
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color('b8d2e8')
	environment.ambient_light_energy = .83
	environment.fog_enabled = true
	environment.fog_light_color = environment.background_color
	environment.fog_density = .036 if underground else .023
	world.environment = environment
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-64, 21, 0)
	sun.light_color = Color('ffe2b6' if underground else 'e9f2ff')
	sun.light_energy = 1.10
	sun.shadow_enabled = not OS.has_feature('web')
	var base := Color('51545b' if underground else '5d788a')
	Form.box(root, Vector3(0, -.54, 0), Vector3(12.45, 1.01, 8.90), base.darkened(.40).to_html(false))
	var stone := Batch.new()
	var wood := Batch.new()
	for row in 11:
		for col in 12:
			var at := Vector3((col-5.5)*1.025, -.041, (row-5)*.795)
			var tint := base.lerp(Color('a6b0bd'), .17+.14*sin(row*12.7+col*8.6))
			stone.box(at, Vector3(1.015, .068, .785), tint)
	for side in [-1, 1]:
		var x: float = 6.14*side
		stone.box(Vector3(x, .12, 0), Vector3(.20, .28, 8.7), Color('424757'))
		for row in 6:
			var z := row*1.68-4.20
			stone.box(Vector3(x, .29, z), Vector3(.27, .61, .29), Color('424757'))
	stone.box(Vector3(0, .13, -4.37), Vector3(12.4, .30, .24), Color('424757'))
	stone.box(Vector3(0, .09, 4.37), Vector3(12.4, .21, .24), Color('424757'))
	if underground:
		for z in [-2.5, .15, 2.85]:
			wood.box(Vector3(0, .025, z), Vector3(10.98, .052, .20), Color('46392c'))
		for x in [-.48, .48]:
			stone.box(Vector3(x, .033, 0), Vector3(.07, .063, 8.55), Color('a3a29b'))
		for x in [-4.3, 0., 4.3]:
			wood.box(Vector3(x, 1.43, -4.68), Vector3(.39, 3.21, .45), Color('574939'))
			stone.box(Vector3(x, .07, -4.7), Vector3(.7, .14, .78), Color('424757'))
		wood.box(Vector3(0, 2.74, -4.72), Vector3(12.4, .53, .59), Color('725b43'))
		stone.box(Vector3(0, 1.2, -6.55), Vector3(19, 7.5, 2.3), Color('252b31'))
		wood.mount(root, 'Grinzile și traversele')
	else:
		for i in 12:
			var x := -34.+i*5.8
			var height := 4.4+3.0*cos(i*32.1)
			Form.taper(root, Vector3(x, -6.6, -23.8+3.6*sin(i*2.7)),
				Vector3(x+1.6, height, -23.8+3.6*sin(i*2.7)), 4.5, .12, '697d92')
			for side in [-1, 1]:
				var foot := Vector3(7.7*side, -4.4, -8.0+i*1.15)
				Form.taper(root, foot, foot+Vector3(.34*side, 4.9+1.7*sin(i*7.9), -.27), .68, .055, '718fa4')
		if key == 'guardian':
			for i in 7:
				var tall := 1.85+1.1*cos(float(i-3)*.65)
				var x := (i-3)*1.73
				stone.box(Vector3(x, tall*.5-.16, -5.13), Vector3(.86, tall, .62), Color('485566'))
			Form.box(root, Vector3(0, 1.18, -4.87), Vector3(1.28, 2.58, .20), '292e41')
			Form.box(root, Vector3(0, 2.48, -4.86), Vector3(1.81, .21, .25), '848d97')
	stone.mount(root, 'Lespezile')

static func station(root: Node3D, at: Vector3, words: String, kind: String, index: int) -> Node3D:
	var base := Node3D.new()
	root.add_child(base)
	base.position = at
	var rim := Trim.ring(base, Vector3.UP*.072, .61, 'e2c787')
	rim.name = 'Rim'
	var handle := Node3D.new()
	handle.name = 'Handle'
	base.add_child(handle)
	match kind:
		'pass':
			Form.box(base, Vector3.UP*.11, Vector3(.55, .22, .58), '4c4a4b')
			var rope := Trim.ring(handle, Vector3.UP*.25, .21, 'd9b588' if index == 0 else BRONZE)
			rope.rotation.x = PI/2. if index else 0.
			if index == 0:
				var shelf := Vector3(-.72, -.12, -.46)
				Form.box(base, shelf, Vector3(.94, .72, 1.1), '485b6c')
				Form.round_part(base, shelf+Vector3.UP*.47, Vector3(.45, .55, .43), '907350')
				Form.round_part(base, shelf+Vector3.UP*.82, Vector3(.24, .26, .23), 'c2a08a')
				Form.taper(base, shelf+Vector3(.14,.55,.13), shelf+Vector3(.66,.38,.35), .093, .057, '907350')
		'mine':
			Form.box(base, Vector3.UP*.15, Vector3(.54, .30, .68), '4d463d')
			Form.taper(base, Vector3.UP*.24, Vector3.UP*PIN_HEIGHT, .068, .077, '685b51')
			if index == 0:
				Form.box(handle, Vector3.UP*PIN_HEIGHT, Vector3(PIN_HALF*2., PIN_PANEL, .14), BRONZE, true)
			else:
				Form.taper(handle, Vector3(0, .37, 0), Vector3(.35, .76, .13), .047, .057, BRONZE)
		'guardian':
			Form.box(base, Vector3.UP*.12, Vector3(.64, .24, .57), '4e5057')
			var face := Form.box(handle, Vector3.UP*.72, Vector3(.75, 1.02, .10), '84b8c5')
			face.name = 'Glass'
			for side in [-1, 1]:
				Form.box(handle, Vector3(side*.40, .72, 0), Vector3(.078, 1.18, .16), BRONZE)
				Form.box(handle, Vector3(0, .72+side*.54, 0), Vector3(.85, .075, .16), BRONZE)
			Form.box(handle, Vector3(-.17, .85, .07), Vector3(.071, .74, .019), 'c4e7e7').rotation.z = -.35
			handle.rotation.y = (-.56 if index == 0 else .60) + (PI if index == 2 else 0.)
	var label := Trim.signpost(base, Vector3.UP*1.26, words, 'fff3d4', 21)
	label.name = 'Caption'
	return base

static func dress(rig: Node3D, role: String) -> void:
	if role != 'keeper':
		CopperStage.dress(rig, role)
	# Put the mineral fractures on articulated bones so they move with the hit silhouette.
	var ink := {'shield':'536d83', 'runner':'587369', 'hammer':'4d5663', 'keeper':'1f4758'}
	rig.scarf.material_override.set_shader_parameter('cloth', Color(ink[role]))
	for child in rig.head.get_children(): child.hide()
	Form.round_part(rig.head, Vector3(.05,.13,0), Vector3(.31,.36,.29), '6c8c9e')
	var eyes := Node3D.new()
	eyes.name = 'GlassEyes'
	rig.head.add_child(eyes)
	for side in [-1, 1]:
		Form.taper(rig.head, Vector3(.033,.15,side*.11), Vector3(.09,.29,side*.075), .072, .017, 'aacbd9')
		Form.box(eyes, Vector3(.168,.15,side*.071), Vector3(.039,.023,.058), 'def6f3', true)
		Form.box(rig.chest, Vector3(.16,.29,side*.102), Vector3(.050,.29,.097), '9bb6bd').rotation.x = side*.34
	if role == 'keeper':
		for side in [-1, 1]:
			Form.taper(rig.chest, Vector3(-.065,.36,side*.29), Vector3(.01,.56,side*.33), .108, .047, '88aebb')
