extends RefCounted
## Câmpia de Aramă · Morții pe care îi pot numi. EVENTS order is the proposed tracking order.
## Shipped IDs (copper.names, .petru, .petruvoice, .toll, .forge, .trail) keep their needs,
## kinds and answer values. New pacing lives in `after`, `route`, `either` and `when`, which
## only allows() reads, so older saves keep validating (see story/README.md).
##
##   after:  ids that must be done first (pacing only).
##   route:  {id: [answers]} the earlier event must have one of these answers.
##   either: at least one entry holds; an entry is an id or [id, answer].
##   when:   name of a predicate in story/facts.gd (plate_whole, plate_melted).
##   combat, counterplay_answers, prompts: read by copper/encounters.gd and Campaign._dialogue.
## Scene text comes from page(); lane pages (people, interactions, encounters) are the fallback.

const Scenes = preload('res://regions/copper/story/scenes.gd')
const Facts = preload('res://regions/copper/story/facts.gd')

const TITLE := 'Câmpia de Aramă'
## First new event. A record that finished copper.trail without it is a finished legacy chapter.
const MARKER := 'copper.ilinca'
const EVENTS := {
	# I · Foile și răbojul
	'copper.names': {'at':'copper.names','title':'Citește numele săpate de mineri','needs':['court.watch'],'kind':'inspect'},
	'copper.ilinca': {'at':'copper.names','title':'Ascult-o pe Ilinca despre bătaia care lipsește','needs':['copper.names'],'kind':'person',
		'hint':'Ilinca a venit cu copiile pomelnicului. Stă lângă foile minerilor.'},
	'copper.toll': {'at':'copper.toll','title':'Ascultă ce bir cerea zmeul','needs':['copper.names'],'kind':'person'},
	'copper.tally': {'at':'copper.toll','title':'Cercetează răbojul despicat al Radei','needs':['copper.toll'],'kind':'inspect',
		'hint':'Rada ține socoteala convoiului pe un răboj. Lipsește o crestătură.'},
	'copper.serban': {'at':'copper.forge','title':'Află de la Șerban ce placă a plecat cu convoiul','needs':['copper.names'],'after':['copper.ilinca'],'kind':'person',
		'hint':'Șerban, turnătorul, stă la vatra lui, în capătul dinspre creastă.'},
	'copper.lina': {'at':'copper.sluice','title':'Ascult-o pe Lina la stăvilar','needs':['copper.toll'],'after':['copper.tally'],'kind':'person',
		'hint':'Lina măsoară apa pe stâlpul stăvilarului.'},
	# II · Convoiul de la Digul Rupt
	'copper.tracks': {'at':'copper.breach','title':'Citește urmele convoiului de la ruptura din dig','needs':['copper.lina'],'kind':'inspect',
		'hint':'Pământul a ținut urmele de la Sânziene. Un car încărcat taie adânc.'},
	'copper.convoy_guard': {'at':'copper.convoy','title':'Desfă frâna convoiului','needs':['copper.toll'],'after':['copper.tracks','copper.serban'],'kind':'encounter',
		'choices':['Omul vămii doborât','Pândarul pus la roată','Loc la obște pentru vameși'],
		'prompts':{0:'Desfă frâna   ·   Enter',2:'Promite-le vameșilor loc la obște'},
		'combat':{0:'convoy'}, 'counterplay_answers':{0:1},
		'hint':'Omul vămii își înfige ciocanul lângă lanț. Cât îl scoate, lanțul e liber.'},
	'copper.convoy': {'at':'copper.convoy','title':'Scoate oamenii și carul de pe grind','needs':['copper.names'],'after':['copper.convoy_guard'],'kind':'inspect',
		'choices':['Oameni și aramă scoase','Oameni scoși, arama la țăruș']},
	'copper.stranger': {'at':'copper.shelter','title':'Vezi cine a venit de pe grind','needs':['copper.convoy'],'kind':'person',
		'hint':'Oana din stuf i-a primit pe oamenii de la car.'},
	'copper.plate': {'at':'copper.watch','title':'Atinge placa de clopot','needs':['copper.convoy'],'kind':'inspect',
		'hint':'Arama păstrează urma cui a ținut-o. Placa e la straja vadului, la Sandu.'},
	'copper.halves': {'at':'copper.shelter','title':'Strigă-i omului boii pe nume','needs':['copper.plate','copper.stranger'],'kind':'person',
		'hint':'Glasul din placă striga doi boi.'},
	'copper.join': {'at':'copper.toll','title':'Îmbină răbojul despicat','needs':['copper.halves','copper.tally'],'kind':'inspect',
		'hint':'Despicăturile se privesc. Crestăturile trec dintr-o jumătate în cealaltă fără treaptă.'},
	'copper.achim': {'at':'copper.shelter','title':'Ajută-l pe om să-și găsească numele','needs':['copper.join'],'kind':'encounter',
		'choices':['Pune-i răbojul în mână','Citește-i numele cu glas tare','Dă-i cana Oanei'],
		'hint':'La vatră poți pune lângă om lucrurile care i-au păstrat urma.'},
	'copper.copies': {'at':'copper.names','title':'Spune-i Ilincăi ce s-a citit pe răboj','needs':['copper.achim','copper.ilinca'],'kind':'person',
		'hint':'Ilinca ține copiile lângă foile minerilor.'},
	# III · Stăvilarul
	'copper.quarrel': {'at':'copper.sluice','title':'Ascultă cearta pentru aramă','needs':['copper.achim'],'after':['copper.copies'],'kind':'person',
		'hint':'Toată lumea s-a strâns la stăvilar.'},
	'copper.braces': {'at':'copper.sluice','title':'Alege cu obștea ce se pune în prag','needs':['copper.quarrel'],'route':{'copper.convoy':[0]},'kind':'encounter',
		'choices':['Scoabele din car','Placa lui Achim']},
	'copper.sluice': {'at':'copper.sluice','title':'Hotărăște cum ține stăvilarul viitura','needs':['copper.names'],'after':['copper.quarrel'],'kind':'inspect',
		'choices':['Stăvilarul ferecat cu aramă','Arama la obște, stuful sub apă']},
	'copper.guardian': {'at':'copper.wheel','title':'Coboară sub roata stăvilarului','needs':['copper.sluice'],'kind':'encounter',
		'choices':['Cămașa de aramă ruptă','Plăcuța dată de bunăvoie','Roata legată de Lina'],
		'prompts':{0:'Coboară sub roată   ·   Enter',2:'Las-o pe Lina să lege roata'},
		'combat':{0:'guardian'}, 'counterplay_answers':{0:1},
		'hint':'Maica slăbește presiunea între valuri. Clapetele se deschid în răgaz.'},
	'copper.maica': {'at':'copper.wheel','title':'Ascult-o pe Maica de Aramă','needs':['copper.guardian'],'route':{'copper.guardian':[0,1]},'kind':'person'},
	'copper.levee_guard': {'at':'copper.breach','title':'Deschide roțile digului','needs':['copper.sluice'],'after':['copper.guardian'],'route':{'copper.sluice':[1]},'kind':'encounter',
		'choices':['Straja digului dezarmată','Roțile deschise cu straja','Oamenii trimiși pe acoperișuri'],
		'prompts':{0:'Deschide roțile   ·   Enter',2:'Trimite oamenii pe acoperișuri'},
		'combat':{0:'levee'}, 'counterplay_answers':{0:1},
		'hint':'Apa intră pe o roată și iese pe cealaltă. Deschide-le pe amândouă.'},
	# IV · Obștea și focul
	'copper.forge': {'at':'copper.forge','title':'Alege cum ajuți la vatră','needs':['copper.names'],'after':['copper.guardian'],'kind':'encounter',
		'choices':['Scoate foaia cu nume din foc','Păstrează turnătura lui Luca']},
	'copper.assembly': {'at':'copper.workers','title':'Ascultă mărturiile obștii','needs':['copper.forge','copper.sluice','copper.achim'],'when':'plate_whole',
		'either':['copper.levee_guard',['copper.sluice',0]],'kind':'inspect',
		'hint':'Obștea vrea să știe ce hotărăște înainte să hotărască.'},
	'copper.obste': {'at':'copper.workers','title':'Spune-ți vorba la obștea arămarilor','needs':['copper.forge','copper.sluice','copper.achim'],'after':['copper.assembly'],'when':'plate_whole',
		'either':['copper.levee_guard',['copper.sluice',0]],'kind':'encounter',
		'choices':['Placa la Clopotul Învoielii','Placa topită pentru case','Limba de strajă, cu mâinile obștii'],
		'hint':'Placa a rămas întreagă. Hotărăsc cei care au scos-o din pământ.'},
	'copper.cast': {'at':'copper.forge','title':'Fă la vatră ce a hotărât obștea','needs':['copper.obste'],'when':'plate_whole','kind':'inspect',
		'hint':'Șerban așteaptă la vatră hotărârea obștii.'},
	'copper.return': {'at':'copper.shelter','title':'Du-te la Oana după ce s-a ferecat stăvilarul','needs':['copper.forge','copper.sluice','copper.achim'],'when':'plate_melted','kind':'person'},
	'copper.sheet': {'at':'copper.names','title':'Privește foaia cea nouă a minerilor','needs':['copper.forge'],'either':['copper.cast','copper.return'],'kind':'inspect'},
	'copper.trail': {'at':'copper.trail','title':'Găsește urma lui Luca','needs':['copper.toll','copper.forge'],'after':['copper.sheet'],'kind':'inspect'},
	# Opționale. Stau după scenele cerute: la un loc comun, scena cerută are întâietate.
	'copper.lucanote': {'at':'copper.forge','title':'Caută în șorțul uitat al lui Luca','needs':['copper.serban'],'kind':'inspect','optional':true},
	'copper.cup': {'at':'copper.cupboard','title':'Privește cana Oanei','needs':['copper.stranger'],'kind':'inspect','optional':true},
	'copper.vames': {'at':'copper.watch','title':'Află de ce ține vameșul la placă','needs':['copper.convoy_guard'],'kind':'person','optional':true},
	'copper.tudora': {'at':'copper.workers','title':'Ascult-o pe Tudora despre stuf','needs':['copper.convoy'],'kind':'person','optional':true},
	'copper.zmeu': {'at':'copper.scale','title':'Atinge solzul din pridvor','needs':['copper.toll'],'kind':'inspect','optional':true},
	'copper.brothers': {'at':'copper.silt','title':'Citește piatra de hotar din ogoare','needs':['copper.sluice'],'kind':'inspect','optional':true},
	'copper.petru': {'at':'copper.petru','title':'Citește însemnarea despre vânătorul Petru','needs':['copper.names'],'kind':'inspect','optional':true},
	'copper.petruvoice': {'at':'copper.petru','title':'Vorbește cu Petru despre straja de la vad','needs':['copper.petru'],'kind':'person','optional':true},
}

## True when the pacing extensions of a copper event hold for the record of done events.
static func allows(record: Dictionary, id: String) -> bool:
	var step: Dictionary = EVENTS.get(id,{})
	for other in step.get('after',[]):
		if not record.has(other): return false
	var route: Dictionary = step.get('route',{})
	for other in route:
		if not record.has(other) or not int(record[other]) in route[other]: return false
	if step.has('when') and not Facts.holds(record,step.when): return false
	if step.has('either'):
		for entry in step.either:
			if entry is String and record.has(entry): return true
			if entry is Array and record.has(entry[0]) and int(record[entry[0]])==entry[1]: return true
		return false
	return true

## True when an event belongs to the chapter added after the shipped six.
static func added(id: String) -> bool:
	return EVENTS.has(id) and not id in Facts.SHIPPED

## Full availability: active, not done, needs, legacy rules and pacing extensions.
static func ready(data: Dictionary, id: String) -> bool:
	var record: Dictionary = data.bells.events
	if not data.bells.active or not EVENTS.has(id) or record.has(id): return false
	# A finished legacy chapter keeps its onward road and is not staged again in its past.
	if added(id) and record.has('copper.trail') and not record.has(MARKER): return false
	if id=='copper.petruvoice' and data.get('answers',[]).size()<2: return false
	if id=='copper.braces' and record.has('copper.sluice'): return false
	if id=='copper.sluice' and Facts.answer(record,'copper.convoy')==0 and not record.has('copper.braces'): return false
	if id in ['copper.assembly','copper.return'] and not record.has('copper.guardian'): return false
	if id=='copper.maica' and record.has('copper.sheet'): return false
	if id=='copper.vames' and not Facts.gathering(record).is_empty(): return false
	for other in EVENTS[id].get('needs',[]):
		if not record.has(other): return false
	if record.has('copper.trail') and not record.has(MARKER): return true
	return allows(record,id)

static func allows_answer(record: Dictionary, id: String, answer: int) -> bool:
	if id=='copper.braces' and answer==1: return Facts.named_self(record)
	if answer!=2: return true
	if id=='copper.achim': return record.has('copper.cup')
	if id=='copper.obste': return Facts.tongue_possible(record)
	return true

## Catalog.valid already checks needs and the answer range. The six old IDs keep
## their original prerequisites so completed and partial legacy saves can load.
static func valid(data: Dictionary) -> bool:
	var record: Dictionary = data.bells.events
	if record.has('copper.petruvoice') and data.get('answers',[]).size()<2: return false
	if record.has(MARKER) and record.has('copper.trail') and not record.has('copper.sheet'): return false
	for id in record:
		if not added(id): continue
		if record.has('copper.trail') and not record.has(MARKER): return false
		if not allows(record,id) or not allows_answer(record,id,record[id]): return false
	return true

## {speaker, words} for any copper event, plus prompts where an answer must be earned.
static func page(id: String, data: Dictionary) -> Dictionary:
	var result := Scenes.page(id,data)
	if result.is_empty(): result=_lane(id,data)
	if result.is_empty(): result=Scenes.backup(id)
	if result.is_empty(): return result
	result.words=Scenes.extend(id,data,result.words)
	var prompts := Scenes.prompts(id,data)
	if not prompts.is_empty(): result.prompts=prompts
	var lead := Scenes.lead_in(id,data)
	if not lead.is_empty(): result.lead_in=lead
	return result

static func reaction(id: String, answer: int, data: Dictionary) -> Array:
	return Scenes.reaction(id,answer,data)

static func _lane(id: String, data: Dictionary) -> Dictionary:
	var step: Dictionary = EVENTS.get(id,{})
	var file: String = {'person':'people','inspect':'interactions','encounter':'encounters'}.get(step.get('kind',''),'')
	if file.is_empty(): return {}
	var script: Script = load('res://regions/copper/%s.gd'%file)
	if not script: return {}
	return script.page(id,data)

## Facts later chapters may read. Empty until the miners hang the new sheet.
static func echoes(data: Dictionary) -> Dictionary:
	return Facts.echoes(data)
