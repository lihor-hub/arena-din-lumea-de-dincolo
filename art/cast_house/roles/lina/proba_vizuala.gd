extends SceneTree
## Copiază la rădăcina unei copii Godot asamblate cu pachetul Lina.
## Argumente după -- : fișier PNG, unghi, apoi opțional base / full / work / scene.

const Region = preload("res://regions/region_space.gd")
const People = preload("res://regions/copper/people.gd")
const LINA = People.Profiles.LINA

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var studio := Node3D.new()
	root.add_child(studio)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(652, 652)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("373d40")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	env.ambient_light_color = Color("e9eef0")
	environment.environment = env
	studio.add_child(environment)
	var key := DirectionalLight3D.new()
	studio.add_child(key)
	key.rotation_degrees = Vector3(-32, -31, 0)
	key.light_energy = 1.02
	var rim := DirectionalLight3D.new()
	studio.add_child(rim)
	rim.rotation_degrees = Vector3(-21, 136, 0)
	rim.light_color = Color("dde6fd")
	rim.light_energy = .42
	var region := Region.new()
	studio.add_child(region)
	region.build({"bells":{"region":"copper","floor":"foundry","active":true,"events":{}}})
	var actor = region.people[LINA]
	if args.has("base"):
		for layer in actor.get_meta(&"cast_house_layers",["","",[]])[2]:
			layer.hide()
	var origin: Vector3 = actor.position
	var cam := Camera3D.new()
	studio.add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var full := args.has("full")
	var scene := args.has("scene")
	if not scene:
		region.scenery.hide()
		for person in region.people.values():
			if person != actor: person.hide()
		for child in region.get_children():
			if child is DirectionalLight3D: child.hide()
	else:
		key.hide()
		rim.hide()
		environment.environment = region.environment
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 46.0
	actor.set_process(false)
	actor.clock = 2.25 if args.has("work") else 6.25
	actor._process(0.0)
	var angle := deg_to_rad(float(args[1]))
	if not scene: actor.rotation.y = 0.0
	else: angle += actor.rotation.y
	var target := origin + Vector3.UP * (.93 if full else 1.49)
	cam.size = 2.18 if full else .79
	var offset := Vector3(sin(angle), .03 if not full else .125, cos(angle))
	if scene: offset = Vector3(sin(angle), .9, cos(angle)) * 4.7
	cam.position = target + offset
	cam.look_at(target)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(args[0])
	print("Proba Lina: ", err)
	quit(err)
