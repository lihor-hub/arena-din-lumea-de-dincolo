extends SceneTree
const Title = preload("res://title.ttf")
const Index = preload("res://atelier/cast_house/index.gd")

func _initialize() -> void:
	call_deferred("_run")

func _bounds(node: Node3D) -> AABB:
	var bounds := AABB()
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh: continue
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := part.global_transform * faces[i]
			var b := part.global_transform * faces[i + 1]
			var c := part.global_transform * faces[i + 2]
			if not a.is_finite() or not b.is_finite() or not c.is_finite(): continue
			if (b - a).cross(c - a).length_squared() <= 1e-14: continue
			var triangle := AABB(a, Vector3.ZERO).expand(b).expand(c)
			bounds = bounds.merge(triangle) if bounds.has_surface() else triangle
	return bounds

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var assets := {}
	for id in Index.ROLES:
		var story: Dictionary = Index.ROLES[id].story
		if ThemeDB.fallback_font.get_string_size(story.get("title", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > 911:
			push_error("Titlul depășește lățimea portretului: " + id)
			quit(1)
			return
		for observation in story.get("after", []):
			if Title.get_multiline_string_size(observation, HORIZONTAL_ALIGNMENT_LEFT, 911, 22).y > 114:
				push_error("Observația depășește spațiul portretului: " + id)
				quit(1)
				return
		for pieces in Index.ROLES[id].visual.values():
			for model: PackedScene in pieces.values(): assets[model.resource_path] = model
	var panels := Node3D.new()
	root.add_child(panels)
	var models := []
	for model: PackedScene in assets.values():
		var node := model.instantiate() as Node3D
		panels.add_child(node)
		var bounds := _bounds(node)
		if not bounds.has_surface() or bounds.size.length() > 5.0 or bounds.get_center().length() > 3.0:
			push_error("Geometrie invizibilă sau în afara scării locale: " + model.resource_path)
			quit(1)
			return
		models.append([node, bounds])
	print("Validat în Godot: %d modele, %d identități." % [models.size(), Index.ROLES.size()])
	if args.is_empty():
		quit()
		return
	var columns := mini(4, models.size())
	var rows := ceili(float(models.size()) / columns)
	root.size = Vector2i(250 * columns, 250 * rows)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * 2.4
	root.add_child(camera)
	camera.position.z = 8
	camera.current = true
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("292b30")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e6e8ed")
	environment.ambient_light_energy = .66
	world.environment = environment
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	root.add_child(sun)
	for i in models.size():
		var node: Node3D = models[i][0]
		var bounds: AABB = models[i][1]
		var pivot := Node3D.new()
		panels.add_child(pivot)
		node.reparent(pivot, false)
		node.position -= bounds.get_center()
		pivot.scale *= 1.63 / bounds.size.length()
		pivot.rotation_degrees = Vector3(-17, 26, 0)
		pivot.position = Vector3((i % columns - (columns - 1) * .5) * 2.4,
			((rows - 1) * .5 - floori(float(i) / columns)) * 2.4, 0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(args[0])
	if result != OK: push_error("PNG nesalvat: " + error_string(result))
	else: print("Salvat " + args[0])
	quit(0 if result == OK else 1)
