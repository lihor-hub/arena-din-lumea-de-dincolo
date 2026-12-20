extends "res://tests/portraits_test.gd"
## Rulează doar într-o copie privată, cu XDG_DATA_HOME propriu.

const Original = preload("res://atelier/portraits/valley.gd")
const Fixtures = preload("res://regions/beyond/story/tests/fixture.gd")

var render_dir := ""

func run() -> void:
	if not OS.get_cmdline_user_args().is_empty(): render_dir = OS.get_cmdline_user_args()[0]
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var initial: Dictionary = game.story.data.duplicate(true)
	var watch: Node3D = valley.villagers.watch
	var father: Node3D = valley.villagers.sanziana_father
	check_fit(watch, "lantern")
	check_fit(father, "lantern")
	check(not father.visible, "Dinu lipsește de la răscruce înainte de întoarcere")
	check(not has_layer(valley.villagers.bailey.head), "Oprea își păstrează capul")
	var entry := Personal.entry("dinu")
	var original: Array = Original.STORIES.dinu
	check(entry[0] == original[0] and entry.slice(2) == original.slice(2),
		"Vorbitorul, replicile și ambele opțiuni păstrează textul canonic")
	var voices := {"Străjerul Dinu": [], "Dinu": []}
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if voices.has(speaker): voices[speaker].append(words))
	var original_lines := [original[2],original[3][1],original[4][1]]
	for speaker in voices:
		check(voices[speaker] == original_lines, "Exportul vocal păstrează " + speaker)
	print("Dinu, replici personale găsite în banca capturată: %d/3" % original_lines.filter(
		func(words: String): return game.voice.index.has(words.sha256_text())).size())
	check(Personal.speaker_id("Dinu") == "dinu" and Personal.speaker_id("Străjerul Dinu") == "dinu",
		"Cele două nume rezolvă aceeași cheie")
	await verify_motion(watch)
	check(can_approach("dinu", watch.position), "Există acces la străjerul din turn")
	for choice in [0,1]:
		game.story.data = initial.duplicate(true)
		game.story.data.erase(Personal.STATE)
		check(game.story.save(valley.hero.position, SLOT) and game.story.resume(SLOT),
			"Salvarea veche este citită de Journey")
		if choice == 1: game.story.data[Personal.STATE] = {"dinu":"date greșite"}
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_person("dinu")
		check(game.mode == "personal" and displays(original[2]) and displays(entry[1]),
			"Indiciul și replica intră în portretul real")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before, "Esc revine fără scriere")
		press(KEY_H)
		select_person("dinu")
		if choice == 0:
			press(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		check(displays(original[3+choice][1]), "Se afișează răspunsul rostit original")
		press(KEY_ENTER)
		check(displays(Personal.observation("dinu", choice)), "Observația distinctă se afișează după continuare")
		if choice == 0: await capture("turn-joc.png")
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"dinu") == choice, "Alegerea persistă în JSON")
		var after := game.story.data.duplicate(true)
		for key in [Personal.STATE, "x", "z"]:
			after.erase(key)
			before.erase(key)
		check(after == before, "Alegerea păstrează restul stării")
		check(not Personal.record(disk.data,"dinu",1-choice), "Răspunsul memorat rămâne unic")
		press(KEY_ESCAPE)
		check(game.story.resume(SLOT), "Campania încarcă salvarea cu alegerea")
		press(KEY_H)
		select_person("dinu")
		press(KEY_ENTER)
		check(displays(Personal.observation("dinu", choice)), "Revederea după încărcare păstrează consecința")
		press(KEY_ESCAPE)
	var remembered: Dictionary = game.story.data[Personal.STATE].duplicate()
	game.story.data.bells.merge({"region":"court","floor":"market","tracking":true,"active":true}, true)
	valley.load_floor(game.story,"court.entry")
	game._walk()
	var court: Node3D = valley.region.people["Străjerul Dinu"]
	check_fit(court, "keys")
	check(not has_layer(valley.region.people["Nae, temnicerul"].head), "Nae nu preia piesele lui Dinu")
	await verify_motion(court)
	check(can_approach("dinu", court.position), "Există un punct de acces în Târg")
	press(KEY_H)
	select_person("dinu")
	press(KEY_ENTER)
	check(displays(Personal.observation("dinu", 1)), "Același răspuns se citește în Târg")
	await capture("targ-joc.png")
	press(KEY_ESCAPE)
	valley.unload_floor()
	for life in [0,1,2]:
		game.story.data = Fixtures.arrived({"court":{"court.vochita":0}})
		if life == 2:
			check(Fixtures.prefix(game.story.data, "beyond.life"), "S-a ajuns la clopotul Vieții")
			for id in ["beyond.sanziana","beyond.cradle"]:
				check(game.story.resolve_bell(id,0), "Am ascultat " + id)
		check(Fixtures.prefix(game.story.data,"beyond.vigil",{"beyond.life":life}), "Pragul întoarcerii")
		for id in ["beyond.vigil","valley.reunion","valley.lucahome","valley.after","valley.oath"]:
			game.story.data.bells.events[id] = 0
		game.story.data[Personal.STATE] = remembered.duplicate()
		valley._restore_homecoming(game.story.data)
		check(father.visible == (life == 2), "Dinu apare acasă numai pe ramura Sânzianei %s" % life)
		if not father.visible: continue
		game.story.data.bells.merge({"region":"valley","floor":"valley","anchor":"ruts"}, true)
		var reached := false
		for i in 12:
			var spot := father.position + Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*1.25
			move_to(valley.ground.surface(spot))
			var page := page_for("dinu")
			if not page.is_empty() and page.actor == father:
				reached = page.speaker == "Dinu"
				game._personal_scene(page)
				press(KEY_ENTER)
				check(displays(Personal.observation("dinu",1)), "Aliasul are aceeași consecință")
				await capture("rascruce-joc.png")
				press(KEY_ESCAPE)
				break
		check(reached, "Întâlnirea de la răscruce are actor și nume propriu")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("dinu: %d erori" % failures)
	quit(1 if failures else 0)

func capture(filename: String) -> void:
	if render_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(render_dir.path_join(filename)) == OK,
		"Captură în scena reală " + filename)

func has_layer(joint: Node3D) -> bool:
	return joint.has_node("CastHouseOverlay")

func check_fit(actor: Node3D, tool: String) -> void:
	check(has_layer(actor.head) and has_layer(actor.torso), "Capul și haina se montează pe %s" % tool)
	check(actor.look.prop == tool and is_instance_valid(actor.prop) and actor.prop.get_child_count() > 0,
		"Unealta originală și priza se păstrează")
	check(actor.face_skin.find_blend_shape_by_name("Blink") >= 0
		and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0, "Capul păstrează clipitul și privirea")
	check(actor.soles.size() == 4, "Marcajele tălpilor se păstrează")

func verify_motion(actor: Node3D) -> void:
	actor.set_process(false)
	actor.clock = 0.0
	actor._process(0.0)
	var old_head: Vector3 = actor.head.rotation
	var old_tool: Vector3 = actor.prop.rotation
	actor._process(.34)
	check(actor.head.rotation != old_head and actor.prop.rotation != old_tool, "Gestul ridică unealta și mișcă privirea")
	var layer: Node3D = actor.head.get_node("CastHouseOverlay")
	check(layer.global_transform.is_equal_approx(actor.head.global_transform), "Căciula se mișcă odată cu capul")
	var blink: int = actor.face_skin.find_blend_shape_by_name("Blink")
	var gaze: int = actor.face_skin.find_blend_shape_by_name("Gaze")
	actor.eyelids.set_blend_shape_value(0, 0)
	for pupil in actor.pupils: pupil.position.x = .0014
	await process_frame
	await process_frame
	check(actor.face_skin.get_blend_shape_value(gaze) > .25, "Privirea mută morful original")
	actor.eyelids.set_blend_shape_value(0, 1)
	await process_frame
	await process_frame
	check(actor.face_skin.get_blend_shape_value(blink) > .9, "Pleoapele se închid prin morful original")
	actor.set_process(true)
