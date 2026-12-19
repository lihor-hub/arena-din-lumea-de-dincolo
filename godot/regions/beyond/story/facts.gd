extends RefCounted
## Derived Tărâm facts. People act on what they lived through, never on a menu.
## Pure functions of the save: no UI, no writing. Every earlier chapter is read through its echoes.

const CopperFacts = preload('res://regions/copper/story/facts.gd')
const CourtFacts = preload('res://regions/court/story/facts.gd')
const GlassFacts = preload('res://regions/glass/story/facts.gd')
const Tale = preload('res://tale.gd')

## The chapter shipped before this expansion. Their ids, needs, kinds and answer values never change.
const SHIPPED := ['beyond.threshold','beyond.table','beyond.name','beyond.vigil','beyond.lucaafter','beyond.achim',
	'beyond.veta','beyond.sima','beyond.sanziana','beyond.smaranda','beyond.iovan','beyond.parley','beyond.fartatul','beyond.nefartatul']
## First new event. A record with a later shipped step but without it is a legacy chapter.
const MARKER := 'beyond.well'
## Shipped steps that mark an old chapter as begun past the threshold.
const LEGACY_STEPS := ['beyond.table','beyond.name','beyond.vigil']

static func events(data: Dictionary) -> Dictionary:
	return data.get('bells',{}).get('events',{})

static func answer(record: Dictionary, id: String) -> int:
	return int(record.get(id,-1))

static func legacy(record: Dictionary) -> bool:
	if record.has(MARKER): return false
	for id in LEGACY_STEPS:
		if record.has(id): return true
	return false

static func copper(data: Dictionary) -> Dictionary:
	return CopperFacts.echoes(data)

static func court(data: Dictionary) -> Dictionary:
	return CourtFacts.echoes(data)

static func glass(data: Dictionary) -> Dictionary:
	return GlassFacts.echoes(data)

## The brothers came to the forgotten village in person (1) or sent two sheets (0).
static func brothers_here(record: Dictionary) -> bool:
	return answer(record,'glass.brothers')==1

static func toll_paid(data: Dictionary) -> bool:
	return copper(data).get('border_paid',false)

## The hero matched the register signs to the longing in the Court infirmary.
static func signs_known(record: Dictionary) -> bool:
	return record.has('court.habits')

## Whoever has read a mirrored name before knows how the Zmeu's page is written.
static func read_mirrored(record: Dictionary) -> bool:
	return signs_known(record) or record.has('glass.ledger')

## The hero heard the twelve of the lost shift counted: the tally board or the Zmeu's own voice.
static func twelve_counted(data: Dictionary) -> bool:
	var record := events(data)
	return GlassFacts.shift_read(record) or (record.has('beyond.wall') and record.has('beyond.nefartatul'))

## Sânziana hears her mother's voice only from what the hero actually lived through in Court.
static func vochita_voice(record: Dictionary) -> String:
	if answer(record,'court.vochita')==1: return 'trial'
	if record.has('court.vochita'): return 'read'
	if record.has('court.cradle'): return 'cradle'
	return ''

## Sânziana decides for herself. She goes home only after hearing that her mother called her.
static func sanziana_ready(record: Dictionary) -> bool:
	return record.has('beyond.cradle') and answer(record,'beyond.cradle') in [0,1]

static func lazar_known(record: Dictionary) -> bool:
	return record.has('beyond.spindle')

static func companion(record: Dictionary) -> bool:
	return answer(record,'beyond.promise')==0

## How Lazăr's sluice came open: 'arms', 'wave' (the warden outplayed) or 'word' (he let go himself).
static func sluice(record: Dictionary) -> String:
	return ['arms','wave','word'][answer(record,'beyond.sluice')] if record.has('beyond.sluice') else ''

static func pages(record: Dictionary) -> String:
	return ['arms','carried','named'][answer(record,'beyond.pages')] if record.has('beyond.pages') else ''

## The Old Zmeu at the rope: 'disarmed', 'unburdened' or 'let_go'.
static func zmeu(record: Dictionary) -> String:
	return ['disarmed','unburdened','let_go'][answer(record,'beyond.bell')] if record.has('beyond.bell') else ''

## Clopotul Vieții: 'closed' (Mărioara alone), 'yearly' (threshold at every Sânziene), 'sanziana' (she comes home).
static func life(record: Dictionary) -> String:
	return ['closed','yearly','sanziana'][answer(record,'beyond.life')] if record.has('beyond.life') else ''

## Clopotul Morții: 'both' pages to the assembly, 'kept' (the Tărâm page stays here), 'cast' (names in bronze).
static func death(record: Dictionary) -> String:
	return ['both','kept','cast'][answer(record,'beyond.death')] if record.has('beyond.death') else ''

## The first-year wreath: 'roof' (thrown on Toader's roof), 'given' (to Mărioara), '' before the vow.
## The forgotten remember the living, so Mărioara knows it even when the hero cannot.
static func wreath(data: Dictionary) -> String:
	return Tale.memory(data).wreath

## The hero's own song: 'given' to the Iele, 'returned' by them after the oak, 'petru' when Petru's name paid.
static func song(data: Dictionary) -> String:
	return Tale.memory(data).song

## The hero's blood holds the oak, so the hero hears trees, here as well.
static func oak_blood(data: Dictionary) -> bool:
	var year := Tale.memory(data)
	return year.blood=='hero' and year.oath_done

static func allows_answer(record: Dictionary, id: String, value: int) -> bool:
	match id:
		'beyond.sluice': return value!=2 or lazar_known(record)
		'beyond.pages': return value!=2 or read_mirrored(record)
		'beyond.bell':
			if value!=2: return true
			return GlassFacts.shift_read(record) or (record.has('beyond.wall') and record.has('beyond.nefartatul'))
		'beyond.cradle':
			match value:
				0: return record.has('court.cradle') or record.has('court.vochita')
				1: return answer(record,'court.vochita')==1
			return true
		'beyond.life': return value!=2 or sanziana_ready(record)
		'beyond.death': return value!=2 or record.has('beyond.iovan')
		'beyond.toma': return value!=0 or signs_known(record)
	return true

## Facts later chapters may read. Empty until the dawn vigil, legacy shape for an old chapter.
static func echoes(data: Dictionary) -> Dictionary:
	var record := events(data)
	if not record.has('beyond.vigil'): return {}
	if legacy(record): return {'legacy':true,'costea':['assembly','vigil'][answer(record,'beyond.vigil')],'parley':answer(record,'beyond.parley')}
	return {
		'legacy': false,
		'costea': ['assembly','vigil'][answer(record,'beyond.vigil')],
		'parley': answer(record,'beyond.parley'),
		'name': ['wrote','waited'][answer(record,'beyond.name')],
		'companion': companion(record),
		'sluice': sluice(record),
		'lazar_free': sluice(record)=='word',
		'pages': pages(record),
		'toma_named': pages(record)=='named' or record.has('beyond.toma'),
		'toma_message': answer(record,'beyond.toma'),
		'life': life(record),
		'sanziana_home': life(record)=='sanziana',
		'threshold_yearly': life(record)=='yearly',
		'death': death(record),
		'names_cast': death(record)=='cast',
		'zmeu': zmeu(record),
		'ignat': record.has('beyond.ignat'),
		'ignat_read': answer(record,'beyond.ignat')==0,
		'floarea': record.has('beyond.spindle'),
		'cradle': answer(record,'beyond.cradle'),
		'witnesses': witnesses(record),
	}

## Erased people the hero actually sat with in the village, in the order of their tolls.
static func witnesses(record: Dictionary) -> Array:
	var out: Array = []
	for pair in [['beyond.ignat','Ignat'],['beyond.sluice','Lazăr'],['beyond.smaranda','Smaranda'],['beyond.spindle','Floarea'],
			['beyond.toma','Toma'],['beyond.veta','Veta'],['beyond.sanziana','Sânziana'],['beyond.name','Mărioara']]:
		if record.has(pair[0]): out.append(pair[1])
	return out
