extends SceneTree

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Atlas = preload('res://atlas.gd')
const Layout = preload('res://horezu/layout.gd')
const Highland = preload('res://highland_art.gd')
const DT := 1.0/120.0
var game := Game.new()
var world := game.valley
var misses := 0
var steps := 0
var height_step := 0.0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		misses+=1
		printerr('FAIL ',label)
	return ok

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func press(code: Key) -> void:
	key(code,true)
	key(code,false)

func pad(code: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func click(at: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)

func move_tick() -> void:
	var old := world.hero.position
	world._physics_process(DT)
	var p := world.hero.position
	steps+=1
	height_step=maxf(height_step,absf(p.y-old.y))
	if not is_equal_approx(p.y,world.ground.height(p)) or not world.can_walk(p):
		check(false,'ground contact or collision '+str(p))

func drain() -> void:
	for i in 5600:
		if world.route.is_empty(): return
		move_tick()
	check(false,'route did not settle')

func named(id: String) -> void:
	if check(game.route_to(id),'plot '+id):
		drain()
		check(world.nearby==id,'reach '+id+' from '+str(world.hero.position))

# Align the camera down each authored segment, then drive it with W or D-pad Up.
func manual(points: Array, controller := false) -> void:
	if controller: pad(JOY_BUTTON_DPAD_UP,true)
	else: key(KEY_W,true)
	for point: Vector2 in points:
		var end := Vector3(point.x,0,point.y)
		for i in 350:
			var d := world.hero.position-end
			if d.length()<.16: break
			world.yaw=atan2(d.x,d.z)
			move_tick()
		check(world.hero.position.distance_to(end)<.25,'manual waypoint '+str(point)+' at '+str(world.hero.position))
	if controller: pad(JOY_BUTTON_DPAD_UP,false)
	else: key(KEY_W,false)
	for i in 15: move_tick()

func stage(q: int, p: Vector3) -> void:
	game.story=Journey.new()
	game.story.data.eve=Journey.Midsummer.STEPS.size()
	game.story.data.q=q
	for beat in q:
		var step: Dictionary=Journey.Tale.STEPS[beat]
		if step.has('boss'): game.story.data.gold+=25
		if step.has('choices'): game.story.data.choices[str(beat)]=0
	game.story.data.x=p.x
	game.story.data.z=p.z
	game._begin()
	world._navigate(false)

func run() -> void:
	for slot in Game.SLOTS:
		if FileAccess.file_exists(slot):
			printerr('Use a clean private XDG_DATA_HOME')
			quit(2)
			return
	game.muted=true
	game.free_cursor=true
	root.add_child(game)
	world.set_physics_process(false)
	world.set_process(false)
	stage(4,Vector3(-8.8,0,-12.1))
	check(world.guardian!=null and world.summer.phase=='normal','q4 Strigoi in normal light')
	var t := Time.get_ticks_usec()
	check(world.plot(Layout.POTTERY),'first plot')
	print('cold_plot_usec=',Time.get_ticks_usec()-t)
	var grid := world.trail
	check(grid.region==Rect2i(-170,-124,461,153),'original bounds')
	check(grid.is_point_solid(Vector2i(-23,-30)),'Strigoi clearance rasterized')
	world.route.clear()
	manual(Layout.ROAD.slice(1))
	var reverse := Layout.ROAD.duplicate()
	reverse.reverse()
	manual(reverse.slice(1))
	manual([Vector2(-12,-12.2),Vector2(-12,-13.6),Vector2(-13.8,-14),Vector2(-14.65,-15.65)])
	manual([Vector2(-14.65,-17.0),Vector2(-17.2,-17.1),Vector2(-17.2,-18.5),Vector2(-20,-18.5),Vector2(-22,-17.5),Vector2(-26,-16.5)])
	manual([Vector2(-28,-20.5),Vector2(-28,-23.7)],true)
	check(not world.can_walk(Vector3(-12,0,-18.5)) and not world.can_walk(Vector3(-9.0,0,-18.7)),'nave and apse block')
	check(not world.can_walk(Vector3(-16.55,0,-19.56)) and world.can_walk(Vector3(-17.2,0,-18.7)),'porch body and accessible threshold')
	check(not world.can_walk(Vector3(-19.1,0,-16.0)) and world.can_walk(Vector3(-19.1,0,-18.5)),'west fence and gate')
	check(not world.can_walk(Vector3(-15.35,0,-14.4)) and not world.can_walk(Vector3(-24,0,-27)),'grave and well block')
	for gate in [Vector3(-19,0,-18.0),Vector3(-19,0,-18.5),Vector3(-19,0,-19.0),Vector3(-12,0,-13.5),Vector3(-12.5,0,-13.5),Vector3(-11.5,0,-13.5)]:
		check(world.can_walk(gate),'three cells in each gate: '+str(gate))
	var samples: Array[int]=[]
	for i in 80:
		t=Time.get_ticks_usec()
		check(world.plot(Layout.WELL if i%2 else Layout.POTTERY),'warm plot')
		samples.append(Time.get_ticks_usec()-t)
	samples.sort()
	print('warm_plot_usec median/p95=',samples[40],'/',samples[75])
	world.route.clear()
	world.lens.position=Vector3(-28,3,-17)
	world.lens.look_at(Vector3(-27.55,0,-20.9))
	var ground_target := Vector3(-27.55,0,-20.9)
	world.click(world.lens.unproject_position(ground_target))
	check(world.destination.distance_to(ground_target)<.04 and not world.route.is_empty(),'screen ray hits ground next to the workshop, without snapping')
	drain()
	check(world.nearby=='horezu_pottery','ground click arrival')
	press(KEY_E)
	check(game.mode=='dialogue' and game.voice.stream!=null and game.voice.actor==null,'E at the workshop opens a narrated inspection')
	press(KEY_E)
	check(game.mode=='walk','inspection returns to the route')
	await map_probe()
	pad(JOY_BUTTON_A,true)
	pad(JOY_BUTTON_A,false)
	check(game.mode=='dialogue' and game.voice.stream!=null and game.voice.actor==null,'controller opens the narrated well inspection')
	pad(JOY_BUTTON_A,true)
	pad(JOY_BUTTON_A,false)
	check(game.mode=='walk','controller returns from the well inspection')
	check(game.story.data.q==4,'inspections leave the quest unchanged')
	var old_cut := Vector3(-30.4,0,-21.45)
	for i in Game.SLOTS.size():
		game.slot=Game.SLOTS[i]
		var at: Vector3=[Layout.POTTERY,Layout.WELL,old_cut][i]
		var data := game.story.data.duplicate(true)
		var saved := Journey.new()
		saved.data=data
		check(saved.save(at,game.slot),'save in slot '+str(i+1))
		if i==2:
			# Pre-mountain optional fields omitted, matching the old migration.
			for field in ['mountain','bronze','tracking','bells']: data.erase(field)
			var file:=FileAccess.open(game.slot,FileAccess.WRITE)
			file.store_string(JSON.stringify(data))
			file.close()
		game._select_slot(i)
		game._begin()
		var gap := world.hero.position.distance_to(at)
		check(game.story.data.q==4 and world.can_walk(world.hero.position) and (gap<.02 if i<2 else gap>0 and gap<=4),'slot reload/local recovery '+str(i+1))
	stage(5,Vector3(-12,0,-15.6))
	check(not world.guardian,'q5 guardian removed')
	world.plot(Layout.POTTERY)
	check(world.trail==grid and not grid.is_point_solid(Vector2i(-23,-30)),'q4→q5 refreshes guard cells without rebuilding')
	var shortest := INF
	var longest := 0.0
	for i in 72:
		world.yaw=i*TAU/72
		world._update_camera(1)
		shortest=minf(shortest,world.boom_length)
		longest=maxf(longest,world.boom_length)
		check(world.ground.clear_view(world.lens.position),'lens stays out of the church at angle '+str(i))
		if world.boom_length<.72: check(not world.hero.body.visible,'mantle hidden with short boom')
	check(shortest<2.0 and longest>4.8,'camera retracts and opens around the church')
	print('church_boom_m min/max=',shortest,'/',longest)
	for id in ['shrine','pass','sheep','hollow','hermit','crest','abbey','shrine','horezu_well','grave','bridge','square']:
		named(id)
	var wing: Vector2 = Highland.ABBEY_ADDITIONS[0].get_center()
	var abbey_old := Vector3(wing.x,0,wing.y)
	check(not world.ground.can_stand(abbey_old),'wing covers the old position')
	check(game.story.save(abbey_old,Game.SLOTS[2]),'write old abbey coordinates')
	game._select_slot(2)
	game._begin()
	var p := world.hero.position
	check(world.can_walk(p) and p.distance_to(world.ground.surface(abbey_old))<=4.0 and game.story.data.q==5,'old abbey save recovers locally at terrain height')
	print('abbey recovery at ',p)
	var lamb: Vector3=world.ground.flock.position+world.ground.Flock.ANIMALS[0][0]
	var lamb_cell := Vector2i((Vector2(lamb.x,lamb.z)*2).round())
	check(grid.is_point_solid(lamb_cell),'grazing collision rasterized')
	world.ground.flock.hide()
	world.plot(Journey.SITES.bridge)
	check(world.trail==grid and not grid.is_point_solid(lamb_cell),'flock departure refreshes local cells without rebuilding')
	check(not world.plot(Vector3(-86,0,-32)) and not world.plot(Vector3(-48,0,0)),'world bounds remain closed')
	print('NAVIGATION failures=',misses,' ticks=',steps,' height_step_m=',height_step)
	game.queue_free()
	await process_frame
	quit(int(misses!=0))

func map_probe() -> void:
	pad(JOY_BUTTON_BACK,true)
	pad(JOY_BUTTON_BACK,false)
	await process_frame
	check(game.mode=='map','controller opens the atlas')
	var pins: Array[Control]=[]
	var well: Button
	for c in game.ui.page.get_children():
		if c is Button and c.text=='': pins.append(c)
		elif c is Button and c.text==Journey.PLACES.horezu_well: well=c
	var expected := Journey.SITES.values().filter(func(p: Vector3): return p.x<=33.5).size()
	check(pins.size()==expected,'all west sheet pins are present')
	print('map pin count=',pins.size(),' paper=',Atlas.PAPER,' transform=',root.get_stretch_transform())
	for i in pins.size():
		check(Atlas.PAPER.encloses(pins[i].get_rect()),'pin within paper')
		for j in range(i): check(not pins[i].get_rect().intersects(pins[j].get_rect()),'badge hits are disjoint')
	click(Atlas._pin_at(Journey.SITES.horezu_well))
	check(game.mode=='walk' and world.destination==Layout.WELL,'mouse selects the well badge')
	drain()
	check(world.nearby=='horezu_well','mouse badge walks to the well')
	if game.mode=='map': press(KEY_ESCAPE)
	press(KEY_M)
	await process_frame
	for c in game.ui.page.get_children():
		if c is Button and c.text==Journey.PLACES.horezu_well: well=c
	if not check(is_instance_valid(well),'full well label visible in legend'): return
	well.grab_focus()
	pad(JOY_BUTTON_DPAD_UP,true)
	pad(JOY_BUTTON_DPAD_UP,false)
	var next := root.gui_get_focus_owner() as Button
	check(is_instance_valid(next) and next!=well,'D-pad changes atlas focus')
	if is_instance_valid(next):
		var id: Variant=Journey.PLACES.find_key(next.text)
		pad(JOY_BUTTON_A,true)
		pad(JOY_BUTTON_A,false)
		await process_frame
		print('controller focused/acted: ',next.text if is_instance_valid(next) else id,' -> ',game.mode,' ',world.destination)
		if check(id!=null and game.mode=='walk' and world.destination==Journey.SITES[id],'controller confirms focused route'): drain()
	if game.mode=='map': press(KEY_ESCAPE)
	press(KEY_M)
	await process_frame
	for c in game.ui.page.get_children():
		if c is Button and c.text==Journey.PLACES.horezu_well:
			c.grab_focus()
			break
	print('keyboard focus before confirm: ',root.gui_get_focus_owner())
	press(KEY_ENTER)
	await process_frame
	print('keyboard result: ',game.mode,' ',world.destination,' at ',world.hero.position,' near ',world.nearby)
	check(game.mode=='walk' and world.destination==Layout.WELL,'Enter routes to the focused atlas place')
	drain()
