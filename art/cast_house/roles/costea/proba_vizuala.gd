extends SceneTree
## Rulează din copia de joc asamblată.
## Argumente: dosar de ieșire, bază|montaj|scenă.

const Layers := preload("res://atelier/cast_house/layers.gd")
const Folk := preload("res://folk.gd")
const Tailor := preload("res://tailor.gd")
const Court := preload("res://regions/court/people.gd")
const Copper := preload("res://regions/copper/people.gd")
const Glass := preload("res://regions/glass/people.gd")
const Beyond := preload("res://regions/beyond/people.gd")
const Fixtures := preload("res://proba_joc.gd")
const Region := preload("res://regions/region_space.gd")

func _initialize() -> void:
	call_deferred("_run")

func _actor(form: String) -> Node3D:
	match form:
		"court": return Court.create_actor("Costea", {"decisions": {"15": 0}})
		"munca": return Court.create_actor("Costea", {"decisions": {"15": 1}})
		"copper": return Copper.create_actor("Costea", {})
		"glass": return Glass.create_actor("Costea", {})
		"beyond": return Beyond.create_actor("Costea", {})
		"radu":
			var actor := Folk.new()
			actor.build("manor")
			Tailor.fit(actor)
			return actor
		_:
			var actor := Folk.new()
			actor.build("costea")
			Tailor.fit(actor)
			return actor

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0]
	var mounted := args[1] == "montaj"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1350, 620)
	if args[1] == "scenă":
		root.size = Vector2i(1050, 480)
		await _în_scenă(output, args.slice(2))
		return
	var studio := Node3D.new()
	root.add_child(studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("efe7db")
	world.environment = environment
	studio.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, -26, 0)
	studio.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(cam)
	cam.current = true
	for form in ["vale", "court", "munca", "copper", "glass", "beyond", "radu"]:
		var actors: Array[Node3D] = []
		for i in 3:
			var actor := _actor(form)
			studio.add_child(actor)
			if not mounted or form == "radu":
				Layers.folk(actor, "", "")
			else:
				Layers.folk(actor, "costea", "court" if form == "munca" else form)
			actor.set_process(false)
			actor.position.x = (i - 1) * .615
			actor.rotation.y = [0.0, -.54, 1.35][i]
			actor.clock = 1.52
			actor._process(0.0)
			actors.append(actor)
		cam.position = Vector3(0, 1.54, 4)
		cam.size = .87
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(output.path_join(form + ".png")) != OK:
			quit(1)
			return
		for actor in actors:
			actor.free()
	quit()

func _în_scenă(output: String, alese: PackedStringArray) -> void:
	var date := Fixtures.ipostaze()
	for context in date:
		if not alese.is_empty() and context not in alese: continue
		var scenă := Region.new()
		root.add_child(scenă)
		scenă.build(date[context])
		for child in scenă.get_children():
			if child is DirectionalLight3D: child.shadow_enabled = false
		var actor = scenă.people.get("Costea")
		if not actor:
			push_error("Costea lipsește: "+context)
			quit(1)
			return
		var cam := Camera3D.new()
		cam.environment = scenă.environment
		scenă.add_child(cam)
		cam.current = true
		for i in 45:
			actor._process(1.0/60)
		actor.set_process(false)
		for cadru in ["joc", "portret"]:
			var țintă := Vector3(0,1.51 if cadru=="portret" else 1.06,0)
			var distanță := Vector3(.26,.06,1.29) if cadru=="portret" else Vector3(.86,1.05,3.8)
			cam.fov = 40
			if context == "custodie" and cadru=="portret":
				distanță = Vector3(-.12,.025,.59)
				cam.fov = 68
			cam.position = actor.to_global(țintă+distanță)
			cam.look_at(actor.to_global(țintă))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var cale := output.path_join(context+"-"+cadru+".png")
			if root.get_texture().get_image().save_png(cale) != OK:
				quit(1)
				return
		scenă.free()
	quit()
