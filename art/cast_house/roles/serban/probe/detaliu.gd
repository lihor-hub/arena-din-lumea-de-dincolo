extends SceneTree
## Prim-plan pe mânecar și cârpă, în postura de lucru, din trei unghiuri.
const Actor = preload("res://regions/copper/people/actor.gd")
const Profiles = preload("res://regions/copper/people/profiles.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260, 670)
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .7
	environment.ambient_light_color = Color("f6efea")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30,-20,0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = .78
	studio.add_child(cam)
	cam.position = Vector3(0,1.02,4)
	cam.current = true
	for i in 3:
		var actor := Actor.new()
		studio.add_child(actor)
		actor.dress(Profiles.SERBAN,{})
		if args.has("layer"): Layers.folk(actor,"serban","copper")
		actor.set_process(false)
		actor.position.x = (i-1)*.62
		actor.rotation.y = [-2.6,.9,2.2][i]
		actor.clock = [3.0,6.0,1.9][i]
		actor._process(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	quit(0 if root.get_texture().get_image().save_png(args[0]) == OK else 1)
