extends "res://tests/portraits_test.gd"
## Copiază în tests/ într-un proiect privat cu rolul Stanca asamblat.

const SPEAKER := "Jupâneasa Stanca"
const ID := "stanca"
const STANCA_SLOT := "user://test-stanca.json"
const People = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func place(events: Dictionary) -> Node3D:
	game.story.data.bells.merge({
		"region": "court", "floor": "market", "tracking": true, "active": true,
		"events": events, "anchor": "court.entry",
	}, true)
	game.valley.load_floor(game.story, "court.entry")
	game._walk()
	return game.valley.region.people.get(SPEAKER)

func study_rig(actor: Node3D) -> void:
	var layers: Array = actor.get_meta(Layers.TAG, ["", "", []])[2]
	check(layers.size() == 3, "maramă, haină și poale montate")
	for socket in [actor.head, actor.torso, actor.hips]:
		check(socket.get_node_or_null("CastHouseOverlay") in layers, "prinderea urmează articulația")
	check(actor.authored_prop.get_parent() == actor.prop, "tăblița rămâne la prinderea canonică")
	var before_mesh: Mesh = actor.face_skin.mesh
	var blink := false
	var speaking := false
	var looking := false
	actor.speak(true)
	actor.speech_open = .82
	for tick in range(330):
		actor._process(1.0/60)
		actor.head.get_node("AtelierExpressions")._process(1.0/60)
		blink = blink or actor.face_skin.get_blend_shape_value(
			actor.face_skin.find_blend_shape_by_name("Blink")) > .90
		speaking = speaking or actor.face_skin.get_blend_shape_value(0) > .70
		if tick == 70:
			actor.speak(false)
		looking = looking or absf(actor.face_skin.get_blend_shape_value(
			actor.face_skin.find_blend_shape_by_name("Gaze"))) > .1
	check(blink and speaking and looking and actor.face_skin.mesh == before_mesh,
		"clipit, privire și maxilar active pe sculptura canonică")

func see_station(actor: Node3D, station: String) -> void:
	var region := game.valley.region
	var cast_row: Array = People.cast(game.story.data)[SPEAKER]
	check(cast_row[1] == station and actor.position.is_equal_approx(
		region.point(station) + cast_row[2]), "poziționare canonică la " + station)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		root.size = Vector2i(1100, 620)
	game.slot = STANCA_SLOT
	root.add_child(game)
	game.muted = true
	game.free_cursor = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var before_court: Dictionary = Journey.new().data
	before_court.eve = Journey.Midsummer.STEPS.size()
	before_court.q = Journey.Tale.STEPS.size()
	before_court.choices = {"9": 0, "17": 0, "19": 0}
	before_court.decisions = {"15": 0}
	for step in Journey.Tale.STEPS:
		if step.has("boss"):
			before_court.gold += 25
	var at_hearing := {}
	for event in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca",
			"valley.slate", "court.guard", "court.crier", "court.mircea", "court.costea",
			"court.register", "court.stroe", "court.infirmary", "court.habits",
			"court.font", "court.cradle", "court.vochita", "court.nae", "court.mother",
			"court.bargain", "court.ilinca", "court.cantor", "court.belfry", "court.pen"]:
		at_hearing[event] = 0
		before_court.gold += Journey.Bells.reward(event, 0)
	var stanca := place({})
	if not check(stanca != null, "apariție la târg"):
		quit(1)
		return
	see_station(stanca, "court.stanca")
	check(Personal.speaker_id(SPEAKER) == ID, "exact un vorbitor și cheie")
	for index: int in ([0, 1] if args.is_empty() else [1]):
		game.story.data = before_court.duplicate(true)
		check(not game.story.data.has(Personal.STATE), "salvare inițială fără alegeri personale")
		stanca = place(at_hearing.duplicate())
		if not check(stanca != null, "apariție la Banca Sfatului"):
			break
		see_station(stanca, "court.bench")
		if index == 0:
			study_rig(stanca)
		if not check(can_approach(ID, stanca.position), "drum și vizibilitate către Stanca"):
			break
		check(game.story.save(game.valley.hero.position, STANCA_SLOT) and game.story.resume(STANCA_SLOT),
			"încărcare inițială din fișier")
		var before := game.story.data.duplicate(true)
		if not args.is_empty() and index == 1:
			var valley := game.valley
			var camera: Camera3D = valley.lens
			var previous := camera.global_transform
			var hero_visible: bool = valley.hero.visible
			valley.set_process(false)
			valley.hero.hide()
			camera.global_position = (stanca.global_position + stanca.global_basis.z * 3.1
				+ stanca.global_basis.x * .60 + Vector3.UP*1.52)
			camera.look_at(stanca.global_position + Vector3.UP*.88)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(args[0] + "-mers.jpg", .92) == OK,
				"cadru la distanță de joc")
			camera.global_transform = previous
			valley.hero.visible = hero_visible
			valley.set_process(true)
		press(KEY_H)
		select_person(ID)
		check(game.mode == "personal" and displays(Personal.catalog()[ID][2]),
			"personajul rostește întrebarea canonică")
		var opening_words: String = Personal.catalog()[ID][2]
		if game.voice.index.has(opening_words.sha256_text()):
			check(game.voice.stream is AudioStreamOggVorbis, "întrebarea se decodează")
		check(displays(Personal.entry(ID)[1]), "titlul indică broșa montată")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.valley.conversation.actor == null
			and game.story.data == before, "Esc revine la mers fără să scrie")
		await process_frame
		if args.is_empty():
			click(game.personal_button)
		else:
			press(KEY_H)
		select_person(ID)
		if not check(game.mode == "personal", "opțiunile se redeschid din mers"):
			break
		press(KEY_1 + index)
		var voiced: String = Personal.catalog()[ID][3+index][1]
		if game.voice.index.has(voiced.sha256_text()):
			check(game.voice.stream is AudioStreamOggVorbis, "replica %d se decodează" % index)
			print("Banca de voci: replica %d a Stancăi se decodează." % index)
		else:
			print("Banca existentă nu conține replica %d a Stancăi." % index)
		check(displays(voiced), "răspunsul rostit rămâne canonic")
		press(KEY_ENTER)
		check(displays(Personal.observation(ID, index)), "urmarea alegerii apare în pagină")
		check(not game.voice.playing, "observația rămâne tăcută")
		if not args.is_empty() and index == 1:
			game.valley.conversation.update(game.valley.lens, .45)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(args[0] + "-dialog.jpg", .92) == OK,
				"cadru în dialog")
		var disk := Journey.new()
		var loaded := disk.resume(STANCA_SLOT)
		check(loaded and Personal.answer(disk.data, ID) == index,
			"salvare și încărcare pentru alegerea %d" % index)
		check(not Personal.record(disk.data, ID, 1-index), "rezultatul poate fi scris o singură dată")
		for field in ["x", "z", Personal.STATE]:
			before.erase(field)
			disk.data.erase(field)
		var current: Dictionary = game.story.data.duplicate(true)
		for field in ["x", "z", Personal.STATE]:
			current.erase(field)
		check(current == before and disk.data == before, "restul progresului este identic")
		press(KEY_ESCAPE)
		check(game.story.resume(STANCA_SLOT), "revenire din salvare")
		press(KEY_H)
		select_person(ID)
		check(displays(voiced), "revenirea redeschide răspunsul memorat")
		press(KEY_ENTER)
		check(displays(Personal.observation(ID, index)), "urmarea revine cu același indice")
		press(KEY_ESCAPE)
	var after_hearing := at_hearing.merged({"court.verdict": 0})
	stanca = place(after_hearing)
	if check(stanca != null, "apariție după verdict"):
		see_station(stanca, "court.stanca")
	var wrong := {Personal.STATE: {ID: "unu"}}
	check(Personal.answer(wrong, ID) == -1, "date opționale greșite")
	check(not Personal.catalog()[ID][2].is_empty(), "întâlnirea istorică disponibilă")
	DirAccess.remove_absolute(STANCA_SLOT)
	game.free()
	print("Stanca: %d erori" % failures)
	quit(1 if failures else 0)
