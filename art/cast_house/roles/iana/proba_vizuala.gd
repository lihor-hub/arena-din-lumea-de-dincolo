extends SceneTree
## Probă neutră cu actorul Târgului. Argumente după --: fișier PNG,
## portrait, full sau court, authored sau baseline și opțional lift.

const Region = preload("res://regions/region_space.gd")
const People = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const SPEAKER := "Iana, de la bolniță"

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260, 680)
	if args[1] == "court":
		await _court(args[0])
		return
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("373737")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .83
	environment.ambient_light_color = Color("e6e5e2")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-28,0)
	sun.light_energy = .89
	studio.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-14,144,0)
	fill.light_energy = .38
	studio.add_child(fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var portrait := args[1] == "portrait"
	cam.size = .73 if portrait else 1.77
	studio.add_child(cam)
	cam.position = Vector3(0,1.33 if portrait else .86,4)
	cam.current = true
	var step := .438 if portrait else 1.02
	for i in 3:
		var actor := People.create_actor(SPEAKER, {})
		studio.add_child(actor)
		if args[2] == "authored":
			Layers.folk(actor, "iana", "court")
		actor.set_process(false)
		actor.position.x = (i - 1) * step
		actor.rotation.y = [0.0, -.68, -1.57][i]
		actor.clock = 9.79 if args.size() > 3 else 6.05
		actor._process(0.0)
		if args.size() > 3 and i == 2:
			actor.eyelids.set_blend_shape_value(0, 1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(args[0])
	quit(0 if error == OK else 1)

func _court(output: String) -> void:
	var scene := Region.new()
	root.add_child(scene)
	var events := {}
	for id in ["valley.wreath", "valley.toader", "valley.loom", "valley.luca", "valley.slate",
		"court.guard", "court.crier", "court.mircea", "court.costea", "court.register", "court.stroe",
		"court.infirmary"]:
		events[id] = 0
	scene.build({"choices": {"17": 0}, "bells": {"region": "court", "floor": "market",
		"active": true, "tracking": true, "events": events}})
	var world := WorldEnvironment.new()
	world.environment = scene.environment
	scene.add_child(world)
	var actor: Node3D = scene.people[SPEAKER]
	var cam := Camera3D.new()
	cam.fov = 49
	scene.add_child(cam)
	var subject := actor.global_position
	cam.global_position = subject + Vector3(-1.06, 1.57, 2.43)
	cam.look_at(subject + Vector3(0, .93, 0), Vector3.UP)
	cam.current = true
	actor.set_process(false)
	actor.clock = 9.79
	actor._process(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	quit(0 if root.get_texture().get_image().save_png(output) == OK else 1)
