extends SceneTree

const People = preload("res://regions/glass/people.gd")
const Region = preload("res://regions/region_space.gd")
const Game = preload("res://campaign.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 660)
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("30363d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .64
	env.ambient_light_color = Color("eadfce")
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-29,0)
	sun.light_energy = 1.18
	stage.add_child(sun)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(-28,141,0)
	bounce.light_color = Color("b0c9df")
	bounce.light_energy = .43
	stage.add_child(bounce)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.525
	stage.add_child(cam)
	cam.current = true
	cam.position = Vector3(0,1.63,5)
	var actors: Array = []
	for row in 2:
		root.size = Vector2i(1260, 420)
		cam.size = .380
		cam.position.y = 1.654
		for col in 3:
			var actor = People.create_actor("Ruxandra",{})
			stage.add_child(actor)
			actor.set_process(false)
			actor.get_node("TailoredClothes").set_process(false)
			actor.work_clock = .4
			actor._process(0)
			actor.rotation.y = [0.0, -.65, 1.51][col]
			actor.position.x = (col-1)*.34
			if row == 1: Layers.folk(actor,"ruxandra","glass")
			actors.append(actor)
		await _capture(args[0] + "/portrete-" + str(row) + ".png")
		for actor in actors: actor.free()
		actors.clear()
	root.size = Vector2i(1280, 660)
	cam.size = 2.04
	cam.position.y = .995
	for col in 4:
		var actor = People.create_actor("Dobra" if col == 3 else "Ruxandra",{})
		stage.add_child(actor)
		actor.set_process(false)
		actor.get_node("TailoredClothes").set_process(false)
		actor.work_clock = 2.2 if col == 2 else .4
		actor._process(0)
		actor.rotation.y = [-.21,-.21,-.58,.22][col]
		actor.position.x = (col - 1.5) * .93
		if col in [1,2]: Layers.folk(actor,"ruxandra","glass")
	await _capture(args[0] + "/tinuta.png")
	stage.free()
	var region := Region.new()
	root.add_child(region)
	var journey := Game.Journey.new()
	journey.data.bells.merge({"active":true,"region":"glass","floor":"ridge"},true)
	var states: Array = [{}, {"glass.shelter":0,"glass.ruxandra":1,"glass.ascent":0}]
	var sites := ["bolnita", "semnal"]
	for i in 2:
		journey.data.bells.events=states[i]
		if i==0: region.build(journey.data)
		else: region.restore(journey.data)
		var guide = region.people["Ruxandra"]
		guide.set_process(false)
		guide.work_clock = .4 if i==0 else 2.2
		guide._process(0)
		var lens := Camera3D.new()
		region.add_child(lens)
		lens.current=true
		lens.environment = region.environment
		var forward: Vector3 = guide.global_basis.z.normalized()
		var right: Vector3 = guide.global_basis.x.normalized()
		var offset := forward*3.1 + right*(-1.35 if i==1 else .45)
		if i==0:
			for flip in [1.0, -1.0]:
				for angle in [.55, .81, 1.06, 1.32, .30, 0.0, 1.57]:
					var trial := (forward.rotated(Vector3.UP,flip*angle))*2.7
					if region.can_stand(guide.global_position + trial) and region._site_visible(
							guide.global_position + trial, guide.global_position):
						offset = trial
						break
				if offset.length() < 3: break
		lens.global_position = guide.global_position + Vector3.UP*1.55 + offset
		lens.look_at(guide.global_position + Vector3.UP*1.02)
		lens.fov=49
		await _capture(args[0] + "/" + sites[i] + ".png")
		lens.free()
	quit()

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(path)
	if err != OK: push_error("Cadru nesalvat: " + path)
