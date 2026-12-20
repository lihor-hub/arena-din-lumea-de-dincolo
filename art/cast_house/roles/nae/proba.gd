extends SceneTree
## Rulează în proiectul privat asamblat. Adaugă -- <director> pentru capturi.

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const SLOT := "user://proba-nae.json"
const NAME := "Nae, temnicerul"
const ID := "nae"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	return ok

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var location := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = location
	move.global_position = location
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = location
		event.global_position = location
		event.pressed = down
		root.push_input(event, true)

func text_visible(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func view_nae(actor: Node3D) -> bool:
	for distance in [1.50, 1.15, 1.9, 2.4]:
		for i in 12:
			var spot: Vector3 = actor.position + Vector3.BACK.rotated(Vector3.UP, i * TAU / 12) * distance
			if not game.valley.can_walk(spot): continue
			game.valley.hero.position = spot
			game.valley._navigate(false)
			game._update_personal_prompt()
			for page in Personal.nearby(game.valley, game.story):
				if page.id == ID: return true
	return false

func open_nae() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == ID:
				press(KEY_1 + i)
				break

func capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for frame in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, "Captură: " + filename)

func first_market() -> Dictionary:
	var journey := Journey.new()
	journey.data.eve = Journey.Midsummer.STEPS.size()
	journey.data.q = Journey.Tale.STEPS.size()
	for i in Journey.Tale.STEPS.size():
		var step: Dictionary = Journey.Tale.STEPS[i]
		if step.has("boss"): journey.data.gold += 25
		if step.has("choices"): journey.data.choices[str(i)] = 0
	check(journey.start_bells(), "Continuarea după epilog.")
	for id in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca", "valley.slate"]:
		check(journey.resolve_bell(id, 0), "Pregătire: " + id)
	check(journey.travel_bells("market") == "court.entry", "Pragul Târgului.")
	for id in ["court.guard", "court.crier", "court.mircea", "court.costea",
			"court.register", "court.stroe"]:
		check(journey.resolve_bell(id, 0), "Pregătire: " + id)
	return journey.data

func prove_face(actor) -> void:
	var mesh: MeshInstance3D = actor.face_skin
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	for label in ["Jaw", "Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(mesh.find_blend_shape_by_name(label) >= 0, "Control facial: " + label)
	actor.eyelids.set_blend_shape_value(0, .91)
	driver._process(0)
	check(is_equal_approx(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name("Blink")), .91),
		"Clipitul se transmite la fața canonică.")
	actor.eyelids.set_blend_shape_value(0, 0)
	for pupil in actor.pupils: pupil.position.x = .0014
	driver._process(0)
	check(is_equal_approx(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name("Gaze")), .5),
		"Privirea se transmite la fața canonică.")
	var grip: Transform3D = actor.grip_anchor.transform
	actor.clock = -.016
	actor._process(.016)
	var rest: Transform3D = actor.prop.global_transform
	actor.clock = .74
	actor._process(.016)
	check(not actor.prop.global_transform.is_equal_approx(rest) and
		actor.grip_anchor.transform == grip and actor.prop.get_parent() == actor.grip_anchor,
		"Mănunchiul păstrează priza în gest.")
	check(actor.head.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY and
		actor.torso.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY,
		"Piesele urmăresc articulațiile.")
	check(mesh.get_surface_override_material(0) != null, "Nuanțarea feței rămâne aplicată.")

func prove_voice(original: Array) -> void:
	var wanted := [original[2], original[3][1], original[4][1]]
	var found: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME: found.append(words))
	check(found == wanted, "Manifestul păstrează cele trei replici canonice.")
	var available := 0
	for words: String in wanted:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, null, true)
		check(game.voice.stream != null and game.voice.stream.get_length() > 0,
			"Fișierul vocal canonic se poate încărca.")
		available += 1
	game.voice.clear()
	print("Nae: %d/3 replici prezente în banca locală." % available)

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	var market := first_market()
	var paid := Journey.new()
	paid.data = market.duplicate(true)
	var gold: int = paid.data.gold
	check(paid.resolve_bell("court.nae", 0) and paid.data.gold == gold - 5
		and not paid.resolve_bell("court.nae", 0), "Cinci galbeni o singură dată.")
	var pie := Journey.new()
	pie.data = market.duplicate(true)
	check(pie.resolve_bell("court.pie", 0) and pie.resolve_bell("court.nae", 0)
		and pie.data.gold == gold, "Plăcinta Anicăi păstrează soldul.")
	var original: Array = Stories.STORIES[ID]
	prove_voice(original)
	var entry := Personal.entry(ID)
	check(entry[0] == NAME and entry.slice(2) == original.slice(2) and
		Personal.speaker_id(NAME) == ID and Personal.speaker_id("Dinu") != ID,
		"Vorbitorul, replicile și alegerile păstrează identitatea.")
	for answer in 2:
		var variant := market.duplicate(true)
		# A doua probă folosește ruta prin spălătorie și un câmp opțional greșit.
		if answer == 1: variant[Personal.STATE] = ["vechi"]
		var legacy := Journey.new()
		legacy.data = variant
		if answer == 1: check(legacy.resolve_bell("court.nae", 1), "Ruta prin spălătorie.")
		if not check(legacy.save(Journey.START, SLOT) and game.story.resume(SLOT), "Deschiderea salvării."): break
		check(Personal.answer(game.story.data, ID) == -1, "Nicio alegere personală anterioară.")
		game._begin()
		game.valley.set_physics_process(false)
		var actor = game.valley.region.people.get(NAME)
		if not check(actor != null and actor.head.has_node("CastHouseOverlay")
				and actor.torso.has_node("CastHouseOverlay"), "Montaj la masa cheilor."): break
		check(not game.valley.region.people["Străjerul Dinu"].head.has_node("CastHouseOverlay"),
			"Părul rămâne pe cheia lui Nae.")
		if answer == 0: prove_face(actor)
		if not check(view_nae(actor), "Apropiere cu vizibilitate la masa cheilor."): break
		if answer == 0:
			game.valley.yaw = .26
			game.valley._update_camera(1)
			await capture("targ.png")
		var before := game.story.data.duplicate(true)
		open_nae()
		check(game.mode == "personal" and text_visible(original[2]) and text_visible(entry[1]) and
			game.valley.conversation.actor == actor, "H deschide portretul actorului.")
		if answer == 0: await capture("portret.png")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before, "Esc revine fără scriere.")
		open_nae()
		if answer == 0:
			press(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		check(text_visible(original[3 + answer][1]), "Replica originală a ramurii.")
		press(KEY_ENTER)
		var observation := Personal.observation(ID, answer)
		check(not observation.is_empty() and text_visible(observation) and
			game.ui.Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
			"Consecința se vede în portret și încape în subtitrare.")
		check(not Personal.record(game.story.data, ID, 1 - answer), "Alegerea se scrie o singură dată.")
		await capture("alegere-%s.png" % answer)
		var saved := Journey.new()
		check(saved.resume(SLOT) and Personal.answer(saved.data, ID) == answer,
			"Alegerea revine din JSON.")
		for key in [Personal.STATE, "x", "z"]:
			before.erase(key)
			saved.data.erase(key)
		check(before == saved.data, "Întâlnirea nu consumă bani și nu mută pricinile.")
		press(KEY_ESCAPE)
		check(game.story.resume(SLOT), "Revenire din salvare.")
		game._begin()
		actor = game.valley.region.people.get(NAME)
		if not check(view_nae(actor), "Portretul rămâne accesibil la revenire."): break
		open_nae()
		check(text_visible(original[3 + answer][1]), "Se reia aceeași ramură.")
		press(KEY_ENTER)
		check(text_visible(observation), "Consecința reapare după încărcare.")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.queue_free()
	await process_frame
	print("Nae: %d erori." % failures)
	quit(1 if failures else 0)
