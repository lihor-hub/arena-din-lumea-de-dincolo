extends SceneTree
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Court = preload("res://regions/court/people.gd")
const Copper = preload("res://regions/copper/people.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var prefix := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260, 770)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("303339")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .63
	environment.ambient_light_color = Color("eee3d7")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -30, 0)
	studio.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-21, 150, 0)
	fill.light_energy = .45
	studio.add_child(fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var cast := []
	for i in 3:
		var actor := Folk.new()
		studio.add_child(actor)
		actor.build("manor")
		Tailor.fit(actor)
		actor.clock = 1.7
		actor._process(0.0)
		actor.set_process(false)
		actor.rotation.y = [0.0, -.60, 1.31][i]
		if i > 0 and OS.get_cmdline_user_args().size() > 1:
			Layers.folk(actor, "radu", ["", "vale", "interior"][i])
		cast.append(actor)
	for view in ["aproape", "port"]:
		var near_view: bool = view == "aproape"
		cam.size = .87 if near_view else 2.25
		cam.position = Vector3(0, 1.69 if near_view else 1.03, 5)
		for i in 3:
			cast[i].position.x = (i-1)*(.46 if near_view else 1.06)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(prefix+"-"+view+".png") != OK:
			quit(1)
			return
	if OS.get_cmdline_user_args().size() > 1:
		for actor in cast:
			actor.free()
		var radu := Folk.new()
		studio.add_child(radu)
		radu.build("manor")
		Tailor.fit(radu)
		Layers.folk(radu,"radu","interior")
		cast = [radu, Court.create_actor("Voievodul Mircea",{}),
			Court.create_actor("Banul Stroe",{}), Court.create_actor("Jupâneasa Stanca",{}),
			Copper.create_actor("Pavel, omul vămii",{})]
		cam.size = 2.45
		cam.position = Vector3(0,1.10,5)
		for i in cast.size():
			var actor: Node3D = cast[i]
			if i > 0: studio.add_child(actor)
			actor.position.x = (i-2)*.73
			actor.rotation.y = -.22
			actor._process(0.0)
			actor.set_process(false)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(prefix+"-rang.png") != OK:
			quit(1)
			return
		var gris := StandardMaterial3D.new()
		gris.albedo_color = Color("a6a6a6")
		environment.ambient_light_color = Color.WHITE
		for actor in cast:
			for mesh in actor.find_children("*","MeshInstance3D",true,false):
				if mesh.is_visible_in_tree() and mesh.mesh:
					mesh.material_override = gris
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(prefix+"-monocrom.png") != OK:
			quit(1)
			return
	quit()
