extends SceneTree
## Plays the court chapter in the real campaign: legacy save, epilogue, valley clues, walking
## to every court site with the tracker, E and number keys, a reload mid-chapter and the exit.
## Drives the shipped activities and bout simulation in place, then takes the real exit to Copper.
##   godot --headless -s regions/court/story/tests/walk_test.gd -- <route 0..2>

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Story = preload('res://regions/court/story.gd')
const Bells = Journey.Bells
const SignsView = preload('res://regions/court/story/signs_view.gd')
const ActivityTest = preload('res://regions/court/interactions/test_interactions.gd')
const BoutTest = preload('res://regions/court/encounters/test_bout.gd')
var slot := 'user://test-court-story.json'
const DT := 1.0/120.0
## Three routes: [style, sealed, answers, optional scenes to visit].
const ROUTES := [
	[0,false,{'court.stroe':0,'court.nae':0,'court.vochita':0,'court.bargain':0,'court.ilinca':0,'court.belfry':0,'court.pen':0,
		'court.testimony':0,'court.rebuttal':0,'court.verdict':0,'court.ledger_guard':0,'court.watch':0},['court.pie','court.parastas']],
	[1,true,{'court.stroe':1,'court.postern':0,'court.nae':1,'court.passage':1,'court.vochita':1,'court.bargain':1,'court.ilinca':1,
		'court.belfry':2,'court.pen':1,'court.testimony':2,'court.rebuttal':2,'court.verdict':1,'court.ledger_guard':0,'court.watch':1},['court.painting','court.aftermath','court.farewell']],
	[2,false,{'court.stroe':1,'court.postern':1,'court.nae':1,'court.passage':0,'court.vochita':1,'court.bargain':0,'court.ilinca':0,
		'court.belfry':1,'court.pen':0,'court.testimony':1,'court.rebuttal':2,'court.verdict':2,'court.ledger_guard':1,'court.watch':0},['court.pie','court.godchild','court.farewell']],
]

var game := Game.new()
var failures := 0
var met := 0
var court_steps := 0
var words_read := 0
var bouts := 0
var bout_seconds := 0.0
var board_keys := 0
var resolved: Array[String] = []

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		failures+=1
	return ok

## Real viewport input, for boards that read their own keys.
func push(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	root.push_input(event)
	var release:=InputEventKey.new()
	release.keycode=key
	root.push_input(release)

func walk_to(id: String) -> bool:
	if not check(game.route_to(id),'plot '+id): return false
	for i in 9000:
		if game.valley.nearby==id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		if game.story.data.bells.region=='court': court_steps+=1
	return check(false,'reach %s from %s at %s'%[id,game.valley.nearby,game.valley.hero.position])

func interact(id: String, answer := 0) -> bool:
	var step:=Bells.event(id)
	if not walk_to(step.at): return false
	if id=='court.cradle' and game.story.data.style==0:
		check_dyer_camera()
	if id=='court.nae':
		check_nae_bargain()
	push(KEY_E)
	var page:=Bells.page(game.story.data,id)
	for line in page.get('lead_in',[]):
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'lead-in advances before '+id)
		words_read+=str(line.words).split(' ').size()
		push(KEY_E)
	if id.begins_with('court.'):
		check(page.get('words','')==Story.page(id,game.story.data).words,'catalog shows story text for '+id)
		met+=1
		words_read+=Story.page(id,game.story.data).words.split(' ').size()
	match game.mode:
		'court_story':
			if id=='court.cradle':
				push(KEY_E)
				push(KEY_ESCAPE)
				check(game.mode=='walk' and not game.story.data.bells.events.has(id),'closing the cloth before taking it records nothing')
				push(KEY_E)
				push(KEY_E)
				push(KEY_E)
				board_keys+=5
			else:
				for attempt in 2:
					for person in 5:
						push(KEY_1+person)
						push(SignsView.SIGN_KEYS[SignsView.DISPLAY.find((person+1-attempt)%5)])
					push(KEY_E)
				board_keys+=22
		'court_activity':
			if not play_activity(id,answer): return false
		'dialogue':
			if not check(game.bell_page==id,'dialogue '+id): return false
			if step.has('combat'):
				if not await play_bout(id,answer): return false
			elif step.has('choices'): push(KEY_1+answer)
			else: push(KEY_E)
		_: return check(false,'E at %s opened unexpected mode %s'%[id,game.mode])
	return check(game.story.data.bells.events.get(id,-1)==answer and game.mode=='walk','resolved %s=%d'%[id,answer])

func move_at_wall(code: Key, frames: int) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	for i in frames: game.valley._physics_process(DT)
	var release:=InputEventKey.new()
	release.keycode=code
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	game.valley._update_camera(1)

func check_dyer_camera() -> void:
	var world := game.valley
	world.yaw=0
	world.pitch=world.DEFAULT_PITCH
	world.zoom=5.2
	move_at_wall(KEY_S,145)
	check(world.boom_length<.72 and not world.hero.body.visible,'dyer wall retracts the camera and hides the intersecting hero')
	move_at_wall(KEY_W,86)
	check(world.boom_length>.72 and world.hero.body.visible,'leaving the wall restores the mesh')
	print('Dyer camera recovery boom=', world.boom_length)
	walk_to('court.home')

func check_nae_bargain() -> void:
	var clone := Journey.new()
	clone.data=game.story.data.duplicate(true)
	clone.data.bells.events.erase('court.pie')
	clone.data.gold=4
	check(not Bells.page(clone.data,'court.nae').prompts.has(0),'unaffordable bribe is absent from the dialogue')
	check(not clone.resolve_bell('court.nae',0) and clone.data.gold==4,'unaffordable bribe is rejected by Journey')
	clone.data.gold=5
	check(clone.resolve_bell('court.nae',0) and clone.data.gold==0,'Nae collects five galbeni')
	check(not clone.resolve_bell('court.nae',0) and clone.data.gold==0,'repeating the event cannot charge again')
	clone.data=game.story.data.duplicate(true)
	clone.data.bells.events.erase('court.pie')
	var starting_gold: int = clone.data.gold
	check(clone.resolve_bell('court.nae',0),'pay with the actual saved gold balance')
	var bribe_slot := 'user://test-nae-bribe.json'
	var reloaded := Journey.new()
	check(clone.save(Journey.START,bribe_slot) and reloaded.resume(bribe_slot),'paid bargain reloads from disk')
	check(reloaded.data.gold==starting_gold-5 and reloaded.data.bells.get('nae_paid',false),'the saved ledger reflects the gold bribe')
	if reloaded.resolve_bell('court.pie',0):
		check(Journey.valid(reloaded.data.duplicate(true)),'taking the pie later preserves the paid balance')
	if game.story.data.bells.events.has('court.pie'):
		clone.data=game.story.data.duplicate(true)
		clone.data.gold=0
		check(clone.resolve_bell('court.nae',0) and clone.data.gold==0,'Anica’s pie buys entry without gold')

func play_activity(id: String, answer: int) -> bool:
	var view=game.ui.page.get_child(0)
	push(KEY_E) # Read the scene before opening the table.
	board_keys+=1
	if id=='court.passage':
		if answer==1:
			push(KEY_C)
			board_keys+=1
			return true
		for room in 3:
			var path:=ActivityTest.solution(room,view.state,func(s): return s.out and s.proof==(room>0))
			if not check(not path.is_empty(),'stealth board %d permits a route without waiting'%room): return false
			for move in path: push(ActivityTest.MOVE[move])
			board_keys+=path.size()
		push(KEY_E)
		board_keys+=1
		return true
	if not check(id=='court.testimony','known table activity'): return false
	for round_index in 3:
		var side:=round_index%2
		if round_index==2:
			check((view.cards[7][0]=='Condica de chei')==(game.story.data.bells.events.get('court.passage',-1)==0),'hearing corroboration reflects the stealth branch')
		for item in 3:
			push(KEY_1+view.ORDER[round_index].find(2*item+side))
			push([KEY_Z,KEY_X,KEY_C][item])
		push(KEY_E)
		push(KEY_1+view.ORDER[round_index].find(6+side))
		push(KEY_V)
		push(KEY_E)
		board_keys+=10
	push(KEY_1+answer)
	push(KEY_E)
	board_keys+=2
	return true

func play_bout(id: String, answer: int) -> bool:
	push(KEY_1 if id=='court.belfry' else KEY_ENTER)
	var bout: Node3D
	for child in game.get_children():
		if child.has_signal('finished') and child.has_method('simulate'): bout=child
	if not check(bout!=null and game.mode=='court_combat','normal campaign input enters '+id): return false
	bout.set_physics_process(false)
	push(KEY_ENTER)
	if not check(bout.state=='play','Enter starts '+id): return false
	push(KEY_ESCAPE)
	check(bout.state=='pause','Esc pauses the actual fight instead of closing the campaign screen')
	push(KEY_ENTER)
	if answer==0:
		bout_seconds+=BoutTest.play_armed(bout)
	elif id!='court.belfry':
		bout_seconds+=BoutTest.play_unarmed_group(bout)
	elif answer==1:
		bout_seconds+=name_guardian(bout)
	else:
		for frame in 3600:
			if bout.state!='play': break
			bout.simulate(DT,Vector3.ZERO)
			bout_seconds+=DT
	if not check(bout.state==('lost' if answer==2 else 'won'),'bout reached its actual outcome '+id+' / '+bout.state): return false
	push(KEY_ENTER)
	await process_frame
	await process_frame
	bouts+=1
	return true

func name_guardian(bout: Node3D) -> float:
	var elapsed := 0.0
	for i in 7200:
		if bout.state!='play': break
		var hero: Vector3=bout.hero.position
		var mark: Vector3=bout.marks[0 if not bout.secured[0] else 1].position
		var foe: Vector3=bout.foes[0].position
		var aim:=mark+(mark-foe).normalized()*1.45
		aim.x=clampf(aim.x,-5.7,5.7)
		aim.z=clampf(aim.z,-4.0,4.0)
		var action:=0
		if bout.handoff.visible:
			aim=bout.handoff.position
			if hero.distance_to(aim)<.98: push(KEY_E)
		if bout.lane.visible:
			var side: Vector3=bout.lane_direction.cross(Vector3.UP)
			var across: float=(hero-bout.lane_from).dot(side)
			if absf(across)<1.17:
				var dodge:=side*(1.0 if across>=0 else -1.0)
				if absf((hero+dodge*1.6).x)>5.8 or absf((hero+dodge*1.6).z)>4.1: dodge=-dodge
				aim=hero+dodge*1.6
				action=BoutTest.Fighter.STEP
			else: aim=hero
		elif bout.hero.rig.max_hp-bout.hero.rig.hp>=30:
			action=BoutTest.Bout.GIFT
		var offset:=aim-hero
		bout.simulate(DT,offset.normalized() if offset.length()>.10 else Vector3.ZERO,action)
		elapsed+=DT
	return elapsed

func run():
	var args:=OS.get_cmdline_user_args()
	var route: Array = ROUTES[int(args[0]) if not args.is_empty() else 0]
	var style: int=route[0]
	var sealed: bool=route[1]
	var answers: Dictionary=route[2]
	var extras: Array=route[3]
	var legacy:=Journey.new().data.duplicate(true)
	legacy.erase('bells')
	legacy.eve=Journey.Midsummer.STEPS.size()
	legacy.q=Journey.Tale.STEPS.size()
	legacy.style=style
	legacy.vow=style-1
	legacy.bronze=0 if sealed else -1
	if sealed: legacy.mountain=Journey.Mountain.STEPS.size()
	legacy.choices={'9':int(sealed),'17':int(sealed),'19':style%2}
	legacy.decisions={'15':int(sealed),'10':int(style==2)}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): legacy.gold+=25
	var chain:=args.has('chain')
	if chain:
		slot='user://test-full-campaign.json'
		var prior:=Journey.new()
		if not check(prior.resume(slot) and prior.can_continue_bells() and not prior.data.bells.active,'finished fresh valley save'): return finish()
		legacy=prior.data.duplicate(true)
	else:
		var file:=FileAccess.open(slot,FileAccess.WRITE)
		file.store_string(JSON.stringify(legacy))
		file.close()
	game.slot=slot
	root.add_child(game)
	game.valley.set_physics_process(false)
	# A chained save may already have mute enabled; never toggle the dummy mixer back on.
	game.muted=true
	game._apply_mute()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game._begin()
	push(KEY_L)
	if game.mode!='ending':
		if not walk_to('square'): return finish()
		push(KEY_E)
	if not check(game.mode=='ending','epilogue'): return finish()
	push(KEY_ENTER)
	push(KEY_ESCAPE)
	for id in ['valley.wreath','valley.toader','valley.loom','valley.luca','valley.slate']:
		if not await interact(id): return finish()
	if not walk_to('market'): return finish()
	push(KEY_E)
	check(game.mode=='bell_loading','portal locks input while staging the floor')
	push(KEY_ESCAPE)
	push(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	if not check(game.mode=='walk' and game.valley.nearby=='court.entry','arrive at court.entry'): return finish()
	check(not Bells.available(game.story.data,'court.mircea'),'Mircea waits until the town has been heard')
	check(game.valley.region.people.has('Banul Stroe') and game.valley.region.people.has('Vochița') and game.valley.region.people.has('Nae, temnicerul'),'all required court residents are mounted')
	push(KEY_M)
	var scroll: ScrollContainer
	for child in game.ui.page.get_children():
		if child is ScrollContainer: scroll=child
	if not check(scroll!=null and scroll.get_child(0).get_child_count()==game.valley.region.sites.size(),'every destination appears in the scrolling legend'): return finish()
	await process_frame
	var last: Button=scroll.get_child(0).get_child(-1)
	last.grab_focus()
	await process_frame
	check(scroll.scroll_vertical>0,'keyboard focus scrolls to the last landmark')
	push(KEY_ENTER)
	await process_frame
	check(game.mode=='walk' and game.valley.destination==game.valley.region.point('court.witness'),
		'last legend row is routable with Enter (%s / %s / %s)'%[game.mode,game.valley.destination,game.valley.region.point('court.witness')])
	var reloaded:=false
	var visited:=[]
	for guard in 60:
		var task:=Bells.task(game.story.data)
		var next:=''
		for id in Story.EVENTS:
			if Bells.available(game.story.data,id) and not Story.EVENTS[id].get('optional',false):
				next=id
				break
		for id in extras:
			if Bells.available(game.story.data,id) and not id in visited:
				next=id
				break
		if next.is_empty(): break
		if not Story.EVENTS[next].get('optional',false):
			check(task.get('title','')==Story.EVENTS[next].title,'tracker names %s (got %s)'%[next,task.get('title','')])
		visited.append(next)
		if not await interact(next,answers.get(next,0)): return finish()
		if next=='court.belfry' and not reloaded:
			reloaded=true
			game._title()
			game._begin()
			check(game.valley.region!=null and game.story.data.bells.events.has('court.belfry'),'reload mid-chapter keeps the night')
	var record: Dictionary=game.story.data.bells.events
	for id in Story.EVENTS:
		var step: Dictionary=Story.EVENTS[id]
		if step.get('optional',false): continue
		var skipped: bool=step.has('route') and not Story.allows(record,id)
		check(record.has(id)!=skipped,'required %s handled on this route'%id)
	for id in extras: check(record.has(id),'optional scene visited '+id)
	var facts:=Story.echoes(game.story.data)
	print('Route facts: ',facts)
	if sealed:
		check(Bells.portal(game.story.data,'court.copper').is_empty(),'sealed route keeps the upper gate shut')
		check(Bells.route_to(game.story.data,'copper.names')=='court.entry','sealed route goes back to the valley well')
	else:
		check(Bells.route_to(game.story.data,'copper.names')=='court.copper','sworn route leaves by the upper gate')
	var saved:=Journey.new()
	check(saved.resume(slot) and saved.data.bells.events==record,'chapter record survives on disk')
	var award:=0
	for id in record:
		award+=int(Bells.event(id).get('bout_rewards',{}).get(record[id],0))
	check(saved.data.gold==legacy.gold+award and resolved.size()==record.size(),'combat awards and event signals apply only once')
	for id in record: check(resolved.count(id)==1,'one signal for '+id)
	for key in ['choices','decisions','style','vow','q','eve','bronze']:
		check(saved.data[key]==legacy[key],'prior campaign value retained: '+key)
	if chain: return finish()
	if sealed:
		if not await travel('court.entry','market') or not await travel('well','copper.well'): return finish()
	else:
		if not await travel('court.copper','copper.entry'): return finish()
		if not await travel('copper.entry','court.copper') or not await travel('court.copper','copper.entry'): return finish()
	if not await interact('copper.names'): return finish()
	check(Bells.task(game.story.data).title==Bells.event('copper.ilinca').title,'Copper picks up the tracker after the trial')
	return finish()

func travel(site: String, landing: String) -> bool:
	if not walk_to(site): return false
	push(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	return check(game.mode=='walk' and game.valley.nearby==landing,'travel to '+landing)

func finish() -> bool:
	print('Court walk: met=%d words=%d walked_sim_s=%.0f board_keys=%d bouts=%d bout_sim_s=%.1f failures=%d'%[met,words_read,court_steps*DT,board_keys,bouts,bout_seconds,failures])
	quit(failures)
	return true
