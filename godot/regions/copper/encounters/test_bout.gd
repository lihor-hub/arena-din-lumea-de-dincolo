extends SceneTree
## Run in an imported private Godot copy with a private XDG_DATA_HOME.

const Copper = preload('res://regions/copper/encounters.gd')
const Bout = Copper.Bout
const Fighter = Bout.Fighter
const Journey = preload('res://journey.gd')
const DT := 1.0/120.0

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error('FAIL '+label)

func open(kind: String, style := 0, arm := 0) -> Node3D:
	var data := Journey.new().data
	data.style = style
	data.arm = arm
	var bout := Copper.make_bout('',data,kind)
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	return bout

func place(unit: Node3D, at: Vector3, yaw := 0.) -> void:
	unit.position = at
	unit.rotation.y = yaw
	unit.rig.pose(0.)
	unit.rig.remember()

func advance(bout: Node3D, time: float, move := Vector3.ZERO, command := 0, guard := false, hold := false) -> void:
	for i in roundi(time/DT):
		bout.simulate(DT,move,command if i == 0 else 0,guard,hold)

func strike_matrix() -> void:
	for style in 3:
		for arm in 5:
			var bout := open('guardian',style,arm)
			var foe = bout.foes[0]
			bout.beat = 99.
			foe.rig.walk_speed = 0.
			place(bout.hero,Vector3.ZERO)
			place(foe,Vector3.RIGHT*3.1)
			advance(bout,1.35,Vector3.ZERO,Fighter.HIGH)
			check(foe.rig.hp == foe.rig.max_hp and not bout.hero.rig.spent,'out of range %d/%d' % [style,arm])
			place(foe,Vector3.RIGHT*1.14)
			advance(bout,.83,Vector3.ZERO,Fighter.HIGH)
			var lost: int = foe.rig.max_hp-foe.rig.hp
			check(lost == bout.hero.rig.cut_damage()-18 and bout.hero.rig.spent,'moving edge hits the closed armor %d/%d got %d' % [style,arm,lost])
			advance(bout,.80)
			check(foe.rig.max_hp-foe.rig.hp == lost,'same swing hits just once %d/%d' % [style,arm])
			bout.free()

func arrow_flight() -> void:
	var bout := open('guardian',1)
	var foe = bout.foes[0]
	bout.beat = 99.
	foe.rig.walk_speed = 0.
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*4.)
	advance(bout,.5,Vector3.ZERO,Fighter.SHOT)
	check(bout.arrow.visible and foe.rig.hp == foe.rig.max_hp,'arrow in flight before contact')
	place(foe,Vector3(4.,0,1.5))
	advance(bout,.60)
	check(not bout.arrow.visible and foe.rig.hp == foe.rig.max_hp,'arrow misses a side target')
	advance(bout,1.20)
	place(foe,Vector3.RIGHT*4.)
	place(bout.hero,Vector3.ZERO)
	bout.pressure.vent = 1.
	advance(bout,.85,Vector3.ZERO,Fighter.SHOT)
	check(foe.rig.max_hp-foe.rig.hp == 18,'arrow hits at four metres')
	bout.free()

func guards() -> void:
	var bout := open('levee',2)
	var foe = bout.foes[0]
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.39)
	advance(bout,.61,Vector3.ZERO,0,true)
	check(foe.ring.visible and foe.intent==Fighter.COMMITTED and foe.tell.text.contains(bout.spec.riposte),'braced cut sign appears before hit')
	advance(bout,1.04,Vector3.ZERO,0,true)
	check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.notice == 'Ai parat','held guard catches real blade')
	bout.restart()
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.27)
	foe.turn=1 # Not a braced cut: the magic shield still works on this strike.
	advance(bout,.99,Vector3.ZERO,Fighter.WARD)
	check(bout.hero.rig.ward_left > 0.,'active ward before enemy contact')
	advance(bout,.69)
	var damage: int = bout.hero.rig.max_hp-bout.hero.rig.hp
	check(damage > 0 and damage <= 6 and bout.hero.rig.ward_left == 0.,'ward absorbs physical contact (%d)' % damage)
	bout.restart()
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.25)
	advance(bout,.90)
	advance(bout,.70,Vector3.LEFT,Fighter.STEP)
	check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.hero.position.x < -.45,'directional step escapes contact')
	bout.free()

func group_control() -> void:
	for kind in ['convoy','levee']:
		var bout := open(kind)
		var below := false
		var double_attack := false
		var windups := [false,false]
		for i in 2500:
			var direction := Vector3(sin(TAU*i/1020.),0,cos(TAU*i/1020.)) if i < 1400 else Vector3.ZERO
			bout.simulate(DT,direction,0,true)
			var a = bout.foes[0]
			var b = bout.foes[1]
			var busy := int(a.intent != 0 or a.rig.live()) + int(b.intent != 0 or b.rig.live())
			double_attack = double_attack or busy > 1
			below = below or a.position.distance_to(b.position) < Bout.SPACE-.005
			windups[0] = windups[0] or a.ring.visible
			windups[1] = windups[1] or b.ring.visible
		check(not double_attack and not below and windups == [true,true],'both %s opponents get spaced, marked attacks (%s)' % [kind,windups])
		bout.free()

func pressure_geometry() -> void:
	for phase in range(1,4):
		var bout := open('guardian')
		var p = bout.pressure
		bout.beat = 99.
		place(bout.hero,Vector3(0,0,3.8))
		p.start(0.,phase,0)
		var count: int = p.markings.filter(func(mark): return mark.visible).size()
		check(count == mini(phase,2),'phase %d shows the first burst' % phase)
		advance(bout,.85)
		check(bout.hero.rig.hp == bout.hero.rig.max_hp,'phase %d tell draws no damage' % phase)
		advance(bout,3.45)
		var damage: int = bout.hero.rig.max_hp-bout.hero.rig.hp
		check(damage == 19+3*phase and p.vent > 0.,'phase %d front hits once, then vents (%d)' % [phase,damage])
		bout.free()
	var bout := open('guardian',1)
	var p = bout.pressure
	bout.beat = 99.
	place(bout.hero,Vector3(0,0,2.8))
	p.start(0.,3,0)
	advance(bout,1.26,Vector3.RIGHT)
	check(bout.hero.position.x > 2.35 and p.markings[2].visible,'third lane is telegraphed on its own stagger')
	advance(bout,.91)
	advance(bout,1.,Vector3.LEFT)
	advance(bout,.75)
	check(bout.hero.rig.hp == bout.hero.rig.max_hp,'cross behind the first burst before the third reaches you')
	bout.free()

func recovery() -> void:
	var bout := open('levee')
	var results := []
	bout.finished.connect(func(result: String, coins: int): results.append([result,coins]))
	advance(bout,1.2,Vector3.ZERO,0,false,true)
	check(bout.secured == [false,false],'off-site wheel hold has no effect')
	bout.beat = 99.
	place(bout.hero,bout.stations[0].position)
	advance(bout,.72,Vector3.ZERO,0,false,true)
	check(bout.work > .6 and not bout.secured[0],'partial wheel turn has no saved result')
	advance(bout,.16)
	check(bout.work == 0.,'release the wheel to return to combat')
	advance(bout,1.2,Vector3.ZERO,0,false,true)
	check(bout.secured == [true,false],'full sustained turn secures exactly one wheel')
	bout.hero.rig.hp = 0
	advance(bout,DT)
	check(bout.state == 'lost' and results.is_empty(),'defeat waits for confirmation')
	bout.restart()
	check(bout.secured == [false,false] and bout.hero.rig.hp == bout.hero.rig.max_hp,'retry restores fixtures and full resources')
	bout.exit()
	bout.exit()
	check(results == [['retreat',0]],'retreat gives no payout and signals once')
	bout.free()

func readable_openings_and_gifts() -> void:
	var bout := open('guardian',1)
	var station: Node3D = bout.stations[0]
	place(bout.hero,station.position)
	bout.beat = 99.
	check(station.get_node('Caption').visible and not station.get_node('Rim').visible and not bout.interact(),
		'closed clapet remains labeled without a false opening')
	bout.pressure.vent = 1.0
	advance(bout,DT)
	check(station.get_node('Rim').visible and bout.interact(),
		'lit clapet advertises a usable opening')
	check(not bout.stations[1].get_node('Rim').visible and bout.pressure.vent == 0.,
		'next clapet waits for its own opening')
	var rig: Fighter = bout.hero.rig
	rig.bow_cooldown = 1.0
	advance(bout,DT,Vector3.ZERO,Bout.GIFT)
	check(rig.bow_cooldown == 0. and bout.gift_left > 0. and rig.mana < rig.max_mana,
		'silver feather refreshes the bow as in a legacy duel')
	bout.free()

func armed_routes() -> void:
	for kind in Copper.Cases.CASES:
		for style in 3:
			for arm in 5:
				var bout := open(kind,style,arm)
				var elapsed := play_armed(bout)
				print('armed %s style=%d arm=%d result=%s hp=%d sim=%.2fs' % [kind,style,arm,bout.result,bout.hero.rig.hp,elapsed])
				check(bout.result == 'arms','armed clear from opening positions %s/%d/%d' % [kind,style,arm])
				bout.free()

static func play_armed(bout: Node3D) -> float:
	var elapsed := 0.
	for i in 10800:
		if bout.state != 'play': break
		var target = bout.focus
		var offset: Vector3 = target.position-bout.hero.position
		var distance := offset.length()
		var arm: int = bout.equipment.get('arm',0)
		var reach := 1.73 if arm == 4 else 1.45
		var action := 0
		var movement := offset.normalized() if distance > reach-.18 else Vector3.ZERO
		var rig = bout.hero.rig
		var hostile = bout.attacker
		var guard: bool = hostile != null and hostile.intent != Fighter.LOW and (hostile.intent != 0 or (
			hostile.rig.state == 'swing' and hostile.rig.attack != Fighter.LOW and hostile.rig.clock < hostile.rig.timing().x+hostile.rig.timing().y))
		var spacing := reach-.30 if arm == 4 else 1.16
		if distance < spacing: movement = -offset.normalized()
		if bout.pressure and bout.pressure.active:
			movement = _against_water(bout, target.position)
		if rig.can_act(DT):
			if bout.style == 2 and rig.max_hp-rig.hp >= 29 and bout.gift_rest <= 0. and rig.mana >= 35:
				action = Bout.GIFT
			elif bout.style == 1 and distance > 2.8 and distance < 5.2 and rig.bow_cooldown <= 0. and not guard:
				action = Fighter.SHOT
			elif distance <= reach and distance >= spacing and not guard and (not bout.pressure or not bout.pressure.active):
				if target.rig.state == 'guard': action = Fighter.LOW
				elif arm == 3 and bout.pressure and bout.pressure.vent > .65: action = Fighter.COMMITTED
				elif arm == 4: action = Fighter.QUICK
				else: action = Fighter.HIGH
		if bout.pressure and bout.pressure.vent > 0. and arm == 3 and distance > reach-.20 and action == Fighter.COMMITTED:
			action = 0
		bout.simulate(DT,movement,action,guard)
		elapsed += DT
	return elapsed

static func _against_water(bout: Node3D, target: Vector3) -> Vector3:
	var p = bout.pressure
	var at: Vector3 = bout.hero.position
	var destination := at
	var score := INF
	for i in 3:
		var front = p.fronts[i]
		var danger: bool = p.markings[i].visible or (front.visible and front.position.z < at.z+.53)
		if danger: continue
		var center: float = front.position.x
		var x := clampf(target.x,center-1.42,center+1.42)
		var value := absf(at.x-x)+.42*absf(target.x-x)
		if value < score:
			score = value
			destination.x = x
	return (destination-at).normalized() if destination.distance_to(at) > .12 else Vector3.ZERO

func unarmed_routes() -> void:
	for kind in Copper.Cases.CASES:
		for style in 3:
			var bout := open(kind,style)
			var payouts := []
			bout.finished.connect(func(result: String,coins: int): payouts.append([result,coins]))
			var elapsed := play_unarmed(bout)
			print('unarmed %s style=%d result=%s hp=%d sim=%.2fs' % [kind,style,bout.result,bout.hero.rig.hp,elapsed])
			check(bout.result == 'counterplay','unarmed clear by normal movement and interaction %s/%d' % [kind,style])
			check(bout.foes.all(func(foe): return foe.rig.hp == foe.rig.max_hp),'every opponent left unharmed')
			bout.exit()
			bout.exit()
			check(payouts == [['counterplay',bout.spec.coins]],'one reward for counterplay')
			bout.free()

static func play_unarmed(bout: Node3D) -> float:
	var elapsed := 0.
	var next := -1
	var waypoints: Array[Vector3] = []
	for i in 12000:
		if bout.state != 'play': break
		var index: int = bout.secured.find(false)
		var target: Vector3 = bout.stations[index].position
		var near: bool = target.distance_to(bout.hero.position) < .90
		if bout.pressure and next != index:
			next = index
			waypoints.clear()
			if index == 1: waypoints.assign([Vector3(-3.85,0,2.50),Vector3(3.65,0,2.50)])
			if index == 2: waypoints.assign([Vector3(3.65,0,-2.90)])
		if not waypoints.is_empty() and waypoints[0].distance_to(bout.hero.position) < .30: waypoints.pop_front()
		var aim := target if waypoints.is_empty() else waypoints[0]
		var offset: Vector3 = aim-bout.hero.position
		var move := Vector3.ZERO if near else offset.normalized()
		if bout.pressure and bout.pressure.active: move = _against_water(bout,aim)
		var guard: bool = near and bout.key == 'convoy' and bout.attacker != null
		var rig = bout.hero.rig
		var action := 0
		if bout.style == 2 and rig.max_hp-rig.hp >= 30 and bout.gift_rest <= 0. and rig.can_act(DT): action = Bout.GIFT
		if near and bout.objective_text().begins_with('E ·'): bout.interact()
		bout.simulate(DT,move,action,guard,near and bout.key == 'levee')
		elapsed += DT
	return elapsed

func run() -> void:
	strike_matrix()
	arrow_flight()
	guards()
	group_control()
	pressure_geometry()
	recovery()
	readable_openings_and_gifts()
	armed_routes()
	unarmed_routes()
	print('Copper encounter checks=%d failures=%d' % [checks,failures])
	quit(failures)
