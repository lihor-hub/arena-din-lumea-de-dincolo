extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Court = preload("res://regions/court/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var phase := args[0]
	var tight := phase.begins_with("cap")
	var whole := phase == "siluete"
	var arcade := phase == "targ"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260 if whole else 1440, 690)
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("30383e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("ebedf2")
	world.environment = environment
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -34, 0)
	sun.light_energy = 1.0
	sun.light_color = Color("fff0da")
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, 144, 0)
	fill.light_energy = .47
	fill.light_color = Color("c9e6ff")
	stage.add_child(fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.45 if whole else (.66 if tight else 1.42)
	stage.add_child(cam)
	cam.position = Vector3(0, 1.17 if whole else (1.84 if tight else 1.43), 6)
	cam.current = true
	for i in (4 if whole else 3):
		var actor: Node3D
		if arcade or (whole and i in [2,3]):
			actor = Court.create_actor("Nae, temnicerul" if whole and i == 3 else "Străjerul Dinu", {})
			stage.add_child(actor)
		else:
			actor = Folk.new()
			stage.add_child(actor)
			actor.build("bailey" if whole and i == 0 else "watch")
			Tailor.fit(actor)
		if i >= 1 and not (whole and i == 3):
			Layers.folk(actor, "dinu", "court" if arcade or (whole and i == 2) else "vale")
		actor.set_process(false)
		actor.clock = 1.25 if i == 2 else 3.5
		actor.near = i == 2 and not tight
		actor._process(.20 if actor.near else 0.0)
		actor.head.rotation = Vector3(0.01, 0, 0)
		actor.torso.rotation = Vector3.ZERO
		actor.rotation.y = -.60 if whole else ([-.50, -.50, .52][i] if not tight else [-.58, -.58, -1.50][i])
		if phase == "cap-fata":
			actor.rotation.y = .40 if i == 2 else 0.0
		actor.position.x = (i - 1.5) * 1.06 if whole else (i-1) * (.44 if tight else .83)
		if whole:
			monochrome(actor)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(args[1]) != OK:
		quit(1)
		return
	print("Salvat ", phase)
	quit()

func monochrome(node: Node) -> void:
	if node is MeshInstance3D and node.mesh and node.visible:
		var old := node.material_override as StandardMaterial3D
		if old == null or old.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			var matte := StandardMaterial3D.new()
			matte.albedo_color = Color("c5c6c7")
			matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			matte.cull_mode = BaseMaterial3D.CULL_DISABLED
			node.material_override = matte
	for child in node.get_children():
		monochrome(child)
