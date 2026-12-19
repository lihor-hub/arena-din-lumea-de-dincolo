extends RefCounted
## Romanian scene text for Târgul cu ziduri. page(id, data) -> {speaker, words}.
## Every state read here is listed per event in voices.gd DEPS; keep them in step.
## Person pages are speech only. Inspect and encounter pages may narrate.

const F = preload('res://regions/court/story/facts.gd')
## First-year facts (wreath, side arcs, mountain, forest), quoted only when that save made them.
const Tale = preload('res://tale.gd')

static func page(id: String, d: Dictionary) -> Dictionary:
	match id:
		'court.guard': return _say('Străjerul Dinu',_guard(d))
		'court.crier': return _say('Marin, băiatul de poartă',_crier(d))
		'court.pie': return _say('Anica, brutăreasa','Ia plăcinta cu vișine, că de când o coc n-o cere nimeni. Bărbatu-meu zice că-i de pomană. Eu zic că-i pentru cineva care râdea cu gura plină de sâmburi. Și uite ce-am găsit în ladă: o cruciuliță, deși n-am fini. Pe asta ține-o deoparte de plăcintă.')
		'court.mircea': return _say('Voievodul Mircea',_mircea(d))
		'court.costea': return _say('Costea',_costea(d))
		'court.register': return _say('Pomelnicul tăcut','„Clopotul Vieții, la conac. Al Morții, în cetate. Al Învoielii, în sat.” Dedesubt, anii de plată, câte unul la șapte ani. Lângă fiecare, un nume răzuit cu briciul și, pe margine, un semn mic: un fus, o cheie, un ciocan, un ulcior. Un an n-are nume, doar scrisul lui Mircea: „N-am scris. A ales clopotul.” Ultimul rând e întreg: „Mărioara, copila Sandei.” Cerneala e de ieri.')
		'court.stroe': return _say('Banul Stroe',_stroe(d))
		'court.postern': return _say('Poarta mică','Ilinca strânge pomelnicul la piept. Unchiul ei a trimis doi străjeri după el, iar ea vrea să-l scoată pe poarta mică, spre biserică. În prag stau unul cu zale și unul cu hanger. Nu sunt răi. Au primit o poruncă și le e frică de ea. Te poți bate cu ei sau îi poți face să lase armele jos. Oricum ar fi, Stroe va afla cum s-a deschis poarta.')
		'court.font': return _say('Cartea de botez',_font(d))
		'court.cradle': return _say('Leagănul din casa lui Dinu','Leagănul stă sub fereastră, plin cu surcele. Nimeni din casă nu mai știe de ce l-au păstrat. Sub surcele e un scutec cusut cu flori de sânziene. Numele a fost descusut, dar acul a lăsat găuri. Ținut spre lumină, firul lipsă se citește iar: SÂNZIANA. A fost luată la trei zile. Acum ar avea șapte ani. Vochița, mama ei, zace la bolniță și leagănă noaptea o ladă de lemne.')
		'court.infirmary': return _say('Iana, de la bolniță',_infirmary(d))
		'court.habits': return _say('Paturile bolniței','Semnele din pomelnic își găsesc oamenii. Femeia cu fusul desface mereu același fir: torcea pentru iarnă cu cineva. Femeia cu strofa lipsă are cheia: fratele ei ținea porțile. Bătrânul care bate seara la o ușă zidită are ciocanul. Vochița se potrivește cu anul fără nume. Lângă ulcior nu stă nimeni. „Ăsta-i dorul lui Costea”, zice Iana. „Numai că el zace la temniță, nu la mine.”')
		'court.vochita': return _say('Vochița','Am cusut florile astea. Știu că eu le-am cusut. Atunci de ce nu știu pentru cine? Dinu stă în prag cu trei pâini și nu intră. Zice că, dacă intră, se termină de numărat. Spune-mi ce scrie în găurile acului. Sau nu-mi spune încă. Poate trebuie să-l aud din gura mea, în fața tuturor, ca să nu mi-l mai poată lua nimeni.')
		'court.nae': return _say('Nae, temnicerul',_nae(d))
		'court.passage': return _say('Spălătoria bolniței',_passage(d))
		'court.mother': return _say('Costea',_mother(d))
		'court.bargain': return _say('Voievodul Mircea',_bargain(d))
		'court.ilinca': return _say('Ilinca',_ilinca(d))
		'court.painting': return _say('Pridvorul pictat','Pe peretele de afară, zugravul a pictat Judecata. Doi frați țin un cântar. Unul pune pe taler sate cu ziduri și fântâni, celălalt pune oameni mici, fiecare cu numele scris deasupra capului. Bătrânii le zic Fârtatul și Nefârtatul. Între ei a fost un al treilea chip, răzuit până la lemn. Sub talere stau trei clopote. Funia celui din mijloc e vopsită roșu și urcă spre clopotniță.')
		'court.cantor': return _say('Dascălul Sava',_cantor(d))
		'court.belfry': return _say('Clopotnița',_belfry(d))
		'court.pen': return _say('Voievodul Mircea',_pen(d))
		'court.hearing': return _say('Jupâneasa Stanca',_hearing(d))
		'court.testimony': return _say('Sfatul pârgarilor',_testimony(d))
		'court.rebuttal': return _say('Banul Stroe','Sorți, zice el. Sorți trași singur, noaptea, la lumânare. Eu zic altceva: a ales-o pe fata din vale fiindcă n-avea cine să întrebe de ea. O copilă de la marginea satului, cu maică-sa toată ziua la război. Cine a plâns-o? Arată-mi un singur om care i-a simțit lipsa și îmi retrag vorba în fața Sfatului.')
		'court.verdict': return _say('Jupâneasa Stanca',_verdict(d))
		'court.ledger_guard': return _say('Odaia dinspre zid',_ledger(d))
		'court.watch': return _say('Ilinca',_watch(d))
		'court.godchild': return _say('Anica, brutăreasa',_godchild(d))
		'court.aftermath': return _say('Banul Stroe',_aftermath(d))
		'court.farewell': return _say('Costea',_farewell(d))
		'court.parastas': return _say('Dascălul Sava',_parastas(d))
	return {}

static func _say(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}

static func _guard(d: Dictionary) -> String:
	var open:='Stai puțin. De la bătaia de aseară, Banul Stroe vrea să știe pe cine primim.'
	if F.choice(d,'19')==0: open='Ești din casa voievodului acum, știu. Tot te opresc, că de la bătaia de aseară Banul Stroe vrea să știe pe cine primim.'
	if F.knew_fires(d): open+=' Pe tine te țin minte, de la focurile de pace.'
	var luca:=' Pe la cântatul cocoșilor a ieșit pe poartă un ucenic cu daltă, pe drumul călăuzei. Nu s-a uitat înapoi.'
	if F.choice(d,'17')==1: luca=' Pe la cântatul cocoșilor a ieșit un ucenic cu daltă și cu o funie de fântână, înapoi spre vale.'
	return open+' Ascultă-mă tu, că aici râd toți de mine. Am patru copii, așa am jurat azi-dimineață. Am adus trei pâini, am pus trei blide și n-a lipsit nimeni de la masă. Atunci de ce număr până la patru?'+luca

static func _crier(d: Dictionary) -> String:
	var chest:=''
	if F.choice(d,'9')==1: chest=' Banul cere la Sfat și lada voievodului, cea cu mărturia despre boierul Radu.'
	return 'Auziți și nu ziceți că n-ați auzit! Pristavul e răgușit, așa că strig eu. Din porunca Banului Stroe, voievodul Mircea va răspunde în fața celor doisprezece pârgari, când se strâng dovezile.'+chest+' Poarta se închide la asfințit. Și încă: s-au găsit un ciur, un cățel ciobănesc și o pereche de opinci de copil. Cine le-a pierdut? Nimeni? Iar nimeni. Le duc în șură, la celelalte lucruri ale nimănui.'

static func _mircea(d: Dictionary) -> String:
	var open:='Dacă am făcut o dată de rușine numele lui Radu în fața satului, crezi că mă tem pentru al meu?'
	if F.choice(d,'9')==1: open='Mi-ai lăsat cândva mărturia despre Radu la păstrare. Încă e întreagă. Tot așa trebuia să rămână și tăblița.'
	var secret:=''
	if F.decision(d,'10')==1: secret=' Fata mea a învățat să ascundă scrisori de mine. De la cine, oare?'
	var costea:=' Citește ce am închis în odaia dinspre zid, dar ascultă-l întâi pe Costea. Nu minte când e vorba de bani.'
	if F.done(d,'court.costea'): costea=' Costea ți-a arătat banii, văd. Nu minte când e vorba de bani. Citește ce am închis în odaia dinspre zid.'
	return open+' Da, eu am pus data pe tăblița fetei. Poate am vrut să mă prindă cineva.'+secret+' Stroe zice că ascund morți. Dinu zice că are patru copii. Amândoi au dreptate pe jumătate.'+costea

static func _costea(d: Dictionary) -> String:
	var open:='Bagă mâna printre drugi. Ia banul, până nu se întoarce Nae.'
	if F.decision(d,'15')==1: open='Am cărat piatră la poartă toată vara. Zidarii au găsit banii ăștia în cenușa unei vetre părăsite.'
	var close:=' Du-te la Mircea. Întreabă-l cine ține minte ce uităm noi.'
	if F.done(d,'court.mircea'): close=' Și nu te uita la Mircea ca la un sfânt. El scrie, el ține minte.'
	return open+' Solzi de aramă, de-ai Zmeului. Îi număr și acum, de parcă aș avea cui să-i duc. Știu că am avut mamă. Banul îmi ține minte cântecul ei, numele nu. Când i-am scris Zmeului, credeam că o noapte fără clopote ajunge ca s-o aduc înapoi. L-am pus pe Luca la mijloc fără să-l întreb.'+_ravine(d)+close

## The first-year confession at the ravine claimed Radu's manor. Costea corrects it, never retracts it.
static func _ravine(d: Dictionary) -> String:
	return ' La râpă ți-am zis că voiam conacul lui Radu. Era mai ușor de spus.' if not Tale.memory(d).costea.is_empty() else ''

static func _stroe(d: Dictionary) -> String:
	var border:=' Voi ați înnoit jurământul, dar jurămintele nu țin loc de strajă.'
	if F.choice(d,'17')==1: border=' Voi ați zidit poarta, dar piatra nu ține hotarul fără nume.'
	return 'Am văzut ce ai citit. Nu te uita așa, eu țin cheile cetății, nu le fur. Mircea a ales singur, noapte de noapte, pe cine uităm. Eu nu zic să nu plătim.'+border+' Am stat la zid în nopțile slabe și știu ce bate dincolo. Zic doar că, dacă plătește cetatea, cetatea să știe. Am chemat Sfatul, iar pe Costea l-am pus sub cheie, ca martor. Pomelnicul e dovadă. Îl lași în paza Sfatului sau îl duci nepoatei mele?'

static func _font(d: Dictionary) -> String:
	var godmother:=' Anica, brutăreasa din piață, e nașa unui copil pe care nu-l ține minte.'
	if F.done(d,'court.pie'): godmother=' Acum știi pentru cine coace Anica plăcinta cu vișine.'
	return 'Cartea stă deschisă lângă cristelniță, la anul fără nume din pomelnic. Un rând s-a albit ca zerul și numele copilei nu se mai vede. Restul a rămas: „…botezată a treia zi după Sânziene. Tatăl, Dinu, străjer. Mama, Vochița. Nașă, Anica, brutăreasa.” Pe margine, preotul a pus o cruce mică, ca la morți. Dar în curtea bisericii nu e niciun mormânt pentru ea.'+godmother

static func _infirmary(d: Dictionary) -> String:
	var marks:=' Pomelnicul e la Sfat? Adu-mi măcar semnele de pe margine și hai să-i găsim fiecăruia anul.'
	if F.answer(d,'court.stroe')==1: marks=' Ilinca ține pomelnicul? Atunci adu-mi semnele de pe margine și hai să-i găsim fiecăruia anul.'
	var petru:='Intră, dar nu călca pe Petru, tăietorul, că doarme unde apucă. De la bătaia de aseară am paturile pline și niciun bolnav. N-au friguri, n-au răni.'
	match Tale.memory(d).petru:
		'healed': petru='Intră, dar nu călca pe Petru, tăietorul: de la apa vie cară apă la bolnavi și doarme unde apucă. De la bătaia de aseară am paturile pline și niciun bolnav.'
		'fir': petru='Intră, dar nu călca pe Petru, tăietorul. Apa vie a mers la brad, iar el a zăcut până la Crăciun. De la bătaia de aseară am paturile pline și niciun bolnav.'
	return petru+' Au dor fără chip: plâng după cineva și nu știu după cine. Una cântă un cântec cu o strofă lipsă, un bătrân bate seara la o ușă zidită, iar Vochița lui Dinu leagănă noaptea o ladă de lemne. Și femeia cu fusul din piață tot desface același fir.'+marks

static func _nae(d: Dictionary) -> String:
	var price:=' Cinci galbeni și te las la gratii. Am să-i duc nevestei ceva de la târg.'
	if F.done(d,'court.pie'): price=' Stai. Miroase a vișine. Ai plăcinta Anicăi? Pentru o plăcintă de-a ei îmi vând și cheile, și sufletul. Mai mult cheile.'
	return 'Nu, nu, nu. Banul a zis: nimeni la Costea până la Sfat. Și eu ascult de Ban, mai ales când îmi plătește simbria. Care, între noi, a întârziat. Nici nevasta nu-mi vorbește de trei zile, că am uitat ceva. M-am speriat c-o fi de la clopot. Era ziua ei.'+price

static func _passage(d: Dictionary) -> String:
	var knack: String = [' Șorțul îți vine strâmt pe umeri, așa că mergi cu spatele mic.',' Numeri pașii străjilor ca pe niște ținte.',' Toaca are un ritm pe care îl poți descânta în gând.'][clampi(int(d.style),0,2)]
	return 'Iana îți dă un șorț de-al bolniței și oala cu zeamă pentru temniță. Spălătoria dă într-un gang sub zid, iar gangul urcă la celule. Străjile se schimbă la fiecare bătaie de toacă. Dacă te ții după abur și nu te grăbești, ajungi la Costea fără să te vadă nimeni. Dacă te vede cineva, oala nu te mai apără, dar măcar e caldă.'+knack

static func _mother(d: Dictionary) -> String:
	var open:='Stroe stă în ușă și ascultă tot. Bine. Să audă.'
	if F.answer(d,'court.nae')==0: open='Nae te-a lăsat? Ce i-ai dat, sufletul?'
	elif F.answer(d,'court.passage')==0: open='Miroși a leșie și a ciorbă. Ai venit prin spălătorie? Vorbește încet.'
	var stay:=' A doua iarnă între zidurile astea.'
	if F.decision(d,'15')==1: stay=' Stroe m-a luat de la pietre azi-noapte.'
	return open+stay+' Zmeul cel Bătrân mi-a spus odată că există și altă plată decât numele. Nu mi-a zis care. Mi-a zis doar: „Întreabă-l pe voievod de ce a refuzat-o.” Asta pot spune la Sfat. Dar cine scrie, ține minte, iar Mircea a scris-o pe mama. Vreau numele ei înainte să urc treptele alea. Nu ca plată. Ca să am pentru cine spune adevărul.'

static func _bargain(d: Dictionary) -> String:
	var open:='Costea vrea un nume.'
	if F.answer(d,'court.passage')==1: open='Stroe a trecut pe aici râzând. Știe de târgul lui Costea.'
	return open+' Smaranda. O chema Smaranda și cânta la roata olarului ca să-i țină ritmul. Am scris-o acum treizeci și cinci de ani. Costea avea cinci. Îți spun ție, nu lui. Dacă i-l duci acum, va vorbi liber și se va îngropa singur în fața Sfatului. Dacă i-l duci după, Stroe va zice că mărturia e cumpărată. Alege când îi spui. Eu am ales destul.'

static func _ilinca(d: Dictionary) -> String:
	var open:='Te știu de pe drumuri grele, așa că nu mă menaja.'
	if F.choice(d,'19')==0: open='Stai lângă mine. Nu ca să mă aperi, doar să nu fiu singură cu asta.'
	var seal:=''
	if F.decision(d,'10')==1: seal=' Știu cum începe tăcerea. Și eu am rupt o pecete fără să-i spun.'
	return open+' Am văzut cartea de botez. În anul în care tata n-a scris, clopotul a luat o copilă de trei zile. De-atunci scrie el, ca să nu mai aleagă clopotul. Mi-e ciudă că-l înțeleg. Stroe vrea să stau lângă el la Sfat. Tata vrea să tac.'+seal+' Ce-ai aflat la temniță? Nu-mi spune ce să fac. Spune-mi doar ce știi.'

static func _cantor(d: Dictionary) -> String:
	var ink:=''
	if F.answer(d,'court.vochita')==0: ink=' Vochița mi-a spus azi un nume. L-am scris cu cerneală nouă.'
	return 'Am căutat și eu rândul ăla de o sută de ori. Nu-l pot citi, fiindcă nu mai e scris. Dar îl pot pomeni. În strană țin câte o crestătură pentru fiecare nume, iar unele crestături n-au nume. Le citesc duminica pe nerăsuflate, iar oamenii zic „Amin” fără să știe cui. Dacă Sfatul primește numele, le citesc cu glas.'+ink+' Și încă ceva: clopotul de sus s-a legănat azi fără vânt. Când se mișcă el, tace tot târgul.'

static func _belfry(d: Dictionary) -> String:
	var book:='pomelnicul luat noaptea de la Sfat'
	if F.answer(d,'court.stroe')==1: book='pomelnicul luat de pe masa fiicei lui'
	var sense: String = [' Treptele gem sub tine ca o ușă care nu vrea să se deschidă.',' De jos vezi că funia nu e legată de nimic.',' Auzi clopotul chemând în surdină un singur nume, de sute de ani.'][clampi(int(d.style),0,2)]
	return 'Ilinca te ajunge la ușa clopotniței: tatăl ei nu e în odaie, iar pana lipsește. Sus, Clopotul Morții se leagănă fără vânt și fără sunet.'+sense+' Pe ultima treaptă stă cineva fără chip, cu funia înfășurată pe braț: „Cine urcă, scrie. Cine scrie, plătește.” În spatele lui, Mircea ține '+book+' și pana muiată.'

static func _pen(d: Dictionary) -> String:
	var heir:=' Adică la Ilinca.'
	var open:='L-ai doborât, dar nu l-ai alungat. Citește buza clopotului: „Iovan m-a turnat și Iovan m-a plătit.” El a fost primul.'
	match F.answer(d,'court.belfry'):
		1: open='Și-a citit numele pe buza clopotului. Iovan. Uite-l cum stă pe treaptă, ca un om obosit. El a plătit primul.'
		2:
			open='Ilinca a urcat singură și mi-a luat pana din mână. Străjerul s-a dat la o parte în fața ei.'
			heir=' Adică la ea.'
	return open+' Voiam să-mi scriu numele pe ultimul rând. Credeam că, dacă plătesc eu, se termină. Iovan zice că pana nu moare. Trece la sânge.'+heir+' N-am știut. Sau n-am vrut să știu. Acum spune tu: cine duce pana jos, la judecată?'

static func _hearing(d: Dictionary) -> String:
	var voice:=' Voievodul n-a vrut să vorbească. Zice că a vorbit destul cu pana.'
	if F.confesses(d): voice=' Voievodul s-a ridicat primul și a rostit rar numele răzuite, unul câte unul. Nimeni nu le ține minte, dar o femeie din spate a scăpat coșul.'
	var gate:=''
	match F.answer(d,'court.postern'):
		0: gate=' Ne-ai bătut straja la poarta mică, dar pomelnicul a ajuns întreg.'
		1: gate=' Străjerii au găsit cheile în cuie și au deschis poarta fără să mai ridice arma.'
	var pen:=' Pana e la tine, văd.'
	if F.answer(d,'court.pen')==1: pen=' Pana e iar în mâna lui.'
	return 'Eu cântăresc de două ori. Sanda ne-a adus pânză din vale. La tiv e M-ul cel strâmb al fiicei ei. De aseară mă uit la el și tot nu-i văd chipul.'+voice+gate+pen+' Banul Stroe îl învinuiește că a ales în taină pe cine uităm. Tu ai umblat prin târg. Spune Sfatului ce-ai găsit.'

static func _testimony(d: Dictionary) -> String:
	var mother:='Dinu ține la piept scutecul cu găuri de ac. Vochița i-a spus numele acasă și nu-l mai împarte.'
	if F.answer(d,'court.vochita')==1: mother='Vochița se ridică din spate, sprijinită de Dinu: „Sânziana. Am avut o fată și o chema Sânziana.” Sala tace.'
	var daughter: String = {
		'breaks':' Ilinca se ridică între tată și unchi: „Dacă pana trece la sânge, să știți că o rup.”',
		'apart':' Ilinca se așază lângă Vochița, nu lângă tatăl ei: „Eu vorbesc pentru ele.”',
		'father':' Ilinca stă lângă tatăl ei, cu mâna pe umărul lui: „Să răspundă în picioare.”',
	}[F.ilinca(d)]
	return mother+daughter+' Fiecare dovadă spune altceva. Cartea de botez arată ce face clopotul când nu scrie nimeni. Pomelnicul arată cât a ascuns Mircea. Costea poate spune că a existat altă plată. Cu ce începi?'

static func _verdict(d: Dictionary) -> String:
	var heard:='Cartea de botez a trecut pe la toți. Când am auzit că, fără pană, clopotul ia cel mai mic copil, ne-am strâns pruncii în brațe. Până și Stroe a tăcut.'
	match F.answer(d,'court.testimony'):
		1: heard='Am numărat anii răzuiți. Cinci rânduri, cinci familii din sala asta. Ne-am uitat la voievod ca la un străin.'
		2:
			heard='Costea a spus că a existat altă plată. Mircea a răspuns că vama Zmeului cerea arama din pământul nostru și mâinile care o scot.'
			if F.answer(d,'court.bargain')==0: heard+=' Costea a spus și de scrisoarea lui, fără să-l întrebe nimeni.'
			else: heard+=' Stroe a strigat că mărturia e cumpărată. Costea n-a negat.'
			if F.answer(d,'court.ilinca')==1: heard+=' Ilinca a aflat abia acum de târg.'
	var point:=' Stroe și-a retras vorba: fata din vale avea cine s-o plângă. Asta nu ne spune încă dacă sorții au fost drepți.'
	if F.answer(d,'court.rebuttal')==2: point=' Costea a arătat ce câștiga curtea din negoț. Stroe și-a ținut vorba despre fată: socoteala nu dovedește cine a căutat-o.'
	return heard+point+' Acum spune tu, care vii din satul celui de-al treilea clopot: cine ține pana până la adunare?'

static func _ledger(d: Dictionary) -> String:
	var fear: String = [' Nu cred că Sfatul poate ține pana mai bine decât un om.',' Nici Stroe nu știe că sunt aici.',' De când nu mai scrie nimeni, așteaptă să cadă hotarul la noapte.'][clampi(F.answer(d,'court.verdict'),0,2)]
	return 'Noaptea după judecată, în odaia dinspre zid, doi străjeri cu o bardă și un opaiț vor să ardă pomelnicul. Cel mai bătrân plânge: „Dacă se citesc numele, se rupe hotarul. Am văzut ce bate dincolo.” Nu sunt hoți. Sunt oamenii lui Stroe, speriați.'+fear+' Au rupt pomelnicul în două și au vârât filele în lăzi. Ilinca îți face semn din ușă.'

static func _watch(d: Dictionary) -> String:
	var verdict: String = ['Tata rămâne în jilț, dar de-acum fiecare filă trece prin mâinile Sfatului.','Unchiul meu va trage sorții la vedere și va scrie numele pe peretele bisericii.','Nimeni nu mai scrie. Tata a plâns ca un om ușurat, iar Stroe a dublat straja.'][clampi(F.answer(d,'court.verdict'),0,2)]
	if F.jailed(d): verdict=['Tata ține pana, dar așteaptă adunarea în celula lui Costea.','Unchiul meu trage sorții, iar tata așteaptă adunarea în celula lui Costea.','Nimeni nu mai scrie, iar tata așteaptă adunarea în celula lui Costea.'][clampi(F.answer(d,'court.verdict'),0,2)]
	var stance: String = {
		'breaks':' Am jurat în fața Sfatului: dacă pana ajunge la mine, o rup.',
		'apart':' Nu-ți cer socoteală pentru ce mi-ai ascuns. Doar nu-mi mai cere să aleg între voi.',
		'father':' L-am adus pe tata jos de mână. Tot eu îl duc și la adunare.',
	}[F.ilinca(d)]
	var luca:=' De la Luca am primit numai dalta de probă. Pe mâner a crestat drumul călăuzei. Dacă-l ajungi, spune-i că-l aștept cu numele fetei, nu cu alt clopot.'
	if F.choice(d,'17')==1: luca=' De la Luca am primit numai dalta de probă. Pe mâner a crestat fântâna de lut. Dacă-l ajungi, spune-i că-l aștept cu numele fetei, nu cu alt clopot.'
	return verdict+stance+' Acum numele trebuie copiate, altfel pierdem ce-am câștigat. Le pot scrie aici, în piață, sau le pot duce familiilor, fiecăreia pe al ei.'+luca

static func _godchild(d: Dictionary) -> String:
	var heard:='Sânziana! Mi-a spus Vochița.'
	if F.answer(d,'court.vochita')==1: heard='Sânziana! Am auzit-o pe Vochița la Sfat.'
	var cross := ' Cruciulița pe care ți-am dat-o e a ei. Arată-i crestătura din dos.' if F.done(d,'court.pie') else ''
	return heard+cross+' Am o fină și n-o țin minte. De-asta făceam plăcinta cu vișine: copila mânca sâmburii și râdea. Ba nu, avea trei zile, n-avea dinți. Atunci de unde știu de sâmburi? Lasă, nu-mi răspunde. Ia plăcinta asta și du-i-o. Dacă o găsești pe unde s-o fi dus, spune-i că nașa n-a uitat. Adică a uitat, dar s-a ținut de plăcintă.'

static func _aftermath(d: Dictionary) -> String:
	if F.jailed(d) and F.stroe(d)!='lots': return 'Voievodul doarme în celula lui Costea, iar eu țin cheile. N-am știut că o să-mi fie rușine. Am vrut o judecată la vedere și am primit-o. Dar când Nae a închis ușa, Mircea i-a mulțumit, iar mie nu mi-a zis nimic. Rămân la poartă până la adunare. Cineva trebuie să audă ce bate dincolo cât vă împăcați voi.'
	match F.stroe(d):
		'lots': return 'Mi-ați dat pana. Să știi că mă tem de ea mai mult decât de tot ce bate la poartă. Primul sorț îl trag cu numele meu înăuntru, în biserică, la vedere. Dacă iese al meu, să nu plângă nimeni. Să-l scrie pe perete, mare, și să-l citească popa în fiecare duminică. Asta-i tot ce am cerut vreodată.'
		'gate': return 'Am văzut cartea de botez și n-am avut ce să zic. El a scris ca să nu aleagă clopotul. Eu aș fi scris la fel, doar că la vedere. Rămân la poartă. Cineva trebuie să audă ce bate dincolo cât vă împăcați voi cu toată lumea. Iar dacă hotarul cedează, să știi unde mă găsești.'
	return 'Ai ales. Bine. Eu dublez straja și duc pricina la adunare. Dacă ai dreptate, îți cer iertare acolo, în fața tuturor. Dacă n-ai, îți arăt pe unde intră frigul când nu mai plătește nimeni. Nu te urăsc. Doar că eu stau la poartă, iar voi stați la masă.'

static func _farewell(d: Dictionary) -> String:
	var name:='Mi-ai dat numele abia după mărturie. Smaranda. Poate a fost mai bine: am spus adevărul fără să știu dacă primesc ceva.'
	if F.answer(d,'court.bargain')==0: name='Smaranda. O spun de o sută de ori pe zi, ca să nu se mai șteargă.'
	var bond:=' Sfatul m-a lăsat în chezășia ta. Lanțul îl duc eu, nu tu.'
	if F.decision(d,'15')==1: bond=' Mi-au dat drumul de la pietre. Ispășirea o duc mai departe.'
	match Tale.memory(d).ionut:
		'safta': bond+=' Dacă treci pe la moară, spune-i băiatului Saftei că banul cu solzi a fost păcatul meu, nu al lui.'
		'toader': bond+=' Băiatul de la moară a cărat o iarnă saci pentru banul meu. Sacii îi datoram eu.'
	return name+bond+' N-o țin minte, dar am pentru cine. Merg după voi, pe unde se duc numele. Nu ca să fiu iertat. Am o masă de găsit.'

static func _parastas(d: Dictionary) -> String:
	var others:=' Și trei rânduri goale, pe care le citesc tot cu glas.'
	if F.confesses(d): others=' Și celelalte nume, pe care voievodul le-a rostit la Sfat.'
	var copies:=' Numele stau acum scrise pe tabla din piață. Oamenii zic „Amin” și se uită la ele ca la niște rude venite de departe.'
	if F.answer(d,'court.watch')==1: copies=' Familiile și-au adus fiecare biletul și l-au strâns în pumn până s-a muiat cerneala.'
	return 'Mărioara, fiica Sandei. Sânziana, fiica lui Dinu. Smaranda, mama lui Costea.'+others+copies+' Anica a pus pe pervaz o plăcintă cu vișine. Zice că nu știe pentru cine. Ba știe.'
