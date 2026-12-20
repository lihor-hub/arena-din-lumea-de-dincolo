extends SceneTree
# Focused regression for tight-turn steering, rein-back escape & reverse hoof contact,
# already-stuck save recovery (wall + slope reload/remount/escape/save/restart), and bounded autopilot.
const Demo := preload('res://ride/campaign.tscn')
const L := preload('res://ride/layout.gd')
const SouthAtlas := preload('res://ride/atlas.gd')
const Routes := preload('res://ride/routes.gd')

var checks := 0
var failures := 0
var _hoof_hits := [0, 0, 0, 0]

func _initialize() -> void: call_deferred('_run')

func _on_hoof(i: int, _p: Vector3) -> void:
	_hoof_hits[i] += 1

func _send_key(kc: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print('PASS: ', label)
	else:
		failures += 1
		printerr('FAIL: ', label)

func _run() -> void:
	var dt := 1.0 / 60.0
	var game = Demo.instantiate()
	game.slot = 'user://tight_turn_reg.json'
	root.add_child(game)
	await process_frame
	game.story.data.name = 'Toma'
	game.story.data.q = 4
	game.story.data.eve = 6
	game.story.data.owned = 1
	game.story.data.weapon = 1
	game.story.data.forged = 1
	game._begin()
	var w = game.ride_world
	w.active = true
	w._window_focused = true
	w.mount_available = true
	var country = w.ride_ground.country
	var home: Vector3 = country.surface(L.flat(L.HORSE_HOME))

	# 1. Normal open-ground riding (180 deg turn + trot) never triggers rein-back
	var open_p: Vector3 = country.surface(Vector2(-20.0, 50.0))
	w.reset_horse([-20.0, 50.0, 0.0])
	w.mounted = true; w.transfer_time = 0.0; w.hero.position = open_p
	var open_backed := false
	for i in 180:
		w.ride_step(Vector3(-1, 0, 0.2).normalized(), 1, dt)
		if w._escape_step != 0.0: open_backed = true
	var open_dist := L.flat(w.horse.position).distance_to(Vector2(-20.0, 50.0))
	check(not open_backed and open_dist > 4.0,
		'open-ground 180-turn+trot moves %.1fm without rein-back (backed=%s)' % [open_dist, open_backed])

	# 2. Reverse walk hoof contact & ground clearance (all 4 hooves plant cleanly without IK overextension)
	w.horse.hoof_contact.connect(_on_hoof)
	_hoof_hits = [0, 0, 0, 0]
	w.reset_horse([-20.0, 50.0, 0.0])
	w.mounted = true; w.transfer_time = 0.0; w.hero.position = open_p
	var max_rev_sole := 0.0
	var max_rev_ik := 0.0
	for i in 180:
		var before: Vector3 = w.horse.position
		w.horse.gait = 0; w.horse.speed = 0.0
		w.horse.position = w.ground.surface(before - w.horse.basis.x * 1.40 * dt)
		w.horse.animate(w.horse.position - before, dt)
		for leg in 4:
			if w.horse.contacts[leg]:
				var s: Vector3 = w.horse.sole(leg)
				max_rev_sole = maxf(max_rev_sole, absf(s.y - w.ground.height(s)))
				max_rev_ik = maxf(max_rev_ik, s.distance_to(w.horse.plants[leg]))
	var all_four_planted: bool = _hoof_hits[0] >= 2 and _hoof_hits[1] >= 2 and _hoof_hits[2] >= 2 and _hoof_hits[3] >= 2
	check(all_four_planted and max_rev_sole < 0.08 and max_rev_ik < 0.08,
		'reverse hoof contact hits=%s max_sole=%.3fm max_ik=%.3fm' % [_hoof_hits, max_rev_sole, max_rev_ik])

	# 3. Already-stuck saves (both walls + steep slope) -> real save/reload -> real E mount -> real WASD escape -> dismount/remount -> save/restart
	var traps := [
		{'id': 'A', 'name': 'gate0_wall', 'approach': Vector2(2.0, 19.0), 'in_dir': Vector3(0, 0, -1), 'in_s': 3.0, 'key': KEY_S},
		{'id': 'B', 'name': 'stable_alley', 'approach': Vector2(23.0, 25.0), 'in_dir': Vector3(0, 0, 1), 'in_s': 6.0, 'key': KEY_W},
		{'id': 'C', 'name': 'west_ridge', 'approach': Vector2(-72.0, 22.0), 'pre_dir': Vector3(-0.6, 0, 0.8).normalized(), 'pre_s': 1.6, 'in_dir': Vector3(0, 0, 1), 'in_s': 5.0, 'key': KEY_W},
	]
	for tr in traps:
		# Drive from L.HORSE_HOME into trap and save genuine stuck slot
		w.reset_horse([])
		w.mounted = true; w.transfer_time = 0.0; w.hero.position = home
		w.plot(country.surface(tr.approach))
		var el := 0.0
		while not w.route.is_empty() and el < 60.0:
			w._physics_process(dt); el += dt
		w.route.clear()
		if tr.has('pre_dir'):
			for i in int(tr.pre_s / dt): w.ride_step(tr.pre_dir, 1, dt)
		for i in int(tr.in_s / dt): w.ride_step(tr.in_dir, 1, dt)
		var slot_name := 'user://tt_stuck_' + String(tr.id) + '.json'
		game.slot = slot_name
		var stuck_saved: bool = game._save()
		var trapped_pos := L.flat(w.horse.position)

		# Boot fresh campaign from already-stuck save (real player restart)
		var g2 = Demo.instantiate()
		g2.slot = slot_name
		root.add_child(g2)
		await process_frame
		g2._begin()
		var w2 = g2.ride_world
		w2.active = true; w2._window_focused = true
		_hoof_hits = [0, 0, 0, 0]
		w2.horse.hoof_contact.connect(_on_hoof)
		var prompt0: Dictionary = w2.mount_prompt()

		# Real E press to remount parked stuck horse
		_send_key(KEY_E, true); await process_frame; _send_key(KEY_E, false); await process_frame
		for i in 120: w2._physics_process(dt)
		var remount0: bool = w2.mounted and w2.transfer_time == 0.0

		# Real WASD key hold to back out & ride free
		_send_key(int(tr.key), true)
		var all_fit := true
		var max_step := 0.0
		var max_sole := 0.0
		var backed_ticks := 0
		for i in 600:
			var prev: Vector3 = w2.horse.position
			w2._physics_process(dt)
			max_step = maxf(max_step, L.flat(w2.horse.position).distance_to(L.flat(prev)))
			if not w2._horse_fits(w2.horse.position, w2.horse.rotation.y): all_fit = false
			if (w2.horse.position - prev).dot(w2.horse.basis.x) < -0.001: backed_ticks += 1
			for leg in 4:
				if w2.horse.contacts[leg]:
					var s: Vector3 = w2.horse.sole(leg)
					max_sole = maxf(max_sole, absf(s.y - w2.ground.height(s)))
		_send_key(int(tr.key), false)
		for i in 60: w2._physics_process(dt)
		var moved := L.flat(w2.horse.position).distance_to(trapped_pos)
		var hooves_ok: bool = _hoof_hits[0] > 0 and _hoof_hits[1] > 0 and _hoof_hits[2] > 0 and _hoof_hits[3] > 0 and max_sole < 0.14

		# Safe dismount & remount via real E
		_send_key(KEY_E, true); await process_frame; _send_key(KEY_E, false); await process_frame
		for i in 120: w2._physics_process(dt)
		var dis_ok: bool = (not w2.mounted) and w2.transfer_time == 0.0 and w2.can_walk(w2.hero.position)
		_send_key(KEY_E, true); await process_frame; _send_key(KEY_E, false); await process_frame
		for i in 120: w2._physics_process(dt)
		var rem_ok: bool = w2.mounted and w2.transfer_time == 0.0

		# Autosave & second restart confirms persistence & intact progress
		var end_horse := L.flat(w2.horse.position)
		var resaved: bool = g2._save()
		g2.queue_free()
		await process_frame; await process_frame

		var g3 = Demo.instantiate()
		g3.slot = slot_name
		root.add_child(g3)
		await process_frame
		g3._begin()
		var w3 = g3.ride_world
		var reload_ok: bool = L.flat(w3.horse.position).distance_to(end_horse) < 0.05 \
			and w3.mount_prompt().get('action', '') == 'Urcă pe murg' \
			and g3.story.data.q == 4 and g3.story.data.eve == 6 and g3.story.data.name == 'Toma'
		g3.queue_free()
		await process_frame; await process_frame

		check(stuck_saved and prompt0.get('action', '') == 'Urcă pe murg' and remount0
			and moved >= 8.0 and backed_ticks > 20 and all_fit and max_step <= 0.08
			and hooves_ok and dis_ok and rem_ok and resaved and reload_ok,
			'already-stuck %s reload->E->WASD escaped %.1fm (back=%d all_fit=%s step=%.3f sole=%.3f dis=%s rem=%s reload=%s)' % [
				tr.name, moved, backed_ticks, all_fit, max_step, max_sole, dis_ok, rem_ok, reload_ok])

	# 4. Tight-turn & corner-cutting autopilot cases arrive cleanly with 0 collision violations
	var auto_cases := [
		Vector2(-68, 40), Vector2(-44, 148), Vector2(-40, 148), Vector2(-36, 68),
		Vector2(-20, 116), Vector2(-16, 116), Vector2(-12, 112), Vector2(20, 140),
		Vector2(36, 132), Vector2(48, 140), Vector2(100, 100), Vector2(100, 136),
	]
	for c in auto_cases:
		var p: Vector3 = country.surface(c)
		var h := 0.0
		for k in 8:
			if w._horse_fits(p, k * TAU / 8.0): h = k * TAU / 8.0; break
		w.reset_horse([c.x, c.y, h])
		w.mounted = true; w.transfer_time = 0.0; w.hero.position = p
		var ok_r: bool = game._route('calare_targ')
		var el := 0.0; var all_fit := true
		while not w.route.is_empty() and el < 120.0:
			w._physics_process(dt); el += dt
			if not w._horse_fits(w.horse.position, w.horse.rotation.y): all_fit = false
		var left: float = L.flat(w.horse.position).distance_to(SouthAtlas.PARK[1])
		check(ok_r and left < 1.5 and all_fit,
			'autopilot (%.0f,%.0f) arrived left=%.2fm t=%.1fs all_fit=%s' % [c.x, c.y, left, el, all_fit])

	# 5. All 4 steep western-ridge boundary cells yield cleanly (<8s), allow manual escape & safe reload
	for rc in [Vector2(-76, 24), Vector2(-76, 32), Vector2(-76, 48), Vector2(-76, 52)]:
		var p: Vector3 = country.surface(rc)
		var h := 0.0
		for k in 8:
			if w._horse_fits(p, k * TAU / 8.0): h = k * TAU / 8.0; break
		w.reset_horse([rc.x, rc.y, h])
		w.mounted = true; w.transfer_time = 0.0; w.hero.position = p
		game._route('calare_targ')
		var el := 0.0
		while not w.route.is_empty() and el < 15.0:
			w._physics_process(dt); el += dt
		var yielded: bool = w.route.is_empty() and el < 8.0
		for i in int(10.0 / dt):
			w.ride_step(Vector3(0, 0, -1), 1, dt)
		var man_moved := L.flat(w.horse.position).distance_to(rc)
		w.reset_horse([rc.x, rc.y, h])
		w.hero.position = Vector3(0, 0, 12.75)
		w.restore_position([rc.x, rc.y])
		var rel_ok: bool = w.can_walk(w.hero.position) and not Routes.path(L.flat(w.hero.position), SouthAtlas.PARK[1], w._route_point).is_empty()
		check(yielded and man_moved >= 6.0 and rel_ok,
			'steep ridge (%.0f,%.0f) yielded@%.1fs manual=%.1fm reload_safe=%s' % [rc.x, rc.y, el, man_moved, rel_ok])

	print('TIGHT_TURN_REGRESSION checks=%d failures=%d' % [checks, failures])
	quit(0 if failures == 0 else 1)
