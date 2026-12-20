extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Glass = preload("res://regions/glass/people.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const SLOT := "user://proba-ruxandra.json"
const KEY := "ruxandra"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition: return
	failures += 1
	push_error(message)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func focus_guide(game) -> bool:
	var floor = game.valley.region
	var actor = floor.people["Ruxandra"]
	for i in 16:
		var candidate: Vector3 = actor.position + Vector3(sin(i*TAU/16),0,cos(i*TAU/16))*1.65
		if not floor.can_stand(candidate) or not floor._site_visible(candidate, actor.position): continue
		game.valley.hero.position = candidate
		return true
	return false

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game.story.data = Fixture.save({"fate":"legacy"})
	game.story.data.bells.merge({"region":"glass","floor":"ridge","anchor":"glass.entry"},true)
	var previous_events: Dictionary = game.story.data.bells.events.duplicate(true)
	game._begin()
	game.valley.set_physics_process(false)
	var region = game.valley.region
	var original: Array = Original.STORIES[KEY]
	var entry := Personal.entry(KEY)
	check(Personal.speaker_id("Ruxandra")==KEY and entry[0]==original[0]
		and entry.slice(2)==original.slice(2), "Numele, replica și alegerile sunt canonice.")
	check(entry[1] == "Peticul pentru oglinda de semnal", "Indiciul din portret vine din pachet.")
	var states := [
		[{}, "glass.infirmary"],
		[{"glass.shelter":0}, "glass.shelter"],
		[{"glass.shelter":0,"glass.reflection":0}, "glass.reflection"],
		[{"glass.shelter":0,"glass.ruxandra":0,"glass.ascent":0}, "glass.ledge"],
		[{"glass.shelter":0,"glass.ruxandra":1,"glass.ascent":0}, "glass.signal"],
		[{"glass.shelter":0,"glass.ruxandra":1,"glass.ascent":1,"glass.mine_guard":2}, "glass.shelter"],
		[{"glass.shelter":0,"glass.luca":0}, "glass.cairn"],
	]
	for state in states:
		game.story.data.bells.events = previous_events.merged(state[0])
		region.restore(game.story.data)
		var cast := Glass.cast(game.story.data)
		var actor = region.people["Ruxandra"]
		check(cast["Ruxandra"][1]==state[1], "Regie la " + state[1])
		check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
			"Piese montate la " + state[1])
		check(actor.tool=="sighting_mirror" and actor.prop.get_parent()==actor.grip
			and actor.grip.get_parent()==actor.wrists[1], "Oglinda rămâne în priza canonică.")
		for morph in ["Blink","Gaze","LookUp","Brow","Round"]:
			check(actor.face_skin.find_blend_shape_by_name(morph)>=0, "Control facial " + morph)
		for speaker in region.people:
			if speaker=="Ruxandra": continue
			check(not region.people[speaker].has_meta("cast_house_layers"), "Izolare pentru " + speaker)
		check(focus_guide(game), "Apropiere disponibilă la " + state[1])
		var offers := Personal.nearby(game.valley,game.story)
		check(offers.any(func(page): return page.id==KEY and page.actor==actor and page.speaker=="Ruxandra"),
			"Oferta se leagă de actor la " + state[1])

	game.story.data.bells.events=previous_events.merged({"glass.shelter":0,"glass.reflection":0})
	check(Game.Journey.valid(game.story.data.duplicate(true)), "Datele de plecare sunt valide.")
	var events: Dictionary = game.story.data.bells.events.duplicate(true)
	region.restore(game.story.data)
	var guide = region.people["Ruxandra"]
	var driver = guide.head.get_node("AtelierExpressions")
	guide.eyelids.set_blend_shape_value(0, .85)
	driver._process(0)
	check(is_equal_approx(guide.face_skin.get_blend_shape_value(guide.face_skin.find_blend_shape_by_name("Blink")), .85),
		"Stratul de păr păstrează răspunsul feței la clipit.")
	guide.eyelids.set_blend_shape_value(0, 0)
	for pupil in guide.pupils:
		pupil.position.x = .0014
	driver._process(0)
	check(is_equal_approx(guide.face_skin.get_blend_shape_value(guide.face_skin.find_blend_shape_by_name("Gaze")), .5),
		"Stratul de păr păstrează răspunsul feței la privire.")
	check(focus_guide(game), "Apropiere la oglindă")
	var page := Personal.scene(KEY,"Ruxandra",guide)
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		check(game._save(), "Salvare veche fără istoric personal")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,KEY)==-1, "Salvarea veche are ambele opțiuni.")
		check(Personal.answer({Personal.STATE: {KEY: "1"}},KEY)==-1, "Răspunsul opțional incorect este ignorat.")
		game._personal_scene(page)
		check(displays(game,original[2]) and game.personal_actions.size()==2, "Oferta inițială")
		game._personal_key(KEY_ESCAPE)
		check(game.mode=="walk" and Personal.answer(game.story.data,KEY)==-1 and disk.resume(SLOT)
			and Personal.answer(disk.data,KEY)==-1, "Esc revine fără alegere salvată.")
		game._personal_scene(page)
		if choice==0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game,original[3+choice][1]), "Răspunsul rostit rămâne canonic.")
		game._personal_key(KEY_ENTER)
		check(displays(game,Personal.observation(KEY,choice)), "Observația distinctă se afișează.")
		check(disk.resume(SLOT) and Personal.answer(disk.data,KEY)==choice and disk.data.bells.events==events,
			"Alegerea este memorată pe aceeași cheie, independent de misiune.")
		game.story.data = disk.data
		game._personal_scene(page)
		check(displays(game,original[3+choice][1]) and game.personal_actions.size()==1,
			"La revenire rămâne răspunsul ales.")
		game._personal_key(KEY_ENTER)
		check(displays(game,Personal.observation(KEY,choice)) and game.personal_actions.is_empty(),
			"La revenire rămâne consecința aleasă.")
		check(not Personal.record(game.story.data,KEY,1-choice), "Răspunsul nu se poate suprascrie.")
		game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Ruxandra: 7 stări de regie, 2 alegeri și revenirea din salvare; %d erori." % failures)
	quit(1 if failures else 0)
