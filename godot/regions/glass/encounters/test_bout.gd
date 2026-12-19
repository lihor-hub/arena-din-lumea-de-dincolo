extends SceneTree
## godot --headless -s regions/glass/encounters/test_bout.gd [-- arms|routes|contacts]

const Glass = preload('res://regions/glass/encounters.gd')
const Bout = Glass.Bout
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
	var bout: Bout = Glass.make_bout('', {'style':style, 'arm':arm, 'skills':[0,0,0]}, kind)
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	return bout

func place(unit: Node3D, at: Vector3) -> void:
	unit.position = at
	unit.rig.pose(0.)
	unit.rig.remember()

func advance(bout: Bout, duration: float, move := Vector3.ZERO, command := 0, guard := false) -> void:
	for i in roundi(duration/DT):
		bout.simulate(DT, move, command if i == 0 else 0, guard)

static func arms_route(bout: Bout) -> float:
	var elapsed := 0.
	for i in 9600:
		if bout.state != 'play': break
		var foe := bout.focus
		var rig := bout.hero.rig
		var offset := foe.position-bout.hero.position
		var range_to := offset.length()
		var arm: int = bout.equipment.get('arm', 0)
		var reach := 1.73 if arm == 4 else 1.45
		var spacing := reach-.29 if arm == 4 else 1.16
		var movement := offset.normalized() if range_to > spacing+.07 else Vector3.ZERO
		var hostile := bout.attacker
		var guarding := hostile != null and hostile.intent != F.LOW and (hostile.intent != 0 or (
			hostile.rig.state == 'swing' and hostile.rig.attack != F.LOW and hostile.rig.clock < hostile.rig.timing().x+hostile.rig.timing().y))
		if range_to < spacing: movement = -offset.normalized()
		if bout.rays and bout.rays.active:
			movement = avoid_ray(bout, foe.position)
			bout.simulate(DT, movement)
			elapsed += DT
			continue
		var action := 0
		if rig.can_act(DT):
			if bout.style == 2 and rig.max_hp-rig.hp >= 29 and bout.gift_rest <= 0. and rig.mana >= 35:
				action = Bout.GIFT
			elif not guarding and (not bout.rays or bout.rays.open_for > .65):
				if bout.style == 1 and range_to > 2.8 and range_to < 5.2 and rig.bow_cooldown <= 0.:
					action = F.SHOT
				elif range_to <= reach and range_to >= spacing:
					if foe.rig.state == 'guard': action = F.LOW
					elif arm == 4: action = F.QUICK
					else: action = F.HIGH
		bout.simulate(DT, movement, action, guarding)
		elapsed += DT
	return elapsed

static func avoid_ray(bout: Bout, target: Vector3) -> Vector3:
	var ray := bout.rays
	var at := bout.hero.position
	var side := ray.axis.cross(Vector3.UP)
	var along := (at-ray.source).dot(ray.axis)
	if along < -.55 or along < ray.traveled-.63: return (target-at).normalized()
	var limit := Bout.GlassStage.HALF-Vector2(.16,.16)
	var best := at
	var score := INF
	for direction in [-1, 1]:
		var aim: Vector3 = at+side*(direction*1.29-(at-ray.source).dot(side))
		aim.x = clampf(aim.x, -limit.x, limit.x)
		aim.z = clampf(aim.z, -limit.y, limit.y)
		if absf((aim-ray.source).dot(side)) < .99: continue
		var next := aim.distance_to(at)+.22*aim.distance_to(target)
		if next < score:
			score = next
			best = aim
	return (best-at).limit_length(.75)

func arms_matrix() -> void:
	for kind in Glass.Cases.CASES:
		for style in 3:
			for arm in 5:
				var bout := open(kind, style, arm)
				var seconds := arms_route(bout)
				print('arms %s %d/%d %s %.2fs life=%d foe=%d' % [kind, style, arm, bout.result, seconds, bout.hero.rig.hp, bout.focus.rig.hp])
				check(bout.result == 'arms', 'arms %s %d/%d' % [kind, style, arm])
				bout.free()

static func pass_route(bout: Bout) -> float:
	var elapsed := 0.
	for i in 3600:
		if bout.state != 'play': break
		var target := bout.stations[int(bout.secured[0])].position
		var at := bout.hero.position
		var aim := target
		# Go around the pair and leave them behind when crossing with the rope.
		if not bout.secured[0] and at.x > -3.1: aim = Vector3(-3.9,0,2.4)
		elif bout.secured[0] and at.z < 1.65: aim = Vector3(-4.3,0,2.40)
		bout.interact()
		bout.simulate(DT, (aim-at).normalized())
		elapsed += DT
	return elapsed

static func mine_route(bout: Bout) -> float:
	var elapsed := 0.
	for i in 4800:
		if bout.state != 'play': break
		var at := bout.hero.position
		var foe := bout.foes[0]
		var pin := bout.stations[0].position
		var aim := pin+Vector3.BACK*.50
		var move := Vector3.ZERO
		if bout.opened:
			aim = bout.stations[1].position
			bout.interact()
		elif foe.intent or foe.rig.state == 'swing':
			# Wait for the hammer to lock its heading before sidestepping.
			aim = pin+Vector3.BACK*.50+Vector3.RIGHT*1.65
		if at.distance_to(aim) > .12: move = (aim-at).normalized()
		bout.simulate(DT, move)
		elapsed += DT
	return elapsed

static func mirror_route(bout: Bout) -> float:
	var elapsed := 0.
	for i in 7200:
		if bout.state != 'play': break
		var ray := bout.rays
		var at := bout.hero.position
		var target := bout.stations[ray.exposed if ray.exposed >= 0 else 0].position
		if ray.active:
			target = ray.sources[ray.order.back()]
		var offset := target-at
		var move := offset.normalized() if offset.length() > .84 else Vector3.ZERO
		if ray.active: move = avoid_ray(bout, target)
		bout.interact()
		bout.simulate(DT, move)
		elapsed += DT
	return elapsed

func alternate_routes() -> void:
	for style in 3:
		for kind in ['pass', 'mine', 'guardian']:
			var bout := open(kind, style)
			var results := []
			bout.finished.connect(func(result: String, coins: int): results.append([result, coins]))
			check(not bout.interact(), 'no early or distant interaction '+kind)
			var play: Callable = {'pass':pass_route, 'mine':mine_route, 'guardian':mirror_route}[kind]
			var seconds: float = play.call(bout)
			print('alternate %s %d %s %.2fs life=%d' % [kind, style, bout.result, seconds, bout.hero.rig.hp])
			check(bout.result == 'counterplay', 'alternate %s %d' % [kind, style])
			check(bout.phase == 3 if bout.rays else bout.foes.all(func(foe): return foe.rig.hp == foe.rig.max_hp), 'three reflected stages or no damage to foes')
			check(results.is_empty(), 'result does not pay before confirmation')
			bout.exit()
			bout.exit()
			check(results == [['counterplay',bout.spec.coins]], 'confirmation emits one result')
			bout.free()

func contacts() -> void:
	var bout := open('pass', 1)
	bout.beat = 99.
	for foe in bout.foes: foe.rig.walk_speed = 0.
	place(bout.hero, Vector3.ZERO)
	place(bout.foes[0], Vector3(3.2,0,0))
	place(bout.foes[1], Vector3(-4.,0,0))
	advance(bout, 1.6, Vector3.ZERO, F.HIGH)
	check(bout.foes[0].rig.hp == bout.foes[0].rig.max_hp and not bout.hero.rig.spent, 'far blade misses')
	advance(bout, .53, Vector3.ZERO, F.SHOT)
	check(bout.arrow.visible and bout.foes[0].rig.hp == bout.foes[0].rig.max_hp, 'arrow travels visibly before contact')
	place(bout.foes[0], Vector3(3.2,0,1.8))
	advance(bout, .6)
	check(not bout.arrow.visible and bout.foes[0].rig.hp == bout.foes[0].rig.max_hp, 'arrow misses after sidestep')
	bout.restart()
	bout.beat = 99.
	bout.foes[0].rig.walk_speed = 0.
	bout.foes[1].rig.walk_speed = 0.
	place(bout.hero, Vector3.ZERO)
	place(bout.foes[0], Vector3(1.43,0,0))
	advance(bout, .40, Vector3.ZERO, F.HIGH)
	check(bout.foes[0].rig.state == 'guard' and bout.foes[0].rig.hp == bout.foes[0].rig.max_hp, 'shield reacts to the advance of a real cut')
	advance(bout, 1.25)
	place(bout.foes[0], Vector3(1.13,0,0))
	advance(bout, 1.05, Vector3.ZERO, F.LOW)
	check(bout.foes[0].rig.hp < bout.foes[0].rig.max_hp, 'low cut lands under recovering guard')
	bout.free()

func defenses() -> void:
	var bout := open('pass', 2)
	for test in ['guard', 'ward', 'step']:
		bout.restart()
		bout.foes[1].rig.hp = 0
		place(bout.hero, Vector3.ZERO)
		place(bout.foes[0], Vector3(1.31,0,0))
		match test:
			'guard':
				advance(bout, .62, Vector3.ZERO, 0, true)
				check(bout.foes[0].ring.visible and bout.foes[0].intent==F.COMMITTED and bout.foes[0].tell.text.contains(bout.spec.riposte),'enemy tells the braced cut before it reaches the hero')
				advance(bout, 1.1, Vector3.ZERO, 0, true)
				check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.notice == 'Ai parat', 'guard catches the real blade')
			'ward':
				bout.foes[0].turn=1 # Ordinary cuts still spend the shield as before.
				advance(bout, .99, Vector3.ZERO, F.WARD)
				advance(bout, .75)
				var damage := bout.hero.rig.max_hp-bout.hero.rig.hp
				check(damage > 0 and damage < 7 and bout.hero.rig.ward_left == 0., 'ward spends protection only on contact')
			'step':
				advance(bout, .91)
				advance(bout, .76, Vector3.LEFT, F.STEP)
				check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.hero.position.x < -.45, 'directional step leaves the blade')
	bout.free()

func ray_contacts() -> void:
	var bout := open('guardian')
	bout.beat = 99.
	place(bout.hero, Vector3.ZERO)
	bout.rays.start(1, bout.hero.position)
	advance(bout, 1.10)
	check(bout.rays.paint.visible and not bout.rays.front.visible and bout.hero.rig.hp == bout.hero.rig.max_hp, 'warning stripe does zero damage')
	advance(bout, 1.60)
	check(bout.hero.rig.max_hp-bout.hero.rig.hp == 14 and bout.rays.exposed == 0, 'real swept sheet hits once, leaving a lit source')
	place(bout.hero, bout.stations[1].position)
	check(not bout.interact() and bout.phase == 1, 'a different mirror does not redirect the ray')
	bout.restart()
	bout.beat = 99.
	place(bout.hero, Vector3.ZERO)
	bout.rays.start(1, bout.hero.position)
	advance(bout, 1.05, bout.rays.axis.cross(Vector3.UP))
	advance(bout, 1.55)
	check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.rays.exposed == 0, 'leaving the visible stripe avoids the sheet')
	bout.restart()
	bout.beat = 99.
	var mirror := bout.stations[2].position
	place(bout.hero, mirror+Vector3.LEFT*1.5)
	advance(bout, 1.0, Vector3.RIGHT)
	var clearance := bout.hero.position.distance_to(mirror)
	check(clearance >= Bout.MIRROR_CLEARANCE-.001 and clearance <= Bout.RANGE, 'solid mirror stops movement with its handle in reach')
	bout.rays.open_for = 2.
	bout.rays.exposed = 2
	check(bout.interact() and bout.phase == 2, 'solid mirror can be turned from outside its footprint')
	bout.free()

func group_control() -> void:
	var bout := open('pass')
	var tell := [false, false]
	var overlap := false
	var crowded := false
	for i in 1800:
		var movement := Vector3(cos(TAU*i/1020.),0,sin(TAU*i/1020.)) if i < 980 else Vector3.ZERO
		bout.simulate(DT, movement, 0, true)
		var a := bout.foes[0]
		var b := bout.foes[1]
		tell[0] = tell[0] or a.ring.visible
		tell[1] = tell[1] or b.ring.visible
		overlap = overlap or (a.intent != 0 or a.rig.live()) and (b.intent != 0 or b.rig.live())
		crowded = crowded or a.position.distance_to(b.position) < Bout.SPACE-.005
	check(not overlap and not crowded and tell == [true,true], 'both opponents wind up independently with a single attack slot and body spacing')
	bout.free()

func recovery() -> void:
	var bout := open('pass')
	var results := []
	bout.finished.connect(func(result: String, coins: int): results.append([result, coins]))
	place(bout.hero, bout.stations[0].position)
	check(bout.interact() and bout.secured[0], 'near the ledge, take the rope')
	bout.hero.rig.hp = 0
	advance(bout, DT)
	check(bout.state == 'lost' and results.is_empty(), 'defeat is recoverable and unpaid')
	bout.restart()
	check(not bout.secured[0] and not bout.rope.visible and bout.hero.rig.hp == bout.hero.rig.max_hp, 'retry clears work and restores health')
	bout.exit()
	bout.exit()
	check(results == [['retreat',0]], 'retreat emits once and awards nothing')
	bout.free()

func payouts() -> void:
	var event := {'kind':'encounter', 'combat':{0:'guardian'}, 'counterplay_answers':{0:1}}
	var id := 'glass.guardian'
	check(Glass.reward_for(id,event,0) == 23 and Glass.reward_for(id,event,1) == 23,
		'arms and reflected finish get the same recorded payout')
	check(Glass.reward_for(id,event,2) == 0 and Glass.reward_for('glass.luca',{'kind':'encounter'},0) == 0,
		'a bypass or Luca’s rescue cannot collect a combat payout')
	check(Glass.make_bout('glass.luca',{}) == null and Glass.page('glass.luca',{}).speaker == 'Luca',
		'legacy mirror page remains noncombat')

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or 'contacts' in args:
		contacts()
		defenses()
		ray_contacts()
		group_control()
		recovery()
		payouts()
	if args.is_empty() or 'routes' in args: alternate_routes()
	if args.is_empty() or 'arms' in args: arms_matrix()
	print('Glass encounters checks=%d failures=%d' % [checks, failures])
	quit(failures)
