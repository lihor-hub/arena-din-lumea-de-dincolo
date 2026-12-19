extends SceneTree
## Glass story graph: every answer combination of the required chapter from several prior
## campaigns, with and without the optional scenes, plus random walks in any order.
## All mutations go through Journey.resolve_bell. Also checks the tracker, E at the tracked
## site, text fit, earned answers, save validation, legacy saves and the two story boards.
##   godot --headless -s regions/glass/story/tests/story_test.gd [-- bank.json]

const Journey = preload('res://journey.gd')
const Story = preload('res://regions/glass/story.gd')
const F = preload('res://regions/glass/story/facts.gd')
const Scenes = preload('res://regions/glass/story/scenes.gd')
const People = preload('res://regions/glass/people.gd')
const Puzzles = preload('res://regions/glass/story/puzzles.gd')
const Fixture = preload('res://regions/glass/story/tests/fixture.gd')
const Folio = preload('res://folio.gd')
const Bells = Journey.Bells
const VARIANTS := [
	{'style':0,'fate':'sluice','bronze':-1,'married':true},
	{'style':1,'sealed':true,'fate':'bell','bronze':0,'married':false},
	{'style':2,'fate':'tongue','bronze':1,'married':true,'petru':true},
	{'style':0,'fate':'melted','married':false,'forest':true},
	{'style':1,'fate':'legacy','married':true,'petru':true},
	{'style':2,'fate':'sluice','court':{'court.belfry':2}},
	{'style':0,'fate':'bell','court':{'court.ilinca':1,'court.watch':1}},
]

var failures := 0
var checks := 0
var walks := 0
var steps := 0
var endings := {}
var bank := {}
var longest := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<40: push_error('FAIL '+label)
	return ok

func fits(words: String, label: String) -> void:
	var size:=20 if words.length()>220 else 22
	var h:=Folio.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size).y
	check(h<=131,'dialogue fits (%d px) %s: %s'%[h,label,words.left(60)])

func remember(id: String, line: Dictionary) -> void:
	var key: String = str(line.speaker)+'|'+str(line.words)
	if not bank.has(key): bank[key]={'id':id,'speaker':line.speaker,'words':line.words}

func show_page(d: Dictionary, id: String) -> Dictionary:
	var page:=Bells.page(d,id)
	if not check(not page.is_empty() and str(page.get('speaker','')).length()>0 and str(page.get('words','')).length()>0,'page for '+id): return page
	check(page.words==Story.page(id,d).words,'catalog shows story text for '+id)
	fits(page.words,id)
	remember(id,page)
	for line in page.get('lead_in',[]):
		check(str(line.speaker).length()>0,'lead-in speaker '+id)
		fits(line.words,id+' lead-in')
		remember(id,line)
	# Choice buttons as Campaign._dialogue lays them out.
	if page.has('choices'):
		var shown: Array = []
		var prompts: Dictionary = page.get('prompts',{})
		for i in page.choices.size():
			if prompts.is_empty() or prompts.has(i): shown.append(i)
		check(not shown.is_empty(),'at least one way forward at '+id)
		var width: float=(911.0-10.0*(shown.size()-1))/shown.size()
		for i in shown.size():
			var label: String=(str(i+1)+'   ' if shown.size()>1 else '')+prompts.get(shown[i],page.choices[shown[i]])
			var w:=Folio.Title.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
			check(w<=width-12,'choice fits (%d/%d) %s'%[w,width,label])
	return page

## Answers the dialogue lets a player pick (plus answers a bout can return).
func offered(d: Dictionary, id: String) -> Array:
	var step:=Bells.event(id)
	var count:=Bells.choices(step)
	var page:=Bells.page(d,id)
	var prompts: Dictionary = page.get('prompts',{})
	var out: Array = []
	for i in count:
		var visible: bool = prompts.is_empty() or prompts.has(i)
		var by_bout := false
		for entry in step.get('counterplay_answers',{}):
			if (prompts.is_empty() or prompts.has(entry)) and step.counterplay_answers[entry]==i:
				by_bout=F.bouts_ready()
		if visible or by_bout: out.append(i)
	for i in count:
		var allowed:=Story.allows_answer(d.bells.events,id,i)
		if i in out: check(allowed,'offered answer is allowed %s=%d'%[id,i])
		elif not by_counterplay(step,i): check(not allowed or not prompts.is_empty(),'allowed answer %s=%d is offered'%[id,i])
	return out

func by_counterplay(step: Dictionary, i: int) -> bool:
	return step.get('counterplay_answers',{}).values().has(i)

func resolve(j: Journey, id: String, answer: int) -> bool:
	var before: int = j.data.gold
	if not check(j.resolve_bell(id,answer),'resolve %s=%d'%[id,answer]): return false
	steps+=1
	check(j.data.gold==before+Bells.reward(id,answer),'one payout for '+id)
	for line in Story.reaction(id,answer,j.data):
		check(str(line.speaker).length()>0,'reaction speaker '+id)
		fits(line.words,id+' reaction')
		remember(id,line)
	check(Journey.valid(j.data.duplicate(true)),'record validates after '+id)
	return true

func start(opts: Dictionary) -> Journey:
	var j:=Journey.new()
	j.data=Fixture.save(opts)
	if not check(Journey.valid(j.data.duplicate(true)) and j.data.bells.events.has('copper.trail'),'fixture %s validates'%[opts]): return null
	j.data.bells.region='glass'
	j.data.bells.floor='ridge'
	j.data.bells.anchor='glass.entry'
	check(Journey.valid(j.data.duplicate(true)),'arrival on the ridge validates')
	return j

## The tracked event: Catalog.task names it and E at its site opens it.
func tracked(j: Journey) -> String:
	var task:=Bells.task(j.data)
	var id:=''
	for other in Story.EVENTS:
		if not Story.EVENTS[other].get('optional',false) and Bells.available(j.data,other):
			id=other
			break
	if id.is_empty():
		check(not task.has('title') or task.get('chapter','')!=Story.TITLE,'no stray glass objective')
		return ''
	check(task.get('title','')==Story.EVENTS[id].title and task.get('chapter','')==Story.TITLE,'tracker names %s (got %s)'%[id,task.get('title','')])
	check(task.get('at','')==Story.EVENTS[id].at,'tracker walks to the site of '+id)
	check(Bells.at_site(j.data,Story.EVENTS[id].at)==id,'E at %s opens tracked %s (got %s)'%[Story.EVENTS[id].at,id,Bells.at_site(j.data,Story.EVENTS[id].at)])
	return id

func optional_now(j: Journey) -> Array:
	var out: Array = []
	for id in Story.EVENTS:
		if Story.EVENTS[id].get('optional',false) and Bells.available(j.data,id): out.append(id)
	return out

## Depth-first over every offered answer of the required chain.
func explore(j: Journey, extras: bool, path: Array) -> void:
	if extras:
		for id in optional_now(j):
			show_page(j.data,id)
			var answers:=offered(j.data,id)
			if not resolve(j,id,answers[0] if not answers.is_empty() else 0): return
	var id:=tracked(j)
	if id.is_empty():
		finish(j,path)
		return
	show_page(j.data,id)
	var answers:=offered(j.data,id) if Bells.choices(Bells.event(id))>1 else [0]
	if not check(not answers.is_empty(),'answers at '+id): return
	for answer in answers:
		var branch:=Journey.new()
		branch.data=j.data.duplicate(true)
		if resolve(branch,id,answer): explore(branch,extras,path+[[id,answer]])

func finish(j: Journey, path: Array) -> void:
	walks+=1
	longest=maxi(longest,path.size())
	var r: Dictionary=j.data.bells.events
	if not check(r.has('glass.brothers'),'chapter ends at the brothers: %s'%[path]): return
	check(Bells.portal(j.data,'glass.beyond')=='beyond.entry','the forgotten village opens')
	for id in Story.EVENTS:
		var step: Dictionary=Story.EVENTS[id]
		if step.get('optional',false): continue
		check(r.has(id) or not Story.allows(r,id) or not Bells.meets(r,step.get('needs',[])),'required %s handled'%id)
		if (step.has('route') or step.has('either')) and not Story.allows(r,id): check(not r.has(id),'off-route %s not played'%id)
	var echo:=Story.echoes(j.data)
	check(echo.get('route','') in ['horn','mine'] and echo.costea in ['kept','refused','written'],'echoes after the brothers')
	endings[JSON.stringify([echo.route,echo.veta,echo.gavril,echo.guardian,echo.mine,echo.costea,echo.brothers])]=true
	var village:=Bells.page(j.data,'beyond.threshold')
	check(not village.is_empty(),'beyond picks up after glass')
	# Reload contract: a saved and reloaded record keeps the same chapter state.
	var copy:=j.data.duplicate(true)
	check(Journey.valid(copy) and copy.bells.events==r,'final record validates unchanged')

func random_walk(opts: Dictionary, rng: RandomNumberGenerator) -> void:
	var j:=start(opts)
	if not j: return
	for guard in 60:
		var pool: Array = []
		for id in Story.EVENTS:
			if Bells.available(j.data,id): pool.append(id)
		if pool.is_empty(): break
		var id: String=pool[rng.randi()%pool.size()]
		show_page(j.data,id)
		var answers:=offered(j.data,id) if Bells.choices(Bells.event(id))>1 else [0]
		if not resolve(j,id,answers[rng.randi()%answers.size()]): return
	check(j.data.bells.events.has('glass.brothers'),'random order still reaches the brothers')
	walks+=1

func legacy_checks() -> void:
	var j:=start(VARIANTS[0])
	if not j: return
	var record: Dictionary=j.data.bells.events
	# Old four-step chapter, finished.
	var old:=j.data.duplicate(true)
	for id in F.SHIPPED: old.bells.events[id]=1 if id=='glass.brothers' else 0
	check(Journey.valid(old.duplicate(true)),'finished legacy glass validates')
	check(Bells.portal(old,'glass.beyond')=='beyond.entry','finished legacy keeps the road to the village')
	check(Story.echoes(old).get('legacy',false) and Story.echoes(old).brothers=='coming','legacy echoes say only what happened')
	for id in Story.EVENTS:
		if Story.added(id): check(not Bells.available(old,id),'legacy chapter is not staged again: '+id)
	var mixed:=old.duplicate(true)
	mixed.bells.events['glass.cairn']=0
	check(not Journey.valid(mixed),'legacy record with an added step is rejected')
	# Old chapter stopped midway keeps its four-step path.
	var partial:=j.data.duplicate(true)
	partial.bells.events['glass.shelter']=0
	partial.bells.events['glass.reflection']=0
	check(Journey.valid(partial.duplicate(true)),'partial legacy validates')
	check(Bells.task(partial).get('title','')==Story.EVENTS['glass.luca'].title,'partial legacy continues with Luca')
	var pj:=Journey.new()
	pj.data=partial
	check(pj.resolve_bell('glass.luca',0) and pj.resolve_bell('glass.brothers',0),'partial legacy finishes the old way')
	# Old chapter at its first step only continues with the expansion.
	var first:=j.data.duplicate(true)
	first.bells.events['glass.shelter']=0
	check(Bells.task(first).get('title','')==Story.EVENTS[F.MARKER].title,'shelter-only save continues with the new chapter')
	# Earned answers and pacing in new records.
	var fresh:=Journey.new()
	fresh.data=j.data.duplicate(true)
	for step in [['glass.shelter',0],['glass.ruxandra',1],['glass.ilinca',0],['glass.hospice',0],['glass.dobra',0],['glass.ledger',0]]:
		fresh.resolve_bell(step[0],step[1])
	var early:=fresh.data.duplicate(true)
	early.bells.events['glass.reflection']=0
	check(not Journey.valid(early),'reflection before Dobra’s answer is rejected in the new chapter')
	check(fresh.resolve_bell('glass.veta',2),'Dobra may keep her bowl in peace')
	for step in [['glass.keepsake',0],['glass.reflection',0],['glass.ascent',0]]: fresh.resolve_bell(step[0],step[1])
	check(not fresh.resolve_bell('glass.pass_guard',2),'Ruxandra’s light needs Ruxandra')
	if not F.bouts_ready(): check(not fresh.resolve_bell('glass.pass_guard',0),'no fight answer without a bout')
	check(fresh.resolve_bell('glass.pass_guard',1) and fresh.resolve_bell('glass.cairn',0),'rope at the ring always works')
	var gentle := Journey.new()
	gentle.data=fresh.data.duplicate(true)
	check(gentle.resolve_bell('glass.guardian',2) and Journey.valid(gentle.data),'the ledger earns Veta’s answer even if Dobra was spared')
	check(not F.veta_known(gentle.data.bells.events),'speaking to the guardian does not tell Dobra')
	check(not Bells.available(fresh.data,'glass.nistor') and not Bells.available(fresh.data,'glass.mine_guard'),'the other route stays closed')
	check(fresh.resolve_bell('glass.guardian',1),'light at the threshold always works')
	check(Bells.available(fresh.data,'glass.signal') and not Bells.available(fresh.data,'glass.tally'),'optional signal after the guardian; the tally waits for Luca')

func board_checks() -> void:
	for id in Puzzles.BOARDS:
		var sim: RefCounted=Puzzles.sim(id)
		check(sim.steps.size()>=4,'board %s has depth'%id)
		for i in sim.steps.size():
			var step: Array=sim.steps[i]
			for wrong in 3:
				if wrong==step[2]: continue
				sim.reset()
				for k in i: sim.choose(sim.steps[k][2])
				check(not sim.choose(wrong) and not sim.warning.is_empty() and sim.phase==i,'%s step %d wrong %d explains itself'%[id,i,wrong])
			for option in step[1]:
				var w:=Folio.Title.get_string_size('%d · %s'%[1,option],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
				check(w<=350,'board option fits: '+option)
			for text in [step[0]]:
				check(Folio.Title.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,1098,23).y<=96,'board prompt fits: '+text.left(40))
			for text in [step[3],step[4]]:
				check(ThemeDB.fallback_font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,1168,17).y<=44,'board notice fits: '+text.left(40))
		sim.reset()
		for key in sim.solution(): sim.choose(key)
		check(sim.finished() and sim.commit(),'board %s solves'%id)
		check(Folio.Title.get_multiline_string_size(sim.ending,HORIZONTAL_ALIGNMENT_LEFT,1098,23).y<=96,'board ending fits '+id)
		remember(id,{'speaker':'Zmeul cel Bătrân' if id!='glass.ledger' else 'Condica bolniței','words':sim.ending})

func cast_checks(j: Journey) -> void:
	var cast:=People.cast(j.data)
	var sites: Dictionary=Bells.floor_spec('glass','ridge').sites
	var at := {}
	for speaker in cast:
		var row: Array=cast[speaker]
		if row[1].is_empty(): continue
		check(sites.has(row[1]),'staged at a known site: %s %s'%[speaker,row[1]])
		for other in at.get(row[1],[]):
			check((other as Vector3).distance_to(row[2])>=.62,'actors do not overlap at '+row[1])
		at[row[1]]=at.get(row[1],[])+[row[2]]

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	board_checks()
	legacy_checks()
	for opts in VARIANTS:
		var j:=start(opts)
		if not j: continue
		cast_checks(j)
		explore(j,false,[])
		var k:=start(opts)
		if k: explore(k,true,[])
	var rng:=RandomNumberGenerator.new()
	rng.seed=1913
	for i in 1500: random_walk(VARIANTS[i%VARIANTS.size()],rng)
	# Staging along one full route per variant.
	for opts in VARIANTS:
		var j:=start(opts)
		if not j: continue
		for guard in 40:
			var id:=tracked(j)
			if id.is_empty(): break
			cast_checks(j)
			var answers:=offered(j.data,id) if Bells.choices(Bells.event(id))>1 else [0]
			if not resolve(j,id,answers[-1]): break
	# Fixture.prefix gives peer tests a valid record just before any required event.
	for id in Story.EVENTS:
		if Story.EVENTS[id].get('optional',false): continue
		var j:Journey
		for route in 2:
			j=start(VARIANTS[0])
			if j and Fixture.prefix(j.data,id,{'glass.ascent':route}): break
		if not check(j and Story.ready(j.data,id) and Journey.valid(j.data.duplicate(true)),'prefix opens '+id): continue
		check(id in ['glass.shelter',Story.MARKER] or j.data.bells.events.has(Story.MARKER),'prefix uses the new chapter for '+id)
	for id in Story.EVENTS:
		var used:=false
		for key in bank:
			if bank[key].id==id: used=true
		check(used,'bank covers '+id)
	if not args.is_empty():
		var out:={}
		var n:={}
		for key in bank:
			var line: Dictionary=bank[key]
			n[line.id]=n.get(line.id,0)+1
			out['%s#%d'%[line.id,n[line.id]]]={'speaker':line.speaker,'words':line.words}
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(out,'\t'))
		file.close()
	var words:=0
	for key in bank: words+=str(bank[key].words).split(' ').size()
	print('Glass story: events=%d bank=%d bank_words=%d walks=%d steps=%d longest=%d endings=%d bouts_ready=%s checks=%d failures=%d'%[Story.EVENTS.size(),bank.size(),words,walks,steps,longest,endings.size(),F.bouts_ready(),checks,failures])
	quit(failures)
