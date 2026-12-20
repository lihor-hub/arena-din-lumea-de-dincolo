extends "res://tests/portraits_test.gd"
## Rulează în instantaneul cu un singur pachet. Cu argument salvează și o probă din joc.

const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const People = preload("res://regions/glass/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Folk = preload("res://folk.gd")
const KEY := "nistor"
const SPEAKER := "Nistor"
var capture_dir := ""
var assertions := 0

func check(ok: bool, label: String) -> bool:
	assertions += 1
	return super.check(ok, label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): capture_dir = args[0]
	root.size = Vector2i(1280,720)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var journey := Fixture.save()
	journey.erase(Personal.STATE)
	journey.bells.merge({"region":"glass", "floor":"ridge", "anchor":"glass.entry"},true)
	check(Fixture.prefix(journey,"glass.nistor",{"glass.ascent":1}),"ajunge la gura ocnei prin ruta ocnei")
	var story: Array = Personal.RegionStories.STORIES[KEY]
	var entry: Array = Personal.entry(KEY)
	check(Personal.speaker_id(SPEAKER) == KEY and entry[0] == SPEAKER,"cheia și numele canonice")
	check(entry[1] == "Pana cu buza bătută" and entry[2] == story[2] and entry[3] == story[3] and entry[4] == story[4],
		"indiciu nou, aceleași replici, alegeri și cuvinte pentru vocile canonice")
	var malformed := {Personal.STATE:"stricat"}
	check(Personal.answer(malformed,KEY) == -1 and Personal.record(malformed,KEY,1),
		"stare opțională invalidă recuperată")
	await pose_test(journey)
	for answer in 2:
		var datum := journey.duplicate(true)
		# Închide ocna la alegerea personală 1 și programează lucrul la 0, ca să probăm independența.
		var quest_choice := 1 - answer
		if answer == 1: datum.bells.events["glass.nistor"] = quest_choice
		var stage := "glass.mine" if answer == 0 else "glass.winch"
		var actor := load_stage(datum,stage)
		check(Personal.answer(game.story.data,KEY) == -1,"salvare veche fără întâlnirea personală")
		if answer == 0:
			check(game.story.save(game.valley.hero.position,SLOT) and game.story.resume(SLOT),
				"formatul salvării anterioare se reîncarcă")
		if not check(can_approach(KEY,actor.position),"apropiere de actor la " + stage): continue
		var before := game.story.data.duplicate(true)
		if answer == 0: await capture_field(actor)
		press(KEY_H)
		select_person(KEY)
		check(game.mode == "personal" and displays(story[2]),"H deschide întâlnirea canonică")
		check(game.valley.conversation.actor == actor,"camera folosește actorul montat")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and game.story.data == before,"Esc lasă starea inițială")
		press(KEY_H)
		select_person(KEY)
		check(displays(story[2]),"se poate vorbi din nou după Esc")
		if answer == 0: await capture("dialog")
		if answer == 1:
			await process_frame
			click(game.personal_actions[1])
		else:
			press(KEY_1)
		check(displays(story[3 + answer][1]),"se redă urmarea canonică a alegerii %d" % answer)
		press(KEY_ENTER)
		var observation := Personal.observation(KEY,answer)
		check(not observation.is_empty() and displays(observation),"urmare mută %d" % answer)
		await capture("urmare-%d" % answer)
		var disk := Journey.new()
		if not check(disk.resume(SLOT) and Personal.answer(disk.data,KEY) == answer,"alegerea e pe disc"): continue
		var after := game.story.data.duplicate(true)
		for state in [before, after]:
			for key in ["x","z",Personal.STATE]: state.erase(key)
		check(after == before,"câmpurile celorlalte povești rămân identice")
		press(KEY_ESCAPE)
		disk.data.bells.events.merge({"glass.nistor":quest_choice,"glass.mine_guard":1})
		var exit_actor := load_stage(disk.data,"glass.mine_exit")
		check(Personal.answer(game.story.data,KEY) == answer and not Personal.record(game.story.data,KEY,1-answer),
			"aceeași hotărâre după încărcare și schimbarea stației")
		if not check(can_approach(KEY,exit_actor.position),"apropiere la răsuflătoare"): continue
		press(KEY_H)
		select_person(KEY)
		press(KEY_ENTER)
		check(displays(observation),"observația aleasă revine la răsuflătoare")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	if not capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		await process_frame
	print("Nistor · %d verificări · %d erori" % [assertions, failures])
	quit(1 if failures else 0)

func load_stage(data: Dictionary, site: String) -> Node3D:
	game.story.data = data
	game.valley.load_floor(game.story,site)
	game._walk()
	var row: Array = People.cast(data)[SPEAKER]
	var actor: Node3D = game.valley.region.people[SPEAKER]
	check(row[1] == site and actor.position.is_equal_approx(game.valley.region.point(site)+row[2]),
		"Nistor montat la "+site)
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"piese montate prin RegionSpace la "+site)
	return actor

func pose_test(data: Dictionary) -> void:
	var base := People.create_actor(SPEAKER,data) as Folk
	var fitted := People.create_actor(SPEAKER,data) as Folk
	root.add_child(base)
	root.add_child(fitted)
	for actor in [base,fitted]:
		actor.set_process(false)
		actor.get_node("TailoredClothes").set_process(false)
		actor.head.get_node("AtelierExpressions").set_process(false)
	Layers.folk(fitted,KEY,"glass")
	check(fitted.face_skin.mesh == base.face_skin.mesh, "plasa feței și formele de expresie rămân canonice")
	check(fitted.face_skin.get_surface_override_material(0) == base.face_skin.get_surface_override_material(0),
		"materialul nuanțat al feței rămâne același")
	var largest_work := 0.0
	var largest_blink := 0.0
	var largest_voice := 0.0
	for tick in 610:
		if tick == 510:
			for actor in [base,fitted]:
				actor.listen_to(Vector3(.5,1.58,2))
				actor.speak(true)
		for actor in [base,fitted]:
			if tick >= 510: actor.speech_open = .48 + .39 * sin(tick * .44)
			actor._process(1.0/60)
			actor.head.get_node("AtelierExpressions")._process(1.0/60)
		largest_blink = maxf(largest_blink,fitted.eyelids.get_blend_shape_value(0))
		largest_voice = maxf(largest_voice,fitted.face_skin.get_blend_shape_value(0))
		largest_work = maxf(largest_work, fitted.work)
		check(base.head.transform.is_equal_approx(fitted.head.transform) and
			base.pupils[0].transform.is_equal_approx(fitted.pupils[0].transform) and
			is_equal_approx(base.eyelids.get_blend_shape_value(0),fitted.eyelids.get_blend_shape_value(0)) and
			is_equal_approx(base.face_skin.get_blend_shape_value(0),fitted.face_skin.get_blend_shape_value(0)),
			"aceeași privire, clipire și mișcare de vorbire")
		check(base.prop.global_transform.is_equal_approx(fitted.prop.global_transform) and
			base.soles[0].global_position.is_equal_approx(fitted.soles[0].global_position) and
			base.soles[3].global_position.is_equal_approx(fitted.soles[3].global_position),
			"priza penei și contactele tălpilor")
	check(largest_blink > .9 and largest_voice > .15,"clipire completă și mișcare de vorbire în probă")
	check(largest_work > .9,"gestul cu pana a fost parcurs")
	base.free()
	fitted.free()
	await process_frame

func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(capture_dir.path_join(name+".png")) == OK,
		"captură din joc "+name)
	await process_frame

func capture_field(actor: Node3D) -> void:
	if capture_dir.is_empty(): return
	var camera: Camera3D = game.valley.lens
	var before := camera.global_transform
	var face := actor.global_basis.z
	var focus := actor.global_position + Vector3.UP * 1.0
	for angle in [0.0, -.45, .45, -.90, .90, -1.35, 1.35]:
		var bearing := face.rotated(Vector3.UP,angle)
		var frames_clear := true
		for i in range(2, 14):
			if not game.valley.region.clear_view(focus + bearing * (i*.22) + Vector3.UP*(i*.024)):
				frames_clear = false
				break
		if not frames_clear: continue
		var was_processing: bool = game.valley.is_processing()
		game.valley.set_process(false)
		var hero_visible: bool = game.valley.hero.visible
		game.valley.hero.hide()
		camera.global_position = focus + bearing * 2.85 + Vector3.UP * .32
		camera.look_at(focus)
		await capture("explorare")
		camera.global_transform = before
		game.valley.hero.visible = hero_visible
		game.valley.set_process(was_processing)
		return
	print("La gura ocnei, nu e liber un cadru la 2,85 m pentru proba de explorare.")
