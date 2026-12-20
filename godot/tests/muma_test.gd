extends SceneTree

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Muma = preload('res://enemies/muma/combat.gd')
const DT := 1.0/120.0

var duel: Duel
var muma: Muma
var errors := 0
var sounds: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok: errors += 1

func mount(style: int) -> void:
	if is_instance_valid(duel): duel.free()
	duel = Duel.new()
	duel.campaign = {'boss':2,'style':style}
	duel.cue.connect(func(event: String) -> void: sounds.append(event))
	root.add_child(duel)
	duel.set_physics_process(false)
	muma = duel.physical_boss

func reset(gap: float, left := 0.0) -> void:
	duel.restart()
	duel.hero.reset(left-gap*.5)
	duel.foe.reset(left+gap*.5)
	duel._camera(1.0)
	sounds.clear()

func step(move := 0.0, command := 0, rival := 0, guard := false) -> void:
	duel.simulate(DT,move,command,guard,0,rival,false)

func ticks(n: int, move := 0.0) -> void:
	for i in n: step(move)

func run() -> void:
	if '--film' in OS.get_cmdline_user_args():
		await film()
		quit()
		return
	for style in 3:
		mount(style)
		reset(2.35)
		check(not duel.challenge.visible and not duel.foe.sword.visible and duel.foe.power.is_empty(),
			'Class %d enters the unarmed encounter through the campaign API' % style)
		step(0,0,Fighter.COMMITTED)
		duel.simulate(DT,0,0,false,0,Fighter.POWER,true)
		ticks(210)
		check(duel.hero.hp == duel.hero.max_hp and not duel.foe.blocking() and sounds.is_empty(),
			'Class %d cannot receive a legacy cut, power or sword guard' % style)
		step(0,0,Muma.ROOT)
		var anchor := muma.root_at
		ticks(60)
		check(muma.crack.visible and not muma.roots.visible and duel.hero.hp == duel.hero.max_hp,
			'Class %d sees the ground tell before contact' % style)
		for i in 70:
			if duel.hero.hp < duel.hero.max_hp: break
			step()
		check(muma.root_crown.position.y >= .25 and muma.roots.visible,
			'Class %d sees the raised crown on the first damage frame' % style)
		check(muma.roots.visible and muma.roots.global_position.x == anchor.x
			and duel.hero.hp == duel.hero.max_hp-25 and sounds == ['muma_roots','impact'],
			'Class %d takes one hit from the visible root without blade cues' % style)
		ticks(135)
		check(duel.hero.hp == duel.hero.max_hp-25 and muma.action == 0 and not muma.roots.visible,
			'Class %d sees the spent root clear after recovery' % style)
		reset(2.20)
		step(0,0,Muma.ROOT)
		anchor = muma.root_at
		ticks(40)
		step(1,Fighter.STEP)
		ticks(84)
		check(muma.root_at == anchor and duel.hero.hp == duel.hero.max_hp,
			'Class %d steps clear of the committed root' % style)
		step(0,Fighter.QUICK)
		ticks(42)
		check(duel.foe.hp < duel.foe.max_hp and muma.action == Muma.ROOT and not muma.spent,
			'Class %d counters through the committed miss recovery' % style)

	mount(0)
	reset(1.22)
	step(0,0,Muma.RAKE)
	ticks(48)
	check(muma.fingers.visible and duel.hero.hp == duel.hero.max_hp,
		'Bark claws rise visibly before the close strike')
	ticks(100)
	check(duel.hero.hp == duel.hero.max_hp-19 and sounds == ['muma_roots','impact'],
		'The visible bark claw sweep hits once')
	reset(1.25)
	step(0,0,Muma.RAKE)
	ticks(15)
	step(-1,Fighter.STEP)
	ticks(124)
	check(duel.hero.hp == duel.hero.max_hp and sounds == ['muma_roots'], 'Backstep makes the claw strike miss')

	reset(2.30)
	duel.hero.hp = 1
	step(0,0,Muma.ROOT)
	ticks(125)
	check(duel.finished and duel.hero.hp == 0 and muma.action == 0 and not muma.crack.visible and not muma.roots.visible,
		'Defeat clears the committed attack and ground art')
	var frame := duel.foe
	duel.restart()
	check(duel.foe == frame and duel.hero.hp == duel.hero.max_hp and muma.root_at == Vector3.ZERO
		and not muma.fingers.visible and not duel.finished, 'Retry resets the attack and keeps the costumed rig')
	reset(1.22)
	duel.foe.hp = 1
	step(0,Fighter.QUICK,Muma.RAKE)
	ticks(95)
	check(duel.finished and duel.foe.hp == 0 and not muma.fingers.visible and muma.action == 0,
		'A lethal counter cancels the claw windup')

	reset(1.24,-3.22)
	muma.pause = 0.0
	check(duel._opponent(DT) == Vector3i(1,0,0), 'Corner AI backs off to create an inward escape')
	duel.hero.reset(-Fighter.ARENA_EDGE)
	duel.foe.reset(-Fighter.ARENA_EDGE+2.18)
	var ai := duel._opponent(DT)
	check(ai.y == Muma.ROOT and ai.z == 0, 'At corner spacing AI chooses a ground tell')
	step(0,0,ai.y)
	ticks(42)
	step(1,Fighter.STEP)
	ticks(95)
	check(duel.hero.hp == duel.hero.max_hp, 'Inward step evades the corner cast')
	duel.free()
	print('Muma failures: ',errors)
	quit(1 if errors else 0)

func film() -> void:
	mount(0)
	for scene in 3:
		reset(1.22 if scene == 2 else 2.2)
		var start := 0 if scene == 1 else 28
		var attack := Muma.RAKE if scene == 2 else Muma.ROOT
		for frame in 28:
			for j in 10:
				var tick := frame*10+j
				var command := Fighter.STEP if scene == 1 and tick == 41 else (Fighter.QUICK if scene == 1 and tick == 123 else 0)
				step(1.0 if command == Fighter.STEP else 0.0,command,attack if tick == start else 0)
				duel._camera(DT)
			await process_frame
	duel.free()
