extends SceneTree
## Run in a headlessly imported private project. Controls feed the deterministic arena loop.

const Beyond = preload('res://regions/beyond/encounters.gd')
const Bout = Beyond.Bout
const F = Bout.Fighter
const DT := 1./120.

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error('FAIL '+label)

func open(kind: String, style := 0, arm := 0) -> Bout:
	var bout: Bout = Beyond.make_bout('',{'style':style,'arm':arm},kind)
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	return bout

func place(unit: Node3D, at: Vector3) -> void:
	unit.position = at
	unit.rig.pose(0.)
	unit.rig.remember()

func advance(bout: Bout, duration: float, movement := Vector3.ZERO, command := 0, guard := false) -> void:
	for i in roundi(duration/DT):
		bout.simulate(DT,movement,command if i == 0 else 0,guard)

static func safe_step(bout: Bout, goal: Vector3) -> Vector3:
	var at := bout.hero.position
	var stroke := bout.stroke
	if not stroke or not stroke.active: return at.direction_to(goal)
	var best := at
	var least := INF
	# Pick an unmarked point nearby, preferring to end toward the current goal.
	for radius in [.0,.48,.92,1.35,1.78,2.1]:
		for i in 16:
			var candidate: Vector3 = at+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16.)*radius
			candidate.x = clampf(candidate.x,-5.88,5.88)
			candidate.z = clampf(candidate.z,-4.13,4.13)
			if stroke.covers(candidate,.28): continue
			if candidate.distance_to(bout.foes[0].position) < 1.10: continue
			if bout.stations.any(func(fixture): return candidate.distance_to(fixture.position) < .64): continue
			var cost := at.distance_to(candidate)+.29*candidate.distance_to(goal)
			if cost < least:
				least = cost
				best = candidate
	return at.direction_to(best)

static func approach(bout: Bout, goal: Vector3, radius := .14) -> Vector3:
	var at := bout.hero.position
	if at.distance_to(goal) <= radius: return Vector3.ZERO
	var offset := goal-at
	var heading := offset.normalized()
	for foe in bout.foes:
		if foe.rig.hp <= 0 or at.distance_to(foe.position) > 1.5: continue
		var ahead := at.direction_to(foe.position)
		if ahead.dot(heading) > .67:
			var side := ahead.cross(Vector3.UP)
			var detour := side if side.dot(heading) >= 0. else -side
			return (detour + heading*.28).normalized()
	return heading

static func alternate_route(bout: Bout) -> int:
	for i in 5400:
		if bout.state != 'play': return i
		var at := bout.hero.position
		var target := Vector3.ZERO
		match bout.key:
			'ledger':
				var index := 2 if bout.secured[0] and bout.secured[1] else int(bout.secured[0])
				target = bout.stations[index].position
				if index == 0 and at.z > .1 and at.x > -4.08: target = Vector3(-4.52,0,1.2)
				elif index == 1 and at.z < -.5 and at.x < 3.9: target = Vector3(4.44,0,-3.96)
			'sluice':
				var index := 2 if bout.secured[0] and bout.secured[1] else int(bout.secured[0])
				target = bout.stations[index].position
				if index < 2: target.z += .91
			'zmeu':
				target = bout.stations[bout.phase-1].position
		if bout.interact(): continue
		var movement := approach(bout,target)
		if bout.stroke and bout.stroke.active: movement = safe_step(bout,target)
		bout.simulate(DT,movement)
	return 5400

static func arms_route(bout: Bout, stop_phase := 4) -> int:
	for i in 7800:
		if bout.state != 'play' or bout.phase >= stop_phase: return i
		var at := bout.hero.position
		var enemy := bout.focus.position
		var distance := at.distance_to(enemy)
		if bout.stroke and bout.stroke.active:
			bout.simulate(DT,safe_step(bout,enemy))
			continue
		var rig := bout.hero.rig
		var hostile := bout.attacker
		var guarding := hostile != null and hostile.intent != F.LOW and (hostile.intent != 0 or (
			hostile.rig.state == 'swing' and hostile.rig.attack != F.LOW and hostile.rig.clock < hostile.rig.timing().x+hostile.rig.timing().y))
		var action := 0
		var arm: int = bout.equipment.get('arm',0)
		var spacing: float = [1.13,1.10,1.08,1.03,1.22][arm]
		var movement := at.direction_to(enemy) if distance > spacing else Vector3.ZERO
		if bout.style == 1 and distance > 1.85 and distance < 4.8 and rig.bow_cooldown <= .1:
			movement = Vector3.ZERO
			if not guarding: action = F.SHOT
		elif rig.can_act(DT):
			if bout.style == 2 and rig.max_hp-rig.hp >= 29 and bout.gift_rest <= 0. and rig.mana >= 35:
				action = Bout.GIFT
			elif not guarding and distance <= spacing+.17:
				if bout.focus.rig.state == 'guard': action = F.LOW
				elif arm in [2,3]: action = F.COMMITTED
				else: action = F.HIGH
		if hostile and (hostile.intent == F.LOW or (hostile.rig.attack == F.LOW and hostile.rig.state == 'swing' and not hostile.rig.spent)):
			movement = -at.direction_to(hostile.position)
			action = 0
		bout.simulate(DT,movement,action,guarding)
	return 7800

func route_matrix() -> void:
	for kind in Beyond.Cases.CASES:
		for style in 3:
			var bout := open(kind,style)
			var results := []
			bout.finished.connect(func(result: String, coins: int): results.append([result,coins]))
			check(not bout.interact(),'out-of-reach station '+kind)
			var ticks := alternate_route(bout)
			print('alternate %s class=%d result=%s seconds=%.2f hp=%d phase=%d stations=%s' %
				[kind,style,bout.result,ticks*DT,bout.hero.rig.hp,bout.phase,bout.secured])
			if bout.result != 'counterplay': print(bout.hero.position,bout.hero.rig.state,bout.foes[0].position,bout._station_index(),bout.state)
			check(bout.result == 'counterplay','counterplay %s/%d' % [kind,style])
			check(bout.secured.count(true) == 3,'all three stations used '+kind)
			check(results.is_empty(),'held result waits for confirmation')
			bout.exit()
			bout.exit()
			check(results == [['counterplay',bout.spec.coins]],'one confirmed counterplay signal')
			bout.free()
			for arm in Beyond.Bout.Smith.NAMES.size():
				bout = open(kind,style,arm)
				ticks = arms_route(bout)
				print('arms %s class=%d arm=%d result=%s seconds=%.2f hp=%d foe=%d phase=%d' %
					[kind,style,arm,bout.result,ticks*DT,bout.hero.rig.hp,bout.focus.rig.hp,bout.phase])
				check(bout.result == 'arms','arms %s/%d/%d' % [kind,style,arm])
				if kind == 'zmeu': check(bout.phase == 3 and bout.foes[0].rig.hp > 0,'guardian yields alive in phase three')
				bout.free()

func weapon_contacts() -> void:
	var bout := open('ledger',1)
	bout.beat = 99.
	for foe in bout.foes: foe.rig.walk_speed = 0.
	place(bout.hero,Vector3.ZERO)
	place(bout.foes[0],Vector3(3.2,0,0))
	place(bout.foes[1],Vector3(-4.,0,0))
	var hp := bout.foes[0].rig.hp
	advance(bout,1.6,Vector3.ZERO,F.HIGH)
	check(bout.foes[0].rig.hp == hp,'a distant blade misses')
	advance(bout,.53,Vector3.ZERO,F.SHOT)
	check(bout.arrow.visible and bout.foes[0].rig.hp == hp,'arrow visibly travels before impact')
	place(bout.foes[0],Vector3(3.2,0,1.8))
	advance(bout,.6)
	check(not bout.arrow.visible and bout.foes[0].rig.hp == hp,'stepping aside makes the arrow miss')
	place(bout.foes[0],Vector3(1.43,0,0))
	advance(bout,.40,Vector3.ZERO,F.HIGH)
	check(bout.foes[0].rig.state == 'guard' and bout.foes[0].rig.hp == hp,'keeper reacts before the raised blade lands')
	advance(bout,1.25)
	place(bout.foes[0],Vector3(1.13,0,0))
	advance(bout,1.05,Vector3.ZERO,F.LOW)
	check(bout.foes[0].rig.hp < hp,'low cut lands on the recovering keeper')
	bout.free()

func group_control() -> void:
	var bout := open('ledger')
	var told := [false,false]
	var overlap := false
	var crowded := false
	for i in 1800:
		var movement := Vector3(cos(TAU*i/1020.),0,sin(TAU*i/1020.)) if i < 980 else Vector3.ZERO
		bout.simulate(DT,movement,0,true)
		var a := bout.foes[0]
		var b := bout.foes[1]
		told[0] = told[0] or a.ring.visible
		told[1] = told[1] or b.ring.visible
		overlap = overlap or (a.intent != 0 or a.rig.live()) and (b.intent != 0 or b.rig.live())
		crowded = crowded or a.position.distance_to(b.position) < Bout.SPACE-.005
	check(not overlap and not crowded and told == [true,true],'group takes turns, with room between combatants and tells for both weapons')
	bout.free()

func stroke_contacts() -> void:
	var bout := open('sluice',2)
	var hp := bout.hero.rig.hp
	place(bout.hero,Vector3(-3.85,0,2.))
	bout.stroke.start(Bout.Strokes.Pattern.CHANNEL,bout.hero.position)
	advance(bout,.8)
	check(bout.hero.rig.hp == hp and not bout.secured[0],'marked floor is safe until release')
	advance(bout,.55,Vector3.ZERO,F.WARD)
	check(hp-bout.hero.rig.hp == 4 and bout.hero.rig.ward_left == 0.,'ward absorbs the floor strike once on contact')
	check(bout.secured == [true,false,false],'only a struck pin breaks')
	bout.restart()
	check(not bout.stroke.active and bout.secured == [false,false,false] and bout.hero.rig.hp == hp,'retry restores resources and pins')
	place(bout.hero,Vector3(-3.85,0,2.))
	bout.stroke.start(Bout.Strokes.Pattern.CHANNEL,bout.hero.position)
	advance(bout,.72,Vector3.RIGHT)
	advance(bout,.56)
	check(bout.hero.rig.hp == hp and bout.secured[0],'sidestep leaves the fixed warning and the pin still breaks')
	bout.free()

	bout = open('zmeu')
	var target := bout.stations[0].position
	place(bout.hero,target+Vector3.BACK*.9)
	check(not bout.interact(),'guardian station waits for a survived stroke')
	bout.stroke.start(Bout.Strokes.Pattern.CROSS,bout.hero.position)
	advance(bout,1.55)
	check(not bout.phase_open and bout.hero.rig.hp < bout.hero.rig.max_hp,'taking a strike does not earn an opening')
	bout.restart()
	bout.stroke.start(Bout.Strokes.Pattern.RING,bout.hero.position)
	check(not bout.stroke.covers(Vector3.ZERO) and bout.stroke.covers(Vector3(2.4,0,0)) and not bout.stroke.covers(Vector3(3.6,0,0)),
		'ring has safe center and outside')
	bout.stroke.reset()
	bout.stroke.start(Bout.Strokes.Pattern.FORK,bout.hero.position)
	check(bout.stroke.covers(Vector3(1.1,0,0)) and not bout.stroke.covers(Vector3(2.2,0,0)),'fork leaves visible safe lanes')
	bout.free()

func recovery() -> void:
	var bout := open('ledger')
	var results := []
	bout.finished.connect(func(result: String, coins: int): results.append([result,coins]))
	place(bout.hero,bout.stations[0].position+Vector3.BACK*.8)
	check(bout.interact() and bout.secured[0],'take a file from interaction range')
	bout.hero.rig.hp = 0
	advance(bout,DT)
	check(bout.state == 'lost' and results.is_empty(),'defeat is recoverable and unpaid')
	bout.restart()
	check(not bout.secured.has(true) and bout.hero.rig.hp == bout.hero.rig.max_hp,'retry clears stations and restores life')
	bout.exit()
	bout.exit()
	check(results == [['retreat',0]],'retreat emits once and awards nothing')
	bout.free()
	var event := {'kind':'encounter','combat':{0:'ledger'},'counterplay_answers':{0:2}}
	check(Beyond.reward_for('beyond.pages',event,0) == 14 and Beyond.reward_for('beyond.pages',event,2) == 14,
		'arms and counterplay use the reward for the same bout')
	check(Beyond.reward_for('beyond.pages',event,1) == 0 and Beyond.reward_for('beyond.parley',{'kind':'encounter'},0) == 0,
		'noncombat and legacy answers retain their balance')

func hud_clearance() -> void:
	var bout := open('ledger')
	var camera := root.get_camera_3d()
	var right := bout.screen.foe_status.get_parent().get_parent() as Control
	var left := bout.screen.stats[0].get_parent().get_parent() as Control
	var foot := bout.screen.objective.get_parent().get_parent() as Control
	for pixels in [Vector2i(1280,720),Vector2i(960,540),Vector2i(1440,900)]:
		root.size=pixels
		await process_frame
		await process_frame
		var canvas := right.get_global_transform_with_canvas()
		var upper := maxf((canvas*Vector2(0,left.size.y)).y,(canvas*Vector2(0,right.size.y)).y)
		var lower := foot.get_global_transform_with_canvas().origin.y
		var extent: Vector2 = Bout.Stage.HALF
		for x in [-extent.x,extent.x]:
			for z in [-extent.y,extent.y]:
				var tell := camera.unproject_position(Vector3(x,2.4,z))
				var ground := camera.unproject_position(Vector3(x,0,z))
				check(tell.y>upper and ground.y<lower,'arena corner clears status and instructions at %s'%[pixels])
	bout.free()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or 'contacts' in args:
		weapon_contacts()
		stroke_contacts()
		hits_at_phase_floor()
		group_control()
		await hud_clearance()
		recovery()
	if args.is_empty() or 'routes' in args:
		route_matrix()
		mixed_guardian()
	print('Beyond encounters checks=%d failures=%d' % [checks,failures])
	quit(failures)

func hits_at_phase_floor() -> void:
	var bout := open('zmeu')
	var hero := bout.hero
	var foe := bout.foes[0]
	foe.rig.hp = Bout.PHASE_FLOORS[0]+1
	hero.rig.strike(F.QUICK)
	bout._hit(hero,foe,{'at':foe.position,'guard':false})
	check(bout.breaking and bout.pulse_next and foe.rig.hp == Bout.PHASE_FLOORS[0],
		'reaching the health floor queues the phase stroke')
	foe.rig.clock = .25
	bout._hit(hero,foe,{'at':foe.position,'guard':false},18)
	check(foe.rig.clock == .25 and foe.rig.hp == Bout.PHASE_FLOORS[0],
		'follow-up arrows cannot restart recoil while the floor waits for a stroke')
	advance(bout,.9)
	check(bout.stroke.active,'phase stroke starts after the floor without another melee attack')
	bout.free()

func mixed_guardian() -> void:
	var bout := open('zmeu',0,3)
	arms_route(bout,2)
	check(bout.phase == 2 and not bout.secured[0],'mace wins the first stage without securing the wedge')
	alternate_route(bout)
	check(bout.result == 'counterplay' and bout.secured == [false,true,true],
		'switching from arms to a mechanism preserves the earned finish')
	bout.free()
