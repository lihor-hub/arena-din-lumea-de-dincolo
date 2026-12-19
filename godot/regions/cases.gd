extends RefCounted
## Each case has two independent observations and a decision. Evidence uses the same
## transaction, slot and validation as the rest of the Bells story.

const INTRO := {'court':'court.register', 'copper':'copper.tally', 'glass':'glass.ruxandra', 'beyond':'beyond.threshold'}
# id: [question, [site, speaker, observation], [site, speaker, observation],
#      [site, witness, finding, choices, consequences], hearing]
const CASES := {
	'court.selvedge': ['Cusătura de pe dos',
		['court.fus','Femeia cu fusul','Litia croia pe dos, ca stângacii. Uite: trei cruci, pe urmă două. Când țineam amândouă cearșaful, ne întâlneau acele la mijloc.'],
		['court.church','Dosul icoanei','Pânza de sub rama icoanei are cinci cruci, în același mers. Pe tiv stă scris „Litia, lada cu zestre”. Însemnarea despre danie de pe ramă poartă însă pecetea breslei.'],
		['court.sava','Dascălul Sava','Breasla a dat scândura. Litia a dat pânza și mâna ei. Dacă le trec laolaltă iar, peste un an tot o pecete o să se vadă, nu o femeie.',
			['Citește dania la Sfat','Îndreaptă registrul bisericii'],
			['Citesc eu la Sfat. Pun pânza pe masă cu dosul în sus. Cine crede că au cusut-o pecețile să arate urmele de ac.', 'Schimb rândul chiar azi. La strană pun pânza deasupra zapisului; nu mai pun pecetea peste numele ei.']], 'court.verdict'],
	'court.measure': ['Măsura de la bolniță',
		['court.beds','Iana, de la bolniță','Pe crestătura de jos e sânge uscat. Pe cea de sus e seu de lumânare. Nu cântăreau bolnavii aici, măsurau lumina lăsată fiecăruia.'],
		['court.keys','Nae, temnicerul','Pe tura de noapte, Simion deschidea câte o ușă cu crestătură. După a treia bătaie, cheia a rămas în yală. Mi-au pus mie lipsa de lumânări în cârcă.'],
		['court.iana','Iana, de la bolniță','Simion a păzit un om, nu o cheie. Și omul a ieșit viu. Pentru seu avem catastif; pentru mâna care l-a ținut pe bolnav, nu.',
			['Cheamă-l pe Nae ca martor','Înscrie schimbul fără numele lui Nae'],
			['Nae vine la ușă cu cheia la vedere. Nu-l pun să jure pe nimic; îl rog să arate care crestătură înseamnă noapte.', 'Pun la dosar schimbul, fără slujbaș. Ia cheia de schimb: deschide și zăvorul de apus al clopotniței. Dacă ai fost deja, o las următorului om de strajă.']], 'court.verdict'],
	'court.bread': ['Masa cu șase blide',
		['court.home','O scândură de masă','În lemn sunt șase cercuri lăsate de funduri fierbinți. Al șaselea, la capăt, e cât un căuc. Aici mânca un copil, nu un om venit la lucru.'],
		['court.font','O panglică de botez','Pe panglică sunt cinci noduri și, lângă tiv, încă unul abia început. Șnurul cu pecete al Sfatului intră numai prin nodurile strânse.'],
		['court.anica','Anica, brutăreasa','Când se împarte făina, se numără nodurile. Nu-i treaba copilului că n-au apucat să-l treacă. Un blid mărunt golește pântecul tot așa de bine ca al meu.',
			['Cere o măsură pentru a șasea gură','Lasă-i Anicăi cuptorul obștii'],
			['Cer măsura în fața breslelor. Vin cu căucul, să nu pună în el șase vorbe și nimic de mâncare.', 'Deschid cuptorul celor cu blid la masă, nu numai celor cu nod pe panglică. Eu țin socoteala lemnelor, nu a gurilor.']], 'court.verdict'],
	'copper.flour': ['Făina de sub dig',
		['copper.wheel','Vatra morii','Sub roată, sacii de făină sunt uscați; deasupra lor se vede o dungă albă. La apa de anul trecut, Lina a înălțat policioara cu un cot.'],
		['copper.breach','Spărtura de la dig','Urmele vechi de apă nu duc spre moară, ci spre șesul de unde au venit carele. Când se umple șesul, roata rămâne uscată dar nimeni nu ajunge la ea.'],
		['copper.sluice','Lina de la stăvilar','Nu cer aramă pentru roata mea. Cer să nu trageți apa peste drumul pe care vine grâul. Făină țin; pâine fără grâu nu fac.',
			['Pune scânduri pentru roabe','Mută măcinișul la adăpost'],
			['Pun trecere de scânduri și las pana de rezervă în cui. Dacă ia apa podina, o bat din nou fără să aștept votul pentru placă.', 'Închid moara când apa vine la dungă. Duc făina la adăpost cât e drum. Cine vrea să macine după aia pune mâna cu mine la râșniță.']], 'copper.obste'],
	'copper.wage': ['Banul tăiat',
		['copper.scale','Un ban pus în cumpănă','Pe cant e o crestătură adâncă. Greutatea lipsă e un sfert. În taler, banul tăiat stă lângă trei bani întregi. Niciunul n-are aceeași tăietură.'],
		['copper.convoy','Cuiul de la osie','Sub cui se află patru chituri de aramă, rupte din bani. Nu-s de luat acasă: din ele a fost potrivit jocul osiei.'],
		['copper.workers','Tudora, luntrașa','Vameșul zice că un sfert s-a furat. Eu zic că i-am adus carul întreg, cu tot cu sfertul lui, numai că acum e în osie.',
			['Trece reparația în leafă','Pune piese de schimb la rampă'],
			['Îmi cer leafa întreagă. Pun cuiul pe masă: uite cât îl costă pe căruțaș fiecare ban luat din car.', 'Țin la rampă chituri făcute din resturi. Pun cutia deschisă, nu sub lacătul celui care ne numără banii.']], 'copper.obste'],
	'copper.threadline': ['Hotarul cânepii',
		['copper.silt','Un par de la mal','Cânepa e înnodată cât să arate cât a urcat apa. Deasupra nodului a mai fost un semn, îndreptat spre un prag, nu spre nivelul apei.'],
		['copper.cupboard','Toarta de la ușă','Prin toartă e trecută o cânepă la fel: ține ușa deschisă de două degete. Cine vine pe întuneric știe de fir și n-are nevoie să strige un nume.'],
		['copper.shelter','Oana din stuf','Făcusem semn să știe care ușă e a noastră când se întoarce. Vecinii l-au luat drept semn de apă. Și ușa lor poate rămâne deschisă, dacă știu ce înseamnă.',
			['Pune firul la casele de refugiu','Păstrează firul doar la Oana'],
			['Leg fir la ușile care au loc. Întreb întâi la care. Când vine apa, îi las să bată de două ori, fără alte întrebări.', 'Îl las la ușa mea. Pun o crestătură pe stâlp la locurile de refugiu, să nu încurce nimeni un semn de casă cu porunca de a primi.']], 'copper.obste'],
	'glass.rime': ['Geamul cu brumă pe dinăuntru',
		['glass.infirmary','O fereastră de la bolniță','Bruma crește numai pe rama de sus. La bază, cârpa arată o dungă curată, de parcă cineva ținea mereu deschis un deget de geam.'],
		['glass.ledger','O filă de socoteli','Două coloane: pături duse sus și lumânări aduse jos. Lumânările au funingine numai pe o parte. Nu le stingea frigul, ci suflul din perete.'],
		['glass.shelter','Ruxandra','Vântul din ocnă ajunge la bolniță pe dedesubt. Dacă astupăm tot, bolnavii rămân fără aer. Dacă lăsăm deschis, oglinda vede fiecare suflare.',
			['Scoate fumul prin ușa de sus','Mută paturile de lângă geam'],
			['Pun zăvorul de jos și țin ușa de sus întredeschisă. Când se stinge opaițul, mă uit la flacără, nu la oglindă.', 'Întorc paturile cu capul spre vatră. Las geamul să tragă și spun fiecărui om de ce se vede abur pe partea cealaltă.']], 'glass.costea'],
	'glass.rope': ['Frânghia prea scurtă',
		['glass.shelter','Cuiul de sub prispă','Un colac înnodat la fiecare lungime de braț. Ultimul nod e negru și fără capăt. Frânghia de pe cui e de probă; una la fel a plecat pe munte.'],
		['glass.reflection','Inelul văzut în luciu','În luciu vezi podul de dedesubt: frânghia se freacă de inel, iar un cui întors o ține la fiecare trecere. Cine a numărat nodurile de sus a numărat și unul rămas sub scândură.'],
		['glass.hearth','Dobra','De la vatră îi auzi când cântă. La pod, când tac, afli cine a rămas fără o palmă de funie. N-o lungesc cu alt nume, iau altă funie.',
			['Lasă un colac din partea de jos','Cere cârlig de întoarcere'],
			['Pun lângă inel colacul întreg. Îi las primul nod moale ca să-l poată desface cu mănuși.', 'Cârligul îl bat de partea noastră. Cine se întoarce își prinde funia înainte să schimbe mâna, nu după.']], 'glass.costea'],
	'glass.breathe': ['Semnul de lângă pat',
		['glass.hearth','Desenul de pe o strachină','O liniuță pentru o lingură. Două pentru apă. Cea de-a treia nu e trasă până la capăt. Mâna a lăsat loc pentru altcineva să scrie.'],
		['glass.infirmary','Tablă de lângă un pat','Pe tablă stau șase nume. Mai jos, o liniuță scurtă pe lângă care cineva a scris „auzit”, în loc de „adus”.'],
		['glass.ledger','Ruxandra','Nu mai pun bolnavul să-și strige numele până-l aude oglinda. Cel ce e lângă el poate spune că-l aude. Abia apoi îl întreabă cum îl trecem.',
			['Păstrează locul la condică','Dă fiecărui pat o tăbliță'],
			['Las semnul în condică și nu-l întregesc eu. Pentru omul care vine după noi e loc, nu o identitate de împrumut.', 'Pun câte o tăbliță la căpătâi. Cine vrea își însemnează singur rândul. Ce nu vrea să afle creasta, nu citește călăuza.']], 'glass.costea'],
	'beyond.post': ['Scrisoarea fără adresă',
		['beyond.spindle','Floarea','Am tors un fir mai scurt ca să-l leg la scrisoare. De scris n-am cui, dar de trimis am: Tudosia știe că nu fac niciodată nodul la mijloc.'],
		['beyond.sanziana','Cuiul din poartă','Vecinii nu scriu adrese. Leagă la cui câte un fir, în nodul celui care a dat de veste. Un fir neînnodat e refuz, nu scrisoare pierdută.'],
		['beyond.threshold','Clopotarul','Nu bag nimănui hârtie sub ușă dacă n-o cere. Dar pot face un cui la prag, să știe lumea de unde se ia și unde se lasă.',
			['Pune cuiul de scrisori la prag','Du firele la familii în plicuri'],
			['Pun un cui la prag, la vedere. Țin lângă el și fire neînnodate; nu mai trimit pe nimeni după un răspuns care nu i se datorează.', 'Pun hârtiile în plicuri, nu pe gard. Familia poate întoarce hârtia curată. Îi duc și răspunsul ăsta, cum duc orice veste.']], 'beyond.vigil'],
	'beyond.flats': ['Gârla de sub cuptor',
		['beyond.well','Dâra din fântână','În apă vezi malul de sub stăvilar. O dâră de funingine merge împotriva gârlei: când se umflă apa, intră pe sub case înainte să treacă de pod.'],
		['beyond.smaranda','Cuptorul Smarandei','Vatra e afumată pe dinăuntru și spălată pe dinafară. Pe ultima cărămidă e o tăietură: dacă apa ajunge acolo, jarul poate scoate ivărul din ușă.'],
		['beyond.iovan','Iovan','Dacă scot ivărul acum, se deschide ușa când vine apa. Dacă las cuptorul, trebuie să punem un jgheab înainte să ude a doua cărămidă.',
			['Deschide ieșirea din curtea olarului','Sapă șanțul după semnul Smarandei'],
			['Scot ivărul. Nu mut pe nimeni din casă cu sila, dar pun în prag un scaun să iasă deasupra apei.', 'Las capătul șanțului liber. Când scade apa sub prima cărămidă, cuiul din stânga iese dacă îl miști între două unde. De celălalt să nu te atingi.']], 'beyond.vigil'],
	'beyond.bellrope': ['Nodul celui de la capăt',
		['beyond.pages','Funia de lângă uși','La un capăt se văd mâini pe amândouă fețele lemnului; la celălalt, scoaba ascunde o tăietură. Aici funia se putea opri de jos, cât încă era întreagă.'],
		['beyond.wall','Scândura cu nume','Nefârtatul a copiat anul lângă fiecare nume. La cei din ocnă rămân două date: una de coborâre și una de pecetluire. Niciuna nu spune când a cedat funia.'],
		['beyond.nefartatul','Nefârtatul','Zmeul nu a rupt funia. A lăsat pe altcineva să taie ieșirea. Pentru prima nu-l judec. Pentru a doua vreau să dea seamă cu mâna pe scoabă.',
			['Pune scoaba la vedere','Cere zăvor din amândouă părțile'],
			['Pun scoaba pe masa de priveghi. Trebuie să putem arăta lucrul, nu doar omul pe care ne vine să-l învinuim.', 'Las o manetă și aici, nu doar în vale. Nu-i drept ca un singur braț să poată ține ieșirea încuiată.']], 'beyond.vigil'],
}

const REPORTS := {
	'court.selvedge':['Cu dosul în sus, dacă vreți să vedeți cusătura. Litia n-a semnat cu pecetea, a semnat cu mâna stângă.', 'Am îndreptat cartea de la strană. Niciun zapciu nu șterge slova cât stă pânza pe ea.'],
	'court.measure':['Nae e la ușă cu cheia. Nu-i dați voi vorbe. Lăsați-l să arate pe prag cine a fost de schimb.', 'Rândul schimbului e în dosar. Numele de pe cheie nu intră la strigare.'],
	'court.bread':['Puneți măsura lângă pecete. Pecetea nu cere de mâncare. Copilul cere.', 'Cuptorul e încălzit. Cine a adus făină azi nu mănâncă singur.'],
	'copper.flour':['Am încercat scândurile cu roaba goală. Întâi trece omul, apoi făina.', 'Am dus făina la adăpost. Când mai vine apă, hotărâm de la masă, nu cu sacul în spinare.'],
	'copper.wage':['Cuiul e pe masă. Sfertul de ban ține carul întreg până la voi. Treceți-l la socoteală.', 'Piesele sunt la rampă; cine ia una pune alta când se întoarce, nu când i se cere banul.'],
	'copper.threadline':['Cine a pus cânepă a zis da cu gura lui. Nu mutați semnul la altă poartă.', 'Crestăturile arată loc de adăpost. Firul de la ușa mea îi arată unui om că mai are casă.'],
	'glass.rime':['Trage ușa de sus. Oglinda vede acum fumul, nu cine respiră în pat.', 'Am întors paturile spre vatră. Cine vrea să se vadă în geam se ridică singur.'],
	'glass.rope':['Colacul e la inel, cu nodul moale. Lasă-l acolo și la întoarcere.', 'Am bătut cârligul cu vârful întors în pământ. Acum poți lega și când bate vântul dincoace.'],
	'glass.breathe':['Nu mai stingem liniuța din carte. Când vine un om, îl întrebăm cu ce semn vrea s-o umple.', 'La căpătâi e tăbliță, nu ordin. De șters, tot ei au cârpa.'],
	'beyond.post':['Cuiul stă la prag. Cine n-a răspuns nu e de adus cu forța la priveghi.', 'Am primit și un plic gol. L-am înapoiat închis. Nu era al meu să-l desfac.'],
	'beyond.flats':['Ivărul e scos și scaunul e la prag. Cine rămâne poate ieși și când găsește ușa grea.', 'Am dat drumul în șanț. Sub vatră nu mai vine apa la prima undă.'],
	'beyond.bellrope':['Scoaba e aici. Pune-o la loc dacă vrei s-o mai poată cerceta și altcineva.', 'Zăvorul are două mânere. Să nu bată nimeni unul în cuie când rămâne singur la schimb.'],
}

static var events := _make_events()

static func _make_events() -> Dictionary:
	var result := {}
	for id in CASES:
		var case: Array = CASES[id]
		var start: String = INTRO[id.get_slice('.',0)]
		for i in [1,2]:
			result[id+'.'+str(i)]={'at':case[i][0],'title':case[0]+' · urmă','needs':[start],'optional':true}
		result[id]={'at':case[3][0],'title':case[0]+' · hotărâre','needs':[id+'.1',id+'.2'],'choices':case[3][3],'optional':true}
	return result

static func page(id: String) -> Dictionary:
	var key := id.get_slice('.',0)+'.'+id.get_slice('.',1)
	var part := 3 if key==id else int(id.get_slice('.',2))
	var evidence: Array = CASES[key][part]
	return {'speaker':evidence[1],'words':evidence[2]}

static func consequence(id: String, answer: int) -> Dictionary:
	var witness: Array = CASES[id][3]
	return {'speaker':witness[1],'words':witness[4][answer]}

static func report(id: String, answer: int) -> Dictionary:
	return {'speaker':CASES[id][3][1],'words':REPORTS[id][answer]}

static func hearing(id: String, record: Dictionary) -> Array:
	var pages := []
	for key in CASES:
		if CASES[key][4]==id and record.has(key): pages.append(report(key,int(record[key])))
	return pages
