extends RefCounted

const Profiles = preload("res://regions/glass/people/profiles.gd")
const Copper = preload("res://regions/copper/story/facts.gd")

static func line(speaker: String, words: String) -> Dictionary:
	return {"speaker":speaker,"words":words}

static func brothers(data: Dictionary, record: Dictionary) -> Dictionary:
	var argument := "Am numărat casele aprinse. În fiecare era cineva pe care-l puteam prinde de mână. Mi-a fost mai ușor să socotesc un om pe care încă nu-l luase nimeni."
	if record.has("copper.brothers"):
		argument = "Ai citit la dig cine l-a ridicat. Eu țineam oamenii sus, lângă case. Frate-meu și-a umplut cizmele de mâl să le deschidă o gârlă. Când a venit vorba de clopot, i-am zis că de data asta știu eu cât ne costă."
	var debt := "Un pat rămânea cald când se stingea clopotul. Mă duceam să pun palma pe el, că puteam să îndur căldura mai bine decât privirea celor care nu știau de ce se ridicaseră din somn."
	var copper := Copper.echoes(data)
	if copper.get("achim_taken",false):
		debt = "A trecut un căruțaș pe lângă mine și m-a întrebat unde poate repara o roată. Când i-am făcut loc, mi-a spus că roata era pentru altcineva. I-am ținut-o până a isprăvit."
	elif copper.get("watch_tongue",false):
		debt = "La luncă mi-a dat cineva găleata și mi-a zis că-mi vine schimbul la o bătaie. Atât mi-a cerut. Mâine mă duc să-l întreb dacă mai are găleata aia."
	return {
		"speaker":"Fârtatul",
		"words":"Dacă stăm amândoi la masă, vreau să ni se ceară și nouă un schimb, cu ceas și capăt, cum se cere de la ceilalți. Dacă duci foile, lasă o margine lată. Oamenii ar putea avea ceva de scris lângă ce spunem noi.",
		"lead_in":[
			line("Fârtatul",argument),
			line("Nefârtatul",debt+" Aș veni să spun asta cu gura mea. Dacă mă întrerupe cineva, tac cât are el de vorbit."),
		],
	}

static func ambient(speaker: String, data: Dictionary, record: Dictionary, site := '') -> String:
	match speaker:
		Profiles.GUIDE: return _guide(data,record,site)
		Profiles.KEEPER: return _keeper(record)
		Profiles.MINER: return _miner(record)
		Profiles.RESCUED:
			if record.has("beyond.sima"):
				return "Numai el putea să-mi găsească greșeala așa de repede. Mâine mai urc o dată. Duc socoteala și două pere. Dacă le pun în aceeași coloană, poate se supără și vine să mă îndrepte."
			if record.has("glass.mine_guard") and not record.has("glass.pass_guard"):
				return "Ruxandra mi-a ținut lumina cât a tras Dobra de funie. I-am zis să nu spună la Târg că mi-am pierdut cizmele. A zis că nu spune, dacă i le aduc pe amândouă când mă duc după ele."
			if record.get("glass.pass_guard",-1) == 1:
				return "Gavril. Îmi țineam numele sub limbă cât am stat pe poliță, să-l pot spune dacă trece cineva. Tu mi-ai întins frânghia și mi-am auzit iar glasul când ți-am zis s-o lași un pic mai jos. Acum o strâng. Mâine pun un capăt bun la belciug."
			return "Gavril mă cheamă, dacă te întreabă Dobra cine i-a murdărit iar podeaua. De când m-ai ridicat, trec cu degetul peste nodul ăsta. Dacă-l simt și prin mănușă, mâine pot să-l las la belciug pentru altul."
		"Ilinca": return _ilinca(data,record)
		"Luca": return _luca(record)
		"Costea":
			if record.has("glass.costea"):
				return "La pragul ăsta nu mai las nimic. Dacă nu deschide mama, bat încă o dată și aștept."
			if record.has("glass.cairn"):
				return "Banul Zmeului e sub cămașa de pe momâie. Am vrut să-l arăt mamei. Acum aș vrea să-i spun pentru ce l-am primit."
			return "Banul ăsta mi-l lăsa Zmeul în palmă cu latura netedă în sus. Așa știa că nu i-l dădusem înapoi. Am vrut să-l arăt mamei ca dovadă că m-am descurcat. Acum aș vrea să-l vadă și să-mi spună ce crede."
		Profiles.PETRU: return _petru(data,record)
		"Fârtatul":
			if record.get("glass.brothers",-1) == 0:
				return "Am scris că am vrut să țină hotarul. Mi-a ieșit o slovă strâmbă și am vrut s-o răzuiesc. Nefârtatul a zis s-o las, că e potrivit să se vadă cât de drept scriu."
		"Nefârtatul":
			if record.get("glass.brothers",-1) == 0:
				return "Am lăsat foaia mea lângă cea a fratelui meu. Degetul lui apasă într-un colț, al meu în celălalt. Poți ridica oricare colț vrei, dacă ridici și piatra."
	return ""

static func _guide(data: Dictionary, record: Dictionary, site: String) -> String:
	if site=="glass.ledge":
		return "Eu țin licărul pe belciug. Tu treci funia pe deasupra. Dacă zice omul că-l doare mâna, oprește-te; ne strigă el când se ține iar."
	if site=="glass.signal" and not record.has("glass.luca"):
		if record.has("glass.pass_guard"):
			return "Gavril s-a ridicat. Dobra îl așteaptă jos. De aici încerc să-i trimit lumină, dar rama nu mai stă în cuie."
		return "Îl văd pe Gavril de aici. Caut un loc de unde să-l cobor fără să calc pe poliță. Dacă ajungi înaintea mea, caută belciugul."
	if record.has("glass.luca"):
		if record.has("glass.signal"):
			return "De jos, oglinda întoarsă e cât un ban. Aș vrea s-o vadă cine urcă, să știe că are și încotro coborî."
		return "Oglinda de peste spintecătură bate încă spre stâncă. Dacă o întorci spre bolniță, cine urcă o să vadă și drumul de întoarcere."
	if record.has("glass.reflection"):
		return "Un licăr care fuge pe brumă e soarele. Dacă stă în loc cât muți piciorul, e semnul meu."
	var ending := "Dacă nu-mi vezi lumina, caută adâncitura uscată de sub piatră. Acolo nu te poate lua vântul."
	match int(data.get("bronze",-1)):
		0: ending = "Când clopotul mănăstirii își pierde coada, ascultă piatra din dreapta. Pragul îi taie sunetul."
		1: ending = "Sub fag, frunza stă lipită de pământ. Acolo ai pe ce pune piciorul când nu vezi treapta."
	return "Eu am urcat cu ochii la oglindă prima oară și cu fundul la vale a doua oară. Îți vând învățătura pe gratis. "+ending

static func _keeper(record: Dictionary) -> String:
	if record.has("beyond.veta") and record.get("glass.veta",-1) in [0,1]:
		return "Și acolo pune strachina sub picur? Auzi la ea. Las s-o țină. I-am dat mereu strachina cea mai crăpată și n-a zis o vorbă. Acum pun una bună, dacă o fi să vină cineva pe ploaie."
	if record.has("valley.oath"):
		return "Am pus iar cearșafuri uscate la ferestre. Cine urcă de strajă poate să se culce aici. Cine coboară poate să se oprească și atât. De pus lemne pe foc le pun eu, dacă nu și le pun singuri."
	if record.has("glass.mine_guard") and not record.has("glass.pass_guard"):
		return "Gavril s-a așezat lângă vatră. Zice că i-am tras funia prea tare. Să se ridice și să-mi arate el, că mie îmi tremură mâinile abia acum."
	if record.has("glass.pass_guard"):
		return "Omul de pe poliță a zis să-i pun bocancii lângă pat, cu vârfurile la ușă. I-am pus cu vârfurile la sobă. Dacă-l mai trage inima să fugă, să aibă de întors și ghetele."
	return "Usc cârpele pe mâna mea, să văd câtă căldură mai țin. Când vei aduce pe cineva de pe muchie, întreabă-l dacă îl doare la călcâi ori mai sus. Hainele ude i le tai eu după ce se așază."

static func _miner(record: Dictionary) -> String:
	if record.has("glass.mine_guard"):
		if record.get("glass.nistor",-1)==0:
			return "Am uns troliul și i-am legat mânerul. Cine se adăpostește poate să iasă pe-aici, dar la sapă nu mai chem pe nimeni."
		if record.get("glass.nistor",-1)==1:
			return "Mâine pun doi oameni la numărătoare, câte unul la fiecare capăt. Plata o dau seara, de față cu amândoi. Să nu se mai creadă cineva stăpân pe ceasul altuia."
		return "Am coborât primul după ce-ai prins troliul. Am găsit un cui pe traversă și am lăsat lângă el o pană bună. Cuiva o să-i trebuiască înainte să-i trebuiască un viteaz."
	return "Ascult vântul la gura ocnei. Cât fluieră, nu te aude nici omul de la un braț de tine. Când tace, poți să pui talpa. Dacă se aude fier pe fier, lasă troliul să-și termine pasul."

static func _ilinca(data: Dictionary, record: Dictionary) -> String:
	if record.has("glass.luca"):
		return "Luca mi-a cerut să-l las să scrie singur ce-a făcut. Până termină, stau lângă el dacă mă vrea acolo. După aia pun foaia lui lângă a mea."
	var opening := "Am pus degetul pe rândul meu, să nu-l piardă vântul."
	match int(data.get("choices",{}).get("19",-1)):
		0: opening = "La ospăț mi-ai ținut marginea mânecii, să nu intre în strachină. Poți să ții și foaia așa?"
		1: opening = "Ține-mi un colț, cum mi-ai ținut foile la Sfat. Pe ăsta îl vreau întreg până ajung jos."
	var memory := "Când aburește sticla, îi văd urma degetului și-mi amintesc cum își îndoia degetul mare la lucru. Tu poate ai să vezi altceva."
	if record.get("court.watch",-1) == 1:
		memory = "Când am lăsat copiile la familii, una mi-a adus o foaie cu un deget pus în loc de semnătură. Când aburește sticla, mă uit la degete. Pe Luca l-aș cunoaște după cel mare, îndoit de la clește."
	return opening+" "+memory

static func _luca(record: Dictionary) -> String:
	if not record.has("glass.luca"): return ""
	var detail := "În luncă au păstrat foaia Radei. Mă întorc s-o îndrept pe masă, dacă s-a strâmbat."
	if record.get("copper.forge",-1) == 1:
		detail = "I-am făgăduit Radei că-i aduc turnătura. Când ajung jos, o pun întâi în palma ei."
	if record.has("glass.brothers"):
		detail += " Le-am lăsat de ales dacă vor să scrie ori să vină. Eu vreau să merg pe jos până la fierărie, să simt când începe iar lutul sub talpă."
	return "Uitasem ce rece e fierul pe partea care n-a stat la foc. Am pus mâna pe balama și am tras-o repede înapoi. După aia am pus-o iar. "+detail

static func _petru(data: Dictionary, record: Dictionary) -> String:
	var answers: Array = data.get("answers",[])
	var memory := "Mihai mi-a zis să nu trec nicio piatră pe care n-o pot trece și la întoarcere."
	if answers.size() > 0 and answers[0] == 1:
		memory = "Ileana are numele meu lângă apă. Lui Mihai îi datorez întoarcerea omului care răspunde la el."
	if record.has("glass.luca"):
		return memory+" Mă duc să-i duc înapoi frânghia. Mi-a pus semn cu ață pe ea să vadă dacă i-am ros-o."
	return memory+" Dacă se întunecă, mă găsești sub streașină. Am să fluier o dată când te aud, să știi că sunt eu."
