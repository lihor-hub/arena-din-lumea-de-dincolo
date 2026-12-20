extends RefCounted
## Răbojul rindeluit: optional side quest across three interiors, any order.
## The manor asks 12 sacks, the village tally (răboj) says 8. Three clues show the
## village half was planed down; Grigore, the judge's scribe, hid 4 sacks for hail-struck widows.
## State (JSON-safe): {"clues": Array[String], "solved": bool, "choice": int}; {} = start.
## Riddle and decision live at toader/masa once all three clues are found.

const TITLE := 'Răbojul rindeluit'
const CLUES := {'toader/lada': 'raboj', 'forge/unelte': 'dalta', 'manor/masa': 'catastif'}
const CLUE_NAMES := {
	'raboj': 'răbojul satului, rindeluit la mijloc',
	'dalta': 'dalta și rindeaua plătite cu grâu',
	'catastif': 'jumătatea conacului, cu 12 crestături curate',
}
const RIDDLE := ['Conacul a cioplit crestături noi', 'Satul și-a rindeluit răbojul']
const RIDDLE_CORRECT := 1
const DECISION := ['Spune adevărul la conac', 'Ia datoria asupra ta']

const ROOMS := {
	'toader': {
		'lada': ['Lada de zestre', 'Judele Toader',
			'Aici ținem jumătatea satului din răboj. Conacul cere doisprezece saci, noi numărăm opt. Pipăie lemnul: la mijloc e mai subțire, iar în crestături s-a frecat ceară amestecată cu rumeguș.'],
		'icoana': ['Colțul cu icoană', 'Judele Toader',
			'Cheia lăzii stă după icoană, de când lumea. Numai cei din casa mea știu asta. Lacătul n-a fost forțat.'],
		'masa': ['Masa cu ștergar', 'Grigore, grămăticul',
			'Copiez socotelile pentru jude. Răbojul? Lemnul se mai strânge la ger, nu e nimic de văzut.'],
	},
	'forge': {
		'unelte': ['Peretele cu unelte', 'Fierarul Manea',
			'Vezi locul gol? Am făurit o daltă fină și o rindea mică, de tâmplar. Omul a plătit cu grâu, nu cu bani, și a cerut să nu spun cui. Avea cerneală pe degete.'],
		'vatra': ['Vatra', 'Fierarul Manea',
			'Cineva mi-a aruncat în foc talaș de tei. Teiul nu-i bun de cărbune, e lemn de răboj.'],
		'nicovala': ['Nicovala', 'Fierarul Manea',
			'Pe nicovala asta s-au bătut potcoave pentru tot satul. Dacă cineva minte la socoteli, tot noi plătim fierul.'],
	},
	'manor': {
		'masa': ['Masa de ospăț', 'Logofătul conacului',
			'Jumătatea noastră din răboj. Douăsprezece crestături, tăiate odată cu ale satului, la seceriș. Muchiile sunt curate, fără urmă de unealtă nouă. Potriviți-le și veți vedea.'],
		'jiltul': ['Jilțul sculptat', 'Boierul Radu',
			'Doisprezece saci până la Sâmedru. Dacă satul zice opt, să-mi arate unde-i greșeala. Altfel judele răspunde.'],
		'stema': ['Stema brodată', 'Logofătul conacului',
			'Sub stemă e cusut: „Măsura dreaptă ține casa.” Boierul jură pe ea la fiecare seceriș.'],
	},
}


static func _step(entry: Array) -> Dictionary:
	return {'title': entry[0], 'speaker': entry[1], 'words': entry[2]}


static func inspect(room: String, item: String, state: Dictionary) -> Dictionary:
	if not ROOMS.has(room) or not ROOMS[room].has(item):
		return {}
	var step := _step(ROOMS[room][item])
	if room == 'toader' and item == 'masa':
		var found: int = (state.get('clues', []) as Array).size()
		if int(state.get('choice', -1)) == 0:
			step.words = 'Am spus tot la conac. Mi-e rușine, dar măcar nu mai mint.'
		elif int(state.get('choice', -1)) == 1:
			step.words = 'Cei patru saci au trecut în dreptul tău, iar văduvele au pâine. Nu voi uita asta.'
		elif state.get('solved', false):
			step.words = 'Da, eu am rindeluit crestăturile. Grindina a culcat holdele văduvelor; le-am dat lor cei patru saci. Ce faci acum cu mine?'
			step.choices = DECISION.duplicate()
		elif found == CLUES.size():
			step.title = 'Ce s-a întâmplat cu răbojul?'
			step.voice_speaker = ''
			step.words = 'Grigore își șterge cerneala de pe degete. Lemn subțiat, ceară cu rumeguș, o rindea plătită cu grâu, iar jumătatea conacului curată. Ce s-a întâmplat?'
			step.choices = RIDDLE.duplicate()
			step.evidence = 'tally'
	return step


static func advance(room: String, item: String, state: Dictionary, answer: int) -> String:
	valid(state)
	var key := room + '/' + item
	if CLUES.has(key):
		var id: String = CLUES[key]
		if id in state.clues:
			return ''
		state.clues.append(id)
		return 'Indiciu %d/3: %s.' % [state.clues.size(), CLUE_NAMES[id]]
	if key != 'toader/masa' or state.choice != -1:
		return ''
	if not state.solved:
		if state.clues.size() < CLUES.size() or answer < 0:
			return ''
		if answer != RIDDLE_CORRECT:
			return 'Muchiile conacului sunt curate. Uită-te iar la lemnul satului.'
		state.solved = true
		return 'Adevărul iese la iveală: răbojul satului a fost rindeluit.'
	if answer != 0 and answer != 1:
		return ''
	state.choice = answer
	return 'Ai ales: %s.' % DECISION[answer]


static func journal(state: Dictionary) -> String:
	var s := state.duplicate(true)
	if not valid(s) or (s.clues.is_empty() and not s.solved):
		return ''
	var lines := PackedStringArray(['%s: conacul cere 12 saci, răbojul satului arată 8.' % TITLE])
	for id in s.clues:
		lines.append('• ' + CLUE_NAMES[id])
	if s.choice == 0:
		lines.append('Ai spus adevărul. Satul plătește cei patru saci, iar Grigore și-a pierdut slujba.')
	elif s.choice == 1:
		lines.append('Ai luat asupra ta datoria celor patru saci. Taina lui Grigore rămâne între voi.')
	elif s.solved:
		lines.append('Grigore a mărturisit. Hotărăște ce faci cu el, la masa judelui.')
	elif s.clues.size() == CLUES.size():
		lines.append('Ai toate indiciile. Vorbește cu Grigore la masa judelui.')
	else:
		lines.append('Mai caută la jude, la fierărie și la conac.')
	return '\n'.join(lines)


static func ending(state: Dictionary) -> String:
	match int(state.get('choice', -1)):
		0: return 'Răbojul cel nou e cioplit la vedere, iar Grigore seceră pe ogorul văduvelor.'
		1: return 'Văduvele au iernat cu pâine, iar răbojul tău rămâne mereu cu patru crestături datorie.'
	return ''


## Normalizes JSON-loaded state in place (floats to ints, defaults); false if impossible.
static func valid(state: Dictionary) -> bool:
	var clues = state.get('clues', [])
	var solved = state.get('solved', false)
	var choice = state.get('choice', -1)
	if typeof(clues) != TYPE_ARRAY or typeof(solved) != TYPE_BOOL:
		return false
	if typeof(choice) == TYPE_FLOAT and choice == floorf(choice):
		choice = int(choice)
	if typeof(choice) != TYPE_INT or choice < -1 or choice > 1:
		return false
	var clean: Array[String] = []
	for c in clues:
		if typeof(c) != TYPE_STRING or not CLUE_NAMES.has(c) or c in clean:
			return false
		clean.append(c)
	if (solved and clean.size() < CLUES.size()) or (choice != -1 and not solved):
		return false
	state.clues = clean
	state.solved = solved
	state.choice = choice
	return true
