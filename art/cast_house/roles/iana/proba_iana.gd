extends SceneTree
## Copiază acest fișier în rădăcina proiectului privat asamblat.
## Rulează Godot cu --headless --script res://proba_iana.gd și propriul XDG_DATA_HOME.

const Game = preload("res://campaign.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const Personal = Game.PersonalEncounters
const SPEAKER := "Iana, de la bolniță"
const KEY := "iana"
const SLOT := "user://proba-iana.json"

var game := Game.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(message)

func displays(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)

func choose_with_click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.global_position = point
		click.pressed = down
		root.push_input(click, true)

func approach(actor: Node3D) -> Array[Dictionary]:
	var valley := game.valley
	for distance in [.75, 1.35, 2.4]:
		for i in 12:
			var spot := actor.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12) * float(distance)
			if not valley.can_walk(spot): continue
			valley.hero.position = spot
			valley._navigate(false)
			game._update_personal_prompt()
			var pages := Personal.nearby(valley, game.story)
			for page in pages:
				if page.id == KEY: return pages
	return []

func court_fixture() -> Dictionary:
	var data := Game.Journey.new().data
	data.eve = Game.Journey.Midsummer.STEPS.size()
	data.q = Game.Journey.Tale.STEPS.size()
	data.choices = {"9": 0, "17": 0, "19": 0}
	data.decisions = {"15": 0}
	for step in Game.Journey.Tale.STEPS:
		if step.has("boss"): data.gold += 25
	var events := {}
	for id in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca", "valley.slate",
		"court.guard", "court.crier", "court.mircea", "court.costea", "court.register", "court.stroe",
		"court.infirmary"]:
		events[id] = 0
	data.bells = {"region": "court", "floor": "market", "anchor": "court.entry", "tracking": true,
		"active": true, "events": events}
	return data

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	game.story.data = court_fixture()
	check(Game.Journey.valid(game.story.data.duplicate(true)), "Starea din Târg este validă.")
	valley.load_floor(game.story, "court.entry")
	game._walk()

	var actor = valley.region.people.get(SPEAKER)
	check(is_instance_valid(actor), "Iana trebuie să apară în Târg.")
	if not is_instance_valid(actor):
		quit(1)
		return
	check(Personal.speaker_id(SPEAKER) == KEY, "Cheia și numele canonic trebuie să coincidă.")
	for joint in [actor.head, actor.torso, actor.hips, actor.elbows[0], actor.elbows[1]]:
		check(joint.has_node("CastHouseOverlay"), "Piesă nemontată la articulația %s." % joint.name)
	for speaker in valley.region.people:
		if speaker == SPEAKER: continue
		var other = valley.region.people[speaker]
		check(not other.has_meta("cast_house_layers"), "Proba include numai pachetul Ianei.")

	var face: MeshInstance3D = actor.face_skin
	var tint: Material = face.get_surface_override_material(0)
	check(tint != null, "Nuanța nativă rămâne aplicată.")
	for morph in ["Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(face.find_blend_shape_by_name(morph) >= 0, "Lipsește expresia %s." % morph)
	var driver: Node = actor.head.get_node("AtelierExpressions")
	actor.set_process(false)
	actor.clock = 9.79
	actor._process(0.0)
	check(actor.routine_strength > .5 and actor.authored_prop.is_visible_in_tree()
		and actor.authored_prop.get_parent() == actor.prop, "Gestul ridică feșele existente.")
	actor.pupils[0].position.x = .0014
	actor.pupils[1].position.x = .0014
	actor.eyelids.set_blend_shape_value(0, 0)
	driver._process(0.0)
	check(face.get_blend_shape_value(face.find_blend_shape_by_name("Gaze")) > .4, "Privirea răspunde.")
	actor.eyelids.set_blend_shape_value(0, 1)
	driver._process(0.0)
	check(is_equal_approx(face.get_blend_shape_value(face.find_blend_shape_by_name("Blink")), 1), "Clipitul răspunde.")
	actor.set_process(true)

	var pages := approach(actor)
	var select := -1
	for i in pages.size():
		if pages[i].id == KEY: select = i
	check(select >= 0 and pages[select].actor == actor, "Ofertă accesibilă în scena bolniței.")
	if select < 0:
		quit(1)
		return
	var page: Dictionary = pages[select]
	var original: Array = Original.STORIES[KEY]
	var entry := Personal.entry(KEY)
	check(entry[0] == SPEAKER and entry[1] == "Fașa cu muchie cusută", "Portretul arată indiciul nou.")
	check(entry.slice(2) == original.slice(2), "Replicile rostite și opțiunile sunt identice.")
	var lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == SPEAKER: lines.append(words))
	check(lines.has(original[2]) and lines.has(original[3][1]) and lines.has(original[4][1]), "Vocile folosesc aceleași replici.")

	var before := game.story.data.duplicate(true)
	before.erase(Personal.STATE)
	game.story.data = before.duplicate(true)
	check(game._save(), "Salvarea veche este scrisă fără câmpul portretelor.")
	var old := Game.Journey.new()
	check(old.resume(SLOT) and Personal.answer(old.data, KEY) == -1, "Salvarea veche oferă ambele alegeri.")
	key(KEY_H)
	if pages.size() > 1: key(KEY_1 + select)
	check(game.mode == "personal" and displays(original[2]), "Tastatura deschide portretul.")
	key(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == before, "Esc revine fără să înregistreze alegerea.")

	for choice in [0, 1]:
		game.story.data = before.duplicate(true)
		game._personal_scene(page)
		if choice == 0:
			key(KEY_1)
		else:
			choose_with_click(game.personal_actions[1])
		check(displays(original[3 + choice][1]), "Răspunsul rostit apare pentru alegerea %d." % choice)
		var observation := Personal.observation(KEY, choice)
		check(not lines.has(observation), "Observația rămâne mută.")
		check(game.ui.Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
			"Textul încape în subtitlu.")
		key(KEY_ENTER)
		check(displays(observation), "Consecința se afișează pentru alegerea %d." % choice)
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, KEY) == choice, "Alegerea este încărcată de pe disc.")
		var normalized := old.data.duplicate(true)
		normalized.erase(Personal.STATE)
		var saved := disk.data.duplicate(true)
		saved.erase(Personal.STATE)
		check(saved == normalized, "Restul datelor de joc este păstrat.")
		check(not Personal.record(disk.data, KEY, 1 - choice), "Revenirea nu rescrie alegerea.")
		game.story.data = disk.data
		game._personal_scene(page)
		key(KEY_ENTER)
		check(displays(observation), "Consecința se afișează din nou după încărcare.")
		key(KEY_ESCAPE)

	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Iana: %d verificări, %d erori." % [checks, failures])
	quit(1 if failures else 0)
