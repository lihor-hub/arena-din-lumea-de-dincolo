extends SceneTree
## Copiază în proiectul Godot privat după generarea registrului. Opțional: -- <director imagini>.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const Region = preload("res://regions/region_space.gd")
const ID := "nefartatul"
const NAME := "Nefârtatul"
const SLOT := "user://verificare-nefartatul.json"
const OVERLAY := "CastHouseOverlay"
var failures := 0
var checks := 0
var poses := 0
var output := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func shot(camera: Camera3D, file: String, target: Vector3, offset: Vector3, size: float) -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = size
	camera.global_position = target + offset
	camera.look_at(target)
	camera.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(file + ".png")) == OK, file)

func run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		output = OS.get_cmdline_user_args()[0]
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(780,520)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var world := game.valley
	world.set_process(false)
	world.set_physics_process(false)
	var row: Array = Canon.STORIES[ID]
	var current: Array = Personal.entry(ID)
	check(Personal.speaker_id(NAME) == ID and current[0] == row[0] and current.slice(2) == row.slice(2), "Aceleași cheie, nume, cuvinte și alegeri.")
	var lines: Array[String] = []
	Personal.collect_voice_lines(func(speaker, line):
		if speaker == NAME: lines.append(line))
	check(lines == [row[2], row[3][1], row[4][1]], "Trei perechi canonice vorbitor/replică; observațiile rămân mute.")
	print("Personal, înregistrări în index: %d/3" % lines.filter(func(s): return game.voice.index.has(s.sha256_text())).size())
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.forest = 3
	world.set_task(game.story)
	var pad: Vector3 = world.ground.surface(Game.Journey.SITES.well)
	world.hero.position = world.ground.surface(pad + Vector3(.35,0,1.3))
	check(not world.ground.has_node("CastHouseTraces/" + ID), "Fără urmă înaintea glasului.")
	check(not Personal.nearby(world,game.story).any(func(p): return p.id == ID), "Oferta nu apare devreme.")
	game.story.data.forest = 4
	world.set_task(game.story)
	var trace := world.ground.get_node_or_null("CastHouseTraces/" + ID) as Node3D
	check(trace != null and trace.position.is_equal_approx(pad), "Urma se montează la Fântâna de lut.")
	if trace:
		check(trace.find_children("*", "CollisionObject3D", true, false).is_empty(), "Stratul nu are coliziuni.")
	var offered := Personal.nearby(world,game.story).filter(func(p): return p.id == ID)
	check(offered.size() == 1 and offered[0].actor == null, "O singură ofertă locală, fără corp.")
	if offered.size() != 1:
		quit(1)
		return
	var page: Dictionary = offered[0]
	for legacy in [null, "stricat", {ID:3}]:
		game.story.data[Personal.STATE] = legacy
		check(Personal.answer(game.story.data,ID) == -1, "Salvarea veche sau invalidă nu alege în locul omului.")
	game.story.data.erase(Personal.STATE)
	game._personal_scene(page)
	check(displays(game,row[2]) and game.personal_actions.size()==2, "Portretul arată cele două alegeri originale.")
	game._personal_key(KEY_ESCAPE)
	check(Personal.answer(game.story.data,ID) == -1 and game.mode == "walk", "Esc închide fără alegere.")
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		game._personal_scene(page)
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game,row[3+choice][1]), "Replica canonică precedă observația.")
		game._personal_key(KEY_ENTER)
		check(displays(game,Personal.observation(ID,choice)), "Consecința se vede în a doua filă.")
		var loaded := Game.Journey.new()
		check(loaded.resume(SLOT) and Personal.answer(loaded.data,ID)==choice, "Alegerea persistă după reîncărcare.")
		check(not Personal.record(loaded.data,ID,1-choice), "Aceeași cheie nu scrie a doua oară.")
		game.story.data = loaded.data
		game._personal_scene(page,1)
		check(displays(game,Personal.observation(ID,choice)), "Observația revine pentru alegerea salvată.")
		game._personal_key(KEY_ESCAPE)
	if not output.is_empty():
		game.ui.hide()
		world.marker.hide()
		world.hero.hide()
		await shot(world.lens,"fantana",pad+Vector3(-.25,.78,-2.36),Vector3(1.7,2.4,6),4.8)
		await shot(world.lens,"tablie_dos",pad+Vector3(-.63,.105,-.86),Vector3(.32,.68,1.40),.61)
		await shot(world.lens,"tablie_fata",pad+Vector3(-.63,.105,-.86),Vector3(.43,.64,-1.45),.61)
	game.story.data.forest = 3
	world.set_task(game.story)
	check(not is_instance_valid(trace), "Revenirea sub prag elimină urma.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	for form in ["glass","beyond"]:
		await regional(form)
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	print("nefartatul: %d verificări, %d posturi comparate, %d erori." % [checks,poses,failures])
	quit(int(failures > 0))

func regional(form: String) -> void:
	var data := Game.Journey.new().data
	data.bells.active = true
	data.bells.region = form
	data.bells.floor = "ridge" if form == "glass" else "village"
	data.bells.anchor = form + ".entry"
	data.bells.events = {"glass.brothers":1 if form == "glass" else 0}
	var world := Region.new()
	root.add_child(world)
	world.build(data)
	check(not world.people.has(NAME), "Ramura absentă nu adaugă un corp: " + form)
	var states: Array = [
		{"glass.ruxandra":0,"glass.keepsake":0},
		{"glass.ruxandra":0,"glass.reflection":0,"glass.costea":0},
		{"glass.brothers":0},
	] if form == "glass" else [
		{"glass.brothers":1},
		{"glass.brothers":1,"beyond.sluice":0},
		{"glass.brothers":0,"valley.after":0},
	]
	var screen := Camera3D.new()
	world.add_child(screen)
	screen.environment = world.environment
	for i in states.size():
		data.bells.events = states[i]
		world.restore(data)
		var actor = world.people.get(NAME)
		check(actor != null, "Ipostază cu actor: %s %d" % [form,i])
		if not actor: continue
		actor.set_process(false)
		check(actor.head.has_node(OVERLAY) and actor.torso.has_node(OVERLAY), "Ambele plase se montează pe actorul potrivit.")
		if world.people.has("Fârtatul"):
			check(not world.people["Fârtatul"].head.has_node(OVERLAY), "Nicio piesă la frate.")
		check(actor.face_skin.find_blend_shape_by_name("Gaze")!=-1 and actor.face_skin.find_blend_shape_by_name("Blink")!=-1,
			"Rigul canonic păstrează canalele de expresie.")
		var reference: Node3D = actor.get_script().new()
		if form == "glass": reference.dress(NAME,data)
		else: reference.dress(NAME,data.bells.events)
		reference.position = actor.position
		world.add_child(reference)
		reference.set_process(false)
		var blink_peak := 0.0
		var mouth_peak := 0.0
		for k in range(144):
			var speak := k >= 107
			for person in [actor,reference]:
				person.speaking = speak
				person.speech_open = .72 if speak else -1.0
				person._process(.10)
			poses += 1
			check(actor.head.transform.is_equal_approx(reference.head.transform)
				and actor.prop.global_transform.is_equal_approx(reference.prop.global_transform)
				and actor.eyelids.get_blend_shape_value(0) == reference.eyelids.get_blend_shape_value(0)
				and actor.face_skin.get_blend_shape_value(0) == reference.face_skin.get_blend_shape_value(0)
				and actor.pupils[0].position.is_equal_approx(reference.pupils[0].position)
				and actor.soles[0].global_position.is_equal_approx(reference.soles[0].global_position),
				"Montajul nu schimbă postura, priza sau expresia.")
			blink_peak = maxf(blink_peak,actor.eyelids.get_blend_shape_value(0))
			mouth_peak = maxf(mouth_peak,actor.face_skin.get_blend_shape_value(0))
		check(blink_peak>.5 and mouth_peak>.65,"Au fost eșantionate clipit și vorbire.")
		reference.free()
		if not output.is_empty():
			actor.speaking = false
			actor.speech_open = -1.0
			actor.voice = 0.0
			actor.work_clock = 1.64
			actor._process(.05)
			var gaze: Basis = actor.global_basis.orthonormalized()
			var center: Vector3 = actor.position + Vector3(0,1.01,0)
			await shot(screen,"%s-%d-scena" % [form,i],center,gaze*Vector3(-1.85,.86,4.0),2.52)
			if (i == 2 and form == "glass") or (i == 0 and form == "beyond"):
				actor.work_clock = 9.0
				actor._process(.05)
				var focus: Vector3 = actor.head.to_global(Vector3(0,.055,0))
				await shot(screen,form+"-portret",focus,gaze*Vector3(1.05,.08,3.8),.86)
	world.free()
