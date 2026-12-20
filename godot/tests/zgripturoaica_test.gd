extends SceneTree

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Bird = preload('res://enemies/zgripturoaica/combat.gd')
const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Driver = preload('res://tests/duel_driver.gd')
const DT := 1.0/120.0

var duel: Duel
var bird: Bird
var failures := 0
var checks := 0
var cues: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print(('PASS ' if ok else 'FAIL ')+label)
	if not ok: failures += 1

func mount(style: int, weapon := 0) -> void:
	if is_instance_valid(duel): duel.free()
	duel = Duel.new()
	duel.campaign = {'boss':4,'style':style,'arm':weapon}
	duel.cue.connect(func(event: String) -> void: cues.append(event))
	root.add_child(duel)
	duel.set_physics_process(false)
	bird = duel.physical_boss

func reset(gap: float, left := 0.0) -> void:
	duel.restart()
	duel.hero.reset(left)
	duel.foe.reset(left+gap)
	duel._camera(1.0)
	cues.clear()

func step(move := 0.0, command := 0, rival := 0, auto := false) -> void:
	var ai := duel._opponent(DT) if auto else Vector3i(0,rival,0)
	duel.simulate(DT,move,command,false,ai.x,ai.y,ai.z != 0)
	duel._camera(DT)

func ticks(count: int, move := 0.0, auto := false) -> void:
	for i in count: step(move,0,0,auto)

func run() -> void:
	if '--story' in OS.get_cmdline_user_args():
		await story_path()
		print('Zgripțuroaica story: %d checks, %d failures' % [checks,failures])
		quit(1 if failures else 0)
		return
	mount(0)
	if not is_instance_valid(bird):
		push_error('Register boss 4 in this private test copy')
		quit(1)
		return
	if '--film' in OS.get_cmdline_user_args():
		await film()
		quit()
		return
	for style in 3:
		mount(style)
		reset(2.49,-1.30)
		check(not duel.challenge.visible and not duel.foe.sword.visible and duel.foe.power.is_empty()
			and duel.foe.max_hp == 149, 'Class %d enters story boss 4 with its original HP' % style)
		step(0,0,Fighter.COMMITTED)
		duel.simulate(DT,0,0,false,0,Fighter.POWER,true)
		ticks(160)
		check(duel.hero.hp == duel.hero.max_hp and not duel.foe.blocking() and cues.is_empty(),
			'Class %d sees no sword strikes, old powers or boss guard' % style)

		step(0,0,Bird.SWOOP)
		var launch := duel.foe.position.x
		var mark := bird.warning.global_position
		ticks(72)
		check(bird.warning.visible and bird.swoop_marks.visible and not bird.rake_marks.visible
			and is_equal_approx(duel.foe.position.x,launch) and duel.hero.hp == duel.hero.max_hp,
			'Class %d sees the fixed dive tell before travel and damage' % style)
		ticks(61)
		check(duel.hero.hp == duel.hero.max_hp-26 and cues == ['zgrip_wings','impact'],
			'Class %d takes one hit from the moving talons' % style)
		ticks(28)
		check(bird.warning.global_position == mark and is_zero_approx(duel.foe.position.y)
			and bird.status() == 'La pământ · Lovește!' and not bird.warning.visible,
			'Class %d sees the marked flight end in grounded recovery' % style)
		ticks(140)
		check(duel.hero.hp == duel.hero.max_hp-26 and bird.action == 0,
			'Class %d sees the spent dive clear without another hit' % style)

		reset(2.52,-1.17)
		step(0,0,Bird.SWOOP)
		var aim := bird.strike_x
		ticks(46)
		step(-1,Fighter.STEP)
		ticks(102)
		check(bird.strike_x == aim and not bird.flared and duel.hero.hp == duel.hero.max_hp,
			'Class %d backsteps out of the committed dive' % style)
		var counter := Fighter.SHOT if style == 1 else Fighter.QUICK
		if style != 1: ticks(38,1.0)
		step(0,counter)
		ticks(71)
		check(duel.foe.hp < duel.foe.max_hp, 'Class %d hits the grounded bird during recovery' % style)

	mount(0)
	reset(1.24,-.62)
	step(0,0,Bird.RAKE)
	ticks(48)
	check(bird.warning.visible and bird.rake_marks.visible and not bird.swoop_marks.visible
		and duel.hero.hp == duel.hero.max_hp and is_zero_approx(duel.foe.position.y),
		'The planted rake exposes a distinct ground and lifted-toe warning')
	ticks(130)
	check(duel.hero.hp == duel.hero.max_hp-18 and cues == ['zgrip_wings','impact'], 'One visible rake hits once')
	reset(1.27,-.63)
	step(0,0,Bird.RAKE)
	ticks(18)
	step(-1,Fighter.STEP)
	ticks(88)
	check(duel.hero.hp == duel.hero.max_hp and cues == ['zgrip_wings'], 'Backstep makes the planted rake miss')
	ticks(34,1.0)
	step(0,Fighter.QUICK)
	ticks(36)
	check(duel.foe.hp < duel.foe.max_hp, 'Close counter after the missed rake')

	reset(1.22,-Fighter.ARENA_EDGE)
	bird.pause = 0.0
	check(duel._opponent(DT) == Vector3i(1,0,0), 'Corner AI moves away before attacking')
	ticks(98,0.0,true)
	check(bird.action == Bird.SWOOP and bird.launch_x-duel.hero.position.x >= Bird.CORNER_GAP,
		'Corner retreat opens room for a dive with an inward dodge')
	ticks(27)
	step(1,Fighter.STEP)
	ticks(80,1.0)
	check(bird.flared and duel.hero.hp == duel.hero.max_hp, 'Moving inward at the wall makes the bird flare')
	ticks(65)
	check(is_zero_approx(duel.foe.position.y) and not bird.warning.visible,
		'The braked dive visibly lands and clears the warning')

	reset(2.48,-1.0)
	step(0,0,Bird.SWOOP)
	ticks(70)
	var frozen := bird.clock
	duel.set_physics_process(true)
	paused = true
	await create_timer(.11,true,false,true).timeout
	paused = false
	duel.set_physics_process(false)
	check(bird.clock == frozen and duel.hero.hp == duel.hero.max_hp, 'Pause freezes a committed tell')
	duel.hero.hp = 1
	ticks(90)
	check(duel.finished and duel.hero.hp == 0 and bird.action == 0 and bird.hit_window.x < 0
		and not bird.warning.visible and not bird.scuffs.visible, 'Lethal contact clears the live state')
	ticks(70)
	check(is_zero_approx(duel.foe.position.y), 'The bird settles after a midair finish')
	var rig := duel.foe
	duel.restart()
	check(duel.foe == rig and duel.hero.hp == duel.hero.max_hp and bird.prior.is_empty()
		and bird.strike_x == 0.0 and not duel.finished, 'Retry resets contact, geometry and health')
	ticks(120,0.0,true)
	check(bird.action == Bird.SWOOP and bird.warning.visible, 'Retry reaches a fresh dive through the real AI')

	reset(1.22,-.61)
	duel.foe.hp = 1
	step(0,Fighter.QUICK,Bird.RAKE)
	ticks(100)
	check(duel.finished and duel.foe.hp == 0 and duel.hero.hp == duel.hero.max_hp and bird.action == 0
		and not bird.warning.visible, 'A real lethal cut interrupts the rake windup cleanly')
	var traded := false
	for timing in range(25,75):
		reset(1.25,-.62)
		step(0,0,Bird.RAKE)
		ticks(timing)
		step(0,Fighter.QUICK)
		for tick in 45:
			var before := Vector2i(duel.hero.hp,duel.foe.hp)
			step()
			if duel.hero.hp < before.x and duel.foe.hp < before.y:
				traded = true
				break
		if traded: break
	check(traded, 'The same simulation tick can resolve both talon and sword contact')

	mount(0,3)
	reset(1.24,-.62)
	step(0,0,Bird.RAKE)
	ticks(18)
	step(-1,Fighter.STEP)
	ticks(86)
	ticks(35,1.0)
	step(0,Fighter.QUICK)
	ticks(44)
	check(duel.foe.hp < duel.foe.max_hp and duel.hero.hp == duel.hero.max_hp,
		'The shortest weapon reaches the missed rake recovery')
	duel.free()
	print('Zgripțuroaica: %d checks, %d failures' % [checks,failures])
	quit(1 if failures else 0)

func story_path() -> void:
	var game := Game.new()
	game.slot = 'user://zgripturoaica-nest-legacy.json'
	root.add_child(game)
	game._toggle_sound()
	var legacy := Journey.new()
	legacy.data.q = 12
	legacy.data.clue = true
	for q in range(12):
		var task: Dictionary = Journey.Tale.STEPS[q]
		if task.has('boss'): legacy.data.gold += 25
		if task.has('choices'): legacy.data.choices[str(q)] = 0
	legacy.data.x = Journey.SITES.nest.x
	legacy.data.z = Journey.SITES.nest.z
	for field in ['eve','vow','arc','decisions']: legacy.data.erase(field)
	var file := FileAccess.open(game.slot,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy.data))
	file.close()
	var loaded: bool = game.story.resume(game.slot) and game.story.task().get('boss') == 4
	check(loaded,'A legacy save resumes at Cuibul din Nori')
	if not loaded:
		game.free()
		return
	game._begin()
	game.valley.set_physics_process(false)
	game.valley.nearby = 'nest'
	game._interact()
	check(game.mode == 'dialogue','The nest opens its original dialogue')
	game._fight()
	duel = game.duel
	var mounted := duel.boss == 4 and is_instance_valid(duel.physical_boss)
	check(mounted,'Campaign mounts the physical bird')
	if not mounted:
		game.free()
		return
	duel.set_physics_process(false)
	step(0,0,Bird.SWOOP)
	ticks(42)
	var phase: float = duel.physical_boss.clock
	duel.set_physics_process(true)
	game._pause_duel()
	await create_timer(.11,true,false,true).timeout
	check(game.duel_paused and duel.physical_boss.clock == phase,'The campaign pause freezes a live tell')
	duel.set_physics_process(false)
	game._pause_duel()
	duel.restart()
	Driver.play(duel,1.70)
	check(duel.finished and duel.hero.hp > 0 and duel.foe.hp == 0, 'The story encounter can be won through its AI')
	check(game.story.data.q == 12, 'Progress waits for the result confirmation')
	ticks(60)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	duel._unhandled_key_input(enter)
	await process_frame
	await process_frame
	var restored := Journey.new()
	check(restored.resume(game.slot) and restored.data.q == 13 and restored.data.gold == legacy.data.gold+25
		and restored.task().get('speaker') == 'Ilinca', 'Confirmed victory saves the original reward and exchange')
	game.free()

func film() -> void:
	for scene in 3:
		reset(1.24 if scene == 2 else 2.49,-1.13 if scene != 2 else -.62)
		for frame in 30:
			for i in 10:
				var tick := frame*10+i
				var move := 1.0 if scene == 1 and tick in range(160,198) else 0.0
				var command := 0
				if scene == 1 and tick == 59:
					move = -1.0
					command = Fighter.STEP
				elif scene == 1 and tick == 198:
					command = Fighter.QUICK
				var rival := 0
				if tick == 13: rival = Bird.RAKE if scene == 2 else Bird.SWOOP
				step(move,command,rival)
			await process_frame
	duel.free()
