extends SceneTree

const S = preload('res://secrets.gd')
var errors := 0

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok: errors += 1

func _initialize() -> void:
	var st := {}
	check(S.valid(st) and st == {'clues': [], 'solved': false, 'choice': -1}, 'empty state normalizes')
	check(S.journal({}) == '' and S.ending({}) == '', 'nothing before the quest starts')
	for room in S.ROOMS:
		for item in S.ROOMS[room]:
			var step: Dictionary = S.inspect(room, item, st)
			check(step.words.length() <= 280 and not step.has('choices'), 'plain step %s/%s' % [room, item])
	check(S.inspect('forge', 'nope', st).is_empty(), 'unknown item is empty')
	check(S.advance('toader', 'masa', st, 1) == '' and not st.solved, 'riddle locked without clues')
	# Any order: manor first, then forge, then judge.
	for key in ['manor/masa', 'forge/unelte', 'toader/lada']:
		var p: PackedStringArray = key.split('/')
		check(S.advance(p[0], p[1], st, -1).begins_with('Indiciu'), 'clue ' + key)
	check(S.advance('toader', 'lada', st, -1) == '', 'clue counts once')
	check(S.advance('forge', 'vatra', st, -1) == '' and st.clues.size() == 3, 'flavor adds nothing')
	var riddle: Dictionary = S.inspect('toader', 'masa', st)
	check(riddle.choices == S.RIDDLE, 'riddle offered after three clues')
	check(S.advance('toader', 'masa', st, 0) != '' and not st.solved, 'wrong answer retries')
	S.advance('toader', 'masa', st, S.RIDDLE_CORRECT)
	check(st.solved and S.inspect('toader', 'masa', st).choices == S.DECISION, 'decision offered')
	var saved := st.duplicate(true)
	for answer in 2:
		var s2: Dictionary = JSON.parse_string(JSON.stringify(saved))
		check(S.valid(s2) and typeof(s2.choice) == TYPE_INT, 'JSON round trip')
		S.advance('toader', 'masa', s2, answer)
		check(s2.choice == answer, 'choice %d recorded' % answer)
		check(S.ending(s2).length() <= 100 and S.ending(s2) != '', 'ending %d short' % answer)
		check(S.journal(s2).contains('saci'), 'journal %d' % answer)
		check(S.advance('toader', 'masa', s2, 1 - answer) == '' and s2.choice == answer, 'choice is final')
	check(not S.valid({'clues': ['raboj'], 'solved': true}), 'solved needs all clues')
	check(not S.valid({'clues': ['x']}), 'unknown clue rejected')
	check(not S.valid({'choice': 1.0}), 'choice needs a solved riddle')
	check(not S.valid({'clues': 'raboj'}), 'bad type rejected')
	print('errors: %d' % errors)
	quit(1 if errors else 0)
