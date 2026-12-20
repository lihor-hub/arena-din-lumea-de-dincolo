extends SceneTree
## Studio neutru pentru Toma: înainte și după, siluetă, vecinii de meserie și detalii.
## godot --rendering-method gl_compatibility --path <proiect asamblat> --script res://studio.gd -- <dosar>

const BeyondPeople = preload("res://regions/beyond/people.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
var out := ""


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")


func _shot(name: String) -> void:
	for frame in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))
	print("Salvat ", name)


var kept := {}


func _silhouette(people: Array, on: bool) -> void:
	# Păstrează materialele canonice și le pune la loc după cadrul monocrom.
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = Color("1c1c1e")
	for p in people:
		for mi: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
			if on:
				kept[mi] = mi.material_override
				mi.material_override = flat
			else:
				mi.material_override = kept.get(mi)


func _run() -> void:
	root.size = Vector2i(1600, 800)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8a8d90")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("cdcac4")
	env.environment.ambient_light_energy = .6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .5, 0)
	sun.light_energy = 1.1
	root.add_child(sun)
	# Toma înainte, Toma după, apoi Iovan (cu pachetul lui, dacă e asamblat) și Lazăr.
	var people := []
	var x := -1.4
	for spec in [["Toma", false], ["Toma", true], ["Iovan", true], ["Lazăr", true]]:
		var a = BeyondPeople.create_actor(spec[0], {})
		root.add_child(a)
		a.position = Vector3(x, 0, 0)
		var key: String = {"Toma": "toma", "Iovan": "iovan", "Lazăr": "lazar"}[spec[0]]
		if spec[1]:
			Layers.folk(a, key, "beyond")
		a.set_process(false)
		people.append(a)
		x += .95
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.3
	var centre := Vector3(0.0, 1.05, 0)
	# Camera rămâne în față; fiecare actor se întoarce pe loc, ca să nu se acopere.
	camera.position = centre + Vector3(0, 0, 8)
	camera.look_at(centre)
	for view in [["fata.png", 0.0], ["trei-sferturi.png", .62], ["profil.png", PI / 2], ["spate.png", PI]]:
		for p in people:
			p.rotation.y = view[1]
		await _shot(view[0])
	for p in people:
		p.rotation.y = 0.0
	_silhouette(people, true)
	await _shot("silueta.png")
	_silhouette(people, false)
	# Detalii pe Toma după montaj: cap, piept și încheietură.
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 24
	var toma: Node3D = people[1]
	var details := [
		["cap-fata.png", toma.head.global_position + Vector3(0, .12, 0), Vector3(0, .02, 1.1)],
		["cap-trei-sferturi.png", toma.head.global_position + Vector3(0, .12, 0), Vector3(.75, .05, .8)],
		["cap-spate.png", toma.head.global_position + Vector3(0, .14, 0), Vector3(-.6, .25, -.9)],
		["piept.png", toma.torso.global_position + Vector3(0, .3, .1), Vector3(.15, .05, 1.3)],
		["cirpa.png", toma.torso.global_position + Vector3(.15, -.05, 0), Vector3(1.1, .1, .7)],
		["incheietura.png", toma.wrists[1].global_position + Vector3(0, .06, 0), Vector3(.55, .1, .75)],
	]
	for d in details:
		camera.position = d[1] + d[2]
		camera.look_at(d[1])
		await _shot(d[0])
	quit()
