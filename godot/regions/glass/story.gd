extends RefCounted
## Munții de Sticlă · Oameni în oglindă. EVENTS order is the proposed tracking order.
## Shipped IDs (glass.shelter, .reflection, .luca, .brothers) keep their needs, kinds and
## answer values. Pacing lives in `after`, `route` and `either`, which only allows() reads,
## so older saves keep validating (see story/README.md).
##
##   after:  ids that must be done first (pacing only).
##   route:  {id: [answers]} the earlier event must have one of these answers.
##   either: at least one entry holds; an entry is an id or [id, answer].
##   combat, counterplay_answers: read by glass/encounters.gd (the encounters lane).
## Scene text comes from page(); lane pages (people, interactions, encounters) are the fallback.

const Scenes = preload('res://regions/glass/story/scenes.gd')
const Facts = preload('res://regions/glass/story/facts.gd')

const TITLE := 'Munții de Sticlă'
## First new event. A record with a later shipped step but without it is a legacy chapter.
const MARKER := 'glass.ruxandra'
const EVENTS := {
	# I · Bolnița Sfântului Ilie
	'glass.shelter': {'at':'glass.shelter','title':'Găsește drum prin pâcla de pe creastă','needs':['copper.trail'],'kind':'inspect'},
	'glass.ruxandra': {'at':'glass.shelter','title':'Ascult-o pe călăuza cu oglinda','needs':['glass.shelter'],'kind':'person',
		'choices':['Ia-o pe Ruxandra drept călăuză','Urcă fără călăuză'],
		'hint':'Lumina care se aprinde în pâclă vine dintr-o oglindă de semn. Călăuza așteaptă lângă bolniță.'},
	'glass.ilinca': {'at':'glass.infirmary','title':'Găsește-o pe Ilinca lângă paturile bolniței','needs':['glass.ruxandra'],'kind':'person',
		'hint':'Ilinca a urcat înaintea ta cu copiile. Caută lumina la cele șapte paturi.'},
	'glass.hospice': {'at':'glass.infirmary','title':'Aprinde lampa de veghe de la paturi','needs':['glass.ilinca'],'kind':'inspect',
		'hint':'Șapte paturi sub ferestre. Lampa de la căpătâi se aprinde cu ramele de pe stinghie.'},
	'glass.dobra': {'at':'glass.hearth','title':'Ascult-o pe Dobra la vatră','needs':['glass.hospice'],'kind':'person',
		'hint':'Dobra ține bolnița. E la vatră, cu străchinile.'},
	'glass.ledger': {'at':'glass.ledger','title':'Caută în condică mâna celei de-a șaptea','needs':['glass.dobra'],'kind':'inspect',
		'hint':'Pune în legătură tăbliile paturilor cu rândurile din condică.'},
	'glass.veta': {'at':'glass.hearth','title':'Du-i Dobrei ce ai găsit în condică','needs':['glass.ledger'],'kind':'encounter',
		'choices':['Pune condica în fața ei','Citește-i numele tare','Las-o cu strachina ei'],
		'hint':'Dobra pune în fiecare seară o strachină în plus. Hotărăște ce îi duci.'},
	'glass.keepsake': {'at':'glass.hearth','title':'Stai la vatră cu Ilinca peste noapte','needs':['glass.ilinca'],'after':['glass.veta'],'kind':'person',
		'choices':['Drumul înapoi spre casă','Fața lui Luca de la fierărie','Ce ne leagă pe noi doi'],
		'hint':'Muntele ia ce nu scrii. Ilinca vrea să știe ce să țină minte în locul tău.'},
	'glass.reflection': {'at':'glass.reflection','title':'Cercetează urmele din luciul stâncii','needs':['glass.shelter'],'after':['glass.keepsake'],'kind':'inspect',
		'hint':'La răsărit de pod se vede stânca lucioasă. Vântul îi rupe pâcla din când în când.'},
	# II · Urcușul
	'glass.ascent': {'at':'glass.bridge','title':'Urcă de la podul cu șipci roșii','needs':['glass.keepsake'],'after':['glass.reflection'],'kind':'inspect',
		'choices':['Lasă funia la corn','Marchează ieșirea din ocnă'],
		'hint':'Pe corn bate vântul. Prin ocnă e întuneric, dar aerul care iese arată drumul.'},
	# Cornul · pe muchie
	'glass.pass_guard': {'at':'glass.ledge','title':'Ajută-l pe omul de pe poliță','needs':['glass.ascent'],'route':{'glass.ascent':[0]},'kind':'encounter',
		'choices':['Umbrele de pe poliță doborâte','Frânghia întinsă la belciug','Ruxandra îi ține lumina'],
		'combat':{0:'pass',2:'pass'}, 'counterplay_answers':{0:1,2:2},
		'hint':'Omul de pe poliță nu vrea să cobori la el. Vrea capătul frânghiei la belciug.'},
	'glass.cairn': {'at':'glass.cairn','title':'Cercetează momâia din vânt','needs':['glass.pass_guard'],'kind':'inspect',
		'hint':'Pe muchie, cineva a ridicat o momâie de pietre. Vântul îi mișcă doar cămașa.'},
	'glass.guardian': {'at':'glass.signal','title':'Treci de paznicul din cioburi','needs':['glass.cairn'],'kind':'encounter',
		'choices':['Paznicul spart','Lumina întoarsă la prag','Numele Vetei spus la ușă'],
		'combat':{0:'guardian',2:'guardian'}, 'counterplay_answers':{0:1,2:2},
		'hint':'Paznicul n-a auzit ultimul nume strigat la bolniță.'},
	# Ocna · pe dosul muntelui
	'glass.nistor': {'at':'glass.mine','title':'Ascultă-l pe Nistor la gura ocnei','needs':['glass.ascent'],'route':{'glass.ascent':[1]},'kind':'person',
		'choices':['Ocna să rămână închisă','Schimburi plătite, cu ceas'],
		'hint':'Nistor ascultă vântul la gura ocnei. Când tace, se poate intra.'},
	'glass.mine_guard': {'at':'glass.winch','title':'Pornește troliul de sub munte','needs':['glass.nistor'],'kind':'encounter',
		'choices':['Urma cu ciocan doborâtă','Pana bătută în troliu','Nistor ține troliul'],
		'combat':{0:'mine',2:'mine'}, 'counterplay_answers':{0:1,2:2},
		'hint':'Pana de bronz a intrat strâmb. Ciocanul bate în gol, drept înainte.'},
	'glass.shift': {'at':'glass.mine_exit','title':'Citește tabla schimburilor din ocnă','needs':['glass.mine_guard'],'kind':'inspect',
		'hint':'Cuiele intrau în stânga dimineața și treceau în dreapta seara.'},
	# III · Oglinzile
	'glass.luca': {'at':'glass.luca','title':'Ajută-l pe Luca să iasă din oglindă','needs':['glass.reflection'],'either':['glass.guardian','glass.shift'],'kind':'encounter',
		'hint':'Luca iese numai dacă alege singur. Ascultă-l înainte să-i întinzi mâna.'},
	'glass.costea': {'at':'glass.luca','title':'Ascultă ce vrea Costea de la oglindă','needs':['glass.luca'],'after':['glass.ilinca'],'kind':'encounter',
		'choices':['Roagă-l s-o păstreze','Lasă-l să încerce singur','Ilinca îi scrie mărturia'],
		'hint':'Costea vrea să lase ceva în oglindă înainte să-și vadă mama.'},
	'glass.brothers': {'at':'glass.brothers','title':'Ascultă-i pe cei doi frați','needs':['glass.luca'],'after':['glass.costea'],'kind':'person',
		'choices':['Cere o mărturie pentru fiecare parte','Cere-le să vină în satul uitat']},
	# Opționale. Stau după scenele cerute: la un loc comun, scena cerută are întâietate.
	'glass.gavril': {'at':'glass.hearth','title':'Află ce l-a urcat pe Gavril pe poliță','needs':['glass.ascent'],'either':['glass.pass_guard','glass.mine_guard'],'kind':'person','optional':true},
	'glass.petru': {'at':'glass.cloister','title':'Vorbește cu Petru sub streașină','needs':['glass.dobra','copper.petru'],'kind':'person','optional':true},
	'glass.signal': {'at':'glass.signal','title':'Întoarce oglinda de semn spre bolniță','needs':['glass.ascent'],'either':['glass.guardian','glass.shift'],'kind':'inspect','optional':true},
	'glass.tally': {'at':'glass.mine_exit','title':'Citește cu Nistor tabla schimburilor','needs':['glass.luca'],'route':{'glass.ascent':[0]},'kind':'inspect','optional':true},
	'glass.lamp': {'at':'glass.hearth','title':'Coboară la Dobra cu vești de sus','needs':['glass.brothers'],'after':['glass.veta'],'kind':'person','optional':true},
}

## True when the pacing extensions of a glass event hold for the record of done events.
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

## True when an event belongs to the chapter added after the shipped four.
static func added(id: String) -> bool:
	return EVENTS.has(id) and not id in Facts.SHIPPED

## Full availability: active, not done, needs, legacy rules and pacing extensions.
static func ready(data: Dictionary, id: String) -> bool:
	var record: Dictionary = data.bells.events
	if not data.bells.active or not EVENTS.has(id) or record.has(id): return false
	for other in EVENTS[id].get('needs',[]):
		if not record.has(other): return false
	# An old chapter past its first step keeps the four-step path and is not staged again.
	if Facts.legacy(record):
		return not added(id)
	return allows(record,id)

static func allows_answer(record: Dictionary, id: String, answer: int) -> bool:
	return Facts.allows_answer(record,id,answer)

## Catalog.valid already checks needs and the answer range. The four old IDs keep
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

## {speaker, words, prompts?, lead_in?} for any glass event. The page shows earned answers only.
static func page(id: String, data: Dictionary) -> Dictionary:
	if Facts.legacy(data.bells.events): return _lane(id,data)
	var result := Scenes.page(id,data)
	if result.is_empty(): result=_lane(id,data)
	if result.is_empty(): return result
	var prompts := Scenes.prompts(id,data)
	if not prompts.is_empty(): result.prompts=prompts
	var lead := Scenes.lead_in(id,data)
	if not lead.is_empty(): result.lead_in=lead
	return result

## Pages shown after the answer is saved. Leaving them never changes the record.
static func reaction(id: String, answer: int, data: Dictionary) -> Array:
	return [] if Facts.legacy(data.bells.events) else Scenes.reaction(id,answer,data)

static func _lane(id: String, data: Dictionary) -> Dictionary:
	var step: Dictionary = EVENTS.get(id,{})
	var file: String = {'person':'people','inspect':'interactions','encounter':'encounters'}.get(step.get('kind',''),'')
	if file.is_empty(): return {}
	var script: Script = load('res://regions/glass/%s.gd'%file)
	if not script: return {}
	return script.page(id,data)

## Facts later chapters may read. Empty until the brothers have answered.
static func echoes(data: Dictionary) -> Dictionary:
	return Facts.echoes(data)
