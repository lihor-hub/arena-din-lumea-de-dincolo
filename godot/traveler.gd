extends Node3D

const Fighter = preload('res://fighter.gd')
const Outfit = preload('res://outfit.gd')
const F = preload('res://form.gd')
const WIDE_STEP := .14
const SOLE_HEIGHT := .074
const HEEL_PITCH := .22
const TOE_SAMPLE := .22

var terrain_height: Callable = Callable()
var _active_terrain: Callable = Callable()
var body := Fighter.new()
var feet: Array[Vector3] = []
var foot_yaw: Array[float] = [0.0,0.0]
var foot_pitch: Array[float] = [0.0,0.0]
var planted_pitch: Array[float] = [0.0,0.0]
var heel_roll: Array[float] = [0.0,0.0]
var next_foot := 0
var swing_foot := -1
var swing_time := 0.0
var swing_duration := .23
var swing_from := Vector3.ZERO
var swing_to := Vector3.ZERO
var swing_yaw := 0.0
var swing_lift := .13
var swing_speed := 0.0
var pelvis_shift := Vector3.ZERO
var closing_step := false
var previous_position := Vector3.ZERO
var previous_yaw := 0.0
var speed := 0.0
var turn := 0.0
var grade := 0.0
var pelvis_height := .87
var time := 0.0
var idle_time := 0.0

func build(data: Dictionary) -> void:
	add_child(body)
	body.build(false)
	body.attacks_enabled = false
	body.scarf.position = Vector3(-.218,.51,0)
	body.scarf.material_override.set_shader_parameter('road',true)
	Outfit.dress(body,data)
	# Carry the sword at the left hip. Keep the guard and hilt exposed.
	body.sword.reparent(body.chest,false)
	body.sword.position = Vector3(.18,.15,-.28)
	body.sword.rotation = Vector3(.16,0,2.52)
	body.sword.get_node('Sword').hide()
	F.taper(body.sword,Vector3.DOWN*.195,Vector3.UP*.075,.027,.033,'342530')
	F.round_part(body.sword,Vector3.DOWN*.177,Vector3(.09,.08,.08),'bb874d')
	F.box(body.sword,Vector3(0,.098,0),Vector3(.245,.035,.077),'bf8c52')
	F.taper(body.sword,Vector3.UP*.115,Vector3.UP*1.04,.061,.033,'462431')
	F.taper(body.sword,Vector3.UP*.115,Vector3.UP*.175,.065,.061,'cc995b')
	F.taper(body.sword,Vector3.UP*.96,Vector3.UP*1.06,.042,.034,'c89048')
	rotation.y = PI/2
	walk(Vector3.ZERO,0)

func walk(displacement: Vector3, dt: float) -> bool:
	time += dt
	var planar := Vector3(displacement.x,0,displacement.z)
	var distance := planar.length()
	var moving := distance > .00001 and dt > 0.0
	var motion := global_position-previous_position
	var external_yaw := absf(angle_difference(previous_yaw,global_rotation.y))
	# Portrait and exploration can reposition the whole rig between calls.
	var repositioned := motion.length() > displacement.length()+.24 or external_yaw > .48
	if feet.is_empty() or repositioned or terrain_height != _active_terrain:
		_active_terrain = terrain_height
		_reset_feet()
	var target_speed := distance/maxf(dt,.001)
	speed = lerpf(speed,target_speed,1.0-exp(-dt*(13.0 if moving else 10.0)))
	if moving:
		var goal := atan2(-planar.z,planar.x)
		var heading := angle_difference(rotation.y,goal)
		rotation.y = wrapf(rotation.y+clampf(heading*(1.0-exp(-dt*12.0)),-dt*9.0,dt*9.0),-PI,PI)
		turn = lerpf(turn,clampf(heading,-.65,.65),1.0-exp(-dt*10.0))
		idle_time = 0.0
	else:
		turn = lerpf(turn,0.0,1.0-exp(-dt*8.0))
		idle_time += dt
	var target_grade := 0.0
	if moving and terrain_height.is_valid():
		var forward := Vector3.RIGHT.rotated(Vector3.UP,rotation.y)
		target_grade = clampf(displacement.y/distance,-.75,.75)*forward.dot(planar/distance)
	grade = lerpf(grade,target_grade,1.0-exp(-dt*9.0))
	var velocity := motion/dt if moving and not repositioned else Vector3.ZERO
	velocity.y = 0.0
	var run := smoothstep(4.0,6.45,speed)
	var step := _advance_feet(velocity,moving,run,dt)
	_pose(run,dt)
	previous_position = global_position
	previous_yaw = global_rotation.y
	return step

func _rest_foot(i: int) -> Vector3:
	var side := 1-2*i
	return to_global(Vector3(side*.082,0,side*WIDE_STEP))

func _grounded(point: Vector3) -> Vector3:
	if terrain_height.is_valid():
		point.y = terrain_height.call(point)
	return point

func _ground_pitch(sole: Vector3, yaw: float) -> float:
	if not terrain_height.is_valid(): return 0.0
	var toe := sole+Vector3.RIGHT.rotated(Vector3.UP,yaw)*TOE_SAMPLE
	return clampf(atan2(_grounded(toe).y-sole.y,TOE_SAMPLE),-.65,.65)

func _reset_feet() -> void:
	feet = [_grounded(_rest_foot(0)),_grounded(_rest_foot(1))]
	for i in 2:
		foot_yaw[i] = global_rotation.y
		planted_pitch[i] = _ground_pitch(feet[i],foot_yaw[i])
		foot_pitch[i] = planted_pitch[i]
		heel_roll[i] = 0.0
	swing_foot = -1
	next_foot = 0
	swing_time = 0.0
	idle_time = 0.0
	pelvis_height = .87
	pelvis_shift = Vector3.ZERO
	speed = 0.0
	turn = 0.0
	grade = 0.0

func _advance_feet(velocity: Vector3, moving: bool, run: float, dt: float) -> bool:
	for i in 2:
		heel_roll[i] = move_toward(heel_roll[i],0.0,dt*3.4)
		foot_pitch[i] = lerpf(foot_pitch[i],planted_pitch[i],1.0-exp(-dt*19.0))
	if swing_foot == -1:
		if moving:
			if speed < 1.6:
				# Lead with the trailing foot when pushing off from rest.
				next_foot = 0 if (feet[0]-feet[1]).dot(velocity) <= 0.0 else 1
			_start_step(next_foot,velocity,run,false)
		else:
			var left := feet[0]-_rest_foot(0)
			var right := feet[1]-_rest_foot(1)
			var first := left.x*left.x+left.z*left.z
			var second := right.x*right.x+right.z*right.z
			if maxf(first,second) > .010:
				_start_step(0 if first > second else 1,Vector3.ZERO,0.0,true)
	if swing_foot == -1: return false
	var i := swing_foot
	# Adjust the airborne foot for a turn or a stop. The other foot never follows the root.
	var pace := 1.0
	if moving:
		var speed_up := clampf(velocity.length()/maxf(swing_speed,1.0),1.0,1.65)
		pace = maxf(speed_up,lerpf(1.0,1.5,smoothstep(.22,.62,absf(turn))))
	swing_time = minf(swing_time+dt*pace,swing_duration)
	var t := swing_time/swing_duration
	var remaining := (swing_duration-swing_time)/pace
	var target := _landing(i,velocity,remaining,run) if moving else _rest_foot(i)
	swing_to = swing_to.lerp(target,1.0-exp(-dt*(24.0 if moving else 36.0)))
	swing_yaw = lerp_angle(swing_yaw,global_rotation.y,1.0-exp(-dt*17.0))
	if t < 1.0: return false
	# Sample the touchdown and toe once. The stance foot stays fixed in world space.
	feet[i] = _grounded(swing_to)
	foot_yaw[i] = swing_yaw
	planted_pitch[i] = _ground_pitch(feet[i],swing_yaw)
	foot_pitch[i] = atan(grade)
	heel_roll[i] = HEEL_PITCH
	next_foot = 1-i
	swing_foot = -1
	return moving and not closing_step

func _start_step(i: int, velocity: Vector3, run: float, settle: bool) -> void:
	swing_foot = i
	swing_time = 0.0
	swing_speed = velocity.length()
	closing_step = settle
	swing_duration = .23 if settle else clampf(lerpf(.82,1.03,run)/maxf(velocity.length(),1.0),.15,.29)
	if not settle and speed < 1.6: swing_duration = minf(swing_duration,.13)
	swing_lift = .074 if settle else lerpf(.14,.25,run)
	swing_from = feet[i]
	swing_to = _landing(i,velocity,swing_duration,run) if not settle else _rest_foot(i)
	swing_yaw = foot_yaw[i]

func _landing(i: int, velocity: Vector3, remaining: float, run: float) -> Vector3:
	var leading := minf(velocity.length()*.11,lerpf(.40,.49,run))
	return _rest_foot(i)+velocity*remaining+velocity.normalized()*leading

func _pose(run: float, dt: float) -> void:
	var effort := smoothstep(.10,3.7,speed)
	var t := swing_time/swing_duration
	var cycle := float(next_foot)*PI
	if swing_foot >= 0: cycle = float(swing_foot)*PI+t*PI
	var counter := cos(cycle)*effort
	var shift := sin(cycle)*effort
	var idle := 1.0-effort
	var breath := sin(time*2.7)*.010
	var foot_positions: Array[Vector3] = []
	var pitches: Array[float] = []
	var slopes: Array[float] = []
	var levels: Array[float] = []
	var yaws: Array[float] = []
	for i in 2:
		var sole := feet[i]
		var yaw := foot_yaw[i]
		var pitch := heel_roll[i]
		var slope := foot_pitch[i]
		var lift := 0.0
		if i == swing_foot:
			sole = _grounded(swing_from.lerp(swing_to,smoothstep(0.0,1.0,t)))
			lift = swing_lift*pow(sin(PI*t),1.3)
			slope = lerpf(slope,atan(grade),t)
			yaw = lerp_angle(yaw,swing_yaw,smoothstep(0.0,1.0,t))
			pitch = lerpf(pitch,-.42,smoothstep(0.0,.22,t))
			pitch = lerpf(pitch,HEEL_PITCH,smoothstep(.22,.86,t))
		var floor_point := to_local(sole)
		levels.append(floor_point.y)
		foot_positions.append(floor_point+Vector3.UP*lift)
		pitches.append(pitch)
		slopes.append(slope)
		yaws.append(angle_difference(global_rotation.y,yaw)+(1-2*i)*.065)
	var hip := Vector3(lerpf(.0,.08,run)*effort,0,.026*shift)
	# Shift toward a trailing plant during abrupt acceleration or a tight turn.
	var balance := Vector3.ZERO
	for foot in foot_positions:
		var reach := Vector3(foot.x-hip.x,0,foot.z-hip.z)
		var correction := reach.normalized()*clampf(reach.length()-.55,0.0,.22)
		if correction.length_squared() > balance.length_squared(): balance = correction
	pelvis_shift = pelvis_shift.lerp(balance,1.0-exp(-dt*27.0))
	hip += pelvis_shift
	var desired_height := .88-.054*run+breath-.027*effort*absf(counter)
	for i in 2:
		var side := 1-2*i
		var offset := foot_positions[i]-Vector3(hip.x,foot_positions[i].y,hip.z+side*.105)
		desired_height = minf(desired_height,.104+foot_positions[i].y+sqrt(maxf(.20,.80*.80-offset.length_squared())))
	pelvis_height = lerpf(pelvis_height,desired_height,1.0-exp(-dt*20.0))
	hip.y = pelvis_height
	body.chest.position = hip
	var slope_lean := .33*grade*effort
	body.chest.rotation = Vector3(.055*shift,-.13*counter+.12*turn,-effort*lerpf(.075,.24,run)-slope_lean)
	var glance := sin(idle_time*.89)*smoothstep(.45,1.8,idle_time)
	var belt := sin(PI*smoothstep(4.2,5.75,fposmod(idle_time,8.9)))*idle
	body.head.rotation = Vector3(-.036*shift,.19*glance-.19*turn+.065*counter,.045*effort+.10*belt+.48*slope_lean)
	body.breeze = lerpf(body.breeze,.08+.65*effort+.42*run,1.0-exp(-dt*5.0))
	body.scarf.rotation = Vector3(.08*counter,.08*turn+.03*sin(time*2.2),.055*effort)
	body.scarf.material_override.set_shader_parameter('breeze',body.breeze)
	for i in 2:
		_pose_leg(i,hip,foot_positions[i],pitches[i],yaws[i],slopes[i],levels[i])
		_pose_arm(i,counter,effort,run,belt)

func _pose_leg(i: int, hip: Vector3, sole: Vector3, pitch: float, yaw: float, slope: float, floor_y: float) -> void:
	var j := i*3
	var side := 1-2*i
	var foot := body.legs[j+2]
	var heading := Basis(Vector3.UP,yaw)
	var terrain_basis := heading*Basis(Vector3.BACK,slope)
	foot.basis = heading*Basis(Vector3.BACK,pitch+slope)
	# Roll on the heel or toe relative to the slope, keeping the contact edge planted.
	var pivot := -.142 if pitch >= 0 else .176
	foot.position = sole+terrain_basis*Vector3(pivot,0,0)-foot.basis*Vector3(pivot,-SOLE_HEIGHT,0)
	var ankle := foot.position+foot.basis*Vector3(-.054,.043,0)
	var thigh := hip+Vector3(-.026,0,side*.105)
	var knee := _joint(thigh,ankle,Vector3(1,0,side*.22),.432,.437)
	F.bone(body.legs[j],knee,thigh)
	F.bone(body.legs[j+1],ankle,knee)
	var shadow := body.shadows[i]
	shadow.position = Vector3(sole.x,floor_y+.004,sole.z)+terrain_basis*Vector3(.03,0,0)
	shadow.basis = terrain_basis.scaled_local(Vector3.ONE*(1.0-minf(.55,(sole.y-floor_y)*1.8)))

func _pose_arm(i: int, counter: float, effort: float, run: float, belt: float) -> void:
	var j := i*3
	var side := 1-2*i
	var shoulder := body.chest.transform*Vector3(-.008,.454,.19*side)
	var swing := counter*side
	var hand := body.chest.transform*Vector3(.058+swing*lerpf(.32,.43,run),-.17+.16*run+.060*absf(swing),(.231+.020*effort)*side)
	if i == 1:
		# The off hand checks the hilt by the belt during the idle glance.
		var hilt := body.chest.transform*(body.sword.position+Vector3(.072,.095,-.025))
		hand = hand.lerp(hilt,belt*.92)
	var elbow := _joint(shoulder,hand,Vector3(-1,-.28,side*.48),.333,.323)
	F.bone(body.arms[j],elbow,shoulder)
	F.bone(body.arms[j+1],hand,elbow)
	body.arms[j+2].position = hand
	body.arms[j+2].rotation = Vector3(.20*side,.06*side,-.23+swing*.42)

static func _joint(a: Vector3, b: Vector3, pole: Vector3, upper: float, lower: float) -> Vector3:
	var axis := b-a
	var length := maxf(.001,axis.length())
	var direction := axis/length
	var along := (upper*upper-lower*lower+length*length)/(2.0*length)
	var bend := sqrt(maxf(0.0,upper*upper-along*along))
	var outward := (pole-direction*direction.dot(pole)).normalized()
	return a+direction*along+outward*bend
