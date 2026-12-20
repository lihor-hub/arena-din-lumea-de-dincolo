extends SceneTree
## Plays Tărâmul Celălalt in the real campaign from a save that has just answered the brothers on
## the Glass ridge: the crossing, tracker walking, viewport keys for every lead-in, choice, story
## board (well, names), lane board (loom, crossing) and bout (sluice, pages, bell), a blocked
## write and retry, a reload mid-chapter, optional scenes, the vigil, the way home, the oath,
## the homecoming stops in the valley and the return to the forgotten village after the oath.
##   godot --headless -s regions/beyond/story/tests/walk_test.gd -- <route 0..5>
## With a renderer, pass an existing screenshot directory as the second argument.
## Uses the shipped hooks and dedicated prior-region save fixture in this directory.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Story = preload('res://regions/beyond/story.gd')
const F = preload('res://regions/beyond/story/facts.gd')
const Canon = preload('res://regions/beyond/story/canon.gd')
const Puzzles = preload('res://regions/beyond/story/puzzles.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const Fixture = preload('res://regions/beyond/story/tests/fixture.gd')
const Bells = Journey.Bells
const Voice = preload('res://voice.gd')
## Homecoming speakers with no staged body, mapped to the villager standing at their stop.
const OFFSTAGE := {'Sanda':'hamlet'}
var SLOT := 'user://test-beyond-story.json'
const DT := 1.0/120.0
const DRIVERS := 'res://regions/beyond/encounters/test_bout.gd'
const LOOM := 'res://regions/beyond/interactions/loom.gd'
## [prior campaign, answers (-1 or missing: first offered), optional scenes, bout outcomes, oath, ending].
const ROUTES := [
	[{'style':0,'fate':'sluice','married':true,'glass':{'glass.ascent':0,'glass.costea':1},'glass_extra':['glass.gavril','glass.tally'],'brothers':1},
		{'beyond.name':0,'beyond.promise':0,'beyond.life':0,'beyond.death':0,'beyond.bell':2,'beyond.vigil':0,'beyond.ignat':0,'beyond.toma':1,'beyond.parley':0},
		['beyond.spindle','beyond.fartatul','beyond.nefartatul','beyond.sima','beyond.smaranda','beyond.iovan','beyond.sanziana','beyond.toma','beyond.ignat','beyond.parley'],
		{'beyond.sluice':'arms','beyond.pages':'counterplay'},0,'watch'],
	[{'style':1,'sealed':true,'fate':'bell','bronze':0,'married':false,'glass':{'glass.ascent':1,'glass.costea':2},'brothers':0},
		{'beyond.name':1,'beyond.promise':1,'beyond.sluice':2,'beyond.life':1,'beyond.death':1,'beyond.vigil':1},
		['beyond.spindle','beyond.smaranda','beyond.sanziana','beyond.iovan','beyond.parley'],
		{'beyond.pages':'counterplay','beyond.bell':'counterplay'},0,'threshold'],
	[{'style':0,'fate':'legacy','petru':true,'married':false,'brothers':1,'court':{'court.vochita':0}},
		{'beyond.name':0,'beyond.promise':0,'beyond.cradle':0,'beyond.life':2,'beyond.death':2,'beyond.vigil':0},
		['beyond.petru','beyond.sanziana','beyond.cradle','beyond.iovan','beyond.smaranda'],
		{'beyond.sluice':'counterplay','beyond.pages':'arms','beyond.bell':'arms'},1,'table'],
	[{'style':2,'fate':'sluice','court':{'court.belfry':2},'brothers':1,'glass':{'glass.ascent':1},'glass_extra':['glass.gavril']},
		{'beyond.name':1,'beyond.promise':0,'beyond.life':1,'beyond.death':1,'beyond.vigil':1},
		['beyond.sanziana','beyond.iovan','beyond.parley'],
		{'beyond.sluice':'counterplay','beyond.pages':'arms','beyond.bell':'counterplay'},2,'hands'],
	[{'style':1,'fate':'melted','brothers':0,'glass':{'glass.ascent':0},'court':{'court.vochita':0}},
		{'beyond.name':0,'beyond.promise':1,'beyond.sluice':2,'beyond.cradle':0,'beyond.life':2,'beyond.death':0,'beyond.vigil':0},
		['beyond.spindle','beyond.sanziana','beyond.cradle','beyond.fartatul'],
		{'beyond.pages':'counterplay','beyond.bell':'arms'},0,'sanziana'],
	[{'style':2,'fate':'tongue','bronze':1,'court':{'court.vochita':0},'brothers':0},
		{'beyond.name':1,'beyond.promise':1,'beyond.sluice':2,'beyond.pages':2,'beyond.cradle':0,'beyond.life':2,'beyond.death':1,'beyond.vigil':0},
		['beyond.spindle','beyond.sanziana','beyond.cradle'],
		{'beyond.bell':'counterplay'},2,'hands'],
	[{'style':1,'sealed':true,'fate':'bell','bronze':0,'married':false,'glass':{'glass.ascent':1,'glass.costea':2},'brothers':0},
		{'beyond.name':1,'beyond.promise':1,'beyond.sluice':2,'beyond.life':1,'beyond.death':0,'beyond.vigil':0},
		['beyond.spindle'],{'beyond.pages':'counterplay','beyond.bell':'counterplay'},1,'table'],
]

var game := Game.new()
var failures := 0
var checks := 0
var met := 0
var words_read := 0
var steps := 0
var board_keys := 0
var combat_steps := 0
var bouts_opened := 0
var scene_lines := 0
var stops_heard := 0
var resolved: Array[String] = []
var drivers: Script
var fail_writes := false
var names_first := false
var screenshots := ''

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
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

func capture(label: String) -> void:
	if screenshots.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(screenshots.path_join(label+'.png'))==OK,'capture '+label)

func count(text: String) -> int:
	return 0 if text.strip_edges().is_empty() else text.split(' ',false).size()

func walk_to(id: String) -> bool:
	if game.valley.nearby==id: return true
	if game.valley.goal==id: push(KEY_SPACE)
	elif not check(game.route_to(id),'plot '+id): return false
	var planned: Array=game.valley.route.slice(0,14)
	for i in 20000:
		if game.valley.nearby==id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		steps+=1
	var near:=[]
	if game.valley.region:
		for name in game.valley.region.people:
			var body: Node3D=game.valley.region.people[name]
			if body.position.distance_to(game.valley.hero.position)<1.6: near.append('%s %s'%[name,body.position])
	var bad:=[]
	if game.valley.region:
		for p in planned: if not game.valley.region.can_stand(p): bad.append(p)
		var reg=game.valley.region
		var to: Vector3=reg.point(id)
		for c in ['beyond.wood_crossing','beyond.stone_crossing','beyond.cart_crossing']:
			var cp: Vector3=reg.point(c)
			var who:=[]
			for name in reg.people: if reg.people[name].position.distance_to(cp)<3.0: who.append(name)
			bad.append('%s a=%d b=%d stand=%s who=%s'%[c,reg.path(game.valley.hero.position,cp).size(),reg.path(cp,to).size(),reg.can_stand(cp),who])
		print(grid(reg,to))
		bad.append('hero_stand=%s goal_stand=%s path=%d goal=%s dest=%s'%[reg.can_stand(game.valley.hero.position),reg.can_stand(to),reg.path(game.valley.hero.position,to).size(),game.valley.goal,game.valley.destination])
	return check(false,'reach %s from %s at %s (near: %s; planned %s; unstandable %s)'%[id,game.valley.nearby,game.valley.hero.position,near,planned,bad])

## Debug picture of standable ground around a point: '.' free, '#' blocked, letters for people.
func grid(reg: Node, at: Vector3) -> String:
	var lines:=['around %s (rows north to south)'%at]
	for y in range(-10,11):
		var line:=''
		for x in range(-14,15):
			var p:=at+Vector3(x*.35,0,y*.35)
			var mark:='.' if reg.can_stand(p) else '#'
			for name in reg.people:
				if reg.people[name].position.distance_to(p)<.2: mark=name.substr(0,1)
			if x==0 and y==0: mark='X'
			line+=mark
		lines.append(line)
	return '\n'.join(lines)

func travel(from: String, landing: String) -> bool:
	if not walk_to(from): return false
	push(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	return check(game.valley.nearby==landing and game.mode=='walk','through %s to %s (at %s, %s)'%[from,landing,game.valley.nearby,game.mode])

func board_view() -> Control:
	for child in game.ui.page.get_children():
		if child.has_method('key_action') and child.get('sim')!=null: return child
	return null

## One event, played the way a player would: walk, E, lead-in pages, the board, dialogue or bout,
## then every reaction page. Checks the record only changes once, after the last step.
func interact(id: String, wanted: int, outcomes: Dictionary) -> bool:
	var step:=Bells.event(id)
	if not walk_to(step.at): return false
	if not check(Bells.at_site(game.story.data,step.at)==id,'E at %s opens %s (got %s)'%[step.at,id,Bells.at_site(game.story.data,step.at)]): return false
	# The eastern bank was a legal approach before Lazăr moved into it.
	if id=='beyond.sluice' and wanted==2:
		game.valley.hero.position=Vector3(-21.35,0,1.84)
		if game.story.data.bells.events.get('copper.obste')==2:
			var resolved_record: Dictionary = game.story.data.duplicate(true)
			resolved_record.bells.events[id]=2
			var offset: Vector3 = Canon.cast(resolved_record)['Lazăr'][2]
			game.valley.hero.position=game.valley.region.point(step.at)+offset
		game.valley._navigate(false)
		check(game.valley.can_walk(game.valley.hero.position) and game.valley.nearby==step.at,'sluice interaction position is legal before Lazăr moves')
	var origin: Vector3 = game.valley.hero.position
	var page:=Bells.page(game.story.data,id)
	if id=='valley.lucahome':
		var sealed: bool = game.story.data.choices.get('17')==1
		var meeting: Array = page.lead_in
		check(meeting[1].words.contains('a tras judele') if sealed else meeting[1].words.contains('am tras de funie'),
			'the forge reunion recalls who pulled the rope')
	if id.begins_with('beyond.'):
		check(page.get('words','#')==Story.page(id,game.story.data).get('words',''),'catalog shows story text for '+id)
	check(not str(page.get('words','')).is_empty(),'scene has words '+id)
	var expected:=wanted
	push(KEY_E)
	for line in page.get('lead_in',[]):
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'lead-in before '+id)
		if id=='valley.lucahome':
			check(is_instance_valid(game.valley.conversation.actor),'forge reunion speaker is on site: '+line.speaker)
		words_read+=count(line.words)
		scene_lines+=1
		push(KEY_E)
	met+=1
	words_read+=count(str(page.get('words','')))
	match game.mode:
		'bell_activity':
			var view:=board_view()
			if not check(view!=null,'board view for '+id): return false
			push(KEY_E)
			await capture(id)
			if id in Puzzles.BOARDS:
				push(KEY_E)
				check(not view.notice.text.is_empty() and not game.story.data.bells.events.has(id),'a wrong first move explains itself on '+id)
				push(KEY_H)
				push(KEY_R)
				for key in view.sim.solution(): push(KEY_1+key)
				check(view.sim.finished() and not game.story.data.bells.events.has(id),'solved board waits for E on '+id)
				board_keys+=4+view.sim.solution().size()
				if id=='beyond.wall' and fail_writes:
					block_write()
					push(KEY_E)
					retry(id)
				else: push(KEY_E)
				expected=0
			elif id=='beyond.table':
				if not loom(view): return false
				expected=0
			elif id=='beyond.parley':
				if not crossing(view): return false
				expected=0
			else: return check(false,'unknown board at '+id)
		'dialogue':
			if not check(game.bell_page==id,'dialogue %s (page %s)'%[id,game.bell_page]): return false
			if id in ['beyond.threshold','beyond.life','beyond.death','beyond.vigil','valley.oath']:
				await capture(id)
			var speaker: String=str(page.get('speaker',''))
			if game.valley.region and game.valley.region.people.has(speaker):
				check(game.valley.conversation.actor==game.valley.region.people.get(speaker),'%s is staged at %s for %s'%[speaker,step.at,id])
			if step.has('choices'):
				var edge:=181.0
				for button in game.ui.actions:
					if button.position.y!=602: continue
					check(button.position.x>=edge and button.get_rect().end.x<=1093,'choice button fits in '+id+': '+button.text)
					edge=button.get_rect().end.x
				var offered: Array=game.bell_choice_answers
				var entry:=wanted
				if outcomes.has(id): entry=0
				elif entry<0 or not entry in offered:
					check(wanted<0,'%s offers answer %d (%s)'%[id,wanted,offered])
					entry=offered[0]
				if id=='valley.oath' and not offered.has(1):
					check(not game.story.resolve_bell(id,1),'oath handler enforces Luca’s consent')
				for hidden in range(Bells.choices(step)):
					if hidden in offered: continue
					if id.begins_with('beyond.') and not Story.allows_answer(game.story.data.bells.events,id,hidden):
						check(not game.story.resolve_bell(id,hidden),'Journey rejects unearned answer %s=%d'%[id,hidden])
					elif id.begins_with('beyond.'):
						check(hidden in step.get('counterplay_answers',{}).values(),'only the bout can award hidden answer %s=%d'%[id,hidden])
				var fight: bool=step.get('combat',{}).has(entry)
				if fight and not outcomes.has(id): outcomes[id]='counterplay'
				var index: int=offered.find(entry)
				if not check(index>=0,'%s offers entry %d (%s)'%[id,entry,offered]): return false
				var blocked:=fail_writes and id=='beyond.life'
				if blocked: block_write()
				push(KEY_1+index if game.choice_page else KEY_ENTER)
				if blocked: retry(id)
				expected=entry
				if fight:
					var outcome: String=outcomes[id]
					if not await bout(id,outcome): return false
					expected=step.counterplay_answers[entry] if outcome=='counterplay' else entry
			else:
				push(KEY_E)
				expected=0
		_: return check(false,'E at %s opened unexpected mode %s'%[id,game.mode])
	await process_frame
	await process_frame
	var reaction: Array=Story.reaction(id,expected,game.story.data) if id.begins_with('beyond.') else []
	for line in reaction:
		check(game.mode=='dialogue' and game.bell_page.is_empty(),'visible reaction after '+id)
		check(resolved.count(id)==1,'answer committed before its reaction '+id)
		words_read+=count(line.words)
		scene_lines+=1
		push(KEY_E)
	if game.mode=='dialogue' and game.bell_page==id: push(KEY_E)
	if id=='beyond.sluice':
		check(game.valley.can_walk(game.valley.hero.position) and game.valley.hero.position.distance_to(origin)<1.55,
			'opening the sluice leaves the hero on walkable ground beside it')
	return check(game.story.data.bells.events.get(id,-1)==expected and game.mode=='walk','resolved %s=%d (got %s, mode %s)'%[id,expected,game.story.data.bells.events.get(id,-1),game.mode])

## The interactions lane's loom: a rejected row first, then five valid rows from the keyboard.
func loom(view: Control) -> bool:
	var Loom: Script=load(LOOM)
	push(KEY_E)
	board_keys+=1
	check(view.sim.cloth.is_empty() and not game.story.data.bells.events.has('beyond.table'),'empty pick rejected in place')
	for i in Loom.MAIN:
		var row: Array=[]
		for mask in range(1<<Loom.WIDTH):
			row=sample(view.sim,mask,Loom.WIDTH)
			if not row.is_empty(): break
		if not check(not row.is_empty(),'a valid row exists at %d'%i): return false
		for column in Loom.WIDTH:
			push(KEY_W if row[view.sim.cursor]==1 else KEY_S)
		push(KEY_E)
		board_keys+=Loom.WIDTH+1
	if not check(view.sim.finished() and not game.story.data.bells.events.has('beyond.table'),'woven cloth waits for E'): return false
	push(KEY_E)
	board_keys+=1
	return true

func sample(sim: RefCounted, mask: int, width: int) -> Array:
	var row := []
	for i in width:
		var side := 1 if mask & (1<<i) else -1
		if sim.required(i) not in [0,side]: return []
		if i>=2 and row[i-1]==side and row[i-2]==side: return []
		row.append(side)
	return row

## The interactions lane's crossing model: the pin trial, then the paid terms carried across.
func crossing(view: Control) -> bool:
	push(KEY_C)
	check(not game.story.data.bells.events.has('beyond.parley'),'cannot confirm untested terms')
	for key in [KEY_D,KEY_D,KEY_D,KEY_D,KEY_A,KEY_E,KEY_D,KEY_D,KEY_D]: push(key)
	if not check(view.sim.waiting_choice(),'pin trial done, terms to choose'): return false
	push(KEY_1)
	for symbol in 'dedess'+'eddwwe'+'ssde'+'awwd':
		push({'a':KEY_A,'d':KEY_D,'w':KEY_W,'s':KEY_S,'e':KEY_E}[symbol])
	board_keys+=31
	if not check(view.sim.done() and not game.story.data.bells.events.has('beyond.parley'),'paid terms tested, not committed'): return false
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
	if id=='beyond.pages' and fail_writes:
		# Fail forward: a lost bout costs nothing, R restarts at full health.
		fight.hero.rig.hp=0
		fight.simulate(DT,Vector3.ZERO)
		check(fight.state=='lost' and not game.story.data.bells.events.has(id),'a lost bout records nothing')
		push(KEY_R)
		check(fight.state=='play' and fight.hero.rig.hp==fight.hero.rig.max_hp,'R retries at full health')
	combat_steps+=drivers.arms_route(fight) if outcome=='arms' else drivers.alternate_route(fight)
	if not check(fight.result==outcome,'%s cleared via %s (got %s)'%[id,outcome,fight.result]): return false
	check(not game.story.data.bells.events.has(id),'fight waits for confirmation to record '+id)
	push(KEY_ENTER)
	await process_frame
	await process_frame
	return true

func block_write() -> void:
	check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SLOT+'.new'))==OK,'block the temporary file in the private save')

func retry(id: String) -> void:
	check(game.mode=='bell_retry','write failure presents Retry')
	check(not game.story.data.bells.events.has(id) and id not in resolved,'failed write leaves the answer and signal pending '+id)
	var on_disk := Journey.new()
	check(on_disk.resume(SLOT) and on_disk.data==game.story.data,'last committed record still matches the live campaign')
	check(DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+'.new'))==OK,'remove the private blocker')
	push(KEY_ENTER)

## Staging never walls in a station: every open event's site has a path from the landing.
func reachable() -> void:
	var reg: Node=game.valley.region
	if reg==null: return
	for id in Story.EVENTS:
		if not Bells.available(game.story.data,id): continue
		var site: String=Bells.event(id).at
		check(not reg.path(reg.point('beyond.entry'),reg.point(site)).is_empty(),'%s at %s stays reachable from the landing'%[id,site])
	if not game.story.data.bells.events.has('beyond.pages') and reg.people.has('Mărioara'):
		var p: Vector3=reg.people['Mărioara'].position
		var footprint:=AABB(p-Vector3(.22,0,.22),Vector3(.44,1.3,.44))
		var scenery: Array=reg.solids.slice(0,reg.solids.size()-reg.people.size())
		check(not scenery.any(func(solid): return solid.intersects(footprint)),'Mărioara does not stand inside furniture while the pages are missing')

func next_event(extras: Array, visited: Array) -> String:
	var data: Dictionary=game.story.data
	for id in extras:
		if id in visited or not Bells.available(data,id): continue
		if Bells.site_address(Bells.event(id).at)!=[data.bells.region,data.bells.floor]: continue
		if Bells.at_site(data,Bells.event(id).at)==id: return id
	if names_first:
		for id in ['beyond.pages','beyond.wall','beyond.death']:
			if Bells.available(data,id): return id
	var task: Dictionary=Bells.task(data)
	for id in Story.EVENTS:
		if Bells.available(data,id) and not Story.EVENTS[id].get('optional',false):
			check(task.get('title','')==Story.EVENTS[id].title,'tracker names %s (%s)'%[id,task.get('title','')])
			return id
	return ''

func run():
	var args:=OS.get_cmdline_user_args()
	var index:=int(args[0]) if not args.is_empty() else 0
	var chain:=args.has('chain')
	if args.size()>1 and not chain and DisplayServer.get_name()!='headless': screenshots=args[1]
	fail_writes=index==0
	names_first=index==4
	var route: Array=ROUTES[index]
	var answers: Dictionary=route[1]
	var extras: Array=route[2].duplicate()
	var outcomes: Dictionary=route[3].duplicate()
	drivers=load(DRIVERS)
	root.size=Vector2i(1280,720)
	var start: Dictionary
	if chain:
		SLOT='user://test-full-campaign.json'
		var prior:=Journey.new()
		if not check(prior.resume(SLOT),'load the played Glass save'): return finish(index)
		start=prior.data
		# The migration route may not have met Petru in Copper or Glass as the fixture does.
		if not Story.allows(start.bells.events,'beyond.petru'): extras.erase('beyond.petru')
	else:
		start=Fixture.save(route[0])
		var file:=FileAccess.open(SLOT,FileAccess.WRITE)
		file.store_string(JSON.stringify(start))
		file.close()
	if not check(start.bells.events.has('glass.brothers') and Journey.valid(start.duplicate(true)),'save from Glass validates'): return finish(index)
	game.slot=SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game.muted=true
	game._apply_mute()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game._begin()
	if not check(game.valley.region!=null and game.valley.nearby=='glass.beyond','load at the northern threshold in Glass'): return finish(index)
	if not await travel('glass.beyond','beyond.entry'): return finish(index)
	await capture('arrival')
	push(KEY_M)
	check(game.mode=='map','M opens the village map')
	await capture('beyond-map')
	push(KEY_M)
	check(Bells.task(game.story.data).get('title','')==Story.EVENTS['beyond.threshold'].title,'tracker points to the bell-ringer')
	check(Bells.portal(game.story.data,'beyond.home').is_empty(),'the shortcut cannot bypass the vigil')
	check(not game.valley.region.people.has('Ilinca') and not game.valley.region.people.has('Luca'),'Ilinca and Luca stayed in the valley after Glass')
	var visited:=[]
	var reloaded:=false
	for guard in 60:
		var next:=next_event(extras,visited)
		if next.is_empty(): break
		visited.append(next)
		if not await interact(next,answers.get(next,-1),outcomes): return finish(index)
		if next=='beyond.promise' and not reloaded:
			reloaded=true
			var before: Dictionary=game.story.data.bells.events.duplicate()
			game._title()
			game._begin()
			check(game.valley.region!=null and game.valley.nearby=='beyond.entry' and game.story.data.bells.events==before,'reload mid-chapter returns to the village landing with the record')
		reachable()
		if next=='beyond.vigil': break
	var record: Dictionary=game.story.data.bells.events
	if names_first: check(resolved.find('beyond.death')<resolved.find('beyond.sluice'),'the name strand can finish before the water strand')
	for id in Story.EVENTS:
		if not Story.EVENTS[id].get('optional',false) and not id in ['beyond.dawn','beyond.brothers']:
			check(record.has(id),'required %s played'%id)
	for id in extras: check(record.has(id),'optional scene visited '+id)
	if not Story.allows(record,'beyond.petru'):
		check(not record.has('beyond.petru'),'no meeting with Petru is invented for the old save')
	for id in answers:
		if id in extras or not Story.EVENTS[id].get('optional',false): check(record.get(id,-9)==answers[id],'answer kept %s=%d (got %d)'%[id,answers[id],record.get(id,-9)])
	for id in route[3]:
		var want: int=Story.EVENTS[id].counterplay_answers[0] if route[3][id]=='counterplay' else 0
		check(record.get(id,-9)==want,'bout outcome kept %s=%d'%[id,record.get(id,-9)])
	var shown:=0
	for row in Canon.PROPS:
		var visible: bool=record.has(row[3]) if row.size()==4 else record.get(row[3],-1)==row[4]
		if visible: shown+=1
		check((row in game.valley.region.layout_state[0])==visible,'mounted dressing matches '+str(row[3]))
	check(shown>0,'route changes the village scenery')
	var echo:=Story.echoes(game.story.data)
	print('Beyond echoes: ',echo)
	check(not echo.is_empty() and not echo.legacy,'echoes after the vigil')
	var saved:=Journey.new()
	check(saved.resume(SLOT) and saved.data.bells.events==record,'chapter record survives on disk')
	var gold: int=start.gold
	for id in record:
		if id.begins_with('beyond.'):
			check(resolved.count(id)==1,'one signal for '+id)
			gold+=Bells.reward(id,record[id])
	check(saved.data.gold==gold and game.story.data.gold==gold,'one payout per resolved bout (gold %d, expected %d)'%[game.story.data.gold,gold])
	for key in ['choices','decisions','style','vow','q','eve','bronze','answers']:
		check(saved.data[key]==start[key],'prior campaign value retained: '+key)
	for id in start.bells.events: check(record.get(id)==start.bells.events[id],'earlier answer retained: '+id)
	# Home: the reunion, Luca, the oath and the morning after, then every homecoming stop.
	if not await travel('beyond.home','square'): return finish(index)
	var home_answers:={'valley.oath':route[4]}
	for guard in 12:
		var next:=''
		for id in ['valley.reunion','valley.sanda','valley.lucahome','valley.oath','valley.after']:
			if Bells.available(game.story.data,id):
				next=id
				break
		if next.is_empty(): break
		if not await interact(next,home_answers.get(next,0),{}): return finish(index)
	check(game.story.data.bells.events.get('valley.oath',-1)==route[4],'oath %d sworn'%route[4])
	var end:=Homecoming.ending(game.story.data)
	check(end==route[5],'ending %s reached (got %s)'%[route[5],end])
	if end=='table':
		var took_luca:=Bells.Home.luca_taken(game.story.data)
		if not chain: check(took_luca==(index==2),'fixture paid the intended name')
		var before: Dictionary=game.story.data.bells.events.duplicate()
		game._title()
		game._begin()
		game.valley.set_physics_process(false)
		check(game.story.data.bells.events==before and Bells.Home.luca_taken(game.story.data)==took_luca,'reload retains payment and vigil')
		if not await travel('square','beyond.home') or not await travel('beyond.home','square'): return finish(index)
		var bridge:=Homecoming.stop('bridge',game.story.data)
		check(bridge.get('words','').contains('Mâna care a tras de lanț era a mea') if took_luca else bridge.get('words','').contains('Aici l-am pus pe Luca în lanț'),'Costea owns the chains after reload and round trip')
		check(bridge.get('words','').contains('De acolo îl știu, nu din amintire.')==took_luca,'Costea only relearns Luca from the bowl if Luca paid')
	var stops:=Homecoming.stops(game.story.data)
	check(stops.size()>=5,'homecoming has at least five stops')
	check(game.valley.homecoming_art.get_child_count()==Homecoming.props(game.story.data).size(),'the oath restores valley dressing')
	check(Bells.task(game.story.data).title==Homecoming.ENDINGS[end],'tracker shows the actual homecoming')
	push(KEY_J)
	await capture('homecoming-journal')
	for entry: Dictionary in stops:
		var label: String=game._site_name(entry.at)+' · '+entry.speaker
		check(game.ui.actions.any(func(button): return button.text==label),'journal lists '+label)
	push(KEY_J)
	if end=='table':
		if not walk_to('cart'): return finish(index)
		push(KEY_E)
		var safta: Node3D=game.valley.villagers.mill
		check(game.mode=='bell_activity' and safta.visible and safta.position.distance_to(game.valley.hero.position)<5.0,'Safta is at the cart when starting the winter workshop')
		push(KEY_ESCAPE)
		check(game.mode=='walk' and Bells.available(game.story.data,'valley.winter'),'leaving the workshop preserves both visits')
	for entry: Dictionary in stops:
		if not walk_to(entry.at): return finish(index)
		check(Bells.at_site(game.story.data,entry.at).is_empty(),'no event shadows the stop at '+entry.at)
		push(KEY_E)
		if not check(game.mode=='dialogue' and game._region_ambient()==entry,'homecoming stop at %s speaks (%s)'%[entry.at,game.mode]):
			if game.mode!='walk': push(KEY_ESCAPE)
			continue
		if entry.speaker in OFFSTAGE:
			# Sanda has no body; Dochia, who stands at the hamlet, must not mouth her lines.
			var bystander: Node3D=game.valley.villagers.get(OFFSTAGE[entry.speaker])
			check(game.valley.conversation.actor==null and game.voice.actor==null and not bystander.speaking,
				'%s speaks at %s without borrowing a bystander'%[entry.speaker,entry.at])
			check(game.voice.stream!=null and game.voice.index.has(Voice.clip_key(entry.speaker,entry.words)),
				'%s keeps her own recorded voice at %s'%[entry.speaker,entry.at])
		else:
			check(is_instance_valid(game.valley.conversation.actor),'speaking actor is on site at '+str(entry.at))
		if entry.at=='mill' and end=='table':
			check(game.valley.conversation.actor==game.valley.villagers.mill and Bells.available(game.story.data,'valley.winter'),'Safta speaks at the mill before the workshop is finished')
		if entry.at in ['mill','ruts']: await capture('homecoming-'+entry.at)
		stops_heard+=1
		words_read+=count(entry.words)
		push(KEY_E)
		check(game.mode=='walk','stop at %s closes'%entry.at)
	check(not Homecoming.closing(game.story.data).is_empty(),'ending has a closing line')
	# Back to the forgotten village after the oath: the morning there and the brothers.
	if not await travel('square','beyond.home'): return finish(index)
	for id in ['beyond.dawn','beyond.brothers','beyond.lucaafter']:
		if Bells.available(game.story.data,id):
			if not await interact(id,0,{}): return finish(index)
	check(game.story.data.bells.events.has('beyond.dawn') and game.story.data.bells.events.has('beyond.brothers'),'the village after the oath is playable')
	var people: Dictionary=game.valley.region.people
	check(people.has('Fârtatul')!=(echo.zmeu=='let_go'),'Fârtatul leaves the village only when he took the rope')
	check(people.has('Sânziana')!=(echo.life=='sanziana'),'Sânziana is gone from the prispă only when she went home')
	check(Bells.task(game.story.data).get('chapter','')!=Story.TITLE,'no Beyond objective left after the oath')
	var after:=Journey.new()
	check(after.resume(SLOT) and Journey.valid(after.data.duplicate(true)),'the finished campaign reloads and validates')
	return finish(index)

func finish(index: int) -> bool:
	print('Beyond walk route=%d events=%d exchange_pages=%d stops=%d words=%d walked_sim_s=%.1f board_keys=%d bouts=%d combat_sim_s=%.1f checks=%d failures=%d'%[index,met,scene_lines,stops_heard,words_read,steps*DT,board_keys,bouts_opened,combat_steps*DT,checks,failures])
	quit(failures)
	return true
