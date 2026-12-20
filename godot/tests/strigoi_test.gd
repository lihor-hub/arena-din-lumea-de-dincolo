extends SceneTree

const Duel = preload("res://duel.gd")
const Fighter = preload("res://fighter.gd")
const Strigoi = preload("res://enemies/strigoi/combat.gd")
const DT := 1.0/120.0

var duel: Duel
var boss: Strigoi
var sounds: Array[String] = []
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	checks += 1
	if not ok:
		failures += 1

func mount(style: int, weapon := 0) -> void:
	if is_instance_valid(duel):
		duel.free()
	duel = Duel.new()
	duel.campaign = {"boss":1,"style":style,"arm":weapon}
	duel.cue.connect(func(event: String) -> void: sounds.append(event))
	root.add_child(duel)
	duel.set_physics_process(false)
	boss = duel.physical_boss

func place(gap: float, hero_x := -.8) -> void:
	duel.restart()
	duel.hero.reset(hero_x)
	duel.foe.reset(hero_x+gap)
	duel._camera(1.0)
	sounds.clear()

func step(move := 0.0, command := 0, rival := 0, guard := false) -> void:
	var ai := duel._opponent(DT) if rival < 0 else Vector3i(0,rival,0)
	duel.simulate(DT,move,command,guard,ai.x,ai.y,false)

func ticks(count: int, move := 0.0, rival := 0, guard := false) -> void:
	for i in count:
		step(move,0,rival,guard)

func run() -> void:
	if "--film" in OS.get_cmdline_user_args():
		await film()
		quit()
		return
	mount(0)
	if not is_instance_valid(boss):
		printerr("Register Strigoiul as story boss ID 1 in the private test copy.")
		duel.free()
		quit(1)
		return

	check(not duel.challenge.visible and not duel.foe.sword.visible and duel.foe.power.is_empty()
		and duel.foe.max_hp == 111, "Story ID 1 mounts an unarmed Strigoi at the original 111 HP")
	step(0,0,Fighter.COMMITTED,true)
	step(0,0,Fighter.POWER)
	ticks(100)
	check(duel.hero.hp == duel.hero.max_hp and not duel.foe.blocking() and sounds.is_empty(),
		"Legacy cuts and powers produce zero damage and blade cues")
	place(3.20)
	var initial := duel.foe.position.x
	for i in 300:
		step(0,0,-1)
		if boss.action != 0:
			break
	check(duel.foe.position.x < initial-.8 and boss.action == Strigoi.GRAB, "Stalking closes ground into grab range")
	ticks(120)
	check(duel.hero.hp == duel.hero.max_hp-Strigoi.GRAB_DAMAGE, "AI-selected grab reaches a stationary hero")
	place(1.10)
	ticks(48,0,-1)
	check(boss.action == Strigoi.CLAW, "Close-range AI chooses the raised claw")

	for style in 3:
		mount(style)
		place(1.10)
		step(0,0,Strigoi.CLAW)
		ticks(51)
		check(boss.claw_tell.visible and not boss.grab_tell.visible and duel.hero.hp == duel.hero.max_hp,
			"Class %d sees the claw tell before the active sweep" % style)
		ticks(73)
		check(duel.hero.hp == duel.hero.max_hp-Strigoi.CLAW_DAMAGE and sounds == ["strigoi_breath","impact"]
			and is_equal_approx(duel.hero.stamina,duel.hero.max_stamina),
			"Class %d takes one claw hit without breath drain or a blade cue" % style)

		place(1.45)
		step(0,0,Strigoi.GRAB)
		ticks(88)
		check(boss.grab_tell.visible and duel.hero.hp == duel.hero.max_hp
			and is_equal_approx(duel.hero.stamina,duel.hero.max_stamina),
			"Class %d sees the grab tell with full HP and breath through windup" % style)
		ticks(33)
		check(duel.hero.hp == duel.hero.max_hp-Strigoi.GRAB_DAMAGE and sounds == ["strigoi_breath","impact"]
			and is_equal_approx(duel.hero.stamina,duel.hero.max_stamina-Strigoi.DRAIN),
			"Class %d takes one grab hit and one breath drain" % style)
		ticks(130)
		check(sounds == ["strigoi_breath","impact"] and boss.action == 0 and not boss.grab_tell.visible,
			"Class %d sees the spent grab finish and clear" % style)

	place(1.10)
	step(0,0,Strigoi.CLAW)
	ticks(20)
	step(-1,Fighter.STEP)
	ticks(71)
	check(duel.hero.hp == duel.hero.max_hp and sounds == ["strigoi_breath"] and not boss.spent
		and boss.clock >= Strigoi.CLAW_TIME.x+Strigoi.CLAW_TIME.y,
		"Claw backstep makes a real miss with a recovery")
	mount(0,3)
	place(1.42)
	step(0,0,Strigoi.GRAB)
	var committed := boss.anchor
	ticks(47)
	step(-1,Fighter.STEP)
	ticks(61)
	check(boss.anchor == committed and duel.hero.hp == duel.hero.max_hp and sounds == ["strigoi_breath"]
		and not boss.spent and duel.hero.stamina > duel.hero.max_stamina-Fighter.STEP_COST,
		"Backstep escapes the locked grab without a hit or drain")
	ticks(60,1)
	step(0,Fighter.QUICK)
	ticks(44)
	check(duel.foe.hp < duel.foe.max_hp and sounds.has("impact"),
		"The shortest weapon can counter after the grab miss")

	mount(0)
	for attack in [Strigoi.CLAW,Strigoi.GRAB]:
		var trade := false
		var cut_tick := 38 if attack == Strigoi.CLAW else 71
		for offset in range(cut_tick-5,cut_tick+6):
			place(1.18 if attack == Strigoi.CLAW else 1.44)
			trade = trade_at(attack,offset)
			if trade:
				break
		check(trade,"Attack %d and the sword can both land on the same simulation tick" % attack)

	mount(2)
	place(1.40)
	step(0,Fighter.WARD,Strigoi.GRAB)
	ticks(135)
	check(duel.hero.hp == duel.hero.max_hp-ceili(Strigoi.GRAB_DAMAGE*.20)
		and is_equal_approx(duel.hero.stamina,duel.hero.max_stamina) and sounds == ["strigoi_breath","guard"],
		"A live ward absorbs the grab and prevents drain")
	place(1.05)
	ticks(22,0,0,true)
	step(0,0,Strigoi.CLAW,true)
	ticks(87,0,0,true)
	check(duel.hero.hp == duel.hero.max_hp and sounds == ["strigoi_breath","guard"] and boss.action == 0,
		"A blade intercepts the physical claw and cancels its follow-through")

	place(1.22,-Fighter.ARENA_EDGE)
	check(duel._opponent(DT) == Vector3i(1,0,0), "Corner AI backs off before issuing another attack")
	ticks(115,0,-1)
	check(duel.foe.position.x-duel.hero.position.x >= 2.20 and boss.action == 0
		and duel.hero.hp == duel.hero.max_hp, "Corner AI opens a safe inward exit")
	ticks(63,1,-1)
	check(duel.hero.position.x > -Fighter.ARENA_EDGE+.86 and duel.hero.hp == duel.hero.max_hp,
		"The corner player walks out alive")

	for guard in [false,true]:
		place(1.22,-Fighter.ARENA_EDGE)
		for i in 420:
			step(0,0,-1,guard)
			if sounds.has("strigoi_breath") and boss.action == 0: break
		check(sounds.has("strigoi_breath"), "Lingering at the wall draws a committed claw")
		check(sounds.has("guard") and duel.hero.hp == duel.hero.max_hp if guard
			else duel.hero.hp < duel.hero.max_hp, "The wall claw lands on idle and can be parried")

	place(1.42)
	step(0,0,Strigoi.GRAB)
	ticks(40)
	var paused_at := boss.clock
	paused = true
	check(boss.action == Strigoi.GRAB and not boss.grab_tell.visible and boss.live.x < 0,
		"Tree pause clears the live interval and hides the ground tell")
	paused = false
	duel.process_mode = Node.PROCESS_MODE_DISABLED
	check(boss.action == Strigoi.GRAB and not boss.grab_tell.visible and boss.live.x < 0,
		"Campaign pause disables contact with the commit intact")
	await process_frame
	duel.process_mode = Node.PROCESS_MODE_INHERIT
	check(boss.grab_tell.visible and boss.clock == paused_at and duel.hero.hp == duel.hero.max_hp,
		"Resuming restores the committed windup at the same time and HP")
	step(-1,Fighter.STEP)
	ticks(115)
	check(duel.hero.hp == duel.hero.max_hp, "The resumed grab can still be evaded")
	place(1.10)
	duel.foe.hp = 1
	step(0,Fighter.QUICK,Strigoi.CLAW)
	ticks(85)
	check(duel.finished and duel.foe.hp == 0 and boss.action == 0 and not boss.claw_tell.visible,
		"A lethal hero counter cancels the raised claw")
	place(1.40)
	duel.hero.hp = 1
	step(0,0,Strigoi.GRAB)
	ticks(140)
	check(duel.finished and duel.hero.hp == 0 and boss.action == 0 and not boss.grab_tell.visible,
		"Lethal grab clears contact and tell on defeat")
	var original_rig := duel.foe
	duel.restart()
	check(not duel.finished and duel.foe == original_rig and duel.hero.hp == duel.hero.max_hp
		and boss.anchor == Vector3.ZERO and boss.action == 0 and not boss.claw_tell.visible,
		"Retry keeps the original unarmed rig and resets all combat state")
	for style in 3:
		mount(style,3)
		play_through(duel)
		check(duel.finished and duel.foe.hp == 0 and duel.hero.hp > 0,
			"Class %d wins from the story spawn against live AI with the shortest melee weapon" % style)
	duel.free()
	print("Strigoi: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func trade_at(attack: int, offset: int) -> bool:
	for i in 135:
		var hp := Vector2i(duel.hero.hp,duel.foe.hp)
		step(0,Fighter.QUICK if i == offset else 0,attack if i == 0 else 0)
		if duel.hero.hp < hp.x and duel.foe.hp < hp.y:
			return true
	return false

static func play_through(bout: Duel) -> void:
	var controller: Strigoi = bout.physical_boss
	var fighter := bout.hero
	for tick in 3000:
		if bout.finished:
			return
		var ai := bout._opponent(DT)
		var gap := bout.foe.position.x-fighter.position.x
		var move := 1.0 if gap > 1.27 else 0.0
		var command := 0
		var threat := ai.y != 0 or (controller.action != 0 and
			controller.clock < controller.timing().x+controller.timing().y)
		if threat:
			move = -1.0
			if fighter.position.x > -Fighter.ARENA_EDGE+.8 and fighter.can_act(DT):
				if ai.y != 0 or controller.clock < .25:
					command = Fighter.STEP
		elif fighter.can_act(DT):
			if fighter.bow and gap >= 2.45 and fighter.bow_cooldown <= 0.0 and fighter.stamina >= Fighter.BOW_COST:
				command = Fighter.SHOT
			elif gap < 1.30 and fighter.stamina >= fighter.cut_cost(Fighter.QUICK):
				command = Fighter.QUICK
		bout.simulate(DT,move,command,false,ai.x,ai.y,false)

func film() -> void:
	mount(0)
	for scene in 3:
		place([1.10,3.05,1.42][scene])
		var attack := Strigoi.CLAW if scene == 0 else Strigoi.GRAB
		for frame in 36:
			for sample in 10:
				var tick := frame*10+sample
				var command := 0
				var move := 0.0
				if scene == 2:
					if tick == 68:
						move = -1.0
						command = Fighter.STEP
					elif tick >= 130 and tick < 165:
						move = 1.0
					elif tick == 165:
						command = Fighter.QUICK
				var rival := -1 if scene == 1 else (attack if tick == 20 else 0)
				step(move,command,rival)
				duel._camera(DT)
			await process_frame
	duel.free()
