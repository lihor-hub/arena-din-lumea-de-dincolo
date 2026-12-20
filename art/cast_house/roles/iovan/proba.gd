extends SceneTree
## Proba lui Iovan în proiectul privat asamblat. Adaugă -- <director> pentru capturi.
## Târgul (mască, glugă, guler), lupta „bell” (coif, funie) și Tărâmul (cap descoperit, șorț).

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const CourtStory = preload("res://regions/court/story.gd")
const Court = preload("res://regions/court/encounters.gd")
const Stage = preload("res://regions/court/encounters/stage.gd")
const Fighter = preload("res://fighter.gd")
const BeyondFixture = preload("res://regions/beyond/story/tests/fixture.gd")
const SLOT := "user://proba-iovan.json"
const NAME := "Iovan"
const ID := "iovan"
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	return ok

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func click(button: Button) -> void:
	var location := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = location
	move.global_position = location
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = location
		event.global_position = location
		event.pressed = down
		root.push_input(event, true)

func text_visible(words: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == words: return true
	return false

func approach(actor: Node3D) -> bool:
	for distance in [1.50, 1.15, 1.9, 2.4]:
		for i in 12:
			var spot: Vector3 = actor.position + Vector3.BACK.rotated(Vector3.UP, i * TAU / 12) * distance
			if not game.valley.can_walk(spot): continue
			game.valley.hero.position = spot
			game.valley._navigate(false)
			game._update_personal_prompt()
			for page in Personal.nearby(game.valley, game.story):
				if page.id == ID: return true
	return false

func open_page() -> void:
	var pages := Personal.nearby(game.valley, game.story)
	press(KEY_H)
	if pages.size() > 1:
		for i in pages.size():
			if pages[i].id == ID:
				press(KEY_1 + i)
				break

func capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for frame in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, "Captură: " + filename)

func overlay(node: Node3D) -> bool:
	return node.has_node("CastHouseOverlay") and node.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY

## Târgul până la Sava; clopotnița după cum cere ramura.
func market(belfry := -1) -> Dictionary:
	var journey := Journey.new()
	journey.data.eve = Journey.Midsummer.STEPS.size()
	journey.data.q = Journey.Tale.STEPS.size()
	for i in Journey.Tale.STEPS.size():
		var step: Dictionary = Journey.Tale.STEPS[i]
		if step.has("boss"): journey.data.gold += 25
		if step.has("choices"): journey.data.choices[str(i)] = 0
	check(journey.start_bells(), "Continuarea după epilog.")
	for id in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca", "valley.slate"]:
		check(journey.resolve_bell(id, 0), "Pregătire: " + id)
	check(journey.travel_bells("market") == "court.entry", "Pragul Târgului.")
	for guard in 40:
		if journey.data.bells.events.has("court.cantor"): break
		var next := ""
		for id in CourtStory.EVENTS:
			if id == "court.belfry" or journey.data.bells.events.has(id): continue
			if Journey.Bells.available(journey.data, id):
				next = id
				break
		if next.is_empty(): break
		journey.resolve_bell(next, 0)
	check(journey.data.bells.events.has("court.cantor"), "Sava a fost ascultat.")
	if belfry >= 0:
		check(Journey.Bells.available(journey.data, "court.belfry") and journey.resolve_bell("court.belfry", belfry),
			"Clopotnița cu rezultatul %d." % belfry)
	return journey.data

func begin(data: Dictionary) -> bool:
	var saved := Journey.new()
	saved.data = data
	if not check(saved.save(Journey.START, SLOT) and game.story.resume(SLOT), "Deschiderea salvării."): return false
	game._begin()
	game.valley.set_physics_process(false)
	return true

func prove_voice(original: Array) -> void:
	var wanted := [original[2], original[3][1], original[4][1]]
	var found: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME and words in wanted: found.append(words))
	check(found.size() == 3, "Manifestul păstrează cele trei replici canonice.")
	var available := 0
	for words: String in wanted:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, null, true)
		check(game.voice.stream != null and game.voice.stream.get_length() > 0, "Vocea canonică se încarcă.")
		available += 1
	game.voice.clear()
	print("Iovan: %d/3 replici prezente în banca locală." % available)

func encounter(actor: Node3D, answer: int, tag: String, original: Array, entry: Array) -> void:
	if not check(approach(actor), tag + ": apropiere cu vizibilitate."): return
	if answer == 0: await capture(tag + "-joc.png")
	var before := game.story.data.duplicate(true)
	open_page()
	check(game.mode == "personal" and text_visible(original[2]) and text_visible(entry[1]) and
		game.valley.conversation.actor == actor, tag + ": H deschide portretul actorului.")
	await capture(tag + "-portret.png")
	press(KEY_ESCAPE)
	check(game.mode == "walk" and game.story.data == before, tag + ": Esc revine fără scriere.")
	open_page()
	if answer == 0:
		press(KEY_1)
	else:
		await process_frame
		click(game.personal_actions[1])
	check(text_visible(original[3 + answer][1]), tag + ": replica originală a ramurii.")
	press(KEY_ENTER)
	var observation := Personal.observation(ID, answer)
	check(not observation.is_empty() and text_visible(observation) and
		game.ui.Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
		tag + ": observația se vede și încape.")
	await capture(tag + "-alegere-%d.png" % answer)
	check(not Personal.record(game.story.data, ID, 1 - answer), tag + ": alegerea se scrie o dată.")
	var saved := Journey.new()
	check(saved.resume(SLOT) and Personal.answer(saved.data, ID) == answer, tag + ": alegerea revine din JSON.")
	for key in [Personal.STATE, "x", "z"]:
		before.erase(key)
		saved.data.erase(key)
	check(before == saved.data, tag + ": întâlnirea nu mută pricinile.")
	press(KEY_ESCAPE)

func prove_court(original: Array, entry: Array) -> void:
	for belfry in [-1, 0, 1, 2]:
		if not begin(market(belfry)): return
		var actor = game.valley.region.people.get(NAME)
		var present: bool = belfry in [-1, 1]
		check((actor != null) == present, "Iovan apare la clopotniță doar înainte de luptă sau după slove (%d)." % belfry)
		if actor == null: continue
		check(overlay(actor.head) and overlay(actor.torso) and overlay(actor.arms[0]) and overlay(actor.arms[1])
			and overlay(actor.elbows[0]) and not actor.elbows[1].has_node("CastHouseOverlay"),
			"Gluga, gulerul, căpăcelele și manșeta în Târg.")
		var mask := 0
		for child in actor.head.get_children():
			if child is MeshInstance3D and child.visible: mask += 1
		check(mask >= 3 and (actor.face_skin == null or not actor.face_skin.is_visible_in_tree()), "Masca rămâne, chipul canonic rămâne ascuns.")
		check(actor.prop.get_parent() != null and actor.look.prop == "tally", "Răbojul rămâne în mână.")
		var hand: Node = actor.prop.get_parent()
		for t in [.2, .9, 1.7]:
			actor.clock = t
			actor._process(.016)
		check(actor.prop.get_parent() == hand and overlay(actor.arms[0]) and overlay(actor.elbows[0])
			and actor.elbows[0].get_node("CastHouseOverlay").global_transform.is_equal_approx(actor.elbows[0].global_transform),
			"Piesele urmăresc brațul în gest; priza rămâne.")
		if belfry == -1:
			game.valley.yaw = .42
			game.valley._update_camera(1)
			await encounter(actor, 0, "targ", original, entry)
		elif belfry == 1:
			await encounter(actor, 1, "targ-slove", original, entry)
		for other in game.valley.region.people:
			if other == NAME: continue
			var person = game.valley.region.people[other]
			check(not person.head.has_node("CastHouseOverlay") or Personal.speaker_id(other) != ID,
				"Geometria rămâne pe cheia lui Iovan: " + other)

func prove_bout() -> void:
	var data := Journey.new().data
	var bout := Court.make_bout("", data, "bell")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	var foe = bout.foes[0]
	var rig: Fighter = foe.rig
	check(overlay(rig.head) and overlay(rig.chest) and overlay(rig.arms[1]), "Coiful, funia și manșeta pe Straja clopotului.")
	rig.pose(0.0)
	var marked: Array[Vector3] = []
	for point in rig.hurt: marked.append(rig.to_local(point))
	for layer in rig.find_children("CastHouseOverlay", "Node3D", true, false): layer.free()
	rig.set_meta(&"cast_house_layers", null)
	rig.pose(0.0)
	var bare: Array[Vector3] = []
	for point in rig.hurt: bare.append(rig.to_local(point))
	check(marked == bare and rig.max_hp == 138, "Volumul de lovire și viața rămân canonice fără straturi.")
	bout.free()
	bout = Court.make_bout("", data, "bell")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	await capture("lupta.png")
	bout.free()
	var other := Court.make_bout("", data, "ledger")
	root.add_child(other)
	var clean := true
	for unit in other.foes:
		if unit.rig.head.has_node("CastHouseOverlay"): clean = false
	check(clean, "Ceilalți străjeri nu primesc coiful lui Iovan.")
	other.free()

func prove_beyond(original: Array, entry: Array, answer: int) -> void:
	var data := BeyondFixture.arrived({"style": 0, "brothers": 1})
	if not begin(data): return
	var actor = game.valley.region.people.get(NAME)
	if not check(actor != null, "Iovan în Tărâm, la piatra turnătorului."): return
	check(overlay(actor.head) and overlay(actor.torso) and overlay(actor.elbows[0])
		and not actor.arms[0].has_node("CastHouseOverlay"), "Legătoarea, șorțul și manșeta în Tărâm.")
	var mesh: MeshInstance3D = actor.face_skin
	check(mesh.is_visible_in_tree(), "Capul rămâne descoperit, cu chipul canonic.")
	for label in ["Jaw", "Blink", "Gaze"]:
		check(mesh.find_blend_shape_by_name(label) >= 0, "Control facial: " + label)
	check(actor.prop.get_parent() == actor.wrists[1], "Limba de clopot rămâne în priza canonică.")
	game.valley.yaw = -.64
	game.valley._update_camera(1)
	await encounter(actor, answer, "taram", original, entry)

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	var original: Array = Stories.STORIES[ID]
	var entry := Personal.entry(ID)
	check(entry[0] == NAME and entry[1] == "Semiluna arsă pe manșeta de piele" and entry.slice(2) == original.slice(2)
		and Personal.speaker_id(NAME) == ID, "Titlul nou; vorbitorul, replicile și alegerile canonice.")
	prove_voice(original)
	await prove_court(original, entry)
	await prove_bout()
	await prove_beyond(original, entry, 0)
	await prove_beyond(original, entry, 1)
	DirAccess.remove_absolute(SLOT)
	game.queue_free()
	await process_frame
	print("Iovan: %d erori." % failures)
	quit(1 if failures else 0)
