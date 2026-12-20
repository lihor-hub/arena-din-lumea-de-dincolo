extends "res://tests/portraits_test.gd"
## Copiază în tests/floarea_test.gd din copia asamblată. Opțional: director pentru capturi.
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Beyond = preload("res://regions/beyond/story.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const SLOT_FLOAREA := "user://test-floarea.json"
const ACT := "Floarea"
const ID := "floarea"
const EVENT := "beyond.spindle"

func capture(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(label + ".png")) == OK,
		"captură " + label)

func run() -> void:
	game.slot = SLOT_FLOAREA
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var old := Fixture.arrived()
	check(Journey.valid(old) and not old.has(Personal.STATE), "salvare veche validă fără portrete")
	check(not Beyond.ready(old, EVENT), "questul cere vizita la prag")
	game.story.data = old
	check(game.story.resolve_bell("beyond.threshold", 0), "pragul canonic")
	check(Beyond.ready(old, EVENT), "questul fusului se deschide după prag")
	check(game.story.save(Vector3.ZERO, SLOT_FLOAREA) and game.story.resume(SLOT_FLOAREA),
		"încărcare reală a salvării vechi")
	valley.load_floor(game.story, EVENT)
	game._walk()

	if not check(valley.region.people.has(ACT), "Floarea pe prispă"):
		game.free()
		quit(1)
		return
	var actor = valley.region.people[ACT]
	check(actor.id == "beyond/Floarea" and actor.tool == "none", "identitate regională și mâini libere")
	for joint in [actor.head, actor.torso, actor.hips, actor.elbows[0], actor.elbows[1]]:
		check(joint.has_node("CastHouseOverlay"), "GLB montat la " + str(joint))
	for joint in [actor.wrists[0], actor.wrists[1], actor.ankles[0], actor.ankles[1]]:
		check(not joint.has_node("CastHouseOverlay"), "prinderea și talpa sunt libere")
	check(actor.prop.get_parent() == actor.wrists[1] and actor.prop.get_child_count() == 0,
		"priza canonică, fără unealtă adăugată")
	check(Personal.speaker_id(ACT) == ID and Personal.speaker_id("Femeia cu fusul") == "tudosia",
		"surorile au chei separate")
	for morph in ["Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(actor.face_skin.find_blend_shape_by_name(morph) >= 0, "canal de față " + morph)

	actor.set_process(false)
	var driver = actor.head.get_node("AtelierExpressions")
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

	var original: Array = Original.STORIES[ID]
	var updated := Personal.entry(ID)
	check(original[1] != updated[1] and [updated[0], updated[2], updated[3], updated[4]] ==
		[original[0], original[2], original[3], original[4]], "replici și opțiuni păstrate integral")
	var voices := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == ACT: voices.append(words))
	for words in [original[2], original[3][1], original[4][1],
			Personal.CALLBACKS[ID][1], Personal.CALLBACKS[ID][2]]:
		check(voices.has(words), "pereche canonică de voce")

	check(can_approach(ID, actor.position), "ofertă în raza de interacțiune")
	var approach: Vector3 = valley.hero.position
	var unchosen := game.story.data.duplicate(true)
	check(Personal.follow_up(unchosen, ID, 0) == [original[3][1]], "fără ecou înainte de Tudosia")
	press(KEY_H)
	select_person(ID)
	check(game.mode == "personal" and displays(original[2]) and displays(updated[1]),
		"portretul arată indiciul și replica de intrare")
	await capture("prispa-intrebare")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == unchosen, "Esc revine fără scriere")

	for choice in [0, 1]:
		game.story.data = unchosen.duplicate(true)
		check(Personal.record(game.story.data, "tudosia", choice), "ramura anterioară a Tudosiei")
		var before := game.story.data.duplicate(true)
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
		check(displays(Personal.CALLBACKS[ID][choice + 1]), "ecoul Tudosiei %d" % choice)
		press(KEY_ENTER)
		var words := Personal.observation(ID, choice)
		check(not words.is_empty() and displays(words) and not voices.has(words),
			"urmarea mută a gestului %d" % choice)
		await capture("prispa-alegerea-%d" % choice)
		var disk := Journey.new()
		check(disk.resume(SLOT_FLOAREA) and Personal.answer(disk.data, ID) == choice,
			"ramura %d se reîncarcă din fișier" % choice)
		check(disk.data.bells == before.bells and disk.data.gold == before.gold,
			"questurile și aurul rămân intacte")
		check(not Personal.record(disk.data, ID, 1 - choice), "răspunsul salvat nu se suprascrie")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		move_to(approach)
		press(KEY_H)
		select_person(ID)
		check(game.personal_actions.size() == 1 and displays(original[3 + choice][1]),
			"revedere cu alegerea reținută")
		press(KEY_ENTER)
		press(KEY_ENTER)
		check(displays(words), "urmarea se vede și după încărcare")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT_FLOAREA)
	game.free()
	print("floarea_test: %d erori" % failures)
	quit(1 if failures else 0)
