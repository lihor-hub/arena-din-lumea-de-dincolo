extends SceneTree

# Run from a private imported project. Pass a capture folder after -- for staged views.
const Journey = preload('res://journey.gd')
const Valley = preload('res://valley.gd')
const OUTSIDE := ['square', 'mill', 'bridge', 'shrine', 'gate', 'pass', 'lodge']
const HOUSES := ['toader', 'forge', 'manor']
var journey := Journey.new()
var valley := Valley.new()
var failures := 0
var checks := 0
var folder := ''

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func shot(key: String) -> void:
	if folder.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(key+'.png'))==OK, 'Capture '+key)

func view(key: String, origin: Vector3, focus: Vector3) -> void:
	valley.lens.position = origin
	valley.lens.look_at(focus)
	await shot(key)

func walk_to(destination: Vector3) -> bool:
	if not valley.plot(destination): return false
	for tick in 480:
		valley._physics_process(1.0/120.0)
		if valley.route.is_empty(): return valley.hero.position.distance_to(destination)<.40
	return false

func run() -> void:
	if not OS.get_cmdline_user_args().is_empty(): folder=OS.get_cmdline_user_args()[0]
	root.add_child(valley)
	valley.set_process(false)
	valley.set_physics_process(false)
	valley.build(journey)
	valley.hero.position = Journey.SITES.square
	await view('00-sanziene', Vector3(3.0,2.95,10.4), Vector3(-2,1.05,2.95))
	journey.data.eve=Journey.Midsummer.STEPS.size()
	valley.set_task(journey)
	valley.marker.hide()
	var village: Vector3 = Journey.SITES.square
	for id in OUTSIDE:
		valley.hero.position = village
		check(valley.plot(valley.ground.surface(Journey.SITES[id])), 'Outdoor route to '+id)
	valley.active=true
	for crossing in [['bridge', Vector3(0,0,-12.1)], ['gate', Vector3(0,0,-49.75)]]:
		valley.hero.position=Journey.SITES[crossing[0]]+Vector3.BACK*3.1
		check(walk_to(crossing[1]),'Walk clear through '+crossing[0])
	valley.active=false
	for id in HOUSES:
		valley.hero.position = village
		check(valley.plot(valley.doors[id]), 'Door route to '+id)
		valley.hero.position = valley.doors[id]
		check(valley.entrance()==id, 'Enter '+id)
		valley.enter(id)
		for key in valley.objects:
			check(valley.plot(valley.objects[key]), 'Interior approach '+id+'/'+key)
		await shot('interior-'+id)
		valley.leave(journey)
		check(valley.hero.position.is_equal_approx(valley.doors[id]), 'Return from '+id)
	valley.hero.position = Vector3(1,0,6.6)
	await view('01-square', Vector3(3.0,2.95,10.4), Vector3(-2,1.05,2.95))
	valley.hero.position = Vector3(-4.8,0,1.3)
	await view('02-toader', Vector3(-2.1,2.33,4.90), Vector3(-6,1.33,-2.5))
	valley.hero.position = Vector3(6.7,0,2)
	await view('03-forge', Vector3(5.1,2.44,6.3), Vector3(7.7,1.40,-1.7))
	valley.hero.position = Vector3(-18.5,0,1.20)
	await view('04-mill', Vector3(-15.3,2.72,4.35), Vector3(-21.7,1.43,-1.4))
	valley.hero.position = Vector3(0,0,-4.65)
	await view('05-bridge', Vector3(1.7,2.83,-2.5), Vector3(-.9,.75,-8.6))
	valley.hero.position = Vector3(0,0,-46.5)
	await view('06-gate', Vector3(2.4,2.72,-41.8), Vector3(0,1.65,-50.5))
	valley.hero.position = valley.ground.surface(Journey.SITES.sheep)
	valley.yaw=-.73
	valley._update_camera(1)
	await shot('07-plai')
	valley.hero.position = valley.ground.surface(Journey.SITES.lodge)
	await view('08-codru', valley.hero.position+Vector3(-2.3,2.45,3.8), valley.hero.position+Vector3(1.0,1.0,-2.4))
	valley.free()
	print('Valley scenery: %s checks, %s failures' % [checks,failures])
	quit(failures)
