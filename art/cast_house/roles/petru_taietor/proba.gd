extends SceneTree
## Proba urmei lui Petru, tăietorul, în jocul real.
## Copiază fișierul în tests/ dintr-o copie privată a jocului, cu rolul montat, și rulează-l
## cu XDG_DATA_HOME propriu. Fără argumente rulează headless. Cu -- <dosar existent>,
## pe un afișaj cu renderer Compatibility, salvează și capturile.

const Game = preload("res://campaign.gd")
const Canon = preload("res://atelier/portraits/regions.gd")
const Scenes = preload("res://regions/court/story/scenes.gd")
const Personal = Game.PersonalEncounters
const Tale = Game.Journey.Tale
const ID := "petru_taietor"
const SPEAKER := "Petru, tăietorul"
const IANA := "Iana, de la bolniță"
const SITE := "court.iana"
const SLOT := "user://proba-petru-taietor.json"
const PATH := "CastHouseTraces/" + ID

var game := Game.new()
var checks := 0
var failures := 0
var out := ""


func _initialize() -> void:
	call_deferred("_run")


func verify(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(note)


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)


func shows(text: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == text: return true
	return false


func capture(name: String) -> void:
	if out.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), .88) == OK, "Captura " + name)


## Starea din Târg după ce bolnița s-a deschis; decizia 6 alege ramura lui Petru.
func fixture(petru: int) -> Dictionary:
	var data := Game.Journey.new().data
	data.eve = Game.Journey.Midsummer.STEPS.size()
	data.q = Game.Journey.Tale.STEPS.size()
	data.choices = {"9": 0, "17": 0, "19": 0}
	data.decisions = {"15": 0}
	if petru >= 0: data.decisions["6"] = petru
	for step in Game.Journey.Tale.STEPS:
		if step.has("boss"): data.gold += 25
	var events := {}
	for id in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca", "valley.slate",
		"court.guard", "court.crier", "court.mircea", "court.costea", "court.register", "court.stroe",
		"court.infirmary"]:
		events[id] = 0
	data.bells = {"region": "court", "floor": "market", "anchor": "court.entry", "tracking": true,
		"active": true, "events": events}
	return data


func offers() -> Array[Dictionary]:
	return Personal.nearby(game.valley, game.story)


func find(pages: Array[Dictionary], id: String) -> int:
	for i in pages.size():
		if pages[i].id == id: return i
	return -1


## Vârfurile plasei în coordonatele lumii, pentru contactul cu paturile și cu oamenii.
func vertices(mark: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for mesh in mark.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			for vertex in arrays[Mesh.ARRAY_VERTEX]:
				points.append(mesh.global_transform * vertex)
	return points


func placement(mark: Node3D) -> void:
	var region = game.valley.region
	var points := vertices(mark)
	verify(points.size() > 1000, "Plasa urmei are geometrie.")
	var low := INF
	var bounds := AABB(points[0], Vector3.ZERO)
	for p in points:
		bounds = bounds.expand(p)
		low = minf(low, p.y)
	verify(low > .03 and low < .045, "Urma stă pe dușumeaua bolniței (%.3f)." % low)
	verify(bounds.size.y < .55 and bounds.size.x < 2.2, "Urma rămâne un obiect mic pe dușumea.")
	var room := Rect2(8.22, -16.28, 9.56, 8.56)
	verify(room.has_point(Vector2(bounds.position.x, bounds.position.z))
		and room.has_point(Vector2(bounds.end.x, bounds.end.z)), "Urma e în bolniță.")
	var hits := 0
	var where := ""
	for box in region.solids:
		var near: AABB = box.grow(-.004)
		if not near.intersects(bounds): continue
		for p in points:
			if near.has_point(p):
				hits += 1
				where = "%s în %s" % [p, box]
	verify(hits == 0, "Urma nu intră în paturi, ziduri sau oameni (%d vârfuri, %s)." % [hits, where])
	for speaker in [IANA, "Vochița"]:
		var person: Node3D = region.people.get(speaker)
		if person:
			var gap := Vector2(person.position.x, person.position.z)
			var nearest := INF
			for p in points: nearest = minf(nearest, gap.distance_to(Vector2(p.x, p.z)))
			verify(nearest > .3, "Spațiu liber lângă %s (%.2f m)." % [speaker, nearest])
	var site: Vector3 = region.point("court.beds")
	var clear := INF
	for p in points: clear = minf(clear, Vector2(site.x, site.z).distance_to(Vector2(p.x, p.z)))
	verify(clear > .35, "Locul de cercetat de la paturi rămâne liber (%.2f m)." % clear)


func approach() -> void:
	var region = game.valley.region
	var anchor: Vector3 = region.point(SITE)
	game.valley.hero.position = anchor + Vector3(-.35, 0, 1.25)
	verify(region.can_stand(game.valley.hero.position), "Apropierea e pe dușumea liberă.")
	game.valley._update_camera(1)
	game._update_personal_prompt()


func open_trace() -> void:
	key(KEY_H)
	for i in game.personal_actions.size():
		if game.personal_actions[i].text.ends_with("Ascultă: " + SPEAKER):
			key((KEY_1 + i) as Key)
			return


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		out = args[0]
	root.size = Vector2i(1280, 720)
	game.slot = SLOT
	game.free_cursor = true
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	verify(valley.ground.get_node_or_null(PATH) == null, "În vale nu există urma de la bolniță.")
	verify(find(offers(), ID) < 0, "În vale nu se oferă întâlnirea lui Petru, tăietorul.")

	var canonical: Array = Canon.STORIES[ID]
	var entry := Personal.entry(ID)
	verify(entry[0] == SPEAKER and canonical[0] == SPEAKER, "Numele canonic rămâne.")
	verify(entry[1] == "Cobelița culcată, cu pânza lângă urma umărului" and entry[1] != canonical[1],
		"Portretul arată indiciul montat.")
	verify(entry.slice(2) == canonical.slice(2), "Replicile, opțiunile și ordinea lor sunt canonice.")
	verify(Personal.speaker_id(SPEAKER) == ID and Personal.speaker_id("Vânătorul Petru") == "petru",
		"Tăietorul și vânătorul au chei separate.")
	var voices := []
	Personal.collect_voice_lines(func(speaker: String, words: String) -> void:
		if speaker == SPEAKER: voices.append(words))
	verify(voices == [canonical[2], canonical[3][1], canonical[4][1]], "Perechile de voce rămân cele trei canonice.")
	for choice in [0, 1]:
		var note := Personal.observation(ID, choice)
		verify(not voices.has(note), "Observația %d e mută." % choice)
		verify(game.ui.Title.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y <= 114,
			"Observația %d încape în subtitlu." % choice)

	var shape := PackedVector3Array()
	for branch in [-1, 0, 1]:
		var start := fixture(branch)
		verify(Game.Journey.valid(start.duplicate(true)), "Stare validă în Târg, ramura %d." % branch)
		verify(Tale.memory(start).petru == ["", "healed", "fir"][branch + 1], "Ramura lui Petru %d." % branch)
		var line: String = Scenes._infirmary(start)
		verify(line.contains(SPEAKER), "Iana îl pomenește pe Petru, tăietorul, în ramura %d." % branch)
		game.story.data = start
		valley.load_floor(game.story, "court.entry")
		game._walk()
		await process_frame
		var region = valley.region
		var mark: Node3D = region.get_node_or_null(PATH)
		verify(mark != null and mark.position == region.point(SITE), "Urma la ancora bolniței, ramura %d." % branch)
		if mark == null: continue
		verify(mark.find_children("*", "CollisionObject3D", true, false).is_empty(), "Urma nu are coliziuni.")
		verify(region.get_node("CastHouseTraces").get_child_count() == 1, "Numai urma lui Petru e montată în Târg.")
		if shape.is_empty():
			shape = vertices(mark)
			placement(mark)
		else:
			verify(vertices(mark) == shape, "Aceeași geometrie pentru fiecare ramură.")
		game._restore_bell_floor()
		verify(region.get_node_or_null(PATH) == mark, "Restaurarea nu dublează urma.")
		approach()
		var pages := offers()
		var own := find(pages, ID)
		var iana := find(pages, "iana")
		verify(own >= 0 and pages[own].actor == null and pages[own].speaker == SPEAKER, "Ofertă fără actor la urmă.")
		verify(iana >= 0 and pages[iana].actor == region.people[IANA], "Iana rămâne oferta cu actor.")
		game.valley.hero.position = region.point(SITE) + Vector3(0, 0, 3.4)
		verify(find(offers(), ID) < 0, "Depărtarea ascunde oferta.")
		approach()
		if branch == -1 and not out.is_empty():
			await capture("bolnita-joc")
			mark.hide()
			await capture("bolnita-martor")
			mark.show()

		var choice := 0 if branch == 0 else 1
		if branch == -1: choice = 0
		game.story.data.erase(Personal.STATE)
		if branch == 1: game.story.data[Personal.STATE] = {ID: "greșit"}
		verify(game._save(), "Salvare veche fără răspuns.")
		var old_save := FileAccess.get_file_as_string(SLOT)
		var old := Game.Journey.new()
		verify(old.resume(SLOT) and Personal.answer(old.data, ID) == -1, "Salvarea veche se încarcă fără răspuns.")
		var before := game.story.data.duplicate(true)
		verify(Personal.answer(before, ID) == -1, "Ambele alegeri sunt deschise.")
		open_trace()
		verify(game.mode == "personal" and shows(SPEAKER) and shows(entry[1]) and shows(canonical[2]),
			"H deschide vorbele la urmă, ramura %d." % branch)
		verify(game.personal_actions.size() == 2, "Două opțiuni.")
		if branch == -1: await capture("oferta")
		key(KEY_ESCAPE)
		verify(game.mode == "walk" and FileAccess.get_file_as_string(SLOT) == old_save
			and game.story.data == before, "Esc revine fără scriere.")
		open_trace()
		if game.personal_actions.size() != 2: continue
		if branch == 1:
			await process_frame
			click(game.personal_actions[1])
		else:
			key((KEY_1 + choice) as Key)
		verify(shows(canonical[3 + choice][1]), "Mai întâi răspunsul rostit original %d." % choice)
		key(KEY_ENTER)
		var note := Personal.observation(ID, choice)
		verify(shows(note), "Apoi observația mută %d." % choice)
		verify(not game.voice.playing, "Observația nu pornește vocea.")
		if branch != 0: await capture("observatia-%d" % choice)
		var disk := Game.Journey.new()
		verify(disk.resume(SLOT) and Personal.answer(disk.data, ID) == choice, "Alegerea %d se reîncarcă." % choice)
		var expected := old.data.duplicate(true)
		expected.erase(Personal.STATE)
		var saved := disk.data.duplicate(true)
		saved.erase(Personal.STATE)
		for field in ["x", "z"]:
			expected.erase(field)
			saved.erase(field)
		var changed := []
		for field in saved.keys() + expected.keys():
			if saved.get(field) != expected.get(field) and field not in changed: changed.append(field)
		verify(changed.is_empty(), "Restul salvării rămâne neschimbat (%s)." % [changed])
		verify(not Personal.record(disk.data, ID, 1 - choice), "Răspunsul nu se rescrie.")
		key(KEY_ESCAPE)
		game.story.data = disk.data
		approach()
		open_trace()
		verify(shows(canonical[3 + choice][1]) and game.personal_actions.size() == 1, "Revenirea arată răspunsul dat.")
		key(KEY_ENTER)
		verify(shows(note), "Observația revine după încărcare.")
		key(KEY_ESCAPE)
		verify(region.get_node_or_null(PATH) == mark, "Alegerea nu schimbă urma.")

	if not out.is_empty() and not shape.is_empty():
		game.ui.hide()
		valley.set_process(false)
		var lens: Camera3D = valley.lens
		var middle: Vector3 = valley.region.point(SITE) + Vector3(-2.37, .06, -.35)
		lens.global_position = middle + Vector3(.35, .85, 1.25)
		lens.look_at(middle)
		await capture("urma-aproape")
		lens.global_position = middle + Vector3(-.12, .36, .6)
		lens.look_at(middle + Vector3(.06, 0, 0))
		await capture("scobitura")
		lens.global_position = valley.region.point(SITE) + Vector3(-.6, 5.2, 2.2)
		lens.look_at(valley.region.point(SITE) + Vector3(-.6, 0, -.6))
		await capture("plan")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("petru_taietor: %d verificări, %d erori." % [checks, failures])
	quit(1 if failures else 0)
