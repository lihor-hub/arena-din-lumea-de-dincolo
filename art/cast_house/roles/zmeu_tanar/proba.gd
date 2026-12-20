extends SceneTree
## Se copiază la tests/zmeu_tanar_test.gd în asamblarea privată.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const ValleyTexts = preload("res://atelier/portraits/valley.gd")
const Fighter = preload("res://fighter.gd")
const Enemies = preload("res://enemies.gd")
const SLOT := "user://zmeu-tanar-proba.json"
const ID := "zmeu_tanar"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func displays(game, words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func offers(game) -> Array[Dictionary]:
	return Personal.nearby(game.valley, game.story).filter(func(page): return page.id == ID)

func run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	valley.hero.position = Game.Journey.SITES.bridge + Vector3(0,0,.7)
	game.story.data.q = 1
	valley.set_task(game.story)
	check(offers(game).is_empty() and not valley.ground.has_node("CastHouseTraces/" + ID), "Podul nu are urmă înainte de prag.")
	game.story.data.q = 2
	game.story.data.gold = 25 # Recompensa canonică pentru duelul de la pod.
	valley.set_task(game.story)
	var trace: Node3D = valley.ground.get_node_or_null("CastHouseTraces/" + ID)
	var pages := offers(game)
	check(trace != null and trace.position.is_equal_approx(Game.Journey.SITES.bridge), "Urma se montează la ancora podului.")
	check(pages.size() == 1 and not pages[0].actor, "O singură ofertă fără actor, pe pod.")
	valley.set_task(game.story)
	check(is_instance_valid(trace) and trace == valley.ground.get_node_or_null("CastHouseTraces/" + ID), "Revenirea nu dublează urma.")
	var original: Array = ValleyTexts.STORIES[ID]
	var row := Personal.entry(ID)
	var page := Personal.scene(ID)
	check(Personal.speaker_id(original[0]) == ID and row[0] == original[0]
		and row.slice(2) == original.slice(2), "Aceeași cheie, același nume, texte rostite și alegeri.")
	check(Personal.answer(game.story.data, ID) == -1, "Salvarea veche nu impune alegerea.")
	var initial := game.story.data.duplicate(true)
	var saved := FileAccess.get_file_as_bytes(SLOT)
	game._personal_scene(page)
	check(displays(game, row[1]) and displays(game, original[2]), "Indiciul și replica originală apar pe portret.")
	game._personal_key(KEY_ESCAPE)
	check(game.story.data == initial and FileAccess.get_file_as_bytes(SLOT) == saved, "Esc nu înregistrează o alegere.")
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		game._personal_scene(page)
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[3+choice][1]), "Replica aleasă rămâne canonică.")
		game._personal_key(KEY_ENTER)
		var words := Personal.observation(ID, choice)
		check(not words.is_empty() and displays(game, words)
			and not displays(game, Personal.observation(ID, 1-choice)), "Observația potrivită se afișează numai după replica aleasă.")
		check(game.ui.Title.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114, "Observația încape în subtitlu.")
		game._close_personal()
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, ID) == choice and disk.data.q == 2, "Alegerea persistă fără să avanseze questul.")
		check(not Personal.record(disk.data, ID, 1-choice), "Salvarea nu poate înlocui alegerea.")
		game.story.data = disk.data
		game._personal_scene(page, 1)
		check(displays(game, words), "Observația revine după reîncărcare.")
		game._close_personal()
	game.story.data.q = 1
	valley.set_task(game.story)
	check(not is_instance_valid(trace), "Urma dispare sub prag, chiar cu răspuns în salvare.")
	game.free()
	DirAccess.remove_absolute(SLOT)

	var foe := Fighter.new()
	root.add_child(foe)
	foe.build(true)
	var head: Node3D = foe.head.get_child(0)
	var before := []
	for pose in [["ready",0,0.0],["swing",foe.COMMITTED,.44],["swing",foe.COMMITTED,.58]]:
		foe.state = pose[0]
		foe.attack = pose[1]
		foe.clock = pose[2]
		foe.pose(0.0)
		before.append([foe.hurt.duplicate(),foe.edge.duplicate(),foe.sword.global_transform])
	Enemies.dress(foe,0,null)
	var face: Node3D = foe.head.get_node_or_null("CastHouseOverlay")
	check(is_instance_valid(face) and head.visible and foe.scarf.visible
		and foe.chest.has_node("CastHouseOverlay"), "Piesele noi nu înlocuiesc chipul, articulațiile sau eșarfa.")
	var j := 0
	for pose in [["ready",0,0.0],["swing",foe.COMMITTED,.44],["swing",foe.COMMITTED,.58]]:
		foe.state = pose[0]
		foe.attack = pose[1]
		foe.clock = pose[2]
		foe.pose(0.0)
		check(foe.hurt == before[j][0] and foe.edge == before[j][1]
			and foe.sword.global_transform.is_equal_approx(before[j][2]), "Contactele și priza nu se schimbă în poză.")
		j += 1
	Enemies.dress(foe,1,null)
	check(not is_instance_valid(face) and not foe.chest.has_node("CastHouseOverlay"), "Strigoiul nu moștenește piesele.")
	foe.free()
	print("zmeu_tanar: %d erori" % failures)
	quit(int(failures > 0))
