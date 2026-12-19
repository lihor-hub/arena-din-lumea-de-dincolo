extends SceneTree
## godot --headless --path <private project> -s res://tests/contact_test.gd

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Hunt = preload('res://skirmish.gd')
const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
const Driver = preload('res://tests/duel_driver.gd')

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
	duel.campaign = {'boss':boss,'style':style}
	root.add_child(duel)
	duel.set_physics_process(false)
	return duel

func run() -> void:
	partial_contact()
	for hz in [30,60,120]:
		projectile_release(0,hz)
		projectile_release(3,hz)
		trade(hz)
	group_contact()
	policies()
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

func projectile_release(boss: int, hz: int) -> void:
	var duel := mount(boss,1)
	duel.hero.reset(-2.2)
	duel.foe.reset(2.2)
	var dt := 1.0/hz
	var shot: Node3D = duel.arrow if boss == 0 else duel.power_bolt
	var caster := duel.hero if boss == 0 else duel.foe
	var wind := Fighter.DRAW_TIME if boss == 0 else float(caster.power.timing.x)
	var speed := Duel.ARROW_SPEED if boss == 0 else float(caster.power.speed)
	var distance := Duel.ARROW_RANGE if boss == 0 else float(caster.power.range)
	var length := 0.0
	var launched := false
	for i in ceili((wind+.1)/dt):
		var before := caster.clock
		duel.simulate(dt,0,Fighter.SHOT if i == 0 and boss == 0 else 0,false,
			0,Fighter.POWER if i == 0 and boss != 0 else 0,false)
		if shot.visible:
			launched = true
			length = distance-(duel.arrow_left if boss == 0 else duel.power_left)
			check(absf(length-(before+dt-wind)*speed)<.0001 and length < dt*speed,
				'%d Hz: %s travels only after release (%.3f m)' % [hz,'arrow' if boss == 0 else 'spell',length])
			break
	check(launched and is_equal_approx(shot.global_basis.x.normalized().x,caster.facing),
		'%d Hz: %s flies along the release direction' % [hz,'arrow' if boss == 0 else 'spell'])
	duel.free()

func trade(hz: int) -> void:
	var duel := mount(0)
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

func policies() -> void:
	for boss in [1,3,5]:
		var duel := mount(boss)
		if boss != 1:
			Driver.play(duel,1.68,false)
			check(duel.finished and duel.foe.hp > 0 and duel.hero.hp == 0,
				'Boss %d defeats the repeated quick cut and ward policy' % boss)
			duel.restart()
		Driver.play(duel,1.51)
		check(duel.finished and duel.hero.hp > 0 and duel.ripostes_cleared > 0,
			'Boss %d can still be beaten with spacing and visible tells' % boss)
		duel.free()
