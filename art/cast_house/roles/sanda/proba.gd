extends SceneTree
## Copiază în res://tests/ într-o copie privată a jocului cu rolul montat.
## Fără argumente verifică jocul. Cu -- <dosar> captează și cadrele.
## Adaugă "martor" după dosar pentru captura din jocul fără pachet.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Layers = preload("res://atelier/cast_house/layers.gd")
const Fixture = preload("res://regions/beyond/story/tests/fixture.gd")
const ReturnHome = preload("res://regions/return_home.gd")
const SALVARE := "user://proba-sanda.json"
var joc := Game.new()
var erori := 0
var dosar := ""
var stație: Vector3

func _initialize() -> void:
	call_deferred("rulează")

func verifică(test: bool, mesaj: String) -> void:
	if not test:
		push_error(mesaj)
		erori += 1

func tastă(cod: Key) -> void:
	for stare in [true, false]:
		var eveniment := InputEventKey.new()
		eveniment.keycode = cod
		eveniment.pressed = stare
		root.push_input(eveniment)

func clic(buton: Button) -> void:
	var p := buton.get_global_transform_with_canvas() * (buton.size * .5)
	for stare in [true, false]:
		var eveniment := InputEventMouseButton.new()
		eveniment.position = p
		eveniment.global_position = p
		eveniment.button_index = MOUSE_BUTTON_LEFT
		eveniment.pressed = stare
		root.push_input(eveniment, true)

func afișează(text: String) -> bool:
	for element in joc.ui.page.get_children():
		if element is Label and element.text == text: return true
	return false

func captura(nume: String) -> void:
	if dosar.is_empty(): return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var imagine := root.get_texture().get_image()
	var rezultat := imagine.save_jpg(dosar.path_join(nume + ".jpg"), .87)
	verifică(rezultat == OK, "Captură eșuată %s (%s)" % [nume, error_string(rezultat)])

func așază_eroul() -> void:
	var vale := joc.valley
	vale.hero.position = vale.ground.surface(stație + Vector3(-.40, 0, 1.65))
	vale.yaw = 0
	vale.pitch = .36
	vale.zoom = 4.35
	vale._update_camera(1)
	joc._update_personal_prompt()
	verifică(vale.can_walk(vale.hero.position), "Poziția de probă trebuie să fie accesibilă.")

func deschide_sanda(mouse := false) -> void:
	var oferte := Personal.nearby(joc.valley, joc.story)
	var indice := -1
	var vecină := false
	for i in oferte.size():
		if oferte[i].id == "sanda":
			indice = i
			verifică(oferte[i].actor == null and oferte[i].speaker == "Sanda", "Sanda este oferta de la urmă.")
		if oferte[i].id == "dochia":
			vecină = oferte[i].actor == joc.valley.villagers.hamlet
	verifică(indice >= 0 and vecină, "Sanda și Dochia trebuie să poată fi alese separat.")
	if mouse: clic(joc.personal_button)
	else: tastă(KEY_H)
	if oferte.size() > 1 and indice >= 0: tastă(KEY_1 + indice)
	verifică(joc.mode == "personal" and afișează("Sanda"), "S-a deschis întâlnirea Sandei.")

func probă_alegere(alegere: int, ecou: int, reunită: bool, apăsare_mouse := false) -> void:
	var stare := Fixture.legacy()
	stare.bells.merge({"region": "valley", "floor": "exterior", "anchor": ""}, true)
	for id in ["beyond.threshold", "beyond.table", "beyond.name", "beyond.vigil"]:
		stare.gold += Journey.Bells.reward(id, stare.bells.events[id])
	if reunită:
		stare.bells.events["valley.reunion"] = 0
		stare.gold += Journey.Bells.reward("valley.reunion", 0)
	stare.x = joc.valley.hero.position.x
	stare.z = joc.valley.hero.position.z
	verifică(Journey.valid(stare), "Stare canonică la întoarcere.")
	verifică(Journey.Bells.available(stare, "valley.sanda") == reunită, "Poarta misiunii urmează reuniunea.")
	joc.story.data = stare
	joc._walk()
	așază_eroul()
	var urmă := joc.valley.ground.get_node_or_null("CastHouseTraces/sanda")
	if ecou >= 0: Personal.record(stare, "marioara", ecou)
	var înainte := stare.duplicate(true)
	var rând := Personal.entry("sanda")
	var notă := Personal.observation("sanda", alegere)
	deschide_sanda(apăsare_mouse)
	verifică(afișează(rând[1]) and afișează(rând[2]), "Titlul și replica de început.")
	if alegere == 0 and ecou == 0 and not reunită: await captura("alegeri")
	tastă(KEY_ESCAPE)
	verifică(joc.mode == "walk" and joc.story.data == înainte, "Esc revine fără scriere.")
	deschide_sanda()
	tastă(KEY_1 + alegere)
	verifică(afișează(rând[3 + alegere][1]), "Replica originală a ramurii.")
	tastă(KEY_ENTER)
	if reunită and ecou >= 0:
		verifică(afișează(Personal.CALLBACKS.sanda[ecou + 1]), "Ecoul Mărioarei după reuniune.")
		tastă(KEY_ENTER)
	verifică(afișează(notă), "Observația mută urmează replica și eventualul ecou.")
	if alegere == 0 and ecou == 0 and not reunită: await captura("pervaz")
	if alegere == 1 and ecou == 1 and reunită: await captura("panza")
	verifică(urmă == joc.valley.ground.get_node_or_null("CastHouseTraces/sanda"),
		"Alegerea nu schimbă geometria statică.")
	var așteptat := înainte.duplicate(true)
	Personal.record(așteptat, "sanda", alegere)
	var după := stare.duplicate(true)
	for cheie in ["x", "z"]:
		așteptat.erase(cheie)
		după.erase(cheie)
	verifică(după == așteptat, "Alegerea schimbă numai răspunsul personal și poziția salvată.")
	var încărcat := Journey.new()
	verifică(încărcat.resume(SALVARE), "Salvarea poate fi încărcată.")
	verifică(Personal.answer(încărcat.data, "sanda") == alegere, "Ramura persistă pe cheia sanda.")
	tastă(KEY_ESCAPE)
	joc.story.data = încărcat.data
	deschide_sanda()
	verifică(afișează(rând[3 + alegere][1]), "La revenire se vede răspunsul deja dat.")
	tastă(KEY_ESCAPE)
	așază_eroul()

func prim_plan() -> void:
	if dosar.is_empty(): return
	var vale := joc.valley
	joc.ui.hide()
	vale.lens.position = stație + Vector3(-1.16, 1.16, 1.21)
	vale.lens.look_at(stație + Vector3(-.83, .35, .37))
	await captura("urma-aproape")
	var degetar := stație + Vector3(-.577, .432, .522)
	vale.lens.position = degetar + Vector3(.040, .080, .103)
	vale.lens.look_at(degetar)
	await captura("degetar")
	joc.ui.show()
	# Revenirea la camera din joc se face prin așază_eroul().

func rulează() -> void:
	var argumente := OS.get_cmdline_user_args()
	if not argumente.is_empty(): dosar = argumente[0]
	joc.slot = SALVARE
	root.size = Vector2i(1280, 720)
	root.add_child(joc)
	joc.free_cursor = true
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	joc.valley.set_physics_process(false)
	joc.valley.set_process(false)
	var vale := joc.valley
	stație = vale.ground.surface(Journey.SITES.hamlet)
	var vechi := Journey.new()
	vechi.data.eve = Journey.Midsummer.STEPS.size()
	verifică(vechi.save(stație, SALVARE) and joc.story.resume(SALVARE)
		and Personal.answer(joc.story.data, "sanda") == -1, "Salvare veche fără personal_encounters.")
	joc._walk()
	await process_frame
	așază_eroul()
	if argumente.size() >= 2 and argumente[1] == "martor":
		await captura("catun-martor")
		joc.free()
		quit(erori)
		return

	var urmă := vale.ground.get_node_or_null("CastHouseTraces/sanda")
	verifică(urmă is Node3D and urmă.position.is_equal_approx(stație), "Urma este montată la ancora cătunului.")
	verifică(urmă != null and urmă.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"Urma nu are coliziuni.")
	verifică(Layers.story("sanda").has("after") and Personal.speaker_id("Sanda") == "sanda"
		and Personal.outdoor_id("hamlet", "Sanda") == "dochia", "Chei separate pentru vorbitor și actor.")
	var canon := {}
	Personal.collect_voice_lines(func(nume: String, text: String) -> void:
		if nume == "Sanda": canon[text] = true)
	verifică(canon.size() == 5 and not canon.has(Personal.observation("sanda", 0))
		and not canon.has(Personal.observation("sanda", 1)), "Registrul exportabil are numai cele cinci replici canonice.")
	verifică(ReturnHome.EVENTS["valley.sanda"].needs == ["valley.reunion"], "Poarta misiunii de întoarcere.")
	await captura("catun")
	await prim_plan()
	așază_eroul()
	await probă_alegere(0, 0, false, true)
	await probă_alegere(1, 1, true)
	await probă_alegere(0, 0, true)
	await probă_alegere(1, 1, false)
	await probă_alegere(0, -1, true)
	await probă_alegere(1, -1, false)
	DirAccess.remove_absolute(SALVARE)
	joc.free()
	print("Sanda · șase cazuri, două alegeri, salvare și ecouri · ", erori, " erori.")
	quit(erori)
