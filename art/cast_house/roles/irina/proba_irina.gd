extends SceneTree

const Game = preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const Mountain = preload('res://mountain_tale.gd')
const Stories = preload('res://atelier/portraits/valley.gd')
const Visage = preload('res://visage.gd')
const SLOT := 'user://test-casa-irina.json'
var failures := 0

func _initialize() -> void:
	call_deferred('_run')

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func displays(game, words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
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
	var irina = valley.villagers.abbey
	var original: Array = Stories.STORIES.irina
	var adjusted := Personal.entry('irina')
	check(adjusted.size() == 5 and adjusted[0] == 'Stareța Irina' and adjusted[2] == original[2]
		and adjusted[3] == original[3] and adjusted[4] == original[4], 'Intrarea și vocile rămân canonice.')
	check(adjusted[1] == 'Nodul alb de la marginea vălului' and Personal.speaker_id(adjusted[0]) == 'irina'
		and Personal.outdoor_id('abbey', adjusted[0]) == 'irina', 'Indiciul și aliasul au aceeași cheie.')
	check(irina.head.has_node('CastHouseOverlay') and irina.torso.has_node('CastHouseOverlay')
		and not valley.villagers.hermit.head.has_node('CastHouseOverlay'), 'Straturile sunt montate numai pe Irina.')
	for channel in ['Blink','Gaze','LookUp','Brow','Round']:
		check(irina.face_skin.find_blend_shape_by_name(channel) >= 0, 'Canal canonic: ' + channel)
	var driver := irina.head.get_node('AtelierExpressions') as Visage.MorphDriver
	irina.eyelids.set_blend_shape_value(0, .5)
	irina.pupils[0].position.x = .0015
	irina.pupils[1].position.x = .0015
	irina._pose_mouth(.65, 1.0)
	driver._process(.016)
	for channel in ['Blink','Gaze','Round']:
		var idx: int = irina.face_skin.find_blend_shape_by_name(channel)
		check(idx >= 0 and not is_zero_approx(irina.face_skin.get_blend_shape_value(idx)), 'Canal animat: ' + channel)
	irina.eyelids.set_blend_shape_value(0, 0)
	for pupil in irina.pupils: pupil.position = Vector3.ZERO
	irina._pose_mouth(0, .5)
	driver._process(.016)
	var expected_voice: Array[String] = [original[2],original[3][1],original[4][1]]
	var actual_voice: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == 'Stareța Irina': actual_voice.append(words))
	check(actual_voice == expected_voice, 'Observațiile rămân mute; indexul replicilor nu se schimbă.')
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.mountain = 5
	valley.set_task(game.story)
	var task := game.story.mountain_task()
	check(task.get('speaker') == adjusted[0] and task.get('words') == Mountain.STEPS[5].words
		and task.get('choices') == Mountain.CHOICES, 'Alegerea bronzului rămâne distinctă de portret.')
	var offer := {}
	for angle in [0.0, .6, -.6, 1.3, -1.3]:
		valley.hero.position = valley.ground.surface(irina.position+Vector3(sin(angle),0,cos(angle))*1.65)
		for page in Personal.nearby(valley, game.story):
			if page.id == 'irina': offer = page
		if not offer.is_empty(): break
	check(offer.get('actor') == irina and offer.get('speaker') == adjusted[0], 'Oferta este găsită la pridvor.')
	if offer.is_empty(): offer = Personal.scene('irina', '', irina, 'abbey')
	game.story.data.erase(Personal.STATE)
	check(Personal.answer(game.story.data, 'irina') == -1, 'Salvările vechi păstrează ambele alegeri.')
	game.story.data[Personal.STATE] = {'irina': '1'}
	check(Personal.answer(game.story.data, 'irina') == -1, 'Valoarea opțională greșită este ignorată.')
	game.story.data.erase(Personal.STATE)
	game._personal_scene(offer)
	check(valley.conversation.actor == irina and displays(game, original[2]), 'Portretul folosește actorul de la mănăstire.')
	game._personal_key(KEY_ESCAPE)
	check(Personal.answer(game.story.data, 'irina') == -1 and valley.conversation.actor != irina, 'Esc iese fără scriere.')
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		game._personal_scene(offer)
		if choice == 0: game._personal_key(KEY_1)
		else: game.personal_actions[1].pressed.emit()
		check(displays(game, original[3+choice][1]), 'Răspunsul rostit apare înaintea observației.')
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation('irina',choice)), 'Observația corectă apare după continuare.')
		var save := Game.Journey.new()
		check(save.resume(SLOT) and Personal.answer(save.data, 'irina') == choice
			and save.data.mountain == 5 and save.data.bronze == game.story.data.bronze, 'Alegerea revine fără să atingă Fagul despicat.')
		check(not Personal.record(save.data, 'irina', 1-choice), 'Nu se poate suprascrie alegerea memorată.')
		game.story.data = save.data
		game._personal_scene(offer)
		game._personal_key(KEY_ENTER)
		check(displays(game, Personal.observation('irina',choice)), 'Consecința se vede și după încărcare.')
		game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print('proba_irina: %d erori.' % failures)
	quit(1 if failures else 0)
