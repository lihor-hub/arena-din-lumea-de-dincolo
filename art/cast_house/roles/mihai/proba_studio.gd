extends SceneTree

const Legend = preload('res://legend.gd')
const Layers = preload('res://atelier/cast_house/layers.gd')
const Form = preload('res://form.gd')

func _initialize() -> void:
	call_deferred('_run')

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(850, 420)
	var studio := Node3D.new()
	root.add_child(studio)
	var background := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color('393a37')
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('efe7db')
	env.ambient_light_energy = .66
	background.environment = env
	studio.add_child(background)
	var key := DirectionalLight3D.new()
	studio.add_child(key)
	key.rotation_degrees = Vector3(-32, -31, 0)
	key.light_energy = 1.24
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var people: Array[Legend.Mihai] = []
	for side in [-1,1]:
		var actor := Legend.Mihai.new()
		studio.add_child(actor)
		actor.build('child')
		Legend.Tailor.fit(actor, Legend.Tailor.MIHAI)
		actor.scale *= 1.08
		actor.set_process(false)
		if side == 1: Layers.folk(actor,'mihai','vale')
		Form.box(actor.ankles[0],Vector3(0,.018,.059),Vector3(.105,.021,.016),'9bb68a')
		actor._joints(0)
		people.append(actor)
	var output := OS.get_cmdline_user_args()[0]
	# One common camera and light for each original / augmented pair.
	for i in 5:
		var full := i == 4
		var feet := i == 3
		var center := people[0].head.global_position.y+.11 if not feet else .103
		if full: center = .72
		cam.size = 1.56 if full else (.40 if feet else .425)
		cam.position = Vector3(0,center+(.47 if feet else .04),3.7)
		cam.look_at(Vector3(0,center,0))
		var angle: float = [0.0,-.55,-1.56,-.39,-.43][i]
		for j in 2:
			people[j].position.x = (j*2-1)*cam.size*.49
			people[j].rotation.y = angle
			if full:
				people[j].walking = true
				people[j].swing = .37
				people[j]._joints(0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png(output.path_join('studio-%d.png'%i))
		if err != OK:
			push_error('Proba de montaj nu a putut fi salvată.')
			quit(1)
			return
	print('Salvat: cinci perechi, canonic / Mihai.')
	quit()
