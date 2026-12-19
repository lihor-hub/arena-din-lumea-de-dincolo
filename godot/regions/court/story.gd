extends RefCounted
## Voievodat · Târgul cu ziduri. EVENTS order is the proposed tracking order.
## Shipped IDs (court.mircea, court.costea, court.register, court.watch) keep their
## needs, kinds and answer values so earlier saves still validate.
##
## Pacing extensions, read by allows() and never by save validation:
##   after:  ids that must be done first. Only shipped events use it, so old saves stay valid.
##   route:  {id: [answers]} the earlier event must have one of these answers.
##   either: at least one entry holds; an entry is an id or [id, answer].
##   resolve: outcome name -> answer, for fights and stealth that resolve the event.
##   combat, counterplay_answers: bindings read by court/encounters.gd (answer -> bout key).
## Scene text comes from page(); see story/README.md for wiring and story/canon.gd
## for cast, sites and facts later chapters can read.

const Scenes = preload('res://regions/court/story/scenes.gd')
const Facts = preload('res://regions/court/story/facts.gd')

const NAE_PRICE := 5

static func nae_price(data: Dictionary) -> int:
	return 0 if data.bells.events.has('court.pie') else NAE_PRICE

const TITLE := 'Târgul cu ziduri'
const EVENTS := {
	# I · Târgul fără nume
	'court.guard': {'at':'court.dinu','title':'Ascultă-l pe străjerul care numără copiii','needs':['valley.slate'],'kind':'person',
		'hint':'Străjerul Dinu stă lângă strajă, cu cheile în palmă.'},
	'court.crier': {'at':'court.marin','title':'Ascultă ce strigă Marin la poartă','needs':['court.guard'],'kind':'person',
		'hint':'Marin, băiatul de poartă, strigă porunca lângă Poarta de Jos.'},
	'court.pie': {'at':'court.anica','title':'Ia plăcinta de prisos a Anicăi','needs':['court.crier'],'kind':'person','optional':true,
		'hint':'Anica, brutăreasa, coace în fiecare dimineață o plăcintă pe care n-o cere nimeni.'},
	'court.mircea': {'at':'court.mircea','title':'Cere socoteală pentru data de pe tăbliță','needs':['valley.slate'],'after':['court.crier'],'kind':'person'},
	'court.costea': {'at':'court.costea','title':'Află de unde vin banii cu solzi','needs':['valley.slate'],'after':['court.crier'],'kind':'person'},
	'court.register': {'at':'court.register','title':'Deschide Pomelnicul tăcut','needs':['court.mircea','court.costea'],'kind':'inspect'},
	'court.stroe': {'at':'court.hall','title':'Înfruntă-l pe Banul Stroe','needs':['court.register'],'kind':'person',
		'choices':['Lasă-l în paza Sfatului','Du-l Ilincăi'],
		'hint':'Banul Stroe așteaptă la scara Sfatului.'},
	'court.postern': {'at':'court.postern','title':'Scoate pomelnicul pe poarta mică','needs':['court.stroe'],'route':{'court.stroe':[1]},'kind':'encounter',
		'choices':['Straja învinsă','Cheile puse în cui'], 'prompts':{0:'Treci de strajă   ·   Enter'},
		'combat':{0:'postern'}, 'counterplay_answers':{0:1}, 'bout_rewards':{0:12,1:12},
		'hint':'Străjerii lui Stroe au primit o poruncă de care se tem. Cine lasă armele jos nu mai trebuie învins.'},
	# II · Trei urme: copilul nimănui, bolnița, mama lui Costea
	'court.font': {'at':'court.font','title':'Caută anul fără nume în cartea de botez','needs':['court.stroe'],'kind':'inspect',
		'hint':'Pomelnicul are un an fără nume. Botezurile se scriu lângă cristelnița bisericii de lemn.'},
	'court.cradle': {'at':'court.home','title':'Cercetează leagănul din casa lui Dinu','needs':['court.font'],'kind':'inspect',
		'hint':'Acul lasă găuri chiar și după ce firul a fost scos. Ține pânza spre fereastră.'},
	'court.infirmary': {'at':'court.iana','title':'Ajut-o pe Iana la bolniță','needs':['court.stroe'],'kind':'person',
		'hint':'Bolnița e lângă zid, după biserică.'},
	'court.habits': {'at':'court.beds','title':'Potrivește obiceiurile bolnavilor cu semnele din pomelnic','needs':['court.infirmary'],'kind':'inspect',
		'hint':'Fus, cheie, ciocan, ulcior: fiecare semn spune meseria celui uitat. Ascultă ce face fiecare bolnav din obișnuință.'},
	'court.vochita': {'at':'court.beds','title':'Du-i Vochiței scutecul','needs':['court.cradle','court.habits'],'kind':'person',
		'choices':['Citește-i numele acum','Las-o să-l rostească la judecată']},
	'court.nae': {'at':'court.keys','title':'Cere-i temnicerului drum la Costea','needs':['court.stroe'],'kind':'person',
		'choices':['Târguiește-te cu Nae','Caută altă intrare'],
		'hint':'Nae e flămând și supărat. Un temnicer flămând ascultă de stomac înaintea Banului.'},
	'court.passage': {'at':'court.laundry','title':'Strecoară-te prin spălătoria bolniței','needs':['court.nae','court.infirmary'],'route':{'court.nae':[1]},'kind':'encounter',
		'choices':['Strecoară-te pe lângă străji','Mergi drept, cu oala în mână'], 'resolve':{'unseen':0,'caught':1},
		'hint':'Străjile se schimbă la fiecare bătaie de toacă. Ține-te după abur.'},
	'court.mother': {'at':'court.cell','title':'Ascultă ce cere Costea pentru mărturie','needs':['court.nae'],'either':[['court.nae',0],'court.passage'],'kind':'person'},
	'court.bargain': {'at':'court.mircea','title':'Cere-i lui Mircea numele mamei lui Costea','needs':['court.mother'],'kind':'person',
		'choices':['Du-i numele acum','Păstrează-l până după mărturie'],
		'hint':'Cine scrie un nume în Pomelnicul tăcut îl ține minte.'},
	'court.ilinca': {'at':'court.watch','title':'Vorbește cu Ilinca despre tatăl ei','needs':['court.mother','court.font'],'kind':'person',
		'choices':['Spune-i tot ce ai aflat','Păstrează târgul lui Costea']},
	'court.painting': {'at':'court.church','title':'Privește Judecata pictată pe pridvor','needs':['court.register'],'kind':'inspect','optional':true},
	'court.cantor': {'at':'court.sava','title':'Arată-i dascălului Sava rândul albit','needs':['court.font'],'kind':'person'},
	# III · Noaptea clopotului
	'court.belfry': {'at':'court.belfry','title':'Urcă după Mircea în clopotniță','needs':['court.cantor','court.bargain','court.vochita','court.ilinca'],
		'either':[['court.stroe',0],'court.postern'],'kind':'encounter',
		'choices':['Înfruntă străjerul','Luminează slovele','Las-o pe Ilinca să urce'], 'resolve':{'win':0,'spare':1,'lose':2},
		'prompts':{0:'Urcă la strajă',2:'Las-o pe Ilinca să urce'}, 'combat':{0:'bell'}, 'counterplay_answers':{0:1}, 'bout_rewards':{0:25,1:25},
		'hint':'Străjerul fără chip are un nume turnat în aramă. Lumina îl face lizibil.'},
	'court.pen': {'at':'court.belfry','title':'Ascultă-l pe Mircea sub clopot','needs':['court.belfry'],'kind':'person',
		'choices':['Ține tu pana','Las-o celui care a scris']},
	# IV · Judecata
	'court.hearing': {'at':'court.bench','title':'Stai în fața Sfatului pârgarilor','needs':['court.pen'],'kind':'person'},
	'court.testimony': {'at':'court.witness','title':'Pune mărturiile în fața Sfatului','needs':['court.hearing'],'kind':'encounter',
		'choices':['Cartea de botez','Anii răzuiți','Mărturia lui Costea']},
	'court.rebuttal': {'at':'court.witness','title':'Răspunde-i lui Stroe cu o dovadă','needs':['court.testimony'],'kind':'encounter',
		'choices':['Străchinile lui Luca','Pânza cu M strâmb','Socoteala lui Costea'],
		'hint':'Stroe cere un singur om care să fi simțit lipsa Mărioarei.'},
	'court.verdict': {'at':'court.bench','title':'Spune Sfatului cine ține pana','needs':['court.rebuttal'],'kind':'encounter',
		'choices':['Mircea, sub ochii Sfatului','Stroe, cu sorți la vedere','Nimeni nu mai scrie']},
	'court.ledger_guard': {'at':'court.ledger_guard','title':'Apără pomelnicul în odaia dinspre zid','needs':['court.verdict'],'kind':'encounter',
		'choices':['Străjerii învinși','Foile în mâna Ilincăi'], 'prompts':{0:'Salvează foile   ·   Enter'},
		'combat':{0:'ledger'}, 'counterplay_answers':{0:1}, 'bout_rewards':{0:16,1:16}},
	'court.watch': {'at':'court.watch','title':'Hotărăște cu Ilinca soarta pomelnicului','needs':['court.register'],'after':['court.verdict','court.ledger_guard'],'kind':'encounter',
		'choices':['Copiază numele la vedere','Încredințează copiile familiilor']},
	# Ecouri
	'court.godchild': {'at':'court.anica','title':'Ia plăcinta Anicăi pentru Sânziana','needs':['court.vochita','court.verdict'],'kind':'person','optional':true},
	'court.aftermath': {'at':'court.hall','title':'Vorbește cu Stroe după judecată','needs':['court.verdict'],'kind':'person','optional':true},
	'court.farewell': {'at':'court.costea','title':'Ia-ți rămas-bun de la Costea','needs':['court.verdict'],'kind':'person','optional':true},
	'court.parastas': {'at':'court.sava','title':'Ascultă pomenirea din biserica de lemn','needs':['court.watch','court.verdict'],'kind':'person','optional':true},
}

## True when the pacing extensions of a court event hold for the record of done events.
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

## Full availability without the shared catalog: active, not done, needs and extensions.
static func ready(data: Dictionary, id: String) -> bool:
	var record: Dictionary = data.bells.events
	if not data.bells.active or not EVENTS.has(id) or record.has(id): return false
	# Older saves already made the copies before the trial existed. Do not stage a trial in their past.
	if record.has('court.watch') and not record.has('court.verdict'): return false
	for other in EVENTS[id].get('needs',[]):
		if not record.has(other): return false
	return allows(record,id)

## {speaker, words} for any court event. Text varies with earlier choices.
static func page(id: String, data: Dictionary) -> Dictionary:
	var result := Scenes.page(id,data)
	if id=='court.nae':
		var prompts := {1:'Caută altă intrare'}
		if data.bells.events.has('court.pie'): prompts[0]='Dă-i plăcinta'
		elif data.get('gold',0)>=NAE_PRICE: prompts[0]='Plătește %d galbeni'%NAE_PRICE
		else: result.words+=' N-ai cinci? Ține-i pentru pâine.'
		result.prompts=prompts
	return result

## Facts later chapters may read, derived only from saved answers.
static func echoes(data: Dictionary) -> Dictionary:
	return Facts.echoes(data)
