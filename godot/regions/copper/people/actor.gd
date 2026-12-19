extends "res://folk.gd"

const Tailor = preload('res://tailor.gd')
const Profiles = preload('res://regions/copper/people/profiles.gd')
const MODELS := {
	'tally': preload('res://regions/copper/people/models/tally.glb'),
	'tongs': preload('res://regions/copper/people/models/tongs.glb'),
	'gauge': preload('res://regions/copper/people/models/gauge.glb'),
	'hook': preload('res://regions/copper/people/models/hook.glb'),
	'shuttle': preload('res://regions/copper/people/models/shuttle.glb'),
	'cup': preload('res://regions/copper/people/models/cup.glb'),
	'papers': preload('res://regions/copper/people/models/papers.glb'),
	'coin': preload('res://regions/copper/people/models/coin.glb'),
}
const PALM := Vector3(0,-.076,.042)
const TOUCH_POINTS := {
	'tally': Vector3(-.157,-.012,.025),
	'gauge': Vector3(-.151,-.016,.057),
	'shuttle': Vector3(-.163,0,.026),
	'papers': Vector3(-.140,.022,.031),
}

var profile: Dictionary
var station_yaw := 0.0
var tool: String
var grip: Node3D
var touch: Marker3D
var work_weight := 0.0
var touch_weight := 0.0
var _stance := .93

func dress(speaker: String, data: Dictionary) -> void:
	profile = Profiles.ALL.get(speaker,Profiles.WITNESSES.get(speaker))
	var base: String = profile.base
	var returning := speaker in [Profiles.PETRU,'Ilinca','Costea']
	id = base if returning else 'copper/' + speaker
	look = LOOKS[base].merged(profile.look, true)
	tool = profile.tool
	look.prop = tool
	# Ilinca's donated copies use the same travelling clothes as at the Târg.
	if speaker == 'Ilinca' and data.get('bells', {}).get('events', {}).get('court.watch', -1) == 1:
		look.cloak = '624754'
	if speaker == Profiles.RADA:
		look.erase('fur')
	_stance = .88 if speaker in [Profiles.RADA,Profiles.OANA] else .93
	elder = clampf((float(look.get('stoop',0))-.05)/.12,0,1)
	var bulk: float = look.get('bulk',1.0)
	body.scale = Vector3.ONE * (float(look.height) / 1.8)
	station_yaw = profile.yaw
	rotation.y = station_yaw
	clock = profile.phase
	sway_seed = clock * .89
	add_child(body)
	body.add_child(hips)
	hips.position.y = _stance_height()
	_legs(bulk,false)
	hips.add_child(torso)
	_torso(bulk,false)
	torso.add_child(head)
	head.position.y = .62
	head.scale = profile.face
	_head(false,base)
	_arms(bulk,false)
	_prop()
	var shade := _part(body,'disc',Vector3(0,.012,0),Vector3(.62*bulk,.01,.5),'000000',true)
	shade.material_override = _shadow_material()
	Tailor.fit(self)
	_details(speaker)

func _stance_height() -> float:
	return _stance

func _prop() -> void:
	if tool == 'bow':
		super._prop()
		return
	grip = Node3D.new()
	grip.name = 'Grip'
	wrists[1].add_child(grip)
	grip.position = PALM
	grip.add_child(prop)
	prop.name = 'Tool'
	if MODELS.has(tool): prop.add_child(MODELS[tool].instantiate())
	if TOUCH_POINTS.has(tool):
		touch = Marker3D.new()
		touch.name = 'SecondHandContact'
		prop.add_child(touch)
		touch.position = TOUCH_POINTS[tool]

func _details(speaker: String) -> void:
	match speaker:
		Profiles.SERBAN:
			# Bib with two shoulder straps, riveted. Heat bleaches the fold.
			for side in [-1,1]:
				_rod(torso,Vector3(side*.081,.43,.175),Vector3(side*.135,.547,.115),.027,'4d352c')
				_part(torso,'ball',Vector3(side*.098,.425,.181),Vector3(.023,.024,.011),'bb8b55')
			_part(torso,'box',Vector3(0,.278,.154),Vector3(.26,.26,.038),'4d382f')
			for i in 4:
				_rod(torso,Vector3(-.115+i*.017,.173,.176),Vector3(-.109+i*.017,.190,.174),.004,'aa8664')
			_rod(head,Vector3(.077,.134,.098),Vector3(.098,.100,.092),.004,'ba8269')
		Profiles.LINA:
			# The gate pins abrade this side of her jacket. She marks the patch up the warp.
			_part(torso,'box',Vector3(-.112,.314,.144),Vector3(.080,.118,.020),'798077',false,Vector3(0,0,-.17))
			for i in 4:
				_rod(torso,Vector3(-.144,.285+i*.018,.155),Vector3(-.126,.286+i*.018,.159),.004,'b4a88a')
			_part(head,'ball',Vector3(.086,.090,.094),Vector3(.007,.007,.004),'865538')
		Profiles.RADA:
			# Copper shavings stain the fingertips and the tiny ear loop has a missing mate.
			_part(head,'ball',Vector3(-.123,.059,.019),Vector3(.023,.030,.018),'b58258')
			_part(torso,'box',Vector3(.097,.154,.122),Vector3(.085,.108,.028),'665749',false,Vector3(0,0,.21))
		Profiles.SANDU:
			# A sewn wrap on the rope arm and the convoy's leather warrant under the sash.
			_part(torso,'box',Vector3(.113,.104,.131),Vector3(.077,.147,.024),'805745',false,Vector3(0,0,.16))
			for i in 3:
				_rod(elbows[1],Vector3(-.038,-.16-.024*i,.058),Vector3(.035,-.171-.024*i,.053),.009,'a49980')
		Profiles.TUDORA:
			# A reed ring doubles as a brooch. Its split end is visible at the clasp.
			_rosette(torso,Vector3(-.12,.474,.155),'ccab66','537064',1.07)
			_part(head,'ball',Vector3(.085,.065,.104),Vector3(.009,.007,.004),'754b3a')
		Profiles.OANA:
			for i in 3:
				_rosette(torso,Vector3(-.11+i*.079,.43+.025*i,.146),'84978e','c6b5a0',.47)
		'Ilinca':
			_diamond(torso,Vector3(.102,.479,.156),.025,'a6b0a1')

func react(is_near: bool) -> void:
	if near and not is_near and not speaking: rotation.y = station_yaw
	near = is_near

func _process(dt: float) -> void:
	if not is_visible_in_tree() or arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth,1.0 if near else 0.0,dt*2.7)
	var stress := _face_motion(dt)
	var beat := fposmod(clock,profile.period)
	var lift := smoothstep(.2,1.05,beat)*(1.0-smoothstep(3.55,4.4,beat))
	var hold := smoothstep(1.05,1.40,beat)*(1.0-smoothstep(2.85,3.55,beat))
	work_weight = lift*(1.0-voice)*(1.0-warmth*.86)
	var work := work_weight
	var tap := hold*work
	var breath := sin(clock*2.03)
	hips.position.y = _stance_height()
	torso.position.y = .004*breath
	torso.rotation = Vector3(.025*work,0,.012*breath)
	head.rotation = Vector3(.23*work-.046*voice*stress,
		.24*sin(clock*.63)*(1.0-work)*(1.0-warmth)*(1.0-voice),.055*voice*sin(phrase_clock*2.5))
	if tail: tail.rotation.x = .085 + .031*sin(clock*1.41)

	var left := Vector3(-.15-.54*voice*stress,0,-.14-.075*voice)
	var right := Vector3(-.31-.53*work,0,.18)
	var curl := -.29-.62*voice*stress
	var clasp := -.72-.39*work
	var angle := Vector3.ZERO
	match tool:
		'tally':
			right.z -= .35*work
			angle = Vector3(-.72,.20*tap,-.32)
			head.rotation.z -= .15*tap
		'tongs':
			# Sight along the jaws; turn the second face into the light after a beat.
			right.x += .27*work
			right.z += .14*work
			clasp -= .16*tap
			angle = Vector3(.65*work,.40*tap,.51*tap)
			head.rotation.y += .20*work
		'gauge':
			right.z -= .28*work
			angle = Vector3(-.43,-.14,.20*sin(beat*5.2)*tap)
			head.rotation.x += .13*tap
		'hook':
			# Haul a short imaginary length of rope; then check the old hook's bend.
			var pull := smoothstep(1.4,2.7,beat)*work
			right.x += .49*pull
			clasp -= .56*pull
			left.x -= .55*work
			curl -= .59*tap
			angle = Vector3(.21,-.23*tap,.27*work)
		'shuttle':
			right.z -= .40*work
			angle = Vector3(-.36,.27*sin(beat*5.25)*tap,-.26)
			head.rotation.z += .11*work
		'cup':
			right.x -= .22*tap
			right.z += .17*work
			head.rotation.y -= .35*work
			head.rotation.x -= .28*work
		'papers':
			right.x -= .13
			right.z -= .32*work
			angle = Vector3(-.58,.11*tap,-.16)
			head.rotation.x += .08*tap
		'coin':
			clasp -= .39*tap
			angle = Vector3(-.55*work,.33*tap,.22*sin(beat*8.0)*tap)
			head.rotation.z += .096*work
		'bow':
			right = Vector3(-.23-.13*work,0,.19)
			clasp = -.43-.16*work
			left.x -= .72*tap
			curl -= .75*tap
			angle = Vector3(-right.x-clasp,0,-.16)
			head.rotation.y += .34*work

	_posture(left,right)
	arms[0].rotation = left
	arms[1].rotation = right
	elbows[0].rotation.x = curl
	elbows[1].rotation.x = clasp
	_joints(0)
	prop.rotation = angle
	if tool == 'cup':
		# The opening stays level while she looks to see who needs it.
		prop.global_basis = Basis(Vector3.UP,rotation.y)*body.scale.x
	touch_weight = smoothstep(.04,.90,tap)
	if touch and touch_weight > 0.0: _touch_tool(touch_weight)
	for i in brows.size():
		brows[i].rotation.z += (i*2-1)*(float(profile.mood)*.27+.18*work)
		pupils[i].position.y -= .003*tap

func _touch_tool(amount: float) -> void:
	# Solve the free arm in torso space. Keep the elbow pointing out and down,
	# blend in wrist space, and leave the right hand's rigid grip unchanged.
	var wrist := wrists[0]
	var orientation := Basis(Quaternion(Vector3.DOWN,Vector3(.87,-.44,.22).normalized()))
	var palm_point := torso.to_local(touch.global_position)
	var wrist_point := torso.to_local(wrist.global_position).lerp(palm_point - orientation*PALM,amount)
	_reach_hand(0,wrist_point,orientation,Vector3(-.5,-1,-.38))
