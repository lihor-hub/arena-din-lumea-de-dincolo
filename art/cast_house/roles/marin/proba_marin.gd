extends SceneTree

const Game := preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const RegionStories := preload('res://atelier/portraits/regions.gd')
const NAME := 'Marin, băiatul de poartă'
const SLOT := 'user://test-marin.json'
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred('_run')

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var p := button.get_global_transform_with_canvas() * (button.size * .5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = down
		root.push_input(event, true)

func shown(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func offers_for() -> Array[Dictionary]:
	return Personal.nearby(game.valley, game.story)

func approach(actor: Node3D) -> bool:
	var valley := game.valley
	for radius in [1.32, .85, 1.65]:
		for i in 12:
			var spot := actor.position + actor.global_basis.z.normalized().rotated(Vector3.UP,i*TAU/12)*float(radius)
			if not valley.can_walk(spot): continue
			valley.hero.position = spot
			valley._navigate(false)
			game._update_personal_prompt()
			if offers_for().any(func(page: Dictionary) -> bool: return page.actor == actor): return true
	return false

func open() -> void:
	var offers := offers_for()
	key(KEY_H)
	if offers.size() > 1:
		for i in offers.size():
			if offers[i].id == 'marin': key(KEY_1+i)

func capture(folder: String, filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(filename)) == OK, 'Scrierea dovezii PNG.')

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var story := game.story
	story.data.eve = Journey.Midsummer.STEPS.size()
	story.data.q = Journey.Tale.STEPS.size()
	for step in Journey.Tale.STEPS:
		if step.has('boss'): story.data.gold += 25
	story.data.choices = {'9':1,'17':1,'19':0}
	story.data.decisions = {'15':1}
	check(story.start_bells(), 'Deblocarea traseului canonic.')
	for id in ['valley.wreath','valley.toader','valley.luca','valley.loom','valley.slate']:
		check(story.resolve_bell(id,0), 'Progres valid: '+id)
	check(story.travel_bells('market') == 'court.entry', 'Intrarea canonică la Poarta de Jos.')
	check(not Journey.Bells.available(story.data,'court.crier'), 'Porunca rămâne închisă înainte de străjer.')
	check(story.resolve_bell('court.guard',0) and Journey.Bells.available(story.data,'court.crier'),
		'Porunca se deschide prin condiția canonică.')
	valley.load_floor(story, 'court.entry')
	game._walk()
	var actor = valley.region.people.get(NAME)
	if actor == null:
		push_error('Marin lipsește din piața Târgului.')
		quit(1)
		return
	check(Personal.speaker_id(NAME) == 'marin', 'Numele de scenă trimite la cheia personală.')
	check(actor.id == 'court/'+NAME and actor.look.height == 1.51 and actor.look.prop == 'tally', 'Profilul, statura și obiectul original.')
	check(actor.head.has_node('CastHouseOverlay') and actor.torso.has_node('CastHouseOverlay')
		and actor.elbows[0].has_node('CastHouseOverlay') and not actor.elbows[1].has_node('CastHouseOverlay'), 'Toate piesele lui Marin, pe îmbinările corecte.')
	check(actor.grip_anchor.get_parent() == actor.wrists[1] and actor.authored_prop.get_parent() == actor.prop,
		'Tăblița rămâne pe priza și moverul original.')
	for neighbor in valley.region.people.values():
		if neighbor != actor: check(not neighbor.head.has_node('CastHouseOverlay'), 'Pachetul izolat nu modifică vecinii.')
	var drivers := ['Blink','Gaze','Jaw','Brow']
	for blend in drivers:
		check(actor.face_skin.find_blend_shape_by_name(blend) >= 0, 'Control de expresie: '+blend)
	actor.speak(true)
	actor.speech_open = .72
	actor._process(.20)
	check(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name('Jaw')) > .5,
		'Gura urmărește rostirea fără înlocuirea capului animat.')
	actor.speak(false)
	var blink_peak := 0.
	var gaze_peak := 0.
	for i in 155:
		actor._process(1./30.)
		actor.head.get_node('AtelierExpressions')._process(1./30.)
		blink_peak = maxf(blink_peak,actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name('Blink')))
		gaze_peak = maxf(gaze_peak,absf(actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name('Gaze'))))
	check(blink_peak > .75 and gaze_peak > .1, 'Clipitul și privirea rămân active la montaj.')
	check(approach(actor), 'Ofertă accesibilă prin apropiere.')
	var old: Array = RegionStories.STORIES.marin
	var entry := Personal.entry('marin')
	check(entry[0] == old[0] and entry[2] == old[2] and entry[3] == old[3] and entry[4] == old[4]
		and entry[1] != old[1], 'Numai indiciul se schimbă în portretul original.')
	var spoken: Array = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME: spoken.append(words))
	check(spoken == [old[2],old[3][1],old[4][1]], 'Exportul replicilor lui Marin rămâne identic.')
	story.data.erase(Personal.STATE)
	var old_disk := Journey.new()
	check(story.save(valley.hero.position,SLOT) and old_disk.resume(SLOT)
		and not old_disk.data.has(Personal.STATE) and Personal.answer(old_disk.data,'marin') == -1,
		'Salvarea veche fără câmpul opțional rămâne validă.')
	var damaged := {Personal.STATE:'date opționale invalide'}
	check(Personal.answer(damaged,'marin') == -1 and Personal.record(damaged,'marin',1),
		'Datele opționale invalide nu blochează oferta.')
	var before: Dictionary = story.data.duplicate(true)
	if not args.is_empty():
		var offset: Vector3 = valley.hero.position - actor.position
		valley.yaw = atan2(offset.x,offset.z) + .30
		valley.zoom = 3.80
		valley._update_camera(1.)
		await capture(args[0], 'in-joc.png')
	open()
	check(game.mode == 'personal' and shown(old[2]) and valley.conversation.actor == actor and shown(entry[1]),
		'Portretul și indiciul sunt accesibile cu tastatura.')
	if not args.is_empty(): await capture(args[0], 'la-poarta.png')
	key(KEY_ESCAPE)
	check(game.mode == 'walk' and valley.conversation.actor == null and game.story.data == before,
		'Esc revine la mers fără a scrie alegerea.')
	for choice in [0,1]:
		game.story.data = before.duplicate(true)
		open()
		if game.personal_actions.size() != 2:
			check(false, 'Ambele alegeri trebuie afișate.')
			break
		if choice == 0: key(KEY_1)
		else: click(game.personal_actions[1])
		check(shown(old[3+choice][1]), 'Răspunsul rostit canonic: '+str(choice))
		key(KEY_ENTER)
		var observation := Personal.observation('marin',choice)
		check(not observation.is_empty() and shown(observation) and observation not in spoken, 'Consecința ramurii este mută.')
		if not args.is_empty(): await capture(args[0], 'alegerea-%d.png'%choice)
		var disk := Journey.new()
		check(disk.resume(SLOT) and Personal.answer(disk.data,'marin') == choice, 'Alegerea persistă după citirea salvării.')
		for field in ['choices','decisions','bells']:
			check(disk.data[field] == before[field], 'Neschimbat în salvare: '+field)
		check(not Personal.record(disk.data,'marin',1-choice), 'Răspunsul nu se poate suprascrie.')
		key(KEY_ESCAPE)
		game.story.data = disk.data
		open()
		check(shown(old[3+choice][1]) and game.personal_actions.size() == 1, 'Revenirea nu redeschide cele două alegeri.')
		key(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print('proba_marin: %d erori.'%failures)
	quit(int(failures != 0))
