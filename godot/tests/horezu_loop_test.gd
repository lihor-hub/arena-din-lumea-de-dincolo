extends SceneTree

const Game = preload("res://campaign.gd")
const Journey = preload("res://journey.gd")
const Layout = preload("res://horezu/layout.gd")
const DT := 1.0/120.0
const OLD_LINK := [
	Vector2(-19,-31), Vector2(-14.6,-29.4), Vector2(-10.2,-26), Vector2(-6,-24),
	Vector2(-2.7,-21.6), Vector2(.4,-21), Vector2(-.3,-18), Vector2(-.8,-14),
	Vector2(-.4,-12), Vector2(-4.2,-11.2), Vector2(-8.8,-12.1),
]
var game := Game.new()
var world = game.valley
var failures := 0
var ticks := 0
var max_step := 0.0
var min_boom := INF

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> bool:
	if not value:
		printerr("FAIL ",label)
		failures+=1
	return value

func run() -> void:
	game.slot="user://horezu-fixture.json"
	game.free_cursor=true
	game.muted=true
	root.add_child(game)
	world.set_physics_process(false)
	world.set_process(false)
	game.story.data.eve=Journey.Midsummer.STEPS.size()
	game.story.data.q=4
	for q in game.story.data.q:
		var step: Dictionary = Journey.Tale.STEPS[q]
		if step.has("boss"): game.story.data.gold+=25
		if step.has("choices"): game.story.data.choices[str(q)]=0
	check(Journey.valid(game.story.data.duplicate(true)),"valid q=4 fixture")
	game.story.data.x=0.
	game.story.data.z=6.
	game._begin()
	check(world.guardian!=null and world.guardian.position.is_equal_approx(Vector3(-11.68,0,-14.83)),"q=4 Strigoi staging")
	via(Vector2(0,-9.6))
	via(Vector2(-4.2,-11.2))
	follow(Layout.ROAD)
	follow(OLD_LINK)
	var reverse := OLD_LINK.duplicate()
	reverse.reverse()
	follow(reverse)
	reverse=Layout.ROAD.duplicate()
	reverse.reverse()
	follow(reverse)
	follow([Vector2(-12,-12.2),Vector2(-12,-13.5),Vector2(-13.5,-14),Vector2(-14.65,-15.65)])
	follow([Vector2(-13.5,-14),Vector2(-12.5,-13.5),Vector2(-12,-12.2),Vector2(-19,-11.8),Vector2(-26,-16.5)])
	follow(Layout.COURT)
	check(not world.can_walk(Vector3(-12,0,-18.5)),"church body blocks")
	check(not world.can_walk(Vector3(-15.35,0,-14.4)),"cross blocks")
	check(not world.can_walk(Vector3(-19.1,0,-16)),"west fence blocks")
	check(world.can_walk(Vector3(-19.1,0,-18.5)),"west gate open")
	check(not world.ground.clear_view(Vector3(-12,1.4,-18.5)),"church occludes")
	check(world.ground.clear_view(Vector3(-12,5.2,-18.5)),"clear above church")
	for id in ["horezu_pottery","horezu_well"]:
		game._map()
		check(game.mode=="map","atlas opens")
		if not check(game.route_to(id),"atlas route "+id): continue
		var point: Vector3=Journey.SITES[id]
		walk_to(point,id)
		check(world.nearby==id,"interaction proximity "+id)
		game._interact()
		# The last action is R · Repetă: the narrator reads every inspected place.
		var actions := 3 if id=="horezu_pottery" else 2
		check(game.mode=="dialogue" and game.ui.actions.size()==actions,"inspection opens "+id)
		check(game.voice.stream!=null and game.voice.actor==null and game.ui.actions.back()==game.replay_button,"inspection narrated "+id)
		if game.ui.actions.size()==actions: game.ui.actions[actions-2].pressed.emit()
		check(game.mode=="walk" and game.story.data.q==4,"resume without story mutation")
		check(game._save(),"save new site "+id)
		var resumed := Journey.new()
		check(resumed.resume(game.slot),"read save "+id)
		game.story=resumed
		game._begin()
		check(world.hero.position.distance_to(point)<.24,"restore new site "+id)
	# Legacy coordinate covered by the new workshop. Recovery preserves progress and locality.
	var old := Vector3(-30.4,0,-21.45)
	game.story.data.x=old.x
	game.story.data.z=old.z
	game._begin()
	check(world.can_walk(world.hero.position) and world.hero.position.distance_to(old)<=4.0,"local recovery for covered old coordinate")
	check(game.story.data.q==4,"local recovery preserves chapter")
	print("RESULT failures=",failures," ticks=",ticks," maximum_y_step=",max_step," minimum_boom=",min_boom)
	game.queue_free()
	await process_frame
	quit(int(failures!=0))

func follow(points: Array) -> void:
	for point: Vector2 in points: via(point)

func via(p: Vector2) -> void:
	var point := Vector3(p.x,0,p.y)
	if world.hero.position.distance_to(point)<.19: return
	if check(world.plot(point,true),"plot "+str(p)):
		walk_to(point,str(p))

func walk_to(point: Vector3,label: String) -> void:
	var elapsed := 0
	while world.hero.position.distance_to(point)>.18 and elapsed<6500 and not world.route.is_empty():
		world._process(DT)
		var old_y: float=world.hero.position.y
		world._physics_process(DT)
		max_step=maxf(max_step,absf(old_y-world.hero.position.y))
		min_boom=minf(min_boom,world.boom_length)
		elapsed+=1
	ticks+=elapsed
	check(world.hero.position.distance_to(point)<.46,"arrive "+label+" at "+str(world.hero.position))
