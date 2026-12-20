extends SceneTree
## Probă regizată în podeaua reală a Târgului, fără modificarea gameplayului.

const Region = preload("res://regions/region_space.gd")
const NAME := "Banul Stroe"

func _initialize() -> void:
	call_deferred("_run")

func capture(view: SubViewport, output: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	if view.get_texture().get_image().save_png(output) != OK:
		push_error("Nu s-a salvat captura.")

func _run() -> void:
	var prefix := OS.get_cmdline_user_args()[0]
	var view := SubViewport.new()
	view.size = Vector2i(1050, 620)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var region := Region.new()
	view.add_child(region)
	var data := {"bells":{"region":"court","floor":"market","active":true,"events":{"valley.slate":0}}}
	region.build(data)
	for actor in region.people.values():
		actor.set_process(false)
	var cam := Camera3D.new()
	cam.environment = region.environment
	view.add_child(cam)
	cam.fov = 52
	cam.current = true
	for station in ["scara","martori","dupa_verdict"]:
		if station == "martori":
			data.bells.events["court.pen"] = 0
		if station == "dupa_verdict":
			data.bells.events["court.verdict"] = 2
		region.restore(data)
		var actor = region.people[NAME]
		actor.set_process(false)
		actor.rotation.y = .22
		var point: Vector3 = actor.position
		actor.clock = .36
		actor._process(0.)
		var distance := Vector3(-1.25,2.4,4.2)
		if station == "martori":
			distance = Vector3(-.72,1.57,1.72)
		cam.position = point+distance
		if station == "martori": cam.fov = 69
		cam.look_at(point+Vector3.UP*.95)
		await capture(view,prefix + "_" + station + "_joc.png")
		actor.listen_to(point+Vector3(-.25,1.65,1.6))
		actor.speak(true)
		actor.speech_open = .85
		for i in 22: actor._process(1.0/60)
		actor.head.get_node("AtelierExpressions")._process(0.)
		cam.position = point+Vector3(-.38,1.60,1.72)
		cam.fov = 52
		cam.look_at(point+Vector3.UP*1.52)
		await capture(view,prefix + "_" + station + "_portret.png")
		actor.speak(false)
		actor.end_listening()
	quit()
