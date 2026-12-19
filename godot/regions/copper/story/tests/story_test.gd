extends SceneTree
## Copper story graph without the campaign: every answer combination and many random walks
## reach copper.trail without dead ends; every page fits the dialogue box; the voice bank holds
## every line met in play; shipped IDs and older records keep their meaning; the tally board solves.
##   godot --headless -s regions/copper/story/tests/story_test.gd [-- bank.json]

const Story = preload('res://regions/copper/story.gd')
const F = preload('res://regions/copper/story/facts.gd')
const Voices = preload('res://regions/copper/story/voices.gd')
const Canon = preload('res://regions/copper/story/canon.gd')
const Tally = preload('res://regions/copper/story/tally.gd')
const Tracks = preload('res://regions/copper/story/tracks.gd')
const Cast = preload('res://regions/copper/story/cast.gd')
const World = preload('res://regions/copper/world.gd')
const Catalog = preload('res://regions/catalog.gd')
const Title = preload('res://fonts/LiberationSerif-Bold.ttf')
const DECISIONS := Voices.DECISIONS
const OPTIONAL := ['copper.lucanote','copper.cup','copper.zmeu','copper.tudora','copper.brothers','copper.petru','copper.petruvoice']
const SHIPPED_NEEDS := {
	'copper.names':['court.watch'], 'copper.petru':['copper.names'], 'copper.petruvoice':['copper.petru'],
	'copper.toll':['copper.names'], 'copper.forge':['copper.names'], 'copper.trail':['copper.toll','copper.forge'],
}

var failures := 0
var checks := 0
var lines := {}
var met := {}
var endings := {}
var walks := 0
var steps_total := 0
var longest := 0

func _initialize() -> void:
	var bank: Array = Voices.bank()
	for row in bank: lines[row.words]=row.key
	structure()
	texts(bank)
	legacy()
	board()
	exhaustive()
	var rng := RandomNumberGenerator.new()
	rng.seed=1907
	for i in 4000: walk(rng)
	for words in met: check(lines.has(words),'bank holds line met in play: '+words.left(60))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(bank,'\t'))
		file.close()
	print('Copper story: events=%d bank=%d met=%d walks=%d steps=%d longest=%d endings=%d checks=%d failures=%d'%[
		Story.EVENTS.size(),bank.size(),met.size(),walks,steps_total,longest,endings.size(),checks,failures])
	print('Endings: ',endings.keys())
	quit(failures)

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<40: push_error('FAIL '+label)
	return ok

func structure() -> void:
	var sites: Dictionary = World.FLOORS.foundry.sites
	for id in SHIPPED_NEEDS:
		check(Story.EVENTS[id].needs==SHIPPED_NEEDS[id],'shipped needs kept for '+id)
	var optional_seen := false
	for id in Story.EVENTS:
		if Story.EVENTS[id].get('optional',false): optional_seen=true
		else: check(not optional_seen,'required %s comes before every optional scene'%id)
	check(Story.EVENTS['copper.forge'].choices.size()==2 and Story.EVENTS['copper.forge'].kind=='encounter','forge keeps two answers and its kind')
	check(Story.EVENTS['copper.petru'].get('optional',false) and Story.EVENTS['copper.petruvoice'].get('optional',false),'Petru stays optional')
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		check(id.begins_with('copper.'),'prefix '+id)
		check(sites.has(step.at),'%s stands at a world site (%s)'%[id,step.at])
		check(step.kind in ['person','inspect','encounter'],'kind '+id)
		check(not step.has('choices') or step.choices.size() in [2,3],'two or three answers '+id)
		for other in step.get('needs',[])+step.get('after',[])+step.get('route',{}).keys():
			check(Story.EVENTS.has(other) or other.begins_with('court.'),'%s depends on a known event %s'%[id,other])
		for answer in step.get('combat',{}): check(answer<step.choices.size(),'combat answer in range '+id)
		for answer in step.get('counterplay_answers',{}).values(): check(answer<step.choices.size(),'counterplay in range '+id)
		for answer in step.get('prompts',{}): check(answer<step.choices.size(),'prompt in range '+id)
		if step.has('combat'):
			var free := false
			for answer in step.get('prompts',{}):
				if not step.combat.has(answer): free=true
			check(free,'%s offers an answer without fighting'%id)
	for name in Canon.CAST: check(sites.has(Canon.CAST[name][1].get_slice(',',0).strip_edges()),'canon cast site '+name)
	for row in Canon.PROPS: check(Story.EVENTS.has(row[3]) and row[1].y<.28,'prop row is low and story-bound')

func texts(bank: Array) -> void:
	for row in bank:
		var words: String = row.words
		var size: int = 20 if words.length()>220 else 22
		var box := Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size)
		check(box.y<=131.0,'%s fits the dialogue box (%d px, %d chars)'%[row.key,box.y,words.length()])
		check(not words.contains('  ') and not words.contains('"'),'clean spacing and quotes '+row.key)
		check(words.right(1) in ['.','?','!','”'],'ends a sentence '+row.key)
		for wrong in ['ş','ţ','Ş','Ţ']: check(not words.contains(wrong),'comma-below diacritics '+row.key)
		check(not row.speaker.is_empty(),'speaker '+row.key)
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		for label in step.get('choices',[])+step.get('prompts',{}).values():
			check(Title.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=450,'answer label fits: '+label)
	var seen := {}
	for row in bank: seen[row.id]=true
	for id in Story.EVENTS: check(seen.has(id),'bank covers '+id)

func journey(extra := {}) -> Dictionary:
	var d: Dictionary = Voices.base()
	d.answers=[1,0]
	d.bells.events.merge(extra,true)
	return d

func legacy() -> void:
	# A finished shipped chapter: new scenes stay out of its past, the road to the ridge stays open.
	var done := journey({'copper.names':0,'copper.toll':0,'copper.forge':1,'copper.trail':0})
	for id in Story.EVENTS:
		if Story.added(id): check(not Story.ready(done,id),'finished legacy record does not stage '+id)
	check(Story.ready(done,'copper.petru'),'legacy record can still read Petru’s note')
	check(Story.valid(done) and Story.echoes(done).is_empty(),'finished legacy record validates and claims no new facts')
	# A record from the middle of the shipped chapter continues with the new scenes.
	var middle := journey({'copper.names':0,'copper.toll':0,'copper.forge':0})
	check(Story.ready(middle,'copper.ilinca') and not Story.ready(middle,'copper.trail'),'interrupted legacy record continues the new chapter')
	check(run(middle,{},{},null).get('copper.trail',-1)==0,'interrupted legacy record reaches the ridge')
	var former := journey({'copper.convoy':0,'copper.sluice':0})
	check(F.plate_melted(former.bells.events),'reinforced legacy sluice still consumed the plate')
	former.bells.events['copper.braces']=0
	check(F.plate_whole(former.bells.events),'recovered fastenings can reinforce the sluice without consuming the plate')
	var early_forge := journey({'copper.forge':1})
	run(early_forge,{}, {},null,'copper.guardian')
	check(not Story.ready(early_forge,'copper.assembly'),'a legacy forge result does not skip the guardian on the expanded route')
	# Fresh arrival: only the first scenes, no gate-skipping.
	var fresh := journey({})
	check(Story.ready(fresh,'copper.names') and not Story.ready(fresh,'copper.toll'),'arrival starts at the miners’ sheets')
	var no_court := journey({})
	no_court.bells.events.erase('court.watch')
	check(not Story.ready(no_court,'copper.names'),'copper waits for the court ending')
	# Earned answers are rejected in saves that did not earn them.
	var cheat := journey({})
	run(cheat,{'copper.achim':0},{},null,'copper.achim')
	cheat.bells.events['copper.achim']=2
	check(not Story.valid(cheat),'cup answer needs the cup')
	var tongue := journey({})
	run(tongue,{'copper.convoy':1},{},null,'copper.obste')
	check(Story.ready(tongue,'copper.obste') and not Story.page('copper.obste',tongue).prompts.has(2),'no watch tongue without the Zmeu’s terms')
	tongue.bells.events['copper.obste']=2
	check(not Story.valid(tongue),'unearned watch tongue is rejected')

func board() -> void:
	var t := Tally.new()
	check(not t.choose(1) and not t.warning.is_empty(),'wrong side explains itself')
	check(t.choose(0) and t.sliding(),'faces turn towards each other')
	t.choose(2)
	check(t.sliding() and t.warning.contains('Împinge'),'early squeeze points the right way')
	for i in 6: t.choose(1)
	t.choose(2)
	check(t.sliding() and t.warning.contains('Trage'),'overshoot points back')
	t.choose(0)
	t.choose(0)
	check(t.choose(2) and t.phase==2,'aligned halves close')
	check(not t.choose(0) and t.warning.contains('inelarul'),'wrong hand recalls the palm in the plate')
	check(t.choose(2) and t.finished() and t.prompt().contains('ACHIM'),'joined tally reads ACHIM')
	t.reset()
	check(t.phase==0 and t.offset==Tally.START,'reset restarts the board')
	solves(Tally.new(),'tally')
	solves(Tracks.new(),'tracks')
	for record in [{'copper.convoy':1,'copper.sluice':1,'copper.obste':0,'copper.achim':0},{'copper.convoy':1,'copper.sluice':1,'copper.obste':0,'copper.achim':1},
			{'copper.convoy':1,'copper.sluice':1,'copper.obste':1},{'copper.convoy':0,'copper.sluice':1,'copper.obste':2,'copper.forge':1},
			{'copper.convoy':0,'copper.sluice':1,'copper.obste':2,'copper.forge':0,'copper.guardian':1}]:
		var c := Cast.new(record)
		check(c.fate==F.plate_fate(record) and not c.title.is_empty(),'cast follows the assembly '+str(record))
		check(not c.commit() and c.phase==0 and not c.warning.is_empty(),'cold work stops before committing')
		for operation in c.work:
			while c.heat<operation[1]: c.choose(0)
			while c.heat>operation[1]: c.choose(1)
			if c.support!=operation[2]:
				check(not c.commit() and not c.warning.is_empty(),'unsupported work stops before committing')
			while c.support!=operation[2]: c.choose(2)
			check(not c.commit(),'work advances before the final confirmation')
		check(c.finished() and c.commit(),'casting only completes after the two operations')
		c.reset()
		check(c.phase==0 and c.heat==2 and c.support==0,'casting reset clears both adjustments and progress')

## Every step refuses each wrong option with a reason and a hint, and the solution finishes.
func solves(sim: RefCounted, label: String) -> void:
	var keys: Array = sim.solution()
	var plain: Font = ThemeDB.fallback_font
	for step in sim.steps:
		for option in step[1]: check(plain.get_string_size('1 · '+option,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=346,'%s option fits its button: %s'%[label,option])
		check(Title.get_multiline_string_size(step[0],HORIZONTAL_ALIGNMENT_LEFT,1098,23).y<=96,'%s prompt fits: %s'%[label,step[0].left(40)])
		for line in [step[3],step[4]]: check(plain.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,1168,17).y<=40,'%s notice fits: %s'%[label,line.left(40)])
	check(Title.get_multiline_string_size(sim.ending,HORIZONTAL_ALIGNMENT_LEFT,1098,23).y<=96,label+' ending fits')
	check(plain.get_string_size(sim.action,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=500,label+' action fits')
	for i in sim.steps.size():
		var correct: int = sim.steps[i][2]
		for wrong in 3:
			if wrong==correct or correct<0: continue
			var probe: RefCounted = sim
			probe.reset()
			for k in keys.slice(0,_prefix(sim,i)): probe.choose(k)
			check(probe.phase==i and not probe.choose(wrong) and not probe.warning.is_empty(),'%s step %d refuses option %d with a reason'%[label,i,wrong])
		check(not sim.steps[i][4].is_empty(),'%s step %d has a hint'%[label,i])
	sim.reset()
	for k in keys: sim.choose(k)
	check(sim.finished() and not sim.prompt().is_empty() and not sim.action.is_empty(),label+' solves')
	sim.reset()

## Number of solution keys that bring the board to step i.
func _prefix(sim: RefCounted, step: int) -> int:
	var keys: Array = sim.solution()
	sim.reset()
	var used := 0
	while sim.phase<step and used<keys.size():
		sim.choose(keys[used])
		used+=1
	sim.reset()
	return used

## Plays forward like the tracker: required events in order, optional ones when asked.
## answers: id -> preferred answer (falls back to the first offered prompt). Returns the record.
func run(d: Dictionary, answers: Dictionary, optional: Dictionary, rng, stop := '') -> Dictionary:
	var record: Dictionary = d.bells.events
	for guard in 80:
		var open: Array = []
		var extra: Array = []
		for id in Story.EVENTS:
			if not Story.ready(d,id): continue
			if Story.EVENTS[id].get('optional',false): extra.append(id)
			else: open.append(id)
		var pick := ''
		for id in extra:
			if first_at(d,Story.EVENTS[id].at)!=id: continue
			if optional.get(id,false) or (rng!=null and rng.randf()<.3): pick=id
		if pick.is_empty() and not open.is_empty(): pick=open[0] if rng==null else open[rng.randi()%open.size()]
		if pick.is_empty(): break
		if pick==stop: return record
		check(first_at(d,Story.EVENTS[pick].at)==pick,'E at %s opens %s, not %s'%[Story.EVENTS[pick].at,pick,first_at(d,Story.EVENTS[pick].at)])
		var page := Story.page(pick,d)
		if not check(not page.is_empty() and not page.get('words','').is_empty(),'page for '+pick): break
		met[page.words]=true
		for line in page.get('lead_in',[]): met[line.words]=true
		var offered: Array = range(Story.EVENTS[pick].get('choices',['']).size())
		if page.has('prompts'): offered=page.prompts.keys()
		elif Story.EVENTS[pick].has('prompts') and not Story.EVENTS[pick].has('combat'): offered=Story.EVENTS[pick].prompts.keys()
		var answer: int = answers.get(pick,offered[0] if rng==null else offered[rng.randi()%offered.size()])
		if Story.EVENTS[pick].has('counterplay_answers') and rng!=null and rng.randf()<.4: answer=Story.EVENTS[pick].counterplay_answers.values()[0]
		if not answer in offered and not Story.EVENTS[pick].get('counterplay_answers',{}).values().has(answer): answer=offered[0]
		record[pick]=answer
		for line in Story.reaction(pick,answer,d): met[line.words]=true
		steps_total+=1
		check(Story.valid(d),'record stays valid after '+pick)
		check(Catalog.meets(record,Story.EVENTS[pick].get('needs',[])),'needs met for '+pick)
	return record

## What E opens at a site: the first available event there, in EVENTS order (Catalog.at_site).
func first_at(d: Dictionary, site: String) -> String:
	for id in Story.EVENTS:
		if Story.EVENTS[id].at==site and Story.ready(d,id): return id
	return ''

func walk(rng) -> void:
	var d := journey({})
	d.choices['19']=rng.randi()%2
	d.answers=[[],[0,0],[1,0]][rng.randi()%3]
	if rng.randf()<.5: d.bells.events.erase('court.costea')
	d.bells.events['court.watch']=rng.randi()%2
	for id in ['court.verdict','court.belfry','court.ilinca','court.testimony']:
		var v: int = Voices.values(id)[rng.randi()%Voices.values(id).size()]
		if v>=0: d.bells.events[id]=v
	var record := run(d,{},{},rng)
	finish(d,record)

func exhaustive() -> void:
	var combos: Array = [{}]
	for id in DECISIONS:
		var next: Array = []
		for partial in combos:
			for v in Story.EVENTS[id].choices.size():
				var c: Dictionary = partial.duplicate()
				c[id]=v
				next.append(c)
		combos=next
	for combo in combos:
		for extras in [false,true]:
			var d := journey({})
			var optional := {}
			if extras:
				for id in OPTIONAL: optional[id]=true
			var record := run(d,combo,optional,null)
			finish(d,record)
			# Earned answers fall back to an offered one; the chosen ending must still be real.
			if record.get('copper.obste',-1)==2: check(F.tongue_possible(record),'watch tongue earned')

func finish(d: Dictionary, record: Dictionary) -> void:
	walks+=1
	longest=maxi(longest,record.size())
	if not check(record.has('copper.trail'),'walk reaches the ridge: '+str(record.keys())): return
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		if step.get('optional',false) or record.has(id): continue
		if id=='copper.maica' and not Story.ready(d,id): continue
		check(not Story.allows(record,id) and (step.has('route') or step.has('when')),'required %s skipped only by its branch'%id)
	var facts := Story.echoes(d)
	check(not facts.is_empty() and facts.plate in ['bell','melted','tongue','sluice'],'echoes name the plate’s fate')
	endings['%s/%s/%s'%[facts.plate,facts.maica,facts.toll_men]]=true
