extends RefCounted

const Profiles = preload("res://regions/beyond/people/profiles.gd")

static func threshold(data: Dictionary) -> Array:
	var record: Dictionary = data.get("bells",{}).get("events",{})
	if not record.has("copper.petru") or record.has("beyond.table"): return []
	var words := "La dus am pus trei pietre lângă prag. Le vezi și de aici. Dacă mă întreabă Mihai unde-am fost, îi arăt de unde-am știut să mă întorc."
	var answers: Array = data.get("answers",[])
	if not answers.is_empty() and answers[0] == 1:
		words = "Numele meu a rămas lângă apă, în grija Ilenei. Lui Mihai îi datorez întoarcerea. Am pus trei pietre la prag și pe ultima am scos-o din drum. Să știu care parte duce acasă."
	return [_line(Profiles.PETRU,words)]

static func sanziana(record: Dictionary) -> Array:
	if record.has("valley.oath"): return []
	return [
		_line(Profiles.TECLA,"Ți-am mutat ulcica de sub streașină. Mă tot pui să peticesc același loc. La ce-ți trebuie apa aici, la ușă?"),
		_line("Sânziana","I-am zis mamei că mă găsește după picur. Până vine ea, lasă-l să cânte. Îți dau ulcica mare dacă se umple asta."),
	]

static func vigil(data: Dictionary) -> Array:
	# Smaranda is at the wake once the player has heard her at the wheel.
	var record: Dictionary = data.get("bells",{}).get("events",{})
	if not record.has("beyond.smaranda"): return []
	if record.get("glass.costea",-1) == 2:
		return [_line("Smaranda","Am pus foaia sub strachină să nu mi-o ia vântul. Băiatul meu se uită la ea de câte ori ia o gură de apă.")]
	return [_line("Smaranda","Când te ridici, băiete, ține scaunul de spătar. De când ți-am auzit pasul pe uliță tot încerc să-mi aduc aminte unde l-am pus pe al tău.")]

static func ambient(site: String, data: Dictionary, cast: Dictionary) -> Dictionary:
	var record: Dictionary = data.get("bells",{}).get("events",{})
	var oath: int = record.get("valley.oath",-1)
	match site:
		"beyond.threshold":
			match oath:
				0: return _line(Profiles.TECLA,"Am desfăcut funia de la clopot ca să pot lega trestia de streașină. Îi dau un capăt clopotarului, să-l aibă pentru perii lui. În zori mergem amândoi la schimb.")
				1: return _line(Profiles.TECLA,"O dată am măsurat o casă după lățimea patului meu. A doua zi patul încăpea și eu n-aveam unde să mă duc. Pe cine vrei să țină clopotul la adăpost, să-l întrebi și unde doarme.")
				2: return _line(Profiles.TECLA,"La schimbul meu plouă într-o parte. Am să înclin streașina spre gârlă. Omul de după mine să aibă unde să-și lase opinci uscate.")
			return _line("Clopotarul","Dacă răsucești funia udă, te alege pe tine. Dacă o lași la uscat, se îndreaptă singură. Asta-i partea din slujbă pe care n-o băgau de seamă niciodată.")
		"beyond.table":
			if cast.has("Luca") and oath == 1:
				return _line("Luca","Am probat balamaua de trei ori. La a patra a sărit cuiul. Mărioara ar fi zis să las ușa deschisă și să vin la masă. De aici ce-ai vrea să duci înapoi cu tine?")
			if cast.get("Ilinca",["",""])[1] == site:
				var words := "Când te-am văzut cu cununa, am vrut să spun ceva. Mai întâi vreau s-o aud pe ea."
				match data.get("choices",{}).get("19",-1):
					0: words = "Din cununa noastră s-a dus culoarea. De ținut laolaltă, ține. Mai am fir dacă vrea să-și coasă fata numele."
					1: words = "Ții minte ce greu a fost să mă auzi până la capăt în vale? Așteaptă și acum. Fetei îi vine mai ușor cu firul în mână."
				return _line("Ilinca",words)
		"beyond.name":
			if cast.has("Mărioara") and cast["Mărioara"][1] == site:
				return _line("Mărioara","Când o să vină mama, pun pânza pe genunchii ei. Să văd dacă își trece unghia peste M. Așa face când mă prinde că stau prea mult la război.")
		"beyond.sanziana":
			var words := "Mi-am făcut trei scaune din pietre, să avem pe ce sta când vine mama. Pe al treilea îl vrea Tecla sub ulcică. Măcar ulcica știe să stea locului."
			if cast.has("Sima"):
				words = "Sima zice că-i datori un covrig dacă te-a lăsat să guști din unul. Pe al meu i l-am dat înapoi rupt în trei. Acuma zice că-i sunt datoare trei."
			if oath >= 0:
				words = "Tecla a luat ulcica mare la strajă. Mi-a lăsat apă pe fund, să aud picurul de la prima picătură. După masă mă duc să văd dacă i-e sete."
			return _line("Sânziana",words)
		"beyond.smaranda":
			if cast.get("Smaranda",["",""])[1] != site: return {}
			if record.get("beyond.vigil",-1) == 1 and cast.has("Costea"):
				return _line("Costea","Mama zice că strachina cu toarta într-o parte ține mai bine. Am pus-o eu așa. Dacă întoarce și mâine toarta spre perete, am să fac alta.")
			return _line("Smaranda","Din cât lut am, ies două străchini și o cană fără toartă. Alege tu care e pentru musafir. Eu beau din cea pe care n-o vrea nimeni.")
		"beyond.iovan":
			if record.has("beyond.parley"):
				return _line("Iovan","După ce se răcește metalul, îl pun jos și mă uit cine vine să-l ridice. Pe lista mea omul își trece singur schimbul. Azi mă trec primul.")
		"beyond.achim":
			if cast.has("Achim"):
				var words := "Am pus roata la ușă. O învârt copiii și când îmi vine să strig la ei, îmi aduc aminte cât de liniște era când am venit."
				if oath == 1 and data.bells.get("kept_achim_payment",false):
					words = "Zici că mai ține bătaia pentru ai mei. Eu mi-am prins roata de toc. O pot lua de aici când vreau. Să scrii și asta pe răboj."
				return _line("Achim",words)
		"beyond.veta":
			if cast.has("Veta"):
				return _line("Veta","Cheia asta n-are broască pe ulița noastră. I-o împrumut Teclăi când îi trebuie greutate la tiv. Strânge bine pânza.")
		"beyond.sima":
			if cast.has("Sima"):
				return _line("Sima","Am pus deoparte covrigul strâmb pentru Gavril. Cu ăla drept am făcut socoteala și, dacă mă întrebi, iar mi-a ieșit unul în plus.")
		"beyond.fartatul":
			if cast.has("Fârtatul") and record.has("beyond.fartatul"):
				return _line("Fârtatul","Las piatra pe scaun până mă întorc. Așa se vede că lipsește cineva care a zis că vine la schimb.")
		"beyond.nefartatul":
			if cast.has("Nefârtatul") and record.has("beyond.nefartatul"):
				return _line("Nefârtatul","Frate-meu își lasă piatra pe scaun. Eu îmi las scaunul liber. Dacă se așază cineva pe el, o să-mi spună când se întoarce fratele meu.")
		"beyond.parley":
			if record.has("beyond.parley"):
				var words := "Socoteala rămâne la vedere. Când i se face foame omului care ține răbojul, îl lăsăm să mănânce. Asta mi-a cerut când a văzut unde vreau să-i pun masa."
				if record.get("beyond.parley") == 1:
					words = "La mine se zicea că o poartă ține cât zăvorul. Omul de schimb mi-a cerut să-i pun o bancă. De când am pus-o, știu și eu cât e de lungă o oră."
				return _line("Zmeul cel Bătrân",words)
	return {}

static func _line(speaker: String, words: String) -> Dictionary:
	return {"speaker":speaker,"words":words}
