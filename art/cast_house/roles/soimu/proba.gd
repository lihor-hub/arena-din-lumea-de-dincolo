extends SceneTree
## Se copiază la rădăcina proiectului privat cu rolul asamblat.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Canon = preload("res://regions/beyond/story/canon.gd")
const NAME := "Șoimu"
const KEY := "soimu"
const SLOT := "user://proba-soimu.json"

var game := Game.new()
var errors := 0
var checks := 0
var voice_clips := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)
	return ok


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words:
			return true
	return false


func verify_voice(words: String) -> void:
	if not game.voice.index.has(words.sha256_text()):
		return
	if check(game.voice.stream != null, "Înregistrarea existentă se încarcă."):
		voice_clips += 1


func capture(file: String) -> void:
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var output := OS.get_cmdline_user_args()[0].path_join(file + ".png")
	check(root.get_texture().get_image().save_png(output) == OK, "Salvare cadru " + file)


func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var original: Array = Stories.STORIES[KEY]
	var row := Personal.entry(KEY)
	check(row[0] == NAME and row[1] != original[1] and row.slice(2) == original.slice(2),
		"Numele, cuvintele rostite și opțiunile sunt cele canonice.")
	check(Personal.speaker_id(NAME) == KEY, "Cheia de salvare canonică.")

	var data := Fixture.arrived()
	check(Fixture.prefix(data, "beyond.pages"), "Accesul canonic la ușile străjii.")
	for stage in ["beyond.pages", "beyond.belfry", "beyond.parley"]:
		game.story.data = data.duplicate(true)
		var cast := Canon.cast(game.story.data)
		check(cast.get(NAME, ["", ""])[1] == stage, "Punere în scenă " + stage)
		game.valley.load_floor(game.story, stage)
		var actor = game.valley.region.people.get(NAME)
		if not check(actor != null, "Actor disponibil la " + stage):
			break
		for joint in [actor.head, actor.torso, actor.elbows[1]]:
			check(joint.has_node("CastHouseOverlay"), "Piesă montată pe articulație la " + stage)
		var elder = game.valley.region.people.get("Zmeul cel Bătrân")
		if elder:
			check(not elder.head.has_node("CastHouseOverlay"), "Bunicul păstrează altă siluetă.")
		check(actor.face_skin.find_blend_shape_by_name("Blink") >= 0
			and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0,
			"Controalele feței sunt disponibile.")
		# Caută un punct apropiat obișnuit, cu linie de vedere, fără al doilea vorbitor în rază.
		var found := false
		for i in 16:
			var angle := i * TAU / 16.0
			var at: Vector3 = actor.position + Vector3(sin(angle), 0, cos(angle)) * 1.65
			if not game.valley.can_walk(at):
				continue
			game.valley.hero.position = at
			var offers := Personal.nearby(game.valley, game.story)
			if offers.size() == 1 and offers[0].actor == actor:
				found = true
				break
		if not check(found, "Șoimu poate fi abordat direct la " + stage):
			break
		game.valley.hero.walk(Vector3.ZERO, 0)
		game._walk()
		if stage == "beyond.pages":
			await capture("straja")
			await _choices(original, actor)
			_motion(actor)
			# De la uși se merge la clopotniță după oricare rezultat al filelor.
			data.bells.events["beyond.pages"] = 1
		elif stage == "beyond.belfry":
			press(KEY_H)
			check(game.mode == "personal" and game.valley.conversation.actor == actor, "Portret la clopotniță.")
			press(KEY_ESCAPE)
			check(Fixture.prefix(data, "beyond.bell"), "Accesul canonic la clopot.")
			data.bells.events["beyond.bell"] = 1
		else:
			press(KEY_H)
			check(game.mode == "personal" and game.valley.conversation.actor == actor, "Portret la masă.")
			press(KEY_ESCAPE)
		check(game.mode == "walk", "Revenirea la mers la " + stage)

	var legacy := Fixture.legacy()
	game.valley.region.restore(legacy)
	check(not game.valley.region.people.has(NAME), "Salvarea veche nu introduce actori noi.")
	game.free()
	DirAccess.remove_absolute(SLOT)
	print("Șoimu: %d verificări, %d erori, %d/3 înregistrări canonice încărcate." % [checks, errors, voice_clips])
	quit(1 if errors else 0)


func _motion(actor) -> void:
	# Culege valorile din driverul folosit în joc pe un ciclu complet de strajă
	# și apoi în conversație. Proba nu scrie în fișierul de salvare.
	var driver: Node = actor.head.get_node("AtelierExpressions")
	var blink: int = actor.face_skin.find_blend_shape_by_name("Blink")
	var gaze: int = actor.face_skin.find_blend_shape_by_name("Gaze")
	var saw_blink := false
	var saw_gaze := false
	var jaw_open := 0.0
	var sole_lift := 0.0
	var grip: Transform3D = actor.prop.transform
	var clear_eye_line := true
	for node: MeshInstance3D in actor.head.get_node("CastHouseOverlay").find_children("*", "MeshInstance3D", true, false):
		for v in node.mesh.get_faces():
			var point: Vector3 = actor.head.to_local(node.to_global(v))
			if absf(point.x) < .080 and point.y > .012 and point.y < .165 and point.z > .085:
				clear_eye_line = false
	for i in 1320:
		if i == 1020:
			actor.listen_to(actor.eye_position() + Vector3(.3, -.08, 1.65))
			actor.speak(true)
		if i >= 1020:
			actor.speech_open = maxf(0.0, .60 * sin(i * .17))
		actor._process(1.0 / 60.0)
		driver._process(1.0 / 60.0)
		saw_blink = saw_blink or actor.face_skin.get_blend_shape_value(blink) > .65
		saw_gaze = saw_gaze or absf(actor.face_skin.get_blend_shape_value(gaze)) > .10
		jaw_open = maxf(jaw_open, actor.face_skin.get_blend_shape_value(0))
		for sole in actor.soles:
			sole_lift = maxf(sole_lift, absf(sole.global_position.y-actor.global_position.y))
	actor.speak(false)
	actor.end_listening()
	actor.speech_open = -1.0
	check(clear_eye_line and saw_blink and saw_gaze, "Piesele lasă libere ochii în probă; privirea și clipitul răspund.")
	check(actor.prop.transform == grip and sole_lift < .010, "Priza și contactul tălpilor rezistă probei de postură.")
	check(jaw_open > .10, "Gura se mișcă pe forma de vorbire originală.")


func _choices(original: Array, actor: Node3D) -> void:
	var events: Dictionary = game.story.data.bells.events.duplicate(true)
	check(Personal.answer(game.story.data, KEY) == -1, "Salvare fără întâlniri personale.")
	press(KEY_H)
	check(game.mode == "personal" and game.valley.conversation.actor == actor
		and displays(original[2]), "Portretul și replica originală la H.")
	verify_voice(original[2])
	press(KEY_ESCAPE)
	check(game.valley.conversation.actor == null and Personal.answer(game.story.data, KEY) == -1,
		"Esc eliberează camera fără să scrie răspunsul.")
	for choice in [0, 1]:
		game.story.data[Personal.STATE] = "intrare veche invalidă" if choice == 1 else {}
		press(KEY_H)
		if not check(game.personal_actions.size() == 2, "Sunt oferite ambele răspunsuri."):
			return
		if choice == 0:
			await capture("portret")
			press(KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		check(displays(original[3 + choice][1]), "Este afișată replica originală " + str(choice))
		verify_voice(original[3 + choice][1])
		press(KEY_ENTER)
		check(displays(Personal.observation(KEY, choice)), "Observația proprie " + str(choice))
		await capture("urmare-" + str(choice + 1))
		check(game.story.data.bells.events == events, "Conversația personală păstrează starea misiunii.")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, KEY) == choice,
			"Răspunsul este citit înapoi din salvare.")
		check(not Personal.record(disk.data, KEY, 1 - choice), "Un răspuns nu se suprascrie.")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		press(KEY_H)
		check(displays(original[3 + choice][1]) and game.personal_actions.size() == 1,
			"Întoarcerea citește răspunsul ales, cu observația disponibilă.")
		press(KEY_ESCAPE)
