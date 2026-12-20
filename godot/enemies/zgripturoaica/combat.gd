extends Node3D
## Zgripțuroaica commits to a low pass or strikes from a planted back foot.

const Fighter = preload('res://fighter.gd')
const Bird = preload('res://enemies/zgripturoaica/bird.gd')
const Form = preload('res://form.gd')
const Steel = preload('res://physics/steel_contact.gd')

const SWOOP := 12
const RAKE := 13
const SWOOP_TIME := Vector3(.78,.40,1.08)
const RAKE_TIME := Vector3(.54,.24,.84)
const DIVE_CONTACT := .22
const TOUCHDOWN := .135
const CLEARANCE := 1.17
const LANDING_GAP := 1.22
const CLIFF_MARGIN := .92
const CORNER_GAP := 2.67
const TALON_RADIUS := .065
const BLADE_RADIUS := .034

var foe: Fighter
var hero: Fighter
var bird: Bird
var action := 0
var clock := 0.0
var pause := .44
var spent := false
var braked := false
var flared := false
var flare_at := 0.0
var launch_x := 0.0
var landing_x := 0.0
var strike_x := 0.0
var interrupt_height := 0.0
var hit_window := Vector2(-1,-1)
var warning: Node3D
var swoop_marks: Node3D
var rake_marks: Node3D
var scuffs: Node3D
var shadow: MeshInstance3D
var prior: Array[Vector3] = []

func setup(owner_rig: Fighter, target: Fighter) -> void:
	foe = owner_rig
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	foe.chest.get_node('BestiaryOutfit').hide()
	foe.chest.get_node('Doublet').hide()
	for limb in foe.legs+foe.arms+foe.shadows:
		limb.hide()
	bird = Bird.new()
	foe.add_child(bird)
	# The head joint stays posed while the stock render children remain hidden.
	for part: Node3D in foe.head.get_children():
		part.hide()
	bird.build(foe.chest,foe.head)
	foe.pose_override = pose_targets
	warning = Node3D.new()
	add_child(warning)
	swoop_marks = Node3D.new()
	rake_marks = Node3D.new()
	warning.add_child(swoop_marks)
	warning.add_child(rake_marks)
	for z in [-.27,.27]:
		var apex := Vector3(-.25,0,z)
		Form.taper(swoop_marks,apex,Vector3(.09,0,z-.12),.018,.013,'ffcc74',true)
		Form.taper(swoop_marks,apex,Vector3(.09,0,z+.12),.018,.013,'ffcc74',true)
		Form.taper(swoop_marks,Vector3(.10,0,z),Vector3(.63,0,z),.014,.008,'e8a65b',true)
	for i in 3:
		var z := (i-1)*.118
		Form.taper(rake_marks,Vector3(.34,0,z),Vector3(-.28,0,z+.12),.017,.010,'ffcf87',true)
	scuffs = Node3D.new()
	add_child(scuffs)
	for i in 3:
		var z := (i-1)*.16
		Form.taper(scuffs,Vector3(.26,0,z),Vector3(-.20,0,z+.06),.026,.009,'c9a477',true)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.48,.93)
	shadow = Form.mesh(self,plane,Vector3.ZERO,'201a29',true)
	shadow.material_override = preload('res://footprint.tres')
	reset()

func reset() -> void:
	cancel()
	launch_x = 0.0
	landing_x = 0.0
	strike_x = 0.0
	foe.position.y = 0.0
	interrupt_height = 0.0
	pause = .44
	shadow.global_position = Vector3(1.87,.008,0)
	shadow.scale = Vector3.ONE

func cancel() -> void:
	action = 0
	clock = 0.0
	spent = false
	braked = false
	flared = false
	flare_at = 0.0
	hit_window = Vector2(-1,-1)
	prior.clear()
	warning.hide()
	scuffs.hide()

func opponent(dt: float) -> Vector3i:
	if action != 0 or foe.state != 'ready': return Vector3i.ZERO
	pause = maxf(0.0,pause-dt)
	if pause > 0.0: return Vector3i.ZERO
	var gap := foe.position.x-hero.position.x
	if hero.position.x < -Fighter.ARENA_EDGE+CLIFF_MARGIN and gap < CORNER_GAP:
		return Vector3i(1,0,0)
	if gap <= 1.53: return Vector3i(0,RAKE,0)
	if gap >= 2.11 and gap <= 3.34: return Vector3i(0,SWOOP,0)
	return Vector3i(-1,0,0)

func advance(dt: float, command: int) -> void:
	hit_window = Vector2(-1,-1)
	if action == 0:
		foe.position.y = move_toward(foe.position.y,0.0,dt*2.7)
		commit(command)
		return
	var t := timing()
	if foe.state != 'ready' or clock >= t.x+t.y+t.z:
		cancel()
		return
	var before := clock
	clock += dt
	if action == SWOOP:
		var requested := lerpf(launch_x,landing_x,smoothstep(t.x,t.x+t.y,clock))
		var limit := hero.position.x+CLEARANCE
		# A blocked path stays stopped even if the hero backs away after landing.
		if not braked:
			foe.position.x = minf(foe.position.x,maxf(requested,limit))
			if requested < limit-.002:
				braked = true
				# Early obstruction leaves the talons folded above the lane.
				flared = before < t.x+DIVE_CONTACT
				flare_at = clock
		var rise := smoothstep(t.x-.29,t.x,clock)
		var drop := smoothstep(t.x+.11,t.x+t.y+.055,clock)
		foe.position.y = .79*rise*(1.0-drop)
	foe.speed = 0.0
	var open := t.x+(DIVE_CONTACT if action == SWOOP else 0.0)
	var close := t.x+t.y
	if not spent and not flared and before < close and clock >= open:
		hit_window = Vector2(clampf((open-before)/dt,0,1),clampf((close-before)/dt,0,1))

func commit(command: int) -> void:
	if foe.state != 'ready' or foe.position.y > .001: return
	var gap := foe.position.x-hero.position.x
	if command == SWOOP and gap >= 2.02 and gap <= 3.43:
		launch_x = foe.position.x
		strike_x = hero.position.x
		landing_x = strike_x+LANDING_GAP
	elif command == RAKE and gap <= 1.62 and hero.position.x >= -Fighter.ARENA_EDGE+CLIFF_MARGIN:
		launch_x = foe.position.x
		landing_x = launch_x
		strike_x = launch_x-1.10
	else:
		return
	action = command
	foe.speed = 0.0
	warning.global_position = Vector3(strike_x,.018,foe.global_position.z)
	pause = .34

func timing() -> Vector3:
	return SWOOP_TIME if action == SWOOP else RAKE_TIME

func status() -> String:
	var t := timing()
	if clock >= t.x+t.y:
		if action == RAKE: return 'Își strânge gheara'
		return 'Aterizează' if clock < t.x+t.y+TOUCHDOWN else 'La pământ · Lovește!'
	if flared: return 'Își frânează zborul'
	if action == SWOOP:
		return 'Își ridică aripile · Ferește-te!' if clock < t.x else 'Se năpustește cu ghearele'
	return 'Își ridică gheara · Fă loc!'

# Body, wings and toes are posed before either combatant resolves contact.
func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	var spread := .19
	var beat := .03*sin(foe.breath*5.0)
	var crouch := .08
	var pitch := 0.0
	var gape := 0.0
	var reach := Vector2.ZERO
	var fallen := 0.0
	if foe.state in ['dead','won']:
		var settle := smoothstep(0.0,.38,foe.clock)
		foe.position.y = interrupt_height*(1.0-settle)
		fallen = smoothstep(0.0,.65,foe.clock) if foe.state == 'dead' else 0.0
		spread += fallen*.44
		crouch += fallen*.75
	elif action != 0:
		var t := timing()
		var wind := smoothstep(0.0,t.x,clock)
		var fold := smoothstep(t.x+t.y+.15,t.x+t.y+t.z,clock)
		if action == SWOOP:
			var launch := smoothstep(t.x-.14,t.x+.13,clock)
			var brake := smoothstep(t.x+.20,t.x+t.y,clock)
			spread += .79*wind*(1.0-fold)
			var flare := smoothstep(flare_at,flare_at+.105,clock) if flared else 0.0
			beat += (-1.10*wind*(1.0-launch)+.54*launch-.97*brake-.36*flare)*(1.0-fold)
			crouch += (.30*wind-.20*launch+.57*brake)*(1.0-fold)
			pitch = (-.11*wind+.25*launch)*(1.0-fold)
			gape = wind*(1.0-launch)
			var plant := smoothstep(t.x+t.y-.008,t.x+t.y+TOUCHDOWN,clock)
			var drive := smoothstep(t.x+.13,t.x+.34,clock)*(1.0-plant)
			reach = Vector2(.99,.88)*drive*(1.0-.90*flare)
			lean += (.28*launch+.41*brake)*(1.0-fold)
		else:
			var jab := smoothstep(t.x,t.x+t.y*.64,clock)
			spread += .32*wind*(1.0-fold)
			beat += (.30*wind+.27*jab)*(1.0-fold)
			crouch += (.25*wind+.27*jab)*(1.0-fold)
			pitch = .32*wind*(1.0-jab)
			var plant := smoothstep(t.x+t.y,t.x+t.y+.18,clock)
			reach.x = (.30*wind+.85*jab)*(1.0-plant)
			lean += (-.13*wind+.34*jab)*(1.0-fold)
	if foe.state not in ['dead','won']: interrupt_height = foe.position.y
	var stride := foe.travel/Fighter.STRIDE_LENGTH*TAU
	var walk := clampf(absf(foe.speed)/foe.walk_speed,0,1)
	bird.pose(spread,beat,crouch,pitch,gape,reach,stride,walk,fallen)
	shadow.global_position = Vector3(foe.global_position.x,.008,foe.global_position.z)
	shadow.scale = Vector3.ONE*(1.0-.39*foe.position.y)
	# Keep the blade arm capsule at the visible breast and wing root.
	return [Vector3(.22,1.25,.25),lean,dip+.24*crouch,shift]

func contact(_dt: float) -> Dictionary:
	if action == 0: return {}
	var t := timing()
	warning.visible = clock < t.x+t.y and not flared
	swoop_marks.visible = action == SWOOP
	rake_marks.visible = action == RAKE
	scuffs.visible = action == SWOOP and clock >= t.x+t.y+TOUCHDOWN and clock < t.x+t.y+.35
	scuffs.global_position = Vector3(foe.global_position.x,.014,foe.global_position.z)
	var current: Array[Vector3] = []
	for i in 2:
		current.append_array([bird.balls[i].global_position,bird.hooks[i].global_position])
	if prior.is_empty(): prior = current
	var hit := {}
	if hit_window.x >= 0.0:
		for i in range(0 if action == SWOOP else 1,2):
			var a := i*2
			var start: Array[Vector3] = [prior[a].lerp(current[a],hit_window.x),
				prior[a+1].lerp(current[a+1],hit_window.x)]
			var end: Array[Vector3] = [prior[a].lerp(current[a],hit_window.y),
				prior[a+1].lerp(current[a+1],hit_window.y)]
			var foot_hit := Steel.flight(start,end,hero,TALON_RADIUS,BLADE_RADIUS,hit_window)
			if foot_hit and (hit.is_empty() or foot_hit.fraction < hit.fraction):
				hit = foot_hit
	prior = current
	if hit:
		spent = true
		hit.damage = 26 if action == SWOOP else 18
	return hit
