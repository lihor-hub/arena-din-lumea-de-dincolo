extends "res://tests/portraits_test.gd"
## Copiază scriptul în tests/ într-o copie Godot asamblată cu pachetul Lina.

const NUME := "Lina de la stăvilar"
const CHEIE := "lina"
const REGIONS = preload("res://atelier/portraits/regions.gd")
const PEOPLE = preload("res://regions/copper/people.gd")
const FIXTURE = preload("res://regions/glass/story/tests/fixture.gd")
const SAVE := "user://test-lina-cast-house.json"

func deschide(cu_mouse: bool, actor: Node3D) -> void:
	if not check(can_approach(CHEIE,actor.position),"Lina are ofertă la apropiere, cu linie vizuală"):
		return
	if cu_mouse:
		click(game.personal_button)
	else:
		press(KEY_H)
	select_person(CHEIE)
	check(game.mode=="personal" and game.valley.conversation.actor==actor,"Portretul folosește actorul regional Lina")

func probează_mișcarea(lina: Node3D) -> void:
	var driver: Node = lina.head.get_node("AtelierExpressions")
	var clipit: int = lina.face_skin.find_blend_shape_by_name("Blink")
	var privire: int = lina.face_skin.find_blend_shape_by_name("Gaze")
	if clipit < 0 or privire < 0:
		return
	var maxim_clipit := 0.0
	var maxim_privire := 0.0
	var maxim_deschis := 0.0
	var apropiere := INF
	var cap: Node3D = lina.head.get_node("CastHouseOverlay")
	var postav: Node3D = lina.torso.get_node("CastHouseOverlay")
	for i in 1100:
		lina._process(1.0/120.0)
		driver._process(1.0/120.0)
		maxim_clipit = maxf(maxim_clipit,lina.face_skin.get_blend_shape_value(clipit))
		maxim_privire = maxf(maxim_privire,absf(lina.face_skin.get_blend_shape_value(privire)))
		if lina.touch_weight > .99:
			var palmă: Vector3 = lina.wrists[0].to_global(lina.PALM)
			apropiere = minf(apropiere,palmă.distance_to(lina.touch.global_position))
	lina.speak(true)
	for i in 120:
		lina._process(1.0/120.0)
		maxim_deschis = maxf(maxim_deschis,lina.opening.scale.y)
	lina.speak(false)
	check(maxim_clipit>.85 and maxim_privire>.3 and maxim_deschis>.02,
		"Clipitul, privirea și gura se mișcă pe actorul cu piese montate")
	check(apropiere<.020 and cap.transform.is_equal_approx(Transform3D.IDENTITY)
		and postav.transform.is_equal_approx(Transform3D.IDENTITY),
		"Calibrul primește mâna liberă, iar piesele urmează articulațiile")
	print("Lina · clipit %.2f · privire %.2f · deschidere %.3f · contact %.1f mm"
		% [maxim_clipit,maxim_privire,maxim_deschis,apropiere*1000])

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
	check(voce==[row[2],row[3][1],row[4][1]],"Banca de voci cere cele trei texte canonice")
	var înregistrări := 0
	for cuvinte in voce:
		if game.voice.index.has(cuvinte.sha256_text()): înregistrări += 1
	print("Lina · %d din %d replici găsite în indexul de voci" % [înregistrări,voce.size()])

	var start := FIXTURE.save({"fate":"legacy"})
	for eveniment in start.bells.events.keys():
		if eveniment.begins_with("copper."):
			start.gold -= Journey.Bells.reward(eveniment,start.bells.events[eveniment])
			start.bells.events.erase(eveniment)
	start.bells.anchor = "copper.entry"
	if not check(Journey.valid(start.duplicate(true)),"Date valide la intrarea în Câmpia de Aramă"):
		quit(1)
		return
	for stadiu in [
		["copper.sluice",{}],
		["copper.wheel",{"copper.sluice":0}],
		["copper.breach",{"copper.sluice":1,"copper.guardian":2}],
		["copper.wheel",{"copper.sluice":1,"copper.guardian":2,"copper.levee_guard":1}],
	]:
		var data := start.duplicate(true)
		data.bells.events.merge(stadiu[1],true)
		game.story.data = data
		valley.load_floor(game.story,"copper.entry")
		game._walk()
		var lina: Node3D = valley.region.people[NUME]
		check(PEOPLE.cast(data)[NUME][1]==stadiu[0],"Rută la "+stadiu[0])
		check(lina.head.has_node("CastHouseOverlay") and lina.torso.has_node("CastHouseOverlay"),
			"Piese montate la "+stadiu[0])
		check(lina.tool=="gauge" and lina.prop.get_parent()==lina.grip
			and lina.grip.get_parent()==lina.wrists[1], "Ierarhia calibrului și priza active")
		if stadiu[0]=="copper.sluice": probează_mișcarea(lina)
		check(can_approach(CHEIE,lina.position),"Oferta personală la "+stadiu[0])
		for canal in ["Blink","Gaze","LookUp","Brow","Round"]:
			check(lina.face_skin.find_blend_shape_by_name(canal)>=0,"Canal "+canal)

	for alegere in [0,1]:
		game.story.data = start.duplicate(true)
		if alegere==1: game.story.data[Personal.STATE] = "stare veche necunoscută"
		valley.load_floor(game.story,"copper.entry")
		game._walk()
		var lina: Node3D = valley.region.people[NUME]
		check(Personal.answer(game.story.data,CHEIE)==-1,"Salvare veche încă deschisă")
		await process_frame
		deschide(alegere==1 and args.is_empty(),lina)
		check(displays(row[2]) and displays(mounted[1]),"Text original și titlu în interfață")
		var before := game.story.data.duplicate(true)
		press(KEY_ESCAPE)
		check(game.mode=="walk" and game.story.data==before,"Esc nu înregistrează o alegere")
		deschide(false,lina)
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
	print("Lina · 2 alegeri · 4 stări · %d erori" % failures)
	quit(1 if failures else 0)
