extends SceneTree
## Run with a private XDG_DATA_HOME: godot --headless -s regions/court/world/test_town.gd

const Journey = preload('res://journey.gd')
const World = preload('res://regions/court/world.gd')
const Valley = preload('res://valley.gd')
const Catalog = Journey.Bells
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		push_error('FAIL '+label)
		failures+=1

func run() -> void:
	var journey:=Journey.new()
	var valley:=Valley.new()
	root.add_child(valley)
	valley.set_process(false)
	valley.set_physics_process(false)
	valley.build(journey)
	journey.data.bells={
		'active':true,'tracking':true,'region':'court','floor':'market','anchor':'court.entry',
		'events':{'valley.slate':0},
	}
	journey.data.choices['17']=0
	valley.load_floor(journey,'court.entry')
	var floor_node:=valley.region
	var entry:=floor_node.point('court.entry')
	for id in Catalog.events('court'):
		check(floor_node.sites.has(Catalog.event(id).at),'story site: '+id)
	for link in Catalog.LINKS:
		for endpoint: String in link.doors:
			if endpoint.begins_with('court.'):
				check(floor_node.sites.has(endpoint),'portal anchor: '+endpoint)
	valley.active=true
	for answer in 2:
		journey.data.decisions['15']=answer
		journey.data.bells.events['court.watch']=answer
		journey.data.bells.events['court.verdict']=answer
		floor_node.restore(journey.data)
		var room := floor_node.scenery.get_node('TargulCuZiduri')
		check(room.roofs.size()==6,'all six explorable rooms have independent roofs')
		var paving := room.get_node('Town/Paving') as MeshInstance3D
		var paint := paving.get_active_material(0) as ShaderMaterial
		check(paint and paint.shader==room.Pigment,'paving retains the double-sided pigment finish')
		var shell := room.get_node('Town/TimberAndStone') as MeshInstance3D
		var window := shell.get_active_material(1) as StandardMaterial3D
		check(window and window.emission_enabled,'pigment leaves the church glass emissive')
		check_props(floor_node,'court.watch',answer)
		check_props(floor_node,'court.verdict',answer)
		for id: String in floor_node.sites:
			var point:=floor_node.point(id)
			check(floor_node.can_stand(point) and floor_node.nearest(point)==id,'safe approach: '+id)
			var route:=floor_node.path(entry,point)
			check(not route.is_empty() and route[-1].distance_to(point)<.52,'walk from entry: '+id)
			if route.is_empty(): continue
			var ground_clear := floor_node.can_stand(lerp(route[-1],point,.5))
			for i in range(1,route.size()):
				ground_clear=ground_clear and floor_node.can_stand(lerp(route[i-1],route[i],.5))
			check(ground_clear,'foot clearance: '+id)
			check(camera_clear(valley,point),'camera orbit: '+id)
		for speaker: String in floor_node.people:
			var p: Vector3 = floor_node.people[speaker].position
			# An actor's own AABB is expected. It must not be embedded in architecture.
			var free := true
			for shape in World.Layout.COLLISION:
				if AABB(shape[0]-shape[1]*.5,shape[1]).grow(.13).has_point(p+Vector3.UP*.82):
					free=false
			check(free,'cast not inside masonry or furniture: '+speaker)
		var service:=floor_node.path(floor_node.point('court.postern'),floor_node.point('court.jail'))
		check(not service.is_empty() and service.size()<10,'jail service door is a shortcut')
		var wash:=floor_node.path(floor_node.point('court.laundry'),Vector3(13,0,-15.08))
		check(not wash.is_empty() and wash.size()<13,'infirmary wash-yard opens directly into the ward')
		check(not floor_node.path(Vector3(-8.40,0,8.52),floor_node.point('court.costea')).is_empty(),
			'jail front door walk-through')
		check(floor_node.can_stand(Vector3(-16.30,0,4.50)), 'service threshold unblocked')
		check(not floor_node.can_stand(Vector3(-14.43,0,9.45)), 'prison grille blocks walking')
		check(not floor_node.clear_view(Vector3(-14.43,1.53,9.45)), 'prison grille blocks clipping')
		valley.hero.position=entry
		for stop: String in ['court.pies','court.witness','court.costea','court.postern','court.passage',
				'court.register','court.belfry','court.laundry','court.beds','court.home','court.copper','court.entry']:
			check(walk_to(valley,stop),'actual Valley walking circuit: '+stop)
		room.update_roofs(Vector3(12,4.3,9),Vector3(11.25,0,7.23))
		check(not room.roofs.Court.visible and room.roofs.Church.visible,'inside cutaway is local')
		room.update_roofs(Vector3(4,4.3,9),Vector3(0,0,9.0))
		check(room.roofs.Court.visible and room.roofs.Church.visible,'street view retains roofs')
	journey.data.bells.events['court.verdict']=2
	floor_node.restore(journey.data)
	check_props(floor_node,'court.verdict',2)
	valley.free()
	print('Court town: %d checks, %d failures' % [checks,failures])
	quit(int(failures>0))

func check_props(floor_node: Node3D, id: String, answer: int) -> void:
	var visible: Array = floor_node.layout_state[0].filter(func(prop): return prop.size()>=4 and prop[3]==id)
	check(not visible.is_empty(),'props survive floor restore: %s (%d)' % [id,answer])
	for prop: Array in visible:
		check(prop.size()==5 and prop[4]==answer,'only selected props appear: '+id)

func walk_to(valley: Node3D, site: String) -> bool:
	if not valley.plot(valley.region.point(site)): return false
	for tick in 2400:
		valley._physics_process(1.0/120.0)
		if valley.route.is_empty(): return valley.nearby==site
	return false

func camera_clear(valley: Node3D, at: Vector3) -> bool:
	valley.hero.position=at
	for pitch: float in [-.10,.29,.93]:
		for direction in 16:
			valley.pitch=pitch
			valley.yaw=TAU*direction/16
			valley.zoom=5.2 if pitch==.29 else 9.0
			valley._update_camera(1)
			if not valley.region.clear_view(valley.lens.position): return false
	return true
