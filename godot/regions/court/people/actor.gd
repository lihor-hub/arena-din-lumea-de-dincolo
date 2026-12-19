extends "res://folk.gd"

const Tailor = preload("res://tailor.gd")
const PROPS := {
	'seal':preload("res://regions/court/people/models/seal.glb"),
	'coin':preload("res://regions/court/people/models/coin.glb"),
	'folio':preload("res://regions/court/people/models/folio.glb"),
	'keys':preload("res://regions/court/people/models/keys.glb"),
	'tablet':preload("res://regions/court/people/models/tablet.glb"),
	'dressings':preload("res://regions/court/people/models/dressings.glb"),
	'loaves':preload("res://regions/court/people/models/loaves.glb"),
	'awl':preload("res://regions/court/people/models/awl.glb"),
	'tally':preload("res://regions/court/people/models/tally.glb"),
	'spindle':preload("res://regions/court/people/models/spindle.glb"),
}

var profile: Dictionary
var station_yaw := 0.0
var routine_strength := 1.0
var in_custody := false
var grip_anchor: Node3D
var authored_prop: Node3D

func dress(person_key: String, costume: Dictionary, state: Dictionary) -> void:
	profile = costume
	# Keep the established proportions of returning characters.
	var returning := person_key in ['Voievodul Mircea','Costea','Ilinca','Străjerul Dinu']
	var role: String = profile.base
	id = role if returning else 'court/' + person_key
	look = LOOKS[role].merged(profile.look, true)
	if person_key == 'Costea':
		in_custody = state.get('decisions',{}).get('15',0)==0
		if in_custody:
			look.trim = '756962'
			look.cloak = '5e5654'
		else:
			look.hat = 'none'
			look.shirt = 'a59882'
			look.vest = '575350'
	if person_key == 'Ilinca' and state.get('bells',{}).get('events',{}).get('court.watch',-1)==1:
		look.cloak = '624754'

	elder = clampf((float(look.get('stoop',0))-.05)/.12,0,1)
	var bulk: float = look.get('bulk',1.0)
	var unit := float(look.height)/1.8
	body.scale = Vector3.ONE*unit
	station_yaw = profile.yaw
	rotation.y = station_yaw
	clock = float(profile.beat[1])
	sway_seed = clock*.8
	add_child(body)
	body.add_child(hips)
	hips.position.y = _stance_height()
	_legs(bulk,false)
	hips.add_child(torso)
	_torso(bulk,false)
	torso.add_child(head)
	head.position.y = .62
	head.scale = profile.face
	_head(false,profile.get("sculpt",role))
	_arms(bulk,false)
	_prop()
	var shade := _part(body,'disc',Vector3(0,.012,0),Vector3(.62*bulk,.01,.5),'000000',true)
	shade.material_override = _shadow_material()
	Tailor.fit(self)
	_details(person_key)

func _prop() -> void:
	grip_anchor = Node3D.new()
	grip_anchor.name = 'GripAnchor'
	wrists[1].add_child(grip_anchor)
	grip_anchor.position = Vector3(0,-.076,.038)
	grip_anchor.add_child(prop)
	prop.name = 'HandheldTool'
	var scene: PackedScene = PROPS[look.prop]
	authored_prop = scene.instantiate()
	prop.add_child(authored_prop)

func _details(person_key: String) -> void:
	match person_key:
		'Voievodul Mircea':
			var badge := Vector3(-.105,.439,.158)
			_diamond(torso,badge,.080,'b38a4d')
			_part(torso,'box',badge+Vector3(0,0,.009),Vector3(.026,.029,.012),'522d34')
			for side in [-1,1]:
				_part(torso,'box',badge+Vector3(side*.014,.010,.012),Vector3(.009,.027,.014),'e1ba76')
		'Iovan':
			for child in head.get_children(): child.hide()
			_part(head,'ball',Vector3(0,.15,.02),Vector3(.34,.36,.33),'654532')
			_part(head,'box',Vector3(0,.17,.176),Vector3(.218,.035,.038),'c38b50')
			_part(head,'box',Vector3(0,.108,.190),Vector3(.049,.139,.043),'654532')
		'Ilinca':
			_part(torso,'ball',Vector3(.102,.479,.143),Vector3(.049,.049,.020),'be9960')
			_diamond(torso,Vector3(.102,.479,.156),.024,'506d70')
		'Jupâneasa Stanca':
			# Asymmetric double clasp leaves one edge of the mantle open.
			for i in 2:
				_part(torso,'ball',Vector3(-.14+.025*i,.469-.04*i,.126),Vector3(.043,.029,.022),'bea46c')
		'Străjerul Dinu':
			for i in 3:
				_diamond(torso,Vector3(-.103,.454-.035*i,.160),.026,'a79063')
		'Iana, de la bolniță':
			# A second bundle stays on her belt when she lifts the one in hand.
			_part(torso,'box',Vector3(-.132,.063,.133),Vector3(.118,.118,.066),'7c5948',false,Vector3(0,0,.17))
			_part(torso,'box',Vector3(-.132,.092,.164),Vector3(.109,.041,.018),'a18366',false,Vector3(0,0,.17))
		'Ilie, cizmarul':
			for i in 3:
				_rod(torso,Vector3(.104,.09-.028*i,.151),Vector3(.128,.08-.028*i,.154),.005,'bd9b68')
		'Marin, băiatul de poartă':
			_part(torso,'box',Vector3(-.10,.421,.139),Vector3(.065,.132,.013),'887a52',false,Vector3(0,0,.25))
		'Femeia cu fusul':
			# The visible light stitch joins the two halves of her patched sleeve.
			for i in 4:
				_rod(elbows[0],Vector3(-.027,-.13-.021*i,.073),Vector3(.018,-.143-.021*i,.073),.006,'b9b09b')

func _process(dt: float) -> void:
	if not is_visible_in_tree() or arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth,1.0 if near else 0.0,dt*2.7)
	var stress := _face_motion(dt)
	var beat: Array = profile.beat
	var t := fposmod(clock,float(beat[0]))
	var lift := smoothstep(.0,.52,t)*(1.0-smoothstep(float(beat[2]),float(beat[2])+.5,t))
	lift *= (1.0-voice)*(1.0-.65*warmth)
	routine_strength = lift
	var breath := sin(clock*2.0)
	var stoop: float = look.get('stoop',0.0)
	torso.position.y = breath*.004
	torso.rotation = Vector3(stoop+.027*lift,0,.012*breath)
	hips.position.y = _stance_height()
	head.rotation = Vector3(.21*lift-.055*voice,.24*sin(clock*.56)*(1.0-lift)*(1.0-warmth)*(1.0-voice),0)
	if tail: tail.rotation.x = .10 + .035*sin(clock*1.41)

	var free := Vector3(-.12-.43*voice*stress,0,-.13-.11*voice)
	var hold := Vector3(-.28-.47*lift,0,.20)
	var curl := -.29-.65*voice*stress
	var grip := -.64-.67*lift
	var tool_turn := Vector3(.12*lift,0,0)
	match look.prop:
		'seal':
			# Tests the weight of the seal in his fist before deciding to use it.
			hold.x += .10*lift
			tool_turn.z = .35*lift
			head.rotation.x -= .13*lift
		'coin':
			hold.x -= .15*lift
			grip -= .20*lift
			tool_turn.y = .38*lift + .13*sin(t*8.0)*lift
			if in_custody:
				free.z += .11
				curl -= .36
		'folio','tablet':
			hold.x -= .17 + .14*lift
			hold.z -= .04
			grip -= .39
			tool_turn.x = -.35
			head.rotation.x += .10*lift
			curl -= .41*lift
		'dressings':
			hold.x -= .11*lift
			tool_turn.y = -.30*lift
			head.rotation.z = .13*lift
		'loaves':
			# Keeps the basket mostly level while counting a place for another loaf.
			hold.x += .20*lift
			grip += .18*lift
			tool_turn.x = clampf(-hold.x-grip-.28,0,.85)
			head.rotation.z = -.15*lift
		'awl':
			tool_turn.z = .36*sin(t*7.0)*lift
			free.x -= .23*lift
			head.rotation.z = -.07*lift
		'keys','tally','spindle':
			tool_turn.z = sin(t*TAU) * .28 * lift
			hold.z += .12*lift
			head.rotation.y += .18 * lift
	_posture(free,hold)
	arms[0].rotation = free
	arms[1].rotation = hold
	elbows[0].rotation.x = curl
	elbows[1].rotation.x = grip
	_joints(0)
	prop.rotation = tool_turn
	for i in brows.size():
		var side := float(i*2-1)
		brows[i].rotation.z += side*(float(profile.mood)*.3+.16*lift)
		brows[i].position.y += .004*lift

func react(is_near: bool) -> void:
	if near and not is_near: rotation.y = station_yaw
	near = is_near
