extends SceneTree
## Rulează din copia de joc cu pachetul asamblat.
const Actor = preload("res://regions/beyond/people/actor.gd")
const Court = preload("res://regions/court/people.gd")
const Copper = preload("res://regions/copper/people.gd")
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func specimen(parent: Node, rect: Rect2i, angle: float, frame: Vector2, dressed: bool,
		speaker := "Floarea", work_clock := 2.4) -> void:
	var cell := SubViewportContainer.new()
	parent.add_child(cell)
	cell.position = rect.position
	cell.size = rect.size
	cell.stretch = true
	var viewport := SubViewport.new()
	cell.add_child(viewport)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	var stage := Node3D.new()
	viewport.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("252831")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f5ece4")
	env.ambient_light_energy = .66
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, -26, 0)
	stage.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-17, 155, 0)
	back.light_energy = .46
	stage.add_child(back)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = frame.y
	stage.add_child(cam)
	cam.position = Vector3(0, frame.x, 3.2)
	cam.current = true
	var actor: Node3D
	if speaker == "Dochia":
		actor = Folk.new()
		stage.add_child(actor)
		actor.build("hamlet")
		Tailor.fit(actor)
		actor.rotation.y = deg_to_rad(angle)
	elif speaker == "Tudora, luntrașa":
		actor = Copper.create_actor(speaker, {})
		stage.add_child(actor)
		actor.rotation.y = deg_to_rad(angle)
		actor._process(0.0)
	elif speaker == "Femeia cu fusul":
		actor = Court.create_actor(speaker, {})
		stage.add_child(actor)
		actor.rotation.y = deg_to_rad(angle)
		actor._process(0.0)
		if dressed: Layers.folk(actor, "tudosia", "court")
	else:
		actor = Actor.new()
		actor.dress(speaker, {})
		stage.add_child(actor)
		actor.rotation.y = deg_to_rad(angle)
		actor.work_clock = work_clock
		actor._process(0.0)
		if dressed: Layers.folk(actor, speaker.to_lower(), "beyond")
	actor.set_process(false)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if args.size() > 1 and args[1] == "contrast":
		root.size = Vector2i(1350, 460)
		var neighbors := ["Dochia", "Tudora, luntrașa", "Femeia cu fusul", "Floarea", "Tecla"]
		for index in neighbors.size():
			var speaker: String = neighbors[index]
			specimen(root, Rect2i(270 * index, 0, 270, 460), 17, Vector2(.90, 1.97),
				speaker == "Floarea" or speaker == "Femeia cu fusul", speaker)
	elif args.size() > 1 and args[1] == "detaliu":
		root.size = Vector2i(960, 560)
		specimen(root, Rect2i(0, 0, 480, 560), 0, Vector2(1.11, .33), true, "Floarea", 9.0)
		specimen(root, Rect2i(480, 0, 480, 560), -22, Vector2(1.04, .47), true, "Floarea", 2.4)
	else:
		root.size = Vector2i(1280, 720)
		for row in 2:
			for col in 4:
				var angle: float = [0, -36, 82, 16][col]
				var framing := Vector2(1.40, .61) if col < 3 else Vector2(.87, 1.85)
				specimen(root, Rect2i(col * 320, row * 360, 320, 360), angle, framing, row == 1)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(args[0])
	quit(0 if status == OK else 1)
