extends SceneTree
## Copiază la rădăcina proiectului privat rezultat din asamblare.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Lines = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://cast-house-ionut-test.json"
const SPEAKER := "Ionuț, ucenicul morii"
var game := Game.new()
var failures := 0
var output := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size*.5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = down
		root.push_input(event,true)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func page() -> Dictionary:
	for p in Personal.nearby(game.valley,game.story):
		if p.id == "ionut": return p
	return {}

func offer() -> void:
	press(KEY_H)
	var pages := Personal.nearby(game.valley,game.story)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == "ionut":
				press(KEY_1+i)
				break

func capture(name: String) -> void:
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path := output.path_join(name+".jpg")
	var error := root.get_texture().get_image().save_jpg(path,.90)
	check(error == OK and not FileAccess.get_file_as_bytes(path).is_empty(), "Scrierea imaginii "+name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): output = args[0]
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	var valley := game.valley
	var data := game.story.data
	data.eve = Journey.Midsummer.STEPS.size()
	data.q = 1
	data.arc = 3
	data.x = Journey.SITES.mill.x+.88
	data.z = Journey.SITES.mill.z+1.05
	game._begin()
	valley.set_physics_process(false)
	valley._navigate(false)
	valley._update_camera(1)
	game._walk()
	var actor = valley.villagers.ionut
	var trace_path := "CastHouseTraces/ionut"
	check(game.story.task().speaker == SPEAKER and actor.visible and page().get("actor") == actor, "Actorul și oferta adevărată la moară")
	check(Personal.speaker_id(SPEAKER) == "ionut" and not valley.ground.has_node(trace_path), "Identitate unică, fără urmă lângă actor")
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"), "Straturi pe articulațiile cablate")
	check(not valley.villagers.mill.head.has_node("CastHouseOverlay"), "Safta nu moștenește capul lui Ionuț")
	check(not actor.ankles[0].has_node("CastHouseOverlay") and not actor.wrists[0].has_node("CastHouseOverlay"), "Tălpi și mâini neatinse")
	for shape in ["Blink","Gaze","LookUp","Brow","Round"]:
		check(actor.face_skin.find_blend_shape_by_name(shape) >= 0, "Canal original: "+shape)
	var original: Array = Lines.STORIES.ionut
	check(Personal.entry("ionut").slice(2,5) == original.slice(2,5), "Replicile și opțiunile sunt canonice")
	var spoken: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == SPEAKER: spoken.append(words))
	check(spoken == [original[2],original[3][1],original[4][1]], "Trei perechi canonice vorbitor/replică, fără observații în bancă")
	var saved := Journey.new()
	check(saved.resume(SLOT) and not saved.data.has(Personal.STATE), "Salvare veche fără personal_encounters")
	await capture("moara")
	await process_frame
	var unchanged := data.duplicate(true)
	offer()
	check(game.mode == "personal" and displays(original[2]) and valley.conversation.actor == actor, "Dialog la actor pe H")
	await capture("portret")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and data == unchanged and valley.conversation.actor == null, "Esc închide fără alegere și eliberează actorul")
	for choice in [0,1]:
		data.erase(Personal.STATE)
		offer()
		if choice == 0:
			press(KEY_1)
		else:
			await process_frame
			if game.personal_actions.size() == 2: click(game.personal_actions[1])
		check(displays(original[3+choice][1]), "Replica aferentă alegerii %d"%choice)
		press(KEY_ENTER)
		var observation := Personal.observation("ionut",choice)
		check(not observation.is_empty() and displays(observation), "Observația distinctă %d"%choice)
		check(game.ui.Title.get_multiline_string_size(observation,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114, "Observație încadrată în subtitlu")
		await capture("raspuns-%d"%choice)
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"ionut") == choice, "Persistă alegerea %d"%choice)
		check(not Personal.record(disk.data,"ionut",1-choice), "Răspunsul memorat nu se suprascrie")
		var no_side_effects := data.duplicate(true)
		no_side_effects.erase(Personal.STATE)
		check(no_side_effects == unchanged, "Nicio schimbare de quest, progres sau economie")
		check(Personal.follow_up(disk.data,"safta",0)[1] == Personal.CALLBACKS.safta[1+choice], "Ecoul canonic al Saftei %d"%choice)
		press(KEY_ESCAPE)
		data.q = 2
		data.arc = 0
		valley.set_task(game.story)
		var trace := valley.ground.get_node_or_null(trace_path) as Node3D
		check(trace != null and not actor.visible and not page().is_empty() and page().get("actor") == null, "Urma fără actor după pragul q=2")
		data[Personal.STATE] = disk.data[Personal.STATE].duplicate(true)
		offer()
		check(displays(original[3+choice][1]), "Revenire din alegere salvată pe urmă %d"%choice)
		press(KEY_ENTER)
		check(displays(observation), "Consecința se vede și când actorul e ascuns")
		press(KEY_ESCAPE)
		if choice == 1 and trace and not output.is_empty():
			var target := trace.global_position+Vector3(-.58,.055,-.17)
			valley.lens.global_position = target+Vector3(.32,1.10,1.21)
			valley.lens.look_at(target+Vector3(0,.13,0))
			await capture("urma")
		data.q = 1
		data.arc = 3
		valley.set_task(game.story)
		check(not is_instance_valid(trace) and actor.visible, "La revenirea la Ionuț dispare urma")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("ionut: %d erori"%failures)
	quit(0 if failures == 0 else 1)
