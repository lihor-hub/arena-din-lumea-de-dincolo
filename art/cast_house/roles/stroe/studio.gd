extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Copper = preload("res://regions/copper/people.gd")
const People = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func image(view: SubViewport, prefix: String, suffix: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	if view.get_texture().get_image().save_png(prefix + suffix + ".png") != OK:
		push_error("Nu s-a salvat captura.")

func _run() -> void:
	var prefix := OS.get_cmdline_user_args()[0]
	var view := SubViewport.new()
	view.size = Vector2i(528, 600)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var studio := Node3D.new()
	view.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("373338")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("ebe5de")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-20,0)
	sun.light_energy = 1.15
	studio.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-31,147,0)
	back.light_energy = .36
	studio.add_child(back)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var speaker := "Banul Stroe"
	var actor = People.create_actor(speaker, {})
	studio.add_child(actor)
	actor.clock = .36
	actor._process(0.0)
	actor.set_process(false)
	var lift: float = actor.routine_strength
	var stations := [[0.,1.725,.70,"_front"], [-.70,1.725,.70,"_oblic"],
		[-1.42,1.725,.70,"_profil"], [-.17,1.31,.61,"_pecete"], [-.40,1.04,2.24,"_intreg"]]
	for variant in ["_inainte", "_dupa"]:
		if variant == "_dupa": Layers.folk(actor,"stroe","court")
		for pose in stations:
			actor.rotation.y = pose[0]
			cam.size = pose[2]
			cam.position = Vector3(0,pose[1]+.06,4)
			cam.look_at(Vector3(0,pose[1],0))
			await image(view,prefix,variant+pose[3])
	actor.hide()
	var radu = Folk.new()
	studio.add_child(radu)
	radu.build("manor")
	Tailor.fit(radu)
	radu.hide()
	var mircea = People.create_actor("Voievodul Mircea", {})
	studio.add_child(mircea)
	mircea.hide()
	var stanca = People.create_actor("Jupâneasa Stanca", {})
	studio.add_child(stanca)
	stanca.hide()
	var pavel = Copper.create_actor("Pavel, omul vămii", {})
	studio.add_child(pavel)
	pavel.hide()
	cam.size = 2.30
	cam.position = Vector3(0,1.10,4)
	cam.look_at(Vector3(0,1.04,0))
	for row in [[radu,"radu"],[mircea,"mircea"],[actor,"stroe"],[stanca,"stanca"],[pavel,"pavel"]]:
		var neighbor: Node3D = row[0]
		neighbor.show()
		neighbor.set_process(false)
		neighbor.rotation.y = -.48
		await image(view,prefix,"_cast_"+row[1])
		neighbor.hide()
	print("Ridicarea peceții: %.3f" % lift)
	quit()
