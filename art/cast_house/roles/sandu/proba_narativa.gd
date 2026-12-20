extends "res://tests/portraits_test.gd"
## Copiază scriptul în tests/ într-o copie Godot asamblată cu pachetul Sandu.
## Opțional după -- : cale PNG pentru un cadru din portretul jucabil.

const NUME := "Sandu, păzitorul convoiului"
const CHEIE := "sandu"
const REGIONS = preload("res://atelier/portraits/regions.gd")
const PEOPLE = preload("res://regions/copper/people.gd")
const FIXTURE = preload("res://regions/glass/story/tests/fixture.gd")
const SAVE := "user://test-sandu-cast-house.json"
const PIESE := ["head", "torso", "elbow_l", "wrist_r"]

func deschide(cu_mouse: bool, actor: Node3D) -> void:
	if not check(can_approach(CHEIE,actor.position),"Sandu are ofertă la apropiere, cu linie vizuală"):
		return
	if cu_mouse:
		click(game.personal_button)
	else:
		press(KEY_H)
	select_person(CHEIE)
	check(game.mode=="personal" and game.valley.conversation.actor==actor,"Portretul folosește actorul regional Sandu")

func prize(s: Node3D) -> Dictionary:
	return {"head": s.head, "torso": s.torso, "elbow_l": s.elbows[0], "wrist_r": s.wrists[1]}

func probează_mișcarea(s: Node3D) -> void:
	var driver: Node = s.head.get_node("AtelierExpressions")
	var clipit: int = s.face_skin.find_blend_shape_by_name("Blink")
	var privire: int = s.face_skin.find_blend_shape_by_name("Gaze")
	var maxim_clipit := 0.0
	var maxim_privire := 0.0
	var maxim_deschis := 0.0
	var lucru := 0.0
	var fixe := true
	var p := prize(s)
	var curea: Node3D = s.wrists[1].get_node("CastHouseOverlay")
	var cârlig_start: Vector3 = (s.wrists[1].global_transform.affine_inverse() * s.prop.global_transform).origin
	var cârlig_fix := true
	for i in 1300:
		s._process(1.0/120.0)
		driver._process(1.0/120.0)
		if clipit >= 0: maxim_clipit = maxf(maxim_clipit,s.face_skin.get_blend_shape_value(clipit))
		if privire >= 0: maxim_privire = maxf(maxim_privire,absf(s.face_skin.get_blend_shape_value(privire)))
		lucru = maxf(lucru,s.work_weight)
		for k in PIESE:
			var strat: Node3D = p[k].get_node("CastHouseOverlay")
			if not strat.transform.is_equal_approx(Transform3D.IDENTITY) or strat.get_parent() != p[k]: fixe = false
		var acum: Vector3 = (s.wrists[1].global_transform.affine_inverse() * s.prop.global_transform).origin
		if acum.distance_to(cârlig_start) > .0005: cârlig_fix = false
	s.speak(true)
	for i in 120:
		s._process(1.0/120.0)
		maxim_deschis = maxf(maxim_deschis,s.opening.scale.y)
	s.speak(false)
	check(maxim_clipit>.85 and maxim_privire>.3 and maxim_deschis>.02,
		"Clipitul, privirea și gura se mișcă sub pălăria cu șnur")
	check(fixe and lucru>.5,"Piesele rămân pe articulații în ciclul de lucru")
	check(cârlig_fix and curea.get_parent()==s.wrists[1],"Cureaua urmează încheietura, cârligul rămâne în priză")
	print("Sandu · clipit %.2f · privire %.2f · deschidere %.3f · lucru %.2f"
		% [maxim_clipit,maxim_privire,maxim_deschis,lucru])

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		root.size = Vector2i(1280,720)
	game.slot = SAVE
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	var row: Array = REGIONS.STORIES[CHEIE]
	var mounted := Personal.entry(CHEIE)
	check(Personal.speaker_id(NUME)==CHEIE and mounted[0]==NUME,"Nume și cheie canonice")
	check(mounted[1]!=row[1] and mounted.slice(2)==row.slice(2),"Titlu nou, replici și alegeri canonice")
	var voce: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker==NUME: voce.append(words))
	check(row[2] in voce and row[3][1] in voce and row[4][1] in voce,"Banca de voci cere textele canonice")
	var înregistrări := 0
	for cuvinte in voce:
		if game.voice.index.has(cuvinte.sha256_text()): înregistrări += 1
	print("Sandu · %d din %d replici găsite în indexul de voci" % [înregistrări,voce.size()])

	var start := FIXTURE.save({"fate":"legacy"})
	for eveniment in start.bells.events.keys():
		if eveniment.begins_with("copper."):
			start.gold -= Journey.Bells.reward(eveniment,start.bells.events[eveniment])
			start.bells.events.erase(eveniment)
	start.bells.anchor = "copper.entry"
	if not check(Journey.valid(start.duplicate(true)),"Date valide la intrarea în Câmpia de Aramă"):
		quit(1)
		return
	var lângă_frână := {"copper.names":0,"copper.toll":0}
	for stadiu in [
		["copper.convoy",{}],
		["copper.convoy",lângă_frână],
		["copper.watch",lângă_frână.merged({"copper.convoy_guard":2,"copper.convoy":0})],
		["copper.watch",lângă_frână.merged({"copper.convoy_guard":1,"copper.convoy":1})],
	]:
		var data := start.duplicate(true)
		data.bells.events.merge(stadiu[1],true)
		game.story.data = data
		valley.load_floor(game.story,"copper.entry")
		game._walk()
		var s: Node3D = valley.region.people[NUME]
		check(PEOPLE.cast(data)[NUME][1]==stadiu[0],"Rută la "+stadiu[0])
		var p := prize(s)
		var toate := true
		for k in PIESE:
			if not p[k].has_node("CastHouseOverlay"): toate = false
		check(toate and s.get_meta(&"cast_house_layers")[2].size()==4,"Patru piese montate la "+stadiu[0])
		check(s.tool=="hook" and s.prop.get_parent()==s.grip and s.grip.get_parent()==s.wrists[1],
			"Ierarhia cârligului și priza active")
		if stadiu[1].is_empty(): probează_mișcarea(s)
		check(can_approach(CHEIE,s.position),"Oferta personală la "+stadiu[0])
		for canal in ["Blink","Gaze","LookUp","Brow","Round"]:
			check(s.face_skin.find_blend_shape_by_name(canal)>=0,"Canal "+canal)

	for alegere in [0,1]:
		game.story.data = start.duplicate(true)
		if alegere==1: game.story.data[Personal.STATE] = "stare veche necunoscută"
		valley.load_floor(game.story,"copper.entry")
		game._walk()
		var s: Node3D = valley.region.people[NUME]
		check(Personal.answer(game.story.data,CHEIE)==-1,"Salvare veche încă deschisă")
		await process_frame
		deschide(alegere==1 and args.is_empty(),s)
		check(displays(row[2]) and displays(mounted[1]),"Text original și titlu în interfață")
		var before := game.story.data.duplicate(true)
		press(KEY_ESCAPE)
		check(game.mode=="walk" and game.story.data==before,"Esc nu înregistrează o alegere")
		deschide(false,s)
		press(KEY_1+alegere)
		check(displays(row[3+alegere][1]),"Replica originală pentru alegerea %d" % alegere)
		press(KEY_ENTER)
		var observație := Personal.observation(CHEIE,alegere)
		check(not observație.is_empty() and displays(observație),"Observația %d apare după replică" % alegere)
		check(game.ui.Title.get_multiline_string_size(observație,HORIZONTAL_ALIGNMENT_LEFT,911,22).y<=114,
			"Observația încape în casetă")
		press(KEY_ESCAPE)
		var disk := Journey.new()
		if not check(disk.resume(SAVE) and Personal.answer(disk.data,CHEIE)==alegere,
			"Alegerea %d revine din fișier" % alegere):
			continue
		check(not Personal.record(disk.data,CHEIE,1-alegere),"A doua alegere nu suprascrie răspunsul")
		check(disk.data.bells.events==before.bells.events,"Alegerea personală nu trece praguri de quest")
		game.story.data = disk.data
		valley.load_floor(game.story,"copper.entry")
		game._walk()
		deschide(false,valley.region.people[NUME])
		check(displays(row[3+alegere][1]),"Portretul redeschis după încărcare își amintește alegerea")
		press(KEY_ENTER)
		check(displays(observație),"Observația revine după încărcare")
		if not args.is_empty() and alegere==0:
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(args[0])==OK,"Cadru din portretul jucabil")
		press(KEY_ESCAPE)

	DirAccess.remove_absolute(SAVE)
	game.free()
	print("Sandu · 2 alegeri · 4 stări · %d erori" % failures)
	quit(1 if failures else 0)
