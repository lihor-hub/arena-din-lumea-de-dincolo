extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Regions = preload("res://atelier/portraits/regions.gd")
const NAME := "Anica, brutăreasa"
const SLOT := "user://anica-test.json"
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(label)

func key(game, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	if not game.muted: game._toggle_sound()
	game.valley.set_physics_process(false)
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.q = Game.Journey.Tale.STEPS.size()
	game.story.data.vow = -1
	game.story.data.choices = {"9":0,"17":0,"19":0}
	game.story.data.decisions = {"10":0,"15":0}
	for step in Game.Journey.Tale.STEPS:
		if step.has("boss"): game.story.data.gold += 25
	check(game.story.start_bells(), "Continuarea canonică se deschide")
	for id in ["valley.wreath","valley.toader","valley.loom","valley.luca","valley.slate"]:
		check(game.story.resolve_bell(id,0), "Intrare: " + id)
	check(game.story.travel_bells("market") == "court.entry", "Portalul de intrare în Târg")
	for id in ["court.guard","court.crier"]:
		check(game.story.resolve_bell(id,0), "Piață: " + id)
	check(Game.Journey.valid(game.story.data.duplicate(true)), "Starea inițială trece validarea salvării")
	game.valley.load_floor(game.story,"court.entry")
	game._walk()

	var floor := game.valley.region
	var anica = floor.people[NAME]
	check(anica.id == "court/" + NAME and anica.profile.base == "mill", "Identitate, profil și actor canonic")
	check(anica.head.has_node("CastHouseOverlay") and anica.hips.has_node("CastHouseOverlay"),
		"Basma și șorțul montate în piață")
	for elbow in anica.elbows:
		check(elbow.has_node("CastHouseOverlay"), "Manșeta pe cotul articulat")
	for other in floor.people.values():
		if other != anica: check(not other.head.has_node("CastHouseOverlay"), "Pachetul aparține numai Anicăi")
	check(anica.grip_anchor.get_parent() == anica.wrists[1] and anica.prop.get_parent() == anica.grip_anchor,
		"Coșul canonic rămâne în priză")
	check(anica.soles.size() == 4, "Tălpile sunt păstrate")
	for channel in ["Blink","Gaze","LookUp","Brow","Jaw","Round"]:
		check(anica.face_skin.find_blend_shape_by_name(channel) >= 0, "Canal facial: " + channel)
	var skin = anica.face_skin
	var tint = skin.get_surface_override_material(0)
	var lips := 0.0
	anica.speak(true)
	for i in 180:
		anica._process(1.0/60)
		lips = maxf(lips, skin.get_blend_shape_value(skin.find_blend_shape_by_name("Jaw")))
	anica.speak(false)
	check(lips > .01 and anica.face_skin == skin and skin.get_surface_override_material(0) == tint,
		"Mandibula se mișcă, materialul nativ rămâne activ")
	var driver: Node = anica.head.get_node("AtelierExpressions")
	anica.eyelids.set_blend_shape_value(0, .54)
	driver._process(0.0)
	check(absf(skin.get_blend_shape_value(skin.find_blend_shape_by_name("Blink")) - .54) < .001,
		"Clipitul se transmite la piele")
	anica.eyelids.set_blend_shape_value(0, 0)
	anica.pupils[0].position.x = .0014
	anica.pupils[1].position.x = .0014
	driver._process(0.0)
	check(skin.get_blend_shape_value(skin.find_blend_shape_by_name("Gaze")) > .4, "Privirea se transmite la piele")

	var hero := game.valley.hero
	hero.position = anica.position + Vector3(0,0,1.05)
	var pages := Personal.nearby(game.valley,game.story)
	check(pages.size() == 1 and pages[0].id == "anica" and pages[0].actor == anica,
		"Oferta se găsește la tarabă pe traseul normal")
	var original: Array = Regions.STORIES.anica
	var entry := Personal.entry("anica")
	check(entry[0] == NAME and entry[2] == original[2] and entry[3] == original[3]
		and entry[4] == original[4], "Vorbitor, replici și opțiuni păstrate")
	check(entry[1] == "Ștergarul cu două rânduri de cârpeli", "Indiciul folosește ștergarul modelat")
	var spoken := []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == NAME: spoken.append(words))
	check(spoken == [original[2],original[3][1],original[4][1]], "Perechile de voce sunt păstrate")

	var voiced := 0
	for words in spoken:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, anica, true)
		check(game.voice.stream is AudioStreamOggVorbis, "Vocea canonică se decodează")
		voiced += 1
	print("anica: %d din %d replici personale în banca locală" % [voiced, spoken.size()])

	game.story.data.erase(Personal.STATE)
	key(game, KEY_H)
	check(game.mode == "personal" and displays(game, original[2]), "H și textul din salvare veche")
	key(game, KEY_ESCAPE)
	check(game.mode == "walk" and not game.story.data.has(Personal.STATE), "Esc nu scrie")
	check(game.valley.conversation.actor == null, "Esc redă camera")
	var canonical_bells: Dictionary = game.story.data.bells.duplicate(true)
	var canonical_decisions: Dictionary = game.story.data.decisions.duplicate(true)
	for choice in [0,1]:
		game.story.data[Personal.STATE] = "date vechi greșite" if choice == 0 else {"anica":2}
		key(game, KEY_H)
		check(game.personal_actions.size() == 2, "Două alegeri din date vechi sau greșite")
		if choice == 0: key(game, KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[3+choice][1]), "Replica originală precedă observația")
		key(game, KEY_ENTER)
		check(displays(game, Personal.observation("anica",choice)), "Observația ramurii este afișată")
		check(game.story.data.bells == canonical_bells and game.story.data.decisions == canonical_decisions,
			"Alegerea personală nu scrie starea questului")
		key(game, KEY_ESCAPE)
		var resumed := Game.Journey.new()
		check(resumed.resume(SLOT) and Personal.answer(resumed.data,"anica") == choice, "Alegere reîncărcată")
		game.story.data = resumed.data
		key(game, KEY_H)
		check(game.personal_actions.size() == 1 and displays(game,original[3+choice][1]), "Revenirea nu redeschide decizia")
		key(game, KEY_ENTER)
		check(displays(game, Personal.observation("anica",choice)), "Observația revine pentru alegerea salvată")
		key(game, KEY_ESCAPE)
		check(not Personal.record(game.story.data,"anica",1-choice), "O alegere se scrie o singură dată")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("anica: %d verificări, %d erori" % [checks,failures])
	quit(1 if failures else 0)
