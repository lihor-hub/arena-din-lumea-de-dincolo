extends SceneTree
## Proba Dobrei în proiectul privat asamblat (headless):
##   godot --headless --path <proiect> --script res://proba_dobra.gd
## Regia din Munți în opt stări (vatră/bolniță, înainte și după Veta, capitolul de sus),
## piesele montate numai pe Dobra, unealta în priză, fața vie sub broboadă,
## portretul cu titlul din pachet, ambele alegeri, Esc, salvarea veche și revenirea din salvare.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Glass = preload("res://regions/glass/people.gd")
const Story = preload("res://regions/glass/story.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const SLOT := "user://proba-dobra.json"
const KEY := "dobra"
const NAME := "Dobra"
const TITLE := "Fașa curată cu dunga cenușie, pe umărul ei"
const SOCKETS := ["head", "torso", "hips", "elbow_l", "elbow_r"]

var failures := 0
var passed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
		return
	failures += 1
	push_error(message)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func socket(actor, name: String) -> Node3D:
	match name:
		"head": return actor.head
		"torso": return actor.torso
		"hips": return actor.hips
		"elbow_l": return actor.elbows[0]
		_: return actor.elbows[1]

func approach(game, actor) -> bool:
	var floor = game.valley.region
	for i in 24:
		var candidate: Vector3 = actor.position + Vector3(sin(i*TAU/24),0,cos(i*TAU/24))*1.6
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
	var base_events: Dictionary = game.story.data.bells.events.duplicate(true)
	game._begin()
	game.valley.set_physics_process(false)
	var region = game.valley.region
	var original: Array = Original.STORIES[KEY]
	var entry := Personal.entry(KEY)
	check(Personal.speaker_id(NAME) == KEY, "Vorbitorul Dobra are cheia dobra.")
	check(entry[0] == original[0] and entry.slice(2) == original.slice(2),
		"Numele, replica, cele două alegeri și răspunsurile rămân canonice.")
	check(entry[1] == TITLE and original[1] == "Fașă curată cu o dungă cenușie", "Indiciul din portret vine din pachet.")
	check(Personal.observation(KEY, 0) != Personal.observation(KEY, 1), "Două observații distincte.")

	var states := [
		[{}, "glass.hearth"],
		[{"glass.hospice":0,"glass.dobra":0}, "glass.hearth"],
		[{"glass.hospice":0,"glass.dobra":0,"glass.ledger":0,"glass.veta":0}, "glass.hearth"],
		[{"glass.hospice":0,"glass.dobra":0,"glass.ledger":0,"glass.veta":1}, "glass.hearth"],
		[{"glass.hospice":0,"glass.dobra":0,"glass.ledger":0,"glass.veta":2}, "glass.hearth"],
		[{"glass.shelter":0,"glass.pass_guard":1}, "glass.infirmary"],
		[{"glass.shelter":0,"glass.ruxandra":0,"glass.mine_guard":2}, "glass.infirmary"],
		[{"glass.shelter":0,"glass.ruxandra":0,"glass.mine_guard":2,"glass.dobra":0,"glass.veta":0,
			"glass.brothers":0}, "glass.hearth"],
	]
	for state in states:
		game.story.data.bells.events = base_events.merged(state[0])
		region.restore(game.story.data)
		var cast := Glass.cast(game.story.data)
		check(cast.has(NAME) and cast[NAME][1] == state[1], "Regia canonică pune Dobra la " + state[1])
		var actor = region.people.get(NAME)
		check(actor != null, "Actorul Dobrei există la " + state[1])
		if actor == null: continue
		for name in SOCKETS:
			var parent := socket(actor, name)
			check(parent.has_node("CastHouseOverlay")
				and parent.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY,
				"Piesa %s montată la origine la %s" % [name, state[1]])
		check(actor.tool == "bandage" and actor.prop.get_parent() == actor.grip
			and actor.grip.get_parent() == actor.wrists[1], "Fașa rămâne în priza canonică.")
		check(actor.id == "glass/Dobra" and is_equal_approx(actor.hips.position.y, .88) or actor.work > 0,
			"ID-ul și înălțimea de stat rămân canonice.")
		for morph in ["Blink","Gaze","LookUp","Brow","Round"]:
			check(actor.face_skin.find_blend_shape_by_name(morph) >= 0, "Control facial " + morph)
		for speaker in region.people:
			if speaker == NAME: continue
			check(not region.people[speaker].has_meta("cast_house_layers"), "Izolare pentru " + speaker)
		check(approach(game, actor), "Apropiere posibilă la " + state[1])
		var offers := Personal.nearby(game.valley, game.story)
		check(offers.any(func(page): return page.id == KEY and page.actor == actor and page.speaker == NAME),
			"Oferta personală se leagă de actorul Dobrei la " + state[1])

	# Fața și gestul nu sunt blocate de broboadă: clipitul și privirea ajung la plasa feței.
	game.story.data.bells.events = base_events.duplicate(true)
	region.restore(game.story.data)
	var keeper = region.people[NAME]
	var driver = keeper.head.get_node_or_null("AtelierExpressions")
	check(driver != null, "Fața are driverul de expresii.")
	if driver:
		keeper.eyelids.set_blend_shape_value(0, .8)
		driver._process(0)
		check(is_equal_approx(keeper.face_skin.get_blend_shape_value(keeper.face_skin.find_blend_shape_by_name("Blink")), .8),
			"Clipitul trece prin broboadă.")
		keeper.eyelids.set_blend_shape_value(0, 0)
	var shown := 0
	for mi in keeper.head.get_node("CastHouseOverlay").find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree(): shown += 1
	check(shown > 0, "Broboada e vizibilă.")

	# Alegerile: Esc nu scrie, 0 și 1 se păstrează o singură dată pe cheie, și după încărcare.
	check(Game.Journey.valid(game.story.data.duplicate(true)), "Datele de plecare sunt valide.")
	var events: Dictionary = game.story.data.bells.events.duplicate(true)
	check(approach(game, keeper), "Apropiere la vatră.")
	var page := Personal.scene(KEY, NAME, keeper)
	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		check(game._save(), "Salvare veche fără istoric personal")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, KEY) == -1, "Salvarea veche are ambele opțiuni.")
		check(Personal.answer({Personal.STATE: {KEY: "1"}}, KEY) == -1, "Răspunsul opțional greșit e ignorat.")
		game._personal_scene(page)
		check(displays(game, original[2]) and game.personal_actions.size() == 2, "Oferta inițială are două alegeri.")
		game._personal_key(KEY_ESCAPE)
		check(game.mode == "walk" and Personal.answer(game.story.data, KEY) == -1 and disk.resume(SLOT)
			and Personal.answer(disk.data, KEY) == -1, "Esc revine fără alegere salvată.")
		game._personal_scene(page)
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[3 + choice][1]), "Răspunsul rostit %d rămâne canonic." % choice)
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation(KEY, choice)), "Observația %d se afișează." % choice)
		check(disk.resume(SLOT) and Personal.answer(disk.data, KEY) == choice and disk.data.bells.events == events,
			"Alegerea %d e memorată pe cheie, fără să atingă misiunile." % choice)
		game.story.data = disk.data
		game._personal_scene(page)
		check(displays(game, original[3 + choice][1]) and game.personal_actions.size() == 1,
			"La revenire rămâne răspunsul %d." % choice)
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation(KEY, choice)) and game.personal_actions.is_empty(),
			"La revenire rămâne observația %d." % choice)
		check(not Personal.record(game.story.data, KEY, 1 - choice), "Răspunsul nu se poate suprascrie.")
		game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Dobra: %d stări de regie, 2 alegeri, Esc și revenirea din salvare; %d verificări trecute, %d erori." % [states.size(), passed, failures])
	quit(1 if failures else 0)
