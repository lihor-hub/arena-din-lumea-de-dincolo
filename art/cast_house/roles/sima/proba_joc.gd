extends SceneTree
## Proba din joc pentru Sima din Tărâm, din copia asamblată cu cheia sima.
## godot --path godot --script res://tests/sima_joc.gd [-- DOSAR_CAPTURI]
## Fără dosar rulează și headless; cu dosar salvează explorare, ofertă și cele două alegeri.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Source = preload("res://atelier/portraits/regions.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const People = preload("res://regions/beyond/people.gd")
const KEY := "sima"
const SLOT := "user://proba-sima.json"
const TITLE := "Covrigul strâmb legat de pălărie"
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
	return actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")

## Salvare ajunsă în Tărâm; `gavril` cere scena din Munți care îl aduce pe Sima.
func state(gavril: bool, gavril_answer := -1) -> Dictionary:
	var opts := {"style": 0, "fate": "sluice", "brothers": 1, "glass": {"glass.ascent": 0}}
	if gavril: opts["glass_extra"] = ["glass.gavril"]
	var data := Fixture.arrived(opts)
	check(Fixture.prefix(data, "beyond.sima" if gavril else "beyond.table") and Game.Journey.valid(data.duplicate(true)),
		"Pregătirea salvării, gavril=" + str(gavril))
	if gavril_answer >= 0: data[Personal.STATE] = {"gavril": gavril_answer}
	return data

## Pornește jocul din salvare, pe calea reluării: sarcina, ancora și etajul regiunii.
func enter(game, data: Dictionary) -> void:
	game.story.data = data
	game._begin()
	game.valley.set_physics_process(false)
	check(game.valley.region != null and game.valley.region.region == "beyond", "Reluarea în Tărâm")

func _run() -> void:
	seed(4417)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game.muted = true
	game._apply_mute()
	var valley = game.valley
	var original: Array = Source.STORIES[KEY]

	# Portretul: titlu nou, restul rândului canonic; fără alias și fără fuziune cu negustorul.
	var row := Personal.entry(KEY)
	check(row[1] == TITLE and row[0] == original[0] and row.slice(2) == original.slice(2),
		"Titlul, numele, replicile și opțiunile din portret")
	check(Personal.speaker_id("Sima") == KEY and Personal.speaker_id("Sima, negustorul") == "sima_negustor",
		"Cei doi Sima rămân chei separate")
	var voice_lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == original[0]: voice_lines.append(words))
	check(voice_lines.slice(0, 3) == [original[2], original[3][1], original[4][1]]
		and voice_lines.slice(3) == Personal.CALLBACKS.sima.slice(1), "Catalogul de voci rămâne canonic")

	# Fără scena lui Gavril din Munți, Sima nu e în sat și nimic nu se montează.
	var early := state(false)
	enter(game, early)
	check(not valley.region.people.has("Sima") and not People.cast(early).has("Sima"), "Sima lipsește fără glass.gavril")
	check(Personal.nearby(valley, game.story).all(func(page): return page.id != KEY), "Fără ofertă fără Sima")

	var data := state(true)
	enter(game, data)
	var actor = valley.region.people.get("Sima")
	check(actor != null and actor.position.distance_to(valley.region.point("beyond.sima")) < 2.0, "Sima stă la taraba cu pere")
	if actor == null:
		quit(1)
		return
	check(mounted(actor), "Pălăria și cămașa se montează pe actorul din Tărâm")
	check(actor.id == "beyond/Sima" and actor.look.get("prop") == "pretzels", "Rigul și covrigii canonici")
	for speaker in valley.region.people:
		if speaker != "Sima":
			var other = valley.region.people[speaker]
			check(not other.head.has_node("CastHouseOverlay") or other.get_meta("cast_house_layers", ["", ""])[0] != KEY,
				"Geometria rămâne pe cheia ei: " + speaker)
	var hat: Node3D = actor.head.get_node("CastHouseOverlay")
	var shirt: Node3D = actor.torso.get_node("CastHouseOverlay")
	var skin = actor.face_skin
	check(is_instance_valid(skin) and skin.find_blend_shape_by_name("Blink") >= 0
		and skin.find_blend_shape_by_name("Gaze") >= 0 and skin.find_blend_shape_by_name("Round") >= 0,
		"Rigul feței păstrează clipitul, privirea și gura")
	actor.head.rotation = Vector3(.25, .4, 0)
	actor.torso.rotation.y = -.2
	check(hat.transform == Transform3D.IDENTITY and hat.global_transform == actor.head.global_transform,
		"Pălăria se rotește cu capul")
	check(shirt.global_transform == actor.torso.global_transform, "Cămașa urmează torsul")
	actor.head.rotation = Vector3.ZERO
	actor.torso.rotation = Vector3.ZERO
	check(actor.prop.get_child_count() > 0 and actor.tool == "pretzels", "Covrigii canonici rămân în mână")

	# Primul loc liber din jurul lui, de unde se vede taraba.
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
	check(found >= 0 and near[found].actor == actor and near[found].speaker == "Sima", "Oferta de la tarabă")
	if found < 0:
		quit(1)
		return
	var page: Dictionary = near[found]
	game.story.data.erase(Personal.STATE)
	check(game._save(), "Salvare veche fără personal_encounters")
	var old := Game.Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data, KEY) == -1 and old.data.bells.region == "beyond",
		"Încărcarea salvării vechi, în Tărâm")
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
	# Alegerile, fără ecou (Gavril încă nerăspuns), apoi cu ecoul fiecărei alegeri a lui Gavril.
	for gavril in [-1, 0, 1]:
		for choice in [0, 1]:
			game.story.data = old.data.duplicate(true)
			if gavril >= 0: game.story.data[Personal.STATE] = {"gavril": gavril}
			elif choice == 1: game.story.data[Personal.STATE] = {KEY: "invalid"}
			game._personal_scene(page)
			check(displayed(game, original[2]), "Datele vechi sau invalide păstrează oferta")
			if choice == 0: game._personal_key(KEY_1)
			else: game.personal_actions[1].pressed.emit()
			check(displayed(game, original[3 + choice][1]), "Răspunsul canonic " + str(choice))
			var lines := Personal.follow_up(game.story.data, KEY, choice)
			check(lines.size() == (1 if gavril < 0 else 2), "Ecoul lui Gavril doar după alegerea lui")
			if gavril >= 0:
				game._personal_key(KEY_ENTER)
				check(displayed(game, Personal.CALLBACKS.sima[gavril + 1]), "Ecoul " + str(gavril))
			game._personal_key(KEY_ENTER)
			check(displayed(game, Personal.observation(KEY, choice)) and game.voice.stream == null,
				"Observația mută după răspuns și ecou")
			if gavril < 0: await capture("alegere-%s.png" % choice)
			var saved := Game.Journey.new()
			check(saved.resume(SLOT) and Personal.answer(saved.data, KEY) == choice
				and Personal.answer(saved.data, "gavril") == gavril, "Alegere persistentă, Gavril neatins")
			game._personal_key(KEY_ESCAPE)
			game.story.data = saved.data
			game._personal_scene(page)
			check(displayed(game, original[3 + choice][1]) and not Personal.record(saved.data, KEY, 1 - choice),
				"Revenirea din salvare și răspunsul unic")
			game._personal_key(KEY_ENTER)
			if gavril >= 0: game._personal_key(KEY_ENTER)
			check(displayed(game, Personal.observation(KEY, choice)), "Observația revine din salvare")
			game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("sima: %d erori" % failed)
	quit(1 if failed else 0)
