extends Node3D
## A named worker who keeps his dialogue anchor while a routine plays.
## The owner world calls advance() from its _process with the same gate as the yards.
## This node runs after Folk._process (process_priority) and lays the routine over the
## stock pose, blended by `weight`. When the hero comes close or a conversation
## starts, weight falls to 0 in BLEND seconds and the routine clock stops. Once the
## body is back at full weight, the clock resumes from the same frame. Contacts never sound
## while the worker is turned away or blending back.
##
## Nothing drawn may jump. Routines give hand targets that are continuous in time; a hand that
## holds something keeps holding it through a greeting (`_carry`); Folk's own sudden changes of
## pose are taken at a bounded speed; and a round that starts over fades from the last drawn pose.

const Folk = preload('res://folk.gd')
const BLEND := .32
const WAKE_SQ := 18.0 * 18.0
const SLEEP_SQ := 22.0 * 22.0
const DRAW_SQ := 60.0 * 60.0
const RATE := 22050
const TRUNK := 3
# Radians per second. Each is above the fastest turn he is asked for, so it only catches a snap.
const EASE := 4.5
const TURN := 15.0
const TURN_AT_WORK := 4.0
const FADE := .90
# He turns and answers in BLEND; the arms, with an iron or a full bag in them, arrive a little later.
const ARMS := .65

static var _paints := {}
static var _cube := BoxMesh.new()
static var _drum := CylinderMesh.new()
static var _sounds := {}

var actor: Folk
var work_yaw := 0.0
var time := 0.0
var start_time := 0.0
var weight := 1.0
var arms := 1.0
var open := true
var awake := false
var muted := false
var hero := Vector3.INF
var contacts := 0
var last_contact := ''
## [label, weight, sounded] for each contact since the last reset; read by tests.
var log: Array = []
var _players: Array[AudioStreamPlayer3D] = []
var _cursor := 0
var keep: Array = []
var _joints: Array[Node3D] = []
var _rest: Array = []
var _rest_yaw := 0.0
var _stock: Array[Quaternion] = []
var _between: Array[Quaternion] = []
var _yaw := 0.0
var _trail := 0.0
var _shown: Array[Transform3D] = []
var _from: Array[Transform3D] = []
var _fade := 0.0

func setup(worker: Folk, yaw: float) -> void:
	actor = worker
	work_yaw = yaw
	process_priority = 100
	_drum.radial_segments = 10
	_drum.rings = 1
	_joints = [actor.hips, actor.torso, actor.head, actor.prop]  # the first TRUNK are not arms
	_joints.append_array(actor.arms)
	_joints.append_array(actor.elbows)
	_joints.append_array(actor.wrists)
	for i in 2:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 2.2
		player.max_distance = 20.0
		player.volume_db = -12.0
		player.panning_strength = .8
		add_child(player)
		_players.append(player)
	time = start_time
	actor.rotation.y = work_yaw
	_yaw = work_yaw
	get_tree().process_frame.connect(unwork)

## Folk never rewrites some joints (the wrists), so each frame hands him back his own pose
## before he animates. Otherwise the working grip would leak into his greetings.
func unwork() -> void:
	if _rest.is_empty() or not can_process() or not actor.can_process() or not actor.is_visible_in_tree(): return
	for i in _joints.size(): _joints[i].transform = _rest[i]
	actor.rotation.y = _rest_yaw
	_rest.clear()

## Start the round over (a story change). It may be on screen, so the drawn pose fades across.
func reset() -> void:
	time = start_time
	awake = false
	contacts = 0
	_from = _shown.duplicate()
	_fade = FADE if not _from.is_empty() else 0.0

## The hero has gone. The clock simply stops; he picks the same gesture up again.
func _sleep() -> void:
	awake = false

func set_open(on: bool) -> void:
	if open == on: return
	open = on
	reset()

func playing() -> bool:
	for player in _players:
		if player.playing: return true
	return false

func mute(off: bool) -> void:
	muted = off
	if muted:
		for player in _players: player.stop()

func addressed() -> bool:
	return actor.near or actor.listening or actor.speaking

func advance(dt: float, visitor: Vector3) -> void:
	hero = visitor
	if not actor.is_visible_in_tree(): return
	var distance := actor.global_position.distance_squared_to(visitor)
	if awake and distance >= SLEEP_SQ: _sleep()
	if not awake and distance < WAKE_SQ: awake = true
	if not awake: return
	weight = move_toward(weight, 0.0 if addressed() else 1.0, dt / BLEND)
	if weight < 1.0 or arms < 1.0 or not open: return
	var before := time
	time += dt
	_events(before, time)
	if time >= cycle(): time = fmod(time, cycle())

func _process(dt: float) -> void:
	if actor == null or not actor.is_visible_in_tree() or get_tree().paused: return
	if actor.listening or actor.speaking: weight = move_toward(weight, 0.0, dt / BLEND)
	if hero.is_finite() and actor.global_position.distance_squared_to(hero) > DRAW_SQ: return
	var w := smoothstep(0.0, 1.0, weight)
	# A zero step samples a pose, it is not a motion; only elapsed time is eased.
	var moving := dt > 0.0
	arms = move_toward(arms, weight, dt / ARMS) if moving else weight
	var a := smoothstep(0.0, 1.0, arms)
	var facing := actor.rotation.y
	if actor.near and not actor.listening and hero.is_finite():
		var toward: Vector3 = hero - actor.global_position
		facing = atan2(toward.x, toward.z)
	_rest_yaw = facing
	facing = lerp_angle(facing, work_yaw, w)
	_yaw = rotate_toward(_yaw, facing, (TURN if w < 1.0 else TURN_AT_WORK) * dt) if moving else facing
	actor.rotation.y = _yaw
	# How far his body still trails the work, kept from the last working frame until he has let go.
	if a == 1.0: _trail = angle_difference(work_yaw, _yaw)
	elif a == 0.0: _trail = 0.0
	keep = []
	_rest.clear()
	var known := _stock.size() == _joints.size()
	# He goes back to work from the greeting as it was, not from the flourish Folk ends it with.
	var leaving := known and moving and not addressed() and arms < 1.0
	_stock.resize(_joints.size())
	for i in _joints.size():
		var own := _joints[i].transform
		var turn := own.basis.get_rotation_quaternion()
		_rest.append(own)
		if leaving: continue
		var gap := _stock[i].angle_to(turn) if known and moving else 0.0
		_stock[i] = _stock[i].slerp(turn, minf(1.0, EASE * dt / gap)) if gap > .0001 else turn
	pose(time)
	if a < 1.0 or w < 1.0:
		for i in _joints.size():
			var joint := _joints[i]
			if joint in keep: continue
			var share := w if i < TRUNK else a
			joint.transform.basis = Basis(_part_way(i, joint.transform.basis.get_rotation_quaternion(), share))
			joint.position = (_rest[i] as Transform3D).origin.lerp(joint.position, share)
		# After the back has settled between the two poses, so the grip is solved from where it is.
		_carry(a)
	_props(time, dt)
	_draw_fade(dt if moving else FADE)

## From Folk's pose to the working one. An arm raised in greeting can be more than half a turn from
## the work; the shorter way round would then change sides in mid-gesture, so he keeps the way he began.
func _part_way(i: int, posed: Quaternion, share: float) -> Quaternion:
	_between.resize(_joints.size())
	var turn := (_stock[i].inverse() * posed).normalized()
	var fresh := share <= 0.0 or share >= 1.0
	if turn.w < 0.0 if fresh else turn.dot(_between[i]) < 0.0: turn = -turn
	_between[i] = turn
	var axis := Vector3(turn.x, turn.y, turn.z)
	if axis.length_squared() < .00000001: return _stock[i]
	return _stock[i] * Quaternion(axis.normalized(), 2.0 * atan2(axis.length(), turn.w) * share)

func _draw_fade(dt: float) -> void:
	_fade = maxf(0.0, _fade - dt)
	var drawn := _joints + _tools()
	if _fade > 0.0:
		var u := smoothstep(0.0, 1.0, 1.0 - _fade / FADE)
		for i in drawn.size():
			var size := drawn[i].scale
			drawn[i].transform = _from[i].orthonormalized().interpolate_with(drawn[i].transform.orthonormalized(), u).scaled_local(size)
	_shown.resize(drawn.size())
	for i in drawn.size(): _shown[i] = drawn[i].transform

# ---------- routine contract ----------

func cycle() -> float: return 1.0
func pose(_t: float) -> void: pass
## Solve again the arms in `keep`, whose hands are occupied, while they are 1 - w of the way to a greeting.
func _carry(_w: float) -> void: pass
func _props(_t: float, _dt: float) -> void: pass
## Loose tools whose place fades with the body when a round starts over.
func _tools() -> Array[Node3D]: return []
func _events(_from: float, _to: float) -> void: pass

func contact(label: String, at: Vector3, sound: String, pitch := 1.0, gain := 0.0) -> void:
	contacts += 1
	last_contact = label
	var sounded := not (muted or sound.is_empty() or weight < 1.0)
	log.append([label, weight, sounded])
	if log.size() > 64: log.pop_front()
	if not sounded: return
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	player.stream = sound_stream(sound)
	player.pitch_scale = pitch
	player.volume_db = -12.0 + gain
	player.global_position = at
	player.play()

# ---------- body helpers (world space in, Folk torso space out) ----------

## Puts the wrist where `point` (a point in the wrist frame) lands on `target`, with the wrist
## frame oriented as `frame` in world space. Returns the residual distance from the target.
func reach(side: int, target: Vector3, frame: Basis, point: Vector3, pole: Vector3) -> float:
	var torso: Node3D = actor.torso
	var turn := torso.global_basis.orthonormalized()
	var scale := actor.body.scale.x
	var wrist_at := target - frame * point * scale
	actor._reach_hand(side, torso.to_local(wrist_at), turn.inverse() * frame, pole)
	return (actor.wrists[side].global_transform * point).distance_to(target)

## The same, for a grip given in station space: origin on the thing held, basis for the wrist.
func hand(side: int, grip: Transform3D, point: Vector3, pole: Vector3) -> float:
	return reach(side, global_transform * grip.origin, global_basis.orthonormalized() * grip.basis, point, pole)

## Station space of a body that faces `yaw`.
func _facing(yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw - rotation.y), Vector3.ZERO)

## Something held at `work`, on its way to `rest` beside a body that turns away by 1 - w. It turns
## with him, so it goes round his chest and never through it.
func carried(work: Transform3D, rest: Transform3D, w: float) -> Transform3D:
	return _facing(_yaw - _trail * w) * (_facing(work_yaw).affine_inverse() * work).interpolate_with(rest, 1.0 - w)

## Where the eyes rest. Rows are [start, point]; each takes over from the previous one in `span`
## seconds, and the first from the last, so a round joins its own beginning.
static func glance(t: float, rows: Array, span := .45) -> Vector3:
	var i := rows.size() - 1
	while i > 0 and t < rows[i][0]: i -= 1
	var before: Vector3 = rows[i - 1][1]
	return before.lerp(rows[i][1], smoothstep(rows[i][0], rows[i][0] + span, t))

func look(point: Vector3, amount: float) -> void:
	var head: Node3D = actor.head
	var local: Vector3 = head.get_parent().to_local(point) - head.position
	# Something that passes behind him must not whip the head from one side to the other.
	var yaw := clampf(atan2(local.x, maxf(local.z, .2)), -.9, .9)
	var pitch := clampf(-atan2(local.y, Vector2(local.x, local.z).length()), -.4, .75)
	head.rotation = head.rotation.lerp(Vector3(pitch, yaw, 0), amount)

## Shoulders stay level over the idle hip shift, so planted hands keep their contact.
func lean(forward: float, twist := 0.0) -> void:
	actor.torso.rotation = Vector3(forward, twist, -actor.hips.rotation.z)
	actor.torso.position.y = 0.0

static func phase(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

# ---------- shared primitive props ----------

func piece(parent: Node3D, p: Vector3, size: Vector3, ink: String, round := false) -> MeshInstance3D:
	if not _paints.has(ink):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(ink)
		paint.roughness = .9
		_paints[ink] = paint
	var mesh := MeshInstance3D.new()
	mesh.mesh = _drum if round else _cube
	mesh.material_override = _paints[ink]
	if size.length() < .5: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	mesh.position = p
	mesh.scale = size
	return mesh

# ---------- original procedural sounds, generated once ----------

static func sound_stream(key: String) -> AudioStreamWAV:
	if _sounds.has(key): return _sounds[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var length := {'ting':.42, 'tap':.26, 'swish':.24, 'grain':.55}.get(key, .2) as float
	var frames := int(length * RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var low := 0.0
	var band := 0.0
	for i in frames:
		var t := float(i) / RATE
		var v := 0.0
		match key:
			'ting', 'tap':
				# Cold iron on a small anvil: inharmonic partials, a short bright ring and a dull knock.
				var base := 1180.0 if key == 'ting' else 1540.0
				var ring := .11 if key == 'ting' else .055
				for k in 4:
					var ratio: float = [1.0, 2.41, 3.87, 5.62][k]
					v += [.55, .30, .18, .09][k] * sin(TAU * base * ratio * t) * exp(-t / (ring / (1.0 + k * .6)))
				v += .35 * rng.randf_range(-1, 1) * exp(-t / .006)
				v *= .8 if key == 'ting' else .45
			'swish':
				# Birch twigs over packed earth: soft band-limited noise with a rounded swell.
				low += (rng.randf_range(-1, 1) - low) * .18
				band += (low - band) * .5
				v = (low - band) * 2.2 * sin(PI * t / length) ** 2
			'grain':
				# Oats poured from a scoop: sparse grains over a faint hiss.
				low += (rng.randf_range(-1, 1) - low) * .35
				var grains := 1.0 if rng.randf() < .045 else 0.0
				v = (.18 * low + .5 * grains * rng.randf_range(-1, 1)) * sin(PI * t / length)
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 23000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	_sounds[key] = stream
	return stream
