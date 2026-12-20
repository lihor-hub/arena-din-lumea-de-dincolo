extends SceneTree
## Lists every spoken [speaker, words] pair the campaign can display, all adapted variants included.
## The bank canonicalizes display aliases and distinguishes identical subtitles by speaker.
## Usage: godot --headless --path godot --script tests/voice_lines.gd -- /path/out.json
## Empty speaker = narration (unpersoned places, observations). Omen captions are left out.

const Campaign = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Tale = preload('res://tale.gd')
const Threads = preload('res://threads.gd')
const Secrets = preload('res://secrets.gd')
const Midsummer = preload('res://midsummer.gd')
const Mountain = preload('res://mountain_tale.gd')
const ParishLife = preload('res://horezu/life.gd')
const Ride = preload('res://ride/campaign.gd')

var seen := {}
var lines: Array = []


func add(speaker: String, words: String) -> void:
	if words.strip_edges().is_empty(): return
	var key := speaker + '\u0001' + words
	if seen.has(key): return
	seen[key] = true
	lines.append([speaker, words])


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error('voice_lines: pass an output path after --')
		quit(2)
		return
	var vows := [-1, 0, 1]
	var options := [null, 0, 1] # null = not recorded (old saves skip arcs)

	# Prologue: the omen step goes straight to the cinematic, so its words are not shown.
	for vow in vows:
		for s in Midsummer.STEPS:
			if s.get('omen', false): continue
			var a: Dictionary = Midsummer.adapt(s, vow)
			add(a.speaker, a.words)
	# Omen cinematic captions stay silent on purpose.
	add('',Tale.THIRD_TOLL)

	# Main tale through Threads.adapt then Midsummer.adapt, as Journey.task() does.
	for a1 in options: for a6 in options: for a10 in options: for a15 in options:
		var decisions := {}
		for pair in [['1', a1], ['6', a6], ['10', a10], ['15', a15]]:
			if pair[1] != null: decisions[pair[0]] = pair[1]
		for q in Tale.STEPS.size():
			for vow in vows:
				var t: Dictionary = Midsummer.adapt(Threads.adapt(Tale.STEPS[q], decisions), vow)
				add(t.speaker, t.words)
				if q == 10: add(t.speaker, 'Am primit și scrisoarea judelui. ' + t.words)
		for k in Threads.ARCS:
			for s in Threads.ARCS[k]:
				var a: Dictionary = Threads.adapt(s, decisions)
				add(a.speaker, a.words)
				if a.has('retry'): add(a.speaker, a.retry)
	for q in Tale.CLUES:
		var c: Dictionary = Tale.CLUES[q]
		add(c.speaker, c.words)
		add(c.speaker, c.retry)

	# Mountain quest: every step under both abbey choices (duplicates collapse).
	for i in Mountain.STEPS.size():
		for choice in [0, 1]:
			var m: Dictionary = Mountain.step(i, choice)
			add(m.speaker, m.words)

	for first in 2:
		for second in 2:
			for i in Journey.ForestTale.STEPS.size():
				var page:=Journey.ForestTale.step(i,[first,second])
				add(page.speaker,page.words)
				if page.has('retry'): add(page.speaker,page.retry)

	# Interiors across every quest state that changes a page.
	for i in Journey.Oath.STEPS.size():
		for a in 2: for b in 2: for c in 2: for d in 2:
			var page:=Journey.Oath.step(i,[a,b],[c,d])
			add(page.speaker,page.words)
	var all := Secrets.CLUES.values()
	for state in [{}, {'clues': all}, {'clues': all, 'solved': true},
			{'clues': all, 'solved': true, 'choice': 0}, {'clues': all, 'solved': true, 'choice': 1}]:
		for room in Secrets.ROOMS:
			for item in Secrets.ROOMS[room]:
				var p: Dictionary = Secrets.inspect(room, item, state)
				add(p.get('voice_speaker',p.speaker), p.words)

	for id in Campaign.DYERS: add(Campaign.DYERS[id][0], Campaign.DYERS[id][1])
	for id in Campaign.GREETINGS: add(Campaign.GREETING_VOICES.get(id, ''), Campaign.GREETINGS[id])
	# Hurezu inspections are places read by the narrator, with the clay sign loose and set.
	for id in ParishLife.INSPECTIONS:
		for sign_set in [false, true]: add('', ParishLife.inspection_words(id, sign_set))
	add('', ParishLife.PORCH_NOTE)
	# Drumul de fân: Grigore speaks at the stable; the other stops are places.
	# The spring opens its own page in either state instead of its stop text.
	for stop in Ride.L.STOPS:
		if stop != 'calare_izvor': add(Ride.stop_voice(Ride.L.STOPS[stop][1]), Ride.L.STOPS[stop][2])
	add(Ride.stop_voice(Ride.L.STOPS.calare_izvor[1]), Ride.SPRING_CLEAR)
	add(Ride.stop_voice(Ride.L.STOPS.calare_izvor[1]), Ride.SPRING_LEAVES)
	preload('res://tests/region_voice_lines.gd').collect(add)
	# Includes both decisions and the cross-character follow-ups.
	Campaign.PersonalEncounters.collect_voice_lines(add)

	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error('voice_lines: cannot write ' + args[0])
		quit(1)
		return
	file.store_string(JSON.stringify(lines, '\t'))
	file.close()
	print('voice_lines: %d lines -> %s' % [lines.size(), args[0]])
	quit(0)
