extends SceneTree
## Private XDG_DATA_HOME: godot --headless -s regions/copper/world/test_floodplain.gd
## Optional rendered contact views: omit --headless, append -- /absolute/output/folder

const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
var checks := 0
var failures := 0
var journey := Journey.new()
var valley := Valley.new()

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)

func run() -> void:
	root.add_child(valley)
	valley.set_process(false)
	valley.set_physics_process(false)
	valley.build(journey)
	valley.active=true
	journey.data.bells={
		'active':true,'tracking':true,'region':'copper','floor':'foundry','anchor':'copper.entry',
		'events':{'court.watch':0},
	}
	journey.data.choices['17']=0
	journey.data.decisions['15']=1
	valley.load_floor(journey,'copper.entry')
	await process_frame
	var patches := 0
	var exposed := 0
	for child in valley.region.scenery.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.is_equal_approx(Vector3(1.38,.018,1.07)):
			patches+=1
			if child.visible: exposed+=1
	check(patches==valley.region.sites.size() and exposed==0,'authored ground hides every placeholder patch')
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		await capture(args[0])
	else:
		verify()
	valley.free()
	print('Copper floodplain: %d checks, %d failures' % [checks,failures])
	quit(int(failures>0))

func verify() -> void:
	var floor_node:=valley.region
	var events := Journey.Bells.events('copper')
	check(not events.is_empty(),'copper story registry loaded')
	for id in events:
		check(floor_node.sites.has(Journey.Bells.event(id).at),'event is placed: '+id)
	for id: String in floor_node.spec.landmarks:
		check(floor_node.sites.has(id),'map legend references a destination: '+id)
	for link in Journey.Bells.LINKS:
		for endpoint: String in link.doors:
			if endpoint.begins_with('copper.'):
				check(floor_node.sites.has(endpoint),'portal anchor: '+endpoint)
	var closed_hops := floor_node.path(Vector3(1,0,4.7),Vector3(1,0,-3.9)).size()
	check(closed_hops>40,'unrepaired bridge requires a detour')
	for answer in [-1,0,1]:
		journey.data.choices['17']=0 if answer==0 else 1
		if answer>=0:
			journey.data.answers=[1,0]
			journey.data.bells.events.merge({'copper.sluice':answer,'copper.forge':answer,'copper.convoy':answer,
				'copper.trail':0,'copper.petru':0,'copper.toll':0},true)
			journey.data.bells.events.merge({'copper.obste':answer,'copper.sheet':0},true)
		journey.data.bells.anchor='copper.entry' if journey.data.choices['17']==0 else 'copper.well'
		floor_node.restore(journey.data)
		var room := floor_node.scenery.get_node('CampiaDeArama')
		check(room.sluice==answer and room.convoy==answer,'selected layout: %d' % answer)
		var settlement: Array = floor_node.layout_state[0].filter(func(row): return row.size()==5 and row[3]=='copper.obste')
		check(settlement.is_empty() if answer<0 else settlement.size()==1 and settlement[0][4]==answer,
			'assembly answer selects a single fitting: %d' % answer)
		check(floor_node.can_stand(Vector3(1,0,1.66))==(answer>=0),'shortcut footing: %d' % answer)
		check(floor_node.can_stand(Vector3(9.75,0,9.3))==(answer==0),'reed garden footing: %d' % answer)
		check(floor_node.can_stand(Vector3(6.34,0,4.84))==(answer!=1),'diverted channel footing: %d' % answer)
		check(floor_node.can_stand(Vector3(-19.93,0,-7.03))==(answer>=0),'cart collision follows convoy: %d' % answer)
		check(not floor_node.can_stand(Vector3(8.5,0,.7)),'main channel not walkable')
		check(not floor_node.can_stand(Vector3(-20.8,0,11.3)),'namehouse masonry not walkable')
		if answer>=0:
			var opened:=floor_node.path(Vector3(1,0,4.7),Vector3(1,0,-3.9)).size()
			check(opened>0 and opened*2<closed_hops,'repaired centre crossing is a real shortcut: %d vs %d nodes' % [opened,closed_hops])
			print('Centre crossing path nodes after repair %d: %d' % [answer,opened])
		for id: String in floor_node.sites:
			var p:=floor_node.point(id)
			check(floor_node.can_stand(p) and floor_node.nearest(p)==id,'safe approach: '+id)
			for landing in ['copper.entry','copper.well','copper.glass']:
				var route:=floor_node.path(floor_node.point(landing),p)
				check(not route.is_empty() and route[-1].distance_to(p)<.44 and segment_clear(route,p),'walk %s -> %s (%d)' % [landing,id,answer])
			check(camera_clear(p),'camera orbit: %s (%d)' % [id,answer])
		var cast: Dictionary = Journey.Bells.REGIONS.copper.people.cast(journey.data)
		cast.merge(preload('res://regions/copper/story/canon.gd').cast(journey.data))
		for speaker: String in floor_node.people:
			var actor: Vector3 = floor_node.people[speaker].position
			var building_clear := true
			for shape in preload('res://regions/copper/world/layout.gd').COLLISION:
				if AABB(shape[0]-shape[1]*.5,shape[1]).grow(.13).has_point(actor+Vector3.UP*.82):
					building_clear=false
			check(building_clear,'cast not inside fixed building: '+speaker)
			var site: String = cast[speaker][1]
			valley.hero.position=floor_node.point(site)
			valley.conversation.begin(valley,speaker,site)
			check(is_instance_valid(valley.conversation.actor) and floor_node.clear_view(valley.lens.position),
				'close dialogue shot: %s (%d)' % [speaker,answer])
			valley.conversation.finish(valley)
		valley.hero.position=floor_node.point(journey.data.bells.anchor)
		for id in ['copper.names','copper.shelter','copper.watch','copper.convoy','copper.toll','copper.sluice',
				'copper.petru','copper.well','copper.silt','copper.wheel','copper.workers','copper.forge','copper.glass']:
			check(walk_to(id),'actual Valley walking circuit: %s (%d)' % [id,answer])
		valley.load_floor(journey,journey.data.bells.anchor)
		floor_node=valley.region
		check(floor_node.scenery.get_node('CampiaDeArama').sluice==answer,'re-enter preserves terrain state')
		check(valley.hero.position==floor_node.point(journey.data.bells.anchor),'resumed landing remains exact')
	# Check that a wall retracts the camera and a return into the yard extends it again.
	valley.hero.position=Vector3(-20.16,0,12.67)
	valley.yaw=-PI*.5
	valley.pitch=.29
	valley.zoom=5.20
	valley._update_camera(1)
	check(valley.boom_length<.67 and not valley.hero.body.visible,'wall retracts and hides body')
	valley.hero.position=Vector3(-14.85,0,17.90)
	valley.yaw=0.0
	valley._update_camera(1)
	check(valley.boom_length>3.1 and valley.hero.body.visible,'camera recovers outside')
	print('Centre crossing path nodes before repair: %d' % closed_hops)

func segment_clear(route: Array[Vector3], p: Vector3) -> bool:
	for i in route.size():
		var b:=p if i+1==route.size() else route[i+1]
		for weight in [.25,.5,.75]:
			if not valley.region.can_stand(route[i].lerp(b,weight)): return false
	return true

func walk_to(id: String) -> bool:
	if not valley.plot(valley.region.point(id)): return false
	for tick in 5600:
		valley._physics_process(1.0/120.0)
		if valley.route.is_empty(): return valley.nearby==id
	return false

func camera_clear(p: Vector3) -> bool:
	valley.hero.position=p
	for pitch in [-.10,.29,.93]:
		for direction in 16:
			valley.pitch=pitch
			valley.yaw=TAU*direction/16
			valley.zoom=5.2 if pitch==.29 else 9.0
			valley._update_camera(1)
			if not valley.region.clear_view(valley.lens.position):
				print('camera obstructed at %s yaw %.2f pitch %.2f' % [p,valley.yaw,pitch])
				return false
	return true

func capture(folder: String) -> void:
	for view in [
		['01-drum',Vector3(-21.95,0,17.00),-.38,.31,4.25],
		['02-foi',Vector3(-16.65,0,13.43),.10,.20,3.54],
		['03-odaie',Vector3(-9.65,0,11.29),-.98,.25,3.10],
		['04-stavilar',Vector3(1.04,0,5.48),.04,.34,4.1],
		['05-convoi',Vector3(-18.04,0,-5.7),1.15,.25,4.9],
		['06-vatra',Vector3(16.2,0,-10.65),-.15,.19,4.1],
		['07-cumpana',Vector3(16.5,0,-6.15),.19,.25,5.1],
		['08-stuf-uscat',Vector3(9.30,0,13.05),-.13,.62,5.29],
		['09-stuf-inundat',Vector3(9.30,0,13.05),-.13,.62,5.29],
		['10-trecere-reparata',Vector3(1.00,0,4.35),-.10,.37,4.35],
		['11-vedere',Vector3(-9.7,0,5.4),.15,.42,5.45],
		['12-vama',Vector3(-16.76,0,-11.35),.05,.21,4.45],
		['13-fantana',Vector3(21.3,0,17.15),-1.6,.24,4.1],
	]:
		if view[0]=='08-stuf-uscat':
			journey.data.bells.events.merge({'copper.sluice':0,'copper.convoy':0,'copper.forge':0},true)
			valley.region.restore(journey.data)
		if view[0]=='09-stuf-inundat':
			journey.data.bells.events.merge({'copper.sluice':1,'copper.convoy':1,'copper.forge':1},true)
			valley.region.restore(journey.data)
		valley.hero.position=view[1]
		valley.yaw=view[2]
		valley.pitch=view[3]
		valley.zoom=view[4]
		valley._update_camera(1)
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		check(shot.save_png(folder.path_join(view[0]+'.png'))==OK,'capture '+view[0])
	for shot in [['14-rada','Rada, păstrătoarea răbojurilor','copper.toll'],['15-oana','Oana din stuf','copper.shelter']]:
		valley.hero.position=valley.region.point(shot[2])
		valley.conversation.begin(valley,shot[1],shot[2])
		check(is_instance_valid(valley.conversation.actor),'frame '+shot[1])
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join(shot[0]+'.png'))==OK,'capture '+shot[0])
		valley.conversation.finish(valley)
