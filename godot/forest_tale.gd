extends RefCounted
## Codrul care șoptește: optional east-forest investigation, open after the prologue.
## Long ago Nefârtatul dove into the first waters for clay and hid a fistful under his tongue;
## it became the clay well. Petru led his village in digging its heart for pots and bricks;
## the hearths filled with wet clay and the village fled. His son Mihai went to the Iele to
## pay the debt and sleeps in the lake reeds.
## answers = successful moral decisions in order (the riddle at step 4 is not one):
##   answers[0] at the lake (5): 0 = give your song, 1 = give Petru's name.
##   answers[1] at the altar (7): 0 = clay back in the well, 1 = clay to Nefârtatul.
## Steps 6, 8, 9 and 10 echo the answers already given.

const SONG := ['Dă-i cântecul tău', 'Dă-i numele lui Petru']
const CLAY := ['Pune lutul în fântână', 'Dă-i lutul Nefârtatului']

const STEPS := [
	{ # 0
		"at": "glade", "title": "Intră pe Poarta codrului", "speaker": "",
		"words": "Fagii foșnesc, deși nu bate vântul. Printre frunze se aud nume șoptite. Pe potecă sunt urme de tălpi mici, pline de lut ud, care duc spre casa vânătorului.",
	},
	{ # 1
		"at": "lodge", "title": "Ascultă-l pe vânătorul Petru", "speaker": "Vânătorul Petru",
		"words": "Mihai, băiatul meu, a plecat la lună plină și nu s-a mai întors. Ielele mi l-au luat, știu sigur. Treci prin Satul fără fum spre poiana lor. Eu nu mai pot călca pe acolo.",
	},
	{ # 2
		"at": "ruin", "title": "Cercetează Satul fără fum", "speaker": "",
		"words": "Casele stau întregi, dar nicio vatră nu fumegă. În locul cenușii, fiecare vatră e plină de lut ud. Pe o ușă cu coarne de cerb, casă de vânător, sunt cioplite două mâini, una albă și una neagră, care țin un bulgăre.",
	},
	{ # 3
		"at": "well", "title": "Coboară la Fântâna de lut", "speaker": "Nefârtatul",
		"words": "Fântâna asta e pumnul meu de lut. L-am scos din apele de la începutul lumii și l-am ascuns sub limbă. Oamenii l-au săpat pentru oale și cărămizi, iar inima lui lipsește. Întreabă ielele unde e copilul.",
	},
	{ # 4
		"at": "dance", "title": "Dezleagă cercul ielelor", "evidence": "iele", "speaker": "Ileana Ielelor",
		"words": "Trei surori dansează în cerc. Prima zice: „A doua minte.” A doua: „Băiatul nu e la noi.” A treia: „Prima spune adevărul.” Numai una dintre ele minte. Care?",
		"choices": ["Prima minte", "A doua minte"], "correct": 1,
		"retry": "Dacă prima ar minți, ar minți și a treia, care o susține. Ar fi două minciuni, nu una.",
	},
	{ # 5
		"at": "lake", "title": "Găsește-l pe Mihai la Lacul Ielelor", "speaker": "Ileana Ielelor",
		"words": "Ai ghicit: Mihai doarme în trestii. A venit cu un ulcior de lut, să plătească ce a săpat tatăl lui din fântână. Ca să-l trezesc, cer ceva viu: cântecul tău sau numele lui Petru, să-l chem la judecată.",
		"choices": SONG,
	},
	{ # 6
		"at": "roots", "title": "Ascultă la Stejarul legământului", "speaker": "Fârtatul",
		"words": "Sub stejarul acesta ne-am jurat, eu și fratele meu: lutul fântânii nu e al nimănui. Ți-ai dat cântecul pentru un copil străin, văd. Inima lutului e pe Altarul celor doi. Acolo a ascuns-o Petru.",
	},
	{ # 7
		"at": "altar", "title": "Hotărăște la Altarul celor doi", "speaker": "Nefârtatul",
		"words": "Inima lutului, caldă încă. Fratele meu vrea s-o pui la loc, ca să se vindece codrul. Eu, care am adus-o din adânc, aș face din ea vetre noi pentru satul pustiu. Pentru prima oară, aș da ceva. Alege.",
		"choices": CLAY,
	},
	{ # 8
		"at": "well", "title": "Întoarce-te la Fântâna de lut", "speaker": "",
		"words": "Lași inima lutului în fântână. Apa urcă limpede din adânc, iar codrul tace pentru prima oară. Dinspre Satul fără fum nu se ridică nimic.",
	},
	{ # 9
		"at": "lake", "title": "Trezește-l pe Mihai", "speaker": "Ileana Ielelor",
		"words": "Mihai s-a trezit cu cântecul tău pe buze; tu nu-l mai ai. Lacul se retrage, acum că fântâna e plină. Du-l la tatăl lui.",
	},
	{ # 10
		"at": "lodge", "title": "Du-l pe Mihai acasă", "speaker": "Vânătorul Petru",
		"words": "Mihai, dă-mi mâna. Ia te uită, vii cu cântecul altuia pe buze. Nu ție trebuia să-ți ceară socoteală. Iar ție îți datorez cântecul, nu băiatul. Eu am săpat inima fântânii. Eu curăț fiecare vatră pustie.",
	},
]

# index -> [answer positions it depends on, {joined answers: words}]
const ECHOES := {
	6: [[0], {
		"1": "Sub stejarul acesta ne-am jurat, eu și fratele meu: lutul fântânii nu e al nimănui. Ai rostit la apă numele unui om, iar ielele nu uită niciun nume. Inima lutului e pe Altarul celor doi, unde a ascuns-o Petru.",
	}],
	8: [[1], {
		"1": "Fântâna rămâne seacă. Dinspre Satul fără fum se înalță un fir de fum, apoi altul. Codrul șoptește mai departe, doar mai încet.",
	}],
	9: [[0, 1], {
		"01": "Mihai s-a trezit și fredonează cântecul care nu mai e al tău. Lacul rămâne mare, așa că noi vom dansa mai departe. Du-l acasă.",
		"10": "Mihai s-a trezit. Numele lui Petru e acum al nostru: la lună plină îl vom chema la judecată. Lacul se retrage, fântâna e plină. Du-l acasă.",
		"11": "Mihai s-a trezit. Pe Petru îl vom chema la lună plină, iar lacul rămâne mare. Poate vetrele noi îl vor ține acasă. Du-l la el.",
	}],
	10: [[0, 1], {
		"01": "Mihai, te aud din curte. Fredonezi cântecul celui care te-a adus, așa-i? Lasă-mă să-l rog eu să intre. Și când se răcește vatra, mă duc să ridic case unde ați pus lutul. Fântâna n-am s-o mai sap.",
		"10": "Mihai! Le-ai dat numele meu? Bine. Eu am săpat inima fântânii, eu trebuie să plătesc. La lună plină mă duc singur în poiană.",
		"11": "Mihai! Ielele mă vor chema, dar în sat fumegă iar vetrele. Eu am săpat inima fântânii; măcar oamenii mei au casă. La lună plină mă duc în poiană.",
	}],
}

const ENDINGS := {
	"00": "Codrul s-a vindecat, iar tu cânți doar în gând. Satul fără fum a rămas pustiu.",
	"01": "Satul fără fum fumegă iar. Tu nu mai cânți, dar copiii lui cântă cântecul tău.",
	"10": "Fântâna e plină. La lună plină, Petru dansează cu ielele, ispășind lutul furat.",
	"11": "Vetrele ard iar, iar Nefârtatul a dăruit ceva. Ielele îl cheamă pe Petru lunar.",
}


static func _key(answers: Array, positions: Array) -> String:
	var key := ""
	for p in positions:
		if p >= answers.size(): return ""
		key += str(clampi(int(answers[p]), 0, 1))
	return key


## Copy of step index with echoes of earlier answers; {} outside the quest.
static func step(index: int, answers: Array) -> Dictionary:
	if index < 0 or index >= STEPS.size():
		return {}
	var out: Dictionary = STEPS[index].duplicate(true)
	if ECHOES.has(index):
		var key := _key(answers, ECHOES[index][0])
		if ECHOES[index][1].has(key):
			out["words"] = ECHOES[index][1][key]
	return out


static func ending(answers: Array) -> String:
	return ENDINGS.get(_key(answers, [0, 1]), "")
