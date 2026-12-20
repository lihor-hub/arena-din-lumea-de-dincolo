extends SceneTree
const Ignat = preload("res://regions/beyond/people/actor.gd")
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1770, 680)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("efe7db")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-28,0)
	sun.light_energy = .86
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.04
	studio.add_child(cam)
	cam.position = Vector3(0,1.58,4)
	cam.current = true
	for i in 5:
		var actor := Ignat.new() if i == 4 else Folk.new()
		studio.add_child(actor)
		if i == 4:
			actor.dress("Clopotarul", {})
		else:
			actor.build("villager")
			Tailor.fit(actor)
			if i > 0: Layers.folk(actor, "clopotar_vale", "vale")
		actor.set_process(false)
		actor.position.x = (i-2)*.535
		actor.rotation.y = [0.0,0.0,-.66,-1.55,-.33][i]
		var label := Label.new()
		label.text = ["Inițial", "Montat · față", "Montat · trei sferturi", "Montat · profil", "Ignat · reper"][i]
		label.position = Vector2(18+i*350, 623)
		label.size.x = 340
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 23)
		label.add_theme_constant_override("outline_size", 6)
		studio.add_child(label)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]))
