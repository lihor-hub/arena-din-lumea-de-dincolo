extends SceneTree
## Copiază în tests/ din copia privată asamblată. Rulează cu --headless și XDG izolat.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://stana-proba-cast-house.json"
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func visible_text(game: Node, words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var actor = valley.villagers.sheep
	check(actor.id == "sheep" and actor.head.has_node("CastHouseOverlay")
		and actor.torso.has_node("CastHouseOverlay"), "Stana: două piese montate la stână")
	check(not valley.villagers.shrine.head.has_node("CastHouseOverlay"), "Ana nu poartă basmaua Stanei")
	for label in ["Blink", "Gaze", "LookUp", "Brow", "Jaw", "Round"]:
		check(actor.face_skin.find_blend_shape_by_name(label) >= 0, "Control expresiv canonic: " + label)
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	valley.set_task(game.story)
	valley.hero.position = valley.ground.surface(actor.position + Vector3(-.14,0,1.65))
	var canon: Array = Canon.STORIES.stana
	var page := Personal.scene("stana", "", actor, "sheep")
	var offered := false
	for candidate in Personal.nearby(valley, game.story):
		if candidate.id == page.id and candidate.actor == actor:
			offered = true
			break
	check(offered and page.speaker == canon[0], "Stana este oferta de lângă stână, nu un alias")
	check(Personal.entry(page.id).slice(2) == canon.slice(2), "Replica și alegerile originale")
	game.story.data.erase(Personal.STATE)
	game._open_personal()
	check(game.mode == "personal" and visible_text(game, canon[2]), "Oferta deschide portretul Stanei")
	game._personal_key(KEY_ESCAPE)
	check(Personal.answer(game.story.data, page.id) == -1, "Esc nu înregistrează un răspuns în salvarea veche")
	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		game._personal_scene(page)
		check(visible_text(game, canon[2]), "Replica de intrare")
		check(visible_text(game, Personal.entry(page.id)[1]), "Indiciul vizual din portret")
		game._personal_key(KEY_1 + choice)
		check(visible_text(game, canon[3 + choice][1]), "Răspunsul rostit original")
		game._personal_key(KEY_ENTER)
		var after := Personal.observation(page.id, choice)
		check(not after.is_empty() and visible_text(game, after), "Observația mută a ramurii")
		game._personal_key(KEY_ESCAPE)
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, page.id) == choice, "Decizia e memorată sub stana")
		game.story.data = disk.data
		game._personal_scene(page)
		game._personal_key(KEY_ENTER)
		check(visible_text(game, after), "Observația corectă și după reîncărcare")
		check(not Personal.record(disk.data, page.id, 1 - choice), "Un răspuns dat nu se schimbă")
		game._personal_key(KEY_ESCAPE)
	game.free()
	DirAccess.remove_absolute(SLOT)
	print("stana: %d erori" % errors)
	quit(1 if errors else 0)
