extends SceneTree

const People = preload("res://regions/court/people.gd")
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Copper = preload("res://regions/copper/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var prefix := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(640, 760)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("353c43")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("ded9d1")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, -26, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	var actor := People.create_actor("Jupâneasa Stanca", {})
	studio.add_child(actor)
	Layers.folk(actor, "stanca", "court")
	actor.set_process(false)
	for shot in [["fata", 0., .62, 1.52], ["profil", -1.32, .62, 1.52],
			["trei-sferturi", -.58, .72, 1.47], ["silueta", .36, 1.96, .91],
			["spate", 2.85, 1.96, .91]]:
		actor.rotation.y = shot[1]
		cam.size = shot[2]
		cam.position = Vector3(0, shot[3], 4)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(prefix + "-" + shot[0] + ".jpg", .92) != OK:
			quit(1)
			return
	if OS.get_cmdline_user_args().has("context"):
		actor.hide()
		root.size = Vector2i(1260, 620)
		cam.size = 2.23
		cam.position = Vector3(0, 1.04, 4)
		environment.adjustment_enabled = true
		environment.adjustment_saturation = 0.0
		var radu := Folk.new()
		studio.add_child(radu)
		radu.build("manor")
		var lineup := [
			radu, People.create_actor("Voievodul Mircea", {}),
			People.create_actor("Banul Stroe", {}), actor,
			Copper.create_actor("Pavel, omul vămii", {}),
		]
		for i in lineup.size():
			var person: Node3D = lineup[i]
			if person.get_parent() == null:
				studio.add_child(person)
			Tailor.fit(person)
			person.show()
			person.set_process(false)
			person.position.x = (i-2)*.82
			person.rotation.y = .22
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(prefix + "-rang.jpg", .92) != OK:
			quit(1)
			return
	quit()
