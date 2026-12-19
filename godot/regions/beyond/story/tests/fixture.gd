extends RefCounted
## Saves that have just answered the brothers on the Glass ridge, built by resolving the court,
## copper and glass chapters through Catalog availability (no hand-written records). Tests only.

const Journey = preload('res://journey.gd')
const Glass = preload('res://regions/glass/story.gd')
const GlassFixture = preload('res://regions/glass/story/tests/fixture.gd')
const Story = preload('res://regions/beyond/story.gd')
const Bells = Journey.Bells

## opts: everything GlassFixture.save takes (style, sealed, fate, married, petru, court...), plus
##   glass: {id: answer} for the Glass chapter (for example {'glass.ascent':1,'glass.costea':2}),
##   glass_extra: optional Glass scenes to visit before the brothers ('glass.gavril','glass.tally'...),
##   brothers: 0 two sheets, 1 they come to the forgotten village (default 1).
static func save(opts: Dictionary = {}) -> Dictionary:
	var d: Dictionary = GlassFixture.save(opts)
	d.bells.region='glass'
	d.bells.floor='ridge'
	d.bells.anchor='glass.entry'
	var answers: Dictionary = opts.get('glass',{})
	var extras: Array = opts.get('glass_extra',[])
	for guard in 60:
		if Glass.ready(d,'glass.brothers'): break
		var next := ''
		for id in extras:
			if Glass.ready(d,id):
				next=id
				break
		if next.is_empty():
			for id in Glass.EVENTS:
				if id!='glass.brothers' and not Glass.EVENTS[id].get('optional',false) and Glass.ready(d,id):
					next=id
					break
		if next.is_empty(): break
		d.bells.events[next]=_answer(d,next,answers.get(next,-1))
		d.gold+=Bells.reward(next,d.bells.events[next])
	for id in extras:
		if Glass.ready(d,id) and id!='glass.lamp':
			d.bells.events[id]=0
	if Glass.ready(d,'glass.brothers'):
		d.bells.events['glass.brothers']=int(opts.get('brothers',1))
	for id in extras:
		if Glass.ready(d,id): d.bells.events[id]=0
	d.bells.anchor='glass.beyond'
	return d

static func _answer(d: Dictionary, id: String, wanted: int) -> int:
	var first := -1
	for i in Bells.choices(Bells.event(id)):
		if Glass.allows_answer(d.bells.events,id,i):
			if i==wanted: return i
			if first==-1: first=i
	return maxi(first,0)

## Same save, standing in the forgotten village at the ridge landing.
static func arrived(opts: Dictionary = {}) -> Dictionary:
	var d := save(opts)
	d.bells.region='beyond'
	d.bells.floor='village'
	d.bells.anchor='beyond.entry'
	return d

## A record from the shipped chapter: the old threshold, loom, name and vigil, without the marker.
static func legacy(opts: Dictionary = {}, through := 'beyond.vigil') -> Dictionary:
	var d := arrived(opts)
	var record: Dictionary = d.bells.events
	for id in ['beyond.threshold','beyond.table','beyond.name','beyond.vigil']:
		record[id]=0 if id!='beyond.name' else int(opts.get('name',0))
		if id==through: break
	return d

## Resolves the required Beyond events that come before `id`, in chapter order, through the
## same rules the catalog uses. `answers` picks branches; otherwise the first allowed answer.
static func prefix(d: Dictionary, id: String, answers: Dictionary = {}) -> bool:
	var record: Dictionary = d.bells.events
	for guard in Story.EVENTS.size()+1:
		if Story.ready(d,id): return true
		var next := ''
		for other in Story.EVENTS:
			if other!=id and not Story.EVENTS[other].get('optional',false) and Story.ready(d,other):
				next=other
				break
		if next.is_empty(): return false
		var value := -1
		for i in Bells.choices(Bells.event(next)):
			if Story.allows_answer(record,next,i) and (value==-1 or i==answers.get(next,-1)): value=i
		if value==-1: return false
		record[next]=value
		d.gold+=Bells.reward(next,value)
	return Story.ready(d,id)
