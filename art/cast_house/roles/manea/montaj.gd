extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(430, 470)
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("373839")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("ece4d9")
	world.environment = environment
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -32, 0)
	stage.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-22, 151, 0)
	rim.light_energy = .46
	stage.add_child(rim)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	camera.current = true
	var actor := Folk.new()
	stage.add_child(actor)
	actor.build("forge")
	Tailor.fit(actor)
	actor.set_process(false)
	var cloth := actor.get_node("TailoredClothes")
	cloth.set_process(false)
	var sheet := Image.create_empty(430 * 6, 470 * 2, false, Image.FORMAT_RGBA8)
	for row in 2:
		if row == 1: Layers.folk(actor, "manea", "vale")
		for column in 6:
			actor.clock = [0.0, 0.0, 0.0, 1.33, .71, 1.33][column]
			actor.warmth = 0.0
			actor._process(0.0)
			cloth._process(0.0)
			actor.rotation.y = [0.0, -.62, 1.45, .29, -.23, 0.0][column]
			actor.head.rotation = Vector3.ZERO
			camera.rotation = Vector3.ZERO
			if column == 3:
				camera.size = 2.49
				camera.position = Vector3(0, 1.17, 4)
			elif column == 4:
				camera.size = 1.23
				camera.position = Vector3(0, actor.torso.global_position.y+.06, 4)
			elif column == 5:
				camera.size = .36
				var prop: Node3D = actor.prop
				var target := prop.to_global(Vector3(0, 0, .13))
				var view := prop.global_basis * Vector3(.45, .6, .18)
				camera.position = target + view.normalized() * 2.4
				camera.look_at(target, Vector3.UP)
			else:
				camera.size = .50
				var offset := actor.head.global_position.y + .115
				camera.position = Vector3(0, offset, 4)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var capture := root.get_texture().get_image()
			capture.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(capture, Rect2i(0,0,430,470), Vector2i(430*column,470*row))
	if sheet.save_png(args[0]) != OK:
		quit(1)
		return
	quit()
