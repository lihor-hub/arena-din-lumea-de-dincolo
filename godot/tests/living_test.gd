extends SceneTree

const Valley = preload('res://valley.gd')
const Journey = preload('res://journey.gd')
const Work = preload('res://living/work.gd')
const DT := 1.0/60.0
const CAMERA := Vector3(0,8,2)
const SLOT := 'user://test-living.json'
var story := Journey.new()
var world := Valley.new()
var errors := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if ok: return
	errors += 1
	push_error('FAIL '+label)

func run() -> void:
	seed(4072)
	root.add_child(world)
	world.build(story)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		_phases()
		_placements()
		_motion()
		_gates()
		_save()
	elif args.size()==2 and args[0] in ['--captures','--timing']:
		_day()
		if args[0]=='--captures': await _captures(args[1])
		else: await _timing(args[1])
	else: check(false,'expected --captures DIR or --timing DIR')
	print('LIVING: ',errors,' failure(s)')
	world.free()
	quit(errors)

func _day() -> void:
	story.data.eve = Journey.Midsummer.STEPS.size()
	story.data.q = 4
	story.data.bells = Journey.Bells.fresh()
	world.set_task(story)

func _silence() -> void:
	story.data.q = 0
	for i in Journey.Midsummer.STEPS.size():
		if Journey.Midsummer.STEPS[i].has('omen'): story.data.eve = i+1
	world.set_task(story)

func _phases() -> void:
	var life = world.living
	check(world.summer.phase=='feast' and life.open==[false,false],'feast keeps the yards empty')
	_silence()
	check(world.summer.phase=='silence' and life.open==[false,false],'the silence leaves goods, not busy workers')
	_day()
	check(world.summer.phase=='normal' and life.open==[true,true],'the original day resumes both jobs')
	story.data.q = 19
	world.set_task(story)
	check(world.summer.phase=='ending' and life.open==[true,true],'the original ending keeps daily work')
	story.data.bells.active = true
	story.data.bells.events = {'valley.slate':0,'valley.reunion':0}
	world.set_task(story)
	check(life.open==[false,false],'the missing child and the oath take precedence over work')
	story.data.bells.events.merge({'valley.after':0,'valley.oath':1})
	world.set_task(story)
	check(life.open==[false,true],'the mourning village stays quiet while trade returns')
	story.data.bells.events['valley.oath'] = 2
	world.set_task(story)
	check(life.open==[true,true],'the peace ending restores the village yard')
	_day()

func _placements() -> void:
	var ground = world.ground
	var cast := world.villagers.duplicate()
	for job: Work in world.living.yards:
		var clear := true
		for k in 21:
			var p: Vector3 = job.to_global(Work.MAKER if k==0 else Work.PICKUP.lerp(Work.DELIVERY,float(k-1)/19.0))
			clear = clear and ground.can_stand(p) and not ground._on_road(p,.31) and not ground._near_site(p,1.65)
			clear = clear and world.can_walk(p) and p.distance_to(world.summer.festival.dance_centre)>2.0
			for side in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				if not ground.can_stand(p+side*.24):
					print('solid edge ',p+side*.24)
					clear = false
		for zone in [Work.BENCH,Work.SHELF]:
			for corner in [Vector3(.28,0,.32),Vector3(-.28,0,.32),Vector3(.28,0,-.32),Vector3(-.28,0,-.32)]:
				var p := job.to_global(zone*Vector3(1,0,1)+corner)
				if not ground.can_stand(p) or ground._on_road(p,.25) or ground._near_site(p,1.55):
					print('stand edge ',p,' ',ground.can_stand(p),' ',ground._on_road(p,.25),' ',ground._near_site(p,1.55))
					clear = false
		check(clear,job.name+' keeps route, stands and camera shoulders clear of roads, solids and anchors')
		check(job.people[0].has_node('TailoredClothes') and job.people[1].has_node('TailoredClothes'),job.name+' uses the shared Atelier costume path')
		check(not job.people[0].look.get('kid',false) and not job.people[1].look.get('kid',false),job.name+' leaves the child cast alone')
		check(job.people[0].prop.visible==false and job.people[1].prop.visible==false,'only job props are carried')
	check(world.villagers==cast and not world.villagers.has('LaTarg'),'ambient work cannot receive quest or personal-encounter focus')
	var a: Work = world.living.yards[0]
	var b: Work = world.living.yards[1]
	check(a.load_tray.get_child(0).mesh==b.load_tray.get_child(0).mesh,'stands and trays share mesh resources')

func _motion() -> void:
	for job: Work in world.living.yards:
		job.set_open(true)
		job.time = 3.94
		job._pose(DT,Vector3.ZERO)
		for i in job.people.size():
			for wrist in job.people[i].wrists:
				check(wrist.global_position.distance_to(job.load_tray.global_position)<.27,job.name+' handoff is in both workers’ reach')
				var grip := job.load_tray.to_local(wrist.global_position)
				check(grip.x*(i*2-1)>.14 and grip.y<.0,job.name+' hands meet the side rails below the load')
		var courier := job.people[1]
		var heel := Vector3.ZERO
		var drift := 0.0
		var floor := INF
		var highest := 0.0
		var last_load := Vector3.ZERO
		var jump := 0.0
		for k in 115:
			job.time = minf(6.599,4.7+k*DT)
			job._pose(DT,Vector3.ZERO)
			var p := courier.soles[2].global_position
			if k==0: heel = p
			if k<26: drift = maxf(drift,heel.distance_to(p))
			for sole in courier.soles:
				floor = minf(floor,sole.global_position.y)
				highest = maxf(highest,sole.global_position.y)
			if k>0: jump = maxf(jump,last_load.distance_to(job.load_tray.position))
			last_load = job.load_tray.position
		print('%s: stance drift %.2f mm, sole range %.1f–%.1f mm, max tray travel %.2f cm/tick' % [job.name,drift*1000,floor*1000,highest*1000,jump*100])
		check(drift<.005 and floor>-.008 and highest>.055,job.name+' planted stance and lifted swing foot')
		check(jump<.04 and courier.position.distance_to(Work.DELIVERY)<.015,job.name+' short route and continuous carry')
		job.time = 7.83
		job._pose(DT,Vector3.ZERO)
		check(job.goods.visible and not job.stock.visible and job.load_tray.position.is_equal_approx(Work.SHELF),'sets the goods down before releasing them')
		job.time = 7.86
		job._pose(DT,Vector3.ZERO)
		check(not job.goods.visible and job.stock.visible and job.load_tray.position.distance_to(job.stock.position)<.002,'goods transfer to the shelf without jumping')
		job.time = Work.CYCLE
		job.advance(1.0,CAMERA,CAMERA)
		check(courier.position.is_equal_approx(Work.PICKUP) and job.load_tray.position.is_equal_approx(Work.BENCH) and job.stock.visible,'returns the empty tray, then settles until the next visit')
		job.set_open(true)

func _gates() -> void:
	var life = world.living
	var job: Work = life.yards[0]
	var near := job.to_global(Vector3(0,0,3.8))
	var camera := near + CAMERA
	life.step(.5,near,camera,true)
	check(job.awake and job.time>.4,'walking nearby wakes the yard')
	life.step(.5,near,camera,false)
	check(is_equal_approx(job.time,.9),'pause freezes the staging clock')
	var head := job.people[1].head.rotation
	var close := job.to_global(Work.PICKUP+Vector3.BACK*1.2)
	life.step(.15,close,camera,true)
	check(job.hold and is_equal_approx(job.time,.9) and job.people[1].head.rotation!=head,'a close visitor gets a glance without advancing the task')
	for i in 90: life.step(DT,close,camera,true)
	check(not job.hold and job.time>.9,'work resumes while a visitor watches outside the route')
	job.time = 5.2
	life.step(2.0,job.to_global(Work.PICKUP+Vector3.BACK*.55),camera,true)
	check(is_equal_approx(job.time,6.6),'the courier finishes the open step before waiting')
	life.step(.5,job.position+Vector3.BACK*19,camera,true)
	check(job.awake,'distance hysteresis keeps an awake yard stable')
	life.step(.5,job.position+Vector3.BACK*23,camera,true)
	life.step(.5,job.position+Vector3.BACK*19,camera,true)
	check(not job.awake and is_equal_approx(job.time,.4),'outside activation distance there is no pose clock or offscreen catch-up')
	world.hero.position = near
	world.active = true
	world.set_portrait(true)
	world.hero.position = near
	world._process(.5)
	check(not job.awake,'portrait view does not wake the yards')
	world.set_portrait(false)
	world.conversation.actor = world.villagers.market
	world._process(.5)
	check(not job.awake,'a conversation does not advance the yards')
	world.conversation.actor = null
	world.enter('toader')
	world._process(.5)
	check(not job.awake and not life.is_visible_in_tree(),'the interior cannot wake or show outdoor yards')
	world.leave(story)
	world.hero.position = near
	world._process(.5)
	check(job.awake,'returning outdoors resumes the production update')
	var landing := Journey.Bells.site_address('court.entry')
	story.data.bells.region = landing[0]
	story.data.bells.floor = landing[1]
	world.load_floor(story,'court.entry')
	world.set_task(story,{'at':'court.entry'})
	var prior := job.time
	world._process(.5)
	check(job.time==prior and not life.is_visible_in_tree(),'regional floor leaves the yards asleep and unseen')
	world.unload_floor()
	_day()

func _save() -> void:
	# A pre-festival save lacks eve/vow; none of the work clocks become saved state.
	var legacy := Journey.new()
	legacy.data.erase('eve')
	legacy.data.erase('vow')
	check(legacy.save(Journey.START,SLOT),'write old save shape to isolated slot')
	var fresh := Journey.new()
	check(fresh.resume(SLOT),'old save still resumes')
	var data := fresh.data.duplicate(true)
	world.set_task(fresh)
	world.living.step(.2,world.living.yards[0].global_position+Vector3.BACK*4,CAMERA,true)
	check(fresh.data==data and world.living.open==[true,true],'yard activity is derived and never mutates the save')
	DirAccess.remove_absolute(SLOT)
	_day()

func _camera(job: Work, wide: bool) -> void:
	world.hero.position = job.position + (Vector3(1.05,0,3.36) if not job.market else Vector3(2.65,0,-3.0))
	world.yaw = .24 if not job.market else 2.40
	world.zoom = 5.2
	world.pitch = .29
	world._update_camera(1)
	if not wide:
		world.lens.position = job.position + (Vector3(-1.05,1.98,3.18) if not job.market else Vector3(2.15,2.0,3.10))
		world.lens.look_at(job.position+Vector3(.40,.94,0.0))

func _capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.get_width()>=1000 and img.save_png(path)==OK,'rendered image '+path)

func _captures(dir: String) -> void:
	for job: Work in world.living.yards:
		var district := 'targ' if job.market else 'sat'
		_camera(job,true)
		job.hide()
		await _capture(dir.path_join(district+'-fara.png'))
		job.show()
		job.time = 3.85
		job._pose(DT,Vector3.ZERO)
		await _capture(dir.path_join(district+'-mers.png'))
		if not job.market:
			# Approach from the bridge as well: the south shot includes the original garlands.
			world.hero.position = job.position+Vector3(3.30,0,-2.55)
			world.yaw = 2.35
			world._update_camera(1)
			job.hide()
			await _capture(dir.path_join('sat-nord-fara.png'))
			job.show()
			await _capture(dir.path_join('sat-nord-mers.png'))
		_camera(job,false)
		for shot in [['lucru',1.8],['predare',3.95],['pas',5.45],['asezare',7.55],['revenire',11.4]]:
			job.time = shot[1]
			job._pose(DT,Vector3.ZERO)
			await _capture(dir.path_join('%s-%s.png' % [district,shot[0]]))
		job.time = 1.8
		var visitor := job.to_global(Work.PICKUP+Vector3.BACK*1.18)
		for i in 33: job.advance(DT,visitor,world.lens.position)
		await _capture(dir.path_join(district+'-privire.png'))
		_silence()
		await _capture(dir.path_join(district+'-liniste.png'))
		_day()

func _timing(dir: String) -> void:
	var file := FileAccess.open(dir.path_join('timing.csv'),FileAccess.WRITE)
	check(file!=null,'open frame timing CSV')
	if file==null: return
	file.store_line('district,block,phase,frame,frame_us,living_us')
	for job: Work in world.living.yards:
		_camera(job,true)
		var life = world.living
		var hero := job.position+Vector3.BACK*3.6
		var camera := world.lens.position
		for block in 3:
			var modes := ['active','paused','distant'] if block%2==0 else ['distant','paused','active']
			for mode: String in modes:
				job.set_open(true)
				job.time = 3.8+1.85*block
				job._pose(DT,Vector3.ZERO)
				var last := Time.get_ticks_usec()
				for i in 150:
					var start := Time.get_ticks_usec()
					life.step(DT,hero if mode!='distant' else Vector3(0,0,-105),camera,mode!='paused')
					var work := Time.get_ticks_usec()-start
					await RenderingServer.frame_post_draw
					var frame := Time.get_ticks_usec()-last
					last += frame
					if i>=30: file.store_csv_line(PackedStringArray([job.name,str(block),mode,str(i),str(frame),str(work)]))
	file.close()
