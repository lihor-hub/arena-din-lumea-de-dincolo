extends RefCounted
## A scale model the parties can reject or try again. Moving the pieces never levies a toll.

const TRIAL := ['########', '#0.s.ae#', '###.####', '###...##', '########']
const PAY := ['#########', '#0sx#de##', '#.#a#b###', '#.!s..w##', '#########']
const WATCH := ['###########', '#0..g.lg.e#', '##h##h#####', '###########', '##i##i#i###', '#1..f.j..e#', '###########']
const NAMES := {
	'.':'Scândură', 's':'Pârghia', 'a':'Podul cu un cioc', 'b':'Podul cu două ciocuri',
	'e':'Adăpostul', 'x':'Greutatea de probă', 'd':'Cântarul', 'w':'Răbojul de leafă',
	'!':'Scândura putredă', 'h':'Pedala lui Iovan', 'i':'Pedala Zmeului',
	'g':'Grinda de sus', 'f':'Grinda de jos', 'l':'Felinarul de sus', 'j':'Felinarul de jos',
}
const PEOPLE := ['Iovan', 'Zmeul']
var board: Array = []
var tokens: Array[Vector2i] = []
var actor := 0
var branch := -1
var trial_done := false
var trial_shelter := Vector2i.ZERO
var phase := false
var weight := 0 # 0 at source, 1 carried, 2 weighed.
var stamped := false
var lamps := [false,false]
var plank := false
var history: Array[Array] = []
var message := ''
var achim_seen: bool

func _init(help_from_achim: bool = false) -> void:
	achim_seen = help_from_achim
	reset_board()

func reset_board() -> void:
	board = (TRIAL if branch < 0 else (PAY if branch == 0 else WATCH)).duplicate()
	tokens.clear()
	for y in board.size():
		var row: String = board[y]
		for x in row.length():
			if row[x] in ['0','1']: tokens.append(Vector2i(x,y))
		board[y] = row.replace('0','.').replace('1','.')
	actor = 0
	phase = false
	weight = 0
	stamped = false
	lamps = [false,false]
	plank = false
	history.clear()
	message = 'Piesele sunt la semnele lor.'

func waiting_choice() -> bool:
	return trial_done and branch < 0

func choose(next: int) -> void:
	if not trial_done or next not in [0,1]: return
	branch = next
	reset_board()

func set_aside() -> void:
	if branch < 0: return
	branch = -1
	reset_board()
	phase = true
	tokens[0] = trial_shelter
	message = 'Întorci piesele pe poliță. Cuiul rămâne pe masă; pune la probă cealaltă învoială.'

func tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= board.size() or cell.x < 0 or cell.x >= board[cell.y].length(): return '#'
	return board[cell.y][cell.x]

func reason(cell: Vector2i) -> String:
	match tile(cell):
		'#': return 'Aici nu e trecere.'
		'a': if not phase: return 'E ridicat podul cu un cioc. Caută o pârghie.'
		'b': if phase: return 'E ridicat podul cu două ciocuri. Schimbă pârghia.'
		'!': if weight == 1 and not plank: return 'Darâmătura nu ține greutatea. Folosește podul sau întărește scândura.' if achim_seen else 'Scândura cedează sub greutate. Treci cu ea numai pe calea podului.'
		'g': if tile(tokens[1]) != 'i': return 'Grinda de sus cade numai cât stă Zmeul pe o pedală.'
		'f': if tile(tokens[0]) != 'h': return 'Grinda de jos cade numai cât stă Iovan pe o pedală.'
	return ''

func move(cell: Vector2i) -> void:
	if waiting_choice(): return
	var delta := cell - tokens[actor]
	if absi(delta.x) + absi(delta.y) != 1: return
	message = reason(cell)
	if not message.is_empty(): return
	if branch == 1:
		var held := 'h' if actor == 0 else 'i'
		var bridge := 'f' if actor == 0 else 'g'
		if tile(tokens[actor]) == held and tile(tokens[1 - actor]) == bridge:
			message = 'Nu pleca de pe pedală până nu coboară celălalt de pe grindă.'
			return
	remember()
	tokens[actor] = cell
	if branch < 0 and tile(cell)=='e':
		trial_done = true
		trial_shelter = cell
		message = 'Iovan scoate din model cuiul care ținea locul numelui. Podul încă ține. „Acum puneți ceva al vostru la încercare.”'
	elif done():
		message = 'Proba ține. Zmeul poate scrie ce a făcut, nu doar ce a făgăduit.'

func use() -> void:
	if waiting_choice(): return
	var here := tile(tokens[actor])
	var work := verb()
	if work.is_empty():
		message = 'Aici nu ai ce lucra. Caută o piesă cu semn.'
		return
	remember()
	match here:
		's':
			phase = not phase
			message = 'Jos: podul cu un cioc. Sus: cel cu două.' if phase else 'Jos: podul cu două ciocuri. Sus: cel cu unul.'
		'x':
			weight = 1
			message = 'Greutatea stă pe cărucior. Scândura veche n-o ține.'
		'd':
			weight = 2
			message = 'Cântarul rămâne cu greutatea de probă. Înscrie plata în răboj.'
		'w':
			stamped = true
			message = 'O liniuță pentru o zi, cu plata la vedere. Când nu vine omul, rămâne rândul gol.'
		'!':
			plank = true
			message = 'Întorci scândura pe lat și-i prinzi capetele ca pe spițele roții lui Achim. Acum ține.'
		'l','j':
			lamps[actor] = true
			message = 'Omul de la %s dă semnul. Celălalt îl vede.' % ('deal' if actor==0 else 'vale')

func verb() -> String:
	match tile(tokens[actor]):
		's': return 'Schimbă pârghia'
		'x': if weight == 0: return 'Ia greutatea'
		'd': if weight == 1: return 'Așază pe cântar'
		'w': if weight == 2 and not stamped: return 'Înscrie ziua plătită'
		'!': if achim_seen and not plank: return 'Întărește scândura'
		'l','j': if not lamps[actor]: return 'Aprinde felinarul'
	return ''

func switch_actor() -> void:
	if branch != 1: return
	actor = 1 - actor
	message = PEOPLE[actor] + ' are mutarea. Celălalt rămâne unde l-ai lăsat.'

func done() -> bool:
	if branch == 0: return stamped and tile(tokens[0]) == 'e'
	if branch == 1: return lamps[0] and lamps[1] and tile(tokens[0]) == 'e' and tile(tokens[1]) == 'e'
	return false

func remember() -> void:
	history.append([tokens.duplicate(),actor,phase,weight,stamped,lamps.duplicate(),plank])
	if history.size() > 64: history.pop_front()

func undo() -> void:
	if waiting_choice() or history.is_empty(): return
	var state: Array = history.pop_back()
	tokens.assign(state[0])
	actor = state[1]
	phase = state[2]
	weight = state[3]
	stamped = state[4]
	lamps = state[5]
	plank = state[6]
	message = 'Ai întors ultima mutare.'
