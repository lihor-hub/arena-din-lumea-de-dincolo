extends SceneTree

const Folk = preload('res://folk.gd')
const Tailor = preload('res://tailor.gd')
const Journey = preload('res://journey.gd')
const Layers = preload('res://atelier/cast_house/layers.gd')
const Personal = preload('res://atelier/portraits/encounters.gd')
const Canon = preload('res://atelier/portraits/valley.gd')
const SAVE := 'user://test-ileana-cast.json'
const ID := 'ileana'

var failed := 0

func _initialize() -> void:
	call_deferred('_run')

func check(condition: bool, message: String) -> void:
	if condition: return
	failed += 1
	push_error(message)

func _run() -> void:
	var row := Personal.entry(ID)
	check(row == Canon.STORIES[ID] and row[0] == 'Ileana Ielelor', 'Portretul și replicile rămân canonice.')
	check(Personal.outdoor_id('dance', '') == ID and Personal.speaker_id(row[0]) == ID, 'Două căi, o cheie.')
	var voiced := []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker == row[0]: voiced.append(words))
	check(voiced == [row[2], row[3][1], row[4][1]], 'Nota mută nu intră în banca de voci.')
	var legacy := Journey.new()
	check(not legacy.data.has(Personal.STATE) and legacy.save(Journey.SITES.dance, SAVE), 'Salvare veche fără cheie personală.')
	var journey := Journey.new()
	check(journey.resume(SAVE) and Personal.answer(journey.data, ID) == -1, 'Fișierul vechi rămâne eligibil.')
	for choice in [0,1]:
		journey.data = legacy.data.duplicate(true)
		check(Personal.record(journey.data, ID, choice), 'Alegerea %d se scrie.' % choice)
		check(not Personal.record(journey.data, ID, 1-choice), 'Nu se suprascrie alegerea.')
		check(Personal.follow_up(journey.data, ID, choice) == [row[3+choice][1]], 'Replica răspunsului rămâne aceeași.')
		check(not Personal.observation(ID, choice).is_empty() and Personal.observation(ID, choice) != Personal.observation(ID, 1-choice), 'Consecințele mute diferă.')
		var restored := Journey.new()
		check(journey.save(Journey.SITES.lake, SAVE) and restored.resume(SAVE), 'Scriere și reluare din slotul izolat.')
		check(Personal.answer(restored.data, Personal.outdoor_id('dance', '')) == choice, 'Alegerea este regăsită la lac.')
	DirAccess.remove_absolute(SAVE)

	var actor = Folk.new()
	root.add_child(actor)
	actor.build('dance')
	Tailor.fit(actor)
	actor.set_process(false)
	var face: MeshInstance3D = actor.face_skin
	var tint := face.get_surface_override_material(0)
	Layers.folk(actor, ID, 'vale')
	var mounted: Array = actor.get_meta(Layers.TAG, ['', '', []])[2]
	check(mounted.size() == 3, 'Cunună, eșarfă și foi, pe trei articulații.')
	var joints: Array = [actor.head, actor.torso, actor.hips]
	for obj in mounted:
		check(obj.get_parent() in joints and obj.transform == Transform3D.IDENTITY, 'Originea stratului coincide cu articulația.')
	check(actor.face_skin == face and face.get_surface_override_material(0) == tint and actor.aura.visible, 'Fața, nuanța și aura din rig rămân aceleași.')
	actor.position = Journey.SITES.dance
	var open := 0.0
	var gaze := 0.0
	var blink := 0.0
	actor.clock = 0.0
	for f in 300:
		if f == 150:
			actor.position = Journey.SITES.lake
			actor.listen_to(actor.eye_position()+Vector3(1,.05,2))
			actor.speak(true)
			actor.speech_open = .85
		actor._process(1.0/60)
		actor.head.get_node('AtelierExpressions')._process(1.0/60)
		blink = maxf(blink, actor.eyelids.get_blend_shape_value(0))
		gaze = maxf(gaze, actor.gaze.length())
		for i in face.get_blend_shape_count():
			if 'jaw' in str(face.mesh.get_blend_shape_name(i)).to_lower():
				open = maxf(open, face.get_blend_shape_value(i))
	check(blink > .9 and gaze > .1 and open > .1, 'Clipitul, privirea și vorbirea continuă pe rigul montat.')
	check(actor.get_meta(Layers.TAG)[2] == mounted, 'Straturile rămân pe actor la mutare.')
	print('ileana: montaj=%d clipit=%.2f privire=%.2f maxilar=%.2f erori=%d' % [mounted.size(),blink,gaze,open,failed])
	quit(int(failed != 0))
