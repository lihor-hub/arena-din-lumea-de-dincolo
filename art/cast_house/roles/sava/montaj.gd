extends SceneTree
## Capturi comparabile dintr-o copie a jocului cu pachetul asamblat.
## --script res://montaj.gd -- <dosar de ieșire existent>

const People = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var output := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260,620)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("37373a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8e7ed")
	env.ambient_light_energy = .66
	world.environment = env
	studio.add_child(world)
	for pair in [[Vector3(-19,-34,0), .90],[Vector3(-32,148,0), .63]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = pair[0]
		sun.light_energy = pair[1]
		studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	for mounted in [true,false]:
		for full in [true,false]:
			cam.size = 2.26 if full else .89
			cam.position = Vector3(0,1.0 if full else 1.56,4)
			var actors := Node3D.new()
			studio.add_child(actors)
			for i in 3:
				var actor = People.create_actor("Dascălul Sava",{})
				actors.add_child(actor)
				if mounted: Layers.folk(actor,"sava","court")
				actor.set_process(false)
				actor.position.x = [-1.12,0,1.06][i] if full else [-.55,.02,.46][i]
				actor.rotation.y = [0.0,-.62,1.48][i]
				actor.clock = .98 if full and i == 1 else 8.0
				actor._process(.016)
				if not full: actor.head.rotation.y = 0
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var filename := ("nou" if mounted else "vechi") + ("-intreg.png" if full else "-portret.png")
			if root.get_texture().get_image().save_png(output.path_join(filename)) != OK:
				quit(1)
				return
			actors.free()
	quit()
