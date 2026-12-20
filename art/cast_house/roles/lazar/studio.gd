extends SceneTree
## Studio neutru pentru Lazăr: actorul din Tărâm și Paznicul de la stăvilar, înainte și după,
## plus vecinii din Tărâm (Clopotarul, Iovan, Toma) pentru contrastul de siluetă.
## godot --rendering-method gl_compatibility --path <proiect> --script res://studio_lazar.gd -- <director>

const BeyondPeople = preload("res://regions/beyond/people.gd")
const Fighter = preload("res://fighter.gd")
const Stage = preload("res://regions/beyond/encounters/stage.gd")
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
	var x := -3.0
	for dressed in [false, true]:
		var a = BeyondPeople.create_actor("Paznicul stăvilarului", {})
		_place(a, x)
		if dressed: Layers.folk(a, "lazar", "beyond")
		people.append(a)
		x += .85
	for dressed in [false, true]:
		var rig := Fighter.new()
		_place(rig, x + .1)
		rig.build(false)
		Stage.dress(rig, "warden")
		if dressed: Layers.fighter(rig, "lazar", "beyond_bout")
		people.append(rig)
		x += .95
	for speaker in ["Clopotarul", "Iovan", "Toma"]:
		var n = BeyondPeople.create_actor(speaker, {})
		if n:
			_place(n, x)
			people.append(n)
			x += .85
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.6
	await process_frame
	for p in people: p.set_process(false)
	var centre := Vector3((-3.0 + x - .85) * .5, 1.05, 0)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2], ["spate.png", PI]]:
		camera.position = centre + Vector3(sin(view[1]), 0, cos(view[1])) * 8
		camera.look_at(centre)
		for p in people: p.rotation.y = (-PI / 2 if p is Fighter else 0.0)
		await _shot(view[0])
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 28
	# Prim-planuri: subiectul singur în cadru, ceilalți ascunși.
	for i in [0, 1]:
		var p: Node3D = people[i]
		for q in people: q.visible = q == p
		var face := p.global_position + Vector3(0, 1.66, 0)
		for k in 3:
			var yaw: float = [0.0, .75, 2.5][k]
			camera.position = face + Vector3(sin(yaw), .05, cos(yaw)) * 1.6
			camera.look_at(face + Vector3(0, -.15, 0))
			await _shot("portret-%d-%d.png" % [i, k])
		camera.position = p.global_position + Vector3(1.4, 1.5, -2.6)
		camera.look_at(p.global_position + Vector3(0, 1.25, 0))
		await _shot("spate-%d.png" % i)
		# Mânecile: nasturele de strajă pe mâneca stângă a rigului (indicele 0).
		var hand: Node3D = p.wrists[0]
		var at := hand.global_position
		for k in 2:
			var yaw: float = [-.9, .4][k]
			camera.position = at + Vector3(sin(yaw), .15, cos(yaw)) * .75
			camera.look_at(at + Vector3(0, .08, 0))
			await _shot("maneca-%d-%d.png" % [i, k])
	for i in [2, 3]:
		var rig: Node3D = people[i]
		for q in people: q.visible = q == rig
		var helm := rig.global_position + Vector3(0, 1.45, 0)
		for k in 3:
			var yaw: float = [.45, 1.6, 3.6][k]
			camera.position = helm + Vector3(sin(yaw), .2, cos(yaw)) * 2.1
			camera.look_at(helm + Vector3(0, -.2, 0))
			await _shot("lupta-%d-%d.png" % [i, k])
		var hand: Node3D = rig.arms[1]
		camera.position = hand.global_position + Vector3(.35, .25, .75)
		camera.look_at(hand.global_position)
		await _shot("lupta-maneca-%d.png" % i)
	quit()
