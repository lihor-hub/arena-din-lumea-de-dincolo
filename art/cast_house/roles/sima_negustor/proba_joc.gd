extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/valley.gd")
const Slot = "user://proba-sima-negustor.json"
const Id = "sima_negustor"
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func displays(game, words: String) -> bool:
	for node in game.ui.page.get_children():
		if node is Label and node.text == words: return true
	return false

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := Game.new()
	game.slot = Slot
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	root.size = Vector2i(1280,720)
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var sima = valley.villagers.market
	var original: Array = Stories.STORIES[Id]
	var entry := Personal.entry(Id)
	check(entry[0] == original[0] and entry.slice(2) == original.slice(2), "Identitatea, replica și opțiunile sunt canonice.")
	check(Personal.speaker_id(original[0]) == Id and Personal.speaker_id("Sima") == "sima", "Cei doi Sima au chei separate.")
	check(Personal.answer({Personal.STATE: {Id: 7}},Id) == -1, "Alegerea opțională invalidă nu blochează dialogul.")
	var voice_lines: Array[String] = []
	Personal.collect_voice_lines(func(name: String, words: String):
		if name == original[0]: voice_lines.append(words))
	check(voice_lines == [original[2],original[3][1],original[4][1]], "Trei perechi canonice de voce; observațiile sunt mute.")
	check(sima.head.has_node("CastHouseOverlay") and sima.torso.has_node("CastHouseOverlay"), "Piesele sunt montate pe actorul din piață.")
	check(not valley.villagers.bailey.head.has_node("CastHouseOverlay"), "Piesele nu se propagă la actorul vecin.")
	check(sima.face_skin.find_blend_shape_by_name("Gaze") >= 0 and sima.face_skin.find_blend_shape_by_name("Blink") >= 0 and sima.beard_jaw != null, "Nu înlocuim comenzile feței.")
	var nearby: Array[Dictionary] = []
	for i in 12:
		var p: Vector3 = valley.ground.surface(sima.position + Vector3.FORWARD.rotated(Vector3.UP, i*TAU/12)*1.7)
		if not valley.can_walk(p): continue
		valley.hero.position = p
		nearby = Personal.nearby(valley,game.story)
		if nearby.size() == 1 and nearby[0].id == Id: break
	check(nearby.size() == 1 and nearby[0].id == Id, "Oferta este accesibilă în piață, cu vizibilitate.")
	if errors:
		game.free()
		quit(1)
		return
	var before := FileAccess.get_file_as_bytes(Slot)
	game._open_personal()
	check(displays(game, original[2]) and displays(game, entry[1]), "Portretul arată indiciul nou și întrebarea canonică.")
	if not args.is_empty():
		await get_tree_frames()
		check(root.get_texture().get_image().save_png(args[0]) == OK, "Am salvat portretul din piață.")
	if args.size() > 1:
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.position = valley.lens.global_position
		camera.fov = 70
		camera.look_at(sima.global_position + Vector3.UP)
		camera.current = true
		game.ui.hide()
		await get_tree_frames()
		check(root.get_texture().get_image().save_png(args[1]) == OK, "Am salvat cadrul larg din același punct din piață.")
		valley.lens.current = true
		camera.free()
		game.ui.show()
	game._personal_key(KEY_ESCAPE)
	var disk := Game.Journey.new()
	check(game.mode == "walk" and disk.resume(Slot) and not disk.data.has(Personal.STATE)
		and before == FileAccess.get_file_as_bytes(Slot), "Esc lasă salvarea veche neschimbată.")
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		game._open_personal()
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[choice+3][1]), "Răspunsul rostit rămâne canonic.")
		game._personal_key(KEY_ENTER)
		var observation := Personal.observation(Id,choice)
		check(not observation.is_empty() and displays(game,observation), "Se afișează urmarea distinctă, după replică.")
		check(disk.resume(Slot) and Personal.answer(disk.data,Id) == choice and Personal.answer(disk.data,"sima") == -1,
			"Urmarea persistă la reîncărcare numai pentru negustor.")
		check(not Personal.record(disk.data,Id,1-choice), "Prima alegere rămâne înregistrată.")
		game._close_personal()
	check_expression(sima)
	DirAccess.remove_absolute(Slot)
	game.free()
	print("proba_sima: %d erori." % errors)
	quit(1 if errors else 0)

func check_expression(sima) -> void:
	var driver := sima.head.get_node("AtelierExpressions") as Node3D
	var blink: int = sima.face_skin.find_blend_shape_by_name("Blink")
	var gaze: int = sima.face_skin.find_blend_shape_by_name("Gaze")
	sima.sway_seed = 0.0
	sima.clock = .080
	sima._face_motion(.02)
	driver.call("_process",.02)
	check(sima.face_skin.get_blend_shape_value(blink) > .9, "Pleoapa se închide cu pălăria montată.")
	sima.clock = 1.0
	sima.gaze_target = Vector2(.8,0)
	sima.next_glance = 10.0
	sima._face_motion(.1)
	driver.call("_process",.1)
	check(sima.face_skin.get_blend_shape_value(gaze) > .2, "Privirea încă mișcă morful.")
	sima.speak(true)
	sima.speech_open = .72
	sima._face_motion(.14)
	check(sima.face_skin.get_blend_shape_value(0) > .4 and sima.beard_jaw.get_blend_shape_value(0) > .4,
		"Deschiderea gurii mișcă în continuare fața și barba.")

func get_tree_frames() -> void:
	for i in 6:
		await process_frame
		await RenderingServer.frame_post_draw
