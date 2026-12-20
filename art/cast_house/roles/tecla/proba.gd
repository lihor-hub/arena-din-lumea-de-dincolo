extends SceneTree
## Se copiază în res://tests/ într-un proiect privat cu pachetul Tecla asamblat.
const Game = preload("res://campaign.gd")
const People = preload("res://regions/beyond/people.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const Personal = Game.PersonalEncounters
const SLOT := "user://proba-tecla.json"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		failures += 1
	return ok

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func approach(game, actor: Node3D) -> Dictionary:
	for radius in [1.35, 1.8, 2.4]:
		for i in 12:
			var spot := actor.position + Vector3.FORWARD.rotated(Vector3.UP, i*TAU/12)*float(radius)
			if not game.valley.can_walk(spot): continue
			game.valley.hero.position = spot
			game.valley._navigate(false)
			game._update_personal_prompt()
			var pages := Personal.nearby(game.valley, game.story)
			for index in pages.size():
				if pages[index].id == "tecla": return {"index": index, "total": pages.size()}
	return {}

func open_tecla(offer: Dictionary) -> void:
	press(KEY_H)
	if offer.total > 1: press(KEY_1 + offer.index)

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(name)) == OK, "Captură " + name)

func run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var personal: Array = Personal.entry("tecla")
	var canonical: Array = Original.STORIES.tecla
	check(Personal.speaker_id("Tecla") == "tecla" and personal[0] == canonical[0], "Identitate")
	check(personal.slice(2) == canonical.slice(2), "Replici și opțiuni păstrate")
	check(Personal.observation("tecla", 0) != Personal.observation("tecla", 1), "Urmări distincte")

	for oath in [-1, 0, 1, 2]:
		game.story.data = Fixture.arrived()
		if oath >= 0:
			var route := {"beyond.sluice": 2, "beyond.pages": 1, "beyond.bell": 1}
			if not check(Fixture.prefix(game.story.data, "beyond.vigil", route)
					and game.story.resolve_bell("beyond.vigil", 0), "Priveghiul înainte de jurământ"): continue
			if oath == 2:
				for event in ["beyond.sanziana", "beyond.iovan", "beyond.parley"]:
					check(game.story.resolve_bell(event, 0), "Deschiderea Învoielii: " + event)
			if not check(game.story.travel_bells("beyond.home") == "square", "Ieșirea în vale"): continue
			for event in ["valley.reunion", "valley.lucahome"]:
				check(game.story.resolve_bell(event, 0), "Revenirea acasă: " + event)
			if not check(game.story.resolve_bell("valley.oath", oath)
					and game.story.resolve_bell("valley.after", 0), "Jurământul %d" % oath): continue
			check(game.story.travel_bells("square") == "beyond.home", "Întoarcerea în Tărâm")
		check(Game.Journey.valid(game.story.data.duplicate(true)), "Starea inițială trece validarea")
		var site := "beyond.sanziana" if oath < 0 else "beyond.threshold"
		game.valley.load_floor(game.story, site)
		game._walk()
		var region = game.valley.region
		var te = region.people.get("Tecla")
		if not check(te != null and People.staged_cast(game.story.data).Tecla[1] == site,
				"Tecla la stația potrivită pentru jurământul %d" % oath): continue
		var row: Array = People.staged_cast(game.story.data).Tecla
		check(te.position.is_equal_approx(region.point(site) + row[2]), "Poziție canonică")
		for socket: Node3D in [te.head, te.hips, te.elbows[0], te.elbows[1], te.wrists[1]]:
			check(socket.has_node("CastHouseOverlay"), "Piesă montată pe articulația originală")
		check(te.prop.get_parent() == te.wrists[1] and te.contact.get_parent() == te.prop,
			"Rogojina și contactul original au aceiași părinți")
		check(te.face_skin.find_blend_shape_by_name("Blink") >= 0
			and te.face_skin.find_blend_shape_by_name("Gaze") >= 0, "Clipit și privire")
		if oath > 0: continue
		var offer := approach(game, te)
		if not check(not offer.is_empty(), "Tecla intră în ofertele din apropiere"): continue
		if oath == -1 and not OS.get_cmdline_user_args().is_empty():
			var boom: Vector3 = game.valley.hero.position - te.position
			game.valley.yaw = atan2(boom.x, boom.z) + .85
			game.valley._update_camera(1)
			await capture("ulita.png")
		var before := game.story.data.duplicate(true)
		open_tecla(offer)
		check(game.mode == "personal" and displays(game, personal[1]) and displays(game, canonical[2]),
			"Intrare în portret prin tastatură")
		if oath == -1: await capture("prispa.png")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before, "Esc revine fără a scrie")
		open_tecla(offer)
		var choice: int = oath + 1
		press(KEY_1 + choice)
		check(displays(game, canonical[3+choice][1]), "Replica originală a răspunsului")
		press(KEY_ENTER)
		check(displays(game, Personal.observation("tecla", choice)), "Observația mută după replică")
		if oath == 0: await capture("prag.png")
		else: await capture("asezare.png")
		var disk := Game.Journey.new()
		if check(disk.resume(SLOT), "Salvarea personală se încarcă"):
			check(Personal.answer(disk.data, "tecla") == choice, "Alegere reținută pe cheia Tecla")
			var copy := game.story.data.duplicate(true)
			for key in [Personal.STATE, "x", "z"]:
				copy.erase(key)
				before.erase(key)
			check(copy == before, "Câmpurile de joc și de poveste sunt păstrate")
			press(KEY_ESCAPE)
			game.story.data = disk.data
			open_tecla(offer)
			press(KEY_ENTER)
			check(displays(game, Personal.observation("tecla", choice)), "Aceeași urmare la revenire")
		press(KEY_ESCAPE)
	game.valley.unload_floor()
	game.free()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(SLOT)
	print("Tecla: %d erori." % failures)
	quit(1 if failures else 0)
