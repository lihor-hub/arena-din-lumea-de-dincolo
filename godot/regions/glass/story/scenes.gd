extends RefCounted
## Romanian scene text for Munții de Sticlă. page(id, data) -> {speaker, words}.
## Person pages are speech only. Inspect and encounter pages may narrate.
## lead_in pages come before a choice or board, reaction pages after the answer is saved.
## Every state read here goes through facts.gd; voices.gd enumerates the variants.

const F = preload('res://regions/glass/story/facts.gd')

const RUX := 'Ruxandra'
const DOBRA := 'Dobra'
const NISTOR := 'Nistor'
const GAVRIL := 'Gavril'
const PETRU := 'Petru, vânătorul'
const ILINCA := 'Ilinca'
const COSTEA := 'Costea'
const LUCA := 'Luca'
const FARTAT := 'Fârtatul'
const NEFARTAT := 'Nefârtatul'
const ZMEU := 'Zmeul cel Bătrân'
const PAZNIC := 'Paznicul din cioburi'

static func _say(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}

static func page(id: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	match id:
		'glass.shelter': return _say('Pâcla de pe creastă',_shelter(data))
		'glass.ruxandra': return _say(RUX,'Pâcla asta a coborât de la Piatra celor doi la Sânziene și se lasă exact unde vrea cineva să urce. În trei zile au trecut trei: un fierar cu dalta la brâu, un om care tot întoarce un ban în palmă și unul din Târg care a rămas pe poliță. Îți arăt locul ferit din dosul stâncii. Prețul meu e un nod bun la piatra cu două cuie, ca să aibă și următorul de ce se ține. Mă iei?')
		'glass.ilinca': return _say(ILINCA,'În condica de la intrare sunt două scrisuri și o singură semnătură. Dobra nu vrea s-o deschidă. Hai să vedem întâi care pat e fără nume.'+_ilinca_court(data))
		'glass.hospice': return _say('Paturile de lângă fereastră','Șapte paturi stau în rând sub ferestrele înghețate. Pe tăblii vezi o furcă, un pește, o lingură. Sub fereastră, apa a umflat lemnul în jurul unei chei scrijelite. La căpătâi, o lampă de veghe afumată pe o singură parte. Ramele de oglindă de pe stinghie încă se întorc.')
		'glass.dobra': return _say(DOBRA,'Azi pun șapte străchini la șase paturi. Pe vremuri împărțeam și șase la șapte. Una o mută cineva sub picur și eu pun alta la loc. Omul cu banul mi-a luat ieri funia de rezervă și mi-a lăsat doi gologani, ca un hoț cinstit. Te trec acum în condică. Îți las loc să semnezi la întoarcere.')
		'glass.ledger': return _say('Condica bolniței','Condica are file groase, lipite de fum. Pe fiecare rând sunt un nume, o zi și un pat. Pe unele rânduri ziua stă înaintea numelui, iar lângă cei care s-au vindecat cineva a desenat o picătură. Ultima filă cu picături e de acum paisprezece ani, din săptămâna Sânzienelor. Ilinca ține lampa.')
		'glass.veta': return _say(DOBRA,'Dobra pune a șaptea strachină pe masă, cu lingura întoarsă, cum face în fiecare seară. Se uită la condica din mâna ta, apoi la ușă. „Dacă e ceva acolo, vreau să știu. Dacă nu e, să nu-mi spui că e.”')
		'glass.reflection': return _say('Luciul stâncii',_reflection(data))
		'glass.keepsake': return _say(ILINCA,'Ascultă. Dacă mâine sus îți ia muntele ceva, țin eu minte în locul tău. Dar nu pot ține tot, am o singură mână care scrie. Spune-mi un lucru. Unul singur. Pe ăla ți-l dau înapoi când n-o să mai știi încotro te duci.')
		'glass.ascent': return _say('Podul cu șipci roșii',_ascent(data))
		'glass.pass_guard': return _say('Omul de pe poliță','Pe o poliță cât o masă stă un om cu spatele lipit de sticlă și cu ochii închiși. Lângă el, două umbre în cizmele lui se plimbă grăbite pe muchie. „Nu coborî după mine!” strigă omul. „Cioburile au cizmele mele și știu scurtătura, da’ nu știu să facă un nod. Dă-mi capătul frânghiei, întinde-l la belciug și mă ridic eu.”')
		'glass.cairn': return _say('Momâia din vânt',_cairn(data))
		'glass.guardian': return _say(PAZNIC,'În platoșa de cioburi se vede un om care ține ușa bolniței. Întinde mâna spre prag, iar în fiecare ciob mâna îi ajunge în alt loc. „Am stat de pază cât i-au strigat pe nume. Pe ultimul nu l-am auzit. Îmi mai arăți o dată spre cine să mă uit?”')
		'glass.nistor': return _say(NISTOR,'Aici a fost ocna Zmeului. Mâinile intrau dimineața și ieșeau seara, iar el plătea în aramă și sticlă. Tata a intrat într-o dimineață de foamete și n-a mai ieșit nimeni din schimbul lui. De atunci satele n-au mai dat mâini, au dat nume. Eu zic să redeschidem ocna, cu plată și cu cineva care numără la ieșire. Tu ce zici?')
		'glass.mine_guard': return _say('Galeria tăiată de vânt','Un ciocan bate în gol la capătul șinei. Sub el, pana de bronz a troliului a intrat strâmb. Pe traversă e o cocă mică de pâine, pusă cu coaja în sus să nu tragă apă, și doi sâmburi de pară. Urma cu ciocan lovește drept înainte, ca un om care n-a aflat că s-a terminat schimbul.')
		'glass.shift', 'glass.tally': return _say('Tabla schimburilor','La răsuflătoarea ocnei, pe o tablă de fag înnegrită, stau rânduri de cuie de lemn. Fiecare rând e o zi, fiecare cui e o mână. Cuiele intrau în stânga dimineața și treceau în dreapta seara. Peste toate rândurile, de sus până jos, e bătut un cui de fier.')
		'glass.luca': return _say(LUCA,'Am rămas să o văd cum se ceartă cu suveica. Dacă pun mâna pe ea, sticla o ia de la capăt. Îmi arăți cum scotea firul? Dacă lumina ajunge până la mine, las rama din mână și ies singur. '+_luca_forge(r))
		'glass.costea': return _say(COSTEA,'Oglinda asta ia ce-i dai. Dobra zice că oamenii coboară goi. Eu vreau să trec fără un singur lucru: ce i-am făcut lui Luca. Nu cer să mă ierte nimeni. Cer să nu-l duc la mama, când o să mă ia de mână.')
		'glass.brothers': return _say(ILINCA,'Alege cui îi dați întâi cuvântul. Dacă lăsați foile, fiecare casă poate scrie pe margine, chiar și cea care nu trece pragul. Dacă veniți la masă, cei uitați vă pot opri din vorbă și întreba cine le dă anii înapoi.')
		'glass.gavril': return _say(GAVRIL,_gavril(r))
		'glass.petru': return _say(PETRU,_petru(data))
		'glass.signal': return _say('Oglinda de peste spintecătură',_signal(r))
		'glass.lamp': return _say(DOBRA,_lamp(r))
	return {}

## Earned or lane-dependent answers. Empty means every choice shows.
static func prompts(id: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	var ready := F.bouts_ready()
	match id:
		'glass.keepsake':
			return {0:'Drumul înapoi spre casă',1:'Fața lui Luca de la fierărie',2:'Ziua nunții noastre' if F.married(data) else 'Promisiunea noastră'}
		'glass.pass_guard':
			var out := {0:'Coboară la poliță   ·   Enter'} if ready else {1:'Întinde frânghia la belciug'}
			if F.guided(r): out[2]='Ruxandra îi ține lumina'
			return out
		'glass.mine_guard':
			var out := {0:'Coboară la troliu   ·   Enter'} if ready else {1:'Bate pana în troliu'}
			out[2]='Nistor ține troliul'
			return out
		'glass.guardian':
			var out := {0:'Înfruntă paznicul   ·   Enter'} if ready else {1:'Întoarce lumina la prag'}
			if r.has('glass.ledger'): out[2]='Spune-i numele Vetei'
			return out
		'glass.brothers':
			return {0:'Cere socoteala în două foi',1:'Cheamă-i la masa celor uitați'}
	return {}

static func lead_in(id: String, data: Dictionary) -> Array:
	var r := F.events(data)
	match id:
		'glass.ruxandra':
			return [_say(RUX,'Trei licăriri și încă una. Așa răspunde oglinda de la bolniță când vine cineva înapoi. Ruxandra mă cheamă. Am învățat semnul după ce mi-am rupt două coaste; pe întuneric toate acoperișurile seamănă.')]
		'glass.ilinca':
			return [_say(ILINCA,_ilinca_open(data))]
		'glass.dobra':
			var rux := ' Ruxandra își ia plata în noduri. La cântarul meu nu cântăresc nimic, dar când viscolește, cântăresc cât un om.' if F.guided(r) else ' Ruxandra zice că n-ai luat-o. Bine. Tot urcă, ce-i drept, că așa e ea.'
			return [_say(DOBRA,'Mănâncă întâi. Zeama e de urzici și de ce-a mai rămas. N-a murit nimeni de ea. Au murit de altele.'+rux)]
		'glass.reflection':
			return [
				_say(FARTAT,'Nu te uita în luciu. Cine se uită urcă, iar cine urcă își lasă jumătate din drum în sticlă. Am pus pâcla ca satele să numere mai puțini plecați.'),
				_say(NEFARTAT,'Frate-meu pune pâcla. Eu pun vântul. Uită-te repede, cât ține rafala, și ține minte pe cine vezi.'),
			]
		'glass.keepsake':
			if F.guided(r):
				return [
					_say(RUX,'Dobra, zeama asta ar scula și un mort din pat.'),
					_say(DOBRA,'De-aia ți-o dau a doua oară. Mănâncă și taci, că te aud de la vatră cum socotești ce-mi datorezi.'),
				]
			return [_say(DOBRA,'Mai pune un lemn. Nu prea mare. Muntele vede focul și vine să se încălzească, iar eu n-am strachină și pentru el.')]
		'glass.nistor':
			return [_say(NISTOR,'Stai. Ascultă. Când fluieră ocna, nu te aude nici omul de lângă tine. Când tace, poți pune talpa. Acum tace. Nistor mă cheamă. Omul cu banul a intrat ieri pe aici. Zicea că știe drumul de la Zmeu și mânca pere ca la nuntă.')]
		'glass.tally':
			return [_say(NISTOR,'Te-am văzut pe corn. Ai trecut pe lângă ocnă fără să intri. Nistor mă cheamă. Vino măcar la tablă, să știi ce i-ai cerut muntelui și ce i-a cerut el tatei.')]
		'glass.luca':
			return [
				_say(ILINCA,'Ia foaia. '+_keepsake_back(data)+' Dacă mai șovăi, te uiți aici. Cu Luca o să ținem minte în doi.'),
				_say(COSTEA,'Am încercat toată noaptea. Când îi întind mâna, sticla mi-o arată pe a lui, întinsă spre altcineva. Eu stau aici, că n-am unde mă duce până nu termin cu oglinda.'),
			]
		'glass.costea':
			return [
				_say(COSTEA,_costea_arrival(data)),
				_say(LUCA,'Costea. Tu m-ai pus în lanț la pod, să tacă clopotele o noapte.'),
				_say(COSTEA,'Eu. Pentru un ban și pentru o noapte fără clopote. Credeam că o noapte ajunge ca s-o aduc pe mama înapoi. L-am pus pe Luca la mijloc fără să-l întreb.'),
			]
		'glass.brothers':
			return [
				_say(FARTAT,_fartat(data)),
				_say(NEFARTAT,_nefartat(data)),
				_say(FARTAT,'Vrei să batem la ușa fiecăruia? Eu pot ține o noapte la hotar. Mi-e teamă de a doua, când vor crede că stau și dacă nu vin.'),
				_say(NEFARTAT,'Atunci să ni se ceară și nouă un schimb, cu ceas și capăt. Dar întâi stai jos lângă omul pe care l-ai pus în locul tău. Dacă mă întrerupe, tac cât are el de vorbit.'),
				_say(ILINCA,_ilinca_brothers(data)),
			]
		'glass.gavril':
			if F.gavril(r)=='locals':
				return [_say(GAVRIL,'Ruxandra a coborât la mine cu oglinda, iar Dobra a ținut funia de jos, cât erai tu în ocnă. Două femei și o funie. Mi-e rușine și mi-e bine. Gavril mă cheamă, din Târg.')]
		'glass.lamp':
			return [_say(DOBRA,_lamp_veta(r))]
	return []

static func reaction(id: String, answer: int, data: Dictionary) -> Array:
	var r := F.events(data)
	match id:
		'glass.ruxandra':
			if answer==0: return [_say(RUX,'Bun. La piatra cu două cuie îmi lași un nod pentru următorul. Dacă ții la coastele tale, pe lângă troliu mergi pe după stâncă. Intră la Dobra și nu-i lăuda zeama, că-ți mai pune.')]
			return [_say(RUX,'Cum vrei. Eu tot urc diseară, că omul de pe poliță n-are pe nimeni. Dacă-mi vezi lumina, n-o lua drept îndemn. E doar lumină. Intră la Dobra și spune-i că n-am venit, să nu-mi pună strachină.')]
		'glass.hospice':
			return [_say(ILINCA,'„Șapte bolnavi, șase străchini. A șaptea ține ploaia.” Scrisul de pe tăblie nu e al Dobrei. Dobra apasă de rupe lemnul. Asta abia l-a zgâriat, ca o mână care nu voia să deranjeze.')]
		'glass.ledger':
			return [_say(ILINCA,'Veta. Paisprezece ani. Cheia de lângă rând e aceeași ca pe marginea pomelnicului din Târg, la numele răzuit. Și-a scris numele întors. Poate să nu-l vadă Dobra. Poate ca noi să-l găsim.')]
		'glass.veta':
			match answer:
				0: return [
					_say(DOBRA,'Veta. Scrisul ăsta îl știu. L-am îndreptat de o mie de ori, că punea ziua întâi. Pe ea n-o țin minte. Țin minte că mă certam cu cineva pentru zi și nume. Eram două. Asta-i tot.'),
					_say(DOBRA,'Luați funia Vetei din cufăr. E mai scurtă cu un cot, a tăiat-o cineva pentru un copil. Urcați, dacă tot urcați. Întoarceți-vă pe la mine, să vă scriu cum se cuvine: ziua întâi.'),
				]
				1: return [
					_say(DOBRA,'Veta. Sună ca numele unei femei de la Șaua Spartă. Nu-mi spune nimic și-mi spune prea mult. Mai zi-l o dată, mai rar.'),
					_say(DOBRA,'Luați pâinea asta pentru drum. Funia n-o dau, mi-e frică s-o duceți după ea. Aprind lampa la fereastră până vă întoarceți. Nu de dor. Așa, ca să fie.'),
				]
			return [
				_say(DOBRA,'Bine. Pun strachina și n-o întreb nimic pe nimeni. Patruzeci de ani am trăit cu ce-am avut. Mai trăiesc și-o seară.'),
				_say(ILINCA,'Eu am scris rândul. Dacă ți-l cere vreodată, e la mine. Dacă nu-l cere, rămâne tot la mine.'),
			]
		'glass.reflection':
			if F.guided(r): return [_say(RUX,'Oglinda lui Luca e sus, sub muchie. De aici pare aproape. De acolo nu se mai vede drumul înapoi, de-asta vând întoarceri. Hai la pod, cât ține vântul.')]
			return [_say(ILINCA,'Am scris ce s-a văzut, în ordinea în care s-a văzut. Dacă mai sus îți spun că Luca ridica mâna, să mă crezi pe mine, nu muntelui. Hai la pod, cât ține vântul.')]
		'glass.keepsake':
			match answer:
				0: return [_say(ILINCA,'Drumul. Bine. Pod, fierărie, piață, cătun și iar pod. L-am scris ca pe o rugăciune, să-l pot spune și cu ochii închiși. Acum culcă-te. Pe mine nu mă lasă cărbunele.')]
				1: return [_say(ILINCA,'Fața lui. Bine. Sprânceana stângă arsă de la cuptor, degetul mare îndoit de clește și felul în care râde numai cu jumătate de gură. Pe asta o scriu mare.')]
			if F.married(data): return [_say(ILINCA,'Ziua nunții. Luca a tras primul clopot și s-a încurcat în funie. Tu ai râs și mi-ai vărsat vinul pe mânecă. Asta o scriu cu cerneală, nu cu cărbune.')]
			return [_say(ILINCA,'Ce ne-am promis. Eu îi învăț pe copii slovele hotarului, iar tu îi aduci acasă când se rătăcesc. Asta o scriu cu cerneală, nu cu cărbune.')]
		'glass.ascent':
			return [_say(ILINCA,'Ai găsit urma, acolo unde nu se mai vedea nimic. '+_keepsake_back(data)+(' Funia e legată la corn. La întoarcere o găsim.' if answer==0 else ' Ieșirea din ocnă e însemnată cu var. La întoarcere o găsim.'))]
		'glass.pass_guard':
			var first := ''
			match answer:
				0: first='Gavril. Gavril mă cheamă, și umbrele alea purtau cizmele mele. Le-ai culcat cu fața în brumă. Bine-ai făcut, că eu nu-mi puteam lovi cizmele.'
				1: first='Gavril mă cheamă. Am încă două picioare, le-am numărat. Am stat aici o zi și-o noapte, cu numele sub limbă, să-l am dacă trece cineva.'
				_: first='Ruxandra a ținut lumina, tu ai prins frânghia. Gavril mă cheamă. Îi datorez o pereche de cizme. Ale mele zice că nu le vrea; ar umbla umbrele duse de nas după ea.'
			return [_say(GAVRIL,first),_say(GAVRIL,_gavril_sima(data))]
		'glass.cairn':
			return [_say(ILINCA,_cairn_coin(data))]
		'glass.guardian':
			match answer:
				0: return [_say(ILINCA,'Din tocul ușii a căzut un zăvor de lemn. L-am pus lângă prag, la îndemâna oricui. Paznicul n-a mai apucat să audă numele. Măcar ușa nu mai e a nimănui.')]
				1: return [_say(PAZNIC,'Am prins clanța. O las descuiată. Au să bată și mâine, și n-o să mai fie nimeni de pază să nu audă.')]
			return [
				_say(PAZNIC,'Veta. Ea ieșea ultima și-mi zicea să nu mai stau în vânt. N-am auzit-o atunci, că n-a mai strigat-o nimeni. Acum am auzit. Pot să las ușa.'),
				_say(ILINCA,'Am scris și ce a zis el. Dobra o să vrea să știe că o aștepta cineva la ușă.' if F.veta_known(r) else 'Am scris și ce a zis el. Pun foaia lângă rândul din condică. Dobrei i-o dau când mi-o cere.'),
			]
		'glass.nistor':
			if answer==0: return [_say(NISTOR,'Închisă. Așa zice și Dobra. Voi, cei de jos, vă temeți de o gaură în munte și nu vă temeți de un clopot. Bine. Azi țin troliul pentru tine. Mâine îl ung și-l las.')]
			return [_say(NISTOR,'Cu ceas și cu plată. Și cu cineva care numără la ieșire, nu la intrare. Asta n-a făcut Zmeul. Hai la troliu. Dacă se aude fier pe fier, lasă-l să-și termine pasul.')]
		'glass.mine_guard':
			match answer:
				0: return [_say(NISTOR,'Ciocanul a rămas în șină. Era al lui Ilie Chiorul, din schimbul tatii. Urma lui bătea și acum ce bătea atunci. Pâinea e a Dobrei, sâmburii sunt ai omului cu banul. Pe-aici a urcat.')]
				1: return [_say(NISTOR,'Pana a intrat drept. Troliul ține. Ciocanul s-a lăsat odată cu platforma, de parcă și-ar fi terminat schimbul. Pâinea e a Dobrei, sâmburii sunt ai omului cu banul. Pe-aici a urcat.')]
			return [_say(NISTOR,'Am ținut greutatea și tu ai tras. În somn țineam și pentru tata, dar la capătul celălalt nu se mișca nimic. Sâmburii sunt ai omului cu banul. Pe-aici a urcat.')]
		'glass.shift', 'glass.tally':
			var nistor := 'Doisprezece. Tata și încă unsprezece. Am crescut cu povestea că Zmeul i-a mâncat. El zice că i-a ținut. Nu știu ce-i mai rău.'
			if answer==0 and F.answer(r,'glass.nistor')==1: nistor+=' Când o redeschidem, numărăm la ieșire. Cu voce tare.'
			return [_say(NISTOR,nistor),_say(ILINCA,'Am copiat tabla, cu cuie cu tot. Un clopot care ia un nume la șapte ani, în locul a doisprezece oameni într-o dimineață. Așa s-a socotit atunci. Să vedem dacă frații mai socotesc la fel.')]
		'glass.luca':
			return [_say(LUCA,_luca_mistake(r)),_say(LUCA,_luca_toll(data)),_say(ILINCA,_luca_ilinca(r))]
		'glass.costea':
			match answer:
				0: return [
					_say(COSTEA,'Să-l duc. Ușor de zis pentru cine nu-l cară.'),
					_say(LUCA,'Cară-l cu mine o bucată de drum. Știu cât cântărește. Am stat în lanțul ăla o noapte întreagă.'),
					_say(COSTEA,'Bine. Îl duc. Dacă mama îmi dă drumul la mână, măcar să știe de ce.'),
				]
				1: return [
					_say(COSTEA,'Am pus palma. Sticla mi-a arătat sacul, drumul și banul. Apoi mi-a arătat aceeași noapte din ochii lui Luca și n-a luat nimic.'),
					_say(LUCA,'Nu poate lua ce mai ține minte altcineva. Eu nu uit, Costea. Și nici n-o să te las să uiți singur.'),
					_say(COSTEA,'Atunci îl duc. N-am încotro. Poate că așa e drept.'),
				]
			return [
				_say(ILINCA,'Spune-mi și scriu. Nu-ți scriu iertarea, nu-i a mea. Îți scriu ce-ai făcut și în ce zi a fost. Numele de la capăt îl pui tu.'),
				_say(COSTEA,'Gata. Ține tu foaia până la poarta mamei. Acolo mi-o dai și i-o citesc eu, cu gura mea. Dacă mă împiedic la vreun cuvânt, nu mă ajuta.'),
			]
		'glass.brothers':
			var words := 'Scriem când am bătut cuiul și cine l-a ținut. Pune pe margine unde ne găsește lumea, dacă are întrebări.' if answer==0 else 'Vin și stau la masă până răspund oamenilor. Frate-meu poate să ducă pâinea. S-o taie de pe acum, că la masă o să aibă de ascultat.'
			return [
				_say(NEFARTAT,words),
				_say(LUCA,'Mă întorc la fierărie să-i spun lui Manea ce-am ars și ce-am putut scoate din foc. Costea a luat-o înainte. Dacă dai de el acolo, spune-i că-i țin partea cât spune adevărul.'),
				_say(ILINCA,'Îți las foaia cu urma de pe munte. Eu duc o copie la jude, pe drumul de jos. Dacă mă cauți, acolo mă găsești. Pe drum am să trec și pe la Dobra.'),
			]
		'glass.signal':
			if F.guided(r): return [_say(RUX,'Acum se vede drumul și din vale. Fârtatul n-o să se bucure. Nici nu trebuie. Cine urcă de-acum știe pe unde se întoarce.')]
			return [_say(ILINCA,'Trei și una. Ruxandra mi-a spus aseară semnul: „Vine cineva înapoi.” Dobra a răspuns. Deci ne așteaptă.')]
	return []

# --- Pieces -------------------------------------------------------------------

static func _shelter(data: Dictionary) -> String:
	var words := 'Pâcla e atât de deasă că îți vezi mâna abia când atinge piatra. Sus, o lumină mică se aprinde și se stinge de trei ori, apoi încă o dată. Cineva semnalizează cu o oglindă spre un acoperiș de șindrilă: Bolnița Sfântului Ilie.'
	match int(data.get('bronze',-1)):
		0: words+=' Clopotul maicii starețe bate jos, cu bronzul din fag în glas. Ecoul se rupe spre dreapta, pe lângă zid. Acolo e treapta pe care a urcat Luca.'
		1: words+=' Pe sub ramurile fagului crescut la loc, aerul stă locului. Sub frunze vezi o treaptă ferită de brumă și urma unei tălpi de fierar.'
		_: words+=' Pui palma pe piatră și încerci fiecare muchie cu piciorul. Pâcla lasă la vedere o treaptă cu urma unei tălpi de fierar.'
	return words

static func _ilinca_open(data: Dictionary) -> String:
	var open := 'Ți-am păstrat locul de lângă sobă. Nu te mira că am ajuns înaintea ta: tu te-ai oprit la fiecare piatră să întrebi de Luca.' if F.married(data) else 'Am urcat înaintea ta. Tu te-ai oprit la fiecare piatră să întrebi de Luca, iar eu am avut de scris.'
	open+=' Muntele ia din ce nu scrii. Întâi drumul, apoi de ce ai plecat.'
	match F.copper(data).get('plate',''):
		'sluice': return open+' Te încerc: ce-a rămas în stăvilar? Nu știi. Placa lui Achim, iar Lina a tras semnul de var. Am scris-o de două ori.'
		'bell': return open+' Te încerc: unde a sunat placa? La Clopotul Învoielii. Oana pune cana cu toarta spre ușă și nu știe pentru cine. Pe dosul copiei am scris ce-am citit pe răboj: Achim.'
		'melted': return open+' Te încerc: ce s-a făcut din placă? Nu știi. Metal pentru case, iar Oana a măsurat pragul cel nou cu piciorul. Am scris-o de două ori.'
		'tongue': return open+' Te încerc: ce bate la luncă? Nu știi. Limba de strajă a lui Luca: schimbul, nu plata. Am scris-o de două ori.'
	return open+' Te încerc: ce-ai găsit pe potecă, la turnătorie? Nu știi. Dalta lui Luca. Am scris-o pe dosul copiei.'

static func _ilinca_court(data: Dictionary) -> String:
	match F.court(data).get('ilinca',''):
		'father': return ' Pe tata l-am coborât singură din clopotniță. Pe tine te las să urci, dar îmi spui pe unde.'
		'apart': return ' La Sfat n-am stat lângă tine. Aici stau, fiindcă aici scriu eu și nu-mi cere nimeni socoteală.'
		'breaks': return ' Am jurat că rup pana dacă ajunge vreodată la mine. Cărbunele ăsta nu-l rup. Cu el scriu ce văd, nu ce mi se spune.'
	return ' Copiile pomelnicului sunt aici, legate cu sfoară. Sus vreau să văd unde se duc numele după ce le uităm.'

static func _reflection(data: Dictionary) -> String:
	var words := 'Vântul rupe pâcla. O fată izbește cu palma în suveica blocată, apoi o scoate cu grijă. Pe stinghia războiului lucește numele de pe pânza din cătun: Mărioara. Din cealaltă oglindă Luca ridică mâna, dar palma i se oprește în luciu.'
	match F.copper(data).get('plate',''):
		'sluice': words+=' Pe rama lui se usucă o urmă albă: semnul Linei că stăvilarul ține.'
		'bell': words+=' Pe sticla lui rămâne urma palmei lui Achim. Luca se uită la ea și nu știe ce să întrebe.'
		'melted': words+=' În dosul luciului crește o casă cu prag nou. Oana îl măsoară cu piciorul.'
		'tongue': words+=' Din luncă vine o bătaie scurtă. Luca nu-și retrage palma: e schimbul străjii, nu plata.'
	return words

static func _ascent(data: Dictionary) -> String:
	var words := 'De la podul cu șipci roșii pornesc două drumuri spre oglinda lui Luca. Pe cornul de piatră vântul rupe pâcla, iar un om din Târg stă pe o poliță. Pe dosul muntelui intri pe la troliul ocnei, pe unde a trecut omul cu banul. Pe corn lași funia legată sus. Prin ocnă îți însemnezi ieșirea. Niciun drum nu iartă un pas grăbit.'
	match int(data.get('bronze',-1)):
		0: words+=' La primul răgaz, clopotul mănăstirii se aude peste gheață.'
		1: words+=' În dosul stâncii, unde nu se zbate frunza de fag, e adăpost.'
	return words

static func _keepsake_back(data: Dictionary) -> String:
	match F.keepsake(F.events(data)):
		'home': return 'Pod, fierărie, piață, cătun și iar pod. Spune după mine.'
		'luca': return 'Sprânceana arsă, degetul îndoit, jumătate de zâmbet. Așa arată cel după care urcăm.'
		'bond':
			if F.married(data): return 'Luca s-a încurcat în funie și tu mi-ai vărsat vinul pe mânecă. Ține-te de asta.'
			return 'Eu învăț copiii slovele, tu îi aduci acasă. Hai, că nu ești copil.'
	return 'Respiră. Sunt aici.'

static func _gavril_sima(data: Dictionary) -> String:
	var copy := 'Pe copiile pomelnicului'
	match F.court(data).get('copies_public',null):
		true: copy='Pe copia pusă în piață'
		false: copy='Pe copia adusă familiei noastre'
	return 'Am venit din Târg după copii. '+copy+' am găsit un nume scris de mâna mea, lângă socotelile prăvăliei: Sima. Am avut un frate, se vede. Nu știu cum îi stătea părul. Am vrut să-l văd în oglindă și m-a apucat frica de sus. Mă duc la Dobra. Mâine încerc iar, pe jos, încet.'

static func _cairn(data: Dictionary) -> String:
	var words := 'O momâie de pietre cu o cămașă veche pe un băț. În vârf, cineva a pus un ban de aramă cu solzi, cu fața netedă în sus. Sub el, scrijelit cu un cui: „Mamă, am plătit.”'
	if F.petru_marks(data): words+=' Mai jos, pe o lespede, semnul de vânător al lui Petru: un corn de cerb, o săgeată spre stânga și trei crestături. „Pentru Mihai: pe aici nu.”'
	else: words+=' Vântul a întors cămașa spre stânga, unde muchia se lățește.'
	return words

static func _cairn_coin(data: Dictionary) -> String:
	var seen := 'Semnul ăsta l-am văzut pe bani la Sfat, când Costea a vorbit de vama Zmeului.' if F.court(data).has('pen') else 'Banul ăsta e de la Zmeu. Costea îl purta la el de când l-am văzut prima oară.'
	return seen+' Zmeul i-l lăsa în palmă cu fața netedă în sus, ca să știe că nu i l-a dat înapoi. Acum l-a lăsat el aici. Ori nu mai vrea să fie plătit, ori vrea să-l vadă cineva.'

static func _luca_forge(r: Dictionary) -> String:
	if F.answer(r,'copper.forge')==1: return 'Ai păstrat turnătura. Când ies, o duc Radei eu însumi. Ea știe ce se mai poate scoate din ea.'
	return 'I-ai salvat foaia Radei. Mărioara m-ar fi pus s-o duc eu înapoi.'

static func _luca_mistake(r: Dictionary) -> String:
	var words := 'Am pus foaia cu nume peste foc ca să torn o limbă care să nu cheme pe nimeni. Am crezut că, dacă ard numele, clopotul n-are pe cine chema. Greșeala e a mea, nu a lui Șerban și nu a focului.'
	if F.answer(r,'copper.forge')==1: return words+' Tu mi-ai păstrat turnătura. O duc Radei, s-o judece ea.'
	return words+' Tu ai scos foaia din foc. Bine ai făcut.'

static func _luca_toll(data: Dictionary) -> String:
	var c := F.copper(data)
	var name := 'Când a bătut clopotul la Sânziene, am uitat-o și eu. Aici am învățat-o din nou: Mărioara, scria pe război. Mi-e frică s-o uit iar, jos.'
	if c.get('border_paid',false): return name+' La luncă a mai plătit cineva. N-am vrut să fiu eu și n-am vrut să fie el. Nu știu cum să trăiesc cu asta.'
	if c.get('watch_tongue',false): return name+' La luncă bate limba mea de strajă. Măcar o dată am turnat ceva care cheamă oameni, nu-i ia.'
	return name+' Dacă satul mai cere un nume, am unul. Nu mă privi așa, nu l-am dat încă.'

static func _luca_ilinca(r: Dictionary) -> String:
	if F.keepsake(r)=='luca': return 'Sprânceana arsă, degetul îndoit. Ți-am scris fața, Luca, aseară, ca să nu ți-o uite cine a urcat după tine. Spune-mi ce ții minte despre ea și scriu și asta.'
	return 'Spune-mi ce ții minte despre ea și scriu. Eu nu uit ce scriu. Când îți scapă, citești.'

static func _costea_arrival(data: Dictionary) -> String:
	var r := F.events(data)
	var arrival := 'Am auzit numele mamei la Sfat și am plecat după Luca.' if r.has('court.verdict') else 'Am auzit numele mamei când Ilinca a scos pomelnicul la lumină. Am venit pe urmele lui Luca.'
	var bond := ''
	match int(data.get('decisions',{}).get('15',-1)):
		0: bond=' Sfatul m-a lăsat în chezășia ta. Am de dat socoteală și când cobor.'
		1: bond=' Mi-au dat drumul de la pietre. Ispășirea nu se termină aici.'
	return arrival+' Smaranda. Dincolo de oglinda asta e ulița unde a ajuns.'+bond

static func _fartat(data: Dictionary) -> String:
	var words := 'În iarna foametei au intrat doisprezece la Zmeu și n-a ieșit niciunul. Eu am bătut cuiul de fier. Am zis: un nume la șapte ani, în loc de doisprezece într-o dimineață.'
	if F.shift_read(F.events(data)): return words+' Ai văzut tabla. Arată pe ea și câte răspunsuri am cerut. Niciunul.'
	return words+' M-am uitat la casele cu lumină. Mi-a fost la îndemână să socotesc un om pe care încă nu-l luase nimeni.'

static func _nefartat(data: Dictionary) -> String:
	var r := F.events(data)
	var words := 'Când frate-meu a dat din cap, am tăcut și am ținut cuiul cu cealaltă mână. Vântul l-am trimis eu, să vadă fiecare pe cine a pierdut.'
	if F.answer(r,'glass.guardian')==2: return words+' Paznicul a auzit în sfârșit un nume. Veta. Dacă ar fi avut cine să-l strige atunci, poate ne-am fi auzit și noi mai bine.'
	if F.veta_known(r): return words+' Dobra a aflat de Veta. Pune strachina și acum, dar o pune știind.'
	if F.answer(r,'glass.costea')==2: return words+' Costea are mărturia scrisă. O citește cu gura lui, la poarta mamei.'
	if F.copper(data).get('achim_taken',false): return words+' La capătul gârlei vine un căruțaș cu un lemn la brâu. Lui i-am rămas dator primul.'
	return words+' Gavril caută un frate pe nume Sima. Sus, la mine, numele se aud mai bine decât fețele.'

static func _ilinca_brothers(data: Dictionary) -> String:
	var words := 'Eu scriu ce spuneți amândoi, cu gura voastră, nu ce ar fi trebuit să spuneți.'
	if F.court(data).get('ilinca','')=='breaks': return words+' Am jurat să rup pana. Pe voi nu vă rup. Vă scriu.'
	if F.answer(F.events(data),'glass.nistor')==1: return words+' Și scriu că Nistor vrea ocna deschisă, cu ceas și cu plată. Să audă și Zmeul.'
	return words+' Și scriu cine a stat la masă și cine a tăcut.'

static func _gavril(r: Dictionary) -> String:
	var words := 'Socoteam în doi, se vede: o coloană pentru ce dăm, una pentru ce primim. A doua e scrisă de altă mână, cu cifre rotunde, ca niște covrigi. Sima. Mâine o duc la oglindă. Dacă nu-l văd, măcar am văzut cum scria.'
	if F.gavril(r)=='locals': return words+' Și i-am făgăduit Ruxandrei cizme noi. Le găsesc eu, într-o zi.'
	return 'Dobra mi-a pus bocancii lângă pat, cu vârfurile spre sobă, să am de întors și ghetele dacă mă trage inima la fugă. '+words

static func _petru(data: Dictionary) -> String:
	var words := 'Mihai mi-a zis să nu trec nicio piatră pe care n-o pot trece și la întoarcere. De-asta am urcat după tine: să-ți arăt pietrele de întoarcere.'
	var answers: Array = data.get('answers',[])
	if answers.size()>0 and answers[0]==1: words='Ileana are numele meu lângă apă. Lui Mihai îi datorez întoarcerea omului care răspunde la el. De-asta am urcat după tine: să-ți arăt pietrele de întoarcere.'
	return words+' Pe corn am lăsat semne de vânător de când eram tânăr. Cornul de cerb înseamnă „pe aici nu”. Dacă-l vezi, ocolește. Dacă nu-l vezi, uită-te în urmă și caută-l.'

static func _signal(r: Dictionary) -> String:
	var words := ''
	if not r.has('glass.guardian'): words='Paznicul din cioburi stă cu spatele la tine, cu ochii pe ușa bolniței. Nu te oprește: n-ai venit pe la ușă. '
	if F.guided(r): return words+'Ruxandra ajunge înaintea ta la oglinda spartă. Scoate din traistă o ramă nouă, o șterge de brumă și o întoarce spre bolniță. Jos, în fereastra Dobrei, se aprinde o lumină și se stinge de trei ori, apoi încă o dată.'
	return words+'Oglinda de semn e crăpată în trei. Potrivești cioburile în rama veche și o întorci spre bolniță. După o vreme, cineva răspunde de jos cu o lampă la fereastră: trei licăriri, apoi una.'

static func _lamp_veta(r: Dictionary) -> String:
	if F.answer(r,'glass.guardian')==2 and F.veta_known(r): return 'Ilinca mi-a citit ce-a zis paznicul. O aștepta cineva la ușă. Nu mi-o amintesc nici acum, dar știu că n-a ieșit pe ușă singură. Asta-i ceva.'
	match F.answer(r,'glass.veta'):
		0: return 'Am pus a șaptea strachină cu lingura întoarsă, cum o punea ea, zice condica. Acum știu pentru cine o pun, și tot n-o văd. Mănânc din a mea mai încet.'
		1: return 'Am zis numele de o sută de ori la lampă. Veta. Sună tot străin. Dar lampa a ars toată noaptea și n-am stins-o.'
	return 'Strachina e la locul ei. Ilinca zice că are un rând pentru mine, dacă-l cer. Încă nu-l cer. Poate la iarnă, când e liniște.'

static func _lamp(r: Dictionary) -> String:
	var words := ''
	if r.has('glass.signal'): words='Am văzut lumina de pe muchie. Trei și una. Așa se semnaliza pe vremuri că vine cineva înapoi. '
	if F.gavril(r)!='': words+='Gavril doarme în patul de la ușă și vorbește prin somn cu unul Sima. '
	if F.answer(r,'glass.veta')==0: return words+'Ai un loc lăsat la întoarcere. Pune ziua și apoi numele, cum făcea Veta.'
	return words+'Ai un loc lăsat la întoarcere. Semnează lângă numele pe care ți l-am scris când ai venit.'
