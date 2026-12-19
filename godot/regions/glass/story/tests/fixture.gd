extends RefCounted
## Saves that have just reached the Glass Mountains, built by resolving the court and copper
## chapters through Catalog availability (no hand-written records). Tests only.

const Journey = preload('res://journey.gd')
const Court = preload('res://regions/court/story.gd')
const Copper = preload('res://regions/copper/story.gd')
const Glass = preload('res://regions/glass/story.gd')
const Bells = Journey.Bells

const COURT_ANSWERS := {'court.stroe':1,'court.postern':1,'court.nae':1,'court.passage':0,'court.vochita':1,'court.bargain':0,'court.ilinca':0,
	'court.belfry':1,'court.pen':0,'court.testimony':1,'court.rebuttal':2,'court.verdict':2,'court.ledger_guard':1,'court.watch':0}
## Copper answer sets by plate fate. Earned answers fall back to the first allowed one.
const COPPER := {
	'sluice': {'copper.convoy_guard':2,'copper.convoy':0,'copper.achim':0,'copper.braces':1,'copper.sluice':0,'copper.guardian':2,'copper.forge':0},
	'bell': {'copper.convoy_guard':2,'copper.convoy':1,'copper.achim':1,'copper.sluice':1,'copper.guardian':2,'copper.levee_guard':2,'copper.forge':1,'copper.obste':0},
	'tongue': {'copper.convoy_guard':2,'copper.convoy':0,'copper.achim':2,'copper.sluice':1,'copper.guardian':2,'copper.levee_guard':2,'copper.forge':1,'copper.obste':2},
	'melted': {'copper.convoy_guard':2,'copper.convoy':0,'copper.achim':1,'copper.braces':0,'copper.sluice':0,'copper.guardian':2,'copper.forge':0,'copper.obste':1},
}

## opts: style, sealed, bronze (-1/0/1), married, fate ('sluice','bell','tongue','melted','legacy'),
## petru (bool), forest (bool), court (Dictionary overrides).
static func save(opts: Dictionary = {}) -> Dictionary:
	var style: int = opts.get('style',0)
	var sealed: bool = opts.get('sealed',false)
	var d:=Journey.new().data.duplicate(true)
	d.eve=Journey.Midsummer.STEPS.size()
	d.q=Journey.Tale.STEPS.size()
	d.style=style
	d.vow=style-1
	d.bronze=opts.get('bronze',0 if sealed else -1)
	if d.bronze!=-1: d.mountain=Journey.Mountain.STEPS.size()
	d.choices={'9':int(sealed),'17':int(sealed),'19':0 if opts.get('married',true) else 1}
	d.decisions={'15':int(sealed),'10':int(style==2)}
	if opts.get('forest',false) or opts.get('petru',false):
		d.forest=Journey.ForestTale.STEPS.size()
		for page in Journey.ForestTale.STEPS:
			if page.has('choices') and not page.has('correct'): d.answers.append(1 if d.answers.is_empty() else 0)
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold+=25
	d.bells.active=true
	d.bells.tracking=true
	var record: Dictionary=d.bells.events
	var court: Dictionary = COURT_ANSWERS.duplicate()
	court.merge(opts.get('court',{}),true)
	for guard in 90:
		var next:=''
		for id in Bells.events('valley').keys()+Court.EVENTS.keys():
			if id.begins_with('valley.') and not Bells.Opening.EVENTS.has(id): continue
			if Bells.available(d,id) and not Bells.event(id).get('optional',false):
				next=id
				break
		if next.is_empty() or record.has('court.watch'): break
		record[next]=court.get(next,0)
		d.gold+=Bells.reward(next,record[next])
	var fate: String = opts.get('fate','sluice')
	if fate=='legacy':
		for id in ['copper.names','copper.toll','copper.forge','copper.trail']: record[id]=0
		if opts.get('petru',false): record['copper.petru']=0
	else:
		var answers: Dictionary = COPPER[fate]
		for guard in 80:
			if record.has('copper.trail'): break
			var next:='copper.petru' if opts.get('petru',false) and Bells.available(d,'copper.petru') else ''
			if fate=='tongue':
				for witness in ['copper.cup','copper.zmeu']:
					if Bells.available(d,witness):
						next=witness
						break
			for id in Copper.EVENTS:
				if not next.is_empty(): break
				var optional: bool = Copper.EVENTS[id].get('optional',false)
				if optional and not (id=='copper.petru' and opts.get('petru',false)): continue
				if Bells.available(d,id):
					next=id
					break
			if next.is_empty(): break
			var value: int = answers.get(next,0)
			if not Copper.allows_answer(record,next,value):
				for i in Bells.choices(Bells.event(next)):
					if Copper.allows_answer(record,next,i):
						value=i
						break
			record[next]=value
			d.gold+=Bells.reward(next,value)
	d.bells.region='copper'
	d.bells.floor='foundry'
	d.bells.anchor='copper.glass'
	return d

## Resolves the required Glass events that must come before `id`, in chapter order, so a
## peer test can open one event on a valid record. `answers` picks branches (for example
## {'glass.ascent':1} for the mine); otherwise the first allowed answer is used. Returns
## false if `id` cannot become ready. Bout events with an earned answer 0 need the bout lane.
##   Fixture.prefix(journey.data,'glass.pass_guard')
static func prefix(d: Dictionary, id: String, answers: Dictionary = {}) -> bool:
	var record: Dictionary = d.bells.events
	for guard in Glass.EVENTS.size()+1:
		if Glass.ready(d,id): return true
		var next:=''
		for other in Glass.EVENTS:
			if other!=id and not Glass.EVENTS[other].get('optional',false) and Glass.ready(d,other):
				next=other
				break
		if next.is_empty(): return false
		var value:=-1
		for i in Bells.choices(Bells.event(next)):
			if Glass.allows_answer(record,next,i) and (value==-1 or i==answers.get(next,-1)): value=i
		if value==-1: return false
		record[next]=value
		d.gold+=Bells.reward(next,value)
	return Glass.ready(d,id)
