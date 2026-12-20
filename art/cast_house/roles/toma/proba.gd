extends SceneTree
## Proba lui Toma în Tărâm. Se copiază la rădăcina unei copii private asamblate cu pachetul.
## Opțional, după `--`, un dosar pentru cadre (numai cu afișaj).

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Canon = preload("res://regions/beyond/story/canon.gd")
const Scenes = preload("res://regions/beyond/story/scenes.gd")
const NAME := "Toma"
const KEY := "toma"
const TITLE := "Fâșie albă înnodată deasupra încheieturii"
const SLOT := "user://proba-toma.json"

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
	for i in 3:
		await RenderingServer.frame_post_draw
	var output := OS.get_cmdline_user_args()[0].path_join(file + ".png")
	check(root.get_texture().get_image().save_png(output) == OK, "Salvare cadru " + file)


func mounted(actor) -> bool:
	return actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay") \
		and actor.elbows[1].has_node("CastHouseOverlay") and not actor.elbows[0].has_node("CastHouseOverlay") \
		and not actor.hips.has_node("CastHouseOverlay")


func ours(node: Node) -> bool:
	# Plasele exportate poartă numele piesei lui Toma.
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Scufie") or mi.name.begins_with("Sort_mostenit") or mi.name.begins_with("Fasie_alba"):
			return true
	return false


func approach(actor) -> bool:
	for ring in [1.45, 1.75, 2.1]:
		for i in 24:
			var angle := i * TAU / 24.0
			var at: Vector3 = actor.position + Vector3(sin(angle), 0, cos(angle)) * ring
			if not game.valley.can_walk(at):
				continue
			game.valley.hero.position = at
			var offers := Personal.nearby(game.valley, game.story)
			if not offers.is_empty() and offers[0].actor == actor:
				game.valley.hero.walk(Vector3.ZERO, 0)
				return true
	return false


func stage(data: Dictionary, site: String):
	game.story.data = data.duplicate(true)
	var cast := Canon.cast(game.story.data)
	check(cast.get(NAME, ["", ""])[1] == site, "Punere în scenă canonică la " + site)
	game.valley.load_floor(game.story, site)
	var actor = game.valley.region.people.get(NAME)
	if not check(actor != null, "Toma este pe scenă la " + site):
		return null
	check(mounted(actor), "Scufia, șorțul și fâșia stau pe articulațiile lor la " + site)
	check(actor.face_skin.is_visible_in_tree() and actor.face_skin.find_blend_shape_by_name("Blink") >= 0
		and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0
		and actor.face_skin.find_blend_shape_by_name("Jaw") >= 0, "Chipul canonic și controalele feței.")
	for other in game.valley.region.people:
		if other != NAME:
			var body = game.valley.region.people[other]
			check(not ours(body), "Piesele lui Toma rămân numai pe Toma: " + other)
	return actor


func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var original: Array = Stories.STORIES[KEY]
	var row := Personal.entry(KEY)
	check(row[0] == NAME and row[1] == TITLE and row.slice(2) == original.slice(2),
		"Titlul nou; vorbitorul, replica și opțiunile canonice.")
	check(Personal.speaker_id(NAME) == KEY, "Cheia de salvare canonică.")
	check(Scenes.prompts("beyond.toma", Fixture.arrived()).has(1), "Scena beyond.toma își păstrează alegerile.")

	# Înainte de file: Toma stă la ușile străjii, lângă Șoimu.
	var data := Fixture.arrived()
	check(Fixture.prefix(data, "beyond.pages"), "Accesul canonic la ușile străjii.")
	var actor = stage(data, "beyond.pages")
	if actor:
		var offered := approach(actor)
		print("Toma: oferta la uși înainte de file = ", offered)
		game.valley.yaw = -.42
		game.valley._update_camera(1)
		await capture("usi")
		_motion(actor)

	# După file, pe oricare ramură: Toma lucrează la nicovala lui Iovan.
	for answer in [0, 1]:
		var after := Fixture.arrived()
		check(Fixture.prefix(after, "beyond.wall", {"beyond.pages": answer})
			and after.bells.events.get("beyond.pages") == answer, "Filele rezolvate canonic, ramura " + str(answer))
		actor = stage(after, "beyond.iovan")
		if not actor:
			continue
		var iovan = game.valley.region.people.get("Iovan")
		check(iovan != null and iovan.visible, "Iovan rămâne la piatra lui.")
		if not check(approach(actor), "Toma poate fi abordat direct la nicovală, ramura " + str(answer)):
			continue
		game._walk()
		game.valley.yaw = -.42
		game.valley._update_camera(1)
		if answer == 0:
			await capture("nicovala")
			await _choices(original, actor)
		else:
			# Ramura a doua: portretul se deschide și Esc nu scrie nimic.
			game.story.data[Personal.STATE] = {}
			press(KEY_H)
			check(game.mode == "personal" and game.valley.conversation.actor == actor, "Portret pe ramura 1.")
			press(KEY_ESCAPE)
			check(Personal.answer(game.story.data, KEY) == -1 and game.mode == "walk", "Esc pe ramura 1.")

	var legacy := Fixture.legacy()
	game.valley.region.restore(legacy)
	check(not game.valley.region.people.has(NAME) or mounted(game.valley.region.people[NAME]),
		"Salvarea veche nu schimbă distribuția.")
	game.free()
	DirAccess.remove_absolute(SLOT)
	print("Toma: %d verificări, %d erori, %d/3 înregistrări canonice încărcate." % [checks, errors, voice_clips])
	quit(1 if errors else 0)


func _motion(actor) -> void:
	# Un ciclu din driverul jocului, cu ascultare și vorbire. Nu scrie salvarea.
	var driver: Node = actor.head.get_node("AtelierExpressions")
	var blink: int = actor.face_skin.find_blend_shape_by_name("Blink")
	var gaze: int = actor.face_skin.find_blend_shape_by_name("Gaze")
	var saw_blink := false
	var saw_gaze := false
	var jaw_open := 0.0
	var sole_lift := 0.0
	var clear_eyes := true
	for node: MeshInstance3D in actor.head.get_node("CastHouseOverlay").find_children("*", "MeshInstance3D", true, false):
		for v in node.mesh.get_faces():
			var p: Vector3 = actor.head.to_local(node.to_global(v))
			if absf(p.x) < .085 and p.y > .010 and p.y < .175 and p.z > .080:
				clear_eyes = false
	var hand_free := true
	for node: MeshInstance3D in actor.elbows[1].get_node("CastHouseOverlay").find_children("*", "MeshInstance3D", true, false):
		for v in node.mesh.get_faces():
			# Încheietura e la Y -0,28 în spațiul antebrațului.
			if actor.elbows[1].to_local(node.to_global(v)).y < -.276:
				hand_free = false
	var cap: Node3D = actor.head.get_node("CastHouseOverlay")
	var cuff: Node3D = actor.elbows[1].get_node("CastHouseOverlay")
	var cap_rest: Transform3D = actor.head.global_transform.affine_inverse() * cap.global_transform
	var cuff_rest: Transform3D = actor.elbows[1].global_transform.affine_inverse() * cuff.global_transform
	var stays := true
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
			sole_lift = maxf(sole_lift, absf(sole.global_position.y - actor.global_position.y))
		if i % 60 == 0:
			stays = stays and (actor.head.global_transform.affine_inverse() * cap.global_transform).is_equal_approx(cap_rest) \
				and (actor.elbows[1].global_transform.affine_inverse() * cuff.global_transform).is_equal_approx(cuff_rest)
	actor.speak(false)
	actor.end_listening()
	actor.speech_open = -1.0
	check(clear_eyes, "Scufia lasă libere ochii, pleoapele și gura.")
	check(hand_free, "Fâșia se oprește deasupra încheieturii; mâna rămâne liberă.")
	check(stays, "Piesele urmează capul și antebrațul când se schimbă privirea și postura.")
	check(saw_blink and saw_gaze, "Clipitul și privirea răspund.")
	check(sole_lift < .010, "Tălpile rămân pe sol în postura de stat.")
	check(jaw_open > .10, "Gura se mișcă pe forma de vorbire originală.")


func _choices(original: Array, actor: Node3D) -> void:
	var events: Dictionary = game.story.data.bells.events.duplicate(true)
	game.story.data[Personal.STATE] = {}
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
		check(displays(original[3 + choice][1]), "Replica originală " + str(choice))
		verify_voice(original[3 + choice][1])
		press(KEY_ENTER)
		check(displays(Personal.observation(KEY, choice)), "Observația proprie " + str(choice))
		await capture("urmare-" + str(choice + 1))
		check(game.story.data.bells.events == events, "Conversația personală păstrează starea misiunii.")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, KEY) == choice, "Răspunsul revine din salvare.")
		check(not Personal.record(disk.data, KEY, 1 - choice), "Un răspuns nu se suprascrie.")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		press(KEY_H)
		check(displays(original[3 + choice][1]) and game.personal_actions.size() == 1,
			"Întoarcerea citește răspunsul ales.")
		press(KEY_ESCAPE)
