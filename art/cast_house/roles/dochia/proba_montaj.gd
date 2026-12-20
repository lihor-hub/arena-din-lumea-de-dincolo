extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1056, 780)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("303339")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	env.ambient_light_color = Color("f3eee6")
	world.environment = env
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -18, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var pair: Array[Node3D] = []
	for i in 2:
		var actor := Folk.new()
		studio.add_child(actor)
		actor.build("hamlet")
		Tailor.fit(actor)
		if i == 1: Layers.folk(actor, "dochia", "vale")
		actor.clock = 2.1
		actor.set_process(false)
		for step in 15: actor._process(0.016)
		actor.head.rotation = Vector3.ZERO
		pair.append(actor)
	for view in [["fata", 0., 1.49, .63], ["trei_sferturi", -.70, 1.47, .71], ["profil", -PI/2., 1.51, .65], ["port", .36, .88, 1.91]]:
		cam.size = view[3]
		cam.position = Vector3(0, view[2], 4)
		for i in 2:
			pair[i].position.x = (i - .5) * cam.size * .67
			pair[i].rotation.y = view[1]
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder.path_join(view[0] + ".png")) != OK:
			quit(1)
			return
	quit()
