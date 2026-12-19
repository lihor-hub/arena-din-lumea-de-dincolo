extends RefCounted

const Actor = preload('res://regions/court/people/actor.gd')
const Profiles = preload('res://regions/court/people/profiles.gd')
const World = preload('res://regions/court/world.gd')
const Facts = preload('res://regions/court/story/facts.gd')

# [dedicated site, nearby landmark, starter market site, starter offset].
const STATIONS := {
	'Jupâneasa Stanca': ['court.stanca','court.trial','court.mircea',Vector3(-2.2,0,.7)],
	'Străjerul Dinu': ['court.dinu','court.jail','court.costea',Vector3(1.7,0,-1.25)],
	'Iana, de la bolniță': ['court.iana','court.infirmary','court.watch',Vector3(3.2,0,1.9)],
	'Dascălul Sava': ['court.sava','court.church','court.register',Vector3(-1.7,0,-.7)],
	'Anica, brutăreasa': ['court.anica','court.market','court.entry',Vector3(-3.3,0,-2.5)],
	'Ilie, cizmarul': ['court.ilie','court.house','court.entry',Vector3(3.4,0,-2.6)],
	'Marin, băiatul de poartă': ['court.marin','','court.entry',Vector3(2.2,0,-.85)],
	'Femeia cu fusul': ['court.fus','','court.register',Vector3(2.8,0,1.7)],
}

static func cast(data: Dictionary) -> Dictionary:
	var prisoner := _prisoner(data)
	var events: Dictionary = data.get('bells',{}).get('events',{})
	var result := {
		'Voievodul Mircea': ['fort','court.mircea',Vector3(0,0,-.94)],
		'Costea': ['costea','court.costea',Vector3(-.94 if prisoner else .94,0,0)],
		'Ilinca': ['ilinca','court.watch',Vector3(0,0,-.94)],
		'Banul Stroe': ['fort','court.hall',Vector3(-.88,0,-.37)],
		'Vochița': ['hamlet','court.beds',Vector3(0,0,.96)],
		'Nae, temnicerul': ['watch','court.keys',Vector3(-.1,0,-.97)],
	}
	for speaker in STATIONS:
		var station: Array = STATIONS[speaker]
		var base: String = Profiles.PROFILES[speaker].base
		result[speaker] = _station(base,station)
	if events.has('court.nae') and not events.has('court.verdict'):
		result.Costea = ['costea','court.cell',Vector3(1,0,.05)]
	if events.has('court.pen') and not events.has('court.verdict'):
		result['Jupâneasa Stanca'] = ['steward','court.bench',Vector3(0,0,.94)]
		result['Banul Stroe'] = ['fort','court.witness',Vector3(.96,0,.35)]
	if events.has('court.belfry') and not events.has('court.pen'):
		result['Voievodul Mircea'] = ['fort','court.belfry',Vector3(-.63,0,-.82)]
	if events.has('court.cantor') and (not events.has('court.belfry') or events['court.belfry']==1):
		result.Iovan = ['watch','court.bell_guardian',Vector3(.3,0,.85)]
	if events.has('court.verdict') and Facts.jailed(data):
		result['Voievodul Mircea'] = ['fort','court.cell',Vector3(1,0,.05)]
	return result

static func create_actor(speaker: String, data: Dictionary) -> Node3D:
	if not Profiles.PROFILES.has(speaker): return null
	var actor := Actor.new()
	actor.dress(speaker,Profiles.PROFILES[speaker],data)
	return actor

static func page(id: String, data: Dictionary) -> Dictionary:
	var choices: Dictionary = data.get('choices',{})
	var events: Dictionary = data.get('bells',{}).get('events',{})
	var copies: int = events.get('court.watch',-1)
	match id:
		'court.mircea':
			var reply := 'Toader a citit în plină piață ce a făcut Radu. De-atunci, fiecare pecete a mea se citește de două ori. Așa și trebuie.'
			if choices.get('9',0)==1:
				reply = 'Mi-ai lăsat mărturia despre Radu la păstrare. E întreagă. Dar o mărturie încuiată îi seamănă prea mult unei minciuni.'
			return _line('Voievodul Mircea',reply+' Azi străjerul a luat trei pâini pentru patru copii. A pus ultima pe treaptă și n-a mai știut pe cine aștepta. Tăblița ai văzut-o. Pomelnicul l-am încuiat în odaia dinspre zid. Am poruncit eu să stea acolo.')
		'court.costea':
			var work := 'Am cărat piatră la poartă. Zidarii au găsit banii în cenușa vetrei: îi ascunsesem acolo, sub cărămida spartă. Ia-l pe cel pe care l-am păstrat.'
			if _prisoner(data):
				work = 'Vino aproape de drugi. Banul ăsta l-am cusut în tiv înainte să mă lege. Ține-l de muchie, că pe-o parte se mai văd solzii.'
			return _line('Costea',work+' Îi număr și-acum de parcă am cui să-i duc. Știu că am avut mamă. Banul îmi ține minte cântecul ei. Numele, nu. Zmeul îmi făgăduise că o să-mi aud mama cântând, și l-am crezut. Mi-am spus că o noapte fără clopote poate ajuta și pe altcineva. Pe Luca l-am pus la mijloc fără să-l întreb.')
		'court.ilinca','court.watch':
			var address := 'Dă-mi mâna o clipă. Apoi ține pagina.'
			if choices.get('19',-1)==1:
				address = 'Ține colțul filei, te rog. Îți știu mâna nemișcată.'
			if choices.get('19',-1)==-1:
				address = 'Ajută-mă să țin fila. Când bat ușile, se ridică singură.'
			if copies==0:
				return _line('Ilinca',address+' O mamă a citit lista din cap în cap, apoi mi-a cerut s-o mai citesc o dată eu. A rămas până la ultimul nume.')
			if copies==1:
				return _line('Ilinca',address+' Am bătut la ușa unei familii. Mi-au deschis îndată, dar m-au rugat să aștept pe prag până întorc oglinda. Le-am dus hârtia înăuntru.')
			return _line('Ilinca',address+' Am învățat slovele pe genunchii tatei. Pot să-i spun și astăzi unde își îndreaptă cerneala cu dosul unghiei. De aceea știu că el a scris numele. La bresle mă duc eu. Dacă vine și el, îi las un scaun lângă mine.')
		'court.stanca':
			match int(events.get('court.verdict',-1)):
				0:
					return _line('Jupâneasa Stanca','Mircea ține pana, dar cheia scrinului rămâne la Sfat. Eu iau straja întâi. Când or bate la ușă, să nu mă aud zicând că nu-i treaba mea.')
				1:
					return _line('Jupâneasa Stanca','Stroe trage sorții în biserică. Am pus să facă biletele de aceeași mărime și nu din hârtia curții. Tot mai sunt oameni care mă întreabă dacă se poate să nu tragă nimeni.')
				2:
					return _line('Jupâneasa Stanca','Pana stă pe masă. De dimineață și până acum am avut de trei ori pornirea s-o încui. Încă învăț ce înseamnă s-o las acolo și să ies pe ușă.')
			if copies==0:
				return _line('Jupâneasa Stanca','Oamenii mei au prins lista în patru cuie. Ne-a costat o scândură din tejghea. Pe scândura goală am scris cine mai poftește să ne împrumute una.')
			if copies==1:
				return _line('Jupâneasa Stanca','Două familii au venit să-și ia copia. Pe a treia am căutat-o eu. Ai fi zis că mă duc să le cer datoria, așa țineam haina strânsă la gât.')
			return _line('Jupâneasa Stanca','Breasla pune grâu pentru o iarnă dacă straja rămâne la zid. Moștenitorul poate fi oricine știe să numere și copiii, nu doar sacii. Pe tablă am patru crestături. La masă, trei guri.')
		'court.dinu':
			var charge := 'Pe Costea l-am luat legat. Mi-a cerut doar să las în cui haina lui, fiindcă îi trebuia buzunarul.'
			if not _prisoner(data):
				charge = 'Pe Costea îl trec în catastif cu zilele lucrate. Vine la poartă înaintea mea. Asta pot să jur, cu mâna pe chei.'
			return _line('Străjerul Dinu',charge+' La poarta mică am strigat de două ori pe omul care trebuia să se întoarcă la clopot. Prima dată mi-a răspuns. A doua oară m-am auzit doar pe mine.')
		'court.iana':
			if copies>=0:
				return _line('Iana, de la bolniță','Am lăsat al patrulea pat așa cum era. La prânz a venit brutăreasa cu pâine. S-a așezat pe pat și n-a întrebat cine-a dormit acolo.')
			return _line('Iana, de la bolniță','Dimineață am găsit patru urme pe pânza pe care o pun sub bandaje. Trei erau de la bolnavi, a patra de la mine. Asta am spus când m-au întrebat. Eu port cămașă cu mâneci lungi.')
		'court.sava':
			if copies==1:
				return _line('Dascălul Sava','Pentru oamenii care vor și glas, rămân la strană după vecernie. Îmi spun ei când să deschid gura.')
			if copies==0:
				return _line('Dascălul Sava','Am citit numele la amiază. Când am isprăvit, un băiat mi-a adus apă, că m-a văzut înghițind în sec între două rânduri.')
			return _line('Dascălul Sava','Am tăiat câte-o crestătură pentru fiecare nume din strană. Aici e una în plus. În lemn nu pot uita o crestătură cum uit un om.')
		'court.anica':
			return _line('Anica, brutăreasa','Trei pâini. Una pentru Iana, una pentru strajă, una pentru… oameni buni, iar mi-a ieșit socoteala cu rest. De-atâta numărat, am vândut o coajă mai scump decât miezul.')
		'court.ilie':
			return _line('Ilie, cizmarul','Pantoful ăsta are două petice pe stângul. Copilul bătea mingea cu stângul. Dacă vine după el, i-l dau cu tot cu dreptul, să aibă de unde porni.')
		'court.marin':
			return _line('Marin, băiatul de poartă','Când vine căruța, strig „lasă loc în dreapta”. În dreapta e porcul Anicăi. Porcul știe să se dea, căruțașii abia învață. De ieri strig și către treapta goală. Cred că de-acolo am învățat să strig.')
		'court.fus':
			return _line('Femeia cu fusul','Lasă-mă să termin firul. Dacă mă opresc la mijloc, se șterge și socoteala. Câte sculuri făceam noi pentru iarnă? Zic „noi” și mâna mea slăbește firul.')
	return {}

# Optional repeatable conversation when the encounter and portal at a site
# have already had first refusal. This function never records an event.
static func ambient_page(site: String, data: Dictionary) -> Dictionary:
	if site.is_empty(): return {}
	for speaker in STATIONS:
		var station: Array = STATIONS[speaker]
		if site==station[0] or (site==station[1] and not _has_site(station[0])):
			return page(station[0],data)
	var events: Dictionary = data.get('bells',{}).get('events',{})
	match site:
		'court.watch': return page('court.ilinca',data)
		'court.beds':
			if events.has('court.vochita'):
				return _line('Vochița','Dinu nu mai numără pâinile de două ori. Pe cea mică o lasă lângă leagăn. A zis că de mâine o poate mânca oricine. Nu i-am zis nimic; să văd ce face mâine.')
		'court.keys':
			if events.has('court.nae'):
				return _line('Nae, temnicerul','De trei ori am pus cheia mare în cuiul mic. În condică nu scrie nimic despre asta. Nici să nu scrie, auzi?')
		'court.bell_guardian':
			if events.get('court.belfry',-1)==1:
				return _line('Iovan','Știam cât cântărește clopotul, dar uitasem cât cântărește un ciocan. Pune-mi unul în mână, să vedem dacă mi-a rămas și meseria.')
		'court.cell':
			if events.has('court.verdict') and Facts.jailed(data):
				return _line('Voievodul Mircea','La judecată, fiica mea mi-a întins paharul cu apă. N-a lăsat din mână dosarul. Tot întind degetele după el când vreau să întorc fila.')
		'court.costea':
			if events.has('court.farewell'):
				return _line('Costea','N-am mai cântat de când m-a prins Radu încercând să țin isonul la grajd. Pe drum am să încerc numai prima măsură.')
	return {}

static func _station(base: String, station: Array) -> Array:
	for i in 2:
		if _has_site(station[i]):
			return [base,station[i],Vector3(0,0,-.94) if i==0 else Vector3(1.06,0,.28)]
	return [base,station[2],station[3]]

static func _has_site(id: String) -> bool:
	for floor in World.FLOORS.values():
		if floor.sites.has(id): return true
	return false

static func _prisoner(data: Dictionary) -> bool:
	return data.get('decisions',{}).get('15',0)==0

static func _line(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}
