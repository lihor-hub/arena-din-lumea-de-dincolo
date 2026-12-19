extends RefCounted
## Derived copper facts. People decide from what they lived through; nothing here mutates state.
## Every function reads only bells.events (a record), so save validation can call it.

const SHIPPED := ['copper.names','copper.petru','copper.petruvoice','copper.toll','copper.forge','copper.trail']
const CourtFacts = preload('res://regions/court/story/facts.gd')

static func answer(record: Dictionary, id: String) -> int:
	return int(record.get(id,-1))

## Older saves lack the vote about fittings and keep their original result.
static func plate_melted(record: Dictionary) -> bool:
	return answer(record,'copper.sluice')==0 and uses_plate(record)

static func uses_plate(record: Dictionary) -> bool:
	return answer(record,'copper.convoy')==0 and int(record.get('copper.braces',1))==1

static func fitting(record: Dictionary) -> String:
	match answer(record,'copper.convoy'):
		-1: return 'Lina pregătește scoabele pentru probă.'
		1: return 'Două scoabe vin din podul vechi.'
	if uses_plate(record): return 'Placa lui Achim intră în prag.'
	return 'Scoabele de rezervă din car țin pragul.'

static func gathering(record: Dictionary) -> String:
	if not record.has('copper.sluice'):
		return 'copper.sluice' if record.has('copper.copies') else ''
	if not record.has('copper.guardian') or plate_melted(record) or record.has('copper.cast'): return ''
	if record.has('copper.obste'): return 'copper.forge'
	if record.has('copper.forge') and (answer(record,'copper.sluice')==0 or record.has('copper.levee_guard')):
		return 'copper.workers'
	return ''

static func plate_whole(record: Dictionary) -> bool:
	return record.has('copper.sluice') and not plate_melted(record)

static func holds(record: Dictionary, predicate: String) -> bool:
	match predicate:
		'plate_whole': return plate_whole(record)
		'plate_melted': return plate_melted(record)
	return false

## Achim finds his name himself from the joined tally, or through his mother's cup.
static func named_self(record: Dictionary) -> bool:
	return answer(record,'copper.achim') in [0,2]

static func maica_plate(record: Dictionary) -> bool:
	return answer(record,'copper.guardian') in [0,1]

## A watch tongue needs copper besides Achim's plate, the old Zmeu's own terms and Achim's consent.
static func tongue_possible(record: Dictionary) -> bool:
	var copper := answer(record,'copper.forge')==1 or maica_plate(record)
	return record.has('copper.zmeu') and copper and named_self(record)

## 'sluice', 'bell', 'melted', 'tongue' or '' while undecided.
static func plate_fate(record: Dictionary) -> String:
	if plate_melted(record): return 'sluice'
	match answer(record,'copper.obste'):
		0: return 'bell'
		1: return 'melted'
		2: return 'tongue'
	return ''

## How the toll men left the brake: beaten, working the wheel, or seated at the assembly.
static func toll_men(record: Dictionary) -> String:
	return ['beaten','working','seated'][answer(record,'copper.convoy_guard')] if record.has('copper.convoy_guard') else ''

## The court verdict as the plain heard it, through Stroe's toll men. '' before the trial existed.
static func stroe(data: Dictionary) -> String:
	return CourtFacts.stroe(data) if data.bells.events.has('court.verdict') else ''

## Ilinca writes Achim's name in her copies as testimony, or only after asking him, or never.
static func ilinca_copied(data: Dictionary) -> bool:
	if not data.bells.events.has('copper.copies'): return false
	match CourtFacts.ilinca(data):
		'father': return true
		'apart': return named_self(data.bells.events)
	return false

static func echoes(data: Dictionary) -> Dictionary:
	var record: Dictionary = data.bells.events
	if not record.has('copper.sheet'): return {}
	var fate := plate_fate(record)
	return {
		'plate': fate,
		'achim_taken': fate=='bell',
		'achim_named_self': named_self(record),
		'mother_remembers': fate!='bell',
		'border_paid': fate=='bell',
		'watch_tongue': fate=='tongue',
		'toll_men': toll_men(record),
		'copper_recovered': answer(record,'copper.convoy')==0,
		'sluice_fitted': answer(record,'copper.sluice')==0,
		'reeds_flooded': answer(record,'copper.sluice')==1,
		'roofs_flooded': answer(record,'copper.levee_guard')==2,
		'maica': ['torn','given','bound'][answer(record,'copper.guardian')] if record.has('copper.guardian') else '',
		'zmeu_heard': record.has('copper.zmeu'),
		'brothers_read': record.has('copper.brothers'),
		'luca_design_seen': record.has('copper.lucanote'),
		'ilinca_copied': ilinca_copied(data),
		'toll_man_heard': record.has('copper.vames'),
	}
