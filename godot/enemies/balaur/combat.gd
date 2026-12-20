extends Node3D

const Fighter = preload('res://fighter.gd')
const Form = preload('res://form.gd')
const Contact = preload('res://physics/steel_contact.gd')
const Shape = preload('res://enemies/balaur/shape.gd')

const BITE := 12
const BREATH := 13
const BITE_TIME := Vector3(.56,.23,1.03)
const BREATH_TIME := Vector3(.93,.53,1.03)
const BITE_HEADS := [0,2,1]
const BITE_HEIGHTS := [.99,1.20,.69]
const BITE_RADIUS := .090
const FIRE_RADIUS := .145
const BITE_RANGE := 1.61
const BREATH_RANGE := 2.71
const CORNER_SPACE := 2.58
const SETTLE_TIME := .22

var foe: Fighter
var hero: Fighter
var art := Shape.new()
var bite_marks := Node3D.new()
var fire_marks := Node3D.new()
var fire := Node3D.new()
var bite_order := 0
var active_head := -1
var action := 0
var clock := 0.0
var idle := 0.0
var cooldown := .4
var spent := false
var hit_window := Vector2(-1,-1)
var landing := Vector3.ZERO
var launch := Vector3.ZERO
var bite_target := Vector3.ZERO
var old_teeth: Array[Vector3] = []
var settling_head := -1
var settle := 0.0
var recoil_position := Vector3.ZERO
var recoil_angles := Vector3.ZERO
var recoil_jaw := 0.0

func setup(owner_rig: Fighter, target: Fighter) -> void:
	foe = owner_rig
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	art.build(foe)
	foe.pose_override = pose_targets
	_build_cues()
	reset()

func _build_cues() -> void:
	add_child(bite_marks)
	add_child(fire_marks)
	add_child(fire)
	for side in [-1,1]:
		var z: float = side*.34
		for i in 2:
			var x := -.20+i*.27
			Form.taper(bite_marks,Vector3(x,0,z),Vector3(x+.14,0,z*.59),.022,.008,'ffe6b1',true)
	for i in 10:
		var angle := TAU*i/10.0
		var point := Vector3(cos(angle)*.41,0,sin(angle)*.43)
		var next := Vector3(cos(angle+.36)*.43,0,sin(angle+.36)*.46)
		Form.taper(fire_marks,point,next,.025,.013,'ffae5b',true)
	var diameter := Vector3.ONE*FIRE_RADIUS*2.0
	Form.round_part(fire,Vector3.ZERO,diameter,'ffcc62',true)
	Form.round_part(fire,Vector3.LEFT*.092,diameter,'ffb649',true)
	Form.round_part(fire,Vector3(.013,.08,.105),Vector3(.158,.11,.08),'fff0b4',true)
	for i in 3:
		var wing := Vector3(-.04,-.05+i*.05,(i-1)*.056)
		Form.taper(fire,wing,Vector3(-.24+i*.031,.042,(i-1)*.041),.099-i*.015,.005,'ec743c',true)

func reset() -> void:
	cancel()
	active_head = -1
	settling_head = -1
	bite_order = 0
	idle = 0.0
	cooldown = .4
	landing = Vector3.ZERO
	launch = Vector3.ZERO
	bite_target = Vector3.ZERO
	_pose_heads()

func cancel() -> void:
	if active_head >= 0:
		settling_head = active_head
		settle = 0.0
		recoil_position = art.heads[active_head].position
		recoil_angles = art.heads[active_head].rotation
		recoil_jaw = -art.jaws[active_head].rotation.z
	active_head = -1
	action = 0
	clock = 0.0
	spent = false
	hit_window = Vector2(-1,-1)
	old_teeth.clear()
	bite_marks.hide()
	fire_marks.hide()
	fire.hide()
	art.throat.hide()

func opponent(dt: float) -> Vector3i:
	if action != 0 or foe.state != 'ready': return Vector3i.ZERO
	var gap := foe.position.x-hero.position.x
	var at_wall := hero.position.x < -Fighter.ARENA_EDGE+.89
	# At the left wall, leave enough room for an inward step under the arc.
	if at_wall and gap < CORNER_SPACE:
		return Vector3i(1,0,0)
	cooldown = maxf(0.0,cooldown-dt)
	if cooldown > 0.0: return Vector3i.ZERO
	if gap <= BITE_RANGE: return Vector3i(0,BITE,0)
	if gap <= BREATH_RANGE or (at_wall and gap < BREATH_RANGE+.15):
		return Vector3i(0,BREATH,0)
	return Vector3i(-1,0,0)

func timing() -> Vector3:
	return BITE_TIME if action == BITE else BREATH_TIME

func advance(dt: float, command: int) -> void:
	idle += dt
	settle += dt
	hit_window = Vector2(-1,-1)
	if action != 0:
		var t := timing()
		var before := clock
		clock += dt
		if clock >= t.x+t.y+t.z or foe.state != 'ready':
			cancel()
		elif not spent and before < t.x+t.y and clock >= t.x:
			hit_window = Vector2(clampf((t.x-before)/dt,0,1),clampf((t.x+t.y-before)/dt,0,1))
		return
	if command not in [BITE,BREATH] or foe.state != 'ready': return
	var gap := foe.position.x-hero.position.x
	if command == BITE and gap > BITE_RANGE+.09: return
	if command == BREATH and (gap < 1.76 or gap > BREATH_RANGE+.17): return
	action = command
	settling_head = -1
	cooldown = .34
	if action == BITE:
		active_head = BITE_HEADS[bite_order]
		bite_order = (bite_order+1)%BITE_HEADS.size()
		bite_target = hero.global_position+Vector3(.085,BITE_HEIGHTS[active_head],.025)
	else:
		active_head = 1
		landing = hero.global_position+Vector3(0,.60,0)
		launch = foe.global_position+Vector3(-.73,1.66,0)

func status() -> String:
	var t := timing()
	if clock >= t.x+t.y: return 'Capetele rămân jos · Lovește!'
	if action == BITE:
		return ['Capul verde mușcă · Pas înapoi!', 'Capul din mijloc mușcă · Pas înapoi!',
			'Capul roșu mușcă · Pas înapoi!'][active_head]
	return 'Văpaie · Intră pe sub arc!' if clock >= t.x else 'Își adună văpaia · Ferește-te de semn!'

func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	if foe.state in ['won','dead']:
		settle = maxf(settle,foe.clock)
		_pose_heads()
	if foe.state != 'ready': return [hand,lean+.23,dip+.09,shift]
	var t := timing()
	var gather := smoothstep(0.0,t.x,clock)
	var reach := smoothstep(t.x,t.x+t.y*.64,clock)
	var recover := _recovery(t)
	var effort := (1.0-recover) if action else 0.0
	var brace := gather*effort
	return [Vector3(.40,.54-.05*brace,.24),lean+.27+(.22*reach-.27*gather)*effort,
		dip+.16+(.09*reach-.04*gather)*effort,shift+(.085*reach-.071*gather)*effort]

func _recovery(t: Vector3) -> float:
	return smoothstep(t.x+t.y+.33,t.x+t.y+t.z,clock)

func _pose_heads() -> void:
	for i in 3:
		var sway := sin(idle*(2.45+i*.58)+i*2.2)
		var joint: Vector3 = Shape.REST[i]+Vector3(.033*sway,.049*sway,.018*sway)
		var angles := Vector3(0,(i-1)*-.21,.10*sway)
		var opening := .08+.045*sway
		if i == settling_head and settle < SETTLE_TIME:
			var blend := smoothstep(0.0,SETTLE_TIME,settle)
			joint = recoil_position.lerp(joint,blend)
			angles = recoil_angles.lerp(angles,blend)
			opening = lerpf(recoil_jaw,opening,blend)
		if i == active_head:
			var t := timing()
			var load := smoothstep(0.0,t.x*.87,clock)
			var drive := smoothstep(t.x,t.x+t.y*.66,clock)
			var recover := _recovery(t)
			var rest_angles := angles
			if action == BITE:
				angles = angles.lerp(Vector3(0,(i-1)*.36,.40),load).lerp(Vector3(0,(i-1)*.30,-.34),drive)
				var tuck := joint+Vector3(-.34,.27,0)*load
				var tip := Basis.from_euler(angles)*Shape.UPPER_TOOTH
				joint = tuck.lerp(art.to_local(bite_target)-tip,drive).lerp(joint,recover)
				opening = lerpf(opening,lerpf(.97,.10,drive),load*(1.0-recover))
			else:
				var release := smoothstep(t.x-.14,t.x,clock)
				var lower := smoothstep(t.x+.11,t.x+t.y+.19,clock)
				angles = angles.lerp(Vector3(0,0,.49),load).lerp(Vector3(0,0,-.44),lower)
				var mouth := art.to_local(launch)-Basis.from_euler(angles)*Shape.UPPER_TOOTH
				joint = joint.lerp(Vector3(-.15,1.05,0),load).lerp(mouth,release)
				joint = joint.lerp(Vector3(.49,.39,0),lower).lerp(Shape.REST[i],recover)
				opening = lerpf(opening,lerpf(.94,.31,lower),load*(1.0-recover))
			angles = angles.lerp(rest_angles,recover)
		art.place_head(i,joint,angles,opening)

func _fire_position(at: float) -> Vector3:
	var t := clampf((at-BREATH_TIME.x)/BREATH_TIME.y,0,1)
	return launch.lerp(landing,t)+Vector3.UP*(1.48*sin(PI*t))

func _fire_segment(at: float) -> Array[Vector3]:
	var front := _fire_position(at)
	var before := _fire_position(at-.035)
	var after := _fire_position(at+.035)
	var direction := (after-before).normalized()
	return [front,front-direction*.092]

func contact(dt: float) -> Dictionary:
	_pose_heads()
	bite_marks.visible = action == BITE and clock < BITE_TIME.x
	fire_marks.visible = action == BREATH and clock < BREATH_TIME.x+BREATH_TIME.y
	fire.visible = action == BREATH and clock >= BREATH_TIME.x and clock <= BREATH_TIME.x+BREATH_TIME.y
	art.throat.visible = action == BREATH and clock > .19 and clock < BREATH_TIME.x
	if action == 0: return {}
	var start: Array[Vector3]
	var end: Array[Vector3]
	if action == BITE:
		bite_marks.global_position = Vector3(bite_target.x-.085,.027,bite_target.z)
		var teeth := art.teeth(active_head)
		if old_teeth.is_empty(): old_teeth.assign(teeth)
		for i in 2:
			start.append(old_teeth[i].lerp(teeth[i],hit_window.x))
			end.append(old_teeth[i].lerp(teeth[i],hit_window.y))
		old_teeth = teeth
	else:
		fire_marks.global_position = Vector3(landing.x,.028,landing.z)
		if fire.visible:
			var head := _fire_segment(clock)
			fire.global_position = head[0]
			fire.global_basis = Basis(Quaternion(Vector3.RIGHT,(head[0]-head[1]).normalized()))
		start = _fire_segment(clock-dt+dt*hit_window.x)
		end = _fire_segment(clock-dt+dt*hit_window.y)
	if hit_window.x < 0: return {}
	var biting := action == BITE
	var hit := Contact.flight(start,end,hero,BITE_RADIUS if biting else FIRE_RADIUS,.034,hit_window,biting)
	if hit:
		spent = true
		hit.damage = 22 if biting else 27
	return hit
