extends RefCounted

const Actor = preload('res://regions/copper/people/actor.gd')
const Profiles = preload('res://regions/copper/people/profiles.gd')
const World = preload('res://regions/copper/world.gd')
const Facts = preload('res://regions/copper/story/facts.gd')

static func cast(data: Dictionary) -> Dictionary:
	var events := _events(data)
	var sites: Dictionary = World.FLOORS.get(data.get('bells', {}).get('floor','foundry'),{}).get('sites',{})
	var result := {}
	var gathering := Facts.gathering(events)
	var toll_offset := Vector3(-1.06,0,.15) if events.has('copper.toll') else Vector3(-.12,0,-1.03)
	if gathering in ['copper.sluice','copper.workers']:
		_place(result,sites,Profiles.RADA,gathering,Vector3(.32,0,-1.05))
	else:
		_place(result,sites,Profiles.RADA,'copper.toll',toll_offset)
	_place(result,sites,Profiles.SERBAN,'copper.forge',Vector3(1.02,0,-.21))
	if _lina_at_breach(events):
		_place(result,sites,Profiles.LINA,'copper.breach',Vector3(.32,0,-1.06))
	elif events.has('copper.sluice'):
		_place(result,sites,Profiles.LINA,'copper.wheel',Vector3(1.04,0,.23))
	else:
		_place(result,sites,Profiles.LINA,'copper.sluice',Vector3(-1.0,0,-.36))
	if events.has('copper.convoy'):
		_place(result,sites,Profiles.SANDU,'copper.watch',Vector3(-.20,0,-1.04))
	else:
		_place(result,sites,Profiles.SANDU,'copper.convoy',Vector3(-1.04,0,.45))
	if gathering=='copper.workers':
		_place(result,sites,Profiles.TUDORA,gathering,Vector3(-1.2,0,-.63))
	elif _tudora_at_silt(events):
		_place(result,sites,Profiles.TUDORA,'copper.silt',Vector3(.88,0,.54))
	else:
		_place(result,sites,Profiles.TUDORA,'copper.workers',Vector3(.32,0,-1.05))
	if gathering.is_empty():
		_place(result,sites,Profiles.OANA,'copper.shelter',Vector3(.97,0,.46))
	else:
		_place(result,sites,Profiles.OANA,gathering,Vector3(.3,0,1.3))
	if events.has('court.watch'):
		_place(result,sites,'Ilinca','copper.names',Vector3(-1.03,0,.48))
	if _costea_is_here(data):
		_place(result,sites,'Costea','copper.trail',Vector3(.94,0,.55))
	if _petru_is_here(data):
		if gathering=='copper.workers' and events.has('copper.petruvoice'):
			_place(result,sites,Profiles.PETRU,gathering,Vector3(-2.2,0,.45))
		else:
			_place(result,sites,Profiles.PETRU,'copper.petru',Vector3(-1.04,0,.29))
	return result

static func create_actor(speaker: String, data: Dictionary) -> Node3D:
	if not Profiles.ALL.has(speaker) and not Profiles.WITNESSES.has(speaker): return null
	var actor := Actor.new()
	actor.dress(speaker,data)
	return actor

# These are the existing person events. Legacy saves keep their values and availability.
static func page(id: String, data: Dictionary) -> Dictionary:
	match id:
		'copper.petruvoice':
			if not _petru_is_here(data): return {}
			return _petru(data)
	return {}

# Repeatable, read-only reactions. Campaign gives authored activities and
# portal crossings first refusal before calling this function.
static func ambient_page(site: String, data: Dictionary) -> Dictionary:
	var events := _events(data)
	var gathering := Facts.gathering(events)
	match site:
		'copper.toll':
			if gathering in ['copper.sluice','copper.workers']: return {}
			return _rada(data,events)
		'copper.forge':
			return _serban(data,events)
		'copper.sluice':
			if not events.has('copper.sluice'):
				return _line(Profiles.LINA,'Omul vămii vede o roată. Eu aud două: una trosnește la fiecare dinte, cealaltă numai când o împinge apa înapoi. Ascultă dinspre mal. Dacă ajungi între ele nu mai deosebești nimic.')
		'copper.wheel':
			if _lina_at_breach(events): return {}
			if events.get('copper.sluice',-1) == 0:
				return _line(Profiles.LINA,'La îmbinare am pus semn cu var. Dacă se despart liniile, cine trece pe aici deschide stăvilarul și sună din tablă. Feciorul morarului a cerut schimbul întâi. I-am dat creta. Semnul de mâine îl face el.')
			if events.get('copper.sluice',-1) == 1:
				return _line(Profiles.LINA,'Casa de la cot are încă podeaua uscată. Peste locul cu stuf a trecut o rață. Am stat s-o văd până dincolo. După aia m-am dus la Tudora cu barca. Când se retrage apa, ea hotărăște unde punem alt ponton.')
		'copper.convoy':
			if not events.has('copper.convoy'):
				return _line(Profiles.SANDU,'Dacă mă vezi cu mâna pe frână, să mă strigi Sandu. Dacă mă vezi sub car, să strigi după doi oameni zdraveni. De unul singur am încercat.')
		'copper.watch':
			if Facts.plate_fate(events)=='bell' and events.has('copper.cast'):
				return _line(Profiles.SANDU,'În car am găsit un brâu. Știu pe ce butuc îl agățam la capătul drumului și tot nu știu cui să-l dau. Diseară mă duc acasă să-mi întreb fata cum o cheamă. S-o aud cu urechile mele.')
			if events.has('copper.achim'):
				return _line(Profiles.SANDU,'Achim mi-a zis că lipsesc două crestături de pe car. Una măsoară calul pe care l-am vândut acum șapte ani. Și-a amintit-o înaintea mea. Azi l-am lăsat pe el să numere.')
			if events.get('copper.convoy',-1) == 0:
				return _line(Profiles.SANDU,'Am desfăcut hamul, am dus oamenii înăuntru și abia pe urmă am numărat arama. Am stat până și-a desfăcut udătura la picior și flăcăul din urmă. Până mâine trimit după căruță. În seara asta o păzește noroiul.')
			if events.get('copper.convoy',-1) == 1:
				return _line(Profiles.SANDU,'Am legat arama de țăruș, mai sus de urma albă. Pun eu strajă azi. Cu omul pe mal, fierul poate să aștepte. Când se vede scoaba de sus, trimite-mi vorbă și mă duc după ce-a rămas.')
		'copper.workers':
			if gathering==site: return _line(Profiles.RADA,'Când toată lumea e gata, pun răbojul pe masă. Cine are de vorbit își trage scaunul mai aproape.')
			if events.has('copper.sluice') and not _tudora_at_silt(events):
				return _line(Profiles.TUDORA,'M-am întors la pridvor după chei. Dacă bate cineva de pe mal, îi spui să țină funia deasupra apei, că sub apă o găsesc numai peștii.')
			if not events.has('copper.sluice'):
				return _line(Profiles.TUDORA,'Mâna mea găsește șenalul și în somn. Pune-i un clopot deasupra și tot o mână îți trebuie la cârmă. Pentru mine, Lina poate pune aramă la stăvilar. Dar vreau să știu cine s-a învoit să ia fier din podul cel vechi. Mai trecem și noi pe-acolo.')
		'copper.silt':
			if not _tudora_at_silt(events): return {}
			if events.get('copper.sluice',-1) == 0:
				return _line(Profiles.TUDORA,'Stuful de pe uscat îl las până la brumă. Pe cel culcat de apă îl iau pentru rogojini. Ți-aș da una pe datorie, dar dacă te pun la socoteală cu toți cei uitați, rămân iar cu hambarul plin de bani pe care nu-i văd.')
			if events.get('copper.sluice',-1) == 1:
				return _line(Profiles.TUDORA,'Trei case trec cu barca mea până punem alt ponton. Stuful meu e sub apă. I-am lăsat Linei o nuia înfiptă la mal: când se vede vârful, vin eu cu funia. Să nu se apuce nimeni să bată parii fără mine.')
		'copper.shelter':
			if not gathering.is_empty(): return {}
			if events.get('copper.obste',-1)==0 and events.has('copper.cast'):
				return _line(Profiles.OANA,'Iar e cana cu toarta spre ușă. O mut de fiecare dată și de fiecare dată o pun la loc. Dacă vine cineva în seara asta, zi-i să bată încet. N-am adormit.')
			if events.has('copper.sheet'):
				return _line('Achim','La întoarcere mă găsești aici. Joian nu mai trage la deal, așa că îl las să pască pe mal. Pe mama o las să spele cana, dacă ține morțiș. Mai departe văd eu.')
			if events.has('copper.achim'):
				return _line('Achim','Când Oana mă strigă din prag, acum întorc capul. Înainte răspundeam numai la scârțâitul osiei. Tot mă mai trezește noaptea, du-te și vezi că nici n-am carul aici.')
			var water := 'Când o fi să-i aducă Sandu la adăpost, să nu lase cizmele la prag. Le luăm pe perechi și le punem la foc.'
			if events.has('copper.convoy'):
				water = 'Sandu mi-a adus oameni de la car. I-am pus pe toți să-și roadă ultima coajă de pâine, să-i pot întreba pe rând cum îi cheamă.'
			return _line(Profiles.OANA,water+' În fiecare seară clătesc cana asta și o pun cu toarta spre ușă. De dimineață o găsesc tot acolo. Degeaba îmi spune Tudora s-o pun în raft. Mâna mea a avut cândva cui s-o dea.')
		'copper.names':
			if events.has('court.watch'): return _ilinca(data,events)
		'copper.trail':
			if _costea_is_here(data):
				return _line('Costea','În târg am spus că vreau s-o aud pe mama. De câte ori iau banul din buzunar, aud cum începe și cum se oprește cântecul. Știam să stau lângă ea și atunci când nu cânta. Dacă ajung la Zmeu înaintea ta, asta o să-i spun.')
		'copper.petru':
			if gathering!='copper.workers' and events.has('copper.petruvoice') and _petru_is_here(data): return _petru(data)
	return {}

static func _rada(data: Dictionary, events: Dictionary) -> Dictionary:
	match int(events.get('valley.oath',-1)):
		0:
			return _line(Profiles.RADA,'Scriu de-acum straja pe două foi. Una rămâne la mine. Pe cealaltă o ia omul de schimb. Dacă vine de la muncă și mi-adoarme pe scaun, îl scriu pe frate-meu în loc. După aia mă duc să-l întreb, că nici mie nu mi-ar plăcea să mă trezească satul cu o poruncă.')
		1:
			if data.bells.get('kept_achim_payment',false):
				return _line(Profiles.RADA,'La soroc o să fim întrebați din nou. Am crestat anii pe marginea răbojului, lângă numele omului de pe placă. Dacă se rupe lemnul, bat și anii în aramă.')
			return _line(Profiles.RADA,'A bătut și al treilea. M-am pomenit cu degetul pe rândul ucenicilor. Scrie unul cu cretă și se șterge cât mă uit în altă parte. Am bătut o foiță de aramă în scândură. Când îmi cade mâna pe ea, mă opresc din numărat.')
		2:
			if events.get('beyond.parley',-1) == 0:
				return _line(Profiles.RADA,'Zmeul a pus banul pe masă. L-am lăsat acolo până a venit primul om să spună cât cere pe ziua de muncă. Când a zis prețul, s-a auzit din tindă cum a pufnit frate-meu. I-am mai adus un scaun. Poate să ceară și el.')
			return _line(Profiles.RADA,'Am tăiat răbojul lung în două. Jumătate o păstrăm la vad, cealaltă e la straja de dincolo. Nu scriem numele decât după ce omul își ia schimbul. Azi a venit unul cu pălăria udă, să întrebe unde pune semn că poate veni mâine.')
	if events.has('copper.join'):
		return _line(Profiles.RADA,'Jumătățile stau acum una lângă alta. Dimineață le-am numărat de două ori. Un drum nu se încheie când pui carul sub șopron. Îl crestez când îmi răspunde omul.')
	return _line(Profiles.RADA,'Aici era loc pentru două crestături: dus și întors. Pe asta, de la margine, am tăiat-o numai o dată. Știu că am ținut eu răbojul și altcineva a ținut mâna pe capătul celălalt. Când pipăi lemnul, îl caut cu degetele.')

static func _serban(data: Dictionary, events: Dictionary) -> Dictionary:
	if events.get('valley.oath',-1)==1 and not data.bells.get('kept_achim_payment',false):
		return _line(Profiles.SERBAN,'Am două scaune lângă vatră. Pe cel de lângă cuptor îl trag înapoi cu piciorul de câte ori pun focul. După aia îmi vine să strig „vezi la ochi”. E bine că nu mă aude nimeni de afară. Ar zice că m-a învățat cleștele să vorbesc singur.')
	if events.has('glass.luca'):
		return _line(Profiles.SERBAN,'Mi-a ajuns vestea de la creastă. Am reparat muchia scaunului de lângă foc. Ciocanul a bătut mult mai tare decât era nevoie. A ieșit Lina să vadă dacă s-a stricat roata.')
	match int(events.get('copper.forge',-1)):
		0:
			return _line(Profiles.SERBAN,'Pun foaia cu nume la rece între două scânduri ude. Am venit să lucrez la clopot fiindcă știam cum se ține o bucată de metal la foc. Pentru oameni nu m-a întrebat nimeni ce știu. Când îl vezi pe Luca, spune-i că i-am pus și scaunul lui la masă.')
		1:
			return _line(Profiles.SERBAN,'Ți-am dat turnătura. Din ce-a rămas de la foaie am strâns funinginea, poate se mai vede vreo slovă. Luca își dă seama de câte ori lipsește o unealtă din cui. Aș vrea să-l văd că se întoarce să întrebe și de oameni.')
	return _line(Profiles.SERBAN,'Am învățat de la tata să trag întâi vatra spre mine când vreau să văd ce-i înăuntru. Luca se uită deasupra, că-i mai iute. Doar o dată i-am spus că vine focul drept în ochi. Nu mi-a mai spus când vedea ceva acolo.')

static func _ilinca(data: Dictionary, events: Dictionary) -> Dictionary:
	var first := 'Ține colțul de hârtie. Aici scrie cu ce mână a pus-o pe perete.'
	match int(data.get('choices',{}).get('19',-1)):
		0: first = 'Stai lângă mine o clipă. De la ospăț tot scriem pe praguri.'
		1: first = 'Îți amintești cum țineam hârtiile la Sfat? Ține-mi și colțul ăsta.'
	var second := 'Am lăsat copiile în piață. Aici o să le citesc numai celor care le cer. Un nume spus în gura mare în târg se aude până la casa omului.'
	if events.get('court.watch',-1) == 1:
		second = 'Am dus copiile la familii. Una mi-a înapoiat foaia cu două rânduri în plus. Am lăsat rândurile lor laolaltă cu ale mele.'
	var last := 'Pe Luca îl las întâi să-mi spună el ce-a vrut să facă la cuptor.'
	if events.has('glass.luca'):
		last = 'Foile citesc asta toate, oriunde ajung: numele cu mâna omului lângă el.'
	if events.get('valley.oath',-1)==1 and not data.bells.get('kept_achim_payment',false):
		last = 'Am lăsat loc pentru încă un rând. Când îmi cade degetul pe el, îl las să stea.'
	return _line('Ilinca',first+' '+second+' '+last)

static func _petru(data: Dictionary) -> Dictionary:
	var answers: Array = data.get('answers',[])
	var lake := 'Ileana a ținut cântecul pentru Mihai. Din el știu când vine apa mare, chiar dacă nu mai sunt lângă lac.'
	if answers[0] == 1:
		lake = 'Ileana a ținut numele meu, Petru, cât ține apa. Dacă mi-l iau clopotele, îi rămâne băiatului meu unde să mă strige.'
	var clay := 'Mihai m-a întrebat dacă Fârtatul a știut de lutul din fântână. I-am zis să-l întrebe pe el, când îl vede.'
	if answers[1] == 1:
		clay = 'De când a primit Nefârtatul lutul, Mihai caută urmele lui la vale. Zice că pe malul ud trebuie să se cunoască pasul oricui.'
	return _line(Profiles.PETRU,lake+' '+clay+' La vad, cine vine la strajă își spune singur numele. Când te întorci după om cu o funie, trebuie să știi pe cine strigi.')

static func _petru_is_here(data: Dictionary) -> bool:
	return data.get('answers',[]).size() == 2 and _events(data).has('copper.petru')

static func _lina_at_breach(events: Dictionary) -> bool:
	return events.get('copper.sluice',-1)==1 and events.has('copper.guardian') and not events.has('copper.levee_guard')

static func _tudora_at_silt(events: Dictionary) -> bool:
	return events.has('copper.sluice') and (events.has('copper.tudora') or not events.has('copper.ilinca'))

static func _costea_is_here(data: Dictionary) -> bool:
	var events := _events(data)
	return events.has('copper.trail') and not events.has('beyond.threshold') and data.get('decisions',{}).get('15',-1) == 1

static func _place(cast_rows: Dictionary, sites: Dictionary, speaker: String, site: String, offset: Vector3) -> void:
	if sites.has(site):
		cast_rows[speaker] = [Profiles.ALL[speaker].base,site,offset]

static func _events(data: Dictionary) -> Dictionary:
	return data.get('bells',{}).get('events',{})

static func _line(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}
