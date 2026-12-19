extends RefCounted
## Romanian scene text for Câmpia de Aramă. page(id, data) -> {speaker, words}.
## Every state read here is listed per event in voices.gd DEPS; keep them in step.
## Person pages are speech only. Inspect and encounter pages may narrate.
## Activities owned by other copper lanes (convoy, sluice, forge boards) keep their own
## intros; BACKUP only fills in when a lane page is missing.

const F = preload('res://regions/copper/story/facts.gd')
const Assembly = preload('res://regions/copper/story/assembly.gd')
const CourtFacts = preload('res://regions/court/story/facts.gd')

const RADA := 'Rada, păstrătoarea răbojurilor'
const SERBAN := 'Șerban, turnătorul'
const LINA := 'Lina de la stăvilar'
const SANDU := 'Sandu, păzitorul convoiului'
const TUDORA := 'Tudora, luntrașa'
const OANA := 'Oana din stuf'
const STRANGER := 'Omul fără nume'
const MAICA := 'Maica de Aramă'
const PAVEL := 'Pavel, omul vămii'

const BACKUP := {
	'copper.convoy': ['Căruța oprită pe grind','Pe grind sunt doi oameni și un car cu aramă. Apa urcă la fiecare bătaie de val. Împarte apa între vad, stuf și șanțul caselor, ca să-i aduci pe oameni sus și, dacă se poate, și carul.'],
	'copper.sluice': ['Cumpăna stăvilarului','Lina a însemnat cu var cât a urcat apa. Cu aramă, stăvilarul ține viitura și stuful rămâne pe uscat. Fără aramă, apa trebuie lăsată prin stuf, pe gârla veche, iar arama rămâne la obște.'],
	'copper.forge': [SERBAN,'Luca a pus peste foc o foaie cu nume, să toarne altă limbă. A luat-o din mers, când i-am strigat să se oprească, și s-a dus pe creastă. Focul ține foaia și turnătura în aceeași cumpănă. Hai să punem vatra în rânduială. După aceea hotărâm ce putem scoate.'],
	'copper.petru': ['Însemnarea Ielelor','„Cine ajunge pe lac să-și spună numele întreg. Altfel, când seacă fântâna, nu vom ști pe cine să chemăm.” Sub vorbele Ilenii e desenat un corn de cerb, semnul casei vânătorului Petru.'],
	'copper.petruvoice': ['Petru, vânătorul','Am venit să le spun minerilor cum se face schimbul la vad. La apă vine cine a jurat cu gura lui. Pe cine n-ai întrebat nu-l treci în catastif.'],
}

static func r(d: Dictionary) -> Dictionary:
	return d.bells.events

static func a(d: Dictionary, id: String) -> int:
	return F.answer(r(d),id)

static func page(id: String, d: Dictionary) -> Dictionary:
	match id:
		'copper.names': return _say('Tabla minerilor','Cuiele mari țin în perete trei foi de aramă. Fiecare miner și-a bătut singur numele, cu dalta lui, ca să aibă cine să-l strige dacă nu mai iese din ocnă. Pe a treia foaie, un nume e încadrat de două mâini mici. Sub el: „Aici puneam palma, să văd cât ai crescut.” Pe dosul foii e semnul aceluiași clopot ca pe tăblița Ilincăi. Lângă foi a rămas un cui gol.')
		'copper.ilinca': return _say('Ilinca',_ilinca(d))
		'copper.toll':
			var coin := 'Ilinca mi-a arătat dintele lipsă de pe banul lui Costea. Cu semnul ăsta treceau carele Zmeului. ' if r(d).has('court.costea') else ''
			return _say(RADA,coin+'Zmeul a cerut aramă și oamenii care o scot. L-am întrebat cine ține cheia ocnei și cât ia omul pe zi. A întors răbojul. Ai tăi au refuzat birul. Uite crestătura convoiului: trei zile de când a plecat cu placa de clopot. Întoarcerea n-am cu cine s-o crestez.')
		'copper.tally': return _say('Răbojul despicat','Rada îți întinde jumătatea ei de răboj. Unsprezece drumuri au câte două crestături, dus și întors. Al doisprezecelea are doar plecarea. Pe despicătură sunt jumătăți de slove arse, ca să nu le poată citi nimeni fără cealaltă bucată, și un jug mic de boi. „Eu scriu numele peste despicătură”, zice Rada. „Așa nu ne mințim, nici eu, nici celălalt. Numai că nu mai știu cine-i celălalt.”')
		'copper.serban':
			var fire := ' În cuptor a rămas proba lui Luca, lângă foaia cu nume. Am tras focul sub cărămidă. Întâi îmi trebuie tiraj la roata din luncă; dacă deschid acum vatra, le pierd pe amândouă.'
			if r(d).has('copper.forge'): fire=' Vatra ai dres-o. Când ajunge placa la noi, pun și eu umărul la ce hotărăsc oamenii.'
			return _say(SERBAN,'Pentru Clopotul Învoielii am turnat placa după comanda veche. Luca voia o limbă care cheamă straja, nu un om. Ne-am certat ca doi cazangii la un ceaun. Arama a plecat caldă, ca pâinea ținută în brațe.'+fire)
		'copper.lucanote': return _say('Șorțul lui Luca','În buzunarul șorțului lăsat în cui e o scândurică desenată cu cărbune: o limbă de clopot fără cui, cu două urechi pentru funie. Dedesubt, cu slovele lui strâmbe: „Să sune când vin oamenii la strajă, nu când pleacă unul. Iovan a turnat-o așa. Cineva a pus cuiul după el.” Pe margine, o socoteală tăiată de trei ori: cât cântărește placa și cât cântărește o mână de om.')
		'copper.lina': return _say(LINA,'Apa crește noaptea fără să plouă, câte un cot de la Sânziene încoace. Pun semne cu var pe stâlp și dimineața le găsesc sub apă, iar pe mine cu cizmele pline. Bătrânii zic că apa vine de dincolo de hotar când clopotul rămâne dator. Eu zic că vine și gata, și că-mi trebuie scoabele din convoi. Numai că n-a ajuns, iar Sandu, care-l păzea, nu trimite vorbă. Du-te la ruptura din dig: acolo se despart drumurile.')
		'copper.tracks': return _say('Ruptura din dig','Drumul turnătoriei coboară aici spre luncă. De la Sânziene n-a mai plouat, așa că pământul ține urmele ca ceara. S-au călcat pe aici trei feluri de oameni în zilele din urmă și niciunul n-a avut grijă unde pune piciorul.')
		'copper.convoy_guard': return _say(SANDU,_convoy_guard(d))
		'copper.stranger': return _say(OANA,_stranger(d))
		'copper.cup':
			var trace := 'Omul din colț o ține exact așa. Oana se uită la ușă.'
			if r(d).has('copper.achim'): trace='Oana a clătit cana și a pus-o la loc, cu toarta spre ușă.'
			if F.plate_fate(r(d))=='bell' and r(d).has('copper.cast'): trace='Cana e goală. Oana se trezește noaptea s-o întoarcă spre ușă și dimineața nu-și mai amintește de ce.'
			return _say('Cana Oanei','Cana e de lut, smălțuită cu verde. Toarta e roasă într-o parte unde n-ar ajunge degetele Oanei: o mână stângă mare, cu inelarul mai scurt, a ținut-o ani de zile. '+trace)
		'copper.plate': return _say('Placa de clopot',_plate(d))
		'copper.halves': return _say(STRANGER,'Joian și Plăvan. Așa i-ai zis? Stai. Stai, că s-a oprit. De trei zile îmi ticăie în piept o osie și acum s-a oprit. Am la brâu un lemn pe care nu-l dau nimănui, nici Oanei, deși mi-a dat cana. Nu știu de ce-l țin. Ia-l tu, dacă știi la cine e cealaltă jumătate. Numai adu-mi-l înapoi, că fără el nu mai știu ce-am de dus.')
		'copper.join': return _say('Răbojul întreg','Rada pune cele două jumătăți pe masă și își șterge palmele de șorț. „Nu le lipi cu de-a sila. Un răboj adevărat se închide singur, dacă-l pui cum a fost tăiat.” Pe despicătura ei sunt jumătăți de slove. Pe a lui sunt celelalte jumătăți și o adâncitură roasă de un deget mare.')
		'copper.achim': return _say('Vatra Oanei','Pe despicătură se citesc acum slovele: ACHIM. Lângă ele, același jug pe care omul din stuf îl desenează cu degetul în făina de pe masă. Se oprește la al doilea bou. Oana lasă cana între voi, cu toarta spre ușă.')
		'copper.vames': return _say('Pavel, omul vămii',_vames(d))
		'copper.copies': return _say('Ilinca',_copies(d))
		'copper.zmeu': return _say('Solzul din pridvor',_zmeu(d))
		'copper.tudora': return _say(TUDORA,_tudora(d))
		'copper.quarrel': return _say(LINA,_quarrel(d))
		'copper.braces': return _say(RADA,_braces(d))
		'copper.guardian': return _say(MAICA,_guardian(d))
		'copper.maica': return _say(MAICA,_maica(d))
		'copper.levee_guard': return _say(LINA,_levee(d))
		'copper.brothers': return _say('Piatra de hotar',_brothers(d))
		'copper.assembly': return _say(RADA,'Am tras banca lângă ușă, să audă și cei care nu mai încap. Când ridic răbojul vorbim pe rând. Când îl las jos spunem ce facem. Pavel, scoate-ți căciula, ești la oameni în casă.')
		'copper.obste': return _say('Obștea arămarilor',_obste(d))
		'copper.cast': return _say(SERBAN,_cast(d))
		'copper.return': return _say(OANA,_return(d))
		'copper.sheet': return _say('Foaia cea nouă',_sheet(d))
		'copper.trail': return _say('Urma spre creastă',_trail(d))
	return {}

## Lane pages missing on disk fall back to the story's copy.
static func backup(id: String) -> Dictionary:
	if not BACKUP.has(id): return {}
	return _say(BACKUP[id][0],BACKUP[id][1])

## Extra sentences appended to a lane page. None today; kept so lanes can stay authoritative.
static func extend(_id: String, _d: Dictionary, words: String) -> String:
	return words

## Prompts for answers that must be earned in play. Others come from EVENTS.
static func prompts(id: String, d: Dictionary) -> Dictionary:
	match id:
		'copper.achim':
			var out := {0:'Pune-i răbojul în mână',1:'Citește-i numele cu glas tare'}
			if r(d).has('copper.cup'): out[2]='Dă-i cana Oanei'
			return out
		'copper.obste':
			var out := {0:'Placa la Clopotul Învoielii',1:'Placa topită pentru case'}
			if F.tongue_possible(r(d)): out[2]='Limba de strajă'
			return out
		'copper.braces':
			if not F.named_self(r(d)): return {0:'Folosește scoabele din car'}
	return {}

static func _say(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}

static func lead_in(id: String, d: Dictionary) -> Array:
	var record := r(d)
	match id:
		'copper.quarrel':
			var own := 'Mă cheamă Achim. Am mânat eu carul. De ce vorbiți cu Sandu când e vorba de mâna mea?'
			if not F.named_self(record): own='Așa mi-ați spus că mă cheamă. Lasă-mă să mă obișnuiesc cu asta înainte să mă întrebi de clopot.'
			return [
				_say(PAVEL,'La poartă am pus patru oameni în locul unuia. În zori m-au întrebat pe care dintre ei îl trimit acasă. Le-am zis că pe niciunul. Dacă mai stăm o noapte fără plată, mă duc eu.'),
				_say(OANA,'Tu să te duci unde vrei, Pavăle. Omului ăstuia i-am uscat brâul la foc. Abia a prins a dormi. Dacă-i mai pui o dată palma pe tablă, treci întâi pe lângă mine.'),
				_say('Achim',own),
			]
		'copper.assembly': return Assembly.testimony(record)
		'copper.cast':
			match F.plate_fate(record):
				'bell':
					var farewell := 'Mamă, când ți se face frig, trage lemnul acela mai aproape de foc. Ăla de sub prag. Eu l-am lăsat acolo.'
					if not F.named_self(record): farewell='Mi-ați zis Achim. Las numele pe lemn. De el mă țin cât mă duce Sandu și, dacă mă strigi, poate întorc capul.'
					return [_say(OANA,'Am încălzit cana. Bea cât lasă Șerban cleștele jos. Te aștept aici până bați de trei ori cu degetul, cum făceai când te întorceai ud.'),_say('Achim',farewell)]
				'melted':
					return [_say('Achim','La car mi-a intrat un cui în palmă. L-am scos cu dinții. Nici n-a rămas semn. Pe asta, uită-te, o poartă arama în locul meu. Vreau palma înapoi, Șerbane.')]
				'tongue':
					return [_say('Achim','Eu bat limba la primul schimb. Dacă vine nimeni, bat în ușile oamenilor. Și când intru în casă vreau să-mi strigi pe nume, mamă, să știu cum a sunat după aceea.')]
	return []

static func reaction(id: String, answer: int, d: Dictionary) -> Array:
	match id:
		'copper.achim':
			var found: String = ['Crestătura asta am făcut-o cu ochii închiși. Știu unde se oprește. Achim. Mai lasă-mi lemnul în mână.',
				'Achim. Mă uit spre ușă când zici așa, de parcă trebuie să intre cineva. Mai zi o dată. Poate data viitoare mă uit la tine.',
				'Cu degetul ăsta o apucam. Tu îmi ziceai s-o țin cu amândouă mâinile. Mamă? Pe răboj am scris Achim. Lasă cana aici.'][answer]
			var reply: String = ['Ia-l. N-am să-ți cer să-l mai dai nimănui.', 'Bine, Achim. Ține cana până te obișnuiești. N-o trecem nicăieri pe datorie.', 'Ți-am zis și ieri s-o ții cu amândouă mâinile. Azi ai și auzit.'][answer]
			return [_say('Achim',found),_say(OANA,reply)]
		'copper.convoy_guard':
			if answer==2:
				return [_say(PAVEL,'Mă duc la obște cu mâinile goale, dacă mă lași până la capătul vorbei. Sandule, bagă pana sub roată.'),_say(SANDU,'Pune tu pana. Eu am ținut roata destul. După aia îți dau să mănânci.')]
		'copper.braces':
			if answer==1:
				return [_say('Achim','Dacă ține pragul la probă, dau placa aici. O vede toată lumea unde rămâne.'),_say(OANA,'Atunci o măsori tu, Lina. Cu creta, cât să vadă și el unde tai.')]
		'copper.guardian':
			if answer==2:
				return [_say(LINA,'Ține capătul dinspre tine. Bun. Am legat roata destul de sus să poată răsufla.'),_say('De sub roată','Funia se întinde o dată. Din întuneric iese o răsuflare scurtă, apoi lemnul rămâne în loc.')]
		'copper.levee_guard':
			if answer==2:
				return [_say(LINA,'Cei mici întâi! Voi de la roți veniți să împingeți scara. Nu vă mai cer altceva în noaptea asta.'),_say(TUDORA,'I-am numărat pe streașină. Aduceți pături din casa mea. Lăsați pragurile, că le numărăm mâine.')]
		'copper.obste':
			match answer:
				0:
					if not F.named_self(r(d)):
						return [_say('Achim','Nu știu de ce ridicați mâinile. Spune-mi numai unde să stau.'),_say(OANA,'Lângă mine. Până pleci, stai lângă mine.')]
					return [_say('Achim','Merg eu cu placa până la poartă. Din mâna mea o luați. Pavel, vino să-ți arăt cum o țin, dacă mi se înmoaie genunchii.'),_say(PAVEL,'Vin. Lasă-mă să bat întâi la ușa maică-tii, înainte să uit la cine mă duc.')]
				1:
					return [_say(PAVEL,'Mă întorc la zid. Cine vine cu mine să-și ia o pătură; bate vântul pe partea mea.'),_say(OANA,'Îți dau una. Pe cea groasă o țin pentru cine vine să te schimbe.')]
				2:
					return [_say('Achim','Scrie-mă la întâiul schimb. Când mă întorc, șterge-mă până mă auzi cerând încă unul.'),_say(RADA,'Așa se scrie. Las loc și pentru ora la care vii acasă.')]
		'copper.cast':
			match F.plate_fate(r(d)):
				'bell':
					return [_say('La zidul Târgului','La a treia bătaie, Pavel ridică mâna să prindă pe cineva de cot. Palma se închide în gol. Își șterge mâna pe haină și pleacă spre casa lui.'),_say(OANA,'Am stat la foc cu o cană. Nu mai știu pe cine aștept. Dacă auzi că bate, deschide tu.')]
				'melted':
					return [_say('Achim','Mamă, unde-ai pus cana?'),_say(OANA,'Lângă ușă. De când o tot pun acolo. Ia-o singur, Chimu, să te văd.')]
				'tongue':
					return [_say('Achim','Auzi, mamă? A bătut și sunt tot aici.'),_say(PAVEL,'Eu te aud. Mâine la schimb, la ora pe care mi-ai scris-o. Dacă întârzii, bate de două ori.')]
	return []

static func _ilinca(d: Dictionary) -> String:
	var open := 'Am venit ca prietenă și ca martoră. Nu mă întreba care din ele întâi.'
	if int(d.get('choices',{}).get('19',1))==0: open='Am venit după tine, nu după Luca, să știi.'
	var copies := 'Copiile stau la vedere în piață și le-am numărat de trei ori.'
	if a(d,'court.watch')==1: copies='Am dus copiile la familii și le-am numărat de trei ori, casă cu casă.'
	var stance := 'Pana n-o iau. Dar un nume pierdut îl caut: ăsta nu se scrie, se caută.'
	match CourtFacts.ilinca(d):
		'father': stance='Tata mi-a spus singur unde a scris fiecare nume. Aici îl caut pe al cui lipsește, nu pe al lui.'
		'apart': stance='De târgul lui Costea am aflat de la altul. De data asta socoteala o țin eu, de la primul rând.'
	return open+' '+copies+' La Sânziene, a treia bătaie a venit târziu și n-a luat pe nimeni din vale. Clopotul Învoielii nu bate degeaba, iar arama lui e de aici. '+stance+' Caută cu mine unde a căzut bătaia.'

static func _convoy_guard(d: Dictionary) -> String:
	var stroe := 'Vameșii de la Poarta de Sus zic că fără placă se rupe hotarul.'
	match F.stroe(d):
		'lots': stroe='Vameșii lui Stroe au sorți în chimir și zic că placa a ieșit la tragere.'
		'gate': stroe='Vameșii lui Stroe păzesc Poarta de Sus și zic că fără placă se rupe hotarul.'
		'assembly': stroe='Vameșii lui Stroe zic că placa e a adunării, nu a stăvilarului.'
	return 'Scoabe pentru dig și o placă de clopot. Rogojinarii vin după scoabe, vameșii după placă. Ține-i departe de frână și-mi duc carul eu. '+stroe+' Omul vămii se teme pe bune, se vede după cum strânge ciocanul. Dacă nu vrei să dai în el, promite-i loc la obște când se hotărăște placa. Poate ține de-o vorbă mai bine decât de lanț.'

static func _stranger(d: Dictionary) -> String:
	var came := 'Sandu mi-a adus oamenii de la car.'
	if a(d,'copper.convoy')==1: came='Sandu mi-a adus oamenii de pe grind. Arama a rămas la țăruș.'
	return came+' Sandu e Sandu. Flăcăul e Vlad, de la Gârla Mare. Omul cu brâul roșu știe pe întuneric drumul până la rampă. Brâul și l-a rupt la dig și piciorul și l-a legat cu ce-a rămas. Cum îl cheamă nu știe. I-am dat cana. Mâna lui a știut s-o apuce înaintea lui.'

static func _plate(d: Dictionary) -> String:
	var place := 'Placa de clopot stă lângă Sandu, învelită în rogojină.'
	if a(d,'copper.convoy')==1: place='Placa e legată de țăruș, sub o palmă de apă. Sandu ține funia.'
	return place+' Arama e caldă, deși a stat trei nopți în rouă. Pe fața ei e o palmă întreagă, cu inelarul scurt, apăsată adânc, cum apeși în aluat. Când îți pui mâna peste ea, auzi din metal un glas răgușit: „Hăis, Joian. Cea, Plăvane. Hai acasă, că ne-așteaptă mama cu cana.” Glasul tace când îți iei mâna.'

static func _vames(d: Dictionary) -> String:
	var open := 'Mi-ai promis loc la obște. Țin minte, că de-aia sunt vameș.'
	match F.toll_men(r(d)):
		'beaten': open='Ciocanul mi l-a păstrat Sandu. Bine că dinții mi i-a lăsat.'
		'working': open='Am pus mâna la roată, cum a zis Sandu. Mi-a dat și pâine, ca la om.'
	return open+' Păzesc Poarta de Sus de nouăsprezece ani. Clopotul stă în sat. Pe noi ne ține la zidul Târgului. Ai mei dorm chiar sub zid. Dacă hotarul rămâne dator, iarna bate la ușa lor. Placa o vreau fiindcă știu ce zgârie la zid în nopțile slabe.'

static func _copies(d: Dictionary) -> String:
	var stance := 'Nu-l scriu. Un nume nu-l mai trec eu în locul nimănui, nici ca să-l salvez. Îl las să și-l bată singur, unde vrea el.'
	match CourtFacts.ilinca(d):
		'father': stance='Am scris numele lui Achim pe marginea copiei, ca mărturie: așa s-a citit pe răboj. Tata scria ca să uite alții. Eu scriu ca să nu poată uita nimeni.'
		'apart':
			stance='L-am întrebat întâi pe Achim dacă vrea să-l scriu. A zis da, și l-am scris lângă al meu.' if F.named_self(r(d)) else 'L-am întrebat întâi pe Achim dacă vrea să-l scriu. A ridicat din umeri, așa că n-am scris nimic.'
	var found := 'Și-a găsit singur numele. Asta nu se copiază.'
	if not F.named_self(r(d)): found='Tu i l-ai citit, iar el îl poartă ca pe o haină de la vecin. Vezi să nu i-o ia nimeni de pe umeri.'
	return stance+' '+found+' Hotărârea despre placă nu-i a mea. Eu țin socoteala, să nu se mintă nimeni după.'

static func _zmeu(d: Dictionary) -> String:
	var coin := ''
	if r(d).has('court.costea'): coin=' Are același dinte lipsă ca banii lui Costea.'
	return 'Pe stâlpul pridvorului e bătut un solz de aramă cât palma, de pe vremea vămii.'+coin+' Când îl atingi, arama își amintește un glas adânc, fără grabă: „Eu nu iau nume. Iau mâini, iar mâinile se întorc seara la cină. Voi ați găsit că numele e mai ieftin, fiindcă nu-l plătește cel care hotărăște. Când veți vrea să plătiți cu ce aveți în palme, bateți în solz.”'

static func _tudora(d: Dictionary) -> String:
	if a(d,'copper.sluice')==1:
		return 'Mi-au plecat rogojinile la vale. Am prins una cu vâsla, tocmai când mă gândeam cui i-o vând pe cealaltă. De mâine trec familiile cu luntrea. Când scade apa mă duc la Lina: parii noi îi batem împreună, nu fiecare de pe malul lui.'
	if a(d,'copper.sluice')==0:
		if a(d,'copper.convoy')==0:
			return 'Stuful stă drept și pe sub podul vechi trec încă. Mâine îi duc Linei o rogojină să-și lase cizmele pe ea. Una veche, că pe aia bună și-o plătește.'
		return 'Am trecut dimineață pe lângă stuf și încă se auzea vântul prin el. Nu zic că n-a meritat. Dar data viitoare, până să mute cineva fierul dintr-un pod într-altul, vreau să-mi strige și mie de pe mal.'
	var boat := ''
	if a(d,'copper.convoy')==1: boat=' Și arama de la țăruș cine crezi că o scoate la ape mici? Luntrea mea.'
	return 'Lina vrea scoabe, Șerban vrea placă, vameșii vor clopot. Pe mine m-a întrebat cineva? Stuful meu ține malul de zece ani, fără aramă și fără nume. Dacă deschideți gura din stuf, rogojinile de iarnă se duc la vale. Dacă luați fier din podul vechi, pe unde mai trec cu luntrea la târg?'+boat+' Nu zic nu. Zic să mă întrebați înainte, că după știu și singură să mă supăr.'

static func _quarrel(d: Dictionary) -> String:
	if a(d,'copper.convoy')==1:
		return 'Carul stă la țăruș. Dacă ferec stăvilarul, îmi trebuie fier din podul vechi. Tudora a zis că-mi dă două scoabe dacă-i duc eu oamenii cu barca până punem altele. Ori deschid gârla. Casele scapă, stuful se duce.'
	return 'Avem carul aici. Cu scoabele din el ținem apa la moară. Dacă deschid gârla veche, toate scoabele rămân pentru case, dar Tudora își pierde stuful. Eu pot proba apa în amândouă felurile.'

static func _braces(d: Dictionary) -> String:
	var vote := 'Achim și-a dat cuvântul pentru placă, dacă vrem să punem scoabele deoparte pentru pragurile caselor.'
	if not F.named_self(r(d)): vote='Omul abia a primit numele cu care îl strigăm. Placa lui iese din socoteală. Folosim scoabele din car la probă.'
	return 'Am numărat oamenii de pe ambele maluri. Dacă ferecăm pragul, scoabele din car ne ajung și placa rămâne întreagă. '+vote+' Dacă alegi gârla, nimic din astea nu intră în prag.'

static func _guardian(d: Dictionary) -> String:
	var water := 'Prin ferecătura nouă se aude arama cântând sub apă.'
	if a(d,'copper.sluice')==1: water='Stuful e sub apă până la brâu și se mișcă la fiecare răsuflare.'
	return 'De sub roată se ridică Maica de Aramă. Pe piept îi atârnă o plăcuță întoarsă. „Au strâns tiparul pe mine cât încă îmi știam numele. De câte ori ia clopotul un om, apa se întoarce în răsuflarea mea.” '+water+' Lina ține o funie gudronată: „Pot lega roata și o las acolo, să răsufle sub noi. Apa n-o oprește, dar nici nu ne ia.”'

static func _maica(d: Dictionary) -> String:
	var open := 'Mi-ai rupt cămașa și am răsuflat prima oară fără apă.'
	if a(d,'copper.guardian')==1: open='Ți-am dat plăcuța fiindcă ai deschis clapetele fără să mă lovești.'
	var man := 'Omul din placă e încă pe jumătate la voi; îl simt cum trage de mine.'
	if F.plate_melted(r(d)): man='Omul din placă s-a întors la voi. L-am simțit ieșindu-mi din piept, ca un pește.'
	return open+' Am fost cea dintâi. Turnătorii mi-au spus că, dacă stau în tipar cât se răcește arama, clopotul o să cheme straja. N-a chemat-o. A învățat să cheme oameni. '+man+' Numele meu nu-l scorniți. Dacă se întoarce singur, puneți-l la masă.'

static func _levee(d: Dictionary) -> String:
	var men := 'Pândarul de la convoi a trecut de partea mea și cară cuie.'
	match F.toll_men(r(d)):
		'beaten': men='Printre ei e și omul vămii, cu mâinile goale. Ciocanul i l-a păstrat Sandu.'
		'seated': men='Vameșii care au loc la obște țin și ei de roți, cu oamenii digului.'
	return 'Lina își varsă apa din cizme. „A rămas mâl în angrenaj. Dacă deschidem o roată, apa se întoarce prin cealaltă. Ne trebuie amândouă. Straja digului crede că luăm arama pentru clopot și ține de roți. '+men+' Dacă nu vrei să dai de strajă, trimit oamenii pe acoperișuri. Apa trece mai încet, dar ia pragurile caselor de jos.”'

static func _brothers(d: Dictionary) -> String:
	var at := 'Apa s-a tras din ogoare și piatra de hotar stă iar pe uscat, cu mâl până la brâu.'
	if a(d,'copper.sluice')==1: at='Tudora te duce cu luntrea până la piatra de hotar. Apa îi trece de brâu.'
	return at+' Pe o față, un om ridică un dig cu lopata și sub el sunt cioplite case. Pe cealaltă, alt om sapă o gârlă până la apă și sub el sunt cioplite nume mărunte. Bătrânii le zic Fârtatul și Nefârtatul. Au făcut lunca împreună și s-au certat la urmă: unul voia apa departe de sate, celălalt voia ca apa să aducă înapoi pe cine a luat.'

static func _obste(d: Dictionary) -> String:
	var record := r(d)
	var man := 'Achim stă lângă ușă: „Faceți cum știți. Eu port numele de la voi.”'
	if F.named_self(record): man='Achim s-a ridicat singur: „Dacă merge placa, merg și eu, de bunăvoie. Dar întrebați-mă.”'
	var men := ''
	match F.toll_men(record):
		'seated': men=' Vameșii au loc la masă și cer clopotul.'
		'working': men=' Pândarul de la convoi ține tot cu Lina.'
	var tongue := ''
	if F.tongue_possible(record): tongue=' Pe masă e și aramă pentru o limbă nouă, iar solzul a spus: mâini, nu nume.'
	return 'Rada crestează fiecare vorbă pe un lemn nou. Placa stă pe masă, cu palma lui Achim. Dusă la clopot, întregește bătaia și închide hotarul, dar Achim pleacă de tot. Topită, ni-l lasă și ni-l aduce aminte, dar hotarul intră dator în iarnă. '+man+men+tongue

static func _cast(d: Dictionary) -> String:
	match F.plate_fate(r(d)):
		'bell': return 'Obștea a hotărât, iar eu fac ce știu. Placa pleacă la clopot. Ajută-mă s-o pregătesc cum se cuvine. Nu-i o tablă oarecare: e un om pe care îl ducem la drum.'
		'tongue': return 'Luca avea dreptate, arză-l focul, și acum trebuie să i-o spun în față. Hai să turnăm limba lui, fără cui. Dacă iese strâmbă, o îndreaptă el când se întoarce.'
	return 'Obștea a zis s-o topim. Bine. Dar o topim cu socoteală, nu cum se topește un ceaun spart. Palma din ea e a cuiva.'

static func _return(d: Dictionary) -> String:
	var found := 'El și-a citit singur numele pe răboj. Eu l-am citit pe fața lui.'
	match a(d,'copper.achim'):
		1: found='Tu i-ai spus cum îl cheamă. Eu i-am spus cum îl strigam când era mic: Chimu.'
		2: found='I-am dat cana și m-a strigat mamă înainte să știe cum îl cheamă.'
	return 'Când a intrat arama în stăvilar, apa a răsuflat o dată, ca un om scos din fântână, și m-am trezit cu mâna întinsă după cană. Achim. Băiatul meu. L-am hrănit trei zile ca pe un străin. '+found+' Vameșii zic că hotarul rămâne dator. Să rămână. La iarnă stă Achim de strajă, și eu cu el, cu cana caldă.'

static func _sheet(d: Dictionary) -> String:
	var record := r(d)
	var names := 'Pe foaia cea nouă, Achim și-a bătut singur numele, strâmb, lângă ale minerilor. „Să știți pe cine să strigați dacă mă ia apa.” Oana îl ceartă că a bătut prea adânc.'
	match F.plate_fate(record):
		'bell': names='Pe foaia cea nouă, Rada a bătut cu dalta un singur nume, după slovele de pe răboj: ACHIM. Nimeni nu și-l mai amintește, dar toți îl pot striga. Oana a pus cana dedesubt, cu toarta spre perete.'
		'tongue': names='Pe foaia cea nouă nu e niciun nume de plată. Sunt numele celor care au jurat strajă cu mâna lor, întâi Achim. Lângă ele, Rada a bătut un solz mic, ca pe răboj: plătit.'
	var maica := ' În colț, două mâini mici încadrează un loc gol pentru Maica. Nimeni nu-i scornește numele.'
	if not F.maica_plate(record): maica=' În colț, cineva a lăsat loc gol pentru femeia de sub roată.'
	var sheet := ' Alături atârnă foaia scoasă din foc, cu marginea arsă.'
	if a(d,'copper.forge')==1:
		sheet=' Locul foii arse a rămas liber. Turnătura lui Luca e în traista ta.'
		if F.plate_fate(record)=='tongue': sheet=' Locul foii arse a rămas liber. Turnătura lui Luca a intrat în limba de strajă.'
	return names+maica+sheet

static func _trail(d: Dictionary) -> String:
	var words := 'Lângă potecă zace dalta lui Luca. A lăsat o crestătură în piatră, drept săgeată, spre creastă.'
	if a(d,'copper.forge')==0: words+=' Du-i vestea că foaia cu nume a scăpat.'
	elif a(d,'copper.forge')==1 and F.plate_fate(r(d))!='tongue': words+=' Turnătorul ți-a dat și bucata turnată. E încă învelită în șorțul lui Luca.'
	match F.plate_fate(r(d)):
		'bell': words+=' Dinspre vale se aude, în sfârșit, a treia bătaie, târzie și grea.'
		'sluice': words+=' În urmă, stăvilarul ferecat desparte apa în două.'
		'melted': words+=' În urmă, Tudora numără cuiele noi pentru case.'
		'tongue': words+=' Din urmă se aude limba de strajă. Luca ar vrea s-o audă.'
	return words
