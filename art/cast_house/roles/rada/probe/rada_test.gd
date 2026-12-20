extends "res://tests/portraits_test.gd"

const Profiles = preload("res://regions/copper/people/profiles.gd")
const People = preload("res://regions/copper/people.gd")
const Canon = preload("res://atelier/portraits/regions.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")

var checks := 0
var legacy: Dictionary

func check(ok: bool, label: String) -> bool:
	checks += 1
	return super.check(ok, label)

func stage(events: Dictionary) -> Node3D:
	game.story.data.bells.merge({
		"active":true,"tracking":true,"region":"copper","floor":"foundry",
		"anchor":"copper.entry","events":legacy.bells.events.merged(events)
	},true)
	game.valley.load_floor(game.story,"copper.entry")
	game._walk()
	return game.valley.region.people[Profiles.RADA]

func pose(actor: Node3D) -> void:
	actor.set_process(false)
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	actor.clock = 1.9
	actor._process(0.0)
	check(actor.touch_weight > .5,"numără crestăturile cu a doua mână")
	var hand: Vector3 = actor.wrists[0].to_global(actor.PALM)
	check(hand.distance_to(actor.touch.global_position) < .025,"mâna urmărește punctul de pe lemn")
	actor.eyelids.set_blend_shape_value(0,1.0)
	driver._process(0.0)
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Blink")) > .99,
		"clipitul canonic deformează aceeași față")
	actor.eyelids.set_blend_shape_value(0,0.0)
	actor.pupils[0].position.x = .002
	actor.pupils[1].position.x = .002
	actor.opening.scale.x = .037
	driver._process(0.0)
	for channel in ["Gaze","Round"]:
		check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name(channel)) > .5,
			"canal activ " + channel)
	actor.set_process(true)

func branches(output: String) -> void:
	var original: Array = Canon.STORIES.rada
	var row := Personal.entry("rada")
	check(Personal.speaker_id(Profiles.RADA) == "rada","numele rezolvă cheia de salvare")
	check(row[0] == original[0] and row.slice(2) == original.slice(2),"replici și opțiuni identice")
	var lines := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == Profiles.RADA: lines.append(words))
	for words in [row[2],row[3][1],row[4][1]]:
		check(lines.has(words),"replică în exportul canonic de voce")
	for choice in [0,1]:
		game.story.data = legacy.duplicate(true)
		if choice == 1: game.story.data[Personal.STATE] = "stricat"
		var actor := stage({})
		check(can_approach("rada",actor.position),"apropiere de la vamă")
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_person("rada")
		check(game.mode == "personal" and displays(row[1]) and displays(row[2]),"portretul noului indiciu")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before,"Esc fără scriere")
		await process_frame
		click(game.personal_button)
		select_person("rada")
		if not check(game.mode == "personal","clicul deschide portretul"):
			continue
		if choice == 0:
			press(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		check(displays(row[3+choice][1]),"același răspuns vorbit")
		press(KEY_ENTER)
		check(displays(Personal.observation("rada",choice)),"urmarea mută a alegerii")
		check(not lines.has(Personal.observation("rada",choice)),"urmarea lipsește din lista de voce")
		if not output.is_empty():
			await picture(output.path_join("urmare-%d.png" % (choice+1)))
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"rada") == choice,"alegerea se reîncarcă din JSON")
		var after := game.story.data.duplicate(true)
		for key in [Personal.STATE,"x","z"]:
			before.erase(key)
			after.erase(key)
		check(after == before,"datele de joc rămân identice")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		press(KEY_H)
		select_person("rada")
		press(KEY_ENTER)
		check(displays(Personal.observation("rada",choice)),"la revenire se vede urmarea salvată")
		check(not Personal.record(disk.data,"rada",1-choice),"alegerea se scrie o dată")
		press(KEY_ESCAPE)

func picture(file: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(file) == OK,"captură de joc")

func run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.free_cursor = true
	game._sync_mouse(false,true)
	game.valley.set_physics_process(false)
	legacy = Fixture.save()
	for id in legacy.bells.events.keys():
		if id.begins_with("copper."):
			legacy.gold -= Journey.Bells.reward(id,legacy.bells.events[id])
			legacy.bells.events.erase(id)
	legacy.bells.anchor = "copper.entry"
	legacy.erase(Personal.STATE)
	check(Journey.valid(legacy.duplicate(true)),"salvare veche validă la intrarea în Câmpie")
	game.story.data = legacy.duplicate(true)
	var staged := [
		[{},"copper.toll"],
		[{"copper.toll":0},"copper.toll"],
		[{"copper.copies":0},"copper.sluice"],
		[{"copper.sluice":0,"copper.guardian":0,"copper.forge":0},"copper.workers"],
	]
	for row in staged:
		var actor := stage(row[0])
		check(People.cast(game.story.data)[Profiles.RADA][1] == row[1],"loc canonic " + row[1])
		check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
			"ambele piese pe actorul de la " + row[1])
		check(actor.prop.get_child_count() == 2 and is_instance_valid(actor.touch),"răbojul original și ținta gestului")
		check(not game.valley.region.people[Profiles.OANA].has_meta(Layers.TAG),"doar actorul Rada primește pachetul")
		pose(actor)
	var args := OS.get_cmdline_user_args()
	await branches(args[0] if not args.is_empty() else "")
	if not args.is_empty():
		game.story.data = legacy.duplicate(true)
		stage({})
		move_to(Vector3(-16.76,0,-11.35))
		check(not page_for("rada").is_empty(),"intrare la distanță de joc pentru captură")
		game.valley.yaw = -.47
		game.valley.pitch = .26
		game.valley.zoom = 4.45
		game.valley._update_camera(1)
		await picture(args[0].path_join("vama.png"))
		press(KEY_H)
		select_person("rada")
		await picture(args[0].path_join("portret.png"))
		press(KEY_ESCAPE)
		for i in [2,3]:
			var actor := stage(staged[i][0])
			if not check(can_approach("rada",actor.position),"loc de apropiere " + str(staged[i][1])):
				continue
			press(KEY_H)
			select_person("rada")
			if check(game.mode == "personal","portret în scena " + str(staged[i][1])):
				var nume: String = "stavilar.png" if i == 2 else "obste.png"
				await picture(args[0].path_join(nume))
				press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Rada: %d verificări, %d eșecuri" % [checks,failures])
	quit(1 if failures else 0)
