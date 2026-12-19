extends SceneTree
## Plays the copper chapter in the real campaign from a save that just left the court:
## Both entries, tracker walking, viewport input for every board and duel transitions,
## deterministic combat simulation from spawn, reload, and the Glass Mountains and back.
##   godot --headless -s regions/copper/story/tests/walk_test.gd -- <route 0..3>

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Story = preload('res://regions/copper/story.gd')
const Court = preload('res://regions/court/story.gd')
const Canon = preload('res://regions/copper/story/canon.gd')
const Puzzles = preload('res://regions/copper/story/puzzles.gd')
const Drivers = preload('res://regions/copper/encounters/test_bout.gd')
const CopperActor = preload('res://regions/copper/people/actor.gd')
const GlassFixture = preload('res://regions/glass/story/tests/fixture.gd')
const BeyondFixture = preload('res://regions/beyond/story/tests/fixture.gd')
const Bells = Journey.Bells
var slot := 'user://test-copper-story.json'
const DT := 1.0/120.0
const CONVOY := [Vector3i(1,2,1),Vector3i(1,2,1),Vector3i(2,2,1),Vector3i(2,1,1)]
const REINFORCED := [Vector3i(3,0,1),Vector3i(3,1,1),Vector3i(2,3,0),Vector3i(3,0,0),Vector3i(3,0,1)]
const DIVERTED := [Vector3i(2,2,0),Vector3i(2,3,0),Vector3i(1,3,0),Vector3i(2,3,0),Vector3i(2,2,0)]
const FATES := ['sluice','bell','tongue','melted']
## [style, sealed, answers, optional scenes, bout outcomes by event].
const ROUTES := [
	[0,false,{'copper.convoy_guard':0,'copper.convoy':0,'copper.achim':0,'copper.braces':1,'copper.sluice':0,'copper.guardian':0,'copper.forge':0},
		['copper.cup','copper.zmeu','copper.lucanote','copper.vames'],{'copper.convoy_guard':'arms','copper.guardian':'arms'}],
	[1,true,{'copper.convoy_guard':2,'copper.convoy':1,'copper.achim':1,'copper.sluice':1,'copper.guardian':2,'copper.levee_guard':2,'copper.forge':1,'copper.obste':0},
		['copper.tudora','copper.brothers'],{}],
	[2,false,{'copper.convoy_guard':0,'copper.convoy':0,'copper.achim':2,'copper.sluice':1,'copper.guardian':0,'copper.levee_guard':0,'copper.forge':1,'copper.obste':2},
		['copper.cup','copper.zmeu','copper.petru','copper.brothers','copper.lucanote'],{'copper.convoy_guard':'counterplay','copper.guardian':'counterplay','copper.levee_guard':'counterplay'}],
	[1,true,{'copper.convoy_guard':2,'copper.convoy':0,'copper.achim':1,'copper.braces':0,'copper.sluice':0,'copper.guardian':2,'copper.forge':0,'copper.obste':1},
		['copper.vames'],{}],
]
const COURT_ANSWERS := {'court.stroe':1,'court.postern':1,'court.nae':1,'court.passage':0,'court.vochita':1,'court.bargain':0,'court.ilinca':0,
	'court.belfry':1,'court.pen':0,'court.testimony':1,'court.rebuttal':2,'court.verdict':2,'court.ledger_guard':1,'court.watch':0}

var game := Game.new()
var failures := 0
var met := 0
var words_read := 0
var steps := 0
var board_keys := 0
var combat_seconds := 0.0
var bouts_opened := 0
var resolved: Array[String] = []
var scene_lines := 0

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
	else:
		if not check(game.route_to(id),'plot '+id): return false
	for i in 12000:
		if game.valley.nearby==id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		steps+=1
	return check(false,'reach %s from %s at %s'%[id,game.valley.nearby,game.valley.hero.position])

func board_view() -> Control:
	for child in game.ui.page.get_children():
		if child.has_method('resolve') and child.has_method('key_action'): return child
	return null

func interact(id: String, answer: int, outcomes: Dictionary) -> bool:
	var step:=Bells.event(id)
	if not walk_to(step.at): return false
	if id=='copper.names':
		var approach:=game.valley.hero.position
		game.valley.hero.position=game.valley.region.point(step.at)
		game.valley._physics_process(DT)
		check_inspection_camera()
		game.valley.hero.position=approach
		game.valley._physics_process(DT)
	var expected:=answer
	push(KEY_E)
	var page:=Bells.page(game.story.data,id) if Bells.available(game.story.data,id) else {}
	if id.begins_with('copper.'):
		check(page.get('words','')==Story.page(id,game.story.data).get('words','#'),'catalog shows story text for '+id)
	var lead: Array = page.get('lead_in',[])
	if id=='copper.quarrel':
		push(KEY_ESCAPE)
		check(not game.story.data.bells.events.has(id) and game.mode=='walk','leaving a lead-in commits nothing')
		push(KEY_E)
	for line in lead:
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'lead-in advances before '+id)
		words_read+=str(line.words).split(' ').size()
		scene_lines+=1
		push(KEY_E)
	met+=1
	words_read+=str(page.get('words','')).split(' ').size()
	match game.mode:
		'bell_activity':
			var view:=board_view()
			if not check(view!=null,'board view for '+id): return false
			if id=='copper.cast':
				push(KEY_E)
				push(KEY_E)
				check(not view.notice.text.is_empty() and not game.story.data.bells.events.has(id),'cold casting gives feedback and never seals')
				push(KEY_R)
				for operation in view.sim.work:
					var heat_delta: int=operation[1]-view.sim.heat
					var supports: int=posmod(operation[2]-view.sim.support,3)
					for i in absi(heat_delta): push(KEY_1 if heat_delta>0 else KEY_2)
					for i in supports: push(KEY_3)
					push(KEY_E)
					board_keys+=absi(heat_delta)+supports+1
				check(view.sim.finished() and not game.story.data.bells.events.has(id),'worked metal remains unsealed')
				push(KEY_E)
				board_keys+=5
			elif id in Puzzles.BOARDS:
				push(KEY_E)
				var correct: int=view.sim.steps[0][2]
				push(KEY_1+(correct+1)%3)
				check(not view.notice.text.is_empty(),'a wrong first move explains itself on '+id)
				push(KEY_R)
				for key in view.sim.solution(): push(KEY_1+key)
				push(KEY_E)
				board_keys+=4+view.sim.solution().size()
			else:
				push(KEY_E)
				board_keys+=1
				if not play_station(id,view,answer): return false
		'dialogue':
			if not check(game.bell_page==id,'dialogue '+id): return false
			if id in ['copper.ilinca','copper.halves','copper.vames','copper.maica','copper.levee_guard','copper.tudora']:
				var actor: Node3D=game.valley.conversation.actor
				check(actor is CopperActor,'authored close-up for '+id)
				if actor:
					var floor_node: Node3D=game.valley.region
					for i in floor_node.solids.size()-floor_node.people.size():
						if not check(not floor_node.solids[i].has_point(actor.position+Vector3.UP*.8),'clear portrait staging for '+id): return false
			if id=='copper.achim' and not game.story.data.bells.events.has('copper.cup'):
				check(not 2 in game.bell_choice_answers and not game.story.resolve_bell(id,2),'unearned cup choice rejected even by Journey')
			if id=='copper.obste' and not Story.Facts.tongue_possible(game.story.data.bells.events):
				check(not 2 in game.bell_choice_answers and not game.story.resolve_bell(id,2),'unearned watch tongue rejected even by Journey')
			if step.has('choices'):
				var index: int=game.bell_choice_answers.find(answer)
				var fight: bool=step.get('combat',{}).has(answer) and outcomes.has(id)
				if fight: index=game.bell_choice_answers.find(0)
				if not check(index>=0,'%s offers answer %d (%s)'%[id,answer,game.bell_choice_answers]): return false
				push(KEY_1+index if game.choice_page else KEY_ENTER)
				if fight:
					if not await finish_bout(id,outcomes[id]): return false
					if outcomes[id]=='counterplay': expected=step.counterplay_answers.get(0,0)
			else: push(KEY_E)
		_: return check(false,'E at %s opened unexpected mode %s'%[id,game.mode])
	await process_frame
	var region:=id.get_slice('.',0)
	if region in ['copper','glass','beyond']:
		for line in Bells.REGIONS[region].story.reaction(id,expected,game.story.data):
			check(game.mode=='dialogue' and game.bell_page.is_empty(),'visible reaction after '+id)
			check(resolved.count(id)==1,'answer committed before its reaction')
			words_read+=str(line.words).split(' ').size()
			scene_lines+=1
			push(KEY_E)
	return check(game.story.data.bells.events.get(id,-1)==expected and game.mode=='walk','resolved %s=%d (got %s, mode %s)'%[id,expected,game.story.data.bells.events.get(id,-1),game.mode])

func play_station(id: String, view: Control, answer: int) -> bool:
	if id=='copper.forge':
		var keys := [KEY_A,KEY_E,KEY_W,KEY_E,KEY_D,KEY_D,KEY_E]
		if answer==0 and not view.sim.wet:
			keys.append_array([KEY_S,KEY_E,KEY_S,KEY_E,KEY_A,KEY_A,KEY_E])
		elif answer==1:
			keys.append_array([KEY_D,KEY_D,KEY_S,KEY_E,KEY_S,KEY_E,KEY_W,KEY_A,KEY_E,KEY_W,KEY_D,KEY_E])
		else:
			keys.append_array([KEY_S,KEY_A,KEY_S,KEY_S,KEY_E,KEY_W,KEY_D,KEY_E,KEY_S,KEY_E,KEY_A,KEY_A,KEY_E])
		for key in keys: push(key)
		if not check(view.sim.current.result==answer,'solved forge without writing a result'): return false
		check(not game.story.data.bells.events.has(id),'forge is unsealed')
		push(KEY_E)
		board_keys+=keys.size()+1
		return true
	if not check(id in ['copper.convoy','copper.sluice'],'known activity '+id): return false
	var waves: Array = CONVOY.slice(0,2 if answer==1 else 4) if id=='copper.convoy' else (REINFORCED if answer==0 else DIVERTED)
	if id=='copper.sluice': push(KEY_A if answer==0 else KEY_D)
	for wave: Vector3i in waves:
		for i in 3:
			for turn in 4:
				if view.sim.gate[i]==wave[i]: break
				push(KEY_1+i)
				board_keys+=1
		var pulse: int=view.sim.pulse()
		push(KEY_E)
		board_keys+=1
		if not check(view.sim.pulse()==pulse+1,'accepted water pulse %d at %s: %s'%[pulse,id,view.sim.warning]): return false
	if not check(view.sim.answer()==answer and not game.story.data.bells.events.has(id),'water outcome needs seal at '+id): return false
	# The convoy can continue after first rescue: seal explicitly rather than sending another wave.
	push(KEY_S)
	board_keys+=1+int(id=='copper.sluice')
	return true

func finish_bout(id: String, outcome: String) -> bool:
	var bout: Node
	for child in game.get_children():
		if child.has_signal('finished') and child.has_method('simulate'): bout=child
	if not check(bout!=null and game.mode=='court_combat','dialogue answer opens the real bout for '+id): return false
	bouts_opened+=1
	bout.set_physics_process(false)
	push(KEY_ENTER)
	if not check(bout.state=='play','Enter starts '+id): return false
	combat_seconds+=Drivers.play_armed(bout) if outcome=='arms' else Drivers.play_unarmed(bout)
	if not check(bout.result==outcome,'%s cleared via %s (got %s)'%[id,outcome,bout.result]): return false
	if outcome=='counterplay':
		check(bout.foes.all(func(foe): return foe.rig.hp==foe.rig.max_hp),'counterplay leaves guards unharmed')
	check(not game.story.data.bells.events.has(id),'fight waits for confirmation to record '+id)
	push(KEY_ENTER)
	await process_frame
	await process_frame
	return true

func travel(from: String, landing: String) -> bool:
	if not walk_to(from): return false
	push(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	return check(game.valley.nearby==landing and game.mode=='walk','through '+from+' to '+landing)

func save_from_court(style: int, sealed: bool) -> Dictionary:
	var d:=Journey.new().data.duplicate(true)
	d.eve=Journey.Midsummer.STEPS.size()
	d.q=Journey.Tale.STEPS.size()
	d.style=style
	d.vow=style-1
	d.bronze=0 if sealed else -1
	if sealed: d.mountain=Journey.Mountain.STEPS.size()
	d.choices={'9':int(sealed),'17':int(sealed),'19':style%2}
	d.decisions={'15':int(sealed),'10':int(style==2)}
	if style==2:
		# A finished forest tale: the lake answer lets Petru come to the ford.
		d.forest=Journey.ForestTale.STEPS.size()
		for page in Journey.ForestTale.STEPS:
			if page.has('choices') and not page.has('correct'): d.answers.append(1 if d.answers.is_empty() else 0)
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold+=25
	d.bells.active=true
	d.bells.tracking=true
	var record: Dictionary=d.bells.events
	for guard in 80:
		var next:=''
		for id in Bells.events('valley').keys()+Court.EVENTS.keys():
			if id.begins_with('valley.') and not Bells.Opening.EVENTS.has(id): continue
			if Bells.available(d,id) and not Bells.event(id).get('optional',false):
				next=id
				break
		if next.is_empty() or record.has('court.watch'): break
		record[next]=COURT_ANSWERS.get(next,0)
		d.gold+=Bells.REGIONS.court.encounter.reward_for(next,Bells.event(next),record[next])
	d.bells.region='court'
	d.bells.floor='market'
	d.bells.anchor='court.entry'
	return d

func run():
	var args:=OS.get_cmdline_user_args()
	var route_index:=int(args[0]) if not args.is_empty() else 0
	var route: Array=ROUTES[route_index]
	var answers: Dictionary=route[2]
	var extras: Array=route[3]
	var outcomes: Dictionary=route[4]
	var chain:=args.has('chain')
	var start: Dictionary
	if chain:
		slot='user://test-full-campaign.json'
		var prior:=Journey.new()
		if not check(prior.resume(slot),'load the played Court save'): return finish()
		start=prior.data
	else:
		start=save_from_court(route[0],route[1])
		var file:=FileAccess.open(slot,FileAccess.WRITE)
		file.store_string(JSON.stringify(start))
		file.close()
	if not check(start.bells.events.has('court.watch') and Journey.valid(start.duplicate(true)),'save from the court validates'): return finish()
	check(Story.page('copper.ilinca',start).words.length()>0 and Bells.page(start,'copper.names').has('words'),'copper pages route through the catalog')
	game.slot=slot
	root.add_child(game)
	game.valley.set_physics_process(false)
	game.muted=true
	game._apply_mute()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game._begin()
	if not check(game.valley.region!=null and game.valley.nearby=='court.entry','load previous-region save'): return finish()
	var entry: String='copper.well' if route[1] else 'copper.entry'
	if route[1]:
		check(Bells.portal(game.story.data,'court.copper').is_empty(),'the sealed gate stays sealed')
		if not await travel('court.entry','market') or not await travel('well',entry): return finish()
	else:
		if not await travel('court.copper',entry): return finish()
	check(game.story.data.bells.anchor==entry and game.valley.region.spec.name==Story.TITLE,'land on the authored Copper floor')
	push(KEY_M)
	check(game.mode=='map' and game.ui.page.find_children('*','ScrollContainer',true,false).size()==1,'regional map has scrollable legend')
	push(KEY_M)
	push(KEY_J)
	check(game.mode=='bells_journal','regional tracker opens in the journal')
	push(KEY_J)
	var reloaded:=false
	var visited:=[]
	for guard in 70:
		var task:=Bells.task(game.story.data)
		var next:=''
		for id in Story.EVENTS:
			if route_index==2 and id=='copper.maica': continue
			if Bells.available(game.story.data,id) and not Story.EVENTS[id].get('optional',false):
				next=id
				break
		for id in extras:
			if Bells.at_site(game.story.data,Bells.event(id).at)==id and not id in visited:
				next=id
				break
		if next.is_empty(): break
		if not Story.EVENTS[next].get('optional',false) and task.get('at','')!='copper.wheel':
			check(task.get('title','')==Story.EVENTS[next].title,'tracker names %s (got %s)'%[next,task.get('title','')])
		visited.append(next)
		if not await interact(next,answers.get(next,0),outcomes): return finish()
		if next=='copper.achim' and not reloaded:
			reloaded=true
			var record_before: Dictionary=game.story.data.bells.events.duplicate()
			game._title()
			game._begin()
			check(game.valley.region!=null and game.valley.nearby==entry and game.story.data.bells.events==record_before,'reload mid-chapter keeps the plain and the name')
		if next=='copper.convoy':
			var cast: Dictionary=game.valley.region.people
			check(cast.get('Omul fără nume') is CopperActor and cast.get('Pavel, omul vămii') is CopperActor,'authored witnesses enter after the convoy')
		if next=='copper.stranger': check_cup_wall()
	var record: Dictionary=game.story.data.bells.events
	for id in Story.EVENTS:
		var step: Dictionary=Story.EVENTS[id]
		if step.get('optional',false): continue
		if route_index==2 and id=='copper.maica': continue
		var skipped: bool=(step.has('route') or step.has('when')) and not Story.allows(record,id)
		check(record.has(id)!=skipped,'required %s handled on this route'%id)
	for id in extras: check(record.has(id),'optional scene visited '+id)
	for id in answers: check(record.get(id,-9)==answers[id] or (outcomes.get(id,'')=='counterplay' and record.get(id,-9)==Story.EVENTS[id].counterplay_answers[0]),'answer kept '+id)
	var facts:=Story.echoes(game.story.data)
	print('Copper facts: ',facts)
	check(facts.get('plate')==FATES[route_index],'expected ending after the new sheet')
	check(game.valley.region.people.has('Achim')!=facts.get('achim_taken',false),'the named actor stays or vanishes after casting')
	check(not Bells.available(game.story.data,'copper.maica') and not game.valley.region.people.has('Maica de Aramă'),'no journal target or actor for departed Maica')
	if route_index==2:
		check(not record.has('copper.maica'),'fixture left Maica’s offer unread')
		if not walk_to('copper.wheel'): return finish()
		push(KEY_E)
		check(game.mode=='dialogue' and game.bell_page=='copper.flour.1','the unread flour clue comes first at the wheel')
		push(KEY_E)
		check(record.has('copper.flour.1'),'the flour clue was recorded')
		push(KEY_E)
		check(game.mode=='dialogue' and game.bell_page.is_empty() and game.valley.conversation.actor==game.valley.region.people.get('Lina de la stăvilar'),'Lina speaks after the clue, not Maica')
		push(KEY_E)
		check(resolved.count('copper.flour.1')==1,'ambient dialogue does not repeat the flour clue')
	var scenery: Node=game.valley.region.scenery.get_node('CampiaDeArama')
	check(scenery.convoy==answers['copper.convoy'] and scenery.sluice==answers['copper.sluice'],'the floodplain reflects decisions after reload and later scenes')
	var props:=0
	for row in Canon.PROPS:
		if row.size()==4 and record.has(row[3]): props+=1
		elif row.size()==5 and record.get(row[3],-1)==row[4]: props+=1
	print('Story dressing rows shown: ',props)
	var saved:=Journey.new()
	check(saved.resume(slot) and saved.data.bells.events==record,'chapter record survives on disk')
	var gold: int=start.gold
	for id in record:
		if id.begins_with('copper.'):
			check(resolved.count(id)==1,'one signal for '+id)
			gold+=Bells.reward(id,record[id])
	check(saved.data.gold==gold and game.story.data.gold==gold,'one conserved payout per resolved bout')
	for key in ['choices','decisions','style','vow','q','eve','bronze','answers']:
		check(saved.data[key]==start[key],'prior campaign value retained: '+key)
	check(Bells.task(game.story.data).title==Bells.event('glass.shelter').title,'tracker moves on to the Glass Mountains')
	if not await travel('copper.glass','glass.entry'): return finish()
	if chain:
		await travel('glass.entry','copper.glass')
		return finish()
	if not await interact('glass.shelter',0,{}): return finish()
	# The Glass walk suite plays the boards. This suite checks the Copper-specific echo.
	if not check(GlassFixture.prefix(game.story.data,'glass.reflection'),'prepare a valid Glass continuation'): return finish()
	game.valley.region.restore(game.story.data)
	var reflection: String=Bells.page(game.story.data,'glass.reflection').get('words','')
	var echo: String=['semnul Linei','palmei lui Achim','schimbul străjii','prag nou'][route_index]
	var font: Font=game.ui.Title
	check(reflection.contains(echo),'the ridge explicitly reflects the Copper choice')
	check(font.get_multiline_string_size(reflection,HORIZONTAL_ALIGNMENT_LEFT,915,20).y<=131,'ridge echo fits the dialogue')
	if not await interact('glass.reflection',0,{}): return finish()
	if not await travel('glass.entry','copper.glass'): return finish()
	check(game.valley.region.people.has('Achim')!=facts.get('achim_taken',false),'ridge re-entry reconstructs Achim’s presence')
	if route_index==1:
		check(not Story.page('copper.cup',game.story.data).words.contains('Omul din colț'),'late cup does not invent an absent witness')
		if not await interact('copper.cup',0,{}): return finish()
	await finish_oath(route_index)
	return finish()

func finish_oath(route: int) -> void:
	if not check(GlassFixture.prefix(game.story.data,'glass.brothers',{'glass.ascent':1,'glass.mine_guard':2}),'prepare the oath fixture past Luca’s rescue'): return
	if not await travel('copper.glass','glass.entry'): return
	if not await interact('glass.brothers',0,{}): return
	if not await travel('glass.beyond','beyond.entry'): return
	if not await interact('beyond.threshold',0,{}): return
	# The Beyond walk suite plays the boards and bouts. Here the oath keeps the real Copper record.
	if not check(BeyondFixture.prefix(game.story.data,'beyond.vigil'),'prepare an expanded Beyond continuation'): return
	if not check(Journey.valid(game.story.data.duplicate(true)),'expanded Beyond continuation validates'): return
	game.valley.region.restore(game.story.data)
	if not await interact('beyond.vigil',0,{}): return
	if route==1:
		check(game.valley.region.people.get('Achim') is CopperActor,'the forgotten village uses Achim’s authored actor')
		if not await interact('beyond.achim',0,{}): return
	if not await travel('beyond.home','square'): return
	for step in ['valley.reunion','valley.lucahome','valley.oath','valley.after']:
		if not await interact(step,[0,1,2,0][route] if step=='valley.oath' else 0,{}): return
	var resumed:=Journey.new()
	if not check(resumed.resume(slot),'new oath survives reload'): return
	check(resumed.data.bells.get('kept_achim_payment',false)==(route==1),'only the paid Death route records retained payment')
	check(game.valley.villagers.luca.visible,'Luca remains physically at home on these four routes')
	if not await travel('square','beyond.home') or not await travel('beyond.entry','glass.beyond'): return
	check(not game.valley.region.people.has('Costea') and not game.valley.region.people.has('Luca'),'expanded Glass stays resolved after the oath')
	check(game.story.data.bells.events['glass.brothers']==resumed.data.bells.events['glass.brothers'],'the brothers keep their decision on re-entry')
	if not await travel('glass.entry','copper.glass'): return
	check(game.valley.region.people.has('Achim')!=(route==1),'Achim’s fate persists on Copper re-entry after the oath')

func check_cup_wall() -> void:
	var position:=game.valley.hero.position
	game.valley.hero.position=Vector3(-8.25,0,7.46)
	game.valley._physics_process(DT)
	check(game.valley.nearby!='copper.cupboard','solid reed-room wall screens the interaction')
	push(KEY_E)
	push(KEY_E)
	check(game.mode=='walk' and not game.story.data.bells.events.has('copper.cup'),'pressing E from outside never records the cup')
	game.valley.hero.position=position
	game.valley._physics_process(DT)

func check_inspection_camera() -> void:
	var world:=game.valley
	var camera:=Vector3(world.yaw,world.pitch,world.zoom)
	world.yaw=4.8433
	world.pitch=-.105
	world.zoom=2.7
	world._update_camera(1)
	check(world.boom_length<.72 and not world.hero.body.visible,'wall retracts the camera and hides the hero')
	push(KEY_E)
	check(game.mode=='dialogue' and not world.hero.body.visible,'ordinary inspection keeps the hidden hero mesh out of the lens')
	push(KEY_ESCAPE)
	world.yaw=camera.x
	world.pitch=camera.y
	world.zoom=camera.z
	world._update_camera(1)

func finish() -> bool:
	print('Copper walk: events=%d exchange_pages=%d words=%d walked_sim_s=%.1f board_keys=%d bouts_opened=%d combat_sim_s=%.2f failures=%d'%[met,scene_lines,words_read,steps*DT,board_keys,bouts_opened,combat_seconds,failures])
	quit(failures)
	return true
