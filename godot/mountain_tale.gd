extends RefCounted
## Fagul despicat: optional mountain quest west of the valley, open any time after the prologue.
## A lightning-split beech above the sheepfold has bared an ancient bronze bell-tongue fragment
## (far older than the village bell). Choice at the abbey: 0 = give it to the abbess so the
## cloud monastery's bell can guide travelers again; 1 = return it to the beech so it keeps
## sheltering Stana's sheepfold from the wind. Step 6 has a version for each choice.

const CHOICES := ['Dă-i fragmentul stareței', 'Întoarce-l în fagul despicat']

const STEPS := [
	{
		"at": "pass", "title": "Urcă pe Poteca fagilor", "speaker": "",
		"words": "Poteca urcă printre fagi bătrâni. Pe ramuri atârnă smocuri de lână, ca și cum oile ar fi fugit în grabă. De sus, dinspre stână, vântul aduce un sunet subțire, ca de clopot ciobit.",
	},
	{
		"at": "sheep", "title": "Ascult-o pe ciobănița Stana", "speaker": "Ciobănița Stana",
		"words": "Fulgerul a despicat fagul de deasupra stânei. De atunci, la fiecare vânt, din trunchi iese un cântec de aramă și oile se sperie. Bunicul zicea că fagul ne apără de vânt. Du-te și vezi ce-i acolo.",
	},
	{
		"at": "hollow", "title": "Cercetează Fagul despicat", "speaker": "",
		"words": "În inima fagului, lemnul a crescut în jurul unei bucăți de bronz verde, cât un antebraț. E o limbă de clopot ruptă, mult mai veche decât orice clopot din vale. Pe ea scrie: „Glasul care ține vântul.” O desprinzi cu grijă.",
	},
	{
		"at": "hermit", "title": "Întreabă-l pe pustnicul Onufrie", "speaker": "Pustnicul Onufrie",
		"words": "Am auzit povestea de la cel dinaintea mea. Clopotul mănăstirii s-a crăpat într-o furtună, demult. Un cioban a îngropat limba sub un puiet de fag, ca vântul să ocolească stâna. Urcă la Piatra Vântului și ascultă.",
	},
	{
		"at": "crest", "title": "Ascultă la Piatra Vântului", "speaker": "",
		"words": "Vântul șuieră prin crestăturile pietrei, iar bronzul din traista ta îi răspunde. Jos, stâna rămâne în bătaia vântului. Dincolo, printre nori, clopotnița mănăstirii stă mută, fără limbă.",
	},
	{
		"at": "abbey", "title": "Vorbește cu stareța Irina", "speaker": "Stareța Irina",
		"words": "Limba vechiului nostru clopot! De o sută de ani clopotnița tace, iar pe ceață drumeții se rătăcesc pe plai. Aș turna din ea o limbă nouă. Dar fagul a ținut stâna Stanei la adăpost. Tu ai găsit-o, tu hotărăști.",
		"choices": CHOICES,
	},
	{
		"at": "hollow", "title": "Pune bronzul înapoi în fag", "speaker": "",
		"words": "Așezi bronzul în scorbura rămasă goală. Din lemn se aude o bătaie înfundată. Vântul trece pe deasupra crengilor, dar iarba de la rădăcină nu se mai mișcă.",
	},
	{
		"at": "sheep", "title": "Întoarce-te la stână", "speaker": "Ciobănița Stana",
		"words": "Am auzit clopotul mănăstirii prin ceață și un drumeț rătăcit a ajuns la mine teafăr. Stâna rămâne în vânt, așa că o cobor mai la vale. Măcar bronzul acela vechi nu mai cântă degeaba.",
	},
]

const FINALE := [
	STEPS[7]["words"],
	"Ai pus bronzul la loc, iar eu am legat fagul cu fier și lut. Vântul ocolește iar stâna și oile pasc liniștite. Clopotnița de sus tace mai departe, dar o să aprind un foc pe stână în nopțile cu ceață.",
]


## The return to the beech is only visited if the player keeps the bronze.
static func step(index: int, choice: int) -> Dictionary:
	if index < 0 or index >= STEPS.size():
		return {}
	var out: Dictionary = STEPS[index].duplicate(true)
	if index == STEPS.size() - 1 and choice == 1:
		out["words"] = FINALE[1]
	return out


static func ending(choice: int) -> String:
	match choice:
		0: return "Clopotul din nori sună iar pe ceață, iar stâna Stanei a coborât la vale."
		1: return "Fagul despicat ține iar vântul departe de stână, iar clopotnița din nori tace."
	return ""
