extends SceneTree
## Copiază în tests/ doar în proiectul privat asamblat. Argument opțional: dosar pentru cadre.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const ValleyStories = preload("res://atelier/portraits/valley.gd")
const Home = preload("res://regions/return_home.gd")
const SLOT := "user://luca-cast-house-test.json"

var game := Game.new()
var erori := 0
var probe := 0
var poze := ""

func _initialize() -> void:
	call_deferred("ruleaza")

func verifica(ok: bool, nume: String) -> bool:
	probe += 1
	if not ok:
		erori += 1
		push_error(nume)
	return ok

func apasa(tasta: Key) -> void:
	for stare in [true, false]:
		var eveniment := InputEventKey.new()
		eveniment.pressed = stare
		eveniment.keycode = tasta
		root.push_input(eveniment)

func clic(buton: Button) -> void:
	var pozitie := buton.get_global_transform_with_canvas() * (buton.size * .5)
	for stare in [true, false]:
		var eveniment := InputEventMouseButton.new()
		eveniment.pressed = stare
		eveniment.button_index = MOUSE_BUTTON_LEFT
		eveniment.position = pozitie
		eveniment.global_position = pozitie
		root.push_input(eveniment,true)

func arata(text: String) -> bool:
	for nod in game.ui.page.get_children():
		if nod is Label and nod.text == text: return true
	return false

func gaseste() -> Dictionary:
	for pagina in Personal.nearby(game.valley, game.story):
		if pagina.id == "luca": return pagina
	return {}

func apropie(actor: Node3D) -> Dictionary:
	var vale := game.valley
	for distanta in [.92,1.35,2.1]:
		for i in 12:
			var loc := actor.position + Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*float(distanta)
			if not vale.region: loc = vale.ground.surface(loc)
			if not vale.can_walk(loc): continue
			vale.hero.position = loc
			vale._navigate(false)
			game._update_personal_prompt()
			var pagina := gaseste()
			if not pagina.is_empty(): return pagina
	return {}

func deschide() -> void:
	var pagini := Personal.nearby(game.valley, game.story)
	apasa(KEY_H)
	if pagini.size() <= 1: return
	for i in pagini.size():
		if pagini[i].id == "luca":
			apasa(KEY_1+i)
			return

func cadru(nume: String) -> void:
	if poze.is_empty(): return
	for i in 6: await RenderingServer.frame_post_draw
	verifica(root.get_texture().get_image().save_png(poze.path_join(nume+".png")) == OK, "Cadru: "+nume)

func ruleaza() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): poze = args[0]
	DirAccess.remove_absolute(SLOT)
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game.story.data.name = "Toma"
	game._begin()
	var vale := game.valley
	vale.set_physics_process(false)
	var date := game.story.data
	var original: Array = ValleyStories.STORIES.luca
	verifica(Personal.entry("luca") == original, "Se păstrează portretul, textul și cele două indicații.")
	var voci := []
	Personal.collect_voice_lines(func(nume: String, text: String) -> void:
		if Personal.speaker_id(nume) == "luca": voci.append(text))
	for text in [original[2],original[3][1], original[4][1]]:
		verifica(text in voci,"Replica rămâne în registrul vocal.")
	verifica(not Personal.observation("luca",0) in voci and not Personal.observation("luca",1) in voci, "Observațiile rămân mute.")
	var luca = vale.villagers.luca
	verifica(not luca.visible, "Nicio apariție înainte de pod.")
	verifica(luca.head.has_node("CastHouseOverlay") and luca.torso.has_node("CastHouseOverlay"), "Straturi montate exclusiv pe cap și tors.")
	verifica(not vale.villagers.forge.head.has_node("CastHouseOverlay") and not luca.wrists[1].has_node("CastHouseOverlay"), "Nu atingem pe Manea sau cleștele animat.")
	verifica(luca.face_skin.find_blend_shape_by_name("Blink") >= 0 and luca.face_skin.find_blend_shape_by_name("Gaze") >= 0, "Clipitul și privirea rămân pe fața canonică.")
	date.eve = Journey.Midsummer.STEPS.size()
	date.q = 2
	date.gold = 25 # Răsplata luptei de la pod, necesară unei salvări valide.
	game._walk()
	var pagina := apropie(luca)
	verifica(pagina.get("speaker") == "Luca, ucenicul", "Ofertă la pod sub alias.")
	var original_pe_disc := FileAccess.get_file_as_string(SLOT)
	deschide()
	verifica(game.mode == "personal" and arata(original[2]), "Tasta H pornește portretul canonic.")
	apasa(KEY_ESCAPE)
	verifica(game.mode == "walk" and not date.has(Personal.STATE) and FileAccess.get_file_as_string(SLOT) == original_pe_disc, "Esc nu schimbă alegerea sau salvarea.")
	date.q = 3
	game._walk()
	for alegere in [0,1]:
		date.erase(Personal.STATE)
		pagina = apropie(luca)
		verifica(not pagina.is_empty(), "Ofertă la vatră.")
		deschide()
		if not verifica(game.mode == "personal" and game.personal_actions.size()==2, "Două răspunsuri într-o stare fără registru."): break
		if alegere == 0: apasa(KEY_1)
		else: clic(game.personal_actions[1])
		verifica(arata(original[3+alegere][1]), "Replica canonică după alegere.")
		apasa(KEY_ENTER)
		verifica(arata(Personal.observation("luca",alegere)), "Continuă afișează nota distinctă.")
		await cadru("alegere_%d" % alegere)
		apasa(KEY_ESCAPE)
		var disc := Journey.new()
		verifica(disc.resume(SLOT) and Personal.answer(disc.data,"luca") == alegere, "Același index după citirea salvării.")
		date[Personal.STATE] = disc.data.get(Personal.STATE, {})
		game._personal_scene(Personal.scene(Personal.speaker_id("Luca"),"Luca",luca,"luca"))
		verifica(arata(original[3+alegere][1]) and not Personal.record(date,"luca",1-alegere), "Aliasul canonic reia urmarea, nu rescrie răspunsul.")
		apasa(KEY_ENTER)
		verifica(arata(Personal.observation("luca",alegere)), "Nota se revede și după încărcare.")
		apasa(KEY_ESCAPE)

	date.bells.merge({"region":"copper","floor":"foundry","active":true,"tracking":true,"events":{"copper.serban":0}},true)
	vale.load_floor(game.story,"copper.entry")
	verifica(not vale.region.people.has("Luca"), "În Câmpie nu se adaugă un corp peste urma șorțului.")
	date.bells.merge({"region":"glass","floor":"ridge","events":{"glass.reflection":0}},true)
	vale.load_floor(game.story,"glass.entry")
	var oglinda = vale.region.people.get("Luca")
	if verifica(oglinda != null, "Instantaneul canonic al reflexiei (ramură veche)."):
		verifica(oglinda.reflection and oglinda.tool == "none" and oglinda.torso.has_node("CastHouseOverlay"), "Oglinda nu primește unealta fizică.")
		verifica(aproape_fara_oferta(oglinda), "Nu se oferă portretul înaintea salvării.")
	date.bells.events["glass.luca"] = 0
	vale.region.restore(date)
	var salvat = vale.region.people.get("Luca")
	if verifica(salvat != null, "Luca salvat este prezent."):
		verifica(not salvat.reflection and salvat.tool == "hinge" and salvat.torso.has_node("CastHouseOverlay"), "Guler montat și balamaua rămâne echipată.")
		verifica(apropie_salvat(salvat), "Oferta din Munți recunoaște aceeași identitate.")
	date.bells.merge({"region":"beyond","floor":"village"},true)
	vale.load_floor(game.story,"beyond.entry")
	var dincolo = vale.region.people.get("Luca")
	if verifica(dincolo != null, "Luca salvat ajunge în Tărâm."):
		verifica(dincolo.tool == "hinge" and dincolo.torso.has_node("CastHouseOverlay"), "Tărâmul păstrează unealta profilului.")
	date.bells.events.merge({"beyond.vigil":0,"valley.reunion":0,"valley.oath":1},true)
	vale.region.restore(date)
	verifica(Home.luca_taken(date) and vale.region.people.has("Luca"), "Ramura plății îl poate lăsa în Tărâm.")
	date.bells.region = "valley"
	vale.load_floor(game.story,"forge")
	date.bells.events["valley.slate"] = 0
	game._walk()
	verifica(not luca.visible,"Valea nu dublează martorul rămas dincolo.")
	date.bells.events["valley.oath"] = 0
	game._walk()
	verifica(luca.visible and luca.torso.has_node("CastHouseOverlay"),"Ramura revenirii îl readuce cu stratul aceleiași chei.")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Luca: %d probe, %d erori." % [probe,erori])
	quit(int(erori>0))

func aproape_fara_oferta(actor: Node3D) -> bool:
	game.valley.hero.position = actor.position+Vector3(.0,0,.92)
	return gaseste().is_empty()

func apropie_salvat(actor: Node3D) -> bool:
	return apropie(actor).get("speaker") == "Luca"
