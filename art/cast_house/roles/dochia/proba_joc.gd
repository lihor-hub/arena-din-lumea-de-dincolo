extends SceneTree
## Copiază în proiectul privat care conține doar pachetul Dochia.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Stories = preload("res://atelier/portraits/valley.gd")
const SLOT := "user://dochia-proba.json"
const ID := "dochia"

var game := Game.new()
var failures := 0
var images := ""

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func shown(text: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == text: return true
	return false

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func page(id: String) -> Dictionary:
	for row in Personal.nearby(game.valley, game.story):
		if row.id == id: return row
	return {}

func open_personal() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	press(KEY_H)
	for i in pages.size():
		if pages[i].id == ID and pages.size()>1:
			press(KEY_1+i)
			return

func photo(name: String) -> void:
	if images.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(images.path_join(name + ".png")) == OK,"Cadru: " + name)

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty(): images = OS.get_cmdline_user_args()[0]
	seed(113)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	await process_frame
	var valley := game.valley
	var actor = valley.villagers.hamlet
	var original: Array = Stories.STORIES[ID]
	check(actor.id == "hamlet" and Personal.speaker_id(original[0]) == ID, "Identitatea exactă, fără aliasul Sandei.")
	for joint: Node3D in [actor.head, actor.torso, actor.hips, actor.elbows[0], actor.elbows[1]]:
		check(joint.has_node("CastHouseOverlay"), "Piesă vizuală montată pe articulația canonică.")
	check(is_instance_valid(actor.face_skin) and actor.face_skin.find_blend_shape_by_name("Blink")>=0
		and actor.face_skin.find_blend_shape_by_name("Gaze")>=0, "Clipitul și privirea rămân pe fața canonică.")
	check(actor.prop.get_parent() == actor.wrists[1], "Coșul nu își schimbă priza.")
	check(Personal.entry(ID)[1] != original[1] and Personal.entry(ID)[2] == original[2]
		and Personal.entry(ID)[3] == original[3] and Personal.entry(ID)[4] == original[4], "Doar indiciul se schimbă în portret.")
	var voiced := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == original[0]: voiced.append(words))
	check(voiced == [original[2],original[3][1],original[4][1]], "Trei perechi canonice de voce, nicio observație citită.")
	valley.hero.position = valley.ground.surface(actor.position+Vector3(.89,0,1.66))
	valley._navigate(false)
	game._update_personal_prompt()
	check(page(ID).get("actor") == actor and game.personal_button.visible,"Acces din cătun, în raza de interacțiune.")
	check(not page("sanda").is_empty() and page("sanda").get("actor") == null, "Sanda are ofertă separată, fără corpul Dochiei.")
	await photo("vale")
	var older := Journey.new()
	check(not older.data.has(Personal.STATE) and older.save(valley.hero.position,SLOT), "Salvare veche fără alegere personală.")
	check(game.story.resume(SLOT) and Personal.answer(game.story.data,ID)==-1, "Salvarea veche este compatibilă.")
	var before := game.story.data.duplicate(true)
	open_personal()
	check(shown(original[2]) and valley.conversation.actor == actor, "Portretul real și conflictul original.")
	await photo("portret")
	press(KEY_ESCAPE)
	check(game.mode=="walk" and game.story.data==before and valley.conversation.actor == null, "Esc nu înregistrează o alegere și închide camera.")
	for choice in [0,1]:
		game.story.data = before.duplicate(true)
		open_personal()
		press(KEY_1+choice)
		check(shown(original[3+choice][1]), "Replica alegerii %d." % choice)
		press(KEY_ENTER)
		var observation := Personal.observation(ID,choice)
		check(not observation.is_empty() and shown(observation), "Urmează consecința mută %d." % choice)
		check(game.ui.Title.get_multiline_string_size(observation,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Consecința încape în subtitlu.")
		await photo("alegerea-%d" % choice)
		press(KEY_ESCAPE)
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, ID)==choice, "Alegerea persistă în JSON.")
		check(not Personal.record(disk.data,ID,1-choice), "Nu se suprascrie alegerea memorată.")
		for k in disk.data:
			if k not in [Personal.STATE,"x","z"]:
				check(disk.data[k] == before[k], "Câmp canonic neschimbat: " + k)
		check(game.story.resume(SLOT),"Reîncărcarea în joc.")
		open_personal()
		check(shown(original[3+choice][1]), "Răspunsul memorat reapare la revenire.")
		press(KEY_ENTER)
		check(shown(observation),"Observația memorată reapare la revenire.")
		press(KEY_ESCAPE)
	valley.nearby = "hamlet"
	game._interact()
	check(game.mode=="dialogue" and shown(Game.DYERS.hamlet[1]) and valley.conversation.actor==actor,"Replica de tint rămâne a Dochiei.")
	game._learn_dye(Journey.DYES.hamlet)
	check(game.story.data.dyes & 1 and game.story.data.coat==4,"Deblocarea culorii jucătorului este intactă.")
	# Ruta de revenire folosește un substitut vizual, nu oferta separată de la urmă.
	game.story.data.bells.events["court.watch"] = 0
	var home_page := Journey.Bells.Home.page("valley.sanda",game.story.data)
	valley.conversation.begin(valley,home_page.speaker,"hamlet",true)
	var overlay := actor.head.get_node_or_null("CastHouseOverlay") as Node3D
	if valley.conversation.actor == actor and is_instance_valid(overlay) and overlay.is_visible_in_tree():
		print("Limită integrare: portretul Sandei la revenire arată stratul Dochiei.")
	valley.conversation.finish(valley)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("proba_joc dochia: %d erori" % failures)
	quit(1 if failures else 0)
