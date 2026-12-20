extends SceneTree
## Probă locală în Godot 4.5.1, după import și asamblarea rolului.
const Game = preload("res://campaign.gd")
const Canon = preload("res://atelier/portraits/valley.gd")
const Personal = Game.PersonalEncounters
const Space = preload("res://regions/region_space.gd")
const NAME := "Voievodul Mircea"
const SLOT := "user://mircea-proba.json"
var failures := 0
var checks := 0
var game := Game.new()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition: return
	failures += 1
	push_error(label)

func shown(text: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == text: return true
	return false

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)

func check_mount(actor: Node3D, form: String) -> void:
	var record: Array = actor.get_meta(&"cast_house_layers", [])
	check(record.size() == 3 and record[0] == "mircea" and record[1] == form and record[2].size() == 2,
		"Montajul canonic: " + form)
	check(actor.torso.has_node("CastHouseOverlay") and actor.head.has_node("CastHouseOverlay"), "Montaj la articulații")
	for blend in ["Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(actor.face_skin.find_blend_shape_by_name(blend) >= 0, "Control facial " + blend)

func check_court() -> void:
	var states := [
		[{}, "court.mircea"],
		[{"court.belfry":2}, "court.belfry"],
		[{"court.verdict":2,"court.rebuttal":2,"court.testimony":1,"court.pen":0}, "court.cell"],
		[{"court.verdict":0,"court.rebuttal":0,"court.testimony":0,"court.pen":1}, "court.mircea"],
	]
	var data := Game.Journey.new().data
	data.bells.active = true
	data.bells.region = "court"
	data.bells.floor = "market"
	var room := Space.new()
	root.add_child(room)
	room.build(data)
	for state in states:
		data.bells.events = state[0]
		room.restore(data)
		var actor: Node3D = room.people[NAME]
		check_mount(actor, "court")
		check(actor.position.distance_to(room.point(state[1])) < 1.10, "Stația " + state[1])
		check(not room.people["Banul Stroe"].has_meta(&"cast_house_layers"), "Profilul fort e partajat")
		check(actor.look.prop == "seal" and actor.authored_prop.get_parent() == actor.prop,
			"Pecetea își păstrează priza")
		actor.set_process(false)
		var coat: Node3D = actor.torso.get_node("CastHouseOverlay")
		var cap: Node3D = actor.head.get_node("CastHouseOverlay")
		var tread: Array = actor.soles.map(func(sole): return sole.position)
		var seal_min_y := INF
		var seal_max_y := -INF
		var yaw_min := INF
		var yaw_max := -INF
		var seen_blink := false
		var seen_gaze := false
		for i in 720:
			actor._process(1.0/60)
			actor.head.get_node("AtelierExpressions")._process(1.0/60)
			var seal_y: float = actor.prop.global_position.y
			seal_min_y = minf(seal_min_y,seal_y)
			seal_max_y = maxf(seal_max_y,seal_y)
			yaw_min = minf(yaw_min,actor.head.rotation.y)
			yaw_max = maxf(yaw_max,actor.head.rotation.y)
			seen_blink = seen_blink or actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Blink")) > .7
			seen_gaze = seen_gaze or absf(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Gaze"))) > .1
		check(seen_blink and seen_gaze and yaw_max - yaw_min > .1, "Clipit, privire și cap în mișcare")
		check(seal_max_y - seal_min_y > .2, "Gestul cu pecetea are cursă")
		check(coat.transform.is_equal_approx(Transform3D.IDENTITY) and cap.transform.is_equal_approx(Transform3D.IDENTITY),
			"Piesele urmează articulațiile")
		check(actor.soles.map(func(sole): return sole.position) == tread, "Reperele tălpilor sunt canonice")
	room.free()

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	await process_frame
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var valley := game.valley
	var actor: Node3D = valley.villagers.fort
	check_mount(actor, "vale")
	check(actor.look.prop == "spear" and actor.prop.get_parent() == actor.wrists[1], "Priza suliței")
	valley.hero.position = valley.ground.surface(actor.position + Vector3(0,0,1.05))
	valley._navigate(false)
	game._update_personal_prompt()
	var pages: Array = Personal.nearby(valley,game.story)
	var mircea: Array = pages.filter(func(page): return page.id == "mircea")
	check(mircea.size() == 1 and game.personal_button.visible, "Ofertă la distanța de apropiere")
	if mircea.size() != 1:
		game.free()
		quit(1)
		return
	var page: Dictionary = mircea[0]
	var row: Array = Personal.entry("mircea")
	var original: Array = Canon.STORIES.mircea
	check(page.actor == actor and page.speaker == NAME and Personal.speaker_id(NAME) == page.id, "Aceeași cheie în cele două forme")
	check(row[1] == "Scrisoarea fără pecete" and row[2] == original[2] and row[3] == original[3]
		and row[4] == original[4], "Cuvinte, răspunsuri și ordine")
	var voice_matches := 0
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME and words in [row[2], row[3][1], row[4][1]]:
			game.set_meta("mircea_voice_" + words.sha256_text(), true)
	)
	for words: String in [row[2], row[3][1], row[4][1]]:
		var hash := words.sha256_text()
		check(game.has_meta("mircea_voice_" + hash), "Pereche canonică voce și text")
		if game.voice.index.has(hash):
			game.voice.prepare(words, null, true)
			check(game.voice.stream != null, "Înregistrarea din banca prezentă se decodează")
			game.voice.clear()
			voice_matches += 1
	print("mircea_proba: %d din 3 replici prezente în banca de voci." % voice_matches)
	game.story.data.erase(Personal.STATE)
	game._open_personal()
	if pages.size() > 1: key(KEY_1 + pages.find(page))
	check(shown(row[2]) and valley.conversation.actor == actor, "Dialog deschis prin oferta din joc")
	key(KEY_ESCAPE)
	check(game.mode == "walk" and valley.conversation.actor == null and not game.story.data.has(Personal.STATE), "Esc revine fără alegere")
	for choice in [0, 1]:
		if choice == 0: game.story.data.erase(Personal.STATE)
		else: game.story.data[Personal.STATE] = {"mircea":"vechi-infirm"}
		check(Personal.answer(game.story.data,"mircea") == -1, "Salvare veche ori câmp greșit")
		game._personal_scene(page)
		if choice == 0:
			key(KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		check(shown(original[3+choice][1]), "Răspuns canonic " + str(choice))
		key(KEY_ENTER)
		var note := Personal.observation("mircea",choice)
		check(shown(note) and game.ui.Title.get_multiline_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,911,22).y <= 114,
			"Observație distinctă încape în portret " + str(choice))
		check(not game.voice.index.has(note.sha256_text()), "Observația este mută")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"mircea") == choice, "Alegere recitită de pe disc")
		check(not Personal.record(disk.data,"mircea",1-choice), "Răspunsul anterior nu poate fi suprascris")
		check(Personal.follow_up(disk.data,"mircea",choice)[0] == original[3+choice][1], "Urmarea se recitește după salvare")
		key(KEY_ESCAPE)
	check_court()
	game.free()
	DirAccess.remove_absolute(SLOT)
	print("mircea_proba: %d verificări, %d erori." % [checks,failures])
	quit(1 if failures else 0)
