extends SceneTree
## Copiază scriptul în rădăcina proiectului de probă asamblat.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://proba-neagu.json"
const KEY := "neagu"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func verify(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func displays(game, expected: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == expected:
			return true
	return false

func key(game, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func approach(game) -> bool:
	var valley = game.valley
	var actor = valley.villagers.spring
	for distance in [1.50, 1.15, .95]:
		for i in 12:
			var offset: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU*i/12) * distance
			var point: Vector3 = actor.position + offset
			if not valley.ground.can_stand(point): continue
			valley.hero.position = valley.ground.surface(point)
			var offers := Personal.nearby(valley, game.story)
			if offers.size() == 1 and offers[0].id == KEY and offers[0].actor == actor:
				return true
	return false

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley = game.valley
	valley.set_physics_process(false)
	var actor = valley.villagers.spring
	var canonical: Array = Canon.STORIES.neagu
	var original_lines := [canonical[2], canonical[3][1], canonical[4][1]]
	var voice_lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == canonical[0]: voice_lines.append(words))
	var recorded := 0
	for words: String in original_lines:
		verify(words in voice_lines, "Perechea exactă vorbitor și replică rămâne în registrul vocal.")
		if game.voice.index.has(words.sha256_text()):
			game.voice.prepare(words, null, true)
			verify(game.voice.stream != null and not game.voice.envelope.is_empty(),
				"Clipul vocal și anvelopa se pot citi.")
			recorded += 1
	game.voice.clear()
	print("neagu: %d din %d replici personale au înregistrare în banca de probă" % [recorded, original_lines.size()])
	verify(Personal.speaker_id("Vraciul Neagu") == KEY
		and Personal.outdoor_id("spring", "Vraciul Neagu") == KEY,
		"Numele și ruta actorului trebuie să ducă la aceeași cheie.")
	var row := Personal.entry(KEY)
	verify(row[1] == "Nodul de in de pe ulcior" and row[0] == canonical[0]
		and row.slice(2) == canonical.slice(2), "Titlul este singura înlocuire din fișa canonică.")
	verify(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")
		and not valley.villagers.hermit.head.has_node("CastHouseOverlay"), "Montaj pe Neagu, fără transfer la Onufrie.")
	verify(actor.face_skin.find_blend_shape_by_name("Blink") >= 0
		and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0
		and actor.prop.get_parent() == actor.wrists[1], "Privirea, clipitul și priza flaconului rămân montate.")
	verify(approach(game), "Oferta de la izvor este accesibilă în starea inițială.")
	for i in 80:
		if game.story.data.q == 6: break
		game.story.advance(game.story.task().get("correct", 0))
	verify(game.story.data.q == 6, "Progresul de probă ajunge la izvor.")
	for arc in [0, 2, 3]:
		game.story.data.arc = arc
		valley.set_task(game.story)
		verify(game.story.task().get("speaker") == canonical[0] and approach(game),
			"Neagu păstrează întâlnirea la pasul %d al izvorului." % arc)
	verify(game.story.task().get("choices") == ["Vindecă-l pe Petru", "Udă bradul Mumei"],
		"Alegerea apei rămâne separată de întâlnirea personală.")
	game.story.data.erase(Personal.STATE)
	verify(game._save(), "Salvare inițială fără datele întâlnirii.")
	var old := Game.Journey.new()
	verify(old.resume(SLOT) and Personal.answer(old.data, KEY) == -1, "Salvarea veche nu impune alegere.")
	var camera: Transform3D = valley.lens.global_transform
	key(game, KEY_H)
	verify(game.mode == "personal" and valley.conversation.actor == actor
		and actor.listening and displays(game, row[2]), "H deschide portretul cu replica originală.")
	key(game, KEY_ESCAPE)
	verify(game.mode == "walk" and not actor.listening
		and valley.lens.global_transform.is_equal_approx(camera), "Esc restituie privirea și camera.")
	verify(old.resume(SLOT) and Personal.answer(old.data, KEY) == -1, "Esc nu înregistrează răspuns.")
	for choice in [0,1]:
		game.story.data[Personal.STATE] = "date vechi nevalide"
		key(game, KEY_H)
		verify(game.personal_actions.size() == 2, "Datele nevalide lasă ambele alegeri.")
		if game.personal_actions.size() != 2:
			break
		if choice == 0:
			key(game, KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		verify(displays(game, row[3+choice][1]), "Mai întâi vine răspunsul rostit, fără schimbări.")
		key(game, KEY_ENTER)
		var observation := Personal.observation(KEY, choice)
		verify(not observation.is_empty() and displays(game, observation), "Apare ecoul mut al alegerii.")
		verify(old.resume(SLOT) and Personal.answer(old.data, KEY) == choice,
			"Alegerea %d se citește de pe disc." % choice)
		verify(not Personal.record(old.data, KEY, 1-choice), "Răspunsul salvat nu se poate inversa.")
		var water := Game.Journey.new()
		water.data = old.data.duplicate(true)
		water.advance(1-choice)
		verify(water.data.decisions.get("6") == 1-choice and Personal.answer(water.data, KEY) == choice,
			"Alegerea apei poate fi opusă și păstrează răspunsul personal.")
		key(game, KEY_ESCAPE)
		game.story.data = old.data.duplicate(true)
		key(game, KEY_H)
		verify(game.personal_actions.size() == 1 and displays(game, row[3+choice][1]),
			"Redeschiderea din salvare pornește de la răspunsul memorat.")
		key(game, KEY_ENTER)
		verify(displays(game, observation), "Consecința se vede și după încărcare.")
		key(game, KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("neagu: %d erori" % failures)
	quit(1 if failures else 0)
