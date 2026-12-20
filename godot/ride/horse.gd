extends Node3D
## Murgul: skinned horse driver. Drop-in for res://ride/horse.gd (same public API).
## The GLB carries five in-place clips baked by art/ride/horse.py. This node samples
## them itself, advancing the gait phase by accepted ground distance / stride length,
## then correcting the sampled limbs against their world-space hoof contacts.

signal hoof_contact(index: int, point: Vector3)

const Model = preload('res://ride/assets/murg.glb')
const Form = preload('res://form.gd')
const PACE := [1.40, 2.85, 4.40]
const PERIOD := [1.12, .72, .55]
# Contract order: rear right, front right, rear left, front left (PD, AD, PS, AS).
const TOUCH := [[0., .25, .50, .75], [0., .52, .50, .02], [0., .26, .24, .47], [.24, .47, 0., .26]]
const SUPPORT := [[.60, .56, .60, .56], [.44, .40, .44, .40], [.40, .34, .40, .34], [.40, .34, .40, .34]]
const CLIPS := ['walk', 'trot', 'canter_left', 'canter_right']
const HOOVES := ['HR', 'FR', 'HL', 'FL']
const IDLE_RATE := .25  # idle keys are stored four times faster than real time
const FADE := .28
const REIN_SPANS := 5
const GROUND_BIAS := .009
const LOD_RANGES := {'Body_LOD0': [0., 26.], 'Body_LOD1': [26., 70.], 'Body_LOD2': [70., 0.],
		'Hair_LOD0': [0., 30.], 'Hair_LOD2': [30., 0.], 'Tack_LOD0': [0., 40.], 'Tack_LOD2': [40., 0.]}

var gait := 0
var lead_left := true
var phase := 0.0
var speed := 0.0
var terrain: Callable
var saddle := Transform3D.IDENTITY
var model: Node3D
var skeleton: Skeleton3D
var contacts := [false, false, false, false]
var plants: Array[Vector3] = []
var ridden := false
var stirrup_weight := 0.0

var _clips := {}
var _channels := {}
var _rest: Array = []
var _anchors := {}
var _skeleton_frame := Transform3D.IDENTITY
var _clip := 0
var _from_clip := -1
var _blend := 1.0
var _motion := 0.0
var _idle_time := 0.0
var _driven_until := 0
var _reins: Array[MeshInstance3D] = []
var _rest_reins: Node3D
var _back := -1
var _legs: Array[PackedInt32Array] = []
var _plant_yaw: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _phase_yaw := 0.0

func build() -> void:
	name = 'Murg'
	model = Model.instantiate() as Node3D
	add_child(model)
	skeleton = model.find_child('Skeleton3D', true, false) as Skeleton3D
	var player := model.find_child('AnimationPlayer', true, false) as AnimationPlayer
	if player:
		player.stop()
		player.active = false
	for clip in CLIPS + ['idle']:
		_bind(player.get_animation(clip) if player and player.has_animation(clip) else null, clip)
	for b in skeleton.get_bone_count():
		var rest := skeleton.get_bone_rest(b)
		_rest.append([rest.origin, rest.basis.get_rotation_quaternion(), rest.basis.get_scale()])
	_back = skeleton.find_bone('Back')
	var frame := Transform3D.IDENTITY
	var node: Node = skeleton
	while node and node != model:
		frame = (node as Node3D).transform * frame
		node = node.get_parent()
	_skeleton_frame = frame
	for attachment in model.find_children('*', 'BoneAttachment3D', true, false):
		for child in attachment.get_children():
			if child.name.begins_with('Anchor_'):
				_anchors[String(child.name).trim_prefix('Anchor_')] = [skeleton.find_bone(attachment.bone_name), (child as Node3D).transform]
		attachment.queue_free()
	for code in HOOVES:
		var i: int = _anchors['Sole'+code][0]
		var chain := PackedInt32Array([i])
		var root_name: String = ('Scapula' if code.begins_with('F') else 'Femur') + code.right(1)
		while skeleton.get_bone_name(i) != root_name:
			i = skeleton.get_bone_parent(i)
			chain.insert(0,i)
		_legs.append(chain)
	for legacy in ['Upper', 'Middle', 'Cannon', 'Hoof']:
		for i in 4:
			var n := model.get_node_or_null('%s%d' % [legacy, i])
			if n: n.queue_free()
	for mesh in model.find_children('*', 'MeshInstance3D', true, false):
		var r: Array = LOD_RANGES.get(String(mesh.name), [])
		if r.is_empty(): continue
		mesh.visibility_range_begin = r[0]
		mesh.visibility_range_end = r[1]
		mesh.visibility_range_begin_margin = 1.5 if r[0] > 0 else 0.0
		mesh.visibility_range_end_margin = 1.5 if r[1] > 0 else 0.0
		mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_rest_reins = model.find_child('Reins_Rest', true, false) as Node3D
	for i in 2 * REIN_SPANS:
		var rein := CylinderMesh.new()
		rein.height = 1.0
		rein.top_radius = .0055
		rein.bottom_radius = .0055
		rein.radial_segments = 6
		rein.rings = 0
		var node3 := Form.mesh(self, rein, Vector3.ZERO, '4a2e1c')
		node3.hide()
		_reins.append(node3)
	reset_pose()

func _bind(anim: Animation, clip: String) -> void:
	var rows := {}
	if anim:
		for t in anim.get_track_count():
			var bone := skeleton.find_bone(String(anim.track_get_path(t).get_subname(0)))
			if bone < 0: continue
			var row: Array = rows.get(bone, [-1, -1, -1])
			match anim.track_get_type(t):
				Animation.TYPE_POSITION_3D: row[0] = t
				Animation.TYPE_ROTATION_3D: row[1] = t
				Animation.TYPE_SCALE_3D: row[2] = t
			rows[bone] = row
	_clips[clip] = anim
	_channels[clip] = rows

func reset_pose() -> void:
	_phase_yaw = rotation.y
	phase = 0.0
	speed = 0.0
	_motion = 0.0
	_from_clip = -1
	_blend = 1.0
	plants.clear()
	for i in 4:
		contacts[i] = false
	_tilt()
	_pose(0.0)
	for i in 4:
		plants.append(_grounded(sole(i)))
		_plant_yaw[i] = rotation.y
	_ground_hooves(false,false)

func animate(displacement: Vector3, dt: float) -> void:
	_driven_until = Time.get_ticks_msec() + 250
	var flat := Vector3(displacement.x, 0, displacement.z)
	var distance := flat.length()
	var turn := angle_difference(_phase_yaw,rotation.y)
	_phase_yaw = rotation.y
	var translating := dt > 0 and distance / dt > .052
	var backing := translating and flat.dot(basis.x) < -distance * .5
	var pivoting := not backing and absf(turn) > distance * 1.15
	var moving := translating or pivoting
	var clip := 0 if backing or (pivoting and speed < .65) else ((2 if lead_left else 3) if gait == 2 else gait)
	var changed := clip != _clip
	if changed:
		_from_clip = _clip
		_blend = 0.0
		_clip = clip
	var stride: float = PACE[mini(clip,2)] * PERIOD[mini(clip,2)]
	if moving:
		var step_phase := maxf(distance / stride,absf(turn) / 1.68)
		phase = fposmod(phase + (-step_phase if backing else step_phase),1.0)
	var stride_weight := (clampf(speed / 1.4,.15,1.0) if pivoting else 1.0) if moving else 0.0
	if dt > 0.0:
		_motion = move_toward(_motion,stride_weight,dt / FADE)
		_blend = minf(1.0,_blend + dt / FADE)
	_tilt()
	_pose(dt)
	_ground_hooves(moving,pivoting,backing)

func _process(dt: float) -> void:
	if not skeleton or ridden or Time.get_ticks_msec() < _driven_until: return
	_motion = move_toward(_motion,0.0,dt / FADE)
	_pose(dt)
	_ground_hooves(false,false)

func _grounded(p: Vector3) -> Vector3:
	if terrain.is_valid():
		p.y = float(terrain.call(p)) + GROUND_BIAS + .001
	return p

func _ground_hooves(moving: bool, pivoting: bool, backing := false) -> void:
	if not terrain.is_valid(): return
	var skeleton_world := global_transform * model.transform * _skeleton_frame
	var world_skeleton := skeleton_world.affine_inverse()
	for i in 4:
		var leg := fposmod(phase - float(TOUCH[_clip][i]),1.0)
		var duty: float = SUPPORT[_clip][i]
		var stance := moving and leg < duty
		var nominal := sole(i)
		var target := nominal
		var contact_weight := 0.0
		if stance:
			if not contacts[i]:
				plants[i] = _grounded(nominal)
				_plant_yaw[i] = rotation.y
				hoof_contact.emit(i,plants[i])
			target = plants[i]
			contact_weight = 1.0
		elif moving:
			var swing := ((1.0 - leg) if backing else (leg - duty)) / (1.0 - duty)
			var release := smoothstep(0.0,.48,swing)
			target = plants[i].lerp(nominal,release)
			if pivoting or backing:
				target.y = _grounded(target).y + sin(PI*swing)*.085
			else:
				target.y = maxf(nominal.y,_grounded(target).y)
			contact_weight = (1.0 - release) * .75
		else:
			if contacts[i] or nominal.distance_to(plants[i]) > .26:
				plants[i] = _grounded(nominal) if not contacts[i] else plants[i]
			elif _motion > 0.0:
				plants[i] = _grounded(nominal)
			target = plants[i]
			target.y = maxf(target.y,nominal.y) if _motion > 0.0 and not contacts[i] else target.y
			contact_weight = 1.0
		contacts[i] = stance
		_solve_leg(i,target,contact_weight,world_skeleton)

func _solve_leg(i: int, target: Vector3, weight: float, world_skeleton: Transform3D) -> void:
	var chain := _legs[i]
	var hoof := chain[-1]
	var sample := skeleton.get_bone_global_pose(hoof)
	var sole_offset: Vector3 = _anchors['Sole'+HOOVES[i]][1].origin
	var hoof_basis := sample.basis
	if weight > 0.0:
		var yaw_frame := Basis(Vector3.UP,_plant_yaw[i])
		var x := yaw_frame.x * .10
		var z := yaw_frame.z * .065
		x.y = _grounded(target+x).y - _grounded(target-x).y
		z.y = _grounded(target+z).y - _grounded(target-z).y
		x.x *= 2.0
		x.z *= 2.0
		z.x *= 2.0
		z.z *= 2.0
		var up := z.cross(x).normalized()
		var plane := Basis(x.normalized(),up,x.normalized().cross(up))
		var rest := skeleton.get_bone_global_rest(hoof)
		var supported := world_skeleton.basis * plane * _skeleton_frame.basis * rest.basis
		hoof_basis = sample.basis.orthonormalized().slerp(supported.orthonormalized(),weight)
	var goal := world_skeleton * target - hoof_basis * sole_offset
	var poses: Array[Transform3D] = []
	var points := PackedVector3Array()
	var lengths := PackedFloat32Array()
	for bone in chain:
		var pose := skeleton.get_bone_global_pose(bone)
		if not points.is_empty(): lengths.append(points[-1].distance_to(pose.origin))
		points.append(pose.origin)
		poses.append(pose)
	var root := points[0]
	var last := points.size()-1
	# Keep the sampled hock and knee bend as the starting configuration.
	for iteration in 12:
		if points[last].distance_squared_to(goal) < .00000025: break
		points[last] = goal
		for j in range(last-1,-1,-1):
			points[j] = points[j+1] + points[j+1].direction_to(points[j])*lengths[j]
		points[0] = root
		for j in last:
			points[j+1] = points[j] + points[j].direction_to(points[j+1])*lengths[j]
	for j in last:
		var from := poses[j].origin.direction_to(poses[j+1].origin)
		var to := points[j].direction_to(points[j+1])
		var basis := Basis(Quaternion(from,to))*poses[j].basis
		skeleton.set_bone_global_pose(chain[j],Transform3D(basis,points[j]))
	skeleton.set_bone_global_pose(hoof,Transform3D(hoof_basis,points[last]))

func _tilt() -> void:
	if not terrain.is_valid(): return
	var ahead := global_position + global_basis.x * .63
	var behind := global_position - global_basis.x * .63
	var slope := clampf((float(terrain.call(ahead)) - float(terrain.call(behind))) / 1.26, -.3, .3)
	model.basis = Basis(Vector3.BACK, atan(slope))
	model.position = Vector3.ZERO

func _sample(clip: String, time: float, bone: int) -> Array:
	var rest: Array = _rest[bone]
	var rows: Dictionary = _channels[clip]
	if not rows.has(bone): return rest
	var anim: Animation = _clips[clip]
	var row: Array = rows[bone]
	return [anim.position_track_interpolate(row[0], time) if row[0] >= 0 else rest[0],
		anim.rotation_track_interpolate(row[1], time) if row[1] >= 0 else rest[1],
		anim.scale_track_interpolate(row[2], time) if row[2] >= 0 else rest[2]]

static func _mix(a: Array, b: Array, w: float) -> Array:
	if w <= 0.0: return a
	if w >= 1.0: return b
	return [a[0].lerp(b[0], w), a[1].slerp(b[1], w), a[2].lerp(b[2], w)]

func _pose(dt: float) -> void:
	_idle_time += dt
	var idle: Animation = _clips['idle']
	var t_idle := fposmod(_idle_time * IDLE_RATE, idle.length) if idle else 0.0
	var gait_clip: String = CLIPS[_clip]
	var gait_anim: Animation = _clips[gait_clip]
	var from_clip: String = CLIPS[_from_clip] if _from_clip >= 0 and _blend < 1.0 else ''
	var w := smoothstep(0.0, 1.0, _motion)
	for b in skeleton.get_bone_count():
		var pose: Array = _sample('idle', t_idle, b) if idle else _rest[b]
		if w > 0.0 and gait_anim:
			var g := _sample(gait_clip, phase * gait_anim.length, b)
			if from_clip != '':
				var f: Animation = _clips[from_clip]
				g = _mix(_sample(from_clip, phase * f.length, b), g, smoothstep(0.0, 1.0, _blend))
			pose = _mix(pose, g, w)
		skeleton.set_bone_pose_position(b, pose[0])
		skeleton.set_bone_pose_rotation(b, pose[1])
		skeleton.set_bone_pose_scale(b, pose[2])
	if stirrup_weight > 0.0: _ride_stirrups()
	var hip: Transform3D = anchor_local('RiderHip')
	var back_delta := Basis.IDENTITY
	if _back >= 0:
		back_delta = (_skeleton_frame.basis * skeleton.get_bone_global_pose(_back).basis
				* skeleton.get_bone_global_rest(_back).basis.inverse() * _skeleton_frame.basis.inverse()).orthonormalized()
	saddle = model.transform * Transform3D(back_delta, hip.origin)

func _ride_stirrups() -> void:
	# Leathers swing out under the rider's boots and the irons turn across the foot.
	for i in 2:
		var side := 1.0 - 2.0 * i
		var bone := skeleton.find_bone('Stirrup' + ('R' if i == 0 else 'L'))
		var parent := skeleton.get_bone_parent(bone)
		var head := skeleton.get_bone_global_pose(bone).origin
		var tread := _skeleton_frame.affine_inverse() * Vector3(.10, .685 + .112, side * .37)
		var rest_global := skeleton.get_bone_global_pose(parent) * skeleton.get_bone_rest(bone)
		var from_dir := rest_global.basis.y.normalized()
		var to_dir := (tread - head).normalized()
		var turn := Basis(Quaternion(from_dir, to_dir)) * rest_global.basis
		turn = Basis(to_dir, side * PI * .5) * turn
		var local := skeleton.get_bone_global_pose(parent).basis.inverse() * turn
		var current := skeleton.get_bone_pose_rotation(bone)
		skeleton.set_bone_pose_rotation(bone,current.slerp(local.get_rotation_quaternion(),stirrup_weight))

## Model-local transform of an anchor exported from Blender (Saddle, RiderHip, StirrupR/L,
## BitR/L, HandR/L, MountR/L, Camera, Sole/Toe/Heel + HR/FR/HL/FL, Withers, Croup, Poll, Muzzle).
func anchor_local(key: String) -> Transform3D:
	var row: Array = _anchors.get(key, [])
	if row.is_empty(): return Transform3D.IDENTITY
	return model.transform * _skeleton_frame * skeleton.get_bone_global_pose(row[0]) * (row[1] as Transform3D)

func anchor(key: String) -> Vector3:
	return to_global(anchor_local(key).origin)

func sole(i: int) -> Vector3:
	return anchor('Sole' + HOOVES[i])

func set_ridden(on: bool) -> void:
	ridden = on
	if _rest_reins: _rest_reins.visible = not on
	for span in _reins:
		span.visible = on
	set_stirrup_weight(1.0 if on else 0.0)

func set_stirrup_weight(weight: float) -> void:
	stirrup_weight = weight
	_pose(0.0)
	_ground_hooves(false,false)

func reins(hands: Array[Vector3]) -> void:
	if ridden == hands.is_empty():
		set_ridden(not hands.is_empty())
	if not ridden: return
	for i in 2:
		var bit := anchor_local('Bit' + ('R' if i == 0 else 'L')).origin
		var hand := to_local(hands[i])
		var sag := clampf((.94-bit.distance_to(hand))*.42,.014,.078)
		var previous := bit
		for j in REIN_SPANS:
			var t := float(j+1)/REIN_SPANS
			var point := bit.lerp(hand,t) + Vector3.DOWN * (4.0*t*(1.0-t)*sag)
			_segment(_reins[i*REIN_SPANS+j],previous,point)
			previous = point

func _segment(node: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := b - a
	if axis.length_squared() < .000001: return
	var y := axis.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	if x.length_squared() < .5: x = y.cross(Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(x, axis, x.cross(y)), (a + b) * .5)
