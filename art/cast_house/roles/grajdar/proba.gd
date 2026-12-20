extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Text = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://proba-grajdar.json"
const ID := "grajdar"
var game := Game.new()
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size * .5)
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	root.push_input(motion, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e, true)

func visible_text(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func offers_near(point: Vector3) -> Array[Dictionary]:
	var v := game.valley
	for radius in [.95, 1.35, 2.4]:
		for i in 12:
			var spot: Vector3 = v.ground.surface(point + Vector3.BACK.rotated(Vector3.UP, i * TAU / 12) * radius)
			if not v.can_walk(spot): continue
			v.hero.position = spot
			var pages := Personal.nearby(v, game.story)
			if pages.any(func(page: Dictionary) -> bool: return page.id == ID):
				v._navigate(false)
				game._update_personal_prompt()
				return pages
	return []

func select_offer(pages: Array[Dictionary]) -> void:
	if pages.size() < 2: return
	for i in pages.size():
		if pages[i].id == ID: key(KEY_1 + i)

func run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var actor = valley.villagers.villager
	var face: MeshInstance3D = actor.face_skin
	var trace_path := "CastHouseTraces/grajdar"
	var row: Array = Text.STORIES[ID]
	check(Personal.entry(ID) == row, "Nu schimba textul canonic.")
	check(face.find_blend_shape_by_name("Blink") >= 0 and face.find_blend_shape_by_name("Gaze") >= 0,
		"Lipsesc canalele canonice ale feței.")
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	# Reconstituim alegerile și recompensa cerute de validatorul unei salvări din capitol.
	for index in 6:
		var step: Dictionary = Journey.Tale.STEPS[index]
		if step.has("choices"): game.story.data.choices[str(index)] = 0
		if step.has("boss"): game.story.data.gold += 25
	game.story.data.q = 5
	game.story.data.arc = 0
	game._walk()
	var clopotar: Node3D = actor.head.get_node_or_null("CastHouseOverlay")
	check(not valley.ground.has_node(trace_path) and Personal.outdoor_id("villager", "") == "clopotar_vale",
		"Identitate de piață fără urmă de grăjdar.")
	game.story.data.q = 6
	game.story.data.arc = 1
	game._walk()
	check(game.story.task().speaker == row[0] and game.story.task().choices[1] == "Cel cu solzi pe margine",
		"Sarcina de la conac e intactă.")
	check(not is_instance_valid(clopotar) and not valley.villagers.manor.visible and not valley.ground.has_node(trace_path),
		"Actorul activ nu împarte oferta cu urma sau cu Radu.")
	for joint: Node3D in [actor.head, actor.torso, actor.elbows[0], actor.elbows[1]]:
		check(joint.has_node("CastHouseOverlay"), "Strat lipsă la " + str(joint.name))
	check(actor.face_skin == face and actor.eyelids.find_blend_shape_by_name("Blink") >= 0,
		"Fața și pleoapele rămân aceleași instanțe.")
	var actor_layer: Node3D = actor.head.get_node_or_null("CastHouseOverlay")
	var pages := offers_near(actor.position)
	check(pages.any(func(page: Dictionary) -> bool: return page.id == ID and page.actor == actor), "Actorul răspunde la H.")
	game.story.data.erase(Personal.STATE)
	var before: Dictionary = game.story.data.duplicate(true)
	key(KEY_H)
	select_offer(pages)
	check(game.mode == "personal" and visible_text(row[2]), "Intrare personală, nu dialog de sarcină.")
	key(KEY_ESCAPE)
	check(game.mode == "walk" and before == game.story.data and not valley.conversation.actor,
		"Esc nu scrie și restabilește camera.")
	for choice in [0,1]:
		game.story.data[Personal.STATE] = "date vechi nevalide" if choice else {}
		check(Personal.answer(game.story.data,ID) == -1, "Salvarea veche nu are alegere.")
		await process_frame
		click(game.personal_button)
		select_offer(pages)
		check(game.mode == "personal" and visible_text(row[2]), "Clicul deschide întâlnirea.")
		key(KEY_1+choice)
		check(visible_text(row[3+choice][1]), "Replica canonică după alegere.")
		var note := Personal.observation(ID,choice)
		key(KEY_ENTER)
		check(not note.is_empty() and visible_text(note), "Consecința vizibilă se află după replică.")
		check(game.ui.Title.get_multiline_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Observația încape în subtitrare.")
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,ID) == choice,
			"Alegerea persistă sub cheia canonică.")
		check(not Personal.record(disk.data,ID,1-choice), "Răspunsul salvat nu se poate înlocui.")
		key(KEY_ESCAPE)
	game.story.data.q = 7
	game.story.data.arc = 0
	game._walk()
	check(not is_instance_valid(actor_layer) and valley.villagers.manor.visible,
		"Actorul comun nu păstrează chipul grăjdarului în piață.")
	check(valley.ground.has_node(trace_path), "Urma apare la conac după sarcină.")
	pages = offers_near(Journey.SITES.manor)
	check(pages.any(func(page: Dictionary) -> bool: return page.id == ID and not page.actor), "Urma nu creează un actor.")
	var loaded := Journey.new()
	if loaded.resume(SLOT): game.story.data[Personal.STATE] = loaded.data[Personal.STATE]
	key(KEY_H)
	select_offer(pages)
	check(visible_text(row[4][1]) and not valley.conversation.actor, "Urma citește aceeași alegere, fără portret viu.")
	key(KEY_ENTER)
	check(visible_text(Personal.observation(ID,1)), "Ecoul observației persistă și la urmă.")
	key(KEY_ESCAPE)
	game.story.data.q = 5
	game._walk()
	check(not valley.ground.has_node(trace_path), "Scăderea sub prag retrage urma.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("proba_grajdar: %d erori" % errors)
	quit(1 if errors else 0)
