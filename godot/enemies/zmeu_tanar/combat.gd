extends Node3D

const Fighter = preload("res://fighter.gd")
const Form = preload("res://form.gd")
const Contact = preload("res://physics/steel_contact.gd")

const CUT := 12
const THRUST := 13
const CUT_TIME := Vector3(.69,.24,.89)
const THRUST_TIME := Vector3(.60,.21,.83)
const CUT_RANGE := 1.53
const THRUST_RANGE := 1.98
const POINT := .88
const REST := Vector3(.48,1.08,.17)
const EDGE_RADIUS := .038

var foe: Fighter
var hero: Fighter
var action := 0
var clock := 0.0
var cooldown := .54
var spent := false
var window := Vector2(-1,-1)
var weapon := Node3D.new()
var cut_tell := Node3D.new()
var thrust_tell := Node3D.new()
var edge: Array[Vector3] = []

func setup(rival: Fighter, target: Fighter) -> void:
	foe = rival
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	foe.pose_override = pose_targets
	foe.arms[2].add_child(weapon)
	_make_sword()
	_make_tell(cut_tell,1.05,1.61,false)
	_make_tell(thrust_tell,1.57,2.02,true)
	var clasp := Node3D.new()
	foe.chest.add_child(clasp)
	Form.box(clasp,Vector3(.12,.42,.196),Vector3(.13,.135,.032),"714632")
	var upper := Form.box(clasp,Vector3(.105,.452,.218),Vector3(.095,.060,.014),"edbc79")
	upper.rotation.z = .29
	var lower := Form.box(clasp,Vector3(.127,.392,.218),Vector3(.089,.053,.014),"bd7c45")
	lower.rotation.z = .43
	reset()

func _make_sword() -> void:
	Form.taper(weapon,Vector3.DOWN*.18,Vector3.UP*.10,.043,.039,"4d2922")
	for i in 4:
		var y := -.14+i*.049
		Form.taper(weapon,Vector3.UP*y,Vector3.UP*(y+.017),.046,.044,"a56d46")
	Form.round_part(weapon,Vector3.DOWN*.181,Vector3(.107,.087,.10),"d49356")
	for side: float in [-1.0,1.0]:
		Form.taper(weapon,Vector3.UP*.095,Vector3(side*.14,.128,0),.043,.021,"ca9550")
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Four bevels on a tapered diamond section.
	var section := [Vector3(.073,0,0),Vector3(0,0,.022),Vector3(-.073,0,0),Vector3(0,0,-.022)]
	for i in 4:
		var a: Vector3 = section[i]
		var b: Vector3 = section[(i+1)%4]
		var low_a := a+Vector3.UP*.10
		var low_b := b+Vector3.UP*.10
		var high_a := a*.69+Vector3.UP*.72
		var high_b := b*.69+Vector3.UP*.72
		for p: Vector3 in [low_b,low_a,high_a,low_b,high_a,high_b,high_b,high_a,Vector3.UP*POINT]:
			blade.add_vertex(p)
	blade.generate_normals()
	var steel := Form.mesh(weapon,blade.commit(),Vector3.ZERO,"d8e6e9")
	steel.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	Form.taper(weapon,Vector3.UP*.13,Vector3.UP*.68,.016,.009,"8aabb7")

func _make_tell(marker: Node3D, near: float, far: float, pointed: bool) -> void:
	add_child(marker)
	for side: float in [-1.0,1.0]:
		Form.box(marker,Vector3((near+far)*.5,.048,side*.26),Vector3(far-near,.014,.042),"ffd286",true)
		var cap := Form.box(marker,Vector3(far,.048,side*.19),Vector3(.043,.014,.17),"ffd286",true)
		cap.rotation.y = side*.73 if pointed else 0.0

func reset() -> void:
	cancel()
	cooldown = .54

func cancel() -> void:
	action = 0
	clock = 0.0
	spent = false
	window = Vector2(-1,-1)
	edge.clear()
	cut_tell.hide()
	thrust_tell.hide()

func opponent(dt: float) -> Vector3i:
	if action or foe.state != "ready": return Vector3i.ZERO
	var gap := foe.position.x-hero.position.x
	cooldown = maxf(0.0,cooldown-dt)
	if hero.position.x < -Fighter.ARENA_EDGE+.47 and gap < 1.73:
		return Vector3i(1,0,0)
	if cooldown > 0.0: return Vector3i.ZERO
	if gap <= CUT_RANGE: return Vector3i(0,CUT,0)
	if gap <= THRUST_RANGE: return Vector3i(0,THRUST,0)
	return Vector3i(-1,0,0)

func timing() -> Vector3:
	return CUT_TIME if action == CUT else THRUST_TIME

func advance(dt: float, command: int) -> void:
	window = Vector2(-1,-1)
	if foe.state != "ready":
		cancel()
		return
	if action == 0:
		if command not in [CUT,THRUST]: return
		var reach := CUT_RANGE if command == CUT else THRUST_RANGE
		if foe.position.x-hero.position.x > reach+.025: return
		action = command
		cooldown = .47
		foe.speed = 0.0
		cut_tell.global_transform = foe.global_transform
		thrust_tell.global_transform = foe.global_transform
		return
	var t := timing()
	var live_from := t.x+(.10 if action == THRUST else 0.0)
	var before := clock
	clock += dt
	if clock >= t.x+t.y+t.z:
		cancel()
	elif not spent and before < t.x+t.y and clock >= live_from:
		window = Vector2(clampf((live_from-before)/dt,0,1),clampf((t.x+t.y-before)/dt,0,1))

func status() -> String:
	var t := timing()
	if clock >= t.x+t.y: return "Își adună sabia" if spent else "A tăiat în gol · Acum!"
	if action == CUT: return "Sabia sus · Fă un pas înapoi"
	return "Vârful înainte · Ieși din rază"

func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	if foe.state != "ready": return [hand,lean,dip,shift]
	if action == 0: return [REST,lean,dip,shift]
	var t := timing()
	var wind := smoothstep(0.0,t.x*.77,clock)
	var drive := smoothstep(t.x,t.x+t.y*.64,clock)
	var recover := smoothstep(t.x+t.y+.18,t.x+t.y+t.z,clock)
	var load := Vector3(.23,1.72,.19) if action == CUT else Vector3(.22,1.24,.15)
	var reach := Vector3(.61,.88,.15) if action == CUT else Vector3(1.05,1.19,.07)
	var palm := REST.lerp(load,wind).lerp(reach,drive).lerp(REST,recover)
	var weight := 1.0-recover
	return [palm,lean+(-.19*wind+.52*drive)*weight,dip+.16*drive*weight,shift+((.10 if action == CUT else .17)*drive-.09*wind)*weight]

func _direction() -> Vector3:
	var t := timing()
	var wind := smoothstep(0.0,t.x*.77,clock)
	var swing := smoothstep(t.x,t.x+t.y*.89,clock)
	var recover := smoothstep(t.x+t.y+.18,t.x+t.y+t.z,clock)
	var angle := 53.0
	var depth := .10
	if action == CUT:
		angle = lerpf(lerpf(angle,129,wind),-63,swing)
	elif action == THRUST:
		angle = lerpf(lerpf(angle,7,wind),-4,swing)
		depth = lerpf(.10,-.04,wind)
	angle = deg_to_rad(lerpf(angle,53,recover))
	return Vector3(cos(angle),sin(angle),depth).normalized()

func contact(_dt: float) -> Dictionary:
	var palm := foe.arms[2].position
	var direction := _direction()
	var basis := Basis(Quaternion(Vector3.UP,direction))
	weapon.global_transform = foe.global_transform*Transform3D(basis,palm)
	cut_tell.visible = action == CUT and clock < CUT_TIME.x+CUT_TIME.y
	thrust_tell.visible = action == THRUST and clock < THRUST_TIME.x+THRUST_TIME.y
	if action == 0: return {}
	var heel := .11 if action == CUT else .72
	var previous := edge
	edge = [weapon.to_global(Vector3.UP*heel),weapon.to_global(Vector3.UP*POINT)]
	if window.x < 0.0 or previous.is_empty(): return {}
	var hit := Contact.flight(_at(previous,window.x),_at(previous,window.y),hero,EDGE_RADIUS,.034,window)
	if hit:
		spent = true
		hit.damage = 19 if action == CUT else 13
	return hit

func _at(previous: Array[Vector3], f: float) -> Array[Vector3]:
	return [previous[0].lerp(edge[0],f),previous[1].lerp(edge[1],f)]
