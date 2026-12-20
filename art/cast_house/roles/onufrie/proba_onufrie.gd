extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Original = preload("res://atelier/portraits/valley.gd")
const ID := "onufrie"
const SLOT := "user://proba-casa-onufrie.json"

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _shows(game: Game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words:
			return true
	return false


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(path) == OK, "Salvare cadru: " + path)


func _run() -> void:
	DirAccess.remove_absolute(SLOT)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._create()
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.q = 1
	game._begin()
	var world := game.valley
	var actor: Node3D = world.villagers.hermit
	var layers: Array = actor.get_meta(&"cast_house_layers", ["", "", []])
	_check(layers[0] == ID and layers[1] == "vale" and layers[2].size() == 2, "Montaj la chilie.")
	_check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"Cap și piept, pe articulații distincte.")
	_check(not world.villagers.abbey.head.has_node("CastHouseOverlay"), "Gluga rămâne la Onufrie.")
	_check(Personal.outdoor_id("hermit", "") == ID and Personal.speaker_id("Pustnicul Onufrie") == ID,
		"Cheia din vale și identificarea după vorbitor.")
	var row: Array = Original.STORIES[ID]
	_check(Personal.entry(ID)[1] == "Săculețul cu pietre de prag", "Titlul din manifest.")
	_check(Personal.entry(ID).slice(2) == row.slice(2), "Textul și indicii alegerilor rămân canonici.")
	var collected: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == row[0]:
			collected.append(words))
	var missing := 0
	for words: String in [row[2], row[3][1], row[4][1]]:
		_check(collected.has(words), "Pereche canonică la exportul de voci.")
		if not game.voice.index.has(words.sha256_text()):
			missing += 1
		else:
			game.voice.prepare(words, null, true)
			_check(game.voice.stream != null and not game.voice.envelope.is_empty(),
				"Înregistrarea și anvelopa replicii personale din bancă.")
	_check(collected.size() == 3, "Observațiile rămân mute.")
	print("Înregistrări personale absente în banca testată: %d/3." % missing)
	game.voice.prepare(Game.Journey.Mountain.STEPS[3].words, null, true)
	_check(game.voice.stream != null and not game.voice.envelope.is_empty(), "Înregistrarea din Fagul despicat.")
	game.voice.silence()

	var found := false
	for offset in [Vector3(0,0,1.8), Vector3(1.7,0,0), Vector3(-1.7,0,0), Vector3(0,0,-1.7)]:
		world.hero.position = world.ground.surface(actor.position + offset)
		if Personal.nearby(world, game.story).any(func(page): return page.id == ID):
			found = true
			break
	_check(found, "Întâlnirea se oferă pe traseul normal, la apropiere.")
	if not found:
		game.free()
		quit(1)
		return
	var player_position := world.hero.position
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var offset := world.hero.position - actor.position
		world.yaw = atan2(offset.x, offset.z) + .43
		world._update_camera(1)
		await _capture(args[0].path_join("chilie-explorare.png"))
	game._open_personal()
	_check(world.conversation.actor == actor and game.mode == "personal" and _shows(game, row[2]),
		"Portretul și replica de deschidere pe ruta de proximitate.")
	if not args.is_empty() and layers[2].size() == 2:
		for i in 12:
			await process_frame
		actor.set_process(false)
		for layer: Node3D in layers[2]:
			layer.hide()
		await _capture(args[0].path_join("chilie-portret-baza.png"))
		for layer: Node3D in layers[2]:
			layer.show()
		await _capture(args[0].path_join("chilie-portret.png"))
		actor.set_process(true)
	game._personal_key(KEY_ESCAPE)
	_check(Personal.answer(game.story.data, ID) == -1 and not game.story.data.has(Personal.STATE),
		"Esc înainte de răspuns lasă datele vechi fără câmpul opțional.")
	_check(world.conversation.actor == null and world.hero.position.is_equal_approx(player_position),
		"Ieșirea restabilește explorarea.")

	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		if choice == 1:
			game.story.data[Personal.STATE] = {ID: "1"}
		_check(Personal.answer(game.story.data, ID) == -1, "Salvare veche sau valoare invalidă.")
		game._open_personal()
		if choice == 0:
			game._personal_key(KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		_check(_shows(game, row[3+choice][1]), "Răspuns rostit pentru alegerea %d." % choice)
		game._personal_key(KEY_ENTER)
		var observation := Personal.observation(ID, choice)
		_check(_shows(game, observation) and not game.voice.playing,
			"Consecința mută este afișată pentru alegerea %d." % choice)
		if not args.is_empty():
			await _capture(args[0].path_join("alegerea-%d.png" % choice))
		var disk := Game.Journey.new()
		_check(disk.resume(SLOT) and Personal.answer(disk.data, ID) == choice,
			"Alegerea %d rămâne după încărcare." % choice)
		game._personal_key(KEY_ESCAPE)
		game.story.data = disk.data
		game._open_personal()
		_check(_shows(game, row[3+choice][1]) and not Personal.record(game.story.data, ID, 1-choice),
			"Revenirea nu redeschide alegerea.")
		game._personal_key(KEY_ENTER)
		_check(_shows(game, observation), "Consecința revine din salvare.")
		game._personal_key(KEY_ESCAPE)

	var blink = actor.face_skin.find_blend_shape_by_name("Blink")
	var gaze = actor.face_skin.find_blend_shape_by_name("Gaze")
	_check(blink >= 0 and gaze >= 0 and actor.beard_jaw.find_blend_shape_by_name("Jaw") >= 0,
		"Canalele originale de clipit, privire și mandibulă.")
	actor.set_process(false)
	actor.listen_to(actor.eye_position() + Vector3(.74, .16, 1.65))
	actor.speak(true)
	actor.speech_open = .85
	var jaw_max := 0.0
	var blink_max := 0.0
	var gaze_max := 0.0
	for i in 275:
		actor._process(1.0/60)
		actor.head.get_node("AtelierExpressions")._process(1.0/60)
		jaw_max = maxf(jaw_max, actor.face_skin.get_blend_shape_value(0))
		blink_max = maxf(blink_max, actor.face_skin.get_blend_shape_value(blink))
		gaze_max = maxf(gaze_max, absf(actor.face_skin.get_blend_shape_value(gaze)))
	_check(jaw_max > .7 and blink_max > .85 and gaze_max > .005,
		"Rigul execută deschiderea gurii, clipitul și privirea laterală.")
	print("Onufrie: %d erori. Maxime mandibulă %.3f, clipit %.3f, privire %.3f." %
		[failures, jaw_max, blink_max, gaze_max])
	game.free()
	DirAccess.remove_absolute(SLOT)
	quit(1 if failures else 0)
