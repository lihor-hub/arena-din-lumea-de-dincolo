extends SceneTree
## godot --headless --path <private project> -s res://tests/contact_test.gd

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Hunt = preload('res://skirmish.gd')
const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
const Balaur = preload('res://enemies/balaur/combat.gd')
const Young = preload("res://enemies/zmeu_tanar/combat.gd")
const Elder = preload("res://enemies/zmeu_batran/combat.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print('%s %s' % ['PASS' if ok else 'FAIL',label])
	if not ok: failures += 1

func mount(boss: int, style := 0) -> Duel:
	var duel := Duel.new()
	duel.campaign = {"style":style}
	if boss >= 0: duel.campaign.boss = boss
	root.add_child(duel)
	duel.set_physics_process(false)
	return duel

func run() -> void:
	partial_contact()
	for hz in [30,60,120]:
		projectile_release(hz)
		breath_release(hz)
		trade(hz)
	group_contact()
	physical_trade_and_guard(0,Young.CUT,Young.CUT_TIME.x,1.34)
	physical_trade_and_guard(5,Elder.DROP,Elder.DROP_TIME.x,1.35)
	print('Contact checks: %d, failures: %d' % [checks,failures])
	quit(failures)

func segment(x: float, z := 0.0) -> Array[Vector3]:
	return [Vector3(x,1.10,z),Vector3(x,1.50,z)]

func hurt_at(fighter: Fighter, previous: float, current: float) -> void:
	fighter.last_hurt.clear()
	fighter.hurt.clear()
	for i in Fighter.RADII.size():
		fighter.last_hurt.append_array(segment(previous))
		fighter.hurt.append_array(segment(current))

func partial_contact() -> void:
	var duel := mount(0)
	var a := duel.hero
	var b := duel.foe
	a.strike(Fighter.QUICK)
	a.clock = a.timing().x+a.timing().y+.01
	a.steel_interval = Vector2(.0,.45)
	a.last_edge = segment(0)
	a.edge = segment(0)
	hurt_at(b,-1,2)
	var hit := Duel.contact(a,b)
	check(not a.live() and not hit.is_empty() and hit.fraction < .45,
		'Moving body enters the blade before its contact window closes inside the tick')
	a.steel_interval = Vector2(.55,.95)
	check(Duel.contact(a,b).is_empty(),'Crossing outside the active interval causes no hit')
	a.steel_interval = Vector2(0,1)
	a.last_edge = segment(-1)
	a.edge = segment(1)
	hurt_at(b,.65,.65)
	b.state = 'guard'
	b.guard_lift = 1.0
	b.last_edge = segment(-.38)
	b.edge = segment(-.30)
	b.steel_guard_from = .2
	hit = Duel.contact(a,b)
	check(hit.get('guard',false) and hit.fraction >= .2,
		'Raised moving steel intercepts before the body')
	b.steel_guard_from = .56
	hit = Duel.contact(a,b)
	check(not hit.is_empty() and not hit.guard and hit.fraction > .56,
		'Guard cannot retroactively intercept the earlier crossing')
	a.spent = true
	check(Duel.contact(a,b).is_empty(),'Spent attack cannot hit again')
	b.state = 'ready'
	hurt_at(b,-1,2)
	var projectile := segment(0)
	check(Duel._sweep(projectile,projectile,b,.028,Vector2(.6,1)).is_empty(),
		'Flight cannot hit a body that crossed before release')
	check(Duel._sweep(projectile,projectile,b,.028,Vector2(0,.1)).is_empty(),
		'Flight cannot hit a body that crosses after range expires')
	duel.free()

func projectile_release(hz: int) -> void:
	var duel := mount(0,1)
	duel.hero.reset(-2.2)
	duel.foe.reset(2.2)
	var dt := 1.0/hz
	var launched := false
	for i in ceili((Fighter.DRAW_TIME+.1)/dt):
		var before := duel.hero.clock
		duel.simulate(dt,0,Fighter.SHOT if i == 0 else 0,false,0,0,false)
		if duel.arrow.visible:
			launched = true
			var length := Duel.ARROW_RANGE-duel.arrow_left
			check(absf(length-(before+dt-Fighter.DRAW_TIME)*Duel.ARROW_SPEED)<.0001 and length < dt*Duel.ARROW_SPEED,
				"%d Hz: arrow travels only after release (%.3f m)" % [hz,length])
			break
	check(launched and is_equal_approx(duel.arrow.global_basis.x.normalized().x,duel.hero.facing),
		"%d Hz: arrow flies along the release direction" % hz)
	duel.free()

func breath_release(hz: int) -> void:
	var duel := mount(3)
	var balaur: Balaur = duel.physical_boss
	duel.hero.reset(-1.35)
	duel.foe.reset(1.35)
	var dt := 1.0/hz
	var wind := Balaur.BREATH_TIME.x
	var launched := false
	for i in ceili((wind+.1)/dt):
		var before := balaur.clock
		duel.simulate(dt,0,0,false,0,Balaur.BREATH if i == 0 else 0,false)
		if balaur.fire.visible:
			launched = true
			var fraction := (wind-before)/dt
			check(fraction>0 and fraction<=1 and is_equal_approx(balaur.hit_window.x,fraction)
				and duel.hero.hp == duel.hero.max_hp,
				"%d Hz: Balaur fire becomes active only within its launch tick" % hz)
			break
	check(launched,"%d Hz: the breath has a visible fire core" % hz)
	duel.free()

func trade(hz: int) -> void:
	var duel := mount(-1)
	duel.hero.reset(-.91)
	duel.foe.reset(.91)
	duel.hero.hp = 1
	duel.foe.hp = 1
	duel.foe.wind_scale = duel.hero.wind_scale
	for i in hz:
		var cut := Fighter.QUICK if i == 0 else 0
		duel.simulate(1.0/hz,0,cut,false,0,cut,false)
	check(duel.finished and duel.hero.hp == 0 and duel.foe.hp == 0,'%d Hz: both simultaneous lethal contacts survive resolution' % hz)
	duel.free()

func group_contact() -> void:
	var world := Valley.new()
	root.add_child(world)
	world.build(Journey.new())
	world.set_physics_process(false)
	world.active = true
	var hunt := Hunt.new()
	world.add_child(hunt)
	hunt.build(world)
	world.hero.global_position = world.ground.surface(hunt.foes[0].home+Vector3.LEFT*1.50)
	hunt.set_drawn(true)
	var hero := hunt.held
	var a := hunt.foes[0]
	var b := hunt.foes[1]
	var pack: Array[Hunt.Quarry] = [a,b]
	for foe in pack:
		foe.home = a.home
		foe.global_position = a.global_position
		foe.global_rotation.y = 0.0
		foe.rig.reset(0.0)
		foe.rig.wind_scale = hero.wind_scale
		foe.rig.strike(Fighter.QUICK)
		foe.engaged = true
		foe.timer = 3.0
	world.hero.global_rotation.y = 0.0
	hero.reset(hero.position.x)
	hero.strike(Fighter.QUICK)
	hero.hp = 1
	a.rig.hp = 1
	var b_hp := b.hp
	var cleared: Array[int] = []
	var retreat: Array[bool] = []
	var other_hp: Array[int] = []
	hunt.cleared.connect(func(id: int) -> void:
		cleared.append(id)
		other_hp.append(b.hp))
	hunt.retreated.connect(func() -> void: retreat.append(true))
	hunt.foes.reverse()
	for i in 120:
		hunt.simulate(1.0/120.0,Vector3.ZERO)
		if not hunt.drawn: break
	check(cleared == [a.id] and retreat == [true] and other_hp == [b_hp],
		'Group tick trades lethally and a swing spends once (cleared %s, retreats %s)' % [cleared,retreat])
	world.free()

func physical_trade_and_guard(boss: int, attack: int, wind: float, gap: float) -> void:
	var duel := mount(boss)
	const DT := 1.0/120.0
	duel.hero.reset(-gap/2)
	duel.foe.reset(gap/2)
	var blocked := false
	for i in 190:
		duel.simulate(DT,0,0,true,0,attack if i==0 else 0,false)
		blocked = blocked or duel.foe.state == "parried"
	check(blocked and duel.hero.hp == duel.hero.max_hp,"Boss %d attack meets a real blade guard" % boss)
	var traded := false
	for lag in range(roundi(wind/DT)-45,roundi(wind/DT)+16):
		duel.restart()
		duel.hero.reset(-gap/2)
		duel.foe.reset(gap/2)
		duel.hero.hp = 1
		duel.foe.hp = 1
		for i in 180:
			duel.simulate(DT,0,Fighter.QUICK if i==lag else 0,false,0,attack if i==0 else 0,false)
			if duel.finished: break
		if duel.hero.hp == 0 and duel.foe.hp == 0:
			traded = true
			break
	check(traded,"Boss %d simultaneous lethal hit resolves both contacts" % boss)
	duel.free()
