extends 'res://traveler.gd'

const Gloves := preload('res://ride/assets/manusi_calare.glb')
const BOOT_BALL := Vector3(.075,-SOLE_HEIGHT,0)
const GLOVE_GRIP := Vector3(0,-.072,.022)
const STIRRUP_TREAD := Vector3(.10,.6845,.37)
const BASE_HAND := Vector3(.38,1.76,.155)
const WALK_GLOVE_SCALE := Vector3(.169,.173,.155)
var riding_gloves: Array[Node3D] = []

func _pose_arm(i: int, counter: float, shift: float, effort: float, run: float, belt: float,
		combat: bool, inhale: float) -> void:
	super._pose_arm(i,counter,shift,effort,run,belt,combat,inhale)
	body.arms[i*3+2].scale = WALK_GLOVE_SCALE

func ride_pose(horse: Node3D) -> void:
	var seat: Transform3D = horse.saddle
	var pelvis := seat.basis.orthonormalized()
	var hip := seat.origin
	var pitch := pelvis.get_euler().z
	var effort := smoothstep(.10,.70,float(horse.speed))
	var beat := TAU*float(horse.phase)
	var canter := int(horse.gait) == 2
	var air := effort*sin(beat)
	rotation.y = horse.rotation.y
	body.chest.position = hip
	body.chest.rotation = Vector3(air*.016,air*.031,-.072-.052*effort+.43*pitch)
	body.head.rotation = Vector3(-air*.012,-air*.014,.041-.22*pitch)
	body.set_meta('tailor_pelvis',Transform3D(pelvis,hip))
	body.set_meta('tailor_breath',.40*sin(float(Time.get_ticks_msec())*.0021))
	if riding_gloves.is_empty():
		_install_gloves()
	var hands: Array[Vector3] = []
	for i in 2:
		var side := float(1-2*i)
		var suffix := 'R' if i == 0 else 'L'
		var tread := _local_anchor(horse,'Stirrup'+suffix,STIRRUP_TREAD,side)
		var ankle := _stirrup_pose(i,horse.model.basis.orthonormalized(),tread,side)
		_pose_leg(i,hip,pelvis,ankle)
		body.shadows[i].hide()
		var grip := _local_anchor(horse,'Hand'+suffix,BASE_HAND,side)
		grip.y += .011*effort*sin(beat*(1.0 if canter else 2.0))
		hands.append(to_global(_rein_grip(i,grip,side)))
		riding_gloves[i].show()
		var palm: Node3D = body.arms[i*3+2]
		palm.transform = riding_gloves[i].transform.scaled_local(WALK_GLOVE_SCALE)
		palm.hide()
	horse.reins(hands)

# Store endpoints in the horse frame so the same motion works on either flank.
func transfer_frame(horse: Node3D) -> Array[Transform3D]:
	var frame := horse.global_transform.affine_inverse()
	var poses: Array[Transform3D] = []
	for node in [body.chest,body.head]+body.legs+body.arms+riding_gloves:
		poses.append(frame * node.global_transform)
	return poses

func transfer_pose(horse: Node3D, standing: Array[Transform3D], seated: Array[Transform3D],
		progress: float, side: int) -> void:
	var nodes := [body.chest,body.head]+body.legs+body.arms+riding_gloves
	for i in nodes.size():
		var mix := progress
		if i >= 2 and i < 8:
			var near := (i < 5) == (side > 0)
			mix = smoothstep(.02,.70,progress) if near else smoothstep(.37,.99,progress)
		var pose := standing[i].interpolate_with(seated[i],mix)
		if i == 0:
			pose.origin.y += sin(PI*progress)*.11
			pose.origin.x += sin(PI*progress)*.10
		nodes[i].global_transform = horse.global_transform * pose
	# Lift the far boot over the rear of the saddle before lowering it into the iron.
	var hip := body.chest.position
	var pelvis := body.chest.basis.orthonormalized()
	body.set_meta('tailor_pelvis',Transform3D(pelvis,hip))
	for i in 2:
		var boot := body.legs[i*3+2]
		var far := (i == 0) != (side > 0)
		if far:
			var swing := sin(PI*smoothstep(.22,.96,progress))
			boot.position += Vector3(-.47,.60,0) * swing
		var ankle := boot.position+boot.basis*Vector3(-.054,.043,0)
		# Limit the interpolated boot position to the two limb lengths.
		var socket := hip+pelvis*Vector3(-.022,-.007,(1-2*i)*.110)
		ankle = socket+(ankle-socket).limit_length(UPPER_LEG+LOWER_LEG-.002)
		boot.position = ankle-boot.basis*Vector3(-.054,.043,0)
		_pose_leg(i,hip,pelvis,ankle)
		body.shadows[i].visible = progress < .2
		riding_gloves[i].visible = progress > .72
		body.arms[i*3+2].visible = progress <= .72

func _local_anchor(horse: Node3D, key: String, fallback: Vector3, side: float) -> Vector3:
	if horse.has_method('anchor_local'):
		var socket: Transform3D = horse.anchor_local(key)
		if not socket.origin.is_zero_approx():
			return socket.origin
	return horse.model.transform*Vector3(fallback.x,fallback.y,fallback.z*side)

func _stirrup_pose(i: int, frame: Basis, tread: Vector3, side: float) -> Vector3:
	var boot := body.legs[i*3+2]
	boot.basis = frame*Basis(Vector3.UP,-side*.081)*Basis(Vector3.BACK,.092)
	boot.position = tread-boot.basis*BOOT_BALL
	return boot.position+boot.basis*Vector3(-.054,.043,0)

func _rein_grip(i: int, target: Vector3, side: float) -> Vector3:
	var j := i*3
	var shoulder := body.chest.transform*Vector3(-.012,.469,.178*side)
	var wrist := target-Vector3(.059,.020,0)
	wrist = shoulder+(wrist-shoulder).limit_length(.333+.323-.006)
	var elbow := Limb.joint(shoulder,wrist,Vector3(-1,-.32,side*.42),.333,.323)
	F.bone(body.arms[j],elbow,shoulder)
	F.bone(body.arms[j+1],wrist,elbow)
	var forearm_up := (elbow-wrist).normalized()
	var side_axis := (Vector3.BACK*side).cross(forearm_up).normalized()
	var glove := riding_gloves[i]
	glove.basis = Basis(side_axis,forearm_up,side_axis.cross(forearm_up))
	glove.position = wrist
	return glove.transform*GLOVE_GRIP

func _install_gloves() -> void:
	var model := Gloves.instantiate() as Node3D
	for side in ['D','S']:
		var glove := model.get_node('Mănușă'+side) as Node3D
		glove.name = 'MănușăDeHăț'+side
		glove.owner = null
		glove.reparent(body,false)
		riding_gloves.append(glove)
	model.free()

func reset_walk_pose() -> void:
	for i in riding_gloves.size():
		riding_gloves[i].hide()
		body.arms[i*3+2].show()
	for shadow in body.shadows:
		shadow.show()
	_reset_feet()
	walk(Vector3.ZERO,0)
