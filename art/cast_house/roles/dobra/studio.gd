extends SceneTree
## Studio neutru pentru Dobra: actorul canonic din Munți și același actor cu straturile pachetului,
## lângă vecinele de comparat (Iana de la bolnița Târgului, Ruxandra, Nistor).
## godot --rendering-method gl_compatibility --path <proiect> --script res://studio_dobra.gd -- <director> [poza]
const Glass = preload("res://regions/glass/people.gd")
const Court = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _shot(name: String) -> void:
	for frame in 6: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))
	print("Salvat ", name)

func _actor(make: Callable, speaker: String, key: String, form: String, x: float, pose: float) -> Node3D:
	var a: Node3D = make.call(speaker, {})
	root.add_child(a)
	a.position = Vector3(x, 0, 0)
	if key != "": Layers.folk(a, key, form)
	if "work_clock" in a: a.work_clock = pose
	a._process(0)
	a.set_process(false)
	if a.has_node("TailoredClothes"): a.get_node("TailoredClothes").set_process(false)
	return a

func _run() -> void:
	var pose := float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else .4
	root.size = Vector2i(1500, 760)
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
	var g := Callable(Glass, "create_actor")
	var c := Callable(Court, "create_actor")
	var people := [
		_actor(g, "Dobra", "", "", -1.35, pose),
		_actor(g, "Dobra", "dobra", "glass", -.45, pose),
		_actor(c, "Iana, de la bolniță", "iana", "court", .45, pose),
		_actor(g, "Ruxandra", "ruxandra", "glass", 1.35, pose),
	]
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.15
	var centre := Vector3(0, .92, 0)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2], ["spate.png", PI]]:
		camera.position = centre + Vector3(sin(view[1]), 0, cos(view[1])) * 8
		camera.look_at(centre)
		await _shot(view[0])
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 22
	root.size = Vector2i(900, 760)
	for i in [0, 1]:
		var p: Node3D = people[i]
		for other in people: other.visible = other == p
		var face: Vector3 = p.head.global_position + Vector3(0, .1, 0)
		for k in 5:
			var yaw: float = [0.0, .75, 1.57, 3.14, -1.0][k]
			camera.position = face + Vector3(sin(yaw), .05, cos(yaw)) * 1.35
			camera.look_at(face + Vector3(0, -.12, 0))
			await _shot("cap-%d-%d.png" % [i, k])
	for i in [0, 1]:
		var p: Node3D = people[i]
		for other in people: other.visible = other == p
		var mid: Vector3 = p.torso.global_position + Vector3(0, -.06, 0)
		for k in 5:
			var yaw: float = [0.0, .8, -1.25, 1.57, 3.14][k]
			camera.position = mid + Vector3(sin(yaw), .25, cos(yaw)) * 2.6
			camera.look_at(mid)
			await _shot("trup-%d-%d.png" % [i, k])
	quit()
