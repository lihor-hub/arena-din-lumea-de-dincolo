extends SceneTree
## Comparație de formă cu distribuția de bază. Numai Nistor primește pachetul.

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Glass = preload("res://regions/glass/people.gd")
const Copper = preload("res://regions/copper/people.gd")
const Beyond = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1420, 495)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("252525")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .65
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 25, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.45
	studio.add_child(cam)
	cam.position = Vector3(0,1.14,8)
	cam.current = true
	var actors: Array[Folk] = []
	for role in ["forge","luca"]:
		var actor := Folk.new()
		studio.add_child(actor)
		actor.build(role)
		Tailor.fit(actor)
		actors.append(actor)
	actors.append(Copper.create_actor(Copper.Profiles.SERBAN,{}))
	actors.append(Beyond.create_actor("Toma",{}))
	actors.append(Beyond.create_actor("Iovan",{}))
	actors.append(Glass.create_actor("Nistor",{}))
	var gray := StandardMaterial3D.new()
	gray.albedo_color = Color("999999")
	gray.cull_mode = BaseMaterial3D.CULL_DISABLED
	gray.roughness = 1.0
	for i in actors.size():
		var actor := actors[i]
		if not actor.get_parent(): studio.add_child(actor)
		actor.set_process(false)
		actor.get_node("TailoredClothes").set_process(false)
		actor.position.x = (i - 2.5) * 1.16
		actor._process(0.0)
		actor.rotation.y = -.34
		if i == 5:
			Layers.folk(actor,"nistor","glass")
			actor.work_clock = 1.75
			actor._process(0.0)
		for shape: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			shape.material_override = gray
		var label := Label.new()
		label.text = ["Manea", "Luca", "Șerban", "Toma", "Iovan", "Nistor"][i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(9+i*234.7,452)
		label.size.x = 225
		label.add_theme_font_size_override("font_size",22)
		root.add_child(label)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit(0 if result == OK else 1)
