extends SceneTree
## Probă de montaj și întâlnire. Rulează din copia privată a jocului asamblat.

const Joc = preload("res://campaign.gd")
const Întâlniri = Joc.PersonalEncounters
const Linie = preload("res://atelier/portraits/regions.gd")
const Actor = preload("res://regions/copper/people/actor.gd")
const Câmpie = preload("res://regions/copper/people.gd")
const Tărâm = preload("res://regions/beyond/story/tests/fixture.gd")
const DRUM = preload("res://regions/glass/story/tests/fixture.gd")
const SLOT := "user://proba-achim.json"
const FĂRĂ_NUME := "Omul fără nume"

var joc := Joc.new()
var verificări := 0
var erori := 0
var poziții := 0

func _initialize() -> void:
	call_deferred("_rulează")

func cere(condiție: bool, mesaj: String) -> void:
	verificări += 1
	if condiție: return
	erori += 1
	printerr(mesaj)

func text_vizibil(text: String) -> bool:
	for element in joc.ui.page.get_children():
		if element is Label and element.text == text: return true
	return false

func tastă(cod: Key) -> void:
	var apăsare := InputEventKey.new()
	apăsare.keycode = cod
	apăsare.pressed = true
	root.push_input(apăsare)

func popas(date: Dictionary) -> void:
	joc.story.data = date
	joc.valley.load_floor(joc.story, date.bells.anchor)
	joc._walk()

func apropie(actor: Actor) -> Dictionary:
	for i in 12:
		var unghi := i * TAU / 12
		var loc := actor.position + Vector3(sin(unghi), 0, cos(unghi)) * 1.32
		if not joc.valley.region.can_stand(loc): continue
		joc.valley.hero.position = loc
		for pagină in Întâlniri.nearby(joc.valley, joc.story):
			if pagină.actor == actor: return pagină
	return {}

func montat(nume: String) -> Actor:
	var actor := joc.valley.region.people.get(nume) as Actor
	cere(actor != null, "Actor real la " + nume)
	if actor == null: return null
	cere(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"Cap și vestă montate la " + nume)
	cere(actor.tool == "hook" and actor.prop.get_parent() == actor.grip and
		actor.grip.get_parent() == actor.wrists[1], "Cârligul rămâne în priza canonică")
	cere(actor.face_skin.find_blend_shape_by_name("Blink") >= 0 and
		actor.face_skin.find_blend_shape_by_name("Gaze") >= 0, "Clipit și privire la " + nume)
	return actor

func probă_mișcare(actor: Actor) -> void:
	var martor := Câmpie.create_actor("Achim", {}) as Actor
	root.add_child(martor)
	martor.position = actor.position
	for om in [actor, martor]:
		om.set_process(false)
		om.clock = 0.0
		om.warmth = 0.0
		om.rotation.y = om.station_yaw
	var interval := 1.0 / 120.0
	var max_lucru := 0.0
	var max_clipit := 0.0
	var max_gură := 0.0
	var max_privire := 0.0
	var aceeași_mișcare := true
	for i in 1800:
		if i == 1020:
			for om in [actor, martor]:
				om.listen_to(om.eye_position() + Vector3(.4, .11, 1.7))
				om.speak(true)
				om.speech_open = .85
		for om in [actor, martor]:
			om._process(interval)
			om.head.get_node("AtelierExpressions")._process(interval)
		max_lucru = maxf(max_lucru, actor.work_weight)
		max_clipit = maxf(max_clipit, actor.face_skin.get_blend_shape_value(
			actor.face_skin.find_blend_shape_by_name("Blink")))
		max_privire = maxf(max_privire, actor.gaze.length())
		max_gură = maxf(max_gură, actor.face_skin.get_blend_shape_value(0))
		aceeași_mișcare = aceeași_mișcare and actor.prop.global_transform.is_equal_approx(
			martor.prop.global_transform) and actor.head.global_transform.is_equal_approx(
			martor.head.global_transform)
		poziții += 1
	cere(aceeași_mișcare, "Montajul nu deplasează priza ori capul")
	cere(max_lucru > .95 and max_clipit > .95 and max_privire > .1 and max_gură > .8,
		"Gestul, clipitul, privirea și gura au variație măsurată")
	martor.free()

func probă_text() -> void:
	var canon: Array = Linie.STORIES.achim
	var rând := Întâlniri.entry("achim")
	cere(Întâlniri.speaker_id(FĂRĂ_NUME) == "achim" and
		Întâlniri.speaker_id("Achim") == "achim", "Aliasurile au o singură cheie")
	cere(rând[0] == canon[0] and rând[2] == canon[2] and
		rând[3] == canon[3] and rând[4] == canon[4], "Replici și opțiuni păstrate integral")
	var voci := {FĂRĂ_NUME: [], "Achim": []}
	Întâlniri.collect_voice_lines(func(nume: String, cuvinte: String):
		if voci.has(nume): voci[nume].append(cuvinte))
	for nume in voci:
		cere(voci[nume] == [canon[2], canon[3][1], canon[4][1]], "Inventarul vocal la " + nume)
	cere(Întâlniri.answer({Întâlniri.STATE: {"achim": "1"}}, "achim") == -1,
		"Datele opționale de tip greșit nu ascund opțiunile")

func probă_alegeri(date: Dictionary, nume: String, alegere: int, devine: Dictionary) -> void:
	popas(date.duplicate(true))
	var actor := montat(nume)
	if actor == null: return
	var pagină := apropie(actor)
	cere(pagină.get("id") == "achim", "Oferta este accesibilă în apropiere la " + nume)
	if pagină.is_empty(): return
	joc._save()
	var înainte := FileAccess.get_file_as_string(SLOT)
	joc._personal_scene(pagină)
	cere(joc.personal_actions.size() == 2 and text_vizibil(Linie.STORIES.achim[2]),
		"Salvarea veche are ambele alegeri")
	tastă(KEY_ESCAPE)
	cere(joc.mode == "walk" and joc.valley.conversation.actor == null and
		FileAccess.get_file_as_string(SLOT) == înainte, "Esc revine la mers fără să scrie")
	var evenimente: Dictionary = joc.story.data.bells.events.duplicate(true)
	joc._personal_scene(pagină)
	if alegere == 0:
		joc.personal_actions[0].pressed.emit()
	else:
		tastă(KEY_2)
	cere(joc.story.data.bells.events == evenimente and
		joc.story.data.personal_encounters == {"achim": alegere}, "Alegere fără mutarea questurilor")
	cere(text_vizibil(Linie.STORIES.achim[3 + alegere][1]), "Răspunsul rostit rămâne primul")
	tastă(KEY_ENTER)
	var observație := Întâlniri.observation("achim", alegere)
	cere(not observație.is_empty() and text_vizibil(observație), "Urmarea mută în interfață")
	tastă(KEY_ESCAPE)
	var disc := Joc.Journey.new()
	cere(disc.resume(SLOT) and Întâlniri.answer(disc.data, "achim") == alegere,
		"Răspunsul poate fi reîncărcat din fișier")
	var nou := devine.duplicate(true)
	nou[Întâlniri.STATE] = disc.data.get(Întâlniri.STATE)
	popas(nou)
	var sosit := montat("Achim")
	if sosit == null: return
	pagină = apropie(sosit)
	cere(not pagină.is_empty(), "Oferta rămâne disponibilă după schimbarea ipostazei")
	if pagină.is_empty(): return
	joc._personal_scene(pagină)
	cere(joc.personal_actions.size() == 1 and text_vizibil(Linie.STORIES.achim[3 + alegere][1]),
		"Cealaltă ipostază își amintește răspunsul")
	tastă(KEY_ENTER)
	cere(text_vizibil(observație), "Urmarea corectă reapare în cealaltă ipostază")
	tastă(KEY_ESCAPE)

func _rulează() -> void:
	joc.slot = SLOT
	root.add_child(joc)
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	joc.valley.set_physics_process(false)
	probă_text()

	var fără_nume: Dictionary = DRUM.save({"fate": "bell"})
	var taie := false
	for id in fără_nume.bells.events.keys():
		taie = taie or id == "copper.achim"
		if taie:
			fără_nume.gold -= Joc.Journey.Bells.reward(id, fără_nume.bells.events[id])
			fără_nume.bells.events.erase(id)
	fără_nume.bells.anchor = "copper.entry"
	var numit: Dictionary = DRUM.save({"fate": "sluice"})
	var plătit: Dictionary = Tărâm.arrived({"fate": "bell"})
	var rămas: Dictionary = Tărâm.arrived({"fate": "sluice"})
	probă_alegeri(fără_nume, FĂRĂ_NUME, 0, numit)
	probă_alegeri(fără_nume, FĂRĂ_NUME, 1, plătit)

	popas(numit)
	var actor := montat("Achim")
	if actor != null: probă_mișcare(actor)
	popas(rămas)
	cere(not joc.valley.region.people.has("Achim"), "Achim nerăpit nu apare în Tărâm")
	var plecat: Dictionary = DRUM.save({"fate": "bell"})
	popas(plecat)
	cere(not joc.valley.region.people.has("Achim"), "După plată, Achim dispare din luncă")
	DirAccess.remove_absolute(SLOT)
	joc.free()
	print("Achim: %d verificări, %d poziții, %d erori." % [verificări, poziții, erori])
	quit(1 if erori else 0)
