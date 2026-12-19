extends Node3D

const Fighter = preload('res://fighter.gd')
const Outfit = preload('res://outfit.gd')
const F = preload('res://form.gd')
const Limb = preload('res://motion/limb.gd')
const Rig = preload('res://rig.gd')
const STEP_WIDTH := .113
const SOLE_HEIGHT := .074
const HEEL_PITCH := .22
const TOE_OFF := -.33
const HEEL_EDGE := -.139
const TOE_EDGE := .162
const SOLE_HALF_WIDTH := .083
const CARRY_POSITION := Vector3(.18,.15,-.28)
const CARRY_ANGLES := Vector3(.16,0,2.52)
const UPPER_LEG := .432
const LOWER_LEG := .437

var terrain_height: Callable = Callable()
var _active_terrain: Callable = Callable()
var body := Fighter.new()
var feet: Array[Vector3] = []
var foot_yaw: Array[float] = [0.0,0.0]
var foot_pitch: Array[float] = [0.0,0.0]
var planted_pitch: Array[float] = [0.0,0.0]
var planted_roll: Array[float] = [0.0,0.0]
var planted_rise: Array[float] = [0.0,0.0]
var heel_roll: Array[float] = [0.0,0.0]
var next_foot := 0
var swing_foot := -1
var swing_time := 0.0
var swing_duration := .23
var swing_from := Vector3.ZERO
var swing_to := Vector3.ZERO
var swing_yaw := 0.0
var swing_start_pitch := 0.0
var swing_start_lift := 0.0
var swing_lift := .13
var swing_speed := 0.0
var pelvis_shift := Vector3.ZERO
var closing_step := false
var previous_position := Vector3.ZERO
var previous_yaw := 0.0
var speed := 0.0
var gait_weight := 0.0
var stride_twist := Vector2.ZERO
var previous_velocity := Vector3.ZERO
var acceleration := Vector3.ZERO
var yaw_rate := 0.0
var brake_lifts: Array[float] = [0.0,0.0]
var turn := 0.0
var grade := 0.0
var stride_cycle := -1.0
var stride_period := .65
var stride_velocity := Vector3.ZERO
var stance_fraction: Array[float] = [.60,.60]
var stride_boots: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var stride_lifts: Array[float] = [0.0,0.0]
var stride_pitches: Array[float] = [0.0,0.0]
var stride_yaws: Array[float] = [0.0,0.0]
var double_support := 0.0
var pelvis_height := .87
var time := 0.0
var idle_time := 0.0

func build(data: Dictionary) -> void:
	add_child(body)
	body.build(false)
	body.attacks_enabled = false
	Outfit.dress(body,data)
	# Carry the sword at the left hip. Keep the guard and hilt exposed.
	body.sword.reparent(body.chest,false)
	body.sword.position = CARRY_POSITION
	body.sword.rotation = CARRY_ANGLES
	body.sword.get_node('Sword').hide()
	F.taper(body.sword,Vector3.DOWN*.195,Vector3.UP*.075,.027,.033,'342530')
	F.round_part(body.sword,Vector3.DOWN*.177,Vector3(.09,.08,.08),'bb874d')
	F.box(body.sword,Vector3(0,.098,0),Vector3(.245,.035,.077),'bf8c52')
	F.taper(body.sword,Vector3.UP*.115,Vector3.UP*1.04,.061,.033,'462431')
	F.taper(body.sword,Vector3.UP*.115,Vector3.UP*.175,.065,.061,'cc995b')
	F.taper(body.sword,Vector3.UP*.96,Vector3.UP*1.06,.042,.034,'c89048')
	Outfit.carry(body,int(data.get('arm',0)))
	Rig.enable_travel_draw(body)
	rotation.y = PI/2
	walk(Vector3.ZERO,0)

func walk(displacement: Vector3, dt: float) -> bool:
	return _walk(displacement,dt,false,0.0)

## Animate caller-applied world displacement while aiming at a world yaw in radians.
## Like walk(), this returns a footfall and leaves the traveler's position to its caller.
func combat_walk(delta: Vector3, dt: float, facing: float) -> bool:
	return _walk(delta,dt,true,facing)

func _walk(displacement: Vector3, dt: float, combat: bool, facing: float) -> bool:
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
	# The world owns acceleration and collision. Animate the displacement it accepted.
	var velocity := planar/dt if moving else Vector3.ZERO
	var target_speed := velocity.length()
	speed = lerpf(speed,target_speed,1.0-exp(-dt*(13.0 if moving else 10.0)))
	var impulse := (velocity-previous_velocity)/dt if dt>0.0 and not repositioned else Vector3.ZERO
	acceleration = acceleration.lerp(impulse.limit_length(32.0),1.0-exp(-dt*9.0))
	previous_velocity = velocity
	var yaw_step := 0.0
	if moving or combat:
		var goal := facing if combat else atan2(-planar.z,planar.x)
		var heading := angle_difference(global_rotation.y,goal)
		var yaw_limit := lerpf(8.0,5.5,smoothstep(2.55,6.55,speed)) if not combat else 8.0
		yaw_step = clampf(heading*(1.0-exp(-dt*11.0)),-dt*yaw_limit,dt*yaw_limit)
		rotate_y(yaw_step)
		turn = lerpf(turn,clampf(heading,-.65,.65),1.0-exp(-dt*10.0))
		idle_time = 0.0
	else:
		turn = lerpf(turn,0.0,1.0-exp(-dt*8.0))
		idle_time += dt
	if combat and not moving: idle_time += dt
	var target_grade := 0.0
	if moving and terrain_height.is_valid():
		var forward := Vector3.RIGHT.rotated(Vector3.UP,rotation.y)
		target_grade = clampf(displacement.y/distance,-.75,.75)*forward.dot(planar/distance)
	grade = lerpf(grade,target_grade,1.0-exp(-dt*9.0))
	yaw_rate = lerpf(yaw_rate,yaw_step/maxf(dt,.001),1.0-exp(-dt*10.0))
	var run := smoothstep(2.85,6.55,speed) * (.28 if combat else 1.0)
	var traveling := not combat and moving and (speed>.77 or stride_cycle >= 0.0)
	var step: bool
	if traveling:
		step=_advance_stride(velocity,dt)
	else:
		if stride_cycle >= 0.0:
			_brake_stride()
		step=_advance_feet(velocity,moving,run,combat,dt)
	_pose(run,combat,dt)
	previous_position = global_position
	previous_yaw = global_rotation.y
	return step

func _rest_foot(i: int) -> Vector3:
	var side := 1-2*i
	return to_global(Vector3(side*.064,0,side*STEP_WIDTH))

func _grounded(point: Vector3) -> Vector3:
	if terrain_height.is_valid():
		point.y = terrain_height.call(point)
	return point

func _sample_plant(i: int) -> void:
	var slope := _terrain_plane(i,feet[i],foot_yaw[i])
	planted_pitch[i] = slope.x
	planted_roll[i] = slope.y
	planted_rise[i] = slope.z

func _terrain_plane(i: int, sole: Vector3, yaw: float) -> Vector3:
	if not terrain_height.is_valid(): return Vector3.ZERO
	var toes := Basis(Vector3.UP,yaw+(1-2*i)*.065)
	var width := toes.z*SOLE_HALF_WIDTH
	var fore := _grounded(sole+toes.x*TOE_EDGE).y-_grounded(sole+toes.x*HEEL_EDGE).y
	var crossfall := _grounded(sole+width).y-_grounded(sole-width).y
	var pitch := clampf(atan2(fore,TOE_EDGE-HEEL_EDGE),-.65,.65)
	var roll := clampf(-atan2(crossfall,2.0*SOLE_HALF_WIDTH),-.46,.46)
	var plane := toes*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
	var rise := 0.0
	# Lift the rigid outsole over crests that protrude above the fitted contact plane.
	for x in [HEEL_EDGE,0.0,TOE_EDGE]:
		for z in [-SOLE_HALF_WIDTH,SOLE_HALF_WIDTH]:
			var edge := sole+plane*Vector3(x,0,z)
			rise = maxf(rise,_grounded(edge).y-edge.y)
	return Vector3(pitch,roll,rise)

func _reset_feet() -> void:
	feet = [_grounded(_rest_foot(0)),_grounded(_rest_foot(1))]
	for i in 2:
		foot_yaw[i] = global_rotation.y
		_sample_plant(i)
		foot_pitch[i] = planted_pitch[i]
		heel_roll[i] = 0.0
	swing_foot = -1
	next_foot = 0
	swing_time = 0.0
	stride_cycle = -1.0
	double_support = 0.0
	idle_time = 0.0
	pelvis_height = .87
	pelvis_shift = Vector3.ZERO
	gait_weight = 0.0
	stride_twist = Vector2.ZERO
	previous_velocity = Vector3.ZERO
	acceleration = Vector3.ZERO
	yaw_rate = 0.0
	brake_lifts.assign([0.0,0.0])
	speed = 0.0
	turn = 0.0
	grade = 0.0

func _stride_phase(i: int) -> float:
	return fposmod(stride_cycle+i*.5,1.0)

func _stride_planted(i: int) -> bool:
	return _stride_phase(i)<stance_fraction[i]

# One phase clock for walking and running. Changing support time blends double
# support into flight while the footfall clock keeps advancing through the transition.
func _cadence() -> float:
	if speed <= 1.65: return lerpf(94.0,120.0,speed/1.65)
	if speed <= 2.55: return lerpf(120.0,148.0,(speed-1.65)/.90)
	if speed <= 4.50: return lerpf(148.0,184.0,(speed-2.55)/1.95)
	return minf(213.0,184.0+(speed-4.50)*12.0)

func _stance_time() -> float:
	return lerpf(.61,.30,smoothstep(1.95,4.50,speed))-.02*smoothstep(4.50,6.55,speed)

func _advance_stride(velocity: Vector3, dt: float) -> bool:
	stride_velocity=velocity
	stride_period=120.0/_cadence()
	if stride_cycle<0.0:
		var left := Vector2(feet[0].x-global_position.x,feet[0].z-global_position.z).length_squared()
		var right := Vector2(feet[1].x-global_position.x,feet[1].z-global_position.z).length_squared()
		var lead := 0 if left<=right else 1
		stride_cycle=.12+lead*.5
		if minf(left,right)>.52*.52: stride_cycle+=.22
		stance_fraction.assign([_stance_time(),_stance_time()])
		# The first plant was made at rest. Release it before the incoming
		# displacement pulls the hips down to keep the rear ankle in reach.
		var ahead := (feet[lead]-global_position).dot(velocity.normalized())
		var room := maxf(0.0,.43+ahead)
		stance_fraction[lead]=minf(stance_fraction[lead],_stride_phase(lead)+room/(velocity.length()*stride_period))
		swing_foot=-1
		double_support=0.0
	var old := stride_cycle
	stride_cycle=fposmod(stride_cycle+dt/stride_period,1.0)
	var landed:=false
	for i in 2:
		var phase:=_stride_phase(i)
		if phase<fposmod(old+i*.5,1.0):
			stance_fraction[i]=_stance_time()
			feet[i]=_grounded(_stride_landing(i,-phase*stride_period))
			foot_yaw[i]=_landing_yaw()
			_sample_plant(i)
			foot_pitch[i]=planted_pitch[i]
			next_foot=1-i
			landed=true
	return landed

func _stride_landing(i: int, remaining: float) -> Vector3:
	var side := 1-2*i
	var offset := Vector3(side*.064,0,side*STEP_WIDTH).rotated(Vector3.UP,_landing_yaw())
	return global_position+offset+stride_velocity*(remaining+_stance_time()*stride_period*.5)

func _landing_yaw() -> float:
	return global_rotation.y+clampf(yaw_rate*.055,-.26,.26)

func _brake_stride() -> void:
	var higher := -1
	for i in 2:
		if not _stride_planted(i):
			feet[i] = stride_boots[i]
			foot_yaw[i] = stride_yaws[i]
			_sample_plant(i)
			foot_pitch[i] = planted_pitch[i]
			if higher == -1 or stride_lifts[i] > stride_lifts[higher]: higher = i
		heel_roll[i] = stride_pitches[i]
	stride_cycle = -1.0
	if higher >= 0:
		# Finish the higher airborne boot at a comfortable standing footprint.
		# Set the lower boot down first if both feet were in flight.
		var lower := 1-higher
		brake_lifts[lower] = stride_lifts[lower]
		_start_step(higher,Vector3.ZERO,0.0,false,true)
		swing_start_lift = stride_lifts[higher]
		swing_lift = .032

func _advance_feet(velocity: Vector3, moving: bool, run: float, combat: bool, dt: float) -> bool:
	double_support=maxf(0.0,double_support-dt)
	var heading := Vector3.RIGHT.rotated(Vector3.UP,global_rotation.y)
	var forward := velocity.dot(heading)
	for i in 2:
		var push := 0.0
		if swing_foot == 1-i and forward > 1.0:
			var behind := -(feet[i]-global_position).dot(heading)
			push = -.25*smoothstep(.15,.43,behind)*smoothstep(.42,.93,swing_time/swing_duration)
		heel_roll[i] = move_toward(heel_roll[i],push,dt*4.6)
	if swing_foot == -1:
		if moving:
			if double_support > 0.0: return false
			if speed < 1.6:
				# Lead with the trailing foot when pushing off from rest.
				next_foot = 0 if (feet[0]-feet[1]).dot(velocity) <= 0.0 else 1
			var local_velocity := velocity.rotated(Vector3.UP,-global_rotation.y)
			if combat and absf(local_velocity.z)>absf(local_velocity.x)*1.3:
				var lead := 0 if local_velocity.z>0 else 1
				var side := 1-2*lead
				var span := absf(feet[0].rotated(Vector3.UP,-global_rotation.y).z
					-feet[1].rotated(Vector3.UP,-global_rotation.y).z)
				if span < STEP_WIDTH*2.7 and side*local_velocity.z > 0: next_foot=lead
			_start_step(next_foot,velocity,run,combat,false)
		else:
			var left := feet[0]-_rest_foot(0)
			var right := feet[1]-_rest_foot(1)
			var first := left.x*left.x+left.z*left.z + .083*absf(angle_difference(foot_yaw[0],global_rotation.y))
			var second := right.x*right.x+right.z*right.z + .083*absf(angle_difference(foot_yaw[1],global_rotation.y))
			if maxf(first,second) > .019:
				_start_step(0 if first > second else 1,Vector3.ZERO,0.0,combat,true)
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
	var target := _landing(i,velocity,remaining,run,combat) if moving else _rest_foot(i)
	swing_to = swing_to.lerp(target,1.0-exp(-dt*(24.0 if moving else 36.0)))
	swing_yaw = lerp_angle(swing_yaw,global_rotation.y,1.0-exp(-dt*17.0))
	if t < 1.0: return false
	# Sample the touchdown and toe once. The stance foot stays fixed in world space.
	feet[i] = _grounded(swing_to)
	foot_yaw[i] = swing_yaw
	_sample_plant(i)
	foot_pitch[i] = planted_pitch[i]
	heel_roll[i] = 0.0 if closing_step else (.08 if combat else HEEL_PITCH)
	next_foot = 1-i
	swing_foot = -1
	double_support = lerpf(.043,.008,run)
	return moving and not closing_step

func _start_step(i: int, velocity: Vector3, run: float, combat: bool, settle: bool) -> void:
	swing_foot = i
	swing_time = 0.0
	swing_speed = velocity.length()
	closing_step = settle
	swing_duration = .22 if settle else clampf(lerpf(.65,.94,run)/maxf(velocity.length(),1.0),.135,.27)
	if not settle and speed < 1.6: swing_duration = minf(swing_duration,.16)
	swing_lift = .064 if settle else lerpf(.114,.205,run)
	swing_from = feet[i]
	swing_to = _landing(i,velocity,swing_duration,run,combat) if not settle else _rest_foot(i)
	swing_yaw = foot_yaw[i]
	swing_start_pitch = heel_roll[i]
	swing_start_lift = 0.0

func _landing(i: int, velocity: Vector3, remaining: float, run: float, combat: bool) -> Vector3:
	var yaw := global_rotation.y
	var side := 1-2*i
	var leading := minf(velocity.length()*.064,lerpf(.25,.36,run))
	var ahead := (velocity.normalized()*leading).rotated(Vector3.UP,-yaw)
	ahead.x += side*.064
	ahead.z = side*maxf(.068,STEP_WIDTH+side*ahead.z)
	if combat: ahead.x=clampf(ahead.x,-.27,.31)
	return global_position+velocity*remaining+ahead.rotated(Vector3.UP,yaw)

func _pose(run: float, combat: bool, dt: float) -> void:
	var target_weight := smoothstep(.10,3.7,speed)
	gait_weight = lerpf(gait_weight,target_weight,1.0-exp(-dt*(12.0 if target_weight>gait_weight else 7.0)))
	var effort := gait_weight
	var t := swing_time/swing_duration
	var cycle := float(next_foot)*PI
	if swing_foot >= 0: cycle = float(swing_foot)*PI+t*PI
	# Swing the arm opposite the leg that is reaching its next plant.
	if stride_cycle>=0.0: cycle=PI+stride_cycle*TAU
	stride_twist = stride_twist.lerp(Vector2(cos(cycle),sin(cycle))*effort,1.0-exp(-dt*24.0))
	var counter := stride_twist.x
	var shift := stride_twist.y
	var impulse := acceleration.rotated(Vector3.UP,-global_rotation.y)
	var bank := clampf(impulse.z*.007+speed*yaw_rate*.005,-.13,.13)
	var lean := clampf(impulse.x*.006,-.10,.13)
	var idle := 1.0-effort
	var expansion := sin(time*2.12)
	var breath := expansion*.003*(1.0-.65*effort)
	var foot_positions: Array[Vector3] = []
	var pitches: Array[float] = []
	var slopes: Array[Vector2] = []
	var levels: Array[float] = []
	var yaws: Array[float] = []
	for i in 2:
		var sole := feet[i]
		var yaw := foot_yaw[i]
		var pitch := heel_roll[i]
		var lift := brake_lifts[i]
		brake_lifts[i] = move_toward(brake_lifts[i],0.0,dt*1.65)
		var planted := lift <= 0.0
		if stride_cycle>=0.0:
			var phase:=_stride_phase(i)
			var support:=stance_fraction[i]
			if phase>=support:
				planted = false
				var flight:=(phase-support)/(1.0-support)
				var remaining:=(1.0-phase)*stride_period
				# Ease from toe-off, then meet the predicted landing with zero relative speed.
				var recovery:=smoothstep(0.0,1.0,pow(flight,.76))
				var swing_point:=feet[i].lerp(_stride_landing(i,remaining),recovery)
				var offset:=Vector2(swing_point.x-global_position.x,swing_point.z-global_position.z)
				offset=offset.limit_length(.655)
				sole=_grounded(global_position+Vector3(offset.x,0,offset.y))
				lift=lerpf(.096,.23,run)*pow(sin(PI*flight),1.1)
				yaw=lerp_angle(yaw,_landing_yaw(),smoothstep(0.0,1.0,flight))
				pitch=lerpf(TOE_OFF,HEEL_PITCH,smoothstep(.08,.91,flight))
			else:
				var plant := phase/support
				pitch = HEEL_PITCH*(1.0-smoothstep(0.0,.23,plant))+TOE_OFF*smoothstep(.58,1.0,plant)
		elif i == swing_foot:
			planted = false
			sole = _grounded(swing_from.lerp(swing_to,smoothstep(0.0,1.0,t)))
			lift = swing_lift*pow(sin(PI*t),1.3)
			lift += swing_start_lift*(1.0-smoothstep(0.0,1.0,t))
			yaw = lerp_angle(yaw,swing_yaw,smoothstep(0.0,1.0,t))
			pitch = lerpf(swing_start_pitch,-.34,smoothstep(0.0,.24,t))
			var landing_pitch := 0.0 if closing_step else (.08 if combat else HEEL_PITCH)
			pitch = lerpf(pitch,landing_pitch,smoothstep(.24,.91,t))
		if stride_cycle >= 0.0:
			stride_boots[i] = sole
			stride_lifts[i] = lift
			stride_pitches[i] = pitch
			stride_yaws[i] = yaw
		var floor_point := to_local(sole)
		levels.append(floor_point.y)
		var plane := Vector3(foot_pitch[i],planted_roll[i],planted_rise[i]) if planted else _terrain_plane(i,sole,yaw)
		foot_positions.append(floor_point+Vector3.UP*(lift+plane.z))
		pitches.append(pitch)
		slopes.append(Vector2(plane.x,plane.y))
		yaws.append(angle_difference(global_rotation.y,yaw)+(1-2*i)*.065)
	var stance := 1-swing_foot if swing_foot >= 0 else next_foot
	if stride_cycle>=0.0:
		if _stride_planted(0) and _stride_planted(1):
			stance=1-next_foot
		else:
			stance=0 if _stride_planted(0) else 1
	var stance_offset := foot_positions[stance].z
	var hip := Vector3(lerpf(.0,.054,run)*effort,0,clampf(stance_offset,-.23,.23)*.16*effort)
	var pelvis_frame := Basis.from_euler(Vector3(.065*shift+bank*.35,.096*counter+.045*turn,-lean*.20))
	var ankles: Array[Vector3] = []
	for i in 2:
		ankles.append(_pose_boot(i,foot_positions[i],pitches[i],yaws[i],slopes[i],levels[i]))
	# Shift toward a trailing plant during abrupt acceleration or a tight turn.
	var balance := Vector3.ZERO
	for foot in ankles:
		var reach := Vector3(foot.x-hip.x,0,foot.z-hip.z)
		var correction := reach.normalized()*clampf(reach.length()-.48,0.0,.24)
		if correction.length_squared() > balance.length_squared(): balance = correction
	pelvis_shift = pelvis_shift.lerp(balance,1.0-exp(-dt*27.0))
	hip += pelvis_shift
	var desired_height := .889-.040*run+breath-.023*effort*absf(counter)-(.024 if combat else 0.0)
	if stride_cycle>=0.0 and not _stride_planted(0) and not _stride_planted(1):
		var flight:=fposmod(stride_cycle,.5)
		var support:=stance_fraction[0 if stride_cycle<.5 else 1]
		var arc:=clampf((flight-support)/maxf(.001,.5-support),0.0,1.0)
		desired_height+=.039*sin(PI*arc)
	var reachable_height := INF
	for i in 2:
		var socket := pelvis_frame*Vector3(-.022,-.007,(1-2*i)*.110)
		var reach := Vector2(ankles[i].x-hip.x-socket.x,ankles[i].z-hip.z-socket.z)
		var radius := UPPER_LEG+LOWER_LEG-.012
		var cap := ankles[i].y-socket.y+sqrt(maxf(.06,radius*radius-reach.length_squared()))
		reachable_height = minf(reachable_height,cap)
	pelvis_height = minf(reachable_height,lerpf(pelvis_height,minf(reachable_height,desired_height),
		1.0-exp(-dt*18.0)))
	hip.y = pelvis_height
	body.chest.position = hip
	var slope_lean := .33*grade*effort
	var sway := .0045*expansion*(1.0-.7*effort)
	body.chest.rotation = Vector3(-.038*shift+bank,-.105*counter+.13*turn,
		-effort*lerpf(.069,.205,run)-slope_lean-lean+sway)
	body.set_meta('tailor_pelvis',Transform3D(pelvis_frame,hip))
	body.set_meta('tailor_breath',expansion*(1.0-.7*effort))
	var glance := sin(idle_time*.89)*smoothstep(.45,1.8,idle_time)
	var belt := sin(PI*smoothstep(4.2,5.75,fposmod(idle_time,8.9)))*idle*(0.0 if combat else 1.0)
	body.head.rotation = Vector3(-.036*shift,.19*glance-.19*turn+.065*counter,.045*effort+.10*belt+.48*slope_lean)
	if body.sword.get_parent() == body.chest:
		body.sword.position = CARRY_POSITION
		body.sword.rotation = CARRY_ANGLES+Vector3(.028*shift,.03*turn,.032*counter+lean*.24)
	for i in 2:
		_pose_leg(i,hip,pelvis_frame,ankles[i])
		_pose_arm(i,counter,effort,run,belt,combat,expansion)

func _pose_boot(i: int, sole: Vector3, pitch: float, yaw: float, slope: Vector2, floor_y: float) -> Vector3:
	var j := i*3
	var foot := body.legs[j+2]
	var heading := Basis(Vector3.UP,yaw)
	var terrain_basis := heading*Basis(Vector3.BACK,slope.x)*Basis(Vector3.RIGHT,slope.y)
	foot.basis = terrain_basis*Basis(Vector3.BACK,pitch)
	# Roll on the heel or toe relative to the slope, keeping the contact edge planted.
	# Front and back limits of the rigid outsole at y=-.074 in the GLB.
	var pivot := HEEL_EDGE if pitch >= 0 else TOE_EDGE
	foot.position = sole+terrain_basis*Vector3(pivot,0,0)-foot.basis*Vector3(pivot,-SOLE_HEIGHT,0)
	var shadow := body.shadows[i]
	shadow.position = Vector3(sole.x,floor_y+.004,sole.z)+terrain_basis*Vector3(.03,0,0)
	shadow.basis = terrain_basis.scaled_local(Vector3.ONE*(1.0-minf(.55,(sole.y-floor_y)*1.8)))
	return foot.position+foot.basis*Vector3(-.054,.043,0)

func _pose_leg(i: int, hip: Vector3, pelvis: Basis, ankle: Vector3) -> void:
	var j := i*3
	var side := 1-2*i
	var thigh := hip+pelvis*Vector3(-.022,-.007,side*.110)
	var knee := Limb.joint(thigh,ankle,pelvis*Vector3(1,0,side*.15),UPPER_LEG,LOWER_LEG)
	F.bone(body.legs[j],knee,thigh)
	F.bone(body.legs[j+1],ankle,knee)

func _pose_arm(i: int, counter: float, effort: float, run: float, belt: float,
		combat: bool, inhale: float) -> void:
	var j := i*3
	var side := 1-2*i
	var shoulder := body.chest.transform*Vector3(-.012,.469+.005*inhale*(1.0-effort),.178*side)
	var swing := counter*side
	var hand_local := Vector3(.054+swing*lerpf(.29,.40,run),-.16+.152*run+.057*absf(swing),
		(.218+.021*effort)*side)
	if combat: hand_local=hand_local.lerp(Vector3(.29,.224,.19*side),.68)
	var hand := body.chest.transform*hand_local
	if i == 1:
		# The off hand checks the hilt by the belt during the idle glance.
		var hilt := body.chest.transform*(body.sword.transform*Vector3(0,-.076,0))
		hand = hand.lerp(hilt,belt*.92)
	var reach := hand-shoulder
	hand = shoulder+reach.limit_length(.333+.323-.003)
	var elbow := Limb.joint(shoulder,hand,Vector3(-1,-.28,side*.48),.333,.323)
	F.bone(body.arms[j],elbow,shoulder)
	F.bone(body.arms[j+1],hand,elbow)
	body.arms[j+2].position = hand
	var familiar := Basis.from_euler(Vector3(.18*side,.06*side,-.16+swing*.34))
	if i == 1 and belt > .0:
		familiar=familiar.slerp((body.chest.basis*body.sword.basis).orthonormalized(),belt*.84)
	body.arms[j+2].basis = familiar
