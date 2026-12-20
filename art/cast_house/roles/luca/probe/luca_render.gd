extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Glass = preload("res://regions/glass/people/actor.gd")
const Beyond = preload("res://regions/beyond/people/actor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(640, 640)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("32363b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	env.ambient_light_color = Color("f4ecdf")
	world.environment = env
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32,-31,0)
	sun.light_color = Color("fff3e1")
	sun.light_energy = 1.10
	studio.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-45,138,0)
	fill.light_color = Color("b7cfff")
	fill.light_energy = .76
	studio.add_child(fill)
	var cam := Camera3D.new()
	cam.position = Vector3(0,1.51,4)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var setup := [["front","vale",0.0,1.62,.50,0.0], ["threeq","vale",-.64,1.41,1.11,0.0],
		["profile","vale",-1.42,1.65,.53,0.0], ["back","vale",2.48,1.43,.95,0.0],
		["tongs","vale",-.21,.95,.81,4.0], ["idle","vale",.30,1.01,2.13,0.0],
		["mirror","mirror",.30,1.02,2.13,0.0], ["glass","glass",-.30,1.02,2.13,3.8],
		["beyond","beyond",.06,1.02,2.13,2.0], ["speech","vale",.19,1.64,.52,3.1],
		["neck","glass",.53,1.58,.71,3.8], ["manea","vale",.30,1.01,2.13,0.0]]
	for shot in setup:
		var actor: Node3D
		match shot[1]:
			"glass", "mirror":
				actor = Glass.new()
				actor.dress("Luca", {"bells": {"events": {"glass.luca": 0} if shot[1] == "glass" else {}}})
			"beyond":
				actor = Beyond.new()
				actor.dress("Luca", {})
			_:
				actor = Folk.new()
				actor.build("forge" if shot[0] == "manea" else "luca")
				Tailor.fit(actor)
		studio.add_child(actor)
		if shot[0] != "manea" and "fara" not in args:
			Layers.folk(actor,"luca","glass" if shot[1] == "mirror" else shot[1])
		actor.set_process(false)
		actor.get_node("TailoredClothes").set_process(false)
		actor.clock = shot[5]
		if shot[1] != "vale":
			actor.station_yaw = 0
			actor.work_clock = shot[5]
		actor.rotation.y = shot[2]
		actor._process(0.015)
		actor.rotation.y = shot[2]
		if shot[0] == "speech":
			actor.listen_to(Vector3(.5,1.8,2.0))
			actor.speak(true)
			actor.speech_open = .85
			for i in 12: actor._process(.02)
		cam.size = shot[4]
		cam.position.y = shot[3]
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var status := root.get_texture().get_image().save_png(args[0].path_join(shot[0]+".png"))
		assert(status == OK)
		actor.free()
	quit()
