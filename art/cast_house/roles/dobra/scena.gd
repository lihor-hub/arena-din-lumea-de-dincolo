extends SceneTree
## Cadre din joc pentru Dobra, în proiectul privat asamblat (randare, nu headless):
##   godot --rendering-method gl_compatibility --path <proiect> --script res://scena_dobra.gd -- <director> [inainte]
## Vatra bolniței la distanța de explorare, apoi portretul personal, răspunsul și observația 0.
## Cu `inainte`, straturile pachetului se scot de pe actor pentru comparația înainte/după.

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const SLOT := "user://scena-dobra.json"

func _initialize() -> void:
	call_deferred("_run")

func _shot(path: String) -> void:
	for frame in 8: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("Salvat ", path.get_file())

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var before := args.has("inainte")
	var tag := "inainte" if before else "dupa"
	root.size = Vector2i(1280, 720)
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game.story.data = Fixture.save({"fate":"legacy"})
	game.story.data.bells.merge({"region":"glass","floor":"ridge","anchor":"glass.entry"},true)
	game.story.data.bells.events.merge({"glass.hospice":0,"glass.dobra":0},true)
	game._begin()
	var region = game.valley.region
	region.restore(game.story.data)
	var keeper = region.people["Dobra"]
	if before:
		for node in keeper.find_children("CastHouseOverlay", "", true, false): node.free()
	var floor = region
	var hero = game.valley.hero
	for i in 24:
		var spot: Vector3 = keeper.position + Vector3(sin(i*TAU/24),0,cos(i*TAU/24))*2.4
		if floor.can_stand(spot) and floor._site_visible(spot, keeper.position):
			hero.position = spot
			break
	game.valley.set_physics_process(true)
	for frame in 40: await process_frame
	# Cadru de explorare cu lumina scenei: o cameră proprie la ~3 m, la înălțimea ochilor.
	var cam := Camera3D.new()
	cam.fov = 50
	keeper.get_parent().add_child(cam)
	for view in [["vatra", 0.0], ["vatra-lateral", 1.1]]:
		var target: Vector3 = keeper.global_position + Vector3(0, 1.05, 0)
		var best := Vector3.ZERO
		for i in 36:
			var a: float = keeper.global_rotation.y + float(view[1]) + (i % 2 * 2 - 1) * (i / 2) * .12
			var spot: Vector3 = keeper.global_position + Vector3(sin(a), 0, cos(a)) * 2.9
			if floor._site_visible(spot, keeper.position):
				best = spot
				break
		if best == Vector3.ZERO: best = keeper.global_position + Vector3(0, 0, 2.9)
		cam.global_position = best + Vector3(0, 1.55, 0)
		cam.look_at(target)
		cam.current = true
		hero.visible = false
		await _shot(out.path_join("%s-%s.png" % [view[0], tag]))
	hero.visible = true
	cam.current = false
	cam.queue_free()
	var page := Personal.scene("dobra", "Dobra", keeper)
	game._personal_scene(page)
	for frame in 30: await process_frame
	await _shot(out.path_join("portret-%s.png" % tag))
	game._personal_key(KEY_1)
	for frame in 10: await process_frame
	await _shot(out.path_join("raspuns-%s.png" % tag))
	game._personal_key(KEY_ENTER)
	for frame in 10: await process_frame
	await _shot(out.path_join("observatie-%s.png" % tag))
	DirAccess.remove_absolute(SLOT)
	quit()
