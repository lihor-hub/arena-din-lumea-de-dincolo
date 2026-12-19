extends SceneTree
## Run from the imported Godot project with a private XDG_DATA_HOME.

const Court = preload('res://regions/court/encounters.gd')
const Bout = Court.Bout
const Fighter = Bout.Fighter
const Journey = preload('res://journey.gd')
const DT := 1.0/120.0

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error('FAIL '+label)

func open_bout(kind: String, style := 0, arm := 0) -> Node3D:
	var data := Journey.new().data
	data.style = style
	data.arm = arm
	var bout := Court.make_bout('', data, kind)
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	return bout

func advance(bout: Node3D, time: float, movement := Vector3.ZERO, command := 0, guard := false) -> void:
	for i in roundi(time/DT):
		bout.simulate(DT, movement, command if i == 0 else 0, guard)

func place(unit: Node3D, at: Vector3, yaw := 0.0) -> void:
	unit.position = at
	unit.rotation.y = yaw
	unit.rig.pose(0.0)
	unit.rig.remember()

func strike_matrix() -> void:
	for style in 3:
		for arm in 5:
			var bout := open_bout('bell',style,arm)
			var foe = bout.foes[0]
			bout.turn_delay = 99
			foe.rig.walk_speed = 0.0
			place(bout.hero,Vector3.ZERO)
			place(foe,Vector3.RIGHT*3.1)
			advance(bout,1.35,Vector3.ZERO,Fighter.HIGH)
			check(foe.rig.hp == foe.rig.max_hp and not bout.hero.rig.spent,'out of reach %d/%d' % [style,arm])
			place(foe,Vector3.RIGHT*1.14)
			advance(bout,.82,Vector3.ZERO,Fighter.HIGH)
			var lost: int = foe.rig.max_hp-foe.rig.hp
			check(lost == bout.hero.rig.cut_damage() and bout.hero.rig.spent,'one physical high-cut contact %d/%d got %d' % [style,arm,lost])
			advance(bout,.8)
			check(foe.rig.max_hp-foe.rig.hp == lost,'same swing cannot damage twice %d/%d' % [style,arm])
			bout.free()
	print('Melee matrix: 15 class and forged-weapon combinations, contacts and whiffs')

func archer() -> void:
	var bout := open_bout('bell',1)
	var foe = bout.foes[0]
	bout.turn_delay = 99
	foe.rig.walk_speed = 0.0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*4)
	advance(bout,.5,Vector3.ZERO,Fighter.SHOT)
	check(bout.arrow.visible and foe.rig.hp == foe.rig.max_hp,'arrow in flight before contact')
	place(foe,Vector3(4,0,1.5))
	advance(bout,.4)
	check(not bout.arrow.visible and foe.rig.hp == foe.rig.max_hp,'sidestep causes a true arrow miss')
	advance(bout,1.4)
	place(foe,Vector3.RIGHT*4)
	place(bout.hero,Vector3.ZERO)
	advance(bout,.85,Vector3.ZERO,Fighter.SHOT)
	check(foe.rig.max_hp-foe.rig.hp == 18,'arrow hits at four metres')
	bout.free()

func defenses() -> void:
	var bout := open_bout('postern',2,3)
	var foe = bout.foes[0]
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.65)
	advance(bout,.84,Vector3.ZERO,0,true)
	check(foe.cut or foe.rig.state == 'swing','warden signals before contact')
	var before: int = bout.hero.rig.hp
	advance(bout,.93,Vector3.ZERO,0,true)
	check(bout.hero.rig.hp == before and bout.notice == 'Parat','held guard parries the overhead with actual blade contact')
	bout.restart()
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.15)
	advance(bout,1.05,Vector3.ZERO,Fighter.WARD)
	check(bout.hero.rig.ward_left > 0.0,'ward visibly active before contact')
	before = bout.hero.rig.hp
	advance(bout,.61)
	check(before-bout.hero.rig.hp in range(1,8) and bout.hero.rig.ward_left <= 0,'ward absorbs most of a real contact')
	bout.restart()
	bout.foes[1].rig.hp = 0
	place(bout.hero,Vector3.ZERO)
	place(foe,Vector3.RIGHT*1.15)
	advance(bout,1.04)
	before = bout.hero.rig.hp
	advance(bout,.66,Vector3.LEFT,Fighter.STEP)
	check(bout.hero.rig.hp == before and bout.hero.position.x < -.45,'continuous directional step escapes the attack')
	bout.free()

func group_control() -> void:
	for kind in ['postern','ledger']:
		var bout := open_bout(kind)
		var below := false
		var double_attack := false
		var windups := [false,false]
		for i in 1680:
			var direction := Vector3(sin(TAU*i/970.0),0,cos(TAU*i/970.0)) if i < 720 else Vector3.ZERO
			bout.simulate(DT,direction,0,true)
			var a = bout.foes[0]
			var b = bout.foes[1]
			var busy := int(a.cut != 0 or a.rig.live()) + int(b.cut != 0 or b.rig.live())
			double_attack = double_attack or busy > 1
			below = below or a.position.distance_to(b.position) < Bout.SPACE-.005
			windups[0] = windups[0] or a.ring.visible
			windups[1] = windups[1] or b.ring.visible
		check(not double_attack and not below and windups == [true,true],'both %s opponents attack in turns with collision spacing, tells' % kind)
		bout.free()

func guardian_counterplay() -> void:
	var bout := open_bout('bell',2)
	check(bout.find_children('*','Label3D',true,false).any(func(label): return label.text=='CLOPOTUL MORȚII'),'the stage labels the bell as Death, not Life')
	var foe = bout.foes[0]
	foe.rig.walk_speed = 0.0
	var before: int = bout.hero.rig.hp
	check(not bout.interact(),'guardian objectives cannot be picked up')
	for i in 2:
		var mark: Vector3 = bout.marks[i].position
		var origin := Vector3(0,0,-.8)
		var aim := (mark-origin).normalized()
		place(foe,origin)
		foe.rig.walk_speed = 0.0
		place(bout.hero,mark+aim*.86)
		foe.rig.begin('ready')
		var told := false
		for j in 690:
			bout.simulate(DT,Vector3.ZERO)
			if bout.lane.visible and bout.wave_left == 0:
				told = true
				break
		check(told and not bout.secured[i] and bout.hero.rig.hp == before,'phase %d telegraphs lane before any damage' % [i+1])
		advance(bout,1.77,aim.cross(Vector3.UP),Fighter.STEP)
		check(bout.secured[i] and not bout.marks[i].visible,'visible wave strikes zăvor %d' % i)
		check(bout.hero.rig.hp == before,'leaving fixed lane avoids all damage, phase %d' % [i+1])
		check(bout.phase == 2,'first smashed bolt raises guardian phase without resetting life')
		check(is_equal_approx(foe.rig.hp,foe.rig.max_hp),'broken bolt does not harm the guardian')
	var payouts: Array = []
	bout.finished.connect(func(result: String, coins: int) -> void: payouts.append([result,coins]))
	advance(bout,.75)
	place(bout.hero,bout.handoff.position)
	check(bout.handoff.visible and bout.interact() and bout.state == 'won','both locks open the end of the bow-free route')
	bout.exit()
	bout.exit()
	check(payouts == [['counterplay',25]],'successful nonlethal finish emits the reward once')
	bout.free()

func guardian_wave_contact() -> void:
	var bout := open_bout('bell')
	var foe = bout.foes[0]
	foe.rig.walk_speed = 0.0
	place(bout.hero,Vector3(0,0,3.8))
	advance(bout,1.58)
	check(bout.lane.visible and bout.hero.rig.hp == bout.hero.rig.max_hp,'winding lane alone deals zero')
	advance(bout,1.35)
	check(bout.hero.rig.max_hp-bout.hero.rig.hp == 26 and not bout.wave.visible,'one sweep across the body produces exactly one pulse hit')
	bout.free()

func counterplay_and_recovery() -> void:
	for kind in ['postern','ledger']:
		var bout := open_bout(kind)
		var payouts: Array = []
		bout.finished.connect(func(result: String,coins: int) -> void: payouts.append([result,coins]))
		check(not bout.interact(),'E out of reach')
		place(bout.hero,bout.marks[0].position)
		if kind == 'postern':
			check(not bout.interact(),'handover stays shut while the straja is ready')
			make_opening(bout,0)
		check(bout.interact() and not bout.interact() and not bout.secured[1],'first objective requires proximity and is single-use')
		bout.hero.rig.hp = 0
		advance(bout,DT)
		check(bout.state == 'lost' and payouts.is_empty(),'defeat emits no progression')
		bout.restart()
		check(bout.hero.rig.hp == bout.hero.rig.max_hp and bout.secured == [false,false] and bout.marks[0].visible,'retry restores resources and encounter props')
		place(bout.hero,bout.marks[0].position)
		if kind == 'postern': make_opening(bout,0)
		check(bout.interact(),'recovery restores first objective')
		place(bout.hero,bout.marks[1].position)
		if kind == 'postern': make_opening(bout,1)
		check(bout.interact(),'second objective is reachable')
		if kind == 'ledger':
			check(bout.handoff.visible and bout.state == 'play','copies must be delivered')
			place(bout.hero,bout.handoff.position)
			check(bout.interact(),'deliver copies')
		check(bout.result == 'counterplay','nonlethal result in '+kind)
		bout.exit()
		check(payouts == [['counterplay',bout.spec.coins]],'exact reward in '+kind)
		bout.free()
	var abandoned := open_bout('bell')
	var results: Array = []
	abandoned.finished.connect(func(result: String,coins: int) -> void: results.append([result,coins]))
	abandoned.exit()
	check(results == [['retreat',0]],'leaving an unfought match gives no progression')
	abandoned.free()

func make_opening(bout: Node3D, index: int) -> void:
	var mark = bout.marks[index]
	var foe = bout.foes[index]
	place(foe,mark.position+Vector3.BACK*1.35)
	foe.rig.begin('parried')

func armed_routes() -> void:
	# Drive the normal simulation from the opening positions. No teleports,
	# stat edits or forced contacts in these clear checks.
	for kind in ['postern','ledger','bell']:
		for style in 3:
			for arm in 5:
				var bout := open_bout(kind,style,arm)
				var elapsed := play_armed(bout)
				print('%s style=%d arm=%d result=%s hp=%d simulation=%.2fs' % [kind,style,arm,bout.result,bout.hero.rig.hp,elapsed])
				check(bout.result == 'arms','armed clear from opening positions %s/%d/%d' % [kind,style,arm])
				bout.free()

static func play_armed(bout: Node3D) -> float:
	var elapsed := 0.0
	var equipment: Dictionary = bout.get_meta('equipment')
	var arm := int(equipment.get('arm',0))
	var spacing: float = [1.23,1.20,1.16,1.11,1.49][arm]
	for i in 7200:
		if bout.state != 'play': break
		var target = bout.focus
		var offset: Vector3 = target.position-bout.hero.position
		var action := 0
		var movement := offset.normalized() if offset.length() > spacing else Vector3.ZERO
		var rig = bout.hero.rig
		var active = bout.attacker
		var guard := false
		if active != null and active == target:
			var cut: int = active.cut if active.cut > 0 else active.rig.attack
			var danger: bool = active.cut > 0 or (active.rig.state == 'swing' and not active.rig.spent and not active.rig.cut_recovering())
			guard = danger and cut != Fighter.LOW and offset.length() < 1.98
			if danger and cut == Fighter.LOW and offset.length() < 1.55:
				movement = -offset.normalized()
		if bout.key == 'bell' and bout.lane.visible:
			var side: Vector3 = bout.lane_direction.cross(Vector3.UP)
			var across: float = (bout.hero.position-bout.lane_from).dot(side)
			if absf(across) < 1.18:
				movement = side*(1.0 if across >= 0.0 else -1.0)
				var room: Vector3 = bout.hero.position+movement*1.6
				if absf(room.x) > Bout.Stage.HALF.x or absf(room.z) > Bout.Stage.HALF.y: movement *= -1
				action = Fighter.STEP
			else:
				movement = Vector3.ZERO
			guard = false
		elif rig.can_act(DT):
			if bout.style == 2 and rig.max_hp-rig.hp >= 30 and bout.gift_cooldown <= 0.0 and rig.mana >= 35:
				action = Bout.GIFT
			elif bout.style == 1 and offset.length() > 2.75 and rig.bow_cooldown <= 0.0:
				action = Fighter.SHOT
			elif offset.length() <= spacing+.17 and not guard and movement.dot(offset) >= 0.0:
				action = Fighter.LOW if target.rig.state == 'guard' else (Fighter.COMMITTED if arm in [2,3] else Fighter.HIGH)
		bout.simulate(DT,movement,action,guard)
		elapsed += DT
	return elapsed

func unarmed_group_routes() -> void:
	for kind in ['postern','ledger']:
		var bout := open_bout(kind,2)
		play_unarmed_group(bout)
		check(bout.result == 'counterplay','unarmed clear by walking, positioning and interacting in '+kind)
		check(bout.foes.all(func(foe): return foe.rig.hp == foe.rig.max_hp),'străjile leave unharmed in '+kind)
		bout.free()

static func play_unarmed_group(bout: Node3D) -> float:
	var route := [
		[Vector3(-4.9,0,2.48),false], [bout.marks[0].position,true],
		[Vector3(-3.35,0,-3.75),false], [Vector3(3.66,0,-3.75),false],
		[bout.marks[1].position,true],
	]
	if bout.key == 'ledger':
		route.append_array([[Vector3(4.9,0,2.85),false], [bout.handoff.position,true]])
	var leg := 0
	var elapsed := 0.0
	for i in 6000:
		if bout.state != 'play': break
		var offset: Vector3 = route[leg][0]-bout.hero.position
		var near := offset.length() < .97
		if near and (not route[leg][1] or (bout.approach_hint().begins_with('E ·') and bout.interact())):
			leg += 1
			if leg == route.size(): break
		var action := 0
		var rig = bout.hero.rig
		if rig.max_hp-rig.hp >= 30 and bout.gift_cooldown <= 0.0 and rig.mana >= 35 and rig.can_act(DT):
			action = Bout.GIFT
		bout.simulate(DT,Vector3.ZERO if near else offset.normalized(),action,near and bout.key == 'postern')
		elapsed += DT
	return elapsed

func run() -> void:
	strike_matrix()
	archer()
	defenses()
	group_control()
	guardian_counterplay()
	guardian_wave_contact()
	counterplay_and_recovery()
	armed_routes()
	unarmed_group_routes()
	print('Court encounter mechanics failures=',failures)
	quit(failures)
