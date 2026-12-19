extends RefCounted
## Each slip carries the corroboration it needs on the left and what it proves on the right.

const ROUNDS := [
	{
		'name':'Cine lipsește din vale',
		'brief':'Ilinca: „Cu ce se începe când numele lipsește? Pune întâi lucrul rămas, apoi urma de pe el și la urmă dovada cui îi aparține.”',
		'objection':'Stanca: „O literă ori un solz pot fi ale oricui. Cine, în afară de tine, a simțit lipsa?”',
		'hint':'Cununa păstrează o floare de anul trecut. Războiul păstrează lucrul a două mâini. Cui i-ar lipsi fiecare?',
		'cards':[
			['Războiul Sandei','La cătun, două mâini au lucrat la aceeași pânză. Una a lăsat un semn în margine.'],
			['Cununa de la clopot','În cunună au rămas o floare veche și un solz de aramă.'],
			['M-ul din margine','Trei fire albastre și un M cusut strâmb: fata își deosebea lucrul de al mamei.'],
			['Solzul din cunună','Arama păstrează un chip. Tu l-ai recunoscut când ai strâns solzul.'],
			['Ultimul rând','Pomelnicul încă o numește pe Mărioara, fiica Sandei. Rândul e scris de ieri.'],
			['Coaja din strachină','Când a strâns și el arama, Luca și-a amintit cine îi lăsa coaja.'],
			['Pânza breslei','Stanca a recunoscut M-ul din tivul lucrului adus de Sanda. A uitat însă chipul copilei.'],
			['Cele două străchini','Înainte să atingă arama, Luca a pus două străchini. Nu știa pe cine așteaptă.'],
		],
	},
	{
		'name':'Ce lasă în urmă plata',
		'brief':'Sava: „Pune mai întâi o lipsă pe care ai văzut-o, apoi semnul că lipsește un om. Abia după aceea scrie numele.”',
		'objection':'Vochița: „Poate că numai eu țin minte greșit. Cine mai poate spune că a fost o plată?”',
		'hint':'Poți urmări familia lui Dinu prin carte și scutec sau pe Costea de la paturile bolniței până la Mircea.',
		'cards':[
			['Leagănul cu surcele','Cineva a păstrat un leagăn, dar nu mai știe pentru ce copil.'],
			['Ulciorul fără bolnav','Iana ți-a arătat ulciorul fără om. Costea are dorul, dar stă sub cheie.'],
			['Cartea de botez','Rândul albit păstrează numele părinților și al nașei, în anul fără nume din pomelnic.'],
			['Banul cu solzi','Costea a ținut banul și și-a amintit cântecul mamei. Numele n-a venit cu glasul.'],
			['Scutecul în lumină','Găurile acului scriu SÂNZIANA în pânza pe care o recunoaște Vochița.'],
			['Numele Smarandei','Mircea își amintește că a scris numele Smarandei când Costea avea cinci ani.'],
			['Crestăturile lui Sava','Sava are o crestătură fără nume. Pomenește un om, deși în cimitir nu e mormânt.'],
			['Anii răzuiți','Pomelnicul pune ștergerea în socoteala clopotelor, din șapte în șapte ani.'],
		],
	},
	{
		'name':'Cine a putut să se împotrivească',
		'brief':'Stanca: „Așază întâi ce a făcut curtea, apoi ce a rămas în scris. La urmă pune ce n-a putut hotărî pana.”',
		'objection':'Ilinca: „Nu las pe nimeni să-și ducă vina singur. Adu și vorba cuiva care a văzut cealaltă cale.”',
		'hint':'Mircea a pus o dată, apoi a lăsat un an gol. Stroe a poruncit să fie închis omul care știa de alt bir.',
		'cards':[
			['Data lui Mircea','Mircea a recunoscut că a înscris data pe tăbliță înainte de judecată.'],
			['Porunca lui Stroe','Banul a cerut să nu intre nimeni la Costea înainte de Sfat.'],
			['Anul lăsat gol','„N-am scris. A ales clopotul.” În pomelnic e mâna lui Mircea.'],
			['Semnele din margine','În loc de mărturie, pomelnicul ține o cheie, un ulcior și alte semne ale celor uitați.'],
			['Rândul alb de la botez','În anul fără nume, clopotul a luat o copilă de trei zile.'],
			['Ce știa Costea','Zmeul îi spusese că există alt preț. Omul uitat n-a fost întrebat dacă vrea să-l plătească pe cel vechi.'],
			['Ilinca la clopot','Ilinca a aflat că pana trece mai departe. Dacă o lasă acolo, tăcerea ei va trece drept învoire.'],
			['Oferta amintită de Costea','Costea a cerut numele mamei înainte de mărturie. Nimeni nu i-ar fi dat puterea s-o aducă înapoi cu pana.'],
		],
	},
]
const TERMS := [
	['Cartea de botez','Pune întâi cartea de botez. Sfatul va vedea ce le lipsește familiilor înainte să audă cine a dat porunca.','Sava întoarce cartea către bresle. Stroe îi cere străjii să asculte și cei din prag. Un tată întinde mâna spre rândul nelucrat și se oprește înainte să pună degetul pe el.'],
	['Anii răzuiți','Pune întâi anii răzuiți. Sfatul va vorbi despre socoteala curții; nu pune nicio rudă să răspundă în locul celui care a poruncit.','Ilinca ține foile către lumină. Când socoteala se aude dintr-un capăt în altul, Stroe spune că la o asemenea plată nu mai ajung oamenii din odaie; s-o audă adunarea.'],
	['Mărturia lui Costea','Pune întâi mărturia lui Costea. El spune că a existat o altă plată. Sfatul va auzi și ce a cerut el înainte de a veni să vorbească.','Costea își ia ochii de la masă când spune de vama Zmeului. Oamenii din spate se apropie. Vor să audă cu ce puteau plăti dacă nu cu oameni și de ce n-au fost întrebați.'],
]

static func deck(round_index: int, data: Dictionary) -> Array:
	var cards: Array = ROUNDS[round_index].cards.duplicate(true)
	if round_index==2 and has_guard_record(data):
		cards[7]=['Condica de chei','În culoar ai găsit o încăpere cu număr, fără nume. Stroe îi ținea cheia celui care știa de alt bir.']
	if round_index==2 and data.bells.events.get('court.belfry',2)==2:
		cards[6]=['Pana luată de Ilinca','Ilinca a urcat singură și l-a oprit pe Mircea să mai scrie.']
	return cards

static func has_guard_record(data: Dictionary) -> bool:
	return data.bells.events.get('court.passage',-1)==0

static func review(slots: Array, cross: bool) -> String:
	var count := 4 if cross else 3
	for i in count:
		if slots[i]<0: return 'Locul %d a rămas gol.'%(i+1)
	var side: int = slots[0]%2
	for i in count:
		if slots[i]!=2*i+side:
			if i==0: return 'Începe cu urma găsită, apoi spune cine sau ce o lămurește.'
			if i==3: return 'Martorul acesta nu răspunde pricinii pe care ai pus-o întâi.'
			return 'Nu se leagă. Citește foile alese: următoarea trebuie să lămurească urma dinainte.'
	return ''
