extends SceneTree

const Duel = preload('res://duel.gd')
const Journey = preload('res://journey.gd')
const Smith = preload('res://smith.gd')
const Fighter = preload('res://fighter.gd')
const Balaur = preload('res://enemies/balaur/combat.gd')
const DT := 1.0/120.0
const SHORTEST_ARM := 3

var duel: Duel
var balaur: Balaur
var checks := 0
var failures := 0
var cues: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print(('PASS ' if ok else 'FAIL ')+label)
	if not ok: failures += 1

func mount(style: int) -> void:
	if is_instance_valid(duel): duel.free()
	duel = Duel.new()
	duel.campaign = {'boss':3,'style':style,'arm':SHORTEST_ARM}
	duel.cue.connect(func(event: String) -> void: cues.append(event))
	root.add_child(duel)
	duel.set_physics_process(false)
	balaur = duel.physical_boss

func reset(gap: float, left := INF) -> void:
	duel.restart()
	var x := left if left != INF else -gap*.5
	duel.hero.reset(x)
	duel.foe.reset(x+gap)
	step()
	duel._camera(1.0)
	cues.clear()

func step(move := 0.0, command := 0, rival := 0, guard := false) -> void:
	duel.simulate(DT,move,command,guard,0,rival,false)

func ticks(count: int, move := 0.0) -> void:
	for i in count: step(move)

func ai_step(move := 0.0, action := 0) -> void:
	var ai := duel._opponent(DT)
	duel.simulate(DT,move,action,false,ai.x,ai.y,ai.z==1)

func counter() -> void:
	for i in 55:
		if duel.foe.position.x-duel.hero.position.x <= 1.19: break
		step(1)
	step(0,Fighter.QUICK)
	ticks(42)

func run() -> void:
	if '--story' in OS.get_cmdline_user_args():
		await story_run()
		print('Balaur story checks: %d failures: %d' % [checks,failures])
		quit(1 if failures else 0)
		return
	mount(0)
	if balaur == null:
		check(false,'Register story ID 3 in the personal runtime before this test')
		quit(1)
		return
	if '--film' in OS.get_cmdline_user_args():
		await film()
		quit()
		return
	check(duel.boss == 3 and not duel.challenge.visible and duel.foe.max_hp == 169
		and not duel.foe.sword.visible and not duel.foe.attacks_enabled and duel.foe.power.is_empty(),
		'Campaign boss 3 loads with original health and no stock weapon or power')
	step(0,0,Fighter.COMMITTED)
	duel.simulate(DT,0,0,false,0,Fighter.POWER,true)
	ticks(160)
	check(duel.hero.hp == duel.hero.max_hp and not duel.foe.blocking() and cues.is_empty(),
		'Legacy attacks and sword guard cannot leak into this encounter')

	for head in [0,2,1]:
		# Restore the rigs after the previous hit without resetting Balaur's head order.
		duel.hero.reset(-.625)
		duel.foe.reset(.625)
		step()
		cues.clear()
		var rest := balaur.art.heads[head].position
		step(0,0,Balaur.BITE)
		ticks(53)
		check(balaur.active_head == head and balaur.art.heads[head].position.distance_to(rest) > .25
			and balaur.art.jaws[head].rotation.z < -.75 and balaur.bite_marks.visible
			and duel.hero.hp == duel.hero.max_hp,'Head %d gives its own windup before any damage' % head)
		for other in 3:
			if other != head:
				check(absf(balaur.art.jaws[other].rotation.z) < .20,'Head %d holds while head %d bites' % [other,head])
		ticks(31)
		check(duel.hero.hp == duel.hero.max_hp-22 and cues == ['balaur_hiss','impact'],
			'Head %d lands one physical bite with no blade cue' % head)
		ticks(153)
		check(balaur.action == 0 and duel.hero.hp == duel.hero.max_hp-22,
			'Head %d recovers without dealing further damage' % head)

	for style in 3:
		mount(style)
		reset(1.27)
		step(0,0,Balaur.BITE)
		var bite_anchor := balaur.bite_target
		ticks(24)
		step(-1,Fighter.STEP)
		ticks(72)
		check(balaur.bite_target == bite_anchor and duel.hero.hp == duel.hero.max_hp,
			'Class %d backsteps out of the committed bite' % style)
		counter()
		check(duel.foe.hp < duel.foe.max_hp, 'Class %d punishes the bite with the shortest weapon' % style)

		reset(2.40)
		step(0,0,Balaur.BREATH)
		var target := balaur.landing
		ticks(45)
		check(balaur.fire_marks.visible and balaur.art.throat.visible and not balaur.fire.visible
			and duel.hero.hp == duel.hero.max_hp,'Class %d sees charge and ground tell before fire' % style)
		ticks(78)
		var fire_x := balaur.fire.global_position.x
		ticks(13)
		check(balaur.fire.visible and balaur.fire.global_position.x < fire_x
			and duel.hero.hp == duel.hero.max_hp,'Class %d sees the travelling front before damage' % style)
		ticks(130)
		check(duel.hero.hp == duel.hero.max_hp-27 and cues == ['balaur_hiss','impact'] and not balaur.fire.visible,
			'Class %d takes a single visible fire hit' % style)

		reset(2.40)
		step(0,0,Balaur.BREATH)
		ticks(55)
		step(1,Fighter.STEP)
		ticks(121)
		check(balaur.landing == target and duel.hero.hp == duel.hero.max_hp and not balaur.fire.visible,
			'Class %d steps under the fixed arc' % style)
		counter()
		check(duel.foe.hp < duel.foe.max_hp,'Class %d punishes the breath with the shortest weapon' % style)

	mount(0)
	reset(1.20)
	step(0,0,Balaur.BITE)
	ticks(45)
	step(0,Fighter.QUICK)
	var traded := false
	for i in 37:
		var hero_hp := duel.hero.hp
		var foe_hp := duel.foe.hp
		step()
		traded = traded or (duel.hero.hp < hero_hp and duel.foe.hp < foe_hp)
	check(traded,'Bite and mace contact resolve together on the same tick')

	reset(2.4)
	step(0,Fighter.WARD,Balaur.BREATH)
	ticks(196)
	check(duel.hero.hp == duel.hero.max_hp-6 and duel.hero.ward_left == 0.0,
		'A travelling breath consumes the existing magical ward')

	reset(2.4)
	step(0,0,Balaur.BREATH)
	ticks(126)
	var before := balaur.clock
	var fire_at := balaur.fire.global_position
	paused = true
	duel.set_physics_process(true)
	await create_timer(.11).timeout
	duel.set_physics_process(false)
	paused = false
	check(balaur.clock == before and balaur.fire.global_position == fire_at and balaur.fire.visible,
		'Pausing freezes the active attack and its projectile')
	balaur.cancel()
	balaur.cancel()
	ticks(85)
	check(balaur.action == 0 and not balaur.fire.visible and not balaur.fire_marks.visible
		and not balaur.art.throat.visible and duel.hero.hp == duel.hero.max_hp,
		'Repeated cancel clears the projectile, telegraph and contact')

	reset(2.4)
	duel.hero.hp = 1
	step(0,0,Balaur.BREATH)
	ticks(192)
	check(duel.finished and duel.hero.hp == 0 and balaur.action == 0 and not balaur.fire.visible,
		'Lethal fire clears the attack')
	var costume := balaur.art
	duel.restart()
	check(not duel.finished and duel.hero.hp == duel.hero.max_hp and duel.foe.hp == 169
		and balaur.art == costume and balaur.bite_order == 0 and balaur.landing == Vector3.ZERO
		and not balaur.fire.visible and not balaur.bite_marks.visible,
		'Retry reuses the rig and resets all attack state')

	reset(1.20)
	duel.foe.hp = 1
	step(0,Fighter.QUICK,Balaur.BITE)
	ticks(75)
	check(duel.finished and duel.foe.hp == 0 and duel.hero.hp == duel.hero.max_hp
		and balaur.action == 0 and not balaur.bite_marks.visible,'Lethal counter cancels bite windup')

	reset(1.20,-Fighter.ARENA_EDGE)
	check(duel._opponent(DT) == Vector3i(1,0,0),'Corner AI starts by yielding space')
	for i in 440:
		ai_step()
		if balaur.action != 0: break
	check(balaur.action == Balaur.BREATH and duel.foe.position.x-duel.hero.position.x >= 2.55,
		'Normal corner AI commits breath only once an inward route opens')
	ticks(48)
	step(1,Fighter.STEP)
	ticks(128)
	check(duel.hero.hp == duel.hero.max_hp,'An inward step escapes the live corner cast')
	counter()
	check(duel.foe.hp < duel.foe.max_hp,'The corner cast also allows a short-weapon counter')

	duel.free()
	print('Balaur checks: %d failures: %d' % [checks,failures])
	quit(1 if failures else 0)

func story_run() -> void:
	var game: Node = load('res://campaign.gd').new()
	root.add_child(game)
	if not game.muted: game._toggle_sound()
	game.slot = 'user://balaur-q14-test.json'
	var fixture := Journey.new()
	for i in 64:
		if fixture.data.q == 14: break
		fixture.advance(fixture.task().get('correct',0))
	check(fixture.data.q == 14 and Smith.choose(fixture.data,SHORTEST_ARM,true),
		'Build the ravine save through the existing story and forge ledgers')
	fixture.data.erase('eve')
	fixture.data.erase('vow')
	fixture.data.erase('arc')
	fixture.data.erase('decisions')
	var ravine: Vector3 = Journey.SITES.ravine
	if not fixture.save(ravine,game.slot) or not game.story.resume(game.slot):
		check(false,'Load a legacy-shaped story save at the ravine')
		game.free()
		return
	game._begin()
	game.valley.set_physics_process(false)
	game.valley.nearby = 'ravine'
	game._interact()
	check(game.mode == 'dialogue' and game.story.task().boss == 3, 'Loaded ravine objective opens its story dialogue')
	game._fight()
	duel = game.duel
	duel.set_physics_process(false)
	balaur = duel.physical_boss
	check(balaur is Balaur and not duel.challenge.visible,'Story fight enters Balaur through campaign registration')
	var dodged := false
	var attack := 0
	var read := {Balaur.BITE:0,Balaur.BREATH:0}
	for tick in 9600:
		if duel.finished: break
		var ai := duel._opponent(DT)
		var gap := duel.foe.position.x-duel.hero.position.x
		var move := 1.0 if gap > 1.19 else 0.0
		var command := 0
		if balaur.action == 0:
			attack = 0
			dodged = false
		elif balaur.action != attack:
			attack = balaur.action
			read[attack] += 1
		if attack != 0 and balaur.clock < balaur.timing().x+balaur.timing().y:
			move = 0.0
			if not dodged and balaur.clock >= .22 and duel.hero.can_act(DT):
				move = 1.0 if attack == Balaur.BREATH else -1.0
				command = Fighter.STEP
				dodged = true
		elif attack != 0 and gap <= 1.20 and duel.hero.can_act(DT):
			command = Fighter.QUICK
		duel.simulate(DT,move,command,false,ai.x,ai.y,false)
	print('Story bout HP %d:%d, bites %d, breaths %d' % [duel.hero.hp,duel.foe.hp,read[Balaur.BITE],read[Balaur.BREATH]])
	check(duel.finished and duel.foe.hp == 0 and duel.hero.hp > 0 and read[Balaur.BITE] > 0 and read[Balaur.BREATH] > 0,
		'Short-weapon play defeats normal AI after facing both patterns')
	if duel.finished and duel.hero.hp > 0:
		var gold: int = game.story.data.gold
		ticks(61)
		check(game.story.data.q == 14,'Victory waits for explicit confirmation')
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.pressed = true
		duel._unhandled_key_input(enter)
		await process_frame
		if game.mode == 'duel': await process_frame
		var reloaded := Journey.new()
		check(reloaded.resume(game.slot) and reloaded.data.q == 15 and reloaded.data.gold == gold+25,
			'Explicit confirmation saves the next objective and original reward')
	DirAccess.remove_absolute(game.slot)
	game.free()

func film() -> void:
	for scene in 5:
		print('Capture segment ',scene+1)
		reset(2.4 if scene < 2 else 1.23)
		if scene >= 3:
			balaur.bite_order = scene-2
		var attack := Balaur.BREATH if scene < 2 else Balaur.BITE
		var frames := 18 if scene < 4 else 14
		for frame in frames:
			for j in 15:
				var tick := frame*15+j
				var move := 0.0
				var command := 0
				if scene == 1:
					if tick == 70:
						move = 1.0
						command = Fighter.STEP
					elif tick > 185 and tick < 220 and duel.foe.position.x-duel.hero.position.x > 1.19:
						move = 1.0
					elif tick == 220:
						command = Fighter.QUICK
				if scene == 3:
					if tick == 37:
						move = -1.0
						command = Fighter.STEP
					elif tick > 109 and tick < 171 and duel.foe.position.x-duel.hero.position.x > 1.19:
						move = 1.0
					elif tick == 171:
						command = Fighter.QUICK
				step(move,command,attack if tick == 12 else 0)
				duel._camera(DT)
			await process_frame
	duel.free()
