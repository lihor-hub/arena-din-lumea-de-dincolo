extends RefCounted
## Ajunul Sânzienelor: playable prologue on the eve before tale.gd q0 ("Scoală, că-i zi de Sânziene!").
## One personal choice at step 3: 0 = wreath on the judge's roof, 1 = wreath given to Mărioara.
## Step 4 carries "omen": true (two distant tolls, the village bell silent, lights die, river turns).
## choice -1 = none / old save: adapt() returns plain copies, ending() returns "".

const CHOICES := ['Aruncă cununa pe acoperiș', 'Dă-i cununa Mărioarei']

const STEPS := [
	{
		"at": "square", "title": "Intră în hora de Sânziene", "speaker": "Mărioara",
		"words": "Ai venit la hora de Sânziene! Fetele împletesc cununi din flori galbene, iar la miezul nopții clopotele se cheamă unul pe altul. Manea te caută la fierărie, are treabă pentru tine.",
	},
	{
		"at": "forge", "title": "Treci pe la fierăria lui Manea", "speaker": "Fierarul Manea",
		"words": "Am bătut cârlige noi pentru funia clopotului. Trebuia să le ducă Luca la jude, dar a fugit să culeagă sânziene pe malul râului. Du-le tu, te rog, până nu se lasă noaptea.",
	},
	{
		"at": "toader", "title": "Du-i cârligele judelui Toader", "speaker": "Judele Toader",
		"words": "Cârligele lui Manea, bun! La miezul nopții, clopotul nostru răspunde celor de la conac și din cetate, ca în fiecare ajun. Mâine înnoim jurământul. Până atunci, ia-ți o cunună și petrece.",
	},
	{
		"at": "square", "title": "Alege ce faci cu cununa", "speaker": "Mărioara",
		"words": "Uite, ți-am păstrat o cunună! Dacă o arunci pe acoperiș și rămâne acolo, îți găsești perechea anul ăsta. A mea a luat-o râul... Ce faci cu ea?",
		"choices": CHOICES,
	},
	{
		"at": "square", "title": "Ascultă clopotele de la miezul nopții", "speaker": "Bătrânul clopotar", "omen": true,
		"words": "Miezul nopții. Departe bate clopotul conacului, apoi cel al cetății. Al nostru tace. Felinarele se sting deodată, iar râul își întoarce apa spre pod.",
	},
	{
		"at": "square", "title": "Vezi ce arată Mărioara", "speaker": "Mărioara",
		"words": "Acolo, la pod! Am văzut doi ochi de jar printre sălcii. Și Luca nu s-a mai întors de la râu... Dimineață du-te la judele Toader. El știe ce-i de făcut.",
	},
]

# Title -> [text for choice 0, text for choice 1]. Prologue titles replace words,
# tale.gd titles get the text as a prefix.
const PROLOGUE := {
	"Vezi ce arată Mărioara": [
		"Acolo, la pod! Am văzut doi ochi de jar printre sălcii. Cununa a rămas pe acoperiș, dar Luca nu s-a mai întors. Dimineață du-te la judele Toader. El știe ce-i de făcut.",
		"Acolo, la pod! Am văzut doi ochi de jar printre sălcii. Țin strâns cununa ta. Luca încă nu s-a întors de la râu. Dimineață du-te la judele Toader. El știe ce-i de făcut.",
	],
}
const TALE := {
	"Vorbește cu judele Toader": [
		"Cununa ta a stat toată noaptea pe acoperișul meu. Semn bun! ",
		"Mărioara a adormit cu cununa ta în brațe. ",
	],
	"Pune limba clopotului la loc": [
		"",
		"Mărioara ține scara, cu cununa ta pe cap. ",
	],
	"Vorbește cu Ilinca după sărbătoare": [
		"Cununa ta n-a căzut de pe acoperiș de Sânziene. ",
		"",
	],
}


## Returns a copy of a prologue or tale.gd step matched to the choice.
static func adapt(step: Dictionary, choice: int) -> Dictionary:
	var out := step.duplicate(true)
	if choice != 0 and choice != 1:
		return out
	var title := str(step.get("title", ""))
	if PROLOGUE.has(title):
		out["words"] = PROLOGUE[title][choice]
	elif TALE.has(title):
		out["words"] = str(TALE[title][choice]) + str(step.get("words", ""))
	return out


static func ending(choice: int) -> String:
	match choice:
		0: return "Cununa de pe acoperișul judelui s-a uscat, dar n-a căzut."
		1: return "Mărioara pune în fiecare an o cunună de sânziene pe clopot."
	return ""
