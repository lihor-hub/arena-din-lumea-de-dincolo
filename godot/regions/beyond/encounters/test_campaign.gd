extends SceneTree
## Tests the integrated Beyond bouts, with the older Glass route and story boards
## already settled. The separate chapter walks test earning those prerequisites.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Beyond = preload('res://regions/beyond/encounters.gd')
const Plays = preload('res://regions/beyond/encounters/test_bout.gd')
const Bells = Journey.Bells
const SLOT := 'user://test-beyond-encounters.json'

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
	event.pressed = false
	root.push_input(event)

func walk_to(site: String) -> bool:
	if not game.route_to(site): return false
	for i in 7200:
		if game.valley.nearby == site: return true
		if game.valley.route.is_empty(): return false
		game.valley._physics_process(Plays.DT)
	return false

func open(id: String, entry: int) -> Beyond.Bout:
	press(KEY_E)
	for i in 16:
		if game.bell_page == id or game.mode != 'dialogue': break
		press(KEY_ENTER)
	if not check(game.mode == 'dialogue' and game.bell_page == id,'dialogue for '+id): return null
	var option := game.bell_choice_answers.find(entry)
	if not check(option >= 0,'combat entry shown for '+id): return null
	press((KEY_1+option) as Key if game.choice_page else KEY_ENTER)
	for child in game.get_children():
		if child is Beyond.Bout:
			child.set_physics_process(false)
			check(not game.valley.is_inside_tree(),'modal detaches the village')
			return child
	check(false,'campaign dispatch opens '+id)
	return null

func starting_save() -> Journey:
	var journey := Journey.new()
	var data := journey.data
	data.eve = Journey.Midsummer.STEPS.size()
	data.q = Journey.Tale.STEPS.size()
	data.choices = {'9':1,'17':1,'19':0}
	data.decisions = {'15':1}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): data.gold += 25
	journey.start_bells()
	for id in ['valley.wreath','valley.toader','valley.luca','valley.loom','valley.slate']:
		journey.resolve_bell(id,0)
	# Legacy completed Copper and Glass keep their original events and portal.
	data.bells.events.merge({'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':1,
		'copper.names':0,'copper.toll':0,'copper.forge':1,'copper.trail':0,
		'glass.shelter':0,'glass.reflection':0,'glass.luca':0,'glass.brothers':1})
	check(journey.travel_bells('well') == 'copper.well','legacy sealed gate takes the well')
	check(journey.travel_bells('copper.glass') == 'glass.entry','legacy Câmpie reaches the mountain')
	check(journey.travel_bells('glass.beyond') == 'beyond.entry','legacy Glass reaches Beyond')
	for id in ['beyond.threshold','beyond.well','beyond.table','beyond.name','beyond.promise']:
		check(journey.resolve_bell(id,0),'set up the chapter through '+id)
	return journey

func run() -> void:
	var id := 'beyond.pages'
	var event := Bells.event(id)
	if not check(event.get('combat',{}).values().has('ledger'),'story declares the integrated ledger bout'):
		game.free()
		quit(failures)
		return
	var initial := starting_save()
	check(initial.save(Journey.SITES.well,SLOT),'write private legacy-shaped save at beyond.entry')
	game.slot = SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	check(game.has_save,'campaign reads the migrated fixture')
	game._begin()
	var resolved := []
	game.bell_resolved.connect(func(event_id: String, answer: int): resolved.append([event_id,answer]))
	if check(walk_to(event.at),'walk to the ledger event'):
		var entry: int = event.combat.find_key('ledger')
		await verify_bout(id,entry,initial,resolved)
	await verify_followup('beyond.sluice',resolved)
	for decision in ['beyond.life','beyond.wall','beyond.death']:
		check(game.story.resolve_bell(decision,0),'settle non-combat prerequisite '+decision)
	if check(game._save(),'write both bell decisions before the rope'):
		game._title()
		game._begin()
		await verify_followup('beyond.bell',resolved)
	game.queue_free()
	await process_frame
	print('Beyond campaign checks=%d failures=%d resolutions=%s' % [checks,failures,resolved])
	quit(failures)

func verify_bout(id: String, entry: int, initial: Journey, resolved: Array) -> void:
	var bout := open(id,entry)
	if not bout: return
	press(KEY_ESCAPE)
	await process_frame
	await process_frame
	var balance: int = initial.data.gold
	check(game.mode == 'walk' and game.story.data.gold == balance,'retreat resumes exploration unpaid')
	check(resolved.is_empty() and not game.story.data.bells.events.has(id),'retreat leaves the event open')
	bout = open(id,entry)
	if not bout: return
	press(KEY_ENTER)
	bout.hero.rig.hp = 0
	bout.simulate(Plays.DT,Vector3.ZERO)
	check(bout.state == 'lost' and game.story.data.gold == balance,'defeat does not pay')
	press(KEY_R)
	check(bout.state == 'play' and bout.hero.rig.hp == bout.hero.rig.max_hp,'R retries at full health')
	Plays.alternate_route(bout)
	check(bout.result == 'counterplay','recover both pages without attacking')
	check(resolved.is_empty() and game.story.data.gold == balance,'held result waits for confirmation')
	var event := Bells.event(id)
	var answer: int = event.counterplay_answers[entry]
	var payout := Beyond.reward_for(id,event,answer)
	check(payout > 0 and payout == Bells.reward(id,answer),'catalog sends payment to Beyond')
	check(DirAccess.make_dir_absolute(SLOT+'.new') == OK,'block the temporary file at payout')
	press(KEY_ENTER)
	await process_frame
	await process_frame
	check(game.mode == 'bell_retry' and resolved.is_empty(),'failed payout has a retry and emits no completion')
	check(game.story.data.gold == balance and not game.story.data.bells.events.has(id),'failed payout leaves neither coins nor a result')
	check(DirAccess.remove_absolute(SLOT+'.new') == OK,'unblock the temporary file')
	press(KEY_ENTER)
	check(resolved == [[id,answer]],'confirmation emits the mapped result exactly once')
	var reload := Journey.new()
	check(reload.resume(SLOT) and reload.data.bells.events.get(id,-1) == answer and reload.data.gold == balance+payout,'private reload retains one payout and the mapped choice')
	check(reload.data.choices == initial.data.choices and reload.data.decisions == initial.data.decisions and reload.data.bells.anchor == 'beyond.entry','earlier choices and arrival anchor survive')
	check(not Bells.available(reload.data,id),'resolved fight cannot replay for coins')
	finish_reaction(id,answer)

func verify_followup(id: String, resolved: Array) -> void:
	var event := Bells.event(id)
	if not check(walk_to(event.at),'walk to '+id): return
	var entry: int = event.combat.keys()[0]
	var bout := open(id,entry)
	if not bout: return
	var count := resolved.size()
	var gold: int = game.story.data.gold
	press(KEY_ENTER)
	var zmeu := bout.key == 'zmeu'
	if zmeu: Plays.arms_route(bout)
	else: Plays.alternate_route(bout)
	if not check(bout.result == ('arms' if zmeu else 'counterplay'),'play the mapped challenge '+id): return
	check(resolved.size() == count and game.story.data.gold == gold,'earned result waits for confirmation '+id)
	press(KEY_ENTER)
	await process_frame
	await process_frame
	var answer: int = entry if zmeu else event.counterplay_answers[entry]
	check(resolved.size() == count+1 and resolved.back() == [id,answer],'confirm the expected answer '+id)
	var reload := Journey.new()
	check(reload.resume(SLOT) and reload.data.bells.events.get(id,-1) == answer and reload.data.gold == gold+Bells.reward(id,answer),
		'reload retains the expected answer and payout '+id)
	finish_reaction(id,answer)

func finish_reaction(id: String, answer: int) -> void:
	for _page in Bells.REGIONS.beyond.story.reaction(id,answer,game.story.data): press(KEY_E)
	check(game.mode=='walk','the reaction returns to the village after '+id)
