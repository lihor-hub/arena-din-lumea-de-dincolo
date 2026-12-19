extends RefCounted

const Form = preload('res://form.gd')
const Trim = preload('res://regions/court/encounters/stage.gd')
const Batch = preload('res://regions/copper/world/mesh.gd')
const Arsenal = preload('res://arsenal.gd')
const IRON := '526470'
const WOOD := '473838'
const BRASS := 'ba895b'

static func build(root: Node3D, key: String) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color('252a3d')
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('b8c5e1')
	env.ambient_light_energy = .84
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-56,-36,0)
	sun.light_energy = 1.15
	sun.light_color = Color('f0d7b4')
	sun.shadow_enabled = true
	var work := Batch.new()
	var ledger := key == 'ledger'
	var sluice := key == 'sluice'
	work.box(Vector3(0,-.23,0),Vector3(12.42,.39,8.94),Color('3a3845'))
	var rows := 16 if sluice else 10
	var cols := 3 if sluice else 8
	for z in rows:
		for x in cols:
			var width := 12.36/cols
			var depth := 8.88/rows
			var at := Vector3((x+.5)*width-6.18,-.045,(z+.5)*depth-4.44)
			var color := Color('7f736d' if ledger else ('725c56' if sluice else '626b7e'))
			color = color.lerp(Color('322d42'),.15+.13*sin(z*17.8+x*13.9))
			work.box(at, Vector3(width-.026,.086,depth-.025), color)
	for side in [-1,1]:
		var edge: float = side*6.23
		for i in 6:
			var z := i*1.72-4.3
			work.box(Vector3(edge,.20,z),Vector3(.34,.59,.37),Color(IRON))
			work.box(Vector3(edge,.50,z),Vector3(.43,.11,.44),Color(BRASS))
		work.box(Vector3(edge,.23,0),Vector3(.16,.18,8.65),Color(WOOD))
		if ledger:
			_door(work, side*3.48)
		elif sluice:
			_sluice(work, side*3.85)
		else:
			_belfry(work, side)
	if not ledger and not sluice:
		for radius in [1.71,3.33]:
			# Narrow cold joints mark the ring's limits before the warning lights.
			for i in 72:
				var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP,TAU*i/72.)*radius
				var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/72.)*radius
				work.beam(a,b,.026,Color('a4aac0'))
	work.mount(root,'Podea, hotare și zidărie')
	if key == 'zmeu':
		var bell := Batch.new()
		var profile := [Vector2(2.28,.79),Vector2(2.37,.79),Vector2(2.59,.66),
			Vector2(2.91,.54),Vector2(3.19,.47),Vector2(3.34,.31),Vector2(3.44,.15)]
		for i in range(profile.size()-1):
			var low: Vector2 = profile[i]
			var high: Vector2 = profile[i+1]
			var color := Color('cf9765' if i == 0 else '996b53')
			bell.taper(Vector3(0,low.x,-5.22),Vector3(0,high.x,-5.22),low.y,high.y,24,color,false)
		bell.beam(Vector3(0,2.1,-5.22),Vector3(0,3.64,-5.22),.11,Color('5a453d'))
		bell.box(Vector3(0,3.56,-5.22),Vector3(.32,.23,.27),Color(IRON))
		bell.mount(root,'Clopotul oprit în cădere')

static func _door(work: Batch, x: float) -> void:
	for offset in [-1.22,1.22]:
		work.box(Vector3(x+offset,1.2,-4.88),Vector3(.38,2.5,.55),Color('686573'))
		work.beam(Vector3(x+offset,2.35,-4.92),Vector3(x,3.08,-4.92),.28,Color(WOOD))
	for i in 7:
		var step := Vector3(x+(i-3)*.295,1.12,-4.99)
		work.box(step,Vector3(.286,2.24,.19),Color('574547').lerp(Color('817269'),float(i%3)*.15))
	work.box(Vector3(x-1.11,1.23,-4.57),Vector3(.20,.36,.19),Color('ad6850'))

static func _sluice(work: Batch, x: float) -> void:
	for offset in [-1.03,1.03]:
		work.box(Vector3(x+offset,1.38,-4.90),Vector3(.26,2.72,.44),Color(WOOD))
	work.box(Vector3(x,2.6,-4.90),Vector3(2.40,.34,.55),Color(WOOD))
	for i in 8:
		work.box(Vector3(x+(i-3.5)*.23,.86,-4.84),Vector3(.19,1.72,.18),Color(IRON))
	work.box(Vector3(x,1.36,-4.71),Vector3(1.86,.13,.14),Color(BRASS))

static func _belfry(work: Batch, side: int) -> void:
	var x := side*2.08
	work.box(Vector3(x,1.68,-5.23),Vector3(.37,3.38,.49),Color(WOOD))
	work.beam(Vector3(x,2.8,-5.23),Vector3(0,3.86,-5.23),.28,Color(WOOD))
	work.beam(Vector3(x,2.24,-5.18),Vector3(x*.59,.37,-4.57),.048,Color('ac916f'))
	work.box(Vector3(x*.59,.26,-4.6),Vector3(.32,.54,.42),Color(IRON))

static func station(root: Node3D, at: Vector3, words: String, kind: String, index: int) -> Node3D:
	var base := Node3D.new()
	root.add_child(base)
	base.position = at
	var rim := Trim.ring(base,Vector3.UP*.026,.57,'f4cf97')
	rim.name = 'Rim'
	var caption := Trim.signpost(base,Vector3.UP*.63,words,'fff3d4',22)
	caption.name = 'Caption'
	var fixture := Node3D.new()
	base.add_child(fixture)
	fixture.name = 'Fixture'
	if kind == 'ledger' and index < 2:
		Form.box(fixture,Vector3.UP*.13,Vector3(.59,.24,.42),WOOD)
		for p in 3:
			Form.box(fixture,Vector3(.02*p,.26+p*.016,0),Vector3(.42,.019,.31),'e3c697').rotation.y = .10*p
		Form.box(fixture,Vector3(.041,.312,0),Vector3(.039,.02,.31),'6c3a47')
	elif kind == 'sluice' and index < 2:
		Form.box(fixture,Vector3.UP*.03,Vector3(.57,.059,.45),WOOD)
		Form.taper(fixture,Vector3.UP*.04,Vector3.UP*.35,.063,.078,BRASS)
		Trim.ring(fixture,Vector3.UP*.34,.13,IRON)
	else:
		Form.box(fixture,Vector3.UP*.08,Vector3(.58,.14,.53),WOOD)
		Form.taper(fixture,Vector3.UP*.13,Vector3.UP*.27,.21,.17,IRON)
		Form.taper(fixture,Vector3.UP*.28,Vector3(.26,.39,0),.035,.035,BRASS)
		Form.round_part(fixture,Vector3(.26,.39,0),Vector3(.18,.15,.17),WOOD)
	return base

static func station_state(base: Node3D, ready: bool, done: bool) -> void:
	base.get_node('Caption').visible = ready and not done
	base.get_node('Rim').visible = ready and not done
	base.get_node('Fixture').rotation.z = -.37 if done else 0.

static func dress(rig: Node3D, role: String) -> void:
	var colors := {'shield':'495b6b','runner':'863c47','warden':'3d7066','old':'493841'}
	var arm := {'shield':4,'runner':1,'warden':2,'old':3}
	rig.scarf.material_override.set_shader_parameter('cloth', Color(colors[role]))
	Arsenal.dress(rig,arm[role])
	if role == 'runner':
		Form.box(rig.chest,Vector3(.18,.28,0),Vector3(.022,.32,.053),BRASS).rotation.x = .55
	else:
		for i in 3:
			Form.box(rig.chest,Vector3(.174,.20+i*.09,0),Vector3(.086,.069,.31),IRON if i%2 else BRASS)
