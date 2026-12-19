extends RefCounted
## The work travels on to a second site. Existing campaign gates and old completed events stay intact.

const Board = preload('res://regions/relay_board.gd')
const Light = preload('res://regions/glass/interactions/light.gd')
const LightView = preload('res://regions/glass/interactions/light_view.gd')
const LoomView = preload('res://regions/beyond/interactions/loom_view.gd')
const BOARDS := ['court.press','copper.flume','glass.beacons','beyond.fallcloth']
const SIGNALS := [
	{'name':'Piatra de întors','rows':['A..m.....','.........','.........','.asm....!','.........'],
		'voice':'Lampa caldă trebuie să cadă pe urma de călcâi, nu pe piatra care seamănă cu un obraz. Urmărește dâra pe lângă oblon.',
		'hint':'Cotește lampa în jos la prima ramă, apoi întoarce lumina spre stânga. Deschide oblonul de pe drum.', 'seal':'Probează urma'},
	{'name':'Oblonul păzit','rows':['.....B...','A.m..m..!','.........','a.m......','.....b...'],
		'voice':'Fârtatul ține liber locul oblonului de jos. Poți duce raza rece drept la piatră, fără s-o întorci spre oameni.',
		'hint':'Lasă raza rece dreaptă prin rama de sus. Raza caldă coboară la a doua ramă și apoi merge la stânga.', 'seal':'Cere răspunsul de jos'},
	{'name':'Rama luată de la hău','rows':['......B..','A..m..s.!','..b...m..','a..m..#..','.........'],
		'voice':'Fârtatul a luat capătul cel mai apropiat de hău. Nefârtatul a fixat rama rece în stânga. Raza trece pe la oblon și se oprește înainte de zid.',
		'hint':'Sub oblon cotește lumina rece spre stânga. Pentru lampa caldă, coboară raza prin rama de lângă izvor și întoarce-o la ultima ramă.', 'seal':'Cere răspunsul de jos'},
]
const EVENTS := {
	'court.press': {'at':'court.laundry','title':'Hârtia de sub pecete · Ridică scrisul','needs':['court.register'],'optional':true},
	'court.press_done': {'at':'court.sava','title':'Hârtia de sub pecete · Du trasul la Sava','needs':['court.press'],'choices':['Lasă trasul la strană','Împarte filele celor pomeniți'],'optional':true},
	'copper.flume': {'at':'copper.breach','title':'Cupa de probă · Măsoară viitura','needs':['copper.tally'],'optional':true},
	'copper.flume_done': {'at':'copper.shelter','title':'Cupa de probă · Alege cu Oana cine o ține','needs':['copper.flume'],'choices':['Lasă cupa la car','Lasă cupa la adăpost'],'optional':true},
	'glass.beacons': {'at':'glass.signal','title':'Două lumini · Probează semnalul fraților','needs':['glass.brothers'],'optional':true},
	'glass.beacons_done': {'at':'glass.hearth','title':'Două lumini · Arată-i semnalul Dobrei','needs':['glass.beacons'],'choices':['Fă semn vârfului','Fă semn celor din vale'],'optional':true},
	'beyond.fallcloth': {'at':'beyond.table','title':'Pânza de la ușă · Țese tivul de iarnă','needs':['beyond.promise'],'optional':true},
	'beyond.fallcloth_done': {'at':'beyond.well','title':'Pânza de la ușă · Alege cui îi lași tivul','needs':['beyond.fallcloth'],'choices':['Lasă pânza la ușa de schimb','Du pânza Saftei la moară'],'optional':true},
}
const START := {
	'court.register':['Ilinca','La spălătorie se usucă o hârtie de cârpă. Sava zice că-i din același teanc cu pomelnicul. Apa i-a luat cerneala, dar n-a netezit ce-a apăsat pana. Dacă ridici scrisul, vino cu foaia la strană.'],
	'copper.tally':['Rada, păstrătoarea răbojurilor','Lina a lăsat la spărtura digului trei cupe crestate. Când mai vine apa n-o să avem timp să socotim din ochi. Încearcă-le cât e apă numai până la glezne, apoi vezi unde vrea Oana să țină cupa.'],
	'glass.brothers':['Fârtatul','Sting semnalul de lângă hău. Am văzut oameni urmând lumina drept pe gheață. Dacă rămân aici îți țin eu oblonul; dacă cobor, ia cu tine cheia de la rama rece. Frate-meu poate să lase lampă, nu poate să-mi facă mie pază.'],
	'beyond.promise':['Mărioara','La război am lăsat urzeală pentru ușa de iarnă. Nefârtatul a adus inelele; fratele lui a scos unul, să poată ridica pânza cu cotul. Îi probez tivul când vii la fântână. Nu-l tăia să-l faci loc pentru slove.'],
}
const PAGES := {
	'court.press':['Ilinca','Pe foaie se simt două apăsări. Încearcă întâi trestia, apoi pana. Urma pe care o fac amândouă e îndoiala din hârtie, nu scrisul.'],
	'court.press_done':['Dascălul Sava','Pe dos se vede cine a ținut foaia, nu cine a iscălit cu pecetea. Rada poate lua o copie pe la luncă. Dar pe asta? O țin la strană, s-o vadă toți, ori dau fiecărei case fila ei?'],
	'copper.flume':['Lina de la stăvilar','La prima undă leagă cupa de vad. Măsoară și vârful viiturii și scăderea; lasă zăvorul casei închis cât se întoarce apa. Semnul îl fac după ce vezi toate trei apele.'],
	'copper.flume_done':['Oana din stuf','La rampă o poate citi oricine duce carul. La ușa mea o citim cei cărora ne intră apa pe sub prag. Nu avem decât o cupă cu toate crestăturile. Unde o leg?'],
	'glass.beacons':['Nefârtatul','Am aprins a doua lampă, dar n-am pus-o unde era a fratelui meu. Un semn de întors acasă nu-i totuna cu o poruncă să urci. Caută întâi piatra, apoi ieșirea; nu trimite raza spre chipuri.'],
	'glass.beacons_done':['Dobra','Cu o lumină izgonești alt întuneric, nu toată noaptea. Întorc rama către cei de la cornișă sau către cei care așteaptă jos? Las un semn numai dacă se poate stinge de la capătul celălalt.'],
	'beyond.fallcloth':['Mărioara','Pentru asta nu-ți dau slove. Ține tivul cu ochiuri opuse, ca să nu se strângă după ce-l udă zăpada. Lasă capetele libere să poți prinde pânza cu o mână.'],
	'beyond.fallcloth_done':['Mărioara','Am tras de tiv cu mâinile ude. N-a fugit niciun ochi. Aici intră vânt la omul de schimb. La moară intră pe sub ușă când ridică Safta sacii. Dacă trimit pânza peste prag, o trimit întreagă.'],
}
# Plays only when the receiving scene is heard after the work. Winter staging also reads the record.
const DELIVERY := {
	'copper.tally':['court.press_done','Rada, păstrătoarea răbojurilor',
		'La strană am tras cu degetul peste foaia pusă de voi la vedere. Mi-am adus răbojul să pun anii lângă scrisul ei, nu peste el.',
		'Mi-au adus numai fila lor. Pe celelalte nu le-am cerut. Încape în răboj și scrisul pe care omul îl dă, nu doar ce-i iau eu.'],
	'glass.ruxandra':['copper.flume_done','Ruxandra',
		'Cărăușii au citit cupa la rampă și au așteptat să scadă apa. A urcat carul cu pături întreg. Le împart în seara asta, înaintea vântului.',
		'Oana a citit cupa din ușă și i-a chemat la adăpost pe cei de pe mal. Gavril a rămas cu caii. Îi cobor eu o pătură; drumul îl știe mai bine decât mine.'],
	'beyond.threshold':['glass.beacons_done','Clopotarul',
		'La lumina dinspre cornișă Iovan a văzut unde lipsește o piatră. A scos pe ceilalți pe lângă zid, unul câte unul. Nu le-a cerut numele la trecere.',
		'Din vale s-a văzut lumina Dobrei. Cine-a avut om pe muchie a ridicat felinarul la geam. Iovan a coborât abia când a văzut răspunsul.'],
	'valley.winter':['beyond.fallcloth_done','Morărița Safta',
		'Iovan a bătut inelele în ușa de schimb. Un om poate împinge pânza cu umărul; nu mai dă drumul felinarului ca să caute zăvorul.',
		'Am prins eu pânza la moară, peste crăpătura de sub ușă. Ionuț a zis că-i bună și de pătură. I-am zis să-și găsească măcar una fără inele.'],
}

static func _say(row: Array) -> Dictionary:
	return {'speaker':row[0],'words':row[1]}

static func page(id: String) -> Dictionary:
	return _say(PAGES[id])

static func lead(id: String, record: Dictionary) -> Array:
	var pages := []
	if DELIVERY.has(id):
		var handoff: Array=DELIVERY[id]
		if record.has(handoff[0]): pages.append(_say([handoff[1],handoff[2+int(record[handoff[0]])]]))
	if START.has(id): pages.append(_say(START[id]))
	if id in BOARDS: pages.append(page(id))
	return pages

static func pending(region: String, record: Dictionary) -> String:
	for id in EVENTS:
		if id.begins_with(region+'.') and not record.has(id) and record.has(EVENTS[id].needs[0]): return id
	return ''

static func board(id: String, record: Dictionary) -> Control:
	match id:
		'glass.beacons':
			var view:=LightView.new()
			var stays := int(record['glass.brothers'])==0
			view.sim=Light.new(true)
			view.sim.rooms=[SIGNALS[0],SIGNALS[1] if stays else SIGNALS[2]]
			view.sim.reset_room()
			view.work_title='Două lumini'
			view.work_finished='De jos răspunde o lumină. Acoperi lampa până vine următorul om de schimb.'
			return view
		'beyond.fallcloth':
			var view:=LoomView.new()
			view.sim.patterns=['+..-..+', 'x.+..-x', 'x..+.xx', '.x.-.x.']
			view.sim.rows_needed=view.sim.patterns.size()
			return view
		_:
			var view:=Board.new()
			view.id=id
			return view
