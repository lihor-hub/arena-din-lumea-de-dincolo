extends "res://tests/portraits_test.gd"

const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const People = preload("res://regions/beyond/people.gd")
const Space = preload("res://regions/region_space.gd")
const Original = preload("res://atelier/portraits/regions.gd")
const DT := 1.0/60.0

func appearance(actor) -> void:
	check(actor.id == "beyond/Veta" and actor.profile.base == "abbey", "Rigul regional efectiv")
	check(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"), "Montaj la ambele articulații")
	var grip: Vector3 = actor.prop.position
	var min_sole := INF
	var max_sole := -INF
	var blink := 0.0
	var work := 0.0
	var jaw := 0.0
	var gaze := 0.0
	actor.set_process(false)
	for i in 960:
		actor._process(DT)
		actor.head.get_node("AtelierExpressions")._process(DT)
		var floor := INF
		for sole in actor.soles: floor=minf(floor,sole.global_position.y)
		min_sole = minf(min_sole,floor)
		max_sole = maxf(max_sole,floor)
		blink = maxf(blink,actor.eyelids.get_blend_shape_value(0))
		work = maxf(work,actor.work)
		gaze = maxf(gaze,actor.face_skin.get_blend_shape_value(actor.face_skin.find_blend_shape_by_name("Gaze")))
	check(blink > .95 and work > .96 and gaze > .15, "Clipit, lucru și privire active")
	check(actor.prop.get_parent() == actor.wrists[1] and actor.prop.position == grip, "Priza cheii păstrată")
	check(absf(min_sole)<.010 and absf(max_sole)<.010, "Contact cu podeaua")
	actor.react(true)
	actor.speak(true)
	actor.speech_open=.65
	for i in 90:
		actor._process(DT)
		jaw=maxf(jaw,actor.face_skin.get_blend_shape_value(0))
	check(jaw>.62 and actor.work<.01,"Maxilarul lucrează în dialog")
	actor.speak(false)
	actor.react(false)
	actor.speech_open=-1.0
	actor.set_process(true)
	print("Veta: 960 cadre de lucru, clipit %.3f, privire %.3f, lucru %.3f, maxilar %.3f, talpă [%.4f, %.4f] m" %[blink,gaze,work,jaw,min_sole,max_sole])

func run() -> void:
	game.slot=SLOT
	root.add_child(game)
	game.muted=true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var fixture := Fixture.arrived({"glass":{"glass.veta":2}})
	var absent := fixture.duplicate(true)
	absent.bells.events.erase("glass.ledger")
	var floor := Space.new()
	root.add_child(floor)
	floor.build(absent)
	check(not floor.people.has("Veta"), "Veta lipsește înaintea condicii")
	floor.restore(fixture)
	check(floor.people.has("Veta"), "Condica face actorul disponibil")
	for speaker in floor.people:
		if speaker!="Veta": check(not floor.people[speaker].head.has_node("CastHouseOverlay"),"Strat local Vetei")
	floor.free()
	var previous_words := ["Dacă Dobra întreabă", "Îmi știe iar numele?", "Îmi știe iar numele?", "Lasă-i strachina"]
	for dobra in [-1,0,1,2]:
		for guardian in [-1,2]:
			var events := {"glass.ledger":0}
			if dobra >= 0: events["glass.veta"]=dobra
			if guardian >= 0: events["glass.guardian"]=guardian
			var canonical := People.page("beyond.veta",{"bells":{"events":events}})
			check(canonical.words.begins_with(previous_words[dobra+1]), "Ecoul Dobrei %d"%dobra)
			check(canonical.lead_in[0].words.contains("omul de la ușă")== (guardian==2), "Ecoul paznicului %d"%guardian)
	var original: Array=Original.STORIES.veta
	var row := Personal.entry("veta")
	check(Personal.speaker_id("Veta")=="veta" and row[0]==original[0] and row.slice(2)==original.slice(2), "Cheie, nume, cuvinte și opțiuni păstrate integral")
	var available_clips := 0
	for words: String in [row[2],row[3][1],row[4][1]]:
		game.voice.prepare(words,null,true)
		if game.voice.stream!=null and game.voice.stream.get_length()>0:
			available_clips+=1
	print("Veta: %d/3 clipuri canonice încărcabile în instantaneu" % available_clips)
	for choice in [0,1]:
		var data := Fixture.arrived({"glass":{"glass.veta":choice if choice==0 else 2}})
		check(Fixture.prefix(data,"beyond.veta"),"Pragul narativ deschide întâlnirea la bancă")
		var legacy := Journey.new()
		legacy.data=data
		check(Journey.valid(data.duplicate(true)) and legacy.save(Vector3.ZERO,SLOT) and game.story.resume(SLOT),
			"Salvarea veche fără personal_encounters se încarcă")
		valley.load_floor(game.story,"beyond.entry")
		game._walk()
		var actor: Node3D=valley.region.people["Veta"]
		if choice==0: appearance(actor)
		check(can_approach("veta",actor.position),"Apropiere și vizibilitate la Banca de sub picur")
		var before := game.story.data.duplicate(true)
		press(KEY_H)
		select_person("veta")
		check(game.mode=="personal" and displays(row[1]) and displays(row[2]),"Portret cu titlu și replică de intrare")
		press(KEY_ESCAPE)
		check(game.mode=="walk" and game.story.data==before and not valley.conversation.actor,
			"Esc restaurează explorarea și camera fără scriere")
		await process_frame
		click(game.personal_button)
		select_person("veta")
		check(game.mode=="personal","Clic pe oferta reală")
		press(KEY_1+choice)
		check(displays(row[3+choice][1]), "Răspuns original %d"%choice)
		press(KEY_ENTER)
		check(displays(Personal.observation("veta",choice)), "Observația alegerii %d"%choice)
		check(game.voice.stream==null, "Observație mută")
		var saved := Journey.new()
		check(saved.resume(SLOT) and Personal.answer(saved.data,"veta")==choice, "Alegere persistentă %d"%choice)
		check(saved.data.bells.events==before.bells.events and saved.data.gold==before.gold,
			"Alegerea personală păstrează evenimentele și plățile canonice")
		press(KEY_ESCAPE)
		game.story.data=saved.data
		press(KEY_H)
		select_person("veta")
		check(displays(row[3+choice][1]) and game.personal_actions.size()==1,"Revenirea nu redeschide alegerea")
		press(KEY_ENTER)
		check(displays(Personal.observation("veta",choice)), "Observația se reface din salvare")
		press(KEY_ESCAPE)
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Veta: %d erori." % failures)
	quit(1 if failures else 0)
