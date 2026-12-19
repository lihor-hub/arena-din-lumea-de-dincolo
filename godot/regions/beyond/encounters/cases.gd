extends RefCounted

const Fighter = preload('res://fighter.gd')
const CASES := {
	'ledger': {
		'title': 'Casa cu două uși', 'speaker': 'Straja din uliță',
		'words': 'Pe prima filă sunt ai voștri. Pe a doua sunt ai noștri. Dacă ieși numai cu una, așa rămâne și la judecată.',
		'intro': 'Străjile păzesc câte o filă. Poți să te lupți sau să iei amândouă filele cu E și să le duci la ușa pe unde ai intrat. Cu Tab alegi spre care strajă stai cu fața.',
		'arms': 'Cel cu lama scurtă împinge fila spre tine cu piciorul. „Ia-o și pe cealaltă.” Straja își strânge tovarășul de cot și îl ridică.',
		'alternative': 'Straja vede amândouă filele sub brațul tău. Își lasă arma de-a curmezișul ușii, să nu bată vântul în ea. „A mea e a treia de jos. Să nu sari rândul când citești.”',
		'foes': ['shield', 'runner'], 'homes': [Vector3(-2.2,0,-.8), Vector3(2.2,0,-.9)],
		'riposte': 'Întoarce paloșul · Părăsește dâra',
		'stations': [[Vector3(-4.3,0,-2.85),'Fila din vale'], [Vector3(4.3,0,-2.85),'Fila din Tărâm'], [Vector3(0,0,3.8),'Ușa din uliță']],
		'coins': 14,
	},
	'sluice': {
		'title': 'Stăvilarul fără apă', 'speaker': 'Paznicul stăvilarului',
		'words': 'Ce ții tu minte nu trece de stăvilar. Vezi cuiele alea două? De le scot eu, îmi ia clopotul rândul. Pe tine încă nu te are în condică.',
		'intro': 'Paznicul reazemă sulița fără vârf de poartă și scoate barda. Adu unda peste fiecare cui. Stai pe semnul cuiului până se arată dâra, apoi ieși din ea. După ce sar amândouă cuiele, rotește manivela cu E. Unda trece pe sub gardă.',
		'arms': 'Paznicul își coboară barda și ascultă lemnul cum lucrează. „Întoarce și manivela, dacă tot ești aici. Lua-o-ar gârla, că tot la mine vine să geamă.”',
		'alternative': 'Cuiele cad pe scânduri. Paznicul sprijină barda de poartă și le strânge de jos. „N-a tras mâna mea de ele. Dar nici n-o să spun că le-a luat apa.”',
		'foes': ['warden'], 'homes': [Vector3(0,0,-2.6)],
		'stations': [[Vector3(-3.85,0,1.1),'Cuiul dinspre vale'], [Vector3(3.85,0,1.1),'Cuiul dinspre Tărâm'], [Vector3(0,0,-3.15),'Manivela']],
		'coins': 16,
	},
	'zmeu': {
		'title': 'Greutatea clopotului', 'speaker': 'Zmeul cel Bătrân',
		'words': 'Am pus mâna pe funie când am auzit bătaia din vale. Acum aud copiii de sub scânduri. Dacă dau drumul, cade peste ei. Dacă o țin, iar aleg eu pe cine las jos.',
		'intro': 'Trei legături țin mecanismul încordat. Ferește-te de fiecare bătaie, apoi lucrează cu E la piesa luminată. Poți și să-l silești pe Zmeu să lase arma, lovindu-l între bătăi. Pavăza prinde unda, garda nu.',
		'arms': 'Zmeul scapă arma, dar prinde funia cu amândouă mâinile. În prag intră Iovan. „Ține-o cât pun pana.” Zmeul își sprijină obrazul de cânepă. „Credeam că numai eu pot.”',
		'alternative': 'Când lemnul preia greutatea, Zmeul rămâne cu mâinile închise în gol. Îi ia o clipă să le desfacă. „La ocnă am avut tot funie. Au cerut-o de jos. Ține minte asta când spun că n-am avut de ales.”',
		'foes': ['old'], 'homes': [Vector3(0,0,-1.55)],
		'stations': [[Vector3(-4.25,0,1.85),'Pana'], [Vector3(4.25,0,.4),'Cumpăna'], [Vector3(0,0,-3.2),'Funia de siguranță']],
		'coins': 22,
	},
}
const ROLES := {
	'shield': {'name':'Straja cu paloș','hp':54,'damage':Vector2i(12,21),'pace':2.25,'reach':1.72,
		'wind':1.22,'recover':1.08,'cuts':[Fighter.HIGH, Fighter.COMMITTED, Fighter.LOW]},
	'runner': {'name':'Straja cu sabie scurtă','hp':43,'damage':Vector2i(11,17),'pace':2.73,'reach':1.63,
		'wind':1.04,'recover':1.1,'cuts':[Fighter.LOW, Fighter.QUICK, Fighter.HIGH]},
	'warden': {'name':'Paznicul','hp':72,'damage':Vector2i(14,22),'pace':2.24,'reach':1.87,
		'wind':1.20,'recover':1.25,'cuts':[Fighter.POWER, Fighter.HIGH, Fighter.LOW]},
	'old': {'name':'Zmeul cel Bătrân','hp':144,'damage':Vector2i(16,25),'pace':2.43,'reach':2.08,
		'wind':1.18,'recover':1.16,'cuts':[Fighter.HIGH, Fighter.POWER, Fighter.LOW]},
}
