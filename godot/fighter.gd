extends Node3D

# Temporary rigid-piece rig. All articulation is in local metres, facing +X.
const F = preload('res://form.gd')
const STEEL := 'a3b8c5'
const DARK := '191728'
const BRASS := 'df9b48'
const LEATHER := '49202a'
const BLADE_LENGTH := 1.03
const QUICK := 1
const COMMITTED := 2
# wind-up, live edge, recovery (seconds)
const TIMING := [Vector3.ZERO, Vector3(.20,.145,.38), Vector3(.51,.21,.76)]

var beast := false
var hp := 2
var state := 'ready'
var clock := 0.0
var attack := 0
var spent := false
var travel := 0.0
var previous_x := 0.0
var speed := 0.0
var guard_lift := 0.0
var fall := 0.0
var interrupted_grip := Vector3.ZERO
var interrupted_angle := 0.0
var interrupted_lean := 0.0
var block_kick := 0.0
var facing := 1.0
var fabric: String
var skin: String
var plate: String
var chest := Node3D.new()
var head := Node3D.new()
var sword := Node3D.new()
var root_edge := Marker3D.new()
var point := Marker3D.new()
var scarf := Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var hurt: Array[Vector3] = []
var edge: Array[Vector3] = []
var last_edge: Array[Vector3] = []
var last_hurt: Array[Vector3] = []
const RADII := [.194,.148,.098,.092,.078,.098,.09,.09]

func build(monster: bool) -> void:
	beast = monster
	facing = -1.0 if beast else 1.0
	scale.x = facing
	fabric = '224f56' if beast else 'ae182b'
	skin = '739471' if beast else 'd9905a'
	plate = '344359' if beast else 'c8ba99'
	add_child(chest)
	chest.add_child(head)
	chest.add_child(scarf)
	add_child(sword)
	_make_costume()
	_make_sword()
	for i in 2:
		var thigh := F.taper(self,Vector3.ZERO,Vector3.UP,.099,.134,plate if not beast else DARK)
		var shin := F.taper(self,Vector3.ZERO,Vector3.UP,.077,.11,LEATHER if not beast else plate)
		F.taper(shin,Vector3(0,.27,0),Vector3(0,.42,0),.122,.12,BRASS if beast else DARK)
		var foot := F.round_part(self,Vector3.ZERO,Vector3(.32,.155,.20),DARK)
		legs.append_array([thigh,shin,foot])
		var sleeve := F.taper(self,Vector3.ZERO,Vector3.UP,.092,.122,plate)
		F.taper(sleeve,Vector3(0,-.34,0),Vector3(0,-.21,0),.105,.111,BRASS if beast else fabric)
		var forearm := F.taper(self,Vector3.ZERO,Vector3.UP,.065,.09,LEATHER)
		F.taper(forearm,Vector3(0,-.35,0),Vector3(0,.29,0),.076,.105,plate if beast else '69362a')
		F.taper(forearm,Vector3(0,-.39,0),Vector3(0,-.30,0),.088,.087,BRASS)
		var hand := F.round_part(self,Vector3.ZERO,Vector3(.175,.18,.16),DARK)
		arms.append_array([sleeve,forearm,hand])
	previous_x = position.x
	pose(0.0)
	remember()

func _make_costume() -> void:
	F.taper(chest,Vector3(0,.01,0),Vector3(0,.51,0),.165,.253,plate)
	F.taper(chest,Vector3(0,-.15,0),Vector3(0,.09,0),.26,.17,fabric)
	F.taper(chest,Vector3(0,.015,0),Vector3(0,.12,0),.206,.197,LEATHER)
	F.box(chest,Vector3(.10,.066,.176),Vector3(.12,.08,.04),BRASS)
	F.taper(chest,Vector3(-.14,.11,.14),Vector3(.19,.51,.167),.04,.046,LEATHER)
	for i in 5:
		F.box(chest,Vector3(-.165+.08*i,-.102,.218),Vector3(.046,.046,.026),BRASS).rotation.z = PI/4
	F.round_part(chest,Vector3(0,.51,0),Vector3(.53,.20,.53),fabric)
	F.taper(chest,Vector3(0,.52,0),Vector3(.04,.71,0),.127,.106,skin)
	scarf.position = Vector3(-.135,.51,-.08)
	F.taper(scarf,Vector3(-.56,-.63,0),Vector3.ZERO,.14,.064,fabric).scale.z = .38
	F.taper(scarf,Vector3(-.62,-.54,-.04),Vector3(-.12,-.16,0),.045,.09,'791929' if not beast else '183344')
	if beast:
		for i in 3:
			F.taper(chest,Vector3(0,.30+i*.068,0),Vector3(0,.337+i*.068,0),.237+i*.012,.232+i*.012,'97703d')
		F.round_part(chest,Vector3(-.08,.53,.18),Vector3(.40,.29,.34),plate)
		F.taper(chest,Vector3(-.23,.54,.19),Vector3(-.39,.69,.2),.075,0,BRASS)
	else:
		for i in 3:
			F.box(chest,Vector3(.135,.227+.066*i,.166),Vector3(.045,.044,.035),fabric).rotation.z = PI/4
	head.position = Vector3(.04,.756,0)
	F.round_part(head,Vector3.ZERO,Vector3(.342,.39,.33),skin)
	F.box(head,Vector3(.115,-.05,0),Vector3(.145,.168,.218),skin)
	F.taper(head,Vector3(.125,.006,0),Vector3(.224,-.054,0),.052,.022,skin)
	for side in [-1,1]:
		F.round_part(head,Vector3(.136,.008,.092*side),Vector3(.054,.032,.046),'ff5921' if beast else '241221',beast)
		F.box(head,Vector3(.132,.043,.095*side),Vector3(.093,.029,.048),DARK).rotation.z = -.26
	if beast:
		F.round_part(head,Vector3(-.034,.095,0),Vector3(.413,.32,.389),plate)
		F.taper(head,Vector3(0,.061,0),Vector3(0,.103,0),.216,.205,BRASS)
		for side in [-1,1]:
			var base := Vector3(-.055,.16,.135*side)
			var bend := Vector3(-.21,.32,.24*side)
			F.taper(head,base,bend,.102,.056,'d9b677')
			F.taper(head,bend,Vector3(-.17,.515,.29*side),.056,0,'fff1be')
			F.taper(head,Vector3(.177,-.135,.098*side),Vector3(.218,-.044,.089*side),.032,0,'fff1be')
	else:
		F.round_part(head,Vector3(-.106,-.032,0),Vector3(.20,.39,.32),'311f28')
		F.taper(head,Vector3(.101,-.241,0),Vector3(.067,-.084,0),.045,.157,'3d252b')
		F.round_part(head,Vector3(.161,-.081,.018),Vector3(.112,.051,.23),'36212b')
		F.round_part(head,Vector3(-.052,-.014,.146),Vector3(.077,.085,.046),skin)
		F.taper(head,Vector3(-.024,.075,0),Vector3(-.065,.305,0),.205,.162,DARK)
		F.taper(head,Vector3(-.03,.089,0),Vector3(-.03,.15,0),.211,.204,fabric)
		F.taper(head,Vector3(-.135,.147,.13),Vector3(-.36,.44,.12),.048,.008,'e8c77d')
		F.round_part(head,Vector3(-.102,.139,.176),Vector3.ONE*.083,BRASS)

func _make_sword() -> void:
	# The two markers are on the visible cutting edge, never on a proxy reach volume.
	sword.add_child(root_edge)
	sword.add_child(point)
	root_edge.position.y = .118
	point.position.y = BLADE_LENGTH
	F.taper(sword,Vector3.DOWN*.16,Vector3.UP*.13,.023,.023,DARK)
	F.round_part(sword,Vector3.DOWN*.152,Vector3.ONE*.091,BRASS)
	F.box(sword,Vector3.UP*.1,Vector3(.31,.044,.073),BRASS)
	var width := .052 if beast else .038
	F.taper(sword,root_edge.position,Vector3.UP*.90,width,width*.63,STEEL)
	F.taper(sword,Vector3.UP*.90,point.position,width*.63,0,'f0f8ff')
	F.taper(sword,Vector3(width*.65,.124,.021),Vector3(0,1.022,.008),.012,.003,'ffcf83' if beast else 'e1ffff',true)

func remember() -> void:
	last_edge = edge.duplicate()
	last_hurt = hurt.duplicate()

func begin(next: String) -> void:
	interrupted_grip = sword.position
	interrupted_angle = rad_to_deg(sword.rotation.z)+90
	interrupted_lean = -chest.rotation.z
	state = next
	clock = 0

func strike(kind: int) -> void:
	attack = kind
	spent = false
	begin('swing')

func live() -> bool:
	var t: Vector3 = TIMING[attack]
	return state == 'swing' and not spent and clock >= t.x and clock <= t.x+t.y

func blocking() -> bool:
	return state == 'guard' and guard_lift >= .95

func update(dt: float, move: float, command: int, defending: bool) -> void:
	remember()
	clock += dt
	var t: Vector3 = TIMING[attack]
	if (state == 'swing' and clock >= t.x+t.y+t.z) or (state == 'stun' and clock >= .39) or (state == 'parried' and clock >= .49):
		begin('ready')
	if state == 'ready' or state == 'guard':
		if defending:
			state = 'guard'
		elif command:
			strike(command)
		else:
			state = 'ready'
	guard_lift = move_toward(guard_lift,1.0 if state == 'guard' else 0.0,dt*9)
	var goal := move * (1.55 if beast else 2.18)
	if state == 'guard': goal *= .47
	elif state != 'ready': goal = 0.0
	speed = move_toward(speed,goal,dt*21)
	position.x = clampf(position.x+speed*dt,-3.85,3.85)

func pose(dt: float) -> void:
	var lean := .09
	var hand := Vector3(.50,1.15,.145)
	var angle := 57.0
	var dip := 0.0
	var swing := state == 'swing'
	var heavy := attack == COMMITTED
	var timing: Vector3 = TIMING[attack]
	if swing:
		var wind := smoothstep(0.0,timing.x,clock)
		var slash := smoothstep(timing.x,timing.x+timing.y,clock)
		var reset := smoothstep(timing.x+timing.y+.08,timing.x+timing.y+timing.z,clock)
		var high := Vector3(.04,1.93,.145) if heavy else Vector3(.34,1.44,.145)
		var reach := Vector3(.95,1.34,.145) if heavy else Vector3(.846,1.24,.145)
		var load_angle := 137.0 if heavy else 91.0
		var end_angle := -49.0 if heavy else -17.0
		hand = hand.lerp(high,wind).lerp(reach,slash).lerp(hand,reset)
		angle = lerpf(lerpf(lerpf(angle,load_angle,wind),end_angle,slash),angle,reset)
		lean += (-.24*wind+(.60 if heavy else .45)*slash)*(1-reset)
		dip = (.12 if heavy else .06)*slash*(1-reset)
	elif state == 'stun' or state == 'parried':
		var recoil := sin(PI*minf(clock/(.39 if state=='stun' else .49),1))
		lean -= .57*recoil
		angle += 82*recoil
		hand += Vector3(-.32,.42,0)*recoil
	elif state == 'dead':
		fall = smoothstep(0,.68,clock)
		lean -= 1.52*fall
		dip = .69*fall
		hand = hand.lerp(Vector3(-.09,.12,.19),fall)
		angle = lerpf(angle,-4,fall)
	elif state == 'won':
		var salute := smoothstep(.18,.93,clock)
		hand = hand.lerp(Vector3(.38,1.53,.145),salute)
		angle = lerpf(angle,78,salute)
		lean -= .19*salute
	hand = hand.lerp(Vector3(.594,.904,.145),guard_lift)
	angle = lerpf(angle,79,guard_lift)
	var displacement := position.x-previous_x
	previous_x = position.x
	var motion := clampf(absf(displacement)/maxf(dt*.85,.001),0,1)
	travel += displacement*facing
	var bob := .013*sin(clock*3.3)+.033*motion*absf(sin(travel*TAU/.98))
	if state in ['stun','parried','won','dead']:
		var transition := smoothstep(.018,.138,clock)
		hand = interrupted_grip.lerp(hand,transition)
		angle = lerpf(interrupted_angle,angle,transition)
		lean = lerpf(interrupted_lean,lean,transition)
	block_kick = maxf(0,block_kick-dt*5)
	lean -= .125*block_kick
	hand.x -= .09*block_kick
	angle += 11*block_kick
	var hip := Vector3(0,.92+bob-dip,0)
	chest.position = hip
	chest.rotation.z = -lean
	head.rotation.z = lean*.68
	scarf.rotation.z = -.16+speed*facing*-.11+.055*sin(clock*5)
	var shoulder := chest.transform * Vector3(.023,.488,.128)
	var neck := chest.transform * Vector3(.045,.60,0)
	var skull := chest.transform * head.position
	hurt = [to_global(hip),to_global(neck),to_global(neck),to_global(skull+Vector3.UP*.06)]
	for i in 2:
		var j := i*3
		var s := 1-i*2
		var step := fposmod(travel/.98+i*.5,1.0)
		var slide := (.25-step if step<.5 else step-.75)*.98*motion
		var lift := maxf(0,-sin(step*TAU))*.135*motion
		var ankle := Vector3(s*.32+slide,.109+lift,s*.114)
		var thigh := hip+Vector3(s*.083,0,s*.105)
		var knee := thigh.lerp(ankle,.5)+Vector3(.14+dip*.23,.032,0)
		F.bone(legs[j],knee,thigh)
		F.bone(legs[j+1],ankle,knee)
		legs[j+2].position = ankle+Vector3(.054,-.034,0)
		hurt.append_array([to_global(thigh),to_global(knee)])
		var origin := shoulder if not i else chest.transform*Vector3(-.07,.464,-.14)
		var palm := hand if not i else hip+Vector3(-.39,.04,-.25)
		if i and swing: palm.x -= .22*sin(minf(1,clock/(timing.x+timing.y))*PI)
		var delta := palm-origin
		var bend := sqrt(maxf(.012,.153-delta.length_squared()*.25))
		var elbow := origin.lerp(palm,.5)+Vector3(delta.y,-delta.x,0).normalized()*bend*s
		F.bone(arms[j],elbow,origin)
		F.bone(arms[j+1],palm,elbow)
		arms[j+2].position = palm
		if not i:
			hurt.append_array([to_global(origin),to_global(elbow),to_global(elbow),to_global(palm)])
	# Order: torso, head, front thigh, sword arm, forearm, back thigh, two shins.
	for i in 2:
		var shin := legs[i*3+1]
		hurt.append_array([shin.to_global(Vector3.UP*.5),shin.to_global(Vector3.DOWN*.5)])
	sword.position = hand
	sword.rotation.z = deg_to_rad(angle-90)
	edge = [root_edge.global_position,point.global_position]
