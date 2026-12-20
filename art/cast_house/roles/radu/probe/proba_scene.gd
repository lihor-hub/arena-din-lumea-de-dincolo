extends SceneTree
const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Layers = preload("res://atelier/cast_house/layers.gd")

var game := Game.new()
var output: String
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func capture(title: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(output + "/" + title + ".png") != OK:
		failed = true

func show_layers(actor: Node3D, visible: bool) -> void:
	for part in actor.get_meta(Layers.TAG)[2]:
		part.visible = visible

func pose(actor, phase: float) -> void:
	actor.clock = phase
	actor._process(0.0)

func _run() -> void:
	output = OS.get_cmdline_user_args()[0]
	seed(27)
	root.size = Vector2i(1280,720)
	game.slot = "user://radu-cadru.json"
	DirAccess.remove_absolute(game.slot)
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.set_physics_process(false)
	game.story.data.eve = Game.Journey.Midsummer.STEPS.size()
	game.story.data.q = 6
	game.story.data.arc = 5
	game.story.data.gold = 50
	valley.set_task(game.story)
	game._walk()
	var branches := [0,1]
	if OS.get_cmdline_user_args().size() > 1:
		branches = [int(OS.get_cmdline_user_args()[1])]
	for branch in branches:
		var form: String = ["vale","sala"][branch]
		if branch == 1:
			valley.enter("manor")
			game._room()
		var actor = valley.residents["Boierul Radu"] if branch == 1 else valley.villagers.manor
		var point: Vector3 = actor.position + Vector3(.35 if branch == 1 else -.25,0,1.53)
		valley.hero.position = point if branch == 1 else valley.ground.surface(point)
		valley._navigate(false)
		valley.yaw = -.61 if branch == 1 else .61
		valley._update_camera(1)
		show_layers(actor, false)
		actor.set_process(false)
		pose(actor, 1.7)
		await capture(form+"-joc-inainte")
		show_layers(actor, true)
		await capture(form+"-joc")
		var page := Personal.scene("radu","",actor,"" if branch == 1 else "manor")
		game.story.data.erase(Personal.STATE)
		game._personal_scene(page)
		for frame in 8:
			actor._process(.05)
			await RenderingServer.frame_post_draw
		if valley.conversation._shot.is_empty():
			push_error("Camera de dialog nu a găsit cadru în "+form)
			failed = true
		show_layers(actor, false)
		await capture(form+"-portret-inainte")
		show_layers(actor, true)
		await capture(form+"-portret")
		game._choose_personal(page, branch)
		game._personal_key(KEY_ENTER)
		for frame in 4:
			await RenderingServer.frame_post_draw
		await capture(form+"-alegere")
		game._close_personal()
	DirAccess.remove_absolute(game.slot)
	game.free()
	quit(1 if failed else 0)
