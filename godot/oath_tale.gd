extends RefCounted
## Fier și sânge: sequel to Codrul care șoptește, open once the forest quest is complete.
## The brothers' oath under the oak ("lutul fântânii nu e al nimănui") was sealed with an iron
## nail and their blood; the valley's bell oath was first sworn there. Petru pulled the nail to
## break the Iele's hold on him (forest_answers[0]), clay walkers rose and the oak bleeds.
## answers (moral decisions only, in order):
##   answers[0] at the lodge (4): 0 = you carry the nail, 1 = Petru carries it himself.
##   answers[1] at the oak (8): 0 = your blood seals it, 1 = the two brothers bleed together.
## Hunt steps carry "hunt" (0 ruin, 1 roots, 2 altar); their words are spoken AFTER the clear.

const HUNTS := ['Moroii de lut', 'Pricoliciul', 'Vârcolacul']
const NAIL := ['Dă-mi mie cuiul', 'Du-l tu înapoi, Petru']
const BLOOD := ['Dă sângele tău', 'Cere sângele fraților']

const STEPS := [
	{ # 0
		"at": "lodge", "title": "Întoarce-te la vânătorul Petru", "speaker": "Vânătorul Petru",
		"words": "Mihai doarme, dar strigă prin somn. Noaptea, din Satul fără fum ies oameni de lut și umblă fără glas. Stejarul legământului geme ca un om rănit. Du-te și vezi, eu rămân lângă băiat.",
	},
	{ # 1
		"at": "roots", "title": "Cercetează rana stejarului", "speaker": "",
		"words": "Din scoarța stejarului curge sevă roșie, ca sângele. Un cui vechi de fier, cât o palmă, a fost smuls de aici; gaura e proaspătă. În mușchi sunt urme de cizme cu ținte, ca ale vânătorilor.",
	},
	{ # 2
		"at": "ruin", "title": "Vânează moroii de lut", "speaker": "", "hunt": 0,
		"words": "Moroii se sfărâmă în lutul vechi al vetrelor pustii. În pieptul unuia găsești o bucată de sfoară de capcană, înnodată cum leagă doar vânătorii din codru.",
	},
	{ # 3
		"at": "dance", "title": "Întreab-o pe Ileana despre cui", "speaker": "Ileana Ielelor",
		"words": "Cuiul ținea jurământul fraților, iar jurământul ne ține pe noi la lac. Unele surori se bucură, ar fi libere. Eu nu: apa slobodă îneacă sate. Cel care l-a smuls mirosea a fum și a cerb.",
	},
	{ # 4
		"at": "lodge", "title": "Arată-i lui Petru sfoara", "speaker": "Vânătorul Petru",
		"words": "Da, eu am smuls cuiul. Ielele îți țin cântecul pe fundul lacului; credeam că, fără jurământ, ți-l dau înapoi. N-am vrut să trezesc lutul. Cuiul e la mine. Ce fac acum?",
		"choices": NAIL,
	},
	{ # 5
		"at": "roots", "title": "Vânează pricoliciul de la stejar", "speaker": "Fârtatul", "hunt": 1,
		"words": "Ai doborât pricoliciul și ai adus cuiul. Să-ți spun drept: n-am plâns când l-a smuls Petru. Fără jurământ, aș fi refăcut lumea fără munții fratelui meu. Dar lumea e și a voastră. Du cuiul la altar.",
	},
	{ # 6
		"at": "well", "title": "Privește în Fântâna de lut", "speaker": "",
		"words": "În apa fântânii se vede valea: clopotul satului, conacul, cetatea. La fiecare picătură de sevă din stejar, pe bronzul clopotului se ivește o crăpătură. Jurământul clopotelor a fost rostit întâi aici.",
	},
	{ # 7
		"at": "altar", "title": "Vânează vârcolacul de la altar", "speaker": "Nefârtatul", "hunt": 2,
		"words": "Vârcolacul voia să muște luna, ca ielele să nu mai danseze. Cuiul cere fier și sânge. Odată l-am bătut eu și fratele meu, cu palmele tăiate. De atunci, el nu mi-a mai atins mâna.",
	},
	{ # 8
		"at": "roots", "title": "Bate cuiul înapoi în stejar", "speaker": "Fârtatul",
		"words": "Cuiul e la locul lui, dar ține doar cu sânge. Al tău te leagă de codru pentru totdeauna: vei auzi fiecare copac. Sau eu și fratele meu ne tăiem iar palmele, unul lângă altul. Mie nu-mi place a doua cale.",
		"choices": BLOOD,
	},
	{ # 9
		"at": "lake", "title": "Coboară la Lacul Ielelor", "speaker": "Ileana Ielelor",
		"words": "Jurământul ține, iar în stejar e sângele tău. Pentru asta îți dau înapoi cântecul de pe fundul lacului. Nu mai sună la fel, dar e iar al tău.",
	},
	{ # 10
		"at": "lodge", "title": "Spune-i lui Petru cum s-a sfârșit", "speaker": "Vânătorul Petru",
		"words": "Tu ai dus cuiul și tu ți-ai dat sângele pentru greșeala mea. Mihai zice că acum copacii îți răspund când treci. Eu voi tăia doar lemn uscat, cât oi trăi.",
	},
]

# index -> [[source, position], ...] and {joined answers: words}; source "f" = forest, "o" = this quest.
const ECHOES := {
	2: [[["f", 1]], {
		"1": "Moroii se sfărâmă în lutul proaspăt al vetrelor noi. Nefârtatul nu i-a făcut pentru rău, dar fără cui nimic nu le ține forma. În pieptul unuia găsești o sfoară de capcană, înnodată vânătorește.",
	}],
	4: [[["f", 0]], {
		"1": "Da, eu am smuls cuiul. La fiecare lună plină ielele îmi strigă numele, iar fără jurământ n-ar mai avea putere asupra mea. N-am vrut să trezesc lutul. Cuiul e la mine. Ce fac acum?",
	}],
	5: [[["o", 0]], {
		"1": "Petru a ținut cuiul strâns, deși pricoliciul l-a mușcat de braț. Să-ți spun drept: n-am plâns când l-a smuls. Fără jurământ, aș fi refăcut lumea fără munții fratelui meu. Dar lumea e și a voastră. Mergeți la altar.",
	}],
	9: [[["o", 1], ["f", 0]], {
		"01": "Jurământul ține, iar în stejar e sângele tău. Numele lui Petru rămâne la noi, dar de dragul tău îl voi striga mai încet.",
		"10": "Frații și-au dat mâna, pentru prima oară de la facerea lumii. Lacul s-a liniștit. Cântecul tău rămâne la noi, dar îl cântăm în fiecare noapte.",
		"11": "Frații și-au dat mâna, iar lacul s-a liniștit. Pe Petru îl vom striga mai departe la lună plină. Așa e legea apei, nu a mea.",
	}],
	10: [[["o", 0], ["o", 1]], {
		"01": "Tu ai dus cuiul, iar frații s-au împăcat la stejar; am văzut cu ochii mei. Mihai nu mai strigă prin somn. Voi păzi stejarul în fiecare noapte.",
		"10": "Mi-ai lăsat mie cuiul, iar tu ți-ai dat sângele. Brațul mă doare, dar l-am dus până la capăt. Măcar o dată am îndreptat ce am stricat.",
		"11": "Mi-ai lăsat mie cuiul și l-am dus, cu brațul mușcat. Frații și-au dat mâna sub ochii mei. Mihai zice că ai făcut iar om din mine.",
	}],
}

const ENDINGS := {
	"00": "Sângele tău ține stejarul și codrul îți șoptește numele. Petru a pus jos arcul.",
	"01": "Frații s-au împăcat la stejar, iar Petru păzește noaptea rădăcinile lui.",
	"10": "Petru a dus singur cuiul, iar sângele tău ține codrul. Mihai e iar mândru de el.",
	"11": "Petru și-a ispășit vina, iar Fârtatul și Nefârtatul au jurat din nou, mână în mână.",
}

# Main story echo, keyed by answers[1]: one line for the bell ending or Toader.
const BELLS := [
	"În bătaia clopotelor se aude și foșnetul stejarului legat cu sângele tău.",
	"Când sună clopotele, departe în codru doi frați își strâng mâna.",
]


static func _key(answers: Array, forest_answers: Array, sources: Array) -> String:
	var key := ""
	for pair in sources:
		var list: Array = forest_answers if pair[0] == "f" else answers
		if pair[1] >= list.size(): return ""
		key += str(clampi(int(list[pair[1]]), 0, 1))
	return key


## Copy of step index with echoes of this quest's and the forest quest's answers; {} outside.
static func step(index: int, answers: Array, forest_answers: Array) -> Dictionary:
	if index < 0 or index >= STEPS.size():
		return {}
	var out: Dictionary = STEPS[index].duplicate(true)
	if ECHOES.has(index):
		var key := _key(answers, forest_answers, ECHOES[index][0])
		if ECHOES[index][1].has(key):
			out["words"] = ECHOES[index][1][key]
	return out


static func ending(answers: Array) -> String:
	return ENDINGS.get(_key(answers, [], [["o", 0], ["o", 1]]), "")


## One line for the main bell ending once the oath is resealed; "" before that.
static func bells(answers: Array) -> String:
	if answers.size() < 2: return ""
	return BELLS[clampi(int(answers[1]), 0, 1)]
