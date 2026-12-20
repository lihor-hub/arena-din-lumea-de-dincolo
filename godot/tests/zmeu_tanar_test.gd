extends SceneTree

const Duel = preload("res://duel.gd")
const Fighter = preload("res://fighter.gd")
const Boss = preload("res://enemies/zmeu_tanar/combat.gd")
const DT := 1.0/120.0
const ID := 0
const CLOSE := Boss.CUT
const FAR := Boss.THRUST
const NEAR_GAP := 1.34
const FAR_GAP := 1.85

var duel: Duel
var boss: Boss
var failures := 0
var checks := 0
var impacts := 0

func _initialize() -> void:
	run.call_deferred()

func mount(style: int, arm := 0) -> void:
	if is_instance_valid(duel): duel.free()
	duel = Duel.new()
	duel.campaign = {"boss":ID,"style":style,"arm":arm}
	duel.cue.connect(func(event: String) -> void:
		if event == "impact": impacts += 1)
	root.add_child(duel)
	duel.set_physics_process(false)
	boss = duel.physical_boss as Boss

func check(passed: bool, label: String) -> void:
	checks += 1
	print(("PASS " if passed else "FAIL ")+label)
	if not passed: failures += 1

func reset(gap: float, left := 0.0) -> void:
	duel.restart()
	duel.hero.reset(left-gap*.5)
	duel.foe.reset(left+gap*.5)
	duel._camera(1.0)
	impacts = 0

func step(move := 0.0, command := 0, rival := 0, guard := false) -> void:
	duel.simulate(DT,move,command,guard,0,rival,false)

func ticks(count: int, move := 0.0, guard := false) -> void:
	for i in count: step(move,0,0,guard)

func wait_phase(at: float) -> void:
	for i in 420:
		if not boss.action or boss.clock >= at: break
		step()

func active_tell() -> Node3D:
	return boss.cut_tell if boss.action == CLOSE else boss.thrust_tell

func hits_and_misses(pattern: int, gap: float, damage: int) -> void:
	reset(gap)
	step(0,0,pattern)
	var t := boss.timing()
	var tell := active_tell()
	var anchor := tell.global_position
	wait_phase(t.x-.12)
	check(boss.action == pattern and tell.visible and duel.hero.hp == duel.hero.max_hp,
		"Pattern %d shows the ground cue before any damage" % pattern)
	wait_phase(t.x+t.y+.05)
	check(duel.hero.hp == duel.hero.max_hp-damage and impacts == 1 and not tell.visible,
		"Pattern %d hits with visible geometry once (loss %d)" % [pattern,duel.hero.max_hp-duel.hero.hp])
	ticks(200)
	check(boss.action == 0 and duel.hero.hp == duel.hero.max_hp-damage and not tell.visible,
		"Pattern %d finishes and clears its active interval" % pattern)

	reset(gap)
	step(0,0,pattern)
	wait_phase(t.x-.30)
	step(-1,Fighter.STEP)
	wait_phase(t.x+t.y+.03)
	check(duel.hero.hp == duel.hero.max_hp and impacts == 0 and not boss.spent and tell.global_position == anchor,
		"Pattern %d misses a backstep without moving its commitment" % pattern)

func counter(style: int) -> void:
	mount(style,3)
	reset(NEAR_GAP)
	step(0,0,CLOSE)
	var t := boss.timing()
	wait_phase(t.x-.31)
	step(-1,Fighter.STEP)
	wait_phase(t.x+t.y+.02)
	var safe := duel.hero.hp == duel.hero.max_hp
	step(1,Fighter.STEP)
	ticks(52)
	step(0,Fighter.QUICK)
	ticks(40)
	check(safe and duel.foe.hp < duel.foe.max_hp,
		"Class %d counters recovery with the shortest melee loadout" % style)

func corner() -> void:
	reset(Duel.MIN_SPACE,-Fighter.ARENA_EDGE+Duel.MIN_SPACE*.5)
	boss.cooldown = 0.0
	check(boss.opponent(DT) == Vector3i(1,0,0),"AI opens a gap at the wall")
	for i in 180:
		var ai := boss.opponent(DT)
		duel.simulate(DT,0,0,false,ai.x,ai.y,false)
		if boss.action: break
	check(boss.action == FAR and is_equal_approx(duel.hero.position.x,-Fighter.ARENA_EDGE),
		"Wall spacing creates the long pattern")
	var t := boss.timing()
	wait_phase(t.x-.35)
	step(1,Fighter.STEP)
	wait_phase(t.x+t.y+.03)
	var gap := duel.foe.position.x-duel.hero.position.x
	check(duel.hero.hp == duel.hero.max_hp and gap < 1.35,
		"Inward step gets under the committed far contact at the wall (gap %.2f)" % gap)
	step(0,Fighter.QUICK)
	ticks(42)
	check(duel.foe.hp < duel.foe.max_hp,"Corner dodge leaves a melee counter")

func hit_during_commitment() -> void:
	reset(NEAR_GAP)
	step(0,Fighter.QUICK)
	ticks(22)
	step(0,0,CLOSE)
	ticks(28)
	check(duel.foe.hp < duel.foe.max_hp and boss.action == 0 and duel.foe.state == "stun",
		"A quick cut during the setup interrupts the tell")

	reset(NEAR_GAP)
	step(0,0,CLOSE)
	wait_phase(.31)
	step(0,Fighter.QUICK)
	wait_phase(.65)
	check(duel.foe.hp < duel.foe.max_hp and boss.action == CLOSE and boss.cut_tell.visible,
		"A quick cut damages a planted boss without erasing its tell")
	wait_phase(.98)
	check(duel.hero.hp < duel.hero.max_hp and boss.action == CLOSE,
		"The committed visible sword follows through after the hit")

func pause_cancel_retry() -> void:
	reset(NEAR_GAP)
	step(0,0,CLOSE)
	ticks(24)
	var tell := active_tell()
	var at := boss.clock
	duel.set_physics_process(true)
	paused = true
	for i in 6: await physics_frame
	check(boss.clock == at and tell.visible and duel.hero.hp == duel.hero.max_hp,
		"SceneTree pause freezes the visible commitment and contact clock")
	duel.set_physics_process(false)
	paused = false
	var rig := duel.foe
	duel.restart()
	check(boss.action == 0 and boss.window.x < 0 and not tell.visible and duel.foe == rig,
		"Retry during windup clears the cue and preserves the fighter")
	ticks(160)
	check(duel.hero.hp == duel.hero.max_hp and impacts == 0,"Retry has no delayed contact")

	reset(NEAR_GAP)
	duel.foe.hp = 1
	step(0,Fighter.QUICK,CLOSE)
	ticks(80)
	check(duel.finished and duel.foe.hp == 0 and duel.hero.hp == duel.hero.max_hp
		and boss.action == 0 and not tell.visible,"Lethal interruption cancels the visible windup")
	reset(NEAR_GAP)
	duel.hero.hp = 1
	step(0,0,CLOSE)
	ticks(180)
	check(duel.finished and duel.hero.hp == 0 and boss.action == 0 and boss.window.x < 0
		and not tell.visible,"Player defeat clears the active attack")
	duel.restart()
	check(not duel.finished and duel.hero.hp == duel.hero.max_hp and duel.foe.hp == duel.foe.max_hp
		and boss.action == 0 and boss.cooldown > 0.0,"Rematch restores health and controller cooldown")

func run() -> void:
	mount(0)
	if not is_instance_valid(boss):
		check(false,"Register this story ID in the test copy before running")
		quit(1)
		return
	if "--film" in OS.get_cmdline_user_args():
		await film()
		quit()
		return
	check(not duel.challenge.visible and not duel.foe.sword.visible and not duel.foe.attacks_enabled
		and duel.foe.power.is_empty() and duel.foe.max_hp == 92,
		"Story setup mounts original health and only the authored weapon")
	reset(NEAR_GAP)
	step(0,0,Fighter.COMMITTED)
	duel.simulate(DT,0,0,false,0,Fighter.POWER,true)
	ticks(160)
	check(impacts == 0 and not duel.foe.blocking() and boss.action == 0,
		"Legacy attack, power and guard commands cannot create contact")
	hits_and_misses(CLOSE,NEAR_GAP,19)
	hits_and_misses(FAR,FAR_GAP,13)
	for style in 3: counter(style)
	mount(0)
	corner()
	hit_during_commitment()
	await pause_cancel_retry()
	duel.free()
	var standalone := Duel.new()
	root.add_child(standalone)
	check(standalone.physical_boss == null and standalone.challenge.visible,
		"Standalone duel keeps its existing opening")
	standalone.free()
	print("Zmeu %d checks: %d / %d, failures: %d" % [ID,checks-failures,checks,failures])
	quit(1 if failures else 0)

func film() -> void:
	for scene in 3:
		reset(FAR_GAP if scene == 1 else NEAR_GAP)
		var pattern := FAR if scene == 1 else CLOSE
		var t := Boss.THRUST_TIME if scene == 1 else Boss.CUT_TIME
		var wind_tick := 20
		var dodge_tick := wind_tick+roundi((t.x-.31)/DT)
		var return_tick := wind_tick+roundi((t.x+t.y+.02)/DT)
		for frame in 36:
			for sub in 10:
				var tick := frame*10+sub
				var move := 0.0
				var command := 0
				if scene == 2:
					if tick == dodge_tick:
						move = -1.0
						command = Fighter.STEP
					elif tick == return_tick:
						move = 1.0
						command = Fighter.STEP
					elif tick == return_tick+53:
						command = Fighter.QUICK
				step(move,command,pattern if tick == wind_tick else 0)
				duel._camera(DT)
			await process_frame
	duel.free()
