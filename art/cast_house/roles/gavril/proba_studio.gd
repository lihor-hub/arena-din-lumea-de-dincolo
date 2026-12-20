extends SceneTree
## Studio neutru: Gavril canonic față de Gavril montat, din față, trei sferturi, profil și spate.
## Rulează din copia asamblată: godot --path godot --script res://tests/gavril_studio.gd -- imagine.png [aproape]
const Actor = preload("res://regions/glass/people/actor.gd")
const Profiles = preload("res://regions/glass/people/profiles.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var close := args.size() > 1
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1800, 760)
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
	cam.size = .62 if close else 2.0
	studio.add_child(cam)
	cam.position = Vector3(0,1.62 if close else 1.0,4)
	cam.current = true
	var yaws := [0.0, 0.0, .66, -.66, 1.55, PI]
	var names := ["Canonic", "Montat · față", "Trei sferturi −X", "Trei sferturi +X", "Profil −X", "Spate"]
	for i in 6:
		var actor = Actor.new()
		actor.dress(Profiles.RESCUED, {})
		studio.add_child(actor)
		if i > 0: Layers.folk(actor, "gavril", "glass")
		actor.set_process(false)
		actor.position.x = (i-2.5)*(.30 if close else .58)
		actor.rotation.y = yaws[i]
		var label := Label.new()
		label.text = names[i]
		label.position = Vector2(i*300, 712)
		label.size.x = 300
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 23)
		label.add_theme_constant_override("outline_size", 6)
		studio.add_child(label)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(args[0])
	print("Salvat ", args[0])
	quit(ok)
