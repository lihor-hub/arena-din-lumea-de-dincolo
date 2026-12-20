extends SceneTree

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const Source = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://test-apa.json"
const TRACE := "CastHouseTraces/apa"
const SPEAKER := "Glasul Apei Umbrelor"

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size * .5)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		root.push_input(event, true)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func move_to(spot: Vector3) -> void:
	var valley := game.valley
	valley.hero.position = valley.ground.surface(spot)
	valley._navigate(false)
	game._update_personal_prompt()
	valley._update_camera(1)

func apa_page() -> Dictionary:
	for page in Personal.nearby(game.valley, game.story):
		if page.id == "apa": return page
	return {}

func select_apa() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == "apa":
				press(KEY_1 + i)
				return

func old_save(q: int, spot: Vector3) -> void:
	var disk := Journey.new()
	for step in range(120):
		if not disk.in_prologue() and disk.data.q == q: break
		disk.advance(disk.task().get("correct", 0))
	check(disk.data.q == q, "Succesiunea stărilor canonice ajunge la pragul cerut.")
	check(disk.save(spot, SLOT) and game.story.resume(SLOT), "Salvarea veche trebuie să se încarce.")
	check(not game.story.data.has(Personal.STATE), "Salvarea de control nu are întâlniri personale.")
	game.valley.set_task(game.story)
	game._walk()

func world_samples() -> Array:
	var samples := []
	var valley := game.valley
	for x in [-1.0, 0.0, 1.0, 1.5]:
		for z in [-1.5, 0.0, 1.5]:
			var p := Journey.SITES.ford + Vector3(x, 0, z)
			samples.append([valley.can_walk(p), valley.ground.clear_view(p + Vector3.UP), valley.ground.height(p)])
	return samples

func screenshot(folder: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK, "Randarea trebuie să se salveze.")

func run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game.free_cursor = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var ford: Vector3 = Journey.SITES.ford
	var approach := ford + Vector3(.20, 0, 1.55)
	var output := OS.get_cmdline_user_args()
	var render := not output.is_empty()
	var original: Array = Source.STORIES.apa
	var row := Personal.entry("apa")
	check(Personal.speaker_id(SPEAKER) == "apa" and row[0] == SPEAKER
		and row.slice(2) == original.slice(2), "Identitatea, intrarea, alegerile și replicile rămân canonice.")
	var lines := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == SPEAKER: lines.append(words))
	check(lines == [original[2], original[3][1], original[4][1]], "Doar replicile canonice intră în banca de voci.")
	var available := 0
	for words: String in lines + [Journey.Tale.CLUES[16].words]:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, null, true)
		if game.voice.stream and game.voice.stream.get_length() > 0: available += 1
	game.voice.clear()
	print("Glasul Apei Umbrelor: %d/4 înregistrări canonice decodabile." % available)
	check(Personal.answer({Personal.STATE: false}, "apa") == -1, "Datele opționale greșite sunt tratate ca lipsă.")
	old_save(15, approach)
	move_to(approach)
	check(not valley.ground.has_node(TRACE) and apa_page().is_empty(), "La q=15 lipsesc urma și oferta.")

	old_save(16, approach)
	move_to(ford + Vector3(0, 0, 3.2))
	check(apa_page().is_empty(), "Oferta rămâne restrânsă la raza canonică.")
	move_to(approach)
	var stone := valley.ground.get_node_or_null(TRACE) as Node3D
	check(stone != null and stone.position == valley.ground.surface(ford), "Urma se montează la ancora vadului.")
	check(not apa_page().is_empty() and not is_instance_valid(apa_page().get("actor")), "Oferta e fără actor.")
	var current_world := world_samples()
	if stone:
		stone.get_parent().remove_child(stone)
		check(current_world == world_samples(), "Urma nu schimbă mersul, înălțimea și linia vizuală.")
		valley.ground.get_node("CastHouseTraces").add_child(stone)
	valley.set_task(game.story)
	check(stone == valley.ground.get_node_or_null(TRACE), "Reevaluarea aceleiași stări refolosește urma.")
	valley.yaw = 0
	valley.zoom = 5.2
	valley.pitch = .45
	valley._update_camera(1)
	if render and stone:
		stone.hide()
		await screenshot(output[0], "vad-inainte")
		stone.show()
		await screenshot(output[0], "vad-dupa")

	for choice in [0, 1]:
		old_save(16, approach)
		move_to(approach)
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_apa()
		check(game.mode == "personal" and displays(row[1]) and displays(original[2])
			and not valley.conversation.actor, "H deschide povestea glasului fără portret de actor.")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before, "Esc revine fără scriere.")
		if choice == 0:
			await process_frame
			click(game.personal_button)
		else:
			press(KEY_H)
		select_apa()
		check(game.mode == "personal", "Interfața redeschide întâlnirea.")
		if game.mode != "personal": continue
		press(KEY_1 + choice)
		check(displays(original[3 + choice][1]), "Se afișează răspunsul rostit original.")
		press(KEY_ENTER)
		var after := Personal.observation("apa", choice)
		check(displays(after) and not after.is_empty() and game.personal_actions.is_empty()
			and not game.voice.stream, "Urmează observația mută.")
		check(game.ui.Title.get_multiline_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
			"Observația încape în caseta de subtitrare.")
		if render: await screenshot(output[0], "alegere-%d" % choice)
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, "apa") == choice, "Alegerea persistă în JSON.")
		check(not Personal.record(disk.data, "apa", 1 - choice), "A doua scriere este respinsă.")
		var actual := disk.data.duplicate(true)
		for key in [Personal.STATE, "x", "z"]:
			actual.erase(key)
			before.erase(key)
		check(actual == before, "Întâlnirea nu modifică progresul sau economia.")
		press(KEY_ESCAPE)
		check(game.story.resume(SLOT), "Se încarcă salvarea cu alegerea făcută.")
		press(KEY_H)
		select_apa()
		check(displays(original[3 + choice][1]), "Revenirea redă răspunsul memorat.")
		press(KEY_ENTER)
		check(displays(after), "Revenirea redă consecința ramurii memorate.")
		press(KEY_ESCAPE)

	move_to(ford)
	press(KEY_E)
	check(game.mode == "dialogue" and displays(Journey.Tale.CLUES[16].words), "E păstrează proba canonică a vadului.")
	press(KEY_1)
	check(game.story.data.q == 16 and not game.story.data.clue, "Refuzul păstrează proba curentă.")
	if game.mode != "walk": press(KEY_ESCAPE)
	press(KEY_E)
	press(KEY_2)
	check(game.story.data.q == 16 and game.story.data.clue, "Învoirea canonică deschide trecerea.")
	if game.mode != "walk": press(KEY_ESCAPE)
	if render:
		valley.active = false
		game.ui.hide()
		valley.marker.hide()
		var rock := ford + Vector3(1.06, .06, .16)
		valley.lens.position = rock + Vector3(.56, .68, 1.1)
		valley.lens.look_at(rock)
		await screenshot(output[0], "vad-detaliu")
		valley.lens.position = rock + Vector3(-1.06, .44, -.62)
		valley.lens.look_at(rock)
		await screenshot(output[0], "vad-profil")

	game.story.data.q = 15
	valley.set_task(game.story)
	check(not is_instance_valid(stone) and apa_page().is_empty(), "Urma și oferta dispar sub pragul q=16.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("apa_test: %d erori." % failures)
	quit(1 if failures else 0)
