extends SceneTree
## Requires the three Copper story entries and dispatch/payout in the shared campaign.
## Run only in an imported private Godot copy and with a private XDG_DATA_HOME.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const Copper = preload('res://regions/copper/encounters.gd')
const Test = preload('res://regions/copper/encounters/test_bout.gd')
const SLOT := 'user://test-copper-bouts.json'

var game := Game.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error('FAIL '+label)
	return ok

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	var release := InputEventKey.new()
	release.keycode = key
	root.push_input(release)

func walk_to(site: String) -> bool:
	if not game.route_to(site): return false
	for i in 7200:
		if game.valley.nearby == site: return true
		if game.valley.route.is_empty(): return false
		game.valley._physics_process(Test.DT)
	return false

func find_bout() -> Node3D:
	for child in game.get_children():
		if child is Copper.Bout: return child
	return null

func open(id: String) -> Node3D:
	press(KEY_E)
	if not check(game.mode == 'dialogue' and game.bell_page == id,'dialogue for '+id): return null
	var entry: int = Bells.event(id).combat.keys()[0]
	var presented := game.bell_choice_answers.find(entry)
	if not check(presented >= 0,'combat option is presented for '+id): return null
	press((KEY_1+presented) as Key if game.choice_page else KEY_ENTER)
	var bout := find_bout()
	if not check(bout != null and not game.valley.is_inside_tree(),'modal combat for '+id): return null
	bout.set_physics_process(false)
	return bout

func make_save(sealed: bool) -> Journey:
	var journey := Journey.new()
	var data := journey.data
	data.eve = Journey.Midsummer.STEPS.size()
	data.q = Journey.Tale.STEPS.size()
	data.style = 1 if sealed else 2
	data.choices = {'9':int(sealed),'17':int(sealed),'19':int(sealed)}
	data.decisions = {'15':int(sealed)}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): data.gold += 25
	journey.start_bells()
	for id in ['valley.wreath','valley.toader','valley.luca','valley.loom','valley.slate']:
		journey.resolve_bell(id,0)
	# Exact foundation-era Târg record, before introduction of the full trial.
	data.bells.events.merge({'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':int(sealed)})
	if sealed:
		check(journey.travel_bells('well') == 'copper.well','legacy sealed gate uses the well')
	else:
		check(journey.travel_bells('market') == 'court.entry','unsealed save enters the court')
		check(journey.travel_bells('court.copper') == 'copper.entry','guide leads to the copper portal')
	journey.resolve_bell('copper.names',0)
	for id in ['copper.ilinca','copper.toll','copper.tally','copper.serban','copper.lina','copper.tracks']:
		if not Bells.event(id).is_empty(): check(journey.resolve_bell(id,0),'arrived with the previous clue '+id)
	return journey

func check_legacy_return(sealed: bool) -> void:
	var legacy := make_save(sealed)
	var record: Dictionary = legacy.data.bells.events
	for id in ['copper.ilinca','copper.tally','copper.serban','copper.lina','copper.tracks']:
		record.erase(id)
	record.merge({'copper.forge':1,'copper.trail':0})
	var slot := 'user://test-copper-completed-legacy.json'
	check(legacy.save(Journey.SITES.well if sealed else Journey.SITES.market,slot),'write shipped six-event format with a completed chapter')
	var reload := Journey.new()
	if not check(reload.resume(slot),'finished legacy Câmpie still validates'): return
	check(Bells.portal(reload.data,'copper.glass') == 'glass.entry','legacy exit still reaches Munții de Sticlă')
	for id in Copper.BOUTS:
		check(not Bells.available(reload.data,id),'legacy record does not replay '+id)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var sealed := 'well' in args
	var armed := 'arms' in args
	for id in Copper.BOUTS:
		if not check(Bells.event(id).has('combat'),'combat entry exists for '+id):
			game.free()
			quit(failures)
			return
	var initial := make_save(sealed)
	check(initial.save(Journey.SITES.well if sealed else Journey.SITES.market,SLOT),'write legacy-shaped private save')
	game.slot = SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	check(game.has_save,'campaign reads the imported legacy save')
	game._begin()
	var resolved := []
	game.bell_resolved.connect(func(id: String, answer: int): resolved.append([id,answer]))
	var balance: int = initial.data.gold
	for id in Copper.BOUTS:
		var event := Bells.event(id)
		if not check(walk_to(event.at),'walk to '+event.at): break
		var bout := open(id)
		if not bout: break
		press(KEY_ESCAPE)
		await process_frame
		await process_frame
		check(game.mode == 'walk' and game.story.data.gold == balance,'retreat leaves gold intact and resumes exploration')
		check(not game.story.data.bells.events.has(id) and game.valley.nearby == event.at,'retreat preserves site and leaves encounter open')
		bout = open(id)
		if not bout: break
		press(KEY_ENTER)
		if id == 'copper.convoy_guard':
			bout.hero.rig.hp = 0
			bout.simulate(Test.DT,Vector3.ZERO)
			check(bout.state == 'lost' and game.story.data.gold == balance,'defeat does not award gold')
			press(KEY_R)
			check(bout.state == 'play' and bout.hero.rig.hp == bout.hero.rig.max_hp,'R restarts the bout with recovered resources')
		if armed: Test.play_armed(bout)
		else: Test.play_unarmed(bout)
		var expected := 'arms' if armed else 'counterplay'
		var entry: int = event.prompts.keys()[0]
		var answer: int = entry if armed else event.counterplay_answers[entry]
		check(bout.result == expected,'bout reached '+expected+' at '+id)
		var reward := Copper.reward_for(id,event,answer)
		balance += reward
		press(KEY_ENTER)
		await process_frame
		await process_frame
		check(game.mode == 'walk' and not resolved.is_empty() and resolved.back() == [id,answer],'confirmation resolves indexed outcome')
		var reload := Journey.new()
		check(reload.resume(SLOT) and reload.data.bells.events.get(id,-1) == answer and reload.data.gold == balance,'exactly one validated payout and outcome on disk')
		check(reload.data.choices == initial.data.choices and reload.data.decisions == initial.data.decisions and reload.data.bells.anchor == initial.data.bells.anchor,'older choices and portal anchor retained')
		check(not Copper.try_start(game,id,entry) and game.story.data.gold == balance,'resolved combat cannot be replayed for coins')
		if id == 'copper.convoy_guard' and not Bells.event('copper.sluice').is_empty():
			# The puzzle lane has its own controls test. Record those finished
			# decisions here so this fixture can enter both bouts downstream.
			for previous in ['copper.convoy','copper.stranger','copper.plate','copper.halves','copper.join','copper.achim','copper.copies','copper.quarrel','copper.braces','copper.sluice']:
				check(game.story.resolve_bell(previous,1 if previous == 'copper.sluice' else 0),'prepared upstream event '+previous)
			game.valley.region.restore(game.story.data)
	game.queue_free()
	await process_frame
	await process_frame
	check_legacy_return(sealed)
	print('Copper campaign checks=%d failures=%d sealed=%s arms=%s events=%s' % [checks,failures,sealed,armed,resolved])
	quit(failures)
