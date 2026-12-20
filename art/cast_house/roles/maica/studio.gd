extends SceneTree
## Studio neutru pentru Maica de Aramă: martora de la roată și Maica din luptă, înainte și după,
## plus vecinele de la Câmpie pentru siluetă.
## godot --rendering-method gl_compatibility --path <proiect> --script res://studio_maica.gd -- <director>

const CopperPeople = preload("res://regions/copper/people.gd")
const Profiles = preload("res://regions/copper/people/profiles.gd")
const Fighter = preload("res://fighter.gd")
const Stage = preload("res://regions/copper/encounters/stage.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _place(node: Node3D, x: float) -> void:
	root.add_child(node)
	node.position = Vector3(x, 0, 0)

func _shot(name: String) -> void:
	for frame in 6: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))
	print("Salvat ", name)

func _run() -> void:
	root.size = Vector2i(1600, 760)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6c6f73")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9c6c0")
	env.environment.ambient_light_energy = .55
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.75, .55, 0)
	sun.light_energy = 1.1
	root.add_child(sun)
	var people := []
	var x := -3.2
	for dressed in [false, true]:
		var a = CopperPeople.create_actor("Maica de Aramă", {})
		_place(a, x)
		if dressed: Layers.folk(a, "maica", "copper")
		people.append(a)
		x += .85
	for dressed in [false, true]:
		var rig := Fighter.new()
		_place(rig, x + .1)
		rig.build(true)
		Stage.dress(rig, "mother")
		if dressed: Layers.fighter(rig, "maica", "copper_bout")
		people.append(rig)
		x += .95
	for speaker in [Profiles.LINA, Profiles.TUDORA, Profiles.OANA]:
		var n = CopperPeople.create_actor(speaker, {})
		if n:
			_place(n, x)
			people.append(n)
			x += .85
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.6
	for p in people: p.set_process(false)
	for p in people: p.rotation.y = (PI / 2 if p is Fighter else 0.0)
	var centre := Vector3((-3.2 + x - .85) * .5, 1.05, 0)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2], ["spate.png", PI]]:
		camera.position = centre + Vector3(sin(view[1]), 0, cos(view[1])) * 8
		camera.look_at(centre)
		await _shot(view[0])
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 24
	for i in [0, 1]:
		var p: Node3D = people[i]
		var face: Vector3 = p.head.global_position + Vector3(0, .1, 0)
		for k in 3:
			var yaw: float = [0.0, .75, 1.57][k]
			camera.position = face + Vector3(sin(yaw), .05, cos(yaw)) * 1.5
			camera.look_at(face + Vector3(0, -.12, 0))
			await _shot("martora-%d-%d.png" % [i, k])
	for i in [2, 3]:
		var p: Node3D = people[i]
		var helm: Vector3 = p.head.global_position
		for k in 3:
			var yaw: float = [0.0, .8, PI / 2][k]
			camera.position = helm + Vector3(sin(yaw), .12, cos(yaw)) * 1.7
			camera.look_at(helm + Vector3(0, .02, 0))
			await _shot("lupta-%d-%d.png" % [i, k])
	quit()
