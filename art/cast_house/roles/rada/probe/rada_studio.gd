extends SceneTree
const Actor = preload("res://regions/copper/people/actor.gd")
const Profiles = preload("res://regions/copper/people/profiles.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260, 670)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("f6efea")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26,-27,0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.03
	studio.add_child(cam)
	cam.position = Vector3(0,1.30,4)
	cam.current = true
	for i in 3:
		var actor := Actor.new()
		studio.add_child(actor)
		actor.dress(Profiles.RADA,{})
		if args.has("layer"): Layers.folk(actor,"rada","copper")
		actor.set_process(false)
		actor.position.x = (i-1)*.59
		actor.rotation.y = [0.0,-.55,1.52][i]
		actor.clock = [6.0,1.9,6.0][i]
		actor._process(0.0)
		if i == 2: actor.eyelids.set_blend_shape_value(0,1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	quit(0 if root.get_texture().get_image().save_png(args[0]) == OK else 1)
