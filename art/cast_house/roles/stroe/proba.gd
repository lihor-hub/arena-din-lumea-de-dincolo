extends SceneTree
## Probă headless pentru pachetul stroe, cu un XDG_DATA_HOME propriu.

const Game = preload("res://campaign.gd")
const People = preload("res://regions/court/people.gd")
const Original = preload("res://atelier/portraits/regions.gd").STORIES.stroe
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const NAME := "Banul Stroe"
const KEY := "stroe"
const SLOT := "user://proba-personala-stroe.json"
const SOCKET := "CastHouseOverlay"

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, test: String) -> void:
	if not ok:
		push_error(test)
		failures += 1

func press(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		root.push_input(event,true)

func displays(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func approach(actor: Node3D) -> bool:
	var valley := game.valley
	for radius in [1.32,1.65,2.10]:
		for i in 12:
			var spot: Vector3 = actor.position+Vector3.BACK.rotated(Vector3.UP,i*TAU/12)*radius
			if not valley.can_walk(spot): continue
			valley.hero.position = spot
			valley._navigate(false)
			valley._update_camera(1.0)
			game._update_personal_prompt()
			for page in Personal.nearby(valley,game.story):
				if page.id == KEY: return true
	return false

func open_encounter() -> void:
	var pages := Personal.nearby(game.valley,game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == KEY: press(KEY_1+i)

func actor_at(site: String):
	var region = game.valley.region
	var actor = region.people[NAME]
	var row: Array = People.cast(game.story.data)[NAME]
	check(row[1] == site and actor.position.is_equal_approx(region.point(site) + row[2]), "Stația "+site)
	check(actor.get_meta("cast_house_layers")[0] == KEY, "Cheia unică a actorului")
	for socket in [actor.head,actor.torso,actor.arms[0],actor.arms[1],actor.elbows[0],actor.elbows[1]]:
		check(socket.has_node(SOCKET), "Strat montat pe articulație")
	for other_name in region.people:
		if other_name != NAME:
			check(not region.people[other_name].head.has_node(SOCKET), "Identitate: "+other_name)
	for morph in ["Blink","Gaze","Jaw","Brow"]:
		check(actor.face_skin.find_blend_shape_by_name(morph) >= 0, "Control facial: "+morph)
	check(actor.face_skin.get_surface_override_material(0) != null, "Materialul nuanțat canonic")
	check(actor.authored_prop.get_parent() == actor.prop and actor.prop.get_parent() == actor.grip_anchor,
		"Pecetea ținută în mâna animată")
	check(actor.soles.size() == 4, "Marcajele tălpilor")
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	actor.pupils[0].position.x = .0014
	actor.pupils[1].position.x = .0014
	actor.eyelids.set_blend_shape_value(0,0.)
	actor.opening.scale.x = .038
	driver._process(0.)
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Gaze")) > .4,
		"Privirea acționează geometria canonică")
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Round")) > .5,
		"Gura acționează geometria canonică")
	actor.eyelids.set_blend_shape_value(0,1.)
	driver._process(0.)
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Blink")) > .99,
		"Clipitul acționează geometria canonică")
	actor._process(0.)
	driver._process(0.)
	return actor

func _run() -> void:
	seed(251)
	DirAccess.remove_absolute(SLOT)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var data := game.story.data
	data.eve = Journey.Midsummer.STEPS.size()
	data.q = Journey.Tale.STEPS.size()
	data.vow = 0
	data.choices = {"9":0,"17":0,"19":0}
	data.decisions = {"15":0}
	for step in Journey.Tale.STEPS:
		if step.has("boss"): data.gold += 25
	data.bells.merge({"active":true,"tracking":true,"region":"court","floor":"market",
		"anchor":"court.entry","events":{"valley.wreath":0,"valley.toader":0,"valley.loom":0,
			"valley.luca":0,"valley.slate":0}},true)
	data.erase(Personal.STATE)
	check(Journey.valid(data.duplicate(true)), "Salvare veche validă din Târg")
	check(game.story.save(game.valley.hero.position,SLOT) and game.story.resume(SLOT),
		"Încărcarea salvării vechi fără întâlniri")
	data = game.story.data
	game.valley.load_floor(game.story,"court.entry")
	game._walk()
	print("Voce Stroe în index: %s"%[[game.voice.index.has(Original[2].sha256_text()),
		game.voice.index.has(Original[3][1].sha256_text()),game.voice.index.has(Original[4][1].sha256_text())]])
	var actor = actor_at("court.hall")
	check(approach(actor), "Ofertă personală prin apropiere și linie vizuală")
	check(Personal.speaker_id(NAME) == KEY, "Numele canonic caută cheia salvării")
	open_encounter()
	check(game.mode == "personal" and displays(Original[2]), "H: deschide portretul cu replica originală")
	check(displays(Personal.entry(KEY)[1]), "Titlul din pachet")
	check(game.personal_actions.size() == 2, "Două alegeri canonice")
	if game.personal_actions.size() != 2:
		quit(1)
		return
	press(KEY_ESCAPE)
	check(game.mode == "walk" and not data.has(Personal.STATE), "Esc nu scrie")

	for choice in [0,1]:
		data.erase(Personal.STATE)
		check(approach(actor), "Reapropiere")
		open_encounter()
		if choice == 0:
			press(KEY_1)
		else:
			click(game.personal_actions[choice])
		check(displays(Original[3+choice][1]), "Replica originală pentru alegerea %d" % choice)
		press(KEY_ENTER)
		var words := Personal.observation(KEY,choice)
		check(not words.is_empty() and displays(words), "Observația jucabilă %d" % choice)
		check(game.ui.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Observația încape în interfață")
		var resumed := Journey.new()
		check(resumed.resume(SLOT) and Personal.answer(resumed.data,KEY) == choice, "Alegere recitită de pe disc")
		check(not Personal.record(resumed.data,KEY,1-choice), "Răspunsul nu se rescrie")
		check(resumed.data.bells.events == data.bells.events, "Deciziile din Târg sunt identice")
		press(KEY_ESCAPE)
		game.story.data = resumed.data
		check(approach(actor), "Reapropiere după încărcare")
		open_encounter()
		press(KEY_ENTER)
		check(displays(words), "Alegerea e rememorată după încărcare")
		press(KEY_ESCAPE)
		game.story.data = data

	data.bells.events["court.pen"] = 0
	game.valley.region.restore(data)
	actor = actor_at("court.witness")
	check(approach(actor), "Ofertă la locul martorilor")
	open_encounter()
	press(KEY_ENTER)
	check(displays(Personal.observation(KEY,1)), "Martorul are aceeași amintire la mutare")
	press(KEY_ESCAPE)
	data.bells.events["court.verdict"] = 2
	game.valley.region.restore(data)
	actor_at("court.hall")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Stroe: %d erori." % failures)
	quit(1 if failures else 0)
