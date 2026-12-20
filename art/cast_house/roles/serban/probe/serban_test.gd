extends "res://tests/portraits_test.gd"
## Proba pentru Șerban într-o copie asamblată. Headless: verificări.
## Cu randare, după -- se dă un dosar existent pentru capturi.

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
	return game.valley.region.people[Profiles.SERBAN]

func layer(actor: Node3D, socket: Node3D) -> Node3D:
	return socket.get_node_or_null("CastHouseOverlay") as Node3D

func pose(actor: Node3D, where: String) -> void:
	actor.set_process(false)
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	var guard := layer(actor, actor.elbows[1])
	var cap := layer(actor, actor.head)
	for clock in [1.9, 3.1, 6.0]:
		actor.clock = clock
		actor._process(0.0)
		check(guard.transform.is_equal_approx(Transform3D.IDENTITY) and cap.transform.is_equal_approx(Transform3D.IDENTITY),
			"piesele urmează articulația în gest " + where)
		# Mânecarul se oprește deasupra încheieturii, deci cleștele rămâne liber.
		var wrist: Vector3 = actor.wrists[1].global_position
		var lowest := INF
		for mesh in guard.find_children("*","MeshInstance3D",true,false):
			var box: AABB = actor.elbows[1].global_transform.affine_inverse() * (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
			lowest = minf(lowest, box.position.y)
		check(lowest > actor.wrists[1].position.y + .01, "mânecarul lasă liberă încheietura")
		check(actor.prop.get_parent() == actor.grip and actor.prop.get_child_count() >= 1, "cleștele original rămâne în priză")
	actor.eyelids.set_blend_shape_value(0,1.0)
	driver._process(0.0)
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Blink")) > .99,
		"clipitul canonic sub scufie")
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
	var original: Array = Canon.STORIES.serban
	var row := Personal.entry("serban")
	check(Personal.speaker_id(Profiles.SERBAN) == "serban","numele rezolvă cheia de salvare")
	check(row[1] == "Falca îndoită și dunga arsă de pe mânecar","indiciul nou din manifest")
	check(row[0] == original[0] and row.slice(2) == original.slice(2),"replici și opțiuni identice")
	var lines := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == Profiles.SERBAN: lines.append(words))
	for words in [row[2],row[3][1],row[4][1]]:
		check(lines.has(words),"replică în exportul canonic de voce")
	for choice in [0,1]:
		game.story.data = legacy.duplicate(true)
		if choice == 1: game.story.data[Personal.STATE] = "stricat"
		var actor := stage({})
		check(can_approach("serban",actor.position),"apropiere de vatră")
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_person("serban")
		check(game.mode == "personal" and displays(row[1]) and displays(row[2]),"portretul noului indiciu")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before,"Esc fără scriere")
		await process_frame
		click(game.personal_button)
		select_person("serban")
		if not check(game.mode == "personal","clicul deschide portretul"):
			continue
		if choice == 0:
			press(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		check(displays(row[3+choice][1]),"același răspuns vorbit")
		press(KEY_ENTER)
		check(displays(Personal.observation("serban",choice)),"urmarea mută a alegerii")
		check(not lines.has(Personal.observation("serban",choice)),"urmarea lipsește din lista de voce")
		if not output.is_empty():
			await picture(output.path_join("urmare-%d.png" % (choice+1)))
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"serban") == choice,"alegerea se reîncarcă din JSON")
		var after := game.story.data.duplicate(true)
		for key in [Personal.STATE,"x","z"]:
			before.erase(key)
			after.erase(key)
		check(after == before,"datele de joc rămân identice")
		press(KEY_ESCAPE)
		game.story.data = disk.data
		press(KEY_H)
		select_person("serban")
		press(KEY_ENTER)
		check(displays(Personal.observation("serban",choice)),"la revenire se vede urmarea salvată")
		check(not Personal.record(disk.data,"serban",1-choice),"alegerea se scrie o dată")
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
	# Fără eveniment, după copper.serban, după turnare și la obște.
	var staged := [
		[{},"fără eveniment"],
		[{"copper.names":0,"copper.serban":0},"după copper.serban"],
		[{"copper.names":0,"copper.serban":0,"copper.forge":0},"turnătura dată"],
		[{"copper.names":0,"copper.serban":0,"copper.forge":1},"foaia păstrată"],
		[{"copper.sluice":0,"copper.guardian":0,"copper.forge":0},"obștea"],
	]
	for row in staged:
		var actor := stage(row[0])
		check(People.cast(game.story.data)[Profiles.SERBAN][1] == "copper.forge","vatra canonică " + row[1])
		check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")
			and actor.elbows[1].has_node("CastHouseOverlay"),"trei piese pe actorul de la " + row[1])
		check(not actor.elbows[0].has_node("CastHouseOverlay"),"mâna stângă rămâne fără mânecar")
		for other in [Profiles.RADA,Profiles.LINA,Profiles.OANA]:
			if game.valley.region.people.has(other):
				check(not game.valley.region.people[other].has_meta(Layers.TAG),"doar Șerban primește pachetul: " + other)
		pose(actor, row[1])
	var args := OS.get_cmdline_user_args()
	await branches(args[0] if not args.is_empty() else "")
	if not args.is_empty():
		game.story.data = legacy.duplicate(true)
		var actor := stage({})
		check(can_approach("serban",actor.position),"intrare la distanță de joc")
		game.valley.yaw = float(args[1]) if args.size() > 1 else -.47
		game.valley.pitch = .26
		game.valley.zoom = 4.45
		game.valley._update_camera(1)
		await picture(args[0].path_join("vatra.png"))
		press(KEY_H)
		select_person("serban")
		await picture(args[0].path_join("portret.png"))
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Șerban: %d verificări, %d eșecuri" % [checks,failures])
	quit(1 if failures else 0)
