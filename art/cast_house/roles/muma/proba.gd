extends SceneTree
## Dintr-o copie privată asamblată: --script res://tests/muma_proba.gd [-- director-imagini]
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const Fighter = preload("res://fighter.gd")
const Enemies = preload("res://enemies.gd")
const SLOT := "user://muma-proba.json"
const ID := "muma"
const TRACE := "CastHouseTraces/muma"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		push_error(note)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.set_process(false)
	game.valley.set_physics_process(false)
	var valley = game.valley
	var journey = game.story
	for i in 64:
		if journey.data.q == 7 and journey.task().get("boss",-1) == 2: break
		journey.advance(journey.task().get("correct", 0))
	check(journey.data.q == 7 and journey.task().get("boss",-1) == 2,
		"Starea de dinaintea luptei vine din progresul canonic.")
	var point: Vector3 = valley.ground.surface(Game.Journey.SITES.cart)
	valley.hero.position = valley.ground.surface(point + Vector3(0,0,1.3))
	game._walk()
	check(not valley.ground.has_node(TRACE) and Personal.nearby(valley,journey).all(func(p): return p.id != ID),
		"Înainte de q=8 nu există nici obiect, nici ofertă.")
	check(valley.guardian != null and valley.guardian.head.has_node("CastHouseOverlay")
		and valley.guardian.chest.has_node("CastHouseOverlay"), "Paza vie de la car folosește montajul de duel.")
	var args := OS.get_cmdline_user_args()
	var cam: Camera3D
	if not args.is_empty() and valley.guardian:
		root.size = Vector2i(1280,720)
		var guard: Fighter = valley.guardian
		guard.pose(0.0)
		var at := guard.position + Vector3.UP*1.10
		var from := guard.head.global_basis * Vector3(sin(.43),0,cos(.43))
		cam = Camera3D.new()
		valley.add_child(cam)
		cam.current = true
		cam.fov = 49
		cam.position = at + 2.85*from.normalized() + Vector3.UP*.38
		cam.look_at(at)
		valley.hero.hide()
		var face := guard.head.get_node("CastHouseOverlay") as Node3D
		var coat := guard.chest.get_node("CastHouseOverlay") as Node3D
		face.hide()
		coat.hide()
		await _capture(args[0].path_join("paza-inainte.png"))
		face.show()
		coat.show()
		await _capture(args[0].path_join("paza-dupa.png"))
		valley.hero.show()
	journey.advance()
	check(journey.data.q == 8, "Progresul după duel păstrează răsplata și obiectivul.")
	game._walk()
	var trace: Node3D = valley.ground.get_node_or_null(TRACE)
	check(trace != null and trace.position.is_equal_approx(point), "Urma e la suprafața făgașului.")
	var pages := Personal.nearby(valley,journey)
	check(pages.size() == 1 and pages[0].id == ID and pages[0].actor == null, "O singură ofertă, fără corp.")
	var page := Personal.scene(ID)
	var row: Array = Canon.STORIES[ID]
	check(Personal.entry(ID) == row and Personal.speaker_id(row[0]) == ID,
		"Indiciul, numele, cele două replici și alegerile sunt canonice.")
	var recorded: Array[String] = []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == row[0]: recorded.append(words))
	check(recorded == [row[2], row[3][1], row[4][1]], "Setul de cuvinte trimise la banca de voci e neschimbat.")
	game._open_personal()
	check(game.mode == "personal" and displays(game, row[2]), "Oferta reală deschide întâlnirea.")
	game._personal_key(KEY_ESCAPE)
	check(not journey.data.has(Personal.STATE), "Esc nu înregistrează răspunsul.")
	for water in [0,1]:
		for choice in [0,1]:
			journey.data.decisions["6"] = water
			journey.data.erase(Personal.STATE)
			check(game._save(), "Salvarea veche se poate scrie.")
			var save := Game.Journey.new()
			check(save.resume(SLOT) and Personal.answer(save.data, ID) == -1, "Salvarea veche păstrează oferta.")
			game._open_personal()
			check(game.personal_actions.size() == 2, "Ambele răspunsuri sunt disponibile.")
			if choice == 0: game._personal_key(KEY_1)
			elif game.personal_actions.size() == 2: game.personal_actions[1].pressed.emit()
			check(displays(game,row[3+choice][1]), "Replica canonică se afișează prima.")
			game._personal_key(KEY_ENTER)
			var after := Personal.observation(ID, choice)
			check(not after.is_empty() and displays(game,after), "O observație distinctă urmează replicii.")
			if cam and water == 1:
				cam.current = true
				cam.position = point + Vector3(2.23,1.46,1.04)
				cam.look_at(point + Vector3(-.69,.2,0))
				valley.hero.hide()
				await _capture(args[0].path_join("alegere-%d.png" % choice))
				valley.hero.show()
			check(save.resume(SLOT) and Personal.answer(save.data,ID) == choice and save.data.decisions["6"] == water,
				"Amintirea și apa vie persistă independent în același slot.")
			check(not Personal.record(save.data, ID, 1-choice), "Răspunsul păstrat nu poate fi suprascris.")
			game._personal_key(KEY_ESCAPE)
			game._personal_scene(page)
			check(displays(game,row[3+choice][1]), "Revenirea nu redeschide alegerile.")
			game._personal_key(KEY_ESCAPE)
	check(is_instance_valid(trace) and valley.ground.get_node_or_null(TRACE) == trace, "Aceeași ancoră nu dublează urma.")

	if cam and is_instance_valid(trace):
		valley.marker.hide()
		cam.current = true
		cam.fov = 48
		cam.position = point + Vector3(2.23,1.46,1.04)
		cam.look_at(point + Vector3(-.69,.22,0))
		valley.hero.hide()
		trace.hide()
		await _capture(args[0].path_join("car-inainte.png"))
		trace.show()
		await _capture(args[0].path_join("car-dupa.png"))
		valley.hero.show()
	journey.data.q = 7
	valley.set_task(journey)
	check(not is_instance_valid(trace), "Revenirea sub prag elimină urma.")
	game.free()
	DirAccess.remove_absolute(SLOT)
	_poses()
	print("muma_proba: %d erori" % failures)
	quit(1 if failures else 0)

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(path) == OK, "Captura nu a putut fi scrisă.")

func _poses() -> void:
	var foe := Fighter.new()
	root.add_child(foe)
	foe.build(true)
	foe.reset(2.0)
	var hurt := foe.hurt.duplicate()
	var grip := foe.sword.transform
	Enemies.dress(foe, 2, null)
	var head := foe.head.get_node_or_null("CastHouseOverlay") as Node3D
	var chest := foe.chest.get_node_or_null("CastHouseOverlay") as Node3D
	check(head != null and chest != null and foe.head.has_node("BestiaryOutfit"), "Ambele piese, plus chipul nativ.")
	check(foe.hurt == hurt and foe.sword.transform == grip, "Montajul nu mută contactul sau priza.")
	foe.strike(Fighter.HIGH)
	for i in [0.0, .23, .36, .51]:
		foe.clock = i
		foe.pose(1.0/120.0)
		if head and chest:
			check(head.transform.is_equal_approx(Transform3D.IDENTITY) and head.global_transform.is_equal_approx(foe.head.global_transform)
				and chest.global_transform.is_equal_approx(foe.chest.global_transform), "Straturile urmează pivotul în tăietura înaltă.")
	Enemies.dress(foe, 1, null)
	check(not foe.head.has_node("CastHouseOverlay") and not foe.chest.has_node("CastHouseOverlay"),
		"Strigoiul nu moștenește piesele Mumei.")
	foe.free()
