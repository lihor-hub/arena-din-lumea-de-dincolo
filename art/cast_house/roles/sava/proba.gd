extends SceneTree

const Game = preload("res://campaign.gd")
const Journey = preload("res://journey.gd")
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const SAVA := "Dascălul Sava"
const SLOT := "user://proba-sava.json"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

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
	var val = game.valley
	val.set_physics_process(false)
	var data = game.story.data
	data.eve = Journey.Midsummer.STEPS.size()
	data.q = Journey.Tale.STEPS.size()
	data.choices = {"9":0,"17":0,"19":0}
	data.decisions = {"15":0,"10":0}
	for step in Journey.Tale.STEPS:
		if step.has("boss"): data.gold += 25
	check(game.story.start_bells(), "Clopotele pornesc.")
	for id in ["valley.wreath","valley.toader","valley.loom","valley.luca","valley.slate"]:
		check(game.story.resolve_bell(id,0), "Se rezolvă %s." % id)
	var landing: String = game.story.travel_bells("market")
	check(landing == "court.entry", "Intrare canonică în Târg.")
	if landing.is_empty():
		game.free()
		quit(1)
		return
	data.erase(Personal.STATE)
	check(game.story.save(Vector3.ZERO,SLOT), "Se scrie o salvare fără istoricul portretelor.")
	var old_file := FileAccess.get_file_as_string(SLOT)
	var old := Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data,"sava") == -1, "Salvarea veche redeschide ambele alegeri.")
	val.load_floor(game.story,landing)
	var actor = val.region.people[SAVA]
	check(actor.id == "court/"+SAVA and actor.authored_prop.get_parent() == actor.prop, "Se păstrează actorul de strană și tăblița în priză.")
	for joint in [actor.head,actor.torso,actor.hips]+actor.arms+actor.elbows:
		check(joint.has_node("CastHouseOverlay"), "Piesă montată pe "+str(joint.name))
	check(not val.region.people["Anica, brutăreasa"].head.has_node("CastHouseOverlay"), "Nu se suprascrie vecina.")
	for shape in ["Blink","Gaze","Jaw"]:
		check(actor.face_skin.find_blend_shape_by_name(shape) >= 0, "Canal al feței păstrat: "+shape)
	var page := {}
	for offset in [Vector3(0,0,1.8), Vector3(1.6,0,.8), Vector3(-1.6,0,.8), Vector3(0,0,-1.8)]:
		val.hero.position = actor.position+offset
		for offer in Personal.nearby(val,game.story):
			if offer.id == "sava": page = offer
		if not page.is_empty(): break
	check(not page.is_empty() and page.speaker == SAVA, "Oferta pornește de lângă actorul real.")
	if page.is_empty():
		game.free()
		quit(1)
		return
	game._walk()
	var original: Array = Stories.STORIES.sava
	check(Personal.speaker_id(SAVA) == "sava" and Personal.entry("sava") == original, "Intrarea și șirurile vocale canonice.")
	var voiced := 0
	for words in [original[2],original[3][1],original[4][1]]:
		voiced += int(game.voice.index.has(words.sha256_text()))
	print("Sava: replici existente în indexul de voce: %d/3." % voiced)
	var events: Dictionary = data.bells.events.duplicate(true)
	game._personal_scene(page)
	check(displays(game,original[2]) and actor.listening, "Se deschide portretul cu text și privire.")
	game._personal_key(KEY_ESCAPE)
	check(not actor.listening and Personal.answer(data,"sava") == -1 and FileAccess.get_file_as_string(SLOT) == old_file,
		"Esc eliberează actorul și nu rescrie salvarea.")
	for choice in [0,1]:
		data.erase(Personal.STATE)
		game._personal_scene(page)
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game,original[3+choice][1]), "Replica firească după alegere %d." % choice)
		game._personal_key(KEY_ENTER)
		var words := Personal.observation("sava",choice)
		check(not words.is_empty() and displays(game,words), "Ecoul mut al alegerii %d." % choice)
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"sava") == choice, "Alegerea %d rămâne după încărcare." % choice)
		check(disk.data.bells.events == events and not Personal.record(disk.data,"sava",1-choice),
			"Nu se schimbă evenimentele, nici alegerea veche.")
		game._close_personal()
		data[Personal.STATE] = disk.data.get(Personal.STATE,{})
		game._personal_scene(page)
		check(displays(game,original[3+choice][1]) and game.personal_actions.size()==1, "La revenire se vede răspunsul, nu două alegeri.")
		game._close_personal()
	if not OS.get_cmdline_user_args().is_empty():
		game._personal_scene(page,1)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]) == OK, "Captura din Târg a fost salvată.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Proba Sava: %d erori." % failures)
	quit(int(failures != 0))
