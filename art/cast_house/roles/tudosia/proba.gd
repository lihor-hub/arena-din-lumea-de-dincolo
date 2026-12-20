extends 'res://tests/portraits_test.gd'
## Copiază în tests/tudosia_test.gd din proba privată asamblată.
const ID := 'tudosia'
const NAME := 'Femeia cu fusul'
const PRIVATE_SLOT := 'user://test-tudosia.json'
const Before = preload('res://atelier/portraits/regions.gd')

func run() -> void:
	game.slot = PRIVATE_SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	# Stare eligibilă la intrarea în târg, fără cheia opțională a portretelor.
	var data := game.story.data
	data.merge({'eve':Journey.Midsummer.STEPS.size(), 'q':Journey.Tale.STEPS.size(),
		'vow':-1, 'choices':{'9':0,'17':0,'19':0}},true)
	for step in Journey.Tale.STEPS:
		if step.has('boss'): data.gold+=25
	game.story.start_bells()
	for id in ['valley.wreath','valley.toader','valley.loom','valley.luca','valley.slate']:
		check(game.story.resolve_bell(id,0),'eveniment de intrare: '+id)
	check(game.story.travel_bells('market')=='court.entry','traseul canonic deschide Târgul')
	check(Journey.valid(data.duplicate(true)),'starea poate fi reîncărcată')
	valley.load_floor(game.story,'court.entry')
	game._walk()
	if not check(valley.region.people.has(NAME),'actor la piață'):
		game.free()
		quit(1)
		return
	var actor = valley.region.people[NAME]
	var page := Personal.scene(ID, '', actor)
	check(Personal.speaker_id(NAME)==ID and Personal.speaker_id('Tudosia').is_empty() and page.speaker==NAME,'cheie și nume canonice, fără alias nou')
	for joint in [actor.head, actor.hips, actor.elbows[0]]:
		check(joint.has_node('CastHouseOverlay'),'piesa se montează pe articulația canonică')
	check(not actor.wrists[1].has_node('CastHouseOverlay') and actor.prop.get_parent()==actor.grip_anchor,'priza fusului nu este înlocuită')
	for morph in ['Blink','Gaze']:
		check(actor.face_skin.find_blend_shape_by_name(morph)>=0,'blend shape păstrat: '+morph)
	var vochita = valley.region.people.get('Vochița')
	if vochita: check(not vochita.head.has_node('CastHouseOverlay'),'Vochița nu moștenește basmaua')
	var original: Array = Before.STORIES[ID]
	var updated := Personal.entry(ID)
	check(original[1]!=updated[1] and [updated[0],updated[2],updated[3],updated[4]]==[original[0],original[2],original[3],original[4]],'numai titlul a fost schimbat')
	var voices := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker==NAME: voices.append(words))
	for words in [original[2],original[3][1],original[4][1]]:
		check(voices.has(words),'pereche canonică de voce')
	check(can_approach(ID,actor.position),'oferta se găsește la apropiere în joc')
	var before := game.story.data.duplicate(true)
	press(KEY_H)
	select_person(ID)
	check(game.mode=='personal' and displays(original[2]),'deschidere cu H și replica de intrare')
	press(KEY_ESCAPE)
	check(game.mode=='walk' and game.story.data==before,'Esc nu scrie și revine în piață')
	for choice in [0,1]:
		game.story.data.erase(Personal.STATE)
		check(can_approach(ID,actor.position),'revenire la stație')
		press(KEY_H)
		select_person(ID)
		await process_frame
		if choice==0 and game.personal_actions.size()==2: click(game.personal_actions[0])
		else: press(KEY_2)
		check(displays(original[3+choice][1]),'răspuns original %d'%choice)
		press(KEY_ENTER)
		var words := Personal.observation(ID,choice)
		check(not words.is_empty() and displays(words) and not voices.has(words),'observație vizibilă și mută %d'%choice)
		var disk := Journey.new()
		check(disk.resume(PRIVATE_SLOT) and Personal.answer(disk.data,ID)==choice,'alegere persistentă %d'%choice)
		check(not Personal.record(disk.data,ID,1-choice),'a doua alegere nu suprascrie prima')
		check(Personal.follow_up(disk.data,'floarea',0).back()==Personal.CALLBACKS.floarea[choice+1],'ecoul Floarei urmează răspunsul salvat')
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(PRIVATE_SLOT)
	game.free()
	print('tudosia_test: %d erori'%failures)
	quit(1 if failures else 0)
