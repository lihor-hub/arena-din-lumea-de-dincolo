extends SceneTree
## Dintr-o copie asamblată, cu XDG izolat: --headless --script res://proba_ilinca.gd
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Region = preload("res://regions/region_space.gd")
const ValleyStories = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://cast-house-ilinca.json"

var game := Game.new()
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func displays(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func opening() -> void:
	var pages := Personal.nearby(game.valley,game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == "ilinca":
				press(KEY_1 + i)
				return

func actor_mounts(actor: Node3D, form: String) -> void:
	check(actor.id == "ilinca", form + ": identitatea actorului")
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		form + ": straturi montate din fluxul scenei")
	check(actor.face_skin.visible and actor.face_skin.find_blend_shape_by_name("Blink") >= 0
		and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0 and actor.prop.get_child_count() > 0,
		form + ": fața animată și obiectul de meserie sunt încă prezente")

func motion(actor: Node3D, form: String) -> void:
	var driver: Node = actor.head.get_node("AtelierExpressions")
	var braid: Node3D = actor.head.get_node("CastHouseOverlay")
	var pocket: Node3D = actor.torso.get_node("CastHouseOverlay")
	var rest := braid.global_transform
	var blink := 0.0
	var gaze := 0.0
	var jaw := 0.0
	for i in 200:
		if i == 150: actor.speak(true)
		actor._process(.04)
		driver._process(.04)
		blink = maxf(blink, actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Blink")))
		gaze = maxf(gaze, absf(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Gaze"))))
		jaw = maxf(jaw, actor.face_skin.get_blend_shape_value(0))
	actor.speak(false)
	check(blink > .9 and gaze > .15 and jaw > .15, form + ": clipit, privire și vorbire animate cu stratul montat")
	check(not braid.global_transform.is_equal_approx(rest) and braid.transform == Transform3D.IDENTITY
		and pocket.global_transform.is_equal_approx(actor.torso.global_transform), form + ": straturile urmează articulațiile")

func floor_state(site: String, events: Dictionary, present: bool) -> void:
	var address := Region.Catalog.site_address(site)
	var region: String = address[0]
	var data := Game.Journey.new().data
	data.bells.merge({"region":region,"floor":address[1],"events":events},true)
	var world := Region.new()
	root.add_child(world)
	world.build(data)
	var actor: Node3D = world.people.get("Ilinca")
	check((actor != null) == present, "%s: apariția canonică la %s" % [region,str(events)])
	if actor:
		actor_mounts(actor,region)
		if region == "copper": motion(actor,region)
	for speaker in world.people:
		if speaker != "Ilinca":
			var overlay: Node = world.people[speaker].head.get_node_or_null("CastHouseOverlay")
			check(not overlay or not overlay.scene_file_path.get_file().begins_with("ilinca_"), "Stratul Ilincăi nu se montează pe " + speaker)
	world.free()

func run() -> void:
	var original: Array = ValleyStories.STORIES.ilinca
	check(Personal.outdoor_id("ilinca", "Ilinca") == "ilinca" and Personal.speaker_id("Ilinca") == "ilinca", "O singură cheie")
	check(Personal.entry("ilinca") == original, "Intrarea și cele două ramuri păstrează textul canonic")
	var voiced := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == "Ilinca": voiced.append(words))
	for choice in [0,1]:
		check(voiced.has(original[3+choice][1]) and not voiced.has(Personal.observation("ilinca", choice)),
			"Replica rămâne în registrul vocal, observația nu")
	check(Personal.answer({Personal.STATE:[]},"ilinca") == -1, "Câmp opțional invalid")
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var actor: Node3D = valley.villagers.ilinca
	actor_mounts(actor,"vale")
	motion(actor,"vale")
	var found := false
	for offset in [Vector3(0,0,1.3),Vector3(-1.3,0,0),Vector3(0,0,-1.3),Vector3(1.3,0,0)]:
		valley.hero.position = valley.ground.surface(actor.position+offset)
		valley._navigate(false)
		game._update_personal_prompt()
		for page in Personal.nearby(valley, game.story):
			if page.id == "ilinca" and page.actor == actor: found = true
		if found: break
	check(found, "Oferta Ilincăi este disponibilă în apropiere")
	var initial := game.story.data.duplicate(true)
	opening()
	check(game.mode == "personal" and displays(original[2]), "H deschide portretul Ilincăi")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == initial, "Esc nu schimbă salvarea")
	for choice in [0,1]:
		game.story.data = initial.duplicate(true)
		opening()
		if choice == 0: press(KEY_1)
		elif game.personal_actions.size() == 2: game.personal_actions[1].pressed.emit()
		check(displays(original[3+choice][1]), "Răspunsul original se afișează primul")
		press(KEY_ENTER)
		var observation := Personal.observation("ilinca",choice)
		check(not observation.is_empty() and displays(observation), "Urmează observația ramurii")
		check(game.ui.Title.get_multiline_string_size(observation,HORIZONTAL_ALIGNMENT_LEFT,911,22).y <= 114,
			"Observația încape în panou")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"ilinca") == choice, "Decizia se păstrează în fișier")
		check(not Personal.record(disk.data,"ilinca",1-choice), "Altă alegere nu suprascrie rezultatul")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		opening()
		check(displays(original[3+choice][1]), "Revenirea din salvare arată răspunsul ales")
		press(KEY_ENTER)
		check(displays(observation), "Revenirea din salvare arată observația aleasă")
		press(KEY_ESCAPE)
	game.free()
	DirAccess.remove_absolute(SLOT)
	floor_state("court.watch",{},true)
	floor_state("copper.names",{},false)
	floor_state("copper.names",{"court.watch":0},true)
	floor_state("copper.names",{"court.watch":1},true)
	floor_state("glass.ledger",{"court.watch":1},true)
	floor_state("glass.infirmary",{"court.watch":1,"glass.ruxandra":0},true)
	floor_state("glass.ledger",{"court.watch":1,"glass.ruxandra":0,"glass.brothers":1},false)
	floor_state("beyond.table",{"court.watch":1,"glass.brothers":1,"beyond.table":0},true)
	floor_state("beyond.table",{"court.watch":1,"glass.brothers":1,"beyond.well":0},false)
	print("Ilinca: %d erori." % errors)
	quit(1 if errors else 0)
