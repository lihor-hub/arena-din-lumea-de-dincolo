extends 'res://tests/settlement_test.gd'
## Continuity of what is drawn: world-space travel of hands, elbows, head and held tools, frame by frame.
## The other settlement checks compare a hand with its own target, which stays at zero when the target
## itself jumps. Here nothing is compared with a target: each drawn point is compared with where the
## same point was one frame earlier, at 30, 60 and 120 Hz.
##
## A real gesture covers less ground per frame as the rate rises; a teleport does not. So the limits are
## speeds, and the 120 Hz pass is the strictest.
##   godot --headless --path "$PROJECT" -s res://tests/settlement_motion_test.gd
##   ... -- --metrics FILE.csv    also writes the peaks per scenario, rate and body part
##   ... -- --metrics FILE.csv 60 the same for one rate, to run the rates side by side
const RATES := [30, 60, 120]
# Metres per second. A hammer in its fall is the only thing allowed to be faster than a brisk arm.
const WORK := 3.6
const STRIKE := 19.5  # the face lands at 18.9 m/s, as it always did
const GREET := 7.5
const SWUNG := 12.0  # the hammer head, half a metre beyond the fist, on its way to his shoulder
const CUT := .04  # metres of stance on top of that, in the one frame in which the camera cuts to or from a portrait
const HAND := Vector3(0, -.09, 0)
const FACE := Vector3(0, .13, .11)

var table: Array[String] = ['scenario,rate_hz,part,peak_mm_per_frame,peak_m_per_s,limit_m_per_s,clock_s']
var _talking := false
var _eye := Vector3.ZERO
var _last := {}
var _peak := {}
var _iron: Array[Vector3] = []
var _iron_lost := ''
var _hold := {}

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
	await process_frame
	# From here on every frame is stepped by hand, without awaiting, so the rate is exact.
	var args := OS.get_cmdline_user_args()
	var rates: Array = [int(args[2])] if args.size() == 3 else RATES
	for rate in rates:
		_anvil_rounds(rate)
		_stable_rounds(rate)
		_murg_comes_and_goes(rate)
		_greetings(smithy, rate, .4)
		_greetings(chores, rate, .4)
		_sleep_and_story(rate)
		sections += 1
	check(sections == rates.size(), 'every rate ran to its end (%d)' % sections)
	if args.size() >= 2 and args[0] == '--metrics':
		var file := FileAccess.open(args[1], FileAccess.WRITE)
		check(file != null, 'open %s (use an absolute path)' % args[1])
		if file:
			for line in table: file.store_line(line)
			file.close()
	print('MOTION: %d checks, %d failure(s)' % [checks, errors])
	DirAccess.remove_absolute(SLOT)
	quit(errors)

# ---------- one frame, in the order the game runs it ----------

func step(dt: float) -> void:
	smithy.unwork()
	chores.unwork()
	world._navigate(false)
	world._process(dt)
	for station in [smithy, chores]:
		if not station.actor.can_process(): continue
		station.actor._process(dt)
		station._process(dt)

func _points(station) -> Dictionary:
	var a = station.actor
	var out := {
		'hand_l': a.wrists[0].global_transform * HAND, 'hand_r': a.wrists[1].global_transform * HAND,
		'wrist_l': a.wrists[0].global_position, 'wrist_r': a.wrists[1].global_position,
		'elbow_l': a.elbows[0].global_position, 'elbow_r': a.elbows[1].global_position,
		'head': a.head.global_transform * FACE}
	if station == smithy:
		out['hammer'] = smithy.face()
		if smithy.rod.visible:
			out['bar'] = smithy.rod.global_position
			out['bar_end'] = smithy.rod.global_transform * Vector3(smithy.BODY, 0, 0)
	else:
		out['broom_foot'] = chores.broom.global_position
		out['broom_top'] = chores.broom.global_transform * Vector3(0, chores.BROOM_LEN, 0)
		out['bag'] = chores.bag.global_position
		out['bag_foot'] = chores.bag.global_transform * Vector3(0, -.26, 0)
		out['scoop'] = chores.scoop.global_transform * Vector3(0, 0, .11)
	return out

func _forget() -> void:
	_last.clear()
	_peak.clear()
	_iron.clear()
	_iron_lost = ''
	_hold = {'bag_tilt': 0.0, 'bag_top': -INF, 'bag_gap': 0.0, 'broom_gap': 0.0, 'hook_gap': 0.0, 'spill': 0.0}

func _falling(station) -> bool:
	if station != smithy or station.weight < 1.0: return false  # turned away
	for at in smithy.BLOWS: if station.time > at + .40 and station.time < at + .56: return true
	for at in smithy.LIGHT: if station.time > at + .48 and station.time < at + .66: return true
	return false

## Step once and record how far every drawn point moved.
func watch(station, dt: float) -> void:
	step(dt)
	var now := _points(station)
	var falling := _falling(station)
	# Opening and closing a talk cuts the camera, and Folk changes his stance in that very frame.
	# Those frames get their own rows and limit, but only if the view really did cut.
	var talking: bool = world.conversation.actor != null
	var cut: bool = talking != _talking and world.lens.global_position.distance_to(_eye) > 1.0
	_talking = talking
	_eye = world.lens.global_position
	for part in now:
		var row: String = 'strike ' + part if falling and part in ['hand_r', 'wrist_r', 'elbow_r', 'hammer'] else part
		if cut: row = 'cut ' + part
		if _last.has(part):
			var moved: float = now[part].distance_to(_last[part])
			if moved > _peak.get(row, [-1.0])[0]: _peak[row] = [moved, station.time]
	_last = now
	if station == smithy: _watch_iron(dt)
	else: _watch_bag()

## No finished hook may vanish, and none may appear, in the open. Only the mouth of a container hides iron.
func _watch_iron(dt: float) -> void:
	var seen: Array[Vector3] = []
	for hook in smithy.hung + [smithy.rod]:
		if hook.is_visible_in_tree(): seen.append(hook.global_transform * Vector3(smithy.BODY * .5, 0, 0))
	for pair in [[_iron, seen, 'vanished'], [seen, _iron, 'appeared']]:
		if _iron.is_empty(): break
		var free: Array = pair[1].duplicate()
		for p: Vector3 in pair[0]:
			var best := -1
			for i in free.size():
				if best < 0 or p.distance_to(free[i]) < p.distance_to(free[best]): best = i
			if best >= 0 and p.distance_to(free[best]) < maxf(.05, GREET * dt): free.remove_at(best)
			elif not _contained(p) and _iron_lost.is_empty(): _iron_lost = 'a hook %s at %.2f s, %d on the rack' % [pair[2], smithy.time, smithy.finished]
	_iron = seen

func _contained(p: Vector3) -> bool:
	var local: Vector3 = smithy.to_local(p)
	var bucket: Vector3 = smithy.RACK + Vector3(-.06, smithy.SHELF_Y, .03)
	if Vector2(local.x - bucket.x, local.z - bucket.z).length() < .06 and local.y < bucket.y + .16: return true
	var keg = smithy.get('KEG')
	return keg != null and Vector2(local.x - keg.x, local.z - keg.z).length() < .13 and local.y < smithy.KEG_H

func _watch_bag() -> void:
	var t: float = chores.time
	var floor_y: float = chores.actor.global_position.y
	var wrists: Array = chores.actor.wrists
	if chores.feeding and t > 2.31 and t < 7.64:
		var up: Vector3 = chores.bag.global_basis.y.normalized()
		_hold.bag_tilt = maxf(_hold.bag_tilt, rad_to_deg(up.angle_to(Vector3.UP)))
		_hold.bag_top = maxf(_hold.bag_top, chores.bag.global_position.y - floor_y)
		_hold.bag_gap = maxf(_hold.bag_gap, absf(chores.bag.global_position.distance_to(wrists[1].global_position) - .08))
	elif not chores.feeding or t < 1.75 or t > 8.55:
		# The broom has no stand here, so a hand must be on its handle.
		var hand: Vector3 = chores.broom.global_transform.affine_inverse() * (wrists[1].global_transform * Vector3(0, -.06, 0))
		_hold.broom_gap = maxf(_hold.broom_gap, Vector2(hand.x, hand.z).length())

func judge(label: String, rate: int, limit: float) -> void:
	var over: Array[String] = []
	for part: String in _peak:
		var cap: float = STRIKE if part.begins_with('strike') else GREET + CUT * rate if part.begins_with('cut') else SWUNG if part == 'hammer' and limit == GREET else limit
		var speed: float = _peak[part][0] * rate
		table.append('%s,%d,%s,%.1f,%.2f,%.1f,%.3f' % [label, rate, part, _peak[part][0] * 1000, speed, cap, _peak[part][1]])
		if speed > cap: over.append('%s %.0f mm at %.2f s' % [part, _peak[part][0] * 1000, _peak[part][1]])
	check(over.is_empty() and not _peak.is_empty(), '%s at %d Hz: single-frame jumps: %s' % [label, rate, ', '.join(over)])

# ---------- scenarios ----------

func _settle(station, spot: Vector3) -> void:
	if world.conversation.actor: world.conversation.finish(world)
	place(spot)
	for i in 180: step(1.0 / 60)
	check(station.weight == 1.0, '%s is at work before the scenario' % station.name)

func _watcher(station) -> Vector3:
	return station.actor.position + (Vector3(-1, 0, 1).normalized() * 5.5 if station == smithy else Vector3(-1.2, 0, -4.4))

func _visitor(station) -> Vector3:
	return station.actor.position + (Vector3(-1, 0, 1).normalized() * 2.2 if station == smithy else Vector3(-.8, 0, -1.0))

## Long enough for the rack to fill up and for whatever comes after that.
func _anvil_rounds(rate: int) -> void:
	_settle(smithy, _watcher(smithy))
	_forget()
	for i in int(smithy.CYCLE * 7.2 * rate): watch(smithy, 1.0 / rate)
	judge('anvil rounds', rate, WORK)
	check(_iron_lost.is_empty(), 'anvil rounds at %d Hz: %s' % [rate, _iron_lost])

func _until_feeding(on: bool, dt: float, limit := 16.0) -> void:
	var left := limit
	while chores.feeding != on and left > 0:
		watch(chores, dt)
		left -= dt
	check(chores.feeding == on, 'the stable round %s' % ('starts' if on else 'ends'))

func _stable_rounds(rate: int) -> void:
	var dt := 1.0 / rate
	world.reset_horse(null)
	place(Vector3(0, 0, -20))
	for i in 10: step(1.0 / 60)
	_settle(chores, _watcher(chores))
	_forget()
	# sweep → feed → sweep, and on through a whole round of sweeping
	_until_feeding(true, dt)
	_until_feeding(false, dt)
	for i in int(11 * rate): watch(chores, dt)
	judge('sweep to feed to sweep', rate, WORK)
	_bag_is_safe('feed round', rate)

func _murg_comes_and_goes(rate: int) -> void:
	var dt := 1.0 / rate
	world.reset_horse([82.0, 97.6, 0.0])
	place(Vector3(0, 0, -20))
	for i in 10: step(1.0 / 60)
	_settle(chores, _watcher(chores))
	_forget()
	for i in int(7.0 * rate): watch(chores, dt)
	check(not chores.feeding, 'with Murg away he only sweeps')
	world.reset_horse(null)
	_until_feeding(true, dt)
	while chores.time < 4.2: watch(chores, dt)
	world.reset_horse([82.0, 97.6, 0.0])
	_until_feeding(false, dt)
	for i in int(5.0 * rate): watch(chores, dt)
	judge('Murg returns then leaves mid-round', rate, WORK)
	world.reset_horse(null)

func _bag_is_safe(label: String, rate: int) -> void:
	check(_hold.bag_tilt < 30.0, '%s at %d Hz: the nosebag stays upright (%.0f° off)' % [label, rate, _hold.bag_tilt])
	check(_hold.bag_top < 1.45, '%s at %d Hz: the nosebag stays below his shoulder (%.2f m)' % [label, rate, _hold.bag_top])
	check(_hold.bag_gap < .02, '%s at %d Hz: the nosebag stays in his fist (%.0f mm)' % [label, rate, _hold.bag_gap * 1000])
	check(_hold.broom_gap < .02, '%s at %d Hz: a hand holds the broom (%.0f mm)' % [label, rate, _hold.broom_gap * 1000])

## Interrupt the round at every `every` seconds: walk up, sometimes turn back at once, sometimes talk.
func _greetings(station, rate: int, every: float) -> void:
	var dt := 1.0 / rate
	var label := 'greeting Manea' if station == smithy else 'greeting Grigore'
	world.reset_horse(null)
	_settle(station, _watcher(station))
	_forget()
	var moments := []
	for feeding in ([false] if station == smithy else [false, true]):
		if station == chores: chores.feeding = feeding
		var at := .15
		while at < station.cycle() - .1:
			moments.append([feeding, at])
			at += every
	var n := 0
	for row in moments:
		if station == chores:
			chores.feeding = row[0]
			chores.fill = 0.0 if row[1] < 3.75 else .55 if row[1] < 5.3 else 1.0
			chores.bag_full = row[0] and row[1] > 7.65
		station.time = row[1]
		place(_watcher(station))
		_last.clear()  # the test itself moved the clock
		_iron.clear()
		for i in ceili(.1 * rate): watch(station, dt)
		place(_visitor(station))
		for i in int((.13 if n % 3 == 0 else .9) * rate): watch(station, dt)
		if n % 3 == 1:
			world.conversation.begin_actor(world, station.actor)
			station.actor.speak(true)
			for i in int(.8 * rate): watch(station, dt)
			station.actor.speak(false)
			for i in int(.5 * rate): watch(station, dt)
			world.conversation.finish(world)
			for i in int(.3 * rate): watch(station, dt)
		place(_watcher(station))
		for i in int(.8 * rate): watch(station, dt)
		n += 1
	judge(label, rate, GREET)
	if station == chores: _bag_is_safe(label, rate)
	else: check(_iron_lost.is_empty(), '%s at %d Hz: %s' % [label, rate, _iron_lost])

## The round starts over when the hero is far away, and the anvil rests in some chapters. Both can be on screen.
func _sleep_and_story(rate: int) -> void:
	var dt := 1.0 / rate
	for t in [2.4, 7.5, 9.5, 11.0]:
		_settle(smithy, _watcher(smithy))
		smithy.time = t
		_forget()
		for i in 4: watch(smithy, dt)
		smithy.set_open(false)
		for i in int(1.2 * rate): watch(smithy, dt)
		smithy.set_open(true)
		for i in int(1.0 * rate): watch(smithy, dt)
		smithy.time = t
		_last.clear()
		for i in 4: watch(smithy, dt)
		place(smithy.actor.position + Vector3(-1, 0, 1).normalized() * 23.0)
		for i in int(1.0 * rate): watch(smithy, dt)
		judge('Manea stops and starts over from %.1f s' % t, rate, GREET)
	for t in [1.0, 3.6, 6.4, 9.0]:
		_settle(chores, _watcher(chores))
		chores.feeding = true
		chores.time = t
		_forget()
		for i in 4: watch(chores, dt)
		place(chores.actor.position + Vector3(0, 0, -23.0))
		for i in int(1.0 * rate): watch(chores, dt)
		judge('Grigore starts over from %.1f s' % t, rate, GREET)
