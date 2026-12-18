extends SceneTree

const O = preload('res://oath_tale.gd')
const F = preload('res://forest_tale.gd')
var errors := 0

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok: errors += 1

func _initialize() -> void:
	var sites := ['glade', 'lodge', 'ruin', 'well', 'dance', 'lake', 'roots', 'altar']
	var speakers := {'': sites, 'Vânătorul Petru': ['lodge'], 'Ileana Ielelor': ['dance', 'lake'],
		'Fârtatul': sites, 'Nefârtatul': sites}
	check(O.STEPS.size() >= 10 and O.STEPS.size() <= 13, 'step count')
	var hunts := {}
	var decisions := 0
	for i in O.STEPS.size():
		var s: Dictionary = O.STEPS[i]
		for k in ['at', 'title', 'speaker', 'words']:
			check(typeof(s.get(k)) == TYPE_STRING, 'step %d has %s' % [i, k])
		check(s.at in sites and speakers.has(s.speaker) and s.at in speakers[s.speaker], 'step %d site and speaker' % i)
		check(not s.has('trial') and not s.has('correct'), 'step %d no trial or riddle' % i)
		if s.has('hunt'):
			hunts[s.hunt] = s.at
			check(not s.has('choices'), 'hunt %d has no choice' % s.hunt)
		if s.has('choices'):
			decisions += 1
			check(s.choices.size() == 2 and s.choices.all(func(c): return c.length() < 31), 'step %d choices' % i)
	check(hunts == {0: 'ruin', 1: 'roots', 2: 'altar'}, 'hunts 0 ruin, 1 roots, 2 altar')
	check(decisions == 2, 'two decisions')
	var by_words := {}
	var longest := 0
	for f0 in 2: for f1 in 2:
		for combo in [[], [0], [1], [0, 0], [0, 1], [1, 0], [1, 1]]:
			for i in O.STEPS.size():
				var s: Dictionary = O.step(i, combo, [f0, f1])
				longest = maxi(longest, s.words.length())
				check(not by_words.has(s.words) or by_words[s.words] == s.speaker, 'subtitle %d unique per speaker' % i)
				by_words[s.words] = s.speaker
	check(longest < 245, 'subtitles under 245 (%d)' % longest)
	check(O.step(2, [], [0, 0]).words != O.step(2, [], [0, 1]).words, 'forest clay echoes at the ruin')
	check(O.step(4, [], [0, 0]).words != O.step(4, [], [1, 0]).words, 'forest song echoes in Petru motive')
	check(O.step(5, [0], []).words != O.step(5, [1], []).words, 'nail choice echoes at the oak')
	for i in [9, 10]:
		var seen := {}
		for c in [[0, 0], [0, 1], [1, 0], [1, 1]]: seen[O.step(i, c, c).words] = true
		check(seen.size() == 4, 'step %d has four versions' % i)
	var ends := {}
	for c in [[0, 0], [0, 1], [1, 0], [1, 1]]:
		ends[O.ending(c)] = true
		check(O.ending(c).length() <= 90 and O.bells(c) != '', 'ending and bell echo %s' % str(c))
	check(ends.size() == 4 and O.ending([0]) == '' and O.bells([1]) == '', 'four endings, none early')
	check(O.step(-1, [], []).is_empty() and O.step(O.STEPS.size(), [], []).is_empty(), 'out of range')
	O.step(10, [1, 1], []).words = 'x'
	check(O.STEPS[10].words != 'x', 'step returns a copy')
	check(F.STEPS.size() > 0 and F.SONG.size() == 2 and F.CLAY.size() == 2, 'forest answers shape matches')
	print('errors: %d' % errors)
	quit(1 if errors else 0)
