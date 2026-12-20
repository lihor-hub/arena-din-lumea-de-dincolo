extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Original = preload("res://atelier/portraits/valley.gd")
const Space = preload("res://regions/region_space.gd")
const SLOT := "user://proba-personala-marioara.json"

var erori := 0

func _initialize() -> void:
	execută.call_deferred()

func verifică(condiție: bool, mesaj: String) -> void:
	if not condiție:
		erori += 1
		push_error(mesaj)

func are_text(joc, text: String) -> bool:
	for element in joc.ui.page.get_children():
		if element is Label and element.text == text:
			return true
	return false

func costum(actor: Node3D, formă: String) -> void:
	var cap := actor.head.get_node_or_null("CastHouseOverlay") as Node3D
	var brâu := actor.torso.get_node_or_null("CastHouseOverlay") as Node3D
	verifică(cap != null and brâu != null, formă + " | șiret și tăbliță montate")
	verifică(actor.torso.has_node("MarioaraBlouse") and actor.hips.has_node("MarioaraHem"),
		formă + " | bluză și tiv articulate")
	for expresie in ["Blink", "Gaze", "LookUp", "Brow", "Round"]:
		verifică(actor.face_skin.find_blend_shape_by_name(expresie) >= 0, formă + " | " + expresie)
	if cap == null or brâu == null:
		return
	var poziție := cap.transform
	var transformare := cap.global_transform
	actor.head.rotation.y += .30
	verifică(cap.transform == poziție and cap.global_transform != transformare, formă + " | stratul urmărește capul")
	actor.head.rotation.y -= .30
	var driver: Node3D = actor.head.get_node("AtelierExpressions")
	actor.eyelids.set_blend_shape_value(0, .74)
	driver.call("_process", 0.0)
	var clipire: int = actor.face_skin.find_blend_shape_by_name("Blink")
	verifică(is_equal_approx(actor.face_skin.get_blend_shape_value(clipire), .74), formă + " | clipirea rămâne activă")
	actor.eyelids.set_blend_shape_value(0, 0.0)
	driver.call("_process", 0.0)

func execută() -> void:
	var joc := Game.new()
	joc.slot = SLOT
	root.add_child(joc)
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	var vale := joc.valley
	vale.set_physics_process(false)
	var fată: Node3D = vale.villagers.child
	costum(fată, "Vale")
	verifică(not vale.legend.mihai.head.has_node("CastHouseOverlay"), "Mihai își păstrează stratul propriu.")

	var cheie := Personal.outdoor_id("child", "")
	var alias := Personal.speaker_id("Mărioara")
	verifică(cheie == "marioara" and alias == cheie, "Aliasul are aceeași cheie.")
	var pagină := Personal.scene(cheie, "", fată, "child")
	var intrare := Personal.entry(cheie)
	var original: Array = Original.STORIES.marioara
	verifică(intrare[0] == original[0] and intrare.slice(2) == original.slice(2), "Replica, vocea și opțiunile canonice.")
	joc.story.data.erase(Personal.STATE)
	joc._personal_scene(pagină)
	verifică(are_text(joc, original[2]) and are_text(joc, intrare[1]), "Intrarea arată replica și indiciul.")
	joc._personal_key(KEY_ESCAPE)
	verifică(not joc.story.data.has(Personal.STATE), "Esc din salvare veche nu scrie.")
	joc.story.data[Personal.STATE] = {cheie: "greșit"}
	verifică(Personal.answer(joc.story.data, cheie) == -1, "Alegere veche invalidă.")
	for alegere in [0, 1]:
		joc.story.data.erase(Personal.STATE)
		joc._personal_scene(pagină)
		if alegere == 0:
			joc._personal_key(KEY_1)
		else:
			joc.personal_actions[1].pressed.emit()
		verifică(are_text(joc, original[3+alegere][1]), "Răspunsul rostit, ramura %d." % alegere)
		joc._personal_key(KEY_ENTER)
		verifică(are_text(joc, Personal.observation(cheie, alegere)), "Observația mută, ramura %d." % alegere)
		verifică(not Personal.record(joc.story.data, alias, 1-alegere), "Alegerea e unică și prin alias.")
		var disc := Game.Journey.new()
		verifică(disc.resume(SLOT) and Personal.answer(disc.data, alias) == alegere, "Alegerea persistă după încărcare.")
		joc._personal_key(KEY_ESCAPE)

	var ținut := Space.new()
	root.add_child(ținut)
	var date := Game.Journey.new().data
	date.bells.region = "beyond"
	date.bells.floor = "village"
	for etapă in [0, 1, 2, 3, 4]:
		# Ruta veche mută copila acasă la răspunsul numelui. Ruta nouă o ține la război.
		if etapă == 1: date.bells.events["beyond.table"] = 0
		if etapă == 2: date.bells.events["beyond.name"] = 1
		if etapă == 3:
			date.bells.events["glass.brothers"] = 0
			date.bells.events["beyond.well"] = 0
		if etapă == 4:
			date.bells.events["beyond.promise"] = 0
			date.bells.events["beyond.vigil"] = 0
			date.bells.events["valley.reunion"] = 0
		ținut.build(date)
		var copil: Node3D = ținut.people.get("Mărioara")
		if etapă in [1, 2, 3]:
			verifică(copil != null, "Tărâm | Mărioara apare la etapa %d." % etapă)
			if copil:
				costum(copil, "Tărâm %d" % etapă)
				var stație := ținut.point("beyond.name") + Vector3(1.23,0,-.62)
				if etapă == 2: stație = ținut.point("beyond.home") + Vector3(1.70,0,-.88)
				verifică(copil.position.is_equal_approx(stație), "Tărâm | locul corect la etapa %d." % etapă)
				verifică(copil.tool == "shuttle" and copil.contact != null, "Suveica și marcajul mâinii.")
		else:
			verifică(copil == null, "Tărâm | oferta urmează progresul la etapa %d." % etapă)
		ținut.free()
		if etapă < 4:
			ținut = Space.new()
			root.add_child(ținut)
	DirAccess.remove_absolute(SLOT)
	joc.free()
	print("Mărioara | %d erori" % erori)
	quit(1 if erori else 0)
