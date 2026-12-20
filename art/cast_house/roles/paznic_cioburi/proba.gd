extends SceneTree
# Copiază aici doar proba, în tests/ din copia privată a jocului asamblat.
# Argument opțional: un dosar existent pentru capturi, cu afișaj și renderer activ.

const Game = preload("res://campaign.gd")
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Glass = preload("res://regions/glass/encounters.gd")
const Canon = preload("res://atelier/portraits/regions.gd")
const Personal = Game.PersonalEncounters
const SLOT := "user://proba-paznic-cioburi.json"
const ID := "paznic_cioburi"
const EVENT := "glass.guardian"
const SITE := "glass.signal"

var failures := 0
var checks := 0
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
	var position := button.get_global_transform_with_canvas() * (button.size * .5)
	var movement := InputEventMouseMotion.new()
	movement.position = position
	movement.global_position = position
	root.push_input(movement, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		root.push_input(event, true)


func shows(game, text: String) -> bool:
	for label in game.ui.page.get_children():
		if label is Label and label.text == text: return true
	return false


func visible_offers(game) -> Array[Dictionary]:
	return Personal.nearby(game.valley, game.story).filter(func(page: Dictionary): return page.id == ID)


func capture(name: String) -> void:
	if out.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(out.path_join(name + ".png")) == OK, name)


func open_trace(game, speaker: String) -> void:
	key(KEY_H)
	for i in game.personal_actions.size():
		if game.personal_actions[i].text.ends_with("Ascultă: " + speaker):
			key((KEY_1 + i) as Key)
			break


func trace_tests() -> void:
	var start := Fixture.save()
	start.bells.region = "glass"
	start.bells.floor = "ridge"
	start.bells.anchor = "glass.entry"
	verify(Fixture.prefix(start, EVENT, {"glass.ascent": 0, "glass.pass_guard": 1}),
		"Parcursul canonic ajunge înaintea paznicului.")

	var game := Game.new()
	game.slot = SLOT
	game.free_cursor = true
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game.valley.set_physics_process(false)
	game.story.data = start.duplicate(true)
	game._begin()
	var region := game.valley.region
	var path := "CastHouseTraces/" + ID
	var point: Vector3 = region.point(SITE)
	var near := point + Vector3(.51, 0, 1.59)
	game.valley.hero.position = near
	game.valley._update_camera(1)
	verify(region.can_stand(near), "Apropiere pe potecă.")
	verify(not region.has_node(path) and visible_offers(game).is_empty(), "Urma și oferta așteaptă evenimentul.")
	if not out.is_empty():
		game.ui.hide()
		game.valley.marker.hide()
		await capture("urma-inainte")
		game.ui.show()

	var canonical: Array = Canon.STORIES[ID]
	var entry: Array = Personal.entry(ID)
	verify(entry[0] == canonical[0] and entry.slice(2) == canonical.slice(2), "Nume, voce și opțiuni păstrate.")
	verify(Personal.speaker_id(canonical[0]) == ID and entry[1] != canonical[1], "Cheie canonică și titlu montat.")
	var voices := []
	Personal.collect_voice_lines(func(speaker: String, words: String):
		if speaker == canonical[0]: voices.append(words))
	verify(voices == [canonical[2], canonical[3][1], canonical[4][1]], "Perechile de voce rămân canonice.")

	for outcome in [0, 1, 2]:
		game.story.data = start.duplicate(true)
		game.story.data.bells.events[EVENT] = outcome
		game.story.data.gold += Game.Journey.Bells.reward(EVENT, outcome)
		game._restore_bell_floor()
		var mark: Node3D = region.get_node_or_null(path)
		var pages := visible_offers(game)
		verify(mark != null and mark.position == point, "Urma ancorată după rezultat %d." % outcome)
		verify(pages.size() == 1 and pages[0].actor == null, "O singură urmă fără actor, rezultat %d." % outcome)
		game._restore_bell_floor()
		verify(mark != null and region.get_node_or_null(path) == mark, "Urma nu se dublează la restaurare.")
		game.valley.hero.position = point + Vector3(0, 0, 3.1)
		verify(visible_offers(game).is_empty(), "Depărtarea ascunde oferta.")
		game.valley.hero.position = near
		game._walk()

		if outcome == 2: continue
		var choice: int = outcome
		if choice == 1: game.story.data[Personal.STATE] = {ID: "invalid"}
		if choice == 0 and not out.is_empty():
			game.ui.hide()
			game.valley.marker.hide()
			await capture("urma-dupa")
			var lens: Camera3D = game.valley.lens
			var prev := lens.global_transform
			game.valley.set_process(false)
			var shard := point + Vector3(-.36, .12, .29)
			lens.global_position = shard + Vector3(-.43, .48, .92)
			lens.look_at(shard)
			await capture("urma-detaliu")
			lens.global_transform = prev
			game.valley.set_process(true)
			game.ui.show()
		verify(Personal.answer(game.story.data, ID) == -1, "Salvare veche sau răspuns incorect.")
		var old_save := FileAccess.get_file_as_string(SLOT)
		open_trace(game, canonical[0])
		verify(game.mode == "personal" and shows(game, entry[2]), "H deschide vorbele la urmă.")
		key(KEY_ESCAPE)
		verify(game.mode == "walk" and FileAccess.get_file_as_string(SLOT) == old_save,
			"Esc revine fără scriere.")
		open_trace(game, canonical[0])
		if game.personal_actions.size() != 2:
			verify(false, "Lipsesc cele două opțiuni.")
			continue
		if choice == 0:
			key(KEY_1)
		else:
			await process_frame
			click(game.personal_actions[1])
		verify(shows(game, canonical[3 + choice][1]), "Mai întâi răspunsul original.")
		key(KEY_ENTER)
		verify(shows(game, Personal.observation(ID, choice)), "Apoi observația potrivită.")
		verify(not game.voice.playing, "Observația nu pornește vocea.")
		if not out.is_empty(): await capture("alegerea-%d" % choice)
		var saved := Game.Journey.new()
		verify(saved.resume(SLOT) and Personal.answer(saved.data, ID) == choice
			and saved.data.bells.events == game.story.data.bells.events, "Decizia se reîncarcă fără schimbări de quest.")
		game.story.data = saved.data
		key(KEY_ESCAPE)
		open_trace(game, canonical[0])
		verify(shows(game, canonical[3 + choice][1]) and game.personal_actions.size() == 1,
			"Redeschiderea păstrează răspunsul.")
		key(KEY_ENTER)
		verify(shows(game, Personal.observation(ID, choice)), "Revedere după încărcare.")
		verify(not Personal.record(game.story.data, ID, 1 - choice), "Răspunsul nu se poate suprascrie.")
		key(KEY_ESCAPE)

	game.story.data = start.duplicate(true)
	game._restore_bell_floor()
	verify(not region.has_node(path), "La revenirea la starea anterioară urma dispare.")
	game.free()
	DirAccess.remove_absolute(SLOT)


func bout_tests() -> void:
	var bout := Glass.make_bout(EVENT, {}, "guardian")
	root.add_child(bout)
	bout.set_physics_process(false)
	bout.begin()
	var foe: Node3D = bout.foes[0]
	var rig: Node3D = foe.rig
	var mask: Node3D = rig.head.get_node_or_null("CastHouseOverlay")
	var seam: Node3D = rig.chest.get_node_or_null("CastHouseOverlay")
	var eyes: Node3D = rig.head.get_node("GlassEyes")
	verify(mask != null and seam != null and eyes.visible, "Straturile se montează pe keeper cu ochii la vedere.")
	verify(not bout.hero.rig.head.has_node("CastHouseOverlay"), "Eroul nu primește chipul paznicului.")
	if mask == null or seam == null:
		bout.free()
		return
	var hurt: Array = rig.hurt.duplicate()
	var edge: Array = rig.edge.duplicate()
	bout.rays.open_for = 2.
	bout._tick_foe(foe, 0.)
	verify(not eyes.visible and mask.visible, "Fereastra de contraatac stinge ochii canonici.")
	bout.rays.open_for = 0.
	bout._tick_foe(foe, 0.)
	verify(eyes.visible and rig.hurt == hurt and rig.edge == edge, "Ochii revin, contactele sunt aceleași.")
	if not out.is_empty():
		await capture("arena-dupa")
		mask.hide()
		seam.hide()
		await capture("arena-inainte")
		bout.screen.hide()
		foe.tell.hide()
		var camera := root.get_camera_3d()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = .93
		var target: Vector3 = rig.head.global_position - Vector3.UP * .024
		var front := rig.global_basis.x.normalized()
		for angle in [0, -40, -90]:
			var direction := front.rotated(Vector3.UP, deg_to_rad(angle))
			camera.global_position = target + direction * 2.45 + Vector3.UP * .19
			camera.look_at(target)
			if angle != 0:
				mask.hide()
				seam.hide()
			await capture("chip-inainte-%d" % absi(angle))
			mask.show()
			seam.show()
			await capture("chip-dupa-%d" % absi(angle))
		camera.global_position = target + front.rotated(Vector3.UP, deg_to_rad(-38)) * 2.45 + Vector3.UP * .20
		camera.size = 1.05
		camera.look_at(target - Vector3.UP * .09)
		rig.sword.hide()
		var neutral := Environment.new()
		neutral.background_mode = Environment.BG_COLOR
		neutral.background_color = Color("373a3d")
		neutral.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		neutral.ambient_light_color = Color("f1e9da")
		neutral.ambient_light_energy = .66
		camera.environment = neutral
		await capture("purtarea-detaliu")
	bout.free()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		out = args[0]
		root.size = Vector2i(1280, 720)
	await trace_tests()
	await bout_tests()
	print("paznic_cioburi: %d verificări, %d erori." % [checks, failures])
	quit(1 if failures else 0)
