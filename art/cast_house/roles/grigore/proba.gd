extends SceneTree
## Rulare numai din copia privată a jocului asamblat.
const Game = preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const Vanilla = preload('res://atelier/portraits/valley.gd')
const Layers = preload('res://atelier/cast_house/layers.gd')
const SLOT := 'user://proba-casa-grigore.json'
const SPEAKER := 'Grigore, grămăticul'
var game := Game.new()
var errors := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func key(code: Key) -> void:
	for down in [true, false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.pressed = down
		root.push_input(input)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size * .5)
	for down in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.position = p
		input.global_position = p
		input.pressed = down
		root.push_input(input, true)

func shows(words: String) -> bool:
	for node in game.ui.page.get_children():
		if node is Label and node.text == words: return true
	return false

func move_to(p: Vector3) -> void:
	game.valley.hero.position = p
	game.valley._navigate(false)
	game._update_personal_prompt()

func run() -> void:
	DirAccess.remove_absolute(SLOT)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	valley.enter('toader')
	game._room()
	var actor = valley.residents[SPEAKER]
	var base: Array = Vanilla.STORIES.grigore
	var entry := Personal.entry('grigore')
	check(Personal.speaker_id(SPEAKER) == 'grigore' and actor.id == 'scribe', 'Identitatea din casa judelui.')
	check(entry[0] == base[0] and entry.slice(2) == base.slice(2), 'Nume, text, alegeri și replici nemodificate.')
	var words := []
	Personal.collect_voice_lines(func(speaker: String, line: String) -> void:
		if speaker == SPEAKER: words.append(line))
	for line in [base[2], base[3][1], base[4][1]]:
		check(line in words, 'Replica este în continuare în lista de voce.')
	var head_layer: Node3D = actor.head.get_node_or_null('CastHouseOverlay')
	var torso_layer: Node3D = actor.torso.get_node_or_null('CastHouseOverlay')
	check(is_instance_valid(head_layer) and is_instance_valid(torso_layer), 'Cele două piese apar fără montare manuală.')
	check(not valley.residents['Judele Toader'].has_meta(Layers.TAG), 'Piesele nu se montează pe jude.')
	check(actor.face_skin.find_blend_shape_by_name('Blink') >= 0 and actor.face_skin.find_blend_shape_by_name('Gaze') >= 0,
		'Fața canonică își păstrează canalele de expresie.')
	actor.set_process(false)
	actor.clock = .1
	actor.sway_seed = 4.3 - .38 * sin(.075)
	actor._process(0)
	check(actor.eyelids.get_blend_shape_value(0) > .85, 'Pleoapele canonice clipesc cu părul montat.')
	actor.sway_seed = 1.0
	actor.clock = 1.3
	actor._process(.05)
	check(actor.eyelids.get_blend_shape_value(0) < .02 and actor.gaze.length() > .001,
		'Pleoapele se redeschid și privirea se mișcă.')
	check(actor.head.get_node_or_null('CastHouseOverlay') == head_layer and is_instance_valid(actor.prop),
		'În gest se păstrează părul pe cap și sulul în mână.')
	actor.set_process(true)

	var fresh := Game.Journey.new()
	fresh.data.erase(Personal.STATE)
	check(fresh.save(valley.hero.position, SLOT) and game.story.resume(SLOT), 'Salvare veche fără personal_encounters.')
	for choice in [0, 1]:
		game.story.data.erase(Personal.STATE)
		move_to(actor.position + Vector3(0, 0, .9))
		var before := game.story.data.duplicate(true)
		key(KEY_H)
		check(game.mode == 'personal' and shows(entry[1]) and shows(base[2]), 'Indiciul și replica la apropiere + H.')
		key(KEY_ESCAPE)
		check(game.mode == 'room' and game.story.data == before, 'Esc lasă starea neschimbată.')
		key(KEY_H)
		if choice == 0:
			key(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		check(shows(base[3 + choice][1]), 'Răspunsul rostit original în ramura %d.' % choice)
		key(KEY_ENTER)
		check(shows(Personal.observation('grigore', choice)), 'Consecința mută în ramura %d.' % choice)
		var disk := Game.Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data, 'grigore') == choice, 'Alegerea persistă în salvare.')
		check(not Personal.record(disk.data, 'grigore', 1 - choice), 'A doua alegere nu suprascrie prima.')
		var after := game.story.data.duplicate(true)
		for k in [Personal.STATE, 'x', 'z']:
			after.erase(k)
			before.erase(k)
		check(before == after, 'Răbojul, questurile și economia rămân neschimbate.')
		key(KEY_ESCAPE)
		check(game.story.resume(SLOT), 'Campania reia salvarea din disc.')
		key(KEY_H)
		check(shows(base[3 + choice][1]), 'Revenirea nu redeschide lista de opțiuni.')
		key(KEY_ENTER)
		check(shows(Personal.observation('grigore', choice)), 'Revenirea își amintește observația potrivită.')
		key(KEY_ESCAPE)
	game.free()
	DirAccess.remove_absolute(SLOT)
	print('Grigore: %d erori.' % errors)
	quit(1 if errors else 0)
