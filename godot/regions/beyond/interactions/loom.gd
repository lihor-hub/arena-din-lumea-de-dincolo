extends RefCounted
## A pick is temporary until it is beaten into the cloth. No random or timed rules.

const WIDTH := 7
const MAIN := 5
# + over, - under, . free, x catch on the opposite side of the preceding pick.
const PICKS := ['+.-.+.-', '-..+..+', '.x...x.', 'x..-..x', '.x.+.x.', 'x.....x']
const TITLES := ['Tivul', 'Fereastra din tindă', 'Făgașul suveicii', 'Trecerea', 'Loc pentru o mână', 'Cheotoarea de rezervă']
const WORDS := [
	'Prinzi cununa în cuiul războiului. Pe tivul rămas se văd ochiurile pe care trebuie să le prinzi întocmai.',
	'Fereastra are o cruce strâmbă. Fata de la masă o măsoară cu degetul: „Așa e și la noi, dacă nu tragi de canat.”',
	'Fata ține marginea pânzei fără să i-o ceri. La semnele de legare, caută pe ce parte a rămas firul în rândul dinainte.',
	'Pe pânză se văd două urme de prag. „Pe unul am stat cu picioarele goale. Pe celălalt încă nu m-am suit.”',
	'Își trage scaunul mai aproape. „Lasă loc la capăt. Nu vreau să-mi faci tu slova.”',
	'La capăt încape încă un rând, pentru o cheotoare. Fata strânge firele: „Să rămână pe cui și după ce plec.”',
]
var patterns: Array = PICKS
var rows_needed := MAIN
var cloth: Array[Array] = []
var pick: Array = []
var cursor := 0
var extra := false
var undo_stack: Array[Vector2i] = []
var message := ''

func _init() -> void:
	reset_pick()

func finished() -> bool:
	return cloth.size() >= rows_needed and (not extra or cloth.size() > rows_needed)

func reset_pick() -> void:
	pick = [0,0,0,0,0,0,0]
	cursor = 0 if cloth.size() % 2 == 0 else WIDTH - 1
	undo_stack.clear()
	message = 'Firul rămas pe suveică e liber.'

func shift(by: int) -> void:
	cursor = clampi(cursor + by, 0, WIDTH - 1)

func stitch(column: int, side: int) -> void:
	if finished() or column < 0 or column >= WIDTH or side not in [-1,1]: return
	undo_stack.append(Vector2i(column, pick[column]))
	pick[column] = side
	cursor = column
	shift(1 if cloth.size() % 2 == 0 else -1)
	message = ''

func undo() -> void:
	if undo_stack.is_empty(): return
	var last: Vector2i = undo_stack.pop_back()
	pick[last.x] = last.y
	cursor = last.x
	message = 'Ai desfăcut ultimul ochi.'

func required(at: int) -> int:
	var row := cloth.size()
	match patterns[row][at]:
		'+': return 1
		'-': return -1
		'x': return -cloth[row - 1][at]
	return 0

func verdict() -> String:
	for i in WIDTH:
		if pick[i] == 0: return 'Firul %d a rămas neatins. Treci cu suveica deasupra ori dedesubt.' % (i + 1)
		var side := required(i)
		if side != 0 and pick[i] != side:
			return 'La firul %d, prinde %s.' % [i + 1, 'pe dos față de rândul de sus' if patterns[cloth.size()][i]=='x' else ('pe față' if side>0 else 'pe dos')]
		if i >= 2 and pick[i] == pick[i - 1] and pick[i] == pick[i - 2]:
			return 'Buclă slabă la firele %d–%d. Suveica nu poate trece pe aceeași parte a trei fire la rând.' % [i - 1, i + 1]
	return ''

func beat() -> bool:
	if finished(): return false
	message = verdict()
	if not message.is_empty(): return false
	cloth.append(pick)
	reset_pick()
	message = 'Bătătura ține. Suveica a rămas la celălalt capăt.'
	if finished():
		message = 'Tivul ține. Ridică pânza de pe cui.' if rows_needed!=MAIN else '„Încă-i caldă de la mâna ta.” Fata lasă pânza pe război.'
	if cloth.size() > MAIN:
		message = 'Cheotoarea s-a prins. „Acum poate să tragă și altcineva de margine fără s-o rupă.”'
	return true

func start_extra() -> void:
	if rows_needed!=MAIN or cloth.size()!=MAIN or extra: return
	extra = true
	reset_pick()

func skip_extra() -> void:
	if cloth.size() != MAIN: return
	extra = false
	reset_pick()
