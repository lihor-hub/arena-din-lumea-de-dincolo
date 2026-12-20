extends SceneTree
## Copiază în proiectul privat asamblat și rulează cu --headless --script res://proba.gd.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://cast-house-toader-proba.json"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func displays(game, words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func actor_checks(actor) -> void:
	for joint in [actor.head, actor.torso, actor.wrists[1]]:
		check(joint.has_node("CastHouseOverlay"), "Strat de autor absent pe articulație.")
	var expected_staff_basis := Basis.from_euler(Vector3(1.2,0,-.10))
	for active in [false,true]:
		actor.react(active)
		if active:
			actor.listen_to(actor.eye_position()+Vector3(1,.15,2))
			actor.speak(true)
		for k in 6:
			actor._process(.05)
			check(actor.prop.basis.is_equal_approx(expected_staff_basis), "Toiagul s-a rotit față de crestătură.")
			check(actor.prop.position.is_equal_approx(Vector3(0,-.03,0)), "Priza toiagului s-a deplasat.")
			check(is_instance_valid(actor.eyelids) and actor.face_skin.find_blend_shape_by_name("Gaze")>=0
				and actor.face_skin.find_blend_shape_by_name("Blink")>=0, "Control facial absent.")
	actor.end_listening()
	actor.speak(false)

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var actor = valley.villagers.toader
	actor_checks(actor)
	check(not valley.villagers.forge.head.has_node("CastHouseOverlay"), "Capul a trecut la alt actor în proba cu un singur rol.")
	check(Personal.speaker_id("Toader")=="toader" and Personal.speaker_id("Judele Toader")=="toader", "Alias necanonic.")
	check(Personal._outdoor_speaker("toader","toader",game.story)=="Judele Toader", "Numele de la început.")
	game.story.data.bells.active = true
	check(Personal._outdoor_speaker("toader","toader",game.story)=="Toader", "Numele de după activarea clopotelor.")
	game.story.data.bells.active = false
	var original: Array = Canon.STORIES.toader
	var entry := Personal.entry("toader")
	check(entry[0]==original[0] and entry[2]==original[2] and entry[3]==original[3] and entry[4]==original[4],
		"Cuvinte, alegeri sau nume înlocuite.")
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		var page := Personal.scene("toader","Judele Toader",actor,"toader")
		game._personal_scene(page)
		check(displays(game,entry[1]) and displays(game,original[2]), "Indiciul și replica nu se afișează.")
		game._personal_key(KEY_ESCAPE)
		check(Personal.answer(game.story.data,"toader")==-1, "Esc a înscris alegerea.")
		game._personal_scene(page)
		game._personal_key(KEY_1+choice)
		check(displays(game,original[choice+3][1]), "Replica de răspuns nu este cea canonică.")
		game._personal_key(KEY_ENTER)
		var note := Personal.observation("toader",choice)
		check(not note.is_empty() and displays(game,note), "Observația lipsește din ecran.")
		check(game.ui.Title.get_multiline_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Observația nu încape în caseta de dialog.")
		game._personal_key(KEY_ESCAPE)
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"toader")==choice, "Alegerea nu revine din salvare.")
		var again := Personal.scene(Personal.speaker_id("Toader"),"Toader",actor,"toader")
		game._personal_scene(again)
		check(displays(game,original[choice+3][1]) and not Personal.record(disk.data,again.id,1-choice),
			"Aliasul a pierdut ori a rescris alegerea.")
		game._personal_key(KEY_ESCAPE)
	valley.enter("toader")
	actor_checks(valley.residents["Judele Toader"])
	valley.leave(game.story)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("toader: %d erori" % failures)
	quit(int(failures > 0))
