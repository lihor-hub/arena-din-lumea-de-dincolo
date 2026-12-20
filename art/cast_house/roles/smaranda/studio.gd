extends SceneTree
## Studio neutru pentru Smaranda: actorul canonic din Tărâm înainte și după montaj,
## apoi vecinii din Tărâm (Floarea, Veta, Costea) pentru contrastul de siluetă.
## godot --rendering-method gl_compatibility --path <proiect> --script res://studio_smaranda.gd -- <director> [faze]

const BeyondPeople = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _place(node: Node3D, x: float) -> void:
	root.add_child(node)
	node.position = Vector3(x, 0, 0)

func _shot(name: String) -> void:
	for frame in 5: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))
	print("Salvat ", name)

func _hold(people: Array, yaw: float) -> void:
	for p in people:
		p.rotation.y = yaw
		p.station_yaw = yaw

func _run() -> void:
	root.size = Vector2i(1600, 800)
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
	var x := -1.7
	for dressed in [false, true]:
		var a = BeyondPeople.create_actor("Smaranda", {})
		_place(a, x)
		if dressed: Layers.folk(a, "smaranda", "beyond")
		people.append(a)
		x += .9
	for speaker in ["Floarea", "Veta", "Costea"]:
		var n = BeyondPeople.create_actor(speaker, {})
		if n:
			_place(n, x)
			people.append(n)
			x += .9
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.3
	await process_frame
	var centre := Vector3((-1.7 + x - .9) * .5, .95, 0)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2], ["spate.png", PI]]:
		_hold(people, 0.0)
		camera.position = centre + Vector3(sin(view[1]), 0, cos(view[1])) * 8
		camera.look_at(centre)
		await _shot(view[0])
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 28
	# Prim-planuri: subiectul singur în cadru.
	for i in [0, 1]:
		var p: Node3D = people[i]
		for q in people: q.visible = q == p
		_hold([p], 0.0)
		await process_frame
		var face: Vector3 = p.head.global_position + Vector3(0, .1, 0)
		for k in 4:
			var yaw: float = [0.0, .75, 1.57, 2.8][k]
			camera.position = face + Vector3(sin(yaw), .05, cos(yaw)) * 1.25
			camera.look_at(face)
			await _shot("cap-%d-%d.png" % [i, k])
		var waist: Vector3 = p.hips.global_position + Vector3(0, -.25, 0)
		for k in 3:
			var yaw: float = [0.0, .9, -2.4][k]
			camera.position = waist + Vector3(sin(yaw), .25, cos(yaw)) * 2.0
			camera.look_at(waist)
			await _shot("sort-%d-%d.png" % [i, k])
		for k in 2:
			var hand: Node3D = p.elbows[k]
			var at := hand.global_position + Vector3(0, -.12, 0)
			var yaw: float = [-.9, .9][k]
			camera.position = at + Vector3(sin(yaw), .2, cos(yaw)) * 1.0
			camera.look_at(at)
			await _shot("cot-%d-%d.png" % [i, k])
		# Gestul cu strachina în trei faze ale ciclului de lucru.
		var whole: Vector3 = p.global_position + Vector3(0, 1.0, 0)
		for k in 3:
			p.clock = p.profile.phase + [1.0, 6.0, 10.5][k]
			p.work_clock = p.clock
			p._process(0.0)
			camera.position = whole + Vector3(sin(.6), .1, cos(.6)) * 4.2
			camera.look_at(whole)
			await _shot("gest-%d-%d.png" % [i, k])
	quit()
