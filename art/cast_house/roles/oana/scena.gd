extends SceneTree
## Cadre din joc pentru Oana: explorare la adăpost, întrebarea și cele două urmări mute.
## godot --rendering-method gl_compatibility --path <copie>/godot --script res://tests/oana_scena.gd -- <director>

const Joc = preload("res://campaign.gd")
const Întâlniri = Joc.PersonalEncounters
const DRUM = preload("res://regions/glass/story/tests/fixture.gd")
const OANA := "Oana din stuf"
var joc: Node
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_rulează")

func cadru(nume: String) -> void:
	for i in 24: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nume))
	print("Salvat ", nume)

func tastă(cod: Key) -> void:
	var apăsare := InputEventKey.new()
	apăsare.keycode = cod
	apăsare.pressed = true
	root.push_input(apăsare)

func stare() -> Dictionary:
	var d: Dictionary = DRUM.save({"fate": "sluice"})
	var taie := false
	for id in d.bells.events.keys():
		if taie:
			d.gold -= Joc.Journey.Bells.reward(id, d.bells.events[id])
			d.bells.events.erase(id)
		taie = taie or id == "copper.convoy"
	d.bells.anchor = "copper.entry"
	return d

func deschide(alegere: int) -> void:
	joc = Joc.new()
	joc.slot = "user://oana-scena.json"
	root.add_child(joc)
	joc.muted = true
	joc._apply_mute()
	joc._begin()
	joc.story.data = stare()
	joc.valley.load_floor(joc.story, joc.story.data.bells.anchor)
	joc._walk()
	var actor: Node3D = joc.valley.region.people.get(OANA)
	var pagină := {}
	for i in 16:
		var unghi := i * TAU / 16
		var loc: Vector3 = actor.position + Vector3(sin(unghi), 0, cos(unghi)) * 1.6
		if not joc.valley.region.can_stand(loc): continue
		joc.valley.hero.position = loc
		for p in Întâlniri.nearby(joc.valley, joc.story):
			if p.actor == actor: pagină = p
		if not pagină.is_empty(): break
	if alegere == 0:
		await cadru("explorare.png")
	joc._personal_scene(pagină)
	if alegere == 0:
		await cadru("intrebare.png")
	if alegere == 0: joc.personal_actions[0].pressed.emit()
	else: tastă(KEY_2)
	await cadru("raspuns-%d.png" % alegere)
	tastă(KEY_ENTER)
	await cadru("urmare-%d.png" % alegere)
	tastă(KEY_ESCAPE)
	joc.queue_free()
	await process_frame
	DirAccess.remove_absolute("user://oana-scena.json")

func _rulează() -> void:
	root.size = Vector2i(1600, 900)
	await deschide(0)
	await deschide(1)
	quit()
