extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const RegionStories = preload("res://atelier/portraits/regions.gd")
const ID := "vochita"
const SPEAKER := "Vochița"
const SLOT := "user://proba-casei-vochita.json"

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	return ok

func shows(text: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == text: return true
	return false

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func open() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	press(KEY_H)
	if pages.size() < 2: return
	for i in pages.size():
		if pages[i].id == ID:
			press(KEY_1 + i)
			return

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	# Date de sfârșit de vale și ruta deschisă către Târg, valabile și după serializare.
	var journey := Game.Journey
	var data: Dictionary = game.story.data
	data.merge({"eve": journey.Midsummer.STEPS.size(), "q": journey.Tale.STEPS.size(),
		"choices": {"9": 0, "17": 0, "19": 0}}, true)
	for step in journey.Tale.STEPS:
		if step.has("boss"): data.gold += 25
	data.bells.merge({"region": "court", "floor": "market", "anchor": "court.entry", "active": true,
		"tracking": true, "events": {"valley.wreath":0, "valley.toader":0, "valley.loom":0,
		"valley.luca":0, "valley.slate":0}}, true)
	if not check(journey.valid(JSON.parse_string(JSON.stringify(data))), "Datele de pornire trebuie să fie o salvare validă."):
		quit(1)
		return
	valley.load_floor(game.story, "court.beds")
	game._walk()
	var actor = valley.region.people[SPEAKER]
	var iana = valley.region.people["Iana, de la bolniță"]
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"), "Straturile trebuie montate la paturile bolniței.")
	check(not iana.head.has_node("CastHouseOverlay") and not iana.torso.has_node("CastHouseOverlay"), "Vochița și Iana rămân identități distincte.")
	check(actor.face_skin.find_blend_shape_by_name("Blink") >= 0 and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0
		and actor.eyelids.find_blend_shape_by_name("Blink") >= 0, "Clipitul și privirea își păstrează controalele.")
	check(actor.authored_prop.scene_file_path.ends_with("dressings.glb") and actor.authored_prop.get_parent() == actor.prop
		and actor.grip_anchor.get_parent() == actor.wrists[1], "Recuzita și priza canonică rămân pe loc.")
	var original: Array = RegionStories.STORIES[ID]
	var row := Personal.entry(ID)
	check(row[0] == SPEAKER and row[1] == "Floarea de lângă firul desfăcut" and row.slice(2) == original.slice(2), "Identitatea, opțiunile și cuvintele rostite rămân canonice.")
	var voiced := []
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == SPEAKER: voiced.append(words))
	check(voiced == [original[2], original[3][1], original[4][1]], "Observațiile mute nu intră în colectarea vocilor.")
	var reached := false
	for r in [1.73, 1.33, .82]:
		for i in 12:
			var p: Vector3 = actor.position + Vector3.BACK.rotated(Vector3.UP, i * TAU / 12) * r
			if not valley.can_walk(p): continue
			valley.hero.position = p
			valley._navigate(false)
			game._update_personal_prompt()
			for page in Personal.nearby(valley, game.story):
				if page.id == ID and page.actor == actor:
					reached = true
					break
			if reached: break
		if reached: break
	if not check(reached, "Întâlnirea este accesibilă în scena bolniței."):
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var render := not args.is_empty() and DisplayServer.get_name() != "headless"
	if render:
		var boom: Vector3 = valley.hero.position - actor.position
		valley.yaw = atan2(boom.x, boom.z) + .28
		valley.zoom = 3.2
		valley._update_camera(1)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0].path_join("explorare.png")) == OK, "Cadru de explorare salvat.")
	game.story.data.erase(Personal.STATE)
	open()
	check(game.mode == "personal" and shows(row[1]) and shows(original[2]), "Tasta H pornește întâlnirea personală la actorul corect.")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and not game.story.data.has(Personal.STATE), "Esc nu înregistrează o alegere în salvarea veche.")
	var court_events: Dictionary = game.story.data.bells.events.duplicate(true)
	for choice in [0, 1]:
		game.story.data[Personal.STATE] = "date vechi" if choice == 0 else {}
		open()
		check(shows(original[2]), "Jucătorul poate alege la o intrare absentă sau invalidă.")
		press(KEY_1 + choice)
		check(shows(original[3+choice][1]), "Replica de urmare este cea originală.")
		press(KEY_ENTER)
		var remembered := Personal.observation(ID, choice)
		check(not remembered.is_empty() and shows(remembered), "Fiecare alegere afișează observația ei.")
		if render:
			valley._update_camera(1)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var out := args[0].path_join("alegerea-%d.png" % choice)
			check(root.get_texture().get_image().save_png(out) == OK, "Cadru din joc salvat.")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, ID) == choice, "Decizia personală persistă după încărcare.")
		check(disk.data.bells.events == court_events, "Întâlnirea personală nu scrie sau schimbă evenimentul court.vochita.")
		check(not Personal.record(disk.data, ID, 1-choice), "O decizie memorată nu poate fi suprascrisă.")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		open()
		check(shows(original[3+choice][1]), "La redeschidere se arată urmarea aleasă.")
		press(KEY_ENTER)
		check(shows(remembered), "După încărcare revine și observația memorată.")
		press(KEY_ESCAPE)
		check(game.mode == "walk", "Esc întoarce jucătorul în explorare.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("proba_joc_vochita: %d erori" % failures)
	quit(1 if failures else 0)
