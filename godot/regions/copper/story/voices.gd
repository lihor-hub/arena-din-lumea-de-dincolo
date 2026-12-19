extends RefCounted
## Enumerates every reachable spoken variant of the copper chapter for the voice bank.
## The bank is what play meets: every combination of copper decisions, with and without the
## optional scenes, plus every outside state (EXTERNAL) a page reads. Dims: c<key> legacy
## choices, a0 the lake answer, p1 the oak blood pledge, or a court id. -1 means "not done".

const Story = preload('res://regions/copper/story.gd')
const F = preload('res://regions/copper/story/facts.gd')

const DIMS := {'c19':[0,1], 'a0':[-1,0,1], 'p1':[0,1]}
## Court ids read by copper pages and the values a finished court record can hold.
const COURT := {
	'court.watch':[0,1], 'court.belfry':[-1,0,1,2], 'court.ilinca':[-1,0,1],
	'court.verdict':[-1,0,1,2], 'court.testimony':[0,1,2], 'court.costea':[-1,0],
}
static func values(dim: String) -> Array:
	if DIMS.has(dim): return DIMS[dim]
	if COURT.has(dim): return COURT[dim]
	var out: Array = range(Story.EVENTS[dim].get('choices',['']).size())
	out.push_front(-1)
	return out

## Base journey for copper with a finished court record.
static func base() -> Dictionary:
	var events := {'valley.slate':0,'court.register':0,'court.mircea':0,'court.costea':0,'court.watch':0}
	return {'choices':{'9':0,'17':0,'19':1}, 'decisions':{'15':0,'10':0}, 'style':0, 'vow':0, 'answers':[], 'pledges':[1,1], 'oath':10,
		'bells':{'active':true,'tracking':true,'events':events,'region':'copper','floor':'foundry','anchor':'copper.entry'}}

## Events whose words read state from outside the copper decisions, and that state.
const EXTERNAL := {
	'copper.ilinca':['c19','court.watch','court.belfry','court.ilinca'],
	'copper.copies':['court.belfry','court.ilinca','copper.achim'],
	'copper.convoy_guard':['court.verdict','court.testimony'],
	'copper.toll':['court.costea'], 'copper.zmeu':['court.costea'], 'copper.forge':['a0','p1'],
	'copper.serban':['copper.forge'],
	'copper.petru':['a0'], 'copper.petruvoice':['a0'],
}
const DECISIONS := ['copper.convoy_guard','copper.convoy','copper.achim','copper.braces','copper.sluice','copper.guardian','copper.levee_guard','copper.forge','copper.obste']

## Plays forward like the tracker with first offered answers unless `answers` says otherwise.
## Optional scenes are visited when `optional` is true. Calls seen(id, page) for every page met.
static func play(d: Dictionary, answers: Dictionary, optional: bool, seen: Callable, stop := '') -> Dictionary:
	var record: Dictionary = d.bells.events
	for guard in 80:
		var pick := ''
		var extra := ''
		for id in Story.EVENTS:
			if not Story.ready(d,id): continue
			if not Story.EVENTS[id].get('optional',false):
				if pick.is_empty(): pick=id
			elif extra.is_empty(): extra=id
		if optional and not extra.is_empty(): pick=extra
		if pick.is_empty() or pick==stop: break
		var page := Story.page(pick,d)
		seen.call(pick,page)
		for line in page.get('lead_in',[]): seen.call(pick,line)
		var offered: Array = range(Story.EVENTS[pick].get('choices',['']).size())
		if page.has('prompts'): offered=page.prompts.keys()
		var answer: int = answers.get(pick,offered[0])
		if not answer in offered and not Story.EVENTS[pick].get('counterplay_answers',{}).values().has(answer): answer=offered[0]
		record[pick]=answer
		for line in Story.reaction(pick,answer,d): seen.call(pick,line)
		if pick in ['copper.achim','copper.cast'] and Story.ready(d,'copper.cup'):
			seen.call('copper.cup',Story.page('copper.cup',d))
	return record

static func apply(d: Dictionary, combo: Dictionary) -> void:
	for dim in combo:
		var v: int = combo[dim]
		match dim:
			'c19': d.choices['19']=v
			'a0': d.answers=[] if v<0 else [v,0]
			'p1': d.pledges=[1,v]
			_:
				if v>=0: d.bells.events[dim]=v
				else: d.bells.events.erase(dim)

static func combos(dims: Array) -> Array:
	var out: Array = [{}]
	for dim in dims:
		var next: Array = []
		for partial in out:
			for v in values(dim):
				var c: Dictionary = partial.duplicate()
				c[dim]=v
				next.append(c)
		out=next
	return out

## [{key, id, speaker, words}] with one row per distinct line met in play, in EVENTS order.
static func bank() -> Array:
	var found := {}
	var note := func(id: String, page: Dictionary):
		if page.is_empty(): return
		if not found.has(id): found[id]=[]
		for row in found[id]:
			if row[1]==page.words: return
		found[id].append([page.speaker,page.words])
	var decisions: Array = [{}]
	for id in DECISIONS:
		var next: Array = []
		for partial in decisions:
			for v in Story.EVENTS[id].choices.size():
				var c: Dictionary = partial.duplicate()
				c[id]=v
				next.append(c)
		decisions=next
	for combo in decisions:
		for optional in [false,true]:
			var d := base()
			d.answers=[1,0]
			play(d,combo,optional,note)
			if not optional and Story.ready(d,'copper.tudora'):
				note.call('copper.tudora',Story.page('copper.tudora',d))
	for id in EXTERNAL:
		for combo in combos(EXTERNAL[id]):
			var d := base()
			d.answers=[1,0]
			var answers := {}
			for dim in combo.keys():
				if dim.begins_with('copper.'):
					if id!='copper.serban':
						if combo[dim]>=0: answers[dim]=combo[dim]
						combo.erase(dim)
			apply(d,combo)
			play(d,answers,true,func(_i,_p): pass,id)
			if Story.ready(d,id): note.call(id,Story.page(id,d))
	var rows: Array = []
	for id in Story.EVENTS:
		var index := 0
		for row in found.get(id,[]):
			index+=1
			rows.append({'key':'%s#%d'%[id,index],'id':id,'speaker':row[0],'words':row[1]})
	return rows
