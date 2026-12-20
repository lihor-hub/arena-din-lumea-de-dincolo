extends SceneTree
## Copiază în proiectul privat asamblat și rulează prin --script.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Text = preload("res://atelier/portraits/regions.gd")
const Beyond = preload("res://regions/beyond/story/canon.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const SLOT := "user://proba-sanziana.json"
const ID := "sanziana"
const SPEAKER := "Sânziana"
const SLOT_VALE := "bells_sanziana"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func press(key: Key) -> void:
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
	for down in [true,false]:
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

func approached(actor: Node3D) -> bool:
	var valley := game.valley
	for radius in [.95,1.35,2.1]:
		for i in 12:
			var spot := actor.position + Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*float(radius)
			if not valley.region: spot = valley.ground.surface(spot)
			if not valley.can_walk(spot): continue
			valley.hero.position = spot
			valley._navigate(false)
			game._update_personal_prompt()
			for candidate in Personal.nearby(valley,game.story):
				if candidate.actor == actor and candidate.id == ID: return true
	return false

func open_encounter(actor: Node3D) -> bool:
	if not approached(actor):
		check(false, "Oferta Sânzianei se găsește din mers.")
		return false
	var pages := Personal.nearby(game.valley,game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == ID: press(KEY_1+i)
	check(game.mode == "personal" and displays(SPEAKER),"H deschide portretul potrivit.")
	return game.mode == "personal" and displays(SPEAKER)

func costume(actor: Node3D, form: String) -> void:
	check(actor.get_meta("cast_house_layers",[null,null,[]]).slice(0,2) == [ID,form], "Ruta vizuală "+form)
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"), "Cap și vestă montate")
	check(actor.look.kid and actor.ankles[0].has_node("Opinca"), "Rig și încălțare de copil")
	check(actor.face_skin.get_surface_override_material(0) != null, "Nuanța feței rămâne activă")
	var blink := 0.0
	var jaw := 0.0
	actor.listen_to(actor.eye_position()+Vector3(.32,.23,1))
	actor.speak(true)
	actor.speech_open = .82
	for tick in 300:
		actor._process(1.0/60)
		actor.head.get_node("AtelierExpressions")._process(1.0/60)
		blink = maxf(blink,actor.eyelids.get_blend_shape_value(0))
		jaw = maxf(jaw,actor.face_skin.get_blend_shape_value(0))
	check(blink > .95 and jaw > .78 and absf(actor.head.rotation.y) > .05,
		"Clipitul, gura și urmărirea urmăresc comenzile în ambele ipostaze.")
	actor.speak(false)
	actor.end_listening()
	if form == "beyond":
		check(actor.tool == "pear" and actor.prop.get_child_count() == 1
			and actor.prop.get_parent() == actor.wrists[1], "Para rămâne în priza canonică.")

func save_frame(nume: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	if args.size() > 1 and not nume.begins_with(args[1]): return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(nume+".png")) == OK, "Randare "+nume)

func save_play_frame(actor: Node3D, nume: String) -> void:
	if OS.get_cmdline_user_args().is_empty(): return
	# Cadru de probă la distanță de joc, în decorul și lumina stației.
	# Alegem o latură deschisă a prispei ca să vedem corpul întreg.
	var valley := game.valley
	var camera := valley.lens
	var old := camera.global_transform
	var hero_visible := valley.hero.visible
	var focus := actor.global_position + Vector3.UP*.65
	valley.set_process(false)
	valley.hero.hide()
	for turn in [0.18,-.36,1.05,-1.05,1.57,-1.57,2.4,-2.4,PI]:
		var ray := Vector3(0,.82,3.8).rotated(Vector3.UP,actor.rotation.y+turn)
		var clear := true
		for i in range(2,13):
			var point := focus+ray*i/12.0
			if not (valley.region.clear_view(point) if valley.region else valley.ground.clear_view(point)):
				clear = false
				break
		if not clear: continue
		camera.global_position = focus+ray
		camera.look_at(focus)
		await save_frame(nume)
		break
	camera.global_transform = old
	valley.hero.visible = hero_visible
	valley.set_process(true)

func run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var vale: Node3D = valley.villagers[SLOT_VALE]
	check(not vale.visible, "Valea înaintea întoarcerii")
	check(Personal.outdoor_id(SLOT_VALE,"") == ID and Personal.speaker_id(SPEAKER) == ID, "Aceeași cheie în ambele regiuni")
	var row: Array = Text.STORIES[ID]
	check(Personal.entry(ID).slice(2) == row.slice(2), "Replica, etichetele și cele două răspunsuri rămân canonice")
	var line_count := 0
	var lines := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == SPEAKER: lines.append(words))
	check(lines == [row[2],row[3][1],row[4][1]], "Banca primește aceleași trei șiruri de voce")
	for words in lines:
		if game.voice.index.has(words.sha256_text()): line_count += 1
	print("Sânziana, chei de voce din bancă: %d/3" % line_count)

	for choice in [0,1]:
		var journey := game.story
		journey.data = Fixture.arrived({"court":{"court.vochita":choice}})
		check(Game.Journey.valid(journey.data.duplicate(true)), "Salvare validă la sosirea în Tărâm.")
		if choice == 0: journey.data.erase(Personal.STATE)
		else: journey.data[Personal.STATE] = "intrare veche deteriorată"
		valley.load_floor(journey,"beyond.threshold")
		game._walk()
		var actor: Node3D = valley.region.people[SPEAKER]
		costume(actor,"beyond")
		if choice == 0 and approached(actor):
			await save_play_frame(actor,"taram-joc")
		if not open_encounter(actor): break
		check(displays(row[2]) and Personal.answer(journey.data,ID) == -1, "Întâlnire disponibilă în salvarea veche")
		var before := journey.data.duplicate(true)
		press(KEY_ESCAPE)
		check(journey.data.get(Personal.STATE) == before.get(Personal.STATE)
			and journey.data.bells == before.bells and game.mode == "walk", "Esc revine fără alegere")
		if not open_encounter(actor): break
		if choice == 0:
			press(KEY_1)
		else:
			click(game.personal_actions[1])
		check(displays(row[3+choice][1]), "Răspunsul rostit apare întâi.")
		press(KEY_ENTER)
		var observation := Personal.observation(ID,choice)
		check(displays(observation) and observation.length() > 0, "Observația apare după replica originală.")
		check(game.ui.Title.get_multiline_string_size(observation,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Observația încape în subtitrare.")
		if choice == 0: await save_frame("taram-dialog")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,ID) == choice,"Alegerea persistă după citirea fișierului.")
		check(journey.data.bells == before.bells and not Personal.record(journey.data,ID,1-choice),
			"Personalul rămâne independent de quest și se scrie o singură dată.")
		press(KEY_ESCAPE)

		var events: Dictionary = journey.data.bells.events
		events.merge({"beyond.well":0,"beyond.sluice":0,"beyond.cradle":choice})
		check(Beyond.cast(journey.data).get(SPEAKER,["",""])[1] == "beyond.belfry",
			"Clopotnița după vocea mamei")
		valley.region.restore(journey.data)
		check(valley.region.people.has(SPEAKER),"Actor montat la clopotniță")
		if valley.region.people.has(SPEAKER):
			var at_belfry: Node3D = valley.region.people[SPEAKER]
			check(at_belfry.global_position.distance_to(valley.region.point("beyond.belfry")) < 2.0
				and at_belfry.head.has_node("CastHouseOverlay"), "Stratul urmărește actorul la clopotniță")
		events.merge({"beyond.life":2,"beyond.death":0,"beyond.bell":0,"beyond.vigil":0,"valley.oath":choice*2,"valley.after":0})
		valley.region.restore(journey.data)
		check(not valley.region.people.has(SPEAKER),"Prispa fără actor după întoarcere")
		journey.data.bells.region = "valley"
		valley.load_floor(journey,"mill")
		game._walk()
		check(vale.visible,"Actor disponibil în vale după întoarcere")
		var site := "mill" if choice == 0 else "ruts"
		check(vale.position.distance_to(Game.Journey.SITES[site]) < 2,"Apariție în vale la "+site)
		if choice == 0: costume(vale,"vale")
		if choice == 1 and approached(vale):
			await save_play_frame(vale,"vale-joc")
		if open_encounter(vale):
			check(displays(row[3+choice][1]),"Alegerea din Tărâm se citește și în vale.")
			press(KEY_ENTER)
			check(displays(observation), "Același ecou la revenire prin alias.")
			if choice == 1: await save_frame("vale-dialog")
			press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Proba Sânziana: %d erori" % failures)
	quit(1 if failures else 0)
