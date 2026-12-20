extends SceneTree
## Proba din joc pentru Gavril, din copia asamblată cu cheia gavril.
## godot --path godot --script res://tests/gavril_joc.gd [-- DOSAR_CAPTURI]
## Fără dosar rulează și headless; cu dosar salvează explorare, ofertă și cele două alegeri.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Source = preload("res://atelier/portraits/regions.gd")
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Facts = preload("res://regions/glass/story/facts.gd")
const Profiles = preload("res://regions/glass/people/profiles.gd")
const KEY := "gavril"
const SLOT := "user://proba-gavril.json"
const TITLE := "Nodul mare de apucat și nodul mic de măsură"
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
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

func mounted(actor) -> bool:
	return actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay") \
		and actor.elbows[0].has_node("CastHouseOverlay")

## Salvare validă ajunsă în Munți, cu evenimentele obligatorii rezolvate până la `stage`.
func state(stage: String, answers: Dictionary) -> Dictionary:
	var data := Fixture.save({"petru": true, "fate": "legacy"})
	data.bells.merge({"region": "glass", "floor": "ridge", "anchor": "glass.entry"}, true)
	check(Fixture.prefix(data, stage, answers) and Game.Journey.valid(data.duplicate(true)), "Pregătirea pentru " + stage)
	return data

func enter(game, data: Dictionary) -> void:
	game.story.data = data
	game.valley.load_floor(game.story, "glass.entry")
	game.valley.set_physics_process(false)

func _run() -> void:
	seed(4417)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley = game.valley
	var original: Array = Source.STORIES[KEY]

	# Portretul: titlu nou, restul rândului canonic; numele descriptiv nu e alias.
	var row := Personal.entry(KEY)
	check(row[1] == TITLE and row[0] == original[0] and row.slice(2) == original.slice(2),
		"Titlul, numele, replicile și opțiunile din portret")
	check(Personal.speaker_id("Gavril") == KEY and Personal.speaker_id("Omul de pe poliță").is_empty(),
		"Vorbitorul canonic, fără alias pentru omul de pe poliță")
	var voice_lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == original[0]: voice_lines.append(words))
	check(voice_lines == [original[2], original[3][1], original[4][1]], "Catalogul de voci rămâne canonic")

	# Înainte de salvare: omul de pe poliță poartă straturile, dar nu are ofertă personală.
	var early := state("glass.pass_guard", {"glass.ascent": 0})
	enter(game, early)
	var ledge = valley.region.people.get(Profiles.RESCUED)
	check(ledge != null and Facts.gavril(early.bells.events).is_empty(), "Gavril este pe poliță înaintea salvării")
	check(ledge != null and mounted(ledge), "Straturile se montează și pe poliță")
	for speaker in valley.region.people:
		if speaker != Profiles.RESCUED:
			check(not valley.region.people[speaker].head.has_node("CastHouseOverlay"), "Geometria rămâne pe cheia ei: " + speaker)
	if ledge:
		valley.hero.position = valley.region.point("glass.ledge") + Vector3(.6, 0, .6)
		check(Personal.nearby(valley, game.story).all(func(page): return page.id != KEY),
			"Fără ofertă personală înaintea salvării")

	# Cele trei coborâri: brațele, funia și lumina pe pas; localnicii pe drumul ocnei.
	var paths := {"arms": {"glass.ascent": 0, "glass.pass_guard": 0},
		"rope": {"glass.ascent": 0, "glass.pass_guard": 1},
		"light": {"glass.ascent": 0, "glass.pass_guard": 2}, "locals": {"glass.ascent": 1}}
	var hearth_data := {}
	for way in paths:
		var data := state("glass.gavril", paths[way])
		check(Facts.gavril(data.bells.events) == way, "Coborârea " + way)
		enter(game, data)
		var person = valley.region.people.get(Profiles.RESCUED)
		check(person != null and person.position.distance_to(valley.region.point("glass.hearth")) < 2.0,
			"Gavril ajunge la vatră: " + way)
		check(person != null and mounted(person), "Straturile se montează la vatră: " + way)
		if way == "rope": hearth_data = data.duplicate(true)

	enter(game, hearth_data)
	var actor = valley.region.people[Profiles.RESCUED]
	var hood: Node3D = actor.head.get_node("CastHouseOverlay")
	var skin = actor.face_skin
	check(is_instance_valid(skin) and skin.find_blend_shape_by_name("Blink") >= 0
		and skin.find_blend_shape_by_name("Gaze") >= 0 and skin.find_blend_shape_by_name("Round") >= 0,
		"Rigul feței păstrează clipitul, privirea și gura")
	actor.head.rotation.y = .35
	actor.elbows[0].rotation.x = -.6
	var patch: Node3D = actor.elbows[0].get_node("CastHouseOverlay")
	check(hood.transform == Transform3D.IDENTITY and hood.global_transform == actor.head.global_transform,
		"Gluga se rotește cu capul")
	check(patch.global_transform == actor.elbows[0].global_transform, "Peticul urmează cotul îndoit")
	actor.head.rotation.y = 0
	actor.elbows[0].rotation.x = 0
	check(actor.grip != null and actor.prop.get_child_count() > 0, "Funia canonică rămâne în mâna dreaptă")

	# Primul loc liber din jurul lui, de unde se vede vatra.
	var near: Array[Dictionary] = []
	var found := -1
	for step in 16:
		var angle := TAU * step / 16.0
		valley.hero.position = actor.position + Vector3(sin(angle), 0, cos(angle)) * 1.4
		valley.hero.position.y = valley.region.height(valley.hero.position)
		if not valley.can_walk(valley.hero.position): continue
		near = Personal.nearby(valley, game.story)
		found = near.find_custom(func(page): return page.id == KEY)
		if found >= 0: break
	game._walk()
	check(found >= 0 and near[found].actor == actor and near[found].speaker == "Gavril", "Oferta de lângă vatră")
	if found < 0:
		quit(1)
		return
	var page: Dictionary = near[found]
	game.story.data.erase(Personal.STATE)
	check(game._save(), "Salvare veche fără personal_encounters")
	var old := Game.Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data, KEY) == -1 and old.data.bells.region == "glass"
		and Facts.gavril(old.data.bells.events) == "rope", "Încărcarea salvării vechi, în Munți")
	valley.yaw = -0.55
	valley._update_camera(1.0)
	await capture("explorare.png")
	game._personal_scene(page)
	check(displayed(game, original[2]) and displayed(game, TITLE) and game.personal_actions.size() == 2,
		"Oferta jucabilă cu titlul nou și ambele opțiuni")
	await capture("oferta.png")
	game._personal_key(KEY_ESCAPE)
	var untouched := Game.Journey.new()
	check(untouched.resume(SLOT) and Personal.answer(untouched.data, KEY) == -1 and game.mode == "walk",
		"Esc revine în explorare fără a alege")
	for choice in [0, 1]:
		game.story.data = old.data.duplicate(true)
		if choice == 1: game.story.data[Personal.STATE] = {KEY: "invalid"}
		game._personal_scene(page)
		check(displayed(game, original[2]), "Datele vechi sau invalide păstrează oferta")
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displayed(game, original[3 + choice][1]), "Răspunsul canonic " + str(choice))
		game._personal_key(KEY_ENTER)
		check(displayed(game, Personal.observation(KEY, choice)) and game.voice.stream == null,
			"Observația mută după răspuns")
		await capture("alegere-%s.png" % choice)
		var saved := Game.Journey.new()
		check(saved.resume(SLOT) and Personal.answer(saved.data, KEY) == choice, "Alegere persistentă")
		var sima := Personal.follow_up(saved.data, "sima", 0)
		check(sima.size() == 2 and sima[1] == Personal.CALLBACKS.sima[choice + 1], "Ecoul lui Sima urmează alegerea")
		game._personal_key(KEY_ESCAPE)
		game.story.data = saved.data
		game._personal_scene(page)
		check(displayed(game, original[3 + choice][1]) and not Personal.record(saved.data, KEY, 1 - choice),
			"Revenirea din salvare și răspunsul unic")
		game._personal_key(KEY_ENTER)
		check(displayed(game, Personal.observation(KEY, choice)), "Observația revine din salvare")
		game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("gavril: %d erori" % failed)
	quit(1 if failed else 0)
