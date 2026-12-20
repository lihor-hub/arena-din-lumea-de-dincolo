extends SceneTree

const Folk = preload('res://folk.gd')
const Tailor = preload('res://tailor.gd')
const Layers = preload('res://atelier/cast_house/layers.gd')

func _initialize() -> void:
	call_deferred('_run')

func _run() -> void:
	var output := OS.get_cmdline_user_args()[0]
	var portrait := OS.get_cmdline_user_args()[1] == 'cap'
	var nocturne := OS.get_cmdline_user_args()[1] == 'lac'
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440, 660)
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color('222b32') if nocturne else Color('383540')
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .48
	env.ambient_light_color = Color('abc8df') if nocturne else Color('ece7e6')
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28,-28,0)
	key.light_color = Color('d0eafb') if nocturne else Color('fff2da')
	key.light_energy = .68
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .69 if portrait else 2.26
	camera.position = Vector3(0, 1.81 if portrait else 1.06, 5)
	stage.add_child(camera)
	camera.current = true
	for i in 4:
		var actor = Folk.new()
		stage.add_child(actor)
		actor.build('dance')
		Tailor.fit(actor)
		if i > 0: Layers.folk(actor, 'ileana', 'vale')
		actor.set_process(false)
		actor.position.x = (i - 1.5) * (.337 if portrait else 1.07)
		actor.rotation.y = [0.0,0.0,.62,1.53][i] if portrait else [0.0,0.0,.65,2.60][i]
		actor.clock = .25
		actor.body.position.y = .015
		actor.near = nocturne and i in [0,1]
		for f in 45:
			actor._process(.02)
		if portrait:
			actor.head.rotation = Vector3(-.018,0,.03)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output)
	if result != OK: push_error('Nu s-a salvat proba vizuală.')
	quit(int(result != OK))
