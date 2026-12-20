extends SceneTree
## Copiază la rădăcina unei copii Godot asamblate cu pachetul Sandu.
## Argumente după -- : dosar PNG, apoi opțional base / watch / scene.
## Produce patru cadre (față, trei sferturi, profil, spate) și un cadru apropiat de cap.

const Region = preload("res://regions/region_space.gd")
const People = preload("res://regions/copper/people.gd")
const SANDU = People.Profiles.SANDU

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var studio := Node3D.new()
	root.add_child(studio)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(520, 760)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a3f42")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .62
	env.ambient_light_color = Color("e9eef0")
	environment.environment = env
	studio.add_child(environment)
	var key := DirectionalLight3D.new()
	studio.add_child(key)
	key.rotation_degrees = Vector3(-32, -31, 0)
	key.light_energy = 1.05
	var rim := DirectionalLight3D.new()
	studio.add_child(rim)
	rim.rotation_degrees = Vector3(-21, 136, 0)
	rim.light_color = Color("dde6fd")
	rim.light_energy = .45
	var events := {}
	if args.has("watch"): events = {"copper.convoy_guard": 2, "copper.convoy": 0}
	var region := Region.new()
	studio.add_child(region)
	region.build({"bells": {"region": "copper", "floor": "foundry", "active": true, "events": events}})
	var actor = region.people[SANDU]
	var layers: Array = actor.get_meta(&"cast_house_layers", ["", "", []])[2]
	print("Sandu: straturi montate ", layers.size())
	if args.has("base"):
		for layer in layers: layer.hide()
	var scene := args.has("scene")
	var origin: Vector3 = actor.position
	var cam := Camera3D.new()
	studio.add_child(cam)
	cam.current = true
	if not scene:
		region.scenery.hide()
		for person in region.people.values():
			if person != actor: person.hide()
		for child in region.get_children():
			if child is DirectionalLight3D: child.hide()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	else:
		key.hide()
		rim.hide()
		environment.environment = region.environment
		cam.fov = 40.0
	actor.set_process(false)
	actor.clock = 6.25
	actor._process(0.0)
	var station: float = actor.rotation.y
	var shots := [["fata", 0.0, false], ["trei-sferturi", 40.0, false], ["profil", 90.0, false],
		["spate", 180.0, false], ["cap", 30.0, true], ["cot", -120.0, false]]
	for shot in shots:
		var angle := deg_to_rad(shot[1])
		var close: bool = shot[2]
		if not scene: actor.rotation.y = 0.0
		else: angle += station
		var target := origin + Vector3.UP * (1.62 if close else .95)
		if shot[0] == "cot": target = origin + Vector3.UP * 1.12
		cam.size = .62 if close else (1.0 if shot[0] == "cot" else 2.15)
		var offset := Vector3(sin(angle), .05, cos(angle)) * 3.0
		if scene: offset = Vector3(sin(angle), .35, cos(angle)) * (1.6 if close else 3.6)
		cam.position = target + offset
		cam.look_at(target)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path: String = args[0].path_join("%s.png" % shot[0])
		var err := root.get_texture().get_image().save_png(path)
		print("Salvat ", path, " ", err)
	quit()
