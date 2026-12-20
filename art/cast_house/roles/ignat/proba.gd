extends SceneTree
## După asamblare și import, într-o copie privată: --script res://tests/ignat_proba.gd
## Cu afișaj: -- <director existent de capturi> (opțional).
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const Story = preload("res://regions/beyond/story.gd")
const People = preload("res://regions/beyond/people.gd")
const Original = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://test-cast-ignat.json"
const SPEAKER := "Clopotarul"
const ID := "ignat"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func press(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	root.push_input(motion,true)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e,true)

func says(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func load_state(data: Dictionary, site: String) -> People.Actor:
	game.story.data = data
	game.valley.load_floor(game.story,site)
	game._walk()
	return game.valley.region.people.get(SPEAKER) as People.Actor

func approach(actor: Node3D) -> int:
	var world := game.valley
	for distance in [1.32,1.9,2.4]:
		for i in 12:
			var spot: Vector3 = actor.position + Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*distance
			if not world.can_walk(spot): continue
			world.hero.position = spot
			world._navigate(false)
			game._update_personal_prompt()
			var pages := Personal.nearby(world,game.story)
			for j in pages.size():
				if pages[j].id == ID and pages[j].actor == actor:
					return j if pages.size()>1 else -1
	return -2

func aim_walk(actor: Node3D) -> void:
	var away: Vector3 = game.valley.hero.position-actor.position
	game.valley.yaw = atan2(away.x,away.z) - .55
	game.valley._update_camera(.2)

func captured(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	await create_timer(.62).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(name+".png")) == OK,"Captură "+name)

func animation(actor: People.Actor, data: Dictionary) -> void:
	var base := People.create_actor(SPEAKER,data) as People.Actor
	root.add_child(base)
	base.top_level = true
	actor.top_level = true
	var previous := actor.global_transform
	var local := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	actor.global_transform = local
	base.global_transform = local
	var max_blink := 0.0
	var worked := false
	for sample in 210:
		for p in [base,actor]:
			p.clock = sample * .08
			p.work_clock = sample * .08
			p.warmth = 0
			p.react(sample > 100)
			p.speak(sample > 100)
			p.speech_open = 1.0 if sample > 100 else -1.0
			p._process(.08)
		max_blink = maxf(max_blink,actor.eyelids.get_blend_shape_value(0))
		worked = worked or actor.contact_weight > .95
		check(actor.prop.global_transform.is_equal_approx(base.prop.global_transform),"Priza pe funie este identică.")
		for i in actor.soles.size():
			check(actor.soles[i].global_position.is_equal_approx(base.soles[i].global_position),"Tălpile sunt identice.")
	check(max_blink > .95 and worked and actor.face_skin.get_blend_shape_value(0)>.95,"Clipit, lucru cu funia și maxilar activ.")
	actor.react(false)
	actor.speak(false)
	actor.speech_open = -1
	actor.top_level = false
	actor.global_transform = previous
	base.free()

func _run() -> void:
	root.size = Vector2i(1280,720)
	game.slot = SLOT
	root.add_child(game)
	game.free_cursor = true # Nicio captură de pointer pe afișajul comun.
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var data := Fixture.arrived()
	var actor := load_state(data,"beyond.threshold")
	check(People.staged_cast(data)[SPEAKER][1] == "beyond.threshold" and actor.head.has_node("CastHouseOverlay"),"Formă montată la vatră.")
	check(not Story.ready(data,"beyond.ignat"),"Questul numelui nu pornește la vatră.")
	if not OS.get_cmdline_user_args().is_empty():
		var nearby := approach(actor)
		check(nearby >= -1,"Portretul poate fi deschis și la vatră.")
		press(KEY_H)
		if nearby >= 0: press(KEY_1+nearby)
		check(says(Original.STORIES.ignat[2]),"Replica personală se afișează și la vatră.")
		await captured("vatra")
		press(KEY_ESCAPE)
	check(Fixture.prefix(data,"beyond.ignat"),"Rută canonică până la pomelnic.")
	actor = load_state(data,"beyond.belfry")
	check(People.staged_cast(data)[SPEAKER][1] == "beyond.belfry","Mutat la clopotniță.")
	check(actor.id == "beyond/Clopotarul" and actor.tool == "bell_rope" and actor.head.has_node("CastHouseOverlay")
		and actor.torso.has_node("CastHouseOverlay") and actor.wrists[0].has_node("CastHouseOverlay"),"Trei straturi numai pe actorul corect.")
	check(Personal.speaker_id(SPEAKER) == ID and Personal.speaker_id("Ignat").is_empty(),"Numele dezvăluit nu devine alias născocit.")
	var row := Personal.entry(ID)
	check(row[0] == Original.STORIES.ignat[0] and row.slice(2) == Original.STORIES.ignat.slice(2),"Vocea, întrebarea și ordinea opțiunilor sunt canonice.")
	var voice_pairs := []
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == SPEAKER: voice_pairs.append(words))
	check(voice_pairs == [row[2],row[3][1],row[4][1]],"Doar cele trei texte canonice sunt citite cu voce.")
	var indexed := voice_pairs.filter(func(words: String): return game.voice.index.has(words.sha256_text()))
	print("Banca de voci, întâlnirea personală: %d/%d replici" % [indexed.size(),voice_pairs.size()])
	check(actor.face_skin.find_blend_shape_by_name("Gaze") >= 0,"Controlul privirii rămâne conectat.")
	animation(actor,data)
	for choice in [0,1]:
		data.erase(Personal.STATE)
		var which := approach(actor)
		check(which >= -1,"Proximitate și linie vizuală la clopotniță.")
		var events: Dictionary = data.bells.events.duplicate(true)
		var before := data.duplicate(true)
		if choice == 0:
			if not OS.get_cmdline_user_args().is_empty():
				aim_walk(actor)
				await captured("explorare")
			press(KEY_H)
		else:
			await process_frame
			await process_frame
			click(game.personal_button)
		if which >= 0: press(KEY_1+which)
		check(game.mode == "personal" and says(row[2]),"Intrarea canonică se afișează.")
		if choice == 0: await captured("dialog-clopotnita")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and data == before,"Esc nu schimbă salvarea și redă scena.")
		press(KEY_H)
		if which >= 0: press(KEY_1+which)
		press(KEY_1+choice)
		check(says(row[3+choice][1]),"Replica canonică după alegere.")
		press(KEY_ENTER)
		check(says(Personal.observation(ID,choice)),"Consecința autoarei e încărcată în ecran.")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,ID) == choice and disk.data.bells.events == events,
			"Salvarea recitește exact același răspuns și aceleași questuri.")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		which = approach(actor)
		press(KEY_H)
		if which >= 0: press(KEY_1+which)
		press(KEY_ENTER)
		check(says(Personal.observation(ID,choice)),"Observația revine după citirea salvării.")
		await captured("urmare-%d" % choice)
		press(KEY_ESCAPE)
		game.story.data = data
	check(Fixture.prefix(data,"beyond.vigil"),"Rută până la priveghi.")
	data.bells.events["beyond.vigil"] = 0
	actor = load_state(data,"beyond.threshold")
	check(People.staged_cast(data)[SPEAKER][1] == "beyond.threshold" and actor.head.has_node("CastHouseOverlay")
		and not Story.ready(data,"beyond.ignat"),"Înapoi la prag după priveghi, fără redeschiderea questului.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	if not OS.get_cmdline_user_args().is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
	print("ignat_proba: %d erori" % failures)
	quit(int(failures > 0))
