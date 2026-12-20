extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Source = preload("res://atelier/portraits/valley.gd")
const KEY := "clopotar_vale"
const SLOT := "user://proba-clopotar-vale.json"
const TITLE := "Petec de pâslă, cu un colț întors"
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(pass_condition: bool, message: String) -> void:
	if not pass_condition:
		failed += 1
		push_error(message)

func displayed(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for frame in 20:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, filename)

func _run() -> void:
	seed(826)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var actor = valley.villagers.villager
	var skin = actor.face_skin
	var tint: Material = skin.get_surface_override_material(0)
	var original: Array = Source.STORIES[KEY]
	var entry := Personal.entry(KEY)
	check(entry[1] == TITLE and entry[0] == original[0] and entry.slice(2) == original.slice(2),
		"Titlul, numele, replicile și opțiunile din portret")
	check(Personal.speaker_id(original[0]) == KEY and Personal.speaker_id("Clopotarul") == "ignat",
		"Cei doi clopotari au identități distincte")
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"Piesele sunt montate în vale")
	check(not valley.villagers.forge.head.has_node("CastHouseOverlay"), "Manea nu primește stratul")
	var capped: Node3D = actor.head.get_node("CastHouseOverlay")
	actor.head.rotation.y = .3
	check(capped.transform == Transform3D.IDENTITY and capped.global_transform == actor.head.global_transform,
		"Căciula se rotește cu capul")
	var blink: int = skin.find_blend_shape_by_name("Blink")
	var gaze: int = skin.find_blend_shape_by_name("Gaze")
	var mouth: int = skin.find_blend_shape_by_name("Round")
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	actor.eyelids.set_blend_shape_value(0, .8)
	driver._process(0.0)
	check(blink >= 0 and is_equal_approx(skin.get_blend_shape_value(blink), .8), "Clipit activ")
	actor.eyelids.set_blend_shape_value(0, 0)
	for pupil in actor.pupils:
		pupil.position.x = .0028
	actor.opening.scale.x = .036
	driver._process(0.0)
	check(gaze >= 0 and skin.get_blend_shape_value(gaze) > .9, "Privire activă")
	check(mouth >= 0 and skin.get_blend_shape_value(mouth) > .5, "Gură activă")
	game.story.data.eve = 4
	valley.set_task(game.story)
	check(game.story.task().speaker == original[0] and game.story.task().omen
		and actor.head.get_node("CastHouseOverlay") == capped, "Vestirea canonică la miezul nopții")
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.q = 6
	game.story.data.arc = 1
	valley.set_task(game.story)
	check(game.story.task().speaker == "Grăjdarul conacului"
		and not actor.head.has_node("CastHouseOverlay") and not actor.torso.has_node("CastHouseOverlay"),
		"Straturile dispar de pe actorul reutilizat la conac")
	game.story.data.q = 0
	game.story.data.arc = 0
	valley.set_task(game.story)
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")
		and actor.face_skin == skin and skin.get_surface_override_material(0) == tint,
		"Straturile revin în piață, cu aceeași față și tentă")
	valley.hero.position = valley.ground.surface(actor.position + Vector3(1.05,0,1.05))
	game._walk()
	var near := Personal.nearby(valley, game.story)
	var found := near.find_custom(func(page): return page.id == KEY)
	check(found >= 0 and game.personal_button.visible, "Declanșatorul de proximitate există")
	if found < 0:
		quit(1)
		return
	var page: Dictionary = near[found]
	game.story.data.erase(Personal.STATE)
	check(game._save(), "Salvare veche fără personal_encounters")
	var old := Game.Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data,KEY) == -1, "Încărcare salvare veche")

	valley.yaw = 0.30
	valley._update_camera(1.0)
	await capture("explorare.png")
	game._open_personal()
	if near.size() > 1: game.personal_actions[found].pressed.emit()
	check(displayed(game,original[2]) and game.personal_actions.size() == 2, "Oferta jucabilă include ambele opțiuni")
	var voice_lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker,words):
		if speaker == original[0]: voice_lines.append(words))
	check(voice_lines == [original[2],original[3][1],original[4][1]],
		"Catalogul de voci păstrează cele trei intrări canonice")
	check(game.voice.stream != null or not game.voice.index.has(original[2].sha256_text()),
		"Replica se redă dacă banca instalată o conține")
	await capture("oferta.png")
	game._personal_key(KEY_ESCAPE)
	var untouched := Game.Journey.new()
	check(untouched.resume(SLOT) and Personal.answer(untouched.data,KEY) == -1
		and game.mode == "walk", "Esc revine în explorare fără a alege")
	for choice in [0,1]:
		game.story.data = old.data.duplicate(true)
		if choice == 1: game.story.data[Personal.STATE] = {KEY: "invalid"}
		game._personal_scene(page)
		check(displayed(game,original[2]), "Datele vechi sau invalide păstrează oferta")
		if choice == 0:
			game._personal_key(KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		check(displayed(game,original[3+choice][1]), "Răspuns canonic afișat")
		game._personal_key(KEY_ENTER)
		check(displayed(game,Personal.observation(KEY,choice)) and game.voice.stream == null,
			"Consecința este afișată fără voce")
		await capture("alegere-%s.png" % choice)
		var saved := Game.Journey.new()
		check(saved.resume(SLOT) and Personal.answer(saved.data,KEY) == choice, "Alegere persistentă")
		game._personal_key(KEY_ESCAPE)
		game.story.data = saved.data
		game._personal_scene(page)
		check(displayed(game,original[3+choice][1]) and not Personal.record(saved.data,KEY,1-choice),
			"Revenirea din salvare și răspunsul unic")
		game._personal_key(KEY_ENTER)
		check(displayed(game,Personal.observation(KEY,choice)), "Consecința revine din salvare")
		game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("clopotar_vale: %d erori" % failed)
	quit(1 if failed else 0)
