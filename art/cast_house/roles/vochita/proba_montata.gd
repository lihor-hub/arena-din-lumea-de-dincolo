extends SceneTree

const People = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var output := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(430, 540)
	root.msaa_3d = Viewport.MSAA_4X
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("32363b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f4ede3")
	env.ambient_light_energy = .66
	world.environment = env
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -31, 0)
	sun.light_energy = .76
	sun.shadow_enabled = true
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	for pass_id in ["baza", "montat", "iana"]:
		var speaker := "Iana, de la bolniță" if pass_id == "iana" else "Vochița"
		var actor = People.create_actor(speaker, {})
		studio.add_child(actor)
		actor.set_process(false)
		actor.rotation.y = 0
		actor.clock = 5.61
		actor._process(0)
		if pass_id == "montat":
			Layers.folk(actor, "vochita", "court")
			if not actor.head.has_node("CastHouseOverlay") or not actor.torso.has_node("CastHouseOverlay"):
				push_error("Lipsește stratul de autor pentru Vochița.")
				quit(1)
				return
		for pose: Array in [["fata",0.0], ["trei_sferturi",.66], ["profil",1.57], ["spate",-2.65], ["corp",.36], ["gest",.49], ["privire",-.54]]:
			var full: bool = pose[0] == "corp"
			if pose[0] == "gest":
				actor.clock = 1.15
				actor._process(0)
			var p: Vector3 = actor.head.global_position
			var focus := Vector3(p.x, .88 if full else p.y-.008, p.z+.028)
			cam.size = 1.88 if full else .69
			cam.position = focus + Vector3(sin(pose[1]), .10 if full else .015, cos(pose[1])) * 3
			cam.look_at(focus)
			if pose[0] == "privire":
				actor.listen_to(cam.global_position)
				actor.speak(true)
				for frame in 19: actor._process(1.0 / 60.0)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(output.path_join(pass_id + "-" + pose[0] + ".png")) != OK:
				quit(1)
				return
		actor.free()
	quit()
