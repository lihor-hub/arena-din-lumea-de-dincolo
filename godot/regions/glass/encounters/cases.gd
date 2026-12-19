extends RefCounted

const Fighter = preload('res://fighter.gd')
const CASES := {
	'pass': {
		'title': 'Frânghia de la Șaua Spartă', 'speaker': 'Omul de pe poliță',
		'words': '„Nu coborî după mine. Cioburile au cizmele mele și știu scurtătura, da’ nu știu să facă un nod. Dă-mi capătul frânghiei. Întinde-l la belciug și mă ridic eu.”',
		'intro': 'Cei doi îți taie drumul pe rând. Poți să-i dobori sau să iei frânghia de lângă omul de pe poliță și s-o întinzi la belciugul de jos. Omul se trage singur în sus.',
		'objective': 'Ajungi la omul de pe poliță și iei capătul frânghiei.',
		'alternative': 'Omul ajunge cu genunchii la belciug. „Am încă două picioare.” Le numără cu mâna înainte să se ridice. Își ia frânghia și pornește spre bolniță.',
		'arms': 'Cel cu scutul își pierde chipul. Celălalt mai face un pas în cizmele care nu-s ale lui. Omul de pe poliță îți prinde mâna și se ridică.',
		'coins': 14, 'foes': ['shield', 'runner'],
		'riposte': 'Își înfige călcâiele · Parează sau fă loc',
		'homes': [Vector3(-1.5, 0, -.85), Vector3(2.4, 0, -1.6)],
		'stations': [[Vector3(-4.3, 0, -2.45), 'Capătul frânghiei'], [Vector3(4.05, 0, 2.45), 'Belciugul']],
	},
	'mine': {
		'title': 'Tirantul galeriei', 'speaker': 'Galeria tăiată de vânt',
		'words': 'Un ciocan mai bate în gol la capătul șinei. Sub el, pana de bronz a troliului a intrat strâmb. Zărești o cocă mică de pâine pe traversă. Cineva a pus-o acolo cu coaja în sus, să nu tragă apă.',
		'intro': 'Urma cu ciocan lovește drept înainte. Adu-l pe partea cealaltă a penei de bronz. Când ridică ciocanul spre tine, fă un pas în lături. Dacă lovește pana, maneta se eliberează. O poți trage cu E sau poți doborî urma.',
		'objective': 'Fă ciocanul să atingă pana de bronz ridicată pe șină.',
		'alternative': 'Troliul prinde greutatea. Ciocanul se lasă odată cu platforma și rămâne acolo. Pâinea e tare numai la coajă.',
		'arms': 'Ciocanul rămâne în șină. Cu el poți bate pana strâmbă din troliu. Așezi pâinea pe margine, unde o vede și următorul om.',
		'coins': 16, 'foes': ['hammer'],
		'homes': [Vector3(2.65, 0, -1.15)],
		'stations': [[Vector3(2.65, 0, 1.22), 'Pana de bronz'], [Vector3(-2.05, 0, -1.5), 'Maneta troliului']],
	},
	'guardian': {
		'title': 'Paznicul din cioburi', 'speaker': 'Paznicul din cioburi',
		'words': 'În platoșă se vede un om care ține ușa bolniței. Întinde mâna spre prag. În fiecare ciob mâna îi ajunge în alt loc. „Am stat de pază cât i-au strigat pe nume. Pe ultimul nu l-am auzit. Îmi mai arăți o dată spre cine să mă uit?”',
		'intro': 'Dârile de pe jos vestesc lumina. Ieși în lături. După ultima rază, oglinda care încă lucește îi poate întoarce lumina cu E. În același răgaz poți lovi paznicul.',
		'objective': 'Ocolește dârele de lumină. Urmărește oglinda din care pleacă ultima rază.',
		'alternative': 'În ultima oglindă palma paznicului ajunge la clanță. O lasă acolo, ca să ții tu ușa de partea cealaltă. „Au să bată și mâine. Las-o descuiată.”',
		'arms': 'Se rupe ultimul ciob și chipul i se împarte între podea și tocul ușii. Din toc cade un zăvor de lemn. Îl pui lângă prag, la îndemâna oricui.',
		'coins': 23, 'foes': ['keeper'],
		'homes': [Vector3(0, 0, -.95)],
		'stations': [[Vector3(-4.75, 0, -2.95), 'Oglinda de sub grindă'],
			[Vector3(4.75, 0, -2.95), 'Oglinda dinspre hău'], [Vector3(3.95, 0, 3.05), 'Oglinda din prag']],
	},
}

const ROLES := {
	'shield': {'name':'Umbra cu scut', 'hp':54, 'pace':2.17, 'damage':Vector2i(16, 23),
		'cuts':[Fighter.HIGH, Fighter.COMMITTED, Fighter.QUICK], 'wind':1.20, 'recover':1.36, 'reach':1.66},
	'runner': {'name':'Umbra cu hanger', 'hp':38, 'pace':2.83, 'damage':Vector2i(12, 19),
		'cuts':[Fighter.LOW, Fighter.QUICK, Fighter.HIGH], 'wind':1.27, 'recover':1.35, 'reach':1.48},
	'hammer': {'name':'Urma cu ciocan', 'hp':68, 'pace':2.22, 'damage':Vector2i(17, 26),
		'cuts':[Fighter.POWER, Fighter.HIGH, Fighter.POWER], 'wind':1.23, 'recover':1.45, 'reach':2.10},
	'keeper': {'name':'Paznicul', 'hp':108, 'pace':2.45, 'damage':Vector2i(16, 26),
		'cuts':[Fighter.HIGH, Fighter.POWER, Fighter.LOW], 'wind':1.23, 'recover':1.45, 'reach':1.85},
}
