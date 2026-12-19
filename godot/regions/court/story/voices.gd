extends RefCounted
## Enumerates every reachable spoken variant of the court chapter for the voice bank.
## DEPS lists the state each page reads. Keys: c<key> legacy choices, d<key> decisions,
## style, or a court event id. An event dimension uses -1 for "not done yet".
## d1 and d6 also use -1: older saves and skipped side arcs never recorded them.

const Story = preload('res://regions/court/story.gd')

const DIMS := {
	'c9':[0,1], 'c17':[0,1], 'c19':[0,1], 'd1':[-1,0,1], 'd6':[-1,0,1], 'd10':[0,1], 'd15':[-1,0,1], 'style':[0,1,2],
}
const DEPS := {
	'court.guard':['c19','c17','d15'],
	'court.crier':['c9'],
	'court.pie':[],
	'court.mircea':['c9','d10','court.costea'],
	'court.costea':['d15','court.mircea'],
	'court.register':[],
	'court.stroe':['c17'],
	'court.postern':[],
	'court.font':['court.pie'],
	'court.cradle':[],
	'court.infirmary':['court.stroe','d6'],
	'court.habits':[],
	'court.vochita':[],
	'court.nae':['court.pie'],
	'court.passage':['style'],
	'court.mother':['court.nae','court.passage','d15'],
	'court.bargain':['court.passage'],
	'court.ilinca':['c19','d10'],
	'court.painting':[],
	'court.cantor':['court.vochita'],
	'court.belfry':['court.stroe','style'],
	'court.pen':['court.belfry'],
	'court.hearing':['court.pen','court.belfry','court.postern'],
	'court.testimony':['court.vochita','court.belfry','court.ilinca'],
	'court.rebuttal':[],
	'court.verdict':['court.testimony','court.bargain','court.ilinca','court.rebuttal'],
	'court.ledger_guard':['court.verdict'],
	'court.watch':['court.verdict','court.belfry','court.ilinca','c17','court.rebuttal','court.testimony','court.pen'],
	'court.godchild':['court.vochita','court.pie'],
	'court.aftermath':['court.verdict','court.testimony','court.rebuttal','court.pen','court.belfry'],
	'court.farewell':['court.bargain','d15','d1'],
	'court.parastas':['court.pen','court.belfry','court.watch'],
}

static func values(dim: String, target: String) -> Array:
	if DIMS.has(dim): return DIMS[dim]
	var step: Dictionary = Story.EVENTS[dim]
	var out: Array = range(step.get('choices',['']).size())
	# A dependency that is not a prerequisite of the target may still be undone.
	if not prerequisite(dim,target): out.push_front(-1)
	return out

static func prerequisite(dim: String, target: String) -> bool:
	var step: Dictionary = Story.EVENTS.get(target,{})
	for other in step.get('needs',[])+step.get('after',[]):
		if other==dim or (Story.EVENTS.has(other) and prerequisite(dim,other)): return true
	return false

## A journey-shaped fixture for one combination, or {} when the combination cannot happen.
static func fixture(target: String, combo: Dictionary) -> Dictionary:
	var d:={'choices':{}, 'decisions':{}, 'style':0, 'vow':0, 'bells':{'active':true,'events':{'valley.slate':0}}}
	var record: Dictionary = d.bells.events
	for dim in combo:
		var v: int = combo[dim]
		if dim=='style': d.style=v
		elif dim.begins_with('c') and not dim.begins_with('court.'): d.choices[dim.substr(1)]=v
		elif dim.begins_with('d'):
			if v>=0: d.decisions[dim.substr(1)]=v
		elif v>=0: record[dim]=v
	for id in record.keys():
		var route: Dictionary = Story.EVENTS.get(id,{}).get('route',{})
		for other in route:
			if not record.has(other): record[other]=route[other][0]
	for id in record.keys(): fill(record,id)
	fill(record,target)
	for id in record.keys()+[target]: settle(record,id)
	record.erase(target)
	for id in record:
		if id.begins_with('court.') and not Story.allows(record,id): return {}
	for dim in combo:
		if Story.EVENTS.has(dim) and combo[dim]<0 and record.has(dim): return {}
	return d

static func fill(record: Dictionary, id: String) -> void:
	if not Story.EVENTS.has(id): return
	var step: Dictionary = Story.EVENTS[id]
	var route: Dictionary = step.get('route',{})
	for other in step.get('needs',[])+step.get('after',[]):
		if record.has(other) or not other.begins_with('court.'): continue
		record[other]=route.get(other,[0])[0]
		fill(record,other)

## Completes an unmet 'either' with its first done-event entry, the way a player would reach it.
static func settle(record: Dictionary, id: String) -> void:
	var step: Dictionary = Story.EVENTS.get(id,{})
	if not step.has('either') or Story.allows(record,id): return
	for entry in step.either:
		if entry is String and not record.has(entry):
			record[entry]=0
			var route: Dictionary = Story.EVENTS[entry].get('route',{})
			for other in route:
				if not record.has(other): record[other]=route[other][0]
			fill(record,entry)
			return

static func combos(dims: Array, target: String) -> Array:
	var out: Array = [{}]
	for dim in dims:
		var next: Array = []
		for partial in out:
			for v in values(dim,target):
				var c: Dictionary = partial.duplicate()
				c[dim]=v
				next.append(c)
		out=next
	return out

## [{key, id, speaker, words}] with one row per distinct line, in EVENTS order.
static func bank() -> Array:
	var rows: Array = []
	for id in Story.EVENTS:
		var seen: Array = []
		for combo in combos(DEPS[id],id):
			var d:=fixture(id,combo)
			if d.is_empty(): continue
			var p:=Story.page(id,d)
			if p.words in seen: continue
			seen.append(p.words)
			rows.append({'key':'%s#%d'%[id,seen.size()],'id':id,'speaker':p.speaker,'words':p.words})
	return rows
