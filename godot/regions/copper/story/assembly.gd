extends RefCounted
## Testimony spoken before the assembly's vote.

static func testimony(record: Dictionary) -> Array:
	var loss := 'Stuful e încă în picioare. Dacă vreți strajă, pun eu luntrea. Dar pe omul care vine după schimb îl alegem aici, unde îl putem întreba.'
	if int(record.get('copper.sluice',-1))==1: loss='Mi s-a dus stuful. Am numărat casele care au scăpat și încă sunt supărată. Mă duc cu luntrea după oameni oricum. Vreau să știu cine îmi ține locul când nu mai pot.'
	var words := [
		_say('Pavel, omul vămii','Fetița mea doarme cu tălpile spre sobă. Când se aude ceva la zid își trage tălpile sub ea. Vreau să poată dormi, măcar până trece iarna. De asta cer plata.'),
		_say('Oana din stuf','Și eu am pus deoparte o cană fără să știu a cui e. Dacă-l duci, n-o să mai știu să mă supăr pe tine. Nu înseamnă că ți-am dat voie.'),
		_say('Tudora, luntrașa',loss),
	]
	if record.has('copper.petruvoice'):
		words.append(_say('Petru, vânătorul','Am scris primul schimb la vad dinainte să mă chemați. Mihai a zis să scriu și ora la care mă întorc. Am pus-o. Cine vine după mine să-și scrie și ora, nu doar numele.'))
	if record.has('copper.brothers'):
		words.append(_say('Lina de la stăvilar','Am văzut semnele de pe piatră. Un frate a ridicat digul, celălalt a făcut gârlă. La schimb vreau câte un om la fiecare. Un singur paznic nu vede ce se petrece dincolo de apă.'))
	return words

static func _say(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}
