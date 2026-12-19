extends SceneTree

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Arsenal = preload('res://arsenal.gd')
const DT := 1.0/120.0

func _initialize() -> void:
	call_deferred('run')

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() == 'headless':
		push_error('Use a visible viewport and pass -- /absolute/output-directory')
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	var duel := Duel.new()
	duel.campaign = {'style':1}
	root.add_child(duel)
	duel.set_physics_process(false)
	duel.get_node('Arena').hide()
	duel.camera.position = Vector3(1.02,1.56,4.35)
	duel.camera.look_at(Vector3(-.25,1.12,0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color('222733')
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color('a3b8df')
	env.environment.ambient_light_energy = .66
	duel.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38,-33,0)
	key.light_color = Color('ffdfb6')
	key.shadow_enabled = true
	duel.add_child(key)
	preload('res://form.gd').box(duel,Vector3(0,-.045,0),Vector3(16,.09,9),'4f555b')
	for i in range(-14,15):
		preload('res://form.gd').box(duel,Vector3(i*.25,.001,0),Vector3(.007,.002,2.1),'6a7074')
	for action: Array in [
		['tăietură', Fighter.COMMITTED, 4, 0.0, [.0,.25,.45,.53,.58,.64,.76,1.0]],
		['pas', Fighter.STEP, 0, -1.0, [0.0,.07,.13,.20,.25,.36,.43]],
		['gardă', 0, 0, 0.0, [.0,.06,.12,.43,.48,.56]],
		['arc', Fighter.SHOT, 0, 0.0, [.0,.10,.25,.42,.45,.51,.65]],
	]:
		Arsenal.dress(duel.hero, action[2])
		duel.hero.reset(-.50)
		duel.foe.reset(2.40)
		duel.foe.hide()
		var tick := 0
		duel.hero.update(DT,action[3],action[1],action[0]=='gardă')
		duel.hero.pose(DT)
		for sample: float in action[4]:
			while tick < roundi(sample/DT):
				tick += 1
				if action[0]=='gardă' and tick==52:
					duel.hero.block_kick = 1.0
				duel.hero.update(DT,0.0,0,action[0]=='gardă')
				duel.hero.pose(DT)
			await process_frame
			await RenderingServer.frame_post_draw
			var png := '%s/%s-%03d.png' % [args[0],action[0],roundi(sample*100)]
			var image := root.get_texture().get_image()
			if image.is_empty() or image.save_png(png) != OK:
				push_error('Cannot write %s' % png)
				quit(1)
				return
			print('%s clock=%.4f boot=%s,%s edge=%s' % [png,duel.hero.clock,duel.hero.legs[2].global_position,duel.hero.legs[5].global_position,duel.hero.edge])
	duel.free()
	quit()
