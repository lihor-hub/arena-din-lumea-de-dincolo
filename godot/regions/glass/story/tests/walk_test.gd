extends SceneTree
## Plays the Glass Mountains in the real campaign from a save that just finished Copper:
## the ridge floor, tracker walking, viewport keys for every lead-in, choice, story board,
## lane board (lamp, climb, Luca's mirror) and bout, a reload mid-chapter, optional scenes,
## the brothers, the forgotten village and the way back.
##   godot --headless -s regions/glass/story/tests/walk_test.gd -- <route 0..4>
## Set GLASS_CAPTURES to an existing directory for optional rendered evidence (not headless).

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Story = preload('res://regions/glass/story.gd')
const F = preload('res://regions/glass/story/facts.gd')
const Canon = preload('res://regions/glass/story/canon.gd')
const Puzzles = preload('res://regions/glass/story/puzzles.gd')
const Fixture = preload('res://regions/glass/story/tests/fixture.gd')
const Bells = Journey.Bells
var SLOT := 'user://test-glass-story.json'
const DT := 1.0/120.0
const LIGHTS := 'res://regions/glass/interactions/tests/activity_test.gd'
const DRIVERS := 'res://regions/glass/encounters/test_bout.gd'
const Climb = preload('res://regions/glass/interactions/tests/journey_test.gd')
## [prior campaign, answers, optional scenes, bout outcomes by event].
const ROUTES := [
	[{'style':0,'fate':'sluice','bronze':-1,'married':true},
		{'glass.ruxandra':0,'glass.veta':0,'glass.keepsake':1,'glass.ascent':0,'glass.pass_guard':0,'glass.guardian':2,'glass.costea':1,'glass.brothers':0},
		['glass.signal','glass.gavril','glass.tally','glass.lamp'],{'glass.pass_guard':'arms'}],
	[{'style':1,'sealed':true,'fate':'bell','bronze':0,'married':false,'petru':true},
		{'glass.ruxandra':1,'glass.veta':2,'glass.keepsake':2,'glass.ascent':1,'glass.nistor':1,'glass.mine_guard':1,'glass.costea':2,'glass.brothers':1},
		['glass.petru','glass.gavril','glass.lamp'],{'glass.mine_guard':'counterplay'}],
	[{'style':2,'fate':'tongue','bronze':1,'married':true},
		{'glass.ruxandra':0,'glass.veta':1,'glass.keepsake':0,'glass.ascent':0,'glass.pass_guard':1,'glass.guardian':0,'glass.costea':0,'glass.brothers':0},
		['glass.signal'],{'glass.pass_guard':'counterplay','glass.guardian':'arms'}],
	[{'style':0,'fate':'legacy','married':false,'petru':true},
		{'glass.ruxandra':1,'glass.veta':1,'glass.keepsake':2,'glass.ascent':1,'glass.nistor':0,'glass.mine_guard':2,'glass.costea':1,'glass.brothers':1},
		['glass.petru','glass.gavril','glass.signal'],{}],
	[{'style':1,'fate':'tongue','petru':true},
		{'glass.ruxandra':0,'glass.veta':2,'glass.keepsake':2,'glass.ascent':0,'glass.pass_guard':2,'glass.guardian':2,'glass.costea':2,'glass.brothers':1},
		['glass.gavril','glass.signal'],{}],
]

var game := Game.new()
var failures := 0
var met := 0
var words_read := 0
var steps := 0
var board_keys := 0
var combat_seconds := 0.0
var bouts_opened := 0
var scene_lines := 0
var resolved: Array[String] = []
var lights: Script
var drivers: Script
var captures:=OS.get_environment('GLASS_CAPTURES')
var fail_writes := false

func capture(label: String) -> void:
	if captures.is_empty() or DisplayServer.get_name()=='headless': return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(captures.path_join(label+'.png'))==OK,'capture '+label)

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		failures+=1
	return ok

func push(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	root.push_input(event)
	var release:=InputEventKey.new()
	release.keycode=key
	root.push_input(release)

func walk_to(id: String) -> bool:
	if game.valley.nearby==id: return true
	if game.valley.goal==id: push(KEY_SPACE)
	elif not check(game.route_to(id),'plot '+id): return false
	for i in 20000:
		if game.valley.nearby==id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		steps+=1
	return check(false,'reach %s from %s at %s'%[id,game.valley.nearby,game.valley.hero.position])

func travel(from: String, landing: String) -> bool:
	if not walk_to(from): return false
	push(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	return check(game.valley.nearby==landing and game.mode=='walk','through %s to %s (at %s, %s)'%[from,landing,game.valley.nearby,game.mode])

func board_view() -> Control:
	for child in game.ui.page.get_children():
		if child.has_method('resolve') and child.has_method('key_action'): return child
	return null

func read(line: Dictionary) -> void:
	words_read+=str(line.words).split(' ').size()
	scene_lines+=1

func interact(id: String, answer: int, outcomes: Dictionary) -> bool:
	var step:=Bells.event(id)
	if not walk_to(step.at): return false
	check(Bells.at_site(game.story.data,step.at)==id,'E at %s opens %s'%[step.at,id])
	var page:=Bells.page(game.story.data,id)
	check(page.get('words','#')==Story.page(id,game.story.data).get('words',''),'catalog shows story text for '+id)
	var expected:=answer
	push(KEY_E)
	var lead: Array = page.get('lead_in',[])
	if id=='glass.costea':
		push(KEY_ESCAPE)
		check(game.mode=='walk' and not game.story.data.bells.events.has(id),'leaving a lead-in commits nothing')
		push(KEY_E)
	for line in lead:
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'lead-in before '+id)
		read(line)
		push(KEY_E)
	met+=1
	words_read+=str(page.get('words','')).split(' ').size()
	match game.mode:
		'bell_activity':
			var view:=board_view()
			if not check(view!=null,'board view for '+id): return false
			push(KEY_E)
			await capture(id)
			if id in Puzzles.BOARDS:
				var correct: int=view.sim.steps[0][2]
				push(KEY_1+(correct+1)%3)
				check(not view.notice.text.is_empty() and not game.story.data.bells.events.has(id),'a wrong first move explains itself on '+id)
				push(KEY_H)
				push(KEY_R)
				for key in view.sim.solution(): push(KEY_1+key)
				check(view.sim.finished() and not game.story.data.bells.events.has(id),'solved board waits for E on '+id)
				push(KEY_E)
				board_keys+=5+view.sim.solution().size()
			elif id=='glass.ascent':
				if not climb(view,answer): return false
			elif view.get('sim')!=null and view.sim.has_method('try_light'):
				if not light(view,id): return false
			else:
				return check(false,'unknown board at '+id)
		'dialogue':
			if not check(game.bell_page==id,'dialogue %s (page %s)'%[id,game.bell_page]): return false
			if id in ['glass.ruxandra','glass.keepsake','glass.nistor','glass.costea','glass.brothers']: await capture(id)
			if step.has('choices'):
				var entry := 0 if outcomes.has(id) else answer
				var fight: bool=step.get('combat',{}).has(entry)
				var index: int=game.bell_choice_answers.find(entry)
				if not check(index>=0,'%s offers answer %d (%s)'%[id,answer,game.bell_choice_answers]): return false
				for hidden in range(3):
					if not hidden in game.bell_choice_answers and hidden<Bells.choices(step):
						if not Story.allows_answer(game.story.data.bells.events,id,hidden):
							check(not game.story.resolve_bell(id,hidden),'Journey rejects unearned answer %s=%d'%[id,hidden])
						else:
							check(hidden in step.get('counterplay_answers',{}).values(),'only the bout can award hidden answer %s=%d'%[id,hidden])
				var costea: Node3D
				if id=='glass.costea':
					costea=game.valley.region.people.get('Costea')
					if fail_writes: block_write()
				push(KEY_1+index if game.choice_page else KEY_ENTER)
				if id=='glass.costea':
					if fail_writes: retry(id)
					check(game.valley.region.people.get('Costea')==costea,'the reaction keeps Costea at the mirror')
					check(game.valley.region.people.get('Luca').position.distance_to(game.valley.region.point('glass.luca'))<2.0,'Luca stays for the conversation')
					if answer<2: check(game.valley.conversation.actor==costea,'reaction close-up stays on Costea')
				if fight:
					var outcome: String=outcomes.get(id,'counterplay')
					if not await bout(id,outcome): return false
					if outcome=='counterplay': expected=step.counterplay_answers[entry]
					else: expected=0
			else:
				push(KEY_E)
		_: return check(false,'E at %s opened unexpected mode %s'%[id,game.mode])
	await process_frame
	await process_frame
	for line in Story.reaction(id,expected,game.story.data):
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'visible reaction after '+id)
		check(resolved.count(id)==1,'answer committed before its reaction '+id)
		read(line)
		push(KEY_E)
	return check(game.story.data.bells.events.get(id,-1)==expected and game.mode=='walk','resolved %s=%d (got %s, mode %s)'%[id,expected,game.story.data.bells.events.get(id,-1),game.mode])

## The interactions lane's lamp and mirror boards, solved from the keyboard.
func light(view: Control, id: String) -> bool:
	push(KEY_E)
	check(not game.story.data.bells.events.has(id),'unlit circuit does not resolve '+id)
	var solutions: Array = lights.HOSPICE if id=='glass.hospice' else lights.RESCUE
	for solution: Dictionary in solutions:
		for cell: Vector2i in solution:
			for i in absi(view.cursor.x-cell.x): push(KEY_D if view.cursor.x<cell.x else KEY_A)
			for i in absi(view.cursor.y-cell.y): push(KEY_S if view.cursor.y<cell.y else KEY_W)
			for turns in 3:
				if view.sim.dirs[cell]==solution[cell]: break
				push(KEY_SPACE)
				board_keys+=1
		if not check(view.sim.ready(),'all terminals lit '+id): return false
		push(KEY_E)
		board_keys+=1
	check(view.sim.finished and not game.story.data.bells.events.has(id),'lamp board waits for the seal '+id)
	push(KEY_E)
	return true

## The interactions lane's climb: one slip, a retry, then the chosen exit and C to record it.
func climb(view: Control, route: int) -> bool:
	for key in [KEY_A,KEY_A,KEY_W]: push(key)
	check(view.sim.slips>=1 and not game.story.data.bells.events.has('glass.ascent'),'a slip returns to safety, no death')
	push(KEY_R)
	if not check(Climb.play_climb(view,route,func(key: Key):
		push(key)
		board_keys+=1),'fog and footing resolve through keyboard input'): return false
	if not check(view.sim.result()==route,'climb reaches exit %d (got %d)'%[route,view.sim.result()]): return false
	push(KEY_C)
	return true

func bout(id: String, outcome: String) -> bool:
	var fight: Node
	for child in game.get_children():
		if child.has_signal('finished') and child.has_method('simulate'): fight=child
	if not check(fight!=null and game.mode=='court_combat','dialogue answer opens the real bout for '+id): return false
	bouts_opened+=1
	fight.set_physics_process(false)
	push(KEY_ENTER)
	if not check(fight.state=='play','Enter starts '+id): return false
	await capture(id+'-arena')
	if outcome=='arms': combat_seconds+=drivers.arms_route(fight)
	else:
		match id:
			'glass.pass_guard': combat_seconds+=drivers.pass_route(fight)
			'glass.mine_guard': combat_seconds+=drivers.mine_route(fight)
			_: combat_seconds+=drivers.mirror_route(fight)
	if not check(fight.result==outcome,'%s cleared via %s (got %s)'%[id,outcome,fight.result]): return false
	check(not game.story.data.bells.events.has(id),'fight waits for confirmation to record '+id)
	push(KEY_ENTER)
	await process_frame
	await process_frame
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	var index:=int(args[0]) if not args.is_empty() else 0
	fail_writes=index==0
	var route: Array=ROUTES[index]
	var chain:=args.has('chain')
	var answers: Dictionary=route[1].duplicate()
	if chain: answers['glass.brothers']=1
	var extras: Array=route[2]
	var outcomes: Dictionary=route[3]
	lights=load(LIGHTS)
	drivers=load(DRIVERS)
	root.size=Vector2i(1280,720)
	var start: Dictionary
	if chain:
		SLOT='user://test-full-campaign.json'
		var prior:=Journey.new()
		if not check(prior.resume(SLOT),'load the played Copper save'): return finish()
		start=prior.data
	else:
		start=Fixture.save(route[0])
		var file:=FileAccess.open(SLOT,FileAccess.WRITE)
		file.store_string(JSON.stringify(start))
		file.close()
	if not check(start.bells.events.has('copper.trail') and Journey.valid(start.duplicate(true)),'save from Copper validates'): return finish()
	game.slot=SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	# A chained save may already have mute enabled; never toggle the dummy mixer back on.
	game.muted=true
	game._apply_mute()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game._begin()
	if not check(game.valley.region!=null and game.valley.nearby=='copper.glass','load at the ridge path in Copper'): return finish()
	check(Bells.task(game.story.data).title==Story.EVENTS['glass.shelter'].title,'tracker points to the Glass Mountains')
	if fail_writes:
		block_write()
		push(KEY_E)
		check(game.story.data.bells.region=='copper' and game.valley.nearby=='copper.glass','failed transition stays in Copper')
		retry('')
		for frame in 300:
			if game.mode!='bell_loading': break
			await process_frame
		if not check(game.mode=='walk' and game.valley.nearby=='glass.entry','retried crossing reaches Glass'): return finish()
	elif not await travel('copper.glass','glass.entry'): return finish()
	check(game.valley.region.spec.name=='Muchia oglinzilor','land on the ridge floor')
	check(Bells.portal(game.story.data,'glass.beyond').is_empty(),'the northern portal waits for the brothers')
	await capture('01-sosire')
	push(KEY_M)
	check(game.mode=='map','regional map opens on the ridge')
	await capture('02-harta')
	await process_frame
	for _step in game.valley.region.sites.size()+1:
		push(KEY_TAB)
		var button:=root.gui_get_focus_owner() as Button
		if button and button.text==Bells.site_name('glass.shelter'):
			push(KEY_ENTER)
			break
	check(game.mode=='walk' and game.valley.destination==game.valley.region.point('glass.shelter'),'Tab/Enter chooses the hospice on the real map')
	if game.mode=='map': push(KEY_M)
	push(KEY_J)
	check(game.mode=='bells_journal','journal opens on the ridge')
	push(KEY_J)
	var reloaded:=false
	var visited:=[]
	for guard in 60:
		var next:=''
		for id in Story.EVENTS:
			if Bells.available(game.story.data,id) and not Story.EVENTS[id].get('optional',false):
				next=id
				break
		for id in extras:
			if Bells.available(game.story.data,id) and Bells.at_site(game.story.data,Bells.event(id).at)==id and not id in visited:
				next=id
				break
		if next.is_empty(): break
		if not Story.EVENTS[next].get('optional',false):
			check(Bells.task(game.story.data).get('title','')==Story.EVENTS[next].title,'tracker names '+next)
		visited.append(next)
		if not await interact(next,answers.get(next,0),outcomes): return finish()
		if next=='glass.gavril' and answers['glass.ascent']==1:
			push(KEY_E)
			check(game.mode=='dialogue' and game.bell_page=='glass.breathe.1','the unread bowl clue comes first at the hearth')
			push(KEY_E)
			check(game.story.data.bells.events.has('glass.breathe.1'),'the bowl clue was recorded')
			push(KEY_E)
			check(game.mode=='dialogue' and game.bell_page.is_empty() and game.valley.conversation.actor==game.valley.region.people.get('Gavril'),'Gavril speaks after the bowl clue')
			push(KEY_E)
			check(resolved.count(next)==1 and resolved.count('glass.breathe.1')==1,'ambient conversation does not repeat either event')
		if next=='glass.veta' and not reloaded:
			reloaded=true
			var before: Dictionary=game.story.data.bells.events.duplicate()
			game._title()
			game._begin()
			check(game.valley.region!=null and game.valley.nearby=='glass.entry' and game.story.data.bells.events==before,'reload mid-chapter returns to the ridge landing with the record')
		if next=='glass.costea':
			var people: Dictionary=game.valley.region.people
			check(people.has('Costea') and game.valley.region.people.get('Costea').position.distance_to(game.valley.region.point('glass.beyond'))<2.0,'Costea waits at the threshold after the mirror')
	var record: Dictionary=game.story.data.bells.events
	for id in Story.EVENTS:
		var step: Dictionary=Story.EVENTS[id]
		if step.get('optional',false): continue
		check(record.has(id) or not Story.allows(record,id) or not Bells.meets(record,step.get('needs',[])),'required %s handled'%id)
	for id in extras: check(record.has(id),'optional scene visited '+id)
	for id in answers:
		var want: int=answers[id]
		if outcomes.get(id,'')=='counterplay': want=Story.EVENTS[id].counterplay_answers[0]
		elif outcomes.get(id,'')=='arms': want=0
		check(record.get(id,-9)==want,'answer kept %s=%d'%[id,record.get(id,-9)])
	var echo:=Story.echoes(game.story.data)
	print('Glass echoes: ',echo)
	check(echo.route==['horn','mine'][answers['glass.ascent']],'route echo')
	var people: Dictionary=game.valley.region.people
	check(not people.has('Costea') and not people.has('Ilinca'),'Costea and Ilinca have gone on after the brothers')
	check(people.has('Fârtatul')==(answers['glass.brothers']==0),'the brothers stay or leave as answered')
	var shown:=0
	for row in Canon.PROPS:
		if row.size()==4 and record.has(row[3]): shown+=1
		elif row.size()==5 and record.get(row[3],-1)==row[4]: shown+=1
	check(shown>0,'route changes the ridge scenery')
	for row in Canon.PROPS:
		var visible: bool=record.has(row[3]) if row.size()==4 else record.get(row[3],-1)==row[4]
		check((row in game.valley.region.layout_state[0])==visible,'mounted dressing matches '+str(row[3]))
	print('Story dressing rows shown: ',shown)
	push(KEY_J)
	await capture('03-urme')
	push(KEY_J)
	var saved:=Journey.new()
	check(saved.resume(SLOT) and saved.data.bells.events==record,'chapter record survives on disk')
	var gold: int=start.gold
	for id in record:
		if id.begins_with('glass.'):
			check(resolved.count(id)==1,'one signal for '+id)
			gold+=Bells.reward(id,record[id])
	check(saved.data.gold==gold and game.story.data.gold==gold,'one payout per resolved bout (gold %d, expected %d)'%[game.story.data.gold,gold])
	for key in ['choices','decisions','style','vow','q','eve','bronze','answers']:
		check(saved.data[key]==start[key],'prior campaign value retained: '+key)
	for id in start.bells.events: check(record.get(id)==start.bells.events[id],'earlier answer retained: '+id)
	# Onward to the forgotten village and back again.
	if not await travel('glass.beyond','beyond.entry'): return finish()
	if chain:
		await travel('beyond.entry','glass.beyond')
		return finish()
	await capture('04-taram')
	var costea: String=Bells.REGIONS.beyond.story.page('beyond.vigil',game.story.data).words
	check(costea.contains(['Luca mi-a zis','Oglinda n-a luat nimic','Fila Ilincăi'][answers['glass.costea']]),'Costea brings the recorded mirror outcome across the threshold')
	check(game.ui.Title.get_multiline_string_size(costea,HORIZONTAL_ALIGNMENT_LEFT,915,20).y<=131,'Costea’s epilogue fits the conversation')
	var threshold: String=Bells.page(game.story.data,'beyond.threshold').get('words','')
	check(threshold.contains('foaie' if answers['glass.brothers']==0 else 'pâinea'),'the village hears how the brothers answered')
	if not visit_beyond('beyond.threshold') or not visit_beyond('beyond.veta'): return finish()
	if record.has('glass.gavril') and not visit_beyond('beyond.sima'): return finish()
	# The stand-alone Beyond walks finish the boards. Here, check the handoff into them.
	if not walk_to('beyond.well'): return finish()
	push(KEY_E)
	if not check(game.mode=='bell_activity','the mirror well opens before the loom'): return finish()
	var board: Control=game.ui.page.get_child(0)
	push(KEY_E)
	for key in board.sim.solution(): push(KEY_1+key)
	push(KEY_E)
	if game.mode=='dialogue': push(KEY_E)
	var loom := Bells.page(game.story.data,'beyond.table')
	var clue: String = {'home':'un pod','luca':'cleștele','bond':'foaia Ilincăi'}[echo.keepsake]
	check(loom.words.contains(clue),'the preserved memory shapes what the hero notices in Beyond')
	var parley: Dictionary = Bells.REGIONS.beyond.story.page('beyond.parley',game.story.data)
	var hearing: Array = parley.lead_in
	check(hearing.back().words.contains('răsuflătoare' if echo.shift_read else 'doisprezece'),'the Zmeu responds to the evidence heard from Glass')
	match echo.nistor:
		'closed': check(parley.words.contains('galeria închisă'),'a closed mine stays closed in the bargain')
		'paid': check(parley.words.contains('se oprește lucrul'),'the paid shift gives miners terms they can enforce')
	if not await travel('beyond.entry','glass.beyond'): return finish()
	check(not game.valley.region.people.has('Costea'),'re-entry keeps Costea beyond the ridge')
	if not await travel('glass.entry','copper.glass') or not await travel('copper.glass','glass.entry'): return finish()
	check(Bells.task(game.story.data).get('chapter','')!=Story.TITLE,'no glass objective left after the brothers')
	return finish()

func visit_beyond(id: String) -> bool:
	if not walk_to(Bells.event(id).at): return false
	var scene := Bells.page(game.story.data,id)
	if not check(not scene.is_empty(),'available Beyond scene '+id): return false
	push(KEY_E)
	for line in scene.get('lead_in',[]):
		check(game.mode=='dialogue' and not line.words.is_empty(),'witness lead-in '+id)
		push(KEY_E)
	if not check(game.bell_page==id and game.valley.conversation.actor==game.valley.region.people.get(scene.speaker),'the scene is staged at '+id):
		return false
	push(KEY_E)
	for _line in Bells.REGIONS.beyond.story.reaction(id,0,game.story.data): push(KEY_E)
	var saved := Journey.new()
	return check(saved.resume(SLOT) and saved.data.bells.events.has(id),'Beyond outcome reloads: '+id)

func block_write() -> void:
	check(DirAccess.make_dir_absolute(SLOT+'.new')==OK,'block the temporary file in the private save')

func retry(id: String) -> void:
	check(game.mode=='bell_retry','write failure presents Retry')
	if not id.is_empty():
		check(not game.story.data.bells.events.has(id) and id not in resolved,'failed write leaves the answer and signal pending')
	var on_disk := Journey.new()
	check(on_disk.resume(SLOT) and on_disk.data==game.story.data,'last committed record still matches the live campaign')
	check(DirAccess.remove_absolute(SLOT+'.new')==OK,'remove the private blocker')
	push(KEY_ENTER)

func finish() -> bool:
	print('Glass walk: events=%d exchange_pages=%d words=%d walked_sim_s=%.1f board_keys=%d bouts_opened=%d combat_sim_s=%.2f failures=%d'%[met,scene_lines,words_read,steps*DT,board_keys,bouts_opened,combat_seconds,failures])
	quit(failures)
	return true
