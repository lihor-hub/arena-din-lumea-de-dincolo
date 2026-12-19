extends RefCounted
## Side stories woven into tale.gd. ARCS[q] plays after quest q-1 and before quest q.
## Thread: the man in the grey hood is Costea, Radu's steward, paid by the Old Zmeu
## to make the valley break its oath so the Zmeu can claim tribute.
## Lasting decisions are keyed by the arc key ("1", "6", "10", "15"), 0 = first button.
## Riddles carry "correct" and "retry" and are not decisions. Trials: wheel, water, bells, fire.

const ARCS := {
	1: [ # Chapter 1: Moara care tace
		{
			"at": "mill", "title": "Ascult-o pe morărița Safta", "speaker": "Morărița Safta",
			"words": "Roata mea s-a oprit în noaptea în care a amuțit clopotul. Cineva a ridicat stavila și a abătut pârâul. Pe palete a lăsat trei linii de cenușă. Ajută-mă să pornesc roata, că satul n-are făină de colaci.",
		},
		{
			"at": "mill", "title": "Pornește roata morii", "speaker": "Morărița Safta", "trial": "wheel",
			"words": "Apa fuge pe lângă roată. Întoarce stavila către palete, dar nu-mi băga tot pârâul în moară: se rup și paletele, și lunca rămâne uscată. Pune mâna pe scurgerea de jos și uită-te unde se duce apa.",
		},
		{
			"at": "square", "title": "Citește urmele din piață", "evidence": "footprints", "speaker": "Urmele din piață",
			"words": "De la stavilă vin două șiruri de urme. Unele sunt tălpi mici, desculțe, albe de făină. Altele sunt cizme ferecate care se opresc la fântână. Cine a umblat la stavilă?",
			"choices": ["Tălpile albe de făină", "Cizmele ferecate"], "correct": 0,
			"retry": "Cizmele nu trec de fântână. Spre stavilă duc doar urmele albe.",
		},
		{
			"at": "mill", "title": "Află ce știe Ionuț", "speaker": "Ionuț, ucenicul morii",
			"words": "Eu am ridicat stavila. Un om cu glugă cenușie mi-a dat un ban de aramă cu chip de zmeu și a zis că așa doarme clopotul mai ușor. N-am știut ce fac! Ce-o să faci cu mine?",
			"choices": ["Lasă-l pe mâna Saftei", "Du-l la judele Toader"],
		},
		{
			"at": "toader", "title": "Arată-i lui Toader banul de aramă", "speaker": "Judele Toader",
			"words": "Banul ăsta n-a ieșit din nicio vistierie de-a noastră. Ai făcut bine că l-ai lăsat pe băiat la moară; Safta îl ține mai strâns decât orice lanț. Omul cu glugă a luat-o spre pod. Zmeul de acolo poate ști mai mult.",
		},
	],
	6: [ # Chapter 2: Izvorul Tămăduirii
		{
			"at": "spring", "title": "Coboară la Izvorul Tămăduirii", "speaker": "Vraciul Neagu",
			"words": "Trei tăietori de-ai lui Radu zac la mine, reci ca piatra. Au băut din izvor după ce au tăiat dincolo de hotar, iar apa nu iartă. Unul dintre ei, Petru, tot strigă prin friguri un nume: Costea.",
		},
		{
			"at": "manor", "title": "Cercetează lefurile de la conac", "evidence": "coins", "speaker": "Grăjdarul conacului",
			"words": "Vătaful Costea ne-a plătit lefurile cu bani noi, pentru tăiat dincolo de piatră. Uite doi: unul cu vulturul cetății, altul cu solzi pe margine. Care nu vine din vistieria boierului?",
			"choices": ["Cel cu vulturul cetății", "Cel cu solzi pe margine"], "correct": 1,
			"retry": "Vulturul e bătut în cetatea lui Mircea. Uită-te mai bine la margine.",
		},
		{
			"at": "spring", "title": "Umple ulciorul de apă vie", "speaker": "Vraciul Neagu", "trial": "water",
			"words": "Apa vie se ia de la trei șuvoaie, în ordinea în care picură. Dacă greșești, ulciorul se umple cu apă moartă. Ascultă picurii și repetă-i.",
		},
		{
			"at": "spring", "title": "Hotărăște cui dai apa vie", "speaker": "Vraciul Neagu",
			"words": "Banul cu solzi e de zmeu, ca al lui Ionuț. Ajunge apă doar pentru o vindecare. Petru o poate bea și ne spune ce i-a cerut Costea. Sau o turnăm la bradul tăiat, ca Muma Pădurii să vadă că venim cu pace.",
			"choices": ["Vindecă-l pe Petru", "Udă bradul Mumei"],
		},
		{
			"at": "manor", "title": "Înfruntă-l pe vătaful Costea", "speaker": "Vătaful Costea",
			"words": "Petru aiurează, nu-l asculta. Eu doar țin socotelile boierului. Intră la Radu, dacă tot ai venit, și nu-mi mai număra banii.",
		},
	],
	10: [ # Chapter 3: Troița din munte
		{
			"at": "shrine", "title": "Urcă la Troița din munte", "speaker": "Păstorița Ana",
			"words": "Azi-noapte, la troiță, un om cu glugă cenușie a vorbit cu o umbră cu aripi de fum. A ascuns ceva sub cruce și a fugit spre conac. De atunci, oile mele nu mai trec pe lângă troiță.",
		},
		{
			"at": "shrine", "title": "Liniștește turma", "speaker": "Păstorița Ana", "trial": "bells",
			"words": "Oile se liniștesc doar când aud talăngile în rânduiala lor. Ascultă cum le sun eu și sună-le la fel, ca să putem trece printre ele.",
		},
		{
			"at": "shrine", "title": "Găsește ce s-a ascuns la troiță", "evidence": "shrine", "speaker": "Troița din munte",
			"words": "Pe lemnul crucii e scrijelit: „Ce mă apără de ploaie te apără și de vânt.” Unde a ascuns omul cu glugă taina?",
			"choices": ["Sub streașina troiței", "La piciorul crucii"], "correct": 0,
			"retry": "La picior e doar pământ ud. De ploaie o apără acoperișul mic de deasupra.",
		},
		{
			"at": "shrine", "title": "Hotărăște cui duci scrisoarea", "speaker": "Păstorița Ana",
			"words": "O scrisoare cu ceară neagră, care miroase a pucioasă. Ilinca, fiica voievodului, citește slovele vechi. Voievodul ar porunci pe loc prinderea omului. Cui o duci?",
			"choices": ["Voievodului Mircea", "Ilincăi, în taină"],
		},
		{
			"at": "ilinca", "title": "Află ce scrie în scrisoare", "speaker": "Ilinca",
			"words": "Am dus-o la tata, cum ai cerut. A citit-o cu voce tare: „Când tac clopotele, poarta e a ta. Costea.” Vătaful lui Radu îi scria Zmeului cel Bătrân! Tata a pus straja pe drumuri. Du-te la el.",
		},
	],
	15: [ # Chapter 4: Turnul de veghe
		{
			"at": "watch", "title": "Urcă în Turnul de veghe", "speaker": "Străjerul Dinu",
			"words": "De aici văd tot hotarul. Azi-noapte cineva a aprins un foc fals pe creastă, iar zmeii au crezut că valea le cere luptă. Dacă se mai aprinde unul, Zmeul cel Bătrân coboară cu toată oastea.",
		},
		{
			"at": "ravine", "title": "Găsește focul fals", "evidence": "smoke", "speaker": "Ilinca",
			"words": "Pe marginea râpei se ridică două fumuri. Unul e alb, de brad. Celălalt e galben și miroase a pucioasă. Care e focul lui Costea?",
			"choices": ["Fumul alb de brad", "Fumul galben de pucioasă"], "correct": 1,
			"retry": "Bradul arde alb în toată valea. Amintește-ți de ceara neagră a scrisorii.",
		},
		{
			"at": "ravine", "title": "Prinde-l pe vătaful Costea", "speaker": "Vătaful Costea",
			"words": "Da, eu am pus dalta în mâna oamenilor și am plătit cu aramă de zmeu. Mi s-a promis conacul lui Radu când cad clopotele. Acum ce faci cu mine?",
			"choices": ["Trimite-l legat la Mircea", "Să-și mărturisească vina"],
		},
		{
			"at": "watch", "title": "Aprinde focurile de pace", "speaker": "Străjerul Dinu", "trial": "fire",
			"words": "Cei de la poartă n-au cum să vadă turnul, e șaua între ei și noi. Întoarce paravanul și pune lumina unde-o prinde straja de sus. Dar dacă mai văd fumul galben din râpă, nu mai așteaptă niciun semn de pace.",
		},
		{
			"at": "watch", "title": "Coboară spre Poarta de Aramă", "speaker": "Străjerul Dinu",
			"words": "Focurile ard în șirul vechi și creasta tace. Străjerii lui Mircea l-au luat pe Costea spre cetate. Acum, Poarta de Aramă te așteaptă. Mergi cu Ilinca.",
		},
	],
}

# title -> [decision key, words for 0, words for 1]; replaces arc words.
const ARC_ECHOES := {
	"Arată-i lui Toader banul de aramă": ["1",
		"Banul ăsta n-a ieșit din nicio vistierie de-a noastră. Ai făcut bine că l-ai lăsat pe băiat la moară; Safta îl ține mai strâns decât orice lanț. Omul cu glugă a luat-o spre pod. Zmeul de acolo poate ști mai mult.",
		"Ionuț mi-a spus tot și va căra saci pentru obște până la iarnă. Banul ăsta n-a ieșit din nicio vistierie de-a noastră. Omul cu glugă a luat-o spre pod. Zmeul de acolo poate ști mai mult."],
	"Înfruntă-l pe vătaful Costea": ["6",
		"Petru zice că eu i-am trimis peste hotar, cu aramă de zmeu? Un tăietor cu friguri spune multe. Intră la Radu, dacă tot ai venit, și nu-mi mai număra banii.",
		"Petru aiurează, nu-l asculta. Eu doar țin socotelile boierului. Intră la Radu, dacă tot ai venit, și nu-mi mai număra banii."],
	"Află ce scrie în scrisoare": ["10",
		"Am dus-o la tata, cum ai cerut. A citit-o cu voce tare: „Când tac clopotele, poarta e a ta. Costea.” Vătaful lui Radu îi scria Zmeului cel Bătrân! Tata a pus straja pe drumuri. Du-te la el.",
		"Am rupt ceara doar eu: „Când tac clopotele, poarta e a ta. Costea.” Vătaful lui Radu îi scria Zmeului cel Bătrân! Nu-i spune încă tatei; vreau să văd cine-l mai ajută. Du-te la el ca și cum n-ai ști."],
	"Coboară spre Poarta de Aramă": ["15",
		"Focurile ard în șirul vechi și creasta tace. Străjerii lui Mircea l-au luat pe Costea spre cetate. Acum, Poarta de Aramă te așteaptă. Mergi cu Ilinca.",
		"Focurile ard în șirul vechi și creasta tace. Costea vine cu voi, cu mâinile legate, să-și spună vina în fața zmeului. Poarta de Aramă te așteaptă. Mergi cu Ilinca."],
}

# tale.gd title -> [decision key, prefix for 0, prefix for 1]; "" leaves words as they are.
const TALE_ECHOES := {
	"Arată-i urmele lui Toader": ["1", "Safta zice că Ionuț macină de zor. ", "Ionuț cară saci pentru obște. "],
	"Urmează făgașele din codru": ["6", "", "Ai udat bradul meu, deci. Tot îți încerc brațul. "],
	"Du mărturia la cetatea lui Mircea": ["10", "Am citit scrisoarea lui Costea. ", ""],
	"Înfruntă-l pe Zmeul cel Bătrân": ["15", "", "Costea, slujitorul meu, a vorbit. "],
}


## Returns a copy of step with words matched to earlier decisions.
static func adapt(step: Dictionary, decisions: Dictionary) -> Dictionary:
	var out := step.duplicate(true)
	var title := str(step.get("title", ""))
	if ARC_ECHOES.has(title):
		var e: Array = ARC_ECHOES[title]
		if decisions.has(e[0]):
			out["words"] = e[2] if int(decisions[e[0]]) == 1 else e[1]
	elif TALE_ECHOES.has(title):
		var t: Array = TALE_ECHOES[title]
		if decisions.has(t[0]):
			out["words"] = str(t[2] if int(decisions[t[0]]) == 1 else t[1]) + str(step.get("words", ""))
	return out


static func aftermath(decisions: Dictionary) -> String:
	var pick := func(key: String, a: String, b: String) -> String:
		if not decisions.has(key): return ""
		return b if int(decisions[key]) == 1 else a
	return " ".join(PackedStringArray([
		pick.call("1", "Ionuț macină iar, iertat de Safta.", "Ionuț și-a ispășit vina la jude."),
		pick.call("6", "Petru taie doar cu învoire.", "Bradul Mumei a înverzit."),
		pick.call("10", "Mircea a pus straja pe hotar.", "Ilinca păstrează scrisoarea."),
		pick.call("15", "Costea zace în temnița cetății.", "Costea cară piatră la poartă."),
	])).strip_edges()
