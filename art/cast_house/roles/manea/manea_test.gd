extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Original = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://manea-proba.json"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * .5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func focus_manea(actor: Node3D) -> Array[Dictionary]:
	var valley := game.valley
	for radius in [1.12, 1.48, 1.98]:
		for i in 12:
			var point: Vector3 = actor.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12) * radius
			if not valley.room: point = valley.ground.surface(point)
			if not valley.can_walk(point): continue
			valley.hero.position = point
			valley._navigate(false)
			game._update_personal_prompt()
			var nearby := Personal.nearby(valley, game.story)
			for page in nearby:
				if page.id == "manea": return nearby
	return []

func select_manea(pages: Array[Dictionary]) -> void:
	if pages.size() < 2: return
	for i in pages.size():
		if pages[i].id == "manea":
			press(KEY_1 + i)
			return

func rig(actor: Node3D, form: String) -> void:
	var layers: Array = actor.get_meta(&"cast_house_layers", [])
	check(layers.size() == 3 and layers[0] == "manea" and layers[1] == form, "Montaj pe ruta " + form)
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")
		and actor.wrists[1].has_node("CastHouseOverlay"), "Trei articulații pe " + form)
	check(actor.prop.get_parent() == actor.wrists[1]
		and actor.prop.position.is_equal_approx(Vector3(0, -.03, 0)), "Prinderea ciocanului")
	for channel in ["Jaw", "Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(actor.face_skin.find_blend_shape_by_name(channel) >= 0, "Canal facial " + channel)
	var step := 1.0 / 120
	var base: Vector3 = actor.prop.position
	var observed_blink := false
	var wave: Vector3 = actor.elbows[1].rotation
	for i in 500:
		actor._process(step)
		actor.get_node("TailoredClothes")._process(step)
		observed_blink = observed_blink or actor.eyelids.get_blend_shape_value(0) > .4
	check(observed_blink, "Manea clipește în mersul ceasului")
	check(not actor.elbows[1].rotation.is_equal_approx(wave) and actor.prop.position == base,
		"Lovitura mișcă brațul iar unealta urmează priza")

func _run() -> void:
	seed(4242)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var outside: Node3D = valley.villagers.forge
	rig(outside, "vale")
	check(not valley.villagers.luca.head.has_node("CastHouseOverlay"), "Luca are propriul chip")
	var original: Array = Original.STORIES.manea
	var entry := Personal.entry("manea")
	check(entry[0] == original[0] and entry.slice(2) == original.slice(2), "Textul vorbit și alegerile originale")
	var spoken: Array = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if Personal.speaker_id(speaker) == "manea": spoken.append(words))
	var missing := 0
	for words: String in [original[2], original[3][1], original[4][1]]:
		check(words in spoken, "Replică păstrată în exportul de voci")
		if not game.voice.index.has(words.sha256_text()): missing += 1
	print("Manea, replici personale absente în banca instantaneului: %d/3" % missing)
	for i in [0, 1]:
		check(Personal.observation("manea", i) not in spoken, "Observația rămâne mută")
	check(Personal.speaker_id("Fierarul Manea") == "manea" and Personal.speaker_id("Manea") == "manea", "Aliasuri")
	var legacy := Journey.new()
	legacy.data.erase(Personal.STATE)
	for choice in [0, 1]:
		if choice == 0:
			legacy.data.eve = Journey.Midsummer.STEPS.size()
			legacy.data.q = Journey.Tale.STEPS.size()
			for i in legacy.data.q:
				var step: Dictionary = Journey.Tale.STEPS[i]
				if step.has("choices"): legacy.data.choices[str(i)] = 0
				if step.has("boss"): legacy.data.gold += 25
			check(legacy.start_bells(), "Activare canonică a clopotelor")
		else:
			legacy = Journey.new()
			legacy.data.erase(Personal.STATE)
		check(legacy.save(valley.hero.position, SLOT) and game.story.resume(SLOT), "Deschidere salvare veche")
		check(Personal.answer(game.story.data, "manea") == -1, "Nicio alegere implicită")
		var actor := outside
		if choice == 1:
			valley.enter("forge")
			game._room()
			actor = valley.residents["Fierarul Manea"]
			rig(actor, "interior")
		else:
			valley.set_task(game.story)
			game._walk()
		var pages := focus_manea(actor)
		check(not pages.is_empty(), "Apropiere de fierărie")
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_manea(pages)
		check(displays(original[2]) and displays(entry[1]), "Intrare prin H")
		check(actor.listening, "Cadrajul fixează actorul canonic")
		check(displays("Manea" if choice == 0 else "Fierarul Manea"), "Numele canonic în stare")
		press(KEY_ESCAPE)
		check(game.story.data == before and not actor.listening, "Esc revine fără alegere")
		await process_frame
		if OS.get_cmdline_user_args().is_empty():
			click(game.personal_button)
			select_manea(pages)
			check(displays(original[2]), "Clic pe oferta reală")
		else:
			press(KEY_H)
			select_manea(pages)
		press(KEY_1 + choice)
		check(displays(original[3 + choice][1]), "Rezultatul rostit")
		var after := game.story.data.duplicate(true)
		for field in [Personal.STATE, "x", "z"]:
			before.erase(field)
			after.erase(field)
		check(after == before, "Starea de quest și inventar este identică")
		press(KEY_ENTER)
		check(displays(Personal.observation("manea", choice)), "Observația ramurii după Enter")
		if OS.get_cmdline_user_args().size() == 1:
			valley.conversation.update(valley.lens, 1.0)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("urmare-%d.png" % choice))
		press(KEY_ESCAPE)
		check(game.story.resume(SLOT) and Personal.answer(game.story.data, "manea") == choice, "Alegere reluată din fișier")
		press(KEY_H)
		select_manea(pages)
		check(displays(original[3 + choice][1]) and game.personal_actions.size() == 1, "Revenirea nu redeschide alegerea")
		press(KEY_ENTER)
		check(displays(Personal.observation("manea", choice)), "Urmarea se revede din salvare")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("manea_test: %d erori" % failures)
	quit(1 if failures else 0)
