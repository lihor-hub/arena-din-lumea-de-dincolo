extends SceneTree

const Folk = preload("res://folk.gd")
const Legend = preload("res://legend.gd")
const Tailor = preload("res://tailor.gd")
const People = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

var camera: Camera3D
var environment: Environment
var key: DirectionalLight3D
var fill: DirectionalLight3D

func _initialize() -> void:
	render.call_deferred()

func actor(which: String) -> Node3D:
	var figure: Node3D
	if which in ["beyond", "sanziana"]:
		figure = People.create_actor("Mărioara" if which == "beyond" else "Sânziana", {})
		root.add_child(figure)
	else:
		figure = Legend.Mihai.new() if which == "mihai" else Folk.new()
		root.add_child(figure)
		figure.build("child")
		Tailor.fit(figure, &"mihai" if which == "mihai" else &"")
		if which == "mihai": figure.scale *= 1.08
	figure.rotation = Vector3.ZERO
	figure.head.rotation = Vector3.ZERO
	figure.set_process(false)
	return figure

func shot(figure: Node3D, label: String, angle: float, portrait: bool, detail := false) -> void:
	var target: Vector3 = figure.head.to_global(Vector3(0,.063,.01)) if portrait else Vector3(0,.63,0)
	var direction := Vector3(sin(angle), .07, cos(angle))
	camera.size = .48 if portrait else 1.52
	if detail:
		target = figure.torso.to_global(Vector3(-.052,.080,.055))
		camera.size = .29
	camera.position = target+direction*3.4
	camera.look_at(target)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var output := OS.get_cmdline_user_args()[0].path_join(label + ".png")
	assert(root.get_texture().get_image().save_png(output) == OK)

func render() -> void:
	root.size = Vector2i(800, 450)
	var world := WorldEnvironment.new()
	environment = Environment.new()
	world.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#404a51")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3eb")
	environment.ambient_light_energy = .58
	root.add_child(world)
	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, -24, 0)
	key.light_color = Color("#ffedda")
	key.light_energy = .90
	root.add_child(key)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-27, 154, 0)
	fill.light_energy = .70
	root.add_child(fill)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	root.add_child(camera)
	if OS.get_cmdline_user_args().has("mihai"):
		key.light_color = Color("#cfdef7")
		key.light_energy = .73
		environment.background_color = Color("#354958")
		await shot(actor("mihai"), "mihai", -.37, false)
		quit()
		return
	var girl := actor("vale")
	await shot(girl, "vale-inainte-portret", -.20, true)
	await shot(girl, "vale-inainte-intreg", -.28, false)
	Layers.folk(girl,"marioara","vale")
	await shot(girl, "vale-dupa-portret", -.20, true)
	await shot(girl, "vale-dupa-profil", -1.42, true)
	await shot(girl, "vale-dupa-intreg", -.28, false)
	await shot(girl, "vale-detaliu", -.34, false, true)
	girl.free()
	girl = actor("beyond")
	environment.background_color = Color("#354958")
	key.light_color = Color("#cfdef7")
	key.light_energy = .73
	await shot(girl, "taram-inainte-portret", -.37, true)
	await shot(girl, "taram-inainte-intreg", -.37, false)
	Layers.folk(girl,"marioara","beyond")
	await shot(girl, "taram-dupa-portret", -.37, true)
	await shot(girl, "taram-dupa-profil", 1.32, true)
	await shot(girl, "taram-dupa-intreg", -.37, false)
	await shot(girl, "taram-detaliu", -.36, false, true)
	girl.free()
	for which in ["mihai", "sanziana"]:
		var other := actor(which)
		await shot(other, which, -.37, false)
		other.free()
	quit()
