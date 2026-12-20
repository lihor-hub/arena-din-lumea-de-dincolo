extends SceneTree
## Se copiază în proiectul privat care a importat pachetul.

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const ValleyStories = preload("res://atelier/portraits/valley.gd")
const Beyond = preload("res://regions/beyond/people.gd")
const RegionSpace = preload("res://regions/region_space.gd")
const SLOT := "user://proba-fartatul.json"
const ID := "fartatul"
const SPEAKER := "Fârtatul"
const OVERLAY := "CastHouseOverlay"
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok: return
	errors += 1
	push_error(label)

func key(game, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func nearby(game) -> Dictionary:
	for page in Personal.nearby(game.valley,game.story):
		if page.id == ID: return page
	return {}

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var valley := game.valley
	var original: Array = ValleyStories.STORIES[ID]
	var edited: Array = Personal.entry(ID)
	check(edited[0] == SPEAKER and edited[1] != original[1] and edited.slice(2) == original.slice(2),
		"Titlul se schimbă cu numele, replicile și alegerile păstrate.")
	var pairs: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == SPEAKER: pairs.append(words))
	check(pairs == [original[2],original[3][1],original[4][1]],"Bank: aceleași trei perechi.")
	var missing := 0
	for words in pairs:
		if not game.voice.index.has(words.sha256_text()): missing += 1
	print("Banca existentă: %d din %d replici personale canonice fără clip." % [missing,pairs.size()])
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	game.story.data.forest = 6
	game.story.data.woodland = true
	game.story.data.answers = [0]
	var point: Vector3 = valley.ground.surface(Journey.SITES.roots)
	valley.hero.position = valley.ground.surface(point + Vector3(1.33,0,0))
	valley.set_task(game.story)
	var path := "CastHouseTraces/fartatul"
	check(not valley.ground.has_node(path) and nearby(game).is_empty(),"Stejar, înainte de starea 7.")
	game.story.data.forest = 7
	valley.set_task(game.story)
	var trace := valley.ground.get_node_or_null(path) as Node3D
	var page := nearby(game)
	check(trace != null and trace.position.is_equal_approx(point),"Poziția urmei corespunde ancorei.")
	check(not page.is_empty() and page.get("actor") == null,"Oferta de la stejar e fără actor.")
	valley.set_task(game.story)
	check(valley.ground.get_node_or_null(path) == trace,"Urma se păstrează la aceeași stare.")
	game.story.data.erase(Personal.STATE)
	check(game.story.save(valley.hero.position,SLOT),"Se scrie o salvare fără întâlniri personale.")
	var old := Game.Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data,ID) == -1,"Se încarcă salvarea veche.")
	var snapshot := FileAccess.get_file_as_string(SLOT)
	key(game,KEY_H)
	check(displays(game,original[2]),"H deschide întâlnirea la stejar.")
	key(game,KEY_ESCAPE)
	check(Personal.answer(game.story.data,ID) == -1 and FileAccess.get_file_as_string(SLOT) == snapshot,
		"Esc revine fără alegere și fără scriere.")
	var quest_record: Dictionary = game.story.data.bells.events.duplicate(true)
	for choice in [0,1]:
		game.story.data[Personal.STATE] = {ID: "stricat"}
		key(game,KEY_H)
		check(game.personal_actions.size() == 2,"Se poate alege dintr-o salvare cu răspuns stricat.")
		if game.personal_actions.size() != 2:
			key(game,KEY_ESCAPE)
			continue
		if choice == 0: key(game,KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[3+choice][1]), "Se afișează replica originală.")
		key(game,KEY_ENTER)
		var observation := Personal.observation(ID,choice)
		check(displays(game,observation),"Observația mută corespunzătoare apare la continuare.")
		check(game.ui.Title.get_multiline_string_size(observation,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Textul încape în subtitrare.")
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,ID) == choice,"Răspunsul se reîncarcă.")
		check(disk.data.bells.events == quest_record and disk.data.forest == 7,"Progresul canonic se păstrează.")
		check(not Personal.record(disk.data,ID,1-choice),"Alegerea e unică.")
		key(game,KEY_ESCAPE)
		game.story.data = disk.data
		key(game,KEY_H)
		key(game,KEY_ENTER)
		check(displays(game,observation),"Observația poate fi revăzută după încărcare.")
		key(game,KEY_ESCAPE)
	game.story.data.forest = 6
	valley.set_task(game.story)
	check(not is_instance_valid(trace) and nearby(game).is_empty(),"Urma părăsește scena sub pragul 7.")
	check(Personal.speaker_id(SPEAKER) == ID,"Vorbitorul și urma împart aceeași cheie.")
	var record := Journey.new().data
	var bells: Dictionary = record.bells
	bells.region = "glass"
	bells.floor = "ridge"
	bells.events = {"glass.brothers":0}
	var region := RegionSpace.new()
	root.add_child(region)
	region.build(record)
	var mountain: Node3D = region.people.get(SPEAKER)
	check_pose(mountain,"Munții de Sticlă")
	var brother: Node3D = region.people.get("Nefârtatul")
	check(brother != null and not brother.head.has_node(OVERLAY),"Nefârtatul își păstrează înfățișarea.")
	bells.events = {"glass.brothers":1}
	region.restore(record)
	check(not region.people.has(SPEAKER),"După alegerea venirii pleacă din Munți.")
	region.free()

	bells.region = "beyond"
	bells.floor = "village"
	bells.events = {"glass.brothers":0,"beyond.well":0}
	region = RegionSpace.new()
	root.add_child(region)
	region.build(record)
	check(not region.people.has(SPEAKER) and Beyond.page("beyond.fartatul",record).words.begins_with("Citești foaia"),
		"Ramura foii nu cheamă un trup.")
	bells.events["glass.brothers"] = 1
	region.restore(record)
	check_pose(region.people.get(SPEAKER),"Tărâmul Celălalt")
	bells.events["beyond.sluice"] = 0
	region.restore(record)
	var at_belfry := region.point("beyond.belfry") + Vector3(-1,0,-.6)
	var at: Node3D = region.people.get(SPEAKER)
	check(at != null and at.position.is_equal_approx(at_belfry) and at.head.has_node(OVERLAY),
		"Același cap se montează la clopotniță.")
	bells.events.merge({"valley.after":0,"beyond.bell":2})
	region.restore(record)
	check(not region.people.has(SPEAKER),"Fârtatul lipsește din sat după preluarea străjii.")
	region.free()
	for scene in [["glass","ridge","glass.brothers",0],["beyond","village","beyond.fartatul",1]]:
		game.story.data.bells.merge({"region":scene[0],"floor":scene[1],
			"events":{"glass.brothers":scene[3]}},true)
		valley.load_floor(game.story,scene[2])
		var actor: Node3D = valley.region.people.get(SPEAKER)
		check(actor != null, "Actor accesibil la " + scene[2])
		if actor == null: continue
		var offered := false
		for i in 12:
			var spot := actor.position + Vector3.FORWARD.rotated(Vector3.UP, i*TAU/12)*1.32
			if not valley.can_walk(spot): continue
			valley.hero.position = spot
			if nearby(game).get("actor") != actor: continue
			offered = true
			break
		check(offered, "Apropiere și vizibilitate în " + scene[0])
		if not offered: continue
		var camera: Transform3D = valley.lens.transform
		game._personal_scene(nearby(game))
		check(valley.conversation.actor == actor, "Dialogul încadrează actorul în " + scene[0])
		check(not valley.conversation._shot.is_empty(),"Camera găsește cadru în " + scene[0])
		check(displays(game,original[4][1]), "Actorul își amintește alegerea de la urmă.")
		key(game,KEY_ESCAPE)
		check(valley.conversation.actor == null and valley.lens.transform.is_equal_approx(camera),
			"Esc eliberează actorul și întoarce camera în " + scene[0])
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("verificare_fartatul: %d erori." % errors)
	quit(1 if errors else 0)

func check_pose(actor: Node3D, place: String) -> void:
	check(actor != null,place + " are actor.")
	if actor == null: return
	check(actor.head.has_node(OVERLAY) and actor.torso.has_node(OVERLAY),place + " montează cap și haină.")
	var face: MeshInstance3D = actor.face_skin
	var blink := face.find_blend_shape_by_name("Blink")
	var gaze := face.find_blend_shape_by_name("Gaze")
	var skin: Material = face.get_surface_override_material(0)
	check(blink >= 0 and gaze >= 0 and skin != null, place + " păstrează materialul și expresiile.")
	if blink < 0 or gaze < 0: return
	actor.eyelids.set_blend_shape_value(0, .8)
	actor.head.get_node("AtelierExpressions")._process(0.0)
	check(face.get_blend_shape_value(blink) > .7, place + " aplică clipitul.")
	actor.eyelids.set_blend_shape_value(0,0)
	actor.pupils[0].position.x = .002
	actor.pupils[1].position.x = .002
	actor.head.get_node("AtelierExpressions")._process(0.0)
	check(face.get_blend_shape_value(gaze) > .5, place + " aplică privirea.")
	actor.work_clock = 2.01
	actor._process(0.0)
	var palm := actor.prop as Node3D
	check(actor.tool == "plumb" and palm.get_child_count() > 0, place + " are unealta canonică.")
	check(actor.soles.all(func(sole: Marker3D): return absf(sole.global_position.y) < .07),
		place + " păstrează contactul tălpilor în gestul de lucru.")
