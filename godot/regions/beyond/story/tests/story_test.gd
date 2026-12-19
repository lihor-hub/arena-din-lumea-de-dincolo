extends SceneTree
## Tărâm story graph: every answer combination of the required chapter from several prior
## campaigns, with and without the optional scenes, then the homecoming with each oath and the
## return to the forgotten village. Random walks take optional scenes in any order.
## All mutations go through Journey.resolve_bell and Journey.travel_bells. Also checks the tracker,
## E at the tracked site, text fit, earned answers, save validation, legacy saves, the two story
## boards, the staging and the homecoming dressing. With an argument, writes the voice bank.
##   godot --headless -s regions/beyond/story/tests/story_test.gd [-- bank.json]
## Needs the catalog/journey wiring described in story/README.md (Integration).

const Journey = preload('res://journey.gd')
const Story = preload('res://regions/beyond/story.gd')
const F = preload('res://regions/beyond/story/facts.gd')
const Scenes = preload('res://regions/beyond/story/scenes.gd')
const Canon = preload('res://regions/beyond/story/canon.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const Puzzles = preload('res://regions/beyond/story/puzzles.gd')
const Fixture = preload('res://regions/beyond/story/tests/fixture.gd')
const Folio = preload('res://folio.gd')
const Bells = Journey.Bells
const VARIANTS := [
	{'style':0,'fate':'sluice','married':true,'glass':{'glass.ascent':0,'glass.costea':1},'glass_extra':['glass.gavril','glass.tally'],'brothers':1},
	{'style':1,'sealed':true,'fate':'bell','bronze':0,'married':false,'glass':{'glass.ascent':1,'glass.costea':2},'brothers':0},
	{'style':2,'fate':'tongue','bronze':1,'glass':{'glass.ascent':0,'glass.costea':0},'brothers':1},
	{'style':0,'fate':'legacy','petru':true,'married':false,'brothers':1,'court':{'court.vochita':0}},
	{'style':1,'fate':'melted','brothers':0,'glass':{'glass.ascent':0},'court':{'court.vochita':0}},
	{'style':2,'fate':'sluice','court':{'court.belfry':2},'brothers':1,'glass':{'glass.ascent':1},'glass_extra':['glass.gavril']},
]
const RANDOM_WALKS := 1500

var failures := 0
var checks := 0
var walks := 0
var steps := 0
var endings := {}
var outcomes := {}
var bank := {}
var measured := {}
var longest := 0
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<40: push_error('FAIL '+label)
	return ok

func fits(words: String, label: String) -> void:
	if measured.has(words): return
	measured[words]=true
	var size:=20 if words.length()>220 else 22
	var h:=Folio.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size).y
	check(h<=131,'dialogue fits (%d px) %s: %s'%[h,label,words.left(60)])
	for bad in ['ş','ţ','Ş','Ţ']: check(not words.contains(bad),'comma-below diacritics in '+label)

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
		check(str(line.speaker).length()>0 and str(line.words).length()>0,'lead-in line '+id)
		fits(line.words,id+' lead-in')
		remember(id,line)
	if page.has('choices'):
		var shown: Array = []
		var prompts: Dictionary = page.get('prompts',{})
		for i in page.choices.size():
			if prompts.is_empty() or prompts.has(i): shown.append(i)
		check(not shown.is_empty(),'at least one way forward at '+id)
		var width: float=(911.0-10.0*(shown.size()-1))/shown.size()
		for i in shown.size():
			var label: String=(str(i+1)+'   ' if shown.size()>1 else '')+prompts.get(shown[i],page.choices[shown[i]])
			if measured.has('btn|'+label+str(width)): continue
			measured['btn|'+label+str(width)]=true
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
			if (prompts.is_empty() or prompts.has(entry)) and step.counterplay_answers[entry]==i: by_bout=true
		if visible or by_bout: out.append(i)
	for i in count:
		var allowed:=Story.allows_answer(d.bells.events,id,i)
		if i in out: check(allowed,'offered answer is allowed %s=%d'%[id,i])
		elif not step.get('counterplay_answers',{}).values().has(i): check(not allowed or not prompts.is_empty(),'allowed answer %s=%d is offered'%[id,i])
	return out

func resolve(j: Journey, id: String, answer: int) -> bool:
	var before: int = j.data.gold
	if not check(j.resolve_bell(id,answer),'resolve %s=%d'%[id,answer]): return false
	steps+=1
	check(j.data.gold==before+Bells.reward(id,answer),'one payout for '+id)
	for line in Story.reaction(id,answer,j.data):
		check(str(line.speaker).length()>0,'reaction speaker '+id)
		fits(line.words,id+' reaction')
		remember(id,line)
	return true

func arrive(opts: Dictionary) -> Journey:
	var j:=Journey.new()
	j.data=Fixture.save(opts)
	if not check(j.data.bells.events.has('glass.brothers') and Journey.valid(j.data.duplicate(true)),'fixture %s reaches the brothers and validates'%[opts]): return null
	if not check(j.travel_bells('glass.beyond')=='beyond.entry','the ridge threshold leads into the forgotten village'): return null
	check(Journey.valid(j.data.duplicate(true)),'arrival in the village validates')
	check(Bells.site_address('beyond.entry')==['beyond','village'],'entry on the village floor')
	return j

## The tracked event: Catalog.task names it and E at its site opens it.
func tracked(j: Journey) -> String:
	var task:=Bells.task(j.data)
	var id:=''
	for other in Story.EVENTS:
		if not Story.EVENTS[other].get('optional',false) and Bells.available(j.data,other):
			id=other
			break
	if id.is_empty(): return ''
	check(task.get('title','')==Story.EVENTS[id].title and task.get('chapter','')==Story.TITLE,'tracker names %s (got %s)'%[id,task.get('title','')])
	check(task.get('at','')==Story.EVENTS[id].at,'tracker walks to the site of '+id)
	check(Bells.site_address(Story.EVENTS[id].at)==['beyond','village'],'site of %s is on the village floor'%id)
	check(Bells.at_site(j.data,Story.EVENTS[id].at)==id,'E at %s opens tracked %s (got %s)'%[Story.EVENTS[id].at,id,Bells.at_site(j.data,Story.EVENTS[id].at)])
	return id

func optional_now(j: Journey) -> Array:
	var out: Array = []
	for id in Story.EVENTS:
		if Story.EVENTS[id].get('optional',false) and Bells.available(j.data,id): out.append(id)
	return out

func clone(j: Journey) -> Journey:
	var k:=Journey.new()
	k.data=j.data.duplicate(true)
	return k

## Optional scenes in chapter order; answers rotate with `salt` so the graph covers each of them.
func take_optionals(j: Journey, salt: int) -> void:
	for guard in 20:
		var pending:=optional_now(j)
		pending=pending.filter(func(id): return not id in ['beyond.dawn','beyond.brothers','beyond.lucaafter'])
		if pending.is_empty(): return
		var id: String=pending[0]
		show_page(j.data,id)
		var answers:=offered(j.data,id)
		if not check(not answers.is_empty(),'optional %s has an answer'%id): return
		if not resolve(j,id,answers[salt%answers.size()]): return

func walk_required(j: Journey, with_optionals: bool, salt: int, depth: int = 0) -> void:
	if with_optionals: take_optionals(j,salt+depth)
	var id:=tracked(j)
	if id.is_empty():
		finish_chapter(j,salt)
		return
	show_page(j.data,id)
	var answers:=offered(j.data,id)
	if not check(not answers.is_empty(),'required %s has an answer'%id): return
	for i in answers.size():
		var k:=clone(j)
		if not resolve(k,id,answers[i]): continue
		if i==0 or id in ['beyond.vigil']: check(Journey.valid(k.data.duplicate(true)),'record validates after %s=%d'%[id,answers[i]])
		walk_required(k,with_optionals,salt*3+i,depth+1)

## After the vigil: no Beyond objective, the path home, the homecoming with every allowed oath.
func finish_chapter(j: Journey, salt: int) -> void:
	walks+=1
	var r: Dictionary=j.data.bells.events
	check(Journey.valid(j.data.duplicate(true)),'finished chapter validates')
	for id in Story.EVENTS:
		if not Story.EVENTS[id].get('optional',false): check(r.has(id),'required %s done'%id)
	var echo:=Story.echoes(j.data)
	check(not echo.is_empty() and echo.legacy==false,'echoes after the vigil')
	outcomes[[echo.life,echo.death,echo.zmeu,echo.sluice,echo.pages].hash()]=true
	check(Bells.portal(j.data,'beyond.home')=='square','the path home opens after the vigil')
	var home:=clone(j)
	if not check(home.travel_bells('beyond.home')=='square','walk home to the square'): return
	for id in ['valley.reunion','valley.lucahome']:
		if not check(Bells.available(home.data,id),'%s follows the vigil'%id): return
		record_home_page(home.data,id)
		home.resolve_bell(id,0)
	var oath_page := record_home_page(home.data,'valley.oath')
	var oaths: Array = oath_page.prompts.keys()
	if not oaths.has(1):
		var historical := clone(home)
		check(not home.resolve_bell('valley.oath',1),'a Copper watch pledge cannot be spent as consent')
		historical.data.bells.events['valley.oath']=1
		check(Journey.valid(historical.data.duplicate(true)) and Bells.Home.luca_taken(historical.data),'previously sworn Death remains loadable on the Copper tongue route')
	for oath in oaths:
		if salt%2==1 and oath!=oaths[salt%oaths.size()]: continue
		var k:=clone(home)
		if not check(k.resolve_bell('valley.oath',oath) and k.resolve_bell('valley.after',0),'oath %d and its aftermath'%oath): continue
		check(Journey.valid(k.data.duplicate(true)),'oath %d validates'%oath)
		homecoming(k)

func record_home_page(data: Dictionary, id: String) -> Dictionary:
	var page := Bells.page(data,id)
	for line in page.get('lead_in',[])+[page]:
		fits(line.words,id)
		remember(id,line)
	return page

func homecoming(k: Journey) -> void:
	var end:=Homecoming.ending(k.data)
	if not check(Homecoming.ENDINGS.has(end),'ending reached (%s)'%end): return
	var r: Dictionary = k.data.bells.events
	if r['valley.oath']==2:
		check(end=='hands','Covenant owns the homecoming under every Life answer')
		var watch := Homecoming.stop('toader',k.data).words as String
		check(watch.contains('Șoimu')==(r.get('beyond.parley',-1)==1),'Șoimu joins the roster only on the watch bargain')
		if F.life(r)=='yearly': check(not Homecoming.stop('manor',k.data).is_empty(),'the yearly threshold survives Covenant')
		if F.life(r)=='sanziana': check(not Homecoming.stop('ruts',k.data).is_empty(),'Sânziana still comes home under Covenant')
	if r['valley.oath']==1 and Bells.Home.luca_taken(k.data) and F.death(r)=='kept':
		check(not (Homecoming.stop('forge',k.data).words as String).contains('Ignat'),'Manea cannot get Ignat from a kept page')
	endings[end]=endings.get(end,0)+1
	var stops:=Homecoming.stops(k.data)
	check(stops.size()>=5,'the homecoming has at least five stops in %s'%end)
	var seen := {}
	for stop in stops:
		check(Journey.SITES.has(stop.at),'homecoming stop at a valley site '+stop.at)
		# Campaign opens events and portals before ambient pages: neither may shadow a stop.
		# An optional scene may come first; once played it frees the stop.
		var first:=Bells.at_site(k.data,stop.at)
		check(Bells.portal(k.data,stop.at).is_empty() and (first.is_empty() or Bells.event(first).get('optional',false)),'nothing shadows the stop at '+stop.at)
		check(not seen.has(stop.at),'one stop per site '+stop.at)
		seen[stop.at]=true
		fits(stop.words,'homecoming '+end+' '+stop.at)
		remember('home.'+stop.at,stop)
		check(Homecoming.stop(stop.at,k.data)==stop,'stop lookup '+stop.at)
	fits(Homecoming.closing(k.data),'closing '+end)
	remember('home.closing',{'speaker':'Ilinca','words':Homecoming.closing(k.data)})
	for row in Homecoming.props(k.data):
		for site in Journey.SITES:
			if Journey.SITES[site].distance_to(row[0])<1.1: check(false,'homecoming dressing keeps %s clear'%site)
		check(row[1].y<=1.25,'homecoming dressing stays low')
	# The forgotten village after the oath: changed people and two new visits.
	check(k.travel_bells('square')=='beyond.home','the square leads back to the forgotten village')
	for id in ['beyond.dawn','beyond.brothers']:
		if not check(Bells.available(k.data,id),'%s after the oath'%id): continue
		show_page(k.data,id)
		k.resolve_bell(id,0)
	if Bells.Home.luca_taken(k.data):
		check(Bells.available(k.data,'beyond.lucaafter'),'Luca waits at the table after Death took him')
	check(not Bells.available(k.data,'beyond.parley'),'no new bargain after the oath')
	check(Journey.valid(k.data.duplicate(true)),'return after the oath validates')
	stage(k.data,'after '+end)

## Story staging stands people on real sites, never two on one spot.
func stage(d: Dictionary, label: String) -> void:
	var spots := {}
	var cast: Dictionary = Bells.REGIONS.beyond.people.cast(d)
	cast.merge(Canon.cast(d),true)
	for name in cast:
		var row: Array=cast[name]
		if row[1]=='': continue
		if not check(Bells.site_address(row[1])==['beyond','village'],'%s stands on a village site (%s) %s'%[name,row[1],label]): continue
		var key:=str(Bells.floor_spec('beyond','village').sites[row[1]][1]+row[2])
		check(not spots.has(key),'%s and %s do not share a spot %s'%[name,spots.get(key,''),label])
		spots[key]=name

func random_walk(opts: Dictionary) -> void:
	var j:=arrive(opts)
	if not j: return
	for guard in 80:
		var choices: Array = []
		for id in Story.EVENTS:
			if Bells.available(j.data,id) and not id in ['beyond.dawn','beyond.brothers','beyond.lucaafter']: choices.append(id)
		if choices.is_empty(): break
		var id: String=choices[rng.randi()%choices.size()]
		show_page(j.data,id)
		var answers:=offered(j.data,id)
		if answers.is_empty(): break
		if not resolve(j,id,answers[rng.randi()%answers.size()]): break
		if rng.randf()<.15: stage(j.data,'random')
	longest=maxi(longest,j.data.bells.events.size())
	check(j.data.bells.events.has('beyond.vigil'),'a random walk reaches the dawn vigil')
	check(Journey.valid(j.data.duplicate(true)),'random walk validates')
	if j.data.bells.events.has('beyond.vigil'): finish_chapter(j,rng.randi()%7)

func legacy_saves() -> void:
	# A chapter saved before the expansion keeps its path and is not staged again.
	var old:=Journey.new()
	old.data=Fixture.legacy(VARIANTS[0])
	check(F.legacy(old.data.bells.events) and Journey.valid(old.data.duplicate(true)),'shipped Beyond chapter validates as legacy')
	for id in Story.EVENTS: if Story.added(id): check(not Bells.available(old.data,id),'legacy chapter never offers '+id)
	check(Bells.portal(old.data,'beyond.home')=='square','legacy chapter keeps the path home')
	check(Story.echoes(old.data).get('legacy',false),'legacy echoes say so')
	var bad:=old.data.duplicate(true)
	bad.bells.events['beyond.well']=0
	bad.bells.events.erase('beyond.well')
	bad.bells.events['beyond.spindle']=0
	check(not Journey.valid(bad),'a legacy chapter cannot carry a new scene')
	# A legacy chapter half way (loom done, no name) continues on the old path.
	var half:=Journey.new()
	half.data=Fixture.legacy(VARIANTS[1],'beyond.table')
	check(Journey.valid(half.data.duplicate(true)) and Bells.available(half.data,'beyond.name'),'old chapter after the loom continues with the name')
	check(not Bells.available(half.data,'beyond.promise'),'old chapter skips the new promise')
	# Stopped right after the old threshold: the expanded chapter opens.
	var early:=Journey.new()
	early.data=Fixture.legacy(VARIANTS[2],'beyond.threshold')
	check(not F.legacy(early.data.bells.events) and Bells.available(early.data,'beyond.well'),'a save stopped at the threshold enters the expanded chapter')
	check(not Bells.available(early.data,'beyond.table'),'the loom waits for the well in the expanded chapter')
	# Legacy re-entry after an old ending.
	var ended:=Journey.new()
	ended.data=Fixture.legacy(VARIANTS[3])
	check(ended.travel_bells('beyond.home')=='square','legacy walk home')
	for id in ['valley.reunion','valley.lucahome']: ended.resolve_bell(id,0)
	check(ended.resolve_bell('valley.oath',1) and ended.resolve_bell('valley.after',0),'legacy oath')
	check(Homecoming.ending(ended.data)=='' and Homecoming.stops(ended.data).is_empty(),'legacy ending stays the shipped one')
	check(ended.travel_bells('square')=='beyond.home' and Journey.valid(ended.data.duplicate(true)),'legacy re-entry after the oath')
	check(not Bells.available(ended.data,'beyond.dawn'),'legacy re-entry gets no new scenes')
	# Unearned answers never validate.
	var fresh:=arrive(VARIANTS[4])
	if fresh:
		check(Fixture.prefix(fresh.data,'beyond.life',{}),'prefix to the Life bell')
		var cheat:=fresh.data.duplicate(true)
		cheat.bells.events['beyond.life']=2
		check(not Journey.valid(cheat),'Sânziana cannot come home without her mother’s voice')
		check(not fresh.resolve_bell('beyond.life',2),'Journey rejects the unearned Life answer')
		var skip:=fresh.data.duplicate(true)
		skip.bells.events['beyond.table']=0
		skip.bells.events.erase('beyond.well')
		check(not Journey.valid(skip),'the loom cannot be saved before the well in the expanded chapter')

func boards() -> void:
	for id in Puzzles.BOARDS:
		var sim := Puzzles.sim(id)
		check(not sim.commit() and not sim.warning.is_empty(),'an unfinished board gives feedback on '+id)
		sim.reset()
		remember(id+'.board',{'speaker':sim.title,'words':sim.prompt()})
		for key in sim.solution(): sim.choose(key)
		check(sim.finished() and sim.commit(),'board %s solves from its keys'%id)
		sim.reset()
		check(not sim.finished() and sim.warning.is_empty(),'reset clears the board on '+id)
	var wall := Puzzles.sim('beyond.wall',{'bells':{'events':{'court.habits':0}}})
	check(wall.help().contains('Târg'),'the names board remembers the Court signs')
	wall.choose(1)
	wall.choose(2)
	wall.choose(1)
	check(wall.slips[1]==4 and wall.slips[2]==5,'the names board swaps any two lifted slips')
	check(not wall.commit(),'a partial rearrangement cannot commit')
	var pages := Scenes.reaction('beyond.pages',2,{})
	check(not str(pages).contains('Ignat') and not str(pages).contains('Lazăr'),'peaceful retrieval respects the covered names')

func sites() -> void:
	var floor:=Bells.floor_spec('beyond','village')
	for id in Story.EVENTS:
		var at: String=Story.EVENTS[id].at
		check(floor.sites.has(at),'the village floor has %s for %s'%[at,id])
	var points: Array = []
	for id in floor.sites: points.append([id,floor.sites[id][1]])
	for i in points.size():
		for k in range(i+1,points.size()):
			check(points[i][1].distance_to(points[k][1])>=3.0,'sites %s and %s are apart'%[points[i][0],points[k][0]])
	for row in Canon.PROPS:
		check(row[1].y<=.28,'story dressing stays under the knee')
		check(Story.EVENTS.has(row[3]),'dressing follows a beyond event')

func run():
	rng.seed=20261219
	sites()
	boards()
	legacy_saves()
	for opts in VARIANTS:
		for mode in [false,true]:
			var j:=arrive(opts)
			if not j: continue
			stage(j.data,'arrival')
			walk_required(j,mode,VARIANTS.find(opts))
	for i in RANDOM_WALKS: random_walk(VARIANTS[i%VARIANTS.size()])
	check(endings.size()>=5,'all five endings are reached (%s)'%[endings])
	var args:=OS.get_cmdline_user_args()
	var words:=0
	for key in bank: words+=str(bank[key].words).split(' ').size()
	if not args.is_empty():
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(bank.values(),'\t'))
		file.close()
	print('Beyond story: events=%d bank=%d bank_words=%d walks=%d steps=%d longest=%d chapter_outcomes=%d endings=%s checks=%d failures=%d'%[Story.EVENTS.size(),bank.size(),words,walks,steps,longest,outcomes.size(),endings,checks,failures])
	quit(failures)
