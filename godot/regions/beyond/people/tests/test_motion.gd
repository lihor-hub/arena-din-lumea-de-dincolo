extends SceneTree
## Run after import in a private copy: godot --headless -s regions/beyond/people/tests/test_motion.gd

const Traveler = preload('res://traveler.gd')
const Journey = preload('res://journey.gd')
const Folk = preload('res://folk.gd')
const Tailor = preload('res://tailor.gd')
const DT := 1.0/60.0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func _run() -> void:
	var hero := Traveler.new()
	root.add_child(hero)
	hero.build(Journey.new().data)
	for rate in [30,60,120]:
		_gait(hero,rate,false)
		_gait(hero,rate,true)
	_faces_and_feet()
	print('People motion: %d failures' % failures)
	quit(1 if failures else 0)

func _floor(point: Vector3, slope: bool) -> float:
	return (.19*point.x-.13*point.z) if slope else 0.0

func _gait(hero: Traveler, rate: int, slope: bool) -> void:
	hero.position = Vector3.ZERO
	hero.rotation.y = PI/2
	hero.terrain_height = _floor.bind(slope)
	hero.walk(Vector3.ZERO,0)
	var dt := 1.0/rate
	var contacts := 0
	var flat_poses := 0
	var min_clearance := INF
	var max_supported_drift := 0.0
	var arm_error := 0.0
	var settling_clearance := INF
	var previous_feet := hero.feet.duplicate()
	for frame in 7*rate:
		var seconds := frame*dt
		var step := Vector3.RIGHT*1.65*dt
		if seconds >= 2.0: step = Vector3.FORWARD*4.5*dt
		if seconds >= 4.5: step = Vector3.ZERO
		var destination := hero.position+step
		destination.y = _floor(destination,slope)
		step = destination-hero.position
		hero.position = destination
		var first_brake := frame == int(4.5*rate)
		var airborne: float = hero.stride_lifts.max() if first_brake else 0.0
		if hero.walk(step,dt): contacts += 1
		if airborne > .018:
			check(hero.swing_foot >= 0 and is_equal_approx(hero.swing_start_lift,airborne),
				'The higher boot finishes its swing after abrupt braking')
		for i in 2:
			var boot := hero.body.legs[i*3+2]
			var heel := boot.to_global(Vector3(hero.HEEL_EDGE,-hero.SOLE_HEIGHT,0))
			var toe := boot.to_global(Vector3(hero.TOE_EDGE,-hero.SOLE_HEIGHT,0))
			var low := minf(heel.y-_floor(heel,slope),toe.y-_floor(toe,slope))
			min_clearance = minf(min_clearance,low)
			if seconds > 6.5: settling_clearance = minf(settling_clearance,low)
			var phase := hero._stride_phase(i)
			var support: float = hero.stance_fraction[i]
			if seconds > .7 and seconds < 1.9 and phase > support*.28 and phase < support*.52:
				flat_poses += 1
				check(absf(heel.y-_floor(heel,slope)) < .009 and absf(toe.y-_floor(toe,slope)) < .009,
					'Heel and toe stay on the ground through midstance')
			if hero.stride_cycle >= 0.0 and phase > .1 and phase < support-.04:
				max_supported_drift = maxf(max_supported_drift,hero.feet[i].distance_to(previous_feet[i]))
			var upper_error := absf(hero.body.arms[i*3].scale.y-.333)
			var lower_error := absf(hero.body.arms[i*3+1].scale.y-.323)
			arm_error = maxf(arm_error,maxf(upper_error,lower_error))
		previous_feet.assign(hero.feet)
	check(contacts >= 10 and flat_poses > 5,'Walk-to-run sequence produces contacts and midstance samples')
	check(min_clearance > -.012,'Heel/toe samples stay above terrain through turn and braking')
	check(absf(settling_clearance) < .008,'Settled stance after stop')
	check(max_supported_drift < .007,'Existing support anchor stays fixed')
	check(arm_error < .004,'Traveler keeps arm lengths on starts, turns and stops')
	print('Travel %d Hz slope=%s, contacts=%d, midstance=%d, lowest=%.1f mm, support drift=%.1f mm, arm error=%.1f mm'
		% [rate,slope,contacts,flat_poses,min_clearance*1000,max_supported_drift*1000,arm_error*1000])

func _faces_and_feet() -> void:
	var max_field := 0.0
	var grounded_poses := 0
	for role in ['ilinca','luca','hermit','watch','child','bells_zmeu','bells_fartat','bells_nefartat']:
		var actor := Folk.new()
		root.add_child(actor)
		actor.build(role)
		Tailor.fit(actor)
		actor.set_process(false)
		actor.react(true)
		actor.speak(true)
		actor.speech_open = 1.0
		var peak_blink := 0.0
		for frame in 360:
			actor._process(DT)
			peak_blink = maxf(peak_blink,actor.eyelids.get_blend_shape_value(0))
			for i in actor.ankles.size():
				var heel := actor.soles[i*2].global_position
				var toe := actor.soles[i*2+1].global_position
				if actor.body.position.y <= .012:
					max_field = maxf(max_field,absf(heel.y-toe.y))
					grounded_poses += 1
		check(peak_blink > .95,'Lids close over the eye for '+role)
		check(actor.face_skin.get_blend_shape_value(0) > .95,'Speech envelope opens the jaw for '+role)
		actor.speech_open = 0.0
		actor._process(DT)
		check(is_zero_approx(actor.face_skin.get_blend_shape_value(0)),'Recorded silence closes the jaw for '+role)
		actor.speech_open = -1.0
		actor.speak(false)
		actor._process(.24)
		check(not actor.teeth.visible and is_zero_approx(actor.face_skin.get_blend_shape_value(0)),
			'Jaw and enamel rest after speech for '+role)
		_check_reach(actor)
		actor.free()
	check(max_field < .006,'Grounded ankle keeps heel and toe within 6 mm of the same plane')
	print('Folk %d grounded heel/toe samples, max difference %.1f mm, 8 face and elbow tests'
		% [grounded_poses,max_field*1000])

func _check_reach(actor: Node3D) -> void:
	var upper: Node3D = actor.arms[0]
	var elbow: Node3D = actor.elbows[0]
	var wrist: Node3D = actor.wrists[0]
	var initial := upper.position
	var scale_factor: float = actor.body.scale.y
	for target in [initial,initial+Vector3.DOWN*2.0,initial+Vector3.RIGHT*2.0]:
		actor._reach_hand(0,target,Basis.IDENTITY,Vector3.DOWN)
		check(elbow.basis.is_finite() and wrist.basis.is_finite(),'Coincident or collinear hand target keeps a finite pose')
		check(absf(upper.global_position.distance_to(elbow.global_position)+elbow.position.y*scale_factor)<.001,
			'Upper sleeve length stays fixed')
		check(absf(elbow.global_position.distance_to(wrist.global_position)+wrist.position.y*scale_factor)<.001,
			'Forearm length stays fixed')
