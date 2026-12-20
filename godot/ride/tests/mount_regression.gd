extends SceneTree
# Regression for "E says approach the horse while standing next to it".
const L = preload('res://ride/layout.gd')
const SouthAtlas = preload('res://ride/atlas.gd')
const Demo = preload('res://ride/campaign.tscn')
const OldJourney = preload('res://journey.gd')
var fail := 0
var checks := 0
var game
var world

func _initialize() -> void: call_deferred('_run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	fail += 1
	printerr('FAIL: ', label)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func settle(seconds: float) -> Dictionary:
	# Run physics at 120 Hz; record whether the hero ever stood inside the horse or a blocked cell.
	var clean := true
	var travelled := 0.0
	var last: Vector3 = world.hero.position
	for i in int(seconds*120):
		world._physics_process(1.0/120)
		game._track_field('',1.0/120)
		if not world.mounted and world.transfer_time == 0.0:
			if not world.can_walk(world.hero.position): clean = false
		travelled += L.flat(last).distance_to(L.flat(world.hero.position))
		last = world.hero.position
		if world.mounted and world.transfer_time == 0.0 and not world.mount_pending: break
	return {'clean':clean,'travelled':travelled}

func dismount() -> void:
	for i in 60: world.ride_step(Vector3.ZERO,0,1.0/120)
	key(KEY_E)
	while world.transfer_time > 0.0: world._physics_process(1.0/120)

func park(q: Vector2, yaw: float) -> bool:
	world.reset_horse([q.x,q.y,yaw])
	return L.flat(world.horse.position).distance_to(q) < .02

func approach_from(local: Vector3, code: Key, label: String) -> Dictionary:
	var p: Vector3 = world.ground.surface(world.horse.to_global(local))
	if not world.can_walk(p): return {'skipped':true}
	world.route.clear()
	world.mount_pending = false
	world.hero.position = p
	game._track_field('',1.0/120)
	var shown: String = game._field_action.text if game._field_action.visible else ''
	var prompt: Dictionary = world.mount_prompt()
	var aligned: bool = shown == 'E   ·   Urcă pe murg' and prompt.get('action','') == 'Urcă pe murg'
	key(code)
	var run: Dictionary = settle(6.0)
	var ok: bool = world.mounted
	check(aligned, label+' prompt shows Urcă pe murg (got "%s")'%shown)
	check(ok, label+' mounts')
	check(run.clean, label+' approach never crosses horse or obstacles')
	if ok: dismount()
	check(not world.mounted, label+' dismounts')
	return {'ok':ok,'travelled':run.travelled,'aligned':aligned}

func _run() -> void:
	var profile := 'user://mount-regression.json'
	var fixture := OldJourney.new()
	fixture.create('Toma',2,1)
	fixture.data.eve = 0
	check(fixture.save(OldJourney.START,profile),'fixture writes')
	game = Demo.instantiate()
	game.slot = profile
	root.add_child(game)
	await process_frame
	game._begin()
	world = game.ride_world
	world.route.clear()
	world.active = true

	# 1. Prologue: contextual reason, aligned between prompt and E, no mount.
	world.hero.position = world.ground.surface(world.horse.to_global(Vector3(0,0,8)))
	key(KEY_E)
	check('prolog' in game.ui.message.text,'E 8 m away in prologue names the prologue: '+game.ui.message.text)
	world.hero.position = world.ground.surface(world.horse.to_global(Vector3(.04,0,1.05)))
	game._track_field('',1.0/120)
	check(game._field_action.visible and 'prolog' in game._field_action.text,'prologue prompt names the prologue: '+game._field_action.text)
	key(KEY_E)
	check(not world.mounted and 'prolog' in game.ui.message.text,'E in prologue explains prologue: '+game.ui.message.text)
	game.story.data.eve = OldJourney.Midsummer.STEPS.size()
	game._track_field('',1.0/120)
	check(game._field_action.text == 'E   ·   Urcă pe murg','finishing prologue unlocks prompt without leaving walk mode')

	# 2. Approach from head, tail, both flanks, diagonals; E, Enter and keypad Enter.
	var starts := {
		'head close':Vector3(1.45,0,0), 'head far':Vector3(2.4,0,.2), 'tail close':Vector3(-1.4,0,0), 'tail far':Vector3(-2.3,0,-.2),
		'left flank far':Vector3(0,0,2.2), 'right flank far':Vector3(0,0,-2.2), 'left saddle':Vector3(.04,0,1.05), 'right saddle':Vector3(.04,0,-1.05),
		'front-left':Vector3(1.6,0,1.6), 'front-right':Vector3(1.6,0,-1.6), 'rear-left':Vector3(-1.5,0,1.5), 'rear-right':Vector3(-1.5,0,-1.5),
	}
	var codes := [KEY_E, KEY_ENTER, KEY_KP_ENTER]
	var spots := {'acasă':[L.HORSE_HOME.x, L.HORSE_HOME.z, 0.0], 'Spre piață':[SouthAtlas.PARK[0].x, SouthAtlas.PARK[0].y, PI*.5], 'Spre târg':[SouthAtlas.PARK[1].x, SouthAtlas.PARK[1].y, PI*.5], 'Fâneața':[-35.0,50.0,2.2]}
	var n := 0
	for spot in spots:
		var row: Array = spots[spot]
		if not park(Vector2(row[0],row[1]),row[2]):
			print('SPOT skipped (horse does not fit) ',spot)
			continue
		for name in starts:
			var r: Dictionary = approach_from(starts[name], codes[n%3], '%s/%s/%s'%[spot,name,OS.get_keycode_string(codes[n%3])])
			n += 1
			if r.has('skipped'): print('START skipped (not walkable) ',spot,'/',name)
			else: print('MOUNT %s/%s ok=%s walked=%.2f m'%[spot,name,r.ok,r.travelled])

	# 3. Coverage within reach: every walkable cell within 2.75 m must offer an aligned action or a reason.
	park(Vector2(L.HORSE_HOME.x,L.HORSE_HOME.z),0.0)
	var cells := 0
	var actionable := 0
	var silent := 0
	for zi in range(-14,15):
		for xi in range(-14,15):
			var local := Vector3(xi*.2,0,zi*.2)
			if Vector2(local.x,local.z).length() > 2.7: continue
			var p: Vector3 = world.ground.surface(world.horse.to_global(local))
			if not world.can_walk(p): continue
			world.hero.position = p
			cells += 1
			var prompt: Dictionary = world.mount_prompt()
			if prompt.get('action','')=='Urcă pe murg': actionable += 1
			elif not prompt.has('reason'): silent += 1
			else: print('REASON CELL local=',local,' world=',p,' ',prompt.get('short',''),' side+',world._side_clear(1),' side-',world._side_clear(-1))
	print('COVERAGE home: walkable %d, Urcă pe murg %d, silent %d'%[cells,actionable,silent])
	check(silent == 0 and actionable == cells,'every walkable cell near the home horse offers mounting')

	# 4. Movement keys cancel the assisted approach (no forced walking).
	world.hero.position = world.ground.surface(world.horse.to_global(Vector3(2.4,0,0)))
	key(KEY_E)
	check(world.mount_pending,'approach starts')
	world.cancel_mount_approach()
	check(not world.mount_pending and world.route.is_empty(),'approach cancels cleanly')

	# 5. Weapon drawn gets its own reason.
	world.hero.position = world.ground.surface(world.horse.to_global(Vector3(.04,0,1.05)))
	world.hunt.drawn = true
	check('X' in world.mount_prompt().get('reason',''),'drawn weapon explains X')
	world.hunt.drawn = false

	# 6. Other interactions keep priority and still work.
	world.hero.position = world.ground.surface(Vector3(7.75,0,32.80))
	check(world.country_stop()=='calare_grajd','Grigore stop still reachable')
	key(KEY_E)
	check(game.mode=='dialogue','E near Grigore still opens his dialogue')
	game._walk()
	world.active = true
	world.hero.position = world.ground.surface(Vector3(87.2,0,96))
	key(KEY_E)
	check(game.mode=='dialogue','E at the spring still opens the spring')
	game._walk()
	world.active = true

	# 7. Save, reload in a new instance, approach again from the tail.
	park(Vector2(-35,50),2.2)
	world.hero.position = world.ground.surface(world.horse.to_global(Vector3(-2.2,0,0)))
	check(game._save(),'save writes')
	var saved_horse: Vector3 = world.horse.position
	game.queue_free()
	await process_frame
	game = Demo.instantiate()
	game.slot = profile
	root.add_child(game)
	await process_frame
	game._begin()
	world = game.ride_world
	world.route.clear()
	world.active = true
	check(L.flat(world.horse.position).distance_to(L.flat(saved_horse))<.05 and not world.mounted,'reload keeps parked horse, hero on foot')
	check(game.story.data.style==2 and game.story.data.coat==1,'reload keeps hero style and coat')
	var r2: Dictionary = approach_from(Vector3(-2.2,0,0), KEY_E, 'after reload/tail')
	check(r2.get('ok',false),'mount after reload')

	print('MOUNT REGRESSION %d checks / %d failures'%[checks,fail])
	quit(1 if fail else 0)
