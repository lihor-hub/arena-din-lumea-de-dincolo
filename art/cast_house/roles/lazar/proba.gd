extends SceneTree
## Proba lui Lazăr în proiectul privat asamblat. Adaugă -- <director> pentru capturi.
## Tărâmul: Paznicul stăvilarului înainte de stăvilar, Lazăr după; lupta „sluice” cu rolul warden.

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const BeyondStory = preload("res://regions/beyond/story.gd")
const Beyond = preload("res://regions/beyond/encounters.gd")
const Fighter = preload("res://fighter.gd")
const BeyondFixture = preload("res://regions/beyond/story/tests/fixture.gd")
const SLOT := "user://proba-lazar.json"
const ALIAS := "Paznicul stăvilarului"
const NAME := "Lazăr"
const ID := "lazar"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	return ok

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var location := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = location
	move.global_position = location
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = location
		event.global_position = location
		event.pressed = down
		root.push_input(event, true)

func text_visible(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func approach(actor: Node3D) -> bool:
	for distance in [1.50, 1.15, 1.9, 2.4]:
		for i in 12:
			var spot: Vector3 = actor.position + Vector3.BACK.rotated(Vector3.UP, i * TAU / 12) * distance
			if not game.valley.can_walk(spot): continue
			game.valley.hero.position = spot
			game.valley._navigate(false)
			game._update_personal_prompt()
			for page in Personal.nearby(game.valley, game.story):
				if page.id == ID: return true
	return false

func open_page() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == ID:
				press(KEY_1 + i)
				break

func capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for frame in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, "Captură: " + filename)

func overlay(node: Node3D) -> bool:
	return node.has_node("CastHouseOverlay") and node.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY

## Tărâmul după frați; opțional, stăvilarul rezolvat prin disponibilitatea din catalog.
func beyond(sluice := -1) -> Dictionary:
	var journey := Journey.new()
	journey.data = BeyondFixture.arrived({"style": 0, "brothers": 1})
	if sluice < 0: return journey.data
	# Pragul, fântâna, masa, numele și promisiunea, în ordinea din catalog.
	for id in ["beyond.threshold", "beyond.well", "beyond.table", "beyond.name", "beyond.promise"]:
		var address: Array = Journey.Bells.site_address(Journey.Bells.event(id).at)
		journey.data.bells.floor = address[1]
		check(BeyondStory.ready(journey.data, id) and journey.resolve_bell(id, 0), "Pregătire: " + id)
	journey.data.bells.floor = Journey.Bells.site_address("beyond.sluice")[1]
	check(BeyondStory.ready(journey.data, "beyond.sluice") and journey.resolve_bell("beyond.sluice", sluice),
		"Stăvilarul deschis cu rezultatul %d." % sluice)
	return journey.data

func begin(data: Dictionary) -> bool:
	var saved := Journey.new()
	saved.data = data
	if not check(saved.save(Journey.START, SLOT) and game.story.resume(SLOT), "Deschiderea salvării."): return false
	game._begin()
	game.valley.set_physics_process(false)
	return true

func prove_voice(original: Array) -> void:
	var wanted := [original[2], original[3][1], original[4][1]]
	var found: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME and words in wanted: found.append(words))
	check(found.size() == 3, "Manifestul păstrează cele trei replici canonice ale lui Lazăr.")
	var available := 0
	for words: String in wanted:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, null, true)
		check(game.voice.stream != null and game.voice.stream.get_length() > 0, "Vocea canonică se încarcă.")
		available += 1
	game.voice.clear()
	print("Lazăr: %d/3 replici prezente în banca locală." % available)

func prove_body(actor) -> void:
	check(overlay(actor.head) and overlay(actor.torso) and overlay(actor.elbows[0]) and overlay(actor.elbows[1])
		and not actor.hips.has_node("CastHouseOverlay") and not actor.wrists[0].has_node("CastHouseOverlay"),
		"Legătura, pelerina și cele două manșete; mâinile și șoldul libere.")
	var mesh: MeshInstance3D = actor.face_skin
	check(mesh != null and mesh.is_visible_in_tree(), "Chipul canonic al lui Lazăr rămâne la vedere.")
	for label in ["Jaw", "Blink", "Gaze"]:
		check(mesh != null and mesh.find_blend_shape_by_name(label) >= 0, "Control facial: " + label)
	for t in [.2, .9, 1.7]:
		actor.clock = t
		actor._process(.016)
	check(overlay(actor.elbows[0]) and actor.elbows[0].get_node("CastHouseOverlay").global_transform.is_equal_approx(
		actor.elbows[0].global_transform) and overlay(actor.head), "Piesele urmăresc articulațiile în gest și privire.")

func encounter(actor: Node3D, answer: int, tag: String, original: Array, entry: Array) -> void:
	if not check(approach(actor), tag + ": apropiere cu vizibilitate."): return
	await capture(tag + "-joc.png")
	var before := game.story.data.duplicate(true)
	open_page()
	check(game.mode == "personal" and text_visible(original[2]) and text_visible(entry[1]) and
		game.valley.conversation.actor == actor, tag + ": H deschide portretul actorului.")
	await capture(tag + "-portret.png")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == before, tag + ": Esc revine fără scriere.")
	open_page()
	if answer == 0:
		press(KEY_1)
	else:
		await process_frame
		click(game.personal_actions[1])
	check(text_visible(original[3 + answer][1]), tag + ": replica originală a ramurii.")
	press(KEY_ENTER)
	var observation := Personal.observation(ID, answer)
	check(not observation.is_empty() and text_visible(observation) and
		game.ui.Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
		tag + ": observația se vede și încape.")
	await capture(tag + "-alegere-%d.png" % answer)
	check(not Personal.record(game.story.data, ID, 1 - answer), tag + ": alegerea se scrie o dată.")
	var saved := Journey.new()
	check(saved.resume(SLOT) and Personal.answer(saved.data, ID) == answer, tag + ": alegerea revine din JSON.")
	for key in [Personal.STATE, "x", "z"]:
		before.erase(key)
		saved.data.erase(key)
	check(before == saved.data, tag + ": întâlnirea nu mută pricinile.")
	press(KEY_ESCAPE)

func prove_state(sluice: int, answer: int, original: Array, entry: Array) -> void:
	if not begin(beyond(sluice)): return
	var people: Dictionary = game.valley.region.people
	var speaker := ALIAS if sluice < 0 else NAME
	var other := NAME if sluice < 0 else ALIAS
	var actor = people.get(speaker)
	if not check(actor != null and not people.has(other), "%s la stăvilar (%d), fără dublură." % [speaker, sluice]): return
	check(Personal.speaker_id(speaker) == ID, "Aliasul %s folosește cheia lazar." % speaker)
	prove_body(actor)
	for name in people:
		if name == speaker: continue
		check(not people[name].head.has_node("CastHouseOverlay") or Personal.speaker_id(name) != ID,
			"Geometria rămâne pe cheia lui Lazăr: " + name)
	game.valley.yaw = -.64
	game.valley._update_camera(1)
	await encounter(actor, answer, "stavilar-%d" % (sluice + 1), original, entry)

## Răspunsul dat Paznicului rămâne pe cheie și după ce numele lui revine.
func prove_alias_save() -> void:
	var data := beyond(0)
	data[Personal.STATE] = {ID: 1}
	if not begin(data): return
	var actor = game.valley.region.people.get(NAME)
	check(actor != null and Personal.answer(game.story.data, ID) == 1 and not Personal.record(game.story.data, ID, 0),
		"Alegerea făcută sub alias nu se poate rescrie sub nume.")

func hurt_points(rig: Fighter) -> Array[Vector3]:
	rig.pose(0.0)
	var marked: Array[Vector3] = []
	for point in rig.hurt: marked.append(rig.to_local(point))
	return marked

func prove_bout() -> void:
	var data := beyond(-1)
	var bout := Beyond.make_bout("", data, "sluice")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	var foe = bout.foes[0]
	var rig: Fighter = foe.rig
	check(foe.role == "warden" and overlay(rig.head) and overlay(rig.chest) and overlay(rig.arms[1])
		and not rig.arms[4].has_node("CastHouseOverlay"), "Căciula, pelerina și manșeta pe Paznicul de la stăvilar.")
	var marked := hurt_points(rig)
	var hp := rig.max_hp
	for layer in rig.find_children("CastHouseOverlay", "Node3D", true, false): layer.free()
	rig.set_meta(&"cast_house_layers", null)
	check(marked == hurt_points(rig) and hp == 72, "Volumul de lovire și viața (72) rămân canonice fără straturi.")
	bout.free()
	bout = Beyond.make_bout("", data, "sluice")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	await capture("lupta.png")
	bout.free()
	for key in ["pages", "bell"]:
		var other := Beyond.make_bout("", data, key)
		if other == null: continue
		root.add_child(other)
		other.set_physics_process(false)
		other.begin()
		var clean := true
		for unit in other.foes:
			if unit.rig.head.has_node("CastHouseOverlay") and unit.role != "old": clean = false
		check(clean, "Ceilalți adversari (%s) nu primesc piesele lui Lazăr." % key)
		other.free()

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	var original: Array = Stories.STORIES[ID]
	var entry := Personal.entry(ID)
	check(entry[0] == NAME and entry[1] == "Un nasture de corn între nasturii de cositor" and entry.slice(2) == original.slice(2)
		and Personal.speaker_id(ALIAS) == ID, "Titlul nou; vorbitorul, replicile și alegerile canonice.")
	prove_voice(original)
	await prove_state(-1, 0, original, entry)
	await prove_state(0, 1, original, entry)
	await prove_state(1, 0, original, entry)
	prove_alias_save()
	await prove_bout()
	DirAccess.remove_absolute(SLOT)
	game.queue_free()
	await process_frame
	print("Lazăr: %d erori." % failures)
	quit(1 if failures else 0)
