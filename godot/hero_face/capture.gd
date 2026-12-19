extends SceneTree

const Valley = preload("res://valley.gd")
const Journey = preload("res://journey.gd")
const Outfit = preload("res://outfit.gd")
const Face = preload("res://expression.gd")
const Duel = preload("res://duel.tscn")
var out: String
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(481)
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == 'headless':
		push_error('Expected a rendered session and an output path after --')
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error('Cannot create capture directory '+out)
		quit(2)
		return
	root.size = Vector2i(1280,720)
	var valley := Valley.new()
	root.add_child(valley)
	var journey := Journey.new()
	journey.data.x = -1.0
	journey.data.z = 3.0
	valley.build(journey)
	valley.set_process(false)
	valley.set_physics_process(false)
	var hero := valley.hero.body
	var motion := Face.attach(hero)
	motion.set_process(false)
	var sun := valley.ground.find_children("*","DirectionalLight3D",true,false)[0] as DirectionalLight3D
	var sun_rotation := sun.rotation_degrees
	var sun_color := sun.light_color
	var camera_axis := Vector3(-.54,0,-.84).normalized()
	valley.hero.rotation.y = atan2(-camera_axis.z,camera_axis.x)
	for light in ["day","dusk"]:
		sun.rotation_degrees.x = -63.0 if light == "day" else sun_rotation.x
		sun.light_color = Color("fff3dd") if light == "day" else sun_color
		for view in ["front","side","rear"]:
			valley.yaw = atan2(camera_axis.x,camera_axis.z) + {"front":0.0,"side":PI/2.0,"rear":PI}[view]
			valley._update_camera(1)
			await _capture("valley_"+light+"_"+view,valley.lens,hero)
		valley.set_portrait(true)
		await _capture("portrait_"+light,valley.lens,hero)
		if light == "day":
			var focus := hero.head.global_position+Vector3.UP*.07
			var axis := valley.hero.global_basis.x
			valley.lens.position = focus+axis*.91+Vector3.UP*.055
			valley.lens.look_at(focus)
			await _capture("detail_day",valley.lens,hero)
		valley.set_portrait(false)
		valley.hero.position = valley.ground.surface(Vector3(-1,0,3))
		valley.hero.rotation.y = atan2(-camera_axis.z,camera_axis.x)
	valley.set_portrait(true)
	sun.rotation_degrees.x = -63.0
	sun.light_color = Color('fff3dd')
	var day := [
		['oval',{'cap_visible':false}],
		['lat',{'face_shape':'lat','hair_shape':'prins','beard_shape':'deasa','cap_visible':false}],
		['ascutit',{'face_shape':'ascutit','hair_shape':'scurt','beard_shape':'rasa','cap_visible':false}],
		['cioc',{'face_shape':'ascutit','hair_shape':'prins','beard_shape':'cioc','cap_visible':true}],
	]
	for pair in day:
		Face.customize(hero,pair[1])
		for view in ['front','quarter','profile']:
			_head_angle(valley.lens,hero,{'front':0.0,'quarter':-.62,'profile':-PI/2}[view])
			await _capture('%s_%s' % [pair[0],view],valley.lens,hero)
	Face.customize(hero,day[1][1])
	_head_angle(valley.lens,hero,-.26)
	motion.until = 9.0
	motion.set_gaze(-1.0)
	motion._process(.15)
	await _capture('eyes_left',valley.lens,hero)
	motion.set_gaze(1.0)
	motion._process(.20)
	await _capture('eyes_right',valley.lens,hero)
	motion.until = 0.0
	for f in 11:
		motion._process(1.0/60)
		await _capture('blink_%02d' % f,valley.lens,hero)
	motion.set_gaze(0.0)
	var articulation := [Vector3(.80,0,0),Vector3(.46,.79,0),Vector3(.16,.18,.90),Vector3.ZERO]
	for i in articulation.size():
		var shape: Vector3 = articulation[i]
		motion.set_speech(shape.x,shape.y,shape.z)
		for step in 4:
			motion._process(1.0/24)
			await _capture('viseme_%d_%d' % [i,step],valley.lens,hero)
	valley.set_portrait(false)
	valley.hero.position = valley.ground.surface(Vector3(-1,0,3))
	valley.hero.rotation.y = atan2(-camera_axis.z,camera_axis.x)
	for i in 30:
		var stride := camera_axis*.040
		valley.hero.position = valley.ground.surface(valley.hero.position+stride)
		valley.hero.walk(stride,1.0/60)
		motion._process(1.0/60)
	valley._update_camera(1)
	await _capture('valley_walk',valley.lens,hero)
	root.remove_child(valley)
	valley.free()
	var duel := Duel.instantiate()
	duel.campaign = {"style":0,"boss":0}
	root.add_child(duel)
	duel.set_physics_process(false)
	duel._camera(1.0)
	await _capture("duel_ready",duel.camera,duel.hero)
	# Campaign dresses the just-instantiated duel through this same entry point.
	Outfit.dress(duel.hero,Journey.new().data)
	if not duel.hero.has_node("TailoredBody") or not duel.hero.head.has_node("Expression"):
		push_error("Campaign hero skin or expression did not attach")
		failed = true
	await _capture("duel_campaign_ready",duel.camera,duel.hero)
	duel.hero.begin('guard')
	duel.hero.clock = .25
	duel.hero.pose(0.0)
	await _capture('duel_guard',duel.camera,duel.hero)
	duel.hero.begin('ready')
	duel.hero.strike(duel.hero.HIGH)
	duel.hero.clock = duel.hero.timing().x+.048
	duel.hero.pose(0.0)
	await _capture('duel_cut',duel.camera,duel.hero)
	duel.free()
	quit(1 if failed else 0)

func _head_angle(camera: Camera3D, hero: Node3D, yaw: float) -> void:
	var joint: Node3D = hero.get('head')
	var focus := joint.global_position+Vector3.UP*.042
	var axis := hero.global_basis.x.rotated(Vector3.UP,yaw)
	camera.global_position = focus+axis*.92+Vector3.UP*.066
	camera.look_at(focus)

func _capture(label: String, camera: Camera3D, hero: Node3D) -> void:
	for frame in 3:
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var result := pic.save_png(out.path_join(label+".png"))
	if result != OK:
		push_error("Capture failed: "+label)
		failed = true
	var foot := camera.unproject_position(hero.global_position)
	var face := camera.unproject_position(hero.get("head").global_position)
	var joint := camera.unproject_position(hero.get("head").global_position+Vector3.UP*.32)
	print("%s %sx%s camera %.3fm fov %.1f root %s head %s head+32cm %s" % [
		label,pic.get_width(),pic.get_height(),camera.global_position.distance_to(hero.global_position),
		camera.fov,foot,face,joint])
