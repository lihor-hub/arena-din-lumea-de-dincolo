extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Copper = preload("res://regions/copper/people.gd")
const CopperStory = preload("res://regions/copper/story.gd")
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const NAME := "Tudora, luntrașa"
const ID := "tudora"
const SLOT := "user://test-tudora.json"

var game := Game.new()
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(test: bool, message: String) -> void:
	if not test:
		failed += 1
		push_error(message)

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func text_visible(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func approach(actor: Node3D) -> Dictionary:
	for radius in [.75, 1.35, 2.4]:
		for i in 12:
			var pos: Vector3 = actor.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12) * float(radius)
			if not game.valley.can_walk(pos): continue
			game.valley.hero.position = pos
			game.valley._navigate(false)
			game._update_personal_prompt()
			var offers := Personal.nearby(game.valley, game.story)
			for idx in offers.size():
				if offers[idx].id == ID: return {"offer": offers[idx], "index": idx, "count": offers.size()}
	return {}

func open_at(found: Dictionary) -> void:
	press(KEY_H)
	if found.count > 1: press(KEY_1 + found.index)

func at(events: Dictionary, station: String) -> Node3D:
	game.story.data.bells.events = events
	var region = game.valley.region
	region.restore(game.story.data)
	var man = region.people[NAME]
	check(Copper.cast(game.story.data)[NAME][1] == station, "Stația " + station)
	for socket in [man.head, man.torso, man.hips]:
		check(socket.has_node("CastHouseOverlay"), "Piesă montată la " + station)
	check(man.tool == "shuttle" and man.prop.get_parent() == man.grip
		and man.grip.get_parent() == man.wrists[1], "Ierarhia de prindere canonică")
	for shape in ["Jaw", "Blink", "Gaze", "LookUp", "Brow", "Round"]:
		check(man.face_skin.find_blend_shape_by_name(shape) >= 0, "Control facial " + shape)
	return man

func probează_mișcarea() -> void:
	var martor = Copper.create_actor(NAME, {})
	var echipat = Copper.create_actor(NAME, {})
	for actor in [martor, echipat]:
		root.add_child(actor)
		actor.set_process(false)
	var layer := preload("res://atelier/cast_house/layers.gd")
	layer.folk(echipat, ID, "copper")
	var maxim := Vector4.ZERO
	for cadru in range(1080):
		for actor in [martor, echipat]:
			if cadru == 600:
				actor.listen_to(Vector3(.5, 1.68, 1.6))
				actor.speak(true)
			if cadru >= 600:
				actor.speech_open = .72 if cadru % 40 < 25 else .0
			actor._process(1.0 / 120.0)
			actor.head.get_node("AtelierExpressions")._process(1.0 / 120.0)
		var distanță: float = echipat.grip.global_position.distance_to(martor.grip.global_position)
		distanță += echipat.touch.global_position.distance_to(martor.touch.global_position)
		for index in 4:
			distanță += echipat.soles[index].global_position.distance_to(martor.soles[index].global_position)
		check(distanță < .000001, "Prinderea și tălpile sunt identice la cadrul %s" % cadru)
		for index in 4:
			var canal: String = ["Blink", "Gaze", "Jaw", "Brow"][index]
			var id_canal: int = echipat.face_skin.find_blend_shape_by_name(canal)
			var valoare: float = echipat.face_skin.get_blend_shape_value(id_canal)
			maxim[index] = maxf(maxim[index], absf(valoare))
			check(is_equal_approx(valoare, martor.face_skin.get_blend_shape_value(id_canal)),
				"Expresie %s identică la cadrul %s" % [canal, cadru])
	check(maxim.x > .8 and maxim.y > .05 and maxim.z > .4 and maxim.w > .1,
		"Clipitul, privirea, gura și sprânceana au lucrat")
	echipat.free()
	martor.free()

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	probează_mișcarea()
	var old := Journey.new()
	old.data.erase(Personal.STATE)
	old.data.eve = Journey.Midsummer.STEPS.size()
	check(old.save(game.valley.hero.position, SLOT) and game.story.resume(SLOT), "Salvare veche încărcată")
	check(Personal.answer(game.story.data, ID) == -1, "Salvare veche fără răspuns")
	game.story.data.bells.merge({"region":"copper","floor":"foundry","active":true,"tracking":true}, true)
	game.valley.load_floor(game.story, "copper.entry")
	game._walk()

	var casturi := [
		[{}, "copper.workers"],
		[{"copper.sluice":0, "copper.ilinca":0}, "copper.workers"],
		[{"copper.sluice":0, "copper.tudora":0}, "copper.silt"],
		[{"copper.sluice":1, "copper.tudora":0}, "copper.silt"],
		[{"copper.sluice":0, "copper.convoy":1, "copper.guardian":0, "copper.forge":0}, "copper.workers"],
	]
	for row in casturi:
		var actor := at(row[0], row[1])
		check(not approach(actor).is_empty(), "Apropiere și vizibilitate la " + row[1])
	var row: Array = Original.STORIES[ID]
	check(Personal.speaker_id(NAME) == ID and Personal.entry(ID)[2] == row[2]
		and Personal.entry(ID)[3] == row[3] and Personal.entry(ID)[4] == row[4], "Vocea, textul și opțiunile canonice")
	var voce := {}
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == NAME: voce[words] = true)
	check(voce.has(row[2]) and voce.has(row[3][1]) and voce.has(row[4][1]), "Intrări în catalogul vocal")
	for words: String in [row[2], row[3][1], row[4][1]]:
		check(game.voice.index.has(words.sha256_text()), "Replica este prezentă în banca vocală")
		if game.voice.index.has(words.sha256_text()):
			game.voice.prepare(words, null, true)
			check(game.voice.stream != null and not game.voice.envelope.is_empty(),
				"Fluxul Ogg și anvelopa replicii sunt lizibile")
	game.voice.clear()
	for i in [0, 1]:
		var observation := Personal.observation(ID, i)
		check(not game.voice.index.has(observation.sha256_text()), "Observația rămâne mută")
		check(game.ui.Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
			"Observația încape în caseta portretului")
	game.story.data[Personal.STATE] = {ID: "1"}
	check(Personal.answer(game.story.data, ID) == -1, "Date opționale de tip eronat")
	for opt in [0, 1]:
		game.story.data = Fixture.save({"fate": "sluice" if opt == 0 else "bell"})
		check(CopperStory.ready(game.story.data, "copper.tudora"), "Mărturia de la pridvor e disponibilă")
		game.story.data.bells.events["copper.tudora"] = 0
		check(Journey.valid(game.story.data), "Fișă de progres validă")
		var actor := at(game.story.data.bells.events, "copper.silt")
		var found := approach(actor)
		check(not found.is_empty(), "Întâlnire la ogorul mâlit")
		if found.is_empty(): continue
		var quest: Dictionary = game.story.data.bells.events.duplicate(true)
		game.story.data.erase(Personal.STATE)
		open_at(found)
		check(game.mode == "personal" and text_visible(Personal.entry(ID)[1]) and text_visible(row[2]), "Titlu și început")
		press(KEY_ESCAPE)
		check(game.mode == "walk" and Personal.answer(game.story.data, ID) == -1, "Esc fără scriere")
		open_at(found)
		if opt == 0:
			press(KEY_1)
		else:
			var target: Button = game.personal_actions[1]
			var p := target.get_global_transform_with_canvas() * (target.size * .5)
			var motion := InputEventMouseMotion.new()
			motion.position = p
			motion.global_position = p
			root.push_input(motion, true)
			for down in [true, false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = p
				click.global_position = p
				click.pressed = down
				root.push_input(click, true)
		check(text_visible(row[3+opt][1]), "Replica originală pentru alegerea %s" % opt)
		press(KEY_ENTER)
		check(text_visible(Personal.observation(ID, opt)), "Observația pentru alegerea %s" % opt)
		check(not Personal.record(game.story.data, ID, 1-opt), "Alegere persistentă o singură dată")
		check(game.story.data.bells.events == quest, "Nicio schimbare în evenimentele regiunii")
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, ID) == opt, "Reluare pentru alegerea %s" % opt)
		press(KEY_ESCAPE)
		game.story.data[Personal.STATE] = disk.data.get(Personal.STATE, {})
		open_at(found)
		check(text_visible(row[3+opt][1]), "Prima replică după revenire")
		press(KEY_ENTER)
		check(text_visible(Personal.observation(ID, opt)), "Consecința după revenire")
		press(KEY_ESCAPE)
	game.free()
	DirAccess.remove_absolute(SLOT)
	print("Tudora: %s erori, 5 stări regionale, H/Esc, tastă și clic, reluare 0/1." % failed)
	quit(1 if failed else 0)
