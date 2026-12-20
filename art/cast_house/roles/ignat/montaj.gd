extends SceneTree

const People = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")

func _initialize() -> void:
	call_deferred("_run")

func panel(grid: GridContainer, size: Vector2i, angle: float, mount: bool, mode: String) -> void:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = size
	grid.add_child(container)
	var stage := SubViewport.new()
	stage.size = size
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	container.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("323638")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	env.ambient_light_color = Color("f6f1e7")
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24,-30,0)
	key.light_energy = .95
	stage.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-22,145,0)
	rim.light_energy = .5
	stage.add_child(rim)
	var actor = People.create_actor("Clopotarul", {"bells": {"events": {"beyond.wall": 0}}})
	if mode == "vale":
		actor.free()
		actor = Folk.new()
		stage.add_child(actor)
		actor.build("villager")
		Tailor.fit(actor)
	else:
		stage.add_child(actor)
		if mount: Layers.folk(actor, "ignat", "beyond")
		actor.work_clock = 3.36 if mode in ["mână", "lucru"] else .1
		actor.clock = .1
		actor._process(0)
	actor.rotation.y = 0
	actor.set_process(false)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	var target: Vector3 = actor.head.global_position + Vector3(0,-.048,0)
	camera.size = .99
	if mode == "mână":
		target = actor.wrists[0].to_global(Vector3(.032,-.082,.022))
		camera.size = .24
	if mode == "lucru":
		target = actor.global_position + Vector3(0,.95,0)
		camera.size = 2.13
	camera.position = target + Vector3(sin(angle)*4,.16,cos(angle)*4)
	camera.look_at(target)
	camera.make_current()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	root.size = Vector2i(1266, 943)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.add_child(grid)
	var pane := Vector2i(420,470)
	if args[1] == "mână":
		panel(grid,pane,-.15,true,"mână")
		panel(grid,pane,.25,true,"lucru")
		panel(grid,pane,.25,false,"vale")
	else:
		for mount in [false,true]:
			for angle in [0.0,-.65,1.56]:
				panel(grid,pane,angle,mount,"portret")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if args[1] == "mână": image = image.get_region(Rect2i(0,0,1266,470))
	quit(0 if image.save_png(args[0]) == OK else 1)
