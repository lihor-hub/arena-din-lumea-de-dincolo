extends SceneTree
## Court story regression. Run from the project root:
##   godot --headless -s regions/court/story/tests/story_test.gd [-- <bank.json>]
## Walks every combination of chapter answers through the event rules, checks that each
## route ends at court.watch without dead ends, that every page fits the dialogue box,
## that the voice bank covers every line met in play, and that earlier saves still load.

const Story = preload('res://regions/court/story.gd')
const Voices = preload('res://regions/court/story/voices.gd')
const Canon = preload('res://regions/court/story/canon.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const Title = preload('res://fonts/LiberationSerif-Bold.ttf')

const SHIPPED := {
	'court.mircea':[['valley.slate'],1], 'court.costea':[['valley.slate'],1],
	'court.register':[['court.mircea','court.costea'],1], 'court.watch':[['court.register'],2],
}
const CHOICES := ['court.stroe','court.postern','court.nae','court.passage','court.vochita','court.bargain','court.ilinca',
	'court.belfry','court.pen','court.testimony','court.rebuttal','court.verdict','court.ledger_guard','court.watch']

var failures := 0
var lines := {}
var endings := {}
var steps_total := 0
var combos_seen := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures+=1
		if failures<=40: push_error('FAIL '+label)
	return ok

func run() -> void:
	var started:=Time.get_ticks_msec()
	contract()
	var bank:=Voices.bank()
	for row in bank: lines[row.words]=row.key
	text_quality(bank)
	routes()
	wander(4000)
	saves()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(bank,'\t'))
		file.close()
	var required:=0
	for id in Story.EVENTS: required+=int(not Story.EVENTS[id].get('optional',false))
	print('Court story: events=%d required=%d voiced_lines=%d route_combos=%d steps=%d endings=%d failures=%d ms=%d'%[
		Story.EVENTS.size(),required,bank.size(),combos_seen,steps_total,endings.size(),failures,Time.get_ticks_msec()-started])
	quit(failures)

func contract() -> void:
	for id in SHIPPED:
		var step: Dictionary = Story.EVENTS[id]
		check(step.needs==SHIPPED[id][0] and Bells.choices(step)==SHIPPED[id][1],'shipped rules kept for '+id)
	check(Story.EVENTS['court.watch'].choices==['Copiază numele la vedere','Încredințează copiile familiilor'],'court.watch answers keep their meaning')
	check(Story.EVENTS['court.watch'].at=='court.watch' and Story.EVENTS['court.register'].at=='court.register','shipped sites kept')
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		check(id.begins_with('court.') and step.at.begins_with('court.'),'court prefix '+id)
		check(Canon.SITES.has(step.at),'site staged in canon '+step.at)
		check(step.kind in ['person','inspect','encounter'],'kind '+id)
		check(not step.has('choices') or step.choices.size() in [2,3],'two or three answers '+id)
		for other in step.get('needs',[])+step.get('after',[])+step.get('route',{}).keys():
			check(Story.EVENTS.has(other) or other=='valley.slate','known prerequisite %s for %s'%[other,id])
		if step.has('resolve'):
			for outcome in step.resolve: check(step.resolve[outcome]<step.choices.size(),'resolve answer in range '+id)
		var page:=Story.page(id,{'choices':{},'decisions':{},'style':0,'bells':{'events':{}}})
		check(not page.get('speaker','').is_empty() and not page.get('words','').is_empty(),'page for '+id)
		if step.kind=='person': check(Canon.CAST.has(page.speaker),'speaker is cast '+page.speaker)
		var width: float=(911.0-10.0*(Bells.choices(step)-1))/Bells.choices(step)
		for i in step.get('choices',[]).size():
			var label: String=str(i+1)+'   '+step.choices[i]
			check(Title.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=width-20,'answer fits its button: '+label)
	var cast_sites:=0
	for site in Canon.SITES: cast_sites+=int(site.begins_with('court.'))
	check(cast_sites==Canon.SITES.size(),'canon sites are court ids')

func text_quality(bank: Array) -> void:
	for row in bank:
		var words: String = row.words
		var size: int = 20 if words.length()>220 else 22
		var box:=Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size)
		check(box.y<=131.0,'%s fits the dialogue box (%d px, %d chars)'%[row.key,box.y,words.length()])
		check(not words.contains('  ') and not words.contains('"') and not words.contains(' ,') and not words.contains(' .'),'clean spacing and quotes '+row.key)
		check(words.right(1) in ['.','?','!','”'],'ends a sentence '+row.key)
		for wrong in ['ş','ţ','Ş','Ţ']: check(not words.contains(wrong),'comma-below diacritics '+row.key)
	var joined:=''
	for row in bank: joined+=row.words
	for letter in ['ă','â','î','ș','ț']: check(joined.contains(letter),'Romanian letter '+letter)

func fresh_data(profile: int) -> Dictionary:
	var d:={'choices':{'9':profile%2,'17':(profile/2)%2,'19':(profile/4)%2},'decisions':{'10':(profile/8)%2,'15':(profile/16)%2},
		'style':(profile/32)%3,'vow':(profile%3)-1,'bells':{'active':true,'events':{'valley.slate':0}}}
	# Side arcs 1 (Ionuț) and 6 (the spring) may be missing from older saves; Court quotes them when present.
	for pair in [['1',(profile/3)%3-1],['6',(profile/9)%3-1]]:
		if pair[1]>=0: d.decisions[pair[0]]=pair[1]
	if profile%7==0: d.decisions.erase('15')
	return d

func available(d: Dictionary, id: String) -> bool:
	return Story.ready(d,id)

## Follows the tracker: the first available required event in EVENTS order, with the given answers.
func routes() -> void:
	walk_plans(0,{},func(answers: Dictionary):
		combos_seen+=1
		play(fresh_data(combos_seen%96),answers,combos_seen%2==0,null))

func walk_plans(index: int, plan: Dictionary, visit: Callable) -> void:
	if index==CHOICES.size():
		visit.call(plan.duplicate())
		return
	var id: String = CHOICES[index]
	if not Story.allows(plan,id) and Story.EVENTS[id].has('route'):
		plan.erase(id)
		walk_plans(index+1,plan,visit)
		return
	for answer in Story.EVENTS[id].choices.size():
		plan[id]=answer
		walk_plans(index+1,plan,visit)

func play(d: Dictionary, answers: Dictionary, optional: bool, rng) -> void:
	var record: Dictionary = d.bells.events
	for guard in 80:
		var open:=[]
		var extra:=[]
		for id in Story.EVENTS:
			if not available(d,id): continue
			if Story.EVENTS[id].get('optional',false): extra.append(id)
			else: open.append(id)
		if open.is_empty() and (not optional or extra.is_empty()): break
		var id: String
		if optional and not extra.is_empty() and (rng==null or rng.randf()<.5): id=extra[0] if rng==null else extra[rng.randi()%extra.size()]
		elif open.is_empty(): id=extra[0]
		else: id=open[0] if rng==null else open[rng.randi()%open.size()]
		var page:=Story.page(id,d)
		check(lines.has(page.words),'voice bank holds %s as met in play: %s'%[id,page.words.left(70)])
		var answer: int = answers.get(id,0) if rng==null or not Story.EVENTS[id].has('choices') else rng.randi()%Story.EVENTS[id].choices.size()
		if rng!=null and answers.has(id): answer=answers[id]
		record[id]=answer
		steps_total+=1
	if not check(record.has('court.watch'),'route reaches court.watch: '+str(answers)): return
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		if step.get('optional',false): continue
		var skipped:=step.has('route') and not Story.allows(record,id)
		check(record.has(id)!=skipped,'required step done exactly when its route was taken: '+id)
	var facts:=Story.echoes(d)
	check(facts.pen in ['mircea','stroe','none'] and facts.ilinca in ['breaks','apart','father'] and facts.stroe in ['lots','gate','assembly'],'echoes defined')
	var key:='%s/%s/%s'%[facts.pen,facts.ilinca,facts.copies_public]
	endings[key]=endings.get(key,0)+1

## Random order, random answers, optional scenes taken at random.
func wander(runs: int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=1789
	for i in runs:
		var answers:={}
		if rng.randf()<.5: answers['court.nae']=1
		play(fresh_data(rng.randi()%96),answers,rng.randf()<.7,rng)

func saves() -> void:
	var base:=Journey.new()
	var d: Dictionary = base.data
	d.eve=Journey.Midsummer.STEPS.size()
	d.q=Journey.Tale.STEPS.size()
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold+=25
	d.choices={'9':0,'17':0,'19':0}
	d.decisions={'15':0}
	d.vow=0
	d.bells={'active':true,'tracking':true,'region':'court','floor':'market','anchor':'court.entry',
		'events':{'valley.wreath':0,'valley.toader':0,'valley.loom':0,'valley.luca':0,'valley.slate':0,
		'court.mircea':0,'court.costea':0,'court.register':0,'court.watch':1}}
	check(Journey.valid(d.duplicate(true)),'foundation save with the old four court events still validates')
	var full: Dictionary = d.duplicate(true)
	var record: Dictionary = full.bells.events
	record.erase('court.watch')
	play(full,{'court.nae':1,'court.belfry':2,'court.verdict':2},true,null)
	for id in record:
		full.gold+=Bells.REGIONS.court.encounter.reward_for(id,Bells.event(id),record[id])
	check(Journey.valid(full),'complete court record validates in the shared catalog')
	var wrong_route:=full.duplicate(true)
	wrong_route.bells.events['court.nae']=0
	check(not Journey.valid(wrong_route),'new passage answer cannot be attached to a non-stealth route')
	var integrated:=Bells.available({'bells':{'active':true,'events':{'valley.slate':0}}},'court.mircea')==false
	print('Shared catalog reads court pacing: %s'%integrated)
