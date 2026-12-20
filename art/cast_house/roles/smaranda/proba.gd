extends "res://tests/portraits_test.gd"
## Proba Smarandei în Tărâm. Copiază ca tests/smaranda_test.gd într-o copie asamblată
## care include pachetul; opțional, după `--`, un director pentru capturi.
## Acoperă roata (beyond.smaranda), priveghiul (după roată, înainte de beyond.vigil)
## și clopotnița (beyond.wall fără beyond.death), cu același actor și același port.
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Beyond = preload("res://regions/beyond/story.gd")
const BeyondPeople = preload("res://regions/beyond/people.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const SLOT_SMARANDA := "user://test-smaranda.json"
const ACT := "Smaranda"
const ID := "smaranda"
const LAYERED := ["head", "hips", "elbow_l", "elbow_r"]

func capture(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(label + ".png")) == OK,
		"captură " + label)

func sockets(actor) -> Dictionary:
	return {"head": actor.head, "torso": actor.torso, "hips": actor.hips,
		"elbow_l": actor.elbows[0], "elbow_r": actor.elbows[1], "wrist_l": actor.wrists[0],
		"wrist_r": actor.wrists[1], "ankle_l": actor.ankles[0], "ankle_r": actor.ankles[1]}

func dressed(actor, site: String) -> bool:
	var ok := check(actor.id == "beyond/Smaranda" and actor.tool == "bowl", "%s: identitate și strachină" % site)
	var joints := sockets(actor)
	for key in joints:
		var mounted: bool = joints[key].has_node("CastHouseOverlay")
		ok = check(mounted == (key in LAYERED), "%s: strat la %s = %s" % [site, key, key in LAYERED]) and ok
	var layers: Array = actor.get_meta("cast_house_layers", ["", "", []])
	ok = check(layers[0] == ID and layers[1] == "beyond" and layers[2].size() == 4, "%s: patru straturi beyond" % site) and ok
	ok = check(actor.prop.get_parent() == actor.wrists[1], "%s: strachina în priza canonică" % site) and ok
	return ok

func station(site: String) -> Node3D:
	var valley := game.valley
	valley.load_floor(game.story, site)
	game._walk()
	var people: Dictionary = valley.region.people
	if not check(people.has(ACT), "Smaranda la " + site): return null
	var actor: Node3D = people[ACT]
	check(actor.global_position.distance_to(valley.region.point(site)) < 2.5, "Smaranda stă lângă " + site)
	for other in people:
		if other != ACT and people[other].has_meta("cast_house_layers"):
			check(people[other].get_meta("cast_house_layers")[0] != ID, other + " nu poartă straturile Smarandei")
	return actor

func run() -> void:
	game.slot = SLOT_SMARANDA
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)

	# --- Roata: salvare veche validă, fără portrete, până la beyond.smaranda.
	var old := Fixture.arrived()
	check(Journey.valid(old) and not old.has(Personal.STATE), "salvare veche validă fără portrete")
	check(Fixture.prefix(old, "beyond.smaranda") and Beyond.ready(old, "beyond.smaranda"), "roata e disponibilă")
	game.story.data = old
	check(game.story.save(Vector3.ZERO, SLOT_SMARANDA) and game.story.resume(SLOT_SMARANDA),
		"încărcare reală a salvării vechi")
	var actor := station("beyond.smaranda")
	if actor == null:
		game.free()
		quit(1)
		return
	dressed(actor, "roată")
	for morph in ["Blink", "Gaze", "LookUp", "Brow", "Jaw"]:
		check(actor.face_skin.find_blend_shape_by_name(morph) >= 0, "canal de față " + morph)
	actor.set_process(false)
	var driver = actor.head.get_node_or_null("AtelierExpressions")
	if check(driver != null, "expresiile rămân pe cap"):
		var gaze := actor.face_skin.find_blend_shape_by_name("Gaze") as int
		var blink := actor.face_skin.find_blend_shape_by_name("Blink") as int
		for pupil in actor.pupils:
			pupil.position.x = .002
		actor.eyelids.set_blend_shape_value(0, 0)
		driver._process(0.0)
		check(actor.face_skin.get_blend_shape_value(gaze) > .5, "privire transmisă feței")
		actor.eyelids.set_blend_shape_value(0, 1)
		driver._process(0.0)
		check(actor.face_skin.get_blend_shape_value(blink) == 1, "clipit transmis feței")
	actor.set_process(true)
	# Piesele urmăresc articulațiile în gestul cu strachina.
	var cuff: Node3D = actor.elbows[1].get_node("CastHouseOverlay")
	var before: Vector3 = cuff.global_position
	for i in 40: await process_frame
	actor.clock += 4.0
	actor.work_clock = actor.clock
	actor._process(0.0)
	check(cuff.global_transform.origin.distance_to(actor.elbows[1].global_position) < .001, "mânecarul rămâne pe cot")
	print("deplasare cot în gest: %.3f m" % before.distance_to(cuff.global_position))

	var original: Array = Original.STORIES[ID]
	var updated := Personal.entry(ID)
	check(updated[1] == "Pielița udă cu care n-a netezit toarta" and [updated[0], updated[2], updated[3], updated[4]] ==
		[original[0], original[2], original[3], original[4]], "titlu nou; replici și opțiuni păstrate")
	check(Personal.speaker_id(ACT) == ID and not Personal.CALLBACKS.has(ID), "cheie unică, fără ecou")
	var voices := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == ACT: voices.append(words))
	for words in [original[2], original[3][1], original[4][1]]:
		check(voices.has(words), "pereche canonică de voce")
	print("voce în bancă: %d/3" % [original[2], original[3][1], original[4][1]].filter(
		func(w): return game.voice.index.has(w.sha256_text())).size())

	check(can_approach(ID, actor.position), "ofertă în raza de interacțiune")
	var approach: Vector3 = valley.hero.position
	var unchosen := game.story.data.duplicate(true)
	check(Personal.follow_up(unchosen, ID, 0) == [original[3][1]], "fără ecou: rămâne replica originală")
	press(KEY_H)
	select_person(ID)
	check(game.mode == "personal" and displays(original[2]) and displays(updated[1]),
		"portretul arată titlul nou și replica de intrare")
	await capture("roata-intrebare")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == unchosen, "Esc revine fără scriere")

	for choice in [0, 1]:
		game.story.data = unchosen.duplicate(true)
		if choice == 1: game.story.data[Personal.STATE] = "date vechi invalide"
		var prior := game.story.data.duplicate(true)
		move_to(approach)
		press(KEY_H)
		select_person(ID)
		await process_frame
		check(game.personal_actions.size() == 2, "ambele gesturi sunt oferite")
		if choice == 0 and game.personal_actions.size() == 2:
			click(game.personal_actions[0])
		else:
			press(KEY_2)
		check(displays(original[3 + choice][1]), "replica ramurii %d" % choice)
		press(KEY_ENTER)
		var words := Personal.observation(ID, choice)
		check(not words.is_empty() and displays(words) and not voices.has(words) and game.voice.stream == null,
			"urmarea mută a gestului %d" % choice)
		await capture("roata-alegerea-%d" % choice)
		var disk := Journey.new()
		check(disk.resume(SLOT_SMARANDA) and Personal.answer(disk.data, ID) == choice,
			"ramura %d se reîncarcă din fișier" % choice)
		check(disk.data.bells == prior.bells and disk.data.gold == prior.gold, "questurile și aurul rămân intacte")
		check(not Personal.record(disk.data, ID, 1 - choice), "răspunsul salvat nu se suprascrie")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		move_to(approach)
		press(KEY_H)
		select_person(ID)
		check(game.personal_actions.size() == 1 and displays(original[3 + choice][1]),
			"revedere cu alegerea reținută")
		press(KEY_ENTER)
		check(displays(words), "urmarea se vede și după încărcare")
		press(KEY_ESCAPE)

	# --- Priveghiul: după roată, Smaranda trece lângă Costea, cu același port.
	var kept := game.story.data.duplicate(true)
	check(game.story.resolve_bell("beyond.smaranda", 0), "pagina de la roată se închide canonic")
	check(BeyondPeople.cast(game.story.data)[ACT][1] == "beyond.vigil", "distribuția o mută la priveghi")
	actor = station("beyond.vigil")
	if actor:
		dressed(actor, "priveghi")
		check(can_approach(ID, actor.position), "portretul se deschide la priveghi")
		press(KEY_H)
		select_person(ID)
		check(game.mode == "personal" and displays(Personal.entry(ID)[1]), "același titlu la priveghi")
		await capture("priveghi")
		press(KEY_ESCAPE)
		var costea: Node3D = valley.region.people.get("Costea")
		check(costea == null or not costea.has_meta("cast_house_layers")
			or costea.get_meta("cast_house_layers")[0] == "costea", "Costea își păstrează portul propriu")

	# --- Clopotnița: după scândura cu nume și înaintea Clopotului Morții.
	var belfry := Fixture.arrived()
	if Fixture.prefix(belfry, "beyond.death") and belfry.bells.events.has("beyond.wall"):
		game.story.data = belfry
		check(not Beyond.ready(belfry, "beyond.smaranda"), "roata nu se oferă cât stă la clopotniță")
		actor = station("beyond.belfry")
		if actor:
			dressed(actor, "clopotniță")
			await capture("clopotnita")
	else:
		print("clopotnița: drumul canonic spre beyond.death nu trece prin beyond.wall în fixture")
	game.story.data = kept
	DirAccess.remove_absolute(SLOT_SMARANDA)
	game.free()
	print("smaranda_test: %d erori" % failures)
	quit(1 if failures else 0)
