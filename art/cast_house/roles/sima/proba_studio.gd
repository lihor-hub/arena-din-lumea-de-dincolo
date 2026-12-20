extends SceneTree
## Studio neutru: Sima canonic față de Sima montat (Tărâm, `beyond`), din față, trei sferturi,
## profil și spate. Din copia asamblată:
## godot --path godot --script res://tests/sima_studio.gd -- imagine.png [aproape] [mono]
const Actor = preload("res://regions/beyond/people/actor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var close := args.size() > 1 and args[1] == "1"
	var mono := args.size() > 2 and args[2] == "1"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1800, 760)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("d8d4cc") if mono else Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = 0.0 if mono else .66
	environment.ambient_light_color = Color("efe7db")
	world.environment = environment
	studio.add_child(world)
	if not mono:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-28,-28,0)
		sun.light_energy = .86
		studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0 if close else 2.0
	studio.add_child(cam)
	cam.position = Vector3(0,1.56 if close else 1.0,4)
	cam.current = true
	var yaws := [0.0, 0.0, .66, -.66, 1.55, PI]
	var names := ["Canonic", "Montat · față", "Trei sferturi −X", "Trei sferturi +X", "Profil −X", "Spate"]
	for i in 6:
		var actor = Actor.new()
		actor.dress("Sima", {})
		studio.add_child(actor)
		if i > 0: Layers.folk(actor, "sima", "beyond")
		actor.set_process(false)
		actor.position = Vector3((i-2.5)*(.40 if close else .58), 0, 0)
		actor.rotation.y = yaws[i]
		if mono:
			var flat := StandardMaterial3D.new()
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flat.albedo_color = Color("1d1d1f")
			for mesh in actor.find_children("*", "MeshInstance3D", true, false):
				mesh.material_override = flat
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
	quit(0 if ok == OK else 1)
