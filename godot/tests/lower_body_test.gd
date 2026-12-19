extends SceneTree

const Traveler = preload("res://traveler.gd")
const Journey = preload("res://journey.gd")
const EXCURSIONS := [
	[Vector3.FORWARD,1.65,.85], [Vector3.FORWARD,3.85,1.1],
	[Vector3.FORWARD,6.55,1.0], [Vector3(.7071068,0,-.7071068),3.85,.45],
	[Vector3.RIGHT,3.85,.38], [Vector3.LEFT,3.85,.52],
	[Vector3.RIGHT,3.85,.30], [Vector3.LEFT,3.85,.30],
	[Vector3.BACK,3.85,.32], [Vector3.FORWARD,3.85,.44],
	[Vector3.ZERO,0.0,.62], [Vector3.RIGHT,1.65,.25], [Vector3.ZERO,0.0,.65],
]

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func height(point: Vector3) -> float:
	return .11*point.x-.09*point.z+.018*sin(point.x*3.1+point.z*2.7)

func run() -> void:
	var hero := Traveler.new()
	root.add_child(hero)
	hero.build(Journey.new().data)
	var display := hero.body.get_node("TailoredBody")
	display.set_process(false)
	for rate: int in [30,60,120]:
		check_course(hero,rate,false)
		check_course(hero,rate,true)
	print("Lower body: %d failures" % failures)
	quit(failures)

func check_course(hero: Traveler, rate: int, slope: bool) -> void:
	var dt := 1.0/rate
	hero.terrain_height = height if slope else Callable()
	hero.position = Vector3.ZERO
	hero.rotation.y = PI*.5
	hero.walk(Vector3.ZERO,0.0)
	var leg := Traveler.UPPER_LEG+Traveler.LOWER_LEG
	var prior := [heel(hero,0),heel(hero,1)]
	var velocity := Vector3.ZERO
	var width := 0.0
	var length := 0.0
	var spread := 0.0
	var knee_width := 0.0
	var boot_speed := 0.0
	var plunge := 0.0
	for section in EXCURSIONS:
		var goal: Vector3 = section[0]*section[1]
		for tick in roundi(section[2]*rate):
			velocity = velocity.move_toward(goal,dt*(48.0 if goal.is_zero_approx() else 30.0))
			var target := hero.global_position+velocity*dt
			if slope: target.y = height(target)
			var movement := target-hero.global_position
			hero.global_position = target
			hero.walk(movement,dt)
			var a := heel(hero,0)
			var b := heel(hero,1)
			var gap := hero.global_basis.inverse()*Vector3(a.x-b.x,0,a.z-b.z)
			width = maxf(width,absf(gap.z))
			length = maxf(length,absf(gap.x))
			spread = maxf(spread,gap.length())
			var knee := hero.body.legs[0].to_global(Vector3.DOWN*.5)-hero.body.legs[3].to_global(Vector3.DOWN*.5)
			knee_width = maxf(knee_width,absf((hero.global_basis.inverse()*knee).z))
			boot_speed = maxf(boot_speed,maxf(a.distance_to(prior[0]),b.distance_to(prior[1]))/dt)
			if slope: plunge = maxf(plunge,maxf(height(a)-a.y,height(b)-b.y))
			prior = [a,b]
	print("%d Hz %s: width %.2f / fore %.2f / spread %.2f / knees %.2f leg lengths, peak boot %.2f m/s, penetration %.1f mm"
		% [rate,"slope" if slope else "flat",width/leg,length/leg,spread/leg,knee_width/leg,boot_speed,plunge*1000])
	check(width < .94*leg,"Lateral stride stays within one leg length")
	check(length < 1.29*leg and spread < 1.32*leg,"Transition stride stays near one leg length")
	check(knee_width < .72*leg,"Knees do not splay during the lead change")
	check(boot_speed < 16.0 and plunge < .014,"No single-frame boot jump or heel through slope")
	for side in 2:
		check(hero.feet[side].distance_to(hero._rest_foot(side)) < .15,"Stops close to a neutral base")

func heel(hero: Traveler, side: int) -> Vector3:
	return hero.body.legs[side*3+2].to_global(Vector3(Traveler.HEEL_EDGE,-Traveler.SOLE_HEIGHT,0))
