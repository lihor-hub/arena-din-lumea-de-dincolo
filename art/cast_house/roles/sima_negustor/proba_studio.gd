extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var page := Image.create_empty(1230, 960, false, Image.FORMAT_RGBA8)
	for row in 2:
		for col in 3:
			var panel := SubViewport.new()
			panel.own_world_3d = true
			panel.size = Vector2i(410, 480)
			panel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(panel)
			var world := WorldEnvironment.new()
			var env := Environment.new()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("323238")
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("efe7db")
			env.ambient_light_energy = .66
			world.environment = env
			panel.add_child(world)
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-23,-24,0)
			panel.add_child(sun)
			var actor := Folk.new()
			panel.add_child(actor)
			actor.build("market")
			Tailor.fit(actor)
			if row == 1: Layers.folk(actor, "sima_negustor", "vale")
			actor.set_process(false)
			actor.rotation.y = [0.0, -.62, 1.53][col]
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 1.28
			panel.add_child(cam)
			cam.position = Vector3(0, 1.36, 4)
			cam.current = true
	for frame in 3:
		await RenderingServer.frame_post_draw
	var i := 0
	for node in root.get_children():
		if not node is SubViewport: continue
		var view: Image = node.get_texture().get_image()
		view.convert(Image.FORMAT_RGBA8)
		page.blit_rect(view, Rect2i(Vector2i.ZERO, view.get_size()), Vector2i(i % 3 * 410, floori(i / 3.0) * 480))
		i += 1
	quit(0 if i == 6 and page.save_png(args[0]) == OK else 1)
