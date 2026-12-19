extends SceneTree

const Hunt = preload('res://skirmish.gd')
const Valley = preload('res://valley.gd')
const Journey = preload('res://journey.gd')
const Fighter = preload('res://fighter.gd')
const Arsenal = preload('res://arsenal.gd')
const DT := 1.0/120.0

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error('FAIL '+label)

func advance(hunt: Node3D, time: float, movement := Vector3.ZERO, command := 0, guard := false) -> void:
	for i in roundi(time/DT):
		hunt.simulate(DT,movement,command if i == 0 else 0,guard)

func place(world: Node3D, at: Vector3, yaw := 0.0) -> void:
	world.hero.global_position = world.ground.surface(at)
	world.hero.global_rotation.y = yaw

func run() -> void:
	var world := Valley.new()
	var story := Journey.new()
	root.add_child(world)
	world.build(story)
	world.set_physics_process(false)
	world.active = true
	var hunt := Hunt.new()
	world.add_child(hunt)
	hunt.build(world)
	var hero := world.hero.body
	var original_sword := hero.sword.transform
	var sword_mesh := hero.sword.get_node('Sword') as Node3D
	var hero_damage := hero.damage
	var awards: Array[int] = []
	var retreats: Array[bool] = []
	hunt.cleared.connect(func(id: int) -> void: awards.append(id))
	hunt.retreated.connect(func() -> void: retreats.append(true))

	for foe in hunt.foes:
		var site: Vector3 = Journey.SITES[Hunt.QUARRIES[foe.id].site]
		check(Hunt._distance(foe.position,site) <= 7.0 and hunt._off_trail(foe.position) and world.can_walk(foe.position),'valid off-trail lair %s at %s' % [foe.title,foe.home])
		check(not foe.visible,'safe while sword is sheathed')
	var enemy := hunt.foes[0]
	place(world,enemy.home+Vector3.LEFT*1.35)
	hunt.simulate(DT,Vector3.ZERO,Fighter.QUICK)
	check(not enemy.engaged and not hunt.target(),'no engagement outside hunt')

	place(world,Journey.SITES.glade)
	check(hunt.set_drawn(true,{'talent':0,'arm':1}) and hero.sword.get_parent() == hero and sword_mesh.visible,'real sword drawn')
	check(hero.max_hp >= 160 and hero.max_stamina >= 138 and hero.damage.x == 21,'base and Smith bonuses')
	check(hunt.set_drawn(false,{},true) == false,'forced sheath')
	check(hero.sword.get_parent() == hero.chest and hero.sword.transform.is_equal_approx(original_sword) and not sword_mesh.visible and hero.damage == hero_damage,'sword transform, visibility and stats restored')
	hunt.set_drawn(true,{'talent':0,'arm':1})
	check(hero.damage.x == 21,'Smith bonuses apply once per draw')

	place(world,Journey.SITES.glade)
	var start := world.hero.global_position
	hunt.set_paused(true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	check(not hunt.handle_combat_event(key),'paused hunt leaves combat input to the menu')
	hunt.simulate(.1,Vector3.RIGHT,Fighter.QUICK)
	check(world.hero.global_position == start and hero.state == 'ready','pause freezes movement and swing')
	hunt.set_paused(false)
	hunt.simulate(DT,Vector3.ZERO,Fighter.STEP)
	check(hero.state == 'ready','step needs a direction')
	var stamina := hero.stamina
	advance(hunt,.36,Vector3.RIGHT,Fighter.STEP)
	var moved := Hunt._distance(start,world.hero.global_position)
	check(moved > .45 and moved < 1.4 and hero.stamina < stamina-12.0,'step pays stamina and moves continuously')
	advance(hunt,.12)
	advance(hunt,.55,Vector3.ZERO,Fighter.QUICK)
	check(hunt.notice == Hunt.MISS and enemy.hp == enemy.max_hp,'out of range swing whiffs')
	advance(hunt,.25)
	advance(hunt,.5,Vector3.ZERO,Fighter.WARD)
	check(hero.ward_left > 0.0 and hero.mana < hero.max_mana,'ward spends mana')

	place(world,enemy.home+Vector3.LEFT*1.46)
	enemy.timer = 6.0
	enemy.engaged = true
	advance(hunt,.09)
	check(hunt.target() == enemy and hunt.threat_name == 'Moroi de lut','nearby quarry exposed to HUD')
	check(hunt.set_drawn(false),'combat refuses voluntary sheath')
	var target_hp := enemy.hp
	var swing := Fighter.HIGH
	advance(hunt,.82,Vector3.ZERO,swing)
	check(enemy.hp < target_hp and enemy.hp >= target_hp-hero.damage.x-5,'swept high cut damages once')
	var fraction := float(hero.hp-25)/hero.max_hp
	hero.hp -= 25
	check(not hunt.set_drawn(false,{},true),'forced exit during combat')
	hunt.set_drawn(true,{'talent':0,'arm':1})
	check(absf(float(hero.hp)/hero.max_hp-fraction) < .01,'forced exit preserves injury')
	hero.hp = 0
	hunt.simulate(DT,Vector3.ZERO)
	check(not hunt.drawn and retreats.size() == 1 and Hunt._distance(world.hero.global_position,enemy.home) > 7.0,'defeat retreats to safety once')

	place(world,Journey.SITES.glade)
	hunt.set_drawn(true)
	place(world,enemy.home+Vector3.LEFT*1.46)
	enemy.engaged = true
	enemy.timer = 6.0
	enemy.rig.hp = 1
	advance(hunt,.55,Vector3.ZERO,Fighter.HIGH)
	advance(hunt,1.10)
	check(awards == [0] and not enemy.visible,'real finishing blow rewards once')
	hunt.set_drawn(false,{},true)
	hunt.set_drawn(true)
	check(not enemy.visible and awards == [0],'redraw does not respawn defeated quarry')
	hunt.reset_run([1])
	hunt.set_drawn(true)
	check(enemy.visible and not hunt.foes[1].visible and hunt.foes[2].visible,'slot switch resets hunt and honors supplied saved IDs')
	check(hero.hp == hero.max_hp and hero.stamina == hero.max_stamina,'fresh run fills resources')
	check_power_and_defense(world,hunt)
	check_cover(world,hunt)
	check_armed_routes(world,hunt)

	print('Skirmish checks: ', 'OK' if failures == 0 else '%d failed' % failures)
	quit(failures)

func check_power_and_defense(world: Node3D,hunt: Node3D) -> void:
	hunt.reset_run([])
	place(world,Journey.SITES.glade)
	hunt.set_drawn(true)
	var foe = hunt.foes[1]
	var hero: Fighter = hunt.held
	place(world,foe.home+Vector3.LEFT*1.65)
	foe.rotation.y = 0.0
	foe.engaged = true
	foe.timer = 0.0
	var start: Vector3 = foe.position
	advance(hunt,.25,Vector3.ZERO,Fighter.WARD)
	check(foe.rig.attack == Fighter.POWER and foe.warning.visible and foe.rig.mana < foe.rig.max_mana,'Pricolici telegraphs a mana-funded pounce')
	var before := hero.hp
	advance(hunt,.56)
	check(Hunt._distance(foe.position,start) > .25 and foe.rig.spent,'Pricolici physically lunges into its hit')
	check(hero.ward_left == 0.0 and before-hero.hp in range(1,8),'ward absorbs the pounce on physical contact')
	advance(hunt,.65)
	check(foe.rig.state == 'ready' and foe.timer > .35,'Pricolici stays open after landing instead of immediately circling')

	hunt.reset_run([])
	place(world,Journey.SITES.glade)
	hunt.set_drawn(true)
	foe = hunt.foes[2]
	place(world,foe.home+Vector3.LEFT*1.65)
	foe.rotation.y = 0.0
	foe.engaged = true
	foe.timer = 0.0
	start = foe.position
	advance(hunt,.28,Vector3.ZERO,0,true)
	check(foe.rig.attack == Fighter.POWER and foe.warning.visible and foe.position.x > start.x+.13,'Vârcolac visibly pulls back before its counter')
	check(hero.blocking() and hero.stamina < hero.max_stamina,'guard must be held and costs stamina')
	before = hero.hp
	advance(hunt,.64,Vector3.LEFT,Fighter.STEP)
	check(hero.hp == before,'committed backstep escapes the counter')

func check_cover(world: Node3D,hunt: Node3D) -> void:
	# Use an actual occluder from the world. Both endpoints are out in the open.
	var fence: Rect2 = world.ground._occluders[0]
	var center := fence.get_center()
	var start := Vector3(fence.position.x-.12,0,center.y)
	var end := Vector3(fence.end.x+.12,0,center.y)
	var hero: Fighter = hunt.held
	var foe: Fighter = hunt.foes[2].rig
	var hand := hero.sword.global_position
	hero.sword.global_position = start
	var hp := foe.hp
	check(hunt._clear_view(start) and hunt._clear_view(end) and not hunt._clear_strike(hero,end),
		'world geometry interrupts an otherwise clear-ended swing')
	hunt._ground_hit(hero,foe,{'at':end,'guard':false})
	check(foe.hp == hp and hero.spent and hunt.notice.contains('obstacol'),
		'covered contact is spent without damaging the quarry')
	hero.sword.global_position = hand

func check_armed_routes(world: Node3D,hunt: Node3D) -> void:
	for id in Hunt.QUARRIES.size():
		var foe = hunt.foes[id]
		for style in 3:
			for arm in Arsenal.LENGTHS.size():
				hunt.reset_run([])
				place(world,foe.home+Vector3.LEFT*1.65)
				Arsenal.dress(hunt.held,arm)
				hunt.set_drawn(true,{'style':style,'arm':arm,'armor':1,'skills':[2,1,1]})
				var ticks := play_hunt(world,hunt,foe,arm)
				var cleared: bool = foe.hp == 0 and hunt.drawn
				var outcome := 'armed hunt quarry=%d style=%d arm=%d cleared=%s sim=%.2fs' % [id,style,arm,cleared,ticks*DT]
				print(outcome)
				check(cleared,outcome)
				hunt.set_drawn(false,{},true)

func play_hunt(world: Node3D,hunt: Node3D,foe: Node3D,arm: int) -> int:
	var spacing: float = [1.22,1.16,1.08,1.04,1.37][arm]
	for tick in 3600:
		if not hunt.drawn or foe.hp == 0: return tick
		var hero: Fighter = hunt.held
		var offset := Hunt._flat(foe.global_position-world.hero.global_position)
		var action := 0
		var move := offset.normalized() if offset.length() > spacing else Vector3.ZERO
		if offset.length() < .90: move = -offset.normalized()
		var enemy: Fighter = foe.rig
		var danger := enemy.state == 'swing' and not enemy.spent and not enemy.cut_recovering()
		var guard := danger and enemy.attack != Fighter.LOW and offset.length() < 2.15
		if danger and enemy.attack == Fighter.LOW and offset.length() < 1.55:
			move = -offset.normalized()
		if hero.can_act(DT):
			if danger and enemy.attack == Fighter.POWER and hero.ward_left <= 0.0 and hero.mana >= hero.ward_cost:
				action = Fighter.WARD
			elif not guard and move.dot(offset) >= 0.0 and offset.length() <= spacing+.14:
				var facing: float = world.hero.global_basis.x.dot(offset.normalized())
				if facing > .96:
					action = Fighter.COMMITTED if arm in [2,3] and (foe.id == 0 or enemy.cut_recovering()) else Fighter.QUICK
		hunt.simulate(DT,move,action,guard)
	return 3600
