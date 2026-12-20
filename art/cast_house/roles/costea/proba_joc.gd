extends SceneTree
## Rulează în copia asamblată cu -s res://proba_joc.gd și XDG privat.

const Game := preload("res://campaign.gd")
const Personal := Game.PersonalEncounters
const Source := preload("res://atelier/portraits/valley.gd")
const Region := preload("res://regions/region_space.gd")
const GlassStory := preload("res://regions/glass/story.gd")
const SLOT := "user://costea-test.json"
var erori := 0
var probe := 0

static func stare(regiune: String, etaj: String, events: Dictionary, decizie := 1) -> Dictionary:
	return {
		"choices": {"17":1, "19":1}, "decisions": {"15":decizie}, "answers": [1],
		"bells": {"active":true, "tracking":true, "region":regiune,
			"floor":etaj, "anchor":regiune+".entry", "events":events},
	}

static func ipostaze() -> Dictionary:
	return {
		"custodie": stare("court", "market", {"court.verdict":0}, 0),
		"muncă": stare("court", "market", {"court.verdict":1}),
		"luncă": stare("copper", "foundry", {"court.costea":0, "copper.trail":0}),
		"oglindă": stare("glass", "ridge", {
			GlassStory.MARKER:0, "copper.trail":0, "glass.luca":0}),
		"prag": stare("glass", "ridge", {
			GlassStory.MARKER:0, "copper.trail":0, "glass.luca":0, "glass.costea":1}),
		"priveghi": stare("beyond", "village", {"glass.brothers":1, "beyond.smaranda":0}),
		"roată": stare("beyond", "village", {
			"glass.brothers":1, "beyond.smaranda":0, "beyond.vigil":1, "valley.oath":1}),
	}

func _initialize() -> void:
	call_deferred("_run")

func verifică(ok: bool, mesaj: String) -> void:
	probe += 1
	if ok: return
	erori += 1
	push_error(mesaj)

func afișează(joc, text: String) -> bool:
	for etichetă in joc.ui.page.get_children():
		if etichetă is Label and etichetă.text == text: return true
	return false

func montaj(actor, context: String) -> void:
	verifică(is_instance_valid(actor), "Actor absent: "+context)
	if not is_instance_valid(actor): return
	verifică(actor.head.has_node("CastHouseOverlay") and actor.torso.has_node("CastHouseOverlay"),
		"Piesele sunt montate: "+context)
	for key in ["Blink", "Gaze", "LookUp", "Brow", "Round"]:
		verifică(actor.face_skin.find_blend_shape_by_name(key) >= 0, "Canal "+key+": "+context)
	var grip: Node = actor.prop.get_parent()
	verifică(actor.wrists[1].is_ancestor_of(actor.prop), "Prinderea originală: "+context)
	var rig: Node = actor.head.get_node("AtelierExpressions")
	actor.pupils[0].position.x = .0014
	actor.pupils[1].position.x = .0014
	actor.eyelids.set_blend_shape_value(0, .0)
	rig._process(0)
	var gaze: int = actor.face_skin.find_blend_shape_by_name("Gaze")
	verifică(absf(actor.face_skin.get_blend_shape_value(gaze) - .5) < .02,
		"Privirea scrie în blend shape: "+context)
	actor.eyelids.set_blend_shape_value(0, .83)
	rig._process(0)
	var blink: int = actor.face_skin.find_blend_shape_by_name("Blink")
	verifică(absf(actor.face_skin.get_blend_shape_value(blink) - .83) < .02,
		"Clipitul scrie în blend shape: "+context)
	var strat: Node3D = actor.head.get_node_or_null("CastHouseOverlay")
	if strat:
		var punctual := strat.global_position
		var ochi := actor.eye_position() as Vector3
		actor.head.rotation.y += .30
		verifică(strat.global_position.distance_to(punctual) < .001 and
			(actor.eye_position() as Vector3).distance_to(ochi) > .015, "Pivotul capului: "+context)
	actor.set_process(false)
	var limite := Vector2(INF, -INF)
	for i in 720:
		if i == 480:
			actor.react(true)
			actor.speak(true)
		actor._process(1.0/60)
		var talpă := INF
		for sole in actor.soles:
			talpă = minf(talpă, actor.to_local(sole.global_position).y)
		limite.x = minf(limite.x, talpă)
		limite.y = maxf(limite.y, talpă)
	verifică(limite.x > -.025 and limite.y < .06, "Contact jos: "+context+" "+str(limite))
	verifică(actor.prop.get_parent() == grip, "Lanțul uneltei rămâne la mișcare: "+context)
	actor.speak(false)
	actor.react(false)

func _run() -> void:
	var joc := Game.new()
	joc.slot = SLOT
	root.add_child(joc)
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	var vale := joc.valley
	vale.set_physics_process(false)
	var actor = vale.villagers.costea
	montaj(actor, "vale")
	var canon: Array = Source.STORIES.costea
	var intrare := Personal.entry("costea")
	verifică(intrare[0] == canon[0] and intrare.slice(2) == canon.slice(2),
		"Vorbitorul, replica, opțiunile și răspunsurile rămân canonice")
	verifică(Personal.speaker_id("Costea") == "costea" and
		Personal.speaker_id("Vătaful Costea") == "costea", "Aliasurile citesc aceeași cheie")
	var voce := 0
	for text: String in [canon[2], canon[3][1], canon[4][1]]:
		voce += int(joc.voice.index.has(text.sha256_text()))
	print("Intrări în banca de voci pentru întâlnirea personală: %d/3" % voce)
	verifică(Personal.answer({Personal.STATE: false}, "costea") == -1 and
		Personal.answer({Personal.STATE: {"costea":"1"}}, "costea") == -1, "Date vechi și valori greșite")
	actor.show()
	var deschidere: Array[Dictionary] = []
	for i in 8:
		var deplasare := Vector3(sin(TAU*i/8),0,cos(TAU*i/8)) * 1.1
		vale.hero.position = actor.position + deplasare
		deschidere = Personal.nearby(vale, joc.story).filter(func(p): return p.id == "costea")
		if not deschidere.is_empty(): break
	verifică(not deschidere.is_empty(), "Oferta reală la apropiere și linie vizuală")
	var pagină := Personal.scene("costea", "Vătaful Costea", actor, "costea")
	if not deschidere.is_empty():
		pagină = deschidere[0]
	joc.story.data.erase(Personal.STATE)
	joc._personal_scene(pagină)
	joc._personal_key(KEY_ESCAPE)
	verifică(not joc.story.data.has(Personal.STATE), "Esc nu scrie în starea întâlnirii")
	for alegere in [0,1]:
		joc.story.data.erase(Personal.STATE)
		joc._personal_scene(pagină)
		verifică(afișează(joc, canon[2]) and joc.personal_actions.size()==2, "Intrare cu două opțiuni")
		if alegere == 0:
			joc._personal_key(KEY_1)
		else:
			joc.personal_actions[1].pressed.emit()
		verifică(afișează(joc, canon[3+alegere][1]), "Răspunsul rostit: "+str(alegere))
		joc._personal_key(KEY_ENTER)
		verifică(afișează(joc, Personal.observation("costea", alegere)), "Observația: "+str(alegere))
		joc._personal_key(KEY_ESCAPE)
		var disc := Game.Journey.new()
		verifică(disc.resume(SLOT) and Personal.answer(disc.data, "costea") == alegere,
			"Alegerea persistă după încărcare: "+str(alegere))
		joc.story.data = disc.data
		joc._personal_scene(Personal.scene("costea", "Costea", actor, "costea"))
		verifică(afișează(joc, canon[3+alegere][1]) and joc.personal_actions.size()==1,
			"Aliasul redeschide răspunsul deja dat")
		verifică(not Personal.record(disc.data, "costea", 1-alegere), "A doua alegere este respinsă")
		joc._personal_key(KEY_ESCAPE)

	var seturi := ipostaze()
	for context: String in seturi:
		var scenă := Region.new()
		root.add_child(scenă)
		var initial: Dictionary = seturi[context].duplicate(true)
		scenă.build(seturi[context])
		verifică(initial == seturi[context], "Montajul nu scrie în stare: "+context)
		var prezent = scenă.people.get("Costea")
		montaj(prezent, context)
		if prezent and context in ["custodie","muncă"]:
			verifică(prezent.in_custody == (context == "custodie"), "Hotărârea aplicată la Târg")
		if context == "luncă":
			initial.bells.events.erase("copper.trail")
			scenă.restore(initial)
			verifică(not scenă.people.has("Costea"), "Costea lipsește înaintea urmei lui Luca")
		if context == "prag":
			initial.bells.events["glass.brothers"] = 1
			scenă.restore(initial)
			verifică(not scenă.people.has("Costea"), "Costea a părăsit creasta")
		if context == "roată":
			initial.bells.events["beyond.vigil"] = 0
			scenă.restore(initial)
			verifică(not scenă.people.has("Costea"), "Costea a mers la adunare")
		scenă.free()
	DirAccess.remove_absolute(SLOT)
	joc.free()
	print("Costea · %d verificări · %d erori" % [probe, erori])
	quit(1 if erori else 0)
