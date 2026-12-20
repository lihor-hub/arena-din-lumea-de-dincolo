extends SceneTree
## Studio neutru pentru Iovan: înainte și după, plus vecinii de meserie din Tărâm.
## godot --rendering-method gl_compatibility --path <proiect> --script res://studio.gd -- <director>

const CourtPeople = preload("res://regions/court/people.gd")
const BeyondPeople = preload("res://regions/beyond/people.gd")
const Fighter = preload("res://fighter.gd")
const Stage = preload("res://regions/court/encounters/stage.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _place(node: Node3D, x: float, yaw := 0.0) -> void:
	root.add_child(node)
	node.position = Vector3(x, 0, 0)
	node.rotation.y = yaw

func _shot(camera: Camera3D, name: String) -> void:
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
	var x := -3.0
	for form in ["court", "beyond"]:
		for dressed in [false, true]:
			var a = CourtPeople.create_actor("Iovan", {}) if form == "court" else BeyondPeople.create_actor("Iovan", {})
			_place(a, x)
			if dressed: Layers.folk(a, "iovan", form)
			people.append(a)
			x += .85
	for dressed in [false, true]:
		var rig := Fighter.new()
		_place(rig, x + .1, PI / 2)
		rig.build(true)
		Stage.dress_watch(rig, "bell")
		if dressed: Layers.fighter(rig, "iovan", "court_bout")
		people.append(rig)
		x += .95
	for speaker in ["Toma", "Lazăr"]:
		var n = BeyondPeople.create_actor(speaker, {})
		if n:
			_place(n, x)
			people.append(n)
			x += .85
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.6
	for p in people: p.set_process(false)
	var centre := Vector3((-3.0 + x - .85) * .5, 1.05, 0)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2]]:
		camera.position = centre + Vector3(sin(view[1]), 0, cos(view[1])) * 8
		camera.look_at(centre)
		for p in people: p.rotation.y = (PI / 2 if p is Fighter else 0.0)
		await _shot(camera, view[0])
	# Portrete apropiate, Târg și Tărâm, după montaj.
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 28
	for i in [1, 3]:
		var p: Node3D = people[i]
		var face := p.global_position + Vector3(0, 1.62, 0)
		for k in 2:
			var yaw: float = [0.0, .7][k]
			camera.position = face + Vector3(sin(yaw), .05, cos(yaw)) * 1.7
			camera.look_at(face + Vector3(0, -.18, 0))
			await _shot(camera, "portret-%d-%d.png" % [i, k])
	var bout: Node3D = people[5]
	var helm := bout.global_position + Vector3(0, 1.45, 0)
	for k in 2:
		var yaw: float = [0.0, .8][k]
		camera.position = helm + Vector3(sin(yaw), .1, cos(yaw)) * 2.2
		camera.look_at(helm + Vector3(0, -.2, 0))
		await _shot(camera, "lupta-%d.png" % k)
	quit()
