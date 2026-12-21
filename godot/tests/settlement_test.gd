extends SceneTree
## Manea at the stump anvil and Grigore in the stable, in the real ride campaign scene.
## Run headless after an editor import, with private XDG directories:
##   godot --headless --path "$PROJECT" -s res://tests/settlement_test.gd
## In a window, "-- --timing DIR" writes settlement-timing.csv instead of running the checks.
const L = preload('res://ride/layout.gd')
const Demo = preload('res://ride/campaign.tscn')
const OldJourney = preload('res://journey.gd')
const SLOT := 'user://settlement-test.json'
const DT := 1.0 / 60.0
var game
var world
var smithy
var chores
var checks := 0
var errors := 0
var sections := 0

func _initialize() -> void: call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	printerr('FAIL: ', label)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func wait(seconds: float) -> void:
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < seconds * 1e6: await process_frame

func until(predicate: Callable, limit: float) -> bool:
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < limit * 1e6:
		if predicate.call(): return true
		await process_frame
	return predicate.call()

func place(p: Vector3) -> void:
	world.route.clear()
	world.manual_velocity = Vector3.ZERO
	world.hero.position = world.ground.surface(p)

func pose_at(station, t: float) -> void:
	station.time = t
	station.weight = 1.0
	station.unwork()
	station.actor._process(0.0)
	station._process(0.0)

func run() -> void:
	var fixture := OldJourney.new()
	fixture.create('Toma', 2, 1)
	fixture.data.eve = OldJourney.Midsummer.STEPS.size()
	check(fixture.save(OldJourney.START, SLOT), 'fixture writes to an isolated slot')
	game = Demo.instantiate()
	game.slot = SLOT
	root.add_child(game)
	await process_frame
	game._begin()
	world = game.ride_world
	world.active = true
	smithy = world.living.smithy
	chores = world.ride_ground.country.farm.chores
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == '--timing':
		await _timing(args[1])
		DirAccess.remove_absolute(SLOT)
		quit(errors)
		return
	_anchors()
	_contacts()
	await _address()
	await _interrupt_and_hold()
	await _story_and_keys()
	await _mute_and_save()
	await _stable()
	check(sections == 7, 'every section ran to its end (%d of 7)' % sections)
	print('SETTLEMENT: %d checks, %d failure(s)' % [checks, errors])
	DirAccess.remove_absolute(SLOT)
	quit(errors)

func _anchors() -> void:
	var manea: Node3D = world.villagers.forge
	check(manea.position.is_equal_approx(world.ground.surface(OldJourney.SITES.forge + Vector3(0, 0, -.7))), 'Manea keeps his anchor')
	check(smithy.open, 'the day village opens the anvil')
	var grigore: Node3D = world.ride_ground.country.farm.villager
	check(L.flat(grigore.position).is_equal_approx(L.STOPS.calare_grajd[0]), 'Grigore keeps his stop')
	for spot in [OldJourney.SITES.forge, Vector3(7.5, 0, -.5) + Vector3(0, 0, 1.2), OldJourney.SITES.forge + Vector3(-1.25, 0, -.35),
			OldJourney.SITES.forge + Vector3(1.40, 0, -.55), OldJourney.SITES.forge + Vector3(-1.85, 0, .70)]:
		check(not world.living.blocks(world.ground.surface(spot)), 'forge forecourt spot stays clear %s' % spot)
	place(OldJourney.SITES.square)
	check(world.plot(world.ground.surface(OldJourney.SITES.forge)), 'route from the square to the forge site')
	var door: Vector3 = world.ground.doors().forge
	check(world.plot(world.ground.surface(door + Vector3(0, 0, 1.0))), 'route to the forge door')
	var route_clear := true
	for p in world.route: route_clear = route_clear and not world.living.blocks(p)
	check(route_clear, 'the door route does not cross the anvil or rack')
	check(world.can_walk(world.ground.surface(Vector3(7.7, 0, 32.8))), 'the talking spot by Grigore stays walkable')
	for footprint in chores.footprints():
		check(footprint[0].distance_to(L.flat(L.HORSE_HOME)) > 6.0, 'stable props are far from the horse home')
		check(footprint[0].distance_to(Vector2(7.7, 32.8)) > .7, 'stable props leave the talking spot')
	sections += 1

func _contacts() -> void:
	# Breathing and the idle weight shift must not lift the pinning hand at any moment.
	var worst := 0.0
	for n in 200:
		smithy.actor.clock = n * .1
		pose_at(smithy, smithy.BLOWS[0] + smithy.BLOW_AT * .9)
		worst = maxf(worst, maxf(smithy.residual.free, smithy.face().distance_to(smithy.to_global(smithy._strike_point(0)))))
	check(worst < .012, 'contacts hold through the whole idle sway (%.1f mm)' % (worst * 1000))
	for i in 4:
		pose_at(smithy, smithy.BLOWS[i] + smithy.BLOW_AT * .9)
		var miss: float = smithy.face().distance_to(smithy.to_global(smithy._strike_point(i)))
		check(miss < .002, 'blow %d: hammer face on the bar (%.1f mm)' % [i, miss * 1000])
		check(smithy.residual.free < .015, 'blow %d: the free hand pins the bar (%.1f mm)' % [i, smithy.residual.free * 1000])
	for i in 2:
		pose_at(smithy, smithy.LIGHT[i] + smithy.LIGHT_AT)
		var miss: float = smithy.face().distance_to(smithy.to_global(smithy._horn_point(i)))
		check(miss < .002, 'horn blow %d lands on the tip (%.1f mm)' % [i, miss * 1000])
	pose_at(smithy, 9.6)
	check(smithy.residual.sweep < .005, 'back of the hand on the anvil face')
	pose_at(smithy, 7.6)
	check(smithy.held and smithy.rod.global_position.y > smithy.to_global(Vector3(0, 1.2, 0)).y, 'inspection lifts the hook to chest height')
	var jump := 0.0
	var last := Vector3.INF
	for k in int(smithy.CYCLE * 60):
		pose_at(smithy, k * DT)
		if not smithy.rod.visible:
			last = Vector3.INF
			continue
		if last.is_finite(): jump = maxf(jump, last.distance_to(smithy.rod.global_position))
		last = smithy.rod.global_position
	check(jump < .04, 'the bar moves continuously (max %.1f mm per frame)' % (jump * 1000))
	pose_at(smithy, smithy.QUIET)
	check(smithy.rod.visible and absf(smithy.rod.global_position.y - smithy.to_global(smithy.LAY).y) < .002, 'the rest frame keeps a blank on the anvil')
	chores.feeding = false
	for k in 4:
		pose_at(chores, k * chores.STROKE + .30)
		var tip: Vector3 = chores.broom.global_position
		var floor_y: float = world.ride_ground.country.height(L.flat(tip)) + .026
		check(absf(tip.y - floor_y) < .003 and chores.residual.top < .003 and chores.residual.low < .003, 'stroke %d: broom on the floor in both hands' % k)
	chores.feeding = true
	for beat in [[3.40, 'scoop'], [4.95, 'scoop'], [2.30, 'bag'], [7.64, 'bag']]:
		pose_at(chores, beat[0])
		check(chores.residual[beat[1]] < .005, '%s contact at %.2f s (%.1f mm)' % [beat[1], beat[0], chores.residual[beat[1]] * 1000])
	chores.reset()
	sections += 1

func _approach_manea(distance: float) -> void:
	var manea: Node3D = world.villagers.forge
	place(manea.position + Vector3(-1, 0, 1).normalized() * distance)

## Fully addressed, each worker must show exactly the pose he has without the routine.
func _stock_pose(station) -> float:
	var actor = station.actor
	station.unwork()
	actor._process(0.0)
	var own := []
	for joint in station._joints: own.append(joint.transform)
	for t in 12:
		pose_at(station, t * station.cycle() / 12.0)
	station.weight = 0.0
	station.unwork()
	actor._process(0.0)
	station._process(0.0)
	var worst := 0.0
	for i in own.size():
		var joint: Node3D = station._joints[i]
		if joint in station.keep: continue
		worst = maxf(worst, joint.position.distance_to(own[i].origin) + joint.transform.basis.get_rotation_quaternion().angle_to(own[i].basis.get_rotation_quaternion()))
	return worst

func _address() -> void:
	for station in [smithy, chores]:
		var drift: float = _stock_pose(station)
		check(drift < .002, '%s greets in his own pose, hammer and hands included (%.4f)' % [station.name, drift])
	smithy.reset()
	_approach_manea(6.0)
	var struck: int = smithy.contacts
	check(await until(func(): return smithy.contacts > struck, 4.0), 'Manea strikes while the hero watches from 6 m')
	smithy.log.clear()
	_approach_manea(2.4)
	await wait(.12)
	var frozen: float = smithy.time
	check(await until(func(): return smithy.weight == 0.0, .5), 'he turns to the hero within the blend time')
	await wait(.6)
	var manea: Node3D = world.villagers.forge
	var toward: Vector3 = world.hero.position - manea.position
	check(absf(angle_difference(manea.rotation.y, atan2(toward.x, toward.z))) < .05, 'he faces the hero while addressed')
	check(is_equal_approx(smithy.time, frozen), 'the routine clock waits while he is addressed')
	check(not smithy.playing(), 'no contact sound while addressed')
	_approach_manea(6.0)
	check(await until(func(): return smithy.weight == 1.0, 1.0), 'he returns to the anvil')
	var resumed: int = smithy.contacts
	check(await until(func(): return smithy.contacts > resumed, 4.0), 'work resumes from the same frame')
	var full := true
	for row in smithy.log: full = full and row[1] == 1.0
	check(full and smithy.log.size() > 0, 'every contact after the pause is at full weight')
	sections += 1

func _interrupt_and_hold() -> void:
	# Mid-drop, a fraction before the blow: the blow must not sound while he turns away.
	_approach_manea(6.0)
	await until(func(): return smithy.weight == 1.0, 1.0)
	smithy.time = smithy.BLOWS[2] + smithy.BLOW_AT * .9 - .04
	var before: int = smithy.contacts
	_approach_manea(2.4)
	await wait(.8)
	check(smithy.contacts == before and not smithy.playing(), 'an interrupted blow does not land or sound')
	_approach_manea(6.0)
	await until(func(): return smithy.contacts > before, 2.0)
	check(smithy.log.back()[0] == 'blow2' and smithy.log.back()[1] == 1.0, 'the same blow lands once he is back at full weight')
	# Interrupted while sighting the hook: one bar, still in the same hand.
	smithy.time = 7.3
	await wait(.1)
	var wrist: Node3D = smithy.actor.wrists[0]
	await create_timer(0.0).timeout  # after every _process: the frame as it is drawn
	var grip: float = wrist.global_position.distance_to(smithy.rod.global_position)
	_approach_manea(2.4)
	await until(func(): return smithy.weight == 0.0, .6)
	await wait(.3)
	await create_timer(0.0).timeout
	check(absf(wrist.global_position.distance_to(smithy.rod.global_position) - grip) < .002, 'the hook stays in his hand while he greets')
	var props := 0
	for child in smithy.actor.wrists[1].get_children():
		if child == smithy.actor.prop and child.visible: props += 1
	check(props == 1 and smithy.rod.visible and smithy.actor.prop.get_child_count() == 3, 'one hammer and one bar, no duplicate held prop')
	_approach_manea(6.0)
	await until(func(): return smithy.weight == 1.0, 1.0)
	sections += 1

func _story_and_keys() -> void:
	# Conversation: the actor is the same Manea; yaw is restored afterwards.
	_approach_manea(2.2)
	await wait(.5)
	world.conversation.begin(world, 'Fierarul Manea', 'forge')
	check(world.conversation.actor == world.villagers.forge, 'dialogue still casts the anchored Manea')
	var talk: float = smithy.time
	await wait(.5)
	check(smithy.weight == 0.0 and is_equal_approx(smithy.time, talk), 'dialogue holds the routine at rest')
	world.conversation.finish(world)
	# H mid-action opens personal pages if any; the routine never gates them.
	smithy.time = 1.2
	key(KEY_H)
	await wait(.3)
	check(smithy.time == 1.2 or game.mode == 'walk', 'H does not advance the anvil')
	if game.mode != 'walk': key(KEY_ESCAPE)
	await wait(.2)
	check(game.mode == 'walk' and world.life_enabled(), 'closing H returns to the walk with the village alive')
	# E mid-action beside the door opens Manea's gear page; Escape resumes the same beat.
	place(world.ground.doors().forge + Vector3(0, 0, .9))
	smithy.time = 2.0
	var shown_before: bool = smithy.rod.visible
	await wait(.1)
	key(KEY_E)
	await wait(.1)
	check(game.mode != 'walk' and not world.life_enabled(), 'E mid-action is answered at once (%s)' % game.mode)
	var held: float = smithy.time
	var before_page: int = smithy.contacts
	await wait(.5)
	check(smithy.time == held and smithy.contacts == before_page and not smithy.playing(), 'the anvil waits, silent, behind the page')
	key(KEY_ESCAPE)
	await wait(.2)
	check(game.mode == 'walk' and world.life_enabled(), 'Escape gives the walk back')
	# T at the door: the interior hides the yard and freezes the clock.
	place(world.ground.doors().forge + Vector3(0, 0, .9))
	await wait(.1)
	key(KEY_T)
	await wait(.3)
	check(world.room != null and game.mode == 'room', 'T enters the forge mid-action')
	if world.room:
		var inside: float = smithy.time
		await wait(.4)
		check(smithy.time == inside and not smithy.actor.is_visible_in_tree(), 'inside the forge the yard anvil is frozen and unseen')
		key(KEY_T)
		await wait(.3)
		check(not world.room and smithy.actor.is_visible_in_tree(), 'leaving the forge restores Manea at the anvil')
	check(shown_before, 'the bar was on the anvil before E')
	# Quiet story phases keep the tools and a blank on the anvil, without strikes.
	smithy.set_open(false)
	var quiet: int = smithy.contacts
	_approach_manea(6.0)
	await wait(1.0)
	check(smithy.contacts == quiet and smithy.time == smithy.QUIET, 'a closed village leaves Manea at rest')
	smithy.set_open(true)
	# Pause freezes everything.
	var paused_at: float = smithy.time
	paused = true
	await wait(.4)
	check(smithy.time == paused_at, 'pause freezes the anvil')
	paused = false
	sections += 1

func _mute_and_save() -> void:
	var was_muted: bool = game.muted
	if not was_muted: game._toggle_sound()
	check(smithy.muted and chores.muted, 'mute reaches both workers')
	smithy.log.clear()
	_approach_manea(6.0)
	await until(func(): return smithy.log.size() > 1, 16.0)
	var silent := true
	for row in smithy.log: silent = silent and not row[2]
	check(silent and not smithy.playing() and smithy.log.size() > 0, 'muted contacts play nothing (%d logged)' % smithy.log.size())
	game._toggle_sound()
	check(not smithy.muted, 'unmute restores contact sound')
	if was_muted: game._toggle_sound()
	var data: Dictionary = game.story.data.duplicate(true)
	await wait(1.0)
	check(game.story.data == data, 'routines never write to the journey data')
	check(game._save(), 'save after watching the work')
	var text := FileAccess.get_file_as_string(SLOT)
	for word in ['smithy', 'chores', 'feeding', 'bag_full', 'nosebag']:
		check(not word in text, 'save has no %s state' % word)
	# A true reload: a new scene reads the same slot. The live routines carry nothing over.
	smithy.time = 9.4
	chores.bag_full = true
	game.free()
	await process_frame
	game = Demo.instantiate()
	game.slot = SLOT
	root.add_child(game)
	await process_frame
	game._begin()
	world = game.ride_world
	world.active = true
	smithy = world.living.smithy
	chores = world.ride_ground.country.farm.chores
	check(smithy.time < 1.0 and smithy.finished == 1 and not chores.bag_full and not chores.feeding, 'reload starts both routines fresh')
	check(game.story.data.name == data.name and game.story.data.eve == data.eve and game.story.data.bells == data.bells, 'reload keeps the journey')
	_approach_manea(6.0)
	check(await until(func(): return smithy.contacts > 0, 4.0), 'Manea works again after reload')
	check(smithy.muted == game.muted and chores.muted == game.muted, 'reload applies the sound choice to both workers')
	sections += 1

func _stable() -> void:
	var country = world.ride_ground.country
	world.reset_horse(null)
	place(Vector3(7.7, 0, 29.0))
	country.update_stream(world.hero.position)
	chores.reset()
	check(world.murg_parked(), 'Murg parked at home counts as present')
	check(await until(func(): return chores.feeding, 7.0), 'with Murg home, the next round is the feed preparation')
	check(await until(func(): return chores.bag_full, 12.0), 'the nosebag is filled and hung')
	var labels := []
	for row in chores.log: labels.append(row[0])
	check('dip0' in labels and 'pour1' in labels and 'hang' in labels, 'scoop, pour and hang beats ran: %s' % str(labels))
	check(await until(func(): return not chores.feeding, 3.0), 'he goes back to sweeping once the bag is ready')
	# Parked far away (the spring): no feed round, the hero beside him regardless.
	chores.reset()
	world.reset_horse([82.0, 97.6, 0.0])
	check(not world.murg_parked(), 'Murg at the spring is not present at the stable')
	await wait(6.0)
	check(not chores.feeding and chores.weight >= 0.0, 'with Murg away he only sweeps')
	# Mounted at home: not present. Then dismount at home: present, and saddle access still works.
	world.reset_horse(null)
	chores.reset()
	place(world.horse.to_global(Vector3(.04, 0, 1.05)))
	game._track_field('', DT)
	check(world.mount_prompt().get('action', '') == 'Urcă pe murg', 'saddle access at home is unchanged')
	key(KEY_E)
	await until(func(): return world.mounted and world.transfer_time == 0.0, 3.0)
	check(world.mounted and not world.murg_parked(), 'a ridden Murg is not parked')
	await wait(5.2)
	check(not chores.feeding, 'no feed round while the hero rides Murg past the stable')
	for i in 60: world.ride_step(Vector3.ZERO, 0, 1.0 / 120)
	key(KEY_E)
	await until(func(): return not world.mounted and world.transfer_time == 0.0, 3.0)
	check(not world.mounted and world.murg_parked(), 'dismounted at home, Murg is present again')
	place(Vector3(7.7, 0, 29.0))
	check(await until(func(): return chores.feeding, 7.0), 'after dismounting, the feed round follows')
	world.reset_horse(null)
	sections += 1

## CPU of each director beside the full rendered frame, in alternating blocks from a fixed player camera.
func _timing(dir: String) -> void:
	var file := FileAccess.open(dir.path_join('settlement-timing.csv'), FileAccess.WRITE)
	check(file != null, 'open the timing CSV')
	if file == null: return
	file.store_line('station,block,phase,frame,frame_us,director_us')
	for row in [['forge', smithy, Vector3(5.6, 0, 5.8), -.45], ['stable', chores, Vector3(7.7, 0, 28.4), -.3]]:
		var station = row[1]
		place(row[2])
		world.ride_ground.country.update_stream(world.hero.position)
		world.yaw = row[3]
		await wait(1.0)
		world.active = false
		station.set_process(false)
		for block in 4:
			var phases := ['active', 'paused', 'distant'] if block % 2 == 0 else ['distant', 'paused', 'active']
			for phase: String in phases:
				station.reset()
				var visitor: Vector3 = row[2] if phase == 'active' else Vector3(0, 0, -105)
				var last := Time.get_ticks_usec()
				for i in 180:
					await process_frame
					var start := Time.get_ticks_usec()
					if phase != 'paused':
						station.advance(DT, visitor)
						station._process(DT)
					var work := Time.get_ticks_usec() - start
					var frame := Time.get_ticks_usec() - last
					last += frame
					if i >= 30: file.store_csv_line(PackedStringArray([row[0], str(block), phase, str(i), str(frame), str(work)]))
		station.set_process(true)
		world.active = true
	file.close()
