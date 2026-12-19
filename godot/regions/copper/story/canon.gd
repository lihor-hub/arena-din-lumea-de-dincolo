extends RefCounted
## Shared tables for the other copper lanes. Nothing here mutates state.

const F = preload('res://regions/copper/story/facts.gd')

## Display name -> [role, where they stand, what they want]. Speakers in scenes.gd use these names.
const CAST := {
	'Rada, păstrătoarea răbojurilor': ['ține socoteala arămarilor pe răboj', 'copper.toll', 'Nicio aramă nu pleacă în numele celor care au scos-o fără să fie întrebați. Vrea să afle cine ținea celălalt capăt al răbojului.'],
	'Șerban, turnătorul': ['turnătorul, meșterul lui Luca la aramă', 'copper.forge', 'Să termine placa Clopotului Învoielii cum s-a comandat; îl roade că Luca avea poate dreptate.'],
	'Lina de la stăvilar': ['ține stăvilarul și cotele apei', 'copper.sluice, apoi copper.wheel', 'Scoabele și arama din convoi la stăvilar, înainte de apa mare. Nu crede în clopote, crede în var pe stâlp.'],
	'Sandu, păzitorul convoiului': ['păzitorul convoiului, a ținut frâna trei zile', 'copper.convoy, apoi copper.watch', 'Să-și ducă oamenii și carul la adăpost. Se teme că i se va șterge și lui cineva din minte.'],
	'Tudora, luntrașa': ['luntrașa, stăpâna stufului', 'copper.workers', 'Să fie întrebată înainte să se ia fier din podul vechi sau să se inunde stuful.'],
	'Oana din stuf': ['bătrâna care primește oamenii scoși din apă; mama lui Achim', 'copper.shelter', 'Pune cana cu toarta spre ușă pentru cineva pe care nu-l mai știe.'],
	'Omul fără nume': ['căruțașul convoiului, pe jumătate luat de a treia bătaie', 'copper.shelter', 'Să știe ce are de dus și unde e acasă. Numele îl află singur sau îl împrumută.'],
	'Achim': ['același om, după ce și-a regăsit sau primit numele', 'copper.shelter, apoi copper.workers', 'Să fie întrebat dacă placa cu palma lui merge la clopot.'],
	'Maica de Aramă': ['cea dintâi plată a Clopotului Învoielii, sub roata stăvilarului', 'copper.wheel', 'Să nu-i scornească nimeni numele; dacă se întoarce singur, să fie pus la masă.'],
	'Pavel, omul vămii': ['vameșul de la Poarta de Sus, omul cu ciocanul de la frână', 'copper.watch', 'Placa la clopot, ca hotarul să nu rămână dator; are nevastă și copii sub zidul târgului.'],
	'Ilinca': ['fiica lui Mircea, martora cu copiile', 'copper.names', 'Să afle unde a căzut a treia bătaie. Își ține singură socoteala.'],
	'Petru, vânătorul': ['tatăl lui Mihai, opțional', 'copper.petru', 'Le arată minerilor schimbul de strajă de la vad.'],
}

## Story stations on the copper floor. The ids are the world lane's; these notes say what happens there.
const SITES := {
	'copper.names': ['Foile cu nume','Sosirea; Ilinca cu copiile; la final, foaia cea nouă.'],
	'copper.toll': ['Răbojul de bir','Rada; răbojul despicat; planșa Răbojul întreg.'],
	'copper.forge': ['Vatra lui Șerban','Placa de clopot; șorțul lui Luca; foaia sau turnătura; planșa de după obște.'],
	'copper.sluice': ['Stăvilarul cel Nou','Lina; cearta pentru aramă; planșa stăvilarului.'],
	'copper.convoy': ['Convoiul de la Digul Rupt','Frâna (lupta convoy) și planșa de pe grind.'],
	'copper.shelter': ['Odaia din stuf','Oana, omul fără nume, numele lui Achim, întoarcerea.'],
	'copper.cupboard': ['Cana de la vatră','Cana Oanei poate fi cercetată înainte de alegerea numelui.'],
	'copper.watch': ['Straja vadului','Sandu și placa de clopot cu palma lui Achim; Pavel, omul vămii.'],
	'copper.workers': ['Pridvorul arămarilor','Tudora și obștea care hotărăște placa.'],
	'copper.scale': ['Stâlpul cu solzul','Urma Zmeului cel Bătrân, înainte sau după obște.'],
	'copper.wheel': ['Roata de la stăvilar','Maica de Aramă (lupta guardian) și vorba ei.'],
	'copper.breach': ['Ruptura din dig','Planșa Urmele convoiului; roțile digului (lupta levee), numai pe ramura cu stuful sub apă.'],
	'copper.silt': ['Ogoarele înecate','Piatra de hotar a Fârtatului și a Nefârtatului.'],
	'copper.trail': ['Dalta de pe potecă','Urma lui Luca spre creastă.'],
}

## Story-only people for the people lane to merge into cast(data): name -> [Folk id, site, offset].
static func cast(data: Dictionary) -> Dictionary:
	var record: Dictionary = data.get('bells',{}).get('events',{})
	var out := {}
	if record.has('copper.convoy') and not record.has('copper.achim'):
		out['Omul fără nume']=['villager','copper.shelter',Vector3(-.95,0,-.45)]
	elif record.has('copper.achim'):
		var at := F.gathering(record)
		if at.is_empty(): at='copper.shelter'
		if F.plate_fate(record)!='bell' or not record.has('copper.cast'):
			var spot := Vector3(-.95,0,-.45) if at=='copper.shelter' else Vector3(-1.35,0,1.08)
			out['Achim']=['villager',at,spot]
	if record.has('copper.convoy_guard'):
		var at := F.gathering(record)
		if at.is_empty(): at='copper.watch'
		var spot := Vector3(1.75,0,.45) if at=='copper.forge' else Vector3(1.13,0,.24)
		out['Pavel, omul vămii']=['fort',at,spot]
	if record.has('copper.guardian') and F.maica_plate(record) and not record.has('copper.sheet'):
		out['Maica de Aramă']=['shrine','copper.wheel',Vector3(-.14,0,1.06)]
	return out

## Ground-level dressing that shows what changed. Rows use the RegionSpace prop format
## [centre, size, colour, event, answer?]; all stay under .28 m so they never block a path.
const PROPS := [
	[Vector3(-18.3,.04,-11.4),Vector3(.86,.08,.12),'a57a52','copper.join'],
	[Vector3(-8.5,.05,9.4),Vector3(.24,.1,.24),'5f8a62','copper.achim',2],
	[Vector3(5.4,.05,3.9),Vector3(.42,.06,.32),'d4a06a','copper.guardian',0],
	[Vector3(5.4,.05,3.9),Vector3(.42,.06,.32),'e8c08a','copper.guardian',1],
	[Vector3(-21.2,.12,-3.2),Vector3(1.4,.24,.5),'6a5a48','copper.levee_guard',2],
]

## Facts established here. Later chapters may build on them, not rewrite them.
const FACTS := [
	'A treia bătaie de la Sânziene a căzut în luncă, nu în vale: a chemat numele din cea mai nouă aramă, placa de clopot pe care Achim a încărcat-o cu mâinile goale.',
	'Placa n-a ajuns la clopot, fiindcă vameșii au oprit convoiul la Digul Rupt. De aceea bătaia a rămas neîntreagă, Achim a rămas pe jumătate aici, iar apa de dincolo urcă noaptea.',
	'Rada arde numele peste despicătura răbojului. Numele se citește numai cu ambele jumătăți.',
	'Maica de Aramă a fost cea dintâi plată a Clopotului Învoielii. Turnătorii i-au promis că limba va chema straja. De câte ori ia clopotul un om, ea răsuflă apă peste luncă.',
	'Iovan a turnat limba Clopotului Morții să cheme straja; Luca vrea o limbă de Învoială fără cui, care să sune când vin oamenii, nu când pleacă unul.',
	'Zmeul cel Bătrân cere mâini, nu nume, iar mâinile se întorc seara acasă. Solzul din pridvor îi păstrează glasul.',
	'Fârtatul a ridicat digul pentru sate; Nefârtatul a săpat gârla ca apa să aducă înapoi pe cine a luat.',
]
