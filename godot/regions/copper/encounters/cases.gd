extends RefCounted

const Fighter = preload('res://fighter.gd')
const CASES := {
	'convoy': {
		'title': 'Frâna convoiului', 'speaker': 'Sandu, păzitorul convoiului',
		'words': 'Sandu bate cu ciocanul în osia carului. „Am scoabe pentru dig și o placă de clopot. Rogojinarii vin după scoabe, oamenii vămii după placă. Dacă dau jos preșul, fiecare ia ce nimerește. Ține-mi oamenii departe de frână. Când cade lanțul, îmi duc carul eu.”',
		'intro': 'Omul vămii stă lângă frână. Lasă-l să-și aducă ciocanul lângă lanț și ieși din tăietură. Cât își scoate arma din podea, apasă E la zăvor. Pândarul cu hanger caută un loc în lături.',
		'objective': 'Desfă frâna cât omul cu ciocanul își revine lângă lanț.',
		'alternative': 'Sandu strânge frâiele. „I-auzi. Asta-i osia. De când m-am oprit, credeam că ticăie în mine.” Își pleacă fruntea spre pândar. „Pune mâna la roată. În sat îți dau și ție pâine.”',
		'arms': 'Omul vămii pune ciocanul pe podea. Sandu îl împinge cu piciorul de sub roată. „Lasă-l aici. Așa îmi amintește cine a oprit carul.”',
		'coins': 14, 'foes': ['hammer', 'runner'],
		'stations': [[Vector3(-3.85, 0, -.85), 'Frâna cu lanț']],
	},
	'levee': {
		'title': 'Două roți pentru un dig', 'speaker': 'Lina de la stăvilar',
		'words': 'Lina își scoate cizmele și varsă apa din ele. „A rămas mâl în angrenaj. Dacă punem un singur cui, rupe apa bara din partea cealaltă. Ne trebuie amândouă. Paznicii cred că le luăm arama pentru clopot. Eu am oameni pe acoperișuri.”',
		'intro': 'Ține E la fiecare roată până intră cuiul. Poți lăsa roata ca să te aperi. Alege întâi locul unde ai timp să lucrezi, apoi schimbă malul înainte să te prindă straja între roți.',
		'objective': 'Pune cuiele de siguranță. Ține E la fiecare roată până intră cuiul.',
		'alternative': 'Al doilea cui intră cu un clinchet scurt. Străjerul cu pieptar se uită la Lina. „Casa de la cot e a mea”, zice. Ea îi pune o frânghie în mână. „Ține strâns până mă vezi pe acoperiș.”',
		'arms': 'Paznicii își lasă armele. Lina îi trimite pe dig cu frânghie și cuie. „Cine a ținut de poartă știe și cum s-o deschidă.”',
		'coins': 18, 'foes': ['shield', 'runner'],
		'riposte': 'Proptește scutul · Treci în lături',
		'stations': [[Vector3(-4.15, 0, -2.35), 'Roata dinspre case'], [Vector3(4.15, 0, -.35), 'Roata dinspre câmp']],
	},
	'guardian': {
		'title': 'Maica de sub stăvilar', 'speaker': 'Maica de Aramă',
		'words': 'De sub roată se ridică Maica de Aramă. Pe piept îi atârnă o plăcuță întoarsă. „Au strâns matrița pe mine cât încă îmi știam numele. De câte ori ia clopotul un om, apa se întoarce în răsuflarea mea. Tu ce-ai venit să cauți aici?”',
		'intro': 'Ieși din jgheaburile luminate înainte să vină apa. După val poți deschide cu E o clapetă, ori poți lovi cât Maica își slăbește cămașa de aramă. La presiunea a treia, apa vine prin ultimul jgheab după ce a pornit prin primele două.',
		'objective': 'Trece prin jgheaburi și deschide clapetele în răgazul dintre valuri.',
		'alternative': 'Maica desprinde singură plăcuța de pe piept. Pe dos, lângă urmele daltei, se mai vede locul unde a fost un nume. Îi spune Linei: „Nu-l scorni. Pune-l la masă, dacă se întoarce.”',
		'arms': 'Maica își scoate brațul din cămașa ruptă de aramă. „Ia placa de pe piept. Cântărește-o. Să vezi cât mai cântărește un om pentru clopot.”',
		'coins': 25, 'foes': ['mother'],
		'stations': [[Vector3(-3.95, 0, -1.7), 'Clapeta de jos'], [Vector3(3.95, 0, .35), 'Clapeta de la mijloc'], [Vector3(.0, 0, -2.5), 'Clapeta de sub roată']],
	},
}

const ROLES := {
	'hammer': {'name':'Omul cu ciocanul','hp':67,'pace':2.04,'damage':Vector2i(16,26),
		'cuts':[Fighter.POWER,Fighter.HIGH,Fighter.COMMITTED], 'wind':1.16,'recover':1.40,'reach':2.16},
	'runner': {'name':'Pândarul','hp':42,'pace':2.85,'damage':Vector2i(13,21),
		'cuts':[Fighter.LOW,Fighter.QUICK,Fighter.HIGH], 'wind':1.15,'recover':1.14,'reach':1.57},
	'shield': {'name':'Straja digului','hp':59,'pace':2.24,'damage':Vector2i(15,24),
		'cuts':[Fighter.HIGH,Fighter.COMMITTED,Fighter.QUICK], 'wind':1.15,'recover':1.27,'reach':1.65},
	'mother': {'name':'Maica de Aramă','hp':128,'pace':2.40,'damage':Vector2i(17,26),
		'cuts':[Fighter.HIGH,Fighter.POWER,Fighter.LOW], 'wind':1.18,'recover':1.29,'reach':1.70},
}
