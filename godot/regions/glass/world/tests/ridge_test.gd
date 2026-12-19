extends SceneTree
## Use a private imported project and XDG_DATA_HOME. Args: [capture_folder or ''] [class 0–2].

const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
const Layout = preload('res://regions/glass/world/layout.gd')
const BellsUI = preload('res://regions/bells_ui.gd')
const DT := 1.0/120.0
const SOUTH := Vector3(0,0,20.2)
const NORTH := Vector3(4,0,-20)
const CROSSINGS := [Vector2(-14.55,-8.6),Vector2(7.25,10.9),Vector2(15.75,19.65)]

var checks := 0
var failures := 0
var valley := Valley.new()
var journey := Journey.new()

class MapFixture extends Node:
	var ui := preload('res://folio.gd').new()
	var valley: Valley
	var story: Journey

	func _ready() -> void:
		add_child(ui)

	func route_to(id: String) -> void:
		valley.plot(valley.region.point(id))

	func _walk() -> void:
		ui.hide()

func _initialize() -> void:
	call_deferred('run')

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>1: journey.data.style=clampi(int(args[1]),0,2)
	root.add_child(valley)
	valley.set_process(false)
	valley.set_physics_process(false)
	valley.build(journey)
	valley.active=true
	journey.data.bells={
		'active':true,'tracking':true,'region':'glass','floor':'ridge','anchor':'glass.entry',
		'events':{'copper.trail':0,'copper.forge':0},
	}
	valley.load_floor(journey,'glass.entry')
	verify(false)
	var legacy: Dictionary = journey.data.bells.events.duplicate()
	for id in ['glass.shelter','glass.reflection','glass.luca','glass.brothers']: legacy[id]=0
	journey.data.bells.events=legacy
	valley.region.restore(journey.data)
	verify(true)
	journey.data.decisions['15']=1
	for answer in [0,1]:
		var events := legacy.duplicate()
		for id in ['court.watch','copper.petru','glass.ruxandra','glass.ilinca','glass.hospice','glass.dobra',
				'glass.ledger','glass.veta','glass.keepsake','glass.costea']: events[id]=0
		events['glass.ascent']=answer
		var branch := ['glass.pass_guard','glass.cairn','glass.guardian'] if answer==0 else ['glass.nistor','glass.mine_guard','glass.shift']
		for id in branch: events[id]=0
		journey.data.bells.events=events
		valley.region.restore(journey.data)
		check(valley.region.scenery.get_node('MuchiaOglinzilor').has_node('Foothold left by the player'),
			'restored rope or chalk fitting: '+str(answer))
		verify(true)
	routes()
	camera_recovery()
	for landing in ['glass.beyond','glass.entry']:
		journey.data.bells.anchor=landing
		valley.load_floor(journey,landing)
		check(valley.hero.position==valley.region.point(landing),'re-entry is exact: '+landing)
		check(valley.region.scenery.has_node('MuchiaOglinzilor'),'scenery rebuilt on re-entry')
	var folder:=args[0] if not args.is_empty() and DisplayServer.get_name()!='headless' else ''
	if not folder.is_empty(): await capture(folder)
	await test_map(folder)
	valley.free()
	print('Glass ridge, class %d: %d checks, %d failures' % [journey.data.style,checks,failures])
	quit(int(failures>0))

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)

func verify(open: bool) -> void:
	var floor_node:=valley.region
	check(floor_node.spec.map_water_count==Layout.DROPS.size(),'map follows every icy cut')
	check(Journey.Bells.portal(journey.data,'glass.entry')=='copper.glass','old Copper portal')
	check(Journey.Bells.portal(journey.data,'glass.beyond')==('beyond.entry' if open else ''),'old Beyond unlock')
	var art := floor_node.scenery.get_node('MuchiaOglinzilor')
	check(art.has_node('Gneiss, bolniță and mine') and art.has_node('Cut mirrors') and art.has_node('Wind in the cleft'),
		'opaque art, mirrors, and weather are mounted')
	check(not floor_node.scenery.get_child(0).visible,'rift is not obscured by the fallback pad')
	for id in Journey.Bells.events('glass'):
		var step: Dictionary = Journey.Bells.event(id)
		check(floor_node.sites.has(step.at),'event registry has a physical approach: '+id)
	for id: String in floor_node.spec.landmarks:
		check(floor_node.sites.has(id),'map legend references a destination: '+id)
	for id: String in floor_node.sites:
		var p:=floor_node.point(id)
		check(floor_node.can_stand(p) and floor_node.nearest(p)==id,'safe approach: '+id)
		for endpoint in ['glass.entry','glass.beyond']:
			var route:=floor_node.path(floor_node.point(endpoint),p)
			check(not route.is_empty() and route[-1].distance_to(p)<.44 and segment_clear(route,p),'walk %s -> %s (%s)' % [endpoint,id,open])
		check(camera_clear(p),'camera orbit: %s (%s)' % [id,open])
	for row in Layout.DROPS:
		check(not floor_node.can_stand(Vector3(row[0].x,0,row[0].z)),'drop blocks walking')
	for p in [Vector3(-17.8,0,11.1),Vector3(-16.4,0,9.3),Vector3(-13,0,-3.83),Vector3(-5.65,0,-15.4)]:
		check(not floor_node.can_stand(p),'wall, stove, winch or mirror blocks walking: '+str(p))
	for p in [Vector3(9.05,0,-1.2),Vector3(17.6,0,-1.2),Vector3(-11.5,0,-1.2)]:
		check(camera_clear(p),'camera midway through crossing: '+str(p))
	for speaker: String in floor_node.people:
		var actor: Vector3 = floor_node.people[speaker].position
		var shape_clear := true
		for i in floor_node.solids.size()-floor_node.people.size():
			if floor_node.solids[i].grow(.12).has_point(actor+Vector3.UP*.82): shape_clear=false
		check(shape_clear,'actor not in rock or furnishing: '+speaker)
		var site := ''
		var best := INF
		for id: String in floor_node.sites:
			var gap := actor.distance_to(floor_node.point(id))
			if gap<best:
				best=gap
				site=id
		valley.hero.position=floor_node.point(site)
		valley.conversation.begin(valley,speaker,site)
		check(is_instance_valid(valley.conversation.actor) and floor_node.clear_view(valley.lens.position),'dialogue camera: '+speaker)
		valley.conversation.finish(valley)
	valley.hero.position=floor_node.point('glass.entry' if not open else 'glass.beyond')
	for id in ['glass.shelter','glass.hearth','glass.ledger','glass.infirmary','glass.cloister','glass.mine','glass.winch',
			'glass.mine_exit','glass.luca','glass.brothers','glass.cairn','glass.ledge','glass.reflection','glass.bridge','glass.signal','glass.beyond','glass.entry']:
		check(walk_to(id),'Valley walking circuit: %s (%s)' % [id,open])

func segment_clear(route: Array[Vector3], p: Vector3) -> bool:
	for i in route.size():
		var b:=p if i+1==route.size() else route[i+1]
		for weight in [.25,.5,.75]:
			if not valley.region.can_stand(route[i].lerp(b,weight)): return false
	return true

func walk_to(id: String) -> bool:
	if not valley.plot(valley.region.point(id)): return false
	for tick in 4800:
		valley._physics_process(DT)
		if valley.route.is_empty(): return valley.nearby==id
	return false

func camera_clear(p: Vector3) -> bool:
	valley.hero.position=p
	for pitch in [-.10,.29,.93]:
		for angle in 16:
			valley.pitch=pitch
			valley.yaw=TAU*angle/16
			valley.zoom=5.2 if pitch==.29 else 9.0
			valley._update_camera(1)
			checks+=1
			if not valley.region.clear_view(valley.lens.position):
				print('Camera obstructed at %s yaw %.2f pitch %.2f' % [p,valley.yaw,pitch])
				return false
	return true

func camera_recovery() -> void:
	valley.hero.position=Vector3(-17.22,0,13.93)
	valley.yaw=-PI*.5
	valley.pitch=.29
	valley.zoom=5.2
	valley._update_camera(1)
	check(valley.boom_length<.67 and not valley.hero.body.visible,'wall retracts camera and hides the body')
	valley.hero.position=Vector3(0,0,17.78)
	valley.yaw=0.0
	valley._update_camera(1)
	check(valley.boom_length>3.1 and valley.hero.body.visible,'camera and body recover outside')

func routes() -> void:
	var measurements: Array[float] = []
	for open: int in CROSSINGS.size():
		# Every span must stand on its own if the others are fenced off.
		for i in CROSSINGS.size():
			if i==open: continue
			var edge: Vector2 = CROSSINGS[i]
			valley.region.solids.append(AABB(Vector3(edge.x,-.4,-1.7),Vector3(edge.y-edge.x,2,.4)))
		valley.region._build_trail()
		var route:=valley.region.path(SOUTH,NORTH)
		var distance := .0
		var crosses := false
		var gap: Vector2 = CROSSINGS[open]
		for i in route.size():
			var p: Vector3 = route[i]
			if is_zero_approx(p.z) and p.x>gap.x and p.x<gap.y: crosses=true
			if i>0: distance+=route[i-1].distance_to(p)
		check(not route.is_empty() and crosses and segment_clear(route,NORTH),'independent crossing '+str(open))
		measurements.append(distance)
		for i in 2: valley.region.solids.pop_back()
	valley.region._build_trail()
	check(measurements[1]<measurements[0] and measurements[1]<measurements[2],'the bridge is the short cut')
	print('A* foothold path distances (mine / bridge / cairns): %.1f / %.1f / %.1f m' % measurements)

func capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	for view in [
		['01-sosire',Vector3(0,0,20.2),.12,.31,5.08],
		['02-bolnita',Vector3(-10.2,0,18.56),.26,.25,4.7],
		['03-vatra',Vector3(-14.65,0,10.96),.96,.14,3.5],
		['04-paturi',Vector3(-10.75,0,8.5),-.97,.31,3.8],
		['05-gura-ocnei',Vector3(-11.67,0,2.60),-.57,.18,2.9],
		['06-troliu',Vector3(-11.55,0,-3.2),.12,.12,3.7],
		['07-luciu',Vector3(12.5,0,6.9),-.11,.28,4.1],
		['08-pod',Vector3(9.08,0,-.7),.76,.39,4.9],
		['09-momia',Vector3(17.55,0,-7.65),.37,.35,5.2],
		['10-luca',Vector3(-5.65,0,-13.65),.16,.22,4.1],
		['11-fratii',Vector3(5.5,0,-16.6),-.16,.23,4.8],
		['12-prag',Vector3(4,0,-22.2),.1,.22,4.85],
		['13-dosul-bolnitei',Vector3(-9.8,0,3.69),1.73,.27,4.3],
		['14-spintecatura',Vector3(17.6,0,-1.7),1.44,.52,3.75],
	]:
		valley.hero.position=view[1]
		valley.hero.rotation.y=view[2]+(.78 if view[0] in ['03-vatra','06-troliu','09-momia','12-prag','14-spintecatura'] else 2.45)
		valley.yaw=view[2]
		valley.pitch=view[3]
		valley.zoom=view[4]
		valley._navigate(false)
		valley._update_camera(1)
		await process_frame
		await RenderingServer.frame_post_draw
		var dest:=folder.path_join(view[0]+'.png')
		check(root.get_texture().get_image().save_png(dest)==OK,'screenshot '+dest)

func test_map(folder: String) -> void:
	var game:=MapFixture.new()
	game.valley=valley
	game.story=journey
	root.add_child(game)
	BellsUI.map(game)
	valley.hero.position=valley.region.point('glass.entry')
	var mine: Array = game.ui.actions.filter(func(button): return button.text==valley.region.sites['glass.mine'][0])
	check(mine.size()==1,'map has selectable mine landmark')
	if mine.size()==1: mine[0].pressed.emit()
	check(not valley.route.is_empty() and valley.destination==valley.region.point('glass.mine'),'map landmark plots a real route')
	if not folder.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join('15-harta.png'))==OK,'screenshot plan')
	game.free()
