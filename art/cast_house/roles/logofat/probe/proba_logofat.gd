extends SceneTree
## Se copiază în tests/ în copia de atelier cu pachetul logofat asamblat.
const Game = preload("res://campaign.gd")
const Original = preload("res://atelier/portraits/valley.gd")
const Personal = Game.PersonalEncounters
const Speaker := "Logofătul conacului"
const Slot := "user://proba-logofat.json"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		root.push_input(event, true)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func _nearby() -> Array[Dictionary]:
	return Personal.nearby(game.valley, game.story).filter(func(page): return page.id == "logofat")

func _run() -> void:
	game.slot = Slot
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	check(_nearby().is_empty(), "Oferta rămâne în conac.")
	valley.enter("manor")
	game._room()
	var actor: Node3D = valley.residents[Speaker]
	check(actor.id == "steward" and actor.head.has_node("CastHouseOverlay")
		and actor.torso.has_node("CastHouseOverlay"), "Piesele trebuie montate pe actorul corect din conac.")
	var radu: Node3D = valley.residents["Boierul Radu"]
	check(not radu.head.has_node("CastHouseOverlay") and not radu.torso.has_node("CastHouseOverlay"),
		"Pachetul Logofătului nu trebuie să se monteze pe boier.")
	check(Personal.speaker_id(Speaker) == "logofat", "Cheia canonică se păstrează.")
	check(_nearby().is_empty(), "Oferta nu apare de la pragul îndepărtat.")
	valley.hero.position = actor.position + Vector3(.02,0,1.10)
	valley._navigate(false)
	game._update_personal_prompt()
	var pages: Array[Dictionary] = Personal.nearby(valley, game.story)
	check(pages.size() == 1 and pages[0].actor == actor and pages[0].id == "logofat",
		"Oferta se poate deschide la capătul mesei.")
	var original: Array = Original.STORIES.logofat
	var entry := Personal.entry("logofat")
	check(entry[0] == original[0] and entry.slice(2) == original.slice(2),
		"Numele, dialogul și indicii alegerilor rămân canonici.")
	check(entry[1] == "Nasturele-talger, ros pe o margine", "Titlul leagă nasturele de portret.")

	var before_camera := valley.lens.global_transform
	press(KEY_H)
	check(game.mode == "personal" and valley.conversation.actor == actor, "H deschide portretul.")
	check(displays(original[2]), "Replica de intrare este afișată.")
	check(game.voice.stream != null and game.voice.actor == actor, "Replica originală a încărcat vocea băncii.")
	check(actor.face_skin.find_blend_shape_by_name("Blink") >= 0
		and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0
		and actor.face_skin.find_blend_shape_by_name("Round") >= 0, "Rămân canalele dinamice ale feței.")
	var expresii: Node3D = actor.head.get_node("AtelierExpressions")
	actor.eyelids.set_blend_shape_value(0, .66)
	expresii._process(0.0)
	check(is_equal_approx(actor.face_skin.get_blend_shape_value(
		actor.face_skin.find_blend_shape_by_name("Blink")), .66), "Clipitul ajunge la pielea animată.")
	actor.eyelids.set_blend_shape_value(0, 0)
	for pupil in actor.pupils:
		pupil.position.x = .0014
	expresii._process(0.0)
	check(is_equal_approx(actor.face_skin.get_blend_shape_value(
		actor.face_skin.find_blend_shape_by_name("Gaze")), .5), "Privirea ajunge la pielea animată.")
	var talger: Node3D = actor.torso.get_node("CastHouseOverlay")
	var căciulă: Node3D = actor.head.get_node("CastHouseOverlay")
	var priză: Transform3D = actor.prop.transform
	var repaus: Transform3D = căciulă.global_transform
	actor.speak(true)
	actor.speech_open = .72
	actor._process(.075)
	expresii._process(0.0)
	check(actor.beard_jaw.get_blend_shape_value(0) > .5 and actor.opening.scale.y > .012,
		"Gura și barba articulată răspund în timpul vorbirii.")
	check(not căciulă.global_transform.is_equal_approx(repaus)
		and căciulă.transform.is_equal_approx(Transform3D.IDENTITY)
		and talger.transform.is_equal_approx(Transform3D.IDENTITY)
		and actor.prop.get_parent() == actor.wrists[1], "Piesele urmează articulațiile fără a muta actele.")
	actor.speak(false)
	actor.prop.transform = priză
	press(KEY_ESCAPE)
	check(game.mode == "room" and valley.lens.global_transform.is_equal_approx(before_camera),
		"Esc readuce camera și panoul de inspectare.")
	var fresh := Game.Journey.new()
	check(fresh.resume(Slot) and Personal.answer(fresh.data, "logofat") == -1,
		"Esc nu scrie o alegere în salvarea veche.")

	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		if choice == 1: game.story.data[Personal.STATE] = "socoteli vechi"
		var quest: Dictionary = game.story.data.secrets.duplicate(true)
		press(KEY_H)
		check(game.personal_actions.size() == 2, "Sunt disponibile ambele căi ale întâlnirii.")
		if game.personal_actions.size() == 2:
			if choice == 0:
				press(KEY_1)
			else:
				click(game.personal_actions[1])
		check(displays(original[3+choice][1]), "Se afișează întâi răspunsul rostit.")
		check(game.voice.stream != null and game.voice.actor == actor, "Vocea răspunsului a fost încărcată.")
		press(KEY_ENTER)
		check(displays(Personal.observation("logofat", choice)) and game.voice.stream == null,
			"Nota ramurii se afișează ca observație mută.")
		check(game.story.data.secrets == quest, "Proba personală nu schimbă Răbojul rindeluit.")
		var disk := Game.Journey.new()
		check(disk.resume(Slot) and Personal.answer(disk.data, "logofat") == choice,
			"Alegerea scrisă sub cheia canonică se reîncarcă.")
		press(KEY_ESCAPE)
		game.story = disk
		press(KEY_H)
		check(displays(original[3+choice][1]), "Răspunsul ales revine din salvare.")
		press(KEY_ENTER)
		check(displays(Personal.observation("logofat", choice)), "Observația aleasă revine din salvare.")
		check(not Personal.record(game.story.data, "logofat", 1-choice), "Răspunsul nu se poate suprascrie.")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(Slot)
	game.free()
	print("proba_logofat: %d erori" % failures)
	quit(1 if failures else 0)
