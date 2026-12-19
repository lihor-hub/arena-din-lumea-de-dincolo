extends SceneTree
## Private imported project only. Run -s regions/beyond/world/tests/world_test.gd -- [capture directory] [class].

const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
const Layout = preload('res://regions/beyond/world/layout.gd')
const BellsUI = preload('res://regions/bells_ui.gd')
const DT := 1.0/120.0
const FIRST_VISIT := {'glass.brothers':0}
const WITNESSES := {'glass.brothers':1,'glass.luca':0,'glass.ledger':0,'glass.gavril':0,'court.watch':0,'copper.petru':0}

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
		'active':true,'tracking':true,'region':'beyond','floor':'village','anchor':'beyond.entry',
		'events':FIRST_VISIT.duplicate(),
	}
	valley.load_floor(journey,'beyond.entry')
	verify_layout(false)
	verify_fittings(false)
	check(journey.travel_bells('beyond.home').is_empty(),'home cannot be used before the vigil')
	verify_return_links(false)
	set_events(WITNESSES.merged({'beyond.threshold':0,'beyond.table':0,'beyond.smaranda':0}))
	verify_layout(false)
	walk_circuit()
	verify_crossings()
	check_camera_recovery()
	set_events(WITNESSES.merged({'beyond.threshold':0,'beyond.well':0,'beyond.table':0,'beyond.name':1,'beyond.promise':0,
		'beyond.pages':1,'beyond.wall':0,'beyond.sluice':1,'beyond.life':0,'beyond.death':0,'beyond.bell':1,
		'beyond.vigil':1,'beyond.parley':1}))
	verify_layout(true)
	verify_fittings(true)
	for life in [1,2]:
		var branch: Dictionary=journey.data.bells.events.duplicate()
		branch['beyond.life']=life
		branch['beyond.death']=2
		set_events(branch)
		var art:=valley.region.scenery.get_node('SatulUitat')
		check(art.has_node('Sânziene candle at the threshold')==(life==1),'yearly threshold shows its votive candle')
		check(art.has_node('Sânziana’s bedding bundle')==(life==2),'Sânziana’s household packs up on her route')
		check(art.has_node('Names struck on the bell lip'),'names beaten into the metal are visible')
	for resolution in [
		[0,false,'Life · oil and blankets for the new watch'],
		[1,false,'Death · Luca’s place'],
		[1,true,'Death · the carter’s place'],
		[2,false,'Covenant · a common ledger'],
		[2,false,'Covenant · two sides of the watch'],
	]:
		var events := WITNESSES.merged({'beyond.threshold':0,'beyond.table':0,'beyond.name':0,'beyond.vigil':0,
			'valley.reunion':0,'valley.oath':resolution[0],'valley.after':0})
		if resolution[1]: events.merge({'copper.sheet':0,'copper.obste':0})
		if resolution[2]=='Covenant · two sides of the watch': events['beyond.parley']=1
		elif resolution[0]==2: events['beyond.parley']=0
		journey.data.bells['kept_achim_payment']=resolution[1]
		set_events(events)
		valley.load_floor(journey,'beyond.home')
		check(valley.hero.position==valley.region.point('beyond.home'),'old anchor exact after oath %d' % resolution[0])
		check(valley.region.scenery.get_node('SatulUitat').has_node(resolution[2]),'material consequence restored: '+resolution[2])
		verify_layout(true)
		verify_return_links(true)
	set_events(WITNESSES.merged({'beyond.threshold':0,'beyond.table':0,'beyond.name':0,'beyond.vigil':0}))
	valley.load_floor(journey,'beyond.entry')
	check(valley.hero.position==valley.region.point('beyond.entry'),'original arrival anchor exact')
	await process_frame
	check(not valley.region.scenery.get_child(0).visible,'authored terrain replaces fallback floor')
	var folder:=args[0] if not args.is_empty() and DisplayServer.get_name()!='headless' else ''
	if not folder.is_empty(): await capture(folder)
	await test_map(folder)
	if not folder.is_empty(): await capture_changes(folder)
	valley.free()
	print('Beyond world, class %d: %d checks, %d failures' % [journey.data.style,checks,failures])
	quit(int(failures>0))

func verify_fittings(cleared: bool) -> void:
	var art := valley.region.scenery.get_node('SatulUitat')
	check(art.has_node('Weighted rope')!=cleared,'rope leaves bell after taking it')
	check(art.has_node('The pages at the chest')!=cleared,'file chest emptied by the encounter')
	check(is_equal_approx(art.get_node('Dry weir gate').position.y,.99 if cleared else 0.),'sluice shows its raised gate after commitment')
	check(art.has_node('Lit lanterns on the way home')==cleared,'lanterns mark the way after the vigil')
	check(art.has_node('Water restored beneath the gate')==cleared and art.has_node('Mud and fish at the dry gate')!=cleared,
		'western reach is wet only after the gate opens')

func verify_return_links(open: bool) -> void:
	var pairs := [['beyond.entry','glass.beyond']]
	if open: pairs.append(['beyond.home','square'])
	for pair in pairs:
		var outward:=journey.travel_bells(pair[0])
		check(outward==pair[1],'travel out '+pair[0])
		var inward:=journey.travel_bells(outward)
		check(inward==pair[0] and journey.data.bells.anchor==inward,'return anchor '+pair[0])
		if inward==pair[0]:
			valley.load_floor(journey,inward)
			check(valley.hero.position==valley.region.point(pair[0]),'exact return landing '+pair[0])

func set_events(record: Dictionary) -> void:
	journey.data.bells.events=record
	valley.region.restore(journey.data)

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)

func verify_layout(home_open: bool) -> void:
	var floor_node:=valley.region
	check(Journey.Bells.portal(journey.data,'beyond.entry')=='glass.beyond','Glass link stays open')
	check(Journey.Bells.portal(journey.data,'beyond.home')==('square' if home_open else ''),'old vigil unlock')
	for id in Journey.Bells.events('beyond'):
		var step: Dictionary=Journey.Bells.event(id)
		check(floor_node.sites.has(step.at),'event has an approach: '+id+' -> '+str(step.at))
	for id in floor_node.spec.landmarks:
		check(floor_node.sites.has(id),'map landmark exists: '+id)
	for id in floor_node.sites:
		var p:=floor_node.point(id)
		check(floor_node.can_stand(p) and floor_node.nearest(p)==id,'safe approach: '+id)
		for endpoint in ['beyond.entry','beyond.home']:
			var route:=floor_node.path(floor_node.point(endpoint),p)
			check(not route.is_empty() and route[-1].distance_to(p)<.44 and segment_clear(route,p),'walk %s -> %s' % [endpoint,id])
		camera_orbit(p,id)
	var art:=floor_node.scenery.get_node('SatulUitat')
	check(art.has_node('Six yards and working rooms') and art.has_node('Pârâul pe dos') and art.has_node('Rain hanging over the river'),
		'room meshes, water and rain have mounted')
	var cast: Dictionary=Journey.Bells.REGIONS.beyond.people.staged_cast(journey.data)
	for speaker: String in floor_node.people:
		var p: Vector3=floor_node.people[speaker].position
		var clear:=true
		for i in floor_node.solids.size()-floor_node.people.size():
			if floor_node.solids[i].grow(.14).has_point(p+Vector3.UP*.8): clear=false
		check(clear,'actor outside scenery: '+speaker)
		if cast[speaker][0]!='sheep':
			var site: String=cast[speaker][1]
			valley.hero.position=floor_node.point(site)
			valley.conversation.begin(valley,speaker,site)
			check(is_instance_valid(valley.conversation.actor) and floor_node.clear_view(valley.lens.position),'dialogue camera: '+speaker)
			valley.conversation.finish(valley)
	for row in Layout.CHANNEL:
		check(not floor_node.can_stand(row[0]*Vector3(1,0,1)),'deep water blocks crossing')
	for id in ['loom','hearth','anvil','cart','kiln','parley']:
		var fitting: Array=Layout.FIT[id]
		check(not floor_node.can_stand(fitting[0]*Vector3(1,0,1)),'solid furniture: '+id)
	for h in Layout.HOUSES.values():
		var y: float=h[2]
		var p: Vector2=h[0]
		var s: Vector2=h[1]
		check(not floor_node.can_stand(Vector3(p.x+s.x*.5,0,p.y)), 'side wall stops player')
		check(not floor_node.clear_view(Vector3(p.x,y+.39,p.y)), 'roof stops camera')
		for side in [-1,1]:
			var door:=Vector3(p.x+h[6 if side==1 else 7],0,p.y+s.y*.5*side)
			var clear_lane:=false
			for offset in [-.63,0.,.63]:
				var lane:=true
				for step in range(-4,5):
					if not floor_node.can_stand(door+Vector3(offset,0,step*.14)): lane=false
				clear_lane=clear_lane or lane
			check(clear_lane,'usable doorway at '+str(door))
			camera_orbit(door,'doorway')

func segment_clear(route: Array[Vector3],p: Vector3) -> bool:
	for i in route.size():
		var b:=p if i+1==route.size() else route[i+1]
		for t in [.25,.5,.75]:
			if not valley.region.can_stand(route[i].lerp(b,t)): return false
	return true

func camera_orbit(p: Vector3,id: String) -> void:
	valley.hero.position=p
	for pitch in [-.10,.29,.93]:
		for angle in 12:
			valley.pitch=pitch
			valley.yaw=TAU*angle/12
			valley.zoom=5.2 if pitch==.29 else 9.0
			valley._update_camera(1)
			check(valley.region.clear_view(valley.lens.position),'camera endpoint %s (%d, %.2f)' % [id,angle,pitch])

func check_camera_recovery() -> void:
	valley.hero.position=Vector3(-20.2,0,11.3)
	valley.yaw=-PI*.5
	valley.pitch=.25
	valley.zoom=5.2
	valley._update_camera(1)
	check(valley.boom_length<.67 and not valley.hero.body.visible,'wall retracts boom and hides body')
	valley.hero.position=Vector3(-.2,0,14.4)
	valley.yaw=0
	valley._update_camera(1)
	check(valley.boom_length>3.1 and valley.hero.body.visible,'body and boom recover outdoors')

func walk_circuit() -> void:
	valley.hero.position=valley.region.point('beyond.entry')
	var ticks:=0
	for id in ['beyond.threshold','beyond.veta','beyond.well','beyond.spindle','beyond.sanziana','beyond.sluice',
		'beyond.wood_crossing','beyond.smaranda','beyond.vigil','beyond.parley','beyond.home','beyond.wall','beyond.pages',
		'beyond.table','beyond.name','beyond.iovan','beyond.cart_crossing','beyond.achim','beyond.sima','beyond.fartatul',
		'beyond.nefartatul','beyond.belfry','beyond.stone_crossing','beyond.entry']:
		var arrived:=false
		if valley.plot(valley.region.point(id)):
			for tick in 4200:
				ticks+=1
				valley._physics_process(DT)
				if valley.route.is_empty():
					arrived=valley.nearby==id
					break
		check(arrived,'real Valley walk: '+id)
	print('Full site circuit: %.2f seconds of simulated walking (not playtime)' % (ticks*DT))

func verify_crossings() -> void:
	var measurements: Array[float]=[]
	var south:=Vector3(0,0,8.0)
	var north:=Vector3(0,0,-12.0)
	for open: int in Layout.SPANS.size():
		for i in Layout.SPANS.size():
			if i==open: continue
			var b: Vector2=Layout.SPANS[i]
			valley.region.solids.append(AABB(Vector3(b.x,-.4,-3.41),Vector3(b.y-b.x,2,.65)))
		valley.region._build_trail()
		var route:=valley.region.path(south,north)
		var gap: Vector2=Layout.SPANS[open]
		var crosses:=false
		var distance:=0.0
		for i in route.size():
			var p:=route[i]
			if absf(p.z+3.15)<.01 and p.x>gap.x and p.x<gap.y: crosses=true
			if i>0: distance+=route[i-1].distance_to(p)
		check(crosses and not route.is_empty() and segment_clear(route,north),'standalone crossing %d' % open)
		measurements.append(distance)
		for i in 2: valley.region.solids.pop_back()
	valley.region._build_trail()
	check(measurements[1]<measurements[0] and measurements[1]<measurements[2],'the middle bridge is a real shortcut')
	print('Independent crossing distances (wood / stone / cart): %.2f / %.2f / %.2f m' % measurements)

func capture(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	for view in [
		['01-muchie',valley.region.point('beyond.entry'),0.,.26,4.35],
		['02-ulița',Vector3(.1,0,13.04),-.24,.18,4.7],
		['03-prispă',Vector3(-17.35,0,17.00),-.38,.18,4.3],
		['04-vatră',Vector3(-16.77,0,11.7),1.25,.25,3.8],
		['05-livadă',Vector3(10.3,0,15.7),-.29,.25,4.1],
		['06-pod',Vector3(0,0,-2.63),-.55,.29,5.3],
		['07-olar',Vector3(-16.98,0,-8.60),1.24,.18,3.6],
		['08-priveghi',Vector3(-8.08,0,-15.99),1.07,.21,3.28],
		['09-război',Vector3(9.2,0,-10.1),-.69,.15,3.30],
		['10-turnător',Vector3(20.91,0,-10.77),-.53,.19,3.32],
		['11-învoială',Vector3(-.7,0,-14.07),-.36,.23,4.3],
		['12-hotarul',Vector3(.16,0,-20.3),.15,.22,3.14],
		['14-prispa-sânzianei',Vector3(-10.31,0,8.35),-.38,.20,4.08],
		['15-pragul-căruțașului',Vector3(18.71,0,5.63),-.55,.26,4.2],
		['16-apa',Vector3(11.98,0,-.55),-.34,.43,4.1],
		['17-fântâna',Vector3(-7.74,0,11.81),.24,.72,3.5],
		['18-clopotnița',Vector3(.1,0,8.85),.04,.24,4.75],
		['19-stăvilarul',Vector3(-21.86,0,1.66),.26,.19,4.2],
		['20-pomelnicul',Vector3(7.43,0,6.42),1.25,.17,3.42],
		['21-albia',Vector3(-24.21,0,-1.06),-.80,.48,4.0],
		['22-filele',Vector3(6.43,0,-6.11),1.32,.30,4.0],
	]:
		await frame(folder,view)

func capture_changes(folder: String) -> void:
	set_events(WITNESSES.merged({'beyond.threshold':0,'beyond.well':0,'beyond.table':0,'beyond.name':1,'beyond.promise':0,
		'beyond.pages':1,'beyond.wall':0,'beyond.sluice':1,'beyond.life':1,'beyond.death':2,'beyond.bell':1,
		'beyond.vigil':0,'beyond.parley':1,'valley.reunion':0,'valley.oath':2,'valley.after':0}))
	await frame(folder,['23-albia-cu-apă',Vector3(-24.21,0,-1.06),-.80,.48,4.0])
	await frame(folder,['24-străjile-învoite',Vector3(0,0,-15.73),.10,.38,3.8])

func frame(folder: String,view: Array) -> void:
	valley.hero.position=view[1]
	valley.hero.rotation.y=view[2]+2.4
	valley.yaw=view[2]
	valley.pitch=view[3]
	valley.zoom=view[4]
	valley._navigate(false)
	valley._update_camera(1)
	await shot(folder,view[0])

func shot(folder: String,id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(id+'.png'))==OK,'screenshot '+id)

func test_map(folder: String) -> void:
	var game:=MapFixture.new()
	game.valley=valley
	game.story=journey
	root.add_child(game)
	BellsUI.map(game)
	valley.hero.position=valley.region.point('beyond.entry')
	var pick: Array=game.ui.actions.filter(func(button): return button.text==valley.region.sites['beyond.table'][0])
	check(pick.size()==1,'map has selectable weaver workshop landmark')
	if pick.size()==1: pick[0].pressed.emit()
	check(not valley.route.is_empty() and valley.destination==valley.region.point('beyond.table'),'map pin plots a real route')
	if not folder.is_empty(): await shot(folder,'13-hartă')
	game.free()
