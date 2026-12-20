extends SceneTree
## Proba Maicii de Aramă în proiectul privat asamblat. Adaugă -- <director> pentru capturi.
## Martora de la roată (năframa cu nodul, locul gol al plăcii, poala udă) și Maica din lupta
## de sub stăvilar (tiparul cu năframa turnată, sfoara plăcii, crăpătura cu in).

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const Bells = Journey.Bells
const Personal = Game.PersonalEncounters
const Stories = preload("res://atelier/portraits/regions.gd")
const Copper = preload("res://regions/copper/story.gd")
const Encounters = preload("res://regions/copper/encounters.gd")
const Fighter = preload("res://fighter.gd")
const GlassFixture = preload("res://regions/glass/story/tests/fixture.gd")
const SLOT := "user://proba-maica.json"
const NAME := "Maica de Aramă"
const ID := "maica"
const TITLE := "Mărgica de aramă, cu ața înverzită de apă"
const ROUTE := {"copper.convoy_guard": 2, "copper.convoy": 0, "copper.achim": 0, "copper.braces": 1,
	"copper.sluice": 0, "copper.forge": 0}
var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("  ok · ", label)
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

func overlay(node: Node3D) -> bool:
	return node.has_node("CastHouseOverlay") and node.get_node("CastHouseOverlay").transform == Transform3D.IDENTITY

func capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return
	for frame in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, "Captură: " + filename)

## Câmpia până la roată, prin regulile catalogului; `guardian` alege deznodământul de sub roată.
## `through_sheet` continuă până la foaia minerilor, fără vorba Maicii.
func plain(guardian: int, through_sheet := false) -> Dictionary:
	var d: Dictionary = GlassFixture.save({"fate": "legacy"})
	var record: Dictionary = d.bells.events
	for id in record.keys():
		if String(id).begins_with("copper."): record.erase(id)
	var answers := ROUTE.duplicate()
	answers["copper.guardian"] = guardian
	for guard in 80:
		if record.has("copper.guardian") and not through_sheet: break
		if record.has("copper.sheet"): break
		var next := ""
		for id in Copper.EVENTS:
			if Copper.EVENTS[id].get("optional", false) or id == "copper.maica": continue
			if Bells.available(d, id):
				next = id
				break
		if next.is_empty(): break
		var value: int = answers.get(next, 0)
		if not Copper.allows_answer(record, next, value):
			for i in Bells.choices(Bells.event(next)):
				if Copper.allows_answer(record, next, i):
					value = i
					break
		record[next] = value
		d.gold += Bells.reward(next, value)
	d.bells.region = "copper"
	d.bells.floor = "foundry"
	d.bells.anchor = "copper.entry"
	check(record.get("copper.guardian", -1) == guardian and record.has("copper.sheet") == through_sheet,
		"Câmpia cu roata %d%s." % [guardian, " și foaia" if through_sheet else ""])
	return d

func begin(data: Dictionary) -> bool:
	var saved := Journey.new()
	saved.data = data
	if not check(Journey.valid(data.duplicate(true)) and saved.save(Journey.START, SLOT) and game.story.resume(SLOT),
		"Salvarea validă se deschide."): return false
	game._begin()
	game.valley.set_physics_process(false)
	return true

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

func prove_voice(original: Array) -> void:
	var wanted := [original[2], original[3][1], original[4][1]]
	var found: Array[String] = []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == NAME and words in wanted: found.append(words))
	check(found.size() == 3, "Manifestul păstrează cele trei replici canonice pentru voce.")
	var available := 0
	for words: String in wanted:
		if not game.voice.index.has(words.sha256_text()): continue
		game.voice.prepare(words, null, true)
		check(game.voice.stream != null and game.voice.stream.get_length() > 0, "Vocea canonică se încarcă.")
		available += 1
	game.voice.clear()
	print("Maica: %d/3 replici prezente în banca locală." % available)

func prove_actor(actor) -> void:
	check(overlay(actor.head) and overlay(actor.torso) and overlay(actor.hips), "Năframa, pieptul și poala pe martoră.")
	for joint in [actor.arms[0], actor.arms[1], actor.elbows[0], actor.elbows[1], actor.wrists[0], actor.wrists[1], actor.ankles[0], actor.ankles[1]]:
		check(not joint.has_node("CastHouseOverlay"), "Fără strat pe " + joint.name)
	var mesh: MeshInstance3D = actor.face_skin
	check(mesh != null and mesh.is_visible_in_tree(), "Chipul canonic rămâne vizibil.")
	if mesh:
		for label in ["Jaw", "Blink", "Gaze"]:
			check(mesh.find_blend_shape_by_name(label) >= 0, "Control facial: " + label)
	check(actor.look.prop == "none" and actor.look.hat == "marama", "Fără unealtă adăugată; marama rămâne.")
	# Mărgica și nodul nu ating umerii nici când capul se mișcă în gest.
	var knot: Node3D = actor.head.get_node("CastHouseOverlay")
	var low := INF
	for t in [.2, .9, 1.7, 3.1, 5.3]:
		actor.clock = t
		actor._process(.05)
		for mi in knot.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = mi.global_transform * mi.get_aabb()
			low = minf(low, box.position.y)
		check(knot.global_transform.is_equal_approx(actor.head.global_transform), "Năframa urmează capul în gest (t=%.1f)." % t)
	var shoulder: float = actor.arms[1].global_position.y
	print("Maica: cel mai jos punct al năframei %.3f, umărul %.3f." % [low, shoulder])

func encounter(actor: Node3D, answer: int, tag: String, original: Array, entry: Array) -> void:
	if not check(approach(actor), tag + ": apropiere cu vizibilitate."): return
	game.valley._update_camera(1)
	await capture(tag + "-joc.png")
	var before := game.story.data.duplicate(true)
	open_page()
	check(game.mode == "personal" and text_visible(original[2]) and text_visible(entry[1]) and
		game.valley.conversation.actor == actor, tag + ": H deschide portretul cu titlul nou.")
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
	check(before == saved.data, tag + ": întâlnirea nu mută pricinile (copper.maica rămâne neatins).")
	check(Bells.available(saved.data, "copper.maica"), tag + ": vorba Maicii de la roată rămâne disponibilă.")
	press(KEY_ESCAPE)

func prove_plain(original: Array, entry: Array) -> void:
	for guardian in [0, 1, 2]:
		if not begin(plain(guardian)): return
		var actor = game.valley.region.people.get(NAME)
		check((actor != null) == (guardian in [0, 1]), "Martora apare la roată numai după ruptură sau plăcuță (%d)." % guardian)
		for other in game.valley.region.people:
			if other == NAME: continue
			check(not game.valley.region.people[other].head.has_node("CastHouseOverlay") or Personal.speaker_id(other) != ID,
				"Geometria rămâne pe cheia Maicii: " + other)
		if actor == null: continue
		prove_actor(actor)
		game.valley.yaw = .42 if guardian == 0 else -.5
		await encounter(actor, guardian, "roata-%d" % guardian, original, entry)
	if begin(plain(0, true)):
		check(game.valley.region.people.get(NAME) == null, "După foaia minerilor Maica nu mai e la roată; locul gol nu primește trup.")

func prove_bout() -> void:
	var data := Journey.new().data
	var bout := Encounters.make_bout("", data, "guardian")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	var foe = bout.foes[0]
	var rig: Fighter = foe.rig
	check(foe.role == "mother" and overlay(rig.head) and overlay(rig.chest), "Tiparul și cămașa pe Maica din luptă.")
	check(not rig.arms[1].has_node("CastHouseOverlay") and not rig.legs[2].has_node("CastHouseOverlay"), "Brațele și picioarele rămân canonice.")
	var eyes := 0
	for child in rig.head.get_children():
		if child is MeshInstance3D and child.visible and child.name != "CastHouseOverlay": eyes += 1
	check(eyes >= 5, "Capul de aramă, ochii și urechile tiparului rămân vizibile (%d)." % eyes)
	rig.pose(0.0)
	var marked: Array[Vector3] = []
	for point in rig.hurt: marked.append(rig.to_local(point))
	var hp := rig.max_hp
	for layer in rig.find_children("CastHouseOverlay", "Node3D", true, false): layer.free()
	rig.set_meta(&"cast_house_layers", null)
	rig.pose(0.0)
	var bare: Array[Vector3] = []
	for point in rig.hurt: bare.append(rig.to_local(point))
	check(marked == bare and hp == 128, "Volumul de lovire și viața (128) rămân canonice fără straturi.")
	bout.free()
	bout = Encounters.make_bout("", data, "guardian")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	await capture("lupta.png")
	bout.free()
	for key in ["convoy", "levee"]:
		var other := Encounters.make_bout("", data, key)
		root.add_child(other)
		other.begin()
		var clean := true
		for unit in other.foes:
			if unit.rig.head.has_node("CastHouseOverlay") or unit.rig.chest.has_node("CastHouseOverlay"): clean = false
		check(clean, "Adversarii din %s nu primesc piesele Maicii." % key)
		other.free()

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	var original: Array = Stories.STORIES[ID]
	var entry := Personal.entry(ID)
	check(entry[0] == NAME and entry[1] == TITLE and entry.slice(2) == original.slice(2)
		and Personal.speaker_id(NAME) == ID and original[1] == "Mărgică de aramă în năframă",
		"Titlul nou; vorbitorul, replicile, alegerile și indiciul canonic păstrate.")
	prove_voice(original)
	await prove_plain(original, entry)
	await prove_bout()
	DirAccess.remove_absolute(SLOT)
	game.queue_free()
	await process_frame
	print("Maica: %d erori." % failures)
	quit(1 if failures else 0)
