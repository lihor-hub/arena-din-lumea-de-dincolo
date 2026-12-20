extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1540,620)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("292b30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	env.ambient_light_color = Color("efe7db")
	world.environment = env
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-26,0)
	sun.light_energy = .85
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.43
	studio.add_child(cam)
	cam.position = Vector3(0,1.48,6)
	cam.current = true
	for i in 4:
		var actor := Folk.new()
		studio.add_child(actor)
		actor.build("villager")
		Tailor.fit(actor)
		Layers.folk(actor, "clopotar_vale" if i == 0 else "grajdar", "vale")
		actor.set_process(false)
		actor.position.x = (i-1.5)*.85
		actor.rotation.y = [0.0,0.0,.62,1.49][i]
		if i in [1,2]:
			actor.arms[0].rotation.x = -.35
			actor.elbows[0].rotation.x = -.62
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(args[0])
	quit(0 if error == OK else 1)
