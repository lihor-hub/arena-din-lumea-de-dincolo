extends SceneTree
# Se execută dintr-o copie privată a jocului cu pachetul montat.
const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const Source = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://proba-safta.json"

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition: return
	failures += 1
	push_error(message)

func push(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = position
	move.global_position = position
	root.push_input(move,true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		root.push_input(event,true)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func approach(site: String, offset: Vector3) -> void:
	var valley := game.valley
	valley.hero.position = valley.ground.surface(Journey.SITES[site] + offset)
	valley._navigate(false)
	game._update_personal_prompt()

func open_safta() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	var position := pages.find_custom(func(page): return page.id == "safta")
	check(position >= 0, "Întâlnirea Saftei este oferită.")
	if position < 0: return
	push(KEY_H)
	if pages.size() > 1: push(KEY_1 + position)
	check(game.mode == "personal" and game.valley.conversation.actor == game.valley.villagers.mill,
		"Portretul are actorul canonic.")

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for i in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(name + ".png")) == OK,
		"Imagine salvată pentru " + name)

func _run() -> void:
	DirAccess.remove_absolute(SLOT)
	game.slot = SLOT
	root.add_child(game)
	game.free_cursor = true
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var safta: Node3D = valley.villagers.mill
	var layers: Array = safta.get_meta("cast_house_layers", ["", "", []])
	check(layers[0] == "safta" and layers[1] == "vale" and layers[2].size() == 3,
		"Toate cele trei modele sunt montate de Vale.")
	for socket: Node3D in [safta.head, safta.torso, safta.hips]:
		check(socket.has_node("CastHouseOverlay"), "Strat montat pe articulația canonică.")
	check(not valley.villagers.ionut.has_meta("cast_house_layers"),
		"Ionuț nu poartă modelele Saftei.")
	for morph in ["Blink", "Gaze", "LookUp", "Jaw"]:
		check(safta.face_skin.find_blend_shape_by_name(morph) >= 0,
			"Control păstrat: " + morph)
	check(safta.prop.get_parent() == safta.wrists[1], "Sita se află în priza canonică.")
	var original: Array = Source.STORIES.safta
	var authored := Personal.entry("safta")
	check(authored[0] == original[0] and authored.slice(2) == original.slice(2),
		"Numele, textul rostit, răspunsurile și ordinea se păstrează.")
	check(Personal.speaker_id(original[0]) == "safta" and Personal.outdoor_id("mill", "") == "safta",
		"Numele și locul duc la aceeași cheie.")
	var voiced := {}
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == original[0]: voiced[words] = game.voice.index.has(words.sha256_text()))
	for words in [original[2], original[3][1], original[4][1],
			Personal.CALLBACKS.safta[1], Personal.CALLBACKS.safta[2]]:
		check(voiced.has(words), "Perechea exactă vorbitor + replică se exportă.")
		if not voiced.get(words, false): print("Lipsește înregistrarea canonică: ", words.left(40))
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	game.story.data.q = 1
	game.story.data.arc = 3
	valley.set_task(game.story)
	check(valley.villagers.ionut.visible and not safta.visible, "Schimbul de la moară rămâne activ.")
	game.story.data.q = 0
	game.story.data.arc = 0
	valley.set_task(game.story)
	approach("mill", Vector3(.65, 0, 1.24))
	safta.clock = 1.0
	open_safta()
	check(displays(authored[1]) and displays(original[2]), "Indiciul și replica sunt în portret.")
	check(not voiced[original[2]] or game.voice.stream != null, "Replica de intrare înregistrată se încarcă.")
	await capture("dialog")
	push(KEY_ESCAPE)
	check(game.mode == "walk" and Personal.answer(game.story.data, "safta") == -1,
		"Esc închide fără alegere.")
	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		check(Personal.follow_up(game.story.data, "safta", choice).size() == 1,
			"Ecoul cere întâlnirea lui Ionuț.")
		if choice == 1: game.story.data[Personal.STATE] = "date vechi invalide"
		check(Personal.record(game.story.data, "ionut", choice), "Amintirea lui Ionuț se poate înscrie.")
		open_safta()
		if choice == 0: push(KEY_1)
		else: click(game.personal_actions[1])
		check(displays(original[3 + choice][1]) and (not voiced[original[3 + choice][1]] or game.voice.stream != null),
			"Răspunsul rostit se afișează și se încarcă.")
		push(KEY_ENTER)
		check(displays(Personal.CALLBACKS.safta[choice + 1]) and (not voiced[Personal.CALLBACKS.safta[choice + 1]] or game.voice.stream != null),
			"Ecoul rostit al lui Ionuț se afișează și se încarcă.")
		push(KEY_ENTER)
		check(displays(Personal.observation("safta", choice)) and game.voice.stream == null,
			"Consecința e distinctă și mută.")
		await capture("alegerea-" + str(choice + 1))
		check(not Personal.record(game.story.data, "safta", 1 - choice),
			"Răspunsul nu poate fi suprascris.")
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, "safta") == choice,
			"Alegerea se păstrează la reîncărcare.")
		game.story.data = disk.data
		push(KEY_ESCAPE)
		open_safta()
		check(displays(original[3 + choice][1]), "Revenirea citește răspunsul salvat.")
		push(KEY_ESCAPE)

	game.story.data.bells.active = true
	game.story.data.bells.events["valley.after"] = 0
	valley.set_task(game.story)
	check(Journey.Bells.available(game.story.data, "valley.winter"),
		"După mărturiile întoarcerii se oferă prima iarnă.")
	approach("cart", Vector3(.38, 0, 1.15))
	check(safta.position.distance_to(Journey.SITES.cart) < 3 and safta.visible
		and safta.get_meta("cast_house_layers") == layers, "La car rămân același actor și același port.")
	open_safta()
	await capture("car")
	push(KEY_ESCAPE)
	approach("mill", Vector3(.65, 0, 1.24))
	check(safta.position.distance_to(Journey.SITES.mill) < 3 and safta.visible,
		"Moara rămâne accesibilă cât timp lucrarea de iarnă așteaptă.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Proba Saftei: %d erori." % failures)
	quit(1 if failures else 0)
