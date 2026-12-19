extends RefCounted
## Derived glass facts. People act on what they lived through, never on a menu.
## Pure functions of the save: no UI, no writing.

const CopperFacts = preload('res://regions/copper/story/facts.gd')
const CourtFacts = preload('res://regions/court/story/facts.gd')

const SHIPPED := ['glass.shelter','glass.reflection','glass.luca','glass.brothers']
const MARKER := 'glass.ruxandra'
## Encounters whose answer 0 is earned only in a bout of the encounters lane.
const BOUTS := ['glass.pass_guard','glass.mine_guard','glass.guardian']

static func answer(record: Dictionary, id: String) -> int:
	return int(record.get(id,-1))

static func events(data: Dictionary) -> Dictionary:
	return data.get('bells',{}).get('events',{})

## A chapter saved before the expansion, already past its first step.
static func legacy(record: Dictionary) -> bool:
	if record.has(MARKER): return false
	for id in ['glass.reflection','glass.luca','glass.brothers']:
		if record.has(id): return true
	return false

## The encounters lane provides real bouts. Without them no answer is won by a fight.
static func bouts_ready() -> bool:
	var script: Script = load('res://regions/glass/encounters.gd')
	if not script: return false
	for method in script.get_script_method_list():
		if method.name=='make_bout': return true
	return false

static func guided(record: Dictionary) -> bool:
	return answer(record,'glass.ruxandra')==0

## Dobra learned Veta's name: she read it herself (0) or heard it read (1).
static func veta_known(record: Dictionary) -> bool:
	return answer(record,'glass.veta') in [0,1]

static func route(record: Dictionary) -> String:
	match answer(record,'glass.ascent'):
		0: return 'horn'
		1: return 'mine'
	return ''

static func shift_read(record: Dictionary) -> bool:
	return record.has('glass.shift') or record.has('glass.tally')

## How the man on the ledge came down. On the mine route the locals bring him down themselves.
static func gavril(record: Dictionary) -> String:
	match answer(record,'glass.pass_guard'):
		0: return 'arms'
		1: return 'rope'
		2: return 'light'
	if record.has('glass.mine_guard'): return 'locals'
	return ''

static func keepsake(record: Dictionary) -> String:
	return ['home','luca','bond'][answer(record,'glass.keepsake')] if record.has('glass.keepsake') else ''

static func married(data: Dictionary) -> bool:
	return int(data.get('choices',{}).get('19',0))==0

## Every reason Dobra might have to give away Veta's rope.
static func rope(record: Dictionary) -> String:
	if answer(record,'glass.veta')==0: return 'veta'
	if guided(record): return 'ruxandra'
	return 'none'

static func copper(data: Dictionary) -> Dictionary:
	return CopperFacts.echoes(data)

static func court(data: Dictionary) -> Dictionary:
	return CourtFacts.echoes(data)

## The third toll already took Achim: the bell is not owed tonight.
static func toll_complete(data: Dictionary) -> bool:
	return copper(data).get('border_paid',false)

## Petru's horn marks: he came to the ford in Copper, or the forest tale reached the lake.
static func petru_marks(data: Dictionary) -> bool:
	return events(data).has('copper.petru') or data.get('answers',[]).size()>=2

static func allows_answer(record: Dictionary, id: String, value: int) -> bool:
	if id in BOUTS and value==0 and not bouts_ready(): return false
	if value!=2: return true
	match id:
		'glass.pass_guard': return guided(record)
		'glass.guardian': return record.has('glass.ledger')
	return true

## Facts later chapters may read. Empty until the brothers have answered.
static func echoes(data: Dictionary) -> Dictionary:
	var record := events(data)
	if not record.has('glass.brothers'): return {}
	if legacy(record): return {'legacy':true,'brothers':['testimony','coming'][answer(record,'glass.brothers')]}
	return {
		'legacy': false,
		'brothers': ['testimony','coming'][answer(record,'glass.brothers')],
		'guide': guided(record),
		'route': route(record),
		'veta': ['read','spoken','unknown'][answer(record,'glass.veta')],
		'veta_on_record': record.has('glass.ledger'),
		'veta_known': veta_known(record),
		'rope': rope(record),
		'keepsake': keepsake(record),
		'gavril': gavril(record),
		'guardian': ['broken','light','named'][answer(record,'glass.guardian')] if record.has('glass.guardian') else '',
		'mine': ['arms','wedge','nistor'][answer(record,'glass.mine_guard')] if record.has('glass.mine_guard') else '',
		'nistor': ['closed','paid'][answer(record,'glass.nistor')] if record.has('glass.nistor') else '',
		'shift_read': shift_read(record),
		'costea': ['kept','refused','written'][answer(record,'glass.costea')],
		'signal': record.has('glass.signal'),
		'dobra_told': record.has('glass.lamp'),
		'gavril_heard': record.has('glass.gavril'),
		'petru_heard': record.has('glass.petru'),
	}
