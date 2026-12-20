extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const People = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("283036")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e2e8eb")
	env.ambient_light_energy = .66
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-26,-23,-10)
	sun.light_energy = 1.15
	var rim := DirectionalLight3D.new()
	stage.add_child(rim)
	rim.rotation_degrees = Vector3(-30,145,0)
	rim.light_color = Color("efc899")
	rim.light_energy = .54
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = .03
	camera.current = true
	var vale := Folk.new()
	stage.add_child(vale)
	vale.build("bells_sanziana")
	Tailor.fit(vale)
	var beyond := People.create_actor("Sânziana", {})
	stage.add_child(beyond)
	for actor in [vale, beyond]:
		actor.set_process(false)
		actor.hips.rotation = Vector3.ZERO
		actor.torso.rotation = Vector3.ZERO
		actor.head.rotation = Vector3.ZERO
		actor.rotation = Vector3.ZERO
	if args[0] == "lineup":
		vale.hide()
		Layers.folk(beyond, "sanziana", "beyond")
		var marioara := People.create_actor("Mărioara", {})
		stage.add_child(marioara)
		var mihai := preload("res://legend.gd").Mihai.new()
		stage.add_child(mihai)
		mihai.build("child")
		Tailor.fit(mihai,Tailor.MIHAI)
		mihai.scale *= 1.08
		for i in 3:
			var actor: Node3D = [marioara, beyond, mihai][i]
			actor.position.x = (i-1)*.52
			actor.rotation.y = -.47
			actor.hips.rotation = Vector3.ZERO
			actor.torso.rotation = Vector3.ZERO
			actor.head.rotation = Vector3.ZERO
			actor.set_process(false)
		camera.size = 1.47
		camera.position = Vector3(0,.72,3)
		camera.look_at(Vector3(0,.705,0))
		await process_frame
		await RenderingServer.frame_post_draw
		var rc := root.get_texture().get_image().save_png(args[1].path_join("distributie.png"))
		quit(rc)
		return
	for region in ["vale", "beyond"]:
		var actor: Node3D = vale if region == "vale" else beyond
		if args[0] == "mounted": Layers.folk(actor, "sanziana", region)
		if args[0] == "bounds":
			for socket in [actor.head, actor.torso]:
				for node in socket.get_children():
					if node is MeshInstance3D and node.mesh and node.visible:
						print(region, " ", node.name, " ", node.transform * node.get_aabb())
			continue
		vale.visible = region == "vale"
		beyond.visible = region == "beyond"
		for i in 4:
			actor.rotation.y = [0.0, -.62, 1.47, -.48][i]
			var target := Vector3(0, actor.eye_position().y - .045 if i < 3 else .65, .025)
			camera.size = .57 if i < 3 else 1.44
			camera.position = target + Vector3(0, .034, 3)
			camera.look_at(target)
			await process_frame
			await RenderingServer.frame_post_draw
			var path := args[1].path_join("%s_%s_%d.png" % [args[0],region,i])
			if root.get_texture().get_image().save_png(path) != OK: quit(1)
	quit()
