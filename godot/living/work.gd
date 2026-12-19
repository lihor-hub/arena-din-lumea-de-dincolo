extends Node3D

const Folk = preload('res://folk.gd')
const MAKER := Vector3(-.92,0,0)
const PICKUP := Vector3(.13,0,0)
const DELIVERY := Vector3(1.63,0,0)
const BENCH := Vector3(-.49,.89,-.27)
const HANDOFF := Vector3(-.39,1.10,0)
const SHELF := Vector3(1.99,.70,0)
const IDLE := Vector3(0,1.08,.31)
const TURN := PI * .5
const CYCLE := 14.8

static var _cube := BoxMesh.new()
static var _oval := SphereMesh.new()
static var _paints := {}

var people: Array[Folk] = []
var load_tray := Node3D.new()
var goods := Node3D.new()
var stock: Node3D
var market := false
var awake := false
var time := 0.0
var reaction := 0.0
var noticed := false
var hold := false

func build(at_market: bool, dress: Callable) -> void:
	market = at_market
	name = 'LaTarg' if market else 'InCurteaSatului'
	_oval.radial_segments = 8
	_oval.rings = 4
	for role: String in (['hamlet','villager'] if market else ['ionut','scribe']):
		var actor := Folk.new()
		add_child(actor)
		actor.build(role)
		dress.call(actor)
		actor.prop.hide()
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		people.append(actor)
	_dress_yard()
	add_child(load_tray)
	var linen := 'b5a68c' if market else '977757'
	_piece(load_tray,Vector3.DOWN*.045,Vector3(.32,.048,.43),linen)
	for z in [-.213,.213]:
		_piece(load_tray,Vector3(0,-.013,z),Vector3(.32,.048,.027),'806045')
	for side in [-1,1]:
		_piece(load_tray,Vector3(side*.191,-.038,0),Vector3(.035,.035,.32),'6e4b38')
		for z in [-.14,.14]:
			_piece(load_tray,Vector3(side*.167,-.037,z),Vector3(.060,.028,.034),'886449')
	load_tray.add_child(goods)
	_fill(goods)
	stock = goods.duplicate() as Node3D
	add_child(stock)
	stock.position = SHELF
	set_open(false)

func set_open(on: bool) -> void:
	awake = false
	reaction = 0
	noticed = false
	hold = false
	time = 1.15 if market else .4
	for person in people: person.visible = on
	if on: _pose(0.0,Vector3.ZERO)
	else:
		load_tray.position = BENCH
		load_tray.rotation.y = 0.0
		goods.show()
		stock.hide()

func advance(dt: float, hero: Vector3, camera: Vector3) -> void:
	var visitor := to_local(hero)
	visitor.y = 0.0
	var courier := people[1]
	# A glance is brief unless the visitor is in the yard. Finish any open step before waiting.
	var gap := minf(visitor.distance_squared_to(courier.position),visitor.distance_squared_to(MAKER))
	var close := gap < (2.05 if noticed else 1.60) ** 2
	if close and not noticed: reaction = .01
	noticed = close
	if reaction>0.0:
		reaction += dt
		if reaction >= 1.15: reaction = 0.0
	hold = gap<.97*.97 or reaction>0.0
	var stop := time
	if not hold: stop = CYCLE
	elif time>=4.7 and time<6.6: stop = 6.6
	elif time>=10.22 and time<12.12: stop = 12.12
	time = move_toward(time,stop,dt*(.88 if market else 1.0))
	# Only the actor in an occupied lens is hidden; nothing enters the camera's collision list.
	for person in people:
		person.visible = person.global_position.distance_squared_to(camera-Vector3.UP) > .48
	_pose(dt,visitor)

func _pose(dt: float, visitor: Vector3) -> void:
	var t := time
	var maker := people[0]
	var courier := people[1]
	var a := smoothstep(2.6,3.8,t)
	var b := smoothstep(4.05,4.7,t)
	var walk := clampf((t-4.7)/1.9,0,1)
	var lower := smoothstep(6.65,7.65,t)
	var lift := smoothstep(8.7,9.58,t)
	var turn_back := smoothstep(9.58,10.22,t)
	var back := clampf((t-10.22)/1.9,0,1)
	var turn_in := smoothstep(12.12,12.77,t)
	var put_back := smoothstep(12.77,13.7,t)
	var outbound := t >= 4.7 and t < 6.6
	var inbound := t >= 10.22 and t < 12.12
	var crouch := lower*(1.0-lift)
	maker.position = MAKER
	maker.rotation.y = TURN+.35*(1.0-a+put_back)
	courier.position = PICKUP.lerp(DELIVERY,walk).lerp(PICKUP,back)
	courier.rotation.y = lerpf(-TURN,TURN,b)-PI*turn_back
	# The return stops near the maker, facing the bench rather than crossing their feet.
	courier.rotation.y -= .30*turn_in
	for actor in people: actor._process(dt)

	var carrying: Vector3 = courier.position + IDLE.rotated(Vector3.UP,courier.rotation.y)
	load_tray.position = BENCH.lerp(HANDOFF,a)
	load_tray.rotation.y = 0.0
	if t>=4.05: load_tray.position = HANDOFF.lerp(carrying,b)
	if t>=6.65 and t<9.58: load_tray.position = carrying.lerp(SHELF,crouch)
	if t>=12.77: load_tray.position = carrying.lerp(BENCH,put_back)
	load_tray.rotation.y = (PI*(b-turn_back)-.3*turn_in)*(1.0-put_back)
	goods.visible = t<7.85
	stock.visible = t>=7.85
	stock.position.y = SHELF.y-.048*smoothstep(7.85,8.06,t)

	# The static foot remains loaded until the next sole touches down on each 1.5 m leg.
	if outbound: _stride(courier,PICKUP,DELIVERY,walk)
	elif inbound: _stride(courier,DELIVERY,PICKUP,back)
	elif crouch>0.0:
		courier.torso.rotation.x = .30*crouch
		for i in 2:
			courier.legs[i].rotation.x = -.35*crouch
			courier.knees[i].rotation.x = .70*crouch
			courier.ankles[i].rotation.x = -.35*crouch
		courier._plant(false)

	maker.torso.rotation.x = .27*(1.0-a+put_back)
	maker.head.rotation = Vector3(.38*(1.0-a+put_back),-.17,0)
	courier.head.rotation = Vector3(.12+.37*crouch,.05*sin(t*2.0),0)
	var sorting := (1.0-a) * (.5+.5*sin(t*(4.5 if market else 6.2)))
	if t<4.13 or t>13.65:
		_grip(maker,0,load_tray.transform*Vector3(-.191,-.035,.13))
		# The market seller tucks the linen; the wood sorter squares the uneven ends.
		var arranging := Vector3(-.08,.025+sorting*.085,-.15+sorting*.16)
		_grip(maker,1,load_tray.transform*arranging.lerp(Vector3(-.191,-.035,-.13),a))
	else:
		_relax(maker,.18*sin(t*1.8))
	var take := smoothstep(3.35,3.85,t)*(1.0-smoothstep(7.84,8.05,t))
	take += smoothstep(8.36,8.68,t)*(1.0-smoothstep(13.69,14.05,t))
	for i in 2:
		var side := float(i*2-1)
		var rest: Vector3 = courier.position+Vector3(side*.22,.91,.025).rotated(Vector3.UP,courier.rotation.y)
		var grip := load_tray.transform*Vector3(.191,-.035,side*.13)
		_grip(courier,i,rest.lerp(grip,take))
	for actor in people:
		if reaction<=0.0: continue
		var towards := visitor-actor.position
		var look := wrapf(atan2(towards.x,towards.z)-actor.rotation.y,-PI,PI)
		var glance := smoothstep(0,.24,reaction)*(1-smoothstep(.70,1.15,reaction))
		actor.head.rotation.y = lerpf(actor.head.rotation.y,clampf(look,-.83,.83),glance)
		actor.head.rotation.x += .23*glance*sin(reaction*TAU)

func _relax(actor: Folk, swing: float) -> void:
	for i in 2:
		actor.arms[i].rotation = Vector3(-.12+swing,0,(i*2-1)*.12)
		actor.elbows[i].rotation = Vector3(-.22,0,0)
		actor.wrists[i].rotation = Vector3.ZERO

func _grip(actor: Folk, side: int, point: Vector3) -> void:
	actor._reach_hand(side,actor.torso.to_local(to_global(point)),Basis(Vector3.RIGHT,-1.05),Vector3(side*2-1,-1,0))

func _stride(actor: Folk, from: Vector3, to: Vector3, phase: float) -> void:
	actor.hips.position.y = actor._stance_height()-.087-.013*sin(phase*4.0*PI)**2
	actor.hips.rotation = Vector3(0,0,.024*sin(phase*4.0*PI))
	for i in 2:
		var u := smoothstep(i*.25,(i+1)*.25,phase)
		var v := smoothstep(.5+i*.25,.75+i*.25,phase)
		var first := .44 if i==0 else .70
		var ahead := lerpf(u*first,1.0,v)
		var rise := .075*(sin(u*PI)+sin(v*PI))
		var step := from.lerp(to,ahead)+Vector3((i*2-1)*.102,.082*actor.body.scale.y+rise,.013).rotated(Vector3.UP,actor.rotation.y)
		var leg: Node3D = actor.legs[i]
		var knee: Node3D = actor.knees[i]
		var ankle: Node3D = actor.ankles[i]
		var upper := -knee.position.y
		var lower := -ankle.position.y
		var target: Vector3 = actor.hips.to_local(to_global(step))-leg.position
		var axis := target.normalized()
		var distance := minf(target.length(),upper+lower-.002)
		var along := (upper*upper-lower*lower+distance*distance)/(2.0*distance)
		var bend := axis.cross(Vector3.RIGHT).normalized()
		var joint := axis*along+bend*sqrt(maxf(0,upper*upper-along*along))
		leg.basis = Basis(Quaternion(Vector3.DOWN,joint.normalized()))
		knee.basis = leg.basis.inverse()*Basis(Quaternion(Vector3.DOWN,(axis*distance-joint).normalized()))
		ankle.basis = knee.global_basis.inverse()*actor.global_basis.scaled_local(actor.body.scale)

func _dress_yard() -> void:
	var wood := '6f503e' if market else '7e5d43'
	for station: Vector3 in [BENCH,SHELF]:
		for x in [-.172,0.0,.172]:
			_piece(self,station+Vector3(x,-.101,0),Vector3(.168,.065,.61),'a17a53' if x==0.0 else '947352')
		var h := station.y-.135
		for x in [-.21,.21]:
			_piece(self,station+Vector3(x,-.15,0),Vector3(.065,.092,.52),wood)
			for z in [-.23,.23]:
				var leg := _piece(self,Vector3(station.x+x,h*.5,station.z+z),Vector3(.065,h,.075),wood)
				leg.rotation.z = signf(x)*.04
				_piece(self,station+Vector3(x,-.067,z),Vector3(.025,.013,.024),'745737')
		_piece(self,Vector3(station.x,h*.34,station.z+.16),Vector3(.46,.065,.055),wood)
	if market:
		# Tally board and folded cloth on the packing bench; more stock under the shelf.
		_piece(self,BENCH+Vector3(.04,.035,-.35),Vector3(.31,.052,.24),'a68a62')
		for k in 5: _piece(self,BENCH+Vector3(-.071+k*.036,.066,-.35),Vector3(.013,.01,.14),'76593e')
		_piece(self,SHELF+Vector3(-.04,-.47,.05),Vector3(.41,.21,.46),'866744')
		_piece(self,SHELF+Vector3(-.04,-.345,.05),Vector3(.43,.045,.48),'b79575')
	else:
		for k in 5:
			var stick := _piece(self,Vector3(-.63+(k%2)*.10,.10+(k/2)*.076,-.50),Vector3(.084,.073,.43),['967351','ad8258'][k%2])
			stick.rotation.y = .08*sin(k*5.0)

func _fill(parent: Node3D) -> void:
	if market:
		_piece(parent,Vector3(-.077,.018,0),Vector3(.151,.078,.32),'c3af8c')
		for k in 3:
			_piece(parent,Vector3(-.078,.06,-.12+k*.024),Vector3(.153,.009,.012),'975747')
		for i in 2:
			var x := .044+i*.08
			_piece(parent,Vector3(x,.026,.015),Vector3(.099,.098,.32),['986048','56767a'][i],true)
			_piece(parent,Vector3(x,.026,.158),Vector3(.058,.058,.035),'d3ab7c',true)
			_piece(parent,Vector3(x,.027,.017),Vector3(.104,.103,.023),'b9976b',true)
	else:
		for i in 3:
			var x := -.102+i*.10
			_piece(parent,Vector3(x,.025,.02),Vector3(.084,.105,.414),['aa7a51','936748','b18458'][i])
			_piece(parent,Vector3(x,.025,.231),Vector3(.060,.074,.009),'d5af7e')
		_piece(parent,Vector3(0,.077,.047),Vector3(.291,.019,.032),'745239')

func _piece(parent: Node3D, p: Vector3, size: Vector3, ink: String, oval := false) -> MeshInstance3D:
	if not _paints.has(ink):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(ink)
		paint.roughness = .93
		_paints[ink] = paint
	var piece := MeshInstance3D.new()
	piece.mesh = _oval if oval else _cube
	piece.material_override = _paints[ink]
	if size.length()<.66: piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	piece.position = p
	piece.scale = size
	return piece
