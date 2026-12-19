extends RefCounted

const Form = preload('res://form.gd')
const Trim = preload('res://regions/court/encounters/stage.gd')
const Batch = preload('res://regions/copper/world/mesh.gd')
const Current = preload('res://regions/copper/world/current.gdshader')
const HALF := Vector2(6.0, 4.25)
const BRONZE := 'b8734d'
const OXIDE := '397677'
const OAK := '4b3830'

static func build(root: Node3D, key: String) -> void:
	var world := WorldEnvironment.new()
	var am := Environment.new()
	am.background_mode = Environment.BG_COLOR
	am.background_color = Color('283b42' if key != 'convoy' else '444849')
	am.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	am.ambient_light_color = Color('bbd3d4')
	am.ambient_light_energy = .83
	world.environment = am
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-57, -22, 0)
	sun.light_color = Color('ffd0a1')
	sun.light_energy = 1.03
	sun.shadow_enabled = true
	Form.box(root, Vector3(0, -.26, 0), Vector3(12.3, .47, 8.86), '53453f')
	var water := Batch.new()
	water.quad(Vector3(-22,-.16,-18),Vector3(-22,-.16,18),Vector3(22,-.16,18),Vector3(22,-.16,-18),Color.WHITE,Vector3.UP)
	var current := ShaderMaterial.new()
	current.shader=Current
	current.set_shader_parameter('flow',.32 if key=='convoy' else .57)
	water.mount(root,'Channel below the deck',current).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wood := Batch.new()
	var base := Color('786056' if key=='convoy' else ('625d4c' if key=='levee' else '685753'))
	for row in 28:
		var z: float=(row-13.5)*.312
		var seam: float=(row%3)*1.17
		for col in 5:
			var a:=maxf(-6.14, seam+col*3.45-9.60)
			var b:=minf(6.14, seam+(col+1)*3.45-9.60)
			if b-a<.02: continue
			var tint:=base.lerp(Color('9a8063'),.24+.20*sin(float(row*13+col*37)))
			wood.box(Vector3((a+b)*.5,-.035,z),Vector3(b-a-.012,.063,.303),tint)
	wood.mount(root,'Staggered deck boards')
	for side in [-1, 1]:
		var x := float(side)*6.16
		Form.box(root, Vector3(x, .12, 0), Vector3(.28, .28, 8.92), OXIDE)
		Form.box(root, Vector3(0, .13, side*4.44), Vector3(12.55, .28, .25), OAK)
		for index in 5:
			var z := index*2.15-4.3
			Form.box(root, Vector3(x, .38, z), Vector3(.25, .92, .25), OAK)
			Form.box(root, Vector3(x, .77, z), Vector3(.30, .055, .30), BRONZE)
		reeds(root, x+side*.52)
	if key == 'convoy':
		wagon(root, Vector3(-3.55, 0, -5.15))
		wagon(root, Vector3(3.35, 0, -5.15))
	else:
		gates(root, key == 'guardian')
	if key == 'guardian':
		for x in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			Form.box(root, Vector3(x, .009, 0), Vector3(.038, .018, 8.45), OXIDE)

static func reeds(root: Node3D, x: float) -> void:
	for i in 16:
		var z := -5.3 + i*.70
		var b := Vector3(x+sin(i*13.8)*.33, -.09, z)
		var t := b+Vector3(.09*cos(i), .55+.17*sin(i*10.0), .09)
		Form.taper(root, b, t, .025, .012, '7d8054')
		Form.round_part(root, t, Vector3(.058, .19, .053), '9f7953')

static func wagon(root: Node3D, at: Vector3) -> void:
	Form.box(root, at+Vector3.UP*.66, Vector3(2.15, .16, 1.20), OAK)
	for side in [-1, 1]:
		var p := at+Vector3(side*.78, .43, .64)
		var rim := Trim.ring(root, p, .49, OAK)
		rim.rotation.x = PI/2
		Form.round_part(root, p, Vector3(.20, .20, .19), BRONZE)
		for i in 8:
			var spoke := Vector3(cos(TAU*i/8.), sin(TAU*i/8.), 0)*.46
			Form.taper(root, p, p+spoke, .024, .023, OAK)
	for col in 6:
		Form.box(root, at+Vector3(-.69+.27*col, .83, 0), Vector3(.15, .19, 1.19), BRONZE)

static func gates(root: Node3D, closed: bool) -> void:
	for x in [-4.0, 0.0, 4.0]:
		var p := Vector3(x, 0, -4.95)
		for side in [-1, 1]:
			Form.box(root, p+Vector3(side*1.6, .95, 0), Vector3(.43, 2.44, .54), '686360')
		Form.box(root, p+Vector3.UP*2.04, Vector3(3.69, .33, .71), OXIDE)
		Form.box(root, p+Vector3.UP*.67, Vector3(3.0, 1.71 if closed else .43, .27), OAK)
		for i in 7:
			Form.box(root, p+Vector3(-1.35+i*.45, .71, .18), Vector3(.072, 1.60, .12), BRONZE)
		Form.box(root, p+Vector3(0, 1.7, .15), Vector3(3.0, .09, .11), BRONZE)

static func station(root: Node3D, at: Vector3, words: String, key: String) -> Node3D:
	var base := Node3D.new()
	root.add_child(base)
	base.position = at
	var rim := Trim.ring(base, Vector3.UP*.032, .57, '8bd0b5')
	rim.name = 'Rim'
	var handle := Node3D.new()
	handle.name = 'Handle'
	handle.position = Vector3.UP*.42
	base.add_child(handle)
	if key == 'convoy':
		Form.box(base, Vector3.UP*.11, Vector3(.62, .21, .46), OAK)
		for i in 5:
			var link := Trim.ring(handle, Vector3(0, 0, -.36+i*.17), .12, BRONZE)
			link.rotation.x = i%2*PI/2
	else:
		Form.taper(base, Vector3.ZERO, Vector3.UP*.42, .24, .12, OXIDE)
		Trim.ring(handle, Vector3.ZERO, .36, BRONZE)
		for a in [0., PI/3., 2.*PI/3.]:
			var spoke := Vector3(.33, 0, 0).rotated(Vector3.UP, a)
			Form.taper(handle, -spoke, spoke, .025, .025, BRONZE)
	var label := Trim.signpost(base, Vector3.UP*.83, words, 'fff3d4', 21)
	label.name = 'Caption'
	return base

static func station_state(base: Node3D, current: bool, ready: bool, done: bool, work: float) -> void:
	base.get_node('Rim').visible = ready and not done
	base.get_node('Caption').visible = current and not done
	base.get_node('Handle').rotation.y = work*1.45
	base.get_node('Handle').rotation.x = .33 if done else 0.

static func dress(rig: Node3D, role: String) -> void:
	var palette := {'hammer':'873b35','runner':'485e57','shield':'264b50','mother':'372d2b'}
	rig.scarf.material_override.set_shader_parameter('cloth', Color(palette[role]))
	if role == 'mother':
		for child in rig.head.get_children(): child.hide()
		Form.round_part(rig.head, Vector3(.044,.109,0), Vector3(.31,.38,.32), OXIDE)
		for side in [-1, 1]:
			Form.box(rig.head, Vector3(.17,.14,.079*side), Vector3(.056,.026,.076), 'ffdb9c', true)
			Form.taper(rig.head, Vector3(.03,.095,.15*side), Vector3(-.082,.34,.21*side), .071,.029, BRONZE)
			Form.round_part(rig.chest, Vector3(-.01,.45,.28*side), Vector3(.44,.19,.28), OXIDE)
		var collar := Node3D.new()
		collar.name = 'BronzeCollar'
		rig.chest.add_child(collar)
		collar.position = Vector3(.175,.145,0)
		for i in 4:
			Form.box(collar, Vector3(.013,.015+.08*i,0), Vector3(.083,.067,.39-.024*i), BRONZE)
		Form.box(rig.chest, Vector3(.25,.36,.07), Vector3(.035,.18,.13), 'f2ae73').rotation.x = -.14
	elif role == 'shield':
		for i in 3:
			Form.box(rig.chest, Vector3(.16,.18+i*.105,0), Vector3(.16,.087,.38), OXIDE)
		Form.taper(rig.head, Vector3.UP*.21, Vector3.UP*.25, .21,.14, BRONZE)
	elif role == 'runner':
		Form.box(rig.chest, Vector3(.171,.28,0), Vector3(.020,.38,.057), 'cba076').rotation.x = -.6
		preload('res://arsenal.gd').dress(rig, 1)
	else:
		Form.round_part(rig.chest, Vector3(-.05,.43,.28), Vector3(.42,.22,.25), BRONZE)
		hammer(rig)

static func hammer(rig: Node3D) -> void:
	var original := rig.sword.get_node('Sword') as MeshInstance3D
	original.layers = 0
	Form.taper(rig.sword,Vector3.DOWN*.16,Vector3.UP*.66,.034,.027,OAK)
	Form.taper(rig.sword,Vector3.DOWN*.15,Vector3.UP*.10,.044,.036,'5f3b33')
	Form.box(rig.sword,Vector3.UP*.63,Vector3(.32,.147,.122),'665e58')
	Form.box(rig.sword,Vector3(.144,.63,0),Vector3(.037,.155,.143),BRONZE)
	Form.taper(rig.sword,Vector3(-.13,.63,0),Vector3(-.234,.63,0),.071,.035,'665e58')
	# The contact segment follows the visible bronze face.
	rig.root_edge.position = Vector3(.162,.553,0)
	rig.point.position = Vector3(.162,.707,0)
