extends Node3D

const Fighter = preload("res://fighter.gd")
const Form = preload("res://form.gd")
const Contact = preload("res://physics/steel_contact.gd")

const CLAW := 12
const GRAB := 13
const CLAW_TIME := Vector3(.50,.19,.68)
const GRAB_TIME := Vector3(.78,.23,.96)
const CLAW_RANGE := 1.22
const GRAB_RANGE := 1.65
const CORNER_GAP := 2.26
const CORNER_OPENING := .65
const CLAW_DAMAGE := 16
const GRAB_DAMAGE := 24
const DRAIN := 18.0
const DIGITS := 3
const DIGIT_RADIUS := .041
const REST := Vector3(.32,.98,.18)
const OTHER_REST := Vector3(.19,1.00,-.20)
const NEUTRAL_WRIST := Basis(Vector3.BACK,deg_to_rad(-33))

var foe: Fighter
var hero: Fighter
var action := 0
var clock := 0.0
var spent := false
var drained := false
var cooldown := .35
var stalk_clock := 0.0
var corner_opening := CORNER_OPENING
var anchor := Vector3.ZERO
var live := Vector2(-1,-1)
var claw_tell: Node3D
var grab_tell: Node3D
var hands: Array[Node3D] = []
var fingers: Array[Node3D] = []
var lengths: Array[float] = []
var previous: Array[Vector3] = []
var current: Array[Vector3] = []

func setup(owner_rig: Fighter, target: Fighter) -> void:
	foe = owner_rig
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	foe.pose_override = pose_targets
	foe.walk_speed = 1.62
	claw_tell = _ground_trace(false)
	grab_tell = _ground_trace(true)
	for i in 2:
		_make_hand(foe.arms[i*3+2] as MeshInstance3D)
	reset()

func _make_hand(glove: MeshInstance3D) -> void:
	glove.mesh = null
	for stud in glove.get_children():
		stud.hide()
	var hand := Node3D.new()
	glove.add_child(hand)
	hands.append(hand)
	Form.round_part(hand,Vector3(.020,0,0),Vector3(.144,.108,.142),"aab6ab")
	Form.round_part(hand,Vector3(-.052,0,0),Vector3(.090,.114,.133),"595166")
	for i in DIGITS:
		var digit := Node3D.new()
		hand.add_child(digit)
		digit.position = Vector3(.047,0,(i-1)*.043)
		var length := .187-absf(i-1)*.024
		fingers.append(digit)
		lengths.append(length)
		var nail := Vector3(length*.73,-.009,0)
		Form.taper(digit,Vector3.ZERO,nail,.028,.017,"b8c2b5")
		Form.taper(digit,nail,Vector3(length,0,0),.017,.006,"ece4cd")
	var thumb := Vector3(.042,-.030,.064)
	Form.taper(hand,Vector3(-.008,-.020,.038),thumb,.034,.023,"919e90")
	Form.taper(hand,thumb,Vector3(.084,-.056,.080),.023,.012,"b8c2b5")

func _ground_trace(grab: bool) -> Node3D:
	var trace := Node3D.new()
	add_child(trace)
	for i in (2 if grab else 3):
		var z := .45+i*(.29 if grab else .15)
		var start := Vector3(.16 if grab else .38+i*.09,0,z)
		var kink := Vector3(.98 if grab else .74+i*.09,0,z+.055)
		var tip := Vector3(1.38 if grab else 1.08+i*.06,0,z-.035)
		var core := "b6a5cb" if grab else "ba919c"
		var rim := "dbcee5" if grab else "e5bcb4"
		Form.taper(trace,start,kink,.008,.040,core,true)
		Form.taper(trace,kink,tip,.040,.006,rim,true)
		Form.taper(trace,kink+Vector3(-.052,0,.03),kink+Vector3(.028,0,.135),.023,.003,core,true)
	return trace

func _notification(what: int) -> void:
	if not is_instance_valid(claw_tell):
		return
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_DISABLED:
		live = Vector2(-1,-1)
		claw_tell.hide()
		grab_tell.hide()
	elif (what == NOTIFICATION_UNPAUSED or what == NOTIFICATION_ENABLED) and can_process():
		_show_tell()

func reset() -> void:
	cancel()
	cooldown = .35
	stalk_clock = 0.0
	corner_opening = CORNER_OPENING
	anchor = Vector3.ZERO

func cancel() -> void:
	action = 0
	clock = 0.0
	spent = false
	drained = false
	live = Vector2(-1,-1)
	cooldown = maxf(cooldown,.23)
	previous.clear()
	current.clear()
	claw_tell.hide()
	grab_tell.hide()
	_shape_hands()

func opponent(dt: float) -> Vector3i:
	if action != 0 or foe.state != "ready":
		return Vector3i.ZERO
	cooldown = maxf(0.0,cooldown-dt)
	var gap := foe.position.x-hero.position.x
	var at_wall := hero.position.x < -Fighter.ARENA_EDGE+.86
	if not at_wall:
		corner_opening = CORNER_OPENING
	elif corner_opening > 0.0:
		# Open an inward exit, then approach with a claw the player can parry.
		if gap < CORNER_GAP and foe.position.x < Fighter.ARENA_EDGE-.05:
			return Vector3i(1,0,0)
		corner_opening = maxf(0.0,corner_opening-dt)
		return Vector3i.ZERO
	if cooldown > 0.0:
		return Vector3i.ZERO
	if gap <= CLAW_RANGE:
		return Vector3i(0,CLAW,0)
	if not at_wall and gap <= GRAB_RANGE:
		return Vector3i(0,GRAB,0)
	stalk_clock = fposmod(stalk_clock+dt,.91)
	return Vector3i(-1,0,0) if gap < 2.15 or stalk_clock < .69 else Vector3i.ZERO

func timing() -> Vector3:
	return CLAW_TIME if action == CLAW else GRAB_TIME

func advance(dt: float, command: int) -> void:
	live = Vector2(-1,-1)
	if action != 0:
		var t := timing()
		var before := clock
		if before >= t.x+t.y+t.z or foe.state != "ready":
			cancel()
			return
		clock += dt
		if not spent and before < t.x+t.y and clock >= t.x:
			live = Vector2(clampf((t.x-before)/dt,0,1),clampf((t.x+t.y-before)/dt,0,1))
		return
	if (command != CLAW and command != GRAB) or foe.state != "ready":
		return
	var gap := foe.position.x-hero.position.x
	if gap > (.10+(CLAW_RANGE if command == CLAW else GRAB_RANGE)):
		return
	action = command
	anchor = foe.global_position
	foe.speed = 0.0
	stalk_clock = 0.0

func status() -> String:
	var t := timing()
	if drained:
		return "Ți-a supt suflul"
	if clock >= t.x+t.y:
		if not spent:
			return "A ratat · Lovește!"
		return "Își adună brațele"
	return "Gheare ridicate · Fă loc!" if action == CLAW else "Se ghemuiește · Pas înapoi!"

func _wind() -> float:
	return smoothstep(0.0,timing().x,clock)

func _drive() -> float:
	var t := timing()
	return smoothstep(t.x,t.x+t.y*.73,clock)

func _recover() -> float:
	var t := timing()
	return smoothstep(t.x+t.y+.13,t.x+t.y+t.z,clock)

func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	if foe.state != "ready":
		foe.support_grip = Vector3.ZERO
		return [hand,lean,dip,shift]
	var stride := sin(foe.travel*TAU/Fighter.STRIDE_LENGTH)*minf(.085,absf(foe.speed)*.06)
	var palm := REST+Vector3(stride,0,0)
	var other := OTHER_REST-Vector3(stride,0,0)
	lean += .30
	dip += .105
	if action != 0:
		var wind := _wind()
		var drive := _drive()
		var recover := _recover()
		var fixed_x := (anchor.x-foe.global_position.x)*foe.facing
		var reach := Vector3(fixed_x,0,0)
		if action == CLAW:
			palm = palm.lerp(Vector3(.09,1.59,.34),wind)
			palm = palm.lerp(Vector3(1.04,1.13,-.045)+reach,drive).lerp(REST,recover)
			other = other.lerp(Vector3(-.10,.99,-.25),wind*(1.0-recover))
			lean += (-.32*wind+.50*drive)*(1.0-recover)
			shift += (-.056*wind+.18*drive)*(1.0-recover)
		else:
			var clasp := smoothstep(timing().x+.09,timing().x+.21,clock)
			palm = palm.lerp(Vector3(.18,1.05,.44),wind)
			other = other.lerp(Vector3(.24,.99,-.39),wind)
			palm = palm.lerp(Vector3(1.47,.96,lerpf(.32,.095,clasp))+reach,drive).lerp(REST,recover)
			other = other.lerp(Vector3(1.39,.90,lerpf(-.30,-.095,clasp))+reach,drive).lerp(OTHER_REST,recover)
			var slump := smoothstep(timing().x+timing().y,timing().x+timing().y+.16,clock)*(1.0-recover)
			palm += Vector3(-.23,-.27,.05)*slump
			other += Vector3(-.19,-.25,-.065)*slump
			lean += (.15*wind+.34*drive)*(1.0-recover)
			dip += (.12*wind+.07*drive)*(1.0-recover)
			shift += (-.12*wind+.40*drive)*(1.0-recover)
	# Fighter solves both elbows against these two grips before gathering hurt capsules.
	foe.support_grip = NEUTRAL_WRIST.inverse()*(other-palm)
	return [palm,lean,dip,shift]

func _shape_hands() -> void:
	var wind := _wind() if action else 0.0
	var drive := _drive() if action else 0.0
	var settle := _recover() if action else 0.0
	for i in hands.size():
		var side := 1-i*2
		var pitch := -.73
		var yaw := -.20*side
		var bend := -.59
		if action == CLAW and i == 0:
			pitch = lerpf(lerpf(pitch,1.12,wind),-.54,drive)
			yaw = lerpf(lerpf(yaw,-.45,wind),.33,drive)
			bend = lerpf(bend,-.06,wind)
		elif action == GRAB:
			var close := smoothstep(GRAB_TIME.x+.09,GRAB_TIME.x+.20,clock)
			pitch = lerpf(lerpf(pitch,.51,wind),.14,drive)
			yaw = lerpf(lerpf(yaw,-.55*side,wind),.36*side,drive)
			bend = lerpf(lerpf(bend,-.03,wind),-1.10,close)
		var turn := Vector3(0,lerpf(yaw,-.20*side,settle),lerpf(pitch,-.73,settle))
		hands[i].global_basis = foe.global_basis*Basis.from_euler(turn)
		for j in DIGITS:
			var digit := fingers[i*DIGITS+j]
			digit.rotation = Vector3(0,(j-1)*-.21,lerpf(bend,-.59,settle))

func _show_tell() -> void:
	var showing_tell := action != 0 and clock < timing().x+timing().y
	claw_tell.visible = action == CLAW and showing_tell
	grab_tell.visible = action == GRAB and showing_tell
	if showing_tell:
		var trace := claw_tell if action == CLAW else grab_tell
		trace.global_position = anchor+Vector3.UP*.055
		trace.scale.x = foe.facing

func contact(_dt: float) -> Dictionary:
	_show_tell()
	_shape_hands()
	if action == 0:
		return {}
	previous.assign(current)
	current.clear()
	for i in (DIGITS if action == CLAW else fingers.size()):
		var digit := fingers[i]
		current.append(digit.global_position)
		current.append(digit.to_global(Vector3(lengths[i],0,0)))
	if live.x < 0:
		return {}

	var first: Dictionary = {}
	for i in range(0,current.size(),2):
		var a: Array[Vector3] = [previous[i].lerp(current[i],live.x),previous[i+1].lerp(current[i+1],live.x)]
		var b: Array[Vector3] = [previous[i].lerp(current[i],live.y),previous[i+1].lerp(current[i+1],live.y)]
		var hit := Contact.flight(a,b,hero,DIGIT_RADIUS,.034,live)
		if hit and (first.is_empty() or hit.fraction < first.fraction or
				(hit.fraction == first.fraction and hit.guard and not first.guard)):
			first = hit
	if first.is_empty():
		return {}
	spent = true
	first.damage = CLAW_DAMAGE if action == CLAW else GRAB_DAMAGE
	# Resolve HP, steel and ward through Duel. A warded or intercepted hand cannot steal breath.
	if action == GRAB and not first.guard and hero.ward_left <= 0.0:
		drained = hero.stamina > 0.0
		first.drain = DRAIN
	return first
