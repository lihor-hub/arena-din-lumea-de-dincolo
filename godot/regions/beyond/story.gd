extends RefCounted
## Tărâmul Celălalt · Dincolo. EVENTS order is the proposed tracking order.
## Shipped IDs keep their needs, kinds and answer values. Pacing lives in `after`,
## `route` and `either`, which only allows() reads, so older saves keep validating
## (see story/README.md). New events chain through `needs` as well, so even a catalog
## that only checks `needs` offers them in story order.
##
##   after:  ids that must be done first (pacing only).
##   route:  {id: [answers]} the earlier event must have one of these answers.
##   either: at least one entry holds; an entry is an id or [id, answer].
##   combat, counterplay_answers: read by beyond/encounters.gd (the encounters lane).
## Scene text comes from page(); lane pages (people, interactions, encounters) are the fallback.

const Scenes = preload('res://regions/beyond/story/scenes.gd')
const Facts = preload('res://regions/beyond/story/facts.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const Home = preload('res://regions/return_home.gd')

const TITLE := 'Tărâmul Celălalt'
## First new event. A record with a later shipped step but without it is a legacy chapter.
const MARKER := 'beyond.well'
const EVENTS := {
	# I · Pragul
	'beyond.threshold': {'at':'beyond.threshold','title':'Află ce știe clopotarul despre uliță','needs':['glass.brothers'],'kind':'person',
		'hint':'Clopotarul stă la vatra lui, în casa cu prispă din stânga intrării.'},
	'beyond.well': {'at':'beyond.well','title':'Citește satul în fântâna întoarsă','needs':['beyond.threshold'],'kind':'inspect',
		'hint':'În apa fântânii satul se vede cum îl știi de acasă. Ce e aici la stânga, acolo e la dreapta.'},
	'beyond.table': {'at':'beyond.table','title':'Așază cununa lângă suveică','needs':['beyond.threshold'],'after':['beyond.well'],'kind':'inspect',
		'hint':'Masa de la război e în casa mare de dincolo de gârlă, la dreapta podului din mijloc.'},
	'beyond.name': {'at':'beyond.name','title':'Întreab-o pe copilă cum o cheamă','needs':['beyond.table'],'kind':'encounter',
		'choices':['Dă-i firul și las-o să-și scrie numele','Lasă-i pânza și ascultă numele șoptit']},
	'beyond.promise': {'at':'beyond.name','title':'Ascultă ce i-a promis Mărioara Sânzianei','needs':['beyond.name'],'kind':'person',
		'choices':['Ia-o cu tine prin sat','Las-o să termine pânza'],
		'hint':'Mărioara nu pleacă până nu-și ține cuvântul dat altcuiva. Rămâi la război.'},
	# II · Cei uitați
	'beyond.sluice': {'at':'beyond.sluice','title':'Deschide stăvilarul uscat al Fârtatului','needs':['beyond.promise'],'kind':'encounter',
		'choices':['Paznicul stăvilarului doborât','Cuiele scoase de undă','Spune-i lui Lazăr unde l-a luat clopotul'],
		'combat':{0:'sluice'}, 'counterplay_answers':{0:1},
		'hint':'Apa gârlei aduce înapoi pe cine a luat. Fârtatul a bătut două cuie în stăvilar. Floarea torcătoarea îl știe pe paznic.'},
	'beyond.life': {'at':'beyond.belfry','title':'Hotărăște ce cheamă Clopotul Vieții','needs':['beyond.sluice'],'kind':'person',
		'choices':['Închide pragul','Pragul, la Sânziene','Sânziana vine acasă'],
		'hint':'Frații nu cad de acord. Ascultă-i la clopotnița întoarsă, apoi spune ce cheamă clopotul.'},
	'beyond.pages': {'at':'beyond.pages','title':'Scoate cele două file de la străjile Zmeului','needs':['beyond.promise'],'kind':'encounter',
		'choices':['Străjile Zmeului doborâte','Ieșire cu amândouă filele','Citește-le străjilor numele de pe filă'],
		'combat':{0:'ledger'}, 'counterplay_answers':{0:1},
		'hint':'Străjile țin o filă cu numele din vale și una cu numele de aici. Scrisul de dincolo e întors, ca în oglindă.'},
	'beyond.wall': {'at':'beyond.wall','title':'Pune în ordine pomelnicul de dincolo','needs':['beyond.pages'],'kind':'inspect',
		'hint':'Nefârtatul a scris numele cu cretă pe scândură, fără ani. Semnele din pomelnicul Târgului spun anii.'},
	'beyond.death': {'at':'beyond.belfry','title':'Hotărăște ce rămâne în Clopotul Morții','needs':['beyond.wall'],'kind':'person',
		'choices':['Ambele file la obște','Fila Tărâmului rămâne','Bate numele în clopot'],
		'hint':'Smaranda și Iovan vor lucruri diferite de la filele scoase de la străji.'},
	# III · Clopotul Învoielii
	'beyond.bell': {'at':'beyond.belfry','title':'Ia-i Zmeului funia clopotului','needs':['beyond.life','beyond.death'],'kind':'encounter',
		'choices':['Smulge-i Zmeului funia','Ia greutatea de pe mâinile lui','Spune-i numele celor doisprezece'],
		'combat':{0:'zmeu'}, 'counterplay_answers':{0:1},
		'hint':'Zmeul ține funia ca la ocnă. Ce i s-a cerut atunci de jos?'},
	'beyond.vigil': {'at':'beyond.vigil','title':'Ascultă ce hotărăște Costea în zori','needs':['beyond.name'],'after':['beyond.bell'],'kind':'person',
		'choices':['Păstrează locul la adunare','Du vestea că rămâne la priveghi'],
		'hint':'Priveghiul lui Costea e în casa din nord, lângă poteca spre sat.'},
	# Opționale. Stau după scenele cerute: la un loc comun, scena cerută are întâietate.
	'beyond.lucaafter': {'at':'beyond.table','title':'Caută-l pe Luca în satul uitat','needs':['valley.after'],'kind':'person','optional':true},
	'beyond.achim': {'at':'beyond.achim','title':'Găsește-l pe Achim pe ulița din satul uitat','needs':['beyond.threshold','copper.sheet'],'kind':'person','optional':true},
	'beyond.veta': {'at':'beyond.veta','title':'Las-o pe Veta să vadă rândul din condică','needs':['beyond.threshold','glass.ledger'],'kind':'person','optional':true},
	'beyond.sima': {'at':'beyond.sima','title':'Arată-i lui Sima socotelile lui Gavril','needs':['beyond.threshold','glass.gavril'],'kind':'person','optional':true},
	'beyond.petru': {'at':'beyond.home','title':'Vezi ce lasă Petru la poteca spre casă','needs':['beyond.well'],
		'either':['copper.petru','glass.petru'],'kind':'person','optional':true},
	'beyond.spindle': {'at':'beyond.spindle','title':'Stai la fus cu Floarea','needs':['beyond.threshold'],'kind':'person','optional':true,
		'hint':'O femeie toarce pe prispa dintre fântână și scaunul de stejar.'},
	'beyond.sanziana': {'at':'beyond.sanziana','title':'Caut-o pe Sânziana la prispă','needs':['beyond.threshold'],'kind':'person','optional':true},
	'beyond.cradle': {'at':'beyond.sanziana','title':'Spune-i Sânzianei cum sună glasul mamei','needs':['beyond.sanziana'],'kind':'person','optional':true,
		'choices':['Cântă-i ca Vochița','Spune-i de judecată','Spune-i că n-ai auzit-o'],
		'hint':'Sânziana a pus trei pietre pentru când vine mama. Vrea să știe ce glas să aștepte.'},
	'beyond.smaranda': {'at':'beyond.smaranda','title':'Ascult-o pe Smaranda la roata olarului','needs':['beyond.name'],'kind':'person','optional':true},
	'beyond.iovan': {'at':'beyond.iovan','title':'Întreabă-l pe Iovan ce poate face o limbă de clopot','needs':['beyond.name'],'kind':'person','optional':true},
	'beyond.toma': {'at':'beyond.iovan','title':'Ascultă-l pe Toma la nicovala lui Iovan','needs':['beyond.pages'],'kind':'person','optional':true,
		'choices':['Spune-i de bătrânul de la ușa zidită','Lasă-l să bată singur'],
		'hint':'Străjerul cu paloș s-a întors la nicovală. Cine bate la o ușă zidită în Târg?'},
	'beyond.ignat': {'at':'beyond.belfry','title':'Arată-i clopotarului rândul de sus','needs':['beyond.wall'],'kind':'person','optional':true,
		'choices':['Citește-i rândul cu glas tare','Lasă-l să-l caute singur pe funie'],
		'hint':'Clopotarul stă toată noaptea lângă funie. După clopotniță, până în zori, are timp de tine.'},
	'beyond.fartatul': {'at':'beyond.fartatul','title':'Ascultă ce pune Fârtatul chezaș','needs':['beyond.threshold'],'kind':'person','optional':true},
	'beyond.nefartatul': {'at':'beyond.nefartatul','title':'Ascultă ce cere Nefârtatul pentru cei uitați','needs':['beyond.threshold'],'kind':'person','optional':true},
	'beyond.parley': {'at':'beyond.parley','title':'Cere-i Zmeului o învoială fără nume','needs':['beyond.sanziana','beyond.iovan'],'after':['beyond.bell'],'kind':'encounter','optional':true,
		'choices':['Învoială pentru aramă și leafă','Învoială pentru strajă și zăvor'],
		'hint':'După clopotniță, Zmeul așteaptă la masa celor două hotare.'},
	# După jurământ
	'beyond.dawn': {'at':'beyond.threshold','title':'Află ce s-a schimbat pe ulița uitată','needs':['valley.after','beyond.vigil'],'kind':'person','optional':true},
	'beyond.brothers': {'at':'beyond.nefartatul','title':'Vezi ce au făcut frații după jurământ','needs':['valley.after','beyond.vigil'],'kind':'person','optional':true},
}

## True when the pacing extensions of a beyond event hold for the record of done events.
static func allows(record: Dictionary, id: String) -> bool:
	var step: Dictionary = EVENTS.get(id,{})
	for other in step.get('after',[]):
		if not record.has(other): return false
	var route: Dictionary = step.get('route',{})
	for other in route:
		if not record.has(other) or not int(record[other]) in route[other]: return false
	if step.has('either'):
		for entry in step.either:
			if entry is String and record.has(entry): return true
			if entry is Array and record.has(entry[0]) and int(record[entry[0]])==entry[1]: return true
		return false
	return true

## True when an event belongs to the chapter added after the shipped fourteen.
static func added(id: String) -> bool:
	return EVENTS.has(id) and not id in Facts.SHIPPED

## Full availability: active, not done, needs, legacy rules, catalog special cases and pacing.
static func ready(data: Dictionary, id: String) -> bool:
	var record: Dictionary = data.bells.events
	if not data.bells.active or not EVENTS.has(id) or record.has(id): return false
	for other in EVENTS[id].get('needs',[]):
		if not record.has(other): return false
	# The same rules Catalog.available applies to the shipped optional scenes.
	if id=='beyond.parley' and record.has('valley.oath'): return false
	if id=='beyond.lucaafter' and not Home.luca_taken(data): return false
	if id=='beyond.achim' and not Facts.copper(data).get('achim_taken',false): return false
	# An old chapter past the threshold keeps its path and is not staged again.
	if Facts.legacy(record): return not added(id)
	# A witness leaves their usual seat while a required scene is waiting at the bells.
	if id in ['beyond.ignat','beyond.petru'] and record.has('beyond.vigil'): return false
	if id=='beyond.smaranda' and ((record.has('beyond.wall') and not record.has('beyond.death')) or (record.has('beyond.bell') and not record.has('beyond.vigil'))): return false
	if id in ['beyond.fartatul','beyond.nefartatul'] and Facts.brothers_here(record) and record.has('beyond.sluice') and not record.has('beyond.life'): return false
	# The brothers' testaments speak of a night that is over once the oath is sworn;
	# beyond.brothers takes their seat after it.
	if id in ['beyond.fartatul','beyond.nefartatul'] and record.has('valley.oath'): return false
	return allows(record,id)

static func allows_answer(record: Dictionary, id: String, answer: int) -> bool:
	return Facts.allows_answer(record,id,answer)

## Catalog.valid already checks needs and the answer range. The shipped IDs keep
## their original prerequisites so completed and partial legacy saves can load.
static func valid(data: Dictionary) -> bool:
	var record: Dictionary = data.bells.events
	var legacy := Facts.legacy(record)
	for id in record:
		if not EVENTS.has(id): continue
		if legacy:
			if added(id): return false
			continue
		if not allows(record,id) or not allows_answer(record,id,int(record[id])): return false
	return true

## {speaker, words, prompts?, lead_in?} for any beyond event. The page shows earned answers only.
static func page(id: String, data: Dictionary) -> Dictionary:
	if Facts.legacy(data.bells.events): return _lane(id,data)
	var result := Scenes.page(id,data)
	var lane: Dictionary = _lane(id,data) if result.is_empty() or id=='beyond.threshold' else {}
	if result.is_empty(): result=lane
	if result.is_empty(): return result
	var prompts := Scenes.prompts(id,data)
	if not prompts.is_empty(): result.prompts=prompts
	var lead: Array = Scenes.lead_in(id,data)+lane.get('lead_in',[])
	if not lead.is_empty(): result.lead_in=lead
	return result

## Pages shown after the answer is saved. Leaving them never changes the record.
static func reaction(id: String, answer: int, data: Dictionary) -> Array:
	return [] if Facts.legacy(data.bells.events) else Scenes.reaction(id,answer,data)

static func _lane(id: String, data: Dictionary) -> Dictionary:
	var step: Dictionary = EVENTS.get(id,{})
	var file: String = {'person':'people','inspect':'interactions','encounter':'encounters'}.get(step.get('kind',''),'')
	if file.is_empty(): return {}
	var script: Script = load('res://regions/beyond/%s.gd'%file)
	if not script: return {}
	var lane: Dictionary = script.page(id,data)
	# The shipped people page falls back to Costea for unknown ids; never show that for a new event.
	if added(id) and file=='people': return {}
	return lane

## Facts later chapters and the homecoming may read. Empty until the dawn vigil.
static func echoes(data: Dictionary) -> Dictionary:
	return Facts.echoes(data)

## The ending this record leads to after the oath ('' before it). See story/homecoming.gd.
static func ending(data: Dictionary) -> String:
	return Homecoming.ending(data)
