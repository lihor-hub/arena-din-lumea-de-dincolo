extends Node3D

const Fighter = preload("res://fighter.gd")
const Form = preload("res://form.gd")
const Contact = preload("res://physics/steel_contact.gd")

const DROP := 12
const SWEEP := 13
const DROP_TIME := Vector3(.95,.29,1.20)
const SWEEP_TIME := Vector3(.83,.35,1.04)
const DROP_RANGE := 1.59
const SWEEP_RANGE := 2.11
const REST := Vector3(.49,1.18,.18)
const HEAD_BASE := .89
const HEAD_END := 1.06
const HEAD_RADIUS := .126

var foe: Fighter
var hero: Fighter
var action := 0
var clock := 0.0
var cooldown := .42
var spent := false
var window := Vector2(-1,-1)
var weapon := Node3D.new()
var drop_tell := Node3D.new()
var sweep_tell := Node3D.new()
var head_span: Array[Vector3] = []

func setup(rival: Fighter, target: Fighter) -> void:
	foe = rival
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	foe.pose_override = pose_targets
	foe.arms[2].add_child(weapon)
	_make_buzdugan()
	add_child(drop_tell)
	for side: float in [-1.0,1.0]:
		Form.box(drop_tell,Vector3(1.28,.050,side*.32),Vector3(.66,.016,.049),"f4b77a",true)
		Form.box(drop_tell,Vector3(1.60,.050,side*.22),Vector3(.051,.016,.22),"f4b77a",true)
	add_child(sweep_tell)
	for i in 4:
		var a := Vector3(1.40+i*.15,.050,.17+(i-1.6)**2*.075)
		var b := Vector3(1.55+i*.15,.050,.17+(i-.60)**2*.075)
		Form.taper(sweep_tell,a,b,.025,.025,"ffc66e",true)
		Form.taper(sweep_tell,a*Vector3(1,1,-1),b*Vector3(1,1,-1),.025,.025,"ffc66e",true)
	reset()

func _make_buzdugan() -> void:
	Form.taper(weapon,Vector3.DOWN*.45,Vector3.UP*.83,.051,.041,"75442d")
	for i in 16:
		var y := -.41+i*.039
		Form.taper(weapon,Vector3.UP*y,Vector3.UP*(y+.019),.057,.053,"492923")
	Form.round_part(weapon,Vector3.DOWN*.44,Vector3(.13,.105,.13),"c9864b")
	for y: float in [.24,.72,.81]:
		Form.taper(weapon,Vector3.UP*y,Vector3.UP*(y+.062),.059,.063,"ce9356")
	Form.taper(weapon,Vector3.UP*.79,Vector3.UP*1.126,.076,.073,"5b3e31")
	Form.round_part(weapon,Vector3.UP*1.116,Vector3(.139,.102,.139),"cf9858")
	for i in 6:
		var flange := Node3D.new()
		weapon.add_child(flange)
		flange.rotation.y = TAU*i/6.0
		Form.taper(flange,Vector3(.051,.84,0),Vector3(.097,.94,0),.045,.047,"c7864d")
		Form.taper(flange,Vector3(.097,.94,0),Vector3(.068,1.085,0),.047,.031,"e1ac68")

func reset() -> void:
	cancel()
	cooldown = .42

func cancel() -> void:
	action = 0
	clock = 0.0
	spent = false
	window = Vector2(-1,-1)
	head_span.clear()
	drop_tell.hide()
	sweep_tell.hide()

func opponent(dt: float) -> Vector3i:
	if action or foe.state != "ready": return Vector3i.ZERO
	var gap := foe.position.x-hero.position.x
	cooldown = maxf(0.0,cooldown-dt)
	if hero.position.x < -Fighter.ARENA_EDGE+.47 and gap < 1.81:
		return Vector3i(1,0,0)
	if cooldown > 0.0: return Vector3i.ZERO
	if gap <= DROP_RANGE: return Vector3i(0,DROP,0)
	if gap <= SWEEP_RANGE: return Vector3i(0,SWEEP,0)
	return Vector3i(-1,0,0)

func timing() -> Vector3:
	return DROP_TIME if action == DROP else SWEEP_TIME

func advance(dt: float, command: int) -> void:
	window = Vector2(-1,-1)
	if foe.state != "ready":
		cancel()
		return
	if action == 0:
		if command not in [DROP,SWEEP]: return
		var reach := DROP_RANGE if command == DROP else SWEEP_RANGE
		if foe.position.x-hero.position.x > reach+.025: return
		action = command
		cooldown = .20 if foe.hp*2 <= foe.max_hp else .32
		foe.speed = 0.0
		drop_tell.global_transform = foe.global_transform
		sweep_tell.global_transform = foe.global_transform
		return
	var t := timing()
	var before := clock
	clock += dt
	if clock >= t.x+t.y+t.z:
		cancel()
	elif not spent and before < t.x+t.y and clock >= t.x:
		window = Vector2(clampf((t.x-before)/dt,0,1),clampf((t.x+t.y-before)/dt,0,1))

func status() -> String:
	var t := timing()
	if clock >= t.x+t.y: return "Ridică buzduganul de pe piatră" if action == DROP else "Își oprește avântul · Acum!"
	return "Buzdugan sus · Fă loc" if action == DROP else "Mătură cu buzduganul · Ieși din arc"

func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	if foe.state != "ready": return [hand,lean,dip,shift]
	if action == 0: return [REST,lean-.07,dip+.035,shift]
	var t := timing()
	var wind := smoothstep(0.0,t.x*.79,clock)
	var drive := smoothstep(t.x,t.x+t.y*.68,clock)
	var lift := smoothstep(t.x+t.y+.31,t.x+t.y+t.z,clock)
	var load := Vector3(.23,1.72,.21) if action == DROP else Vector3(.31,1.13,.42)
	var reach := Vector3(.66,.87,.10) if action == DROP else Vector3(.93,1.07,-.09)
	var palm := REST.lerp(load,wind).lerp(reach,drive).lerp(REST,lift)
	var weight := 1.0-lift
	return [palm,lean+(.57*drive-.27*wind)*weight,dip+(.25*drive+.05*wind)*weight,shift+(.18*drive-.11*wind)*weight]

func _direction(palm: Vector3) -> Vector3:
	var t := timing()
	var wind := smoothstep(0.0,t.x*.79,clock)
	var drive := smoothstep(t.x,t.x+t.y*.91,clock)
	var lift := smoothstep(t.x+t.y+.31,t.x+t.y+t.z,clock)
	var rest := Vector3(.54,.84,.05).normalized()
	if action == DROP:
		var raised := lerpf(deg_to_rad(57),deg_to_rad(133),wind)
		var floor_angle := asin(clampf((.13-palm.y)/(1.13-_short_grip()),-.94,0.0))
		var angle := lerpf(raised,floor_angle,drive)
		var planted := Vector3(cos(angle),sin(angle),.05).normalized()
		return planted.slerp(rest,lift)
	if action == SWEEP:
		var yaw := lerpf(1.83,-1.34,drive)
		var arc := Vector3(cos(yaw),lerpf(.18,-.21,drive),sin(yaw)).normalized()
		return rest.slerp(arc,wind).slerp(rest,lift)
	return rest

func _short_grip() -> float:
	if action != DROP: return 0.0
	var slide := smoothstep(0.0,DROP_TIME.x*.79,clock)
	var release := smoothstep(DROP_TIME.x+DROP_TIME.y+.31,DROP_TIME.x+DROP_TIME.y+DROP_TIME.z,clock)
	return .20*slide*(1.0-release)

func _brace(palm: Vector3, direction: Vector3, wield: Basis) -> void:
	# Solve the rear arm from the actual haft line after the lead hand IK.
	var shoulder := foe.chest.transform*Vector3(-.07,.464,-.14)
	var grip := palm-direction*.28
	var elbow := Form.hinge(shoulder,grip,Fighter.ARM_LINK,Vector3(.06,-1,-.55))
	Form.bone(foe.arms[3],elbow,shoulder)
	Form.bone(foe.arms[4],grip,elbow)
	foe.arms[5].position = grip
	foe.arms[5].basis = wield.scaled(Vector3(.169,.173,.155))

func contact(_dt: float) -> Dictionary:
	var palm := foe.arms[2].position
	var direction := _direction(palm)
	var wield := Basis(Quaternion(Vector3.UP,direction))
	weapon.global_transform = foe.global_transform*Transform3D(wield,palm-direction*_short_grip())
	if foe.state == "ready": _brace(palm,direction,wield)
	drop_tell.visible = action == DROP and clock < DROP_TIME.x+DROP_TIME.y
	sweep_tell.visible = action == SWEEP and clock < SWEEP_TIME.x+SWEEP_TIME.y
	if action == 0: return {}
	var previous := head_span
	head_span = [weapon.to_global(Vector3.UP*HEAD_BASE),weapon.to_global(Vector3.UP*HEAD_END)]
	if window.x < 0.0 or previous.is_empty(): return {}
	var hit := Contact.flight(_at(previous,window.x),_at(previous,window.y),hero,HEAD_RADIUS,.034,window)
	if hit:
		spent = true
		hit.damage = 32 if action == DROP else 28
	return hit

func _at(previous: Array[Vector3], f: float) -> Array[Vector3]:
	return [previous[0].lerp(head_span[0],f),previous[1].lerp(head_span[1],f)]
