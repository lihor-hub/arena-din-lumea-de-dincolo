extends SceneTree
## Copiază în proiectul privat care include rolul. Rulează cu --script res://proba.gd.
const Game = preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const VoiceRows = preload('res://atelier/portraits/valley.gd')

class ProbeGame extends Game:
	func _sync_mouse(_capture := false, _reset := false) -> void:
		pass # Proba nu cere capturarea cursorului X11.

var game := ProbeGame.new()
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func displays(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func page_for_mihai() -> Dictionary:
	for page in Personal.nearby(game.valley,game.story):
		if page.id == 'mihai': return page
	return {}

func _run() -> void:
	var slot := 'user://test-casa-mihai-%d.json' % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	game.slot = slot
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var legend := valley.legend
	var mihai := legend.mihai
	mihai.set_process(false)
	var sockets: Array[Node3D] = [mihai.head,mihai.ankles[0],mihai.ankles[1]]
	var models: Array[Node3D] = []
	for socket in sockets:
		var obj := socket.get_node_or_null('CastHouseOverlay') as Node3D
		check(obj != null and not obj.find_children('*','MeshInstance3D',true,false).is_empty(),
			'Piesa Mihai trebuie montată de Vale, nu de probă.')
		if obj:
			check(obj.transform == Transform3D.IDENTITY, 'Originea GLB trebuie să fie articulația.')
			models.append(obj)
	check(models.size() == 3 and not valley.villagers.child.head.has_node('CastHouseOverlay'),
		'Piesele îi aparțin numai lui Mihai.')
	var face := mihai.face_skin
	var story := game.story
	story.data.eve = Game.Journey.Midsummer.STEPS.size()
	for step in 9:
		story.advance_forest(story.forest_task().get('correct',0))
	valley.set_task(story)
	valley.hero.position = mihai.position + Vector3(0,0,1.3)
	check(mihai.visible and mihai.rotation.z < -1 and page_for_mihai().is_empty(),
		'La lac se vede copilul adormit, fără oferta de la cabană.')
	story.advance_forest(0)
	valley.set_task(story)
	for step in 90:
		legend.follow(legend.shore + Vector3.RIGHT * .06 * step,1.0/60)
		mihai._joints(0.0)
	check(legend.escort and mihai.walking and legend.stride > 0 and page_for_mihai().is_empty(),
		'Escorta și refuzul ofertei în mers.')
	for i in models.size():
		check(models[i].get_parent() == sockets[i], 'Piesele urmează articulațiile în escortă.')
	var feet: Array[Vector3] = []
	for sole in mihai.soles: feet.append(sole.global_position)
	check(feet.size() == 4 and mihai.face_skin == face and face.find_blend_shape_by_name('Blink') >= 0,
		'Rămân patru repere ale tălpilor și fața animată de joc.')
	# Aceeași poză, fără straturi: montajul nu schimbă niciun reper al tălpii.
	for model in models: model.hide()
	mihai._joints(0.0)
	for i in feet.size(): check(mihai.soles[i].global_position.is_equal_approx(feet[i]), 'Contactul este canonic.')
	for model in models: model.show()
	story.advance_forest(0)
	valley.set_task(story)
	valley.hero.position = mihai.position + Vector3(0,0,1.3)
	var page := page_for_mihai()
	if page.is_empty():
		for delta in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			valley.hero.position = mihai.position + delta * 1.15
			page = page_for_mihai()
			if not page.is_empty(): break
	check(not page.is_empty(), 'Pragul cabanei deschide oferta reală.')
	if not page.is_empty():
		check(page.actor == mihai and page.speaker == 'Mihai' and Personal.speaker_id('Mihai') == 'mihai',
			'Actorul, vorbitorul și cheia unică de salvare.')
		var original: Array = VoiceRows.STORIES.mihai
		check(Personal.entry('mihai') == original, 'Titlul, vocile și ambele opțiuni rămân canonice.')
		for choice in [0,1]:
			story.data.erase(Personal.STATE)
			var old := story.data.duplicate(true)
			game._personal_scene(page)
			check(displays(original[2]), 'Replica inițială canonică.')
			game._personal_key(KEY_ESCAPE)
			check(story.data == old, 'Esc nu alege și nu schimbă progresul.')
			game._personal_scene(page)
			game._personal_key(KEY_1 + choice)
			check(displays(original[3+choice][1]), 'Alegerea afișează întâi replica sa canonică.')
			game._personal_key(KEY_ENTER)
			var after := Personal.observation('mihai',choice)
			check(not after.is_empty() and displays(after), 'Apoi apare urmarea mută a nodului.')
			check(not Personal.record(story.data,'mihai',1-choice), 'Alegerea nu poate fi suprascrisă.')
			var disk := Game.Journey.new()
			check(disk.resume(slot) and Personal.answer(disk.data,'mihai') == choice,
				'Încărcarea din JSON păstrează alegerea sub cheia Mihai.')
			story.data = disk.data
			game._personal_scene(page)
			check(displays(original[3+choice][1]), 'Redeschiderea folosește răspunsul salvat.')
			game._personal_key(KEY_ENTER)
			check(displays(after), 'Urmarea revine după reîncărcare.')
			check(game.ui.Title.get_multiline_string_size(after,HORIZONTAL_ALIGNMENT_LEFT,911,22).y <= 114,
				'Observația încape în subtitrare.')
			if not args.is_empty() and DisplayServer.get_name() != 'headless':
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png(args[0].path_join('cabana-%d.png'%choice)) == OK,
					'Captura pentru cabană poate fi salvată.')
			game._personal_key(KEY_ESCAPE)
	DirAccess.remove_absolute(slot)
	game.free()
	print('Casa/Mihai: %d erori.' % failures)
	quit(int(failures > 0))
