extends RefCounted

const Limb = preload('res://motion/limb.gd')
const DRAW_TIME := .32
const SETTLE_TIME := .28

var poses: Array[Transform3D] = []
var blade: Node3D
var original: Transform3D
var carry_mount: Transform3D
var previous_grip: Transform3D
var settle_from: Transform3D
var drawn := false
var elapsed := INF

func bind(sword: Node3D) -> void:
	blade = sword.get_node('Sword')
	original = blade.transform
	carry_mount = sword.transform
	previous_grip = sword.get_parent().transform*sword.transform

func update(fighter: Node3D, chest: Node3D, sword: Node3D, arm: Array[Node3D],
		can_draw: bool, dt: float) -> void:
	var raised := sword.get_parent() == fighter
	if drawn != raised:
		elapsed = 0.0
		drawn = raised
		settle_from = previous_grip
	if raised:
		previous_grip = sword.transform
	if not raised:
		carry_mount = sword.transform
	elapsed += dt
	if drawn and not can_draw:
		elapsed = INF
	if elapsed >= (DRAW_TIME if drawn else SETTLE_TIME):
		_restore()
		return

	var carried := chest.transform*carry_mount
	var grip := sword.transform
	var normal_shoulder := arm[0].position+arm[0].basis.y*.5
	var blend := 1.0
	if drawn:
		# Start at the carry mount, then arc outward before turning to ready.
		var t := smoothstep(0.0,DRAW_TIME,elapsed)
		grip = carried.interpolate_with(sword.transform,t)
		grip.origin += Vector3(.14,.20,-.10)*sin(PI*t)
		blend = 1.0-smoothstep(.70,1.0,t)
	else:
		var t := elapsed/SETTLE_TIME
		grip = settle_from.interpolate_with(arm[2].transform,smoothstep(.35,1.0,t))
		grip.origin = grip.origin.lerp(carried.origin,.75*sin(PI*t))
		blend = 1.0-smoothstep(.72,1.0,t)
	var wrist := normal_shoulder+(grip.origin-normal_shoulder).limit_length(.648)
	var elbow := Limb.joint(normal_shoulder,wrist,Vector3(-.25,-1,.52),.333,.323)
	wrist = arm[2].position.lerp(wrist,blend)
	elbow = (arm[1].position+arm[1].basis.y*.5).lerp(elbow,blend)
	poses.assign([Limb.segment(elbow,normal_shoulder),Limb.segment(wrist,elbow),
		Transform3D(grip.basis,wrist)])
	if drawn:
		previous_grip = poses[2]
		# The parent sword and both sweep markers retain their simulation transforms.
		blade.transform = sword.transform.affine_inverse()*poses[2]*original

func _restore() -> void:
	if poses.is_empty(): return
	poses.clear()
	blade.transform = original
