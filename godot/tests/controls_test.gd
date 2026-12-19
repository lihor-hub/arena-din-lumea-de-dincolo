extends SceneTree

const CombatInput = preload('res://controls/combat_input.gd')
const Action = CombatInput.Action
const Fighter = preload('res://fighter.gd')
const Duel = preload('res://duel.gd')
const Campaign = preload('res://campaign.tscn')
const Journey = preload('res://journey.gd')
const DT := 1.0 / 120.0

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok:
		failures += 1

func key(code: Key, down := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.echo = echo
	return event

func mouse(button: MouseButton, down := true, at := Vector2(640, 360)) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.global_position = at
	event.pressed = down
	return event

func deliver(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func adapter() -> void:
	var controls := CombatInput.new()
	for age in [0, 23, 24, 25]:
		controls.handle_event(key(KEY_J))
		var stayed_pending := true
		for tick in age:
			var unready := controls.consume(DT, false)
			stayed_pending = stayed_pending and unready == Action.NONE
		check(stayed_pending, 'no early consumption at age %d' % age)
		check(controls.consume(DT, true) == (Action.QUICK if age < 24 else Action.NONE), 'command age %d' % age)
		check(controls.consume(DT, true) == Action.NONE, 'one command consumed at most once')
	controls.handle_event(key(KEY_J))
	controls.handle_event(key(KEY_K))
	controls.handle_event(key(KEY_J, true, true))
	controls.handle_event(key(KEY_J, false))
	check(controls.consume(DT, true) == Action.HEAVY, 'latest press wins, echo and release preserve it')
	controls.handle_event(mouse(MOUSE_BUTTON_RIGHT))
	controls.handle_event(key(KEY_L))
	controls.handle_event(mouse(MOUSE_BUTTON_LEFT))
	check(controls.consume(DT, true) == Action.NONE, 'guard takes priority over attack')
	controls.observe_release(mouse(MOUSE_BUTTON_RIGHT, false))
	check(controls.guarding(), 'keyboard guard survives mouse release')
	controls.observe_release(key(KEY_L, false))
	check(controls.consume(DT, true) == Action.QUICK, 'release unblocks buffered attack')
	controls.handle_event(key(KEY_L))
	controls.handle_event(key(KEY_I))
	check(controls.consume(DT, true) == Action.WARD, 'ward may replace guard')
	controls.handle_event(key(KEY_SHIFT))
	check(controls.consume(DT, true) == Action.NONE, 'Shift waits for direction')
	controls.handle_event(key(KEY_RIGHT))
	check(controls.consume(DT, true) == Action.STEP and controls.step_direction == Vector2.RIGHT, 'Shift uses supplied arrow direction')
	controls.handle_event(key(KEY_UP))
	check(is_equal_approx(controls.movement().length(), 1.0), 'normalized diagonal')
	controls.handle_event(key(KEY_SPACE))
	controls.observe_release(key(KEY_RIGHT, false))
	controls.observe_release(key(KEY_UP, false))
	check(controls.consume(DT, true) == Action.DODGE and controls.step_direction.x > 0 and controls.step_direction.y < 0, 'dodge retains direction at press')
	controls.handle_event(key(KEY_K))
	controls.sync_pointer(Input.MOUSE_MODE_VISIBLE)
	check(not controls.guarding() and controls.pending == Action.NONE and controls.movement() == Vector2.ZERO, 'pointer change clears all input')
	controls.sync_pointer(Input.MOUSE_MODE_CAPTURED)
	check(not controls.guarding(), 'recapture does not restore guard')
	check(not controls.handle_event(mouse(MOUSE_BUTTON_WHEEL_UP)), 'scroll is left to camera')
	check(not controls.handle_event(mouse(MOUSE_BUTTON_LEFT), false), 'capture request is left to camera')
	check(not controls.handle_event(key(KEY_U)) and not controls.handle_event(key(KEY_Q)), 'unavailable bow and gift are left unbound')
	controls.allow_bow = true
	controls.handle_event(key(KEY_U))
	check(controls.consume(DT, true) == Action.SHOT, 'Arcaș bow uses U')
	controls.allow_bow = false
	controls.legacy_u_high = true
	controls.handle_event(key(KEY_U))
	check(controls.consume(DT, true) == Action.HIGH, 'hunt U alias remains available')

func duel_events() -> void:
	var duel := Duel.new()
	root.add_child(duel)
	duel.set_physics_process(false)
	deliver(mouse(MOUSE_BUTTON_LEFT))
	deliver(mouse(MOUSE_BUTTON_LEFT, false))
	duel._physics_process(DT)
	check(not duel.challenge.visible and duel.hero.state == 'ready', 'confirmation click cannot attack')
	deliver(mouse(MOUSE_BUTTON_LEFT))
	duel._physics_process(DT)
	check(duel.hero.attack == Fighter.QUICK and duel.hero.clock == 0.0, 'duel press starts quick wind-up on next tick before release')
	deliver(mouse(MOUSE_BUTTON_LEFT, false))
	duel.restart()
	deliver(key(KEY_W))
	deliver(key(KEY_J))
	duel._physics_process(DT)
	check(duel.hero.attack == Fighter.HIGH and is_zero_approx(duel.hero.position.z), 'W/J retains vertical cut on a side-on plane')
	deliver(key(KEY_J, false))
	deliver(key(KEY_W, false))
	duel.restart()
	deliver(mouse(MOUSE_BUTTON_RIGHT))
	duel._physics_process(DT)
	check(duel.hero.state == 'guard', 'duel secondary is a held guard')
	deliver(key(KEY_SPACE))
	duel._physics_process(DT)
	check(duel.hero.state == 'step' and duel.hero.step_direction < 0, 'neutral Space dodges away even while guarding')
	deliver(key(KEY_SPACE, false))
	deliver(mouse(MOUSE_BUTTON_RIGHT, false))
	duel.restart()
	deliver(key(KEY_A))
	deliver(key(KEY_L))
	deliver(mouse(MOUSE_BUTTON_LEFT))
	duel.process_mode = Node.PROCESS_MODE_DISABLED
	duel.process_mode = Node.PROCESS_MODE_INHERIT
	duel._physics_process(DT)
	check(duel.hero.state == 'ready' and is_zero_approx(duel.hero.speed), 'campaign-style process disable clears buffered and held input')
	deliver(key(KEY_A, false))
	deliver(key(KEY_L, false))
	deliver(mouse(MOUSE_BUTTON_LEFT, false))
	duel.free()

func hunt_events() -> void:
	var game := Campaign.instantiate()
	root.add_child(game)
	await process_frame
	game.free_cursor = true
	game.valley.set_portrait(false)
	game._walk()
	game.valley.set_physics_process(false)
	var hunt: Node3D = game.valley.hunt
	check(hunt.set_drawn(true, game.story.data), 'entered the real campaign hunt')
	game._hunt_screen()

	var cover := Button.new()
	game.ui.put(cover, 430, 240, 260, 100)
	var clicks := [0]
	cover.pressed.connect(func() -> void: clicks[0] += 1)
	deliver(mouse(MOUSE_BUTTON_LEFT, true, Vector2(500, 300)))
	deliver(mouse(MOUSE_BUTTON_LEFT, false, Vector2(500, 300)))
	hunt.tick(DT)
	check(clicks[0] == 1 and hunt.held.state == 'ready', 'hunt overlay receives click without combat')
	cover.hide()

	deliver(mouse(MOUSE_BUTTON_LEFT, true, Vector2(680, 380)))
	hunt.tick(DT)
	check(hunt.held.attack == Fighter.QUICK and hunt.held.clock == 0.0, 'free-cursor hunt begins quick cut before release')
	deliver(mouse(MOUSE_BUTTON_LEFT, false, Vector2(680, 380)))
	hunt.held.begin('ready')
	deliver(mouse(MOUSE_BUTTON_RIGHT))
	hunt.tick(DT)
	check(hunt.held.state == 'guard', 'free-cursor hunt has right hold guard')
	cover.show()
	deliver(mouse(MOUSE_BUTTON_RIGHT, false, Vector2(500, 300)))
	hunt.tick(DT)
	check(hunt.held.state == 'ready', 'releasing over GUI clears hunt guard')
	cover.hide()
	deliver(key(KEY_Y))
	hunt.tick(DT)
	check(hunt.held.attack == Fighter.HIGH, 'hunt supports common Y high cut')
	deliver(key(KEY_Y, false))
	hunt.held.begin('ready')
	deliver(key(KEY_SPACE))
	hunt.tick(DT)
	check(hunt.held.state == 'step', 'hunt supports neutral Space dodge')
	deliver(key(KEY_SPACE, false))
	hunt.held.begin('ready')
	deliver(key(KEY_D))
	deliver(key(KEY_L))
	deliver(key(KEY_K))
	game._rest_hunt()
	game._hunt_screen()
	hunt.tick(DT)
	check(hunt.held.state == 'ready' and not hunt.controls.guarding() and hunt.controls.movement() == Vector2.ZERO, 'hunt pause clears queued cut, guard and movement')
	deliver(key(KEY_D, false))
	deliver(key(KEY_L, false))
	deliver(key(KEY_K, false))
	if DisplayServer.get_name() != 'headless':
		game.free_cursor = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		deliver(mouse(MOUSE_BUTTON_LEFT))
		hunt.tick(DT)
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and hunt.held.state == 'ready', 'first direct-look click captures without swinging')
		deliver(mouse(MOUSE_BUTTON_LEFT, false))
		deliver(mouse(MOUSE_BUTTON_RIGHT))
		check(hunt.controls.guarding(), 'captured right press activates guard')
		deliver(key(KEY_ALT))
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not hunt.controls.guarding(), 'Option releases capture and clears held guard')
		deliver(mouse(MOUSE_BUTTON_RIGHT, false))
		deliver(key(KEY_ALT, false))
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not hunt.controls.guarding(), 'recapture keeps guard clear')
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.free()
	await process_frame

func regional_events() -> void:
	const Court = preload('res://regions/court/encounters/bout.gd')
	const Copper = preload('res://regions/copper/encounters/bout.gd')
	var bouts := [Court.new(), Copper.new()]
	for bout: Node3D in bouts:
		var data := Journey.new().data
		data.style=1
		bout.configure('postern' if bout is Court else 'levee',data)
		root.add_child(bout)
		bout.set_physics_process(false)
		bout.begin()
		deliver(key(KEY_RIGHT))
		bout._physics_process(DT)
		deliver(key(KEY_RIGHT,false))
		check(bout.hero.position.x>bout.hero.home.x,'regional bout accepts arrow movement')
		deliver(mouse(MOUSE_BUTTON_RIGHT))
		bout._physics_process(DT)
		check(bout.hero.rig.state=='guard','regional right click holds guard')
		deliver(mouse(MOUSE_BUTTON_RIGHT,false))
		deliver(key(KEY_SPACE))
		bout._physics_process(DT)
		check(bout.hero.rig.state=='step','regional Space retreats without held direction')
		deliver(key(KEY_SPACE,false))
		deliver(key(KEY_ESCAPE))
		check(bout.state=='pause' and not bout.controls.guarding(),'regional Escape pauses and clears guard')
		deliver(key(KEY_ESCAPE,false))
		deliver(key(KEY_J))
		deliver(key(KEY_J,false))
		deliver(key(KEY_ENTER))
		deliver(key(KEY_ENTER,false))
		check(bout.state=='play' and bout.controls.pending==CombatInput.Action.NONE,'regional pause does not buffer cuts')
		if bout is Copper:
			deliver(key(KEY_E))
			check(bout.interaction_held,'Copper retains held E at its wheels')
			deliver(key(KEY_E,false))
			check(not bout.interaction_held,'Copper releases E')
		bout.free()
		await process_frame

func run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	adapter()
	duel_events()
	await hunt_events()
	await regional_events()
	print('Controls failures: %d' % failures)
	quit(failures)
