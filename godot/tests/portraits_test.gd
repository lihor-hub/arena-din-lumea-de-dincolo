extends SceneTree
## Run in an isolated project with private XDG_DATA_HOME. Optional arg: exported voice lines.
const Game = preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const SLOT := 'user://test-personal-encounters.json'
const Voice = preload('res://voice.gd')
## Written out independently of voice-roles.json: every caption, alias or full name, must reach
## the one save record of the person it names. Sanda and Dochia are different people.
const RECORDS := {
	'Vătaful Costea':'costea', 'Costea':'costea', 'Judele Toader':'toader', 'Toader':'toader',
	'Fierarul Manea':'manea', 'Manea':'manea', 'Luca, ucenicul':'luca', 'Luca':'luca',
	'Străjerul Dinu':'dinu', 'Dinu':'dinu', 'Vânătorul Petru':'petru',
	'Omul fără nume':'achim', 'Paznicul stăvilarului':'lazar',
	'Sanda':'sanda', 'Dochia, țesătoarea':'dochia',
}

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		failures += 1
	return ok

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode=key
		event.pressed=down
		root.push_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size * .5)
	var motion := InputEventMouseMotion.new()
	motion.position=position
	motion.global_position=position
	root.push_input(motion,true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=position
		event.global_position=position
		event.pressed=down
		root.push_input(event,true)

func move_to(position: Vector3) -> void:
	game.valley.hero.position=position
	game.valley._navigate(false)
	game._update_personal_prompt()

func page_for(id: String) -> Dictionary:
	for page in Personal.nearby(game.valley,game.story):
		if page.id==id: return page
	return {}

func select_person(id: String) -> void:
	var pages := Personal.nearby(game.valley, game.story)
	for i in pages.size():
		if pages[i].id==id and pages.size()>1:
			press(KEY_1+i)
			return

func displays(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text==words: return true
	return false

func validate_content() -> void:
	var lines := {}
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		var pair := [speaker,words]
		check(not lines.has(pair), 'unique personal subtitle '+speaker)
		lines[pair]=true)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var bank: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		var exact := {}
		for pair in bank: exact[pair]=true
		check(bank.size()==exact.size(),'whole export contains no duplicate pairs')
		for pair in lines: check(exact.has(pair),'export has exact subtitle '+pair[0])
	var scenes := Personal.catalog()
	var spoken := {}
	for id in scenes:
		var row: Array=scenes[id]
		var data := Journey.new().data
		check(Personal.answer(data,id)==-1,'old save has no answer for '+id)
		check(Personal.record(data,id,0),'can answer '+id)
		check(not Personal.record(data,id,1),'choice is durable '+id)
		var first := Personal.follow_up(data,id,0)
		var second := Personal.follow_up(data,id,1)
		check(first[0]!=second[0] and row[3][0]!=row[4][0],'distinct outcomes '+id)
		for words in [row[2],first[0],second[0]]:
			check(not spoken.has(words), 'distinct voice '+id)
			spoken[words]=id
			check(game.ui.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
				'subtitle fits '+id)
		for branch in [row[3],row[4]]:
			check(game.ui.Title.get_string_size('1   '+branch[0],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<425,
				'choice fits '+id)
	for profiles in [
		preload('res://regions/court/people/profiles.gd').PROFILES,
		preload('res://regions/copper/people/profiles.gd').ALL,
		preload('res://regions/copper/people/profiles.gd').WITNESSES,
		preload('res://regions/glass/people/profiles.gd').CAST,
		preload('res://regions/beyond/people/profiles.gd').CAST,
	]:
		for speaker in profiles:
			check(Personal.SPEAKERS.has(Voice.role(speaker)),'staged cast coverage '+speaker)
	for caption in RECORDS:
		check(Personal.SPEAKERS.get(Voice.role(caption),'')==RECORDS[caption],
			'caption %s keeps the %s record'%[caption,RECORDS[caption]])
	check(Voice.role('Sanda')=='Sanda' and Voice.role('Dochia, țesătoarea')!=Voice.role('Sanda'),
		'Sanda keeps her own voice identity')
	var malformed := {Personal.STATE:'broken'}
	check(Personal.answer(malformed,'marioara')==-1 and Personal.record(malformed,'marioara',1),
		'malformed optional record falls back safely')

func valley_test() -> void:
	var valley := game.valley
	var play := game.story
	var actor: Node3D=valley.villagers.child
	move_to(actor.position+Vector3(0,0,1.3))
	check(game.personal_button.visible and not page_for('marioara').is_empty(),'Mărioara is within reach')
	var before := play.data.duplicate(true)
	press(KEY_H)
	select_person('marioara')
	check(game.mode=='personal' and displays(Personal.entry('marioara')[2]),'keyboard opens the actual personal scene')
	press(KEY_ESCAPE)
	check(game.mode=='walk' and play.data==before,'leaving before a choice changes nothing')
	# Real viewport mouse press/release on the prompt, then keyboard choice.
	await process_frame
	click(game.personal_button)
	select_person('marioara')
	check(game.mode=='personal','mouse opens the personal scene')
	press(KEY_2)
	var expected: String=Personal.entry('marioara')[4][1]
	check(displays(expected),'answer plays its own follow-up')
	var disk := Journey.new()
	check(disk.resume(SLOT),'save with an optional encounter validates')
	check(Personal.answer(disk.data,'marioara')==1,'JSON answer round-trips')
	var unchanged := play.data.duplicate(true)
	for key in [Personal.STATE,'x','z']: unchanged.erase(key)
	for key in ['x','z']: before.erase(key)
	check(unchanged==before,'optional encounter preserves every quest and economy field')
	press(KEY_ESCAPE)
	press(KEY_H)
	select_person('marioara')
	check(displays(expected),'revisit renders the stored result')
	press(KEY_ESCAPE)
	move_to(valley.ground.surface(Journey.SITES.square))
	press(KEY_E)
	check(game.mode=='dialogue' and not game.story.task().is_empty(),'E still opens the prologue')
	press(KEY_ESCAPE)

	# Repopulate a scene from a legacy save, then verify the exact callback line.
	var older := Journey.new()
	older.data.eve=Journey.Midsummer.STEPS.size()
	check(older.save(valley.hero.position,SLOT) and game.story.resume(SLOT),'campaign resumes a save without optional data')
	check(Personal.answer(game.story.data,'marioara')==-1,'no previous-slot choice leaks')
	Personal.record(game.story.data,'marioara',1)
	move_to(valley.ground.surface(Journey.SITES.hamlet))
	press(KEY_H)
	select_person('sanda')
	press(KEY_1)
	press(KEY_ENTER)
	check(displays(Personal.CALLBACKS.sanda[2]),'Sanda reflects the choice made with Mărioara')
	press(KEY_ESCAPE)

## The person on screen is the speaker, never whoever happens to stand at the site.
func speaker_test() -> void:
	var valley := game.valley
	var talk = valley.conversation
	var dochia: Node3D=valley.villagers.hamlet
	move_to(dochia.position+Vector3(0,0,1.3))
	talk.begin(valley,'Dochia, țesătoarea','hamlet')
	check(talk.actor==dochia,'Dochia speaks for herself at the hamlet')
	talk.finish(valley)
	talk.begin(valley,'Sanda','hamlet')
	check(talk.actor==null and not dochia.speaking,'offstage Sanda never borrows Dochia at the hamlet')
	talk.finish(valley)
	# Dinu is one person in two places: at his post, and at the crossroads as Sânziana's father.
	var father: Node3D=valley.villagers.sanziana_father
	var post: Node3D=valley.villagers.watch
	check(father!=post,'the crossroads and the watch stage separate bodies')
	var shown := father.visible
	father.visible=true
	move_to(father.position+Vector3(0,0,1.3))
	for caption in ['Dinu','Străjerul Dinu']:
		talk.begin(valley,caption,'ruts')
		check(talk.actor==father,caption+' at the crossroads is Sânziana\'s father')
		talk.finish(valley)
	father.visible=false
	talk.begin(valley,'Dinu','ruts')
	check(talk.actor==null,'a hidden father is not replaced by anyone at the crossroads')
	talk.finish(valley)
	father.visible=shown
	move_to(post.position+Vector3(0,0,1.3))
	for caption in ['Străjerul Dinu','Dinu']:
		talk.begin(valley,caption,'watch')
		check(talk.actor==post,caption+' at the watch is the watchman')
		talk.finish(valley)
	check(Voice.clip_key('Dinu','x')==Voice.clip_key('Străjerul Dinu','x'),'both Dinu captions share one voice')

func room_test() -> void:
	var valley := game.valley
	valley.enter('toader')
	game._room()
	move_to(valley.residents['Grigore, grămăticul'].position+Vector3(0,0,.9))
	press(KEY_H)
	select_person('grigore')
	check(game.mode=='personal' and displays(Personal.entry('grigore')[2]),'resident reachable inside house')
	var working_slot := game.slot
	game.slot='user://nonexistent-test-folder/slot.json'
	var before := game.story.data.duplicate(true)
	press(KEY_1)
	check(game.story.data==before and displays('Nu am putut salva. Poți alege din nou.'),
		'write failure restores state and allows retry')
	game.slot=working_slot
	press(KEY_1)
	check(Personal.answer(game.story.data,'grigore')==0,'retry saves resident outcome')
	press(KEY_ESCAPE)
	check(game.mode=='room' and valley.room_id=='toader' and is_instance_valid(game.inspect_button),
		'personal scene returns to room inspection')
	game._leave()

func can_approach(id: String, point: Vector3) -> bool:
	var valley := game.valley
	for radius in [.75,1.35,2.4]:
		for i in 12:
			var spot := point+Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*float(radius)
			if not valley.region: spot=valley.ground.surface(spot)
			if not valley.can_walk(spot): continue
			move_to(spot)
			if not page_for(id).is_empty(): return true
	return false

func trace_test() -> void:
	var previous := game.story.data.duplicate(true)
	game.story.data.q=18
	game.story.data.forest=Journey.ForestTale.STEPS.size()
	game._walk()
	for pair in [
		['sanda','hamlet'], ['ionut','mill'], ['grajdar','manor'], ['zmeu_tanar','bridge'],
		['strigoi','grave'], ['muma','cart'], ['zgrip','nest'], ['apa','ford'],
		['zmeu_batran','throne'], ['nefartatul','well'], ['fartatul','roots'], ['mihai','lodge'],
	]:
		check(can_approach(pair[0],Journey.SITES[pair[1]]),'can approach valley station '+pair[0])
	game.story.data=previous
	game._walk()

func regional_test() -> void:
	var valley := game.valley
	var previous := game.story.data.duplicate(true)
	for row in [
		['court','market','Anica, brutăreasa','anica'],
		['copper','foundry','Șerban, turnătorul','serban'],
		['glass','ridge','Dobra','dobra'],
		['beyond','village','Sânziana','sanziana'],
	]:
		var region: String=row[0]
		game.story.data.bells.merge({'region':region,'floor':row[1],'tracking':true,'active':true},true)
		valley.load_floor(game.story,region+'.entry')
		game._walk()
		if not check(valley.region.people.has(row[2]),'fixture stages '+row[2]): continue
		var actor: Node3D=valley.region.people[row[2]]
		if not check(can_approach(row[3],actor.position),'can approach '+row[2]): continue
		press(KEY_H)
		select_person(row[3])
		check(game.mode=='personal' and displays(Personal.entry(row[3])[2]),'regional input opens '+row[2])
		press(KEY_ESCAPE)
		check(game.mode=='walk' and valley.region.region==region,'return stays on '+region)
	valley.unload_floor()
	game.story.data=previous
	game._walk()

func run() -> void:
	game.slot=SLOT
	root.add_child(game)
	game.muted=true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	validate_content()
	await valley_test()
	speaker_test()
	room_test()
	trace_test()
	regional_test()
	DirAccess.remove_absolute(SLOT)
	game.free()
	print('portraits_test: %d encounters, %d failures'%[Personal.catalog().size(),failures])
	quit(1 if failures else 0)
