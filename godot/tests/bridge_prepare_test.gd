extends SceneTree

const Game = preload('res://campaign.gd')
const Young = preload('res://enemies/zmeu_tanar/combat.gd')
const Journey = preload('res://journey.gd')
const SLOT := 'user://test-bridge-prepare.json'

var game := Game.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
	print(('PASS ' if ok else 'FAIL ') + label)
	return ok

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event)

func press(code: Key) -> void:
	key(code, true)
	key(code, false)

func run() -> void:
	var saved := Journey.new()
	saved.data.eve = Journey.Midsummer.STEPS.size()
	saved.data.q = 1
	saved.data.decisions = {'1': 0}
	saved.data.arc = Journey.Threads.ARCS[1].size()
	saved.data.style = 1
	saved.data.coat = 2
	if not check(saved.save(Journey.SITES.bridge, SLOT), 'write isolated bridge save'):
		quit(1)
		return
	game.slot = SLOT
	root.add_child(game)
	await process_frame
	check(game.mode == 'title' and game.bridge_view == null, 'title does not prepare bridge')
	game._begin()
	# Advance one preparation phase at a time through the campaign process.
	game.set_process(false)
	game.valley.set_physics_process(false)
	game.valley.nearby = 'bridge'
	press(KEY_E)
	if not check(game.mode == 'dialogue' and game.voice.stream != null, 'bridge opens voiced dialogue'):
		quit(1)
		return
	var spoken := game.voice.stream
	for frame in 20:
		game._prepare_bridge()
		await process_frame
	if not check(game.bridge_prepared, 'bridge finishes staged preparation during dialogue'):
		quit(1)
		return
	var ready := game.bridge_duel
	check(ready.physical_boss is Young and ready.physical_boss.action == 0,
		'Preparation constructs an idle young Zmeu controller')
	check(game.mode == 'dialogue' and game.voice.stream == spoken, 'preparation preserves dialogue and voice')
	check(ready.elapsed == 0 and ready.hero.hp == ready.hero.max_hp, 'staged duel does not simulate')
	press(KEY_J)
	press(KEY_U)
	check(ready.queued == 0, 'dialogue input does not reach staged duel')

	press(KEY_ESCAPE)
	check(game.mode == 'walk' and game.duel == null, 'decline returns immediately to walking')
	press(KEY_I)
	check(game.mode == 'inventory' and game.bridge_view == null, 'inventory invalidates equipment snapshot')
	await process_frame
	press(KEY_ESCAPE)
	game.valley.nearby = 'bridge'
	press(KEY_E)
	game._prepare_bridge()
	game._prepare_bridge()
	var partial := game.bridge_duel
	check(partial != null and not game.bridge_prepared, 'challenge can be accepted partway through preparation')
	press(KEY_E)
	if not check(game.mode == 'duel' and game.duel == partial, 'confirmation immediately activates partial duel'):
		quit(1)
		return
	game.duel.set_physics_process(false)
	check(game.duel.physical_boss is Young and game.duel.physical_boss.is_inside_tree(),
		'Partial preparation finishes and transfers the physical controller')
	check(game.duel.camera.is_current() and game.duel.camera.get_viewport() == root, 'duel camera transfers to main viewport')
	check(game.duel.hero.bow != null and game.duel.campaign.coat == 2, 'saved class and outfit reach duel')
	check(not game.duel.challenge.visible and not game.duel.prompt_panel.visible, 'no second confirmation')
	press(KEY_U)
	check(game.duel.queued == game.duel.Fighter.SHOT, 'bow input reaches promoted duel')
	key(KEY_L, true)
	check(game.duel.controls.guarding(), 'guard input reaches promoted duel')
	key(KEY_L, false)
	check(not game.duel.controls.guarding(), 'guard release reaches promoted duel')
	press(KEY_ESCAPE)
	check(game.duel_paused, 'pause works after promotion')
	press(KEY_ESCAPE)
	game.duel.set_physics_process(false)

	game.duel.hero.hp = 0
	game.duel._physics_process(1.0 / 120)
	game.duel.elapsed = 0.6
	press(KEY_ENTER)
	await process_frame
	check(game.mode == 'walk' and game.duel == null, 'defeat returns to bridge')
	check(saved.resume(SLOT) and saved.data.q == 1, 'defeat preserves retry in save')

	game.valley.nearby = 'bridge'
	press(KEY_E)
	for frame in 20:
		game._prepare_bridge()
		await process_frame
	var rematch := game.bridge_duel
	var prepared_controller := rematch.physical_boss
	press(KEY_E)
	check(game.duel == rematch and rematch.hero.hp == rematch.hero.max_hp, 'prepared rematch starts with full health')
	game.duel.set_physics_process(false)
	check(game.duel.physical_boss == prepared_controller, 'Promotion retains the prepared controller')
	game.duel.foe.hp = 0
	game.duel._physics_process(1.0 / 120)
	game.duel.elapsed = 0.6
	press(KEY_ENTER)
	await process_frame
	check(game.mode == 'walk' and saved.resume(SLOT) and saved.data.q == 2, 'victory advances the saved story once')
	check(game.bridge_view == null and game.duel == null, 'victory releases the prepared arena')
	DirAccess.remove_absolute(SLOT)
	print('Bridge preparation checks: %d, failures: %d' % [checks, failures])
	quit(int(failures > 0))
