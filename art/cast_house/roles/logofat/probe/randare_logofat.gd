extends SceneTree
## Argumente după -- : dosarul de ieșire în care se salvează cele trei imagini.
const Game = preload("res://campaign.gd")
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func capture() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run() -> void:
	seed(127)
	var output := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(850, 360)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("303239")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("eae8e0")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -29, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.02
	studio.add_child(cam)
	cam.position = Vector3(0, 1.63, 4)
	cam.current = true
	var actors: Array[Node3D] = []
	for side in [-1, 1]:
		var actor := Folk.new()
		studio.add_child(actor)
		actor.build("steward")
		Tailor.fit(actor)
		if side == 1: Layers.folk(actor, "logofat", "interior")
		actor.set_process(false)
		actor.position.x = side * .56
		actors.append(actor)
	var montage := Image.create_empty(850, 1080, false, Image.FORMAT_RGBA8)
	for i in 3:
		for actor in actors:
			actor.rotation.y = [0.0, -.54, -PI*.5][i]
		var frame := await capture()
		frame.convert(Image.FORMAT_RGBA8)
		montage.blit_rect(frame, Rect2i(0, 0, 850, 360), Vector2i(0,360*i))
	var status := montage.save_png(output.path_join("montaj.png"))
	studio.free()

	root.size = Vector2i(1280, 720)
	var game := Game.new()
	game.slot = "user://randare-logofat.json"
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	valley.enter("manor")
	game._room()
	var actor: Node3D = valley.residents["Logofătul conacului"]
	valley.set_physics_process(false)
	valley.hero.position = actor.position + Vector3(.41,0,1.28)
	valley.yaw = -.25
	valley._navigate(false)
	valley._update_camera(1)
	game._update_personal_prompt()
	var room := await capture()
	if room.save_png(output.path_join("conac.png")) != OK: status = FAILED

	game._open_personal()
	if game.mode != "personal" or valley.conversation.actor != actor:
		push_error("Portretul Logofătului nu s-a deschis.")
		quit(1)
		return
	actor._process(.05)
	valley.conversation.update(valley.lens, .05)
	var portrait := await capture()
	if portrait.save_png(output.path_join("portret.png")) != OK: status = FAILED
	DirAccess.remove_absolute(game.slot)
	game.free()
	print("randare_logofat: %s" % error_string(status))
	quit(0 if status == OK else 1)
