extends SceneTree
## Rulare numai într-un proiect de probă asamblat, cu XDG privat.
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Canon = preload("res://atelier/portraits/valley.gd")
const Fighter = preload("res://fighter.gd")
const Enemies = preload("res://enemies.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Bout = preload("res://regions/beyond/encounters/bout.gd")
const ID := "zmeu_batran"
const SPEAKER := "Zmeul cel Bătrân"
const LAYER := "CastHouseOverlay"
const SLOT := "user://proba-personala-zmeu.json"
var failures := 0
var game := Game.new()

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message)
	return ok

func has_line(words: String) -> bool:
	for child in game.ui.page.get_children():
		if child is Label and child.text == words: return true
	return false

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)

func approach(point: Vector3, actor: Node3D = null) -> Dictionary:
	var valley := game.valley
	for radius in [1.35, 2.4]:
		for i in 12:
			var at := point + Vector3.FORWARD.rotated(Vector3.UP, i*TAU/12)*float(radius)
			if not valley.region: at = valley.ground.surface(at)
			if not valley.can_walk(at): continue
			valley.hero.position = at
			valley._navigate(false)
			for page in Personal.nearby(valley, game.story):
				if page.id == ID and page.actor == actor: return page
	return {}

func _run() -> void:
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var valley := game.valley
	var disk_before := game.story.data.duplicate(true)
	var row: Array = Canon.STORIES[ID]
	var custom := Personal.entry(ID)
	check(custom[0] == SPEAKER and custom.slice(2) == row.slice(2) and custom[1] != row[1],
		"Indiciul se schimbă; numele, replicile și opțiunile nu.")
	var voiced := []
	Personal.collect_voice_lines(func(person: String, line: String) -> void:
		if person == SPEAKER: voiced.append(line))
	check(voiced == [row[2], row[3][1], row[4][1]], "Setul de replici pentru voce este canonic.")
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.arc = 0
	game.story.data.q = 16
	valley.set_task(game.story)
	var path := "CastHouseTraces/" + ID
	check(not valley.ground.has_node(path), "Urma nu apare înaintea pragului.")
	game.story.data.q = 17
	for q in range(17):
		var step: Dictionary = Game.Journey.Tale.STEPS[q]
		if step.has("choices"): game.story.data.choices[str(q)] = 0
		if step.has("boss"): game.story.data.gold += 25
	valley.set_task(game.story)
	var trace: Node3D = valley.ground.get_node_or_null(path)
	var point := valley.ground.surface(Game.Journey.SITES.throne)
	if check(is_instance_valid(trace), "Urma trebuie să se monteze la Scaun."):
		check(trace.position.is_equal_approx(point), "Originea urmei coincide cu ancora ofertei.")
	var page := approach(point)
	if check(not page.is_empty(), "Oferta la Scaun se poate aproxima fără actor."):
		game._personal_scene(page)
		press(KEY_ESCAPE)
		check(Personal.answer(game.story.data,ID) == -1 and game.mode == "walk", "Esc nu înregistrează o alegere.")
		for choice in [0,1]:
			game.story.data.erase(Personal.STATE)
			game._personal_scene(page)
			check(has_line(row[2]), "Replica de intrare rămâne canonică.")
			press(KEY_1 + choice)
			check(has_line(row[3+choice][1]), "Replica originală urmează alegerii.")
			press(KEY_ENTER)
			check(has_line(Personal.observation(ID,choice)), "Urmarea mută e afișată distinct.")
			var saved := Game.Journey.new()
			check(saved.resume(SLOT) and Personal.answer(saved.data,ID) == choice, "Alegerea persistă după încărcare.")
			check(not Personal.record(saved.data,ID,1-choice), "Decizia nu poate fi răsturnată la revenire.")
			press(KEY_ESCAPE)
	game.story.data[Personal.STATE] = {ID: "1"}
	check(Personal.answer(game.story.data, ID) == -1, "O valoare nevalidă nu încuie povestea.")
	game.story.data[Personal.STATE] = {ID: 1}
	game.story.data.q = 16
	valley.set_task(game.story)
	check(not is_instance_valid(trace), "Urma dispare la schimbarea stării.")

	game.story.data.bells.merge({"region":"beyond","floor":"village","tracking":true,"active":true},true)
	game.story.data.bells.events = {"glass.brothers":1,"beyond.well":0,"beyond.pages":0}
	for site in ["beyond.belfry", "beyond.parley"]:
		if site == "beyond.parley": game.story.data.bells.events["beyond.bell"] = 0
		valley.load_floor(game.story,site)
		game._walk()
		var region = valley.region
		var actor = region.people.get(SPEAKER)
		if not check(is_instance_valid(actor), "Corpul canonic lipsește la "+site): continue
		check(actor.position.distance_to(region.point(site)) < 1.15, "Corpul e la stația canonică.")
		check(actor.head.has_node(LAYER) and actor.torso.has_node(LAYER), "Straturi montate la stația reală.")
		check(actor.face_skin.find_blend_shape_by_name("Blink") >= 0 and actor.face_skin.find_blend_shape_by_name("Gaze") >= 0,
			"Fața animată își păstrează controalele.")
		var hand_prop: Node3D = actor.prop
		var head_layer: Node3D = actor.head.get_node(LAYER)
		actor.listen_to(actor.global_position + Vector3(1.,1.4,1.))
		actor.speak(true)
		actor._process(.07)
		actor.speak(false)
		actor.end_listening()
		check(head_layer.transform.is_equal_approx(Transform3D.IDENTITY) and actor.prop == hand_prop,
			"Stratul urmărește pivotul; priza uneltei nu este înlocuită.")
		var embodied := approach(actor.position,actor)
		if check(not embodied.is_empty(), "Oferta funcționează și la corp."):
			game._personal_scene(embodied)
			check(has_line(row[4][1]), "Corpul recunoaște răspunsul salvat la urmă.")
			press(KEY_ESCAPE)
	valley.unload_floor()
	game.story.data = disk_before

	var fighter := Fighter.new()
	root.add_child(fighter)
	fighter.build(true)
	var original_hurt := fighter.hurt.duplicate()
	var original_edge := fighter.edge.duplicate()
	Enemies.dress(fighter,5,null)
	check(fighter.chest.has_node(LAYER) and fighter.head.has_node(LAYER), "Boss 5 primește fața și costumul.")
	check(fighter.hurt == original_hurt and fighter.edge == original_edge, "Montaj fără impact asupra contactelor.")
	Enemies.dress(fighter,1,null)
	check(not fighter.chest.has_node(LAYER) and not fighter.head.has_node(LAYER), "Montajul nu se propagă la Strigoi.")
	fighter.free()
	var bout := Bout.new()
	bout.configure("zmeu",{})
	root.add_child(bout)
	var late: Fighter = bout.foes[0].rig
	check(late.chest.has_node(LAYER) and late.head.has_node(LAYER) and not bout.hero.rig.head.has_node(LAYER),
		"În Greutatea clopotului se îmbracă doar Zmeul.")
	late.guard_lift = .9
	late.pose(.05)
	check(late.chest.get_node(LAYER).transform.is_equal_approx(Transform3D.IDENTITY), "Piesa de piept urmează garda.")
	bout.free()
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("proba zmeu_batran: %d erori" % failures)
	quit(0 if failures == 0 else 1)
