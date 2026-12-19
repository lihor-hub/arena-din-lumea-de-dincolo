extends SceneTree
## After a private import, run -s tests/motion_test.gd --headless for assertions.
## For images, run with a renderer and pass -- /absolute/output-directory.

const Traveler = preload('res://traveler.gd')
const Fighter = preload('res://fighter.gd')
const Journey = preload('res://journey.gd')
const Outfit = preload('res://outfit.gd')

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var hero := Traveler.new()
	root.add_child(hero)
	var data := Journey.new().data
	hero.build(data)
	var rig := hero.body.get_node('TailoredBody')
	rig.set_process(false)
	check_walk_knees(hero)
	check_cadence(hero)
	check_transitions(hero,rig)
	check_draw(hero,rig,data)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and failures == 0:
		await capture(hero,rig,data,args[0],args.has('--clip'))
	print('Hero motion: %d failures' % failures)
	quit(failures)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func floor_height(at: Vector3) -> float:
	return at.x*.075-at.z*.12+.038*sin(at.x*2.7)*cos(at.z*2.0)

func travel(hero: Traveler, direction: Vector3, dt: float) -> bool:
	var destination := hero.global_position+direction*dt
	destination.y = floor_height(destination)
	var step := destination-hero.global_position
	hero.global_position = destination
	return hero.walk(step,dt)

func reset(hero: Traveler, rig: Node) -> void:
	hero.global_position = Vector3.ZERO
	hero.terrain_height = floor_height
	hero.rotation.y = 0.0
	hero.walk(Vector3.ZERO,0.0)
	rig.sync(0.0)

func check_walk_knees(hero: Traveler) -> void:
	for rate: int in [30,60,120]:
		hero.position = Vector3(0,0,10)
		hero.rotation.y = PI*.5
		hero.terrain_height = Callable()
		hero.walk(Vector3.ZERO,0)
		var step := Vector3.FORWARD*(3.85/rate)
		var clearance := INF
		for tick in rate*3:
			hero.position += step
			hero.walk(step,1.0/rate)
			for leg in 2:
				var upper := hero.body.legs[leg*3]
				clearance = minf(clearance,upper.to_global(Vector3.DOWN*.5).y)
		print("%d Hz walk: %.1f cm minimum knee height"%[rate,100.0*clearance])
		check(clearance>.23,"Knees clear the ground at ordinary walking speed")

func check_cadence(hero: Traveler) -> void:
	var rates := [30,60,120]
	var speeds := [1.65,2.55,3.85,4.50,6.55]
	var expected := [120.0,148.0,172.0,184.0,209.0]
	for rate: int in rates:
		var dt := 1.0/rate
		for i in speeds.size():
			hero.position = Vector3.ZERO
			hero.rotation.y = 0.0
			hero.terrain_height = Callable()
			hero.walk(Vector3.ZERO,0)
			var step := Vector3.RIGHT*float(speeds[i])*dt
			var landings: Array[float] = []
			for tick in 9*rate:
				hero.position += step
				if hero.walk(step,dt) and tick >= 2*rate:
					landings.append(tick*dt)
			var cadence: float = 60.0*(landings.size()-1)/(landings.back()-landings.front()) if landings.size()>1 else 0.0
			check(absf(cadence-float(expected[i]))<2.0,'%d Hz %.2f m/s: %.2f steps/min' % [rate,speeds[i],cadence])

func check_transitions(hero: Traveler, rig: Node) -> void:
	for rate in [30,60,120]:
		reset(hero,rig)
		rig.mantle.gust_time = 0.0
		var dt: float = 1.0/rate
		var feet := hero.feet.duplicate()
		var phases := [0.0,0.0]
		var lowest := INF
		var drift := 0.0
		var limb_error := 0.0
		var hits := 0
		var fast_hem := 0.0
		var turn_hem := 0.0
		var last_hem := Vector3.ZERO
		for i in 6*rate:
			var time: float = i*dt
			var speed := lerpf(1.65,6.55,smoothstep(1.15,2.4,time))
			speed *= smoothstep(0,.35,time)*(1.0-smoothstep(3.9,4.2,time))
			var heading := smoothstep(2.5,3.55,time)*PI*.5
			if travel(hero,Vector3.RIGHT.rotated(Vector3.UP,heading)*speed,dt):
				hits += 1
			rig.sync(dt)
			var hem: Vector3 = rig.mantle.hem
			if time>2.35 and time<2.5: fast_hem = maxf(fast_hem,hem.x)
			if time>2.5 and time<3.8: turn_hem = maxf(turn_hem,absf(hem.z))
			last_hem = hem
			for leg in 2:
				var phase := hero._stride_phase(leg)
				var support := hero.stance_fraction[leg]
				if hero.stride_cycle>=0 and phase >= phases[leg] and phase>.05 and phase<support-.04:
					drift = maxf(drift,hero.feet[leg].distance_to(feet[leg]))
				phases[leg] = phase
				var j := leg*3
				var boot := hero.body.legs[j+2]
				for x in [hero.HEEL_EDGE,0.0,hero.TOE_EDGE]:
					for z in [-hero.SOLE_HALF_WIDTH,0.0,hero.SOLE_HALF_WIDTH]:
						var sample := boot.to_global(Vector3(x,-hero.SOLE_HEIGHT,z))
						lowest = minf(lowest,sample.y-floor_height(sample))
				limb_error = max(limb_error,absf(hero.body.legs[j].scale.y-hero.UPPER_LEG),
					absf(hero.body.legs[j+1].scale.y-hero.LOWER_LEG))
			feet.assign(hero.feet)
		print('%d Hz curved ground: %d contacts, %.1f mm drift, %.1f mm clearance, %.1f mm leg error, hem %.3f/%.3f→%.3f m'
			% [rate,hits,drift,lowest*1000,limb_error*1000,fast_hem,turn_hem,last_hem.x])
		check(hits>=8 and hits<=13 and drift<.002,'%d Hz cadence and stance anchors' % rate)
		check(lowest>-.012 and limb_error<.010,'%d Hz outsole clearance and leg lengths' % rate)
		check(fast_hem>.23 and turn_hem>.04 and last_hem.x<.04,'%d Hz mantle trails, turns and settles' % rate)
		check(hero.body.scarf.get_parent()==hero.body.chest and hero.body.scarf.transform==Transform3D.IDENTITY,
			'Shoulder seam remains attached to the chest')

func check_draw(hero: Traveler, rig: Node, data: Dictionary) -> void:
	var fighter := hero.body
	for style in 3:
		reset(hero,rig)
		data.style = style
		data.arm = style+1
		Outfit.dress(fighter,data)
		var rest := fighter.sword.transform
		begin_draw(hero,rig)
		var mesh := fighter.sword.get_node('Sword') as Node3D
		var sword_pose := fighter.sword.global_transform
		var edge := fighter.point.global_position
		var contact := fighter.root_edge.global_position
		rig.sync(.045)
		check(not rig.weapon.poses.is_empty() and not mesh.transform.is_equal_approx(rig.weapon.original),
			'Draw moves the rendered weapon for class %d' % style)
		check(sword_pose.is_equal_approx(fighter.sword.global_transform)
			and edge.is_equal_approx(fighter.point.global_position)
			and contact.is_equal_approx(fighter.root_edge.global_position),
			'The sweep markers are independent of the cosmetic draw')
		fighter.update(1.0/60,0.0,Fighter.HIGH,false)
		rig.sync(1.0/60)
		check(fighter.state == 'swing','Attack starts during the draw')
		check(rig.weapon.poses.is_empty() and mesh.transform.is_equal_approx(rig.weapon.original),
			'An immediate attack restores the visible weapon to its sweep')
		end_draw(hero,rig,rest)
		check(not rig.weapon.poses.is_empty(),'Carry resumes with a hand settle')
		rig.sync(.4)
		check(rig.weapon.poses.is_empty() and mesh.transform.is_equal_approx(rig.weapon.original),
			'Settled carry restores the model transform')

func begin_draw(hero: Traveler, rig: Node) -> void:
	var fighter := hero.body
	for child in fighter.sword.get_children():
		if child is MeshInstance3D or child.name == 'Carried':
			child.visible = child.name == 'Sword'
	fighter.sword.reparent(fighter,false)
	fighter.sword.transform = Transform3D.IDENTITY
	fighter.reset(0.0)
	fighter.attacks_enabled = true
	rig.sync(1.0/60)

func end_draw(hero: Traveler, rig: Node, rest: Transform3D) -> void:
	var fighter := hero.body
	fighter.sword.get_node('Sword').hide()
	fighter.sword.reparent(fighter.chest,false)
	fighter.sword.transform = rest
	fighter.state = 'ready'
	fighter.attacks_enabled = false
	hero.walk(Vector3.ZERO,0.0)
	rig.sync(1.0/60)

func capture(hero: Traveler, rig: Node, data: Dictionary, directory: String, clip: bool) -> void:
	check(DirAccess.make_dir_recursive_absolute(directory)==OK,'Create capture directory')
	root.size = Vector2i(1056,768)
	var stage := Node3D.new()
	root.add_child(stage)
	var ground := MeshInstance3D.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-24,80):
		for z in range(-64,24):
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),
					Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var v := Vector3((x+corner.x)*.5,0,(z+corner.y)*.5)
				v.y = floor_height(v)
				surface.add_vertex(v)
	surface.generate_normals()
	ground.mesh = surface.commit()
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color('686f6b')
	earth.roughness = 1.0
	ground.material_override = earth
	stage.add_child(ground)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color('354650')
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color('f0ecdf')
	sky.environment.ambient_light_energy = .66
	stage.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46,-118,0)
	sun.shadow_enabled = true
	sun.light_energy = 1.16
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 38.0
	stage.add_child(camera)
	camera.make_current()
	var clip_dir := directory.path_join('clip')
	if clip: check(DirAccess.make_dir_recursive_absolute(clip_dir)==OK,'Create sequence directory')
	for style in 3:
		data.style = style
		data.arm = 0 if style == 0 else style+1
		data.coat = style
		data.armor = 1
		Outfit.dress(hero.body,data)
		reset(hero,rig)
		const DT := 1.0/60
		for i in 4*60:
			var t := i*DT
			var heading := smoothstep(2.1,2.85,t)*PI*.59
			var speed := lerpf(1.65,6.55,smoothstep(.85,1.8,t))*(1.0-smoothstep(2.95,3.38,t))
			travel(hero,Vector3.RIGHT.rotated(Vector3.UP,heading)*speed,DT)
			rig.sync(DT)
			if clip and style == 0 and i%2 == 0:
				await frame(hero,camera,clip_dir.path_join('%03d.png'%int(i/2)),Vector3(-2.2,1.44,3.15))
			var label := {42:'slow',120:'fast',155:'turn',226:'settle'}.get(i,'') as String
			if label.is_empty(): continue
			await frame(hero,camera,directory.path_join('%d-%s.png'%[style,label]),Vector3(-2.8,1.55,2.6))
			if style==0 and i in [42,120,155]:
				await frame(hero,camera,directory.path_join('%d-%s-side.png'%[style,label]),Vector3(.32,1.06,3.8))
		var rest := hero.body.sword.transform
		begin_draw(hero,rig)
		for i in 18:
			rig.sync(DT)
			if i in [2,8,17]:
				await frame(hero,camera,directory.path_join('%d-draw-%02d.png'%[style,i]),Vector3(3.2,1.3,1.8))
		end_draw(hero,rig,rest)
		for i in 22: rig.sync(DT)

func frame(hero: Traveler, camera: Camera3D, path: String, angle: Vector3) -> void:
	camera.global_position = hero.global_position+angle.rotated(Vector3.UP,hero.rotation.y)
	camera.look_at(hero.global_position+Vector3.UP*.94)
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(path)==OK,'Capture '+path)
