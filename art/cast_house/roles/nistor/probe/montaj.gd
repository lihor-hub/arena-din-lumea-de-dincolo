extends SceneTree

const People = preload("res://regions/glass/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var size := Vector2i(1260, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = size
	var screen := ColorRect.new()
	screen.color = Color("252827")
	screen.size = Vector2(size)
	root.add_child(screen)
	for row in 2:
		for col in 3:
			var panel := SubViewportContainer.new()
			panel.position = Vector2(col * 420, row * 500)
			panel.size = Vector2(418, 498)
			panel.stretch = true
			screen.add_child(panel)
			var view := SubViewport.new()
			view.own_world_3d = true
			panel.add_child(view)
			var world := WorldEnvironment.new()
			var environment := Environment.new()
			environment.background_mode = Environment.BG_COLOR
			environment.background_color = Color("333a3c")
			environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			environment.ambient_light_color = Color("f5e9dd")
			environment.ambient_light_energy = .66
			world.environment = environment
			view.add_child(world)
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-35, -25, 0)
			sun.light_energy = 1.15
			view.add_child(sun)
			var actor := People.create_actor("Nistor", {})
			view.add_child(actor)
			actor.set_process(false)
			actor.get_node("TailoredClothes").set_process(false)
			actor.rotation.y = 0.0
			actor.work_clock = 1.75 if col == 2 else 4.5
			actor._process(0.0)
			if row == 1: Layers.folk(actor, "nistor", "glass")
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = [ .64, .79, 2.03 ][col]
			view.add_child(cam)
			var target := Vector3(0, [1.60, 1.51, .93][col], .03)
			var bearing: float = [ .18, 1.37, -.50 ][col]
			cam.position = target + Vector3(sin(bearing)*3, .15, cos(bearing)*3)
			cam.look_at(target)
			cam.current = true
		var label := Label.new()
		label.position = Vector2(16, 460 + row * 500)
		label.add_theme_font_size_override("font_size", 19)
		label.text = ["Nistor · canon", "Nistor · cu piesele montate"][row]
		screen.add_child(label)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]) != OK:
		quit(1)
		return
	quit()
