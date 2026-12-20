extends SceneTree

const Game = preload("res://campaign.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Personal = Game.PersonalEncounters
const Catalog = preload("res://regions/catalog.gd")
const Region = preload("res://regions/region_space.gd")
const ValleyStories = preload("res://atelier/portraits/valley.gd")
const SPEAKER := "Petru, vânătorul"
const SLOT := "user://proba-petru.json"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var petru = valley.villagers.lodge
	rig(petru, "vale", true)
	check(not valley.villagers.manor.head.has_node("CastHouseOverlay"), "Stratul aparține vânătorului.")
	check(Personal.speaker_id(SPEAKER) == "petru"
		and Personal.speaker_id("Vânătorul Petru") == "petru"
		and Personal.speaker_id("Petru, tăietorul") == "petru_taietor", "Identități și aliasuri.")

	var page := Personal.scene("petru", "Vânătorul Petru", petru, "lodge")
	var original: Array = ValleyStories.STORIES.petru
	var actual := Personal.entry(page.id)
	check(actual[0] == original[0] and actual.slice(2) == original.slice(2)
		and actual[1] == "Săgeată scurtă, pană verde", "Vorbe și alegeri canonice sub același indiciu.")
	var portrait_clips := 0
	for words in [original[2], original[3][1], original[4][1]]:
		portrait_clips += int(game.voice.index.has(words.sha256_text()))
	print("Înregistrări existente pentru portretul lui Petru: %d din 3" % portrait_clips)
	var forest_words: String = Game.Journey.ForestTale.STEPS[1].words
	check(game.voice.index.has(forest_words.sha256_text()), "Banca și replica canonică din Codru sunt disponibile.")
	check(Personal.answer({}, "petru") == -1 and Personal.answer({Personal.STATE: {"petru": "0"}}, "petru") == -1,
		"Salvările vechi și valorile invalide permit alegerea.")
	game._personal_scene(page)
	game._personal_key(KEY_ESCAPE)
	check(Personal.answer(game.story.data, page.id) == -1, "Esc nu scrie în salvare.")
	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		game._personal_scene(page)
		check(displays(game, original[2]) and game.personal_actions.size() == 2, "Oferta de la casă.")
		if choice == 0:
			game._personal_key(KEY_1)
		else:
			game.personal_actions[1].pressed.emit()
		check(displays(game, original[3 + choice][1]), "Se afișează răspunsul rostit.")
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation(page.id, choice)), "Se afișează urmarea mută.")
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, Personal.speaker_id(SPEAKER)) == choice
			and not Personal.record(disk.data, "petru", 1 - choice), "Alegere unică, prezentă după încărcare.")
		game.story.data = disk.data
		game._personal_scene(page)
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation(page.id, choice)), "Urmarea se vede după încărcare.")
		game._close_personal()

	var state: Dictionary = game.story.data.duplicate(true)
	state.answers = [1, 0]
	state.bells.active = true
	for route in [
		["copper.petru", {}, {"copper.petru": 0}],
		["glass.cloister", {}, {"copper.petru": 0}],
		["beyond.threshold", {}, {"copper.petru": 0}],
		["beyond.home", {"beyond.vigil": 0}, {"copper.petru": 0, "glass.brothers": 0, "beyond.threshold": 0, "beyond.well": 0}],
		["beyond.vigil", {"beyond.vigil": 0}, {"copper.petru": 0, "glass.brothers": 0, "beyond.threshold": 0, "beyond.well": 0, "beyond.bell": 0}],
	]:
		probe_region(state, route)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Petru | portret, salvare, 5 ipostaze regionale | %d erori" % failures)
	quit(1 if failures else 0)

func probe_region(state: Dictionary, route: Array) -> void:
	var addr := Catalog.site_address(route[0])
	var stage := Region.new()
	root.add_child(stage)
	state.bells.merge({"region":addr[0],"floor":addr[1],"anchor":route[0],"events":route[1]}, true)
	stage.build(state)
	check(not stage.people.has(SPEAKER), "Petru lipsește fără condiția de la " + route[0])
	state.bells.events = route[2]
	stage.restore(state)
	var actor: Node3D = stage.people.get(SPEAKER)
	check(actor != null, "Petru apare la " + route[0])
	if actor:
		rig(actor, addr[0], addr[0] != "beyond")
		var gap: float = actor.position.distance_to(stage.point(route[0]))
		check(gap < 2.4, "Actorul a ajuns la %s: %.2f m." % [route[0], gap])
	stage.free()

func rig(actor, form: String, has_bow: bool) -> void:
	var layer_info: Array = actor.get_meta(Layers.TAG, ["", "", []])
	check(layer_info[0] == "petru" and layer_info[1] == form and layer_info[2].size() == 3,
		"Montaj pe articulații " + form)
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay")
		and actor.elbows[0].has_node("CastHouseOverlay"), "Cap, haină și manșetă.")
	check((actor.prop.get_child_count() > 0) == has_bow, "Recuzita canonică " + form)
	check(actor.torso.find_children("Foi*", "MeshInstance3D", true, false).size() == 1, "O singură haină.")
	var face: MeshInstance3D = actor.face_skin
	check(face.find_blend_shape_by_name("Blink") >= 0 and face.find_blend_shape_by_name("Gaze") >= 0,
		"Morfuri canonice.")
	actor.set_process(false)
	var jaw := 0.0
	var blink := 0.0
	var max_gaze := 0.0
	for frame in range(650):
		if frame == 0: actor.speak(true)
		if frame == 210: actor.speak(false)
		actor._process(1.0 / 120.0)
		jaw = maxf(jaw, face.get_blend_shape_value(0))
		blink = maxf(blink, actor.eyelids.get_blend_shape_value(0))
		max_gaze = maxf(max_gaze, actor.gaze.length())
	check(jaw > .45 and blink > .85 and max_gaze > .2, "Maxilar, clipit și privire active " + form)
