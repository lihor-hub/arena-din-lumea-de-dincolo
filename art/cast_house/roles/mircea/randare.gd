extends SceneTree
## Probă fotografică în copia asamblată. Argument: dosarul de ieșire existent.
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Court = preload("res://regions/court/people.gd")
const RegionSpace = preload("res://regions/region_space.gd")
const Copper = preload("res://regions/copper/people.gd")
const NAME := "Voievodul Mircea"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var output := OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 960)
	var slate := ColorRect.new()
	slate.color = Color("202329")
	slate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(slate)
	for row in 2:
		var region := "vale" if row == 0 else "court"
		for col in 4:
			_panel(Rect2(col * 320 + 4, row * 480 + 4, 312, 472),
				region, NAME, col != 0, [0.0, 0.0, .54, 1.48][col] as float, false,
				("Cetate" if row == 0 else "Târg") + " · " +
				["înainte", "propus · față", "trei sferturi", "profil"][col])
	await _capture(output.path_join("montaj.png"))
	_clear_panels(slate)
	var cast := ["Boierul Radu", NAME, "Banul Stroe", "Jupâneasa Stanca", "Pavel, omul vămii"]
	for col in cast.size():
		var region := "vale" if col == 0 else ("copper" if col == 4 else "court")
		_panel(Rect2(col * 256 + 4, 12, 248, 458), region, cast[col],
			col == 1, -.21, true, cast[col])
	for side in 2:
		_scene_panel(Rect2(side * 640 + 4, 486, 632, 464), side == 1,
			"Târg · pridvor · " + ("propunere" if side == 1 else "înainte"))
	await _capture(output.path_join("rang_si_pridvor.png"))
	_clear_panels(slate)
	var stations := [
		[{"court.belfry":2}, "Scara clopotniței"],
		[{"court.verdict":2,"court.rebuttal":2,"court.testimony":1,"court.pen":0}, "Ferestruica lui Costea"]
	]
	for row in stations.size():
		var pair: Array = stations[row]
		for side in 2:
			_scene_panel(Rect2(side*640+4,row*480+4,632,472),side==1,
				pair[1] + " · " + ("propunere" if side==1 else "înainte"),pair[0])
	await _capture(output.path_join("clopotnita_si_celula.png"))
	quit()

func _clear_panels(slate: Node) -> void:
	for node in root.get_children():
		if node != slate: node.free()

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("Proba nu a putut fi scrisă.")
		quit(1)

func _viewport(bounds: Rect2, label: String) -> SubViewport:
	var holder := SubViewportContainer.new()
	holder.position = bounds.position
	holder.size = bounds.size
	root.add_child(holder)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(bounds.size)
	viewport.own_world_3d = true
	holder.add_child(viewport)
	var caption := Label.new()
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Color("eee3cf"))
	caption.position = Vector2(11, 6)
	caption.text = label
	holder.add_child(caption)
	return viewport

func _panel(rect: Rect2, region: String, speaker: String, overlay: bool,
		yaw: float, full: bool, label: String) -> void:
	var viewport := _viewport(rect,label)
	var actor: Node3D
	if region == "court":
		actor = Court.create_actor(speaker, {})
	elif region == "copper":
		actor = Copper.create_actor(speaker, {"bells":{"events":{}}})
	else:
		actor = Folk.new()
	viewport.add_child(actor)
	if region == "vale":
		actor.build("fort" if speaker == NAME else "manor")
		Tailor.fit(actor)
	if overlay: Layers.folk(actor, "mircea", region)
	actor.call("_process", .22)
	actor.set_process(false)
	actor.head.rotation.y = 0
	actor.rotation.y = yaw
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("4c4a4b")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = .66
	environment.ambient_light_color = Color("e4e6f4")
	world.environment = environment
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-28,0)
	sun.light_energy = 1.04
	viewport.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 2.45 if full else 1.10
	viewport.add_child(cam)
	cam.position = Vector3(0,1.08 if full else 1.66,4)
	cam.current = true

func _scene_panel(rect: Rect2, overlay: bool, label: String, events: Dictionary = {}) -> void:
	var viewport := _viewport(rect,label)
	var room := RegionSpace.new()
	viewport.add_child(room)
	room.build({"bells":{"active":true,"region":"court","floor":"market","events":events}})
	var env := WorldEnvironment.new()
	env.environment = room.environment
	viewport.add_child(env)
	var actor: Node3D = room.people[NAME]
	if not overlay: Layers.folk(actor,"","court")
	actor.set_process(false)
	actor.call("_process", .22)
	var cam := Camera3D.new()
	viewport.add_child(cam)
	if events.has("court.verdict"):
		cam.fov = 74
		cam.position = actor.position + Vector3(.38, 1.47, 1.78)
	else:
		cam.position = actor.position + Vector3(-1.85, 1.68, 3.17)
	cam.look_at(actor.position + Vector3(-.25 if events.has("court.verdict") else .3, 1.06, 0))
	cam.current = true
