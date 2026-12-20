extends SceneTree
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Layers = preload("res://atelier/cast_house/layers.gd")
const Canon = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://test-radu.json"
var game := Game.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = down
		root.push_input(event, true)

func displays(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func approach(actor: Node3D) -> void:
	var target := actor.position + Vector3(0,0,1.25)
	game.valley.hero.position = target if game.valley.room else game.valley.ground.surface(target)
	game.valley._navigate(false)
	game._update_personal_prompt()

func select_radu() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	for i in pages.size():
		if pages[i].id == "radu" and pages.size()>1:
			press(KEY_1+i)
			return

func stand(q: int, arc: int) -> void:
	game.story.data.q = q
	game.story.data.arc = arc
	game.valley.set_task(game.story)

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var outside = valley.villagers.manor
	var outside_layers: Array = outside.get_meta(Layers.TAG)
	check(outside_layers.slice(0,2)==["radu","vale"] and outside_layers[2].size()==2,"Montaj în Vale")
	check(outside.head.has_node("CastHouseOverlay") and outside.torso.has_node("CastHouseOverlay"),"Articulațiile din Vale")
	check(not valley.villagers.costea.has_meta(Layers.TAG),"Costea separat")
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	stand(6,1)
	approach(outside)
	check(game.story.task().speaker=="Grăjdarul conacului" and not outside.visible,"Înlocuirea cu grăjdarul")
	check(not Personal.nearby(valley,game.story).any(func(p): return p.id=="radu"),"Radu nu oferă portret ascuns")
	stand(6,4)
	check(game.story.task().speaker=="Vătaful Costea" and not outside.visible,"Înlocuirea cu Costea")
	stand(6,5)
	game.story.data.gold = 50
	check(game.story.task().speaker=="Boierul Radu" and outside.visible,"Întoarcerea lui Radu")
	check(outside.get_meta(Layers.TAG)==outside_layers,"Instanțele se păstrează la reapariție")
	var row: Array = Canon.STORIES.radu
	var adapted := Personal.entry("radu")
	check(adapted[0]==row[0] and adapted.slice(2)==row.slice(2),"Vocea și opțiunile din canon")
	check(adapted[1]!=row[1],"Titlu înlocuit în registrul activ")
	var voiced := []
	Personal.collect_voice_lines(func(speaker,words):
		if speaker==row[0]: voiced.append(words))
	check(voiced.has(row[2]) and voiced.has(row[3][1]) and voiced.has(row[4][1]),"Exportul vocii folosește cuvintele canonice")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var bank := FileAccess.open(args[0], FileAccess.READ)
		if bank == null:
			push_error("Proba de voce cere un extras local al băncii.")
			quit(1)
			return
		game.voice.index = JSON.parse_string(bank.get_line())
		game.voice.start = bank.get_position()
		game.voice.bank = bank
	var available := 0
	for words: String in [row[2],row[3][1],row[4][1]]:
		if game.voice.index.has(words.sha256_text()):
			available += 1
			game.voice.prepare(words, outside, true)
			check(game.voice.stream != null,"Replică disponibilă decodificată")
	if not args.is_empty():
		check(available==3,"Toate replicile personale există în extras")
	print("radu_test: %d/3 replici personale în banca verificată." % available)
	game.voice.clear()
	var driver: Node = outside.head.get_node("AtelierExpressions")
	var blink: int = outside.face_skin.find_blend_shape_by_name("Blink")
	var gaze: int = outside.face_skin.find_blend_shape_by_name("Gaze")
	outside._pose_mouth(.65,.5)
	check(is_equal_approx(outside.face_skin.get_blend_shape_value(0),.65),"Deschiderea gurii pe chipul canonic")
	outside.pupils[0].position.x = .0014
	outside.pupils[1].position.x = .0014
	outside.eyelids.set_blend_shape_value(0,0.0)
	driver._process(0.0)
	check(is_equal_approx(outside.face_skin.get_blend_shape_value(gaze),.5),"Privire laterală transmisă plasei")
	outside.eyelids.set_blend_shape_value(0,1.0)
	driver._process(0.0)
	check(is_equal_approx(outside.face_skin.get_blend_shape_value(blink),1.0),"Clipit transmis plasei")
	for choice in [0,1]:
		check(not voiced.has(Personal.observation("radu",choice)),"Observația rămâne mută")
		game.story.data.erase(Personal.STATE)
		check(game.story.save(valley.hero.position,SLOT) and game.story.resume(SLOT),"Încărcare de salvare veche")
		var before := game.story.data.duplicate(true)
		approach(outside)
		if choice == 0:
			press(KEY_H)
		else:
			await process_frame
			click(game.personal_button)
		select_radu()
		check(game.mode=="personal" and displays(row[2]) and displays(adapted[1]),"Deschidere din Vale")
		press(KEY_ESCAPE)
		check(game.mode=="walk" and game.story.data==before,"Esc păstrează salvarea neatinsă")
		press(KEY_H)
		select_radu()
		press(KEY_1+choice)
		check(displays(row[3+choice][1]),"Răspuns canonic " + str(choice))
		press(KEY_ENTER)
		check(displays(Personal.observation("radu",choice)),"Consecința mută " + str(choice))
		press(KEY_ESCAPE)
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,"radu")==choice,"Alegere pe disc")
		check(not Personal.record(disk.data,"radu",1-choice),"Alegerea se scrie o singură dată")
		var actual := disk.data.duplicate(true)
		for key in [Personal.STATE,"x","z"]:
			before.erase(key)
			actual.erase(key)
		check(actual==before,"Starea misiunii și economia")
		valley.enter("manor")
		game._room()
		var inside = valley.residents["Boierul Radu"]
		var inside_layers: Array = inside.get_meta(Layers.TAG)
		check(inside_layers.slice(0,2)==["radu","interior"] and inside_layers[2].size()==2,"Montaj în sala conacului")
		check(inside.head.has_node("CastHouseOverlay") and inside.torso.has_node("CastHouseOverlay"),"Articulațiile din sală")
		check(inside.face_skin.find_blend_shape_by_name("Blink")>=0 and inside.face_skin.find_blend_shape_by_name("Gaze")>=0,"Clipit și privire pe chipul canonic")
		approach(inside)
		check(game.story.resume(SLOT),"Reîncărcare în sală")
		press(KEY_H)
		select_radu()
		check(game.mode=="personal" and displays(row[3+choice][1]),"Aceeași alegere în sală după reîncărcare")
		press(KEY_ENTER)
		check(displays(Personal.observation("radu",choice)),"Observația revine în sală")
		press(KEY_ESCAPE)
		check(game.mode=="room" and valley.room_id=="manor","Esc întoarce camera în sală")
		game._leave()
	var malformed := {Personal.STATE:"stricat"}
	check(Personal.answer(malformed,"radu")==-1 and Personal.record(malformed,"radu",1),"Câmp opțional deteriorat")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("radu_test: %d verificări, %d erori." % [checks,failures])
	quit(1 if failures else 0)
