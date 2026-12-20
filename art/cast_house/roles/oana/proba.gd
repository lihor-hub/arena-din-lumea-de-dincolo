extends SceneTree
## Probă de montaj și întâlnire pentru Oana din stuf. Rulează din copia privată a jocului asamblat:
## godot --headless --path <copie>/godot --script res://tests/oana_test.gd

const Joc = preload("res://campaign.gd")
const Întâlniri = Joc.PersonalEncounters
const Linie = preload("res://atelier/portraits/regions.gd")
const Actor = preload("res://regions/copper/people/actor.gd")
const Câmpie = preload("res://regions/copper/people.gd")
const Fapte = preload("res://regions/copper/story/facts.gd")
const Tărâm = preload("res://regions/beyond/story/tests/fixture.gd")
const DRUM = preload("res://regions/glass/story/tests/fixture.gd")
const SLOT := "user://proba-oana.json"
const OANA := "Oana din stuf"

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
	printerr("EȘEC: " + mesaj)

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
	for i in 16:
		var unghi := i * TAU / 16
		for distanță in [1.32, 1.0, 1.7]:
			var loc: Vector3 = actor.position + Vector3(sin(unghi), 0, cos(unghi)) * float(distanță)
			if not joc.valley.region.can_stand(loc): continue
			joc.valley.hero.position = loc
			for pagină in Întâlniri.nearby(joc.valley, joc.story):
				if pagină.actor == actor: return pagină
	return {}

func montat() -> Actor:
	var actor := joc.valley.region.people.get(OANA) as Actor
	cere(actor != null, "Actorul real al Oanei există în Câmpie")
	if actor == null: return null
	cere(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"Năframa și pieptarul sunt montate pe actorul din joc")
	cere(actor.tool == "cup" and actor.prop.get_parent() == actor.grip and
		actor.grip.get_parent() == actor.wrists[1], "Cana rămâne în priza canonică")
	cere(actor.face_skin.find_blend_shape_by_name("Blink") >= 0 and
		actor.face_skin.find_blend_shape_by_name("Gaze") >= 0, "Clipit și privire pe chipul canonic")
	for nod in actor.head.get_node("CastHouseOverlay").find_children("*", "MeshInstance3D", true, false):
		cere(nod.get_aabb().size.length() < .7, "Piesele de cap au măsură de cap")
	return actor

func probă_mișcare(actor: Actor) -> void:
	var martor := Câmpie.create_actor(OANA, {}) as Actor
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
	var aceeași := true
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
		aceeași = aceeași and actor.prop.global_transform.is_equal_approx(martor.prop.global_transform) \
			and actor.head.global_transform.is_equal_approx(martor.head.global_transform) \
			and actor.torso.global_transform.is_equal_approx(martor.torso.global_transform)
		poziții += 1
	cere(aceeași, "Montajul nu mișcă priza, capul sau trunchiul")
	cere(max_lucru > .95 and max_clipit > .95 and max_privire > .1 and max_gură > .8,
		"Gestul cănii, clipitul, privirea și gura au variație măsurată")
	martor.free()

func probă_text() -> void:
	var canon: Array = Linie.STORIES.oana
	var rând := Întâlniri.entry("oana")
	cere(Întâlniri.speaker_id(OANA) == "oana", "Vorbitorul are cheia oana")
	cere(rând[0] == canon[0] and rând[2] == canon[2] and rând[3] == canon[3] and rând[4] == canon[4],
		"Nume, replică și opțiuni păstrate integral")
	cere(rând[1] == "Cana și buzunarul de pe pieptar" and canon[1] == "Cană cu toarta spre ușă",
		"Titlul nou schimbă numai indiciul portretului")
	var voci := []
	Întâlniri.collect_voice_lines(func(nume: String, cuvinte: String):
		if nume == OANA: voci.append(cuvinte))
	cere(voci == [canon[2], canon[3][1], canon[4][1]], "Inventarul vocal canonic, fără replici noi")
	cere(Întâlniri.answer({Întâlniri.STATE: {"oana": "1"}}, "oana") == -1,
		"Datele opționale de tip greșit nu ascund opțiunile")
	for i in 2:
		var text := Întâlniri.observation("oana", i)
		cere(not text.is_empty() and text not in voci, "Observația %d e mută și separată de voce" % i)

func probă_alegere(date: Dictionary, alegere: int, revenire: Dictionary) -> void:
	popas(date.duplicate(true))
	var actor := montat()
	if actor == null: return
	var pagină := apropie(actor)
	cere(pagină.get("id") == "oana", "Oferta e accesibilă lângă Oana")
	if pagină.is_empty(): return
	joc._save()
	var înainte := FileAccess.get_file_as_string(SLOT)
	joc._personal_scene(pagină)
	cere(joc.personal_actions.size() == 2 and text_vizibil(Linie.STORIES.oana[2]),
		"Salvarea fără întâlniri are ambele alegeri")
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
		joc.story.data.personal_encounters == {"oana": alegere}, "Alegerea nu mută questurile")
	cere(text_vizibil(Linie.STORIES.oana[3 + alegere][1]), "Răspunsul rostit rămâne primul")
	tastă(KEY_ENTER)
	var observație := Întâlniri.observation("oana", alegere)
	cere(text_vizibil(observație), "Urmarea mută %d apare după răspuns" % alegere)
	tastă(KEY_ESCAPE)
	var disc := Joc.Journey.new()
	cere(disc.resume(SLOT) and Întâlniri.answer(disc.data, "oana") == alegere,
		"Răspunsul %d se reîncarcă din fișier" % alegere)
	var nou := revenire.duplicate(true)
	nou[Întâlniri.STATE] = disc.data.get(Întâlniri.STATE)
	popas(nou)
	actor = montat()
	if actor == null: return
	pagină = apropie(actor)
	cere(not pagină.is_empty(), "Oferta rămâne după schimbarea locului")
	if pagină.is_empty(): return
	joc._personal_scene(pagină)
	cere(joc.personal_actions.size() == 1 and text_vizibil(Linie.STORIES.oana[3 + alegere][1]),
		"În alt loc își amintește răspunsul %d" % alegere)
	tastă(KEY_ENTER)
	cere(text_vizibil(observație), "Urmarea corectă reapare")
	tastă(KEY_ESCAPE)

func în_câmpie(date: Dictionary) -> Dictionary:
	date.bells.anchor = "copper.entry"
	return date

func taie_după(date: Dictionary, ultimul: String) -> Dictionary:
	var taie := false
	for id in date.bells.events.keys():
		if taie:
			date.gold -= Joc.Journey.Bells.reward(id, date.bells.events[id])
			date.bells.events.erase(id)
		taie = taie or id == ultimul
	return în_câmpie(date)

func _rulează() -> void:
	joc.slot = SLOT
	root.add_child(joc)
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	joc.valley.set_physics_process(false)
	probă_text()

	# Primirea oamenilor de la car: adăpostul, fără adunare.
	var adăpost := taie_după(DRUM.save({"fate": "sluice"}), "copper.convoy")
	cere(Fapte.gathering(adăpost.bells.events).is_empty(), "Starea timpurie nu are adunare")
	# O stare cu adunare: Oana stă la locul obștii.
	var adunare := {}
	var plin: Dictionary = DRUM.save({"fate": "sluice"})
	for ultimul in plin.bells.events.keys():
		var încercare := taie_după(plin.duplicate(true), ultimul)
		if not Fapte.gathering(încercare.bells.events).is_empty():
			adunare = încercare
			break
	cere(not adunare.is_empty(), "Există o stare cu adunare în ruta stăvilarului")
	var după_plată := în_câmpie(DRUM.save({"fate": "bell"}))
	probă_alegere(adăpost, 0, adunare if not adunare.is_empty() else după_plată)
	probă_alegere(adăpost, 1, după_plată)

	for stare in [adăpost, adunare, după_plată]:
		if stare.is_empty(): continue
		popas(stare.duplicate(true))
		var actor := montat()
		if actor == null: continue
		var loc: String = Fapte.gathering(stare.bells.events)
		print("Oana la ", "copper.shelter" if loc.is_empty() else loc, ", Achim prezent: ",
			joc.valley.region.people.has("Achim"))
	popas(adăpost.duplicate(true))
	var mișcat := montat()
	if mișcat != null: probă_mișcare(mișcat)
	var munte: Dictionary = DRUM.save({"fate": "bell"})
	munte.bells.region = "glass"
	munte.bells.floor = "ridge"
	munte.bells.anchor = "glass.entry"
	popas(munte)
	cere(not joc.valley.region.people.has(OANA), "În Munții de Sticlă Oana nu are corp")
	popas(Tărâm.arrived({"fate": "bell"}))
	cere(not joc.valley.region.people.has(OANA), "În Tărâm Oana nu are corp")
	DirAccess.remove_absolute(SLOT)
	joc.free()
	print("Oana: %d verificări, %d poziții, %d erori." % [verificări, poziții, erori])
	quit(1 if erori else 0)
