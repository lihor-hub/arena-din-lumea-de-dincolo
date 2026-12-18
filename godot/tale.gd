extends RefCounted
## Jurământul celor Trei Clopote: the 20-step arc ported from story.js.
## Index == original q. Choices sit at q 9 (mărturia), 17 (trecerea), 19 (nunta);
## choice 0 is the first button of the HTML game.

const CHAPTERS := ['Satul fără clopot', 'Datoria boierului', 'Fiica voievodului', 'Poarta de Aramă']

const CLUES := {
	7:{'at':'ruts','title':'Cercetează făgașele de la răscruce','chapter':CHAPTERS[1],
		'speaker':'La răscruce','words':'Spre izvor se văd copite ușoare. Către brazi sunt două șanțuri adânci și boabe de grâu. Pe unde a trecut carul?',
		'choices':['Pe urmele copitelor','Pe făgașele adânci'],'correct':1,'retry':'Lângă izvor găsești doar un cerb. Un car încărcat lasă urme de roți.'},
	12:{'at':'plume','title':'Găsește semnul celor trei pene','chapter':CHAPTERS[2],
		'speaker':'Ilinca','words':'Sub cele trei pene e o treaptă ascunsă. Întoarce semnul cum scria pe piatră. Îți amintești încotro?',
		'choices':['Spre miazăzi','Spre miazănoapte'],'correct':0,'retry':'Miazănoaptea e spre cetate. Caută semnul soarelui de la amiază.'},
	16:{'at':'ford','title':'Cere trecere peste Apa Umbrelor','chapter':CHAPTERS[3],
		'speaker':'Glasul Apei Umbrelor','words':'Pietrele mele nu sunt ale voastre. Ce le spuneți înainte să pășiți?',
		'choices':['Dați-ne drumul!','Ne dați voie să trecem?'],'correct':1,'retry':'Apa înghite lespezile. Ilinca îți amintește: „Nimic fără învoire.”'}
}

const STEPS := [
	{ # 0
		"at": "toader", "chapter": CHAPTERS[0],
		"title": "Vorbește cu judele Toader",
		"speaker": "Judele Toader",
		"words": "Scoală, că-i zi de Sânziene! Azi cele trei clopote înnoiesc jurământul cu Lumea de Dincolo. Al nostru n-are limbă, iar Luca, ucenicul fierarului, lipsește. Urmele lui duc la pod, dincolo de fierărie.",
	},
	{ # 1
		"at": "bridge", "chapter": CHAPTERS[0], "boss": 0,
		"title": "Înfruntă zmeul de pe pod",
		"speaker": "Zmeul cel Tânăr",
		"words": "Eu păzesc podul de când a amuțit clopotul. Băiatul a văzut cine a trecut. Dacă-l vrei, încrucișăm fierul!",
	},
	{ # 2
		"at": "bridge", "chapter": CHAPTERS[0],
		"title": "Eliberează-l pe Luca",
		"speaker": "Luca, ucenicul",
		"words": "M-ai scos din lanț! Am văzut un călăreț cu potcoave boierești trecând noaptea cu un sac greu. Mă întorc la fierărie să aprind focul.",
	},
	{ # 3
		"at": "forge", "chapter": CHAPTERS[0],
		"title": "Vorbește cu Luca la fierărie",
		"speaker": "Luca, ucenicul",
		"words": "Am aprins iar focul! Ți-am pregătit un pieptar ferecat și un talisman ușor. Dincolo de pod am văzut o lumină printre cruci. Ai grijă la amurg.",
	},
	{ # 4
		"at": "grave", "chapter": CHAPTERS[0], "boss": 1,
		"title": "Cercetează cimitirul la amurg",
		"speaker": "Strigoiul",
		"words": "Trei clopote mă țineau sub pământ. Acum aud numai două. Dă-mi puțină căldură din inima ta!",
	},
	{ # 5
		"at": "toader", "chapter": CHAPTERS[0],
		"title": "Arată-i urmele lui Toader",
		"speaker": "Judele Toader",
		"words": "Vezi crestăturile astea? Cineva a scos limba de bronz cu dalta. Am găsit și o potcoavă cu semnul lui Radu. Deschid drumul prin pădure. Cere-i socoteală!",
	},
	{ # 6
		"at": "manor", "chapter": CHAPTERS[1],
		"title": "Caută-l pe boierul Radu",
		"speaker": "Boierul Radu",
		"words": "Un fier lipsă la voi, un car cu merinde lipsă la mine. Adu-mi carul și-ți spun ce caută potcoava mea în sat. La răscruce, lasă copitele ușoare spre izvor: un car plin taie șanțuri adânci, cu boabe de grâu.",
	},
	{ # 7
		"at": "cart", "chapter": CHAPTERS[1], "boss": 2,
		"title": "Urmează făgașele din codru",
		"speaker": "Muma Pădurii",
		"words": "Ai urmat șanțurile adânci până la brazii mei, pe care i-am sădit cu mâna mea. Oamenii lui Radu mi-au smuls piatra de hotar. Niciun topor nu mai trece!",
	},
	{ # 8
		"at": "cart", "chapter": CHAPTERS[1],
		"title": "Ridică piatra din car",
		"speaker": "Muma Pădurii",
		"words": "Nu pâinea am oprit-o, ci securea. Ia carul și piatra cu slove. Pune hotarul la loc și du-i boierului vorba mea: dincolo de piatră, cere voie înainte să tai.",
	},
	{ # 9
		"at": "manor", "chapter": CHAPTERS[1],
		"title": "Întoarce carul la conac",
		"speaker": "Boierul Radu",
		"words": "Am dat poruncă să scoată limba clopotului. Am trecut hotarul după lemn, iar o pasăre ne-a smuls bronzul. Uite mărturia mea cu pecete și liberul tău drum spre cetate. Un curier poate duce o copie în sat.",
		"choices": ["Trimite o copie lui Toader", "Păstrează doar originalul"],
	},
	{ # 10
		"at": "fort", "chapter": CHAPTERS[2],
		"title": "Du mărturia la cetatea lui Mircea",
		"speaker": "Voievodul Mircea",
		"words": "Pecetea lui Radu, deci. Dacă refaci jurământul, îți dau aur și mi-aș da și binecuvântarea pentru o nuntă cu fiica mea.",
	},
	{ # 11
		"at": "ilinca", "chapter": CHAPTERS[2],
		"title": "Ascult-o pe Ilinca",
		"speaker": "Ilinca",
		"words": "Tată, nu hotărăști tu cu cine mă mărit! Am descifrat semnele de pe piatră. Trei pene înseamnă stânca din miazăzi, nu poteca spre miazănoapte. Sub ele e o treaptă ascunsă. Acolo e cuibul. Vin și eu.",
	},
	{ # 12
		"at": "nest", "chapter": CHAPTERS[2], "boss": 4,
		"title": "Urcă la cuibul din miazăzi",
		"speaker": "Zgripțuroaica",
		"words": "Am luat bronzul de la hoți. Încălzește ouăle pe ger. Nu-mi atinge cuibul!",
	},
	{ # 13
		"at": "nest", "chapter": CHAPTERS[2],
		"title": "Cere înapoi limba de bronz",
		"speaker": "Ilinca",
		"words": "Vezi crestătura? E limba clopotului din sat! Pasărea ne-o dă în schimbul mantiei mele de lână. Nu lua nimic fără învoire. Mai scrie aici: „Treceți râpa pe lespedea cu trei sori.”",
	},
	{ # 14
		"at": "ravine", "chapter": CHAPTERS[2], "boss": 3,
		"title": "Treci Prăpastia Focului",
		"speaker": "Ilinca",
		"words": "Aici sunt cei trei sori! Pe margine scrie că străjerul recunoaște numai curajul. Păstrează-ți suflul și retrage-te când ridică arma!",
	},
	{ # 15
		"at": "gate", "chapter": CHAPTERS[3],
		"title": "Citește cu Ilinca slovele porții",
		"speaker": "Ilinca",
		"words": "Piatra se potrivește aici! Acesta-i jurământul adevărat: „Nicio lume să nu ia de la cealaltă fără învoire.” Nici lemn, nici bronz, nici oameni. La vad, cere voie apei, nu-i porunci.",
	},
	{ # 16
		"at": "throne", "chapter": CHAPTERS[3], "boss": 5,
		"title": "Înfruntă-l pe Zmeul cel Bătrân",
		"speaker": "Zmeul cel Bătrân",
		"words": "Ai cerut voie Apei Umbrelor și ea te-a lăsat să treci. Dar un boier a rupt înțelegerea. De azi, toată valea îmi va plăti bir. Nu-mi trebuie iarăși jurăminte!",
	},
	{ # 17
		"at": "throne", "chapter": CHAPTERS[3],
		"title": "Hotărăște soarta trecerii",
		"speaker": "Ilinca",
		"words": "Putem zidi trecerea pentru totdeauna sau putem cere amânduror lumilor să jure din nou. Ce vom săpa pe piatră?",
		"choices": ["Înnoiește jurământul", "Pecetluiește poarta"],
	},
	{ # 18
		"at": "square", "chapter": CHAPTERS[3],
		"title": "Pune limba clopotului la loc",
		"speaker": "Luca",
		"words": "Am potrivit știftul. Așază limba de bronz, iar eu trag de funie. Satul, conacul și cetatea trebuie să sune laolaltă. Acolo se așteaptă semnul nostru!",
	},
	{ # 19
		"at": "square", "chapter": CHAPTERS[3],
		"title": "Vorbește cu Ilinca după sărbătoare",
		"speaker": "Ilinca",
		"words": "Jurământul e împlinit. Nu vorbesc în numele tatălui meu, ci pentru mine. Mi-ar plăcea să ne căsătorim. Îți dorești și tu asta?",
		"choices": ["Da, din voia mea", "Să rămânem prieteni"],
	},
]


static func ending(choices: Dictionary) -> String:
	var seal: bool = int(choices.get("17", 0)) == 1
	var shared: bool = int(choices.get("9", 0)) == 0
	var married: bool = int(choices.get("19", 0)) == 0
	var parts: PackedStringArray = []
	if seal:
		parts.append("La a treia bătaie, poarta s-a prefăcut în piatră. În fiecare primăvară, copiii pun sânziene la zidul pe care nimeni nu-l mai trece.")
	else:
		parts.append("La primul târg de după legământ, un zmeu a cerut voie să ia un măr. S-a întors cu o poală de semințe pentru pădurea Mumei.")
	if shared:
		parts.append("Toader a citit mărturia în fața satului și o păstrează la vedere, în casa obștii. Radu nu se mai poate dezice.")
	else:
		parts.append("Mircea păstrează mărturia în arhiva cetății, iar satul află doar ce vrea voievodul să spună.")
	if married:
		parts.append("Tu și Ilinca v-ați ales unul pe altul. La nuntă, Luca a tras primul clopot.")
	else:
		parts.append("Tu și Ilinca ați rămas prieteni. Ea îi învață pe copii să citească slovele hotarului.")
	return " ".join(parts)
